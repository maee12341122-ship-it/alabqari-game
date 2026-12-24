import test from 'node:test';
import assert from 'node:assert/strict';
import { evaluateLevel, normalizeAnswer } from '../src/evaluate.js';

test('normalizes Arabic and Western digits consistently', () => {
  assert.equal(normalizeAnswer(' ١٢٣ '), '123');
  assert.equal(normalizeAnswer('أَسْد'), 'اسد');
});

test('evaluates arithmetic/logic choice answers and derives score server-side', () => {
  const result = evaluateLevel({ kind: 'choice', answer: '١٠' }, { answer: '10' }, 12);
  assert.equal(result.accepted, true);
  assert.equal(result.stars, 3);
  assert.equal(result.score, 940);
  assert.equal(result.coinReward, 11);
});

test('rejects incorrect answer', () => {
  const result = evaluateLevel({ kind: 'choice', answer: '10' }, { answer: '9' }, 5);
  assert.deepEqual(result, { accepted: false, reason: 'incorrect_answer' });
});

test('evaluates Arabic word answer with letter normalization', () => {
  const result = evaluateLevel({ kind: 'word', answer: 'أسد' }, { answer: 'اسد' }, 30);
  assert.equal(result.accepted, true);
  assert.equal(result.stars, 2);
});

test('memory result must report all published pairs and bounded mistakes', () => {
  assert.equal(evaluateLevel({ kind: 'memory', pairs: ['🐶', '🐱'] }, { matchedPairs: 2, mistakes: 0 }, 50).stars, 3);
  assert.equal(evaluateLevel({ kind: 'memory', pairs: ['🐶', '🐱'] }, { matchedPairs: 1, mistakes: 0 }, 50).accepted, false);
  assert.equal(evaluateLevel({ kind: 'memory', pairs: ['🐶'] }, { matchedPairs: 1, mistakes: -1 }, 50).accepted, false);
});
