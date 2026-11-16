(() => {
  'use strict';
  const $ = id => document.getElementById(id);
  const {escape:esc,costEstimate,costBand,costBands,csvCell} = AtlasCore;
  const plans = API_ATLAS.costPlans;
  const families = {ai:'AI 텍스트',audio:'음성 전사',search:'웹 검색',weather:'날씨',email:'이메일',news:'뉴스'};
  const inputs = {input:'budgetInput',output:'budgetOutput',requests:'budgetRequests',minutes:'budgetMinutes',emails:'budgetEmails'};
  const presets = {
    light:{input:1,output:.2,requests:1000,minutes:60,emails:3000},
    standard:{input:10,output:2,requests:10000,minutes:600,emails:50000},
    large:{input:100,output:20,requests:100000,minutes:6000,emails:200000}
  };
  let band = '', rows = [];
  const money = value => value > 0 && value < .0001 ? '$0.0001 미만' : new Intl.NumberFormat('en-US',{style:'currency',currency:'USD',minimumFractionDigits:2,maximumFractionDigits:4}).format(value);
  const statusName = result => result.status === 'limit' ? '포함 한도 초과' : result.status === 'expired' ? '단가 재확인' : result.status === 'quote' ? '별도 견적' : '입력 확인 필요';
  const options = () => ({freeCredits:$('budgetCredits').checked,advanced:$('budgetDepth').value === 'advanced'});
  const usage = () => Object.fromEntries(Object.entries(inputs).map(([key,id])=>[key,$(id).value]));
  function render() {
    const selectedFamily = $('budgetFamily').value;
    const result = plans.map(plan=>({plan,result:costEstimate(plan,usage(),options())}));
    const invalid = result.some(row=>row.result.status === 'invalid');
    $('budgetError').hidden = !invalid;
    const familyRows = selectedFamily ? result.filter(row=>row.plan.family === selectedFamily) : result;
    $('budgetBands').innerHTML = [{id:'',label:'전체'},...costBands,{id:'limit',label:'한도 초과'}].map(item=>{
      const count = invalid ? 0 : familyRows.filter(row=>!item.id || (item.id === 'limit' ? row.result.status === 'limit' : row.result.status !== 'limit' && costBand(row.result.amount) === item.id)).length;
      return `<button type="button" class="budget-band ${band===item.id ? 'active' : ''}" data-band="${item.id}" aria-pressed="${band===item.id}" ${invalid ? 'disabled' : ''}>${item.label}<span>${count}</span></button>`;
    }).join('');
    rows = familyRows.filter(row=>!band || (band === 'limit' ? row.result.status === 'limit' : row.result.status !== 'limit' && costBand(row.result.amount) === band));
    rows.sort((a,b)=> (a.result.amount ?? Infinity) - (b.result.amount ?? Infinity));
    $('budgetExport').disabled = invalid || rows.length === 0;
    $('budgetCount').textContent = invalid ? '사용량을 확인해 주세요.' : `${rows.length}개 플랜·모델 · 예상 비용 낮은 순`;
    if (invalid) { $('budgetResults').innerHTML = ''; return; }
    $('budgetResults').innerHTML = rows.length ? rows.map(({plan,result})=>`<article class="budget-result"><div class="budget-result-head"><div><span class="budget-family">${esc(families[plan.family])} · ${plan.kind==='monthly' ? '월정액' : plan.kind==='quote' ? '맞춤 계약' : '종량제'}</span><h3>${esc(plan.name)}</h3><p>${esc(plan.label)}</p></div><div class="budget-amount ${result.status==='ok' ? '' : 'unpriced'}"><strong>${result.status==='ok' ? money(result.amount) : statusName(result)}</strong><small>${result.status==='ok' ? '/ 월 예상' : '금액 미산정'}</small></div></div><p class="budget-formula">${esc(result.formula)}</p><p class="budget-plan-note">${esc(plan.note)}</p><div class="budget-source"><span>공식 요금 확인 · ${plan.checked}${plan.validUntil ? ' · 적용 '+plan.validUntil+'까지' : ''}</span><a href="${esc(plan.source)}" target="_blank" rel="noopener noreferrer" aria-label="${esc(plan.name)} 공식 요금표">공식 요금표 ↗</a></div></article>`).join('') : '<div class="empty-state"><h3>이 가격대의 플랜이 없어요.</h3><p>가격대·분야를 변경하거나 사용량을 조절해 보세요.</p><button class="button" id="resetBudgetFilters">필터 초기화</button></div>';
  }
  function preset(name) {
    for (const [key,id] of Object.entries(inputs)) $(id).value = presets[name][key];
    $('budgetPreset').value = name;
    render();
  }
  function open(family = '', nextBand = '') {
    $('budgetFamily').value = Object.hasOwn(families,family) ? family : '';
    band = costBands.some(item=>item.id===nextBand) ? nextBand : '';
    render();
    window.dispatchEvent(new CustomEvent('atlas:dialog',{detail:'budgetDialog'}));
  }
  ['openBudget','headerBudget','bannerBudget'].forEach(id=>$(id).addEventListener('click',()=>open()));
  $('budgetPreset').addEventListener('change',event=>{if(presets[event.target.value])preset(event.target.value);});
  Object.values(inputs).forEach(id=>$(id).addEventListener('input',()=>{$('budgetPreset').value='custom';render();}));
  ['budgetFamily','budgetCredits','budgetDepth'].forEach(id=>$(id).addEventListener('change',render));
  $('budgetBands').addEventListener('click',event=>{const button=event.target.closest('[data-band]');if(button){band=button.dataset.band;render();}});
  document.addEventListener('click',event=>{
    const button=event.target.closest('button');
    if(button?.hasAttribute('data-budget-open'))open();
    if(button?.hasAttribute('data-budget-band'))open('',button.dataset.budgetBand);
    if(button?.id==='resetBudgetFilters'){$('budgetFamily').value='';band='';render();}
    if(button?.hasAttribute('data-pricing')){$('detailDialog').close();open(button.dataset.pricing || '');}
  });
  $('budgetExport').addEventListener('click',()=>{
    const data = [['플랜·모델','분야','요금 방식','기본 단가 USD','월 예상 비용 USD','상태','계산식','입력 1M토큰','출력 1M토큰','월 요청','월 오디오 분','월 이메일','무료 크레딧 차감','Tavily 깊이','요금 조건','공식 출처','확인일']];
    const current = usage();
    for(const {plan,result} of rows)data.push([plan.name,families[plan.family],plan.kind,plan.label,result.amount ?? '',result.status==='ok' ? '산정' : statusName(result),result.formula,current.input,current.output,current.requests,current.minutes,current.emails,options().freeCredits ? '예' : '아니요',options().advanced ? 'Advanced' : 'Basic',plan.note,plan.source,plan.checked]);
    const csv='\uFEFF'+data.map(row=>row.map(csvCell).join(',')).join('\r\n');
    const url=URL.createObjectURL(new Blob([csv],{type:'text/csv;charset=utf-8'}));
    const link=document.createElement('a');link.href=url;link.download='api-atlas-costs-2026-10-08.csv';document.body.append(link);link.click();link.remove();setTimeout(()=>URL.revokeObjectURL(url),1000);
  });
  window.addEventListener('atlas:budget',event=>{
    const detail=event.detail;
    if(!detail || typeof detail!=='object')return;
    if(detail.usage){
      if(costEstimate(plans[0],detail.usage,options()).status==='invalid')return;
      for(const [key,id] of Object.entries(inputs))$(id).value=detail.usage[key];
      $('budgetPreset').value='custom';
    }
    open(detail.family);
  });
  preset('light');
})();
