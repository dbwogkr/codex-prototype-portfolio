import { dismissPractice } from "./helpers";
import { test, expect, type Page } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";

async function audit(page: Page) {
  await page.locator("main").evaluate(async (element) => {
    await Promise.all(
      element
        .getAnimations({ subtree: true })
        .filter(
          (animation) => animation.effect?.getTiming().iterations !== Infinity,
        )
        .map((animation) => animation.finished.catch(() => {})),
    );
  });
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
      nodes: v.nodes.map((n) => ({
        target: n.target,
        summary: n.failureSummary,
      })),
    })),
  ).toEqual([]);
}

for (const width of [375, 1440]) {
  test.describe(`input mode ${width}`, () => {
    test.use({ isMobile: width === 375, hasTouch: width === 375 });
    test(`sorting, help and real clipboard feedback in both themes (${width}px)`, async ({
      page,
      context,
    }) => {
      test.setTimeout(120000);
      const errors: string[] = [];
      page.on("pageerror", (error) => errors.push(error.message));
      await page.setViewportSize({ width, height: 900 });
      if (width === 375) await page.emulateMedia({ reducedMotion: "reduce" });
      await context.grantPermissions(["clipboard-read", "clipboard-write"], {
        origin: "http://127.0.0.1:3211",
      });
      await page.goto("/");
      await expect(
        page.getByRole("button", { name: "로그인", exact: true }),
      ).toBeVisible();
      await expect(page.getByRole("dialog")).toHaveCount(0);
      await page.getByRole("button", { name: /김민준 · 구매자/ }).click();
      await dismissPractice(page);
      for (const theme of ["light", "dark"]) {
        if (theme === "dark") {
          await page.getByRole("button", { name: "화면 테마 설정" }).click();
          await page.getByRole("switch", { name: "어두운 화면" }).click();
          await page.keyboard.press("Escape");
        }
        await page
          .getByRole("navigation", { name: "주 메뉴" })
          .getByRole("button", { name: "설정", exact: true })
          .click();
        await page.getByRole("tab", { name: "자주 묻는 질문" }).click();
        const firstQuestion = page.getByRole("button", {
          name: "AI가 합의하면 바로 거래되나요?",
        });
        await firstQuestion.focus();
        await page.keyboard.press("ArrowDown");
        await page.keyboard.press("Enter");
        await expect(
          page.getByRole("region", { name: "내 예산과 최저가가 공개되나요?" }),
        ).toBeVisible();
        await expect(firstQuestion).toHaveAttribute("aria-expanded", "false");
        await page.keyboard.press("End");
        await expect(
          page.getByRole("button", {
            name: "휴대폰에서도 이어서 쓸 수 있나요?",
          }),
        ).toBeFocused();
        await page.keyboard.press("Space");
        await audit(page);
        await page.locator(".market-help").screenshot({
          path: `evidence/lucian-more-help-${theme}-${width}.png`,
        });

        await page
          .getByRole("navigation", { name: "주 메뉴" })
          .getByRole("button", { name: "상품 탐색", exact: true })
          .click();
        const sort = page.getByRole("button", {
          name: "상품 정렬",
          exact: true,
        });
        await sort.focus();
        await page.keyboard.press("ArrowDown");
        await page.keyboard.press("End");
        await audit(page);
        await page.locator(".explore-toolbar").screenshot({
          path: `evidence/lucian-more-sort-${theme}-${width}.png`,
        });
        await page.keyboard.press("Enter");
        await expect(sort).toBeFocused();
        await expect(sort).toContainText("높은 가격순");
        await expect(sort).toHaveAccessibleDescription(/높은 가격순/);
        let prices = (
          await page.locator(".product-price").allTextContents()
        ).map((price) => Number(price.replace(/\D/g, "")));
        expect(prices).toEqual([...prices].sort((a, b) => b - a));
        await sort.click();
        const lowerPrice = page.getByRole("option", {
          name: "낮은 가격순",
          exact: true,
        });
        if (width === 375) await lowerPrice.tap();
        else await lowerPrice.click();
        prices = (await page.locator(".product-price").allTextContents()).map(
          (price) => Number(price.replace(/\D/g, "")),
        );
        expect(prices).toEqual([...prices].sort((a, b) => a - b));
        await sort.click();
        await page.keyboard.press("Escape");
        await expect(sort).toBeFocused();
        await expect(page.getByRole("listbox")).toHaveCount(0);
        await page
          .getByRole("button", { name: "상세 보기", exact: true })
          .first()
          .click();
        const detail = page.getByRole("dialog");
        const title = await detail.locator("h2").innerText();
        await detail.getByRole("button", { name: "상품 정보 복사" }).focus();
        await page.keyboard.press("Enter");
        await expect(detail.getByRole("status")).toHaveText("복사됨");
        const clipboard = await page.evaluate(() =>
          navigator.clipboard.readText(),
        );
        expect(clipboard).toContain(title);
        expect(clipboard).toContain("판매가:");
        expect(clipboard).not.toMatch(/최저가|최대 예산/);
        await audit(page);
        await detail.locator(".copy-port").screenshot({
          path: `evidence/lucian-more-copy-${theme}-${width}.png`,
        });
        await page.keyboard.press("Escape");
      }
      // A denied clipboard write must expose a manual fallback, never a success check.
      await page
        .getByRole("button", { name: "상세 보기", exact: true })
        .first()
        .click();
      await page.evaluate(() => {
        Object.defineProperty(navigator.clipboard, "writeText", {
          configurable: true,
          value: () =>
            Promise.reject(new DOMException("Denied", "NotAllowedError")),
        });
      });
      await page.getByRole("button", { name: "상품 정보 복사" }).click();
      await expect(page.getByRole("dialog").getByRole("alert")).toContainText(
        "복사 권한을 확인",
      );
      await expect(page.locator(".copy-port")).not.toHaveClass(/is-copied/);
      await expect(
        page.getByRole("textbox", { name: "직접 복사할 상품 정보" }),
      ).toBeVisible();
      await audit(page);
      expect(errors).toEqual([]);
    });
  });
}
