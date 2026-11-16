import { createCipheriv, createDecipheriv, createHash, randomBytes } from 'node:crypto';
import { lookup } from 'node:dns/promises';
import { isIP } from 'node:net';
import https from 'node:https';
import ICAL from 'ical.js';

export const defaults = { enabled:true, assignment:true, lecture:true, reminders:[24,6,1], quietEnabled:true, quietStart:'23:00', quietEnd:'08:00', digestEnabled:true, digestTime:'09:00', mutedCourses:[] };
export const hash = value => createHash('sha256').update(value).digest('hex');
export const randomToken = () => randomBytes(32).toString('base64url');
export class AppError extends Error { constructor(status,message) { super(message); this.status=status; } }
export function seal(value,key) {
  const iv=randomBytes(12), cipher=createCipheriv('aes-256-gcm',key,iv);
  const encrypted=Buffer.concat([cipher.update(JSON.stringify(value),'utf8'),cipher.final()]);
  return [iv,cipher.getAuthTag(),encrypted].map(b=>b.toString('base64url')).join('.');
}
export function unseal(value,key) {
  const [iv,tag,data]=value.split('.').map(v=>Buffer.from(v,'base64url'));
  const decipher=createDecipheriv('aes-256-gcm',key,iv); decipher.setAuthTag(tag);
  return JSON.parse(Buffer.concat([decipher.update(data),decipher.final()]).toString('utf8'));
}
export function settings(input) {
  if (!input || typeof input!=='object' || Array.isArray(input)) throw new AppError(422,'알림 설정을 확인해 주세요.');
  const output={};
  for(const field of ['enabled','assignment','lecture','quietEnabled','digestEnabled']) {
    if(typeof input[field]!=='boolean') throw new AppError(422,'알림 설정 값을 확인해 주세요.'); output[field]=input[field];
  }
  for(const field of ['quietStart','quietEnd','digestTime']) {
    if(typeof input[field]!=='string' || !/^([01]\d|2[0-3]):[0-5]\d$/.test(input[field])) throw new AppError(422,'시간 형식은 HH:MM입니다.'); output[field]=input[field];
  }
  if(!Array.isArray(input.reminders)||input.reminders.length>5||input.reminders.some(h=>![1,3,6,12,24,48,72].includes(h))) throw new AppError(422,'알림 시점을 확인해 주세요.');
  output.reminders=[...new Set(input.reminders)].sort((a,b)=>b-a);
  if(!Array.isArray(input.mutedCourses)||input.mutedCourses.length>100||input.mutedCourses.some(x=>typeof x!=='string'||x.length>100)) throw new AppError(422,'과목 설정을 확인해 주세요.');
  output.mutedCourses=[...new Set(input.mutedCourses)]; return output;
}
export function kstParts(date) {
  const shifted=new Date(date.getTime()+9*3600000);
  return {date:shifted.toISOString().slice(0,10),minutes:shifted.getUTCHours()*60+shifted.getUTCMinutes()};
}
const minutes = time => Number(time.slice(0,2))*60+Number(time.slice(3));
export function inQuietHours(prefs,date) {
  if(!prefs.quietEnabled||prefs.quietStart===prefs.quietEnd) return false;
  const now=kstParts(date).minutes,start=minutes(prefs.quietStart),end=minutes(prefs.quietEnd);
  return start<end ? now>=start&&now<end : now>=start||now<end;
}
export function remindersFor(events,prefs,now=new Date()) {
  if(!prefs.enabled||inQuietHours(prefs,now)) return [];
  const result=[];
  for(const event of events) {
    if(event.done||['completed','submitted','cancelled'].includes(event.sourceStatus)||!prefs[event.kind]||prefs.mutedCourses.includes(event.course)) continue;
    const remaining=new Date(event.dueAt).getTime()-now.getTime();
    if(remaining<=0) continue;
    // Choose only the closest elapsed threshold, even after downtime or quiet hours.
    const eligible=prefs.reminders.filter(h=>remaining<=h*3600000);
    if(eligible.length) {
      const hours=Math.min(...eligible);
      result.push({event,key:`reminder:${event.id}:${event.dueAt}:${hours}`,hours});
    }
  } return result;
}
export function isPrivateIp(ip) {
  if(isIP(ip)===4) {
    const [a,b]=ip.split('.').map(Number);
    return a===0||a===10||a===127||a>=224||(a===169&&b===254)||(a===172&&b>=16&&b<=31)||(a===192&&b===168)||(a===100&&b>=64&&b<=127)||(a===198&&(b===18||b===19));
  }
  const lower=ip.toLowerCase();
  return !isIP(ip)||lower==='::'||lower==='::1'||lower.startsWith('fc')||lower.startsWith('fd')||/^fe[89ab]/.test(lower)||lower.startsWith('ff')||lower.startsWith('::ffff:')||lower.startsWith('2001:db8:')||lower.includes('.');
}
export async function checkedUrl(raw,allowedHosts) {
  let url; try{url=new URL(raw);}catch{throw new AppError(422,'올바른 HTTPS 주소를 입력해 주세요.');}
  if(url.protocol!=='https:'||url.username||url.password||(url.port&&url.port!=='443')||!allowedHosts.includes(url.hostname.toLowerCase())) throw new AppError(422,'관리자가 허용한 학교 HTTPS 주소만 연결할 수 있습니다.');
  const addresses=await lookup(url.hostname,{all:true});
  if(!addresses.length||addresses.some(x=>isPrivateIp(x.address))) throw new AppError(422,'허용되지 않은 네트워크 주소입니다.');
  return {url,address:addresses[0]};
}
export async function httpsRequest(raw,{allowedHosts,method='GET',headers={},body,maxBytes=2097152}={}) {
  const {url,address}=await checkedUrl(raw,allowedHosts);
  return new Promise((resolve,reject)=>{
    const req=https.request(url,{method,headers,lookup:(hostname,options,callback)=>callback(null,address.address,address.family)},res=>{
      if(res.statusCode>=300&&res.statusCode<400){res.resume();reject(new AppError(502,'연동 주소가 변경되었습니다. 관리자에게 확인해 주세요.'));return;}
      const chunks=[];let size=0;
      res.on('data',chunk=>{size+=chunk.length;if(size>maxBytes){res.destroy();reject(new AppError(502,'일정 데이터가 너무 큽니다.'));}else chunks.push(chunk);});
      res.on('end',()=>resolve({status:res.statusCode,text:Buffer.concat(chunks).toString('utf8')}));res.on('error',reject);
    });
    req.setTimeout(15000,()=>req.destroy(new AppError(504,'연동 서버 응답이 지연되고 있습니다.')));
    req.on('error',reject);if(body)req.write(body);req.end();
  });
}
export async function requestJson(raw,options={}) {
  const response=await httpsRequest(raw,options);
  let data;try{data=JSON.parse(response.text);}catch{throw new AppError(502,'연동 서버의 응답 형식을 확인해 주세요.');}
  if(response.status<200||response.status>=300) throw new AppError(response.status===401?401:502,'연동 인증이 만료되었거나 요청에 실패했습니다. 다시 연결해 주세요.');
  return data;
}
export function safeCnuLink(raw) {
  try{const u=new URL(raw);return u.protocol==='https:'&&(u.hostname==='cnu.ac.kr'||u.hostname.endsWith('.cnu.ac.kr'))&&!u.username&&!u.password?u.href:null;}catch{return null;}
}
export function normalizeEvents(items) {
  if(!Array.isArray(items)||items.length>2000) throw new AppError(422,'일정 목록 형식이 올바르지 않습니다.');
  const ids=new Set();
  return items.map(item=>{
    if(!item||typeof item.id!=='string'||!item.id||item.id.length>200||ids.has(item.id)||!['assignment','lecture'].includes(item.kind)||typeof item.title!=='string'||!item.title.trim()||item.title.length>300||typeof item.course!=='string'||item.course.length>100||typeof item.dueAt!=='string'||!/(Z|[+-]\d{2}:\d{2})$/.test(item.dueAt)||!Number.isFinite(Date.parse(item.dueAt))) throw new AppError(422,'일정의 ID, 제목, 과목, 시간대를 확인해 주세요.');
    ids.add(item.id);
    const sourceStatus=['pending','submitted','completed','cancelled'].includes(item.sourceStatus)?item.sourceStatus:'unknown';
    return {id:item.id,kind:item.kind,title:item.title.trim(),course:item.course||'과목 미지정',dueAt:new Date(item.dueAt).toISOString(),sourceStatus,url:safeCnuLink(item.url)};
  });
}
function icalDate(time) {
  // Floating calendar times have explicit application timezone Asia/Seoul.
  if(time.isDate || time.zone===ICAL.Timezone.localTimezone || time.zone?.tzid==='Asia/Seoul') {
    const local=`${String(time.year).padStart(4,'0')}-${String(time.month).padStart(2,'0')}-${String(time.day).padStart(2,'0')}T${String(time.hour||0).padStart(2,'0')}:${String(time.minute||0).padStart(2,'0')}:${String(time.second||0).padStart(2,'0')}+09:00`;
    return new Date(local).toISOString();
  }return time.toJSDate().toISOString();
}
export function parseCalendar(text,now=new Date()) {
  if(typeof text!=='string'||Buffer.byteLength(text)>2097152) throw new AppError(422,'일정 파일은 2MB 이하만 지원합니다.');
  let component;try{component=new ICAL.Component(ICAL.parse(text));}catch{throw new AppError(422,'유효한 ICS 일정 파일이 아닙니다.');}
  if(component.name!=='vcalendar') throw new AppError(422,'VCALENDAR 형식이 필요합니다.');
  const events=[];
  if(component.getAllSubcomponents('vevent').length>2000)throw new AppError(422,'일정이 너무 많습니다.');
  for(const comp of component.getAllSubcomponents('vevent')) {
    const event=new ICAL.Event(comp),start=event.startDate;
    if(!event.uid||!start)continue;
    if(event.isRecurring()) throw new AppError(422,'반복 일정은 현재 지원하지 않습니다. 개별 과제·강의 기한을 내보내 주세요.');
    const summary=event.summary||'제목 없는 일정';
    const courseMatch=summary.match(/^\[([^\]]+)\]/);
    const category=String(comp.getFirstPropertyValue('categories')||'');
    const kind=/강의|lecture|vod|동영상/i.test(`${category} ${summary}`)?'lecture':'assignment';
    let due=event.endDate||start;
    let dueAt=icalDate(due);
    if(start.isDate)dueAt=new Date(new Date(dueAt).getTime()+(event.endDate?-1000:86400000-1000)).toISOString();
    // Calendar exports do not prove completion. STATUS is only used for cancellation.
    events.push({id:hash(event.uid),kind,title:summary,course:courseMatch?.[1]||'캘린더 일정',dueAt,sourceStatus:event.component.getFirstPropertyValue('status')==='CANCELLED'?'cancelled':'unknown',url:event.component.getFirstPropertyValue('url')||null});
  }
  return normalizeEvents(events);
}
export function demoEvents(now=new Date()) {
  const today=kstParts(now).date;
  const due=(days,time='23:59')=>new Date(new Date(`${today}T${time}:00+09:00`).getTime()+days*86400000).toISOString();
  return normalizeEvents([
    {id:'d1',kind:'assignment',title:'이진 탐색 트리 구현 및 분석',course:'자료구조',dueAt:due(0),sourceStatus:'pending'},
    {id:'d2',kind:'assignment',title:'프로세스 스케줄링 보고서',course:'운영체제',dueAt:due(1),sourceStatus:'pending'},
    {id:'d3',kind:'lecture',title:'6주차 · 정규화와 함수 종속성',course:'데이터베이스',dueAt:due(2),sourceStatus:'pending'},
    {id:'d4',kind:'assignment',title:'REST API 설계 실습',course:'웹프로그래밍',dueAt:due(3),sourceStatus:'pending'},
    {id:'d5',kind:'lecture',title:'6주차 · 이산확률분포',course:'확률과 통계',dueAt:due(4),sourceStatus:'unknown'},
    {id:'d6',kind:'lecture',title:'5주차 · 스택과 큐',course:'자료구조',dueAt:due(0),sourceStatus:'completed'},
    {id:'d7',kind:'assignment',title:'SQL 조회문 작성',course:'데이터베이스',dueAt:due(5),sourceStatus:'submitted'}
  ]);
}
