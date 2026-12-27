"""Packs finished vehicles into js/cardata.js, and aircraft into js/craftdata.js.  python3 pack.py <folder of .npz> [craft]"""
import numpy as np,json,gzip,base64,sys,os,struct
ORDER='ironwake tensile sharkbite lastfare scorpion warhorse frostbite crusher deadweight marrow'.split()
AIR='jet jetf jetr gunship lifter lifterf liftert haulf haulr haulw'.split();craft=len(sys.argv)>2;ORDER=AIR if craft else ORDER
d=sys.argv[1];out=[];buf=[];at=0
def zz(col):
    v=col.astype(np.int64);s=np.diff(v,prepend=0);s=((s+32768)%65536)-32768;z=((s<<1)^(s>>63))&0xffff;return bytes((z&255).astype(np.uint8))+bytes((z>>8).astype(np.uint8))
for k in ORDER:
    f=f'{d}/{k}.npz'
    if not os.path.exists(f):continue
    z=np.load(f);s=json.loads(str(z['js']));g={}
    def put(name,V,I):
        global at
        # renumber in order of use, which packs well
        o,first=np.unique(I.reshape(-1),return_index=True);order=o[np.argsort(first)];re=np.empty(len(V),int);re[order]=np.arange(len(order));V=V[order];I=re[I].reshape(-1);assert len(V)<65536,(k,name,len(V));b=b''.join(zz(V[:,c]) for c in range(V.shape[1]))+zz(((I+32768)%65536)-32768);g[name]=[at,len(V),at+len(V)*2*V.shape[1],len(I)];buf.append(b);at+=len(b)
    for l in [q[2:] for q in z.files if q.startswith('v_')]:
        V,I=z['v_'+l],z['i_'+l];n=0
        while len(I):
            # no more than 65k points a piece
            m=len(I)
            while len(np.unique(I[:m]))>65000:m=int(m*.8)
            put(l+('' if n==0 else '~%d'%n),V,I[:m]);I=I[m:];n+=1
    out.append(dict(key=k,g=g,s=s))
h=json.dumps(out,separators=(',',':')).encode();h+=b' '*((4-len(h)%4)%4);raw=struct.pack('<I',len(h))+h+b''.join(buf);z=gzip.compress(raw,9)
open(os.path.dirname(os.path.abspath(__file__))+'/../js/'+('craftdata.js' if craft else 'cardata.js'),'w').write("// The "+('aircraft' if craft else 'vehicles')+", modelled in Blender (models/) and packed by models/pack.py. gzip, then base64.\nexport default \""+base64.b64encode(z).decode()+"\";\n");print([o['key'] for o in out],round(len(z)/1e6,2),'MB')
