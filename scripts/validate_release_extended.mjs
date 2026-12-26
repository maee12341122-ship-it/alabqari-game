import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const scriptsDirectory = path.dirname(fileURLToPath(import.meta.url));
const validatorPath = path.join(scriptsDirectory, 'validate_release.mjs');
const source = fs.readFileSync(validatorPath, 'utf8');
const replacements = [
  ['migrations.length === 28', 'migrations.length === 31'],
  ['expected 28 ordered SQL migrations', 'expected 31 ordered SQL migrations'],
  ["migrations[27].startsWith('0028_')", "migrations[30].startsWith('0031_')"],
  ['28 migrations', '31 migrations'],
];
let adjusted = source;
for (const [before, after] of replacements) {
  if (!adjusted.includes(before)) {
    throw new Error(`Release validator compatibility anchor not found: ${before}`);
  }
  adjusted = adjusted.replace(before, after);
}
const extraChecks = `
const cooldownSql = fs.readFileSync(path.join(root, 'supabase/migrations/0029_level_attempt_cooldowns.sql'), 'utf8');
const masterTypeSql = fs.readFileSync(path.join(root, 'supabase/migrations/0030_add_master_difficulty.sql'), 'utf8');
const masterDataSql = fs.readFileSync(path.join(root, 'supabase/migrations/0031_assign_master_difficulty.sql'), 'utf8');
assert(cooldownSql.includes('get_level_attempt_cooldown') && cooldownSql.includes('record_level_attempt_failure') && cooldownSql.includes("interval '30 seconds'"), 'attempt cooldown migration must use a protected 30-second server lock');
assert(masterTypeSql.includes("add value if not exists 'master'"), 'difficulty migration must safely add the fifth tier');
assert(masterDataSql.includes('level_number between 81 and 100') && masterDataSql.includes("'master'::public.level_difficulty"), 'master tier migration must update the final 20 stages in every world');
for (const world of catalog.worlds) {
  const numbers = world.levels.map((level) => level.level_number).sort((a, b) => a - b);
  assert(numbers.length === 100 && numbers.every((number, index) => number === index + 1), world.slug + ': level numbering must stay 1–100');
  const masterLevels = world.levels.filter((level) => level.level_number >= 81);
  assert(masterLevels.length === 20 && masterLevels.every((level) => level.difficulty === 'master'), world.slug + ': stages 81–100 must use the fifth difficulty tier');
}
`;
const exitAnchor = 'if (process.exitCode) process.exit(process.exitCode);';
if (!adjusted.includes(exitAnchor)) throw new Error('Release validator exit anchor not found.');
adjusted = adjusted.replace(exitAnchor, `${extraChecks}\n${exitAnchor}`);

// Keep the repository's original validator intact. The temporary copy runs in
// the same directory so relative imports and root discovery remain unchanged.
const temporaryPath = path.join(scriptsDirectory, `.validate_release_extended_${process.pid}.mjs`);
try {
  fs.writeFileSync(temporaryPath, adjusted, 'utf8');
  const result = spawnSync(process.execPath, [temporaryPath], { stdio: 'inherit' });
  if (result.error) throw result.error;
  process.exitCode = result.status ?? 1;
} finally {
  try { fs.unlinkSync(temporaryPath); } catch { /* best-effort cleanup */ }
}
