import {audioType,MAX_UPLOAD_BYTES} from './audio_helpers.mjs';

export const PART_BYTES=8*1024*1024;
export const MAX_LARGE_AUDIO=200*1024*1024;
const extensions=['mp3','m4a','aac','wav','flac'];
const keyPattern=/^audio\/[a-zA-Z0-9_-]{1,80}\.(mp3|m4a|aac|wav|flac)$/;
const json=(body,status=200)=>new Response(JSON.stringify(body),{status,headers:{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff'}});
const error=(message,status)=>json({error:message},status);
const encoder=new TextEncoder();
const decoder=new TextDecoder();
const encode=bytes=>btoa(String.fromCharCode(...bytes)).replaceAll('+','-').replaceAll('/','_').replace(/=+$/,'');
const decode=value=>Uint8Array.from(atob(value.replaceAll('-','+').replaceAll('_','/')),c=>c.charCodeAt(0));
const hmacKey=secret=>crypto.subtle.importKey('raw',encoder.encode('ghiras-multipart-v1:'+secret),{name:'HMAC',hash:'SHA-256'},false,['sign','verify']);
export function validLargeSize(size){return Number.isSafeInteger(size)&&size>MAX_UPLOAD_BYTES&&size<=MAX_LARGE_AUDIO;}
export function partLength(size,number){
  if(!validLargeSize(size)||!Number.isInteger(number)||number<1||number>Math.ceil(size/PART_BYTES))return 0;
  return Math.min(PART_BYTES,size-(number-1)*PART_BYTES);
}
export function validateParts(size,parts){
  return validLargeSize(size)&&Array.isArray(parts)&&parts.length===Math.ceil(size/PART_BYTES)&&parts.every((p,i)=>
    p&&p.partNumber===i+1&&typeof p.etag==='string'&&p.etag.length>0&&p.etag.length<=256&&!/[\x00-\x1f\x7f]/.test(p.etag));
}
export async function signSession(secret,session){
  const payload=encode(encoder.encode(JSON.stringify(session)));
  const sig=await crypto.subtle.sign('HMAC',await hmacKey(secret),encoder.encode(payload));
  return payload+'.'+encode(new Uint8Array(sig));
}
export async function readSession(secret,token,now=Date.now()){
  try{
    if(typeof token!=='string'||token.length>8192||!/^[-_A-Za-z0-9]+\.[-_A-Za-z0-9]+$/.test(token))return null;
    const [payload,signature]=token.split('.');
    if(!await crypto.subtle.verify('HMAC',await hmacKey(secret),decode(signature),encoder.encode(payload)))return null;
    const s=JSON.parse(decoder.decode(decode(payload)));
    if(!s||s.version!==1||!keyPattern.test(s.key)||typeof s.uploadId!=='string'||!s.uploadId||s.uploadId.length>2048||
      !validLargeSize(s.size)||!Number.isSafeInteger(s.expires)||s.expires<=now)return null;
    return s;
  }catch{return null;}
}
async function readPart(request,length){
  const header=request.headers.get('Content-Length');
  if(header!==null&&Number(header)!==length)return null;
  const reader=request.body?.getReader();if(!reader)return null;
  const bytes=new Uint8Array(length);let offset=0;
  try{
    while(true){const {done,value}=await reader.read();if(done)break;
      if(offset+value.byteLength>length){await reader.cancel();return null;}
      bytes.set(value,offset);offset+=value.byteLength;
    }
  }finally{reader.releaseLock();}
  return offset===length?bytes:null;
}
// Caller must authorize before invoking any multipart operation.
// A signed session binds R2 uploadId to a server-generated unique audio key and exact length.
export async function multipartAudio(request,env,action,readBody){
  if(action==='start'&&request.method==='POST'){
    let data;try{data=await readBody(request);}catch{return error('invalid upload session',400);}
    if(!extensions.includes(data.extension)||!validLargeSize(data.size))return error('invalid upload session',400);
    const key='audio/'+crypto.randomUUID()+'.'+data.extension;
    const upload=await env.AUDIO.createMultipartUpload(key,{httpMetadata:{contentType:audioType(key)}});
    const session={version:1,key,uploadId:upload.uploadId,size:data.size,expires:Date.now()+24*60*60*1000};
    return json({session:await signSession(env.ADMIN_TOKEN,session),part_bytes:PART_BYTES,parts:Math.ceil(session.size/PART_BYTES)},201);
  }
  const session=await readSession(env.ADMIN_TOKEN,request.headers.get('X-Ghiras-Upload-Session'));
  if(!session)return error('invalid or expired upload session',400);
  const upload=env.AUDIO.resumeMultipartUpload(session.key,session.uploadId);
  if(action==='part'&&request.method==='PUT'){
    const number=Number(new URL(request.url).searchParams.get('number'));
    const length=partLength(session.size,number);
    if(!length||request.headers.get('Content-Type')!=='application/octet-stream')return error('invalid upload part',400);
    const bytes=await readPart(request,length);if(!bytes)return error('invalid upload length',400);
    const result=await upload.uploadPart(number,bytes);
    return json({partNumber:result.partNumber,etag:result.etag});
  }
  if(action==='complete'&&request.method==='POST'){
    let data;try{data=await readBody(request);}catch{return error('invalid upload parts',400);}
    if(!validateParts(session.size,data.parts))return error('invalid upload parts',400);
    const existing=await env.AUDIO.head(session.key);
    if(existing)return existing.size===session.size?json({audio_key:session.key,size:existing.size},201):error('upload size mismatch',409);
    // Recovery after a lost completion response: check the immutable key again.
    try{await upload.complete(data.parts.map(p=>({partNumber:p.partNumber,etag:p.etag})));}catch(e){
      const recovered=await env.AUDIO.head(session.key);
      if(!recovered||recovered.size!==session.size)throw e;
    }
    const object=await env.AUDIO.head(session.key);
    if(!object||object.size!==session.size)return error('upload size mismatch',409);
    return json({audio_key:session.key,size:object.size},201);
  }
  if(action==='abort'&&request.method==='POST'){
    // Do not delete an already completed object; it could be referenced by a draft.
    if(await env.AUDIO.head(session.key))return error('upload already completed',409);
    await upload.abort();
    return json({ok:true});
  }
  return error('not found',404);
}
