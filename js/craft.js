// The aircraft (models/aircraft.py), painted and put together: whole ones that fly over, and wrecks made from the same parts.
import * as THREE from 'three';
import {MODELS,geo} from './models.js';
import {toon} from './toon.js';
import {N2} from './noise.js';
const V=THREE.Vector3;
// paint, from the place on the aircraft itself. wear: 0 looked after, 1 years in the weather. burn: x is where the fire was along the body, y how far it reached
const CAMO=[
 // the fighter: hard-edged splinters of slate and blue-grey, pale below
 `float s1=step(.5,fract(p.z*.17+p.x*.21+.3*step(.5,fract(p.z*.31-p.x*.12)))),s2=step(.62,fract(p.z*.23-abs(p.x)*.30+.15));c=mix(vec3(.205,.262,.315),vec3(.105,.150,.200),s1);c=mix(c,vec3(.335,.385,.415),s2*(1.-s1*.6));c=mix(c,vec3(.42,.455,.47),step(n.y,-.25));`,
 // the gunship: olive with brown-black clouds
 `float s1=ns(p*vec3(.9,.9,.55)+3.)*.7+ns(p*2.1)*.3;c=vec3(.170,.195,.090);c=mix(c,vec3(.095,.075,.050),step(.57,s1));c=mix(c,vec3(.265,.265,.135),step(s1,.36));`,
 // the lifter: dark green over sand
 `float s1=ns(p*vec3(.55,.7,.36)+7.)*.72+ns(p*1.5)*.28;c=mix(vec3(.105,.160,.095),vec3(.39,.315,.185),step(.52,s1));c=mix(c,vec3(.055,.085,.060),step(s1,.34));`,
 // the hauler: grey-green, darker below, a faded band
 `float s1=ns(p*vec3(.16,.2,.11)+2.)*.75+ns(p*.6)*.25;c=mix(vec3(.225,.255,.225),vec3(.155,.180,.160),step(.52,s1));c=mix(c,vec3(.33,.345,.32),step(n.y,-.35));`];
const AGE=`float sc=uS,k1=ns(p*3.1*sc),k2=ns(p*9.*sc),run=ns(vec3(p.x*2.6,p.y*.5,p.z*2.6)*sc+5.);
 c*=.94+.12*step(.5,h31(floor(p*vec3(.9,.9,.55)*sc+.5)));c=mix(c,c*.68,step(.66,run*.7+k1*.3)*(.35+.65*uW)*step(abs(n.y),.75));
 c=mix(c,vec3(.255,.115,.055),step(1.-.42*uW,k1*.6+k2*.4)*uW);c=mix(c,vec3(.50,.50,.48),step(.80,k1*.45+k2*.55)*step(.2,uW)*.8);c=mix(c,c*1.22+.015,step(.62,n.y)*step(.55,ns(p*1.3*sc+9.))*.8);
 if(uF.y>.01){float f=1.-abs(p.z-uF.x)/uF.y+(ns(p*1.6*sc)-.5)*.9+(k2-.5)*.25;c=mix(c,vec3(.115,.075,.060),step(.10,f));c=mix(c,vec3(.022,.020,.023),step(.34,f));}`;
const head=N2+'uniform float uW,uS;uniform vec2 uF;',U=(w,b,s)=>({uW:{value:w},uF:{value:new THREE.Vector2(...b)},uS:{value:s}});
const STYLE={jet:0,jetf:0,jetr:0,gunship:1,lifter:2,lifterf:2,liftert:2,haulf:3,haulr:3,haulw:3};
const G={};
function parts(key){if(G[key])return G[key];const m=MODELS[key],o={};for(const n in m.g){const l=n.split('~')[0],i=l.lastIndexOf('_'),part=l.slice(0,i),lay=l.slice(i+1);(o[part]=o[part]||[]).push([lay,geo(m,n,lay==='B'||lay==='GL'?null:c=>m.s.pal[c].map((v,k)=>v>1?v:Math.pow(v,2.2)))])}return G[key]={o,at:m.s.at||{}}}
let glass=null;const mats={};
function skin(key,wear,burn){const k=[STYLE[key],wear,burn].join();if(mats[k])return mats[k];const s=STYLE[key]===3?.45:1,u=()=>U(wear,burn,s);
  return mats[k]={B:toon({gloss:wear>.4?.25:.6,key:'air'+STYLE[key],head,colour:CAMO[STYLE[key]]+AGE,uniforms:u(),side:THREE.DoubleSide}),T:toon({vertexColors:true,lamps:1,gloss:.45,key:'airT',head,colour:'if(lit<.5){'+AGE+'}',uniforms:u(),side:THREE.DoubleSide})}}
// parts: names, or [name, {at,turn,mirror,to}] for one that has moved. A mirrored part is the same one on the other side
export function craft(key,{use=['f'],wear=0,burn=[0,0],hot=0,dark=0}={}){
  const P=parts(key),M=skin(key,wear,burn),g=new THREE.Group;glass=glass||toon({color:'#16242e',gloss:3,key:'airG'});g.userData.p={};
  for(const q of use){const[n,o={}]=Array.isArray(q)?q:[q],h=new THREE.Group;for(const[lay,ge]of P.o[n]||[]){if(lay==='L'&&!hot)continue;const m=new THREE.Mesh(ge,lay==='B'?M.B:lay==='GL'?glass:lay==='L'?new THREE.MeshBasicMaterial({color:'#ff9a4a'}):M.T);m.receiveShadow=true;m.userData.fine=lay==='T'||lay==='GL';m.castShadow=lay==='B'||n!=='f';h.add(m)}
    if(o.mirror)h.scale.x=-1;if(o.at)h.position.set(...o.at);if(o.turn)h.rotation.set(...o.turn,'YXZ');g.add(h);g.userData.p[o.as||n]=h}
  g.userData.at=P.at;return g}
const both=n=>[n,[n,{mirror:1,as:n+'2'}]];
export const JET=['f','hot',...both('wing'),...both('fin'),...both('stab')];
export const jet=o=>craft('jet',{use:JET,...o});
export const heli=(key,o={})=>{const a=MODELS[key].s.at;return craft(key,{use:['f','gear',['rot',{at:a.mast}],['tro',{at:a.tail}]],...o})};
export {both};
