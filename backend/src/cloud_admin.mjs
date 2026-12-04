import worker from './worker.mjs';
import {verifyAccess} from './access_gate.mjs';

// Access authentication is in addition to the existing API bearer token.
// Local development continues to use worker.mjs directly.
export default {async fetch(request,env){
  const url=new URL(request.url),path=url.pathname;
  const deny=status=>new Response(null,{status,headers:{'Cache-Control':'no-store','X-Content-Type-Options':'nosniff'}});
  if(url.protocol!=='https:'||typeof env.ADMIN_HOST!=='string'||url.hostname!==env.ADMIN_HOST||
    !(path==='/admin'||path.startsWith('/admin/api/')))return deny(404);
  if(!await verifyAccess(request,env))return deny(403);
  return worker.fetch(request,env);
}};
