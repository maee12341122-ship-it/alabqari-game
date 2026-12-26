# ابدأ من هنا — AL ABQARI

## 1) رفع الملفات

1. فك ضغط الحزمة.
2. ارفع محتوياتها إلى جذر مستودع `alabqari-game` مع الحفاظ على المسارات، واستبدل الملفات القديمة عند تطابق المسار.
3. تأكد أن `codemagic.yaml` و`app/` و`backend/` و`admin/` و`supabase/` في جذر المستودع.

## 2) قاعدة بيانات Supabase

لا تنفذ Migration قبل التأكد من آخر Migration مطبقة فعلياً في مشروع Supabase:

- إذا كانت القاعدة عند `0025_admin_player_controls.sql`: نفّذ `0026_child_safe_hint_hearts.sql` ثم `0027_single_account_email_otp.sql` ثم `0028_replace_shapes_world_with_maze.sql` ثم `0029_level_attempt_cooldowns.sql` ثم `0030_add_master_difficulty.sql` ثم `0031_assign_master_difficulty.sql` ثم `0032_account_deletion_purchase_retention.sql` ثم `0033_idempotent_attempt_failure_events.sql`.
- إذا كانت عند `0026_child_safe_hint_hearts.sql`: نفّذ `0027_single_account_email_otp.sql` ثم `0028_replace_shapes_world_with_maze.sql` ثم `0029_level_attempt_cooldowns.sql` ثم `0030_add_master_difficulty.sql` ثم `0031_assign_master_difficulty.sql` ثم `0032_account_deletion_purchase_retention.sql` ثم `0033_idempotent_attempt_failure_events.sql`.
- إذا كانت القاعدة عند `0027_single_account_email_otp.sql`: نفّذ `0028_replace_shapes_world_with_maze.sql` ثم `0029_level_attempt_cooldowns.sql` ثم `0030_add_master_difficulty.sql` ثم `0031_assign_master_difficulty.sql` ثم `0032_account_deletion_purchase_retention.sql` ثم `0033_idempotent_attempt_failure_events.sql`.
- إذا كانت قاعدة جديدة: نفّذ `0001` إلى `0033` بالترتيب.
- إذا كانت عند `0028_replace_shapes_world_with_maze.sql`: نفّذ `0029_level_attempt_cooldowns.sql` ثم `0030_add_master_difficulty.sql` ثم `0031_assign_master_difficulty.sql` ثم `0032_account_deletion_purchase_retention.sql` ثم `0033_idempotent_attempt_failure_events.sql`.
- إذا كانت عند `0029_level_attempt_cooldowns.sql`: نفّذ `0030` ثم `0031` ثم `0032` ثم `0033`. وإذا كانت عند `0030`: نفّذ `0031` ثم `0032` ثم `0033`. وإذا كانت عند `0031`: نفّذ `0032` ثم `0033`. وإذا كانت عند `0032`: نفّذ `0033` فقط.
- إذا كانت القاعدة عند `0022_vocabulary_world_levels.sql`: نفّذ `0023` ثم `0024` ثم `0025` ثم `0026` ثم `0027` ثم `0028` ثم `0029` ثم `0030` ثم `0031` ثم `0032` ثم `0033` بالترتيب.

لا تعِد تشغيل Migration سبق نجاحها، وخذ نسخة احتياطية واختبر على Staging أولاً. لا تحذف جداول `player_profiles` أو `parental_settings` أو أعمدة الملكية القديمة؛ تبقى مطلوبة لحماية RLS والتوافق مع سجلات التقدم القديمة، حتى مع إخفاء واجهة ولي الأمر.

## 3) تسجيل الدخول برمز البريد

التطبيق أصبح يستخدم البريد ورمز OTP من 6 أرقام:

1. افتح Supabase → Authentication → Sign In / Providers → Email.
2. أبقِ Email provider وConfirm email مفعّلين.
3. افتح Email Templates واجعل قالبَي Confirm signup وMagic Link يحتويان `{{ .Token }}`.
4. اربط Custom SMTP موثوقاً ونطاق إرسال موثقاً، واضبط اسم المرسل `AL ABQARI`.
5. اختبر بريداً جديداً وبريداً سبق تسجيله.

