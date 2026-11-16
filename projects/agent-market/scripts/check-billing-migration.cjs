const fs = require("node:fs");
const path = require("node:path");
const assert = require("node:assert/strict");
const { createHash } = require("node:crypto");
const { spawnSync } = require("node:child_process");
const { DatabaseSync } = require("node:sqlite");
const { snapshot } = require("./backup.cjs");
const root = path.resolve(__dirname, "..");
const directory = path.join(
  root,
  "backups",
  `billing-migration-check-${Date.now()}`,
);
fs.mkdirSync(directory, { recursive: true });
const destination = path.join(directory, "remote-copy.db");
snapshot(path.join(root, "data", "remote.db"), destination);
const tables = [
  "User",
  "Agent",
  "Listing",
  "BuyerRequest",
  "NegotiationSession",
  "Approval",
  "Transaction",
];
function inspect(columns) {
  const db = new DatabaseSync(destination, { readOnly: true });
  try {
    assert.equal(
      db.prepare("PRAGMA integrity_check").get().integrity_check,
      "ok",
    );
    assert.deepEqual(db.prepare("PRAGMA foreign_key_check").all(), []);
    const result = {};
    const selected = columns || {};
    for (const table of tables) {
      selected[table] ||= db
        .prepare(`PRAGMA table_info("${table}")`)
        .all()
        .map((c) => c.name);
      assert.ok(selected[table].length, `Missing table: ${table}`);
      const rows = db
        .prepare(
          `SELECT ${selected[table].map((c) => `"${c}"`).join(",")} FROM "${table}" ORDER BY id`,
        )
        .all();
      result[table] = {
        count: rows.length,
        hash: createHash("sha256").update(JSON.stringify(rows)).digest("hex"),
      };
    }
    return { result, columns: selected };
  } finally {
    db.close();
  }
}
const before = inspect();
const run = spawnSync(
  process.execPath,
  ["node_modules/prisma/build/index.js", "migrate", "deploy"],
  {
    cwd: root,
    env: {
      ...process.env,
      DATABASE_URL: `file:${destination.replaceAll("\\", "/")}`,
    },
    stdio: "pipe",
    encoding: "utf8",
    windowsHide: true,
  },
);
assert.equal(run.status, 0, run.stderr || run.stdout);
const after = inspect(before.columns);
assert.deepEqual(
  after.result,
  before.result,
  "Existing records changed during migration",
);
const db = new DatabaseSync(destination, { readOnly: true });
try {
  assert.equal(
    db
      .prepare('SELECT COUNT(*) AS n FROM "Transaction" WHERE feeAmount != 0')
      .get().n,
    0,
  );
  assert.equal(
    db.prepare('SELECT COUNT(*) AS n FROM "BillingOrder"').get().n,
    0,
  );
} finally {
  db.close();
}
const evidence = {
  checkedAt: new Date().toISOString(),
  copy: destination,
  integrity: "ok",
  existingDataUnchanged: true,
  records: before.result,
};
const evidenceDir = path.join(root, "evidence", "billing-20261027");
fs.mkdirSync(evidenceDir, { recursive: true });
fs.writeFileSync(
  path.join(evidenceDir, "migration.json"),
  JSON.stringify(evidence, null, 2),
);
console.log(
  JSON.stringify({
    integrity: "ok",
    existingDataUnchanged: true,
    counts: Object.fromEntries(
      Object.entries(before.result).map(([k, v]) => [k, v.count]),
    ),
  }),
);
