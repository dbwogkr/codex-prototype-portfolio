const { spawnSync, spawn } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");
const accountMode = process.argv.includes("--account");
const billingTest = process.argv.includes("--billing");
const port = billingTest ? "3215" : accountMode ? "3213" : "3211";
const filename = path
  .resolve("test-results", `browser-${port}-${Date.now()}.db`)
  .replaceAll("\\", "/");
fs.mkdirSync("test-results", { recursive: true });
fs.mkdirSync("evidence", { recursive: true });
fs.closeSync(fs.openSync(filename, "a"));
const env = {
  ...process.env,
  DATABASE_URL: `file:${filename}`,
  APP_ORIGIN: `http://127.0.0.1:${port}`,
  DEMO_MODE: accountMode ? "false" : "true",
  BILLING_MODE: billingTest ? "SIMULATION" : "OFF",
  NEXT_TELEMETRY_DISABLED: "1",
};
for (const args of [
  ["node_modules/prisma/build/index.js", "migrate", "deploy"],
  ...(!accountMode ? [["--import", "tsx", "prisma/seed.ts"]] : []),
]) {
  const r = spawnSync(process.execPath, args, {
    env,
    stdio: "inherit",
    windowsHide: true,
  });
  if (r.status !== 0) process.exit(r.status || 1);
}
const child = spawn(
  process.execPath,
  [
    "node_modules/next/dist/bin/next",
    "start",
    "--hostname",
    "127.0.0.1",
    "--port",
    port,
  ],
  { env, stdio: "inherit", windowsHide: true },
);
for (const signal of ["SIGINT", "SIGTERM"])
  process.on(signal, () => child.kill());
child.on("exit", (code) => process.exit(code || 0));
