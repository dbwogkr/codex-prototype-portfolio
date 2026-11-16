import { z } from "zod";
import { atomic } from "./db";
import { ensure } from "./errors";
import { audit } from "./catalog";
import { ownedSession, termsHash } from "./negotiation";
import { termsSchema } from "./schemas";
import { feeAmount } from "../domain/billing";
export async function reviseTerms(
  userId: string,
  id: string,
  input: z.infer<typeof termsSchema>,
) {
  return atomic(async (tx) => {
    const s = await ownedSession(tx, id, userId);
    ensure(
      s.status === "PENDING" && input.version === s.termsVersion,
      409,
      "최신 승인 대기 조건에만 변경을 요청할 수 있습니다.",
    );
    const seller = s.states.find((p) => p.role === "SELLER")!;
    const request = await tx.buyerRequest.findUniqueOrThrow({
      where: { id: s.requestId },
    });
    ensure(
      input.price >= seller.limitAmount &&
        input.price + input.shippingCost <= request.maxBudget,
      422,
      "양측이 위임한 가격 범위를 벗어났습니다. 새로운 구매 요청 또는 상품 등록이 필요합니다.",
    );
    ensure(
      input.delivery !== "SHIPPING" || s.listing.shipping,
      422,
      "배송 불가 상품입니다.",
    );
    ensure(
      input.delivery !== "MEETUP" || input.shippingCost === 0,
      422,
      "직거래의 배송비는 0원이어야 합니다.",
    );
    ensure(
      request.delivery === "ANY" || request.delivery === input.delivery,
      422,
      "구매자가 허용한 거래 방식을 유지해 주세요.",
    );
    ensure(
      input.delivery !== "MEETUP" ||
        !request.region ||
        input.region.includes(request.region),
      422,
      "구매자가 허용한 지역을 유지해 주세요.",
    );
    const revised = {
      ...s,
      agreedPrice: input.price,
      shippingCost: input.shippingCost,
      delivery: input.delivery,
      region: input.region,
      termsVersion: s.termsVersion + 1,
    };
    await tx.negotiationSession.update({
      where: { id },
      data: {
        agreedPrice: revised.agreedPrice,
        shippingCost: revised.shippingCost,
        delivery: revised.delivery,
        region: revised.region,
        termsVersion: revised.termsVersion,
        termsHash: termsHash(revised),
      },
    });
    // Old approval rows remain as audit history; only current version + hash is counted.
    for (const owner of [s.buyerId, s.sellerId])
      await audit(
        tx,
        owner,
        "TERMS_REVISED",
        id,
        `조건 v${revised.termsVersion} · 기존 승인 무효화`,
      );
    return { id };
  });
}
export async function decideApproval(
  userId: string,
  id: string,
  version: number,
  decision: "APPROVE" | "REJECT",
) {
  return atomic(async (tx) => {
    const s = await ownedSession(tx, id, userId);
    ensure(
      version === s.termsVersion,
      409,
      "거래 조건이 변경되었습니다. 새 조건을 확인한 뒤 승인해 주세요.",
    );
    if (["CONFIRMED", "COMPLETED"].includes(s.status) && decision === "APPROVE")
      return { id, status: s.status };
    ensure(
      s.status === "PENDING" &&
        s.agreedPrice !== null &&
        s.termsHash === termsHash(s),
      409,
      "현재 승인 가능한 협상이 아닙니다.",
    );
    await tx.approval.upsert({
      where: { sessionId_userId_version: { sessionId: id, userId, version } },
      create: {
        sessionId: id,
        userId,
        version,
        termsHash: s.termsHash,
        decision,
      },
      update: { decision, termsHash: s.termsHash },
    });
    await audit(
      tx,
      userId,
      decision === "APPROVE" ? "APPROVED" : "REJECTED",
      id,
      `조건 v${version}`,
    );
    if (decision === "REJECT") {
      await tx.negotiationSession.update({
        where: { id },
        data: { status: "REJECTED", reason: "사용자가 거래를 거절했습니다." },
      });
      return { id, status: "REJECTED" };
    }
    const approvals = await tx.approval.findMany({
      where: {
        sessionId: id,
        version,
        termsHash: s.termsHash,
        decision: "APPROVE",
        userId: { in: [s.buyerId, s.sellerId] },
      },
    });
    if (new Set(approvals.map((a) => a.userId)).size < 2)
      return { id, status: "PENDING" };
    // Also covers transactions created before activeRequestId was introduced.
    ensure(
      !(await tx.transaction.findFirst({
        where: {
          session: { requestId: s.requestId },
          status: { in: ["CONFIRMED", "COMPLETED"] },
        },
      })),
      409,
      "이 구매 요청에서는 이미 다른 거래가 확정되었습니다.",
    );
    // CAS plus unique listing/request guards enforce one purchase per request.
    const reserved = await tx.listing.updateMany({
      where: { id: s.listingId, status: "AVAILABLE" },
      data: { status: "RESERVED" },
    });
    ensure(reserved.count === 1, 409, "다른 거래가 먼저 확정되었습니다.");
    await tx.transaction.create({
      data: {
        sessionId: id,
        listingId: s.listingId,
        activeListingId: s.listingId,
        activeRequestId: s.requestId,
        buyerId: s.buyerId,
        sellerId: s.sellerId,
        price: s.agreedPrice,
        shippingCost: s.shippingCost,
        delivery: s.delivery,
        region: s.region,
        termsHash: s.termsHash,
        feeMode: s.feeMode,
        feeBps: s.feeBps,
        feeAmount: feeAmount(s.agreedPrice, s.feeBps),
        feePolicy: s.feePolicy,
      },
    });
    await tx.negotiationSession.update({
      where: { id },
      data: { status: "CONFIRMED" },
    });
    await tx.negotiationSession.updateMany({
      where: {
        OR: [{ listingId: s.listingId }, { requestId: s.requestId }],
        id: { not: id },
        status: { in: ["NEGOTIATING", "PENDING"] },
      },
      data: {
        status: "CANCELLED",
        reason: "같은 상품 또는 구매 요청의 다른 거래가 먼저 확정되었습니다.",
      },
    });
    for (const owner of [s.buyerId, s.sellerId])
      await audit(
        tx,
        owner,
        "TRANSACTION_CONFIRMED",
        id,
        "동일 조건 양측 승인 · 상품 예약",
      );
    return { id, status: "CONFIRMED" };
  });
}
export async function attestTransaction(
  userId: string,
  id: string,
  action: string,
) {
  return atomic(async (tx) => {
    const t = await tx.transaction.findUnique({ where: { id } });
    ensure(
      t && [t.buyerId, t.sellerId].includes(userId),
      404,
      "거래를 찾을 수 없습니다.",
    );
    if (action === "CANCEL" && t.status === "CANCELLED") return { id };
    const field =
      action === "PAID"
        ? userId === t.buyerId
          ? "buyerPaid"
          : "sellerPaid"
        : action === "DELIVERED"
          ? userId === t.buyerId
            ? "buyerReceived"
            : "sellerHanded"
          : null;
    if (field && t[field] && ["CONFIRMED", "COMPLETED"].includes(t.status))
      return { id };
    ensure(t.status === "CONFIRMED", 409, "현재 변경 가능한 거래가 아닙니다.");
    if (action === "CANCEL") {
      ensure(
        !t.buyerPaid && !t.sellerPaid && !t.sellerHanded && !t.buyerReceived,
        409,
        "결제 또는 인도 확인이 시작된 거래는 일방 취소할 수 없습니다.",
      );
      await tx.transaction.update({
        where: { id },
        data: {
          status: "CANCELLED",
          activeListingId: null,
          activeRequestId: null,
        },
      });
      await tx.listing.update({
        where: { id: t.listingId },
        data: { status: "AVAILABLE" },
      });
      await tx.negotiationSession.update({
        where: { id: t.sessionId },
        data: { status: "CANCELLED", reason: "결제/인도 전 사용자 취소" },
      });
    } else {
      ensure(field, 422, "알 수 없는 확인 항목입니다.");
      const updated = await tx.transaction.update({
        where: { id },
        data: { [field]: true },
      });
      if (
        updated.buyerPaid &&
        updated.sellerPaid &&
        updated.sellerHanded &&
        updated.buyerReceived
      ) {
        await tx.transaction.update({
          where: { id },
          data: { status: "COMPLETED", completedAt: new Date() },
        });
        await tx.listing.update({
          where: { id: t.listingId },
          data: { status: "SOLD" },
        });
        if (t.feeAmount > 0 && t.feeMode !== "OFF")
          await tx.billingOrder.upsert({
            where: { transactionId: t.id },
            update: {},
            create: {
              transactionId: t.id,
              userId: t.sellerId,
              mode: t.feeMode,
              kind: "FEE",
              amount: t.feeAmount,
              dedupeKey: `fee:${t.id}`,
            },
          });
        await tx.negotiationSession.update({
          where: { id: t.sessionId },
          data: { status: "COMPLETED" },
        });
      }
    }
    await audit(
      tx,
      userId,
      "TRANSACTION_" + action,
      id,
      "사용자 직접 확인 (외부 결제/배송 검증 아님)",
    );
    return { id };
  });
}
