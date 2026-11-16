const fs = require("node:fs");
const path = require("node:path");
const { createHash } = require("node:crypto");
const { DatabaseSync } = require("node:sqlite");
const root = path.resolve(__dirname, "..");
// Restores to a NEW file only. Never overwrites or swaps a running database.
const [backupDirectory, filename, targetName] = process.argv.slice(2);
if (
  !backupDirectory ||
  !["remote.db", "market.db"].includes(filename) ||
  !/^[a-zA-Z0-9_-]+\.db$/.test(targetName || "")
)
  throw new Error(
    "Usage: node scripts/restore-copy.cjs <backup-directory> <remote.db|market.db> <new-filename.db>",
  );
const sourceDirectory = fs.realpathSync(backupDirectory);
const allowed = fs.realpathSync(path.join(root, "backups")) + path.sep;
if (!sourceDirectory.toLowerCase().startsWith(allowed.toLowerCase()))
  throw new Error("Backup must be inside this app's backups directory.");
const source = fs.realpathSync(path.join(sourceDirectory, filename));
if (path.dirname(source) !== sourceDirectory)
  throw new Error("Backup file leaves its directory.");
const manifest = JSON.parse(
  fs.readFileSync(path.join(sourceDirectory, "manifest.json"), "utf8"),
);
const entry = manifest.files.find((file) => file.file === filename);
const digest = createHash("sha256")
  .update(fs.readFileSync(source))
  .digest("hex");
if (!entry || entry.sha256 !== digest)
  throw new Error("Backup checksum mismatch.");
const destination = path.join(root, "data", targetName);
fs.mkdirSync(path.dirname(destination), { recursive: true });
fs.copyFileSync(source, destination, fs.constants.COPYFILE_EXCL);
const copy = new DatabaseSync(destination, { readOnly: true });
try {
  if (copy.prepare("PRAGMA integrity_check").get().integrity_check !== "ok")
    throw new Error("Restored copy failed integrity verification.");
} finally {
  copy.close();
}
console.log(
  JSON.stringify({
    restored: destination,
    integrity: "ok",
    activeDatabaseChanged: false,
  }),
);
