import { dismissPractice } from "./helpers";
import { test, expect } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";

test("saved listing survives a failed refresh without encouraging a duplicate", async ({
  page,
}) => {
  await page.goto("/");
  await page.getByRole("button", { name: /박지우 · 판매자/ }).click();
  await dismissPractice(page);
  await page.getByRole("button", { name: "판매 관리", exact: true }).click();
  await page.getByRole("button", { name: "상품 등록", exact: true }).click();
  const title = `연결복구검증-${Date.now()}`;
  await page.getByLabel("상품명", { exact: true }).fill(title);
  await page
    .getByLabel("상품 설명", { exact: true })
    .fill("저장 후 새로고침 실패를 재현하는 테스트입니다.");
  await page.getByLabel("상품 이미지", { exact: true }).setInputFiles({
    name: "pixel.png",
    mimeType: "image/png",
    buffer: Buffer.from(
      "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jJ9sAAAAASUVORK5CYII=",
      "base64",
    ),
  });
  let saved = false;
  await page.route("**/api/listings", async (route) => {
    const result = await route.fetch();
    saved = true;
    await route.fulfill({ response: result });
  });
  await page.route("**/api/state", (route) =>
    saved ? route.abort() : route.continue(),
  );
  await page
    .getByRole("button", { name: "판매 AI에 상품 등록", exact: true })
    .click();
  await expect(page.getByText(/저장은 완료됐지만/)).toBeVisible();
  await expect(
    page.getByRole("heading", { name: "새 상품 등록", exact: true }),
  ).toHaveCount(0);
  await expect(
    page.getByText("최신 정보를 확인할 수 없습니다.", { exact: true }),
  ).toBeVisible();
  const state = await (await page.request.get("/api/state")).json();
  const items = state.ownListings.filter(
    (l: { title: string }) => l.title === title,
  );
  expect(items).toHaveLength(1);
  expect(JSON.stringify(state)).not.toContain("data:image");
  const image = await page.request.get(items[0].image);
  expect(image.status()).toBe(200);
  expect(image.headers()["content-type"]).toBe("image/png");
  await page.unroute("**/api/state");
  await page
    .getByRole("button", { name: "연결 다시 확인", exact: true })
    .click();
  await expect(
    page.getByText("최신 정보를 확인할 수 없습니다.", { exact: true }),
  ).toHaveCount(0);
  await expect(page.getByText(title, { exact: true })).toBeVisible();
  await page
    .getByRole("button", { name: `${title} 수정`, exact: true })
    .click();
  await page
    .getByLabel("상품 설명", { exact: true })
    .fill("이미지를 바꾸지 않고 설명만 수정합니다.");
  await page.getByRole("button", { name: "변경 저장", exact: true }).click();
  await expect(
    page.getByRole("heading", { name: "상품 수정", exact: true }),
  ).toHaveCount(0);
  const edited = await (await page.request.get("/api/state")).json();
  const editedItem = edited.ownListings.find(
    (l: { id: string }) => l.id === items[0].id,
  );
  expect(editedItem.image).toMatch(/^\/api\/images\//);
  expect((await page.request.get(editedItem.image)).status()).toBe(200);
  await page.screenshot({
    path: "evidence/release-recovered.png",
    fullPage: true,
  });
});

test("auth attempts are account-scoped and errors carry retry, request and cache headers", async ({
  request,
}) => {
  const base = "http://127.0.0.1:3213";
  const headers = { origin: base };
  const email = `throttled-${Date.now()}@example.test`;
  for (let i = 0; i < 10; i++) {
    const res = await request.post(`${base}/api/auth/login`, {
      headers,
      data: { email, password: "incorrect-password" },
    });
    expect(res.status()).toBe(401);
  }
  const blocked = await request.post(`${base}/api/auth/login`, {
    headers,
    data: { email, password: "incorrect-password" },
  });
  expect(blocked.status()).toBe(429);
  expect(Number(blocked.headers()["retry-after"])).toBeGreaterThan(0);
  expect(blocked.headers()["cache-control"]).toBe("no-store");
  expect(blocked.headers()["x-request-id"]).toBeTruthy();
  expect(
    (
      await request.post(`${base}/api/auth/login`, {
        headers,
        data: {
          email: `unblocked-${Date.now()}@example.test`,
          password: "incorrect-password",
        },
      })
    ).status(),
  ).toBe(401);
  expect(
    (
      await request.post(`${base}/api/auth/logout`, { headers, data: {} })
    ).status(),
  ).toBe(200);
});

test("mobile password change revokes another device and accepts only the new password", async ({
  browser,
}) => {
  const base = "http://127.0.0.1:3213";
  const a = await browser.newContext({
    baseURL: base,
    viewport: { width: 390, height: 844 },
    isMobile: true,
    hasTouch: true,
  });
  const b = await browser.newContext({ baseURL: base });
  const headers = { origin: base };
  const email = `password-${Date.now()}@example.test`,
    password = "original-password-test";
  expect(
    (
      await a.request.post("/api/auth/register", {
        headers,
        data: { email, password, name: "계정보안검증" },
      })
    ).status(),
  ).toBe(200);
  expect(
    (
      await b.request.post("/api/auth/login", {
        headers,
        data: { email, password },
      })
    ).status(),
  ).toBe(200);
  const page = await a.newPage();
  await page.goto("/#settings");
  await dismissPractice(page);
  await page.getByLabel("현재 비밀번호", { exact: true }).fill(password);
  await page
    .getByLabel("새 비밀번호", { exact: true })
    .fill("replacement-password-test");
  await page
    .getByLabel("새 비밀번호 확인", { exact: true })
    .fill("replacement-password-test");
  expect(
    (
      await new AxeBuilder({ page })
        .withTags(["wcag2a", "wcag2aa", "wcag21aa"])
        .analyze()
    ).violations.map((v) => v.id),
  ).toEqual([]);
  expect(
    await page.evaluate(
      () => document.documentElement.scrollWidth <= innerWidth,
    ),
  ).toBe(true);
  await page.screenshot({
    path: "evidence/release-password-mobile.png",
    fullPage: true,
  });
  await page
    .getByRole("button", {
      name: "비밀번호 변경 및 모든 기기 로그아웃",
      exact: true,
    })
    .click();
  await expect(
    page.getByRole("button", { name: "로그인", exact: true }),
  ).toBeVisible();
  expect((await b.request.get("/api/state")).status()).toBe(401);
  expect(
    (
      await b.request.post("/api/auth/login", {
        headers,
        data: { email, password },
      })
    ).status(),
  ).toBe(401);
  expect(
    (
      await b.request.post("/api/auth/login", {
        headers,
        data: { email, password: "replacement-password-test" },
      })
    ).status(),
  ).toBe(200);
  await a.close();
  await b.close();
});
