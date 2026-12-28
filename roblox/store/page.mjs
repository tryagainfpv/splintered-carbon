import {launch} from '/home/claude/combat/tests/drv.mjs';import fs from 'fs';
const F=fs.readFileSync('/tmp/font/package/files/oswald-latin-700-normal.woff2').toString('base64'),I=f=>'data:image/jpeg;base64,'+fs.readFileSync(f).toString('base64');
const b=await launch(),p=await b.newPage();
const css=`@font-face{font-family:O;src:url(data:font/woff2;base64,${F})}body{margin:0;overflow:hidden;background:#000}#b{position:absolute;inset:0;background-size:cover}.t{position:absolute;font:700 100px/0.98 O;font-style:oblique 12deg;text-transform:uppercase;color:#F2E9D8;-webkit-text-stroke:var(--s) #1A0F1F;paint-order:stroke fill;letter-spacing:-.01em;white-space:nowrap}.t i{font-style:inherit;color:#FF4B2B}`;
async function pic(out,w,h,html){await p.setViewportSize({width:w,height:h});await p.setContent(`<style>${css}</style>${html}`);await p.evaluate(()=>document.fonts.load('700 50px O'));await p.waitForTimeout(150);await p.screenshot({path:out})}
const shade='<div style="position:absolute;inset:0;background:linear-gradient(to top,rgba(26,15,31,.88),rgba(26,15,31,0) 42%)"></div>';
await pic('Icon.png',512,512,`<div id=b style="background-image:url(${I('raw_kiln.jpg')});background-size:985px auto;background-position:-62px -20px"></div>${shade.replace('42%','55%')}<div class=t style="--s:14px;left:26px;bottom:20px;font-size:98px">Splintered<br><i>Carbon</i></div>`);
await pic('Picture 1 Kiln.png',1920,1080,`<div id=b style="background-image:url(${I('raw_kiln.jpg')})"></div>${shade}<div class=t style="--s:22px;left:80px;bottom:64px;font-size:190px">Splintered <i>Carbon</i></div>`);
let n=2;for(const[k,q]of[['breaker','Breaker Bay'],['whiteout','Whiteout'],['deadstick','Deadstick']])await pic(`Picture ${n++} ${q}.png`,1920,1080,`<div id=b style="background-image:url(${I('raw_'+k+'.jpg')})"></div>`);
const N={sharkbite:'Sharkbite',lastfare:'Last Fare',scorpion:'Scorpion',frostbite:'Frostbite Express',crusher:'Crusher 88',deadweight:'Deadweight',marrow:'Marrow'};
const Z={sharkbite:[1.35,52,54],lastfare:[1.35,52,54],scorpion:[1.3,50,50],frostbite:[1.12,52,46],crusher:[1.3,52,50],deadweight:[1.25,54,50],marrow:[1.35,52,54]};
for(const k in N){const[z,x,y]=Z[k];await pic(`Pass ${N[k]}.png`,512,512,`<div id=b style="background-image:url(${I('../test/shot_car_'+k+'.jpg')});background-size:${z*100}%;background-position:${x}% ${y}%"></div>`)}
await b.close();process.exit()
