import { dismissPractice } from "./helpers";
import { test, expect } from "@playwright/test";

test("real save notifications stack, pause on hover and dismiss by keyboard or swipe", async ({
  page,
}) => {
  await page.setViewportSize({ width: 375, height: 900 });
  await page.goto("/");
  await page.getByRole("button", { name: /이서연 · 구매자/ }).click();
  await dismissPractice(page);
  await expect(page.locator(".app-shell")).toBeVisible();
  await page
    .getByRole("navigation", { name: "주 메뉴" })
    .getByRole("button", { name: "설정", exact: true })
    .click();
  const save = page.getByRole("button", {
    name: "구매 AI 설정 저장",
    exact: true,
  });
  await save.click();
  const notices = page.locator(".u070-t");
  await expect(notices).toHaveCount(1);
  await notices.first().hover();
  // Deliberately exceed the documented 4.5-second lifetime to verify pause.
  await page.waitForTimeout(5000);
  await expect(notices.first()).toBeVisible();
  await save.click();
  await expect(notices).toHaveCount(2);
  await notices.first().hover();
  await expect(notices.last()).not.toHaveAttribute("inert", "");
  const close = notices.first().getByRole("button", { name: "알림 닫기" });
  await close.focus();
  await page.keyboard.press("Enter");
  await expect(notices).toHaveCount(1);
  const box = await notices.first().boundingBox();
  expect(box).not.toBeNull();
  const x = box!.x + box!.width / 2,
    y = box!.y + box!.height / 2;
  await page.mouse.move(x, y);
  await page.mouse.down();
  await page.mouse.move(x - 140, y, { steps: 12 });
  await page.mouse.up();
  await expect(notices).toHaveCount(0);
  await save.click();
  await expect(notices).toHaveCount(1);
  await page.mouse.move(0, 0);
  await expect(notices).toHaveCount(0, { timeout: 7000 });
});
