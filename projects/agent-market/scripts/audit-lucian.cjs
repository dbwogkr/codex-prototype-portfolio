// Run only against the isolated demo E2E server; never writes listings or trades.
const { chromium } = require("playwright");
const AxeBuilder = require("@axe-core/playwright").default;
const fs = require("node:fs");
(async () => {
  const browser = await chromium.launch({ channel: "msedge", headless: true });
  const context = await browser.newContext({ viewport: { width: 375, height: 900 } });
  const page = await context.newPage();
  const findings = [];
  try {
    await page.goto("http://127.0.0.1:3211/");
    await page.getByRole("button", { name: /김민준 · 구매자/ }).click();
    await page.getByRole("button", { name: "건너뛰기", exact: true }).click();
    await page.locator(".app-shell").waitFor();
    await page.getByRole("button", { name: "화면 테마 설정" }).click();
    await page.getByRole("switch", { name: "어두운 화면" }).click();
    await page.keyboard.press("Escape");
    for (const name of ["대시보드", "구매 AI", "상품 탐색", "판매 관리", "AI 협상 센터", "승인 대기함", "거래 내역", "AI 설정"]) {
      await page.getByRole("navigation", { name: "주 메뉴" }).getByRole("button", { name, exact: true }).click();
      const result = await new AxeBuilder({ page }).withTags(["wcag2a", "wcag2aa", "wcag21aa"]).analyze();
      const layout = await page.evaluate(() => ({ overflow: document.documentElement.scrollWidth > innerWidth, focus: document.activeElement?.tagName, skip: document.querySelector('.skip-link').getBoundingClientRect().toJSON(), scrollY }));
      findings.push({ name, layout, violations: result.violations.map(v => ({ id: v.id, nodes: v.nodes.map(n => ({ target: n.target, summary: n.failureSummary })) })) });
      if (name === "대시보드" || name === "AI 설정") await page.screenshot({ path: `evidence/lucian-audit-${name === "대시보드" ? "home" : "settings"}.png`, fullPage: true });
    }
    await page.getByRole("button", { name: "시작 안내 다시 보기" }).click();
    for (let step = 0; step < 3; step++) {
      const result = await new AxeBuilder({ page }).withTags(["wcag2a", "wcag2aa", "wcag21aa"]).analyze();
      findings.push({ name: `tutorial-${step}`, violations: result.violations.map(v => ({ id: v.id, nodes: v.nodes.map(n => ({ target: n.target, summary: n.failureSummary })) })) });
      if(step<2)await page.getByRole("button",{name:"다음",exact:true}).click();
    }
    fs.writeFileSync("evidence/lucian-audit.json", JSON.stringify(findings, null, 2));
    console.log(JSON.stringify(findings));
  } finally { await browser.close(); }
})().catch(e => {console.error(e);process.exitCode=1;});
