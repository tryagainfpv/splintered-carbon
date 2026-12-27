# Remakes the models for Roblox. In: out/pack.* and what nat/see.mjs saw. Out: out/pack2.*
# - what nobody can ever see is gone
# - surfaces are redrawn with fewer triangles wherever they move less than a set distance
# - a car's body comes as finished pieces, one for each way of facing, so that turning it only changes tints
# - each car has a far version, for when it covers a few dots
import json,numpy as np,zstandard,math,meshoptimizer as mo
from scipy.spatial import cKDTree
P=json.load(open('out/pack.json'));raw=open('out/pack.bin','rb').read();D=zstandard.ZstdDecompressor();info=json.load(open('nat/info.json'));DIR=np.array(P['dirs'])
seen={}
for k,L in info.items():
    s=np.fromfile(f'nat/{k}.see','<u4');o=0
    for i,n in L:seen[i]=s[o:o+n];o+=n
blobs=[]
def add(raw,**m):blobs.append((dict(m,raw=len(raw)),zstandard.ZstdCompressor(level=19,write_content_size=True).compress(raw)))
def read(m):
    b=D.decompress(raw[m['off']:m['off']+m['len']]);V=np.frombuffer(b[:m['nv']*6],'<i2').reshape(-1,3)/m['scale']+np.array(m['c']);o=m['nv']*6
    if m['kind']=='uv':X=np.frombuffer(b[o:o+m['nu']*4],'<u2').reshape(-1,2);o+=m['nu']*4;T=np.frombuffer(b[o:],'<u2').reshape(-1,6);return V[T[:,:3]],X[T[:,3:]]
    if m['kind']=='one':T=np.frombuffer(b[o:],'<u2').reshape(-1,3);return V[T],None
    w=3 if m['kind']=='col' else 2;X=np.frombuffer(b[o:o+m['nc']*w],'u1').reshape(-1,w);o+=m['nc']*w;o+=o%2;T=np.frombuffer(b[o:],'<u2').reshape(-1,4);return V[T[:,:3]],X[T[:,3]]
def write(P_,X,m,kind,**k):
    c=np.round((P_.reshape(-1,3).min(0)+P_.reshape(-1,3).max(0))/2,3);sc=m['scale'];I=np.round((P_-c)*sc).astype(np.int64).reshape(-1,3)
    while abs(I).max()>32700:sc/=2;I=np.round((P_-c)*sc).astype(np.int64).reshape(-1,3)
    V,ix=np.unique(I,axis=0,return_inverse=True);ix=ix.reshape(-1,3);ok=(ix[:,0]!=ix[:,1])&(ix[:,1]!=ix[:,2])&(ix[:,0]!=ix[:,2]);h={q:v for q,v in m.items() if q not in('off','len','raw','nv','nu','nc','nt','c','scale','kind')};h.update(k,kind=kind,c=[float(v) for v in c],scale=sc,nv=len(V),nt=int(ok.sum()));body=V.astype('<i2').tobytes()
    if not ok.any():return 0
    if kind=='uv':U,u=np.unique(X.reshape(-1,2),axis=0,return_inverse=True);h['nu']=len(U);body+=U.astype('<u2').tobytes()+np.concatenate([ix,u.reshape(-1,3)],1)[ok].astype('<u2').tobytes()
    elif kind=='one':body+=ix[ok].astype('<u2').tobytes()
    else:
        C,u=np.unique(X,axis=0,return_inverse=True);h['nc']=len(C);body+=C.astype('u1').tobytes();body+=b'\0'*(len(body)%2);body+=np.concatenate([ix,u.reshape(-1,1)],1)[ok].astype('<u2').tobytes()
    assert len(V)<60000 and h['nt']<=20000;add(body,**h);return h['nt']
def thin(T,err,lock=None):
    # fewer triangles, nothing moved more than err metres, edges where paints meet left alone
    V,ix=np.unique(np.round(T.reshape(-1,3)*20000).astype(np.int64),axis=0,return_inverse=True);V=(V/20000).astype('<f4');ix=ix.ravel().astype('<u4').reshape(-1,3);ok=(ix[:,0]!=ix[:,1])&(ix[:,1]!=ix[:,2])&(ix[:,0]!=ix[:,2]);ix=np.ascontiguousarray(ix[ok].ravel())
    if len(ix)<36:return V[ix].reshape(-1,3,3)
    out=np.zeros(len(ix),'<u4');n=mo.simplify(out,ix,V,target_index_count=0,target_error=err,options=(1|4) if (err<.01 if lock is None else lock) else (4|8));return V[out[:n]].reshape(-1,3,3).astype(float)
def nrm(T):
    n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]);return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-12)
