"""Modelling kit for Splintered Carbon's vehicles. Runs Blender as a module (pip install bpy).
Metres. +z is forward, +x is the car's left, y is up. The origin is on the ground, half way between the axles.
Layers: B painted body, T trim, GL glass, TL tail lamps, WF WR wheels, TU turret, G0.. spinning barrels. Anchors (guns, pipes, lamps) go in s.info."""
import bpy,bmesh,math,json,sys
import numpy as np
from mathutils import Vector as V,Matrix as M,Quaternion as Q
from mathutils.bvhtree import BVHTree
from mathutils.geometry import delaunay_2d_cdt
pi=math.pi
def A(*a):return np.array(a[0] if len(a)==1 else a,float)
def nrm(v):v=A(v);return v/(np.linalg.norm(v)+1e-12)
def lerp(a,b,t):return a+(b-a)*t
def spline(P,n=8,closed=False):
    "a smooth curve through the points"
    P=[A(p) for p in P];N=len(P);o=[]
    for i in range(N if closed else N-1):
        a,b,c,d=(P[(i+k)%N] if closed else P[min(max(i+k,0),N-1)] for k in(-1,0,1,2))
        for j in range(n):
            t=j/n;o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    if not closed:o.append(P[-1])
    return o
def rnd(P,r,k=4):
    "round the corners of a flat outline. r: one radius, or one for each corner"
    P=[A(p) for p in P];n=len(P);o=[]
    for i,p in enumerate(P):
        q=r[i] if hasattr(r,'__len__') else r;a=P[i-1]-p;b=P[(i+1)%n]-p;la,lb=np.linalg.norm(a),np.linalg.norm(b);q=min(q,la*.45,lb*.45)
        if q<1e-4:o.append(p);continue
        a=p+a/la*q;b=p+b/lb*q
        for j in range(k+1):t=j/k;o.append((1-t)**2*a+2*t*(1-t)*p+t*t*b)
    return o
# colours: what the eye should see, before light. A first number above 1 is a lamp: 1 + brightness
PAL=dict(steel=(.44,.44,.46),plate=(.50,.49,.48),dark=(.13,.13,.145),black=(.055,.055,.065),rubber=(.085,.083,.09),gun=(.20,.20,.215),gunl=(.33,.33,.35),brass=(.74,.56,.24),chrome=(.74,.75,.78),
 rust=(.46,.25,.15),hazard=(.88,.62,.12),bone=(.88,.85,.78),red=(.72,.13,.08),orange=(.86,.40,.10),teal=(.20,.46,.50),olive=(.36,.38,.24),tan=(.66,.56,.40),leather=(.36,.21,.12),leatherb=(.095,.09,.10),
 gap=(.03,.03,.035),inner=(.05,.05,.06),bronze=(.48,.35,.22),alu=(.60,.60,.62),yellow=(.88,.60,.10),white=(.90,.90,.88),grille=(.09,.09,.10),
 head=(2.9,2.75,2.3),headw=(2.7,2.85,3.1),amber=(2.6,1.65,1.05),tail=(2.5,1.08,1.06),led=(2.3,2.6,3.0),blue=(1.05,1.6,2.9),redl=(2.9,1.08,1.06),green=(1.1,2.2,1.25),sign=(1.62,1.50,1.20))
def deg(*a):return tuple(math.radians(v) for v in a)
def rot(r):return M.Rotation(r[1],3,'Y')@M.Rotation(r[0],3,'X')@M.Rotation(r[2],3,'Z')
def aim(d,up=(0,1,0)):
    "turn +y toward d"
    return V((0,1,0)).rotation_difference(V(nrm(d))).to_matrix()
