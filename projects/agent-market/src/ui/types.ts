import type { getState } from "../server/queries";
type Serialized<T> = T extends Date
  ? string
  : T extends Array<infer U>
    ? Serialized<U>[]
    : T extends object
      ? { [K in keyof T]: Serialized<T[K]> }
      : T;
export type MarketState = Serialized<Awaited<ReturnType<typeof getState>>>;
export type Product = MarketState["listings"][number];
export type MarketSession = MarketState["sessions"][number];
export type RequestItem = MarketState["requests"][number];
export type Agent = MarketState["me"]["agents"][number];
export type View =
  | "tutorial"
  | "home"
  | "buy"
  | "explore"
  | "sell"
  | "negotiations"
  | "approvals"
  | "history"
  | "settings";
export type Mutation = (
  path: string,
  body: unknown,
  method?: string,
  message?: string,
) => Promise<unknown>;
export const won = (n: number) =>
  new Intl.NumberFormat("ko-KR").format(n) + "원";
export const conditions: Record<string, string> = {
  LIKE_NEW: "거의 새것",
  GOOD: "상태 좋음",
  FAIR: "사용감 있음",
  ANY: "무관",
};
export const strategies: Record<string, string> = {
  BALANCED: "균형 있게",
  FIRM: "신중하게",
  FLEXIBLE: "빠른 합의",
};
export const categories: Record<string, string> = {
  DIGITAL: "디지털 기기",
  AUDIO: "음향 기기",
  GAMING: "게임 · 취미",
  LIFESTYLE: "라이프스타일",
};
export const statusNames: Record<string, string> = {
  AVAILABLE: "판매 중",
  RESERVED: "예약됨",
  SOLD: "판매 완료",
  WITHDRAWN: "판매 중지",
  NEGOTIATING: "협상 중",
  PENDING: "승인 대기",
  FAILED: "협상 결렬",
  CONFIRMED: "거래 확정",
  COMPLETED: "거래 완료",
  CANCELLED: "취소",
  REJECTED: "거절됨",
};
