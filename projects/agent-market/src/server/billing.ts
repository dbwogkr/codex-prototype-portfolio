import { randomUUID } from "node:crypto";
import type { Prisma, Subscription } from "@prisma/client";
import { db, atomic } from "./db";
import { ensure } from "./errors";
import { billingPolicy, nextPeriodEnd } from "../domain/billing";
import { billingMode, requireBilling, tossReady } from "./billing-config";

export function isPro(s: Subscription | null, now = new Date()) {
  return !!s && s.status === "ACTIVE" && !!s.periodEnd && s.periodEnd > now;
}
export async function sellerFeeSnapshot(
  tx: Prisma.TransactionClient,
  userId: string,
) {
  const mode = billingMode();
  const user = await tx.user.findUniqueOrThrow({ where: { id: userId } });
  if (
    mode === "OFF" ||
    (mode === "SIMULATION" && !user.demo) ||
    (mode === "TOSS_TEST" && !tossReady())
  )
    return { feeMode: "OFF", feeBps: 0, feePolicy: "" };
  const s = await tx.subscription.findUnique({
    where: { userId_mode: { userId, mode } },
  });
  return {
    feeMode: mode,
    feeBps: isPro(s) ? billingPolicy.proFeeBps : billingPolicy.standardFeeBps,
    feePolicy: billingPolicy.version,
  };
}
export async function billingUser(userId: string) {
  const mode = requireBilling();
  const user = await db.user.findUniqueOrThrow({ where: { id: userId } });
  ensure(
    mode !== "SIMULATION" || user.demo,
    403,
    "시뮬레이션 결제는 로컬 데모 계정에서만 가능합니다.",
  );
  return mode;
}
export async function beginSubscription(userId: string, policyVersion: string) {
  const mode = await billingUser(userId);
  ensure(
    policyVersion === billingPolicy.version,
    409,
    "요금이 변경되었습니다. 새 요금을 확인해 주세요.",
  );
  const order = await atomic(async (tx) => {
    let s = await tx.subscription.findUnique({
      where: { userId_mode: { userId, mode } },
    });
    ensure(!isPro(s), 409, "이미 Pro 구독을 이용 중입니다.");
    if (s) {
      const pending = await tx.billingOrder.findFirst({
        where: {
          subscriptionId: s.id,
          status: { in: ["READY", "PROCESSING", "REVIEW"] },
        },
        orderBy: { createdAt: "desc" },
      });
      if (pending) return pending;
    }
    const data = {
      status: "PENDING",
      monthlyAmount: billingPolicy.proMonthly,
      policyVersion,
      billingKeyCipher: null,
      cancelAtPeriodEnd: false,
      consentAt: new Date(),
      periodStart: null,
      periodEnd: null,
    };
    s = s
      ? await tx.subscription.update({ where: { id: s.id }, data })
      : await tx.subscription.create({
          data: { ...data, userId, mode, customerKey: randomUUID() },
        });
    const order = await tx.billingOrder.create({
      data: {
        userId,
        mode,
        subscriptionId: s.id,
        kind: "SUBSCRIPTION",
        amount: s.monthlyAmount,
        dedupeKey: randomUUID(),
      },
    });
    await tx.auditLog.create({
      data: {
        userId,
        action: "SUBSCRIPTION_CONSENT",
        entityId: order.id,
        detail: `${policyVersion} · 매월 ${s.monthlyAmount}원 · 테스트`,
      },
    });
    return order;
  });
  return checkoutInfo(userId, order.id);
}
export async function ownedOrder(userId: string, orderId: string) {
  const mode = await billingUser(userId);
  const order = await db.billingOrder.findFirst({
    where: { id: orderId, userId, mode },
    include: { subscription: true },
  });
  ensure(order, 404, "청구 내역을 찾을 수 없습니다.");
  return order;
}
export async function checkoutInfo(userId: string, orderId: string) {
  const o = await ownedOrder(userId, orderId);
  return {
    orderId: o.id,
    mode: o.mode,
    kind: o.kind,
    amount: o.amount,
    status: o.status,
    orderName:
      o.kind === "SUBSCRIPTION"
        ? "Agent Market Pro 월 구독"
        : "Agent Market 판매 수수료",
    clientKey: o.mode === "TOSS_TEST" ? process.env.TOSS_CLIENT_KEY! : "",
    customerKey: o.subscription?.customerKey || `fee_${o.id}`,
  };
}
export async function changeSubscription(userId: string, cancel: boolean) {
  const mode = await billingUser(userId);
  return atomic(async (tx) => {
    const s = await tx.subscription.findUnique({
      where: { userId_mode: { userId, mode } },
    });
    ensure(
      cancel ? s?.status === "ACTIVE" : isPro(s),
      409,
      "변경할 수 있는 구독이 없습니다.",
    );
    const expiredCancellation = cancel && !isPro(s);
    await tx.subscription.update({
      where: { id: s!.id },
      data: {
        cancelAtPeriodEnd: cancel,
        ...(expiredCancellation
          ? { status: "CANCELLED", billingKeyCipher: null }
          : {}),
      },
    });
    if (cancel)
      await tx.billingOrder.updateMany({
        where: {
          subscriptionId: s!.id,
          status: "READY",
          periodStart: { not: null },
        },
        data: { status: "VOID" },
      });
    await tx.auditLog.create({
      data: {
        userId,
        action: cancel
          ? "SUBSCRIPTION_CANCEL_SCHEDULED"
          : "SUBSCRIPTION_RESUMED",
        entityId: s!.id,
        detail: cancel
          ? "현재 이용 기간까지 사용 후 종료"
          : "기존 금액으로 다음 달 갱신",
      },
    });
    return { ok: true };
  });
}
export async function getBilling(userId: string) {
  const mode = billingMode();
  const [s, orders, user] = await Promise.all([
    db.subscription.findUnique({ where: { userId_mode: { userId, mode } } }),
    db.billingOrder.findMany({
      where: { userId, mode },
      orderBy: { createdAt: "desc" },
      take: 50,
      select: {
        id: true,
        kind: true,
        mode: true,
        amount: true,
        status: true,
        createdAt: true,
        paidAt: true,
        receiptUrl: true,
        periodStart: true,
        periodEnd: true,
        transactionId: true,
      },
    }),
    db.user.findUniqueOrThrow({
      where: { id: userId },
      select: { demo: true },
    }),
  ]);
  return {
    mode,
    ready:
      mode === "SIMULATION" ? user.demo : mode === "TOSS_TEST" && tossReady(),
    policy: billingPolicy,
    pro: isPro(s),
    subscription: s
      ? {
          status: s.status === "ACTIVE" && !isPro(s) ? "EXPIRED" : s.status,
          monthlyAmount: s.monthlyAmount,
          cancelAtPeriodEnd: s.cancelAtPeriodEnd,
          periodEnd: s.periodEnd,
        }
      : null,
    orders,
  };
}

