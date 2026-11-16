import { DatabaseSync } from 'node:sqlite';
import { mkdirSync } from 'node:fs';
import { dirname } from 'node:path';
import { defaults,hash,randomToken } from './core.mjs';

export function openStore(path) {
  if(path!==':memory:')mkdirSync(dirname(path),{recursive:true});
  const db=new DatabaseSync(path);
  db.exec(`PRAGMA foreign_keys=ON; PRAGMA journal_mode=WAL; PRAGMA busy_timeout=5000;
    CREATE TABLE IF NOT EXISTS users(id TEXT PRIMARY KEY, subject TEXT UNIQUE NOT NULL, name TEXT NOT NULL, provider TEXT NOT NULL, prefs TEXT NOT NULL, portal_tokens TEXT, kakao_tokens TEXT, source TEXT, source_kind TEXT, last_sync TEXT, sync_error TEXT, created_at INTEGER NOT NULL);
    CREATE TABLE IF NOT EXISTS sessions(id TEXT PRIMARY KEY,user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,csrf TEXT NOT NULL,expires INTEGER NOT NULL);
    CREATE TABLE IF NOT EXISTS oauth(state TEXT PRIMARY KEY,provider TEXT NOT NULL,binding TEXT NOT NULL,context TEXT NOT NULL,expires INTEGER NOT NULL);
    CREATE TABLE IF NOT EXISTS events(user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,id TEXT NOT NULL,kind TEXT NOT NULL,title TEXT NOT NULL,course TEXT NOT NULL,due_at TEXT NOT NULL,source_status TEXT NOT NULL,url TEXT,done INTEGER NOT NULL DEFAULT 0,PRIMARY KEY(user_id,id));
    CREATE TABLE IF NOT EXISTS notifications(id TEXT PRIMARY KEY,user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,event_id TEXT,dedupe TEXT NOT NULL,text TEXT NOT NULL,status TEXT NOT NULL,created_at TEXT NOT NULL,error TEXT,UNIQUE(user_id,dedupe));
    CREATE TABLE IF NOT EXISTS locks(id TEXT PRIMARY KEY,expires INTEGER NOT NULL);`);
  const store={db,
    user(id){return db.prepare('SELECT * FROM users WHERE id=?').get(id);},
    createUser(subject,name,provider){
      const previous=db.prepare('SELECT * FROM users WHERE subject=?').get(subject);
      if(previous){db.prepare('UPDATE users SET name=? WHERE id=?').run(name,previous.id);return this.user(previous.id);}
      const id=randomToken();db.prepare('INSERT INTO users(id,subject,name,provider,prefs,created_at) VALUES(?,?,?,?,?,?)').run(id,subject,name,provider,JSON.stringify(defaults),Date.now());return this.user(id);
    },
    session(userId){const raw=randomToken(),csrf=randomToken();db.prepare('INSERT INTO sessions VALUES(?,?,?,?)').run(hash(raw),userId,csrf,Date.now()+14*86400000);return {raw,csrf};},
    auth(raw){if(!raw)return null;return db.prepare('SELECT sessions.id AS session_id,sessions.csrf,users.* FROM sessions JOIN users ON users.id=sessions.user_id WHERE sessions.id=? AND sessions.expires>?').get(hash(raw),Date.now());},
    events(userId){return db.prepare('SELECT id,kind,title,course,due_at AS dueAt,source_status AS sourceStatus,url,done FROM events WHERE user_id=? ORDER BY due_at').all(userId).map(x=>({...x,done:!!x.done}));},
    replaceEvents(userId,events){
      db.exec('BEGIN IMMEDIATE');
      try{
        const old=new Map(this.events(userId).map(x=>[x.id,x]));
        db.prepare('DELETE FROM events WHERE user_id=?').run(userId);
        const insert=db.prepare('INSERT INTO events VALUES(?,?,?,?,?,?,?,?,?)');
        for(const e of events)insert.run(userId,e.id,e.kind,e.title,e.course,e.dueAt,e.sourceStatus,e.url,old.get(e.id)?.done?1:0);
        db.prepare('UPDATE users SET last_sync=?,sync_error=NULL WHERE id=?').run(new Date().toISOString(),userId);db.exec('COMMIT');
      }catch(e){db.exec('ROLLBACK');throw e;}
    },
    log(userId,eventId,dedupe,text,status='pending'){
      const id=randomToken();const result=db.prepare('INSERT OR IGNORE INTO notifications VALUES(?,?,?,?,?,?,?,?)').run(id,userId,eventId,dedupe,text,status,new Date().toISOString(),null);return result.changes?id:null;
    },
    lock(id,ttl=120000){db.exec('BEGIN IMMEDIATE');try{const row=db.prepare('SELECT * FROM locks WHERE id=?').get(id);if(row&&row.expires>Date.now()){db.exec('ROLLBACK');return false;}db.prepare('INSERT OR REPLACE INTO locks VALUES(?,?)').run(id,Date.now()+ttl);db.exec('COMMIT');return true;}catch(e){db.exec('ROLLBACK');throw e;}},
    unlock(id){db.prepare('DELETE FROM locks WHERE id=?').run(id);},
    clean(){
      db.prepare('DELETE FROM sessions WHERE expires<?').run(Date.now());db.prepare('DELETE FROM oauth WHERE expires<?').run(Date.now());
      db.prepare('DELETE FROM users WHERE provider=? AND created_at<?').run('demo',Date.now()-2*86400000);
      db.prepare('DELETE FROM notifications WHERE created_at<?').run(new Date(Date.now()-90*86400000).toISOString());
    }
  };return store;
}
