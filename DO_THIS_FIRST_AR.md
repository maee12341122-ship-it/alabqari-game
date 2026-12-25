# ابدأ من هنا — تسليم AL ABQARI المجمّع

هذه الحزمة تجمع توسعة المحتوى إلى 1,000 مرحلة، وإصلاحات المزامنة، والبطولات متعددة الجولات، ولوحة الإدارة والتوثيق في دفعة واحدة. ارفع **محتويات ZIP كاملة** إلى جذر المستودع؛ لا تفككها إلى دفعات منفصلة.

## 1) الرفع إلى GitHub من الهاتف

1. نزّل ZIP واستخرج محتوياته على جهازك/مدير الملفات.
2. افتح مستودع `maee12341122-ship-it/alabqari-game` على GitHub.
3. ارفع المجلدات والملفات الموجودة داخل `alabqari-game-main` إلى جذر المستودع، مع الحفاظ على مساراتها. وافق على استبدال الملفات ذات المسارات المتطابقة.
4. تأكد أن `codemagic.yaml` و`README.md` و`app/` و`backend/` و`admin/` و`supabase/` تظهر مباشرة في جذر المستودع.

## 2) قاعدة بيانات Supabase

النسخة الموجودة في GitHub قبل هذه الحزمة كانت عند migration `0022_vocabulary_world_levels.sql`.

- إذا كانت قاعدة البيانات لديك مطبقة حتى `0022`، نفّذ بالترتيب:
  1. `supabase/migrations/0023_complete_1000_level_catalog.sql`
  2. `supabase/migrations/0024_multi_round_tournaments.sql`
  3. `supabase/migrations/0025_admin_player_controls.sql`
- إذا كانت قاعدة جديدة، طبّق جميع migrations من `0001` إلى `0025` بالترتيب.
- لا تعِد تنفيذ migration سبق تطبيقها بنجاح. احتفظ بنسخة احتياطية قبل الترحيل، واختبر على Staging أولاً.
- تحقق بعد التنفيذ من وجود 10 عوالم و1,000 مرحلة، ومن وجود جداول `tournaments`, `tournament_rounds`, `tournament_participants`, `tournament_round_entries`، ووظيفة `admin_set_player_active`.

## 3) Codemagic

1. افتح Codemagic واختر المستودع وملف `codemagic.yaml`.
2. شغّل Workflow `alabqari-complete-build`.
3. راجع نتائج: validator، Backend checks/tests، Admin build، Flutter analyze/tests، Android APK، Flutter Web. سيُبنى AAB فقط عند وجود Keystore دائم.
4. عند فشل البناء، أرسل أول سجل خطوة فاشلة كاملاً؛ لا تغيّر Flutter/Gradle/Java عشوائياً.

## 4) إعدادات الخدمات

- مفاتيح العميل: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `API_BASE_URL`، مع `VITE_SUPABASE_URL` و`VITE_SUPABASE_PUBLISHABLE_KEY` و`VITE_API_BASE_URL` للوحة Admin؛ الأخير هو رابط API المنشور ويجب أن يكون HTTPS.
- Backend فقط: `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `CORS_ORIGINS`. لا تضع Service Role في Flutter أو المتصفح أو GitHub.
- وضع الضيف والمحتوى المحلي يعملان دون مفاتيح الخدمات، لكن الحساب السحابي والبطولات والمزامنة تتطلب Backend وSupabase منشورين فعلياً.

## 5) ما الذي اكتمل في المصدر؟

- عشرة عوالم، مئة مرحلة لكل عالم، بإجمالي 1,000 مرحلة.
- عشرة محركات محتوى مع تقييم خادمي للمحركات المدعومة.
- حفظ تقدم Offline ومزامنة idempotent حتى 1,000 سجل دون استيراد عملات الضيف.
- مهام يومية وأسبوعية، تحدٍ يومي، متجر تجميلي افتراضي، أصدقاء ولوحة متصدرين، وبطولات متعددة الجولات مع إدارة من Admin.

## 6) ما الذي لا يزال يتطلب إعداداً أو اختباراً خارجياً؟

- نجاح Flutter analyzer/tests وبناء APK/AAB/Web وVite Admin على Codemagic.
- تنفيذ SQL على Supabase Staging واختبار RLS والبطولات وتسجيل الحسابات فعلياً.
- Keystore دائم وGoogle Play Console وسياسة الخصوصية والشروط وبيانات الدعم.
- Google Play Billing والاشتراكات والإعلانات الإنتاجية: **تبقى مغلقة** حتى إضافة حسابات المزود والتحقق الخادمي واختبارات Sandbox/SSV والامتثال.

راجع `RELEASE_STATUS.md` و`docs/FINAL_COMPLETION_PLAN_AR.md` قبل النشر العام.
