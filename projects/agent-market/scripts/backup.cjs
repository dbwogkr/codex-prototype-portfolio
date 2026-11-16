const fs = require("node:fs");
const path = require("node:path");
const { createHash } = require("node:crypto");
const { DatabaseSync } = require("node:sqlite");
const root = path.resolve(__dirname, "..");
function snapshot(source, destination) {
  if (fs.existsSync(destination))
    throw new Error("Refusing to overwrite an existing backup.");
  const db = new DatabaseSync(source, { readOnly: true });
  try {
    db.exec("PRAGMA busy_timeout=10000");
    db.prepare("VACUUM INTO ?").run(destination);
  } finally {
    db.close();
  }
  const copy = new DatabaseSync(destination, { readOnly: true });
  try {
    if (copy.prepare("PRAGMA integrity_check").get().integrity_check !== "ok")
      throw new Error("Backup integrity check failed.");
  } finally {
    copy.close();
  }
  return createHash("sha256")
    .update(fs.readFileSync(destination))
    .digest("hex");
}
module.exports = { snapshot };
if (require.main === module) {
  const directory = path.join(
    root,
    "backups",
    new Date().toISOString().replaceAll(":", "-") + "-" + process.pid,
  );
  fs.mkdirSync(directory, { recursive: true });
  const files = [];
  for (const relative of ["prisma/market.db", "data/remote.db"]) {
    const source = path.join(root, relative);
    if (!fs.existsSync(source)) continue;
    const name = relative.startsWith("data/") ? "remote.db" : "market.db";
    files.push({
      source: relative,
      file: name,
      sha256: snapshot(source, path.join(directory, name)),
    });
  }
  if (!files.length) throw new Error("No application database found.");
  fs.writeFileSync(
    path.join(directory, "manifest.json"),
    JSON.stringify({ createdAt: new Date().toISOString(), files }, null, 2),
  );
  console.log(
    JSON.stringify({
      backup: directory,
      databases: files.length,
      integrity: "ok",
    }),
  );
}
