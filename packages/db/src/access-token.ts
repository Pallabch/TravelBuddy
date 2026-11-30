import { createHash, randomBytes } from "node:crypto";
import { and, desc, eq } from "drizzle-orm";
import { db } from "./client.ts";
import { accessToken } from "./schema.ts";

const tokenLimit = 10;

function hashToken(token: string) {
  return createHash("sha256").update(token).digest("hex");
}

export async function listAccessTokens(userId: string) {
  return db
    .select({
      id: accessToken.id,
      label: accessToken.label,
      createdAt: accessToken.createdAt,
      lastUsedAt: accessToken.lastUsedAt,
    })
    .from(accessToken)
    .where(eq(accessToken.userId, userId))
    .orderBy(desc(accessToken.createdAt));
}

export async function createAccessToken(userId: string, label: string) {
  const existing = await listAccessTokens(userId);
  if (existing.length >= tokenLimit) {
    throw new Error("Revoke an old token before creating another.");
  }
  const token = `tb_${randomBytes(32).toString("base64url")}`;
  const [row] = await db
    .insert(accessToken)
    .values({ userId, label, tokenHash: hashToken(token) })
    .returning({ id: accessToken.id, createdAt: accessToken.createdAt });
  if (!row) {
    throw new Error("The token was not created.");
  }
  return { id: row.id, token, createdAt: row.createdAt };
}

export async function revokeAccessToken(userId: string, tokenId: string) {
  await db
    .delete(accessToken)
    .where(and(eq(accessToken.id, tokenId), eq(accessToken.userId, userId)));
}

export async function userIdForAccessToken(token: string) {
  const [row] = await db
    .select({ id: accessToken.id, userId: accessToken.userId })
    .from(accessToken)
    .where(eq(accessToken.tokenHash, hashToken(token)))
    .limit(1);
  if (!row) return null;
  await db
    .update(accessToken)
    .set({ lastUsedAt: new Date() })
    .where(eq(accessToken.id, row.id));
  return row.userId;
}
