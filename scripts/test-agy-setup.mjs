import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import {
  chmodSync, existsSync, lstatSync, mkdirSync, mkdtempSync,
  readdirSync, readFileSync, rmSync, symlinkSync, writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const repo = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const setupScript = join(repo, "scripts/agy-setup");

function makeSandbox(t) {
  const root = mkdtempSync(join(tmpdir(), "agy-setup-test-"));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const home = join(root, "home");
  const bin = join(root, "bin");
  const stateFile = join(root, "agy-state.json");
  mkdirSync(home, { recursive: true });
  mkdirSync(bin, { recursive: true });

  const mockAgy = join(bin, "agy");
  writeFileSync(mockAgy, `#!/usr/bin/env node
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { basename, join } from "node:path";
const statePath = process.env.MOCK_AGY_STATE;
const state = existsSync(statePath) ? JSON.parse(readFileSync(statePath, "utf8")) : { installed: {}, validated: [] };
const args = process.argv.slice(2);
if (args[0] === "--version") { console.log("agy 0.0.0-test"); process.exit(0); }
if (args[0] === "plugin" && args[1] === "validate") {
  const dir = args.find(a => !a.startsWith("-") && a !== "plugin" && a !== "validate");
  if (!dir || !existsSync(join(dir, "plugin.json"))) process.exit(1);
  state.validated.push(dir);
  writeFileSync(statePath, JSON.stringify(state));
  process.exit(0);
}
if (args[0] === "plugin" && args[1] === "install") {
  const dir = args[2];
  const manifest = JSON.parse(readFileSync(join(dir, "plugin.json"), "utf8"));
  const name = manifest.name || basename(dir);
  state.installed[name] = { name, enabled: true, version: manifest.version || "0.0.0", path: dir };
  writeFileSync(statePath, JSON.stringify(state));
  process.exit(0);
}
if (args[0] === "plugin" && args[1] === "list" && args.includes("--json")) {
  console.log(JSON.stringify(Object.values(state.installed)));
  process.exit(0);
}
console.error("unexpected args:", args);
process.exit(2);
`, "utf8");
  chmodSync(mockAgy, 0o755);

  // Create a local bare repo mimicking ramtinJ95/agy-plugins.
  const remote = join(root, "agy-plugins.git");
  const work = join(root, "agy-plugins-work");
  execFileSync("git", ["init", "--bare", remote], { stdio: "ignore" });
  execFileSync("git", ["clone", remote, work], { stdio: "ignore" });
  mkdirSync(join(work, "plugins/shepherdr"), { recursive: true });
  writeFileSync(
    join(work, "plugins/shepherdr/plugin.json"),
    JSON.stringify({ name: "shepherdr", version: "0.1.2" }, null, 2) + "\n"
  );
  execFileSync("git", ["-C", work, "config", "user.name", "Test"], { stdio: "ignore" });
  execFileSync("git", ["-C", work, "config", "user.email", "test@example.com"], { stdio: "ignore" });
  execFileSync("git", ["-C", work, "add", "."], { stdio: "ignore" });
  execFileSync("git", ["-C", work, "commit", "-m", "init"], { stdio: "ignore" });
  execFileSync("git", ["-C", work, "push", "origin", "HEAD"], { stdio: "ignore" });

  const env = {
    ...process.env,
    HOME: home,
    PATH: `${bin}:${process.env.PATH ?? ""}`,
    MOCK_AGY_STATE: stateFile,
    AGY_PLUGINS_REPO: remote,
  };
  return { root, home, stateFile, remote, work, env };
}

test("clean install stows assets, seeds settings, clones and installs plugins, and is idempotent", t => {
  const { home, stateFile, work, env } = makeSandbox(t);

  execFileSync(process.execPath, [setupScript], { env, stdio: "pipe" });

  assert.equal(lstatSync(join(home, ".gemini")).isSymbolicLink(), false);
  assert.equal(lstatSync(join(home, ".gemini/antigravity-cli")).isSymbolicLink(), false);
  assert.equal(lstatSync(join(home, ".gemini/antigravity-cli/statusline.sh")).isSymbolicLink(), true);
  assert.equal(lstatSync(join(home, ".agents/AGENTS.md")).isSymbolicLink(), true);

  const settingsPath = join(home, ".gemini/antigravity-cli/settings.json");
  assert.equal(lstatSync(settingsPath).isSymbolicLink(), false);
  const settings = JSON.parse(readFileSync(settingsPath, "utf8"));
  assert.equal(settings.statusLine.command, "~/.gemini/antigravity-cli/statusline.sh");
  assert.equal(settings.statusLine.enabled, true);

  const state = JSON.parse(readFileSync(stateFile, "utf8"));
  assert.equal(state.installed.shepherdr.version, "0.1.2");
  assert.equal(state.validated.length, 1);

  // Push an update to the mock remote and rerun: should fast-forward and upgrade cleanly.
  writeFileSync(
    join(work, "plugins/shepherdr/plugin.json"),
    JSON.stringify({ name: "shepherdr", version: "0.1.3" }, null, 2) + "\n"
  );
  execFileSync("git", ["-C", work, "commit", "-am", "bump"], { stdio: "ignore" });
  execFileSync("git", ["-C", work, "push", "origin", "HEAD"], { stdio: "ignore" });

  execFileSync(process.execPath, [setupScript], { env, stdio: "pipe" });
  const updated = JSON.parse(readFileSync(stateFile, "utf8"));
  assert.equal(updated.installed.shepherdr.version, "0.1.3");
  assert.equal(existsSync(join(home, ".gemini/antigravity-cli/backups")), false);
});

test("merges portable statusLine while preserving local settings and backing up", t => {
  const { home, env } = makeSandbox(t);
  const agyDir = join(home, ".gemini/antigravity-cli");
  mkdirSync(agyDir, { recursive: true });
  writeFileSync(
    join(agyDir, "settings.json"),
    JSON.stringify({ trustedWorkspaces: ["/tmp/work"], allowNonWorkspaceAccess: true }, null, 2) + "\n"
  );

  execFileSync(process.execPath, [setupScript, "--config-only"], { env, stdio: "pipe" });

  const merged = JSON.parse(readFileSync(join(agyDir, "settings.json"), "utf8"));
  assert.deepEqual(merged.trustedWorkspaces, ["/tmp/work"]);
  assert.equal(merged.allowNonWorkspaceAccess, true);
  assert.equal(merged.statusLine.enabled, true);
  assert.equal(existsSync(join(home, "personal/agy-plugins")), false);

  const backups = readdirSync(join(agyDir, "backups"));
  assert.equal(backups.length, 1);
  const saved = JSON.parse(readFileSync(join(agyDir, "backups", backups[0], "settings.json"), "utf8"));
  assert.equal(saved.statusLine, undefined);
});

test("refuses foreign directory and settings symlinks", t => {
  const { root, home, env } = makeSandbox(t);
  const foreign = join(root, "foreign");
  mkdirSync(foreign, { recursive: true });
  symlinkSync(foreign, join(home, ".gemini"));

  const res = spawnSync(process.execPath, [setupScript, "--config-only"], { env, encoding: "utf8" });
  assert.notEqual(res.status, 0);
  assert.match(res.stderr, /Foreign directory link/);
});
