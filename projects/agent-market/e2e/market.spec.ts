import { dismissPractice } from "./helpers";
import { test, expect, Page } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";
import fs from "node:fs";
async function login(page: Page, name = "김민준 · 구매자") {
  await page.goto("/");
  await page.getByRole("button", { name: new RegExp(name) }).click();
  await dismissPractice(page);
  await expect(page.getByRole("navigation", { name: "주 메뉴" })).toBeVisible();
}
async function nav(page: Page, name: string) {
  await page
    .getByRole("navigation", { name: "주 메뉴" })
    .getByRole("button", { name: new RegExp("^" + name) })
    .click();
}
for (const width of [1440, 390]) {
  test(`seller listing -> buyer natural language -> agents -> independent approval -> fulfillment (${width}px)`, async ({
    browser,
  }) => {
    const options = {
      baseURL: "http://127.0.0.1:3211",
      viewport: { width, height: 1000 },
      isMobile: width === 390,
      hasTouch: width === 390,
    };
    const seller = await browser.newPage(options),
      buyer = await browser.newPage(options);
    const errors: string[] = [];
    const productTitle = `E2E 아이폰 16 블루 ${width}`;
    for (const page of [seller, buyer])
      page.on("pageerror", (e) => errors.push(e.message));
    await login(seller, "박지우 · 판매자");
    await nav(seller, "판매 관리");
    await seller
      .getByRole("button", { name: "상품 등록", exact: true })
      .click();
    await seller.getByLabel("상품명", { exact: true }).fill(productTitle);
    await seller
      .getByLabel("상품 설명", { exact: true })
      .fill(
        "실제 UI에서 등록한 통합 테스트 상품. 외관이 깨끗하고 구성품이 있습니다.",
      );
    await seller
      .getByRole("combobox", { name: "상품 상태", exact: true })
      .selectOption("LIKE_NEW");
    await seller.getByLabel("배터리 상태 (%)", { exact: true }).fill("96");
    await seller
      .getByRole("combobox", { name: "작동 상태", exact: true })
      .selectOption("WORKING");
    await seller
      .getByRole("combobox", { name: "수리 이력", exact: true })
      .selectOption("NONE");
    await seller
      .getByRole("combobox", { name: "구성품", exact: true })
      .selectOption("FULL");
    await seller.getByText("상태 기반 가격 근거", { exact: true }).click();
    await expect(seller.locator(".condition-value-body")).toContainText(
      "정상 작동 확인",
    );
    await seller
      .getByRole("button", { name: "판매 AI에 상품 등록", exact: true })
      .click();
    await expect(seller.getByText(productTitle, { exact: true })).toBeVisible();
    await login(buyer);
    await buyer.screenshot({
      path: `evidence/home-${width}.png`,
      fullPage: true,
    });
    await nav(buyer, "구매 AI");
    await buyer
      .getByLabel("원하는 상품", { exact: true })
      .fill(
        "E2E 아이폰 16을 62만원 이내로 사고 싶어요. 배터리 90% 이상 깨끗한 제품",
      );
    await buyer
      .getByRole("button", { name: "구매 조건 분석", exact: true })
      .click();
    await buyer.getByLabel("상품 키워드").fill("E2E 아이폰 16");
    await buyer
      .getByRole("button", { name: "이 조건으로 매칭하기", exact: true })
      .click();
    const product = buyer.locator(".product-card").filter({
      has: buyer.getByRole("heading", {
        name: productTitle,
        exact: true,
      }),
    });
    await expect(product).toBeVisible();
    await product.getByText("상태 기반 가격 근거", { exact: true }).click();
    await expect(product.locator(".condition-value-body")).toContainText(
      "배터리 96%",
    );
    await product.getByRole("button", { name: "AI 협상 시작" }).click();
    await expect(
      buyer.getByRole("heading", { name: /AI 협상 센터/ }),
    ).toBeVisible();
    await buyer
      .getByRole("button", { name: "한 단계 진행", exact: true })
      .click();
    await expect(buyer.locator(".message")).toHaveCount(1);
    await expect(buyer.locator(".message").first()).toContainText("상태 근거:");
    await expect(
      buyer.locator(".negotiation-details .condition-value"),
    ).toContainText("기본 구성품 모두 있음");
    await buyer.getByRole("button", { name: "자동 진행", exact: true }).click();
    await expect(
      buyer.getByText("에이전트가 잠정 합의했어요", { exact: true }),
    ).toBeVisible();
    await buyer.screenshot({
      path: `evidence/negotiation-${width}.png`,
      fullPage: true,
    });
    await nav(buyer, "승인 대기함");
    let card = buyer.locator(".approval-card").filter({
      has: buyer.getByRole("heading", {
        name: productTitle,
        exact: true,
      }),
    });
    await card
      .getByRole("button", { name: "이 조건으로 승인", exact: true })
      .click();
    await expect(
      card.getByRole("button", { name: "내 승인 완료", exact: true }),
    ).toBeDisabled();
    await nav(seller, "승인 대기함");
    await seller.getByRole("button", { name: "새로고침", exact: true }).click();
    const sellerCard = seller.locator(".approval-card").filter({
      has: seller.getByRole("heading", {
        name: productTitle,
        exact: true,
      }),
    });
    await sellerCard.getByRole("button", { name: "조건 변경 요청" }).click();
    await sellerCard
      .getByLabel("거래 지역", { exact: true })
      .fill("서울 성동구 성수역 2번 출구");
    await sellerCard
      .getByRole("button", { name: "새 조건 제안", exact: true })
      .click();
    await buyer.getByRole("button", { name: "새로고침", exact: true }).click();
    await expect(
      card.getByRole("button", { name: "이 조건으로 승인", exact: true }),
    ).toBeEnabled();
    await sellerCard
      .getByRole("button", { name: "이 조건으로 승인", exact: true })
      .click();
    await card
      .getByRole("button", { name: "이 조건으로 승인", exact: true })
      .click();
    await nav(buyer, "거래 내역");
    let transaction = buyer.locator(".transaction-card").filter({
      has: buyer.getByRole("heading", {
        name: productTitle,
        exact: true,
      }),
    });
    await expect(
      transaction.getByText("거래 확정", { exact: true }),
    ).toBeVisible();
    await expect(
      transaction.getByText("거래 완료", { exact: true }),
    ).toHaveCount(0);
    buyer.on("dialog", (d) => d.accept());
    seller.on("dialog", (d) => d.accept());
    await transaction
      .getByRole("button", { name: "결제했어요", exact: true })
      .click();
    await transaction
      .getByRole("button", { name: "상품 받았어요", exact: true })
      .click();
    await nav(seller, "거래 내역");
    await seller.getByRole("button", { name: "새로고침", exact: true }).click();
    const sellerTransaction = seller.locator(".transaction-card").filter({
      has: seller.getByRole("heading", {
        name: productTitle,
        exact: true,
      }),
    });
    await sellerTransaction
      .getByRole("button", { name: "입금 확인했어요", exact: true })
      .click();
    await sellerTransaction
      .getByRole("button", { name: "상품 전달했어요", exact: true })
      .click();
    await expect(
      sellerTransaction.getByText("거래 완료", { exact: true }),
    ).toBeVisible();
    await expect(
      seller.getByRole("region", { name: "첫 거래 체험 이어하기" }),
    ).toHaveCount(0);
    await seller.screenshot({
      path: `evidence/transaction-${width}.png`,
      fullPage: true,
    });
    await nav(seller, "판매 관리");
    const item = seller
      .locator(".own-listing")
      .filter({ hasText: productTitle });
    await expect(item.getByText("판매 완료", { exact: true })).toBeVisible();
    expect(errors).toEqual([]);
    await seller.close();
    await buyer.close();
  });
}
test("empty search, profile isolation, mobile overflow, and accessibility", async ({
  page,
}) => {
  test.setTimeout(120000);
  await login(page);
  await nav(page, "상품 탐색");
  await page.getByRole("searchbox", { name: "상품 검색" }).fill("없는상품-ZZZ");
  await expect(
    page.getByRole("heading", { name: "검색 결과가 없어요" }),
  ).toBeVisible();
  await page.getByRole("searchbox", { name: "상품 검색" }).fill("");
  const results = [];
  for (const width of [320, 768, 1024, 1440]) {
    await page.setViewportSize({ width, height: 980 });
    for (const name of [
      "대시보드",
      "구매 AI",
      "상품 탐색",
      "판매 관리",
      "AI 협상 센터",
      "승인 대기함",
      "거래 내역",
      "설정",
    ]) {
      await nav(page, name);
      await expect(page.locator("main#main-content h1")).toBeVisible();
      const overflow = await page.evaluate(
        () => document.documentElement.scrollWidth > window.innerWidth + 1,
      );
      expect(overflow, `${width}px ${name} must fit viewport`).toBe(false);
    }
    await nav(page, "AI 협상 센터");
    if (width === 320)
      await page.screenshot({
        path: "evidence/mobile-negotiation.png",
        fullPage: true,
      });
  }
  for (const name of [
    "대시보드",
    "구매 AI",
    "상품 탐색",
    "판매 관리",
    "AI 협상 센터",
    "승인 대기함",
    "거래 내역",
    "설정",
  ]) {
    await nav(page, name);
    const a11y = await new AxeBuilder({ page })
      .withTags(["wcag2a", "wcag2aa", "wcag21a", "wcag21aa"])
      .analyze();
    results.push({
      view: name,
      violations: a11y.violations.map((v) => ({
        id: v.id,
        impact: v.impact,
        nodes: v.nodes.map((n) => ({
          target: n.target,
          summary: n.failureSummary,
        })),
      })),
    });
  }
  fs.writeFileSync(
    "evidence/accessibility.json",
    JSON.stringify(results, null, 2),
  );
  expect(
    results.map((r) => ({
      view: r.view,
      issues: r.violations.map((v) => v.id),
    })),
  ).toEqual(results.map((r) => ({ view: r.view, issues: [] })));
  await page.getByLabel("데모 계정 전환").selectOption("demo-buyer-2");
  await dismissPractice(page);
  await nav(page, "AI 협상 센터");
  await expect(page.locator(".inbox-item")).toHaveCount(0);
});
test("HTTP rejects CSRF, missing login, invalid input, and non-owner access", async ({
  request,
}) => {
  const origin = "http://127.0.0.1:3211";
  expect((await request.get("/api/state")).status()).toBe(401);
  expect(
    (
      await request.post("/api/auth/demo", {
        data: { id: "demo-buyer-1" },
        headers: { origin: "https://untrusted.example" },
      })
    ).status(),
  ).toBe(403);
  expect(
    (
      await request.post("/api/auth/demo", {
        data: { id: "demo-buyer-1" },
        headers: { origin },
      })
    ).ok(),
  ).toBeTruthy();
  const state = await (await request.get("/api/state")).json();
  expect(
    state.listings.every(
      (l: Record<string, unknown>) => !("minimumPrice" in l),
    ),
  ).toBeTruthy();
  const target = state.sessions[0];
  expect(
    (
      await request.post("/api/listings", {
        data: { title: "bad" },
        headers: { origin },
      })
    ).status(),
  ).toBe(422);
  expect(
    (
      await request.post("/api/auth/demo", {
        data: { id: "demo-buyer-2" },
        headers: { origin },
      })
    ).ok(),
  ).toBeTruthy();
  expect(
    (
      await request.post(`/api/negotiations/${target.id}/run`, {
        data: {},
        headers: { origin },
      })
    ).status(),
  ).toBe(404);
  expect(
    (await request.get("/api/state")).headers()["x-content-type-options"],
  ).toBe("nosniff");
});
