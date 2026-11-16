import { test, expect } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";

for (const width of [375, 1440]) {
  test(`account controls keep their place during a real failed request (${width}px)`, async ({
    page,
  }) => {
    test.setTimeout(90000);
    await page.setViewportSize({ width, height: 844 });
    await page.emulateMedia({ colorScheme: "light", reducedMotion: "reduce" });
    const errors: string[] = [];
    page.on("pageerror", (error) => errors.push(error.message));
    await page.goto("http://127.0.0.1:3213/");
    for (const theme of ["light", "dark"]) {
      if (theme === "dark") {
        await page.getByRole("button", { name: "화면 테마 설정" }).click();
        await page.getByRole("switch", { name: "어두운 화면" }).click();
        await page.keyboard.press("Escape");
      }
      const email = page.getByLabel("이메일", { exact: true });
      const password = page.getByLabel("비밀번호", { exact: true });
      const submit = page.locator("button[type=submit]");
      await expect(submit).toBeVisible();
      await expect(page.getByRole("dialog")).toHaveCount(0);
      // Both empty and filled fields keep a visible label above the input.
      await email.fill("");
      await expect(page.locator(".control-label")).toBeVisible();
      const labelBox = (await page.locator(".control-label").boundingBox())!;
      const inputBox = (await email.boundingBox())!;
      expect(labelBox.y + labelBox.height).toBeLessThanOrEqual(inputBox.y);
      if (width === 375) {
        expect(
          (await submit.boundingBox())!.y +
            (await submit.boundingBox())!.height,
        ).toBeLessThan(844);
      }
      await email.fill(`controls-${width}-${theme}-${Date.now()}@example.test`);
      await password.fill("Not-a-real-account-123!");
      await password.focus();
      await page.keyboard.press("Tab");
      await expect(
        page.getByRole("button", { name: "비밀번호 보기", exact: true }),
      ).toBeFocused();
      await page.keyboard.press("Tab");
      await expect(submit).toBeFocused();
      const before = (await submit.boundingBox())!;
      let release!: () => void;
      const gate = new Promise<void>((resolve) => {
        release = resolve;
      });
      await page.route("**/api/auth/login", async (route) => {
        await gate;
        await route.continue();
      });
      try {
        await page.keyboard.press("Enter");
        await expect(submit).toHaveAttribute("aria-busy", "true");
        await expect(submit).toBeDisabled();
        await expect(submit).toContainText("확인하는 중");
        const pending = (await submit.boundingBox())!;
        expect(Math.abs(pending.width - before.width)).toBeLessThan(1);
        expect(Math.abs(pending.height - before.height)).toBeLessThan(1);
        expect(Math.abs(pending.x - before.x)).toBeLessThan(1);
      } finally {
        release();
      }
      const error = page
        .getByRole("region", { name: "알림" })
        .getByRole("alert");
      await expect(error).toContainText("이메일 또는 비밀번호를 확인");
      await expect(submit).toBeEnabled();
      await expect(submit).toHaveAccessibleName("로그인");
      await expect(email).not.toHaveValue("");
      await page.unroute("**/api/auth/login");
      await page.getByRole("button", { name: "알림 닫기" }).click();
      await expect(error).toHaveCount(0);
      await email.fill("");
      await password.fill("");
      await submit.focus();
      const audit = await new AxeBuilder({ page })
        .withTags(["wcag2a", "wcag2aa", "wcag21aa"])
        .analyze();
      expect(
        audit.violations.map((v) => ({
          id: v.id,
          nodes: v.nodes.map((n) => n.target),
        })),
      ).toEqual([]);
      expect(
        await page.evaluate(
          () => document.documentElement.scrollWidth <= innerWidth,
        ),
      ).toBe(true);
      await page.screenshot({
        path: `evidence/controls-login-${theme}-${width}.png`,
      });
    }
    expect(errors).toEqual([]);
  });
}
