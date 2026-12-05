// Local-only Node workstation. Never deployed to Workers.
import http from 'node:http';
import {randomBytes,randomUUID} from 'node:crypto';
import {spawn} from 'node:child_process';
import {createReadStream,createWriteStream} from 'node:fs';
import {mkdir,readFile,readdir,stat,rm,mkdtemp} from 'node:fs/promises';
import {pipeline} from 'node:stream/promises';
import {Transform,Readable} from 'node:stream';
import {tmpdir} from 'node:os';
import {join,basename,extname} from 'node:path';
import {options,httpsUrl,youtubeUrl,ffmpegArgs,MAX_INPUT,MAX_OUTPUT,FORMATS} from './audio_studio_core.mjs';

const host='127.0.0.1',port=18787,origin='http://'+host+':'+port;
const secret=randomBytes(32).toString('hex'),root=await mkdtemp(join(tmpdir(),'ghiras-audio-'));
const allowedParents=new Set(['http://127.0.0.1:8787','http://localhost:8787']);
function addParent(value){
  const u=new URL(value);
  if(u.protocol!=='https:'||u.username||u.password||u.origin!==value||u.port)throw Error('Admin origin must be an exact HTTPS origin');
  allowedParents.add(u.origin);
}
try{
  const config=JSON.parse(await readFile(new URL('../wrangler.admin.generated.jsonc',import.meta.url),'utf8'));
  if(config.vars?.ADMIN_HOST)addParent('https://'+config.vars.ADMIN_HOST);
}catch(e){if(e.code!=='ENOENT')console.warn('Could not read admin origin from generated config:',e.message);}
if(process.argv[2])addParent(process.argv[2]);
console.log('Allowed admin origins: '+[...allowedParents].join(', '));
const html=await readFile(new URL('./audio_studio.html',import.meta.url),'utf8');
const js=await readFile(new URL('./audio_studio_ui.js',import.meta.url),'utf8');
const jobs=new Map(),files=new Map();
const LIMIT_JOBS=30,LIMIT_FILES=30,MAX_DISK=3*1024*1024*1024;
let running=false,receiving=false;
const json=(res,value,status=200)=>{res.writeHead(status,{'Content-Type':'application/json; charset=utf-8'});res.end(JSON.stringify(value));};
const safeName=s=>String(s||'audio').replace(/[\\/:*?"<>|\x00-\x1f]/g,'_').slice(0,100);
const publicJob=j=>({id:j.id,title:j.title,source:j.source,kind:j.kind,status:j.status,progress:j.progress,error:j.error||'',outputs:j.outputs||[]});
const mediaExt=new Set(['.mp3','.mp4','.m4a','.aac','.wav','.flac','.ogg','.opus','.webm','.mkv','.mov','.avi','.wma','.mpeg','.mpg']);
function limitBytes(max){let total=0;return new Transform({transform(chunk,enc,cb){total+=chunk.length;cb(total>max?Error('تجاوز حد حجم الملف'):null,chunk);}});}
async function diskSize(dir=root){let sum=0;for(const item of await readdir(dir,{withFileTypes:true})){const p=join(dir,item.name);if(item.isDirectory())sum+=await diskSize(p);else if(item.isFile())sum+=(await stat(p)).size;}return sum;}
async function ensureSpace(){if(await diskSize()>MAX_DISK)throw Error('مساحة مهام الاستوديو تجاوزت 3 GiB؛ احذف النتائج القديمة.');}
async function body(req){let size=0;const chunks=[];for await(const chunk of req){size+=chunk.length;if(size>65536)throw Error('طلب كبير');chunks.push(chunk);}return JSON.parse(Buffer.concat(chunks).toString('utf8'));}
function checkCancelled(j){if(j.cancelled)throw Error('أُلغيت المهمة');}
function processRun(j,command,args,{progress,timeout=2*60*60*1000}={}){
  return new Promise((resolve,reject)=>{
    checkCancelled(j);
    const child=spawn(command,args,{shell:false,windowsHide:true,stdio:['ignore','pipe','pipe']});
    j.child=child;let stderr='',stdout='',line='',timedOut=false;
    const timer=setTimeout(()=>{timedOut=true;child.kill();},timeout);
    child.stdout.on('data',chunk=>{
      const s=chunk.toString();stdout=(stdout+s).slice(-65536);
      if(progress){line+=s;let i;while((i=line.indexOf('\n'))>=0){progress(line.slice(0,i).trim());line=line.slice(i+1);}line=line.slice(-4096);}
    });
    child.stderr.on('data',chunk=>{stderr=(stderr+chunk.toString()).slice(-4000);});
    child.on('error',e=>{clearTimeout(timer);j.child=null;reject(Error(e.code==='ENOENT'?'الأداة غير مثبتة أو غير موجودة في PATH: '+command:e.message));});
    child.on('close',code=>{clearTimeout(timer);j.child=null;if(j.cancelled)reject(Error('أُلغيت المهمة'));else if(timedOut)reject(Error('انتهت مهلة العملية'));else if(code!==0)reject(Error(command+' تعذر إكمال العملية: '+stderr.slice(-1000)));else resolve(stdout);});
  });
}
async function fetchSource(url,max,signal){
  const u=httpsUrl(url);
  // Explicit operator-selected HTTPS source, no credentials, redirects or cookies.
  const response=await fetch(u,{redirect:'error',signal,headers:{'User-Agent':'Ghiras-AudioStudio/1.0'}});
  if(!response.ok||!response.body)throw Error('المصدر لم يرجع ملفًا صالحًا (HTTP '+response.status+')');
  const size=Number(response.headers.get('content-length')||0);
  if(size>max)throw Error('الملف يتجاوز الحد المسموح');
  return response;
}
async function prepare(j){
  if(j.kind==='files')return j.fileIds.map(id=>files.get(id).path);
  const sourceDir=join(j.dir,'source');await mkdir(sourceDir,{recursive:true});
  if(j.kind==='direct'){
    const dest=join(sourceDir,'input.media');
    j.controller=new AbortController();
    const response=await fetchSource(j.source,MAX_INPUT,AbortSignal.any([j.controller.signal,AbortSignal.timeout(30*60*1000)]));
    const type=response.headers.get('content-type')||'';
    if(!/^(audio\/|video\/|application\/octet-stream)/i.test(type))throw Error('الرابط لا يشير مباشرة إلى ملف صوت أو فيديو');
    await pipeline(Readable.fromWeb(response.body),limitBytes(MAX_INPUT),createWriteStream(dest));
    j.controller=null;return [dest];
  }
  const downloadedTitle=await processRun(j,'yt-dlp',['--print','after_move:%(title)s','--no-simulate','--ignore-config','--no-playlist','--no-part','--no-mtime','--no-warnings','--max-filesize','500M','--socket-timeout','30','--retries','2','-f','bestaudio','-o',join(sourceDir,'input.%(ext)s'),'--',j.source],{timeout:30*60*1000});
  if(j.title==='audio'&&downloadedTitle.trim())j.title=downloadedTitle.trim().split('\n').at(-1).trim().slice(0,200)||'audio';
  const found=(await readdir(sourceDir)).filter(n=>/^input\.[a-z0-9]+$/i.test(n)&&mediaExt.has(extname(n).toLowerCase()));
  if(found.length!==1)throw Error('لم يتم جلب ملف صوتي واحد؛ استخدم نسخة مصرح بها من الملف');
  const dest=join(sourceDir,found[0]);
  if((await stat(dest)).size>MAX_INPUT)throw Error('حجم المصدر يتجاوز الحد');
  return [dest];
}
async function probe(j,path){
  const output=await processRun(j,'ffprobe',['-v','error','-protocol_whitelist','file,pipe','-format_whitelist',FORMATS,'-select_streams','a:0','-show_entries','stream=index:format=duration','-of','json',path],{timeout:60000});
  const info=JSON.parse(output),duration=Number(info.format?.duration);
  if(!info.streams?.length||!Number.isFinite(duration)||duration<=0||duration>86400)throw Error('ملف بلا مسار صوتي صالح أو مدة خارج الحد');
  return duration;
}
async function execute(j){
  j.status='running';j.progress=0;j.error='';j.outputs=[];j.cancelled=false;
  try{
    await rm(j.dir,{recursive:true,force:true});await mkdir(j.dir,{recursive:true});await ensureSpace();
    const inputs=await prepare(j);checkCancelled(j);
    let duration=0;for(const path of inputs)duration+=await probe(j,path);
    if(duration>86400||j.options.start>=duration)throw Error('المدة تتجاوز 24 ساعة أو بداية القص خارج التسجيل');
    const d=Math.min(j.options.end||duration,duration)-j.options.start;
    if(j.options.split&&Math.ceil(d/j.options.split)*j.options.qualities.length>200)throw Error('عدد المقاطع الناتجة يتجاوز 200');
    const estimated=d*j.options.qualities.reduce((a,b)=>a+b,0)*125;
    if(estimated>MAX_DISK||await diskSize()+estimated>MAX_DISK)throw Error('النتائج المتوقعة تتجاوز مساحة الاستوديو');
    if(j.options.qualities.some(q=>Math.min(d,j.options.split||d)*q*125>MAX_OUTPUT*.98))throw Error('ملف ناتج متوقع أكبر من 200 MiB؛ خفّض الجودة أو قسّم التسجيل');
    for(const [index,q] of j.options.qualities.entries()){
      checkCancelled(j);
      const output=join(j.dir,'q'+q+(j.options.split?'-%03d':'')+'.mp3');
      await processRun(j,'ffmpeg',ffmpegArgs(inputs,j.options,q,output),{progress:line=>{
        if(line.startsWith('out_time_us=')){const seconds=Number(line.slice(12))/1e6;if(Number.isFinite(seconds))j.progress=Math.max(j.progress,Math.min(99,Math.floor((index+Math.max(0,Math.min(1,seconds/d)))/j.options.qualities.length*100)));}
      }});
      checkCancelled(j);
    }
    for(const name of (await readdir(j.dir)).filter(n=>/^q\d+(?:-\d+)?\.mp3$/.test(n)).sort()){
      const path=join(j.dir,name),size=(await stat(path)).size;
      if(!size||size>MAX_OUTPUT)throw Error('حجم نتيجة غير صالح للرفع إلى غراس');
      const seconds=await probe(j,path);
      j.outputs.push({name,filename:safeName(j.title)+'-'+name.replace(/^q/,'') ,size,seconds});
    }
    checkCancelled(j);
    if(!j.outputs.length)throw Error('لم تُنتج ملفات صوتية');
    j.status='done';j.progress=100;
  }catch(e){j.status=j.cancelled?'cancelled':'failed';j.error=String(e.message||e).slice(0,1200);j.outputs=[];await rm(j.dir,{recursive:true,force:true});}
  finally{j.child=null;j.controller=null;}
}
async function pump(){if(running)return;running=true;try{while(true){const j=[...jobs.values()].find(j=>j.status==='queued');if(!j)break;await execute(j);}}finally{running=false;}}
function queue(data){
  if(jobs.size>=LIMIT_JOBS)throw Error('احذف المهام القديمة أولًا (الحد 30)');
  const o=options(data.options),kind=data.kind;
  let source='',fileIds=[];
  if(kind==='files'){
    if(!Array.isArray(data.fileIds)||!data.fileIds.length||data.fileIds.length>10||data.fileIds.some(id=>!files.has(id)))throw Error('اختر ملفات مدخلة صالحة');
    fileIds=[...data.fileIds];
  }else if(kind==='youtube')source=youtubeUrl(data.source);
  else if(kind==='direct')source=httpsUrl(data.source).href;
  else throw Error('نوع المصدر غير صالح');
  const id=randomUUID(),title=String(data.title|| (fileIds.length?basename(files.get(fileIds[0]).name,extname(files.get(fileIds[0]).name)):'audio')).trim().slice(0,200)||'audio';
  const j={id,title,source,kind,fileIds,options:o,dir:join(root,id),status:'queued',progress:0,outputs:[]};jobs.set(id,j);void pump();return publicJob(j);
}
function sendFile(req,res,path,filename,size){
  const range=req.headers.range;let start=0,end=size-1,status=200;
  if(range){const m=/^bytes=(\d+)-(\d*)$/.exec(range);if(!m||Number(m[1])>=size){res.writeHead(416,{'Content-Range':'bytes */'+size});res.end();return;}start=Number(m[1]);end=m[2]?Math.min(end,Number(m[2])):end;if(end<start){res.writeHead(416,{'Content-Range':'bytes */'+size});res.end();return;}status=206;}
  const headers={'Content-Type':'audio/mpeg','Content-Length':end-start+1,'Accept-Ranges':'bytes','Content-Disposition':(new URL(req.url,origin).searchParams.get('download')==='1'?'attachment':'inline')+"; filename*=UTF-8''"+encodeURIComponent(filename)};
  if(status===206)headers['Content-Range']='bytes '+start+'-'+end+'/'+size;
  res.writeHead(status,headers);const stream=createReadStream(path,{start,end});stream.on('error',()=>res.destroy());res.on('close',()=>stream.destroy());stream.pipe(res);
}
const server=http.createServer(async(req,res)=>{
  res.setHeader('Cache-Control','no-store');res.setHeader('X-Content-Type-Options','nosniff');res.setHeader('Referrer-Policy','no-referrer');res.setHeader('X-Frame-Options','DENY');
  res.setHeader('Content-Security-Policy',"default-src 'none'; script-src 'self'; style-src 'unsafe-inline'; connect-src 'self'; media-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'");
  try{
    if(req.headers.host!==host+':'+port){json(res,{error:'Invalid host'},403);return;}
    const u=new URL(req.url,origin),p=u.pathname;
    if(req.method==='GET'&&p==='/'){
      const parent=u.searchParams.get('parent')||'',nonce=u.searchParams.get('nonce')||'';
      if(parent){
        if(!allowedParents.has(parent)||!/^[a-f0-9]{32}$/.test(nonce)){json(res,{error:'Admin origin not allowed. Configure Run-AudioStudio.cmd with the exact HTTPS origin.'},403);return;}
        res.removeHeader('X-Frame-Options');
        res.setHeader('Content-Security-Policy',"default-src 'none'; script-src 'self'; style-src 'unsafe-inline'; connect-src 'self'; media-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors "+parent);
      }
      res.writeHead(200,{'Content-Type':'text/html; charset=utf-8'});
      res.end(html.replace('__GHIRAS_TOKEN__',secret).replace('__GHIRAS_PARENT__',parent).replace('__GHIRAS_NONCE__',parent?nonce:''));return;
    }
    if(req.method==='GET'&&p==='/ui.js'){res.writeHead(200,{'Content-Type':'application/javascript; charset=utf-8'});res.end(js);return;}
    const token=req.headers['x-studio-token']||u.searchParams.get('token');
    if(token!==secret||(req.method!=='GET'&&req.headers.origin!==origin)){json(res,{error:'Forbidden'},403);return;}
    if(req.method==='GET'&&p==='/api/state'){json(res,{jobs:[...jobs.values()].map(publicJob),files:[...files.values()].map(({id,name,size})=>({id,name,size}))});return;}
    if(req.method==='POST'&&p==='/api/input'){
      if(receiving||files.size>=LIMIT_FILES)throw Error('انتظر اكتمال النقل أو احذف المدخلات القديمة');
      const original=String(u.searchParams.get('name')||''),ext=extname(original).toLowerCase(),name=safeName(basename(original,extname(original)))+ext;
      if(!mediaExt.has(ext))throw Error('صيغة الملف غير مدعومة');
      const length=Number(req.headers['content-length']);if(!Number.isSafeInteger(length)||length<1||length>MAX_INPUT)throw Error('الحد 500 MiB لكل ملف');
      receiving=true;const id=randomUUID(),path=join(root,id+ext);
      try{await ensureSpace();if(await diskSize()+length>MAX_DISK)throw Error('مساحة غير كافية');await pipeline(req,limitBytes(MAX_INPUT),createWriteStream(path,{flags:'wx'}));const size=(await stat(path)).size;if(size!==length)throw Error('لم يكتمل النقل');files.set(id,{id,name,path,size});json(res,{id,name,size},201);}
      catch(e){await rm(path,{force:true});throw e;}finally{receiving=false;}return;
    }
    if(req.method==='POST'&&p==='/api/jobs'){json(res,queue(await body(req)),201);return;}
    if(req.method==='POST'&&p==='/api/rss'){const data=await body(req);if(data.rights!==true)throw Error('أكد إذن الاستيراد');const r=await fetchSource(data.url,2*1024*1024,AbortSignal.timeout(20000));let size=0;const parts=[];for await(const chunk of Readable.fromWeb(r.body)){size+=chunk.length;if(size>2*1024*1024)throw Error('RSS أكبر من الحد');parts.push(chunk);}json(res,{xml:Buffer.concat(parts).toString('utf8')});return;}
    const action=/^\/api\/jobs\/([a-f0-9-]+)\/(cancel|retry|delete)$/.exec(p);
    if(req.method==='POST'&&action){const j=jobs.get(action[1]);if(!j)throw Error('المهمة غير موجودة');if(action[2]==='cancel'){if(j.status==='queued'){j.status='cancelled';}else if(j.status==='running'){j.cancelled=true;j.child?.kill();j.controller?.abort();}}
      if(action[2]==='retry'){if(!['failed','cancelled'].includes(j.status))throw Error('لا يمكن إعادة المهمة الآن');j.status='queued';j.error='';void pump();}
      if(action[2]==='delete'){if(['running','queued'].includes(j.status))throw Error('ألغ المهمة أولًا');await rm(j.dir,{recursive:true,force:true});jobs.delete(j.id);}json(res,{ok:true});return;}
    const input=/^\/api\/input\/([a-f0-9-]+)\/delete$/.exec(p);
    if(req.method==='POST'&&input){const f=files.get(input[1]);if(!f)throw Error('الملف غير موجود');if([...jobs.values()].some(j=>j.fileIds.includes(f.id)))throw Error('احذف المهام المرتبطة أولًا');await rm(f.path,{force:true});files.delete(f.id);json(res,{ok:true});return;}
    const output=/^\/api\/output\/([a-f0-9-]+)\/(q\d+(?:-\d+)?\.mp3)$/.exec(p);
    if(req.method==='GET'&&output){const j=jobs.get(output[1]),f=j?.status==='done'&&j.outputs.find(f=>f.name===output[2]);if(!f){json(res,{error:'Not found'},404);return;}sendFile(req,res,join(j.dir,f.name),f.filename,f.size);return;}
    json(res,{error:'Not found'},404);
  }catch(e){if(!res.headersSent&&!res.destroyed)json(res,{error:String(e.message||e).slice(0,1200)},400);else res.destroy();}
});
server.requestTimeout=30*60*1000;
server.listen(port,host,()=>{console.log('Ghiras Audio Studio: '+origin);console.log('Temporary workspace: '+root);console.log('Download outputs before closing. Press Ctrl+C to stop.');console.log('Connect from Ghiras admin > Audio Studio; open '+origin+' only for standalone use.');});
server.on('error',e=>{console.error(e.message);process.exitCode=1;});
let stopping=false;
async function stop(){if(stopping)return;stopping=true;for(const j of jobs.values()){j.cancelled=true;if(j.status==='queued')j.status='cancelled';j.child?.kill();j.controller?.abort();}server.close();for(let i=0;running&&i<50;i++)await new Promise(r=>setTimeout(r,100));if(!running&&!receiving)await rm(root,{recursive:true,force:true}).catch(()=>{});else console.log('Workspace retained: '+root);process.exit(0);}
process.on('SIGINT',()=>void stop());process.on('SIGTERM',()=>void stop());
