import test, { before, after } from "node:test";
import assert from "node:assert/strict";
import { db } from "../src/server/db";
import { seedDemo } from "../prisma/seed";
import { createRequest, saveListing } from "../src/server/catalog";
import {
  startNegotiation,
  runNegotiation,
  stepNegotiation,
} from "../src/server/negotiation";
import {
  decideApproval,
  reviseTerms,
  attestTransaction,
} from "../src/server/transactions";
import { getState } from "../src/server/queries";
import { rateLimit, authSource } from "../src/server/rate-limit";
import {
  authenticate,
  createLogin,
  hashPassword,
  changePassword,
} from "../src/server/auth";
import { readListingImage } from "../src/server/images";
before(async () => {
  await seedDemo(false);
});
after(async () => {
  await db.$disconnect();
});
const seller = "demo-seller-1",
  buyer = "demo-buyer-1",
  other = "demo-buyer-2";
async function listing(title = "검증폰 16") {
  return saveListing(seller, {
    title,
    description: "자동화 테스트용 상품입니다.",
    category: "DIGITAL",
    image: "",
    condition: "LIKE_NEW",
    battery: 96,
    askingPrice: 650000,
    minimumPrice: 580000,
    negotiable: true,
    region: "서울 성동구",
    shipping: true,
    shippingCost: 3000,
    strategy: "BALANCED",
    platforms: ["INTERNAL"],
  });
}
async function request(user = buyer, budget = 620000, title = "검증폰") {
  return createRequest(user, {
    prompt: `${title} 구매`,
    keywords: [title],
    maxBudget: budget,
    openingPercent: 85,
    minBattery: 90,
    minCondition: "GOOD",
    region: "서울 성동구",
    delivery: "MEETUP",
    strategy: "BALANCED",
  });
}
async function agreed(user = buyer) {
  const l = await listing();
  const r = await request(user);
  const s = await startNegotiation(user, r.id, l.id);
  await runNegotiation(user, s.id);
  assert.equal(
    (await db.negotiationSession.findUniqueOrThrow({ where: { id: s.id } }))
      .status,
    "PENDING",
  );
  return { l, r, s };
}
test("seed includes 5 demo owners, 24 items and separate agents", async () => {
  assert.equal(await db.user.count({ where: { demo: true } }), 5);
  assert.ok((await db.listing.count()) >= 24);
  assert.equal(await db.agent.count(), 10);
});
test("no matches remain empty; no imaginary inventory is added", async () => {
  const before = await db.listing.count();
  const r = await request(buyer, 100000, "존재하지않는XYZ");
  assert.equal(
    await db.matchCandidate.count({ where: { requestId: r.id } }),
    0,
  );
  assert.equal(await db.listing.count(), before);
});
test("ownership and sensitive policy redaction hold on both sides", async () => {
  const { s, r } = await agreed();
  await assert.rejects(stepNegotiation(other, s.id), /찾을 수/);
  await assert.rejects(
    startNegotiation(other, r.id, "demo-item-01"),
    /찾을 수/,
  );
  const sellerState = await getState(seller);
  const visible = sellerState.sessions.find((x) => x.id === s.id)!;
  assert.ok(!("states" in visible));
  assert.ok(!("maxBudget" in visible));
  assert.ok(!("minimumPrice" in visible.listing));
  assert.ok(!JSON.stringify(visible).includes("limitAmount"));
  const buyerState = await getState(buyer);
  assert.ok(!JSON.stringify(buyerState.listings).includes("minimumPrice"));
  assert.ok(!JSON.stringify(sellerState.requests).includes(r.id));
});
test("one approval does not reserve stock; changed terms invalidate prior approval", async () => {
  const { s, l } = await agreed();
  const pending = await db.negotiationSession.findUniqueOrThrow({
    where: { id: s.id },
  });
  await decideApproval(buyer, s.id, 1, "APPROVE");
  assert.equal(
    (await db.listing.findUniqueOrThrow({ where: { id: l.id } })).status,
    "AVAILABLE",
  );
  await reviseTerms(seller, s.id, {
    version: 1,
    price: pending.agreedPrice! + 1000,
    shippingCost: 0,
    delivery: "MEETUP",
    region: "서울 성동구 성수역",
  });
  await assert.rejects(decideApproval(buyer, s.id, 1, "APPROVE"), /변경/);
  await decideApproval(seller, s.id, 2, "APPROVE");
  assert.equal(await db.transaction.count({ where: { sessionId: s.id } }), 0);
  await decideApproval(buyer, s.id, 2, "APPROVE");
  assert.equal(await db.transaction.count({ where: { sessionId: s.id } }), 1);
});
test("concurrent approvals are idempotent and prevent a second sale", async () => {
  const l = await listing();
  const r1 = await request();
  const r2 = await request(other);
  const a = await startNegotiation(buyer, r1.id, l.id),
    b = await startNegotiation(other, r2.id, l.id);
  await Promise.all([runNegotiation(buyer, a.id), runNegotiation(other, b.id)]);
  await Promise.all([
    decideApproval(buyer, a.id, 1, "APPROVE"),
    decideApproval(other, b.id, 1, "APPROVE"),
  ]);
  const results = await Promise.allSettled([
    decideApproval(seller, a.id, 1, "APPROVE"),
    decideApproval(seller, b.id, 1, "APPROVE"),
  ]);
  assert.equal(results.filter((r) => r.status === "fulfilled").length, 1);
  assert.equal(await db.transaction.count({ where: { listingId: l.id } }), 1);
  const transaction = await db.transaction.findFirstOrThrow({
    where: { listingId: l.id },
  });
  await decideApproval(seller, transaction.sessionId, 1, "APPROVE");
  assert.equal(await db.transaction.count({ where: { listingId: l.id } }), 1);
});
test("completion requires all four independent payment and handoff attestations", async () => {
  const { s } = await agreed();
  await decideApproval(buyer, s.id, 1, "APPROVE");
  await decideApproval(seller, s.id, 1, "APPROVE");
  const t = await db.transaction.findUniqueOrThrow({
    where: { sessionId: s.id },
  });
  await assert.rejects(attestTransaction(other, t.id, "PAID"), /찾을 수/);
  await attestTransaction(buyer, t.id, "PAID");
  await attestTransaction(buyer, t.id, "DELIVERED");
  await attestTransaction(seller, t.id, "PAID");
  assert.equal(
    (await db.transaction.findUniqueOrThrow({ where: { id: t.id } })).status,
    "CONFIRMED",
  );
  await assert.rejects(attestTransaction(seller, t.id, "CANCEL"), /취소/);
  await attestTransaction(seller, t.id, "DELIVERED");
  const auditCount = await db.auditLog.count({ where: { entityId: t.id } });
  await attestTransaction(seller, t.id, "DELIVERED");
  await attestTransaction(buyer, t.id, "PAID");
  await decideApproval(buyer, s.id, 1, "APPROVE");
  assert.equal(
    await db.auditLog.count({ where: { entityId: t.id } }),
    auditCount,
  );
  assert.equal(
    (await db.transaction.findUniqueOrThrow({ where: { id: t.id } })).status,
    "COMPLETED",
  );
});
test("non-overlapping authority fails and every message is persisted", async () => {
  const l = await listing();
  const r = await request(buyer, 400000);
  const s = await startNegotiation(buyer, r.id, l.id);
  await runNegotiation(buyer, s.id);
  const saved = await db.negotiationSession.findUniqueOrThrow({
    where: { id: s.id },
    include: { offers: true },
  });
  assert.equal(saved.status, "FAILED");
  assert.equal(saved.offers.length, saved.turnCount);
  assert.ok(saved.turnCount <= 12);
  assert.equal(saved.apiCalls, 0);
  for (const o of saved.offers) {
    assert.notEqual(o.fromAgentId, o.toAgentId);
    assert.ok(o.role === "BUYER" ? o.price <= 400000 : o.price >= 580000);
  }
});
test("rejection closes a negotiation without creating a transaction", async () => {
  const { s } = await agreed();
  await decideApproval(seller, s.id, 1, "REJECT");
  await assert.rejects(decideApproval(buyer, s.id, 1, "APPROVE"), /승인/);
  assert.equal(await db.transaction.count({ where: { sessionId: s.id } }), 0);
});
test("cancellation releases an unpaid reservation for a fresh request", async () => {
  const { s, l } = await agreed();
  await decideApproval(buyer, s.id, 1, "APPROVE");
  await decideApproval(seller, s.id, 1, "APPROVE");
  const t = await db.transaction.findUniqueOrThrow({
    where: { sessionId: s.id },
  });
  await attestTransaction(buyer, t.id, "CANCEL");
  await attestTransaction(buyer, t.id, "CANCEL");
  assert.equal(
    (await db.transaction.findUniqueOrThrow({ where: { id: t.id } }))
      .activeRequestId,
    null,
  );
  const r = await request(other);
  const next = await startNegotiation(other, r.id, l.id);
  await runNegotiation(other, next.id);
  await decideApproval(other, next.id, 1, "APPROVE");
  await decideApproval(seller, next.id, 1, "APPROVE");
  assert.equal(
    await db.transaction.count({
      where: { listingId: l.id, status: "CONFIRMED" },
    }),
    1,
  );
});

