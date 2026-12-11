/**
 * Asset pipeline: resource-reference audit.
 *
 * Scans all .dm source for image/audio resource literals (e.g.
 * 'icons/obj/foo.dmi', 'sounds/effects/bar.ogg') and verifies the referenced
 * files actually exist on disk. This catches the "cannot find file" class of
 * runtime failure (a DM literal pointing at a missing/misnamed asset) at build
 * time instead of at server start.
 *
 * Zero dependencies. Usable as a Juke target (`build.bat asset-audit`) or
 * standalone (`node tools/build/asset_audit.js`).
 */

import fs from 'fs';
import path from 'path';
import { fileURLToPath, pathToFileURL } from 'url';

// Resource directories whose literals must resolve to files committed in the repo.
const ASSET_ROOTS = [
  'icons/',
  'sounds/',
  'sound/',
  'interface/',
  'html/',
  'maps/',
  '_maps/',
  'nano/',
];

// Asset file extensions we validate.
const ASSET_EXT = /\.(?:dmi|png|bmp|gif|ico|ogg|wav|mid|midi|mp3)$/i;

// Literal like 'icons/obj/thing.dmi' (DM uses single quotes for resource paths).
const LITERAL_RE = /'([^'\r\n]+)'/g;

const SKIP_DIRS = new Set([
  '.git',
  'node_modules',
  '.yarn',
  'data',
  'tgui',
  'tools',
]);

function stripComments(text) {
  // Remove block comments then line comments; crude but sufficient for literal
  // scanning (avoids flagging paths mentioned only in comments).
  text = text.replace(/\/\*[\s\S]*?\*\//g, '');
  text = text.replace(/\/\/[^\n]*/g, '');
  return text;
}

function walkDmFiles(root) {
  const out = [];
  const stack = [path.join(root, 'code')];
  while (stack.length) {
    const dir = stack.pop();
    let entries;
    try {
      entries = fs.readdirSync(dir, { withFileTypes: true });
    } catch {
      continue;
    }
    for (const e of entries) {
      const full = path.join(dir, e.name);
      if (e.isDirectory()) {
        if (SKIP_DIRS.has(e.name)) continue;
        stack.push(full);
      } else if (e.isFile() && e.name.toLowerCase().endsWith('.dm')) {
        out.push(full);
      }
    }
  }
  return out;
}

function normalizeRef(ref) {
  let p = ref.replace(/\\/g, '/');
  while (p.startsWith('./')) p = p.slice(2);
  return p;
}

/**
 * @param {string} root repo root
 * @returns {{ missing: Array<{file:string,line:number,ref:string}>, checked:number, scanFiles:number }}
 */
export function auditAssets(root) {
  const dmFiles = walkDmFiles(root);
  const missing = [];
  const seen = new Map(); // ref -> true/false existence

  for (const dmFile of dmFiles) {
    const raw = fs.readFileSync(dmFile, 'utf8');
    const text = stripComments(raw);
    const lines = text.split('\n');
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i];
      LITERAL_RE.lastIndex = 0;
      let m;
      while ((m = LITERAL_RE.exec(line)) !== null) {
        const ref = normalizeRef(m[1]);
        if (!ASSET_EXT.test(ref)) continue;
        if (!ASSET_ROOTS.some((r) => ref.toLowerCase().startsWith(r))) continue;

        let exists = seen.get(ref);
        if (exists === undefined) {
          exists = fs.existsSync(path.join(root, ref));
          seen.set(ref, exists);
        }
        if (!exists) {
          missing.push({
            file: path.relative(root, dmFile).replace(/\\/g, '/'),
            line: i + 1,
            ref,
          });
        }
      }
    }
  }

  // De-duplicate identical (file,line,ref) and sort for stable output.
  const uniq = new Map();
  for (const item of missing) {
    uniq.set(`${item.file}:${item.line}:${item.ref}`, item);
  }
  const list = [...uniq.values()].sort(
    (a, b) => a.file.localeCompare(b.file) || a.line - b.line || a.ref.localeCompare(b.ref),
  );

  return { missing: list, checked: seen.size, scanFiles: dmFiles.length };
}

// Standalone entry point.
const invokedDirectly =
  process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href;
if (invokedDirectly) {
  const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
  const result = auditAssets(root);
  console.log(
    `Asset audit: scanned ${result.scanFiles} .dm files, checked ${result.checked} unique resource references.`,
  );
  if (result.missing.length) {
    console.error(`Missing ${result.missing.length} referenced asset(s):`);
    for (const m of result.missing) {
      console.error(`  ${m.file}:${m.line}  ->  ${m.ref}`);
    }
    process.exitCode = 1;
  } else {
    console.log('All referenced assets exist.');
  }
}
