export const bulkAdminScript = String.raw`
const bulkHelpers=createBulkQueueHelpers();
let bulkRows=[],bulkStop=false;
const bulkList=byId('bulkRows'),bulkMessage=byId('bulkMessage');
function bulkReport(value){bulkMessage.textContent=value;}
function readDuration(file){
  return new Promise(resolve=>{
    const audio=document.createElement('audio'),url=URL.createObjectURL(file);
    let finished=false;
    const finish=value=>{
      if(finished)return;
      finished=true;clearTimeout(timer);
      audio.onloadedmetadata=null;audio.onerror=null;
      audio.removeAttribute('src');audio.load();URL.revokeObjectURL(url);resolve(value);
    };
    const timer=setTimeout(()=>finish(''),8000);
    audio.preload='metadata';
    audio.onloadedmetadata=()=>{const n=Math.ceil(audio.duration);finish(Number.isFinite(n)&&n>=1&&n<=86400?String(n):'');};
    audio.onerror=()=>finish('');
    audio.src=url;
  });
}
function renderBulk(){
  bulkList.replaceChildren();
  for(const row of bulkRows){
    const article=document.createElement('article'),body=document.createElement('div'),name=document.createElement('strong'),info=document.createElement('p');
    body.className='summary';name.textContent=row.file.name;info.textContent=row.status+(row.key?' · تم رفع الملف':'');
    body.append(name,info);
    if(!row.invalid&&!row.saved){
      const fields=document.createElement('div');fields.className='fields';
      for(const [key,label,type] of [['title','العنوان','text'],['duration','المدة (ساعات:دقائق:ثوانٍ)','clock']]){
        const wrapper=document.createElement('label'),input=document.createElement('input');
        wrapper.textContent=label;input.type='text';input.value=type==='clock'?(row.durationText??formatDuration(Number(row.duration))):row[key];input.disabled=busy;
        if(type==='clock'){
          input.dir='ltr';input.placeholder='01:03:28';input.maxLength=8;
          input.oninput=()=>{row.durationText=input.value;const match=/^(\d{1,2}):([0-5]\d):([0-5]\d)$/.exec(input.value.trim());const n=match?Number(match[1])*3600+Number(match[2])*60+Number(match[3]):0;row.duration=n>=1&&n<=86400?String(n):'';};
        }else{input.maxLength=200;input.oninput=()=>row[key]=input.value;}
        wrapper.append(input);fields.append(wrapper);
      }
      body.append(fields);
    }
    const progress=document.createElement('progress');progress.max=100;progress.value=row.progress||0;progress.hidden=!row.uploading;
    body.append(progress);article.append(body);bulkList.append(article);
  }
  const complete=bulkRows.filter(row=>row.saved).length;
  byId('bulkCount').textContent=complete+' / '+bulkRows.length+' مسودة محفوظة';
}
function updateBulkControls(){
  for(const id of ['bulkFiles','bulkStart','bulkClear','bulkSpeaker','bulkCategory','bulkSeries'])byId(id).disabled=busy;
  byId('bulkStop').disabled=!busy||!byId('bulkPanel').classList.contains('bulk-running');
  byId('bulkStart').disabled=busy||!bulkRows.some(row=>!row.invalid&&!row.saved);
  byId('bulkClear').disabled=busy||!bulkRows.length;
}
byId('bulkFiles').onchange=()=>{
  const files=Array.from(byId('bulkFiles').files);
  byId('bulkFiles').value='';
  if(!files.length||busy)return;
  if(bulkRows.length){bulkReport('أفرغ القائمة أولًا أو أكمل الدفعة الحالية.');return;}
  if(files.length>bulkHelpers.maxFiles){bulkReport('اختر 20 ملفًا أو أقل في الدفعة الواحدة.');return;}
  perform(async()=>{
    bulkRows=files.map(file=>{
      const info=bulkHelpers.inspectFile(file);
      return {file,id:newId(),title:info.title||'',duration:'',extension:info.extension,mime:info.mime,
        key:'',saved:false,invalid:!!info.error,status:info.error||'قراءة بيانات الملف',progress:0,uploading:false};
    });
    renderBulk();
    for(const row of bulkRows){
      if(row.invalid)continue;
      row.duration=await readDuration(row.file);
      row.status=row.duration?'جاهز للحفظ كمسودة':'أدخل المدة يدويًا';
      renderBulk();
    }
    bulkReport('راجع العناوين والمدد واختر البيانات المشتركة، ثم ابدأ الرفع.');
  }).finally(()=>renderBulk());
};
function uploadBulkFile(row){
  return new Promise((resolve,reject)=>{
    const xhr=new XMLHttpRequest();xhr.open('PUT','/admin/api/upload/'+row.extension);
    xhr.setRequestHeader('Authorization','Bearer '+token.value.trim());
    xhr.setRequestHeader('Content-Type',row.mime);
    xhr.setRequestHeader('X-Ghiras-Upload-Size',String(row.file.size));
    xhr.timeout=180000;
    xhr.upload.onprogress=e=>{if(e.lengthComputable){row.progress=Math.round(e.loaded/e.total*100);renderBulk();}};
    xhr.onload=()=>{try{
      const data=JSON.parse(xhr.responseText);
      if(xhr.status!==201)throw Error(uploadError(data.error,xhr.status));
      if(typeof data.audio_key!=='string'||!data.audio_key)throw Error('لم يُرجع الخادم مفتاح الملف');
      resolve(data.audio_key);
    }catch(e){reject(e);}};
    xhr.onerror=()=>reject(Error('تعذر الاتصال أثناء الرفع'));
    xhr.ontimeout=()=>reject(Error('انتهت مهلة الرفع'));
    xhr.send(row.file);
  });
}
byId('bulkStart').onclick=()=>{
  if(busy)return;
  if(!token.value.trim()){bulkReport('أدخل مفتاح الإدارة واتصل أولًا.');return;}
  const common={speaker:byId('bulkSpeaker').value.trim(),category:byId('bulkCategory').value,series:byId('bulkSeries').value.trim()};
  bulkStop=false;byId('bulkPanel').classList.add('bulk-running');
  perform(async()=>{
    bulkReport('يتم رفع الملفات بالتتابع وحفظها كمسودات فقط.');
    for(const row of bulkRows){
      if(bulkStop)break;
      if(row.invalid||row.saved)continue;
      try{
        // Validate before sending bytes, using a temporary key only for validation.
        bulkHelpers.draftPayload({...row,key:row.key||'pending'},common);
        if(!row.key){
          row.uploading=true;row.status='جارٍ الرفع';row.progress=0;renderBulk();
          row.key=await uploadBulkFile(row);
        }
        row.uploading=false;row.status='جارٍ حفظ المسودة';renderBulk();
        await api('draft',bulkHelpers.draftPayload(row,common));
        row.saved=true;row.status='حُفظت مسودة — تحتاج مراجعة';
      }catch(e){row.status='تعذر الإكمال: '+String(e.message||e);}
      finally{row.uploading=false;renderBulk();}
    }
    bulkReport(bulkStop?'توقف بعد إكمال الملف الحالي. يمكنك متابعة الباقي.':'انتهت المحاولة. راجع الحالات؛ إعادة المحاولة تتجاوز المسودات المحفوظة.');
    try{page=1;await refresh();}catch(e){report(e);}
  }).finally(()=>{byId('bulkPanel').classList.remove('bulk-running');renderBulk();updateBulkControls();});
};
byId('bulkStop').onclick=()=>{bulkStop=true;bulkReport('سيتم التوقف بعد انتهاء الملف الحالي.');};
byId('bulkClear').onclick=()=>{
  if(busy)return;
  if(bulkRows.some(row=>!row.saved&&row.key)&&!confirm('توجد ملفات مرفوعة بلا مسودة مؤكدة. إفراغ القائمة لا يحذفها من التخزين. متابعة؟'))return;
  bulkRows=[];renderBulk();updateBulkControls();bulkReport('القائمة فارغة.');
};
`;
