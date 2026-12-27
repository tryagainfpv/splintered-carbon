// Every car up every ramp, from a standing start and at speed, along the middle and near both edges.
import {CARS,prepare} from '../js/cars.js';import {loadModels} from '../js/models.js';import {Body} from '../js/drive.js';import {ground,setMap,MAPS} from '../js/arena.js';
await loadModels();prepare();let bad=0;const E=Math.PI/2;
// name, start x,z, heading, height to reach, half width
const MAP={kiln:[['skyway, south ramp',72,-79,0,6.6,7],['skyway, side ramp',34,-8,E,6.6,5.5],['tower, west',-45,0,E,3.6,6.5],['tower, east',45,0,-E,3.6,6.5],['hall roof',-70,66,E,9.2,6.5],['dock, south',-82,-45,0,2.4,10],['dock, north',-82,33,Math.PI,2.4,10],['container ramp',-4,-46,Math.PI,2.7,3.4]],
 breaker:[['bow half',45,52,Math.PI,7.2,6.5],['stern half',-45,-52,0,7.2,6.5],['slipway, west',-48,74,E,3.6,9],['slipway, east',48,74,-E,3.6,9],['pier, west',-82,-78,E,4.8,6.5],['pier, east',82,-78,-E,4.8,6.5],['jump, west half',-32,6.5,E,9,5],['jump, east half',32,-6.5,-E,9,5]]};
for(const m in MAP){setMap(m);console.log('== '+MAPS[m].name);const R=MAP[m];
for(const[n,x,z,yaw,h,w]of R){const out=[];for(const k in CARS)for(const[gas,v]of[[.45,0],[1,0],[1,18]])for(const o of[0,.62,-.62]){const b=new Body(CARS[k],true),s=o*(v?.6:1)*(w-CARS[k].W);{const X=x+Math.cos(yaw)*s,Z=z-Math.sin(yaw)*s;b.place(X,Z,yaw,n.startsWith('jump')?7.4:undefined)};b.v.set(Math.sin(yaw)*v,0,Math.cos(yaw)*v);let top=0,on=0;for(let i=0;i<60*16&&!on;i++){b.ctl.throttle=gas;{let e=yaw-b.yaw;while(e>3.15)e-=2*Math.PI;while(e<-3.15)e+=2*Math.PI;b.ctl.steer=Math.max(-1,Math.min(1,e*3))}b.run(1/60);b.events.length=0;top=Math.max(top,b.p.y);if(b.p.y>h-.12&&b.on&&ground(b.p.x,b.p.z,b.p.y+.5)>h-.1||n.startsWith('jump')&&top>h-.2)on=1}if(!on)out.push(k+' gas '+gas+' from '+v+' side '+o+' stopped at '+top.toFixed(1))}
  if(out.length)bad++;console.log(out.length?'FAIL':'ok  ',n,out.length?out.length+' of 90: '+out.slice(0,3).join(' | '):'')}
}
// the leap between the two halves of the ship, flat out, with a little boost for the heavy ones
{let n=[],k0=Object.keys(CARS);for(const k of k0){const b=new Body(CARS[k],true);b.place(-52,6.5,E,7.4);for(let i=0;i<60*8&&b.p.x<22&&b.p.y>5;i++){b.ctl.throttle=1;b.turbo=b.p.x>-45;b.run(1/60);b.events.length=0}if(b.p.x<22)n.push(k+' '+b.p.x.toFixed(0))}if(n.length)bad++;console.log(n.length?'FAIL':'ok  ','every vehicle can jump the ship with boost',n.join())}
process.exit(bad?1:0);
