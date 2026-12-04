import test from 'node:test';
import assert from 'node:assert/strict';
import {Script} from 'node:vm';
import {publicationIssues} from '../src/editorial.mjs';
import worker from '../src/worker.mjs';

const ready={rights_status:'approved',rights_reference:'documented permission',music_free:1,ads_free:1,reviewed:1,audio_key:'audio/example.mp3',duration_seconds:240};
test('publish requires documented rights and review; download permission is optional',()=>{
  assert.deepEqual(publicationIssues({...ready,download_allowed:0}),[]);
  assert.deepEqual(publicationIssues({...ready,rights_reference:' ',reviewed:0,ads_free:0}),['rights_reference','ads_review','content_review']);
});
test('private preview rejects unauthorized requests before storage access',async()=>{
  const r=await worker.fetch(new Request('https://example.test/admin/api/preview/one'),{});
  assert.equal(r.status,401);
});
test('authenticated preview returns private audio without exposing its storage key',async()=>{
  const secret='a'.repeat(64);
  const env={ADMIN_TOKEN:secret,DB:{prepare(){return {bind(id){assert.equal(id,'one');return {first:async()=>({audio_key:'audio/example.mp3'})}}}}},AUDIO:{head:async()=>({size:3}),get:async()=>({body:new Uint8Array([1,2,3])})}};
  const r=await worker.fetch(new Request('https://example.test/admin/api/preview/one',{headers:{Authorization:'Bearer '+secret}}),env);
  assert.equal(r.status,200);
  assert.equal(r.headers.get('Cache-Control'),'no-store');
  assert.equal(r.headers.get('Content-Type'),'audio/mpeg');
  assert.deepEqual([...new Uint8Array(await r.arrayBuffer())],[1,2,3]);
});
test('admin HTML permits only blob audio playback and contains preview controls',async()=>{
  const r=await worker.fetch(new Request('https://example.test/admin'),{});
  assert.match(r.headers.get('Content-Security-Policy'),/media-src blob:/);
  const html=await r.text();
  assert.ok(html.includes('id="previewAudio"'));
  assert.ok(html.includes('id="formMessage"'));
  assert.ok(html.includes('id="bulkFiles"'));
  assert.ok(html.includes('function createBulkQueueHelpers()'));
  assert.ok(html.includes("byId('bulkStart').onclick"));
  const script=html.split('<script>')[1].split('</script>')[0];
  assert.doesNotThrow(()=>new Script(script));
});

test('incomplete review returns explicit missing conditions, without publishing',async()=>{
  const secret='a'.repeat(64);
  const env={ADMIN_TOKEN:secret,DB:{prepare(){return {bind(){return {first:async()=>({...ready,revision:'v1',rights_reference:'',ads_free:0})}}}}}};
  const r=await worker.fetch(new Request('https://example.test/admin/api/publish/one',{method:'POST',headers:{Authorization:'Bearer '+secret,'Content-Type':'application/json'},body:JSON.stringify({revision:'v1'})}),env);
  assert.equal(r.status,409);
  assert.deepEqual((await r.json()).missing,['rights_reference','ads_review']);
});
test('public search binds filters and retains publication visibility checks',async()=>{
  const query='test\u0027 OR 1=1';
  const env={DB:{prepare(sql){
    assert.match(sql,/e.status='published'/);
    assert.match(sql,/rights_status='approved'/);
    assert.ok(!sql.includes(query));
    assert.match(sql,/c.name=\?/);
    return {bind(...args){assert.deepEqual(args,['مجالس العلم',"test'",'or','1=1',30]);return {all:async()=>({results:[]})}}};
  }}};
  const url=new URL('https://example.test/v1/episodes');
  url.search=new URLSearchParams({q:query,category:'مجالس العلم',page:'2'});
  const r=await worker.fetch(new Request(url),env);
  assert.equal(r.status,200);
  assert.deepEqual(await r.json(),{items:[],next_page:null});
});
test('public search rejects oversized filters before database access',async()=>{
  const url=new URL('https://example.test/v1/episodes');
  url.searchParams.set('q','x'.repeat(121));
  const r=await worker.fetch(new Request(url),{});
  assert.equal(r.status,400);
});

test('withdrawn episode can be republished with current revision and valid review',async()=>{
  const secret='a'.repeat(64);
  const env={ADMIN_TOKEN:secret,DB:{prepare(sql){
    assert.match(sql,/status IN \('draft','withdrawn'\)/);
    return {bind(){return {first:async()=>({...ready,status:'withdrawn',revision:'v1'}),run:async()=>({meta:{changes:1}})}}};
  }},AUDIO:{head:async()=>({size:100})}};
  const r=await worker.fetch(new Request('https://example.test/admin/api/publish/one',{method:'POST',headers:{Authorization:'Bearer '+secret,'Content-Type':'application/json'},body:JSON.stringify({revision:'v1'})}),env);
  assert.equal(r.status,200);
});
test('draft save confirms returned revision rather than FTS trigger change count',async()=>{
  const secret='a'.repeat(64);
  let saved;
  const env={ADMIN_TOKEN:secret,DB:{prepare(sql){return{bind(...args){if(sql.startsWith('UPDATE episodes')){assert.match(sql,/RETURNING id,revision/);saved={id:args.at(-2),revision:args.at(-3)};}return {first:async()=>({status:'withdrawn',revision:'v1',audio_key:'audio/example.mp3'})};}}},batch:async()=>[{meta:{changes:9},results:[saved]}]}};
  const r=await worker.fetch(new Request('https://example.test/admin/api/draft',{method:'POST',headers:{Authorization:'Bearer '+secret,'Content-Type':'application/json'},body:JSON.stringify({id:'one',title:'درس',audio_key:'audio/example.mp3',duration_seconds:240,revision:'v1'})}),env);
  assert.equal(r.status,200);
});
