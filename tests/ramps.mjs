// Every car up every ramp, from a standing start and at speed, along the middle and near both edges.
import {CARS,prepare} from '../js/cars.js';import {loadModels} from '../js/models.js';import {Body} from '../js/drive.js';import {ground} from '../js/arena.js';
await loadModels();prepare();let bad=0;const E=Math.PI/2;
// name, start x,z, heading, height to reach, half width
const R=[['skyway, south ramp',72,-75,0,6.6,6],['skyway, side ramp',44,-8,E,6.6,4],['tower, west',-37,0,E,3.6,4.5],['tower, east',37,0,-E,3.6,4.5],['hall roof',-70,66,E,9.2,4.6],['dock, south',-80,-42,0,2.4,9],['dock, north',-80,30,Math.PI,2.4,9],['container ramp',-4,-44,Math.PI,2.7,2.4]];
for(const[n,x,z,yaw,h,w]of R){const out=[];for(const k in CARS)for(const[gas,v]of[[.45,0],[1,0],[1,18]])for(const o of[0,.62,-.62]){const b=new Body(CARS[k],true),s=o*(v?.6:1)*(w-CARS[k].W);b.place(x+Math.cos(yaw)*s,z-Math.sin(yaw)*s,yaw);b.v.set(Math.sin(yaw)*v,0,Math.cos(yaw)*v);let top=0,on=0;for(let i=0;i<60*16&&!on;i++){b.ctl.throttle=gas;b.run(1/60);b.events.length=0;top=Math.max(top,b.p.y);if(b.p.y>h-.12&&b.on&&ground(b.p.x,b.p.z,b.p.y+.5)>h-.1)on=1}if(!on)out.push(k+' gas '+gas+' from '+v+' side '+o+' stopped at '+top.toFixed(1))}
  if(out.length)bad++;console.log(out.length?'FAIL':'ok  ',n,out.length?out.length+' of 90: '+out.slice(0,3).join(' | '):'')}
process.exit(bad?1:0);
