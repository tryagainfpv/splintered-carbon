// Rules without a screen: spawns are clear, and every pickup can be reached.
import * as A from '../js/arena.js';
let bad=0;const ok=(n,c,x='')=>{if(!c)bad++;console.log(c?'ok  ':'FAIL',n,x)};
ok('16 spawns',A.spawns.length===16,A.spawns.length);
for(const p of A.pads){const r=A.route(0,-60,p.x,p.z),e=r.at(-1);if(p.y<1.2&&Math.hypot(e[0]-p.x,e[1]-p.z)>5)ok('pad '+p.i+p.k,false,[p.x,p.z,'got to',e])}
for(const s of A.spawns)for(const t of A.spawns){const r=A.route(s.x,s.z,t.x,t.z),e=r.at(-1);if(Math.hypot(r[0][0]-s.x,r[0][1]-s.z)>6)ok('route',false,[s.x,s.z])}
ok('low pads reachable',!bad);console.log('high pads',A.pads.filter(p=>p.y>1).map(p=>p.k+'@'+p.y.toFixed(1)).join(' '));
let T=performance.now();for(let i=0;i<20000;i++)A.ray(Math.sin(i)*80,1,Math.cos(i)*80,Math.sin(i*3)*80,1,Math.cos(i*5)*80);console.log('ray us',((performance.now()-T)/20).toFixed(1));T=performance.now();for(let i=0;i<100;i++)A.route(80,0,-80,Math.sin(i)*50);console.log('route ms',((performance.now()-T)/100).toFixed(2));
process.exit(bad?1:0);
