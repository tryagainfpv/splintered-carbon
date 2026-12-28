import json,numpy as np,zstandard,math,os,meshoptimizer as mo
from scipy.spatial import cKDTree
from PIL import Image
def even_(im,n):
    # a palette in which small patches of a colour count for more than their size
    a=np.asarray(im).reshape(-1,3);k=(a>>2).astype(int);k=k[:,0]*4096+k[:,1]*64+k[:,2];u,ix,c=np.unique(k,return_inverse=True,return_counts=True);m=np.stack([np.bincount(ix.ravel(),a[:,j])/c for j in range(3)],1)
    keep=c>5;m,w=m[keep],c[keep]**.4;w=w/w.min();from scipy.cluster.vq import kmeans2
    first=[int(np.argmax(w))];d=((m-m[first[0]])**2).sum(1)
    for _ in range(n-1):i=int(np.argmax(d*w));first.append(i);d=np.minimum(d,((m-m[i])**2).sum(1))
    P=m[first].copy()
    for _ in range(12):
        t=cKDTree(P).query(m)[1];W=np.bincount(t,w,minlength=n);P=np.where(W[:,None]>0,np.stack([np.bincount(t,m[:,j]*w,minlength=n) for j in range(3)],1)/np.maximum(W,1e-9)[:,None],P)
    P=np.round(P).clip(0,255);t=cKDTree(P).query(a.astype(float))[1].astype('u1');q=Image.fromarray(t.reshape(im.height,im.width),'P');q.putpalette([int(v) for v in P.ravel()]);return q
class Pack:
    def __init__(s):s.blobs=[]
    def add(s,raw,**m):s.blobs.append((dict(m,raw=len(raw)),zstandard.ZstdCompressor(level=17,write_content_size=True).compress(raw)))
    def tex(s,name,file,w,h,colours=144,clear=False,even=False):
        # clear: parts of it can be seen through, and that is kept as well
        im=Image.frombytes('RGBA',(w,h),open(file,'rb').read());A=im.getchannel('A').tobytes() if clear else b'';im=im.convert('RGB');q=im.quantize(colours,method=Image.MEDIANCUT,dither=0) if not even else even_(im,colours);p=(q.getpalette()+[0]*768)[:768];s.add(bytes(p)+q.tobytes()+A,kind='tex',name=name,w=w,h=h,**({'clear':1} if clear else {}))
    def mesh(s,T,X,kind,scale=400,**k):
        n=0;MAX=19500
        if k.get('group')!='sky' and len(T):
            e=np.ptp(np.asarray(T).reshape(-1,3),axis=0);ax=int(np.argmax(e))
            if e[ax]*3.5>2030:
                # Roblox allows no part over 2048 studs
                c=np.asarray(T)[:,:,ax].mean(1);m=c>np.median(c);return sum(s.mesh(np.asarray(T)[q],np.asarray(X)[q] if X is not None else None,kind,scale,**k) for q in(m,~m))
        for a in range(0,len(T),MAX):n+=s.one(T[a:a+MAX],X[a:a+MAX] if X is not None else None,kind,scale,**k)
        return n
    def skin(s,T,N,U,scale,**k):
        # places, facings and sheet corners, each kept once; nine numbers to a triangle
        n=0
        for a in range(0,len(T),19500):
            t,nn,u=T[a:a+19500],N[a:a+19500],U[a:a+19500];c=np.round((t.reshape(-1,3).min(0)+t.reshape(-1,3).max(0))/2,3);sc=float(min(scale,32000/(abs(t-c).max()+1e-6)))
            V,i=np.unique(np.round((t-c)*sc).astype(np.int64).reshape(-1,3),axis=0,return_inverse=True);i=i.reshape(-1,3);ok=(i[:,0]!=i[:,1])&(i[:,1]!=i[:,2])&(i[:,0]!=i[:,2])
            q=nn/(np.linalg.norm(nn,axis=2,keepdims=True)+1e-9);Q,j=np.unique(np.round(q*62).astype(np.int64).reshape(-1,3),axis=0,return_inverse=True);W,w=np.unique(np.round(u*16384).astype(np.int64).clip(0,16384).reshape(-1,2),axis=0,return_inverse=True)
            m=max(len(V),len(Q),len(W));assert m<60000
            b=V.astype('<i2').tobytes()+W.astype('<u2').tobytes()+Q.astype('i1').tobytes();b+=b'\0'*(len(b)%2);b+=np.concatenate([i,w.reshape(-1,3),j.reshape(-1,3)],1)[ok].astype('<u2').tobytes()
            s.add(b,kind='skin',c=[float(v) for v in c],scale=sc,nv=len(V),nu=len(W),nn=len(Q),nt=int(ok.sum()),**k);n+=int(ok.sum())
        return n
    def one(s,P_,X,kind,sc,**k):
        if not len(P_):return 0
        c=np.round((P_.reshape(-1,3).min(0)+P_.reshape(-1,3).max(0))/2,3);ext=abs(P_-c).max()+1e-6;sc=float(min(sc,32000/ext));I=np.round((P_-c)*sc).astype(np.int64).reshape(-1,3);V,ix=np.unique(I,axis=0,return_inverse=True);ix=ix.reshape(-1,3);ok=(ix[:,0]!=ix[:,1])&(ix[:,1]!=ix[:,2])&(ix[:,0]!=ix[:,2])
        if not ok.any():return 0
        h=dict(k,kind=kind,c=[float(v) for v in c],scale=sc,nv=len(V),nt=int(ok.sum()));body=V.astype('<i2').tobytes()
        if kind=='uv':U,u=np.unique(np.round(X.reshape(-1,2)*16384).astype(int).clip(0,16384),axis=0,return_inverse=True);h['nu']=len(U);body+=U.astype('<u2').tobytes()+np.concatenate([ix,u.reshape(-1,3)],1)[ok].astype('<u2').tobytes()
        elif kind=='one':body+=ix[ok].astype('<u2').tobytes()
        else:C,u=np.unique(X,axis=0,return_inverse=True);h['nc']=len(C);body+=C.astype('u1').tobytes();body+=b'\0'*(len(body)%2);body+=np.concatenate([ix,u.reshape(-1,1)],1)[ok].astype('<u2').tobytes()
        assert len(V)<60000;s.add(body,**h);return h['nt']
    def save(s,path,**meta):
        off=0
        for m,z in s.blobs:m['off']=off;m['len']=len(z);off+=len(z)
        meta['items']=[m for m,_ in s.blobs];json.dump(meta,open(path+'.json','w'));open(path+'.bin','wb').write(b''.join(z for _,z in s.blobs));return off
