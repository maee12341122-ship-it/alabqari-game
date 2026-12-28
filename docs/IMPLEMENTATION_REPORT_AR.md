> **تنبيه تحديث:** هذه وثيقة تاريخية من دفعة سابقة. تعليمات Node.js و`API_BASE_URL` الواردة داخلها superseded ولا تمثل معمارية التشغيل الحالية. المرجع الحالي هو `README.md` و`docs/DEPLOYMENT.md` و`docs/NO_NODE_CONVERSION_STATUS_AR.md` بعد Migration `0048`.

# التقرير التفصيلي لدورة استكمال AL ABQARI

**المستودع المرجعي:** `maee12341122-ship-it/alabqari-game`  
**الفرع المرجعي:** `main`  
**آخر commit تمت مراجعته:** `11c163aa6ec2164387e23090f35035b3896e9849`  
**نطاق العمل:** الملفات التي تغيرت أو أضيفت مقارنة بالحالة المرجعية، دون رفع تغييرات إلى GitHub.

## 1. ملخص تنفيذي

تم استكمال عدد من وظائف اللعبة التي كانت ناقصة: خلط محركات اللعب في العوالم، إشعارات مجدولة داخل اللعبة، مكافآت أزواج العوالم، كتالوج موسع للشخصيات والإكسسوارات، شاشة متجر للاعب، وتحسين إدارة المتصدرين وصندوق أخطاء المحاولات. أضيفت خمس migrations متسلسلة (0034–0038).

هذه ليست شهادة جاهزية إنتاجية شاملة. لم تتوفر Flutter SDK أو Vite dependencies أو قاعدة Supabase Staging، لذلك لا يمكن تأكيد بناء التطبيق ولا تنفيذ SQL/RLS في بيئة حقيقية. التخزين المحلي انتقل إلى Sembast (ملف على Android وIndexedDB على Web)، وأضيفت بنية FCM وأجهزة الإشعارات، لكن Flutter build واختبار Firebase الحي لم ينفذا بعد؛ وتبقى تفضيلات العرض البسيطة في SharedPreferences.

## 2. ما تغير

### 2.1 تنوع محركات اللعب

جرى إعادة توزيع بيانات `app/assets/content/levels.json` بحيث يحتوي كل عالم على 11 نوعاً من محركات اللعب المدعومة. لم تتكرر آلية اللعب نفسها في مرحلتين متتاليتين داخل العالم. اعتمد التوزيع على ألغاز موجودة، ونقل المحتوى فقط بين مراحل متساوية الصعوبة. حافظت المقارنة مع النسخة الأصلية على:

- 1,000 مرحلة في المصدر و1,000 في النسخة المعدلة.
- جميع UUIDs الأصلية دون حذف أو استبدال.
- رقم كل مرحلة وصعوبتها و`content_version` دون تعديل.
- 100 مرحلة في كل عالم.

تحقق سكربت الإصدار من كل مستوى باستخدام `evaluateLevel` في Backend؛ النتيجة 1,000 من 1,000 مقبولة. أضيفت Migration 0035 لتنفيذ نقل محتويات المراحل المقابل داخل Supabase. لا يعني هذا تشغيل الترحيل فعلياً؛ يجب تطبيقه في Staging أولاً.

### 2.2 لوحة المشرف والإشعارات

- واجهة جدولة إشعارات للاعبين النشطين أو قائمة UUID محددة.
- حفظ طلب الإشعار بـ `request_id` وإعادة الطلب الآمنة عند فشل/انقطاع الاستجابة.
- RPC خادمية تتحقق من رتبة المالك/المدير وتسجل حدث الإنشاء في `admin_audit_logs`.
- مجدول Backend يستدعي `dispatch_due_admin_notification_jobs` كل 30 ثانية.
- سجل حالة المهمة وعدد المستلمين والأخطاء.
- نوع الإشعار الحالي صندوق داخل اللعبة، وليس Push نظام الهاتف.

### 2.3 مكافآت العوالم

أضيفت خمس مكافآت مرتبطة بإكمال أزواج العوالم: 1–2، 3–4، 5–6، 7–8، 9–10. يحسب RPC الخادمي عدد المراحل المنشورة المكتملة ويمنع المطالبة قبل إكمال الزوج. المطالبة تقفل صف المحفظة وتستخدم سجل مطالبة فريداً حتى لا يتكرر منح العملات أو XP. أضيفت بطاقة في الصفحة الرئيسية تعرض حالة المكافأة وإجراء المطالبة.

### 2.4 الشخصيات والمتجر

أضيفت 8 شخصيات بالأسعار الافتراضية المطلوبة: أخطبوط 500، سلحفاة 900، ثعلب 1,500، بومة 2,400، روبوت 3,500، حوت قرصان 5,000، تنين 7,500، عنقاء 11,000. كذلك أضيفت عناصر القبعة والنظارات والملابس والإطار والخلفية والمرافق ومؤثر الفوز. تعديلات الشراء والتجهيز تمر عبر Backend وRPC مع تحقق الملكية وقفل المحفظة.

شاشة Flutter الجديدة `store_screen.dart` تعرض الرصيد والعناصر وتنفذ الشراء أو التجهيز. في تلك المرحلة كانت الأصول المرئية أربع صور mascot وبعض الرموز التعبيرية؛ استُكمل العارض والنماذج GLB في قسم المراجعة الأحدث أسفل هذا التقرير.

### 2.5 صندوق أخطاء المحاولات

