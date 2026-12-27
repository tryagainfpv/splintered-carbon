# Bots alone on the server: how well do they play? bots.py <minutes> <maps> [level]
import subprocess,sys,os,re;os.chdir('/home/claude/rbx');mins=sys.argv[1];maps=sys.argv[2].split(',');lv=sys.argv[3] if len(sys.argv)>3 else '2'
m=open('test/mock2.luau').read();o=['--!native\n--!optimize 2\nlocal MOD={}\nlocal Vector3={new=function(x,y,z) return vector.create(x or 0,y or 0,z or 0) end}\nlocal Color3={fromRGB=function() return {} end,new=function() return {} end}\nlocal NOW=100\nlocal realclock=os.clock\nlocal os={clock=function() return NOW end}\nlocal function req(n) if type(MOD[n])=="function" then MOD[n]=MOD[n]({Parent=setmetatable({},{__index=function(_,k) return k end})}) end return MOD[n] end\nlocal require=req\n']
for k in['Arena','Maps','Vehicle','CarSpecs','Wire','Bots','Rules']:
    if os.path.exists(f'game/{k}.luau'):o.append(f'MOD.{k}=function(script)\n{re.sub("export type","type",open(f"game/{k}.luau").read())}\nend\n')
o.append(open('test/spike.luau').read().replace('MINS',mins).replace('LV',lv).replace('MAPLIST','{'+','.join(f'"{k}"' for k in maps)+'}'));open('test/spikeall.luau','w').write('\n'.join(o))
r=subprocess.run(['/home/claude/luau-lang/luau/build/luau','-O2','--codegen','test/spikeall.luau'],capture_output=True,text=True);print(r.stdout[-6000:]);print(r.stderr[-1500:])
