export const coverAdminScript = String.raw`
let coverTarget=null,coverPreviewUrl=null,coverBlob=null,coverGeneration=0;
function resetCover(){
  coverGeneration++;
  if(coverPreviewUrl)URL.revokeObjectURL(coverPreviewUrl);
  coverPreviewUrl=null;coverBlob=null;coverTarget=null;
  byId('coverFile').value='';byId('coverImage').removeAttribute('src');byId('coverImage').hidden=true;
  byId('coverRights').checked=false;byId('coverMessage').textContent='';byId('coverTitle').textContent='أغلفة الصوتيات';
  updateCoverControls();
}
function openCover(row){
  if(busy)return;
  resetCover();coverTarget=row;byId('coverTitle').textContent='غلاف: '+row.title;
  showPanel('coverPanel');updateCoverControls();
}
function updateCoverControls(){
  byId('coverFile').disabled=busy||!coverTarget;
  byId('coverRights').disabled=busy||!coverTarget;
  byId('coverSave').disabled=busy||!coverTarget||!coverBlob||!byId('coverRights').checked;
  byId('coverRemove').disabled=busy||!coverTarget||!coverTarget.cover_key;
}
byId('coverRights').onchange=updateCoverControls;
byId('coverFile').onchange=async()=>{
  const file=byId('coverFile').files[0],generation=++coverGeneration;
  coverBlob=null;byId('coverRights').checked=false;byId('coverImage').hidden=true;
  if(coverPreviewUrl)URL.revokeObjectURL(coverPreviewUrl);coverPreviewUrl=null;
  updateCoverControls();if(!file)return;
  let bitmap;
  try{
    if(!['image/jpeg','image/png','image/webp'].includes(file.type)||file.size>8*1024*1024)throw Error('اختر صورة JPG أو PNG أو WebP حتى 8 MiB.');
    bitmap=await createImageBitmap(file);
    if(bitmap.width<1||bitmap.height<1||bitmap.width*bitmap.height>24000000)throw Error('أبعاد الصورة كبيرة جدًا.');
    const canvas=document.createElement('canvas');canvas.width=canvas.height=512;
    const ctx=canvas.getContext('2d'),side=Math.min(bitmap.width,bitmap.height);
    ctx.fillStyle='#f8f6ef';ctx.fillRect(0,0,512,512);
    ctx.drawImage(bitmap,(bitmap.width-side)/2,(bitmap.height-side)/2,side,side,0,0,512,512);
    const blob=await new Promise(resolve=>canvas.toBlob(resolve,'image/jpeg',0.85));
    if(!blob||blob.size>512*1024)throw Error('تعذر تجهيز الصورة ضمن الحد المسموح.');
    if(generation!==coverGeneration)return;
    coverBlob=blob;coverPreviewUrl=URL.createObjectURL(blob);
    byId('coverImage').src=coverPreviewUrl;byId('coverImage').hidden=false;
    byId('coverMessage').textContent='تم تجهيز غلاف مربع. تحقق من المعاينة وحقوق الاستخدام.';
  }catch(e){if(generation===coverGeneration)byId('coverMessage').textContent=e.message;}
  finally{bitmap?.close();updateCoverControls();}
};
byId('coverSave').onclick=()=>perform(async()=>{
  if(!coverTarget||!coverBlob||!byId('coverRights').checked)return;
  try{
    const r=await fetch('/admin/api/cover/'+encodeURIComponent(coverTarget.id),{method:'PUT',
      headers:{Authorization:'Bearer '+token.value.trim(),'Content-Type':'image/jpeg','X-Ghiras-Revision':coverTarget.revision||'','X-Ghiras-Cover-Rights':'confirmed'},
      body:coverBlob,signal:AbortSignal.timeout(60000)});
    const data=await r.json();if(!r.ok)throw Error(apiError(data,r.status));
    resetCover();showPanel('libraryPanel');await refresh();message.textContent='تم حفظ الغلاف.';
  }catch(e){byId('coverMessage').textContent=e.message;throw e;}
});
byId('coverRemove').onclick=()=>perform(async()=>{
  if(!coverTarget||!confirm('إزالة الغلاف من الصوتية؟ لن يُحذف الملف من التخزين الآن.'))return;
  await api('cover/'+encodeURIComponent(coverTarget.id),{revision:coverTarget.revision||''});
  resetCover();showPanel('libraryPanel');await refresh();message.textContent='تمت إزالة الغلاف.';
});
`;
