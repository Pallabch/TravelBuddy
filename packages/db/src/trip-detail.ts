import { and, desc, eq, sql } from "drizzle-orm";
import type { ItineraryInput } from "@travel-buddy/validators";
import { db } from "./client.ts";
import {
  trip,
  tripDocument,
  tripItinerary,
  tripItineraryParticipant,
  tripMember,
  tripTicket,
} from "./schema.ts";

export async function setTripCover(userId: string, tripId: string, coverKey: string) {
  const tripRow = await getTripForMember(userId, tripId);
  if (!tripRow) {
    throw new Error("You are not on this trip.");
  }
  const [current] = await db
    .select({ coverKey: trip.coverKey })
    .from(trip)
    .where(eq(trip.id, tripId))
    .limit(1);
  await db.update(trip).set({ coverKey }).where(eq(trip.id, tripId));
  return current?.coverKey ?? null;
}

export async function clearTripCover(userId: string, tripId: string) {
  const tripRow = await getTripForMember(userId, tripId);
  if (!tripRow) {
    throw new Error("You are not on this trip.");
  }
  await db.update(trip).set({ coverKey: null }).where(eq(trip.id, tripId));
  return tripRow.coverKey;
}

export async function getTripForMember(userId: string, tripId: string) {
  const [row] = await db
    .select({
      id: trip.id,
      title: trip.title,
      destination: trip.destination,
      startDate: trip.startDate,
      endDate: trip.endDate,
      coverKey: trip.coverKey,
      role: tripMember.role,
    })
    .from(tripMember)
    .innerJoin(trip, eq(trip.id, tripMember.tripId))
    .where(and(eq(tripMember.userId, userId), eq(trip.id, tripId)))
    .limit(1);
  return row ?? null;
}

export async function listTripPeople(tripId: string) {
  const result = await db.execute<{
    user_id: string;
    role: string;
    name: string;
    home_city: string;
  }>(sql`
    SELECT m.user_id, m.role, u.name, COALESCE(p.home_city, '') AS home_city
    FROM trip_member AS m
    JOIN neon_auth."user" AS u ON u.id::text = m.user_id
    LEFT JOIN profile AS p ON p.user_id = m.user_id
    WHERE m.trip_id = ${tripId}
    ORDER BY CASE WHEN m.role = 'owner' THEN 0 ELSE 1 END, u.name
  `);
  return result.rows.map((row) => ({
    userId: row.user_id,
    role: row.role,
    name: row.name,
    homeCity: row.home_city,
  }));
}

export async function removeTripMember(actorId: string, tripId: string, memberId: string) {
  const tripRow = await getTripForMember(actorId, tripId);
  if (tripRow?.role !== "owner") {
    throw new Error("Only the owner can remove someone.");
  }
  if (memberId === actorId) {
    throw new Error("The owner stays on the trip.");
  }
  await db
    .delete(tripMember)
    .where(and(eq(tripMember.tripId, tripId), eq(tripMember.userId, memberId)));
}

export async function deleteTrip(actorId: string, tripId: string) {
  const tripRow = await getTripForMember(actorId, tripId);
  if (tripRow?.role !== "owner") {
    throw new Error("Only the owner can delete this trip.");
  }
  await db.delete(trip).where(eq(trip.id, tripId));
}

export async function addTripMember(actorId: string, tripId: string, memberId: string) {
  const tripRow = await getTripForMember(actorId, tripId);
  if (!tripRow) {
    throw new Error("You are not on this trip.");
  }

  const found = await db.execute<{ id: string }>(sql`
    SELECT id::text AS id FROM neon_auth."user" WHERE id::text = ${memberId} LIMIT 1
  `);
  if (!found.rows[0]) {
    throw new Error("That person does not have an account.");
  }

  await db
    .insert(tripMember)
    .values({ tripId, userId: memberId, role: "member" })
    .onConflictDoNothing();
}

export async function listTickets(tripId: string) {
  return db
    .select()
    .from(tripTicket)
    .where(eq(tripTicket.tripId, tripId))
    .orderBy(desc(tripTicket.createdAt));
}

