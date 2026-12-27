import fs from 'fs';import zlib from 'zlib';
const src=fs.readFileSync(process.argv[2]+'/js/modeldata.js','latin1');const b=Buffer.from(src.slice(src.search(/['"`]/)+1,src.lastIndexOf(src[src.search(/['"`]/)])),'base64'),buf=zlib.gunzipSync(b),hl=buf.readUInt32LE(0),h=JSON.parse(buf.subarray(4,4+hl));
for(const m of h.cars){const s=m.s;console.log(m.key,'W',s.W,'z',s.zR,s.zF,'roof',s.roof,'R',s.R,'tr',s.tr,'fa',s.fa,'ra',s.ra,'|',Object.entries(m.g).map(([k,v])=>k+':'+(v[3]/3|0)).join(' '))}
const m=h.cars.find(c=>c.key==='trophy');console.log(JSON.stringify({...m,g:0,gi:0,in:0}).slice(0,2500))
