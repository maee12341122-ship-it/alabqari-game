# AL ABQARI — حالة حزمة المصدر v1.1.1

## ما تم تضمينه

- تطبيق Flutter Android/Web مع العربية وRTL ووضع الضيف ومحتوى محلي.
- ٤ عوالم و١٤٠ مرحلة: ذاكرة ٣٠، رياضيات ٣٠، منطق ٤٠، كلمات ٤٠.
- ١٥ تعريف إنجاز وأربع شخصيات كرتونية وأصول العلامة.
- Node.js API لتقييم المراحل والتقدم ومزامنة تقدم الضيف.
- ١٠ ملفات Supabase migrations تشمل Seed المحتوى وسياسات RLS والتحقق الخادمي.
- لوحة إدارة Vite/Supabase: إنشاء العوالم وتعديل المراحل مدعومان؛ صفحات الإنجازات والمنتجات وسجل الإدارة للعرض فقط.
- بطاقة «مرحلة اليوم» اختيار محلي ثابت حسب التاريخ؛ ربط جداول التحديات اليومية وتسجيل نتائجها ومكافآتها غير مكتمل في التطبيق.
- إعداد Android متناسق مع Flutter 3.50.4: AGP 9.3.1، Gradle 9.5.0، Kotlin 2.4.20، Java 17، minSdk 24، والـ target SDK من Flutter SDK.
- Codemagic Workflow واحد لبناء Flutter Android APK/Web ولوحة Admin، دون فرض مجموعات أسرار عند أول بناء.
- GitHub Actions لفحص المحتوى والخادم واللوحة وتحليل Flutter.
- مفاتيح الدفع والإعلانات والاشتراكات مغلقة افتراضياً؛ لا يوجد ربط مزود دفع أو إعلانات في هذه النسخة.

## الفحوصات المنفذة في بيئة إعداد الحزمة

- `node --check` على سكربت التحقق وملفات Backend الأساسية.
- `node scripts/validate_release.mjs`: اجتاز فحص العوالم والمراحل وSeed SQL والإنجازات والأصول وسلسلة إصدارات Android وCodemagic وعدم وجود Service Role داخل كود العميل.
- `bash -n app/tool/bootstrap_platforms.sh`: فحص صياغة سكربت التهيئة.
- Backend: `npm run check` و`npm test`؛ اختبارات منطق التقييم الخمسة.
- `node --check admin/src/main.js`.
- إعادة التحقق في جلسة المراجعة الحالية: `node scripts/validate_release.mjs` و`bash -n app/tool/bootstrap_platforms.sh` و`backend/npm run check` نجحت؛ اختبارات Backend الخمسة نجحت.

## حدود التحقق

بيئة المراجعة الحالية لا تحتوي Flutter أو Dart SDK؛ لذلك لم يمكن تشغيل `flutter pub get`, `flutter analyze`, `flutter test`, ولا إنتاج APK/AAB/Web. كما لم تكتمل محاولة تثبيت اعتماديات Admin عبر npm بسبب انتهاء مهلة الاتصال، لذلك لم يُنفذ `vite build` هنا. هذه الخطوات مضمنة في Codemagic وGitHub Actions لتُشغّل على بيئة تحتوي SDKs واتصال الحزم بعد رفع المستودع. Backend checks والاختبارات نجحت فعلياً في هذه الجلسة.

لا توجد بيانات حسابات أو مفاتيح خارجية داخل الحزمة. أول بناء Codemagic لا يتطلب مفاتيح Supabase أو الدفع أو الإعلانات أو حساب Google Play. يعمل وضع الضيف والمحتوى المحلي دونها. لتفعيل الحساب السحابي، انشر Supabase وBackend ثم أضف مجموعة متغيرات العميل إلى Workflow كما هو موضح في `docs/DEPLOYMENT.md`. نسخة APK Release غير الموقعة بمفتاح رفع دائم مخصصة للتجربة فقط. إنشاء AAB يتطلب Keystore مضافاً إلى Code signing identities ومرجعاً في YAML.

## قرار الاستخدام

هذه حزمة مصدر مرشحة للبناء المتكامل عبر Codemagic، وليست شهادة نجاح بناء تم تنفيذه في هذا الحاوي. مرجع خطوات الرفع والتشغيل هو `DO_THIS_FIRST_AR.md`.
