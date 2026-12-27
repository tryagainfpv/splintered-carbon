// Draws Breaker Bay: a freighter cut in half on a beach, the tide coming in, a pale morning after a storm.
import * as THREE from 'three';
import {solids,rounds,floor,edge,EDGE,walls,corners,WATER} from './arena.js';
import {toon} from './toon.js';
import {dress,terrain,weld,board,PKit,N2} from './arenaart.js';
import {rng,rand,sstep,clamp,lerp} from './util.js';
const V=THREE.Vector3;
// light and air of each arena
export const LOOKS={
  kiln:{sun:new V(-.62,.52,.58).normalize(),sunC:'#ffb98a',sunI:3.6,sky:'#c98fa8',earth:'#4a3040',hemi:1.7,rim:[1,.5,.36],streak:[1,.62,.5],air:'#a8596a',dust:[.60,.40,.36]},
  breaker:{sun:new V(.56,.60,.52).normalize(),sunC:'#ffe9c0',sunI:3.7,sky:'#a9d6d8',earth:'#6a5a48',hemi:1.75,rim:[.86,.95,.80],streak:[.72,.95,.95],air:'#8fb8b4',dust:[.66,.45,.24]}};
const SAND=`float a=ns(vec3(p.xz*.05,1.)),b=ns(vec3(p.xz*.42,2.)),d=ns(vec3(p.xz*2.3,3.)),sh=p.z+sin(p.x*.047)*2.6+sin(p.x*.113+1.)*1.3+ns(vec3(p.xz*.12,4.))*3.-1.5;
 c=mix(vec3(.50,.345,.185),vec3(.60,.43,.245),step(.5,a*.6+b*.4));c=mix(c,vec3(.40,.265,.14),step(.60,b*.55+d*.45)*.55);c=mix(c,vec3(.70,.53,.33),step(.72,ns(vec3(p.xz*vec2(.9,2.4),5.))*.65+d*.35));
 // wind ripples, drawn as broken lines
 float rp=ln(p.z*.55+sin(p.x*.21)*.8+ns(vec3(p.xz*.23,7.))*2.6,.035);c=mix(c,vec3(.33,.21,.12),rp*.55*step(.52,a*.4+b*.6)*step(-44.,sh));
 // oil and rust under the wreck, and where the trucks run
 float hull=max(abs(p.z)-15.,abs(p.x)-88.)+(ns(vec3(p.xz*.09,12.))-.5)*22.,st=ns(vec3(p.xz*.13,8.))*.7+b*.3;c=mix(c,vec3(.25,.125,.075),step(.52+.30*smoothstep(-10.,9.,hull),st+.06));c=mix(c,vec3(.075,.055,.06),step(.77+.10*smoothstep(-4.,26.,hull),ns(vec3(p.xz*.17,11.))*.75+b*.25));
 float tr=min(abs(abs(p.z-38.-sin(p.x*.05)*5.)-1.0),abs(abs(p.x+sin(p.z*.06)*4.)-1.0));c=mix(c,c*.66,(1.-step(.30,tr))*step(.28,d*.5+b*.5)*step(9.,hull+17.)*step(-46.,sh));
 // the tide line: weed, then wet sand, then the bed
 c=mix(c,vec3(.13,.14,.075),step(abs(sh+47.+b*2.),.55)*step(.42,d));c=mix(c,c*vec3(.55,.60,.68),step(sh,-49.));c=mix(c,vec3(.17,.23,.20),step(sh,-60.)*.6);`;
