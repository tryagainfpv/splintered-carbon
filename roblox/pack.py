# Turns what bake.mjs painted into compact data: pictures with a palette, meshes with shared corners. All squeezed with zstd
import numpy as np,json,struct,math,sys,os
from PIL import Image
import zstandard
O='out/';info=json.load(open(O+'info.json'));blobs=[]
def add(kind,name,raw,**k):
    z=zstandard.ZstdCompressor(level=19,write_content_size=True).compress(raw);blobs.append((dict(kind=kind,name=name,raw=len(raw),**k),z))
def tex(name,file,w,h,colours=128):
    im=Image.frombytes('RGBA',(w,h),open(O+file+'.rgba','rb').read()).convert('RGB');q=im.quantize(colours,method=Image.MEDIANCUT,dither=0);p=(q.getpalette()+[0]*768)[:768]
    add('tex',name,bytes(p)+q.tobytes(),w=w,h=h)
def centre(P):
    lo,hi=P.min(0),P.max(0);return (lo+hi)/2
MAX=19000
def mesh(name,P,scale,group,uv=None,col=None,key=None,keys=None,**k):
    # P: triangles x 3 x 3 in metres. scale: how many steps to the metre
    P=np.asarray(P,float);n=len(P);part=0
    e1=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]);ok=np.linalg.norm(e1,axis=1)>1e-9
    P=P[ok];uv=uv[ok] if uv is not None else None;col=col[ok] if col is not None else None;key=key[ok] if key is not None else None
    for a in range(0,len(P),MAX):
        Q=P[a:a+MAX];c=np.round(centre(Q.reshape(-1,3)),3);I=np.round((Q-c)*scale).astype(np.int64).reshape(-1,3);assert abs(I).max()<32767,(name,abs(I).max())
        V,ix=np.unique(I,axis=0,return_inverse=True);ix=ix.reshape(-1,3);good=(ix[:,0]!=ix[:,1])&(ix[:,1]!=ix[:,2])&(ix[:,0]!=ix[:,2]);out=[];m=dict(group=group,c=[float(v) for v in c],scale=scale,**k)
        if uv is not None:
            U,ux=np.unique(uv[a:a+MAX].reshape(-1,2),axis=0,return_inverse=True);ux=ux.reshape(-1,3);T=np.concatenate([ix,ux],1)[good];body=V.astype('<i2').tobytes()+U.astype('<u2').tobytes()+T.astype('<u2').tobytes();m.update(nv=len(V),nu=len(U),nt=len(T))
            assert len(V)<65536 and len(U)<65536;add('uv',name,body,**m)
        elif col is not None:
            C,cx=np.unique(col[a:a+MAX],axis=0,return_inverse=True);T=np.concatenate([ix,cx.reshape(-1,1)],1)[good];body=V.astype('<i2').tobytes()+C.astype('u1').tobytes()+(b'\0' if len(C)%2 else b'')+T.astype('<u2').tobytes();m.update(nv=len(V),nc=len(C),nt=len(T));add('col',name,body,**m)
        elif key is not None:
            C,cx=np.unique(key[a:a+MAX],axis=0,return_inverse=True);T=np.concatenate([ix,cx.reshape(-1,1)],1)[good];body=V.astype('<i2').tobytes()+C.astype('u1').tobytes()+T.astype('<u2').tobytes();m.update(nv=len(V),nc=len(C),nt=len(T));add('key',name,body,**m)
        else:
            body=V.astype('<i2').tobytes()+ix[good].astype('<u2').tobytes();m.update(nv=len(V),nt=int(good.sum()));add('one',name,body,**m)
        part+=1
    return len(P)
tot=0
# ---- the ground: big squares where it is flat, small ones where it is not
info_floor=None
W8=[(math.cos(i*math.pi/4+math.pi/8),math.sin(i*math.pi/4+math.pi/8)) for i in range(8)]
edge=lambda x,z:max(x*a+z*b for a,b in W8)-118
def fl(x,z):
    r=math.hypot(x,z);y=0
    if r<34:y-=3.5*(1+math.cos(math.pi*max(0,r-5)/29))
    b=edge(x,z)+13
    return y+(b*b/169*6 if b>0 else 0)
