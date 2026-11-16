import { db, atomic } from "./db";
import { ensure } from "./errors";
import { ownedOrder, dueRenewalOrders } from "./billing";
import { nextPeriodEnd, billingDay } from "../domain/billing";
import {
  tossRequest,
  verifiedPayment,
  encryptBillingKey,
  decryptBillingKey,
  TossError,
} from "./toss";

async function settle(
  orderId: string,
  paymentKey: string,
  receiptUrl: string | null,
) {
  return atomic(async (tx) => {
    const o = await tx.billingOrder.findUniqueOrThrow({
      where: { id: orderId },
    });
    if (o.status === "PAID") return { ok: true };
    ensure(
      ["PROCESSING", "REVIEW"].includes(o.status),
      409,
      "결제 처리 상태를 확인해 주세요.",
    );
    await tx.billingOrder.update({
      where: { id: o.id },
      data: { status: "PAID", paymentKey, receiptUrl, paidAt: new Date() },
    });
    if (o.subscriptionId) {
      ensure(o.periodStart && o.periodEnd, 409, "구독 기간 정보가 없습니다.");
      const s = await tx.subscription.findUniqueOrThrow({
        where: { id: o.subscriptionId },
      });
      await tx.subscription.update({
        where: { id: s.id },
        data: {
          status: "ACTIVE",
          periodStart: o.periodStart,
          periodEnd: o.periodEnd,
          anchorDay: s.periodEnd ? s.anchorDay : billingDay(o.periodStart),
        },
      });
    }
    await tx.auditLog.create({
      data: {
        userId: o.userId,
        action: "BILLING_PAID",
        entityId: o.id,
        detail: `${o.kind} · ${o.amount}원 · ${o.mode}`,
      },
    });
    return { ok: true };
  });
}

export async function reconcileOrder(userId: string, id: string) {
  const o = await ownedOrder(userId, id);
  ensure(
    o.mode === "TOSS_TEST" && o.attemptedAt,
    409,
    "결제사 조회 대상이 아닙니다.",
  );
  const payment = await tossRequest(
    `payments/orders/${encodeURIComponent(o.id)}`,
  );
  if (payment.status === "CANCELED") {
    ensure(
      payment.orderId === o.id &&
        payment.totalAmount === o.amount &&
        payment.currency === "KRW",
      502,
      "주문 정보가 일치하지 않습니다.",
    );
    return atomic(async (tx) => {
      await tx.billingOrder.update({
        where: { id },
        data: { status: "REFUNDED" },
      });
      if (o.subscriptionId) {
        // A refund of an old period must not revoke a newer paid period.
        await tx.subscription.updateMany({
          where: { id: o.subscriptionId, periodEnd: o.periodEnd },
          data: {
            status: "CANCELLED",
            cancelAtPeriodEnd: true,
            billingKeyCipher: null,
          },
        });
      }
      return { ok: true };
    });
  }
  const verified = verifiedPayment(payment, o);
  return settle(o.id, verified.paymentKey, verified.receiptUrl);
}

