import {createHash} from 'node:crypto';
import {createReadStream} from 'node:fs';
import {lstat,readdir,mkdir,copyFile,writeFile,readFile,realpath} from 'node:fs/promises';
import {resolve,join,relative,dirname,isAbsolute,basename,sep} from 'node:path';
import {fileURLToPath} from 'node:url';
const backend=resolve(dirname(fileURLToPath(import.meta.url)),'..');
const inside=(parent,child)=>{const r=relative(parent,child);return r===''||(!isAbsolute(r)&&r!=='..'&&!r.startsWith('..'+sep));};
async function hash(path){
  const h=createHash('sha256');for await(const bytes of createReadStream(path))h.update(bytes);return h.digest('hex');
}
async function walk(root,rel=''){
  const results=[];
  for(const name of (await readdir(join(root,rel))).sort()){
    const path=join(rel,name),info=await lstat(join(root,path));
    if(info.isSymbolicLink())throw Error('Symbolic links are not supported: '+path);
    if(info.isDirectory())results.push(...await walk(root,path));
    else if(info.isFile())results.push(path);
    else throw Error('Unsupported file: '+path);
  }
  return results;
}
export async function backupState(source,destination){
  const src=await realpath(source),target=join(await realpath(dirname(destination)),basename(destination));
  if(inside(src,target)||inside(target,src))throw Error('Backup must be outside source');
  const files=await walk(src);
  if(!files.length)throw Error('No local state to back up');
  await mkdir(target);
  const entries=[];
  for(const file of files){
    const from=join(src,file),to=join(target,'state',file);
    await mkdir(dirname(to),{recursive:true});
    const before=await hash(from);
    await copyFile(from,to);
    const after=await hash(from),copied=await hash(to);
    if(before!==after||before!==copied)throw Error('Source changed or copy failed: '+file);
    entries.push({path:file.split(sep).join('/'),sha256:copied,bytes:(await lstat(to)).size});
  }
  if(JSON.stringify(files)!==JSON.stringify(await walk(src)))throw Error('Local state changed during backup');
  for(const entry of entries){if(await hash(join(src,entry.path))!==entry.sha256)throw Error('Local state changed during backup: '+entry.path);}
  const manifest={version:1,createdAt:new Date().toISOString(),scope:'local-wrangler-state',files:entries};
  await writeFile(join(target,'manifest.json'),JSON.stringify(manifest,null,2),{flag:'wx'});
  return manifest;
}
export async function verifyState(destination){
  const root=await realpath(destination),manifest=JSON.parse(await readFile(join(root,'manifest.json'),'utf8'));
  if(manifest.version!==1||manifest.scope!=='local-wrangler-state'||!Array.isArray(manifest.files)||!manifest.files.length)throw Error('Invalid manifest');
  const state=join(root,'state');
  if((await lstat(state)).isSymbolicLink())throw Error('Unexpected state link');
  const actual=new Set((await walk(state)).map(p=>p.split(sep).join('/'))),expected=new Set();
  for(const entry of manifest.files){
    const path=entry.path;
    if(typeof path!=='string'||path.includes('\\')||path.includes(':')||path.split('/').some(p=>!p||p==='.'||p==='..')||isAbsolute(path)||!(/^[a-f0-9]{64}$/).test(entry.sha256)||expected.has(path))throw Error('Invalid manifest entry');
    expected.add(path);const full=join(state,path);
    if(!inside(state,full)||!actual.has(path))throw Error('Missing backup file: '+path);
    if((await lstat(full)).size!==entry.bytes||await hash(full)!==entry.sha256)throw Error('Corrupted backup file: '+path);
  }
  if(actual.size!==expected.size)throw Error('Unexpected backup files');
  return manifest;
}
async function main(){
  const [action,folder,confirmation]=process.argv.slice(2);
  if(!folder||!['create','verify'].includes(action))throw Error('Usage: local_backup.mjs create <new-folder> --wrangler-stopped | verify <folder>');
  const target=resolve(folder);
  if(action==='create'){
    if(confirmation!=='--wrangler-stopped')throw Error('Stop Wrangler completely first, then pass --wrangler-stopped');
    const parent=await realpath(dirname(target));
    if(inside(await realpath(resolve(backend,'..')),join(parent,basename(target))))throw Error('Choose a backup location outside the Git repository');
    const manifest=await backupState(join(backend,'.wrangler','state'),target);
    console.log('Backup verified during copy: '+manifest.files.length+' files. Keep it private.');
  }else console.log('Verified: '+(await verifyState(target)).files.length+' files.');
}
if(process.argv[1]&&resolve(process.argv[1])===fileURLToPath(import.meta.url)){
  main().catch(e=>{console.error(e.message);process.exitCode=1;});
}
