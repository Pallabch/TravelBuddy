"use server";

import { createAccessToken, revokeAccessToken, saveProfile } from "@travel-buddy/db";
import { profileInput } from "@travel-buddy/validators";
import { auth } from "@/lib/auth/server";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";

export async function saveProfileAction(formData: FormData) {
  const { data: session } = await auth.getSession();
  if (!session?.user) {
    redirect("/");
  }

  const style = formData.get("travelStyle");
  const parsed = profileInput.safeParse({
    homeCity: formData.get("homeCity"),
    bio: formData.get("bio"),
    languages: formData.get("languages"),
    travelStyle: typeof style === "string" ? style : "",
  });

  if (!parsed.success) {
    return { error: parsed.error.issues[0]?.message ?? "Check the form." };
  }

  await saveProfile(session.user.id, parsed.data);
  return { saved: true as const };
}

async function signedInUser() {
  const { data: session } = await auth.getSession();
  if (!session?.user) redirect("/");
  return session.user;
}

export async function createAccessTokenAction(formData: FormData) {
  const user = await signedInUser();
  const label = String(formData.get("label") ?? "").trim().slice(0, 40) || "Agent";
  try {
    const created = await createAccessToken(user.id, label);
    revalidatePath("/profile");
    return { token: created.token };
  } catch (error) {
    return { error: error instanceof Error ? error.message : "The token was not created." };
  }
}

export async function revokeAccessTokenAction(formData: FormData) {
  const user = await signedInUser();
  const tokenId = String(formData.get("tokenId") ?? "");
  await revokeAccessToken(user.id, tokenId);
  revalidatePath("/profile");
}
