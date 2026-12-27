import { createClient } from '@supabase/supabase-js';
import './styles.css';

const SUPABASE_URL = import.meta.env.VITE_SUPABASE_URL;
const SUPABASE_KEY = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY;
const API_BASE_URL = String(import.meta.env.VITE_API_BASE_URL ?? '').replace(/\/+$/, '');
const MEDIA_BUCKET = 'alabqari-public-media';
const MEDIA_MAX_BYTES = 10 * 1024 * 1024;
const root = document.querySelector('#app');
const ready = Boolean(SUPABASE_URL?.startsWith('https://') && SUPABASE_KEY?.startsWith('sb_publishable_'));
const supabase = ready ? createClient(SUPABASE_URL, SUPABASE_KEY) : null;
let session = null;
let role = null;
let currentTab = 'overview';
let cachedWorlds = [];
let cachedModes = [];

const escapeHtml = (value = '') => String(value).replace(/[&<>"']/g, (char) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[char]);
const notify = (message, bad = false) => {
  const node = document.querySelector('#notice');
  if (!node) return;
  node.textContent = message;
  node.className = `notice ${bad ? 'bad' : 'good'}`;
  node.hidden = false;
  window.setTimeout(() => { node.hidden = true; }, 6000);
};
const setBusy = (busy) => document.querySelectorAll('button').forEach((button) => { button.disabled = busy; });


function evaluateArithmeticExpression(expression) {
  if (typeof expression !== 'string' || expression.length < 1 || expression.length > 100) return null;
  const compact = expression.replace(/\s+/g, '');
  const tokens = expression.match(/\d+(?:\.\d+)?|[()+\-*/]/g) ?? [];
  if (!tokens.length || tokens.length > 63 || tokens.join('') !== compact) return null;
  let index = 0;
  const peek = () => tokens[index];
  const primary = () => {
    if (peek() === '(') {
      index++;
      const value = expressionValue();
      if (peek() !== ')') throw new Error('invalid_parentheses');
      index++;
      return value;
    }
    const token = peek();
    if (typeof token !== 'string' || !/^\d+(?:\.\d+)?$/.test(token)) throw new Error('number_expected');
    index++;
    const value = Number(token);
    if (!Number.isFinite(value) || Math.abs(value) > 1_000_000_000) throw new Error('number_out_of_range');
    return value;
  };
  const unary = () => {
    if (peek() === '+') { index++; return unary(); }
    if (peek() === '-') { index++; return -unary(); }
    return primary();
  };
  const term = () => {
    let value = unary();
    while (peek() === '*' || peek() === '/') {
      const operator = tokens[index++];
      const right = unary();
      if (operator === '/' && Math.abs(right) < Number.EPSILON) throw new Error('division_by_zero');
      value = operator === '*' ? value * right : value / right;
    }
    return value;
  };
  function expressionValue() {
    let value = term();
    while (peek() === '+' || peek() === '-') {
      const operator = tokens[index++];
      const right = term();
      value = operator === '+' ? value + right : value - right;
    }
    return value;
  }
  try {
    const value = expressionValue();
    return index === tokens.length && Number.isFinite(value) && Math.abs(value) <= 1_000_000_000 ? value : null;
  } catch {
    return null;
  }
}


function rotateSpatialCells(cells, gridSize, rotationSteps) {
  let result = [...cells];
  for (let turn = 0; turn < rotationSteps; turn++) {
    result = result.map((cell) => {
      const row = Math.floor(cell / gridSize);
      const column = cell % gridSize;
      return column * gridSize + (gridSize - 1 - row);
    });
  }
  return result.sort((a, b) => a - b);
}

function isValidSpatialContent(content) {
  const size = content.grid_size;
  const source = content.source_cells;
  const steps = content.rotation_steps;
  if (!Number.isInteger(size) || size < 3 || size > 4 ||
      !Array.isArray(source) || source.length < 3 || source.length > 8 ||
      source.some((cell) => !Number.isInteger(cell) || cell < 0 || cell >= size * size) ||
      new Set(source).size !== source.length ||
      !Number.isInteger(steps) || steps < 1 || steps > 3 ||
      !Array.isArray(content.options) || content.options.length !== 4) return false;
  const keys = content.options.map((option) => option?.key);
  const signatures = content.options.map((option) => Array.isArray(option?.cells)
    ? [...option.cells].sort((a, b) => a - b).join(',') : '');
  if (keys.some((key) => typeof key !== 'string' || key.trim().length !== 1) ||
      new Set(keys).size !== 4 || new Set(signatures).size !== 4 ||
      content.options.some((option) => !Array.isArray(option?.cells) ||
        option.cells.length !== source.length ||
        option.cells.some((cell) => !Number.isInteger(cell) || cell < 0 || cell >= size * size) ||
        new Set(option.cells).size !== option.cells.length)) return false;
  const expected = rotateSpatialCells(source, size, steps);
  const matching = content.options.filter((option) =>
    [...option.cells].sort((a, b) => a - b).every((cell, index) => cell === expected[index]));
  return matching.length === 1 && matching[0].key === content.answer;
}

function greatestCommonDivisor(left, right) {
  let a = Math.abs(left);
  let b = Math.abs(right);
  while (b !== 0) [a, b] = [b, a % b];
  return a;
}

function isValidPatternContent(content) {
  const size = content.grid_size;
  const symbols = content.symbols;
  const missing = content.missing;
  const rowStep = content.row_step;
  const columnStep = content.column_step;
  const offset = content.offset;
  const validToken = (value) => typeof value === 'string' && value.trim().length > 0 && value.length <= 20;
  if (!Number.isInteger(size) || size < 3 || size > 4 ||
      !Array.isArray(symbols) || symbols.length !== size || symbols.some((item) => !validToken(item)) ||
      new Set(symbols).size !== size ||
      !Number.isInteger(rowStep) || rowStep < 1 || rowStep >= size || greatestCommonDivisor(rowStep, size) !== 1 ||
      !Number.isInteger(columnStep) || columnStep < 1 || columnStep >= size || greatestCommonDivisor(columnStep, size) !== 1 ||
      !Number.isInteger(offset) || offset < 0 || offset >= size ||
      !missing || !Number.isInteger(missing.row) || missing.row < 0 || missing.row >= size ||
      !Number.isInteger(missing.column) || missing.column < 0 || missing.column >= size ||
      !Array.isArray(content.grid) || content.grid.length !== size ||
      content.grid.some((row) => !Array.isArray(row) || row.length !== size) ||
      !Array.isArray(content.options) || content.options.length < size + 1 || content.options.length > 6 ||
      content.options.some((item) => !validToken(item)) || new Set(content.options).size !== content.options.length ||
      !symbols.every((symbol) => content.options.includes(symbol))) return false;

  for (let row = 0; row < size; row++) {
    for (let column = 0; column < size; column++) {
      const expected = symbols[(row * rowStep + column * columnStep + offset) % size];
      const isMissing = row === missing.row && column === missing.column;
      if (isMissing ? content.grid[row][column] !== null : content.grid[row][column] !== expected) return false;
    }
  }
  const answer = symbols[(missing.row * rowStep + missing.column * columnStep + offset) % size];
  return content.answer === answer && content.options.includes(answer);
}


function isValidSpotDifferenceContent(content) {
  const size = content.grid_size;
  const total = size * size;
  const left = content.reference_tiles;
  const right = content.target_tiles;
  const differences = content.difference_indices;
  if (!Number.isInteger(size) || size < 3 || size > 4 ||
      !Array.isArray(left) || !Array.isArray(right) || left.length !== total || right.length !== total ||
      left.some((tile) => typeof tile !== 'string' || !tile.trim() || tile.length > 12) ||
      right.some((tile) => typeof tile !== 'string' || !tile.trim() || tile.length > 12) ||
      !Array.isArray(differences) || differences.length < 2 || differences.length > 4 ||
      differences.some((index) => !Number.isInteger(index) || index < 0 || index >= total) ||
      new Set(differences).size !== differences.length) return false;
  const actual = left.flatMap((tile, index) => tile === right[index] ? [] : [index]).sort((a, b) => a - b);
  const expected = [...differences].sort((a, b) => a - b);
  return actual.length === expected.length && actual.every((item, index) => item === expected[index]);
}

function codeGuessScore(secret, guess) {
  const exact = [...secret].reduce((count, digit, index) => count + (digit === guess[index] ? 1 : 0), 0);
  const common = [...new Set(secret)].filter((digit) => guess.includes(digit)).length;
  return { exact, misplaced: common - exact };
}

function isValidCodeBreakerContent(content) {
  if (content.code_length !== 4 || content.allow_repeated_digits !== false ||
      typeof content.answer !== 'string' || !/^[1-9]\d{3}$/.test(content.answer) ||
      new Set(content.answer).size !== 4 || !Array.isArray(content.clues) ||
      content.clues.length < 2 || content.clues.length > 8) return false;
  const guesses = new Set();
  for (const clue of content.clues) {
    if (!clue || typeof clue.guess !== 'string' || !/^\d{4}$/.test(clue.guess) ||
        !Number.isInteger(clue.exact) || !Number.isInteger(clue.misplaced) ||
        clue.exact < 0 || clue.misplaced < 0 || clue.exact + clue.misplaced > 4 ||
        guesses.has(clue.guess)) return false;
    guesses.add(clue.guess);
  }
  let matches = 0;
  for (let first = 1; first <= 9; first++) {
    for (let second = 0; second <= 9; second++) {
      if (second === first) continue;
      for (let third = 0; third <= 9; third++) {
        if (third === first || third === second) continue;
        for (let fourth = 0; fourth <= 9; fourth++) {
          if (fourth === first || fourth === second || fourth === third) continue;
          const candidate = `${first}${second}${third}${fourth}`;
          if (content.clues.every((clue) => {
            const score = codeGuessScore(candidate, clue.guess);
            return score.exact === clue.exact && score.misplaced === clue.misplaced;
          })) {
            matches++;
            if (matches > 1) return false;
            if (candidate !== content.answer) return false;
          }
        }
      }
    }
  }
  return matches === 1;
}

function isValidMazeContent(content) {
  const size = content.grid_size;
  const total = size * size;
  const start = content.start_cell;
  const goal = content.goal_cell;
  if (!Number.isInteger(size) || size < 5 || size > 9 ||
      !Number.isInteger(start) || start < 0 || start >= total ||
      !Number.isInteger(goal) || goal < 0 || goal >= total || start === goal ||
      !Array.isArray(content.blocked_edges) || content.blocked_edges.length > total * 2) return false;
  const blocked = new Set();
  for (const edge of content.blocked_edges) {
    if (!Array.isArray(edge) || edge.length !== 2) return false;
    const [a, b] = edge;
    if (!Number.isInteger(a) || !Number.isInteger(b) || a < 0 || b < 0 || a >= total || b >= total) return false;
    if (Math.abs(Math.floor(a / size) - Math.floor(b / size)) + Math.abs((a % size) - (b % size)) !== 1) return false;
    const key = a < b ? `${a}:${b}` : `${b}:${a}`;
    if (blocked.has(key)) return false;
    blocked.add(key);
  }
  const parent = new Array(total).fill(null);
  const seen = new Set([start]);
  const queue = [start];
  for (let i = 0; i < queue.length; i++) {
    const cell = queue[i];
    const row = Math.floor(cell / size), col = cell % size;
    const next = [];
    if (row > 0) next.push(cell - size);
    if (col < size - 1) next.push(cell + 1);
    if (row < size - 1) next.push(cell + size);
    if (col > 0) next.push(cell - 1);
    for (const target of next) {
      const key = cell < target ? `${cell}:${target}` : `${target}:${cell}`;
      if (seen.has(target) || blocked.has(key)) continue;
      seen.add(target); parent[target] = cell; queue.push(target);
    }
  }
  if (!seen.has(goal)) return false;
  const solution = [];
  for (let cell = goal; cell !== null; cell = parent[cell]) solution.push(cell);
  solution.reverse();
  return Array.isArray(content.solution) && content.solution.length === solution.length &&
    content.solution.every((cell, index) => cell === solution[index]);
}

function normalizeDeductionText(value) {
  return String(value ?? '')
    .normalize('NFC')
    .replace(/[\u064B-\u065F\u0670\u0640]/g, '')
    .replace(/[أإآ]/g, 'ا')
    .replace(/ى/g, 'ي')
    .replace(/\s+/g, '')
    .trim()
    .toLowerCase();
}

function resolveDeductionConclusion(content) {
  if (!Array.isArray(content.premises) || content.premises.length < 2 || content.premises.length > 4 ||
      content.premises.some((item) => typeof item !== 'string' || !item.trim() || item.length > 220) ||
      typeof content.question_ar !== 'string' || !content.question_ar.trim() ||
      !Array.isArray(content.options) || content.options.length < 3 || content.options.length > 5 ||
      content.options.some((option) => !option || typeof option.key !== 'string' || option.key.trim().length !== 1 ||
        typeof option.text !== 'string' || !option.text.trim() || option.text.length > 180) ||
      new Set(content.options.map((option) => option.key)).size !== content.options.length ||
      new Set(content.options.map((option) => normalizeDeductionText(option.text))).size !== content.options.length ||
      typeof content.answer !== 'string') return null;
  const data = content.deduction;
  if (!data || typeof data !== 'object') return null;
  const validTerm = (value) => typeof value === 'string' && value.trim().length > 0 && value.length <= 100;
  let conclusion = null;
  if (data.type === 'syllogism') {
    const rule = data.rule, fact = data.fact;
    if (!rule || !fact || !validTerm(rule.subject) || !validTerm(rule.predicate) ||
        !validTerm(fact.entity) || !validTerm(fact.category) || fact.category !== rule.subject) return null;
    conclusion = `${fact.entity} ${rule.predicate}`;
  } else if (data.type === 'transitive') {
    const chain = data.chain, facts = data.facts;
    if (!validTerm(data.relation) || !Array.isArray(chain) || chain.length !== 3 ||
        chain.some((item) => !validTerm(item)) || new Set(chain).size !== 3 || !Array.isArray(facts) || facts.length !== 2 ||
        facts.some((fact) => !fact || !validTerm(fact.left) || !validTerm(fact.right) || fact.relation !== data.relation) ||
        facts[0].left !== chain[0] || facts[0].right !== chain[1] || facts[1].left !== chain[1] || facts[1].right !== chain[2]) return null;
    conclusion = `${chain[0]} ${data.relation} ${chain[2]}`;
  } else if (data.type === 'conditional') {
    if (!validTerm(data.condition) || !validTerm(data.observed) || !validTerm(data.consequence) || data.condition !== data.observed) return null;
    conclusion = data.consequence;
  } else if (data.type === 'elimination') {
    const candidates = data.candidates, excluded = data.excluded;
    if (!Array.isArray(candidates) || candidates.length < 3 || candidates.length > 6 || candidates.some((item) => !validTerm(item)) ||
        new Set(candidates).size !== candidates.length || !Array.isArray(excluded) || excluded.length !== candidates.length - 1 ||
        excluded.some((item) => !validTerm(item) || !candidates.includes(item)) || new Set(excluded).size !== excluded.length) return null;
    const remaining = candidates.filter((item) => !excluded.includes(item));
    if (remaining.length !== 1) return null;
    conclusion = remaining[0];
  } else return null;
  const matches = content.options.filter((option) => normalizeDeductionText(option.text) === normalizeDeductionText(conclusion));
  return matches.length === 1 && matches[0].key === content.answer ? conclusion : null;
}

function renderLogin(message = '') {
  root.innerHTML = `
    <main class="login-wrap">
      <section class="login-card">
        <div class="brand-mark">🧠</div>
        <p class="eyebrow">AL ABQARI · MANAGEMENT</p>
        <h1>إدارة العبقري</h1>
        <p class="muted">سجّل الدخول بحساب إدارة مصرح له.</p>
        ${!ready ? '<div class="warning">إعدادات Supabase غير موجودة. انسخ admin/.env.example إلى admin/.env.local وأدخل رابط المشروع ومفتاح Publishable Key.</div>' : ''}
        <form id="login-form">
          <label>البريد الإلكتروني<input name="email" type="email" autocomplete="username" required /></label>
          <label>كلمة المرور<input name="password" type="password" autocomplete="current-password" minlength="8" required /></label>
          <button class="primary" ${!ready ? 'disabled' : ''}>تسجيل الدخول</button>
        </form>
        <p class="error-text">${escapeHtml(message)}</p>
        <p class="fine-print">لا يمكن إنشاء صلاحيات الإدارة من هذه الصفحة. يُنشئ مالك المشروع أول سجل Owner عبر SQL الآمن الموضح في دليل النشر.</p>
      </section>
    </main>`;
  document.querySelector('#login-form')?.addEventListener('submit', async (event) => {
    event.preventDefault();
    const data = new FormData(event.currentTarget);
    const button = event.currentTarget.querySelector('button');
    button.disabled = true;
    const { data: auth, error } = await supabase.auth.signInWithPassword({
      email: data.get('email'), password: data.get('password'),
    });
    button.disabled = false;
    if (error) return renderLogin(error.message);
    session = auth.session;
    await verifyAdmin();
  });
}

async function verifyAdmin() {
  if (!session?.user) return renderLogin('الجلسة غير صالحة.');
  const { data, error } = await supabase.from('admin_members')
    .select('role,is_active').eq('user_id', session.user.id).maybeSingle();
  if (error || !data?.is_active) {
    await supabase.auth.signOut();
    session = null;
    return renderLogin('هذا الحساب غير مضاف إلى قائمة مديري العبقري أو أن صلاحياته معطلة.');
  }
  role = data.role;
  renderShell();
  await loadTab('overview');
}

const ADMIN_TABS_BY_ROLE = {
  owner: ['overview', 'analytics', 'worlds', 'levels', 'media', 'releases', 'players', 'achievements', 'products', 'audit', 'engagement', 'tournaments', 'notifications', 'leaderboard', 'team'],
  admin: ['overview', 'analytics', 'worlds', 'levels', 'media', 'releases', 'players', 'achievements', 'products', 'audit', 'engagement', 'tournaments', 'notifications', 'leaderboard'],
  analyst: ['overview', 'players', 'audit', 'leaderboard'],
  content_editor: ['overview', 'worlds', 'levels', 'media', 'releases', 'achievements', 'engagement'],
  support: ['overview', 'players', 'audit'],
};

function renderShell() {
  root.innerHTML = `
    <div class="shell">
      <aside class="sidebar">
        <div class="brand"><span class="brand-mark small">🧠</span><div><strong>العبقري</strong><small>AL ABQARI</small></div></div>
        <div class="nav-label">إدارة المنصة</div>
        <nav id="nav">
          <button data-tab="overview" class="nav-item active">▦ <span>نظرة عامة</span></button>
          <button data-tab="analytics" class="nav-item">📊 <span>التحليلات</span></button>
          <button data-tab="worlds" class="nav-item">🌍 <span>العوالم والأنماط</span></button>
          <button data-tab="levels" class="nav-item">🧩 <span>المراحل والمحتوى</span></button>
          <button data-tab="media" class="nav-item">🖼️ <span>الصور والوسائط</span></button>
          <button data-tab="releases" class="nav-item">🚀 <span>إطلاق المحتوى</span></button>
          <button data-tab="players" class="nav-item">👥 <span>ملفات اللاعبين</span></button>
          <button data-tab="achievements" class="nav-item">🏆 <span>الإنجازات</span></button>
          <button data-tab="products" class="nav-item">🛍 <span>المنتجات والمتجر</span></button>
          <button data-tab="audit" class="nav-item">◷ <span>سجل الإدارة</span></button>
          <button data-tab="engagement" class="nav-item">🎯 <span>المهام والتحديات</span></button>
          <button data-tab="tournaments" class="nav-item">🏅 <span>البطولات متعددة الجولات</span></button>
          <button data-tab="notifications" class="nav-item">🔔 <span>إشعارات اللاعبين</span></button>
          <button data-tab="leaderboard" class="nav-item">🏅 <span>لوحة المتصدرين</span></button>
          <button data-tab="team" class="nav-item">🛡️ <span>فريق الإدارة والصلاحيات</span></button>
        </nav>
        <div class="sidebar-bottom"><span class="role-pill">${escapeHtml(role)}</span><button id="logout" class="logout">تسجيل الخروج</button></div>
      </aside>
      <main class="main-panel">
        <header class="topbar"><div><p class="eyebrow">CONTROL CENTER</p><h1 id="page-title">نظرة عامة</h1></div><div class="user-pill">${escapeHtml(session.user.email ?? '')}</div></header>
        <div id="notice" class="notice" hidden></div>
        <section id="content"><div class="loading">جارٍ تحميل البيانات…</div></section>
      </main>
    </div>`;
  const allowedTabs = new Set(ADMIN_TABS_BY_ROLE[role] ?? ['overview']);
  document.querySelectorAll('[data-tab]').forEach((button) => {
    if (!allowedTabs.has(button.dataset.tab)) button.remove();
  });
  document.querySelectorAll('[data-tab]').forEach((button) => button.addEventListener('click', async () => {
    currentTab = button.dataset.tab;
    document.querySelectorAll('[data-tab]').forEach((item) => item.classList.toggle('active', item === button));
    await loadTab(currentTab);
  }));
  document.querySelector('#logout').addEventListener('click', async () => {
    await supabase.auth.signOut();
    session = null;
    role = null;
    renderLogin();
  });
}

async function countRows(table) {
  const { count, error } = await supabase.from(table).select('*', { count: 'exact', head: true });
  if (error) throw error;
  return count ?? 0;
}

async function loadTab(tab) {
  const allowedTabs = new Set(ADMIN_TABS_BY_ROLE[role] ?? ['overview']);
  if (!allowedTabs.has(tab)) {
    currentTab = 'overview';
    const target = document.querySelector('#content');
    if (target) target.innerHTML = '<div class="warning">ليس لديك صلاحية لفتح هذا القسم.</div>';
    return;
  }
  currentTab = tab;
  const titleMap = { overview: 'نظرة عامة', analytics: 'التحليلات والتقارير', team: 'فريق الإدارة والصلاحيات', worlds: 'العوالم والأنماط', levels: 'المراحل والمحتوى', media: 'الصور والوسائط', releases: 'إطلاق المحتوى', players: 'ملفات اللاعبين', achievements: 'الإنجازات', products: 'المنتجات والمتجر', audit: 'سجل الإدارة', engagement: 'المهام والتحديات', tournaments: 'البطولات متعددة الجولات', notifications: 'إشعارات اللاعبين', leaderboard: 'لوحة المتصدرين' };
  document.querySelector('#page-title').textContent = titleMap[tab] ?? 'الإدارة';
  const target = document.querySelector('#content');
  target.innerHTML = '<div class="loading">جارٍ تحميل البيانات…</div>';
  try {
    if (tab === 'overview') await renderOverview(target);
    if (tab === 'analytics') await renderAnalytics(target);
    if (tab === 'team') await renderAdminTeam(target);
    if (tab === 'worlds') await renderWorlds(target);
    if (tab === 'levels') await renderLevels(target);
    if (tab === 'media') await renderMediaLibrary(target);
    if (tab === 'releases') await renderReleases(target);
    if (tab === 'players') await renderPlayers(target);
    if (tab === 'achievements') await renderAchievements(target);
    if (tab === 'products') await renderProducts(target);
    if (tab === 'audit') await renderAudit(target);
    if (tab === 'engagement') await renderEngagement(target);
    if (tab === 'tournaments') await renderTournaments(target);
    if (tab === 'notifications') await renderNotifications(target);
    if (tab === 'leaderboard') await renderLeaderboard(target);
  } catch (error) {
    target.innerHTML = `<div class="warning">تعذر تحميل القسم: ${escapeHtml(error.message)}</div>`;
  }
}

async function renderOverview(target) {
  const tables = ['game_worlds', 'game_modes', 'game_levels', 'player_profiles', 'player_progress', 'daily_challenges', 'purchases'];
  const counts = await Promise.all(tables.map(countRows));
  const [publishedLevels, activePlayers, activityResult, auditResult, releaseCount, mediaCount] = await Promise.all([
    supabase.from('game_levels').select('id', { count: 'exact', head: true }).eq('status', 'published'),
    supabase.from('player_profiles').select('id', { count: 'exact', head: true }).eq('is_active', true),
    supabase.from('player_daily_activity').select('player_id,activity_date').gte('activity_date', new Date(Date.now() - 6 * 86400000).toISOString().slice(0, 10)).order('activity_date'),
    supabase.from('admin_audit_logs').select('id,action,entity_type,entity_id,created_at').order('created_at', { ascending: false }).limit(6),
    supabase.from('admin_release_items').select('id', { count: 'exact', head: true }).eq('status', 'scheduled'),
    supabase.from('admin_media_assets').select('id', { count: 'exact', head: true }).eq('status', 'active'),
  ]);
  for (const result of [publishedLevels, activePlayers, activityResult, auditResult, releaseCount, mediaCount]) {
    if (result.error) throw result.error;
  }
  const labels = ['العوالم', 'أنماط اللعب', 'كل المراحل', 'ملفات اللاعبين', 'سجلات التقدم', 'التحديات اليومية', 'المشتريات'];
  const extraLabels = ['مراحل منشورة', 'لاعبون نشطون', 'إطلاقات مجدولة', 'ملفات الوسائط'];
  const daily = new Map();
  for (let offset = 6; offset >= 0; offset--) {
    const date = new Date(Date.now() - offset * 86400000).toISOString().slice(0, 10);
    daily.set(date, new Set());
  }
  for (const row of activityResult.data ?? []) daily.get(row.activity_date)?.add(row.player_id);
  const maxActivity = Math.max(1, ...[...daily.values()].map((set) => set.size));
  const activityBars = [...daily.entries()].map(([date, players]) => `
    <div class="activity-column" title="${date}: ${players.size} لاعب">
      <div class="activity-bar-wrap"><span class="activity-bar" style="height:${Math.max(4, Math.round(players.size / maxActivity * 100))}%"></span></div>
      <small>${new Date(`${date}T00:00:00`).toLocaleDateString('ar', { weekday: 'short' })}</small>
      <strong>${players.size.toLocaleString('ar')}</strong>
    </div>`).join('');
  const auditRows = (auditResult.data ?? []).map((item) => `<tr><td><strong>${escapeHtml(item.action)}</strong><small>${escapeHtml(item.entity_type)} · ${escapeHtml(String(item.entity_id ?? '').slice(0, 18))}</small></td><td>${new Date(item.created_at).toLocaleString('ar')}</td></tr>`).join('') || '<tr><td colspan="2">لا توجد عمليات مسجلة.</td></tr>';
  const quickActions = [
    ['levels', '＋ إضافة مرحلة'], ['media', '▧ رفع صورة أو صوت'],
    ['releases', '↗ جدولة إطلاق'], ['notifications', '♧ إرسال إشعار'],
    ['analytics', '📊 تقارير الأداء'],
  ].filter(([tab]) => (ADMIN_TABS_BY_ROLE[role] ?? []).includes(tab));
  target.innerHTML = `
    <div class="welcome-card"><div><p class="eyebrow">AL ABQARI · LIVE OPERATIONS</p><h2>مركز قيادة العبقري</h2><p>إدارة المحتوى والوسائط والإطلاقات واللاعبين من مكان واحد. الأرقام أدناه تُقرأ مباشرة من قاعدة البيانات.</p></div><div class="welcome-emoji">🌊</div></div>
    <div class="quick-actions">${quickActions.map(([tab, label]) => `<button class="quick-action" data-jump="${tab}">${label}</button>`).join('')}</div>
    <div class="stat-grid">${[...counts, publishedLevels.count ?? 0, activePlayers.count ?? 0, releaseCount.count ?? 0, mediaCount.count ?? 0].map((count, index) => `<article class="stat-card"><span>${labels[index] ?? extraLabels[index - labels.length]}</span><strong>${Number(count ?? 0).toLocaleString('ar')}</strong></article>`).join('')}</div>
    <div class="dashboard-grid">
      <section class="section-card"><div class="section-heading"><div><h3>نشاط اللاعبين · آخر ٧ أيام</h3><p class="muted">عدد اللاعبين الذين سجلوا نشاطاً يومياً.</p></div><span class="dashboard-icon">📈</span></div><div class="activity-chart">${activityBars}</div><p class="fine-print">يُحسب اللاعب مرة واحدة لكل يوم، اعتماداً على player_daily_activity.</p></section>
      <section class="section-card"><div class="section-heading"><div><h3>صحة المحتوى</h3><p class="muted">حالة العوالم والمراحل قبل فتحها للاعبين.</p></div><span class="dashboard-icon">🧩</span></div>
        <div class="health-row"><span>مراحل منشورة</span><strong>${Number(publishedLevels.count ?? 0).toLocaleString('ar')}</strong></div>
        <div class="health-row"><span>إطلاقات تنتظر موعدها</span><strong>${Number(releaseCount.count ?? 0).toLocaleString('ar')}</strong></div>
        <div class="health-row"><span>وسائط نشطة</span><strong>${Number(mediaCount.count ?? 0).toLocaleString('ar')}</strong></div>
        <div class="inline-status"><span class="dot green"></span> إحصائيات قاعدة البيانات متاحة</div>
      </section>
    </div>
    <section class="section-card"><div class="section-heading"><div><h3>آخر عمليات الإدارة</h3><p class="muted">سجل تدقيق حديث للعمليات المهمة.</p></div><button class="small-action" data-jump="audit">عرض السجل الكامل</button></div>
      <div class="table-card"><table><thead><tr><th>العملية</th><th>التاريخ</th></tr></thead><tbody>${auditRows}</tbody></table></div>
    </section>`;
  target.querySelectorAll('[data-jump]').forEach((button) => button.addEventListener('click', () => {
    const tab = button.dataset.jump;
    const nav = document.querySelector(`[data-tab="${tab}"]`);
    if (nav) nav.click();
  }));
}

async function renderAnalytics(target) {
  const since = new Date(Date.now() - 29 * 86400000).toISOString();
  const sinceDate = since.slice(0, 10);
  const [attemptResult, activityResult, purchaseResult, playerCountResult] = await Promise.all([
    supabase.from('level_attempts')
      .select('id,player_id,level_id,completed,score,played_at')
      .eq('validation_status', 'accepted').gte('played_at', since)
      .order('played_at', { ascending: false }).limit(10000),
    supabase.from('player_daily_activity')
      .select('player_id,activity_date').gte('activity_date', sinceDate)
      .order('activity_date').limit(20000),
    supabase.from('purchases')
      .select('id,status,amount_minor,currency_code,created_at')
      .gte('created_at', since).limit(10000),
    supabase.from('player_profiles').select('id', { count: 'exact', head: true }).eq('is_active', true),
  ]);
  for (const result of [attemptResult, activityResult, purchaseResult, playerCountResult]) {
    if (result.error) throw result.error;
  }
  const attempts = attemptResult.data ?? [];
  const activities = activityResult.data ?? [];
  const purchases = purchaseResult.data ?? [];
  const completed = attempts.filter((item) => item.completed).length;
  const activePlayerIds = new Set(activities.map((item) => item.player_id));
  const daily = new Map();
  for (let offset = 13; offset >= 0; offset--) {
    const date = new Date(Date.now() - offset * 86400000).toISOString().slice(0, 10);
    daily.set(date, new Set());
  }
  for (const row of activities) daily.get(row.activity_date)?.add(row.player_id);
  const maximum = Math.max(1, ...[...daily.values()].map((players) => players.size));
  const bars = [...daily.entries()].map(([date, players]) => `
    <div class="activity-column" title="${date}: ${players.size} لاعب">
      <div class="activity-bar-wrap"><span class="activity-bar" style="height:${Math.max(4, Math.round(players.size / maximum * 100))}%"></span></div>
      <small>${new Date(`${date}T00:00:00`).toLocaleDateString('ar', { day: 'numeric', month: 'short' })}</small>
      <strong>${players.size.toLocaleString('ar')}</strong>
    </div>`).join('');
  const byLevel = new Map();
  for (const attempt of attempts) {
    const current = byLevel.get(attempt.level_id) ?? { attempts: 0, completed: 0, scoreTotal: 0 };
    current.attempts++;
    if (attempt.completed) current.completed++;
    current.scoreTotal += Number(attempt.score ?? 0);
    byLevel.set(attempt.level_id, current);
  }
  const levelIds = [...byLevel.keys()];
  const { data: levelRows, error: levelsError } = levelIds.length
    ? await supabase.from('game_levels').select('id,level_number,title_ar,mode_id').in('id', levelIds)
    : { data: [], error: null };
  if (levelsError) throw levelsError;
  const levelMap = new Map((levelRows ?? []).map((level) => [level.id, level]));
  const hardest = [...byLevel.entries()]
    .filter(([, metrics]) => metrics.attempts >= 5)
    .map(([id, metrics]) => ({ id, ...metrics, level: levelMap.get(id), rate: metrics.completed / metrics.attempts }))
    .sort((a, b) => a.rate - b.rate || b.attempts - a.attempts)
    .slice(0, 10);
  const verifiedPurchases = purchases.filter((purchase) => purchase.status === 'verified');
  const revenueByCurrency = new Map();
  for (const purchase of verifiedPurchases) {
    const currency = purchase.currency_code || 'غير محدد';
    revenueByCurrency.set(currency, (revenueByCurrency.get(currency) ?? 0) + Number(purchase.amount_minor ?? 0));
  }
  const revenueText = revenueByCurrency.size
    ? [...revenueByCurrency.entries()].map(([currency, amount]) => `${amount.toLocaleString('ar')} ${escapeHtml(currency)} (وحدات صغرى)`).join(' · ')
    : 'لا توجد مشتريات موثقة في الفترة';
  const completionRate = attempts.length ? Math.round(completed / attempts.length * 100) : 0;
  target.innerHTML = `
    <div class="section-heading"><div><h2>تحليلات الأداء · آخر ٣٠ يوماً</h2><p class="muted">تُحسب المؤشرات من المحاولات المقبولة والنشاط اليومي والمشتريات الموثقة فقط. البيانات المعروضة محدودة بآخر ١٠ آلاف محاولة و١٠ آلاف عملية شراء.</p></div><span class="metric-chip">${new Date(since).toLocaleDateString('ar')} – الآن</span></div>
    <div class="stat-grid">
      <article class="stat-card"><span>لاعبون نشطون بالفترة</span><strong>${activePlayerIds.size.toLocaleString('ar')}</strong></article>
      <article class="stat-card"><span>ملفات اللاعبين النشطة حالياً</span><strong>${Number(playerCountResult.count ?? 0).toLocaleString('ar')}</strong></article>
      <article class="stat-card"><span>المحاولات المقبولة</span><strong>${attempts.length.toLocaleString('ar')}</strong></article>
      <article class="stat-card"><span>المراحل المكتملة</span><strong>${completed.toLocaleString('ar')}</strong></article>
      <article class="stat-card"><span>نسبة إكمال المحاولات</span><strong>${completionRate.toLocaleString('ar')}٪</strong></article>
      <article class="stat-card"><span>المشتريات الموثقة</span><strong>${verifiedPurchases.length.toLocaleString('ar')}</strong></article>
    </div>
    <section class="section-card"><div class="section-heading"><div><h3>نشاط يومي · آخر ١٤ يوماً</h3><p class="muted">عدد اللاعبين الفريدين الذين سجلوا نشاطاً في كل يوم.</p></div></div><div class="activity-chart">${bars}</div></section>
    <div class="dashboard-grid">
      <section class="section-card"><h3>المراحل التي تحتاج مراجعة</h3><p class="muted">أقل معدلات إكمال بين المراحل التي لديها خمس محاولات مقبولة على الأقل. لا يعني ذلك وجود خطأ مؤكد في المرحلة.</p><div class="table-card"><table><thead><tr><th>المرحلة</th><th>المحاولات</th><th>الإكمال</th></tr></thead><tbody>
        ${hardest.map((item) => `<tr><td><strong>${escapeHtml(item.level?.title_ar ?? `مرحلة ${item.level?.level_number ?? ''}`)}</strong><small>${escapeHtml(String(item.id).slice(0, 8))}…</small></td><td>${item.attempts.toLocaleString('ar')}</td><td>${Math.round(item.rate * 100).toLocaleString('ar')}٪</td></tr>`).join('') || '<tr><td colspan="3">لا توجد عينة كافية بعد.</td></tr>'}
      </tbody></table></div></section>
      <section class="section-card"><h3>المشتريات الموثقة حسب العملة</h3><p class="muted">القيمة معروضة بوحداتها الصغرى كما وردت في سجلات الدفع، ولا يتم تحويل العملات أو افتراض عدد المنازل العشرية.</p><p><strong>${revenueText}</strong></p><div class="health-row"><span>عمليات موثقة</span><strong>${verifiedPurchases.length.toLocaleString('ar')}</strong></div><div class="health-row"><span>كل العمليات خلال الفترة</span><strong>${purchases.length.toLocaleString('ar')}</strong></div></section>
    </div>`;
}

async function renderAdminTeam(target) {
  const canManage = role === 'owner';
  const { data, error } = await supabase.from('admin_members')
    .select('user_id,role,is_active,created_at').order('created_at', { ascending: true });
  if (error) throw error;
  const members = data ?? [];
  const roles = ['owner', 'admin', 'content_editor', 'analyst', 'support'];
  target.innerHTML = `
    <div class="section-heading"><div><h2>فريق الإدارة والصلاحيات</h2><p class="muted">إدارة الوصول إلى لوحة العبقري حسب الدور. لا تُنشأ حسابات دخول من هنا؛ أضف UUID لحساب موجود ومسجل في Supabase Auth.</p></div></div>
    <div class="warning">هذه الصفحة للمالك فقط عند إجراء التغييرات. لا تشارك Service Role Key. تعطيل العضوية يمنع الحساب من دخول لوحة الإدارة ولا يحذف حسابه أو بياناته.</div>
    ${canManage ? `<form id="admin-member-add" class="form-card grid-form"><label>معرّف حساب Auth (UUID)<input name="user_id" required placeholder="xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"/></label><label>الدور<select name="role">${roles.map((value) => `<option value="${value}">${value}</option>`).join('')}</select></label><label>الحالة<select name="is_active"><option value="true">نشط</option><option value="false">معطّل</option></select></label><button class="primary">إضافة / تحديث صلاحية</button></form>` : '<div class="warning">عرض فقط. تعديل أعضاء الإدارة متاح للمالك الأساسي.</div>'}
    <div class="table-card"><table><thead><tr><th>معرّف المستخدم</th><th>الدور</th><th>الحالة</th><th>تاريخ الإضافة</th>${canManage ? '<th>حفظ التغيير</th>' : ''}</tr></thead><tbody>
      ${members.map((member) => `<tr><td><code>${escapeHtml(member.user_id)}</code></td><td>${canManage ? `<select data-member-role="${member.user_id}">${roles.map((value) => `<option value="${value}" ${member.role === value ? 'selected' : ''}>${value}</option>`).join('')}</select>` : escapeHtml(member.role)}</td><td>${canManage ? `<select data-member-active="${member.user_id}"><option value="true" ${member.is_active ? 'selected' : ''}>نشط</option><option value="false" ${!member.is_active ? 'selected' : ''}>معطّل</option></select>` : member.is_active ? 'نشط' : 'معطّل'}</td><td>${new Date(member.created_at).toLocaleString('ar')}</td>${canManage ? `<td><button class="small-action" data-save-member="${member.user_id}">حفظ</button></td>` : ''}</tr>`).join('') || `<tr><td colspan="${canManage ? 5 : 4}">لا يوجد أعضاء.</td></tr>`}
    </tbody></table></div>`;
  if (!canManage) return;
  const saveMember = async (userId, nextRole, isActive) => {
    setBusy(true);
    const { data: result, error: saveError } = await supabase.rpc('admin_manage_member', {
      p_target_user_id: userId, p_role: nextRole, p_is_active: isActive,
    });
    setBusy(false);
    if (saveError) return notify(saveError.message, true);
    if (!result?.ok) return notify('لم يتم تأكيد تحديث العضوية.', true);
    notify('تم تحديث صلاحيات عضو الإدارة وتسجيل العملية.');
    await loadTab('team');
  };
  document.querySelector('#admin-member-add')?.addEventListener('submit', async (event) => {
    event.preventDefault();
    const values = new FormData(event.currentTarget);
    const userId = String(values.get('user_id') ?? '').trim();
    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(userId)) return notify('أدخل UUID صالحاً لحساب موجود.', true);
    await saveMember(userId, String(values.get('role')), values.get('is_active') === 'true');
  });
  document.querySelectorAll('[data-save-member]').forEach((button) => button.addEventListener('click', async () => {
    const userId = button.dataset.saveMember;
    const nextRole = document.querySelector(`[data-member-role="${userId}"]`)?.value;
    const isActive = document.querySelector(`[data-member-active="${userId}"]`)?.value === 'true';
    if (!roles.includes(nextRole)) return notify('الدور المحدد غير صالح.', true);
    if (!window.confirm('تأكيد تعديل صلاحيات هذا الحساب؟')) return;
    await saveMember(userId, nextRole, isActive);
  }));
}

async function loadWorldModeData() {
  const [{ data: worlds, error: worldError }, { data: modes, error: modeError }] = await Promise.all([
    supabase.from('game_worlds').select('*').order('sort_order'),
    supabase.from('game_modes').select('id,world_id,slug,mode_key,title_ar,status,engine_version').order('sort_order'),
  ]);
  if (worldError) throw worldError;
  if (modeError) throw modeError;
  cachedWorlds = worlds ?? [];
  cachedModes = modes ?? [];
}

async function renderWorlds(target) {
  await loadWorldModeData();
  target.innerHTML = `
    <div class="section-heading"><div><h2>العوالم</h2><p class="muted">إدارة أسماء العوالم وحالات النشر وأنماط اللعب المرتبطة بها.</p></div></div>
    <form id="world-form" class="form-card grid-form">
      <label>المعرّف التقني (slug)<input name="slug" pattern="[a-z0-9-]+" required placeholder="science-world" /></label>
      <label>الاسم العربي<input name="title_ar" required maxlength="80" /></label>
      <label>الاسم الإنجليزي<input name="title_en" maxlength="80" /></label>
      <label>الوصف العربي<input name="description_ar" maxlength="240" /></label>
      <label>رابط غلاف العالم العام<input name="cover_asset_path" type="url" maxlength="2048" placeholder="انسخ الرابط من مكتبة الوسائط" /></label>
      <label>ترتيب العرض<input name="sort_order" type="number" min="0" value="10" /></label>
      <button class="primary">إضافة عالم مع نمط لعب</button>
    </form>
    <div class="table-card"><table><thead><tr><th>العالم</th><th>الغلاف</th><th>Slug</th><th>أنماط اللعب</th><th>الحالة</th><th>الإجراء</th></tr></thead><tbody>
      ${cachedWorlds.map((world) => `<tr><td><strong>${escapeHtml(world.title_ar)}</strong><small>${escapeHtml(world.title_en ?? '')}</small></td><td>${world.cover_asset_path ? `<a href="${escapeHtml(world.cover_asset_path)}" target="_blank" rel="noopener">معاينة</a>` : 'بدون غلاف'}<button class="small-action" data-edit-world-cover="${world.id}">تعديل</button></td><td><code>${escapeHtml(world.slug)}</code></td><td>${cachedModes.filter((mode) => mode.world_id === world.id).length}</td><td>${statusBadge(world.status)}</td><td><button class="small-action" data-toggle-world="${world.id}" data-status="${world.status}">${world.status === 'published' ? 'إلغاء النشر' : 'نشر'}</button></td></tr>`).join('')}
    </tbody></table></div>`;
  document.querySelector('#world-form').addEventListener('submit', async (event) => {
    event.preventDefault();
    const data = Object.fromEntries(new FormData(event.currentTarget));
    const slug = String(data.slug).trim().toLowerCase();
    if (!/^[a-z0-9-]{2,60}$/.test(slug)) return notify('صيغة slug غير صحيحة.', true);
    setBusy(true);
    const { data: world, error } = await supabase.from('game_worlds').insert({
      slug, title_ar: data.title_ar, title_en: data.title_en || null,
      description_ar: data.description_ar || null, cover_asset_path: data.cover_asset_path || null,
      sort_order: Number(data.sort_order), status: 'draft',
    }).select('id').single();
    if (error) { setBusy(false); return notify(error.message, true); }
    const { error: modeError } = await supabase.from('game_modes').insert({
      world_id: world.id, slug, mode_key: slug.replaceAll('-', '_'),
      title_ar: data.title_ar, title_en: data.title_en || null, status: 'draft', sort_order: Number(data.sort_order),
    });
    setBusy(false);
    if (modeError) return notify(`أُنشئ العالم لكن تعذر إنشاء نمط اللعب: ${modeError.message}`, true);
    notify('تم إنشاء العالم ونمط اللعب كمسودة.');
    await renderWorlds(target);
  });
  document.querySelectorAll('[data-edit-world-cover]').forEach((button) => button.addEventListener('click', async () => {
    const world = cachedWorlds.find((item) => item.id === button.dataset.editWorldCover);
    if (!world) return;
    const nextUrl = window.prompt('الصق رابط HTTPS من مكتبة الوسائط. اتركه فارغاً لإزالة الغلاف:', world.cover_asset_path ?? '');
    if (nextUrl == null) return;
    const cover = nextUrl.trim();
    if (cover && !/^https:\/\//i.test(cover)) return notify('يجب أن يبدأ رابط الغلاف بـ https://.', true);
    const { error: coverError } = await supabase.from('game_worlds')
      .update({ cover_asset_path: cover || null }).eq('id', world.id);
    if (coverError) return notify(coverError.message, true);
    notify('تم تحديث غلاف العالم. سيظهر للاعبين الذين يستخدمون المحتوى المنشور بعد تحديث الكتالوج.');
    await loadTab('worlds');
  }));
  document.querySelectorAll('[data-toggle-world]').forEach((button) => button.addEventListener('click', async () => {
    const worldId = button.dataset.toggleWorld;
    const status = button.dataset.status === 'published' ? 'draft' : 'published';
    if (status === 'draft') {
      const { data: publishedModes, error: childError } = await supabase.from('game_modes')
        .select('id').eq('world_id', worldId).eq('status', 'published').limit(1);
      if (childError) return notify(childError.message, true);
      if ((publishedModes ?? []).length) {
        return notify('لا يمكن إخفاء العالم قبل إلغاء نشر أنماط اللعب التابعة له. ابدأ بإخفاء الأنماط ثم أعد المحاولة.', true);
      }
      const { data: modes, error: modesError } = await supabase.from('game_modes').select('id').eq('world_id', worldId);
      if (modesError) return notify(modesError.message, true);
      const modeIds = (modes ?? []).map((item) => item.id);
      if (modeIds.length) {
        const { data: publishedLevels, error: levelError } = await supabase.from('game_levels')
          .select('id').in('mode_id', modeIds).eq('status', 'published').limit(1);
        if (levelError) return notify(levelError.message, true);
        if ((publishedLevels ?? []).length) {
          return notify('توجد مراحل منشورة ضمن هذا العالم. ألغِ نشر المراحل والأنماط التابعة أولاً.', true);
        }
      }
    }
    setBusy(true);
    const { data: publication, error } = await supabase.rpc('admin_set_world_publication', {
      p_world_id: worldId,
      p_status: status,
    });
    setBusy(false);
    if (error) return notify(error.message, true);
    if (!publication?.ok) return notify('لم يتم تأكيد تغيير حالة العالم.', true);
    notify(status === 'published' ? 'تم نشر العالم وأنماطه في عملية واحدة.' : 'تم إخفاء العالم بعد التأكد من عدم وجود أبناء منشورين.');
    await renderWorlds(target);
  }));
}

function statusBadge(status) {
  const label = { published: 'منشور', draft: 'مسودة', archived: 'مؤرشف' }[status] ?? status;
  return `<span class="status ${escapeHtml(status)}">${escapeHtml(label)}</span>`;
}

async function renderLevels(target) {
  await loadWorldModeData();
  const { data: levels, error } = await supabase.from('game_levels')
    .select('id,mode_id,level_number,title_ar,difficulty,status,content_version,game_modes(title_ar,game_worlds(title_ar))')
    .order('level_number').limit(1000);
  if (error) throw error;
  target.innerHTML = `
    <div class="section-heading"><div><h2>المراحل</h2><p class="muted">يمكنك إنشاء مرحلة جديدة أو تعديل محتواها بصيغة JSON والتحكم في نشرها.</p></div><button id="new-level" class="primary">+ مرحلة جديدة</button></div>
    <div class="table-card"><table><thead><tr><th>المرحلة</th><th>العالم / النمط</th><th>الصعوبة</th><th>الإصدار</th><th>الحالة</th><th></th></tr></thead><tbody>
      ${(levels ?? []).map((level) => `<tr><td><strong>${escapeHtml(level.title_ar ?? `مرحلة ${level.level_number}`)}</strong><small>#${level.level_number}</small></td><td>${escapeHtml(level.game_modes?.game_worlds?.title_ar ?? '')} / ${escapeHtml(level.game_modes?.title_ar ?? '')}</td><td>${escapeHtml(level.difficulty)}</td><td>${level.content_version}</td><td>${statusBadge(level.status)}</td><td><button class="small-action" data-edit-level="${level.id}">تحرير</button></td></tr>`).join('')}
    </tbody></table></div>
    <dialog id="level-dialog" class="dialog"><form id="level-form" method="dialog"><div class="dialog-head"><h3 id="level-dialog-title">تحرير مرحلة</h3><button type="button" class="icon-action" id="close-dialog">✕</button></div><input type="hidden" name="id"/><label>نمط اللعب<select name="mode_id" required>${cachedModes.map((mode) => `<option value="${mode.id}">${escapeHtml(mode.title_ar)} · ${escapeHtml(mode.mode_key)}</option>`).join('')}</select></label><div class="two-col"><label>رقم المرحلة<input name="level_number" type="number" min="1" required /></label><label>الصعوبة<select name="difficulty"><option value="easy">سهل</option><option value="medium">متوسط</option><option value="hard">صعب</option><option value="expert">خبير</option></select></label></div><label>العنوان العربي<input name="title_ar" maxlength="120" /></label><label>صورة المرحلة (اختياري)<input name="image_url" type="url" maxlength="2048" placeholder="انسخ رابط الصورة من مكتبة الوسائط" /></label><label>محتوى المرحلة JSON<textarea name="content" rows="12" spellcheck="false" required></textarea></label><p class="fine-print">أنواع المحتوى المدعومة: memory (pairs)، choice (question/options/answer)، word (letters/answer/clue_ar/emoji)، sequence (sequence/options/answer)، ordering (items/answer arrays)، matching (pairs of left/right objects)، arithmetic (expression/answer)، اكتشف الاختلاف (grid_size/reference_tiles/target_tiles/difference_indices)، شفرة الكنز (code_length/clues/answer)، deduction (premises/options/deduction)، pattern (grid_size/symbols/grid/missing/row_step/column_step/offset/options/answer). يجب أن يطابق المحتوى محرك Flutter.</p><div class="dialog-actions"><button type="submit" class="primary">حفظ كمسودة</button><button type="button" class="secondary" id="publish-level">نشر المرحلة</button></div></form></dialog>`;
  const dialog = document.querySelector('#level-dialog');
  const form = document.querySelector('#level-form');
  document.querySelector('#close-dialog').addEventListener('click', () => dialog.close());
  document.querySelector('#new-level').addEventListener('click', () => {
    form.reset(); form.elements.id.value = ''; dialog.dataset.assetManifest = '[]'; document.querySelector('#level-dialog-title').textContent = 'إنشاء مرحلة'; dialog.showModal();
  });
  document.querySelectorAll('[data-edit-level]').forEach((button) => button.addEventListener('click', async () => {
    const id = button.dataset.editLevel;
    const [{ data: level, error: levelError }, { data: body, error: bodyError }] = await Promise.all([
      supabase.from('game_levels').select('*').eq('id', id).single(),
      supabase.from('level_content').select('content,asset_manifest').eq('level_id', id).single(),
    ]);
    if (levelError || bodyError) return notify(levelError?.message ?? bodyError?.message ?? 'تعذر جلب المرحلة.', true);
    form.elements.id.value = id;
    form.elements.mode_id.value = level.mode_id;
    form.elements.level_number.value = level.level_number;
    form.elements.difficulty.value = level.difficulty;
    form.elements.title_ar.value = level.title_ar ?? '';
    form.elements.image_url.value = body.content?.image_url ?? '';
    form.elements.content.value = JSON.stringify(body.content, null, 2);
    dialog.dataset.assetManifest = JSON.stringify(body.asset_manifest ?? []);
    document.querySelector('#level-dialog-title').textContent = `تحرير المرحلة ${level.level_number}`;
    dialog.dataset.levelId = id;
    dialog.showModal();
  }));
  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    await saveLevel(form, false);
  });
  document.querySelector('#publish-level').addEventListener('click', () => saveLevel(form, true));
  async function saveLevel(currentForm, publish) {
    const data = Object.fromEntries(new FormData(currentForm));
    let content;
    try { content = JSON.parse(data.content); } catch { return notify('محتوى JSON غير صالح.', true); }
    if (!content || typeof content !== 'object' || Array.isArray(content) || !['memory', 'choice', 'word', 'sequence', 'ordering', 'matching', 'arithmetic', 'spot_difference', 'code_breaker', 'deduction', 'pattern'].includes(content.kind)) return notify('نوع المرحلة غير مدعوم في التطبيق الحالي.', true);
    const imageUrl = String(data.image_url ?? '').trim();
    if (imageUrl && (!/^https:\/\//i.test(imageUrl) || imageUrl.length > 2048)) return notify('رابط صورة المرحلة يجب أن يبدأ بـ https://.', true);
    if (imageUrl) content.image_url = imageUrl;
    else delete content.image_url;
    if (content.kind === 'choice' && (typeof content.question !== 'string' || !content.question.trim() || typeof content.answer !== 'string' || !Array.isArray(content.options) || content.options.length < 3 || content.options.length > 6 || content.options.some((option) => typeof option !== 'string' || !option.trim()) || new Set(content.options).size !== content.options.length || !content.options.includes(content.answer))) return notify('مرحلة الاختيار تحتاج سؤالاً واضحاً و٣ إلى ٦ خيارات نصية مختلفة وإجابة موجودة ضمن الخيارات.', true);
    if (content.kind === 'word' && (typeof content.answer !== 'string' || !content.answer.trim() || [...content.answer].length < 3 || [...content.answer].length > 8 || !Array.isArray(content.letters) || content.letters.length !== [...content.answer].length || content.letters.some((letter) => typeof letter !== 'string' || [...letter].length !== 1) || [...content.letters].sort().join('\u0000') !== [...content.answer].sort().join('\u0000') || typeof content.clue_ar !== 'string' || !content.clue_ar.trim() || typeof content.emoji !== 'string' || !content.emoji.trim())) return notify('مرحلة الكلمات تحتاج وصفاً ورمزاً وحروفاً منفصلة تطابق الكلمة المستهدفة.', true);
    if (content.kind === 'memory' && (!Array.isArray(content.pairs) || content.pairs.length < 3 || new Set(content.pairs).size !== content.pairs.length)) return notify('مرحلة الذاكرة تحتاج ثلاثة أزواج مختلفة على الأقل.', true);
    if (content.kind === 'sequence' && (!Array.isArray(content.sequence) || content.sequence.length < 3 || content.sequence.length > 7 || content.sequence.some((item) => typeof item !== 'string' || !item.trim()) || !Array.isArray(content.options) || content.options.length < 3 || content.options.length > 6 || content.options.some((item) => typeof item !== 'string' || !item.trim()) || new Set(content.options).size !== content.options.length || typeof content.answer !== 'string' || !content.options.includes(content.answer))) return notify('مرحلة المتتاليات تحتاج ٣ إلى ٧ عناصر، و٣ إلى ٦ خيارات مختلفة، وإجابة ضمن الخيارات.', true);
    if (content.kind === 'arithmetic') { const expected = evaluateArithmeticExpression(content.expression); const answerText = content.answer; const declared = typeof answerText === 'string' && /^-?(?:\d+(?:\.\d+)?|\.\d+)$/.test(answerText) ? Number(answerText) : NaN; if (expected === null || !Number.isFinite(declared) || Math.abs(expected - declared) > 1e-9) return notify('التعبير الحسابي غير صالح أو أن الإجابة لا تطابق ناتجه. راجع الأقواس وأولوية العمليات.', true); }
    if (content.kind === 'spot_difference' && !isValidSpotDifferenceContent(content)) return notify('مرحلة اكتشف الاختلاف تحتاج شبكتين متساويتين مع اختلافين إلى أربعة اختلافات معلنة بدقة.', true);
    if (content.kind === 'code_breaker' && !isValidCodeBreakerContent(content)) return notify('مرحلة شفرة الكنز تحتاج شيفرة فريدة من أربعة أرقام وأدلة تنتج حلاً واحداً فقط.', true);
    if (content.kind === 'deduction' && resolveDeductionConclusion(content) === null) return notify('مرحلة الاستنتاج تحتاج مقدمات صحيحة وبنية استدلال متوافقة وخيارات فريدة وإجابة تطابق النتيجة المستنتجة.', true);
    if (content.kind === 'pattern' && !isValidPatternContent(content)) return notify('مرحلة اكتشاف الأنماط تحتاج شبكة دورية صحيحة، وخانة ناقصة واحدة، وخيارات فريدة تتضمن الرمز المستنتج.', true);
    if (content.kind === 'matching') {
      const pairs = content.pairs;
      const validPairs = Array.isArray(pairs) && pairs.length >= 3 && pairs.length <= 6 &&
        pairs.every((pair) => pair && typeof pair.left === 'string' && pair.left.trim() && pair.left.length <= 100 &&
          typeof pair.right === 'string' && pair.right.trim() && pair.right.length <= 100);
      if (!validPairs || new Set(pairs.map((pair) => pair.left.trim())).size !== pairs.length ||
          new Set(pairs.map((pair) => pair.right.trim())).size !== pairs.length) {
        return notify('مرحلة المطابقة تحتاج ٣ إلى ٦ أزواج، مع قيمة فريدة وغير فارغة في كل جانب.', true);
      }
    }
    if (content.kind === 'ordering' && (!Array.isArray(content.items) || content.items.length < 3 || content.items.length > 6 || content.items.some((item) => typeof item !== 'string' || !item.trim()) || new Set(content.items).size !== content.items.length || !Array.isArray(content.answer) || content.answer.length !== content.items.length || content.answer.some((item) => typeof item !== 'string' || !item.trim()) || new Set(content.answer).size !== content.answer.length || [...content.items].sort().join('\u0000') !== [...content.answer].sort().join('\u0000'))) return notify('مرحلة الترتيب تحتاج ٣ إلى ٦ عناصر مختلفة، وإجابة تحتوي العناصر نفسها بترتيب صحيح.', true);
    setBusy(true);
    let id = data.id;
    if (!id) {
      const { data: created, error: createError } = await supabase.from('game_levels').insert({
        mode_id: data.mode_id, level_number: Number(data.level_number), title_ar: data.title_ar || null,
        difficulty: data.difficulty, status: 'draft', content_version: 1,
      }).select('id').single();
      if (createError) { setBusy(false); return notify(createError.message, true); }
      id = created.id;
    } else {
      const { error: updateError } = await supabase.from('game_levels').update({
        title_ar: data.title_ar || null, difficulty: data.difficulty,
        content_version: (levels.find((item) => item.id === id)?.content_version ?? 1) + 1,
        status: 'draft',
      }).eq('id', id);
      if (updateError) { setBusy(false); return notify(updateError.message, true); }
    }
    const { error: contentError } = await supabase.from('level_content').upsert({
      level_id: id, schema_version: 1, content,
      asset_manifest: JSON.parse(dialog.dataset.assetManifest || '[]'),
    }, { onConflict: 'level_id' });
    if (contentError) { setBusy(false); return notify(contentError.message, true); }
    if (publish) {
      const { error: publishError } = await supabase.from('game_levels').update({ status: 'published', published_at: new Date().toISOString() }).eq('id', id);
      if (publishError) { setBusy(false); return notify(publishError.message, true); }
    }
    setBusy(false);
    dialog.close();
    notify(publish ? 'تم حفظ ونشر المرحلة.' : 'تم حفظ المرحلة كمسودة.');
    await renderLevels(target);
  }
}

async function renderPlayers(target) {
  const { data, error } = await supabase.from('player_profiles')
    .select('id,display_name,player_kind,is_active,created_at')
    .order('created_at', { ascending: false })
    .limit(500);
  if (error) throw error;
  const rows = data ?? [];
  const canManage = ['owner', 'admin'].includes(role);
  const { data: walletRows, error: walletError } = rows.length
    ? await supabase.from('player_wallets').select('player_id,coins_balance,gems_balance,xp_balance').in('player_id', rows.map((row) => row.id))
    : { data: [], error: null };
  if (walletError) throw walletError;
  const wallets = new Map((walletRows ?? []).map((wallet) => [wallet.player_id, wallet]));
  target.innerHTML = `
    <div class="section-heading"><div><h2>ملفات اللاعبين</h2><p class="muted">عرض اللاعبين والتقدم والأرصدة. لا تعرض الصفحة البريد أو معرّف ولي الأمر؛ تعديلات الرصيد تمر عبر Backend وتُسجّل في سجل التدقيق.</p></div></div>
    <div class="warning">التعطيل يمنع الملف من بدء محاولات جديدة مع الاحتفاظ بالتقدم والمحفظة. لا تحذف هذه الشاشة حسابات Auth أو بيانات اللاعب نهائياً.</div>
    <label class="search-field">بحث بالاسم<input id="player-search" type="search" placeholder="اكتب اسم اللاعب" /></label>
    <div class="table-card"><table><thead><tr><th>اللاعب</th><th>النوع</th><th>العملات</th><th>الجواهر</th><th>XP</th><th>تاريخ الإنشاء</th><th>الحالة</th><th>الإجراء</th></tr></thead><tbody>
      ${rows.map((row) => `<tr data-player-row data-search="${escapeHtml(String(row.display_name ?? '').toLocaleLowerCase())}"><td><strong>${escapeHtml(row.display_name)}</strong><small>${escapeHtml(String(row.id).slice(0, 8))}…</small></td><td>${row.player_kind === 'child' ? 'ملف طفل' : 'ملف بالغ'}</td><td>${Number(wallets.get(row.id)?.coins_balance ?? 0).toLocaleString('ar')}</td><td>${Number(wallets.get(row.id)?.gems_balance ?? 0).toLocaleString('ar')}</td><td>${Number(wallets.get(row.id)?.xp_balance ?? 0).toLocaleString('ar')}</td><td>${new Date(row.created_at).toLocaleString('ar')}</td><td>${row.is_active ? '<span class="status published">نشط</span>' : '<span class="status draft">معطل</span>'}</td><td>${canManage ? `<button class="small-action" data-player-active="${row.id}" data-next-active="${!row.is_active}" ${API_BASE_URL ? '' : 'disabled'}>${row.is_active ? 'تعطيل' : 'إعادة تفعيل'}</button> <button class="small-action" data-wallet-adjust="${row.id}" ${API_BASE_URL ? '' : 'disabled'}>تعديل الرصيد</button>` : 'قراءة فقط'}</td></tr>`).join('')}
    </tbody></table></div>
    <p class="muted fine-print">تعرض الصفحة أحدث 500 ملف فقط. استخدم قاعدة البيانات/تقارير الإدارة للتحقيقات المؤسسية واسعة النطاق. ${API_BASE_URL ? '' : 'إعداد VITE_API_BASE_URL غير موجود؛ لذلك إجراءات التفعيل معطلة.'}</p>`;

  document.querySelector('#player-search')?.addEventListener('input', (event) => {
    const query = String(event.currentTarget.value ?? '').trim().toLocaleLowerCase();
    document.querySelectorAll('[data-player-row]').forEach((row) => {
      row.hidden = !String(row.dataset.search ?? '').includes(query);
    });
  });
  if (!canManage || !API_BASE_URL) return;
  document.querySelectorAll('[data-player-active]').forEach((button) => button.addEventListener('click', async () => {
    const isActive = button.dataset.nextActive === 'true';
    const action = isActive ? 'إعادة تفعيل' : 'تعطيل';
    if (!window.confirm(`هل تريد ${action} هذا الملف؟ سيبقى تقدمه ومحفظته محفوظين.`)) return;
    const reason = window.prompt(`اكتب سبب ${action} (3 إلى 250 حرفاً). سيظهر في سجل التدقيق:`)?.trim();
    if (!reason || reason.length < 3 || reason.length > 250) return notify('أدخل سبباً واضحاً بين 3 و250 حرفاً.', true);
    const token = session?.access_token;
    if (!token) return notify('انتهت الجلسة؛ سجّل الدخول مرة أخرى.', true);
    setBusy(true);
    try {
      const response = await fetch(`${API_BASE_URL}/api/v1/admin/players/status`, {
        method: 'POST',
        headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ playerId: button.dataset.playerActive, isActive, reason }),
      });
      const result = await response.json().catch(() => ({}));
      if (!response.ok) throw new Error(result.error ?? `HTTP ${response.status}`);
      notify(isActive ? 'تمت إعادة تفعيل الملف.' : 'تم تعطيل الملف، وحُفظ السبب في سجل التدقيق.');
      await loadTab('players');
    } catch (error) {
      notify(error.message ?? 'تعذر تحديث حالة الملف.', true);
    } finally {
      setBusy(false);
    }
  }));
  document.querySelectorAll('[data-wallet-adjust]').forEach((button) => button.addEventListener('click', async () => {
    const currency = window.prompt('نوع الرصيد: coins أو gems أو xp', 'coins')?.trim();
    if (!['coins', 'gems', 'xp'].includes(currency)) return notify('نوع الرصيد غير صالح.', true);
    const amountText = window.prompt('أدخل قيمة التعديل: موجب للمنح وسالب للخصم.', '100');
    if (amountText == null || !/^-?\d+$/.test(amountText.trim())) return notify('أدخل رقماً صحيحاً.', true);
    const amount = Number(amountText);
    if (!Number.isSafeInteger(amount) || amount === 0 || Math.abs(amount) > 1_000_000) return notify('القيمة خارج النطاق المسموح.', true);
    const reason = window.prompt('سبب التعديل (سيظهر في سجل التدقيق):')?.trim();
    if (!reason || reason.length < 3 || reason.length > 250) return notify('اكتب سبباً من 3 إلى 250 حرفاً.', true);
    const token = session?.access_token;
    if (!token) return notify('انتهت الجلسة؛ سجّل الدخول مجدداً.', true);
    const walletRequest = { playerId: button.dataset.walletAdjust, currency, amount, reason };
    const walletFingerprint = JSON.stringify(walletRequest);
    if (button.dataset.walletFingerprint !== walletFingerprint || !button.dataset.walletRequestId) {
      button.dataset.walletFingerprint = walletFingerprint;
      button.dataset.walletRequestId = crypto.randomUUID();
    }
    const requestId = button.dataset.walletRequestId;
    setBusy(true);
    try {
      const response = await fetch(`${API_BASE_URL}/api/v1/admin/wallet/adjust`, {
        method: 'POST', headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ ...walletRequest, requestId }),
      });
      const result = await response.json().catch(() => ({}));
      if (!response.ok) throw new Error(result.error ?? `HTTP ${response.status}`);
      delete button.dataset.walletFingerprint;
      delete button.dataset.walletRequestId;
      notify('تم تحديث الرصيد وتسجيل العملية في سجل التدقيق.');
      await loadTab('players');
    } catch (error) { notify(error.message ?? 'تعذر تعديل الرصيد.', true); }
    finally { setBusy(false); }
  }));
}

async function renderAchievements(target) {
  const { data, error } = await supabase.from('achievements')
    .select('id,code,title_ar,description_ar,status,criteria').order('code');
  if (error) throw error;
  target.innerHTML = `
    <div class="section-heading"><div><h2>الإنجازات</h2><p class="muted">تحرير نصوص الإنجازات وحالة النشر. رموز الإنجازات وقواعد منحها يظلّان ثابتين حتى لا تتعارض مع منطق التحقق في الخادم.</p></div></div>
    <div class="table-card"><table><thead><tr><th>الإنجاز</th><th>الرمز</th><th>القاعدة</th><th>الحالة</th><th></th></tr></thead><tbody>
      ${(data ?? []).map((item) => `<tr><td><strong>${escapeHtml(item.title_ar)}</strong><small>${escapeHtml(item.description_ar ?? '')}</small></td><td><code>${escapeHtml(item.code)}</code></td><td><code>${escapeHtml(JSON.stringify(item.criteria ?? {}))}</code></td><td>${statusBadge(item.status)}</td><td><button class="small-action" data-edit-achievement="${item.id}">تحرير</button></td></tr>`).join('')}
    </tbody></table></div>
    <dialog id="achievement-dialog" class="dialog"><form id="achievement-form" method="dialog">
      <div class="dialog-head"><h3>تحرير الإنجاز</h3><button type="button" class="icon-action" id="achievement-close">✕</button></div>
      <input type="hidden" name="id"/>
      <label>العنوان<input name="title_ar" maxlength="120" required/></label>
      <label>الوصف<textarea name="description_ar" rows="3" maxlength="500"></textarea></label>
      <label>الحالة<select name="status"><option value="published">منشور</option><option value="draft">مسودة</option><option value="archived">مؤرشف</option></select></label>
      <div class="dialog-actions"><button class="primary" type="submit">حفظ</button></div>
    </form></dialog>`;
  const dialog = document.querySelector('#achievement-dialog');
  const form = document.querySelector('#achievement-form');
  document.querySelector('#achievement-close').addEventListener('click', () => dialog.close());
  document.querySelectorAll('[data-edit-achievement]').forEach((button) => button.addEventListener('click', () => {
    const item = (data ?? []).find((row) => row.id === button.dataset.editAchievement);
    if (!item) return;
    form.elements.id.value = item.id;
    form.elements.title_ar.value = item.title_ar ?? '';
    form.elements.description_ar.value = item.description_ar ?? '';
    form.elements.status.value = item.status ?? 'draft';
    dialog.showModal();
  }));
  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    const values = new FormData(event.currentTarget);
    const { error } = await supabase.from('achievements').update({
      title_ar: values.get('title_ar'),
      description_ar: values.get('description_ar'),
      status: values.get('status'),
    }).eq('id', values.get('id'));
    if (error) return notify(error.message, true);
    dialog.close();
    notify('تم تحديث الإنجاز. تبقى قاعدة منحه على الخادم كما هي.');
    await loadTab('achievements');
  });
}

async function renderProducts(target) {
  const { data, error } = await supabase.from('store_products')
    .select('id,product_key,product_type,title_ar,description_ar,is_active,grants')
    .order('product_key');
  if (error) throw error;
  const cosmetics = (data ?? []).filter((item) => item.product_type === 'cosmetic');
  const canManage = ['owner', 'admin'].includes(role);
  target.innerHTML = `
    <div class="section-heading"><div><h2>المنتجات والمتجر</h2><p class="muted">إدارة العناصر التجميلية التي تُشترى بعملات اللعب. لا يتم تحصيل أي أموال حقيقية من هذا القسم.</p></div></div>
    <div class="warning">مشتريات Google Play أو الدفع عبر الويب غير مفعّلة في هذه الحزمة. لا تُفعّل منتجات مالية قبل إضافة التحقق من إيصالات الدفع على الخادم.</div>
    <div class="table-card"><table><thead><tr><th>المنتج</th><th>التكلفة</th><th>الحالة</th><th></th></tr></thead><tbody>
      ${cosmetics.map((item) => `<tr><td><strong>${escapeHtml(item.title_ar)}</strong><small>${escapeHtml(item.product_key)} · ${escapeHtml(item.description_ar ?? '')}</small></td><td>${Number(item.grants?.coins_cost ?? 0)} عملة</td><td>${item.is_active ? '<span class="status published">نشط</span>' : '<span class="status draft">معطل</span>'}</td><td>${canManage ? `<button class="small-action" data-edit-product="${item.id}">تحرير</button>` : 'قراءة فقط'}</td></tr>`).join('')}
    </tbody></table></div>
    <dialog id="product-dialog" class="dialog"><form id="product-form" method="dialog">
      <div class="dialog-head"><h3>تحرير عنصر تجميلي</h3><button type="button" class="icon-action" id="product-close">✕</button></div>
      <input type="hidden" name="id"/>
      <label>العنوان<input name="title_ar" maxlength="120" required/></label>
      <label>الوصف<textarea name="description_ar" rows="2" maxlength="350"></textarea></label>
      <label>صورة المظهر / الشخصية (اختياري)<input name="image_url" type="url" maxlength="2048" placeholder="رابط صورة من مكتبة الوسائط"/></label>
      <label>تكلفة العملات<input name="coins_cost" type="number" min="1" max="20000" required/></label>
      <label>الحالة<select name="is_active"><option value="true">نشط</option><option value="false">معطل</option></select></label>
      <div class="dialog-actions"><button class="primary" type="submit">حفظ</button></div>
    </form></dialog>`;
  if (!canManage) return;
  const dialog = document.querySelector('#product-dialog');
  const form = document.querySelector('#product-form');
  document.querySelector('#product-close').addEventListener('click', () => dialog.close());
  document.querySelectorAll('[data-edit-product]').forEach((button) => button.addEventListener('click', () => {
    const item = cosmetics.find((row) => row.id === button.dataset.editProduct);
    if (!item) return;
    form.elements.id.value = item.id;
    form.elements.title_ar.value = item.title_ar ?? '';
    form.elements.description_ar.value = item.description_ar ?? '';
    form.elements.image_url.value = item.grants?.image_url ?? '';
    form.elements.coins_cost.value = Number(item.grants?.coins_cost ?? 0);
    form.elements.is_active.value = String(item.is_active);
    dialog.showModal();
  }));
  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    const values = new FormData(event.currentTarget);
    const item = cosmetics.find((row) => row.id === values.get('id'));
    if (!item) return notify('المنتج غير موجود.', true);
    const imageUrl = String(values.get('image_url') ?? '').trim();
    if (imageUrl && (!/^https:\/\//i.test(imageUrl) || imageUrl.length > 2048)) return notify('رابط صورة المظهر يجب أن يبدأ بـ https://.', true);
    const grants = { ...(item.grants ?? {}), coins_cost: Number(values.get('coins_cost')) };
    if (imageUrl) grants.image_url = imageUrl;
    else delete grants.image_url;
    const { error } = await supabase.from('store_products').update({
      title_ar: values.get('title_ar'),
      description_ar: values.get('description_ar'),
      grants,
      is_active: values.get('is_active') === 'true',
    }).eq('id', item.id);
    if (error) return notify(error.message, true);
    dialog.close();
    notify('تم تحديث العنصر التجميلي.');
    await loadTab('products');
  });
}

async function renderNotifications(target) {
  const canManage = ['owner', 'admin'].includes(role);
  const { data, error } = await supabase.from('admin_notification_jobs')
    .select('id,title_ar,body_ar,image_url,audience,scheduled_at,status,recipient_count,created_at,error_code')
    .order('created_at', { ascending: false }).limit(100);
  if (error) throw error;
  target.innerHTML = `
    <div class="section-heading"><div><h2>مركز الإشعارات</h2><p class="muted">أرسل إعلاناً للاعبين النشطين أو لمعرفات ملفات محددة، أو جدوله لوقت لاحق. جميع عمليات الإنشاء مسجلة إدارياً.</p></div></div>
    ${canManage ? `<form id="notification-form" class="form-card grid-form">
      <label>عنوان الإشعار<input name="title" maxlength="100" required /></label>
      <label>الجمهور<select name="audience"><option value="all_active">جميع اللاعبين النشطين</option><option value="selected">لاعبون محددون</option></select></label>
      <label class="notification-recipients" hidden>معرفات اللاعبين (UUID لكل سطر أو مفصولة بفواصل)<textarea name="selectedPlayerIds" rows="3" placeholder="UUID"></textarea></label>
      <label>نص الإشعار<textarea name="body" rows="3" maxlength="1000" required></textarea></label>
      <label>رابط صورة الإشعار (اختياري)<input name="imageUrl" type="url" maxlength="2048" placeholder="الصق رابط صورة من مكتبة الوسائط"/></label>
      <label>موعد الإرسال (اتركه فارغاً للإرسال الآن)<input name="scheduledAt" type="datetime-local" /></label>
      <button class="primary" type="submit" ${API_BASE_URL ? '' : 'disabled'}>حفظ وجدولة الإشعار</button>
    </form>` : '<div class="warning">هذه الصفحة للقراءة فقط؛ إنشاء الإشعارات متاح للمالك والمدير.</div>'}
    <div class="table-card"><table><thead><tr><th>العنوان</th><th>الجمهور</th><th>وقت الجدولة</th><th>الحالة</th><th>عدد المستلمين</th><th>تاريخ الإنشاء</th><th>التسليم</th></tr></thead><tbody>
      ${(data ?? []).map((item) => `<tr><td><strong>${escapeHtml(item.title_ar)}</strong><small>${escapeHtml(item.body_ar)}</small>${item.image_url ? `<a class="notification-image-link" href="${escapeHtml(item.image_url)}" target="_blank" rel="noopener">معاينة الصورة</a>` : ''}</td><td>${item.audience === 'all_active' ? 'الجميع' : 'قائمة محددة'}</td><td>${new Date(item.scheduled_at).toLocaleString('ar')}</td><td><span class="status ${item.status === 'sent' ? 'published' : item.status === 'failed' ? 'archived' : 'draft'}">${item.status === 'sent' ? 'أُرسل' : item.status === 'failed' ? 'فشل' : 'بانتظار الموعد'}</span>${item.error_code ? `<small>${escapeHtml(item.error_code)}</small>` : ''}</td><td>${Number(item.recipient_count ?? 0).toLocaleString('ar')}</td><td>${new Date(item.created_at).toLocaleString('ar')}</td><td><button class="small-action" data-notification-summary="${item.id}">تفاصيل الإرسال</button></td></tr>`).join('')}
    </tbody></table></div>
    <p class="muted fine-print">تُنشأ الرسائل في صندوق اللعبة، ويقوم خادم Node.js بتوسيع الحملات المجدولة وإرسال Push عبر Firebase Cloud Messaging عند ضبط بيانات Firebase وتسجيل أجهزة اللاعبين. صورة الإشعار تظهر داخل صندوق اللعبة.</p>`;
  document.querySelectorAll('[data-notification-summary]').forEach((button) => button.addEventListener('click', async () => {
    if (!API_BASE_URL || !session?.access_token) return notify('إعداد API أو جلسة الدخول غير متاحة.', true);
    button.disabled = true;
    try {
      const response = await fetch(`${API_BASE_URL}/api/v1/admin/notifications/${button.dataset.notificationSummary}/summary`, {
        headers: { Authorization: `Bearer ${session.access_token}` },
      });
      const result = await response.json().catch(() => ({}));
      if (!response.ok) throw new Error(result.error ?? `HTTP ${response.status}`);
      const push = result.push ?? {};
      notify(`صندوق اللعبة: ${Number(result.inboxRecipients ?? 0)} · Push ناجح: ${push.sent ?? 0} · فشل: ${push.failed ?? 0} · ينتظر: ${(push.pending ?? 0) + (push.sending ?? 0)} · متجاوز: ${push.skipped ?? 0}`);
    } catch (summaryError) { notify(summaryError.message ?? 'تعذر قراءة نتائج الإرسال.', true); }
    finally { button.disabled = false; }
  }));
  const form = document.querySelector('#notification-form');
  if (!form) return;
  const audience = form.elements.audience;
  const recipients = form.querySelector('.notification-recipients');
  audience.addEventListener('change', () => { recipients.hidden = audience.value !== 'selected'; });
  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    if (!API_BASE_URL) return notify('إعداد VITE_API_BASE_URL غير موجود.', true);
    const values = new FormData(form);
    const audienceValue = String(values.get('audience'));
    const selectedPlayerIds = String(values.get('selectedPlayerIds') ?? '').split(/[\s,;]+/).map((value) => value.trim()).filter(Boolean);
    const scheduledRaw = String(values.get('scheduledAt') ?? '').trim();
    const payload = {
      title: String(values.get('title') ?? '').trim(),
      body: String(values.get('body') ?? '').trim(),
      imageUrl: String(values.get('imageUrl') ?? '').trim() || null,
      audience: audienceValue,
      selectedPlayerIds: audienceValue === 'selected' ? selectedPlayerIds : [],
      ...(scheduledRaw ? { scheduledAt: new Date(scheduledRaw).toISOString() } : {}),
    };
    if (audienceValue === 'selected' && selectedPlayerIds.length === 0) return notify('أدخل UUID واحداً على الأقل.', true);
    if (payload.imageUrl && (!/^https:\/\//i.test(payload.imageUrl) || payload.imageUrl.length > 2048)) return notify('رابط صورة الإشعار يجب أن يبدأ بـ https://.', true);
    const notificationFingerprint = JSON.stringify(payload);
    if (form.dataset.requestFingerprint !== notificationFingerprint || !form.dataset.requestId) {
      form.dataset.requestFingerprint = notificationFingerprint;
      form.dataset.requestId = crypto.randomUUID();
    }
    payload.requestId = form.dataset.requestId;
    const token = session?.access_token;
    if (!token) return notify('انتهت الجلسة؛ سجّل الدخول مجدداً.', true);
    setBusy(true);
    try {
      const response = await fetch(`${API_BASE_URL}/api/v1/admin/notifications`, {
        method: 'POST', headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });
      const result = await response.json().catch(() => ({}));
      if (!response.ok) throw new Error(result.error ?? `HTTP ${response.status}`);
      delete form.dataset.requestFingerprint;
      delete form.dataset.requestId;
      notify(result.job?.status === 'queued' ? 'تم حفظ الإشعار في قائمة الإرسال.' : 'تم إنشاء الإشعار.');
      await loadTab('notifications');
    } catch (error) { notify(error.message ?? 'تعذر إنشاء الإشعار.', true); }
    finally { setBusy(false); }
  });
}

const MEDIA_CATEGORIES = [
  ['world-covers', 'أغلفة العوالم'], ['characters', 'الشخصيات'],
  ['level-images', 'صور المراحل'], ['backgrounds', 'الخلفيات'],
  ['banners', 'البنرات والإعلانات'], ['icons', 'الأيقونات'],
  ['audio', 'الأصوات'], ['other', 'أخرى'],
];

function formatFileSize(bytes) {
  const value = Number(bytes ?? 0);
  if (value < 1024) return `${value} B`;
  if (value < 1024 * 1024) return `${(value / 1024).toFixed(1)} KB`;
  return `${(value / 1024 / 1024).toFixed(1)} MB`;
}

async function renderMediaLibrary(target) {
  const canUpload = ['owner', 'admin', 'content_editor'].includes(role);
  const canDelete = ['owner', 'admin'].includes(role);
  const { data, error } = await supabase.from('admin_media_assets')
    .select('id,object_path,file_name,category,mime_type,file_size,alt_text,status,created_at')
    .order('created_at', { ascending: false }).limit(160);
  if (error) throw error;
  const assets = data ?? [];
  const publicUrl = (path) => supabase.storage.from(MEDIA_BUCKET).getPublicUrl(path).data.publicUrl;
  const renderCards = (rows) => rows.map((asset) => {
    const url = publicUrl(asset.object_path);
    const isImage = String(asset.mime_type).startsWith('image/');
    return `<article class="media-card" data-media-card data-category="${escapeHtml(asset.category)}" data-status="${escapeHtml(asset.status)}">
      <div class="media-preview">${isImage
        ? `<img src="${escapeHtml(url)}" alt="${escapeHtml(asset.alt_text ?? asset.file_name)}" loading="lazy"/>`
        : `<div class="media-audio">♫<small>معاينة الملف الصوتي</small><audio controls preload="none" src="${escapeHtml(url)}">متصفحك لا يدعم تشغيل الصوت.</audio></div>`}</div>
      <div class="media-card-body"><div class="media-title-row"><strong title="${escapeHtml(asset.file_name)}">${escapeHtml(asset.file_name)}</strong>${asset.status === 'archived' ? '<span class="status archived">مؤرشف</span>' : '<span class="status published">نشط</span>'}</div>
        <small>${escapeHtml(MEDIA_CATEGORIES.find(([key]) => key === asset.category)?.[1] ?? asset.category)} · ${formatFileSize(asset.file_size)}</small>
        <small class="media-path" title="${escapeHtml(asset.object_path)}">${escapeHtml(asset.object_path)}</small>
        <div class="media-actions"><button class="small-action" data-copy-media-url="${asset.id}">نسخ الرابط</button><button class="small-action" data-copy-media-path="${asset.id}">نسخ المسار</button>
        ${canUpload ? `<button class="small-action" data-toggle-media="${asset.id}" data-next="${asset.status === 'active' ? 'archived' : 'active'}">${asset.status === 'active' ? 'أرشفة' : 'استعادة'}</button>` : ''}
        ${canDelete ? `<button class="small-action danger-action" data-delete-media="${asset.id}">حذف الملف</button>` : ''}</div>
      </div></article>`;
  }).join('');

  target.innerHTML = `
    <div class="section-heading"><div><h2>مكتبة الصور والوسائط</h2><p class="muted">ارفع أغلفة العوالم والشخصيات وصور المراحل والخلفيات والبنرات والأصوات. الملفات المنشورة في هذه المكتبة عامة للقراءة داخل اللعبة.</p></div><span class="metric-chip">${assets.length.toLocaleString('ar')} ملف</span></div>
    <div class="warning">لا ترفع صوراً خاصة أو معلومات شخصية. هذه المكتبة مخصصة لأصول اللعبة العامة. الحد الأقصى ١٠ ميجابايت للملف، وتبقى الملفات المؤرشفة محفوظة ولا تُحذف تلقائياً.</div>
    ${canUpload ? `<form id="media-upload-form" class="form-card media-upload-form">
      <label>تصنيف الوسائط<select name="category">${MEDIA_CATEGORIES.map(([key, label]) => `<option value="${key}">${label}</option>`).join('')}</select></label>
      <label>وصف بديل للصورة<input name="alt_text" maxlength="240" placeholder="مثلاً: غلاف عالم مغامرة المحيط"/></label>
      <label class="file-picker">اختر الصور أو ملفات الصوت<input name="files" type="file" accept="image/png,image/jpeg,image/webp,image/gif,audio/mpeg,audio/ogg,audio/wav" multiple required/><small>PNG · JPG · WebP · GIF · MP3 · OGG · WAV</small></label>
      <button class="primary" type="submit">رفع إلى مكتبة العبقري</button>
      <div id="media-upload-progress" class="muted" aria-live="polite"></div>
    </form>` : '<div class="warning">صلاحية العرض فقط. رفع الوسائط متاح للمالك والمدير ومحرر المحتوى.</div>'}
    <div class="media-toolbar"><input id="media-search" type="search" placeholder="ابحث باسم الملف أو مساره"/><select id="media-category-filter"><option value="all">كل التصنيفات</option>${MEDIA_CATEGORIES.map(([key,label]) => `<option value="${key}">${label}</option>`).join('')}</select><select id="media-status-filter"><option value="active">الملفات النشطة</option><option value="archived">المؤرشفة</option><option value="all">الكل</option></select></div>
    <div id="media-gallery" class="media-gallery">${renderCards(assets.filter((asset) => asset.status === 'active')) || '<div class="section-card">لا توجد وسائط بعد. ارفع أول ملف من النموذج أعلاه.</div>'}</div>`;

  const gallery = document.querySelector('#media-gallery');
  const applyFilters = () => {
    const query = String(document.querySelector('#media-search')?.value ?? '').trim().toLocaleLowerCase();
    const category = document.querySelector('#media-category-filter')?.value ?? 'all';
    const status = document.querySelector('#media-status-filter')?.value ?? 'active';
    const filtered = assets.filter((asset) =>
      (status === 'all' || asset.status === status) &&
      (category === 'all' || asset.category === category) &&
      `${asset.file_name} ${asset.object_path} ${asset.alt_text ?? ''}`.toLocaleLowerCase().includes(query));
    gallery.innerHTML = renderCards(filtered) || '<div class="section-card">لا توجد ملفات تطابق البحث.</div>';
    bindMediaActions();
  };
  ['#media-search', '#media-category-filter', '#media-status-filter'].forEach((selector) => {
    document.querySelector(selector)?.addEventListener(selector === '#media-search' ? 'input' : 'change', applyFilters);
  });

  function bindMediaActions() {
    gallery.querySelectorAll('[data-copy-media-url]').forEach((button) => button.addEventListener('click', async () => {
      const asset = assets.find((item) => item.id === button.dataset.copyMediaUrl);
      if (!asset) return;
      try { await navigator.clipboard.writeText(publicUrl(asset.object_path)); notify('تم نسخ رابط الملف العام.'); }
      catch { notify('تعذر النسخ تلقائياً؛ افتح الملف وانسخ الرابط يدوياً.', true); }
    }));
    gallery.querySelectorAll('[data-copy-media-path]').forEach((button) => button.addEventListener('click', async () => {
      const asset = assets.find((item) => item.id === button.dataset.copyMediaPath);
      if (!asset) return;
      try { await navigator.clipboard.writeText(asset.object_path); notify('تم نسخ مسار الملف.'); }
      catch { notify('تعذر نسخ المسار.', true); }
    }));
    gallery.querySelectorAll('[data-toggle-media]').forEach((button) => button.addEventListener('click', async () => {
      const next = button.dataset.next;
      const asset = assets.find((item) => item.id === button.dataset.toggleMedia);
      if (!asset) return;
      const { error: updateError } = await supabase.from('admin_media_assets').update({ status: next }).eq('id', asset.id);
      if (updateError) return notify(updateError.message, true);
      asset.status = next;
      notify(next === 'archived' ? 'تمت أرشفة الملف مع الاحتفاظ به.' : 'تمت إعادة تفعيل الملف.');
      applyFilters();
    }));
    gallery.querySelectorAll('[data-delete-media]').forEach((button) => button.addEventListener('click', async () => {
      const asset = assets.find((item) => item.id === button.dataset.deleteMedia);
      if (!asset || !window.confirm(`حذف ${asset.file_name} نهائياً؟ لن يمكن استعادة الملف من التخزين.`)) return;
      const { error: storageError } = await supabase.storage.from(MEDIA_BUCKET).remove([asset.object_path]);
      if (storageError) return notify(storageError.message, true);
      const { error: rowError } = await supabase.from('admin_media_assets').delete().eq('id', asset.id);
      if (rowError) return notify(`حُذف الملف من Storage لكن تعذر حذف سجل المكتبة: ${rowError.message}`, true);
      const index = assets.findIndex((item) => item.id === asset.id);
      if (index >= 0) assets.splice(index, 1);
      notify('تم حذف الملف من المكتبة والتخزين.');
      applyFilters();
    }));
  }
  bindMediaActions();

  const uploadForm = document.querySelector('#media-upload-form');
  if (!uploadForm) return;
  uploadForm.addEventListener('submit', async (event) => {
    event.preventDefault();
    const files = [...(uploadForm.elements.files.files ?? [])];
    if (!files.length) return notify('اختر ملفاً واحداً على الأقل.', true);
    const allowed = new Set(['image/png','image/jpeg','image/webp','image/gif','audio/mpeg','audio/ogg','audio/wav']);
    const invalid = files.find((file) => !allowed.has(file.type) || file.size < 1 || file.size > MEDIA_MAX_BYTES);
    if (invalid) return notify(`نوع الملف أو حجمه غير مقبول: ${invalid.name}`, true);
    const category = String(uploadForm.elements.category.value);
    const altText = String(uploadForm.elements.alt_text.value ?? '').trim();
    const progress = document.querySelector('#media-upload-progress');
    const submit = uploadForm.querySelector('button[type="submit"]');
    submit.disabled = true;
    let uploaded = 0;
    try {
      for (const file of files) {
        const extension = file.name.includes('.') ? file.name.split('.').pop().toLowerCase().replace(/[^a-z0-9]/g, '') : 'bin';
        const objectPath = `${category}/${new Date().toISOString().slice(0, 10)}/${crypto.randomUUID()}.${extension}`;
        progress.textContent = `جارٍ رفع ${file.name}…`;
        const { error: uploadError } = await supabase.storage.from(MEDIA_BUCKET).upload(objectPath, file, {
          cacheControl: '31536000', upsert: false, contentType: file.type,
        });
        if (uploadError) throw uploadError;
        const { error: metadataError } = await supabase.from('admin_media_assets').insert({
          object_path: objectPath, file_name: file.name.slice(0, 240), category,
          mime_type: file.type, file_size: file.size, alt_text: altText || null,
          created_by: session.user.id, status: 'active',
        });
        if (metadataError) {
          await supabase.storage.from(MEDIA_BUCKET).remove([objectPath]);
          throw metadataError;
        }
        uploaded++;
      }
      notify(`تم رفع ${uploaded} ملفاً إلى مكتبة الوسائط.`);
      await loadTab('media');
    } catch (uploadError) {
      notify(`اكتمل رفع ${uploaded} من ${files.length}. ${uploadError.message ?? 'حدث خطأ أثناء الرفع.'}`, true);
      progress.textContent = 'يمكن إعادة محاولة الملفات التي لم تكتمل.';
      submit.disabled = false;
    }
  });
}

async function renderReleases(target) {
  const canManage = ['owner', 'admin', 'content_editor'].includes(role);
  const [{ data: releases, error: releaseError }, { data: worlds, error: worldError }, { data: modes, error: modeError }, { data: levels, error: levelError }] = await Promise.all([
    supabase.from('admin_release_items').select('id,title_ar,notes,target_type,target_id,target_status,scheduled_at,status,error_code,created_at,processed_at').order('scheduled_at', { ascending: false }).limit(120),
    supabase.from('game_worlds').select('id,title_ar,slug,status').order('sort_order'),
    supabase.from('game_modes').select('id,world_id,title_ar,mode_key,status').order('sort_order'),
    supabase.from('game_levels').select('id,mode_id,level_number,title_ar,status').order('level_number').limit(2000),
  ]);
  for (const result of [releaseError, worldError, modeError, levelError]) if (result) throw result;
  const worldRows = worlds ?? [], modeRows = modes ?? [], levelRows = levels ?? [], rows = releases ?? [];
  const labelForTarget = (type, id) => {
    if (type === 'world') return worldRows.find((item) => item.id === id)?.title_ar ?? id;
    if (type === 'mode') return modeRows.find((item) => item.id === id)?.title_ar ?? id;
    const level = levelRows.find((item) => item.id === id);
    return level ? `مرحلة ${level.level_number} · ${level.title_ar ?? ''}` : id;
  };
  const statusLabel = { scheduled: 'مجدول', completed: 'تم التنفيذ', failed: 'فشل', cancelled: 'ملغى' };
  const statusClass = { scheduled: 'draft', completed: 'published', failed: 'archived', cancelled: 'archived' };
  const toLocal = (date) => {
    const d = new Date(date);
    return new Date(d.getTime() - d.getTimezoneOffset() * 60000).toISOString().slice(0, 16);
  };
  target.innerHTML = `
    <div class="section-heading"><div><h2>إطلاق المحتوى وجدول النشر</h2><p class="muted">جدولة نشر أو إخفاء عالم أو نمط أو مرحلة. ينفّذ الخادم الإطلاق تلقائياً عبر طابور آمن، ويُسجل كل تنفيذ في سجل التدقيق.</p></div><span class="metric-chip">${rows.filter((row) => row.status === 'scheduled').length.toLocaleString('ar')} قيد الانتظار</span></div>
    <div class="warning">نشر المرحلة يتطلب وجود محتوى صالح ووجود عالم ونمط منشورين. لا تُحذف أي مرحلة عند إخفائها. التنفيذ الآلي يعتمد على تشغيل خادم Node.js بعد تطبيق الترحيل 0046.</div>
    ${canManage ? `<form id="release-form" class="form-card grid-form">
      <label>اسم عملية الإطلاق<input name="title_ar" maxlength="120" required placeholder="إطلاق مراحل عالم المحيط"/></label>
      <label>نوع المحتوى<select name="target_type"><option value="world">عالم</option><option value="mode">نمط لعب</option><option value="level">مرحلة</option></select></label>
      <label>العنصر المستهدف<select name="target_id" required></select></label>
      <label>الحالة المطلوبة<select name="target_status"><option value="published">نشر للاعبين</option><option value="draft">إخفاء / إعادة إلى مسودة</option></select></label>
      <label>موعد التنفيذ<input name="scheduled_at" type="datetime-local" required/></label>
      <label>ملاحظات داخلية<input name="notes" maxlength="1000" placeholder="سبب الإطلاق أو ملاحظات المراجعة"/></label>
      <button class="primary" type="submit">إضافة إلى جدول الإطلاق</button>
    </form>` : '<div class="warning">الجدول للعرض فقط. جدولة الإطلاق متاحة للمالك والمدير ومحرر المحتوى.</div>'}
    <div class="release-summary-grid"><article class="stat-card"><span>مجدول</span><strong>${rows.filter((row) => row.status === 'scheduled').length}</strong></article><article class="stat-card"><span>تم تنفيذه</span><strong>${rows.filter((row) => row.status === 'completed').length}</strong></article><article class="stat-card"><span>فشل ويحتاج مراجعة</span><strong>${rows.filter((row) => row.status === 'failed').length}</strong></article></div>
    <div class="table-card"><table><thead><tr><th>عملية الإطلاق</th><th>العنصر</th><th>الإجراء</th><th>الموعد</th><th>الحالة</th><th>الإجراء الإداري</th></tr></thead><tbody>
      ${rows.map((row) => `<tr><td><strong>${escapeHtml(row.title_ar)}</strong><small>${escapeHtml(row.notes ?? '')}</small></td><td>${escapeHtml(labelForTarget(row.target_type, row.target_id))}<small>${escapeHtml(row.target_type)} · ${escapeHtml(String(row.target_id).slice(0, 8))}</small></td><td>${row.target_status === 'published' ? 'نشر' : 'إخفاء'}</td><td>${new Date(row.scheduled_at).toLocaleString('ar')}</td><td><span class="status ${statusClass[row.status] ?? 'draft'}">${statusLabel[row.status] ?? escapeHtml(row.status)}</span>${row.error_code ? `<small class="error-inline">${escapeHtml(row.error_code)}</small>` : ''}</td><td>${canManage && row.status === 'scheduled' ? `<button class="small-action danger-action" data-cancel-release="${row.id}">إلغاء</button>` : row.processed_at ? `<small>${new Date(row.processed_at).toLocaleString('ar')}</small>` : '—'}</td></tr>`).join('') || '<tr><td colspan="6">لا توجد عمليات إطلاق بعد.</td></tr>'}
    </tbody></table></div>
    <p class="muted fine-print">تعمل خدمة النشر المجدول كل ٣٠ ثانية في خادم Node.js. عند توقف الخادم تبقى العمليات مجدولة ولا تضيع، وتُنفذ عند عودته. راجع سجل الإدارة لمعرفة المنفذ والنتيجة.</p>`;

  const form = document.querySelector('#release-form');
  if (form) {
    const targetType = form.elements.target_type;
    const targetSelect = form.elements.target_id;
    const optionsFor = (type) => {
      if (type === 'world') return worldRows.map((item) => ({ id: item.id, label: `${item.title_ar} · ${item.status}` }));
      if (type === 'mode') return modeRows.map((item) => ({ id: item.id, label: `${item.title_ar} · ${worldRows.find((world) => world.id === item.world_id)?.title_ar ?? 'عالم'} · ${item.status}` }));
      return levelRows.map((item) => ({ id: item.id, label: `مرحلة ${item.level_number} · ${item.title_ar ?? 'بدون عنوان'} · ${item.status}` }));
    };
    const refreshTargetOptions = () => {
      targetSelect.innerHTML = optionsFor(targetType.value).map((item) => `<option value="${item.id}">${escapeHtml(item.label)}</option>`).join('');
      targetSelect.disabled = targetSelect.options.length === 0;
    };
    targetType.addEventListener('change', refreshTargetOptions);
    refreshTargetOptions();
    form.elements.scheduled_at.value = toLocal(new Date().toISOString());
    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const values = new FormData(form);
      if (!targetSelect.value) return notify('لا يوجد عنصر من هذا النوع.', true);
      const scheduledAt = new Date(String(values.get('scheduled_at')));
      if (Number.isNaN(scheduledAt.getTime()) || scheduledAt.getTime() < Date.now() - 60000) return notify('موعد الإطلاق غير صالح أو في الماضي.', true);
      setBusy(true);
      const { error: insertError } = await supabase.from('admin_release_items').insert({
        title_ar: String(values.get('title_ar')).trim(), notes: String(values.get('notes') ?? '').trim() || null,
        target_type: String(values.get('target_type')), target_id: String(values.get('target_id')),
        target_status: String(values.get('target_status')), scheduled_at: scheduledAt.toISOString(),
        status: 'scheduled', created_by: session.user.id,
      });
      setBusy(false);
      if (insertError) return notify(insertError.message, true);
      notify('تمت إضافة عملية الإطلاق. سينفذها الخادم عند الموعد المحدد.');
      await loadTab('releases');
    });
  }
  document.querySelectorAll('[data-cancel-release]').forEach((button) => button.addEventListener('click', async () => {
    if (!window.confirm('إلغاء عملية الإطلاق المجدولة؟')) return;
    const { error: updateError } = await supabase.from('admin_release_items')
      .update({ status: 'cancelled' }).eq('id', button.dataset.cancelRelease).eq('status', 'scheduled');
    if (updateError) return notify(updateError.message, true);
    notify('تم إلغاء عملية الإطلاق.');
    await loadTab('releases');
  }));
}

async function renderLeaderboard(target) {
  const canManage = ['owner', 'admin'].includes(role);
  const { data: seasons, error: seasonError } = await supabase.from('leaderboard_seasons')
    .select('id,season_key,title_ar,starts_at,ends_at,status,created_at')
    .order('starts_at', { ascending: false }).limit(100);
  if (seasonError) throw seasonError;
  const seasonRows = seasons ?? [];
  const selected = seasonRows.find((row) => row.status === 'active') ?? seasonRows[0] ?? null;
  let scoreRows = [];
  let profileRows = [];
  if (selected) {
    const { data, error } = await supabase.from('season_player_scores')
      .select('player_id,score_points,completed_levels,updated_at')
      .eq('season_id', selected.id)
      .order('score_points', { ascending: false })
      .order('updated_at', { ascending: true }).limit(100);
    if (error) throw error;
    scoreRows = data ?? [];
    const ids = scoreRows.map((row) => row.player_id);
    if (ids.length) {
      const { data: profiles, error: profilesError } = await supabase.from('player_profiles')
        .select('id,display_name').in('id', ids);
      if (profilesError) throw profilesError;
      profileRows = profiles ?? [];
    }
  }
  const names = new Map(profileRows.map((row) => [row.id, row.display_name]));
  const toLocal = (value) => {
    const parsed = new Date(value);
    return Number.isNaN(parsed.getTime()) ? '' : new Date(parsed.getTime() - parsed.getTimezoneOffset() * 60000).toISOString().slice(0, 16);
  };
  target.innerHTML = `
    <div class="section-heading"><div><h2>إدارة المواسم ولوحة المتصدرين</h2><p class="muted">اعرض أفضل ١٠٠ لاعب لكل موسم، وأنشئ مواسم جديدة أو غيّر حالتها. درجات اللاعبين تُحتسب من Backend ولا يمكن تعديلها يدوياً من هذه الصفحة.</p></div></div>
    ${canManage ? `<form id="leaderboard-season-form" class="form-card grid-form">
      <input type="hidden" name="originalKey" />
      <label>المعرّف التقني<input name="seasonKey" required maxlength="60" pattern="[a-z0-9][a-z0-9_-]{2,59}" placeholder="ocean-season-2027-01" /></label>
      <label>عنوان الموسم<input name="titleAr" required maxlength="120" placeholder="موسم مغامرة المحيط" /></label>
      <label>بداية الموسم<input name="startsAt" type="datetime-local" required /></label>
      <label>نهاية الموسم<input name="endsAt" type="datetime-local" required /></label>
      <label>حالة الموسم<select name="status"><option value="draft">مسودة</option><option value="active">نشط</option><option value="completed">مكتمل</option></select></label>
      <button class="primary" type="submit" ${API_BASE_URL ? '' : 'disabled'}>حفظ الموسم</button>
      <button class="secondary" type="button" id="leaderboard-new-season">موسم جديد</button>
    </form>` : '<div class="warning">صلاحية القراءة فقط. إنشاء المواسم وتعديل حالتها متاحان للمالك والمدير.</div>'}
    <div class="section-card"><h3>المواسم</h3><div class="table-card"><table><thead><tr><th>الموسم</th><th>الفترة</th><th>الحالة</th><th>اللاعبون المصنفون</th><th></th></tr></thead><tbody>
      ${seasonRows.map((row) => `<tr><td><strong>${escapeHtml(row.title_ar)}</strong><small>${escapeHtml(row.season_key)}</small></td><td>${new Date(row.starts_at).toLocaleString('ar')}<small>إلى ${new Date(row.ends_at).toLocaleString('ar')}</small></td><td>${statusBadge(row.status)}</td><td>${row.id === selected?.id ? scoreRows.length : '—'}</td><td>${canManage ? `<button class="small-action" data-edit-season="${row.id}">تحرير</button>` : ''}</td></tr>`).join('')}
    </tbody></table></div></div>
    <div class="section-card"><h3>أفضل اللاعبين · ${escapeHtml(selected?.title_ar ?? 'لا يوجد موسم')}</h3><div class="table-card"><table><thead><tr><th>الترتيب</th><th>اللاعب</th><th>النقاط</th><th>المراحل المكتملة</th><th>آخر تحديث</th></tr></thead><tbody>
      ${scoreRows.map((row, index) => `<tr><td>${index + 1}</td><td>${escapeHtml(names.get(row.player_id) ?? `لاعب ${String(row.player_id).slice(0, 8)}`)}</td><td>${Number(row.score_points).toLocaleString('ar')}</td><td>${Number(row.completed_levels).toLocaleString('ar')}</td><td>${new Date(row.updated_at).toLocaleString('ar')}</td></tr>`).join('') || '<tr><td colspan="5">لا توجد نتائج مسجلة لهذا الموسم بعد.</td></tr>'}
    </tbody></table></div></div>`;
  if (!canManage) return;
  const form = document.querySelector('#leaderboard-season-form');
  const resetForm = () => {
    form.reset();
    form.elements.originalKey.value = '';
    form.elements.seasonKey.readOnly = false;
    form.elements.status.value = 'draft';
    const now = new Date();
    const end = new Date(now.getTime() + 30 * 24 * 60 * 60 * 1000);
    form.elements.startsAt.value = toLocal(now.toISOString());
    form.elements.endsAt.value = toLocal(end.toISOString());
  };
  document.querySelector('#leaderboard-new-season').addEventListener('click', resetForm);
  document.querySelectorAll('[data-edit-season]').forEach((button) => button.addEventListener('click', () => {
    const row = seasonRows.find((item) => item.id === button.dataset.editSeason);
    if (!row) return;
    form.elements.originalKey.value = row.season_key;
    form.elements.seasonKey.value = row.season_key;
    form.elements.titleAr.value = row.title_ar;
    form.elements.startsAt.value = toLocal(row.starts_at);
    form.elements.endsAt.value = toLocal(row.ends_at);
    form.elements.status.value = row.status;
    form.elements.seasonKey.readOnly = true;
    form.scrollIntoView({ behavior: 'smooth', block: 'start' });
  }));
  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    if (!API_BASE_URL) return notify('إعداد VITE_API_BASE_URL غير موجود.', true);
    const values = new FormData(form);
    const token = session?.access_token;
    if (!token) return notify('انتهت الجلسة؛ سجّل الدخول مجدداً.', true);
    const payload = {
      seasonKey: String(values.get('seasonKey') ?? '').trim(),
      titleAr: String(values.get('titleAr') ?? '').trim(),
      startsAt: new Date(String(values.get('startsAt'))).toISOString(),
      endsAt: new Date(String(values.get('endsAt'))).toISOString(),
      status: String(values.get('status')),
      requestId: crypto.randomUUID(),
    };
    if (Date.parse(payload.endsAt) <= Date.parse(payload.startsAt)) return notify('يجب أن تكون نهاية الموسم بعد بدايته.', true);
    setBusy(true);
    try {
      const response = await fetch(`${API_BASE_URL}/api/v1/admin/leaderboard/seasons`, {
        method: 'POST', headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });
      const result = await response.json().catch(() => ({}));
      if (!response.ok) throw new Error(result.error ?? `HTTP ${response.status}`);
      notify('تم حفظ الموسم وتسجيل العملية في سجل الإدارة.');
      await loadTab('leaderboard');
    } catch (error) { notify(error.message ?? 'تعذر حفظ الموسم.', true); }
    finally { setBusy(false); }
  });
  resetForm();
}

async function renderAudit(target) {
  const { data, error } = await supabase.from('admin_audit_logs').select('id,actor_user_id,action,entity_type,entity_id,details,created_at').order('created_at', { ascending: false }).limit(100);
  if (error) throw error;
  target.innerHTML = `<div class="section-heading"><div><h2>سجل الإدارة</h2><p class="muted">آخر ١٠٠ إجراء إداري مسجل في النظام.</p></div></div><div class="table-card"><table><thead><tr><th>الوقت</th><th>الإجراء</th><th>الكيان</th><th>المعرّف</th><th>التفاصيل</th></tr></thead><tbody>${(data ?? []).map((item) => `<tr><td>${new Date(item.created_at).toLocaleString('ar')}</td><td>${escapeHtml(item.action)}</td><td>${escapeHtml(item.entity_type)}</td><td><code>${escapeHtml(item.entity_id ?? '')}</code></td><td><code>${escapeHtml(JSON.stringify(item.details ?? {}))}</code></td></tr>`).join('')}</tbody></table></div>`;
}


async function renderTournaments(target) {
  const canManage = ['owner', 'admin'].includes(role);
  const [{ data: tournaments, error: tournamentError }, { data: rounds, error: roundsError }, { data: levels, error: levelsError }] = await Promise.all([
    supabase.from('tournaments').select('id,slug,title_ar,description_ar,status,registration_opens_at,registration_closes_at,starts_at,ends_at,max_participants,created_at').order('starts_at', { ascending: false }).limit(100),
    supabase.from('tournament_rounds').select('id,tournament_id,round_number,level_id,opens_at,closes_at,status,game_levels(title_ar,level_number)').order('created_at', { ascending: false }).limit(500),
    supabase.from('game_levels').select('id,level_number,title_ar,game_modes(title_ar,game_worlds(title_ar))').eq('status', 'published').order('level_number').limit(1000),
  ]);
  if (tournamentError) throw tournamentError;
  if (roundsError) throw roundsError;
  if (levelsError) throw levelsError;
  const tournamentRows = tournaments ?? [];
  const roundRows = rounds ?? [];
  const levelRows = levels ?? [];
  target.innerHTML = `
    <div class="section-heading"><div><h2>البطولات متعددة الجولات</h2><p class="muted">أنشئ بطولة، افتح التسجيل، أضف الجولات ومراحلها وحدد نوافذ اللعب. النتائج والترتيب يحتسبهما Backend.</p></div></div>
    ${canManage ? `<form id="tournament-form" class="form-card grid-form">
      <label>المعرّف التقني<input name="slug" pattern="[a-z0-9-]+" maxlength="60" required placeholder="winter-cup-2027" /></label>
      <label>عنوان البطولة<input name="title_ar" maxlength="120" required /></label>
      <label class="wide">الوصف<input name="description_ar" maxlength="500" /></label>
      <label>بداية التسجيل<input name="registration_opens_at" type="datetime-local" required /></label>
      <label>نهاية التسجيل<input name="registration_closes_at" type="datetime-local" required /></label>
      <label>بداية البطولة<input name="starts_at" type="datetime-local" required /></label>
      <label>نهاية البطولة<input name="ends_at" type="datetime-local" required /></label>
      <label>الحد الأقصى للمشاركين<input name="max_participants" type="number" min="2" max="10000" value="256" required /></label>
      <button class="primary">إنشاء بطولة كمسودة</button>
    </form>
    <form id="tournament-round-form" class="form-card grid-form">
      <label>البطولة<select name="tournament_id" required>${tournamentRows.map((row) => `<option value="${row.id}">${escapeHtml(row.title_ar)} · ${escapeHtml(row.status)}</option>`).join('')}</select></label>
      <label>رقم الجولة<input name="round_number" type="number" min="1" max="20" required /></label>
      <label class="wide">مرحلة الجولة<select name="level_id" required>${levelRows.map((level) => `<option value="${level.id}">${escapeHtml(level.title_ar ?? `مرحلة ${level.level_number}`)} · ${escapeHtml(level.game_modes?.game_worlds?.title_ar ?? '')}</option>`).join('')}</select></label>
      <label>فتح الجولة<input name="opens_at" type="datetime-local" required /></label>
      <label>إغلاق الجولة<input name="closes_at" type="datetime-local" required /></label>
      <button class="primary">إضافة الجولة كموعد مجدول</button>
    </form>` : '<div class="section-card"><p class="muted">هذا الحساب يملك صلاحية القراءة فقط للبطولات. إدارة الإنشاء والنشر متاحة للمالك والمدير، وتُفرض كذلك بواسطة RLS في قاعدة البيانات.</p></div>'}
    <div class="section-card"><h3>البطولات المنشورة والمسودات</h3><div class="table-card"><table><thead><tr><th>البطولة</th><th>التسجيل</th><th>المدة</th><th>المشاركون</th><th>الحالة</th><th>الإجراء</th></tr></thead><tbody>
      ${tournamentRows.map((row) => `<tr><td><strong>${escapeHtml(row.title_ar)}</strong><small>${escapeHtml(row.slug)}</small></td><td>${new Date(row.registration_opens_at).toLocaleString('ar')}<small>إلى ${new Date(row.registration_closes_at).toLocaleString('ar')}</small></td><td>${new Date(row.starts_at).toLocaleString('ar')}<small>إلى ${new Date(row.ends_at).toLocaleString('ar')}</small></td><td>${roundRows.filter((round) => round.tournament_id === row.id).length} جولة</td><td>${statusBadge(row.status)}</td><td>${canManage ? `<select data-tournament-status="${row.id}"><option value="draft" ${row.status === 'draft' ? 'selected' : ''}>مسودة</option><option value="published" ${row.status === 'published' ? 'selected' : ''}>منشورة</option><option value="active" ${row.status === 'active' ? 'selected' : ''}>نشطة</option><option value="completed" ${row.status === 'completed' ? 'selected' : ''}>مكتملة</option><option value="cancelled" ${row.status === 'cancelled' ? 'selected' : ''}>ملغاة</option></select>` : 'قراءة فقط'}</td></tr>`).join('')}
    </tbody></table></div></div>
    <div class="section-card"><h3>جدول الجولات</h3><div class="table-card"><table><thead><tr><th>البطولة</th><th>الجولة</th><th>المرحلة</th><th>نافذة اللعب</th><th>الحالة</th><th>الإجراء</th></tr></thead><tbody>
      ${roundRows.map((round) => { const parent = tournamentRows.find((row) => row.id === round.tournament_id); return `<tr><td>${escapeHtml(parent?.title_ar ?? 'بطولة')}</td><td>${round.round_number}</td><td>${escapeHtml(round.game_levels?.title_ar ?? `مرحلة ${round.game_levels?.level_number ?? ''}`)}</td><td>${new Date(round.opens_at).toLocaleString('ar')}<small>إلى ${new Date(round.closes_at).toLocaleString('ar')}</small></td><td>${statusBadge(round.status)}</td><td>${canManage ? `<select data-round-status="${round.id}"><option value="scheduled" ${round.status === 'scheduled' ? 'selected' : ''}>مجدولة</option><option value="open" ${round.status === 'open' ? 'selected' : ''}>مفتوحة</option><option value="closed" ${round.status === 'closed' ? 'selected' : ''}>مغلقة</option><option value="cancelled" ${round.status === 'cancelled' ? 'selected' : ''}>ملغاة</option></select>` : 'قراءة فقط'}</td></tr>`; }).join('')}
    </tbody></table></div></div>`;

  if (!canManage) return;
  document.querySelector('#tournament-form')?.addEventListener('submit', async (event) => {
    event.preventDefault();
    const form = event.currentTarget;
    const data = Object.fromEntries(new FormData(form));
    const toIso = (value) => new Date(String(value)).toISOString();
    const payload = {
      slug: String(data.slug).trim().toLowerCase(),
      title_ar: String(data.title_ar).trim(),
      description_ar: String(data.description_ar ?? '').trim(),
      status: 'draft',
      registration_opens_at: toIso(data.registration_opens_at),
      registration_closes_at: toIso(data.registration_closes_at),
      starts_at: toIso(data.starts_at),
      ends_at: toIso(data.ends_at),
      max_participants: Number(data.max_participants),
      created_by: session.user.id,
    };
    if (!/^[a-z0-9][a-z0-9-]{1,59}$/.test(payload.slug) || !Number.isInteger(payload.max_participants) || payload.max_participants < 2 || payload.max_participants > 10000) return notify('تحقق من المعرّف وحد المشاركين.', true);
    if (!(Date.parse(payload.registration_opens_at) < Date.parse(payload.registration_closes_at) && Date.parse(payload.registration_closes_at) <= Date.parse(payload.starts_at) && Date.parse(payload.starts_at) < Date.parse(payload.ends_at))) return notify('ترتيب مواعيد التسجيل والبطولة غير صحيح.', true);
    const { error } = await supabase.from('tournaments').insert(payload);
    if (error) return notify(error.message, true);
    notify('تم إنشاء البطولة كمسودة. أضف الجولات ثم انشرها.');
    await loadTab('tournaments');
  });

  document.querySelector('#tournament-round-form')?.addEventListener('submit', async (event) => {
    event.preventDefault();
    const data = Object.fromEntries(new FormData(event.currentTarget));
    const payload = {
      tournament_id: data.tournament_id,
      round_number: Number(data.round_number),
      level_id: data.level_id,
      opens_at: new Date(String(data.opens_at)).toISOString(),
      closes_at: new Date(String(data.closes_at)).toISOString(),
      status: 'scheduled',
    };
    if (!Number.isInteger(payload.round_number) || payload.round_number < 1 || payload.round_number > 20 || Date.parse(payload.opens_at) >= Date.parse(payload.closes_at)) return notify('رقم الجولة أو مواعيدها غير صالحة.', true);
    const { error } = await supabase.from('tournament_rounds').insert(payload);
    if (error) return notify(error.message, true);
    notify('تمت إضافة الجولة. افتحها عند حلول موعدها.');
    await loadTab('tournaments');
  });

  document.querySelectorAll('[data-tournament-status]').forEach((select) => select.addEventListener('change', async (event) => {
    const { error } = await supabase.from('tournaments').update({ status: event.currentTarget.value, updated_at: new Date().toISOString() }).eq('id', event.currentTarget.dataset.tournamentStatus);
    if (error) return notify(error.message, true);
    notify('تم تحديث حالة البطولة.');
  }));
  document.querySelectorAll('[data-round-status]').forEach((select) => select.addEventListener('change', async (event) => {
    const { error } = await supabase.from('tournament_rounds').update({ status: event.currentTarget.value, updated_at: new Date().toISOString() }).eq('id', event.currentTarget.dataset.roundStatus);
    if (error) return notify(error.message, true);
    notify('تم تحديث حالة الجولة.');
  }));
}

async function renderEngagement(target) {
  const since = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString();
  const sinceDate = since.slice(0, 10);
  const [
    { data: tasks, error: taskError },
    { data: hints, error: hintError },
    { data: levels, error: levelError },
    { data: challenges, error: challengeError },
    { count: activeDays, error: activeError },
    { count: acceptedAttempts, error: attemptsError },
    { count: completedChallenges, error: resultsError },
    { count: rewardedAds, error: adsError },
    { count: earnedTransactions, error: walletError },
  ] = await Promise.all([
    supabase.from('task_definitions').select('id,task_key,title_ar,description_ar,period,target_count,reward_coins,reward_xp,status').order('period').order('task_key'),
    supabase.from('level_hints').select('level_id,hint_one,hint_two,hint_three').limit(1000),
    supabase.from('game_levels').select('id,level_number,title_ar,mode_id,game_modes(title_ar)').eq('status','published').order('level_number').limit(1000),
    supabase.from('daily_challenges').select('id,challenge_date,title_ar,reward_coins,level_id,status').order('challenge_date',{ascending:false}).limit(14),
    supabase.from('player_daily_activity').select('player_id', { count: 'exact', head: true }).gte('activity_date', sinceDate),
    supabase.from('level_attempts').select('id', { count: 'exact', head: true }).gte('played_at', since).eq('validation_status', 'accepted').eq('completed', true),
    supabase.from('challenge_results').select('id', { count: 'exact', head: true }).gte('completed_at', since).eq('validation_status', 'accepted'),
    supabase.from('ad_reward_sessions').select('id', { count: 'exact', head: true }).gte('created_at', since).eq('status', 'rewarded'),
    supabase.from('wallet_transactions').select('id', { count: 'exact', head: true }).gte('created_at', since).eq('transaction_type', 'earn'),
  ]);
  for (const error of [taskError,hintError,levelError,challengeError,activeError,attemptsError,resultsError,adsError,walletError]) if (error) throw error;
  const levelNames = new Map((levels ?? []).map((row) => [row.id, `${row.game_modes?.title_ar ?? ''} · ${row.title_ar ?? `مرحلة ${row.level_number}`}`]));
  target.innerHTML = `
    <div class="section-heading"><div><h2>المهام والتلميحات والتحديات</h2><p class="muted">إدارة ما يظهر للاعبين ومراجعة نشاط آخر 7 أيام.</p></div></div>
    <div class="card-grid">
      <article class="section-card"><p class="muted">أيام نشاط اللاعبين</p><h2>${activeDays ?? 0}</h2></article>
      <article class="section-card"><p class="muted">محاولات مراحل مكتملة</p><h2>${acceptedAttempts ?? 0}</h2></article>
      <article class="section-card"><p class="muted">تحديات يومية مكتملة</p><h2>${completedChallenges ?? 0}</h2></article>
      <article class="section-card"><p class="muted">إعلانات مكافأة مؤكدة</p><h2>${rewardedAds ?? 0}</h2></article>
      <article class="section-card"><p class="muted">مكافآت مكتسبة بالمحفظة</p><h2>${earnedTransactions ?? 0}</h2></article>
    </div>
    <div class="section-card"><h3>إنشاء مهمة</h3>
      <form id="engagement-task-form" class="form-grid">
        <label>المعرّف<input name="task_key" required maxlength="60" placeholder="daily_4_levels"/></label>
        <label>العنوان<input name="title_ar" required maxlength="120"/></label>
        <label>الفترة<select name="period"><option value="daily">يومية</option><option value="weekly">أسبوعية</option></select></label>
        <label>عدد المراحل المطلوبة<input name="target_count" type="number" min="1" max="100" value="4" required/></label>
        <label>مكافأة العملات<input name="reward_coins" type="number" min="0" max="5000" value="20"/></label>
        <label>مكافأة XP<input name="reward_xp" type="number" min="0" max="10000" value="35"/></label>
        <label class="full">الوصف<input name="description_ar" maxlength="250"/></label>
        <button class="primary" type="submit">حفظ المهمة</button>
      </form>
    </div>
    <div class="section-card"><h3>نشر تحدٍ يومي</h3>
      <form id="engagement-challenge-form" class="form-grid">
        <label>التاريخ<input name="challenge_date" type="date" required/></label>
        <label>المرحلة<select name="level_id" required>${(levels ?? []).map((row) => `<option value="${row.id}">${escapeHtml(levelNames.get(row.id))}</option>`).join('')}</select></label>
        <label>العنوان<input name="title_ar" value="تحدي العبقري اليومي" maxlength="120"/></label>
        <label>مكافأة العملات<input name="reward_coins" type="number" min="0" max="500" value="25"/></label>
        <button class="primary" type="submit">نشر التحدي</button>
      </form>
    </div>
    <div class="section-card"><h3>مهام منشورة (${(tasks ?? []).length})</h3>
      <div class="table-card"><table><thead><tr><th>المهمة</th><th>الفترة</th><th>الهدف</th><th>المكافأة</th><th>الحالة</th></tr></thead><tbody>
      ${(tasks ?? []).map((row) => `<tr><td><strong>${escapeHtml(row.title_ar)}</strong><small>${escapeHtml(row.task_key)}</small></td><td>${escapeHtml(row.period)}</td><td>${row.target_count}</td><td>${row.reward_coins} عملة · ${row.reward_xp} XP</td><td>${statusBadge(row.status)}</td></tr>`).join('')}
      </tbody></table></div>
    </div>
    <div class="section-card"><h3>التلميحات المحفوظة (${(hints ?? []).length})</h3>
      <p class="muted">يمكن تحرير مستويات التلميح الثلاثة لكل مرحلة. التلميح الثالث يخصم 40 عملة.</p>
      <div class="table-card"><table><thead><tr><th>المرحلة</th><th>التلميح الأول</th><th>التلميح الثاني</th><th>التلميح الثالث</th><th></th></tr></thead><tbody>
      ${(hints ?? []).map((row) => `<tr><td>${escapeHtml(levelNames.get(row.level_id) ?? row.level_id)}</td><td>${escapeHtml(row.hint_one)}</td><td>${escapeHtml(row.hint_two)}</td><td>${escapeHtml(row.hint_three)}</td><td><button class="small-action" data-edit-hint="${row.level_id}">تحرير</button></td></tr>`).join('')}
      </tbody></table></div>
    </div>
    <div class="section-card"><h3>أحدث التحديات اليومية</h3><div class="table-card"><table><thead><tr><th>التاريخ</th><th>العنوان</th><th>المرحلة</th><th>العملات</th><th>الحالة</th></tr></thead><tbody>
      ${(challenges ?? []).map((row) => `<tr><td>${row.challenge_date}</td><td>${escapeHtml(row.title_ar)}</td><td>${escapeHtml(levelNames.get(row.level_id) ?? '')}</td><td>${row.reward_coins}</td><td>${statusBadge(row.status)}</td></tr>`).join('')}
    </tbody></table></div></div>
    <dialog id="hint-edit-dialog" class="dialog"><form id="hint-edit-form" method="dialog">
      <div class="dialog-head"><h3>تحرير التلميحات</h3><button type="button" class="icon-action" id="hint-edit-close">✕</button></div>
      <input type="hidden" name="level_id"/>
      <label>التلميح الأول<textarea name="hint_one" rows="2" required></textarea></label>
      <label>التلميح الثاني<textarea name="hint_two" rows="2" required></textarea></label>
      <label>التلميح الثالث<textarea name="hint_three" rows="2" required></textarea></label>
      <div class="dialog-actions"><button class="primary" type="submit">حفظ التلميحات</button></div>
    </form></dialog>`;
  document.querySelector('#engagement-task-form').addEventListener('submit', async (event) => {
    event.preventDefault();
    const data = new FormData(event.currentTarget);
    const { error } = await supabase.from('task_definitions').insert({
      task_key: data.get('task_key'), title_ar: data.get('title_ar'),
      description_ar: data.get('description_ar'), period: data.get('period'),
      target_count: Number(data.get('target_count')), reward_coins: Number(data.get('reward_coins')),
      reward_xp: Number(data.get('reward_xp')), metric: 'complete_unique_levels', status: 'published',
    });
    if (error) return notify(error.message, true);
    notify('تم حفظ المهمة.');
    await loadTab('engagement');
  });
  document.querySelector('#engagement-challenge-form').addEventListener('submit', async (event) => {
    event.preventDefault();
    const data = new FormData(event.currentTarget);
    const selected = (levels ?? []).find((row) => row.id === data.get('level_id'));
    if (!selected) return notify('اختر مرحلة منشورة.', true);
    const { error } = await supabase.from('daily_challenges').upsert({
      challenge_date: data.get('challenge_date'), mode_id: selected.mode_id,
      level_id: selected.id, title_ar: data.get('title_ar'),
      reward_coins: Number(data.get('reward_coins')), rules: { rule: 'complete_level' }, status: 'published',
    }, { onConflict: 'challenge_date,mode_id' });
    if (error) return notify(error.message, true);
    notify('تم نشر التحدي اليومي.');
    await loadTab('engagement');
  });
  const hintDialog = document.querySelector('#hint-edit-dialog');
  const hintForm = document.querySelector('#hint-edit-form');
  document.querySelector('#hint-edit-close').addEventListener('click', () => hintDialog.close());
  document.querySelectorAll('[data-edit-hint]').forEach((button) => button.addEventListener('click', () => {
    const row = (hints ?? []).find((item) => item.level_id === button.dataset.editHint);
    if (!row) return;
    hintForm.elements.level_id.value = row.level_id;
    hintForm.elements.hint_one.value = row.hint_one;
    hintForm.elements.hint_two.value = row.hint_two;
    hintForm.elements.hint_three.value = row.hint_three;
    hintDialog.showModal();
  }));
  hintForm.addEventListener('submit', async (event) => {
    event.preventDefault();
    const data = new FormData(event.currentTarget);
    const { error } = await supabase.from('level_hints').upsert({
      level_id: data.get('level_id'), hint_one: data.get('hint_one'),
      hint_two: data.get('hint_two'), hint_three: data.get('hint_three'),
      updated_at: new Date().toISOString(),
    }, { onConflict: 'level_id' });
    if (error) return notify(error.message, true);
    hintDialog.close();
    notify('تم تحديث التلميحات.');
    await loadTab('engagement');
  });
}


if (!ready) renderLogin();
else {
  supabase.auth.getSession().then(({ data }) => {
    session = data.session;
    if (session) verifyAdmin(); else renderLogin();
  });
  supabase.auth.onAuthStateChange((_event, nextSession) => {
    session = nextSession;
    if (!session) renderLogin();
  });
}
