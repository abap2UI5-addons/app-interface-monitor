#!/usr/bin/env node
/*
 * downport - the source of main as the branch 702 has it.
 *
 * main is Standard ABAP from 7.50 on and ABAP Cloud: inline declarations,
 * VALUE #( ), NEW, table expressions, the strict SQL with @ and INTO last.
 * NetWeaver 7.02 - the lowest release abap2UI5 runs on - knows none of it.
 * `abaplint --fix` with .github/abaplint/abap_702.jsonc (the rule downport)
 * writes the 7.02 form, and the result is linted at 7.02 with the same file.
 *
 *   node scripts/downport.mjs           a copy in a temporary folder, linted
 *                                       and thrown away (npm run check:702)
 *   node scripts/downport.mjs --write   src/ itself - for the workflow that
 *                                       pushes the branch 702; never commit
 *                                       the result to main
 */
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const CONFIG = '.github/abaplint/abap_702.jsonc';
const abaplint = path.join(ROOT, 'node_modules', '.bin', 'abaplint');
if (!fs.existsSync(abaplint)) {
  console.error('downport: abaplint is not installed - run npm ci first');
  process.exit(2);
}

const write = process.argv.includes('--write');
const dir = write ? ROOT : fs.mkdtempSync(path.join(os.tmpdir(), 'ifm-702-'));
let status = 1;
try {
  if (!write) {
    fs.cpSync(path.join(ROOT, 'src'), path.join(dir, 'src'), { recursive: true });
    fs.cpSync(path.join(ROOT, CONFIG), path.join(dir, CONFIG));
  }
  const run = (args) => spawnSync(abaplint, args, { cwd: dir, encoding: 'utf8', maxBuffer: 1 << 28 });
  run(['--fix', CONFIG]);
  const lint = run([CONFIG]);
  process.stdout.write(`${lint.stdout}${lint.stderr}`.split('\n').filter((l) => /\[E\]|\[W\]|issue\(s\) found/.test(l)).join('\n') + '\n');
  status = lint.status ?? 1;
} finally {
  if (!write) fs.rmSync(dir, { recursive: true, force: true });
}
if (status !== 0) console.error('downport: the source downported to 7.02 does not lint at 7.02 - see above');
process.exit(status === 0 ? 0 : 1);
