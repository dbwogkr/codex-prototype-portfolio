import { defineConfig } from "@playwright/test";
export default defineConfig({
  testDir: "./e2e",
  testMatch: "billing.spec.ts",
  workers: 1,
  timeout: 90000,
  reporter: [
    ["list"],
    ["json", { outputFile: "evidence/billing-20261027/e2e.json" }],
  ],
  outputDir: "test-results/billing",
  use: {
    baseURL: "http://127.0.0.1:3215",
    channel: "msedge",
    headless: true,
    screenshot: "only-on-failure",
    trace: "retain-on-failure",
  },
  webServer: [
    {
      command: "node scripts/e2e-server.cjs --billing",
      url: "http://127.0.0.1:3215/api/health",
      timeout: 120000,
    },
    {
      command: "node scripts/e2e-server.cjs --account",
      url: "http://127.0.0.1:3213/api/health",
      timeout: 120000,
    },
  ],
});
