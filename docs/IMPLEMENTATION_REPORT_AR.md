# التقرير التفصيلي لدورة استكمال AL ABQARI

**المستودع المرجعي:** `maee12341122-ship-it/alabqari-game`  
**الفرع المرجعي:** `main`  
**آخر commit تمت مراجعته:** `11c163aa6ec2164387e23090f35035b3896e9849`  
**نطاق العمل:** الملفات التي تغيرت أو أضيفت مقارنة بالحالة المرجعية، دون رفع تغييرات إلى GitHub.

## 1. ملخص تنفيذي

تم استكمال عدد من وظائف اللعبة التي كانت ناقصة: خلط محركات اللعب في العوالم، إشعارات مجدولة داخل اللعبة، مكافآت أزواج العوالم، كتالوج موسع للشخصيات والإكسسوارات، شاشة متجر للاعب، وتحسين إدارة المتصدرين وصندوق أخطاء المحاولات. أضيفت خمس migrations متسلسلة (0034–0038).

هذه ليست شهادة جاهزية إنتاجية شاملة. لم تتوفر Flutter SDK أو Vite dependencies أو قاعدة Supabase Staging، لذلك لا يمكن تأكيد بناء التطبيق ولا تنفيذ SQL/RLS في بيئة حقيقية. كما أن التخزين المحلي ما يزال SharedPreferences وليس SQLite/Isar، ولا توجد خدمة Push FCM/APNs مفعلة.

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

شاشة Flutter الجديدة `store_screen.dart` تعرض الرصيد والعناصر وتنفذ الشراء أو التجهيز. الأصول المرئية ليست رسومات 3D مكتملة؛ توجد أربع صور mascot سابقة وبعض الرموز التعبيرية للأنواع الأخرى.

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

**مهم:** لا تعِد تشغيل migration مطبقة. اعرف آخر نسخة مطبقة من مشروع Supabase، خذ نسخة احتياطية، وطبق الباقي تصاعدياً على Staging.

## 5. الاختبارات

### نجحت فعلياً

- `node scripts/validate_release.mjs` — تحقق من 10 عوالم و1,000 مرحلة وتقييم 1,000/1,000 و11 محركاً لكل عالم وتسلسل 38 migration.
- `npm --prefix backend run check`.
- اختبارات Node المستقلة: `catalog_scale`, `evaluate`, `tournament_rules`, `engagement_routes` — 38/38.
- `node --check admin/src/main.js`.
- `node --check scripts/validate_release.mjs`.
- YAML `safe_load` نجح، و8 أوامر shell مستخرجة من Workflow اجتازت `bash -n`.

### لم تبدأ أو لا يمكن إثباتها في بيئة العمل

- `flutter analyze`, `flutter test`, Android APK/AAB، Web Release: Flutter/Dart SDK غير متوفر.
- اختبار `attempt_cooldown_service_test.dart` المحدث: لم يمكن تشغيله لغياب Flutter SDK.
- Backend `npm test` الكامل: شغّل 39 اختباراً؛ نجح 38 وفشل ملف `test/account_deletion.test.js` قبل بدء الاختبار بسبب عدم تثبيت `express` (`ERR_MODULE_NOT_FOUND`). لذلك لا تُعد المجموعة الكاملة ناجحة.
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
- لا توجد بعد رسومات 3D أصلية للشخصيات الثماني ولا مشاهد معاينة ثلاثية الأبعاد؛ بعض العناصر معروضة بإيموجي وصور mascots الموجودة.
- إشعارات Push للهاتف غير مفعلة.
- بعض تجهيزات الإكسسوارات تسجل في إعدادات اللاعب، لكن إبراز كل slot كمكوّن بصري داخل كافة الشاشات واللعبة ما زال بحاجة إلى تنفيذ واختبار.
- ملف `R@1n.txt` الموجود في جذر المستودع لا يبدو تابعاً للعبة، ويتضمن نصاً عن برامج طرف ثالث وتوزيعها. لم يُحذف؛ يجب مراجعة مصدره وحقوقه.

## 8. حالة GitHub

لم يتم تعديل GitHub أو تنفيذ commit أو push. استخدم ZIP اليدوي بعد مراجعته وتطبيق migrations والاختبارات المذكورة أعلاه.
