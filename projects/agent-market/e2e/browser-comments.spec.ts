import { dismissPractice } from "./helpers";
import { test, expect, type Page } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";

async function nav(page: Page, name: string) {
  await page
    .getByRole("navigation", { name: "주 메뉴" })
    .getByRole("button", { name, exact: true })
    .click();
}
for (const width of [375, 1440]) {
  test.describe(`browser comments ${width}`, () => {
    test.use({ hasTouch: width === 375, isMobile: width === 375 });
    test("contextual empty states, settings FAQ, orbit brand and subtle motion", async ({
      page,
    }) => {
      test.setTimeout(120000);
      await page.setViewportSize({ width, height: 960 });
      await page.goto("/");
      await expect(page.locator(".brand .orbit-mark")).toBeVisible();
      await page.getByRole("button", { name: /이서연 · 구매자/ }).click();
      await dismissPractice(page);
      await expect(page.locator(".network-card")).toHaveCount(0);
      for (const theme of ["light", "dark"]) {
        await page.getByRole("button", { name: "화면 테마 설정" }).click();
        const toggle = page.getByRole("switch", { name: "어두운 화면" });
        if (
          (await toggle.getAttribute("aria-checked")) !==
          String(theme === "dark")
        )
          await toggle.click();
        await page.keyboard.press("Escape");
        await nav(page, "대시보드");
        await expect(page.locator(".u088")).toHaveCount(1);
        await expect(page.locator(".market-help")).toHaveCount(0);
        const stat = page.locator(".stat").first();
        await stat.scrollIntoViewIfNeeded();
        const box = (await stat.boundingBox())!;
        await page.mouse.move(
          box.x + box.width * 0.85,
          box.y + box.height * 0.25,
        );
        if (width === 1440) {
          await expect(stat).toHaveClass(/is-live/);
          await expect
            .poll(() =>
              stat.evaluate((el) =>
                Math.abs(
                  parseFloat(
                    (el as HTMLElement).style.getPropertyValue("--ry"),
                  ),
                ),
              ),
            )
            .toBeGreaterThan(0.2);
          await expect
            .poll(() =>
              stat.evaluate((el) =>
                Math.abs(
                  parseFloat(
                    (el as HTMLElement).style.getPropertyValue("--ry"),
                  ),
                ),
              ),
            )
            .toBeLessThanOrEqual(1.8);
          await page.mouse.move(3, 3);
          await expect(stat).not.toHaveClass(/is-live/);
          await expect
            .poll(() =>
              stat.evaluate((el) =>
                (el as HTMLElement).style.getPropertyValue("--ry"),
              ),
            )
            .toBe("0deg");
          await page.emulateMedia({ reducedMotion: "reduce" });
          await page.mouse.move(box.x + box.width * 0.8, box.y + 20);
          await stat.evaluate(
            () =>
              new Promise<void>((resolve) =>
                requestAnimationFrame(() =>
                  requestAnimationFrame(() => resolve()),
                ),
              ),
          );
          await expect(stat).toHaveCSS("transform", "none");
          await expect(stat).not.toHaveClass(/is-live/);
          await page.emulateMedia({ reducedMotion: "no-preference" });
        } else {
          await expect(stat).not.toHaveClass(/is-live/);
        }
        await page.mouse.move(3, 3);
        await page.evaluate(() =>
          window.scrollTo({ top: 0, behavior: "instant" }),
        );
        await page.screenshot({
          path: `evidence/comments-home-${theme}-${width}.png`,
          fullPage: false,
        });
        for (const [name, kind] of [
          ["구매 AI", "search"],
          ["판매 관리", "listing"],
          ["AI 협상 센터", "conversation"],
          ["승인 대기함", "approval"],
          ["거래 내역", "receipt"],
        ]) {
          await nav(page, name);
          await expect(page.locator(".u088")).toHaveCount(0);
          await expect(
            page.locator(`.context-empty-${kind}`).first(),
          ).toBeVisible();
          await expect(page.locator(".market-help")).toHaveCount(0);
          expect(
            await page.evaluate(
              () => document.documentElement.scrollWidth <= innerWidth,
            ),
          ).toBe(true);
          if (name === "구매 AI") {
            if (theme === "light") {
              await page
                .getByLabel("원하는 상품", { exact: true })
                .fill("관측 망원경 5만원");
              await page
                .getByRole("button", { name: "구매 조건 분석" })
                .click();
              await page
                .getByLabel("상품 키워드", { exact: true })
                .fill("미등록주석검증상품");
              await page
                .getByRole("button", { name: "이 조건으로 매칭하기" })
                .click();
            }
            await expect(
              page.getByRole("heading", {
                name: "조건에 맞는 등록 상품이 없어요",
              }),
            ).toBeVisible();
            await page
              .getByRole("button", { name: "검색 조건 바꾸기" })
              .click();
            await expect(
              page.getByLabel("원하는 상품", { exact: true }),
            ).toBeFocused();
            // Wait for the actual success toast to finish before auditing static page contrast.
            // Toast contrast and pause/dismiss behavior have their own dedicated tests.
            await page.mouse.move(3, 3);
            await expect(page.locator(".u070-t")).toHaveCount(0, {
              timeout: 7000,
            });
            await page.evaluate(() =>
              window.scrollTo({ top: 0, behavior: "instant" }),
            );
            await page.screenshot({
              path: `evidence/comments-buy-${theme}-${width}.png`,
              fullPage: false,
            });
          }
        }
        await nav(page, "설정");
        const general = page.getByRole("tab", { name: "에이전트·계정" });
        await general.focus();
        await page.keyboard.press("End");
        await expect(
          page.getByRole("tab", { name: "자주 묻는 질문" }),
        ).toBeFocused();
        await expect(
          page.getByRole("heading", { name: "자주 묻는 질문" }),
        ).toBeVisible();
        await page
          .getByRole("button", { name: "결제와 배송도 자동으로 되나요?" })
          .click();
        await expect(
          page.getByRole("region", { name: "결제와 배송도 자동으로 되나요?" }),
        ).toContainText("실제 결제나 배송을 실행하지 않아요");
        await page.mouse.move(3, 3);
        await page.locator(".market-help").evaluate(async (el) => {
          await Promise.all(
            el
              .getAnimations({ subtree: true })
              .filter((a) => a.effect?.getTiming().iterations !== Infinity)
              .map((a) => a.finished.catch(() => {})),
          );
        });
        const audit = await new AxeBuilder({ page })
          .withTags(["wcag2a", "wcag2aa", "wcag21aa"])
          .analyze();
        expect(
          audit.violations.map((v) => ({
            id: v.id,
            nodes: v.nodes.map((n) => ({
              target: n.target,
              summary: n.failureSummary,
            })),
          })),
        ).toEqual([]);
        await page.screenshot({
          path: `evidence/comments-faq-${theme}-${width}.png`,
          fullPage: false,
        });
        await page.keyboard.press("Tab");
      }
    });
  });
}
