/*
 * The ABAP Unit tests of src/ in the transpiled backend of abap2UI5 at the
 * commit .github/upstream.json pins (scripts/upstream.mjs) - no SAP system.
 * The tables of src/ are created in the database of the transpiler.
 *
 *   node scripts/unit.mjs
 *
 * The runner is abap2ui5-unit of @abap2ui5/mcp-server; --home hands it the
 * built framework instead of a release.
 */
import { spawnSync } from "node:child_process";
import { builtFramework, ROOT } from "./upstream.mjs";

const framework = builtFramework();
const result = spawnSync(
  "npx",
  ["--yes", "-p", "@abap2ui5/mcp-server", "abap2ui5-unit", "src", "--home", framework],
  { cwd: ROOT, stdio: "inherit" },
);
process.exit(result.status ?? 1);
