# متابعة إصدار 1 يناير 2027 — مهلة المحاولات وبناء Android

- أصبحت مهلة المحاولات الخاطئة موحدة عند 10 ثوانٍ بعد خطأين في Flutter وSupabase.
- أضيفت Migration `0060_ten_second_attempt_cooldown.sql`، وطُبقت على قاعدة Supabase المرتبطة بالمشروع. تحقق استعلام PostgreSQL من أن دالة `alabqari_record_failed_attempt` تحتوي قاعدة 10 ثوانٍ ولا تحتوي القاعدة القديمة 30 ثانية.
- أضيف `.github/workflows/alabqari-android-release.yml` لبناء APK debug وAPK release وAAB مع تحليل Flutter والاختبارات والتحقق من كتالوج المحتوى.
- فشل أول تشغيل عند مدقق الإصدار بسبب بقاء شرط عدد migrations عند 59؛ تم تحديث المدقق إلى 60 migration. يجب اعتماد نتيجة إعادة التشغيل الجديدة قبل وصف APK/AAB بأنها جاهزة.
- عند غياب مفتاح Android الدائم، تكون ملفات Release موقعة بمفتاح Debug للاختبار فقط ولا تصلح للرفع إلى Google Play.

---

# تقرير حالة الإصدار — AL ABQARI

**الحالة:** حزمة تطوير مكملة جزئياً وجاهزة للمراجعة والتطبيق على Staging، وليست إصداراً ثبتت جاهزيته للنشر الإنتاجي.

## استكمال إضافي فوق آخر main — 27 ديسمبر 2026

- أضيف مخزن لعب محلي واحد باستخدام Sembast: ملف دائم على Android وIndexedDB على Web، مع conditional imports حتى لا تدخل مكتبات IO في بناء Web. تُرحّل مفاتيح اللعب القديمة قبل حذفها من SharedPreferences؛ إعدادات العرض فقط تبقى هناك.
- أضيف Firebase Messaging للـ Flutter Android/Web مع طلب موافقة اللاعب بشكل صريح من تبويب الإشعارات، وتسجيل token وتحديثه وإلغاء التسجيل عند الخروج، والتعامل مع فتح الإشعار.
- أضيف Firebase Admin sender اختياري في Backend، يعتمد فقط على حساب خدمة موجود في بيئة الخادم. أضيفت Migration `0039_fcm_device_registration_and_push_delivery.sql` بطابور مستقل لكل notification/device، وصلاحيات Service Role فقط، وإعادة محاولة، وتعطيل رموز الأجهزة غير الصالحة.
- أضيف Web service-worker template يُولّد أثناء Codemagic فقط عند وجود إعدادات Firebase العامة، وملف تعليمات `docs/PUSH_NOTIFICATIONS_SETUP_AR.md`.
- اختبارات FCM unit الجديدة: `backend/test/push.test.js`، ومدقق الإصدار أصبح يتحقق من 40 Migration وبنية مخزن اللعب وPush.

## ما أُنجز في دورة التطوير الحالية

