import test from "node:test";
import assert from "node:assert/strict";
import { feeAmount, nextPeriodEnd } from "../src/domain/billing";

test("seller fee excludes shipping, rounds up whole KRW and rejects invalid amounts", () => {
  assert.equal(feeAmount(600000, 300), 18000);
  assert.equal(feeAmount(600000, 200), 12000);
  assert.equal(feeAmount(1001, 300), 31);
  assert.equal(feeAmount(100000000, 300), 3000000);
  assert.equal(feeAmount(600000, 0), 0);
  for (const [p, b] of [
    [-1, 300],
    [NaN, 300],
    [1.2, 300],
    [1000, 10001],
  ])
    assert.throws(() => feeAmount(p, b));
});

test("monthly renewal clamps February then restores the original anchor day", () => {
  const jan = new Date("2027-01-31T03:00:00Z");
  const feb = nextPeriodEnd(jan, 31);
  assert.equal(feb.toISOString(), "2027-02-28T03:00:00.000Z");
  assert.equal(
    nextPeriodEnd(feb, 31).toISOString(),
    "2027-03-31T03:00:00.000Z",
  );
  assert.equal(
    nextPeriodEnd(new Date("2028-01-31T03:00:00Z"), 31).getUTCDate(),
    29,
  );
  assert.equal(
    nextPeriodEnd(new Date("2027-01-30T18:00:00Z")).toISOString(),
    "2027-02-27T18:00:00.000Z",
  );
});
