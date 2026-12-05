import {readFile,writeFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
import {buildConfigs} from './cloud_setup.mjs';

// Reuse the known public resource identifiers, never copy a token or remote-dev setting.
export function buildAdminConfig(publicConfig,subdomain){
  if(typeof subdomain!=='string'||! /^(?:[a-z0-9]|[a-z0-9][a-z0-9-]{0,61}[a-z0-9])$/.test(subdomain))throw Error('Invalid workers.dev account subdomain');
  const db=publicConfig.d1_databases?.find(b=>b.binding==='DB'),r2=publicConfig.r2_buckets?.find(b=>b.binding==='AUDIO');
  if(publicConfig.main!=='src/cloud_public.mjs'||!db||!r2)throw Error('Expected existing public cloud config');
  const {publicConfig:clean}=buildConfigs({databaseId:db.database_id,databaseName:db.database_name,bucketName:r2.bucket_name});
  return {...clean,name:'ghiras-admin-staging',main:'src/cloud_admin.mjs',workers_dev:true,preview_urls:false,
    vars:{ADMIN_HOST:'ghiras-admin-staging.'+subdomain+'.workers.dev'}};
}
async function main(){
  if(process.argv.length!==3)throw Error('Usage: npm run cloud:admin -- <workers.dev account subdomain>');
  const publicConfig=JSON.parse(await readFile('wrangler.public.generated.jsonc','utf8'));
  const config=buildAdminConfig(publicConfig,process.argv[2]);
  const path='wrangler.admin.generated.jsonc',content=JSON.stringify(config,null,2)+'\n';
  try{
    if(await readFile(path,'utf8')!==content)throw Error('Existing admin config differs; review manually.');
  }catch(e){if(e.code!=='ENOENT')throw e;await writeFile(path,content,{flag:'wx'});}
  console.log('Ready: '+path+'; admin denies access until Access issuer/audience and internal token are configured.');
}
if(process.argv[1]&&resolve(process.argv[1])===fileURLToPath(import.meta.url)){
  main().catch(e=>{console.error(e.message);process.exitCode=1;});
}
