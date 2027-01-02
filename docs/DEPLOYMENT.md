# دليل النشر — AL ABQARI

> **ملاحظة تشغيلية بتاريخ 1 يناير 2027:** قاعدة البيانات المرتبطة لا تحتوي حالياً على Edge Functions منشورة ولا إضافات `pg_cron`/`pg_net`/`vault`. Push الخارجي متوقف عمداً عبر الترحيل 0049. كما أن هناك حملة إشعار مستحقة ما زالت في `queued` ولم تُحوّل إلى صندوق اللاعبين؛ لذلك لا تعتمد على جدولة الحملات أو إطلاقات المحتوى حتى إعداد عامل خادم وجدولته واختباره. وظيفة حذف الحساب التي يستدعيها التطبيق غير منشورة أيضاً.


## 1. أول تشغيل عبر GitHub وCodemagic

1. فك ضغط الحزمة.
2. ارفع **كل محتويات المجلد** إلى جذر مستودع GitHub. يجب أن يكون `codemagic.yaml` في جذر المستودع، بجانب مجلدات `app` و`supabase` و`scripts`. مجلد `backend/` القديم محفوظ كمرجع تقني/أداة تحقق فقط ولا يُنشر أو يُشغّل. مجلد `admin` يحتفظ بواجهة الويب القديمة بالمستودع، لكنه ليس مطلوباً لتشغيل لوحة المشرف الجديدة داخل تطبيق Flutter.
3. أضف المستودع في Codemagic واختر ملف الإعداد `codemagic.yaml`.
4. شغّل Workflow `alabqari-complete-build`.
5. نزّل Artifacts الناتجة: APK للفحص ومخرجات Flutter Web. لا توجد حاجة لنشر موقع إدارة منفصل.

لا يحتاج أول بناء إلى Supabase أو Google Play أو مفاتيح الإعلانات والدفع. أول تشغيل يعرض وضع الضيف والمحتوى المحلي.

## 2. ما ينتجه Workflow

- `app-debug.apk`: تثبيت واختبار.
- `app-release.apk`: APK Release للتجربة. إن لم يُضف Keystore دائم، يوقّع بمفتاح Debug ولا يصلح لتحديث تطبيق منشور على Google Play.
- `app/build/web/`: مخرجات Flutter Web.
- `*.aab`: لا ينتج إلا عند إعداد Keystore دائم وبياناته في بيئة Codemagic.

ملفات Android الأساسية موجودة في `app/android`. يقوم `app/tool/bootstrap_platforms.sh` بإنشاء ملفات Web الناقصة وملفات Gradle Wrapper من Flutter 3.50.4 المثبت في بيئة البناء، ثم يتحقق من توافق AGP وKotlin وGradle.

## 3. سلسلة أدوات البناء

| الأداة | الإصدار |
|---|---:|
| Flutter | 3.50.4 |
| Dart | النسخة المرفقة مع Flutter 3.50.4 |
| Android Gradle Plugin | 9.3.2 |
| Gradle | 9.5.0 |
| Kotlin Gradle Plugin | 2.4.20 |
| Java | 17 |
| Node.js | 22 (أدوات CI والتحقق فقط؛ ليس خادماً للتطبيق) |
| Android minSdk | 24 |
| Android targetSdk | Flutter SDK target (API 36 مع هذه السلسلة) |

لا تحدث إصداراً واحداً بمعزل عن بقية السلسلة. راجع ملاحظات Flutter 3.50 الخاصة بتغييرات Android Gradle قبل أي ترقية.

## 4. Supabase

