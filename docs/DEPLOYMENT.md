# دليل النشر — AL ABQARI

## 1. أول تشغيل عبر GitHub وCodemagic

1. فك ضغط الحزمة.
2. ارفع **كل محتويات المجلد** إلى جذر مستودع GitHub. يجب أن يكون `codemagic.yaml` في جذر المستودع، بجانب مجلدات `app` و`backend` و`admin` و`supabase`. مجلد `admin` يحتفظ بواجهة الويب القديمة بالمستودع، لكنه ليس مطلوباً لتشغيل لوحة المشرف الجديدة داخل تطبيق Flutter.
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
| Node.js | 22 |
| Android minSdk | 24 |
| Android targetSdk | Flutter SDK target (API 36 مع هذه السلسلة) |

لا تحدث إصداراً واحداً بمعزل عن بقية السلسلة. راجع ملاحظات Flutter 3.50 الخاصة بتغييرات Android Gradle قبل أي ترقية.

## 4. Supabase

1. أنشئ مشروع Supabase جديداً.
2. طبّق سلسلة `supabase/migrations/0001` إلى `0046` بالترتيب على قاعدة جديدة. لقاعدة موجودة، افحص آخر migration مطبقاً فعلياً عبر `supabase migration list --linked` ثم اتبع جدول الاستكمال في `DO_THIS_FIRST_AR.md`؛ لا تفترض أن رقم الملف وحده يكفي بسبب تعارض تاريخي سابق حول `0041`. تأكد أن `0041` المسجل هو `0041_authenticated_game_rpcs.sql` وأن `0042` هو `0042_engagement_snapshot_rpc.sql` قبل استكمال `0043` إلى `0046`. لا تستخدم reset ولا تعِد تطبيق ترحيل سبق نجاحه تحت محتوى مختلف.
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

متغيرات الخادم فقط:

- `SUPABASE_URL`
- `SUPABASE_SERVICE_ROLE_KEY`
- `CORS_ORIGINS`
- `PORT` (اختياري؛ الافتراضي في الخادم موثق في `backend/README.md`)

## 5. Backend

انشر مجلد `backend` باستخدام Node.js 22 أو Dockerfile المرفق على خدمة تدعم HTTPS. أضف متغيرات الخادم في لوحة الاستضافة، ولا ترفع ملف `.env`. عيّن `CORS_ORIGINS` إلى نطاق Flutter Web الفعلي (وعناوين التطبيقات التي تستخدم API عند الحاجة)، ثم اختبر `/api/v1/health`، تسجيل الدخول، إنشاء ملف لاعب، بدء مرحلة، إرسال إجابة صحيحة وخاطئة، وربط تقدم الضيف.

استخدم مجموعة Codemagic الحالية `ALABQARI_SUPABASE` (وأنشئها فقط إذا لم تكن موجودة)، وأضف إليها: `SUPABASE_URL` و`SUPABASE_PUBLISHABLE_KEY` و`API_BASE_URL`. لا تحتاج لوحة Flutter الداخلية إلى متغيرات `VITE_*`. علّم القيم السرية Secret، ثم أضف المجموعة إلى قسم `environment` داخل Workflow `alabqari-complete-build` في `codemagic.yaml` بهذا الشكل:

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

احتفظ بهذه المجموعة خارج YAML إذا كنت تريد أول بناء محلياً بوضع الضيف دون أسرار. Codemagic لا يمرر مجموعات المتغيرات إلى Workflow إلا عند ربطها به. لا تضع `SUPABASE_SERVICE_ROLE_KEY` في هذه المجموعة أو في Codemagic الخاص بتطبيق العميل؛ يبقى في بيئة Backend فقط.

## 6. لوحة المشرف داخل تطبيق الهاتف

لوحة المشرف واجهة Flutter أصلية داخل التطبيق، وتفتح من زر «لوحة المشرف» في الرئيسية بعد التحقق من سجل `admin_members`. لا تعتمد على موقع ويب ولا على متغير `ADMIN_CONSOLE_URL`. تتضمن الأقسام:

- نظرة عامة وسجل التدقيق.
- إنشاء العوالم وتعديلها، وإضافة أنماط اللعب ونشرها أو إخفاؤها.
- إنشاء المراحل وتحرير محتواها والتحقق منه قبل النشر.
- إنشاء حملات الإشعارات ومتابعة طابورها.
- جدولة إطلاق عالم أو نمط أو مرحلة.
- عرض ملفات اللاعبين وأرصدتهم، وتعطيل/إعادة تفعيل ملف أو تعديل الرصيد عبر Backend.
- إضافة المنتجات وتعديل أسعارها وبياناتها وإيقافها أو تفعيلها.
- إنشاء المهام اليومية والأسبوعية والتحديات اليومية.
- رفع الصور والصوتيات من الهاتف إلى مكتبة الوسائط ونسخ روابطها العامة.
- إدارة أعضاء المشرفين وأدوارهم؛ هذا القسم لمالك النظام فقط، ولا ينشئ حساب Auth جديداً.

### إعداد العمليات الإدارية الحساسة

أضف `API_BASE_URL` إلى مجموعة Codemagic `ALABQARI_SUPABASE` ليشير إلى عنوان Backend المنشور باستخدام HTTPS. يمر عبره تعديل الأرصدة وتعطيل ملفات اللاعبين وإنشاء حملات الإشعارات. لا تضع مفتاح `SUPABASE_SERVICE_ROLE_KEY` داخل التطبيق أو مجموعة العميل؛ يبقى في بيئة Backend فقط.

### متطلبات المحتوى والوسائط والإشعارات

