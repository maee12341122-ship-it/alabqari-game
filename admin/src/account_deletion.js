import { createClient } from '@supabase/supabase-js';

const SUPABASE_URL = import.meta.env.VITE_SUPABASE_URL;
const SUPABASE_KEY = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY;
const API_BASE_URL = String(import.meta.env.VITE_API_BASE_URL ?? '').replace(/\/+$/, '');
const notice = document.querySelector('#notice');
const emailForm = document.querySelector('#email-form');
const verifyForm = document.querySelector('#verify-form');
const deleteSection = document.querySelector('#delete-section');
const emailInput = document.querySelector('#email');
const tokenInput = document.querySelector('#token');
const confirmInput = document.querySelector('#confirm');
const deleteButton = document.querySelector('#delete');
const sendButton = document.querySelector('#send');
const verifyButton = document.querySelector('#verify');

const ready = Boolean(
  SUPABASE_URL?.startsWith('https://') &&
  SUPABASE_KEY?.startsWith('sb_publishable_') &&
  API_BASE_URL.startsWith('https://'),
);
const supabase = ready ? createClient(SUPABASE_URL, SUPABASE_KEY, {
  auth: { autoRefreshToken: true, persistSession: true, detectSessionInUrl: false },
}) : null;
let verifiedSession = false;

function show(message, kind = '') {
  notice.textContent = message;
  notice.className = `notice ${kind}`.trim();
  notice.hidden = false;
}

function setBusy(button, busy, label) {
  button.disabled = busy;
  if (label) button.textContent = busy ? 'جارٍ التنفيذ…' : label;
}

if (!ready) {
  show('خدمة الحساب غير مهيأة. حاول لاحقاً أو تواصل مع دعم العبقري.', 'error');
  sendButton.disabled = true;
}

emailForm.addEventListener('submit', async (event) => {
  event.preventDefault();
  const email = emailInput.value.trim().toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    show('أدخل بريداً إلكترونياً صحيحاً.', 'error');
    return;
  }
  setBusy(sendButton, true, 'إرسال رمز التحقق');
  try {
    const { error } = await supabase.auth.signInWithOtp({
      email,
      options: { shouldCreateUser: false },
    });
    if (error) throw error;
    emailInput.value = email;
    emailInput.readOnly = true;
    verifyForm.hidden = false;
    tokenInput.focus();
    show('إذا كان البريد مرتبطاً بحساب، فسيصلك رمز تحقق صالح لفترة محدودة.', 'success');
  } catch (error) {
    show('تعذر إرسال رمز التحقق. تحقق من البريد وإعدادات Supabase ثم حاول لاحقاً.', 'error');
  } finally {
    setBusy(sendButton, false, 'إرسال رمز التحقق');
  }
});

verifyForm.addEventListener('submit', async (event) => {
  event.preventDefault();
  const token = tokenInput.value.trim();
  if (!/^\d{6}$/.test(token)) {
    show('أدخل رمز التحقق المكوّن من 6 أرقام.', 'error');
    return;
  }
  setBusy(verifyButton, true, 'التحقق من البريد');
  try {
    const { data, error } = await supabase.auth.verifyOtp({
      email: emailInput.value.trim().toLowerCase(),
      token,
      type: 'email',
    });
    if (error) throw error;
    if (!data.session?.access_token || data.user?.email?.toLowerCase() !== emailInput.value.trim().toLowerCase()) {
      throw new Error('verified_identity_mismatch');
    }
    verifiedSession = true;
    emailForm.hidden = true;
    verifyForm.hidden = true;
    deleteSection.hidden = false;
    document.querySelector('#verified-email').textContent = `تم التحقق من ملكية البريد: ${data.user.email}`;
    show('تم التحقق. لا يبدأ الحذف إلا بعد تفعيل مربع التأكيد أدناه.', 'success');
  } catch (_) {
    show('الرمز غير صحيح أو انتهت صلاحيته. أعد طلب رمز جديد وحاول مرة أخرى.', 'error');
  } finally {
    setBusy(verifyButton, false, 'التحقق من البريد');
  }
});

confirmInput.addEventListener('change', () => {
  deleteButton.disabled = !verifiedSession || !confirmInput.checked;
});

deleteButton.addEventListener('click', async () => {
  if (!verifiedSession || !confirmInput.checked) return;
  deleteButton.disabled = true;
  deleteButton.textContent = 'جارٍ حذف الحساب…';
  try {
    const { data } = await supabase.auth.getSession();
    const token = data.session?.access_token;
    if (!token) throw new Error('session_expired');
    const response = await fetch(`${API_BASE_URL}/api/v1/account`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${token}` },
    });
    const payload = response.status === 204 ? {} : await response.json().catch(() => ({}));
    if (!response.ok) {
      if (payload.error === 'transfer_owner_role_before_deleting_account') {
        throw new Error('owner_transfer_required');
      }
      throw new Error('delete_failed');
    }
    await supabase.auth.signOut().catch(() => {});
    deleteSection.hidden = true;
    show('تم حذف الحساب وطلب حذف بياناته بنجاح. يمكنك إغلاق هذه الصفحة.', 'success');
  } catch (error) {
    show(error.message === 'owner_transfer_required'
      ? 'هذا الحساب هو المالك الوحيد للمنصة. انقل صلاحية المالك إلى حساب آخر قبل حذفه.'
      : 'تعذر حذف الحساب. قد تكون الجلسة انتهت أو تعذر الوصول إلى الخادم. أعد التحقق أو تواصل مع الدعم.', 'error');
    deleteButton.disabled = !confirmInput.checked;
    deleteButton.textContent = 'حذف الحساب نهائياً';
  }
});
