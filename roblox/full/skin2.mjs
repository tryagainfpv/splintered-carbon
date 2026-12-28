// Paints every car's sheet with the browser's own paint, and notes the place and facing of every dot. -> out/skin/<car>_{paint,place,face}.raw
import {launch,open,srv} from './drv.mjs';import fs from 'fs';const O='/home/claude/rbx/full/out/skin/';const cars=process.argv.slice(2);
const b=await launch(),p=await open(b,'/index.html',{viewport:{width:320,height:200}},`localStorage.setItem('splintered-carbon',JSON.stringify({at:0,q:0}))`);await p.waitForFunction('window.G&&G.ready',null,{timeout:180000});
await p.route('**/uv/**',r=>r.fulfill({contentType:'application/octet-stream',body:fs.readFileSync(O+r.request().url().split('/uv/')[1])}));
await p.exposeFunction('keep',(n,s)=>{fs.writeFileSync(O+n,Buffer.from(s,'base64'))});
for(const c of cars.length?cars:JSON.parse(fs.readFileSync('/home/claude/rbx/full/out/specs.json')).order){const r=await p.evaluate(async key=>{G.hold=true;const T=await import('three'),C=await import('/js/cars.js'),R=G.R,V=T.Vector3,W=2048;const gl=R.getContext();if(gl.getParameter(gl.MAX_TEXTURE_SIZE)<W)return'small';
 const cam=new T.OrthographicCamera(-1,1,1,-1,-1,1);cam.position.set(0,2500,0);cam.updateMatrixWorld();const only=new T.Scene;only.add(new T.HemisphereLight('#fff','#fff',1));
 const end='gl_Position=vec4(at2*2.-1.,0.,1.);}';
 const flat=m=>{const M=m.clone();M.onBeforeCompile=s=>{m.onBeforeCompile.call(m,s);s.uniforms.uGloss={value:0};s.uniforms.uRimC={value:new V};s.uniforms.uStreak={value:new V};s.vertexShader='attribute vec2 at2;\n'+s.vertexShader.replace(/\}\s*$/,end);s.fragmentShader=s.fragmentShader.replace('#include <opaque_fragment>','gl_FragColor=vec4(diffuseColor.rgb,gG);return;')};M.customProgramCacheKey=()=>'skin'+m.customProgramCacheKey();M.side=T.DoubleSide;return M};
 const raw=k=>new T.ShaderMaterial({side:T.DoubleSide,vertexShader:'attribute vec2 at2;varying vec3 q;void main(){q='+k+';'+end,fragmentShader:'varying vec3 q;void main(){gl_FragColor=vec4(q,1.);}'});
 const M=new C.CarModel(key),done=new Set,count={},L=[];
 for(const m of M.meshes){if(done.has(m.geometry))continue;done.add(m.geometry);const k=Object.keys(M.g).find(k=>(M.g[k]||[]).includes(m.geometry));if(!(k in count))count[k]={n:0,uv:new Float32Array(await(await fetch('/uv/'+key+'_'+k+'.uv')).arrayBuffer())};
  const g=m.geometry.index?m.geometry.toNonIndexed():m.geometry.clone(),n=g.attributes.position.count,U=count[k].uv.slice(count[k].n*2,(count[k].n+n)*2);count[k].n+=n;for(let i=0;i<U.length;i+=2){U[i+1]=U[i+1]<-5?U[i+1]:1-U[i+1]}
  // corners that belong to no sheet are folded onto one spot outside it
  g.setAttribute('at2',new T.Float32BufferAttribute(U,2));for(const a of['skinIndex','skinWeight'])if(g.attributes[a])g.deleteAttribute(a);L.push([k,g,m.material])}
 const b64=u=>{let s='';const a=new Uint8Array(u.buffer,u.byteOffset,u.byteLength);for(let i=0;i<a.length;i+=32768)s+=String.fromCharCode.apply(null,a.subarray(i,i+32768));return btoa(s)};
 for(const[name,f]of[['paint',m=>flat(m)],['place',()=>raw('position')],['face',()=>raw('normal')]]){const rt=new T.WebGLRenderTarget(W,W,{type:T.FloatType,minFilter:T.NearestFilter,magFilter:T.NearestFilter});R.setRenderTarget(rt);R.setClearColor(0,0);R.clear();const ac=R.autoClear;R.autoClear=false;for(const[k,g,m]of L){const o=new T.Mesh(g,f(m));o.frustumCulled=false;only.add(o);R.render(only,cam);only.remove(o)}R.autoClear=ac;
  // half the rows at a time
  for(let y=0;y<4;y++){const px=new Float32Array(W*W);R.readRenderTargetPixels(rt,0,y*W/4,W,W/4,px);await keep(`${key}_${name}${y}.raw`,b64(px))}R.setRenderTarget(null);rt.dispose()}
 const out=Object.fromEntries(Object.entries(count).map(([k,v])=>[k,v.n*2===v.uv.length]));M.dispose();return out},c);console.log(c,JSON.stringify(r),p.errs.slice(0,3))}
await b.close();srv.close();process.exit()
