import { test, expect, type Page } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";

async function register(page: Page, suffix: string) {
  await page.goto("http://127.0.0.1:3213/");
  await expect(page.locator(".practice-workspace")).toHaveCount(0);
  await page
    .getByRole("button", { name: "새 계정 만들기", exact: true })
    .click();
  const email = `practice-${suffix}-${Date.now()}@example.test`;
  await page.getByLabel("이름", { exact: true }).fill("체험검증");
  await page.getByLabel("이메일", { exact: true }).fill(email);
  await page
    .getByLabel("비밀번호", { exact: true })
    .fill("Tutorial-only-password-2026");
  await page.getByRole("button", { name: "계정 만들기", exact: true }).click();
  await expect(
    page.getByRole("heading", { name: "아이폰 16을 검색해 보세요" }),
  ).toBeVisible();
  return email;
}
async function audit(page: Page) {
  expect(
    await page.evaluate(
      () => document.documentElement.scrollWidth <= innerWidth,
    ),
  ).toBe(true);
  const result = await new AxeBuilder({ page })
    .withTags(["wcag2a", "wcag2aa", "wcag21aa"])
    .analyze();
  expect(
    result.violations.map((v) => ({
      id: v.id,
      nodes: v.nodes.map((n) => n.target),
    })),
  ).toEqual([]);
}
for (const width of [320, 390, 768, 1440]) {
  test(`guided example search to first completed trade, persistence and isolation (${width}px)`, async ({
    page,
  }) => {
    test.setTimeout(90000);
    await page.setViewportSize({ width, height: 900 });
    await page.emulateMedia({
      colorScheme: width === 390 || width === 1440 ? "dark" : "light",
      reducedMotion: "reduce",
    });
    const errors: string[] = [];
    page.on("pageerror", (e) => errors.push(e.message));
    const email = await register(page, String(width));
    const before = await (
      await page.request.get("http://127.0.0.1:3213/api/state")
    ).json();
    const writes: string[] = [];
    page.on("request", (r) => {
      if (r.url().includes("/api/") && r.method() !== "GET")
        writes.push(r.url());
    });
    const guide = page.getByRole("complementary", { name: "현재 체험 안내" });
    await expect(page.locator(".practice-product")).toHaveCount(5);
    await expect(page.getByRole("dialog")).toHaveCount(0);
    await audit(page);
    await page.evaluate(() => window.scrollTo(0, 0));
    await page.screenshot({
      path: `evidence/practice-search-${width}.png`,
      fullPage: true,
    });
    await page.getByLabel("상품 검색", { exact: true }).fill("없는상품");
    await page.getByLabel("상품 검색", { exact: true }).press("Enter");
    await expect(page.locator(".practice-product")).toHaveCount(0);
    await expect(guide).toContainText("1 / 5 단계");
    await page
      .getByRole("button", { name: "검색어를 아이폰 16으로 바꾸기" })
      .click();
    await expect(page.getByLabel("상품 검색", { exact: true })).toBeFocused();
    await page.keyboard.press("Enter");
    await expect(page.locator(".practice-product")).toHaveCount(2);
    await expect(guide).toContainText("2 / 5 단계");
    await page
      .locator(".practice-product")
      .filter({ hasText: "블루" })
      .getByRole("button", { name: "이 상품으로 체험" })
      .click();
    await expect(guide).toContainText("3 / 5 단계");
    await page
      .getByRole("button", { name: "한 단계 진행", exact: true })
      .click();
    await expect(page.locator(".practice-message")).toHaveCount(1);
    await page.reload();
    await expect(page.locator(".practice-message")).toHaveCount(1);
    await expect(guide).toBeVisible();
    await page.getByRole("button", { name: "건너뛰기", exact: true }).click();
    await expect(
      page.getByRole("region", { name: "첫 거래 체험 이어하기" }),
    ).toContainText("3/5 단계");
    await page.reload();
    await expect(page.locator(".practice-workspace")).toHaveCount(0);
    await page
      .getByRole("button", { name: "체험 이어하기", exact: true })
      .click();
    await expect(page.locator(".practice-message")).toHaveCount(1);
    await page.getByRole("button", { name: "자동 진행", exact: true }).click();
    await expect(
      page.getByRole("button", { name: "AI가 협상하는 중…" }),
    ).toBeDisabled();
    await expect(guide).toContainText("4 / 5 단계", { timeout: 15000 });
    await expect(
      page.getByRole("button", { name: "이 조건으로 승인", exact: true }),
    ).toBeDisabled();
    await audit(page);
    await page.evaluate(() => window.scrollTo(0, 0));
    await page.screenshot({
      path: `evidence/practice-approval-${width}.png`,
      fullPage: true,
    });
    await page.getByLabel("상품·금액·배송 조건을 확인했어요").check();
    await page
      .getByRole("button", { name: "이 조건으로 승인", exact: true })
      .click();
    await expect(guide).toContainText("5 / 5 단계");
    await expect(
      page.getByRole("button", { name: "상품 받았어요 · 체험 거래 완료" }),
    ).toBeDisabled();
    await page
      .getByRole("button", { name: "체험 지급 확인", exact: true })
      .click();
    await page.reload();
    await expect(guide).toBeVisible();
    await expect(
      page.getByRole("button", { name: "체험 지급 확인됨" }),
    ).toBeDisabled();
    await page
      .getByRole("button", { name: "상품 받았어요 · 체험 거래 완료" })
      .click();
    await expect(
      page.getByRole("heading", { name: "첫 거래를 완료했어요" }),
    ).toBeVisible();
    await expect(guide).toHaveCount(0);
    await expect(
      page.getByRole("list", { name: "첫 거래 체험 단계" }),
    ).toHaveCount(0);
    await audit(page);
    await page.evaluate(() => window.scrollTo(0, 0));
    await page.screenshot({
      path: `evidence/practice-complete-${width}.png`,
      fullPage: true,
    });
    const after = await (
      await page.request.get("http://127.0.0.1:3213/api/state")
    ).json();
    for (const key of [
      "listings",
      "requests",
      "sessions",
      "transactions",
      "audits",
    ])
      expect(after[key]).toEqual(before[key]);
    expect(writes).toEqual([]);
    await page.getByRole("button", { name: "실제 상품 둘러보기" }).click();
    await page.reload();
    await expect(
      page.getByRole("region", { name: "첫 거래 체험 이어하기" }),
    ).toHaveCount(0);
    const logout = page.getByRole("button", {
      name: width < 768 ? "계정 로그아웃" : "로그아웃",
      exact: true,
    });
    await logout.click();
    await page.getByLabel("이메일", { exact: true }).fill(email);
    await page
      .getByLabel("비밀번호", { exact: true })
      .fill("Tutorial-only-password-2026");
    await page.getByRole("button", { name: "로그인", exact: true }).click();
    await expect(
      page.getByRole("navigation", { name: "주 메뉴" }),
    ).toBeVisible();
    await expect(page.locator(".practice-workspace")).toHaveCount(0);
    await page.getByRole("button", { name: "시작 안내 다시 보기" }).click();
    await expect(page.locator(".practice-product")).toHaveCount(5);
    expect(errors).toEqual([]);
  });
}

