const CACHE='scenario-lab-public-v1';
const PUBLIC_FILES=['/offline.html','/favicon.svg','/icon-192.png','/icon-512.png'];
self.addEventListener('install',event=>{event.waitUntil(caches.open(CACHE).then(cache=>cache.addAll(PUBLIC_FILES)));self.skipWaiting();});
self.addEventListener('activate',event=>{event.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(key=>key.startsWith('scenario-lab-public-')&&key!==CACHE).map(key=>caches.delete(key)))).then(()=>self.clients.claim()));});
self.addEventListener('fetch',event=>{
  const url=new URL(event.request.url);
  if(event.request.method!=='GET'||url.origin!==self.location.origin)return;
  // Never intercept identity routes, API requests, or any private response.
  if(url.pathname.startsWith('/api/')||url.pathname.startsWith('/signin')||url.pathname.startsWith('/signout')||url.pathname==='/callback')return;
  if(event.request.mode==='navigate'&&['/','/privacy'].includes(url.pathname)) {
    event.respondWith(fetch(event.request).catch(()=>caches.match('/offline.html')));return;
  }
  if(PUBLIC_FILES.includes(url.pathname)&&!url.search)event.respondWith(caches.match(url.pathname).then(cached=>cached||fetch(event.request)));
});
