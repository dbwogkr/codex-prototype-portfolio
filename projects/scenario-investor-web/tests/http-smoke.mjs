import assert from 'node:assert/strict';
import {DEFAULT_SETTINGS,DEFAULT_SCENARIOS} from '../lib/defaults.mjs';
const origin='http://127.0.0.1:5173';
async function request(path,method='GET',data,headers={}) {
  const response=await fetch(origin+path,{method,redirect:'manual',headers:{Origin:origin,...(method==='GET'?{}:{'Content-Type':'application/json'}),...headers},...(method==='GET'?{}:{body:JSON.stringify(data??{})})});
  const text=await response.text();let value;try{value=JSON.parse(text)}catch{value=text}
  return {status:response.status,headers:response.headers,data:value};
}
const anon=await request('/api/bootstrap');assert.equal(anon.status,200);assert.equal(anon.data.authenticated,false);
assert.equal((await request('/api/history')).status,401);
assert.equal((await request('/api/bootstrap','GET',null,{'oai-authenticated-user-id':'forged','oai-authenticated-user-email':'fake@example.test'})).data.authenticated,false);
const signin=await request('/signin-with-chatgpt?return_to=%2F');assert.ok([302,303,307].includes(signin.status));
const cookie=signin.headers.get('set-cookie')?.split(';')[0];assert.ok(cookie?.startsWith('__sites_local_auth='));
const auth={Cookie:cookie};
assert.equal((await request('/api/bootstrap','GET',null,auth)).data.authenticated,true);
const input={...DEFAULT_SETTINGS,mode:'demo',scenarios:DEFAULT_SCENARIOS};
assert.equal((await request('/api/analysis','POST',input,auth)).status,200);
assert.equal((await request('/api/settings','POST',{consent:true,settings:input},auth)).status,200);
const record=await request('/api/history','POST',{consent:true,title:'LOCAL QA ONLY',input},auth);assert.equal(record.status,201);
assert.equal((await request('/api/history/'+record.data.item.id,'GET',null,auth)).data.title,'LOCAL QA ONLY');
assert.equal((await request('/api/history/'+record.data.item.id,'GET')).status,401);
assert.ok((await request('/api/export','GET',null,auth)).data.reports.some(r=>r.title==='LOCAL QA ONLY'));
assert.equal((await request('/api/settings','POST',{consent:true,settings:input},{...auth,Origin:'https://evil.test'})).status,403);
assert.equal((await request('/api/credentials','POST',{},auth)).status,404);
// Development image middleware precedes the custom Worker. Production boundaries
// are tested against the built Worker by production-smoke.mjs.
assert.equal((await request('/api/history/'+record.data.item.id,'DELETE',{},auth)).status,200);
assert.equal((await request('/api/me/delete','POST',{confirm:'DELETE_MY_SITE_DATA'},auth)).status,200);
assert.equal((await request('/api/bootstrap','GET',null,auth)).data.settings,null);
for(const path of ['/','/privacy','/app.js','/member.js','/style.css','/member.css','/sw.js','/manifest.webmanifest','/icon-192.png','/icon-512.png','/offline.html'])assert.equal((await request(path)).status,200,path);
console.log('HTTP smoke: anonymous boundary, spoofed headers, local mock login, analysis, settings, save/read/export/delete, CSRF, key endpoint absence and 11 public assets passed. Local synthetic data erased.');