1. أنشئ مشروع Supabase جديداً.
2. طبّق سلسلة `supabase/migrations/0001` إلى `0059` بالترتيب على قاعدة جديدة. لقاعدة موجودة، افحص آخر migration مطبقاً فعلياً عبر `supabase migration list --linked` ثم اتبع جدول الاستكمال في `DO_THIS_FIRST_AR.md`؛ لا تفترض أن رقم الملف وحده يكفي بسبب تعارض تاريخي سابق حول `0041`. تأكد أن `0041` المسجل هو `0041_authenticated_game_rpcs.sql` وأن `0042` هو `0042_engagement_snapshot_rpc.sql` قبل استكمال `0043` إلى `0048`. لا تستخدم reset ولا تعِد تطبيق ترحيل سبق نجاحه تحت محتوى مختلف. بعد `0053_remove_guardian_requirements.sql` تأتي المعالجات `0054_restore_spot_difference_and_friend_random_ids.sql` لإعادة التحقق السحابي من اكتشاف الاختلافات وتأهيل `pgcrypto`، ثم `0055_friend_list_safe_companion_avatar.sql` لإظهار المظهر المختار للأصدقاء عبر RPC آمن دون توسيع RLS. ثم `0056_reconcile_logic_stage_85_uuid.sql` لإعادة معرف المرحلة 85 إلى UUID الثابت الموجود في كتالوج المستودع. ثم `0057_tighten_internal_auth_function_grants.sql` لإزالة استدعاء الدوال الداخلية مباشرة من العميل المجهول مع إبقاء صلاحيات اللاعب والمشرف المصادق عليها. يتضمن `0047_authenticated_admin_rpcs.sql` أغلفة RPC إدارية آمنة لحساب المشرف المصادق عليه، ويضيف `0048_fcm_registration_tokens.sql` تسجيل رموز FCM الفعلية التي يقبلها FCM HTTP v1.
3. تحقق من وجود 10 عوالم و1,000 مرحلة و15 إنجازاً، مع بيانات المحتوى والتلميحات، ثم اختبر RLS بجلسات مختلفة.
4. أنشئ حساب المالك، ثم استخدم `supabase/OWNER_BOOTSTRAP.sql.example` بعد استبدال البريد بالقيمة الصحيحة.
5. في Authentication → Sign In / Providers → Email، أبقِ تأكيد البريد مفعّلاً.
6. عدّل قوالب Confirm signup وMagic Link لتحتوي `{{ .Token }}` كي تصل رسالة برمز OTP من 6 أرقام. راجع `docs/SUPABASE_EMAIL_OTP_AR.md`.
7. اربط Custom SMTP موثوقاً ونطاق إرسال موثقاً قبل الاختبار مع مستخدمين حقيقيين؛ خادم البريد الافتراضي محدود للاختبار.
8. اختبر طلب الرمز والتحقق منه على Android وWeb، ثم اختبر عودة الحساب نفسه بعد تسجيل الخروج والدخول.
9. لا تعطل RLS ولا تمنح العميل `service_role`.

متغيرات العميل في Codemagic:

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY`

## 5. متغيرات التشغيل والأسرار

في Codemagic، استخدم مجموعة `ALABQARI_SUPABASE` للقيم العامة التالية فقط:

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY`
- قيم Firebase العامة الخاصة بتطبيق Android/Web عند تفعيل Push.

لا تضف `API_BASE_URL` ولا `SUPABASE_SERVICE_ROLE_KEY` ولا Firebase Service Account إلى Flutter أو مجموعة العميل. لا تنشر مجلد `backend/` على استضافة Node أو Docker؛ لم يعد جزءاً من تشغيل التطبيق.

تبقى إعدادات Supabase الإدارية داخل Supabase نفسه: `SUPABASE_SERVICE_ROLE_KEY` و`ALABQARI_PUSH_DISPATCH_SECRET` و`FIREBASE_PROJECT_ID` و`FIREBASE_SERVICE_ACCOUNT_JSON` تُستخدم بواسطة Edge Function فقط. يوفّر Supabase عنوان المشروع ومفتاح Service Role في بيئة الوظيفة تلقائياً.

استخدم مجموعة Codemagic الحالية `ALABQARI_SUPABASE` (وأنشئها فقط إذا لم تكن موجودة)، وعلّم القيم العامة المناسبة حسب سياسة Codemagic. ثم اربطها بقسم `environment` داخل Workflow `alabqari-complete-build` في `codemagic.yaml` بهذا الشكل:

```yaml
environment:
  groups:
    - ALABQARI_SUPABASE
  flutter: 3.50.4
  node: 22
  java: 17
  vars:
    APP_BUILD_NAME: 1.0.0
```

