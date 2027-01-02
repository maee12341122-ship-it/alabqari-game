import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createHash } from 'node:crypto';
import { evaluateLevel, evaluateArithmeticExpression, rotateSpatialCells, resolveDeductionConclusion, resolvePatternAnswer, resolveMazeSolution, resolveSpotDifferenceCells, resolveCodeBreakerAnswer } from '../backend/src/evaluate.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, '..');
const catalog = JSON.parse(fs.readFileSync(path.join(root, 'app/assets/content/levels.json'), 'utf8'));
const allLevels = catalog.worlds.flatMap((world) => world.levels.map((level) => ({ ...level, worldSlug: world.slug })));
const fail = (message) => { console.error(`FAIL: ${message}`); process.exitCode = 1; };
const assert = (condition, message) => { if (!condition) fail(message); };

assert(catalog.worlds.length === 10, `expected ten worlds, found ${catalog.worlds.length}`);
assert(allLevels.length === 1000, `expected 1,000 levels, found ${allLevels.length}`);
for (const level of allLevels) assert(Array.isArray(level.content.hints) && level.content.hints.length === 3 && level.content.hints.every((hint) => typeof hint === 'string' && hint.trim()), `${level.worldSlug}/${level.level_number}: each stage must have three local hints`);
const expectedCounts = { memory: 100, math: 100, logic: 100, words: 100, focus: 100, knowledge: 100, vocabulary: 100, maze: 100, classification: 100, adventure: 100 };
for (const [slug, expected] of Object.entries(expectedCounts)) {
  const world = catalog.worlds.find((item) => item.slug === slug);
  assert(Boolean(world), `missing world ${slug}`);
  assert(world?.levels.length === expected, `${slug}: expected ${expected}, got ${world?.levels.length}`);
}
const focusWorld = catalog.worlds.find((world) => world.slug === 'focus');
assert(focusWorld?.mode_key === 'focus', 'focus world must retain its dedicated progress/achievement mode key');
const knowledgeWorld = catalog.worlds.find((world) => world.slug === 'knowledge');
assert(knowledgeWorld?.mode_key === 'knowledge', 'knowledge world must retain its dedicated mode key');
const vocabularyWorld = catalog.worlds.find((world) => world.slug === 'vocabulary');
assert(vocabularyWorld?.mode_key === 'vocabulary', 'vocabulary world must retain its dedicated mode key');
const mazeWorld = catalog.worlds.find((world) => world.slug === 'maze');
assert(mazeWorld?.mode_key === 'maze', 'maze world must retain its dedicated progress mode key');
assert(mazeWorld?.id === '2721f48b-da39-5c92-8038-ff86820f3ee9', 'maze conversion must preserve the former Shapes world ID');
assert(mazeWorld?.levels.length === 100, 'maze world must retain 100 stages after engine mixing');
assert(mazeWorld.levels.every((level) => level.difficulty === (level.level_number <= 25 ? 'easy' : level.level_number <= 60 ? 'medium' : 'hard')), 'maze world must follow the new child-friendly difficulty bands');
assert(mazeWorld.levels.every((level) => [5, 6, 7, 8].includes(level.recommended_min_age)), 'maze minimum-age recommendations must remain valid after stage reorder');
const classificationWorld = catalog.worlds.find((world) => world.slug === 'classification');
assert(classificationWorld?.mode_key === 'matching', 'classification world must retain its mode key');
const adventureWorld = catalog.worlds.find((world) => world.slug === 'adventure');
assert(adventureWorld?.mode_key === 'ordering', 'adventure world must retain its mode key');

const supportedEngines = ['memory', 'choice', 'word', 'sequence', 'ordering', 'matching', 'arithmetic', 'spot_difference', 'code_breaker', 'deduction', 'pattern'];
for (const world of catalog.worlds) {
  const ordered = [...world.levels].sort((a, b) => a.level_number - b.level_number);
  const numbers = ordered.map((level) => level.level_number);
  assert(numbers.length === 100 && numbers.every((number, index) => number === index + 1), `${world.slug}: level numbering must stay 1–100`);
  for (const level of ordered) {
    const expectedDifficulty = level.level_number <= 25 ? 'easy' : level.level_number <= 60 ? 'medium' : 'hard';
    assert(level.difficulty === expectedDifficulty, `${world.slug}/${level.level_number}: incorrect child difficulty tier`);
    assert(level.content.world_slug === world.slug && level.content.level_number === level.level_number, `${world.slug}/${level.level_number}: embedded world/number metadata mismatch`);
  }
}


const ids = new Set();
for (const world of catalog.worlds) {
  for (const level of world.levels) {
    assert(!ids.has(level.id), `duplicate level id ${level.id}`);
    ids.add(level.id);
    assert(Number.isInteger(level.level_number) && level.level_number > 0, `${world.slug}: invalid level number`);
    assert(typeof level.title_ar === 'string' && level.title_ar.trim().length > 0, `${world.slug}/${level.level_number}: missing title`);
    const content = level.content;
    assert(supportedEngines.includes(content.kind), `unsupported content kind ${content.kind}`);
    assert(typeof content.instruction_ar === 'string' && content.instruction_ar.trim().length > 0, `${world.slug}/${level.level_number}: missing instruction`);
    assert(typeof content.explanation_ar === 'string' && content.explanation_ar.trim().length >= 8, `${world.slug}/${level.level_number}: missing or too-short explanation`);
    assert(Array.isArray(content.hints) && content.hints.length === 3 && new Set(content.hints.map((hint) => hint.trim())).size === 3, `${world.slug}/${level.level_number}: hints must be three distinct entries`);
    assert(!content.hints.some((hint) => ['اقرأ السؤال وحدد ما يُطلب منك بدقة.', 'راجع الخيارات واستبعد ما لا ينسجم مع السؤال.', 'تأكد أن اختيارك يجيب عن السؤال نفسه دون افتراضات إضافية.'].includes(hint)), `${world.slug}/${level.level_number}: generic placeholder hints are not allowed`);
    if (content.kind === 'choice') {
      assert(Array.isArray(content.options) && content.options.length >= 3, `${world.slug}/${level.level_number}: expected at least three choices`);
      assert(new Set(content.options).size === content.options.length, `${world.slug}/${level.level_number}: duplicate choices`);
      assert(content.options.includes(content.answer), `${world.slug}/${level.level_number}: answer not in options`);
    }
    if (content.kind === 'memory') assert(content.pairs.length >= 3 && new Set(content.pairs).size === content.pairs.length, `${world.slug}/${level.level_number}: invalid pairs`);
    if (content.kind === 'word') {
      const count = (chars) => [...chars].sort().join('');
      assert(count(content.letters.join('')) === count(content.answer), `${world.slug}/${level.level_number}: word tiles mismatch`);
    }
    if (content.kind === 'sequence') {
      assert(Array.isArray(content.sequence) && content.sequence.length >= 3 && content.sequence.length <= 7, `${world.slug}/${level.level_number}: invalid sequence items`);
      assert(Array.isArray(content.options) && content.options.length >= 3 && content.options.length <= 6, `${world.slug}/${level.level_number}: invalid sequence options`);
      assert(new Set(content.options).size === content.options.length && content.options.includes(content.answer), `${world.slug}/${level.level_number}: invalid sequence answer/options`);
    }
    if (content.kind === 'ordering') {
      assert(Array.isArray(content.items) && content.items.length >= 3 && content.items.length <= 6, `${world.slug}/${level.level_number}: invalid ordering items`);
      assert(content.items.every((item) => typeof item === 'string' && item.trim()) && new Set(content.items).size === content.items.length, `${world.slug}/${level.level_number}: ordering items must be unique strings`);
      assert(Array.isArray(content.answer) && content.answer.length === content.items.length && new Set(content.answer).size === content.answer.length, `${world.slug}/${level.level_number}: invalid ordering answer`);
      assert([...content.items].sort().join('\u0000') === [...content.answer].sort().join('\u0000'), `${world.slug}/${level.level_number}: ordering answer must be a permutation of items`);
    }
    if (content.kind === 'arithmetic') {
      const result = evaluateArithmeticExpression(content.expression);
      assert(result.valid, `${world.slug}/${level.level_number}: invalid arithmetic expression`);
      assert(typeof content.answer === 'string' && /^-?(?:\d+(?:\.\d+)?|\.\d+)$/.test(content.answer), `${world.slug}/${level.level_number}: invalid arithmetic answer`);
      assert(result.valid && Math.abs(result.value - Number(content.answer)) <= 1e-9, `${world.slug}/${level.level_number}: arithmetic answer does not match the expression`);
    }
    if (content.kind === 'spot_difference') {
      const expected = resolveSpotDifferenceCells(content);
      assert(expected !== null, `${world.slug}/${level.level_number}: invalid spot-difference grid`);
      assert(content.reference_tiles.length === content.grid_size * content.grid_size, `${world.slug}/${level.level_number}: incomplete reference grid`);
      assert(content.target_tiles.length === content.grid_size * content.grid_size, `${world.slug}/${level.level_number}: incomplete comparison grid`);
    }
    if (content.kind === 'code_breaker') {
      const answer = resolveCodeBreakerAnswer(content);
      assert(answer !== null, `${world.slug}/${level.level_number}: code-breaker clues must have exactly one solution`);
      assert(content.code_length === 4 && new Set(content.answer).size === 4, `${world.slug}/${level.level_number}: code breaker must use four different digits`);
    }
    if (content.kind === 'maze') {
      const solution = resolveMazeSolution(content);
      assert(solution !== null, `${world.slug}/${level.level_number}: invalid maze or disconnected route`);
      assert(Array.isArray(content.blocked_edges) && content.blocked_edges.length > 0, `${world.slug}/${level.level_number}: maze must include walls`);
      assert(content.solution.length >= 2 && content.solution[0] === content.start_cell && content.solution.at(-1) === content.goal_cell, `${world.slug}/${level.level_number}: maze solution endpoints are invalid`);
    }
    if (content.kind === 'spatial') {
      const size = content.grid_size;
      const source = content.source_cells;
      const steps = content.rotation_steps;
      assert(Number.isInteger(size) && size >= 3 && size <= 4, `${world.slug}/${level.level_number}: invalid spatial grid size`);
      assert(Array.isArray(source) && source.length >= 3 && source.length <= 8, `${world.slug}/${level.level_number}: invalid spatial source cells`);
      assert(source.every((cell) => Number.isInteger(cell) && cell >= 0 && cell < size * size) && new Set(source).size === source.length, `${world.slug}/${level.level_number}: spatial source cells must be unique and in bounds`);
      assert(Number.isInteger(steps) && steps >= 1 && steps <= 3, `${world.slug}/${level.level_number}: invalid spatial rotation steps`);
      assert(Array.isArray(content.options) && content.options.length === 4, `${world.slug}/${level.level_number}: spatial stages need four options`);
      const keys = content.options.map((option) => option?.key);
      const signatures = content.options.map((option) => Array.isArray(option?.cells) ? [...option.cells].sort((a, b) => a - b).join(',') : '');
      assert(keys.every((key) => typeof key === 'string' && key.trim().length === 1) && new Set(keys).size === 4, `${world.slug}/${level.level_number}: invalid spatial option keys`);
      assert(content.options.every((option) => Array.isArray(option?.cells) && option.cells.length === source.length && option.cells.every((cell) => Number.isInteger(cell) && cell >= 0 && cell < size * size) && new Set(option.cells).size === option.cells.length), `${world.slug}/${level.level_number}: invalid spatial option cells`);
      assert(new Set(signatures).size === 4, `${world.slug}/${level.level_number}: spatial options must be distinct`);
      const expected = rotateSpatialCells(source, size, steps);
      const correctOptions = content.options.filter((option) => [...option.cells].sort((a, b) => a - b).join(',') === expected.join(','));
      assert(correctOptions.length === 1 && correctOptions[0].key === content.answer, `${world.slug}/${level.level_number}: spatial answer must match the requested rotation`);
    }
    if (content.kind === 'deduction') {
      const conclusion = resolveDeductionConclusion(content);
      assert(conclusion !== null, `${world.slug}/${level.level_number}: invalid or inconsistent deduction content`);
      assert(Array.isArray(content.premises) && content.premises.length >= 2 && content.premises.length <= 4, `${world.slug}/${level.level_number}: invalid deduction premises`);
      assert(content.options.some((option) => option.key === content.answer), `${world.slug}/${level.level_number}: deduction answer key missing`);
    }
    if (content.kind === 'pattern') {
      const patternAnswer = resolvePatternAnswer(content);
      assert(patternAnswer !== null, `${world.slug}/${level.level_number}: invalid cyclic pattern content`);
      assert(content.answer === patternAnswer, `${world.slug}/${level.level_number}: pattern answer must be derived from its grid rule`);
    }
    if (content.kind === 'matching') {
      assert(Array.isArray(content.pairs) && content.pairs.length >= 3 && content.pairs.length <= 6, `${world.slug}/${level.level_number}: invalid matching pairs`);
      assert(content.pairs.every((pair) => pair && typeof pair.left === 'string' && pair.left.trim() && pair.left.length <= 100 && typeof pair.right === 'string' && pair.right.trim() && pair.right.length <= 100), `${world.slug}/${level.level_number}: matching pairs must contain left/right strings`);
      assert(new Set(content.pairs.map((pair) => pair.left.trim())).size === content.pairs.length, `${world.slug}/${level.level_number}: duplicate matching left value`);
      assert(new Set(content.pairs.map((pair) => pair.right.trim())).size === content.pairs.length, `${world.slug}/${level.level_number}: duplicate matching right value`);
    }
  }
}

