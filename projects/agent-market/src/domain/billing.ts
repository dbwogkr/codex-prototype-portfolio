export const billingPolicy = {
  version: "2026-10-27-test-v1",
  proMonthly: 29000,
  standardFeeBps: 300,
  proFeeBps: 200,
} as const;

export function feeAmount(price: number, basisPoints: number) {
  if (
    !Number.isSafeInteger(price) ||
    price < 0 ||
    price > 100000000 ||
    !Number.isInteger(basisPoints) ||
    basisPoints < 0 ||
    basisPoints > 10000
  )
    throw new Error("Invalid fee amount");
  return Math.ceil((price * basisPoints) / 10000);
}

export const billingDay = (date: Date) =>
  new Date(date.getTime() + 9 * 3600000).getUTCDate();
// Monthly periods follow Korea time; persist UTC instants and retain the original day.
export function nextPeriodEnd(start: Date, anchorDay = billingDay(start)) {
  const end = new Date(start.getTime() + 9 * 3600000);
  end.setUTCDate(1);
  end.setUTCMonth(end.getUTCMonth() + 1);
  const last = new Date(
    Date.UTC(end.getUTCFullYear(), end.getUTCMonth() + 1, 0),
  ).getUTCDate();
  end.setUTCDate(Math.min(anchorDay, last));
  return new Date(end.getTime() - 9 * 3600000);
}
