// The four cars. Bodies come from Infini-Rally (models.js); everything bolted on, the paint and the guns are new.
import * as THREE from 'three';
import {mergeGeometries} from './merge.js';
import {MODELS,geo} from './models.js';
import {toon} from './toon.js';
const V=THREE.Vector3;
// hp: health. The driving numbers are Infini-Rally's data for the same bodies. mg: where the guns sit [x,y,z]. voice: which engine it sounds like
export const CARS={
 veil:{mesh:'hakone',name:'Veil',driver:'Sister Null',kind:'Stealth',line:'You hear the gears. Then nothing.',voice:'hakone',red:8000,hp:255,z100:3.5,mass:1420,hcg:.46,T:660,gears:[2.9,2.0,1.48,1.16,.94,.78],fin:4.1,fs:.33,lock:.8,lag:.35,k:[40e3,37e3],c:[3650,3400],arb:[18e3,13e3],trav:[.14,.15],wd:.55,Cl:.7,Cd:.84,vmax:46,special:'Vanish',tell:'Disappear for six seconds. Your first hits from hiding do double damage.',
  paint:['#17161d','#2c2838','#8f7bff'],rough:.42,metal:.55,style:0,armour:'#23222b',glow:'#8f7bff',mg:[.62,.98,1.25]},
 ripsaw:{mesh:'corvo',name:'Ripsaw',driver:'Dutch Calloway',kind:'Aggro',line:'Brakes are for people with plans.',voice:'corvo',red:8200,hp:300,z100:3.7,mass:1290,hcg:.45,T:640,gears:[2.9,2.05,1.55,1.22,1],fin:4.7,fs:.42,lock:.8,lag:.4,k:[37e3,35e3],c:[3400,3200],arb:[14e3,14e3],trav:[.15,.16],wd:.56,Cl:.9,Cd:.92,vmax:43,special:'Rocket ram',tell:'Two seconds of rocket thrust. Hit someone with it.',
  paint:['#e9e1cf','#d8361f','#1d1a1c'],rough:.5,metal:.15,style:1,armour:'#5b5650',glow:'#ff5a2a',mg:[.60,1.0,1.05]},
 bulwark:{mesh:'trophy',name:'Bulwark',driver:'Major Oyelaran',kind:'Military',line:'Requests your coordinates. Politely.',voice:'trophy',red:6400,hp:375,z100:4.6,mass:2250,hcg:.74,T:1250,gears:[3.3,2.2,1.6,1.22,.98,.8],fin:4.5,fs:.42,lock:.95,lag:.25,k:[42e3,40e3],c:[5600,5400],arb:[24e3,12e3],trav:[.27,.30],wd:.54,Cl:.2,Cd:1.4,vmax:39,special:'Artillery',tell:'Six shells on whoever is in front of you.',
  paint:['#6d7257','#3f4536','#d8c8a0'],rough:.82,metal:.1,style:2,armour:'#4a4f40',glow:'#ffd27a',mg:[.68,1.42,1.2]},
 oldmisery:{mesh:'titan',name:'Old Misery',driver:'Nobody has asked',kind:'Nightmare',line:'It was a rescue truck once.',voice:'titan',red:3800,hp:450,z100:7,mass:3900,hcg:.8,T:5200,gears:[3.1,2.0,1.4,1.05,.85],fin:3.9,fs:.5,lock:.95,lag:0,k:[88e3,86e3],c:[10800,10600],arb:[66e3,20e3],trav:[.24,.26],wd:.55,Cl:.2,Cd:2.0,vmax:35,special:'Scream',tell:'A shockwave that throws everything near you.',
  paint:['#7a4a34','#b9ab93','#3a2722'],rough:.95,metal:.2,style:3,armour:'#54433a',glow:'#9dff5a',mg:[.66,1.62,1.35]}
};
export const ORDER=Object.keys(CARS);
export function prepare(){for(const k in CARS){const c=CARS[k],s=MODELS[c.mesh].s;Object.assign(c,s,{key:k,s})}}