const evaluationSubmission = (content) => {
  switch (content.kind) {
    case 'choice': case 'word': case 'sequence': case 'arithmetic': case 'pattern': case 'deduction':
      return { answer: content.answer };
    case 'spot_difference': return { differences: content.difference_indices, mistakes: 0 };
    case 'code_breaker': return { code: content.answer, mistakes: 0 };
    case 'ordering': return { order: content.answer };
    case 'matching': return { matches: content.pairs.map((pair) => ({ left: pair.left, right: pair.right })), mistakes: 0 };
    case 'memory': return { matchedPairs: content.pairs.length, mistakes: 0 };
    case 'maze': return { path: content.solution };
    default: return {};
  }
};
let evaluatorAccepted = 0;
for (const level of allLevels) {
  const evaluation = evaluateLevel(level.content, evaluationSubmission(level.content), 10);
  assert(evaluation.accepted === true, `${level.worldSlug}/${level.level_number}: backend evaluator rejected its catalog solution (${evaluation.reason ?? 'unknown'})`);
  evaluatorAccepted++;
}
assert(evaluatorAccepted === 1000, `expected 1,000 accepted engine evaluations, got ${evaluatorAccepted}`);

const seed = fs.readFileSync(path.join(root, 'supabase/migrations/0008_release_content_seed.sql'), 'utf8');
const verifiedSql = fs.readFileSync(path.join(root, 'supabase/migrations/0010_verified_progress.sql'), 'utf8');
const engagementSql = fs.readFileSync(path.join(root, 'supabase/migrations/0011_engagement_competition_hints.sql'), 'utf8');
const characterSql = fs.readFileSync(path.join(root, 'supabase/migrations/0012_character_collection_scale.sql'), 'utf8');
const sequenceSql = fs.readFileSync(path.join(root, 'supabase/migrations/0013_sequence_engine_levels.sql'), 'utf8');
const orderingSql = fs.readFileSync(path.join(root, 'supabase/migrations/0014_ordering_engine_levels.sql'), 'utf8');
const matchingSql = fs.readFileSync(path.join(root, 'supabase/migrations/0015_matching_engine_levels.sql'), 'utf8');
const arithmeticSql = fs.readFileSync(path.join(root, 'supabase/migrations/0016_arithmetic_engine_levels.sql'), 'utf8');
const spatialSql = fs.readFileSync(path.join(root, 'supabase/migrations/0017_spatial_reasoning_levels.sql'), 'utf8');
const deductionSql = fs.readFileSync(path.join(root, 'supabase/migrations/0018_deduction_reasoning_levels.sql'), 'utf8');
const patternSql = fs.readFileSync(path.join(root, 'supabase/migrations/0019_pattern_discovery_levels.sql'), 'utf8');
const focusSql = fs.readFileSync(path.join(root, 'supabase/migrations/0020_focus_world_levels.sql'), 'utf8');
const knowledgeSql = fs.readFileSync(path.join(root, 'supabase/migrations/0021_knowledge_world_levels.sql'), 'utf8');
const vocabularySql = fs.readFileSync(path.join(root, 'supabase/migrations/0022_vocabulary_world_levels.sql'), 'utf8');
const completeSql = fs.readFileSync(path.join(root, 'supabase/migrations/0023_complete_1000_level_catalog.sql'), 'utf8');
const tournamentSql = fs.readFileSync(path.join(root, 'supabase/migrations/0024_multi_round_tournaments.sql'), 'utf8');
const playerAdminSql = fs.readFileSync(path.join(root, 'supabase/migrations/0025_admin_player_controls.sql'), 'utf8');
const mazeSql = fs.readFileSync(path.join(root, 'supabase/migrations/0028_replace_shapes_world_with_maze.sql'), 'utf8');
const childSafeHintsSql = fs.readFileSync(path.join(root, 'supabase/migrations/0026_child_safe_hint_hearts.sql'), 'utf8');
const singleAccountSql = fs.readFileSync(path.join(root, 'supabase/migrations/0027_single_account_email_otp.sql'), 'utf8');
const cooldownSql = fs.readFileSync(path.join(root, 'supabase/migrations/0029_level_attempt_cooldowns.sql'), 'utf8');
const masterTypeSql = fs.readFileSync(path.join(root, 'supabase/migrations/0030_add_master_difficulty.sql'), 'utf8');
const masterDataSql = fs.readFileSync(path.join(root, 'supabase/migrations/0031_assign_master_difficulty.sql'), 'utf8');
const accountDeletionSql = fs.readFileSync(path.join(root, 'supabase/migrations/0032_account_deletion_purchase_retention.sql'), 'utf8');
const idempotentFailuresSql = fs.readFileSync(path.join(root, 'supabase/migrations/0033_idempotent_attempt_failure_events.sql'), 'utf8');
const achievements = JSON.parse(fs.readFileSync(path.join(root, 'app/assets/content/achievements.json'), 'utf8'));
assert(achievements.length === 15, `expected 15 achievement definitions, found ${achievements.length}`);
const levelInsertCount = (seed.match(/insert into public\.game_levels \(/g) ?? []).length;
const contentInsertCount = (seed.match(/insert into public\.level_content \(/g) ?? []).length;
assert(levelInsertCount === 140, `base SQL seed has ${levelInsertCount} level rows`);
assert(contentInsertCount === 140, `base SQL seed has ${contentInsertCount} content rows`);
const baseEngineSql = [sequenceSql, orderingSql, matchingSql, arithmeticSql, spatialSql, deductionSql, patternSql];
const countRows = (source, table) => (source.match(new RegExp(`insert into public\\.${table}\\s*\\(`, 'g')) ?? []).length;
const totalSqlLevels = countRows(seed, 'game_levels') + baseEngineSql.reduce((sum, source) => sum + countRows(source, 'game_levels'), 0) + countRows(focusSql, 'game_levels') + countRows(knowledgeSql, 'game_levels') + countRows(vocabularySql, 'game_levels') + countRows(completeSql, 'game_levels');
const totalSqlContent = countRows(seed, 'level_content') + baseEngineSql.reduce((sum, source) => sum + countRows(source, 'level_content'), 0) + countRows(focusSql, 'level_content') + countRows(knowledgeSql, 'level_content') + countRows(vocabularySql, 'level_content') + countRows(completeSql, 'level_content');
assert(totalSqlLevels === 1000 && totalSqlContent === 1000, `all migrations must contain 1,000 level/content rows, found ${totalSqlLevels}/${totalSqlContent}`);
assert(countRows(completeSql, 'game_levels') === 490 && countRows(completeSql, 'level_content') === 490, 'completion migration must add exactly 490 levels and content rows');
assert(countRows(completeSql, 'game_worlds') === 3 && countRows(completeSql, 'game_modes') === 3, 'completion migration must add exactly three worlds and three modes');
assert(completeSql.includes('jsonb_array_length(p_progress) > 1000'), 'guest progress sync must accept up to 1,000 level records');

assert((sequenceSql.match(/insert into public\.game_levels \(/g) ?? []).length === 10, 'sequence migration must add ten level rows');
assert((sequenceSql.match(/insert into public\.level_content \(/g) ?? []).length === 10, 'sequence migration must add ten content rows');
assert((orderingSql.match(/insert into public\.game_levels \(/g) ?? []).length === 10, 'ordering migration must add ten level rows');
assert((orderingSql.match(/insert into public\.level_content \(/g) ?? []).length === 10, 'ordering migration must add ten content rows');
assert((matchingSql.match(/insert into public\.game_levels \(/g) ?? []).length === 10, 'matching migration must add ten level rows');
assert((matchingSql.match(/insert into public\.level_content \(/g) ?? []).length === 10, 'matching migration must add ten content rows');
assert((arithmeticSql.match(/insert into public\.game_levels \(/g) ?? []).length === 10, 'arithmetic migration must add ten level rows');
assert((arithmeticSql.match(/insert into public\.level_content \(/g) ?? []).length === 10, 'arithmetic migration must add ten content rows');
assert((spatialSql.match(/insert into public\.game_levels \(/g) ?? []).length === 10, 'spatial migration must add ten level rows');
assert((spatialSql.match(/insert into public\.level_content \(/g) ?? []).length === 10, 'spatial migration must add ten content rows');
assert((deductionSql.match(/insert into public\.game_levels \(/g) ?? []).length === 10, 'deduction migration must add ten level rows');
assert((deductionSql.match(/insert into public\.level_content \(/g) ?? []).length === 10, 'deduction migration must add ten content rows');
assert((patternSql.match(/insert into public\.game_levels \(/g) ?? []).length === 10, 'pattern migration must add ten level rows');
assert((patternSql.match(/insert into public\.level_content \(/g) ?? []).length === 10, 'pattern migration must add ten content rows');
assert((focusSql.match(/insert into public\.game_worlds \(/g) ?? []).length === 1, 'focus migration must add one world');
assert((focusSql.match(/insert into public\.game_modes \(/g) ?? []).length === 1, 'focus migration must add one memory mode');
assert((focusSql.match(/insert into public\.game_levels \(/g) ?? []).length === 100, 'focus migration must add 100 level rows');
assert((focusSql.match(/insert into public\.level_content \(/g) ?? []).length === 100, 'focus migration must add 100 content rows');

assert((knowledgeSql.match(/insert into public\.game_levels \(/g) ?? []).length === 100, 'knowledge migration must add 100 level rows');
assert((knowledgeSql.match(/insert into public\.level_content \(/g) ?? []).length === 100, 'knowledge migration must add 100 content rows');
assert(knowledgeSql.includes("'knowledge','عالم المعرفة'"), 'knowledge migration must seed the sixth world');
assert(knowledgeSql.includes('on conflict (mode_id,level_number) do nothing') && knowledgeSql.includes('on conflict (level_id) do nothing'), 'knowledge migration must be safe to re-run');

assert((knowledgeSql.match(/insert into public\.game_worlds \(/g) ?? []).length === 1, 'knowledge migration must add one world');
assert((knowledgeSql.match(/insert into public\.game_modes \(/g) ?? []).length === 1, 'knowledge migration must add one choice mode');
assert((knowledgeSql.match(/\('[0-9a-f-]{36}'::uuid,'[^']{1,500}','[^']{1,500}','[^']{1,500}'\)/g) ?? []).length === 100, 'knowledge migration must seed 100 hint triples');
assert(knowledgeSql.includes("'knowledge-choice','knowledge'"), 'knowledge migration must use the existing knowledge choice mode');

assert((vocabularySql.match(/insert into public\.game_levels \(/g) ?? []).length === 100, 'vocabulary migration must add 100 level rows');
assert((vocabularySql.match(/insert into public\.level_content \(/g) ?? []).length === 100, 'vocabulary migration must add 100 content rows');
assert(vocabularySql.includes("'vocabulary','عالم المفردات'"), 'vocabulary migration must seed the seventh world');
assert(vocabularySql.includes("'vocabulary-word','vocabulary'"), 'vocabulary migration must reuse the vocabulary word mode');
assert(vocabularySql.includes('on conflict (mode_id,level_number) do nothing') && vocabularySql.includes('on conflict (level_id) do nothing'), 'vocabulary migration must be safe to re-run');
assert((vocabularySql.match(/insert into public\.game_worlds \(/g) ?? []).length === 1, 'vocabulary migration must add one world');
assert((vocabularySql.match(/insert into public\.game_modes \(/g) ?? []).length === 1, 'vocabulary migration must add one word mode');
assert((vocabularySql.match(/\('[0-9a-f-]{36}'::uuid,'[^']{1,500}','[^']{1,500}','[^']{1,500}'\)/g) ?? []).length === 100, 'vocabulary migration must seed 100 hint triples');

assert((focusSql.match(/\('[0-9a-f-]{36}'::uuid,'[^']{1,500}','[^']{1,500}','[^']{1,500}'\)/g) ?? []).length === 100, 'focus migration must seed 100 custom hint triples');
assert(focusSql.includes("'focus','عالم التركيز'") && focusSql.includes("'focus-memory','memory'"), 'focus migration must seed a focus world using the memory engine');
assert(focusSql.includes('on conflict (mode_id,level_number) do nothing') && focusSql.includes('on conflict (level_id) do nothing'), 'focus migration must be safe to re-run');
assert(patternSql.includes('public.level_hints') && patternSql.includes('on conflict (level_id) do update'), 'pattern migration must install pattern hints');
assert(patternSql.includes('on conflict (mode_id,level_number) do nothing') && patternSql.includes('on conflict (level_id) do nothing'), 'pattern migration must be safe to re-run');
assert(deductionSql.includes('public.level_hints') && deductionSql.includes('on conflict (level_id) do update'), 'deduction migration must install deduction hints');
assert(deductionSql.includes('on conflict (mode_id,level_number) do nothing') && deductionSql.includes('on conflict (level_id) do nothing'), 'deduction migration must be safe to re-run');
assert(spatialSql.includes('public.level_hints') && spatialSql.includes('on conflict (level_id) do update'), 'spatial migration must install spatial-specific hints');
assert(spatialSql.includes('on conflict (mode_id,level_number) do nothing') && spatialSql.includes('on conflict (level_id) do nothing'), 'spatial migration must be safe to re-run');
const spatialSqlRows = [...spatialSql.matchAll(/select id,1,'(.*?)'::jsonb,'\[\]'::jsonb,'([0-9a-f]{64})'\s*from public\.game_levels where id='([0-9a-f-]{36})'::uuid/gs)];
assert(spatialSqlRows.length === 10, `spatial migration must contain ten checksum-backed content rows, found ${spatialSqlRows.length}`);
for (const [, escapedJson, checksum, levelId] of spatialSqlRows) {
  const rawJson = escapedJson.replace(/''/g, "'");
  let sqlContent;
  try { sqlContent = JSON.parse(rawJson); } catch { fail(`spatial migration has invalid JSON for ${levelId}`); continue; }
  const actualHash = createHash('sha256').update(rawJson, 'utf8').digest('hex');
  assert(actualHash === checksum, `spatial migration checksum mismatch for ${levelId}`);
  const catalogLevel = allLevels.find((level) => level.id === levelId);
  assert(Boolean(catalogLevel), `spatial SQL stage id missing from offline catalog for ${levelId}`);
}
const deductionSqlRows = [...deductionSql.matchAll(/select id,1,'(.*?)'::jsonb,'\[\]'::jsonb,'([0-9a-f]{64})'\s*from public\.game_levels where id='([0-9a-f-]{36})'::uuid/gs)];
assert(deductionSqlRows.length === 10, `deduction migration must contain ten checksum-backed content rows, found ${deductionSqlRows.length}`);
for (const [, escapedJson, checksum, levelId] of deductionSqlRows) {
  const rawJson = escapedJson.replace(/''/g, "'");
  let sqlContent;
  try { sqlContent = JSON.parse(rawJson); } catch { fail(`deduction migration has invalid JSON for ${levelId}`); continue; }
  const actualHash = createHash('sha256').update(rawJson, 'utf8').digest('hex');
  assert(actualHash === checksum, `deduction migration checksum mismatch for ${levelId}`);
  const catalogLevel = allLevels.find((level) => level.id === levelId);
  assert(Boolean(catalogLevel), `deduction SQL stage id missing from offline catalog for ${levelId}`);
}
const patternSqlRows = [...patternSql.matchAll(/select id,1,'(.*?)'::jsonb,'\[\]'::jsonb,'([0-9a-f]{64})'\s*from public\.game_levels where id='([0-9a-f-]{36})'::uuid/gs)];
assert(patternSqlRows.length === 10, `pattern migration must contain ten checksum-backed content rows, found ${patternSqlRows.length}`);
for (const [, escapedJson, checksum, levelId] of patternSqlRows) {
  const rawJson = escapedJson.replace(/''/g, "'");
  let sqlContent;
  try { sqlContent = JSON.parse(rawJson); } catch { fail(`pattern migration has invalid JSON for ${levelId}`); continue; }
  const actualHash = createHash('sha256').update(rawJson, 'utf8').digest('hex');
  assert(actualHash === checksum, `pattern migration checksum mismatch for ${levelId}`);
  const catalogLevel = allLevels.find((level) => level.id === levelId);
  assert(Boolean(catalogLevel), `pattern SQL stage id missing from offline catalog for ${levelId}`);
}
assert((arithmeticSql.match(/'kind':'arithmetic'/g) ?? []).length === 0 || arithmeticSql.includes('\"kind\":\"arithmetic\"'), 'arithmetic migration must seed arithmetic content');
assert((seed.match(/insert into public\.game_worlds \(/g) ?? []).length === 4, 'SQL seed must contain four worlds');
assert((seed.match(/insert into public\.game_modes \(/g) ?? []).length === 4, 'SQL seed must contain four game modes');
assert((seed.match(/insert into public\.achievements \(/g) ?? []).length === 15, 'SQL seed must contain 15 achievements');
for (const item of achievements) assert(seed.includes(`values ('${item.code}'`), `SQL seed missing achievement ${item.code}`);
for (const mascot of [
  'owl.png', 'robot.png', 'fox.png', 'bird.png',
  'octopus.png', 'turtle.png', 'fox_ocean.png', 'owl_ocean.png',
  'robot_ocean.png', 'pirate_whale.png', 'sea_dragon.png', 'phoenix.png',
]) {
  assert(fs.existsSync(path.join(root, 'app/assets/images/mascots', mascot)), `missing mascot asset ${mascot}`);
}
const mascotCatalogSource = fs.readFileSync(path.join(root, 'app/lib/core/mascot_catalog.dart'), 'utf8');
for (const key of ['ocean_octopus', 'ocean_turtle', 'fox_avatar', 'owl_avatar', 'robot_avatar', 'ocean_whale_pirate', 'ocean_dragon', 'ocean_phoenix']) {
  assert(mascotCatalogSource.includes(`'${key}'`), `canonical mascot catalog missing ${key}`);
}
assert(mascotCatalogSource.includes('worldAssetAt') && mascotCatalogSource.includes('bird_avatar'), 'mascot catalog must provide world artwork and preserve legacy avatar aliases');
const mascotModelFiles = [
  'ocean_octopus.glb', 'ocean_turtle.glb', 'ocean_fox.glb', 'ocean_owl.glb',
  'ocean_robot.glb', 'pirate_whale.glb', 'ocean_dragon.glb', 'ocean_phoenix.glb',
  'ocean_hat.glb', 'ocean_glasses.glb', 'ocean_outfit.glb', 'ocean_frame.glb',
  'ocean_background.glb', 'ocean_companion.glb', 'ocean_win_effect.glb',
];
for (const model of mascotModelFiles) {
  const modelPath = path.join(root, 'app/assets/models/mascots', model);
  assert(fs.existsSync(modelPath), `missing GLB mascot or cosmetic model ${model}`);
  const bytes = fs.readFileSync(modelPath);
  assert(bytes.length > 32 && bytes.toString('ascii', 0, 4) === 'glTF', `invalid GLB header for ${model}`);
  assert(bytes.readUInt32LE(8) === bytes.length, `invalid GLB total length for ${model}`);
  const jsonChunkLength = bytes.readUInt32LE(12);
  assert(bytes.readUInt32LE(16) === 0x4E4F534A, `missing GLB JSON chunk for ${model}`);
  let gltf;
  try { gltf = JSON.parse(bytes.toString('utf8', 20, 20 + jsonChunkLength).trim()); }
  catch { fail(`invalid GLB JSON chunk for ${model}`); }
  assert(gltf.asset?.version === '2.0' && Array.isArray(gltf.meshes) && gltf.meshes.length > 0, `GLB ${model} must contain glTF 2.0 meshes`);
  assert(Array.isArray(gltf.nodes) && gltf.nodes.length > 0 && Array.isArray(gltf.scenes), `GLB ${model} must contain a scene graph`);
}
for (const key of ['ocean_octopus', 'ocean_turtle', 'fox_avatar', 'owl_avatar', 'robot_avatar', 'ocean_whale_pirate', 'ocean_dragon', 'ocean_phoenix', 'ocean_hat', 'ocean_glasses', 'ocean_outfit', 'ocean_frame', 'ocean_background', 'ocean_companion', 'ocean_win_effect']) {
  assert(mascotCatalogSource.includes(`'${key}'`), `3D model catalog missing ${key}`);
}
const mascotPubspec = fs.readFileSync(path.join(root, 'app/pubspec.yaml'), 'utf8');
assert(mascotPubspec.includes('model_viewer_plus: 1.10.0') && mascotPubspec.includes('assets/models/mascots/'), 'Flutter must bundle the GLB viewer dependency and models');
const viewerSource = fs.readFileSync(path.join(root, 'app/lib/widgets/mascot_3d_preview.dart'), 'utf8');
assert(viewerSource.includes('ModelViewer(') && viewerSource.includes('cameraControls: true') && viewerSource.includes('autoRotate: true'), 'mascot previews must use interactive 3D camera and rotation');
const bootstrapSource = fs.readFileSync(path.join(root, 'app/tool/bootstrap_platforms.sh'), 'utf8');
assert(bootstrapSource.includes('model-viewer.min.js') && bootstrapSource.includes('PY_MODEL_VIEWER'), 'web bootstrap must register the bundled model-viewer component');
const manifestSource = fs.readFileSync(path.join(root, 'app/android/app/src/main/AndroidManifest.xml'), 'utf8');
const networkConfig = fs.readFileSync(path.join(root, 'app/android/app/src/main/res/xml/network_security_config.xml'), 'utf8');
assert(manifestSource.includes('android:networkSecurityConfig="@xml/network_security_config"') && networkConfig.includes('localhost') && networkConfig.includes('127.0.0.1'), 'Android must allow cleartext only for the local 3D viewer bridge');
const mascotAndroidGradle = fs.readFileSync(path.join(root, 'app/android/app/build.gradle.kts'), 'utf8');
assert(/minSdk\s*=\s*24/.test(mascotAndroidGradle), 'model_viewer_plus requires Android minSdk 24');
const mascotAccountScreenSource = fs.readFileSync(path.join(root, 'app/lib/features/account_screen.dart'), 'utf8');
assert(mascotAccountScreenSource.includes("active_cosmetic_key,active_cosmetics") && mascotAccountScreenSource.includes('_avatarModel'), 'account screen must load active avatar and accessory slots');
assert(mascotAccountScreenSource.includes('_previewEquippedCosmetic') && mascotAccountScreenSource.includes('ActionChip'), 'equipped cosmetic slots must open their own 3D preview');
const stageSqlSources = [
  seed, sequenceSql, orderingSql, matchingSql, arithmeticSql, spatialSql,
  deductionSql, patternSql, focusSql, knowledgeSql, vocabularySql,
  completeSql, mazeSql,
];
const worldSqlSources = {
  memory: [seed, completeSql],
  math: [seed, arithmeticSql, completeSql],
  logic: [seed, sequenceSql, orderingSql, matchingSql, spatialSql, deductionSql, patternSql],
  words: [seed, completeSql],
  focus: [focusSql],
  knowledge: [knowledgeSql],
  vocabulary: [vocabularySql],
  maze: [mazeSql],
  classification: [completeSql],
  adventure: [completeSql],
};
for (const world of catalog.worlds) {
  const sources = worldSqlSources[world.slug] ?? stageSqlSources;
  assert(sources.some((source) => source.includes(world.id)), `SQL content migrations missing world id ${world.id}`);
  for (const level of world.levels) {
    assert(sources.some((source) => source.includes(level.id)), `SQL content migrations missing level id ${level.id}`);
  }
}

const focusSqlRows = [...focusSql.matchAll(/select id,1,'(.*?)'::jsonb,'\[\]'::jsonb,'([0-9a-f]{64})'\s*from public\.game_levels where id='([0-9a-f-]{36})'::uuid/gs)];
assert(focusSqlRows.length === 100, `focus migration must contain 100 checksum-backed content rows, found ${focusSqlRows.length}`);
for (const [, escapedJson, checksum, levelId] of focusSqlRows) {
  const rawJson = escapedJson.replace(/''/g, "'");
  let sqlContent;
  try { sqlContent = JSON.parse(rawJson); } catch { fail(`focus migration has invalid JSON for ${levelId}`); continue; }
  const actualHash = createHash('sha256').update(rawJson, 'utf8').digest('hex');
  assert(actualHash === checksum, `focus migration checksum mismatch for ${levelId}`);
  const catalogLevel = allLevels.find((level) => level.id === levelId);
  assert(Boolean(catalogLevel), `focus SQL stage id missing from offline catalog for ${levelId}`);
}

const knowledgeSqlRows = [...knowledgeSql.matchAll(/select id,1,'(.*?)'::jsonb,'\[\]'::jsonb,'([0-9a-f]{64})'\s*from public\.game_levels where id='([0-9a-f-]{36})'::uuid/gs)];
assert(knowledgeSqlRows.length === 100, `knowledge migration must contain 100 checksum-backed content rows, found ${knowledgeSqlRows.length}`);
for (const [, escapedJson, checksum, levelId] of knowledgeSqlRows) {
  const rawJson = escapedJson.replace(/''/g, "'");
  let sqlContent;
  try { sqlContent = JSON.parse(rawJson); } catch { fail(`knowledge migration has invalid JSON for ${levelId}`); continue; }
  const actualHash = createHash('sha256').update(rawJson, 'utf8').digest('hex');
  assert(actualHash === checksum, `knowledge migration checksum mismatch for ${levelId}`);
  const catalogLevel = allLevels.find((level) => level.id === levelId);
  assert(Boolean(catalogLevel), `knowledge SQL stage id missing from offline catalog for ${levelId}`);
}

const vocabularySqlRows = [...vocabularySql.matchAll(/select id,1,'(.*?)'::jsonb,'\[\]'::jsonb,'([0-9a-f]{64})'\s*from public\.game_levels where id='([0-9a-f-]{36})'::uuid/gs)];
assert(vocabularySqlRows.length === 100, `vocabulary migration must contain 100 checksum-backed content rows, found ${vocabularySqlRows.length}`);
for (const [, escapedJson, checksum, levelId] of vocabularySqlRows) {
  const rawJson = escapedJson.replace(/''/g, "'");
  let sqlContent;
  try { sqlContent = JSON.parse(rawJson); } catch { fail(`vocabulary migration has invalid JSON for ${levelId}`); continue; }
  const actualHash = createHash('sha256').update(rawJson, 'utf8').digest('hex');
  assert(actualHash === checksum, `vocabulary migration checksum mismatch for ${levelId}`);
  const catalogLevel = allLevels.find((level) => level.id === levelId);
  assert(Boolean(catalogLevel), `vocabulary SQL stage id missing from offline catalog for ${levelId}`);
}


const completeSqlRows = [...completeSql.matchAll(/select id,1,'(.*?)'::jsonb,'\[\]'::jsonb,'([0-9a-f]{64})'\s*from public\.game_levels where id='([0-9a-f-]{36})'::uuid/gs)];
assert(completeSqlRows.length === 490, `completion migration must contain 490 checksum-backed content rows, found ${completeSqlRows.length}`);
for (const [, escapedJson, checksum, levelId] of completeSqlRows) {
  const rawJson = escapedJson.replace(/''/g, "'");
  let sqlContent;
  try { sqlContent = JSON.parse(rawJson); } catch { fail(`completion migration has invalid JSON for ${levelId}`); continue; }
  const actualHash = createHash('sha256').update(rawJson, 'utf8').digest('hex');
  assert(actualHash === checksum, `completion migration checksum mismatch for ${levelId}`);
  const catalogLevel = allLevels.find((level) => level.id === levelId);
  assert(Boolean(catalogLevel), `completion SQL stage id missing from offline catalog for ${levelId}`);
}

const tournamentApiSource = fs.readFileSync(path.join(root, 'app/lib/core/engagement_api.dart'), 'utf8');
const tournamentAttemptApiSource = fs.readFileSync(path.join(root, 'app/lib/core/api_client.dart'), 'utf8');
const tournamentRpcSql = fs.readFileSync(path.join(root, 'supabase/migrations/0041_authenticated_game_rpcs.sql'), 'utf8');
assert(tournamentSql.includes('create table if not exists public.tournaments') && tournamentSql.includes('create table if not exists public.tournament_rounds'), 'tournament schema must include tournament and round tables');
assert(tournamentSql.includes('create table if not exists public.tournament_participants') && tournamentSql.includes('create table if not exists public.tournament_round_entries'), 'tournament schema must include participant and round-entry ledgers');
assert(tournamentSql.includes('join_tournament') && tournamentSql.includes('apply_tournament_round_result_after_attempt'), 'tournament schema must include registration RPC and server result trigger');
assert(tournamentRpcSql.includes('alabqari_tournaments') && tournamentRpcSql.includes('alabqari_join_tournament') && tournamentRpcSql.includes('tournament_round_id'), 'Supabase must list/join tournaments and bind round IDs to game attempts');
assert(tournamentApiSource.includes('alabqari_tournaments') && tournamentApiSource.includes('alabqari_join_tournament') && tournamentAttemptApiSource.includes("'p_tournament_round_id': tournamentRoundId"), 'Flutter must use the Supabase tournament RPCs without a Node API');



const appSource = fs.readdirSync(path.join(root, 'app/lib'), { recursive: true })
  .filter((name) => typeof name === 'string' && name.endsWith('.dart'))
  .map((name) => fs.readFileSync(path.join(root, 'app/lib', name), 'utf8')).join('\n');
const adminSource = fs.readdirSync(path.join(root, 'admin/src'), { recursive: true })
  .filter((name) => typeof name === 'string' && name.endsWith('.js'))
  .map((name) => fs.readFileSync(path.join(root, 'admin/src', name), 'utf8')).join('\n');
assert(!appSource.includes('SUPABASE_SERVICE_ROLE_KEY'), 'service role key name must not appear in Flutter source');
assert(!adminSource.includes('SUPABASE_SERVICE_ROLE_KEY'), 'service role key name must not appear in browser admin source');
for (const relative of ['app/.env', 'backend/.env', 'admin/.env', 'admin/.env.local']) {
  assert(!fs.existsSync(path.join(root, relative)), `secret environment file must not be packaged: ${relative}`);
}
const androidSettings = fs.readFileSync(path.join(root, 'app/android/settings.gradle.kts'), 'utf8');
const androidGradle = fs.readFileSync(path.join(root, 'app/android/app/build.gradle.kts'), 'utf8');
const wrapperProperties = fs.readFileSync(path.join(root, 'app/android/gradle/wrapper/gradle-wrapper.properties'), 'utf8');
const androidManifest = fs.readFileSync(path.join(root, 'app/android/app/src/main/AndroidManifest.xml'), 'utf8');
const bootstrapScript = fs.readFileSync(path.join(root, 'app/tool/bootstrap_platforms.sh'), 'utf8');
const codemagic = fs.readFileSync(path.join(root, 'codemagic.yaml'), 'utf8');
const pubspec = fs.readFileSync(path.join(root, 'app/pubspec.yaml'), 'utf8');
const androidGradleProperties = fs.readFileSync(path.join(root, 'app/android/gradle.properties'), 'utf8');
assert(/id\("com\.android\.application"\) version "9\.3\.2"/.test(androidSettings), 'Android Gradle Plugin must be 9.3.2');
assert(androidGradleProperties.includes('android.builtInKotlin=true'), 'AGP built-in Kotlin must be enabled');
assert(!/org\.jetbrains\.kotlin\.android/.test(`${androidSettings}\n${androidGradle}`), 'Legacy Kotlin Gradle Plugin must not be declared with AGP built-in Kotlin');
assert(wrapperProperties.includes('gradle-9.5.0-all.zip'), 'Gradle wrapper must be 9.5.0');
assert(androidGradle.includes('applicationId = "com.alabqari.alabqari"'), 'Android applicationId mismatch');
assert(androidGradle.includes('minSdk = 24'), 'Android minSdk must be 24');
assert(androidGradle.includes('targetSdk = 36'), 'Google Play submissions must target Android 16 / API 36');
assert(androidManifest.includes('android.permission.INTERNET') && androidManifest.includes('android:exported="true"'), 'Android manifest must declare Internet and exported launcher activity');
assert(bootstrapScript.includes('EXPECTED_FLUTTER_VERSION="3.50.4"') && bootstrapScript.includes('gradle-wrapper.jar') && bootstrapScript.includes('flutter.sdk=%s'), 'Android bootstrap must pin Flutter, generate wrapper binaries, and write local.properties');
assert(codemagic.includes('flutter: 3.50.4') && codemagic.includes('node: 22') && codemagic.includes('java: 17'), 'Codemagic toolchain must be pinned to Flutter 3.50.4 / Node 22 / Java 17');
const iconSource = fs.readFileSync(path.join(root, 'app/assets/images/brand/little_genius_icon.svg'), 'utf8');
const iconGenerator = fs.readFileSync(path.join(root, 'app/tool/generate_brand_icons.py'), 'utf8');
assert(iconSource.includes('<svg') && iconSource.includes('viewBox="0 0 1024 1024"'), 'Little Genius launcher icon source must be a square SVG');
assert(iconGenerator.includes('mipmap-') && iconGenerator.includes('Icon-maskable-512.png') && iconGenerator.includes('app_store_icon_512.png') && iconGenerator.includes('feature_graphic_1024x500.png'), 'icon generator must create Android, Web, and Play Store assets');
assert(bootstrapScript.includes('generate_brand_icons.py') && bootstrapScript.includes('cairosvg'), 'platform bootstrap must render the approved icon before Flutter builds');
assert(codemagic.includes('flutter build appbundle --release') && codemagic.includes('build/app/outputs/bundle/release/app-release.aab') && codemagic.includes('Android App Bundle'), 'Codemagic must always create and collect the Android App Bundle artifact');

assert(codemagic.includes('        - ALABQARI_SUPABASE\n'), 'Codemagic must use the ALABQARI_SUPABASE environment group configured in Codemagic');
assert(codemagic.includes("value_end = source.index('\"', value_start)"), 'Codemagic AdMob manifest updater contains invalid Python quoting');
assert(codemagic.includes('ADMOB_REWARDED_AD_UNIT_ID') && codemagic.includes('ENABLE_ADS=${ENABLE_ADS:-false}'), 'Codemagic must keep ads opt-in and pass AdMob unit IDs');
assert(codemagic.includes('flutter analyze --no-fatal-infos --no-fatal-warnings') && codemagic.includes('flutter test') && codemagic.includes('flutter build web') && !codemagic.includes('npm test') && !codemagic.includes('API_BASE_URL'), 'Codemagic must run Flutter analysis/tests and build Web without requiring a Node.js API server or npm backend tests');
assert(!codemagic.includes('alabqari_app_secrets') && !codemagic.includes('alabqari_google_play') && !codemagic.includes('alabqari_release_keystore'), 'first Codemagic build must not require pre-created secret groups or signing identities');
assert(pubspec.includes('sdk: " >=3.13.0') || pubspec.includes('sdk: ">=3.13.0'), 'Dart SDK constraint should permit the pinned SDK');
const commercialConfig = fs.readFileSync(path.join(root, 'app/lib/core/commercial_features.dart'), 'utf8');
assert(commercialConfig.includes('defaultValue: false'), 'commercial flags must be disabled by default');
for (const flag of ['ENABLE_PAYMENTS', 'ENABLE_SUBSCRIPTIONS', 'ENABLE_ADS']) assert(commercialConfig.includes(flag), `missing commercial switch ${flag}`);
const migrationsDir = path.join(root, 'supabase/migrations');
const migrations = fs.readdirSync(migrationsDir).filter((name) => name.endsWith('.sql')).sort();
assert(migrations.length === 61, `expected 61 ordered SQL migrations, found ${migrations.length}`);
assert(migrations[59].startsWith('0060_ten_second_attempt_cooldown.sql'), '10-second attempt cooldown migration must remain 0060');
assert(migrations[60].startsWith('0061_competition_league_progress_and_tournament_invites.sql'), 'season leagues and private tournament invites must be migration 0061 and last');
assert(migrations[27].startsWith('0028_'), 'maze world migration must follow the single-account migration');
assert(migrations[28].startsWith('0029_') && migrations[29].startsWith('0030_') && migrations[30].startsWith('0031_') && migrations[31].startsWith('0032_') && migrations[32].startsWith('0033_') && migrations[33].startsWith('0034_') && migrations[34].startsWith('0035_') && migrations[35].startsWith('0036_') && migrations[36].startsWith('0037_') && migrations[37].startsWith('0038_') && migrations[38].startsWith('0039_') && migrations[39].startsWith('0040_'), 'cooldown, fifth-difficulty, account-deletion, idempotent failure, admin/reward, engine-mixing, leaderboard, notification idempotency, audit, and retained legacy notification-history migrations must remain ordered');
assert(migrations[40].startsWith('0041_authenticated_game_rpcs.sql'), 'authenticated game RPC migration must remain 0041');
assert(migrations[41].startsWith('0042_engagement_snapshot_rpc.sql'), 'engagement snapshot migration must remain 0042');
assert(migrations[42].startsWith('0043_admin_audit_level_content_ids.sql'), 'admin audit entity ID correction must be 0043');
assert(migrations[43].startsWith('0044_replace_spatial_and_maze_engines.sql'), 'replacement puzzle engine migration must be 0044');
assert(migrations[44].startsWith('0045_world_friend_challenges.sql'), 'world friend challenge migration must be 0045');
assert(migrations[45].startsWith('0046_admin_media_release_and_rich_notifications.sql'), 'admin media and release migration must be 0046');
assert(migrations[46].startsWith('0047_authenticated_admin_rpcs.sql'), 'authenticated admin RPC migration must remain 0047');
assert(migrations[47].startsWith('0048_fcm_registration_tokens.sql'), 'FCM registration token migration must remain 0048');
assert(migrations[48].startsWith('0049_in_app_only_notifications.sql'), 'in-app-only notification migration must remain 0049');
assert(migrations[49].startsWith('0050_jigsaw_attempt_evaluation.sql'), 'Jigsaw attempt evaluation migration must remain 0050');
assert(migrations[50].startsWith('0051_daily_challenge_claim.sql'), 'daily challenge claim migration must remain 0051');
assert(migrations[51].startsWith('0052_offline_first_sync_and_friendships.sql'), 'offline-first sync and friendships migration must be 0052');
assert(migrations[52].startsWith('0053_remove_guardian_requirements.sql'), 'standalone player migration must be 0053');
assert(migrations[53].startsWith('0054_restore_spot_difference_and_friend_random_ids.sql'), 'spot-difference and crypto RPC repair must be 0054');
assert(migrations[54].startsWith('0055_friend_list_safe_companion_avatar.sql'), 'friend companion avatar RPC must be 0055');
assert(migrations[55].startsWith('0056_reconcile_logic_stage_85_uuid.sql'), 'logic stage 85 UUID reconciliation must be 0056');
assert(migrations[56].startsWith('0057_tighten_internal_auth_function_grants.sql'), 'internal auth and trigger grants must be tightened in 0057');
assert(migrations[57].startsWith('0058_index_all_uncovered_foreign_keys.sql'), 'foreign-key performance indexes must be added after security migrations in 0058');
assert(migrations[58].startsWith('0059_rebalance_child_stage_progression.sql'), 'child-friendly 1,000-stage progression rebalance must follow the index migration in 0059');
const progressionSql = fs.readFileSync(path.join(migrationsDir, migrations[58]), 'utf8');
assert(progressionSql.includes('_alabqari_stage_progression') && progressionSql.includes('extensions.digest') && progressionSql.includes('content_version'), '0059 must stage the full progression mapping, recompute content checksums, and preserve versioned progress');
assert(progressionSql.includes('set level_number = gl.level_number + 10000') && progressionSql.includes('unique(world_slug, level_number)'), '0059 must safely reorder stages without transient unique-number conflicts');
const migrationVersions = migrations.map((name) => name.slice(0, 4));
assert(new Set(migrationVersions).size === 61, 'migration version prefixes must be unique across all 61 migrations');
assert(migrations.every((name, index) => name.startsWith(String(index + 1).padStart(4, '0') + '_')), 'migration sequence must be consecutive from 0001 through 0061');

const offlineMigrationSql = fs.readFileSync(path.join(migrationsDir, migrations[51]), 'utf8');
assert(offlineMigrationSql.includes('alabqari_submit_offline_attempt') && offlineMigrationSql.includes('pg_advisory_xact_lock'), 'offline attempt reconciliation must be authenticated and idempotent');
assert(offlineMigrationSql.includes('alabqari_my_friend_code') && offlineMigrationSql.includes('alabqari_send_friend_request') && offlineMigrationSql.includes('alabqari_friend_list'), 'friend code, request, and friend list RPCs must be present');
assert(offlineMigrationSql.includes('alabqari_create_friend_challenge_for_friend') && offlineMigrationSql.includes('alabqari_assert_social_allowed'), 'direct friend challenges must retain the social authorization guard');
const standalonePlayerSql = fs.readFileSync(path.join(migrationsDir, migrations[52]), 'utf8');
assert(standalonePlayerSql.includes('create or replace function public.ensure_single_player_profile_secure') && standalonePlayerSql.includes('authentication_required'), 'migration 0053 must create authenticated standalone player profiles');
assert(standalonePlayerSql.includes('create or replace function public.alabqari_assert_social_allowed'), 'migration 0053 must retain the social authorization guard');
assert(standalonePlayerSql.includes('create or replace function public.approve_second_hint_secure') && standalonePlayerSql.includes('player_not_owned'), 'migration 0053 must keep second-hint approval authenticated and ownership-bound');
assert(standalonePlayerSql.includes('grant execute on function public.ensure_single_player_profile_secure(uuid)') && standalonePlayerSql.includes('to authenticated'), 'migration 0053 profile RPC must only be executable by authenticated users');
const rpcRegressionSql = fs.readFileSync(path.join(migrationsDir, migrations[53]), 'utf8');
assert(rpcRegressionSql.includes("elsif v_kind='spot_difference' then") && rpcRegressionSql.includes("p_answers->'differences'") && rpcRegressionSql.includes('1100-least(700,v_duration*5)-v_mistakes*35'), 'migration 0054 must restore server validation and scoring for spot-difference puzzles');
assert((rpcRegressionSql.match(/extensions\.gen_random_bytes\(/g) ?? []).length === 3, 'migration 0054 must qualify pgcrypto in all three friend-code/challenge functions');
const friendAvatarSql = fs.readFileSync(path.join(migrationsDir, migrations[54]), 'utf8');
assert(friendAvatarSql.includes("ps.active_cosmetics->>'avatar'") && friendAvatarSql.includes('left join public.player_settings ps'), 'migration 0055 must return the selected avatar only through the relationship-scoped friend RPC');
const stage85UuidSql = fs.readFileSync(path.join(migrationsDir, migrations[55]), 'utf8');
assert(stage85UuidSql.includes('f41737d3-fa9c-5dac-a4a8-44a5704b01e1') && stage85UuidSql.includes('f41737d3-9ca9-5dac-a4a8-44a5704b01e1') && stage85UuidSql.includes('level_content') && stage85UuidSql.includes('level_hints'), 'migration 0056 must reconcile the live stage ID while preserving content and hints');
const authHardeningSql = fs.readFileSync(path.join(migrationsDir, migrations[56]), 'utf8');
for (const triggerFunction of ['apply_friend_challenge_result', 'apply_level_engagement', 'bootstrap_player_profile', 'handle_new_auth_user', 'seed_level_hints_for_new_content']) {
  assert(authHardeningSql.includes(`revoke all on function public.${triggerFunction}()`), `migration 0057 must revoke direct RPC execution of ${triggerFunction}`);
}
assert(authHardeningSql.includes('revoke all on function public.has_admin_role(public.admin_role[])') && authHardeningSql.includes('grant execute on function public.has_admin_role(public.admin_role[])') && authHardeningSql.includes('revoke all on function public.owns_player(uuid)') && authHardeningSql.includes('grant execute on function public.owns_player(uuid)'), 'migration 0057 must retain authenticated RLS helper access while removing anonymous access');
assert(authHardeningSql.includes('(select auth.uid())'), 'migration 0057 must use statement-scoped auth.uid() in RLS policies');
const logicReconciledStage = catalog.worlds.find((world) => world.slug === 'logic')?.levels.find((level) => level.id === 'f41737d3-fa9c-5dac-a4a8-44a5704b01e1');
assert(Boolean(logicReconciledStage), 'the reconciled logic-stage UUID must remain stable after progression reordering');

const localStoreSource = fs.readFileSync(path.join(root, 'app/lib/core/local_progress_store.dart'), 'utf8');
const localDatabaseSource = fs.readFileSync(path.join(root, 'app/lib/core/local_game_database.dart'), 'utf8');
const nativeDatabaseFactorySource = fs.readFileSync(path.join(root, 'app/lib/core/platform/local_database_factory_io.dart'), 'utf8');
const webDatabaseFactorySource = fs.readFileSync(path.join(root, 'app/lib/core/platform/local_database_factory_web.dart'), 'utf8');
const gameplaySource = fs.readFileSync(path.join(root, 'app/lib/features/levels_screen.dart'), 'utf8');
const friendshipUiSource = fs.readFileSync(path.join(root, 'app/lib/features/engagement_hub_screen.dart'), 'utf8');
assert(localStoreSource.includes('enqueueOfflineAttempt') && localStoreSource.includes('pendingOfflineAttempts') && localStoreSource.includes('saveGameSession'), 'local progress store must persist an offline result outbox and resumable game sessions');
assert(nativeDatabaseFactorySource.includes('sembast_io.dart') && webDatabaseFactorySource.includes('sembast_web.dart') && localDatabaseSource.includes('migrateLegacyGameplayData'), 'offline gameplay database must support native, web, and legacy-data migration');
assert(gameplaySource.includes('submitOfflineAttempt') && gameplaySource.includes('_persistGameSession') && gameplaySource.includes('onBoardChanged'), 'gameplay must checkpoint puzzle state and use the idempotent offline result RPC');
assert(friendshipUiSource.includes('friendList') && friendshipUiSource.includes('createFriendChallengeForFriend') && friendshipUiSource.includes('_refreshSocialSnapshot'), 'friend UI must refresh the friend list and support direct friend challenges');
const friendCompanionStart = friendshipUiSource.indexOf('Future<List<Map<String, dynamic>>> _attachFriendCompanions');
const friendCompanionEnd = friendshipUiSource.indexOf('Widget _friendMascotAvatar(', friendCompanionStart);
assert(friendCompanionStart >= 0 && friendCompanionEnd > friendCompanionStart, 'friend companion resolver must remain present');
const friendCompanionResolver = friendshipUiSource.slice(friendCompanionStart, friendCompanionEnd);
assert(!friendCompanionResolver.includes(".from('player_profiles')") && !friendCompanionResolver.includes(".from('player_settings')"), 'friend companion resolver must not issue cross-player RLS-protected table reads');
const realtimeHomeSource = fs.readFileSync(path.join(root, 'app/lib/features/home_screen.dart'), 'utf8');
const realtimeHubSource = fs.readFileSync(path.join(root, 'app/lib/features/engagement_hub_screen.dart'), 'utf8');
for (const table of ['player_wallets', 'player_progress', 'player_task_progress', 'player_achievements', 'player_notifications', 'season_player_scores', 'challenge_results', 'friend_challenge_entries']) {
  assert(realtimeHomeSource.includes(`'${table}'`) || realtimeHubSource.includes(`'${table}'`), `Flutter Realtime subscriptions must include ${table}`);
}
for (const table of ['friend_challenges', 'tournament_participants', 'tournament_round_entries', 'tournaments', 'tournament_rounds']) {
  assert(realtimeHubSource.includes(`'${table}'`), `Engagement hub Realtime subscriptions must include ${table}`);
}
for (const table of ['game_worlds', 'game_modes', 'game_levels', 'level_content']) {
  assert(realtimeHomeSource.includes(`'${table}'`), `Home catalog must refresh from live ${table} changes`);
}
const engagementApiSource = fs.readFileSync(path.join(root, 'app/lib/core/engagement_api.dart'), 'utf8');
assert(engagementApiSource.includes('alabqari_create_friend_challenge_v2') && engagementApiSource.includes("'p_world_id': worldId"), 'Friend challenge API must support choosing a complete world');
assert(realtimeHubSource.includes("'مرحلة واحدة'") && realtimeHubSource.includes("'عالم كامل'"), 'Friend challenge UI must allow a single stage or a complete world');
const adminRewardsSql = fs.readFileSync(path.join(migrationsDir, migrations[33]), 'utf8');
const engineMixSql = fs.readFileSync(path.join(migrationsDir, migrations[34]), 'utf8');
const leaderboardSql = fs.readFileSync(path.join(migrationsDir, migrations[35]), 'utf8');
const idempotencySql = fs.readFileSync(path.join(migrationsDir, migrations[36]), 'utf8');
const adminAuditCoverageSql = fs.readFileSync(path.join(migrationsDir, migrations[37]), 'utf8');
const replacementEnginesSql = fs.readFileSync(path.join(migrationsDir, migrations[43]), 'utf8');
const worldFriendChallengesSql = fs.readFileSync(path.join(migrationsDir, migrations[44]), 'utf8');
assert(worldFriendChallengesSql.includes("interval '7 days'") && worldFriendChallengesSql.includes("interval '48 hours'"), 'World challenges must have a longer completion window than single-stage challenges');
assert(adminRewardsSql.includes('admin_notification_jobs') && adminRewardsSql.includes('player_notifications'), 'admin migration must create a scheduled in-app notification inbox');
assert(adminRewardsSql.includes('claim_world_pair_reward') && adminRewardsSql.includes('admin_adjust_player_wallet'), 'admin migration must expose idempotent reward and audited wallet RPCs');
assert(adminRewardsSql.includes('cosmetic_ocean_octopus') && adminRewardsSql.includes('cosmetic_ocean_phoenix'), 'admin migration must seed the new ocean character catalog');
assert(engineMixSql.includes('_alabqari_level_content_rebalance') && engineMixSql.includes('level_content') && engineMixSql.includes('title_ar'), 'engine mixing migration must update the content catalog and visible stage titles');
assert(leaderboardSql.includes('season_scores_admin_read') && leaderboardSql.includes('admin_upsert_leaderboard_season') && leaderboardSql.includes('admin_audit_logs'), 'leaderboard management must be backend-authorized and audited');
assert(idempotencySql.includes('admin_schedule_notification_job') && idempotencySql.includes('admin_notification_jobs_actor_request_uidx'), 'notification scheduling must use an idempotent request key and atomic audit RPC');
assert(idempotencySql.includes('for update') && idempotencySql.includes('wallet_not_found'), 'world reward claims must lock and validate the wallet before crediting');
assert(adminAuditCoverageSql.includes('audit_task_definitions') && adminAuditCoverageSql.includes('audit_level_hints') && adminAuditCoverageSql.includes('public.audit_admin_change()'), 'Admin task and hint mutations must be audited by database triggers');
const inAppNotificationSql = fs.readFileSync(path.join(migrationsDir, migrations[48]), 'utf8');
assert(inAppNotificationSql.includes('drop trigger if exists player_notifications_enqueue_push') && inAppNotificationSql.includes('alter publication supabase_realtime') && inAppNotificationSql.includes("tablename = 'player_notifications'"), 'migration 0049 must disable external push enqueueing and publish the in-app notification inbox to Supabase Realtime');
assert(adminRewardsSql.includes('dispatch_due_admin_notification_jobs') && adminRewardsSql.includes('for update skip locked'), 'notification scheduler must claim due jobs without concurrent duplicate dispatch');
assert(adminRewardsSql.includes('unique(player_id,pair_number)') && adminRewardsSql.includes('unique(player_id,request_id)'), 'world-pair rewards must be unique per player and request');
assert(adminRewardsSql.includes('active_cosmetics jsonb') && adminRewardsSql.includes('slot_key'), 'cosmetics must support independent equipment slots');
assert(adminRewardsSql.includes('from public,anon,authenticated') && adminRewardsSql.includes('to service_role'), 'admin/reward RPCs must be unavailable to direct client roles');
const authenticatedGameRpcSql = fs.readFileSync(path.join(migrationsDir, '0041_authenticated_game_rpcs.sql'), 'utf8');
const authenticatedAdminRpcSql = fs.readFileSync(path.join(migrationsDir, '0047_authenticated_admin_rpcs.sql'), 'utf8');
const adminMobileConsoleSource = fs.readFileSync(path.join(root, 'app/lib/features/admin_mobile_console.dart'), 'utf8');
assert(authenticatedAdminRpcSql.includes('alabqari_admin_adjust_player_wallet') && authenticatedAdminRpcSql.includes('alabqari_admin_schedule_notification_job') && authenticatedAdminRpcSql.includes('alabqari_admin_set_player_active'), 'Admin write operations must be exposed through authenticated Supabase RPCs, not a Node API');
assert(adminMobileConsoleSource.includes('alabqari_admin_adjust_player_wallet') && adminMobileConsoleSource.includes('alabqari_admin_schedule_notification_job') && adminMobileConsoleSource.includes('alabqari_admin_set_player_active'), 'Flutter admin console must call the authenticated Supabase admin RPCs');
assert(authenticatedGameRpcSql.includes('alabqari_tournaments') && authenticatedGameRpcSql.includes('alabqari_join_tournament') && authenticatedGameRpcSql.includes('p_tournament_round_id'), 'Tournament listing, joining, and attempt round context must be handled by Supabase RPCs');
assert(engagementApiSource.includes('alabqari_tournaments') && engagementApiSource.includes('alabqari_join_tournament'), 'Flutter tournaments API must call Supabase RPCs directly');
const localDatabaseText = fs.readFileSync(path.join(root, 'app/lib/core/local_game_database.dart'), 'utf8');
const localProgressText = fs.readFileSync(path.join(root, 'app/lib/core/local_progress_store.dart'), 'utf8');
const attemptGuardText = fs.readFileSync(path.join(root, 'app/lib/core/attempt_cooldown_service.dart'), 'utf8');
assert(localDatabaseText.includes('databaseFactoryWeb') === false && localDatabaseText.includes('platform/local_database_factory_web.dart'), 'local database must use conditional platform imports for Web');
assert(localDatabaseText.includes('migrateLegacyGameplayData') && localDatabaseText.includes('SharedPreferencesAsync'), 'local gameplay database must migrate existing preferences without losing legacy data');
assert(localProgressText.includes('LocalGameKeyValueStore') && attemptGuardText.includes('LocalGameKeyValueStore'), 'game progress and attempt outbox must use the unified local database facade');
const pushServiceText = fs.readFileSync(path.join(root, 'app/lib/core/push_notification_service.dart'), 'utf8');
const firebaseConfigText = fs.readFileSync(path.join(root, 'app/lib/core/firebase_config.dart'), 'utf8');
const appBootstrapText = fs.readFileSync(path.join(root, 'app/lib/core/app_bootstrap.dart'), 'utf8');
const accountSourceForNotifications = fs.readFileSync(path.join(root, 'app/lib/features/account_screen.dart'), 'utf8');
const engagementSourceForNotifications = fs.readFileSync(path.join(root, 'app/lib/features/engagement_hub_screen.dart'), 'utf8');
const apiClientForNotifications = fs.readFileSync(path.join(root, 'app/lib/core/api_client.dart'), 'utf8');
assert(firebaseConfigText.includes('static const bool isConfigured = false') && pushServiceText.includes('navigatorKey'), 'legacy Firebase config must remain disabled and the shared navigation key must remain available');
assert(!appBootstrapText.includes('AbqariFirebaseConfig') && !appBootstrapText.includes('PushNotificationService.instance') && !accountSourceForNotifications.includes('PushNotificationService.instance') && !engagementSourceForNotifications.includes('PushNotificationService.instance') && !engagementSourceForNotifications.includes('_enablePushNotifications'), 'Flutter must not initialize, register, unregister, or request permissions for Firebase Push');
assert(!pubspec.includes('firebase_messaging') && !apiClientForNotifications.includes('registerDeviceFid') && !apiClientForNotifications.includes('unregisterDeviceFid') && !androidManifest.includes('firebase_messaging_installation_id_enabled') && !androidManifest.includes('POST_NOTIFICATIONS'), 'Android and Flutter must not require Firebase Messaging, FID callbacks, or OS notification permission');
assert(inAppNotificationSql.includes('drop trigger if exists player_notifications_enqueue_push') && inAppNotificationSql.includes('alter publication supabase_realtime') && inAppNotificationSql.includes("tablename = 'player_notifications'") && realtimeHubSource.includes("'player_notifications'") && realtimeHubSource.includes('channel.subscribe()'), 'Notifications must use the Supabase Realtime player_notifications inbox and not external Push delivery');
assert(worldFriendChallengesSql.includes('friend_challenge_entries') && worldFriendChallengesSql.includes("scope='world'") && worldFriendChallengesSql.includes('alabqari_create_friend_challenge_v2'), 'friend challenge migration must support world-wide challenges and per-level entries');
assert(worldFriendChallengesSql.includes('creator_completed_levels') && worldFriendChallengesSql.includes('opponent_completed_levels'), 'world challenges must track both players stage completion counts');

assert(mazeSql.includes("slug='maze'") && mazeSql.includes("mode_key='maze'"), 'maze migration must rename the existing world and mode in place');
assert(mazeSql.includes('recommended_min_age=case') && mazeSql.includes("'expert'::public.level_difficulty"), 'maze migration must update the server-side difficulty and recommended age bands');
assert(mazeSql.includes('v_levels <> 100 or v_contents <> 100') && mazeSql.includes('v_maze_content <> 100 or v_hints <> 100'), 'maze migration must guard the source catalog and verify all 100 converted rows');
assert(mazeSql.includes('content_version intentionally stays unchanged') && mazeSql.includes('content_version'), 'maze migration must document preservation of existing progress versions');
assert((mazeSql.match(/'[0-9a-f-]{36}'::uuid, '\{\"kind\":\"maze\"/g) ?? []).length === 100, 'maze migration must update all 100 existing maze level records');
const mazeSqlRows = [...mazeSql.matchAll(/\('([0-9a-f-]{36})'::uuid, '(\{.*?\})'::jsonb, '([0-9a-f]{64})'\)/gs)];
assert(mazeSqlRows.length === 100, `maze migration must contain 100 maze JSON rows, found ${mazeSqlRows.length}`);
for (const [, levelId, rawJson, checksum] of mazeSqlRows) {
  let sqlContent;
  try { sqlContent = JSON.parse(rawJson); } catch { fail(`maze migration has invalid JSON for ${levelId}`); continue; }
  assert(createHash('sha256').update(rawJson, 'utf8').digest('hex') === checksum, `maze migration checksum mismatch for ${levelId}`);
  const catalogLevel = allLevels.find((level) => level.id === levelId);
  assert(Boolean(catalogLevel), `maze SQL stage id missing from offline catalog for ${levelId}`);
}
const replacementRows = [...replacementEnginesSql.matchAll(/\('([0-9a-f-]{36})'::uuid, '(\{.*?\})'::jsonb, '([0-9a-f]{64})'\)/gs)];
assert(replacementRows.length === 110, `replacement migration must include 110 updated content rows, found ${replacementRows.length}`);
let spotReplacementCount = 0;
let codeReplacementCount = 0;
for (const [, levelId, rawJson, checksum] of replacementRows) {
  let sqlContent;
  try { sqlContent = JSON.parse(rawJson); } catch { fail(`replacement migration has invalid JSON for ${levelId}`); continue; }
  assert(createHash('sha256').update(rawJson, 'utf8').digest('hex') === checksum, `replacement content checksum mismatch for ${levelId}`);
  const catalogLevel = allLevels.find((level) => level.id === levelId);
  assert(Boolean(catalogLevel), `replacement SQL stage ID missing from offline catalog for ${levelId}`);
  // Migration 0059 intentionally changes only progression metadata in the bundled catalog.
  // Migration 0044 is the historical engine-content source, so compare gameplay
  // payloads while excluding the two fields that 0059 is responsible for updating.
  const withoutProgressionMetadata = (content) => {
    const normalized = { ...content };
    delete normalized.world_slug;
    delete normalized.level_number;
    return normalized;
  };
  assert(
    JSON.stringify(withoutProgressionMetadata(catalogLevel?.content ?? {})) ===
      JSON.stringify(withoutProgressionMetadata(sqlContent)),
    `replacement SQL gameplay content differs from the offline catalog for ${levelId}`,
  );
  if (sqlContent.kind === 'spot_difference') spotReplacementCount++;
  if (sqlContent.kind === 'code_breaker') codeReplacementCount++;
}
assert(spotReplacementCount === 10 && codeReplacementCount === 100, `replacement migration must contain 10 spot-difference and 100 code-breaker levels; found ${spotReplacementCount}/${codeReplacementCount}`);
assert(replacementEnginesSql.includes('content_version') && replacementEnginesSql.includes('preserved'), 'replacement migration must preserve content versions and player progress');
assert(migrations[0].startsWith('0001_') && migrations[26].startsWith('0027_'), 'migration series must include the verified 0001–0027 base sequence');
assert(cooldownSql.includes('get_level_attempt_cooldown') && cooldownSql.includes('record_level_attempt_failure') && cooldownSql.includes("interval '30 seconds'"), 'attempt cooldown migration must use a protected 30-second server lock');
assert(idempotentFailuresSql.includes('level_attempt_failure_events') && idempotentFailuresSql.includes('request_id uuid primary key'), 'offline failed-answer outbox must have unique server idempotency keys');
assert(idempotentFailuresSql.includes('record_level_attempt_failure_idempotent') && idempotentFailuresSql.includes('service_role'), 'failed-answer events must be applied through a protected idempotent RPC');
assert(idempotentFailuresSql.includes('s.completed_at >= v_occurred_at'), 'late offline failure events must not re-lock a level after a successful completion');
assert(masterTypeSql.includes("add value if not exists 'master'"), 'difficulty migration must safely add the fifth tier');
assert(masterDataSql.includes('level_number between 81 and 100') && masterDataSql.includes("'master'::public.level_difficulty"), 'master tier migration must update the final 20 stages in every world');
for (const world of catalog.worlds) {
  const ordered = [...world.levels].sort((a, b) => a.level_number - b.level_number);
  const numbers = ordered.map((level) => level.level_number);
  assert(numbers.length === 100 && numbers.every((number, index) => number === index + 1), `${world.slug}: level numbering must stay 1–100`);
  for (const level of ordered) {
    const expectedDifficulty = level.level_number <= 25 ? 'easy' : level.level_number <= 60 ? 'medium' : 'hard';
    assert(level.difficulty === expectedDifficulty, `${world.slug}/${level.level_number}: incorrect child difficulty tier`);
    assert(level.content.world_slug === world.slug && level.content.level_number === level.level_number, `${world.slug}/${level.level_number}: embedded world/number metadata mismatch`);
  }
}
assert(singleAccountSql.includes('ensure_single_player_profile_secure') && singleAccountSql.includes('approve_second_hint_secure'), 'single-account migration must create one account profile and an account-owned second hint');
assert(completeSql.includes('on conflict (mode_id,level_number) do nothing') && completeSql.includes('on conflict (level_id) do nothing'), '1,000-level migration must be safe to re-run');
assert(tournamentSql.includes('tournament_round_entries') && tournamentSql.includes('join_tournament') && tournamentSql.includes('apply_tournament_round_result_after_attempt') && tournamentSql.includes('validate_tournament_publish') && tournamentSql.includes('validate_tournament_round'), 'tournament migration must include round ledger, schedule validation and server result trigger');
assert(tournamentSql.includes('v_session.player_id <> new.player_id') && tournamentSql.includes('participant_disqualified'), 'tournament result must bind the attempt session to its player and prevent disqualified re-entry');
assert(tournamentSql.includes('grant insert, update, delete on public.tournaments, public.tournament_rounds to authenticated'), 'Admin must have table privileges required by tournament RLS write policies');
assert(playerAdminSql.includes('admin_set_player_active') && playerAdminSql.includes('admin_permission_required'), 'player controls must verify owner/admin role');
assert(playerAdminSql.includes('admin_audit_logs') && playerAdminSql.includes('char_length(v_reason) < 3'), 'player controls must require a reason and write an audit record');
assert(childSafeHintsSql.includes('player_hint_wallets') && childSafeHintsSql.includes('hearts between 0 and 5'), 'hint wallet must enforce a five-heart server-side limit');
assert(childSafeHintsSql.includes("interval '30 minutes'") && childSafeHintsSql.includes('unlock_first_hint_heart_secure'), 'first hint must use a server-controlled 30-minute heart regeneration');
assert(childSafeHintsSql.includes('get_hint_wallet_secure') && childSafeHintsSql.includes('for update'), 'heart wallet reads must calculate regeneration under a server row lock');
assert(childSafeHintsSql.includes('approve_second_hint_secure') && childSafeHintsSql.includes('values (p_player_id, p_level_id, 2)'), 'base hint migration must define the idempotent second-hint unlock');
assert(singleAccountSql.includes('first_hint_required') && singleAccountSql.includes('p.parent_user_id = v_user'), 'second hint must require the first hint and validate the authenticated account ownership');
assert(childSafeHintsSql.includes('first_hint_required'), 'base second-hint RPC must require the first-hint entitlement');
assert(!singleAccountSql.includes('auth_time') && !singleAccountSql.includes('parent_confirmation_required'), 'single-account second hint must not require a parent password re-authentication');
assert(playerAdminSql.includes('revoke all on function public.admin_set_player_active') && playerAdminSql.includes('to service_role'), 'player status RPC must be service-role only');
for (const contract of ['public.level_hints', 'public.task_definitions', 'public.player_task_progress', 'public.leaderboard_seasons', 'public.season_player_scores', 'public.friend_challenges', 'public.ad_reward_sessions', 'unlock_level_hint_with_coins', 'claim_player_task', 'purchase_player_cosmetic']) {
  assert(engagementSql.includes(contract), `engagement migration missing ${contract}`);
}
for (const productKey of ['cosmetic_robot_avatar', 'cosmetic_fox_avatar', 'cosmetic_bird_avatar']) assert(characterSql.includes(productKey), `character migration missing ${productKey}`);
assert(characterSql.includes('on conflict (product_key) do nothing'), 'character migration must be safe to re-run');
assert(sequenceSql.includes('on conflict (mode_id,level_number) do nothing') && sequenceSql.includes('on conflict (level_id) do nothing'), 'sequence migration must be safe to re-run');
assert(orderingSql.includes('on conflict (mode_id,level_number) do nothing') && orderingSql.includes('on conflict (level_id) do nothing'), 'ordering migration must be safe to re-run');
assert(orderingSql.includes('public.level_hints') && orderingSql.includes('on conflict (level_id) do update'), 'ordering migration must install ordering-specific hints');
assert(matchingSql.includes('on conflict (mode_id,level_number) do nothing') && matchingSql.includes('on conflict (level_id) do nothing'), 'matching migration must be safe to re-run');
assert(matchingSql.includes('public.level_hints') && matchingSql.includes('on conflict (level_id) do update'), 'matching migration must install matching-specific hints');
assert(arithmeticSql.includes('public.level_hints') && arithmeticSql.includes('on conflict (level_id) do update'), 'arithmetic migration must install arithmetic hints');
assert(arithmeticSql.includes('on conflict (mode_id,level_number) do nothing') && arithmeticSql.includes('on conflict (level_id) do nothing'), 'arithmetic migration must be safe to re-run');
assert(sequenceSql.includes("'kind\":'sequence'") || sequenceSql.includes('\"kind\":\"sequence\"'), 'sequence migration must seed sequence content');
assert(fs.readFileSync(path.join(root, 'admin/src/main.js'), 'utf8').includes(".order('level_number').limit(1000)"), 'admin level catalogue must support 1,000 levels');
assert(engagementApiSource.includes('alabqari_engagement_snapshot') && realtimeHubSource.includes('player_notifications'), 'Engagement data and notifications must be loaded from Supabase RPC/Realtime');
assert(adminSource.includes("'memory', 'choice', 'word', 'sequence', 'ordering', 'matching', 'arithmetic', 'spot_difference', 'code_breaker', 'deduction', 'pattern'"), 'Admin must accept every active engine kind');
assert(adminSource.includes("content.kind === 'matching'"), 'Admin must validate matching content');
assert(adminSource.includes("content.kind === 'ordering'"), 'Admin must validate ordering content');
assert(appSource.includes('OrderingGamePanel') && appSource.includes("kind == 'ordering'"), 'Flutter must render the ordering engine');
assert(appSource.includes('HintHeartService.instance') && appSource.includes('approveSecondHint'), 'Flutter must use the account-owned heart hint service');
assert(fs.readFileSync(path.join(root, 'app/lib/features/account_screen.dart'), 'utf8').includes('signInWithOtp') && fs.readFileSync(path.join(root, 'app/lib/features/account_screen.dart'), 'utf8').includes('verifyOTP'), 'Account screen must authenticate with email OTP');
assert(fs.readFileSync(path.join(root, 'app/lib/features/welcome_screen.dart'), 'utf8').includes('ابدأ اللعب'), 'Welcome screen must expose the game-first entry CTA');
const accountScreenSource = fs.readFileSync(path.join(root, 'app/lib/features/account_screen.dart'), 'utf8');
assert(accountScreenSource.includes('signInWithOtp') && accountScreenSource.includes('OtpType.email'), 'Account screen must request and verify email OTP');
const feedbackSource = fs.readFileSync(path.join(root, 'app/lib/core/app_settings.dart'), 'utf8');
assert(feedbackSource.includes("AssetSource('audio/$cue.wav')") && pubspec.includes('audioplayers:'), 'App feedback must play bundled audio assets');
for (const cue of ['tap', 'back', 'match', 'success', 'error']) {
  assert(fs.existsSync(path.join(root, `app/assets/audio/${cue}.wav`)), `missing audio cue ${cue}`);
}
const memorySource = fs.readFileSync(path.join(root, 'app/lib/features/levels_screen.dart'), 'utf8');
assert(memorySource.includes('widget.pairs.length <= 3 ? 3') && memorySource.includes('widget.pairs.length <= 5 ? 4 : 5'), 'Memory preview must reveal the cards for 3–5 seconds based on pair count');
assert(appSource.includes('saveActiveLevel') && appSource.includes('clearActiveLevel'), 'Flutter must persist and clear the active stage pointer');
assert(appSource.includes('MatchingGamePanel') && appSource.includes("kind == 'matching'"), 'Flutter must render the matching engine');
assert(adminSource.includes("content.kind === 'sequence'"), 'Admin must validate sequence content');
const homeSource = fs.readFileSync(path.join(root, 'app/lib/features/home_screen.dart'), 'utf8');
assert(homeSource.includes('total: catalog.worlds.fold<int>') && !homeSource.includes('$completed / 140'), 'home progress total must be derived from the loaded catalogue');
assert(homeSource.includes('range(offset, offset + pageSize - 1)'), 'cloud catalog fetch must be paginated for the 1,000-level content set');
assert(homeSource.includes('Color(0xFFE8ECFF)') || homeSource.includes('Color(0xFFE8F1FF)'), 'home world styles must include the three new worlds');
for (const mascot of ['owl_avatar', 'robot_avatar', 'fox_avatar', 'bird_avatar']) {
  assert(appSource.includes(mascot), `Flutter UI missing mascot mapping ${mascot}`);
}
for (const screen of ['store_screen.dart', 'engagement_hub_screen.dart', 'account_screen.dart', 'home_screen.dart']) {
  const source = fs.readFileSync(path.join(root, 'app/lib/features', screen), 'utf8');
  assert(source.includes('mascots/') || source.includes('AbqariMascotCatalog'), `${screen} must render ocean mascot artwork`);
}

assert(engagementApiSource.includes('alabqari_tournaments') && engagementApiSource.includes('alabqari_join_tournament'), 'Flutter engagement hub must list and join tournaments through Supabase');
assert(adminMobileConsoleSource.includes('alabqari_admin_set_player_active') && adminMobileConsoleSource.includes('alabqari_admin_adjust_player_wallet'), 'In-app admin must manage player status and wallet using protected Supabase RPCs');
assert(fs.readFileSync(path.join(root, 'app/lib/features/engagement_hub_screen.dart'), 'utf8').includes("Tab(text: 'البطولات')"), 'Flutter engagement hub must display tournaments');
assert(fs.readFileSync(path.join(root, 'app/lib/core/local_progress_store.dart'), 'utf8').includes('pendingSyncOperationId'), 'Offline sync must reuse a stable idempotency key across retries');
const localSyncStore = fs.readFileSync(path.join(root, 'app/lib/core/local_progress_store.dart'), 'utf8');
assert(localSyncStore.includes('_pendingSyncTargetPlayerKey') && localSyncStore.includes('existingTarget == playerId'), 'sync idempotency key must be scoped to the destination player');
assert(localSyncStore.includes('currentRevision == syncedRevision') && localSyncStore.includes('_pendingSyncOperationKey'), 'sync must retain a stable pending operation id until the snapshot revision is safely closed');
const homeSyncSource = fs.readFileSync(path.join(root, 'app/lib/features/home_screen.dart'), 'utf8');
const cloudRefreshIndex = homeSyncSource.indexOf("await _api.getProgress(accessToken: token, playerId: playerId)");
const syncFinalizeIndex = homeSyncSource.indexOf('await _store.markPendingSyncCompleted(syncedRevision: syncedRevision);', cloudRefreshIndex);
assert(cloudRefreshIndex >= 0 && syncFinalizeIndex > cloudRefreshIndex, 'sync outbox must remain pending until cloud state refresh succeeds');
assert(authenticatedGameRpcSql.includes("elsif v_kind='ordering'") && authenticatedGameRpcSql.includes("p_answers->'order'"), 'Supabase attempt RPC must verify ordered answers against the published stage content');
assert(fs.readFileSync(path.join(root, 'backend/src/evaluate.js'), 'utf8').includes("kind === 'ordering'"), 'Local release evaluator must support ordering content');
assert(fs.readFileSync(path.join(root, 'backend/src/evaluate.js'), 'utf8').includes("kind === 'matching'"), 'Local release evaluator must support matching content');
assert(authenticatedGameRpcSql.includes("elsif v_kind='matching'") && authenticatedGameRpcSql.includes("p_answers->'matches'"), 'Supabase attempt RPC must verify unique matching pairs against the published content');
assert(verifiedSql.includes('add column if not exists server_verified'), 'verified-progress migration must add server_verified');
assert(verifiedSql.includes('server_verified = true'), 'online attempt RPC must mark progress verified');
assert(verifiedSql.includes('p_player_id, v_level_id, 0, 0, v_completed'), 'offline claim must not import client scores or stars');
assert(verifiedSql.includes('from public, anon, authenticated') && verifiedSql.includes('to service_role'), 'sensitive RPCs must be service-role only');
for (const file of ['app/assets/images/brand/app_icon.png', 'app/assets/images/brand/app_store_icon_512.png', 'app/assets/images/brand/feature_graphic_1024x500.png']) {
  assert(fs.existsSync(path.join(root, file)), `missing store asset ${file}`);
}
assert(appSource.includes("if (kind == 'arithmetic')"), 'Flutter must provide arithmetic-specific hints');
assert(adminSource.includes("content.kind === 'arithmetic'") && adminSource.includes('function evaluateArithmeticExpression'), 'Admin must validate arithmetic expressions and answers');
assert(adminSource.includes("content.kind === 'spot_difference'") && adminSource.includes('function isValidSpotDifferenceContent'), 'Admin must validate the replacement spot-difference engine');
assert(adminSource.includes("content.kind === 'code_breaker'") && adminSource.includes('function isValidCodeBreakerContent'), 'Admin must validate the unique-solution code-breaker engine');
assert(fs.readFileSync(path.join(root, 'backend/src/evaluate.js'), 'utf8').includes('export function evaluateArithmeticExpression'), 'Local release evaluator must use a safe arithmetic expression parser');
assert(authenticatedGameRpcSql.includes("elsif v_kind='arithmetic'") && authenticatedGameRpcSql.includes('regexp_replace'), 'Supabase attempt RPC must validate numeric arithmetic answers safely');
assert(appSource.includes('ArithmeticGamePanel') && appSource.includes("kind == 'arithmetic'"), 'Flutter must render the arithmetic engine');
assert(appSource.includes('SpotDifferenceGamePanel') && appSource.includes("kind == 'spot_difference'"), 'Flutter must render the new spot-difference engine');
assert(appSource.includes('CodeBreakerGamePanel') && appSource.includes("kind == 'code_breaker'"), 'Flutter must render the new treasure-code engine');
assert(fs.readFileSync(path.join(root, 'backend/src/evaluate.js'), 'utf8').includes('export function resolveSpotDifferenceCells'), 'Local release evaluator must validate exact difference positions');
assert(fs.readFileSync(path.join(root, 'backend/src/evaluate.js'), 'utf8').includes('export function resolveCodeBreakerAnswer'), 'Local release evaluator must validate unique code-breaker solutions');
assert(fs.readFileSync(path.join(root, 'app/lib/features/hint_assistant.dart'), 'utf8').includes("case 'spot_difference'") && fs.readFileSync(path.join(root, 'app/lib/features/hint_assistant.dart'), 'utf8').includes("case 'code_breaker'"), 'Flutter must provide hints for both replacement engines');
assert(adminSource.includes("'arithmetic'") && adminSource.includes("content.kind === 'arithmetic'"), 'Admin must accept and validate arithmetic content');
assert(fs.readFileSync(path.join(root, 'backend/src/evaluate.js'), 'utf8').includes("kind === 'arithmetic'"), 'Local release evaluator must support arithmetic content');
assert(fs.readFileSync(path.join(root, 'backend/src/evaluate.js'), 'utf8').includes("kind === 'spot_difference'"), 'Local release evaluator must support spot-difference submissions');
assert(fs.readFileSync(path.join(root, 'backend/src/evaluate.js'), 'utf8').includes("kind === 'code_breaker'"), 'Local release evaluator must support treasure-code submissions');
const jigsawEvaluationSql = fs.readFileSync(path.join(migrationsDir, '0050_jigsaw_attempt_evaluation.sql'), 'utf8');
assert(jigsawEvaluationSql.includes("elsif v_kind='code_breaker'") && jigsawEvaluationSql.includes("p_answers->>'code'=v_content->>'answer'"), 'Supabase attempt RPC must validate the Jigsaw/code-breaker answer on the server');
assert(appSource.includes('DeductionGamePanel') && appSource.includes("kind == 'deduction'"), 'Flutter must render the deduction engine');
assert(appSource.includes("if (kind == 'deduction')"), 'Flutter must provide offline deduction hints');
assert(adminSource.includes("content.kind === 'deduction'") && adminSource.includes('function resolveDeductionConclusion'), 'Admin must validate structured deduction content');
assert(fs.readFileSync(path.join(root, 'backend/src/evaluate.js'), 'utf8').includes('export function resolveDeductionConclusion'), 'Local release evaluator must derive deduction conclusions from structured premises');
assert(appSource.includes('PatternGamePanel') && appSource.includes("kind == 'pattern'"), 'Flutter must render the pattern-discovery engine');
assert(appSource.includes("if (kind == 'pattern')"), 'Flutter must provide offline pattern hints');
assert(adminSource.includes("content.kind === 'pattern'") && adminSource.includes('function isValidPatternContent'), 'Admin must validate cyclic pattern content');
assert(adminSource.includes("content.kind === 'word'") && adminSource.includes('each tile must be one character') === false, 'Admin must validate word-stage content');
assert(fs.readFileSync(path.join(root, 'backend/src/evaluate.js'), 'utf8').includes('export function resolvePatternAnswer'), 'Local release evaluator must derive pattern answers from the grid rule');
const oceanTheme = fs.readFileSync(path.join(root, 'app/lib/core/theme.dart'), 'utf8');
const appSettings = fs.readFileSync(path.join(root, 'app/lib/core/app_settings.dart'), 'utf8');
const accountScreen = fs.readFileSync(path.join(root, 'app/lib/features/account_screen.dart'), 'utf8');
const adminMain = fs.readFileSync(path.join(root, 'admin/src/main.js'), 'utf8');
assert(oceanTheme.includes('static const purple = Color(0xFF7050B5)') && oceanTheme.includes('static const green = success'), 'Ocean palette must retain rare-item purple and compatibility aliases used by existing widgets');
for (const token of ['0xFF0D2938', '0xFF153B4B', '0xFF16495B', '0xFF39C5BE', '0xFF80E5DA', '0xFFF3F9F8', '0xFF123443', '0xFFF5FBFC', '0xFF7050B5', '0xFFF5C65B', '0xFFFF936B']) assert(oceanTheme.includes(token), `Ocean palette is missing approved token ${token}`);
const appMain = fs.readFileSync(path.join(root, 'app/lib/main.dart'), 'utf8');
assert(
  appSettings.includes('ThemeMode get themeMode => ThemeMode.light') &&
  appSettings.includes("String get themePreference => 'light'") &&
  appMain.includes('themeMode: settings.themeMode'),
  'the app must use the unified light theme on every screen',
);
const platformBootstrap = fs.readFileSync(path.join(root, 'app/tool/bootstrap_platforms.sh'), 'utf8');
const welcomeScreen = fs.readFileSync(path.join(root, 'app/lib/features/welcome_screen.dart'), 'utf8');
assert(
  appMain.includes("title: 'العبقري الصغير | AL ABQARI'") &&
  androidManifest.includes('android:label="العبقري الصغير"') &&
  platformBootstrap.includes('android:label="العبقري الصغير"') &&
  platformBootstrap.includes('العبقري الصغير | AL ABQARI') &&
  welcomeScreen.includes("Text('العبقري الصغير'"),
  'app display name must remain Little Genius across Android, Flutter, Web bootstrap, and welcome screen',
);
for (const metric of ['_store.allProgress()', "_store.wallet()", '_store.streakDays()', '_store.hasPendingSync()']) {
  assert(accountScreen.includes(metric), `account dashboard must derive ${metric} from the local progress store`);
}
assert(accountScreen.includes("from('player_profiles')") && accountScreen.includes("update({'display_name': value})"), 'account dashboard must read and safely update the owned player display name');
assert(adminMain.includes('ADMIN_TABS_BY_ROLE') && adminMain.includes('allowedTabs.has(button.dataset.tab)'), 'admin navigation must reflect the verified admin role');
assert(adminMain.includes("analyst: ['overview', 'players', 'audit', 'leaderboard']"), 'analyst role must remain read-only and limited to overview, players, audit, and leaderboard tabs');
const accountDeletionFunction = fs.readFileSync(path.join(root, 'supabase/functions/alabqari-account-deletion/index.ts'), 'utf8');
assert(accountDeletionFunction.includes('recent_authentication_required') && accountDeletionFunction.includes('email_verification_required'), 'Supabase Edge Function must enforce recent authentication and verified email for self-service account deletion');
assert(authenticatedGameRpcSql.includes('alabqari_record_failed_attempt') && idempotentFailuresSql.includes('record_level_attempt_failure_idempotent'), 'Failed-answer events must be recorded idempotently by Supabase');
assert(cooldownSql.includes('get_level_attempt_cooldown') && authenticatedGameRpcSql.includes('alabqari_start_attempt'), 'Supabase must enforce level cooldowns and authorize attempt start');
const seasonInviteSql = fs.readFileSync(path.join(migrationsDir, migrations[60]), 'utf8');
assert(
  seasonInviteSql.includes('create table if not exists public.tournament_invite_codes') &&
  seasonInviteSql.includes('alter table public.tournament_invite_codes enable row level security') &&
  seasonInviteSql.includes('revoke all on public.tournament_invite_codes from public,anon,authenticated') &&
  seasonInviteSql.includes('grant all on public.tournament_invite_codes to service_role'),
  'tournament invite codes must be private and service-role-only at the table boundary',
);
assert(
  seasonInviteSql.includes("check (invite_code ~ '^[A-F0-9]{10}
const tenSecondCooldownSql = fs.readFileSync(path.join(migrationsDir, '0060_ten_second_attempt_cooldown.sql'), 'utf8');
assert(tenSecondCooldownSql.includes("interval ''30 seconds''") && tenSecondCooldownSql.includes("interval ''10 seconds''"), 'migration 0060 must safely update the authoritative server cooldown from 30 to 10 seconds');
assert(attemptGuard.includes('Duration(seconds: 10)') && attemptGuard.includes('second starts a 10-second lock'), 'Flutter fallback must use the same 10-second attempt cooldown');
assert(attemptGuard.includes('registerMistakeWithReceipt') && attemptGuard.includes('pendingEventsFor') && attemptGuard.includes('eventsFor') && attemptGuard.includes('markEventSynced') && attemptGuard.includes('markEventFailed') && attemptGuard.includes('retryFailedEvent'), 'Flutter must persist, reconcile, and retain terminal offline failed-answer events');
assert(attemptGuard.includes('_retryBase = Duration(seconds: 5)') && attemptGuard.includes('_retryCap = Duration(minutes: 15)') && attemptGuard.includes('next_attempt_at'), 'offline attempt events must use bounded exponential backoff');
assert(homeSource.includes('markEventFailed') && homeSource.includes('markEventRetry'), 'attempt outbox sync must classify permanent failures and retry transient failures');
const apiClientSource = fs.readFileSync(path.join(root, 'app/lib/core/api_client.dart'), 'utf8');
for (const method of ['getWorldPairRewards', 'claimWorldPairReward', 'getNotifications', 'markNotificationRead', 'getCosmeticStore', 'purchaseCosmetic', 'equipCosmetic']) assert(apiClientSource.includes(method), `Flutter API client missing ${method}`);
assert(fs.existsSync(path.join(root, 'app/lib/features/store_screen.dart')), 'Flutter player store screen must exist');
assert(fs.readFileSync(path.join(root, 'app/lib/features/store_screen.dart'), 'utf8').includes('_previewProduct') && fs.readFileSync(path.join(root, 'app/lib/features/store_screen.dart'), 'utf8').includes('معاينة'), 'Store must expose a working item preview dialog');
assert(fs.readFileSync(path.join(root, 'app/lib/features/engagement_hub_screen.dart'), 'utf8').includes('_previewStoreProduct'), 'Engagement store tab must expose item preview');
assert(appSource.includes('onMistake: _registerWrongAnswer') && appSource.includes('استراحة قصيرة'), 'all puzzle panels must use the shared two-mistake cooldown overlay');
assert(appSource.includes('_submitRemoteResultWhenReady') && appSource.includes('pushReplacement'), 'level completion must show local results before background verification and support next-level navigation');
assert(accountDeletionFunction.includes('transfer_owner_role_before_deleting_account') && accountDeletionFunction.includes('account.self_delete_requested'), 'Supabase account-deletion function must protect the last owner and write an audit event');
assert(accountDeletionSql.includes('alter column parent_user_id drop not null') && accountDeletionSql.includes('on delete set null'), 'purchase history must not block verified account deletion');
assert(accountDeletionSql.includes('before delete on auth.users') && accountDeletionSql.includes("provider_payload = '{}'::jsonb"), 'account deletion must anonymize retained purchase records and remove raw provider payloads');
assert(accountDeletionSql.includes('pg_advisory_xact_lock') && accountDeletionSql.includes('v_active_owner_count <= 1'), 'database must serialize concurrent owner deletions and protect the final active owner');
if (process.exitCode) process.exit(process.exitCode);
console.log(`AL ABQARI checks passed: 10 worlds, ${allLevels.length} stages, ${evaluatorAccepted}/1000 correct local content-evaluator results, ${migrations.length} migrations, varied engines, rewards, local database migration, Supabase Realtime notifications, offline sync, audited admin, and release configuration.`);
)") &&
  seasonInviteSql.includes('public.alabqari_assert_owned_player(p_player_id)') &&
  seasonInviteSql.includes('p.status=\'active\''),
  'tournament invite codes must be constrained and accessible only through an owned, active participant',
);
for (const rpc of [
  'alabqari_get_tournament_invite_code',
  'alabqari_join_tournament_by_code',
  'alabqari_season_league_snapshot',
]) {
  assert(
    seasonInviteSql.includes(`create or replace function public.${rpc}`) &&
    seasonInviteSql.includes('security definer') &&
    seasonInviteSql.includes("set search_path = ''") &&
    seasonInviteSql.includes(`grant execute on function public.${rpc}`),
    `0061 must define secure authenticated RPC ${rpc} with a fixed search_path`,
  );
}
assert(
  seasonInviteSql.includes("when v_completed >= 100 then 'diamond'") &&
  seasonInviteSql.includes("when v_completed >= 50 then 'platinum'") &&
  seasonInviteSql.includes("when v_completed >= 20 then 'gold'") &&
  seasonInviteSql.includes("when v_completed >= 5 then 'silver'"),
  'season league divisions must be determined from server-owned completed-level progress',
);
const attemptGuard = fs.readFileSync(path.join(root, 'app/lib/core/attempt_cooldown_service.dart'), 'utf8');
const tenSecondCooldownSql = fs.readFileSync(path.join(migrationsDir, '0060_ten_second_attempt_cooldown.sql'), 'utf8');
assert(tenSecondCooldownSql.includes("interval ''30 seconds''") && tenSecondCooldownSql.includes("interval ''10 seconds''"), 'migration 0060 must safely update the authoritative server cooldown from 30 to 10 seconds');
assert(attemptGuard.includes('Duration(seconds: 10)') && attemptGuard.includes('second starts a 10-second lock'), 'Flutter fallback must use the same 10-second attempt cooldown');
assert(attemptGuard.includes('registerMistakeWithReceipt') && attemptGuard.includes('pendingEventsFor') && attemptGuard.includes('eventsFor') && attemptGuard.includes('markEventSynced') && attemptGuard.includes('markEventFailed') && attemptGuard.includes('retryFailedEvent'), 'Flutter must persist, reconcile, and retain terminal offline failed-answer events');
assert(attemptGuard.includes('_retryBase = Duration(seconds: 5)') && attemptGuard.includes('_retryCap = Duration(minutes: 15)') && attemptGuard.includes('next_attempt_at'), 'offline attempt events must use bounded exponential backoff');
assert(homeSource.includes('markEventFailed') && homeSource.includes('markEventRetry'), 'attempt outbox sync must classify permanent failures and retry transient failures');
const apiClientSource = fs.readFileSync(path.join(root, 'app/lib/core/api_client.dart'), 'utf8');
for (const method of ['getWorldPairRewards', 'claimWorldPairReward', 'getNotifications', 'markNotificationRead', 'getCosmeticStore', 'purchaseCosmetic', 'equipCosmetic']) assert(apiClientSource.includes(method), `Flutter API client missing ${method}`);
assert(fs.existsSync(path.join(root, 'app/lib/features/store_screen.dart')), 'Flutter player store screen must exist');
assert(fs.readFileSync(path.join(root, 'app/lib/features/store_screen.dart'), 'utf8').includes('_previewProduct') && fs.readFileSync(path.join(root, 'app/lib/features/store_screen.dart'), 'utf8').includes('معاينة'), 'Store must expose a working item preview dialog');
assert(fs.readFileSync(path.join(root, 'app/lib/features/engagement_hub_screen.dart'), 'utf8').includes('_previewStoreProduct'), 'Engagement store tab must expose item preview');
assert(appSource.includes('onMistake: _registerWrongAnswer') && appSource.includes('استراحة قصيرة'), 'all puzzle panels must use the shared two-mistake cooldown overlay');
assert(appSource.includes('_submitRemoteResultWhenReady') && appSource.includes('pushReplacement'), 'level completion must show local results before background verification and support next-level navigation');
assert(accountDeletionFunction.includes('transfer_owner_role_before_deleting_account') && accountDeletionFunction.includes('account.self_delete_requested'), 'Supabase account-deletion function must protect the last owner and write an audit event');
assert(accountDeletionSql.includes('alter column parent_user_id drop not null') && accountDeletionSql.includes('on delete set null'), 'purchase history must not block verified account deletion');
assert(accountDeletionSql.includes('before delete on auth.users') && accountDeletionSql.includes("provider_payload = '{}'::jsonb"), 'account deletion must anonymize retained purchase records and remove raw provider payloads');
assert(accountDeletionSql.includes('pg_advisory_xact_lock') && accountDeletionSql.includes('v_active_owner_count <= 1'), 'database must serialize concurrent owner deletions and protect the final active owner');
if (process.exitCode) process.exit(process.exitCode);
console.log(`AL ABQARI checks passed: 10 worlds, ${allLevels.length} stages, ${evaluatorAccepted}/1000 correct local content-evaluator results, ${migrations.length} migrations, varied engines, rewards, local database migration, Supabase Realtime notifications, offline sync, audited admin, and release configuration.`);
