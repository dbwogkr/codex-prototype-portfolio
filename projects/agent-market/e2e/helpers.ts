import { expect, type Page } from "@playwright/test";
export async function dismissPractice(page: Page) {
  await expect(page.getByRole("navigation", { name: "주 메뉴" })).toBeVisible();
  const state = await (await page.request.get("/api/state")).json();
  if (
    !state.transactions.some(
      (t: { status: string }) => t.status === "COMPLETED",
    )
  ) {
    await page.getByRole("button", { name: "건너뛰기", exact: true }).click();
  }
}