export async function addTicket(
  actorId: string,
  tripId: string,
  input: { name: string; objectKey: string; contentType: string },
) {
  const tripRow = await getTripForMember(actorId, tripId);
  if (!tripRow) {
    throw new Error("You are not on this trip.");
  }
  await db.insert(tripTicket).values({
    tripId,
    name: input.name,
    objectKey: input.objectKey,
    contentType: input.contentType,
    uploadedBy: actorId,
  });
}

export async function renameTicket(actorId: string, tripId: string, ticketId: string, name: string) {
  const tripRow = await getTripForMember(actorId, tripId);
  if (!tripRow) {
    throw new Error("You are not on this trip.");
  }
  const updated = await db
    .update(tripTicket)
    .set({ name })
    .where(and(eq(tripTicket.id, ticketId), eq(tripTicket.tripId, tripId)))
    .returning({ id: tripTicket.id });
  if (!updated[0]) {
    throw new Error("That ticket was not found.");
  }
}

export async function getTicketForMember(userId: string, tripId: string, ticketId: string) {
  const tripRow = await getTripForMember(userId, tripId);
  if (!tripRow) return null;
  const [row] = await db
    .select()
    .from(tripTicket)
    .where(and(eq(tripTicket.id, ticketId), eq(tripTicket.tripId, tripId)))
    .limit(1);
  return row ?? null;
}

export async function listItinerary(tripId: string) {
  const result = await db.execute<{
    id: string;
    day: string;
    start_time: string | null;
    title: string;
    location: string;
    details: string;
    added_by: string | null;
    added_by_name: string | null;
    participants: string[];
  }>(sql`
    SELECT i.id, to_char(i.day, 'YYYY-MM-DD') AS day, i.start_time, i.title, i.location,
      i.details, i.added_by, u.name AS added_by_name,
      COALESCE(
        (SELECT array_agg(p.user_id) FROM trip_itinerary_participant AS p WHERE p.itinerary_id = i.id),
        '{}'
      ) AS participants
    FROM trip_itinerary AS i
    LEFT JOIN neon_auth."user" AS u ON u.id::text = i.added_by
    WHERE i.trip_id = ${tripId}
    ORDER BY i.day, i.start_time NULLS FIRST, i.created_at
  `);
  return result.rows.map((row) => ({
    id: row.id,
    day: row.day,
    startTime: row.start_time,
    title: row.title,
    location: row.location,
    details: row.details,
    addedBy: row.added_by,
    addedByName: row.added_by_name,
    participants: row.participants,
  }));
}

export async function addItineraryItem(
  actorId: string,
  tripId: string,
  input: ItineraryInput,
) {
  const tripRow = await getTripForMember(actorId, tripId);
  if (!tripRow) {
    throw new Error("You are not on this trip.");
  }
  const members = new Set((await listTripPeople(tripId)).map((person) => person.userId));
  const chosen = [...new Set(input.participants)];
  if (chosen.some((id) => !members.has(id))) {
    throw new Error("Choose people who are on the trip.");
  }
  const everyone = chosen.length === members.size;

  await db.transaction(async (tx) => {
    const [row] = await tx
      .insert(tripItinerary)
      .values({
        tripId,
        day: input.day,
        startTime: input.startTime || null,
        title: input.title,
        location: input.location,
        details: input.details,
        addedBy: actorId,
      })
      .returning({ id: tripItinerary.id });
    if (!everyone && row) {
      await tx
        .insert(tripItineraryParticipant)
        .values(chosen.map((userId) => ({ itineraryId: row.id, userId })));
    }
  });
}