test("tutorial account switching preserves separate incomplete progress", async ({
  page,
}) => {
  const firstEmail = await register(page, "isolation-first");
  await page.getByLabel("상품 검색", { exact: true }).fill("아이폰16");
  await page.getByLabel("상품 검색", { exact: true }).press("Enter");
  await page
    .locator(".practice-product")
    .first()
    .getByRole("button", { name: "이 상품으로 체험" })
    .click();
  await page.getByRole("button", { name: "한 단계 진행", exact: true }).click();
  await expect(page.locator(".practice-message")).toHaveCount(1);
  await page.getByRole("button", { name: "로그아웃", exact: true }).click();
  await register(page, "isolation-second");
  await expect(page.locator(".practice-product")).toHaveCount(5);
  await expect(page.getByLabel("상품 검색", { exact: true })).toHaveValue("");
  await page.getByRole("button", { name: "로그아웃", exact: true }).click();
  await page.getByLabel("이메일", { exact: true }).fill(firstEmail);
  await page.getByLabel("비밀번호", { exact: true }).fill("Tutorial-only-password-2026");
  await page.getByRole("button", { name: "로그인", exact: true }).click();
  await expect(page.locator(".practice-message")).toHaveCount(1);
  await expect(
    page.getByRole("complementary", { name: "현재 체험 안내" }),
  ).toContainText("3 / 5 단계");
});

