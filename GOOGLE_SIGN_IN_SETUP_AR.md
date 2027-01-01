# إعداد تسجيل الدخول باستخدام Google — العبقري الصغير

تم تجهيز التطبيق لتسجيل الدخول بطريقتين حسب المنصة:

- **Android:** نافذة اختيار حساب Google الأصلية على الجهاز باستخدام `google_sign_in`، ثم إرسال هوية Google إلى Supabase Auth.
- **Web:** تسجيل الدخول عبر صفحة Google باستخدام OAuth من Supabase.

لا يحتاج التطبيق إلى Firebase Authentication أو Firebase Messaging أو خادم Node.js.

## 1. إنشاء OAuth credentials في Google Cloud

افتح [Google Cloud Console — Credentials](https://console.cloud.google.com/apis/credentials) واختر مشروع Google Cloud الخاص بالتطبيق.

أنشئ OAuth Client ID من نوع **Web application**. احتفظ بـ:
- Web Client ID، وينتهي غالباً بـ `.apps.googleusercontent.com`.
- Web Client Secret. لا تضع هذا السر في التطبيق أو GitHub أو Codemagic.

في إعداد Web client، أضف عنوان callback الذي يعرضه مشروع Supabase في صفحة Google Provider ضمن **Authorized redirect URIs**. غالباً يكون بالشكل:

```text
https://<SUPABASE_PROJECT_REF>.supabase.co/auth/v1/callback
```

أضف أيضاً نطاق موقع نسخة الويب ضمن **Authorized JavaScript origins**، مثل:

```text
https://your-game-domain.example
```

أنشئ OAuth Client ID آخر من نوع **Android**:
- Package name: `com.alabqari.alabqari`
- SHA-1: بصمة شهادة التوقيع التي ستُثبّت بها نسخة التطبيق.

أضف SHA-1 لشهادة الإصدار الموجودة في Codemagic (`little_genius_upload_key`). أضف بصمة debug أيضاً عند اختبار APK الموقّع بمفتاح debug، وأضف بصمة **Google Play App Signing** إذا كنت توزّع التطبيق من Google Play.

لا تغيّر اسم الحزمة؛ يجب أن يطابق `applicationId` الحالي.

## 2. تفعيل Google في Supabase الحالي

من لوحة مشروع Supabase الحالي:

1. افتح **Authentication → Providers → Google**.
2. فعّل Google Provider.
3. ضع Web Client ID أولاً، ثم Android Client ID بعد فاصلة، في حقل Client IDs.
4. ضع Web Client Secret في حقل Client Secret.
5. احفظ الإعدادات.

لا تنشئ مشروع Supabase جديداً. ولا تضع Client Secret داخل Flutter؛ يبقى في إعدادات Supabase فقط.

## 3. إعداد Codemagic

في Environment Variable Group باسم `ALABQARI_SUPABASE` أضف المتغير التالي:

| Variable | Value |
|---|---|
| `GOOGLE_WEB_CLIENT_ID` | Web OAuth Client ID من Google Cloud |

المتغير عام وليس سراً، ويُمرّر إلى Android build بواسطة `--dart-define`. تأكد أن متغيرات Supabase الموجودة في المجموعة لم تتغير.

## 4. إعداد تسجيل الدخول للويب

في Supabase افتح **Authentication → URL Configuration**:
- اجعل Site URL هو عنوان نسخة الويب الفعلي.
- أضف عنوان الويب إلى Redirect URLs المسموح بها.
- يجب أن يطابق نطاق الويب العنوان المسجل في Google Cloud.

## 5. طريقة عمل ربط تقدم اللاعب

بعد نجاح Google sign-in، يستقبل التطبيق حدث تسجيل الدخول من Supabase، ثم ينفذ مسار الحساب الحالي:
- يربط هوية Supabase بملف اللاعب.
- يحافظ على بيانات الضيف المحفوظة محلياً.
- يرسل تقدم الضيف المعلّق إلى الحساب عند توفر الاتصال.
- يعرض تقدم الحساب من السحابة مع الاحتفاظ بنسخة محلية عند انقطاع الإنترنت.

إلغاء نافذة اختيار حساب Google لا يسجل خروج اللاعب من الضيف ولا يمسح تقدمه.

تسجيل الدخول بالبريد ورمز OTP متاح أيضاً من شاشة الحساب؛ لا يحل Google محله بل يبقى خياراً موازياً. بعد إرسال رمز البريد، يمكن للمستخدم اختيار Google من الشاشة نفسها دون إدخال الرمز.

إذا استخدم المستخدم Google بالبريد نفسه الذي بدأ به التسجيل عبر OTP، يستطيع Supabase ربط الهوية المؤكدة بالحساب نفسه تلقائياً. على Android يفحص التطبيق البريد الذي اختاره المستخدم قبل إنشاء جلسة Supabase. وعلى Web يفحص التطبيق البريد بعد عودة OAuth وقبل تحميل ملف اللاعب، وينهي الجلسة ويعرض رسالة إذا كان مختلفاً عن البريد المكتوب. البريد المختلف يُعامل كحساب مستقل ولا يدمج التطبيق تقدم حسابين مختلفين بصمت. يبقى تحقق البريد المنفصل ضمن إجراء **حذف الحساب** لحماية هذا الإجراء الحساس.

## 6. إعادة البناء

بعد حفظ الإعدادات، شغّل Workflow `alabqari-complete-build` على الفرع `main`. اختبر APK إصدار release الموقّع بالمفتاح الذي أُضيفت بصمته إلى Google Cloud، ثم اختبر تسجيل الدخول على نسخة الويب المنشورة.