هذا تعديل في قوالب Auth والبريد، وليس في جدول قاعدة البيانات. خدمة البريد الافتراضية محدودة للاختبار، والمشاريع المجانية الجديدة قد لا تسمح بتعديل القوالب قبل ربط Custom SMTP. راجع `docs/SUPABASE_EMAIL_OTP_AR.md`.

## 4) Codemagic وBackend

استخدم مجموعة البيئة الحالية `ALABQARI_SUPABASE`، وتأكد من وجود:

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY`
- `API_BASE_URL` بعد نشر Backend على HTTPS
- `VITE_SUPABASE_URL`
- `VITE_SUPABASE_PUBLISHABLE_KEY`
- `VITE_API_BASE_URL` عند نشر لوحة الإدارة

في استضافة Backend فقط أضف `SUPABASE_URL` و`SUPABASE_SERVICE_ROLE_KEY` و`CORS_ORIGINS`. لا تضع Service Role في Flutter أو Web أو مجموعة العميل.

بعد نشر Backend أضف عنوان الخدمة إلى `API_BASE_URL` في Codemagic. بدونه تبقى المنافسة السحابية غير متاحة، وتظهر رسالة مبسطة داخل التطبيق بدلاً من تفاصيل تقنية.

## 5) الفحوصات

شغّل Workflow `alabqari-complete-build` وتأكد من اجتياز:

- سكربت التحقق من المحتوى وSQL.
- فحوصات Backend والاختبارات.
- بناء Admin.
- Flutter analyze وFlutter tests (لم تُشغّل في بيئة إعداد هذه الحزمة لعدم توفر Flutter SDK).
- Android APK/Release وFlutter Web.

لن ينتج AAB صالح للنشر على Google Play إلا بعد إعداد Keystore دائم في Codemagic. لا تعتبر الحزمة جاهزة للنشر العام قبل اختبار OTP وSMTP وMigration على Supabase Staging وبناء Android وWeb فعلياً.

## 6) اعتماد عالم المتاهات

تم استبدال عالم الأشكال بعالم المتاهات بمحرك مسارات حقيقي و100 مرحلة متدرجة. حافظنا على UUID العالم والنمط وكل مرحلة كما هي، ولم نرفع `content_version` حتى لا تُمسح حالات الإكمال والنجوم المحفوظة. بعد Migration 0027 نفّذ 0028 ثم 0029 ثم 0030 ثم 0031 ثم 0032 ثم 0033 بالترتيب، وكل ترحيل مرة واحدة فقط. Migration 0032 ضرورية لتفعيل حذف الحساب مع الاحتفاظ المجهّل بسجلات الشراء المطلوبة للتسوية.


## 7) حذف الحساب وحفظ سجل المعاملات

قبل نشر صفحة `admin/account-deletion.html` وتفعيل رابط حذف الحساب، طبّق `0032_account_deletion_purchase_retention.sql` بعد `0031`. هذه migration تزيل ربط سجل الشراء بالحساب وتمسح حمولة مزود الدفع الخام قبل حذف Auth، مع إبقاء حقول المعاملة الأساسية اللازمة للتسوية. تحمي قاعدة البيانات آخر مالك نشط حتى عند تزامن طلبي حذف. بعد 0032 نفّذ 0033 لإضافة معرّفات idempotency لأخطاء المحاولات غير المتصلة. اختبر الترحيلين في Supabase Staging قبل النشر.


## قفل المحاولات والمزامنة

Migration `0033_idempotent_attempt_failure_events.sql` مطلوبة لتفعيل إرسال أحداث الأخطاء من Offline Queue إلى Backend دون تسجيل الخطأ مرتين عند إعادة المحاولة. طبّقها مرة واحدة بعد 0032. لا تمنح Flutter صلاحية كتابة جداول القفل مباشرة؛ يمر التسجيل عبر Backend وRPC محمي.
