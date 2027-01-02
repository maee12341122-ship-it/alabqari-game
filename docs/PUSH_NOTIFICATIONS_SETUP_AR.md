# إعداد إشعارات Push عبر Firebase وSupabase — ALABQARI

> **الحالة الحالية (1 يناير 2027): Push الخارجي غير مفعّل.** الترحيل `0049_in_app_only_notifications.sql` أوقف مشغّل إنشاء مهام FCM، وحوّل التسليمات المعلقة إلى `skipped`، واعتمد صندوق الإشعارات داخل اللعبة عبر Supabase Realtime. ملف `app/lib/core/push_notification_service.dart` لا يسجل أجهزة ولا يجلب FCM tokens، كما أن `app/pubspec.yaml` لا يحتوي `firebase_messaging`. ولم تُنشر Edge Functions في مشروع Supabase المرتبط.
>
> الأقسام التالية محفوظة كمرجع **لإعادة تفعيل Push مستقبلاً فقط**. لا تضف أسرار Firebase ولا تنشر الوظيفة ولا تعِد تشغيل Cron حالياً؛ يلزم أولاً اعتماد منتج Push، وإضافة تكامل Flutter، ومراجعة ترحيل يعيد الوظائف واختبارات تسليم على Staging.


## المتطلبات

صندوق الإشعارات وجدولة الحملات وطابور تسليم الأجهزة كلها في Supabase. لا يحتاج التطبيق إلى خادم Node.js. تستخدم وظيفة `supabase/functions/alabqari-push-dispatch` مفتاح Service Role وحساب Firebase داخل بيئة Supabase Edge Function فقط؛ ولا يرسل Flutter أي مفتاح إداري.

## Firebase Console

1. أنشئ أو اختر مشروع Firebase خاصاً بـ ALABQARI.
2. أضف تطبيق Android بمعرّف الحزمة الموجود في `app/android/app/build.gradle.kts` وأضف تطبيق Web.
3. فعّل Firebase Cloud Messaging وأنشئ Web Push certificate (VAPID key).
4. فعّل Firebase Cloud Messaging وتأكد أن تطبيق Android/Web يستطيع إصدار FCM Registration Token. يعتمد Flutter على `FirebaseMessaging.getToken()` و`onTokenRefresh`؛ يستخدم Firebase Installation ID داخلياً لكنه لا يرسل FID كوجهة FCM.
5. أنشئ Service Account لخدمة إرسال FCM، بأقل صلاحيات ممكنة. لا ترفع ملفه إلى GitHub.

## متغيرات العميل في Codemagic

