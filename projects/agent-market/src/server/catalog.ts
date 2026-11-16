import { z } from "zod";
import { Prisma, Listing } from "@prisma/client";
import { atomic } from "./db";
import { ensure } from "./errors";
import { listingSchema, requestSchema, settingsSchema } from "./schemas";
import { rankListing } from "../domain/matching";
import { simulatedPlatform } from "./adapters";
export const audit = (
  tx: Prisma.TransactionClient,
  userId: string,
  action: string,
  entityId: string,
  detail: string,
) => tx.auditLog.create({ data: { userId, action, entityId, detail } });
export const listingImage = (l: Listing) =>
  l.image
    ? `/api/images/${encodeURIComponent(l.id)}?v=${l.updatedAt.getTime()}`
    : "";
export function publicListing(l: Listing & { seller?: { name: string } }) {
  return {
    id: l.id,
    sellerId: l.sellerId,
    sellerName: l.seller?.name || "",
    title: l.title,
    description: l.description,
    category: l.category,
    image: listingImage(l),
    condition: l.condition,
    battery: l.battery,
    functionality: l.functionality,
    repairHistory: l.repairHistory,
    components: l.components,
    askingPrice: l.askingPrice,
    negotiable: l.negotiable,
    region: l.region,
    shipping: l.shipping,
    shippingCost: l.shippingCost,
    status: l.status,
    demo: l.demo,
    createdAt: l.createdAt,
  };
}
function validateImage(image: string) {
  if (!image) return;
  const bytes = Buffer.from(image.split(",")[1], "base64");
  const valid = image.startsWith("data:image/png")
    ? bytes
        .subarray(0, 8)
        .equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]))
    : image.startsWith("data:image/jpeg")
      ? bytes[0] === 255 && bytes[1] === 216 && bytes[2] === 255
      : bytes.toString("ascii", 0, 4) === "RIFF" &&
        bytes.toString("ascii", 8, 12) === "WEBP";
  ensure(
    valid && bytes.length <= 500000,
    422,
    "500KB 이하의 올바른 이미지 파일을 선택해 주세요.",
  );
}
export async function saveListing(
  userId: string,
  input: z.infer<typeof listingSchema>,
  id?: string,
) {
  validateImage(input.image || "");
  return atomic(async (tx) => {
    if (id) {
      const l = await tx.listing.findUnique({
        where: { id },
        include: { _count: { select: { sessions: true } } },
      });
      ensure(l && l.sellerId === userId, 404, "상품을 찾을 수 없습니다.");
      ensure(
        l.status === "AVAILABLE" && l._count.sessions === 0,
        409,
        "협상 이력이 있는 상품은 조건을 수정할 수 없습니다. 승인함에서 거래 조건을 제안해 주세요.",
      );
    }
    const data = {
      ...input,
      sellerId: userId,
      minimumPrice: input.negotiable ? input.minimumPrice : input.askingPrice,
      platforms: [...new Set(["INTERNAL", ...input.platforms])].join(","),
    };
    const item = id
      ? await tx.listing.update({ where: { id }, data })
      : await tx.listing.create({ data });
    await audit(
      tx,
      userId,
      id ? "LISTING_UPDATED" : "LISTING_CREATED",
      item.id,
      item.title,
    );
    if (input.platforms.includes("SIMULATED")) {
      const result = await simulatedPlatform.publish(item);
      await audit(tx, userId, "SIMULATED_PUBLICATION", item.id, result.message);
    }
    return item;
  });
}
export async function withdrawListing(userId: string, id: string) {
  return atomic(async (tx) => {
    const l = await tx.listing.findUnique({ where: { id } });
    ensure(l && l.sellerId === userId, 404, "상품을 찾을 수 없습니다.");
    ensure(
      l.status === "AVAILABLE",
      409,
      "현재 상품은 판매를 중지할 수 없습니다.",
    );
    await tx.listing.update({ where: { id }, data: { status: "WITHDRAWN" } });
    await tx.negotiationSession.updateMany({
      where: { listingId: id, status: { in: ["NEGOTIATING", "PENDING"] } },
      data: { status: "CANCELLED", reason: "판매자가 상품을 내렸습니다." },
    });
    await audit(tx, userId, "LISTING_WITHDRAWN", id, "판매 중지");
    return { ok: true };
  });
}
export async function createRequest(
  userId: string,
  input: z.infer<typeof requestSchema>,
) {
  return atomic(async (tx) => {
    const request = await tx.buyerRequest.create({
      data: { ...input, buyerId: userId, keywords: input.keywords.join("|") },
    });
    // Scoring uses only publicly visible fields, never the seller's floor.
    const inventory = await tx.listing.findMany({
      where: { status: "AVAILABLE", sellerId: { not: userId } },
      take: 500,
      orderBy: { createdAt: "desc" },
    });
    const matches = inventory
      .map((l) => ({ listing: l, match: rankListing(request, l) }))
      .filter((v) => v.match)
      .sort((a, b) => b.match!.score - a.match!.score)
      .slice(0, 10);
    for (const { listing, match } of matches)
      await tx.matchCandidate.create({
        data: {
          requestId: request.id,
          listingId: listing.id,
          score: match!.score,
          reason: match!.reason,
        },
      });
    await audit(
      tx,
      userId,
      "REQUEST_CREATED",
      request.id,
      `실제 등록 상품 ${matches.length}개 매칭`,
    );
    return request;
  });
}
export async function saveSettings(
  userId: string,
  role: string,
  data: z.infer<typeof settingsSchema>,
) {
  ensure(
    ["BUYER", "SELLER"].includes(role),
    422,
    "잘못된 에이전트 역할입니다.",
  );
  return atomic(async (tx) => {
    const agent = await tx.agent.update({
      where: { userId_role: { userId, role } },
      data,
    });
    await audit(
      tx,
      userId,
      "AGENT_UPDATED",
      agent.id,
      "향후 생성되는 협상에 적용",
    );
    return agent;
  });
}
