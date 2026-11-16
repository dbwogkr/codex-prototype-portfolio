import { analyze,validateInput,ASSETS,InputError } from './model.mjs';
import { DEFAULT_SCENARIOS,DEFAULT_SETTINGS,exampleMarket } from './defaults.mjs';

const LIMIT=65536;
class HttpError extends Error { constructor(status,code,message){super(message);this.status=status;this.code=code;} }
const json=(data,status=200)=>new Response(JSON.stringify(data),{status,headers:{'Content-Type':'application/json; charset=utf-8','Cache-Control':'private, no-store','X-Content-Type-Options':'nosniff','Vary':'Cookie'}});
const fail=(status,code,message)=>{throw new HttpError(status,code,message);};
const settingsOnly=input=>Object.fromEntries(['budget','profile','horizon','lossTolerance','focusAsset','analysisMode'].map(k=>[k,input[k]]));

async function body(request) {
  const url=new URL(request.url);
  if(request.headers.get('Origin')!==url.origin || request.headers.get('Sec-Fetch-Site')==='cross-site') fail(403,'origin_forbidden','이 사이트 화면에서 다시 시도해 주세요.');
  if(request.headers.get('Content-Type')?.split(';')[0].trim()!=='application/json') fail(415,'content_type','JSON 형식이 필요합니다.');
  const length=request.headers.get('Content-Length');
  if(length!==null && (!/^\d+$/.test(length)||Number(length)>LIMIT)) fail(413,'too_large','요청이 너무 큽니다.');
  const reader=request.body?.getReader();
  if(!reader) fail(400,'invalid_input','입력 내용을 확인해 주세요.');
  let size=0; const chunks=[];
  while(true){const part=await reader.read();if(part.done)break;size+=part.value.length;if(size>LIMIT){await reader.cancel();fail(413,'too_large','요청이 너무 큽니다.');}chunks.push(part.value);}
  const bytes=new Uint8Array(size);let offset=0;for(const chunk of chunks){bytes.set(chunk,offset);offset+=chunk.length;}
  try { return JSON.parse(new TextDecoder('utf-8',{fatal:true}).decode(bytes)); }
  catch { fail(400,'invalid_input','입력 내용을 확인해 주세요.'); }
}

async function throttle(db,userId,action,now) {
  const bucket=Math.floor(now/60000), key=`${userId}:${action}:${bucket}`;
  const max=action==='read'?90:action==='analysis'?20:20;
  const counter=await db.prepare('INSERT INTO rate_limits (key, count, expires_at) VALUES (?, 1, ?) ON CONFLICT(key) DO UPDATE SET count=count+1 RETURNING count').bind(key,(bucket+2)*60000).first();
  if(counter.count>max) fail(429,'rate_limited','요청이 많습니다. 1분 뒤 다시 시도해 주세요.');
}

async function cleanup(db,userId,now) {
  await db.batch([
    db.prepare('DELETE FROM rate_limits WHERE key IN (SELECT key FROM rate_limits WHERE expires_at<? LIMIT 100)').bind(now)
  ]);
}

