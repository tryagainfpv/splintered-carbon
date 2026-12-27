// Unpacks the car meshes in cardata.js. Metres, origin on the ground between the axles, +z forward, +x left.
import * as THREE from 'three';
import data from './cardata.js';
const bin=atob(data),raw=new Uint8Array(bin.length);
for(let i=0;i<bin.length;i++)raw[i]=bin.charCodeAt(i);
export const MODELS={};
let bytes,B0;
export async function loadModels(){
  const buf=await new Response(new Blob([raw]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
  const hl=new DataView(buf).getUint32(0,true);
  bytes=new Uint8Array(buf);B0=4+hl;
  for(const m of JSON.parse(new TextDecoder().decode(bytes.subarray(4,B0))))MODELS[m.key]=m;
}
// every column is stored as zigzag steps from one value to the next, low bytes first, then high bytes
function steps(at,n,out,o,k){let v=0;for(let i=0;i<n;i++){const z=bytes[at+i]|bytes[at+n+i]<<8;v+=(z>>>1)^-(z&1);out[o+i*k]=v}}
const K=1/4000;
export function geo(m,name,colour){
  const q=m.g[name];if(!q)return null;
  const[vo,n,io,ni]=q,v=new Int16Array(n*7),ix=new Uint16Array(ni);
  for(let c=0;c<7;c++)steps(B0+vo+c*n*2,n,v,c,7);
  steps(B0+io,ni,ix,0,1);
  const p=new Float32Array(n*3),N=new Float32Array(n*3),C=new Float32Array(n*3),E=new Float32Array(n);
  for(let i=0;i<n;i++){
    const o=i*7,c=colour?colour(v[o+6]):[1,1,1];
    for(let j=0;j<3;j++){p[i*3+j]=v[o+j]*K;N[i*3+j]=v[o+3+j]/127;C[i*3+j]=c[j]}
  }
  const g=new THREE.BufferGeometry;
  g.setAttribute('position',new THREE.BufferAttribute(p,3));
  g.setAttribute('normal',new THREE.BufferAttribute(N,3));
  g.setAttribute('color',new THREE.BufferAttribute(C,3));
  g.setIndex(new THREE.BufferAttribute(ix,1));
  return g;
}
