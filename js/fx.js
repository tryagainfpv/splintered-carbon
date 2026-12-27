// Everything that burns, flies or glows. Smoke and fire are solid, lumpy 3D puffs: lit in steps and inked like the cars, white-hot at
// first, cooling through orange and crimson to soot, then eaten away by holes.
import * as THREE from 'three';
import {toon} from './toon.js';
import {rand,clamp,lerp} from './util.js';
import {ground} from './arena.js';
const V=THREE.Vector3,Q=THREE.Quaternion,M=THREE.Matrix4,UP=new V(0,1,0),Z=new V(0,0,1),a=new V,b=new V,q=new Q,m=new M,sc=new V;
const NOISE=`float h3(vec3 p){p=fract(p*.3183+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float ns(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}`;
const PUFFS=620,SPARKS=1100,BITS=240,MARKS=520;
const add=(col,k=1)=>new THREE.MeshBasicMaterial({color:new THREE.Color(col).multiplyScalar(k),transparent:true,blending:THREE.AdditiveBlending,depthWrite:false,side:THREE.DoubleSide});
export class FX{
  constructor(scene,sun){this.scene=scene;this.t=0;this.shake=0;this.flash=0;this.shocks=[];
    // ---- puffs
    const ico=new THREE.IcosahedronGeometry(1,5),layer=n=>{const g=new THREE.InstancedBufferGeometry().copy(ico),L={g,n:0,a:new Float32Array(n*4),b:new Float32Array(n*4),c:new Float32Array(n*3)};for(const[k,w]of[['a',4],['b',4],['c',3]]){const A=new THREE.InstancedBufferAttribute(L[k],w);A.setUsage(THREE.DynamicDrawUsage);g.setAttribute('p'+k,A);L['A'+k]=A}g.instanceCount=0;return L};this.solid=layer(PUFFS);this.haze=layer(PUFFS);
    this.pm=new THREE.ShaderMaterial({uniforms:{sun:{value:sun},T:{value:0},fogC:{value:new THREE.Color('#a8596a')}},
      vertexShader:`attribute vec4 pa,pb;attribute vec3 pc;varying vec3 vN,vP,vW,vC;varying vec4 vB;${NOISE}
       float soft(){return smoothstep(.45,.56,pc.r);}float bump(vec3 p){float s=pb.z*37.;vec3 o=vec3(s,s*.7,s*1.3+pb.x*.9);float n=ns(p*1.7+o);n=1.-abs(n*2.-1.);float k=ns(p*3.9+o*1.7);k=1.-abs(k*2.-1.);float j=1.-abs(ns(p*8.3+o)*2.-1.);return (n*.40+k*.20+j*.055)*mix(1.,.62,soft());}
       void main(){vec3 p=normalize(position);float e=.09;vec3 t=normalize(cross(p,abs(p.y)<.9?vec3(0,1,0):vec3(1,0,0))),w=cross(p,t);float d=bump(p);vec3 P=p*(.74+d),A=normalize(p+t*e),B=normalize(p+w*e);vN=normalize(cross(A*(.74+bump(A))-P,B*(.74+bump(B))-P));if(dot(vN,p)<0.)vN=-vN;
        vP=p;vB=pb;vC=pc;float sq=1.-.25*pb.y*0.;vec3 W=pa.xyz+P*pa.w*sq;vW=W;gl_Position=projectionMatrix*viewMatrix*vec4(W,1.);}`,
      // pb: age 0..1, heat, seed, holes
      fragmentShader:`uniform vec3 sun,fogC;varying vec3 vN,vP,vW,vC;varying vec4 vB;${NOISE}
       void main(){float s=vB.z*37.;float n=ns(vP*2.6+s)*.6+ns(vP*6.1+s*1.3)*.4;if(n<vB.w*1.02-.02)discard;
        vec3 N=normalize(vN),V=normalize(cameraPosition-vW);float l=dot(N,sun)*.6+N.y*.28+.12;float st=l>.46?1.:l>.12?.66:l>-.18?.42:.26;
        vec3 c=vC*st*mix(vC.r>.5?vec3(.92,.76,.84):vec3(.72,.62,.92),vec3(1.22,1.02,.90),step(.46,l));
        c+=vC*vec3(1.,.55,.4)*step(.66,1.-max(dot(N,V),0.))*step(0.,N.y)*.35;
        // fire lives in the creases, where the puff is thin and hot
        float h=vB.y*1.55+(n-.5)*.95-(1.-abs(dot(N,V)))*.18-.12;
        if(h>1.0)c=vec3(3.6,2.9,1.55);else if(h>.80)c=vec3(3.1,1.5,.20);else if(h>.55)c=vec3(2.5,.62,.07);else if(h>.40)c=vec3(1.05,.13,.05);else if(h>.32)c=vec3(.20,.03,.05);
        if(vB.w>.02&&n<vB.w*1.02+.03)c=vB.y>.2?vec3(3.,.8,.1):c*.55;
        gl_FragColor=vec4(c,1.);}`});
    // dust: the same lumps, but see-through, unlined, and fading at the rim
    this.hm=this.pm.clone();this.hm.uniforms.sun.value=sun;this.hm.transparent=true;this.hm.depthWrite=false;this.hm.fragmentShader=this.pm.fragmentShader.replace(/gl_FragColor=vec4\(c,1\.\);/,'float rim=abs(dot(N,V));float fa=rim>.62?.50:rim>.34?.32:.13;gl_FragColor=vec4(c,fa*(1.-vB.w)*smoothstep(1.2,3.5,length(cameraPosition-vW)));').replace('if(n<vB.w*1.02-.02)discard;','').replace("if(vB.w>.02&&n<vB.w*1.02+.03)c=vB.y>.2?vec3(3.,.8,.1):c*.55;",'');
    for(const[L,M]of[[this.solid,this.pm],[this.haze,this.hm]]){const o=new THREE.Mesh(L.g,M);o.frustumCulled=false;scene.add(o)}this.P=[];
    // ---- streaks: sparks, tracers, embers. Long along their own flight
    const inst=(geo,mat,n)=>{const o=new THREE.InstancedMesh(geo,mat,n);o.count=0;o.frustumCulled=false;o.instanceMatrix.setUsage(THREE.DynamicDrawUsage);o.instanceColor=new THREE.InstancedBufferAttribute(new Float32Array(n*3),3);scene.add(o);return o};
    const sg=new THREE.OctahedronGeometry(1,0);this.streak=inst(sg,new THREE.MeshBasicMaterial({color:'#fff',toneMapped:false}),SPARKS);this.S=[];
    // ---- shards: splinters of carbon plate
    const bg=new THREE.TetrahedronGeometry(1,0);bg.scale(1.3,.34,.8);this.bits=inst(bg,toon({gloss:1,key:'bit'}),BITS);this.bits.castShadow=true;this.B=[];
    // ---- marks on the ground: skids and scorches
    const mg=new THREE.PlaneGeometry(1,1);mg.rotateX(-Math.PI/2);const mm=new THREE.ShaderMaterial({transparent:true,depthWrite:false,polygonOffset:true,polygonOffsetFactor:-3,polygonOffsetUnits:-3,vertexShader:'varying vec2 u;varying vec3 c;void main(){u=uv-.5;c=instanceColor;gl_Position=projectionMatrix*viewMatrix*instanceMatrix*vec4(position,1.);}',fragmentShader:NOISE+'varying vec2 u;varying vec3 c;void main(){float A;if(c.r>.5){float r=length(u)*2.,an=atan(u.y,u.x);r+=(ns(vec3(cos(an)*3.,sin(an)*3.,c.g*50.))-.5)*.7+(ns(vec3(cos(an)*11.,sin(an)*11.,c.g*9.))-.5)*.3;A=r<.55?.82:r<.8?.45:0.;}else A=(ns(vec3(u*vec2(5.,14.),c.g*60.))>.38?1.:.0)*.5;A*=c.b;if(A<.02)discard;gl_FragColor=c.r>1.5?vec4(A>.6?vec3(.16,.62,.03):vec3(.05,.24,.03),A):vec4(.035,.022,.035,A);}'});
    this.marks=inst(mg,mm,MARKS);this.mi=0;this.marks.renderOrder=1;
    // ---- lights and one-off glows
    this.L=[0,1,2].map(()=>{const l=new THREE.PointLight('#ff9a4a',0,34,1.6);scene.add(l);l.userData={k:0,d:1};return l});this.G=[];this.ringG=new THREE.RingGeometry(.80,1,56);this.ringG.rotateX(-Math.PI/2);this.starG=star();this.beamG=new THREE.CylinderGeometry(1,1,1,8,1,true);this.beamG.translate(0,.5,0);this.beamG.rotateX(Math.PI/2);
    this.dome=new THREE.SphereGeometry(1,28,16)}
  // o: v velocity, r size, grow, life, heat, cool, col, rise, drag, delay
  puff(x,y,z,o){if(this.P.length>=PUFFS)this.P.shift();this.P.push({x,y,z,vx:o.v?.x||0,vy:o.v?.y||0,vz:o.v?.z||0,r:o.r,g:o.grow??1.8,L:o.life,t:-(o.delay||0),h:o.heat??0,k:o.cool??3,c:o.col||SMOKE,up:o.rise??1.4,d:o.drag??2.2,s:Math.random(),hole:o.hole??.45})}
  spark(x,y,z,vx,vy,vz,o={}){if(this.S.length>=SPARKS)this.S.shift();this.S.push({x,y,z,vx,vy,vz,L:o.life||.6,t:0,w:o.w||.035,len:o.len||.035,g:o.g??16,c:o.col||HOT,max:o.max||9,b:o.g===0?0:1})}
  bit(x,y,z,vx,vy,vz,o={}){if(this.B.length>=BITS)this.B.shift();this.B.push({x,y,z,vx,vy,vz,q:new Q().random(),w:new V().randomDirection(),ws:rand(4,18),s:o.s||rand(.08,.3),t:0,L:o.life||rand(1.6,3.4),c:o.col||CARBON,trail:o.trail||0,tt:0})}
  mark(kind,x,z,y,sx,sz,yaw,k=1){const i=this.mi++%MARKS,g=ground(x,z,y+.5),e=.6,nx=ground(x+e,z,y+1)-ground(x-e,z,y+1),nz=ground(x,z+e,y+1)-ground(x,z-e,y+1);a.set(-nx/(2*e),1,-nz/(2*e)).normalize();if(a.y<.6)return;q.setFromUnitVectors(UP,a).multiply(new Q().setFromAxisAngle(UP,yaw));this.marks.setMatrixAt(i,m.compose(b.set(x,g+.03,z),q,sc.set(sx,1,sz)));this.marks.instanceColor.setXYZ(i,kind,Math.random(),k);this.marks.count=Math.min(MARKS,this.mi);this.marks.instanceMatrix.needsUpdate=this.marks.instanceColor.needsUpdate=true}
  light(x,y,z,k,d=.35,col='#ff9a4a',r=34){const l=this.L.reduce((p,c)=>c.intensity<p.intensity?c:p);l.position.set(x,y,z);l.color.set(col);l.distance=r;l.userData={k,d,t:0};l.intensity=k}
  glow(geo,mat,f,life){const o=new THREE.Mesh(geo,mat);o.frustumCulled=false;this.scene.add(o);const g={o,f,L:life,t:0};f(o,0,0);this.G.push(g);return o}
  ring(x,y,z,r,life=.45,col='#ffb070',k=2.4){this.glow(this.ringG,add(col,k),(o,t)=>{const e=1-(1-t)**3;o.position.set(x,y+.12,z);o.scale.set(r*e+.1,1,r*e+.1);o.material.opacity=(1-t)**1.5},life)}
  starburst(x,y,z,r,life=.09,col='#fff0c8',k=5){const roll=rand(0,6);this.glow(this.starG,add(col,k),(o,t)=>{o.position.set(x,y,z);o.quaternion.copy(this.cam?.quaternion||q.identity());o.rotateZ(roll);o.scale.setScalar(r*(.7+t*.6));o.material.opacity=1-t*t},life)}
  shock(x,y,z,k){this.shocks.push({p:new V(x,y,z),t:0,k})}
  near(x,y,z){return this.cam?this.cam.position.distanceTo(a.set(x,y,z)):50}
  jolt(x,y,z,k){this.shake=Math.min(1.4,this.shake+k*clamp(1-this.near(x,y,z)/75,0,1)**1.5)}

