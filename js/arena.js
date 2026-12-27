// Whichever arena is up: what is solid, how high the ground is, and what stops a bullet. The layouts are in maps.js.
// Nothing here draws anything (see arenaart.js), so the game rules can be tested without a screen.
import {clamp} from './util.js';
import {MAPS,MAPKEYS,WATER,DISH,PLAN} from './maps.js';
export {MAPS,MAPKEYS,WATER,DISH,PLAN};

export const EDGE=118;                       // edge() reaches this at the outer walls, whatever shape the arena is
export let map='',ver=0,walls=[],corners=[],solids=[],rounds=[],barrels=[],spots=[],spawns=[],stunts=[],pit=0,spirals=[];
let M=null,grid=[],cost=null;
// the firing range for the tutorial stands well away from the plant, past x=320: a flat walled yard
export const RANGE={x:420,w:42,z:90},far=x=>x>320;
export function edge(x,z){if(x>320)return EDGE+Math.max(Math.abs(x-RANGE.x)-RANGE.w,Math.abs(z)-RANGE.z);let m=-1e9;for(const a of walls){const d=x*a[0]+z*a[1]-a[2];if(d>m)m=d}return m+EDGE}
// bare ground, before anything is built on it, with a bank up to the walls
export const floor=(x,z)=>x>320?0:M.floor(x,z,edge(x,z)-(EDGE-13));

// Solids. x,z: middle. yaw: which way local +z points. hx,hz: half sizes. y0: underside. a,b: height of the top at the -z and +z ends.
// thick: the underside follows the top (a ramp you can drive beneath). k: what it is made of, for the artist.
function box(k,x,z,hx,hz,y0,a,b=a,yaw=0,o={}){const s={k,x,z,hx,hz,y0,a,b,yaw,c:Math.cos(yaw),s:Math.sin(yaw),r:Math.hypot(hx,hz),...o};solids.push(s);return s}
const post=(k,x,z,r,y0,y1)=>rounds.push({k,x,z,r,y0,y1});
// A spiral ramp round a tower. It starts on the ground at angle a0 (0 is +x, a quarter turn is +z), climbs k metres for each radian, and
// after `climb` radians runs on level for `flat` more. r0, r1: inner and outer edge
const TAU=Math.PI*2,spiral=o=>{o.top=o.climb*o.k;o.end=o.climb+o.flat;o.th=.5;spirals.push(o);return o};
export const coil=(o,q)=>Math.min(q,o.climb)*o.k;
function onCoil(o,x,z,f){const dx=x-o.x,dz=z-o.z,r=Math.hypot(dx,dz);if(r<o.r0||r>o.r1)return;let q=(Math.atan2(dz,dx)-o.a0)%TAU;if(q<0)q+=TAU;for(;q<=o.end;q+=TAU)f(coil(o,q))}
const E=Math.PI/2;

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

const inR=(s,x,z)=>{const dx=x-s.x,dz=z-s.z;s.lx=dx*s.c-dz*s.s;s.lz=dx*s.s+dz*s.c;return Math.abs(s.lx)<=s.hx&&Math.abs(s.lz)<=s.hz};
const top=(s,lz)=>s.a+(s.b-s.a)*(lz+s.hz)/(2*s.hz);
// the ground under a point: the highest surface that is not above y
const GC=6,GN=48;
let yard=null;
function here(x,z){if(x>320)return yard||(yard=solids.filter(s=>s.x>320));const i=Math.floor(x/GC)+GN/2,j=Math.floor(z/GC)+GN/2;if(i<0||j<0||i>=GN||j>=GN)return[];const k=i*GN+j;return grid[k]||(grid[k]=solids.filter(s=>Math.hypot(s.x-(i-GN/2+.5)*GC,s.z-(j-GN/2+.5)*GC)<s.r+GC*.71))}
export function ground(x,z,y=99){let h=floor(x,z);for(const s of here(x,z)){if(s.a>y&&s.b>y)continue;if(Math.abs(x-s.x)>s.r||Math.abs(z-s.z)>s.r||!inR(s,x,z))continue;const t=top(s,s.lz);if(t<=y&&t>h)h=t}if(x<320)for(const o of spirals)onCoil(o,x,z,t=>{if(t<=y&&t>h)h=t});return h}