احتفظ بهذه المجموعة خارج YAML إذا كنت تريد أول بناء محلياً بوضع الضيف دون أسرار. Codemagic لا يمرر مجموعات المتغيرات إلى Workflow إلا عند ربطها به. لا تضع أي مفتاح Service Role أو Firebase Service Account في Codemagic؛ تبقى هذه الأسرار في إعداد Supabase Edge Functions فقط.

## 6. لوحة المشرف داخل تطبيق الهاتف

لوحة المشرف واجهة Flutter أصلية داخل التطبيق، وتفتح من زر «لوحة المشرف» في الرئيسية بعد التحقق من سجل `admin_members`. لا تعتمد على موقع ويب ولا على متغير `ADMIN_CONSOLE_URL`. تتضمن الأقسام:

- نظرة عامة وسجل التدقيق.
- إنشاء العوالم وتعديلها، وإضافة أنماط اللعب ونشرها أو إخفاؤها.
- إنشاء المراحل وتحرير محتواها والتحقق منه قبل النشر.
- إنشاء حملات الإشعارات ومتابعة طابورها.
- جدولة إطلاق عالم أو نمط أو مرحلة.
- عرض ملفات اللاعبين وأرصدتهم، وتعطيل/إعادة تفعيل ملف أو تعديل الرصيد عبر Supabase RPC.
- إضافة المنتجات وتعديل أسعارها وبياناتها وإيقافها أو تفعيلها.
- إنشاء المهام اليومية والأسبوعية والتحديات اليومية.
- رفع الصور والصوتيات من الهاتف إلى مكتبة الوسائط ونسخ روابطها العامة.
- إدارة أعضاء المشرفين وأدوارهم؛ هذا القسم لمالك النظام فقط، ولا ينشئ حساب Auth جديداً.

### إعداد العمليات الإدارية الحساسة

لم تعد هناك حاجة إلى `API_BASE_URL`. العمليات الحساسة في لوحة Flutter تستدعي RPCs محمية في Supabase، وتستخرج هوية المشرف من `auth.uid()` وتعيد التحقق من دوره داخل قاعدة البيانات.

### متطلبات المحتوى والوسائط والإشعارات

- يجب تطبيق ترحيل `0046_admin_media_release_and_rich_notifications.sql` بعد جميع الترحيلات السابقة حتى تتوفر مكتبة الوسائط وجدولة الإطلاقات والإشعارات المصورة.
- رفع الوسائط يحتاج Bucket باسم `alabqari-public-media` وسياسات Storage وRLS التي يضيفها الترحيل 0046. الحد الأقصى للملف 10 ميجابايت.
- نشر العالم أو النمط أو المرحلة فوراً يتم عبر صلاحيات Supabase المحمية. أما الإطلاق المجدول فيتم عبر `admin_process_due_releases` داخل وظيفة Supabase Edge التي يستدعيها Cron.
- إنشاء الحملة يحفظها في `admin_notification_jobs`. بعد الترحيل 0049، مسار المنتج الحالي in-app فقط؛ لا يوجد استقبال FCM. تحويل الحملات المستحقة إلى `player_notifications` ما زال يحتاج عاملاً خادمياً موثوقاً يستدعي `dispatch_due_admin_notification_jobs`. لا يوجد عامل أو Cron منشور في المشروع وقت الفحص، ولذلك الحملة المجدولة لا تُعتبر مسلّمة بمجرد ظهورها في الطابور.
- إدارة المتجر متاحة للمالك والمدير حسب RLS. إدارة المحتوى والمهام متاحة أيضاً لمحرر المحتوى. إدارة فريق المشرفين للمالك فقط.

