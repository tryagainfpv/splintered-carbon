# Ink lines, contact shadows and the finished sheet of each car. -> out/skin/<car>.png, <car>_shine.png
import sys,json,time,numpy as np,cv2,trimesh
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from trimesh.ray.ray_pyembree import RayMeshIntersector as RMI
from lib import finish
S=json.load(open('out/specs.json'));W=2048
def rd(c,n):return np.concatenate([np.fromfile(f'out/skin/{c}_{n}{y}.raw','<f4').reshape(-1,W,4) for y in range(4)])[::-1]
def patches(T,N):
    # which triangles run smoothly into each other, and the sharp edges between those that do not
    n=len(T);V,ix=np.unique(np.round(T.reshape(-1,3)*2000).astype(np.int64),axis=0,return_inverse=True);F=ix.reshape(-1,3)
    fn=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]);ar=np.linalg.norm(fn,axis=1);fn/=ar[:,None]+1e-15
    e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]);f=np.tile(np.arange(n),3);c=np.repeat([0,1,2],n);s=np.sort(e,1);o=np.lexsort((s[:,1],s[:,0]));s=s[o];f=f[o];c=c[o];k=s[:,0].astype(np.int64)*len(V)+s[:,1];st=np.r_[True,k[1:]!=k[:-1]];g=np.cumsum(st)-1;cnt=np.bincount(g);first=np.nonzero(st)[0]
    pair=first[cnt==2];a,b=f[pair],f[pair+1]
    # the shading normals either side, at the corner both share
    ca=c[pair];na=N[a,ca];vid=F[a,ca];m=(F[b]==vid[:,None]).argmax(1);nb=N[b,m];smooth=((na*nb).sum(1)>.93)|((fn[a]*fn[b]).sum(1)>.88)
    P=coo_matrix((np.ones(smooth.sum()),(a[smooth],b[smooth])),shape=(n,n));_,lab=connected_components(P,False)
    size=np.bincount(lab,ar/2);bad=pair[~smooth];E=np.concatenate([bad,bad+1,first[cnt==1],first[cnt>2]]);
    # how thin a shape is: twice its area over the length of its rim
    ln=np.linalg.norm(T[f[E],(c[E]+1)%3]-T[f[E],c[E]],axis=1);rim=np.bincount(lab[f[E]],ln,minlength=len(size))
    return lab,np.minimum(np.sqrt(size),4*size/np.maximum(rim,1e-6)),f[E],c[E]
