// Draws Whiteout Array: a great radio dish sunk in the snow, switched off years ago, under the northern lights. The dish itself is a
// bowl to drive in, and every few seconds it still answers something.
import * as THREE from 'three';
import {solids,rounds,floor,edge,EDGE,walls,corners,DISH} from './arena.js';
import {toon} from './toon.js';
import {dress,terrain,weld,board,PKit} from './arenaart.js';
import {N2} from './noise.js';
import {sky,helper,scatter,sheet} from './scenery.js';
import {rng,rand,sstep,clamp,lerp} from './util.js';
const V=THREE.Vector3,PI=Math.PI;
export const SNOW={whiteout:{sun:new V(.50,.60,.62).normalize(),sunC:'#bcd6ff',sunI:2.9,sky:'#5c86c4',earth:'#3c4a72',hemi:1.75,rim:[.38,1,.74],streak:[.50,1,.86],air:'#5a78a8',dust:[.80,.88,1],wind:.9}};
const GROUND=`float r=length(p.xz),a=ns(vec3(p.xz*.045,1.)),b=ns(vec3(p.xz*.30,2.)),d=ns(vec3(p.xz*1.9,3.)),e=ns(vec3(p.xz*6.5,4.));
 // wind-packed snow: broad steps of blue and white, the crest of each drift drawn as a line
 float w=p.x*.34+p.z*.16+sin(p.z*.10)*1.2+ns(vec3(p.xz*.11,7.))*3.4;vec3 s=mix(vec3(.60,.70,.86),vec3(.74,.82,.93),step(.5,a*.55+b*.45));s=mix(s,vec3(.44,.55,.76),step(.62,b*.65+d*.35)*.8);s=mix(s,vec3(.86,.91,.97),step(.67,ns(vec3(p.xz*vec2(.35,.8),5.))*.7+d*.3));
 s=mix(s,vec3(.40,.51,.74),ln(w*.42,.022)*step(.47,a*.4+b*.6)*.75);s+=step(.835,e*.7+d*.3)*.16;
 // where the wind has it off the rock
 float k=ns(vec3(p.xz*.085,9.))*.72+b*.28+(1.-n.y)*1.7;s=mix(s,mix(vec3(.155,.165,.215),vec3(.225,.235,.285),step(.5,d)),step(.735,k));s=mix(s,vec3(.33,.42,.60),step(.705,k)*step(k,.735)*.8);
 // tracks of whatever drove here last, half filled
 float tr=min(abs(abs(p.z-54.-sin(p.x*.045)*7.)-1.05),min(abs(abs(p.x-62.-sin(p.z*.05)*5.)-1.05),abs(abs(p.x+60.-sin(p.z*.04)*4.)-1.05)));s=mix(s,vec3(.38,.48,.69),(1.-step(.26,tr))*step(.36,d*.4+b*.6)*.8);
 c=s;if(r<44.2){
  // the dish: rings of panels on a frame, frost creeping over them, snow lying where the wind drops it
  float an=atan(p.z,p.x)/6.2832,ring=floor(r/4.2),nn=max(6.,floor(ring*6.+6.)),u=an*nn,q=h31(vec3(floor(u),ring,3.));vec3 m=mix(vec3(.225,.275,.345),vec3(.300,.350,.420),step(.5,q));m=mix(m,vec3(.155,.200,.270),step(q,.14));m=mix(m,vec3(.40,.455,.52),step(.90,q));
  float se=max(ln(r/4.2,.020),ln(u,.020*nn/max(1.,r*1.5)));vec2 ho=fract(p.xz*1.15)-.5;m*=1.-.22*step(length(ho),.17)*(1.-smoothstep(12.,42.,distance(cameraPosition,p)));m=mix(m,vec3(.235,.135,.095),step(.66,ns(vec3(an*90.,r*.10,5.))*.65+d*.35)*.75);m=mix(m,vec3(.045,.065,.10),se*.9);
  float fr=ns(vec3(p.xz*.16,12.))*.62+b*.24+d*.14;m=mix(m,vec3(.50,.62,.76),step(.52,fr)*.55);
  float sn=fr+smoothstep(26.,44.,r)*.16+smoothstep(7.,1.5,r)*.0+(p.x*S0.x+p.z*S0.y)/44.*.10;m=mix(m,s,step(.60,sn));m=mix(m,vec3(.36,.47,.68),step(.583,sn)*step(sn,.60));
  // the answer: a ring of light that runs in to the middle and out again
  float P=mod(T,7.),R=P<1.5?44.*(1.-P/1.5):P<1.9?0.:44.*(P-1.9)/2.3,g=(1.-smoothstep(0.,1.5,abs(r-R)))*step(P,4.2);gl=g*(.30+se*2.4)*(1.-step(.60,sn)*.65);gl+=se*.16*step(.5,h31(vec3(floor(u),ring,8.)));
  if(r>42.4)m=mix(vec3(.30,.33,.39),vec3(.62,.44,.10),step(.5,fract(an*88.)))*(.8+.4*b);if(r>41.9&&r<42.4)m=vec3(.05,.06,.09);c=m;}`;
