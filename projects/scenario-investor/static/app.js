'use strict';

const $ = (selector) => document.querySelector(selector);
const assetIds = ['bonds', 'gold', 'crypto', 'stocks'];
const assetNames = {bonds: '채권', gold: '금', crypto: '코인', stocks: '주식', cash: '현금 대기'};
const symbols = {bonds: 'IEF', gold: 'GLD', crypto: 'BTC', stocks: 'SPY', cash: 'KRW'};
const assetGlyphs = {
  bonds: '<path d="M5 21V5h10v16M15 10h4v11M3 21h18M8 8h4M8 12h4M8 16h4"/>',
  gold: '<path d="m3 18 3-8h12l3 8H3ZM6 10l3-5h6l3 5M7 18l2-8M17 18l-2-8"/>',
  crypto: '<circle cx="12" cy="12" r="9"/><path d="M9 6v12M12 6v2M12 16v2M9 8h4a2 2 0 0 1 0 4H9m0 0h5a2 2 0 0 1 0 4H9"/>',
  stocks: '<path d="M4 20V13M9 20v-8M14 20v-4M19 20V7M3 8l6-4 5 4 6-5M16 3h4v4"/>'
};
const assetIcon = asset => `<svg viewBox="0 0 24 24" aria-hidden="true">${assetGlyphs[asset] || ''}</svg>`;
const scenarioGlyphs = {
  soft_landing: '<circle cx="17" cy="13" r="6" fill="#f5d771"/><path d="M17 3v2m0 16v2M7 13H5m24 0h-2M9 5l2 2m14-2-2 2"/><path d="M4 26h21a4 4 0 0 0 0-8 6 6 0 0 0-11-1 5 5 0 0 0-10 9Z" fill="#f9fcf1"/>',
  recession: '<path d="M5 19h22a5 5 0 0 0-3-9 7 7 0 0 0-13-1 5 5 0 0 0-6 10Z" fill="#d2e1eb"/><path d="m9 23-2 5m10-5-2 5m10-5-2 5"/>',
  inflation: '<path d="M18 3c0 7-8 10-8 16 0 6 4 10 9 10 6 0 10-5 10-11 0-5-3-9-6-12 1 6-2 8-5 9 1-5-1-8 0-12Z" fill="#efbb92"/><path d="M18 18c-4 4-4 9 1 10 5-1 5-6 2-9-1 3-2 3-3-1Z" fill="#ffeeb2"/>',
  liquidity_boom: '<path d="m16 3 3 9 10 3-10 3-3 10-3-10-10-3 10-3Z" fill="#f5d771"/><path d="M26 25v5m-2-2h5M5 4v5M3 7h5"/>',
  liquidity_crisis: '<path d="M8 3h18l-8 11h10L12 30l3-12H6Z" fill="#e6bab1"/>',
  growth: '<path d="M17 29V14m0 3C6 17 3 10 4 5c10-1 14 4 13 12Zm0-4c0-8 5-12 13-10 0 8-5 12-13 10Z" fill="#b8dca9"/><path d="M8 29h18"/>'
};
const scenarioIcon = id => `<svg viewBox="0 0 34 34" aria-hidden="true">${scenarioGlyphs[id] || ''}</svg>`;
const state = {scenarios: [], defaults: [], selected: 'soft_landing', market: null, result: null,
  analysisMode: 'robust',
  input: null, dirty: false, busy: false, calculating: false, connecting: false, setupToken: null,
  revision: 0, expireTimer: null};
