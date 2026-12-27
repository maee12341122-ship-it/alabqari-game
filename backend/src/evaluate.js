const ARABIC_DIGITS = Object.freeze({
  '٠': '0', '١': '1', '٢': '2', '٣': '3', '٤': '4',
  '٥': '5', '٦': '6', '٧': '7', '٨': '8', '٩': '9',
  '۰': '0', '۱': '1', '۲': '2', '۳': '3', '۴': '4',
  '۵': '5', '۶': '6', '۷': '7', '۸': '8', '۹': '9',
});

export function normalizeAnswer(value) {
  return String(value ?? '')
    .replace(/[٠-٩۰-۹]/g, (digit) => ARABIC_DIGITS[digit] ?? digit)
    .replace(/[\u064B-\u065F\u0670\u0640]/g, '')
    .replace(/[أإآ]/g, 'ا')
    .replace(/ى/g, 'ي')
    .replace(/\s+/g, '')
    .trim()
    .toLowerCase();
}

export function evaluateArithmeticExpression(expression) {
  if (typeof expression !== 'string' || expression.length === 0 || expression.length > 100) {
    return { valid: false, value: null };
  }
  const compact = expression.replace(/\s+/g, '');
  const tokens = expression.match(/\d+(?:\.\d+)?|[()+\-*/]/g) ?? [];
  if (tokens.length === 0 || tokens.length > 63 || tokens.join('') !== compact) {
    return { valid: false, value: null };
  }

  let index = 0;
  const peek = () => tokens[index];
  const parsePrimary = () => {
    if (peek() === '(') {
      index++;
      const value = parseExpression();
      if (peek() !== ')') throw new Error('missing_closing_parenthesis');
      index++;
      return value;
    }
    const token = peek();
    if (typeof token !== 'string' || !/^\d+(?:\.\d+)?$/.test(token)) {
      throw new Error('number_expected');
    }
    index++;
    const value = Number(token);
    if (!Number.isFinite(value) || Math.abs(value) > 1_000_000_000) {
      throw new Error('number_out_of_range');
    }
    return value;
  };
  const parseUnary = () => {
    if (peek() === '+') { index++; return parseUnary(); }
    if (peek() === '-') { index++; return -parseUnary(); }
    return parsePrimary();
  };
  const parseTerm = () => {
    let value = parseUnary();
    while (peek() === '*' || peek() === '/') {
      const operator = tokens[index++];
      const right = parseUnary();
      if (operator === '/' && Math.abs(right) < Number.EPSILON) {
        throw new Error('division_by_zero');
      }
      value = operator === '*' ? value * right : value / right;
    }
    return value;
  };
  const parseExpression = () => {
    let value = parseTerm();
    while (peek() === '+' || peek() === '-') {
      const operator = tokens[index++];
      const right = parseTerm();
      value = operator === '+' ? value + right : value - right;
    }
    return value;
  };

  try {
    const value = parseExpression();
    if (index !== tokens.length || !Number.isFinite(value) || Math.abs(value) > 1_000_000_000) {
      return { valid: false, value: null };
    }
    return { valid: true, value };
  } catch {
    return { valid: false, value: null };
  }
}

function normalizeNumericAnswer(value) {
  const normalized = normalizeAnswer(value).replace(/٫/g, '.').replace(/٬/g, '');
  if (!/^-?(?:\d+(?:\.\d*)?|\.\d+)$/.test(normalized)) return null;
  const number = Number(normalized);
  return Number.isFinite(number) && Math.abs(number) <= 1_000_000_000 ? number : null;
}


export function rotateSpatialCells(cells, gridSize, rotationSteps) {
  let rotated = [...cells];
  for (let turn = 0; turn < rotationSteps; turn++) {
    rotated = rotated.map((cell) => {
      const row = Math.floor(cell / gridSize);
      const column = cell % gridSize;
      return column * gridSize + (gridSize - 1 - row);
    });
  }
  return rotated.sort((a, b) => a - b);
}

function sameSpatialCells(left, right) {
  return left.length === right.length &&
    [...left].sort((a, b) => a - b).every((cell, index) => cell === [...right].sort((a, b) => a - b)[index]);
}

