import { createHash } from "node:crypto";
import type { NegotiationSession, Prisma } from "@prisma/client";
import { atomic, db } from "./db";
import { ensure } from "./errors";
import { audit } from "./catalog";
import { sellerFeeSnapshot } from "./billing";
import { assessCondition, readAssessment } from "../domain/valuation";
import { deliveryFor, rankListing } from "../domain/matching";
import {
  ruleBasedStrategy,
  validateDecision,
  type AgentPolicy,
  type Decision,
} from "../domain/strategy";
export const termsHash = (
  s: Pick<
    NegotiationSession,
    | "id"
    | "termsVersion"
    | "agreedPrice"
    | "shippingCost"
    | "delivery"
    | "region"
    | "listingId"
  > &
    Partial<
      Pick<
        NegotiationSession,
        "feeMode" | "feeBps" | "feePolicy" | "valuationSnapshot"
      >
    >,
) =>
  createHash("sha256")
    .update(
      JSON.stringify([
        s.id,
        s.listingId,
        s.termsVersion,
        s.agreedPrice,
        s.shippingCost,
        s.delivery,
        s.region,
        ...(s.feePolicy ? [s.feeMode, s.feeBps, s.feePolicy] : []),
        ...(s.valuationSnapshot ? [s.valuationSnapshot] : []),
      ]),
    )
    .digest("hex");
