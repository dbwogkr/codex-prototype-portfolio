import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { Prisma } from "@prisma/client";
import { randomUUID } from "node:crypto";
import { rateLimit, authSource } from "@/server/rate-limit";
import { db } from "@/server/db";
import {
  authenticate,
  createLogin,
  hashPassword,
  verifyPassword,
  demoEnabled,
  hashToken,
  changePassword,
} from "@/server/auth";
import { AppError, ensure } from "@/server/errors";
import { getState } from "@/server/queries";
import { readListingImage } from "@/server/images";
import {
  saveListing,
  withdrawListing,
  createRequest,
  saveSettings,
} from "@/server/catalog";
import {
  startNegotiation,
  stepNegotiation,
  runNegotiation,
} from "@/server/negotiation";
import {
  reviseTerms,
  decideApproval,
  attestTransaction,
} from "@/server/transactions";
import {
  listingSchema,
  requestSchema,
  settingsSchema,
  termsSchema,
} from "@/server/schemas";
import { parseIntent } from "@/domain/matching";
import {
  beginSubscription,
  changeSubscription,
  checkoutInfo,
} from "@/server/billing";
import { payOrder, reconcileOrder } from "@/server/billing-payments";
export const runtime = "nodejs";
export const dynamic = "force-dynamic";
const cookieName = "am_session";
const safeUser = (u: {
  id: string;
  name: string;
  email: string;
  demo: boolean;
}) => ({ id: u.id, name: u.name, email: u.email, demo: u.demo });
async function readBody(req: NextRequest) {
  ensure(
    req.headers.get("content-type")?.includes("application/json"),
    415,
    "JSON 요청만 지원합니다.",
  );
  ensure(
    Number(req.headers.get("content-length") || 0) <= 800000,
    413,
    "요청이 너무 큽니다.",
  );
  const reader = req.body?.getReader();
  ensure(reader, 400, "요청 본문이 필요합니다.");
  const chunks: Uint8Array[] = [];
  let bytes = 0;
  while (true) {
    const { done, value } = await reader.read();
    if (done) break;
    bytes += value.length;
    if (bytes > 800000) {
      await reader.cancel();
      throw new AppError(413, "요청이 너무 큽니다.");
    }
    chunks.push(value);
  }
  try {
    return JSON.parse(Buffer.concat(chunks).toString("utf8"));
  } catch {
    throw new AppError(400, "올바른 JSON 형식이 아닙니다.");
  }
}
async function dispatch(
  req: NextRequest,
  ctx: { params: Promise<{ path: string[] }> },
) {
  try {
    const { path } = await ctx.params;
    const route = path.join("/");
    const method = req.method;
    const configuredOrigin = process.env.APP_ORIGIN || "http://127.0.0.1:3210";
    ensure(
      req.headers.get("host") === new URL(configuredOrigin).host,
      403,
      "허용되지 않은 호스트입니다.",
    );
    if (method !== "GET")
      ensure(
        req.headers.get("origin") === configuredOrigin,
        403,
        "허용되지 않은 요청 출처입니다.",
      );
    if (method === "GET" && route === "health") {
      try {
        await db.$queryRaw`SELECT 1`;
      } catch {
        throw new AppError(503, "데이터 저장소에 연결할 수 없습니다.");
      }
      return NextResponse.json({
        ok: true,
        service: "agent-market",
        mode: demoEnabled() ? "simulation" : "account",
      });
    }
    if (method === "GET" && route === "auth/profiles") {
      const profiles = demoEnabled()
        ? await db.user.findMany({
            where: { demo: true },
            select: { id: true, name: true, email: true, demo: true },
            orderBy: { id: "asc" },
          })
        : [];
      return NextResponse.json({ demo: demoEnabled(), profiles });
    }
    const body = method === "GET" ? null : await readBody(req);
    if (
      method === "POST" &&
      ["auth/login", "auth/register", "auth/demo"].includes(route)
    ) {
      await rateLimit("auth-source", authSource(req.headers), 100, 15 * 60000);
      let user;
      if (route === "auth/demo") {
        ensure(
          demoEnabled() &&
            ["127.0.0.1", "localhost", "[::1]"].includes(
              new URL(configuredOrigin).hostname,
            ),
          403,
          "로컬 데모 모드에서만 계정을 전환할 수 있습니다.",
        );
        const data = z.object({ id: z.string().max(100) }).parse(body);
        await rateLimit("auth-account", data.id, 20, 15 * 60000);
        user = await db.user.findFirst({ where: { id: data.id, demo: true } });
        ensure(user, 404, "데모 계정이 없습니다.");
      } else {
        const data = z
          .object({
            email: z
              .string()
              .trim()
              .email()
              .max(200)
              .transform((s) => s.toLowerCase()),
            password: z.string().min(8).max(128),
            name: z.string().trim().min(2).max(30).optional(),
          })
          .parse(body);
        await rateLimit("auth-account", data.email, 10, 15 * 60000);
        if (route === "auth/register") {
          ensure(data.name, 422, "이름을 입력해 주세요.");
          user = await db.user.create({
            data: {
              email: data.email,
              name: data.name,
              passwordHash: await hashPassword(data.password),
              agents: {
                create: [
                  { name: `${data.name}의 구매 AI`, role: "BUYER" },
                  { name: `${data.name}의 판매 AI`, role: "SELLER" },
                ],
              },
            },
          });
        } else {
          user = await db.user.findUnique({ where: { email: data.email } });
          const valid = await verifyPassword(
            data.password,
            user?.passwordHash ||
              "00000000000000000000000000000000:" + "0".repeat(128),
          );
          ensure(user && valid, 401, "이메일 또는 비밀번호를 확인해 주세요.");
        }
      }
      const res = NextResponse.json(safeUser(user));
      res.cookies.set(
        cookieName,
        await createLogin(user.id, user.passwordHash),
        {
          httpOnly: true,
          sameSite: "strict",
          secure: configuredOrigin.startsWith("https:"),
          path: "/",
          maxAge: 43200,
        },
      );
      return res;
    }
    const token = req.cookies.get(cookieName)?.value;
    if (method === "POST" && route === "auth/logout") {
      if (token)
        await db.loginSession.deleteMany({
          where: { tokenHash: hashToken(token) },
        });
      const res = NextResponse.json({ ok: true });
      res.cookies.delete(cookieName);
      return res;
    }
    const user = await authenticate(token);
    await rateLimit("user", user.id, 180);
    let result: unknown;
    if (method === "GET" && path[0] === "images" && path.length === 2) {
      const image = await readListingImage(user.id, path[1]);
      return new NextResponse(image.bytes, {
        headers: {
          "Content-Type": image.type,
          "X-Content-Type-Options": "nosniff",
          "Content-Disposition": "inline",
          "Cache-Control": "private, max-age=60",
        },
      });
    }
    if (method === "POST" && route === "auth/password") {
      await rateLimit("password", user.id, 5, 15 * 60000);
      const data = z
        .object({
          currentPassword: z.string().min(1).max(128),
          newPassword: z.string().min(12).max(128),
        })
        .parse(body);
      result = await changePassword(
        user.id,
        data.currentPassword,
        data.newPassword,
      );
      const res = NextResponse.json(result);
      res.cookies.delete(cookieName);
      return res;
    } else if (method === "POST" && route === "billing/subscribe") {
      const input = z
        .object({
          consent: z.literal(true),
          policyVersion: z.string().max(100),
        })
        .strict()
        .parse(body);
      result = await beginSubscription(user.id, input.policyVersion);
    } else if (method === "POST" && route === "billing/subscription") {
      result = await changeSubscription(
        user.id,
        z.object({ cancel: z.boolean() }).strict().parse(body).cancel,
      );
    } else if (method === "POST" && route === "billing/checkout") {
      result = await checkoutInfo(
        user.id,
        z
          .object({ orderId: z.string().min(1).max(100) })
          .strict()
          .parse(body).orderId,
      );
    } else if (method === "POST" && route === "billing/pay") {
      const input = z
        .object({
          orderId: z.string().min(1).max(100),
          authKey: z.string().max(300).optional(),
          customerKey: z.string().max(100).optional(),
          paymentKey: z.string().max(200).optional(),
          amount: z.number().int().positive().optional(),
        })
        .strict()
        .parse(body);
      result = await payOrder(user.id, input.orderId, input);
    } else if (method === "POST" && route === "billing/reconcile") {
      result = await reconcileOrder(
        user.id,
        z
          .object({ orderId: z.string().min(1).max(100) })
          .strict()
          .parse(body).orderId,
      );
    } else if (method === "GET" && route === "state") {
      const search = (req.nextUrl.searchParams.get("q") || "").slice(0, 100);
      const category = z
        .enum(["", "DIGITAL", "AUDIO", "GAMING", "LIFESTYLE"])
        .parse(req.nextUrl.searchParams.get("category") || "");
      result = await getState(user.id, search, category);
    } else if (method === "POST" && route === "intent")
      result = parseIntent(
        z.object({ prompt: z.string().min(2).max(1000) }).parse(body).prompt,
      );
    else if (method === "POST" && route === "listings")
      result = await saveListing(user.id, listingSchema.parse(body));
    else if (method === "PATCH" && path[0] === "listings" && path.length === 2)
      result = await saveListing(user.id, listingSchema.parse(body), path[1]);
    else if (
      method === "POST" &&
      path[0] === "listings" &&
      path[2] === "withdraw"
    )
      result = await withdrawListing(user.id, path[1]);
    else if (method === "POST" && route === "requests")
      result = await createRequest(user.id, requestSchema.parse(body));
    else if (method === "POST" && route === "negotiations") {
      const d = z
        .object({
          requestId: z.string().max(100),
          listingId: z.string().max(100),
        })
        .parse(body);
      result = await startNegotiation(user.id, d.requestId, d.listingId);
    } else if (
      method === "POST" &&
      path[0] === "negotiations" &&
      path.length === 3
    ) {
      const id = path[1];
      if (path[2] === "step")
        result = await stepNegotiation(
          user.id,
          id,
          z.object({ turn: z.number().int().min(0).max(12) }).parse(body).turn,
        );
      else if (path[2] === "run") result = await runNegotiation(user.id, id);
      else if (path[2] === "terms")
        result = await reviseTerms(user.id, id, termsSchema.parse(body));
      else if (path[2] === "approve") {
        const d = z
          .object({
            version: z.number().int().positive(),
            decision: z.enum(["APPROVE", "REJECT"]),
          })
          .parse(body);
        result = await decideApproval(user.id, id, d.version, d.decision);
      } else throw new AppError(404, "요청한 기능이 없습니다.");
    } else if (
      method === "POST" &&
      path[0] === "transactions" &&
      path.length === 2
    )
      result = await attestTransaction(
        user.id,
        path[1],
        z
          .object({ action: z.enum(["PAID", "DELIVERED", "CANCEL"]) })
          .parse(body).action,
      );
    else if (method === "PATCH" && path[0] === "agents" && path.length === 2)
      result = await saveSettings(user.id, path[1], settingsSchema.parse(body));
    else throw new AppError(404, "요청한 기능이 없습니다.");
    return NextResponse.json(result, {
      headers: { "Cache-Control": "no-store" },
    });
  } catch (e) {
    if (e instanceof z.ZodError)
      return NextResponse.json(
        {
          error: "입력 내용을 확인해 주세요.",
          details: e.issues
            .map((i) => `${i.path.join(".")}: ${i.message}`)
            .slice(0, 5),
        },
        { status: 422 },
      );
    if (e instanceof AppError)
      return NextResponse.json(
        { error: e.message },
        {
          status: e.status,
          headers: e.retryAfter
            ? { "Retry-After": String(e.retryAfter) }
            : undefined,
        },
      );
    if (e instanceof Prisma.PrismaClientKnownRequestError && e.code === "P2002")
      return NextResponse.json(
        { error: "이미 등록되었거나 처리된 항목입니다." },
        { status: 409 },
      );
    console.error(
      "Agent Market request failure",
      e instanceof Error ? e.name : "UnknownError",
    );
    return NextResponse.json(
      { error: "요청을 처리하지 못했습니다. 잠시 후 다시 시도해 주세요." },
      { status: 500 },
    );
  }
}
async function handle(
  req: NextRequest,
  ctx: { params: Promise<{ path: string[] }> },
) {
  const started = Date.now();
  const requestId = randomUUID();
  const response = await dispatch(req, ctx);
  if (!response.headers.has("Cache-Control"))
    response.headers.set("Cache-Control", "no-store");
  response.headers.set("X-Request-Id", requestId);
  if (response.status >= 500) {
    const { path } = await ctx.params;
    console.error(
      JSON.stringify({
        event: "request_failed",
        requestId,
        method: req.method,
        route: path[0],
        status: response.status,
        durationMs: Date.now() - started,
      }),
    );
  }
  return response;
}
export { handle as GET, handle as POST, handle as PATCH };
