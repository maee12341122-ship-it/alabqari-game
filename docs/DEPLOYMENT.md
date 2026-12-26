# دليل النشر — AL ABQARI

## 1. أول تشغيل عبر GitHub وCodemagic

1. فك ضغط الحزمة.
2. ارفع **كل محتويات المجلد** إلى جذر مستودع GitHub. يجب أن يكون `codemagic.yaml` في جذر المستودع، بجانب مجلدات `app` و`backend` و`admin` و`supabase`.
3. أضف المستودع في Codemagic واختر ملف الإعداد `codemagic.yaml`.
4. شغّل Workflow `alabqari-complete-build`.
5. نزّل Artifacts الناتجة: APK للفحص، ومخرجات Flutter Web، ومخرجات Admin.

لا يحتاج أول بناء إلى Supabase أو Google Play أو مفاتيح الإعلانات والدفع. أول تشغيل يعرض وضع الضيف والمحتوى المحلي.

## 2. ما ينتجه Workflow

- `app-debug.apk`: تثبيت واختبار.
- `app-release.apk`: APK Release للتجربة. إن لم يُضف Keystore دائم، يوقّع بمفتاح Debug ولا يصلح لتحديث تطبيق منشور على Google Play.
- `app/build/web/`: مخرجات Flutter Web.
- `admin/dist/`: مخرجات لوحة الإدارة.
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
2. نفّذ ملفات `supabase/migrations/0001_...sql` حتى `0026_child_safe_hint_hearts.sql` بالترتيب على مشروع جديد. إذا كانت قاعدة البيانات وصلت إلى `0022_vocabulary_world_levels.sql`، نفّذ `0023_complete_1000_level_catalog.sql` ثم `0024_multi_round_tournaments.sql` ثم `0025_admin_player_controls.sql` ثم `0026_child_safe_hint_hearts.sql` بالترتيب. إذا كانت وصلت إلى `0024`، نفّذ `0025` ثم `0026`. إذا كانت وصلت إلى `0025`، نفّذ `0026` فقط.
3. تحقق من وجود 10 عوالم و1,000 مرحلة و15 إنجازاً، مع بيانات المحتوى والتلميحات، ثم اختبر RLS بجلسات مختلفة.
4. أنشئ حساب المالك، ثم استخدم `supabase/OWNER_BOOTSTRAP.sql.example` بعد استبدال البريد بالقيمة الصحيحة.
5. اضبط تأكيد البريد وروابط إعادة التعيين وسياسة كلمات المرور.
6. أضف روابط إعادة التوجيه المسموحة في Supabase Auth > URL Configuration:
   - Android: `com.alabqari.alabqari://login-callback/`
   - Web: أصل النطاق المنشور الفعلي، مثل `https://YOUR_WEB_DOMAIN` (لا تستخدم المثال حرفياً).
   - أضف نطاق المعاينة المؤقت فقط عند الحاجة للاختبار، ثم أزله قبل الإنتاج.
7. اختبر إنشاء الحساب، وصول رسالة التحقق، إعادة إرسال الرسالة، تسجيل الدخول، طلب استعادة كلمة المرور، وفتح رابط الاستعادة ثم حفظ كلمة المرور الجديدة على Android وWeb.
8. لا تعطل RLS ولا تمنح العميل `service_role`.