for i in range(4):
    for j in range(4):
        X0,Z0=-128+i*64,-128+j*64;T=[];Uv=[]
        def cell(x,z,s):
            if min(edge(x+a*s,z+b*s) for a in(0,.5,1) for b in(0,.5,1))>3.5:return
            C=[fl(x+a*s,z+b*s) for a,b in((0,0),(0,1),(1,1),(1,0))]
            if s>1:
                bad=0
                for a in(.125,.25,.5,.75,.875):
                    for b in(.125,.25,.5,.75,.875):
                        t=C[0]*(1-a)*(1-b)+C[1]*(1-a)*b+C[2]*a*b+C[3]*a*(1-b)
                        if abs(fl(x+a*s,z+b*s)-t)>.012:bad=1
                if bad:
                    for a in(0,.5):
                        for b in(0,.5):cell(x+a*s,z+b*s,s/2)
                    return
            q=[(x,C[0],z),(x,C[1],z+s),(x+s,C[2],z+s),(x+s,C[3],z)];u=[((p[0]-X0)/64*16384,(p[2]-Z0)/64*16384) for p in q]
            for t in((0,1,2),(0,2,3)):T.append([q[k] for k in t]);Uv.append([u[k] for k in t])
        for a in range(4):
            for b in range(4):cell(X0+a*16,Z0+b*16,16)
        if not T:continue
        tex(f'floor{i}{j}',f'floor{i}{j}',1024,1024,160);tot+=mesh(f'floor{i}{j}',T,200,'map',uv=np.round(np.array(Uv)).astype(int),tex=f'floor{i}{j}')
# ---- buildings. Painted faces are drawn on both sides
for k in range(info['pages']):
    a=np.frombuffer(open(O+f'big{k}.i16','rb').read(),'<i2').reshape(-1,3,5);P=a[:,:,:3]/100;U=a[:,:,3:].astype(int)
    P=np.concatenate([P,P[:,::-1]]);U=np.concatenate([U,U[:,::-1]]);tex(f'page{k}',f'page{k}',1024,1024,160);tot+=mesh(f'page{k}',P,200 if abs(P).max()<160 else 100,'map',uv=U,tex=f'page{k}')
def cols(a):
    a=a.astype(np.int64)&0xffff;return np.stack([a[:,0,3]>>8,a[:,0,3]&255,a[:,0,4]&255],1)
for n in('near','far'):
    a=np.frombuffer(open(O+f'small_{n}.i16','rb').read(),'<i2').reshape(-1,3,5);C=(cols(a)//6)*6
    P=a[:,:,:3]/100
    if n=='far':
        R=280;disc=[[(0,-9,0),(R*math.cos((i+1)/40*2*math.pi),-9,R*math.sin((i+1)/40*2*math.pi)),(R*math.cos(i/40*2*math.pi),-9,R*math.sin(i/40*2*math.pi))] for i in range(40)]
        P=np.concatenate([P,np.array(disc)]);C=np.concatenate([C,np.tile([[84,54,72]],(40,1))])
        keep=np.linalg.norm(P[:,:,[0,2]],axis=2).max(1)<283;P=P[keep];C=C[keep]
    tot+=mesh('small_'+n,P,100,'map',col=C)
a=np.frombuffer(open(O+'lamps.i16','rb').read(),'<i2').reshape(-1,3,5);C=(cols(a)//32)*32+16
for i,c in enumerate(np.unique(C,axis=0)):tot+=mesh(f'lamp{i}',a[(C==c).all(1)][:,:,:3]/100,100,'lamp',rgb=[int(v) for v in np.minimum(c,255)])
# ---- resin and sky
tex('slag','slag',512,512,24);n=14;s=22/n;T=[];Uv=[]
for i in range(n):
    for j in range(n):
        x,z=-11+i*s,-11+j*s;q=[(x,0,z),(x,0,z+s),(x+s,0,z+s),(x+s,0,z)];u=[((p[0]+11)/22*16384,(p[2]+11)/22*16384) for p in q]
        for t in((0,1,2),(0,2,3)):T.append([q[k] for k in t]);Uv.append([u[k] for k in t])
mesh('slag',T,200,'slag',uv=np.round(np.array(Uv)).astype(int),tex='slag')
for k in range(4):
    T=[];Uv=[];A,B=24,20
    f=lambda i,j:(lambda a,e:(math.cos(e)*math.cos(a),math.sin(e),math.cos(e)*math.sin(a)))((k+i/A)*math.pi/2,-.16+(math.pi/2+.16)*j/B)
    for i in range(A):
        for j in range(B):
            q=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)];p=[f(*v) for v in q];u=[(8+(v[0]/A)*(16384-16),8+(1-v[1]/B)*(16384-16)) for v in q]
            for t in((0,1,2),(0,2,3)):T.append([p[v] for v in t]);Uv.append([u[v] for v in t])
    tex(f'sky{k}',f'sky{k}',1024,1024,128);mesh(f'sky{k}',np.array(T),20000,'sky',uv=np.round(np.array(Uv)).astype(int),tex=f'sky{k}')
