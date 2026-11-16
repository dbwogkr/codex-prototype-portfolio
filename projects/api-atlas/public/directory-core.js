globalThis.DirectoryCore = (() => {
  'use strict';
  const kinds={free:'무료 제공',freemium:'무료 한도',usage:'종량제',subscription:'월정액',quote:'견적 문의',unknown:'금액 미확인'};
  const reviewLevel=r=>r.pricing.checked?'price':r.pricing.policyChecked?'policy':'unresolved';
  const verified=r=>!!(r.pricing.checked||r.pricing.policyChecked);
  const reviewLabel=r=>r.pricing.checked?'요금·조건 확인 · '+r.pricing.checked:r.pricing.policyChecked?'과금 정책 확인 · '+r.pricing.policyChecked:r.pricing.reviewed?'문서 검토 · 금액 미확인 · '+r.pricing.reviewed:r.priceAudit?'문서 점검 · 금액 미확인 · '+r.priceAudit.attempted:'디렉터리 수록 · 요금 미확인';
  const esc=value=>String(value??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
  function safeURL(value) {try {const u=new URL(value);return ['http:','https:'].includes(u.protocol)&&!u.username&&!u.password?u.href:'';}catch{return '';}}
  const monthly=r=>r.pricing.currency==='USD'&&Number.isFinite(r.pricing.monthlyMinimum)&&r.pricing.monthlyMinimum>=0?r.pricing.monthlyMinimum:null;
  function hasKind(r,kind) {
    const p=r.pricing;
    if(!kind)return true;
    if(kind==='free')return p.kind==='free';
    if(kind==='freemium')return p.kind==='freemium'||!!p.freeSummary&&p.kind!=='free';
    if(kind==='subscription')return monthly(r)!==null||p.kind==='subscription';
    if(kind==='usage')return p.kind==='usage'||(p.kind==='freemium'&&monthly(r)===null&&p.currency!==null&&/종량|입력|출력|\/회|\/분|\/1,000|\/100만/.test(p.label));
    return p.kind===kind;
  }
  function filter(records,state,favorites=[]) {
    const words=String(state.q||'').toLocaleLowerCase().trim().split(/\s+/).filter(Boolean);
    const list=records.filter(r=>{
      const searchable=[r.name,r.provider,r.category,r.sourceCategory,r.description,r.descriptionOriginal,r.pricing.label].join(' ').toLocaleLowerCase();
      if(!words.every(w=>searchable.includes(w))||!hasKind(r,state.kind)||state.category&&r.category!==state.category||state.verified&&!verified(r)||state.saved&&!favorites.includes(r.id)||state.auth&&r.auth!==state.auth)return false;
      if(state.review&&state.review!=='unavailable'&&reviewLevel(r)!==state.review)return false;
      if(state.review==='unavailable'&&(verified(r)||!['blocked','unavailable','unsupported'].includes(r.priceAudit?.status)))return false;
      if(!state.band)return true;
      const n=monthly(r);if(n===null)return false;
      return state.band==='under10'?n>0&&n<=10:state.band==='under50'?n>10&&n<=50:state.band==='under100'?n>50&&n<=100:state.band==='above100'?n>100:false;
    });
    return list.sort((a,b)=>{
      if(['priceAsc','priceDesc'].includes(state.sort)) {
        const av=monthly(a),bv=monthly(b);
        if(av===null&&bv!==null)return 1;if(bv===null&&av!==null)return -1;
        if(av!==null&&bv!==null&&av!==bv)return (av-bv)*(state.sort==='priceDesc'?-1:1);
      } else if(state.sort!=='name') {
        const rank=r=>r.pricing.checked?3:r.pricing.policyChecked?2:r.pricing.reviewed?1:0;
        const difference=rank(b)-rank(a);
        if(difference)return difference;
      }
      return a.name.localeCompare(b.name,'ko');
    });
  }
  function page(list,number,size=30) {const pages=Math.max(1,Math.ceil(list.length/size));const current=Math.min(pages,Math.max(1,Number.isInteger(number)?number:1));return {items:list.slice((current-1)*size,current*size),current,pages,total:list.length};}
  const csvCell=value=>'"'+(/^[\s]*[=+@-]/.test(String(value??''))?"'":'')+String(value??'').replaceAll('"','""')+'"';
  function csv(records) {return '\uFEFF'+[['API','제공자','분야','한국어 설명','요금 유형','대표 단가와 단위','대표 플랜 월 기본료 USD','무료 한도','적용 조건','가격 확인일','과금 정책 확인일','공식 문서 검토일','요금 출처','문서','목록 출처','문서 점검일','점검 결과','원문 설명'],...records.map(r=>[r.name,r.provider,r.category,r.description,kinds[r.pricing.kind],r.pricing.label,monthly(r)??'',r.pricing.freeSummary,r.pricing.note,r.pricing.checked||'미확인',r.pricing.policyChecked||'',r.pricing.reviewed||'',r.pricing.source,r.docs,r.origin,r.priceAudit?.attempted||'',r.priceAudit?.reason||'',r.descriptionOriginal||''])].map(row=>row.map(csvCell).join(',')).join('\r\n');}
  return {kinds,esc,safeURL,monthly,hasKind,filter,page,csv,reviewLevel,reviewLabel,verified};
})();