export function resolveDeductionConclusion(content) {
  if (!content || typeof content !== 'object' || content.kind !== 'deduction') return null;
  const premises = content.premises;
  const options = content.options;
  if (!Array.isArray(premises) || premises.length < 2 || premises.length > 4 ||
      premises.some((item) => typeof item !== 'string' || !item.trim() || item.length > 220) ||
      typeof content.question_ar !== 'string' || !content.question_ar.trim() ||
      !Array.isArray(options) || options.length < 3 || options.length > 5 ||
      options.some((option) => !option || typeof option !== 'object' ||
        typeof option.key !== 'string' || option.key.trim().length !== 1 ||
        typeof option.text !== 'string' || !option.text.trim() || option.text.length > 180) ||
      new Set(options.map((option) => option.key)).size !== options.length ||
      new Set(options.map((option) => normalizeAnswer(option.text))).size !== options.length ||
      typeof content.answer !== 'string') return null;

  const data = content.deduction;
  if (!data || typeof data !== 'object') return null;
  let conclusion = null;
  const validTerm = (value) => typeof value === 'string' && value.trim().length > 0 && value.length <= 100;

  if (data.type === 'syllogism') {
    const rule = data.rule;
    const fact = data.fact;
    if (!rule || !fact || !validTerm(rule.subject) || !validTerm(rule.predicate) ||
        !validTerm(fact.entity) || !validTerm(fact.category) || fact.category !== rule.subject) return null;
    conclusion = `${fact.entity} ${rule.predicate}`;
  } else if (data.type === 'transitive') {
    const chain = data.chain;
    const facts = data.facts;
    if (!validTerm(data.relation) || !Array.isArray(chain) || chain.length !== 3 ||
        chain.some((item) => !validTerm(item)) || new Set(chain).size !== 3 ||
        !Array.isArray(facts) || facts.length !== 2 ||
        facts.some((fact) => !fact || typeof fact !== 'object' ||
          !validTerm(fact.left) || !validTerm(fact.right) || fact.relation !== data.relation) ||
        facts[0].left !== chain[0] || facts[0].right !== chain[1] ||
        facts[1].left !== chain[1] || facts[1].right !== chain[2]) return null;
    conclusion = `${chain[0]} ${data.relation} ${chain[2]}`;
  } else if (data.type === 'conditional') {
    if (!validTerm(data.condition) || !validTerm(data.observed) ||
        !validTerm(data.consequence) || data.condition !== data.observed) return null;
    conclusion = data.consequence;
  } else if (data.type === 'elimination') {
    const candidates = data.candidates;
    const excluded = data.excluded;
    if (!Array.isArray(candidates) || candidates.length < 3 || candidates.length > 6 ||
        candidates.some((item) => !validTerm(item)) || new Set(candidates).size !== candidates.length ||
        !Array.isArray(excluded) || excluded.length !== candidates.length - 1 ||
        excluded.some((item) => !validTerm(item) || !candidates.includes(item)) ||
        new Set(excluded).size !== excluded.length) return null;
    const remaining = candidates.filter((item) => !excluded.includes(item));
    if (remaining.length !== 1) return null;
    conclusion = remaining[0];
  } else {
    return null;
  }

  const matchingOptions = options.filter((option) => normalizeAnswer(option.text) === normalizeAnswer(conclusion));
  if (matchingOptions.length !== 1 || matchingOptions[0].key !== content.answer ||
      !options.some((option) => option.key === content.answer)) return null;
  return conclusion;
}

function greatestCommonDivisor(left, right) {
  let a = Math.abs(left);
  let b = Math.abs(right);
  while (b !== 0) [a, b] = [b, a % b];
  return a;
}


function mazeEdgeKey(a, b) {
  return a < b ? `${a}:${b}` : `${b}:${a}`;
}

