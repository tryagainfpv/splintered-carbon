// Joins geometries that share position, normal and colour into one, so they draw in one go.
import * as THREE from 'three';
export function mergeGeometries(list){list=list.map(g=>g.index?g.toNonIndexed():g);const n=list.reduce((a,g)=>a+g.attributes.position.count,0),out=new THREE.BufferGeometry;for(const[k,w]of Object.entries({position:3,normal:3,color:3,uv:2})){if(!list.every(g=>g.attributes[k]))continue;const a=new Float32Array(n*w);let o=0;for(const g of list){a.set(g.attributes[k].array,o);o+=g.attributes[k].array.length}out.setAttribute(k,new THREE.BufferAttribute(a,w))}return out}
