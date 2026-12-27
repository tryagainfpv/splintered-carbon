// Every sound of the game, worked out by the browser version's own code and laid end to end in a few files, with a list of what is where
import fs from 'fs';import {execFileSync} from 'child_process';const J='/home/claude/combat/js/';const R=44100;
let seed=20261227;Math.random=()=>{seed=(seed*16807)%2147483647;return seed/2147483647};
globalThis.window=globalThis;globalThis.document={addEventListener(){}};
const {Sound}=await import(J+'sound.js'),{CARS,EngineCore}=await import(J+'enginedsp.js'),{TyreCore}=await import(J+'tyredsp.js');
const node=()=>new Proxy(function(){},{get:(t,k)=>k==='connect'?()=>node():k==='gain'||k==='frequency'?{value:0}:typeof k==='symbol'?undefined:t[k]??(()=>node()),set:(t,k,v)=>{t[k]=v;return true}});
const c={sampleRate:R,createBuffer:(n,len)=>{const d=new Float32Array(len);return{getChannelData:()=>d,length:len}},createBufferSource:node,createGain:node,createBiquadFilter:node};
const s=new Sound;s.c=c;s.fx=node();s.make();const B=Object.fromEntries(Object.entries(s.B).map(([k,b])=>[k,b.getChannelData(0)]));
const peak=d=>d.reduce((m,v)=>Math.max(m,Math.abs(v)),1e-9),rms=d=>Math.sqrt(d.reduce((a,v)=>a+v*v,0)/d.length);
// a little open air round the short ones, as in the browser
const ir=Float32Array.from({length:R*.9|0},(_,i)=>(Math.random()*2-1)*Math.exp(-i/(R*1.3)*6.5)*(i<900?i/900:1));let e=0;for(const v of ir)e+=v*v;e=Math.sqrt(e);
const {default:fft}={default:null};
function wet(d,k){const n=d.length+(k>0?R*.55|0:0);let N=1;while(N<n+ir.length)N<<=1;const re=new Float64Array(N),im=new Float64Array(N);d.forEach((v,i)=>re[i]=v);ir.forEach((v,i)=>im[i]=v);F(re,im,1);const a=new Float64Array(N),b=new Float64Array(N);for(let i=0;i<N;i++){const j=(N-i)%N,xr=(re[i]+re[j])/2,xi=(im[i]-im[j])/2,yr=(im[i]+im[j])/2,yi=(re[j]-re[i])/2;a[i]=xr*yr-xi*yi;b[i]=xr*yi+xi*yr}F(a,b,-1);const o=new Float32Array(n);for(let i=0;i<n;i++)o[i]=(d[i]||0)+a[i]/N/e*k*2.2;const f=R*.12|0;for(let i=0;i<f;i++)o[n-1-i]*=i/f;return o}
function F(re,im,s){const N=re.length;for(let i=1,j=0;i<N;i++){let b=N>>1;for(;j&b;b>>=1)j^=b;j^=b;if(i<j){[re[i],re[j]]=[re[j],re[i]];[im[i],im[j]]=[im[j],im[i]]}}for(let L=2;L<=N;L<<=1){const a=-s*2*Math.PI/L;for(let i=0;i<N;i+=L)for(let k=0;k<L/2;k++){const c=Math.cos(a*k),q=Math.sin(a*k),u=i+k,v=u+L/2,xr=re[v]*c-im[v]*q,xi=re[v]*q+im[v]*c;re[v]=re[u]-xr;im[v]=im[u]-xi;re[u]+=xr;im[u]+=xi}}}
const list={},sheets={};
function sheet(name,clips){const gap=R*.12|0,out=[];let at=gap;const pad=R*.15|0;const parts=[];for(const[k,d,o]of clips){const p=peak(d),m=.89/p;if(o.loop){const n=d.length;const e=new Float32Array(n+2*pad);for(let i=0;i<e.length;i++)e[i]=d[(i-pad+n*4)%n]*m;parts.push([at,e]);list[k]={f:name,a:(at+pad)/R,l:n/R,g:p*o.g/.89,loop:1,...(o.x||{})};at+=e.length+gap}else{parts.push([at,d.map(v=>v*m)]);list[k]={f:name,a:at/R,l:d.length/R,g:p*o.g/.89};at+=d.length+gap}}
 const all=new Float32Array(at+gap);for(const[a,d]of parts)all.set(d,a);const w=Buffer.alloc(all.length*4);all.forEach((v,i)=>w.writeFloatLE(v,i*4));fs.writeFileSync('/tmp/s.f32',w);execFileSync('ffmpeg',['-y','-loglevel','error','-f','f32le','-ar',''+R,'-ac','1','-i','/tmp/s.f32','-c:a','libvorbis','-q:a','6','out/'+name+'.ogg']);console.log(name,(all.length/R).toFixed(1)+'s',(fs.statSync('out/'+name+'.ogg').size/1e3|0)+'kB',clips.length)}
const seam=(d,k)=>{const n=d.length-k,o=d.slice(0,n);for(let i=0;i<k;i++){const u=i/k;o[i]=d[i]*u+d[n+i]*(1-u)}return o};
const shots='gun boom big crash clang whoosh zap pop lift tone beep empty charge rail hide scream heal get tick'.split(' ');
const dry=new Set(['tick','beep','tone','empty','get','heal','gun']);
sheet('sc_effects',shots.map(k=>[k,wet(B[k],dry.has(k)?0:.22),{g:.9}]));
const tyre=(()=>{const t=new TyreCore(R),d=new Float32Array(R*4.5|0);t.p={w:[0,1,2,3].map(i=>({slip:i>1?9:5,load:1,lock:0})),wet:0,rate:1};for(let i=0;i<d.length;i+=128)t.process(d.subarray(i,i+128),Math.min(128,d.length-i));return seam(d.slice(R*.6|0),R*.3|0)})();
sheet('sc_loops',[['flame',seam(B.fire,R*.2|0),{g:.5,loop:1}],['spray',seam(B.spray,R*.2|0),{g:.36,loop:1}],['jet',seam(B.jet,R*.2|0),{g:.36,loop:1}],['skid',tyre,{g:.2,loop:1}],['rotor',B.chop.slice(0,Math.round(2*R*17/17)),{g:.55,loop:1}],['wind',seam(B.wind,R*.5|0),{g:.45,loop:1}]]);
const V={corvo:7200,hakone:8200,trophy:0,titan:0,kestrel:0};
for(const v in V){const C=CARS[v],red=C.red,L=[];[.15,.34,.62,.94].forEach((q,i)=>{const rpm=Math.round(Math.max(C.idle||800,red*q));for(const on of[0,1]){const e=new EngineCore(R,v),cyc=120/rpm,n=Math.round(Math.ceil(1.9/cyc)*cyc*R),X=R*.12|0,W=R*1.2|0,d=new Float32Array(W+n+X);Object.assign(e.p,{off:0,rpm,load:on,boost:on?.6:0,cut:0,limit:0,gear:on?900:600,push:on?1:.5});for(let k=0;k<d.length;k+=128)e.process(d.subarray(k,k+128),null,Math.min(128,d.length-k));const o=seam(d.slice(W),X);L.push([`eng_${v}_${i+1}${on?'on':'off'}`,o,{g:.42,loop:1,x:{r:rpm}}]);if(on||i<1)console.log('  ',v,rpm,on,'rms',rms(o).toFixed(3),'peak',peak(o).toFixed(2))}});sheet('sc_eng_'+v,L)}
fs.writeFileSync('out/list.json',JSON.stringify(list));console.log(Object.keys(list).length,'sounds');
