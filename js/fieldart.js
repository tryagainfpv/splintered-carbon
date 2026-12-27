// Draws Deadstick Field: an airbase left to the weather, under a storm that is letting the evening sun through.
import * as THREE from 'three';
import {solids,rounds,spirals,coil,floor,ground,edge,EDGE,walls,corners} from './arena.js';
import {toon} from './toon.js';
import {dress,terrain,weld,board,PKit} from './arenaart.js';
import {N2} from './noise.js';
import {sky,helper,scatter,sheet,thin} from './scenery.js';
import {craft,both,jet,heli} from './craft.js';
import {rng,rand,sstep,clamp,lerp} from './util.js';
const V=THREE.Vector3,PI=Math.PI;
export const FIELD={deadstick:{sun:new V(-.66,.46,.59).normalize(),sunC:'#ffd08a',sunI:4.0,sky:'#93a9c4',earth:'#4a4438',hemi:1.65,rim:[1,.74,.40],streak:[.78,.88,1],air:'#7f8a9c',dust:[.60,.50,.34],wind:.5}};
// where the ground is paved: distance to the nearest edge, less than nothing on it. Written twice, once for the picture and once for the grass
const PADS=[[-94,24],[-62,-20],[-92,-20],[-78,2]],R2=(x,z,cx,cz,hx,hz)=>Math.max(Math.abs(x-cx)-hx,Math.abs(z-cz)-hz);
const paved=(x,z)=>Math.min(R2(x,z,0,-58,125,15),R2(x,z,0,70,64,33),R2(x,z,-34,-2,7,50),R2(x,z,60,-2,7,50),R2(x,z,-70,2,40,5),R2(x,z,84,10,26,7),Math.hypot(x,z-8)-27,R2(x,z,0,40,9,20),...PADS.map(p=>Math.hypot(x-p[0],z-p[1])-10.5));
const SOOT=[[84,26,13],[-26,-91,15],[32,-27,10],[-62,-20,9],[92,-22,11],[66,-91,9],[-94,24,9]];
const GROUND=`float a=ns(vec3(p.xz*.05,1.)),b=ns(vec3(p.xz*.45,2.)),d=ns(vec3(p.xz*2.7,3.)),e=ns(vec3(p.xz*7.,4.));
 #define BX(cx,cz,hx,hz) max(abs(p.x-(cx))-(hx),abs(p.z-(cz))-(hz))
 #define CI(cx,cz,r) (length(p.xz-vec2(cx,cz))-(r))
 float pv=min(min(min(BX(0.,-58.,125.,15.),BX(0.,70.,64.,33.)),min(BX(-34.,-2.,7.,50.),BX(60.,-2.,7.,50.))),min(min(BX(-70.,2.,40.,5.),BX(84.,10.,26.,7.)),min(CI(0.,8.,27.),BX(0.,40.,9.,20.))));
 float pd=min(min(CI(-94.,24.,10.5),CI(-62.,-20.,10.5)),min(CI(-92.,-20.,10.5),CI(-78.,2.,10.5)));pv=min(pv,pd);pv+=(b-.5)*2.6+(d-.5)*.9;
 // dry grass and bare earth
 vec3 g=mix(vec3(.300,.245,.105),vec3(.400,.320,.135),step(.5,a*.55+b*.45));g=mix(g,vec3(.205,.190,.080),step(.60,b*.6+d*.4));g=mix(g,vec3(.225,.150,.085),step(.66,ns(vec3(p.xz*.11,7.))*.75+b*.25));g=mix(g,g*1.28,step(.70,d*.6+e*.4)*.7);
 // old concrete, slab by slab
 vec2 s=p.xz/6.2;float id=h31(vec3(floor(s),5.));vec3 k=mix(vec3(.300,.300,.305),vec3(.255,.250,.262),step(.5,a*.5+b*.5));k*=.88+.22*id;k=mix(k,k*.74,step(.64,b*.55+d*.45));k=mix(k,k*1.20,step(.72,ns(vec3(p.xz*1.1,8.))*.6+e*.4));
 float R=abs(p.z+58.);bool rw=R<15.&&abs(p.x)<125.;if(rw){k*=.62;k=mix(k,k*.55,step(.55,ns(vec3(p.x*.035,p.z*1.5,9.))*.8+d*.2)*step(R,8.));}
 float sm=max(ln(s.x,.012),ln(s.y,.012));if(!rw)k=mix(k,mix(vec3(.085,.08,.085),vec3(.24,.215,.08),step(.45,d)),sm*.9);
 float cw=abs(ns(vec3(p.xz*.34,6.))-.5);k=mix(k,mix(vec3(.07,.065,.07),vec3(.27,.235,.085),step(.4,e*.5+b*.5)),(1.-smoothstep(.006,.017,cw))*step(.46,a+b*.2));
 // paint, worn off in patches
 float w=step(.36,b*.45+d*.35+e*.2);vec3 W=vec3(.70,.69,.64),Y=vec3(.76,.50,.09);
 if(rw){if(R<.45&&fract(p.x/15.)<.58&&abs(p.x)<96.)k=mix(k,W,w);if(abs(R-13.4)<.28)k=mix(k,W,w);if(abs(abs(p.x)-108.)<8.&&R<12.4&&fract((p.z+58.)/3.1+.5)>.44)k=mix(k,W,w);if(abs(abs(p.x)-74.)<6.&&abs(R-6.)<1.5)k=mix(k,W,w);if(abs(abs(p.x)-52.)<6.&&abs(R-5.)<.7)k=mix(k,W,w);}
 else{float l=min(min(BX(-34.,-2.,.2,42.),BX(60.,-2.,.2,42.)),min(BX(0.,44.,58.,.2),min(BX(0.,68.,.2,25.),min(BX(-36.,68.,.2,25.),BX(42.,68.,.2,25.)))));if(l<0.)k=mix(k,Y,w);float r=length(p.xz-vec2(0.,8.));if(abs(r-20.4)<.24||abs(r-21.2)<.12)k=mix(k,Y,w);if(r>17.4&&r<20.&&fract(atan(p.z-8.,p.x)*7.64+r*.35)>.55)k=mix(k,Y*.9,w*.9);
  // the landing pads
  #define HP(cx,cz) {vec2 h=p.xz-vec2(cx,cz);float q=length(h);if(abs(q-8.4)<.32||(abs(abs(h.x)-2.2)<.5&&abs(h.y)<3.4)||(abs(h.x)<2.2&&abs(h.y)<.5))k=mix(k,W,w);}
  HP(-94.,24.) HP(-62.,-20.) HP(-92.,-20.) HP(-78.,2.)}
 c=mix(k,g,smoothstep(-.1,.1,pv));c=mix(c,vec3(.17,.135,.075),step(abs(pv-.35),.4)*step(.45,d)*.8);
 // soot under the wrecks
 #define SO(cx,cz,r) c=mix(c,vec3(.035,.032,.034),step(length(p.xz-vec2(cx,cz))/(r)+(ns(vec3(p.xz*.30,11.))-.5)*.95+(d-.5)*.4,.62)*.86);
 ${SOOT.map(q=>`SO(${q.map(v=>v.toFixed(1)).join()})`).join('\n ')}`;
