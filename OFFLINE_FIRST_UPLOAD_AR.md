# تحديث ALABQARI — Offline First + Friends (تصحيح تسلسل Supabase)

## الملفات
هذه الحزمة تحتوي الملفات المعدلة والجديدة فقط، بمساراتها الأصلية داخل المستودع.

## رفع الملفات
1. فك ضغط الحزمة.
2. ارفع الملفات إلى جذر مستودع `alabqari-game` مع الحفاظ على المسارات.
3. استبدل `scripts/validate_release.mjs` بالنسخة الموجودة في الحزمة.
4. أضف `supabase/migrations/0052_offline_first_sync_and_friendships.sql`.
5. **احذف من GitHub الملف القديم المكرر** `supabase/migrations/0047_offline_first_sync_and_friendships.sql` فقط. لا تحذف `0047_authenticated_admin_rpcs.sql`.

## تطبيق Supabase
- تأكد أن الترحيلات `0047_authenticated_admin_rpcs.sql` حتى `0051_daily_challenge_claim.sql` مطبقة.
- شغّل `0052_offline_first_sync_and_friendships.sql` مرة واحدة بعد `0051`.
- لا تعِد تشغيل ترحيل `0047` ولا تغيّر اسمه؛ فهو ترحيل المشرف الأصلي.
- خذ نسخة احتياطية، وجرّب على Staging أولاً.

## لماذا هذا التصحيح؟
كان في المستودع ملفان يحملان بادئة `0047_`، بينما Supabase يستخدم رقم الترحيل كمُعرّف فريد. أبقينا `0047_authenticated_admin_rpcs.sql` كما هو، ونقلنا ترحيل الأوفلاين والأصدقاء إلى الرقم التالي المتاح بعد `0051`، أي `0052`.

## التقنية المعتمدة
- التطبيق: Flutter فقط.
- Backend وقت التشغيل: Supabase Auth + PostgreSQL + RLS + RPC + Realtime + Storage + Edge Functions عند الحاجة.
- لا يحتاج تطبيق Flutter إلى Node.js API أو Express أو `API_BASE_URL`.
- Node.js في Codemagic يُستخدم لأدوات التحقق/الاختبار فقط، وليس خادماً تشغيلياً للعبة.

## التحقق
- فحص صياغة `scripts/validate_release.mjs` بواسطة `node --check`.
- فحص تسلسل الترحيلات يجب أن يعرض 52 إصداراً فريداً من `0001` إلى `0052`.
- لم يتم تشغيل `flutter analyze` أو `flutter test` أو بناء APK في هذه البيئة؛ يجب تنفيذها في Codemagic بعد الرفع.
