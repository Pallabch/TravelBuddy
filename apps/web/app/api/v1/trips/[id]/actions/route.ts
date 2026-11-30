import {
  addChecklistItem,
  addChecklistSection,
  addExpense,
  addItineraryItem,
  addLuggage,
  addLuggageItem,
  addLuggageSection,
  addSettlement,
  addTripMember,
  deleteChecklistItem,
  deleteChecklistSection,
  deleteExpense,
  deleteItineraryItem,
  deleteLuggage,
  deleteLuggageItem,
  deleteLuggageSection,
  deleteSettlement,
  deleteTrip,
  removeTripMember,
  renameLuggage,
  renameLuggageItem,
  renameLuggageSection,
  setChecklistTick,
  setLuggageItemPacked,
  setTripCurrency,
  updateChecklistItem,
  updateChecklistSection,
  updateExpense,
  updateItineraryItem,
} from "@travel-buddy/db";
import {
  checklistItemInput,
  checklistSectionInput,
  expenseInput,
  itineraryInput,
  luggageItemInput,
  luggageNameInput,
  luggageSectionInput,
  settlementInput,
} from "@travel-buddy/validators";
import { actor, denied, failure, invalid, isUuid } from "@/app/api/v1/_http";

export const dynamic = "force-dynamic";

type Body = Record<string, unknown>;

