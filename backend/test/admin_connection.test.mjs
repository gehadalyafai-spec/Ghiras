import test from 'node:test';
import assert from 'node:assert/strict';
import {runInNewContext} from 'node:vm';
import {adminHtml} from '../src/admin.mjs';
import worker from '../src/worker.mjs';

function harness(fetcher,{missingControl}={}){
  const element=()=>({value:'',dataset:{},classList:{contains:()=>false,add(){},remove(){}},
    pause(){},load(){},removeAttribute(){},replaceChildren(){},append(){},setAttribute(){},
    scrollIntoView(){},querySelectorAll(){return[];},querySelector(){return element();},reset(){}});
  const nodes=Object.fromEntries([...adminHtml.matchAll(/\bid="([^"]+)"/g)].map(m=>[m[1],element()]));
  nodes.draft.elements=Object.fromEntries([...adminHtml.matchAll(/\bname="([^"]+)"/g)].map(m=>[m[1],element()]));
  const document={getElementById:id=>id===missingControl?null:nodes[id]||null,querySelectorAll:()=>[],createElement:element,createTextNode:s=>s};
  runInNewContext(adminHtml.split('<script>')[1].split('</script>')[0],{
    document,crypto:{getRandomValues:a=>a},fetch:fetcher,Option:function(){},URLSearchParams,AbortSignal,console:{error(){}}
  });
  nodes.token.value='a'.repeat(64);
  return nodes;
}
test('connection checks authentication, then loads overview and episodes',async()=>{
  const calls=[];
  const nodes=harness(async(path,options)=>{
    calls.push(path);assert.ok(options.signal);
    return {ok:true,status:200,json:async()=>path.endsWith('ping')?{ok:true}:path.endsWith('overview')?{counts:{},categories:[]}:{items:[],next_page:null}};
  });
  await nodes.load.onclick();
  assert.deepEqual(calls.map(p=>p.split('?')[0]),['/admin/api/ping','/admin/api/overview','/admin/api/episodes']);
  assert.equal(nodes.load.disabled,false);
  assert.equal(nodes.message.textContent,'تم تحديث المكتبة');
});
test('failed connection shows failing stage and unlocks controls',async()=>{
  const nodes=harness(async path=>{
    if(path.endsWith('ping'))return {ok:true,status:200,json:async()=>({ok:true})};
    const e=new Error('fixture');e.name='TimeoutError';throw e;
  });
  await nodes.load.onclick();
  assert.match(nodes.message.textContent,/overview/);
  assert.equal(nodes.load.disabled,false);
});
test('authentication probe cannot be used anonymously or require database access',async()=>{
  const url='https://example.test/admin/api/ping',secret='a'.repeat(64);
  assert.equal((await worker.fetch(new Request(url),{})).status,401);
  const r=await worker.fetch(new Request(url,{headers:{Authorization:'Bearer '+secret}}),{ADMIN_TOKEN:secret});
  assert.equal(r.status,200);
  assert.deepEqual(await r.json(),{ok:true});
});

test('connection still runs if an unrelated save button is missing, while reporting the actual control',async()=>{
  const calls=[];
  const nodes=harness(async path=>{
    calls.push(path);
    return {ok:true,status:200,json:async()=>path.endsWith('ping')?{ok:true}:path.endsWith('overview')?{counts:{},categories:[]}:{items:[],next_page:null}};
  },{missingControl:'saveDraft'});
  await nodes.load.onclick();
  assert.equal(calls.length,3);
  assert.equal(nodes.load.disabled,false);
  assert.equal(nodes.logout.disabled,false);
  assert.match(nodes.message.textContent,/تم تحديث المكتبة/);
  assert.match(nodes.message.textContent,/saveDraft/);
});
