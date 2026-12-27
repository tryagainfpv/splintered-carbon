// The arenas, as plain numbers. Both follow the same rules, and tests/arena.mjs holds them to it:
//   nothing stands closer than 8 m to its neighbour unless the two touch, so there is no gap to get wedged in
//   ramps are at least 10 m wide, every way in has a way out, and there is always a line across the map
// box(kind, x, z, half width, half length, underside, top at the -z end, top at the +z end, yaw, extras)
import {sstep} from './util.js';
const E=Math.PI/2,ring=(off,d)=>Array.from({length:8},(_,i)=>{const a=i*Math.PI/4+off;return[Math.cos(a),Math.sin(a),d[i%d.length]]});
const bank=b=>b>0?b*b/169*6:0;
export const SLAG=8.5;const PIT=34,DEEP=7;    // the bowl in the middle of the Kiln, and the molten resin at the bottom of it
export const WATER=-.42;                      // where the tide stands in Breaker Bay

const kiln={name:'The Kiln',line:'A dead carbon-fibre plant around a pit of molten resin',walls:ring(Math.PI/8,[118]),pit:SLAG,
  floor(x,z,out){const r=Math.hypot(x,z);let y=0;if(r<PIT)y-=DEEP/2*(1+Math.cos(Math.PI*Math.max(0,r-5)/(PIT-5)));return y+bank(out)},
  build({box,post,floor}){
    // middle: a tower over the bowl, reached by two broad ramps
    box('deck',0,0,10,10,3,3.6);
    box('deck',22.9,0,6.5,13,0,0,3.6,-E,{thick:.6});box('deck',-22.9,0,6.5,13,0,0,3.6,E,{thick:.6});
    box('kick',14,40.6,6,6,0,0,3,Math.PI);box('kick',-14,-40.6,6,6,0,0,3,0);
    // north: the press hall, now a roof on pillars. Drive through it any way you like, or climb on top
    const H=66;
    for(const z of[H-13,H+13]){for(const x of[-27,-9,9,27])box('wall',x,z,1,.6,0,8.6);for(const x of[-18,0,18])box('wall',x,z,8,.6,6,8.6)}
    for(const x of[-27.4,27.4])box('wall',x,H,.6,12.4,6,8.6);
    box('roof',0,H,28,13.6,8.6,9.2);box('press',0,H,2.2,2.2,0,8.6);
    box('deck',-46,H,6.5,18,0,0,9.2,E,{thick:.7});box('kick',25,H,5,3,9.2,9.2,10.2,E);
    // east: the skyway, wider, on fewer legs
    box('deck',62,H-3,17,9,6,6.6);box('deck',72,10,7,45,6,6.6);box('deck',72,-54,7,19,0,0,6.6,0,{thick:.7});
    for(const z of[32,4,-24])for(const x of[66.2,77.8])box('steel',x,z,.7,.7,0,6);
    for(const z of[H-10,H+4])for(const x of[48,70])box('steel',x,z,.7,.7,0,6);
    box('rail',78.6,10,.4,45,6.6,7.6);box('deck',52,-8,5.5,13,0,0,6.6,E,{thick:.7});
    // south: the container yard, thinned out to a few islands with streets between them
    const con=(x,z,yaw,n=1,c=0)=>box('box'+c,x,z,1.3,6.1,0,2.7*n,2.7*n,yaw,{n});
    con(-48,-68,0,2,0);con(-45.4,-68,0,1,1);con(-25,-76,E,2,3);con(-4,-68,0,1,1);con(18,-78,E,2,2);con(20,-75.4,E,1,1);con(40,-64,0,1,3);con(0,-97,E,2,2);con(48,-90,-.5,2,0);
    box('kick',-4,-56.2,3.4,5.6,0,0,2.7,Math.PI);
    // west: the loading dock, the resin silos, and two kickers
    box('dock',-82,-6,10,19,0,2.4);box('kick',-82,-32,10,7,0,0,2.4,0);box('kick',-82,20,10,7,0,0,2.4,Math.PI);
    box('crate',-89.6,-14,2,2,2.4,4.6);
    for(const z of[43,53.4,63.8])post('silo',-90,z,5,floor(-90,z)-1,17);
    box('kick',-54,-24,5,6,0,0,2.6,.5);box('kick',-52,26,5,6,0,0,2.6,2.6);
    // loose cover
    for(const[x,z,w]of[[-38,-44,-.4],[46,34,.7],[16,-52,E],[-22,42,E+.2]])box('block',x,z,.7,2.6,0,1.3,1.3,w);
    post('stack',-60,-2,1.7,0,9);
  },
  barrels:[[-50.5,-74],[-51,-62],[-17,-77],[-33,-75],[27,-79],[10,-77],[42,-57],[42,-71],[43,-93],[-93,-20],[-93,8],[-83,43],[-84,66],[4,69],[-4,63],[49.5,36],[13.5,-54],[-58,-4.5]],
  // x, z and, for the ones up high, about how high
  spots:[[0,0,4],[0,24],[-27,20],[27,-20],[0,-27],[46,-44],[-60,-52],[-35,-60],[8,-62],[-14,-88],[31,-68],[60,-76],[72,-20,8],[72,24,8],[64,63,8],[58,44],[14,58],[-16,74],[18,72],[-6,72,11],[14,62,11],[-62,48],[-82,-6,4],[-84,10,4],[-68,-10],[-68,34],[34,8],[26,47],[-10,-50],[94,-8],[92,24],[86,-62],[-90,-48],[-34,-30],[48,12],[-42,84],[92,-38],[0,-6,-2],[-46,-6],[36,58],[-98,24],[30,92],[-10,96],[34,-32],[-30,-94],[74,-88],[84,78],[-74,82]],
  stunts:[[[-72,66],[-46,66],[-20,66],[20,66],[52,64],[72,50],[72,0],[72,-40],[72,-80]],[[-42,0],[-20,0],[0,0],[20,0],[42,0]],[[42,0],[20,0],[0,0],[-20,0],[-42,0]],[[14,56],[14,48],[14,30],[14,-30],[14,-48]],[[-82,-44],[-82,-30],[-82,10],[-82,32]],[[34,-8],[52,-8],[72,-8],[72,-40],[72,-80]]]};

