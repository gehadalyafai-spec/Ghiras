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

### تجربة المكتبة العامة محليًا على Android (0.16)
شغّل الخادم المحلي في طرفية مستقلة من backend باستخدام npm run dev. وصّل هاتف Android عبر USB وفعّل USB debugging، ثم من جذر المشروع:
```powershell
.\Run-LocalCatalog.cmd
```
إذا كان هناك أكثر من جهاز Android، مرّر معرف الجهاز. السكربت يتحقق من الخادم ويستخدم adb reverse للمنفذ 8787 ويضبط سياسة الشبكة في manifest الخاص ببناء debug فقط، مع نسخة احتياطية. لا يفتح الخادم على الشبكة ولا يضع مفتاح الإدارة في التطبيق. اذهب إلى استكشف ثم مكتبة غراس العامة، وجرب البث والتنزيل. يبقى الخادم على الكمبيوتر واتصال USB مطلوبين للبث التجريبي. التنزيل المكتمل يعمل دون الاتصال. نسخ الإنتاج تتطلب HTTPS. تصفية المكتبة العامة تعمل على الصفحات المسترجعة فقط. لم تُنفذ اختبارات Flutter أو السكربت على الجهاز هنا.

### المكتبة العامة دون اتصال (0.17)
تُحفظ بيانات آخر صفحات مسترجعة (300 صوتية كحد أقصى لمدة 7 أيام). عند فقد الاتصال تظهر نسخة محفوظة مع تشغيل الصوتيات المنزلة فقط. تظل حقوق البث والتنزيل خاضعة للخادم. للتجهيز السحابي راجع backend/CLOUD-PREPARATION.md؛ لم يُنشر الخادم بعد.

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

### التحديث المجمع 0.23
لوحة إدارة موسعة للمتحدثين والسلاسل والتصنيفات وفحص ملفات التخزين دون حذفها. البحث العام يستخدم الخادم عند الاتصال؛ بعد فقد الاتصال يعمل البحث في النسخة المحفوظة، وزر تحديث يعيد الاتصال. حد البحث ثماني كلمات و120 حرفًا. لتجربة الواجهة الجديدة حدّث الخادم والتطبيق معًا. لا حاجة إلى ترحيل قاعدة البيانات لهذا الإصدار.

### التحديث 0.27
قبل تشغيل الخادم بعد التحديث، طبّق الترحيل المحلي 0003 من backend: `npx wrangler d1 migrations apply DB --local`. تحتوي المكتبة العامة على مختارات يحددها المدير وأدلة المجالات والمتحدثين والسلاسل، مرتبة حسب الدروس عند فتح سلسلة. لا تُظهر المختارات إلا التسجيلات المعتمدة والمتاحة، ولا تغير اختيارها حقوقها أو حالتها. تتطلب هذه الأدلة اتصالًا بالخادم؛ تبقى ذاكرة المكتبة السابقة والتنزيلات متاحة دون اتصال.

### استكمال الصوتيات العامة (0.33)
يحفظ غراس موضع الاستماع محليًا حتى 500 صوتية عامة، مفصولًا حسب عنوان الخادم. يعرض الموضع في المكتبة، وينقله إلى نسخة محلية جديدة عند تنزيلها. يمكن تجهيز سلسلة كاملة حتى 300 درس من الخادم عند تحديد السلسلة والمتحدث، أو تشغيل الدروس المعروضة فقط. لا حسابات أو مزامنة سحابية لسجل الاستماع.

### الرفع المجزأ والأداء (0.33)
يدعم رفع ملف منفرد حتى 200 MiB بأجزاء 8 MiB مع متابعة الأجزاء المؤكدة أثناء الجلسة، وتبقى الدفعات الجماعية على حد 25 MiB لكل ملف. قائمة الصوتيات تستخدم بناءً كسولًا للعناصر وتعرض تقدم الاستماع. لا ترحيل جديد بعد 0004. البحث النصي الحالي لا يزال دون FTS؛ يلزم اختبار الحمل على السحابة.

### المفضلة العامة وسجل الاستماع (0.36)
صفحتان في المكتبة العامة، حتى 500 مفضلة و200 تسجيل حديث، محفوظة على الجهاز فقط ومفصولة حسب الخادم. قبل بث تسجيل محفوظ يعاد التحقق من إتاحته؛ النسخ المنزلة تعمل محليًا. يمكن مسح السجل دون حذف التنزيلات أو المفضلة أو تقدم الاستماع. طبّق 0005 محليًا قبل تشغيل الخادم؛ يضيف فهرس FTS5 وأولوية المختارات. لا يوجد نشر سحابي تلقائي.

### الربط السحابي 0.39
أصبح للخادم العام مدخل مستقل يرفض جميع مسارات الإدارة، وللإدارة مدخل خاص يتحقق من توقيع Cloudflare Access بالإضافة إلى مفتاح الإدارة. راجع backend/CLOUD-PREPARATION.md لتوليد ملفات الإعداد المحلية وربط D1 وR2 الفعليين. لا ينشر السكربت أي شيء تلقائيًا.

بعد نشر الخادم العام فعليًا: `Run-CloudCatalog.cmd https://ACTUAL-WORKER-HOST` يختبر عنوان HTTPS ويشغّل نسخة Android بوضع release دون adb reverse. بعد تثبيت التطبيق يمكن فصل USB وإعادة فتحه. لا يتضمن التطبيق مفاتيح الإدارة.

### Android media controls (0.40.1)
Run-CloudCatalog and Android launch scripts that call Enable-AndroidAudio prepare a dedicated monochrome notification icon and resource-shrinker keep rules. Media notification channel ID is unchanged to respect existing Android settings. The foreground service stays active during a pause to support background resume; closing the mini-player still explicitly stops and disposes the player. No new notification permission prompt or dependency. If media controls are missing, while audio is playing check Android app notification settings and run `adb shell dumpsys media_session`, `adb shell dumpsys activity services org.ghiras.ghiras`, and `adb logcat -d -t 1500` (filter for AudioService, AndroidRuntime, NotificationService, Ghiras/media). Verify the active session, foreground service and notification separately. Do not uninstall or clear app data to diagnose. Actual Android release behavior must be tested on a device.