test("one request cannot confirm two different products, including simultaneous approvals", async () => {
  const a = await listing("단일구매검증 A"),
    b = await listing("단일구매검증 B");
  const r = await request(buyer, 620000, "단일구매검증");
  const x = await startNegotiation(buyer, r.id, a.id),
    y = await startNegotiation(buyer, r.id, b.id);
  await Promise.all([runNegotiation(buyer, x.id), runNegotiation(buyer, y.id)]);
  await Promise.all([
    decideApproval(buyer, x.id, 1, "APPROVE"),
    decideApproval(buyer, y.id, 1, "APPROVE"),
  ]);
  const results = await Promise.allSettled([
    decideApproval(seller, x.id, 1, "APPROVE"),
    decideApproval(seller, y.id, 1, "APPROVE"),
  ]);
  assert.equal(results.filter((r) => r.status === "fulfilled").length, 1);
  assert.equal(
    await db.transaction.count({ where: { session: { requestId: r.id } } }),
    1,
  );
  const winner = await db.transaction.findFirstOrThrow({
    where: { activeRequestId: r.id },
  });
  const loser = winner.listingId === a.id ? b : a;
  assert.equal(
    (await db.listing.findUniqueOrThrow({ where: { id: loser.id } })).status,
    "AVAILABLE",
  );
  assert.equal(
    (
      await db.negotiationSession.findUniqueOrThrow({
        where: {
          requestId_listingId: { requestId: r.id, listingId: loser.id },
        },
      })
    ).status,
    "CANCELLED",
  );
  // Simulate a pre-migration transaction: the relation guard must still protect it.
  await db.transaction.update({
    where: { id: winner.id },
    data: { activeRequestId: null },
  });
  const c = await listing("단일구매검증 C");
  await assert.rejects(startNegotiation(buyer, r.id, c.id), /이미 거래/);
});

