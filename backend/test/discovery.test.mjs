import test from 'node:test';
import assert from 'node:assert/strict';
import {publicDirectory,selectedEpisodes,setFeatured} from '../src/public_discovery.mjs';
import worker from '../src/worker.mjs';
test('public directory requires eligible content and separates series by speaker',async()=>{
  const env={DB:{prepare(sql){assert.match(sql,/e.status='published'/);assert.match(sql,/e.rights_status='approved'/);assert.ok(sql.includes("GROUP BY e.series_title,COALESCE(s.name,'')"));return {bind(offset){assert.equal(offset,0);return {all:async()=>({results:[{name:'زاد',speaker:'أحمد',total:2,seconds:120}]})}}}}}};
  const r=await worker.fetch(new Request('https://example.test/v1/directory?kind=series'),env);
  assert.equal(r.status,200);assert.equal((await r.json()).items[0].total,2);
});
test('featured returns public fields only; admin mutation requires authorization',async()=>{
  const env={DB:{prepare(sql){assert.match(sql,/e.status='published'/);assert.match(sql,/JOIN featured_episodes/);return {all:async()=>({results:[{id:'one',title:'درس',description:'',duration_seconds:60,rights_reference:'private',audio_key:'private',download_allowed:0}]})}}}};
  const r=await worker.fetch(new Request('https://example.test/v1/featured'),env);
  assert.equal(r.status,200);
  const row=(await r.json()).items[0];assert.equal(row.id,'one');assert.equal('rights_reference' in row,false);assert.equal('audio_key' in row,false);
  assert.equal((await worker.fetch(new Request('https://example.test/admin/api/featured/one',{method:'POST'}),{})).status,401);
});
test('selection mutation only modifies featured table and enforces cap',async()=>{
  let count=0;
  const db={prepare(sql){assert.match(sql,/INSERT INTO featured_episodes/);assert.match(sql,/COUNT\(\*\).*<12/);assert.match(sql,/e.status='published'/);return {bind(id){assert.equal(id,'one');return {run:async()=>{count++;return {meta:{changes:1}}}}}}}};
  assert.equal(await setFeatured(db,'one',true,"e.status='published'"),true);assert.equal(count,1);
});
test('unnamed series speaker filter and ordering are explicit',async()=>{
  const env={DB:{prepare(sql){assert.ok(sql.includes("COALESCE(s.name,'')=''"));assert.ok(sql.includes('ORDER BY CASE WHEN e.series_number=0'));return {bind(...args){assert.deepEqual(args,['زاد',0]);return {all:async()=>({results:[]})}}}}}};
  const url=new URL('https://example.test/v1/episodes');url.search=new URLSearchParams({series:'زاد',speaker:''});
  assert.equal((await worker.fetch(new Request(url),env)).status,200);
});