export function resolveMazeSolution(content) {
  if (!content || typeof content !== 'object' || content.kind !== 'maze') return null;
  const size = Number(content.grid_size);
  const total = size * size;
  const start = Number(content.start_cell);
  const goal = Number(content.goal_cell);
  if (!Number.isInteger(size) || size < 5 || size > 9 ||
      !Number.isInteger(start) || start < 0 || start >= total ||
      !Number.isInteger(goal) || goal < 0 || goal >= total || start === goal ||
      !Array.isArray(content.blocked_edges) || content.blocked_edges.length > total * 2) return null;

  const blocked = new Set();
  for (const edge of content.blocked_edges) {
    if (!Array.isArray(edge) || edge.length !== 2) return null;
    const [a, b] = edge;
    if (!Number.isInteger(a) || !Number.isInteger(b) || a < 0 || b < 0 || a >= total || b >= total) return null;
    const ar = Math.floor(a / size), ac = a % size;
    const br = Math.floor(b / size), bc = b % size;
    if (Math.abs(ar - br) + Math.abs(ac - bc) !== 1) return null;
    const key = mazeEdgeKey(a, b);
    if (blocked.has(key)) return null;
    blocked.add(key);
  }

  const parent = new Array(total).fill(null);
  const seen = new Set([start]);
  const queue = [start];
  for (let index = 0; index < queue.length; index++) {
    const cell = queue[index];
    if (cell === goal) break;
    const row = Math.floor(cell / size), col = cell % size;
    const neighbours = [];
    if (row > 0) neighbours.push(cell - size);
    if (col < size - 1) neighbours.push(cell + 1);
    if (row < size - 1) neighbours.push(cell + size);
    if (col > 0) neighbours.push(cell - 1);
    for (const next of neighbours) {
      if (seen.has(next) || blocked.has(mazeEdgeKey(cell, next))) continue;
      seen.add(next); parent[next] = cell; queue.push(next);
    }
  }
  if (!seen.has(goal)) return null;
  const path = [];
  for (let cell = goal; cell !== null; cell = parent[cell]) path.push(cell);
  path.reverse();
  if (!Array.isArray(content.solution) || content.solution.length !== path.length ||
      !content.solution.every((cell, index) => cell === path[index])) return null;
  return path;
}

export function resolvePatternAnswer(content) {
  if (!content || typeof content !== 'object' || content.kind !== 'pattern') return null;
  const size = Number(content.grid_size);
  const symbols = content.symbols;
  const missing = content.missing;
  const grid = content.grid;
  const rowStep = Number(content.row_step);
  const columnStep = Number(content.column_step);
  const offset = Number(content.offset);
  const validToken = (value) => typeof value === 'string' && value.trim().length > 0 && value.length <= 20;
  if (!Number.isInteger(size) || size < 3 || size > 4 ||
      !Array.isArray(symbols) || symbols.length !== size ||
      symbols.some((symbol) => !validToken(symbol)) || new Set(symbols).size !== size ||
      !Number.isInteger(rowStep) || rowStep < 1 || rowStep >= size || greatestCommonDivisor(rowStep, size) !== 1 ||
      !Number.isInteger(columnStep) || columnStep < 1 || columnStep >= size || greatestCommonDivisor(columnStep, size) !== 1 ||
      !Number.isInteger(offset) || offset < 0 || offset >= size ||
      !missing || typeof missing !== 'object' ||
      !Number.isInteger(missing.row) || missing.row < 0 || missing.row >= size ||
      !Number.isInteger(missing.column) || missing.column < 0 || missing.column >= size ||
      !Array.isArray(grid) || grid.length !== size || grid.some((row) => !Array.isArray(row) || row.length !== size)) {
    return null;
  }

  for (let row = 0; row < size; row++) {
    for (let column = 0; column < size; column++) {
      const expected = symbols[(row * rowStep + column * columnStep + offset) % size];
      const actual = grid[row][column];
      const isMissing = row === missing.row && column === missing.column;
      if (isMissing ? actual !== null : actual !== expected) return null;
    }
  }
  const options = content.options;
  if (!Array.isArray(options) || options.length < size + 1 || options.length > 6 ||
      options.some((option) => !validToken(option)) || new Set(options).size !== options.length ||
      !symbols.every((symbol) => options.includes(symbol))) return null;
  const answer = symbols[(missing.row * rowStep + missing.column * columnStep + offset) % size];
  if (content.answer !== answer || !options.includes(answer)) return null;
  return answer;
}

