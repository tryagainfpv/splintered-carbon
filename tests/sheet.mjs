// Photographs a vehicle all round:  node tests/sheet.mjs <name> [quick]
import {launch,open,srv} from './drv.mjs';import {execFileSync} from 'child_process';const b=await launch(),p=await open(b,'/tests/sheet.html',{viewport:{width:1500,height:860}});await p.waitForFunction('window.done',null,{timeout:90000});
const V={f34:[38,17],side:[90,3],r34:[215,18],front:[0,4],rear:[180,4],top:[90,80]};for(const k of process.argv.slice(2)){const L=await p.evaluate(k=>{car(k);const b=CARS[k].s.box;return[b[1][2]-b[0][2],b[1][1]]},k);const D=Math.max(L[0]*1.75,L[1]*3.1);const f=[];for(const v in V){await p.evaluate(([a,e,D,y,k])=>{const b=CARS[k].s.box;view(a,e,D,[0,y,(b[0][2]+b[1][2])/2])},[...V[v],v==='front'||v==='rear'?D*.72:D,L[1]*.45,k]);await p.screenshot({path:`shots/v-${k}-${v}.png`});f.push(`shots/v-${k}-${v}.png`)}
execFileSync('python3',['-c',`from PIL import Image
import sys
f=sys.argv[2:];W=Image.new('RGB',(1500,1290))
for i,k in enumerate(f):W.paste(Image.open(k).convert('RGB').resize((750,430)),((i%2)*750,(i//2)*430))
W.save(sys.argv[1],quality=90)`,`shots/v-${k}.jpg`,...f])}await b.close();srv.close();
