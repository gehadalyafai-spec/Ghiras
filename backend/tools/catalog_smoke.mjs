// Read-only endpoint checks. Never sends credentials or deploys anything.
export function trustedOrigin(value){
  const url=new URL(value);
  if(url.username||url.password||url.search||url.hash||url.pathname!=='/'||
    !(url.protocol==='https:'||(url.protocol==='http:'&&url.hostname==='127.0.0.1'&&url.port==='8787')))throw Error('Use a HTTPS origin or http://127.0.0.1:8787');
  return url;
}
export async function smoke(origin,request=fetch){
  const results=[];
  async function get(path,method='GET',headers={}){
    const r=await request(new URL(path,origin),{method,headers,redirect:'manual',signal:AbortSignal.timeout(15000)});
    return r;
  }
  for(const [path,validate] of [
    ['/v1/health',data=>data.ok===true],
    ['/v1/ready',data=>data.ok===true&&data.schema===5],
    ['/v1/episodes',data=>Array.isArray(data.items)&&data.items.every(row=>!('rights_reference' in row)&&!('audio_key' in row)&&!('cover_key' in row))],
    ['/v1/featured',data=>Array.isArray(data.items)&&data.items.length<=12],
    ['/v1/directory?kind=series',data=>Array.isArray(data.items)],
    ['/v1/facets',data=>Array.isArray(data.categories)]
  ]){
    const r=await get(path);
    if(r.status!==200||!validate(await r.json()))throw Error('Failed: '+path+' HTTP '+r.status);
    results.push(path+' OK');
  }
  const unauthorized=await get('/admin/api/overview');
  if(![401,403,404].includes(unauthorized.status))throw Error('Admin endpoint must reject anonymous requests (401/403/404); observed '+unauthorized.status);
  results.push('Anonymous admin access rejected');
  const list=await (await get('/v1/episodes')).json();
  const item=list.items[0];
  if(item&&/^[a-zA-Z0-9_-]{1,80}$/.test(item.id)){
    const id=encodeURIComponent(item.id);
    const head=await get('/v1/audio/'+id,'HEAD');
    if(head.status!==200||Number(head.headers.get('Content-Length'))<1||head.headers.get('Accept-Ranges')!=='bytes')throw Error('Audio HEAD failed');
    const range=await get('/v1/audio/'+id,'GET',{Range:'bytes=0-0'});
    if(range.status!==206||!/^bytes 0-0\/[1-9]\d*$/.test(range.headers.get('Content-Range')||'')){await range.body?.cancel();throw Error('Audio range failed');}
    await range.body?.cancel();
    results.push('Audio HEAD and one-byte range OK');
    const dl=await get('/v1/download/'+id,'HEAD');
    if(dl.status!==(item.download_allowed===true?200:404))throw Error('Download permission mismatch');
    results.push('Download policy OK');
    if(item.has_cover===true){
      const cover=await get('/v1/cover/'+id,'HEAD');
      const size=Number(cover.headers.get('Content-Length'));
      if(cover.status!==200||cover.headers.get('Content-Type')!=='image/jpeg'||!Number.isFinite(size)||size<1||size>524288)throw Error('Cover HEAD failed');
      results.push('Cover HEAD OK');
    }
  }else results.push('Audio checks skipped: no published episode');
  return results;
}
async function main(){
  const origin=trustedOrigin(process.argv[2]||'http://127.0.0.1:8787');
  for(const line of await smoke(origin))console.log(line);
}
if(process.argv[1]&&import.meta.url.endsWith('/catalog_smoke.mjs')&&process.argv[1].endsWith('catalog_smoke.mjs')){
  main().catch(e=>{console.error(e.message);process.exitCode=1;});
}
