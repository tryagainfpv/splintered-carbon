// The firing range: one lesson at a time. Each waits until the driver has actually done the thing.
import * as THREE from 'three';
import {RANGE,gates,BOX,tutPads} from './arena.js';
import {rand} from './util.js';
const X=RANGE.x,HIDE=1e9;
// chips name an action; main.js turns them into the right button for a controller, a keyboard or a touch screen
export const LESSONS=[
 {t:'Drive',s:'Go through the three gates.',c:[['gas','Gas'],['steer','Steer']],n:3},
 {t:'Brake',s:'Stop inside the yellow box. Keep holding the brake to reverse.',c:[['brake','Brake and reverse']]},
 {t:'Handbrake',s:'Get some speed, then steer and hold the handbrake to swing the tail around. The cone is good practice.',c:[['steer','Steer'],['hand','Handbrake']]},
 {t:'Pick up a weapon',s:'Drive over the glowing pickup. Every weapon in the plant is collected like this.',c:[]},
 {t:'Machine guns',s:'Point your car at the target and hold the trigger. The guns never run out, but they overheat if you hold it too long.',c:[['gun','Machine guns']]},
 {t:'Special weapons',s:'You picked up heat seekers. Face the next target until the crosshair turns yellow, then fire.',c:[['fire','Fire weapon']]},
 {t:'Switch weapons',s:'You now carry three weapons. Switch until the Rail gun is showing.',c:[['next','Switch weapon']],s2:'It takes a moment to charge, so line up the target and fire.',c2:[['fire','Fire the Rail gun']]},
 {t:'Boost',s:'Drive and hold boost. The blue bar is how much you have left, and it refills by itself.',c:[['gas','Gas'],['turbo','Boost']]},
 {t:'Special attack',s:'',c:[['sp','Special attack']]}
];
export class Tutorial{
  constructor(G,hooks){this.G=G;this.h=hooks;this.home=[X,-78,0];this.i=-1;this.done=false;this.wait=0;
    const g=this.mark=new THREE.Group,m=this.mat=new THREE.MeshBasicMaterial({color:new THREE.Color('#e8ff4a').multiplyScalar(2)}),a=new THREE.Mesh(new THREE.ConeGeometry(.7,1.5,4),m);a.rotation.x=Math.PI;g.add(a);const r=new THREE.Mesh(new THREE.TorusGeometry(1.9,.09,6,36).rotateX(Math.PI/2),m);r.position.y=-3.6;g.add(r);this.ring=r;g.visible=false;G.scene.add(g)}
  start(){const G=this.G;for(const p of tutPads)p.back=HIDE;G.put(G.me,...this.home);G.me.am.seek=0;this.go(0)}
  end(){this.mark.parent?.remove(this.mark);for(const p of tutPads)p.back=HIDE;this.G.tut=null}
  target(id,x,z,hp,car){return this.G.dummy(id,'Target',car,X+x,z,rand(.4,2.6),hp)}
  go(i){this.i=i;this.n=0;this.sub=0;this.acc=0;this.wait=0;const G=this.G,m=G.me;
    if(i>=LESSONS.length)return this.free(true);
    if(i===3)tutPads[0].back=0;if(i>3)tutPads[0].back=HIDE;
    if(i===4)this.aim=this.target('t1',0,44,34,'warhorse');
    if(i===5){this.aim=this.target('t2',9,60,10,'tensile');m.am.seek=Math.max(3,m.am.seek);m.sel='seek'}
    if(i===6){this.aim=this.target('t3',-8,68,30,'frostbite');Object.assign(m.am,{seek:3,fire:5,rail:3});m.sel='seek'}
    if(i===7)m.tb=1;if(i===8){m.sp=1;for(const[k,x,z,c]of[['t1',-6,40,'warhorse'],['t2',7,48,'tensile'],['t3',0,60,'lastfare']])this.target(k,x,z,40,c)}
    this.h.show(this)}
  get lesson(){const L=LESSONS[this.i];if(!L)return null;const o=this.sub&&L.s2?{...L,s:L.s2,c:L.c2}:{...L};if(this.i===8){const c=this.G.me.spec;o.s=`Your ${c.name} has ${c.special}. ${c.tell} The yellow-green bar shows when it is ready.`}return o}
  // everything is open: all the weapons, and targets that come back
  free(first){this.done=true;this.i=LESSONS.length;this.mark.visible=false;for(const p of tutPads)p.back=0;for(const[k,x,z,c]of[['t1',-10,42,'warhorse'],['t2',9,56,'tensile'],['t3',0,70,'lastfare']])this.target(k,x,z,90,c);this.G.me.sp=1;this.h.show(this);if(first)this.h.done()}
  pass(){if(this.wait)return;this.wait=1.1;this.mark.visible=false;this.h.pass()}
  at(x,z,y=6){const k=this.mark;k.visible=true;k.position.set(x,y+Math.sin(this.G.t*4)*.35,z);k.rotation.y=this.G.t*1.6;this.ring.position.y=.15-k.position.y}
  step(dt){const G=this.G,m=G.me,b=m.b,p=b.p;m.hp=m.max;if(m.dead)return;
    if(this.done){for(const f of G.list)if(f.dummy&&f.dead){f.tt=(f.tt||0)+dt;if(f.tt>3){f.tt=0;G.put(f,X+rand(-16,16),rand(36,74),rand(0,6));f.hp=f.max}}m.sp=Math.min(1,m.sp+dt/6);return}
    if(this.wait>0){this.wait-=dt;if(this.wait<=0)this.go(this.i+1);return}
    const i=this.i,near=(x,z,r)=>Math.hypot(p.x-x,p.z-z)<r;if(i<8)m.sp=0;if(i<3)for(const k in m.am)m.am[k]=0;
    if(i===0){const g=gates[this.n];this.at(g[0],g[1],7.4);if(Math.abs(p.z-g[1])<2.2&&Math.abs(p.x-g[0])<4.4){this.n++;this.h.tick(this);if(this.n>=3)this.pass()}}
    else if(i===1){this.at(...BOX);if(Math.abs(p.x-BOX[0])<5&&Math.abs(p.z-BOX[1])<4.6&&Math.abs(b.vf)<.7)this.acc+=dt;else this.acc=0;if(this.acc>.35)this.pass()}
    else if(i===2){this.mark.visible=false;if(b.ctl.hand>.5&&b.on&&(b.side>2.2||Math.abs(b.w.y)>1.1)&&b.v.length()>3.5)this.acc+=dt;this.h.bar(this.acc/.6);if(this.acc>.6)this.pass()}
    else if(i===3){const q=tutPads[0];this.at(q.x,q.z,5.4);if(m.am.seek>0)this.pass()}
    else if(i===4||i===5){this.at(this.aim.b.p.x,this.aim.b.p.z,5.4);if(i===5&&m.am.seek<1&&m.cool<=0)m.am.seek=2;if(this.aim.dead)this.pass()}
    else if(i===6){this.at(this.aim.b.p.x,this.aim.b.p.z,5.4);if(!this.sub&&m.sel==='rail'){this.sub=1;this.h.tick(this);this.h.show(this)}if(m.am.rail<1)m.am.rail=2;if(this.aim.dead){if(this.sub)this.pass();else this.aim=this.target('t3',-8,68,30,'frostbite')}}
    else if(i===7){this.mark.visible=false;if(b.turbo&&b.vf>6)this.acc+=dt;this.h.bar(this.acc/1.2);if(this.acc>1.2)this.pass()}
    else if(i===8){if(m.sp<.5)this.pass();else m.sp=1}}
}
