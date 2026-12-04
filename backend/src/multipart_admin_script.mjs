export const multipartAdminScript = String.raw`
let largeUpload=null;
const LARGE_AUDIO_LIMIT=200*1024*1024;
function resetLargeUpload(){largeUpload=null;updateLargeControls();}
function updateLargeControls(){
  byId('cancelLargeUpload').disabled=busy||!largeUpload;
  byId('cancelLargeUpload').hidden=!largeUpload;
  token.disabled=busy||!!largeUpload;
}
function discardLargeUpload(){
  if(largeUpload&&!confirm('توجد جلسة رفع مجزأ غير مكتملة. تركها لا يحذف الأجزاء فورًا؛ يمكن إلغاؤها من زر الإلغاء قبل تغيير الملف. متابعة؟'))return false;
  resetLargeUpload();return true;
}
async function largeRequest(action,state,body,method='POST',number){
  const headers={Authorization:'Bearer '+token.value.trim(),'Content-Type':method==='PUT'?'application/octet-stream':'application/json'};
  if(state)headers['X-Ghiras-Upload-Session']=state.session;
  const path='/admin/api/multipart/'+action+(number===undefined?'':'?number='+number);
  const r=await fetch(path,{method,headers,body:method==='PUT'?body:JSON.stringify(body||{}),
    cache:'no-store',signal:AbortSignal.timeout(method==='PUT'?180000:60000)});
  const data=await r.json();
  if(!r.ok)throw Error(apiError(data,r.status));
  return data;
}
async function uploadLargeAudio(file,extension,progress){
  if(!largeUpload){
    const start=await largeRequest('start',null,{size:file.size,extension});
    if(typeof start.session!=='string'||start.part_bytes!==8*1024*1024||start.parts!==Math.ceil(file.size/start.part_bytes))throw Error('جلسة رفع غير صالحة.');
    largeUpload={file,session:start.session,partBytes:start.part_bytes,total:start.parts,parts:[]};
  }
  const state=largeUpload;
  if(state.file!==file)throw Error('اختر الملف نفسه أو ألغِ جلسة الرفع القديمة.');
  for(let number=state.parts.length+1;number<=state.total;number++){
    const begin=(number-1)*state.partBytes,end=Math.min(file.size,begin+state.partBytes);
    progress.value=begin/file.size*100;
    uploadStatus('رفع الجزء '+number+' من '+state.total+' · '+Math.round(progress.value)+'%');
    const part=await largeRequest('part',state,file.slice(begin,end),'PUT',number);
    if(part.partNumber!==number||typeof part.etag!=='string'||!part.etag)throw Error('لم يؤكد الخادم الجزء المرفوع.');
    state.parts.push({partNumber:part.partNumber,etag:part.etag});
    progress.value=end/file.size*100;
  }
  uploadStatus('جارٍ تجميع الأجزاء والتحقق من الحجم...');
  const result=await largeRequest('complete',state,{parts:state.parts});
  if(typeof result.audio_key!=='string'||result.size!==file.size)throw Error('لم يتأكد اكتمال الملف.');
  resetLargeUpload();
  return result;
}
byId('cancelLargeUpload').onclick=()=>perform(async()=>{
  if(!largeUpload||!confirm('إلغاء الأجزاء غير المكتملة؟ لا يحذف هذا أي ملف صوتي مكتمل.'))return;
  try{await largeRequest('abort',largeUpload,{});resetLargeUpload();uploadStatus('ألغيت جلسة الرفع.');}
  catch(e){uploadStatus(e.message,true);throw e;}
});
`;