test("rate limits are persistent, scoped, bounded under concurrency and expire", async () => {
  const results = await Promise.allSettled(
    Array.from({ length: 5 }, () => rateLimit("test", "account-a", 3, 60000)),
  );
  assert.equal(results.filter((r) => r.status === "fulfilled").length, 3);
  await db.$disconnect();
  await assert.rejects(
    rateLimit("test", "account-a", 3),
    (error: any) => error.status === 429 && error.retryAfter > 0,
  );
  await rateLimit("test", "account-b", 3);
  const rows = await db.rateLimit.findMany();
  assert.ok(rows.every((r) => /^[a-f0-9]{64}$/.test(r.key)));
  await db.rateLimit.updateMany({ data: { expiresAt: new Date(0) } });
  await rateLimit("test", "account-a", 3);
  const previous = process.env.TRUST_CLOUDFLARE_PROXY;
  try {
    process.env.TRUST_CLOUDFLARE_PROXY = "false";
    assert.equal(
      authSource(new Headers({ "cf-connecting-ip": "1.2.3.4" })),
      "local",
    );
    process.env.TRUST_CLOUDFLARE_PROXY = "true";
    assert.equal(
      authSource(new Headers({ "cf-connecting-ip": "1.2.3.4" })),
      "1.2.3.4",
    );
    assert.equal(
      authSource(new Headers({ "cf-connecting-ip": "forged" })),
      "local",
    );
  } finally {
    if (previous === undefined) delete process.env.TRUST_CLOUDFLARE_PROXY;
    else process.env.TRUST_CLOUDFLARE_PROXY = previous;
  }
});

test("password change invalidates all devices and a concurrently verified old login", async () => {
  const original = "old-password-for-test";
  const user = await db.user.create({
    data: {
      email: "security@example.test",
      name: "보안테스트",
      passwordHash: await hashPassword(original),
    },
  });
  const first = await createLogin(user.id),
    second = await createLogin(user.id);
  await assert.rejects(
    changePassword(user.id, "incorrect", "new-password-for-test"),
    /현재 비밀번호/,
  );
  assert.equal((await authenticate(first)).id, user.id);
  await changePassword(user.id, original, "new-password-for-test");
  await assert.rejects(authenticate(first), /만료/);
  await assert.rejects(authenticate(second), /만료/);
  await assert.rejects(createLogin(user.id, user.passwordHash), /변경/);
  await assert.rejects(
    changePassword(user.id, original, "another-password-test"),
    /현재 비밀번호/,
  );
});

test("image URLs remove inline payloads and private image access is checked", async () => {
  const l = await listing("사진권한검증");
  const image =
    "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jJ9sAAAAASUVORK5CYII=";
  await db.listing.update({ where: { id: l.id }, data: { image } });
  const state = await getState(buyer);
  assert.match(
    state.listings.find((x) => x.id === l.id)!.image,
    /^\/api\/images\//,
  );
  assert.ok(!JSON.stringify(state).includes(image));
  assert.equal((await readListingImage(buyer, l.id)).type, "image/png");
  await db.listing.update({
    where: { id: l.id },
    data: { status: "WITHDRAWN" },
  });
  await assert.rejects(readListingImage(other, l.id), /찾을 수/);
  assert.ok((await readListingImage(seller, l.id)).bytes.length > 0);
});
