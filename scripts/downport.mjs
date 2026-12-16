#!/usr/bin/env node
/*
 * downport - the source of main as the branch 702 has it.
 *
 * main is Standard ABAP from 7.50 on and ABAP Cloud: inline declarations,
 * VALUE #( ), NEW, table expressions, the strict SQL with @ and INTO last.
 * NetWeaver 7.02 - the lowest release abap2UI5 runs on - knows none of it.
 * `abaplint --fix` with .github/abaplint/abap_702.jsonc (the rule downport)
 * writes the 7.02 form, then what the downport cannot keep is put right (an
 * ASSERT for the exception of a table expression, no blank at a line end)
 * and the result is linted at 7.02 with the same file.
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

// every .abap file under a folder - the packages are sub-folders of src/
const abapFiles = (dir) => fs.readdirSync(dir, { withFileTypes: true }).flatMap((entry) => {
  const full = path.join(dir, entry.name);
  if (entry.isDirectory()) return abapFiles(full);
  return entry.name.endsWith('.abap') ? [full] : [];
});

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
  for (const full of abapFiles(path.join(dir, 'src'))) {
    const text = fs.readFileSync(full, 'utf8');
    const clean = text
      // 7.02 has no cx_sy_itab_line_not_found to raise where a table
      // expression found no line - the downport writes the RAISE anyway
      .replace(/ RAISE EXCEPTION TYPE cx_sy_itab_line_not_found/g, ' ASSERT 1 = 0')
      // the ABAP editor strips a blank at a line end, the downport leaves some
      .replace(/[ \t]+$/gm, '');
    if (clean !== text) fs.writeFileSync(full, clean);
  }
  const lint = run([CONFIG]);
  process.stdout.write(`${lint.stdout}${lint.stderr}`.split('\n').filter((l) => /\[E\]|\[W\]|issue\(s\) found/.test(l)).join('\n') + '\n');
  status = lint.status ?? 1;
} finally {
  if (!write) fs.rmSync(dir, { recursive: true, force: true });
}
if (status !== 0) console.error('downport: the source downported to 7.02 does not lint at 7.02 - see above');
process.exit(status === 0 ? 0 : 1);
