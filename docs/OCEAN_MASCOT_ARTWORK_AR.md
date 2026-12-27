# أصول شخصيات مغامرة المحيط — ALABQARI

أضيفت مجموعة صور PNG شفافة عالية الدقة (512×512) لشخصيات واجهة المتجر وخريطة العوالم. الصور رسومات كرتونية مولدة بأسلوب ثلاثي الأبعاد، وليست ملفات نماذج ثلاثية الأبعاد قابلة للدوران أو التحريك.

## الأصول

| الشخصية | ملف الصورة | مفتاح المتجر |
|---|---|---|
| الأخطبوط الصغير | `app/assets/images/mascots/octopus.png` | `ocean_octopus` |
| السلحفاة المستكشفة | `app/assets/images/mascots/turtle.png` | `ocean_turtle` |
| الثعلب المغامر | `app/assets/images/mascots/fox_ocean.png` | `fox_avatar` |
| البومة العالمة | `app/assets/images/mascots/owl_ocean.png` | `owl_avatar` |
| الروبوت الذكي | `app/assets/images/mascots/robot_ocean.png` | `robot_avatar` |
| الحوت القرصان | `app/assets/images/mascots/pirate_whale.png` | `ocean_whale_pirate` |
| تنين المحيط | `app/assets/images/mascots/sea_dragon.png` | `ocean_dragon` |
| العنقاء الأسطورية | `app/assets/images/mascots/phoenix.png` | `ocean_phoenix` |

## الربط داخل التطبيق

- `app/lib/core/mascot_catalog.dart` هو مصدر ربط موحد بين المفاتيح ومسارات الأصول.
- شاشة المتجر وصفحة الحساب ومركز التفاعل وخريطة العوالم تستخدم نفس المجموعة. تعرض شاشة المتجر ومركز التفاعل نافذة معاينة عند لمس العنصر.
- مفاتيح الشخصيات القديمة مثل `bird_avatar` و`fox` و`owl` و`robot` ما زالت مدعومة للمحافظة على ملفات اللاعبين القديمة.
- مجلد `assets/images/mascots/` مشمول في `pubspec.yaml`، لذلك لا يلزم تعديل قائمة الأصول عند إضافة صور إلى هذا المجلد.

## الحدود المعروفة

هذه الصور معاينات ثنائية الأبعاد ذات مظهر مجسم. لا تتضمن هذه الحزمة ملفات GLB/FBX أو هيكل عظام أو حركة ثلاثية الأبعاد أو عارض 3D تفاعلي. لا ينبغي وصف النماذج بأنها مجسمات 3D حقيقية قبل بناء هذه الأصول وإضافة عارض مناسب واختباره على Android والويب.


## معاينة مجسمات 3D

أضيفت نماذج GLB للشخصيات والعناصر في `app/assets/models/mascots/`، وتظهر في نافذة المعاينة الدوارة داخل المتجر. راجع `docs/OCEAN_MASCOT_3D_MODELS_AR.md` لقائمة النماذج وحدودها ومتطلبات المنصات.
