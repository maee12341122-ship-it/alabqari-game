# إعداد إشعارات Push عبر Firebase — ALABQARI

## المتطلبات

الإشعارات داخل اللعبة موجودة بالفعل في قاعدة البيانات. هذا التحديث يضيف إرسال إشعارات النظام عبر FCM إلى أجهزة Android والويب. لا يحتوي Flutter على أي مفتاح إداري؛ رمز FCM الخاص بالجهاز يُرسل إلى Backend بعد التحقق من ملكية ملف اللاعب.

## Firebase Console

1. أنشئ أو اختر مشروع Firebase خاصًا بـ ALABQARI.
2. أضف تطبيق Android بمعرّف الحزمة الموجود في `app/android/app/build.gradle.kts`.
3. أضف تطبيق Web.
4. فعّل Firebase Cloud Messaging.
5. أنشئ Web Push certificate (VAPID key) من إعدادات Cloud Messaging.
6. أنشئ Service Account مخصصًا لخدمة Backend، بصلاحية إرسال رسائل FCM فقط قدر الإمكان.
7. لا تضف ملف Service Account أو `google-services.json` الخاص أو أي مفتاح سري إلى GitHub.

## متغيرات Flutter/Codemagic العامة

أدخل القيم العامة التالية في Codemagic بوصفها متغيرات بيئة (ليست مفاتيح Admin):

- `FIREBASE_API_KEY`
- `FIREBASE_MESSAGING_SENDER_ID`
- `FIREBASE_PROJECT_ID`
- `FIREBASE_ANDROID_APP_ID`
- `FIREBASE_WEB_APP_ID`
- `FIREBASE_AUTH_DOMAIN` (اختياري)
- `FIREBASE_STORAGE_BUCKET` (اختياري)
- `FIREBASE_MEASUREMENT_ID` (اختياري)
- `FIREBASE_WEB_VAPID_KEY` (مطلوب للويب)

عند عدم ضبط القيم، يعطّل التطبيق ربط Push مع استمرار صندوق الإشعارات الداخلي. يقوم `scripts/configure_firebase_web.mjs` بإنشاء Service Worker للويب أثناء Workflow فقط عندما تتوفر إعدادات Web العامة؛ الملف النهائي لا يحتوي على سر إداري.

## متغيرات Backend السرية

اضبط في بيئة نشر Backend:

- `FIREBASE_PROJECT_ID`
- `FIREBASE_SERVICE_ACCOUNT_JSON` (محتوى JSON كاملًا في secret manager، أو استخدم `GOOGLE_APPLICATION_CREDENTIALS` لمسار ملف محمي مركّب داخل الحاوية)
- `SUPABASE_URL`
- `SUPABASE_SERVICE_ROLE_KEY`

يجب ألا تُرسل `FIREBASE_SERVICE_ACCOUNT_JSON` إلى Flutter أو Admin أو Codemagic build arguments. لا تضعها في `.env` متعقب في Git.

## تشغيل قاعدة البيانات

Migration `0039_fcm_device_registration_and_push_delivery.sql` تعتمد على `0034` الذي ينشئ `player_notifications`. تحقّق من آخر Migration مطبقة على Supabase، وخذ نسخة احتياطية، ثم طبّق الترحيلات المتبقية على Staging أولًا، بما فيها `0039` بعد `0038`.

## سلوك التشغيل

- بعد موافقة اللاعب على الإشعارات، يسجل التطبيق رمز الجهاز عبر `/api/v1/devices/register`.
- يسجل Trigger مهمة Push لكل سجل جديد في صندوق إشعارات اللاعب.
- يعالج Backend طابور الإرسال كل 30 ثانية عبر RPC محمي بدور Service Role.
- الرموز غير الصالحة تُعطّل ولا يعاد استخدامها.
- الإرسال الفاشل يعاد بمهلة تصاعدية حتى 12 محاولة، ثم يوضع في حالة `failed` أو `skipped` إذا لم يوجد جهاز مسجل.
- عند تسجيل الخروج، يعطّل التطبيق تسجيل الجهاز لهذا اللاعب.

## الاختبار قبل الإنتاج

1. سجّل لاعبًا على جهاز Android واسمح بالإشعارات من زر «تفعيل إشعارات الجهاز» داخل تبويب الإشعارات.
2. اختبر الإشعار والتطبيق مفتوح، وفي الخلفية، وبعد إغلاقه.
3. اختبر Web على HTTPS مع قبول إذن الإشعارات وVAPID.
4. اختبر إلغاء الإذن وحذف رمز جهاز غير صالح.
5. اختبر استهداف لاعب واحد ثم مجموعة ثم جميع اللاعبين.
6. اختبر انقطاع FCM أو Backend ثم عودة الاتصال وتأكد من إعادة المحاولة دون ازدواج صندوق الإشعارات.
7. تحقق من أن مستخدمًا لا يستطيع تسجيل جهاز على ملف لاعب لا يملكه أو قراءة جدول الرموز.

لا يعتبر Push مفعّلًا إنتاجيًا قبل إدخال هذه الإعدادات وتشغيل الاختبارات أعلاه على أجهزة فعلية.