/** @param {Request} request @param {{db: any, userId?: string|null, now?: number}} context */
export async function handleApi(request,{db,userId=null,now=Date.now()}) {
  try {
    const path=new URL(request.url).pathname;
    const method=request.method;
    const known=['/api/bootstrap','/api/market','/api/analysis','/api/settings','/api/history','/api/export','/api/me/delete'];
    const recordMatch=/^\/api\/history\/([0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12})$/.exec(path);
    if(!known.includes(path)&&!recordMatch) fail(404,'not_found','요청한 주소를 찾을 수 없습니다.');
    if(!['GET','POST','DELETE'].includes(method)) fail(405,'method_not_allowed','지원하지 않는 요청입니다.');
    if(!userId) {
      if(method==='GET'&&path==='/api/bootstrap') return json({authenticated:false,scenarios:DEFAULT_SCENARIOS,assets:ASSETS,defaults:DEFAULT_SETTINGS,settings:null,recordLimit:100});
      if(method==='GET'&&path==='/api/market') return json(exampleMarket());
      fail(401,'sign_in_required','가입·로그인 후 사용할 수 있습니다.');
    }
    if(!db) fail(503,'storage_unavailable','저장소를 준비하고 있습니다. 잠시 후 다시 시도해 주세요.');
    const mutating=method!=='GET';
    const payload=mutating?await body(request):null;
    await throttle(db,userId,method==='GET'?'read':path==='/api/analysis'?'analysis':'write',now);
    await cleanup(db,userId,now);
    if(method==='GET'&&path==='/api/bootstrap') {
      const profile=await db.prepare('SELECT settings_json,updated_at FROM profiles WHERE user_id=?').bind(userId).first();
      return json({authenticated:true,scenarios:DEFAULT_SCENARIOS,assets:ASSETS,defaults:DEFAULT_SETTINGS,settings:profile?JSON.parse(profile.settings_json):null,settingsUpdatedAt:profile?.updated_at??null,recordLimit:100});
    }
    if(method==='GET'&&path==='/api/market') return json(exampleMarket());
    if(method==='GET'&&path==='/api/export') {
      const profile=await db.prepare('SELECT settings_json FROM profiles WHERE user_id=?').bind(userId).first();
      const rows=await db.prepare('SELECT title,input_json,result_json,created_at FROM reports WHERE user_id=? ORDER BY created_at DESC,id DESC LIMIT 100').bind(userId).all();
      return json({tool:'경우의 수',exportedAt:now,settings:profile?JSON.parse(profile.settings_json):null,reports:rows.results.map(row=>({title:row.title,input:JSON.parse(row.input_json),result:JSON.parse(row.result_json),createdAt:row.created_at}))});
    }
    if(method==='POST'&&path==='/api/analysis') return json(analyze(payload,exampleMarket()));
    if(method==='POST'&&path==='/api/settings') {
      if(!payload||payload.consent!==true) fail(400,'consent_required','저장 안내를 확인해 주세요.');
      const input=validateInput({...payload.settings,mode:'demo',scenarios:DEFAULT_SCENARIOS});
      const settings=settingsOnly(input);
      await db.prepare('INSERT INTO profiles (user_id,settings_json,updated_at) VALUES (?,?,?) ON CONFLICT(user_id) DO UPDATE SET settings_json=excluded.settings_json,updated_at=excluded.updated_at').bind(userId,JSON.stringify(settings),now).run();
      return json({saved:true,settings,updatedAt:now});
    }
    if(method==='GET'&&path==='/api/history') {
      const rows=await db.prepare('SELECT id,title,created_at,summary_json FROM reports WHERE user_id=? ORDER BY created_at DESC,id DESC LIMIT 100').bind(userId).all();
      return json({items:rows.results.map(r=>({id:r.id,title:r.title,createdAt:r.created_at,summary:JSON.parse(r.summary_json)})),limit:100,recordLimit:100});
    }
    if(method==='POST'&&path==='/api/history') {
      if(!payload||payload.consent!==true) fail(400,'consent_required','저장 안내를 확인해 주세요.');
      if(typeof payload.title!=='string'||payload.title.trim().length<1||payload.title.trim().length>40||/[\u0000-\u001f\u007f]/.test(payload.title)) fail(400,'invalid_input','기록 이름은 1~40자로 입력해 주세요.');
      const input=validateInput(payload.input),result=analyze(input,exampleMarket()),id=crypto.randomUUID();
      const summary={budget:input.budget,profile:input.profile,horizon:input.horizon,analysisMode:input.analysisMode,bestReturn:result.bestReturn,worstReturn:result.worstReturn,allocation:result.allocation.map(({id,weight})=>({id,weight}))};
      const title=payload.title.trim();
      await db.batch([
        db.prepare('INSERT INTO reports (id,user_id,title,input_json,result_json,summary_json,created_at) VALUES (?,?,?,?,?,?,?)').bind(id,userId,title,JSON.stringify(input),JSON.stringify(result),JSON.stringify(summary),now),
        db.prepare('DELETE FROM reports WHERE user_id=? AND id NOT IN (SELECT id FROM reports WHERE user_id=? ORDER BY created_at DESC,id DESC LIMIT 100)').bind(userId,userId)
      ]);
      return json({saved:true,item:{id,title,createdAt:now,summary}},201);
    }
    if(recordMatch&&method==='GET') {
      const row=await db.prepare('SELECT id,title,input_json,result_json,created_at FROM reports WHERE user_id=? AND id=?').bind(userId,recordMatch[1]).first();
      if(!row) fail(404,'not_found','이 기록을 찾을 수 없습니다.');
      return json({id:row.id,title:row.title,createdAt:row.created_at,input:JSON.parse(row.input_json),result:JSON.parse(row.result_json)});
    }
    if(recordMatch&&method==='DELETE') {
      const removed=await db.prepare('DELETE FROM reports WHERE user_id=? AND id=? RETURNING id').bind(userId,recordMatch[1]).first();
      if(!removed) fail(404,'not_found','이 기록을 찾을 수 없습니다.');
      return json({deleted:true});
    }
    if(path==='/api/me/delete'&&method==='POST') {
      if(payload?.confirm!=='DELETE_MY_SITE_DATA') fail(400,'confirm_required','삭제 내용을 확인해 주세요.');
      await db.batch([
        db.prepare('DELETE FROM reports WHERE user_id=?').bind(userId),
        db.prepare('DELETE FROM profiles WHERE user_id=?').bind(userId)
      ]);
      return json({deleted:true});
    }
    fail(405,'method_not_allowed','지원하지 않는 요청입니다.');
  } catch(error) {
    if(error instanceof HttpError) return json({error:{code:error.code,message:error.message}},error.status);
    // Validation messages are fixed application text. Database/internal errors never reach clients.
    if(error instanceof InputError) return json({error:{code:'invalid_input',message:error.message}},400);
    return json({error:{code:'request_failed',message:'요청을 완료하지 못했습니다. 잠시 후 다시 시도해 주세요.'}},500);
  }
}
