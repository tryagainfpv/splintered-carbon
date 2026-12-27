// The fight: who is in it, what they carry, what hits whom, and how the bots think.
// Each car is moved by one browser. Whoever fires decides what was hit; whoever owns the target takes the damage. So hits feel fair to
// the shooter, and nobody can be in two states at once. The host also moves the bots, keeps score and runs the clock.
import * as THREE from 'three';
import {CARS,ORDER,CarModel,Kit} from './cars.js';
import {Body,bump} from './drive.js';
import {inside,tutPads,EDGE,edge,ground,ray,clear,pads,spawns,barrels,route,stunts,open,SLAG,floor} from './arena.js';
import {missile,javelin} from './arenaart.js';
import {packCar} from './net.js';
import {clamp,rand,pick,wrap,lerp} from './util.js';
const V=THREE.Vector3,a=new V,b=new V,c=new V,d=new V,o=new V,q=new THREE.Quaternion,qi=new THREE.Quaternion;
export const WEAPONS={seek:{name:'Heat seekers',give:3,max:9},fire:{name:'Flamethrower',give:5,max:12},ammo:{name:'Blast rounds',give:1,max:3},rail:{name:'Rail gun',give:2,max:6},mine:{name:'Mines',give:3,max:9},emp:{name:'EMP',give:2,max:4},acid:{name:'Acid spray',give:5,max:12},jav:{name:'Javelin',give:1,max:3},bash:{name:'Battering ram',give:1,max:3}},WK=Object.keys(WEAPONS),SPRAY={fire:1,acid:1};
// what a pickup can turn into each time it comes back, so no spot is ever the same for long
const MIX=['seek','seek','seek','fire','fire','ammo','ammo','mine','emp','emp','acid','acid','bash','bash','rail','jav'],DOWN=8,BASH=7,STICK=3.5;
const F={gun:1,flame:2,turbo:4,hide:8,ram:16,dead:32,hand:64,hot:128,charge:256,new:512,bash:1024,acid:2048,emp:4096,goo:8192};
const BOTS=['Mags','Tin Preacher','Ottoline','Skid Row','Grudge','Little Vera','Knox','Halfpenny','Buzzkill','Moth'];
export const ROUND=300,GOAL=[12,25],ARMOR=150;
// How good the bots are. miss: spread of their shots. dmg: how much they hurt people. range, cone: when they pull the trigger. rate: missiles and
// specials. burst, rest: seconds of gun, then none. pace: top throttle. shy: above 1 they would rather chase each other than you
export const LEVELS=[{name:'Easy',miss:.085,dmg:.35,range:38,cone:.13,rate:.22,burst:.7,rest:1.7,pace:.72,shy:1.9,turbo:0},{name:'Normal',miss:.05,dmg:.6,range:50,cone:.17,rate:.55,burst:1.2,rest:1.2,pace:.88,shy:1.35,turbo:1},{name:'Hard',miss:.026,dmg:.9,range:62,cone:.2,rate:1.2,burst:2.4,rest:.8,pace:1,shy:1,turbo:1},{name:'Brutal',miss:.012,dmg:1.15,range:74,cone:.22,rate:2.2,burst:4,rest:.4,pace:1,shy:.8,turbo:1}];
let mk=0;
export class Fighter{
  constructor(G,id,name,car,o={}){Object.assign(this,{G,id,name,car,local:false,bot:false,peer:null,team:-1},o);this.spec=CARS[car];this.b=new Body(this.spec,!this.bot);this.hp=this.max=this.spec.hp;this.dead=true;this.back=.01;this.fl=0;this.reset();this.m=null;this.look()}
  look(){this.m?.dispose();this.m=new CarModel(this.car,this.team);this.G.scene.add(this.m.root);this.m.root.visible=!this.dead}
  reset(){this.am={};for(const k of WK)this.am[k]=0;this.am.seek=2;this.sel='seek';this.heat=0;this.jam=false;this.tb=1;this.sp=.35;this.hot=0;this.hide=0;this.ram=0;this.chg=0;this.cool=0;this.gt=0;this.gi=0;this.safe=2.5;this.want={};this.burn=0;this.ambush=0;this.ar=0;this.emp=0;this.acid=0;this.at=0;this.bash=0;this.hitB=new Map;this.jav=null}
  get mid(){return o.set(this.b.p.x,this.b.p.y+this.spec.roof*.5,this.b.p.z).clone()}
  foe(f){return f!==this&&!f.dead&&(this.team<0||f.team!==this.team)}
}
export class Game{
  constructor(scene,fx,snd,net,art,ui){Object.assign(this,{scene,fx,snd,net,art,ui});this.f=new Map;this.me=null;this.shots=[];this.mines=new Map;this.jobs=[];this.mode=0;this.bots=true;this.sc={};this.tm={};this.left=ROUND;this.over=0;this.round=1;this.hq=new Map;this.sent=0;this.t=0;this.lv=0;
    const k=new Kit;missile(k);this.mg=k.build();const kj=new Kit;javelin(kj);this.jg=kj.build();this.javs=[];this.rj=new Map;this.orbG=new THREE.IcosahedronGeometry(.3,2);net.onEvent=(e,p)=>this.hear(e,p);net.onChange=()=>{this.roster();ui.net()};net.onGone=()=>{this.roster();ui.toast('The lobby closed. You are playing on your own now.')}}
  get D(){return LEVELS[this.lv]||LEVELS[0]}
  get list(){return[...this.f.values()]}
  // ---- who is here
  enter(name,car){this.meta={i:this.meta?.i||Math.random().toString(36).slice(2,6).padEnd(4,'x'),n:name,c:car};if(this.me){this.kick(this.me)}this.me=new Fighter(this,this.meta.i,name,car,{local:true});this.f.set(this.me.id,this.me);this.net.put({i:this.meta});this.roster()}
  kick(f){f.m.dispose();this.f.delete(f.id)}
  clear(){for(const j of this.javs)this.scene.remove(j.m);this.javs=[];for(const m of this.rj.values())this.scene.remove(m);this.rj.clear();for(const f of this.list)this.kick(f);this.me=null;for(const s of this.shots)this.scene.remove(s.m);this.shots=[];for(const m of this.mines.values())this.scene.remove(m.m);this.mines.clear();this.jobs=[]}
  roster(){if(!this.me||this.tut)return;const n=this.net,ids=new Set([this.me.id]);
    for(const[pid,p]of n.peers){const i=p.d.i,id=String(i.i),car=ORDER.includes(i.c)?i.c:ORDER[0],name=String(i.n||'Driver').slice(0,14);if(ids.has(id))continue;ids.add(id);let f=this.f.get(id);if(f&&(f.car!==car||f.bot)){this.kick(f);f=null}if(!f){f=new Fighter(this,id,name,car,{peer:p});this.f.set(id,f);this.ui.toast(name+' joined the fight')}f.name=name;f.peer=p}
    if(n.isHost){const want=this.bots?Math.max(0,8-ids.size):0,used=this.list.filter(f=>f.bot);for(const f of used)if(!f.local){f.local=true;f.peer=null;f.b.kin=false;f.b.vel;f.dead=true;f.back=.5}while(used.length>want)this.kick(used.pop());let k=0;while(used.length<want){while(this.f.has('b'+k))k++;const f=new Fighter(this,'b'+k,BOTS.find(x=>!this.list.some(g=>g.name===x)),ORDER[(k+this.round)%4],{local:true,bot:true});this.f.set(f.id,f);used.push(f)}for(const f of used)ids.add(f.id);this.teams()}
    else{const h=n.peers.get(n.hostId),L=h?.d.m?.b;if(Array.isArray(L))for(const x of L.slice(0,8)){if(!Array.isArray(x)||!/^b\d$/.test(x[0])||!ORDER.includes(x[2]))continue;ids.add(x[0]);let f=this.f.get(x[0]);if(f&&f.car!==x[2]){this.kick(f);f=null}if(!f){f=new Fighter(this,x[0],String(x[1]).slice(0,14),x[2],{bot:true});this.f.set(f.id,f)}f.local=false;f.peer=h}}
    for(const f of this.list)if(!ids.has(f.id)){if(!f.bot)this.ui.toast(f.name+' left');this.kick(f)}}
  teams(){const L=this.list;if(this.mode){const n=[0,0];for(const f of L)if(this.tm[f.id]>=0)n[this.tm[f.id]]++;for(const f of L)if(!(this.tm[f.id]>=0)){const t=n[0]<=n[1]?0:1;this.tm[f.id]=t;n[t]++}for(const f of L.filter(f=>f.bot)){const t=this.tm[f.id];if(n[t]>n[1-t]+1){this.tm[f.id]=1-t;n[t]--;n[1-t]++}}}else this.tm={};for(const f of L)this.side(f,this.mode?this.tm[f.id]??0:-1)}
  side(f,t){if(f.team!==t){f.team=t;f.look()}}
  // ---- matches
  begin(mode=this.mode){this.mode=mode;this.round++;this.sc={};this.tm={};this.left=ROUND;this.over=0;this.fresh();this.roster();this.tell(true)}
  fresh(){for(const f of this.list)if(f.local){f.dead=true;f.back=.1;f.m.root.visible=false}for(const p of pads){p.back=0;p.k=p.k0}this.ui.round?.()}
  finish(){this.over=12;this.ui.results();this.tell(true)}
  tell(now){const n=this.net;if(!n.room||!n.isHost)return;if(!now&&this.t-this.sent<1)return;this.sent=this.t;n.put({m:{r:this.round,md:this.mode,lv:this.lv,l:Math.round(this.left),o:Math.round(this.over*10)/10,sc:this.sc,tm:this.tm,pk:pads.map(p=>p.k),b:this.list.filter(f=>f.bot).map(f=>[f.id,f.name,f.car])}});n.advertise(this.me.name,this.mode)}
  hearHost(){const n=this.net,m=n.peers.get(n.hostId)?.d.m;if(!m||m===this.hm)return;this.hm=m;const first=!this.synced;this.synced=true;this.mode=m.md===1?1:0;this.lv=[0,1,2,3].includes(m.lv)?m.lv:0;if(m.sc&&typeof m.sc==='object')this.sc=m.sc;this.tm=m.tm&&typeof m.tm==='object'?m.tm:{};if(Number.isFinite(m.l))this.left=m.l;if(first&&Array.isArray(m.pk))pads.forEach((p,i)=>{if(WEAPONS[m.pk[i]]&&WEAPONS[p.k0])p.k=m.pk[i]});const was=this.over;this.over=+m.o||0;if(this.over>0&&!was)this.ui.results();if(m.r!==this.round){this.round=m.r|0;if(!first)this.fresh();this.ui.round?.()}this.roster();for(const f of this.list)this.side(f,this.mode?(this.tm[f.id]===1?1:0):-1)}
  score(id){const s=this.sc[id];return Array.isArray(s)?[s[0]|0,s[1]|0]:[0,0]}
  tally(v,k){if(!this.net.isHost||this.over||this.tut)return;const s=i=>this.sc[i]||(this.sc[i]=[0,0]);s(v)[1]++;if(k&&k!==v)s(k)[0]++;else s(v)[0]--;this.tell(true);const top=this.mode?Math.max(...this.totals()):Math.max(...Object.values(this.sc).map(x=>x[0]));if(top>=GOAL[this.mode])this.finish()}
  totals(){const t=[0,0];for(const f of this.list)if(f.team>=0)t[f.team]+=this.score(f.id)[0];return t}
  // stand a car somewhere, ready to go
  put(f,x,z,yaw){f.b.place(x,z,yaw);f.hp=f.max;f.dead=f.wk=false;f.reset();f.safe=0;f.m.root.visible=true;f.m.hurt(0);f.hk=0;f.m.fade(1)}
  // a parked car to shoot at
  dummy(id,name,car,x,z,yaw,hp){let f=this.f.get(id);if(!f){f=new Fighter(this,id,name,car,{local:true,bot:true,dummy:true});this.f.set(id,f)}this.put(f,x,z,yaw);f.hp=f.max=hp;return f}
  spawn(f){if(this.tut&&f===this.me){this.put(f,...this.tut.home);this.ui.spawned();return}const foes=this.list.filter(g=>g!==f&&!g.dead&&(f.team<0||g.team!==f.team));let best=null,bs=-1e9;for(const s of spawns){let m=90;for(const g of this.list)if(g!==f&&!g.dead){const D=Math.hypot(g.b.p.x-s.x,g.b.p.z-s.z);m=Math.min(m,foes.includes(g)?D:D<9?0:90)}m+=rand(0,26);if(m>bs){bs=m;best=s}}f.b.place(best.x,best.z,best.yaw);f.hp=f.max;f.dead=f.wk=false;f.reset();f.m.root.visible=true;f.m.hurt(0);f.m.fade(1);if(f===this.me)this.ui.spawned()}
  // ---- damage
  // att hits t. k: weapon. dir: which way it shoves
  deal(att,t,dmg,k,dir,push=0){if(t.dead||t.safe>0&&k!=='slag'||this.over)return;if(att&&att!==t&&att.team>=0&&att.team===t.team)return;if(att?.bot&&!t.bot)dmg*=this.D.dmg;if(att?.ambush>0){dmg*=2;att.hide=Math.min(att.hide,.01)}if(att&&att.local&&att!==t){att.sp=Math.min(1,att.sp+dmg*.0028);if(att===this.me)this.ui.hit(dmg,k)}
    if(t.local)return this.hurt(t,dmg,att,k,dir,push);const key=t.id+(att?.id||'')+k,h=this.hq.get(key)||{t:t.id,a:att?.id||'',k,d:0,x:0,y:0,z:0};h.d+=dmg;if(dir){h.x+=dir.x*push;h.y+=dir.y*push;h.z+=dir.z*push}this.hq.set(key,h)}
  hurt(t,dmg,att,k,dir,push){if(t.dead||t.safe>0&&k!=='slag')return;if(this.tut&&t===this.me)return;if(k==='emp'){t.ar*=.5;t.emp=DOWN;t.hide=0;t.ram=0;t.chg=0;t.bash=0;if(t===this.me)this.ui.emp?.()}if(k==='acid'){t.acid=STICK;t.acidBy=att?.id}const soak=k==='stuck'?0:Math.min(t.ar,dmg);t.ar-=soak;t.hp-=dmg-soak;t.last=att?.id||t.last;t.lastT=this.t;if(dir&&push){t.b.v.addScaledVector(dir,push/t.spec.mass);if(push>5000){t.b.w.x+=rand(-1,1)*push/t.spec.mass*.16;t.b.w.z+=rand(-1,1)*push/t.spec.mass*.16}}if(t===this.me)this.ui.hurt(dmg,att);if(t.hp<=0)this.die(t,att||(this.t-t.lastT<8?this.f.get(t.last):null),k)}
  die(t,att,k){if(t.dead)return;this.wreck(t,att,k);this.net.say('k',t.id,att?.id||'',k);this.tally(t.id,att?.id)}
  wreck(t,att,k){t.dead=t.wk=true;if(t.jav)t.jav.free=1;t.wt=this.t;t.hp=0;t.back=t.dummy?1e9:4;t.fl=F.dead;const p=t.b.p;this.boom(p.x,p.y+.5,p.z,1.75,1);for(let i=0;i<4;i++){const w=t.m.wheels[i].a.getWorldPosition(a);for(let j=0;j<3;j++)this.fx.bit(w.x,w.y,w.z,rand(-8,8),rand(6,15),rand(-8,8),{s:rand(.2,.42),col:t.spec.col3||(t.spec.col3=new THREE.Color(t.spec.paint[j%2]).toArray())})}this.jobs.push({t:.22,f:()=>this.boom(p.x+rand(-1.5,1.5),p.y+1,p.z+rand(-1.5,1.5),1)});t.m.root.visible=false;this.ui.feed(att,t,k);if(t===this.me)this.ui.died(att,k)}
  boom(x,y,z,s,big){this.fx.explode(x,y,z,s);this.snd.play(big?'big':'boom',{x,y,z},big?1.5:1.15,1/Math.sqrt(s*.8))}
  // everything within r of a blast. only the browser that caused it deals the damage
  blast(att,x,y,z,r,dmg,k,real){if(!real)return;for(const t of this.list){if(t.dead||t===att||att&&att.team>=0&&t.team===att.team)continue;const m=t.mid;const D=Math.max(0,m.distanceTo(a.set(x,y,z))-t.spec.W);if(D>r)continue;const e=1-D/r;b.copy(m).sub(a).normalize();b.y=Math.abs(b.y)*.4+.55;const soft=k==='emp'?.15:1;this.deal(att,t,dmg*(.35+.65*e),k,b.clone(),t.spec.mass*(3+6*e)*soft)}for(const w of barrels)if(!w.gone&&Math.hypot(w.x-x,w.z-z)<r*.9&&Math.abs(w.y-y)<4)this.jobs.push({t:.12+Math.random()*.15,f:()=>this.barrel(w,att,true)})}
  barrel(w,att,real){if(w.gone)return;w.gone=24;w.m.visible=false;this.boom(w.x,w.y+.7,w.z,1.35);if(real){this.net.say('x',w.i);this.blast(att,w.x,w.y+.7,w.z,8,34,'barrel',true)}}
  // ---- guns. the nearest foe close to the line of fire gets a little help from the gunner
  aim(f,cone,range,out){f.b.fwd(out);let best=null,bs=1e9;const m=f.mid.clone();for(const t of this.list){if(!f.foe(t)||t.hide>0)continue;const p=t.mid,dx=p.x-m.x,dy=p.y-m.y,dz=p.z-m.z,D=Math.hypot(dx,dy,dz);if(D>range)continue;const cs=(dx*out.x+dy*out.y+dz*out.z)/D,an=Math.acos(clamp(cs,-1,1));if(an>cone+1.2/D)continue;const s=an*40+D*.12;if(s<bs&&ray(m.x,m.y+.4,m.z,p.x,p.y+.3,p.z)>=1){bs=s;best=t}}return best}
  // a line against one car's box. How far along, or 2
  box(t,A,B){const s=t.spec;qi.copy(t.b.q).invert();c.copy(A).sub(t.b.p).applyQuaternion(qi);d.copy(B).sub(t.b.p).applyQuaternion(qi).sub(c);let lo=0,hi=1;for(const[p,v,m,M]of[[c.x,d.x,-s.W-.1,s.W+.1],[c.y,d.y,.05,s.roof+.1],[c.z,d.z,s.zR-.1,s.zF+.1]]){if(Math.abs(v)<1e-6){if(p<m||p>M)return 2;continue}let u=(m-p)/v,w=(M-p)/v;if(u>w)[u,w]=[w,u];lo=Math.max(lo,u);hi=Math.min(hi,w)}return lo<=hi?lo:2}
  shoot(f,real){const g=f.gi^=1,hot=f.hot>0,A=f.m.muzzle(g,new V),dir=new V,t=this.aim(f,.15,85,dir);f.m.kick[g]=.12;if(t){dir.copy(t.mid).sub(A);const D=dir.length();dir.addScaledVector(t.b.v,clamp(D/400,0,.2)).normalize()}const s=f.bot?this.D.miss:.013;dir.x+=rand(-s,s);dir.y+=rand(-s,s)*.6;dir.z+=rand(-s,s);dir.normalize();
    const B=A.clone().addScaledVector(dir,95);let u=ray(A.x,A.y,A.z,B.x,B.y,B.z),hit=null;for(const e of this.list)if(e!==f&&!e.dead){const k=this.box(e,A,B);if(k<u){u=k;hit=e}}let br=null;for(const w of barrels)if(!w.gone){const px=w.x-A.x,pz=w.z-A.z,L=px*dir.x+pz*dir.z;if(L>0&&L<95&&Math.hypot(px-dir.x*L,pz-dir.z*L)<w.r&&Math.abs(A.y+dir.y*L-w.y-.6)<.8&&L/95<u){u=L/95;br=w;hit=null}}
    const P=A.clone().addScaledVector(dir,95*Math.min(1,u));this.fx.muzzle(A,dir,hot);if(f.gi||hot)this.fx.tracer(A,P,hot);this.snd.play('gun',A,f===this.me?.42:.5,hot?.8:1.05);if(u<=1){this.fx.hit(P.x,P.y,P.z,-dir.x,.3,-dir.z,hit||br?1:0,hot);if(hit)this.snd.play('tick',P,.5,rand(.7,1.3))}
    if(real){if(hit)this.deal(f,hit,hot?2.7:.95,'gun',dir,hot?900:120);if(br&&(br.hp=(br.hp??5)-(hot?5:1))<=0){br.hp=5;this.barrel(br,f,true)}}}
  // ---- the rest of the arsenal
  launch(f,t,p,dir,real){const m=new THREE.Mesh(this.mg,this.art.metal);m.castShadow=true;this.scene.add(m);this.shots.push({f,t,p:p.clone(),v:dir.clone().multiplyScalar(26),d:dir.clone(),l:4.2,real,m,tr:0,lost:0,s:26});this.snd.play('whoosh',p,.9);this.fx.starburst(p.x,p.y,p.z,1.2,.08,'#ffb060',4);for(let i=0;i<5;i++)this.fx.puff(p.x,p.y,p.z,{v:a.copy(dir).multiplyScalar(-rand(3,8)),r:.16,grow:3.4,life:.6,heat:i<2?.8:0,col:[.5,.44,.46]})}
  // a ball of lightning. It bends toward its target a little and bursts on the first thing it meets
  orb(f,t,p,dir,real){const m=new THREE.Mesh(this.orbG,new THREE.MeshBasicMaterial({color:new THREE.Color('#bfeaff').multiplyScalar(5)}));this.scene.add(m);this.shots.push({k:'emp',f,t,p:p.clone(),d:dir.clone(),l:2.4,real,m,tr:0,lost:0,s:52});this.snd.play('zap',p,.8,1.3)}
  // ---- the javelin: straight up, over the top, then its owner flies it down
  javUp(f){const p=f.b.p.clone();p.y+=f.spec.roof+.6;const m=new THREE.Mesh(this.jg,this.art.metal);m.castShadow=true;m.scale.setScalar(1.5);this.scene.add(m);const j={f,p,yaw:f.b.yaw,pit:Math.PI/2,t:0,l:10.5,m,x:0,y:0,d:new V(0,1,0),s:16,free:0};this.javs.push(j);f.jav=j;this.fx.lift(p.x,p.y,p.z);this.snd.play('lift',p,1.5);this.net.say('jl',f.id)}
  javFly(dt){for(let i=this.javs.length-1;i>=0;i--){const j=this.javs[i],f=j.f;j.t+=dt;j.l-=dt;
      if(j.t<.95){j.s=Math.min(52,j.s+62*dt);if(f.b)j.yaw=f.dead?j.yaw:f.b.yaw}
      else if(j.t<1.5){j.pit=lerp(j.pit,-.42,1-Math.exp(-7*dt));j.s=lerp(j.s,34,1-Math.exp(-4*dt))}
      else{j.s=lerp(j.s,j.p.y>18?36:42,1-Math.exp(-2*dt));let t=null,bs=f.bot?2.2:.42;j.d.set(Math.sin(j.yaw)*Math.cos(j.pit),Math.sin(j.pit),Math.cos(j.yaw)*Math.cos(j.pit));if(!j.free)for(const e of this.list)if(f.foe(e)&&e.hide<=0){b.copy(e.mid).sub(j.p);const an=j.d.angleTo(b.normalize());if(an<bs){bs=an;t=e}}j.t_=t;
        const own=f.bot?0:1;j.yaw+=-j.x*2.1*own*dt;j.pit=clamp(j.pit+j.y*1.7*own*dt,-1.45,.4);
        // it leans toward whoever is nearly in front of it. A bot's javelin does all of its steering this way, and not very well
        if(t){b.copy(t.mid).addScaledVector(t.b.v,.15).sub(j.p);const wy=wrap(Math.atan2(b.x,b.z)-j.yaw),wp=Math.atan2(b.y,Math.hypot(b.x,b.z))-j.pit,k=(f.bot?.5+.25*this.lv:.75)*dt;j.yaw+=clamp(wy,-k,k);j.pit+=clamp(wp,-k,k)}
        if(j.free)j.pit=Math.max(-1.4,j.pit-1.2*dt);if(j.p.y>46)j.pit=Math.min(j.pit,-.1)}
      j.d.set(Math.sin(j.yaw)*Math.cos(j.pit),Math.sin(j.pit),Math.cos(j.yaw)*Math.cos(j.pit)).normalize();const A=j.p.clone();j.p.addScaledVector(j.d,j.s*dt);const B=j.p.clone().addScaledVector(j.d,.9);
      const e=edge(j.p.x,j.p.z);if(e>EDGE-3&&j.p.y>13)inside(j.p,3)
      let u=j.t<1.2&&j.p.y>14||e>EDGE-3.5&&j.p.y>13?2:ray(A.x,A.y,A.z,B.x,B.y,B.z);if(j.t<.5)u=2;for(const t of this.list)if(t!==f&&!t.dead&&!(f.team>=0&&t.team===f.team)){const k=this.box(t,A,B);if(k<u)u=k}
      j.m.position.copy(j.p);j.m.quaternion.setFromUnitVectors(a.set(0,0,1),j.d);j.tr=(j.tr||0)+j.s*dt;while(j.tr>.7){j.tr-=.7;this.fx.jet(j.p,j.d)}
      if(u<=1||j.l<=0||j.stop){const P=u<=1?A.lerp(B,u):A;this.javs.splice(i,1);this.scene.remove(j.m);if(f.jav===j){f.jav=null;f.cool=.7;f.let=1}this.javHit(P);this.net.say('jx',f.id,P.x,P.y,P.z);this.blast(f,P.x,P.y,P.z,10,125,'jav',true);if(f===this.me)this.ui.javDone(P,j.d.clone())}}}
  javHit(P){this.boom(P.x,P.y+.3,P.z,2.1,1);this.fx.ring(P.x,P.y+.2,P.z,16,.5,'#ff9ae0',2)}
  // javelins other people are flying
  javSee(dt){const seen=new Set;for(const p of this.net.peers.values()){const J=p.d.j;if(!Array.isArray(J))continue;for(const x of J.slice(0,8)){if(!Array.isArray(x)||x.length!==7||!x.slice(1).every(Number.isFinite))continue;const f=this.f.get(x[0]);if(!f||f.peer!==p)continue;seen.add(x[0]);let m=this.rj.get(x[0]);const P=a.set(x[1],x[2],x[3]);if(!m){m=new THREE.Mesh(this.jg,this.art.metal);m.scale.setScalar(1.5);m.castShadow=true;m.position.copy(P);this.scene.add(m);this.rj.set(x[0],m)}const D=new V(x[4],x[5],x[6]).normalize();if(m.at!==J){m.at=J;m.to=P.clone()}m.to.addScaledVector(D,36*dt);m.position.lerp(m.to,1-Math.exp(-14*dt));m.quaternion.setFromUnitVectors(a.set(0,0,1),D);m.d=D;m.tr=(m.tr||0)+36*dt;while(m.tr>.7){m.tr-=.7;this.fx.jet(m.position,D)}}}for(const[k,m]of this.rj)if(!seen.has(k)){this.scene.remove(m);this.rj.delete(k)}}
  mine(f,id,p,real){const m=new THREE.Mesh(this.art.geos.mine,this.art.metal);m.position.copy(p);m.position.y+=.14;m.castShadow=true;this.scene.add(m);this.mines.set(id,{id,f,p:p.clone(),m,arm:.9,l:45,real});this.snd.play('clang',p,.5,1.5)}
  pop(id,real){const m=this.mines.get(id);if(!m)return;this.mines.delete(id);this.scene.remove(m.m);this.boom(m.p.x,m.p.y+.3,m.p.z,1.15);if(real){this.net.say('q',id);this.blast(m.f,m.p.x,m.p.y,m.p.z,6.5,30,'mine',true)}}
  railgun(f,A,B,real){this.fx.rail(A,B);this.snd.play('rail',A,1.2);if(real)for(const t of this.list)if(f.foe(t)&&this.box(t,A,B)<=1){const D=b.copy(B).sub(A).normalize().clone();D.y+=.35;this.deal(f,t,46,'rail',D,t.spec.mass*7);const p=t.mid;this.fx.explode(p.x,p.y,p.z,.6)}}
  use(f){const k=f.sel;if(f.jav)return;if(f.emp>0){if(f===this.me&&!this.dry){this.dry=1;this.snd.play('empty',null,.8)}return}if(f.cool>0||!(f.am[k]>0)){if(f===this.me&&f.cool<=0&&!this.dry){this.dry=1;this.snd.play('empty',null,.6)}return}
    if(k==='seek'){f.am.seek--;f.cool=.45;const dir=new V,t=this.aim(f,.5,120,dir),p=f.m.muzzle(f.am.seek&1,new V);p.y+=.35;dir.y+=.06;dir.normalize();this.launch(f,t,p,dir,true);this.net.say('m',f.id,t?.id||'',...p.toArray(),...dir.toArray().map(v=>v))}
    else if(k==='ammo'){f.am.ammo--;f.cool=.5;f.hot=8;this.snd.play('clang',f.b.p,.7,.8)}
    else if(k==='rail'){f.am.rail--;f.cool=1.5;f.chg=.65;this.snd.play('charge',f.b.p,.7);this.net.say('c',f.id)}
    else if(k==='mine'){f.am.mine--;f.cool=.45;f.b.fwd(a);const p=f.b.p.clone().addScaledVector(a,f.spec.zR-.8);p.y=ground(p.x,p.z,p.y+.8);const id=f.id+(mk++%99);this.mine(f,id,p,true);this.net.say('n',f.id,id,...p.toArray())}
    else if(k==='emp'){f.am.emp--;f.cool=.9;const dir=new V,t=this.aim(f,.32,90,dir),p=f.m.muzzle(0,new V).lerp(f.m.muzzle(1,new V),.5);if(t)dir.copy(t.mid).sub(p).normalize();this.orb(f,t,p,dir,true);this.net.say('o',f.id,t?.id||'',...p.toArray(),...dir.toArray())}
    else if(k==='jav'){f.am.jav--;f.cool=1;this.javUp(f)}
    else if(k==='bash'){f.am.bash--;f.cool=.6;f.bash=BASH;f.tb=1;f.hitB.clear();this.snd.play('clang',f.b.p,1.1,.55);this.snd.play('crash',f.b.p,.5,1.5)}
    if(f.am[k]<=0&&!SPRAY[k]){const n=WK.find(w=>f.am[w]>0);if(n&&f.bot)f.sel=n}}
  cycle(f,n){let i=WK.indexOf(f.sel);for(let k=0;k<WK.length;k++){i=(i+n+WK.length)%WK.length;if(f.am[WK[i]]>0){f.sel=WK[i];return}}}
  special(f){if(f.sp<1||f.dead||f.jav)return;if(f.emp>0){if(f===this.me)this.snd.play('empty',null,.8);return}f.sp=0;const k=f.car;let x=0,z=0;if(k==='bulwark'){const v=new V,t=this.aim(f,.6,110,v);const p=t?t.b.p.clone().addScaledVector(t.b.v,.8):f.b.p.clone().addScaledVector(f.b.fwd(v),32);x=p.x;z=p.z}this.net.say('u',f.id,x,z);this.act(f,x,z,true)}
  act(f,x,z,real){const p=f.b.p;if(f.car==='veil'){f.hide=6;f.ambush=6;this.snd.play('hide',p,1);for(let i=0;i<16;i++)this.fx.puff(p.x+rand(-1,1),p.y+rand(.2,1.2),p.z+rand(-1.6,1.6),{v:a.set(rand(-4,4),rand(0,2),rand(-4,4)),r:.4,grow:2.4,life:rand(.5,1),col:[.20,.14,.34]});this.fx.ring(p.x,p.y,p.z,6,.4,'#9b7bff')}
    if(f.car==='ripsaw'){f.ram=2;f.rammed=new Set;this.snd.play('whoosh',p,1.4,.7);this.fx.ring(p.x,p.y,p.z,5,.35)}
    if(f.car==='bulwark'){const seed=x*13.7+z*7.1;for(let i=0;i<6;i++){const A=i*2.4+seed,r=i?2+((i*37+Math.abs(seed)*3)%4.5):0,X=x+Math.cos(A)*r,Z=z+Math.sin(A)*r;this.jobs.push({t:i*.16,f:()=>{const m=f.mid;this.fx.starburst(m.x,m.y+1.6,m.z,1.8,.08);this.snd.play('pop',m,.8,1.3);for(let j=0;j<4;j++)this.fx.puff(m.x,m.y+1.6,m.z,{v:a.set(rand(-1,1),rand(7,12),rand(-1,1)),r:.2,grow:3,life:.7,heat:j?0:.9,col:[.45,.4,.4]})}});this.jobs.push({t:.75+i*.24,s:{x:X,z:Z,d:.75},f:()=>{const y=ground(X,Z,30);this.boom(X,y+.4,Z,1.25);this.blast(f,X,y,Z,7,19,'artillery',real)}})}this.fx.ring(x,ground(x,z,9),z,8,1.6,'#ff5a3a',1.6)}
    if(f.car==='oldmisery'){this.fx.scream(p.x,p.y+.8,p.z,22);this.snd.play('scream',p,1.7);if(real)this.blast(f,p.x,p.y,p.z,22,38,'scream',true)}}
  take(p,f,next){const k=p.k;if(WEAPONS[k]&&WEAPONS[next])p.k=next;p.back=k==='heal'?16:k==='armor'?22:k==='rail'?26:14;if(f.local){if(k==='heal')f.hp=Math.min(f.max,f.hp+f.max*.4);else if(k==='armor')f.ar=ARMOR;else if(k==='turbo')f.tb=1;else{const w=WEAPONS[k],none=!(f.am[f.sel]>0);f.am[k]=Math.min(w.max,f.am[k]+w.give);if(none)f.sel=k}}this.snd.play(k==='heal'||k==='armor'?'heal':'get',p,.8);this.fx.ring(p.x,p.y,p.z,3.4,.35,this.art.KIND[k]);for(let i=0;i<14;i++)this.fx.spark(p.x,p.y+1.2,p.z,rand(-6,6),rand(2,9),rand(-6,6),{life:.5,w:.03,col:new THREE.Color(this.art.KIND[k]).multiplyScalar(5).toArray()});if(f===this.me)this.ui.got(k)}
  // ---- what other browsers tell us
  hear(e,p){const[k,...x]=e,own=id=>{const f=this.f.get(id);return f&&f.peer===p?f:null},N=(...v)=>v.every(Number.isFinite);
    if(k==='h'){for(const h of(Array.isArray(x[0])?x[0]:[]).slice(0,12)){const t=this.f.get(h[0]),s=this.f.get(h[1]);if(t?.local&&!t.dead&&N(h[3],h[4],h[5],h[6])){const P=Math.hypot(h[4],h[5],h[6]);this.hurt(t,clamp(h[3],0,110),s,String(h[2]).slice(0,9),P?new V(h[4],h[5],h[6]).divideScalar(P):null,Math.min(P,t.spec.mass*14))}}}
    else if(k==='k'){const t=own(x[0]);if(t&&!t.wk){this.wreck(t,this.f.get(x[1]),String(x[2]).slice(0,9));this.tally(t.id,this.f.has(x[1])?x[1]:null)}}
    else if(k==='m'){const f=own(x[0]);if(f&&N(...x.slice(2,8)))this.launch(f,this.f.get(x[1])||null,new V(x[2],x[3],x[4]),new V(x[5],x[6],x[7]).normalize(),false)}
    else if(k==='n'){const f=own(x[0]);if(f&&N(x[2],x[3],x[4])&&this.mines.size<120)this.mine(f,String(x[1]),new V(x[2],x[3],x[4]),false)}
    else if(k==='q'){if(this.mines.get(x[0])?.f.peer===p)this.pop(x[0],false)}
    else if(k==='x'){const w=barrels[x[0]];if(w)this.barrel(w,null,false)}
    else if(k==='g'){const w=pads[x[0]],f=own(x[1]);if(w&&f)this.take(w,f,x[2])}
    else if(k==='sl'){if(N(...x)){this.fx.slam(x[0],x[1],x[2],new V(x[3],0,x[4]));this.snd.play('big',new V(x[0],x[1],x[2]),1.1,1.5)}}
    else if(k==='c'){const f=own(x[0]);if(f)this.snd.play('charge',f.b.p,.7)}
    else if(k==='r'){const f=own(x[0]);if(f&&N(...x.slice(1,7)))this.railgun(f,new V(x[1],x[2],x[3]),new V(x[4],x[5],x[6]),false)}
    else if(k==='o'){const f=own(x[0]);if(f&&N(...x.slice(2,8)))this.orb(f,this.f.get(x[1])||null,new V(x[2],x[3],x[4]),new V(x[5],x[6],x[7]).normalize(),false)}
    else if(k==='jl'){const f=own(x[0]);if(f){const q=f.b.p;this.fx.lift(q.x,q.y+f.spec.roof,q.z);this.snd.play('lift',q,1.5)}}
    else if(k==='jx'){if(own(x[0])&&N(x[1],x[2],x[3]))this.javHit(new V(x[1],x[2],x[3]))}
    else if(k==='u'){const f=own(x[0]);if(f&&N(x[1],x[2]))this.act(f,x[1],x[2],false)}}
  // ---- a moment of the game
  step(dt){this.t+=dt;const n=this.net,host=n.isHost;if(!this.me)return;if(!host)this.hearHost();else this.synced=false;
    if(this.over>0){if((this.over-=dt)<=0&&host)this.begin()}else if(this.tut);else if(host){this.left-=dt;if(this.left<=0)this.finish()}else this.left=Math.max(0,this.left-dt);
    for(const p of[...pads,...tutPads])if(p.back)p.back=Math.max(0,p.back-dt);for(const w of barrels)if(w.gone){w.gone-=dt;if(w.gone<=0){w.gone=0;w.hp=5;w.m.visible=true}}
    for(let i=0;i<this.jobs.length;i++){const j=this.jobs[i];if(j.s&&j.t<j.s.d&&j.t>0){const y=ground(j.s.x,j.s.z,30)+j.t*62;this.fx.spark(j.s.x+j.t*9,y,j.s.z,-9,-62,0,{life:.05,w:.09,len:.05,g:0,col:[8,3,.8],max:3})}if((j.t-=dt)<=0){this.jobs.splice(i--,1);j.f()}}
    const L=this.list;for(const f of L)if(f.local&&f.bot)f.dummy?f.b.ctl.hand=1:this.think(f,dt);
    for(const f of L)this.live(f,dt);
    for(let i=0;i<L.length;i++)for(let j=i+1;j<L.length;j++){const A=L[i],B=L[j];if(A.dead||B.dead||!A.local&&!B.local)continue;const x=A.local?A:B,y=x===A?B:A;if(x.b.pos.distanceToSquared(y.b.pos)>49)continue;const va=x.b.v.clone(),vb=y.b.v.clone(),dv=bump(x.b,y.b,!y.local);if(dv>3)this.clash(x,y,dv,va,vb)}
    this.fly(dt);this.javFly(dt);if(n.room||this.rj.size)this.javSee(dt);
    if(n.room){if(this.hq.size&&this.t-(this.ht||0)>.07){this.ht=this.t;n.say('h',[...this.hq.values()].slice(0,12).map(h=>[h.t,h.a,h.k,Math.round(h.d*10)/10,Math.round(h.x),Math.round(h.y),Math.round(h.z)]));this.hq.clear()}n.flush();if(this.t-(this.st||0)>.05){this.st=this.t;n.put({s:[Math.round(performance.now()),...L.filter(f=>f.local).map(f=>[f.id,...packCar(f.b,f.hp,f.fl,WK.indexOf(f.sel),f.ar)])]});const J=this.javs.length?this.javs.map(j=>[j.f.id,...j.p.toArray().map(v=>Math.round(v*100)/100),...j.d.toArray().map(v=>Math.round(v*1000)/1000)]):null;if(J||this.hadJ)n.put({j:J});this.hadJ=!!J}this.tell()}else this.hq.clear()}
  clash(x,y,dv,va,vb){const p=x.b.p.clone().lerp(y.b.p,.5);p.y+=.7;this.fx.hit(p.x,p.y,p.z,rand(-1,1),1,rand(-1,1),1);for(let i=0;i<Math.min(16,dv);i++)this.fx.spark(p.x,p.y,p.z,rand(-9,9),rand(1,8),rand(-9,9),{life:.5});this.fx.jolt(p.x,p.y,p.z,Math.min(.5,dv*.02));this.snd.play('crash',p,Math.min(1.3,dv/14));
    const dir=y.b.p.clone().sub(x.b.p).setY(0).normalize(),ax=va.dot(dir),bx=-vb.dot(dir);
    for(const[s,t,v,u,g]of[[x,y,ax,bx,1],[y,x,bx,ax,-1]]){if(!s.local||!s.foe(t))continue;const D=dir.clone().multiplyScalar(g);if(s.ram>0&&!s.rammed?.has(t.id)){s.rammed?.add(t.id);D.y=.7;this.deal(s,t,48,'ram',D,t.spec.mass*13);this.boom(p.x,p.y,p.z,1)}else if(s.bash>0&&s.b.turbo&&v>4&&!(s.hitB.get(t.id)>this.t)){s.hitB.set(t.id,this.t+1.1);const e=clamp(v/26,.55,1.2);D.y=1.05;this.deal(s,t,52*e,'bash',D,t.spec.mass*12.5*e);this.fx.slam(p.x,p.y,p.z,dir.clone().multiplyScalar(g));this.snd.play('big',p,1.1,1.5);this.snd.play('crash',p,1.4,.7);this.net.say('sl',p.x,p.y,p.z,dir.x*g,dir.z*g)}
      else if(v>9&&v>u)this.deal(s,t,(v-7)*.55*clamp(Math.sqrt(s.spec.mass/t.spec.mass),.6,1.7),'ram',D,0)}}
  live(f,dt){const b_=f.b,me=f===this.me;
    if(f.local){if(f.dead){f.back-=dt;f.fl=F.dead;if(f.back<=0&&!this.over)this.spawn(f);return}
      const w=f.want,k=b_.ctl;if(this.over){k.throttle=0;k.brake=0;k.hand=1;w.gun=w.fire=w.turbo=0}
      if(f.jav){k.throttle=0;k.brake=0;k.steer=0;k.hand=Math.abs(b_.vf)>1?0:1;w.gun=w.turbo=w.sp=0;if(!w.fire)f.jav.arm=1;else if(f.jav.arm&&f.jav.t>1.5&&!f.bot)f.jav.stop=1;w.fire=0}
      if(!w.fire)f.let=0;else if(f.let)w.fire=0; // B has to come up after a javelin before it fires again
      const tb=w.turbo&&f.tb>0&&k.throttle>.2;f.tb=clamp(f.tb-(tb?dt*.30:-dt*.055),0,1);if(f.tb<=0)w.turbo=0;b_.turbo=tb||f.ram>0;if(f.ram>0){k.throttle=1;k.brake=0;b_.v.addScaledVector(b_.fwd(a),26*dt)}
      b_.run(dt);
      for(const e of b_.events){if(e.type==='pole'&&e.o?.b){this.barrel(e.o.b,f,true);this.deal(null,f,8,'barrel')}else if(e.dv>5&&e.type!=='car'){this.fx.jolt(e.p.x,e.p.y,e.p.z,Math.min(.45,e.dv*.018));this.snd.play('crash',e.p,Math.min(1,e.dv/18),e.type==='ground'?.7:1);if(e.type!=='ground')for(let i=0;i<Math.min(18,e.dv);i++)this.fx.spark(e.p.x,e.p.y,e.p.z,rand(-7,7)+b_.v.x*.4,rand(1,7),rand(-7,7)+b_.v.z*.4,{life:.5});else for(let i=0;i<5;i++)this.fx.dust(e.p.x,e.p.y+.1,e.p.z,b_.v,2)}}b_.events.length=0;
      f.safe-=dt;f.cool-=dt;f.hot-=dt;f.hide-=dt;f.ambush=f.hide>0?1:f.ambush>0?f.ambush-dt*12:0;f.ram-=dt;f.emp-=dt;f.bash-=dt;f.acid-=dt;if(f.acid>0){f.at-=dt;if(f.at<=0){f.at=.25;this.hurt(f,2.2,this.f.get(f.acidBy)||null,'burn');if(f.dead)return}}f.sp=f.emp>0?f.sp:Math.min(1,f.sp+dt/24);
      const r=Math.hypot(b_.p.x,b_.p.z);if(r<SLAG+1&&b_.p.y<-5.4){f.burn-=dt;if(f.burn<=0){f.burn=.25;this.hurt(f,4,null,'slag')}}
      // guns run hot rather than dry
      let gun=w.gun&&!f.jam;f.heat=clamp(f.heat+(gun?dt*.19:-dt*.42),0,1);if(f.heat>=1){f.jam=true;if(me)this.snd.play('clang',null,.4,.6)}if(f.heat<.25)f.jam=false;
      const ac=w.fire&&f.sel==='acid'&&f.am.acid>0&&f.emp<=0;if(ac){f.am.acid=Math.max(0,f.am.acid-dt);f.ft=(f.ft||0)-dt;if(f.ft<=0){f.ft=.1;const A=f.mid,D=b_.fwd(new V);for(const t of this.list)if(f.foe(t)){const v=t.mid.sub(A),L=v.length();if(L<18&&v.dot(D)/L>.91&&clear(f.b.p,t.b.p))this.deal(f,t,1.5,'acid')}}}
      const fl=w.fire&&f.sel==='fire'&&f.am.fire>0&&f.emp<=0;if(fl){f.am.fire=Math.max(0,f.am.fire-dt);f.ft=(f.ft||0)-dt;if(f.ft<=0){f.ft=.1;const A=f.mid,D=b_.fwd(new V);for(const t of this.list)if(f.foe(t)){const v=t.mid.sub(A),L=v.length();if(L<15&&v.dot(D)/L>.90&&clear(f.b.p,t.b.p))this.deal(f,t,3.1,'fire')}for(const u of barrels)if(!u.gone&&Math.hypot(u.x-A.x,u.z-A.z)<13&&((u.x-A.x)*D.x+(u.z-A.z)*D.z)/Math.hypot(u.x-A.x,u.z-A.z)>.93)this.barrel(u,f,true)}}else if(w.fire&&!SPRAY[f.sel]||w.fire&&f.emp>0)this.use(f);if(!w.fire&&me)this.dry=0;
      if(f.chg>0){f.chg-=dt;if(f.chg<=0){const D=new V,t=this.aim(f,.09,160,D),A=f.m.muzzle(0,new V).lerp(f.m.muzzle(1,new V),.5);A.y+=.2;if(t)D.copy(t.mid).sub(A).normalize();const B=A.clone().addScaledVector(D,170),u=ray(A.x,A.y,A.z,B.x,B.y,B.z);B.copy(A).addScaledVector(D,170*Math.min(1,u));this.railgun(f,A,B,true);b_.v.addScaledVector(D,-4);this.net.say('r',f.id,...A.toArray(),...B.toArray())}}
      if(w.sp){w.sp=0;this.special(f)}
      if(!this.over)for(const p of this.tut?tutPads:pads)if(!p.back&&Math.abs(p.y-b_.p.y)<2&&Math.hypot(p.x-b_.p.x,p.z-b_.p.z)<2.7){if(p.k==='heal'&&f.hp>=f.max||p.k==='armor'&&f.ar>=ARMOR||p.k==='turbo'&&f.tb>.98)continue;const nx=WEAPONS[p.k]&&!this.tut?pick(MIX.filter(w=>w!==p.k)):'';this.take(p,f,nx);this.net.say('g',p.i,f.id,nx)}
      f.fl=(gun?F.gun:0)|(fl?F.flame:0)|(b_.turbo?F.turbo:0)|(f.hide>0?F.hide:0)|(f.ram>0?F.ram:0)|(k.hand>.5?F.hand:0)|(f.hot>0?F.hot:0)|(f.chg>0?F.charge:0)|(f.safe>0?F.new:0)|(f.bash>0?F.bash:0)|(ac?F.acid:0)|(f.emp>0?F.emp:0)|(f.acid>0?F.goo:0);
    }else{const s=f.peer&&this.net.sample(f.peer,f.id);if(!s){f.m.root.visible=false;return}f.fl=s[12]|0;f.hp=clamp(s[11],0,f.max);f.ar=clamp(s[14],0,ARMOR);if(f.fl&F.dead){f.dead=true;f.m.root.visible=false;return}if(f.dead&&this.t-(f.wt||-9)<.5)return;if(f.dead){f.dead=f.wk=false;f.m.root.visible=true;f.m.hurt(0)}b_.ctl.hand=f.fl&F.hand?1:0;b_.follow(s,dt);f.hide=f.fl&F.hide?1:0;f.ram=f.fl&F.ram?1:0;f.hot=f.fl&F.hot?1:0;f.emp=f.fl&F.emp?1:0;f.bash=f.fl&F.bash?1:0;f.safe=f.fl&F.new?1:0}
    // ---- what everyone sees
    const g=f.fl&F.gun;f.m.pose(b_,dt,g);f.m.root.updateMatrixWorld(true);f.m.fade(f.hide>0?(me||f.team>=0&&f.team===this.me.team?.22:.035):1);if(!f.hideSeen&&f.hide>0)f.hideSeen=1;
    if(g){f.gt-=dt;while(f.gt<=0){f.gt+=.055;this.shoot(f,f.local)}}else f.gt=0;
    const hpk=1-f.hp/f.max;if(Math.abs(hpk-(f.hk||0))>.03||hpk===0&&f.hk){f.hk=hpk;f.m.hurt(hpk*.85)}
    if(f.fl&F.flame){b_.fwd(a);const p=f.m.muzzle(0,new V).lerp(f.m.muzzle(1,new V),.5);f.fr=(f.fr||0)+dt*48;while(f.fr>1){f.fr--;this.fx.flame(p,a.clone(),b_.v)}}
    if(f.fl&F.acid){b_.fwd(a);const p=f.m.muzzle(0,new V).lerp(f.m.muzzle(1,new V),.5);f.fr=(f.fr||0)+dt*42;while(f.fr>1){f.fr--;this.fx.acid(p,a.clone(),b_.v)}}
    f.bk=clamp((f.bk||0)+(f.bash>0?dt*7:-dt*5),0,1);f.m.ram(f.bk,f.fl&F.turbo);if(f.hide<=0){if(f.fl&F.emp)this.fx.fried(f.m.tilt,f.spec,dt);if(f.fl&F.goo)this.fx.goo(f.m.tilt,f.spec,dt)}
    if(f.fl&F.charge)this.fx.charge(f.m.muzzle(0,new V).lerp(f.m.muzzle(1,new V),.5),.5);
    if((b_.turbo||f.fl&(F.turbo|F.ram))&&f.hide<=0){b_.fwd(a);for(const s of[-1,1]){const p=f.m.tilt.localToWorld(c.set(s*.42,.42,f.spec.zR-.1));if(Math.random()<dt*42)this.fx.puff(p.x,p.y,p.z,{v:b.copy(a).multiplyScalar(-7).add(b_.v),r:f.ram>0?.26:.15,grow:2.1,life:.26,heat:1.2,cool:4.5,rise:.6,col:[.2,.2,.4]});if(Math.random()<dt*30)this.fx.spark(p.x,p.y,p.z,b_.v.x-a.x*16+rand(-2,2),rand(0,3),b_.v.z-a.z*16+rand(-2,2),{life:.35,w:.03})}}
    if(hpk>.45&&f.hide<=0&&Math.random()<dt*(5+16*hpk)){const p=f.m.tilt.localToWorld(c.set(rand(-.3,.3),f.spec.mg[1]-.1,f.spec.zF-.7));this.fx.wound(p.x,p.y,p.z,b_.v,hpk)}
    const sp=b_.v.length(),sl=b_.side;if(b_.on&&(sl>3.4||(b_.ctl.hand>.5&&sp>5))){f.sk=(f.sk||0)+sp*dt;if(f.sk>.55){f.sk=0;for(const i of[2,3]){const w=f.m.wheels[i].a.getWorldPosition(c),yw=Math.atan2(b_.v.x,b_.v.z);this.fx.mark(0,w.x,w.z,b_.p.y,.26,.75,yw,.9);if(Math.random()<.4)this.fx.dust(w.x,b_.p.y+.15,w.z,b_.v,1.3)}}}
    if(f.safe>0)f.m.root.visible=f.local&&me?true:Math.sin(this.t*30)>-.4;else f.m.root.visible=true}
  fly(dt){
    for(let i=this.shots.length-1;i>=0;i--){const s=this.shots[i],E=s.k==='emp';s.l-=dt;if(!E)s.s=Math.min(58,s.s+46*dt);const t=s.t;
      if(t&&!t.dead){const m=t.mid;b.copy(m).sub(s.p);const D=b.length();b.divideScalar(D||1);const seen=t.hide<=0&&ray(s.p.x,s.p.y,s.p.z,m.x,m.y,m.z)>=1;s.lost=seen?Math.max(0,s.lost-dt*2):s.lost+dt;if(s.lost>.5)s.t=null;
        // a hard slide shakes them off
        const turn=(E?1.3:seen?2.5:.4)*(t.b.side>5?.28:1)*dt,an=s.d.angleTo(b);if(an>1e-3)s.d.lerp(b,Math.min(1,turn/an)).normalize()}
      const A=s.p.clone();s.p.addScaledVector(s.d,s.s*dt);const g=ground(s.p.x,s.p.z,s.p.y+.6);if(s.p.y<g+.45&&s.l<4)s.p.y=lerp(s.p.y,g+.5,.3),s.d.y=Math.max(s.d.y,.02);
      let u=ray(A.x,A.y,A.z,s.p.x,s.p.y,s.p.z);for(const e of this.list)if(e!==s.f&&!e.dead&&!(s.f.team>=0&&e.team===s.f.team)){const B=s.p.clone().addScaledVector(s.d,.6),k=this.box(e,A,B);if(k<=1)u=Math.min(u,k)}
      s.m.position.copy(s.p);s.m.quaternion.setFromUnitVectors(a.set(0,0,1),s.d);if(E){s.m.scale.setScalar(rand(.8,1.3));this.fx.orb(s.p,s.d,dt)}else s.m.rotateZ(this.t*7);if(!E)s.tr+=s.s*dt;while(s.tr>.8){s.tr-=.8;this.fx.trail(s.p.x-s.d.x*(.5+s.tr),s.p.y-s.d.y*.5,s.p.z-s.d.z*(.5+s.tr),s.d,1.15)}if(!E&&Math.random()<.6)this.fx.spark(s.p.x-s.d.x*.6,s.p.y,s.p.z-s.d.z*.6,-s.d.x*9+rand(-2,2),rand(-1,2),-s.d.z*9+rand(-2,2),{life:.3,w:.03});
      if(u<=1||s.l<=0){const P=A.lerp(s.p,Math.min(1,u));this.scene.remove(s.m);this.shots.splice(i,1);if(E){this.fx.emp(P.x,P.y,P.z);this.snd.play('zap',P,1.5,.8);this.snd.play('pop',P,.8,.7);this.blast(s.f,P.x,P.y,P.z,4.5,14,'emp',s.real);continue}this.boom(P.x,P.y,P.z,1);this.blast(s.f,P.x,P.y,P.z,5,21,'seek',s.real)}}
    for(const m of[...this.mines.values()]){m.l-=dt;m.arm-=dt;if(m.l<=0&&m.real){this.pop(m.id,true);continue}if(m.l<-5){this.scene.remove(m.m);this.mines.delete(m.id);continue}if(m.arm<0&&Math.random()<dt*6)this.fx.spark(m.p.x,m.p.y+.4,m.p.z,0,2.2,0,{life:.3,w:.03,g:0,col:[4,7,1]});if(m.real&&m.arm<0)for(const t of this.list)if(m.f.foe(t)&&t.safe<=0&&t.b.p.distanceTo(m.p)<3.2){this.pop(m.id,true);break}}}
  // ---- bots: find someone, drive at them, break off, stock up, and now and then show off
  think(f,dt){if(f.dead)return;const B=f.b,k=B.ctl,w=f.want,A=f.ai||(f.ai={t:0,m:'hunt',p:null,i:0,stuck:0,rev:0,nerve:rand(.3,1)}),p=B.p;A.t-=dt;A.re=(A.re||0)-dt;
    const alive=t=>t&&this.f.get(t.id)===t&&f.foe(t)&&t.hide<=0;
    if(!alive(A.foe)||A.re<=0){A.re=rand(2,4);let s=1e9;A.foe=null;for(const t of this.list)if(f.foe(t)&&t.hide<=0){const D=t.b.p.distanceTo(p)*(.7+.6*(t.hp/t.max))*(this.f.get(f.last)===t?.6:1)*(t.bot?1:this.D.shy)*rand(.8,1.25);if(D<s){s=D;A.foe=t}}}
    const arms=WK.reduce((s,x)=>s+(f.am[x]>0?1:0),0);
    if(A.t<=0){A.t=rand(1.1,1.9);let goal=null;if(A.m!=='stunt'||A.i>=(A.p?.length||0)){A.m='hunt';if(f.hp<f.max*.38)A.m='heal';else if(!arms&&Math.random()<.75)A.m='arm';else if(Math.random()<.04)A.m='stunt'}
      if(A.m==='stunt'){if(!A.st){A.st=1;A.p=pick(stunts).slice();A.p=[...route(p.x,p.z,...A.p[0]),...A.p];A.i=1;A.t=22}else{A.st=0;A.m='hunt'}}
      if(A.m==='heal'||A.m==='arm'){let s=1e9;for(const x of pads)if(!x.back&&x.y<1.6&&(A.m==='heal'?x.k==='heal':x.k!=='heal'&&x.k!=='turbo')){const D=Math.hypot(x.x-p.x,x.z-p.z)*rand(.85,1.2);if(D<s){s=D;goal=[x.x,x.z]}}}
      if(A.m==='hunt'&&A.foe){const t=A.foe.b;goal=[t.p.x+t.v.x*.5,t.p.z+t.v.z*.5]}
      if(goal){A.p=route(p.x,p.z,...goal);A.p.push(goal);A.i=1}}
    const P=A.p||[[0,40]];while(A.i<P.length-1&&Math.hypot(P[A.i][0]-p.x,P[A.i][1]-p.z)<6.5)A.i++;let g=P[Math.min(A.i,P.length-1)];
    const foe=A.foe,D=foe?foe.b.p.distanceTo(p):1e9,see=foe&&D<75&&Math.abs(foe.b.p.y-p.y)<9&&clear(p,foe.b.p,1.1);if(see&&A.m==='hunt'){const t=foe.b;g=[t.p.x+t.v.x*clamp(D/60,0,.8),t.p.z+t.v.z*clamp(D/60,0,.8)];if(D<9&&A.nerve<.7&&!A.off)A.off=1.3}
    if(A.off>0){A.off-=dt;g=[p.x+Math.sin(B.yaw+.7*(A.nerve>.5?1:-1))*20,p.z+Math.cos(B.yaw+.7*(A.nerve>.5?1:-1))*20];if(A.off<=0)A.off=0}
    const er=wrap(Math.atan2(g[0]-p.x,g[1]-p.z)-B.yaw),v=B.vf;let st=clamp(er*2.1,-1,1),th=1,br=0,hb=0;const ab=Math.abs(er);if(ab>.7&&v>13){th=.2;br=.5}if(ab>1.3&&v>7&&v<24)hb=1;if(ab>2.2&&v<5&&A.rev<=0&&Math.random()<dt*2)A.rev=.8;
    // feel for walls ahead
    if(v>6&&!hb){B.fwd(a);const y=p.y+.9,L=5+v*.45,s=(an,l)=>{const x=Math.sin(B.yaw+an),z=Math.cos(B.yaw+an);return ray(p.x,y,p.z,p.x+x*l,y+a.y*l+.3,p.z+z*l)};const m=s(0,L);if(m<1&&!(see&&D<L*m+3)){const l=s(.45,L),r=s(-.45,L);st=l>r?Math.max(st,.8):Math.min(st,-.8);if(m<.45&&v>12){br=.8;th=0}}}
    // keep out of the resin
    const rr=Math.hypot(p.x,p.z);if(rr<20&&p.y<-1.5){const e=wrap(Math.atan2(p.x,p.z)-B.yaw);if(rr<15)st=clamp(e*2,-1,1),th=1,br=0}
    if(Math.abs(v)<1.6&&th>.3)A.stuck+=dt;else A.stuck=Math.max(0,A.stuck-dt*2);if(A.stuck>1){A.stuck=0;A.rev=rand(.8,1.5);A.t=0;A.jam=(A.jam||0)+1;if(A.jam>5){A.jam=0;this.hurt(f,999,null,'stuck');return}}if(v>9)A.jam=0;
    if(A.rev>0){A.rev-=dt;k.throttle=0;k.brake=1;k.hand=0;k.steer=clamp(-st,-1,1)}else{k.throttle=th*(v>9?this.D.pace:1);k.brake=br;k.hand=hb;k.steer+=clamp(st-k.steer,-7*dt,7*dt)}
    w.turbo=f.bash>0&&see&&ab<.35&&D<40||this.D.turbo&&(D>34&&ab<.25&&f.tb>.4&&A.m!=='arm'||w.turbo&&f.tb>.05&&ab<.4);
    // trigger work
    let an=9;if(see){an=Math.abs(wrap(Math.atan2(foe.b.p.x-p.x,foe.b.p.z-p.z)-B.yaw))}A.gd=(A.gd||0)-dt;const ready=see&&foe.safe<=0;w.gun=ready&&an<this.D.cone&&D<this.D.range&&f.heat<.9&&!(A.rest>0)?1:0;A.gb=w.gun?(A.gb||0)+dt:0;if(f.heat>.82||A.gb>this.D.burst){A.rest=this.D.rest*rand(.7,1.3);A.gb=0}A.rest=(A.rest||0)-dt;w.fire=0;
    if(ready&&A.gd<=0){if(f.am.fire>0&&D<12&&an<.4&&(this.lv||Math.sin(this.t*2+f.b.p.x)>.2)){f.sel='fire';w.fire=1}else if(f.am.acid>0&&D<15&&an<.35){f.sel='acid';w.fire=1}else if(f.cool<=0&&Math.random()<dt*this.D.rate){const o=[];if(f.am.seek>0&&an<.45&&D>12)o.push('seek');if(f.am.rail>0&&an<.07&&D>14)o.push('rail');if(f.am.emp>0&&an<.3&&D>9&&D<50&&!(foe.emp>0))o.push('emp','emp');if(f.am.jav>0&&D>38&&p.y<5&&open(p.x,p.z))o.push('jav');if(f.am.bash>0&&an<.3&&D<34&&D>9&&f.bash<=0)o.push('bash','bash');if(f.am.ammo>0&&an<.2&&D<45&&f.hot<=0)o.push('ammo');if(o.length){f.sel=pick(o);w.fire=1;A.gd=rand(1.2,2.8)/Math.min(1,this.D.rate+.25)}}}
    if(f.am.mine>0&&f.cool<=0&&Math.random()<dt*.35){for(const t of this.list)if(f.foe(t)){const e=Math.abs(wrap(Math.atan2(t.b.p.x-p.x,t.b.p.z-p.z)-B.yaw));if(e>2.4&&t.b.p.distanceTo(p)<26){f.sel='mine';w.fire=1;break}}}
    if(f.sp>=1&&ready){const c_=f.car;if(c_==='oldmisery'&&D<16||c_==='ripsaw'&&an<.12&&D<34&&D>9||c_==='bulwark'&&an<.5&&D>16||c_==='veil'&&(D<40||f.hp<f.max*.5))if(Math.random()<dt*this.D.rate*1.6)w.sp=1}}
}
