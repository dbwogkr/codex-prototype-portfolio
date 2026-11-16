const BODY_LIMIT = 2 * 1024 * 1024;
export function documentText(html) {
  // Never execute third-party HTML; retain text only. Ignore scripts, style and menus.
  let value = html.replace(/<(script|style|noscript|svg|nav|header|footer)\b[^>]*>[\s\S]*?<\/\1\s*>/gi, ' ');
  const main = value.match(/<main\b[^>]*>([\s\S]*?)<\/main\s*>/i);
  if (main) value = main[1];
  return value.replace(/<!--[^]*?-->/g, ' ').replace(/<[^>]*>/g, ' ')
    .replace(/&#(x[\da-f]+|\d+);/gi, (_, code) => {
      const num = code[0].toLowerCase() === 'x' ? parseInt(code.slice(1), 16) : Number(code);
      return num > 0 && num <= 0x10ffff && !(num >= 0xd800 && num <= 0xdfff) ? String.fromCodePoint(num) : ' ';
    }).replace(/&(nbsp|amp|lt|gt|quot|apos);/gi, (_, key) => ({nbsp:' ',amp:'&',lt:'<',gt:'>',quot:'"',apos:"'"}[key.toLowerCase()]))
    .replace(/\s+/g, ' ').trim();
}
export function excerptOf(text) {
  const match = /\bfree\b|\bpricing\b|무료|요금|\$\s*\d/i.exec(text);
  if (!match) return '';
  // A short quotation, not a reconstruction of an entire third-party page.
  return text.slice(Math.max(0, match.index - 25)).split(/\s+/).slice(0, 20).join(' ').slice(0, 350);
}
async function limitedText(response) {
  if (!response.body) throw new Error('empty');
  const reader = response.body.getReader();
  const decoder = new TextDecoder();
  let total = 0, text = '';
  try {
    while (true) {
      const {value, done} = await reader.read();
      if (done) break;
      total += value.byteLength;
      if (total > BODY_LIMIT) throw new Error('large');
      text += decoder.decode(value, {stream: true});
    }
    return text + decoder.decode();
  } finally { await reader.cancel().catch(() => {}); reader.releaseLock(); }
}
export async function readConditions(source, fetchImpl = fetch) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 12000);
  try {
    const initial = new URL(source.url);
    let url = initial;
    let response;
    for (let hop = 0; hop <= 3; hop++) {
      response = await fetchImpl(url.href, {signal: controller.signal, redirect: 'manual', headers: {Accept:'text/html,text/plain;q=0.9', 'User-Agent':'API-Atlas/2.0 official-document-check'}});
      if (![301,302,303,307,308].includes(response.status)) break;
      const next = new URL(response.headers.get('location') || '', url);
      await response.body?.cancel();
      if (hop === 3 || next.protocol !== 'https:' || next.hostname !== initial.hostname || next.username || next.password || (next.port && next.port !== '443')) throw new Error('redirect');
      url = next;
    }
    if (!response.ok) { await response.body?.cancel(); throw new Error(`HTTP ${response.status}`); }
    const type = response.headers.get('content-type') || '';
    if (!/text\/(html|plain)|application\/xhtml\+xml/i.test(type)) { await response.body?.cancel(); throw new Error('type'); }
    const text = documentText(await limitedText(response));
    if (text.length < 100 || /^(access denied|just a moment|attention required)/i.test(text) || /verify you are human|enable javascript and cookies to continue/i.test(text)) throw new Error('blocked');
    const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text));
    const hash = [...new Uint8Array(digest)].map(v => v.toString(16).padStart(2,'0')).join('');
    return {status:'ok', checkedAt:new Date().toISOString(), hash, excerpt:excerptOf(text), message:'공식 페이지 응답과 문서 텍스트를 확인했습니다.'};
  } catch (error) {
    const message = error.name === 'AbortError' ? '공식 페이지가 12초 안에 응답하지 않았습니다.' : /^HTTP \d{3}$/.test(error.message) ? `공식 페이지 응답: ${error.message}` : error.message === 'large' ? '페이지가 너무 커 자동 확인을 완료하지 못했습니다.' : error.message === 'redirect' ? '공식 페이지 주소가 다른 도메인으로 이동했습니다. 직접 확인하세요.' : '자동 조회가 차단되었거나 페이지 텍스트를 읽을 수 없습니다.';
    return {status:'error', checkedAt:new Date().toISOString(), hash:'', excerpt:'', message};
  } finally { clearTimeout(timer); }
}