- كتالوج من 10 عوالم و1,000 مرحلة. يحتوي كل عالم الآن محركات اللعب الـ11 المدعومة، ولا تتكرر نفس الآلية في مرحلتين متتاليتين.
- أعيد توزيع المحتوى بين مراحل من درجة الصعوبة نفسها، مع الحفاظ على UUID كل مرحلة ورقمها وصعوبتها و`content_version`.
- Migration `0035` تحمل نفس بيانات إعادة التوزيع إلى Supabase، ومدقق الإصدار يراجع كل مرحلة بالمقيّم الفعلي في Backend.
- Migration `0034` تضيف صندوق إشعارات اللاعب، جدولة الإشعارات داخل اللعبة، خمس مكافآت مضمونة بعد كل زوج من العوالم، وكاتالوج الشخصيات والإكسسوارات.
- Migration `0036` تضيف صلاحية قراءة المتصدرين إدارياً ودالة إنشاء/تحديث مواسم المتصدرين مع سجل تدقيق.
- Migration `0037` تجعل إنشاء مهمة الإشعار قابلاً لإعادة الطلب بمعرف `request_id`، وتضيف قفل المحفظة عند مطالبة مكافأة العالمين.
- Migration `0038` تضيف triggers لتسجيل تعديلات تعريفات المهام وتلميحات المراحل في سجل التدقيق.
- Backend يتيح إدارة رصيد اللاعب بسبب إلزامي وسجل تدقيق، وإرسال/جدولة إشعارات للاعبين النشطين أو مجموعة محددة، وإدارة مواسم المتصدرين.
- Backend يعمل مجدول الإشعارات كل 30 ثانية ويملأ صندوق الإشعارات داخل اللعبة.
- Flutter يعرض بطاقة مكافأة العالمين التالية، يتيح المطالبة بها، يعرض صندوق إشعارات اللاعب، ويوفر شاشة متجر للشخصيات والإكسسوارات مع الشراء والتجهيز عبر الخادم.
- كتالوج المتجر يتضمن الشخصيات الثماني بالأسعار الافتراضية 500، 900، 1,500، 2,400، 3,500، 5,000، 7,500، 11,000 عملة، إضافة إلى القبعة والنظارات والملابس والإطار والخلفية والمرافق ومؤثر الفوز.
- صندوق أخطاء المحاولات المحلية يحتفظ بمعرف UUID لكل عملية، ويعرض الحالات `pending` و`synced` و`failed`، ويطبق تدرج إعادة المحاولة (5 ثوانٍ ثم تضاعف المدة حتى 15 دقيقة). الأخطاء الدائمة 400/403/404/422 تتحول إلى `failed` ولا توقف بقية الطابور.
- تحديث أدلة التشغيل وملخص الإصدار وتقرير التنفيذ.

## الملفات المعدلة والجديدة في الحزمة

التسليم يحتوي فقط الملفات التي تغيرت مقارنة بفرع `main` وقت الفحص والملفات الجديدة. القائمة الدقيقة ومساراتها محفوظة داخل `docs/IMPLEMENTATION_REPORT_AR.md` وفي محتويات ZIP.

أهم المسارات المتأثرة:

- Flutter: `app/assets/content/levels.json`, `app/lib/core/api_client.dart`, `app/lib/core/attempt_cooldown_service.dart`, `app/lib/features/home_screen.dart`, `app/lib/features/account_screen.dart`, `app/lib/features/store_screen.dart`, `app/test/attempt_cooldown_service_test.dart`.
- Backend/Admin: `backend/src/app.js`, `backend/src/engagement_routes.js`, `admin/src/main.js`, `admin/src/styles.css`.
- قاعدة البيانات: migrations `0034` إلى `0043`، بما فيها RPC المصادق عليها ومركز التفاعل وتصحيح سجل التدقيق.
- أدوات التحقق والوثائق: `scripts/validate_release.mjs`, `README.md`, `DO_THIS_FIRST_AR.md`, `RELEASE_STATUS.md`, `docs/IMPLEMENTATION_REPORT_AR.md`.

## الاختبارات التي نُفذت فعلياً في بيئة العمل

- `node scripts/validate_release.mjs`: ناجح؛ 10 عوالم، 1,000 مرحلة، 1,000/1,000 تقييم مقبول من Backend، 11 محركاً في كل عالم، ولا تكرار محرك متجاور، و43 ترحيلاً متسلسلاً.
- `npm --prefix backend run check`: ناجح لفحوص صياغة ملفات Backend (بما فيها `src/push.js`).
- `node --test backend/test/push.test.js`: **6/6 ناجحة**؛ تشمل تعطيل FCM دون إعدادات، نجاح الإرسال، إرسال FID ورمز FCM القديم، تعطيل token غير صالح، عدم وجود جهاز، وإعادة محاولة أخطاء Firebase المؤقتة.
- `node --check` نجح لـ `backend/src/push.js`, `backend/src/server.js`, `backend/src/engagement_routes.js`, `scripts/configure_firebase_web.mjs`, `backend/test/push.test.js`, و`scripts/validate_release.mjs`.
- اختبارات Node المستقلة الحالية `catalog_scale`, `engagement_routes`, `evaluate`, `push`, `tournament_rules`: **44/44 ناجحة**؛ اختبار Push وحده **6/6** ضمن هذه المجموعة.
- `node --check admin/src/main.js`: ناجح.
- `node --check scripts/validate_release.mjs`: ناجح.
- تم تحليل YAML بواسطة PyYAML `safe_load`، ثم تشغيل `bash -n` لكل كتلة shell مستخرجة من Workflow؛ جميع الكتل الثماني اجتازت فحص الصياغة.
- سلامة ملفات JSON الخاصة بالكتالوج وفحوص المحتوى والـ UUID والتوزيع والصعوبة والتحقق بالمقيّم مدرجة ضمن مدقق الإصدار.

