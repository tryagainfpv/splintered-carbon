// Copies chosen car meshes out of a local Infini-Rally checkout into js/cardata.js. Reads only; never writes there.
//   node tools/extract.mjs <infini-rally folder> car car car car
import fs from 'fs';import zlib from 'zlib';
const[,,dir,...keys]=process.argv,src=fs.readFileSync(dir+'/js/modeldata.js','latin1'),qi=src.search(/['"`]/),b=Buffer.from(src.slice(qi+1,src.lastIndexOf(src[qi])),'base64'),buf=zlib.gunzipSync(b),hl=buf.readUInt32LE(0),h=JSON.parse(buf.subarray(4,4+hl)),B0=4+hl;
const out=[],bufs=[];let at=0;
for(const k of keys){const m=h.cars.find(c=>c.key===k),s=m.s,g={};for(const[n,q]of Object.entries(m.g)){if(/^mudflap|sun strip/.test(n))continue;const[vo,vn,io,ni]=q,a=buf.subarray(B0+vo,B0+vo+vn*14),i=buf.subarray(B0+io,B0+io+ni*2);g[n]=[at,vn,at+a.length,ni];bufs.push(a,i);at+=a.length+i.length}
  const pick={};for(const f of['zF','zR','fa','ra','W','tr','R','tw','roof','sill','arch','belt','rf','ext','rwR','gwR','cowl','at','ct','gw','rw','pal','lamp','arc'])pick[f]=s[f];out.push({key:k,g,s:pick})}
const hj=Buffer.from(JSON.stringify(out)),pad=Buffer.alloc((4-(hj.length%4))%4,32),L=Buffer.alloc(4);L.writeUInt32LE(hj.length+pad.length);
const z=zlib.gzipSync(Buffer.concat([L,hj,pad,...bufs]),{level:9});fs.writeFileSync(new URL('../js/cardata.js',import.meta.url),'// Car meshes from Infini-Rally, packed by tools/extract.mjs. gzip, then base64.\nexport default "'+z.toString('base64')+'";\n');console.log(keys.join(),(z.length/1e6).toFixed(2)+' MB',JSON.stringify(out[0].s.pal).slice(0,600));
