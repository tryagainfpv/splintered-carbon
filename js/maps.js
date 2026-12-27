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
export const MAPS={kiln,breaker,deadstick,whiteout},MAPKEYS=['kiln','breaker','deadstick','whiteout'];