## ما لم يتم تشغيله أو إثباته

- Flutter SDK/Dart غير متوفرين في بيئة التحرير الحالية: سجل Codemagic المرفوع يؤكد نجاح `flutter pub get` لكنه أوقف `flutter analyze` عند 23 issue؛ لم أستطع إعادة تشغيل Analyze أو Test بعد تصحيحها هنا، بما في ذلك اختبار Outbox الجديد. لذلك تغييرات Dart لم تُثبت بعملية compile محلية.
- `npm --prefix backend test`: شغّل 45 حالة؛ نجحت 44 وفشل ملف `test/account_deletion.test.js` قبل بدء اختباراته بسبب عدم تثبيت `express` (`ERR_MODULE_NOT_FOUND`). مجموعة الاختبارات الأخرى المستقلة نجحت 44/44؛ لا تعتبر مجموعة Backend الكاملة ناجحة.
- Vite واعتماديات Admin غير مثبتة: لم يتم بناء لوحة الإدارة (`npm run build`).
- PostgreSQL/psql أو Supabase Staging غير متصل: لم تنفذ migrations `0034`–`0043` فعلياً، ولم تختبر RLS أو RPC أو التزامن على قاعدة حقيقية.
- لم يتم بناء APK/AAB أو Web Release ولم يتم الاختبار الفعلي على هاتف/متصفح.
- لم تُنفذ قائمة تدقيق الويب ذات البنود الـ18 بواسطة جلسة متصفح منشورة؛ تمت مراجعة بنية ملفات الموقع ووجود ملفات favicon وOG و404 فقط.
- لم تُختبر وظائف لوحة الإدارة الحية ضد حسابات أدوار فعلية.

## نواقص باقية قبل اعتبار المشروع مكتملاً

1. **قاعدة اللعب المحلية:** نُقلت بيانات اللعب المحددة إلى Sembast واحد (File DB على Android وIndexedDB على Web)، لكن Flutter Analyze/Tests والبناء لم يثبتوا سلامة التكامل حتى الآن، ولا تزال تفضيلات العرض البسيطة تستخدم SharedPreferences.
2. **FCM الحي:** أضيفت البنية البرمجية وMigration وDevice APIs، لكن لا يمكن إرسال Push فعلي قبل تهيئة مشروع Firebase وقيم التطبيق العامة وVAPID وحساب الخدمة السري، ثم تطبيق 0039 واختبار الأجهزة. iOS/APNs غير مستهدف في هذا التحديث.
3. **نماذج الشخصيات ثلاثية الأبعاد:** أضيفت ثمانية نماذج GLB مستقلة للشخصيات، وسبعة نماذج GLB للإكسسوارات والعناصر. شاشة المتجر ومركز التفاعل يعرضان معاينة ثلاثية الأبعاد تدعم الدوران والتكبير عبر `model_viewer_plus`. لم يتم تشغيل Flutter Analyze/Test أو تجربة العرض على جهاز فعلي بعد. النماذج لا تحتوي هيكل عظام أو حركات Skeletal Animation.
4. **عناصر المتجر المتقدمة:** توجد معاينة GLB مستقلة لكل نوع من العناصر الرئيسية، لكن تركيب القبعة/النظارات/الملابس/المرافق على الشخصية المجهزة داخل مشهد اللعب، وحركات الفوز الفعلية، ما زالت تحتاج نظام تركيب ومشهد لعب ثلاثي الأبعاد.
5. **تحقق النشر:** يلزم تشغيل البناء والاختبارات Flutter/Admin/Android/Web، وتطبيق SQL على Staging، واختبار RLS وعزل الحسابات وعمليات الشراء/المكافآت عملياً.
6. **مراجعة الأصول:** يوجد في جذر المستودع ملف `R@1n.txt` لا يبدو مرتبطاً بلعبة العبقري ويحتوي إفادات ترخيص/توزيع برنامج طرف ثالث. لم يتم حذفه أو تغييره؛ راجع مصدره وحقوقه قبل نشر مستودع عام.