  // ---- the big one. s: 1 is a missile, 1.7 a car
  explode(x,y,z,s=1,o={}){
    const far=this.near(x,y,z)>95?.5:1,n=k=>Math.round(k*far),g=ground(x,z,y+1),low=y-g<2.5*s;
    this.starburst(x,y+.4*s,z,4.2*s,.10);this.starburst(x,y+.4*s,z,2.4*s,.17,'#ffb04a',4);
    this.light(x,y+1.6*s,z,330*Math.min(4,s*s),.5,o.col||'#ff8a3a',26+22*s);this.shock(x,y,z,s);this.jolt(x,y,z,.55*s);if(this.near(x,y,z)<16)this.flash=Math.max(this.flash,.16*s);
    // the fireball: a core that swells, a crown that boils upward, and a skirt that hugs the ground
    for(let i=0;i<n(7);i++){a.randomDirection();this.puff(x+a.x*.5*s,y+.5*s+a.y*.4*s,z+a.z*.5*s,{v:a.multiplyScalar(rand(3,7)*s),r:rand(.6,.95)*s,grow:rand(1.9,2.6),life:rand(.9,1.5),heat:1.05,cool:rand(1.5,2.3),rise:rand(2.5,5)*s,drag:4.2,col:SOOT})}
    for(let i=0;i<n(9);i++){a.randomDirection();a.y=Math.abs(a.y)*1.3;this.puff(x+a.x*.7*s,y+.7*s,z+a.z*.7*s,{v:a.multiplyScalar(rand(5,12)*s),r:rand(.35,.7)*s,grow:rand(2,3),life:rand(1.5,2.9),heat:rand(.7,1),cool:rand(1.6,3),rise:rand(2,4.6)*s,drag:3.4,col:i%3?SOOT:SMOKE,delay:rand(0,.07)})}
    if(low)for(let i=0,k=n(18);i<k;i++){const A=i/k*6.283+rand(-.2,.2),v=rand(11,17)*s;this.puff(x+Math.cos(A)*.6*s,g+.3*s,z+Math.sin(A)*.6*s,{v:b.set(Math.cos(A)*v,rand(.2,1.2),Math.sin(A)*v),r:rand(.32,.55)*s,grow:rand(2.2,3.4),life:rand(.6,1.15),heat:i%4?0:.5,cool:4,rise:.9,drag:4.2,col:DUST,hole:.22})}
    // jets of fire that arc out and trail smoke
    for(let i=0;i<n(3+2*s);i++){a.randomDirection();a.y=Math.abs(a.y)+.35;a.normalize().multiplyScalar(rand(9,19)*Math.sqrt(s));this.bit(x,y+.5,z,a.x,a.y,a.z,{trail:1,s:rand(.10,.2)*s,col:EMBER,life:rand(.7,1.25)})}
    for(let i=0;i<n(16*s);i++){a.randomDirection();a.y=Math.abs(a.y)+.15;a.multiplyScalar(rand(6,20)*Math.sqrt(s));this.bit(x+a.x*.03,y+.5,z+a.z*.03,a.x,a.y,a.z,{s:rand(.06,.3)*Math.sqrt(s)})}
    for(let i=0;i<n(54*s);i++){a.randomDirection();a.y=a.y*.8+.3;const v=rand(9,38)*Math.sqrt(s);this.spark(x,y+.5,z,a.x*v,a.y*v,a.z*v,{life:rand(.35,1.25),w:rand(.022,.05),len:.045,col:i%5?HOT:WHITE})}
    for(let i=0;i<n(16*s);i++)this.spark(x+rand(-2,2)*s,y+rand(.5,2)*s,z+rand(-2,2)*s,rand(-2,2),rand(3,8),rand(-2,2),{life:rand(1.4,3),w:.03,len:.02,g:-.8,col:EMB});
    if(low){this.ring(x,g,z,9*s,.42);this.mark(1,x,z,y,6.4*s,6.4*s,rand(0,6))}
  }
  shell(x,y,z,R,life,c){this.glow(this.dome,new THREE.ShaderMaterial({transparent:true,depthWrite:false,blending:THREE.AdditiveBlending,uniforms:{t:{value:0},c:{value:new V(...c)}},vertexShader:'varying vec3 n,v,p;void main(){p=position;n=normalize(mat3(modelMatrix)*normal);vec4 w=modelMatrix*vec4(position,1.);v=cameraPosition-w.xyz;gl_Position=projectionMatrix*viewMatrix*w;}',fragmentShader:'uniform float t;uniform vec3 c;varying vec3 n,v,p;void main(){float f=1.-abs(dot(normalize(v),normalize(n)));float b=step(.55,fract(p.y*7.-t*5.));gl_FragColor=vec4(c,(step(.62,f)*.5+b*.12)*(1.-t));}'}),(o,t)=>{o.position.set(x,y,z);o.scale.setScalar(R*(1-(1-t)**3)+.1);o.material.uniforms.t.value=t},life)}
  // a small hot hit: bullets on metal or stone
  hit(x,y,z,nx,ny,nz,metal=1,big=0){this.starburst(x,y,z,big?1.1:.5,.05,metal?'#ffe0a0':'#ffd9c0',3.5);for(let i=0;i<(metal?6:3);i++)this.spark(x,y,z,nx*rand(3,9)+rand(-5,5),ny*4+rand(1,8),nz*rand(3,9)+rand(-5,5),{life:rand(.15,.45),w:.022,len:.04});if(big){this.light(x,y,z,60,.12);for(let i=0;i<3;i++)this.puff(x,y,z,{v:b.set(rand(-2,2)+nx*2,rand(1,3),rand(-2,2)+nz*2),r:rand(.14,.26),grow:2.6,life:rand(.35,.6),heat:1,cool:3.4,col:SOOT})}else if(!metal&&Math.random()<.5)this.puff(x,y,z,{v:b.set(nx*2,1.2,nz*2),r:.1,grow:3.4,life:.45,col:DUST})}
  tracer(A,B,hot){const d=a.copy(B).sub(A),L=d.length();if(L<2)return;d.divideScalar(L);const v=190,s=Math.min(3,L*.3);this.spark(A.x+d.x*s,A.y+d.y*s,A.z+d.z*s,d.x*v,d.y*v,d.z*v,{life:(L-s)/v,w:hot?.055:.032,len:.0125,max:2.6,g:0,col:hot?REDHOT:TRACE})}
  muzzle(p,d,hot){this.starburst(p.x+d.x*.15,p.y+d.y*.15,p.z+d.z*.15,rand(.34,.6),.045,hot?'#ff7a40':'#ffd68a',4.5);if(Math.random()<.35)this.puff(p.x,p.y,p.z,{v:b.copy(d).multiplyScalar(3),r:.07,grow:3,life:.32,col:DUST,rise:1.6})}
  flame(p,d,v){for(let i=0;i<2;i++){const s=rand(48,72);b.set(d.x*s+rand(-3,3)+v.x,d.y*s+rand(-1,2)+v.y*.6,d.z*s+rand(-3,3)+v.z);this.puff(p.x,p.y,p.z,{v:b,r:rand(.10,.17),grow:rand(7,13),life:rand(.62,.98),heat:.85,cool:rand(.8,1.35),rise:3,drag:1.05,col:SOOT,hole:.5})}if(Math.random()<.5)this.spark(p.x,p.y,p.z,d.x*52+rand(-6,6)+v.x,d.y*52+rand(0,7),d.z*52+rand(-6,6)+v.z,{life:.8,w:.03});if(Math.random()<.16){const q=rand(4,30);this.light(p.x+d.x*q,p.y+1,p.z+d.z*q,170,.18,'#ff7a28',22)}}
  trail(x,y,z,v,k=1){this.puff(x,y,z,{v:b.copy(v).multiplyScalar(-.06),r:.13*k,grow:3.2,life:rand(.5,.9),heat:.95,cool:5.5,rise:.6,drag:3,col:PALE})}
  // rail gun: a white core, a violet sheath, a corkscrew of light, rings along the way
  rail(A,B){const d=new V().copy(B).sub(A),L=d.length();d.divideScalar(L);const r=new Q().setFromUnitVectors(Z,d),side=new V(1,0,0).applyQuaternion(r),up=new V(0,1,0).applyQuaternion(r);
    for(const[w,c,k,l]of[[.09,'#ffffff',9,.16],[.26,'#9b7bff',2.6,.32],[.6,'#5a3cff',.5,.5]])this.glow(this.beamG,add(c,k),(o,t)=>{o.position.copy(A);o.quaternion.copy(r);const e=w*(1-t)**1.4;o.scale.set(e,e,L);o.material.opacity=1-t},l);
    for(let i=0,n=Math.min(150,L*2.2);i<n;i++){const s=i/n*L,an=s*1.5,c=Math.cos(an),n2=Math.sin(an),R=.32;this.spark(A.x+d.x*s+(side.x*c+up.x*n2)*R,A.y+d.y*s+(side.y*c+up.y*n2)*R,A.z+d.z*s+(side.z*c+up.z*n2)*R,(side.x*c+up.x*n2)*2.4,(side.y*c+up.y*n2)*2.4,(side.z*c+up.z*n2)*2.4,{life:rand(.35,.8),w:.035,len:.05,g:0,col:VIO,max:.25})}
    for(let s=5;s<L;s+=9){const p=new V().copy(A).addScaledVector(d,s),k=s/L;this.glow(this.ringG,add('#b9a4ff',2),(o,t)=>{o.position.copy(p);o.quaternion.copy(r).multiply(q.setFromAxisAngle(a.set(1,0,0),Math.PI/2));o.scale.setScalar(.2+t*1.5);o.material.opacity=(1-t)*(1-k*.4)},.4)}
    this.starburst(A.x,A.y,A.z,2.2,.10,'#d6caff',6);this.starburst(B.x,B.y,B.z,3,.12,'#d6caff',6);this.light(A.x,A.y,A.z,220,.25,'#8a6bff',26);this.light(B.x,B.y,B.z,320,.3,'#8a6bff',26);for(let i=0;i<30;i++){a.randomDirection();const v=rand(6,24);this.spark(B.x,B.y,B.z,a.x*v-d.x*8,a.y*v+4,a.z*v-d.z*8,{life:rand(.3,.8),w:.03,col:i%2?VIO:WHITE})}this.shock(B.x,B.y,B.z,.5);this.jolt(A.x,A.y,A.z,.4)}
  charge(p,t){for(let i=0;i<2;i++){a.randomDirection().multiplyScalar(rand(.7,1.5));this.spark(p.x+a.x,p.y+a.y,p.z+a.z,-a.x*6,-a.y*6,-a.z*6,{life:.15,w:.025,len:.05,g:0,col:VIO})}if(Math.random()<.4)this.starburst(p.x,p.y,p.z,.4+t,.05,'#b9a4ff',4)}
  // the scream: rings of air, a glass dome, dust torn off the floor
  scream(x,y,z,R){const g=ground(x,z,y+1);for(let i=0;i<4;i++)setTimeout(()=>this.ring(x,g+.2+i*.5,z,R*(1-i*.12),.6,i%2?'#e8ffd0':'#9dff5a',2.6),i*60);this.shell(x,y,z,R,.6,[.62*2.2,2.2,.35*2.2]);
    for(let i=0;i<40;i++){const A=i/40*6.283,v=rand(20,30);this.puff(x+Math.cos(A)*2,g+.4,z+Math.sin(A)*2,{v:b.set(Math.cos(A)*v,1,Math.sin(A)*v),r:rand(.4,.7),grow:2.8,life:rand(.7,1.2),rise:1,drag:2.6,col:DUST,hole:.2})}for(let i=0;i<50;i++){const A=rand(0,6.283),v=rand(12,34);this.spark(x,y+1,z,Math.cos(A)*v,rand(0,9),Math.sin(A)*v,{life:rand(.4,.9),w:.03,col:ACID})}this.light(x,y+3,z,420,.5,'#9dff5a',44);this.shock(x,y,z,2.2);this.jolt(x,y,z,1)}
  // lightning from A to B: a crooked run of short bright pieces, with a fork or two
  arc(A,B,w=.05,j=.35,col=ELEC,fork=1){const L=A.distanceTo(B),n=Math.max(2,Math.ceil(L/.55));let p=A.clone();const d=new V().copy(B).sub(A);for(let i=1;i<=n;i++){const e=new V().copy(A).addScaledVector(d,i/n);if(i<n)e.add(a.randomDirection().multiplyScalar(j*Math.min(1,L*.35)));const m=new V().copy(p).add(e).multiplyScalar(.5),s=p.distanceTo(e);b.copy(e).sub(p).divideScalar(s||1).multiplyScalar(.01);this.S.push({x:m.x,y:m.y,z:m.z,vx:b.x,vy:b.y,vz:b.z,L:.055,t:0,w:w*rand(.6,1.3),fix:s*.62,len:0,g:0,c:Math.random()<.3?WHITE:col,max:9,b:0});if(fork&&Math.random()<.16)this.arc(e,new V().copy(e).add(a.randomDirection().multiplyScalar(rand(.4,1.3))),w*.6,j*.6,col,0);p=e}}
  orb(p,v,dt){for(let i=0;i<3;i++)this.arc(new V().copy(p),new V().copy(p).add(a.randomDirection().multiplyScalar(rand(.7,1.5))),.035,.3);if(Math.random()<dt*30)this.starburst(p.x,p.y,p.z,rand(.9,1.5),.05,'#8fdcff',4);if(Math.random()<dt*40)this.spark(p.x,p.y,p.z,rand(-3,3),rand(-1,3),rand(-3,3),{life:.4,w:.03,g:5,col:ELEC});if(Math.random()<dt*9)this.light(p.x,p.y,p.z,130,.14,'#6fd0ff',20)}
  emp(x,y,z,R=6){const g=ground(x,z,y+1);this.starburst(x,y,z,5,.10,'#d8f4ff',6);this.starburst(x,y,z,3,.2,'#58b8ff',4);for(let i=0;i<3;i++)setTimeout(()=>this.ring(x,g+.2+i*.7,z,R*(1.25-i*.25),.45,i?'#e4f8ff':'#4fc0ff',3),i*55);this.shell(x,y,z,R,.45,[.35,.85,1.3]);for(let i=0;i<13;i++){const A=i/13*6.283,q=new V(x+Math.cos(A)*R*rand(.6,1.1),g+.1,z+Math.sin(A)*R*rand(.6,1.1));for(let k=0;k<4;k++)setTimeout(()=>this.arc(new V(x,y,z),q,.055,.8),k*55)}for(let i=0;i<46;i++){a.randomDirection();const v=rand(5,22);this.spark(x,y,z,a.x*v,Math.abs(a.y)*v,a.z*v,{life:rand(.3,.9),w:.03,col:i%3?ELEC:WHITE})}this.light(x,y+1,z,420,.4,'#6fd0ff',36);this.shock(x,y,z,1.1);this.jolt(x,y,z,.5)}
  // arcs crawling over a car whose electrics are down
  fried(m,s,dt){if(Math.random()<dt*26){const P=()=>m.localToWorld(new V(rand(-s.W,s.W),rand(.3,s.roof),rand(s.zR,s.zF)));this.arc(P(),P(),.03,.3)}if(Math.random()<dt*7){const p=m.localToWorld(new V(rand(-.6,.6),s.roof*.8,rand(-1,1)));this.puff(p.x,p.y,p.z,{r:.12,grow:3,life:.6,col:SMOKE,rise:2.4})}}
  // acid: heavy green globs that arc over, break up and splash
  acid(p,d,v){for(let i=0;i<2;i++){const s=rand(52,70);b.set(d.x*s+rand(-2.4,2.4)+v.x,d.y*s+rand(3,5.4)+v.y*.6,d.z*s+rand(-2.4,2.4)+v.z);this.puff(p.x,p.y,p.z,{v:b,r:rand(.09,.18),grow:rand(2.4,5),life:rand(.7,1.05),rise:-9,drag:.55,col:i?GOO:GOO2,hole:.5})}if(Math.random()<.7)this.spark(p.x,p.y,p.z,d.x*55+rand(-5,5)+v.x,rand(3,8),d.z*55+rand(-5,5)+v.z,{life:.9,w:.04,len:.02,col:ACID});if(Math.random()<.12){const q=rand(10,50),x=p.x+d.x*q+rand(-2.5,2.5),z=p.z+d.z*q+rand(-2.5,2.5);this.mark(2,x,z,p.y,rand(1,2.1),rand(1,2.1),rand(0,6),1)}if(Math.random()<.10)this.light(p.x+d.x*5,p.y+1,p.z+d.z*5,70,.2,'#7dff2a',16)}
  goo(m,s,dt){if(Math.random()<dt*22){const p=m.localToWorld(new V(rand(-s.W,s.W),rand(.4,s.roof),rand(s.zR,s.zF)));this.puff(p.x,p.y,p.z,{r:rand(.07,.14),grow:1.2,life:rand(.35,.6),rise:-8,drag:1,col:Math.random()<.5?GOO:GOO2,hole:.55});if(Math.random()<.4)this.puff(p.x,p.y,p.z,{r:.10,grow:3.4,life:.6,rise:2.6,col:[.34,.5,.2],hole:.2});this.spark(p.x,p.y,p.z,rand(-1,1),rand(.5,2.5),rand(-1,1),{life:.4,w:.025,len:.02,col:ACID})}}
  // the javelin leaves on a column of smoke
  lift(x,y,z){const g=ground(x,z,y+1);this.starburst(x,y+.6,z,3.4,.1,'#ffd08a',5);this.ring(x,g,z,7,.5,'#ffb070');this.light(x,y+1,z,300,.5);this.jolt(x,y,z,.45);for(let i=0;i<16;i++){const A=i/16*6.283,v=rand(6,12);this.puff(x,g+.3,z,{v:b.set(Math.cos(A)*v,rand(.3,1.5),Math.sin(A)*v),r:rand(.3,.5),grow:3,life:rand(.8,1.5),rise:1,drag:3,col:DUST})}for(let i=0;i<9;i++)this.puff(x+rand(-.3,.3),y+rand(0,1.4),z+rand(-.3,.3),{v:b.set(rand(-2,2),rand(-3,2),rand(-2,2)),r:rand(.2,.4),grow:2.6,life:rand(.9,1.6),heat:1,cool:3,col:PALE})}
  jet(p,d){this.puff(p.x-d.x*1.1,p.y-d.y*1.1,p.z-d.z*1.1,{v:b.copy(d).multiplyScalar(-9),r:.13,grow:1.7,life:rand(.4,.75),heat:1.05,cool:6,rise:.4,drag:3,col:PALE,hole:.2});for(let i=0;i<2;i++)this.spark(p.x-d.x,p.y-d.y,p.z-d.z,-d.x*20+rand(-3,3),-d.y*20+rand(-3,3),-d.z*20+rand(-3,3),{life:.3,w:.045})}
  // the battering ram lands: a flat crack of light, a fan of sparks and bent metal
  slam(x,y,z,d){this.starburst(x,y,z,4.4,.09,'#fff2d8',6);this.starburst(x,y,z,2.6,.16,'#ffb040',4);const g=ground(x,z,y+1);this.ring(x,g,z,8,.35,'#ffd9a0',2.2);this.light(x,y+1,z,300,.3,'#ffb060',30);this.shock(x,y,z,1.3);this.jolt(x,y,z,.9);for(let i=0;i<60;i++){const v=rand(8,30);this.spark(x,y,z,d.x*v+rand(-9,9),rand(1,16),d.z*v+rand(-9,9),{life:rand(.3,1),w:.035,col:i%4?HOT:WHITE})}for(let i=0;i<14;i++)this.bit(x,y,z,d.x*rand(3,12)+rand(-6,6),rand(4,14),d.z*rand(3,12)+rand(-6,6),{s:rand(.08,.26)});for(let i=0;i<12;i++){const A=i/12*6.283,v=rand(8,14);this.puff(x,g+.3,z,{v:b.set(Math.cos(A)*v,.6,Math.sin(A)*v),r:.4,grow:2.6,life:rand(.6,1),drag:3.6,rise:.8,col:DUST})}}
  // damage smoke, then flames, from a car that is nearly done
  wound(x,y,z,v,k){this.puff(x,y,z,{v:b.copy(v).multiplyScalar(.35),r:.16+.12*k,grow:3.4,life:rand(.7,1.2),heat:k>.75?.95:0,cool:3,rise:3.2,col:k>.5?SOOT:SMOKE,drag:1.6})}
  dust(x,y,z,v,k=1){this.puff(x,y,z,{v:b.copy(v).multiplyScalar(.2),r:.16*k,grow:3.4,life:rand(.45,.8),rise:1.1,col:DUST,drag:2})}
  // a new arena: its own dust and air, and none of the old marks
  settle(L){DUST.splice(0,3,...L.dust);for(const m of[this.pm,this.hm])m.uniforms.fogC.value.set(L.air);this.mi=0;this.marks.count=0;this.P=[];this.S=[];this.B=[]}
  step(dt,cam){this.cam=cam;this.t+=dt;this.pm.uniforms.T.value=this.t;const A_=this.solid,B_=this.haze;A_.n=B_.n=0;
    for(let i=this.P.length-1;i>=0;i--){const p=this.P[i];p.t+=dt;if(p.t>=p.L){this.P.splice(i,1);continue}if(p.t<0)continue;const d=Math.exp(-p.d*dt);p.vx*=d;p.vz*=d;p.vy=p.vy*d+p.up*(1-d)*1.4;p.x+=p.vx*dt;p.y+=p.vy*dt;p.z+=p.vz*dt}
    for(const p of this.P){if(p.t<0)continue;const t=p.t/p.L,e=1-(1-t)**2.4,r=p.r*(1+(p.g)*e)*(1-.25*t*t),L=p.c===DUST?B_:A_,n=L.n++,o=n*4;L.a[o]=p.x;L.a[o+1]=p.y;L.a[o+2]=p.z;L.a[o+3]=r;L.b[o]=t*3+p.s;L.b[o+1]=p.h*Math.exp(-p.k*p.t);L.b[o+2]=p.s;L.b[o+3]=clamp((t-p.hole)/(1-p.hole),0,1);L.c.set(p.c,n*3)}
    for(const L of[A_,B_]){L.g.instanceCount=L.n;L.Aa.needsUpdate=L.Ab.needsUpdate=L.Ac.needsUpdate=true}
    let k=0;for(let i=this.S.length-1;i>=0;i--){const p=this.S[i];p.t+=dt;if(p.t>=p.L){this.S.splice(i,1);continue}p.vy-=p.g*dt;p.x+=p.vx*dt;p.y+=p.vy*dt;p.z+=p.vz*dt;if(p.b&&p.vy<0){const g=ground(p.x,p.z,p.y+.8);if(p.y<g){p.y=g+.02;p.vy*=-.42;p.vx*=.6;p.vz*=.6}}
      a.set(p.vx,p.vy,p.vz);const v=a.length()||1;q.setFromUnitVectors(Z,a.divideScalar(v));const f=1-p.t/p.L,w=p.w*(.35+.65*f);this.streak.setMatrixAt(k,m.compose(b.set(p.x,p.y,p.z),q,sc.set(w,w,p.fix||Math.min(p.max,Math.max(w,v*p.len)))));const g=.35+.65*f;this.streak.instanceColor.setXYZ(k,p.c[0]*g,p.c[1]*g*(p.b?f:1),p.c[2]*g*(p.b?f:1));k++}
    this.streak.count=k;this.streak.instanceMatrix.needsUpdate=this.streak.instanceColor.needsUpdate=true;
    k=0;for(let i=this.B.length-1;i>=0;i--){const p=this.B[i];p.t+=dt;if(p.t>=p.L){this.B.splice(i,1);continue}p.vy-=19*dt;p.x+=p.vx*dt;p.y+=p.vy*dt;p.z+=p.vz*dt;const g=ground(p.x,p.z,p.y+.8);if(p.y<g+.05){p.y=g+.05;p.vy=Math.abs(p.vy)*.36;p.vx*=.62;p.vz*=.62;p.ws*=.5}p.q.premultiply(q.setFromAxisAngle(p.w,p.ws*dt));
      if(p.trail&&(p.tt-=dt)<0){p.tt=.026;const h=1-p.t/p.L;this.puff(p.x,p.y,p.z,{r:(.05+.15*h)*Math.max(.6,p.s*4),grow:1.5,life:.22+.42*h,heat:h,cool:3.6,rise:1.4,col:SOOT,hole:.2})}
      const f=Math.min(1,(p.L-p.t)*2.5)*p.s;this.bits.setMatrixAt(k,m.compose(b.set(p.x,p.y,p.z),p.q,sc.set(f,f,f)));this.bits.instanceColor.setXYZ(k,...p.c);k++}
    this.bits.count=k;this.bits.instanceMatrix.needsUpdate=this.bits.instanceColor.needsUpdate=true;
    for(const l of this.L){const u=l.userData;u.t=(u.t||0)+dt;l.intensity=u.k*Math.max(0,1-u.t/u.d)**2}
    for(let i=this.G.length-1;i>=0;i--){const g=this.G[i];g.t+=dt;if(g.t>=g.L){this.scene.remove(g.o);g.o.material.dispose();this.G.splice(i,1)}else g.f(g.o,g.t/g.L,g.t)}
    for(const s of this.shocks)s.t+=dt;this.shocks=this.shocks.filter(s=>s.t<.5).slice(-3);this.shake*=Math.exp(-5*dt);this.flash*=Math.exp(-14*dt)}
  post(u,cam){u.flash.value=this.flash;for(let i=0;i<3;i++){const s=this.shocks[i],v=u.sh.value[i];if(!s){v.w=0;continue}a.copy(s.p).project(cam);const d=cam.position.distanceTo(s.p);if(a.z>1||d<2){v.w=0;continue}v.set(a.x*.5+.5,a.y*.5+.5,s.t*46*s.k/d*.9,Math.min(.05,.035*s.k*12/d)*(1-s.t/.5))}}
}
function star(){const s=new THREE.Shape,n=11;for(let i=0;i<n*2;i++){const A=i/(n*2)*6.283,r=i%2?.26:.62+.38*Math.abs(Math.sin(i*2.7));s[i?'lineTo':'moveTo'](Math.cos(A)*r,Math.sin(A)*r)}return new THREE.ShapeGeometry(s)}
const SOOT=[.075,.062,.078],SMOKE=[.21,.18,.21],DUST=[.60,.40,.36],PALE=[.55,.49,.50],CARBON=[.03,.03,.036],EMBER=[.9,.3,.08];
const HOT=[7,3.4,.7],WHITE=[8,7,5],EMB=[5,1.4,.25],TRACE=[7,4.6,1.3],REDHOT=[9,2,.5],VIO=[3.2,2,8],ACID=[2.6,7,1.2],ELEC=[2,5.6,9],GOO=[.20,.62,.05],GOO2=[.42,.86,.10];
