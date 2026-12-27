// The Kiln: a dead carbon-fibre plant. What is solid, how high the ground is, and what stops a bullet.
// Nothing here draws anything (see arenaart.js), so the game rules can be tested without a screen.
import {clamp,sstep} from './util.js';

export const EDGE=108;                       // distance from the middle to each of the eight outer walls
const PIT=34,DEEP=7;                         // the bowl in the middle
export const SLAG=8.5;                       // radius of the molten resin at the bottom of it
const AX=[];for(let i=0;i<8;i++)AX.push([Math.cos(i*Math.PI/4+Math.PI/8),Math.sin(i*Math.PI/4+Math.PI/8)]);
export const walls=AX;
// the firing range for the tutorial stands well away from the plant, past x=320: a flat walled yard
export const RANGE={x:420,w:42,z:90},far=x=>x>320;
export function edge(x,z){if(x>320)return EDGE+Math.max(Math.abs(x-RANGE.x)-RANGE.w,Math.abs(z)-RANGE.z);let m=-1e9;for(const a of AX){const d=x*a[0]+z*a[1];if(d>m)m=d}return m}
// bare ground, before anything is built on it: a bowl in the middle and a bank up to the walls
export function floor(x,z){if(x>320)return 0;
  const r=Math.hypot(x,z),b=edge(x,z)-(EDGE-13);
  let y=0;
  if(r<PIT)y-=DEEP/2*(1+Math.cos(Math.PI*Math.max(0,r-5)/(PIT-5)));
  if(b>0)y+=b*b/169*6;
  return y;
}

// Solids. x,z: middle. yaw: which way local +z points. hx,hz: half sizes. y0: underside. a,b: height of the top at the -z and +z ends.
// thick: the underside follows the top (a ramp you can drive beneath). k: what it is made of, for the artist.
export const solids=[],rounds=[];
function box(k,x,z,hx,hz,y0,a,b=a,yaw=0,o={}){const s={k,x,z,hx,hz,y0,a,b,yaw,c:Math.cos(yaw),s:Math.sin(yaw),r:Math.hypot(hx,hz),...o};solids.push(s);return s}
const post=(k,x,z,r,y0,y1)=>rounds.push({k,x,z,r,y0,y1});
const E=Math.PI/2;

// ---- middle: a tower over the bowl, reached by two ramps
box('deck',0,0,9,9,3,3.6);
box('deck',21.8,0,4.5,13,0,0,3.6,-E,{thick:.6});
box('deck',-21.8,0,4.5,13,0,0,3.6,E,{thick:.6});
for(const x of[-7.6,7.6])for(const z of[-7.6,7.6])box('steel',x,z,.8,.8,-8,3);
// kickers on the north and south rims, for jumping the whole bowl
box('kick',14,40,5,6,0,0,3,Math.PI);box('kick',-14,-40,5,6,0,0,3,0);

// ---- north: the press hall. Drive through it, or climb on the roof
const HZ=66;
for(const z of[HZ-13,HZ+13]){box('wall',-23,z,5,.6,0,8.6);box('wall',0,z,8,.6,0,8.6);box('wall',23,z,5,.6,0,8.6);box('wall',-13,z,5,.6,5.6,8.6);box('wall',13,z,5,.6,5.6,8.6)}
for(const x of[-27.4,27.4]){box('wall',x,HZ-9.4,.6,3.1,0,8.6);box('wall',x,HZ+9.4,.6,3.1,0,8.6);box('wall',x,HZ,.6,6.4,5.6,8.6)}
box('roof',0,HZ,28,13.6,8.6,9.2);
for(const x of[-9,9])box('press',x,HZ,2.2,2.2,0,8.6);
box('deck',-45.5,HZ,4.6,17.6,0,0,9.2,E,{thick:.7});
box('kick',25,HZ,4.5,3,9.2,9.2,10.2,E);

