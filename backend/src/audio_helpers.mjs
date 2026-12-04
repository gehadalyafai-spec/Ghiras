const json = (body, status=200) => new Response(JSON.stringify(body), {status, headers:{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff'}});
const error = (message,status) => json({error:message},status);

export function parseRange(value,size) {
  if (!value) return null;
  const m = /^bytes=(\d*)-(\d*)$/.exec(value);
  if (!m || (!m[1] && !m[2]) || size<=0) throw new Error('range');
  const first = m[1] ? Number(m[1]) : null;
  const last = m[2] ? Number(m[2]) : null;
  if ((first!==null && !Number.isSafeInteger(first)) || (last!==null && !Number.isSafeInteger(last))) throw new Error('range');
  const start = first===null ? Math.max(0,size-last) : first;
  const end = first===null || last===null ? size-1 : Math.min(last,size-1);
  if (start<0 || start>=size || end<start) throw new Error('range');
  return {offset:start,length:end-start+1};
}


export function audioType(key) {return ({mp3:'audio/mpeg',m4a:'audio/mp4',aac:'audio/aac',wav:'audio/wav',flac:'audio/flac'})[key.split('.').pop()] || 'application/octet-stream';}
export const MAX_UPLOAD_BYTES = 25 * 1024 * 1024;
const uploadTypes = {mp3:['audio/mpeg','audio/mp3'],m4a:['audio/mp4','audio/x-m4a'],aac:['audio/aac'],wav:['audio/wav','audio/x-wav','audio/wave'],flac:['audio/flac','audio/x-flac']};
export async function uploadAudio(request,env,extension) {
  if (!Object.hasOwn(uploadTypes,extension)) return error('unsupported extension',415);
  const mime=(request.headers.get('Content-Type')||'').split(';')[0].trim().toLowerCase();
  if (!uploadTypes[extension].includes(mime)) return error('unsupported audio type',415);
  const httpLength=request.headers.get('Content-Length');
  const clientLength=request.headers.get('X-Ghiras-Upload-Size');
  const length=Number(httpLength??clientLength);
  if(!Number.isSafeInteger(length)||length<1) return error('content length required',411);
  if(clientLength!==null&&Number(clientLength)!==length) return error('invalid upload length',400);
  if(length>MAX_UPLOAD_BYTES) return error('file too large',413);
  const reader=request.body?.getReader();
  if(!reader) return error('empty audio',400);
  const bytes=new Uint8Array(length);
  let offset=0;
  try{
    while(true){
      const {done,value}=await reader.read();
      if(done) break;
      if(offset+value.byteLength>length){await reader.cancel();return error('invalid upload length',400);}
      bytes.set(value,offset);offset+=value.byteLength;
    }
  }finally{reader.releaseLock();}
  if(offset!==length)return error('incomplete upload',400);
  // Each upload gets an immutable key. Never overwrite an existing recording.
  const key='audio/'+crypto.randomUUID()+'.'+extension;
  const stored=await env.AUDIO.put(key,bytes,{httpMetadata:{contentType:audioType(key)},onlyIf:{etagDoesNotMatch:'*'}});
  if(!stored)return error('upload conflict',409);
  return json({audio_key:key,size:offset},201);
}
