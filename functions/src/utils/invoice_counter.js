import Counter from "../models/Counter.js";

/**
 * Returns the next sequential invoice number for Sales.
 * This is atomic and safe even under concurrent requests.
 *
 * 1 → 2 → ... → 999 → 1000 → 1001 → 10001 → ...
 */
async function getNextInvoiceNumber(userId, session) {
  const counter = await Counter.findOneAndUpdate(
    { name: "sale_invoice", userId },
    { $inc: { seq: 1 } },
    {
      new: true,
      upsert: true,
      session,
    }
  );

  return counter.seq; // 1,2,3,...999,1000,1001,10000...
}

/**
 * Optional formatter for UI (do NOT store padded value in DB)
 * 1   -> 001
 * 12  -> 012
 * 999 -> 999
 * 1000 -> 1000
 */
function formatInvoiceNumber(num) {
  if (num < 1000) return String(num).padStart(3, "0");
  return String(num);
}

export { getNextInvoiceNumber, formatInvoiceNumber };
