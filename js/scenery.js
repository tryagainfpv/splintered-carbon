// Things both of the later arenas build with: a sky from a few lines of GLSL, instanced plants, and a helper that places boxes on a solid
import * as THREE from 'three';
import {toon} from './toon.js';
import {N2} from './noise.js';
export const sky=(to,S,body)=>{const m=new THREE.ShaderMaterial({side:THREE.BackSide,depthWrite:false,uniforms:{T:{value:0},S:{value:S},F:{value:0}},vertexShader:'varying vec3 d;void main(){d=position;vec4 p=projectionMatrix*mat4(mat3(modelViewMatrix))*vec4(position,1.);gl_Position=p.xyww;}',
  fragmentShader:N2+`varying vec3 d;uniform float T,F;uniform vec3 S;
   float fb(vec3 q){return ns(q)*.52+ns(q*2.7+3.)*.29+ns(q*6.3+1.)*.19;}
   float ridge(vec3 v,float f,float s){vec2 a=normalize(v.xz+1e-5);return ns(vec3(a*f,s))*.55+ns(vec3(a*f*2.6,s+4.))*.28+ns(vec3(a*f*6.5,s+8.))*.17;}
   void main(){vec3 v=normalize(d);float y=v.y;vec3 c=vec3(0.);${body}\ngl_FragColor=vec4(c,1.);}`}),o=new THREE.Mesh(new THREE.SphereGeometry(10,48,28),m);o.frustumCulled=false;o.renderOrder=-10;to.add(o);return m.uniforms};
export const helper=()=>{const loc=(s,x,y,z)=>[s.x+x*s.c+z*s.s,y,s.z-x*s.s+z*s.c];return{loc,at:(x,z,yaw)=>({x,z,yaw,c:Math.cos(yaw),s:Math.sin(yaw)}),put:(kit,s,w,h,d,col,x,y,z,rx=0,rz=0)=>{const q=loc(s,x,y,z);kit.box(w,h,d,col,q[0],q[1],q[2],rx,s.yaw,rz)}}};
// many copies of one small shape. sway: how far the wind moves the top of it
export function scatter(to,geo,list,{sway=0,shadow=false,...o}={}){const m=toon({side:THREE.DoubleSide,gloss:0,depthWrite:false,...o}),T={value:0};if(sway){const f=m.onBeforeCompile;m.onBeforeCompile=s=>{f(s);s.uniforms.T=T;s.vertexShader='uniform float T;\n'+s.vertexShader.replace('vRP=position;',`vRP=position;{vec3 iw=vec3(instanceMatrix[3]);float w=sin(T*2.1+iw.x*.16+iw.z*.11)*.6+sin(T*4.7+iw.x*.7+iw.z*.5)*.25+.35;transformed.x+=w*position.y*position.y*${sway.toFixed(2)};}`)}}
  // in tiles, so that what is behind the camera costs nothing
  const tiles=new Map;for(const p of list){const k=Math.floor(p[0]/56)+','+Math.floor(p[2]/56);(tiles.get(k)||tiles.set(k,[]).get(k)).push(p)}const M=new THREE.Matrix4,q=new THREE.Quaternion,e=new THREE.Euler,c=new THREE.Color;
  for(const L of tiles.values()){const i=new THREE.InstancedMesh(geo,m,L.length);L.forEach((p,n)=>{const[x,y,z,s,r,col,sy]=p;i.setMatrixAt(n,M.compose(new THREE.Vector3(x,y,z),q.setFromEuler(e.set(0,r,0)),new THREE.Vector3(s,sy??s,s)));if(col)i.setColorAt(n,c.setRGB(...col))});i.castShadow=shadow;i.receiveShadow=true;i.computeBoundingSphere();if(!m.depthWrite)i.renderOrder=3;to.add(i)}return T}
// small parts of far-off things are not worth drawing: g is a group of craft, checked now and then
export const thin=(list,far=115)=>{let w=0;const P=list.map(g=>{const f=[];g.traverse(o=>o.userData.fine&&f.push(o));return[g,f,true]});return(cam,dt)=>{if((w-=dt)>0&&dt>.001||!cam)return;w=.3;for(const q of P){const on=q[0].position.distanceTo(cam.position)<far;if(on!==q[2]){q[2]=on;for(const o of q[1])o.visible=on}}}};
// a closed solid from rows of points, for shapes no box can make: f(u,v) gives a point
export function sheet(f,nu,nv){const p=[];for(let i=0;i<nu;i++)for(let j=0;j<nv;j++){const a=f(i/nu,j/nv),b=f((i+1)/nu,j/nv),c=f((i+1)/nu,(j+1)/nv),d=f(i/nu,(j+1)/nv);p.push(...a,...b,...c,...a,...c,...d)}const g=new THREE.BufferGeometry;g.setAttribute('position',new THREE.Float32BufferAttribute(p,3));g.computeVertexNormals();return g}
