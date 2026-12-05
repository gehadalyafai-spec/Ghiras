import {studioStyle} from './studio_style.mjs';
import {bulkHelperScript} from './bulk_import.mjs';
import {bulkAdminScript} from './bulk_admin_script.mjs';
import {directoryAdminScript} from './directory_admin_script.mjs';
import {coverAdminScript} from './cover_admin_script.mjs';
import {multipartAdminScript} from './multipart_admin_script.mjs';
export const adminHtml = '<!doctype html>'+
`<html lang="ar" dir="rtl"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>غراس | إدارة المكتبة</title>
<style>
:root{color-scheme:light;--ink:#173d32;--muted:#63776b;--gold:#dbc58f;--paper:#f8f6ef}*{box-sizing:border-box}body{margin:0;background:var(--paper);color:var(--ink);font:16px system-ui}header{background:var(--ink);color:white;padding:24px max(20px,calc((100vw - 1140px)/2))}h1,h2,p{margin:0 0 12px}header p{color:#d2e1d6}main{max-width:1180px;margin:auto;padding:20px}section{background:white;border:1px solid #e1e5dc;border-radius:18px;padding:20px;margin:0 0 16px}.stats,.fields{display:grid;grid-template-columns:repeat(auto-fit,minmax(175px,1fr));gap:12px}.stat{background:#e8eee5;padding:16px;border-radius:14px}.stat strong{display:block;font-size:28px}label{display:block;margin:9px 0;color:var(--ink)}input:not([type=checkbox]),textarea,select{width:100%;padding:10px;border:1px solid #b9c9bf;border-radius:9px;background:white;font:inherit;color:var(--ink)}textarea{min-height:80px}button{border:0;border-radius:9px;padding:10px 16px;background:var(--ink);color:white;font:inherit;cursor:pointer}button:disabled{opacity:.5;cursor:default}button.alt{background:#e1e9dc;color:var(--ink)}.toolbar{display:flex;flex-wrap:wrap;gap:8px;align-items:center}.toolbar>*{flex:1;min-width:110px}.muted,small{color:var(--muted)}article{border-top:1px solid #e2e6de;padding:14px 0;display:flex;align-items:center;gap:10px;flex-wrap:wrap}article .summary{flex:1;min-width:180px}article p{margin:5px 0;font-size:13px}#message{white-space:pre-wrap;min-height:22px}progress{width:100%}.checks{background:#f3f6f0;padding:12px;border-radius:12px;margin:12px 0}.columns{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:16px;align-items:start}@media(max-width:800px){.columns{grid-template-columns:1fr}}[hidden]{display:none!important}audio{width:100%;margin:10px 0}.review-alert{color:#8a3628;background:#fff3e9;padding:8px;border-radius:8px;overflow-wrap:anywhere}.file-panel{background:#f3f6f0;padding:14px;border-radius:14px}.field-note{font-size:13px;color:var(--muted)}#formMessage{white-space:pre-wrap;overflow-wrap:anywhere}button:focus-visible,input:focus-visible,select:focus-visible,textarea:focus-visible{outline:3px solid #bda15e;outline-offset:2px}
.workspace{display:grid;grid-template-columns:200px minmax(0,1fr);gap:20px;align-items:start}.side{position:sticky;top:16px;background:#173d32;border-radius:18px;padding:14px;color:white;display:grid;gap:8px}.side button{background:transparent;text-align:start;color:#d8e8de}.side button[aria-current=true]{background:#dbe7d8;color:#173d32;font-weight:bold}.workspace-content{min-width:0}.workspace-content .columns{display:block}main{max-width:1460px}.section-head{display:flex;align-items:center;justify-content:space-between;gap:10px;margin-bottom:10px}.side strong{padding:8px}.side small{color:#dbc58f;padding:8px}@media(max-width:850px){.workspace{grid-template-columns:1fr}.side{position:static;display:flex;flex-wrap:wrap}.side strong,.side small{width:100%}.side button{flex:1;min-width:120px}} 
/* Calm, task-first editor */
header{padding:16px max(20px,calc((100vw - 1320px)/2))}header h1{font-size:23px}header p{font-size:14px;margin:0}main{max-width:1380px}.workspace{grid-template-columns:208px minmax(0,1fr)}.stats{grid-template-columns:repeat(auto-fit,minmax(115px,1fr));gap:8px}.stat{padding:10px;font-size:12px}.stat strong{font-size:21px}.editor-block,.file-panel{border:1px solid #e1e5dc;background:#fff;border-radius:14px;padding:20px;margin-bottom:16px}.file-panel{background:#f1f5ed}.editor-block h3,.file-panel h3{font-size:17px;margin:0 0 12px}.editor-grid{display:grid;grid-template-columns:1fr 1fr;gap:12px}.duration-box{margin-top:12px;padding:12px;background:white;border-radius:10px}.duration-display{font-size:19px;font-weight:600;margin:8px 0}.duration-fields{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px}details{margin-top:12px}summary{cursor:pointer;color:var(--muted);font-size:14px;padding:8px 0}.editor-actions{display:flex;gap:10px;justify-content:flex-start;padding-top:8px}.editor-actions button{min-width:145px}#upload{background:var(--ink);color:white}#uploadInfo{min-height:22px}.checks label{margin:10px 0}.checks{display:grid;gap:2px}.checks strong{grid-column:1/-1}@media(max-width:850px){.workspace{grid-template-columns:1fr}.editor-grid{grid-template-columns:1fr}.editor-block,.file-panel{padding:14px}}
dialog{width:min(460px,calc(100% - 32px));border:1px solid #bdcfc1;border-radius:18px;padding:24px;color:var(--ink);background:white}dialog::backdrop{background:#102e27aa}dialog .toolbar{margin-top:14px}
${studioStyle}
</style>
<header><div><h1>غِراس | استوديو المحتوى</h1><p>تحرير المكتبة ومراجعتها ونشرها</p></div><span class="studio-tag">رِواق • الإدارة</span></header>
<main>
<section class="session-shell"><div class="toolbar"><label>مفتاح الإدارة <input id="token" type="password" autocomplete="off"></label><button id="load">اتصال وتحديث</button><button class="alt" id="logout">إنهاء الجلسة</button></div><p id="message" role="status" aria-live="polite" style="overflow-wrap:anywhere;min-height:1.5em"></p><div id="stats" class="stats"></div><div id="publicationSummary" class="publication-summary" hidden></div></section>
<div class="workspace"><nav class="side" aria-label="أقسام الإدارة"><strong>استوديو المحتوى / مساحة العمل</strong><button type="button" data-panel="libraryPanel" aria-current="true">مكتبة الصوتيات</button><button type="button" data-panel="editorPanel" aria-current="false">محرر الصوتية</button><button type="button" data-panel="bulkPanel" aria-current="false">استيراد مجموعة</button><button type="button" data-panel="audioStudioPanel" aria-current="false">استوديو الصوتيات</button><button type="button" data-directory="speakers" aria-current="false">المتحدثون</button><button type="button" data-directory="series" aria-current="false">السلاسل</button><button type="button" data-directory="categories" aria-current="false">التصنيفات</button><button type="button" data-panel="storagePanel" aria-current="false">فحص التخزين</button><small>غِراس • إدارة المحتوى</small></nav><div class="workspace-content"><div class="columns"><section id="editorPanel" hidden><h2 id="editorTitle">مسودة جديدة</h2><form id="draft">
<input type="hidden" name="revision"><input type="hidden" name="id"><input type="hidden" name="audio_key"><input type="hidden" name="duration_seconds">
<div class="file-panel"><h3>1. التسجيل الصوتي</h3><p class="field-note">اختر الملف أولًا؛ سيُقترح العنوان وتُقرأ المدة تلقائيًا.</p><label>اختيار ملف (حتى 200 MiB؛ الملفات الكبيرة تُرفع على أجزاء) <input id="audioFile" type="file" accept=".mp3,.m4a,.aac,.wav,.flac"></label>
<button type="button" class="alt" id="upload">رفع الملف إلى التخزين</button><button type="button" class="alt" id="cancelLargeUpload" hidden disabled>إلغاء جلسة الرفع المجزأ</button><p class="field-note">إذا انقطع رفع ملف كبير، اضغط رفع مرة أخرى دون إغلاق الصفحة أو تغيير الملف لاستكمال الأجزاء المؤكدة.</p><progress id="progress" max="100" value="0" hidden></progress><p id="uploadInfo" role="status" aria-live="polite" style="margin-top:10px;overflow-wrap:anywhere"></p>
<button type="button" class="alt" id="previewStored" hidden>معاينة التسجيل المحفوظ</button><audio id="previewAudio" controls preload="metadata" hidden></audio><p id="previewInfo" class="field-note" role="status"></p><div class="duration-box"><strong>مدة التسجيل</strong><div id="durationDisplay" class="duration-display">تُحسب تلقائيًا بعد اختيار الملف</div><details id="manualDuration"><summary>تعديل المدة يدويًا عند الحاجة</summary><div class="duration-fields"><label>ساعات <input id="durationHours" type="number" min="0" max="24" step="1" inputmode="numeric"></label><label>دقائق <input id="durationMinutes" type="number" min="0" max="59" step="1" inputmode="numeric"></label><label>ثوانٍ <input id="durationSeconds" type="number" min="0" max="59" step="1" inputmode="numeric"></label></div><p class="field-note">تُحوّل القيم إلى المدة المطلوبة تلقائيًا. الحد 24 ساعة.</p></details></div></div>
<div class="editor-block"><h3>2. معلومات الصوتية</h3><label>العنوان <input name="title" required maxlength="200"></label><div class="editor-grid"><label>المتحدث <input name="speaker" maxlength="150"></label><label>التصنيف <select name="category_id"><option value="">غير مصنفة</option></select></label></div><label>الوصف <textarea name="description" maxlength="3000"></textarea></label><details id="extraDetails"><summary>السلسلة والمصدر (اختياري)</summary><div class="editor-grid"><label>اسم السلسلة <input name="series_title" maxlength="150"></label><label>رقم الدرس <input type="number" name="series_number" min="0" max="9999" placeholder="اختياري"></label></div><label>رابط المصدر (HTTPS) <input name="source_url" type="url"></label></details></div>
<div class="editor-block"><h3>3. المراجعة والإذن بالنشر</h3>
<label>مرجع الإذن (خاص بالإدارة) <textarea name="rights_reference" maxlength="1000" placeholder="اذكر الإذن الحقيقي أو الترخيص ومصدره"></textarea></label><p class="field-note">حفظ المسودة لا يتطلب إتمام المراجعة؛ النشر يتطلب توثيق الإذن والتحقق الفعلي من المحتوى.</p>
<div class="checks"><strong>قائمة المراجعة</strong>
<label><input type="checkbox" name="rights_approved"> إذن النشر موثق</label>
<label><input type="checkbox" name="music_free"> خالٍ من الموسيقى</label>
<label><input type="checkbox" name="ads_free"> خالٍ من الإعلانات</label>
<label><input type="checkbox" name="reviewed"> تمت مراجعة المحتوى</label>
<label><input type="checkbox" name="download_allowed"> يسمح صاحب الحقوق بالتنزيل</label></div>
</div><p id="formMessage" role="status" aria-live="polite"></p><div class="editor-actions"><button type="submit" id="saveDraft">حفظ المسودة</button><button type="button" class="alt" id="newDraft">مسودة جديدة</button></div></form></section>
<section id="libraryPanel"><div class="section-head"><div><span class="section-kicker">المحتوى / الصوتيات</span><h2>مكتبة التسجيلات</h2></div><button type="button" id="openNew">إضافة صوتية</button></div><div class="toolbar"><input id="query" placeholder="العنوان أو المتحدث أو السلسلة" maxlength="120"><select id="status"><option value="">الكل</option><option value="draft">المسودات</option><option value="published">المنشورة</option><option value="withdrawn">المسحوبة</option></select><button id="filter">بحث</button></div><div class="toolbar" id="groupFilter" hidden><span id="groupLabel"></span><button class="alt" id="clearGroup">إلغاء تصفية المجموعة</button></div><div id="items"></div><div class="toolbar"><button id="prev" class="alt" disabled>السابق</button><span id="page"></span><button id="next" class="alt" disabled>التالي</button></div></section></div><section id="bulkPanel" hidden><h2>استيراد مجموعة تسجيلات</h2><p class="field-note">حتى 20 تسجيلًا، 25 MiB لكل ملف. الرفع بالتتابع، والحفظ مسودات فقط. لا يُعتمد أي إذن أو مراجعة تلقائيًا.</p><label>اختيار التسجيلات <input type="file" id="bulkFiles" multiple accept=".mp3,.m4a,.aac,.wav,.flac"></label><div class="fields"><label>المتحدث المشترك <input id="bulkSpeaker" maxlength="150"></label><label>المجال المشترك <select id="bulkCategory"><option value="">غير مصنفة</option></select></label><label>اسم السلسلة المشترك <input id="bulkSeries" maxlength="150"></label></div><div class="toolbar"><button type="button" id="bulkStart" disabled>رفع وحفظ المسودات</button><button type="button" id="bulkStop" class="alt" disabled>توقف بعد الملف الحالي</button><button type="button" id="bulkClear" class="alt" disabled>إفراغ القائمة</button></div><p id="bulkMessage" role="status" aria-live="polite"></p><p id="bulkCount"></p><div id="bulkRows"></div></section><section id="audioStudioPanel" hidden><div class="section-head"><div><span class="section-kicker">المحتوى / المعالجة المحلية</span><h2>استوديو الصوتيات</h2></div></div><p class="field-note">شغّل محرك التحويل على جهازك بواسطة Run-AudioStudio.cmd، ثم اتصل به هنا. الملفات الناتجة تنتقل إلى محرر غراس دون تنزيلها يدويًا.</p><div class="toolbar"><button type="button" id="studioConnect">اتصال بمحرك التحويل</button><button type="button" class="alt" id="studioDisconnect">فصل الواجهة</button></div><p id="studioBridgeStatus" role="status" aria-live="polite">المحرك المحلي غير متصل.</p><iframe id="studioFrame" title="استوديو التحويل المحلي" allow="loopback-network; local-network; local-network-access" referrerpolicy="no-referrer" hidden style="width:100%;height:1100px;border:1px solid #dedbd2;border-radius:8px;background:#f5f1e8"></iframe><details><summary>طريقة بديلة عند تعذر اتصال المتصفح</summary><p><a href="http://127.0.0.1:18787/" target="_blank" rel="noopener noreferrer">فتح المحرك المحلي مستقلًا</a></p><label>ملف MP3 محوّل <input type="file" id="studioImport" accept=".mp3,audio/mpeg"></label><label>رابط المصدر (اختياري) <input id="studioSource" type="url" placeholder="https://"></label><button id="studioToDraft" type="button">فتح محرر المسودة بالملف</button><p id="studioImportStatus" role="status"></p></details></section><section id="directoryPanel" hidden><div class="section-head"><h2 id="directoryTitle">دليل المحتوى</h2><button class="alt" id="directoryRefresh">تحديث</button></div><form id="categoryCreate" hidden><label>تصنيف جديد <input id="categoryName" maxlength="150" required></label><button id="categoryAdd">إضافة التصنيف</button></form><div id="directoryRows"></div><div class="toolbar"><button id="directoryPrev" class="alt" disabled>السابق</button><span id="directoryPage"></span><button id="directoryNext" class="alt" disabled>التالي</button></div></section><section id="storagePanel" hidden><h2>فحص ملفات التخزين</h2><p class="field-note">فحص للقراءة فقط، 50 ملفًا في كل صفحة. الأرقام تخص الصفحة الحالية وليست إجمالي الفاتورة. قد يكون الملف غير المرتبط قيد الاستيراد؛ لا تُحذف الملفات هنا.</p><div class="toolbar"><select id="storageKind" aria-label="نوع التخزين"><option value="audio">التسجيلات الصوتية</option><option value="covers">الأغلفة</option></select><button id="storageScan">بدء الفحص من البداية</button><button id="storageNext" class="alt" disabled>الصفحة التالية</button></div><p id="storageSummary" role="status"></p><div id="storageRows"></div></section><section id="coverPanel" hidden><h2 id="coverTitle">غلاف الصوتية</h2><p class="field-note">اختر صورة تملك حق استخدامها. سيُقص وسطها إلى مربع 512×512 ويعاد ترميزها إلى JPEG. حفظ غلاف تسجيل منشور يظهر للمستمعين مباشرة؛ لا يغير حالة النشر.</p><label>اختيار صورة <input id="coverFile" type="file" accept="image/jpeg,image/png,image/webp"></label><img id="coverImage" alt="معاينة الغلاف" hidden style="width:200px;max-width:100%;border-radius:14px"><label><input id="coverRights" type="checkbox"> تحققت من الصورة وأملك إذن استخدامها ونشرها</label><div class="toolbar"><button id="coverSave" disabled>حفظ الغلاف</button><button id="coverRemove" class="alt" disabled>إزالة الغلاف</button><button type="button" data-panel="libraryPanel" class="alt">عودة للمكتبة</button></div><p id="coverMessage" role="status"></p></section><dialog id="categoryDialog"><h2>تعديل تصنيف الصوتية</h2><p id="categoryEpisodeTitle"></p><label>التصنيف <select id="episodeCategory"></select></label><p class="field-note">يُحفظ التصنيف مباشرة دون سحب النشر أو تغيير التسجيل.</p><div class="toolbar"><button id="categorySave">حفظ التصنيف</button><button id="categoryCancel" class="alt">إلغاء</button></div><p id="categoryEditMessage" role="status"></p></dialog></div></div>
</main>
<script>
const byId=id=>document.getElementById(id), token=byId('token'), message=byId('message'), form=byId('draft'), items=byId('items'), stats=byId('stats');
const accessMode=token.dataset.auth==='access';
const hasAdminSession=()=>accessMode||!!token.value.trim();
const adminAuthHeaders=()=>accessMode?{}:{Authorization:'Bearer '+token.value.trim()};
function setUploadAuth(xhr){if(!accessMode)xhr.setRequestHeader('Authorization','Bearer '+token.value.trim());}
const flags=['rights_approved','music_free','ads_free','reviewed','download_allowed'];
const fields=['id','title','speaker','description','duration_seconds','audio_key','source_url','rights_reference','category_id','series_title','series_number','revision'];
const labels={draft:'مسودة',published:'منشورة',withdrawn:'مسحوبة'};
let page=1,next=null,busy=false,previewUrl=null,editingId=null,knownCategories=[];
function showPanel(id){for(const panel of ['editorPanel','libraryPanel','bulkPanel','directoryPanel','storagePanel','coverPanel','audioStudioPanel'])byId(panel).hidden=panel!==id;for(const button of document.querySelectorAll('.side [data-panel]'))button.setAttribute('aria-current',String(button.dataset.panel===id));for(const button of document.querySelectorAll('[data-directory]'))button.setAttribute('aria-current',String(id==='directoryPanel'&&button.dataset.directory===directoryKind));if(id!=='editorPanel')byId('previewAudio').pause();}
for(const button of document.querySelectorAll('[data-panel]'))button.onclick=()=>{if(!busy)showPanel(button.dataset.panel);};
byId('openNew').onclick=()=>{if(!busy&&discardLargeUpload()){fresh();showPanel('editorPanel');}};
const issueLabels={rights_approval:'اعتماد إذن النشر',rights_reference:'مرجع الإذن الحقيقي',music_review:'التحقق من خلو الموسيقى',ads_review:'التحقق من خلو الإعلانات',content_review:'مراجعة المحتوى',audio_file:'رفع ملف صوتي',duration:'مدة صحيحة'};
const issuesText=issues=>issues.map(key=>issueLabels[key]||key).join('، ');
const errorLabels={'unauthorized':'مفتاح الإدارة غير صحيح.','invalid draft':'تحقق من العنوان والمعرف والمدة والملف وبيانات السلسلة.','invalid category':'التصنيف غير صالح.','category conflict':'الاسم مستخدم أو تغير التصنيف. حدّث القائمة وأعد المحاولة.','invalid priority':'اختر أولوية صحيحة من 0 إلى 100.','invalid upload session':'حجم الملف أو نوعه غير صالح لجلسة الرفع.','invalid or expired upload session':'انتهت جلسة الرفع؛ اختر بدء جلسة جديدة بعد إلغاء الحالية أو إعادة فتح الصفحة.','invalid upload part':'جزء الرفع غير صالح.','invalid upload parts':'قائمة أجزاء الرفع غير مكتملة.','upload already completed':'تم تجميع الملف بالفعل. أعد محاولة الرفع لإتمام تأكيد الحفظ.','upload size mismatch':'حجم الملف المجمع غير مطابق.','invalid cover':'الغلاف غير صالح؛ اختر صورة أخرى.','cover too large':'الغلاف أكبر من الحد المسموح.','cover rights required':'يجب التأكد من إذن نشر الغلاف.','feature unavailable or full':'لا يمكن اختيار الصوتية: تأكد من نشرها أو أزل عنصرًا من المختارات (الحد 12).','category already exists':'يوجد تصنيف بهذا الاسم بالفعل.','invalid group':'مجموعة غير صالحة.','invalid directory':'قسم غير صالح.','draft changed; reload':'تغيرت المسودة. حدّث القائمة وافتحها من جديد.','conflicting update':'تعارض في الحفظ. حدّث القائمة.','withdraw before editing':'اسحب النشر قبل التعديل.','audio missing':'الملف الصوتي غير موجود في التخزين.','preview too large':'التسجيل أكبر من حد المعاينة (25 MiB).','draft not found':'المسودة غير موجودة.','draft changed':'تغيرت المسودة أثناء النشر.','server error':'خطأ بالخادم. راجع طرفية Wrangler.'};
function apiError(data,status){if(Array.isArray(data?.missing)&&data.missing.length)return 'لا يمكن النشر؛ المطلوب: '+issuesText(data.missing);return errorLabels[data?.error]||('تعذر تنفيذ العملية (HTTP '+status+'): '+String(data?.error||''));}
function newId(){return 'episode-'+Array.from(crypto.getRandomValues(new Uint8Array(16)),n=>n.toString(16).padStart(2,'0')).join('');}
function clearPreview(){const audio=byId('previewAudio');audio.onloadedmetadata=null;audio.onerror=null;audio.pause();audio.removeAttribute('src');audio.load();audio.hidden=true;if(previewUrl)URL.revokeObjectURL(previewUrl);previewUrl=null;byId('previewInfo').textContent='';}
function formatDuration(value){
  const n=Number(value);if(!Number.isSafeInteger(n)||n<1||n>86400)return '';
  return [Math.floor(n/3600),Math.floor(n%3600/60),n%60].map(v=>String(v).padStart(2,'0')).join(':');
}
function setDuration(value){
  const n=Number(value),valid=Number.isSafeInteger(n)&&n>=1&&n<=86400;
  form.elements.duration_seconds.value=valid?String(n):'';
  byId('durationHours').value=valid?String(Math.floor(n/3600)):'';
  byId('durationMinutes').value=valid?String(Math.floor(n%3600/60)):'';
  byId('durationSeconds').value=valid?String(n%60):'';
  byId('durationDisplay').textContent=valid?formatDuration(n):'تُحسب تلقائيًا بعد اختيار الملف';
}
function readDurationFields(){
  const values=['durationHours','durationMinutes','durationSeconds'].map(id=>Number(byId(id).value));
  const [h,m,s]=values,total=h*3600+m*60+s;
  const valid=values.every(n=>Number.isSafeInteger(n)&&n>=0)&&h<=24&&m<60&&s<60&&total>=1&&total<=86400;
  form.elements.duration_seconds.value=valid?String(total):'';
  byId('durationDisplay').textContent=valid?formatDuration(total):'أدخل مدة صحيحة لا تتجاوز 24 ساعة';
}
for(const id of ['durationHours','durationMinutes','durationSeconds'])byId(id).oninput=readDurationFields;
function showPreview(blob,autoDuration){clearPreview();const audio=byId('previewAudio');const url=URL.createObjectURL(blob);previewUrl=url;audio.hidden=false;byId('previewInfo').textContent='جارٍ قراءة بيانات التسجيل...';audio.onloadedmetadata=()=>{if(previewUrl!==url)return;const duration=Math.ceil(audio.duration);if(Number.isFinite(duration)&&duration>=1&&duration<=86400){if(autoDuration&&!form.elements.duration_seconds.value)setDuration(duration);byId('previewInfo').textContent='مدة الملف: '+formatDuration(duration)+' · يمكنك الاستماع إليه قبل المراجعة.';}else {byId('previewInfo').textContent='تعذر تحديد المدة تلقائيًا؛ أدخل الساعات والدقائق والثواني.';byId('manualDuration').open=true;}};audio.onerror=()=>{if(previewUrl===url){byId('previewInfo').textContent='المتصفح لا يستطيع معاينة الترميز. تحقق من الملف والمدة يدويًا.';byId('manualDuration').open=true;}};audio.src=url;}
async function api(path,data){
  const stage=path.split(/[/?]/)[0];
  let r,j;
  try{
    r=await fetch('/admin/api/'+path,{method:data===undefined?'GET':'POST',
      headers:{...adminAuthHeaders(),'Content-Type':'application/json'},
      body:data===undefined?undefined:JSON.stringify(data),cache:'no-store',
      signal:AbortSignal.timeout(data===undefined?30000:60000)});
    try{j=await r.json();}catch(e){
      if(e.name==='TimeoutError'||e.name==='AbortError')throw e;
      throw Error('استجابة غير صالحة (HTTP '+r.status+')');
    }
  }catch(e){
    if(e.name==='TimeoutError'||e.name==='AbortError'){
      throw Error('انتهت مهلة الاتصال ('+stage+'). '+(data===undefined?'أعد المحاولة بعد فحص طرفية Wrangler.':'تحقق من نتيجة العملية قبل إعادة تنفيذها.'));
    }
    if(e instanceof TypeError)throw Error('تعذر الاتصال بالخادم ('+stage+'). تأكد من استمرار تشغيل Wrangler.');
    throw e;
  }
  if(!r.ok)throw Error(apiError(j,r.status)+' ['+stage+' · HTTP '+r.status+']');
  return j;
}
function report(e){message.textContent=String(e.message||e);}
function uploadStatus(text,failed=false){const info=byId('uploadInfo');info.textContent=text;info.style.color=failed?'#9f2929':'#173d32';}
function uploadError(code,status){const translations={'unauthorized':'مفتاح الإدارة غير صحيح. تحقق منه أعلى الصفحة.','file too large':'الملف أكبر من الحد المسموح (25 MiB).','content length required':'تعذر معرفة حجم الملف.','invalid upload length':'حجم البيانات المستلمة غير مطابق.','incomplete upload':'لم يكتمل وصول الملف.','unsupported audio type':'صيغة الصوت غير مدعومة.','upload conflict':'تعارض في التخزين. حاول مجددًا.','server error':'حدث خطأ في الخادم. راجع طرفية Wrangler.'};return translations[code]||('تعذر الرفع (HTTP '+status+'): '+String(code||'خطأ غير معروف'));}
function fresh(){resetLargeUpload();clearPreview();editingId=null;form.reset();setDuration(0);byId('manualDuration').open=false;byId('extraDetails').open=false;form.elements.id.value=newId();form.elements.revision.value='';byId('previewStored').hidden=true;byId('editorTitle').textContent='مسودة جديدة';byId('uploadInfo').textContent='';byId('formMessage').textContent='';}
function renderPublication(counts){const root=byId('publicationSummary');root.replaceChildren();const values=[['published','منشورة'],['drafts','مسودات'],['withdrawn','مسحوبة']].map(([key,label])=>({key,label,value:Math.max(0,Number(counts[key])||0)}));const total=values.reduce((sum,row)=>sum+row.value,0);root.hidden=total===0;if(!total)return;const heading=document.createElement('strong');heading.textContent='حالة المحتوى';const bar=document.createElement('div');bar.className='publication-bar';const legend=document.createElement('div');legend.className='publication-legend';for(const row of values){if(row.value>0){const segment=document.createElement('span');segment.className='publication-segment';segment.dataset.state=row.key;segment.style.flexGrow=String(row.value);segment.setAttribute('title',row.label+': '+row.value);bar.append(segment);}const item=document.createElement('span');item.dataset.state=row.key;item.textContent=row.label+' '+row.value;legend.append(item);}root.append(heading,bar,legend);}
function renderStats(data){knownCategories=data.categories;renderPublication(data.counts);stats.replaceChildren();for(const [key,label] of [['total','جميع الصوتيات'],['drafts','المسودات'],['published','المنشورة'],['withdrawn','المسحوبة'],['pending','تحتاج مراجعة'],['seconds','إجمالي مدة التسجيلات'],['published_seconds','مدة المحتوى المنشور']]){const card=document.createElement('div'),number=document.createElement('strong');card.className='stat';card.dataset.stat=key;number.textContent=key.endsWith('seconds')?durationLabel(data.counts[key]):data.counts[key];card.append(number,document.createTextNode(label));stats.append(card);}const select=form.elements.category_id,selected=select.value;select.replaceChildren(new Option('غير مصنفة',''));for(const c of data.categories)select.append(new Option(c.name,c.id));select.value=selected;const bulk=byId('bulkCategory'),previous=bulk.value;bulk.replaceChildren(new Option('غير مصنفة',''));for(const c of data.categories)bulk.append(new Option(c.name,c.id));bulk.value=previous;}
function edit(row){if(busy)return;if(row.status==='published'){report('اسحب النشر أولًا قبل تعديل هذه الصوتية.');return;}if(!discardLargeUpload())return;fresh();for(const name of fields)form.elements[name].value=row[name]??(name==='series_number'?0:'');setDuration(row.duration_seconds);byId('extraDetails').open=!!(row.series_title||row.series_number||row.source_url);editingId=row.id;byId('previewStored').hidden=!row.audio_key;for(const name of flags)form.elements[name].checked=name==='rights_approved'?row.rights_status==='approved':row[name]===1;byId('editorTitle').textContent='تعديل: '+row.title;showPanel('editorPanel');form.scrollIntoView({behavior:'smooth'});}
function renderRows(data){items.replaceChildren();for(const row of data.items){const article=document.createElement('article'),summary=document.createElement('div'),title=document.createElement('strong'),meta=document.createElement('p');summary.className='summary';const state=document.createElement('span');state.className='status-label';state.dataset.state=row.status;state.textContent=labels[row.status];title.textContent=row.title;meta.textContent=[row.speaker,row.category,row.series_title,row.series_number?'درس '+row.series_number:'',durationLabel(Number(row.duration_seconds)||0)].filter(Boolean).join(' · ');summary.append(state,title,meta);if(row.featured===1){const selected=document.createElement('p');selected.textContent='ضمن مختارات غراس · الأولوية '+row.feature_priority;summary.append(selected);}if(row.status!=='published'&&row.publish_issues?.length){const note=document.createElement('p');note.className='review-alert';note.textContent='قبل النشر: '+issuesText(row.publish_issues);summary.append(note);}article.append(summary);const actions=document.createElement('div');actions.className='row-actions';article.append(actions);const editBtn=document.createElement('button');editBtn.textContent='تعديل';editBtn.className='alt';editBtn.dataset.locked=String(row.status==='published');editBtn.disabled=busy||row.status==='published';editBtn.onclick=()=>edit(row);actions.append(editBtn);const category=document.createElement('button');category.className='alt';category.textContent='تعديل التصنيف';category.onclick=()=>openCategoryEditor(row);actions.append(category);const cover=document.createElement('button');cover.className='alt';cover.textContent=row.cover_key?'تغيير الغلاف':'إضافة غلاف';cover.onclick=()=>openCover(row);actions.append(cover);if(row.status==='published'||row.featured===1){const feature=document.createElement('button');feature.className='alt';feature.textContent=row.featured===1?'إزالة من المختارات':'إضافة إلى المختارات';feature.onclick=()=>perform(async()=>{await api('featured/'+encodeURIComponent(row.id),{enabled:row.featured!==1});await refresh();message.textContent='تم تحديث المختارات.';});actions.append(feature);if(row.featured===1){const priority=document.createElement('button');priority.className='alt';priority.textContent='ترتيب المختارات';priority.onclick=()=>perform(async()=>{const input=prompt('أولوية العرض: 0 إلى 100، الأعلى يظهر أولًا',String(row.feature_priority||0));if(input===null)return;if(!input.trim()||!Number.isInteger(Number(input))||Number(input)<0||Number(input)>100)throw Error('أدخل عددًا صحيحًا من 0 إلى 100.');await api('feature-priority/'+encodeURIComponent(row.id),{priority:Number(input)});await refresh();message.textContent='تم تحديث أولوية العرض.';});actions.append(priority);}}{const action=document.createElement('button'),publish=row.status!=='published';action.className='primary-action';action.textContent=publish?(row.status==='withdrawn'?'إعادة النشر':'نشر'):'سحب النشر';action.dataset.locked=String(publish&&!!row.publish_issues?.length);action.disabled=busy||action.dataset.locked==='true';action.onclick=()=>perform(async()=>{if(!confirm(action.textContent+'؟'))return;if(!discardLargeUpload())return;try{await api((publish?'publish/':'withdraw/')+encodeURIComponent(row.id),{revision:row.revision});}catch(e){const note=document.createElement('p');note.className='review-alert';note.textContent=e.message;summary.append(note);throw e;}fresh();await refresh();message.textContent=publish?'تم نشر الصوتية بنجاح.':'تم سحب النشر.';});actions.append(action);}items.append(article);}if(!data.items.length)items.textContent='لا توجد نتائج.';next=data.next_page;byId('page').textContent='صفحة '+page;}
async function refresh(){message.textContent='جارٍ استرجاع إحصائيات قاعدة البيانات...';const overview=await api('overview');renderStats(overview);message.textContent='جارٍ استرجاع قائمة الصوتيات...';const p=new URLSearchParams({page:String(page),q:byId('query').value,status:byId('status').value});if(groupFilter){p.set('group',groupFilter.kind);p.set('group_id',groupFilter.id);p.set('group_series',groupFilter.series);}renderRows(await api('episodes?'+p));message.textContent='تم تحديث المكتبة';}
function controls(){
  const failures=[];
  const attempt=(name,task)=>{try{task();}catch(e){failures.push(name+': '+String(e?.message||e?.name||'Error').slice(0,160));console.error('Ghiras UI control',name,e);}};
  // Explicit IDs avoid fragile form lookups. Each section is independent.
  for(const id of ['load','logout','filter','upload','newDraft','previewStored','saveDraft','openNew','categorySave','categoryCancel','studioToDraft','studioImport','studioSource','studioConnect','studioDisconnect']){
    attempt(id,()=>{const node=byId(id);if(!node)throw Error('missing control');node.disabled=busy;});
  }
  attempt('token',()=>{token.disabled=busy||!!largeUpload;});
  attempt('draft',()=>{form.inert=busy;});
  attempt('rows',()=>{for(const button of items.querySelectorAll('button'))button.disabled=busy||button.dataset.locked==='true';});
  attempt('pagination',()=>{byId('prev').disabled=busy||page<=1;byId('next').disabled=busy||next==null;});
  attempt('navigation',()=>{for(const button of document.querySelectorAll('[data-panel],[data-directory]'))button.disabled=busy;});
  attempt('bulk',updateBulkControls);
  attempt('directory',updateDirectoryControls);
  attempt('cover',updateCoverControls);
  attempt('multipart',updateLargeControls);
  return failures;
}
async function perform(task,{readOnly=false}={}){
  if(busy)return;
  busy=true;
  let failures=[];
  try{
    failures=controls();
    // A read-only connection check is safe even if an unrelated editor control
    // fails. Do not start writes when the operation lock cannot be applied.
    if(failures.length&&!readOnly)throw Error('تعذر تأمين أزرار العملية: '+failures.join('، '));
    await task();
  }catch(e){report(e);}
  finally{
    busy=false;
    failures=[...new Set([...failures,...controls()])];
    if(failures.length)message.textContent+=(message.textContent?' — ':'')+'تنبيه واجهة: '+failures.join('، ');
  }
}
byId('load').onclick=()=>perform(async()=>{if(!hasAdminSession())throw Error('أدخل مفتاح الإدارة أولًا.');message.textContent=accessMode?'جارٍ التحقق من جلسة الدخول...':'جارٍ التحقق من مفتاح الإدارة...';await api('ping');page=1;await refresh();},{readOnly:true});
byId('filter').onclick=()=>perform(async()=>{page=1;await refresh();});
byId('prev').onclick=()=>perform(async()=>{page=Math.max(1,page-1);await refresh();});
byId('next').onclick=()=>perform(async()=>{if(next!=null){page=next;await refresh();}});
byId('newDraft').onclick=()=>{if(!busy&&discardLargeUpload())fresh();};
byId('logout').onclick=()=>{if(busy)return;if(bulkRows.some(row=>!row.saved&&row.key)&&!confirm('توجد ملفات مرفوعة لم يكتمل حفظ مسوداتها. إنهاء الجلسة لا يحذفها. متابعة؟'))return;if(!discardLargeUpload())return;if(accessMode){location.assign('/cdn-cgi/access/logout');return;}bulkRows=[];renderBulk();bulkReport('');resetDirectorySession();resetCover();disconnectStudio();studioCompleted.clear();token.value='';items.replaceChildren();stats.replaceChildren();fresh();page=1;next=null;message.textContent='تم إنهاء الجلسة';controls();};
const studioOrigin='http://127.0.0.1:18787',studioFrame=byId('studioFrame'),studioBridgeStatus=byId('studioBridgeStatus');
let studioNonce='',studioTimer=null,studioReceiving=false,studioReady=false;
const studioCompleted=new Set();
function studioReply(data){if(studioNonce)studioFrame.contentWindow?.postMessage({...data,nonce:studioNonce},studioOrigin);}
function disconnectStudio(){if(studioTimer!==null)clearTimeout(studioTimer);studioTimer=null;studioNonce='';studioReady=false;studioFrame.hidden=true;studioFrame.removeAttribute('src');studioBridgeStatus.textContent='المحرك المحلي غير متصل.';}
byId('studioConnect').onclick=()=>{if(busy||studioReceiving)return;disconnectStudio();studioNonce=Array.from(crypto.getRandomValues(new Uint8Array(16)),n=>n.toString(16).padStart(2,'0')).join('');studioFrame.src=studioOrigin+'/?parent='+encodeURIComponent(location.origin)+'&nonce='+studioNonce;studioFrame.hidden=false;studioBridgeStatus.textContent='جارٍ الاتصال… اسمح بالوصول إلى التطبيقات على جهازك إذا طلب المتصفح ذلك.';studioTimer=setTimeout(()=>{if(!studioReady)studioBridgeStatus.textContent='تعذر الاتصال. تأكد من تشغيل Run-AudioStudio.cmd والسماح بالاتصال المحلي وأن عنوان لوحة الإدارة مسموح به.';},12000);};
byId('studioDisconnect').onclick=()=>{if(!busy&&!studioReceiving)disconnectStudio();};
if(typeof window!=='undefined')window.addEventListener('message',async event=>{
  const d=event.data;
  if(event.origin!==studioOrigin||event.source!==studioFrame.contentWindow||!studioNonce||!d||d.nonce!==studioNonce)return;
  if(d.type==='ghiras-studio-ready'){studioReady=true;clearTimeout(studioTimer);studioBridgeStatus.textContent='محرك التحويل متصل. يمكنك إرسال النتائج مباشرة إلى مكتبة غراس.';return;}
  if(d.type==='ghiras-studio-height'){const height=Number(d.height);if(Number.isFinite(height))studioFrame.style.height=Math.min(6000,Math.max(750,Math.ceil(height)))+'px';return;}
  if(d.type!=='ghiras-studio-transfer')return;
  const id=typeof d.id==='string'?d.id:'';
  const reply=(ok,text)=>studioReply({type:'ghiras-studio-result',id,ok,text});
  if(!studioReady||!id||id.length>150||studioReceiving||busy||byId('audioStudioPanel').hidden){reply(false,'افتح قسم الاستوديو وانتظر اكتمال العملية الحالية.');return;}
  if(studioCompleted.has(id)){reply(true,'تم حفظ هذه النتيجة بالفعل.');return;}
  const file=d.file,seconds=Math.ceil(Number(d.seconds)),title=String(d.title||'').trim().slice(0,200),source=String(d.source||'');
  if(!(file instanceof File)||!file.name.toLowerCase().endsWith('.mp3')||file.size<1||file.size>200*1048576||!Number.isSafeInteger(seconds)||seconds<1||seconds>86400||!title){reply(false,'الملف أو بياناته غير صالحة.');return;}
  if(source){try{const u=new URL(source);if(u.protocol!=='https:'||u.username||u.password||source.length>2048)throw Error();}catch{reply(false,'رابط المصدر غير صالح.');return;}}
  if(!hasAdminSession()){reply(false,'سجّل الدخول إلى لوحة الإدارة أولًا.');return;}
  if(!confirm('رفع «'+title+'» وحفظها كمسودة غير منشورة؟ سيتم استبدال أي تعديلات غير محفوظة في محرر الصوتية.')){reply(false,'أُلغي النقل.');return;}
  if(!discardLargeUpload()){reply(false,'أُلغي النقل بسبب جلسة رفع سابقة.');return;}
  studioReceiving=true;
  try{
    fresh();const transfer=new DataTransfer();transfer.items.add(file);byId('audioFile').files=transfer.files;byId('audioFile').onchange();
    form.elements.title.value=title;form.elements.source_url.value=source;setDuration(seconds);showPanel('editorPanel');
    await byId('upload').onclick();
    if(!form.elements.audio_key.value||largeUpload){reply(false,'تعذر إكمال الرفع. الملف موجود في المحرر، تابع الرفع من هناك.');return;}
    const draftId=form.elements.id.value;
    await form.onsubmit({preventDefault(){}});
    if(form.elements.id.value===draftId){reply(false,'تم رفع الملف لكن لم يكتمل حفظ المسودة. راجع المحرر.');return;}
    studioCompleted.add(id);reply(true,'تم رفع الملف وحفظ مسودة غير منشورة في مكتبة غراس.');
  }catch(e){reply(false,String(e.message||e));}finally{studioReceiving=false;}
});
byId('studioToDraft').onclick=()=>{if(busy)return;const status=byId('studioImportStatus'),file=byId('studioImport').files[0],source=byId('studioSource').value.trim();if(!file||!file.name.toLowerCase().endsWith('.mp3')||file.size<1||file.size>200*1048576){status.textContent='اختر ملف MP3 صالحًا لا يتجاوز 200 MiB.';return;}if(source){try{const url=new URL(source);if(url.protocol!=='https:'||url.username||url.password)throw Error();}catch{status.textContent='استخدم رابط HTTPS صالحًا دون بيانات دخول.';return;}}if(!confirm('فتح مسودة جديدة؟ لن تُحفظ تعديلات المحرر الحالية.'))return;if(!discardLargeUpload())return;fresh();const transfer=new DataTransfer();transfer.items.add(file);byId('audioFile').files=transfer.files;byId('audioFile').onchange();form.elements.source_url.value=source;showPanel('editorPanel');status.textContent='تم تجهيز الملف. أكمل الرفع والحفظ والمراجعة.';};
byId('audioFile').onchange=()=>{
  const file=byId('audioFile').files[0];
  if(!file)return;
  if(largeUpload){
    if(!discardLargeUpload()){const transfer=new DataTransfer();transfer.items.add(largeUpload.file);byId('audioFile').files=transfer.files;return;}
  }
  clearPreview();
  byId('previewStored').hidden=true;
  form.elements.audio_key.value='';
  setDuration(0);
  byId('manualDuration').open=false;
  for(const name of flags)form.elements[name].checked=false;
  form.elements.rights_reference.value='';
  if(!form.elements.title.value.trim())form.elements.title.value=file.name.replace(/\\.[^.]+$/,'').replace(/^vidssave\\.com[ _-]*/i,'').replace(/[ _-]+(?:#?\\d+[ _-]+)?\\d+\\s*kbps$/i,'').trim().slice(0,200);
  uploadStatus('حجم الملف: '+(file.size/1048576).toFixed(2)+' MiB'+(file.size>LARGE_AUDIO_LIMIT?' — يتجاوز الحد المسموح':file.size>25*1024*1024?' — رفع مجزأ':''),file.size>LARGE_AUDIO_LIMIT);
  if(file.size>0&&file.size<=LARGE_AUDIO_LIMIT)showPreview(file,true);
};
byId('previewStored').onclick=()=>perform(async()=>{
  if(!editingId)return;
  try{
    byId('previewInfo').textContent='جارٍ جلب التسجيل المحفوظ...';
    const r=await fetch('/admin/api/preview/'+encodeURIComponent(editingId),{headers:adminAuthHeaders(),cache:'no-store',signal:AbortSignal.timeout(120000)});
    if(!r.ok)throw Error(apiError(await r.json(),r.status));
    const blob=await r.blob();
    if(blob.size<1||blob.size>25*1024*1024)throw Error('حجم التسجيل غير صالح للمعاينة.');
    showPreview(blob,true);
  }catch(e){byId('previewInfo').textContent=e.message;throw e;}
});
byId('upload').onclick=()=>{if(busy)return;uploadStatus('جارٍ تجهيز الرفع...');return perform(async()=>{
  uploadStatus('جارٍ التحقق من الملف ومفتاح الإدارة...');
  const progress=byId('progress');
  try{
  const file=largeUpload?.file||byId('audioFile').files[0];if(!file)throw Error('اختر ملفًا صوتيًا.');
  const ext=file.name.split('.').pop().toLowerCase(), types={mp3:'audio/mpeg',m4a:'audio/mp4',aac:'audio/aac',wav:'audio/wav',flac:'audio/flac'};
  if(!Object.hasOwn(types,ext))throw Error('صيغة الملف غير مدعومة.');
  if(file.size<1)throw Error('الملف فارغ.');
  if(file.size>LARGE_AUDIO_LIMIT)throw Error('حجم الملف '+(file.size/1048576).toFixed(2)+' MiB؛ الحد المسموح 200 MiB.');
  if(!hasAdminSession())throw Error('أدخل مفتاح الإدارة أعلى الصفحة أولًا.');
  progress.hidden=false;progress.value=0;uploadStatus('جارٍ رفع الملف...');
    const result=file.size>25*1024*1024?await uploadLargeAudio(file,ext,progress):await new Promise((resolve,reject)=>{const xhr=new XMLHttpRequest();xhr.open('PUT','/admin/api/upload/'+ext);setUploadAuth(xhr);xhr.setRequestHeader('Content-Type',types[ext]);xhr.setRequestHeader('X-Ghiras-Upload-Size',String(file.size));xhr.timeout=180000;xhr.upload.onprogress=e=>{if(e.lengthComputable){progress.value=e.loaded/e.total*100;uploadStatus('جارٍ الرفع: '+Math.round(progress.value)+'%');}};xhr.onload=()=>{try{let data;try{data=JSON.parse(xhr.responseText);}catch{throw Error('استجابة غير متوقعة من الخادم (HTTP '+xhr.status+').');}if(xhr.status!==201)throw Error(uploadError(data.error,xhr.status));if(typeof data.audio_key!=='string'||!data.audio_key)throw Error('لم يرجع الخادم مفتاح الملف.');resolve(data);}catch(e){reject(e);}};xhr.onerror=()=>reject(Error('تعذر الرفع'));xhr.ontimeout=()=>reject(Error('انتهت مهلة الرفع'));xhr.send(file);});
    form.elements.audio_key.value=result.audio_key;for(const name of flags)form.elements[name].checked=false;form.elements.rights_reference.value='';uploadStatus('تم الرفع بنجاح. راجع التسجيل ثم احفظ المسودة. لم يُنشر.');message.textContent='تم رفع الملف';
  }catch(e){uploadStatus(String(e.message||e)+(largeUpload?' — اضغط رفع لاستكمال الجلسة.':''),true);throw e;}finally{progress.hidden=true;}
}).then(()=>{if(!form.elements.audio_key.value&&byId('uploadInfo').textContent==='جارٍ تجهيز الرفع...')uploadStatus(message.textContent,true);});};
form.onsubmit=e=>{e.preventDefault();return perform(async()=>{byId('formMessage').textContent='جارٍ حفظ المسودة...';try{const data=Object.fromEntries(new FormData(form));if(largeUpload||!data.audio_key)throw Error('أكمل رفع الملف الصوتي أولًا قبل حفظ المسودة.');data.duration_seconds=Number(data.duration_seconds);if(!Number.isSafeInteger(data.duration_seconds)||data.duration_seconds<1||data.duration_seconds>86400){byId('manualDuration').open=true;throw Error('تعذر تحديد مدة التسجيل. أدخلها بالساعات والدقائق والثواني.');}data.series_number=Number(data.series_number||0);for(const name of flags)data[name]=form.elements[name].checked;await api('draft',data);fresh();page=1;showPanel('libraryPanel');await refresh();message.textContent='تم حفظ المسودة. افتحها مجددًا للمراجعة أو النشر.';byId('formMessage').textContent=message.textContent;}catch(e){byId('formMessage').textContent=e.message;throw e;}});};
let categoryTarget=null;
function openCategoryEditor(row){
  if(busy)return;
  categoryTarget=row;
  byId('categoryEpisodeTitle').textContent=row.title;
  const select=byId('episodeCategory');
  select.replaceChildren(new Option('غير مصنفة',''));
  for(const c of knownCategories)select.append(new Option(c.name,c.id));
  select.value=row.category_id||'';
  byId('categoryEditMessage').textContent='';
  byId('categoryDialog').showModal();
}
byId('categoryCancel').onclick=()=>{if(!busy)byId('categoryDialog').close();};
byId('categorySave').onclick=()=>perform(async()=>{
  if(!categoryTarget)return;
  try{
    await api('episode-category/'+encodeURIComponent(categoryTarget.id),{category_id:byId('episodeCategory').value,revision:categoryTarget.revision});
    byId('categoryDialog').close();categoryTarget=null;await refresh();message.textContent='تم تحديث التصنيف.';
  }catch(e){byId('categoryEditMessage').textContent=e.message;throw e;}
});
${bulkHelperScript}
${bulkAdminScript}
${directoryAdminScript}
${coverAdminScript}
${multipartAdminScript}
fresh();
const initializationFailures=controls();
if(initializationFailures.length)message.textContent='تعذر تجهيز بعض أقسام اللوحة: '+initializationFailures.join('، ');
if(accessMode)byId('load').onclick();
</script></html>`;

// A server-selected presentation mode, never a client authentication decision.
export const accessAdminHtml=adminHtml.replace('<label>مفتاح الإدارة <input id="token" type="password" autocomplete="off"></label>','<input id="token" type="hidden" data-auth="access"><span>جلسة إدارة آمنة عبر البريد الإلكتروني</span>').replace('id="load">اتصال وتحديث','id="load">تحديث المكتبة').replace('id="logout">إنهاء الجلسة','id="logout">تسجيل الخروج');
