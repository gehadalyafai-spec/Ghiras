import {readFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
export function checkCloudConfig(config){
  const issues=[];
  if(!config||typeof config!=='object'||Array.isArray(config))return ['Configuration must be a JSON object'];
  if(config.name!=='ghiras-catalog-staging'||config.main!=='src/worker.mjs')issues.push('Use the staging Worker name and entrypoint');
  if(config.workers_dev!==false||config.preview_urls!==false)issues.push('Disable public workers.dev and preview URLs');
  if(config.routes?.length||config.route||config.env)issues.push('Expected isolated staging config without routes or env overrides');
  const dbs=config.d1_databases,db=Array.isArray(dbs)&&dbs.length===1?dbs[0]:null;
  if(!db||db.binding!=='DB'||typeof db.database_name!=='string'||!db.database_name||db.database_name==='ghiras-local'||db.migrations_dir!=='migrations'||typeof db.database_id!=='string'||!(/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i).test(db.database_id)||db.database_id==='00000000-0000-0000-0000-000000000000')issues.push('Enter one real staging D1 UUID with DB binding and migrations directory');
  const buckets=config.r2_buckets,bucket=Array.isArray(buckets)&&buckets.length===1?buckets[0]:null;
  if(!bucket||bucket.binding!=='AUDIO'||typeof bucket.bucket_name!=='string'||!(/^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$/).test(bucket.bucket_name)||bucket.bucket_name==='ghiras-local-audio')issues.push('Enter a separate staging R2 bucket with AUDIO binding');
  if(config.vars&&Object.keys(config.vars).some(key=>/TOKEN|SECRET|PASSWORD|KEY/i.test(key)))issues.push('Remove secrets from plaintext vars');
  return issues;
}
async function main(){
  const config=JSON.parse(await readFile(process.argv[2]||'wrangler.cloud.jsonc','utf8')),issues=checkCloudConfig(config);
  if(issues.length){for(const issue of issues)console.error('- '+issue);process.exitCode=1;}
  else console.log('Static staging config check passed. No network calls made. Verify account, bindings, access protection and cost controls separately.');
}
if(process.argv[1]&&resolve(process.argv[1])===fileURLToPath(import.meta.url)){
  main().catch(e=>{console.error(e.message);process.exitCode=1;});
}
