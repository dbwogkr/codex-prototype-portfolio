import { test, expect } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";
const baseURL = "http://127.0.0.1:3215";
test("payment return clears temporary URL values and never treats an unverified return as paid", async ({ page }) => {
  await page.goto("/billing/return?failed=1&authKey=browser-fixture");
  await expect(page.getByRole("main").getByRole("alert")).toContainText("인증을 완료하지 못했습니다");
  await expect(page).toHaveURL(`${baseURL}/billing/return`);
  const rejected = page.waitForResponse((r) => r.url().endsWith("/api/billing/pay"));
  await page.goto("/billing/return?orderId=missing&paymentKey=browser-fixture&amount=29000");
  expect((await rejected).status()).toBe(401);
  await expect(page.getByRole("main").getByRole("alert")).toBeVisible();
  await expect(page).toHaveURL(`${baseURL}/billing/return`);
  await expect(page.getByText("테스트 결제가 완료되었습니다.", { exact: false })).toHaveCount(0);
});
test("seller approval discloses fee, completion creates an invoice and only its owner can pay", async ({
  page,
  browser,
}) => {
  const profiles = await (await page.request.get("/api/auth/profiles")).json();
  const seller = profiles.profiles[4].id,
    buyer = profiles.profiles[3].id;
  const buyerContext = await browser.newContext({ baseURL });
  async function post(
    client: typeof page.request,
    route: string,
    data: unknown,
  ) {
    const response = await client.post(`/api/${route}`, {
      headers: { origin: baseURL },
      data,
    });
    expect(response.ok(), await response.text()).toBeTruthy();
    return response.json();
  }
  try {
    await post(page.request, "auth/demo", { id: seller });
    await post(buyerContext.request, "auth/demo", { id: buyer });
    const l = await post(page.request, "listings", {
      title: "수수료 화면 검증폰",
      description: "브라우저 수수료 검증 상품",
      category: "DIGITAL",
      image: "",
      condition: "GOOD",
      battery: 95,
      askingPrice: 650000,
      minimumPrice: 580000,
      negotiable: true,
      region: "서울 성동구",
      shipping: true,
      shippingCost: 3000,
      strategy: "BALANCED",
      platforms: ["INTERNAL"],
    });
    const r = await post(buyerContext.request, "requests", {
      prompt: "수수료 화면 검증폰 구매",
      keywords: ["수수료 화면 검증폰"],
      maxBudget: 630000,
      openingPercent: 85,
      minBattery: 0,
      minCondition: "ANY",
      region: "",
      delivery: "SHIPPING",
      strategy: "BALANCED",
    });
    const s = await post(buyerContext.request, "negotiations", {
      requestId: r.id,
      listingId: l.id,
    });
    await post(buyerContext.request, `negotiations/${s.id}/run`, {});
    await page.goto("/");
    await page.getByRole("button", { name: "건너뛰기", exact: true }).click();
    await page
      .getByRole("button", { name: "승인 대기함", exact: true })
      .click();
    await expect(
      page.getByText("판매 수수료 (테스트)", { exact: true }),
    ).toBeVisible();
    await expect(
      page.getByText("수수료 차감 후 상품 금액", { exact: true }),
    ).toBeVisible();
    await page.screenshot({
      path: "evidence/billing-20261027/fee-approval.png",
      fullPage: true,
    });
    await post(buyerContext.request, `negotiations/${s.id}/approve`, {
      version: 1,
      decision: "APPROVE",
    });
    await page
      .getByRole("button", { name: "이 조건으로 승인", exact: true })
      .click();
    await expect(
      page.getByText("지금은 확인할 합의안이 없어요", { exact: true }),
    ).toBeVisible();
    const state = await (await page.request.get("/api/state")).json();
    const t = state.transactions.find(
      (t: { sessionId: string }) => t.sessionId === s.id,
    );
    for (const [client, action] of [
      [page.request, "PAID"],
      [buyerContext.request, "PAID"],
      [page.request, "DELIVERED"],
      [buyerContext.request, "DELIVERED"],
    ] as const)
      await post(client, `transactions/${t.id}`, { action });
    const after = await (await page.request.get("/api/state")).json();
    const invoice = after.billing.orders.find(
      (o: { transactionId: string }) => o.transactionId === t.id,
    );
    expect(invoice.amount).toBe(Math.ceil(t.price * 0.03));
    expect(
      (
        await buyerContext.request.post("/api/billing/checkout", {
          headers: { origin: baseURL },
          data: { orderId: invoice.id },
        })
      ).status(),
    ).toBe(404);
    await page.reload();
    await page.getByRole("button", { name: "설정", exact: true }).click();
    await page.getByRole("tab", { name: "구독·수수료" }).click();
    await page
      .getByRole("button", { name: "테스트 결제", exact: true })
      .click();
    await expect(
      page.getByText("테스트 결제 완료 · 시뮬레이션", { exact: true }),
    ).toBeVisible();
  } finally {
    await buyerContext.close();
  }
});
for (const [index, width] of [320, 768, 1440].entries()) {
  test(`subscription consent, cancellation, persisted state and responsive billing (${width}px)`, async ({
    page,
  }) => {
    await page.setViewportSize({ width, height: 1000 });
    await page.emulateMedia({ colorScheme: "light", reducedMotion: "reduce" });
    const errors: string[] = [];
    page.on("pageerror", (e) => errors.push(e.message));
    const profiles = await (
      await page.request.get("/api/auth/profiles")
    ).json();
    const id = profiles.profiles[index].id;
    expect(
      (
        await page.request.post("/api/auth/demo", {
          headers: { origin: baseURL },
          data: { id },
        })
      ).ok(),
    ).toBeTruthy();
    await page.goto("/");
    await page.getByRole("button", { name: "건너뛰기", exact: true }).click();
    await page.getByRole("button", { name: "설정", exact: true }).click();
    const general = page.getByRole("tab", { name: "에이전트·계정" });
    await general.focus();
    await page.keyboard.press("ArrowRight");
    await expect(page.getByRole("tab", { name: "구독·수수료" })).toBeFocused();
    const panel = page.getByRole("tabpanel", { name: "구독·수수료" });
    await expect(
      panel.getByRole("button", { name: "Pro 테스트 가입", exact: true }),
    ).toBeDisabled();
    await panel.getByRole("checkbox").check();
    await panel
      .getByRole("button", { name: "Pro 테스트 가입", exact: true })
      .click();
    await expect(panel.getByText("Pro 이용 중", { exact: true })).toBeVisible();
    await expect(
      panel.getByText("테스트 결제 완료 · 시뮬레이션"),
    ).toBeVisible();
    await panel.getByRole("button", { name: "다음 결제부터 해지" }).click();
    await expect(panel.getByText("해지 예약됨", { exact: true })).toBeVisible();
    await page.reload();
    await page.getByRole("tab", { name: "구독·수수료" }).click();
    await expect(panel.getByText("해지 예약됨", { exact: true })).toBeVisible();
    await panel.getByRole("button", { name: "해지 예약 취소" }).click();
    await expect(panel.getByText("Pro 이용 중", { exact: true })).toBeVisible();
    await panel.getByLabel("월 판매 상품 금액 합계 (원)").fill("2900000");
    await expect(panel.locator(".billing-calculations")).toContainText(
      "87,000원",
    );
    for (const theme of ["light", "dark"]) {
      if (theme === "dark") {
        await page.getByRole("button", { name: "화면 테마 설정" }).click();
        await page.getByRole("switch", { name: "어두운 화면" }).click();
        await page.keyboard.press("Escape");
      }
      expect(
        await page.evaluate(
          () => document.documentElement.scrollWidth <= innerWidth,
        ),
      ).toBe(true);
      expect(
        (
          await new AxeBuilder({ page })
            .withTags(["wcag2a", "wcag2aa", "wcag21aa"])
            .analyze()
        ).violations.map((v) => ({
          id: v.id,
          nodes: v.nodes.map((n) => n.target),
        })),
      ).toEqual([]);
      await page.mouse.move(1, 1);
      await expect(page.locator(".u070-t")).toHaveCount(0, { timeout: 7000 });
      await page.evaluate(() => window.scrollTo({ top: 0, behavior: "instant" }));
      await page.screenshot({
        path: `evidence/billing-20261027/billing-${theme}-${width}.png`,
        fullPage: true,
      });
      await page.screenshot({
        path: `evidence/billing-20261027/billing-${theme}-${width}-viewport.png`,
        fullPage: false,
      });
    }
    expect(errors).toEqual([]);
    const crossOrigin = await page.request.post("/api/billing/subscribe", {
      headers: { origin: "https://untrusted.invalid" },
      data: { consent: true, policyVersion: "2026-10-27-test-v1" },
    });
    expect(crossOrigin.status()).toBe(403);
  });
}
test("account deployment exposes pricing but cannot simulate or collect money", async ({
  page,
}) => {
  const url = "http://127.0.0.1:3213";
  const signup = await page.request.post(`${url}/api/auth/register`, {
    headers: { origin: url },
    data: {
      name: "결제준비검증",
      email: `billing-off-${Date.now()}@example.test`,
      password: "test-only-account-password",
    },
  });
  expect(signup.ok()).toBeTruthy();
  await page.goto(url);
  await page.getByRole("button", { name: "건너뛰기", exact: true }).click();
  await page.getByRole("button", { name: "설정", exact: true }).click();
  await page.getByRole("tab", { name: "구독·수수료" }).click();
  await expect(
    page.getByRole("button", { name: "결제 연결 준비 중" }),
  ).toBeDisabled();
  const response = await page.request.post(`${url}/api/billing/subscribe`, {
    headers: { origin: url },
    data: { consent: true, policyVersion: "2026-10-27-test-v1" },
  });
  expect(response.status()).toBe(503);
  const state = await (await page.request.get(`${url}/api/state`)).json();
  expect(state.billing.orders).toEqual([]);
  expect(state.billing.pro).toBe(false);
});