// Push a circle standing at height y (its underside) out of every wall. Calls hit(nx,nz,depth) for each.
export function push(x,y,z,r,step,tall,hit){
  const e=edge(x,z)+r-EDGE;if(e>0&&x<320)for(const a of walls){const d=x*a[0]+z*a[1]+r-a[2];if(d>0)hit(-a[0],-a[1],d)}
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
  for(const o of spirals){const A=dx*dx+dz*dz,t0=clamp(-((ax-o.x)*dx+(az-o.z)*dz)/(A+1e-9),0,1);if(Math.hypot(ax+dx*t0-o.x,az+dz*t0-o.z)>o.r1||Math.min(ay,by)>o.top+.1)continue;const n=Math.ceil(len/.8);let p=ay;for(let i=1;i<=n;i++){const t=i/n;if(t>=best)break;const y=ay+dy*t;let hit=0;onCoil(o,ax+dx*t,az+dz*t,h=>{const lo=h-o.th;if((p>=h&&y<h)||(p<=lo&&y>lo)||(y>lo&&y<h))hit=1});if(hit){best=t;break}p=y}}
  const n=Math.ceil(len/3);for(let i=1;i<=n;i++){const t=i/n;if(t>=best)break;const x=ax+dx*t,z=az+dz*t;if(ay+dy*t<floor(x,z)-.05||edge(x,z)>EDGE){best=t;break}}
  return best;
}
export const clear=(a,b,h=1)=>ray(a.x,a.y+h,a.z,b.x,b.y+h,b.z)>=1;

// ---- pickups. There are always this many in play. What each one is, and which of the arena's spots it lies on, is drawn at random
export const pads=Array.from({length:26},(_,i)=>({i,k:'seek',s:-1,x:0,y:-50,z:0,back:1,nk:'',ns:-1,ch:-9}));
export function lay(p,k,s){const q=spots[s];if(!q)return;p.k=k;p.s=s;p.x=q[0];p.z=q[1];p.y=q[2];p.back=0;p.nk='';p.ns=-1}

