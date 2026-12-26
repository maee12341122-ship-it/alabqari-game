import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { evaluateLevel, normalizeAnswer, rotateSpatialCells, resolvePatternAnswer } from '../src/evaluate.js';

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


test('evaluates matching puzzles only when every unique pair is correct', () => {
  const content = {
    kind: 'matching',
    pairs: [
      { left: 'اليمن', right: 'صنعاء' },
      { left: 'مصر', right: 'القاهرة' },
      { left: 'اليابان', right: 'طوكيو' },
    ],
  };
  const result = evaluateLevel(content, {
    matches: [
      { left: 'اليابان', right: 'طوكيو' },
      { left: 'اليمن', right: 'صنعاء' },
      { left: 'مصر', right: 'القاهرة' },
    ],
    mistakes: 1,
  }, 18);
  assert.equal(result.accepted, true);
  assert.equal(result.stars, 2);
  assert.equal(result.score, 570);
  assert.equal(result.coinReward, 9);
});

test('rejects incorrect, incomplete, duplicate and malformed matching submissions', () => {
  const content = {
    kind: 'matching',
    pairs: [
      { left: 'A', right: '1' },
      { left: 'B', right: '2' },
      { left: 'C', right: '3' },
    ],
  };
  assert.deepEqual(evaluateLevel(content, {
    matches: [{ left: 'A', right: '2' }, { left: 'B', right: '1' }, { left: 'C', right: '3' }],
    mistakes: 0,
  }, 10), { accepted: false, reason: 'incorrect_answer' });
  assert.deepEqual(evaluateLevel(content, {
    matches: [{ left: 'A', right: '1' }, { left: 'B', right: '2' }], mistakes: 0,
  }, 10), { accepted: false, reason: 'invalid_matching_result' });
  assert.deepEqual(evaluateLevel(content, {
    matches: [{ left: 'A', right: '1' }, { left: 'A', right: '2' }, { left: 'C', right: '3' }], mistakes: 0,
  }, 10), { accepted: false, reason: 'invalid_matching_result' });
  assert.deepEqual(evaluateLevel({ ...content, pairs: [{ left: 'A', right: '1' }, { left: 'A', right: '2' }, { left: 'C', right: '3' }] }, {
    matches: [{ left: 'A', right: '1' }, { left: 'A', right: '2' }, { left: 'C', right: '3' }], mistakes: 0,
  }, 10), { accepted: false, reason: 'invalid_matching_content' });
});


test('arithmetic engine evaluates precedence and parentheses with Arabic numerals', () => {
  const result = evaluateLevel({ kind: 'arithmetic', expression: '12 + 5 * 2', answer: '22' }, { answer: '٢٢' }, 12);
  assert.equal(result.accepted, true);
  assert.equal(result.stars, 3);
  assert.equal(result.score, 940);
  assert.equal(result.coinReward, 11);
});

test('arithmetic engine handles nested expressions and decimal answers', () => {
  assert.equal(evaluateLevel({ kind: 'arithmetic', expression: '(7 - 2) / 2', answer: '2.5' }, { answer: '٢٫٥' }, 30).accepted, true);
  assert.equal(evaluateLevel({ kind: 'arithmetic', expression: '-(3 + 4)', answer: '-7' }, { answer: '-7' }, 10).accepted, true);
});

test('arithmetic engine rejects incorrect answers and unsafe expressions', () => {
  assert.deepEqual(evaluateLevel({ kind: 'arithmetic', expression: '12 + 5 * 2', answer: '22' }, { answer: '32' }, 10), {
    accepted: false,
    reason: 'incorrect_answer',
  });
  assert.deepEqual(evaluateLevel({ kind: 'arithmetic', expression: '10 / 0', answer: '0' }, { answer: '0' }, 10), {
    accepted: false,
    reason: 'invalid_arithmetic_content',
  });
  assert.deepEqual(evaluateLevel({ kind: 'arithmetic', expression: '2 ** 8', answer: '256' }, { answer: '256' }, 10), {
    accepted: false,
    reason: 'invalid_arithmetic_content',
  });
  assert.deepEqual(evaluateLevel({ kind: 'arithmetic', expression: '5 + 5', answer: '11' }, { answer: '10' }, 10), {
    accepted: false,
    reason: 'invalid_arithmetic_content',
  });
  assert.deepEqual(evaluateLevel({ kind: 'arithmetic', expression: '5 + 5', answer: '10' }, { answer: '5 + 5' }, 10), {
    accepted: false,
    reason: 'invalid_arithmetic_answer',
  });
});


