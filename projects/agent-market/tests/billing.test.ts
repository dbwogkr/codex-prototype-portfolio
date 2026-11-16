import test, { before, after } from "node:test";
import assert from "node:assert/strict";
import { db, atomic } from "../src/server/db";
import { billingPolicy, feeAmount } from "../src/domain/billing";
import {
  beginSubscription,
  changeSubscription,
  getBilling,
  sellerFeeSnapshot,
  dueRenewalOrders,
  checkoutInfo,
} from "../src/server/billing";
import {
  payOrder,
  reconcileOrder,
  runRenewals,
} from "../src/server/billing-payments";
import { billingMode } from "../src/server/billing-config";
import {
  encryptBillingKey,
  decryptBillingKey,
  verifiedPayment,
} from "../src/server/toss";
import {
  termsHash,
  startNegotiation,
  runNegotiation,
} from "../src/server/negotiation";
import { saveListing, createRequest } from "../src/server/catalog";
import {
  attestTransaction,
  decideApproval,
  reviseTerms,
} from "../src/server/transactions";
let n = 0;
async function owner(demo = true) {
  return db.user.create({
    data: {
      email: `billing-${Date.now()}-${++n}@test.invalid`,
      name: "과금 검증",
      passwordHash: "unused",
      demo,
      agents: {
        create: [
          { name: "구매", role: "BUYER" },
          { name: "판매", role: "SELLER" },
        ],
      },
    },
  });
}
before(() => {
  process.env.BILLING_MODE = "SIMULATION";
  process.env.DEMO_MODE = "true";
  process.env.APP_ORIGIN = "http://127.0.0.1:3210";
});
after(async () => {
  await db.$disconnect();
});

