# هوية أيقونة العبقري — المصدر والبناء

## ملف المصدر المعتمد

ملف الرسم الرسمي للأيقونة هو:

`app/assets/images/brand/little_genius_icon.svg`

لا تعدّل ملفات PNG المولّدة يدوياً ولا تجعلها مصدراً بديلاً؛ ملفات PNG الحالية في المستودع قديمة مقارنة بملف SVG المعتمد.

## التوليد

يشغّل `app/tool/bootstrap_platforms.sh` سكربت `app/tool/generate_brand_icons.py` قبل بناء Android وWeb. السكربت يعيد توليد كل هذه الملفات من SVG نفسه:

- `assets/images/brand/app_icon.png` لاستخدام Flutter.
- أيقونات Android الخمس من `mipmap-mdpi` إلى `mipmap-xxxhdpi`.
- `play_store_icon_512.png` و`app_store_icon_512.png`.
- أيقونات Web/PWA القياسية وmaskable.

بعدها ينسخ Bootstrap ملفات Android وWeb المولّدة إلى مسارات المنصات، لذا يجب تشغيله قبل أي بناء محلي أو في Codemagic.

## الحركة

أيقونة Launcher في Android وGoogle Play صورة ثابتة بحسب طريقة عرض النظام. الحركة الخفيفة موجودة على شاشة الترحيب داخل التطبيق، وتحترم خيار **تقليل الحركة** وإعداد إمكانية الوصول في الجهاز.

## فحص قبل النشر

بعد البناء، تحقق من أن أيقونة التطبيق المثبتة وأيقونة Play Store تستخدمان نفس المصدر. ملف `play_store_icon_512.png` يظهر ضمن artifacts في Codemagic لرفعه إلى صفحة المتجر عند تحديث الرسومات.