def main(car):
    t0=time.time();z=np.load(f'out/skin/{car}.npz');T,N,UV,grp,own=[z[k] for k in('T','N','UV','grp','own')];names=list(z['names']);part=z['part']
    paint=rd(car,'paint');P=rd(car,'place')[...,:3];Q=rd(car,'face');cov=Q[...,3]>0;Q=Q[...,:3];Q=Q/(np.linalg.norm(Q,axis=2,keepdims=True)+1e-9)
    tri=np.full((W,W),-1,np.int32);own_i=np.nonzero(own)[0]
    for i in own_i:cv2.fillConvexPoly(tri,np.round((UV[i]*W-.5)*16).astype(np.int32),int(i),shift=4)
    yx=np.nonzero(cov&(tri>=0));t=tri[yx];p=P[yx].astype(float);n=Q[yx].astype(float)
    # corner normals can point away from the face you see
    fn=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]);fn/=np.linalg.norm(fn,axis=1,keepdims=True)+1e-15;n*=np.where((n*fn[t]).sum(1)<0,-1,1)[:,None]
    ink=np.zeros(len(t));ao=np.ones(len(t));rng=np.random.default_rng(1)
    for g in range(len(names)):
        gi=np.nonzero(grp==g)[0];sel=np.nonzero(grp[t]==g)[0]
        if not len(sel) or not len(gi):continue
        lab,size,ef,ec=patches(T[gi],N[gi]);a=T[gi][ef,ec];b=T[gi][ef,(ec+1)%3];L=np.linalg.norm(b-a,axis=1);k=np.maximum(1,np.ceil(L/.003)).astype(int);r=np.repeat(np.arange(len(k)),k);u=(np.arange(len(r))-np.repeat(np.cumsum(k)-k,k)+.5)/k[r];X=a[r]+(b-a)[r]*u[:,None]
        back=np.full(len(T),-1);back[gi]=np.arange(len(gi));lt=lab[back[t[sel]]];kd=cKDTree(np.c_[X,lab[ef[r]]*50.]);d,_=kd.query(np.c_[p[sel],lt*50.],distance_upper_bound=.03,workers=2)
        sz=size[lt];w=np.clip(sz*.05,.0008,.0068);ink[sel]=np.clip((w-d)/.0016+.5,0,1)*np.clip((sz-.02)/.05,0,1)
        # everything of this group, lamps and hidden sides as well, can stand in the way
        A=np.fromfile(f'out/cars/g_{car}_{names[g]}.f32','<f4').reshape(-1,3,12)[:,:,:3].astype(float);R=RMI(trimesh.Trimesh(A.reshape(-1,3),np.arange(len(A)*3).reshape(-1,3),process=False))
        # one ray sample per two dots each way is enough for something this soft
        q=sel[(yx[0][sel]%2==0)&(yx[1][sel]%2==0)];nq=n[q];up=np.where(abs(nq[:,1:2])<.9,[[0,1.,0]],[[1.,0,0]]);tx=np.cross(up,nq);tx/=np.linalg.norm(tx,axis=1,keepdims=True);ty=np.cross(nq,tx);O=p[q]+nq*.0015
        occ=np.zeros(len(q));near=np.zeros(len(q));K=28;M=10
        def cast(D,far,o):
            h=np.zeros(len(o),bool);loc,ri,_=R.intersects_location(o,D,multiple_hits=False);dist=np.linalg.norm(loc-o[ri],axis=1);h[ri]=dist<far;return h
        for j in range(K):
            u1=(j+rng.random(len(q)))/K;ph=2*np.pi*((j*.618)%1+rng.random(len(q))*.2);s=np.sqrt(u1);D=tx*(s*np.cos(ph))[:,None]+ty*(s*np.sin(ph))[:,None]+nq*np.sqrt(1-u1)[:,None];occ+=cast(D,.45,O)
        for j in range(M):
            ph=2*np.pi*j/M;D=(tx*np.cos(ph)+ty*np.sin(ph))*.97+nq*.25;near=np.maximum(near,cast(D,.0095,O))
        im=np.zeros((W//2,W//2,2),'f4');c2=np.zeros((W//2,W//2),'f4');y,x=yx[0][q]//2,yx[1][q]//2;im[y,x,0]=occ/K;im[y,x,1]=near;c2[y,x]=1
        # fill the dots at the rims that no ray started from
        f=cv2.blur(im,(3,3));fc=cv2.blur(c2,(3,3))[...,None];im=np.where(c2[...,None]>0,im,f/np.maximum(fc,1e-6));im[...,0]=np.where(c2>0,.5*im[...,0]+.5*(f[...,0]/np.maximum(fc[...,0],1e-6)),im[...,0])
        v=im[yx[0][sel]//2,yx[1][sel]//2];ao[sel]=1-v[:,0];big=np.clip((sz-.03)/.05,0,1);ink[sel]=np.maximum(ink[sel],v[:,1]*big)
    c=paint[yx][:,:3].astype(float);gg=paint[yx][:,3]
    # light that does not move with the sun: sky from above, ground from below, less of it in the corners - in two soft steps, as if painted
    st=lambda a,b,x:(lambda k:k*k*(3-2*k))(np.clip((x-a)/(b-a),0,1))
    sh=.50+.26*st(.30,.38,ao)+.24*st(.56,.66,ao);wheel=np.array([q.startswith(('wheel','spin')) for q in names])[grp[t]];sh=np.where(wheel,.72+.28*st(.25,.5,ao),sh);h=np.where(wheel,1.08,.66+.34*(n[:,1]*.5+.5))
    lin=c*(sh*h)[:,None]*1.35;col=finish(lin).astype(float)/255
    INK=np.array([13,9,15])/255;col=col*(1-ink[:,None]*.9)+INK*ink[:,None]*.9
    out=np.zeros((W,W,3),'f4');m=np.zeros((W,W),'f4');out[yx]=col**2.2;m[yx]=1
    # shine: glass mirrors, bare metal glints, rubber and leather do not
    rough=np.full(len(T),.62);rough[np.isin(part,['GL','RV'])]=.12;rough[np.isin(part,['B','FB'])]=.30;lum=c.mean(1);rr=rough[t];rr=np.where(np.isin(part[t],['T','TU','FK'])&(lum>.12),.40,rr);rr=np.where((lum<.02)&~np.isin(part[t],['GL','B','RV','FB']),.85,rr);rr=np.where(gg<.99,np.maximum(rr,.75),rr);rr=np.maximum(rr,ink*.8);ro=np.zeros((W,W),'f4');ro[yx]=rr
    def small(a,f):
        k=a.shape[0]//f;s=k and W//f;A=cv2.resize(a*(m[...,None] if a.ndim==3 else m),(f,f),interpolation=cv2.INTER_AREA);B=cv2.resize(m,(f,f),interpolation=cv2.INTER_AREA);have=B>.02;A=np.where(have[...,None] if A.ndim==3 else have,A/np.maximum(B,1e-6)[...,None] if A.ndim==3 else A/np.maximum(B,1e-6),0).astype('f4');h=have.astype('f4')
        for _ in range(12):
            g=cv2.blur(A*(h[...,None] if A.ndim==3 else h),(3,3));b=cv2.blur(h,(3,3));new=(h==0)&(b>1e-5)
            A[new]=(g[new]/(b[new][:,None] if A.ndim==3 else b[new]));h[new]=1
        return A
    a=np.clip(small(out,1024),0,1)**(1/2.2);cv2.imwrite(f'out/skin/{car}.png',(a[...,::-1]*255+.5).astype('u1'));cv2.imwrite(f'out/skin/{car}_shine.png',(np.clip(small(ro,256),0,1)*255).astype('u1'))
    print(car,'sheet done',round(time.time()-t0,1),'s ink',round(ink.mean(),3),'dark',round((sh<.7).mean(),3),flush=True)
for c in(sys.argv[1:] or S['order']):main(c)
