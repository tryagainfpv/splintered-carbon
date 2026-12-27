// The vehicles: their numbers, their paint, and the working model of each. Shapes come from Blender (models/), through models.js.
import * as THREE from 'three';
import {mergeGeometries} from './merge.js';
import {MODELS,geo} from './models.js';
import {toon} from './toon.js';
const V=THREE.Vector3;
// hp: health. The driving numbers follow Infini-Rally's data sheets. voice: which engine it sounds like. act: the special attack
const T4={arb:[16e3,13e3],trav:[.15,.16],wd:.55,Cl:.7,k:[39e3,37e3],c:[3600,3400]},TR={arb:[26e3,13e3],trav:[.26,.28],wd:.55,Cl:.2,k:[46e3,44e3],c:[6000,5800]},HV={arb:[66e3,24e3],trav:[.22,.24],wd:.55,Cl:.2,k:[88e3,86e3],c:[10800,10600]};
export const CARS={
 ironwake:{name:'Ironwake',driver:'Cass Verrill',kind:'Muscle',line:'Built for one straight road. Still looking for it.',voice:'corvo',red:7200,...T4,hp:320,z100:3.8,mass:1650,hcg:.46,T:820,gears:[2.9,2.05,1.55,1.2,1],fin:4.3,fs:.38,lock:.8,lag:.3,Cd:.95,vmax:43,act:'ram',special:'Rocket ram',tell:'Two seconds of rocket thrust. Hit someone with it.',paint:['#2b2a2f','#a92c1b','#6f6c69'],style:0,gloss:.8},
 tensile:{name:'Tensile',driver:'Ito Marsh',kind:'Tuner',line:'Everything bolted on. Nothing left out.',voice:'hakone',red:8200,...T4,hp:270,z100:3.5,mass:1400,hcg:.45,T:680,gears:[2.9,2.0,1.48,1.16,.94,.78],fin:4.1,fs:.36,lock:.85,lag:.3,Cd:.84,vmax:45,act:'swarm',special:'Rocket swarm',tell:'Eight small rockets that split up and hunt.',paint:['#1f86a8','#2c2e35','#e8762a'],style:1,gloss:1.2},
 sharkbite:{name:'Sharkbite',driver:'Lena Quill',kind:'Supercar',line:'If you can hear it, it already passed.',voice:'hakone',red:8600,...T4,hp:255,z100:3.2,mass:1350,hcg:.40,T:740,gears:[2.9,2.0,1.5,1.18,.96,.8],fin:3.9,fs:.32,lock:.8,lag:.25,Cd:.78,vmax:48,act:'bite',special:'Bite',tell:'A burst of speed. Whatever you hit is torn up, and you are patched up.',paint:['#868b95','#2c2d34','#d6281f'],style:2,gloss:1.4},
 lastfare:{name:'Last Fare',driver:'Moe Pasternak',kind:'Taxi',line:'The meter is running. You should be too.',voice:'corvo',red:6400,...T4,hp:330,z100:4.3,mass:1850,hcg:.50,T:800,gears:[3.0,2.05,1.5,1.18,.96],fin:4.3,fs:.4,lock:.9,lag:.25,Cd:1.0,vmax:41,act:'oil',special:'Oil slick',tell:'Four seconds of oil out of the back. Anyone who follows you spins.',paint:['#e6a319','#1d1c1f','#ece7da'],style:3,gloss:.7},
 scorpion:{name:'Scorpion',driver:'Sgt. Abara',kind:'Recon',line:'Seen you for the last six minutes.',voice:'trophy',red:6200,...TR,hp:370,z100:4.6,mass:2500,hcg:.72,T:1350,gears:[3.3,2.2,1.6,1.22,.98,.8],fin:4.6,fs:.48,lock:.95,lag:.2,Cd:1.4,vmax:40,act:'artillery',special:'Artillery',tell:'Six shells on whoever is in front of you.',paint:['#b08d5f','#6d5638','#4b4538'],style:4,gloss:.25},
 warhorse:{name:'Warhorse',driver:'June Halloran',kind:'Pickup',line:'Hauls feed on weekdays.',voice:'trophy',red:6000,...TR,hp:390,z100:4.8,mass:2700,hcg:.74,T:1450,gears:[3.3,2.2,1.6,1.22,.98,.8],fin:4.6,fs:.45,lock:.95,lag:.2,Cd:1.5,vmax:39,act:'over',special:'Overdrive',tell:'Six seconds of blast rounds, and the guns cannot overheat.',paint:['#6a6f42','#97845a','#3c4030'],style:5,gloss:.3},
 frostbite:{name:'Frostbite Express',driver:'Walt Imber',kind:'Delivery',line:'Keep frozen. No refunds.',voice:'trophy',red:5200,...HV,hp:420,z100:5.8,mass:3300,hcg:.80,T:2600,gears:[3.1,2.0,1.4,1.05,.85],fin:4.3,fs:.45,lock:.95,lag:.1,Cd:1.8,vmax:36,act:'freeze',special:'Cold front',tell:'Freezes everyone close to you. They crawl for a few seconds.',paint:['#ded4bd','#3f8f93','#b8392a'],style:6,gloss:.3},
 crusher:{name:'Crusher 88',driver:'Big Teodor',kind:'Wrecker',line:'You called for a tow.',voice:'titan',red:4000,...HV,hp:440,z100:6.4,mass:3800,hcg:.84,T:4600,gears:[3.1,2.0,1.4,1.05,.85],fin:3.9,fs:.5,lock:.95,lag:0,Cd:1.9,vmax:35,act:'hook',special:'Tow hook',tell:'Hooks the car in front of you, yanks it in and wrecks its week.',paint:['#d9921b','#35332f','#1c1b1d'],style:7,gloss:.4},
 deadweight:{name:'Deadweight',driver:'Mother Kessler',kind:'Semi',line:'Does not stop. Has not been asked twice.',voice:'titan',red:3800,...HV,hp:500,z100:7.4,mass:4800,hcg:.88,T:6200,gears:[3.1,2.0,1.4,1.05,.85],fin:3.9,fs:.45,lock:1,lag:0,Cd:2.2,vmax:33,act:'scream',special:'Air horn',tell:'A shockwave that throws everything near you.',paint:['#7a3325','#6b6a6c','#3b2018'],style:8,gloss:.25},
 marrow:{name:'Marrow',driver:'The Undersigned',kind:'Motorcycle',line:'One seat. No passengers. No witnesses.',voice:'kestrel',red:7600,...T4,hp:210,z100:3.0,mass:620,hcg:.34,T:330,gears:[2.9,2.0,1.48,1.16,.94,.78],fin:4.2,fs:.45,lock:.8,lag:.1,Cd:.55,vmax:49,act:'vanish',special:'Vanish',tell:'Disappear for six seconds. Your first hits from hiding do double damage.',paint:['#d9cdb4','#3a3a3f','#d9701f'],style:9,gloss:.8}
};
export const ORDER=Object.keys(CARS);
// everything the model knows about itself: where the wheels, guns, pipes and lamps are. Nothing about them is typed in by hand
export function prepare(){for(const k of ORDER){const c=CARS[k],M=MODELS[k];if(!M){delete CARS[k];continue}const s=M.s,b=s.box;Object.assign(c,{key:k,s,W:s.W,tr:s.tr,fa:s.fa,ra:s.ra,R:s.R,Rr:s.Rr,rw:.13,roof:s.roof||b[1][1],zF:s.zF,zR:s.zR,sill:s.sill||.3,at:.2,ct:-.6,ext:.05,bike:!!s.bike});c.rf=c.roof;const g=s.guns;c.mg=[Math.abs(g[0].at[0]),g[0].at[1],g[0].at[2]]}for(let i=ORDER.length-1;i>=0;i--)if(!CARS[ORDER[i]])ORDER.splice(i,1)}