حُسنت خدمة `AttemptCooldownService` لتحتفظ بسجل حالات `pending`, `synced`, `failed`. تستخدم UUID ثابت لكل محاولة فاشلة، وتحدد إعادة المحاولة بتدرج 5 ثوانٍ ثم تضاعف المدة مع حد أقصى 15 دقيقة. الأخطاء الدائمة HTTP 400/403/404/422 تصنف `failed`، ويمكن إعادة وضعها في الانتظار من الخدمة. يبقى تسجيل الخطأ المحلي قبل الشبكة، ويظل الخادم مرجعاً نهائياً لقفل المحاولة للاعب المسجل.

### 2.6 المتصدرون والسجل الإداري

أضيفت Migration 0036 لقراءة درجات المواسم من لوحة الإدارة وإدارة مواسم المتصدرين عبر RPC تفحص دور المستخدم وتكتب سجل تدقيق. تم تحديث Admin API والواجهة لعرض الموسم وإنشاء/تعديل الموسم.

## 3. الملفات المتغيرة والجديدة

سيحتوي ZIP النهائي على الملفات المتغيرة أو الجديدة فقط مقارنة ببصمات ملفات `main` عند commit `11c163aa6ec2164387e23090f35035b3896e9849`، مع الحفاظ على المسارات. لا يشمل الملفات التي تطابقت مع `main` حتى إن ظهرت في النسخة الأقدم المرفوعة. أهم الملفات:

### Flutter
- `app/assets/content/levels.json`
- `app/lib/core/api_client.dart` و`app/lib/core/engagement_api.dart`
- `app/lib/core/attempt_cooldown_service.dart`
- `app/lib/features/home_screen.dart` و`app/lib/features/engagement_hub_screen.dart`
- `app/lib/features/account_screen.dart`
- `app/lib/features/store_screen.dart` (جديد)
- `app/test/attempt_cooldown_service_test.dart`

### Backend / Admin
- `backend/src/app.js` و`backend/src/engagement_routes.js` و`backend/src/server.js`
- `backend/test/catalog_scale.test.js` و`backend/test/evaluate.test.js`
- `admin/index.html` و`admin/account-deletion.html` و`admin/public/404.html` (جديد)
- `admin/src/main.js` و`admin/src/styles.css`

### Supabase
- `supabase/migrations/0034_admin_inbox_world_rewards_character_catalog.sql` (جديد)
- `supabase/migrations/0035_mix_puzzle_engines_across_worlds.sql` (جديد)
- `supabase/migrations/0036_admin_leaderboard_seasons.sql` (جديد)
- `supabase/migrations/0037_idempotent_notification_jobs_and_reward_lock.sql` (جديد)
- `supabase/migrations/0038_audit_admin_task_and_hint_changes.sql` (جديد)

### أدوات التشغيل والتوثيق
- `scripts/validate_release.mjs`
- `README.md` و`DO_THIS_FIRST_AR.md` و`RELEASE_STATUS.md`
- `docs/FINAL_COMPLETION_PLAN_AR.md`
- `docs/IMPLEMENTATION_REPORT_AR.md` (جديد)

## 4. تفاصيل الترحيلات

| الترحيل | ما يضيفه | حالة التحقق |
|---|---|---|
| 0034 | صندوق إشعارات، جدولة in-app، مكافآت أزواج عوالم، أصناف شخصيات وإكسسوارات، دوال شراء وتجهيز وتعديل محفظة | فحص ساكن ومدقق الإصدار فقط؛ لم ينفذ على PostgreSQL |
| 0035 | استبدال محتوى 1,000 مرحلة بمحتوى المحرك الموزع مع إبقاء UUID/رقم/صعوبة/version | مدقق JSON/UUID والمقيّم نجح؛ لم ينفذ على Supabase |
| 0036 | قراءة إدارية للمواسم وRPC إدارة الموسم مع سجل تدقيق | فحص ساكن فقط؛ لم ينفذ على PostgreSQL |
| 0037 | idempotency لجدولة الإشعارات وقفل صف المحفظة عند مطالبة المكافأة | فحص ساكن فقط؛ لم ينفذ على PostgreSQL |
| 0038 | إضافة triggers لتدقيق تعديل تعريفات المهام وتلميحات المراحل | فحص ساكن فقط؛ لم ينفذ على PostgreSQL |
| 0039 | تسجيل أجهزة Android/Web وطابور إرسال Push لكل إشعار وجهاز مع RLS وRPC مقيّدة | فحص ساكن واختبارات Backend؛ لم ينفذ على PostgreSQL |

**مهم:** لا تعِد تشغيل migration مطبقة. اعرف آخر نسخة مطبقة من مشروع Supabase، خذ نسخة احتياطية، وطبق الباقي تصاعدياً على Staging.

## 5. الاختبارات

### نجحت فعلياً

- `node scripts/validate_release.mjs` — تحقق من 10 عوالم و1,000 مرحلة وتقييم 1,000/1,000 و11 محركاً لكل عالم وتسلسل 38 migration.
- `npm --prefix backend run check`.
- اختبارات Node المستقلة في دورة سابقة: `catalog_scale`, `evaluate`, `tournament_rules`, `engagement_routes` — 38/38 (التحقق الحالي بعد إضافة FCM موثق في الملحق الأخير من هذا التقرير).
- `node --check admin/src/main.js`.
- `node --check scripts/validate_release.mjs`.
- YAML `safe_load` نجح، و8 أوامر shell مستخرجة من Workflow اجتازت `bash -n`.

### لم تبدأ أو لا يمكن إثباتها في بيئة العمل

