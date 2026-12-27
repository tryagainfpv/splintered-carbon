// Unpacks the vehicle meshes in cardata.js. Metres, origin on the ground between the axles, +z forward, +x left.
import * as THREE from 'three';
import data from './cardata.js';
import air from './craftdata.js';
export const MODELS={};
let bytes,B0;
// the vehicles, then the aircraft. Each file is one gzip stream: a list of what is in it, then the numbers
export async function loadModels(){for(const t of[data,air])await unpack(t)}
async function unpack(text){
  const bin=atob(text),raw=new Uint8Array(bin.length);for(let i=0;i<bin.length;i++)raw[i]=bin.charCodeAt(i);
  const buf=await new Response(new Blob([raw]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer(),hl=new DataView(buf).getUint32(0,true),b=new Uint8Array(buf),b0=4+hl;
  for(const m of JSON.parse(new TextDecoder().decode(b.subarray(4,b0)))){m.bytes=b;m.B0=b0;MODELS[m.key]=m}
}
// every column is stored as zigzag steps from one value to the next, low bytes first, then high bytes
function steps(at,n,out,o,k){let v=0;for(let i=0;i<n;i++){const z=bytes[at+i]|bytes[at+n+i]<<8;v+=(z>>>1)^-(z&1);out[o+i*k]=v}}
export function geo(m,name,colour){
  const q=m.g[name];if(!q)return null;bytes=m.bytes;B0=m.B0;const K=(m.s.unit||1)/4000;
  const[vo,n,io,ni]=q,W=(io-vo)/n/2,v=new Int16Array(n*W),ix=new Uint16Array(ni);
  for(let c=0;c<W;c++)steps(B0+vo+c*n*2,n,v,c,W);
  steps(B0+io,ni,ix,0,1);
  const p=new Float32Array(n*3),N=new Float32Array(n*3),C=new Float32Array(n*3),E=new Float32Array(n);
  for(let i=0;i<n;i++){
    const o=i*W,c=colour?colour(v[o+6]):[1,1,1];
    for(let j=0;j<3;j++){p[i*3+j]=v[o+j]*K;N[i*3+j]=v[o+3+j]/127;C[i*3+j]=c[j]}
  }
  const g=new THREE.BufferGeometry;
  g.setAttribute('position',new THREE.BufferAttribute(p,3));
  g.setAttribute('normal',new THREE.BufferAttribute(N,3));
  g.setAttribute('color',new THREE.BufferAttribute(C,3));
  // two more columns: how far a point follows the upper arm and the forearm. Bones: 0 chest, 1 and 2 left arm, 3 and 4 right arm
  if(W>7){const a=new Uint16Array(n*4),w=new Float32Array(n*4);for(let i=0;i<n;i++){const u=v[i*W+7]/127,f=v[i*W+8]/127,q=p[i*3]<0?2:0;a.set([0,1+q,2+q,0],i*4);w.set([1-u-f,u,f,0],i*4)}g.setAttribute('skinIndex',new THREE.BufferAttribute(a,4));g.setAttribute('skinWeight',new THREE.BufferAttribute(w,4))}
  g.setIndex(new THREE.BufferAttribute(ix,1));
  return g;
}