// Called by the private renewal runner, never by a public HTTP endpoint.
export async function dueRenewalOrders(now = new Date()) {
  const mode = requireBilling();
  return atomic(async (tx) => {
    const due = await tx.subscription.findMany({
      where: { mode, status: "ACTIVE", periodEnd: { lte: now } },
      take: 100,
    });
    const ids: string[] = [];
    for (const s of due) {
      if (
        s.cancelAtPeriodEnd ||
        now.getTime() - s.periodEnd!.getTime() > 86400000
      ) {
        await tx.billingOrder.updateMany({
          where: { subscriptionId: s.id, status: "READY" },
          data: { status: "VOID" },
        });
        await tx.subscription.update({
          where: { id: s.id },
          data: {
            status: s.cancelAtPeriodEnd ? "CANCELLED" : "PAST_DUE",
            billingKeyCipher: null,
          },
        });
        continue;
      }
      const o = await tx.billingOrder.upsert({
        where: { dedupeKey: `${s.id}:${s.periodEnd!.toISOString()}` },
        update: {},
        create: {
          userId: s.userId,
          mode,
          subscriptionId: s.id,
          kind: "SUBSCRIPTION",
          amount: s.monthlyAmount,
          dedupeKey: `${s.id}:${s.periodEnd!.toISOString()}`,
          periodStart: s.periodEnd,
          periodEnd: nextPeriodEnd(s.periodEnd!, s.anchorDay),
        },
      });
      if (o.status === "READY") ids.push(o.id);
    }
    return ids;
  });
}
