# AL ABQARI — حالة المصدر بعد إضافة محرك الترتيب

## محتوى الإصدار الحالي

- ٤ عوالم و١٦٠ مرحلة: الذاكرة ٣٠، الأرقام ٣٠، الذكاء ٦٠، الكلمات والصور ٤٠.
- خمسة محركات لعب: الذاكرة، الاختيار، تركيب الكلمات، المتتاليات، وترتيب العناصر.
- عالم الذكاء يحتوي على ١٠ مراحل متتاليات (٤١–٥٠) و١٠ مراحل ترتيب (٥١–٦٠).
- ١٥ إنجازاً وأربع شخصيات كرتونية وأصول العلامة.
- Backend Node.js يقيم الإجابات ويحتسب المكافآت خادمياً، بما فيها إجابات محرك الترتيب كمصفوفة عناصر مرتبة.
- ١٤ ملف SQL migrations. Migration `0014_ordering_engine_levels.sql` تضيف المراحل ٥١–٦٠ وتلميحاتها، ولا تعدل معرفات المراحل السابقة.
- لوحة الإدارة تسمح بإنشاء محتوى ordering وتتحقق من أن answer permutation كامل لعناصر items.
- الدفع والإعلانات والاشتراكات تظل معطلة افتراضياً.

## فحوصات هذه الدفعة

- `node --check` لملفات Backend وAdmin وRelease Validator: ناجح.
- `node scripts/validate_release.mjs`: ناجح، ٤ عوالم و١٦٠ مرحلة و١٤ migration.
- `cd backend && npm run check`: ناجح.
- `cd backend && npm test`: ناجح، ١١/١١ اختباراً.
- `bash -n app/tool/bootstrap_platforms.sh`: ناجح.
- تحليل YAML لـ `codemagic.yaml`: ناجح.
- تحقق مستقل من تطابق المراحل العشر الجديدة بين كتالوج Offline وMigration SQL وبصمات SHA-256: ناجح.

## حدود الفحص

بيئة التحرير لا تحتوي Flutter أو Dart SDK؛ لذلك لم يتم تشغيل `flutter pub get` أو `flutter analyze` أو `flutter test` أو بناء APK/AAB/Web. لم تُنفذ Migration 0014 على قاعدة Supabase فعلية، ولم يُنفذ `vite build` للوحة الإدارة. يجب اعتماد فحص Flutter والبناء من Codemagic، وتشغيل Migration 0014 على Supabase بعد Migration 0013.

هذه حزمة مصدر معدلة وليست شهادة نجاح بناء أو نشر. لا تعتبر التطبيق جاهزاً للنشر العام حتى تنجح بوابات Flutter والبناء، وتُختبر حسابات اللاعبين وRLS والمزامنة وOffline/Online على بيئة Staging.
