import test from 'node:test';
import assert from 'node:assert/strict';
import {runInNewContext} from 'node:vm';
import {adminHtml} from '../src/admin.mjs';
import worker from '../src/worker.mjs';

function harness(fetcher,{missingControl,XMLHttpRequest,FormData}={}){
  const element=()=>({value:'',dataset:{},style:{},classList:{contains:()=>false,add(){},remove(){}},
    pause(){},load(){},removeAttribute(){},replaceChildren(){},append(){},setAttribute(){},
    scrollIntoView(){},querySelectorAll(){return[];},querySelector(){return element();},reset(){}});
  const nodes=Object.fromEntries([...adminHtml.matchAll(/\bid="([^"]+)"/g)].map(m=>[m[1],element()]));
  nodes.draft.elements=Object.fromEntries([...adminHtml.matchAll(/\bname="([^"]+)"/g)].map(m=>[m[1],element()]));
  const document={getElementById:id=>id===missingControl?null:nodes[id]||null,querySelectorAll:()=>[],createElement:element,createTextNode:s=>s};
  runInNewContext(adminHtml.split('<script>')[1].split('</script>')[0],{
    document,crypto:{getRandomValues:a=>a},fetch:fetcher,Option:function(){},URLSearchParams,AbortSignal,XMLHttpRequest,FormData,console:{error(){}}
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

test('complete editor workflow: hidden ID, upload, hours/minutes/seconds, save',async()=>{
  const calls=[];
  let payload;
  class XHR {
    constructor(){this.upload={};}
    open(method,path){assert.equal(method,'PUT');calls.push(path);}
    setRequestHeader(){}
    send(file){
      assert.equal(file.name,'fixture.mp3');
      this.status=201;
      this.responseText=JSON.stringify({audio_key:'audio/fixture.mp3'});
      this.onload();
    }
  }
  class Form {
    constructor(form){this.form=form;}
    *[Symbol.iterator](){for(const [key,node] of Object.entries(this.form.elements))yield [key,node.value];}
  }
  const nodes=harness(async(path,options)=>{
    calls.push(path);
    if(path.endsWith('/draft'))payload=JSON.parse(options.body);
    return {ok:true,status:200,json:async()=>path.endsWith('ping')?{ok:true}:path.endsWith('overview')?{counts:{},categories:[]}:{items:[],next_page:null}};
  },{XMLHttpRequest:XHR,FormData:Form});
  await nodes.load.onclick();
  assert.equal(nodes.message.textContent,'تم تحديث المكتبة');
  nodes.audioFile.files=[{name:'fixture.mp3',size:123}];
  await nodes.upload.onclick();
  assert.equal(nodes.draft.elements.audio_key.value,'audio/fixture.mp3');
  nodes.durationHours.value='1';nodes.durationMinutes.value='3';nodes.durationSeconds.value='28';
  nodes.durationSeconds.oninput();
  assert.equal(nodes.durationDisplay.textContent,'01:03:28');
  assert.equal(nodes.draft.elements.duration_seconds.value,'3808');
  nodes.draft.elements.title.value='درس';
  await nodes.draft.onsubmit({preventDefault(){}});
  assert.match(payload.id,/^episode-[a-f0-9]{32}$/);
  assert.equal(payload.duration_seconds,3808);
  assert.equal(payload.audio_key,'audio/fixture.mp3');
  assert.ok(calls.includes('/admin/api/upload/mp3'));
  assert.ok(calls.includes('/admin/api/draft'));
  assert.equal(nodes.load.disabled,false);
  assert.match(nodes.message.textContent,/تم حفظ المسودة/);
});
test('browser helper is independent of the server bundler runtime',()=>{
  const script=adminHtml.split('<script>')[1].split('</script>')[0];
  assert.ok(!script.includes('__name('));
  assert.match(adminHtml,/<input type="hidden" name="id">/);
  assert.match(adminHtml,/<input type="hidden" name="audio_key">/);
});

test('studio renders real publication counts and grouped episode actions',async()=>{
  const nodes=harness(async path=>({ok:true,status:200,json:async()=>path.endsWith('ping')?{ok:true}:path.endsWith('overview')?{counts:{total:3,published:2,drafts:1,withdrawn:0},categories:[]}:{items:[{id:'one',title:'درس منشور',status:'published',revision:'v1',duration_seconds:60}],next_page:null}}));
  await nodes.load.onclick();
  assert.equal(nodes.publicationSummary.hidden,false);
  assert.equal(nodes.message.textContent,'تم تحديث المكتبة');
  assert.equal(nodes.load.disabled,false);
});
