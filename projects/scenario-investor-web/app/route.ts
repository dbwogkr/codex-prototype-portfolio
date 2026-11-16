import { BOARD_HTML } from '../lib/board-html';
export function GET(){
  return new Response(BOARD_HTML,{headers:{'Content-Type':'text/html; charset=utf-8','Cache-Control':'no-cache'}});
}
