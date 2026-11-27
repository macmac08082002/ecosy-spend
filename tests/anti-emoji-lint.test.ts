import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { describe, it } from 'node:test';
import { fileURLToPath } from 'node:url';

const CURRENT_DIR = path.dirname(fileURLToPath(import.meta.url));
const PROJECT_ROOT = path.resolve(CURRENT_DIR, '..');
const SCAN_DIRS = ['app', 'src'];
const EXTENSIONS = new Set(['.ts', '.tsx', '.js', '.jsx']);

// Decorative UI emoji Unicode ranges (strictly forbidden by Studio Design Standard)
const DECORATIVE_EMOJI_RE =
  /[\u{1F300}-\u{1F5FF}\u{1F600}-\u{1F64F}\u{1F680}-\u{1F6FF}\u{1F900}-\u{1F9FF}\u{1FA70}-\u{1FAFF}\u26A0\u26A1\u2705\u2728\u274C\u274E\u2757\u2B50]/u;

const FORBIDDEN_EVAL_RE = /\b(?:eval|Function)\s*\(/;
const FORBIDDEN_FLOAT_MONEY_SQL_RE =
  /\b(?:amount|balance|price|budget|total|fee|cost|salary|income|expense)\w*\s+(?:REAL|FLOAT|DOUBLE)\b/i;

function collectSourceFiles(dir: string): string[] {
  const results: string[] = [];
  if (!fs.existsSync(dir)) return results;
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      results.push(...collectSourceFiles(full));
    } else if (EXTENSIONS.has(path.extname(entry.name))) {
      results.push(full);
    }
  }
  return results;
}

describe('Studio Anti-Emoji, Security & Precision Lint Gate', () => {
  const files = SCAN_DIRS.flatMap((d) => collectSourceFiles(path.join(PROJECT_ROOT, d)));

  it('scans all app/ and src/ source files', () => {
    assert.ok(files.length >= 15, `Expected >= 15 source files, found ${files.length}`);
  });

  it('confirms ZERO decorative UI emojis across app/ and src/', () => {
    const violations: string[] = [];
    for (const file of files) {
      const content = fs.readFileSync(file, 'utf8');
      const lines = content.split(/\r?\n/);
      lines.forEach((line, idx) => {
        const match = DECORATIVE_EMOJI_RE.exec(line);
        if (match) {
          violations.push(`${path.relative(PROJECT_ROOT, file)}:${idx + 1} -> "${match[0]}"`);
        }
      });
    }
    assert.deepEqual(violations, [], `Found forbidden UI emojis: ${violations.join(', ')}`);
  });

  it('confirms ZERO eval()/new Function() calls and ZERO SQLite FLOAT money columns', () => {
    const evalHits: string[] = [];
    const floatSqlHits: string[] = [];

    for (const file of files) {
      const content = fs.readFileSync(file, 'utf8');
      const rel = path.relative(PROJECT_ROOT, file);
      if (FORBIDDEN_EVAL_RE.test(content)) evalHits.push(rel);
      if (FORBIDDEN_FLOAT_MONEY_SQL_RE.test(content)) floatSqlHits.push(rel);
    }

    assert.deepEqual(evalHits, [], `Forbidden eval()/Function() in: ${evalHits.join(', ')}`);
    assert.deepEqual(floatSqlHits, [], `Forbidden SQL FLOAT money in: ${floatSqlHits.join(', ')}`);
  });
});
