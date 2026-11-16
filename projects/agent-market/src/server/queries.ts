import { db } from "./db";
import { publicListing, listingImage } from "./catalog";
import { getBilling } from "./billing";
import { feeAmount } from "../domain/billing";
import { readAssessment } from "../domain/valuation";
export async function getState(userId: string, search = "", category = "") {
  const [me, inventory, ownListings, requests, sessions, transactions, audits] =
    await Promise.all([
      db.user.findUniqueOrThrow({
        where: { id: userId },
        select: { id: true, name: true, email: true, demo: true, agents: true },
      }),
      db.listing.findMany({
        where: {
          status: "AVAILABLE",
          ...(category ? { category } : {}),
          ...(search
            ? {
                OR: [
                  { title: { contains: search } },
                  { description: { contains: search } },
                ],
              }
            : {}),
        },
        include: { seller: { select: { name: true } } },
        orderBy: { createdAt: "desc" },
        take: 100,
      }),
      db.listing.findMany({
        where: { sellerId: userId },
        orderBy: { createdAt: "desc" },
        take: 100,
      }),
      db.buyerRequest.findMany({
        where: { buyerId: userId },
        orderBy: { createdAt: "desc" },
        take: 30,
        include: {
          candidates: {
            orderBy: { score: "desc" },
            include: {
              listing: { include: { seller: { select: { name: true } } } },
            },
          },
        },
      }),
      db.negotiationSession.findMany({
        where: { OR: [{ buyerId: userId }, { sellerId: userId }] },
        orderBy: { updatedAt: "desc" },
        take: 100,
        include: {
          listing: { include: { seller: { select: { name: true } } } },
          request: { select: { buyer: { select: { name: true } } } },
          offers: { orderBy: { sequence: "asc" } },
          approvals: true,
        },
      }),
      db.transaction.findMany({
        where: { OR: [{ buyerId: userId }, { sellerId: userId }] },
        orderBy: { createdAt: "desc" },
        take: 100,
        include: { listing: { select: { title: true, category: true } } },
      }),
      db.auditLog.findMany({
        where: { userId },
        orderBy: { createdAt: "desc" },
        take: 20,
      }),
    ]);
  return {
    me,
    billing: await getBilling(userId),
    listings: inventory.map(publicListing),
    ownListings: ownListings.map((l) => ({ ...l, image: listingImage(l) })),
    requests: requests.map((r) => ({
      ...r,
      candidates: r.candidates.map((c) => ({
        ...c,
        listing: publicListing(c.listing),
      })),
    })),
    // Explicit allowlist. Do not spread loaded session relations: request contains buyer policy.
    sessions: sessions.map((s) => ({
      id: s.id,
      listing: publicListing(s.listing),
      requestId: s.requestId,
      buyerId: s.buyerId,
      sellerId: s.sellerId,
      buyerName: s.request.buyer.name,
      sellerName: s.listing.seller.name,
      status: s.status,
      turnCount: s.turnCount,
      maxTurns: s.maxTurns,
      apiCalls: s.apiCalls,
      maxApiCalls: s.maxApiCalls,
      agreedPrice: s.agreedPrice,
      originalPrice: s.originalPrice,
      shippingCost: s.shippingCost,
      delivery: s.delivery,
      region: s.region,
      termsVersion: s.termsVersion,
      feeMode: s.feeMode,
      feeBps: s.feeBps,
      feeAmount: feeAmount(s.agreedPrice || 0, s.feeBps),
      valuation: readAssessment(s.valuationSnapshot),
      reason: s.reason,
      updatedAt: s.updatedAt,
      offers: s.offers.map((o) => ({
        id: o.id,
        sequence: o.sequence,
        fromAgentId: o.fromAgentId,
        toAgentId: o.toAgentId,
        role: o.role,
        kind: o.kind,
        price: o.price,
        text: o.text,
        protocol: o.protocol,
        createdAt: o.createdAt,
      })),
      approvals: s.approvals
        .filter(
          (a) => a.version === s.termsVersion && a.termsHash === s.termsHash,
        )
        .map((a) => ({
          userId: a.userId,
          decision: a.decision,
          version: a.version,
        })),
    })),
    transactions: transactions.map((t) => ({
      id: t.id,
      sessionId: t.sessionId,
      listingId: t.listingId,
      title: t.listing.title,
      category: t.listing.category,
      buyerId: t.buyerId,
      sellerId: t.sellerId,
      price: t.price,
      feeMode: t.feeMode,
      feeBps: t.feeBps,
      feeAmount: t.feeAmount,
      shippingCost: t.shippingCost,
      delivery: t.delivery,
      region: t.region,
      status: t.status,
      buyerPaid: t.buyerPaid,
      sellerPaid: t.sellerPaid,
      sellerHanded: t.sellerHanded,
      buyerReceived: t.buyerReceived,
      createdAt: t.createdAt,
      completedAt: t.completedAt,
    })),
    audits,
  };
}
