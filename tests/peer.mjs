// Three real browsers joined by PeerJS, with a local copy of its introduction service.
import {launch,open,srv} from './drv.mjs';import {PeerServer} from 'peer';
const port=9147;PeerServer({port,host:'127.0.0.1',path:'/'});const b=await launch(),w=ms=>new Promise(r=>setTimeout(r,ms));let bad=0;const ok=(n,c,x='')=>{if(!c)bad++;console.log(c?'ok  ':'FAIL',n,x===''?'':JSON.stringify(x))};
const until=async(p,f,ms=25000)=>{const t=Date.now();for(;;){if(await p.evaluate(f).catch(()=>0))return true;if(Date.now()-t>ms)return false;await w(150)}};
const start=async n=>{const p=await open(b,'/index.html',{viewport:{width:640,height:360}},`window.PEER_OPTS={host:'127.0.0.1',port:${port},path:'/',secure:false,config:{iceServers:[]}};localStorage.setItem('splintered-carbon',JSON.stringify({name:'${n}',car:'${{Ana:'ripsaw',Ben:'veil',Cy:'oldmisery'}[n]}',q:0,vol:0}))`);await p.waitForFunction('window.G&&G.ready',null,{timeout:120000});await p.evaluate(()=>{G.hold=true;let l=performance.now();setInterval(()=>{const t=performance.now();let d=Math.min(.25,(t-l)/1000);l=t;while(d>0){G.frame(Math.min(.034,d),false);d-=.034}},34)});return p};
const click=(p,i)=>p.evaluate(i=>document.getElementById(i).click(),i),info=p=>p.evaluate(()=>({host:G.net.isHost,n:G.list.length,hum:G.list.filter(f=>!f.bot).map(f=>f.name).sort().join(),mode:G.mode,left:Math.round(G.left)}));
const A=await start('Ana'),B=await start('Ben'),C=await start('Cy');
await click(C,'find');await click(A,'host');ok('Ana hosts',await until(A,()=>G.net.room&&G.me));const code=await A.evaluate('G.net.code');
ok('Cy sees it listed',await until(C,()=>document.querySelector('#ll button')),await C.evaluate(()=>document.getElementById('ll').textContent));
await click(B,'find');await B.evaluate(()=>{document.getElementById('code').value='ZZZZ';document.getElementById('joinc').click()});ok('wrong code is explained',await until(B,()=>/No lobby/.test(document.getElementById('ls').textContent)));
await B.evaluate(c=>{document.getElementById('code').value=c.toLowerCase();document.getElementById('joinc').click()},code);ok('Ben joins by code',await until(B,()=>G.net.room&&G.list.length===8));
await C.evaluate(()=>document.querySelector('#ll button').click());ok('Cy joins from the list',await until(C,()=>G.net.room&&G.list.length===8));await w(2500);
const I=await Promise.all([A,B,C].map(info));ok('same eight everywhere',I.every(i=>i.n===8&&i.hum==='Ana,Ben,Cy'),I);ok('one host',I.filter(i=>i.host).length===1);
// quiet the bots so the duel can be measured
await A.evaluate(()=>{G.think=()=>{};for(const f of G.list)if(f.bot){f.back=1e9;f.dead=true}});
const put=(p,x,z,y)=>p.evaluate(([x,z,y])=>{const m=G.me;m.dead=false;m.back=0;m.reset();m.safe=0;m.hp=m.max;m.m.root.visible=true;m.b.place(x,z,y);m.am={seek:9,fire:9,ammo:3,rail:6,mine:9}},[x,z,y]);
await put(A,52,-40,0);await put(B,52,-22,1.5);await put(C,-60,-30,0);await w(900);
const d=await A.evaluate(()=>{const f=G.list.find(f=>f.name==='Ben');return[f.dead,f.b.p.toArray().map(Math.round)]});ok('Ana sees Ben in place',!d[0]&&Math.hypot(d[1][0]-52,d[1][2]+22)<2,d);
await A.evaluate(()=>dispatchEvent(new KeyboardEvent('keydown',{code:'KeyJ'})));await w(1200);await A.evaluate(()=>dispatchEvent(new KeyboardEvent('keyup',{code:'KeyJ'})));await w(500);const hp=await B.evaluate('G.me.hp');ok('bullets cross the network',hp<240,hp);
await A.evaluate(()=>{G.me.sel='rail';dispatchEvent(new KeyboardEvent('keydown',{code:'KeyK'}))});await w(250);await A.evaluate(()=>dispatchEvent(new KeyboardEvent('keyup',{code:'KeyK'})));await w(1500);const h2=await B.evaluate('[G.me.dead,G.me.hp]');ok('rail gun crosses',h2[0]||h2[1]<hp-30,h2);
await A.evaluate(()=>{const t=G.list.find(f=>f.name==='Ben');for(let i=0;i<4;i++)G.deal(G.me,t,99,'rail'+i)});await w(900);const sc=await Promise.all([A,B,C].map(p=>p.evaluate(()=>G.list.filter(f=>!f.bot).map(f=>f.name+':'+G.score(f.id).join('-')).sort().join(' '))));ok('the wreck is scored the same for all',sc[0].includes('Ana:1-0')&&sc.every(s=>s===sc[0]),sc);
ok('Ben comes back',await until(B,()=>!G.me.dead,9000));
await A.evaluate(()=>G.begin(1));await w(2500);const tm=await Promise.all([A,B,C].map(p=>p.evaluate(()=>G.list.map(f=>f.id+f.team).sort().join())));ok('teams agree',tm.every(t=>t===tm[0]),tm[0]);
await click(A,'leave');ok('Ana leaves and someone else hosts',await until(B,()=>!G.list.some(f=>f.name==='Ana')&&G.list.length===8)&&await until(C,()=>!G.list.some(f=>f.name==='Ana')&&G.list.length===8));await w(2500);const J=await Promise.all([B,C].map(info));ok('one host again, bots alive',J.filter(i=>i.host).length===1&&await until(B,()=>G.list.filter(f=>f.bot&&!f.dead).length>3)&&await until(C,()=>G.list.filter(f=>f.bot&&!f.dead).length>3),J);
ok('no errors',[A,B,C].every(p=>!p.errs.length));console.log(bad?bad+' failed':'all passed');await b.close();srv.close();process.exit(bad?1:0);
