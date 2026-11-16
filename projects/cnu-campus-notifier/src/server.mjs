import http from 'node:http';
import { readFile } from 'node:fs/promises';
import { randomBytes } from 'node:crypto';
import { fileURLToPath } from 'node:url';
import { resolve,dirname } from 'node:path';
import { openStore } from './store.mjs';
import { makeIntegrations } from './integrations.mjs';
import { AppError,defaults,demoEvents,settings,hash,randomToken,parseCalendar } from './core.mjs';

const root=resolve(dirname(fileURLToPath(import.meta.url)),'..');
const env=process.env;
const encryption=env.TOKEN_ENCRYPTION_KEY?Buffer.from(env.TOKEN_ENCRYPTION_KEY,'base64'):randomBytes(32);
if(encryption.length!==32)throw new Error('TOKEN_ENCRYPTION_KEY must be exactly 32 bytes encoded as base64');
const origin=env.APP_ORIGIN||'http://localhost:4317';
const production=env.NODE_ENV==='production';
if(production&&new URL(origin).protocol!=='https:')throw new Error('Production requires HTTPS APP_ORIGIN');
export const config={origin,production,key:encryption,persistentKey:!!env.TOKEN_ENCRYPTION_KEY,demoEnabled:env.DEMO_ENABLED!=='false',
  oidcIssuer:env.CNU_OIDC_ISSUER,oidcAuthorization:env.CNU_OIDC_AUTHORIZATION_ENDPOINT,oidcToken:env.CNU_OIDC_TOKEN_ENDPOINT,oidcJwks:env.CNU_OIDC_JWKS_URI,oidcClientId:env.CNU_OIDC_CLIENT_ID,oidcClientSecret:env.CNU_OIDC_CLIENT_SECRET,oidcAuthMethod:env.CNU_OIDC_TOKEN_AUTH_METHOD||'client_secret_basic',
  kakaoClientId:env.KAKAO_CLIENT_ID,kakaoClientSecret:env.KAKAO_CLIENT_SECRET,
  personalApi:env.CNU_PERSONAL_API_ENDPOINT,calendarHosts:(env.CNU_CALENDAR_ALLOWED_HOSTS||'').split(',').map(s=>s.trim().toLowerCase()).filter(Boolean),syncMinutes:Math.max(5,Number(env.SYNC_INTERVAL_MINUTES)||15)};
config.portalReady=!!(config.persistentKey&&config.oidcIssuer&&config.oidcAuthorization&&config.oidcToken&&config.oidcJwks&&config.oidcClientId&&config.oidcClientSecret);
config.kakaoReady=!!(config.persistentKey&&config.kakaoClientId);
const store=openStore(env.DB_PATH||resolve(root,'data/campus.db'));
const integrations=makeIntegrations(store,config);
store.db.prepare("UPDATE notifications SET status='uncertain',error='서버 중단으로 전송 결과 확인 필요 · 자동 재전송하지 않음' WHERE status='sending'").run();