// ---- east: the skyway. A deck on legs with a landing pad facing the hall roof
box('deck',62,HZ-3,16,8,6,6.6);
box('deck',72,10,6,45,6,6.6);
box('deck',72,-53,6,18,0,0,6.6,0,{thick:.7});
for(const z of[44,22,0,-22])for(const x of[67,77])box('steel',x,z,.7,.7,0,6);
for(const[x,z]of[[48,57],[48,69],[60,69]])box('steel',x,z,.7,.7,0,6);
box('rail',77.6,10,.4,45,6.6,7.6);
box('deck',58,-8,4,8,0,0,6.6,E,{thick:.7,steep:1});

// ---- south: the container yard
const con=(x,z,yaw,n=1,c=0)=>box('box'+c,x,z,1.3,6.1,0,2.7*n,2.7*n,yaw,{n});
con(-44,-58,0,2,0);con(-44,-73,0,1,1);con(-34,-52,E,1,2);con(-31,-66,0,2,1);con(-31,-80,.12,1,0);
con(-18,-58,E,2,3);con(-18,-72,E,1,0);con(-14,-86,E,2,2);con(-4,-66,0,1,1);con(8,-76,0,2,0);con(8,-61,.1,1,3);
con(21,-68,E,2,1);con(22,-82,E,1,2);con(36,-60,0,1,0);con(36,-75,0,2,3);con(48,-68,E,1,1);con(50,-84,-.5,2,2);
box('kick',-4,-54,2.4,5.6,0,0,2.7,Math.PI);

// ---- west: the loading dock, the resin silos, and two kickers
box('dock',-80,-6,9,19,0,2.4);
box('kick',-80,-31,9,6,0,0,2.4,0);box('kick',-80,19,9,6,0,0,2.4,Math.PI);
box('crate',-84,-14,2,2,2.4,4.6);box('crate',-76,4,2,2,2.4,4.6);
for(const z of[36,49,62])post('silo',-84,z,5,floor(-84,z)-1,17);
box('kick',-52,-24,4,6,0,0,2.6,.5);box('kick',-50,24,4,6,0,0,2.6,2.6);
// loose cover
for(const[x,z,w]of[[40,-38,.3],[-40,-38,-.4],[42,32,.7],[-44,42,-.2],[50,14,1.2],[-58,0,.1],[20,-50,E],[-20,48,E+.2]])box('block',x,z,.7,2.6,0,1.3,1.3,w);
for(const[x,z]of[[46,-22],[-46,-4],[34,46]])post('stack',x,z,1.7,0,9);

// ---- the firing range
const GX=RANGE.x;for(const q of[-1,1]){box('wall',GX+q*(RANGE.w+.6),0,.6,RANGE.z+1.2,0,5.4);box('wall',GX,q*(RANGE.z+.6),RANGE.w,.6,0,q>0?8:5.4)}
export const gates=[[GX-4.5,-58],[GX+4.5,-43],[GX-4,-28]],BOX=[GX,-13],PYLON=[GX,4];
for(const[x,z]of gates)for(const q of[-4.6,4.6])post('gate',x+q,z,.35,0,5);
post('pylon',PYLON[0],PYLON[1],.9,0,3);
for(const q of[-1,1])for(let i=0;i<4;i++)box('block',GX+q*30,20+i*18,.7,2.6,0,1.3);
for(const[x,z]of[[GX-20,70],[GX+20,70]])box('box'+(x>GX?1:2),x,z,1.3,6.1,0,2.7,2.7,E,{n:1});
// what lies on it. The first is for the lesson, the rest appear once the lessons are over
export const tutPads=[['seek',0,22],['heal',-34,-60],['armor',34,-60],['fire',-34,-42],['ammo',34,-42],['rail',-34,-24],['mine',34,-24],['emp',-34,-6],['acid',34,-6],['jav',-34,12],['bash',34,12],['turbo',34,-76]].map(([k,x,z],i)=>({i,k,k0:k,x:GX+x,z,y:0,back:0}));
// keeps a flying thing inside whichever yard it is in
export function inside(p,m){if(far(p.x)){p.x=clamp(p.x,GX-RANGE.w+m,GX+RANGE.w-m);p.z=clamp(p.z,-RANGE.z+m,RANGE.z-m)}else{const e=edge(p.x,p.z);if(e>EDGE-m){p.x*=(EDGE-m)/e;p.z*=(EDGE-m)/e}}}

