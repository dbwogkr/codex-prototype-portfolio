import { getChatGPTUser } from '../../chatgpt-auth';
import { database } from '@/lib/database';
import { advance,createRoom,input,player,start,type State } from '@/lib/game';
export const dynamic='force-dynamic';
const json=(body:unknown,status=200)=>Response.json(body,{status,headers:{'Cache-Control':'no-store'}});
export async function POST(req:Request){
 try{
  if(req.headers.get('origin')&&req.headers.get('origin')!==new URL(req.url).origin)return json({error:'허용되지 않은 요청입니다.'},403);
  const user=await getChatGPTUser();if(!user)return json({error:'로그인이 필요합니다.'},401);
  const db=database(),id=user.userId;let now=Date.now();
  const raw=await req.text();if(raw.length>2048)return json({error:'요청이 너무 큽니다.'},413);
  const data=JSON.parse(raw);
  if(data.op==='profile'){
   const name=String(data.name||'').trim().slice(0,12),color=Number(data.color);
   if(name.length<2||!Number.isInteger(color)||color<0||color>3)return json({error:'닉네임은 2~12자로 입력해 주세요.'},400);
   await db.prepare('INSERT INTO profiles (id,name,color) VALUES (?,?,?) ON CONFLICT(id) DO UPDATE SET name=excluded.name,color=excluded.color').bind(id,name,color).run();return json({ok:true});
  }
  const profile=await db.prepare('SELECT name,color FROM profiles WHERE id=?').bind(id).first<{name:string;color:number}>();
  if(data.op==='lobby'){
   const result=await db.prepare('SELECT id,state FROM rooms WHERE updated>? ORDER BY updated DESC LIMIT 60').bind(now-30000).all<{id:string;state:string}>();
   return json({profile,rooms:result.results.map(r=>{const s=JSON.parse(r.state) as State;return {id:s.id,title:s.title,map:s.map,phase:s.phase,count:s.players.filter(p=>p.bot||now-p.last<15000).length};}).filter(r=>r.count>0)});
  }
  if(!profile)return json({error:'먼저 닉네임을 저장해 주세요.'},400);
  if(data.op==='create'){
   const recent=await db.prepare('SELECT state FROM rooms WHERE updated>? LIMIT 100').bind(now-30000).all<{state:string}>();
   const existing=recent.results.map(r=>JSON.parse(r.state) as State).find(s=>s.players.some(p=>p.id===id));if(existing)return json({room:existing});
   const roomId=crypto.randomUUID().slice(0,8).toUpperCase(),map=Number.isInteger(data.map)&&data.map>=0&&data.map<4?data.map:0;
   const s=createRoom(roomId,String(data.title||'함께 물풍선 한 판!').slice(0,28),id,profile.name,profile.color,Math.max(0,Math.min(3,map)),now);
   if(data.practice)s.players.push(player('bot-'+roomId,'연습 봇',1,now,true));
   await db.prepare('INSERT INTO rooms (id,state,version,updated) VALUES (?,?,0,?)').bind(roomId,JSON.stringify(s),now).run();return json({room:s});
  }
  if(typeof data.room!=='string'||data.room.length>16)return json({error:'방 코드를 확인해 주세요.'},400);
  for(let attempt=0;attempt<8;attempt++){
   const row=await db.prepare('SELECT state,version,updated FROM rooms WHERE id=?').bind(data.room.toUpperCase()).first<{state:string;version:number;updated:number}>();
   if(!row||now-row.updated>120000)return json({error:'종료되었거나 없는 방입니다.'},404);
   const s=JSON.parse(row.state) as State;now=Math.max(Date.now(),s.time+1);
   let p=s.players.find(p=>p.id===id);
   if(data.op==='join'){
    if(!p){if(s.phase==='playing')return json({error:'이미 대전 중인 방입니다.'},409);s.players=s.players.filter(p=>p.bot||now-p.last<15000);if(s.players.length>=4)return json({error:'방이 가득 찼습니다.'},409);p=player(id,profile.name,profile.color,now);s.players.push(p);}
   }else if(!p)return json({error:'이 방의 참가자가 아닙니다.'},403);
   if(p)p.last=now;
   if(s.phase!=='playing')s.players=s.players.filter(p=>p.bot||now-p.last<15000);
   if(!s.players.some(p=>p.id===s.host))s.host=s.players.find(p=>!p.bot)?.id||'';
   advance(s,now);
   if(data.op==='leave'){s.players=s.players.filter(p=>p.id!==id);if(s.host===id)s.host=s.players.find(p=>!p.bot)?.id||'';if(s.phase==='playing'&&s.players.filter(p=>p.alive).length<=1){s.phase='finished';s.winner=s.players.find(p=>p.alive)?.name||'무승부';}}
   if(data.op==='ready'&&s.phase==='waiting'&&p)p.ready=!p.ready;
   if(data.op==='map'&&s.host===id&&s.phase==='waiting'&&Number.isInteger(data.map)&&data.map>=0&&data.map<4){s.map=data.map;s.players.forEach(p=>{if(!p.bot)p.ready=false;});}
   if(data.op==='bot'&&s.host===id&&s.phase==='waiting'&&s.players.length<4)s.players.push(player('bot-'+crypto.randomUUID(),'연습 봇 '+s.players.length,s.players.length,now,true));
   if(data.op==='start'){
    if(s.host!==id)return json({error:'방장만 시작할 수 있습니다.'},403);
    if(s.phase!=='waiting'||s.players.length<2||s.players.some(p=>p.id!==id&&!p.ready))return json({error:'2명 이상 참가하고 모두 준비해야 합니다.'},409);
    start(s,now);
   }
   if(data.op==='rematch'&&s.host===id&&s.phase==='finished'){s.phase='waiting';s.players.forEach(p=>{p.ready=!!p.bot;p.alive=true;});}
   if(data.op==='input')input(s,id,data,now);
   if(data.op==='chat'&&typeof data.text==='string'&&data.text.trim()){s.chat.push({name:profile.name,text:data.text.trim().slice(0,100)});s.chat=s.chat.slice(-30);}
   s.time=now;
   const result=await db.prepare('UPDATE rooms SET state=?,version=version+1,updated=? WHERE id=? AND version=?').bind(JSON.stringify(s),now,s.id,row.version).run();
   if(result.meta.changes)return json({room:s});
  }
  return json({error:'동기화 중입니다. 잠시 후 다시 시도해 주세요.'},409);
 }catch(error){console.error('Game API failure',error);return json({error:'서버에 연결할 수 없습니다. 잠시 후 다시 시도해 주세요.'},503);}
}

