export const adminHtml = '<!doctype html>'+
`<html lang="ar" dir="rtl"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>غراس | إدارة المكتبة</title>
<style>
:root{color-scheme:light;--ink:#173d32;--muted:#63776b;--gold:#dbc58f;--paper:#f8f6ef}*{box-sizing:border-box}body{margin:0;background:var(--paper);color:var(--ink);font:16px system-ui}header{background:var(--ink);color:white;padding:24px max(20px,calc((100vw - 1140px)/2))}h1,h2,p{margin:0 0 12px}header p{color:#d2e1d6}main{max-width:1180px;margin:auto;padding:20px}section{background:white;border:1px solid #e1e5dc;border-radius:18px;padding:20px;margin:0 0 16px}.stats,.fields{display:grid;grid-template-columns:repeat(auto-fit,minmax(175px,1fr));gap:12px}.stat{background:#e8eee5;padding:16px;border-radius:14px}.stat strong{display:block;font-size:28px}label{display:block;margin:9px 0;color:var(--ink)}input:not([type=checkbox]),textarea,select{width:100%;padding:10px;border:1px solid #b9c9bf;border-radius:9px;background:white;font:inherit;color:var(--ink)}textarea{min-height:80px}button{border:0;border-radius:9px;padding:10px 16px;background:var(--ink);color:white;font:inherit;cursor:pointer}button:disabled{opacity:.5;cursor:default}button.alt{background:#e1e9dc;color:var(--ink)}.toolbar{display:flex;flex-wrap:wrap;gap:8px;align-items:center}.toolbar>*{flex:1;min-width:110px}.muted,small{color:var(--muted)}article{border-top:1px solid #e2e6de;padding:14px 0;display:flex;align-items:center;gap:10px;flex-wrap:wrap}article .summary{flex:1;min-width:180px}article p{margin:5px 0;font-size:13px}#message{white-space:pre-wrap;min-height:22px}progress{width:100%}.checks{background:#f3f6f0;padding:12px;border-radius:12px;margin:12px 0}.columns{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:16px;align-items:start}@media(max-width:800px){.columns{grid-template-columns:1fr}}[hidden]{display:none!important}
</style>
<header><h1>غِراس | إدارة المكتبة</h1><p>إعداد المحتوى ومراجعته قبل وصوله إلى المستمعين</p></header>
<main>
<section><div class="toolbar"><label>مفتاح الإدارة <input id="token" type="password" autocomplete="off"></label><button id="load">اتصال وتحديث</button><button class="alt" id="logout">إنهاء الجلسة</button></div><p id="message" role="status"></p><div id="stats" class="stats"></div></section>
<div class="columns"><section><h2 id="editorTitle">مسودة جديدة</h2><form id="draft">
<input type="hidden" name="revision">
<div class="fields"><label>معرّف ثابت بالإنجليزية <input name="id" required pattern="[A-Za-z0-9_-]+" maxlength="80"></label><label>العنوان <input name="title" required maxlength="200"></label>
<label>المتحدث <input name="speaker" maxlength="150"></label><label>المجال <select name="category_id"><option value="">غير مصنفة</option></select></label>
<label>اسم السلسلة <input name="series_title" maxlength="150"></label><label>رقم الدرس (0 = غير محدد) <input type="number" name="series_number" min="0" max="9999" value="0"></label>
<label>المدة بالثواني <input type="number" name="duration_seconds" min="1" max="86400" required></label></div>
<label>الوصف <textarea name="description" maxlength="3000"></textarea></label>
<h3>الملف الصوتي</h3><label>اختيار ملف (25 MiB بحد أقصى) <input id="audioFile" type="file" accept=".mp3,.m4a,.aac,.wav,.flac"></label>
<button type="button" class="alt" id="upload">رفع الملف إلى التخزين</button><progress id="progress" max="100" value="0" hidden></progress><p id="uploadInfo" role="status" aria-live="polite" style="margin-top:10px;overflow-wrap:anywhere"></p>
<label>مفتاح R2 (يُملأ بعد الرفع) <input name="audio_key" required maxlength="100"></label>
<label>رابط المصدر (HTTPS) <input name="source_url" type="url"></label>
<label>مرجع الإذن (خاص بالإدارة) <textarea name="rights_reference" maxlength="1000"></textarea></label>
<div class="checks"><strong>قائمة المراجعة</strong>
<label><input type="checkbox" name="rights_approved"> إذن النشر موثق</label>
<label><input type="checkbox" name="music_free"> خالٍ من الموسيقى</label>
<label><input type="checkbox" name="ads_free"> خالٍ من الإعلانات</label>
<label><input type="checkbox" name="reviewed"> تمت مراجعة المحتوى</label>
<label><input type="checkbox" name="download_allowed"> يسمح صاحب الحقوق بالتنزيل</label></div>
<button type="submit">حفظ المسودة</button><button type="button" class="alt" id="newDraft">مسودة جديدة</button></form></section>
<section><h2>المكتبة</h2><div class="toolbar"><input id="query" placeholder="العنوان أو المتحدث أو السلسلة" maxlength="120"><select id="status"><option value="">الكل</option><option value="draft">المسودات</option><option value="published">المنشورة</option><option value="withdrawn">المسحوبة</option></select><button id="filter">بحث</button></div><div id="items"></div><div class="toolbar"><button id="prev" class="alt" disabled>السابق</button><span id="page"></span><button id="next" class="alt" disabled>التالي</button></div></section></div>
</main>
<script>
const byId=id=>document.getElementById(id), token=byId('token'), message=byId('message'), form=byId('draft'), items=byId('items'), stats=byId('stats');
const flags=['rights_approved','music_free','ads_free','reviewed','download_allowed'];
const fields=['id','title','speaker','description','duration_seconds','audio_key','source_url','rights_reference','category_id','series_title','series_number','revision'];
const labels={draft:'مسودة',published:'منشورة',withdrawn:'مسحوبة'};
let page=1,next=null,busy=false;
async function api(path,data){const r=await fetch('/admin/api/'+path,{method:data===undefined?'GET':'POST',headers:{Authorization:'Bearer '+token.value,'Content-Type':'application/json'},body:data===undefined?undefined:JSON.stringify(data),cache:'no-store'});const j=await r.json();if(!r.ok)throw Error(j.error||r.status);return j;}
function report(e){message.textContent=String(e.message||e);}
function uploadStatus(text,failed=false){const info=byId('uploadInfo');info.textContent=text;info.style.color=failed?'#9f2929':'#173d32';}
function uploadError(code,status){const translations={'unauthorized':'مفتاح الإدارة غير صحيح. تحقق منه أعلى الصفحة.','file too large':'الملف أكبر من الحد المسموح (25 MiB).','content length required':'تعذر معرفة حجم الملف.','invalid upload length':'حجم البيانات المستلمة غير مطابق.','incomplete upload':'لم يكتمل وصول الملف.','unsupported audio type':'صيغة الصوت غير مدعومة.','upload conflict':'تعارض في التخزين. حاول مجددًا.','server error':'حدث خطأ في الخادم. راجع طرفية Wrangler.'};return translations[code]||('تعذر الرفع (HTTP '+status+'): '+String(code||'خطأ غير معروف'));}
function fresh(){form.reset();form.elements.id.readOnly=false;form.elements.revision.value='';byId('editorTitle').textContent='مسودة جديدة';byId('uploadInfo').textContent='';}
function renderStats(data){stats.replaceChildren();for(const [key,label] of [['total','جميع الصوتيات'],['drafts','المسودات'],['published','المنشورة'],['withdrawn','المسحوبة'],['pending','تحتاج مراجعة']]){const card=document.createElement('div'),number=document.createElement('strong');card.className='stat';number.textContent=data.counts[key];card.append(number,document.createTextNode(label));stats.append(card);}const select=form.elements.category_id,selected=select.value;select.replaceChildren(new Option('غير مصنفة',''));for(const c of data.categories)select.append(new Option(c.name,c.id));select.value=selected;}
function edit(row){if(row.status==='published'){report('اسحب النشر أولًا قبل تعديل هذه الصوتية.');return;}fresh();for(const name of fields)form.elements[name].value=row[name]??(name==='series_number'?0:'');form.elements.id.readOnly=true;for(const name of flags)form.elements[name].checked=name==='rights_approved'?row.rights_status==='approved':row[name]===1;byId('editorTitle').textContent='تعديل: '+row.title;form.scrollIntoView({behavior:'smooth'});}
function renderRows(data){items.replaceChildren();for(const row of data.items){const article=document.createElement('article'),summary=document.createElement('div'),title=document.createElement('strong'),meta=document.createElement('p');summary.className='summary';title.textContent=row.title;meta.textContent=[labels[row.status],row.speaker,row.category,row.series_title,row.series_number?'درس '+row.series_number:''].filter(Boolean).join(' · ');summary.append(title,meta);article.append(summary);const editBtn=document.createElement('button');editBtn.textContent='تعديل';editBtn.className='alt';editBtn.dataset.locked=String(row.status==='published');editBtn.disabled=busy||row.status==='published';editBtn.onclick=()=>edit(row);article.append(editBtn);if(row.status!=='withdrawn'){const action=document.createElement('button'),publish=row.status==='draft';action.textContent=publish?'نشر':'سحب النشر';action.onclick=()=>perform(async()=>{if(!confirm(action.textContent+'؟'))return;await api((publish?'publish/':'withdraw/')+encodeURIComponent(row.id),{revision:row.revision});fresh();await refresh();});article.append(action);}items.append(article);}if(!data.items.length)items.textContent='لا توجد نتائج.';next=data.next_page;byId('page').textContent='صفحة '+page;}
async function refresh(){const overview=await api('overview');renderStats(overview);const p=new URLSearchParams({page:String(page),q:byId('query').value,status:byId('status').value});renderRows(await api('episodes?'+p));message.textContent='تم تحديث المكتبة';}
function controls(){for(const id of ['load','logout','filter','upload','newDraft'])byId(id).disabled=busy;form.querySelector('button[type=submit]').disabled=busy;for(const button of items.querySelectorAll('button')){button.disabled=busy||button.dataset.locked==='true';}byId('prev').disabled=busy||page<=1;byId('next').disabled=busy||next==null;}
async function perform(task){if(busy)return;busy=true;controls();try{await task();}catch(e){report(e);}finally{busy=false;controls();}}
byId('load').onclick=()=>perform(async()=>{page=1;await refresh();});
byId('filter').onclick=()=>perform(async()=>{page=1;await refresh();});
byId('prev').onclick=()=>perform(async()=>{page=Math.max(1,page-1);await refresh();});
byId('next').onclick=()=>perform(async()=>{if(next!=null){page=next;await refresh();}});
byId('newDraft').onclick=fresh;
byId('logout').onclick=()=>{token.value='';items.replaceChildren();stats.replaceChildren();fresh();page=1;next=null;message.textContent='تم إنهاء الجلسة';controls();};
byId('audioFile').onchange=()=>{const file=byId('audioFile').files[0];uploadStatus(file?'حجم الملف: '+(file.size/1048576).toFixed(2)+' MiB'+(file.size>25*1024*1024?' — يتجاوز الحد المسموح':''):'لم يتم اختيار ملف.',!!file&&file.size>25*1024*1024);};
byId('upload').onclick=()=>perform(async()=>{
  uploadStatus('جارٍ التحقق من الملف ومفتاح الإدارة...');
  const progress=byId('progress');
  try{
  const file=byId('audioFile').files[0];if(!file)throw Error('اختر ملفًا صوتيًا.');
  const ext=file.name.split('.').pop().toLowerCase(), types={mp3:'audio/mpeg',m4a:'audio/mp4',aac:'audio/aac',wav:'audio/wav',flac:'audio/flac'};
  if(!Object.hasOwn(types,ext))throw Error('صيغة الملف غير مدعومة.');
  if(file.size<1)throw Error('الملف فارغ.');
  if(file.size>25*1024*1024)throw Error('حجم الملف '+(file.size/1048576).toFixed(2)+' MiB؛ الحد المسموح 25 MiB.');
  if(!token.value.trim())throw Error('أدخل مفتاح الإدارة أعلى الصفحة أولًا.');
  progress.hidden=false;progress.value=0;uploadStatus('جارٍ رفع الملف...');
    const result=await new Promise((resolve,reject)=>{const xhr=new XMLHttpRequest();xhr.open('PUT','/admin/api/upload/'+ext);xhr.setRequestHeader('Authorization','Bearer '+token.value.trim());xhr.setRequestHeader('Content-Type',types[ext]);xhr.setRequestHeader('X-Ghiras-Upload-Size',String(file.size));xhr.timeout=180000;xhr.upload.onprogress=e=>{if(e.lengthComputable){progress.value=e.loaded/e.total*100;uploadStatus('جارٍ الرفع: '+Math.round(progress.value)+'%');}};xhr.onload=()=>{try{let data;try{data=JSON.parse(xhr.responseText);}catch{throw Error('استجابة غير متوقعة من الخادم (HTTP '+xhr.status+').');}if(xhr.status!==201)throw Error(uploadError(data.error,xhr.status));if(typeof data.audio_key!=='string'||!data.audio_key)throw Error('لم يرجع الخادم مفتاح الملف.');resolve(data);}catch(e){reject(e);}};xhr.onerror=()=>reject(Error('تعذر الرفع'));xhr.ontimeout=()=>reject(Error('انتهت مهلة الرفع'));xhr.send(file);});
    form.elements.audio_key.value=result.audio_key;for(const name of flags)form.elements[name].checked=false;form.elements.rights_reference.value='';uploadStatus('تم الرفع بنجاح. راجع التسجيل ثم احفظ المسودة. لم يُنشر.');message.textContent='تم رفع الملف';
  }catch(e){uploadStatus(String(e.message||e),true);throw e;}finally{progress.hidden=true;}
});
form.onsubmit=e=>{e.preventDefault();perform(async()=>{const data=Object.fromEntries(new FormData(form));data.duration_seconds=Number(data.duration_seconds);data.series_number=Number(data.series_number||0);for(const name of flags)data[name]=form.elements[name].checked;await api('draft',data);fresh();page=1;await refresh();message.textContent='تم حفظ المسودة. افتحها مجددًا للمراجعة أو النشر.';});};
</script></html>`;