const lin=h=>new THREE.Color(h);
const NOISE=`float h31(vec3 p){p=fract(p*.3183+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float ns(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}`;
// paint, picked from where on the car a point is. uHurt burns and scrapes it as the car takes damage
const STYLE=[`float fac=step(.5,fract(p.z*.62+abs(p.x)*.9+p.y*1.7))*step(.45,ns(floor(p*vec3(2.2,3.1,1.7))));c=mix(A,B,fac);float edge=smoothstep(.03,.0,abs(fract(p.z*.62+abs(p.x)*.9+p.y*1.7)-.5));c=mix(c,C,edge*step(.62,ns(floor(p*vec3(1.1,1.3,.8))+7.))*.9);rgh=mix(.38,.6,fac);`,
 `float t=p.z*.55-p.y*1.1;float saw=abs(fract(p.z*2.4)-.5)*.34;c=mix(A,B,step(.62+saw,p.y+.12*p.z));c=mix(c,C,step(.62+saw,p.y+.12*p.z)*step(p.y+.12*p.z,.68+saw));if(abs(p.x)<.17&&n.y>.6)c=C;if(abs(abs(p.x)-.21)<.018&&n.y>.6)c=A;`,
 `float a=ns(p*vec3(1.5,1.9,1.1)+3.),b=ns(p*vec3(1.9,1.5,1.3)+11.);c=mix(A,B,step(.52,a));c=mix(c,C*.72,step(.66,b));if(p.z>.62*uL.y&&p.z<.68*uL.y&&n.y>.5)c=C;`,
 `float a=ns(p*2.1),b=ns(p*7.3),r=a*.65+b*.35;c=mix(B,A,smoothstep(.40,.52,r+(.9-p.y)*.16));c=mix(c,C,smoothstep(.60,.68,r));float drip=ns(vec3(p.x*9.,p.y*.9,p.z*9.));c=mix(c,C,smoothstep(.62,.75,drip)*.7*step(n.y,.6));rgh=.95;`];
function bodyMat(c){
  return toon({side:THREE.DoubleSide,gloss:[1.3,1,.35,.2][c.style],key:'body'+c.style,head:'uniform vec3 A,B,C;uniform vec2 uL;uniform vec4 uTeam;uniform float uHurt;'+NOISE,
    uniforms:{uHurt:{value:0},A:{value:lin(c.paint[0])},B:{value:lin(c.paint[1])},C:{value:lin(c.paint[2])},uL:{value:new THREE.Vector2(c.zR,c.zF)},uTeam:{value:new THREE.Vector4(0,0,0,0)}},
    colour:`c=A;float rgh=0.;${STYLE[c.style]}
      if(uTeam.a>.5&&abs(p.z-uL.x*.62)<.13)c=uTeam.rgb;
      // grime in hard-edged patches, then scratches to bare metal, then soot
      float g=ns(p*5.)*.6+ns(p*17.)*.4;c*=mix(.80,1.,step(.34,g+p.y*.28));
      float sr=ns(vec3(p.x*30.,p.y*30.,p.z*2.2))*.6+ns(p*3.)*.4;c=mix(c,c*.6+.12,step(.735,sr));
      float sc=ns(p*vec3(3.,4.,3.)+40.)*.7+ns(p*13.)*.3+.18,k=uHurt*.75;float bare=step(.94-k,sc),burn=step(1.03-k,sc);c=mix(c,vec3(.36,.33,.31),bare*step(.02,uHurt));c=mix(c,vec3(.018,.014,.016),burn);gG=1.-max(burn,bare*.5);`})}
// trim and armour: colour per point. Anything brighter than white is a lamp
export const trimMat=(o={})=>toon({vertexColors:true,side:THREE.DoubleSide,gloss:.5,lamps:1,key:'trim',head:NOISE,colour:'if(lit<.5){float w=ns(p*vec3(24.,24.,3.))*.6+ns(p*4.)*.4;c=mix(c,c*1.7+.03,step(.70,w));c*=mix(.72,1.,step(.36,ns(p*6.)));}',...o});

