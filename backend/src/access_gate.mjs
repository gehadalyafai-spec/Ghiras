// Validate the actual signed Access assertion, not the presence of a header.
// No untrusted issuer or certificate URL is used.
const decode=part=>Uint8Array.from(atob(part.replaceAll('-','+').replaceAll('_','/')),c=>c.charCodeAt(0));
const parse=part=>JSON.parse(new TextDecoder('utf-8',{fatal:true}).decode(decode(part)));
const validTeam=team=>typeof team==='string'&&/^[a-z0-9][a-z0-9-]{0,62}$/.test(team);
export function validAccessConfig(env){
  return validTeam(env.ACCESS_TEAM)&&typeof env.ACCESS_AUD==='string'&&/^[a-f0-9]{64}$/i.test(env.ACCESS_AUD);
}
let cached=null;
async function keysFor(team,fetcher,now){
  if(cached&&cached.team===team&&cached.until>now&&fetcher===fetch)return cached.keys;
  const response=await fetcher('https://'+team+'.cloudflareaccess.com/cdn-cgi/access/certs',
    {redirect:'error',signal:AbortSignal.timeout(5000)});
  if(!response.ok)throw Error('access keys unavailable');
  const data=await response.json();
  if(!Array.isArray(data.keys)||data.keys.length>20)throw Error('invalid keys');
  if(fetcher===fetch)cached={team,keys:data.keys,until:now+300000};
  return data.keys;
}
export async function verifyAccess(request,env,{fetcher=fetch,now=Date.now()}={}){
  try{
    if(!validAccessConfig(env))return false;
    const assertion=request.headers.get('Cf-Access-Jwt-Assertion')||'';
    if(assertion.length>16384||!/^[-_A-Za-z0-9]+\.[-_A-Za-z0-9]+\.[-_A-Za-z0-9]+$/.test(assertion))return false;
    const [h,p,s]=assertion.split('.'),header=parse(h),claims=parse(p);
    const seconds=Math.floor(now/1000);
    if(header.alg!=='RS256'||typeof header.kid!=='string'||header.kid.length>256||
      claims.iss!=='https://'+env.ACCESS_TEAM+'.cloudflareaccess.com'||
      !Array.isArray(claims.aud)||!claims.aud.includes(env.ACCESS_AUD)||
      !Number.isSafeInteger(claims.exp)||claims.exp<=seconds||
      !Number.isSafeInteger(claims.iat)||claims.iat>seconds+60||
      (claims.nbf!==undefined&&(!Number.isSafeInteger(claims.nbf)||claims.nbf>seconds+60)))return false;
    const keys=await keysFor(env.ACCESS_TEAM,fetcher,now);
    const jwk=keys.find(key=>key.kid===header.kid&&key.kty==='RSA'&&(!key.alg||key.alg==='RS256')&&(!key.use||key.use==='sig'));
    // Unknown key fails closed; on rotation the cached keys expire within five minutes.
    if(!jwk)return false;
    const key=await crypto.subtle.importKey('jwk',jwk,{name:'RSASSA-PKCS1-v1_5',hash:'SHA-256'},false,['verify']);
    return await crypto.subtle.verify('RSASSA-PKCS1-v1_5',key,decode(s),new TextEncoder().encode(h+'.'+p));
  }catch{return false;}
}