test('spatial engine rotates grid cells clockwise and accepts the matching option', () => {
  const source = [0, 1, 3, 7];
  const content = {
    kind: 'spatial',
    grid_size: 3,
    source_cells: source,
    rotation_steps: 1,
    options: [
      { key: 'أ', cells: [0, 1, 3, 7] },
      { key: 'ب', cells: [1, 5, 7, 8] },
      { key: 'ج', cells: [1, 2, 3, 5] },
      { key: 'د', cells: [3, 5, 6, 7] },
    ],
    answer: 'ج',
  };
  assert.deepEqual(rotateSpatialCells(source, 3, 1), [1, 2, 3, 5]);
  const result = evaluateLevel(content, { answer: 'ج' }, 12);
  assert.equal(result.accepted, true);
  assert.equal(result.stars, 3);
  assert.equal(result.score, 940);
  assert.equal(result.coinReward, 11);
});

test('spatial engine rejects wrong choices, duplicate cells and false declared rotations', () => {
  const content = {
    kind: 'spatial', grid_size: 3, source_cells: [0, 1, 3, 7], rotation_steps: 1,
    options: [
      { key: 'أ', cells: [0, 1, 3, 7] },
      { key: 'ب', cells: [1, 5, 7, 8] },
      { key: 'ج', cells: [1, 2, 3, 5] },
      { key: 'د', cells: [3, 5, 6, 7] },
    ], answer: 'ج',
  };
  assert.deepEqual(evaluateLevel(content, { answer: 'أ' }, 10), {
    accepted: false, reason: 'incorrect_answer',
  });
  assert.deepEqual(evaluateLevel({ ...content, source_cells: [0, 0, 3, 7] }, { answer: 'ج' }, 10), {
    accepted: false, reason: 'invalid_spatial_content',
  });
  assert.deepEqual(evaluateLevel({ ...content, answer: 'ب' }, { answer: 'ب' }, 10), {
    accepted: false, reason: 'invalid_spatial_content',
  });
  assert.deepEqual(evaluateLevel(content, { answer: 'غير موجود' }, 10), {
    accepted: false, reason: 'invalid_spatial_result',
  });
});


test('all ten published spatial stages pass the same server-side rotation evaluator', () => {
  const catalog = JSON.parse(readFileSync(new URL('../../app/assets/content/levels.json', import.meta.url), 'utf8'));
  const logic = catalog.worlds.find((world) => world.slug === 'logic');
  const stages = logic.levels.filter((level) => level.content.kind === 'spatial');
  assert.equal(stages.length, 10);
  for (const stage of stages) {
    const result = evaluateLevel(stage.content, { answer: stage.content.answer }, 30);
    assert.equal(result.accepted, true, `logic level ${stage.level_number}`);
  }
});


test('deduction engine validates syllogism, transitive, conditional and elimination conclusions', () => {
  const syllogism = {
    kind: 'deduction', premises: ['كل الطيور لها أجنحة.', 'العصفور طائر.'],
    question_ar: 'ما النتيجة؟',
    deduction: { type: 'syllogism', rule: { subject: 'الطيور', predicate: 'له أجنحة' }, fact: { entity: 'العصفور', category: 'الطيور' } },
    options: [{ key: 'أ', text: 'العصفور يسبح' }, { key: 'ب', text: 'العصفور له أجنحة' }, { key: 'ج', text: 'كل الطيور تعيش في الماء' }], answer: 'ب',
  };
  assert.equal(evaluateLevel(syllogism, { answer: 'ب' }, 12).accepted, true);

  const transitive = {
    kind: 'deduction', premises: ['أ قبل ب.', 'ب قبل ج.'], question_ar: 'ما العلاقة؟',
    deduction: { type: 'transitive', relation: 'يسبق', chain: ['أ', 'ب', 'ج'], facts: [{ left: 'أ', right: 'ب', relation: 'يسبق' }, { left: 'ب', right: 'ج', relation: 'يسبق' }] },
    options: [{ key: 'أ', text: 'ج يسبق أ' }, { key: 'ب', text: 'أ يسبق ج' }, { key: 'ج', text: 'ب يسبق أ' }], answer: 'ب',
  };
  assert.equal(evaluateLevel(transitive, { answer: 'ب' }, 12).accepted, true);

  const conditional = {
    kind: 'deduction', premises: ['إذا حضر فاز.', 'حضر اليوم.'], question_ar: 'ما النتيجة؟',
    deduction: { type: 'conditional', condition: 'حضر اليوم', observed: 'حضر اليوم', consequence: 'يفوز اليوم' },
    options: [{ key: 'أ', text: 'يفوز اليوم' }, { key: 'ب', text: 'لم يحضر' }, { key: 'ج', text: 'لا توجد نتيجة' }], answer: 'أ',
  };
  assert.equal(evaluateLevel(conditional, { answer: 'أ' }, 12).accepted, true);

  const elimination = {
    kind: 'deduction', premises: ['ليس أ.', 'ليس ج.'], question_ar: 'ما المتبقي؟',
    deduction: { type: 'elimination', candidates: ['أ', 'ب', 'ج'], excluded: ['أ', 'ج'] },
    options: [{ key: 'أ', text: 'أ' }, { key: 'ب', text: 'ب' }, { key: 'ج', text: 'ج' }], answer: 'ب',
  };
  assert.equal(evaluateLevel(elimination, { answer: 'ب' }, 12).accepted, true);
});

