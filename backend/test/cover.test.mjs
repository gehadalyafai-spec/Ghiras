import test from 'node:test';
import assert from 'node:assert/strict';
import {jpegDimensions,validCoverKey} from '../src/cover_helpers.mjs';
import worker from '../src/worker.mjs';
test('bounded JPEG header inspection',()=>{
  const bytes=Uint8Array.from([255,216,255,192,0,8,8,2,0,2,0,0,255,217]);
  assert.deepEqual(jpegDimensions(bytes),{width:512,height:512});
  assert.equal(jpegDimensions(Uint8Array.from([1,2,3])),null);
  assert.equal(validCoverKey('covers/abc.jpg'),true);
  assert.equal(validCoverKey('audio/abc.mp3'),false);
});
test('cover upload requires authentication; public cover requires publication',async()=>{
  assert.equal((await worker.fetch(new Request('https://example.test/admin/api/cover/one',{method:'PUT'}),{})).status,401);
  const env={DB:{prepare(sql){assert.match(sql,/e.status='published'/);assert.match(sql,/rights_status='approved'/);return{bind(){return{first:async()=>null}}}}}};
  assert.equal((await worker.fetch(new Request('https://example.test/v1/cover/one'),env)).status,404);
});