test("simulation cannot charge real accounts or work on a public hostname", async () => {
  const u = await owner(false);
  await assert.rejects(beginSubscription(u.id, billingPolicy.version), /데모/);
  process.env.APP_ORIGIN = "https://example.com";
  assert.equal(billingMode(), "OFF");
  await assert.rejects(beginSubscription(u.id, billingPolicy.version), /준비/);
  process.env.APP_ORIGIN = "http://127.0.0.1:3210";
});
test("duplicate subscription requests reuse an order; payment grants and cancellation preserves the paid period", async () => {
  const u = await owner(),
    other = await owner();
  const [a, b] = await Promise.all([
    beginSubscription(u.id, billingPolicy.version),
    beginSubscription(u.id, billingPolicy.version),
  ]);
  assert.equal(a.orderId, b.orderId);
  assert.equal((await getBilling(u.id)).pro, false);
  await assert.rejects(payOrder(other.id, a.orderId), /찾을 수/);
  await payOrder(u.id, a.orderId);
  await payOrder(u.id, a.orderId);
  assert.equal(
    await db.billingOrder.count({ where: { userId: u.id, status: "PAID" } }),
    1,
  );
  assert.equal((await getBilling(u.id)).pro, true);
  assert.equal((await atomic((tx) => sellerFeeSnapshot(tx, u.id))).feeBps, 200);
  await changeSubscription(u.id, true);
  assert.equal((await getBilling(u.id)).pro, true);
  await changeSubscription(u.id, false);
  assert.equal((await getBilling(u.id)).subscription!.cancelAtPeriodEnd, false);
  await changeSubscription(u.id, true);
  await db.subscription.updateMany({
    where: { userId: u.id },
    data: { periodEnd: new Date(Date.now() - 1000) },
  });
  await dueRenewalOrders();
  assert.equal((await getBilling(u.id)).pro, false);
  assert.equal((await getBilling(u.id)).subscription!.status, "CANCELLED");
});
test("a failed payment grants no access and an expired subscription has no discount", async () => {
  const u = await owner();
  const a = await beginSubscription(u.id, billingPolicy.version);
  await assert.rejects(payOrder(u.id, a.orderId, { simulateFailure: true }));
  assert.equal((await getBilling(u.id)).pro, false);
  const b = await beginSubscription(u.id, billingPolicy.version);
  assert.notEqual(a.orderId, b.orderId);
  await payOrder(u.id, b.orderId);
  await db.subscription.updateMany({
    where: { userId: u.id },
    data: { periodEnd: new Date(Date.now() - 1000) },
  });
  assert.equal((await atomic((tx) => sellerFeeSnapshot(tx, u.id))).feeBps, 300);
  await Promise.all([runRenewals(), runRenewals()]);
  assert.equal(
    await db.billingOrder.count({ where: { userId: u.id, status: "PAID" } }),
    2,
  );
  assert.equal((await getBilling(u.id)).pro, true);
});
test("fees remain in signed terms, survive a plan change and produce exactly one completed-trade invoice", async () => {
  const seller = await owner(),
    buyer = await owner();
  const l = await saveListing(seller.id, {
    title: "수수료검증폰",
    description: "수수료 검증용 상품입니다",
    category: "DIGITAL",
    image: "",
    condition: "GOOD",
    battery: 95,
    askingPrice: 650000,
    minimumPrice: 580000,
    negotiable: true,
    region: "서울 성동구",
    shipping: true,
    shippingCost: 3000,
    strategy: "BALANCED",
    platforms: ["INTERNAL"],
  });
  const r = await createRequest(buyer.id, {
    prompt: "수수료검증폰 구매",
    keywords: ["수수료검증폰"],
    maxBudget: 630000,
    openingPercent: 85,
    minBattery: 0,
    minCondition: "ANY",
    region: "",
    delivery: "SHIPPING",
    strategy: "BALANCED",
  });
  const start = await startNegotiation(buyer.id, r.id, l.id);
  await runNegotiation(buyer.id, start.id);
  let s = await db.negotiationSession.findUniqueOrThrow({
    where: { id: start.id },
  });
  assert.equal(s.status, "PENDING");
  assert.equal(s.feeBps, 300);
  assert.notEqual(termsHash(s), termsHash({ ...s, feeBps: 200 }));
  await decideApproval(buyer.id, s.id, 1, "APPROVE");
  await reviseTerms(seller.id, s.id, {
    version: 1,
    price: s.agreedPrice! + 1000,
    shippingCost: 3000,
    delivery: "SHIPPING",
    region: s.region,
  });
  await assert.rejects(decideApproval(buyer.id, s.id, 1, "APPROVE"), /변경/);
  const p = await beginSubscription(seller.id, billingPolicy.version);
  await payOrder(seller.id, p.orderId);
  s = await db.negotiationSession.findUniqueOrThrow({ where: { id: s.id } });
  assert.equal(s.feeBps, 300);
  await decideApproval(buyer.id, s.id, 2, "APPROVE");
  await decideApproval(seller.id, s.id, 2, "APPROVE");
  const t = await db.transaction.findUniqueOrThrow({
    where: { sessionId: s.id },
  });
  assert.equal(t.feeAmount, feeAmount(t.price, 300));
  assert.equal(
    await db.billingOrder.count({ where: { transactionId: t.id } }),
    0,
  );
  for (const [who, action] of [
    [buyer.id, "PAID"],
    [seller.id, "PAID"],
    [seller.id, "DELIVERED"],
    [buyer.id, "DELIVERED"],
    [buyer.id, "DELIVERED"],
  ])
    await attestTransaction(who, t.id, action);
  const fees = await db.billingOrder.findMany({
    where: { transactionId: t.id },
  });
  assert.equal(fees.length, 1);
  assert.equal(fees[0].amount, t.feeAmount);
  await assert.rejects(checkoutInfo(buyer.id, fees[0].id), /찾을 수/);
  await payOrder(seller.id, fees[0].id);
  assert.equal(
    (await getBilling(seller.id)).orders.find((o) => o.id === fees[0].id)!
      .status,
    "PAID",
  );
});
test("billing keys are authenticated ciphertext bound to a subscription", () => {
  process.env.BILLING_ENCRYPTION_KEY = "ab".repeat(32);
  const encrypted = encryptBillingKey("not-a-real-billing-key", "owner-one");
  assert.equal(encrypted.includes("not-a-real"), false);
  assert.equal(
    decryptBillingKey(encrypted, "owner-one"),
    "not-a-real-billing-key",
  );
  assert.throws(() => decryptBillingKey(encrypted, "owner-two"));
});

test("canceling before a queued renewal is charged voids it and permits later re-enrollment", async () => {
  const u = await owner();
  const o = await beginSubscription(u.id, billingPolicy.version);
  await payOrder(u.id, o.orderId);
  const s = await db.subscription.findUniqueOrThrow({
    where: { userId_mode: { userId: u.id, mode: "SIMULATION" } },
  });
  await db.billingOrder.create({
    data: {
      userId: u.id,
      subscriptionId: s.id,
      mode: "SIMULATION",
      kind: "SUBSCRIPTION",
      amount: s.monthlyAmount,
      dedupeKey: `queued-${s.id}`,
      periodStart: s.periodEnd,
    },
  });
  await changeSubscription(u.id, true);
  assert.equal(
    await db.billingOrder.count({ where: { userId: u.id, status: "VOID" } }),
    1,
  );
  await db.subscription.update({
    where: { id: s.id },
    data: { periodEnd: new Date(Date.now() - 1000) },
  });
  await dueRenewalOrders();
  const fresh = await beginSubscription(u.id, billingPolicy.version);
  assert.notEqual(fresh.orderId, o.orderId);
  await payOrder(u.id, fresh.orderId);
  assert.equal((await getBilling(u.id)).pro, true);
});