## إعدادات خارجية مطلوبة

- Flutter: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `API_BASE_URL`.
- Admin: `VITE_SUPABASE_URL`, `VITE_SUPABASE_PUBLISHABLE_KEY`, `VITE_API_BASE_URL`.
- Backend فقط: `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `CORS_ORIGINS`, `FIREBASE_PROJECT_ID`, `FIREBASE_SERVICE_ACCOUNT_JSON` أو `GOOGLE_APPLICATION_CREDENTIALS`.
- Codemagic public Firebase client settings: `FIREBASE_API_KEY`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_PROJECT_ID`, `FIREBASE_ANDROID_APP_ID`, `FIREBASE_WEB_APP_ID`, `FIREBASE_WEB_VAPID_KEY`، والحقول الاختيارية الموضحة في `docs/PUSH_NOTIFICATIONS_SETUP_AR.md`.
- إعداد Email OTP وCustom SMTP في Supabase Auth.
- إعداد Keystore دائم في Codemagic لإصدار AAB.
- إعداد FCM/APNs لاحقاً عند طلب Push للهاتف.
- تطبيق migrations بالترتيب بعد أخذ نسخة احتياطية واختبار Staging.

## حالة GitHub

لم يتم رفع أي ملف أو تنفيذ commit أو push إلى GitHub. الحزمة محلية فقط ليرفعها صاحب المستودع يدوياً بعد المراجعة.


## Migration 0039 — Firebase Push

`0039_fcm_device_registration_and_push_delivery.sql` تضيف جدول رموز الأجهزة وسجل إرسال Push مع سجل مستقل لكل notification/device. تخفي الجداول عن `anon` و`authenticated`، وتقيّد RPCs بدور `service_role`، وتتحقق من ملكية اللاعب بواسطة Backend قبل استدعاء التسجيل. يسجل الجهاز غير المقروءات الحديثة عند التسجيل، ويعطّل النظام رموز FCM غير الصالحة ويعيد المحاولات المؤقتة بتدرج. الترحيل لم يُشغّل على Supabase Staging؛ يجب تطبيقه بعد 0038 بعد backup ثم اختبار RLS وRPC في Staging.

## إضافة أصول الشخصيات وربطها بالواجهات — 27 ديسمبر 2026

- تمت إضافة ثماني صور PNG شفافة بدقة 512×512 بأسلوب كرتوني مجسم لشخصيات الأخطبوط والسلحفاة والثعلب والبومة والروبوت والحوت القرصان وتنين المحيط والعنقاء.
- أضيف `app/lib/core/mascot_catalog.dart` كمصدر موحد لربط مفاتيح المتجر بمسارات الأصول، مع الإبقاء على أسماء الشخصيات القديمة المستخدمة في ملفات اللاعبين.
- تم ربط الرسومات الجديدة ببطاقات المتجر ومركز التفاعل والملف الشخصي وبطاقات العوالم، وإضافة نافذة معاينة كبيرة عند لمس العنصر في المتجر المستقل أو تبويب المتجر داخل مركز التفاعل.
- أضيف اختبار `app/test/mascot_catalog_test.dart` ومدقق الإصدار يتحقق من وجود الأصول الثمانية وربطها.
- **ملاحظة تاريخية:** كانت هذه الإضافة صور PNG فقط وقت إعدادها. استُكمل لاحقاً إنشاء نماذج GLB ودمج العارض في قسم «إضافة عارض نماذج 3D» أدناه؛ لا تزال Rig والحركات المركبة غير موجودة.

### فحوص هذه الإضافة