const lin=h=>new THREE.Color(h);
const NOISE=`float h31(vec3 p){p=fract(p*.3183+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float ns(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}`;
// paint, picked from where on the car a point is. uHurt burns and scrapes it as the car takes damage
const HAZ=`step(.5,fract((p.x*.7+p.y+p.z*.7)*4.2))`;
const STYLE=[
 // charcoal, with torn red streaks that run back from the front wheel
 `float s=abs(p.x)>.5&&n.y<.75?1.:0.;float t=(p.y-.50)*3.2+(ns(vec3(p.z*2.6,p.y*11.,1.))-.5)*1.5+(ns(vec3(p.z*7.,p.y*23.,4.))-.5)*.8;float run=smoothstep(1.3,-2.3,p.z);c=mix(A,B,s*step(abs(t-.35),run*.62));c=mix(c,C,step(.74,ns(p*vec3(2.,2.6,1.1)+5.)));`,
 // bright side, carbon bonnet and roof, twin orange slashes
 `float top=step(.62,n.y)*step(abs(p.x),.62);c=mix(A,B,top);float w=step(.5,fract((p.x+p.z)*26.))*.5+step(.5,fract((p.x-p.z)*26.))*.5;c*=1.-top*(.22*w);c=mix(c,B,step(p.y,.36));if(n.y<.7){float d=p.z*.72+p.y-.42;c=mix(c,C,step(abs(d),.075)+step(abs(d+.20),.028));}`,
 // silver over dark, with a jagged red bolt along the shoulder
 `float z=p.z*1.25,zg=abs(fract(z)-.5)*2.;float y=.50+.10*step(.5,fract(z*.5))+(zg-.5)*.20;c=mix(A,B,step(p.y,.30));if(n.y<.72&&abs(p.x)>.4&&p.z<1.55){c=mix(c,C,step(abs(p.y-y-.02),.045*smoothstep(-2.3,-.2,p.z)+.012));}if(n.y>.55&&p.z>.55){float v=abs(p.x)-(p.z-.55)*.34;c=mix(c,B,step(v,.10));c=mix(c,C,step(abs(v-.13),.022));}`,
 // cab yellow with a checkered belt
 `if(abs(n.x)>.4&&abs(p.y-.80)<.066){float q=step(.5,fract(p.z*7.5))+step(0.,p.y-.80);c=mod(q,2.)<1.?B:C;}c=mix(c,A*.62,step(.70,ns(p*vec3(1.3,2.,.9)+2.)));`,
 // blocky desert camouflage
 `vec3 q=floor(p*vec3(9.,9.,9.))/9.;float a=ns(q*vec3(1.7,1.9,1.4)+3.),b=ns(q*vec3(2.2,1.7,1.8)+21.);c=mix(A,B,step(.55,a));c=mix(c,C,step(.63,b));`,
 // farm green, sun-faded patches
 `float a=ns(p*vec3(1.2,1.5,.8)+3.);c=mix(A,B,step(.60,a)*.75);c=mix(c,C,step(.68,ns(p*vec3(1.7,1.2,1.1)+13.)));`,
 // cream box with teal and red bands swept across it, rusting from the bottom
 `float d=p.z*.80-p.y*.75+1.35;if(abs(n.x)>.5||n.y>.6){c=mix(c,B,step(abs(d-.02),.17));c=mix(c,C,step(abs(d-.42),.15));}c=mix(c,B,step(p.y,.86)*step(1.35,p.z));float r=ns(p*vec3(3.,2.,3.)+7.)+(.62-p.y)*.35;c=mix(c,vec3(.17,.066,.03),step(.70,r));`,
 // wrecker yellow, dark bonnet, hazard stripes over the arches
 `c=mix(A,B,step(.6,n.y)*step(.9,p.z)*step(abs(p.x),.74));c=mix(c,mix(A,C,step(.5,fract((p.z+p.y)*5.))),step(p.y,.74)*step(abs(p.z)-1.9,.0)*step(1.25,abs(p.z))*0.);c=mix(c,vec3(.16,.07,.035),step(.72,ns(p*vec3(2.4,1.8,2.4)+4.)+(.7-p.y)*.16));`,
 // old oxide red over grey primer
 `float a=ns(p*vec3(1.6,1.1,1.3)+2.)*.7+ns(p*5.)*.3;c=mix(A,B,step(.60,a+(p.y-1.6)*.10));c=mix(c,C,step(.72,ns(p*vec3(5.,1.2,5.)+9.)+(1.2-p.y)*.05));`,
 // bone tank with orange bars
 `float d=p.z*.9+p.y*.5;c=mix(A,B,step(p.y,.80)*.9);if(p.y>.66&&abs(n.x)>.35)c=mix(c,C,step(.55,fract(d*9.))*step(abs(d-.62),.17));c=mix(c,A*.55,step(.70,ns(p*9.)));`];
