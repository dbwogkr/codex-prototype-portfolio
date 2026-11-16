import { readConditions } from './conditions.mjs';

export function createWorker(assets, sources, dependencies = {}) {
  const inflight = new Map();
  const localCache = new Map();
  const now = dependencies.now || Date.now;
  return {
    async fetch(request, env, ctx) {
      const url = new URL(request.url);
      const secureHeaders = {'X-Content-Type-Options':'nosniff','Referrer-Policy':'no-referrer'};
      const json = (value, status = 200) => new Response(JSON.stringify(value), {status,headers:{...secureHeaders,'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store'}});
      if (!['GET','HEAD'].includes(request.method)) return new Response('Method not allowed', {status:405,headers:{...secureHeaders,Allow:'GET, HEAD'}});
      if (url.pathname.startsWith('/api/conditions/')) {
        const id = url.pathname.slice('/api/conditions/'.length);
        const source = sources.find(source => source.id === id);
        if (!source || url.search) return json({error:'등록된 API를 선택해 주세요.'},404);
        if (request.method === 'HEAD') return json({id});
        // Cache only public document metadata; never cache user identity or keys.
        // Sites dispatch forbids caches.default. This bounded, allowlist-only
        // cache is temporary per Worker instance and contains no visitor data.
        const local = localCache.get(source.url);
        if (local?.expiresAt > now()) return json({...local.value,cached:true});
        localCache.delete(source.url);
        const cache = dependencies.cache;
        const key = new Request(`${url.origin}/_source-cache/v2/${encodeURIComponent(source.url)}`);
        try {
          const cached = await cache?.match(key);
          if (cached) return json({...await cached.json(), cached:true});
        } catch { /* Cache availability must never prevent document retrieval. */ }
        if (inflight.size >= 4 && !inflight.has(source.url)) return json({error:'조회가 많습니다. 잠시 후 다시 확인하세요.'},429);
        if (!inflight.has(source.url)) inflight.set(source.url, readConditions(source, dependencies.fetchImpl).finally(() => inflight.delete(source.url)));
        const result = await inflight.get(source.url);
        localCache.set(source.url,{value:result,expiresAt:now()+(result.status === 'ok' ? 900000 : 60000)});
        if (cache) {
          const stored = new Response(JSON.stringify(result),{headers:{'Content-Type':'application/json','Cache-Control':`public,max-age=${result.status === 'ok' ? 900 : 60}`}});
          const write = Promise.resolve().then(()=>cache.put(key,stored)).catch(()=>{});
          if (ctx?.waitUntil) ctx.waitUntil(write); else await write;
        }
        return json({...result,cached:false});
      }
      const asset = assets[url.pathname === '/' ? '/index.html' : url.pathname];
      if (!asset || url.pathname === '/_source-cache') return new Response('Not found', {status:404,headers:secureHeaders});
      return new Response(request.method === 'HEAD' ? null : asset.body, {headers:{...secureHeaders,'Content-Type':asset.type,'Cache-Control':'no-cache'}});
    }
  };
}
