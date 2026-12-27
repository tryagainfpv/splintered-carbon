// Close pictures:  node tests/close.mjs <name> <out> <st> <lean> az,el,dist,x,y,z ...
import {launch,open,srv} from './drv.mjs';import {execFileSync} from 'child_process';const b=await launch(),p=await open(b,'/tests/sheet.html',{viewport:{width:1500,height:860}});await p.waitForFunction('window.done',null,{timeout:90000});
const[,,k,out,st,lean,...v]=process.argv,f=[];await p.evaluate(([k,st,lean])=>car(k,{st:+st,lean:+lean}),[k,st,lean]);for(const[i,s]of v.entries()){const[a,e,d,x,y,z]=s.split(',').map(Number);await p.evaluate(([a,e,d,at])=>view(a,e,d,at),[a,e,d,[x,y,z]]);f.push(`shots/_c${i}.png`);await p.screenshot({path:f[i]})}
execFileSync('python3',['-c',`from PIL import Image
import sys
f=sys.argv[2:];n=len(f);W=Image.new('RGB',(1800,516*((n+1)//2)))
for i,k in enumerate(f):W.paste(Image.open(k).convert('RGB').resize((900,516)),((i%2)*900,(i//2)*516))
W.save(sys.argv[1],quality=90)`,out,...f]);await b.close();srv.close();