const PAL={'#6a5f68':'#5d6a7c','#8a4a34':'#b4512c','#c08a35':'#dcc27a','#4d4048':'#38424f','#5c4a4e':'#4a5666','#54474f':'#6d7b8e','#4a3d42':'#38424f','#8a3f2c':'#3c5a78','#d79a3a':'#dfe8f2','#7a4636':'#5a6a7c','#5a3830':'#3e4a5a','#a8442f':'#a84a30'};
const STEEL='#5a6878',DARK='#2a323e',WHITE='#dfe8f2',ORANGE='#c4562a',PANEL='#8fa0b4';
const lamp=[2.4,2.0,1.5],red=[2.6,.32,.22],cyan=[.5,2.2,2.3],dead='#18202c';
export function snow(to,wall,metal){
  const Q=rng(53),K=new PKit(PAL),S=new PKit(PAL),W=new PKit(PAL),{put,loc,at}=helper(),here=solids.filter(s=>s.x<320),posts=rounds.filter(s=>s.x<320),wob=(c,a=.05)=>{const k=new THREE.Color(c);k.offsetHSL((Q()-.5)*.01,0,(Q()-.5)*a);return k.toArray()},T={value:0};
  dress(K,S,here,posts,PAL);
  // snow that has settled: a rounded slab, with a ragged lip
  const cap=(s,w,d,y,t=.3)=>{W.add(sheet((u,v)=>{const a=(u-.5)*2,b=(v-.5)*2,h=Math.pow(Math.max(0,1-Math.pow(Math.abs(a),6)),.5)*Math.pow(Math.max(0,1-Math.pow(Math.abs(b),6)),.5);return[a*w/2,h*t*(1+.35*Math.sin(a*5+b*3+s.x)),b*d/2]},10,10),wob('#e6eefa',.03),s.x,y,s.z,0,s.yaw||0)};
  // ---- the masts: three-legged lattice, climbing to the cables
  const tops=[],RX=[0,29,0];
  for(const o of posts){
    if(o.k==='mast'){const H=44,a0=Math.atan2(o.z,o.x),leg=(i,y)=>{const a=a0+i*PI*2/3,r=lerp(1.9,.8,y/H);return[o.x+Math.cos(a)*r,y,o.z+Math.sin(a)*r]};S.tube(2.35,.9,'#6d7787',o.x,.4,o.z,0,0,0,24);W.tube(2.2,.3,'#e6eefa',o.x,.95,o.z,0,0,0,24,1.6);
      for(let i=0;i<3;i++){S.bar(leg(i,0),leg(i,H),.24,ORANGE);for(let k=0;k<14;k++){const y=k*H/14,y1=(k+1)*H/14;S.bar(leg(i,y),leg((i+1)%3,y1),.10,k>>1&1?WHITE:ORANGE);S.bar(leg(i,y1),leg((i+1)%3,y1),.09,k>>1&1?WHITE:ORANGE)}}
      for(const y of[15,29.5])S.tube(2.4,.24,DARK,o.x,y,o.z,0,0,0,18);S.tube(1.7,1.4,STEEL,o.x,H+.4,o.z,0,0,0,14).tube(.12,4,WHITE,o.x,H+3,o.z,0,0,0,6).box(.5,.5,.5,red,o.x,H+5.2,o.z);for(const y of[15.5,30])S.box(.34,.34,.34,red,...leg(0,y));tops.push([o.x,H+.6,o.z]);
      // guy ropes, to blocks outside the driving line
      const c=Math.cos(a0),s=Math.sin(a0);for(const e of[-1,1])for(const y of[H,H*.6]){const X=o.x+c*2-s*e*1.6,Z=o.z+s*2+c*e*1.6;S.bar([X,.8,Z],leg(e>0?1:2,y),.035,'#aab6c4')}}
    else if(o.k==='radome'){const R=o.r*1.1,cy=R*.80,g=new THREE.IcosahedronGeometry(R,2),p=g.attributes.position,lost=o.x===80;for(let i=0;i<p.count;i+=3){const f=[0,1,2].map(k=>[p.getX(i+k),p.getY(i+k),p.getZ(i+k)]),m=f[0].map((_,k)=>(f[0][k]+f[1][k]+f[2][k])/3);if(m[1]<-R*.86)continue;const hole=lost&&m[1]>-R*.1&&m[0]<-R*.15&&Q()<.42||Q()<.025,P=f.map(v=>[o.x+v[0],cy+v[1],o.z+v[2]]);
        if(!hole){const t=new THREE.BufferGeometry;t.setAttribute('position',new THREE.Float32BufferAttribute(P.flat(),3));const n=m.map(v=>v/R);t.setAttribute('normal',new THREE.Float32BufferAttribute([...n,...n,...n],3));W.add(t,wob(m[1]>R*.62?'#e9f1fb':'#c3cfde',.06))}
        for(let k=0;k<3;k++){const a=P[k],b=P[(k+1)%3];if(a[0]+a[1]*3<b[0]+b[1]*3||hole)S.bar(a,b,.075,hole?ORANGE:'#7f90a6')}}
      K.tube(o.r*.92,2.2,'#6d7787',o.x,.7,o.z,0,0,0,32);W.tube(o.r*1.12,.9,'#dfe9f7',o.x,floor(o.x,o.z)+.1,o.z,0,0,0,32,o.r*.95);if(lost){S.add(new THREE.SphereGeometry(1.8,16,10),lamp,o.x,cy,o.z).tube(.5,cy,STEEL,o.x,cy/2,o.z,0,0,0,10)}
      S.box(1.8,2.4,.4,DARK,o.x-o.r*.98,1.4,o.z,0,PI/2).box(.3,.3,.3,lamp,o.x-o.r*1.02,3,o.z).box(.3,.3,.3,red,o.x,cy+R+.2,o.z)}
    else if(o.k==='dish'){const f=floor(o.x,o.z),yaw=[.6,2.2,3.6,5.1,1.2][Math.floor(Q()*5)],tilt=.55+Q()*.35,R=5.6,H=8.4;K.tube(2.2,4.6,wob('#8a97a8'),o.x,f+2,o.z,0,0,0,24,1.7);S.tube(1.75,.5,ORANGE,o.x,f+4.5,o.z,0,0,0,24);S.box(1.0,3.6,2.2,STEEL,o.x-1.1*Math.cos(yaw),f+6.1,o.z+1.1*Math.sin(yaw),0,yaw).box(1.0,3.6,2.2,STEEL,o.x+1.1*Math.cos(yaw),f+6.1,o.z-1.1*Math.sin(yaw),0,yaw);
      const E=new THREE.Euler(-tilt,yaw,0,'YXZ'),M=(x,y,z)=>{const v=new V(x,y,z).applyEuler(E);return[o.x+v.x,f+H+v.y,o.z+v.z]},bowl=(r,a)=>M(Math.cos(a)*r,Math.sin(a)*r,r*r*.055-.2),n0=20;
      K.add(sheet((u,v)=>bowl(.3+v*(R-.3),u*PI*2),30,6),wob('#b7c4d4',.02));for(let i=0;i<n0;i++){const a=i/n0*PI*2,b=(i+1)/n0*PI*2;S.bar(bowl(R,a),bowl(R,b),.12,STEEL);if(i%2)S.bar(M(Math.cos(a)*1.2,Math.sin(a)*1.2,-1.2),bowl(R*.92,a).map((q,k)=>q-(k===1?.05:0)),.08,STEEL);if(i%5===0)S.bar(bowl(R*.75,a),M(0,0,4.2),.08,STEEL)}S.tube(1.3,1.4,STEEL,...M(0,0,-1),PI/2-tilt,yaw,0,16);S.box(.8,.8,1,ORANGE,...M(0,0,4.2),-tilt,yaw).box(.3,.3,.3,red,...M(0,0,4.9));
      // snow lies in the lower half of it
      W.add(sheet((u,v)=>{const a=PI*1.18+u*PI*.64,r=R*(.35+.62*v);return M(Math.cos(a)*r,Math.sin(a)*r,r*r*.055-.2+.22*Math.sin(v*PI)*Math.sin(u*PI)+.03)},10,5),'#e6eefa');cap({x:o.x,z:o.z},6.4,6.4,f-.05,.55)}}
  // ---- the receiver, hung on cables over the middle: a three-cornered truss, a curved arm, a dome, and a long needle
  {const pt=(i,r,y)=>{const a=(30+i*120)*PI/180;return[Math.cos(a)*r,y,Math.sin(a)*r]},Y=RX[1];for(let i=0;i<3;i++){const j=(i+1)%3;for(const y of[Y,Y+2.4])S.bar(pt(i,11,y),pt(j,11,y),.26,STEEL);for(let k=0;k<8;k++){const a=pt(i,11,Y),b=pt(j,11,Y),q=(u,y)=>[lerp(a[0],b[0],u),y,lerp(a[2],b[2],u)];S.bar(q(k/8,Y),q((k+.5)/8,Y+2.4),.11,STEEL).bar(q((k+1)/8,Y),q((k+.5)/8,Y+2.4),.11,STEEL)}S.bar(pt(i,11,Y+1.2),[0,Y+1.2,0],.24,STEEL);S.box(1.2,3.2,1.2,ORANGE,...pt(i,11,Y+1.2)).box(.4,.4,.4,red,...pt(i,11,Y+3.1));
      // three cables from each mast, sagging a little
      const t=tops[i]&&tops.reduce((m,q)=>Math.hypot(q[0]-pt(i,58,0)[0],q[2]-pt(i,58,0)[2])<Math.hypot(m[0]-pt(i,58,0)[0],m[2]-pt(i,58,0)[2])?q:m);for(const e of[-1,0,1]){const b=pt(i,11,Y+2.4),s=[-Math.sin((30+i*120)*PI/180)*e*1.1,0,Math.cos((30+i*120)*PI/180)*e*1.1];let l=null;for(let k=0;k<=8;k++){const u=k/8,q=[lerp(t[0],b[0],u)+s[0],lerp(t[1],b[1],u)-Math.sin(u*PI)*2.2,lerp(t[2],b[2],u)+s[2]];if(l)S.bar(l,q,.085,'#8796a8');l=q}}}
    S.tube(3.2,.9,DARK,0,Y+.2,0,0,0,0,28).add(new THREE.TorusGeometry(6.4,.22,8,40).rotateX(PI/2),STEEL,0,Y-.3,0);for(let k=0;k<12;k++){const a=k/12*PI*2;S.bar([Math.cos(a)*6.4,Y-.3,Math.sin(a)*6.4],[Math.cos(a)*3,Y+.4,Math.sin(a)*3],.08,STEEL);S.box(.3,.2,.3,k%2?cyan:lamp,Math.cos(a)*6.4,Y-.62,Math.sin(a)*6.4)}
    // the arm swings under it on a rail
    const arm=new PKit(PAL);for(const q of[-.8,.8]){let l=null;for(let k=0;k<=20;k++){const a=(k/20-.5)*1.5,p=[q,-1.0-Math.cos(a)*9+3.4,Math.sin(a)*14];if(l)arm.bar(l,p,.16,STEEL);l=p;if(q>0&&k)arm.bar(p,[-.8,p[1],p[2]],.07,STEEL);if(k%2)arm.bar(p,[q,-1.1,p[2]*.72],.07,STEEL)}arm.bar([q,-1.1,-7.6],[q,-1.1,7.6],.18,STEEL)}
    arm.add(new THREE.SphereGeometry(2.9,24,16),'#cdd8e6',0,-7.0,4.8).tube(2.95,.3,ORANGE,0,-7,4.8,0,0,0,28).add(new THREE.SphereGeometry(1.1,16,10),cyan,0,-9.3,4.9).tube(.34,9,WHITE,0,-10.6,-5.2,.22,0,0,12).tube(.5,1,ORANGE,0,-6.4,-4.4,.22,0,0,12).box(.4,.4,.4,red,0,-15,-6.3);
    const m=new THREE.Mesh(arm.build(),metal);m.position.set(0,Y,0);m.castShadow=true;m.userData.moves=1;to.add(m);to.userData.arm=m}
  // ---- the station: a long prefabricated hall on short legs, still heated
  for(const s of here)if(s.k==='station'){put(K,s,16,3.9,30,wob('#a8472a',.02),0,2.5,0);put(S,s,16.3,.35,30.3,WHITE,0,4.62,0);put(S,s,16.2,.7,30.2,DARK,0,.35,0);for(const q of[-1,1]){for(let i=0;i<15;i++)put(K,s,.16,3.6,.3,wob('#8f3b22'),q*8.05,2.5,-14+i*2);for(let i=0;i<7;i++){const on=(i*5+q)%4!==0;put(S,s,.2,1.15,1.7,WHITE,q*8.04,2.9,-12.6+i*4.2);put(S,s,.24,.95,1.5,on?lamp:dead,q*8.05,2.9,-12.6+i*4.2);if(i<6){put(S,s,.12,1.3,.12,DARK,q*8.1,2.9,-12.6+i*4.2)}}
      put(S,s,.3,2.5,1.5,DARK,q*8.06,1.7,-2.1);put(S,s,1.5,.2,2.4,STEEL,q*8.6,3.2,-2.1);put(S,s,.3,.3,.3,red,q*8.3,3.6,-2.1);for(const z of[-9,7]){put(S,s,1,1.4,1.8,STEEL,q*8.4,1.2,z);for(let k=0;k<5;k++)put(S,s,.06,1.1,.12,DARK,q*8.92,1.2,z-.6+k*.3)}
      // icicles
      for(let i=0;i<46;i++){const h=.2+Q()*.75;const p=loc(s,q*8.18,4.42-h/2,-14.6+i*.64);W.add(new THREE.ConeGeometry(.055,h,5).rotateX(PI),[.75,.9,1],...p)}}
      for(let i=0;i<9;i++)put(S,s,15.6,.06,.14,'#7d8b9e',0,4.83,-13+i*3.25);for(const q of[-1,1])for(let i=0;i<8;i++)put(S,s,.5,.05,1.8,i%2?'#dcc27a':DARK,q*7.5,4.84,-13.5+i*3.8);for(let i=0;i<4;i++)put(S,s,2.6,.16,1.2,WHITE,(i%2?-1:1)*4.6,4.86,-10+i*6.6)}
  board(to,'WHITEOUT ARRAY',13,1.15,-69.83,4.1,-34,PI/2,0,'#eef4fb','').position.y=4.05;board(to,'STATION 7',7,1.15,-86.17,4.05,-34,-PI/2,0,'#eef4fb','');
  // pipes along the bridge, lagged and leaking a little
  for(const q of[-1,1])for(const[y,r,c]of[[4.45,.42,PANEL],[3.75,.26,ORANGE]]){S.tube(r,60,c,8,y,-88+q*4.6,0,0,PI/2,12);for(let i=0;i<15;i++)S.tube(r+.06,.3,DARK,-21+i*4.1,y,-88+q*4.6,0,0,PI/2,12)}
  for(const s of here){if(s.k==='block'||s.k.startsWith('box')){const h=Math.max(s.a,s.b);cap(s,s.hx*2.05,s.hz*2.02,h-.01,.24);const y=floor(s.x,s.z);for(const q of[-1,1])W.add(sheet((u,v)=>{const a=(u-.5)*2;return[q*(s.hx-.1+v*(1.2+.4*Math.sin(u*9))),.75*(1-v)*(1-v)*(1-a*a*.6),a*s.hz*1.05]},9,4),'#dfe9f7',s.x,y-.02,s.z,0,s.yaw)}}
  // lamp posts round the rim, low, out of the driving line; and flags on canes to mark the road
  for(let i=0;i<36;i++){const a=i/36*PI*2,x=Math.cos(a)*43.3,z=Math.sin(a)*43.3;S.box(.5,.1,.5,i%3?cyan:red,x,floor(x,z)+.04,z,0,-a)}
  for(let i=0;i<70;i++){const u=i/35*PI*2,r=i<35?66:104,x=Math.cos(u)*r,z=Math.sin(u)*r;if(edge(x,z)>EDGE-4||here.some(s=>Math.hypot(s.x-x,s.z-z)<s.r+1)||posts.some(s=>Math.hypot(s.x-x,s.z-z)<s.r+2))continue;const y=floor(x,z);S.tube(.03,1.5,WHITE,x,y+.7,z,0,Q()*6,(Q()-.5)*.3,5).box(.5,.26,.03,i%2?ORANGE:'#1c2430',x+.22,y+1.3,z,0,.5)}
  // ---- the edge: a snow wall, slatted fence on top, lamps
  walls.forEach((a,i)=>{const p=corners[(i+7)%8],q=corners[i],L=Math.hypot(q[0]-p[0],q[1]-p[1]),n=Math.round(L/3.4),yaw=Math.atan2(-a[0],-a[1]);for(let j=0;j<n;j++){const u=(j+.5)/n,x=lerp(p[0],q[0],u)+a[0]*.8,z=lerp(p[1],q[1],u)+a[1]*.8,y=floor(x-a[0]*2,z-a[1]*2),s=at(x,z,yaw),g=new THREE.IcosahedronGeometry(1,2);g.scale(2.7+Q()*.8,2.0+Q()*1.1,1.6);W.add(g,wob('#dbe6f5',.05),x,y+.5,z,0,yaw+Q()*.3);
    for(let k=0;k<9;k++)put(S,s,.22,2.6+Q()*.3,.06,wob(k%3?'#6a4a38':'#7d5a42',.08),-L/n/2+(k+.5)*L/n/9,y+3.4,.1,0,(Q()-.5)*.07);for(const h of[2.7,4.0])put(S,s,L/n,.1,.05,'#4a3428',0,y+h,.16);if(j%2)put(S,s,.2,4.4,.2,'#3a2c26',0,y+3,-.05);if(j%8===3){put(S,s,.34,13,.34,STEEL,0,y+6,-1);put(S,s,.3,.3,2.6,STEEL,0,y+12.4,.1);put(S,s,1.5,.35,.8,lamp,0,y+12.2,1.3);cap({x:loc(s,0,0,1.3)[0],z:loc(s,0,0,1.3)[2],yaw},1.6,.9,y+12.38,.18)}}});
  // farther out: masts, a line of dishes that all look the same way, a lit village of huts
  for(let i=0;i<9;i++){const x=-190+i*46,z=-190-Math.abs(i-4)*8,y=9,f=(r,a)=>[x+Math.cos(a)*r,y+16+Math.sin(a)*r*.8+r*r*.03,z+r*r*.045-Math.sin(a)*r*.5];K.add(sheet((u,v)=>f(v*13+.2,u*PI*2),24,4),'#93a4ba');K.tube(2.4,16,'#5c6a7e',x,y+6,z-1,0,0,0,10);S.box(.9,.9,.9,red,x,y+30,z)}
  for(let i=0;i<15;i++){const a=.35+i*.17+Q()*.05,d=168+Q()*46,x=Math.cos(a)*d,z=Math.sin(a)*d,y=8;K.box(9,5,7,wob(i%2?'#7c3a28':'#3b5470'),x,y+2,z,0,-a);W.add(new THREE.CylinderGeometry(.6,5.4,3,4,1).rotateY(PI/4),'#e6eefa',x,y+5.8,z,0,-a);for(const q of[-1,1])S.box(.3,1.3,1.4,Q()<.8?lamp:dead,x-Math.cos(a)*4.6+Math.sin(a)*q*1.8,y+2.4,z-Math.sin(a)*4.6-Math.cos(a)*q*1.8,0,-a)}
  weld(to,K,S,wall,metal);
  const snowy=toon({vertexColors:true,gloss:.12,key:'snowcap',world:1,head:N2,colour:'float d=ns(p*2.3),b=ns(p*.7);c=mix(c,vec3(.47,.59,.80),step(.60,b*.6+d*.4)*.65);c+=step(.86,ns(p*7.))*.12;',side:THREE.DoubleSide});{const m=new THREE.Mesh(W.build(),snowy);m.castShadow=m.receiveShadow=true;to.add(m)}
  // ---- ground
  const gm=toon({gloss:.10,key:'snow',world:1,head:N2+'uniform float T;uniform vec2 S0;float gl=0.;',colour:GROUND,uniforms:{T,S0:{value:new THREE.Vector2(.5,.62)}}});{const f=gm.onBeforeCompile;gm.onBeforeCompile=s=>{f(s);s.fragmentShader=s.fragmentShader.replace('#include <emissivemap_fragment>','#include <emissivemap_fragment>\ntotalEmissiveRadiance+=gl*vec3(.25,1.5,1.35);')}}
  const plain=(x,z,e)=>6+Math.sin(x*.022)*2.2+Math.sin(z*.031+x*.012)*2.4+sstep(60,300,e)*26;
  terrain(to,gm,288,192,(x,z)=>{const e=edge(x,z)-EDGE;return e>17?-3:e>0?lerp(Math.min(6.2,floor(x,z)),plain(x,z,e),sstep(0,9,e)):floor(x,z)});
  terrain(to,gm,1100,80,(x,z)=>{const e=edge(x,z)-EDGE;return e<2.5?-14:plain(x,z,e)});
  // ---- pines, bowed under snow
  const tree=(()=>{const k=new PKit;k.tube(.22,1.6,'#3a2a22',0,.7,0,0,0,0,7);for(let i=0;i<5;i++){const y=1.5+i*1.35,r=2.1-i*.36;k.add(new THREE.ConeGeometry(r,2.2,9,1),i%2?'#1c3a40':'#22444a',0,y+.7,0,0,i*.5);k.add(new THREE.ConeGeometry(r*.80,1.55,9,1),'#dfe9f7',0,y+1.12,0,0,i*.5)}return k.build()})(),L=[];
  for(let i=0;i<4200&&L.length<760;i++){const a=Q()*PI*2,d=122+Math.pow(Q(),1.6)*190,x=Math.cos(a)*d,z=Math.sin(a)*d,e=edge(x,z)-EDGE;if(e<4||Math.sin(x*.04)+Math.sin(z*.05+1)<-.55)continue;const s=.9+Q()*1.3;L.push([x,(e<9?lerp(6.2,plain(x,z,e),sstep(0,9,e)):plain(x,z,e))-.3,z,s,Q()*6,null,s*(1+Q()*.4)])}
  scatter(to,tree,L,{key:'pine',vertexColors:true,depthWrite:true});
  // ---- the sky: stars, a small hard moon, hills, and curtains of light that fold as they drift
  const U=sky(to,SNOW.whiteout.sun,`c=mix(vec3(.10,.22,.36),vec3(.045,.085,.20),smoothstep(0.,.28,y));c=mix(c,vec3(.014,.022,.075),smoothstep(.2,.9,y));
     float st=h31(floor(v*190.)),tw=.6+.4*sin(T*2.+st*900.);c+=step(.9966,st)*vec3(.8,.9,1.)*tw*smoothstep(.05,.3,y)*1.5;c+=step(.985,h31(floor(v*330.)))*.10*step(.52,fb(v*4.+3.));
     for(int i=0;i<3;i++){float k=float(i),Y=max(y,.03);vec2 q=v.xz/(Y+.22);float t=T*(.035+.012*k),ph=q.x*(1.1+.3*k)+sin(q.x*.8+t*3.+k*2.)*.9+k*1.7,z=sin(ph+t*4.)*.55+sin(ph*2.3-t*3.+k)*.22+(k-1.)*1.25-.35,d=q.y+z;
       float ray=.35+.65*ns(vec3(q.x*(7.+k*2.)+z*3.,t*5.,k)),f=d>0.?exp(-d*(1.5-.2*k)):exp(d*16.);f*=ray*smoothstep(.02,.14,y);f=floor(f*7.+ray*.6)/7.;
       vec3 g=mix(vec3(.10,1.35,.62),vec3(.55,.28,1.25),smoothstep(.15,1.15,d+k*.18));c+=g*f*(k==1.?.95:.62);}
     float s=dot(v,S);c+=vec3(.12,.18,.28)*smoothstep(.90,1.,s);if(s>.9972){float cr=ns(v*46.);c=mix(vec3(1.9,2.1,2.5),vec3(1.35,1.5,1.9),step(.55,cr));}else if(s>.9960)c=mix(c,vec3(.6,.75,1.),.5);
     float r1=.03+.17*ridge(v,2.6,2.),r2=.008+.085*ridge(v,4.4,7.);if(y<r1){vec3 m=v*vec3(9.,15.,9.);float w=fb(m+2.),sn=step(.40,w+(y/r1-.5)*.55),li=step(w,fb(m+2.+vec3(S.x,S.y,S.z)*.35)+.01);c=mix(vec3(.10,.155,.27),mix(vec3(.20,.30,.48),vec3(.38,.51,.72),li),sn);}if(y<r2)c=vec3(.13,.20,.33);`);
  // ---- falling snow: a box of flakes that goes with the camera
  const N=2600,P=new Float32Array(N*3),Z=new Float32Array(N);for(let i=0;i<N;i++){P.set([Q()*60,Q()*34,Q()*60],i*3);Z[i]=.5+Q()}const fg=new THREE.BufferGeometry;fg.setAttribute('position',new THREE.BufferAttribute(P,3));fg.setAttribute('z',new THREE.BufferAttribute(Z,1));
  const fm=new THREE.ShaderMaterial({transparent:true,depthWrite:false,uniforms:{T,H:{value:900}},vertexShader:`attribute float z;uniform float T,H;varying float a;void main(){vec3 B=vec3(60.,34.,60.),o=cameraPosition-B*.5,q=position+vec3(T*3.4+sin(T*.9+z*9.)*.9,-T*(2.2+z*1.5),T*1.5+cos(T*.7+z*7.)*.9);q=o+mod(q-o,B);vec4 m=viewMatrix*vec4(q,1.);float d=-m.z;a=smoothstep(.6,2.5,d)*(1.-smoothstep(20.,30.,d));gl_PointSize=clamp(z*.085*H/max(d,.5),1.2,14.);gl_Position=projectionMatrix*m;}`,fragmentShader:'varying float a;void main(){float r=length(gl_PointCoord-.5);if(r>.5)discard;gl_FragColor=vec4(.90,.96,1.05,a*.9);}'}),flakes=new THREE.Points(fg,fm);flakes.frustumCulled=false;flakes.renderOrder=6;to.add(flakes);
  // ---- the beam that comes down when the dish answers
  const beam=new THREE.Mesh(new THREE.CylinderGeometry(.5,2.4,26,20,1,true),new THREE.ShaderMaterial({transparent:true,depthWrite:false,side:THREE.DoubleSide,blending:THREE.AdditiveBlending,uniforms:{T,k:{value:0}},vertexShader:'varying vec2 u;void main(){u=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',fragmentShader:'varying vec2 u;uniform float T,k;void main(){float b=.35+.65*step(.5,fract(u.y*7.-T*5.));gl_FragColor=vec4(vec3(.35,2.2,1.9)*b*k,1.);}'}));beam.position.set(0,5.4,0);beam.renderOrder=5;to.add(beam);
  const pulse=new THREE.PointLight('#4affd8',0,60,1.3);pulse.position.set(0,2,0);to.add(pulse);for(const[x,z]of[[-67.5,-30]]){const l=new THREE.PointLight('#ffb060',90,26,1.6);l.position.set(x,3,z);to.add(l)}
  let last=0;return{air:[],step(t,fx,dt,cam){T.value=t;U.T.value=t;fm.uniforms.H.value=innerHeight*.9;to.userData.arm.rotation.y=Math.sin(t*.11)*1.6;const p=t%7,on=p>1.35&&p<2.1?Math.sin((p-1.35)/.75*PI):0;beam.material.uniforms.k.value=on;beam.visible=on>.01;pulse.intensity=on*420+30;if(p>1.35&&last<=1.35&&cam&&cam.position.length()<130)fx.ring(0,-9.4,0,16,.8,'#5affe0',2);last=p;
    // powder blown off the rim and the hill
    if(Math.random()<dt*5){const a=rand(0,6.283),r=rand(44,48),x=Math.cos(a)*r,z=Math.sin(a)*r;fx.puff(x,floor(x,z)+.2,z,{v:new V(rand(2,5),rand(.3,1),rand(.5,2)),r:.22,grow:4,life:rand(1,1.8),rise:.1,drag:.6,col:[.78,.87,1]})}if(Math.random()<dt*2.2)fx.puff(8+rand(-26,26),4.6,-88+(Math.random()<.5?-5:5),{r:.2,grow:5,life:1.6,rise:1.6,col:[.80,.88,1]})}}}
