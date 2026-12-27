import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { evaluateLevel } from '../src/evaluate.js';

const catalog = JSON.parse(readFileSync(new URL('../../app/assets/content/levels.json', import.meta.url), 'utf8'));
const levels = catalog.worlds.flatMap((world) => world.levels.map((level) => ({ ...level, worldSlug: world.slug })));

function correctSubmission(content) {
  switch (content.kind) {
    case 'memory':
      return { matchedPairs: content.pairs.length, mistakes: 0 };
    case 'matching':
      return { matches: content.pairs.map((pair) => ({ left: pair.left, right: pair.right })), mistakes: 0 };
    case 'ordering':
      return { order: [...content.answer] };
    case 'spot_difference':
      return { differences: [...content.difference_indices], mistakes: 0 };
    case 'code_breaker':
      return { code: content.answer, mistakes: 0 };
    case 'maze':
      return { path: [...content.solution] };
    default:
      return { answer: Array.isArray(content.answer) ? content.answer.join('') : content.answer };
  }
}

test('the final release has ten unique worlds and exactly 100 stages in each', () => {
  assert.equal(catalog.worlds.length, 10);
  assert.equal(new Set(catalog.worlds.map((world) => world.slug)).size, 10);
  assert.equal(levels.length, 1000);
  for (const world of catalog.worlds) {
    assert.equal(world.levels.length, 100, `${world.slug} stage count`);
    assert.deepEqual(
      world.levels.map((level) => level.level_number).sort((a, b) => a - b),
      Array.from({ length: 100 }, (_, index) => index + 1),
      `${world.slug} numbering`,
    );
    assert.equal(new Set(world.levels.map((level) => level.id)).size, 100, `${world.slug} IDs`);
  }
});

test('each world has 100 distinct content payloads with matching world and level metadata', () => {
  for (const world of catalog.worlds) {
    const signatures = new Set();
    for (const level of world.levels) {
      signatures.add(JSON.stringify(level.content));
      assert.equal(level.content.world_slug, world.slug, `${world.slug}/${level.level_number} world metadata`);
      assert.equal(level.content.level_number, level.level_number, `${world.slug}/${level.level_number} level metadata`);
    }
    assert.equal(signatures.size, 100, `${world.slug} must not repeat puzzle payloads`);
  }
});

test('all 1,000 bundled stages are accepted by the same server evaluator used online', () => {
  const failures = [];
  for (const level of levels) {
    const result = evaluateLevel(level.content, correctSubmission(level.content), 15);
    if (result.accepted !== true) failures.push(`${level.worldSlug}/${level.level_number}:${level.content.kind}:${result.reason}`);
  }
  assert.deepEqual(failures, []);
});

test('all ten worlds mix the eleven puzzle engines without adjacent repetition', () => {
  const expectedEngines = ['memory', 'choice', 'word', 'sequence', 'ordering', 'matching', 'arithmetic', 'spot_difference', 'code_breaker', 'deduction', 'pattern'];
  for (const world of catalog.worlds) {
    const ordered = [...world.levels].sort((a, b) => a.level_number - b.level_number);
    const kinds = ordered.map((level) => level.content.kind);
    assert.equal(new Set(kinds).size, expectedEngines.length, `${world.slug} engine variety`);
    for (const kind of expectedEngines) assert.ok(kinds.includes(kind), `${world.slug} missing ${kind}`);
    for (let index = 1; index < kinds.length; index++) assert.notEqual(kinds[index], kinds[index - 1], `${world.slug} repeated ${kinds[index]} at ${ordered[index].level_number}`);
  }
  assert.equal(catalog.worlds.find((item) => item.slug === 'maze').mode_key, 'maze');
  assert.equal(catalog.worlds.find((item) => item.slug === 'classification').mode_key, 'matching');
  assert.equal(catalog.worlds.find((item) => item.slug === 'adventure').mode_key, 'ordering');
});

test('all additions in the completed catalog carry their own three-stage local hint set', () => {
  const added = levels.filter((level) =>
    (level.worldSlug === 'memory' && level.level_number > 30) ||
    (level.worldSlug === 'math' && level.level_number > 40) ||
    (level.worldSlug === 'words' && level.level_number > 40) ||
    ['maze', 'classification', 'adventure'].includes(level.worldSlug));
  assert.equal(added.length, 490);
  for (const level of added) {
    const hints = level.content.hints;
    assert.ok(Array.isArray(hints) && hints.length === 3, `${level.worldSlug}/${level.level_number} hints`);
    assert.ok(hints.every((hint) => typeof hint === 'string' && hint.trim()), `${level.worldSlug}/${level.level_number} hint text`);
  }
});
