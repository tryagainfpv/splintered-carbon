// The vehicle audit. Every vehicle has to pass this before it goes into the game:  npm run audit   (or: node tests/vehicles.mjs <name> pics)
// It runs the real game, holds the triggers down, and catches every bullet, rocket, spray and flame at the moment it appears. Then it
// compares where each one started with the shape of the vehicle itself, so a wrong number in the model cannot hide a mistake.
//   guns      each bullet starts at the very tip of a barrel, every gun takes its turn, and nothing on the vehicle is in the way
//   launchers rockets leave the mouth of a tube. Vehicles without one fire them from a gun
//   boost     fire comes out of every real exhaust, starts at the open end, blows away from the vehicle, and touches nothing on it
//   lamps     white or warm at the front, red at the back, amber turn signals; in pairs; bright from outside; brake lamps brighten
//   strays    nothing glows that is not on the list of lamps
import {launch,open,srv} from './drv.mjs';import {execFileSync} from 'child_process';
const b=await launch(),p=await open(b,'/index.html',{viewport:{width:900,height:520}});let bad=0;const only=process.argv[2]&&process.argv[2]!=='all'?[process.argv[2]]:null,pics=process.argv[3]==='pics';
await p.waitForFunction('window.G&&G.ready',null,{timeout:180000});
await p.evaluate(()=>{G.hold=true;G.bots=false;document.getElementById('solo').click();G.think=()=>{};G.ui.toast=()=>{};
 const run=window.run=n=>{for(let i=0;i<n;i++)G.frame(1/60,false)};
 window.audit=k=>{const out=[],ok=(n,c,x='')=>out.push([!!c,n,x]);G.enter('You',k);const m=()=>G.me,V=G.cam.position.constructor;
  const stand=()=>{const f=G.me;f.dead=false;f.wk=false;f.back=1e9;f.reset();f.safe=0;f.hp=f.max;f.m.root.visible=true;f.b.place(52,-40,0);f.b.ctl.throttle=f.b.ctl.brake=f.b.ctl.steer=f.b.ctl.hand=0;f.want={};run(30)};stand();
  const f=G.me,M=f.m,S=f.spec.s,L=v=>M.tilt.worldToLocal(v.clone()).toArray();
  // ---- the shape, as triangles and as points, in the vehicle's own space
  M.root.updateMatrixWorld(true);const P=[],T=[],glow=[],nor=[];for(const o of M.meshes){const g=o.geometry,A=g.attributes.position,C=g.attributes.color,I=g.index.array,base=P.length;for(let i=0;i<A.count;i++){const v=new V().fromBufferAttribute(A,i).applyMatrix4(o.matrixWorld);P.push(L(v));if(o.material.vertexColors&&Math.max(C.getX(i),C.getY(i),C.getZ(i))>1.02)glow.push({p:P[P.length-1],c:[C.getX(i),C.getY(i),C.getZ(i)],t:o.material===M.lm})}for(let i=0;i<I.length;i+=3)T.push([base+I[i],base+I[i+1],base+I[i+2]])}
  const sub=(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]],dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],cr=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],at=(p,d,s)=>[p[0]+d[0]*s,p[1]+d[1]*s,p[2]+d[2]*s],len=a=>Math.hypot(...a),un=a=>{const l=len(a)||1;return a.map(x=>x/l)},mm=v=>Math.round(v*1000)+' mm';
  // how far a ray gets before it meets the vehicle
  const cast=(o,d,max)=>{let best=max,t0=null;for(const t of T){const A=P[t[0]],e1=sub(P[t[1]],A),e2=sub(P[t[2]],A),h=cr(d,e2),q=dot(e1,h);if(Math.abs(q)<1e-12)continue;const s=sub(o,A),u=dot(s,h)/q;if(u<0||u>1)continue;const w=cr(s,e1),v=dot(d,w)/q;if(v<0||u+v>1)continue;const l=dot(e2,w)/q;if(l>0&&l<best){best=l;t0=t}}hitT=t0;return best};let hitT;
  // the metal around a line: does it end at this point? r: how far from the line to look
  const tip=(o,d,r)=>{let ahead=0,near=1e9,behind=0;for(const q of P){const s=sub(q,o),l=dot(s,d),x=len(sub(s,d.map(v=>v*l)));if(x>r)continue;if(l>-.35&&l<.4){ahead=Math.max(ahead,l);near=Math.min(near,Math.abs(l));if(l<-.03)behind++}}return{ahead,near,behind}};
  const fan=(d,a)=>{const s=un(Math.abs(d[1])<.9?cr(d,[0,1,0]):cr(d,[1,0,0])),u=cr(s,d),o=[d];for(let i=0;i<8;i++){const t=i*Math.PI/4;o.push(un(at(at(d,s,Math.cos(t)*a),u,Math.sin(t)*a)))}return o};
  // ---- hold the trigger
  const log={m:[],l:[],f:[],a:[],t:[],o:[]},fx=G.fx,keep={};const spy=(o,n,h)=>{const w=o[n];keep[n]=[o,w];o[n]=function(...x){h(...x);return w.apply(o,x)}},dir=d=>{const O=M.tilt.localToWorld(new V),E=O.clone().add(d);return un(sub(L(E),L(O)))};
  spy(fx,'muzzle',(p,d)=>log.m.push([L(p),dir(d)]));spy(G,'launch',(q,t,p,a,r,s,d=a)=>log.l.push([L(p),dir(d)]));spy(fx,'flame',(p,d)=>log.f.push([L(p),dir(d)]));spy(fx,'acid',(p,d)=>log.a.push([L(p),dir(d)]));spy(G,'thrust',(p,d,r)=>log.t.push([L(p),dir(d),r]));spy(G,'orb',(q,t,p,d)=>log.o.push([L(p),dir(d)]));
  G.me.want.gun=1;const inp=G.me.want;const hold=(o,n)=>{for(let i=0;i<n;i++){Object.assign(f.want,o);f.heat=0;f.tb=1;f.cool=Math.min(f.cool,.2);G.step(1/60)}for(const k in o)f.want[k]=0};
  hold({gun:1},60);const guns=S.guns.length;
  {const used=new Set;let w={near:0,ahead:0},n=0,clear=1e9,fwd=1;for(const[p,d]of log.m){let g=-1,D=1e9;S.guns.forEach((q,i)=>{const x=len(sub(p,q.at));if(x<D){D=x;g=i}});used.add(g);w.off=Math.max(w.off||0,D);fwd=Math.min(fwd,d[2]);n++}
   ok('bullets start at the end of a barrel',n>15&&w.off<.02,'furthest from a barrel tip '+mm(w.off||9));ok('every gun fires',used.size===guns,used.size+' of '+guns);ok('bullets go forward',fwd>.97,fwd.toFixed(3));
   S.guns.forEach((g,i)=>{const r=g.spin?.075:.045,t=tip(g.at,[0,0,1],r);ok(`gun ${i+1}: the tip is the tip`,t.near<.03&&t.ahead<.03&&t.behind>4,`metal ${mm(t.near)} away, ${mm(t.ahead)} ahead`);const c=Math.min(...fan([0,0,1],.055).map(d=>cast(at(g.at,d,.03),d,12)));ok(`gun ${i+1}: clear line of fire`,c>11.9,c>11.9?'':'blocked at '+c.toFixed(2)+' m');const tw=S.guns.some(q=>Math.abs(q.at[0]+g.at[0])<.01&&Math.abs(q.at[1]-g.at[1])<.01);ok(`gun ${i+1}: has its twin, or sits in the middle`,tw)})}
  f.sel='seek';for(let i=0;i<Math.max(4,S.pods.length*2);i++){f.am.seek=5;f.cool=0;hold({fire:1},2)}
  {let off=0,cl=1e9;const ports=S.pods.length?S.pods:S.guns.map(g=>g.at);for(const[p,d]of log.l){off=Math.max(off,Math.min(...ports.map(q=>len(sub(p,q.slice(0,3))))));cl=Math.min(cl,...fan(d,.03).map(q=>cast(at(p,q,.03),q,6)))}
   ok('rockets leave a launcher',log.l.length>=4&&off<.02,(S.pods.length?S.pods.length+' tubes, ':'from the guns, ')+mm(off)+' off');ok('rockets clear the vehicle',cl>5.9,cl>5.9?'':'hits it at '+cl.toFixed(2)+' m');
   S.pods.forEach((q,i)=>{const t=tip(q.slice(0,3),q[3]?[0,0,1]:un(q.slice(4,7)),.10);ok(`tube ${i+1}: its mouth is where the rocket starts`,t.near<.05&&t.ahead<.15&&t.behind>4,`${mm(t.near)} away, ${mm(t.ahead)} ahead`)})}
  for(const[k,n]of[['fire','f'],['acid','a']]){f.sel=k;f.am[k]=5;hold({fire:1},20);const off=Math.max(...log[n].map(([p])=>Math.min(...S.guns.map(g=>len(sub(p,g.at))))));ok((k==='fire'?'flames':'acid')+' come out of the guns',log[n].length>5&&off<.02,mm(off)+' off')}
  f.sel='emp';f.am.emp=2;f.cool=0;hold({fire:1},2);ok('EMP leaves a gun',log.o.length&&Math.min(...S.guns.map(g=>len(sub(log.o[0][0],g.at))))<.02);
  // ---- boost
  stand();log.t.length=0;for(let i=0;i<20;i++){f.b.ctl.throttle=1;f.tb=1;f.want.turbo=1;G.step(1/60)}f.want.turbo=0;f.b.ctl.throttle=0;
  {const used=new Set;let off=0,an=1;for(const[p,d]of log.t){let g=-1,D=1e9;S.pipes.forEach((q,i)=>{const x=len(sub(p,q));if(x<D){D=x;g=i}});used.add(g);off=Math.max(off,D);an=Math.min(an,dot(d,un(S.pipes[g].slice(3,6))))}
   ok('boost comes out of every exhaust',log.t.length&&used.size===S.pipes.length,used.size+' of '+S.pipes.length);ok('and from nowhere else',off<.02&&an>.995,mm(off)+' off');
   S.pipes.forEach((q,i)=>{const o=q.slice(0,3),d=un(q.slice(3,6)),r=q[6],t=tip(o,d,r*1.35);ok(`exhaust ${i+1}: starts at the open end`,t.near<.03&&!(t.ahead>.03&&t.ahead<.09)&&t.behind>6,`metal ${mm(t.near)} away, ${mm(t.ahead)} ahead`);
    // looking straight into the pipe: is it open?
    const deep=cast(at(o,d,.02),d.map(v=>-v),1);ok(`exhaust ${i+1}: the pipe is hollow`,deep>.06,mm(deep)+' deep');const c=Math.min(...fan(d,.12).map(q=>cast(at(o,q,.02),q,5)));ok(`exhaust ${i+1}: the flame touches nothing`,c>4.9,c>4.9?'':'hits the vehicle at '+c.toFixed(2)+' m');ok(`exhaust ${i+1}: blows back, up or out`,d[2]<.2&&d[1]>-.3)})}
  // ---- lamps
  const hue=c=>{const[r,g,b]=c.map(v=>Math.max(0,v-1)+1e-3);return r>g*3&&r>b*3?'red':b>r*1.25?'blue':b<g*.6?'amber':'white'};for(const g of glow){let D=1e9;for(const l of S.lamps){const x=len(sub(g.p,l.slice(1,4)));if(x<D){D=x;g.l=l}}g.D=D}
  const N=k=>S.lamps.filter(l=>l[0]===k),pair=l=>Math.abs(l[1])<.03||S.lamps.some(q=>q[0]===l[0]&&Math.abs(q[1]+l[1])<.012&&Math.abs(q[2]-l[2])<.012&&Math.abs(q[3]-l[3])<.012);
  ok('has head lamps and tail lamps',N('head').length&&N('tail').length,`${N('head').length} head, ${N('tail').length} tail, ${N('turn').length} turn`);ok('turn signals front and back',N('turn').some(l=>l[3]>0)&&N('turn').some(l=>l[3]<0));
  ok('lamps come in pairs',S.lamps.every(pair),S.lamps.filter(l=>!pair(l)).map(l=>l[0]+' at '+l.slice(1,4)).join('; '));
  const want={head:['white'],fog:['white'],tail:['red'],turn:['amber'],beacon:['amber','red','blue'],sign:['white','amber']};
  for(const l of S.lamps){const n=un(l.slice(4,7)),g=[],h=new Set,by=new Map(glow.map(x=>[x.p,x]));for(const i of[-.02,-.008,.008,.02])for(const j of[-.012,0,.012]){const e=un(Math.abs(n[1])<.9?cr([0,1,0],n):[1,0,0]);cast(at(at(at(l.slice(1,4),n,.20),e,i),cr(n,e),j),n.map(v=>-v),.45);const q=hitT&&by.get(P[hitT[0]]);if(q){g.push(q);h.add(hue(q.c))}}const name=`${l[0]} lamp at ${l.slice(1,4).join(', ')}`;if(!g.length||![...h].every(x=>want[l[0]].includes(x)))ok(name+': glows in the right colour',0,[...h].join());
   if(l[0]==='head'&&!(l[3]>0&&n[2]>.5))ok(name+': faces forward',0);if(l[0]==='tail'&&!(l[3]<0&&n[2]<-.5))ok(name+': faces back',0);if(l[0]==='tail'&&!g.some(x=>x.t))ok(name+': is wired to the brakes',0);
   let see=0;const F=fan(n,.35);for(const d of F)if(cast(at(l.slice(1,4),d,l[0]==='beacon'?.13:l[0]==='sign'?.08:.05),d,6)>5.9)see++;if(see<4)ok(name+': can be seen',0,see+' of 9 lines clear')}
  ok('all lamps checked',1,S.lamps.length+' lamps');ok('only tail lamps are wired to the brakes',glow.filter(g=>g.t).every(g=>hue(g.c)==='red'));
  const stray=glow.filter(g=>g.D>.62);ok('nothing else glows',!stray.length,stray.length?'at '+stray[0].p.map(v=>v.toFixed(2)):'');
  {stand();const a=M.lm.userData.u.uB.value;f.b.v.set(0,0,12);for(let i=0;i<14;i++){f.b.ctl.brake=1;G.step(1/60)}const c=M.lm.userData.u.uB.value;f.b.ctl.brake=0;run(40);const d=M.lm.userData.u.uB.value;ok('brake lamps brighten, then go back',a<1.1&&c>2.5&&d<1.3,[a,c,d].map(v=>v.toFixed(1)).join(' > '))}
  for(const n in keep)keep[n][0][n]=keep[n][1];return out};
 // a picture from the side: guns and boost together
 window.shot=(k,az,el)=>{const f=G.me;G.shots.forEach(s=>G.scene.remove(s.m));G.shots=[];f.b.place(52,-40,0);f.want={};f.b.v.set(0,0,0);run(20);for(let i=0;i<16;i++){f.b.v.set(0,0,0);f.b.ctl.throttle=1;f.b.ctl.brake=0;f.tb=1;f.heat=0;f.want.gun=1;f.want.turbo=1;G.step(1/60);G.fx.step(1/60,G.cam)}const s=f.spec,p=f.b.p,L=s.zF-s.zR,c=G.cam,A=az*Math.PI/180,D=Math.max(L*1.28,s.roof*2.7)+1;f.want={};c.clearViewOffset?.();c.fov=40;c.updateProjectionMatrix();c.position.set(p.x+Math.sin(A)*D,p.y+s.roof*.5+el,p.z+(s.zF+s.zR)/2+Math.cos(A)*D);c.lookAt(p.x,p.y+s.roof*.5,p.z+(s.zF+s.zR)/2);c.updateMatrixWorld();G.fx.shake=0;G.post.render(G.scene,c)}});