// ---- a box of parts to bolt on
export class Kit{
  constructor(){this.g=[]}
  add(g,col,x=0,y=0,z=0,rx=0,ry=0,rz=0){g=g.index?g.toNonIndexed():g;g.applyMatrix4(new THREE.Matrix4().compose(new V(x,y,z),new THREE.Quaternion().setFromEuler(new THREE.Euler(rx,ry,rz,'YXZ')),new V(1,1,1)));
    const n=g.attributes.position.count,c=new Float32Array(n*3),k=Array.isArray(col)?col:lin(col).toArray();for(let i=0;i<n;i++)c.set(k,i*3);g.setAttribute('color',new THREE.BufferAttribute(c,3));for(const a in g.attributes)if(!['position','normal','color'].includes(a))g.deleteAttribute(a);this.g.push(g);return this}
  box(w,h,d,col,...p){return this.add(new THREE.BoxGeometry(w,h,d),col,...p)}
  both(f){f(1);f(-1);return this}
  tube(r,len,col,x,y,z,rx=Math.PI/2,ry=0,rz=0,seg=10,r2=r){return this.add(new THREE.CylinderGeometry(r2,r,len,seg),col,x,y,z,rx,ry,rz)}
  spike(r,len,col,...p){return this.add(new THREE.ConeGeometry(r,len,6),col,...p)}
  bar(a,b,r,col){const d=new V(b[0]-a[0],b[1]-a[1],b[2]-a[2]),L=d.length(),g=new THREE.CylinderGeometry(r,r,L,7);g.applyQuaternion(new THREE.Quaternion().setFromUnitVectors(new V(0,1,0),d.normalize()));return this.add(g,col,(a[0]+b[0])/2,(a[1]+b[1])/2,(a[2]+b[2])/2)}
  build(){return mergeGeometries(this.g)}
}
const steel='#6b6a6c',dark='#1a1a1d',brass='#b08a3e';
// one gun: a housing with an ammunition drum, and three barrels that spin
function gunParts(big){const s=big?1.25:1,h=new Kit,b=new Kit;
  h.box(.17*s,.17*s,.46*s,dark,0,0,-.12).box(.20*s,.06*s,.30*s,steel,0,.09*s,-.1).tube(.115*s,.15*s,'#33312f',0,-.02,-.30*s,Math.PI/2).box(.06,.13,.16,steel,0,-.13*s,-.05);
  for(let i=0;i<5;i++)h.box(.03,.03,.09*s,brass,.11*s,-.02-i*.012,-.02-i*.05);
  for(let i=0;i<3;i++){const a=i/3*6.283;b.tube(.026*s,.62*s,steel,Math.cos(a)*.052*s,Math.sin(a)*.052*s,.36*s,Math.PI/2,0,0,7)}
  b.tube(.088*s,.05,dark,0,0,.20*s).tube(.088*s,.05,dark,0,0,.58*s);return[h.build(),b.build()]}
