// The look: light in hard steps, a drawn highlight, a rim, and ink lines found from depth. Everything solid in the game uses this.
import * as THREE from 'three';
const G=new Uint8Array([70,70,70,255, 118,118,118,255, 205,205,205,255, 255,255,255,255]);
export const ramp=new THREE.DataTexture(G,4,1);ramp.minFilter=ramp.magFilter=THREE.NearestFilter;ramp.needsUpdate=true;
// the colour of the rim light and of the sky's reflection, which change with the arena
export const look={rim:{value:new THREE.Vector3(1,.5,.36)},streak:{value:new THREE.Vector3(1,.62,.5)}};
// o.gloss: strength of the drawn highlight and sky streak. o.head: GLSL declarations. o.colour: GLSL that sets c from p (place in the model) and n
export function toon(o={}){
  const{gloss=.3,head='',colour='',uniforms={},key='',lamps=0,world=0,...rest}=o,m=new THREE.MeshToonMaterial({gradientMap:ramp,...rest});
  m.userData.u=uniforms;const gl={value:gloss};
  m.onBeforeCompile=s=>{Object.assign(s.uniforms,uniforms,{uGloss:gl,uRimC:look.rim,uStreak:look.streak});
    s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 vRP,vRN,vWP;').replace('#include <begin_vertex>','#include <begin_vertex>\nvRP=position;vRN=normal;vWP=(modelMatrix*vec4(position,1.)).xyz;');
    s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying vec3 vRP,vRN,vWP;uniform float uGloss;uniform vec3 uRimC,uStreak;float gG;'+head)
     .replace('#include <color_fragment>',(lamps?'float lit=step(1.02,max(vColor.r,max(vColor.g,vColor.b)));diffuseColor.rgb*=mix(vColor.rgb,vec3(.02),lit);':'#include <color_fragment>')+`\ngG=1.;{vec3 p=${world?'vWP':'vRP'},n=normalize(vRN),c=diffuseColor.rgb;${colour}\ndiffuseColor.rgb=c;}`)
     .replace('#include <emissivemap_fragment>','#include <emissivemap_fragment>'+(lamps?'\ntotalEmissiveRadiance+=lit*max(vColor.rgb-1.,vec3(0.))*'+(uniforms.uB?'uB*1.1':'3.')+';':''))
     .replace('#include <opaque_fragment>',`{vec3 V=normalize(vViewPosition),R=reflect(-V,normal);float f=1.-max(dot(V,normal),0.);vec3 W=(vec4(R,0.)*viewMatrix).xyz;
       #if NUM_DIR_LIGHTS>0
       float sp=dot(R,directionalLights[0].direction);outgoingLight+=directionalLights[0].color*(smoothstep(.955,.965,sp)*.32+smoothstep(.80,.81,sp)*.06)*uGloss*gG;
       #endif
       float st=smoothstep(.17,.19,W.y)*(1.-smoothstep(.36,.38,W.y))+.6*smoothstep(.44,.45,W.y)*(1.-smoothstep(.49,.50,W.y));outgoingLight+=uStreak*st*.16*uGloss*gG;
       outgoingLight+=uRimC*smoothstep(.70,.74,f)*smoothstep(-.1,.35,(vec4(normal,0.)*viewMatrix).y)*.13;}\n#include <opaque_fragment>`)};
  m.customProgramCacheKey=()=>'toon'+key+lamps+world;return m}

