# Puts everything into one place file that Studio opens
import json,base64,re,sys
from xml.sax.saxutils import escape
P=json.load(open('out/pack2.json'));b64=base64.b64encode(open('out/pack2.bin','rb').read()).decode();N=180000;chunks=[b64[i:i+N] for i in range(0,len(b64),N)]
def lua(v):
    if v is None:return 'nil'
    if isinstance(v,bool):return str(v).lower()
    if isinstance(v,(int,float)):return repr(v)
    if isinstance(v,str):return json.dumps(v)
    if isinstance(v,list):return '{'+','.join(lua(x) if x is not None else 'false' for x in v)+'}'
    return '{'+','.join(f'{k}={lua(x)}' for k,x in v.items() if x is not None)+'}'
pack='-- What is in the data, and the light it was painted with. Made by pack.py\nreturn '+lua(dict(modules=len(chunks),**P))+'\n';open("out/Pack.luau","w").write(pack)
n=0
def item(cls,name,props='',kids=''):
    global n;n+=1;return f'<Item class="{cls}" referent="R{n}"><Properties><string name="Name">{name}</string>{props}</Properties>{kids}</Item>\n'
def src(s):assert ']]>' not in s;return f'<ProtectedString name="Source"><![CDATA[{s}]]></ProtectedString>'
mod=lambda name,s:item('ModuleScript',name,src(s));rd=lambda f:open(f).read()
data=item('Folder','Data','',''.join(mod(f'D{i+1:02d}','return "'+c+'"') for i,c in enumerate(chunks)))
lib=item('Folder','SplinteredCarbon','',''.join(mod(k,rd(f)) for k,f in[('Arena','src/Arena.luau'),('Vehicle','src/Vehicle.luau'),('Look','src/Look.luau'),('Loader','src/Loader.luau'),('Fx','src/Fx.luau'),('Sounds','src/Sounds.luau'),('KilnMap','data/KilnMap.luau'),('CarSpecs','data/CarSpecs.luau'),('Pack','out/Pack.luau')])+data)
b=lambda k,v:f'<bool name="{k}">{v}</bool>'
light='<Color3 name="Ambient"><R>1</R><G>1</G><B>1</B></Color3><Color3 name="OutdoorAmbient"><R>1</R><G>1</G><B>1</B></Color3><float name="Brightness">0</float>'+b('GlobalShadows','false')+'<token name="Technology">3</token><float name="EnvironmentDiffuseScale">0</float><float name="EnvironmentSpecularScale">0</float>'
x='<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n'
x+=item('Workspace','Workspace',b('StreamingEnabled','false'))+item('Players','Players',b('CharacterAutoLoads','false'))+item('Lighting','Lighting',light)+item('ReplicatedStorage','ReplicatedStorage','',lib)+item('StarterPlayer','StarterPlayer','',item('StarterPlayerScripts','StarterPlayerScripts','',item('LocalScript','Game',src(rd('src/Game.client.luau')))))
x+='</roblox>\n';open('Splintered-Carbon-Prototype.rbxlx','w').write(x);print(len(chunks),'data modules,',round(len(x)/1e6,1),'MB')
