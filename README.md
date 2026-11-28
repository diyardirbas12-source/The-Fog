# THE FOG: آخر أثر لها

مشروع لعبة رعب نفسي وبقاء قصيرة ثلاثية الأبعاد لمنصة Android، مبني على Unity.

## الحالة الحالية
نقطة انطلاق تقنية (prototype scaffold)، وليست لعبة نهائية. تتضمن ملفات تحكم أولية ومولّد قرية داخل Unity. المشهد والرسومات الحالية بدائية؛ يلزم إضافة أصول ثلاثية الأبعاد وصوتيات وتحريك واختبار قبل الإصدار.

## المتطلبات
- Unity 6 (6000.0.30f1)
- Android Build Support مع SDK/NDK وOpenJDK

افتح المشروع في Unity، ثم اختر THE FOG > Generate Prototype Village لإنشاء مشهد القرية، وافتح Assets/Scenes/Village.unity.

## بناء APK عبر GitHub Actions
يتطلب البناء السحابي رخصة Unity صالحة وإضافة أسرار المستودع: UNITY_LICENSE وUNITY_EMAIL وUNITY_PASSWORD. بعد ذلك شغّل workflow باسم Build Android APK من تبويب Actions. سيُرفع ملف APK كـ artifact إذا نجح البناء.

## تنبيه
لا يحتوي المستودع حالياً على أصول تجارية أو APK جاهز. لا يُعدّ البناء ناجحاً إلا بعد نجاح سير العمل وظهور artifact فعلي.