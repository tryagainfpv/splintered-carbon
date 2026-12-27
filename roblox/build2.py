# Everything into one place file that Studio opens
import json,base64,sys,os;sys.path.insert(0,'full')
from lib import lua
N=180000;KEYS=json.load(open('full/out/maps.json'))['order'];n=0;D={}
def item(cls,name,props='',kids=''):
    global n;n+=1;return f'<Item class="{cls}" referent="R{n}"><Properties><string name="Name">{name}</string>{props}</Properties>{kids}</Item>\n'
def src(s):assert ']]>' not in s;return f'<ProtectedString name="Source"><![CDATA[{s}]]></ProtectedString>'
mod=lambda name,s:item('ModuleScript',name,src(s));rd=lambda f:open(f).read()
def pack(name,path):
    b=base64.b64encode(open(path+'.bin','rb').read()).decode();c=[b[i:i+N] for i in range(0,len(b),N)];M=json.load(open(path+'.json'));meta='return '+lua(dict(M,modules=len(c)));os.makedirs('full/out/lua',exist_ok=True);open(f'full/out/lua/{name}.luau','w').write(meta)
    parts=[meta];assert len(meta)<199000,(name,len(meta));return item('Folder',name,'',mod('Pack',meta)+''.join(mod(f'D{i+1:02d}','return "'+x+'"') for i,x in enumerate(c)))
def main():
    M=['Arena','Maps','Vehicle','CarSpecs','Rules','Wire','Look','Loader','View','Stage','Fx','Hud','Ui','Snd','Sounds','Bots','Binds','Menu']
    lib=item('Folder','SplinteredCarbon','',''.join(mod(k,rd(f'game/{k}.luau')) for k in M)+pack('Cars','full/out/cars')+item('Folder','Arenas')+item('RemoteEvent','Say')+item('UnreliableRemoteEvent','Move'))
    b=lambda k,v:f'<bool name="{k}">{v}</bool>'
    light='<Color3 name="Ambient"><R>1</R><G>1</G><B>1</B></Color3><Color3 name="OutdoorAmbient"><R>1</R><G>1</G><B>1</B></Color3><float name="Brightness">0</float>'+b('GlobalShadows','false')+'<token name="Technology">3</token><float name="EnvironmentDiffuseScale">0</float><float name="EnvironmentSpecularScale">0</float>'
    x='<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n'
    x+=item('Workspace','Workspace',b('StreamingEnabled','false'))+item('Players','Players',b('CharacterAutoLoads','false')+'<int name="MaxPlayersInternal">8</int><int name="PreferredPlayersInternal">8</int>')+item('Lighting','Lighting',light)+item('ReplicatedStorage','ReplicatedStorage','',lib)
    x+=item('ServerScriptService','ServerScriptService','',item('Script','Server',src(rd('game/Server.server.luau')))+mod('Garage',rd('game/Garage.luau'))+mod('Prefs',rd('game/Prefs.luau')))+item('ServerStorage','ServerStorage','',item('Folder','Arenas','',''.join(pack(k,f'full/out/map_{k}') for k in KEYS if os.path.exists(f'full/out/map_{k}.bin'))))
    x+=item('StarterPlayer','StarterPlayer','',item('StarterPlayerScripts','StarterPlayerScripts','',item('LocalScript','Client',src(rd('game/Client.client.luau')))))+'</roblox>\n'
    open('Splintered-Carbon.rbxlx','w').write(x);print(round(len(x)/1e6,1),'MB',n,'things')
if __name__=='__main__':main()
