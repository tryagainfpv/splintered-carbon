// A car on the move: Infini-Rally's Vehicle, with the place its model stands worked out after every step.
import * as THREE from 'three';
import {Vehicle,carVsCar,DT,kinematic} from './physics.js';
import {clamp} from './util.js';
const V=THREE.Vector3,t=new V;
export class Body extends Vehicle{
  constructor(spec,human){super(spec,spec.key);this.human=human;this.p=new V;this.susp=[0,0,0,0];this.rot=[0,0,0,0];this.left=0;this.held=0;this.pin=0;this.assist.hurt=false;this.assist.auto=true;this.assist.align=human?0:.5}
  place(x,z,yaw,y){this.reset(x,z,yaw,y);this.repair();this.events.length=0;this.tip=0;this.held=this.pin=0;this.sync()}
  sync(){this.p.copy(this.pos).sub(t.set(0,this.spec.hcg,this.zc).applyQuaternion(this.q));for(let i=0;i<4;i++){this.susp[i]=this.wheels[i].u;this.rot[i]=this.wheels[i].rot}}
  fwd(o=new V){return o.set(0,0,1).applyQuaternion(this.q)}
  get vf(){return t.set(0,0,1).applyQuaternion(this.q).dot(this.v)}
  get side(){return Math.abs(t.set(1,0,0).applyQuaternion(this.q).dot(this.v))}
  get on(){return this.wheels.some(w=>w.on)}
  // Backing out with the wheels turned swings the nose into whatever it is leaning on, and the car sits there pinned. When the pedal
  // is down and nothing moves, straighten the wheels for a moment and give it a nudge the way it wants to go
  free(){const c=this.ctl,g=c.brake>.4&&this.gear<1?-1:c.throttle>.4?1:0;if(this.pin>0)this.pin-=DT;const v=Math.hypot(this.v.x,this.v.z);if(g&&v<.7&&this.on&&!(c.hand>.5)){this.held+=DT;if(this.held>.22){this.pin=.7;this.held=0}}else this.held=Math.max(0,this.held-DT*2);if(this.pin>0&&g&&v<3){this.fwd(t);this.v.addScaledVector(t,g*5*DT)}}
  // fixed steps of a sixtieth, as in the rally game
  run(dt){this.left=Math.min(this.left+dt,.1);while(this.left>=DT-1e-6){this.left-=DT;if(this.pos.y>17&&this.v.y>0)this.v.y*=.8;this.free();const st=this.ctl.steer;if(this.pin>0)this.ctl.steer=st*.12;this.step();this.ctl.steer=st;if(this.tip>1.6||this.pos.y<-15){const y=this.yaw;this.place(this.pos.x,this.pos.z,y,this.pos.y+1)}}this.sync()}
  // moved by somebody else's browser
  follow(s,dt){this.p.set(s[0],s[1],s[2]);this.q.set(s[3],s[4],s[5],s[6]).normalize();this.v.set(s[7],s[8],s[9]);this.st=s[10];this.kin=true;this.pos.copy(this.p).add(t.set(0,this.spec.hcg,this.zc).applyQuaternion(this.q));kinematic(this,dt);for(let i=0;i<4;i++){this.susp[i]=clamp(this.wheels[i].u,-.12,.12);this.rot[i]=this.wheels[i].rot}}
}
export const bump=(a,b,kin)=>carVsCar(a,b,kin)||0;
