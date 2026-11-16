import { test, expect } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";
test("account mode: desktop registration and mobile sign-in share persisted inventory", async ({
  browser,
  request,
}) => {
  const baseURL = "http://127.0.0.1:3213";
  expect(
    await (await request.get(`${baseURL}/api/auth/profiles`)).json(),
  ).toEqual({ demo: false, profiles: [] });
  expect(
    (
      await request.post(`${baseURL}/api/auth/demo`, {
        headers: { origin: baseURL },
        data: { id: "demo-buyer-1" },
      })
    ).status(),
  ).toBe(403);
  const desktopContext = await browser.newContext({
    baseURL,
    viewport: { width: 1440, height: 1000 },
  });
  const mobileContext = await browser.newContext({
    baseURL,
    viewport: { width: 390, height: 844 },
    isMobile: true,
    hasTouch: true,
  });
  const desktop = await desktopContext.newPage();
  const mobile = await mobileContext.newPage();
  const email = `cross-device-${Date.now()}@example.test`;
  const password = "E2E-only-account-password";
  await desktop.goto("/");
  await expect(
    desktop.getByRole("button", { name: "로그인", exact: true }),
  ).toBeVisible();
  await expect(desktop.getByRole("dialog")).toHaveCount(0);
  await desktop
    .getByRole("button", { name: "새 계정 만들기", exact: true })
    .click();
  await desktop.getByLabel("이름", { exact: true }).fill("기기연결테스트");
  await desktop.getByLabel("이메일", { exact: true }).fill(email);
  await desktop.getByLabel("비밀번호", { exact: true }).fill(password);
  await desktop
    .getByRole("button", { name: "계정 만들기", exact: true })
    .click();
  await desktop.getByRole("button", { name: "건너뛰기", exact: true }).click();
  await desktop.getByRole("button", { name: "판매 관리", exact: true }).click();
  await desktop.getByRole("button", { name: "상품 등록", exact: true }).click();
  await desktop
    .getByLabel("상품명", { exact: true })
    .fill("기기 간 동기화 확인 상품");
  await desktop
    .getByLabel("상품 설명", { exact: true })
    .fill("PC에서 등록하고 휴대폰 브라우저에서 확인하는 테스트 상품입니다.");
  await desktop
    .getByRole("button", { name: "판매 AI에 상품 등록", exact: true })
    .click();
  await expect(
    desktop.getByText("기기 간 동기화 확인 상품", { exact: true }),
  ).toBeVisible();
  await mobile.goto("/");
  await expect(
    mobile.getByRole("button", { name: "로그인", exact: true }),
  ).toBeVisible();
  await expect(mobile.getByRole("dialog")).toHaveCount(0);
  expect(
    (
      await new AxeBuilder({ page: mobile })
        .withTags(["wcag2a", "wcag2aa", "wcag21aa"])
        .analyze()
    ).violations.map((v) => v.id),
  ).toEqual([]);
  await mobile.getByLabel("이메일", { exact: true }).fill(email);
  await mobile.getByLabel("비밀번호", { exact: true }).fill(password);
  await mobile.getByRole("button", { name: "로그인", exact: true }).click();
  await mobile.getByRole("button", { name: "건너뛰기", exact: true }).click();
  await mobile.getByRole("button", { name: "판매 관리", exact: true }).click();
  await expect(
    mobile.getByText("기기 간 동기화 확인 상품", { exact: true }),
  ).toBeVisible();
  await mobile.reload();
  await expect(
    mobile.getByText("기기 간 동기화 확인 상품", { exact: true }),
  ).toBeVisible();
  expect(
    await mobile.evaluate(
      () => document.documentElement.scrollWidth <= innerWidth,
    ),
  ).toBe(true);
  await mobile.screenshot({
    path: "evidence/account-mobile.png",
    fullPage: true,
  });
  await desktopContext.close();
  await mobileContext.close();
});
