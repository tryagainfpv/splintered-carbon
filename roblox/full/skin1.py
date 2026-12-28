# Unwraps every car. Triangles keep their place in the part files, so the page can paint them. -> out/skin/<car>.npz, <car>_<part>.uv
import sys,json,numpy as np,xatlas,os,trimesh
from trimesh.ray.ray_pyembree import RayMeshIntersector as RMI
os.makedirs('out/skin',exist_ok=True)
S=json.load(open('out/specs.json'));I=json.load(open('out/cars/info.json'))
SIZE=1024
def groups(car):
    P={k:np.fromfile(f'out/cars/{car}_{k}.f32','<f4').reshape(-1,3,12) for k in I['cars'][car]['parts']}
    ref={k:[(k,i) for i in range(len(v))] for k,v in P.items()};g={'body':[k for k in('B','T','GL','TL','RB') if k in P]}
    if 'TU' in P:g['turret']=['TU']
    for k in P:
        if k[0]=='G' and k[1:].isdigit():g['spin'+k[1:]]=[k]
    g['wheelF']=['WF'];g['wheelR']=['WR']
    if 'FK' in P:g['fork']=['FK','FB'];g['head']=['RH','RV']
    out={n:(np.concatenate([P[k] for k in L]),sum((ref[k] for k in L),[])) for n,L in g.items()}
    if 'RA' in P:
        a=P['RA'];u=a[:,:,10].mean(1);f=a[:,:,11].mean(1);x=a[:,:,0].mean(1)
        def pick(m):q=np.nonzero(m)[0];return a[q],[('RA',int(i)) for i in q]
        A,R=pick((u<=.5)&(f<=.5));out['body']=(np.concatenate([out['body'][0],A]),out['body'][1]+R)
        for q,n in((x>0,'L'),(x<=0,'R')):out['armU'+n]=pick(q&(u>.5));out['armF'+n]=pick(q&(f>.5))
    return P,out
def key(T,flip=False):
    q=np.round(T*1500).astype(np.int64)
    if flip:q=q*np.array([-1,1,1])
    h=q[:,:,0]*73856093^q[:,:,1]*19349663^q[:,:,2]*83492791
    return h
def sides(A):
    # how much of the open air each face sees in front and behind
    R=RMI(trimesh.Trimesh(A.reshape(-1,3),np.arange(len(A)*3).reshape(-1,3),process=False));n=np.cross(A[:,1]-A[:,0],A[:,2]-A[:,0]);n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-15;rng=np.random.default_rng(3);o=np.zeros((2,len(A)));K=48
    for j in range(K):
        w=rng.dirichlet([1.5]*3,len(A));p=(A*w[:,:,None]).sum(1);d=rng.normal(size=(len(A),3));d/=np.linalg.norm(d,axis=1,keepdims=True);d[:,1]=np.where(d[:,1]<-.25,-d[:,1],d[:,1]);f=(d*n).sum(1)>0
        free=~R.intersects_any(p+d*.0012,d)
        for q in(0,1):m=f==(q==0);o[q]+=free&m
    return o/K*2