لا تنفذ أمر نشر `alabqari-push-dispatch` ولا تفعّل Firebase أو Cron على الإنتاج ضمن هذا الإصلاح؛ Push متوقف عمداً ويحتاج قرار إعادة تفعيل. إذا اعتمدت إعادة تفعيل الحملات داخل اللعبة، أنشئ/راجع عاملاً خادمياً يستدعي دوال dispatch/release، ثم جهّز جدولته على Staging واختبر idempotency قبل الإنتاج. وظيفة `alabqari-account-deletion` مطلوبة لأن التطبيق يستدعيها، لكنها غير منشورة حالياً؛ انشرها بشكل منفصل مع تحقق JWT الافتراضي، واختبرها على حساب Staging غير مالك قبل تفعيلها. لا تضع أي سر في Flutter أو Codemagic.

لا تحتاج لوحة المشرف الداخلية إلى نشر `admin/dist` أو إضافة نطاق إدارة مستقل.

## 7. توقيع Android وGoogle Play

للتجربة لا تحتاج مفتاح نشر دائم. لإصدار Play:

1. أنشئ Upload Keystore خاصاً بالتطبيق واحتفظ بنسخة مشفرة خارج المستودع.
2. ارفع Keystore في Codemagic ضمن Code signing identities، واحفظ نسخة احتياطية آمنة لديك. سمّه بالمرجع `alabqari_upload_keystore` (أو استخدم المرجع الذي تختاره).
3. أضف مرجع التوقيع إلى `environment` في Workflow `alabqari-complete-build` داخل `codemagic.yaml`، مع الإبقاء على أي `groups` أو إعدادات موجودة لديك:

```yaml
environment:
  android_signing:
    - alabqari_upload_keystore
```

4. سيحقن Codemagic متغيرات `CM_KEYSTORE_PATH`, `CM_KEYSTORE_PASSWORD`, `CM_KEY_ALIAS`, `CM_KEY_PASSWORD` التي يقرأها `app/android/app/build.gradle.kts`. أعد تشغيل Workflow؛ سيُنتج AAB موقّعاً عند توفر الهوية. لا تضف مرجع توقيع غير موجود في حساب Codemagic لأن ذلك قد يفشل التحميل قبل تنفيذ خطوات البناء.
5. اختبر AAB عبر Internal testing قبل النشر العام.

لا تغيّر `applicationId` (`com.alabqari.alabqari`) بعد نشر التطبيق. لا تفقد مفتاح الرفع؛ فقدانه يعطل تحديثات التطبيق بالطريقة المعتادة.

## 8. الإعلانات والدفع والاشتراكات

الإعلانات معطلة افتراضياً ولا تستخدم لفتح التلميحات. التلميح الأول يستهلك قلباً واحداً من محفظة خادمية حدها الأقصى خمسة قلوب، ويُستعاد قلب كل 30 دقيقة. التلميح الثاني يُفتح من الحساب نفسه بعد التلميح الأول، مع تحقق RPC من ملكية ملف اللاعب. واجهة التطبيق لا تعرض حساب ولي أمر أو ملفات متعددة. تبقى جداول الملكية القديمة داخل قاعدة البيانات للتوافق مع سجلات اللاعبين وRLS؛ لا تحذفها ولا تغيّر معرفاتها.

المتجر المضاف في Migration 0011 يبيع عناصر تجميلية بالعملات الافتراضية فقط. الدفع الحقيقي وGoogle Play Billing والاشتراكات لم تُفعّل؛ تتطلب مزوداً وحساب مطور والتحقق من الإيصالات وWebhooks ومعالجة الاستردادات قبل إطلاقها. تبقى `ENABLE_PAYMENTS` و`ENABLE_SUBSCRIPTIONS` مغلقتين.

## 9. التحقق محلياً

```bash
node scripts/validate_release.mjs
(cd app && ./tool/bootstrap_platforms.sh && flutter pub get && flutter analyze --fatal-infos && flutter test)
```

يستخدم Node.js 22 في CI لتشغيل مدقق المحتوى وأدوات Web Service Worker؛ يقرأ المدقق محرك التقييم المحلي من `backend/src/evaluate.js` كمرجع اختباري فقط. لا يتم تثبيت حزم خادم Backend أو تشغيل API أو استضافة مجلد `backend/`.

## 10. قبل النشر العام