// how far the water's edge wanders in and out. The same sum is in the sand and the sea in breakerart.js
export const shore=x=>Math.sin(x*.047)*2.6+Math.sin(x*.113+1)*1.3;
const mound=(x,z,cx,cz,r,h)=>{const d=Math.hypot(x-cx,z-cz);return d<r?h/2*(1+Math.cos(Math.PI*d/r)):0};
const breaker={name:'Breaker Bay',line:'A ship-breaking beach, and a freighter cut in half',walls:[[1,0,124],[Math.SQRT1_2,Math.SQRT1_2,142],[0,1,102],[-Math.SQRT1_2,Math.SQRT1_2,142],[-1,0,124],[-Math.SQRT1_2,-Math.SQRT1_2,142],[0,-1,100],[Math.SQRT1_2,-Math.SQRT1_2,142]],
  floor(x,z,out){return-.95*sstep(-53,-67,z+shore(x))+mound(x,z,-94,-34,20,2.6)+mound(x,z,92,44,20,2.6)+mound(x,z,-66,56,17,1.9)+(z<-60?bank(out)*.35:bank(out))},
  build({box,post}){
    // the freighter lies along x, cut in two, with 24 m of beach between the halves. Each half is a hall you can drive through, and a deck
    for(const q of[-1,1]){
      box('shipdeck',q*43,0,31,13,6.6,7.2,7.2,0,{q});
      for(const s of[-1,1])for(const[m,h]of[[72,2],[45,5],[16,4]])box('hull',q*m,s*12.4,h,.6,0,6.6,6.6,0,{side:s});
      box('bulkhead',q*73.5,0,.5,12,0,6.6);
      // onto the deck from the beach: a broad ramp up each half, on opposite sides
      box('deck',q*45,q*30,6.5,17,0,q>0?7.2:0,q>0?0:7.2,0,{thick:.7});
      // the jump from one half to the other, each in its own lane
      box('kick',q*16.5,-q*6.5,5,4.5,7.2,7.2,9,-q*E);
    }
    // bow and stern: solid, with the deck carrying on over the bow
    for(const s of[-1,1]){const L=Math.hypot(25,13)/2,w=Math.atan2(25,-s*13),n=[s*Math.cos(w)*s,0];box('bow',86.5-.46*3,s*(6.5-.89*3),3,L-1.5,0,7.2,7.2,w)}
    box('bow',75.6,0,1.6,12,0,7.2);box('bow',81,0,5,7,0,7.2);box('bow',-81,0,7,10.6,0,7.2);
    box('tower',-66,0,6,9.4,7.2,17);
    // north: the slipway, a long low table with a ramp at each end, under the gantry
    box('slip',0,74,19,9,0,3.6);for(const q of[-1,1])box('deck',q*31,74,9,12,0,0,3.6,-q*E);
    for(const x of[-54,54])for(const z of[54,94])post('leg',x,z,1.3,-1,24);
    post('screw',0,44,2.6,0,5);
    // south: a pier over the shallows
    box('deck',0,-78,48,6.5,4.2,4.8);for(const q of[-1,1])box('deck',q*62,-78,6.5,14,-1,-1,4.8,-q*E,{thick:.7});
    for(const x of[-42,-14,14,42])for(const z of[-83.4,-72.6])post('pile',x,z,.55,-2,4.2);
    // two kickers, a few islands of cover
    box('kick',-105,14,6,7,0,0,2.6,.0);box('kick',102,-24,6,7,0,0,2.6,Math.PI);
    const con=(x,z,yaw,n=1,c=0)=>box('box'+c,x,z,1.3,6.1,0,2.7*n,2.7*n,yaw,{n});
    con(-104,64,.5,2,1);con(86,-46,.3,2,0);con(88.5,-46.8,.3,1,2);con(-84,84,E,1,3);
    for(const[x,z,w]of[[14,-36,.3],[-84,-58,-.5],[70,78,1.1]])box('plates',x,z,2,3,0,1.5,1.5,w);
    for(const z of[72,83.4])post('tank',102,z,5.5,0,11);
  },
  barrels:[[17,-31],[17.5,-32.5],[-80,-55],[74,80],[73,81.5],[-70,9],[-70,7],[70,-9],[90,-39],[-99,67],[-91,82],[93,70],[-45,8],[45,-8],[-52,91],[52,57],[5,44],[-40,-60]],
  spots:[[0,0],[0,14],[0,-15],[-32,0],[32,0],[-60,4],[60,-4],[-30,-7,8.5],[-30,7,8.5],[32,7,8.5],[58,0,8.5],[78,0,8.5],[-50,2,8.5],[0,74,5],[-14,74,5],[14,74,5],[0,58],[0,92],[-34,44],[30,46],[-28,-30],[34,-32],[64,-34],[64,26],[-66,-26],[-68,30],[-94,-34,4],[92,44,4],[-66,56,3],[-112,-6],[112,10],[-108,34],[106,-46],[0,-60],[-34,-64],[34,-64],[0,-78,6.5],[-30,-78,6.5],[30,-78,6.5],[0,-91],[-80,-80],[82,-78],[76,60],[-40,90],[40,90],[-98,-66],[20,28],[-18,-44]],
  stunts:[[[45,54],[45,44],[45,20],[40,-4],[28,-6.5],[14,-6.5],[-24,-6.5],[-44,-10],[-45,-28],[-45,-52]],[[-45,-54],[-45,-44],[-45,-20],[-40,4],[-28,6.5],[-14,6.5],[24,6.5],[44,10],[45,28],[45,52]],[[-52,74],[-30,74],[0,74],[30,74],[52,74]],[[-88,-78],[-62,-78],[0,-78],[62,-78],[88,-78]],[[-86,0],[-60,0],[-30,0],[30,0],[60,0]]]};

