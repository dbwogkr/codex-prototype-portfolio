import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync,readdirSync} from 'node:fs';
import {DatabaseSync} from 'node:sqlite';
import {analyze,validateInput,InputError} from '../lib/model.mjs';
import {DEFAULT_SETTINGS,DEFAULT_SCENARIOS,exampleMarket} from '../lib/defaults.mjs';
import {handleApi} from '../lib/api-service.mjs';
import {securityHeaders} from '../lib/security.mjs';

const input=()=>({...DEFAULT_SETTINGS,mode:'demo',scenarios:structuredClone(DEFAULT_SCENARIOS)});
const fixtures=JSON.parse(readFileSync(new URL('./model-fixtures.json',import.meta.url),'utf8'));
function near(actual,expected,path='result') {
  if(typeof expected==='number')assert.ok(Math.abs(actual-expected)<1e-7,`${path}: ${actual} != ${expected}`);
  else if(expected&&typeof expected==='object')for(const key of Object.keys(expected))near(actual[key],expected[key],`${path}.${key}`);
  else assert.equal(actual,expected,path);
}
for(const fixture of fixtures)test(`Python parity: ${fixture.input.profile}/${fixture.input.horizon}/${fixture.input.analysisMode}`,()=>{
  near(analyze(fixture.input,exampleMarket()),fixture.expected);
});
test('adverse assumptions produce cash; budget conserved and crypto FX not duplicated',()=>{
  const data=input();data.budget=10000001;
  data.scenarios.forEach(s=>{s.fx=-20;s.returns={bonds:-50,gold:-50,crypto:-50,stocks:-50};});
  const result=analyze(data,exampleMarket());assert.equal(result.decision,'wait');assert.equal(result.allocation.at(-1).amount,data.budget);
  assert.equal(result.scenarios[0].krwReturns.crypto,-50);assert.equal(result.marketReady,false);
});
test('strict validation strips unknown fields and rejects malformed inputs',()=>{
  assert.equal(validateInput({...input(),client_secret:'discard',userId:'forged'}).client_secret,undefined);
  for(const change of [{budget:NaN},{profile:{toString:null}},{profile:'__proto__'},{mode:'live'},{scenarios:[]},{budget:1.2},{horizon:'bad'},{lossTolerance:0}])assert.throws(()=>validateInput({...input(),...change}),InputError);
  const data=input();data.scenarios[1].id=data.scenarios[0].id;assert.throws(()=>validateInput(data),InputError);
});

