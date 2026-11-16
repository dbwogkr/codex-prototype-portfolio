import {moveBody,projectedBody,type MotionBody} from './motion';
import type {Player,State} from './game';
type Point={x:number;y:number;dir:number;walking:boolean};
const point=(p:MotionBody):Point=>({x:p.px??p.x,y:p.py??p.y,dir:p.dir,walking:false});
export class ArenaPresentation{
 private snapshots:{state:State;at:number}[]=[];
 private local:MotionBody|null=null;
 private correction={x:0,y:0};
 private previous=0;
 private round=0;
 constructor(private myId:string){}
 accept(state:State,at:number,dir:number,rtt:number){
  const last=this.snapshots.at(-1);
  if(last&&last.state.time>=state.time&&this.round===state.end)return;
  if(this.round!==state.end){this.snapshots=[];this.local=null;this.correction={x:0,y:0};this.round=state.end;}
  this.snapshots.push({state,at});this.snapshots=this.snapshots.slice(-16);
  const p=state.players.find(p=>p.id===this.myId);if(!p)return;
  if(!this.local){this.local={...p};return;}
  this.local.speed=p.speed;this.local.kick=p.kick;
  // Keep immediate turns while waiting for the server to acknowledge the direction.
  if(p.move!==dir&&p.alive&&!p.bubble)return;
  const future=projectedBody(state,p,p.bubble?-1:dir,Math.min(250,rtt+45));
  const dx=(future.px??future.x)-(this.local.px??this.local.x),dy=(future.py??future.y)-(this.local.py??this.local.y);
  if(Math.hypot(dx,dy)>2.5||!p.alive||p.bubble){this.local={...p};this.correction={x:0,y:0};}
  else if(Math.hypot(dx,dy)>.22)this.correction={x:dx,y:dy};
 }
 frame(at:number,dir:number):Record<string,Point>{
  const last=this.snapshots.at(-1);if(!last)return {};
  const state=last.state,dt=this.previous?Math.max(0,Math.min(50,at-this.previous)):16;this.previous=at;
  const result:Record<string,Point>={};
  for(const p of state.players){
   if(p.id===this.myId&&this.local){
    const before=point(this.local);
    if(state.phase==='playing'&&p.alive&&!p.bubble&&at-last.at<1000){
     const world={tiles:state.tiles,bombs:state.bombs.map(b=>({...b}))};
     moveBody(world,this.local,dir,dt);
     const factor=1-Math.exp(-dt/95);
     this.local.px=(this.local.px??this.local.x)+this.correction.x*factor;
     this.local.py=(this.local.py??this.local.y)+this.correction.y*factor;
     this.correction.x*=1-factor;this.correction.y*=1-factor;
     this.local.x=Math.round(this.local.px);this.local.y=Math.round(this.local.py);
    }
    const pos=point(this.local);pos.walking=dir>=0&&Math.hypot(pos.x-before.x,pos.y-before.y)>.001;result[p.id]=pos;
   }else result[p.id]=this.remote(p,at);
  }
  return result;
 }
 private remote(p:Player,at:number):Point{
  const last=this.snapshots.at(-1)!;
  const renderTime=last.state.time+Math.max(0,at-last.at)-140;
  let a=this.snapshots[0],b=last;
  for(const s of this.snapshots){if(s.state.time<=renderTime)a=s;if(s.state.time>=renderTime){b=s;break;}}
  const pa=a.state.players.find(x=>x.id===p.id)??p,pb=b.state.players.find(x=>x.id===p.id)??p;
  const from=point(pa),to=point(pb);
  if(renderTime>last.state.time){const future=projectedBody(last.state,p,p.bubble||!p.alive?-1:p.move,Math.max(0,Math.min(120,renderTime-last.state.time)));return {...point(future),walking:p.move>=0&&!p.bubble};}
  if(a===b)return {...from,walking:pa.move>=0&&!pa.bubble};
  const f=Math.max(0,Math.min(1,(renderTime-a.state.time)/(b.state.time-a.state.time)));
  return {x:from.x+(to.x-from.x)*f,y:from.y+(to.y-from.y)*f,dir:pb.dir,walking:Math.hypot(to.x-from.x,to.y-from.y)>.01};
 }
}