- `flutter analyze`, `flutter test`, Android APK/AAB، Web Release: Flutter/Dart SDK غير متوفر.
- اختبار `attempt_cooldown_service_test.dart` المحدث: لم يمكن تشغيله لغياب Flutter SDK.
- Backend `npm test` في الدورة السابقة: شغّل 39 اختباراً؛ نجح 38 وفشل ملف `test/account_deletion.test.js` قبل بدء الاختبار بسبب عدم تثبيت `express` (`ERR_MODULE_NOT_FOUND`). أرقام التحقق الأحدث موثقة في ملحق 27 ديسمبر 2026 أدناه.
- `admin npm run build`: Vite واعتماديات Admin غير مثبتة.
- Postgres/Supabase migration execution، RLS، عزل حسابات، اختبار concurrency والشراء والمكافآت الحقيقية: لا توجد Staging متصلة.
- فحص الويب الثمانية عشر على موقع منشور وهاتف/متصفح: لم ينفذ فعلياً.

## 6. إعدادات خارجية لازمة

- Flutter: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `API_BASE_URL`.
- Admin: `VITE_SUPABASE_URL`, `VITE_SUPABASE_PUBLISHABLE_KEY`, `VITE_API_BASE_URL`.
- Backend فقط: `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `CORS_ORIGINS`.
- إعداد Email OTP وCustom SMTP في Supabase Auth.
- تشغيل Backend كخدمة مستمرة حتى يعمل المجدول.
- Keystore دائم في Codemagic لإنتاج AAB.
- FCM/APNs ورموز الأجهزة إذا كان المطلوب Push للهاتف.

## 7. متطلبات غير مكتملة / مخاطر معلنة

- لم تتم ترقية `SharedPreferencesAsync` إلى SQLite/Isar. المزامنة الحالية تستخدم snapshot/progress sync وoutbox لمحاولات الأخطاء، وليست سجل أحداث شامل لكل عمليات التقدم والشراء والعملات.
- لا تستخدم عمليات العمل دون اتصال لإصدار رصيد عملات/XP نهائي؛ يعتمد الخادم على العمليات الحساسة.
- لم تكن النماذج GLB ولا مشاهد المعاينة متوفرة وقت إعداد هذا القسم؛ أُضيفت لاحقاً في قسم استكمال النماذج ثلاثية الأبعاد.
- إشعارات Push للهاتف غير مفعلة.
- بعض تجهيزات الإكسسوارات تسجل في إعدادات اللاعب، لكن إبراز كل slot كمكوّن بصري داخل كافة الشاشات واللعبة ما زال بحاجة إلى تنفيذ واختبار.
- ملف `R@1n.txt` الموجود في جذر المستودع لا يبدو تابعاً للعبة، ويتضمن نصاً عن برامج طرف ثالث وتوزيعها. لم يُحذف؛ يجب مراجعة مصدره وحقوقه.

## 8. حالة GitHub

لم يتم تعديل GitHub أو تنفيذ commit أو push. استخدم ZIP اليدوي بعد مراجعته وتطبيق migrations والاختبارات المذكورة أعلاه.


# استكمال إضافي بعد فحص GitHub HEAD — 27 ديسمبر 2026

## نقطة الأساس

تم التحقق من المستودع `maee12341122-ship-it/alabqari-game` والفرع `main`. أحدث commit عند بدء هذه المراجعة كان `a07730f27f00b9413e5b8d2c10925508b1f4c095`، وعدد عناصر شجرة GitHub كان 233، دون truncation. أكد فحص commit أن الإضافة قبل هذه الدورة كانت تحديث توثيق وإضافة ترحيل FCM رقم 0039؛ لذلك بُنيت التغييرات الجديدة فوق أحدث مصدر متاح. تمت مقارنة الحزمة السابقة مع الملفات الموجودة على `main`؛ الملفات السابقة موجودة بالفعل في المستودع، لذلك هذه الإضافة لا تعيد حزمها ما لم تتغير مرة أخرى.

## ما أضيف في هذه الدورة

### قاعدة اللعب المحلية الموحدة

أضيف مخزن Sembast واحد تحت `app/lib/core/local_game_database.dart`، مع Factory منفصل بحسب المنصة:

- Android/منصات Dart IO: ملف دائم داخل Application Support.
- Flutter Web: IndexedDB عبر `sembast_web`.
- Stub للمنصات التي لا تدعم التخزين في هذا المشروع.
- تهاجر مفاتيح تقدم اللاعب والمحفظة والتتابع والمحاولات وOutbox والتلميحات ولقطات المنافسات من SharedPreferences إلى قاعدة اللعب. يتم نسخ القيم داخل Transaction أولاً، ثم حذف مفاتيح المصدر بعد نجاح الحفظ، مع marker يمنع تكرار الترحيل.
- تبقى تفضيلات العرض والصوت والتباين البسيطة في SharedPreferences لأنها إعدادات واجهة وليست سجل تقدم أو محفظة.

تم تحويل `LocalProgressStore` و`AttemptCooldownService` و`HintHeartService` ولقطة `EngagementHubScreen` إلى واجهة قاعدة اللعب المحلية الموحدة. أضيف اختبار Sembast داخل الذاكرة للقراءة والكتابة والحذف والقيم غير الموجودة.

### Firebase Cloud Messaging

أضيفت بنية Push لأجهزة Android وWeb:

- Flutter يهيئ Firebase من قيم التطبيق العامة المحقونة عبر `--dart-define`، ولا يحتوي أي Service Account أو مفتاح Admin.
- طلب إذن Push يظل بإجراء واضح من اللاعب داخل تبويب الإشعارات، وليس عند التشغيل دون طلب.
- يتم تسجيل FCM token للجهاز بواسطة Backend بعد التحقق من جلسة المستخدم وملكية ملف اللاعب، وتتم محاولة إلغاء التسجيل وحذف token من الجهاز عند الخروج.
- Backend يستعمل Firebase Admin فقط إذا ضبطت بيانات الاعتماد السرية في بيئة الخادم. عند عدم وجودها يستمر صندوق الإشعارات الداخلي ويظل Push معطلاً.
- أضيف طابور تسليم مستقل لكل زوج إشعار/جهاز مع قفل/Lease، retries تصاعدية، وحالات نهائية، وتعطيل token غير الصالح.
- أضيف مولد Service Worker للويب من template أثناء Codemagic فقط، ولا يتضمن ZIP الناتج أي إعداد Firebase فعلي أو مفاتيح سرية.
- لم يتم استهداف iOS/APNs في هذا التحديث؛ المطلوب الحالي Android وWeb.

## الملفات الجديدة في هذه الإضافة

- `app/lib/core/firebase_config.dart`
- `app/lib/core/local_game_database.dart`
- `app/lib/core/platform/local_database_factory_io.dart`
- `app/lib/core/platform/local_database_factory_stub.dart`
- `app/lib/core/platform/local_database_factory_web.dart`
- `app/lib/core/push_notification_service.dart`
- `app/test/local_game_database_test.dart`
- `app/tool/firebase-messaging-sw.js.template`
- `backend/.env.example`
- `backend/src/push.js`
- `backend/test/push.test.js`
- `docs/PUSH_NOTIFICATIONS_SETUP_AR.md`
- `scripts/configure_firebase_web.mjs`
- `supabase/migrations/0039_fcm_device_registration_and_push_delivery.sql`

## الملفات المعدلة في هذه الإضافة

- `DO_THIS_FIRST_AR.md`
- `README.md`
- `RELEASE_STATUS.md`
- `codemagic.yaml`
- `app/android/app/src/main/AndroidManifest.xml`
- `app/lib/core/api_client.dart`
- `app/lib/core/attempt_cooldown_service.dart`
- `app/lib/core/hint_heart_service.dart`
- `app/lib/core/local_progress_store.dart`
- `app/lib/features/account_screen.dart`
- `app/lib/features/engagement_hub_screen.dart`
- `app/lib/main.dart`
- `app/pubspec.yaml`
- `backend/package.json`
- `backend/src/engagement_routes.js`
- `backend/src/server.js`
- `scripts/validate_release.mjs`
- هذا التقرير.

## الترحيل الجديد

`0039_fcm_device_registration_and_push_delivery.sql` ينشئ سجل أجهزة Push وطابور تسليم مستقلًا لكل إشعار/جهاز. الجداول مفعّل عليها RLS ولا تمنح `anon` أو `authenticated` صلاحية مباشرة؛ عمليات RPC مقيّدة بـ `service_role`. يتحقق Backend من ملكية اللاعب قبل استدعاء التسجيل. الترحيل يعتمد على جداول الإشعارات التي أنشأتها `0034`، ولذلك يجب تطبيقه بعد `0038`، وبعد أخذ نسخة احتياطية والتحقق من آخر نسخة مطبقة فعلياً.

## نتائج التحقق في هذه الدورة

- `node scripts/validate_release.mjs`: **نجح**؛ 10 عوالم، 1,000 مرحلة، قبول المقيّم 1,000/1,000، 39 migration، وبنود تحقق قاعدة اللعب المحلية وFCM.
- `npm --prefix backend run check`: **نجح**؛ جميع ملفات Backend تشمل `push.js` اجتازت `node --check`.
- `node --test backend/test/push.test.js`: **5/5 ناجحة**.
- `node --test backend/test/catalog_scale.test.js backend/test/engagement_routes.test.js backend/test/evaluate.test.js backend/test/push.test.js backend/test/tournament_rules.test.js`: **43/43 ناجحة**.
- `npm --prefix backend test`: شغّل 44 اختباراً، **43 ناجحاً وواحداً لم يبدأ** لأن `backend/node_modules` غير موجودة وحزمة `express` غير مثبتة عند تحميل `test/account_deletion.test.js` (`ERR_MODULE_NOT_FOUND`). لا أعد مجموعة Backend الكاملة ناجحة.
- `npm --prefix admin run build`: **تعذر** لأن `vite` غير مثبت (`vite: not found`).
- YAML: `PyYAML.safe_load` نجح، وفحص `bash -n` لكتل shell الثماني في `codemagic.yaml` نجح.
- مولد Firebase Web: نجح توليد Service Worker باستخدام قيم عامة اختبارية، والتحقق من استبدال placeholders ورقم SDK، ثم حذف الملف الناتج التجريبي.
- غير متوفر في بيئة العمل: Flutter/Dart وPostgreSQL/psql؛ لذلك لم تُشغّل Flutter Analyze/Test ولا APK/AAB/Web build، ولم تُنفّذ Migration 0039 أو تختبر RLS/RPC على Supabase Staging.

## متطلبات خارجية قبل تشغيل Push

1. إنشاء/اختيار مشروع Firebase وتسجيل تطبيق Android وWeb.
2. ضبط القيم العامة `FIREBASE_API_KEY`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_PROJECT_ID`, `FIREBASE_ANDROID_APP_ID`, `FIREBASE_WEB_APP_ID`, و`FIREBASE_WEB_VAPID_KEY` في Codemagic، والحقول الاختيارية الموضحة في `docs/PUSH_NOTIFICATIONS_SETUP_AR.md`.
3. إعداد Backend secret `FIREBASE_SERVICE_ACCOUNT_JSON` أو اعتماد `GOOGLE_APPLICATION_CREDENTIALS` من مسار سري مركّب داخل الخادم، مع `FIREBASE_PROJECT_ID`.
4. تطبيق Migration 0039 على Supabase Staging بعد Migration 0038، ثم نشر Backend واختبار التسجيل والإرسال وإلغاء التسجيل على أجهزة فعلية.

