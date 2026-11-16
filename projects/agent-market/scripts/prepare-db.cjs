const fs = require("node:fs");
const path = require("node:path");
if (!fs.existsSync(".env")) fs.copyFileSync(".env.example", ".env");
const env =
  process.env.DATABASE_URL ||
  fs.readFileSync(".env", "utf8").match(/DATABASE_URL="?([^"\r\n]+)/)?.[1] ||
  "file:./market.db";
if (env.startsWith("file:")) {
  const p = path.resolve("prisma", env.slice(5));
  fs.mkdirSync(path.dirname(p), { recursive: true });
  fs.closeSync(fs.openSync(p, "a"));
}