function cookie(req,name){const parts=(req.headers.cookie||'').split(';').map(s=>s.trim());const found=parts.find(s=>s.startsWith(`${name}=`));return found?.slice(name.length+1);}
function setCookie(res,name,value,age=1209600){res.setHeader('Set-Cookie',`${name}=${value}; Path=/; HttpOnly; SameSite=Lax; Max-Age=${age}${production?'; Secure':''}`);}
function security(res){
  res.setHeader('Content-Security-Policy',"default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data:; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'self'");
  res.setHeader('X-Content-Type-Options','nosniff');res.setHeader('X-Frame-Options','DENY');res.setHeader('Referrer-Policy','no-referrer');res.setHeader('Permissions-Policy','camera=(), microphone=(), geolocation=()');
  res.setHeader('Cache-Control','no-store');if(production)res.setHeader('Strict-Transport-Security','max-age=31536000; includeSubDomains');
}
function json(res,data,status=200){res.statusCode=status;res.setHeader('Content-Type','application/json; charset=utf-8');res.end(JSON.stringify(data));}
function redirect(res,path){res.statusCode=302;res.setHeader('Location',path);res.end();}
async function body(req){
  if(!String(req.headers['content-type']||'').startsWith('application/json'))throw new AppError(415,'JSON 형식이 필요합니다.');
  let size=0;const chunks=[];for await(const chunk of req){size+=chunk.length;if(size>2200000)throw new AppError(413,'요청이 너무 큽니다.');chunks.push(chunk);}
  try{return JSON.parse(Buffer.concat(chunks).toString('utf8'));}catch{throw new AppError(400,'요청 형식이 올바르지 않습니다.');}
}
function authenticated(req){const user=store.auth(cookie(req,'campus_session'));if(!user)throw new AppError(401,'로그인이 필요합니다.');return user;}
function mutation(req,user){if(req.headers.origin!==config.origin)throw new AppError(403,'허용되지 않은 요청입니다.');if(user&&req.headers['x-csrf-token']!==user.csrf)throw new AppError(403,'페이지를 새로고침한 뒤 다시 시도해 주세요.');}
const attempts=new Map();
function rateLimit(req){const key=req.socket.remoteAddress,now=Date.now();let bucket=attempts.get(key);if(!bucket||now-bucket.at>60000){bucket={at:now,count:0};attempts.set(key,bucket);}if(++bucket.count>120)throw new AppError(429,'잠시 후 다시 시도해 주세요.');if(attempts.size>10000)for(const[k,v]of attempts)if(now-v.at>60000)attempts.delete(k);}
function snapshot(user){
  return {user:{name:user.name,provider:user.provider},csrf:user.csrf,settings:JSON.parse(user.prefs),events:store.events(user.id),connections:{portal:user.provider==='portal',kakao:!!user.kakao_tokens,source:!!user.source_kind&&user.source_kind!=='disconnected',sourceKind:user.source_kind,lastSync:user.last_sync,error:user.sync_error},notifications:store.db.prepare('SELECT id,text,status,created_at AS createdAt,error FROM notifications WHERE user_id=? ORDER BY created_at DESC LIMIT 60').all(user.id)};
}
const assets=new Map([['/','index.html'],['/app.js','app.js'],['/styles.css','styles.css']]);
export const server=http.createServer(async(req,res)=>{
  security(res);
  try{
    const url=new URL(req.url,config.origin),path=url.pathname;
    if(req.method==='GET'&&assets.has(path)){const filename=assets.get(path);res.setHeader('Content-Type',filename.endsWith('.js')?'text/javascript; charset=utf-8':filename.endsWith('.css')?'text/css; charset=utf-8':'text/html; charset=utf-8');res.end(await readFile(resolve(root,'public',filename)));return;}
    if(req.method==='GET'&&path==='/favicon.ico'){res.statusCode=204;res.end();return;}
    rateLimit(req);
    if(path==='/api/config'&&req.method==='GET'){json(res,{backend:true,portalReady:config.portalReady,kakaoReady:config.kakaoReady,calendarReady:!!(config.persistentKey&&config.calendarHosts.length),apiReady:!!config.personalApi,demoEnabled:config.demoEnabled});return;}
    if(path==='/api/health'&&req.method==='GET'){json(res,{ok:true});return;}
    if(path==='/api/demo'&&req.method==='POST'){
      mutation(req);if(!config.demoEnabled)throw new AppError(404,'예시 모드를 사용할 수 없습니다.');
      const current=store.auth(cookie(req,'campus_session'));if(current?.provider==='portal')throw new AppError(409,'포털 계정에서 로그아웃한 후 예시 모드를 실행해 주세요.');
      const user=store.createUser(`demo:${randomToken()}`,'예시 사용자','demo');store.replaceEvents(user.id,demoEvents());
      const session=store.session(user.id);setCookie(res,'campus_session',session.raw);json(res,snapshot(store.auth(session.raw)));return;
    }
    if(path==='/auth/portal'&&req.method==='GET'){const start=integrations.portalStart();setCookie(res,'campus_oauth',start.binding,600);redirect(res,start.url);return;}
    if(path==='/auth/portal/callback'&&req.method==='GET'){
      if(url.searchParams.has('error'))throw new AppError(400,'학교 로그인이 취소되었습니다.');
      const user=await integrations.portalCallback(url.searchParams.get('code'),url.searchParams.get('state'),cookie(req,'campus_oauth'));
      const old=cookie(req,'campus_session');if(old)store.db.prepare('DELETE FROM sessions WHERE id=?').run(hash(old));
      const session=store.session(user.id);setCookie(res,'campus_session',session.raw);redirect(res,'/?connected=portal');return;
    }
    const user=authenticated(req);
    if(path==='/api/me'&&req.method==='GET'){json(res,snapshot(user));return;}
    if(path==='/auth/kakao'&&req.method==='GET'){redirect(res,integrations.kakaoStart(user,cookie(req,'campus_session')));return;}
    if(path==='/auth/kakao/callback'&&req.method==='GET'){
      if(url.searchParams.has('error'))throw new AppError(400,'카카오 연결이 취소되었습니다.');
      await integrations.kakaoCallback(url.searchParams.get('code'),url.searchParams.get('state'),cookie(req,'campus_session'),user);redirect(res,'/?connected=kakao');return;
    }
    if(!['POST','DELETE'].includes(req.method))throw new AppError(404,'요청한 기능을 찾을 수 없습니다.');
    mutation(req,user);
    if(path==='/api/settings'&&req.method==='POST'){const prefs=settings(await body(req));store.db.prepare('UPDATE users SET prefs=? WHERE id=?').run(JSON.stringify(prefs),user.id);json(res,{ok:true});return;}
    if(path==='/api/events/done'&&req.method==='POST'){const input=await body(req);if(typeof input.id!=='string'||typeof input.done!=='boolean')throw new AppError(422,'확인 표시를 확인해 주세요.');const result=store.db.prepare('UPDATE events SET done=? WHERE user_id=? AND id=?').run(input.done?1:0,user.id,input.id);if(!result.changes)throw new AppError(404,'일정을 찾을 수 없습니다.');json(res,{ok:true});return;}
    if(path==='/api/source'&&req.method==='POST'){const input=await body(req);if(typeof input.url!=='string'||input.url.length>4096)throw new AppError(422,'캘린더 주소를 확인해 주세요.');await integrations.setSource(user,input.url);json(res,{ok:true});return;}
    if(path==='/api/source'&&req.method==='DELETE'){store.db.prepare("UPDATE users SET source=NULL,source_kind='disconnected',last_sync=NULL,sync_error=NULL WHERE id=?").run(user.id);store.db.prepare('DELETE FROM events WHERE user_id=?').run(user.id);json(res,{ok:true});return;}
    if(path==='/api/import'&&req.method==='POST'){const input=await body(req);const events=parseCalendar(input.ics);store.replaceEvents(user.id,events);store.db.prepare('UPDATE users SET source=NULL,source_kind=? WHERE id=?').run('import',user.id);json(res,{ok:true,count:events.length});return;}
    if(path==='/api/sync'&&req.method==='POST'){if(user.provider==='demo'){store.replaceEvents(user.id,demoEvents());json(res,{ok:true});return;}await integrations.sync(user);json(res,{ok:true});return;}
    if(path==='/api/test-message'&&req.method==='POST'){
      if(user.provider==='demo'){store.log(user.id,null,`demo:${randomToken()}`,'[캠퍼스 알리미] 알림 미리보기 · 실제 카카오톡 발송 없이 예시 기록을 만들었습니다.','preview');json(res,{ok:true,preview:true});return;}
      if(!store.lock(`test:${user.id}`,60000))throw new AppError(429,'테스트 발송은 1분에 한 번 가능합니다.');
      const text='[캠퍼스 알리미] 카카오톡 연결 테스트입니다. 나와의 채팅에서 과제와 강의 알림을 받습니다.';
      const id=store.log(user.id,null,`test:${randomToken()}`,text);await integrations.send(user.id,id,text);json(res,{ok:true});return;
    }
    if(path==='/api/kakao'&&req.method==='DELETE'){store.db.prepare('UPDATE users SET kakao_tokens=NULL WHERE id=?').run(user.id);json(res,{ok:true});return;}
    if(path==='/api/export'&&req.method==='POST'){json(res,{name:user.name,settings:JSON.parse(user.prefs),events:store.events(user.id)});return;}
    if(path==='/api/logout'&&req.method==='POST'){store.db.prepare('DELETE FROM sessions WHERE id=?').run(user.session_id);setCookie(res,'campus_session','',0);json(res,{ok:true});return;}
    if(path==='/api/account'&&req.method==='DELETE'){store.db.prepare('DELETE FROM users WHERE id=?').run(user.id);setCookie(res,'campus_session','',0);json(res,{ok:true});return;}
    throw new AppError(404,'요청한 기능을 찾을 수 없습니다.');
  }catch(error){
    const status=error instanceof AppError?error.status:500;
    const message=error instanceof AppError?error.message:'요청 처리에 실패했습니다. 설정을 확인하고 다시 시도해 주세요.';
    if(req.url?.startsWith('/auth/')){res.statusCode=status;res.setHeader('Content-Type','text/html; charset=utf-8');const safe=message.replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));res.end(`<!doctype html><html lang="ko"><meta charset="utf-8"><title>연결 안내</title><link rel="stylesheet" href="/styles.css"><main class="auth-error"><h1>연결을 확인해 주세요</h1><p>${safe}</p><a href="/">캠퍼스 알리미로 돌아가기</a></main></html>`);}
    else json(res,{error:message},status);
  }
});
server.requestTimeout=30000;server.headersTimeout=15000;
if(env.NO_LISTEN!=='true'){
  server.listen(Number(env.PORT)||4317,env.HOST||'127.0.0.1',()=>console.log(`캠퍼스 알리미: ${origin}`));
  let busy=false;const timer=setInterval(async()=>{if(busy)return;busy=true;try{await integrations.tick();}catch{console.error('알림 스케줄러 실행에 실패했습니다.');}finally{busy=false;}},60000);timer.unref();
  const stop=()=>{clearInterval(timer);server.close(()=>{store.db.close();process.exit(0);});};process.on('SIGINT',stop);process.on('SIGTERM',stop);
}
