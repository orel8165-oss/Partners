// Fetches and builds the audited godot-mcp commit into tools/vendor/.
// Run from anywhere: node tools/setup_godot_mcp.mjs
// The npm package is not used because it lacks a security fix. See docs/REPOSITORY_AUDIT.md.
import { execSync } from 'node:child_process';
import { existsSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const COMMIT = '1209744fad78f3998f98c7394fd0f6ef50da5281';
const dir = join(dirname(fileURLToPath(import.meta.url)), 'vendor', 'godot-mcp');
const run = (cmd) => execSync(cmd, { cwd: dir, stdio: 'inherit' });

if (!existsSync(join(dir, '.git'))) {
  mkdirSync(dir, { recursive: true });
  run('git init -q');
  run('git remote add origin https://github.com/Coding-Solo/godot-mcp.git');
}
run(`git fetch -q --depth 1 origin ${COMMIT}`);
run(`git checkout -q ${COMMIT}`);
run('npm ci --ignore-scripts --no-audit --no-fund');
run('npx tsc');
run('node scripts/build.js');
console.log('\nDone. Set GODOT_PATH to your Godot 4.8 program, then restart Claude Code in this folder.');
