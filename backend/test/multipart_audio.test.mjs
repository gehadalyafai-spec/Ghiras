import test from 'node:test';
import assert from 'node:assert/strict';
import {PART_BYTES,MAX_LARGE_AUDIO,partLength,validLargeSize,validateParts,signSession,readSession,multipartAudio} from '../src/multipart_audio.mjs';
import worker from '../src/worker.mjs';
const secret='a'.repeat(64),size=PART_BYTES*4+17;
test('large audio uses bounded uniform parts and a smaller final part',()=>{
  assert.equal(validLargeSize(25*1024*1024),false);
  assert.equal(validLargeSize(MAX_LARGE_AUDIO+1),false);
  assert.equal(partLength(size,1),PART_BYTES);
  assert.equal(partLength(size,5),17);
  assert.equal(partLength(size,6),0);
  const parts=Array.from({length:5},(_,i)=>({partNumber:i+1,etag:'etag-'+i}));
  assert.equal(validateParts(size,parts),true);
  assert.equal(validateParts(size,parts.slice(1)),false);
  assert.equal(validateParts(size,[...parts].reverse()),false);
});
test('signed upload session cannot be tampered, reused after expiry or moved across secrets',async()=>{
  const session={version:1,key:'audio/example.mp3',uploadId:'fixture-id',size,expires:Date.now()+10000};
  const token=await signSession(secret,session);
  assert.deepEqual(await readSession(secret,token),session);
  assert.equal(await readSession('b'.repeat(64),token),null);
  assert.equal(await readSession(secret,token+'x'),null);
  assert.equal(await readSession(secret,token,session.expires),null);
});
test('multipart upload stays behind admin authorization',async()=>{
  const response=await worker.fetch(new Request('https://example.test/admin/api/multipart/start',{method:'POST'}),{});
  assert.equal(response.status,401);
});
test('a short final part is accepted and a completed object is recoverable',async()=>{
  const session={version:1,key:'audio/example.mp3',uploadId:'fixture-id',size,expires:Date.now()+10000};
  const token=await signSession(secret,session);
  const env={ADMIN_TOKEN:secret,AUDIO:{resumeMultipartUpload(key,id){assert.equal(key,session.key);assert.equal(id,session.uploadId);return {uploadPart:async(n,bytes)=>{assert.equal(n,5);assert.equal(bytes.length,17);return {partNumber:n,etag:'ok'};}};},head:async()=>({size})}};
  const headers={'X-Ghiras-Upload-Session':token,'Content-Type':'application/octet-stream'};
  const r=await multipartAudio(new Request('https://example.test/part?number=5',{method:'PUT',headers,body:new Uint8Array(17)}),env,'part',()=>{throw Error('not JSON');});
  assert.equal(r.status,200);
  const complete=await multipartAudio(new Request('https://example.test/complete',{method:'POST',headers}),env,'complete',async()=>({parts:Array.from({length:5},(_,i)=>({partNumber:i+1,etag:'ok'}))}));
  assert.equal(complete.status,201);
  assert.equal((await complete.json()).audio_key,session.key);
});
