import test from 'node:test';
import assert from 'node:assert/strict';
import {mkdtemp,mkdir,writeFile,rm} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {backupState,verifyState} from '../tools/local_backup.mjs';
import {checkCloudConfig} from '../tools/cloud_preflight.mjs';
test('backup refuses overwrite and detects corruption',async t=>{
  const root=await mkdtemp(join(tmpdir(),'ghiras-backup-'));
  t.after(()=>rm(root,{recursive:true,force:true}));
  const source=join(root,'source'),target=join(root,'backup');
  await mkdir(source);await writeFile(join(source,'fixture.db'),'database');
  assert.equal((await backupState(source,target)).files.length,1);
  assert.equal((await verifyState(target)).files.length,1);
  await assert.rejects(()=>backupState(source,target));
  await writeFile(join(target,'state','fixture.db'),'corrupted');
  await assert.rejects(()=>verifyState(target),/Corrupted/);
});
test('static config accepts isolated staging and rejects public endpoints',()=>{
  const valid={name:'ghiras-catalog-staging',main:'src/worker.mjs',workers_dev:false,preview_urls:false,
    d1_databases:[{binding:'DB',database_name:'ghiras-staging',database_id:'12345678-1234-1234-1234-123456789abc',migrations_dir:'migrations'}],
    r2_buckets:[{binding:'AUDIO',bucket_name:'ghiras-staging-audio'}]};
  assert.deepEqual(checkCloudConfig(valid),[]);
  assert.ok(checkCloudConfig({...valid,workers_dev:true,routes:['example.test/*'],vars:{ADMIN_TOKEN:'secret'}}).length>=3);
  assert.ok(checkCloudConfig({}).length>=4);
});
