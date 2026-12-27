// Pictures of an aircraft:  node tests/craft.mjs <out> "<code that makes it from C>" y size az,el,dist,x,y,z ...
import {launch,open,srv} from './drv.mjs';import {execFileSync} from 'child_process';const b=await launch(),p=await open(b,'/tests/craft.html',{viewport:{width:1500,height:860}});await p.waitForFunction('window.done',null,{timeout:90000}).catch(()=>console.log(p.errs));
const[,,out,code,y,size,...v]=process.argv,f=[];await p.evaluate(([c,y,s])=>show(c,+y,+s),[code,y,size]);for(const[i,s]of v.entries()){const[a,e,d,x,yy,z]=s.split(',').map(Number);await p.evaluate(([a,e,d,at])=>view(a,e,d,at),[a,e,d,[x,yy,z]]);f.push(`/tmp/_k${process.pid}_${i}.png`);await p.screenshot({path:f[i]})}
execFileSync('python3',['-c',`from PIL import Image
import sys
f=sys.argv[2:];n=len(f);W=Image.new('RGB',(1800,516*((n+1)//2)))
for i,k in enumerate(f):W.paste(Image.open(k).convert('RGB').resize((900,516)),((i%2)*900,(i//2)*516))
W.save(sys.argv[1],quality=90)`,out,...f]);await b.close();srv.close();
