// The title screen, the match setup and the view from the driver's seat in the two later arenas, and the setup on a phone
import {launch,open,srv} from './drv.mjs';import {execFileSync} from 'child_process';const b=await launch(),f=[];const shot=async(p,n)=>{await p.screenshot({path:`shots/_v${n}.png`,timeout:90000});f.push(`shots/_v${n}.png`)};
const p=await open(b,'/index.html',{viewport:{width:1200,height:675}});await p.waitForFunction('window.G&&G.ready',null,{timeout:180000});await p.evaluate(()=>{G.hold=true;window.run=n=>{for(let i=0;i<n;i++)G.frame(1/60,false);G.frame(1/60)}});
for(const m of[2,3]){await p.evaluate(m=>{document.getElementById('a'+m).click();run(40)},m);await shot(p,'f'+m)}
await p.evaluate(()=>{document.getElementById('play').click();document.getElementById('a2').click();run(90)});await shot(p,'s');
await p.evaluate(()=>{document.getElementById('solo').click();run(60);G.think=()=>{};const m=G.me;m.safe=9;m.b.place(-10,-5,1.57);let k=0;const o={x:0,z:8};window.climb=n=>{for(let i=0;i<n;i++){const b=m.b,a=Math.atan2(b.p.z-o.z,b.p.x-o.x),q=a+.42;let e=(b.p.x<-1&&b.p.y<1?1.57:Math.atan2(o.x+Math.cos(q)*11-b.p.x,o.z+Math.sin(q)*11-b.p.z))-b.yaw;while(e>3.14)e-=6.283;while(e<-3.14)e+=6.283;b.ctl.steer=Math.max(-1,Math.min(1,e*2.6));b.ctl.throttle=b.v.length()>12?0:.6;b.run(1/60);b.events.length=0}};climb(270);G.hold=true;run(2)});
await p.evaluate(()=>{const s=G.step.bind(G);G.step=d=>{climb(1);s(0)};run(40)});await shot(p,'c1');await p.evaluate(()=>run(150));await shot(p,'c2');
await p.evaluate(()=>{delete G.step;const m=G.me;m.b.place(-42,40,0);m.b.v.set(0,0,14);run(50)});await shot(p,'h');await p.evaluate(()=>{const m=G.me;m.safe=9;m.b.place(84,32,3.14);m.b.v.set(0,0,-12);run(40)});await shot(p,'t');
await p.evaluate(()=>{G.mp=3;G.begin(0);run(60);const m=G.me;m.safe=9;m.b.place(30,-34,-.7);m.b.v.set(-10,0,12);run(50)});await shot(p,'w1');await p.evaluate(()=>{const m=G.me;m.safe=9;m.b.place(-78,-80,0);m.b.v.set(0,0,16);run(75)});await shot(p,'w2');
const q=await open(b,'/index.html',{viewport:{width:390,height:780},hasTouch:true,isMobile:true});await q.waitForFunction('window.G&&G.ready',null,{timeout:180000});await q.evaluate(()=>{G.hold=true;document.getElementById('play').click();for(let i=0;i<5;i++)G.frame(1/60,false);G.frame(1/60)});await q.screenshot({path:'shots/phone.png'});
execFileSync('python3',['-c',`from PIL import Image
import sys
f=sys.argv[2:];W=Image.new('RGB',(1800,506*((len(f)+1)//2)))
for i,k in enumerate(f):W.paste(Image.open(k).convert('RGB').resize((900,506)),((i%2)*900,(i//2)*506))
W.save(sys.argv[1],quality=88)`,'shots/views.jpg',...f]);console.log(p.errs,q.errs);await b.close();srv.close();
