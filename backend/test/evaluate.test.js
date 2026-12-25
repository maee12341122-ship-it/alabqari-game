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


test('evaluates sequence puzzles with Arabic digits and server-derived rewards', () => {
  const content = {
    kind: 'sequence',
    sequence: ['٣', '٦', '٩', '١٢'],
    options: ['١٤', '١٥', '١٦', '١٨'],
    answer: '١٥',
  };
  const result = evaluateLevel(content, { answer: '15' }, 12);
  assert.equal(result.accepted, true);
  assert.equal(result.stars, 3);
  assert.equal(result.score, 940);
  assert.equal(result.coinReward, 11);
});

test('rejects incorrect and malformed sequence puzzle submissions', () => {
  const content = { kind: 'sequence', sequence: ['1', '2', '3'], options: ['4', '5', '6'], answer: '4' };
  assert.deepEqual(evaluateLevel(content, { answer: '5' }, 10), { accepted: false, reason: 'incorrect_answer' });
  assert.deepEqual(evaluateLevel({ ...content, options: ['4', '4', '6'] }, { answer: '4' }, 10), {
    accepted: false,
    reason: 'invalid_sequence_content',
  });
});


test('evaluates ordering puzzles and derives rewards on the server', () => {
  const content = {
    kind: 'ordering',
    items: ['٣', '١', '٢', '٤'],
    answer: ['١', '٢', '٣', '٤'],
  };
  const result = evaluateLevel(content, { order: ['١', '٢', '٣', '٤'] }, 12);
  assert.equal(result.accepted, true);
  assert.equal(result.stars, 3);
  assert.equal(result.score, 940);
  assert.equal(result.coinReward, 11);
});

test('rejects wrong, incomplete and malformed ordering submissions', () => {
  const content = { kind: 'ordering', items: ['A', 'B', 'C'], answer: ['A', 'B', 'C'] };
  assert.deepEqual(evaluateLevel(content, { order: ['B', 'A', 'C'] }, 10), {
    accepted: false,
    reason: 'incorrect_answer',
  });
  assert.deepEqual(evaluateLevel(content, { order: ['A', 'C'] }, 10), {
    accepted: false,
    reason: 'invalid_ordering_result',
  });
  assert.deepEqual(evaluateLevel({ ...content, answer: ['A', 'A', 'C'] }, { order: ['A', 'A', 'C'] }, 10), {
    accepted: false,
    reason: 'invalid_ordering_content',
  });
});