function boltOn(c){
  const s=c.s,k=new Kit,a=c.armour,W=s.W,F=s.zF,R=s.zR,belt=z=>{const b=s.belt;for(let i=1;i<b.length;i++)if(z<=b[i][0]){const t=(z-b[i-1][0])/(b[i][0]-b[i-1][0]);return b[i-1][1]+(b[i][1]-b[i-1][1])*t}return b.at(-1)[1]};
  const midz=(s.at+s.ct)/2,gl=lin(c.glow).toArray().map(v=>1+v*1.1);
  if(c.key==='veil'){ // folded plates, a blade nose, light strips
    k.both(q=>{k.box(.05,.26,1.5,a,q*(W+.02),.46,-.05,0,0,q*.22);k.box(.03,.035,1.2,gl,q*(W+.075),.36,-.05);k.box(.42,.03,.75,a,q*.42,belt(1.3)+.05,1.25,.12,0,q*-.1);k.box(.05,.34,.5,a,q*(W-.02),.62,F-.42,0,q*-.35,q*.2);k.box(.36,.05,.55,a,q*.4,s.roof-.02,midz,.02,0,q*-.09);k.tube(.06,.4,dark,q*.38,.3,R-.05);k.box(.03,.4,.62,a,q*.55,belt(R+.4)+.2,R+.42,-.35,0,q*-.35)});
    k.box(1.5,.05,.5,a,0,.22,F+.08,.25).box(1.15,.03,.03,gl,0,.5,F+.07).box(.7,.05,.9,a,0,belt(R+.6)+.12,R+.65,-.2)}
  if(c.key==='ripsaw'){ // a saw-tooth ram, blades, stacks, blower
    k.box(1.72,.16,.14,a,0,.42,F+.16).box(1.6,.09,.1,steel,0,.66,F+.14);for(let i=-4;i<=4;i++)k.spike(.085,.36,'#b9b3aa',i*.19,.42,F+.36,Math.PI/2);
    k.both(q=>{k.bar([q*.55,.42,F+.1],[q*.55,.3,F-.4],.045,dark);k.box(.06,.2,1.5,a,q*(W+.03),.34,0);for(let i=0;i<5;i++)k.spike(.06,.26,'#b9b3aa',q*(W+.17),.36,-.6+i*.3,0,0,q*-Math.PI/2);for(let i=0;i<3;i++)k.tube(.045,.44,'#9c958c',q*(.30+i*.02),belt(1.1)+.22,.92+i*.17,-.35,0,q*-.35)});
    k.box(.36,.2,.46,steel,0,belt(1.05)+.13,1.1).box(.44,.12,.26,'#d8361f',0,belt(1.05)+.29,1.18).tube(.16,.55,'#4b4640',0,s.roof-.38,R+.12);k.tube(.2,.12,dark,0,s.roof-.38,R-.18,Math.PI/2,0,0,12,.15)}
  if(c.key==='bulwark'){ // slab plates, window slats, a mortar in the bed
    k.both(q=>{k.box(.07,.46,1.55,a,q*(W+.05),.78,.0);k.box(.03,.06,.06,steel,q*(W+.1),.92,.5).box(.03,.06,.06,steel,q*(W+.1),.92,-.5).box(.03,.06,.06,steel,q*(W+.1),.64,.5).box(.03,.06,.06,steel,q*(W+.1),.64,-.5);for(let i=0;i<4;i++)k.box(.03,.05,.95,a,q*(s.gw+.0-i*.045),1.36+i*.105,.1);k.bar([q*.72,.55,F+.1],[q*.72,1.12,F+.02],.05,dark);k.box(.34,.2,.5,'#4a4f40',q*.62,1.06,-1.95);k.bar([q*.8,1.25,-.9],[q*.8,1.25,-2.4],.035,dark)});
    k.box(1.85,.34,.12,a,0,.62,F+.16,-.25).box(1.5,.07,.1,dark,0,1.12,F+.03);for(let i=0;i<5;i++)k.box(1.25,.035,.05,a,0,1.36+i*.085,.96-i*.105,.6);
    k.tube(.42,.12,dark,0,1.0,-1.45,0,0,0,14).tube(.17,1.05,'#4a4f40',0,1.42,-1.35,.6,0,0,12).tube(.2,.12,dark,0,1.86,-1.05,.6,0,0,12).box(.5,.4,.5,a,0,1.18,-1.5)}
  if(c.key==='oldmisery'){ // cage, plough, chains, organ pipes that scream
    const y=1.0;k.both(q=>{k.box(.98,.62,.07,'#6b4a3a',q*.47,.68,F+.34,.12,q*.42);k.bar([q*.92,.5,F+.05],[q*.92,1.55,F-.1],.05,dark);k.bar([q*.92,1.55,F-.1],[q*.80,s.roof+.06,s.at],.05,dark);k.bar([q*.80,s.roof+.06,s.at],[q*.80,s.roof+.06,R+.5],.05,dark);for(let i=0;i<4;i++)k.tube(.07+.012*i,.7+i*.16,'#8d8474',q*(.26+i*.17),s.roof-.1+i*.08,R+.02,.12,0,0,9,.1+.012*i);for(let i=0;i<6;i++)k.box(.05,.09,.03,steel,q*(W+.06),1.05-Math.sin(i/5*3.14)*.16,-.75+i*.3,0,i%2*1.57,0);k.spike(.09,.42,'#cfc3a6',q*.75,1.62,F-.05,.5,0,q*-.3);k.box(.05,.4,1.3,'#54433a',q*(W+.04),.74,0)});
    k.box(.16,.62,.12,'#4a352b',0,.68,F+.55);for(let i=-3;i<=3;i++)k.bar([i*.2,1.34,1.12],[i*.18,s.roof-.08,s.at+.06],.018,dark);k.box(1.2,.05,.05,dark,0,s.roof+.12,s.at).both(q=>k.tube(.13,.1,gl,q*.42,s.roof+.24,s.at+.02,Math.PI/2,0,0,12))}
  return k.build()}
