// Sensitivity check against the isolated E2E server; restores the built asset byte-for-byte.
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const { spawnSync } = require("node:child_process");
process.chdir(path.resolve(__dirname, ".."));
const state = JSON.parse(fs.readFileSync("logs/public-access.json", "utf8"));
if (state.status === "ready" || state.status === "starting")
  throw new Error("Stop public access before checking a built-asset mutation.");
const dir = ".next/static/chunks/app";
const needle = "await navigator.clipboard.writeText(e)";
const candidates = fs
  .readdirSync(dir)
  .filter((name) => name.endsWith(".js"))
  .map((name) => path.join(dir, name))
  .filter((file) => fs.readFileSync(file, "utf8").includes(needle));
if (candidates.length !== 1)
  throw new Error(
    "Expected exactly one clipboard asset; inspect the current build before proceeding.",
  );
const file = candidates[0],
  original = fs.readFileSync(file);
const hash = (buffer) =>
  crypto.createHash("sha256").update(buffer).digest("hex");
const before = hash(original);
let result;
try {
  // Deliberately swallow a rejected write: the UI would falsely announce success.
  fs.writeFileSync(
    file,
    original.toString("utf8").replace(needle, `${needle}.catch(()=>{})`),
  );
  result = spawnSync(
    process.execPath,
    [
      "node_modules/@playwright/test/cli.js",
      "test",
      "e2e/lucian-more.spec.ts",
      "--grep",
      "375px",
    ],
    { encoding: "utf8", env: process.env, windowsHide: true, timeout: 240000 },
  );
} finally {
  fs.writeFileSync(file, original);
  if (hash(fs.readFileSync(file)) !== before)
    throw new Error("Restoration hash mismatch.");
}
const output = `${result.stdout || ""}\n${result.stderr || ""}`;
fs.writeFileSync("evidence/lucian-copy-mutation.txt", output);
const report = JSON.parse(
  fs.readFileSync("test-results/e2e-report.json", "utf8"),
);
fs.copyFileSync(
  "test-results/e2e-report.json",
  "evidence/lucian-copy-mutation-report.json",
);
const failures = [];
function visit(suite) {
  for (const spec of suite.specs || [])
    for (const test of spec.tests || [])
      for (const run of test.results || [])
        if (run.error) failures.push(run.error.message);
  for (const child of suite.suites || []) visit(child);
}
report.suites.forEach(visit);
const detected =
  result.status === 1 &&
  report.stats.unexpected === 1 &&
  failures.some((message) => message.includes("복사 권한을 확인"));
const summary = {
  mutation: "Swallow clipboard rejection and falsely show success",
  detected,
  exitCode: result.status,
  restored: true,
  sha256: before,
  report: "evidence/lucian-copy-mutation-report.json",
};
fs.writeFileSync(
  "evidence/lucian-copy-mutation.json",
  JSON.stringify(summary, null, 2),
);
console.log(JSON.stringify(summary));
if (!detected) process.exitCode = 1;