const PAL={'#6a5f68':'#6c706c','#8a4a34':'#5a5f52','#c08a35':'#d2a02e','#4d4048':'#40443f','#5c4a4e':'#54584e','#54474f':'#5b5f5a','#4a3d42':'#3c3f3a','#8a3f2c':'#4c5a3c','#d79a3a':'#e3d6ae','#8f8289':'#8b9184','#a3969c':'#a4aa9a','#6d6068':'#5d6458','#5a4c56':'#505448'};
const GREEN='#4f6338',DARK='#33372f',CONC='#8f8c84',CONC2='#77746e',BONE='#d8d0b8',RUST='#7a4327';
const lamp=[2.1,1.72,1.22],red=[2.3,.35,.22],grn=[.5,2.1,.8],dead='#20262a';

// the round-topped hangars: one corrugated shell, used three times, with holes rusted through it
const shell=toon({side:THREE.DoubleSide,gloss:.22,key:'dome',head:N2,colour:`float an=atan(p.y,p.x),u=an*16.4,a=ns(vec3(u*.12,p.z*.12,1.)),b=ns(vec3(u*.6,p.z*.6,2.)),d=ns(vec3(u*2.6,p.z*2.6,3.)),in_=step(dot(n.xy,p.xy)*(gl_FrontFacing?1.:-1.),0.);
 vec2 g=vec2(u/2.7,p.z/3.17);float id=h31(vec3(floor(g),6.));vec3 G=mix(vec3(.115,.190,.075),vec3(.165,.245,.098),step(.5,a*.6+b*.4));G=mix(G,vec3(.235,.300,.150),step(.86,id));G=mix(G,vec3(.085,.135,.062),step(id,.12));G=mix(G,vec3(.36,.37,.33),step(.955,h31(vec3(floor(g),9.))));
 float run=ns(vec3(p.z*2.1,u*.10,4.));G=mix(G,vec3(.215,.105,.045),step(.63,run*.62+b*.24+d*.14));G=mix(G,vec3(.30,.155,.060),step(.71,run*.55+d*.45));G=mix(G,G*.62,max(ln(g.x,.018),ln(g.y,.014))*.8);G=mix(G,vec3(.13,.155,.045),step(p.y+b*2.4,2.6)*step(.42,d));
 float ho=ns(vec3(u*.33,p.z*.33,12.))*.72+d*.28;if(ho>.80&&p.y>5.)discard;G=mix(G,vec3(.17,.075,.035),step(.755,ho)*step(4.,p.y));c=G;`});