const keys=only||await p.evaluate('import("/js/cars.js").then(m=>m.ORDER)');const f=[];
for(const k of keys){const r=await p.evaluate(k=>audit(k),k),n=r.filter(x=>!x[0]);bad+=n.length;console.log(n.length?'FAIL':'ok  ',k.padEnd(11),`${r.length-n.length} of ${r.length} checks`);for(const x of n)console.log('      ',x[1],x[2]);if(only)for(const x of r)console.log('   ',x[0]?'ok  ':'FAIL',x[1],x[2]);
 if(pics)for(const[a,e]of[[62,.9],[150,1.1]]){await p.evaluate(([k,a,e])=>shot(k,a,e),[k,a,e]);const n=`shots/_a${f.length}.png`;await p.screenshot({path:n});f.push(n)}}
if(pics)execFileSync('python3',['-c',`from PIL import Image
import sys
f=sys.argv[1:];W=Image.new('RGB',(1800,260*((len(f)+3)//4)))
for i,k in enumerate(f):W.paste(Image.open(k).convert('RGB').resize((450,260)),((i%4)*450,(i//4)*260))
W.save('shots/audit.jpg',quality=92)`,...f]);
if(p.errs.length)bad++;console.log(bad?bad+' problems':'Every vehicle passes');await b.close();srv.close();process.exit(bad?1:0);
