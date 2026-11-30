import { searchPeople, searchTripsForUser } from "@travel-buddy/db";
import { actor, denied } from "@/app/api/v1/_http";

export const dynamic = "force-dynamic";

export async function GET(request: Request) {
  const user = await actor();
  if (!user) return denied();
  const query = new URL(request.url).searchParams.get("q")?.trim() ?? "";
  if (!query) return Response.json({ people: [], trips: [] });
  const [people, trips] = await Promise.all([
    searchPeople(query),
    searchTripsForUser(user.id, query),
  ]);
  return Response.json({
    people,
    trips: trips.map((trip) => ({
      id: trip.id,
      title: trip.title,
      destination: trip.destination,
      startDate: String(trip.startDate).slice(0, 10),
      endDate: String(trip.endDate).slice(0, 10),
    })),
  });
}