// ---- finding a way around at ground level, for the bots
const C=3.5,N=80,cell=v=>clamp(Math.floor(v/C+N/2),0,N-1),mid=i=>(i-N/2+.5)*C;
function survey(){cost=new Float32Array(N*N);
for(let i=0;i<N;i++)for(let j=0;j<N;j++){const x=mid(i),z=mid(j),k=i*N+j;if(edge(x,z)>EDGE-3){cost[k]=1e9;continue}let c=1;const y=floor(x,z);push(x,y,z,1.7,.5,2.2,()=>c=1e9);if(c<9&&ground(x,z,y+1.2)>y+.35)c=1e9;if(pit){const r=Math.hypot(x,z);if(r<pit+3)c=1e9;else if(r<34)c+=1}cost[k]=c}
for(let p=0,o=cost.slice();p<1;p++)for(let i=1;i<N-1;i++)for(let j=1;j<N-1;j++)if(o[i*N+j]<9&&(o[i*N+j-1]>1e6||o[i*N+j+1]>1e6||o[i*N+j-N]>1e6||o[i*N+j+N]>1e6))cost[i*N+j]+=2.5}
export const open=(x,z)=>cost[cell(x)*N+cell(z)]<1e6;
function near(x,z){let i=cell(x),j=cell(z);if(cost[i*N+j]<1e6)return i*N+j;for(let r=1;r<9;r++)for(let a=-r;a<=r;a++)for(let b=-r;b<=r;b++){const p=i+a,q=j+b;if(p>=0&&q>=0&&p<N&&q<N&&cost[p*N+q]<1e6)return p*N+q}return i*N+j}
const gs=new Float32Array(N*N),from=new Int32Array(N*N);
export function route(ax,az,bx,bz){
  const S=near(ax,az),T=near(bx,bz),ti=Math.floor(T/N),tj=T%N;gs.fill(1e9);from.fill(-1);gs[S]=0;const heap=[[0,S]];
  const up=e=>{let i=heap.push(e)-1;while(i){const p=(i-1)>>1;if(heap[p][0]<=heap[i][0])break;[heap[p],heap[i]]=[heap[i],heap[p]];i=p}},down=()=>{const r=heap[0],l=heap.pop();if(heap.length){heap[0]=l;let i=0;for(;;){let c=2*i+1;if(c>=heap.length)break;if(c+1<heap.length&&heap[c+1][0]<heap[c][0])c++;if(heap[i][0]<=heap[c][0])break;[heap[i],heap[c]]=[heap[c],heap[i]];i=c}}return r};
  while(heap.length){const[,k]=down();if(k===T)break;const i=Math.floor(k/N),j=k%N;for(let a=-1;a<2;a++)for(let b=-1;b<2;b++){if(!a&&!b)continue;const p=i+a,q=j+b;if(p<0||q<0||p>=N||q>=N)continue;const m=p*N+q;if(cost[m]>1e6||(a&&b&&(cost[p*N+j]>1e6||cost[i*N+q]>1e6)))continue;const g=gs[k]+cost[m]*(a&&b?1.414:1);if(g<gs[m]){gs[m]=g;from[m]=k;up([g+Math.hypot(p-ti,q-tj),m])}}}
  const out=[];for(let k=T;k>=0&&out.length<400;k=from[k])out.push([mid(Math.floor(k/N)),mid(k%N)]);return out.reverse();
}

// ---- the roads above. An arena may bring a web: places [x,z,y], and which of them join (a third number: one way only). Those at y 0 stand
// on the ground, and lead on from there. way() is route() for someone who may be up there, or wants to be
export const lofty=(x,z,y)=>!!M.web&&x<320&&y>floor(x,z)+2.2,webbed=()=>!!M.web;
function links(){const{N,J}=M.web,L=M.web.L=N.map(()=>[]),d=(a,b)=>Math.hypot(N[a][0]-N[b][0],N[a][1]-N[b][1],(N[a][2]-N[b][2])*1.5);for(const[a,b,one]of J){L[a].push([b,d(a,b)]);if(!one)L[b].push([a,d(a,b)])}for(let a=0;a<N.length;a++)for(let b=0;b<N.length;b++)if(a!==b&&!N[a][2]&&!N[b][2])L[a].push([b,d(a,b)*1.25+6]);return L}
// the stretches of road someone at p could be on: which ends they lead to, and how far those are
function onto(p,leave){const{N,J}=M.web;let best=1e9,out=[];for(const[a,b,one]of J){const A=N[a],B=N[b],dx=B[0]-A[0],dz=B[1]-A[1],t=clamp(((p[0]-A[0])*dx+(p[1]-A[1])*dz)/(dx*dx+dz*dz),0,1),y=A[2]+(B[2]-A[2])*t,D=Math.hypot(p[0]-A[0]-dx*t,p[1]-A[1]-dz*t)+Math.abs(p[2]-y)*4+(one?30:0);if(D<best){best=D;const e=k=>[k,Math.hypot(N[k][0]-p[0],N[k][1]-p[1])];out=one&&!leave?[e(a)]:[e(a),e(b)]}}return out}
export function way(ax,az,ay,bx,bz,by){const U=lofty(ax,az,ay),W=lofty(bx,bz,by);if(!U&&!W)return route(ax,az,bx,bz);const{N}=M.web,L=M.web.L||links(),feet=(x,z)=>N.map((n,i)=>[i,Math.hypot(n[0]-x,n[1]-z)*1.25]).filter(([i])=>!N[i][2]),S=U?onto([ax,az,ay],1):feet(ax,az),T=new Map(W?onto([bx,bz,by],0):feet(bx,bz));
  const g=N.map(()=>1e9),fr=N.map(()=>-1),done=new Set;for(const[i,d]of S)g[i]=d;let end=-1,eb=1e9;for(;;){let k=-1;for(let i=0;i<N.length;i++)if(!done.has(i)&&g[i]<1e9&&(k<0||g[i]<g[k]))k=i;if(k<0||g[k]>=eb)break;done.add(k);if(T.has(k)&&g[k]+T.get(k)<eb){eb=g[k]+T.get(k);end=k}for(const[b,d]of L[k])if(g[k]+d<g[b]){g[b]=g[k]+d;fr[b]=k}}
  if(end<0)return route(ax,az,bx,bz);const I=[];for(let k=end;k>=0;k=fr[k])I.unshift(k);
  // on the same stretch already: straight there
  if(U&&W&&I.length===1&&Math.hypot(ax-bx,az-bz)<g[I[0]]+T.get(I[0]))return[[ax,az,ay],[bx,bz,by]];
  const out=[[ax,az,ay]];let p=[ax,az,ay],low=!U;for(const k of I){const n=N[k];if(low&&!n[2])out.push(...route(p[0],p[1],n[0],n[1]).slice(1).map(q=>[q[0],q[1],0]));out.push(n);p=n;low=!n[2]}if(!W)out.push(...route(p[0],p[1],bx,bz).slice(1));out.push([bx,bz,by]);return out}

