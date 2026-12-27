# The stand-in with a server and a player's machine. run2.py <script> [arena,arena..] [MAXM, MAXP, LOSE]
import json,base64,zstandard,subprocess,sys,re,os;sys.path.insert(0,'/home/claude/rbx');sys.path.insert(0,'/home/claude/rbx/full');os.chdir('/home/claude/rbx')
import build2
D=zstandard.ZstdDecompressor();maps=(sys.argv[2] if len(sys.argv)>2 else 'kiln').split(',');o=['--!native\n--!optimize 2\n','local MAXM, MAXP, LOSE = '+(sys.argv[3] if len(sys.argv)>3 else 'nil, nil, nil')+'\nlocal RAW, MOD, NOW = {}, {}, 100\n']
def pack(name,path):
    build2.pack(name,path);M=json.load(open(path+'.json'));raw=open(path+'.bin','rb').read();R=[]
    for m in M['items']:
        b=D.decompress(raw[m['off']:m['off']+m['len']]);R.append('{%d,%s,%s}'%(m['raw'],json.dumps(name+'_'+m['name']) if m['kind']=='tex' else 'nil','nil' if m['kind']=='tex' else '"'+base64.b64encode(b).decode()+'"'))
    meta=re.sub(r'modules=\d+','modules=1',open(f'full/out/lua/{name}.luau').read());o.append(f'RAW["{name}"]={{len={len(raw)},off={{{",".join(str(m["off"]) for m in M["items"])}}},{",".join(R)}}}\nMOD["{name}/Pack"]=function() {meta} end\nMOD["{name}/D01"]=function() return "{name}" end\n')
pack('Cars','full/out/cars')
for k in maps:pack(k,f'full/out/map_{k}')
o.append(open('test/mock2.luau').read())
for f in sorted(os.listdir('game')):
    k=f.split('.')[0]
    if f.endswith('.luau') and k not in('Server','Client'):o.append(f'MOD.{k}=function(script)\n{re.sub("export type","type",open("game/"+f).read())}\nend\n')
o.append('local function SERVER()\n'+open('game/Server.server.luau').read().replace('local out: { any } = {}','local out: { any } = {}\n_SG = function() return G end',1).replace('local G: any\n','',1).replace('local seats:','local G: any\nlocal seats:',1)+'\nend\n');c=open('game/Client.client.luau').read()
c=c.replace("	-- wait for the server's first word","	_CL = function() return { G = G, hud = hud, View = View, Stage = Stage, fx = fx, cam = cam, enter = enter, lessons = lessons, quit = quit, save = save, go = go, mode = function() return mode end, tut = function() return tutG end, pick = pickCar, set = function(q) for k, v in q do save[k] = v end end } end\n	-- wait for the server's first word",1).replace('local Players =','local Players: any =',1)
o.append('local function CLIENT()\n'+c+'\nif not okay then error(failure) end\nend\n');o.append(open('test/world2.luau').read()+open('test/look.luau').read());o.append(open(sys.argv[1]).read());s='\n'.join(o).replace('local MAXM','local _SG, _CL, MAPS = nil, nil, {"'+maps[0]+'"}\nlocal MAXM',1)
open('test/all.luau','w').write(s);r=subprocess.run(['/home/claude/luau-lang/luau/build/luau','-O2','--codegen','test/all.luau'],capture_output=True,text=True,timeout=560);open('out/run.txt','w').write(r.stdout);print('\n'.join(l[:300] for l in r.stdout.split('\n') if l[:2] not in('M ','S ','G ','H ')));print(r.stderr[-1500:])
