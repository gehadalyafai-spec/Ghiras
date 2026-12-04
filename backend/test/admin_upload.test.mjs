import test from 'node:test';
import assert from 'node:assert/strict';
import worker from '../src/worker.mjs';
import {uploadAudio,MAX_UPLOAD_BYTES} from '../src/audio_helpers.mjs';

test('upload route rejects requests without administrator authorization',async()=>{
  const result=await worker.fetch(new Request('https://example.test/admin/api/upload/mp3',{method:'PUT',body:'a'}),{});
  assert.equal(result.status,401);
});
test('rejects unsupported media and oversized upload before storage',async()=>{
  const invalid=new Request('https://example.test/upload',{method:'PUT',headers:{'Content-Type':'text/html','Content-Length':'1'},body:'a'});
  assert.equal((await uploadAudio(invalid,{},'mp3')).status,415);
  const big=new Request('https://example.test/upload',{method:'PUT',headers:{'Content-Type':'audio/mpeg','Content-Length':String(MAX_UPLOAD_BYTES+1)},body:'a'});
  assert.equal((await uploadAudio(big,{},'mp3')).status,413);
});
test('rejects truncated uploads',async()=>{
  const req=new Request('https://example.test/upload',{method:'PUT',headers:{'Content-Type':'audio/mpeg','Content-Length':'3'},body:'a'});
  assert.equal((await uploadAudio(req,{},'mp3')).status,400);
});
test('uploads use a fresh key and private storage binding',async()=>{
  const keys=[];
  const env={AUDIO:{put:async(key,bytes,options)=>{keys.push(key);assert.deepEqual([...bytes],[1,2,3]);assert.equal(options.httpMetadata.contentType,'audio/mpeg');return {key};}}};
  for(let i=0;i<2;i++){
    const req=new Request('https://example.test/upload',{method:'PUT',headers:{'Content-Type':'audio/mpeg','Content-Length':'3'},body:new Uint8Array([1,2,3])});
    const response=await uploadAudio(req,env,'mp3');assert.equal(response.status,201);
    assert.match((await response.json()).audio_key,/^audio\/[a-f0-9-]+\.mp3$/);
  }
  assert.notEqual(keys[0],keys[1]);
});

test('browser size header works when runtime omits content length',async()=>{
  const env={AUDIO:{put:async(key,bytes)=>{assert.equal(bytes.byteLength,3);return {key};}}};
  const req=new Request('https://example.test/upload',{method:'PUT',headers:{'Content-Type':'audio/mpeg','X-Ghiras-Upload-Size':'3'},body:new Uint8Array([1,2,3])});
  assert.equal((await uploadAudio(req,env,'mp3')).status,201);
});
test('conflicting size headers are rejected before storage',async()=>{
  const req=new Request('https://example.test/upload',{method:'PUT',headers:{'Content-Type':'audio/mpeg','Content-Length':'3','X-Ghiras-Upload-Size':'4'},body:new Uint8Array([1,2,3])});
  assert.equal((await uploadAudio(req,{},'mp3')).status,400);
});