const clone = (value) => JSON.parse(JSON.stringify(value));
const escapeHtml = (value) => String(value).replace(/[&<>"']/g, (char) =>
  ({'&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;'}[char]));
const percent = (value) => `${value > 0 ? '+' : ''}${value.toFixed(1)}%`;
const won = (value) => `${Math.round(value).toLocaleString('ko-KR')}원`;
const signClass = (value) => value > 0 ? 'positive' : value < 0 ? 'negative' : 'neutral';
const timeLabel = (value) => {
  if (!value) return '시각 미제공';
  const date = new Date(value);
  return Number.isNaN(date.getTime()) ? '시각 확인 불가' :
    date.toLocaleString('ko-KR', {timeZone: 'Asia/Seoul', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit'});
};

function status(message, error = false) {
  $('#globalStatus').textContent = message;
  $('#globalStatus').classList.toggle('error', error);
  updateMission();
}

function updateMission() {
  const stage = state.busy || state.connecting || !state.market ? 0 : state.calculating ? 2 : state.dirty || !state.result ? 1 : 3;
  document.querySelectorAll('[data-stage]').forEach(item => {
    const index = Number(item.dataset.stage);
    item.classList.toggle('done', index < stage);
    item.classList.toggle('current', index === stage);
    if (index === stage) item.querySelector('a').setAttribute('aria-current', 'step');
    else item.querySelector('a').removeAttribute('aria-current');
  });
  $('#missionStatus').textContent = state.connecting ? '토스 인증 중…' : state.busy ? '시세 준비 중…' : !state.market ? '가격 연결 확인 필요' :
    state.calculating ? '여섯 경우 계산 중…' : state.dirty || !state.result ? '조건을 정하고 다시 비교하세요' : '가정 비교 완료 · 아래 전략 리포트를 확인하세요';
}

function renderPlayerProfile() {
  const profiles = {
    conservative: ['신중한 탐색가', '보수형 투자 조건'],
    balanced: ['균형 잡는 전략가', '중립형 투자 조건'],
    aggressive: ['기회를 찾는 모험가', '공격형 투자 조건']
  };
  const profile = $('#profile').value;
  const [name, style] = profiles[profile];
  $('#playerProfile').dataset.profile = profile;
  $('#playerName').textContent = name;
  $('#playerStyle').textContent = style;
}

function updateAssetSelection() {
  const selected = $('#focusAsset').value;
  document.querySelectorAll('.quote[data-asset]').forEach(card => {
    const checked = card.dataset.asset === selected;
    card.classList.toggle('inspect-selected', checked);
    const button = card.querySelector('[data-inspect-asset]');
    button.setAttribute('aria-pressed', String(checked));
    button.textContent = checked ? '집중 점검 선택됨 ✓' : '집중 투자 점검 ↗';
  });
}

async function api(path, options = {}) {
  const response = await fetch(path, options);
  const body = await response.json();
  if (!response.ok) throw new Error(body.error?.message || '요청을 완료하지 못했습니다.');
  return body;
}

function dirty(message = '조건이 바뀌었습니다. 배분을 다시 계산해 주세요.') {
  state.revision += 1;
  state.dirty = true;
  $('.result').classList.add('stale');
  $('.comparison').classList.add('stale');
  $('#export').disabled = true;
  $('#resultBadge').textContent = '다시 계산 필요';
  $('#resultBadge').classList.add('warning');
  status(message);
}

function renderScenarios() {
  const weighted = state.analysisMode === 'weighted';
  $('#equalize').hidden = !weighted;
  $('#analysisHint').textContent = weighted ? '경우의 내용을 보고 근거에 따라 주관적 확률을 입력하세요.' :
    '경우를 누르면 내용을 볼 수 있습니다. 분석에는 여섯 경우를 모두 포함합니다.';
  $('#scenarioFootnote').textContent = weighted ? '확률 합계는 상대 비율로 환산합니다. 0%인 경우도 손실 점검에 포함합니다.' :
    '어떤 경우가 올지 몰라도 비교할 수 있습니다. 수익률 가정은 고급 설정에서 수정할 수 있습니다.';
  $('#scenarioList').innerHTML = '<legend class="sr-only">경제 시나리오 내용 보기</legend>' +
    state.scenarios.map((row, index) => `<div class="scenario-row ${row.id === state.selected ? 'selected' : ''}" data-row="${row.id}">
      <label class="scenario-radio" for="scenario-${row.id}"><input type="radio" name="scenario" id="scenario-${row.id}" value="${row.id}" ${row.id === state.selected ? 'checked' : ''}><span class="scenario-art" aria-hidden="true">${scenarioIcon(row.id)}</span><span class="scenario-copy"><span class="scenario-index" aria-hidden="true">CASE ${String(index + 1).padStart(2, '0')}</span><strong>${escapeHtml(row.title)}</strong><small>${escapeHtml(row.tag)}</small></span></label>
      ${weighted ? `<label class="probability" for="prob-${row.id}"><span class="sr-only">${escapeHtml(row.title)}의 주관적 확률</span><input id="prob-${row.id}" data-probability="${row.id}" type="number" min="0" max="100" step="0.1" required value="${row.probability}"><span>%</span></label>` : ''}
    </div>`).join('');
  $('#assumptionRows').innerHTML = state.scenarios.map((row) => `<tr><th scope="row">${escapeHtml(row.tag)}</th>${[...assetIds, 'fx'].map((asset) =>
    `<td><input type="number" min="${asset === 'fx' ? -50 : -95}" max="${asset === 'fx' ? 50 : 200}" step="0.1" required value="${asset === 'fx' ? row.fx : row.returns[asset]}" data-scenario="${row.id}" data-return="${asset}" aria-label="${escapeHtml(row.title)} ${assetNames[asset] || '원/달러'} 12개월 변화율 퍼센트"></td>`).join('')}</tr>`).join('');
  renderDetail();
  probabilityTotal();
}

function probabilityTotal() {
  if (state.analysisMode === 'robust') {
    $('#probabilityTotal').textContent = '6가지 경우 모두 포함 · 확률 입력 없음';
    return;
  }
  const total = state.scenarios.reduce((sum, row) => sum + row.probability, 0);
  $('#probabilityTotal').textContent = Number.isFinite(total) ?
    `입력 확률 ${total.toFixed(1)}%${Math.abs(total - 100) > .05 ? ' · 비율로 환산' : ''}` : '확률 입력을 확인하세요';
}

function renderDetail() {
  const row = state.scenarios.find((s) => s.id === state.selected);
  $('#scenarioDetail').innerHTML = `<p class="case-detail-label">선택한 카드 · ${escapeHtml(row.tag)}</p><h3>${escapeHtml(row.title)}</h3><p>${escapeHtml(row.description)}</p>
    <div class="detail-returns">${assetIds.map((asset) => `<div><span>${assetNames[asset]} ${asset === 'crypto' ? 'KRW' : 'USD'}</span><strong class="${signClass(row.returns[asset])}">${percent(row.returns[asset])}</strong></div>`).join('')}</div>
    <p>12개월 가정 · 원/달러 ${percent(row.fx)}</p><div class="watch">살펴볼 신호: ${escapeHtml(row.watch)}</div>
    ${state.analysisMode === 'weighted' ? '<button type="button" class="secondary" id="emphasize">이 경우를 중심으로 보기 · 확률 70%로 설정</button>' : '<p>선택은 내용 보기용입니다. 배분은 모든 경우를 함께 점검합니다.</p>'}`;
  if (state.result) renderComparison(state.result);
}

function renderMarket() {
  const market = state.market;
  $('#marketNotice').textContent = market.notice;
  $('#quotes').innerHTML = market.quotes.map((quote) => {
    const price = quote.price == null ? '연결 필요' : quote.currency === 'USD' ?
      `$${quote.price.toLocaleString('en-US', {minimumFractionDigits: 2, maximumFractionDigits: 2})}` : won(quote.price);
    return `<article class="quote" data-asset="${quote.id}"><div class="quote-top"><div class="quote-name"><span class="asset-symbol ${quote.id}">${assetIcon(quote.id)}</span><div><strong>${escapeHtml(quote.name)}</strong><span class="quote-symbol">${escapeHtml(quote.symbol)}</span></div></div><span class="quote-currency">${escapeHtml(quote.currency)}</span></div><p class="quote-price">${price}</p><p class="quote-detail">${escapeHtml(quote.detail)}</p>
      <p class="quote-heat"><span>최근 20구간</span>${quote.return20 == null ? '<span class="neutral">점검 미완료</span>' : `<strong class="${signClass(quote.return20)}">${percent(quote.return20)}</strong>`}</p>
      <p class="quote-stamp">${market.mode === 'demo' ? '가상 예시 · 실제 시세 아님' : `${escapeHtml(quote.source)} · ${timeLabel(quote.timestamp)} KST`}</p>
      ${quote.error ? `<p class="quote-error">${escapeHtml(quote.error)}</p>` : ''}<button type="button" class="inspect-asset" data-inspect-asset="${quote.id}" aria-label="${escapeHtml(quote.name)} 집중 투자 손실 점검" aria-pressed="false">집중 투자 점검 ↗</button></article>`;
  }).join('');
  updateAssetSelection();
  $('#fx').textContent = market.fx.rate == null ? '원/달러 환율 미연결' :
    `1 USD = ${market.fx.rate.toLocaleString('ko-KR')}원 · ${market.mode === 'demo' ? '가상 예시' : `${market.fx.source} ${timeLabel(market.fx.timestamp)} KST`}`;
  $('#marketStamp').textContent = `조회 ${timeLabel(market.fetchedAt)} KST · 최대 60초 캐시`;
}

async function loadMarket() {
  if (state.busy || state.connecting) return;
  state.busy = true;
  dirty();
  const mode = $('#marketMode').value;
  $('#refresh').disabled = true;
  $('#marketMode').disabled = true;
  $('#analyze').disabled = true;
  $('#keyFields').disabled = true;
  $('#quotes').setAttribute('aria-busy', 'true');
  status(mode === 'live' ? '공식 API에서 가격과 완료 일봉을 확인하고 있습니다…' : '데모 가격을 준비하고 있습니다…');
  try {
    state.market = await api(`/api/market?mode=${mode}`);
    clearTimeout(state.expireTimer);
    if (mode === 'live') {
      const delay = Math.max(0, new Date(state.market.fetchedAt).getTime() + 300000 - Date.now());
      state.expireTimer = setTimeout(() => {
        if (!state.dirty) dirty('가격 조회 후 5분이 지났습니다. 가격을 새로고침하고 다시 계산하세요.');
      }, delay);
    }
    renderMarket();
    status(mode === 'live' && state.market.errors.length ? state.market.errors.join(' ') : '가격 조회 완료. 조건에 맞춰 배분을 계산하세요.');
  } catch (error) {
    state.market = null;
    $('#quotes').innerHTML = '<p>가격을 불러오지 못했습니다. 새로고침을 눌러 다시 시도하세요.</p>';
    $('#marketNotice').textContent = '데이터 연결 실패';
    $('#fx').textContent = '환율 확인 불가';
    $('#marketStamp').textContent = '';
    status(error.message, true);
  } finally {
    state.busy = false;
    $('#refresh').disabled = false;
    $('#marketMode').disabled = false;
    $('#analyze').disabled = !state.market || state.calculating;
    $('#keyFields').disabled = state.connecting || state.calculating || !state.setupToken;
    $('#quotes').setAttribute('aria-busy', 'false');
    updateMission();
  }
}

function inputPayload() {
  const scenarios = clone(state.scenarios);
  if (state.analysisMode === 'robust') scenarios.forEach(row => {delete row.probability;});
  return {mode: $('#marketMode').value, analysisMode: state.analysisMode, budget: $('#budget').valueAsNumber,
    horizon: $('#horizon').value, profile: $('#profile').value, lossTolerance: $('#lossTolerance').valueAsNumber,
    focusAsset: $('#focusAsset').value, scenarios};
}

async function calculate() {
  if (state.calculating || state.busy || state.connecting || !state.market || !$('#settings').reportValidity()) return;
  for (const input of document.querySelectorAll('[data-probability], [data-return]')) {
    if (!input.reportValidity()) return;
  }
  const input = inputPayload();
  const revision = state.revision;
  state.calculating = true;
  $('.result').setAttribute('aria-busy', 'true');
  $('#analyze').disabled = true;
  $('#keyFields').disabled = true;
  status('여섯 경우의 손익과 비중 제한을 계산하고 있습니다…');
  try {
    const result = await api('/api/analysis', {method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(input)});
    if (revision !== state.revision) {
      status('계산 중 조건이 바뀌었습니다. 현재 조건으로 다시 계산하세요.');
      return;
    }
    state.result = result;
    state.input = input;
    state.dirty = false;
    renderResult(result);
    renderComparison(result);
    $('.result').classList.remove('stale');
    $('.comparison').classList.remove('stale');
    $('#export').disabled = false;
    status('분석 완료. 배분과 반대 경우의 손실을 함께 확인하세요.');
  } catch (error) {
    status(error.message, true);
  } finally {
    state.calculating = false;
    $('.result').setAttribute('aria-busy', 'false');
    $('#analyze').disabled = state.busy || state.connecting || !state.market;
    $('#keyFields').disabled = state.busy || state.connecting || !state.setupToken;
    updateMission();
  }
}

function renderResult(result) {
  const weighted = result.analysisMode === 'weighted';
  const ranked = [...result.allocation].sort((a, b) => b.weight - a.weight);
  const top = ranked[0];
  const worst = result.scenarios.reduce((a, b) => a.portfolioReturn < b.portfolioReturn ? a : b);
  const cash = result.allocation.find((a) => a.id === 'cash');
  const circumference = 2 * Math.PI * 54;
  let offset = 0;
  const ringSegments = result.allocation.filter(row => row.weight > 0).map(row => {
    const length = circumference * row.weight / 100;
    const segment = `<circle class="ring-segment ${row.id}" cx="72" cy="72" r="54" stroke-dasharray="${length.toFixed(3)} ${circumference.toFixed(3)}" stroke-dashoffset="${(-offset).toFixed(3)}" transform="rotate(-90 72 72)"/>`;
    offset += length;
    return segment;
  }).join('');
  $('#resultBadge').textContent = result.marketReady ? '시세 점검 완료' : '가정 분석 · 매수 보류';
  $('#resultBadge').classList.toggle('warning', !result.marketReady);
  $('#resultContent').innerHTML = `<div class="strategy-summary"><span class="report-marker" aria-hidden="true">◎</span><h3 class="result-title">${result.decision === 'wait' ? '지금은 현금 대기' : top.id === 'cash' ? '현금을 남기고 분산 배분' : `${top.name}에 가장 큰 비중을 배분`}</h3></div>
    <p class="result-description">${weighted ? '입력 확률로 가중 비교' : '확률 없이 모든 경우 비교'} · ${escapeHtml(result.policy.name)} · 5% 단위 배분</p>
    <div class="allocation-overview"><div class="allocation-visual"><div class="allocation-ring" role="img" aria-label="${result.allocation.map((a) => `${a.name} ${a.weight}%`).join(', ')}"><svg viewBox="0 0 144 144" aria-hidden="true"><circle class="ring-track" cx="72" cy="72" r="54"/>${ringSegments}</svg><div class="ring-label"><strong>${100 - cash.weight}%</strong><span>투자 비중</span></div></div><p class="allocation-budget"><span>비교할 투자 금액</span><strong>${won(result.budget)}</strong></p></div>
    <div class="allocation-list">${result.allocation.map((a) => `<div class="allocation-row"><div class="allocation-label"><span class="dot ${a.id}" aria-hidden="true"></span><span>${a.name}<small>${symbols[a.id]}</small></span></div><div class="allocation-amount"><strong>${a.weight}%</strong><span>${won(a.amount)}</span></div></div>`).join('')}</div></div>
    <div class="metrics"><div class="metric"><span>${weighted ? '가정상 평균 손익' : '제시된 경우 중 최선'}</span><strong class="${signClass(weighted ? result.expectedReturn : result.bestReturn)}">${percent(weighted ? result.expectedReturn : result.bestReturn)}</strong><small>${weighted ? '확률 가중 · 12개월' : '12개월 예시 가정'}</small></div>
    <div class="metric"><span>제시된 경우 중 최악</span><strong class="${signClass(result.worstReturn)}">${percent(result.worstReturn)}</strong><small>${escapeHtml(worst.tag)}</small></div><div class="metric"><span>현금 대기</span><strong>${cash.weight}%</strong><small>${won(cash.amount)}</small></div></div>
    <ul class="reason"><li>${weighted ? '확률이 0%인 경우를 포함해' : '확률을 정하지 않고'} 모든 가정에서 손실 ${state.input.lossTolerance}% 이내인 조합을 비교했습니다.</li><li>같은 투자 제한을 지킨 다른 배분과의 차이와 최악 손실을 함께 점검했습니다. 각 경우의 가장 유리한 배분과 최대 ${result.worstRegret.toFixed(1)}%p 차이입니다.</li><li>현재 조건의 현금 최소 비중은 ${result.policy.cashFloor}%입니다. 실제 손실 한도를 보장하지 않습니다.</li></ul>
    <div class="focus-box"><h3>${result.focus.name}에 전액 넣었다면?</h3><p>제시된 가정에서 집중 투자와 분산안을 비교하세요.</p><div class="focus-stats"><span>${weighted ? '가중 평균' : '제시된 경우 중 최선'} <strong class="${signClass(weighted ? result.focus.expectedReturn : result.focus.bestReturn)}">${percent(weighted ? result.focus.expectedReturn : result.focus.bestReturn)}</strong></span><span>제시된 경우 중 최악 <strong class="${signClass(result.focus.worstReturn)}">${percent(result.focus.worstReturn)}</strong></span></div></div>
    <div class="warning-list">${result.warnings.map((warning) => `<div class="warning-item"><strong>${escapeHtml(warning.title)}</strong><p>${escapeHtml(warning.message)}</p></div>`).join('')}</div>`;
}

function renderComparison(result) {
  const weighted = result.analysisMode === 'weighted';
  $('#comparisonCoverage').textContent = weighted ? '환산 확률' : '점검 범위';
  $('#comparisonRows').innerHTML = result.scenarios.map((row) => `<tr class="${row.id === state.selected ? 'selected-outcome' : ''}"><td class="scenario-table-title">${escapeHtml(row.tag)}<small>원/달러 ${percent(row.fx)}</small></td><td>${weighted ? `${row.probability.toFixed(1)}%` : '포함'}</td>${assetIds.map((asset) => `<td class="${signClass(row.krwReturns[asset])}">${percent(row.krwReturns[asset])}</td>`).join('')}<td class="${signClass(row.portfolioReturn)}"><strong>${percent(row.portfolioReturn)}</strong></td><td class="${signClass(row.profit)}">${won(row.profit)}</td></tr>`).join('');
}

function exportResult() {
  if (!state.result || state.dirty) return;
  const data = {tool: '경우의 수', createdAt: new Date().toISOString(), purpose: '수정 가능한 시나리오 가정 비교',
    input: state.input, market: state.market, result: state.result,
    limitations: ['예측·백테스트 아님', '제시하지 않은 경우와 기간 중 낙폭 미계산', '실제 손실 한도 보장 없음', '세금·수수료·슬리피지 제외']};
  const url = URL.createObjectURL(new Blob([JSON.stringify(data, null, 2)], {type: 'application/json'}));
  const anchor = document.createElement('a');
  anchor.href = url;
  anchor.download = `scenario-analysis-${new Date().toISOString().slice(0, 10)}.json`;
  anchor.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

async function connectToss(event) {
  event.preventDefault();
  if (state.connecting || state.busy || state.calculating || !state.setupToken || !$('#keySetup').reportValidity()) return;
  state.connecting = true;
  dirty('토스 키를 인증하고 있습니다…');
  $('#keyFields').disabled = true;
  $('#refresh').disabled = true;
  $('#marketMode').disabled = true;
  $('#analyze').disabled = true;
  $('#connectToss').textContent = '인증 중…';
  const feedback = $('#connectionStatus');
  feedback.textContent = '토스 인증 서버에 연결하고 있습니다…';
  feedback.classList.remove('error');
  let connected = false;
  try {
    // Do not put credentials in application state, browser storage, URLs, or exports.
    const request = api('/api/credentials', {method: 'POST',
      headers: {'Content-Type': 'application/json', 'X-Setup-Token': state.setupToken},
      body: JSON.stringify({clientId: $('#setupClientId').value, clientSecret: $('#setupClientSecret').value,
        persist: $('#persistKeys').checked})});
    $('#setupClientId').value = '';
    $('#setupClientSecret').value = '';
    const result = await request;
    connected = true;
    $('#keyStatus').textContent = '토스 인증 완료';
    feedback.textContent = result.persisted ? '인증 완료 · 이 PC에 저장했습니다. 실제 가격을 불러옵니다.' :
      '인증 완료 · 이번 실행 중에만 키를 사용합니다. 실제 가격을 불러옵니다.';
  } catch (error) {
    feedback.textContent = error.message;
    feedback.classList.add('error');
    status(error.message, true);
  } finally {
    $('#setupClientId').value = '';
    $('#setupClientSecret').value = '';
    state.connecting = false;
    $('#keyFields').disabled = false;
    $('#refresh').disabled = false;
    $('#marketMode').disabled = false;
    $('#analyze').disabled = !state.market;
    $('#connectToss').textContent = '토스 연결';
    updateMission();
  }
  if (connected) {
    $('#marketMode').value = 'live';
    await loadMarket();
    await calculate();
    if (!state.market || state.market.errors.length || state.market.quotes.some((quote) => !quote.ready) || !state.market.fx.ready) {
      feedback.textContent = '키 인증은 완료했습니다. 일부 가격·일봉·환율을 확인하지 못했습니다. 자산별 안내를 확인하세요.';
      feedback.classList.add('error');
    } else {
      feedback.textContent = '토스 연결 완료 · 가격·일봉·환율을 불러왔습니다.';
    }
  }
}

$('#scenarioList').addEventListener('change', (event) => {
  if (event.target.name !== 'scenario') return;
  state.selected = event.target.value;
  document.querySelectorAll('.scenario-row').forEach((row) => row.classList.toggle('selected', row.dataset.row === state.selected));
  renderDetail();
});
$('#scenarioList').addEventListener('input', (event) => {
  if (!event.target.dataset.probability) return;
  state.scenarios.find((s) => s.id === event.target.dataset.probability).probability = event.target.valueAsNumber;
  probabilityTotal();
  dirty();
});
$('#assumptionRows').addEventListener('input', (event) => {
  const asset = event.target.dataset.return;
  if (!asset) return;
  const row = state.scenarios.find((s) => s.id === event.target.dataset.scenario);
  if (asset === 'fx') row.fx = event.target.valueAsNumber;
  else row.returns[asset] = event.target.valueAsNumber;
  renderDetail();
  dirty();
});
$('#scenarioDetail').addEventListener('click', (event) => {
  if (event.target.id !== 'emphasize') return;
  state.scenarios.forEach((s) => { s.probability = s.id === state.selected ? 70 : 6; });
  renderScenarios();
  dirty();
});
$('#equalize').addEventListener('click', () => {
  state.scenarios.forEach((s, i) => { s.probability = i === 5 ? 16.5 : 16.7; });
  renderScenarios(); dirty();
});
$('#reset').addEventListener('click', () => {
  state.scenarios = clone(state.defaults); renderScenarios(); dirty();
});
$('#settings').addEventListener('input', () => {
  const budget = $('#budget').valueAsNumber;
  $('#budgetLabel').textContent = Number.isFinite(budget) ? `${(budget / 10000).toLocaleString('ko-KR')}만 원` : '금액을 확인해 주세요';
  renderPlayerProfile();
  updateAssetSelection();
  dirty();
});
$('#quotes').addEventListener('click', event => {
  const button = event.target.closest('[data-inspect-asset]');
  if (!button || !assetIds.includes(button.dataset.inspectAsset)) return;
  const input = $('#focusAsset');
  if (input.value !== button.dataset.inspectAsset) {
    input.value = button.dataset.inspectAsset;
    input.dispatchEvent(new Event('input', {bubbles: true}));
  }
  location.hash = '#settings';
  input.focus({preventScroll: true});
});
$('#settings').addEventListener('submit', (event) => {event.preventDefault(); calculate();});
$('#marketMode').addEventListener('change', loadMarket);
$('#refresh').addEventListener('click', loadMarket);
$('#analyze').addEventListener('click', calculate);
$('#export').addEventListener('click', exportResult);
$('#keySetup').addEventListener('submit', connectToss);
document.querySelectorAll('a[href="#connection"]').forEach(link => {
  link.addEventListener('click', () => {$('#connection').open = true;});
});
function highlightNavigation() {
  const section = !location.hash || ['#home', '#title', '#connection'].includes(location.hash) ? '#market' : location.hash;
  document.querySelectorAll('.nav-link').forEach(link => {
    if (link.getAttribute('href') === section) link.setAttribute('aria-current', 'location');
    else link.removeAttribute('aria-current');
  });
}
window.addEventListener('hashchange', highlightNavigation);
highlightNavigation();
renderPlayerProfile();
$('#useProbabilities').addEventListener('change', event => {
  state.analysisMode = event.target.checked ? 'weighted' : 'robust';
  renderScenarios();
  dirty('분석 방식이 바뀌었습니다. 배분을 다시 계산해 주세요.');
});

async function start() {
  try {
    const data = await api('/api/bootstrap');
    state.scenarios = clone(data.scenarios);
    state.defaults = clone(data.scenarios);
    state.analysisMode = data.defaults.analysisMode || 'robust';
    $('#useProbabilities').checked = state.analysisMode === 'weighted';
    state.setupToken = data.setupToken;
    $('#keyStatus').textContent = data.tossConfigured ? '로컬 키 설정됨' : '아직 연결되지 않음';
    if (data.tossConfigured) $('#marketMode').value = 'live';
    renderScenarios();
    await loadMarket();
    await calculate();
    if (location.hash === '#connection') {
      $('#connection').open = true;
      $('#connection').scrollIntoView({block: 'center'});
    }
  } catch (error) {
    $('#analyze').disabled = true;
    status(`프로그램 초기화 실패: ${error.message}. 화면을 새로고침해 주세요.`, true);
  }
}
start();
