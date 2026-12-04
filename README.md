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
واجهة عربية للجوال، مكتبة ومفضلة وفوائد محفوظة محليًا، بحث وتصنيفات ومتحدثون، مشغل صوتي ووضع الخلوة. تشغيل الخلفية اختياري وتجريبي. الكتالوج العام يعمل فقط عند توفير عنوان خادم HTTPS موثوق، ولا توجد حلقات منشورة أو خدمة سحابية مفعلة حاليًا.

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

### توافق Android (0.3.2)
يعتمد المشروع file_picker 13.4.1 بدلاً من سلسلة 11 التي تحتوي على خلل معروف في تسجيل المكوّن Android تحت AGP 9 مع تعطيل built-in Kotlin. راجع https://github.com/vicajilau/flutter_file_picker/issues/2200 .
تمت مواءمة API الجديدة: pickFiles ترجع قائمة مباشرة، والإلغاء يرجع قائمة فارغة، واستيراد الصوت يستخدم readAsByteStream حتى لا يعتمد على مسار محلي من مزود الملفات أو تحميل الحلقة كاملة في الذاكرة.
بعد السحب شغّل flutter clean ثم flutter pub get ثم flutter analyze ثم flutter test ثم flutter run. لا تعدّل GeneratedPluginRegistrant.java أو Pub Cache يدوياً. إذا استمر الخطأ أرسل السجل و android/settings.gradle.kts و android/gradle.properties. لم يُختبر البناء في بيئة الموصل.

### تجربة تشغيل الخلفية على Android (0.7)
على Windows، وصّل هاتف Android ثم نفّذ:
```powershell
.\Run-Mobile.cmd
```
يُجهز مجلدات المنصات إذا غابت، ثم يعدّل AndroidManifest.xml لتسجيل خدمة تشغيل الوسائط ويحفظ نسخة من الملف الأصلي. يتوقف إذا اكتشف MainActivity مخصصة بدل استبدالها. الخيار GHIRAS_BACKGROUND_AUDIO=true يفعّل جلسة الوسائط، وflutter run دون الخيار يبقي المشغل العادي. للعودة إلى manifest الأصلي انسخ AndroidManifest.xml.ghiras-backup إلى AndroidManifest.xml داخل android/app/src/main ثم شغّل flutter run دون الخيار. لا تحذف بيانات التطبيق.
على iOS أضف audio إلى UIBackgroundModes في ios/Runner/Info.plist ثم استخدم الخيار نفسه على Mac. لا يزال اختبار iOS الفعلي مطلوبًا.
راجع docs/RELEASE-0.7.md. لم تُشغّل اختبارات Flutter أو خدمة الخلفية في بيئة الموصل.

### المكتبة العامة (0.8)
راجع backend/README.md لتجربة الخادم واللوحة محليًا. التطبيق لا يتصل بخادم افتراضي. بعد تجهيز خادم HTTPS موثوق يمكن تمرير عنوانه أثناء البناء:
```powershell
flutter run --dart-define=GHIRAS_CATALOG_URL=https://YOUR-CATALOG-HOST
```
استبدل العنوان بعنوان حقيقي تملكه. يدعم العميل استعراض الكتالوج والبث في المشغل نفسه. يدعم 0.9 تنزيل الصوتيات المصرح بها إلى المكتبة المحلية؛ المفضلة والفوائد واستكمال الاستماع تعمل مع النسخة المنزلة. حفظ بيانات الحلقات المبثوثة فقط لم ينفذ بعد. لا تضع رمز الإدارة في التطبيق.

### الخط العربي (0.13)
لتضمين خط تجوال الأصلي من Google Fonts، نفّذ على Windows مرة واحدة قبل البناء:
```powershell
.\Setup-Fonts.cmd
```
يتحقق السكربت من بصمة Git لكل ملف ورخصته من نسخة مصدر ثابتة. لا يُحمّل التطبيق الخط أثناء الاستخدام، ولا يتطلب الإنترنت بعد البناء. دون تشغيل السكربت يستخدم التطبيق خط النظام. لا تُرفع ملفات الخط المحلية تلقائيًا إلى المستودع.

### الاختبارات
```bat
Check-Project.cmd
```
يجب اختبار التوافق والبناء محلياً؛ لم تُشغّل اختبارات Flutter في بيئة GitHub connector. لا توجد GitHub Actions تلقائية.

### الخطة
راجع docs/ROADMAP.md. مخطط D1 الأولي في backend/migrations؛ غير منشور. لا ترفع مفاتيح الخدمات أو ملفات الصوت إلى Git. الاسم والهوية البصرية ومعرّف الحزمة org.ghiras.ghiras مبدئية قبل النشر.
