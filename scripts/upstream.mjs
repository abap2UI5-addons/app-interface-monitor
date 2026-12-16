/*
 * abap2UI5 at the commit .github/upstream.json pins: a checkout of its own,
 * built the way its CI builds it (downport, transpile) - what the unit tests
 * run in (scripts/unit.mjs).
 *
 * It lands under .deps/ (ignored by git), a folder per commit, and is made
 * once. abaplint.jsonc follows the framework's main itself; bump the commit
 * here when a change on main is wanted, and nothing else moves by itself.
 */
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

export const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
export const DEPS = path.join(ROOT, ".deps");
export const PINS = JSON.parse(fs.readFileSync(path.join(ROOT, ".github", "upstream.json"), "utf8"));

const run = (cmd, args, cwd, env = {}) =>
  execFileSync(cmd, args, { cwd, stdio: "inherit", env: { ...process.env, ...env } });

/** A checkout of a pinned repository: .deps/<name>-<commit>, made once. */
export function checkout(name) {
  const { url, commit } = PINS[name];
  const dir = path.join(DEPS, `${name}-${commit}`);
  if (fs.existsSync(path.join(dir, ".git"))) return dir;
  fs.mkdirSync(dir, { recursive: true });
  run("git", ["init", "-q"], dir);
  run("git", ["fetch", "-q", "--depth", "1", url, commit], dir);
  run("git", ["checkout", "-q", "--detach", "FETCH_HEAD"], dir);
  return dir;
}

/** abap2UI5 at its pin, downported and transpiled: what `--home` of the unit
 *  runner takes. */
export function builtFramework() {
  const dir = checkout("abap2UI5");
  if (fs.existsSync(path.join(dir, "node", "output", "init.mjs"))) return dir;
  const env = { PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD: "1" };
  run("npm", ["ci", "--no-audit", "--no-fund"], dir, env);
  run("npm", ["run", "downport"], dir, env);
  run("npm", ["run", "auto_transpile"], dir, env);
  return dir;
}