const PAL={'#6a5f68':'#66716c','#8a4a34':'#2f6b70','#c08a35':'#d8b23c','#4d4048':'#3b4a4c','#5c4a4e':'#4a5a5a','#54474f':'#56625e','#75656c':'#8d8a7c','#4a3d42':'#3d4746','#8a3f2c':'#2d6f74','#d79a3a':'#e6d9a8','#8f8289':'#b9b7a6','#a3969c':'#cfccb8','#6d6068':'#7d8478','#5a4c56':'#5b6660','#77605f':'#7b7f74','#59444a':'#4e5a58'};
export function breaker(to,wall,metal){
  const Q=rng(41),K=new PKit(PAL),S=new PKit(PAL),lamp=[2.0,1.75,1.15],red=[2.2,.35,.25],here=solids.filter(s=>s.x<320),posts=rounds.filter(s=>s.x<320),wob=(c,a=.05)=>{const k=new THREE.Color(c);k.offsetHSL((Q()-.5)*.012,0,(Q()-.5)*a);return k.toArray()},RUST='#7d3c26',NAVY='#26404c',BONE='#d9d2bd';
  dress(K,S,here,posts,PAL);
  const loc=(s,x,y,z)=>[s.x+x*s.c+z*s.s,y,s.z-x*s.s+z*s.c],put=(kit,s,w,h,d,col,x,y,z,rx=0,rz=0)=>{const q=loc(s,x,y,z);kit.box(w,h,d,col,q[0],q[1],q[2],rx,s.yaw,rz)};
  for(const s of here){const k=s.k;
    if(k==='hull'){const o=s.side,W=s.hx*2,n=Math.max(2,Math.round(W/2));put(K,s,W,2.7,1.2,wob(RUST),0,1.25,0);put(K,s,W+.04,.34,1.28,BONE,0,2.75,0);put(K,s,W,3.8,1.2,wob(NAVY),0,4.75,0);
      for(let i=0;i<=n;i++){const x=-s.hx+i/n*W;put(S,s,.24,6.6,.5,'#5b3426',x*.985,3.3,-o*.72)}for(const y of[1.6,3.4,5.2])put(S,s,W,.2,.34,'#4c2c22',0,y,-o*.70);
      for(let i=0;i<W*1.5;i++)put(S,s,.1,.1,.06,i%2?'#1c2f38':'#5d2b1c',-s.hx+(i+.5)/1.5,i%2?5.9:.7,o*.62);
      // the cut edges: bright raw steel, in teeth
      for(const e of[-1,1])for(let i=0;i<9;i++){const h=.3+Q()*.45;put(S,s,h,.62,1.0,Q()<.3?'#b98d5a':'#6e4632',e*(s.hx+h*.35),.5+i*.68,0,0,e*(Q()-.5)*.7)}}
    else if(k==='bulkhead'){put(K,s,1,6.6,24,wob('#6d4a38'),0,3.3,0);for(let i=0;i<11;i++)for(const q of[-1,1])put(S,s,.3,6.5,.26,'#4c2c22',q*.62,3.3,-11+i*2.2);for(const q of[-1,1])put(S,s,.12,.5,1.4,red,-s.x/Math.abs(s.x)*.62,4.9,q*5)}
    else if(k==='shipdeck'){const q=s.q;put(K,s,62,.6,26,wob('#5d6a62'),0,6.9,0);for(let i=0;i<15;i++)put(S,s,.3,.62,25,'#4a3329',-29+i*4.14,6.35,0);for(let i=0;i<6;i++)put(S,s,2.2,.14,.5,lamp,-25+i*10,6.02,i%2?4:-4);
      for(let i=0;i<16;i++)put(S,s,.09,.05,25.4,'#4c5851',-30+i*4,7.21,0);for(let i=0;i<7;i++)put(S,s,61,.05,.09,'#4c5851',0,7.21,-12+i*4);
      // painted ways, hatch outlines, and a low kerb where the rail used to be
      for(const e of[-1,1]){put(S,s,61.6,.05,.4,'#d8b23c',0,7.23,e*11.9);put(S,s,62,1.7,.3,wob(NAVY),0,6.55,e*13.0);put(S,s,62,.16,.5,BONE,0,7.36,e*13.0);for(let i=0;i<30;i++)if(Q()<.75)put(S,s,.12,.12,.12,'#1c2f38',-30+i*2.07,6.5,e*13.18)}
      for(const a of[-8,12]){put(S,s,13,.04,.3,BONE,a,7.24,-6.4);put(S,s,13,.04,.3,BONE,a,7.24,6.4);put(S,s,.3,.04,12.8,BONE,a-6.5,7.24,0);put(S,s,.3,.04,12.8,BONE,a+6.5,7.24,0)}
      for(let i=0;i<22;i++){const h=.4+Q()*1.1,z=-12.6+i*1.2;put(S,s,h,.5,.95,Q()<.35?'#b98d5a':'#6e4632',-q*(31+h*.3),6.75+(Q()-.5)*.3,z,0,(Q()-.5)*.5)}for(let i=0;i<9;i++){const l=.6+Q()*1.7;put(S,s,.09,l,.09,'#2b2422',-q*(31.1),6.5-l/2,-11+i*2.7+Q())}}
    else if(k==='tower'){const f=[[12,3.3,18.8],[11,3.1,17.6],[9.6,3.2,18.8]];let y=7.2;f.forEach(([w,h,d],i)=>{put(K,s,w,h,d,wob(BONE,.03),i*.0,y+h/2,0);put(S,s,w+.7,.2,d+.7,'#8f9689',0,y+h,0);for(const e of[-1,1])for(let j=0;j<7;j++){const z=-7.4+j*2.46;put(S,s,.1,i===2?1.3:.8,i===2?2.0:.9,i===2?'#1b2f3a':Q()<.35?lamp:'#1b2f3a',e*(w/2+.04),y+h*.58,z*d/19)}for(let j=0;j<4;j++)for(const e of[-1,1])put(S,s,.9,.8,.1,'#1b2f3a',-3.6+j*2.4,y+h*.58,e*(d/2+.04));y+=h});
      for(const e of[-1,1])put(S,s,2.6,.2,4.4,'#8f9689',3.4,y-1.2,e*10.8);S.tube(1.7,4.2,'#c4472c',s.x-3,y+2,0,0,0,0,18).tube(1.76,.9,BONE,s.x-3,y+2.6,0,0,0,0,18).tube(1.8,.4,'#22252a',s.x-3,y+4.1,0,0,0,0,18);S.tube(.16,7,'#8f9689',s.x+2.6,y+3.5,0,0,0,0,8).box(.12,.12,5,'#8f9689',s.x+2.6,y+5.2,0).box(.4,.4,.4,red,s.x+2.6,y+7.1,0).box(2.4,.3,.5,'#e9e1cf',s.x+2.6,y+3.4,0,0,.5);
      for(const e of[-1,1]){S.add(new THREE.SphereGeometry(1,14,8).scale(2.3,.7,.8),'#d8682c',s.x-1,11.6,e*10.6);for(const o of[-1.6,1.6])S.box(.14,2.4,.14,'#8f9689',s.x-1+o,12.2,e*10.2)}}
    else if(k==='plates'){for(let i=0;i<5;i++){const c=['#7d3c26','#26404c','#8a5a3a','#5d6a62','#6e4632'][i%5];put(K,s,4+(Q()-.5)*.5,.24,6+(Q()-.5)*.6,wob(c),(Q()-.5)*.3,.16+i*.29,(Q()-.5)*.3,0,0)}for(const z of[-2,2])for(let i=0;i<4;i++)put(S,s,3.6,.1,.2,'#8a6a44',0,.32+i*.29,z)}
    else if(k==='slip'){for(const z of[-3.4,3.4]){put(S,s,38,.12,.34,'#4a5a5a',0,3.66,z);for(let i=0;i<20;i++)put(S,s,.4,.06,1.4,'#8a6a44',-18+i*1.9,3.63,z)}for(let i=0;i<10;i++)for(const e of[-1,1])put(S,s,.7,.8,.3,i%2?'#d8b23c':'#23282a',-17+i*3.8,3.1,e*9.05);for(let i=0;i<5;i++)for(const e of[-1,1])S.tube(.5,.34,'#1c1a20',-15+i*7.5,2.0,74+e*9.25,Math.PI/2,0,0,14)}}
  // the bow and the stern: plating wrapped over a real hull shape, in bands of paint
  const skin=(f,xs,ys,cols)=>{for(let r=0;r<ys.length-1;r++)for(const o of[-1,1]){const p=[];for(let i=0;i<xs.length-1;i++){const P=(a,b)=>{const u=xs[a],y=ys[b](u);return[u,y,o*f(u,y)]},a=P(i,r),b=P(i+1,r),c=P(i+1,r+1),d=P(i,r+1);for(const v of o>0?[a,b,c,a,c,d]:[a,c,b,a,d,c])p.push(...v)}const g=new THREE.BufferGeometry;g.setAttribute('position',new THREE.Float32BufferAttribute(p,3));g.computeVertexNormals();K.add(g,wob(cols[r],.02))}};
  const bowW=(x,y)=>{const u=clamp((x-73.5)/(23+y*.62),0,1);return 13.05*Math.pow(1-Math.pow(u,2.1+y*.09),.9)},xb=Array.from({length:19},(_,i)=>73.5+27.4*Math.pow(i/18,.8)),rise=x=>7.4+1.5*sstep(76,98,x);skin(bowW,xb,[()=>-.6,()=>2.6,()=>2.95,()=>6.2,x=>rise(x)-.18,rise],[RUST,BONE,NAVY,NAVY,BONE]);
  const stW=(x,y)=>{const u=clamp((-73.5-x)/(15.2+Math.max(0,y-2)*.5),0,1);return 13.05*Math.sqrt(Math.max(0,1-Math.pow(u,3.2)))*lerp(.55,1,sstep(-1,4.5,y)*(1-u)+(u<.05?1-u*20:0)+u*sstep(2,6,y))},xs=Array.from({length:17},(_,i)=>-73.5-17.4*Math.pow(i/16,.8));skin((x,y)=>stW(x,y),xs,[()=>-.6,()=>2.6,()=>2.95,()=>6.2,()=>7.36,()=>7.55],[RUST,BONE,NAVY,NAVY,BONE]);
  for(const[f,x0,x1]of[[bowW,73.6,100.4],[stW,-73.6,-90.6]])for(let i=0;i<26;i++){const a=lerp(x0,x1,i/26),b=lerp(x0,x1,(i+1)/26),w=Math.max(.05,f((a+b)/2,7.2)*2-.1);K.box(Math.abs(b-a)+.02,.3,w,'#5d6a62',(a+b)/2,7.06,0)}
  for(const o of[-1,1]){S.box(.5,1.6,.2,'#3d4746',90.5,4.4,o*(bowW(90.5,4.4)+.12),0,o*-.55).box(1.5,.35,.24,'#3d4746',90.5,3.7,o*(bowW(90.5,3.7)+.16),0,o*-.55).tube(.42,.3,'#23282a',90.3,5.5,o*(bowW(90.3,5.5)+.03),Math.PI/2,0,0,14);S.tube(.5,1.0,'#d8b23c',82,7.6,o*8.2,0,0,0,12)}
  S.tube(.14,6,BONE,95,10.4,0,0,0,0,8).box(.3,.3,.3,red,95,13.5,0);
  const blade=(x,y,z,r,n,turn=0,face=0)=>{S.add(new THREE.SphereGeometry(r*.24,16,10).scale(1.5,1,1),'#a5762f',x,y,z,0,face);for(let i=0;i<n;i++){const a=i/n*6.283+turn,g=new THREE.SphereGeometry(1,12,8).scale(.09*r,.46*r,.30*r);g.rotateY(.62);g.translate(0,r*.56,0);g.rotateX(a);g.rotateY(face);S.add(g,i%2?'#b98a3c':'#a5762f',x,y,z)}};
  blade(-90.4,2.4,0,2.3,4,.4);S.box(2.2,5.4,.4,wob(RUST),-93.0,3.0,0).box(3,.5,.6,'#3d4746',-91.6,5.4,0);
  for(const o of posts){
    if(o.k==='leg'){const q=Math.sign(o.x);S.box(3.4,1.2,3.4,'#8d8a7c',o.x,floor(o.x,o.z)+.5,o.z);S.tube(1.15,22,wob('#d8b23c'),o.x,12,o.z,0,0,0,14);for(let y=3;y<23;y+=4)S.tube(1.24,.5,y%8===3?'#23282a':'#d8b23c',o.x,y,o.z,0,0,0,14);for(let y=2;y<22;y+=.7)S.box(.08,.08,.8,'#3d4746',o.x-q*1.35,y,o.z)}
    else if(o.k==='pile'){S.tube(.55,6.4,'#5a432c',o.x,1.2,o.z,0,0,0,10).tube(.62,.5,'#2b2a20',o.x,WATER+.2,o.z,0,0,0,10);S.tube(.62,.3,'#4a5a5a',o.x,4,o.z,0,0,0,10)}
    else if(o.k==='screw'){S.box(4.4,.7,4.4,'#8d8a7c',o.x,.3,o.z).box(1.2,1.6,1.2,'#5b6660',o.x,1.2,o.z);blade(o.x,4.4,o.z,4.2,5,.3,.5)}}
  // the gantry over the slipway, with a slice of hull hanging from it
  for(const x of[-54,54]){S.box(1.6,2,42,'#d8b23c',x,24,74);for(const z of[64,84])S.box(.6,.6,22,'#4a5a5a',x,14,74,z>74?.62:-.62)}
  for(const z of[70.6,77.4]){S.box(112,2.2,1.1,'#d8b23c',0,26,z);for(let i=0;i<28;i++)S.box(.18,2.0,1.16,'#a98a2e',-54+i*4,26,z)}
  for(let i=0;i<27;i++)S.box(.3,.3,6.6,'#4a5a5a',-52+i*4,27,74,0,i%2?.5:-.5);S.box(6,2,9,'#c4472c',-26,28,74).box(3,2.4,2.6,'#e6d9a8',-26,24,69).box(2.6,1.1,.1,'#1b2f3a',-26,24.2,67.7);
  for(const q of[-1,1])for(const e of[-1,1])S.bar([-26+q*2,27,74+e*2.4],[-26+q*4.4,17.2,74],.07,'#23282a');K.box(12,5.4,.8,wob(NAVY),-26,14.4,74,0,.12,.05).box(11.4,1.8,.84,wob(RUST),-26,11.0,74,0,.12,.05);for(let i=0;i<14;i++)S.box(.4+Q()*.5,.5,.8,Q()<.4?'#b98d5a':'#6e4632',-31.6+i*.86,9.9+Q()*.3,74+(i-7)*-.1,0,.12,(Q()-.5)*.8);
  for(const x of[-44,-15,15,44])S.box(2.4,.4,1.6,lamp,x,24.7,70.6);
  board(to,'HALCYON DEBT',9.4,1.5,-45,4.9,13.07,0,0,'#d9d2bd','');board(to,'HALCYON DEBT',9.4,1.5,45,4.9,-13.07,Math.PI,0,'#d9d2bd','');board(to,'BREAKER BAY  NO. 9',26,2.6,0,1.9,64.94,Math.PI,0,'#e6d9a8','');
  // the fence: sheet metal on posts, following the ground. The sea side is a line of rocks and bollards
  walls.forEach((a,i)=>{const p=corners[(i+7)%8],q=corners[i],L=Math.hypot(q[0]-p[0],q[1]-p[1]),n=Math.round(L/4),yaw=Math.atan2(-a[0],-a[1]);for(let j=0;j<n;j++){const u=(j+.5)/n,x=lerp(p[0],q[0],u),z=lerp(p[1],q[1],u),y=floor(x-a[0]*2,z-a[1]*2);
    if(i===6){for(let k=0;k<2;k++){const g=new THREE.IcosahedronGeometry(1.5+Q()*1.3,0);g.rotateX(Q()*6);g.rotateY(Q()*6);K.add(g,wob('#77807a'),x+(Q()-.5)*3,-.4+Q()*.7,z-1.2-k*2.6)}if(j%4===0)S.tube(.4,2,'#d8b23c',x,.9,z+.3,0,0,0,10).box(.3,.3,.3,red,x,2.1,z+.3);continue}
    const c=['#6f4a38','#7f867a','#3f6b6c','#8a7a58','#7d3c26'][Math.floor(Q()*5)],h=6.4+Q()*.8,s={x:x+a[0]*.7,z:z+a[1]*.7,c:Math.cos(yaw),s:Math.sin(yaw),yaw};put(K,s,L/n+.1,h,.2,wob(c),0,y+h/2-.8,0);for(let k=0;k<7;k++)put(K,s,.16,h,.16,wob(c),-L/n/2+(k+.5)*L/n/7,y+h/2-.8,.14);put(S,s,.4,h+1.2,.5,'#3b4a4c',-L/n/2,y+h/2-.4,.2);put(S,s,L/n,.2,.2,'#3b4a4c',0,y+h-1.4,.3);
    if(j%6===3){put(S,s,.5,15,.5,'#3b4a4c',0,y+6,-1);put(S,s,4.2,1.9,.4,'#23282a',0,y+13.6,-.4,.35);for(let k=0;k<6;k++)put(S,s,.9,.7,.16,[2.2,2.1,1.7],-1.3+(k%3)*1.3,y+13.2+(k>>1>0?0:0)+(k>2?.8:0),-.14,.35)}}});
  // beyond: other wrecks on the beach, cranes, and ships waiting out at anchor
  const wreck=(x,z,yaw,l,y,c)=>{const s={x,z,c:Math.cos(yaw),s:Math.sin(yaw),yaw};put(K,s,17,13,l,wob(c),0,y+6.5,0);put(K,s,17.2,4,l+.2,wob(RUST),0,y+1.6,0);const g=new THREE.CylinderGeometry(8.5,3.6,13,3,1);g.rotateY(Math.PI);g.scale(1,1,1.7);g.rotateY(yaw);const q=loc(s,0,y+6.5,l/2+4);K.add(g,wob(c),q[0],q[1],q[2]);put(K,s,14,13,11,wob('#c9c6b4'),0,y+18,-l/2+9);put(S,s,14.2,1.4,11.2,'#1b2f3a',0,y+21,-l/2+9);put(S,s,4,7,4,'#c4472c',0,y+27,-l/2+7);for(let i=0;i<3;i++)put(S,s,.8,15,.8,'#8f9689',0,y+19,-l/2+28+i*(l-36)/3)};
  wreck(-176,34,.25,92,2,'#31525c');wreck(-206,-28,.16,80,-1,'#5d3a34');wreck(182,22,-.22,96,2,'#4b5a48');wreck(214,-40,-.1,84,-1,'#2f4a5a');wreck(-90,-330,1.2,110,-4,'#4a5f68');wreck(120,-390,1.75,120,-4,'#6a4a44');wreck(20,-470,1.5,140,-4,'#56707a');
  for(let i=0;i<20;i++){const a=.12+i/19*2.9,d=165+Q()*110,x=Math.cos(a)*d,z=Math.sin(a)*d,h=26+Q()*34,c=wob(Q()<.5?'#5b7470':'#8a8268');if(i%3===0){for(let k=0;k<4;k++)S.box(1.1,h,1.1,c,x+(k%2)*6,h/2+5,z+(k>>1)*6);for(let k=1;k<6;k++)S.box(7,.6,7,c,x+3,5+h*k/6,z+3);S.box(46,1.6,1.6,c,x+12,h+6,z+3,0,Q()*6);S.box(1,12,1,c,x+3,h+10,z+3)}else if(i%3===1)K.tube(9+Q()*6,h*.4,c,x,h*.2+5,z,0,0,0,20);else{K.box(26+Q()*20,h*.45,18,c,x,h*.22+5,z,0,-a);for(let k=0;k<6;k++)S.box(1.4,1.4,.4,lamp,x-Math.cos(a)*9.3+Math.sin(a)*(k-3)*4,h*.28+5,z-Math.sin(a)*9.3-Math.cos(a)*(k-3)*4,0,-a+Math.PI/2)}}
  weld(to,K,S,wall,metal);
  const sand=toon({gloss:0,key:'sand',world:1,head:N2,colour:SAND});
  terrain(to,sand,300,170,(x,z)=>edge(x,z)>EDGE+3?-3:floor(x,z));
  terrain(to,sand,1000,90,(x,z)=>{const e=edge(x,z)-EDGE;return e<1?-7:lerp(-6,5.4+Math.sin(x*.021)*2+Math.sin(z*.03+x*.013)*2.4+sstep(60,260,e)*9,sstep(-108,-62,z))});
  // the sea: flat steps of colour, foam where it meets the sand, and glints that slide
  const sea=new THREE.ShaderMaterial({transparent:true,uniforms:{T:{value:0},S:{value:LOOKS.breaker.sun}},vertexShader:'varying vec3 p;void main(){p=(modelMatrix*vec4(position,1.)).xyz;gl_Position=projectionMatrix*viewMatrix*vec4(p,1.);}',fragmentShader:N2+`varying vec3 p;uniform float T;uniform vec3 S;void main(){float d=-59.5-p.z-sin(p.x*.047)*2.6-sin(p.x*.113+1.)*1.3,fd=1.-smoothstep(60.,230.,distance(cameraPosition,p));vec2 q=p.xz;float a=ns(vec3(q*.05,T*.05)),b=ns(vec3(q*vec2(.22,.5)+vec2(0.,T*.25),T*.12)),e=ns(vec3(q*vec2(.8,1.9)+vec2(0.,T*.5),T*.3));
    float k=smoothstep(0.,90.,d)+(b-.5)*.22;vec3 c=k<.10?vec3(.20,.50,.46):k<.34?vec3(.10,.38,.39):k<.7?vec3(.055,.27,.31):vec3(.03,.18,.24);c=mix(c,c*1.28,step(.60,b*.6+e*.4)*(.35+.65*fd));
    float w=d+sin(q.x*.13)*1.6+sin(q.x*.31+1.)*.7-sin(T*.55+q.x*.02)*1.7;float foam=step(abs(w-1.2-b*1.3),.42)+step(abs(w-6.-b*4.),.30)*step(.4,e)+step(abs(w-13.-b*6.),.24)*step(.52,e);foam+=step(.775+.03*(1.-fd),b*.45+e*.55)*step(4.,d)*fd*.75;
    vec3 v=normalize(cameraPosition-p);float g=ns(vec3(q*vec2(1.5,3.6)+vec2(0.,T),T*.6));float sp=dot(normalize(vec3(v.x,-v.y,v.z)*-1.),normalize(vec3(-S.x,S.y*.5,-S.z)));c+=vec3(1.,.92,.70)*step(.70,g)*smoothstep(.72,.98,sp)*(.3+fd);
    c=mix(c,vec3(.93,.97,.90),clamp(foam,0.,1.)*.9);gl_FragColor=vec4(c,mix(.62,.95,smoothstep(-1.,10.,w)));}`});
  const sm=new THREE.Mesh(new THREE.PlaneGeometry(1500,640).rotateX(-Math.PI/2),sea);sm.position.set(0,WATER,-50-320);sm.renderOrder=-1;to.add(sm);
  const sky=new THREE.ShaderMaterial({side:THREE.BackSide,depthWrite:false,uniforms:{T:{value:0},S:{value:LOOKS.breaker.sun}},vertexShader:'varying vec3 d;void main(){d=position;vec4 p=projectionMatrix*mat4(mat3(modelViewMatrix))*vec4(position,1.);gl_Position=p.xyww;}',
    fragmentShader:N2+`varying vec3 d;uniform float T;uniform vec3 S;void main(){vec3 v=normalize(d);float y=v.y;vec3 c=mix(vec3(.86,.72,.44),vec3(.50,.66,.56),smoothstep(-.02,.13,y));c=mix(c,vec3(.17,.45,.50),smoothstep(.09,.38,y));c=mix(c,vec3(.045,.20,.32),smoothstep(.34,.95,y));
     float s=dot(v,normalize(vec3(S.x,S.y*.62,S.z)));c+=vec3(.55,.42,.16)*smoothstep(.80,1.,s)*.6;if(s>.9945)c=vec3(3.2,2.7,1.7);else if(s>.9920)c=vec3(1.3,1.1,.66);
     vec3 q=vec3(v.xz/(y+.20)*vec2(.8,1.15),T*.008);float n=ns(q*vec3(1.4,1.4,1.)+vec3(T*.014,0.,2.))*.55+ns(q*vec3(3.7,3.7,1.)+3.)*.28+ns(q*vec3(8.6,8.6,1.))*.17,lit=ns(q*vec3(1.4,1.4,1.)+vec3(T*.014+.12*S.x,.12*S.z,2.))*.55+ns(q*vec3(3.7,3.7,1.)+3.)*.28+ns(q*vec3(8.6,8.6,1.))*.17;
     if(n>.52&&y>.045){vec3 k=lit<n-.010?vec3(1.02,.96,.76):n>.63?vec3(.20,.34,.39):vec3(.50,.64,.62);c=mix(c,k,.90*(1.-smoothstep(.55,.95,y)*.5)*smoothstep(.045,.09,y));}gl_FragColor=vec4(c,1.);}`});
  const sk=new THREE.Mesh(new THREE.SphereGeometry(10,40,24),sky);sk.frustumCulled=false;sk.renderOrder=-10;to.add(sk);
  // cutters at work on the torn edges: a bright point, and sparks down to the sand
  const at=[[-12.4,6.4,9],[12.4,6.2,-9.5],[-12.3,3.4,12.6],[12.3,4.4,12.4],[-26,9.9,74]],cut=new THREE.PointLight('#bfe8ff',0,26,1.6);to.add(cut);let c=at[0],left=3;cut.position.set(...c);
  return(t,fx,dt)=>{sea.uniforms.T.value=t;sky.uniforms.T.value=t;if((left-=dt)<0){left=rand(2.5,5);c=at[Math.floor(Math.random()*at.length)];cut.position.set(c[0],c[1],c[2])}const on=left<2.4;cut.intensity=on?rand(120,260):0;if(on)for(let i=0;i<2;i++)if(Math.random()<dt*42)fx.spark(c[0],c[1],c[2],rand(-3,3),rand(-1,4),rand(-3,3),{life:rand(.6,1.4),w:.035,col:[7,4.2,1.4]})}}