def redo(T,K,group,err):
    # each paint by itself; the way a new triangle faces is taken from the old surface under it
    oT,oK=[],[]
    for g in np.unique(group):
        m=group==g;t=thin(T[m],err)
        if not len(t):continue
        n=nrm(t);old=T[m];ok=nrm(old);kd=cKDTree(old.mean(1));k=min(12,len(old));d,i=kd.query(t.mean(1),k=k);d=d.reshape(len(t),k);i=i.reshape(len(t),k);s=(ok[i]*n[:,None]).sum(2)-d*1.5;b=i[np.arange(len(t)),s.argmax(1)];oT.append(t);oK.append(K[m][b])
    return np.concatenate(oT),np.concatenate(oK)
NEAR=np.array([(DIR[:42]@d).argmax() for d in DIR]);AX=[int((DIR[:42]@np.array(a,float)).argmax()) for a in((1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1),(0,0,-1))];FAR=np.array([AX[int((DIR[AX]@d).argmax())] for d in DIR])
was=now=0;log=[]
# ---- smoke and fire, drawn fine and in smooth bands of shade, then simplified inside each band
src=open('pack.py').read();ns_={'np':np,'math':math,'info':json.load(open('out/info.json')),'O':'out/'}
def cut(a,b):i=src.index(a);return src[i:src.index(b,i)]
exec(cut('def ico(n)','DIR,_=ico'),ns_);exec("SUN=np.array(info['sun'])\n"+cut('def finish(c)','nn=a[:,:,3:6].sum(1)'),ns_);exec(cut('def fr(x)','V,F=ico(3)'),ns_);SUN=ns_['SUN'];finish=ns_['finish'];ns=ns_['ns'];V_,F_=ns_['ico'](4)
def cut_at(T,F,levels):
    # T: triangles, F: fields at their corners (n x 3 x fields). Cuts along field 0 = each level
    for L in levels:
        a=F[:,:,0]>L;m=a.any(1)&~a.all(1);oT,oF=[T[~m]],[F[~m]];t,f,b=T[m],F[m],a[m]
        one=b.sum(1)==1;lone=np.where(one,b.argmax(1),(~b).argmax(1));r=np.arange(len(t));o=np.stack([lone,(lone+1)%3,(lone+2)%3],1);t=t[r[:,None],o];f=f[r[:,None],o]
        u=((L-f[:,0,0])/(f[:,1,0]-f[:,0,0]))[:,None];w=((L-f[:,0,0])/(f[:,2,0]-f[:,0,0]))[:,None];P1=t[:,0]+(t[:,1]-t[:,0])*u;P2=t[:,0]+(t[:,2]-t[:,0])*w;G1=f[:,0]+(f[:,1]-f[:,0])*u;G2=f[:,0]+(f[:,2]-f[:,0])*w
        for A,B in(((t[:,0],P1,P2),(f[:,0],G1,G2)),((P1,t[:,1],t[:,2]),(G1,f[:,1],f[:,2])),((P1,t[:,2],P2),(G1,f[:,2],G2))):oT.append(np.stack(A,1));oF.append(np.stack(B,1))
        T=np.concatenate(oT);F=np.concatenate(oF)
    return T,F
def lump(v,fine):
    V_,F_=ns_['ico'](fine);e=.1 if fine<3 else .03
    s=(.13+v*.24)*37;o=np.array([s,s*.7,s*1.3]);bump=lambda p:(1-abs(ns(p*1.7+o)*2-1))*.40+(1-abs(ns(p*3.9+o*1.7)*2-1))*.20;Q=V_*(.74+bump(V_))[:,None];T=Q[F_];fn=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]);N=np.zeros_like(Q)
    for c in range(3):np.add.at(N,F_[:,c],fn)
    N/=np.linalg.norm(N,axis=1,keepdims=True);l=(N@SUN)*.6+N[:,1]*.28+.12
    shade=lambda l:(np.where(l>.46,1,np.where(l>.12,.66,np.where(l>-.18,.42,.26)))[:,None],np.where((l>.46)[:,None],[1.22,1.02,.90],[.72,.62,.92]))
    t,f=cut_at(T,l[F_][:,:,None],(-.18,.12,.46));st,ti=shade(f[:,:,0].mean(1));yield 0,t,np.round(255*np.clip(st*ti/1.22,0,1)**(1/2.2)).astype(int)
    k=ns(Q*2.6+s)*.6+ns(Q*6.1+s*1.3)*.4;out=(N*Q/np.linalg.norm(Q,axis=1,keepdims=True)).sum(1)
    for stage,heat in((1,.52),(2,.86)):
        h=heat*1.55+(k-.5)*.95-(1-out)*.5-.12;t,f=cut_at(T,np.stack([h[F_],l[F_]],2),(.32,.40,.55,.80,1.0));hm=f[:,:,0].mean(1);d=hm<.32
        if d.any():a,b=cut_at(t[d],f[d][:,:,::-1],(-.18,.12,.46));t=np.concatenate([t[~d],a]);f=np.concatenate([f[~d],b[:,:,::-1]]);hm=f[:,:,0].mean(1)
        st,ti=shade(f[:,:,1].mean(1));H=hm[:,None];c=np.select([H>1.0,H>.80,H>.55,H>.40,H>.32],[[[3.6,2.9,1.55]],[[3.1,1.5,.20]],[[2.5,.62,.07]],[[1.05,.13,.05]],[[.20,.03,.05]]],np.array([[.075,.062,.078]])*st*ti);yield stage,t,finish(np.array(c,float))
