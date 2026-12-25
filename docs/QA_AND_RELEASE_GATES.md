# بوابات الجودة والإصدار — AL ABQARI

## فحص المحتوى

`node scripts/validate_release.mjs` يراجع:
- 10 عوالم و1,000 UUID فريد، بمئة مرحلة لكل عالم.
- دعم محركات المحتوى العشرة: memory, choice, word, sequence, ordering, matching, arithmetic, spatial, deduction, pattern.
- إجابات المحركات وتركيبات المحتوى والتلميحات والبصمات، ومطابقة كل مستوى مع Migration المصدر.
- 1,000 صف `game_levels` و1,000 صف `level_content` في السلسلة الكاملة؛ Migration 0023 تضيف 490 صفاً جديداً لكل جدول.
- 25 ترحيلاً متسلسلاً، مع migrations 0023 و0024 للتوسعة والبطولات و0025 لإدارة ملفات اللاعبين.
- حد مزامنة الضيف 1,000 سجل، ومفتاح idempotency ثابتاً لكل لاعب.
- عدم ظهور `SUPABASE_SERVICE_ROLE_KEY` في Flutter أو Admin، وبقاء مفاتيح التجارة مغلقة افتراضياً.
- تحقق إدارة ملفات اللاعبين: endpoint موثق، سبب إلزامي، RPC خادمي محدود للمالك/المدير، وسجل تدقيق.

## Backend

```bash
cd backend
npm install --no-audit --no-fund
npm run check
npm test
```

تختبر المجموعة الحالية جميع المراحل الألف عبر evaluator الخادمي، والمحركات، والتطبيع العربي، والأجوبة المرفوضة، وقواعد التسجيل والجولات وترتيب نتائج البطولات.

## Admin

```bash
cd admin
npm install --no-audit --no-fund
npm run build
```

## Flutter

تشمل اختبارات التطبيق `auth_validation_test.dart` و`app_settings_test.dart` واختبار تركيب واجهة التنقل في `widget_test.dart`، إضافة إلى اختبارات كتالوج المراحل.


اختبارات التطبيق تشمل كتالوج المحتوى (1,000 مرحلة)، عقد المحركات، واختبارات التحقق من حقول المصادقة وواجهة التنقل الأساسية. أضف اختبارات Widget/Integration لكل مسار Auth/Recovery وإعدادات وإتمام مرحلة قبل اعتماد الإصدار.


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

يلزم تشغيل هذه الخطوات على بيئة بها Flutter 3.50.4 وAndroid toolchain الصحيح. فحص JavaScript/Backend لا يثبت سلامة Dart أو نجاح APK/AAB/Web.

## قاعدة البيانات والتكامل

طبّق migrations `0001`–`0025` على Staging بالترتيب. اختبر:
- RLS لولي أمر ومالك ومدير وحساب قراءة فقط، والتأكد أن Service Role لا يصل إلى العميل.
- اختبار Redirect URLs لتأكيد البريد واستعادة كلمة المرور على Android وWeb، بما في ذلك انتهاء الرابط وإعادة إرساله.
- اختبار Google OAuth على Android وWeb بعد إعداد Web/Android Client IDs ومزود Google في Supabase.
- اختبار إعدادات المظهر وحجم النص والتباين والصوت والاهتزاز بعد إعادة تشغيل التطبيق.
- إنشاء ملف لاعب وربطه بولي الأمر، وتعطيل/تفعيل الميزات الاجتماعية للأطفال حسب إعداد ولي الأمر.
- بدء محاولة ورفض الإجابة الخاطئة واحتساب المكافأة مرة واحدة.
- مزامنة Offline/Online، وفصل الشبكة بعد قبول claim وقبل تنزيل التقدم، ثم إعادة المحاولة بنفس claim id.
- عدم استيراد عملات أو XP محلية إلى المحفظة السحابية.
- تسجيل البطولة، امتلاء الحد الأقصى، منع الانضمام بعد الإغلاق، فتح الجولات وغلقها، منع التداخل، ومنع لاعب غير مشارك من بدء الجولة.
- تحقق رصيد المحفظة وسجل المعاملات والتلميحات والمكافآت وعدم التكرار.

## بوابة قبول النشر العام

لا تعتمد الإصدار قبل نجاح كل ما يلي:
- Backend checks/tests وAdmin Vite build.
- Flutter analyze/tests وAndroid APK/AAB signed وFlutter Web release.
- تطبيق migrations على Staging واختبار RLS/transactions فعلياً.
- اختبارات أجهزة Android فعلية ومتصفحات Web، وأحجام شاشة واتجاه RTL.
- اختبار Offline ثم Online، وانقطاع الشبكة، واستعادة التقدم، والتعارض، وإعادة المحاولة.
- اختبار حذف الحساب والبيانات، والخصوصية، وسياسة الأطفال، والشروط والدعم.
- Keystore دائم وPlay Internal testing قبل أي نشر عام.
- تبقى Ads/Payments/Subscriptions مغلقة حتى تكوين حسابات المزود واختبارات Sandbox وSSV والتحقق الخادمي والامتثال.