export function field(to,wall,metal){
  const Q=rng(97),K=new PKit(PAL),S=new PKit(PAL),{put,loc,at}=helper(),here=solids.filter(s=>s.x<320),posts=rounds.filter(s=>s.x<320),wob=(c,a=.05)=>{const k=new THREE.Color(c);k.offsetHSL((Q()-.5)*.012,0,(Q()-.5)*a);return k.toArray()};
  dress(K,S,here,posts,PAL);
  // ---- the tower
  {const o=spirals[0],X=o.x,Z=o.z,h=q=>coil(o,q),P=(q,r,y)=>[X+Math.cos(o.a0+q)*r,y,Z+Math.sin(o.a0+q)*r];
    // a band that follows the spiral: from radius ra to rb, between two heights
    const band=(kit,q0,q1,ra,rb,lo,hi,col,st=.09)=>{const n=Math.max(1,Math.ceil((q1-q0)/st)),F=[[ra,hi,rb,hi],[rb,hi,rb,lo],[rb,lo,ra,lo],[ra,lo,ra,hi]];for(const[r0,f0,r1,f1]of F)kit.add(sheet((u,v)=>{const q=q0+(q1-q0)*u;return v?P(q,r1,f1(q)):P(q,r0,f0(q))},n,1),col);for(const q of[q0,q1])kit.add(sheet((u,v)=>P(q,u?rb:ra,v?hi(q):lo(q)),1,1),col)};
    band(K,0,o.end,o.r0-.4,o.r1,q=>h(q)-.55,q=>h(q)+.005,wob('#7d7a74',0));
    band(K,.42,o.end,o.r1-.24,o.r1+.34,q=>h(q)-.85,q=>h(q)+.92,wob(CONC,0));band(S,.42,o.end,o.r1-.32,o.r1+.42,q=>h(q)+.92,q=>h(q)+1.08,'#5d6458');
    band(K,0,3.35,o.r0+.2,o.r1-.3,()=>-1,q=>h(q)-.5,wob(CONC2,0));
    // stripes: hazard along the outside, a line inside, arrows up the middle
    for(let q=.03;q<o.end-.05;q+=.115)band(S,q,q+.056,o.r1-.95,o.r1-.36,q=>h(q),q=>h(q)+.03,'#d2a02e',.06);band(S,.05,o.end-.05,o.r0+.7,o.r0+.95,q=>h(q),q=>h(q)+.03,BONE);
    for(let q=.5;q<o.climb;q+=.62)for(const e of[-1,1]){const r=11,g=sheet((u,v)=>{const s=u*1.7;return P(q-s/r*.9+(v?.55:0)/r,r+e*s,h(Math.max(0,q-s/r*.9+(v?.55:0)/r))+.035)},4,1);S.add(g,BONE)}
    for(let q=.7;q<o.end;q+=.33){const c=P(q,o.r1-.34,h(q)+.55);S.box(.12,.16,.42,Q()<.72?lamp:dead,...c,0,-(o.a0+q))}
    // brackets under the deck, and the ribs of the shaft
    for(let q=3.55;q<o.end;q+=.42){const y=h(q)-.6;S.bar(P(q,5,y-3.1),P(q,15.4,y-.25),.26,'#66695f');S.bar(P(q,5,y-.2),P(q,16.2,y-.2),.3,'#66695f');K.box(1.5,1.1,.9,CONC2,...P(q,5.5,y-3.2),0,-(o.a0+q))}
    K.tube(5.32,22,wob(CONC,0),X,10,Z,0,0,0,40);for(let i=0;i<10;i++){const a=i/10*PI*2;K.box(.5,22,.9,wob(CONC2),X+Math.cos(a)*5.3,10,Z+Math.sin(a)*5.3,0,-a)}
    for(let y=17.4;y<20.6;y+=1.5)for(let i=0;i<10;i++){const a=(i+.5)/10*PI*2;S.box(.14,.85,1.0,Q()<.5?lamp:dead,X+Math.cos(a)*5.33,y,Z+Math.sin(a)*5.33,0,-a)}
    // the cab: flared underside, slanted glass all the way round, a broad roof
    K.tube(5.3,2.6,wob(CONC2,0),X,20.6,Z,0,0,0,40,8.2);K.tube(8.9,.6,wob(CONC,0),X,22.1,Z,0,0,0,40);S.tube(8.98,.22,'#d2a02e',X,22.1,Z,0,0,0,40);
    for(let i=0;i<16;i++){const a=i/16*PI*2,b=(i+1)/16*PI*2,p=(a,r,y)=>[X+Math.cos(a)*r,y,Z+Math.sin(a)*r];if(i%16!==3&&i!==10)S.add(sheet((u,v)=>p(a+(b-a)*u,v?8.1:7.3,v?25.7:22.4),2,1),i%5===1?[1.6,1.3,.92]:'#1c3138');else for(let k=0;k<4;k++)S.add(sheet((u,v)=>p(a+(b-a)*(k+u)/4,7.3+.24*(v?Q():0),22.4+(v?.4+Q()*.9:0)),1,1),'#1c3138');S.bar(p(a,7.35,22.3),p(a,8.15,25.8),.12,'#3c3f3a')}
    K.tube(6.2,3.4,'#2b2f2c',X,24,Z,0,0,0,24);for(let i=0;i<9;i++){const a=i/9*PI*2;S.box(.9,.5,.2,i%3?[.5,1.5,1.2]:red,X+Math.cos(a)*6.3,23.4,Z+Math.sin(a)*6.3,0,PI/2-a)}
    K.tube(9.3,.8,wob('#5d6458',0),X,26.1,Z,0,0,0,40,8.7);S.tube(9.36,.2,BONE,X,25.9,Z,0,0,0,40);K.tube(3,1.3,wob(CONC2),X,27.1,Z,0,0,0,20);for(let i=0;i<24;i++){const a=i/24*PI*2;S.box(.07,1,.07,'#c9b98a',X+Math.cos(a)*8.3,27,Z+Math.sin(a)*8.3)}S.add(new THREE.TorusGeometry(8.3,.05,5,48).rotateX(PI/2),'#c9b98a',X,27.5,Z).add(new THREE.TorusGeometry(8.3,.04,5,48).rotateX(PI/2),'#c9b98a',X,27.05,Z);
    for(const[a,r,H]of[[.4,5,6.5],[2.2,6,4.6],[3.9,5.4,8],[5.2,6.4,3.6]]){const x=X+Math.cos(a)*r,z=Z+Math.sin(a)*r;S.tube(.07,H,'#8b9184',x,26.4+H/2,z,0,0,0,6).box(.24,.24,.24,red,x,26.5+H,z);for(let k=1;k<4;k++)S.box(1.4-k*.3,.05,.05,'#8b9184',x,26.4+H*k/4,z,0,a)}
    board(to,'DEADSTICK',9,1.5,X+Math.cos(-.9)*8.99,22.05,Z+Math.sin(-.9)*8.99,PI/2+.9,0,'#1d211c','').visible=false}
  // ---- the hangars
  const LEN=38,arch=sheet((u,v)=>{const a=v*PI,r=16.45+Math.sin(u*LEN*PI*2/.95)*.085;return[Math.cos(a)*r,Math.sin(a)*r,(u-.5)*LEN]},240,44);
  {const p=arch.attributes.position,n=arch.attributes.normal;for(let i=0;i<p.count;i++){const z=p.getZ(i),k=Math.cos((z/LEN+.5)*LEN*PI*2/.95)*.56,x=p.getX(i),y=p.getY(i),l=Math.hypot(x,y),q=Math.hypot(1,k);n.setXYZ(i,-x/l/q*-1,y/l/q,-k/q)}}
  const HX=[-42,0,42],HZ=72;HX.forEach((X,i)=>{const m=new THREE.Mesh(arch,shell);m.position.set(X,0,HZ);m.castShadow=m.receiveShadow=true;to.add(m);
    // ribs, strip lamps, a plinth along each side
    for(let k=0;k<=8;k++){const z=HZ-LEN/2+.5+k*(LEN-1)/8;S.add(new THREE.TorusGeometry(16.12,k%8?.17:.36,6,36,PI),k%8?'#5a4a3a':'#3b4a2c',X,0,z);if(k<8){for(const q of[-1,1]){S.bar([X+q*11.4,11.4,z],[X+q*11.4,11.4,z+4.6],.09,'#5a4a3a');S.bar([X+q*4.4,15.5,z],[X+q*4.4,15.5,z+4.6],.09,'#5a4a3a')}S.bar([X-11.4,11.4,z],[X+11.4,11.4,z],.1,'#5a4a3a');for(let j=-3;j<3;j++)S.bar([X+j*3.8,11.4,z],[X+(j+.5)*3.8,11.4+(16.1-11.4)*Math.sqrt(1-((j+.5)/3)**2)*.94,z],.06,'#5a4a3a').bar([X+(j+1)*3.8,11.4,z],[X+(j+.5)*3.8,11.4+(16.1-11.4)*Math.sqrt(1-((j+.5)/3)**2)*.94,z],.06,'#5a4a3a')}
      if(k%2)for(const q of[-1,1]){const on=(k*3+i*5+q)%7>1;S.box(1.9,.16,.6,'#33372f',X+q*5.6,10.95,z).box(1.6,.1,.4,on?lamp:dead,X+q*5.6,10.84,z);for(const e of[-.6,.6])S.box(.04,.5,.04,'#33372f',X+q*5.6+e,11.2,z)}}
    for(const q of[-1,1]){K.box(1.5,1.3,LEN,wob(CONC2),X+q*15.6,.65,HZ);for(let k=0;k<12;k++)S.box(.1,.5,1.5,k%2?'#d2a02e':DARK,X+q*14.83,.9,HZ-LEN/2+1.6+k*3.16);K.box(1.0,.5,LEN,wob(CONC2),X+q*16.7,.2,HZ);
      // work benches, drums and lockers against the walls, inside the plinth
      for(let k=0;k<5;k++){const z=HZ-13+k*6.4+Q()*2;if(Q()<.5)S.box(.5,1.9,1.1,wob(Q()<.5?'#5b6a55':'#8a6a3a'),X+q*15.0,2.2,z);else{S.tube(.32,.95,wob('#7a4327'),X+q*15.1,1.8,z,0,0,0,12).tube(.32,.95,wob('#3f5a4c'),X+q*15.1,1.8,z+.75,0,0,0,12)}}}
    // the portal at each end: posts, the door rail, the half-round gable with a row of windows
    for(const e of[-1,1]){const z=HZ+e*(LEN/2+.55),A=Math.asin(10.6/16.4),sh=new THREE.Shape;for(let k=0;k<=24;k++){const a=A+(PI-2*A)*k/24;sh[k?'lineTo':'moveTo'](Math.cos(a)*16.4,Math.sin(a)*16.4)}K.add(new THREE.ExtrudeGeometry(sh,{depth:.3,bevelEnabled:false}),wob('#465a30',.02),X,0,z-.15);for(let k=-11;k<=11;k++){const H=Math.sqrt(16.3**2-(k*1.08)**2)-10.6;if(H>.3)S.box(.12,H,.12,'#3b4a2c',X+k*1.08,10.6+H/2,z+e*.2)}
      S.box(33.4,.85,.8,'#33372f',X,10.1,z);S.box(33,.16,.9,'#d2a02e',X,9.66,z);for(const q of[-1,1]){K.box(1.1,10.5,1.1,wob(CONC2),X+q*16.2,5.2,z);S.box(1.3,.9,1.3,'#33372f',X+q*16.2,.4,z)}
      for(let k=-3;k<=3;k++)if(k)S.box(1.5,1.1,.1,(k*7+i*3+e)%5>1?lamp:dead,X+k*2.3,11.9,z+e*.24);S.tube(1.5,.12,BONE,X,13.6,z+e*.2,PI/2,0,0,28).tube(1.25,.16,'#465a30',X,13.6,z+e*.2,PI/2,0,0,28);board(to,String(i+1),1.7,1.7,X,13.55,z+e*.31,e>0?0:PI,0,'#d8d0b8','')}});
  for(const s of here)if(s.k==='door'){const e=s.e;put(K,s,5.2,9.5,.5,wob(GREEN),0,4.8,0);for(let i=0;i<13;i++)for(const q of[-1,1])put(K,s,.14,9.3,.12,wob('#46592f'),-2.5+i*.416,4.8,q*.3);for(const y of[.4,3.2,6.2,9.2])for(const q of[-1,1])put(S,s,5.3,.26,.16,'#33372f',0,y,q*.36);for(const q of[-1,1])S.bar(loc(s,-2.5,3.3,q*.4),loc(s,2.5,6.1,q*.4),.09,'#33372f');for(let i=0;i<6;i++)for(const q of[-1,1])put(S,s,.84,.7,.05,i%2?'#d2a02e':DARK,-2.15+i*.86,1.1,q*.34);put(S,s,.3,.3,.3,red,-s.q*2.4,9.0,e*.4)}
  // ---- the wrecks
  const all=[],w=(o,x,y,z,yaw,pitch=0,roll=0)=>{all.push(o);o.position.set(x,y,z);o.rotation.set(pitch,yaw,roll,'YXZ');to.add(o);return o},off=(x,z,yaw,k)=>[x+Math.sin(yaw)*k,z+Math.cos(yaw)*k];
  const J=['f','gear',...both('wing'),...both('fin'),...both('stab')];
  w(craft('jet',{use:J,wear:.55}),-51.3,2.44,72,PI);
  w(heli('gunship',{wear:.5}),11.4,2.08,75,PI,.095);
  // straight in: the nose is four metres down
  w(craft('jet',{use:['f',...both('wing'),both('fin')[0],...both('stab')],wear:.8,burn:[9,8]}),32,3.9,-27,.5,PI/2-.10,.06);
  {const[x,z]=off(-14,-90,1.2,-4.2);w(craft('jetf',{wear:.75,burn:[0,3.4]}),x,.72,z,1.2,.02,.10)}
  {const y=1.0,[x,z]=off(-37,-92,y,3.4);w(craft('jetr',{wear:.75,burn:[1,4.6]}),x,.95,z,y,-.05,-.09);w(craft('jet',{use:[...both('wing'),both('fin')[1],...both('stab')],wear:.75,burn:[1,4.6]}),x,.95,z,y,-.05,-.09)}
  w(craft('jet',{use:J.filter(n=>n!=='gear'),wear:.65}),66,.74,-91,1.25,.0,.05);
  {const M=(key,o)=>craft(key,o),y=.7,[x,z]=off(-94,24,y,-1.2);w(M('lifter',{use:['f','gear',['bent',{at:[0,3.52,.95]}],['tro',{at:[-.42,3.55,-12.55],turn:[.3,0,0]}]],wear:.8,burn:[1.5,5]}),x,1.75,z,y,.035,.10)}
  w(craft('gunship',{use:['f','gear',['bent',{at:[0,2.32,.55]}],['tro',{at:[.34,1.95,-7.55]}]],wear:.8,burn:[-1,4.5]}),-62,1.25,-20,2.5,.02,-1.18);
  {const y=1.9,[x,z]=off(-92,-20,y,-1.35);w(craft('lifterf',{wear:.85,burn:[-6,5]}),x,1.55,z,y,.03,-.16);const t=2.2,[a,b]=off(-114,6,t,9);w(craft('liftert',{wear:.85,burn:[-4.6,4]}),a,.55,b,t,-.02,.42)}
  w(craft('haulr',{wear:.7,burn:[15,9]}),84,3.5,8.5,0);{const y=PI+.45,[x,z]=off(92.9,-30,y,-1.2);w(craft('haulf',{wear:.7,burn:[-11,8]}),x,4.2,z,y,-.02,.07)}w(craft('haulw',{wear:.7,burn:[0,4]}),110.3,2.5,-.6,-PI/2,.06,-.03);
  // out past the fence, the ones nobody even took apart
  w(craft('jet',{use:J,wear:.8}),-158,8.4,20,1.9);w(craft('jet',{use:J,wear:.8}),-160,8.4,-6,1.7);w(craft('haulr',{wear:.7}),168,10.4,-8,-2.2);
  // earth thrown up round the ones that hit hard, and torn metal lying about
  const clod=(x,z,n,r,c)=>{for(let i=0;i<n;i++){const a=i/n*PI*2+Q()*.3,q=r*(.9+Q()*.25),g=new THREE.IcosahedronGeometry(.5+Q()*.75,1);g.scale(1.5,.62,1);g.rotateY(-a+PI/2);K.add(g,wob(c,.08),x+Math.cos(a)*q,floor(x,z)-.02,z+Math.sin(a)*q)}};clod(32,-27,17,2.5,'#5a4227');clod(32,-27,11,1.6,'#3b2c1e');
  for(let i=0;i<120;i++){const q=SOOT[i%SOOT.length],a=Q()*PI*2,r=q[2]*(.25+Q()*.8),x=q[0]+Math.cos(a)*r,z=q[1]+Math.sin(a)*r;if(ground(x,z,9)>floor(x,z)+.05)continue;S.box(.2+Q()*.8,.03,.12+Q()*.4,wob(['#39424a','#4b5646','#2a2624','#6b3f28'][i%4]),x,floor(x,z)+.04+Q()*.05,z,(Q()-.5)*.3,Q()*6,(Q()-.5)*.3)}
  // ---- along the runway: edge lights, a windsock, distance boards
  for(let i=0;i<=20;i++)for(const q of[-1,1]){const x=-120+i*12,z=-58+q*16.4;S.tube(.16,.1,'#33372f',x,floor(x,z)+.05,z,0,0,0,10).tube(.10,.2,Q()<.7?(i<2||i>18?red:lamp):dead,x,floor(x,z)+.14,z,0,0,0,8)}
  for(let i=0;i<14;i++)for(const[x,s]of[[125.5,grn],[-125.5,red]])S.box(.2,.14,.3,s,x,floor(x,-58)+.1,-70+i*1.85);
  // ---- the fence: blast wall panels, wire above, lamp masts
  walls.forEach((a,i)=>{const p=corners[(i+7)%8],q=corners[i],L=Math.hypot(q[0]-p[0],q[1]-p[1]),n=Math.round(L/3.1),yaw=Math.atan2(-a[0],-a[1]);for(let j=0;j<n;j++){const u=(j+.5)/n,x=lerp(p[0],q[0],u)+a[0]*.6,z=lerp(p[1],q[1],u)+a[1]*.6,y=floor(x-a[0]*2,z-a[1]*2),s=at(x,z,yaw),lean=(Q()-.5)*.05;
    put(K,s,L/n-.12,4.3,.42,wob('#8a877f',.09),0,y+1.6,0,lean);put(K,s,L/n-.12,.6,1.3,wob(CONC2),0,y-.2,0);if(j%9===4)put(S,s,L/n-.2,.5,.46,'#d2a02e',0,y+2.9,.02,lean);put(S,s,.09,2.4,.09,'#5d6458',-L/n/2,y+4.6,0,.12);for(let k=0;k<4;k++)put(S,s,L/n,.035,.035,'#6d7468',0,y+4.1+k*.45,k*.055);
    if(j%2)S.add(new THREE.TorusGeometry(.42,.028,4,12),'#8b9184',...loc(s,0,y+5.9,.2),0,yaw+PI/2);if(j%13===6){put(S,s,.42,17,.42,'#54584e',0,y+7,-1.4);put(S,s,4.6,.3,.3,'#54584e',0,y+15.4,-1.2);for(let k=0;k<4;k++)put(S,s,.95,.75,.4,k===1&&j%2?dead:[2.5,2.2,1.6],-1.7+k*1.13,y+15.5,-.85,.4)}}});
  weld(to,K,S,wall,metal);
  // ---- ground, and the plain beyond with its own rise
  const gm=toon({gloss:0,key:'field',world:1,head:N2,colour:GROUND});
  const plain=(x,z,e)=>5.8+Math.sin(x*.02)*1.6+Math.sin(z*.027+x*.012)*1.8+sstep(70,330,e)*16;
  terrain(to,gm,304,174,(x,z)=>{const e=edge(x,z)-EDGE;return e>17?-3:e>0?lerp(Math.min(floor(x,z),6.2),plain(x,z,e),sstep(0,9,e)):floor(x,z)});
  terrain(to,gm,1100,80,(x,z)=>{const e=edge(x,z)-EDGE;return e<2.5?-6:plain(x,z,e)});
  // ---- dry grass, in tiles, moving with the wind
  const tuft=(()=>{const p=[],n=[];for(let i=0;i<5;i++){const a=i/5*PI*2+.3,r=.10+.07*(i%2),h=.62+.3*((i*7)%5)/5,l=.24+.1*(i%3),cx=Math.cos(a),cz=Math.sin(a),w=.055;for(const[x,y,z]of[[cx*r-cz*w,0,cz*r+cx*w],[cx*r+cz*w,0,cz*r-cx*w],[cx*(r+l),h,cz*(r+l)]]){p.push(x,y,z);n.push(0,1,0)}}const g=new THREE.BufferGeometry;g.setAttribute('position',new THREE.Float32BufferAttribute(p,3));g.setAttribute('normal',new THREE.Float32BufferAttribute(n,3));return g})(),L=[];
  for(let i=0;i<30000&&L.length<11000;i++){const x=(Q()-.5)*300,z=(Q()-.5)*250,e=edge(x,z)-EDGE,d=paved(x,z);if(d<.8||Math.hypot(x-52,z+32)<12.5||e>26||e>-.5&&e<1.6)continue;const cl=Math.sin(x*.13)*Math.sin(z*.17+1)+Math.sin(x*.041+z*.05);if(cl<-.2&&Q()<.75)continue;const s=e>0?null:ground(x,z,9);if(s!==null&&s>floor(x,z)+.1)continue;const y=e>1?lerp(6,plain(x,z,e),sstep(0,9,e)):floor(x,z),k=.7+Q()*.75;L.push([x,y-.04,z,k,Q()*6,Q()<.25?[.34,.33,.13]:Q()<.5?[.66,.52,.21]:[.54,.42,.16],k*(d<3?.55:1)])}
  for(let i=0;i<900;i++){const x=(Q()-.5)*128,z=37+Q()*66;const cr=Math.abs((x/6.2)%1);if(cr>.06&&cr<.94||ground(x,z,9)>.1)continue;L.push([x,-.03,z,.45+Q()*.3,Q()*6,[.42,.38,.15]])}
  const wind=scatter(to,tuft,L,{key:'tuft',sway:.16});
  // ---- the sky: a lid of cloud, a bright gap under it, rain walking along the hills
  const U=sky(to,FIELD.deadstick.sun,`float s=dot(v,S),s2=dot(normalize(vec3(v.x,y*.5,v.z)),normalize(vec3(S.x,S.y*.5,S.z)));c=mix(vec3(.93,.62,.30),vec3(.60,.62,.62),smoothstep(-.02,.17,y));c=mix(c,vec3(.27,.36,.48),smoothstep(.10,.40,y));c=mix(c,vec3(.10,.15,.24),smoothstep(.36,.95,y));c+=vec3(.75,.42,.12)*smoothstep(.62,1.,s2)*.55;
     if(s>.9958)c=vec3(3.6,2.9,1.7);else if(s>.9935)c=vec3(1.6,1.15,.6);
     vec3 q=vec3(v.xz/(y+.16)*vec2(1.0,.85),T*.006)+vec3(T*.011,0.,0.);float n=fb(q*1.25+2.),l=fb((q+vec3(S.x,S.z,0.)*.11)*1.25+2.),gap=smoothstep(.55,.98,s)*.13,th=mix(.36,.47,smoothstep(.16,.04,y))+gap;
     if(n>th&&y>.02){float k=n-th;vec3 g=l<n-.018?mix(vec3(1.05,.80,.52),vec3(.62,.66,.70),smoothstep(.95,.2,s2)):k>.20?vec3(.115,.145,.195):k>.09?vec3(.19,.235,.295):vec3(.34,.39,.44);g+=F*vec3(.8,.9,1.2)*step(.10,k);c=mix(c,g,smoothstep(.02,.08,y));}
     float rn=ns(vec3(normalize(v.xz)*4.+T*.004,3.))*.7+ns(vec3(normalize(v.xz)*30.,y*3.))*.3;c=mix(c,vec3(.30,.36,.43),step(.60,rn)*(1.-smoothstep(.10,.24,y))*.75*(1.-smoothstep(.7,.95,s2)));
     float r1=.015+.115*ridge(v,2.4,2.),r2=.004+.075*ridge(v,4.,7.);if(y<r1)c=mix(vec3(.36,.42,.50),vec3(.66,.52,.38),smoothstep(.6,1.,s2));if(y<r2)c=mix(vec3(.20,.24,.27),vec3(.42,.32,.22),smoothstep(.6,1.,s2));`);
  // ---- what still flies. Each has a path, and leaves again when it reaches the end of it
  const add_=new THREE.MeshBasicMaterial({color:new THREE.Color(5,2.1,.55),transparent:true,opacity:.8,blending:THREE.AdditiveBlending,depthWrite:false}),core=new THREE.MeshBasicMaterial({color:new THREE.Color(2.2,3,7),transparent:true,opacity:.9,blending:THREE.AdditiveBlending,depthWrite:false}),
    vap=new THREE.ShaderMaterial({transparent:true,depthWrite:false,side:THREE.DoubleSide,vertexShader:'varying vec2 u;void main(){u=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',fragmentShader:N2+'varying vec2 u;void main(){float a=(1.-u.y)*(1.-abs(u.x-.5)*2.);a*=smoothstep(0.,.02,u.y);a=floor(a*4.+ns(vec3(u.x*3.,u.y*40.,1.)))/4.;gl_FragColor=vec4(vec3(.92,.95,1.),a*.42);}'}),
    disc=new THREE.ShaderMaterial({transparent:true,depthWrite:false,side:THREE.DoubleSide,vertexShader:'varying vec2 u;void main(){u=uv*2.-1.;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',fragmentShader:'varying vec2 u;void main(){float r=length(u);if(r>1.||r<.1)discard;gl_FragColor=vec4(.05,.05,.06,r>.95?.34:.13);}'});
  const air=[],crewed=[],nav=(g,x,y,z,c,s=.16)=>{const m=new THREE.Mesh(new THREE.SphereGeometry(s,8,6),new THREE.MeshBasicMaterial({color:new THREE.Color(...c)}));m.position.set(x,y,z);g.add(m);return m};
  for(let i=0;i<3;i++){const g=jet({hot:1});g.scale.setScalar(1.15);const fl=[];for(const q of[-.62,.62]){const a=new THREE.Mesh(new THREE.ConeGeometry(.42,5.4,14,1,true).rotateX(-PI/2),add_),b=new THREE.Mesh(new THREE.ConeGeometry(.24,2.8,12,1,true).rotateX(-PI/2),core);a.position.set(q,-.1,-9.4);b.position.set(q,-.1,-8.2);g.add(a,b);fl.push(a,b);for(let k=0;k<3;k++){const d=new THREE.Mesh(new THREE.SphereGeometry(.17-k*.035,8,6),core);d.position.set(q,-.1,-7.9-k*.85);g.add(d)}}
    for(const q of[-1,1])for(const t of[0,1]){const m=new THREE.Mesh(new THREE.PlaneGeometry(.7,70).rotateX(PI/2).rotateZ(t*PI/2),vap);m.position.set(q*5.15,-.3,-38.5);g.add(m)}for(const o of fl)o.userData.moves=1;nav(g,5.2,-.3,-2.5,[4,.4,.3]);nav(g,-5.2,-.3,-2.5,[.4,4,.8]);g.visible=false;to.add(g);g.userData.moves=1;const e={k:'jet',on:false,p:new V,v:new V,g,fl,i};air.push(e)}
  const HEL=[{key:'gunship',R:74,y:33,w:.21,dir:1,cx:-6,cz:0,a:0},{key:'lifter',R:112,y:44,w:.115,dir:-1,cx:10,cz:10,a:2}];
  for(const h of HEL){const g=heli(h.key,{wear:.12}),at_=g.userData.at,r=h.key==='gunship'?6.6:9;g.userData.p.rot.userData.moves=g.userData.p.tro.userData.moves=1;const d=new THREE.Mesh(new THREE.PlaneGeometry(2*r,2*r).rotateX(-PI/2),disc);d.position.set(at_.mast[0],at_.mast[1]+.05,at_.mast[2]);g.add(d);const td=new THREE.Mesh(new THREE.PlaneGeometry(h.key==='gunship'?2.7:3.9,h.key==='gunship'?2.7:3.9).rotateY(PI/2),disc);td.position.set(...at_.tail);g.add(td);h.nav=nav(g,0,h.key==='gunship'?-1.5:-1.75,-1,[6,.5,.3],.2);h.nav.userData.moves=1;
    if(h.key==='gunship'){const b=new THREE.Mesh(new THREE.CylinderGeometry(.15,4.6,38,24,1,true).translate(0,-19,0),new THREE.ShaderMaterial({transparent:true,depthWrite:false,side:THREE.DoubleSide,blending:THREE.AdditiveBlending,vertexShader:'varying float y;void main(){y=uv.y;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',fragmentShader:'varying float y;void main(){gl_FragColor=vec4(vec3(1.,.93,.75)*floor(y*y*7.+.6)/7.*.20,1.);}'}));b.position.set(0,-1.2,4);b.userData.moves=1;g.add(b);h.beam=b}
    else{const n=new PKit(PAL);n.box(2.6,2.6,6,'#6a5a34',0,-13,0).box(2.7,.2,6.1,'#33372f',0,-11.7,0).box(2.7,.2,6.1,'#33372f',0,-14.3,0);for(let k=0;k<13;k++)for(const q of[-1,1])n.box(.08,2.4,.2,'#57492a',q*1.33,-13,-2.8+k*.46);for(const q of[-1,1])for(const e of[-1,1])n.bar([q*1.25,-11.6,e*2.9],[0,-6,0],.04,'#20221e');n.bar([0,-6,0],[0,-1.6,0],.06,'#20221e');const m=new THREE.Mesh(n.build(),metal);m.castShadow=true;m.userData.moves=1;g.add(m);h.load=m}
    g.userData.moves=1;to.add(g);h.g=g;h.e={k:'rotor',on:true,p:g.position,v:new V};air.push(h.e);crewed.push(h)}
  // the radar on the tower still turns
  const D=new PKit(PAL);D.tube(.35,1.6,'#54584e',0,.8,0,0,0,0,12);{const g=sheet((u,v)=>{const x=(u-.5)*7,y=(v-.5)*2.4;return[x,2.2+y,.055*x*x+.10*y*y]},14,5);D.add(g,'#c2502a');for(let i=0;i<8;i++)D.box(.06,2.5,.06,'#33372f',-3.4+i*.97,2.2,.055*(-3.4+i*.97)**2-.05);D.bar([0,1.4,0],[0,2.2,2.6],.06,'#33372f').box(.9,.24,.3,BONE,0,2.2,2.6)}const dish=new THREE.Mesh(D.build(),metal);dish.position.set(0,27.6,8);dish.userData.moves=1;dish.castShadow=true;to.add(dish);
  const sock=new THREE.Group;{const k=new PKit(PAL);k.tube(.1,8,BONE,0,4,0,0,0,0,8);const m=new THREE.Mesh(k.build(),metal);sock.add(m);const c=new PKit(PAL);for(let i=0;i<5;i++)c.tube(.62-i*.09,.8,i%2?BONE:'#d2562a',0,0,.4+i*.8,PI/2,0,0,14,.53-i*.09);const s=new THREE.Mesh(c.build(),metal);s.position.y=7.8;s.userData.moves=1;sock.add(s);sock.userData.s=s}sock.position.set(-88,floor(-88,-37),-37);to.add(sock);
  // ---- fires that will not go out
  const FIRE=[[-26,.4,-91,1.1],[92,.6,27.5,1.2],[31.5,8.5,-27,.7],[-60.5,1.6,-22,.6]],glow=[0,1].map(i=>{const l=new THREE.PointLight('#ff8a3a',90,24,1.7);l.position.set(FIRE[i][0],2.2,FIRE[i][2]);to.add(l);return l});
  let next=2.5,pass=null,bolt=6;const a=new V,b=new V,fw=new V;
  const start=()=>{const h=rand(0,PI*2),low=Math.random()<.4,n=Math.random()<.3?3:2;pass={t:0,h,y:low?rand(26,30):rand(34,52),n,sp:low?120:105,turn:rand(-.05,.05),x:rand(-34,34),z:rand(-30,30),roll:Math.random()<.35?Math.sign(rand(-1,1)):0};next=rand(13,24)};
  const tidy=thin(all);const step=(t,fx,dt,cam)=>{tidy(cam,dt);U.T.value=t;wind.value=t;dish.rotation.y=t*.9;sock.userData.s.rotation.set(Math.sin(t*1.7)*.07+.12,-.9+Math.sin(t*.6)*.25,0);glow.forEach((l,i)=>l.intensity=80+Math.sin(t*11+i)*16+Math.sin(t*23+i*2)*12);
    if((bolt-=dt)<0)bolt=rand(7,17);U.F.value=bolt<.35?(Math.sin(bolt*60)>0?.55:.1):0;
    for(const[x,y,z,s]of FIRE){if(Math.random()<dt*9*s)fx.puff(x+rand(-.9,.9)*s,y,z+rand(-.9,.9)*s,{r:.26*s,grow:2.2,life:rand(.6,1),heat:1.15,cool:2.2,rise:3.4,col:[.10,.09,.09]});if(Math.random()<dt*5.2*s)fx.puff(x+rand(-.5,.5),y+1.6,z+rand(-.5,.5),{r:.62*s,grow:4,life:rand(3,4.4),rise:3.6,v:a.set(1.4,1.5,.5),col:[.065,.06,.065]});if(Math.random()<dt*2.5)fx.spark(x,y+.6,z,rand(-1,1),rand(2,6),rand(-1,1),{life:rand(.8,1.8),w:.035,g:1,len:.02,col:[6,2,.4]})}
    // jets
    if(!pass&&(next-=dt)<0)start();
    if(pass){const P=pass;P.t+=dt;const s=(P.t-4.6)*P.sp,h=P.h+P.turn*(P.t-4.6);for(const e of air){if(e.k!=='jet')continue;const on=e.i<P.n;e.on=on;e.g.visible=on;if(!on)continue;const side=[0,1,-1][e.i]*15,back=e.i?17:0;fw.set(Math.sin(h),0,Math.cos(h));e.v.copy(fw).multiplyScalar(P.sp);const q=s-back;e.p.set(P.x+Math.sin(P.h+P.turn*(P.t-4.6)*.5)*q+Math.cos(h)*side,P.y+(q/330)**2*46+(e.i?2.5:0)+Math.sin(t*1.3+e.i)*.4,P.z+Math.cos(P.h+P.turn*(P.t-4.6)*.5)*q-Math.sin(h)*side);
        e.g.position.copy(e.p);const over=clamp((P.t-4.2)/1.5,0,1);e.g.rotation.set(-Math.atan2(2*q*46/(330*330),1),h,-P.turn*9+Math.sin(t*.9+e.i*2)*.07+(P.roll&&!e.i?P.roll*PI*2*over*over*(3-2*over):0),'YXZ');e.fl.forEach((f,i)=>f.scale.set(1,1,.82+.25*Math.sin(t*47+i*2)))}
      if(P.t>9.6){pass=null;for(const e of air)if(e.k==='jet'){e.on=false;e.g.visible=false}}}
    // helicopters
    for(const o of crewed){const a_=o.a+t*o.w*o.dir,R=o.R+Math.sin(t*.13+o.a)*9;b.copy(o.g.position);o.g.position.set(o.cx+Math.cos(a_)*R,o.y+Math.sin(t*.31+o.a)*3,o.cz+Math.sin(a_)*R*.86);if(dt>0)o.e.v.copy(o.g.position).sub(b).divideScalar(dt).clampLength(0,40);const yaw=Math.atan2(-Math.sin(a_)*o.dir,Math.cos(a_)*.86*o.dir);o.g.rotation.set(.13+Math.sin(t*.7)*.02,yaw,-o.dir*-.17+Math.sin(t*.9+o.a)*.03,'YXZ');const p=o.g.userData.p;p.rot.rotation.y=t*27;p.tro.rotation.x=t*41;o.nav.visible=(t*1.4+o.a)%1<.18;if(o.load)o.load.rotation.set(-.13+Math.sin(t*.8)*.05,0,Math.sin(t*.63)*.07);if(o.beam)o.beam.rotation.set(-.30+Math.sin(t*.45)*.22,0,-.25+Math.sin(t*.37)*.35)}};
  return{step,air,fly:start,peek:()=>pass}}
