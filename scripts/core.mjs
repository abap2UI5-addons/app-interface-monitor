#!/usr/bin/env node
/*
 * core - src/00 (the core) and src/01 (the adapters) name no object of
 * abap2UI5, so that they can be taken out into a repository of their own
 * and run on a system without the user interface (README, "In the
 * repository"; TODO, rule 5).
 *
 * Every word z2ui5_... in the code of their .abap files - comments and
 * literals left out - has to be one of this addon: z2ui5_cl_ifm*,
 * z2ui5_cx_ifm*, z2ui5_if_ifm*, z2ui5_t_ifm*. Anything else of the
 * namespace is abap2UI5's and fails the check.
 *
 *   node scripts/core.mjs      (npm run check:core)
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const PACKAGES = ['src/00', 'src/01'];
const OWN = /^z2ui5_(cl|cx|if|t)_ifm/;

const files = (dir) => !fs.existsSync(dir) ? [] : fs.readdirSync(dir, { withFileTypes: true }).flatMap((e) => {
  const full = path.join(dir, e.name);
  if (e.isDirectory()) return files(full);
  return e.name.endsWith('.abap') ? [full] : [];
});

// the code of a line: no comment, the literals blanked
function code(line) {
  if (/^\s*\*/.test(line)) return '';
  let out = '';
  let quote = null;
  for (const ch of line) {
    if (quote) {
      if (ch === quote) quote = null;
      out += ' ';
    } else if (ch === '`' || ch === "'" || ch === '|') {
      quote = ch;
      out += ' ';
    } else if (ch === '"') {
      break;
    } else {
      out += ch;
    }
  }
  return out;
}

let findings = 0;
for (const pkg of PACKAGES) {
  for (const file of files(path.join(ROOT, pkg))) {
    fs.readFileSync(file, 'utf8').split('\n').forEach((line, i) => {
      for (const m of code(line).toLowerCase().matchAll(/\bz2ui5_[a-z0-9_]*/g)) {
        if (OWN.test(m[0])) continue;
        findings++;
        console.log(`${path.relative(ROOT, file)}:${i + 1}: ${m[0]} - an object of abap2UI5 in ${pkg}`);
      }
    });
  }
}
console.log(`core: ${findings} object(s) of abap2UI5 named in ${PACKAGES.join(', ')}`);
process.exit(findings ? 1 : 0);
