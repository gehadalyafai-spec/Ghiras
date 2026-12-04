import {readFile,writeFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
const uuid=/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i;
const resource=/^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$/;
export function buildConfigs({databaseId,databaseName,bucketName,adminHost,team,audience}){
  if(typeof databaseId!=='string'||!uuid.test(databaseId)||databaseId==='00000000-0000-0000-0000-000000000000')throw Error('Real D1 UUID required');
  if(typeof databaseName!=='string'||typeof bucketName!=='string'||!resource.test(databaseName)||databaseName==='ghiras-local'||!resource.test(bucketName)||bucketName==='ghiras-local-audio')throw Error('Separate staging resources required');
  const common={compatibility_date:'2026-01-01',preview_urls:false,
    d1_databases:[{binding:'DB',database_name:databaseName,database_id:databaseId,migrations_dir:'migrations'}],
    r2_buckets:[{binding:'AUDIO',bucket_name:bucketName}]};
  const publicConfig={...common,name:'ghiras-public-staging',main:'src/cloud_public.mjs',workers_dev:true};
  let adminConfig=null;
  if(adminHost||team||audience){
    if(typeof adminHost!=='string'||adminHost.length>253||!/^([a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z][a-z0-9-]{1,62}$/.test(adminHost)||
      adminHost.endsWith('.workers.dev')||adminHost.endsWith('.cloudflareaccess.com')||
      !/^[a-z0-9][a-z0-9-]{0,62}$/.test(team||'')||!(/^[a-f0-9]{64}$/i).test(audience||''))throw Error('Admin custom hostname, Access team and AUD are all required');
    adminConfig={...common,name:'ghiras-admin-staging',main:'src/cloud_admin.mjs',workers_dev:false,
      routes:[{pattern:adminHost,custom_domain:true}],vars:{ADMIN_HOST:adminHost,ACCESS_TEAM:team,ACCESS_AUD:audience}};
  }
  return {publicConfig,adminConfig};
}
async function main(){
  const [databaseId,databaseName,bucketName,adminHost,team,audience,...extra]=process.argv.slice(2);
  if(extra.length||!databaseId||!databaseName||!bucketName)throw Error('Usage: cloud:setup -- <D1 UUID> <D1 name> <R2 bucket> [admin hostname team AUD]');
  const {publicConfig,adminConfig}=buildConfigs({databaseId,databaseName,bucketName,adminHost,team,audience});
  // Exclusive writes; do not overwrite existing settings.
  const outputs=adminConfig?[['wrangler.public.generated.jsonc',publicConfig],['wrangler.admin.generated.jsonc',adminConfig]]:[['wrangler.public.generated.jsonc',publicConfig]];
  // Identical generated settings are reusable; conflicting settings are never overwritten.
  const pending=[];
  for(const [path,config] of outputs){
    const content=JSON.stringify(config,null,2)+'\n';
    try{
      const previous=await readFile(path,'utf8');
      if(previous!==content)throw Error('Conflicting existing configuration: '+path);
    }catch(e){if(e.code!=='ENOENT')throw e;pending.push([path,content]);}
  }
  for(const [path,content] of pending)await writeFile(path,content,{flag:'wx'});
  console.log('Ready: '+outputs.map(([path])=>path).join(', ')+'. No network calls or deployment. Review resources first.');
}
if(process.argv[1]&&resolve(process.argv[1])===fileURLToPath(import.meta.url)){
  main().catch(e=>{console.error(e.message);process.exitCode=1;});
}