// ---- an airbase nobody closed properly
const D=Math.SQRT1_2,TW={x:0,z:8,r0:5.4,r1:16.5,a0:-E,k:1.34,climb:11,flat:2.15};
const rim=(q,r=11)=>[TW.x+Math.cos(TW.a0+q)*r,TW.z+Math.sin(TW.a0+q)*r];
const deadstick={name:'Deadstick Field',line:'A dead airbase. The aircraft were never told',walls:[[1,0,134],[D,D,154],[0,1,110],[-D,D,154],[-1,0,134],[-D,-D,154],[0,-1,110],[D,-D,154]],
  floor(x,z,out){return mound(x,z,-108,66,22,4.2)+mound(x,z,114,-84,20,3)+mound(x,z,-76,-94,15,1.8)+bank(out)},
  build({box,post,spiral}){
    // the control tower, and the ramp that winds up round it
    const S=spiral(TW),seg=Math.PI/14;post('shaft',TW.x,TW.z,5.2,-1,27);post('cab',TW.x,TW.z,8.3,21,27);
    for(let q=0;q<S.end-.01;q+=seg){const e=Math.min(q+seg,S.end),m=(q+e)/2,h=v=>Math.min(v,S.climb)*S.k,yaw=-(TW.a0+m)+0,L=(e-q)/2;
      // the parapet, outside; and a wall below the low part, where nothing fits underneath
      if(q>.42){const R=S.r1+.05,[x,z]=rim(m,R);box('rail',x,z,.25,R*Math.tan(L)+.12,0,h(q)+1.05,h(e)+1.05,yaw,{thick:1.2,coil:1})}
      if(h(q)<4.4){const R=(S.r0+S.r1)/2-.1,[x,z]=rim(m,R);box('skirt',x,z,(S.r1-S.r0)/2-.25,R*Math.tan(L)+.3,-1,Math.max(-.5,h(q)-.5),h(e)-.5,yaw)}}
    // three great domed hangars, open right through
    for(const X of[-42,0,42]){const Z=72,L=19,P=[22,45,68,90].map(a=>[16.4*Math.cos(a*Math.PI/180),16.4*Math.sin(a*Math.PI/180)]);
      for(const q of[-1,1]){box('dome',X+q*15.8,Z,1.0,L,-1,6.3);for(let i=0;i<3;i++){const[a,b]=[P[i],P[i+1]],mx=(a[0]+b[0])/2;box('dome',X+q*mx,Z,L,(a[0]-b[0])/2+.1,0,q>0?b[1]:a[1],q>0?a[1]:b[1],E,{thick:1})}
        for(const e of[-1,1])box('door',X+q*12.6,Z+e*(L+.5),2.6,.45,-1,9.6,9.6,0,{q,e})}}
    box('craft',-51.3,72,5.4,7.8,0,2.4);box('craft',11.4,75,3.2,7.2,0,3.4);
    // the giant, broken in two. Drive in through the tear and out under the tail
    for(const q of[-1,1])box('craft',84+q*5,10,.6,14,0,8.6);box('craft',84,10,5.6,14,8.2,9.2);
    box('craft',92.9,-30,5,11,0,9.4,9.4,Math.PI+.45);box('craft',110,12,4.4,13.5,0,3.2);
    // helicopters that did not make it, and one that nearly did
    box('craft',-94,24,2.3,7.4,0,4.6,4.6,.7);box('craft',-114,6,1.4,4.2,0,3,3,2.2);box('craft',-92,-20,2.6,6.6,0,3.4,3.4,1.9);box('craft',-62,-20,3,6.6,0,3.4,3.4,2.5);
    // fighters: one buried to the wings, one snapped in half, one on its belly
    post('craft',32,-27,2.6,-1,12);
    box('craft',-14,-90,2,4.4,0,2.2,2.2,1.2);box('craft',-37,-92,4.6,4.4,0,2,2,1.0);box('craft',66,-91,1.9,7.6,0,2.2,2.2,1.25);box('craft',63.5,-91.8,5,2.6,0,1.5,1.5,1.25);
    // the runway: two kickers to clear
    box('kick',-52,-58,7,7,0,0,2.8,E);box('kick',44,-58,7,7,0,0,2.8,-E);
    const con=(x,z,yaw,n=1,c=0)=>box('box'+c,x,z,1.3,6.1,0,2.7*n,2.7*n,yaw,{n});
    con(-116,-58,0,2,1);con(-113.4,-58,0,1,0);con(72,58,.2,2,2);con(-76,58,-.3,1,3);
    for(const[x,z,w]of[[-34,30,E],[34,34,E+.3],[62,-12,.5],[-34,-34,1.2]])box('block',x,z,.7,2.6,0,1.3,1.3,w);
    for(const z of[60,71.4])post('tank',114,z,5.5,0,11);
  },
  barrels:[[-111,-62],[-111,-53],[69.4,49.6],[107,54],[107,77],[-74,51],[33,32],[-33,27],[23.6,85],[23.4,86.7],[-20,60],[-19.5,61.5],[104,-20],[-86,33],[-5,-88],[74,-84],[-54,-33],[60.4,88]],
  spots:[[rim(6.2)[0],rim(6.2)[1],9.5],[rim(10.4)[0],rim(10.4)[1],16],[...rim(12.4),16],[...rim(3.6),6],[-42,72],[-42,60],[0,72],[-4,84],[42,72],[42,86],[36,60],[84,10],[84,0],[84,30],[-26,-3],[0,-58],[-24,-62],[20,-54],[-84,-58],[84,-60],[112,-54],[-108,66,6],[114,-84,5],[-76,-94,3],[-21,34],[21,38],[58,14],[62,-6],[-46,8],[-66,14],[-78,2],[-116,-14],[-60,36],[-20,99],[24,99],[-70,92],[72,90],[122,34],[122,-8],[42,-90],[14,-88],[-56,-84],[-100,-82],[-66,-40],[56,-40],[12,-34],[-10,-36],[96,40],[-122,34],[-96,46]],
  stunts:[[[-44,-3],[-22,-3],...Array.from({length:19},(_,i)=>rim(.35+i*.72,10.6)),[30,20]],[[-80,-58],[-60,-58],[-40,-58],[0,-58],[60,-58]],[[84,-14],[84,0],[84,20],[84,36]],[[-42,46],[-42,72],[-42,98]],[[42,46],[42,72],[42,98]],[[0,98],[0,72],[0,46]]]};