let ramG=null,hotG=null;
function ramParts(){if(ramG)return ramG;const k=new Kit,s='#8d8a90';k.box(1.72,.46,.26,s,0,0,.42).box(1.86,.14,.34,'#5a5760',0,.24,.42).box(1.86,.14,.34,'#5a5760',0,-.24,.42);
  k.both(q=>{k.tube(.085,.9,'#c9c4ba',q*.52,0,-.05).tube(.13,.34,'#33313a',q*.52,0,-.36);k.box(.34,.62,.3,'#5a5760',q*.86,0,.40,0,q*-.35);for(let i=0;i<2;i++)k.box(.1,.44,.05,'#e0a12e',q*(.24+i*.34),0,.57,0,0,q*.6)});
  for(let i=-3;i<=3;i++)k.tube(.055,.08,'#c9c4ba',i*.25,.24,.60).tube(.055,.08,'#c9c4ba',i*.25,-.24,.60);for(let i=-1;i<=1;i++)k.add(new THREE.ConeGeometry(.17,.42,4),'#b9b3aa',i*.56,0,.74,Math.PI/2,.0,0);return ramG=k.build()}
const cache={};
function parts(c){if(cache[c.key])return cache[c.key];const m=MODELS[c.mesh],pal=m.s.pal,rgb=q=>{const p=pal[q];if(Array.isArray(p))return p[0]>1.01||p[1]>1.01?p:p.map(v=>Math.pow(v,2.2)*.85);return p==='base'?lin(c.paint[0]).toArray():lin(p==='a'?c.paint[1]:c.paint[2]).toArray()};
  const trim=[];for(const n in m.g)if(!['B','GL','WHEEL'].includes(n)){const g=geo(m,n,rgb).toNonIndexed();trim.push(g)}trim.push(boltOn(c));
  const wh=geo(m,'WHEEL',q=>{const v=rgb(q);return v[0]>1.01?[.2,.2,.2]:v.map(x=>x*.55+.004)});
  const[gh,gb]=gunParts(c.mass>2000);return cache[c.key]={body:geo(m,'B'),glass:geo(m,'GL'),trim:mergeGeometries(trim),wheel:wh,gh,gb}}
