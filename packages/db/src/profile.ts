import { eq, sql } from "drizzle-orm";
import type { ProfileInput } from "@travel-buddy/validators";
import { db } from "./client.ts";
import { profile } from "./schema.ts";

export async function getProfile(
  userId: string,
  identity?: { name?: string | null; email?: string | null },
) {
  const name = identity?.name?.trim() ?? "";
  const email = identity?.email?.trim() ?? "";
  await db
    .insert(profile)
    .values({ userId, name, email })
    .onConflictDoNothing();
  if (name || email) {
    await db.execute(sql`
      UPDATE profile
      SET name = ${name}, email = ${email}
      WHERE user_id = ${userId}
        AND (name IS DISTINCT FROM ${name} OR email IS DISTINCT FROM ${email})
    `);
  }
  const [row] = await db
    .select()
    .from(profile)
    .where(eq(profile.userId, userId))
    .limit(1);
  if (!row) {
    throw new Error("The profile was not created.");
  }
  return row;
}

export async function saveProfile(userId: string, input: ProfileInput) {
  await getProfile(userId);
  await db
    .update(profile)
    .set({
      homeCity: input.homeCity,
      bio: input.bio,
      languages: input.languages,
      travelStyle: input.travelStyle,
      updatedAt: new Date(),
    })
    .where(eq(profile.userId, userId));
}

export async function setAvatarKey(userId: string, avatarKey: string) {
  const current = await getProfile(userId);
  await db
    .update(profile)
    .set({ avatarKey, updatedAt: new Date() })
    .where(eq(profile.userId, userId));
  return current.avatarKey;
}
