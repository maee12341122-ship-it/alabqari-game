# ابدأ من هنا — AL ABQARI

## 1) رفع الملفات

1. فك ضغط الحزمة.
2. ارفع محتوياتها إلى جذر مستودع `alabqari-game` مع الحفاظ على المسارات، واستبدل الملفات القديمة عند تطابق المسار.
3. تأكد أن `codemagic.yaml` و`app/` و`backend/` و`admin/` و`supabase/` في جذر المستودع.

## 2) قاعدة بيانات Supabase

لا تنفذ أي ترحيل قبل معرفة آخر ترحيل مطبق فعلياً. استخدم Supabase CLI المرتبط بالمشروع عبر `supabase migration list --linked` أو افحص سجل `supabase_migrations.schema_migrations` في بيئة المشروع. خذ نسخة احتياطية، وطبّق الترحيلات المتبقية على Staging أولاً.

سلسلة المشروع الآن من `0001` إلى `0057`، وترتيب الترحيلات الأخيرة هو:

- `0034_admin_inbox_world_rewards_character_catalog.sql`: صندوق إشعارات اللاعبين وجدولتها، مكافآت أزواج العوالم، وتوسعة كتالوج الشخصيات والإكسسوارات.
- `0035_mix_puzzle_engines_across_worlds.sql`: يوزع محركات الألغاز الـ11 بين المراحل مع الحفاظ على UUID المرحلة ورقمها وصعوبتها وإصدار محتواها.
- `0036_admin_leaderboard_seasons.sql`: صلاحية قراءة المتصدرين إدارياً ووظيفة إدارة مواسم المتصدرين.
- `0037_idempotent_notification_jobs_and_reward_lock.sql`: يمنع تكرار جدولة الإشعار عند إعادة الطلب، ويقفل المحفظة أثناء مطالبة مكافأة الزوج.
- `0038_audit_admin_task_and_hint_changes.sql`: يضيف تدقيقاً تلقائياً لتعديلات تعريفات المهام وتلميحات المراحل.
- `0039_fcm_device_registration_and_push_delivery.sql`: تسجيل أجهزة Android/Web، وحماية معرفات الإرسال، وطابور Push منفصل لكل إشعار وجهاز مع حجز وإعادة محاولة ومنع الوصول المباشر من أدوار العميل.
- `0040_firebase_installation_ids.sql`: أضاف حقول FID للتوافق المرحلي مع إصدارات التطبيق السابقة، مع الاحتفاظ برموز FCM القديمة.
- `0041_authenticated_game_rpcs.sql`: نقاط دخول RPC للاعب المصادق عليه، وتتحقق من ملكية ملف اللاعب عبر `auth.uid()`.
- `0042_engagement_snapshot_rpc.sql`: تجمع بيانات مركز التفاعل في RPC واحدة وتعتمد على دالة ملكية اللاعب من `0041`.
- `0043_admin_audit_level_content_ids.sql`: تصحح اختيار معرف السجل في تدقيق تعديلات المشرف؛ نُقلت إلى `0043` حتى تبقى أرقام `0041` و`0042` الحالية دون تغيير.
- `0054_restore_spot_difference_and_friend_random_ids.sql`: يعيد تحقق الخادم لمحرك اكتشاف الاختلافات، ويؤهل استدعاءات pgcrypto في إنشاء رموز الأصدقاء والتحديات.
- `0055_friend_list_safe_companion_avatar.sql`: يعيد مفتاح الرفيق التجميلي للأصدقاء وطلبات الصداقة عبر RPC محدود بالعلاقات، دون توسيع صلاحيات RLS.
- `0056_reconcile_logic_stage_85_uuid.sql`: يعيد معرف المرحلة 85 إلى UUID الثابت في الكتالوج، وينقل المحتوى والتلميحات كما هي بعد التأكد من عدم وجود سجلات لاعب مرتبطة بالمعرف السابق.
- `0057_tighten_internal_auth_function_grants.sql`: يقفل الاستدعاء المباشر لدوال Trigger والمساعدات الداخلية من anon، مع إبقاء RLS وRPC للمستخدم المصادق عليه، وتحسين تقييم بعض سياسات الملكية.
- `0044_replace_spatial_and_maze_engines.sql`: تستبدل محركات الأشكال والمتاهة بمحتوى متوافق مع المحركات الحالية، مع الحفاظ على معرفات المراحل وتقدم اللاعبين.
- `0045_world_friend_challenges.sql`: توسع تحديات الأصدقاء لتشمل تحديات العالم وتقدم الجولات.
- `0046_admin_media_release_and_rich_notifications.sql`: تضيف مكتبة الوسائط وجدولة إطلاق المحتوى ودعم صور الإشعارات.
- `0047_authenticated_admin_rpcs.sql`: يتيح عمليات إدارة اللاعبين والأرصدة والإشعارات عبر RPCs محمية بهوية `auth.uid()` دون API خارجي.
- `0048_fcm_registration_tokens.sql`: يحول تسجيل أجهزة Push إلى FCM Registration Token الحقيقي ويمنع محاولة إرسال FID غير قابل للاستهداف.