- `node scripts/validate_release.mjs`: ناجح بعد إضافة التحقق من الصور ومفاتيح الشخصيات.
- `npm --prefix backend run check`: ناجح.
- `npm --prefix backend test`: 43 اختبارًا ناجحًا، وملف اختبار حذف الحساب لم يبدأ بسبب عدم وجود `express` في البيئة (`ERR_MODULE_NOT_FOUND`).
- `npm --prefix admin run build`: تعذر بسبب عدم تثبيت `vite`.
- Flutter SDK غير متوفر؛ لم يتم تشغيل اختبار `mascot_catalog_test.dart` أو تحليل Flutter أو بناء Android/Web.


## إضافة عارض نماذج 3D — مراجعة استكمال 27 ديسمبر 2026

- أضيفت 15 ملفات GLB بصيغة glTF 2.0: ثماني شخصيات وسبعة عناصر تجميلية/مرافقة.
- أضيفت مكتبة `model_viewer_plus` 1.10.0 وWidget موحد `app/lib/widgets/mascot_3d_preview.dart` لعرض النموذج محلياً مع دوران تلقائي وتحكم اللمس والتكبير.
- رُبطت معاينة النماذج في شاشة المتجر وتبويب المتجر داخل مركز التفاعل، مع الإبقاء على PNG/emoji كملصق أو fallback.
- أضيف تهيئة تحميل مكتبة model-viewer في صفحة Flutter Web التي ينشئها bootstrap، وإعداد Android Network Security يسمح باتصال loopback المحلي فقط لجسر WebView.
- أضيفت اختبارات كتالوج للمسارات، ومدقق الإصدار يتحقق من رأس GLB وكتلة JSON وإصدار glTF 2.0 ووجود المشاهد والمجسمات.
- الحدود المتبقية: هذه النماذج لا تحتوي Rig/Skeletal Animation؛ الإكسسوارات تُعاين منفردة ولا تُركب تلقائياً على نموذج اللاعب داخل مشهد اللعب. لا يوجد بعد تحقق تشغيل Flutter أو عرض 3D فعلي على هاتف/متصفح بسبب غياب Flutter SDK في بيئة العمل.


## استكمال ربط معاينة العناصر المجهزة — 27 ديسمبر 2026

- أصبح ملف الحساب يقرأ `active_cosmetic_key` و`active_cosmetics` من `player_settings` مع حماية عند غياب سجل الإعدادات.
- عرض الشخصية المختارة يستخدم نموذج GLB مع ملصق PNG احتياطي، بينما تظهر القطع المجهزة في شارات تفاعلية. الضغط على شارة القبعة/النظارات/الملابس/الإطار/الخلفية/المرافق/أثر الفوز يفتح معاينة GLB مستقلة للقطعة.
- لم نغيّر RPC الشراء أو التجهيز أو بيانات الملكية؛ المعاينة تقرأ الحالة المحفوظة فقط ولا تمنح أي عنصر.
- مدقق الإصدار أصبح يتحقق أيضاً من ربط خانات التجهيز في شاشة الحساب، ومن `minSdk 24` اللازم لحزمة عارض GLB، ومن حصر cleartext في loopback.

### نتائج الفحص في هذه المراجعة