## ما لا يزال غير مكتمل

- لم يتم تشغيل Flutter Analyze/Test أو بناء Android/Web؛ ولذلك لا يمكن إصدار شهادة أن طبقة Sembast أو FCM Flutter قد اجتازت compilation على كل المنصات.
- لم تنفذ Migration 0039 على قاعدة فعلية، ولم تثبت RLS أو RPC أو إرسال Firebase الحي.
- FCM لن يعمل إنتاجياً قبل إضافة إعدادات Firebase المذكورة أعلاه.
- أضيفت نماذج GLB للشخصيات والعناصر ومعاينة تفاعلية في المتجر؛ لا يزال تركيب الإكسسوارات على جسم الشخصية وحركات الفوز داخل مشهد اللعب غير مكتمل.
- فحص الويب ذو 18 بنداً لم ينفذ على موقع منشور عبر متصفح فعلي.

لم يجرِ أي commit أو push إلى GitHub. الحزمة الجديدة تسلّم الإضافة الحالية فقط مقارنة بالنسخة السابقة الموجودة بالفعل على `main`.


## استكمال مرئي للشخصيات — مراجعة 27 ديسمبر 2026

تم فحص أحدث `main` مرة أخرى. كانت هناك أربع صور Mascot قديمة فقط؛ أضيفت ثماني صور شفافة جديدة بدقة 512×512 لشخصيات المتجر المطلوبة، وربطت بمفاتيح الكتالوج في ملف واحد `app/lib/core/mascot_catalog.dart`. تستخدمها شاشة المتجر ومركز التفاعل وصفحة الحساب وبطاقات العوالم. أضيفت نافذة معاينة كبيرة لعناصر المتجر عند لمس صورة العنصر، وتعرض الصورة أو رمز العنصر والوصف والتكلفة قبل الشراء. حُفظت مطابقة مفاتيح الصور القديمة مثل `bird_avatar` و`fox` و`owl` و`robot` حتى لا تنكسر حسابات اللاعبين السابقة.