التطبيق حسب آخر ترحيل موجود:

- إذا كانت القاعدة عند `0032`، طبّق `0033` إلى `0048` بالترتيب.
- إذا كانت عند `0033`، طبّق `0034` إلى `0048` بالترتيب.
- إذا كانت عند `0034`، طبّق `0035` إلى `0048` بالترتيب.
- إذا كانت عند `0035`، طبّق `0036` إلى `0048` بالترتيب.
- إذا كانت عند `0036`، طبّق `0037` إلى `0048` بالترتيب.
- إذا كانت عند `0037`، طبّق `0038` إلى `0048` بالترتيب.
- إذا كانت عند `0038`، طبّق `0039` إلى `0048` بالترتيب.
- إذا كانت عند `0039`، طبّق `0040` ثم `0041` ثم `0042` ثم `0043` ثم `0044` ثم `0045` ثم `0046` ثم `0047` ثم `0048`.
- إذا كانت عند `0040`، طبّق `0041` ثم `0042` ثم `0043` ثم `0044` ثم `0045` ثم `0046` ثم `0047` ثم `0048`.
- إذا كانت عند `0041`، طبّق `0042` ثم `0043` ثم `0044` ثم `0045` ثم `0046` ثم `0047` ثم `0048` فقط بعد التأكد أن `0041` المسجل هو `authenticated_game_rpcs`.
- إذا كانت عند `0042`، طبّق `0043` ثم `0044` ثم `0045` ثم `0046` ثم `0047` ثم `0048` بعد التأكد من تطابق سجل `0042` مع `engagement_snapshot_rpc`.
- إذا كانت عند `0043`، طبّق `0044` ثم `0045` ثم `0046` ثم `0047` ثم `0048`.
- إذا كانت عند `0044`، طبّق `0045` ثم `0046` ثم `0047` ثم `0048`.
- إذا كانت عند `0045`، طبّق `0046` ثم `0047` ثم `0048`.
- إذا كانت قاعدة جديدة، طبّق `0001` إلى `0048` بالترتيب.

لا تعِد تشغيل ترحيل سبق نجاحه ولا تتجاوز رقمًا. لا تحذف جداول تقدم اللاعبين أو بيانات الملكية القديمة. `0038_audit_admin_task_and_hint_changes.sql` يضيف تدقيق تغييرات تعريفات المهام وتلميحات المراحل. يجب تطبيق الترحيلات الناقصة حتى `0048` على Staging والتحقق من RLS وRPC وStorage قبل الإنتاج. لا تُعد تطبيق ترحيل سبق تسجيله. بسبب تعارض الرقم القديم `0041` في الملفات، يجب التأكد من اسم/محتوى الترحيل المسجل في قاعدة البيانات قبل `db push`؛ لا تستخدم reset ولا تعِد تطبيق ترحيل مختلف تحت رقم سبق تسجيله.

## 3) تسجيل الدخول برمز البريد

التطبيق أصبح يستخدم البريد ورمز OTP من 6 أرقام:

1. افتح Supabase → Authentication → Sign In / Providers → Email.
2. أبقِ Email provider وConfirm email مفعّلين.
3. افتح Email Templates واجعل قالبَي Confirm signup وMagic Link يحتويان `{{ .Token }}`.
4. اربط Custom SMTP موثوقاً ونطاق إرسال موثقاً، واضبط اسم المرسل `AL ABQARI`.
5. اختبر بريداً جديداً وبريداً سبق تسجيله.

