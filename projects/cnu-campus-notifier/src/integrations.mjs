import { createLocalJWKSet,jwtVerify } from 'jose';
import { AppError,hash,randomToken,requestJson,checkedUrl,httpsRequest,seal,unseal,parseCalendar,normalizeEvents,remindersFor,inQuietHours,kstParts } from './core.mjs';

const kakaoAuthHosts=['kauth.kakao.com'],kakaoApiHosts=['kapi.kakao.com'];
function cnuHost(raw) {
  let u;try{u=new URL(raw);}catch{throw new AppError(503,'학교 연동 주소가 설정되지 않았습니다.');}
  if(u.protocol!=='https:'||!(u.hostname==='cnu.ac.kr'||u.hostname.endsWith('.cnu.ac.kr')))throw new AppError(503,'학교가 승인한 cnu.ac.kr HTTPS 엔드포인트가 필요합니다.');
  return [u.hostname];
}
export function makeIntegrations(store,config) {
  function requireKey(){if(!config.persistentKey)throw new AppError(503,'서버 암호화 키를 먼저 설정해 주세요.');}
  function newState(provider,binding,context){const state=randomToken();store.db.prepare('INSERT INTO oauth VALUES(?,?,?,?,?)').run(hash(state),provider,binding,seal(context,config.key),Date.now()+600000);return state;}
  function takeState(provider,state,binding){
    const row=store.db.prepare('SELECT * FROM oauth WHERE state=? AND provider=? AND expires>?').get(hash(state||''),provider,Date.now());
    if(!row||!binding||row.binding!==hash(binding))throw new AppError(400,'로그인 요청이 만료되었거나 일치하지 않습니다. 다시 시도해 주세요.');
    store.db.prepare('DELETE FROM oauth WHERE state=?').run(row.state);return unseal(row.context,config.key);
  }
  const integration={
    portalStart(){
      requireKey();if(!config.portalReady)throw new AppError(503,'충남대에서 승인한 SSO 연동 정보를 서버에 설정해 주세요.');
      for(const raw of [config.oidcIssuer,config.oidcAuthorization,config.oidcToken,config.oidcJwks])cnuHost(raw);
      const verifier=randomToken(),nonce=randomToken(),binding=randomToken();
      const state=newState('portal',hash(binding),{verifier,nonce});
      const url=new URL(config.oidcAuthorization);
      for(const [key,value] of Object.entries({client_id:config.oidcClientId,redirect_uri:`${config.origin}/auth/portal/callback`,response_type:'code',scope:'openid profile',state,nonce,code_challenge:Buffer.from(hash(verifier),'hex').toString('base64url'),code_challenge_method:'S256'}))url.searchParams.set(key,value);
      return {url:url.href,binding};
    },
    async portalCallback(code,state,binding){
      requireKey();const context=takeState('portal',state,binding);
      if(typeof code!=='string'||code.length>4096)throw new AppError(400,'로그인 인가 코드가 필요합니다.');
      const form=new URLSearchParams({grant_type:'authorization_code',code,redirect_uri:`${config.origin}/auth/portal/callback`,client_id:config.oidcClientId,code_verifier:context.verifier});
      const headers={'Content-Type':'application/x-www-form-urlencoded'};
      if(config.oidcAuthMethod==='client_secret_post')form.set('client_secret',config.oidcClientSecret);
      else headers.Authorization=`Basic ${Buffer.from(`${encodeURIComponent(config.oidcClientId)}:${encodeURIComponent(config.oidcClientSecret)}`).toString('base64')}`;
      const tokens=await requestJson(config.oidcToken,{allowedHosts:cnuHost(config.oidcToken),method:'POST',headers,body:form.toString()});
      if(!tokens.id_token)throw new AppError(401,'학교의 ID 토큰을 확인할 수 없습니다.');
      const jwks=await requestJson(config.oidcJwks,{allowedHosts:cnuHost(config.oidcJwks)});
      const {payload}=await jwtVerify(tokens.id_token,createLocalJWKSet(jwks),{issuer:config.oidcIssuer,audience:config.oidcClientId,algorithms:['RS256','ES256'],clockTolerance:5,maxTokenAge:'15m',requiredClaims:['sub','exp','iat','nonce']});
      if(payload.nonce!==context.nonce||typeof payload.sub!=='string'||payload.sub.length>300)throw new AppError(401,'학교 인증 정보가 일치하지 않습니다.');
      const user=store.createUser(hash(`${config.oidcIssuer}\n${payload.sub}`),String(payload.name||'충남대 학생').slice(0,80),'portal');
      if(tokens.access_token)store.db.prepare('UPDATE users SET portal_tokens=? WHERE id=?').run(seal({...tokens,id_token:undefined,expires_at:Date.now()+Number(tokens.expires_in||3600)*1000},config.key),user.id);
      return user;
    },
    kakaoStart(user,rawSession){
      requireKey();if(user.provider==='demo')throw new AppError(409,'실제 카카오 계정 연결은 포털 로그인 후 가능합니다.');
      if(!config.kakaoReady)throw new AppError(503,'카카오 REST API 키를 서버에 설정해 주세요.');
      const state=newState('kakao',hash(rawSession),{userId:user.id});
      const url=new URL('https://kauth.kakao.com/oauth/authorize');
      for(const [key,value]of Object.entries({client_id:config.kakaoClientId,redirect_uri:`${config.origin}/auth/kakao/callback`,response_type:'code',scope:'talk_message',state}))url.searchParams.set(key,value);
      return url.href;
    },
    async kakaoCallback(code,state,rawSession,user){
      requireKey();const context=takeState('kakao',state,rawSession);
      if(context.userId!==user.id||user.provider==='demo')throw new AppError(403,'계정 연결 요청이 일치하지 않습니다.');
      if(typeof code!=='string'||code.length>4096)throw new AppError(400,'카카오 인가 코드가 필요합니다.');
      const form=new URLSearchParams({grant_type:'authorization_code',client_id:config.kakaoClientId,redirect_uri:`${config.origin}/auth/kakao/callback`,code});
      if(config.kakaoClientSecret)form.set('client_secret',config.kakaoClientSecret);
      const tokens=await requestJson('https://kauth.kakao.com/oauth/token',{allowedHosts:kakaoAuthHosts,method:'POST',headers:{'Content-Type':'application/x-www-form-urlencoded'},body:form.toString()});
      if(!tokens.access_token||!tokens.refresh_token)throw new AppError(401,'카카오 연결 정보를 확인할 수 없습니다.');
      const scopes=await requestJson('https://kapi.kakao.com/v2/user/scopes',{allowedHosts:kakaoApiHosts,headers:{Authorization:`Bearer ${tokens.access_token}`}});
      if(!scopes.scopes?.some(s=>s.id==='talk_message'&&s.agreed))throw new AppError(403,'카카오톡 메시지 전송 동의가 필요합니다.');
      store.db.prepare('UPDATE users SET kakao_tokens=? WHERE id=?').run(seal({...tokens,expires_at:Date.now()+Number(tokens.expires_in)*1000},config.key),user.id);
    },
    async kakaoToken(userId){
      const user=store.user(userId);if(user?.provider!=='portal'||!user.kakao_tokens)throw new AppError(409,'포털과 카카오 계정을 먼저 연결해 주세요.');
      let tokens=unseal(user.kakao_tokens,config.key);
      if(tokens.expires_at<Date.now()+60000){
        const form=new URLSearchParams({grant_type:'refresh_token',client_id:config.kakaoClientId,refresh_token:tokens.refresh_token});
        if(config.kakaoClientSecret)form.set('client_secret',config.kakaoClientSecret);
        const refreshed=await requestJson('https://kauth.kakao.com/oauth/token',{allowedHosts:kakaoAuthHosts,method:'POST',headers:{'Content-Type':'application/x-www-form-urlencoded'},body:form.toString()});
        if(!refreshed.access_token)throw new AppError(401,'카카오 연결을 다시 진행해 주세요.');
        tokens={...tokens,...refreshed,expires_at:Date.now()+Number(refreshed.expires_in)*1000};
        store.db.prepare('UPDATE users SET kakao_tokens=? WHERE id=?').run(seal(tokens,config.key),userId);
      }return tokens.access_token;
    },
    async send(userId,notificationId,text){
      // Never replay an ambiguous external delivery automatically.
      let attempted=false;
      try{
        const access=await this.kakaoToken(userId);
        store.db.prepare('UPDATE notifications SET status=? WHERE id=? AND user_id=?').run('sending',notificationId,userId);
        const template={object_type:'text',text:text.slice(0,950),link:{web_url:config.origin,mobile_web_url:config.origin},button_title:'일정 확인'};
        attempted=true;
        const result=await requestJson('https://kapi.kakao.com/v2/api/talk/memo/default/send',{allowedHosts:kakaoApiHosts,method:'POST',headers:{Authorization:`Bearer ${access}`,'Content-Type':'application/x-www-form-urlencoded'},body:new URLSearchParams({template_object:JSON.stringify(template)}).toString()});
        if(result.result_code!==0)throw new AppError(502,'카카오가 발송 완료를 확인하지 않았습니다.');
        store.db.prepare('UPDATE notifications SET status=?,error=NULL WHERE id=? AND user_id=?').run('sent',notificationId,userId);
      }catch(error){store.db.prepare('UPDATE notifications SET status=?,error=? WHERE id=? AND user_id=?').run(attempted?'uncertain':'failed',attempted?'전송 결과 확인 필요 · 자동 재전송하지 않음':'계정 연결 또는 인증 확인 필요',notificationId,userId);throw error;}
    },
    async setSource(user,raw){
      requireKey();if(user.provider!=='portal')throw new AppError(409,'개인 일정 연결은 포털 로그인 후 가능합니다.');
      await checkedUrl(raw,config.calendarHosts);
      const response=await httpsRequest(raw,{allowedHosts:config.calendarHosts});
      if(response.status!==200)throw new AppError(502,'캘린더를 가져오지 못했습니다. 주소와 공유 권한을 확인해 주세요.');
      const events=parseCalendar(response.text);
      store.replaceEvents(user.id,events);
      store.db.prepare('UPDATE users SET source=?,source_kind=? WHERE id=?').run(seal(raw,config.key),'calendar',user.id);
    },
    async sync(user){
      if(!store.lock(`sync:${user.id}`))throw new AppError(409,'이미 동기화 중입니다.');
      try{
        if(user.source_kind==='calendar'&&user.source){
          const response=await httpsRequest(unseal(user.source,config.key),{allowedHosts:config.calendarHosts});
          if(response.status!==200)throw new AppError(502,'캘린더 동기화에 실패했습니다.');
          store.replaceEvents(user.id,parseCalendar(response.text));
        }else if(config.personalApi&&user.portal_tokens){
          const tokens=unseal(user.portal_tokens,config.key);
          if(tokens.expires_at<Date.now())throw new AppError(401,'학교 API 인증이 만료되었습니다. 포털에 다시 로그인해 주세요.');
          const payload=await requestJson(config.personalApi,{allowedHosts:cnuHost(config.personalApi),headers:{Authorization:`Bearer ${tokens.access_token}`}});
          // This normalized contract must be implemented from the approved CNU API documentation.
          store.replaceEvents(user.id,normalizeEvents(payload.events));
          store.db.prepare('UPDATE users SET source_kind=? WHERE id=?').run('api',user.id);
        }else throw new AppError(409,'승인된 개인 API 또는 학교 캘린더 주소를 먼저 연결해 주세요.');
      }catch(error){store.db.prepare('UPDATE users SET sync_error=? WHERE id=?').run(error instanceof AppError?error.message:'학교 일정 동기화에 실패했습니다.',user.id);throw error;}finally{store.unlock(`sync:${user.id}`);}
    },
    async tick(){
      if(!store.lock('scheduler',300000))return;
      try{
        store.clean();const now=new Date();
        const users=store.db.prepare("SELECT * FROM users WHERE provider='portal'").all();
        for(let user of users){
          if(user.source_kind!=='disconnected'&&user.source_kind!=='import'&&(user.source||config.personalApi)&&(!user.last_sync||Date.now()-Date.parse(user.last_sync)>config.syncMinutes*60000)){try{await this.sync(user);}catch{/* stored safe sync error */}}
          user=store.user(user.id);
          if(!user.kakao_tokens)continue;
          const prefs=JSON.parse(user.prefs),events=store.events(user.id);
          // Once the upstream snapshot is stale or failed, don't send possibly inaccurate reminders.
          if(user.sync_error||!user.last_sync||(['calendar','api'].includes(user.source_kind)&&Date.now()-Date.parse(user.last_sync)>Math.max(config.syncMinutes*2,30)*60000))continue;
          for(const {event,key,hours}of remindersFor(events,prefs,now)){
            const text=`[캠퍼스 알리미] ${event.kind==='assignment'?'과제 마감':'강의 수강 기한'}\n${event.course} · ${event.title}\n${hours}시간 전 알림\n기한: ${new Date(event.dueAt).toLocaleString('ko-KR',{timeZone:'Asia/Seoul'})}\n제출·시청 여부는 사이버캠퍼스에서 최종 확인해 주세요.`;
            const id=store.log(user.id,event.id,key,text);
            if(id)try{await this.send(user.id,id,text);}catch{/* safe journal status already recorded */}
          }
          const parts=kstParts(now),digestMinutes=Number(prefs.digestTime.slice(0,2))*60+Number(prefs.digestTime.slice(3));
          if(prefs.enabled&&prefs.digestEnabled&&!inQuietHours(prefs,now)&&parts.minutes>=digestMinutes){
            const upcoming=events.filter(e=>!e.done&&!['submitted','completed','cancelled'].includes(e.sourceStatus)&&prefs[e.kind]&&!prefs.mutedCourses.includes(e.course)&&Date.parse(e.dueAt)>now.getTime()&&Date.parse(e.dueAt)<now.getTime()+86400000);
            if(upcoming.length){const text=`[캠퍼스 알리미] 오늘의 일정 ${upcoming.length}개\n`+upcoming.slice(0,6).map(e=>`${e.course} · ${e.title}`).join('\n');const id=store.log(user.id,null,`digest:${parts.date}`,text);if(id)try{await this.send(user.id,id,text);}catch{/* journal */}}
          }
        }
      }finally{store.unlock('scheduler');}
    }
  };return integration;
}
