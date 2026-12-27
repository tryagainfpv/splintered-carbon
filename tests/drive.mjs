// How the cars handle: they hold the road at speed, keep upright, and still turn on the handbrake.
import {CARS,prepare} from '../js/cars.js';import {loadModels} from '../js/models.js';import {Body} from '../js/drive.js';import {EDGE,edge,spawns} from '../js/arena.js';
await loadModels();prepare();let bad=0;const ok=(n,c,x='')=>{if(!c)bad++;console.log(c?'ok  ':'FAIL',n,x)};
const up=b=>1-2*(b.q.x**2+b.q.z**2),f=v=>+v.toFixed(1);
for(const k in CARS){const b=new Body(CARS[k],true);
  b.place(30,-30,0);let t60=0,top=0;b.place(-60,52,Math.PI);for(let i=0;i<60*4;i++){b.ctl.throttle=1;b.ctl.steer=0;b.run(1/60);if(!t60&&b.vf>20)t60=i/60;top=Math.max(top,b.vf)}
  // full lock at speed, on the open floor between the bowl and the yard
  const corner=(v,hand)=>{b.place(56,-46,-2.0);b.v.set(Math.sin(-2)*v,0,Math.cos(-2)*v);for(const w of b.wheels)w.om=v/b.spec.R;b.gear=3;let sl=0,tip=1,y=0;for(let i=0;i<66;i++){b.ctl.throttle=hand?0:.7;b.ctl.hand=hand&&i<30?1:0;b.ctl.steer=i<6?0:1;const a=b.yaw;b.run(1/60);let d=b.yaw-a;if(d>3)d-=6.283;if(d<-3)d+=6.283;y+=d;const s=Math.atan2(b.side,Math.abs(b.vf))*57.3;if(b.vf>4)sl=Math.max(sl,s);tip=Math.min(tip,up(b))}b.ctl.hand=0;return[f(y*57.3),f(sl),f(tip),f(b.v.length())]};
  const a=corner(18),c=corner(28),h=corner(20,1);console.log(k,'20 m/s in',f(t60)+'s','top in 4 s',f(top),'| corner 18 m/s: turned,slip,upright,exit',a,'28:',c,'handbrake:',h);
  ok(k+' grips',c[1]<16&&a[1]<16);ok(k+' stays upright',a[2]>.85&&c[2]>.85&&h[2]>.8);ok(k+' turns',a[0]>45);ok(k+' handbrake swings',h[1]>a[1])}
let n=0,flip=0,T=performance.now(),steps=0;for(let i=0;i<48;i++){const b=new Body(CARS[Object.keys(CARS)[i%10]],true),s=spawns[i%16];b.place(s.x,s.z,s.yaw);for(let j=0;j<60*14;j++){b.ctl.throttle=1;b.turbo=i%3===0;b.ctl.steer=Math.sin(j*.02+i*7)*.8;b.run(1/60);steps++;b.events.length=0;if(up(b)<.2)flip++;if(!isFinite(b.p.x)||edge(b.p.x,b.p.z)>EDGE+1.5||b.p.y>30||b.p.y<-9){n++;console.log('out',i,j,b.p.toArray().map(f));break}}}
ok('48 wild drives stay in',!n,n);ok('mostly on its wheels',flip/steps<.03,(flip/steps*100).toFixed(2)+'%');console.log('ms per car step',((performance.now()-T)/steps).toFixed(3));process.exit(bad?1:0);
