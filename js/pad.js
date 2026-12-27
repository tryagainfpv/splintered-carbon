// Controllers. Every connected device is listened to at the same time, so a radio, a wheel or a phantom controller can't get in the way.
// A button that was already down when a device showed up is ignored until it is let go. An axis counts only once it has moved from where it rested.
const seen=new Map,NAMES=['A','B','X','Y','LB','RB','LT','RT','View','Menu','L3','R3','up','down','left','right','Guide'];let was=[];
export const pad={on:false,b:[],hit:[],x:0,y:0,rx:0,ry:0,blocked:false,why:'',list:[],now:''};
const raw=(g,i)=>{const b=g.buttons[i];return b?typeof b==='number'?b:Math.max(b.value||0,b.pressed?1:0):0};
const policy=()=>{try{const p=document.permissionsPolicy||document.featurePolicy;return p?p.allowsFeature('gamepad'):true}catch(e){return true}};
function device(g){const key=g.index+g.id;let d=seen.get(key);const std=g.mapping==='standard';
  if(!d)seen.set(key,d={down:new Set,rest:[...g.axes],live:[],used:false,std});
  if(!d.init){d.init=1;for(let i=0;i<g.buttons.length;i++)if(raw(g,i)>.5)d.down.add(i)}
  const b=[];for(let i=0;i<Math.min(17,g.buttons.length);i++){const v=raw(g,i);if(d.down.has(i)){if(v<.4)d.down.delete(i);b[i]=0}else b[i]=v;if(b[i]>.5)d.used=true}
  const ax=i=>{const v=g.axes[i]||0;if(!d.live[i]&&(Math.abs(v-d.rest[i])>.25||Math.abs(d.rest[i])<.2))d.live[i]=true;return d.live[i]?v:0};
  if(!std&&g.axes.length>9){const h=g.axes[9];if(h>=-1.01&&h<=1.01&&Math.abs(h-d.rest[9])>.05){const k=Math.round((h+1)*3.5);if(k===0||k===1||k===7)b[12]=1;if(k>=1&&k<=3)b[15]=1;if(k>=3&&k<=5)b[13]=1;if(k>=5&&k<=7)b[14]=1}}
  // sticks of a device the browser has no layout for count only after one of its buttons has been used
  const a=std||d.used?[ax(0),ax(1),ax(2),ax(3)]:[0,0,0,0];return{b,a}}
export function poll(){let L=[];pad.blocked=false;try{L=[...(navigator.getGamepads?.()||[])].filter(g=>g&&g.connected!==false)}catch(e){pad.blocked=true}if(!L.length&&!pad.blocked&&!policy())pad.blocked=true;
  const B=new Array(17).fill(0),A=[0,0,0,0];pad.list=L.map(g=>g.id.replace(/\s*\(.*$/,'').slice(0,34)||'Controller '+g.index);
  for(const g of L){const d=device(g);d.b.forEach((v,i)=>{if(v>B[i])B[i]=v});d.a.forEach((v,i)=>{if(Math.abs(v)>Math.abs(A[i]))A[i]=v})}
  for(const k of seen.keys())if(!L.some(g=>g.index+g.id===k))seen.delete(k);
  pad.on=L.length>0;pad.b=B;pad.hit=B.map((v,i)=>v>.5&&!was[i]);was=B.map(v=>v>.5);[pad.x,pad.y,pad.rx,pad.ry]=A;
  pad.now=[...NAMES.filter((n,i)=>B[i]>.3),...(Math.hypot(A[0],A[1])>.3?['stick']:[])].join(' + ');return pad}
