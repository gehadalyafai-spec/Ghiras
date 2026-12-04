import test from 'node:test';
import assert from 'node:assert/strict';
import worker from '../src/worker.mjs';
import {parseRange} from '../src/audio_helpers.mjs';

test('range parsing handles seeking and rejects invalid requests',()=>{
  assert.deepEqual(parseRange('bytes=10-19',100),{offset:10,length:10});
  assert.deepEqual(parseRange('bytes=90-',100),{offset:90,length:10});
  assert.deepEqual(parseRange('bytes=-10',100),{offset:90,length:10});
  assert.throws(()=>parseRange('bytes=100-',100));
  assert.throws(()=>parseRange('bytes=0-1,3-4',100));
});
test('administration fails closed without configured secret',async()=>{
  const response=await worker.fetch(new Request('https://example.test/admin/api/episodes'),{});
  assert.equal(response.status,401);
});
test('public catalog strips internal rights and storage metadata',async()=>{
  const env={DB:{prepare(sql){assert.match(sql,/rights_status='approved'/);return{bind(){return{all:async()=>({results:[{id:'one',title:'عنوان',speaker:'متحدث',description:'',duration_seconds:60,download_allowed:0,rights_reference:'private',audio_key:'private'}]})}}}}}};
  const response=await worker.fetch(new Request('https://example.test/v1/episodes'),env);
  const data=await response.json();
  assert.equal(data.items[0].download_path,null);
  assert.equal('rights_reference' in data.items[0],false);
  assert.equal('audio_key' in data.items[0],false);
});
test('download endpoint refuses non-downloadable episodes',async()=>{
  const env={DB:{prepare(){return{bind(){return{first:async()=>({download_allowed:0})}}}}}};
  assert.equal((await worker.fetch(new Request('https://example.test/v1/download/one'),env)).status,404);
});

test('worker entrypoint exports only the default handler',async()=>{
  const entry=await import('../src/worker.mjs');
  assert.deepEqual(Object.keys(entry),['default']);
});
