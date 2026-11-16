const fs = require("node:fs");
const assert = require("node:assert/strict");
const { chromium, request } = require("@playwright/test");
const AxeBuilder = require("@axe-core/playwright").default;
const state = JSON.parse(fs.readFileSync("logs/public-access.json", "utf8"));
assert.equal(state.status, "ready");
assert.match(state.url, /^https:\/\/[a-z0-9-]+\.trycloudflare\.com$/);
(async () => {
  const api = await request.newContext({ baseURL: state.url });
  const health = await api.get("/api/health");
  assert.equal(health.status(), 200);
  assert.equal((await health.json()).mode, "account");
  assert.deepEqual(await (await api.get("/api/auth/profiles")).json(), {
    demo: false,
    profiles: [],
  });
  assert.equal((await api.get("/api/state")).status(), 401);
  assert.equal(
    (
      await api.post("/api/auth/demo", {
        headers: { origin: state.url },
        data: { id: "demo-buyer-1" },
      })
    ).status(),
    403,
  );
  assert.equal(
    (
      await api.post("/api/auth/register", {
        headers: { origin: "https://untrusted.example" },
        data: {},
      })
    ).status(),
    403,
  );
  const browser = await chromium.launch({ channel: "msedge", headless: true });
  const results = [];
  try {
    for (const { width, theme } of [1440, 390].flatMap((width) =>
      ["light", "dark"].map((theme) => ({ width, theme })),
    )) {
      const context = await browser.newContext({
        viewport: { width, height: 900 },
        isMobile: width === 390,
        hasTouch: width === 390,
        colorScheme: theme,
      });
      const page = await context.newPage();
      const errors = [];
      page.on("pageerror", (error) => errors.push(error.message));
      const response = await page.goto(state.url);
      assert.equal(response.status(), 200);
      await page.getByRole("button", { name: "로그인", exact: true }).waitFor();
      assert.equal(
        await page.locator("html").getAttribute("data-theme"),
        theme,
      );
      assert.equal(await page.getByRole("dialog").count(), 0);
      assert.equal(
        await page.getByRole("button", { name: "시작 안내 다시 보기" }).count(),
        0,
      );
      const audit = await new AxeBuilder({ page })
        .withTags(["wcag2a", "wcag2aa", "wcag21aa"])
        .analyze();
      assert.deepEqual(
        audit.violations.map((v) => ({
          id: v.id,
          nodes: v.nodes.map((n) => ({
            target: n.target,
            summary: n.failureSummary,
          })),
        })),
        [],
      );
      await page.screenshot({
        path: `evidence/public-login-${theme}-${width}.png`,
      });
      await page.getByRole("button", { name: "로그인", exact: true }).waitFor();
      assert.equal(
        await page.getByRole("button", { name: /김민준/ }).count(),
        0,
      );
      assert.equal(
        await page.evaluate(
          () => document.documentElement.scrollWidth <= innerWidth,
        ),
        true,
      );
      assert.deepEqual(errors, []);
      results.push({
        width,
        theme,
        status: "passed",
        javascriptErrors: errors,
        accessibilityViolations: audit.violations.length,
      });
      await context.close();
    }
    const report = {
      checkedAt: new Date().toISOString(),
      url: state.url,
      http: "passed",
      demoAccess: "disabled",
      tutorialBeforeLogin: false,
      browser: results,
    };
    fs.writeFileSync(
      "evidence/public-verification.json",
      JSON.stringify(report, null, 2),
    );
    console.log(JSON.stringify(report));
  } finally {
    await browser.close();
    await api.dispose();
  }
})().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
