import json,zstandard,numpy as np,sys,os
from PIL import Image
D=zstandard.ZstdDecompressor();N=[]
for k in sys.argv[1].split(','):
    f='full/out/'+('cars' if k=='Cars' else 'map_'+k);P=json.load(open(f+'.json'));raw=open(f+'.bin','rb').read()
    for m in P['items']:
        if m['kind']!='tex':continue
        b=D.decompress(raw[m['off']:m['off']+m['len']]);pal=np.frombuffer(b[:768],np.uint8).reshape(-1,3);N.append(k+'_'+m['name']);n=m['h']*m['w'];g=pal[np.frombuffer(b[768:768+n],np.uint8)].reshape(m['h'],m['w'],3);g=np.dstack([g,np.frombuffer(b[768+n:768+2*n],np.uint8).reshape(m['h'],m['w'])]) if m.get('clear') else g;Image.fromarray(g).save(f'test/tex/{k}_{m["name"]}.png')
json.dump(N,open('test/tex/names.json','w'))