const TM=trimMat(),GM=toon({color:'#141a24',side:THREE.DoubleSide,gloss:3,key:'glass',colour:'c+=step(.86,fract((p.x+p.y*1.5+p.z*.6)*1.4))*vec3(.05,.07,.10);'});
export const TEAM=['#ff4a5e','#35c8ff'];
export class CarModel{
  constructor(key,team=-1){const c=this.c=CARS[key],g=parts(c);this.root=new THREE.Group;this.tilt=new THREE.Group;this.root.add(this.tilt);this.bm=bodyMat(c);this.tm=TM;this.gm=GM;
    const add=(ge,m,to=this.tilt)=>{const o=new THREE.Mesh(ge,m);o.castShadow=true;to.add(o);return o};
    this.meshes=[add(g.body,this.bm),add(g.trim,TM),add(g.glass,GM)];
    this.wheels=[0,1,2,3].map(i=>{const a=new THREE.Group,b=new THREE.Group,m=add(g.wheel,TM,b);this.meshes.push(m);if(i%2)m.rotation.y=Math.PI;a.add(b);a.rotation.order='YXZ';a.position.set((i%2?-1:1)*c.tr,c.R,i<2?c.fa:c.ra);this.root.add(a);return{a,b}});
    this.guns=[1,-1].map(q=>{const o=new THREE.Group;o.position.set(q*c.mg[0],c.mg[1],c.mg[2]);const h=add(g.gh,TM,o),b=add(g.gb,TM,o);if(q<0)h.scale.x=-1;this.meshes.push(h,b);this.tilt.add(o);return{o,b,q}});
    const t=team>=0?new THREE.Color(TEAM[team]):null;if(t)this.bm.userData.u.uTeam.value.set(t.r,t.g,t.b,1);this.kick=[0,0];this.gs=0;this.ghost=1}
  hurt(v){this.bm.userData.u.uHurt.value=v}
  muzzle(i,o=new V){const c=this.c;return this.tilt.localToWorld(o.set((i?-1:1)*c.mg[0],c.mg[1],c.mg[2]+.85))}
  // b: a Body, or anything with p, q, st, spin, susp, roll, pitch
  pose(b,dt,firing){this.root.position.copy(b.p);this.root.quaternion.copy(b.q);
    this.wheels.forEach((w,i)=>{w.a.position.y=this.c.R+b.susp[i];w.a.rotation.y=i<2?b.st:0;w.b.rotation.x=b.rot[i]});
    this.gs+=((firing?34:0)-this.gs)*Math.min(1,dt*7);for(const[i,g]of this.guns.entries()){g.b.rotation.z+=this.gs*dt*g.q;this.kick[i]*=Math.exp(-dt*16);g.o.position.z=this.c.mg[2]-this.kick[i]}}
  // the battering ram, shot out on its pistons. k: 0 away, 1 out. hot: boosting, ready to hit
  ram(k,hot){if(k<=0){if(this.rm)this.rm.visible=false;return}if(!this.rm){const o=this.rm=new THREE.Group,h=new THREE.Mesh(ramParts(),TM);h.castShadow=true;h.scale.set(this.c.W/.9,this.c.W>.9||this.c.R>.38?1.2:1,1);this.ho=new THREE.Mesh(hotG||(hotG=new THREE.BoxGeometry(1.5,.09,.06)),new THREE.MeshBasicMaterial({color:'#ff6a20'}));this.ho.position.set(0,0,.66);o.add(h,this.ho);this.tilt.add(o)}
    this.rm.visible=this.ghost===1;this.rm.position.set(0,this.c.R>.38?.78:.52,this.c.zF-.35+.55*k);this.ho.material.color.set(hot?'#ffd890':'#ff5a1c').multiplyScalar(hot?6:1.6)}
  // see-through, for Vanish. 1 is solid
  fade(a){if(a===this.ghost)return;const was=this.ghost<1;this.ghost=a;if(a<1){if(!was){this.gx=new THREE.MeshBasicMaterial({color:'#9a8cff',transparent:true,opacity:.1,depthWrite:false,blending:THREE.AdditiveBlending});this.meshes.forEach(m=>{m.userData.m=m.material;m.material=this.gx;m.castShadow=false})}this.gx.opacity=a}else if(was){this.meshes.forEach(m=>{m.material=m.userData.m;m.castShadow=true});this.gx.dispose()}}
  dispose(){this.root.parent?.remove(this.root);this.bm.dispose()}
}
