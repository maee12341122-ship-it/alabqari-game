# العبقري ALABQARI — تحويل الاتصال من Node.js إلى Supabase

## ما الذي تغيّر في هذه الحزمة؟

تم استكمال نقل عمليات الإدارة الحساسة المجراة من Flutter إلى Supabase، وأصبحت هذه الوثيقة وصفاً للمعمارية الحالية. كانت الحزمة السابقة طبقة التحويل الأولى التي تنقل نقاط اتصال تطبيق Flutter المستخدمة إلى PostgreSQL RPC مباشرة عبر جلسة Supabase الحالية:

- بدء محاولات المراحل، والتحقق من الإجابة وتسجيل النتيجة والمكافأة داخل قاعدة البيانات.
- تسجيل المحاولات الخاطئة مع رقم طلب يمنع تكرار الحدث عند إعادة المزامنة.
- قراءة تقدم اللاعب ومحفظته، واستيراد تقدم الضيف مع عدم استيراد العملات أو XP غير الموثقة.
- المتجر وشراء وتجهيز الشخصيات، والتلميحات والمهام ومكافآت إكمال أزواج العوالم.
- تحديات الأصدقاء والبطولات وصندوق الإشعارات.
- تسجيل FCM Registration Token الحقيقي للجهاز عبر `FirebaseMessaging.getToken()` وتحديثه تلقائياً عند تغيّره.

أصبحت `API_BASE_URL` غير مطلوبة في Flutter وأزيل تعريفها واستعمالاتها من إعدادات التطبيق والبناء. يعتمد التطبيق على `SUPABASE_URL` و`SUPABASE_PUBLISHABLE_KEY`.

## ملفات الحزمة

- `app/lib/core/api_client.dart`: استبدال REST الخاص بخادم Node باستدعاءات Supabase RPC.
- `app/lib/core/engagement_api.dart`: استبدال REST الخاص بمركز التحديات والمهام والمتجر.
- `app/lib/core/app_config.dart`: جعل توفر خدمات السحابة تابعاً لإعداد Supabase وليس `API_BASE_URL`.
- `supabase/migrations/0041_authenticated_game_rpcs.sql`: واجهات RPC للمستخدم المصادق عليه؛ تتحقق من `auth.uid()` وملكية ملف اللاعب، وتبقي الجداول الحساسة مغلقة أمام الكتابة المباشرة.
- `supabase/migrations/0042_engagement_snapshot_rpc.sql`: قراءة بيانات مركز التفاعل في RPC واحدة.
- `supabase/migrations/0043_admin_audit_level_content_ids.sql`: تصحيح معرفات السجلات التي يسجلها تدقيق المشرف، مع الحفاظ على `0041` و`0042` الحاليين.
- `app/lib/features/admin_mobile_console.dart`: ينفذ تعطيل اللاعب وتعديل محفظته وإنشاء حملات الإشعارات وقراءة تفاصيل التسليم عبر Supabase RPC مباشرة.
- `supabase/migrations/0047_authenticated_admin_rpcs.sql`: أغلفة إدارية تستخرج المشرف من `auth.uid()` وتمنع تمرير هوية actor من العميل.
- `supabase/migrations/0048_fcm_registration_tokens.sql`: تسجيل رموز FCM الحقيقية وإعادة تعريف عامل التسليم بحيث لا يحاول إرسال FID كأنه registration token.
- `supabase/functions/alabqari-push-dispatch/`: وظيفة Edge تعالج حملات الإشعارات المستحقة وإطلاق المحتوى المجدول ثم إرسال FCM.
- `supabase/functions/alabqari-account-deletion/`: وظيفة Edge مستقلة لحذف الحساب ذاتياً بعد OTP والتحقق من حداثة المصادقة، مع `deno.json` لتثبيت محلّل حزمة Supabase JS.
- `supabase/cron/ALABQARI_SCHEDULER_SETUP.sql`: إعداد Cron كل دقيقة بأسرار محفوظة في Vault.

## قاعدة الأمان

لا تضع `SUPABASE_SERVICE_ROLE_KEY` أو مفتاح حساب Firebase الخاص داخل Flutter أو Codemagic variables المضمنة في التطبيق. مكان هذه الأسرار هو Supabase Function Secrets فقط. لا تفتح صلاحيات INSERT/UPDATE/DELETE المباشرة على جداول المحفظة والتقدم والمشتريات والإنجازات.

## خطوات التركيب

1. خذ نسخة احتياطية من قاعدة البيانات الحالية قبل تطبيق أي migration.
2. افحص سجل migrations الفعلي قبل التطبيق. يجب أن تتطابق الإصدارات `0041` و`0042` مع `authenticated_game_rpcs` و`engagement_snapshot_rpc`، وأن يكون `0043` غير مطبق. السلسلة النهائية الآن حتى `0048`. إذا كان رقم `0041` أو `0042` مسجلاً باسم/محتوى آخر، فتوقف ولا تنفذ `db push` قبل تسوية سجل الإصدارات؛ لا تعِد تطبيق migration مختلفة تحت رقم سبق تسجيله. ترحيل التدقيق الذي كان يحمل الرقم المكرر `0041` أصبح الآن `0043_admin_audit_level_content_ids.sql` وهو `create or replace function` لا يغيّر بيانات اللاعبين.
3. انسخ مجلدات `supabase/migrations` و`supabase/functions` و`supabase/cron` من الحزمة إلى المشروع مع الحفاظ على المسارات.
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

