import { createClient } from '@supabase/supabase-js';
import './styles.css';

const SUPABASE_URL = import.meta.env.VITE_SUPABASE_URL;
const SUPABASE_KEY = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY;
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

function renderShell() {
  root.innerHTML = `
    <div class="shell">
      <aside class="sidebar">
        <div class="brand"><span class="brand-mark small">🧠</span><div><strong>العبقري</strong><small>AL ABQARI</small></div></div>
        <div class="nav-label">إدارة المنصة</div>
        <nav id="nav">
          <button data-tab="overview" class="nav-item active">▦ <span>نظرة عامة</span></button>
          <button data-tab="worlds" class="nav-item">🌍 <span>العوالم والأنماط</span></button>
          <button data-tab="levels" class="nav-item">🧩 <span>المراحل والمحتوى</span></button>
          <button data-tab="achievements" class="nav-item">🏆 <span>الإنجازات</span></button>
          <button data-tab="products" class="nav-item">🛍 <span>المنتجات والمتجر</span></button>
          <button data-tab="audit" class="nav-item">◷ <span>سجل الإدارة</span></button>
        </nav>
        <div class="sidebar-bottom"><span class="role-pill">${escapeHtml(role)}</span><button id="logout" class="logout">تسجيل الخروج</button></div>
      </aside>
      <main class="main-panel">
        <header class="topbar"><div><p class="eyebrow">CONTROL CENTER</p><h1 id="page-title">نظرة عامة</h1></div><div class="user-pill">${escapeHtml(session.user.email ?? '')}</div></header>
        <div id="notice" class="notice" hidden></div>
        <section id="content"><div class="loading">جارٍ تحميل البيانات…</div></section>
      </main>
    </div>`;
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
  currentTab = tab;
  const titleMap = { overview: 'نظرة عامة', worlds: 'العوالم والأنماط', levels: 'المراحل والمحتوى', achievements: 'الإنجازات', products: 'المنتجات والمتجر', audit: 'سجل الإدارة' };
  document.querySelector('#page-title').textContent = titleMap[tab] ?? 'الإدارة';
  const target = document.querySelector('#content');
  target.innerHTML = '<div class="loading">جارٍ تحميل البيانات…</div>';
  try {
    if (tab === 'overview') await renderOverview(target);
    if (tab === 'worlds') await renderWorlds(target);
    if (tab === 'levels') await renderLevels(target);
    if (tab === 'achievements') await renderAchievements(target);
    if (tab === 'products') await renderProducts(target);
    if (tab === 'audit') await renderAudit(target);
  } catch (error) {
    target.innerHTML = `<div class="warning">تعذر تحميل القسم: ${escapeHtml(error.message)}</div>`;
  }
}