def thin(T,err,lock=True):
    V,ix=np.unique(np.round(T.reshape(-1,3)*20000).astype(np.int64),axis=0,return_inverse=True);V=(V/20000).astype('<f4');ix=ix.ravel().astype('<u4').reshape(-1,3);ok=(ix[:,0]!=ix[:,1])&(ix[:,1]!=ix[:,2])&(ix[:,0]!=ix[:,2]);ix=np.ascontiguousarray(ix[ok].ravel())
    if len(ix)<9:return V[ix].reshape(-1,3,3).astype(float)
    out=np.zeros(len(ix),'<u4');n=mo.simplify(out,ix,V,target_index_count=0,target_error=err,options=(1|4) if lock else (4|8));return V[out[:n]].reshape(-1,3,3).astype(float)
def fewer(T,N,U,err,target):
    # the same sheet on a simpler shape
    A=np.concatenate([np.round(T.reshape(-1,3)*20000),np.round(U.reshape(-1,2)*16384),np.round(N.reshape(-1,3)*20)],1).astype(np.int64);_,f,ix=np.unique(A,axis=0,return_index=True,return_inverse=True);V=np.ascontiguousarray(T.reshape(-1,3)[f].astype('<f4'));at=np.ascontiguousarray(np.concatenate([U.reshape(-1,2)[f]*2,N.reshape(-1,3)[f]*.15],1).astype('<f4'));ix=np.ascontiguousarray(ix.ravel().astype('<u4'))
    out=np.zeros(len(ix),'<u4');n=mo.simplify(out,ix,V,target_index_count=int(target)*3,target_error=err,options=8);k=out[:n].reshape(-1,3);return T.reshape(-1,3)[f][k],N.reshape(-1,3)[f][k],U.reshape(-1,2)[f][k]
