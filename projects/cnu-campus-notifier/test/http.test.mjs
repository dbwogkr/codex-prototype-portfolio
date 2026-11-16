import test from 'node:test';
import assert from 'node:assert/strict';
import {spawn} from 'node:child_process';
import {once} from 'node:events';

test('HTTP sessions enforce CSRF and ownership; demo never sends to Kakao',async()=>{
  const port=54317,origin=`http://127.0.0.1:${port}`;
  const child=spawn(process.execPath,['src/server.mjs'],{cwd:new URL('..',import.meta.url),env:{...process.env,HOST:'127.0.0.1',PORT:String(port),APP_ORIGIN:origin,DB_PATH:':memory:',TOKEN_ENCRYPTION_KEY:'',DEMO_ENABLED:'true'},stdio:['ignore','pipe','pipe']});
  const logs=[];child.stderr.on('data',data=>logs.push(data.toString()));
  try{
    await new Promise((resolve,reject)=>{const timer=setTimeout(()=>reject(new Error('server timeout: '+logs.join(''))),10000);child.stdout.once('data',()=>{clearTimeout(timer);resolve();});child.once('exit',()=>{clearTimeout(timer);reject(new Error('server exited: '+logs.join('')));});});
    const request=(path,method='GET',data,headers={})=>fetch(origin+path,{method,headers:{'Content-Type':'application/json',...headers},body:data===undefined?undefined:JSON.stringify(data),redirect:'manual'});
    assert.equal((await request('/api/me')).status,401);
    assert.equal((await request('/api/demo','POST',{})).status,403);
    const demo=await request('/api/demo','POST',{}, {Origin:origin});assert.equal(demo.status,200);const cookie=demo.headers.get('set-cookie').split(';')[0],user=await demo.json();const headers={Origin:origin,Cookie:cookie,'X-CSRF-Token':user.csrf};
    const second=await request('/api/demo','POST',{}, {Origin:origin}),secondCookie=second.headers.get('set-cookie').split(';')[0],secondUser=await second.json();
    assert.equal((await request('/api/settings','POST',user.settings,{Origin:origin,Cookie:cookie})).status,403);
    assert.equal((await request('/api/settings','POST',user.settings,{...headers,Origin:'https://evil.example'})).status,403);
    assert.equal((await request('/api/settings','POST',{...user.settings,quietStart:'30:00'},headers)).status,422);
    assert.equal((await request('/api/events/done','POST',{id:'d1',done:true},headers)).status,200);
    assert.equal((await(await request('/api/me','GET',undefined,{Cookie:secondCookie})).json()).events.find(e=>e.id==='d1').done,false);
    const ics='BEGIN:VCALENDAR\r\nVERSION:2.0\r\nBEGIN:VEVENT\r\nUID:other-private\r\nDTSTART:20261010T080000Z\r\nSUMMARY:Only first user\r\nEND:VEVENT\r\nEND:VCALENDAR';
    assert.equal((await request('/api/import','POST',{ics},headers)).status,200);
    const privateId=(await(await request('/api/me','GET',undefined,{Cookie:cookie})).json()).events[0].id;
    assert.equal((await request('/api/events/done','POST',{id:privateId,done:true},{Origin:origin,Cookie:secondCookie,'X-CSRF-Token':secondUser.csrf})).status,404);
    assert.equal((await request('/api/source','POST',{url:'https://portal.cnu.ac.kr/calendar'},headers)).status,503);
    const preview=await request('/api/test-message','POST',{},headers);assert.equal(preview.status,200);assert.equal((await preview.json()).preview,true);
    const me=await request('/api/me','GET',undefined,{Cookie:cookie});assert(me.headers.get('content-security-policy').includes("script-src 'self'"));const data=await me.json();assert.equal(data.notifications[0].status,'preview');assert.equal(JSON.stringify(data).includes('kakao_tokens'),false);
    assert.equal((await request('/auth/portal')).status,503);
    assert.equal((await request('/api/account','DELETE',undefined,headers)).status,200);
    assert.equal((await request('/api/me','GET',undefined,{Cookie:cookie})).status,401);
    assert.equal((await request('/api/me','GET',undefined,{Cookie:secondCookie})).status,200);
  }finally{child.kill();await once(child,'exit');}
});
