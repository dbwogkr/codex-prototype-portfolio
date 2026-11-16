export type Role = "BUYER" | "SELLER";
export type Decision = {
  kind: "PROPOSE" | "ACCEPT" | "DECLINE";
  price: number;
};
export type AgentPolicy = {
  role: Role;
  limitAmount: number;
  targetAmount?: number | null;
  openingAmount: number;
  strategy: string;
  negotiable: boolean;
  lastOffer: number | null;
  decisionCount: number;
};
// An implementation receives its owner's policy and the last public message only.
// Future LLM implementations must obey the same validator and API budget.
export interface NegotiationStrategy {
  decide(
    policy: Readonly<AgentPolicy>,
    incoming?: Readonly<Decision>,
  ): Decision;
}
export function decide(
  p: Readonly<AgentPolicy>,
  incoming?: Readonly<Decision>,
): Decision {
  const buying = p.role === "BUYER";
  const buyerTarget = Math.min(p.limitAmount, p.targetAmount ?? p.limitAmount);
  const legal = (amount: number) =>
    buying ? amount <= buyerTarget : amount >= p.limitAmount;
  if (
    incoming &&
    legal(incoming.price) &&
    (buying || p.negotiable || incoming.price >= p.openingAmount)
  ) {
    return { kind: "ACCEPT", price: incoming.price };
  }
  const rounds = p.strategy === "FLEXIBLE" ? 2 : p.strategy === "FIRM" ? 4 : 3;
  const progress = Math.min(1, p.decisionCount / rounds);
  const target = buying
    ? buyerTarget
    : !p.negotiable
      ? p.openingAmount
      : p.limitAmount;
  const raw = p.openingAmount + (target - p.openingAmount) * progress;
  const price = buying
    ? Math.min(target, Math.ceil(raw / 1000) * 1000)
    : Math.max(target, Math.floor(raw / 1000) * 1000);
  if (p.lastOffer === target && incoming)
    return { kind: "DECLINE", price: target };
  return { kind: "PROPOSE", price };
}
export function validateDecision(
  p: Pick<AgentPolicy, "role" | "limitAmount" | "targetAmount">,
  d: Decision,
) {
  if (
    !["PROPOSE", "ACCEPT", "DECLINE"].includes(d.kind) ||
    !Number.isSafeInteger(d.price) ||
    d.price <= 0 ||
    (p.role === "BUYER" &&
      d.price > Math.min(p.limitAmount, p.targetAmount ?? p.limitAmount)) ||
    (p.role === "SELLER" && d.price < p.limitAmount)
  ) {
    throw new Error("에이전트 권한 범위를 벗어난 제안입니다.");
  }
}
export const ruleBasedStrategy: NegotiationStrategy = { decide };
