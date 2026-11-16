// Shared continuous movement for server simulation and client prediction.
export type MotionBody={x:number;y:number;px?:number;py?:number;dir:number;speed:number;kick:boolean};
export type MotionWorld={tiles:number[];bombs:{x:number;y:number}[]};
export const movementSpeed=(speed:number)=>4.8+speed*.65;
const vectors=[[0,-1],[1,0],[0,1],[-1,0]];
const blocked=(s:MotionWorld,x:number,y:number)=>x<0||y<0||x>=13||y>=11||s.tiles[y*13+x]!==0;
export function moveBody(s:MotionWorld,p:MotionBody,dir:number,dt:number){
 p.px??=p.x;p.py??=p.y;
 if(dir<0||dir>3||dt<=0)return;
 p.dir=dir;let distance=movementSpeed(p.speed)*Math.min(dt,100)/1000;
 const [dx,dy]=vectors[dir],horizontal=dx!==0;
 // Gently align to a corridor before turning, instead of rejecting the input.
 const cross=horizontal?p.py:p.px,targetCross=Math.round(cross),align=targetCross-cross;
 if(Math.abs(align)>.0001){const n=Math.sign(align)*Math.min(Math.abs(align),distance);if(horizontal)p.py+=n;else p.px+=n;distance-=Math.abs(n);}
 for(let guard=0;guard<3&&distance>.00001;guard++){
  const current=horizontal?p.px:p.py,sign=horizontal?dx:dy;
  const target=sign>0?Math.floor(current+.00001)+1:Math.ceil(current-.00001)-1;
  const tx=horizontal?target:Math.round(p.px),ty=horizontal?Math.round(p.py):target;
  if(blocked(s,tx,ty))break;
  const bomb=s.bombs.find(b=>b.x===tx&&b.y===ty);
  // A player can leave the balloon underneath them, but cannot re-enter it.
  if(bomb&&!(Math.round(p.px)===tx&&Math.round(p.py)===ty)){
   if(!p.kick||blocked(s,tx+dx,ty+dy)||s.bombs.some(b=>b.x===tx+dx&&b.y===ty+dy))break;
   bomb.x+=dx;bomb.y+=dy;
  }
  const step=Math.min(Math.abs(target-current),distance);
  if(horizontal)p.px+=sign*step;else p.py+=sign*step;
  distance-=step;
 }
 p.x=Math.round(p.px);p.y=Math.round(p.py);
}
export function projectedBody(s:MotionWorld,p:MotionBody,dir:number,dt:number){
 const copy={...p},world={tiles:s.tiles,bombs:s.bombs.map(b=>({...b}))};
 for(let t=0;t<Math.min(dt,400);t+=16)moveBody(world,copy,dir,Math.min(16,dt-t));
 return copy;
}
