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
| Android Gradle Plugin | 9.3.1 |
| Gradle | 9.5.0 |
| Kotlin Gradle Plugin | 2.4.20 |
| Java | 17 |
| Node.js | 22 |
| Android minSdk | 24 |
| Android targetSdk | Flutter SDK target (API 36 مع هذه السلسلة) |

لا تحدث إصداراً واحداً بمعزل عن بقية السلسلة. راجع ملاحظات Flutter 3.50 الخاصة بتغييرات Android Gradle قبل أي ترقية.

## 4. Supabase

1. أنشئ مشروع Supabase جديداً.
2. نفّذ `supabase/migrations/0001_extensions_and_identity.sql` حتى `0010_verified_progress.sql` بالترتيب.
3. تأكد من إضافة العوالم الأربعة والمراحل الـ١٤٠ والإنجازات الـ١٥ من Seed.
4. أنشئ حساب المالك، ثم استخدم `supabase/OWNER_BOOTSTRAP.sql.example` بعد استبدال البريد بالقيمة الصحيحة.
5. اضبط تأكيد البريد وروابط إعادة التعيين وسياسة كلمات المرور.
6. لا تعطل RLS ولا تمنح العميل `service_role`.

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

بعد النشر، أضف في متغيرات بيئة تطبيق Codemagic (يمكن أن تكون في مجموعة واحدة):

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY`
- `API_BASE_URL`
- `VITE_SUPABASE_URL`
- `VITE_SUPABASE_PUBLISHABLE_KEY`

ثم أعد تشغيل Workflow لإعادة بناء Flutter وAdmin بالقيم الصحيحة. لا تضع `SUPABASE_SERVICE_ROLE_KEY` في Codemagic الخاص بالتطبيق أو في أي مكان ضمن كود العميل؛ يبقى في بيئة Backend فقط.

## 6. لوحة الإدارة

تحتاج لوحة الإدارة مشروع Supabase منشوراً ومتغيرين عامين فقط:

- `VITE_SUPABASE_URL`
- `VITE_SUPABASE_PUBLISHABLE_KEY`

من مجلد `admin` نفّذ `npm install --no-audit --no-fund` ثم `npm run build`، وانشر `admin/dist` على HTTPS. صلاحيات جداول الإدارة تقررها RLS والدور المسجل في قاعدة البيانات؛ لا تعتمد على إخفاء الأزرار كوسيلة حماية.

## 7. توقيع Android وGoogle Play

للتجربة لا تحتاج مفتاح نشر دائم. لإصدار Play:

1. أنشئ Upload Keystore خاصاً بالتطبيق واحتفظ بنسخة مشفرة خارج المستودع.
2. أضف ملف Keystore وكلمات المرور وAlias إلى إعدادات التوقيع الآمنة في Codemagic.
3. اربط القيم بالمتغيرات التي يقرأها `app/android/app/build.gradle.kts`: `CM_KEYSTORE_PATH`, `CM_KEYSTORE_PASSWORD`, `CM_KEY_ALIAS`, `CM_KEY_PASSWORD`.
4. أعد تشغيل Workflow؛ سيُنتج AAB عند توفر القيم الأربعة.
5. اختبر AAB عبر Internal testing قبل النشر العام.

لا تغيّر `applicationId` (`com.alabqari.alabqari`) بعد نشر التطبيق. لا تفقد مفتاح الرفع؛ فقدانه يعطل تحديثات التطبيق بالطريقة المعتادة.

## 8. الدفع والإعلانات والاشتراكات

غير مفعلة الآن بناءً على قرار المشروع. المفاتيح الافتراضية جميعها `false`. قبل التفعيل، اختر مزود الخدمة، وأضف تحقق الإيصالات وWebhooks من الخادم، ومنع تكرار المعاملات، والاسترداد، والاستعادة، ومراعاة متطلبات الأطفال والخصوصية. لا تجعل العميل يقرر ملكية اشتراك أو عملية شراء.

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
