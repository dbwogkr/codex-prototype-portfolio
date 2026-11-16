import { z } from "zod";
import { assessCondition } from "../../domain/valuation";
import { decide, type Decision, type Role } from "../../domain/strategy";
import type { Product } from "../types";

// These products never enter the marketplace database or its mutation API.
const sample = (
  id: string,
  title: string,
  price: number,
  battery: number | null,
  category = "DIGITAL",
): Product => ({
  id,
  title,
  askingPrice: price,
  battery,
  category,
  sellerId: "practice-seller",
  sellerName: "체험 판매자",
  description: "외관이 깨끗하고 정상 작동하는 체험용 상품입니다.",
  image: "",
  condition: "GOOD",
  functionality: "WORKING",
  repairHistory: "NONE",
  components: "FULL",
  negotiable: true,
  region: "서울 성동구",
  shipping: true,
  shippingCost: 0,
  status: "AVAILABLE",
  demo: true,
  createdAt: "2026-01-01T00:00:00.000Z",
});
export const practiceProducts = [
  sample("practice-iphone-blue", "아이폰 16 128GB 블루", 650000, 96),
  sample("practice-iphone-black", "아이폰 16 128GB 블랙", 640000, 92),
  sample("practice-iphone-15", "아이폰 15 128GB 핑크", 480000, 88),
  sample("practice-galaxy", "갤럭시 S24 256GB 그레이", 520000, 95),
  sample("practice-airpods", "에어팟 프로 2 화이트", 180000, null, "AUDIO"),
];
const normalize = (text: string) =>
  text
    .toLowerCase()
    .replace(/iphone/g, "아이폰")
    .replace(/\s+/g, "");
export const searchPractice = (query: string) =>
  practiceProducts.filter((p) => normalize(p.title).includes(normalize(query)));
const isTarget = (id: string) =>
  ["practice-iphone-blue", "practice-iphone-black"].includes(id);
const schema = z.object({
  pricingVersion: z.literal("condition-v1").optional(),
  status: z.enum(["active", "paused", "done"]),
  query: z.string().max(100),
  searched: z.boolean(),
  selectedId: z.string().nullable(),
  turns: z.number().int().min(0).max(12),
  approved: z.boolean(),
  paid: z.boolean(),
  received: z.boolean(),
  realCompleted: z.boolean(),
});
export type Practice = z.infer<typeof schema>;
export const initialPractice = (): Practice => ({
  pricingVersion: "condition-v1",
  status: "active",
  query: "",
  searched: false,
  selectedId: null,
  turns: 0,
  approved: false,
  paid: false,
  received: false,
  realCompleted: false,
});
export const tutorialKey = (userId: string) =>
  `agent-market:practice:v3:${userId}`;
export function conversationFor(
  state: Practice,
): (Decision & { role: Role })[] {
  const product = practiceProducts.find((p) => p.id === state.selectedId);
  if (!product) return [];
  const assessment = state.pricingVersion ? assessCondition(product) : null;
  const offers: (Decision & { role: Role })[] = [];
  for (let turn = 0; turn < state.turns; turn++) {
    const role: Role = turn % 2 ? "SELLER" : "BUYER";
    const own = offers.filter((offer) => offer.role === role);
    const decision = decide(
      {
        role,
        limitAmount: role === "BUYER" ? 620000 : 600000,
        targetAmount: role === "BUYER" ? assessment?.upper : undefined,
        openingAmount:
          role === "BUYER"
            ? 560000
            : assessment
              ? Math.max(600000, assessment.upper)
              : product.askingPrice,
        strategy: "BALANCED",
        negotiable: true,
        lastOffer: own.at(-1)?.price ?? null,
        decisionCount: own.length,
      },
      offers.at(-1),
    );
    offers.push({ ...decision, role });
    if (decision.kind !== "PROPOSE") break;
  }
  return offers;
}
export function practiceStep(state: Practice) {
  if (state.approved) return 4;
  if (conversationFor(state).at(-1)?.kind === "ACCEPT") return 3;
  if (state.selectedId) return 2;
  if (
    state.searched &&
    normalize(state.query).includes("아이폰16") &&
    searchPractice(state.query).some((p) => isTarget(p.id))
  )
    return 1;
  return 0;
}
export type PracticeAction =
  | { type: "search"; query: string }
  | { type: "select"; id: string }
  | {
      type:
        | "turn"
        | "approve"
        | "pay"
        | "receive"
        | "pause"
        | "resume"
        | "reset"
        | "real-complete";
    };
export function transitionPractice(
  state: Practice,
  action: PracticeAction,
): Practice {
  if (action.type === "reset") return initialPractice();
  if (action.type === "real-complete")
    return { ...state, status: "done", realCompleted: true };
  if (state.status === "done") return state;
  if (action.type === "pause") return { ...state, status: "paused" };
  if (action.type === "resume") return { ...state, status: "active" };
  if (state.status !== "active") return state;
  switch (action.type) {
    case "search":
      return {
        ...initialPractice(),
        query: action.query.trim().slice(0, 100),
        searched: true,
      };
    case "select":
      return practiceStep(state) === 1 &&
        searchPractice(state.query).some(
          (p) => p.id === action.id && isTarget(p.id),
        )
        ? { ...state, selectedId: action.id }
        : state;
    case "turn":
      return practiceStep(state) === 2
        ? { ...state, turns: Math.min(12, state.turns + 1) }
        : state;
    case "approve":
      return practiceStep(state) === 3 ? { ...state, approved: true } : state;
    case "pay":
      return state.approved ? { ...state, paid: true } : state;
    case "receive":
      return state.paid && state.approved
        ? { ...state, received: true, status: "done" }
        : state;
  }
}
export function restorePractice(raw: string | null): Practice {
  try {
    const s = schema.parse(JSON.parse(raw ?? "null"));
    if (s.realCompleted)
      return { ...initialPractice(), status: "done", realCompleted: true };
    if (
      s.selectedId &&
      (!isTarget(s.selectedId) ||
        !s.searched ||
        !normalize(s.query).includes("아이폰16") ||
        !searchPractice(s.query).some((p) => p.id === s.selectedId))
    )
      throw new Error("selection");
    if (s.turns && !s.selectedId) throw new Error("turns");
    if (s.approved && conversationFor(s).at(-1)?.kind !== "ACCEPT")
      throw new Error("approval");
    if (
      (s.paid && !s.approved) ||
      (s.received && !s.paid) ||
      (s.status === "done") !== s.received
    )
      throw new Error("fulfillment");
    return s;
  } catch {
    return initialPractice();
  }
}