async function renderOverview(target) {
  const tables = ['game_worlds', 'game_modes', 'game_levels', 'player_profiles', 'player_progress', 'daily_challenges', 'purchases'];
  const counts = await Promise.all(tables.map(countRows));
  const labels = ['العوالم', 'أنماط اللعب', 'المراحل', 'ملفات اللاعبين', 'سجلات التقدم', 'التحديات', 'المشتريات'];
  target.innerHTML = `
    <div class="welcome-card"><div><p class="eyebrow">PRODUCT STATUS</p><h2>مركز تشغيل منصة العبقري</h2><p>تابع محتوى اللعبة واللاعبين والاقتصاد وسجل التغييرات من مكان واحد.</p></div><div class="welcome-emoji">🚀</div></div>
    <div class="stat-grid">${counts.map((count, index) => `<article class="stat-card"><span>${labels[index]}</span><strong>${count.toLocaleString('ar')}</strong></article>`).join('')}</div>
    <div class="section-card"><h3>حالة إصدار المحتوى</h3><p class="muted">الإصدار المرفق يحتوي على ٤ عوالم و١٤٠ مرحلة قابلة للعب دون اتصال. راجع المراحل في قسم المحتوى قبل النشر، ثم انشر النسخ المناسبة من لوحة الإدارة.</p><div class="inline-status"><span class="dot green"></span> لوحة الإدارة متصلة بقاعدة البيانات</div></div>`;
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
      <label>ترتيب العرض<input name="sort_order" type="number" min="0" value="10" /></label>
      <button class="primary">إضافة عالم مع نمط لعب</button>
    </form>
    <div class="table-card"><table><thead><tr><th>العالم</th><th>Slug</th><th>أنماط اللعب</th><th>الحالة</th><th>الإجراء</th></tr></thead><tbody>
      ${cachedWorlds.map((world) => `<tr><td><strong>${escapeHtml(world.title_ar)}</strong><small>${escapeHtml(world.title_en ?? '')}</small></td><td><code>${escapeHtml(world.slug)}</code></td><td>${cachedModes.filter((mode) => mode.world_id === world.id).length}</td><td>${statusBadge(world.status)}</td><td><button class="small-action" data-toggle-world="${world.id}" data-status="${world.status}">${world.status === 'published' ? 'إلغاء النشر' : 'نشر'}</button></td></tr>`).join('')}
    </tbody></table></div>`;
  document.querySelector('#world-form').addEventListener('submit', async (event) => {
    event.preventDefault();
    const data = Object.fromEntries(new FormData(event.currentTarget));
    const slug = String(data.slug).trim().toLowerCase();
    if (!/^[a-z0-9-]{2,60}$/.test(slug)) return notify('صيغة slug غير صحيحة.', true);
    setBusy(true);
    const { data: world, error } = await supabase.from('game_worlds').insert({
      slug, title_ar: data.title_ar, title_en: data.title_en || null,
      description_ar: data.description_ar || null, sort_order: Number(data.sort_order), status: 'draft',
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
  document.querySelectorAll('[data-toggle-world]').forEach((button) => button.addEventListener('click', async () => {
    const status = button.dataset.status === 'published' ? 'draft' : 'published';
    setBusy(true);
    const { error } = await supabase.from('game_worlds').update({ status }).eq('id', button.dataset.toggleWorld);
    if (error) { setBusy(false); return notify(error.message, true); }
    // Keep the world's primary mode aligned with its publication state; the
    // client and published-content RLS both require the full chain to publish.
    const { error: modeError } = await supabase.from('game_modes').update({ status }).eq('world_id', button.dataset.toggleWorld);
    setBusy(false);
    if (modeError) return notify(`تغيرت حالة العالم لكن تعذر تحديث أنماطه: ${modeError.message}`, true);
    notify('تم تحديث حالة العالم وأنماطه.');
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
    .order('level_number').limit(300);
  if (error) throw error;
  target.innerHTML = `
    <div class="section-heading"><div><h2>المراحل</h2><p class="muted">يمكنك إنشاء مرحلة جديدة أو تعديل محتواها بصيغة JSON والتحكم في نشرها.</p></div><button id="new-level" class="primary">+ مرحلة جديدة</button></div>
    <div class="table-card"><table><thead><tr><th>المرحلة</th><th>العالم / النمط</th><th>الصعوبة</th><th>الإصدار</th><th>الحالة</th><th></th></tr></thead><tbody>
      ${(levels ?? []).map((level) => `<tr><td><strong>${escapeHtml(level.title_ar ?? `مرحلة ${level.level_number}`)}</strong><small>#${level.level_number}</small></td><td>${escapeHtml(level.game_modes?.game_worlds?.title_ar ?? '')} / ${escapeHtml(level.game_modes?.title_ar ?? '')}</td><td>${escapeHtml(level.difficulty)}</td><td>${level.content_version}</td><td>${statusBadge(level.status)}</td><td><button class="small-action" data-edit-level="${level.id}">تحرير</button></td></tr>`).join('')}
    </tbody></table></div>
    <dialog id="level-dialog" class="dialog"><form id="level-form" method="dialog"><div class="dialog-head"><h3 id="level-dialog-title">تحرير مرحلة</h3><button type="button" class="icon-action" id="close-dialog">✕</button></div><input type="hidden" name="id"/><label>نمط اللعب<select name="mode_id" required>${cachedModes.map((mode) => `<option value="${mode.id}">${escapeHtml(mode.title_ar)} · ${escapeHtml(mode.mode_key)}</option>`).join('')}</select></label><div class="two-col"><label>رقم المرحلة<input name="level_number" type="number" min="1" required /></label><label>الصعوبة<select name="difficulty"><option value="easy">سهل</option><option value="medium">متوسط</option><option value="hard">صعب</option><option value="expert">خبير</option></select></label></div><label>العنوان العربي<input name="title_ar" maxlength="120" /></label><label>محتوى المرحلة JSON<textarea name="content" rows="12" spellcheck="false" required></textarea></label><p class="fine-print">أنواع المحتوى المدعومة: memory (pairs)، choice (question/options/answer)، word (letters/answer/clue_ar/emoji). يجب أن يطابق المحتوى محرك Flutter.</p><div class="dialog-actions"><button type="submit" class="primary">حفظ كمسودة</button><button type="button" class="secondary" id="publish-level">نشر المرحلة</button></div></form></dialog>`;
  const dialog = document.querySelector('#level-dialog');
  const form = document.querySelector('#level-form');
  document.querySelector('#close-dialog').addEventListener('click', () => dialog.close());
  document.querySelector('#new-level').addEventListener('click', () => {
    form.reset(); form.elements.id.value = ''; document.querySelector('#level-dialog-title').textContent = 'إنشاء مرحلة'; dialog.showModal();
  });
  document.querySelectorAll('[data-edit-level]').forEach((button) => button.addEventListener('click', async () => {
    const id = button.dataset.editLevel;
    const [{ data: level, error: levelError }, { data: body, error: bodyError }] = await Promise.all([
      supabase.from('game_levels').select('*').eq('id', id).single(),
      supabase.from('level_content').select('content').eq('level_id', id).single(),
    ]);
    if (levelError || bodyError) return notify(levelError?.message ?? bodyError?.message ?? 'تعذر جلب المرحلة.', true);
    form.elements.id.value = id;
    form.elements.mode_id.value = level.mode_id;
    form.elements.level_number.value = level.level_number;
    form.elements.difficulty.value = level.difficulty;
    form.elements.title_ar.value = level.title_ar ?? '';
    form.elements.content.value = JSON.stringify(body.content, null, 2);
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
    if (!content || typeof content !== 'object' || !['memory', 'choice', 'word'].includes(content.kind)) return notify('نوع المرحلة غير مدعوم في التطبيق الحالي.', true);
    if (content.kind === 'choice' && (typeof content.question !== 'string' || typeof content.answer !== 'string' || !Array.isArray(content.options) || content.options.length < 3 || !content.options.includes(content.answer))) return notify('مرحلة الاختيار تحتاج سؤالاً وثلاثة خيارات على الأقل وإجابة موجودة ضمن الخيارات.', true);
    if (content.kind === 'word' && (typeof content.answer !== 'string' || !Array.isArray(content.letters) || content.letters.join('').normalize('NFC') !== content.answer.normalize('NFC') && [...content.letters].sort().join('') !== [...content.answer].sort().join(''))) return notify('حروف مرحلة الكلمات لا تطابق الكلمة المستهدفة.', true);
    if (content.kind === 'memory' && (!Array.isArray(content.pairs) || content.pairs.length < 3 || new Set(content.pairs).size !== content.pairs.length)) return notify('مرحلة الذاكرة تحتاج ثلاثة أزواج مختلفة على الأقل.', true);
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
      level_id: id, schema_version: 1, content, asset_manifest: [],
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

async function renderAchievements(target) {
  const { data, error } = await supabase.from('achievements').select('id,code,title_ar,description_ar,status').order('code');
  if (error) throw error;
  target.innerHTML = `<div class="section-heading"><div><h2>الإنجازات</h2><p class="muted">إنجازات تعريفية تُمنح للاعبين وفق قواعد الخادم.</p></div></div><div class="card-grid">${(data ?? []).map((item) => `<article class="section-card"><div class="card-top"><span class="trophy">🏆</span>${statusBadge(item.status)}</div><h3>${escapeHtml(item.title_ar)}</h3><p>${escapeHtml(item.description_ar ?? '')}</p><code>${escapeHtml(item.code)}</code></article>`).join('')}</div>`;
}

async function renderProducts(target) {
  const { data, error } = await supabase.from('store_products').select('id,product_key,product_type,title_ar,is_active,grants').order('product_key');
  if (error) throw error;
  target.innerHTML = `<div class="section-heading"><div><h2>المنتجات والمتجر</h2><p class="muted">تعريف المنتجات لا يعني تفعيل الدفع. يجب ربط التحقق الفعلي من Google Play أو مزود الويب على الخادم أولاً.</p></div></div><div class="warning">حماية المشتريات: لا تمنح العملات أو الاشتراكات من التطبيق مباشرة. تحقق من إيصال المتجر على الخادم قبل منح أي عنصر.</div><div class="table-card"><table><thead><tr><th>المنتج</th><th>النوع</th><th>المنح</th><th>الحالة</th></tr></thead><tbody>${(data ?? []).map((item) => `<tr><td><strong>${escapeHtml(item.title_ar)}</strong><small>${escapeHtml(item.product_key)}</small></td><td>${escapeHtml(item.product_type)}</td><td><code>${escapeHtml(JSON.stringify(item.grants ?? {}))}</code></td><td>${item.is_active ? '<span class="status published">نشط</span>' : '<span class="status draft">معطل</span>'}</td></tr>`).join('')}</tbody></table></div>`;
}

async function renderAudit(target) {
  const { data, error } = await supabase.from('admin_audit_logs').select('id,actor_user_id,action,entity_type,entity_id,details,created_at').order('created_at', { ascending: false }).limit(100);
  if (error) throw error;
  target.innerHTML = `<div class="section-heading"><div><h2>سجل الإدارة</h2><p class="muted">آخر ١٠٠ إجراء إداري مسجل في النظام.</p></div></div><div class="table-card"><table><thead><tr><th>الوقت</th><th>الإجراء</th><th>الكيان</th><th>المعرّف</th><th>التفاصيل</th></tr></thead><tbody>${(data ?? []).map((item) => `<tr><td>${new Date(item.created_at).toLocaleString('ar')}</td><td>${escapeHtml(item.action)}</td><td>${escapeHtml(item.entity_type)}</td><td><code>${escapeHtml(item.entity_id ?? '')}</code></td><td><code>${escapeHtml(JSON.stringify(item.details ?? {}))}</code></td></tr>`).join('')}</tbody></table></div>`;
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