// ---- a radio telescope, a long way north
export const DISH=42;const bowl=9.5;
const whiteout={name:'Whiteout Array',line:'A dead radio telescope under the northern lights',walls:ring(Math.PI/8,[124]),
  floor(x,z,out){const r=Math.hypot(x,z);let y=0;if(r<DISH+5){const p=bowl*(r*r/(DISH*DISH)-1);y=r<DISH-4?p:p*(1-sstep(DISH-4,DISH+1,r))+.9*sstep(DISH-4,DISH+.5,r)*(1-sstep(DISH+.5,DISH+5,r))}
    return y+mound(x,z,-74,64,36,9)+mound(x,z,84,-72,28,5.5)+mound(x,z,30,96,18,2.6)+bank(out)},
  build({box,post,floor}){
    // three masts that hold the receiver over the dish
    for(const a of[30,150,270])post('mast',Math.cos(a*Math.PI/180)*58,Math.sin(a*Math.PI/180)*58,2,-1,44);
    // the station: a long low hall. Up one end, along the roof, off the other
    box('station',-78,-34,8,15,0,4.8);box('deck',-78,-62,7,13,0,0,4.8,0);box('deck',-78,-6,7,13,0,4.8,0,0);
    // the pipe bridge
    box('deck',8,-88,30,6.5,5,5.6);for(const q of[-1,1])box('deck',8+q*44,-88,6.5,14,0,0,5.6,-q*E,{thick:.7});
    for(const x of[-14,8,30])for(const z of[-93.2,-82.8])box('steel',x,z,.6,.6,-1,5);
    // radomes, and the small dishes that used to listen beside the big one
    post('radome',80,46,8,-1,15);post('radome',104,20,6.5,-1,12);post('radome',58,74,6.5,-1,12);
    for(const[x,z]of[[66,-24],[92,-34],[-30,82],[-6,96],[-104,14]])post('dish',x,z,2.3,-1,8);
    // three ramps that fire you over the rim and into the bowl
    box('kick',30,49,6,6,0,0,2.8,Math.PI+.55);box('kick',58,8,6,6,0,0,2.8,-E-.14);box('kick',-52,-24,6,6,0,0,2.8,E-.4);
    const con=(x,z,yaw,n=1,c=0)=>box('box'+c,x,z,1.3,6.1,0,2.7*n,2.7*n,yaw,{n});
    con(-108,-20,.1,2,1);con(-105.4,-20.2,.1,1,2);con(20,-64,1.2,1,0);con(-30,-58,.4,2,3);
    for(const[x,z,w]of[[46,-46,.6],[-48,32,-.5],[-104,40,.3],[40,-106,E]])box('block',x,z,.7,2.6,0,1.3,1.3,w);
  },
  barrels:[[-111,-14],[-102,-26],[24,-60],[15,-68],[-34,-54],[-26,-51],[70,40],[96,14],[52,68],[-66,-40],[-66,-28],[-46,28],[48,-50],[-20,86],[98,-28],[60,-30],[-90,-52],[66,14]],
  spots:[[0,0,-8],[18,12,-5],[-18,14,-5],[2,-22,-5],[-78,-34,6.5],[-78,-24,6.5],[-78,-44,6.5],[8,-88,7],[-12,-88,7],[28,-88,7],[-74,64,10],[-58,74,8],[84,-72,7],[30,96,4],[52,-4],[0,50],[-50,6],[0,-52],[38,-30],[-38,-36],[-36,46],[60,40],[78,-6],[94,-8],[108,-4],[98,64],[78,72],[40,72],[8,74],[-14,64],[-52,96],[-98,64],[-112,36],[-96,-2],[-98,-46],[-104,-62],[-56,-76],[-34,-96],[46,-68],[8,-72],[64,-50],[110,-44],[74,-92],[-56,-52],[70,22],[-90,90],[60,98],[84,-22],[-62,20]],
  stunts:[[[-78,-88],[-78,-74],[-78,-34],[-78,6],[-78,18]],[[-78,18],[-78,4],[-78,-34],[-78,-74],[-78,-88]],[[-50,-88],[-36,-88],[8,-88],[52,-88],[66,-88]],[[38,62],[30,50],[18,30],[0,0],[-30,-34]],[[74,10],[58,8],[30,4],[0,0],[-48,-4]],[[-66,-30],[-52,-24],[-30,-14],[0,0],[34,34]]]};