def main(car):
    P,G=groups(car);T=[];N=[];who=[];part=[];vis=[];grp=[]
    for gi,(n,(a,ref)) in enumerate(G.items()):
        s=np.fromfile(f'out/cars/g_{car}_{n}.see','<u4');assert len(s)==len(a);m=(s>0)&(a[:,0,9]<.5);i=np.nonzero(m)[0]
        T.append(a[i][:,:,:3].astype(float));N.append(a[i][:,:,3:6].astype(float));who+=[ref[j] for j in i];vis.append(s[i]);grp+=[gi]*len(i);part+=[ref[j][0] for j in i]
    T=np.concatenate(T);N=np.concatenate(N);vis=np.concatenate(vis);grp=np.array(grp);part=np.array(part);n=len(T);names=list(G);turn=[];both=[];FB=np.zeros(len(P['B']),bool)
    for gi,(g,(a,ref)) in enumerate(G.items()):
        o=sides(a[:,:,:3].astype(float));t=o[1]>o[0]+.12;w=(np.minimum(o[0],o[1])>.22);i=np.nonzero((np.fromfile(f'out/cars/g_{car}_{g}.see','<u4')>0)&(a[:,0,9]<.5))[0];turn.append(t[i]);both.append(w[i])
        for j,r in enumerate(ref):
            if r[0]=='B':FB[r[1]]=t[j]
    turn=np.concatenate(turn);both=np.concatenate(both);T[turn]=T[turn][:,[0,2,1]];N[turn]=N[turn][:,[0,2,1]]
    ar=np.linalg.norm(np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]),axis=1)/2;ok=ar>1e-9
    # trim that has a twin on the other side shares its paint. Bodywork does not: numbers must read the right way round
    twin=np.full(n,-1);roll=np.zeros(n,int);first={}
    h=np.sort(key(T),1);hf=np.sort(key(T,True),1);kt=key(T);kf=key(T,True);free=~np.isin(part,['B','GL','FB','RV'])
    wheel=np.array([names[g].startswith('wheel') for g in grp])
    # front and rear wheels that are the same wheel at another size
    for i in range(n):
        if not ok[i]:continue
        k=(tuple(h[i]),grp[i] if wheel[i] else -1);
        if free[i]:
            j=first.get((tuple(hf[i]),k[1]))
            if j is None:j=first.get(k)
            if j is not None and j!=i:
                a=kt[j]
                for ks in(kf[i],kt[i]):
                    p=[int(np.nonzero(a==v)[0][0]) if (a==v).any() else -1 for v in ks]
                    if sorted(p)==[0,1,2]:twin[i]=j;roll[i]=p[0]*9+p[1]*3+p[2];break
                if twin[i]>=0:continue
            first.setdefault(k,i)
    if 'wheelF' in names and 'wheelR' in names and len(G['wheelR'][0])%len(G['wheelF'][0])==0:
        f,r=[np.nonzero(grp==names.index(q))[0] for q in('wheelF','wheelR')];W={who[i][1]:i for i in f};a=T[f];b=T[r];c=0
        for i in r:
            j=W.get(who[i][1]%len(G['wheelF'][0]))
            if j is None:continue
            if twin[j]>=0:twin[i]=twin[j];roll[i]=roll[j]
            else:twin[i]=j;roll[i]=0*9+1*3+2
            c+=1
        print('   rear wheel shares',c,'of',len(r),'size',np.ptp(b.reshape(-1,3),0)/np.ptp(a.reshape(-1,3),0))
    own=np.nonzero(ok&(twin<0))[0]
    # what is hardly ever seen gets fewer dots
    nn=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]);nn/=np.linalg.norm(nn,axis=1,keepdims=True)+1e-12
    dens=vis/np.maximum(ar,1e-7);med=np.median(dens[own])
    A=xatlas.Atlas();sets=[]
    q=np.where(np.isin(part,['B']),1.0,np.where(np.isin(part,['GL']),.55,.8));q=np.where(wheel,.75,q);under=(nn[:,1]<-.6)&~wheel;q=np.where(under,q*.4,q);q=np.where(dens<med*.12,q*.5,q)
    for w in np.unique(np.round(q[own],3)):
        for p in np.unique(part[own]):
            i=own[(np.round(q[own],3)==w)&(part[own]==p)]
            if not len(i):continue
            X=T[i].reshape(-1,3);V,ix=np.unique(np.round(X*20000).astype(np.int64),axis=0,return_inverse=True);F=ix.reshape(-1,3).astype(np.uint32)
            A.add_mesh((V/20000*w).astype('<f4'),F);sets.append(i)
    co=xatlas.ChartOptions();co.max_iterations=2;co.max_cost=3.0;co.normal_deviation_weight=1.6
    lo,hi=40.,400.;best=None
    A2=None;po=xatlas.PackOptions();po.resolution=SIZE;po.padding=2;po.bilinear=True;po.create_image=False;po.rotate_charts=True
    # as many dots to the metre as still fit on one sheet
    def pack(t):
        A=xatlas.Atlas()
        for i in sets:
            w=q[i[0]];X=T[i].reshape(-1,3);V,ix=np.unique(np.round(X*20000).astype(np.int64),axis=0,return_inverse=True);A.add_mesh((V/20000*w).astype('<f4'),ix.reshape(-1,3).astype(np.uint32))
        po.texels_per_unit=t;A.generate(co,po);return A
    for _ in range(7):
        t=(lo+hi)/2;a=pack(t)
        if a.atlas_count==1 and max(a.width,a.height)<=SIZE:lo=t;best=(t,a)
        else:hi=t
    t,A=best;UV=np.full((n,3,2),np.nan)
    for s,i in enumerate(sets):
        vm,F,uv=A[s];assert len(F)==len(i);u=uv[F]*np.array([A.width,A.height])/SIZE
        # xatlas may turn the corners round: match them by the vertex they came from
        X=T[i].reshape(-1,3);V,ix=np.unique(np.round(X*20000).astype(np.int64),axis=0,return_inverse=True);src=ix.reshape(-1,3);got=vm[F]
        for c in range(3):
            d=(got==src[:,c:c+1]).argmax(1);UV[i,c]=u[np.arange(len(i)),d]
    for i in np.nonzero(twin>=0)[0]:
        r=roll[i];UV[i]=UV[twin[i]][[r//9,r//3%3,r%3]]
    ow=twin<0
    for p in P:
        U=np.full((len(P[p]),3,2),-9.,'<f4');j=[i for i in own if who[i][0]==p]
        for i in j:U[who[i][1]]=UV[i][[0,2,1]] if turn[i] else UV[i]
        U.tofile(f'out/skin/{car}_{p}.uv')
    # a sheet that is seen from both sides, and has no other side of its own, gets one
    hh=np.sort(key(T),1);fnn=nn;seen={}
    for i in range(n):seen.setdefault(tuple(hh[i]),[]).append(i)
    ex=np.array([i for i in np.nonzero(both&ok)[0] if len(seen[tuple(hh[i])])==1],int)
    T=np.concatenate([T,T[ex][:,[0,2,1]]]);N=np.concatenate([N,-N[ex][:,[0,2,1]]]);UV=np.concatenate([UV,UV[ex][:,[0,2,1]]]);grp=np.concatenate([grp,grp[ex]]);part=np.concatenate([part,part[ex]]);vis=np.concatenate([vis,vis[ex]]);ow=np.concatenate([ow,np.zeros(len(ex),bool)]);ok=np.concatenate([ok,ok[ex]])
    print('   turned',int(turn.sum()),'doubled',len(ex))
    np.savez(f'out/skin/{car}.npz',T=T,N=N,UV=UV,grp=grp,names=names,part=part,vis=vis,own=ow&ok,ok=ok,FB=FB,W=np.array([names[g].startswith(('wheel','spin')) for g in grp]))
    print(car,'triangles',n,'own',len(own),'dots/m',round(t),'mm/dot on body',round(1000/t,1),'charts',A.chart_count,'use',round(A.utilization if not hasattr(A.utilization,'__len__') else A.utilization[0],2),flush=True)
for c in(sys.argv[1:] or S['order']):main(c)