class Car:
    def __init__(s,key,**k):
        bpy.ops.wm.read_factory_settings(use_empty=True);s.key=key;s.ob=[];s.lay='T';s.info=dict(guns=[],pipes=[],lamps=[],pods=[]);s.__dict__.update(k);s.col=bpy.context.scene.collection;s.pal=dict(PAL)
    class On:
        def __init__(o,s,l):o.s=s;o.l=l
        def __enter__(o):o.w=o.s.lay;o.s.lay=o.l
        def __exit__(o,*a):o.s.lay=o.w
    def on(s,l):return Car.On(s,l)
    def add(s,v,f,mat='dark',m=False,name='o',lay=None,sharp=34):
        "m: also a mirrored copy on the other side"
        r=None
        for q in((1,-1) if m else (1,)):
            me=bpy.data.meshes.new(name);me.from_pydata([(p[0]*q,p[1],p[2]) for p in v],[],[tuple(x) if q>0 else tuple(reversed(x)) for x in f]);me.update();o=bpy.data.objects.new(name,me);s.col.objects.link(o);o['mat']=mat;o['lay']=lay or s.lay;o['sharp']=sharp;s.ob.append(o);r=r or o
        return r
    def place(s,v,at,r,q=None):
        R=q if q is not None else rot(r);return [tuple(R@V(p)+V(at)) for p in v]
    def box(s,w,h,d,at=(0,0,0),r=(0,0,0),mat='dark',m=False,bev=.008,taper=(1,1),shift=(0,0),seg=1,**k):
        "taper: size of the top against the bottom, across and along. shift: moves the top"
        x,y,z=w/2,h/2,d/2;tx,tz=taper;sx,sz=shift
        v=[(-x,-y,-z),(x,-y,-z),(x,-y,z),(-x,-y,z),(-x*tx+sx,y,-z*tz+sz),(x*tx+sx,y,-z*tz+sz),(x*tx+sx,y,z*tz+sz),(-x*tx+sx,y,z*tz+sz)];f=[(0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)]
        if bev:v,f=s.bevel(v,f,min(bev,min(w,h,d)*.3),seg)
        return s.add(s.place(v,at,r),f,mat,m,**k)
    def bevel(s,v,f,b,seg=1,ang=25):
        bm=bmesh.new();vs=[bm.verts.new(p) for p in v]
        for q in f:bm.faces.new([vs[i] for i in q])
        bm.normal_update();bmesh.ops.bevel(bm,geom=[e for e in bm.edges if e.is_manifold and e.calc_face_angle(0)>math.radians(ang)],offset=b,segments=seg,profile=.5,affect='EDGES',clamp_overlap=True);bm.verts.index_update();r=([tuple(p.co) for p in bm.verts],[tuple(p.index for p in q.verts) for q in bm.faces]);bm.free();return r
    def prism(s,P,t,at=(0,0,0),r=(0,0,0),mat='dark',m=False,bev=.006,axis='x',**k):
        "a flat outline given thickness t. axis x: outline is (z,y). z: (x,y). y: (x,z)"
        P=[A(p) for p in P];n=len(P);ar=sum(P[i-1][0]*P[i][1]-P[i][0]*P[i-1][1] for i in range(n));P=P if ar>0 else P[::-1];F={'x':lambda a,b,c:(c,b,a),'z':lambda a,b,c:(a,b,c),'y':lambda a,b,c:(a,c,b)}[axis]
        v=[F(p[0],p[1],-t/2) for p in P]+[F(p[0],p[1],t/2) for p in P];f=[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)]
        if axis=='z':f=[tuple(reversed(q)) for q in f]
        if bev:v,f=s.bevel(v,f,bev,1,40)
        return s.add(s.place(v,at,r),f,mat,m,**k)
    def rev(s,P,at=(0,0,0),d=(0,1,0),mat='steel',seg=16,m=False,q=None,ends=True,**k):
        "spin a profile of (radius, along) round the line d"
        n=len(P);v=[(p[0]*math.cos(2*pi*i/seg),p[1],p[0]*math.sin(2*pi*i/seg)) for i in range(seg) for p in P];f=[(i*n+j,i*n+j+1,(i+1)%seg*n+j+1,(i+1)%seg*n+j) for i in range(seg) for j in range(n-1)]
        if ends and P[0][0]>1e-6:f.append(tuple(i*n for i in range(seg)))
        if ends and P[-1][0]>1e-6:f.append(tuple(i*n+n-1 for i in reversed(range(seg))))
        return s.add(s.place(v,at,None,q or aim(d)),f,mat,m,**k)
    def cyl(s,r,L,at=(0,0,0),d=(0,1,0),mat='steel',seg=14,r2=None,bev=.006,m=False,**k):
        r2=r if r2 is None else r2;b=min(bev,r*.3,L*.3);P=[(r-b,-L/2),(r,-L/2+b),(r2,L/2-b),(r2-b,L/2)] if b>0 else [(r,-L/2),(r2,L/2)];return s.rev(P,at,d,mat,seg,m,**k)
    def cone(s,r,L,at,d,mat='plate',seg=7,m=False,**k):return s.rev([(r,0),(r*.45,L*.6),(0.0005,L)],at,d,mat,seg,m,**k)
    def ball(s,r,at,mat='steel',seg=14,sc=(1,1,1),m=False,lo=-90,**k):
        n=max(5,seg//2);P=[(max(1e-5,r*math.cos(t)),r*math.sin(t)) for t in np.linspace(math.radians(lo),pi/2,n+1)];v=[(p[0]*math.cos(2*pi*i/seg)*sc[0]+at[0],p[1]*sc[1]+at[1],p[0]*math.sin(2*pi*i/seg)*sc[2]+at[2]) for i in range(seg) for p in P];q=len(P);return s.add(v,[(i*q+j,i*q+j+1,(i+1)%seg*q+j+1,(i+1)%seg*q+j) for i in range(seg) for j in range(q-1)],mat,m,sharp=60,**k)
    def tube(s,P,r,mat='steel',seg=9,m=False,n=6,smooth=True,cap=True,**k):
        "a pipe along a path. r: one radius or one per point of the path"
        P=[A(p) for p in P];rs=r if hasattr(r,'__len__') else [r]*len(P);W=[np.append(p,q) for p,q in zip(P,rs)]
        if smooth and len(P)>2:W=spline(W,n)
        C=[w[:3] for w in W];T=[nrm(C[min(i+1,len(C)-1)]-C[max(i-1,0)]) for i in range(len(C))];u=nrm(np.cross(T[0],(0,1,0) if abs(T[0][1])<.9 else (1,0,0)));v=[]
        for i,c in enumerate(C):
            if i:u=nrm(u-T[i]*np.dot(u,T[i]))
            w=np.cross(T[i],u)
            for j in range(seg):t=2*pi*j/seg;v.append(c+(u*math.cos(t)+w*math.sin(t))*W[i][3])
        N=len(C);f=[(i*seg+j,i*seg+(j+1)%seg,(i+1)*seg+(j+1)%seg,(i+1)*seg+j) for i in range(N-1) for j in range(seg)]
        if cap:f+=[tuple(reversed(range(seg))),tuple((N-1)*seg+j for j in range(seg))]
        return s.add(v,f,mat,m,sharp=50,**k)
    def loft(s,R,mat='plate',m=False,cap=True,closed=True,**k):
        "rings of points joined into a skin"
        n=len(R[0]);v=[p for r in R for p in r];N=len(R);f=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(N-1) for j in range(n if closed else n-1)]
        if cap and closed:f+=[tuple(reversed(range(n))),tuple((N-1)*n+j for j in range(n))]
        return s.add(v,f,mat,m,**k)
    # ---- a car's skin. rows: z then half-section points (x,y) from the bottom edge up and over to the middle line
    def skin(s,rows,sub=5,mat='paint',lay='B',cor=.035,hard=(),sharp=30):
        "cor: how round the corners of the section are. hard: rows (by number) that keep a crease across the car"
        Z=[r[0] for r in rows];S=[[A(p) for p in r[1]] for r in rows];n=len(S[0]);zs=[]
        def at(i,t):
            a,b,c,d=max(i-1,0),i,i+1,min(i+2,len(Z)-1)
            if b in hard:a=b
            if c in hard:d=c
            return [.5*(2*S[b][k]+(S[c][k]-S[a][k])*t+(2*S[a][k]-5*S[b][k]+4*S[c][k]-S[d][k])*t*t+(3*S[b][k]-S[a][k]-3*S[c][k]+S[d][k])*t**3) for k in range(n)] if not(a==b and d==c) else [lerp(S[b][k],S[c][k],t) for k in range(n)]
        R=[]
        for i in range(len(Z)-1):
            m=max(1,round(sub*min(1,(Z[i+1]-Z[i])/.35)))
            for j in range(m):R.append((lerp(Z[i],Z[i+1],j/m),at(i,j/m)))
        R.append((Z[-1],S[-1]));rings=[]
        for z,P in R:
            C=cor if hasattr(cor,'__len__') else [cor]*n;H=[P[0]]
            for k in range(1,n-1):
                a=P[k-1]-P[k];b=P[k+1]-P[k];la,lb=np.linalg.norm(a)+1e-9,np.linalg.norm(b)+1e-9;q=min(C[k],la*.45,lb*.45);p=P[k]+a/la*q;w=P[k]+b/lb*q;H+=[p,(p+w)/4+P[k]/2,w]
            # a few more points across the top so that it can be crowned
            e=H[-1];top=[A(lerp(e[0],0,t),lerp(e[1],P[-1][1],1-(1-t)**2)) for t in(.33,.66)];H+=top+[A(0,P[-1][1])];L=[(p[0],p[1],z) for p in H];rings.append(L+[(-p[0],p[1],p[2]) for p in L[-2::-1]])
        o=s.loft(rings,mat,lay=lay,sharp=sharp);bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(o.data);bm.free();return o
    def cut(s,o,cs,keep=False):
        cs=cs if isinstance(cs,(list,tuple)) else [cs]
        for c in cs:
            md=o.modifiers.new('b','BOOLEAN');md.operation='DIFFERENCE';md.object=c;md.solver='EXACT';s.apply(o)
            if not keep:s.ob=[q for q in s.ob if q is not c];bpy.data.objects.remove(c)
        return o
    def apply(s,o):
        dg=bpy.context.evaluated_depsgraph_get();me=bpy.data.meshes.new_from_object(o.evaluated_get(dg),depsgraph=dg);o.modifiers.clear();o.data=me
    def arches(s,o,r,zs,y=None,x0=.45,x1=1.6,flat=.0):
        "open the wheel arches and put a dark tub inside each"
        for i,z in enumerate(zs):
            R=r[i] if hasattr(r,'__len__') else r;yy=(y[i] if hasattr(y,'__len__') else y) or s.R
            for q in(1,-1):s.cut(o,s.cyl(R,x1-x0,(q*(x0+x1)/2,yy,z),(1,0,0),'x',28,bev=0));P=[(R*1.0,0),(R*1.0,.62)];n=20;v=[];f=[]
            for q in(1,-1):
                v=[(q*x,yy+math.sin(t)*R,z+math.cos(t)*R) for x in(x0-.02,s.W-.05) for t in np.linspace(-.35,pi+.35,n)];f=[(j,j+1,n+j+1,n+j) for j in range(n-1)]+[tuple(range(n))];s.add(v,f,'inner')
    def slab(s,P,W,mat='paint',lay='B',bev=.03,seg=2,x0=None,m=False,taper=None,sharp=30):
        "a side outline (z,y) given the car's width. taper(y,z)->how far in the side sits there"
        P=[A(p) for p in P];n=len(P);ar=sum(P[i-1][0]*P[i][1]-P[i][0]*P[i-1][1] for i in range(n));P=P if ar>0 else P[::-1];a,b=(-W,W) if x0 is None else (x0,W);f_=taper or (lambda y,z:0)
        v=[(a+(f_(p[1],p[0]) if x0 is None else 0),p[1],p[0]) for p in P]+[(b-f_(p[1],p[0]),p[1],p[0]) for p in P];f=[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)]
        if bev:v,f=s.bevel(v,f,bev,seg,18)
        o=s.add(v,f,mat,m,lay=lay,sharp=sharp)
        for q in ([o] if not m else s.ob[-2:]):bm=bmesh.new();bm.from_mesh(q.data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(q.data);bm.free()
        return o
    # ---- laying things on a surface
    def tree(s,o):
        dg=bpy.context.evaluated_depsgraph_get();return BVHTree.FromObject(o,dg)
    AX={'x':((1,0,0),lambda a,b:(9,b,a)),'-x':((-1,0,0),lambda a,b:(-9,b,a)),'z':((0,0,1),lambda a,b:(a,b,12)),'-z':((0,0,-1),lambda a,b:(a,b,-12)),'y':((0,1,0),lambda a,b:(a,9,b))}
    def hit(s,T,a,b,ax):
        d,F=s.AX[ax];r=T.ray_cast(V(F(a,b)),-V(d));return (A(r[0]),A(r[1])) if r[0] else (None,None)
    def patch(s,o,P,ax='x',lift=.004,mat='glass',lay='GL',grid=.07,m=False,skirt=.012,holes=None,T=None):
        "a flat outline laid on a surface: windows, plates, badges"
        T=T or s.tree(o);P=[A(p) for p in P];n=len(P);dense=[]
        for i in range(n):
            a,b=P[i],P[(i+1)%n];k=max(1,int(np.linalg.norm(b-a)/grid))
            for j in range(k):dense.append(lerp(a,b,j/k))
        n=len(dense);lo=np.min(dense,0);hi=np.max(dense,0);pts=[V(p) for p in dense]
        def ins(p):
            c=False
            for i in range(n):
                a,b=dense[i-1],dense[i]
                if (a[1]>p[1])!=(b[1]>p[1]) and p[0]<(b[0]-a[0])*(p[1]-a[1])/(b[1]-a[1])+a[0]:c=not c
            return c and min(np.linalg.norm(p-q) for q in dense)>grid*.45
        for x in np.arange(lo[0]+grid/2,hi[0],grid):
            for y in np.arange(lo[1]+grid/2,hi[1],grid):
                if ins(A(x,y)):pts.append(V((x,y)))
        r=delaunay_2d_cdt(pts,[],[list(range(n))],1,1e-5);v2,fs=r[0],r[2];out=[];ok=[]
        for p in v2:
            h,nn=s.hit(T,p[0],p[1],ax);ok.append(h is not None);out.append(h+nn*lift if h is not None else A(0,0,0))
        fs=[f for f in fs if all(ok[i] for i in f)];D=V(s.AX[ax][0]);F=[]
        for f in fs:
            a,b,c=(V(out[i]) for i in f[:3]);F.append(tuple(f) if (b-a).cross(c-a).dot(D)>0 else tuple(reversed(f)))
        ed={}
        for f in F:
            for i in range(len(f)):e=(f[i],f[(i+1)%len(f)]);ed[e]=1
        bd=[e for e in ed if (e[1],e[0]) not in ed];k0=len(out);idx={}
        for a,b in bd:
            for i in(a,b):
                if i not in idx:
                    h,nn=s.hit(T,v2[i][0],v2[i][1],ax);idx[i]=len(out);out.append(h-nn*skirt)
            F.append((b,a,idx[a],idx[b]))
        return s.add(out,F,mat,m,lay=lay,sharp=40)
    def line(s,o,P,ax='x',w=.012,mat='gap',m=False,lift=.0025,T=None,closed=False,step=.05,lay=None):
        "a panel gap or a painted line that follows the surface"
        T=T or s.tree(o);P=[A(p) for p in P]+([A(P[0])] if closed else []);D=[]
        for a,b in zip(P,P[1:]):
            k=max(1,int(np.linalg.norm(b-a)/step));D+=[lerp(a,b,j/k) for j in range(k)]
        D.append(P[-1]);C=[s.hit(T,p[0],p[1],ax) for p in D];C=[c for c in C if c[0] is not None];v=[];N=len(C)
        if N<2:return
        for i,(p,n) in enumerate(C):
            t=nrm(C[min(i+1,N-1)][0]-C[max(i-1,0)][0]);u=nrm(np.cross(n,t))*w/2;v+=[p+u+n*lift,p-u+n*lift]
        f=[(2*i,2*i+1,2*i+3,2*i+2) for i in range(N-1)];a,b,c=(V(v[k]) for k in f[0][:3])
        if (b-a).cross(c-a).dot(V(C[0][1]))<0:f=[tuple(reversed(q)) for q in f]
        return s.add(v,f,mat,m,lay=lay)
    def rivets(s,o,P,ax='x',r=.011,mat='steel',m=False,T=None):
        T=T or s.tree(o)
        for p in P:
            h,n=s.hit(T,p[0],p[1],ax)
            if h is not None:s.rev([(r,-.002),(r*.8,r*.55),(.0005,r*.75)],h,n,mat,6,m)
    def font(s):
        import glob
        f=[p for n in('DejaVuSansCondensed-Bold.ttf','DejaVuSans-Bold.ttf','LiberationSansNarrow-Bold.ttf','LiberationSans-Bold.ttf') for p in glob.glob('/usr/share/fonts/**/'+n,recursive=True)];return bpy.data.fonts.load(f[0],check_existing=True) if f else bpy.data.fonts.load('<builtin>')
    def text(s,o,t,at,size,ax='x',mat='white',lift=.003,T=None,sq=1.):
        "a stencilled number on a side"
        T=T or s.tree(o);c=bpy.data.curves.new('t','FONT');c.body=t;c.size=size;c.font=s.font();c.align_x='CENTER';c.align_y='CENTER';c.resolution_u=3;ob=bpy.data.objects.new('t',c);s.col.objects.link(ob);c.offset=0
        dg=bpy.context.evaluated_depsgraph_get();me=bpy.data.meshes.new_from_object(ob.evaluated_get(dg));bm=bmesh.new();bm.from_mesh(me);bmesh.ops.triangulate(bm,faces=bm.faces[:]);bmesh.ops.subdivide_edges(bm,edges=[e for e in bm.edges if e.calc_length()>.09],cuts=1,use_grid_fill=False);bmesh.ops.triangulate(bm,faces=bm.faces[:]);bm.verts.index_update()
        fl={'x':-1,'-x':1,'z':1,'-z':-1,'y':1}[ax];v=[];ok=[]
        for p in bm.verts:
            h,n=s.hit(T,at[0]+p.co.x*fl*sq,at[1]+p.co.y,ax);ok.append(h is not None);v.append(h+n*lift if h is not None else (0,0,0))
        D=V(s.AX[ax][0]);F=[]
        for f in bm.faces:
            i=[q.index for q in f.verts]
            if all(ok[j] for j in i):a,b,cc=(V(v[j]) for j in i);F.append(tuple(i) if (b-a).cross(cc-a).dot(D)>0 else tuple(reversed(i)))
        bpy.data.objects.remove(ob);bm.free();return s.add(v,F,mat)
    # ---- parts most of them share
    def flare(s,z,R,y=None,w=.10,t=.055,mat='plate',x=None,a0=-12,a1=192,lip=.03,riv=0):
        "a bolted arch: a band round the wheel opening that stands out from the body"
        y=y or s.R;x=x or s.W;N=22;Ri=[]
        for i in range(N):
            a=math.radians(lerp(a0,a1,i/(N-1)));c,q=math.cos(a),math.sin(a);sec=[(x-.05,R+t),(x+w-.03,R+t*.75),(x+w,R+t*.3),(x+w,R-.004),(x+w-lip,R-.006),(x-.05,R-.006)];Ri.append([(p[0],y+q*p[1],z+c*p[1]) for p in sec])
        s.loft(Ri,mat,True,sharp=28)
        for i in range(riv):a=math.radians(lerp(a0+14,a1-14,i/(riv-1)));s.rev([(.012,0),(.009,.007),(.0005,.009)],(x+w*.45,y+math.sin(a)*(R+t*.80),z+math.cos(a)*(R+t*.80)),(.35,math.sin(a),math.cos(a)),'steel',6,True)
    def wheel(s,lay,R,w,rim,style='five',tread='road',mat='gunl',lug=None,dual=False,deep=.05):
        "outer face toward +x. Its middle is the hub"
        with s.on(lay):
            def one(cx,face=True):
                h=w/2;k=(R-rim);P=[(rim*.97,-h*.80),(rim+k*.25,-h*.98),(rim+k*.62,-h),(R-.030,-h*.93),(R-.006,-h*.74),(R,-h*.4),(R,h*.4),(R-.006,h*.74),(R-.030,h*.93),(rim+k*.62,h),(rim+k*.25,h*.98),(rim*.97,h*.80)];s.rev(P,(cx,0,0),(1,0,0),'rubber',36,sharp=40,ends=False)
                if tread=='road':
                    for j in(-.45,0,.45):s.rev([(R+.001,-.006),(R+.002,.006)],(cx+j*h,0,0),(1,0,0),'black',36,ends=False)
                    for i in range(30):
                        for q in(1,-1):t=2*pi*(i+(.5 if q<0 else 0))/30;s.box(h*.42,.012,.018,(cx+q*h*.72,math.sin(t)*(R-.003),math.cos(t)*(R-.003)),(-t+pi/2,0,0),'black',bev=0)
                else:
                    n=lug or 22;H=.030 if tread=='mud' else .022
                    for i in range(n):
                        for q in(1,-1):
                            t=2*pi*(i+(.5 if q<0 else 0))/n;c,sn=math.cos(t),math.sin(t);R_=M.Rotation(-t+pi/2,3,'X')@M.Rotation(q*.35,3,'Y');L=2*pi*R/n*.52
                            v,f=s.bevel([(-h*.42,0,-L/2),(h*.42,0,-L/2),(h*.42,0,L/2),(-h*.42,0,L/2),(-h*.40,H,-L*.42),(h*.40,H,-L*.42),(h*.40,H,L*.42),(-h*.40,H,L*.42)],[(0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],.004)
                            s.add([tuple(R_@V(p)+V((cx+q*h*.46,sn*(R-.012),c*(R-.012)))) for p in v],f,'rubber');s.add([tuple(R_@V((p[0]*.35,p[1]*.8,p[2]))+V((cx+q*h*1.0,sn*(R-.035),c*(R-.035)))) for p in v],f,'rubber')
                fx=cx+h*.80;s.rev([(rim*.99,-h*.78),(rim*.86,-h*.70),(rim*.84,h*.30),(rim*.93,h*.70),(rim*.995,h*.86),(rim*1.03,h*.84),(rim*1.03,h*.74)],(cx,0,0),(1,0,0),mat,36,ends=False);b=fx-deep-.03
                s.rev([(rim*.84,-.01),(rim*.84,.0)],(cx-h*.1,0,0),(1,0,0),'black',30);s.rev([(rim*.70,-.012),(rim*.70,.012)],(cx-h*.02,0,0),(1,0,0),'steel',30)
                if style=='five':
                    for i in range(5):
                        t=2*pi*i/5;s.box(.030,rim*.74,.105,(b,math.cos(t)*rim*.50,math.sin(t)*rim*.50),(t,0,0),mat,taper=(1,1.35),bev=.01)
                elif style=='six':
                    for i in range(6):
                        for q in(-.12,.12):t=2*pi*i/6+q*.55;s.box(.032,rim*.78,.042,(b+.004,math.cos(t)*rim*.51,math.sin(t)*rim*.51),(t+q*.5,0,0),mat,bev=.008)
                elif style=='steel':
                    s.rev([(rim*.86,-.03),(rim*.60,.005),(rim*.42,.03),(rim*.24,.034)],(b,0,0),(1,0,0),mat,32,ends=False)
                    for i in range(10):t=2*pi*i/10;s.cyl(rim*.085,.012,(b+.006,math.cos(t)*rim*.70,math.sin(t)*rim*.70),(1,0,0),'black',8,bev=0)
                elif style=='bead':
                    s.rev([(rim*.86,-.02),(rim*.62,.0),(rim*.34,.022),(rim*.22,.024)],(b,0,0),(1,0,0),mat,32,ends=False)
                    for i in range(8):t=2*pi*(i+.5)/8;s.box(.02,rim*.20,rim*.26,(b+.006,math.cos(t)*rim*.62,math.sin(t)*rim*.62),(t,0,0),'black',taper=(1,1.3),bev=.012)
                    for i in range(16):t=2*pi*i/16;s.cyl(.011,.02,(fx+.004,math.cos(t)*rim*.93,math.sin(t)*rim*.93),(1,0,0),'steel',6,bev=0)
                elif style=='disc':
                    s.rev([(rim*.92,.012),(rim*.70,.03),(rim*.30,.034),(rim*.2,.03)],(b,0,0),(1,0,0),mat,36,ends=False)
                    for i in range(14):t=2*pi*i/14;s.box(.01,rim*.26,.022,(b+.030,math.cos(t)*rim*.66,math.sin(t)*rim*.66),(t+.5,0,0),'black',bev=.004)
                elif style=='truck':
                    s.rev([(rim*.90,-.07),(rim*.74,-.055),(rim*.46,.0),(rim*.40,.035),(rim*.26,.05)],(b,0,0),(1,0,0),mat,32,ends=False)
                    for i in range(8):t=2*pi*i/8;s.cyl(rim*.085,.02,(b-.036,math.cos(t)*rim*.62,math.sin(t)*rim*.62),(1,.0,0),'black',9,bev=0)
                s.rev([(rim*.24,-.02),(rim*.22,.028),(rim*.12,.042),(.0005,.044)],(b+.006,0,0),(1,0,0),'steel' if style!='five' else 'dark',16)
                for i in range(5 if style in('five','six') else 8):t=2*pi*i/(5 if style in('five','six') else 8)+.3;s.cyl(.011,.02,(b+.032,math.cos(t)*rim*.30,math.sin(t)*rim*.30),(1,0,0),'chrome',6,bev=0)
            if dual:one(-w*1.08);one(0)
            else:one(0)
    def snap(s,o,at,n,out=.012):
        "the point on a panel straight behind a lamp, so that the lamp sits on the paint and not in it"
        n=nrm(n);h=s.tree(o).ray_cast(V(tuple(A(at)+n*1.2)),V(tuple(-n)));assert h[0],at;return tuple(A(h[0])+n*out)
    def lamp(s,kind,at,n,mat,size,shape='round',ring='dark',lay=None,m=True,guard=False,depth=.05):
        "a light, and a note of where it is for the audit. kind: head, tail, turn, fog, beacon"
        lay=lay or('TL' if kind=='tail' else 'T');n=nrm(n);at=A(at);q=V((0,1,0)).rotation_difference(V(n)).to_matrix() if shape=='round' else None
        if shape=='round':
            s.rev([(size*1.16,-depth),(size*1.16,.004),(size*1.02,.012),(size*.98,.0)],at,n,ring,20,m);s.rev([(size*.99,-.004),(size*.8,.012),(size*.4,.020),(.0005,.022)],at,n,mat,20,m,lay=lay)
            if guard:
                for i in(-1,0,1):
                    for w in((1,0),(0,1)):
                        o=A(*( (i*size*.5,0,0) if w[0] else (0,i*size*.5,0)));L=size*2*math.sqrt(1-(i*.5)**2);s.cyl(.006,L,at+n*.032+o,(0,1,0) if w[0] else (1,0,0),'steel',6,bev=0,m=m)
        else:
            w,h=size;yaw=math.atan2(n[0],n[2]);pit=-math.asin(n[1]);s.box(w*1.10,h*1.18,depth,at-n*(depth/2-.002),(pit,yaw,0),ring,m,.008);s.box(w,h,.022,at+n*.004,(pit,yaw,0),mat,m,.006,lay=lay)
            if guard:
                R=rot((pit,yaw,0))
                for i in(-1,1):s.cyl(.006,h*1.1,tuple(A(R@V((i*w*.25,0,.03)))+at),tuple(R@V((0,1,0))),'steel',6,bev=0,m=m);s.cyl(.006,w*1.1,tuple(A(R@V((0,i*h*.2,.03)))+at),tuple(R@V((1,0,0))),'steel',6,bev=0,m=m)
        for x in((1,-1) if m and abs(at[0])>.01 else (1,)):s.info['lamps'].append([kind,round(float(at[0]*x),3),round(float(at[1]),3),round(float(at[2]),3),round(float(n[0]*x),2),round(float(n[1]),2),round(float(n[2]),2)])
    def pipe(s,P,r,mat='steel',m=True,tip=None,n=6,cut=None,wrap=False):
        "an exhaust. Its open end is where boost flames start"
        a,b=A(P[-2]),A(P[-1]);d=nrm(b-a);s.tube(list(P[:-1])+[tuple(b-d*.07)],r,mat,12,m,n,cap=True);t=tip or r*1.18;s.rev([(t,-.09),(t*1.03,.0),(t*.86,.004),(t*.80,-.05)],b,d,'alu' if mat!='rust' else 'steel',14,m);s.cyl(t*.80,.004,b-d*.045,d,'black',12,bev=0,m=m)
        for x in((1,-1) if m else (1,)):s.info['pipes'].append([round(float(v),3) for v in(b[0]*x,b[1],b[2],d[0]*x,d[1],d[2],t)])
    def mg(s,at,L=.62,sc=1.,m=True,belt=True,box=1,turret=False,lay=None):
        "a belt-fed machine gun pointing forward. at: the middle of its receiver"
        x,y,z=at;S=sc;lay=lay or s.lay
        with s.on(lay):
            s.box(.085*S,.115*S,.36*S,(x,y,z),mat='gun',m=m);s.box(.092*S,.03*S,.20*S,(x,y+.068*S,z-.02*S),mat='gunl',m=m,bev=.006);s.cyl(.030*S,.16*S,(x,y+.012*S,z+.24*S),(0,0,1),'gun',10,m=m)
            s.cyl(.020*S,L*S,(x,y+.012*S,z+.30*S+L*S/2),(0,0,1),'gunl',9,bev=0,m=m)
            for i in range(5):s.cyl(.030*S,.018*S,(x,y+.012*S,z+(.36+i*.055)*S),(0,0,1),'gun',10,bev=0,m=m)
            s.cyl(.029*S,.075*S,(x,y+.012*S,z+.30*S+L*S),(0,0,1),'gun',9,m=m);s.cyl(.014*S,.004,(x,y+.012*S,z+(.339+L)*S),(0,0,1),'black',8,bev=0,m=m);s.box(.05*S,.035*S,.10*S,(x,y-.01*S,z-.22*S),mat='dark',m=m)
            if box:
                ox=x-math.copysign(.12*S,x) if m or x else x+.12*S;s.box(.10*S,.13*S,.17*S,(ox,y-.03*S,z-.02*S),mat='olive',m=m)
                if belt:
                    for i in range(6):t=i/5;s.cyl(.008*S,.062*S,(lerp(ox,x,t),y+.045*S+math.sin(t*pi)*.035*S,z+.03*S),(0,0,1),'brass',6,bev=0,m=m)
        tip=(x,y+.012*S,z+(.34+L)*S)
        for q in((1,-1) if m else (1,)):s.info['guns'].append(dict(at=[round(tip[0]*q,3),round(tip[1],3),round(tip[2],3)],tu=int(turret)))
    def gatling(s,at,L=.55,r=.085,m=True,turret=False,lay=None,n=6):
        "a rotary gun. Its barrels are a part of their own, so that they can spin"
        x,y,z=at;lay=lay or s.lay
        with s.on(lay):
            s.cyl(r*1.12,.26,(x,y,z-.02),(0,0,1),'gun',16,m=m);s.cyl(r*.9,.12,(x,y,z-.20),(0,0,1),'gunl',14,m=m);s.box(r*1.2,r*.9,.18,(x,y+r*1.1,z-.03),mat='gun',m=m);s.cyl(r*1.18,.03,(x,y,z+.07),(0,0,1),'gunl',16,m=m)
            for i in range(5):t=i/4;s.box(.05,.02,.07,(x-math.copysign(r*1.1+t*.05,x or 1),y-.02-t*t*.09,z-.05),(0,0,.3),'brass',m,.003)
        for q in((1,-1) if m else (1,)):
            i=len(s.info['guns'])
            with s.on('G%d'%i):
                for k in range(n):t=2*pi*k/n;s.cyl(r*.21,L,(math.cos(t)*r*.62,math.sin(t)*r*.62,L/2),(0,0,1),'gunl',8,bev=.002);s.cyl(r*.12,.004,(math.cos(t)*r*.62,math.sin(t)*r*.62,L+.001),(0,0,1),'black',6,bev=0)
                for f in(.30,.70,.95):s.rev([(r*.92,-.012),(r*.92,.012),(r*.5,.012),(r*.5,-.012)],(0,0,L*f),(0,0,1),'gun',16)
                s.cyl(r*.3,L*.96,(0,0,L/2),(0,0,1),'dark',8,bev=0)
            s.info['guns'].append(dict(at=[round(x*q,3),y,round(z+.12+L,3)],tu=int(turret),spin=[round(x*q,3),y,round(z+.12,3)]))
    def pod(s,at,nx=2,ny=2,r=.05,L=.42,r_=(0,0,0),mat='gunl',m=True,tip='red',case=True):
        "a rocket pod. Heat seekers leave from here"
        W,H=nx*r*2.5+.03,ny*r*2.5+.03;R=rot(r_);x,y,z=at
        if case:s.box(W,H,L,at,r_,mat,m,.018,seg=2);s.box(W+.012,H+.012,.03,tuple(A(R@V((0,0,L/2-.05)))+A(at)),r_,'gun',m,.01)
        for i in range(nx):
            for j in range(ny):
                p=A(R@V(((i-(nx-1)/2)*r*2.5,(j-(ny-1)/2)*r*2.5,L/2)))+A(at);d=A(R@V((0,0,1)));s.rev([(r*1.1,-.02),(r*1.1,.012),(r*.95,.014),(r*.93,-.05)],p,d,'gun',14,m);s.cyl(r*.93,.004,p-d*.045,d,'black',12,bev=0,m=m);s.rev([(r*.62,0),(r*.42,.05),(.0005,.075)],p-d*.075,d,tip,10,m)
        for q in((1,-1) if m and abs(x)>.01 else (1,)):p=A(R@V((0,0,L/2+.03)))+A(at);d=A(R@V((0,0,1)));s.info['pods'].append([round(float(p[0]*q),3),round(float(p[1]),3),round(float(p[2]),3),0,round(float(d[0]*q),3),round(float(d[1]),3),round(float(d[2]),3)])
    def bars(s,P0,P1,n,r=.012,mat='dark',m=False,**k):
        "n rods between two edges"
        for i in range(n):t=i/(n-1);s.tube([lerp(A(P0[0]),A(P0[1]),t),lerp(A(P1[0]),A(P1[1]),t)],r,mat,7,m,smooth=False)
    def antenna(s,at,L=.8,lean=(-.12,.0),m=False):s.cyl(.02,.05,at,(0,1,0),'dark',8,m=m);s.tube([at,(at[0]+lean[1]*.3,at[1]+L*.5,at[2]+lean[0]*.35),(at[0]+lean[1],at[1]+L,at[2]+lean[0])],[.008,.006,.004],'dark',6,m)
    def plow(s,z,y0,y1,W,sweep=.28,mat='plate',teeth=7,hazard=True,curl=.12,tl=.16):
        "a pointed blade across the front, with teeth along the bottom"
        N=9
        for q in(1,-1):
            R=[]
            for i in range(N):
                t=i/(N-1);x=t*W*q;zz=z+sweep*(1-t);row=[]
                for j in range(6):u=j/5;row.append((x,lerp(y0,y1,u),zz-curl*math.sin(u*pi)*.9-u*.04))
                R.append(row+[(p[0],p[1],p[2]-.035) for p in reversed(row)])
            s.loft(R if q<0 else R[::-1],mat,sharp=40)
            if hazard:
                for i in range(6):
                    a=.70+i*.05
                    x0=W*q*a;s.add([(W*q*(a+d),lerp(y0,y1,u),z+sweep*(1-a-d)-curl*math.sin(u*pi)*.9-u*.04+.006) for d,u in((0,.06),(.05,.06),(.05,.32),(0,.32))],[(0,1,2,3) if q>0 else (3,2,1,0)],'hazard' if i%2 else 'black')
            for i in range(teeth):
                t=(i+.5)/teeth;s.box(.055,.05,tl,(W*q*t,y0-.005,z+sweep*(1-t)+tl*.30),(.12,-q*.22,0),mat,taper=(.45,1),bev=.005)
            for t in(.25,.62):s.box(.045,y1-y0+.02,.05,(W*q*t,(y0+y1)/2,z+sweep*(1-t)+.012-curl*.35),(-.06,0,0),'steel',bev=.006)
        s.box(.09,y1-y0+.05,.08,(0,(y0+y1)/2,z+sweep-.03),mat='steel')
    # ---- out of Blender, into numbers
    def tris(s):
        out=[]
        for o in s.ob:
            me=o.data;me.calc_loop_triangles();n=len(me.vertices);co=np.empty(n*3);me.vertices.foreach_get('co',co);co=co.reshape(-1,3);k=len(me.loop_triangles)
            if not k:continue
            t=np.empty(k*3,int);me.loop_triangles.foreach_get('vertices',t);t=t.reshape(-1,3);P=co[t];fn=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]);ar=np.linalg.norm(fn,axis=1);g=ar>1e-10;t,P,fn,ar=t[g],P[g],fn[g],ar[g]
            if not len(t):continue
            u=fn/ar[:,None];cs=math.cos(math.radians(o['sharp']));key=np.round(co*2e4).astype(np.int64);_,wid=np.unique(key,axis=0,return_inverse=True);wid=wid.reshape(-1);w=wid[t];adj={}
            for i,r in enumerate(w):
                for q in r:adj.setdefault(q,[]).append(i)
            N=np.empty((len(t),3,3))
            for i,r in enumerate(w):
                for j,q in enumerate(r):
                    a=adj[q]
                    if len(a)==1:N[i,j]=u[i];continue
                    d=u[a]@u[i];e=[a[x] for x in range(len(a)) if d[x]>=cs];m=fn[e].sum(0);N[i,j]=m/(np.linalg.norm(m)+1e-12)
            c=o['mat'];out.append((o['lay'],c,P,N))
        return out+getattr(s,'more',[])
    def save(s,path):
        T=s.tris();lays={};names=list(s.pal);miss={c for _,c,_,_ in T}-set(names)-{'paint','glass'};assert not miss,miss
        for l,c,P,N in T:
            i=0 if c in('paint','glass') else names.index(c);lays.setdefault(l,[]).append((P,N,np.full(P.shape[:2],i)))
        d={}
        for l,x in lays.items():
            P=np.concatenate([a[0] for a in x]).reshape(-1,3);N=np.concatenate([a[1] for a in x]).reshape(-1,3);C=np.concatenate([a[2] for a in x]).reshape(-1);R=np.column_stack([np.round(P*4000/getattr(s,'unit',1)),np.round(N*127),C]).astype(np.int32);u,i=np.unique(R,axis=0,return_inverse=True);i=i.reshape(-1,3);i=i[(i[:,0]!=i[:,1])&(i[:,1]!=i[:,2])&(i[:,0]!=i[:,2])];d['v_'+l]=u;d['i_'+l]=i
        for l in list(lays):
            if l in getattr(s,'weigh',{}):v=d['v_'+l];d['v_'+l]=np.column_stack([v,np.round(s.weigh[l](v[:,:3]/4000)*127).astype(np.int32)])
        allp=np.concatenate([d[k][:,:3] for k in d if k.startswith('v_') and (hasattr(s,'unit') or k[2:] in('B','T','GL','TL','FK','RB','RA'))])/4000*getattr(s,'unit',1)
        inf=dict(key=s.key,pal=[list(s.pal[n]) for n in names],W=s.W,R=s.R,Rr=getattr(s,'Rr',s.R),fa=s.fa,ra=s.ra,tr=s.tr,trr=getattr(s,'trr',s.tr),box=[allp.min(0).round(3).tolist(),allp.max(0).round(3).tolist()],**s.info)
        for k in('roof','zF','zR','sill','extra','tu','bike','fork','rig','unit','at'):
            if hasattr(s,k):inf[k]=getattr(s,k)
        np.savez_compressed(path,js=json.dumps(inf),**d);print(s.key,{l:len(d['i_'+l]) for l in lays},'tris',sum(len(d['i_'+l]) for l in lays),'box',inf['box'])
