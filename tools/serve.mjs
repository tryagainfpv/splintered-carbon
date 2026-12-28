// A small local web server:  node tools/serve.mjs [port]
import http from 'http';import fs from 'fs';import path from 'path';
const root=path.resolve(new URL('..',import.meta.url).pathname),ty={'.html':'text/html','.js':'text/javascript','.css':'text/css','.json':'application/json','.webp':'image/webp','.png':'image/png'};
export const serve=port=>http.createServer((q,r)=>{const f=path.join(root,decodeURIComponent(q.url.split('?')[0]).replace(/\/$/,'/index.html'));if(!f.startsWith(root)||!fs.existsSync(f)||!fs.statSync(f).isFile()){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':ty[path.extname(f)]||'application/octet-stream','cache-control':'no-store'});r.end(fs.readFileSync(f))}).listen(port);
if(process.argv[1]===new URL(import.meta.url).pathname){const p=+process.argv[2]||8080;serve(p);console.log('Open http://localhost:'+p)}
