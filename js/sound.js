// All sound. Engines and tyres are Infini-Rally's own models. Guns, blasts and the rest are worked out here, sample by sample.
import {EngineAudio} from './engineaudio.js';
import {TyreAudio} from './tyreaudio.js';
import {clamp,rand} from './util.js';
export class Sound{
  constructor(){this.on=false;this.vol=.8;this.busy={}}
  start(){if(this.c){this.c.resume();return}const c=this.c=new(window.AudioContext||window.webkitAudioContext)();this.out=c.createGain();this.out.gain.value=this.vol;const k=c.createDynamicsCompressor();k.threshold.value=-14;k.ratio.value=5;k.release.value=.18;this.out.connect(k).connect(c.destination);
    this.eng=c.createGain();this.eng.gain.value=.62;this.eng.connect(this.out);this.fx=c.createGain();this.fx.gain.value=.9;this.fx.connect(this.out);
    const len=c.sampleRate*1.3,ir=c.createBuffer(2,len,c.sampleRate);for(let q=0;q<2;q++){const d=ir.getChannelData(q);for(let i=0;i<len;i++)d[i]=(Math.random()*2-1)*Math.exp(-i/len*6.5)*(i<900?i/900:1)}const v=this.rev=c.createConvolver();v.buffer=ir;const w=c.createGain();w.gain.value=.22;this.fx.connect(v).connect(w).connect(this.out);const w2=c.createGain();w2.gain.value=.10;this.eng.connect(w2).connect(v);
    this.me=new EngineAudio(c,this.eng,true);this.ot=[new EngineAudio(c,this.eng),new EngineAudio(c,this.eng)];this.ty=new TyreAudio(c,this.eng);this.make();
    document.addEventListener('visibilitychange',()=>document.hidden?c.suspend():c.resume())}
  volume(v){this.vol=v;if(this.out)this.out.gain.value=v}
  make(){const c=this.c,R=c.sampleRate,B={},mk=(n,s,f)=>{const b=c.createBuffer(1,Math.ceil(R*s),R),d=b.getChannelData(0);f(d,d.length);let m=0;for(const v of d)m=Math.max(m,Math.abs(v));for(let i=0;i<d.length;i++)d[i]/=m||1;B[n]=b},N=()=>Math.random()*2-1,T=Math.PI*2;
    // a blast: a crack, a chest thump that falls in pitch, a roar that darkens, then rubble
    const boom=(s,f0,dk)=>(d,n)=>{let lp=0,l2=0,ph=0;for(let i=0;i<n;i++){const t=i/R,cut=.02+.5*Math.exp(-t*9);lp+=(N()-lp)*cut;l2+=(lp-l2)*(.05+.4*Math.exp(-t*5));ph+=T*(f0*.42+f0*Math.exp(-t*11))/R;d[i]=Math.tanh((l2*3.4*Math.exp(-t*dk)+Math.sin(ph)*1.25*Math.exp(-t*4.2)+N()*Math.exp(-t*90)*.9)*2)+(Math.random()<.0016*Math.exp(-t*1.2)*(t>.25?1:0)?N()*.5:0)}for(let i=1;i<n;i++)d[i]=d[i]*.8+d[i-1]*.2};
    mk('boom',2.2,boom(2.2,82,2.6));mk('big',3,boom(3,56,1.7));mk('pop',.7,boom(.7,130,7));
    mk('gun',.16,(d,n)=>{let l=0;for(let i=0;i<n;i++){const t=i/R;l+=(N()-l)*.55;d[i]=Math.tanh((l*2.3*Math.exp(-t*42)+Math.sin(T*(150*t+38*(1-Math.exp(-t*60))/6))*1.2*Math.exp(-t*34)+N()*Math.exp(-t*300))*2.2)}});
    mk('whoosh',1.1,(d,n)=>{let a=0,b=0;for(let i=0;i<n;i++){const t=i/R,k=.10+.3*Math.exp(-t*3);a+=(N()-a)*k;b+=(a-b)*.04;d[i]=(a-b)*Math.min(1,t*30)*Math.exp(-t*2.6)+Math.sin(T*70*t)*.2*Math.exp(-t*8)}});
    mk('clang',.5,(d,n)=>{const F=[412,1080,1730,2540,3890].map(f=>f*rand(.96,1.04));for(let i=0;i<n;i++){const t=i/R;d[i]=N()*Math.exp(-t*130)*.8+F.reduce((s,f,k)=>s+Math.sin(T*f*t)*Math.exp(-t*(11+k*7))/(k+1.6),0)}});
    mk('tick',.06,(d,n)=>{for(let i=0;i<n;i++){const t=i/R;d[i]=Math.sin(T*2600*t)*Math.exp(-t*90)+N()*Math.exp(-t*220)*.7}});
    mk('crash',.9,(d,n)=>{let l=0;for(let i=0;i<n;i++){const t=i/R;l+=(N()-l)*.4;d[i]=Math.tanh(l*3*Math.exp(-t*12)+Math.sin(T*(74*t))*1.1*Math.exp(-t*13)+[340,910,1450,2230].reduce((s,f)=>s+Math.sin(T*f*t)*Math.exp(-t*17)*.24,0)+(Math.random()<.004*Math.exp(-t*3)?N():0))}});
    mk('rail',1.5,(d,n)=>{let p=0,l=0;for(let i=0;i<n;i++){const t=i/R;p+=T*(70+2700*Math.exp(-t*13))/R;l+=(N()-l)*(.03+.6*Math.exp(-t*7));d[i]=Math.tanh(Math.sin(p+Math.sin(p*.503)*2.1)*1.5*Math.exp(-t*4)+l*2.2*Math.exp(-t*3.4)+N()*Math.exp(-t*60))}});
    mk('charge',.7,(d,n)=>{let p=0;for(let i=0;i<n;i++){const t=i/n;p+=T*(180+1500*t*t)/R;d[i]=(Math.sin(p)+.5*Math.sin(p*2.01)*Math.sign(Math.sin(i/R*T*46)))*t*t*.8}});
    mk('scream',2,(d,n)=>{const f=[196,277,311,415,523];const p=f.map(()=>0);let l=0;for(let i=0;i<n;i++){const t=i/R,e=Math.min(1,t*14)*Math.exp(-t*1.9);let s=0;f.forEach((q,k)=>{p[k]+=T*q*(1+.35*Math.exp(-t*3)+.014*Math.sin(t*(29+k*4)))/R;s+=((p[k]/T%1)*2-1)});l+=(N()-l)*.3;d[i]=Math.tanh((s*.7+l*1.4)*1.5)*e}});
    mk('get',.34,(d,n)=>{for(let i=0;i<n;i++){const t=i/R,f=t<.08?520:t<.16?780:1170;d[i]=Math.sign(Math.sin(T*f*t))*.35*Math.exp(-(t%.08)*8)*Math.exp(-t*5)+Math.sin(T*f*2*t)*.3*Math.exp(-t*10)}});
    mk('heal',.6,(d,n)=>{for(let i=0;i<n;i++){const t=i/R;d[i]=[392,494,587,784].reduce((s,f,k)=>s+(t>k*.06?Math.sin(T*f*t)*Math.exp(-(t-k*.06)*7):0),0)}});
    mk('hide',1,(d,n)=>{let l=0;for(let i=0;i<n;i++){const t=i/R;l+=(N()-l)*(.4*(1-t));d[i]=(l*.8+Math.sin(T*(900*t-420*t*t)))*Math.sin(Math.PI*t)}});
    mk('empty',.08,(d,n)=>{for(let i=0;i<n;i++)d[i]=N()*Math.exp(-i/R*160)});
    const loop=(n,s,f,lv)=>{mk(n,s,f);const o=c.createBufferSource();o.buffer=B[n];o.loop=true;const g=c.createGain();g.gain.value=0;o.connect(g).connect(this.fx);o.start();this[n+'G']=g.gain};
    loop('fire',2,(d,n)=>{let a=0,b=0;for(let i=0;i<n;i++){a+=(N()-a)*.13;b+=(a-b)*.02;d[i]=(a-b)*(1+.4*Math.sin(i/n*T*23)+.3*Math.sin(i/n*T*41))}});loop('jet',2,(d,n)=>{let a=0;for(let i=0;i<n;i++){a+=(N()-a)*.32;d[i]=a+Math.sin(i/n*T*180)*.1}});this.B=B}
  // play a sound, at a place if one is given
  play(n,p,vol=1,rate=1){if(!this.B||!this.B[n])return;const c=this.c;if(c.state!=='running')return;let g=vol,pan=0,tone=20000;if(p&&this.ear){const dx=p.x-this.ear.x,dy=p.y-this.ear.y,dz=p.z-this.ear.z,D=Math.hypot(dx,dy,dz);g/=1+D*.045+D*D*.0006;pan=clamp((dx*this.rx+dz*this.rz)/Math.max(10,D),-1,1)*.8;tone=clamp(19000/(1+D*.045),600,19000);if(g<.012)return}
    const t=c.currentTime,k=this.busy[n]=(this.busy[n]||[]).filter(q=>q>t-.09);if(k.length>5)return;k.push(t);const s=c.createBufferSource(),G=c.createGain(),f=c.createBiquadFilter(),P=c.createStereoPanner?c.createStereoPanner():null;s.buffer=this.B[n];s.playbackRate.value=rate*rand(.94,1.06);G.gain.value=g;f.type='lowpass';f.frequency.value=tone;s.connect(f).connect(G);if(P){P.pan.value=pan;G.connect(P).connect(this.fx)}else G.connect(this.fx);s.start()}
  // engines: yours, and the two nearest others
  cars(me,others,cam,dt,fire,jet){if(!this.c||!this.me)return;const e=cam.matrixWorld.elements;this.ear=cam.position;this.rx=e[0];this.rz=e[2];const to=(p,v)=>p.setTargetAtTime(v,this.c.currentTime,.06);to(this.fireG,fire*.55);to(this.jetG,jet*.4);
    if(me){const s=me.spec;this.me.use(s.voice);const om=me.wheels.reduce((a,w)=>a+w.om,0)/4;this.me.set({rpm:me.rpm,red:s.red,throttle:me.thr,boost:me.boost,shaft:om*s.fin,shifting:me.shiftT>0,reverse:me.gear===-1,level:1,tone:9000},dt);this.ty.set(me,{level:.8})}else{this.me.set({rpm:1500,red:7000,throttle:0,level:0},dt);this.ty.set(null)}
    const near=others.map(b=>[b.p.distanceTo(cam.position),b]).filter(n=>n[0]<120).sort((a,b)=>a[0]-b[0]).slice(0,2);for(const v of this.ot)if(v.b&&!near.some(n=>n[1]===v.b))v.b=null;for(const[,b]of near)if(!this.ot.some(v=>v.b===b)){const v=this.ot.find(v=>!v.b);if(v){v.b=b;v.use(b.spec.voice)}}
    for(const v of this.ot){const b=v.b;if(!b){if(v.key)v.set({rpm:1500,red:7000,throttle:0,level:0},dt);continue}const D=b.p.distanceTo(cam.position),z=b.spec;let rpm=b.rpm,th=b.thr;if(b.kin){const w=b.v.length()/z.R*z.fin*9.549;let g=0;while(g<z.gears.length-1&&w*z.gears[g]>z.red*.88)g++;rpm=Math.max(1000,w*z.gears[g]);th=.8}
      const vr=me?((b.v.x-me.v.x)*(b.p.x-cam.position.x)+(b.v.z-me.v.z)*(b.p.z-cam.position.z))/Math.max(1,D):0;v.set({rpm,red:z.red,throttle:th||0,boost:.5,level:1.1/(1+D*.10+D*D*.0009),tone:clamp(9000/(1+D*.025),700,9000),pan:clamp(((b.p.x-this.ear.x)*this.rx+(b.p.z-this.ear.z)*this.rz)/Math.max(8,D),-1,1)*.85,pitch:clamp(343/(343+vr),.8,1.25)},dt)}}
}
