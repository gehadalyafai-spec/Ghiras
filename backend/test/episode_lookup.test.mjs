import test from 'node:test';
import assert from 'node:assert/strict';
import worker from '../src/worker.mjs';
test('lookup for saved entries checks publication and does not expose private data',async()=>{
  const env={DB:{prepare(sql){assert.match(sql,/e.status='published'/);assert.match(sql,/rights_status='approved'/);return {bind(id){assert.equal(id,'one');return {first:async()=>null}}}}}};
  const r=await worker.fetch(new Request('https://example.test/v1/episode?id=one'),env);
  assert.equal(r.status,200);
  assert.deepEqual(await r.json(),{items:[]});
});
test('feature ordering remains private',async()=>{
  const r=await worker.fetch(new Request('https://example.test/admin/api/feature-priority/one',{method:'POST'}),{});
  assert.equal(r.status,401);
});
