# بوابات الجودة والإصدار

## فحص المحتوى

`node scripts/validate_release.mjs` يراجع:
- وجود ٤ عوالم والأعداد ٣٠/٤٠/٧٠/٤٠.
- ١٨٠ معرّف مرحلة فريداً.
- صحة أنواع المحركات السبعة، وتطابق إجابات الاختيار، وصحة تعبير الحساب الذهني وقيمته.
- مطابقة حروف مراحل الكلمات للكلمة الهدف.
- عدم تكرار رموز أزواج الذاكرة.
- وجود ١٤٠ صفاً في Seed الأساسي، و١٠ صفوف في كل من Migrations 0013 و0014 و0015 و0016، بإجمالي ١٨٠ صف `game_levels` و١٨٠ صف `level_content`.
- تسلسل ١٦ migrations.

## API

```bash
cd backend
npm install --no-audit --no-fund
npm run check
npm test
```

تشمل اختبارات API الحالية تطبيع الأرقام العربية، والاختيارات، والكلمات، والمتتاليات والترتيب والمطابقة والحساب الذهني، ونتائج الذاكرة، ورفض الإجابة الخاطئة والمحتوى غير الصالح.

## Admin

```bash
cd admin
npm install --no-audit --no-fund
npm run build
```

## Flutter

```bash
cd app
./tool/bootstrap_platforms.sh
flutter pub get
flutter analyze --fatal-infos
flutter test --reporter expanded
flutter build apk --release
flutter build appbundle --release
flutter build web --release
```

الاختبارات داخل `app/test` تتحقق من المحتوى المحمّل وبدء واجهة التطبيق. لابد من تنفيذ هذه الأوامر فعلياً؛ ملفات YAML وحدها ليست دليلاً على نجاح البناء.

## بوابة قبول النشر

لا تُعلّم الإصدار بأنه جاهز للنشر العام إلا بعد:
- نجاح بوابات backend/admin/flutter.
- نجاح بناء AAB موقّع وWeb release.
- اختبار تسجيل ولي الأمر والبريد والتحقق وتبديل ملفات اللاعبين.
- اختبار Offline ثم Online، وانقطاع الشبكة أثناء اللعب ثم العودة.
- اختبار منع تكرار المكافآت ومزامنة الضيف.
- اختبار RLS بحسابين على قاعدة Staging.
- اختبار إغلاق الحساب/حذف بيانات الطفل واستجابة الدعم.
- مراجعة متطلبات Google Play الحالية وسياسة العائلات وData safety.
- استكمال الشراء/الإعلانات فقط بعد التحقق والامتثال، أو إبقاؤها غير مفعلة.
