import assert from 'node:assert/strict';
import {moveBody} from '../lib/motion.ts';
import {createRoom,player,start,input,advance} from '../lib/game.ts';
import {ArenaPresentation} from '../lib/presentation.ts';
const world=()=>({tiles:Array(143).fill(0),bombs:[]});
const body=()=>({x:0,y:0,dir:1,speed:0,kick:false});
let passed=0;function test(name,run){run();passed++;console.log('PASS '+name)}
test('Movement has sub-tile positions on every frame',()=>{const p=body(),s=world();moveBody(s,p,1,16);assert(p.px>0&&p.px<.1);for(let i=0;i<8;i++){const prev=p.px;moveBody(s,p,1,16);assert(Math.abs(p.px-prev-.0768)<.000001);}});
test('30, 60 and 144 Hz move the same distance',()=>{const distances=[30,60,144].map(hz=>{const p=body(),s=world();for(let i=0;i<hz;i++)moveBody(s,p,1,1000/hz);return p.px;});for(const x of distances)assert(Math.abs(x-4.8)<1e-8);});
test('A turn smoothly aligns to the corridor',()=>{const s=world(),p={...body(),px:.84,py:0};moveBody(s,p,2,50);assert(Math.abs(p.px-1)<1e-6);assert(p.py>0&&p.py<.1);});
test('Walls and map edges are never crossed',()=>{const s=world();s.tiles[2]=1;const p=body();for(let i=0;i<300;i++)moveBody(s,p,1,16);assert.equal(p.px,1);for(let i=0;i<300;i++)moveBody(s,p,3,16);assert.equal(p.px,0);});
test('Balloon underneath can be exited and cannot be re-entered',()=>{const s=world();s.bombs=[{x:0,y:0}];const p=body();for(let i=0;i<15;i++)moveBody(s,p,1,16);assert(p.px>1);for(let i=0;i<20;i++)moveBody(s,p,3,16);assert(p.px>=1);});
function fixture(){const s=createRoom('motion','motion','a','A',0,0,1000);s.players.push(player('b','B',1,1000));start(s,1000);s.tiles.fill(0);return s;}
test('Frequent 20ms server requests preserve simulation time',()=>{const s=fixture();input(s,'a',{dir:1},1000);for(let t=1020;t<=1600;t+=20)advance(s,t);assert(Math.abs(s.players[0].px-2.88)<1e-8);});
test('Local prediction moves before any server reply',()=>{const s=fixture(),view=new ArenaPresentation('a');view.accept(s,0,-1,100);const f=view.frame(16,1);assert(f.a.x>0);assert.equal(s.players[0].x,0);assert.equal(s.players[0].px,undefined);});
test('Remote player interpolation has constant velocity',()=>{const view=new ArenaPresentation('a');let previous=null;for(let t=0;t<=900;t+=20){if(t%100===0){const s=fixture();s.time=1000+t;s.players[1].x=Math.round(t*.0048);s.players[1].y=0;s.players[1].px=t*.0048;s.players[1].py=0;s.players[1].move=1;view.accept(s,t,-1,80);}const pos=view.frame(t,-1).b;if(t>=300&&previous!==null)assert(Math.abs(pos.x-previous-.096)<1e-6);previous=pos.x;}});
test('Prediction freezes when server is unreachable',()=>{const s=fixture(),v=new ArenaPresentation('a');v.accept(s,0,-1,100);v.frame(500,1);const a=v.frame(1500,1).a,b=v.frame(2000,1).a;assert.equal(a.x,b.x);});
console.log(`${passed} continuous-movement and network-presentation checks passed.`);