function bodyMat(c){
  return toon({side:THREE.DoubleSide,gloss:c.gloss,key:'body'+c.style,head:'uniform vec3 A,B,C;uniform vec2 uL;uniform vec4 uTeam;uniform float uHurt;'+NOISE,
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
let ramG=null,hotG=null;
function ramParts(){if(ramG)return ramG;const k=new Kit,s='#8d8a90';k.box(1.72,.46,.26,s,0,0,.42).box(1.86,.14,.34,'#5a5760',0,.24,.42).box(1.86,.14,.34,'#5a5760',0,-.24,.42);
  k.both(q=>{k.tube(.085,.9,'#c9c4ba',q*.52,0,-.05).tube(.13,.34,'#33313a',q*.52,0,-.36);k.box(.34,.62,.3,'#5a5760',q*.86,0,.40,0,q*-.35);for(let i=0;i<2;i++)k.box(.1,.44,.05,'#e0a12e',q*(.24+i*.34),0,.57,0,0,q*.6)});
  for(let i=-3;i<=3;i++)k.tube(.055,.08,'#c9c4ba',i*.25,.24,.60).tube(.055,.08,'#c9c4ba',i*.25,-.24,.60);for(let i=-1;i<=1;i++)k.add(new THREE.ConeGeometry(.17,.42,4),'#b9b3aa',i*.56,0,.74,Math.PI/2,.0,0);return ramG=k.build()}
const cache={};
const rgbOf=pal=>q=>{const p=pal[q];return p[0]>1.01?p:p.map(v=>Math.pow(v,2.2)*.9+.002)};
// the body, trim, glass and wheels of a vehicle with nobody in it, for cars that are only parked
export function hulk(key){const c=CARS[key],s=c.s,g=parts(c),m=bodyMat(c);m.userData.u.uHurt.value=.55;const o=[];for(const[k,t]of[['B',m],['T',TM],['GL',GM]])for(const q of g[k]||[])o.push([q,t,new THREE.Matrix4,k==='T']);for(let i=0;i<4;i++){const q=i%2?-1:1,r=i>1;for(const w of g[r?'WR':'WF']||[])o.push([w,TM,new THREE.Matrix4().compose(new V(q*(r?s.trr:s.tr),(r?c.Rr:c.R)-.05,r?c.ra:c.fa),new THREE.Quaternion().setFromEuler(new THREE.Euler(0,q<0?Math.PI:0,0)),new V(1,1,1)),1])}return o}
function parts(c){if(cache[c.key])return cache[c.key];const m=MODELS[c.key],rgb=rgbOf(m.s.pal),o={};for(const n in m.g){const k=n.split('~')[0];(o[k]=o[k]||[]).push(geo(m,n,k==='B'||k==='GL'||k==='FB'||k==='RV'?null:rgb))}return cache[c.key]=o}
// leather: a broad soft shine and only a little dust
const LM=trimMat({gloss:.35,key:'leather',colour:'if(lit<.5){c*=mix(.86,1.,step(.40,ns(p*9.)));c=mix(c,c*1.25+.012,step(.80,ns(p*vec3(30.,30.,9.))));}'});
const TM=trimMat(),GM=toon({color:'#27384c',side:THREE.DoubleSide,gloss:3,key:'glass',colour:'c+=step(.86,fract((p.x+p.y*1.5+p.z*.6)*1.4))*vec3(.07,.10,.14);'});
export const TEAM=['#ff4a5e','#35c8ff'];
const _v=new V,_w=new V,_m=new THREE.Matrix4;
export class CarModel{
  constructor(key,team=-1){const c=this.c=CARS[key],s=c.s,g=this.g=parts(c);this.root=new THREE.Group;this.tilt=new THREE.Group;this.root.add(this.tilt);this.bm=bodyMat(c);this.meshes=[];
    // tail lamps have a material of their own, so that they can brighten under braking
    this.lm=trimMat({key:'tail',uniforms:{uB:{value:1}},head:NOISE+'uniform float uB;',colour:'if(lit>.5)c=vec3(.03);'});this.lm.userData.u.uB.value=1;
    const add=(k,m,to=this.tilt)=>{for(const ge of g[k]||[]){const o=new THREE.Mesh(ge,m);o.castShadow=true;to.add(o);this.meshes.push(o)}};
    add('B',this.bm);add('T',TM);add('GL',GM);add('TL',this.lm);
    this.wheels=[0,1,2,3].map(i=>{const a=new THREE.Group,b=new THREE.Group,q=i%2?-1:1,r=i>1,k=r?'WR':'WF';a.add(b);a.rotation.order='YXZ';a.position.set(c.bike?0:q*(r?s.trr:s.tr),r?c.Rr:c.R,r?c.ra:c.fa);const h=new THREE.Group;h.rotation.y=q<0?Math.PI:0;b.add(h);if(!c.bike||i%2===0)add(k,TM,h);
      // a second back axle follows the first
      if(r&&s.extra&&!c.bike){const h2=new THREE.Group,b2=new THREE.Group;b2.position.z=s.extra;h2.rotation.y=h.rotation.y;b2.add(h2);a.add(b2);add(k,TM,h2);this.x2=(this.x2||[]);this.x2[i]=b2}
      (c.bike?this.tilt:this.root).add(a);if(c.bike&&i===0)this.fw=a;return{a,b}});
    // the turret turns on its own pivot; every rotary gun spins about its own axis
    if(s.tu){this.tu=new THREE.Group;this.tu.position.set(...s.tu);this.tilt.add(this.tu);const w=new THREE.Group;w.position.set(-s.tu[0],-s.tu[1],-s.tu[2]);this.tu.add(w);add('TU',TM,w);this.tw=w}
    this.guns=s.guns.map((d,i)=>{const o={d,on:d.tu?this.tw:this.tilt,at:new V(...d.at)};if(d.spin){o.b=new THREE.Group;o.b.position.set(...d.spin);o.on.add(o.b);add('G'+i,TM,o.b)}return o});
    if(s.fork)this.rig(s,add);
    const t=team>=0?new THREE.Color(TEAM[team]):null;if(t)this.bm.userData.u.uTeam.value.set(t.r,t.g,t.b,1);this.kick=this.guns.map(()=>0);this.gs=0;this.ghost=1;this.yaw=0;this.lean=0}
  // the motorcycle's front end turns on its steering head, and the rider's hands go with the bars. His arms are solved to reach them
  rig(s,add){const F=s.fork,G=s.rig,V3=a=>new V(...a);this.fk=new THREE.Group;this.fk.position.set(F[0],F[1],F[2]);this.fax=new V(F[3],F[4],F[5]);const w=this.fkw=new THREE.Group;w.position.copy(this.fk.position).negate();this.fk.add(w);this.tilt.add(this.fk);add('FK',TM,w);add('FB',this.bm,w);w.add(this.fw);
    add('RB',LM);this.hd=new THREE.Group;this.hd.matrixAutoUpdate=false;this.tilt.add(this.hd);add('RH',LM,this.hd);add('RV',GM,this.hd);
    const bones=[0,1,2,3,4].map(()=>{const b=new THREE.Bone;b.matrixAutoUpdate=false;this.tilt.add(b);return b}),sk=new THREE.Skeleton(bones,bones.map(()=>new THREE.Matrix4));this.bones=bones;
    for(const ge of this.g.RA||[]){const o=new THREE.SkinnedMesh(ge,LM);o.castShadow=true;o.frustumCulled=false;this.tilt.add(o);o.bind(sk,new THREE.Matrix4);this.meshes.push(o);this.sk=sk}
    this.arm=[1,-1].map(q=>{const m=a=>new V(a[0]*q,a[1],a[2]),S=m(G.shoulder),E=m(G.elbow),W=m(G.wrist);return{S,E,W,a:E.clone().sub(S),b:W.clone().sub(E),pole:E.clone().sub(S.clone().add(W).multiplyScalar(.5)).normalize()}});this.hip=new V(0,G.hip[1],G.hip[2]);this.neck=V3(G.head);this.ride(0,0)}
  ride(st,lean){this.fk.quaternion.setFromAxisAngle(this.fax,st);this.fk.updateMatrix();this.fkw.updateMatrix();const fm=_m.multiplyMatrices(this.fk.matrix,this.fkw.matrix),B=this.bones,q=new THREE.Quaternion,M=new THREE.Matrix4,one=new V(1,1,1);
    // he stays a little more upright than the bike, and looks where he is going
    const about=(p,e,o)=>{q.setFromEuler(new THREE.Euler(...e));return o.compose(p.clone().sub(p.clone().applyQuaternion(q)),q,one)};
    const T=about(this.hip,[0,st*.16,-lean*.22],B[0].matrix);about(this.neck,[0,st*.7,-lean*.45],M);this.hd.matrix.multiplyMatrices(T,M);
    this.arm.forEach((A,i)=>{const S=A.S.clone().applyMatrix4(T),W=A.W.clone().applyMatrix4(fm),d=W.clone().sub(S),l1=A.a.length(),l2=A.b.length(),L=Math.min(d.length(),l1+l2-.002);d.normalize();const x=(l1*l1-l2*l2+L*L)/2/L,h=Math.sqrt(Math.max(0,l1*l1-x*x)),p=A.pole.clone().addScaledVector(d,-A.pole.dot(d)).normalize(),E=S.clone().addScaledVector(d,x).addScaledVector(p,h);
      const put=(b,from,a,at,to)=>{q.setFromUnitVectors(a.clone().normalize(),to.clone().sub(at).normalize());b.matrix.compose(at.clone().sub(from.clone().applyQuaternion(q)),q,one)};put(B[1+i*2],A.S,A.a,S,E);put(B[2+i*2],A.E,A.b,E,W)})}
  // the very end of a barrel, in the world. The bullet and its flash start here
  muzzle(i,o=new V){const g=this.guns[i%this.guns.length];return g.on.localToWorld(o.copy(g.at))}
  pod(i,o=new V){const P=this.c.s.pods;if(!P.length)return this.muzzle(i,o);return(P[0][3]?this.tw:this.tilt).localToWorld(o.set(...P[i%P.length].slice(0,3)))}
  // which way that tube points
  podDir(i,o=new V){const P=this.c.s.pods;if(!P.length)return o.set(0,0,1).transformDirection(this.tilt.matrixWorld);const q=P[i%P.length];return o.set(q[4],q[5],q[6]).transformDirection((q[3]?this.tw:this.tilt).matrixWorld)}
  pipes(f){for(const p of this.c.s.pipes){this.tilt.localToWorld(_v.set(p[0],p[1],p[2]));_w.set(p[3],p[4],p[5]).transformDirection(this.tilt.matrixWorld);f(_v,_w,p[6])}}
  hurt(v){this.bm.userData.u.uHurt.value=v}
  // b: a Body, or anything with p, q, st, susp and rot. o.yaw: where the turret should look. o.brake: lamps
  pose(b,dt,firing,o={}){this.root.position.copy(b.p);this.root.quaternion.copy(b.q);const c=this.c;
    this.wheels.forEach((w,i)=>{w.a.position.y=(i>1?c.Rr:c.R)+(c.bike?0:b.susp[i]);w.a.rotation.y=i<2&&!c.bike?b.st:0;w.b.rotation.x=b.rot[i];if(this.x2?.[i])this.x2[i].rotation.x=b.rot[i]});
    if(c.bike){this.lean+=((o.lean||0)-this.lean)*Math.min(1,dt*7);this.tilt.rotation.z=this.lean;this.ride(b.st*.45,this.lean)}
    if(this.tu){this.yaw+=((o.yaw||0)-this.yaw)*Math.min(1,dt*9);this.tu.rotation.y=this.yaw}
    this.lm.userData.u.uB.value+=((o.brake?3.2:1)-this.lm.userData.u.uB.value)*Math.min(1,dt*14);
    this.gs+=((firing?34:0)-this.gs)*Math.min(1,dt*7);for(const[i,g]of this.guns.entries()){this.kick[i]*=Math.exp(-dt*16);if(g.b)g.b.rotation.z+=this.gs*dt*(i%2?-1:1)}}
  // the battering ram, shot out on its pistons. k: 0 away, 1 out. hot: boosting, ready to hit
  ram(k,hot){if(k<=0){if(this.rm)this.rm.visible=false;return}if(!this.rm){const o=this.rm=new THREE.Group,h=new THREE.Mesh(ramParts(),TM);h.castShadow=true;h.scale.set(this.c.W/.9,this.c.R>.4?1.25:1,1);this.ho=new THREE.Mesh(hotG||(hotG=new THREE.BoxGeometry(1.5,.09,.06)),new THREE.MeshBasicMaterial({color:'#ff6a20'}));this.ho.position.set(0,0,.66);o.add(h,this.ho);this.tilt.add(o)}
    this.rm.visible=this.ghost===1;this.rm.position.set(0,this.c.R>.4?.72:.50,this.c.s.box[1][2]-.42+.55*k);this.ho.material.color.set(hot?'#ffd890':'#ff5a1c').multiplyScalar(hot?6:1.6)}
  // see-through, for Vanish. 1 is solid
  fade(a){if(a===this.ghost)return;const was=this.ghost<1;this.ghost=a;if(a<1){if(!was){this.gx=new THREE.MeshBasicMaterial({color:'#9a8cff',transparent:true,opacity:.1,depthWrite:false,blending:THREE.AdditiveBlending});this.meshes.forEach(m=>{m.userData.m=m.material;m.material=this.gx;m.castShadow=false})}this.gx.opacity=a}else if(was){this.meshes.forEach(m=>{m.material=m.userData.m;m.castShadow=true});this.gx.dispose()}}
  dispose(){this.root.parent?.remove(this.root);this.bm.dispose();this.lm.dispose()}
}
