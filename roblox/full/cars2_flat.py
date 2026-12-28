# Vehicles, weapons, pickups, smoke and light shapes, as finished Roblox pieces -> out/cars.*
from lib import *
S=json.load(open('out/specs.json'));G=json.load(open('out/cars/groups.json'));I=json.load(open('out/cars/info.json'));P=Pack();cars={};log=[]
for car in S['order']:
    gs={k[len(car)+1:]:(np.fromfile(f'out/cars/g_{k}.f32','<f4').reshape(-1,3,12),np.fromfile(f'out/cars/g_{k}.see','<u4')) for k in G if k.startswith(car+'_')}
    al=np.concatenate([a[a[:,0,9]<.5][:,0,6:9] for a,_ in gs.values()]);g=np.clip(al,0,1)**(1/2.2)*255;q=Image.fromarray(g.astype('u1').reshape(1,-1,3)).quantize(64,method=Image.MEDIANCUT,dither=0);pal=np.array(q.getpalette()[:64*3]).reshape(-1,3)
    def key(a):
        c=np.clip(a[:,0,6:9],0,1)**(1/2.2)*255;d=((c[:,None]-pal[None])**2).sum(2).argmin(1);nn=a[:,:,3:6].sum(1);nn=nn/(np.linalg.norm(nn,axis=1,keepdims=True)+1e-9);return np.stack([d,(nn@DIR.T).argmax(1)],1)
    tot={}
    for name,(a,s) in gs.items():
        v=s>0;a=a[v];s=s[v];lit=a[:,0,9]>.5;b=a[~lit];sb=s[~lit];T=b[:,:,:3].astype(float);K=key(b);wheel=name.startswith(('wheel','spin'))
        if wheel:
            g=K[:,0].astype(int)*2+(abs(DIR[K[:,1]][:,0])>.55);t,k=redo(T,K,g,.0025);tot[name]=P.mesh(t,k,'key',12000,group=car,name=name)
            B=sb>30
            if name.startswith('wheel'):t,k=redo(T[B],K[B],g[B],.03,False);tot[name+'far']=P.mesh(t,k,'key',12000,group=car,name=name+'far')
        else:
            t,k=redo(T,K,K[:,0],.004);B=sb>14
            for lod,(t,k,to) in(('near',(t,k,NEAR if name=='body' else FAR)),('far',redo(T[B],K[B],K[B][:,0],.03,False)+(FAR,))):
                if name!='body' and lod=='far' and name.startswith('arm'):t,k=redo(T,K,K[:,0],.012,False)
                d=to[k[:,1]]
                for q in np.unique(d):tot[name+lod]=tot.get(name+lod,0)+P.mesh(t[d==q],np.stack([k[d==q][:,0],k[d==q][:,0]*0],1),'key',6000,group=car,name=lod,dir=int(q),part=None if name=='body' else name)
        L=a[lit]
        if len(L):
            c=glow(L[:,0,6:9].astype(float),1.1 if 1 else 3);back=L[:,:,2].mean(1)<S[car]['ra']+.1;c2=(c//40)*40;w=wheel
            for u in np.unique(c2,axis=0):
                for bk in(0,1):
                    m=(c2==u).all(1)&(back==bool(bk))
                    if m.any():P.mesh(L[m][:,:,:3].astype(float),None,'one',6000,group=car,name='glow',rgb=[int(min(255,x+20)) if x else 0 for x in u],back=bk,part=None if name=='body' else name)
    b=np.fromfile(f'out/cars/{car}_B.f32','<f4').reshape(-1,3,12);X=b[:,:,:3].reshape(-1,3).astype(float);Vq,ix=np.unique(np.round(X*2000).astype(int),axis=0,return_inverse=True);ix=ix.ravel();N=np.zeros((len(Vq),3));np.add.at(N,ix,b[:,:,3:6].reshape(-1,3));N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9;h=(Vq/2000+N*.017)[ix].reshape(-1,3,3)[:,::-1];P.mesh(thin(h,.004),None,'one',6000,group=car,name='ink')
    a=gs['body'][0];z=S[car]['zR']*.62;m=(abs(a[:,:,2]-z)<.16).any(1)&(abs(a[:,:,0])<.45).any(1);cars[car]=dict(pal=[[int(v) for v in p] for p in pal],strip=[float(a[m][:,:,1].max()) if m.any() else S[car]['roof'],float(z)]);log.append(f"{car} "+' '.join(f'{k} {v}' for k,v in tot.items() if k in('bodynear','bodyfar','wheelF','wheelFfar')))
# ---- things: painted once, in a neutral light from above and in front
sun=np.array([-.45,.72,.53]);sun=sun/np.linalg.norm(sun);LT=dict(sunC=[1,.72,.55],sunI=3.4,sky=[.62,.42,.5],earth=[.12,.07,.09],hemi=1.7)
for k,n in I['things'].items():
    a=np.fromfile(f'out/cars/thing_{k}.f32','<f4').reshape(-1,3,12).astype(float);nn=a[:,:,3:6].sum(1);nn/=np.linalg.norm(nn,axis=1,keepdims=True)+1e-9;lit=a[:,0,9]>.5
    if (~lit).any():P.mesh(a[~lit][:,:,:3],light(a[~lit][:,0,6:9],nn[~lit],sun,LT),'col',6000,group='thing',name=k)
    if lit.any():
        c=glow(a[lit][:,0,6:9],3);u=c.mean(0).astype(int);P.mesh(a[lit][:,:,:3],None,'one',6000,group='thing',name=k+'_lit',rgb=[int(v) for v in u])
# ---- smoke, fire
nat=open('../nat/native.py').read();src=open('../pack.py').read()
def cut(s,a,b):i=s.index(a);return s[i:s.index(b,i)]
info=json.load(open('../out/info.json'));SUN=np.array(info['sun']);ns_={'np':np,'ico':ico};E={};exec(cut(src,'def fr(x)','V,F=ico(3)'),globals());exec(cut(nat,'def cut_at','near=[]\n').replace('write(','WR('),globals())
def WR(T,X,m,kind):return P.mesh(T,X,kind,m['scale'],group='puff',v=m['v'],stage=m['stage'],name=m['name'])
log.append('lumps '+str(sum(puffs())))
# ---- light shapes
def fan(p,flip=0):r=[[(0,0,0),p[(i+1)%len(p)],p[i]] for i in range(len(p))];return np.array([t[::-1] for t in r] if flip else r,float)
c,s=math.cos,math.sin;st=[(r*c(i/22*2*math.pi),r*s(i/22*2*math.pi),0) for i in range(22) for r in[.26 if i%2 else .62+.38*abs(s(i*2.7))]];F=lambda n,T:P.mesh(np.array(T,float),None,'one',20000,group='fx',name=n)
F('star',np.concatenate([fan(st),fan(st,1)]));ring=[];N=48
for i in range(N):
    a,b=i/N*2*math.pi,(i+1)/N*2*math.pi;q=[(r*c(t),0,r*s(t)) for r,t in((.82,a),(1,a),(1,b),(.82,b))];ring+=[[q[0],q[2],q[1]],[q[0],q[3],q[2]],[q[0],q[1],q[2]],[q[0],q[2],q[3]]]
F('ring',ring);sh=[]
for i in range(28):t=i/28*2*math.pi;C,D=c(t),s(t);k=(abs(C)**5+abs(D)**5)**-.2;sh.append((C*k*.5,0,D*k*.5))
F('shadow',fan(sh));F('scorch',fan([(.5*(.62+.38*abs(s(i*2.13)*c(i*.7)))*c(i/44*2*math.pi),0,.5*(.62+.38*abs(s(i*2.13)*c(i*.7)))*s(i/44*2*math.pi)) for i in range(44)]))
F('oil',fan([((1+.13*s(q*3)+.07*s(q*5+1))*c(q),0,(1+.13*s(q*3)+.07*s(q*5+1))*s(q)) for q in[i/40*2*math.pi for i in range(40)]]))
# a picture of each arena, for the vote
from PIL import Image as _I
for _k in 'kiln breaker deadstick whiteout tangle foundry'.split():
    _m=_I.open(f'pics/{_k}.png').convert('RGBA');open('/tmp/_p.rgba','wb').write(_m.tobytes());P.tex('pic_'+_k,'/tmp/_p.rgba',_m.width,_m.height,200)
# the title
_m=_I.open('pics/logo.png').convert('RGBA');open('/tmp/_p.rgba','wb').write(_m.tobytes());P.tex('logo','/tmp/_p.rgba',_m.width,_m.height,255,True)
print('\n'.join(log));print(round(P.save('out/cars',cars=cars,kind=I['kind'],dirs=[[round(float(v),5) for v in d] for d in DIR])/1e6,2),'MB',len(P.blobs))
