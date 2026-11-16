const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");
const testDb = path
  .resolve("test-results", `integration-${Date.now()}.db`)
  .replaceAll("\\", "/");
fs.mkdirSync("test-results", { recursive: true });
fs.closeSync(fs.openSync(testDb, "a"));
const env = {
  ...process.env,
  DATABASE_URL: `file:${testDb}`,
  DEMO_MODE: "true",
  BILLING_MODE: "OFF",
};
function run(args) {
  const r = spawnSync(process.execPath, args, { env, stdio: "inherit" });
  if (r.status !== 0) process.exit(r.status || 1);
}
run(["node_modules/prisma/build/index.js", "migrate", "deploy"]);
run([
  "--import",
  "tsx",
  "--test",
  "tests/strategy.test.ts",
  "tests/market.test.ts",
  "tests/productFilters.test.ts",
  "tests/tutorial.test.ts",
  "tests/billing-domain.test.ts",
  "tests/valuation.test.ts",
]);
run(["--import", "tsx", "--test", "tests/billing.test.ts"]);
run(["--import", "tsx", "--test", "tests/valuation-integration.test.ts"]);
