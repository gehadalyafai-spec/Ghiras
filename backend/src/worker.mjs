import { adminHtml } from './admin.mjs';
import { parseRange, audioType, uploadAudio, MAX_UPLOAD_BYTES } from './audio_helpers.mjs';
import { publicationIssues } from './editorial.mjs';
import { readDirectory, directoryFilter, inspectStorage } from './catalog_directory.mjs';
import { indexedPublicSearch } from './catalog_search.mjs';
import { publicDirectory, selectedEpisodes, setFeatured } from './public_discovery.mjs';
import { validCoverKey, uploadCover, serveCover } from './cover_helpers.mjs';
import { multipartAudio } from './multipart_audio.mjs';

const visible = "e.status='published' AND e.rights_status='approved' AND length(trim(e.rights_reference))>0 AND e.reviewed=1 AND e.music_free=1 AND e.ads_free=1 AND e.audio_key IS NOT NULL AND e.duration_seconds>0";
const publicFields = "e.id,e.title,e.description,e.duration_seconds,e.download_allowed,s.name AS speaker,e.series_title,e.series_number,c.name AS category,e.cover_key";
const idPattern = /^[a-zA-Z0-9_-]{1,80}$/;
const audioPattern = /^audio\/[a-zA-Z0-9_-]{1,80}\.(mp3|m4a|aac|wav|flac)$/;
const json = (body, status=200) => new Response(JSON.stringify(body), {status, headers:{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff'}});
const error = (message,status) => json({error:message},status);


async function authorized(request,env) {
  if (typeof env.ADMIN_TOKEN!=='string' || env.ADMIN_TOKEN.length<32 || env.ADMIN_TOKEN.startsWith('replace-with-')) return false;
  const header = request.headers.get('Authorization') || '';
  if(header.length>1024)return false;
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

function publicEpisode(row) {
  return {id:row.id,title:row.title,description:row.description,duration_seconds:row.duration_seconds,speaker:row.speaker||'',category:row.category||'',series_title:row.series_title||'',series_number:row.series_number||0,download_allowed:row.download_allowed===1,has_cover:validCoverKey(row.cover_key),audio_path:'/v1/audio/'+row.id,download_path:row.download_allowed===1?'/v1/download/'+row.id:null};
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
  if(path==='/admin/api/ping'&&request.method==='GET')return json({ok:true});
  const multi=/^\/admin\/api\/multipart\/(start|part|complete|abort)$/.exec(path);
  if(multi)return await multipartAudio(request,env,multi[1],body);
  const cover=/^\/admin\/api\/cover\/([a-zA-Z0-9_-]{1,80})$/.exec(path);
  if(cover&&request.method==='PUT')return await uploadCover(request,env,cover[1]);
  if(cover&&request.method==='POST'){
    let revision;
    try{const v=await body(request);revision=str(v.revision,80);}catch{return error('revision required',400);}
    const r=await env.DB.prepare('UPDATE episodes SET cover_key=NULL,revision=? WHERE id=? AND revision=?').bind(crypto.randomUUID(),cover[1],revision).run();
    return r.meta.changes===1?json({ok:true}):error('draft changed; reload',409);
  }
  const upload=/^\/admin\/api\/upload\/(mp3|m4a|aac|wav|flac)$/.exec(path);
  if(upload&&request.method==='PUT') return await uploadAudio(request,env,upload[1]);
  const preview=/^\/admin\/api\/preview\/([a-zA-Z0-9_-]{1,80})$/.exec(path);
  if(preview&&request.method==='GET'){
    const row=await env.DB.prepare('SELECT audio_key FROM episodes WHERE id=?').bind(preview[1]).first();
    if(!row||!audioPattern.test(row.audio_key||''))return error('audio missing',404);
    const head=await env.AUDIO.head(row.audio_key);
    if(!head||head.size<1)return error('audio missing',404);
    if(head.size>MAX_UPLOAD_BYTES)return error('preview too large',413);
    const object=await env.AUDIO.get(row.audio_key);
    if(!object)return error('audio missing',404);
    return new Response(object.body,{headers:{'Content-Type':audioType(row.audio_key),'Content-Length':String(head.size),'Cache-Control':'no-store','X-Content-Type-Options':'nosniff'}});
  }
  const priority=/^\/admin\/api\/feature-priority\/([a-zA-Z0-9_-]{1,80})$/.exec(path);
  if(priority&&request.method==='POST'){
    let value;try{const v=await body(request);value=v.priority;if(!Number.isInteger(value)||value<0||value>100)throw Error();}catch{return error('invalid priority',400);}
    const result=await env.DB.prepare('UPDATE featured_episodes SET priority=? WHERE episode_id=?').bind(value,priority[1]).run();
    return result.meta.changes===1?json({ok:true}):error('not found',404);
  }
  const feature=/^\/admin\/api\/featured\/([a-zA-Z0-9_-]{1,80})$/.exec(path);
  if(feature&&request.method==='POST'){
    let enabled;
    try{const v=await body(request);if(typeof v.enabled!=='boolean')throw Error();enabled=v.enabled;}catch{return error('invalid feature',400);}
    return await setFeatured(env.DB,feature[1],enabled,visible)?json({ok:true}):error('feature unavailable or full',409);
  }
  if(path==='/admin/api/directory'&&request.method==='GET'){
    const params=new URL(request.url).searchParams;
    const kind=params.get('kind')||'',page=Number(params.get('page')||1);
    if(!['speakers','categories','series'].includes(kind)||!Number.isInteger(page)||page<1||page>500)return error('invalid directory',400);
    return json(await readDirectory(env.DB,kind,page));
  }
  const renameCategory=/^\/admin\/api\/categories\/([a-zA-Z0-9_-]{1,80})$/.exec(path);
  if(renameCategory&&request.method==='POST'){
    let name,previous;
    try{const v=await body(request);name=str(v.name,150,true);previous=str(v.previous,150,true);}catch{return error('invalid category',400);}
    const id=renameCategory[1];
    const r=await env.DB.prepare('UPDATE categories SET name=? WHERE id=? AND name=? AND NOT EXISTS (SELECT 1 FROM categories WHERE name=? AND id<>?) RETURNING id').bind(name,id,previous,name,id).first();
    return r?json({ok:true}):error('category conflict',409);
  }
  const episodeCategory=/^\/admin\/api\/episode-category\/([a-zA-Z0-9_-]{1,80})$/.exec(path);
  if(episodeCategory&&request.method==='POST'){
    let category,revision;
    try{const v=await body(request);category=str(v.category_id||'',80);revision=str(v.revision,80);}catch{return error('invalid category',400);}
    if(category&&!await env.DB.prepare('SELECT id FROM categories WHERE id=?').bind(category).first())return error('invalid category',400);
    const r=await env.DB.prepare('UPDATE episodes SET category_id=?,revision=? WHERE id=? AND revision=? RETURNING id').bind(category||null,crypto.randomUUID(),episodeCategory[1],revision).first();
    return r?json({ok:true}):error('draft changed; reload',409);
  }
  if(path==='/admin/api/categories'&&request.method==='POST'){
    let name;
    try{const v=await body(request);name=str(v.name,150,true);}catch{return error('invalid category',400);}
    const result=await env.DB.prepare('INSERT INTO categories(id,name) VALUES (?,?) ON CONFLICT(name) DO NOTHING').bind('category-'+crypto.randomUUID(),name).run();
    return result.meta.changes===1?json({ok:true},201):error('category already exists',409);
  }
  if(path==='/admin/api/storage'&&request.method==='GET'){
    const params=new URL(request.url).searchParams,cursor=params.get('cursor')||'',kind=params.get('kind')||'audio';
    if(cursor.length>2048||!['audio','covers'].includes(kind))return error('invalid cursor',400);
    return json(await inspectStorage(env.DB,env.AUDIO,cursor,kind));
  }
  if(path==='/admin/api/overview'&&request.method==='GET'){
    const counts=await env.DB.prepare("SELECT COUNT(*) AS total,COALESCE(SUM(status='draft'),0) AS drafts,COALESCE(SUM(status='published'),0) AS published,COALESCE(SUM(status='withdrawn'),0) AS withdrawn,COALESCE(SUM(duration_seconds),0) AS seconds,COALESCE(SUM(CASE WHEN status='published' THEN duration_seconds ELSE 0 END),0) AS published_seconds,COALESCE(SUM(status='draft' AND (rights_status<>'approved' OR reviewed<>1 OR music_free<>1 OR ads_free<>1 OR COALESCE(trim(rights_reference),'')='')),0) AS pending FROM episodes").first();
    const {results}=await env.DB.prepare('SELECT id,name FROM categories ORDER BY name').all();
    return json({counts,categories:results});
  }
  if(path==='/admin/api/episodes'&&request.method==='GET'){
    const params=new URL(request.url).searchParams;
    const page=Number(params.get('page')||1), status=params.get('status')||'', q=(params.get('q')||'').trim();
    if(!Number.isInteger(page)||page<1||page>500||q.length>120||!['','draft','published','withdrawn'].includes(status))return error('invalid filter',400);
    let group;
    try{group=directoryFilter(params.get('group')||'',params.get('group_id')||'',params.get('group_series')||'');}catch{return error('invalid group',400);}
    const {results}=await env.DB.prepare("SELECT e.*,s.name AS speaker,c.name AS category,EXISTS(SELECT 1 FROM featured_episodes f WHERE f.episode_id=e.id) AS featured,COALESCE((SELECT priority FROM featured_episodes f WHERE f.episode_id=e.id),0) AS feature_priority FROM episodes e LEFT JOIN speakers s ON e.speaker_id=s.id LEFT JOIN categories c ON e.category_id=c.id WHERE (?='' OR e.status=?) AND (?='' OR instr(e.title,?)>0 OR instr(COALESCE(s.name,''),?)>0 OR instr(e.series_title,?)>0)"+group.sql+(params.get('group')==='series'?" ORDER BY CASE WHEN e.series_number=0 THEN 10000 ELSE e.series_number END,e.title,e.id":" ORDER BY e.id DESC")+" LIMIT 31 OFFSET ?").bind(status,status,q,q,q,q,...group.args,(page-1)*30).all();
    return json({items:results.slice(0,30).map(row=>({...row,publish_issues:publicationIssues(row)})),next_page:results.length>30?page+1:null});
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
      statements.push(env.DB.prepare("UPDATE episodes SET title=?,speaker_id=?,description=?,duration_seconds=?,source_url=?,audio_key=?,rights_status=?,rights_reference=?,download_allowed=?,music_free=?,ads_free=?,reviewed=?,category_id=?,series_title=?,series_number=?,revision=?,status='draft' WHERE id=? AND revision=? AND status<>'published' RETURNING id,revision").bind(...values,v.id,v.revision));
    }else{
      statements.push(env.DB.prepare("INSERT INTO episodes(title,speaker_id,description,duration_seconds,source_url,audio_key,rights_status,rights_reference,download_allowed,music_free,ads_free,reviewed,category_id,series_title,series_number,revision,id,status) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?, 'draft') ON CONFLICT(id) DO NOTHING RETURNING id,revision").bind(...values,v.id));
    }
    const results=await env.DB.batch(statements);
    if(results.at(-1)?.results?.[0]?.revision!==revision)return error('conflicting update',409);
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
    const row=await env.DB.prepare("SELECT * FROM episodes WHERE id=? AND status IN ('draft','withdrawn')").bind(id).first();
    if(!row)return error('draft not found',404);
    if(row.revision!==revision)return error('draft changed; reload',409);
    const missing=publicationIssues(row);
    if(missing.length)return json({error:'review and rights required',missing},409);
    const object=await env.AUDIO.head(row.audio_key);
    if(!object||object.size===0)return error('audio missing',409);
    const r=await env.DB.prepare("UPDATE episodes SET status='published',revision=? WHERE id=? AND revision=? AND status IN ('draft','withdrawn') AND audio_key=? AND rights_reference=? AND rights_status='approved' AND reviewed=1 AND music_free=1 AND ads_free=1 AND duration_seconds>0").bind(crypto.randomUUID(),id,row.revision,row.audio_key,row.rights_reference).run();
    return r.meta.changes?json({ok:true}):error('draft changed',409);
  }
  return error('not found',404);
}
export default {async fetch(request,env){
  try{
    const url=new URL(request.url),path=url.pathname;
    if(path==='/admin'&&request.method==='GET')return new Response(adminHtml,{headers:{'Content-Type':'text/html; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff','Referrer-Policy':'no-referrer','X-Frame-Options':'DENY','Content-Security-Policy':"default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; connect-src 'self'; frame-src http://127.0.0.1:18787; media-src blob:; img-src blob:; form-action 'none'; base-uri 'none'; frame-ancestors 'none'"}});
    if(path.startsWith('/admin/api/'))return await admin(request,env,path);
    if(path==='/v1/health'&&request.method==='GET')return json({ok:true,version:1});
    if(path==='/v1/ready'&&request.method==='GET'){
      // Bounded read probes confirm schema and storage bindings, not just Worker execution.
      try{
        await env.DB.prepare('SELECT id,cover_key FROM episodes LIMIT 1').first();
        await env.DB.prepare('SELECT priority FROM featured_episodes LIMIT 1').first();
        await env.DB.prepare('SELECT episode_id FROM episode_search LIMIT 1').first();
        await env.AUDIO.list({limit:1,prefix:'audio/'});
        return json({ok:true,schema:5});
      }catch{return json({ok:false},503);}
    }
    if(path==='/v1/episode'&&request.method==='GET'){
      const id=url.searchParams.get('id')||'';
      if(!idPattern.test(id))return error('invalid episode',400);
      const row=await env.DB.prepare('SELECT '+publicFields+' FROM episodes e LEFT JOIN speakers s ON e.speaker_id=s.id LEFT JOIN categories c ON e.category_id=c.id WHERE e.id=? AND '+visible).bind(id).first();
      return json({items:row?[publicEpisode(row)]:[]});
    }
    if(path==='/v1/featured'&&request.method==='GET'){
      return json({items:(await selectedEpisodes(env.DB,visible,publicFields)).map(publicEpisode)});
    }
    if(path==='/v1/directory'&&request.method==='GET'){
      const kind=url.searchParams.get('kind')||'',page=Number(url.searchParams.get('page')||1);
      if(!['categories','speakers','series'].includes(kind)||!Number.isInteger(page)||page<1||page>500)return error('invalid directory',400);
      return json(await publicDirectory(env.DB,kind,page,visible));
    }
    if(path==='/v1/facets'&&request.method==='GET'){
      const joins=' FROM episodes e LEFT JOIN speakers s ON e.speaker_id=s.id LEFT JOIN categories c ON e.category_id=c.id WHERE '+visible;
      const fields=[['categories','c.name'],['speakers','s.name'],['series','e.series_title']];
      const data={};
      for(const [key,column] of fields){
        const {results}=await env.DB.prepare('SELECT DISTINCT '+column+' AS name'+joins+" AND "+column+" IS NOT NULL AND "+column+"<>'' ORDER BY name LIMIT 201").all();
        data[key]=results.slice(0,200).map(row=>row.name);
        data[key+'_truncated']=results.length>200;
      }
      return json(data);
    }
    if(path==='/v1/episodes'&&request.method==='GET'){
      const page=Number(url.searchParams.get('page')||1);
      if(!Number.isInteger(page)||page<1||page>500)return error('invalid page',400);
      const q=(url.searchParams.get('q')||'').trim();
      const category=(url.searchParams.get('category')||'').trim();
      const speaker=(url.searchParams.get('speaker')||'').trim();
      const series=(url.searchParams.get('series')||'').trim();
      if(q.length>120||category.length>150||speaker.length>150||series.length>150)return error('invalid filter',400);
      const predicates=[],args=[];
      for(const [column,value] of [['c.name',category],['s.name',speaker],['e.series_title',series]]){
        if(value){predicates.push(column+'=?');args.push(value);}
      }
      if(url.searchParams.has('speaker')&&!speaker){predicates.push("COALESCE(s.name,'')=''");}
      let search;
      try{search=indexedPublicSearch(q);}catch{return error('invalid filter',400);}
      if(search.sql){predicates.push(search.sql);args.push(...search.args);}
      const extra=predicates.length?' AND '+predicates.join(' AND '):'';
      const {results}=await env.DB.prepare('SELECT '+publicFields+' FROM episodes e LEFT JOIN speakers s ON e.speaker_id=s.id LEFT JOIN categories c ON e.category_id=c.id WHERE '+visible+extra+(series?' ORDER BY CASE WHEN e.series_number=0 THEN 10000 ELSE e.series_number END,e.title,e.id':' ORDER BY e.id DESC')+' LIMIT 31 OFFSET ?').bind(...args,(page-1)*30).all();
      return json({items:results.slice(0,30).map(publicEpisode),next_page:results.length>30?page+1:null});
    }
    const cover=/^\/v1\/cover\/([a-zA-Z0-9_-]{1,80})$/.exec(path);
    if(cover&&(request.method==='GET'||request.method==='HEAD'))return await serveCover(request,env,cover[1],visible);
    const match=/^\/v1\/(audio|download)\/([a-zA-Z0-9_-]{1,80})$/.exec(path);
    if(match&&(request.method==='GET'||request.method==='HEAD'))return await audio(request,env,match[2],match[1]==='download');
    return error('not found',404);
  }catch(e){console.error('Ghiras request failed',e?.name||'Error');return error('server error',500);}
}};
