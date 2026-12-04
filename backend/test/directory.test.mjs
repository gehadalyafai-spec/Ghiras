import test from 'node:test';
import assert from 'node:assert/strict';
import {readDirectory,directoryFilter,inspectStorage} from '../src/catalog_directory.mjs';
import worker from '../src/worker.mjs';
test('series identities include speaker and title, not just the series name',()=>{
  assert.deepEqual(directoryFilter('series','speaker-1','زاد'),{sql:" AND e.series_title=? AND COALESCE(e.speaker_id,'')=?",args:['زاد','speaker-1']});
  assert.throws(()=>directoryFilter('evil','a','b'));
});
test('directory pagination is bounded',async()=>{
  const db={prepare(sql){assert.match(sql,/GROUP BY e.series_title,e.speaker_id/);return {bind(offset){assert.equal(offset,30);return {all:async()=>({results:Array.from({length:31},(_,i)=>({id:String(i)}))})}}}}};
  const result=await readDirectory(db,'series',2);
  assert.equal(result.items.length,30);assert.equal(result.next_page,3);
  await assert.rejects(()=>readDirectory(db,'invalid',1),RangeError);
});
test('storage audit marks references without deleting objects',async()=>{
  const bucket={list:async options=>{assert.equal(options.limit,50);assert.equal(options.prefix,'audio/');return {objects:[{key:'audio/a.mp3',size:3},{key:'audio/b.mp3',size:8}],truncated:false};}};
  const db={prepare(sql){assert.match(sql,/IN \(\?,\?\)/);return {bind(...args){assert.deepEqual(args,['audio/a.mp3','audio/b.mp3']);return {all:async()=>({results:[{audio_key:'audio/a.mp3'}]})}}}}};
  const result=await inspectStorage(db,bucket,'');
  assert.equal(result.bytes,11);assert.equal(result.unreferenced,1);assert.equal(result.items[0].referenced,true);
});
test('directory and storage administration are private',async()=>{
  for(const path of ['/admin/api/directory','/admin/api/storage','/admin/api/categories']){
    const r=await worker.fetch(new Request('https://example.test'+path),{});
    assert.equal(r.status,401);
  }
});

test('public facets only include eligible published content and cap values',async()=>{
  let calls=0;
  const env={DB:{prepare(sql){
    assert.match(sql,/e.status='published'/);
    assert.match(sql,/rights_status='approved'/);
    assert.match(sql,/LIMIT 201/);
    calls++;
    return {all:async()=>({results:Array.from({length:201},(_,i)=>({name:'item-'+i}))})};
  }}};
  const r=await worker.fetch(new Request('https://example.test/v1/facets'),env);
  assert.equal(r.status,200);assert.equal(calls,3);
  const data=await r.json();
  assert.equal(data.categories.length,200);
  assert.equal(data.categories_truncated,true);
});

test('cover audit checks cover references separately from audio',async()=>{
  const bucket={list:async options=>{assert.equal(options.prefix,'covers/');return {objects:[{key:'covers/a.jpg',size:10}],truncated:false};}};
  const db={prepare(sql){assert.match(sql,/SELECT DISTINCT cover_key/);return{bind(){return{all:async()=>({results:[{cover_key:'covers/a.jpg'}]})}}}}};
  const result=await inspectStorage(db,bucket,'','covers');
  assert.equal(result.unreferenced,0);
  assert.equal(result.bytes,10);
});