- يجب تطبيق ترحيل `0046_admin_media_release_and_rich_notifications.sql` بعد جميع الترحيلات السابقة حتى تتوفر مكتبة الوسائط وجدولة الإطلاقات والإشعارات المصورة.
- رفع الوسائط يحتاج Bucket باسم `alabqari-public-media` وسياسات Storage وRLS التي يضيفها الترحيل 0046. الحد الأقصى للملف 10 ميجابايت.
- نشر العالم أو النمط أو المرحلة فوراً يتم عبر صلاحيات Supabase المحمية. أما الإطلاق المجدول فيحتاج إلى تشغيل عامل الجدولة في خادم Node.js.
- إنشاء حملة إشعار يحفظها في طابور موثوق. إرسال إشعارات الهاتف يتطلب إعداد Firebase Admin وتسجيل أجهزة اللاعبين، واستمرار عامل الإشعارات في Backend. حفظ الحملة لا يعني أن Push وصل إلى الجهاز.
- إدارة المتجر متاحة للمالك والمدير حسب RLS. إدارة المحتوى والمهام متاحة أيضاً لمحرر المحتوى. إدارة فريق المشرفين للمالك فقط.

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
(cd backend && npm install --no-audit --no-fund && npm run check && npm test)
(cd admin && npm install --no-audit --no-fund && npm run build)
(cd app && ./tool/bootstrap_platforms.sh && flutter pub get && flutter analyze --fatal-infos && flutter test)
```

## 10. قبل النشر العام

- استكمال بيانات سياسة الخصوصية والشروط ومعلومات الدعم الحقيقية.
- مراجعة Google Play Families وData safety والجمهور المستهدف.
- نشر صفحة حذف الحساب العامة (`admin/account-deletion.html`) على رابط HTTPS مستقل عند الحاجة إلى رابط عام في Play Console؛ هذه الصفحة ليست لوحة إدارة. اضبط عنوان Backend العام داخل الصفحة عند نشرها، ثم اختبر `DELETE /api/v1/account` على Staging بعد رمز OTP حديث. يحمي Backend وقاعدة البيانات آخر مالك نشط حتى مع الطلبات المتزامنة، ويكتب سجل تدقيق. تحتفظ Migration 0032 بمعرّفات المعاملة وحالتها ومبلغها وعملتها بعد إزالة ربطها بالمستخدم وتفريغ الحمولة الخام؛ لا تعتمد وجود الملف وحده كدليل نشر.
- اختبار RLS والنسخ الاحتياطي والاستعادة ومراقبة API.
- اختبار أجهزة Android فعلية ومتصفحات Web مختلفة.
- اعتماد التوقيع الدائم ورفع AAB إلى مسار اختبار داخلي.


## آخر ترحيلات المحتوى والبطولات

إذا كانت قاعدة البيانات مطبقة حتى `0022_vocabulary_world_levels.sql`، نفّذ `0023_complete_1000_level_catalog.sql` ثم `0024_multi_round_tournaments.sql` ثم `0025_admin_player_controls.sql` ثم `0026_child_safe_hint_hearts.sql` ثم `0027_single_account_email_otp.sql` بالترتيب. يضيف `0027` إجراءً خادمياً يربط الحساب بملف لاعب واحد افتراضي ويزيل مطالبة كلمة مرور إضافية من مسار التلميح الثاني. لا يحذف أي ملف أو تقدم قديم. إذا كانت القاعدة عند `0026` نفّذ `0027` فقط. لا تعِد تطبيق ترحيل سبق نجاحه.


## رمز التحقق بالبريد

بعد تطبيق `0027_single_account_email_otp.sql`، اتبع `docs/SUPABASE_EMAIL_OTP_AR.md` لتغيير قوالب Confirm signup وMagic Link إلى رمز `{{ .Token }}` وضبط SMTP.


## إعداد Backend السحابي

لإظهار المنافسة السحابية والبطولات وتحديات الأصدقاء، انشر مجلد `backend` على خدمة HTTPS، ثم أضف `API_BASE_URL` إلى مجموعة Codemagic `ALABQARI_SUPABASE` بقيمة عنوان الخدمة دون مسار `/api`. يجب أن تحتوي بيئة استضافة Backend على `SUPABASE_URL` و`SUPABASE_SERVICE_ROLE_KEY` و`CORS_ORIGINS`. لا تضع `SUPABASE_SERVICE_ROLE_KEY` في التطبيق أو مجموعة متغيرات Flutter. عند غياب `API_BASE_URL` تظهر للمستخدم رسالة بسيطة بأن المنافسة عبر الإنترنت غير متاحة بدلاً من تفاصيل تقنية.


## تحويل عالم الأشكال إلى عالم المتاهات

بعد إكمال الترحيلات حتى `0027_single_account_email_otp.sql`، نفّذ `supabase/migrations/0028_replace_shapes_world_with_maze.sql` مرة واحدة. يحوّل العالم والنمط والمراحل المئة الموجودة في مواضعها، مع الحفاظ على UUIDs وسجلات إكمال اللاعبين والنجوم وcontent_version. لا تنفّذ migration 0028 قبل نسخ احتياطي، وجرّبها على Staging أولاً.


### Offline failed-answer reconciliation (Migration 0033)

Apply `supabase/migrations/0033_idempotent_attempt_failure_events.sql` after `0032`. The API endpoint `POST /api/v1/attempts/failure` requires a verified user token, an owned active player profile, an existing repository level ID, and a unique `requestId`. The client should reuse the same request ID for retries. The migration restricts the event table and RPC to `service_role`; never grant direct client writes to the cooldown tables. Test repeated requests with the same ID and delayed offline replay on a staging database before public release.
