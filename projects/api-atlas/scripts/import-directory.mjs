import {readFile,writeFile,mkdir} from 'node:fs/promises';
import {resolve,dirname} from 'node:path';
import {createHash} from 'node:crypto';
import vm from 'node:vm';

const root=resolve(import.meta.dirname,'..');
const sourceDir=resolve(process.argv[2] || resolve(root,'../catalog-import'));
const retrieved='2026-10-11';
const plain=value=>String(value||'').replace(/<[^>]*>/g,' ').replace(/\[([^\]]+)\]\([^)]+\)/g,'$1').replace(/&amp;/g,'&').replace(/&[^;]+;/g,' ').replace(/\s+/g,' ').trim();
const safe=value=>{try {const u=new URL(value); if(!['http:','https:'].includes(u.protocol)||u.username||u.password||u.port||!u.hostname.includes('.')||/\.(local|localhost|internal)$/.test(u.hostname)||/^\d+\./.test(u.hostname))return ''; for(const key of [...u.searchParams.keys()])if(/^(key|api_?key|token|access_token|utm_.*)$/i.test(key))u.searchParams.delete(key);return u.href;}catch{return '';}};
const hash=value=>createHash('sha256').update(value).digest('hex').slice(0,18);
const groups={
 'AI':['machine_learning','Machine Learning','Text Analysis','text'],
 '개발·인프라':['cloud','developer_tools','hosting','backend','storage','monitoring','tools','Development','Programming','Cloud Storage & File Sharing','Continuous Integration','Open Source Projects','Test Data','URL Shorteners'],
 '검색':['search'],
 '지도·날씨':['location','Geocoding','Weather'],
 '커뮤니케이션':['messaging','telecom','email','Email','Phone'],
 '금융·데이터':['financial','analytics','Finance','Cryptocurrency','Currency Exchange','Blockchain'],
 '결제·상거래':['payment','ecommerce','Shopping'],
 '보안·인증':['security','Anti-Malware','Authentication & Authorization','Data Validation','Security'],
 '공공·교육':['open_data','education','Government','Open Data','Education','Science & Math','Patent'],
 '문화·콘텐츠':['media','entertainment','Animals','Anime','Art & Design','Books','Dictionaries','Entertainment','Food & Drink','Music','News','Photography','Video'],
 '게임·스포츠':['Games & Comics','Sports & Fitness'],
 '건강·환경':['Health','Environment'],
 '교통·물류':['transport','Transportation','Vehicle','Tracking','iot'],
 '업무·소셜':['collaboration','enterprise','marketing','social','customer_relation','forms','support','time_management','project_management','Business','Calendar','Documents & Productivity','Events','Jobs','Personality','Social']
};
const group=keys=>Object.entries(groups).find(([,values])=>keys.some(k=>values.includes(k)))?.[0]||'기타';
const unknown={kind:'unknown',label:'금액 미확인 · 공식 요금표 확인 필요',currency:null,monthlyMinimum:null,freeSummary:'',note:'목록 수록은 현재 이용 가능 여부나 무료 이용을 보장하지 않습니다. 제공자의 적용 요금과 이용 조건을 확인하세요.',source:'',checked:null};
let seed=[];
try {
 const guru=JSON.parse(await readFile(resolve(sourceDir,'apis-guru.json'),'utf8'));
 for(const [key,record] of Object.entries(guru)) {
  const version=record.versions[record.preferred]||Object.values(record.versions)[0];
  if(!version?.info)continue;
  const info=version.info,categories=Array.isArray(info['x-apisguru-categories'])?info['x-apisguru-categories']:[info['x-apisguru-categories']].filter(Boolean);
  const spec=safe(version.swaggerUrl),origin=(info['x-origin']||[]).map(x=>safe(x.url)).find(Boolean)||'';
  const docs=safe(info.contact?.url)||safe(info.termsOfService)||origin||spec;
  if(!docs)continue;
  seed.push({id:'guru-'+hash(key),name:plain(info.title||key).slice(0,130),provider:info['x-providerName']||key.split(':')[0],category:group(categories),sourceCategory:categories.join(' · '),description:plain(info.description||info.title||key).slice(0,280),docs,auth:'unknown',origin:'apis.guru',originUrl:'https://apis.guru/',sourceUpdated:version.updated?.slice(0,10)||'',version:record.preferred,versions:Object.keys(record.versions).length,spec,sourceKey:key,pricing:{...unknown}});
 }
 const markdown=await readFile(resolve(sourceDir,'public-apis.md'),'utf8');
 let category='';
 for(const line of markdown.split(/\r?\n/)) {
  if(line.startsWith('### '))category=line.slice(4);
  if(!line.startsWith('| ['))continue;
  const fields=line.trim().replace(/^\||\|$/g,'').split('|').map(x=>x.trim());
  if(fields.length!==5||!['Yes','No'].includes(fields[3]))continue;
  const match=fields[0].match(/^\[([^\]]+)\]\((https?:\/\/[^)]+)\)/);if(!match)continue;
  const docs=safe(match[2]);if(!docs)continue;
  seed.push({id:'public-'+hash(docs+'|'+match[1]),name:plain(match[1]),provider:new URL(docs).hostname.replace(/^www\./,''),category:group([category]),sourceCategory:category,description:plain(fields[1]).slice(0,280),docs,auth:fields[2].replaceAll('`','')==='No'?'none':/OAuth/i.test(fields[2])?'oauth':'key',origin:'public-apis',originUrl:'https://github.com/public-apis/public-apis',sourceUpdated:'',version:'',versions:1,spec:'',sourceKey:'',communityFree:true,pricing:{...unknown,note:'커뮤니티의 무료 API 목록에 수록된 항목입니다. 현재 무료 한도·상업 이용·과금 조건은 공식 문서에서 재확인해야 합니다.'}});
 }
 await mkdir(resolve(root,'data'),{recursive:true});
 await writeFile(resolve(root,'data/directory-seed.json'),JSON.stringify({retrieved,records:seed})+'\n');
 const license=await readFile(resolve(sourceDir,'public-apis-LICENSE.txt'),'utf8');
 await writeFile(resolve(root,'public/catalog-sources.txt'),`API Atlas directory sources\nRetrieved ${retrieved}\n\nAPIs.guru: https://apis.guru/\nDirectory endpoint: https://api.apis.guru/v2/list.json\nProject: https://github.com/APIs-guru/openapi-directory\nAuthor-contributed definitions: CC0 1.0. Other definitions retain their original terms. Only discovery metadata is included here.\n\npublic-apis: https://github.com/public-apis/public-apis\nREADME snapshot: https://raw.githubusercontent.com/public-apis/public-apis/master/README.md\n${license}\nAPI provider terms are independent of directory licenses. Pricing summaries link to the official provider sources.\n`);
} catch(error) {
 if(error.code!=='ENOENT')throw error;
 seed=JSON.parse(await readFile(resolve(root,'data/directory-seed.json'),'utf8')).records;
}
const context=vm.createContext({});
for(const name of ['catalog.js','catalog-extra.js'])vm.runInContext(await readFile(resolve(root,'public',name),'utf8'),context);
const categoryMap={ai:'AI',weather:'지도·날씨',public:'공공·교육',dev:'개발·인프라',content:'문화·콘텐츠'};
const starter=context.API_ATLAS.apis.map(api=>({id:'curated-'+api.id,name:api.name,provider:api.provider,category:categoryMap[api.category]||'기타',description:api.description,docs:api.docs,auth:api.auth==='none'?'none':'key',origin:'atlas',originUrl:api.source,starterId:api.id,pricing:{kind:api.hasFree?(api.pricing?'freemium':'free'):'usage',label:api.pricing?.label||'무료 이용 가능 · '+api.quota,currency:api.pricing?'USD':null,monthlyMinimum:api.pricing?.kind==='monthly'?api.pricing.monthly:null,freeSummary:api.hasFree?api.quota:'',note:api.condition+' '+(api.pricing?.note||''),source:api.source,checked:api.checked}}));
let verified=[];
try{verified=JSON.parse(await readFile(resolve(root,'data/verified-pricing.json'),'utf8'));}catch(error){if(error.code!=='ENOENT')throw error;}
verified=verified.map(item=>({...item,id:'verified-'+item.id,auth:item.auth||'unknown',origin:'atlas',originUrl:item.pricing.source}));
// Explicit service matches preserve starter links while preferring newer pricing.
const replacements={'open-meteo':'openmeteo-service',gemini:'google-gemini-api',groq:'groq-cloud',openweather:'openweather-onecall',tavily:'tavily-search-api','brave-search':'brave-search-api',weatherapi:'weatherapi-service',geoapify:'geoapify-platform',newsapi:'newsapi-service',alphavantage:'alpha-vantage-data',resend:'resend-transactional',openrouter:'openrouter-api','deepseek-flash':'deepseek-api'};
const replaced=new Set();
for(const old of starter){const fresh=verified.find(v=>v.id==='verified-'+replacements[old.starterId]);if(fresh){fresh.starterId=old.starterId;fresh.auth=old.auth;replaced.add(old.id);}}
// Merge exact API names or exact documentation URLs, not all services on a provider domain.
const canonical=value=>plain(value).toLowerCase().replace(/\b(rest|api|apis)\b/g,'').replace(/[^\p{L}\p{N}]/gu,'');
const links=new Set(),names=new Set(),records=[];
for(const record of [...verified,...starter.filter(r=>!replaced.has(r.id)),...seed]) {
 record.description=record.description||'제공자의 문서에서 기능과 이용 조건을 확인하세요.';
 const n=canonical(record.name),url=record.docs.replace(/\/$/,'').toLowerCase();
 if(record.origin==='apis.guru'&&verified.some(v=>canonical(v.name)===n&&(v.hosts||[]).some(h=>h===record.provider||h.endsWith('.'+record.provider))))continue;
 const sameName=names.has(n+'|'+new URL(record.docs).hostname.replace(/^(www|docs|developer|developers|api|platform)\./,''));
 // Cloud providers reuse one contact URL for many distinct services: only use it for non-Guru rows.
 if(sameName || (record.origin!=='apis.guru' && links.has(url+'|'+n)))continue;
 names.add(n+'|'+new URL(record.docs).hostname.replace(/^(www|docs|developer|developers|api|platform)\./,'')); links.add(url+'|'+n);records.push(record);
}
async function optionalJSON(name,fallback){try{return JSON.parse(await readFile(resolve(root,'data',name),'utf8'));}catch(error){if(error.code==='ENOENT')return fallback;throw error;}}
const translations=await optionalJSON('description-ko.json',{});
const reviews=await optionalJSON('pricing-reviews.json',{rules:[]});
const audit=await optionalJSON('source-audit.json',{});
const byId=new Map(records.map(r=>[r.id,r]));
for(const rule of reviews.rules){
 if(!safe(rule.source))throw Error('Invalid pricing review source');
 for(const id of rule.ids){
  const r=byId.get(id);if(!r)throw Error('Unknown pricing review ID: '+id);
  if(r.pricing.checked)continue;
  const day=rule.checked||reviews.checked;
  const confirmed=rule.kind!=='unknown';
  r.pricing={kind:rule.kind,label:rule.label,currency:rule.currency??null,monthlyMinimum:rule.monthlyMinimum??null,freeSummary:rule.freeSummary||'',note:rule.note,source:rule.source,checked:confirmed&&rule.scope==='service-price'?day:null,policyChecked:confirmed&&rule.scope==='provider-policy'?day:null,reviewed:day,scope:rule.scope,evidence:rule.evidence||''};
 }
}
for(const r of records){
 const ko=translations[r.id];
 if(ko&&ko.original===r.description){r.descriptionOriginal=r.description;r.description=ko.description;r.translation={method:ko.reviewed?'reviewed':'machine',language:'ko'};}
 if(audit[r.docs])r.priceAudit=audit[r.docs];
}
const priceVerified=records.filter(r=>r.pricing.checked).length,policyVerified=records.filter(r=>r.pricing.policyChecked).length;
const meta={retrieved,total:records.length,verified:priceVerified+policyVerified,priceVerified,policyVerified,reviewed:records.filter(r=>r.pricing.checked||r.pricing.reviewed).length,audited:records.filter(r=>r.priceAudit).length,auditURLs:Object.keys(audit).length,auditedAt:Object.values(audit)[0]?.attempted||'',translated:records.filter(r=>r.translation).length,categories:[...new Set(records.map(r=>r.category))].sort(),sourceCounts:{'apis.guru':seed.filter(r=>r.origin==='apis.guru').length,'public-apis':seed.filter(r=>r.origin==='public-apis').length},scope:'공개 디렉터리의 API 서비스·명세 항목과 공식 요금 조사 자료를 통합했습니다. 서비스 요금·조건 확인, 제공자 과금 정책 확인, 자동 문서 점검은 서로 다릅니다. 명세 버전과 중복을 정리했지만 세상 모든 API를 포함한 목록은 아닙니다.'};
await writeFile(resolve(root,'public/directory.json'),JSON.stringify({meta,records})+'\n');
console.log(JSON.stringify({total:meta.total,verified:meta.verified,categories:meta.categories.length,sourceCounts:meta.sourceCounts}));