// Barrels: shoot one and it goes up
export const barrels=[[22,36],[23.5,37.5],[-23,-37],[-38,-44],[-24,-62],[1,-70],[28,-73],[43,-66],[56,-30],[80,-30],[60,30],[-70,30],[-66,-20],[-72,6],[-18,58],[18,74],[5,70],[-60,54]].map(([x,z],i)=>({i,x,z,r:.62,y:0,gone:0}));

const inR=(s,x,z)=>{const dx=x-s.x,dz=z-s.z;s.lx=dx*s.c-dz*s.s;s.lz=dx*s.s+dz*s.c;return Math.abs(s.lx)<=s.hx&&Math.abs(s.lz)<=s.hz};
const top=(s,lz)=>s.a+(s.b-s.a)*(lz+s.hz)/(2*s.hz);
// the ground under a point: the highest surface that is not above y
const GC=6,GN=40,grid=[];
let yard=null;
function here(x,z){if(x>320)return yard||(yard=solids.filter(s=>s.x>320));const i=Math.floor(x/GC)+GN/2,j=Math.floor(z/GC)+GN/2;if(i<0||j<0||i>=GN||j>=GN)return[];const k=i*GN+j;return grid[k]||(grid[k]=solids.filter(s=>Math.hypot(s.x-(i-GN/2+.5)*GC,s.z-(j-GN/2+.5)*GC)<s.r+GC*.71))}
export function ground(x,z,y=99){let h=floor(x,z);for(const s of here(x,z)){if(s.a>y&&s.b>y)continue;if(Math.abs(x-s.x)>s.r||Math.abs(z-s.z)>s.r||!inR(s,x,z))continue;const t=top(s,s.lz);if(t<=y&&t>h)h=t}return h}
for(const b of barrels)b.y=ground(b.x,b.z,1);

// Push a circle standing at height y (its underside) out of every wall. Calls hit(nx,nz,depth) for each.
export function push(x,y,z,r,step,tall,hit){
  const e=edge(x,z)+r-EDGE;if(e>0&&x<320)for(const a of AX){const d=x*a[0]+z*a[1]+r-EDGE;if(d>0)hit(-a[0],-a[1],d)}
  for(const s of solids){
    if(Math.abs(x-s.x)>s.r+r||Math.abs(z-s.z)>s.r+r)continue;
    const inside=inR(s,x,z),lx=s.lx,lz=s.lz,qx=clamp(lx,-s.hx,s.hx),qz=clamp(lz,-s.hz,s.hz),t=top(s,qz),under=s.thick?t-s.thick:s.y0;
    if(t<=y+step||under>=y+tall)continue;
    let nx,nz,d;
    if(!inside){nx=lx-qx;nz=lz-qz;const l=Math.hypot(nx,nz);if(l>=r)continue;nx/=l;nz/=l;d=r-l}
    else{const ax=s.hx-Math.abs(lx),az=s.hz-Math.abs(lz);if(ax<az){nx=Math.sign(lx)||1;nz=0;d=ax+r}else{nx=0;nz=Math.sign(lz)||1;d=az+r}}
    hit(nx*s.c+nz*s.s,-nx*s.s+nz*s.c,d);
  }
  for(const o of rounds){if(y>o.y1||y+tall<o.y0)continue;const dx=x-o.x,dz=z-o.z,l=Math.hypot(dx,dz)||1;if(l<o.r+r)hit(dx/l,dz/l,o.r+r-l)}
}