- استكمال بيانات سياسة الخصوصية والشروط ومعلومات الدعم الحقيقية.
- مراجعة Google Play Families وData safety والجمهور المستهدف.
- نشر صفحة حذف الحساب العامة (`admin/account-deletion.html`) على رابط HTTPS مستقل عند الحاجة إلى رابط عام في Play Console؛ هذه الصفحة ليست لوحة إدارة. صفحة حذف الحساب العامة تستخدم الآن وظيفة `alabqari-account-deletion` في Supabase Edge. انشرها بالأمر `supabase functions deploy alabqari-account-deletion`، وأبقِ تحقق JWT الافتراضي مفعلاً. تتطلب الوظيفة جلسة Auth ببريد موثق وإعادة مصادقة خلال آخر 10 دقائق، كما تحمي Migration 0032 المالك النشط الأخير وتنظف سجل المشتريات قبل حذف مستخدم Auth. اختبرها على حساب Staging غير مالك قبل نشر رابطها في Play Console. تحتفظ Migration 0032 بمعرّفات المعاملة وحالتها ومبلغها وعملتها بعد إزالة ربطها بالمستخدم وتفريغ الحمولة الخام؛ لا تعتمد وجود الملف وحده كدليل نشر.
- اختبار RLS والنسخ الاحتياطي والاستعادة ومراقبة API.
- اختبار أجهزة Android فعلية ومتصفحات Web مختلفة.
- اعتماد التوقيع الدائم ورفع AAB إلى مسار اختبار داخلي.


## آخر ترحيلات المحتوى والبطولات

إذا كانت قاعدة البيانات مطبقة حتى `0022_vocabulary_world_levels.sql`، نفّذ `0023_complete_1000_level_catalog.sql` ثم `0024_multi_round_tournaments.sql` ثم `0025_admin_player_controls.sql` ثم `0026_child_safe_hint_hearts.sql` ثم `0027_single_account_email_otp.sql` بالترتيب. يضيف `0027` إجراءً خادمياً يربط الحساب بملف لاعب واحد افتراضي ويزيل مطالبة كلمة مرور إضافية من مسار التلميح الثاني. لا يحذف أي ملف أو تقدم قديم. إذا كانت القاعدة عند `0026` نفّذ `0027` فقط. لا تعِد تطبيق ترحيل سبق نجاحه.


## رمز التحقق بالبريد

بعد تطبيق `0027_single_account_email_otp.sql`، اتبع `docs/SUPABASE_EMAIL_OTP_AR.md` لتغيير قوالب Confirm signup وMagic Link إلى رمز `{{ .Token }}` وضبط SMTP.


## المنافسة السحابية وتحديات الأصدقاء

المنافسة السحابية والبطولات وتحديات الأصدقاء تستخدم واجهات Supabase RPC المصادق عليها؛ لا تحتاج إلى نشر مجلد `backend/` أو تعيين `API_BASE_URL`. لا تضع `SUPABASE_SERVICE_ROLE_KEY` في التطبيق أو Codemagic. مجلد Backend القديم محفوظ كمرجع لمحرك التحقق المحلي واختبارات التوافق، وليس خدمة تشغيلية.


## تحويل عالم الأشكال إلى عالم المتاهات

بعد إكمال الترحيلات حتى `0027_single_account_email_otp.sql`، نفّذ `supabase/migrations/0028_replace_shapes_world_with_maze.sql` مرة واحدة. يحوّل العالم والنمط والمراحل المئة الموجودة في مواضعها، مع الحفاظ على UUIDs وسجلات إكمال اللاعبين والنجوم وcontent_version. لا تنفّذ migration 0028 قبل نسخ احتياطي، وجرّبها على Staging أولاً.


### Offline failed-answer reconciliation (Migration 0033)

Apply `supabase/migrations/0033_idempotent_attempt_failure_events.sql` after `0032`. Flutter records offline mistakes with a stable `requestId`, then synchronizes them through the authenticated `alabqari_record_failed_attempt` RPC introduced in `0041`; the database checks player ownership and prevents duplicates. Do not grant direct client writes to cooldown tables. Test repeated requests with the same ID and delayed offline replay on a staging database before public release.