export async function ownedSession(
  tx: Prisma.TransactionClient,
  id: string,
  userId: string,
) {
  const session = await tx.negotiationSession.findUnique({
    where: { id },
    include: {
      states: true,
      listing: true,
      offers: { orderBy: { sequence: "asc" } },
      approvals: true,
    },
  });
  ensure(
    session && (session.buyerId === userId || session.sellerId === userId),
    404,
    "협상을 찾을 수 없습니다.",
  );
  return session;
}
export async function startNegotiation(
  userId: string,
  requestId: string,
  listingId: string,
) {
  return atomic(async (tx) => {
    const request = await tx.buyerRequest.findUnique({
      where: { id: requestId },
    });
    ensure(
      request && request.buyerId === userId,
      404,
      "구매 요청을 찾을 수 없습니다.",
    );
    const existing = await tx.negotiationSession.findUnique({
      where: { requestId_listingId: { requestId, listingId } },
    });
    if (existing) return { id: existing.id };
    ensure(
      !(await tx.transaction.findFirst({
        where: {
          session: { requestId },
          status: { in: ["CONFIRMED", "COMPLETED"] },
        },
      })),
      409,
      "이미 거래가 확정된 구매 요청입니다. 새 구매 요청을 만들어 주세요.",
    );
    const listing = await tx.listing.findUnique({ where: { id: listingId } });
    ensure(
      listing && listing.status === "AVAILABLE" && listing.sellerId !== userId,
      409,
      "협상할 수 없는 상품입니다.",
    );
    const candidate = await tx.matchCandidate.findUnique({
      where: { requestId_listingId: { requestId, listingId } },
    });
    ensure(
      candidate && rankListing(request, listing),
      422,
      "구매 조건에 맞는 추천 상품으로 협상을 시작해 주세요.",
    );
    ensure(
      (await tx.negotiationSession.count({ where: { requestId } })) < 5,
      409,
      "구매 요청 하나당 최대 5개 협상까지 가능합니다.",
    );
    const buyer = await tx.agent.findUniqueOrThrow({
      where: { userId_role: { userId, role: "BUYER" } },
    });
    const seller = await tx.agent.findUniqueOrThrow({
      where: { userId_role: { userId: listing.sellerId, role: "SELLER" } },
    });
    const delivery = deliveryFor(request, listing)!;
    const shippingCost = delivery === "SHIPPING" ? listing.shippingCost : 0;
    const cap = request.maxBudget - shippingCost;
    ensure(cap >= 1000, 422, "배송비를 포함한 예산이 부족합니다.");
    const assessment = assessCondition(listing);
    const buyerTarget = Math.min(cap, assessment.upper);
    const session = await tx.negotiationSession.create({
      data: {
        ...(await sellerFeeSnapshot(tx, listing.sellerId)),
        valuationSnapshot: JSON.stringify(assessment),
        requestId,
        listingId,
        buyerId: userId,
        sellerId: listing.sellerId,
        originalPrice: listing.askingPrice,
        shippingCost,
        delivery,
        region: listing.region,
        maxTurns: Math.min(buyer.maxTurns, seller.maxTurns),
        states: {
          create: [
            {
              agentId: buyer.id,
              role: "BUYER",
              limitAmount: cap,
              targetAmount: buyerTarget,
              openingAmount: Math.min(
                buyerTarget,
                Math.max(
                  1000,
                  Math.floor((assessment.upper * request.openingPercent) / 100),
                ),
              ),
              strategy: request.strategy,
            },
            {
              agentId: seller.id,
              role: "SELLER",
              limitAmount: listing.negotiable
                ? listing.minimumPrice
                : listing.askingPrice,
              openingAmount: listing.negotiable
                ? Math.max(listing.minimumPrice, assessment.upper)
                : listing.askingPrice,
              strategy: listing.strategy,
              negotiable: listing.negotiable,
            },
          ],
        },
      },
    });
    await audit(
      tx,
      userId,
      "NEGOTIATION_STARTED",
      session.id,
      `${listing.title} · 독립 에이전트 세션 생성`,
    );
    return { id: session.id };
  });
}
export async function stepNegotiation(
  userId: string,
  id: string,
  expectedTurn?: number,
) {
  return atomic(async (tx) => {
    const s = await ownedSession(tx, id, userId);
    if (s.status !== "NEGOTIATING") return { id: s.id, status: s.status };
    if (expectedTurn !== undefined)
      ensure(
        s.turnCount === expectedTurn,
        409,
        "새 메시지가 도착했습니다. 화면을 새로고침해 주세요.",
      );
    ensure(
      s.listing.status === "AVAILABLE",
      409,
      "이미 예약되거나 판매 중지된 상품입니다.",
    );
    ensure(
      s.turnCount < s.maxTurns && s.apiCalls <= s.maxApiCalls,
      409,
      "협상 실행 한도에 도달했습니다.",
    );
    const role = s.turnCount % 2 === 0 ? "BUYER" : "SELLER";
    const self = s.states.find((p) => p.role === role)!;
    const peer = s.states.find((p) => p.role !== role)!;
    const last = s.offers.at(-1);
    const policy = { ...self, role } as AgentPolicy;
    const decision = ruleBasedStrategy.decide(
      policy,
      last ? ({ kind: last.kind, price: last.price } as Decision) : undefined,
    );
    validateDecision(policy, decision);
    if (decision.kind === "ACCEPT") {
      ensure(
        last?.kind === "PROPOSE" && decision.price === last.price,
        422,
        "유효한 상대 제안만 수락할 수 있습니다.",
      );
      validateDecision(
        { ...peer, role: peer.role as AgentPolicy["role"] },
        decision,
      );
    }
    const labels = {
      PROPOSE: role === "BUYER" ? "구매를 제안합니다." : "판매를 제안합니다.",
      ACCEPT: "조건에 잠정 합의합니다. 양측 사용자에게 최종 승인을 요청합니다.",
      DECLINE: "위임받은 조건 안에서 합의할 수 없어 협상을 마칩니다.",
    };
    const assessment = readAssessment(s.valuationSnapshot);
    const conditionReason = assessment
      ? ` 상태 근거: ${assessment.factors.map((f) => f.label).join(" · ")}. 등록가 기준 협상 참고 ${assessment.lower.toLocaleString("ko-KR")}~${assessment.upper.toLocaleString("ko-KR")}원. ${assessment.warnings.length ? "미확인·주의 항목은 승인 전에 확인해 주세요." : "판매자 입력 정보 기준입니다."}`
      : "";
    const text =
      (decision.kind === "DECLINE"
        ? labels.DECLINE
        : `${decision.price.toLocaleString("ko-KR")}원에 ${labels[decision.kind]} ${s.delivery === "SHIPPING" ? `배송비 ${s.shippingCost.toLocaleString("ko-KR")}원 별도` : `${s.region} 직거래`}`) +
      conditionReason;
    // Durable internal A2A envelope, with authenticated sender and recipient chosen by the server.
    await tx.offer.create({
      data: {
        sessionId: id,
        sequence: s.turnCount + 1,
        fromAgentId: self.agentId,
        toAgentId: peer.agentId,
        role,
        kind: decision.kind,
        price: decision.price,
        text,
      },
    });
    await tx.negotiationAgentState.update({
      where: { id: self.id },
      data: { lastOffer: decision.price, decisionCount: { increment: 1 } },
    });
    const status =
      decision.kind === "ACCEPT"
        ? "PENDING"
        : decision.kind === "DECLINE" || s.turnCount + 1 >= s.maxTurns
          ? "FAILED"
          : "NEGOTIATING";
    const agreedPrice = status === "PENDING" ? decision.price : null;
    const reason =
      status === "FAILED"
        ? decision.kind === "DECLINE"
          ? assessment
            ? "상품 상태를 반영한 협상 참고가와 양측 허용 조건 안에서 합의하지 못했습니다."
            : "허용 범위 내 합의 실패"
          : "협상 턴 한도 도달"
        : "";
    const changed = await tx.negotiationSession.updateMany({
      where: { id, turnCount: s.turnCount, status: "NEGOTIATING" },
      data: {
        turnCount: { increment: 1 },
        status,
        agreedPrice,
        reason,
        termsHash: agreedPrice ? termsHash({ ...s, agreedPrice }) : "",
      },
    });
    ensure(changed.count === 1, 409, "다른 요청이 먼저 처리되었습니다.");
    if (status !== "NEGOTIATING") {
      for (const owner of [s.buyerId, s.sellerId])
        await audit(
          tx,
          owner,
          status === "PENDING" ? "APPROVAL_REQUESTED" : "NEGOTIATION_FAILED",
          id,
          status === "PENDING" ? "양측 인간 승인 대기" : reason,
        );
    }
    return { id, status };
  });
}
export async function runNegotiation(userId: string, id: string) {
  // Bounded, resumable operation. Each turn commits separately; no hidden timer or API call.
  for (let i = 0; i < 12; i++) {
    const current = await db.negotiationSession.findFirst({
      where: { id, OR: [{ buyerId: userId }, { sellerId: userId }] },
    });
    ensure(current, 404, "협상을 찾을 수 없습니다.");
    if (current.status !== "NEGOTIATING") return { id, status: current.status };
    await stepNegotiation(userId, id);
  }
  return { id };
}
