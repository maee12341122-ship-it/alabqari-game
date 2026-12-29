# بوابات الجودة والإصدار — AL ABQARI

## الفحوص المحلية المتاحة

شغّل من جذر المستودع:

```bash
node scripts/validate_release.mjs
node scripts/validate_release_extended.mjs
node --experimental-strip-types --check supabase/functions/alabqari-push-dispatch/index.ts
node --experimental-strip-types --check supabase/functions/alabqari-account-deletion/index.ts
node --check scripts/validate_release.mjs
node --check scripts/validate_release_extended.mjs
```

يتحقق مدقق المحتوى من 10 عوالم و1,000 مرحلة ونتائج محركات المحتوى محلياً، وسلسلة migrations حتى `0048`، ومفاتيح ومراجع RPC وإعدادات الإصدار. يستخدم Node.js 22 كأداة CI لفحوص JavaScript وتهيئة Web Service Worker فقط؛ لا يشغّل Codemagic خادم API ولا يثبت حزم `backend/` ولا ينشره.

## Flutter / Android / Web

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

تُنفذ هذه الأوامر في بيئة بها Flutter 3.50.4 وأدوات Android المتوافقة. نجاح مدقق المحتوى أو JavaScript لا يثبت نجاح Dart أو APK/AAB/Web. سجّل نتائج كل بوابة منفصلة ولا تعتبر بناءً غير منفذ ناجحاً.

## اختبارات التطبيق المضافة لهذه الدفعة

- `replacement_puzzle_panels_test.dart`: التأكد من أن حل صورة 4/4 لا يرسل النتيجة إلا بعد الضغط على «تأكيد الصورة والمتابعة».
- `world_unlock_policy_test.dart`: التأكد من فتح العالم الأول فقط، وفتح العالم التالي بعد اكتمال كل مراحل السابق، وعدم تخطي الترتيب بسبب تقدم تاريخي في عالم بعيد.
- اختبار يدوي مطلوب: تجربة تلميح واحد في جميع محركات اللعب بما فيها تركيب الصور، والتأكد من أن التلميح الثاني غير قابل للاستخدام حتى تفعيل إعلان مكافأة موثوق.

## Supabase Staging

قبل الإنتاج، خذ نسخة احتياطية وتحقق من سجل migrations الفعلي. يجب أن تكون `0041` و`0042` و`0043` متوافقة مع أسماء ومحتوى الملفات التاريخية في المستودع، ثم طبّق المفقود بالتسلسل حتى `0048` دون إعادة تطبيق ترحيل سبق تسجيله بمحتوى مختلف. اختبر:

- RLS وملكية ملف اللاعب: الحساب لا يقرأ أو يغير ملف لاعب آخر.
- RPCs اللعب والمحفظة والتلميحات والمكافآت، ومنع تكرار الطلبات ذات `request_id`.
- لوحة المشرف: تعطيل/تفعيل اللاعب، تعديل الرصيد، إنشاء حملة إشعار، وقراءة ملخص التسليم؛ يجب أن تُرفض العمليات من حساب ليس عضواً فعالاً في `admin_members`.
- عدم تسريب `SUPABASE_SERVICE_ROLE_KEY` أو أي سر خادمي إلى Flutter أو المتصفح.
- Android/Web: التحقق من صندوق الإشعارات داخل التطبيق عبر Supabase Realtime؛ لا تعتبر FCM/Push خارج التطبيق مفعلاً في هذا الإصدار.
- الحملات المجدولة وإطلاقات المحتوى المجدولة، وتكرار استدعاء العامل دون تكرار صندوق الإشعار.
- حذف الحساب بعد OTP وحداثة المصادقة، مع حماية آخر مالك نشط وسجل تدقيق.
- مزامنة Offline/Online واستعادة تقدم الحساب نفسه دون تغيير UUIDs أو الأرصدة غير الموثقة.

## متطلبات التشغيل

- التطبيق ولوحة المشرف داخل Flutter يعتمدان Flutter + Supabase فقط؛ لا توجد حاجة إلى نشر خادم Node.js أو Admin Vite منفصل.
- جدولة الإشعارات وإطلاقات المحتوى وإرسال FCM تعتمد Supabase Edge Function مع Vault و`pg_cron` و`pg_net` بعد إعداد أسرار Firebase.
- `API_BASE_URL` غير مطلوب. تبقى بيانات Firebase الإدارية ومفتاح Service Role داخل Supabase Edge Function Secrets فقط.
- لا تفتح Ads/Payments/Subscriptions تجارياً قبل إكمال تحقق المكافآت من جهة موثوقة واختبارات Sandbox والامتثال.

## بوابة قبول النشر العام

لا تعتمد الإصدار قبل نجاح Flutter analyze/tests وبناء Android/Web، وتطبيق migrations واختبار RLS/RPC فعلياً على Staging، وتجربة الإشعارات وحذف الحساب على أجهزة حقيقية، والتأكد من توقيع Android الدائم وسياسات الخصوصية والدعم ومتطلبات الفئات العمرية.