// ---- help for maps built from roads and sheds. Everything here lies square to the axes
// what the artist needs to know about them that the solids do not say
export const PLAN={tangle:{roads:[],halls:[],blds:[],cars:[]},foundry:{roads:[],halls:[],blds:[],cars:[]}};
const kit=(plan,{box,post})=>{const P=PLAN[plan];for(const k in P)P[k].length=0;
  // a road deck from (x0,z0) to (x1,z1), whose top goes from ya to yb along its axis. q=-1 turns it half way round the middle of the map
  const deck=(q,ax,x0,x1,z0,z1,ya,yb=ya,o={})=>{if(q<0){[x0,x1]=[-x1,-x0];[z0,z1]=[-z1,-z0];[ya,yb]=[yb,ya]}const X=ax==='x',x=(x0+x1)/2,z=(z0+z1)/2,r={x0,x1,z0,z1,ya,yb,ax,...o};P.roads.push(r);
    r.at=(px,pz)=>px<x0-.01||px>x1+.01||pz<z0-.01||pz>z1+.01?null:ya+(yb-ya)*(X?(px-x0)/(x1-x0):(pz-z0)/(z1-z0));box(o.k||'road',x,z,X?(z1-z0)/2:(x1-x0)/2,X?(x1-x0)/2:(z1-z0)/2,0,ya,yb,X?E:0,{thick:.7});return r};
  // a barrier along every edge that leads nowhere. gaps: places to leave open, [x,z,radius]
  const fence=(gaps=[])=>{for(const r of P.roads){if(r.bare)continue;const S=(px,pz,ox,oz)=>{const y=r.at(px,pz);if(y<.95)return 1;for(const g of gaps)if(Math.hypot(px-g[0],pz-g[1])<g[2]&&(g[3]===undefined||Math.abs(y-g[3])<2))return 1;for(const t of P.roads)if(t!==r){const h=t.at(px+ox*.5,pz+oz*.5);if(h!==null&&Math.abs(h-y)<.8)return 1}return 0};
      const X=r.ax==='x',L=X?r.x1-r.x0:r.z1-r.z0,W=X?r.z1-r.z0:r.x1-r.x0;
      for(const e of[-1,1])for(const along of[1,0]){const n=Math.round((along?L:W)*2),len=along?L:W,pt=u=>along?(X?[r.x0+u,e<0?r.z0:r.z1]:[e<0?r.x0:r.x1,r.z0+u]):(X?[e<0?r.x0:r.x1,r.z0+u]:[r.x0+u,e<0?r.z0:r.z1]),ox=along===1?(X?0:e):(X?e:0),oz=along===1?(X?e:0):(X?0:e);let a=-1;
        for(let i=0;i<=n;i++){const u=(i+.5)/n*len,p=i<n&&pt(u),open=i===n||S(p[0],p[1],ox,oz);if(!open&&a<0)a=i/n*len;if(open&&a>=0){const b=i/n*len;if(b-a>1.2){const m=pt((a+b)/2),A=pt(a),B=pt(b),ya=r.at(...A),yb=r.at(...B),alongX=along?X:!X;box('rail',m[0]-ox*.22,m[1]-oz*.22,.22,(b-a)/2,0,ya+.95,yb+.95,alongX?E:0,{thick:1.25,coil:1,para:1,ox,oz})}a=-1}}}}};
  // a shed: four walls with doorways, a roof, open inside. open: for each side n e s w, a list of [middle along the wall, half width]
  const hall=(x,z,hx,hz,y,h,open,o={})=>{const T=.5,door=o.door||5.6;P.halls.push({x,z,hx,hz,y,h,open,door,...o});
    for(const[k,ax,sx,sz]of[['n','x',0,1],['s','x',0,-1],['e','z',1,0],['w','z',-1,0]]){const len=ax==='x'?hx:hz,O=(open[k]||[]).slice().sort((a,b)=>a[0]-b[0]);let a=-len;const wall=(u0,u1,lo,hi)=>{if(u1-u0<.2)return;const m=(u0+u1)/2,L=(u1-u0)/2,wx=x+sx*(hx-T)+(ax==='x'?m:0),wz=z+sz*(hz-T)+(ax==='x'?0:m);box('hw',wx,wz,ax==='x'?L:T,ax==='x'?T:L,lo,hi)};
      for(const[m,w]of[...O,[len+99,99]]){wall(a,Math.min(len,m-w),y-(y<1?1:0),y+h);if(m<len)wall(m-w,m+w,y+door,y+h);a=m+w}}
    box('hroof',x,z,hx,hz,y+h,y+h+.6)};
  const bld=(x,z,hx,hz,h,o={})=>{P.blds.push({x,z,hx,hz,h,...o});box('bld',x,z,hx,hz,-1,h)};
  // parked cars, side by side
  const cars=(x,z,yaw,L)=>L.forEach((k,i)=>{const u=(i-(L.length-1)/2)*3,X=x+Math.cos(yaw)*u,Z=z-Math.sin(yaw)*u;P.cars.push([k,X,Z,yaw]);box('car',X,Z,1,2.35,-.5,1.25,1.25,yaw)});
  return{deck,fence,hall,bld,cars,P}};

