import worker from './worker.mjs';

// Independent entrypoint: never dispatch administrative or unknown routes.
export default {async fetch(request,env){
  const path=new URL(request.url).pathname;
  if((request.method==='GET'||request.method==='HEAD')&&
      (/^\/v1\/(health|ready|episodes|episode|featured|directory|facets)$/.test(path)||
       /^\/v1\/(audio|download|cover)\/[a-zA-Z0-9_-]{1,80}$/.test(path))){
    return worker.fetch(request,env);
  }
  return new Response(null,{status:404,headers:{'Cache-Control':'no-store','X-Content-Type-Options':'nosniff'}});
}};
