import { createTripForUser, listTripsForUser } from "@travel-buddy/db";
import { createTripInput } from "@travel-buddy/validators";
import { actor, denied, invalid } from "@/app/api/v1/_http";
import { auth } from "@/lib/auth/server";

export const dynamic = "force-dynamic";

export async function GET() {
  const { data: session } = await auth.getSession();
  if (!session?.user) {
    return Response.json({ error: "Sign in first." }, { status: 401 });
  }

  const trips = await listTripsForUser(session.user.id);
  return Response.json({
    user: { id: session.user.id, name: session.user.name, email: session.user.email },
    trips: trips.map((trip) => ({
      id: trip.id,
      title: trip.title,
      destination: trip.destination,
      startDate: String(trip.startDate).slice(0, 10),
      endDate: String(trip.endDate).slice(0, 10),
      role: trip.role,
      hasCover: Boolean(trip.coverKey),
    })),
  });
}

export async function POST(request: Request) {
  const user = await actor();
  if (!user) return denied();
  const body = await request.json().catch(() => null);
  const parsed = createTripInput.safeParse(body);
  if (!parsed.success) return invalid(parsed.error.issues[0]?.message ?? "Check the form.");
  const created = await createTripForUser(parsed.data, user.id);
  return Response.json({ id: created.id });
}
