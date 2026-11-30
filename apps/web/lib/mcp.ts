import {
  addExpense,
  addItineraryItem,
  addSettlement,
  addTripMember,
  createTripForUser,
  deleteExpense,
  deleteItineraryItem,
  deleteSettlement,
  getTripForMember,
  getTripLedger,
  listItinerary,
  listTripPeople,
  listTripsForUser,
  removeTripMember,
  searchPeople,
  searchTripsForUser,
  setTripCurrency,
  updateItineraryItem,
} from "@travel-buddy/db";
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { computeBalances, currencies, simplifyDebts } from "@travel-buddy/validators";
import { z } from "zod";

const tripId = z.uuid();
const day = z.string().regex(/^\d{4}-\d{2}-\d{2}$/);
const amount = z.string().trim().regex(/^\d+(\.\d{1,2})?$/);
const people = z.array(z.string().trim().min(1)).min(1);

function json(value: unknown) {
  return { content: [{ type: "text" as const, text: JSON.stringify(value) }] };
}

function failure(error: unknown) {
  const message = error instanceof Error ? error.message : "That did not work.";
  return { isError: true as const, content: [{ type: "text" as const, text: message }] };
}

function dayText(value: unknown) {
  return String(value).slice(0, 10);
}

export function createTravelMcpServer(userId: string) {
  const server = new McpServer(
    { name: "travel-buddy", version: "1.0.0" },
    {
      instructions:
        "These tools act as the signed-in traveler. Call list_trips or search, then get_trip, before changing a trip. Amounts are decimal strings such as 42.50. Dates are YYYY-MM-DD. People are user ids from that trip.",
    },
  );

  server.registerTool("list_trips", { description: "List the trips this traveler belongs to." }, async () => {
    try {
      const trips = await listTripsForUser(userId);
      return json(
        trips.map((trip) => ({
          id: trip.id,
          title: trip.title,
          destination: trip.destination,
          startDate: dayText(trip.startDate),
          endDate: dayText(trip.endDate),
          role: trip.role,
        })),
      );
    } catch (error) {
      return failure(error);
    }
  });

  server.registerTool(
    "get_trip",
    {
      description: "Read one trip: people, stops, expenses, payments, and who should settle.",
      inputSchema: { tripId },
    },
    async ({ tripId: id }) => {
      try {
        const trip = await getTripForMember(userId, id);
        if (!trip) return failure(new Error("You are not on this trip."));
        const [members, stops, ledger] = await Promise.all([
          listTripPeople(id),
          listItinerary(id),
          getTripLedger(id),
        ]);
        const balances = computeBalances(ledger.expenses, ledger.settlements);
        const debts = simplifyDebts(balances).map((payment) => ({
          fromUser: payment.fromUser,
          fromName: ledger.names[payment.fromUser] ?? "",
          toUser: payment.toUser,
          toName: ledger.names[payment.toUser] ?? "",
          amountCents: payment.amountCents,
        }));
        return json({
          id: trip.id,
          title: trip.title,
          destination: trip.destination,
          startDate: dayText(trip.startDate),
          endDate: dayText(trip.endDate),
          role: trip.role,
          currency: ledger.currency,
          people: members,
          stops,
          expenses: ledger.expenses,
          payments: ledger.settlements,
          debts,
        });
      } catch (error) {
        return failure(error);
      }
    },
  );

  server.registerTool(
    "create_trip",
    {
      description: "Create a trip and join it as the owner.",
      inputSchema: {
        title: z.string().trim().min(1).max(80),
        destination: z.string().trim().min(1).max(80),
        startDate: day,
        endDate: day,
      },
    },
    async (input) => {
      try {
        if (input.endDate < input.startDate) return failure(new Error("The end date is before the start date."));
        const created = await createTripForUser(input, userId);
        return json({ id: created.id });
      } catch (error) {
        return failure(error);
      }
    },
  );

  server.registerTool(
    "search",
    {
      description: "Find people by name or city, and this traveler's trips by title or destination.",
      inputSchema: { query: z.string().trim().min(1).max(80) },
    },
    async ({ query }) => {
      try {
        const [foundPeople, trips] = await Promise.all([
          searchPeople(query),
          searchTripsForUser(userId, query),
        ]);
        return json({
          people: foundPeople,
          trips: trips.map((trip) => ({
            ...trip,
            startDate: dayText(trip.startDate),
            endDate: dayText(trip.endDate),
          })),
        });
      } catch (error) {
        return failure(error);
      }
    },
  );

  const stopFields = {
    day,
    startTime: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/).or(z.literal("")),
    title: z.string().trim().min(1).max(120),
    location: z.string().trim().max(120),
    details: z.string().trim().max(500),
    participants: people,
  };

  server.registerTool(
    "add_stop",
    {
      description: "Add a stop to a trip itinerary. startTime is HH:MM or an empty string.",
      inputSchema: { tripId, ...stopFields },
    },
    async ({ tripId: id, ...input }) => {
      try {
        await addItineraryItem(userId, id, input);
        return json({ ok: true });
      } catch (error) {
        return failure(error);
      }
    },
  );

  server.registerTool(
    "update_stop",
    {
      description: "Replace a stop on a trip itinerary.",
      inputSchema: { tripId, stopId: z.uuid(), ...stopFields },
    },
    async ({ tripId: id, stopId, ...input }) => {
      try {
        await updateItineraryItem(userId, id, stopId, input);
        return json({ ok: true });
      } catch (error) {
        return failure(error);
      }
    },
  );

  server.registerTool(
    "delete_stop",
    {
      description: "Remove a stop from a trip itinerary.",
      inputSchema: { tripId, stopId: z.uuid() },
    },
    async ({ tripId: id, stopId }) => {
      try {
        await deleteItineraryItem(userId, id, stopId);
        return json({ ok: true });
      } catch (error) {
        return failure(error);
      }
    },
  );

  server.registerTool(
    "add_expense",
    {
      description:
        "Add an expense split equally among the given people. amount is a decimal string. paidBy and participants are user ids.",
      inputSchema: {
        tripId,
        title: z.string().trim().min(1).max(80),
        amount,
        category: z.string().trim().min(1).max(40).optional(),
        spentOn: day,
        paidBy: z.string().trim().min(1),
        participants: people,
      },
    },
    async ({ tripId: id, category, ...input }) => {
      try {
        await addExpense(userId, id, {
          ...input,
          category: category ?? "General",
          splitType: "equal",
          values: {},
        });
        return json({ ok: true });
      } catch (error) {
        return failure(error);
      }
    },
  );

  server.registerTool(
    "delete_expense",
    {
      description: "Delete an expense from a trip.",
      inputSchema: { tripId, expenseId: z.uuid() },
    },
    async ({ tripId: id, expenseId }) => {
      try {
        await deleteExpense(userId, id, expenseId);
        return json({ ok: true });
      } catch (error) {
        return failure(error);
      }
    },
  );

  server.registerTool(
    "record_payment",
    {
      description: "Record that one person paid another. This settles a balance. It is not a new expense.",
      inputSchema: {
        tripId,
        fromUser: z.string().trim().min(1),
        toUser: z.string().trim().min(1),
        amount,
      },
    },
    async ({ tripId: id, ...input }) => {
      try {
        await addSettlement(userId, id, input);
        return json({ ok: true });
      } catch (error) {
        return failure(error);
      }
    },
  );

  server.registerTool(
    "delete_payment",
    {
      description: "Delete a recorded payment.",
      inputSchema: { tripId, paymentId: z.uuid() },
    },
    async ({ tripId: id, paymentId }) => {
      try {
        await deleteSettlement(userId, id, paymentId);
        return json({ ok: true });
      } catch (error) {
        return failure(error);
      }
    },
  );

  server.registerTool(
    "set_currency",
    {
      description: `Set the trip currency. One of ${Object.keys(currencies).join(", ")}.`,
      inputSchema: { tripId, currency: z.string().trim().min(1) },
    },
    async ({ tripId: id, currency }) => {
      try {
        await setTripCurrency(userId, id, currency);
        return json({ ok: true });
      } catch (error) {
        return failure(error);
      }
    },
  );

  server.registerTool(
    "invite_person",
    {
      description: "Add a person who already has an account to a trip. userId comes from search.",
      inputSchema: { tripId, userId: z.uuid() },
    },
    async ({ tripId: id, userId: memberId }) => {
      try {
        await addTripMember(userId, id, memberId);
        return json({ ok: true });
      } catch (error) {
        return failure(error);
      }
    },
  );

  server.registerTool(
    "remove_person",
    {
      description: "Remove a person from a trip. The owner cannot be removed.",
      inputSchema: { tripId, userId: z.uuid() },
    },
    async ({ tripId: id, userId: memberId }) => {
      try {
        await removeTripMember(userId, id, memberId);
        return json({ ok: true });
      } catch (error) {
        return failure(error);
      }
    },
  );

  return server;
}