export function resolveSpotDifferenceCells(content) {
  if (!content || typeof content !== 'object' || content.kind !== 'spot_difference') return null;
  const size = Number(content.grid_size);
  const total = size * size;
  const reference = content.reference_tiles;
  const target = content.target_tiles;
  const declared = content.difference_indices;
  if (!Number.isInteger(size) || size < 3 || size > 4 ||
      !Array.isArray(reference) || !Array.isArray(target) ||
      reference.length !== total || target.length !== total ||
      reference.some((tile) => typeof tile !== 'string' || !tile.trim() || tile.length > 12) ||
      target.some((tile) => typeof tile !== 'string' || !tile.trim() || tile.length > 12) ||
      !Array.isArray(declared) || declared.length < 2 || declared.length > 4 ||
      declared.some((cell) => !Number.isInteger(cell) || cell < 0 || cell >= total) ||
      new Set(declared).size !== declared.length) return null;
  const actual = [];
  for (let index = 0; index < total; index++) {
    if (reference[index] !== target[index]) actual.push(index);
  }
  const expected = [...declared].sort((a, b) => a - b);
  return actual.length === expected.length && actual.every((cell, index) => cell === expected[index])
    ? expected : null;
}

function scoreCodeGuess(secret, guess) {
  const exact = [...secret].reduce((count, digit, index) => count + (digit === guess[index] ? 1 : 0), 0);
  const common = [...new Set(secret)].filter((digit) => guess.includes(digit)).length;
  return { exact, misplaced: common - exact };
}

export function resolveCodeBreakerAnswer(content) {
  if (!content || typeof content !== 'object' || content.kind !== 'code_breaker' ||
      typeof content.answer !== 'string' || !/^[1-9]\d{3}$/.test(content.answer) ||
      new Set(content.answer).size !== 4 || content.code_length !== 4 ||
      content.allow_repeated_digits !== false || !Array.isArray(content.clues) ||
      content.clues.length < 2 || content.clues.length > 8) return null;
  const guesses = new Set();
  const clues = [];
  for (const clue of content.clues) {
    if (!clue || typeof clue !== 'object' || typeof clue.guess !== 'string' ||
        !/^\d{4}$/.test(clue.guess) || !Number.isInteger(clue.exact) ||
        !Number.isInteger(clue.misplaced) || clue.exact < 0 || clue.misplaced < 0 ||
        clue.exact + clue.misplaced > 4 || guesses.has(clue.guess)) return null;
    guesses.add(clue.guess);
    clues.push(clue);
  }
  const candidates = [];
  for (let first = 1; first <= 9; first++) {
    for (let second = 0; second <= 9; second++) {
      if (second === first) continue;
      for (let third = 0; third <= 9; third++) {
        if (third === first || third === second) continue;
        for (let fourth = 0; fourth <= 9; fourth++) {
          if (fourth === first || fourth === second || fourth === third) continue;
          const candidate = `${first}${second}${third}${fourth}`;
          if (clues.every((clue) => {
            const score = scoreCodeGuess(candidate, clue.guess);
            return score.exact === clue.exact && score.misplaced === clue.misplaced;
          })) candidates.push(candidate);
          if (candidates.length > 1) break;
        }
        if (candidates.length > 1) break;
      }
      if (candidates.length > 1) break;
    }
    if (candidates.length > 1) break;
  }
  return candidates.length === 1 && candidates[0] === content.answer ? candidates[0] : null;
}