هذا تعديل في قوالب Auth والبريد، وليس في جدول قاعدة البيانات. خدمة البريد الافتراضية محدودة للاختبار، والمشاريع المجانية الجديدة قد لا تسمح بتعديل القوالب قبل ربط Custom SMTP. راجع `docs/SUPABASE_EMAIL_OTP_AR.md`.

## 4) Codemagic وSupabase فقط

استخدم مجموعة البيئة الحالية `ALABQARI_SUPABASE`، وتأكد من وجود القيم التالية:

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY`
- قيم Firebase العامة إذا أردت Push إلى أجهزة Android/Web.

لا تضف `API_BASE_URL` أو `SUPABASE_SERVICE_ROLE_KEY` أو Firebase Service Account إلى Flutter/Codemagic. لا تنشر مجلد `backend/`؛ جميع واجهات اللعبة وعمليات لوحة المشرف المطلوبة تمر عبر Flutter وSupabase RPC/RLS.

لتشغيل Push والجدولة فقط، أضف في Supabase Edge Function Secrets: `ALABQARI_PUSH_DISPATCH_SECRET` و`FIREBASE_PROJECT_ID` و`FIREBASE_SERVICE_ACCOUNT_JSON`. يوفّر Supabase `SUPABASE_URL` و`SUPABASE_SERVICE_ROLE_KEY` للوظيفة. انشر `alabqari-push-dispatch` مع `--no-verify-jwt` وانشر `alabqari-account-deletion` مع تحقق JWT الافتراضي، ثم شغّل `supabase/cron/ALABQARI_SCHEDULER_SETUP.sql` بعد تفعيل `pg_cron` و`pg_net` وVault. سجّل التطبيق رموز FCM القابلة للإرسال عبر Migration 0048، وليس FID وحده. لا تضع هذه الأسرار في التطبيق. راجع `docs/PUSH_NOTIFICATIONS_SETUP_AR.md`.

## 5) الفحوصات

شغّل Workflow `alabqari-complete-build` وتأكد من اجتياز:

- سكربت التحقق من المحتوى وSQL.
- فحوصات سكربتات المحتوى وFlutter؛ لا توجد خطوة تشغيل أو نشر لخادم Node.js.
- لا يتطلب Workflow بناء لوحة ويب للإدارة؛ أدوات المشرف موجودة داخل تطبيق Flutter.
- Flutter analyze وFlutter tests (لم تُشغّل في بيئة إعداد هذه الحزمة لعدم توفر Flutter SDK).
- Android APK/Release وFlutter Web.

لن ينتج AAB صالح للنشر على Google Play إلا بعد إعداد Keystore دائم في Codemagic. لا تعتبر الحزمة جاهزة للنشر العام قبل اختبار OTP وSMTP وMigration على Supabase Staging وبناء Android وWeb فعلياً.

## 6) تنوع محركات اللعب داخل العوالم

تم تحديث كتالوج Offline ومحتوى Migration `0035` ليحتوي كل عالم على محركات اللعب الـ11 الحالية: الذاكرة والاختيار والكلمات والمتتاليات والترتيب والمطابقة والحساب والمحرك المكاني والمتاهات والاستنتاج واكتشاف الأنماط. لا يتكرر المحرك في مرحلتين متتاليتين. حافظ التغيير على معرفات المراحل وأرقامها وصعوبتها و`content_version`، ونقل الألغاز بين مراحل من درجة الصعوبة نفسها. افحص `RELEASE_STATUS.md` قبل التطبيق، وطبّق `0035` على Staging قبل الإنتاج.

## 7) حذف الحساب وحفظ سجل المعاملات

قبل نشر صفحة `admin/account-deletion.html` وتفعيل رابط حذف الحساب، طبّق `0032_account_deletion_purchase_retention.sql` بعد `0031`. هذه migration تزيل ربط سجل الشراء بالحساب وتمسح حمولة مزود الدفع الخام قبل حذف Auth، مع إبقاء حقول المعاملة الأساسية اللازمة للتسوية. تستخدم صفحة طلب الحذف وظيفة `alabqari-account-deletion` في Supabase Edge بدلاً من API Node؛ انشرها عبر `supabase functions deploy alabqari-account-deletion` مع تحقق JWT الافتراضي مفعلاً. تحمي قاعدة البيانات آخر مالك نشط حتى عند تزامن طلبي حذف. بعد 0032 نفّذ 0033 لإضافة معرّفات idempotency لأخطاء المحاولات غير المتصلة. اختبر الترحيلين في Supabase Staging قبل النشر.


## قفل المحاولات والمزامنة

Migration `0033_idempotent_attempt_failure_events.sql` مطلوبة لتفعيل إرسال أحداث الأخطاء من Offline Queue إلى Supabase دون تسجيل الخطأ مرتين عند إعادة المحاولة. طبّقها مرة واحدة بعد 0032. لا تمنح Flutter صلاحية كتابة جداول القفل مباشرة؛ يمر التسجيل عبر RPC محمي في Supabase.


## 8) الإشعارات والمكافآت والمتجر

- تشغّل Supabase Edge Function مجدولة كل دقيقة لصندوق الإشعارات وإطلاق المحتوى وطابور FCM. توجد سجلات تسليم مستقلة لكل جهاز وتعطيل للرموز غير الصالحة وإعادة محاولة. لا يعمل Push فعلياً قبل إعداد Firebase App IDs/VAPID في Codemagic وFirebase Service Account في Supabase Edge Function وCron.
- مكافأة مجانية بعد اكتمال كل زوج من العوالم الخمسة، وتُطالب عبر RPC محمي في Supabase مع حماية من التكرار.
- متجر الشخصيات والإكسسوارات يستخدم العملات الافتراضية فقط؛ شراء وتجهيز العناصر يمر عبر Supabase RPC، والأسعار قابلة للتعديل من لوحة المشرف.
- لا يلزم نشر Backend أو تعيين `API_BASE_URL`. عمليات لوحة المشرف تستخدم RPCs محمية بهوية المشرف المستخرجة داخل Supabase من `auth.uid()`.

## 9) قيود النسخة الحالية قبل النشر

تم نقل مفاتيح تقدم اللعب والمحفظة والتلميحات والمحاولات وصندوق المزامنة إلى قاعدة Sembast محلية واحدة (ملف دائم على Android وIndexedDB على Web)، مع نسخ تلقائي للبيانات القديمة من SharedPreferences قبل حذف مفاتيح اللعب القديمة. تبقى إعدادات العرض فقط في SharedPreferences. كذلك صور الشخصيات الثمانية غير مكتملة كأصول كرتونية ثلاثية الأبعاد؛ المتوفر أربع صور Mascot وبعض الرموز التعبيرية. فحوص المتصفح الـ18 تحتاج جلسة نشر واختبار على Android/Web فعليين. راجع تقرير التنفيذ في `docs/IMPLEMENTATION_REPORT_AR.md` ولا تعتبر هذه القيود مختبرة أو منجزة.

## 10) قاعدة اللعب المحلية وFirebase Push

- تبدأ Flutter بفتح `LocalGameDatabase` وترحيل مفاتيح اللعب من SharedPreferences إلى Sembast قبل عرض الشاشات. Android يستخدم ملفاً محلياً في Application Support، والويب يستخدم IndexedDB. إعدادات العرض ليست جزءاً من مخزن حالة اللعب.
- Firebase Web Service Worker يولّد أثناء Codemagic من `app/tool/firebase-messaging-sw.js.template` عبر `scripts/configure_firebase_web.mjs`. لا يتم حفظ إعدادات Firebase في Git؛ تدخل كمتغيرات بناء عامة.
- متغيرات Codemagic العامة المطلوبة: `FIREBASE_API_KEY`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_PROJECT_ID`, `FIREBASE_ANDROID_APP_ID`, `FIREBASE_WEB_APP_ID`, `FIREBASE_WEB_VAPID_KEY` (والحقول الاختيارية `FIREBASE_AUTH_DOMAIN`, `FIREBASE_STORAGE_BUCKET`, `FIREBASE_MEASUREMENT_ID`).
- تحتاج Supabase Edge Function إلى `FIREBASE_PROJECT_ID` و`FIREBASE_SERVICE_ACCOUNT_JSON` كأسرار. يظل المفتاح الإداري خارج Flutter وAdmin وملفات المصدر.
- اللاعب يوافق صراحةً من تبويب الإشعارات عبر «تفعيل إشعارات الجهاز». إذا لم تتوفر بيانات Firebase، يبقى صندوق الإشعارات داخل اللعبة فعالاً وتظهر Push كغير مفعلة.
- انظر `docs/PUSH_NOTIFICATIONS_SETUP_AR.md` لتفاصيل Firebase وخطوات التحقق.
