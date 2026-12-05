import worker from './worker.mjs';
import {verifyAccess,validAccessConfig} from './access_gate.mjs';
import {accessAdminHtml} from './admin.mjs';

const deny=status=>new Response(null,{status,headers:{'Cache-Control':'no-store','X-Content-Type-Options':'nosniff'}});

// Only a verified Access request can acquire the internal bearer credential.
// The browser never receives ADMIN_TOKEN. Writes require the exact same Origin.
export function createCloudAdmin({verify=verifyAccess,core=worker}={}){
  return {async fetch(request,env,ctx){
    const url=new URL(request.url),path=url.pathname;
    if(url.protocol!=='https:'||typeof env.ADMIN_HOST!=='string'||url.hostname!==env.ADMIN_HOST||
      !(path==='/'||path==='/admin'||path.startsWith('/admin/api/')))return deny(404);
    // Access context is supplied by the Cloudflare runtime, never by request headers.
    // Match the configured application so another Access policy cannot authorize this Worker.
    if(ctx?.access){
      if(!validAccessConfig(env)||ctx.access.aud!==env.ACCESS_AUD){
        console.warn('[Ghiras/access] native context configuration or audience mismatch');
        return deny(403);
      }
    }else if(!await verify(request,env)){
      console.warn('[Ghiras/access] '+(!validAccessConfig(env)?'missing or invalid Access configuration':request.headers.has('Cf-Access-Jwt-Assertion')?'JWT validation failed':'no native context or assertion'));
      return deny(403);
    }
    if(path==='/'&&request.method==='GET')return new Response(null,{status:302,headers:{Location:'/admin','Cache-Control':'no-store'}});
    if(typeof env.ADMIN_TOKEN!=='string'||env.ADMIN_TOKEN.length<32||env.ADMIN_TOKEN.length>1000||env.ADMIN_TOKEN.startsWith('replace-with-'))return deny(503);
    if(path==='/admin'&&request.method==='GET'){
      const response=await core.fetch(request,env);
      if(response.status!==200)return response;
      // Preserve the existing admin CSP and other security headers.
      return new Response(accessAdminHtml,{status:200,headers:response.headers});
    }
    if(!path.startsWith('/admin/api/')||!['GET','POST','PUT'].includes(request.method))return deny(404);
    if(request.method!=='GET'&&request.headers.get('Origin')!==url.origin)return deny(403);
    const headers=new Headers(request.headers);
    headers.set('Authorization','Bearer '+env.ADMIN_TOKEN);
    return core.fetch(new Request(request,{headers}),env);
  }};
}
export default createCloudAdmin();