الملفات الجديدة في هذه المراجعة:

- `app/lib/core/mascot_catalog.dart`
- `app/assets/images/mascots/octopus.png`
- `app/assets/images/mascots/turtle.png`
- `app/assets/images/mascots/fox_ocean.png`
- `app/assets/images/mascots/owl_ocean.png`
- `app/assets/images/mascots/robot_ocean.png`
- `app/assets/images/mascots/pirate_whale.png`
- `app/assets/images/mascots/sea_dragon.png`
- `app/assets/images/mascots/phoenix.png`
- `app/test/mascot_catalog_test.dart`
- `docs/OCEAN_MASCOT_ARTWORK_AR.md`

الملفات المعدلة:

- `app/lib/features/store_screen.dart`
- `app/lib/features/engagement_hub_screen.dart`
- `app/lib/features/account_screen.dart`
- `app/lib/features/home_screen.dart`
- `scripts/validate_release.mjs`
- `RELEASE_STATUS.md`
- `docs/IMPLEMENTATION_REPORT_AR.md`

هذا القسم يسجل دفعة صور PNG السابقة فقط؛ أضيفت بعده نماذج GLB فعلية وعارض دوّار في قسم «استكمال النماذج ثلاثية الأبعاد ومعاينة المتجر».

### التحقق في مراجعة الأصول

- `node scripts/validate_release.mjs`: **ناجح** بعد التحقق من 10 عوالم و1,000 مرحلة و1,000/1,000 تقييم و39 migration ووجود صور الشخصيات الثماني وربط المفاتيح.
- `npm --prefix backend run check`: **ناجح**.
- `npm --prefix backend test`: **44 ناجحاً و1 لم يبدأ** بسبب اعتماد `express` غير مثبت؛ لا تُعد المجموعة الكاملة ناجحة.
- `npm --prefix admin run build`: لم يبدأ لأن `vite` غير مثبت.
- Flutter Analyze/Test والبناء لم تُشغّل لعدم وجود Flutter/Dart SDK. اختبار `mascot_catalog_test.dart` مضاف لكنه غير مشغّل.
- لم يتم تنفيذ أي ترحيل على Supabase Staging أو اختبار Push مع بيانات Firebase حقيقية.

## حدود لا يمكن إكمالها من نسخة المصدر وحدها

- Push إنتاجي يحتاج مشروع Firebase مملوكاً للمستخدم، معرفات التطبيقات العامة ومفتاح VAPID، وService Account سرياً في بيئة Backend؛ لا يمكن اختلاق هذه القيم.
- تطبيق migrations واختبار RLS يحتاجان اتصال Supabase Staging وصلاحياته.
- البناء النهائي يحتاج Flutter/Dart وVite/اعتماديات المشروع وKeystore دائم في بيئة CI.
- توجد الآن نماذج GLB ومشغل 3D للمعاينة، لكن يلزم اختبار Flutter على Android/Web فعليين، وإنشاء Rig وحركات للشخصيات، وإضافة نظام يركب الإكسسوارات على جسم الشخصية أثناء اللعب.
- فحص 18 بنداً لموقع منشور يحتاج تشغيل الموقع في متصفح/جهاز حقيقي؛ لم يُدّعَ تنفيذه هنا.


