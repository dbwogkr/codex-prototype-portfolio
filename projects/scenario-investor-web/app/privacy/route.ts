import { PRIVACY_HTML } from '../../lib/privacy-html';
export function GET(){return new Response(PRIVACY_HTML,{headers:{'Content-Type':'text/html; charset=utf-8','Cache-Control':'no-cache'}});}
