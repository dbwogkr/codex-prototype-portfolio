import { dismissPractice } from "./helpers";
import { test, expect, type Page } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";

async function audit(page: Page) {
  expect(
    await page.evaluate(
      () => document.documentElement.scrollWidth <= innerWidth,
    ),
  ).toBe(true);
  const result = await new AxeBuilder({ page })
    .withTags(["wcag2a", "wcag2aa", "wcag21aa"])
    .analyze();
  expect
    .soft(
      result.violations.map((v) => ({
        id: v.id,
        nodes: v.nodes.map((n) => ({
          target: n.target,
          summary: n.failureSummary,
        })),
      })),
    )
    .toEqual([]);
}
for (const width of [375, 1440]) {
  test(`Lucian themes, accessible views and actual filter recovery (${width}px)`, async ({
    page,
  }) => {
    test.setTimeout(180000);
    const errors: string[] = [];
    page.on("pageerror", (e) => errors.push(e.message));
    await page.setViewportSize({ width, height: 900 });
    await page.goto("/");
    await page.getByRole("button", { name: /김민준 · 구매자/ }).click();
    await dismissPractice(page);
    await expect(page.locator(".app-shell")).toBeVisible();
    for (const theme of ["light", "dark"]) {
      if (theme === "dark") {
        await page.getByRole("button", { name: "화면 테마 설정" }).click();
        const toggle = page
          .getByRole("switch", { name: "어두운 화면" })
          .first();
        await toggle.focus();
        await page.keyboard.press("Space");
        await expect(toggle).toBeChecked();
        await page.keyboard.press("Escape");
      }
      await expect(page.locator("html")).toHaveAttribute("data-theme", theme);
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
        await page
          .getByRole("navigation", { name: "주 메뉴" })
          .getByRole("button", { name, exact: true })
          .click();
        await audit(page);
        if (name === "대시보드" || name === "상품 탐색")
          await page.screenshot({
            path: `evidence/lucian-${theme}-${width}-${name === "대시보드" ? "home" : "explore"}.png`,
            fullPage: true,
          });
        if (name === "상품 탐색") {
          await page.getByLabel("최대 표시 가격").fill("1");
          await expect(
            page.getByRole("heading", { name: "검색 결과가 없어요" }),
          ).toBeVisible();
          const suggestion = page.getByRole("button", {
            name: /최대 가격 조건을 빼면 \d+개/,
          });
          await expect(suggestion).toBeVisible();
          await audit(page);
          await suggestion.click();
          await expect(page.getByLabel("상품 검색")).toBeFocused();
          expect(await page.locator(".product-card").count()).toBeGreaterThan(
            0,
          );
        }
        if (name === "거래 내역") {
          await page.getByRole("tab", { name: "전체 거래" }).focus();
          await page.keyboard.press("ArrowRight");
          await expect(
            page.getByRole("tab", { name: "구매", exact: true }),
          ).toHaveAttribute("aria-selected", "true");
          await page.keyboard.press("End");
          await expect(
            page.getByRole("tab", { name: "판매", exact: true }),
          ).toBeFocused();
        }
      }
      await page.getByRole("button", { name: "시작 안내 다시 보기" }).click();
      await audit(page);
      await page.getByLabel("상품 검색", { exact: true }).fill("아이폰 16");
      await page.getByLabel("상품 검색", { exact: true }).press("Enter");
      await expect(page.locator(".practice-product")).toHaveCount(2);
      await page.getByRole("button", { name: "건너뛰기", exact: true }).click();
    }
    await page.reload();
    await expect(page.locator("html")).toHaveAttribute("data-theme", "dark");
    expect(errors).toEqual([]);
  });
}
test("Lucian authentication, real error toast, loading and reduced motion", async ({
  page,
}) => {
  test.setTimeout(90000);
  await page.setViewportSize({ width: 375, height: 844 });
  await page.emulateMedia({ reducedMotion: "reduce", colorScheme: "dark" });
  let release: () => void = () => {};
  const gate = new Promise<void>((resolve) => {
    release = resolve;
  });
  await page.route("**/api/state", async (route) => {
    await gate;
    await route.continue();
  });
  await page.goto("http://127.0.0.1:3213/");
  await expect(page.locator(".u079")).toBeVisible();
  release();
  await page
    .getByRole("button", { name: "새 계정 만들기", exact: true })
    .click();
  await page.getByLabel("이메일", { exact: true }).fill("invalid");
  await page.getByLabel("비밀번호", { exact: true }).focus();
  await expect(page.getByText("이메일 형식을 확인해 주세요.")).toBeVisible();
  await page.getByLabel("비밀번호", { exact: true }).fill("Abcd1234!test");
  await expect(page.getByText("4 / 4 충족")).toBeVisible();
  await page
    .getByRole("button", { name: "비밀번호 보기", exact: true })
    .click();
  await expect(page.getByLabel("비밀번호", { exact: true })).toHaveAttribute(
    "type",
    "text",
  );
  await page
    .getByRole("button", { name: "비밀번호 숨기기", exact: true })
    .click();
  await page.getByLabel("이름", { exact: true }).fill("화면검증");
  await page
    .getByLabel("이메일", { exact: true })
    .fill(`lucian-${Date.now()}@example.test`);
  await audit(page);
  await page.screenshot({
    path: "evidence/lucian-auth-dark-375.png",
    fullPage: true,
  });
  await page
    .getByRole("button", { name: "이미 계정이 있어요", exact: true })
    .click();
  await page
    .getByLabel("이메일", { exact: true })
    .fill(`unknown-${Date.now()}@example.test`);
  await page
    .getByLabel("비밀번호", { exact: true })
    .fill("Incorrect-password-test");
  await page.getByRole("button", { name: "로그인", exact: true }).click();
  const error = page.locator(".u070-t[role=alert]");
  await expect(error).toBeVisible();
  await audit(page);
  await page.getByRole("button", { name: "알림 닫기" }).click();
  await expect(error).toHaveCount(0);
  await page.getByRole("button", { name: "화면 테마 설정" }).click();
  await page.getByRole("switch", { name: "어두운 화면" }).click();
  await expect(page.locator("html")).toHaveAttribute("data-theme", "light");
  await page.keyboard.press("Escape");
  await audit(page);
});
