// Playing together. One player hosts; everyone else connects straight to that browser with PeerJS (p2p.js). On a Claude page, where
// browsers may not connect directly, the same messages travel over Claude's live rooms instead.
// Everyone publishes the state of the cars they move, plus a short list of recent events, numbered so none is missed or played twice.
import {P2P} from './p2p.js';
export const MAX=8;const r2=v=>Math.round(v*100)/100,r3=v=>Math.round(v*1000)/1000;
export const packCar=(b,hp,fl,sel,ar=0)=>[...b.p.toArray().map(r2),...b.q.toArray().map(r3),...b.v.toArray().map(r2),r2(b.st||0),Math.round(hp),fl,sel,Math.round(ar)];
const LEN=15,num=(a,n)=>Array.isArray(a)&&a.length===n&&a.every(Number.isFinite);
export class Net{
  constructor(){this.lobby=null;this.room=null;this.status='wait';this.peers=new Map;this.t0=0;this.seq=0;this.log=[];this.buf={};this.onChange=()=>{};this.onEvent=()=>{};this.onGone=()=>{};this.turn=0}
  async start(){let R=null;try{R=window.claude?.use?await window.claude.use('room'):window.RTCPeerConnection?new P2P:null}catch(e){}this.lobby=R;this.status=R?'ready':'off';if(R)R.onPeers(()=>this.onChange(),()=>{this.status='off';this.onChange()});this.onChange()}
  wake(){if(this.lobby?.p2p)this.lobby.wake()}
  sleep(){if(this.lobby?.p2p&&!this.room)this.lobby.sleep()}
  get finding(){return this.lobby?.p2p?this.lobby.state:this.lobby?'on':'off'}
  static clean(c){return String(c||'').toUpperCase().replace(/[^A-Z0-9]/g,'').slice(0,4)}
  enter(c,mode){const n='s-'+c.toLowerCase();return this.lobby.p2p?this.lobby.join(n,mode):this.lobby.join(n)}
  others(rm){return rm.peers().filter(p=>p.kind==='viewer'&&!p.sameTab)}
  async host(pub){if(!this.lobby)return'off';const k=++this.turn,A='ABCDEFGHJKMNPQRSTUVWXYZ23456789';for(let i=0;i<5;i++){let c='';for(let j=0;j<4;j++)c+=A[Math.floor(Math.random()*A.length)];let rm;try{rm=await this.enter(c,'new')}catch(e){if(e.code==='taken')continue;return'fail'}if(!this.lobby.p2p)await new Promise(r=>setTimeout(r,800));if(k!==this.turn){rm.leave();return'left'}if(this.others(rm).length){rm.leave();continue}this.pub=pub;this.wake();this.open(rm,c,Date.now());return'ok'}return'fail'}
  async join(c){if(!this.lobby)return'off';c=Net.clean(c);if(c.length!==4)return'short';const k=++this.turn;let rm;try{rm=await this.enter(c,'old')}catch(e){return['none','full'].includes(e.code)?e.code:'fail'}
    let o=[];for(let i=0;i<16;i++){await new Promise(r=>setTimeout(r,200));if(k!==this.turn){rm.leave();return'left'}o=this.others(rm).filter(p=>+p.presence.t0);if(o.length&&i>3)break}if(!o.length){rm.leave();return'none'}if(o.length>=MAX){rm.leave();return'full'}this.pub=true;this.open(rm,c,Math.max(Date.now(),...o.map(p=>+p.presence.t0+1)));if(this.lobby.p2p)this.lobby.sleep();return'ok'}
  open(rm,c,t0){this.code=c;this.room=rm;this.t0=t0;this.peers.clear();this.log=[];this.off=rm.onPeers(()=>this.sync(),()=>{this.drop();this.onGone()});rm.presence({t0,...this.buf}).catch(()=>{});this.onChange()}
  drop(){this.room=null;this.peers.clear();this.code='';this.ad='';this.lobby?.presence({L:null}).catch(()=>{});this.onChange()}
  leave(){this.turn++;const rm=this.room;this.off?.();if(rm&&rm!==this.lobby)rm.leave();this.drop()}
  get hostId(){let b=[this.t0,'',null];for(const[id,o]of this.peers){const t=+o.d.t0||9e15;if(t<b[0]||t===b[0]&&id<(this.me||'~')&&(!b[2]||id<b[1]))b=[t,id,id]}return b[2]} // null when it is you
  get isHost(){return!this.room||this.hostId===null}
  sync(){if(!this.room)return;const now=performance.now(),seen=new Set;let ch=0;
    for(const p of this.room.peers()){if(p.kind!=='viewer')continue;if(p.sameTab){this.me=p.peer;continue}const d=p.presence||{},i=d.i;if(!+d.t0||!i||typeof i!=='object'||!/^[a-z0-9]{4}$/.test(i.i)||seen.size>=MAX-1)continue;seen.add(p.peer);let o=this.peers.get(p.peer);if(!o){this.peers.set(p.peer,o={id:p.peer,off:1e18,last:-1,seq:null,cars:new Map});ch=1}if(JSON.stringify(o.d?.i)!==JSON.stringify(i))ch=1;o.d=d;
      const s=d.s;if(Array.isArray(s)&&Number.isFinite(s[0])&&s[0]!==o.last){if(s[0]<o.last)o.off=1e18;o.last=s[0];o.off=Math.min(o.off+.25,now-s[0]);o.at=now;for(const c of s.slice(1,9))if(Array.isArray(c)&&typeof c[0]==='string'&&num(c.slice(1),LEN)){let q=o.cars.get(c[0]);if(!q)o.cars.set(c[0],q=[]);q.push({t:s[0],s:c.slice(1)});if(q.length>20)q.shift()}}
      const e=d.e;if(o.seq===null)o.seq=Array.isArray(e)?Math.max(0,...e.map(x=>+x?.[0]||0)):0;else if(Array.isArray(e)){for(const x of e)if(Array.isArray(x)&&x[0]>o.seq){o.seq=x[0];try{this.onEvent(x.slice(1),o)}catch(er){console.error('event',x[1],er)}}}}
    for(const k of this.peers.keys())if(!seen.has(k)){this.peers.delete(k);ch=1}if(ch)this.onChange()}
  put(p){Object.assign(this.buf,p);if(this.room)this.room.presence(p).catch(()=>{})}
  say(...a){if(!this.room)return;this.log.push([++this.seq,...a.map(v=>typeof v==='number'?r2(v):v)]);if(this.log.length>44)this.log.shift();this.dirty=true}
  flush(){if(this.dirty){this.dirty=false;this.put({e:this.log})}}
  // where a car was a moment ago, smoothly. o: the peer that moves it
  sample(o,id){const b=o.cars.get(id);if(!b?.length)return null;const t=performance.now()-o.off-110;let i=b.length-1;while(i>0&&b[i].t>t)i--;const A=b[i].s,B=b[i+1]?.s;
    if(B){const u=Math.max(0,Math.min(1,(t-b[i].t)/(b[i+1].t-b[i].t||1)));if(Math.hypot(A[0]-B[0],A[2]-B[2])>14)return B;let dot=0;for(let k=3;k<7;k++)dot+=A[k]*B[k];return A.map((a,k)=>k>10?B[k]:k>2&&k<7&&dot<0?a+(-B[k]-a)*u:a+(B[k]-a)*u)}
    const dt=Math.max(0,Math.min(.25,(t-b[i].t)/1000)),r=A.slice();r[0]+=A[7]*dt;r[1]+=A[8]*dt*.5;r[2]+=A[9]*dt;return r}
  advertise(name,mode,at){if(!this.lobby)return;const on=this.room&&this.isHost&&this.pub;
    // whoever hosts keeps the room on the list, also after taking over from somebody who left
    if(on&&this.lobby.p2p&&!['on','wait'].includes(this.lobby.state)&&!(performance.now()-this.woke<15000)){this.woke=performance.now();this.wake()}
    const L=on?{c:this.code,n:name,p:this.peers.size+1,m:mode,a:at}:null,k=JSON.stringify(L);if(k!==this.ad){this.ad=k;this.lobby.presence({L}).catch(()=>{})}}
  list(){if(!this.lobby)return[];const o=[],seen=new Set;for(const p of this.lobby.peers()){const L=p.presence?.L;if(p.sameTab||p.kind!=='viewer'||!L||typeof L!=='object')continue;const c=Net.clean(L.c);if(c.length!==4||seen.has(c))continue;seen.add(c);o.push({code:c,name:String(L.n||'Driver').slice(0,14),n:Math.max(1,Math.min(MAX,L.p|0)),mode:L.m===1?1:0,at:L.a|0})}return o}
}
