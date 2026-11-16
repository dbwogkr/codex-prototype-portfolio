import { defineConfig } from "@playwright/test";
export default defineConfig({
  testDir: "./e2e",
  testIgnore: "billing.spec.ts",
  fullyParallel: false,
  workers: 1,
  retries: 0,
  timeout: 60000,
  reporter: [
    ["list"],
    ["json", { outputFile: "test-results/e2e-report.json" }],
  ],
  outputDir: "test-results/playwright",
  use: {
    baseURL: "http://127.0.0.1:3211",
    channel: "msedge",
    headless: true,
    viewport: { width: 1440, height: 1000 },
    trace: "retain-on-failure",
    screenshot: "only-on-failure",
  },
  webServer: [
    {
      command: "node scripts/e2e-server.cjs",
      url: "http://127.0.0.1:3211/api/health",
      reuseExistingServer: false,
      timeout: 120000,
    },
    {
      command: "node scripts/e2e-server.cjs --account",
      url: "http://127.0.0.1:3213/api/health",
      reuseExistingServer: false,
      timeout: 120000,
    },
  ],
});
