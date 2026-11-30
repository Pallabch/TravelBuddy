import { auth } from "@/lib/auth/server";

export async function actor() {
  const { data: session } = await auth.getSession();
  return session?.user ?? null;
}

export function denied() {
  return Response.json({ error: "Sign in first." }, { status: 401 });
}

export function failure(error: unknown) {
  const message = error instanceof Error ? error.message : "That did not save.";
  return Response.json({ error: message }, { status: 400 });
}

export function invalid(message: string) {
  return Response.json({ error: message }, { status: 400 });
}

const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function isUuid(value: unknown): value is string {
  return typeof value === "string" && uuidPattern.test(value);
}
