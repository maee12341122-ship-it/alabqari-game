# العبقري — AL ABQARI

منصة ألعاب عربية تعليمية وذهنية متعددة العوالم، مبنية باستخدام Flutter وFlame مع دعم Android وWeb، وتشمل خادم Node.js موثوقاً، ومخططات Supabase، ولوحة إدارة ويب.

## تشغيل أول نسخة

ابدأ بقراءة [`DO_THIS_FIRST_AR.md`](DO_THIS_FIRST_AR.md) و[`CHANGELOG_DELIVERY_AR.md`](CHANGELOG_DELIVERY_AR.md). ارفع **محتويات** الحزمة إلى جذر GitHub ثم شغّل Workflow `alabqari-complete-build` في Codemagic. لا تحتاج مفاتيح خارجية لتجربة وضع الضيف والمحتوى المحلي.

## ما يتضمنه المشروع

| المكوّن | المحتوى |
|---|---|
| Flutter | تطبيق Android وWeb، واجهة عربية RTL، وضع ضيف، ملفات لاعب محلية، عوالم ومراحل، تقدم وXP وعملات وإنجازات |
| محتوى اللعبة | ٤ عوالم و٢١٠ مراحل: ذاكرة (٣٠)، أرقام (٤٠ منها ١٠ حساب ذهني)، منطق (١٠٠ منها متتاليات وترتيب ومطابقة وتفكير مكاني واستنتاج واكتشاف أنماط)، كلمات وصور (٤٠) |
| الشخصيات | أربع شخصيات كرتونية أصلية وأيقونات التطبيق وأصول العلامة |
| Backend | Node.js/Express، جلسات لعب، تحقق من الإجابات، احتساب المكافآت، مزامنة تقدم الضيف |
| Supabase | ١٩ ترحيلاً SQL، محتوى المراحل، الهوية، التقدم، المحفظة، RLS، التخزين، وسجلات الإدارة |
| Admin | لوحة ويب لإنشاء العوالم وتعديل المراحل ومحتواها؛ تعرض الإنجازات والمنتجات وسجل الإدارة للقراءة، ولا توفر حالياً محررات CRUD لهذه الأقسام |
| CI | Codemagic لبناء Android وWeb وAdmin، وGitHub Actions لفحوصات المستودع |

## شجرة المشروع

```text
app/                       Flutter Android/Web app
backend/                   trusted Node.js API
admin/                     web administration console
supabase/migrations/        ordered database migrations and game seed
scripts/                    release consistency checks
codemagic.yaml              single Codemagic build workflow
.github/workflows/          GitHub quality workflow
docs/                       deployment, privacy, security and release guides
```

## سلسلة الإصدارات المثبتة

- Flutter `3.50.4` مع Dart المضمّن في هذه النسخة.
- Android Gradle Plugin `9.3.2`.
- Gradle Wrapper `9.5.0`.
- Kotlin Gradle Plugin `2.4.20`.
- Java toolchain `17`.
- Android `minSdk 24`، و`targetSdk` يتبع Flutter SDK المثبت (API 36 في هذه السلسلة).
- Node.js `22`.

ملفات Android الثابتة موجودة في `app/android`. ينشئ `app/tool/bootstrap_platforms.sh` ملفات منصة Web المفقودة وملفات Gradle Wrapper من Flutter SDK المثبت نفسه، ثم يتحقق من عدم انحراف أرقام الإصدارات.

## محركات اللعب الحالية

تدعم اللعبة عشرة محركات فعلية: الذاكرة، الاختيار، تركيب الكلمات، اكتشاف الأنماط، المتتاليات، ترتيب العناصر، مطابقة الأزواج، الحساب الذهني، التفكير المكاني، والاستنتاج المنطقي. المحرك العاشر لاكتشاف الأنماط يضيف ١٠ شبكات رمزية (٩١–١٠٠) في عالم الذكاء؛ يستنتج الخادم الرمز الناقص من قاعدة دورية ويتحقق من جميع الخلايا قبل اعتماد الإجابة. اكتمل تنفيذ محركات اللعب العشرة على مستوى عقود المحتوى، بينما يبقى اختبار Flutter الفعلي وتوسيع المحتوى إلى ١٠٠٠ مرحلة ضمن الأعمال المتبقية.

## حدود لوحة الإدارة في هذه النسخة

تدعم اللوحة إنشاء العوالم وتغيير حالة نشر العالم وأنماطه، وإنشاء المراحل وتعديل محتواها ونشرها. أقسام الإنجازات والمنتجات وسجل الإدارة للعرض فقط في هذه النسخة؛ لا تعتبرها محررات كاملة. كما أن بطاقة «مرحلة اليوم» في التطبيق اختيار محلي ثابت حسب تاريخ اليوم، وليست بعد تحدياً سحابياً يقرأ من `daily_challenges` أو يمنح مكافأة مستقلة.

## إعداد قاعدة البيانات والخدمات السحابية

طبّق جميع ملفات `supabase/migrations/0001_...sql` إلى `0019_...sql` بالترتيب على مشروع Supabase جديد. عند وجود قاعدة بيانات طبّقت حتى `0018`، طبّق `0019_pattern_discovery_levels.sql` فقط. استخدم `SUPABASE_URL` و`SUPABASE_PUBLISHABLE_KEY` في تطبيق Flutter ولوحة الإدارة فقط. استخدم `SUPABASE_SERVICE_ROLE_KEY` في بيئة Backend فقط، ولا تضعه في Flutter أو ملفات المتصفح أو GitHub.

راجع `docs/DEPLOYMENT.md` لنشر API ولوحة الإدارة وإكمال ربط تسجيل الدخول والمزامنة. لا يعمل الحساب السحابي قبل نشر الخدمات وإضافة أسرارها؛ وضع الضيف المحلي لا يعتمد عليها.

## الدفع والإعلانات والاشتراكات

كلها مؤجلة حسب قرار المنتج. مفاتيح `ENABLE_PAYMENTS` و`ENABLE_SUBSCRIPTIONS` و`ENABLE_ADS` مغلقة افتراضياً، ولا توجد حالياً SDKs أو مفاتيح مزودين أو عملية تحصيل. انظر `docs/MONETIZATION_INTEGRATION.md` قبل تفعيل أي منها.

## الفحوصات

- `node scripts/validate_release.mjs`: فحص عدد المراحل وتطابق Seed SQL والإصدارات ووجود ملفات المنصات وعدم تسريب Service Role إلى العميل.
- `(cd backend && npm install --no-audit --no-fund && npm run check && npm test)`: فحص API واختبارات منطق التقييم.
- Codemagic وGitHub Actions يشغلان تحليل Flutter والاختبارات وبناء Android/Web على بيئة تحتوي SDKs.

راجع `RELEASE_STATUS.md` للاختبارات التي نُفذت فعلاً وحدود بيئة إنشاء الحزمة. نجاح إنشاء APK لا يساوي إعداد حساب Play Console أو توقيع الإصدار الدائم.