export async function payOrder(
  userId: string,
  id: string,
  input: {
    authKey?: string;
    customerKey?: string;
    paymentKey?: string;
    amount?: number;
    simulateFailure?: boolean;
  } = {},
) {
  const o = await ownedOrder(userId, id);
  if (o.status === "PAID") return { ok: true };
  if (["PROCESSING", "REVIEW"].includes(o.status)) {
    ensure(
      o.mode === "TOSS_TEST",
      409,
      "결제 처리 중입니다. 새로고침해 주세요.",
    );
    return reconcileOrder(userId, id);
  }
  ensure(
    o.status === "READY",
    409,
    "다시 가입하거나 결제 내역을 확인해 주세요.",
  );
  if (o.mode === "TOSS_TEST") {
    if (o.kind === "SUBSCRIPTION" && !o.subscription?.billingKeyCipher)
      ensure(
        input.authKey && input.customerKey === o.subscription?.customerKey,
        422,
        "카드 등록 인증 정보가 일치하지 않습니다.",
      );
    if (o.kind === "FEE")
      ensure(
        input.paymentKey && input.amount === o.amount,
        422,
        "결제 금액이 주문과 일치하지 않습니다.",
      );
  }
  const claimed = await atomic(async (tx) => {
    if (o.subscriptionId && o.periodStart) {
      const s = await tx.subscription.findUniqueOrThrow({
        where: { id: o.subscriptionId },
      });
      ensure(
        !s.cancelAtPeriodEnd &&
          s.status === "ACTIVE" &&
          s.periodEnd &&
          s.periodEnd <= new Date(),
        409,
        "갱신할 수 없는 구독입니다.",
      );
    }
    const now = new Date();
    const update = await tx.billingOrder.updateMany({
      where: { id, status: "READY" },
      data: {
        status: "PROCESSING",
        attemptedAt: now,
        ...(o.kind === "SUBSCRIPTION" && !o.periodStart
          ? { periodStart: now, periodEnd: nextPeriodEnd(now) }
          : {}),
      },
    });
    ensure(update.count === 1, 409, "다른 요청에서 결제를 처리하고 있습니다.");
    return tx.billingOrder.findUniqueOrThrow({ where: { id } });
  });
  try {
    if (o.mode === "SIMULATION") {
      if (input.simulateFailure) throw new TossError(400, "SIMULATED_DECLINE");
      return await settle(id, `simulation_${id}`, null);
    }
    let result: Record<string, unknown>;
    if (o.kind === "SUBSCRIPTION") {
      const s = o.subscription!;
      let key: string;
      if (s.billingKeyCipher) key = decryptBillingKey(s.billingKeyCipher, s.id);
      else {
        const auth = await tossRequest(
          "billing/authorizations/issue",
          { authKey: input.authKey, customerKey: s.customerKey },
          `${id}_auth`,
        );
        ensure(
          auth.customerKey === s.customerKey &&
            typeof auth.billingKey === "string",
          502,
          "카드 등록 응답을 확인할 수 없습니다.",
        );
        key = auth.billingKey as string;
        await db.subscription.update({
          where: { id: s.id },
          data: { billingKeyCipher: encryptBillingKey(key, s.id) },
        });
      }
      result = await tossRequest(
        `billing/${encodeURIComponent(key)}`,
        {
          customerKey: s.customerKey,
          amount: claimed.amount,
          orderId: id,
          orderName: "Agent Market Pro 월 구독",
        },
        id,
      );
    } else {
      result = await tossRequest(
        "payments/confirm",
        { paymentKey: input.paymentKey, orderId: id, amount: claimed.amount },
        id,
      );
    }
    const verified = verifiedPayment(result, claimed);
    return await settle(id, verified.paymentKey, verified.receiptUrl);
  } catch (e) {
    // Ambiguous outcomes never create another charge. Only explicit declines are terminal.
    const declined =
      e instanceof TossError &&
      [
        "SIMULATED_DECLINE",
        "REJECT_CARD_PAYMENT",
        "EXCEED_MAX_CARD_INSTALLMENT_PLAN",
        "INVALID_CARD_NUMBER",
        "INVALID_CARD_EXPIRATION",
        "NOT_SUPPORTED_CARD_TYPE",
        "NOT_ENOUGH_BALANCE",
      ].includes(e.providerCode);
    await atomic(async (tx) => {
      const changed = await tx.billingOrder.updateMany({
        where: { id, status: "PROCESSING" },
        data: { status: declined ? "FAILED" : "REVIEW" },
      });
      if (changed.count && declined && o.subscriptionId)
        await tx.subscription.update({
          where: { id: o.subscriptionId },
          data: { status: "PAST_DUE", billingKeyCipher: null },
        });
    });
    throw e;
  }
}

export async function runRenewals(now = new Date()) {
  const ids = await dueRenewalOrders(now);
  const results: { id: string; ok: boolean }[] = [];
  for (const id of ids) {
    const o = await db.billingOrder.findUniqueOrThrow({ where: { id } });
    try {
      await payOrder(o.userId, id);
      results.push({ id, ok: true });
    } catch {
      results.push({ id, ok: false });
    }
  }
  return results;
}