export async function POST(
  request: Request,
  { params }: { params: Promise<{ id: string }> },
) {
  const user = await actor();
  if (!user) return denied();
  const { id } = await params;
  if (!isUuid(id)) return invalid("That trip was not found.");

  const body = (await request.json().catch(() => null)) as Body | null;
  const op = body?.op;
  if (!body || typeof op !== "string") return invalid("That did not save.");

  try {
    switch (op) {
      case "addStop": {
        const parsed = itineraryInput.safeParse(body);
        if (!parsed.success) return invalid(parsed.error.issues[0]?.message ?? "Check the stop.");
        await addItineraryItem(user.id, id, parsed.data);
        return Response.json({ ok: true });
      }
      case "updateStop": {
        if (!isUuid(body.id)) return invalid("That stop is not on this trip.");
        const parsed = itineraryInput.safeParse(body);
        if (!parsed.success) return invalid(parsed.error.issues[0]?.message ?? "Check the stop.");
        await updateItineraryItem(user.id, id, body.id, parsed.data);
        return Response.json({ ok: true });
      }
      case "deleteStop": {
        if (!isUuid(body.id)) return invalid("That stop is not on this trip.");
        await deleteItineraryItem(user.id, id, body.id);
        return Response.json({ ok: true });
      }
      case "addExpense":
      case "updateExpense": {
        const parsed = expenseInput.safeParse(body);
        if (!parsed.success) return invalid(parsed.error.issues[0]?.message ?? "Check the expense.");
        if (op === "addExpense") await addExpense(user.id, id, parsed.data);
        else {
          if (!isUuid(body.id)) return invalid("That expense is not on this trip.");
          await updateExpense(user.id, id, body.id, parsed.data);
        }
        return Response.json({ ok: true });
      }
      case "deleteExpense": {
        if (!isUuid(body.id)) return invalid("That expense is not on this trip.");
        await deleteExpense(user.id, id, body.id);
        return Response.json({ ok: true });
      }
      case "addSettlement": {
        const parsed = settlementInput.safeParse(body);
        if (!parsed.success) return invalid(parsed.error.issues[0]?.message ?? "Check the payment.");
        await addSettlement(user.id, id, parsed.data);
        return Response.json({ ok: true });
      }
      case "deleteSettlement": {
        if (!isUuid(body.id)) return invalid("That payment is not on this trip.");
        await deleteSettlement(user.id, id, body.id);
        return Response.json({ ok: true });
      }
      case "setCurrency": {
        if (typeof body.currency !== "string") return invalid("Choose a currency.");
        await setTripCurrency(user.id, id, body.currency);
        return Response.json({ ok: true });
      }
      case "addMember": {
        if (!isUuid(body.userId)) return invalid("That person does not have an account.");
        await addTripMember(user.id, id, body.userId);
        return Response.json({ ok: true });
      }
      case "removeMember": {
        if (!isUuid(body.userId)) return invalid("That person is not on this trip.");
        await removeTripMember(user.id, id, body.userId);
        return Response.json({ ok: true });
      }
      case "deleteTrip": {
        await deleteTrip(user.id, id);
        return Response.json({ ok: true });
      }
      case "addChecklistSection":
      case "updateChecklistSection": {
        const parsed = checklistSectionInput.safeParse(body);
        if (!parsed.success) return invalid(parsed.error.issues[0]?.message ?? "Check the section.");
        if (op === "addChecklistSection") {
          const row = await addChecklistSection(user.id, id, parsed.data);
          return Response.json({ ok: true, id: row?.id });
        }
        if (!isUuid(body.id)) return invalid("That section is not on this trip.");
        await updateChecklistSection(user.id, id, body.id, parsed.data);
        return Response.json({ ok: true });
      }
      case "deleteChecklistSection": {
        if (!isUuid(body.id)) return invalid("That section is not on this trip.");
        await deleteChecklistSection(user.id, id, body.id);
        return Response.json({ ok: true });
      }
      case "addChecklistItem":
      case "updateChecklistItem": {
        const parsed = checklistItemInput.safeParse(body);
        if (!parsed.success) return invalid(parsed.error.issues[0]?.message ?? "Check the item.");
        if (op === "addChecklistItem") {
          if (!isUuid(body.sectionId)) return invalid("Choose a section.");
          await addChecklistItem(user.id, id, body.sectionId, parsed.data);
          return Response.json({ ok: true });
        }
        if (!isUuid(body.id)) return invalid("That item is not on this trip.");
        await updateChecklistItem(user.id, id, body.id, parsed.data);
        return Response.json({ ok: true });
      }
      case "deleteChecklistItem": {
        if (!isUuid(body.id)) return invalid("That item is not on this trip.");
        await deleteChecklistItem(user.id, id, body.id);
        return Response.json({ ok: true });
      }
      case "setChecklistTick": {
        if (!isUuid(body.id) || typeof body.checked !== "boolean") return invalid("That item is not on this trip.");
        await setChecklistTick(user.id, id, body.id, body.checked);
        return Response.json({ ok: true });
      }
      case "addLuggage":
      case "renameLuggage": {
        const parsed = luggageNameInput.safeParse(body);
        if (!parsed.success) return invalid(parsed.error.issues[0]?.message ?? "Name the luggage.");
        if (op === "addLuggage") {
          const row = await addLuggage(user.id, id, parsed.data);
          return Response.json({ ok: true, id: row?.id });
        }
        if (!isUuid(body.id)) return invalid("That bag is not on this trip.");
        await renameLuggage(user.id, id, body.id, parsed.data);
        return Response.json({ ok: true });
      }
      case "deleteLuggage": {
        if (!isUuid(body.id)) return invalid("That bag is not on this trip.");
        await deleteLuggage(user.id, id, body.id);
        return Response.json({ ok: true });
      }
      case "addLuggageSection":
      case "renameLuggageSection": {
        const parsed = luggageSectionInput.safeParse(body);
        if (!parsed.success) return invalid(parsed.error.issues[0]?.message ?? "Name the section.");
        if (op === "addLuggageSection") {
          if (!isUuid(body.luggageId)) return invalid("Choose a bag.");
          await addLuggageSection(user.id, id, body.luggageId, parsed.data);
          return Response.json({ ok: true });
        }
        if (!isUuid(body.id)) return invalid("That section is not in this bag.");
        await renameLuggageSection(user.id, id, body.id, parsed.data);
        return Response.json({ ok: true });
      }
      case "deleteLuggageSection": {
        if (!isUuid(body.id)) return invalid("That section is not in this bag.");
        await deleteLuggageSection(user.id, id, body.id);
        return Response.json({ ok: true });
      }
      case "addLuggageItem": {
        const parsed = luggageItemInput.safeParse(body);
        if (!parsed.success) return invalid(parsed.error.issues[0]?.message ?? "Write the item.");
        if (!isUuid(body.luggageId)) return invalid("Choose a bag.");
        await addLuggageItem(user.id, id, body.luggageId, parsed.data);
        return Response.json({ ok: true });
      }
      case "renameLuggageItem": {
        const parsed = luggageItemInput.safeParse(body);
        if (!parsed.success) return invalid(parsed.error.issues[0]?.message ?? "Write the item.");
        if (!isUuid(body.id)) return invalid("That item is not in this bag.");
        await renameLuggageItem(user.id, id, body.id, parsed.data);
        return Response.json({ ok: true });
      }
      case "deleteLuggageItem": {
        if (!isUuid(body.id)) return invalid("That item is not in this bag.");
        await deleteLuggageItem(user.id, id, body.id);
        return Response.json({ ok: true });
      }
      case "setLuggagePacked": {
        if (!isUuid(body.id) || typeof body.packed !== "boolean") return invalid("That item is not in this bag.");
        await setLuggageItemPacked(user.id, id, body.id, body.packed);
        return Response.json({ ok: true });
      }
      default:
        return invalid("That did not save.");
    }
  } catch (error) {
    return failure(error);
  }
}
