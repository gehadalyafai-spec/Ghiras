import test from 'node:test';
import assert from 'node:assert/strict';
import {createCloudAdmin} from '../src/cloud_admin.mjs';
import {buildAdminConfig} from '../tools/cloud_admin_setup.mjs';
import {buildConfigs} from '../tools/cloud_setup.mjs';
const env={ADMIN_HOST:'ghiras-admin-staging.ghiras.workers.dev',ADMIN_TOKEN:'a'.repeat(64)};
const origin='https://'+env.ADMIN_HOST;
test('account login requires verified Access and same-origin writes',async()=>{
  let calls=0;
  const core={async fetch(request){calls++;assert.equal(request.headers.get('Authorization'),'Bearer '+env.ADMIN_TOKEN);return new Response('ok');}};
  const denied=createCloudAdmin({verify:async()=>false,core});
  assert.equal((await denied.fetch(new Request(origin+'/admin/api/ping'),env)).status,403);
  const allowed=createCloudAdmin({verify:async()=>true,core});
  for(const headers of [{},{Origin:'https://other.example'}]){
    assert.equal((await allowed.fetch(new Request(origin+'/admin/api/draft',{method:'POST',headers}),env)).status,403);
  }
  assert.equal((await allowed.fetch(new Request(origin+'/admin/api/ping'),{ADMIN_HOST:env.ADMIN_HOST})).status,503);
  assert.equal(calls,0);
  assert.equal((await allowed.fetch(new Request(origin+'/admin/api/draft',{method:'POST',headers:{Origin:origin,Authorization:'Bearer untrusted'}}),env)).status,200);
  assert.equal(calls,1);
});
test('cloud HTML hides the bearer field and never renders internal token',async()=>{
  const worker=createCloudAdmin({verify:async()=>true,core:{fetch:async()=>new Response('fixture',{headers:{'Content-Security-Policy':"default-src 'none'"}})}});
  const r=await worker.fetch(new Request(origin+'/admin'),env),html=await r.text();
  assert.equal(r.status,200);
  assert.ok(html.includes('data-auth="access"'));
  assert.ok(!html.includes('id="token" type="password"'));
  assert.ok(!html.includes(env.ADMIN_TOKEN));
  assert.equal(r.headers.get('Content-Security-Policy'),"default-src 'none'");
});
test('admin config is independent, has no secret or preview and shares resource identifiers',()=>{
  const {publicConfig}=buildConfigs({databaseId:'12345678-1234-1234-1234-123456789abc',databaseName:'ghiras-staging',bucketName:'ghiras-staging-audio'});
  const config=buildAdminConfig(publicConfig,'ghiras');
  assert.equal(config.main,'src/cloud_admin.mjs');
  assert.equal(config.vars.ADMIN_HOST,env.ADMIN_HOST);
  assert.equal(config.preview_urls,false);
  assert.equal(config.workers_dev,true);
  assert.deepEqual(config.d1_databases,publicConfig.d1_databases);
  assert.deepEqual(config.r2_buckets,publicConfig.r2_buckets);
  assert.equal(Object.keys(config.vars).length,1);
  assert.throws(()=>buildAdminConfig(publicConfig,'../other'));
});

test('native Cloudflare context requires exact configured audience, not a spoofed header',async()=>{
  const configured={...env,ACCESS_TEAM:'ghiras-test',ACCESS_AUD:'b'.repeat(64)};
  let calls=0;
  const worker=createCloudAdmin({verify:async()=>false,core:{fetch:async()=>{calls++;return new Response('ok');}}});
  const request=()=>new Request(origin+'/admin/api/ping');
  assert.equal((await worker.fetch(request(),configured,{access:{aud:configured.ACCESS_AUD}})).status,200);
  assert.equal((await worker.fetch(request(),configured,{access:{aud:'other'}})).status,403);
  assert.equal((await worker.fetch(request(),env,{access:{aud:configured.ACCESS_AUD}})).status,403);
  assert.equal((await worker.fetch(new Request(origin+'/admin/api/ping',{headers:{'Cf-Access-Aud':configured.ACCESS_AUD}}),configured,{})).status,403);
  assert.equal(calls,1);
});