def puffs():
    L=[]
    for v in range(8):
        for stage,T,c in lump(v%4,2 if v>3 else 3):
            oT,oC=[],[]
            for q in np.unique(c,axis=0):t=thin(T[(c==q).all(1)],.05 if v>3 else .02,True);oT.append(t);oC.append(np.repeat(q[None],len(t),0))
            L.append(write(np.concatenate(oT),np.concatenate(oC),dict(group='puff',scale=6000,v=v,stage=stage,name=f'smoke{v}' if not stage else f'fire{v}_{stage}'),'col'))
    return L
near=[]
for i,m in enumerate(P['items']):
    if m['kind']=='tex':
        blobs.append(({k:v for k,v in m.items() if k!='off' and k!='len'},raw[m['off']:m['off']+m['len']]));continue
    if m['group'] in P['cars'] or m['group']=='puff':continue
    T,X=read(m)
    if i in seen:
        s=seen[i]>0;was+=len(T);T=T[s];X=X[s] if X is not None else None
        if m['name']=='small_near':near.append((T,X,m));continue
    if len(T):now+=write(T,X,m,m['kind']) if i in seen else write(T,X,m,m['kind'])*0
# small things, a quarter of the arena at a time, so that what is behind you is not drawn
T=np.concatenate([a for a,_,_ in near]);X=np.concatenate([a for _,a,_ in near]);q=(T[:,:,0].mean(1)>0)*2+(T[:,:,2].mean(1)>0)
for k in range(4):now+=write(T[q==k],X[q==k],near[0][2],'col')
log.append(f'arena {was} -> {now}');log.append(f'lumps {puffs()}')
for car in P['cars']:
    I=[(i,m) for i,m in enumerate(P['items']) if m.get('group')==car];b=[(read(m),seen[i],m) for i,m in I if m['name']=='body'];T=np.concatenate([r[0] for r,_,_ in b]);K=np.concatenate([r[1] for r,_,_ in b]);s=np.concatenate([s for _,s,_ in b]);a=len(T);T=T[s>0];K=K[s>0];s=s[s>0];v=len(T);m0=b[0][2]
    n,kn=redo(T,K,K[:,0],.004);big=s>14;f,kf=redo(T[big],K[big],K[big][:,0],.03);cnt=[]
    for lod,(t,k,to) in(('near',(n,kn,NEAR)),('far',(f,kf,FAR))):
        d=to[k[:,1]];c=0;np_=0
        for q in np.unique(d):c+=write(t[d==q],np.stack([k[d==q][:,0],k[d==q][:,0]*0],1),m0,'key',name=lod,dir=int(q));np_+=1
        cnt.append(f'{lod} {c} in {np_}')
    log.append(f'{car} body {a} -> seen {v} -> '+', '.join(cnt))
    for i,m in I:
        if m['name']=='body':continue
        T,K=read(m);a=len(T);S=seen.get(i)
        if S is not None:
            T=T[S>0];K=K[S>0] if K is not None else None;S=S[S>0]
        if m['kind']=='key':
            g=K[:,0].astype(int)*2+(abs(DIR[K[:,1]][:,0])>.55);t,k=redo(T,K,g,.0025);c=write(t,k,m,'key')
            if m['name'].startswith('wheel'):
                B=S>30;t,k=redo(T[B],K[B],g[B],.03);c2=write(t,k,m,'key',name=m['name']+'far');log.append(f"  {m['name']} {a} -> {c}, far {c2}")
            else:log.append(f"  {m['name']} {a} -> {c}")
        else:t=thin(T,.004) if m['name']=='ink' else T;log.append(f"  {m['name']} {a} -> {write(t,None,m,'one')}")
off=0
for m,z in blobs:m['off']=off;m['len']=len(z);off+=len(z)
P['items']=[m for m,_ in blobs];json.dump(P,open('out/pack2.json','w'));open('out/pack2.bin','wb').write(b''.join(z for _,z in blobs));print('\n'.join(log));print(round(off/1e6,2),'MB',len(blobs),'items')
