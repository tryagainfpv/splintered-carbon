import {launch,open,srv} from './drv.mjs';const b=await launch(),p=await open(b,'/tests/look.html');await p.waitForFunction('window.done',null,{timeout:90000});
const shot=async n=>{console.log(n,await p.evaluate('draw()'));await p.screenshot({path:'shots/'+n+'.png'})};
await p.evaluate('look([14,5,62],[-2,1,44]);adv(2)');await shot('a1');
await p.evaluate('look([-60,26,-92],[10,0,10]);adv(2)');await shot('a2');
await p.evaluate('look([26,4,-34],[0,-4,2]);adv(90)');await shot('a3');
await p.evaluate('look([12,4,60],[0,2.5,42]);fx.explode(0,.6,42,1.7);adv(5)');await shot('e1');await p.evaluate('adv(14)');await shot('e2');await p.evaluate('adv(32)');await shot('e3');
await b.close();srv.close();