- `node scripts/validate_release.mjs`: **ناجح**؛ 10 عوالم، 1,000 مرحلة، 1,000/1,000 إجابة مقبولة من Backend evaluator، و40 Migration، و15 GLB اجتازت فحص الحاوية/JSON/glTF scene graph.
- اختبارات Node المستقلة (`catalog_scale`, `engagement_routes`, `evaluate`, `push`, `tournament_rules`): **43/43 ناجحة**.
- `npm --prefix backend test`: **44 ناجحاً و1 فشل قبل بدء الاختبار**؛ ملف `account_deletion.test.js` لا يستطيع تحميل `express` لأن اعتماديات Backend غير مثبتة. هذا ليس نجاحاً للمجموعة الكاملة.
- `npm --prefix admin run build`: لم يبدأ لأن `vite` غير مثبت (`vite: not found`).
- `node --check` لمدقق الإصدار وملفات JavaScript و`bash -n app/tool/bootstrap_platforms.sh` وقراءة `codemagic.yaml` بواسطة PyYAML: **ناجحة**.
- لم تتوفر Flutter/Dart؛ لم يتم تشغيل `flutter pub get`, `flutter analyze`, `flutter test` أو بناء APK/AAB/Web.
- لم يتم تنفيذ أي Migration على Supabase Staging، ولم يتم اختبار Push باستخدام مفاتيح Firebase الحقيقية.
- اختبار متصفح Chromium للـ HTML الثابت: صفحة حذف الحساب عُرضت دون Horizontal Overflow عند عروض 320 و360 و390 و768 و1365px، وتم التحقق من RTL والنماذج والأزرار والمدخلات. صفحة 404 اجتازت فحص العنوان وRTL ورابط العودة. تم تعطيل تحميل JavaScript أثناء اختبار layout؛ لذلك لم يُختبر إرسال OTP أو الحذف أو لوحة الإدارة التفاعلية.
- لم يتم تنفيذ تدقيق المتصفح الكامل ذي البنود الـ18؛ مراجعة المصدر ليست بديلاً عن اختبار نشر فعلي على هاتف ومتصفح.

### ملفات أضيفت أو تغيرت في هذه الدفعة

- `app/lib/features/account_screen.dart`: معاينة ثلاثية الأبعاد لخانات الإكسسوارات المجهزة من ملف الحساب.
- `scripts/validate_release.mjs`: checks إضافية لملف الحساب وAndroid minSdk/loopback.
- `RELEASE_STATUS.md` و`docs/IMPLEMENTATION_REPORT_AR.md` و`README.md`: تحديث وصف التنفيذ والقيود والاختبارات.

### ما لا يزال يتطلب بيئة خارجية

1. تثبيت الاعتماديات من ملفات المشروع وتشغيل Flutter/Android/Web/Admin build في Codemagic أو بيئة مطابقة.
2. إعداد Firebase فعلياً، وإضافة مفاتيح العميل وVAPID في Codemagic وحساب الخدمة في Backend، ثم اختبار إشعارات على أجهزة.
3. تطبيق `0034`–`0043` حسب `supabase migration list --linked` بعد Backup على Staging، ثم اختبار RLS/RPC والعزل.
4. بناء الموقع ونشره وإجراء فحص التفاعل 18 نقطة على متصفحات وأحجام حقيقية.
5. إنشاء Rig وحركات للشخصيات، وتركيب الإكسسوارات على نموذج الشخصية داخل مشهد اللعب؛ المعاينات الحالية مستقلة وليست نظام Avatar compositing.


## إصلاح Flutter Analyze وترحيل FCM إلى FID — 27 ديسمبر 2026

تمت مراجعة سجل Codemagic المرفوع `resolve_flutter_dependencies_and_run_quality_gates.log (19).txt`. أظهر السجل نجاح `flutter pub get`، ثم أظهر خطأين و21 ملاحظة تحليلية. عولجت في المصدر نقاط التحليل التالية:

- `local_game_database.dart`: إزالة الاستيرادات الزائدة، استخدام initializing formal للـ legacy preferences، وإرجاع القيمة عبر cast عام آمن بعد فحص النوع.
- محولات Sembast لنظام IO والويب: إزالة استيرادات الحزمة الأساسية التي تغطيها محولات المنصة.
- `attempt_cooldown_service_test.dart`: استبدال matcher غير الموجود `isAfter(...)` بفحص `DateTime.isAfter()` و`isTrue`.
- `mascot_catalog_test.dart`: تحويل الاستيراد إلى `package:alabqari/...`.
- `home_screen.dart` و`engagement_hub_screen.dart`: إضافة كتل `if`، وحماية BuildContext بعد نقاط await باستخدام سياق الحوار المناسب، وإزالة cast غير الضروري.
- `store_screen.dart` و`mascot_3d_preview.dart`: التحول إلى `material_ui` المتوافق مع نسخة Flutter المستخدمة بالمشروع.
- `push_notification_service.dart`: إزالة API المتقادمة `getToken`, `onTokenRefresh`, `deleteToken` واستبدالها بـ `register`, `onRegistered`, `onUnregistered`.

