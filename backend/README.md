# غراس — خادم الكتالوج (تطوير محلي فقط)
هذه نسخة أولية غير منشورة. لا حساب Cloudflare مطلوب للتجربة المحلية. Node.js حديث وnpm مطلوبان.
من backend:
```powershell
npm install
npx wrangler d1 migrations apply DB --local
npm run dev
```
انسخ .dev.vars.example إلى .dev.vars، وضع قيمة عشوائية طويلة (32 حرفًا على الأقل) لمفتاح ADMIN_TOKEN. لا ترفعها إلى Git. افتح http://localhost:8787/admin.
لرفع تسجيل تملك حق استعماله إلى محاكاة R2:
```powershell
npx wrangler r2 object put ghiras-local-audio/audio/episode-1.mp3 --file "D:\Audio\episode-1.mp3" --local
```
أدخل مفتاح audio/episode-1.mp3 في اللوحة؛ احفظ مسودة، سجل مرجع الإذن والمراجعة، ثم انشر. لا تُرفع الملفات من اللوحة نفسها في هذه النسخة. سحب النشر يوقف الطلبات الجديدة ولا يمحو النسخ المحفوظة سابقًا.
الاختبارات: npm test (Node test runner، محاكاة bindings؛ ليست اختبارات Cloudflare فعلية).
API: GET /v1/episodes?page=1، GET/HEAD /v1/audio/:id، GET/HEAD /v1/download/:id للتنزيل المصرح به. التنزيل الممنوع يعني لا رابط تنزيل رسمي وليس DRM؛ البث لا يمنع نسخ البيانات تقنيًا.
لا تنشر wrangler.jsonc الحالي: UUID محلي وهمي، workers_dev مغلق، لا نطاق إنتاج. قبل الإنتاج يلزم إنشاء D1/R2 وإعداد HTTPS وCloudflare Access أو حماية إدارية مكافئة، وضبط حدود الطلبات والتكاليف، ومراجعة الحقوق واختبارات التكامل. لا تخزن مفتاح الإدارة داخل Flutter. لا ترسل بيانات الحقوق الخاصة للمستمعين.
