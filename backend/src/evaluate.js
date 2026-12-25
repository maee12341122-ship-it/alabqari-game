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
  const stars = kind === 'memory' || kind === 'matching'
    ? (mistakes === 0 && duration <= (kind === 'matching' ? 75 : 60) ? 3 : (mistakes <= 2 ? 2 : 1))
    : (duration <= 20 ? 3 : (duration <= 45 ? 2 : 1));
  const rawScore = kind === 'memory'
    ? (Array.isArray(content.pairs) ? content.pairs.length * 100 : 0) - mistakes * 25
    : kind === 'matching'
      ? (Array.isArray(content.pairs) ? content.pairs.length * 200 : 0) - mistakes * 30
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
