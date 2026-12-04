export const adminHtml = '<!doctype html>'+
`<html lang="ar" dir="rtl"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>إدارة غراس</title>
<style>body{font:16px system-ui;background:#f8f6ef;color:#173d32;max-width:920px;margin:auto;padding:24px}h1{font-size:32px}section{background:white;border-radius:18px;padding:20px;margin:16px 0}label{display:block;margin:12px 0}input:not([type=checkbox]),textarea{box-sizing:border-box;width:100%;padding:10px;border:1px solid #aaa;border-radius:8px;font:inherit}button{border:0;border-radius:10px;padding:12px 18px;background:#173d32;color:white;font:inherit;margin:4px;cursor:pointer}article{border-top:1px solid #ddd;padding:12px}#message{white-space:pre-wrap}small{color:#586c60}</style>
<h1>غِراس | إدارة المحتوى</h1><small>مسودات • مراجعة • نشر • سحب النشر</small>
<section><label>مفتاح الإدارة <input id="token" type="password" autocomplete="off"></label><button id="load">عرض الصوتيات</button><p id="message" role="status"></p></section>
<section><h2>بيانات الصوتية</h2><form id="draft">
<label>معرّف ثابت بالإنجليزية <input name="id" required pattern="[A-Za-z0-9_-]+" maxlength="80"></label>
<label>العنوان <input name="title" required maxlength="200"></label><label>المتحدث <input name="speaker" maxlength="150"></label>
<label>الوصف <textarea name="description" maxlength="3000"></textarea></label>
<label>مدة الصوت بالثواني <input type="number" name="duration_seconds" min="1" max="86400" required></label>
<label>مفتاح الملف في R2، مثل audio/episode-1.mp3 <input name="audio_key" required></label>
<label>رابط المصدر (HTTPS) <input name="source_url" type="url"></label>
<label>مرجع الإذن (خاص بالإدارة) <textarea name="rights_reference" maxlength="1000"></textarea></label>
<label><input type="checkbox" name="rights_approved"> إذن النشر موثق</label>
<label><input type="checkbox" name="music_free"> خالٍ من الموسيقى</label>
<label><input type="checkbox" name="ads_free"> خالٍ من الإعلانات</label>
<label><input type="checkbox" name="reviewed"> تمت مراجعة المحتوى</label>
<label><input type="checkbox" name="download_allowed"> يسمح صاحب الحقوق بالتنزيل</label>
<button type="submit">حفظ مسودة</button><button type="reset">تفريغ</button></form></section>
<section><h2>المكتبة</h2><div id="items"></div></section>
<script>
const token=document.getElementById('token'), message=document.getElementById('message'), form=document.getElementById('draft'), items=document.getElementById('items');
const flags=['rights_approved','music_free','ads_free','reviewed','download_allowed'];
async function api(path,data){const r=await fetch('/admin/api/'+path,{method:data===undefined?'GET':'POST',headers:{Authorization:'Bearer '+token.value,'Content-Type':'application/json'},body:data===undefined?undefined:JSON.stringify(data)});const j=await r.json();if(!r.ok)throw Error(j.error||r.status);return j;}
function report(e){message.textContent=String(e.message||e);}
async function load(){try{const data=await api('episodes');items.replaceChildren();for(const row of data.items){const article=document.createElement('article'),title=document.createElement('strong');title.textContent=row.title+' — '+row.status;article.append(title);const edit=document.createElement('button');edit.textContent='تعديل';edit.onclick=()=>{for(const name of ['id','title','speaker','description','duration_seconds','audio_key','source_url','rights_reference'])form.elements[name].value=row[name]??'';for(const name of flags)form.elements[name].checked=name==='rights_approved'?row.rights_status==='approved':row[name]===1;form.scrollIntoView();};article.append(edit);const action=document.createElement('button');const publish=row.status==='draft';action.textContent=publish?'نشر':'سحب النشر';action.disabled=row.status==='withdrawn';action.onclick=async()=>{if(!confirm(action.textContent+'؟'))return;try{await api((publish?'publish/':'withdraw/')+encodeURIComponent(row.id),{});await load();}catch(e){report(e);}};article.append(action);items.append(article);}message.textContent='عدد التسجيلات المعروضة: '+data.items.length;}catch(e){report(e);}}
document.getElementById('load').onclick=load;
form.onsubmit=async e=>{e.preventDefault();const data=Object.fromEntries(new FormData(form));data.duration_seconds=Number(data.duration_seconds);for(const name of flags)data[name]=form.elements[name].checked;try{await api('draft',data);await load();message.textContent='تم حفظ المسودة';}catch(e){report(e);}};
</script></html>`;