def nrm(T):n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]);return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-12)
def redo(T,K,group,err,lock=True):
    oT,oK=[],[]
    for g in np.unique(group):
        m=group==g;t=thin(T[m],err,lock)
        if not len(t):continue
        n=nrm(t);old=T[m];ok=nrm(old);kd=cKDTree(old.mean(1));k=min(12,len(old));d,i=kd.query(t.mean(1),k=k);d=d.reshape(len(t),k);i=i.reshape(len(t),k);s=(ok[i]*n[:,None]).sum(2)-d*1.5;b=i[np.arange(len(t)),s.argmax(1)];oT.append(t);oK.append(K[m][b])
    return (np.concatenate(oT),np.concatenate(oK)) if oT else (np.zeros((0,3,3)),K[:0])
def ico(n):
    t=(1+5**.5)/2;V=[np.array(v,float)/math.hypot(1,t) for v in[(-1,t,0),(1,t,0),(-1,-t,0),(1,-t,0),(0,-1,t),(0,1,t),(0,-1,-t),(0,1,-t),(t,0,-1),(t,0,1),(-t,0,-1),(-t,0,1)]];F=[(0,11,5),(0,5,1),(0,1,7),(0,7,10),(0,10,11),(1,5,9),(5,11,4),(11,10,2),(10,7,6),(7,1,8),(3,9,4),(3,4,2),(3,2,6),(3,6,8),(3,8,9),(4,9,5),(2,4,11),(6,2,10),(8,6,7),(9,8,1)]
    for _ in range(n):
        m={};G=[]
        def mid(a,b):
            k=(min(a,b),max(a,b))
            if k not in m:v=V[a]+V[b];V.append(v/np.linalg.norm(v));m[k]=len(V)-1
            return m[k]
        for a,b,c in F:x,y,z=mid(a,b),mid(b,c),mid(c,a);G+=[(a,x,z),(b,y,x),(c,z,y),(x,y,z)]
        F=G
    return np.array(V),np.array(F)
DIR,_=ico(2);AX=[int((DIR[:42]@np.array(a,float)).argmax()) for a in((1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1),(0,0,-1))]
NEAR=np.array([(DIR[:42]@d).argmax() for d in DIR]);FAR=np.array([AX[int((DIR[AX]@d).argmax())] for d in DIR])
def finish(c):
    c=c*1.12;c=c/(1+c.max(1,keepdims=True)*.22);g=(c@np.array([.3,.59,.11]))[:,None];c=g+(c-g)*1.18;t=np.clip(g/.35,0,1);k=(1-t*t*(3-2*t))*.55;c=c*(1-k*np.array([[.2,.14,-.16]]));return np.round(255*np.clip(c,0,1)**(1/2.2)).astype(int)
def light(alb,n,sun,L):
    ramp=np.array([70,118,205,255])/255;d=(n@sun)*.5+.5;r=ramp[np.clip((d*4).astype(int),0,3)][:,None];h=(n[:,1]*.5+.5)[:,None];return finish(alb/math.pi*(r*np.array(L['sunC'])*L['sunI']+(np.array(L['earth'])*(1-h)+np.array(L['sky'])*h)*L['hemi']))
glow=lambda c,k:finish(np.maximum(c-1,0)*k+.02)
def lua(v):
    if v is None:return 'nil'
    if isinstance(v,bool):return str(v).lower()
    if isinstance(v,(int,np.integer)):return repr(int(v))
    if isinstance(v,(float,np.floating)):return repr(int(v)) if v==int(v) else '%.6g'%v
    if isinstance(v,str):return json.dumps(v)
    if isinstance(v,(list,tuple,np.ndarray)):return '{'+','.join(lua(x) if x is not None else 'false' for x in v)+'}'
    return '{'+','.join((k if k.isidentifier() and k not in('end','in','do','for','if','and','or','not') else f'["{k}"]')+f'={lua(x)}' for k,x in v.items() if x is not None)+'}'