7. فعّل `pg_cron` و`pg_net` وVault من Extensions، ثم نفذ إعداد `supabase/cron/ALABQARI_SCHEDULER_SETUP.sql` بعد استبدال placeholders في SQL Editor. هذا الجدول يستدعي العامل كل دقيقة لمعالجة الحملات والإطلاقات وإعادات Push:

   ```text
   https://YOUR_PROJECT_REF.supabase.co/functions/v1/alabqari-push-dispatch
   ```

   وأضف HTTP Header باسم `x-alabqari-push-secret` وقيمته نفس `ALABQARI_PUSH_DISPATCH_SECRET`. لا تضع هذا السر داخل التطبيق.

8. انشر وظيفة حذف الحساب `supabase functions deploy alabqari-account-deletion` مع تحقق JWT الافتراضي مفعلاً.
9. تحقق من ظهور المهمة `alabqari-supabase-dispatch-every-minute` في `cron.job` ومن نجاح سجل Edge Function.
10. في Codemagic احتفظ بمتغيري `SUPABASE_URL` و`SUPABASE_PUBLISHABLE_KEY` داخل مجموعة `ALABQARI_SUPABASE`؛ لا تضف `API_BASE_URL` أو `SERVICE_ROLE` أو Firebase Service Account إلى Flutter/Codemagic.


## حدود معروفة قبل اعتبار التحويل كاملاً

- مكافآت إعلانات AdMob متوقفة في التطبيق عبر `EngagementApi` إلى أن يتوفر تحقق موثوق من AdMob Server-Side Verification. لا تمنح العملات بناءً على callback من الجهاز؛ وقد أبقيت وظيفة Edge محصورة في الإشعارات حسب موافقتك.
- وظيفة `alabqari-push-dispatch` تعالج حملات الإشعار وإطلاق المحتوى المجدول وطابور FCM؛ وظيفة `alabqari-account-deletion` تعالج حذف الحساب بعد تحقق Auth. FCM HTTP v1 يستهدف FCM Registration Token؛ Migration `0048` تحول الأجهزة النشطة الجديدة إلى رموز فعلية، وتضع سجلات FID-only القديمة في `skipped` حتى يعيد التطبيق التسجيل. الجدولة تتم عبر Supabase Cron/Vault، ولا يلزم Database Webhook منفصل.
- مجلد `backend/` القديم لم يُحذف من المستودع في هذه المرحلة حتى يبقى مرجعاً للمقارنة والاسترجاع. لا يحتاج تشغيل اللعبة أو لوحة المشرف داخل Flutter إلى استضافة Node.js. مجلد `backend/` باقٍ في المستودع كمرجع قديم/مصدر فاحص محتوى فقط، ولا يدخل في نشر التطبيق.
- لا تزال بعض أدوات CI وفاحص المحتوى تستخدم Node.js ومحرك التقييم المحلي المحفوظ في `backend/src/evaluate.js` كأداة اختبار، لكن Codemagic لا يثبت حزم خادم Backend ولا يشغّل API. مسار حذف الحساب العام نُقل إلى `alabqari-account-deletion` مع التحقق من الجلسة والبريد وحداثة المصادقة وحماية آخر مالك نشط.
- وظائف تقييم الإجابات في SQL تنفّذ التحقق على الخادم اعتماداً على محتوى المرحلة الموجود في قاعدة البيانات. يجب إجراء اختبارات قبول لكل محرك ألغاز على نسخة staging قبل فتح المكافآت لكل المستخدمين، خصوصاً الترتيب والمطابقة والمتاهة والاستدلال والمكاني.
- لا تتضمن هذه الحزمة ترحيل بيانات أو حذفاً لبيانات اللاعبين أو معرفات المراحل. تبقى حقول `parent_user_id` و`player_kind` و`parental_settings` في قاعدة البيانات للتوافق مع ملكية الملفات وRLS وسلامة الحسابات القديمة؛ واجهة Flutter لا تعرض حساب ولي أمر منفصلاً أو ملفات عائلية متعددة. لا تحذف ضوابط التواصل والمحتوى المناسبة للعمر. لا تغيّر ملف كتالوج المراحل أو معرفاتها.

## التحقق الذي أُجري هنا

- فحصت أن كل أسماء RPC التي يستدعيها `ApiClient` و`EngagementApi` معرفة في migrations المرفقة.
- فحصت عدم بقاء استدعاءات `/api/v1` أو `package:http` في ملفات Flutter المعدّلة.
- اجتاز ملف TypeScript فحص التحليل النحوي بواسطة Node.js 22 باستخدام `--experimental-strip-types`.
- عدّلت شاشة المرحلة كي لا تعلّم النتيجة بأنها موثقة سحابياً إلا إذا أعادت قاعدة البيانات `evaluation.accepted=true`.
- لم أتمكن من تشغيل `flutter analyze` أو اختبارات Flutter أو تطبيق SQL على PostgreSQL هنا؛ أدوات Flutter/Dart و`psql` غير مثبتة في بيئة الفحص. لذلك لا تُعد هذه الحزمة إصداراً مختبراً للنشر قبل تنفيذ خطوات staging أعلاه.
