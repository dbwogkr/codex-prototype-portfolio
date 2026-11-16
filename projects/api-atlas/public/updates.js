globalThis.AtlasUpdates = (() => {
  'use strict';
  const {apis} = API_ATLAS;
  const {escape:esc,checks,ids,estimate} = AtlasCore;
  const $ = id => document.getElementById(id);
  const STORAGE = 'api-atlas:document-checks:v2';
  let records = {};
  try { records = checks(JSON.parse(localStorage.getItem(STORAGE) || '{}'),apis); } catch {}
  const pending = new Set();
  let running = false, stopped = false, done = 0, total = 0;
  let batchController;
  const time = value => new Date(value).toLocaleString('ko-KR',{month:'2-digit',day:'2-digit',hour:'2-digit',minute:'2-digit',hour12:false,timeZone:'Asia/Seoul'});
  function label(id) {
    if (pending.has(id)) return '공식 페이지 조회 중';
    const item = records[id];
    return !item ? '출처 조회 전' : item.status === 'error' ? '출처 확인 실패' : item.changed ? '문서 변경 · 재확인' : '출처 응답 확인';
  }
  function resultHTML(id) {
    const item = records[id];
    if (pending.has(id)) return '<p class="check-status">공식 페이지를 조회하는 중입니다…</p>';
    if (!item) return '<p class="check-status">아직 조회하지 않았습니다. 공식 페이지의 응답과 문서 내용을 확인할 수 있어요.</p>';
    return `<div class="check-result ${item.status === 'error' ? 'failure' : item.changed ? 'changed' : 'success'}"><strong>${esc(label(id))}</strong><span>${esc(time(item.checkedAt))} KST</span><p>${esc(item.message)}</p>${item.excerpt ? `<blockquote>${esc(item.excerpt)}…</blockquote><small>공식 페이지의 짧은 발췌입니다. 전체 요금·조건은 공식 링크에서 확인하세요.</small>` : ''}</div>`;
  }
  function selection() {
    const scope = $('checkScope').value;
    let favorites = [];
    try { favorites = ids(JSON.parse(localStorage.getItem('api-atlas:favorites:v1') || '[]'),apis); } catch {}
    return apis.filter(api => scope === 'all' || scope === 'lowcost' && api.lowCost || scope === 'favorites' && favorites.includes(api.id));
  }
  function renderList() {
    const focused = document.activeElement?.closest('#checkList [data-check]')?.dataset.check;
    const list = selection();
    $('checkList').innerHTML = list.length ? list.map(api => `<article class="check-row"><div class="check-row-heading"><div><strong>${esc(api.name)}</strong><small>요약 정리 ${api.checked} · ${api.hasFree ? '무료 이용 가능' : '유료 종량제'}</small></div><div><a class="source-link" href="${esc(api.source)}" target="_blank" rel="noopener noreferrer">공식 페이지 ↗</a><button class="button" data-check="${api.id}" ${pending.has(api.id) || running ? 'disabled' : ''}>출처 조회</button></div></div><div data-check-result="${api.id}">${resultHTML(api.id)}</div></article>`).join('') : '<div class="empty-state"><h3>확인할 API가 없어요.</h3><p>즐겨찾기에 API를 저장하거나 전체 목록을 선택해 주세요.</p></div>';
    $('checkAll').disabled = running || list.length === 0;
    $('checkScope').disabled = running;
    $('stopChecks').hidden = !running;
    if (focused) $('checkList').querySelector(`[data-check="${focused}"]`)?.focus();
  }
  function redraw() {
    renderList();
    document.querySelectorAll('#detailDialog [data-check-result]').forEach(node => { node.innerHTML = resultHTML(node.dataset.checkResult); });
    document.querySelectorAll('#detailDialog [data-check]').forEach(button => { button.disabled = pending.has(button.dataset.check); });
    window.dispatchEvent(new Event('atlas:checked'));
  }
  async function check(id, signal) {
    if (pending.has(id) || !apis.some(api => api.id === id)) return;
    pending.add(id); redraw();
    const controller = new AbortController();
    const abort = () => controller.abort();
    signal?.addEventListener('abort',abort,{once:true});
    if (signal?.aborted) controller.abort();
    const timeout = setTimeout(abort,18000);
    try {
      const response = await fetch('/api/conditions/'+id,{signal:controller.signal,credentials:'same-origin',redirect:'error',headers:{Accept:'application/json'}});
      if (!response.ok) throw new Error('HTTP '+response.status);
      const parsed = await response.json();
      const clean = checks({[id]:parsed},apis)[id];
      if (!clean) throw new Error('format');
      const previous = records[id];
      clean.changed = clean.status === 'ok' && !!previous?.hash && previous.hash !== clean.hash;
      if (clean.changed) clean.message = '지난 조회와 문서 내용이 다릅니다. 요금·조건이 바뀌었는지는 공식 페이지에서 확인하세요.';
      else if (clean.status === 'ok' && previous?.hash) clean.message = '지난 조회와 문서 내용이 같습니다. 페이지 응답 확인이 무료 이용이나 운영 상태를 보장하지는 않습니다.';
      else if (clean.status === 'ok') clean.message = '첫 조회를 기록했습니다. 다음 조회부터 이 문서와 비교합니다.';
      if (parsed.cached) clean.message += ' 최대 15분 캐시 결과입니다.';
      if (clean.status === 'error' && previous?.hash) clean.hash = previous.hash;
      records[id] = clean;
    } catch (error) {
      if (signal?.aborted) return;
      records[id] = {status:'error',checkedAt:new Date().toISOString(),hash:records[id]?.hash || '',changed:false,excerpt:'',message: error.name === 'AbortError' ? '응답 시간 초과. 공식 페이지에서 직접 확인하세요.' : /^HTTP \d+$/.test(error.message) ? `${error.message} · 잠시 후 다시 조회하거나 공식 페이지를 열어 주세요.` : '출처 조회에 실패했습니다. 로그인 상태와 네트워크를 확인하거나 공식 페이지를 열어 주세요.'};
    } finally {
      clearTimeout(timeout); signal?.removeEventListener('abort',abort); pending.delete(id);
      try { localStorage.setItem(STORAGE,JSON.stringify(records)); } catch {}
      redraw();
    }
  }
  async function batch() {
    if (running) return;
    const list = selection();
    if (!list.length) return;
    running = true; stopped = false; done = 0; total = list.length;
    batchController = new AbortController();
    let next = 0;
    renderList();
    const progress = () => { $('checkProgress').textContent = `공식 출처 확인 ${done}/${total} · 한 번에 최대 2개씩 조회합니다.`; };
    progress();
    const work = async () => {
      while (!stopped && next < list.length) {
        const api = list[next++];
        await check(api.id,batchController.signal);
        if (!stopped) { done++; progress(); }
      }
    };
    await Promise.all([work(),work()]);
    running = false;
    const success = list.filter(api => records[api.id]?.status === 'ok').length;
    $('checkProgress').textContent = stopped ? `${done}/${total}개 확인 후 중지했습니다.` : `${total}개 조회 완료 · 문서 응답 확인 ${success}개. 자동 확인 실패 항목은 공식 링크에서 직접 확인하세요.`;
    renderList();
  }
  function calculate() {
    const values = [$('inputTokens').value,$('outputTokens').value,$('audioMinutes').value];
    const invalid = values.some(value => value.trim() === '' || !Number.isFinite(Number(value)) || Number(value) < 0 || Number(value) > 1000000);
    $('calculatorError').hidden = !invalid;
    if (invalid) { $('calculatorResults').innerHTML = ''; return; }
    const format = cost => cost > 0 && cost < .0001 ? '$0.0001 미만' : new Intl.NumberFormat('en-US',{style:'currency',currency:'USD',minimumFractionDigits:2,maximumFractionDigits:4}).format(cost);
    const eligible = apis.filter(api => ['tokens','minute'].includes(api.pricing?.kind));
    $('calculatorResults').innerHTML = eligible.map(api => {
      const cost = estimate(api.pricing,...values);
      return `<article class="cost-result"><div><strong>${esc(api.name)}</strong><small>${api.pricing.model ? esc(api.pricing.model) : '오디오 전사'} · ${api.pricing.kind === 'tokens' ? '토큰' : '분'} 단위</small></div><div><strong>${format(cost)}</strong><small>${esc(api.pricing.label)}</small></div><a href="${esc(api.source)}" target="_blank" rel="noopener noreferrer" aria-label="${esc(api.name)} 공식 요금">요금표 ↗</a></article>`;
    }).join('');
  }
  function openDialog(id) { window.dispatchEvent(new CustomEvent('atlas:dialog',{detail:id})); }
  $('openUpdates').addEventListener('click',()=>{renderList();openDialog('updatesDialog');});
  $('bannerUpdates').addEventListener('click',()=>{renderList();openDialog('updatesDialog');});
  $('checkScope').addEventListener('change',renderList);
  $('checkAll').addEventListener('click',batch);
  $('stopChecks').addEventListener('click',()=>{stopped=true;batchController?.abort();});
  $('openCalculator').addEventListener('click',()=>{calculate();openDialog('calculatorDialog');});
  ['inputTokens','outputTokens','audioMinutes'].forEach(id=>$(id).addEventListener('input',calculate));
  document.addEventListener('click',event=>{
    const button = event.target.closest('button');
    if (button?.dataset.check && !running) check(button.dataset.check);
    if (button?.hasAttribute('data-calculator')) { $('detailDialog').close();calculate();openDialog('calculatorDialog'); }
  });
  $('updatesDialog').addEventListener('close',()=>{stopped=true;batchController?.abort();});
  $('providerNotices').innerHTML = API_ATLAS.notices.map(notice=>`<p><strong>${esc(notice.name)}</strong> ${esc(notice.text)} <a href="${esc(notice.url)}" target="_blank" rel="noopener noreferrer">공식 안내 ↗</a></p>`).join('');
  window.addEventListener('storage',event=>{if(event.key === STORAGE || event.key === null){try{records=checks(JSON.parse(localStorage.getItem(STORAGE)||'{}'),apis);redraw();}catch{}}});
  return {label,resultHTML};
})();
