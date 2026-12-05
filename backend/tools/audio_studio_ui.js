'use strict';
const $=id=>document.getElementById(id), token=document.querySelector('meta[name=studio-token]').content;
const parentOrigin=document.querySelector('meta[name=studio-parent]').content,nonce=document.querySelector('meta[name=studio-nonce]').content;
const embedded=!!parentOrigin&&window.parent!==window;
const transferred=new Set(),pending=new Map();
if(embedded){
  document.querySelector('header').hidden=true;
  window.parent.postMessage({type:'ghiras-studio-ready',nonce},parentOrigin);
  new ResizeObserver(()=>window.parent.postMessage({type:'ghiras-studio-height',nonce,height:document.querySelector('main').scrollHeight+24},parentOrigin)).observe(document.querySelector('main'));
  window.addEventListener('message',event=>{
    if(event.origin!==parentOrigin||event.source!==window.parent||event.data?.nonce!==nonce||event.data?.type!=='ghiras-studio-result')return;
    const d=event.data,resolve=pending.get(d.id);if(!resolve)return;pending.delete(d.id);resolve(d);
  });
}
async function transferOutput(j,f,url,button){
  const id=j.id+'/'+f.name;
  if(transferred.has(id)||pending.has(id))return;
  button.disabled=true;button.textContent='جارٍ نقل التسجيل…';
  try{
    const r=await fetch(url,{cache:'no-store'});if(!r.ok)throw Error('تعذر قراءة الملف الناتج');
    const blob=await r.blob();if(blob.size!==f.size)throw Error('حجم الملف غير مطابق');
    const file=new File([blob],f.filename,{type:'audio/mpeg'});
    const result=await new Promise((resolve,reject)=>{
      const timer=setTimeout(()=>{pending.delete(id);reject(Error('لم تصل نتيجة النقل؛ تحقق من المكتبة قبل إعادة المحاولة.'));},45*60*1000);
      pending.set(id,d=>{clearTimeout(timer);resolve(d);});
      window.parent.postMessage({type:'ghiras-studio-transfer',nonce,id,file,title:j.title+(f.name.includes('-')?' · جزء '+(Number(f.name.match(/-(\d+)\.mp3$/)?.[1]||0)+1):''),source:j.source,seconds:f.seconds},parentOrigin);
    });
    if(!result.ok)throw Error(result.text);
    transferred.add(id);button.textContent='تم حفظ المسودة';note(result.text);
  }catch(e){button.disabled=false;button.textContent='رفع وحفظ مسودة';note(String(e.message||e));}
}
const selected=new Set(),rssSelected=new Set();
let state={jobs:[],files:[]},rss=[],busy=false,lastRender='';
const kind=()=>document.querySelector('input[name=kind]:checked').value;
const note=s=>$('message').textContent=s;
const make=(tag,text,cls)=>{const n=document.createElement(tag);if(text!==undefined)n.textContent=text;if(cls)n.className=cls;return n;};
function button(text,fn,alt=false){const b=make('button',text,alt?'alt':'');b.type='button';b.addEventListener('click',()=>void act(fn));return b;}
async function api(path,data,method='POST'){
  const headers={'X-Studio-Token':token};
  let body;
  if(data instanceof File){body=data;headers['Content-Type']='application/octet-stream';}else if(data!==undefined){body=JSON.stringify(data);headers['Content-Type']='application/json';}
  const r=await fetch(path,{method,headers,body,cache:'no-store'});
  const result=await r.json();
  if(!r.ok)throw Error(result.error||'HTTP '+r.status);return result;
}
async function act(fn){if(busy)return;busy=true;$('submit').disabled=true;$('files').disabled=true;$('rssLoad').disabled=true;try{await fn();await refresh();}catch(e){note(String(e.message||e));}finally{busy=false;$('submit').disabled=false;$('files').disabled=false;$('rssLoad').disabled=false;}}
function showSource(){
  const k=kind();$('fileBox').hidden=k!=='files';$('linkBox').hidden=k==='files';$('rssLoad').hidden=k!=='rss';$('rssItems').hidden=k!=='rss';
  $('linkHint').textContent=k==='youtube'?'فيديو منفرد؛ يتطلب yt-dlp وإذن التنزيل حسب شروط يوتيوب. لا توجد محاولة لتجاوز القيود.':k==='rss'?'اختر الحلقات من مصدر RSS يسمح بإعادة الاستخدام.':'رابط مباشر لملف صوت أو فيديو، دون تسجيل دخول أو تحويلات HTTP.';
}
for(const r of document.querySelectorAll('input[name=kind]'))r.addEventListener('change',showSource);
$('files').onchange=()=>void act(async()=>{
  const picked=Array.from($('files').files);$('files').value='';
  for(const file of picked){note('جارٍ نقل '+file.name+' إلى المحرك المحلي…');const f=await api('/api/input?name='+encodeURIComponent(file.name),file);selected.add(f.id);}
  note('الملفات جاهزة لاختيار إعدادات التحويل.');
});
$('rssLoad').onclick=()=>void act(async()=>{
  if(!$('rights').checked)throw Error('أكد الإذن أولًا');
  const data=await api('/api/rss',{url:$('source').value.trim(),rights:true});
  const xml=new DOMParser().parseFromString(data.xml,'application/xml');
  if(xml.querySelector('parsererror'))throw Error('مصدر RSS غير صالح');
  rss=[];rssSelected.clear();
  for(const item of Array.from(xml.querySelectorAll('item')).slice(0,100)){
    const url=item.querySelector('enclosure')?.getAttribute('url'),title=item.querySelector('title')?.textContent?.trim()||'حلقة';
    try{if(new URL(url).protocol==='https:')rss.push({url,title});}catch{}
  }
  const area=$('rssItems');area.replaceChildren();
  if(!rss.length){area.textContent='لا توجد روابط ملفات HTTPS في المصدر.';return;}
  for(const [i,item] of rss.entries()){const label=make('label'),check=make('input');check.type='checkbox';check.onchange=()=>check.checked?rssSelected.add(i):rssSelected.delete(i);label.append(check,document.createTextNode(' '+item.title));area.append(label);}
  note('اختر الحلقات المطلوبة (حتى 20 في الدفعة).');
});
function readOptions(){return {rights:$('rights').checked,qualities:Array.from($('qualities').querySelectorAll('input:checked'),c=>Number(c.value)),start:Number($('start').value),end:Number($('end').value),split:Number($('split').value),mono:$('mono').checked,normalize:$('normalize').checked,denoise:$('denoise').checked,silence:$('silence').checked};}
$('submit').onclick=()=>void act(async()=>{
  const options=readOptions(),k=kind(),title=$('title').value.trim();
  if(!options.rights||!options.qualities.length)throw Error('أكد الإذن واختر الجودة');
  let requests=[];
  if(k==='files'){
    const ids=state.files.filter(f=>selected.has(f.id)).map(f=>f.id);
    if(!ids.length)throw Error('اختر ملفًا واحدًا على الأقل');
    if($('merge').checked){if(ids.length>10)throw Error('حد الدمج 10 ملفات');requests=[{kind:k,fileIds:ids,title,options}];}
    else requests=ids.map(id=>({kind:k,fileIds:[id],title:ids.length===1?title:'',options}));
  }else if(k==='rss'){
    if(!rssSelected.size||rssSelected.size>20)throw Error('اختر من حلقة واحدة إلى 20 حلقة');
    requests=[...rssSelected].map(i=>({kind:'direct',source:rss[i].url,title:rss[i].title,options}));
  }else requests=[{kind:k,source:$('source').value.trim(),title,options}];
  let count=0;
  try{for(const request of requests){await api('/api/jobs',request);count++;}}finally{note('أضيفت '+count+' من '+requests.length+' مهام.');}
});
function renderInputs(){
  const area=$('inputs');area.replaceChildren();
  for(const f of state.files){const row=make('div',undefined,'toolbar'),label=make('label'),check=make('input');
    check.type='checkbox';check.checked=selected.has(f.id);check.onchange=()=>check.checked?selected.add(f.id):selected.delete(f.id);
    label.append(check,document.createTextNode(' '+f.name+' · '+(f.size/1048576).toFixed(1)+' MiB'));
    row.append(label,button('حذف',async()=>{if(confirm('حذف المدخل المحلي؟')){await api('/api/input/'+f.id+'/delete',{});selected.delete(f.id);}},true));area.append(row);
  }
}
const labels={queued:'في الانتظار',running:'جارٍ التحويل',done:'مكتملة',failed:'تعذرت',cancelled:'ملغاة'};
function renderJobs(){
  const area=$('jobs'),present=new Set(state.jobs.map(j=>j.id));
  for(const old of Array.from(area.children))if(!present.has(old.dataset.id))old.remove();
  if(!state.jobs.length){if(!area.children.length)area.textContent='لا توجد مهام بعد.';return;}
  if(area.childNodes[0]?.nodeType===3)area.replaceChildren();
  for(const j of state.jobs){
    const stamp=JSON.stringify(j);let row=Array.from(area.children).find(n=>n.dataset.id===j.id);
    if(row?.dataset.stamp===stamp)continue;
    if(!row){row=make('article',undefined,'job');row.dataset.id=j.id;area.append(row);}
    row.dataset.stamp=stamp;row.replaceChildren(make('strong',j.title),make('p',labels[j.status]+' · '+j.progress+'%'));
    const progress=make('progress');progress.max=100;progress.value=j.progress;row.append(progress);
    if(j.error)row.append(make('p',j.error,'muted'));
    if(j.source)row.append(make('p','المصدر: '+j.source,'muted'));
    const actions=make('div',undefined,'toolbar');
    if(['running','queued'].includes(j.status))actions.append(button('إلغاء',()=>api('/api/jobs/'+j.id+'/cancel',{}),true));
    if(['failed','cancelled'].includes(j.status))actions.append(button('إعادة المحاولة',()=>api('/api/jobs/'+j.id+'/retry',{})));
    if(!['running','queued'].includes(j.status))actions.append(button('حذف المهمة والنتائج',async()=>{if(confirm('هل تريد حذف النتائج المحلية لهذه المهمة؟'))await api('/api/jobs/'+j.id+'/delete',{});},true));
    row.append(actions);
    for(const f of j.outputs){const box=make('div',undefined,'out'),url='/api/output/'+j.id+'/'+encodeURIComponent(f.name)+'?token='+encodeURIComponent(token);
      const audio=make('audio');audio.controls=true;audio.preload='none';audio.src=url;
      const a=make('a','تنزيل MP3','action');a.href=url+'&download=1';a.download=f.filename;
      box.append(make('strong',f.filename),make('p',(f.size/1048576).toFixed(2)+' MiB · '+Math.round(f.seconds)+' ثانية'),audio,a);
      if(embedded){const b=make('button',transferred.has(j.id+'/'+f.name)?'تم حفظ المسودة':'رفع وحفظ مسودة');b.type='button';b.disabled=transferred.has(j.id+'/'+f.name);b.onclick=()=>void transferOutput(j,f,url,b);box.append(b);}
      row.append(box);
    }
  }
}
async function refresh(){const next=await api('/api/state',undefined,'GET');const stamp=JSON.stringify(next.files);state=next;if(stamp!==lastRender){lastRender=stamp;renderInputs();}renderJobs();}
$('refresh').onclick=()=>void act(async()=>{});
showSource();refresh().catch(e=>note(e.message));setInterval(()=>{if(!busy)refresh().catch(e=>note(e.message));},1500);
