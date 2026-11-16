import { ensure } from "./errors";

export type BillingMode = "OFF" | "SIMULATION" | "TOSS_TEST";
export function billingMode(): BillingMode {
  const mode = process.env.BILLING_MODE || "OFF";
  // Real charging is deliberately unavailable until the operator completes launch setup.
  if (mode === "SIMULATION") {
    const host = new URL(process.env.APP_ORIGIN || "http://127.0.0.1:3210")
      .hostname;
    return process.env.DEMO_MODE === "true" &&
      ["127.0.0.1", "localhost", "[::1]"].includes(host)
      ? mode
      : "OFF";
  }
  return mode === "TOSS_TEST" ? mode : "OFF";
}
export function tossReady() {
  return (
    /^test_ck_/.test(process.env.TOSS_CLIENT_KEY || "") &&
    /^test_sk_/.test(process.env.TOSS_SECRET_KEY || "") &&
    /^[a-fA-F0-9]{64}$/.test(process.env.BILLING_ENCRYPTION_KEY || "")
  );
}
export function requireBilling() {
  const mode = billingMode();
  ensure(
    mode !== "OFF",
    503,
    "현재 결제 준비 중입니다. 청구는 발생하지 않습니다.",
  );
  ensure(
    mode !== "TOSS_TEST" || tossReady(),
    503,
    "토스 테스트 결제 설정이 필요합니다.",
  );
  return mode;
}