// How far along a line (0 to 1) it first meets something solid; 2 if it never does.
export function ray(ax,ay,az,bx,by,bz){
  let best=2;const dx=bx-ax,dy=by-ay,dz=bz-az,len=Math.hypot(dx,dy,dz);
  for(const s of solids){
    const px=ax-s.x,pz=az-s.z,t=clamp(-(px*dx+pz*dz)/(dx*dx+dz*dz+1e-9),0,1),cx=px+dx*t,cz=pz+dz*t;if(cx*cx+cz*cz>s.r*s.r)continue;
    const ox=px*s.c-pz*s.s,oz=px*s.s+pz*s.c,ux=dx*s.c-dz*s.s,uz=dx*s.s+dz*s.c,m=(s.b-s.a)/(2*s.hz);let lo=0,hi=1;
    // inside means f+g*t<=0 for all six faces
    const cut=(f,g)=>{if(Math.abs(g)<1e-9){if(f>0)hi=-1}else{const q=-f/g;if(g>0){if(q<hi)hi=q}else if(q>lo)lo=q}};
    cut(ox-s.hx,ux);cut(-ox-s.hx,-ux);cut(oz-s.hz,uz);cut(-oz-s.hz,-uz);cut(ay-s.a-m*(oz+s.hz),dy-m*uz);
    if(s.thick)cut(s.a-s.thick+m*(oz+s.hz)-ay,m*uz-dy);else cut(s.y0-ay,-dy);
    if(lo<=hi&&lo<best)best=lo;
  }
  for(const o of rounds){const px=ax-o.x,pz=az-o.z,A=dx*dx+dz*dz,B=px*dx+pz*dz,C=px*px+pz*pz-o.r*o.r,D=B*B-A*C;if(D<0||A<1e-9)continue;const t=(-B-Math.sqrt(D))/A,y=ay+dy*t;if(t>=0&&t<best&&y<o.y1&&y>o.y0)best=t}
  const n=Math.ceil(len/3);for(let i=1;i<=n;i++){const t=i/n;if(t>=best)break;const x=ax+dx*t,z=az+dz*t;if(ay+dy*t<floor(x,z)-.05||edge(x,z)>EDGE){best=t;break}}
  return best;
}
export const clear=(a,b,h=1)=>ray(a.x,a.y+h,a.z,b.x,b.y+h,b.z)>=1;

// ---- where things appear
export const pads=[['rail',0,0],['heal',0,22],['ammo',-25,17],['fire',25,-17],['seek',44,-44],['seek',-60,-50],['mine',-31,-59],['acid',1,-60],['heal',15,-75],['fire',29,-66],['emp',72,-20],['turbo',72,20],['jav',66,63],['heal',62,40],['seek',0,60],['fire',-16,70],['bash',16,66],['rail',-6,72,20],['acid',-46,52],['heal',-80,-6],['emp',-80,8],['turbo',-62,-10],['jav',-66,42],['bash',48,2],['turbo',10,46],['turbo',-10,-52],['seek',90,-8],['heal',84,-62],['acid',-88,-44],['armor',-24,-28],['armor',46,14],['armor',-42,80],['armor',88,-40],['armor',0,-6,8],['heal',-44,-20],['heal',34,58],['heal',-92,16]]
  .map(([k,x,z,y],i)=>({i,k,k0:k,x,z,y:ground(x,z,y||(k==='rail'||y===8||x===72||x===-80||x===66?8:1)),back:0}));
export const spawns=[];for(let i=0;i<16;i++){const a=i/16*Math.PI*2+.2,r=[88,74,90,80][i%4];let x=Math.cos(a)*r,z=Math.sin(a)*r;let best=[1e9,x,z];for(let k=0;k<200;k++){const q=k*.35,X=x+Math.cos(k*2.4)*q*.35,Z=z+Math.sin(k*2.4)*q*.35;if(edge(X,Z)>98)continue;let bad=0;push(X,floor(X,Z),Z,4,.5,3,()=>bad++);if(!bad&&ground(X,Z,3)<=floor(X,Z)+.1){best=[0,X,Z];break}}if(!best[0])spawns.push({x:best[1],z:best[2],yaw:Math.atan2(-best[1],-best[2])})}