function database() {
  const sql=new DatabaseSync(':memory:');
  const folder=new URL('../drizzle/',import.meta.url);
  const migrations=readdirSync(folder).filter(name=>name.endsWith('.sql')).sort();
  assert.ok(migrations.length,'generated migrations exist');
  for(const name of migrations)sql.exec(readFileSync(new URL(name,folder),'utf8'));
  function statement(query,values=[]) {
    const execute=()=>sql.prepare(query);
    return {bind(...args){return statement(query,args);},async first(){return execute().get(...values)??null;},async all(){return {results:execute().all(...values)};},async run(){return execute().run(...values);}};
  }
  return {sql,prepare:statement,async batch(items){sql.exec('BEGIN');try{const out=[];for(const item of items)out.push(await item.run());sql.exec('COMMIT');return out;}catch(error){sql.exec('ROLLBACK');throw error;}}};
}
async function call(db,userId,path,method='GET',data,options={}) {
  const request=new Request(`https://example.test${path}`,{method,headers:{Origin:'https://example.test','Content-Type':'application/json',...options.headers},...(method==='GET'?{}:{body:typeof data==='string'?data:JSON.stringify(data??{})})});
  const response=await handleApi(request,{db,userId,now:options.now??Date.UTC(2026,9,12)});
  return {status:response.status,headers:response.headers,data:await response.json()};
}
test('anonymous access is limited to public data; key collection endpoint absent',async()=>{
  const db=database();assert.equal((await call(db,null,'/api/bootstrap')).data.authenticated,false);
  for(const path of ['/api/history','/api/export','/api/analysis','/api/settings','/api/me/delete'])assert.equal((await call(db,null,path)).status,401);
  assert.equal((await call(db,'a','/api/credentials','POST',{})).status,404);
  db.sql.close();
});
test('ownership, consent, safe export, IDOR and deletion isolation',async()=>{
  const db=database();
  assert.equal((await call(db,'a','/api/settings','POST',{settings:input()})).status,400);
  const save=await call(db,'a','/api/settings','POST',{consent:true,settings:{...input(),userId:'b',client_secret:'must-not-store'}});
  assert.equal(save.status,200);assert.equal((await call(db,'b','/api/bootstrap')).data.settings,null);
  const record=await call(db,'a','/api/history','POST',{consent:true,title:'<img src=x onerror=alert(1)>',input:input(),userId:'b',result:{malicious:true}});
  assert.equal(record.status,201);const id=record.data.item.id;
  for(const method of ['GET','DELETE'])assert.equal((await call(db,'b',`/api/history/${id}`,method)).status,404);
  assert.equal((await call(db,'b','/api/history')).data.items.length,0);
  const own=await call(db,'a',`/api/history/${id}`);assert.equal(own.status,200);assert.equal(own.data.result.malicious,undefined);
  const exported=await call(db,'a','/api/export');assert.equal(exported.data.reports.length,1);assert.ok(!JSON.stringify(exported.data).includes('must-not-store'));assert.ok(!JSON.stringify(exported.data).includes('userId'));
  assert.equal(own.headers.get('cache-control'),'private, no-store');
  await call(db,'b','/api/settings','POST',{consent:true,settings:input()});
  assert.equal((await call(db,'a','/api/me/delete','POST',{confirm:'no'})).status,400);
  assert.equal((await call(db,'a','/api/me/delete','POST',{confirm:'DELETE_MY_SITE_DATA'})).status,200);
  assert.equal((await call(db,'a','/api/history')).data.items.length,0);assert.equal((await call(db,'a','/api/bootstrap')).data.settings,null);
  assert.ok((await call(db,'b','/api/bootstrap')).data.settings);
  db.sql.close();
});
test('CSRF, content type, invalid JSON and body size are enforced',async()=>{
  const db=database();
  for(const headers of [{Origin:'https://evil.test'},{Origin:''},{'Sec-Fetch-Site':'cross-site'}])assert.equal((await call(db,'a','/api/analysis','POST',input(),{headers})).status,403);
  assert.equal((await call(db,'a','/api/analysis','POST',input(),{headers:{'Content-Type':'text/plain'}})).status,415);
  assert.equal((await call(db,'a','/api/analysis','POST','{broken')).status,400);
  assert.equal((await call(db,'a','/api/analysis','POST','x'.repeat(65537))).status,413);
  assert.equal((await call(db,'a','/api/analysis','POST',{...input(),profile:{}})).status,400);
  assert.equal((await call(db,'a','/api/analysis','POST',input())).status,200);
  db.sql.close();
});
test('rate limit persists in shared SQL and resets after its window',async()=>{
  const db=database();for(let i=0;i<20;i++)assert.equal((await call(db,'a','/api/settings','POST',{})).status,400);
  assert.equal((await call(db,'a','/api/settings','POST',{})).status,429);
  assert.equal((await call(db,'b','/api/settings','POST',{})).status,400);
  assert.equal((await call(db,'a','/api/settings','POST',{}, {now:Date.UTC(2026,9,12)+60001})).status,400);
  db.sql.close();
});
test('record cap removes only oldest records of that owner',async()=>{
  const db=database();const epoch=Date.UTC(2026,9,12);
  for(let i=0;i<101;i++) {
    const result=await call(db,'a','/api/history','POST',{consent:true,title:`record ${i}`,input:input()},{now:epoch+i*61000});
    assert.equal(result.status,201);
  }
  assert.equal(db.sql.prepare('SELECT count(*) AS n FROM reports WHERE user_id=?').get('a').n,100);
  assert.equal(db.sql.prepare('SELECT count(*) AS n FROM reports WHERE title=?').get('record 0').n,0);
  db.sql.close();
});
test('security headers and offline cache boundaries',()=>{
  const response=securityHeaders(new Response('{}'),'https://example.test/api/history');
  assert.equal(response.headers.get('x-frame-options'),'DENY');assert.match(response.headers.get('content-security-policy'),/object-src 'none'/);assert.match(response.headers.get('strict-transport-security'),/31536000/);
  assert.equal(response.headers.get('cache-control'),'private, no-store');
  const sw=readFileSync(new URL('../public/sw.js',import.meta.url),'utf8');assert.match(sw,/Never intercept identity/);assert.ok(!sw.includes('cache.put'));
  const html=readFileSync(new URL('../lib/board-html.ts',import.meta.url),'utf8');assert.ok(!html.includes('client_secret'));assert.ok(!html.includes('setupClient'));assert.ok(!html.includes('/api/credentials'));
});