تمت مواءمة Backend وSupabase مع FID: أضيفت API `register-fid` و`unregister-fid`، ويدعم المرسل حقل `fid` لسجلات التطبيق الجديد وحقل `token` لسجلات الإصدارات القديمة. تضيف Migration `0040_firebase_installation_ids.sql` العمود وRPCs المحمية وتعيد شكل RPC حجز الطابور مع `identifier_kind`، دون حذف سجلات تقدم اللاعب أو رموز الأجهزة القديمة.

### الفحوص التي أُعيد تشغيلها في بيئة العمل الحالية

- `node --check backend/src/engagement_routes.js`: ناجح.
- `node --check backend/src/push.js`: ناجح.
- `node --check scripts/validate_release.mjs`: ناجح.
- `node --test backend/test/push.test.js`: **6/6 ناجحة**، بما فيها اختبار إرسال FID باستخدام حقل `fid` واختبار استمرار الإرسال إلى الرمز القديم باستخدام `token`.
- `node scripts/validate_release.mjs`: ناجح؛ 10 عوالم، 1,000 مرحلة، 1,000/1,000 تقييم Backend، و43 ترحيلاً متسلسلاً.

### فحوص لم يمكن إعادة تشغيلها

لا توجد Flutter/Dart SDK في بيئة التحرير الحالية؛ لذلك لم أعد تشغيل `flutter analyze` أو `flutter test` بعد تصحيح الملف المرفوع. التعديلات عالجت البنود الواردة في السجل، لكن لا أسجل Analyze النهائي ناجحاً قبل تشغيله فعلياً في Codemagic أو بيئة Flutter. كذلك لم يتم تطبيق Migration `0040` على Supabase Staging، ولم يُختبر FID مع مشروع Firebase حي. يلزم تشغيل Flutter Analyze/Test وAndroid/Web build ثم اختبار 0039 و0040 على Staging قبل الإنتاج.

لم يتم تنفيذ أي commit أو push إلى GitHub.


### تحديث التحقق بعد مراجعة سجل Flutter Analyze المرفوع

- أصلح اختبار محاولات عدم الاتصال ليستخدم قاعدة Sembast داخل الذاكرة عبر `LocalGameDatabase.installInMemoryForTest()`؛ لم يعد يعتمد على استبدال SharedPreferences الذي لم يعد مخزن هذا النظام.
- شملت فحوص Node المستقلة بعد التعديل: `catalog_scale`, `engagement_routes`, `evaluate`, `push`, `tournament_rules`، وكانت النتيجة **44/44 ناجحة**.
- `npm --prefix backend run check`، `node --check admin/src/main.js`، `node --check scripts/validate_release.mjs` ومدقق الإصدار كلها ناجحة.
- سجل المستخدم يؤكد نجاح `flutter pub get` في Codemagic، ثم فشل التحليل قبل التصحيح. بيئة التحرير الحالية لا تحتوي Flutter/Dart؛ لذلك لم يُعد تشغيل `flutter analyze` أو `flutter test` هنا، ولا يُعلن نجاحهما. يلزم إعادة تشغيل Quality Gates في Codemagic للتحقق من زوال 23 ملاحظة السجل فعلياً.
- لم تُطبّق Migration `0040` على Supabase، ولم يُختبر FID مع Firebase حي. يلزم Staging وإعداد Firebase قبل الإرسال الفعلي.


## تصحيح تسلسل ترحيلات SQL — 27 ديسمبر 2026

أظهر سجل Codemagic وجود 43 ملف SQL مع رقم `0041` مكرر، بينما كان `scripts/validate_release.mjs` لا يزال يشترط 40 ترحيلاً حتى `0040`. عولج التعارض مع الحفاظ على ترحيلَي الاتصال الحاليين اللذين تعتمد إحداهما على الأخرى:

- بقي `0041_authenticated_game_rpcs.sql` بالرقم `0041`.
- بقي `0042_engagement_snapshot_rpc.sql` بالرقم `0042` لأنه يستخدم دالة ملكية اللاعب التي يقدمها `0041`.
- نُقل ترحيل تصحيح سجل التدقيق إلى `0043_admin_audit_level_content_ids.sql`، وتغير رقم التعليق التعريفي داخله إلى `0043`. محتوى الدالة هو `create or replace function` ولا يتضمن حذف بيانات أو تعديل تقدم اللاعبين.
- حدّث `scripts/validate_release.mjs` ليتحقق من العدد 43، ومن أسماء وترتيب `0041` و`0042` و`0043`، ومن تسلسل الأرقام من `0001` حتى `0043`.