ضع القيم العامة فقط في مجموعة `ALABQARI_SUPABASE`:

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY`
- `FIREBASE_API_KEY`
- `FIREBASE_MESSAGING_SENDER_ID`
- `FIREBASE_PROJECT_ID`
- `FIREBASE_ANDROID_APP_ID`
- `FIREBASE_WEB_APP_ID`
- `FIREBASE_WEB_VAPID_KEY` (مطلوب للويب)
- `FIREBASE_AUTH_DOMAIN`, `FIREBASE_STORAGE_BUCKET`, `FIREBASE_MEASUREMENT_ID` (اختيارية)

هذه قيم عميل Firebase العامة وليست حساباً إدارياً. لا تضف `API_BASE_URL` أو `SUPABASE_SERVICE_ROLE_KEY` أو JSON لحساب Firebase إلى Codemagic. Node.js في Workflow مجرد أداة لتشغيل سكربتات التحقق وتجهيز Service Worker، وليس خادماً للتطبيق.

## تطبيق ترحيلات Supabase

1. خذ نسخة احتياطية، وافحص `supabase migration list --linked`.
2. طبّق الترحيلات الناقصة بالتسلسل بعد التأكد من مطابقة الإصدارات التاريخية `0041` و`0042` و`0043`.
3. يجب أن تكون `0039_fcm_device_registration_and_push_delivery.sql` و`0040_firebase_installation_ids.sql` و`0046_admin_media_release_and_rich_notifications.sql` و`0047_authenticated_admin_rpcs.sql` و`0048_fcm_registration_tokens.sql` مطبقة.
4. اختبر تسجيل جهاز Android/Web وتأكد من أن المستخدم لا يستطيع تسجيل جهاز على ملف لا يملكه.

## إعداد Supabase Edge Function

من Supabase Dashboard → Edge Functions → Secrets أضف الأسرار التالية:

- `ALABQARI_PUSH_DISPATCH_SECRET`: سلسلة عشوائية طويلة لا تقل عن 32 حرفاً.
- `FIREBASE_PROJECT_ID`: معرف مشروع Firebase.
- `FIREBASE_SERVICE_ACCOUNT_JSON`: JSON كامل لحساب الخدمة.

يوفّر Supabase `SUPABASE_URL` و`SUPABASE_SERVICE_ROLE_KEY` تلقائياً لوظيفة Edge. لا تضفهما يدوياً إلى Flutter ولا تضعهما في ملفات Git.

انشر الوظيفة باستخدام Supabase CLI:

```bash
supabase functions deploy alabqari-push-dispatch --no-verify-jwt
```

تم تعطيل تحقق JWT عند بوابة الوظيفة لأنها تتحقق من رأس `x-alabqari-push-secret` بنفسها. لا تشارك هذا السر ولا تضفه إلى تطبيق Flutter.

## تفعيل Cron

1. من Supabase Dashboard → Database → Extensions فعّل `pg_cron` و`pg_net` وVault.
2. افتح `supabase/cron/ALABQARI_SCHEDULER_SETUP.sql` واستبدل `YOUR_PROJECT_REF` والسر المؤقت بالقيم الفعلية.
3. شغّل الملف مرة واحدة في SQL Editor. يخزّن عنوان الوظيفة والسر في Supabase Vault، ثم ينشئ مهمة Cron تعمل كل دقيقة.
4. تأكد من ظهور مهمة `alabqari-supabase-dispatch-every-minute` في `cron.job`. لا تحفظ أسرار حقيقية في مستودع GitHub؛ أدخلها في SQL Editor مباشرة بعد استبدال placeholders ولا تحفظ النسخة المعدلة في Git.

تستدعي الوظيفة كل دقيقة ثلاث عمليات داخل قاعدة البيانات: توسيع حملات الإشعارات المستحقة إلى صندوق اللاعبين، تنفيذ إطلاقات العوالم/الأنماط/المراحل المجدولة، ثم حجز رسائل FCM وإرسالها. لذلك لا يحتاج جدولة الحملات أو إطلاق المحتوى إلى عامل Node مستقل.

## سلوك التشغيل والاختبار

- بعد موافقة اللاعب، يجلب Flutter FCM Registration Token عبر `FirebaseMessaging.getToken()` ويربطه باللاعب عبر RPC مصادق عليه يستخرج ملكية الحساب من `auth.uid()`. ويحدث الربط تلقائياً عند `onTokenRefresh`.
- عند إنشاء إشعار مجدول، يحفظه Supabase في `admin_notification_jobs`. ينقله العامل إلى صندوق اللاعبين عند حلول موعده.
- ينشئ Trigger سجل تسليم لكل جهاز نشط، ثم تسلّم وظيفة Edge الإشعار إلى FCM.
- يعاد الإرسال الفاشل بمهلة تصاعدية حتى 12 محاولة، ثم يوضع في حالة `failed` أو `skipped`.
- تعرض لوحة المشرف حالة الحملة وأعداد `pending` و`sending` و`sent` و`failed` و`skipped` عبر RPC إدارية محمية.
- اختبر الإشعار والتطبيق مفتوحاً وفي الخلفية وبعد إغلاقه، واختبر Web على HTTPS مع VAPID.
- اختبر إرسال حملة إلى لاعب واحد ثم مجموعة ثم جميع اللاعبين، مع تكرار استدعاء الوظيفة والتأكد من عدم تكرار صندوق الإشعار أو التسليم.
- اختبر انقطاع FCM ثم عودة الاتصال، وتأكد من أن إعادة المحاولة لا تكرر الإشعار الناجح.

لا يعتبر Push مفعلاً إنتاجياً قبل إكمال إعداد الأسرار وCron واجتياز الاختبارات على أجهزة فعلية. إذا لم تضبط Firebase، يستمر صندوق الإشعارات داخل اللعبة بشكل طبيعي، لكن إشعارات النظام لن تصل.