# ---- cars: every triangle keeps its paint and one of 162 directions; the light is worked out in the game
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
DIR,_=ico(2);cars={}
for car in('ironwake','lastfare'):
    def load(n):return np.frombuffer(open(O+f'car_{car}_{n}.f32','rb').read(),'<f4').reshape(-1,3,10)
    parts=info[car]['parts'];A={n:load(n) for n in parts};allc=np.concatenate([a[a[:,0,9]<.5][:,0,6:9] for a in A.values()]);g=np.clip(allc,0,1)**(1/2.2)*255
    q=Image.fromarray(g.astype('u1').reshape(1,-1,3)).quantize(56,method=Image.MEDIANCUT,dither=0);pal=np.array(q.getpalette()[:56*3]).reshape(-1,3)
    def key(a):
        c=np.clip(a[:,0,6:9],0,1)**(1/2.2)*255;d=((c[:,None]-pal[None])**2).sum(2).argmin(1);nn=a[:,:,3:6].sum(1);nn/=np.linalg.norm(nn,axis=1,keepdims=True)+1e-9;return np.stack([d,(nn@DIR.T).argmax(1)],1)
    body=np.concatenate([A['paint'],A['trim'],A['tail'][A['tail'][:,0,9]<.5]]);lit=np.concatenate([a[a[:,0,9]>.5] for n,a in A.items() if not n.startswith('wheel')]);body=body[body[:,0,9]<.5]
    mesh('body',body[:,:,:3],6000,car,key=key(body))
    for n in A:
        if n.startswith('wheel') or n.startswith('spin'):a=A[n];mesh(n,a[:,:,:3],12000,car,key=key(a))
    # lamps glow by themselves: red at the back, the rest as they are
    L=(np.clip(lit[:,0,6:9],0,1)**(1/2.2)*255//40*40).astype(int);tl=lit[:,:,2].mean(1)<info[car]['wheels'][2][2]
    for i,c in enumerate(np.unique(L,axis=0)):
        for back in(0,1):
            m=(L==c).all(1)&(tl==bool(back))
            if m.any():mesh('glow',lit[m][:,:,:3],6000,car,rgb=[int(min(255,v+20) if v else 0) for v in c],back=back)
    # the ink line: the painted shell, a little larger, inside out
    a=A['paint'];P=a[:,:,:3].reshape(-1,3);Vq,ix=np.unique(np.round(P*2000).astype(int),axis=0,return_inverse=True);ix=ix.ravel();N=np.zeros((len(Vq),3));np.add.at(N,ix,a[:,:,3:6].reshape(-1,3));N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9;S=(Vq/2000+N*.017)[ix].reshape(-1,3,3);mesh('ink',S[:,::-1],6000,car)
    cars[car]=dict(pal=[[int(v) for v in p] for p in pal],wheels=info[car]['wheels'],turn=info[car]['turn'],spins=[s for s in info[car]['guns']])
# the barrel
a=np.frombuffer(open(O+'barrel.f32','rb').read(),'<f4').reshape(-1,3,10);SUN=np.array(info['sun']);L=info['light']
def light(alb,n):
    ramp=np.array([70,118,205,255])/255;d=(n@SUN)*.5+.5;r=ramp[np.clip((d*4).astype(int),0,3)][:,None];h=(n[:,1]*.5+.5)[:,None];c=alb/math.pi*(r*np.array(L['sunC'])*L['sunI']+(np.array(L['earth'])*(1-h)+np.array(L['sky'])*h)*L['hemi']);return finish(c)
def finish(c):
    c=c*1.12;c=c/(1+c.max(1,keepdims=True)*.22);g=(c@np.array([.3,.59,.11]))[:,None];c=g+(c-g)*1.18;t=np.clip(g/.35,0,1);k=(1-t*t*(3-2*t))*.55;c=c*(1-k*np.array([[.2,.14,-.16]]));return np.round(255*np.clip(c,0,1)**(1/2.2)).astype(int)
nn=a[:,:,3:6].sum(1);nn/=np.linalg.norm(nn,axis=1,keepdims=True);mesh('barrel',a[:,:,:3],6000,'barrel',col=light(a[:,0,6:9],nn))
# ---- smoke and fire: lumps of the same shape as in the shader. Smoke is white with steps of shade in it, to be tinted; fire has its own colours
def fr(x):return x-np.floor(x)
def h31(p):p=fr(p*.3183+.1)*17;return fr(p[:,0]*p[:,1]*p[:,2]*(p.sum(1)))
def ns(x):
    i=np.floor(x);f=x-i;f=f*f*(3-2*f);m=lambda a,b,t:a+(b-a)*t;H=lambda a,b,c:h31(i+np.array([a,b,c]))
    return m(m(m(H(0,0,0),H(1,0,0),f[:,0]),m(H(0,1,0),H(1,1,0),f[:,0]),f[:,1]),m(m(H(0,0,1),H(1,0,1),f[:,0]),m(H(0,1,1),H(1,1,1),f[:,0]),f[:,1]),f[:,2])
V,F=ico(3)
for v in range(4):
    s=(.13+v*.24)*37;o=np.array([s,s*.7,s*1.3]);bump=lambda p:(1-abs(ns(p*1.7+o)*2-1))*.40+(1-abs(ns(p*3.9+o*1.7)*2-1))*.20;P=V*(.74+bump(V))[:,None];T=P[F];n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]);n/=np.linalg.norm(n,axis=1,keepdims=True);mid=T.mean(1);l=(n@SUN)*.6+n[:,1]*.28+.12
    st=np.where(l>.46,1,np.where(l>.12,.66,np.where(l>-.18,.42,.26)))[:,None];tint=np.where((l>.46)[:,None],[1.22,1.02,.90],[.72,.62,.92]);c=st*tint/1.22;mesh(f'smoke{v}',T,6000,'puff',col=np.round(255*np.clip(c,0,1)**(1/2.2)).astype(int),v=v,stage=0)
    k=ns(mid*2.6+s)*.6+ns(mid*6.1+s*1.3)*.4;out=(n*mid/np.linalg.norm(mid,axis=1,keepdims=True)).sum(1)
    for stage,heat in((1,.52),(2,.86)):
        h=heat*1.55+(k-.5)*.95-(1-out)*.5-.12;c=np.select([(h>1.0)[:,None],(h>.80)[:,None],(h>.55)[:,None],(h>.40)[:,None],(h>.32)[:,None]],[[[3.6,2.9,1.55]],[[3.1,1.5,.20]],[[2.5,.62,.07]],[[1.05,.13,.05]],[[.20,.03,.05]]],np.array([[.075,.062,.078]])*st*tint);mesh(f'fire{v}_{stage}',T,6000,'puff',col=finish(np.array(c,float)),v=v,stage=stage)