// ---- a motorway junction on two levels, with a car park spread out underneath
const L1=6.6,L2=13.2;
const cut=(x,z)=>{const u=Math.abs(Math.abs(z)-88),v=Math.abs(x);return-5.2*(1-sstep(0,1,(u-5)/13))*(1-sstep(0,1,(v-58)/30))};
const tangle={name:'The Tangle',line:'Two storeys of overpass, and a car park nobody ever left',walls:[[1,0,134],[D,D,162],[0,1,116],[-D,D,162],[-1,0,134],[-D,-D,162],[0,-1,116],[D,-D,162]],
  floor(x,z,out){return cut(x,z)+bank(out)},
  build(t){const{box,post}=t,{deck,fence,hall,cars}=kit('tangle',t);
    deck(1,'x',-14,14,-14,14,L2,L2,{bare:1});
    // the middle of it all: a round-the-clock workshop, open on all four sides
    hall(0,0,14,14,L2,6.4,{n:[[0,6.4]],s:[[0,6.4]],e:[[0,6.4]],w:[[0,6.4]]},{st:'panel',no:1});
    for(const q of[1,-1]){const d=(...a)=>deck(q,...a),p=(x,z,h)=>post('pier',x*q,z*q,1.15,-7,h-.7),g=(x,z,ax,y,no)=>{const X=ax==='x';d(ax,X?x-13:x-10,X?x+13:x+10,X?z-10:z-13,X?z+10:z+13,y,y,{bare:1});hall(x*q,z*q,X?13:10,X?10:13,y,6,X?{e:[[0,6.4]],w:[[0,6.4]]}:{n:[[0,6.4]],s:[[0,6.4]]},{st:'panel',no})};
      // upper level: east and west down to the ring, north and south through a garage and round a corner
      d('x',14,34,-6,6,L2);d('x',34,64,-6,6,L2,L1);
      d('z',-6,6,14,21,L2);g(0,34,'z',L2,q>0?2:3);d('z',-6,6,47,64,L2);d('x',-6,6,64,76,L2);d('x',-38,-6,64,76,L1,L2);d('x',-60,-38,64,76,L1);d('z',-60,-48,50,64,L1);
      // lower level: a ring, with a garage on every side
      d('x',-76,-45,38,50,L1);g(-32,44,'x',L1,q>0?4:5);d('x',-19,76,38,50,L1);d('z',64,76,-38,9,L1);g(70,22,'z',L1,q>0?6:7);d('z',64,76,35,38,L1);
      // ways up from the car park
      d('x',76,112,38,50,L1,0);d('x',76,112,-28,-16,L1,0);d('z',31,43,2,38,0,L1);
      // over the underpass
      box('road',30*q,88*q,8,19,-.7,.04);box('road',-30*q,88*q,8,19,-.7,.04);
      for(const[x,z]of[[-70,44],[-52,44],[-22,44],[15,44],[56,44],[70,-9],[70,22]])p(x,z,L1);p(0,31,L2);p(0,57,L2);p(20.8,0,L2);p(52,0,9.2);p(-22,70,9.9);p(-54,70,L1);p(9.5,9.5,L2);p(-9.5,9.5,L2);p(88,-22,4.4);p(88,44,4.4);
      box('kick',98*q,72*q,6,6,0,0,2.6,q>0?Math.PI*1.25:Math.PI*.25);
      cars(-34*q,16*q,0,['lastfare','tensile','warhorse']);cars(56*q,18*q,0,['tensile','lastfare']);cars(100*q,-52*q,E,['warhorse','lastfare','lastfare']);cars(-96*q,56*q,E,['tensile','warhorse']);cars(-104*q,-14*q,0,['lastfare','warhorse','tensile']);cars(18*q,-24*q,E,['lastfare','tensile']);
      box('block',-18*q,60*q,.7,2.6,0,1.3,1.3,E);box('block',84*q,8*q,.7,2.6,0,1.3,1.3,.3)}
    fence([[24,50,7],[-24,-50,7],[76,0,6],[-76,0,6],[-60,70,5],[60,-70,5]])},
  barrels:[[-30,24],[30,-24],[62,24],[-62,-24],[96,-44],[-96,44],[-94,-6],[94,6],[10,-30],[-10,30],[44,62],[-44,-62],[20,60],[-20,-60],[108,70],[-108,-70],[84,-74],[-84,74]],
  spots:[[0,0,15],[-9,0,15],[9,0,15],[0,30,15],[0,38,15],[0,-30,15],[0,-38,15],[24,0,15],[-24,0,15],[0,70,15],[0,-70,15],[-37,44,8],[-27,44,8],[37,-44,8],[27,-44,8],[70,18,8],[70,26,8],[-70,-18,8],[-70,-26,8],[70,44,8],[-70,-44,8],[-70,44,8],[70,-44,8],[-54,64,8],[54,-64,8],[10,44,8],[-10,-44,8],[70,-12,8],[-70,12,8],[50,44,8],[-50,-44,8],[0,88,-4],[-44,88,-4],[44,88,-4],[0,-88,-4],[44,-88,-4],[-44,-88,-4],[30,88],[-30,-88],[18,20],[-18,-20],[48,-14],[-48,14],[100,20],[-100,-20],[100,-90],[-100,90],[96,-6],[-96,10],[-30,62],[30,-62]],
  stunts:[[[32,-4],[37,14],[37,36],[30,44],[24,54],[20,64]],[[-32,4],[-37,-14],[-37,-36],[-30,-44],[-24,-54],[-20,-64]],[[-90,88],[-60,88],[0,88],[60,88],[92,88]],[[90,-88],[60,-88],[0,-88],[-60,-88],[-92,-88]]]};
{const N=[],J=[],n=(x,z,y=0)=>{let i=N.findIndex(a=>a[0]===x&&a[1]===z&&Math.abs(a[2]-y)<1);if(i<0)i=N.push([x,z,y])-1;return i},line=(...P)=>{for(let i=1;i<P.length;i++)J.push([n(...P[i-1]),n(...P[i])])};
 for(const q of[1,-1]){const p=(x,z,y=0)=>[x*q,z*q,y];line([0,0,L2],p(18,0,L2),p(34,0,L2),p(64,0,L1),p(70,0,L1));line([0,0,L2],p(0,18,L2),p(0,50,L2),p(0,70,L2),p(-22,70,9.9),p(-40,70,L1),p(-54,70,L1),p(-54,44,L1),p(-46,44,L1),p(-18,44,L1),p(10,44,L1),p(37,44,L1),p(54,44,L1),p(70,44,L1),p(70,36,L1),p(70,8,L1),p(70,0,L1),p(70,-22,L1),p(70,-44,L1),p(54,-44,L1));line(p(-54,44,L1),p(-70,44,L1));line(p(70,44,L1),p(94,44,3.3),p(116,44));line(p(70,-22,L1),p(94,-22,3.3),p(116,-22));line(p(37,44,L1),p(37,20,3.3),p(37,-3));
  // over the edge where the barrier is missing: one way only
  J.push([n(...p(70,0,L1)),n(...p(86,0)),1],[n(...p(24,44,L1)),n(...p(24,58)),1]);line(p(10,44,L1),p(24,44,L1),p(37,44,L1))}
 tangle.web={N,J}}

