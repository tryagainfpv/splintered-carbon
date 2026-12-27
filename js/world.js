// What Infini-Rally's physics (physics.js) asks of the world, answered from this arena.
import {ground,solids,rounds,walls,corners,ver,barrels} from './arena.js';
import {clamp} from './util.js';
const UP=.3;
export const groundHeight=(x,z,y)=>ground(x,z,(y??3)+UP),heightBase=(x,z)=>ground(x,z,3);
export const roadDist=()=>0,roadKind=()=>1,forestAt=()=>0,halfW=()=>9;
export function normalAt(x,z,out,y){const e=.35,Y=(y??3)+UP,g=ground(x,z,Y),d=(a,b)=>{const p=a-g,q=g-b;if(Math.abs(p)>.5&&Math.abs(q)>.5)return 0;return Math.abs(p)>.5?2*q:Math.abs(q)>.5?2*p:p+q};
  const a=d(ground(x+e,z,Y),ground(x-e,z,Y)),b=d(ground(x,z+e,Y),ground(x,z-e,Y)),l=1/Math.hypot(a,2*e,b);return out.set(-a*l,2*e*l,-b*l)}
let seen=-1,wallObs,boxObs,roundObs,barrelObs;
function learn(){seen=ver;
  wallObs=walls.map((a,i)=>{const p=corners[(i+7)%8],q=corners[i],x=(p[0]+q[0])/2,z=(p[1]+q[1])/2;return{box:1,rail:1,x:x+a[0]*3,z:z+a[1]*3,yaw:Math.atan2(-a[1],a[0]),hx:3,hz:Math.hypot(p[0]-q[0],p[1]-q[1])/2+2,y0:-20,y1:90,a}});
  boxObs=solids.map(s=>({box:1,x:s.x,z:s.z,yaw:s.yaw,hx:s.hx,hz:s.hz,y0:0,y1:0,s,rail:s.k==='rail'?1:0}));roundObs=rounds.map(o=>({x:o.x,z:o.z,r:o.r,y0:o.y0,y1:o.y1}));
  barrelObs=barrels.map(b=>({x:b.x,z:b.z,r:b.r,y0:b.y,y1:b.y+1.3,brk:3,loss:.25,kind:'barrel',b}))}
export function obstaclesNear(x,z,r,out){out.length=0;if(seen!==ver)learn();
  if(x<320)for(const o of wallObs)if(x*o.a[0]+z*o.a[1]>o.a[2]-r)out.push(o);
  for(const o of boxObs){const s=o.s,dx=x-s.x,dz=z-s.z,m=s.r+r;if(dx*dx+dz*dz>m*m)continue;const lx=dx*s.c-dz*s.s,lz=dx*s.s+dz*s.c;if(Math.abs(lx)>s.hx+r||Math.abs(lz)>s.hz+r)continue;
    // a ramp is only a wall where it stands taller than the car beside it
    const qx=clamp(lx,-s.hx,s.hx),qz=clamp(lz,-s.hz,s.hz),t=s.a+(s.b-s.a)*(qz+s.hz)/(2*s.hz);o.y1=t-.22;
    // where a ramp or another deck meets this edge, it is not a wall for a car that is nearly up: look at the ground just outside the nearest edge
    {const ex=lx-qx,ez=lz-qz,el=Math.hypot(ex,ez);if(el>.01){const px=qx+ex/el*.5,pz=qz+ez/el*.5,g=ground(s.x+px*s.c+pz*s.s,s.z-px*s.s+pz*s.c,t+.4);if(g>t-.55)o.y1=t-1.9}}o.y0=s.thick?t-s.thick:s.y0;out.push(o)}
  for(const o of roundObs)if(Math.abs(x-o.x)<o.r+r&&Math.abs(z-o.z)<o.r+r)out.push(o);
  for(const o of barrelObs)if(!o.b.gone&&Math.abs(x-o.x)<r&&Math.abs(z-o.z)<r){o.gone=false;out.push(o)}
  return out}