# a burst of light, a ring, a shadow, a scorch
def fan(pts,flip=0):
    r=[[(0,0,0),pts[(i+1)%len(pts)],pts[i]] for i in range(len(pts))];return [t[::-1] for t in r] if flip else r
star=[((.26 if i%2 else .62+.38*abs(math.sin(i*2.7)))*math.cos(i/22*2*math.pi),(.26 if i%2 else .62+.38*abs(math.sin(i*2.7)))*math.sin(i/22*2*math.pi),0) for i in range(22)];mesh('star',fan(star)+fan(star,1),20000,'fx')
ring=[];N=48
for i in range(N):
    a,b=i/N*2*math.pi,(i+1)/N*2*math.pi;q=[(r*math.cos(t),0,r*math.sin(t)) for r,t in((.82,a),(1,a),(1,b),(.82,b))]
    ring+=[[q[0],q[2],q[1]],[q[0],q[3],q[2]],[q[0],q[1],q[2]],[q[0],q[2],q[3]]]
mesh('ring',ring,20000,'fx')
sh=[]
for i in range(28):
    t=i/28*2*math.pi;c,s=math.cos(t),math.sin(t);k=(abs(c)**5+abs(s)**5)**-.2;sh.append((c*k*.5,0,s*k*.5))
mesh('shadow',fan(sh),20000,'fx')
sc=[]
for i in range(44):
    t=i/44*2*math.pi;r=.5*(.62+.38*abs(math.sin(i*2.13)*math.cos(i*.7)));sc.append((r*math.cos(t),0,r*math.sin(t)))
mesh('scorch',fan(sc),20000,'fx')
json.dump(dict(items=[m for m,_ in blobs],cars=cars,sun=info['sun'],light=info['light'],dirs=[[round(float(v),5) for v in d] for d in DIR]),open(O+'pack.json','w'));open(O+'pack.bin','wb').write(b''.join(z for _,z in blobs))
off=0
for m,z in blobs:m['off']=off;m['len']=len(z);off+=len(z)
json.dump(dict(items=[m for m,_ in blobs],cars=cars,sun=info['sun'],light=info['light'],dirs=[[round(float(v),5) for v in d] for d in DIR]),open(O+'pack.json','w'))
print('arena triangles',tot,'data',round(off/1e6,2),'MB',len(blobs),'items');
for m,z in blobs:
    if m['kind']!='tex' and (m['group'] in('ironwake','lastfare') or m['name'].startswith('small') or m['name'].startswith('page')):print(m['group'],m['name'],m['nt'],'tris',m.get('nc',''),end=' | ')