يجب حذف المسار القديم `supabase/migrations/0041_admin_audit_level_content_ids.sql` من GitHub بعد رفع المسار الجديد؛ بقاء الملف القديم سيُبقي الرقم `0041` مكرراً. قبل تطبيق SQL على قاعدة قائمة، راجع سجل `supabase_migrations.schema_migrations` وتأكد أن `0041` و`0042` يطابقان الترحيلين المذكورين. لم يتم تطبيق أي ترحيل على Supabase ضمن هذا الإصلاح.


## إصلاحات تجربة اللعب وتجهيز حذف الحساب — 30 ديسمبر 2026

- محرك تركيب الصور ينتظر اكتمال 4/4 ثم يعرض «تأكيد الصورة والمتابعة»؛ لا يرسل نتيجة المرحلة تلقائياً عند وضع القطعة الأخيرة.
- حفظ حالة تطبيق التلميح الأول في حالة لوحة Jigsaw حتى لا يُعاد تطبيقه عند استئناف المرحلة.
- الواجهة تعرض تلميحاً واحداً فقط لكل مرحلة. التلميح الثاني ظاهر كميزة إعلان معطلة حتى إعداد AdMob والتحقق الموثوق من مشاهدة الإعلان؛ لم يتم تفعيل الإعلانات.
- إتاحة HintAssistant في نمط تركيب الصور أيضاً.
- فتح العوالم متسلسل: العالم التالي لا يفتح إلا بعد اكتمال كل مراحل العالم السابق. سجلات التقدم القديمة لا تُحذف ولا تعاد تهيئتها.
- نموذج «تسجيل الدخول أو إنشاء حساب» أعلى صفحة الحساب.
- إضافة شاشة سياسة خصوصية داخل التطبيق وصفحة ويب مستقلة `admin/privacy-policy.html`، مع إبقاء حقول المشغل وبريد الخصوصية وتاريخ النفاذ كمتطلبات يجب استكمالها قبل النشر.
- إضافة بدء حذف الحساب من داخل التطبيق مع OTP حديث، واستدعاء Edge Function الحالية. تنظيف ذاكرة الجهاز يشمل التقدم والمحفظة والمهام وجلسات المراحل والتلميحات ومحاولات الخطأ والشخصية المختارة وصندوق المحاولات الخاص بالحساب، مع إبقاء بيانات الضيف المستقلة.
- تحديث صفحة الحذف العامة لتكون قابلة للفهرسة وإضافة رابط سياسة الخصوصية، وإدراج الصفحتين في بناء Vite متعدد الصفحات.
- أضيفت اختبارات مصدرية لزر تأكيد الصورة، وعدم تكرار التلميح في لوحة الصور بعد الاستئناف، وتسلسل فتح العوالم، وعزل بيانات الضيف عن تنظيف الحساب.

### ما لم يتم التحقق منه بعد

- Flutter SDK غير متاح في بيئة التحرير الحالية؛ لم يتم تشغيل `flutter analyze` أو `flutter test` بعد هذه التغييرات. يلزم تشغيل Quality Gates في Codemagic على الفرع المدمج.
- لم يتم تنفيذ حذف فعلي على Supabase Staging، ولم يتم التأكد من نشر Edge Function `alabqari-account-deletion` أو تطبيق ترحيل الحذف على المشروع الفعلي.
- صفحات الخصوصية والحذف أضيفت للمصدر وبناء Vite، لكنها لم تُنشر على نطاق عام بعد.
- يجب استكمال الاسم القانوني للمشغل وبريد الخصوصية والدعم وتاريخ النفاذ، ثم تحديث Data safety وتحديد الجمهور العمري في Play Console.
- الإعلانات والتلميح الثاني والإشتراكات والمشتريات تبقى معطلة وغير جاهزة للإنتاج.
