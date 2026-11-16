import test, { after } from "node:test";
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import type { Prisma } from "@prisma/client";
import { db } from "../src/server/db";
import { saveListing, createRequest } from "../src/server/catalog";
import {
  startNegotiation,
  runNegotiation,
  termsHash,
} from "../src/server/negotiation";
import { getState } from "../src/server/queries";
after(() => db.$disconnect());
async function owner(role: string) {
  return db.user.create({
    data: {
      email: `${role}-${Date.now()}@valuation.test`,
      name: role,
      passwordHash: "unused",
      demo: true,
      agents: {
        create: [
          { role: "BUYER", name: "구매 AI" },
          { role: "SELLER", name: "판매 AI" },
        ],
      },
    },
  });
}
test("condition changes actual negotiated amounts, persists reasons and preserves private authority", async () => {
  const seller = await owner("condition-seller"),
    buyer = await owner("condition-buyer");
  const base = {
    title: "상태검증폰",
    description: "판매자가 등록한 제품 정보입니다.",
    category: "DIGITAL" as const,
    condition: "LIKE_NEW" as const,
    battery: 97,
    functionality: "WORKING" as const,
    repairHistory: "NONE" as const,
    components: "FULL" as const,
    image: "",
    askingPrice: 650000,
    minimumPrice: 350000,
    negotiable: true,
    region: "서울 성동구",
    shipping: true,
    shippingCost: 3000,
    strategy: "BALANCED" as const,
    platforms: ["INTERNAL" as const],
  };
  const good = await saveListing(seller.id, base);
  const worn = await saveListing(seller.id, {
    ...base,
    condition: "FAIR",
    battery: 78,
    repairHistory: "REPAIRED",
    components: "PARTIAL",
  });
  const tooHigh = await saveListing(seller.id, {
    ...base,
    condition: "FAIR",
    battery: 78,
    minimumPrice: 640000,
  });
  const request = await createRequest(buyer.id, {
    prompt: "상태검증폰 구매",
    keywords: ["상태검증폰"],
    maxBudget: 700000,
    openingPercent: 85,
    minBattery: 0,
    minCondition: "ANY",
    region: "",
    delivery: "SHIPPING",
    strategy: "BALANCED",
  });
  const sessions: Prisma.NegotiationSessionGetPayload<{ include: { offers: true; states: true } }>[] = [];
  for (const item of [good, worn, tooHigh]) {
    const started = await startNegotiation(buyer.id, request.id, item.id);
    await runNegotiation(buyer.id, started.id);
    sessions.push(
      await db.negotiationSession.findUniqueOrThrow({
        where: { id: started.id },
        include: { offers: true, states: true },
      }),
    );
  }
  assert.equal(sessions[0].status, "PENDING");
  assert.equal(sessions[1].status, "PENDING");
  assert.ok(sessions[1].agreedPrice! < sessions[0].agreedPrice!);
  assert.equal(sessions[2].status, "FAILED");
  assert.ok(
    sessions[1].offers.every(
      (o) => o.text.includes("배터리 78%") && o.text.includes("수리 이력 있음"),
    ),
  );
  assert.notEqual(
    termsHash(sessions[0]),
    termsHash({
      ...sessions[0],
      valuationSnapshot: sessions[1].valuationSnapshot,
    }),
  );
  const legacy = { ...sessions[0], valuationSnapshot: "", feePolicy: "" };
  assert.equal(
    termsHash(legacy),
    createHash("sha256")
      .update(
        JSON.stringify([
          legacy.id,
          legacy.listingId,
          legacy.termsVersion,
          legacy.agreedPrice,
          legacy.shippingCost,
          legacy.delivery,
          legacy.region,
        ]),
      )
      .digest("hex"),
  );
  await assert.rejects(
    saveListing(seller.id, { ...base, condition: "FAIR" }, good.id),
    /협상 이력/,
  );
  const publicSession = (await getState(seller.id)).sessions.find(
    (s) => s.id === sessions[1].id,
  )!;
  assert.ok(publicSession.valuation);
  for (const privateKey of [
    "states",
    "targetAmount",
    "limitAmount",
    "minimumPrice",
    "maxBudget",
  ])
    assert.equal(
      JSON.stringify(publicSession).includes(`"${privateKey}"`),
      false,
    );
});