## استكمال النماذج ثلاثية الأبعاد ومعاينة المتجر — 27 ديسمبر 2026

### الملفات الجديدة

- `app/assets/models/mascots/ocean_octopus.glb`
- `app/assets/models/mascots/ocean_turtle.glb`
- `app/assets/models/mascots/ocean_fox.glb`
- `app/assets/models/mascots/ocean_owl.glb`
- `app/assets/models/mascots/ocean_robot.glb`
- `app/assets/models/mascots/pirate_whale.glb`
- `app/assets/models/mascots/ocean_dragon.glb`
- `app/assets/models/mascots/ocean_phoenix.glb`
- `app/assets/models/mascots/ocean_hat.glb`
- `app/assets/models/mascots/ocean_glasses.glb`
- `app/assets/models/mascots/ocean_outfit.glb`
- `app/assets/models/mascots/ocean_frame.glb`
- `app/assets/models/mascots/ocean_background.glb`
- `app/assets/models/mascots/ocean_companion.glb`
- `app/assets/models/mascots/ocean_win_effect.glb`
- `app/lib/widgets/mascot_3d_preview.dart`
- `app/android/app/src/main/res/xml/network_security_config.xml`
- `docs/OCEAN_MASCOT_3D_MODELS_AR.md`

### الملفات المعدلة

- `app/pubspec.yaml`: إضافة `model_viewer_plus: 1.10.0` وحزمة أصول GLB.
- `app/lib/core/mascot_catalog.dart`: ربط مفاتيح الشخصيات والإكسسوارات بمسارات نماذج GLB مع الحفاظ على المفاتيح القديمة.
- `app/lib/features/store_screen.dart`: عرض معاينة GLB للشخصيات والإكسسوارات قبل الشراء/التجهيز.
- `app/lib/features/engagement_hub_screen.dart`: المعاينة نفسها في تبويب المتجر داخل مركز التفاعل.
- `app/lib/features/account_screen.dart`: يعرض نموذج الشخصية المختارة ثلاثي الأبعاد ويعرض شارات التجهيز للإكسسوارات المسجلة في إعدادات اللاعب.
- `app/test/mascot_catalog_test.dart`: اختبارات ربط نماذج الشخصيات والإكسسوارات ومفاتيح التوافق القديمة.
- `app/android/app/src/main/AndroidManifest.xml`: ربط إعداد أمان الشبكة المحلي للعارض.
- `app/tool/bootstrap_platforms.sh`: إضافة ملف JavaScript المضمن للعارض إلى صفحة الويب التي ينشئها Flutter.
- `scripts/validate_release.mjs`: التحقق من ملفات GLB ومحتوى glTF JSON والمشاهد.
- `docs/OCEAN_MASCOT_ARTWORK_AR.md`, `RELEASE_STATUS.md`: تحديث وصف الأصول وحدودها.

### الاختبارات التي شغلت في هذه المراجعة

- تم إنشاء 15 ملف GLB بواسطة أداة توليد محلية أثناء التطوير (ليست جزءاً من التطبيق ولا يلزم تشغيلها بعد التسليم)، ثم أُعيد تحميل كل نموذج عبر Trimesh للتحقق من المشاهد والمجسمات والحدود ثلاثية الأبعاد.
- `node scripts/validate_release.mjs`: **ناجح**؛ يتحقق من رأس GLB والطول وكتلة JSON وإصدار glTF 2.0 ووجود meshes/nodes/scenes لكل النماذج الـ15.
- `node --check scripts/validate_release.mjs`: **ناجح**.
- لم يتم تشغيل `flutter pub get`, `flutter analyze`, `flutter test`، ولا Android/Web build؛ Flutter/Dart SDK غير مثبتين في بيئة التنفيذ. لا أصف العارض بأنه جرى اختباره على جهاز حقيقي.

### الحدود المتبقية

- نماذج GLB الحالية مجسمات كرتونية متعددة الأجزاء قابلة للدوران والتكبير، لكنها لا تحتوي Rig أو Skeletal Animations.
- معاينة القبعة والنظارات والملابس والإطار والخلفية والمرافق وأثر الفوز تعرض كل عنصر ككائن مستقل؛ لم يُنفذ بعد تركيب هذه العناصر آلياً على الشخصية أثناء اللعب.
- يلزم تشغيل `flutter pub get` والتحليل والاختبارات وبناء Android/Web، ثم تجربة Model Viewer على جهاز Android ومتصفح Web حديثين قبل النشر.
- لم يتم إجراء أي commit أو push إلى GitHub.


## استكمال شاشة الحساب ومعاينة الخانات المجهزة — 27 ديسمبر 2026

أضيف إلى شاشة الحساب تحميل `active_cosmetic_key` و`active_cosmetics` من `player_settings`. تعرض صورة/نموذج الشخصية المختارة كعارض GLB، وتعرض بقية الخانات المجهزة كشارات قابلة للضغط. الضغط على الشارة يعرض نموذج GLB منفصلاً للقطعة حتى يتمكن اللاعب من معاينة ما جهّزه. لم تتغير عمليات الشراء أو RPC التجهيز أو جداول الملكية.

تم توسيع `scripts/validate_release.mjs` ليتأكد من وجود هذا الربط، ومن Android `minSdk 24` المطلوب لمكتبة Model Viewer، ومن أن إعداد Network Security يسمح بالاتصال غير المشفر لـ localhost و127.0.0.1 فقط.

