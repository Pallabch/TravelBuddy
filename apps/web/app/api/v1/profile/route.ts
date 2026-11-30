import { getProfile, listPersonalDocuments, saveProfile } from "@travel-buddy/db";
import { profileInput } from "@travel-buddy/validators";
import { actor, denied, invalid } from "@/app/api/v1/_http";

export const dynamic = "force-dynamic";

export async function GET() {
  const user = await actor();
  if (!user) return denied();
  const [profile, documents] = await Promise.all([
    getProfile(user.id, { name: user.name, email: user.email }),
    listPersonalDocuments(user.id),
  ]);
  return Response.json({
    user: { id: user.id, name: user.name, email: user.email },
    profile: {
      homeCity: profile.homeCity,
      bio: profile.bio,
      languages: profile.languages,
      travelStyle: profile.travelStyle,
      hasAvatar: Boolean(profile.avatarKey),
    },
    documents: documents.map((document) => ({
      id: document.id,
      name: document.name,
      description: document.description,
      category: document.category,
      createdAt: String(document.createdAt).slice(0, 10),
    })),
  });
}

export async function PATCH(request: Request) {
  const user = await actor();
  if (!user) return denied();
  const body = await request.json().catch(() => null);
  const parsed = profileInput.safeParse(body);
  if (!parsed.success) return invalid(parsed.error.issues[0]?.message ?? "Check the form.");
  await saveProfile(user.id, parsed.data);
  return Response.json({ ok: true });
}
