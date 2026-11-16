// Sensitivity check: invert the reduced-motion guard in an isolated built copy.
// The asset is restored byte-for-byte before this script returns.
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const { spawnSync } = require("node:child_process");
process.chdir(path.resolve(__dirname, ".."));
const state = JSON.parse(fs.readFileSync("logs/public-access.json", "utf8"));
if (["ready", "starting"].includes(state.status))
  throw Error("Stop public access first.");
const needle = 'if(s.matches||!a.matches||"touch"===r.pointerType)return t();';
const directory = ".next/static/chunks/app";
const files = fs
  .readdirSync(directory)
  .filter((n) => n.endsWith(".js"))
  .map((n) => path.join(directory, n))
  .filter((p) => fs.readFileSync(p, "utf8").includes(needle));
if (files.length !== 1)
  throw Error("Inspect the current motion guard before running this check.");
const file = files[0],
  original = fs.readFileSync(file);
const digest = (b) => crypto.createHash("sha256").update(b).digest("hex");
const before = digest(original);
let result;
try {
  fs.writeFileSync(
    file,
    original
      .toString("utf8")
      .replace(needle, needle.replace("s.matches||", "!s.matches||")),
  );
  result = spawnSync(
    process.execPath,
    [
      "node_modules/@playwright/test/cli.js",
      "test",
      "e2e/browser-comments.spec.ts",
      "--grep",
      "browser comments 1440",
    ],
    { encoding: "utf8", env: process.env, windowsHide: true, timeout: 240000 },
  );
} finally {
  fs.writeFileSync(file, original);
  if (digest(fs.readFileSync(file)) !== before)
    throw Error("Restoration hash mismatch.");
}
const report = JSON.parse(
  fs.readFileSync("test-results/e2e-report.json", "utf8"),
);
fs.copyFileSync(
  "test-results/e2e-report.json",
  "evidence/comments-motion-mutation-report.json",
);
const failures = [];
function visit(suite) {
  for (const spec of suite.specs || [])
    for (const test of spec.tests || [])
      for (const run of test.results || [])
        for (const error of run.errors || []) failures.push(error.message);
  for (const child of suite.suites || []) visit(child);
}
visit(report);
const detected =
  result.status === 1 &&
  report.stats.unexpected === 1 &&
  failures.some((m) => m.includes("is-live"));
const summary = {
  mutation: "Invert reduced-motion guard, disabling normal pointer hover",
  detected,
  restored: true,
  sha256: before,
  exitCode: result.status,
};
fs.writeFileSync(
  "evidence/comments-motion-mutation.json",
  JSON.stringify(summary, null, 2),
);
fs.writeFileSync(
  "evidence/comments-motion-mutation.txt",
  `${result.stdout || ""}\n${result.stderr || ""}`,
);
console.log(JSON.stringify(summary));
if (!detected) process.exitCode = 1;
