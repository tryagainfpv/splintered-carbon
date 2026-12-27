# One file for the plain Luau runner: the stand-in, every module, then the game and a script of what to press and when to look
import json,base64,zstandard,subprocess,sys,re
P=json.load(open('out/pack2.json'));raw=open('out/pack2.bin','rb').read();D=zstandard.ZstdDecompressor();R=[];L=[]
for m in P['items']:
    b=D.decompress(raw[m['off']:m['off']+m['len']]);assert len(b)==m['raw'];L.append(m['raw']);R.append(str(m['raw']) if m['kind']=='tex' else '"'+base64.b64encode(b).decode()+'"')
o=['--!native\n--!optimize 2\nlocal PACK_LEN=%d\nlocal RAW={%s}\nlocal RAWLEN={%s}\nlocal MOD={}\n'%(len(raw),','.join(R),','.join(map(str,L)))]
o.append(open('test/mock.luau').read())
for k,f in[('Arena','src/Arena.luau'),('Vehicle','src/Vehicle.luau'),('Look','src/Look.luau'),('Loader','src/Loader.luau'),('Fx','src/Fx.luau'),('Sounds','src/Sounds.luau'),('KilnMap','data/KilnMap.luau'),('CarSpecs','data/CarSpecs.luau'),('Pack','out/Pack.luau')]:
    s=re.sub(r'export type','type',open(f).read());o.append(f'MOD.{k}=function(script)\n{s}\nend\n')
for i in range(-(-len(raw)*4//3//180000)+1):o.append(f'MOD.D{i+1:02d}=function() return "" end\n')
o.append('local function GAME()\n'+open('src/Game.client.luau').read().replace('local list = {}','local list = {} _LIST = list').replace('local okay, failure','_LIST=nil local okay, failure')+'\nif not okay then error(failure) end\nend\n')
o.append(open(sys.argv[1]).read());s='\n'.join(o).replace('local PACK_LEN','local _LIST\nlocal PACK_LEN',1)
s=s.replace('local _LIST','local MAXM, MAXP, LOSE = '+(sys.argv[2] if len(sys.argv)>2 else 'nil, nil, nil')+'\nlocal _LIST',1);open('test/all.luau','w').write(s);r=subprocess.run(['/home/claude/luau-lang/luau/build/luau','-O2','--codegen','test/all.luau'],capture_output=True,text=True,timeout=500);open('out/run.txt','w').write(r.stdout)
print('\n'.join(l[:300] for l in r.stdout.split('\n') if not l.startswith(('M ','S ','G '))));print(r.stderr[-3000:])
