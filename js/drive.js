// A car on the move: Infini-Rally's Vehicle, with the place its model stands worked out after every step.
import * as THREE from 'three';
import {Vehicle,carVsCar,DT,kinematic} from './physics.js';
import {clamp} from './util.js';
const V=THREE.Vector3,t=new V;
export class Body extends Vehicle{
  constructor(spec,human){super(spec,spec.key);this.human=human;this.p=new V;this.susp=[0,0,0,0];this.rot=[0,0,0,0];this.left=0;this.assist.hurt=false;this.assist.auto=true;this.assist.align=human?0:.5}
  place(x,z,yaw,y){this.reset(x,z,yaw,y);this.repair();this.events.length=0;this.tip=0;this.sync()}
  sync(){this.p.copy(this.pos).sub(t.set(0,this.spec.hcg,this.zc).applyQuaternion(this.q));for(let i=0;i<4;i++){this.susp[i]=this.wheels[i].u;this.rot[i]=this.wheels[i].rot}}
  fwd(o=new V){return o.set(0,0,1).applyQuaternion(this.q)}
  get vf(){return t.set(0,0,1).applyQuaternion(this.q).dot(this.v)}
  get side(){return Math.abs(t.set(1,0,0).applyQuaternion(this.q).dot(this.v))}
  get on(){return this.wheels.some(w=>w.on)}
  // fixed steps of a sixtieth, as in the rally game
  run(dt){this.left=Math.min(this.left+dt,.1);while(this.left>=DT-1e-6){this.left-=DT;if(this.pos.y>17&&this.v.y>0)this.v.y*=.8;this.step();if(this.tip>1.6||this.pos.y<-15){const y=this.yaw;this.place(this.pos.x,this.pos.z,y,this.pos.y+1)}}this.sync()}
  // moved by somebody else's browser
  follow(s,dt){this.p.set(s[0],s[1],s[2]);this.q.set(s[3],s[4],s[5],s[6]).normalize();this.v.set(s[7],s[8],s[9]);this.st=s[10];this.kin=true;this.pos.copy(this.p).add(t.set(0,this.spec.hcg,this.zc).applyQuaternion(this.q));kinematic(this,dt);for(let i=0;i<4;i++){this.susp[i]=clamp(this.wheels[i].u,-.12,.12);this.rot[i]=this.wheels[i].rot}}
}
export const bump=(a,b,kin)=>carVsCar(a,b,kin)||0;