test('deduction engine rejects inconsistent premises, ambiguous options and wrong answers', () => {
  const content = {
    kind: 'deduction', premises: ['كل الطيور تطير.', 'العصفور طائر.'], question_ar: 'ما النتيجة؟',
    deduction: { type: 'syllogism', rule: { subject: 'الطيور', predicate: 'يطير' }, fact: { entity: 'العصفور', category: 'الطيور' } },
    options: [{ key: 'أ', text: 'العصفور يطير' }, { key: 'ب', text: 'العصفور يسبح' }, { key: 'ج', text: 'العصفور لا يتحرك' }], answer: 'أ',
  };
  assert.deepEqual(evaluateLevel(content, { answer: 'ب' }, 10), { accepted: false, reason: 'incorrect_answer' });
  assert.deepEqual(evaluateLevel({ ...content, deduction: { ...content.deduction, fact: { entity: 'العصفور', category: 'الأسماك' } } }, { answer: 'أ' }, 10), { accepted: false, reason: 'invalid_deduction_content' });
  assert.deepEqual(evaluateLevel({ ...content, options: [...content.options, { key: 'د', text: 'العصفور يطير' }] }, { answer: 'أ' }, 10), { accepted: false, reason: 'invalid_deduction_content' });
  assert.deepEqual(evaluateLevel(content, { answer: 'غير موجود' }, 10), { accepted: false, reason: 'invalid_deduction_result' });
});

test('all ten published deduction stages pass their structured server-side inference evaluator', () => {
  const catalog = JSON.parse(readFileSync(new URL('../../app/assets/content/levels.json', import.meta.url), 'utf8'));
  const logic = catalog.worlds.find((world) => world.slug === 'logic');
  const stages = logic.levels.filter((level) => level.content.kind === 'deduction');
  assert.equal(stages.length, 10);
  assert.deepEqual(stages.map((level) => level.level_number), Array.from({ length: 10 }, (_, index) => index + 81));
  for (const stage of stages) {
    const result = evaluateLevel(stage.content, { answer: stage.content.answer }, 30);
    assert.equal(result.accepted, true, `logic level ${stage.level_number}`);
  }
});


test('derives pattern-discovery answers from every cell in a cyclic grid', () => {
  const catalog = JSON.parse(readFileSync(new URL('../../app/assets/content/levels.json', import.meta.url), 'utf8'));
  const logic = catalog.worlds.find((world) => world.slug === 'logic');
  const stages = logic.levels.filter((level) => level.content.kind === 'pattern');
  assert.equal(stages.length, 10);
  assert.deepEqual(stages.map((level) => level.level_number), Array.from({ length: 10 }, (_, index) => index + 91));
  for (const level of stages) {
    assert.equal(resolvePatternAnswer(level.content), level.content.answer, `level ${level.level_number}`);
    const result = evaluateLevel(level.content, { answer: level.content.answer }, 15);
    assert.equal(result.accepted, true, `level ${level.level_number}`);
  }
});

test('rejects incorrect pattern answers and content that breaks the grid rule', () => {
  const content = {
    kind: 'pattern', grid_size: 3, symbols: ['●', '■', '▲'],
    grid: [['●', '■', '▲'], ['■', '▲', '●'], ['▲', '●', null]],
    missing: { row: 2, column: 2 }, row_step: 1, column_step: 1, offset: 0,
    options: ['●', '■', '▲', '◆'], answer: '■',
  };
  assert.deepEqual(evaluateLevel(content, { answer: '●' }, 10), { accepted: false, reason: 'incorrect_answer' });
  assert.equal(evaluateLevel(content, { answer: '■' }, 10).accepted, true);
  const brokenGrid = structuredClone(content);
  brokenGrid.grid[0][1] = '▲';
  assert.deepEqual(evaluateLevel(brokenGrid, { answer: '■' }, 10), { accepted: false, reason: 'invalid_pattern_content' });
  const invalidStep = structuredClone(content);
  invalidStep.column_step = 3;
  assert.deepEqual(evaluateLevel(invalidStep, { answer: '■' }, 10), { accepted: false, reason: 'invalid_pattern_content' });
});

