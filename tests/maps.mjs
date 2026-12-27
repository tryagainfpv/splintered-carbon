// Pictures of an arena from fixed points:  node tests/maps.mjs <kiln|breaker|deadstick|whiteout> <out> x,y,z,tx,ty,tz ...
import {launch,open,srv} from './drv.mjs';import {execFileSync} from 'child_process';const b=await launch(),p=await open(b,'/index.html',{viewport:{width:1200,height:675}});await p.waitForFunction('window.G&&G.ready',null,{timeout:180000}).catch(e=>console.log(p.errs));const[,,k,out,...v]=process.argv,f=[];
await p.evaluate(k=>{G.hold=true;document.getElementById('a'+['kiln','breaker','deadstick','whiteout'].indexOf(k)).click();document.getElementById('solo').click();for(let i=0;i<200;i++)G.frame(1/60,false);document.getElementById('hud').style.display='none'},k);
for(const[i,s]of v.entries()){await p.evaluate(a=>{const c=G.cam;c.clearViewOffset?.();c.fov=66;c.updateProjectionMatrix();c.position.set(a[0],a[1],a[2]);c.lookAt(a[3],a[4],a[5]);c.updateMatrixWorld();G.fx.shake=0;G.post.render(G.scene,c)},s.split(',').map(Number));f.push(`shots/_m${i}.png`);await p.screenshot({path:f[i],timeout:90000})}
execFileSync('python3',['-c',`from PIL import Image
import sys
f=sys.argv[2:];W=Image.new('RGB',(1800,506*((len(f)+1)//2)))
for i,k in enumerate(f):W.paste(Image.open(k).convert('RGB').resize((900,506)),((i%2)*900,(i//2)*506))
W.save(sys.argv[1],quality=88)`,out,...f]);console.log(p.errs.slice(0,4),await p.evaluate(()=>G.R.info.render.triangles));await b.close();srv.close();