// ---- finding a way around at ground level, for the bots
const C=3.5,N=Math.ceil(EDGE*2/C)+2,cell=v=>clamp(Math.floor(v/C+N/2),0,N-1),mid=i=>(i-N/2+.5)*C,cost=new Float32Array(N*N);
for(let i=0;i<N;i++)for(let j=0;j<N;j++){const x=mid(i),z=mid(j),k=i*N+j;if(edge(x,z)>EDGE-3){cost[k]=1e9;continue}let c=1;const y=floor(x,z);push(x,y,z,1.7,.5,2.2,()=>c=1e9);if(c<9&&ground(x,z,y+1.2)>y+.35)c=1e9;if(Math.hypot(x,z)<SLAG+3)c=1e9;else if(Math.hypot(x,z)<PIT)c+=1;cost[k]=c}
for(let p=0,o=cost.slice();p<1;p++)for(let i=1;i<N-1;i++)for(let j=1;j<N-1;j++)if(o[i*N+j]<9&&(o[i*N+j-1]>1e6||o[i*N+j+1]>1e6||o[i*N+j-N]>1e6||o[i*N+j+N]>1e6))cost[i*N+j]+=2.5;
export const open=(x,z)=>cost[cell(x)*N+cell(z)]<1e6;
function near(x,z){let i=cell(x),j=cell(z);if(cost[i*N+j]<1e6)return i*N+j;for(let r=1;r<9;r++)for(let a=-r;a<=r;a++)for(let b=-r;b<=r;b++){const p=i+a,q=j+b;if(p>=0&&q>=0&&p<N&&q<N&&cost[p*N+q]<1e6)return p*N+q}return i*N+j}
const gs=new Float32Array(N*N),from=new Int32Array(N*N);
export function route(ax,az,bx,bz){
  const S=near(ax,az),T=near(bx,bz),ti=Math.floor(T/N),tj=T%N;gs.fill(1e9);from.fill(-1);gs[S]=0;const heap=[[0,S]];
  const up=e=>{let i=heap.push(e)-1;while(i){const p=(i-1)>>1;if(heap[p][0]<=heap[i][0])break;[heap[p],heap[i]]=[heap[i],heap[p]];i=p}},down=()=>{const r=heap[0],l=heap.pop();if(heap.length){heap[0]=l;let i=0;for(;;){let c=2*i+1;if(c>=heap.length)break;if(c+1<heap.length&&heap[c+1][0]<heap[c][0])c++;if(heap[i][0]<=heap[c][0])break;[heap[i],heap[c]]=[heap[c],heap[i]];i=c}}return r};
  while(heap.length){const[,k]=down();if(k===T)break;const i=Math.floor(k/N),j=k%N;for(let a=-1;a<2;a++)for(let b=-1;b<2;b++){if(!a&&!b)continue;const p=i+a,q=j+b;if(p<0||q<0||p>=N||q>=N)continue;const m=p*N+q;if(cost[m]>1e6||(a&&b&&(cost[p*N+j]>1e6||cost[i*N+q]>1e6)))continue;const g=gs[k]+cost[m]*(a&&b?1.414:1);if(g<gs[m]){gs[m]=g;from[m]=k;up([g+Math.hypot(p-ti,q-tj),m])}}}
  const out=[];for(let k=T;k>=0&&out.length<400;k=from[k])out.push([mid(Math.floor(k/N)),mid(k%N)]);return out.reverse();
}
// longer stunt lines a bot will sometimes take: over the roof and onto the skyway, or across the tower
export const stunts=[[[-66,66],[-45,66],[-20,66],[20,66],[52,64],[72,50],[72,0],[72,-40],[72,-76]],[[-38,0],[-20,0],[0,0],[20,0],[38,0]],[[38,0],[20,0],[0,0],[-20,0],[-38,0]],[[14,56],[14,48],[14,30],[14,-30],[14,-48]],[[-80,-42],[-80,-28],[-80,10],[-80,28]]];
