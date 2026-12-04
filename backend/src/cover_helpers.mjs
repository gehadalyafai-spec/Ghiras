export const MAX_COVER_BYTES=512*1024;
const coverPattern=/^covers\/[a-zA-Z0-9_-]{1,80}\.jpg$/;
export function validCoverKey(key){return typeof key==='string'&&coverPattern.test(key);}
// Inspect JPEG frame dimensions. This is a bounded format check, not a full decoder.
export function jpegDimensions(bytes){
  if(bytes.length<12||bytes[0]!==255||bytes[1]!==216||bytes.at(-2)!==255||bytes.at(-1)!==217)return null;
  let offset=2;
  while(offset+3<bytes.length){
    if(bytes[offset++]!==255)return null;
    while(offset<bytes.length&&bytes[offset]===255)offset++;
    const marker=bytes[offset++];
    if(marker===218||marker===217)return null;
    if(offset+2>bytes.length)return null;
    const length=bytes[offset]*256+bytes[offset+1];
    if(length<2||offset+length>bytes.length)return null;
    if([192,193,194].includes(marker)){
      if(length<8||bytes[offset+2]!==8)return null;
      const height=bytes[offset+3]*256+bytes[offset+4],width=bytes[offset+5]*256+bytes[offset+6];
      return width>0&&height>0?{width,height}:null;
    }
    offset+=length;
  }
  return null;
}
const json=(body,status)=>new Response(JSON.stringify(body),{status,headers:{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff'}});
export async function uploadCover(request,env,id){
  const revision=request.headers.get('X-Ghiras-Revision')||'';
  if(revision.length>80||request.headers.get('X-Ghiras-Cover-Rights')!=='confirmed')return json({error:'cover rights required'},400);
  if(request.headers.get('Content-Type')!=='image/jpeg')return json({error:'invalid cover'},415);
  const row=await env.DB.prepare('SELECT revision FROM episodes WHERE id=?').bind(id).first();
  if(!row||row.revision!==revision)return json({error:'draft changed; reload'},409);
  const reader=request.body?.getReader();
  if(!reader)return json({error:'invalid cover'},400);
  const bytes=new Uint8Array(MAX_COVER_BYTES);
  let size=0;
  try{
    while(true){const {done,value}=await reader.read();if(done)break;
      if(size+value.byteLength>MAX_COVER_BYTES){await reader.cancel();return json({error:'cover too large'},413);}
      bytes.set(value,size);size+=value.byteLength;
    }
  }finally{reader.releaseLock();}
  const payload=bytes.subarray(0,size),dims=jpegDimensions(payload);
  if(!dims||dims.width!==512||dims.height!==512)return json({error:'invalid cover'},400);
  const key='covers/'+crypto.randomUUID()+'.jpg';
  const stored=await env.AUDIO.put(key,payload,{httpMetadata:{contentType:'image/jpeg'},onlyIf:{etagDoesNotMatch:'*'}});
  if(!stored)return json({error:'upload conflict'},409);
  const result=await env.DB.prepare('UPDATE episodes SET cover_key=?,revision=? WHERE id=? AND revision=?').bind(key,crypto.randomUUID(),id,revision).run();
  // On conflict leave immutable object for later administrative audit. Never delete on an ambiguous write.
  return result.meta.changes===1?json({ok:true},201):json({error:'draft changed; reload'},409);
}
export async function serveCover(request,env,id,visible){
  const row=await env.DB.prepare('SELECT e.cover_key FROM episodes e WHERE e.id=? AND '+visible).bind(id).first();
  if(!row||!validCoverKey(row.cover_key))return json({error:'not found'},404);
  const object=request.method==='HEAD'?await env.AUDIO.head(row.cover_key):await env.AUDIO.get(row.cover_key);
  if(!object||object.size<1||object.size>MAX_COVER_BYTES)return json({error:'not found'},404);
  return new Response(request.method==='HEAD'?null:object.body,{headers:{'Content-Type':'image/jpeg','Content-Length':String(object.size),'Cache-Control':'no-store','X-Content-Type-Options':'nosniff','Content-Security-Policy':"default-src 'none'"}});
}
