import test from 'node:test';
import assert from 'node:assert/strict';
import {webcrypto} from 'node:crypto';
import publicWorker from '../src/cloud_public.mjs';
import adminWorker from '../src/cloud_admin.mjs';
import {verifyAccess} from '../src/access_gate.mjs';
import {buildConfigs} from '../tools/cloud_setup.mjs';

const env={ACCESS_TEAM:'ghiras-test',ACCESS_AUD:'a'.repeat(64),ADMIN_HOST:'admin.example.test'};
test('public Worker never dispatches administration',async()=>{
  for(const path of ['/admin','/admin/api/overview','/admin/api/upload/mp3','/admin/api/multipart/start']){
    for(const method of ['GET','POST','PUT']){
      assert.equal((await publicWorker.fetch(new Request('https://example.test'+path,{method}),{})).status,404);
    }
  }
  assert.equal((await publicWorker.fetch(new Request('https://example.test/v1/health'),{})).status,200);
});
test('admin denies missing Access JWT and wrong host before touching DB',async()=>{
  assert.equal((await adminWorker.fetch(new Request('https://admin.example.test/admin'),env)).status,403);
  assert.equal((await adminWorker.fetch(new Request('https://other.example.test/admin'),env)).status,404);
  assert.equal((await adminWorker.fetch(new Request('https://admin.example.test/v1/health'),env)).status,404);
});
test('Access checks RS256 signature, issuer, audience and expiration',async()=>{
  const {privateKey,publicKey}=await webcrypto.subtle.generateKey({name:'RSASSA-PKCS1-v1_5',modulusLength:2048,publicExponent:new Uint8Array([1,0,1]),hash:'SHA-256'},true,['sign','verify']);
  const jwk={...await webcrypto.subtle.exportKey('jwk',publicKey),kid:'fixture',alg:'RS256',use:'sig'};
  const now=Date.now(),sec=Math.floor(now/1000);
  const encode=value=>Buffer.from(JSON.stringify(value)).toString('base64url');
  const sign=async claims=>{
    const data=encode({alg:'RS256',kid:'fixture'})+'.'+encode(claims);
    return data+'.'+Buffer.from(await webcrypto.subtle.sign('RSASSA-PKCS1-v1_5',privateKey,new TextEncoder().encode(data))).toString('base64url');
  };
  const claims={iss:'https://ghiras-test.cloudflareaccess.com',aud:[env.ACCESS_AUD],iat:sec,exp:sec+60};
  const fetcher=async url=>{assert.equal(url,'https://ghiras-test.cloudflareaccess.com/cdn-cgi/access/certs');return Response.json({keys:[jwk]});};
  const check=token=>verifyAccess(new Request('https://admin.example.test/admin',{headers:{'Cf-Access-Jwt-Assertion':token}}),env,{fetcher,now});
  const valid=await sign(claims);
  assert.equal(await check(valid),true);
  assert.equal(await check(await sign({...claims,aud:['other']})),false);
  assert.equal(await check(await sign({...claims,iss:'https://other.cloudflareaccess.com'})),false);
  assert.equal(await check(await sign({...claims,exp:sec})),false);
  const [head,payload,sig]=valid.split('.');
  assert.equal(await check(head+'.'+payload+'.'+(sig[0]==='A'?'B':'A')+sig.slice(1)),false);
});
test('generated configuration isolates public and private entrypoints',()=>{
  const args={databaseId:'12345678-1234-1234-1234-123456789abc',databaseName:'ghiras-staging',bucketName:'ghiras-staging-audio'};
  const config=buildConfigs(args);
  assert.equal(config.publicConfig.main,'src/cloud_public.mjs');
  assert.equal(config.publicConfig.preview_urls,false);
  assert.equal(config.adminConfig,null);
  const pair=buildConfigs({...args,adminHost:env.ADMIN_HOST,team:env.ACCESS_TEAM,audience:env.ACCESS_AUD});
  assert.equal(pair.adminConfig.workers_dev,false);
  assert.deepEqual(pair.adminConfig.d1_databases,pair.publicConfig.d1_databases);
  assert.throws(()=>buildConfigs({...args,adminHost:'admin.example.test'}));
  assert.throws(()=>buildConfigs({...args,databaseId:'00000000-0000-0000-0000-000000000000'}));
});
test('readiness reports missing schema without exposing details',async()=>{
  assert.equal((await publicWorker.fetch(new Request('https://example.test/v1/ready'),{})).status,503);
  const db={prepare(){return {first:async()=>null}}};
  const response=await publicWorker.fetch(new Request('https://example.test/v1/ready'),{DB:db,AUDIO:{list:async()=>({objects:[]})}});
  assert.deepEqual(await response.json(),{ok:true,schema:5});
});
