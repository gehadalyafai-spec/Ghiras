# غِراس | Ghiras

مكتبة صوتية دعوية وتذكيرية مجانية، بلا إعلانات أو موسيقى.

> نغرس في القلوب ما يبقى أثره.

## المبادئ
- جودة المحتوى قبل كثرته.
- لا إعلانات أو موسيقى أو اشتراكات مدفوعة للمستمعين.
- لا نشر دون مراجعة المحتوى وإذن مناسب من صاحبه، مع حفظ المصدر وحقوق التنزيل.
- الخصوصية أولاً: لا حساب إلزامي ولا تتبع إعلاني.
- Flutter للتطبيق، وCloudflare R2/D1 وWorkers للبنية السحابية لاحقاً.

## النسخة المحلية
واجهة عربية متجاوبة، اختيار ملفات صوتية من الجهاز، بحث محلي، مفضلة أثناء الجلسة، مشغل مع تحكم في الموضع والسرعة. لا توجد حلقات منشورة أو اتصال سحابي أو حفظ دائم للمكتبة بعد.

### تشغيل Windows
يتطلب Flutter stable حديثاً وVisual Studio مع Desktop development with C++.
من جذر المستودع شغّل:
```bat
Run-Desktop.cmd
```
ينشئ Setup-Project.cmd مجلدات المنصات الأصلية باستخدام Flutter المثبت محلياً إذا كانت غائبة، دون استبدال ملفات التطبيق، ثم يسترجع التبعيات.

### حل مشكلة Windows SDK (C5205 / C2220)
إذا ظهر الخطأ في cppwinrt/winrt/base.h مع SDK 10.0.18362.0، ثبّت Windows 11 SDK 10.0.26100.0 (أو 10.0.22621.0) من Visual Studio Installer > Modify > Individual components. لا حاجة لتغيير نظام التشغيل أو تعطيل تحذيرات C++.
بعد التثبيت نفّذ:
```powershell
flutter clean
.\Run-Desktop.cmd
```
يفحص Run-Desktop.cmd الآن وجود رؤوس SDK ويوقف البناء مبكراً إذا كان أحدث SDK مكتشف هو 18362 أو أقدم. الفحص تشخيصي ولا يثبت SDK ولا يغيّر ملفات النظام. إذا استمر الخطأ، أرسل flutter doctor -v ومسار SDK في سجل البناء.
[Microsoft SDK downloads](https://learn.microsoft.com/en-us/windows/apps/windows-sdk/downloads)

### Android — المنصة الأساسية
غراس تطبيق Mobile First: Android وiOS للمستمع، وWindows للتطوير والاختبار، والويب مؤجل.
فعّل USB debugging على هاتف Android ووصل الهاتف، أو شغّل محاكياً.
```powershell
flutter devices
.\Run-Android.cmd DEVICE_ID
```
استبدل DEVICE_ID بالمعرّف الفعلي من flutter devices. لا يشغّل السكربت Windows.
إذا تعطل تشغيل ملف محلي، جرّب MP3 عادي معروف السلامة وأرسل أسطر [Ghiras/audio] من الطرفية. مهلة تجهيز الملف 15 ثانية لكل عملية، وتظهر إعادة المحاولة بدلاً من التحميل بلا نهاية. هذه معالجة تشخيصية وليست إثباتاً لحل عطل المشغل الأصلي.

### توافق Android (0.3.1)
تم تحديث file_picker إلى 11.0.3 وتعديل استدعاء API إلى FilePicker.pickFiles() لمعالجة تعارض compileSdk 34 مع flutter_plugin_android_lifecycle الذي يتطلب API 36 أو أحدث. لا تعدّل ملفات Pub Cache أو تخفض إصدار lifecycle. بعد السحب شغّل flutter pub get ثم flutter analyze ثم flutter run -d <device-id>. إن استمر الخطأ أرسل سجل البناء وملف android/settings.gradle.kts (أو settings.gradle) لتشخيص إصدار AGP المحلي. تحذير SDK XML منفصل عن خطأ AAR.

### الاختبارات
```bat
Check-Project.cmd
```
يجب اختبار التوافق والبناء محلياً؛ لم تُشغّل اختبارات Flutter في بيئة GitHub connector. لا توجد GitHub Actions تلقائية.

### الخطة
راجع docs/ROADMAP.md. مخطط D1 الأولي في backend/migrations؛ غير منشور. لا ترفع مفاتيح الخدمات أو ملفات الصوت إلى Git. الاسم والهوية البصرية ومعرّف الحزمة org.ghiras.ghiras مبدئية قبل النشر.