export function evaluateLevel(content, submission, elapsedSeconds) {
  if (!content || typeof content !== 'object' || !submission || typeof submission !== 'object') {
    return { accepted: false, reason: 'invalid_payload' };
  }
  const duration = Math.max(0, Math.min(7200, Number(elapsedSeconds) || 0));
  const kind = content.kind;
  let correct = false;
  let mistakes = 0;

  if (kind === 'choice' || kind === 'word') {
    if (typeof submission.answer !== 'string') {
      return { accepted: false, reason: 'answer_required' };
    }
    correct = normalizeAnswer(submission.answer) === normalizeAnswer(content.answer);
  } else if (kind === 'arithmetic') {
    const evaluated = evaluateArithmeticExpression(content.expression);
    const declaredAnswer = normalizeNumericAnswer(content.answer);
    if (!evaluated.valid || declaredAnswer === null ||
        Math.abs(evaluated.value - declaredAnswer) > 1e-9) {
      return { accepted: false, reason: 'invalid_arithmetic_content' };
    }
    if (typeof submission.answer !== 'string') {
      return { accepted: false, reason: 'answer_required' };
    }
    const submittedAnswer = normalizeNumericAnswer(submission.answer);
    if (submittedAnswer === null) {
      return { accepted: false, reason: 'invalid_arithmetic_answer' };
    }
    correct = Math.abs(submittedAnswer - evaluated.value) <= 1e-9;
  } else if (kind === 'sequence') {
    const validSequence = Array.isArray(content.sequence) &&
      content.sequence.length >= 3 && content.sequence.length <= 7 &&
      content.sequence.every((item) => typeof item === 'string' && item.trim().length > 0);
    const validOptions = Array.isArray(content.options) &&
      content.options.length >= 3 && content.options.length <= 6 &&
      content.options.every((item) => typeof item === 'string' && item.trim().length > 0) &&
      new Set(content.options).size === content.options.length;
    if (!validSequence || !validOptions || typeof content.answer !== 'string' ||
        !content.options.includes(content.answer)) {
      return { accepted: false, reason: 'invalid_sequence_content' };
    }
    if (typeof submission.answer !== 'string') {
      return { accepted: false, reason: 'answer_required' };
    }
    correct = normalizeAnswer(submission.answer) === normalizeAnswer(content.answer);
  } else if (kind === 'ordering') {
    const validItems = Array.isArray(content.items) &&
      content.items.length >= 3 && content.items.length <= 6 &&
      content.items.every((item) => typeof item === 'string' && item.trim().length > 0) &&
      new Set(content.items).size === content.items.length;
    const validAnswer = Array.isArray(content.answer) &&
      content.answer.length === content.items?.length &&
      content.answer.every((item) => typeof item === 'string' && item.trim().length > 0) &&
      new Set(content.answer).size === content.answer.length &&
      [...content.items].sort().every((item, index) => item === [...content.answer].sort()[index]);
    if (!validItems || !validAnswer) {
      return { accepted: false, reason: 'invalid_ordering_content' };
    }
    if (!Array.isArray(submission.order) ||
        submission.order.length !== content.items.length ||
        submission.order.some((item) => typeof item !== 'string') ||
        new Set(submission.order).size !== submission.order.length ||
        !submission.order.every((item) => content.items.includes(item))) {
      return { accepted: false, reason: 'invalid_ordering_result' };
    }
    correct = submission.order.every((item, index) => item === content.answer[index]);
  } else if (kind === 'matching') {
    const validPairs = Array.isArray(content.pairs) &&
      content.pairs.length >= 3 && content.pairs.length <= 6 &&
      content.pairs.every((pair) => pair && typeof pair === 'object' &&
        typeof pair.left === 'string' && pair.left.trim().length > 0 && pair.left.length <= 100 &&
        typeof pair.right === 'string' && pair.right.trim().length > 0 && pair.right.length <= 100);
    const leftItems = validPairs ? content.pairs.map((pair) => pair.left) : [];
    const rightItems = validPairs ? content.pairs.map((pair) => pair.right) : [];
    if (!validPairs || new Set(leftItems.map((item) => item.trim())).size !== leftItems.length ||
        new Set(rightItems.map((item) => item.trim())).size !== rightItems.length) {
      return { accepted: false, reason: 'invalid_matching_content' };
    }
    mistakes = Number(submission.mistakes ?? 0);
    if (!Number.isInteger(mistakes) || mistakes < 0 || mistakes > 500 ||
        !Array.isArray(submission.matches) ||
        submission.matches.length !== content.pairs.length ||
        submission.matches.some((pair) => !pair || typeof pair !== 'object' ||
          typeof pair.left !== 'string' || typeof pair.right !== 'string') ||
        new Set(submission.matches.map((pair) => pair.left)).size !== submission.matches.length ||
        new Set(submission.matches.map((pair) => pair.right)).size !== submission.matches.length) {
      return { accepted: false, reason: 'invalid_matching_result' };
    }
    const expected = new Map(content.pairs.map((pair) => [pair.left, pair.right]));
    correct = submission.matches.every((pair) => expected.get(pair.left) === pair.right);
  } else if (kind === 'pattern') {
    const expected = resolvePatternAnswer(content);
    if (expected === null) return { accepted: false, reason: 'invalid_pattern_content' };
    if (typeof submission.answer !== 'string' || !content.options.includes(submission.answer)) {
      return { accepted: false, reason: 'invalid_pattern_result' };
    }
    correct = submission.answer === expected;
  } else if (kind === 'deduction') {
    const conclusion = resolveDeductionConclusion(content);
    if (conclusion === null) {
      return { accepted: false, reason: 'invalid_deduction_content' };
    }
    const optionKeys = content.options.map((option) => option.key);
    if (typeof submission.answer !== 'string' || !optionKeys.includes(submission.answer)) {
      return { accepted: false, reason: 'invalid_deduction_result' };
    }
    correct = submission.answer === content.answer;

  } else if (kind === 'spot_difference') {
    const expected = resolveSpotDifferenceCells(content);
    mistakes = Number(submission.mistakes ?? 0);
    const selected = submission.differences;
    if (expected === null) return { accepted: false, reason: 'invalid_spot_difference_content' };
    if (!Number.isInteger(mistakes) || mistakes < 0 || mistakes > 500 ||
        !Array.isArray(selected) || selected.length !== expected.length ||
        selected.some((cell) => !Number.isInteger(cell)) || new Set(selected).size !== selected.length) {
      return { accepted: false, reason: 'invalid_spot_difference_result' };
    }
    const sorted = [...selected].sort((a, b) => a - b);
    correct = sorted.every((cell, index) => cell === expected[index]);
  } else if (kind === 'code_breaker') {
    const expected = resolveCodeBreakerAnswer(content);
    mistakes = Number(submission.mistakes ?? 0);
    if (expected === null) return { accepted: false, reason: 'invalid_code_breaker_content' };
    if (!Number.isInteger(mistakes) || mistakes < 0 || mistakes > 500 ||
        typeof submission.code !== 'string' || !/^\d{4}$/.test(submission.code)) {
      return { accepted: false, reason: 'invalid_code_breaker_result' };
    }
    correct = submission.code === expected;
  } else if (kind === 'maze') {
    const expectedPath = resolveMazeSolution(content);
    if (expectedPath === null) return { accepted: false, reason: 'invalid_maze_content' };
    const path = submission.path;
    if (!Array.isArray(path) || path.length < 2 || path.length > content.grid_size * content.grid_size ||
        path.some((cell) => !Number.isInteger(cell) || cell < 0 || cell >= content.grid_size * content.grid_size) ||
        new Set(path).size !== path.length ||
        path[0] !== content.start_cell || path[path.length - 1] !== content.goal_cell) {
      return { accepted: false, reason: 'invalid_maze_result' };
    }
    const blocked = new Set(content.blocked_edges.map(([a, b]) => mazeEdgeKey(a, b)));
    for (let index = 1; index < path.length; index++) {
      const previous = path[index - 1], current = path[index];
      const previousRow = Math.floor(previous / content.grid_size), previousCol = previous % content.grid_size;
      const currentRow = Math.floor(current / content.grid_size), currentCol = current % content.grid_size;
      if (Math.abs(previousRow - currentRow) + Math.abs(previousCol - currentCol) !== 1 ||
          blocked.has(mazeEdgeKey(previous, current))) {
        return { accepted: false, reason: 'invalid_maze_result' };
      }
    }
    correct = path.length === expectedPath.length && path.every((cell, index) => cell === expectedPath[index]);
  } else if (kind === 'spatial') {
    const gridSize = Number(content.grid_size);
    const validGrid = Number.isInteger(gridSize) && gridSize >= 3 && gridSize <= 4;
    const sourceCells = content.source_cells;
    const validSource = validGrid && Array.isArray(sourceCells) &&
      sourceCells.length >= 3 && sourceCells.length <= 8 &&
      sourceCells.every((cell) => Number.isInteger(cell) && cell >= 0 && cell < gridSize * gridSize) &&
      new Set(sourceCells).size === sourceCells.length;
    const steps = Number(content.rotation_steps);
    const validSteps = Number.isInteger(steps) && steps >= 1 && steps <= 3;
    const options = content.options;
    const validOptions = Array.isArray(options) && options.length === 4 &&
      options.every((option) => option && typeof option === 'object' &&
        typeof option.key === 'string' && option.key.trim().length === 1 &&
        Array.isArray(option.cells) && option.cells.length === sourceCells?.length &&
        option.cells.every((cell) => Number.isInteger(cell) && cell >= 0 && cell < gridSize * gridSize) &&
        new Set(option.cells).size === option.cells.length);
    const keys = validOptions ? options.map((option) => option.key) : [];
    const signatures = validOptions ? options.map((option) => [...option.cells].sort((a, b) => a - b).join(',')) : [];
    if (!validSource || !validSteps || !validOptions || new Set(keys).size !== 4 ||
        new Set(signatures).size !== 4) {
      return { accepted: false, reason: 'invalid_spatial_content' };
    }
    const expectedCells = rotateSpatialCells(sourceCells, gridSize, steps);
    const correctOptions = options.filter((option) => sameSpatialCells(option.cells, expectedCells));
    if (correctOptions.length !== 1 || content.answer !== correctOptions[0].key) {
      return { accepted: false, reason: 'invalid_spatial_content' };
    }
    if (typeof submission.answer !== 'string' || !keys.includes(submission.answer)) {
      return { accepted: false, reason: 'invalid_spatial_result' };
    }
    correct = submission.answer === correctOptions[0].key;
  } else if (kind === 'memory') {
    const expectedPairs = Array.isArray(content.pairs) ? content.pairs.length : 0;
    const matchedPairs = Number(submission.matchedPairs);
    mistakes = Number(submission.mistakes ?? 0);
    if (!Number.isInteger(matchedPairs) || !Number.isInteger(mistakes) || mistakes < 0 || mistakes > 500) {
      return { accepted: false, reason: 'invalid_memory_result' };
    }
    correct = expectedPairs > 0 && matchedPairs === expectedPairs;
  } else {
    return { accepted: false, reason: 'unsupported_level_kind' };
  }

  if (!correct) return { accepted: false, reason: 'incorrect_answer' };
  const stars = ['memory', 'matching', 'spot_difference', 'code_breaker'].includes(kind)
    ? (mistakes === 0 && duration <= (kind === 'matching' ? 75 : kind === 'spot_difference' ? 45 : kind === 'code_breaker' ? 60 : 60) ? 3 : (mistakes <= 2 ? 2 : 1))
    : (duration <= 20 ? 3 : (duration <= 45 ? 2 : 1));
  const rawScore = kind === 'memory'
    ? (Array.isArray(content.pairs) ? content.pairs.length * 100 : 0) - mistakes * 25
    : kind === 'matching'
      ? (Array.isArray(content.pairs) ? content.pairs.length * 200 : 0) - mistakes * 30
    : kind === 'spot_difference'
      ? 1100 - Math.min(700, duration * 5) - mistakes * 35
    : kind === 'code_breaker'
      ? 1200 - Math.min(700, duration * 5) - mistakes * 45
    : 1000 - Math.min(700, duration * 5);
  const score = Math.max(100, rawScore);
  const coinReward = 5 + stars * 2;
  return {
    accepted: true,
    completed: true,
    score,
    stars,
    durationSeconds: duration,
    coinReward,
    xpReward: 25 + stars * 5,
  };
}