test("a due renewal can still be cancelled before the charge is claimed", async () => {
  const u = await owner();
  const first = await beginSubscription(u.id, billingPolicy.version);
  await payOrder(u.id, first.orderId);
  await db.subscription.updateMany({
    where: { userId: u.id },
    data: { periodEnd: new Date(Date.now() - 1000) },
  });
  const queued = await dueRenewalOrders();
  const renewal = await db.billingOrder.findFirstOrThrow({
    where: { userId: u.id, id: { in: queued } },
  });
  await changeSubscription(u.id, true);
  await assert.rejects(payOrder(u.id, renewal.id));
  assert.equal((await getBilling(u.id)).subscription!.status, "CANCELLED");
  assert.equal(
    await db.billingOrder.count({ where: { userId: u.id, status: "PAID" } }),
    1,
  );
});

test("Toss payment identity and amount must match; raw keys and provider payloads stay out of state", async () => {
  const u = await owner(false),
    fetchBefore = global.fetch;
  process.env.BILLING_MODE = "TOSS_TEST";
  process.env.TOSS_CLIENT_KEY = "test_ck_contract_fixture";
  process.env.TOSS_SECRET_KEY = "test_sk_contract_fixture";
  process.env.BILLING_ENCRYPTION_KEY = "cd".repeat(32);
  let charges = 0;
  try {
    const order = await beginSubscription(u.id, billingPolicy.version);
    global.fetch = async (input, init) => {
      const path = String(input);
      const body = JSON.parse(init?.body as string);
      assert.ok((init?.headers as Record<string, string>)["Idempotency-Key"]);
      if (path.endsWith("/issue"))
        return Response.json({
          customerKey: order.customerKey,
          billingKey: "contract-billing-key",
        });
      charges++;
      assert.equal(body.amount, 29000);
      assert.equal(body.orderId, order.orderId);
      return Response.json({
        orderId: order.orderId,
        totalAmount: 29000,
        currency: "KRW",
        status: "DONE",
        paymentKey: "contract-payment-key",
        receipt: { url: "javascript:alert(1)" },
      });
    };
    await assert.rejects(
      payOrder(u.id, order.orderId, { authKey: "auth", customerKey: "wrong" }),
      /일치/,
    );
    await payOrder(u.id, order.orderId, {
      authKey: "auth",
      customerKey: order.customerKey,
    });
    await payOrder(u.id, order.orderId, {
      authKey: "auth",
      customerKey: order.customerKey,
    });
    assert.equal(charges, 1);
    const state = await getBilling(u.id);
    assert.equal(state.pro, true);
    assert.equal(state.orders[0].receiptUrl, null);
    assert.equal(JSON.stringify(state).includes("contract-billing-key"), false);
    assert.equal(JSON.stringify(state).includes("contract-payment-key"), false);
    const s = await db.subscription.findUniqueOrThrow({
      where: { userId_mode: { userId: u.id, mode: "TOSS_TEST" } },
    });
    assert.notEqual(s.billingKeyCipher, "contract-billing-key");
    process.env.BILLING_MODE = "SIMULATION";
    assert.equal((await getBilling(u.id)).pro, false);
  } finally {
    global.fetch = fetchBefore;
    process.env.BILLING_MODE = "SIMULATION";
  }
  for (const diff of [
    { totalAmount: 1 },
    { orderId: "another" },
    { currency: "USD" },
    { status: "READY" },
  ])
    assert.throws(() =>
      verifiedPayment(
        {
          orderId: "our-order",
          totalAmount: 29000,
          currency: "KRW",
          status: "DONE",
          paymentKey: "p",
          ...diff,
        },
        { id: "our-order", amount: 29000 },
      ),
    );
});

test("an ambiguous provider response reconciles by lookup without a second charge", async () => {
  const u = await owner(false),
    fetchBefore = global.fetch;
  process.env.BILLING_MODE = "TOSS_TEST";
  let charges = 0;
  try {
    const order = await beginSubscription(u.id, billingPolicy.version);
    global.fetch = async (input, init) => {
      if (String(input).endsWith("/issue"))
        return Response.json({
          customerKey: order.customerKey,
          billingKey: "uncertain-key",
        });
      if (init?.method === "GET")
        return Response.json({
          orderId: order.orderId,
          totalAmount: order.amount,
          currency: "KRW",
          status: "DONE",
          paymentKey: "reconciled-key",
        });
      charges++;
      throw new Error("connection lost after charge");
    };
    await assert.rejects(
      payOrder(u.id, order.orderId, {
        authKey: "auth",
        customerKey: order.customerKey,
      }),
    );
    assert.equal((await getBilling(u.id)).orders[0].status, "REVIEW");
    assert.equal((await getBilling(u.id)).pro, false);
    await payOrder(u.id, order.orderId);
    assert.equal(charges, 1);
    assert.equal((await getBilling(u.id)).pro, true);
    global.fetch = async () =>
      Response.json({
        orderId: order.orderId,
        totalAmount: order.amount,
        currency: "KRW",
        status: "CANCELED",
      });
    await reconcileOrder(u.id, order.orderId);
    assert.equal((await getBilling(u.id)).pro, false);
    assert.equal((await getBilling(u.id)).orders[0].status, "REFUNDED");
  } finally {
    global.fetch = fetchBefore;
    process.env.BILLING_MODE = "SIMULATION";
  }
});
