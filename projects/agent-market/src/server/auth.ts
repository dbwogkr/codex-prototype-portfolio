import {
  randomBytes,
  scrypt as rawScrypt,
  timingSafeEqual,
  createHash,
} from "node:crypto";
import { promisify } from "node:util";
import { atomic, db } from "./db";
import { ensure } from "./errors";
const scrypt = promisify(rawScrypt);
export const hashToken = (token: string) =>
  createHash("sha256").update(token).digest("hex");
export async function hashPassword(password: string) {
  const salt = randomBytes(16).toString("hex");
  const hash = (await scrypt(password, salt, 64)) as Buffer;
  return `${salt}:${hash.toString("hex")}`;
}
export async function verifyPassword(password: string, stored: string) {
  const [salt, hex] = stored.split(":");
  if (!salt || !hex) return false;
  const hash = (await scrypt(password, salt, 64)) as Buffer;
  const expected = Buffer.from(hex, "hex");
  return expected.length === hash.length && timingSafeEqual(expected, hash);
}
export const demoEnabled = () => {
  const origin = new URL(process.env.APP_ORIGIN || "http://127.0.0.1:3210");
  return (
    process.env.DEMO_MODE === "true" &&
    ["127.0.0.1", "localhost", "[::1]"].includes(origin.hostname)
  );
};
export async function createLogin(userId: string, expectedHash?: string) {
  const token = randomBytes(32).toString("hex");
  await atomic(async (tx) => {
    if (expectedHash) {
      const user = await tx.user.findUnique({ where: { id: userId } });
      ensure(
        user?.passwordHash === expectedHash,
        401,
        "비밀번호가 변경되었습니다. 다시 로그인해 주세요.",
      );
    }
    await tx.loginSession.deleteMany({
      where: { expiresAt: { lt: new Date() } },
    });
    await tx.loginSession.create({
      data: {
        tokenHash: hashToken(token),
        userId,
        expiresAt: new Date(Date.now() + 12 * 60 * 60 * 1000),
      },
    });
  });
  return token;
}
export async function changePassword(
  userId: string,
  currentPassword: string,
  newPassword: string,
) {
  ensure(
    newPassword.length >= 12 && newPassword.length <= 128,
    422,
    "새 비밀번호는 12~128자로 입력해 주세요.",
  );
  ensure(
    currentPassword !== newPassword,
    422,
    "현재 비밀번호와 다른 비밀번호를 입력해 주세요.",
  );
  const user = await db.user.findUniqueOrThrow({ where: { id: userId } });
  ensure(!user.demo, 403, "데모 계정의 비밀번호는 변경할 수 없습니다.");
  ensure(
    await verifyPassword(currentPassword, user.passwordHash),
    401,
    "현재 비밀번호를 확인해 주세요.",
  );
  const passwordHash = await hashPassword(newPassword);
  await atomic(async (tx) => {
    const changed = await tx.user.updateMany({
      where: { id: userId, passwordHash: user.passwordHash },
      data: { passwordHash },
    });
    ensure(
      changed.count === 1,
      409,
      "비밀번호가 이미 변경되었습니다. 다시 로그인해 주세요.",
    );
    await tx.loginSession.deleteMany({ where: { userId } });
    await tx.auditLog.create({
      data: {
        userId,
        action: "PASSWORD_CHANGED",
        entityId: userId,
        detail: "비밀번호 변경 및 모든 기기 로그아웃",
      },
    });
  });
  return { ok: true };
}
export async function authenticate(token?: string) {
  ensure(token && /^[a-f0-9]{64}$/.test(token), 401, "로그인이 필요합니다.");
  const login = await db.loginSession.findUnique({
    where: { tokenHash: hashToken(token) },
    include: { user: { include: { agents: true } } },
  });
  ensure(
    login && login.expiresAt > new Date(),
    401,
    "로그인이 만료되었습니다. 다시 로그인해 주세요.",
  );
  return login.user;
}