// ---- eight blocks of an old industrial quarter, square streets, alleys between the buildings
const foundry={name:'Foundry Row',line:'Eight blocks of warehouses, and nobody clocking in',city:1,walls:[[1,0,132],[D,D,166],[0,1,114],[-D,D,166],[-1,0,132],[-D,-D,166],[0,-1,114],[D,-D,166]],
  floor(x,z,out){return bank(out)*.12+mound(x,z,-101,84,9,1.5)},
  build(t){const{box,post}=t,{deck,fence,hall,bld,cars}=kit('foundry',t),con=(x,z,yaw,n=1,c=0)=>box('box'+c,x,z,1.3,6.1,0,2.7*n,2.7*n,yaw,{n});
    // south west: a warehouse to drive through, an alley, a brick one that is shut
    hall(-98,-68,13,25,0,9,{n:[[0,6]],s:[[0,6]],e:[[8,5]]},{st:'metal',no:11,hue:'#5f7f8a'});bld(-62,-68,13,25,12,{st:'brick',hue:'#8a4a38',top:'tank'});
    // south: the saw-tooth works, an alley, and the machine hall
    bld(0,-83,31,10,10,{st:'brick',hue:'#7a4034',top:'saw',stacks:1});hall(0,-53,31,10,0,8,{e:[[0,6]],w:[[0,6]],s:[[-14,5]],n:[[12,6]]},{st:'brick',no:12,hue:'#a06a48'});
    // south east: the truck terminal, with a dock you can drive along
    bld(80,-84,31,9,9,{st:'metal',hue:'#c8b27a',top:'vents',docks:1});box('quay',80,-70.5,23,4.5,-1,1.35);for(const q of[-1,1])box('quay',80+q*27,-70.5,4.5,4,-1,q>0?1.35:0,q>0?0:1.35,E);for(const x of[64,80,96])box('trl',x,-59.4,1.35,6.4,-.5,3.9);
    // west: the depot, one great hall. Its roof has a ramp up the side
    hall(-80,0,31,25,0,8.4,{e:[[0,7]],w:[[0,7]],n:[[0,7]],s:[[0,7]]},{st:'metal',no:21,hue:'#a8543a',deck:1});for(const x of[-15,15])for(const z of[-12,12])post('col',-80+x,z,.55,-1,8.4);
    deck(1,'z',-121,-111,-12,30,9,0);deck(1,'z',-121,-111,-24,-12,9);deck(1,'x',-111,-49,-25,25,9,9,{ghost:1});
    // the middle: a building site, two floors poured and a ramp to each
    deck(1,'x',-31,-4,13,25,0,5.6,{k:'slab'});deck(1,'x',-4,20,13,25,5.6,5.6,{k:'slab'});deck(1,'x',-28,31,-25,13,5.6,5.6,{k:'slab'});deck(1,'x',-4,22,-25,-13,11.2,5.6,{k:'slab'});deck(1,'x',-28,-4,-25,13,11.2,11.2,{k:'slab'});
    for(const x of[-27,-14,0,14,29.6])for(const z of[-23.6,-6,11.4])if(!(x===29.6&&z===11.4||x===-14&&z===11.4||x===0&&z===-23.6))post('col',x,z,.55,-1,4.9);for(const[x,z]of[[-27,11.4],[-5,11.4],[-27,-6],[-5,-6],[-27,-23.6]])post('col',x,z,.5,5.6,10.5);post('col',14,23.6,.55,-1,4.9);post('crane',27,20,1.6,-1,40);
    box('kick',-24,-2,6,4,11.2,11.2,12.5,-E);for(const[a,b]of[[-31,-8],[8,31]])box('hoard',(a+b)/2,-24.75,(b-a)/2,.2,-.5,2.3);
    // east: the foundry. Furnace along one wall, room to pass
    hall(80,8,31,17,0,10,{e:[[-6,7]],w:[[-6,7]],s:[[0,7]]},{st:'brick',no:22,hue:'#6e4038',stacks:1,door:6});box('furn',80,17.5,12,7,-1,7);
    // north west: the freight yard
    for(const[x,z,k]of[[-101,62,0],[-85.2,62,1],[-61,78,2],[-76.8,78,3]])box('wagon',x,z,1.5,7.3,-.5,k===1?1.25:3.9,k===1?1.25:3.9,E,{w:k});con(-58,92,E,2,0);con(-100,88,E,1,2);box('kick',-72.3,62,5,5.6,0,0,1.6,-E);
    // north: two warehouses and the alley between them
    bld(-18,68,13,25,12.5,{st:'brick',hue:'#94573c',top:'tank'});hall(18,68,13,25,0,8.6,{n:[[0,6]],s:[[0,6]],w:[[-6,5]]},{st:'metal',no:32,hue:'#6f8a5a'});
    // north east: cold storage round a yard
    bld(98,68,13,25,10,{st:'metal',hue:'#b8c4c4',top:'vents'});box('quay',81,68,4,16,-1,1.35);for(const q of[-1,1])box('quay',81,68+q*20.5,4,4.5,-1,q>0?1.35:0,q>0?0:1.35);box('trl',70.4,68,1.35,6.4,-.5,3.9,3.9,E);post('tank',57,86,5.5,-1,9);
    cars(47.6,-84,0,['lastfare']);cars(-32.6,60,0,['warhorse']);cars(32.6,82,0,['tensile']);cars(-47.5,-86,0,['lastfare']);cars(-90,-41.4,E,['tensile']);cars(-6,-41.4,E,['lastfare']);cars(-10,95,E,['warhorse']);cars(68,-20,.2,['tensile','lastfare']);cars(100,-22,-.15,['warhorse','tensile']);
    fence([[-49,0,14],[-28,-2,6.5,11.2],[31,-2,7],[-4,-6,5,11.2],[-80,-25,8]])},
  barrels:[[-79,-56],[-81,-80],[-12,-66],[18,-70],[53,-50],[107,-50],[-60,8],[-100,-14],[4,-14],[20,6],[56,-16],[106,14],[-90,70],[-70,86],[-2,80],[2,54],[66,50],[74,90]],
  spots:[[-40,0],[-40,-34],[40,-34],[40,0],[40,34],[-40,34],[0,34],[0,-34],[80,-34],[80,34],[-80,34],[-80,-34],[-40,-68],[40,-68],[40,68],[-40,68],[120,0],[120,-68],[120,68],[120,34],[120,-34],[-120,-68],[-120,68],[-120,-40],[0,102],[-80,102],[80,102],[40,102],[-40,102],[0,-102],[-80,-102],[80,-102],[40,-102],[-40,-102],[-80,-68],[0,-68],[0,68],[-98,-68],[18,-53],[-80,0],[80,2],[18,68],[-60,0,10],[-100,0,10],[-80,14,10],[22,-4,7],[10,4,7],[-16,-16,13],[-14,6,13],[80,-70.5,2],[81,68,2]],
  stunts:[[[-40,19],[-28,19],[-6,19],[10,18],[24,4],[27,-14],[18,-19],[-6,-19],[-12,-8],[-20,-2],[-34,-2],[-60,-2],[-80,0]],[[-116,42],[-116,28],[-116,-18],[-98,-18],[-80,0],[-50,0],[-38,0]],[[-98,-34],[-98,-68],[-98,-102]],[[18,34],[18,68],[18,102]],[[34,-53],[0,-53],[-36,-53]]]};
{const N=[[-38,19,0],[-4,19,5.6],[8,17,5.6],[22,2,5.6],[27,-15,5.6],[20,-19,6],[-7,-19,11.2],[-12,-4,11.2],[-116,38,0],[-116,28,0],[-116,-18,9],[-100,-18,9],[-80,0,9],[-60,0,9],[-40,0,0],[38,-2,0]],J=[[0,1],[1,2],[2,3],[3,4],[4,5],[5,6],[6,7],[8,9],[9,10],[10,11],[11,12],[12,13],[13,14,1],[3,15,1]];foundry.web={N,J}}
export const MAPS={kiln,breaker,deadstick,whiteout,tangle,foundry},MAPKEYS=Object.keys(MAPS);
