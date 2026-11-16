import { createCipheriv, createDecipheriv, randomBytes } from "node:crypto";
import { AppError, ensure } from "./errors";
import { requireBilling } from "./billing-config";

export class TossError extends AppError {
  constructor(
    public providerStatus: number,
    public providerCode: string,
  ) {
    super(
      502,
      "결제사에서 처리를 완료하지 못했습니다. 청구 내역에서 결과를 확인해 주세요.",
    );
  }
}
export async function tossRequest(
  path: string,
  body?: unknown,
  idempotencyKey?: string,
) {
  ensure(
    requireBilling() === "TOSS_TEST",
    503,
    "토스 테스트 결제만 허용합니다.",
  );
  const response = await fetch(`https://api.tosspayments.com/v1/${path}`, {
    method: body === undefined ? "GET" : "POST",
    headers: {
      Authorization:
        "Basic " +
        Buffer.from(process.env.TOSS_SECRET_KEY + ":").toString("base64"),
      "Content-Type": "application/json",
      ...(idempotencyKey ? { "Idempotency-Key": idempotencyKey } : {}),
    },
    body: body === undefined ? undefined : JSON.stringify(body),
    signal: AbortSignal.timeout(65000),
    redirect: "error",
    cache: "no-store",
  });
  const data = await response.json();
  if (!response.ok)
    throw new TossError(response.status, String(data.code || "UNKNOWN"));
  return data as Record<string, unknown>;
}
export function encryptBillingKey(value: string, owner: string) {
  const nonce = randomBytes(12);
  const cipher = createCipheriv(
    "aes-256-gcm",
    Buffer.from(process.env.BILLING_ENCRYPTION_KEY!, "hex"),
    nonce,
  );
  cipher.setAAD(Buffer.from(owner));
  return [
    nonce,
    cipher.update(value, "utf8"),
    cipher.final(),
    cipher.getAuthTag(),
  ]
    .map((b) => b.toString("base64"))
    .join(".");
}
export function decryptBillingKey(value: string, owner: string) {
  const [nonce, data, final, tag] = value
    .split(".")
    .map((s) => Buffer.from(s, "base64"));
  const cipher = createDecipheriv(
    "aes-256-gcm",
    Buffer.from(process.env.BILLING_ENCRYPTION_KEY!, "hex"),
    nonce,
  );
  cipher.setAAD(Buffer.from(owner));
  cipher.setAuthTag(tag);
  return Buffer.concat([
    cipher.update(Buffer.concat([data, final])),
    cipher.final(),
  ]).toString("utf8");
}

export function verifiedPayment(
  data: Record<string, unknown>,
  order: { id: string; amount: number },
) {
  ensure(
    data.orderId === order.id &&
      data.totalAmount === order.amount &&
      data.currency === "KRW" &&
      data.status === "DONE" &&
      typeof data.paymentKey === "string" &&
      data.paymentKey.length <= 200,
    502,
    "결제사 응답과 주문 정보가 일치하지 않습니다. 재결제하지 말고 확인해 주세요.",
  );
  let receiptUrl: string | null = null;
  const receipt = data.receipt as { url?: string } | undefined;
  if (receipt?.url) {
    try {
      const url = new URL(receipt.url);
      if (
        url.protocol === "https:" &&
        (url.hostname === "tosspayments.com" ||
          url.hostname.endsWith(".tosspayments.com"))
      )
        receiptUrl = url.href;
    } catch {
      /* Keep untrusted links out of payment history. */
    }
  }
  return { paymentKey: data.paymentKey as string, receiptUrl };
}