متغيرات العميل في Codemagic:

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY`

متغيرات الخادم فقط:

- `SUPABASE_URL`
- `SUPABASE_SERVICE_ROLE_KEY`
- `CORS_ORIGINS`
- `PORT` (اختياري؛ الافتراضي في الخادم موثق في `backend/README.md`)

## 5. Backend

انشر مجلد `backend` باستخدام Node.js 22 أو Dockerfile المرفق على خدمة تدعم HTTPS. أضف متغيرات الخادم في لوحة الاستضافة، ولا ترفع ملف `.env`. عيّن `CORS_ORIGINS` إلى نطاق اللعبة ولوحة الإدارة الفعليين، ثم اختبر `/api/v1/health`، تسجيل الدخول، إنشاء ملف لاعب، بدء مرحلة، إرسال إجابة صحيحة وخاطئة، وربط تقدم الضيف.

استخدم مجموعة Codemagic الحالية `ALABQARI_SUPABASE` (وأنشئها فقط إذا لم تكن موجودة)، وأضف إليها: `SUPABASE_URL` و`SUPABASE_PUBLISHABLE_KEY` و`API_BASE_URL` و`VITE_SUPABASE_URL` و`VITE_SUPABASE_PUBLISHABLE_KEY`. علّم القيم السرية Secret، ثم أضف المجموعة إلى قسم `environment` داخل Workflow `alabqari-complete-build` في `codemagic.yaml` بهذا الشكل:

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

## 6. لوحة الإدارة

تدعم اللوحة إنشاء العوالم وتحديث نشرها، إنشاء المراحل وتحريرها ونشرها، إدارة التلميحات والمهام والتحديات اليومية، صفحات المنتجات والإنجازات حسب عناصر التحكم المتاحة، وسير عمل إنشاء البطولات والجولات وتحديث حالاتها. لا تعتبر حماية الواجهة بديلاً عن RLS؛ اختبر أدوار المالك والمدير والقراءة فقط على Staging.

تحتاج لوحة الإدارة مشروع Supabase منشوراً ومتغيرين عامين فقط:

- `VITE_SUPABASE_URL`
- `VITE_SUPABASE_PUBLISHABLE_KEY`
- `VITE_API_BASE_URL` (رابط Backend المنشور عبر HTTPS؛ بدونه تكون أزرار تعطيل/تفعيل ملفات اللاعبين غير فعالة)

من مجلد `admin` نفّذ `npm install --no-audit --no-fund` ثم `npm run build`، وانشر `admin/dist` على HTTPS. صلاحيات جداول الإدارة تقررها RLS والدور المسجل في قاعدة البيانات؛ لا تعتمد على إخفاء الأزرار كوسيلة حماية.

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

الإعلانات معطلة افتراضياً، ولا تُستخدم لفتح التلميح الثاني. التلميح الأول يستهلك قلباً واحداً من محفظة خادمية حدها الأقصى خمسة قلوب، ويُستعاد قلب كل 30 دقيقة. التلميح الثاني يتطلب إعادة تأكيد كلمة مرور ولي الأمر ثم RPC يتحقق من ملكية ملف الطفل. تبقى أي إعلانات أخرى خارج مسار التلميحات اختيارية ومحصورة في ملفات البالغين المتصلة وفق إعدادات الموافقة. لا تعرض إعلانات لملفات الأطفال أو الضيوف، ولا تفعّل AdMob قبل إعداد الخصوصية ومراجعة تصنيف الجمهور المستهدف.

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
- تنفيذ حذف الحساب والبيانات واختباره قبل استقبال مستخدمين.
- اختبار RLS والنسخ الاحتياطي والاستعادة ومراقبة API.
- اختبار أجهزة Android فعلية ومتصفحات Web مختلفة.
- اعتماد التوقيع الدائم ورفع AAB إلى مسار اختبار داخلي.


## آخر ترحيلات المحتوى والبطولات

إذا كانت قاعدة البيانات مطبقة حتى `0022_vocabulary_world_levels.sql`، نفّذ `0023_complete_1000_level_catalog.sql` ثم `0024_multi_round_tournaments.sql` ثم `0025_admin_player_controls.sql` ثم `0026_child_safe_hint_hearts.sql`. الأول يضيف 490 مستوى لإكمال 10 عوالم × 100 مرحلة ويرفع حد مزامنة الضيف إلى 1,000 سجل؛ الثاني ينشئ البطولات والجولات؛ الثالث يضيف أدوات إدارة ملفات اللاعبين مع سجل تدقيق؛ والرابع يضيف محفظة القلوب الخادمية وصلاحية فتح التلميح الإضافي بعد موافقة ولي الأمر. للمشروع الجديد نفّذ جميع migrations من 0001 إلى 0026 بالترتيب. لا تعِد تطبيق ترحيل سبق نجاحه.


## إعداد Google Sign-In

فعّل Google ضمن Supabase Authentication → Providers. أنشئ Web OAuth Client ID وAndroid OAuth Client ID في Google Cloud، وسجّل callback الخاص بمشروع Supabase في Google Console. أضف `com.alabqari.alabqari://login-callback/` وأصل Web المنشور إلى Supabase Auth Redirect URLs. زر التطبيق يستخدم Supabase `signInWithOAuth(OAuthProvider.google)` ويفتح المتصفح؛ اكتمال الدخول يُلتقط من `onAuthStateChange`. اختبر على Android وWeb في مشروع Staging بعد إدخال بيانات المزود، ولا تضع Client Secret في التطبيق أو GitHub.

## تجربة الحساب والمصادقة في التطبيق

يوفر التطبيق تنقلاً سفلياً ثابتاً للرئيسية والمنافسة والإنجازات والملف الشخصي. من صفحة الحساب يمكن فتح الإعدادات. يدعم نموذج ولي الأمر التحقق من البريد، وإعادة إرسال التفعيل، وطلب رابط استعادة كلمة المرور؛ يستقبل التطبيق حدث `passwordRecovery` عالمياً وينقلك إلى شاشة تعيين كلمة مرور جديدة. يحتاج Android إلى تسجيل scheme في Manifest وإضافة URI أعلاه إلى Supabase Redirect URLs. لا يُعد هذا اختباراً لخدمة البريد؛ اختبر رسائل SMTP/Email provider وروابط Redirect على مشروع Staging قبل الإنتاج.
