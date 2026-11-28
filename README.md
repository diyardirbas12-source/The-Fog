# THE FOG Ω — آخر أثر لها

لعبة رعب نفسي قصيرة ثلاثية الأبعاد لمنصة Android، مبنية باستخدام Godot 4.3 وGDScript.

## الأصول ثلاثية الأبعاد
يستورد سير البناء تلقائياً نماذج GLB مجانية بترخيص CC0 1.0 من Tevy:
- Casual Walker LOD1: شخصية بشرية rigged مع حركات idle / walk / wave / look_around.
- Two-Storey Wooden House LOD1: منزل ريفي مفصل.
- Norway Spruce LOD2: أشجار صنوبر.
- Spooky Dead Tree LOD2: أشجار ميتة ملائمة لأجواء الرعب.

تُحمّل النماذج أثناء GitHub Actions إلى `godot/assets/`، ثم يستوردها Godot قبل فحص المشهد وتصدير APK. ملفات GLB غير مضمنة في Git لتقليل حجم المستودع. يتم التحقق من ترويسة GLB وحساب SHA-256 في كل بناء. الأصول من Tevy مرخصة CC0 1.0.

## البناء
1. افتح تبويب Actions في المستودع.
2. شغّل workflow باسم **Build The Fog Godot Android APK** أو ادفع تعديلاً إلى مجلد `godot/`.
3. انتظر نجاح استيراد Godot وفحص المشهد والتصدير.
4. نزّل Artifact باسم `The-Fog-Android-APK`.

## ملاحظات فنية
- Godot 4.3، Android، GL Compatibility renderer.
- تستخدم الشخصيات LOD1 والأشجار LOD2 لتقليل الحمل على الهواتف.
- إذا لم تُحمّل الأصول، يحتفظ الكود بمسارات بديلة procedural.
- نجاح CI لا يثبت الأداء أو سلامة التشغيل على كل هاتف؛ يلزم اختبار APK على جهاز فعلي.
- ملف APK الناتج من إعدادات debug ليس إصدار متجر نهائياً.

## روابط الأصول
- https://tevy.dev/models/casual-walker
- https://tevy.dev/models/village-house
- https://tevy.dev/models/norway-spruce
- https://tevy.dev/models/spooky-tree
- https://tevy.dev/docs