const quad=new THREE.Mesh(new THREE.BufferGeometry().setAttribute('position',new THREE.Float32BufferAttribute([-1,-1,0,3,-1,0,-1,3,0],3))),cam0=new THREE.OrthographicCamera(-1,1,1,-1,0,1);quad.frustumCulled=false;
const VS='varying vec2 u;void main(){u=position.xy*.5+.5;gl_Position=vec4(position.xy,0.,1.);}',pass=(fs,un)=>new THREE.ShaderMaterial({vertexShader:VS,fragmentShader:'varying vec2 u;'+fs,uniforms:un,depthTest:false,depthWrite:false});
// scene -> ink lines -> glow -> colour grade. Shock is a ring that bends the picture around an explosion
export class Post{
  constructor(r){this.r=r;const T=()=>({value:null}),H=THREE.HalfFloatType;this.q=1;
    this.main=new THREE.WebGLRenderTarget(4,4,{type:H,samples:4});this.main.depthTexture=new THREE.DepthTexture(4,4,THREE.UnsignedIntType);
    this.g=[0,1,2,3].map(()=>[0,1].map(()=>new THREE.WebGLRenderTarget(4,4,{type:H,depthBuffer:false})));
    this.bright=pass('uniform sampler2D t;void main(){vec3 c=min(texture2D(t,u).rgb,vec3(12.));float l=max(c.r,max(c.g,c.b));gl_FragColor=vec4(c*smoothstep(1.05,2.2,l),1.);}',{t:T()});
    this.blur=pass('uniform sampler2D t;uniform vec2 d;void main(){vec3 c=texture2D(t,u).rgb*.227;c+=(texture2D(t,u+d*1.385).rgb+texture2D(t,u-d*1.385).rgb)*.316;c+=(texture2D(t,u+d*3.231).rgb+texture2D(t,u-d*3.231).rgb)*.0703;gl_FragColor=vec4(c,1.);}',{t:T(),d:{value:new THREE.Vector2}});
    this.out=pass(`uniform sampler2D t,z,g0,g1,g2,g3;uniform vec2 px;uniform float near,far,hurt,time,flash,zap;uniform vec4 sh[3];uniform vec3 ink;
     float D(vec2 p){float d=texture2D(z,p).r;return near*far/(far-d*(far-near));}
     void main(){vec2 p=u;if(zap>.01){float ro=floor(u.y*46.+floor(time*24.)*7.);p.x+=(fract(sin(ro*91.7)*4375.5)-.5)*zap*.05*step(.72,fract(sin(ro*17.3)*913.1));}float asp=px.y/px.x;for(int i=0;i<3;i++){vec2 q=(u-sh[i].xy)*vec2(asp,1.);float l=length(q),k=(l-sh[i].z)/.06;p-=normalize(q+1e-5)/vec2(asp,1.)*exp(-k*k)*sh[i].w;}
      vec3 c=texture2D(t,p).rgb;float d=D(p);vec2 w=px*mix(1.35,.8,smoothstep(20.,90.,d));
      float a=D(p+vec2(w.x,0.)),b=D(p-vec2(w.x,0.)),e=D(p+vec2(0.,w.y)),f=D(p-vec2(0.,w.y));
      // creases: how far the middle is off the line between its neighbours. Edges: a jump in depth
      float cr=max(abs(1./a+1./b-2./d),abs(1./e+1./f-2./d))*d;float jump=max(max(a,b),max(e,f))-d;float line=max(smoothstep(.012,.030,cr),smoothstep(.02,.06,jump/d));line*=1.-smoothstep(60.,190.,d);
      float l=max(c.r,max(c.g,c.b));line*=1.-smoothstep(1.1,2.4,l);c=mix(c,ink,line*.88);
      c+=texture2D(g0,p).rgb*.34+texture2D(g1,p).rgb*.26+texture2D(g2,p).rgb*.18+texture2D(g3,p).rgb*.13;c+=flash*vec3(1.,.82,.6);
      c*=1.12;c=c/(1.+max(max(c.r,c.g),c.b)*.22);float g=dot(c,vec3(.3,.59,.11));c=mix(vec3(g),c,1.18);c=mix(c,c*vec3(.80,.86,1.16),(1.-smoothstep(0.,.35,g))*.55);
      vec2 v=u-.5;float vg=dot(v,v);c*=1.-vg*.55;c=mix(c,vec3(.75,.03,.05),hurt*smoothstep(.10,.5,vg));if(zap>.01)c+=vec3(.10,.30,.42)*zap*(.5+.5*step(.5,fract(gl_FragCoord.y*.25)))*(.3+vg*2.);
      c=pow(clamp(c,0.,1.),vec3(1./2.2));c+=(fract(sin(dot(gl_FragCoord.xy+time,vec2(12.9,78.2)))*43758.5)-.5)/160.;gl_FragColor=vec4(c,1.);}`,
      {t:T(),z:T(),g0:T(),g1:T(),g2:T(),g3:T(),px:{value:new THREE.Vector2},near:{value:.1},far:{value:900},hurt:{value:0},time:{value:0},flash:{value:0},zap:{value:0},sh:{value:[0,1,2].map(()=>new THREE.Vector4(9,9,9,0))},ink:{value:new THREE.Color('#0b070d')}});
  }
  size(w,h){this.main.setSize(w,h);this.g.forEach((p,i)=>p.forEach(t=>t.setSize(Math.max(2,w>>(i+2)),Math.max(2,h>>(i+2)))));this.out.uniforms.px.value.set(1/w,1/h)}
  draw(m,to){quad.material=m;this.r.setRenderTarget(to);this.r.render(quad,cam0)}
  render(scene,cam){const r=this.r,o=this.out.uniforms;r.setRenderTarget(this.main);r.render(scene,cam);this.bright.uniforms.t.value=this.main.texture;this.draw(this.bright,this.g[0][0]);
    const b=this.blur.uniforms;this.g.forEach((p,i)=>{const src=i?this.g[i-1][0]:p[0];b.t.value=src.texture;b.d.value.set(1/src.width,0);this.draw(this.blur,p[1]);b.t.value=p[1].texture;b.d.value.set(0,1/p[1].height);this.draw(this.blur,p[0]);o['g'+i].value=p[0].texture});
    o.t.value=this.main.texture;o.z.value=this.main.depthTexture;o.near.value=cam.near;o.far.value=cam.far;this.draw(this.out,null)}
}
