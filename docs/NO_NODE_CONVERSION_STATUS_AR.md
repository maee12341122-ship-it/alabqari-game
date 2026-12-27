# العبقري ALABQARI — تحويل الاتصال من Node.js إلى Supabase

## ما الذي تغيّر في هذه الحزمة؟

هذه الحزمة هي طبقة التحويل الأولى التي تنقل نقاط اتصال تطبيق Flutter المستخدمة إلى PostgreSQL RPC مباشرة عبر جلسة Supabase الحالية:

- بدء محاولات المراحل، والتحقق من الإجابة وتسجيل النتيجة والمكافأة داخل قاعدة البيانات.
- تسجيل المحاولات الخاطئة مع رقم طلب يمنع تكرار الحدث عند إعادة المزامنة.
- قراءة تقدم اللاعب ومحفظته، واستيراد تقدم الضيف مع عدم استيراد العملات أو XP غير الموثقة.
- المتجر وشراء وتجهيز الشخصيات، والتلميحات والمهام ومكافآت إكمال أزواج العوالم.
- تحديات الأصدقاء والبطولات وصندوق الإشعارات.
- تسجيل Firebase Installation ID للجهاز.

أصبحت `API_BASE_URL` غير مطلوبة في Flutter. بقي تعريفها في `app_config.dart` كمتغير قديم مهمل فقط حتى لا تكسر إعدادات البناء القديمة. يعتمد التطبيق على `SUPABASE_URL` و`SUPABASE_PUBLISHABLE_KEY`.

## ملفات الحزمة

- `app/lib/core/api_client.dart`: استبدال REST الخاص بخادم Node باستدعاءات Supabase RPC.
- `app/lib/core/engagement_api.dart`: استبدال REST الخاص بمركز التحديات والمهام والمتجر.
- `app/lib/core/app_config.dart`: جعل توفر خدمات السحابة تابعاً لإعداد Supabase وليس `API_BASE_URL`.
- `supabase/migrations/0041_authenticated_game_rpcs.sql`: واجهات RPC للمستخدم المصادق عليه؛ تتحقق من `auth.uid()` وملكية ملف اللاعب، وتبقي الجداول الحساسة مغلقة أمام الكتابة المباشرة.
- `supabase/migrations/0042_engagement_snapshot_rpc.sql`: قراءة بيانات مركز التفاعل في RPC واحدة.
- `supabase/migrations/0043_admin_audit_level_content_ids.sql`: تصحيح معرفات السجلات التي يسجلها تدقيق المشرف، مع الحفاظ على `0041` و`0042` الحاليين.
- `supabase/functions/alabqari-push-dispatch/`: وظيفة Edge لإرسال FCM فقط.

## قاعدة الأمان

لا تضع `SUPABASE_SERVICE_ROLE_KEY` أو مفتاح حساب Firebase الخاص داخل Flutter أو Codemagic variables المضمنة في التطبيق. مكان هذه الأسرار هو Supabase Function Secrets فقط. لا تفتح صلاحيات INSERT/UPDATE/DELETE المباشرة على جداول المحفظة والتقدم والمشتريات والإنجازات.

## خطوات التركيب

1. خذ نسخة احتياطية من قاعدة البيانات الحالية قبل تطبيق أي migration.
2. افحص سجل migrations الفعلي قبل التطبيق. يجب أن تتطابق الإصدارات `0041` و`0042` مع `authenticated_game_rpcs` و`engagement_snapshot_rpc`، وأن يكون `0043` غير مطبق. إذا كان رقم `0041` أو `0042` مسجلاً باسم/محتوى آخر، فتوقف ولا تنفذ `db push` قبل تسوية سجل الإصدارات؛ لا تعِد تطبيق migration مختلفة تحت رقم سبق تسجيله. ترحيل التدقيق الذي كان يحمل الرقم المكرر `0041` أصبح الآن `0043_admin_audit_level_content_ids.sql` وهو `create or replace function` لا يغيّر بيانات اللاعبين.
3. انسخ مجلدي `supabase/migrations` و`supabase/functions` من الحزمة إلى المشروع مع الحفاظ على المسارات.
4. طبّق migrations بالترتيب من مجلد المشروع:

   ```bash
   supabase db push
   ```

5. أضف الأسرار المخصصة فقط من لوحة Supabase (Project Settings → Edge Functions → Secrets) أو بالأمر التالي، مع استبدال القيم. متغيرا `SUPABASE_URL` و`SUPABASE_SERVICE_ROLE_KEY` يحقنهما Supabase تلقائياً في بيئة الوظيفة؛ لا تحاول إنشاءهما كأسرار لأن البادئة `SUPABASE_` محجوزة من المنصة.

   ```bash
   supabase secrets set \
     ALABQARI_PUSH_DISPATCH_SECRET="A_LONG_RANDOM_SECRET" \
     FIREBASE_SERVICE_ACCOUNT_JSON='{"project_id":"YOUR_FIREBASE_PROJECT","client_email":"...","private_key":"-----BEGIN PRIVATE KEY-----\\n...\\n-----END PRIVATE KEY-----\\n"}' \
     FIREBASE_PROJECT_ID="YOUR_FIREBASE_PROJECT"
   ```

