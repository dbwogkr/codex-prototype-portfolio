globalThis.AtlasCore = (() => {
  const escape = value => String(value).replace(/[&<>"']/g, char => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[char]));
  const csvCell = value => {
    let text = String(value ?? '');
    if (/^[\s]*[=+@-]/.test(text)) text = "'" + text;
    return '"' + text.replaceAll('"', '""') + '"';
  };
  function filter(apis, state, favorites) {
    const words = String(state.q || '').trim().toLocaleLowerCase().split(/\s+/).filter(Boolean);
    let result = apis.filter(api => {
      const text = [api.name, api.provider, api.description, ...api.tags].join(' ').toLocaleLowerCase();
      return words.every(word => text.includes(word)) &&
        (!state.category || api.category === state.category) &&
        (!state.auth || api.auth === state.auth) &&
        (!state.cost || (state.cost === 'free' ? api.hasFree !== false : api.lowCost === true)) &&
        (state.page !== 'favorites' || favorites.includes(api.id)) &&
        (state.page !== 'lowcost' || api.lowCost === true) &&
        (state.page !== 'keyless' || api.auth === 'none');
    });
    if (state.sort === 'name') result = result.toSorted((a, b) => a.name.localeCompare(b.name, 'ko'));
    if (state.sort === 'keyless') result = result.toSorted((a, b) => Number(b.auth === 'none') - Number(a.auth === 'none'));
    return result;
  }
  function ids(value, apis) {
    return Array.isArray(value) ? [...new Set(value.filter(id => typeof id === 'string' && apis.some(api => api.id === id)))] : [];
  }
  function toCSV(apis, categoryName) {
    const rows = [['API', '제공자', '카테고리', '인증', '무료 유형', '무료 사용 가능', '호출 한도', '유료 단가 (USD)', '가격 조건', '사용 조건', '공식 문서', '조건 출처', '문서 확인일']];
    for (const api of apis) rows.push([api.name, api.provider, categoryName(api.category), { none: '키 없이 사용', personal: '개인 키 발급', demo: '공식 데모 키' }[api.auth], api.free, api.hasFree === false ? '아니요' : '예', api.quotaDetail, api.pricing?.label || '', api.pricing?.note || '', api.condition, api.docs, api.source, api.checked || API_ATLAS.checked]);
    return '\uFEFF' + rows.map(row => row.map(csvCell).join(',')).join('\r\n');
  }
  function estimate(pricing, inputMillions, outputMillions, minutes) {
    const values = [inputMillions, outputMillions, minutes].map(Number);
    if (values.some(value => !Number.isFinite(value) || value < 0 || value > 1000000)) return null;
    if (pricing.kind === 'tokens') return values[0] * pricing.input + values[1] * pricing.output;
    if (pricing.kind === 'minute') return values[2] * pricing.minute;
    return null;
  }
  const costBands = [
    {id:'zero',label:'$0'}, {id:'under10',label:'$0 초과~10'},
    {id:'under50',label:'$10 초과~50'}, {id:'under100',label:'$50 초과~100'},
    {id:'above100',label:'$100 초과'}, {id:'quote',label:'견적·확인 필요'}
  ];
  function costBand(amount) {
    if (!Number.isFinite(amount) || amount < 0) return 'quote';
    return amount === 0 ? 'zero' : amount <= 10 ? 'under10' : amount <= 50 ? 'under50' : amount <= 100 ? 'under100' : 'above100';
  }
  function costEstimate(plan, usage, options = {}) {
    const keys = ['input','output','requests','minutes','emails'];
    if (keys.some(key => String(usage[key] ?? '').trim() === '' || !Number.isFinite(Number(usage[key])) || Number(usage[key]) < 0 || Number(usage[key]) > (['input','output'].includes(key) ? 1000000 : 1000000000)) || ['requests','emails'].some(key=>!Number.isInteger(Number(usage[key])))) return {amount:null,status:'invalid',formula:'사용량을 확인하세요.'};
    const values = Object.fromEntries(keys.map(key=>[key,Number(usage[key])]));
    const today = options.today || new Date().toISOString().slice(0,10);
    if (plan.validUntil && today > plan.validUntil) return {amount:null,status:'expired',formula:'공개 단가의 적용 기간이 끝났습니다. 공식 요금을 다시 확인하세요.'};
    if (plan.kind === 'quote') return {amount:null,status:'quote',formula:'공식 견적 필요'};
    const fmt = number => new Intl.NumberFormat('en-US',{maximumFractionDigits:6}).format(number);
    const creditFactor = plan.credits && options.advanced ? 2 : 1;
    const quantity = values[plan.quantity || 'requests'] * creditFactor;
    let amount, formula;
    if (plan.kind === 'tokens' || plan.kind === 'hybrid') {
      amount = values.input * plan.input + values.output * plan.output;
      formula = `${fmt(values.input)}M × $${plan.input} + ${fmt(values.output)}M × $${plan.output}`;
      if (plan.kind === 'hybrid') { amount += values.requests * plan.rate; formula += ` + ${fmt(values.requests)}요청 × $${plan.rate}`; }
    } else if (plan.kind === 'minute') {
      amount = values.minutes * plan.minute; formula = `${fmt(values.minutes)}분 × $${plan.minute}`;
    } else if (plan.kind === 'requests') {
      const allowance = options.freeCredits ? (plan.allowance || 0) : 0;
      const credit = options.freeCredits ? (plan.credit || 0) : 0;
      amount = Math.max(0,Math.max(0,quantity - allowance) * plan.rate - credit);
      formula = `(${fmt(quantity)}${plan.credits ? '크레딧' : '요청'}${allowance ? ' − 무료 '+fmt(allowance) : ''}) × $${plan.rate}${credit ? ' − 무료 $'+credit : ''} (최소 $0)`;
    } else if (plan.kind === 'monthly') {
      const excess = Math.max(0,quantity - plan.capacity);
      if (excess && !plan.overage) return {amount:null,status:'limit',formula:`포함 ${fmt(plan.capacity)}${plan.credits ? '크레딧' : plan.quantity === 'emails' ? '통' : '요청'} 초과 · 추가 비용 미산정`};
      const units = plan.overage ? (plan.overage.ceil ? Math.ceil(excess / plan.overage.unit) : excess / plan.overage.unit) : 0;
      amount = plan.monthly + units * (plan.overage?.rate || 0);
      formula = `월 기본료 $${plan.monthly}${excess ? ` + 초과 ${fmt(excess)}${plan.quantity === 'emails' ? '통' : '요청'} → ${fmt(units)}과금 단위 × $${plan.overage.rate}` : ` · 포함 한도 ${fmt(plan.capacity)} 이내`}`;
    } else return {amount:null,status:'invalid',formula:'지원하지 않는 요금 방식'};
    amount = Number(amount.toPrecision(12));
    return {amount,status:'ok',formula,band:costBand(amount)};
  }
  function checks(value, apis) {
    if (!value || typeof value !== 'object' || Array.isArray(value)) return {};
    const clean = {};
    for (const api of apis) {
      const item = value[api.id];
      if (!item || !/^\d{4}-\d{2}-\d{2}T/.test(item.checkedAt) || !Number.isFinite(Date.parse(item.checkedAt))) continue;
      if (item.status !== 'ok' && item.status !== 'error') continue;
      clean[api.id] = {
        checkedAt: item.checkedAt.slice(0, 32), status: item.status,
        hash: /^[a-f0-9]{64}$/.test(item.hash) ? item.hash : '',
        changed: item.changed === true,
        excerpt: String(item.excerpt || '').slice(0, 400),
        message: String(item.message || '').slice(0, 200)
      };
    }
    return clean;
  }
  return { escape, filter, ids, toCSV, csvCell, estimate, checks, costEstimate, costBand, costBands };
})();
