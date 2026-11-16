import assert from 'node:assert/strict';
import {DEFAULT_SETTINGS,DEFAULT_SCENARIOS} from '../lib/defaults.mjs';
// Fixed loopback endpoint only. These synthetic identity headers stand in for Sites
// dispatch. Never send caller-selected identity headers to the hosted site.
const origin='http://127.0.0.1:8770';
async function request(path,user=null,method='GET',data,extra={}) {
  const response=await fetch(origin+path,{method,headers:{Origin:origin,...(user?{'oai-authenticated-user-id':user,'oai-authenticated-user-email':`${user}@example.test`}:{}),...(method==='GET'?{}:{'Content-Type':'application/json'}),...extra},...(method==='GET'?{}:{body:JSON.stringify(data??{})})});
  const text=await response.text();let parsed;try{parsed=JSON.parse(text)}catch{parsed=text}
  return {status:response.status,headers:response.headers,data:parsed};
}
assert.equal((await request('/api/bootstrap')).data.authenticated,false);
assert.equal((await request('/api/history')).status,401);
for(const path of ['/_next/image?url=https://example.test/a.png','/internal','/api/credentials'])assert.equal((await request(path)).status,404,path);
assert.equal((await request('/',null,'POST',{})).status,405);
assert.equal((await request('/',null,'GET',null,{RSC:'1'})).status,404);
assert.equal((await request('/api/analysis',null,'POST',{}, {'Next-Action':'x'})).status,404);
const root=await request('/');assert.equal(root.status,200);assert.match(root.headers.get('content-security-policy'),/script-src 'self'/);
const a='local_prod_qa_a',b='local_prod_qa_b';
const input={...DEFAULT_SETTINGS,mode:'demo',scenarios:DEFAULT_SCENARIOS};
try {
  assert.equal((await request('/api/analysis',a,'POST',input)).status,200);
  assert.equal((await request('/api/settings',a,'POST',{consent:true,settings:input})).status,200);
  const saved=await request('/api/history',a,'POST',{consent:true,title:'LOCAL PRODUCTION BUILD QA',input});assert.equal(saved.status,201);
  const path='/api/history/'+saved.data.item.id;
  assert.equal((await request(path,b)).status,404);assert.equal((await request(path,b,'DELETE',{})).status,404);
  assert.equal((await request('/api/history',b)).data.items.length,0);
  const own=await request(path,a);assert.equal(own.status,200);assert.equal(own.headers.get('cache-control'),'private, no-store');
  assert.equal((await request('/api/settings',a,'POST',{consent:true,settings:input},{Origin:'https://evil.test'})).status,403);
  assert.ok((await request('/api/export',a)).data.reports.length);
  assert.equal((await request(path,a,'DELETE',{})).status,200);
} finally {
  for(const user of [a,b])assert.equal((await request('/api/me/delete',user,'POST',{confirm:'DELETE_MY_SITE_DATA'})).status,200);
}
for(const path of ['/privacy','/app.js','/member.js','/style.css','/member.css','/sw.js','/manifest.webmanifest','/icon-192.png','/icon-512.png','/offline.html'])assert.equal((await request(path)).status,200,path);
console.log('Production Worker HTTP checks passed: route allowlist, RSC/action rejection, CSP, anonymous boundary, two-owner IDOR read/delete, analysis, consent storage, export, erasure, CSRF, cache headers and static assets. Synthetic records erased.');
