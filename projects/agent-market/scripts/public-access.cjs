// Keeps the public instance separate from the local demonstration database.
const { spawn, spawnSync } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const net = require("node:net");
const http = require("node:http");
const root = path.resolve(__dirname, "..");
process.chdir(root);
if (fs.existsSync(path.join(root, ".env"))) process.loadEnvFile(path.join(root, ".env"));
const logs = path.join(root, "logs");
fs.mkdirSync(logs, { recursive: true });
fs.mkdirSync(path.join(root, "data"), { recursive: true });
const stateFile = path.join(logs, "public-access.json");
const binary = path.join(root, ".runtime", "cloudflared.exe");
const expectedHash =
  "86aee4017b26625cee8484c113558f48effa4cd47f7aa05fcf425604e5d2b23c";
if (
  !fs.existsSync(binary) ||
  crypto.createHash("sha256").update(fs.readFileSync(binary)).digest("hex") !==
    expectedHash
) {
  throw new Error(
    "Verified cloudflared 2026.10.0 is required in .runtime/cloudflared.exe",
  );
}
if (!fs.existsSync(path.join(root, ".next", "BUILD_ID")))
  throw new Error("Build the app before starting public access.");
const record = { status: "starting", url: null, port: 3212, processes: [] };
const children = [];
let shuttingDown = false;
function save() {
  fs.writeFileSync(stateFile, JSON.stringify(record, null, 2));
}
function remember(pid, kind, executable, command) {
  record.processes.push({
    pid,
    kind,
    executable,
    command,
    startedAt: new Date().toISOString(),
  });
  save();
}
remember(process.pid, "supervisor", process.execPath, __filename);
function stop(code = 0) {
  if (shuttingDown) return;
  shuttingDown = true;
  for (const child of children) child.kill();
  record.status = code === 0 ? "stopped" : "failed";
  save();
  process.exitCode = code;
}
for (const signal of ["SIGINT", "SIGTERM"]) process.on(signal, () => stop());
process.on("uncaughtException", (error) => {
  console.error(error.message);
  stop(1);
});
process.on("unhandledRejection", (error) => {
  console.error(error.message);
  stop(1);
});
const probe = net.createServer();
probe.once("error", () => {
  throw new Error("Port 3212 is occupied. No existing service was stopped.");
});
probe.listen(3212, "127.0.0.1", () => probe.close(launch));

function launch() {
  const database = path.join(root, "data", "remote.db").replaceAll("\\", "/");
  fs.closeSync(fs.openSync(database, "a"));
  const env = {
    ...process.env,
    DATABASE_URL: `file:${database}`,
    DEMO_MODE: "false",
    BILLING_MODE: process.env.BILLING_MODE === "TOSS_TEST" ? "TOSS_TEST" : "OFF",
    TRUST_CLOUDFLARE_PROXY: "true",
    NEXT_TELEMETRY_DISABLED: "1",
  };
  const migrated = spawnSync(
    process.execPath,
    ["node_modules/prisma/build/index.js", "migrate", "deploy"],
    { env, cwd: root, stdio: "inherit", windowsHide: true },
  );
  if (migrated.status !== 0) return stop(1);
  const tunnel = spawn(
    binary,
    [
      "tunnel",
      "--no-autoupdate",
      "--protocol",
      "http2",
      "--url",
      "http://127.0.0.1:3212",
    ],
    { cwd: root, windowsHide: true, stdio: ["ignore", "pipe", "pipe"] },
  );
  children.push(tunnel);
  remember(tunnel.pid, "tunnel", binary, "http://127.0.0.1:3212");
  let output = "",
    started = false;
  const timeout = setTimeout(() => {
    console.error("Public URL was not assigned in time.");
    stop(1);
  }, 90000);
  function read(chunk) {
    const text = chunk.toString();
    fs.appendFileSync(path.join(logs, "public-tunnel.log"), text);
    if (text.includes("Unauthorized: Tunnel not found")) {
      clearTimeout(timeout);
      console.error("The temporary public URL expired. Run Start-PublicAccess.ps1 again to create a new URL. Data is preserved.");
      stop(1);
      return;
    }
    output = (output + text).slice(-16000);
    const match = output.match(/https:\/\/[a-z0-9-]+\.trycloudflare\.com\b/);
    if (!started && match) {
      started = true;
      clearTimeout(timeout);
      record.url = match[0];
      save();
      startServer({ ...env, APP_ORIGIN: record.url });
    }
  }
  tunnel.stdout.on("data", read);
  tunnel.stderr.on("data", read);
  tunnel.on("error", (error) => {
    console.error(error.message);
    stop(1);
  });
  tunnel.on("exit", () => {
    clearTimeout(timeout);
    if (!shuttingDown) stop(1);
  });
}
async function startServer(env) {
  const next = path.join(root, "node_modules", "next", "dist", "bin", "next");
  const serverLog = fs.openSync(path.join(logs, "public-server.log"), "a");
  const server = spawn(
    process.execPath,
    [next, "start", "--hostname", "127.0.0.1", "--port", "3212"],
    {
      cwd: root,
      env,
      windowsHide: true,
      stdio: ["ignore", serverLog, serverLog],
    },
  );
  fs.closeSync(serverLog);
  children.push(server);
  remember(server.pid, "server", process.execPath, next);
  server.on("error", (error) => {
    console.error(error.message);
    stop(1);
  });
  server.on("exit", () => {
    if (!shuttingDown) stop(1);
  });
  for (let i = 0; i < 45 && !shuttingDown; i++) {
    await new Promise((resolve) => setTimeout(resolve, 1000));
    try {
      const data = await new Promise((resolve, reject) => {
        const request = http.get("http://127.0.0.1:3212/api/health", {
          headers: { Host: new URL(record.url).host },
          timeout: 2000,
        }, response => {
          let body = "";
          response.on("data", chunk => { body += chunk; });
          response.on("end", () => { try { resolve(JSON.parse(body)); } catch (error) { reject(error); } });
        });
        request.on("timeout", () => request.destroy(new Error("Health check timeout")));
        request.on("error", reject);
      });
      if (
        data.ok &&
        data.service === "agent-market" &&
        data.mode === "account"
      ) {
        record.status = "ready";
        save();
        console.log(`Agent Market public access: ${record.url}`);
        return;
      }
    } catch {
      /* Wait for the production server. */
    }
  }
  console.error("Public server failed to become ready.");
  stop(1);
}
