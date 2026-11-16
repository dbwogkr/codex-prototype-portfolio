'use client';
import {useEffect,useRef,type RefObject} from 'react';
import {ArenaPresentation} from '@/lib/presentation';
import {W,H,MAPS,ITEMS,type State} from '@/lib/game';
export const COLORS=['#39aeff','#ffac45','#ad80f7','#fa7cad'];
export default function Arena({state,myId,direction,ping}:{state:State;myId:string;direction:RefObject<number>;ping:number}){
 const canvas=useRef<HTMLCanvasElement>(null),latest=useRef(state),latency=useRef(ping);latest.current=state;latency.current=ping;
 useEffect(()=>{let frame=0;const presentation=new ArenaPresentation(myId);let accepted:State|null=null;const c=canvas.current!,g=c.getContext('2d')!;const tile=56;
 const round=(x:number,y:number,w:number,h:number,r:number,fill:string)=>{g.fillStyle=fill;g.beginPath();g.roundRect(x,y,w,h,r);g.fill();};
 const circle=(x:number,y:number,r:number,fill:string)=>{g.fillStyle=fill;g.beginPath();g.arc(x,y,r,0,Math.PI*2);g.fill();};
 function draw(){const s=latest.current,m=MAPS[s.map],now=Date.now(),at=performance.now();if(s!==accepted){presentation.accept(s,at,direction.current,latency.current);accepted=s;}const rendered=presentation.frame(at,direction.current);g.clearRect(0,0,c.width,c.height);
 for(let y=0;y<H;y++)for(let x=0;x<W;x++){const px=x*tile,py=y*tile,t=s.tiles[y*W+x];round(px,py,tile,tile,0,m.floor);if((x+y)%2===0)round(px+1,py+1,tile-2,tile-2,3,'#ffffff12');g.strokeStyle='#24534312';g.strokeRect(px,py,tile,tile);if(t===1){round(px+3,py+9,50,46,9,'#28495555');round(px+3,py+2,50,46,9,m.wall);round(px+7,py+5,42,15,5,'#ffffff28');}if(t===2){round(px+5,py+11,46,43,7,'#64523655');round(px+4,py+4,48,44,7,m.crate);round(px+8,py+8,40,7,3,'#ffffff55');g.strokeStyle='#75472140';g.lineWidth=3;g.strokeRect(px+12,py+20,32,21);g.beginPath();g.moveTo(px+12,py+21);g.lineTo(px+44,py+40);g.stroke();}}
 for(const [key,item] of Object.entries(s.items)){const i=Number(key),x=i%W*tile+28,y=Math.floor(i/W)*tile+28;round(x-20,y-20,40,40,12,'#ffffffdd');g.font='26px sans-serif';g.textAlign='center';g.fillText(ITEMS.find(t=>t.id===item)?.icon||'?',x,y+9);}
 for(const b of s.bombs){const x=b.x*tile+28,y=b.y*tile+30,r=18+Math.sin(now/100)*1.5;circle(x,y+8,20,'#19476d30');const gr=g.createRadialGradient(x-6,y-8,1,x,y,23);gr.addColorStop(0,'#8af5ff');gr.addColorStop(1,'#008ceb');circle(x,y,r,gr as unknown as string);circle(x-6,y-8,5,'#ffffffbb');round(x-4,y-23,8,7,2,'#006fae');}
 for(const b of s.blasts){if(b.until<s.time)continue;const x=b.x*tile,y=b.y*tile;round(x+1,y+1,54,54,16,'#27cafaad');round(x+6,y+19,44,18,8,'#c7f9ff');round(x+19,y+6,18,44,8,'#c7f9ff');}
 for(const p of [...s.players].sort((a,b)=>a.y-b.y)){if(!p.alive)continue;const pos=rendered[p.id]??{x:p.px??p.x,y:p.py??p.y,dir:p.dir,walking:false};const stride=pos.walking?Math.sin(at/65)*3:0;const x=pos.x*tile+28,y=pos.y*tile+31-Math.abs(stride)*.4;
 g.fillStyle='#264b6440';g.beginPath();g.ellipse(x,y+16,19,8,0,0,Math.PI*2);g.fill();const color=COLORS[p.color%4];round(x-15,y+8+stride,11,12,5,color);round(x+4,y+8-stride,11,12,5,color);const grad=g.createRadialGradient(x-7,y-10,2,x,y,26);grad.addColorStop(0,'#ffffff');grad.addColorStop(.25,color);grad.addColorStop(1,color);g.fillStyle=grad;g.beginPath();g.ellipse(x,y-2,21,23,0,0,Math.PI*2);g.fill();round(x-14,y-5,28,19,9,'#fff4df');circle(x-6,y+1,2.5,'#24384f');circle(x+6,y+1,2.5,'#24384f');g.strokeStyle='#805540';g.lineWidth=1.5;g.beginPath();g.arc(x,y+5,4,0,Math.PI);g.stroke();
 if(p.bubble||p.shield>s.time){g.strokeStyle=p.bubble?'#b9faff':'#ffe479';g.lineWidth=3;circle(x,y-2,28,p.bubble?'#6bcbfa55':'#fff17a22');g.stroke();}
 g.font='bold 12px sans-serif';g.textAlign='center';g.lineWidth=3;g.strokeStyle='#ffffff';g.strokeText(p.name,x,y-31);g.fillStyle='#153759';g.fillText(p.name,x,y-31);if(p.id===myId){g.fillStyle='#fff';g.beginPath();g.moveTo(x-5,y-49);g.lineTo(x+5,y-49);g.lineTo(x,y-42);g.fill();}}
 frame=requestAnimationFrame(draw);}
 draw();return()=>cancelAnimationFrame(frame);
 },[myId]);
 return <canvas ref={canvas} width={W*56} height={H*56} aria-label="물풍선 대전 맵. 방향키 또는 터치 방향 패드로 이동하세요."/>;
}