### الملفات المعدلة في هذه الإضافة الأخيرة

- `app/lib/features/account_screen.dart`
- `scripts/validate_release.mjs`
- `RELEASE_STATUS.md`
- `README.md`

### نتائج الاختبارات المسجلة في هذه البيئة

- `node scripts/validate_release.mjs`: نجح؛ 10 عوالم، 1,000 مرحلة، قبول المقيّم الخادمي لجميع المراحل 1,000/1,000، 40 ترحيلاً، والتحقق البنيوي من GLB لجميع النماذج الـ15.
- `node --test backend/test/catalog_scale.test.js backend/test/engagement_routes.test.js backend/test/evaluate.test.js backend/test/push.test.js backend/test/tournament_rules.test.js`: **43/43 ناجحة**.
- `npm --prefix backend test`: فشل تشغيل ملف واحد قبل بدء الاختبارات بسبب `ERR_MODULE_NOT_FOUND: express`; نجحت بقية 44 اختباراً.
- `npm --prefix admin run build`: لم يبدأ بسبب `vite: not found`.
- `node --check` لملفات JavaScript المحددة، وفحص YAML عبر PyYAML، و`bash -n app/tool/bootstrap_platforms.sh`: ناجحة.
- Flutter SDK وDart غير متوفرين؛ لم يتم تشغيل Flutter Analyze/Test أو بناء Android APK/AAB أو Web. لم تُنفّذ ترحيلات Supabase على قاعدة حقيقية ولم يُجر اختبار Push حي.
- اختبار Chromium على HTML الثابت لصفحة حذف الحساب نجح عند عروض 320 و360 و390 و768 و1365px دون Horizontal Overflow، مع تحقق `lang=ar`, `dir=rtl` والنماذج والأزرار والمدخلات. صفحة 404 اجتازت فحص العنوان واتجاه RTL ورابط العودة. لم يتم تحميل JavaScript أثناء اختبار التخطيط، لذلك لا يثبت تدفق OTP أو الحذف أو تشغيل Admin.

### حدود هذا التسليم

- النماذج GLB قابلة للعرض والتدوير والتكبير، لكنها لا تحتوي Rig/Skeletal Animation.
- نموذج كل إكسسوار يعرض منفرداً؛ لم يُنفّذ بعد تركيب قبعة أو نظارة أو زي على جسم الشخصية داخل اللعبة.
- فحص الويب ذو البنود الـ18 يحتاج تشغيل نسخة منشورة في متصفح فعلي. لم يتم اعتباره ناجحاً هنا.
- لم يتم رفع أي ملف أو تنفيذ commit/push إلى GitHub.


## معالجة سجل Flutter Analyze وترحيل FCM إلى Firebase Installation ID — 27 ديسمبر 2026

### المصدر المرجعي

أعيد فحص المستودع `maee12341122-ship-it/alabqari-game` على الفرع `main`. أحدث commit وقت هذه المراجعة: `37a60b0fa7034e740ef6d35cf6b9c4b66ed6c890` (2026-12-27 01:50:31 UTC). طابقت ملفات Flutter/Backend الأساسية الموجودة في مساحة العمل مع SHA ملفات GitHub قبل تعديلها؛ لم أعد البناء على نسخة أقدم. لم يتم رفع أي تعديل إلى GitHub.

### ملخص سجل المستخدم

نجح `flutter pub get` في السجل المرفوع، لكن `flutter analyze` وجد 23 issue: خطأ نوع في قاعدة Sembast المحلية، استدعاء matcher `isAfter` غير موجود، واستيرادات غير ضرورية، API Firebase متقادمة، تنبيهات بناء الجمل الشرطية، واستخدام BuildContext بعد await، واستيراد نسبي في اختبار الكتالوج.

### التعديلات المنفذة

- `app/lib/core/local_game_database.dart`: إزالة import زائد، constructor initializing formal، وتصحيح تحويل generic value.
- `app/lib/core/platform/local_database_factory_io.dart` و`local_database_factory_web.dart`: إزالة imports غير الضرورية.
- `app/lib/core/push_notification_service.dart`: استخدام FID callbacks و`register()`، والاحتفاظ بربط FID لحساب اللاعب وتحديثه على الخادم، وفصل FID عن اللاعب عند logout من دون إلغاء تسجيل Firebase العالمي للجهاز.
- `app/test/attempt_cooldown_service_test.dart`: إصلاح matcher `isAfter` غير الموجود.
- `app/test/mascot_catalog_test.dart`: استخدام package import.
- `app/lib/features/home_screen.dart` و`engagement_hub_screen.dart`: إصلاح curly braces وBuildContext mounted checks وإزالة cast غير اللازم.
- `app/lib/features/store_screen.dart` و`app/lib/widgets/mascot_3d_preview.dart`: استبدال `flutter/material.dart` بـ `material_ui/material_ui.dart`.
- `app/lib/core/api_client.dart`: إضافة `registerDeviceFid` و`unregisterDeviceFid`، مع إبقاء API القديمة للتوافق مع النسخ القديمة.
- `app/android/app/src/main/AndroidManifest.xml`: تفعيل إعداد FID على Android.
- `backend/src/engagement_routes.js`: إضافة مسارات تسجيل/إلغاء تسجيل FID مع تحقق ملكية اللاعب عبر Backend.
- `backend/src/push.js`: إرسال FIDs باستخدام الحقل `fid` ورموز الإصدارات القديمة باستخدام `token`.
- `backend/test/push.test.js`: إضافة اختبار FID وتحديث الاختبارات لتغطي نوعي المعرف.
- `supabase/migrations/0040_firebase_installation_ids.sql`: إضافة `fcm_fid`، وفصل تسجيل FID وإلغاء تسجيله بـ RPC محمية، وتحديث RPC الطابور لإرجاع `identifier_kind` مع الحفاظ على السجلات القديمة.
- `scripts/validate_release.mjs`: التحقق من 40 ترحيلاً ومن عقد FID وتوافق إرسال القديم والجديد.
- تحديث `README.md`, `DO_THIS_FIRST_AR.md`, `RELEASE_STATUS.md`, و`docs/PUSH_NOTIFICATIONS_SETUP_AR.md`.

