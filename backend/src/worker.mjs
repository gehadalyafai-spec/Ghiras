import { adminHtml } from './admin.mjs';

const visible = "e.status='published' AND e.rights_status='approved' AND length(trim(e.rights_reference))>0 AND e.reviewed=1 AND e.music_free=1 AND e.ads_free=1 AND e.audio_key IS NOT NULL AND e.duration_seconds>0";
const publicFields = "e.id,e.title,e.description,e.duration_seconds,e.download_allowed,s.name AS speaker";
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
function publicEpisode(row) {
  return {id:row.id,title:row.title,description:row.description,duration_seconds:row.duration_seconds,speaker:row.speaker||'',download_allowed:row.download_allowed===1,audio_path:'/v1/audio/'+row.id,download_path:row.download_allowed===1?'/v1/download/'+row.id:null};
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
  if(path==='/admin/api/episodes'&&request.method==='GET'){
    const {results}=await env.DB.prepare('SELECT e.*,s.name AS speaker FROM episodes e LEFT JOIN speakers s ON e.speaker_id=s.id ORDER BY e.id DESC LIMIT 200').all();
    return json({items:results});
  }
  if(path==='/admin/api/draft'&&request.method==='POST'){
    let data;
    try{
      const v=await body(request);
      const id=str(v.id,80,true),title=str(v.title,200,true),speaker=str(v.speaker||'',150),description=str(v.description||'',3000),key=str(v.audio_key,100,true),rights=str(v.rights_reference||'',1000),source=str(v.source_url||'',1000);
      if(!idPattern.test(id)||!audioPattern.test(key)||!Number.isSafeInteger(v.duration_seconds)||v.duration_seconds<1||v.duration_seconds>86400)throw new Error('invalid input');
      if(source&&new URL(source).protocol!=='https:')throw new Error('invalid input');
      data={id,title,speaker,description,key,rights,source,duration:v.duration_seconds,approved:v.rights_approved===true?1:0,music:v.music_free===true?1:0,ads:v.ads_free===true?1:0,reviewed:v.reviewed===true?1:0,download:v.download_allowed===true?1:0};
    }catch{return error('invalid draft',400);}
    const v=data;
    const old=await env.DB.prepare('SELECT status FROM episodes WHERE id=?').bind(v.id).first();
    if(old?.status==='published')return error('withdraw before editing',409);
    const statements=[];
    const speakerId=v.speaker?'speaker-'+v.id:null;
    if(speakerId)statements.push(env.DB.prepare('INSERT INTO speakers(id,name) VALUES (?,?) ON CONFLICT(id) DO UPDATE SET name=excluded.name').bind(speakerId,v.speaker));
    statements.push(env.DB.prepare("INSERT INTO episodes(id,title,speaker_id,description,duration_seconds,source_url,audio_key,rights_status,rights_reference,download_allowed,music_free,ads_free,reviewed,status) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,'draft') ON CONFLICT(id) DO UPDATE SET title=excluded.title,speaker_id=excluded.speaker_id,description=excluded.description,duration_seconds=excluded.duration_seconds,source_url=excluded.source_url,audio_key=excluded.audio_key,rights_status=excluded.rights_status,rights_reference=excluded.rights_reference,download_allowed=excluded.download_allowed,music_free=excluded.music_free,ads_free=excluded.ads_free,reviewed=excluded.reviewed,status='draft' WHERE episodes.status<>'published'").bind(v.id,v.title,speakerId,v.description,v.duration,v.source||null,v.key,v.approved?'approved':'pending',v.rights||null,v.download,v.music,v.ads,v.reviewed));
    const results=await env.DB.batch(statements);
    if(results[results.length-1].meta.changes!==1)return error('conflicting update',409);
    return json({ok:true});
  }
  const match=/^\/admin\/api\/(publish|withdraw)\/([a-zA-Z0-9_-]{1,80})$/.exec(path);
  if(match&&request.method==='POST'){
    const [,action,id]=match;
    if(action==='withdraw'){
      const r=await env.DB.prepare("UPDATE episodes SET status='withdrawn' WHERE id=?").bind(id).run();
      return r.meta.changes?json({ok:true}):error('not found',404);
    }
    const row=await env.DB.prepare("SELECT * FROM episodes WHERE id=? AND status='draft'").bind(id).first();
    if(!row)return error('draft not found',404);
    if(row.rights_status!=='approved'||!row.rights_reference?.trim()||row.music_free!==1||row.ads_free!==1||row.reviewed!==1||!row.audio_key||!row.duration_seconds)return error('review and rights required',409);
    const object=await env.AUDIO.head(row.audio_key);
    if(!object||object.size===0)return error('audio missing',409);
    const r=await env.DB.prepare("UPDATE episodes SET status='published' WHERE id=? AND status='draft' AND audio_key=? AND rights_reference=? AND rights_status='approved' AND reviewed=1 AND music_free=1 AND ads_free=1 AND duration_seconds>0").bind(id,row.audio_key,row.rights_reference).run();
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
      const {results}=await env.DB.prepare('SELECT '+publicFields+' FROM episodes e LEFT JOIN speakers s ON e.speaker_id=s.id WHERE '+visible+' ORDER BY e.id DESC LIMIT 31 OFFSET ?').bind((page-1)*30).all();
      return json({items:results.slice(0,30).map(publicEpisode),next_page:results.length>30?page+1:null});
    }
    const match=/^\/v1\/(audio|download)\/([a-zA-Z0-9_-]{1,80})$/.exec(path);
    if(match&&(request.method==='GET'||request.method==='HEAD'))return await audio(request,env,match[2],match[1]==='download');
    return error('not found',404);
  }catch(e){console.error('Ghiras request failed',e?.name||'Error');return error('server error',500);}
}};
