import { createHash } from "node:crypto";
import { isIP } from "node:net";
import { atomic } from "./db";
import { AppError } from "./errors";

export function authSource(headers: Headers) {
  const ip = headers.get("cf-connecting-ip") || "";
  return process.env.TRUST_CLOUDFLARE_PROXY === "true" && isIP(ip)
    ? ip
    : "local";
}

export async function rateLimit(
  scope: string,
  subject: string,
  max: number,
  windowMs = 60000,
) {
  const key = createHash("sha256").update(`${scope}:${subject}`).digest("hex");
  const now = new Date();
  const record = await atomic(async (tx) => {
    await tx.rateLimit.deleteMany({ where: { expiresAt: { lte: now } } });
    return tx.rateLimit.upsert({
      where: { key },
      create: { key, count: 1, expiresAt: new Date(now.getTime() + windowMs) },
      update: { count: { increment: 1 } },
    });
  });
  if (record.count > max)
    throw new AppError(
      429,
      "요청 횟수 제한에 도달했습니다. 잠시 후 다시 시도해 주세요.",
      Math.max(
        1,
        Math.ceil((record.expiresAt.getTime() - now.getTime()) / 1000),
      ),
    );
}
