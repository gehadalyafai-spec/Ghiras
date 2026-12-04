import { adminHtml } from './admin.mjs';

const visible = "e.status='published' AND e.rights_status='approved' AND length(trim(e.rights_reference))>0 AND e.reviewed=1 AND e.music_free=1 AND e.ads_free=1 AND e.audio_key IS NOT NULL AND e.duration_seconds>0";
const publicFields = "e.id,e.title,e.description,e.duration_seconds,e.download_allowed,s.name AS speaker,e.series_title,e.series_number,c.name AS category";
const idPattern = /^[a-zA-Z0-9_-]{1,80}$/;
const audioPattern = /^audio\/[a-zA-Z0-9_-]{1,80}\.(mp3|m4a|aac|wav|flac)$/;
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

async function authorized(request,env) {
  if (typeof env.ADMIN_TOKEN!=='string' || env.ADMIN_TOKEN.length<32 || env.ADMIN_TOKEN.startsWith('replace-with-')) return false;
  const header = request.headers.get('Authorization') || '';
  if (!header.startsWith('Bearer ')) return false;
  const encoder = new TextEncoder();
  const hash = async value => new Uint8Array(await crypto.subtle.digest('SHA-256',encoder.encode(value)));
  const a=await hash(header.slice(7)), b=await hash(env.ADMIN_TOKEN);
  let diff=0; for(let i=0;i<a.length;i++) diff |= a[i]^b[i];
  return diff===0;
}
function str(value,max,required=false) {
  if (typeof value!=='string' || value.trim().length>max || (required&&!value.trim())) throw new Error('invalid input');
  return value.trim();
}
async function body(request) {
  if (!(request.headers.get('Content-Type')||'').includes('application/json')) throw new Error('invalid input');
  const reader=request.body?.getReader(); if(!reader) throw new Error('invalid input');
  const decoder=new TextDecoder(); let text='',size=0;
  try {
    while(true){const {done,value}=await reader.read();if(done)break;size+=value.byteLength;if(size>32768){await reader.cancel();throw new Error('invalid input');}text+=decoder.decode(value,{stream:true});}
    text+=decoder.decode();
  } finally {reader.releaseLock();}
  const parsed=JSON.parse(text);if(!parsed||typeof parsed!=='object'||Array.isArray(parsed))throw new Error('invalid input');return parsed;
}
function audioType(key) {return ({mp3:'audio/mpeg',m4a:'audio/mp4',aac:'audio/aac',wav:'audio/wav',flac:'audio/flac'})[key.split('.').pop()] || 'application/octet-stream';}
export const MAX_UPLOAD_BYTES = 25 * 1024 * 1024;
const uploadTypes = {mp3:['audio/mpeg','audio/mp3'],m4a:['audio/mp4','audio/x-m4a'],aac:['audio/aac'],wav:['audio/wav','audio/x-wav','audio/wave'],flac:['audio/flac','audio/x-flac']};
export async function uploadAudio(request,env,extension) {
  if (!Object.hasOwn(uploadTypes,extension)) return error('unsupported extension',415);
  const mime=(request.headers.get('Content-Type')||'').split(';')[0].trim().toLowerCase();
  if (!uploadTypes[extension].includes(mime)) return error('unsupported audio type',415);
  const length=Number(request.headers.get('Content-Length'));
  if(!Number.isSafeInteger(length)||length<1) return error('content length required',411);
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
function publicEpisode(row) {
  return {id:row.id,title:row.title,description:row.description,duration_seconds:row.duration_seconds,speaker:row.speaker||'',category:row.category||'',series_title:row.series_title||'',series_number:row.series_number||0,download_allowed:row.download_allowed===1,audio_path:'/v1/audio/'+row.id,download_path:row.download_allowed===1?'/v1/download/'+row.id:null};
}
async function audio(request,env,id,download) {
  const row=await env.DB.prepare('SELECT e.audio_key,e.download_allowed FROM episodes e WHERE e.id=? AND '+visible).bind(id).first();
  if (!row || (download&&row.download_allowed!==1)) return error('not found',404);
  const head=await env.AUDIO.head(row.audio_key);
  if (!head) return error('not found',404);
  const headers=new Headers({'Accept-Ranges':'bytes','Content-Type':audioType(row.audio_key),'Cache-Control':'no-store','X-Content-Type-Options':'nosniff'});
  if(download) headers.set('Content-Disposition','attachment');
  let range;
  try{range=parseRange(request.headers.get('Range'),head.size);}catch{headers.set('Content-Range','bytes */'+head.size);return new Response(null,{status:416,headers});}
  if(range)headers.set('Content-Range','bytes '+range.offset+'-'+(range.offset+range.length-1)+'/'+head.size);
  headers.set('Content-Length',String(range?range.length:head.size));
  if(request.method==='HEAD')return new Response(null,{status:range?206:200,headers});
  const obj=await env.AUDIO.get(row.audio_key,range?{range}:undefined);
  if(!obj)return error('not found',404);
  return new Response(obj.body,{status:range?206:200,headers});
}
async function admin(request,env,path) {
  if(!await authorized(request,env))return error('unauthorized',401);
  const upload=/^\/admin\/api\/upload\/(mp3|m4a|aac|wav|flac)$/.exec(path);
  if(upload&&request.method==='PUT') return await uploadAudio(request,env,upload[1]);
  if(path==='/admin/api/overview'&&request.method==='GET'){
    const counts=await env.DB.prepare("SELECT COUNT(*) AS total,COALESCE(SUM(status='draft'),0) AS drafts,COALESCE(SUM(status='published'),0) AS published,COALESCE(SUM(status='withdrawn'),0) AS withdrawn,COALESCE(SUM(status='draft' AND (rights_status<>'approved' OR reviewed<>1 OR music_free<>1 OR ads_free<>1 OR COALESCE(trim(rights_reference),'')='')),0) AS pending FROM episodes").first();
    const {results}=await env.DB.prepare('SELECT id,name FROM categories ORDER BY name').all();
    return json({counts,categories:results});
  }
  if(path==='/admin/api/episodes'&&request.method==='GET'){
    const params=new URL(request.url).searchParams;
    const page=Number(params.get('page')||1), status=params.get('status')||'', q=(params.get('q')||'').trim();
    if(!Number.isInteger(page)||page<1||page>500||q.length>120||!['','draft','published','withdrawn'].includes(status))return error('invalid filter',400);
    const {results}=await env.DB.prepare("SELECT e.*,s.name AS speaker,c.name AS category FROM episodes e LEFT JOIN speakers s ON e.speaker_id=s.id LEFT JOIN categories c ON e.category_id=c.id WHERE (?='' OR e.status=?) AND (?='' OR instr(e.title,?)>0 OR instr(COALESCE(s.name,''),?)>0 OR instr(e.series_title,?)>0) ORDER BY e.id DESC LIMIT 31 OFFSET ?").bind(status,status,q,q,q,q,(page-1)*30).all();
    return json({items:results.slice(0,30),next_page:results.length>30?page+1:null});
  }
  if(path==='/admin/api/draft'&&request.method==='POST'){
    let data;
    try{
      const v=await body(request);
      const id=str(v.id,80,true),title=str(v.title,200,true),speaker=str(v.speaker||'',150),description=str(v.description||'',3000),key=str(v.audio_key,100,true),rights=str(v.rights_reference||'',1000),source=str(v.source_url||'',1000);
      if(!idPattern.test(id)||!audioPattern.test(key)||!Number.isSafeInteger(v.duration_seconds)||v.duration_seconds<1||v.duration_seconds>86400)throw new Error('invalid input');
      if(source&&new URL(source).protocol!=='https:')throw new Error('invalid input');
      const category=str(v.category_id||'',80), series=str(v.series_title||'',150), number=v.series_number??0, revision=str(v.revision||'',80);
      if(!Number.isInteger(number)||number<0||number>9999||(!series&&number!==0))throw new Error('invalid series');
      data={id,title,speaker,description,key,rights,source,category,series,number,revision,duration:v.duration_seconds,approved:v.rights_approved===true?1:0,music:v.music_free===true?1:0,ads:v.ads_free===true?1:0,reviewed:v.reviewed===true?1:0,download:v.download_allowed===true?1:0};
    }catch{return error('invalid draft',400);}
    const v=data;
    if(v.category&&!await env.DB.prepare('SELECT id FROM categories WHERE id=?').bind(v.category).first())return error('invalid category',400);
    const old=await env.DB.prepare('SELECT status,revision,audio_key FROM episodes WHERE id=?').bind(v.id).first();
    if(old?.status==='published')return error('withdraw before editing',409);
    if(old&&old.revision!==v.revision)return error('draft changed; reload',409);
    if(!old&&v.revision)return error('draft no longer exists',409);
    const statements=[];
    // Exact speaker identity: same trimmed name reuses the same ID.
    let speakerId=null;
    if(v.speaker){
      const hash=new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(v.speaker)));
      speakerId='speaker-'+Array.from(hash,x=>x.toString(16).padStart(2,'0')).join('');
      statements.push(env.DB.prepare('INSERT OR IGNORE INTO speakers(id,name) VALUES (?,?)').bind(speakerId,v.speaker));
    }
    const revision=crypto.randomUUID();
    // A replacement recording requires a separate review after saving.
    const changed=old&&old.audio_key!==v.key;
    const values=[v.title,speakerId,v.description,v.duration,v.source||null,v.key,changed?'pending':v.approved?'approved':'pending',v.rights||null,changed?0:v.download,changed?0:v.music,changed?0:v.ads,changed?0:v.reviewed,v.category||null,v.series,v.number,revision];
    if(old){
      statements.push(env.DB.prepare("UPDATE episodes SET title=?,speaker_id=?,description=?,duration_seconds=?,source_url=?,audio_key=?,rights_status=?,rights_reference=?,download_allowed=?,music_free=?,ads_free=?,reviewed=?,category_id=?,series_title=?,series_number=?,revision=?,status='draft' WHERE id=? AND revision=? AND status<>'published'").bind(...values,v.id,v.revision));
    }else{
      statements.push(env.DB.prepare("INSERT INTO episodes(title,speaker_id,description,duration_seconds,source_url,audio_key,rights_status,rights_reference,download_allowed,music_free,ads_free,reviewed,category_id,series_title,series_number,revision,id,status) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?, 'draft') ON CONFLICT(id) DO NOTHING").bind(...values,v.id));
    }
    const results=await env.DB.batch(statements);
    if(results[results.length-1].meta.changes!==1)return error('conflicting update',409);
    return json({ok:true});
  }
  const match=/^\/admin\/api\/(publish|withdraw)\/([a-zA-Z0-9_-]{1,80})$/.exec(path);
  if(match&&request.method==='POST'){
    const [,action,id]=match;
    let revision;
    try { const data=await body(request); revision=str(data.revision,80); } catch { return error('revision required',400); }
    if(action==='withdraw'){
      const r=await env.DB.prepare("UPDATE episodes SET status='withdrawn',revision=? WHERE id=? AND status='published' AND revision=?").bind(crypto.randomUUID(),id,revision).run();
      return r.meta.changes?json({ok:true}):error('not found',404);
    }
    const row=await env.DB.prepare("SELECT * FROM episodes WHERE id=? AND status='draft'").bind(id).first();
    if(!row)return error('draft not found',404);
    if(row.revision!==revision)return error('draft changed; reload',409);
    if(row.rights_status!=='approved'||!row.rights_reference?.trim()||row.music_free!==1||row.ads_free!==1||row.reviewed!==1||!row.audio_key||!row.duration_seconds)return error('review and rights required',409);
    const object=await env.AUDIO.head(row.audio_key);
    if(!object||object.size===0)return error('audio missing',409);
    const r=await env.DB.prepare("UPDATE episodes SET status='published',revision=? WHERE id=? AND revision=? AND status='draft' AND audio_key=? AND rights_reference=? AND rights_status='approved' AND reviewed=1 AND music_free=1 AND ads_free=1 AND duration_seconds>0").bind(crypto.randomUUID(),id,row.revision,row.audio_key,row.rights_reference).run();
    return r.meta.changes?json({ok:true}):error('draft changed',409);
  }
  return error('not found',404);
}
export default {async fetch(request,env){
  try{
    const url=new URL(request.url),path=url.pathname;
    if(path==='/admin'&&request.method==='GET')return new Response(adminHtml,{headers:{'Content-Type':'text/html; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff','Referrer-Policy':'no-referrer','X-Frame-Options':'DENY','Content-Security-Policy':"default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; connect-src 'self'; form-action 'none'; base-uri 'none'; frame-ancestors 'none'"}});
    if(path.startsWith('/admin/api/'))return await admin(request,env,path);
    if(path==='/v1/health'&&request.method==='GET')return json({ok:true,version:1});
    if(path==='/v1/episodes'&&request.method==='GET'){
      const page=Number(url.searchParams.get('page')||1);
      if(!Number.isInteger(page)||page<1||page>500)return error('invalid page',400);
      const {results}=await env.DB.prepare('SELECT '+publicFields+' FROM episodes e LEFT JOIN speakers s ON e.speaker_id=s.id LEFT JOIN categories c ON e.category_id=c.id WHERE '+visible+' ORDER BY e.id DESC LIMIT 31 OFFSET ?').bind((page-1)*30).all();
      return json({items:results.slice(0,30).map(publicEpisode),next_page:results.length>30?page+1:null});
    }
    const match=/^\/v1\/(audio|download)\/([a-zA-Z0-9_-]{1,80})$/.exec(path);
    if(match&&(request.method==='GET'||request.method==='HEAD'))return await audio(request,env,match[2],match[1]==='download');
    return error('not found',404);
  }catch(e){console.error('Ghiras request failed',e?.name||'Error');return error('server error',500);}
}};
