import assert from 'node:assert/strict';
import {createRoom,player,start,advance,input,use,W,H} from '../lib/game.ts';
let passed=0;
function test(name,fn){fn();passed++;console.log('PASS '+name)}
function fixture(){const s=createRoom('TEST','test','a','Alice',0,0,1000);s.players.push(player('b','Bob',1,1000));start(s,1000);s.tiles.fill(0);return s;}
test('Four maps preserve safe spawn corridors',()=>{for(let map=0;map<4;map++){const s=fixture();s.map=map;start(s,1000);for(const [x,y] of [[0,0],[1,0],[0,1],[12,10],[11,10],[12,9]])assert.equal(s.tiles[y*W+x],0);assert.equal(s.tiles.length,W*H);}});
test('Movement is rate limited and stopped by walls',()=>{const s=fixture();s.tiles[2]=1;input(s,'a',{dir:1},1000);advance(s,1700);assert.equal(s.players[0].x,1);});
test('Bomb capacity and idempotent action sequence',()=>{const s=fixture();input(s,'a',{action:'bomb',seq:1},1000);input(s,'a',{action:'bomb',seq:1},1100);assert.equal(s.bombs.length,1);s.players[0].x=1;input(s,'a',{action:'bomb',seq:2},1200);assert.equal(s.bombs.length,1);});
test('Cross blast, hard-wall blocking, destructible box',()=>{const s=fixture();s.players[0].x=3;s.players[0].y=3;s.tiles[3*W+4]=1;s.tiles[4*W+3]=2;input(s,'a',{action:'bomb',seq:1},1000);advance(s,3450);assert(s.blasts.some(b=>b.x===2&&b.y===3));assert(!s.blasts.some(b=>b.x===5&&b.y===3));assert.equal(s.tiles[4*W+3],0);assert(s.players[0].bubble>0);});
test('Chain reaction detonates the second balloon early',()=>{const s=fixture();s.players[0].capacity=2;input(s,'a',{action:'bomb',seq:1},1000);s.players[0].x=2;input(s,'a',{action:'bomb',seq:2},1900);advance(s,3450);assert.equal(s.bombs.length,0);});
test('Needle releases player and consumes one item',()=>{const s=fixture();const p=s.players[0];p.bubble=6000;use(s,p,'needle',2000);assert.equal(p.bubble,0);assert.equal(p.bag.needle,0);assert.equal(p.shield,3000);});
test('Shield prevents blast trapping',()=>{const s=fixture();const p=s.players[0];input(s,'a',{action:'bomb',seq:1},1000);use(s,p,'shield',2000);advance(s,3450);assert.equal(p.bubble,0);});
test('Dart triggers a balloon along facing direction',()=>{const s=fixture();s.bombs=[{id:'target',x:2,y:0,owner:'b',power:1,at:9000}];s.players[0].dir=1;use(s,s.players[0],'dart',2000);assert.equal(s.bombs.length,0);assert.equal(s.players[0].bag.dart,0);});
test('Spring crosses one wall but rejects blocked landing',()=>{const s=fixture();const p=s.players[0];p.dir=1;s.tiles[1]=1;use(s,p,'spring',2000);assert.equal(p.x,2);assert.equal(p.bag.spring,0);p.bag.spring=1;s.tiles[4]=1;use(s,p,'spring',2100);assert.equal(p.x,2);assert.equal(p.bag.spring,1);});
test('Pickups upgrade speed, capacity, power and kick',()=>{for(const item of ['speed','capacity','power','kick']){const s=fixture();s.items[1]=item;input(s,'a',{dir:1},1000);advance(s,1150);assert.equal(s.items[1],undefined);const p=s.players[0];assert(item==='kick'?p.kick:p[item]>(item==='power'?2:item==='capacity'?1:0));}});
test('Kick pushes balloon without entering a wall',()=>{const s=fixture();const p=s.players[0];p.kick=true;s.bombs=[{id:'kick',x:1,y:0,owner:'b',power:1,at:9000}];input(s,'a',{dir:1},1000);advance(s,1150);assert.equal(p.x,1);assert.equal(s.bombs[0].x,2);});
test('Bubble timeout produces correct winner',()=>{const s=fixture();s.players[0].bubble=1200;advance(s,1300);assert.equal(s.phase,'finished');assert.equal(s.winner,'Bob');});
test('Contact eliminates trapped opponent',()=>{const s=fixture();s.players[0].bubble=5000;s.players[1].x=0;s.players[1].y=0;advance(s,1100);assert.equal(s.players[0].alive,false);});
test('Round deadline gives draw with multiple survivors',()=>{const s=fixture();s.end=1200;advance(s,1300);assert.equal(s.winner,'무승부');});
test('Bots complete rounds and all states remain inside board',()=>{const s=fixture();s.players.forEach(p=>p.bot=true);start(s,1000);for(let t=1100;t<190000&&s.phase==='playing';t+=100){advance(s,t);for(const p of s.players){assert(p.x>=0&&p.x<W&&p.y>=0&&p.y<H);}}assert.equal(s.phase,'finished');});
console.log(`${passed} meaningful engine checks passed.`);

