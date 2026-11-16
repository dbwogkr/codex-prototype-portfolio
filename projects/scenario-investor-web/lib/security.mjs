export function securityHeaders(response,url) {
  const result=new Response(response.body,response);
  result.headers.set('X-Content-Type-Options','nosniff');
  result.headers.set('Referrer-Policy','no-referrer');
  result.headers.set('X-Frame-Options','DENY');
  result.headers.set('Permissions-Policy','camera=(), microphone=(), geolocation=(), payment=()');
  result.headers.set('Content-Security-Policy',"default-src 'self'; script-src 'self'; style-src 'self'; connect-src 'self'; img-src 'self' data:; font-src 'self'; worker-src 'self'; manifest-src 'self'; object-src 'none'; frame-ancestors 'none'; base-uri 'none'; form-action 'self'");
  if(new URL(url).protocol==='https:') result.headers.set('Strict-Transport-Security','max-age=31536000');
  if(new URL(url).pathname.startsWith('/api/')) result.headers.set('Cache-Control','private, no-store');
  if(new URL(url).pathname==='/sw.js') result.headers.set('Cache-Control','no-cache');
  return result;
}