6. انشر وظيفة الإشعارات مع تعطيل تحقق JWT عند بوابة الوظائف، لأنها تتحقق من رأس سري مخصص:

   ```bash
   supabase functions deploy alabqari-push-dispatch --no-verify-jwt
   ```

7. من Supabase Dashboard → Database → Webhooks أنشئ Webhook بعد INSERT على الجدول `public.player_push_deliveries`، واجعل عنوانه:

   ```text
   https://YOUR_PROJECT_REF.supabase.co/functions/v1/alabqari-push-dispatch
   ```

   وأضف HTTP Header باسم `x-alabqari-push-secret` وقيمته نفس `ALABQARI_PUSH_DISPATCH_SECRET`. لا تضع هذا السر داخل التطبيق.

8. أضف استدعاءً مجدولاً للوظيفة كل دقيقة من Supabase Cron/جدولة Edge Functions، حتى يعاد إرسال الإشعارات التي فشلت مؤقتاً بعد وقت الانتظار `next_attempt_at`. الـWebhook وحده يشغّل المحاولة الأولى عند إنشاء سجلات التسليم؛ ولا يكفي وحده لإعادة المحاولات المؤجلة.

9. في Codemagic احتفظ بمتغيرات `SUPABASE_URL` و`SUPABASE_PUBLISHABLE_KEY` داخل مجموعة `ALABQARI_SUPABASE`. لم يعد `API_BASE_URL` مطلوباً للتطبيق. لا تضف `SERVICE_ROLE` إلى مجموعة متغيرات Flutter.

## حدود معروفة قبل اعتبار التحويل كاملاً

- مكافآت إعلانات AdMob متوقفة في التطبيق عبر `EngagementApi` إلى أن يتوفر تحقق موثوق من AdMob Server-Side Verification. لا تمنح العملات بناءً على callback من الجهاز؛ وقد أبقيت وظيفة Edge محصورة في الإشعارات حسب موافقتك.
- وظيفة Edge الحالية مخصصة لإرسال FCM فقط، وتستهدف FID للأجهزة الحديثة أو رمز التسجيل القديم للأجهزة القديمة. واجهة FCM HTTP v1 تدعم استهداف FID. إعداد Webhook والجدولة في لوحة Supabase مطلوبان حتى يبدأ الإرسال وتتم إعادة المحاولات.
- مجلد `backend/` القديم لم يُحذف من المستودع في هذه المرحلة حتى يبقى مرجعاً للمقارنة والاسترجاع. بعد تركيب الترحيلات واختبار جميع تدفقات التطبيق، يمكن إزالته في تغيير منفصل. لا يحتاج تطبيق Flutter المعدّل إلى استضافة Node للواجهات المنقولة هنا.
- لم أنقل منطق معالجة AdMob SSV أو وظائف إدارية خلفية غير مستخدمة في شاشات Flutter الحالية إلى Edge Function؛ لم يتم توسيع نطاق Edge Functions خارج الإشعارات. مسار حذف الحساب في خادم Node القديم غير مستخدم من واجهات Flutter الحالية، لذلك لم أستبدله بحذف مباشر من `auth.users` داخل SQL؛ يحتاج هذا المسار إلى وظيفة موثوقة مستقلة عند إضافة واجهة حذف حساب.
- وظائف تقييم الإجابات في SQL تنفّذ التحقق على الخادم اعتماداً على محتوى المرحلة الموجود في قاعدة البيانات. يجب إجراء اختبارات قبول لكل محرك ألغاز على نسخة staging قبل فتح المكافآت لكل المستخدمين، خصوصاً الترتيب والمطابقة والمتاهة والاستدلال والمكاني.
- لا تتضمن هذه الحزمة ترحيل بيانات أو حذفاً لبيانات اللاعبين أو معرفات المراحل. لا تغيّر ملف كتالوج المراحل أو معرفاتها.

## التحقق الذي أُجري هنا

- فحصت أن كل أسماء RPC التي يستدعيها `ApiClient` و`EngagementApi` معرفة في migrations المرفقة.
- فحصت عدم بقاء استدعاءات `/api/v1` أو `package:http` في ملفات Flutter المعدّلة.
- اجتاز ملف TypeScript فحص التحليل النحوي بواسطة Node.js 22 باستخدام `--experimental-strip-types`.
- عدّلت شاشة المرحلة كي لا تعلّم النتيجة بأنها موثقة سحابياً إلا إذا أعادت قاعدة البيانات `evaluation.accepted=true`.
- لم أتمكن من تشغيل `flutter analyze` أو اختبارات Flutter أو تطبيق SQL على PostgreSQL هنا؛ أدوات Flutter/Dart و`psql` غير مثبتة في بيئة الفحص. لذلك لا تُعد هذه الحزمة إصداراً مختبراً للنشر قبل تنفيذ خطوات staging أعلاه.
