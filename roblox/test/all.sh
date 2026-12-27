set -e;cd /home/claude/rbx;python3 build.py;python3 test/run.py test/play.luau;python3 - <<'P'
import json,zstandard,numpy as np
from PIL import Image
P=json.load(open('out/pack2.json'));raw=open('out/pack2.bin','rb').read();D=zstandard.ZstdDecompressor();n=0
for m in P['items']:
    if m['kind']!='tex':continue
    n+=1;b=D.decompress(raw[m['off']:m['off']+m['len']]);pal=np.frombuffer(b[:768],np.uint8).reshape(-1,3);Image.fromarray(pal[np.frombuffer(b[768:],np.uint8)].reshape(m['h'],m['w'],3)).save(f'test/tex/{n}.png')
P
cp test/draw.mjs ../combat/tests/_d.mjs;cd ../combat;THREE=$(dirname $(find /home/claude/combat -name three.module.js -not -path '*/node_modules/*'|head -1)) node tests/_d.mjs "$@";rm tests/_d.mjs
