# meshes from the pack, as plain triangles in metres, for the visibility pass
import json,numpy as np,zstandard,sys,math
P=json.load(open('out/pack.json'));raw=open('out/pack.bin','rb').read();D=zstandard.ZstdDecompressor()
def tris(m):
    b=D.decompress(raw[m['off']:m['off']+m['len']]);V=np.frombuffer(b[:m['nv']*6],'<i2').reshape(-1,3)/m['scale']+np.array(m['c']);o=m['nv']*6;w=3
    if m['kind']=='uv':o+=m['nu']*4;w=6
    elif m['kind']=='col':o+=m['nc']*3;o+=o%2;w=4
    elif m['kind']=='key':o+=m['nc']*2;o+=o%2;w=4
    T=np.frombuffer(b[o:o+m['nt']*w*2],'<u2').reshape(-1,w)[:,:3];return V[T]
def group(f):
    L=[(i,tris(m)) for i,m in enumerate(P['items']) if m['kind']!='tex' and f(m)];return np.concatenate([t for _,t in L]),[(i,len(t)) for i,t in L]
info={}
A,info['arena']=group(lambda m:m['group'] in('map','lamp'));A.astype('<f4').tofile('nat/arena.tri')
for c in('ironwake','lastfare'):
    B,info[c]=group(lambda m:m['group']==c and not m['name'].startswith(('wheel','ink')));B.astype('<f4').tofile(f'nat/{c}.tri')
    for w in('wheelF','wheelR'):W,info[c+w]=group(lambda m:m['group']==c and m['name']==w);W.astype('<f4').tofile(f'nat/{c}{w}.tri')
json.dump(info,open('nat/info.json','w'));print({k:sum(n for _,n in v) for k,v in info.items()})
