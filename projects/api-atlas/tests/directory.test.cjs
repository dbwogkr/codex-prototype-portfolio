const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const path=require('node:path');
const {test}=require('node:test');
const root=path.resolve(__dirname,'..');
const context=vm.createContext({URL});
vm.runInContext(fs.readFileSync(path.join(root,'public/directory-core.js'),'utf8'),context);
const C=context.DirectoryCore;
const data=JSON.parse(fs.readFileSync(path.join(root,'public/directory.json'),'utf8'));
const item=(id,currency,minimum,kind='subscription')=>({id,name:id,provider:'Example',category:'AI',auth:'key',pricing:{kind,currency,monthlyMinimum:minimum,label:'',checked:null,freeSummary:''}});
test('snapshot records have consistent counts, unique IDs and safe source links',()=>{
 assert(data.records.length>=4000);assert.equal(data.meta.total,data.records.length);
 assert.equal(new Set(data.records.map(r=>r.id)).size,data.records.length);
 assert.equal(data.meta.verified,data.records.filter(C.verified).length);
 assert.equal(data.meta.priceVerified,data.records.filter(r=>r.pricing.checked).length);
 assert.equal(data.meta.policyVerified,data.records.filter(r=>r.pricing.policyChecked).length);
 assert.equal(data.meta.categories.length,15);
 for(const r of data.records){
  assert(r.name&&r.provider&&r.description,r.id);assert(data.meta.categories.includes(r.category));
  assert(Object.hasOwn(C.kinds,r.pricing.kind),r.id);
  assert(C.safeURL(r.docs),r.id);
  if(C.verified(r)){assert.match(r.pricing.checked||r.pricing.policyChecked,/^2026-10-(08|11|12|13)$/);assert(C.safeURL(r.pricing.source),r.id);}
  else assert.equal(r.pricing.kind,'unknown',r.id);
  if(r.pricing.monthlyMinimum!=null)assert(Number.isFinite(r.pricing.monthlyMinimum)&&r.pricing.monthlyMinimum>=0,r.id);
 }
});
test('monthly sorting leaves non-USD and unpriced records behind known monthly fees',()=>{
 const records=[item('unknown','USD',null),item('cheap','USD',5),item('euro','EUR',1),item('expensive','USD',100),item('metered','USD',null,'usage')];
 assert.equal(C.monthly(records[0]),null);assert.equal(C.monthly(records[2]),null);
 assert.equal(C.filter(records,{sort:'priceAsc'})[0].id,'cheap');
 assert.equal(C.filter(records,{sort:'priceDesc'})[0].id,'expensive');
 assert.deepEqual(Array.from(C.filter(records,{band:'under10'}),r=>r.id),['cheap']);
 for(const [amount,band] of [[10,'under10'],[50,'under50'],[100,'under100'],[100.01,'above100']])assert.equal(C.filter([item('boundary','USD',amount)],{band}).length,1);
});
test('community-free listings stay unverified and do not enter free-price filters',()=>{
 const candidate=data.records.find(r=>r.communityFree&&r.pricing.kind==='unknown');assert(candidate);
 assert(!C.hasKind(candidate,'free'));assert(!C.hasKind(candidate,'freemium'));
 assert.equal(C.filter([candidate],{verified:true}).length,0);
 const actualFree=C.filter(data.records,{kind:'free'});assert(actualFree.length>0);
 assert(actualFree.every(C.verified));
});
test('all descriptions are Korean with original text retained for translations',()=>{
 assert.equal(data.meta.translated,data.records.filter(r=>r.translation).length);
 assert(data.meta.translated>=3950);
 for(const r of data.records){
  assert.match(r.description,/[가-힣]/,r.id);
  if(r.translation){assert(r.descriptionOriginal,r.id);assert(['reviewed','machine'].includes(r.translation.method));}
 }
 const translated=data.records.find(r=>r.translation);
 assert.equal(C.filter([translated],{q:translated.descriptionOriginal}).length,1);
});
test('provider policy and automatic document checks are distinct from service-price verification',()=>{
 const price={...item('price','USD',5),pricing:{...item('x','USD',5).pricing,checked:'2026-10-13'}};
 const policy={...item('policy',null,null,'usage'),pricing:{...item('x',null,null,'usage').pricing,policyChecked:'2026-10-13'}};
 const unknown={...item('unknown',null,null,'unknown'),priceAudit:{status:'pricing_link',attempted:'2026-10-13'}};
 assert.equal(C.filter([price,policy,unknown],{verified:true}).length,2);
 assert.deepEqual(Array.from(C.filter([price,policy,unknown],{review:'price'}),r=>r.id),['price']);
 assert.deepEqual(Array.from(C.filter([price,policy,unknown],{review:'policy'}),r=>r.id),['policy']);
 assert.deepEqual(Array.from(C.filter([price,policy,unknown],{review:'unresolved'}),r=>r.id),['unknown']);
 assert.equal(C.verified(unknown),false);assert.equal(C.monthly(policy),null);
 assert(C.reviewLabel(policy).includes('과금 정책'));
 assert(C.reviewLabel(unknown).includes('금액 미확인'));
});
test('every previously unverified listing has a dated document check without upgrading prices',()=>{
 const checked=data.records.filter(r=>r.priceAudit);
 assert.equal(data.meta.audited,checked.length);assert(checked.length>=3956);
 assert(data.records.filter(r=>!['2026-10-08','2026-10-11'].includes(r.pricing.checked)).every(r=>r.priceAudit));
 assert.equal(new Set(checked.map(r=>r.docs)).size,data.meta.auditURLs);
 for(const r of checked){
  assert.equal(r.priceAudit.attempted,'2026-10-13');
  assert(r.priceAudit.reason,r.id);
  if(!r.pricing.checked&&!r.pricing.policyChecked)assert.equal(r.pricing.kind,'unknown');
 }
 for(const r of data.records)assert(!/추가 확인 중|조사 중/.test(r.pricing.label),r.id);
});
test('queries combine words, category, price and saved constraints',()=>{
 const records=[item('Cloud Fast','USD',5),item('Cloud Slow','USD',100)];
 assert.equal(C.filter(records,{q:'cLoUd faST',category:'AI',band:'under10',saved:true},['Cloud Fast']).length,1);
 assert.equal(C.filter(records,{q:'cloud fast',saved:true},[]).length,0);
 assert.equal(C.filter(data.records,{q:'not-a-real-api-987654321'}).length,0);
});
test('pagination clamps invalid or stale page numbers',()=>{
 const records=Array.from({length:61},(_,i)=>i);
 assert.equal(C.page(records,99).current,3);assert.equal(C.page(records,99).items.length,1);
 assert.equal(C.page(records,-2).current,1);assert.equal(C.page([],5).pages,1);
});
test('CSV contains provenance and blocks spreadsheet formulas; rendering escapes HTML',()=>{
 const row={...item('=HYPERLINK("x")','USD',null),docs:'https://example.com',origin:'test'};
 const csv=C.csv([row]);assert(csv.startsWith('\uFEFF'));assert(csv.includes('"\'=HYPERLINK(""x"")"'));assert(csv.includes('가격 확인일'));assert(csv.includes('https://example.com'));
 assert.equal(C.esc('<img onerror="x">'),'&lt;img onerror=&quot;x&quot;&gt;');
 assert.equal(C.safeURL('javascript:alert(1)'),'');assert.equal(C.safeURL('https://user:secret@example.com'),'');
});
