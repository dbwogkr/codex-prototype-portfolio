// Isolated UI review. Only the dedicated demo preview on port 3214 is used.
const { chromium } = require("@playwright/test");
const AxeBuilder = require("@axe-core/playwright").default;
const fs = require("node:fs");
const base = "http://127.0.0.1:3214";
const out = process.argv[2] || "evidence/ui-20261022";
fs.mkdirSync(out, { recursive: true });
(async () => {
  const browser = await chromium.launch({ channel: "msedge", headless: true });
  const results = [];
  try {
    for (const [width, theme] of [
      [1440, "light"],
      [390, "dark"],
      [320, "light"],
      [768, "light"],
      [1024, "dark"],
    ]) {
      const context = await browser.newContext({
        viewport: { width, height: 960 },
        colorScheme: theme,
        reducedMotion: "reduce",
      });
      const page = await context.newPage();
      page.setDefaultTimeout(45000);
      const errors = [];
      page.on("pageerror", (e) => errors.push(e.message));
      await page.goto(base, { timeout: 120000 });
      await page.getByRole("button", { name: /김민준 · 구매자/ }).click();
      await page.getByRole("button", { name: "건너뛰기", exact: true }).click();
      for (const [name, view] of [
        ["대시보드", "home"],
        ["상품 탐색", "explore"],
        ["구매 AI", "buy"],
      ]) {
        await page
          .getByRole("navigation", { name: "주 메뉴" })
          .getByRole("button", { name, exact: true })
          .click();
        // Navigation moves keyboard focus on the next frame; let it finish before framing the capture.
        await page.waitForFunction(
          () => document.activeElement?.id === "main-content",
        );
        await page.evaluate(() =>
          window.scrollTo({ top: 0, behavior: "instant" }),
        );
        await page.screenshot({
          path: `${out}/${view}-${theme}-${width}.png`,
          fullPage: false,
        });
        const violations = (
          await new AxeBuilder({ page })
            .withTags(["wcag2a", "wcag2aa", "wcag21aa"])
            .analyze()
        ).violations.map((v) => ({
          id: v.id,
          nodes: v.nodes.map((n) => ({
            target: n.target,
            summary: n.failureSummary,
          })),
        }));
        const overflow = await page.evaluate(
          () => document.documentElement.scrollWidth > innerWidth,
        );
        const headerClipped = await page
          .locator(".topbar")
          .evaluate((header) => {
            const bounds = header.getBoundingClientRect();
            return [...header.querySelectorAll("button, select")].some(
              (control) => {
                const rect = control.getBoundingClientRect();
                return (
                  rect.width > 0 &&
                  rect.height > 0 &&
                  (rect.top < bounds.top - 1 || rect.bottom > bounds.bottom + 1)
                );
              },
            );
          });
        const searchClipped = await page
          .locator(".market-search")
          .evaluateAll((fields) =>
            fields.some((field) => {
              const input = field.querySelector("input");
              if (!input) return false;
              const outer = field.getBoundingClientRect();
              const inner = input.getBoundingClientRect();
              return (
                inner.top < outer.top + 0.5 || inner.bottom > outer.bottom - 0.5
              );
            }),
          );
        results.push({
          width,
          theme,
          view,
          overflow,
          headerClipped,
          searchClipped,
          violations,
        });
        console.log(
          JSON.stringify({
            width,
            theme,
            view,
            overflow,
            headerClipped,
            searchClipped,
            violations: violations.length,
          }),
        );
      }
      if (errors.length) results.push({ width, errors });
      await context.close();
    }
    fs.writeFileSync(`${out}/review.json`, JSON.stringify(results, null, 2));
    if (
      results.some(
        (r) =>
          r.overflow ||
          r.headerClipped ||
          r.searchClipped ||
          r.violations?.length ||
          r.errors?.length,
      )
    )
      process.exitCode = 1;
  } finally {
    await browser.close();
  }
})().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
