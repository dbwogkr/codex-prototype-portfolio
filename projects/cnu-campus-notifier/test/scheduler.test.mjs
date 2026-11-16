import test from 'node:test';
import assert from 'node:assert/strict';
import {randomBytes} from 'node:crypto';
import {openStore} from '../src/store.mjs';
import {defaults,seal,normalizeEvents} from '../src/core.mjs';
import {makeIntegrations} from '../src/integrations.mjs';

test('scheduler deduplicates delivery, sends imported schedules, stops stale API and excludes demo',async()=>{
  const store=openStore(':memory:'),key=randomBytes(32),config={key,persistentKey:true,syncMinutes:15};
  try{
    const integration=makeIntegrations(store,config),sent=[];
    integration.send=async(userId,id,text)=>{sent.push({userId,id,text});store.db.prepare("UPDATE notifications SET status='sent' WHERE id=?").run(id);};
    const imported=store.createUser('imported','I','portal'),stale=store.createUser('stale','S','portal'),demo=store.createUser('demo','D','demo');
    const dueAt=new Date(Date.now()+2*3600000).toISOString(),event=normalizeEvents([{id:'task',kind:'assignment',title:'Task',course:'C',dueAt,sourceStatus:'pending'}]);
    for(const user of [imported,stale,demo]){
      store.replaceEvents(user.id,event);
      store.db.prepare('UPDATE users SET prefs=?,kakao_tokens=?,source_kind=?,last_sync=? WHERE id=?').run(JSON.stringify({...defaults,quietEnabled:false,digestEnabled:false}),seal({access_token:'fake'},key),user.id===stale.id?'api':'import',new Date(Date.now()-86400000).toISOString(),user.id);
    }
    await integration.tick();await integration.tick();
    assert.equal(sent.length,1);assert.equal(sent[0].userId,imported.id);assert.equal(store.db.prepare('SELECT COUNT(*) AS n FROM notifications WHERE user_id=?').get(stale.id).n,0);assert.equal(store.db.prepare('SELECT COUNT(*) AS n FROM notifications WHERE user_id=?').get(demo.id).n,0);
    store.db.prepare('UPDATE events SET source_status=? WHERE user_id=?').run('submitted',imported.id);
    store.db.prepare('DELETE FROM notifications WHERE user_id=?').run(imported.id);
    await integration.tick();assert.equal(sent.length,1);
  }finally{store.db.close();}
});
