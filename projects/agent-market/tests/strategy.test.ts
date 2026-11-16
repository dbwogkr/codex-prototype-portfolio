import test from "node:test";
import assert from "node:assert/strict";
import {
  decide,
  validateDecision,
  type AgentPolicy,
} from "../src/domain/strategy";
import { parseIntent, rankListing } from "../src/domain/matching";

test("Korean intent extracts model, won budget and battery without fabricating products", () => {
  const intent = parseIntent(
    "아이폰 16을 60만원 정도에 사고 싶어. 배터리 90% 이상, 큰 흠집 없는 제품",
  );
  assert.equal(intent.suggestedBudget, 600000);
  assert.deepEqual(intent.keywords, ["아이폰", "16"]);
  assert.equal(intent.minBattery, 90);
  assert.equal(intent.minCondition, "GOOD");
});
test("no arbitrary instruction in text can override price authority", () => {
  assert.throws(() =>
    validateDecision({ role: "BUYER", limitAmount: 600000 } as AgentPolicy, {
      kind: "PROPOSE",
      price: 900000,
    }),
  );
  assert.throws(() =>
    validateDecision({ role: "SELLER", limitAmount: 620000 } as AgentPolicy, {
      kind: "PROPOSE",
      price: 1,
    }),
  );
});
function negotiate(floor: number, cap: number, negotiable = true) {
  const buyer: AgentPolicy = {
    role: "BUYER",
    limitAmount: cap,
    openingAmount: Math.floor(cap * 0.85),
    strategy: "BALANCED",
    negotiable: true,
    decisionCount: 0,
    lastOffer: null,
  };
  const seller: AgentPolicy = {
    role: "SELLER",
    limitAmount: floor,
    openingAmount: 650000,
    strategy: "BALANCED",
    negotiable,
    decisionCount: 0,
    lastOffer: null,
  };
  let previous:
    { kind: "PROPOSE" | "ACCEPT" | "DECLINE"; price: number } | undefined;
  for (let turn = 0; turn < 12; turn++) {
    const p = turn % 2 === 0 ? buyer : seller;
    const next = decide(p, previous);
    validateDecision(p, next);
    if (next.kind !== "PROPOSE") return next;
    p.lastOffer = next.price;
    p.decisionCount++;
    previous = next;
  }
  return { kind: "DECLINE", price: 0 };
}
test("independent policies reach a legal agreement when ranges overlap", () => {
  const result = negotiate(580000, 620000);
  assert.equal(result.kind, "ACCEPT");
  assert.ok(result.price >= 580000 && result.price <= 620000);
});
test("no overlap fails within the turn limit", () =>
  assert.equal(negotiate(620000, 600000).kind, "DECLINE"));
test("fixed price is never discounted", () => {
  assert.equal(negotiate(650000, 640000, false).kind, "DECLINE");
  assert.equal(negotiate(650000, 680000, false).price, 650000);
});
test("matching excludes wrong models and known poor batteries", () => {
  const req = {
    keywords: "아이폰|16",
    maxBudget: 600000,
    minBattery: 90,
    minCondition: "GOOD",
    delivery: "ANY",
    region: "",
  };
  const item = {
    title: "아이폰 15",
    description: "",
    askingPrice: 620000,
    condition: "GOOD",
    battery: 99,
    shipping: true,
    shippingCost: 3000,
    region: "서울 성동구",
  };
  assert.equal(rankListing(req, item), null);
  assert.equal(
    rankListing(req, { ...item, title: "아이폰 16", battery: 80 }),
    null,
  );
  assert.ok(rankListing(req, { ...item, title: "아이폰 16" })?.score);
});