// ---- changing arenas. Each is worked out once and kept
const kept={},yardS=solids.slice(),yardR=rounds.slice();
export function setMap(k){if(!MAPS[k])k='kiln';if(k===map)return;map=k;ver++;M=MAPS[k];walls=M.walls;pit=M.pit||0;stunts=M.stunts;let K=kept[k];
  if(K)({corners,solids,rounds,spirals,barrels,spots,spawns,grid,cost}=K);
  else{grid=[];solids=yardS.slice();rounds=yardR.slice();spirals=[];
    corners=walls.map((a,i)=>{const b=walls[(i+1)%8],d=a[0]*b[1]-a[1]*b[0];return[(a[2]*b[1]-b[2]*a[1])/d,(b[2]*a[0]-a[2]*b[0])/d]}); // where wall i meets the next
    M.build({box,post,floor,spiral});
    barrels=M.barrels.map(([x,z],i)=>({i,x,z,r:.62,y:ground(x,z,1.5),gone:0}));spots=M.spots.map(([x,z,y])=>[x,z,ground(x,z,y??1)]);
    spawns=[];for(let i=0;i<16;i++){const a=i/16*Math.PI*2+.2;let r=60;while(edge(Math.cos(a)*r,Math.sin(a)*r)<EDGE-[27,40,24,34][i%4])r++;const x=Math.cos(a)*r,z=Math.sin(a)*r;for(let k=0;k<300;k++){const q=k*.12,X=x+Math.cos(k*2.4)*q,Z=z+Math.sin(k*2.4)*q;if(edge(X,Z)>EDGE-10)continue;let bad=0;push(X,floor(X,Z),Z,4.5,.5,3,()=>bad++);if(!bad&&ground(X,Z,3)<=floor(X,Z)+.1&&!spawns.some(s=>Math.hypot(s.x-X,s.z-Z)<9)){spawns.push({x:X,z:Z,yaw:M.city?[0,1,2,3].map(q=>q*E).sort((a,b)=>Math.min(1,ray(X,1.5,Z,X+Math.sin(b)*90,1.5,Z+Math.cos(b)*90))-Math.min(1,ray(X,1.5,Z,X+Math.sin(a)*90,1.5,Z+Math.cos(a)*90)))[0]:Math.atan2(-X,-Z)});break}}}
    survey();kept[k]={corners,solids,rounds,spirals,barrels,spots,spawns,grid,cost}}
  for(const p of pads){p.s=-1;p.y=-50;p.back=1;p.ns=-1}}
setMap('kiln');