### تفاصيل Migration 0040

لا تحذف أي row من تقدم اللاعبين أو سجل الإشعارات. يسمح العمود الجديد `fcm_fid` بتخزين FID، ويظل `fcm_token` محفوظاً للسجلات القديمة. RPC `register_player_push_fid` تتحقق من `service_role` وملكية اللاعب، وتربط الجهاز بملف لاعب واحد. RPC `unregister_player_push_fid` تفصل تسجيل الجهاز عن اللاعب وتوقف تسليماته المعلقة. `claim_due_player_push_deliveries` تعيد معرف الوجهة ونوعه كي يستخدم Backend الحقل الصحيح عند الإرسال. يجب تطبيق `0040` بعد `0039` وبعد معرفة آخر migration مطبقة فعلياً.

### الاختبارات التي شغّلتها بعد التعديل

- `node --check backend/src/engagement_routes.js`: ناجح.
- `node --check backend/src/push.js`: ناجح.
- `node --check scripts/validate_release.mjs`: ناجح.
- `node --test backend/test/push.test.js`: **6/6 ناجحة**.
- `node scripts/validate_release.mjs`: ناجح؛ 10 عوالم، 1,000 مرحلة، 1,000/1,000 تقييم خادمي، و40 migration.

### ما لم يتم التحقق منه

لم تتوفر Flutter/Dart SDK في حاوية التحرير؛ لذلك لم يُعد تشغيل `flutter analyze` أو `flutter test` بعد التعديل، ولا يُعلن السجل النهائي لـ Analyze ناجحاً. لم تنفذ Migration `0040` على Supabase Staging، ولم يختبر FID مع Firebase Project حقيقي. لم يتم بناء APK/AAB/Web أو Admin في هذه الدورة. يلزم تشغيل هذه الفحوص في Codemagic بعد رفع الحزمة يدوياً وإعداد الأسرار والقيم العامة.


### متابعة إصلاح الاختبار المعزول — سجل Codemagic (19)

أضيفت `LocalGameDatabase.installInMemoryForTest()` لاستخدام قاعدة Sembast داخل الذاكرة خلف واجهة singleton في اختبارات الخدمات. عُدّل `attempt_cooldown_service_test.dart` ليستعمل هذا المخزن بدل إعداد SharedPreferences قديم، حتى لا يحاول الاختبار فتح ملف Android أو IndexedDB.

أعيد تشغيل مجموعة Node المستقلة الموسعة بما فيها اختبارات engagement routes وPush، ونجحت **44/44**. وعند تشغيل `npm --prefix backend test` كاملاً ظهرت 45 حالة: 44 ناجحة وواحدة لم تبدأ بسبب عدم وجود `express` في `node_modules`. نجح مدقق الإصدار (`40` migration، `1,000/1,000` تقييم مرحلة)، وBackend syntax check، وAdmin JavaScript syntax check. لم تتوفر Flutter/Dart لإعادة تشغيل Analyze/Test، لذلك إصلاحات السجل لم تُثبت بعد بإعادة تشغيل `flutter analyze` في Codemagic. لم تنفذ Migration `0040` على Supabase ولم يتم اختبار FID مع Firebase فعلي.


## إصلاح تعارض ترحيلات SQL وفشل Release Validator — 27 ديسمبر 2026

أظهرت نسخة المشروع المرفقة 43 ملف SQL، مع وجود ملفين يحملان الرقم `0041`، بينما كان `scripts/validate_release.mjs` يتوقع 40 ملفاً فقط حتى `0040`. تمت المحافظة على هوية وترتيب الترحيلين اللذين تعتمد عليهما طبقة Supabase الجديدة (`0041_authenticated_game_rpcs.sql` ثم `0042_engagement_snapshot_rpc.sql`) ونقل ترحيل تدقيق المشرف المتكرر إلى `0043_admin_audit_level_content_ids.sql`. لم يتغير منطق الدالة في ترحيل التدقيق، عدا تحديث رقم الهيدر من 0041 إلى 0043.

تحدث مدقق الإصدار ليتحقق من 43 ترحيلاً وتسلسل مستمر من `0001` حتى `0043`، ويتحقق بالاسم من ملفات 0041 و0042 و0043. كما تم تحديث أدلة الإعداد وحالة الإصدار لتوضيح التسلسل والتحذير من تطبيق ترحيل على قاعدة بيانات دون مطابقة سجل الإصدارات.

### الاختبارات

- `node --check scripts/validate_release.mjs`: ناجح.
- `node scripts/validate_release.mjs`: ناجح؛ 10 عوالم، 1,000 مرحلة، 1,000/1,000 تقييم مقبول من Backend، و43 migration متسلسلة.
- لم يتم تطبيق أي Migration على Supabase، ولم يتم تشغيل Codemagic أو بناء Android/Web ضمن هذا الإصلاح.
