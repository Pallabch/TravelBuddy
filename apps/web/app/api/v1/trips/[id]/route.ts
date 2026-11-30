import {
  getChecklist,
  getLuggage,
  getTripForMember,
  getTripLedger,
  listDocuments,
  listItinerary,
  listPersonalDocuments,
  listTickets,
  listTripPeople,
} from "@travel-buddy/db";
import { computeBalances, simplifyDebts } from "@travel-buddy/validators";
import { actor, denied, isUuid } from "@/app/api/v1/_http";

export const dynamic = "force-dynamic";

export async function GET(
  _request: Request,
  { params }: { params: Promise<{ id: string }> },
) {
  const user = await actor();
  if (!user) return denied();

  const { id } = await params;
  if (!isUuid(id)) {
    return Response.json({ error: "That trip was not found." }, { status: 404 });
  }

  const trip = await getTripForMember(user.id, id);
  if (!trip) {
    return Response.json({ error: "That trip was not found." }, { status: 404 });
  }

  const [people, stops, tickets, documents, personalDocuments, ledger, checklist, luggage] = await Promise.all([
    listTripPeople(id),
    listItinerary(id),
    listTickets(id),
    listDocuments(id),
    listPersonalDocuments(user.id),
    getTripLedger(id),
    getChecklist(user.id, id),
    getLuggage(user.id, id),
  ]);

  const balances = computeBalances(ledger.expenses, ledger.settlements);
  const debts = simplifyDebts(balances).map((payment) => ({
    fromUser: payment.fromUser,
    fromName: ledger.names[payment.fromUser] ?? "Someone",
    toUser: payment.toUser,
    toName: ledger.names[payment.toUser] ?? "Someone",
    amountCents: payment.amountCents,
  }));

  return Response.json({
    trip: {
      id: trip.id,
      title: trip.title,
      destination: trip.destination,
      startDate: String(trip.startDate).slice(0, 10),
      endDate: String(trip.endDate).slice(0, 10),
      role: trip.role,
      hasCover: Boolean(trip.coverKey),
    },
    me: user.id,
    people,
    stops: stops.map((stop) => ({
      id: stop.id,
      day: stop.day,
      startTime: stop.startTime ? String(stop.startTime).slice(0, 5) : "",
      title: stop.title,
      location: stop.location,
      details: stop.details,
      participants: stop.participants,
    })),
    tickets: tickets.map((ticket) => ({ id: ticket.id, name: ticket.name, description: ticket.description })),
    documents: documents.map((document) => ({
      id: document.id,
      name: document.name,
      description: document.description,
      category: document.category,
      uploadedBy: document.uploadedBy,
      uploaderName: document.uploaderName,
      createdAt: document.createdAt,
    })),
    personalDocuments: personalDocuments.map((document) => ({
      id: document.id,
      name: document.name,
      description: document.description,
      category: document.category,
      createdAt: String(document.createdAt).slice(0, 10),
    })),
    expenses: {
      currency: ledger.currency,
      names: ledger.names,
      items: ledger.expenses.map((expense) => ({
        id: expense.id,
        title: expense.title,
        amountCents: expense.amountCents,
        paidBy: expense.paidBy,
        paidByName: ledger.names[expense.paidBy] ?? "Someone",
        category: expense.category,
        spentOn: expense.spentOn,
        splitType: expense.splitType,
        shares: expense.shares,
      })),
      settlements: ledger.settlements.map((settlement) => ({
        id: settlement.id,
        fromUser: settlement.fromUser,
        fromName: ledger.names[settlement.fromUser] ?? "Someone",
        toUser: settlement.toUser,
        toName: ledger.names[settlement.toUser] ?? "Someone",
        amountCents: settlement.amountCents,
      })),
      debts,
    },
    checklist,
    luggage: luggage ?? [],
  });
}
