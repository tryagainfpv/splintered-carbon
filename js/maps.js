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
    for(const x of[-8.6,8.6])for(const z of[-8.6,8.6])box('steel',x,z,.8,.8,-8,3);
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
export const MAPS={kiln,breaker},MAPKEYS=['kiln','breaker'];