export async function updateItineraryItem(
  actorId: string,
  tripId: string,
  itemId: string,
  input: ItineraryInput,
) {
  const tripRow = await getTripForMember(actorId, tripId);
  if (!tripRow) {
    throw new Error("You are not on this trip.");
  }
  const members = new Set((await listTripPeople(tripId)).map((person) => person.userId));
  const chosen = [...new Set(input.participants)];
  if (chosen.some((id) => !members.has(id))) {
    throw new Error("Choose people who are on the trip.");
  }
  const everyone = chosen.length === members.size;

  await db.transaction(async (tx) => {
    const updated = await tx
      .update(tripItinerary)
      .set({
        day: input.day,
        startTime: input.startTime || null,
        title: input.title,
        location: input.location,
        details: input.details,
      })
      .where(and(eq(tripItinerary.id, itemId), eq(tripItinerary.tripId, tripId)))
      .returning({ id: tripItinerary.id });
    if (!updated[0]) {
      throw new Error("That stop is not on this trip.");
    }
    await tx.delete(tripItineraryParticipant).where(eq(tripItineraryParticipant.itineraryId, itemId));
    if (!everyone) {
      await tx
        .insert(tripItineraryParticipant)
        .values(chosen.map((userId) => ({ itineraryId: itemId, userId })));
    }
  });
}

export async function deleteItineraryItem(actorId: string, tripId: string, itemId: string) {
  const tripRow = await getTripForMember(actorId, tripId);
  if (!tripRow) {
    throw new Error("You are not on this trip.");
  }
  const removed = await db
    .delete(tripItinerary)
    .where(and(eq(tripItinerary.id, itemId), eq(tripItinerary.tripId, tripId)))
    .returning({ id: tripItinerary.id });
  if (!removed[0]) {
    throw new Error("That stop is not on this trip.");
  }
}

export async function listDocuments(tripId: string) {
  const result = await db.execute<{
    id: string;
    name: string;
    description: string;
    category: string;
    uploaded_by: string;
    uploader_name: string | null;
    created_at: string;
  }>(sql`
    SELECT d.id, d.name, d.description, d.category, d.uploaded_by, u.name AS uploader_name,
      to_char(d.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD') AS created_at
    FROM trip_document AS d
    LEFT JOIN neon_auth."user" AS u ON u.id::text = d.uploaded_by
    WHERE d.trip_id = ${tripId}
    ORDER BY d.created_at DESC
  `);
  return result.rows.map((row) => ({
    id: row.id,
    name: row.name,
    description: row.description,
    category: row.category,
    uploadedBy: row.uploaded_by,
    uploaderName: row.uploader_name,
    createdAt: row.created_at,
  }));
}

export async function addDocument(
  actorId: string,
  tripId: string,
  input: { name: string; category: string; objectKey: string; contentType: string },
) {
  const tripRow = await getTripForMember(actorId, tripId);
  if (!tripRow) {
    throw new Error("You are not on this trip.");
  }
  const [row] = await db
    .insert(tripDocument)
    .values({
      tripId,
      name: input.name,
      category: input.category,
      objectKey: input.objectKey,
      contentType: input.contentType,
      uploadedBy: actorId,
    })
    .returning({ id: tripDocument.id });
  return row;
}

export async function renameDocument(
  actorId: string,
  tripId: string,
  documentId: string,
  name: string,
  description: string,
) {
  const tripRow = await getTripForMember(actorId, tripId);
  if (!tripRow) {
    throw new Error("You are not on this trip.");
  }
  const updated = await db
    .update(tripDocument)
    .set({ name, description })
    .where(and(eq(tripDocument.id, documentId), eq(tripDocument.tripId, tripId)))
    .returning({ id: tripDocument.id });
  if (!updated[0]) {
    throw new Error("That document was not found.");
  }
}

export async function deleteDocument(actorId: string, tripId: string, documentId: string) {
  const tripRow = await getTripForMember(actorId, tripId);
  if (!tripRow) {
    throw new Error("You are not on this trip.");
  }
  const [row] = await db
    .delete(tripDocument)
    .where(and(eq(tripDocument.id, documentId), eq(tripDocument.tripId, tripId)))
    .returning({ objectKey: tripDocument.objectKey });
  return row?.objectKey ?? null;
}

export async function getDocumentForMember(userId: string, tripId: string, documentId: string) {
  const tripRow = await getTripForMember(userId, tripId);
  if (!tripRow) return null;
  const [row] = await db
    .select()
    .from(tripDocument)
    .where(and(eq(tripDocument.id, documentId), eq(tripDocument.tripId, tripId)))
    .limit(1);
  return row ?? null;
}

