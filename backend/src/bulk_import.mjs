// Pure queue helpers used by the administrative browser script.
// The function's source is embedded in the admin page; no external script or dependency.
export function createBulkQueueHelpers() {
  const types={mp3:'audio/mpeg',m4a:'audio/mp4',aac:'audio/aac',wav:'audio/wav',flac:'audio/flac'};
  const maxFiles=20, maxBytes=25*1024*1024;
  function inspectFile(file) {
    const dot=file.name.lastIndexOf('.');
    const extension=dot>=0?file.name.slice(dot+1).toLowerCase():'';
    const title=(dot>0?file.name.slice(0,dot):file.name).trim().slice(0,200);
    if(!Object.hasOwn(types,extension))return {error:'صيغة غير مدعومة'};
    if(!Number.isSafeInteger(file.size)||file.size<1||file.size>maxBytes)return {error:'حجم الملف خارج الحد المسموح'};
    if(!title)return {error:'اسم الملف فارغ'};
    return {title,extension,mime:types[extension]};
  }
  function draftPayload(row,common) {
    const title=row.title.trim();
    const duration=Number(row.duration);
    if(!title||title.length>200||!Number.isSafeInteger(duration)||duration<1||duration>86400||!row.key)throw Error('راجع العنوان والمدة والرفع');
    return {id:row.id,title,duration_seconds:duration,audio_key:row.key,
      speaker:common.speaker,category_id:common.category,series_title:common.series,
      series_number:0,description:'',source_url:'',rights_reference:'',revision:'',
      rights_approved:false,music_free:false,ads_free:false,reviewed:false,download_allowed:false};
  }
  return {inspectFile,draftPayload,maxFiles,maxBytes};
}