test('all 100 focus-world memory stages pass the shared server evaluator', () => {
  const catalog = JSON.parse(readFileSync(new URL('../../app/assets/content/levels.json', import.meta.url), 'utf8'));
  const focus = catalog.worlds.find((world) => world.slug === 'focus');
  assert.ok(focus);
  assert.equal(focus.mode_key, 'focus');
  assert.equal(focus.levels.length, 100);
  assert.deepEqual(focus.levels.map((level) => level.level_number), Array.from({ length: 100 }, (_, index) => index + 1));
  for (const level of focus.levels) {
    const pairCount = level.content.pairs.length;
    const result = evaluateLevel(level.content, { matchedPairs: pairCount, mistakes: 0 }, 45);
    assert.equal(result.accepted, true, `focus level ${level.level_number}`);
    assert.equal(result.score, pairCount * 100, `focus score ${level.level_number}`);
    assert.equal(result.stars, 3, `focus stars ${level.level_number}`);
    const incomplete = evaluateLevel(level.content, { matchedPairs: pairCount - 1, mistakes: 0 }, 45);
    assert.deepEqual(incomplete, { accepted: false, reason: 'incorrect_answer' }, `focus incomplete ${level.level_number}`);
  }
});



test('knowledge world questions use the existing server-validated choice engine', () => {
  const catalog = JSON.parse(readFileSync(new URL('../../app/assets/content/levels.json', import.meta.url), 'utf8'));
  const world = catalog.worlds.find((item) => item.slug === 'knowledge');
  assert.ok(world);
  assert.equal(world.levels.length, 100);
  for (const level of world.levels) {
    const content = level.content;
    assert.equal(content.kind, 'choice');
    assert.equal(content.options.length, 4);
    assert.equal(new Set(content.options).size, 4);
    assert.ok(content.options.includes(content.answer));
    assert.equal(evaluateLevel(content, { answer: content.answer }, 12).accepted, true);
    const wrong = content.options.find((option) => option !== content.answer);
    assert.equal(evaluateLevel(content, { answer: wrong }, 12).accepted, false);
  }
});


test('all vocabulary-world word stages pass the existing server evaluator', () => {
  const catalog = JSON.parse(readFileSync(new URL('../../app/assets/content/levels.json', import.meta.url), 'utf8'));
  const world = catalog.worlds.find((item) => item.slug === 'vocabulary');
  assert.ok(world);
  assert.equal(world.mode_key, 'vocabulary');
  assert.equal(world.levels.length, 100);
  const answers = new Set();
  for (const level of world.levels) {
    const content = level.content;
    assert.equal(content.kind, 'word');
    assert.ok(content.letters.every((letter) => typeof letter === 'string' && [...letter].length === 1));
    assert.equal([...content.letters].sort().join(''), [...content.answer].sort().join(''));
    assert.ok(!answers.has(content.answer), `duplicate answer at ${level.level_number}`);
    answers.add(content.answer);
    assert.equal(evaluateLevel(content, { answer: content.answer }, 18).accepted, true, `correct answer at ${level.level_number}`);
    const wrong = `${content.answer}x`;
    assert.equal(evaluateLevel(content, { answer: wrong }, 18).accepted, false, `wrong answer at ${level.level_number}`);
  }
  assert.equal(answers.size, 100);
});

test('maze engine accepts the server-computed route and derives rewards', async () => {
  const { resolveMazeSolution } = await import('../src/evaluate.js');
  const size = 5;
  const content = {
    kind: 'maze', grid_size: size, start_cell: 0, goal_cell: 24,
    blocked_edges: [],
    solution: [0, 1, 2, 3, 4, 9, 14, 19, 24],
  };
  const result = evaluateLevel(content, { path: content.solution }, 14);
  assert.equal(resolveMazeSolution(content).length, content.solution.length);
  assert.equal(result.accepted, true);
  assert.equal(result.stars, 3);
});

test('maze engine rejects paths crossing a wall, revisiting cells or missing the exit', async () => {
  const content = {
    kind: 'maze', grid_size: 5, start_cell: 0, goal_cell: 24,
    blocked_edges: [[0, 1]],
    solution: [0, 5, 6, 7, 8, 9, 14, 19, 24],
  };
  assert.deepEqual(evaluateLevel(content, { path: [0, 1, 2, 3, 4, 9, 14, 19, 24] }, 20), {
    accepted: false, reason: 'invalid_maze_result',
  });
  assert.deepEqual(evaluateLevel(content, { path: [0, 5, 6, 5, 10, 15, 20, 21, 22, 23, 24] }, 20), {
    accepted: false, reason: 'invalid_maze_result',
  });
  assert.deepEqual(evaluateLevel(content, { path: [0, 5, 6, 7] }, 20), {
    accepted: false, reason: 'invalid_maze_result',
  });
});

