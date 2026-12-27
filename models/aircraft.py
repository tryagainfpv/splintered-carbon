"""The aircraft: a fighter, a gunship, a heavy lifter and a giant transport, whole and torn apart. None of them is a real type.
Every body is a smooth loft, every wing has a real airfoil section. Parts are kept apart (wings, fins, rotors, gear) so that the game
can put wrecks together from them. +z is forward, +x is left, y is up. The origin is on the axis of the fuselage."""
from kit import *
import random
def new(key,unit=2,**k):
    c=Car(key,W=1,R=.5,fa=0,ra=0,tr=1);c.unit=unit;c.pal.update(torn=(.62,.60,.57),torn2=(.36,.33,.31),liner=(.30,.33,.24),liner2=(.17,.19,.14),wire=(.62,.16,.08),wire2=(.75,.60,.16),burner=(3.4,1.9,1.15),grey=(.42,.44,.47),pale=(.66,.67,.66),tyre=(.07,.07,.075),ink=(.11,.12,.14),seat=(.20,.22,.17));c.__dict__.update(k);return c
class part:
    "everything made inside belongs to one part: its layers become part_layer"
    def __init__(s,c,n):s.c=c;s.n=n
    def __enter__(s):s.k=len(s.c.ob);return s
    def __exit__(s,*a):
        for o in s.c.ob[s.k:]:o['lay']=s.n+'_'+o['lay']
def fix(o):
    bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=1e-5);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(o.data);bm.free();return o
def body(c,rows,n=44,sub=5,mat='paint',lay='B',m=False,cap=True,sharp=40,open_=False):
    "rows: z, half width, top, bottom, x of the middle, roundness of the upper and lower half (2 is an ellipse, more is squarer), y of the widest line"
    W=[A(*(list(r)+[0,2,2,None][len(r)-4:])[:7],(r[7] if len(r)>7 else (r[2]+r[3])/2)) for r in rows];W=spline(W,sub);R=[]
    for w in W:
        z,hw,yt,yb,x,eu,el,ym=w;ring=[]
        for i in range(n):
            t=2*pi*i/n;ca,sa=math.cos(t),math.sin(t);e=eu if sa>=0 else el;h=(yt-ym) if sa>=0 else (ym-yb);hh=max(hw,1e-3);ring.append((x+math.copysign(abs(ca)**(2/e),ca)*hh,ym+math.copysign(abs(sa)**(2/e),sa)*max(h,1e-3),z))
        R.append(ring)
    if open_:R=R+[[tuple(A(p)*(1,1,1)) for p in q] for q in []]
    o=c.loft(R,mat,m,cap,lay=lay,sharp=sharp)
    for q in (c.ob[-2:] if m else [o]):fix(q)
    return o
def foil(P,n=11,mat='paint'):
    a=[]
    for i in range(n+1):u=(1-math.cos(pi*i/n))/2;a.append((u,5*(.2969*math.sqrt(u)-.1260*u-.3516*u*u+.2843*u**3-.1036*u**4)))
    return a
AF=foil(0)
def wing(c,S,m=False,mat='paint',lay='B',sub=4,camber=.012,up=(0,1,0),smooth=True):
    "S: sections (x, y, z of the leading edge, chord, thickness as a share of the chord). up: which way its upper side faces"
    W=[A(*s) for s in S];
    if smooth and len(S)>2:
        D=[]
        for a,b in zip(W,W[1:]):D+=[lerp(a,b,i/sub) for i in range(sub)]
        W=D+[W[-1]]
    U=A(up);t=W[-1];e=nrm(t[:3]-W[-2][:3]) # a rounded tip
    for f,k in((.5,.93),(.85,.72),(1,.38)):d=t[3]*t[4]*.9*f;q=t.copy();q[:3]=t[:3]+e*d;q[2]-=t[3]*(1-k)*.35;q[3]=t[3]*(1-(1-k)*.55);q[4]=t[4]*k*t[3]/q[3];W.append(q)
    R=[]
    for x,y,z,ch,th in W:
        up_=[A(x,y,z-u*ch)+U*((h*th+camber*4*u*(1-u))*ch) for u,h in AF];lo=[A(x,y,z-u*ch)-U*((h*th-camber*4*u*(1-u))*ch) for u,h in AF[1:-1]][::-1];R.append([tuple(p) for p in up_+lo])
    o=c.loft(R,mat,m,True,lay=lay,sharp=50)
    for q in (c.ob[-2:] if m else [o]):fix(q)
    return o
def on_top(c,o,P,w=.014,m=False,ax='y',mat='gap',lay='T'):return c.line(o,P,ax,w,mat,m,lift=.004,step=.10,lay=lay)
def ring_line(c,o,z,w=.016,T=None,n=60,mat='gap',cy=0,cx=0,R=9,a0=0,a1=360):
    "a joint that runs all the way round the body"
    T=T or c.tree(o);C=[]
    for i in range(n+1):
        t=math.radians(lerp(a0,a1,i/n));d=V((math.cos(t),math.sin(t),0));h=T.ray_cast(V((cx,cy,z))+d*R,-d)
        if h[0]:C.append((A(h[0]),A(h[1])))
    v=[]
    for p,q in C:v+=[p+q*.004+A(0,0,w/2),p+q*.004-A(0,0,w/2)]
    c.add(v,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(C)-1)],mat,lay='T')
def emblem(c,o,at,r,ax='x',T=None):
    "the mark of an air force that never was: a ring with a chevron through it"
    T=T or c.tree(o);n=26;k=.02+r*.02;C=lambda s:[(at[0]+math.cos(2*pi*i/n)*r*s,at[1]+math.sin(2*pi*i/n)*r*s) for i in range(n)];g=r*.34
    c.patch(o,C(1),ax,k*.4,'bone','T',grid=g,T=T,skirt=0);c.patch(o,C(.8),ax,k*.8,'ink','T',grid=g,T=T,skirt=0)
    c.patch(o,[(at[0]+x*r,at[1]+y*r) for x,y in((0,.58),(.60,-.06),(.60,-.46),(0,.16),(-.60,-.46),(-.60,-.06))],ax,k*1.2,'orange','T',grid=g*.6,T=T,skirt=0)
def tyre(c,at,r,w,m=False,d=(1,0,0)):
    c.rev([(r*.55,-w*.42),(r*.80,-w*.5),(r*.96,-w*.36),(r,-w*.12),(r,w*.12),(r*.96,w*.36),(r*.80,w*.5),(r*.55,w*.42)],at,d,'tyre',26,m,sharp=40);c.rev([(r*.56,-w*.44),(r*.40,-w*.30),(r*.16,-w*.40),(.0005,-w*.42)],at,d,'pale',20,m);c.rev([(.0005,w*.42),(r*.16,w*.40),(r*.40,w*.30),(r*.56,w*.44)],at,d,'pale',20,m)
def missile(c,at,L=2.6,r=.075,m=True,mat='pale'):
    x,y,z=at;c.rev([(.0005,-L/2),(r*.8,-L/2),(r,-L/2+.04),(r,L*.32),(r*.86,L*.40),(r*.5,L*.47),(.0005,L*.5)],at,(0,0,1),mat,14,m,sharp=60);c.rev([(r*1.03,-.03),(r*1.03,.03)],(x,y,z+L*.22),(0,0,1),'orange',14,m,ends=False);c.rev([(r*1.03,-.02),(r*1.03,.02)],(x,y,z-L*.1),(0,0,1),'ink',14,m,ends=False)
    for a in range(4):
        t=a*pi/2+pi/4
        for zz,s,ch in((-L*.42,.17,.24),(L*.18,.11,.20)):
            u=A(math.cos(t),math.sin(t),0);p=A(x,y,z+zz);n=A(-math.sin(t),math.cos(t),0)*.006;P=[p+u*r*.8+A(0,0,ch*.5),p+u*(r+s)+A(0,0,-ch*.1),p+u*(r+s)+A(0,0,-ch*.5),p+u*r*.8+A(0,0,-ch*.5)];v=[tuple(q+n) for q in P]+[tuple(q-n) for q in P];c.add(v,[(0,1,2,3),(7,6,5,4)]+[(i,i+4,(i+1)%4+4,(i+1)%4) for i in range(4)],mat,m)
def tear(c,o,z,keep,rnd_,liner=.93,deep=2.4,ribs=3,mat='liner',teeth=1.,centre=(0,0),floor=None):
    "cut a hull across at z, keep the +z side (keep=1) or the -z side (-1), and dress the wound: teeth of bent skin, frames, pipes, wires"
    bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(0,0,z),plane_no=(0,0,-keep),clear_outer=True);bm.to_mesh(o.data);ed=[e for e in bm.edges if e.is_boundary and all(abs(v.co.z-z)<.02 for v in e.verts)]
    L=[]
    if ed: # the edge as one loop, in order round the middle
        vs={v for e in ed for v in e.verts};L=sorted([A(v.co) for v in vs],key=lambda p:math.atan2(p[1]-centre[1],p[0]-centre[0]))
    bm.free();n=len(L)
    if n<6:return
    mid=A(centre[0],centre[1],z);per=sum(np.linalg.norm(L[i]-L[i-1]) for i in range(n));out=-keep
    D=[]
    for i in range(n):
        a,b=L[i],L[(i+1)%n];k=max(1,round(np.linalg.norm(b-a)/(per/54)));D+=[lerp(a,b,j/k) for j in range(k)]
    n=len(D);h=[0]*n;i=0
    while i<n:
        w=rnd_.choice((1,2,2,3,4));t=rnd_.uniform(.05,.55)*teeth*(per/7)**.5
        for j in range(w):
            if i+j<n:h[i+j]=t*rnd_.uniform(.55,1.1)
        i+=w
    bend=[rnd_.uniform(-.55,.40) for _ in range(n)]
    v=[];f=[];mt=[]
    for i in range(n):
        p,q=D[i],D[(i+1)%n];e=nrm((p+q)/2-mid);e[2]=0;hh=h[i];tip=(p+q)/2+A(0,0,out*hh)+e*bend[i]*hh
        k=len(v);inn=.012*per/7;v+=[tuple(p),tuple(q),tuple(tip+(q-p)*.22),tuple(tip-(q-p)*.22)];v+=[tuple(p-e*inn),tuple(q-e*inn),tuple(tip+(q-p)*.22-e*inn),tuple(tip-(q-p)*.22-e*inn)];F=[(k,k+1,k+2,k+3),(k+7,k+6,k+5,k+4),(k+1,k+5,k+6,k+2),(k+2,k+6,k+7,k+3),(k+3,k+7,k+4,k)];f+=F
    fix(c.add(v,f,'torn',lay='T',sharp=20))
    # the inside: a lining with frames and stringers, closed by a dark wall further in
    sc=lambda p,s,dz:tuple(mid+(p-mid)*A(s,s,1)+A(0,0,keep*dz))
    st=D[::2];m=len(st);R=[[sc(p,liner,0) for p in st],[sc(p,liner,deep*.5) for p in st],[sc(p,liner*.97,deep) for p in st]];g=c.loft(R,mat,cap=False,lay='T',sharp=60)
    if floor is None:c.add([sc(p,liner*.98,deep) for p in st],[tuple(range(m))],'black',lay='T')
    for i in range(ribs):
        dz=.10*(per/7)+i*deep/ribs;w=.05*(per/7)**.5
        fix(c.loft([[sc(p,liner*1.0,dz-w) for p in st],[sc(p,liner*.93,dz-w) for p in st],[sc(p,liner*.93,dz+w) for p in st],[sc(p,liner*1.0,dz+w) for p in st]],'torn2',cap=False,lay='T',sharp=30))
    for i in range(0,m,3):a=A(sc(st[i],liner*.965,-.02));c.tube([a,a+A(0,0,keep*deep*.9)],.018*(per/7)**.5,'liner2',5,smooth=False,lay='T')
    for i in range(int(9*(per/7)**.5)):
        p=st[rnd_.randrange(m)];u_=rnd_.uniform(.35,.86);a=A(sc(p,u_,min(deep*.5,.9*(per/7)**.5)));b=A(sc(p,u_*rnd_.uniform(.9,1.1),0));l=rnd_.uniform(.25,.9)*(per/7)**.5;e=b+A(rnd_.uniform(-.2,.2),-l*.6,out*l*.6);c.tube([a,b,lerp(b,e,.5)+A(0,.10*l,0),e],rnd_.choice((.012,.016,.03))*(per/7)**.5,rnd_.choice(('wire','wire2','black','steel')),5,n=4,lay='T')
def half(c,obs,z,keep):
    "the rest of the parts, cut at the same place"
    for o in obs:
        bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(0,0,z),plane_no=(0,0,-keep),clear_outer=True);bm.to_mesh(o.data);bm.free()
OUT='/home/claude/npz/'
# ============================================================ the fighter: 15 m, twin engines, twin fins
def jet(key='jet',cut=None):
    c=new(key);r=random.Random(5)
    B=[];mk=lambda *a,**k:B.append(body(c,*a,**k)) or B[-1]
    hull=mk([(7.62,.015,.0,-.03),(7.35,.105,.075,-.125),(6.8,.24,.19,-.25),(6.0,.40,.36,-.41),(5.0,.56,.54,-.55),(4.0,.68,.66,-.64),(3.0,.77,.74,-.70),(1.6,.86,.84,-.72),(0,.94,.86,-.68),(-1.8,.96,.76,-.60),(-3.6,.88,.60,-.52),(-5.2,.66,.42,-.42),(-6.5,.40,.22,-.26),(-7.1,.10,.08,-.10)],52,6)
    k0=len(c.ob)
    # engines: a square intake that turns round as it goes back to the nozzle
    E=[(2.35,.40,.40,-.70,1.16,5,5),(1.4,.44,.43,-.74,1.14,4.5,4.5),(0,.50,.46,-.76,1.08,3.6,3.6),(-2,.56,.50,-.72,.98,2.8,2.8),(-4,.58,.50,-.66,.86,2.2,2.2),(-5.8,.54,.46,-.60,.78,2,2),(-6.55,.47,.40,-.54,.76,2,2)]
    eng=body(c,E,36,5,m=True);B+=c.ob[-2:]
    # the intake: a raked lip, a dark duct
    for q in(1,-1):
        L=lambda s,dz:[(q*(1.16+math.copysign(abs(math.cos(t))**.4,math.cos(t))*.40*s),-.15+math.copysign(abs(math.sin(t))**.4,math.sin(t))*.55*s,2.35+dz+(.34*(math.sin(t)) if dz>=0 else 0)) for t in np.linspace(0,2*pi,36,endpoint=False)]
        fix(c.loft([L(1.0,-.02),L(1.0,0),L(.96,.05),L(.90,.0),L(.86,-.25)],'pale',cap=False,lay='T',sharp=50));fix(c.loft([L(.90,.0),L(.84,-.8),L(.70,-2)],'black',lay='T'));c.box(.05,1.1,.8,(q*.77,-.15,2.62),mat='pale',bev=.02)
    # nozzles: petals round a throat that glows when it flies
    for q in(1,-1):
        at=(q*.76,-.07,-6.5)
        c.rev([(.50,.0),(.50,-.10),(.47,-.14)],at,(0,0,1),'ink',30,ends=False)
        for i in range(16):
            t0,t1=2*pi*i/16+.02,2*pi*(i+1)/16-.02;P=lambda t,ra,z:(at[0]+math.cos(t)*ra,at[1]+math.sin(t)*ra,at[2]+z);c.add([P(t0,.475,-.08),P(t1,.475,-.08),P(t1,.445,-.5),P(t0,.445,-.5),P(t1,.36,-.86),P(t0,.36,-.86),P(t1,.33,-.84),P(t0,.33,-.84),P(t1,.40,-.45),P(t0,.40,-.45)],[(1,0,3,2),(2,3,5,4),(4,5,7,6),(6,7,9,8)],'gunl' if i%2 else 'grey',lay='T',sharp=20)
        c.rev([(.42,-.1),(.33,-.40),(.30,-.5)],at,(0,0,1),'black',24,ends=False);c.rev([(.0005,-.30),(.32,-.30)],at,(0,0,1),'black',24)
        with part(c,'hot'):c.rev([(.31,-.34),(.0005,-.34)],at,(0,0,1),'burner',24,lay='L')
    # shoulders that run into the wing
    ler=wing(c,[(.60,.12,4.55,8.7,.030),(.95,.10,3.7,7.8,.034),(1.45,.07,2.35,6.35,.040),(2.05,.04,.75,4.7,.048)],m=True,sub=5);B+=c.ob[-2:]
    T=c.tree(hull)
    # canopy: a long bubble in a frame
    can=body(c,[(5.35,.02,.50,.44),(5.05,.22,.68,.42),(4.5,.36,.93,.40),(3.8,.44,1.12,.40),(3.0,.45,1.13,.42),(2.2,.40,1.06,.46),(1.5,.30,.955,.50),(.95,.12,.86,.60)],36,6,'glass','GL')
    for z,w in((4.62,.05),(2.35,.045)):
        rr=c.tree(can);C=[]
        for i in range(25):
            t=pi*i/24;d=V((math.cos(t),math.sin(t),0));h=rr.ray_cast(V((0,.5,z))+d*3,-d)
            if h[0]:C.append((A(h[0]),A(h[1])))
        v=[]
        for p,q in C:v+=[p+q*.012+A(0,0,w/2),p+q*.012-A(0,0,w/2)]
        c.add(v,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(C)-1)],'ink',lay='T')
    body(c,[(2.3,.10,.80,.50),(1.6,.30,.955,.50),(.8,.40,1.03,.50),(-.6,.42,1.05,.50),(-2.4,.34,.93,.42),(-4.2,.20,.66,.30),(-5.2,.05,.45,.25)],24,5)
    B.append(c.ob[-1])
    # nose: probe, radome joint, sensors
    c.tube([(0,-.015,7.55),(0,-.015,8.35)],[.022,.008],'steel',8,smooth=False);ring_line(c,hull,6.25,.022,T);c.ball(.075,(0,.44,5.72),'ink',12,sc=(1,.8,1.5))
    for q in(1,-1):c.tube([(q*.40,-.05,6.1),(q*.50,-.05,6.05),(q*.51,-.05,6.35)],.014,'steel',6)
    c.patch(hull,rnd([(5.02,-.02),(4.2,-.02),(4.2,.16),(5.02,.10)],.05),'x',.004,'ink','T',T=T);c.cyl(.03,.5,(.60,.07,4.9),(0,0,1),'gun',8)
    # joints, doors, warning marks
    for z in(4.75,3.4,1.0,-1.0,-2.9,-4.6):ring_line(c,hull,z,.014,T)
    Te=c.tree(eng)
    for z in(.9,-1.2,-3.1,-5.2):ring_line(c,eng,z,.014,Te,40,cx=1.0,cy=-.1,R=2,a0=-100,a1=80);
    for q in(1,):
        c.line(eng,rnd([(-.2,-.45),(-1.9,-.42),(-1.9,.10),(-.2,.12)],.08),'x',.014,closed=True,m=True,T=Te,lay='T');c.line(eng,rnd([(1.9,-.62),(.7,-.64),(.7,-.05),(1.9,-.02)],.08),'x',.014,closed=True,m=True,T=Te,lay='T');c.line(eng,rnd([(-3.4,-.30),(-4.4,-.28),(-4.4,.12),(-3.4,.14)],.06),'x',.014,closed=True,m=True,T=Te,lay='T')
        for z in(2.0,-2.6):c.patch(eng,[(z,.02),(z-.34,.02),(z-.17,.26)],'x',.006,'red','T',m=True,T=Te,skirt=0)
    for ax in('x','-x'):c.text(hull,'417',(5.62 if ax=='x' else 5.62,.02),.40,ax,'bone',.006,T)
    Tl=c.tree(ler);c.line(ler,[(.98,2.7),(1.02,-3.6)],'y',.014,m=True,T=Tl,lay='T');c.line(ler,[(1.5,1.6),(1.55,-3.4)],'y',.014,m=True,T=Tl,lay='T')
    for x in(.9,1.25):
        for i in range(5):c.box(.20,.012,.035,(x,.225,1.4-i*.09),mat='ink',m=True,bev=0)
    c.rev([(.09,0),(.02,.10),(.0005,.10)],(0,.98,-2.4),(0,1,0),'ink',10);c.prism([(-.9,.86),(-1.35,.84),(-1.35,1.18),(-1.2,1.18)],.02,(0,0,0),mat='pale')
    main=list(c.ob)
    if cut is None:
        with part(c,'wing'):
            w=wing(c,[(2.05,.04,.75,4.7,.048),(3.4,-.02,-1.05,3.2,.044),(4.7,-.08,-2.78,1.75,.042)],sub=5);Tw=c.tree(w)
            for P in([(2.2,-2.65),(4.65,-3.75)],[(2.2,-.05),(4.6,-2.88)],[(3.4,-1.1),(3.4,-4.0)],[(2.75,-.4),(2.75,-3.2)],[(3.3,-3.15),(3.3,-4.2)]):on_top(c,w,P,.016)
            emblem(c,w,(3.55,-2.3),.46,'y',Tw);c.box(.10,.10,2.9,(4.84,-.08,-3.4),mat='grey',bev=.03,seg=2);missile(c,(5.02,-.08,-3.1),2.7,m=False)
            c.prism([(-.9,-.09),(-3.2,-.09),(-2.9,-.42),(-1.3,-.42)],.07,(3.15,0,0),mat='grey',bev=.02);missile(c,(3.15,-.56,-2.1),3.0,.085,m=False)
            c.rev([(.0005,2.1),(.10,1.85),(.22,1.2),(.27,.5),(.27,-.4),(.20,-1.2),(.08,-1.75),(.0005,-1.9)],(2.4,-.70,-1.1),(0,0,1),'grey',22,sharp=60);c.prism([(.0,-.06),(-2.4,-.08),(-2.2,-.50),(-.3,-.50)],.08,(2.4,0,0),mat='grey',bev=.02)
            for q in(1,-1):c.prism([(-2.5,-.70),(-2.95,-.70),(-2.95,-.36),(-2.85,-.36)],.02,(2.4,0,0),(0,0,0),mat='grey')
            c.box(.05,.05,.12,(4.86,-.02,-1.95),mat='redl',bev=.01)
        with part(c,'fin'):
            u=nrm(A(-math.cos(.33),math.sin(.33),0));f=wing(c,[(.98,.30,-2.55,3.35,.050),(1.27,1.15,-3.6,2.7,.046),(1.86,2.88,-5.15,1.45,.040)],sub=5,camber=0,up=tuple(u));Tf=c.tree(f)
            for P in([(-5.25,.6),(-6.05,2.75)],[(-3.2,.9),(-5.35,2.6)],[(-4.4,1.75),(-6.0,1.75)]):c.line(f,P,'x',.016,T=Tf,lay='T')
            c.text(f,'808',(-4.95,2.05),.46,'x','ink',.012,Tf);c.patch(f,[(-5.05,2.5),(-6.2,2.5),(-6.35,2.72),(-5.2,2.72)],'x',.008,'orange','T',T=Tf,skirt=0);c.box(.05,.10,.30,(1.93,2.95,-5.95),mat='ink',bev=.02)
        with part(c,'stab'):
            s=wing(c,[(1.15,-.10,-4.75,2.3,.046),(2.2,-.14,-5.75,1.65,.042),(3.15,-.18,-6.65,1.0,.040)],sub=5,camber=0);on_top(c,s,[(1.35,-5.3),(3.0,-6.85)],.015);c.cyl(.13,.5,(1.18,-.10,-5.9),(1,0,0),'grey',14)
        with part(c,'gear'):
            def leg(x,z,r,w,m,tw=0):
                c.cyl(.085,1.0,(x,-1.0,z),(0,1,0),'pale',12,m=m);c.cyl(.055,.75,(x,-1.62,z),(0,1,0),'chrome',12,m=m);c.tube([(x,-.75,z),(x,-1.25,z-.02) ,(x,-1.45,z+.16),(x,-1.70,z+.05)],.022,'ink',6,m);c.tube([(x,-.6,z+.75),(x,-1.35,z+.05)],.035,'pale',8,m,smooth=False)
                for q in((-1,1) if tw else (0,)):tyre(c,(x+q*.16+(.0 if tw else .17),-2.02,z),r,w,m)
                c.cyl(.045,.40,(x+(.0 if tw else .08),-2.02,z),(1,0,0),'steel',10,m=m)
            leg(0,4.1,.30,.17,False,1);leg(1.25,-1.9,.42,.26,True)
            c.prism([(4.9,-.62),(3.5,-.66),(3.6,-1.28),(4.75,-1.18)],.03,(.40,0,0),(0,0,.12),'pale',m=True,bev=.008);c.prism([(-1.1,-.7),(-2.7,-.7),(-2.6,-1.45),(-1.25,-1.45)],.03,(1.70,0,0),(0,0,.18),'pale',m=True,bev=.008);c.box(.12,.10,.06,(0,-1.25,4.22),mat='headw',bev=.02)
    else:
        z,keep=cut;half(c,[o for o in main if o is not hull],z,keep);tear(c,hull,z,keep,r,deep=1.7,ribs=3,teeth=1.2)
        for q,o in((1,B[1]),(-1,B[2])):tear(c,o,z,keep,r,deep=.9,ribs=1,teeth=.8,mat='torn2',centre=(q*1.05,-.13)) if z<2 else None
    for o in main:
        if o['lay'] in('B','T','GL'):o['lay']='f_'+o['lay']
    for o in c.ob:
        if o['lay'] in('B','T','GL'):o['lay']='f_'+o['lay']
    c.save(OUT+key+'.npz')
# ============================================================ rotors
def blade(c,r0,r1,ch,at=(0,0,0),droop=.35,twist=.12,snap=None,mat='ink',n=9,th=.11,kink=0):
    "one blade along +x, sagging under its own weight. snap: broken off at this share of its length, with the end hanging"
    R=[];N=n if snap is None else max(3,int(n*snap)+1)
    for i in range(N+1):
        u=i/n;x=lerp(r0,r1,u);y=-droop*u*u-(max(0,u-.45)*kink if kink else 0);tw=twist*(1-u);k=ch*(1.0 if u<.93 else .72);ring=[]
        for a,h in AF[::2]+[]:ring.append((a,h))
        pts=[(.25-a,h*th) for a,h in AF[::2]]+[(.25-a,-h*th) for a,h in AF[2:-1:2]][::-1];R.append([(at[0]+x,at[1]+y+(p[1]*math.cos(tw)+p[0]*math.sin(tw))*k,at[2]+(p[0]*math.cos(tw)-p[1]*math.sin(tw))*k) for p in pts])
    o=fix(c.loft(R,mat,lay='T',sharp=50))
    if snap is None and kink:pass
    elif snap is None:
        x=lerp(r0,r1,.955);c.box((r1-r0)*.05,ch*.13,ch*.80,(at[0]+x,at[1]-droop*.91,at[2]-.20*ch),mat='yellow',bev=0)
    else:
        e=A(np.mean(R[-1],0))
        for i in range(5):c.tube([e+A(-.05,0,(i-2)*ch*.17),e+A(.12+.13*(i%3),-.03*(i%2),(i-2)*ch*.2)],.014,'torn',5,smooth=False)
    return o
def spun(c,k,n,a):
    "copies of everything made since k, turned round the mast"
    for o in list(c.ob[k:]):
        for i in range(1,n):
            me=o.data.copy();me.transform(M.Rotation(a*i,4,'Y'));q=bpy.data.objects.new('r',me);c.col.objects.link(q)
            for p in('mat','lay','sharp'):q[p]=o[p]
            c.ob.append(q)
def hub(c,r,n,s=1.):
    "a rotor head: plates, grips, dampers, pitch links"
    c.cyl(.16*s,.9*s,(0,-.42*s,0),(0,1,0),'steel',16);c.rev([(.40*s,-.10*s),(.46*s,-.05*s),(.46*s,.03*s),(.30*s,.10*s),(.16*s,.22*s),(.0005,.24*s)],(0,0,0),(0,1,0),'grey',22);c.rev([(.34*s,-.05*s),(.36*s,0),(.34*s,.05*s)],(0,-.50*s,0),(0,1,0),'gunl',20)
    k=len(c.ob);c.box(.62*s,.13*s,.24*s,(.66*s,-.01*s,0),mat='gunl',bev=.03);c.cyl(.085*s,.40*s,(.96*s,-.01*s,0),(1,0,0),'steel',12);c.box(.34*s,.06*s,.30*s,(r-.05,-.01*s,-.03),mat='grey',bev=.015);c.tube([(.40*s,-.02*s,.22*s),(.90*s,-.02*s,.17*s)],.035*s,'chrome',8,smooth=False);c.tube([(.34*s,-.50*s,.10*s),(.62*s,-.06*s,.20*s)],.022*s,'steel',7,smooth=False);spun(c,k,n,2*pi/n)
# ============================================================ the gunship: 13 m, two seats one above the other
def gunship():
    c=new('gunship');H=[(6.35,.02,-.42,-.52),(6.05,.30,-.14,-.78),(5.5,.46,.10,-.92),(4.9,.55,.42,-.98,0,2.3,2.6,-.35),(4.2,.60,.86,-1.0,0,2.2,3,-.3),(3.5,.63,1.10,-1.0,0,2.3,3,-.25),(2.8,.66,1.42,-1.0,0,2.3,3,-.2),(2.0,.70,1.62,-1.0,0,2.4,3,-.2),(1.0,.76,1.60,-.98,0,2.6,3,-.1),(-.4,.78,1.46,-.92,0,2.6,3,0),(-1.7,.66,1.22,-.66,0,2.4,2.6,.2),(-2.8,.42,.98,-.16,0,2.2,2.2,.35),(-4.0,.31,.86,.10,0,2,2,.45),(-5.6,.25,.84,.26,0,2,2,.52),(-7.0,.19,.88,.36,0,2,2,.6),(-7.4,.05,.80,.50,0,2,2,.62)]
    h=body(c,H,48,6);T=c.tree(h)
    # glass in flat panes between thick bars: gunner in front, pilot above and behind
    for P in([(5.05,-.12),(4.0,-.12),(4.0,.62),(4.46,.60),(4.98,.20)],[(3.78,.10),(2.45,.10),(2.45,1.12),(2.9,1.20),(3.58,.88)]):c.patch(h,rnd(P,.07),'x',.012,'glass','GL',m=True,T=T);c.line(h,rnd(P,.07),'x',.05,'ink',True,.014,T,True,lay='T')
    for P in([(-.33,5.35),(.33,5.35),(.36,4.72),(-.36,4.72)],[(-.36,3.92),(.36,3.92),(.40,3.12),(-.40,3.12)],[(-.30,4.58),(.30,4.58),(.30,4.12),(-.30,4.12)],[(-.32,2.98),(.32,2.98),(.32,2.35),(-.32,2.35)]):c.patch(h,rnd(P,.06),'y',.012,'glass','GL',T=T);c.line(h,rnd(P,.06),'y',.045,'ink',False,.014,T,True,lay='T')
    # sensor ball, chin gun
    c.ball(.24,(0,-.62,6.22),'ink',18);c.cyl(.10,.06,(.09,-.60,6.43),(.2,0,1),'headw' if 0 else 'black',14);c.cyl(.07,.05,(-.11,-.60,6.42),(-.2,0,1),'chrome',12);c.rev([(.27,-.10),(.27,.06),(.20,.14)],(0,-.40,6.10),(0,1,0),'grey',20)
    c.rev([(.32,-.02),(.32,.10),(.26,.16)],(0,-1.22,4.75),(0,1,0),'grey',20);c.ball(.25,(0,-1.27,4.75),'gun',16);c.box(.16,.18,.8,(0,-1.36,4.95),mat='gun',bev=.03);c.cyl(.045,1.5,(0,-1.36,6.0),(0,0,1),'gunl',12);c.cyl(.065,.16,(0,-1.36,6.7),(0,0,1),'gun',12);c.tube([(.28,-1.1,4.6),(.34,-1.35,4.75),(.10,-1.38,4.9)],.05,'brass',8)
    # engines high on the shoulders
    e=body(c,[(1.95,.20,1.22,.72,.92,2.4,2.4),(1.75,.31,1.34,.60,.93,2.6,2.6),(1.0,.37,1.42,.52,.95,3,3),(-.2,.37,1.40,.52,.93,3,3),(-1.2,.31,1.28,.60,.90,2.6,2.6),(-1.6,.24,1.20,.70,.92,2.2,2.2)],28,5,m=True);Te=c.tree(e)
    c.ball(.21,(.93,.97,1.98),'grey',16,sc=(1,1,1.25),m=True);c.rev([(.30,-.05),(.33,.03),(.27,.05)],(.93,.97,1.80),(0,0,1),'pale',22,True,ends=False)
    for i in range(6):c.box(.03,.05,.30,(1.31,1.18-i*.09,.15),(0,0,.0),'ink',m=True,bev=.008)
    c.tube([(1.0,.98,-1.35),(1.12,1.05,-1.75),(1.32,1.14,-2.02)],[.22,.22,.25],'gunl',16,True,cap=False);c.rev([(.0005,0),(.22,0)],(1.18,1.08,-1.84),(.8,.35,-1),'black',16,True);c.line(e,rnd([(1.4,.72),(.45,.70),(.45,1.22),(1.4,1.22)],.06),'x',.014,closed=True,m=True,T=Te,lay='T')
    # mast fairing, spine, tail, marks
    c.rev([(.62,-.2),(.56,.15),(.34,.42),(.26,.5)],(0,1.5,.55),(0,1,0),'paint',24,lay='B');body(c,[(-.4,.30,1.75,1.2),(-1.5,.26,1.52,1.0),(-3,.16,1.12,.8),(-6.6,.09,1.0,.8)],16,5)
    for z in(5.2,3.86,1.6,.1,-1.5,-2.9,-4.4,-5.9):ring_line(c,h,z,.013,T,cy=.3)
    c.line(h,rnd([(1.3,-.72),(.2,-.70),(.2,.20),(1.3,.20)],.06),'x',.014,closed=True,m=True,T=T,lay='T');c.line(h,rnd([(0,-.62),(-1.1,-.50),(-1.1,.30),(0,.30)],.06),'x',.014,closed=True,m=True,T=T,lay='T')
    for ax in('x','-x'):c.text(h,'22',(1.95,-.40),.52,ax,'bone',.006,T);emblem(c,h,(-1.75 if ax=='x' else -1.75,.40),.27,ax,T)
    c.patch(h,[(-3.6,.30),(-3.85,.30),(-3.85,.80),(-3.6,.80)],'x',.006,'orange','T',m=True,T=T,skirt=0)
    # stub wings with launchers and missiles
    w=wing(c,[(.62,-.12,1.15,1.35,.13),(1.5,-.22,1.02,1.2,.12),(2.75,-.36,.80,1.0,.11)],m=True,camber=.03);on_top(c,w,[(.9,.1),(2.7,-.02)],m=True)
    for x,y in((1.55,-.24),(2.35,-.33)):c.prism([(.75,0),(-.15,0),(-.05,-.22),(.62,-.22)],.07,(x,y,0),mat='grey',m=True,bev=.015)
    c.rev([(.24,-.85),(.27,-.75),(.27,.62),(.24,.72),(.20,.72)],(1.55,-.70,.42),(0,0,1),'grey',22,True)
    for i in range(7):t=2*pi*i/6;q=0 if i==6 else .165;c.cyl(.048,.03,(1.55+math.cos(t)*q,-.70+math.sin(t)*q,1.15),(0,0,1),'black',10,m=True,bev=0);c.cone(.036,.10,(1.55+math.cos(t)*q,-.70+math.sin(t)*q,1.13),(0,0,1),'red',8,True)
    for a in(-.13,.13):
        for b in(-.12,.12):missile(c,(2.35+a,-.70+b,.42),1.5,.062)
    c.box(.10,.40,.12,(2.35,-.68,.35),mat='ink',m=True)
    c.rev([(.06,-.5),(.06,.45),(.0005,.62)],(2.86,-.37,.35),(0,0,1),'grey',12,True);c.box(.04,.06,.10,(2.90,-.30,.6),mat='redl',m=True,bev=.01)
    # fin, stabiliser
    wing(c,[(0,.55,-5.95,1.75,.12),(0,1.5,-6.75,1.35,.11),(0,2.55,-7.45,1.0,.10)],camber=0,up=(1,0,0),sub=5);wing(c,[(0,.45,-6.4,1.1,.12),(0,-.55,-6.95,.6,.11)],camber=0,up=(1,0,0));wing(c,[(.10,.72,-5.3,.95,.11),(1.75,.74,-5.55,.70,.10)],m=True,camber=0)
    c.box(.03,.40,.05,(1.80,.74,-5.95),mat='grey',m=True,bev=.01);c.box(.05,.08,.08,(0,2.66,-8.0),mat='redl',bev=.01)
    for o in c.ob:o['lay']='f_'+o['lay']
    with part(c,'gear'):
        c.tube([(.62,-.70,2.3),(1.15,-1.2,2.05),(1.32,-1.72,1.95)],[.10,.085,.07],'grey',12,True);c.tube([(.66,-.20,1.75),(1.22,-1.3,2.0)],.05,'chrome',9,True,smooth=False);tyre(c,(1.47,-1.72,1.95),.36,.24,True);c.cyl(.05,.3,(1.38,-1.72,1.95),(1,0,0),'steel',10,m=True);c.tube([(0,.1,-6.2),(0,-.55,-6.5),(0,-.95,-6.62)],[.07,.06,.05],'grey',10);tyre(c,(0,-1.05,-6.65),.22,.14)
    c.at=dict(mast=[0,2.32,.55],tail=[.34,1.95,-7.55])
    for nm,bent in(('rot',0),('bent',1)):
        with part(c,nm):
            hub(c,1.18,5,.9)
            if not bent:k=len(c.ob);blade(c,1.05,6.6,.50,droop=.22);spun(c,k,5,2*pi/5)
            else:
                for i,(d,sn,kk) in enumerate(((.8,None,1.2),(.5,.42,0),(1.1,None,2.4),(.4,.62,1.0),(.6,.30,0))):
                    k=len(c.ob);blade(c,1.05,6.6,.50,droop=d,snap=sn,kink=kk)
                    for o in c.ob[k:]:o.data.transform(M.Rotation(i*2*pi/5+(.12 if i%2 else -.08),4,'Y'))
    with part(c,'tro'):
        c.cyl(.075,.5,(-.12,0,0),(1,0,0),'steel',12);c.cyl(.15,.10,(.06,0,0),(1,0,0),'grey',14)
        for i in range(4):
            k=len(c.ob);blade(c,.12,1.30,.20,droop=0,twist=.25,n=5);R=M.Rotation(i*pi/2,4,'X')@M.Rotation(pi/2,4,'Z')@M.Rotation(pi/2,4,'X')
            for o in c.ob[k:]:o.data.transform(R);o.data.transform(M.Translation((.08,0,0)))
    c.save(OUT+'gunship.npz')
# ============================================================ the lifter: 19 m, a flying hall
def lifter(key='lifter',cut=None):
    c=new(key,unit=3);r=random.Random(3)
    h=body(c,[(8.6,.03,-.55,-.70),(8.35,.50,-.10,-1.12),(7.8,.90,.36,-1.36),(7.0,1.18,1.00,-1.48,0,2.4,3,-.3),(6.2,1.32,1.38,-1.52,0,2.8,3.4,-.2),(5.0,1.42,1.56,-1.55,0,3.2,3.8,-.1),(2,1.46,1.62,-1.56,0,3.4,4,0),(-1.5,1.46,1.62,-1.54,0,3.4,4,0),(-3.4,1.40,1.60,-1.20,0,3.2,3.4,.2),(-5.2,1.02,1.54,-.32,0,2.8,2.6,.6),(-7.0,.62,1.42,.42,0,2.3,2.2,.95),(-9.4,.40,1.40,.80,0,2,2,1.1),(-11.4,.28,1.52,1.02,0,2,2,1.28),(-11.8,.06,1.4,1.12,0,2,2,1.28)],56,6);T=c.tree(h)
    # cockpit: a wrap of panes with bars between them
    for P in([(7.55,-.22),(6.72,-.30),(6.60,.68),(6.98,.72)],[(6.55,-.32),(5.72,-.34),(5.72,.76),(6.42,.78)]):c.patch(h,rnd(P,.08),'x',.014,'glass','GL',m=True,T=T);c.line(h,rnd(P,.08),'x',.06,'ink',True,.016,T,True,lay='T')
    for x0,x1 in((.05,.62),(.70,1.02)):c.patch(h,rnd([(x0,-.02),(x1,-.10 if x1<.8 else -.02),(x1*.98,.80 if x1<.8 else .66),(x0,.86)],.07),'z',.014,'glass','GL',m=True,T=T);c.line(h,rnd([(x0,-.02),(x1,-.10 if x1<.8 else -.02),(x1*.98,.80 if x1<.8 else .66),(x0,.86)],.07),'z',.06,'ink',True,.016,T,True,lay='T')
    c.patch(h,rnd([(7.95,-1.0),(7.35,-1.06),(7.35,-.50),(7.85,-.50)],.08),'x',.012,'glass','GL',m=True,T=T)
    for z in(3.4,2.2,1.0,-.2,-1.4):
        q=[(z+math.cos(2*pi*i/18)*.24,.38+math.sin(2*pi*i/18)*.27) for i in range(18)];c.patch(h,q,'x',.012,'glass','GL',m=True,T=T,grid=.16);c.line(h,q,'x',.045,'ink',True,.014,T,True,lay='T')
    # cabin door slid open: a dark way in, with a bench and a gun on a post
    D=rnd([(5.25,-1.18),(4.05,-1.18),(4.05,.72),(5.25,.72)],.12);c.patch(h,D,'x',.010,'black','T',T=T);c.line(h,D,'x',.07,'grey',False,.016,T,True,lay='T');c.box(.06,1.9,1.2,(1.55,-.22,3.35),mat='paint',lay='B',bev=.03);c.box(.05,.05,2.6,(1.55,.80,4.0),mat='ink',m=True)
    c.box(.5,.05,1.1,(1.62,-1.42,4.65),mat='grey')
    # sponsons, engines, gearbox hump, exhausts
    sp=body(c,[(2.9,.05,-.75,-.95,1.60),(2.3,.36,-.42,-1.42,1.62,2.4,2.4),(1,.46,-.34,-1.54,1.66,2.8,2.8),(-1.4,.46,-.36,-1.54,1.66,2.8,2.8),(-2.6,.32,-.50,-1.34,1.60,2.4,2.4),(-3.3,.05,-.80,-1.0,1.52)],26,5,m=True)
    e=body(c,[(4.35,.30,2.22,1.66,.72,2.3,2.3),(4.0,.40,2.34,1.52,.72,2.6,2.6),(2.8,.46,2.44,1.44,.74,3,3),(1.2,.46,2.44,1.44,.74,3,3),(.2,.36,2.30,1.50,.74,2.4,2.4)],26,5,m=True);c.rev([(.38,-.05),(.41,.03),(.34,.05)],(.72,1.94,4.25),(0,0,1),'pale',24,True,ends=False);c.ball(.27,(.72,1.94,4.30),'ink',16,sc=(1,1,1.2),m=True)
    body(c,[(3.1,.10,2.0,1.4),(2.4,.44,2.55,1.4,0,2.5,2.5),(1,.60,2.82,1.4,0,2.6,2.6),(-.8,.58,2.70,1.4,0,2.6,2.6),(-2.6,.40,2.12,1.4,0,2.4,2.4),(-4.6,.20,1.78,1.4)],28,5)
    c.tube([(.95,1.96,.6),(1.25,2.05,.25),(1.60,2.14,.0)],[.26,.26,.30],'gunl',18,True,cap=False);c.rev([(.0005,0),(.26,0)],(1.42,2.10,.14),(1,.25,-.7),'black',18,True)
    for i in range(7):c.box(.03,.06,.42,(.60,2.45-i*.10,-.5),mat='ink',m=True,bev=.008)
    for z in(7.05,5.5,3.9,1.6,-.8,-2.4,-4.0,-5.6,-7.4,-9.4):ring_line(c,h,z,.018,T,cy=.4)
    # stern ramp, tail
    c.line(h,rnd([(-1.05,-2.6),(1.05,-2.6),(.8,-5.0),(-.8,-5.0)],.1),'y',.02,closed=True,T=T,lay='T')
    wing(c,[(0,1.15,-9.7,2.5,.13),(0,2.7,-10.9,1.9,.12),(0,4.15,-11.9,1.4,.11)],camber=0,up=(1,0,0),sub=5);wing(c,[(.05,3.4,-11.5,1.15,.11),(-2.5,3.55,-11.8,.85,.10)][:2],camber=0) if 0 else wing(c,[(.05,3.55,-11.55,1.15,.11),(2.5,3.75,-11.85,.80,.10)],camber=0)
    for ax in('x','-x'):c.text(h,'LIFT 09',(-3.0,.92),.42,ax,'bone',.008,T);emblem(c,h,(-5.6,.92),.42,ax,T)
    c.patch(h,[(-7.6,.72),(-7.95,.74),(-7.95,1.36),(-7.6,1.38)],'x',.008,'orange','T',m=True,T=T,skirt=0)
    if cut:
        z,keep=cut;half(c,[o for o in c.ob if o is not h],z,keep);tear(c,h,z,keep,r,deep=2.2,ribs=3,teeth=1.3,centre=(0,.62));[o.__setitem__('lay','f_'+o['lay']) for o in c.ob];c.save(OUT+key+'.npz');return
    for z in(7.9,):c.tube([(.5,-1.30,z),(.5,-1.36,z+.8),(.5,-1.25,z+1.6)],.035,'steel',8) # refuelling probe
    c.ball(.26,(0,-1.45,7.75),'ink',16);c.box(.06,.10,.16,(1.52,1.0,1.5),mat='redl',m=True,bev=.01)
    for o in c.ob:o['lay']='f_'+o['lay']
    with part(c,'gear'):
        for x,z in((.18,6.7),):
            c.tube([(0,-1.3,z),(0,-2.05,z)],.09,'grey',12,smooth=False);[tyre(c,(q*.20,-2.05,z),.34,.20) for q in(1,-1)]
        c.tube([(1.72,-1.2,-1.0),(1.80,-1.95,-1.1)],.11,'grey',12,True,smooth=False);c.tube([(1.72,-1.2,-.2),(1.80,-1.85,-1.0)],.06,'chrome',9,True,smooth=False);[tyre(c,(1.80+q*.20,-1.98,-1.1),.42,.24,True) for q in(1,-1)]
    c.at=dict(mast=[0,3.52,.95],tail=[-.42,3.55,-12.55],cut=-5.4)
    for nm,bent in(('rot',0),('bent',1)):
        with part(c,nm):
            hub(c,1.55,6,1.25)
            if not bent:k=len(c.ob);blade(c,1.4,9.0,.62,droop=.42,n=11);spun(c,k,6,2*pi/6)
            else:
                for i,(d,sn,kk) in enumerate(((1.4,None,1.6),(.9,.40,0),(1.9,None,2.6),(.6,.55,1.0),(1.2,None,.8),(.6,.28,0))):
                    k=len(c.ob);blade(c,1.4,9.0,.62,droop=d,snap=sn,kink=kk,n=11)
                    for o in c.ob[k:]:o.data.transform(M.Rotation(i*2*pi/6+(.10 if i%2 else -.07),4,'Y'))
    with part(c,'tro'):
        c.cyl(.11,.7,(.14,0,0),(1,0,0),'steel',12);c.cyl(.22,.14,(-.06,0,0),(1,0,0),'grey',16)
        for i in range(5):
            k=len(c.ob);blade(c,.18,1.95,.28,droop=0,twist=.25,n=5);R=M.Rotation(i*2*pi/5,4,'X')@M.Rotation(pi/2,4,'Z')@M.Rotation(pi/2,4,'X')
            for o in c.ob[k:]:o.data.transform(R);o.data.transform(M.Translation((-.08,0,0)))
    c.save(OUT+'lifter.npz')
# ============================================================ the hauler: a giant, in two halves with a wing beside it. Radius 5.4
RH=5.4
def hauler():
    r=random.Random(9)
    # front: cockpit and forward hold, torn at z=-9
    c=new('haulf',unit=4);h=body(c,[(13.2,.10,-1.5,-1.9),(12.7,1.5,-.2,-3.0),(11.6,2.9,1.5,-4.0),(10,4.1,3.6,-4.7,0,2.1,2.2,-.6),(8,4.95,4.9,-5.1,0,2.1,2.3,-.2),(5,5.35,RH,-5.3,0,2,2.3,0),(0,RH,RH,-5.35,0,2,2.3,0),(-5,RH,RH,-5.35,0,2,2.3,0),(-10,RH,RH,-5.35,0,2,2.3,0)],64,6);T=c.tree(h)
    for x0,x1 in((.10,1.15),(1.30,2.25)):P=rnd([(x0,2.05),(x1,1.95-.12*(x0>1)),(x1*.96,3.0-.25*(x0>1)),(x0,3.12)],.14);c.patch(h,P,'z',.03,'glass','GL',m=True,T=T,grid=.3);c.line(h,P,'z',.14,'ink',True,.035,T,True,step=.2,lay='T')
    P=rnd([(10.7,1.75),(9.7,1.75),(9.6,2.75),(10.3,2.8)],.14);c.patch(h,P,'x',.03,'glass','GL',m=True,T=T,grid=.3);c.line(h,P,'x',.14,'ink',True,.035,T,True,step=.2,lay='T')
    for z in(9,6.4,3.2,0,-3.2,-6.4):ring_line(c,h,z,.045,T,80,R=12)
    for y in(2.6,-1.2,-3.4):c.line(h,[(8.4,y),(-8.9,y)],'x',.035,m=True,T=T,lift=.012,step=.5,lay='T')
    D=rnd([(6.0,-2.6),(4.2,-2.6),(4.2,.3),(6.0,.3)],.25);c.patch(h,D,'x',.02,'black','T',T=T,grid=.4);c.line(h,D,'x',.14,'pale',False,.03,T,True,step=.2,lay='T')
    for z in np.arange(3.0,-8,-1.7):q=[(z+math.cos(2*pi*i/14)*.27,1.15+math.sin(2*pi*i/14)*.36) for i in range(14)];c.patch(h,q,'x',.02,'glass','GL',m=True,T=T,grid=.3)
    for ax in('x','-x'):c.text(h,'ATLANT 3' if 0 else 'HEAVY 03',(-2.8,2.9),1.35,ax,'bone',.09,T)
    c.patch(h,[(-7.0,-5),(-7.7,-5),(-7.7,5),(-7.0,5)],'x',.02,'orange','T',m=True,T=T,grid=.6,skirt=0)
    main=[o for o in c.ob if o is not h];half(c,main,-9,1);tear(c,h,-9,1,r,liner=.955,deep=7,ribs=5,teeth=1.5)
    for o in c.ob:o['lay']='f_'+o['lay']
    c.save(OUT+'haulf.npz')
    # rear: the hold you drive through, open at both ends, with the ramp down and a tall T tail
    c=new('haulr',unit=4);h=body(c,[(16,RH,RH,-5.35,0,2,2.3,0),(8,RH,RH,-5.35,0,2,2.3,0),(2,RH,RH,-5.35,0,2,2.3,0),(-4,RH,RH,-5.35,0,2,2.3,0),(-9,5.25,5.4,-5.2,0,2,2.3,.1),(-14,5.0,5.35,-4.9,0,2,2.3,.3)],64,6,cap=False);T=c.tree(h)
    for z in(12,8.8,5.6,2.4,-.8,-4,-7.2,-10.4):ring_line(c,h,z,.045,T,80,R=12)
    for y in(2.6,-1.2,-3.4):c.line(h,[(13.4,y),(-13.6,y)],'x',.035,m=True,T=T,lift=.012,step=.5,lay='T')
    for z in np.arange(11.5,-8,-1.7):q=[(z+math.cos(2*pi*i/14)*.27,1.15+math.sin(2*pi*i/14)*.36) for i in range(14)];c.patch(h,q,'x',.02,'glass','GL',m=True,T=T,grid=.3)
    for ax in('x','-x'):emblem(c,h,(5.0,2.6),1.25,ax,T)
    c.patch(h,[(9.6,-5),(8.9,-5),(8.9,5),(9.6,5)],'x',.02,'orange','T',m=True,T=T,grid=.6,skirt=0)
    keep=[o for o in c.ob if o is not h];tear(c,h,14,-1,r,liner=.955,deep=27,ribs=0,teeth=1.5,floor=1)
    # frames, stringers, lamps and torn netting all the way through
    for i,z in enumerate(np.arange(12.6,-13.6,-1.75)):
        k=.945 if z>-6 else .945*(1-.007*(-6-z));C=lambda s,dz:[(math.cos(t)*RH*s,math.sin(t)*RH*s+(.0),z+dz) for t in np.linspace(-.62,pi+.62,34)];R=[C(k,-.09),C(k*.945,-.09),C(k*.945,.09),C(k,.09)];n=34;v=[p for q in R for p in q];c.add(v,[(a*n+j,a*n+j+1,a*n+n+j+1,a*n+n+j) for a in range(3) for j in range(n-1)],'liner' if i%3 else 'torn2',lay='T',sharp=30)
        if i%3==1:
            for q in(1,-1):c.box(.5,.10,.24,(q*2.4,4.35,z),(0,0,-q*.5),'headw' if i%2 else 'amber',bev=.02)
    for t in np.linspace(-.5,pi+.5,15):c.tube([(math.cos(t)*RH*.93,math.sin(t)*RH*.93,13.6),(math.cos(t)*RH*.93,math.sin(t)*RH*.93,-6),(math.cos(t)*RH*.875,math.sin(t)*RH*.875+.1,-13.5)],.05,'liner2',5,smooth=False)
    for q in(1,-1):
        c.tube([(q*3.6,3.0,13.4),(q*3.6,3.0,-12.5)],.12,'steel',8,smooth=False);c.tube([(q*3.3,3.35,13.9),(q*3.35,3.35,2),(q*3.3,3.35,-12.5)],.07,'wire',7)
        for z in(10,5.5,1,-3.5,-8):c.box(.12,1.5,.10,(q*4.45,-1.6,z),mat='yellow',bev=.02);c.tube([(q*4.4,-.9,z),(q*4.2,-1.8,z-1.1),(q*4.4,-.9,z-2.2)],.05,'red' if z%2 else 'orange',6)
    # aft body above the opening, sweeping up into the tail
    a=body(c,[(-9.6,4.9,5.44,3.3,0,2,2.6,3.5),(-12,4.6,5.5,3.2,0,2,2.6,3.5),(-15,3.7,5.6,3.4,0,2,2.4,3.8),(-18.5,2.3,5.7,3.9,0,2,2.2,4.4),(-21.5,.95,5.7,4.6,0,2,2,5.0),(-22.6,.10,5.4,5.0)],44,5)
    wing(c,[(0,4.6,-11.5,8.6,.12),(0,9.5,-14.6,6.6,.11),(0,14.4,-17.6,5.0,.10)],camber=0,up=(1,0,0),sub=6);f=c.ob[-1];Tf=c.tree(f)
    for P in([(-18.6,6.2),(-21.2,13.8)],[(-14,7.6),(-20.6,7.6)],[(-15.6,10.4),(-21,10.4)]):c.line(f,P,'x',.05,m=True,T=Tf,lift=.012,step=.4,lay='T')
    for ax in('x','-x'):c.text(f,'03',(-17.2,11.8),2.0,ax,'bone',.02,Tf)
    c.patch(f,[(-16.6,12.9),(-21.6,12.9),(-22.0,13.8),(-17.2,13.8)],'x',.02,'orange','T',m=True,T=Tf,grid=.6,skirt=0)
    wing(c,[(.05,14.5,-17.0,5.0,.10),(5,14.6,-18.7,3.7,.10),(9.6,14.7,-20.3,2.5,.09)],sub=5,m=True,camber=0);on_top(c,c.ob[-1],[(-1,-20.7),(-9.4,-22.0)],.05);on_top(c,c.ob[-2],[(1,-20.7),(9.4,-22.0)],.05);body(c,[(-16.2,.05,14.6,14.4),(-17.2,.5,15.0,14.0),(-20,.5,15.0,14.1),(-22.6,.05,14.6,14.4)],18,5)
    c.box(.3,.3,.3,(0,15.2,-19),mat='redl',bev=.05)
    # clamshell doors hanging open
    for q in(1,-1):
        R=[]
        for i in range(9):
            t=lerp(-.70,.55,i/8);R.append([(q*(math.cos(t)*5.0+s),math.sin(t)*5.0-.0,z) for z,s in((-13.8,0),(-16.5,.55),(-18.6,.75),(-19.6,.6),(-19.6,.45),(-18.6,.6),(-16.5,.4),(-13.8,-.14))])
        fix(c.loft(R if q>0 else R[::-1],'paint',lay='B',sharp=40))
    for o in c.ob:o['lay']='f_'+o['lay']
    c.save(OUT+'haulr.npz')
    # a wing with two engines under it, root at x=0
    c=new('haulw',unit=4);w=wing(c,[(0,0,4.6,9.2,.135),(9,.25,2.6,6.8,.125),(18,.5,.4,4.9,.115),(26,.7,-1.6,3.2,.105)],sub=6);Tw=c.tree(w)
    for P in([(.4,-2.2),(9,-1.9),(18,-2.7),(25.5,-3.7)],[(.4,2.9),(9,1.4),(18,-.5),(25.5,-2.2)],[(4.5,3.4),(4.5,-4.6)],[(9,2.3),(9,-4.0)],[(13.5,1.4),(13.5,-4.1)],[(18,.2),(18,-4.3)]):on_top(c,w,P,.05)
    emblem(c,w,(21.4,-1.7),1.1,'y',Tw)
    for x,z,y in((7.6,3.0,-1.75),(16.2,.9,-1.45)):
        e=body(c,[(z+2.3,1.28,y+1.28,y-1.28,x),(z+1.9,1.45,y+1.45,y-1.45,x),(z+.6,1.52,y+1.52,y-1.52,x),(z-1.2,1.34,y+1.34,y-1.34,x),(z-2.4,1.02,y+1.02,y-1.02,x)],34,5,cap=False);c.rev([(1.30,.0),(1.38,.14),(1.26,.20),(1.10,.08),(1.06,-.5)],(x,y,z+2.25),(0,0,1),'pale',34,ends=False);c.rev([(1.08,-.45),(.0005,-.45)],(x,y,z+2.25),(0,0,1),'black',30)
        for i in range(22):t=2*pi*i/22;c.box(.05,.82,.24,(x+math.cos(t)*.66,y+math.sin(t)*.66,z+1.95),(0,.55,0),'gunl',bev=0);c.ob[-1].data.transform(M.Translation((x,y,z+1.95))@M.Rotation(t-pi/2,4,'Z')@M.Translation((-x-math.cos(t)*.66,-y-math.sin(t)*.66+.66,-z-1.95)))
        c.rev([(.34,-.05),(.28,.25),(.12,.50),(.0005,.56)],(x,y,z+1.9),(0,0,1),'ink',18);c.rev([(1.0,0),(.86,-.7),(.80,-.7),(.80,.2)],(x,y,z-2.3),(0,0,1),'gunl',28,ends=False);c.rev([(.55,.3),(.42,-.6),(.06,-1.5),(.0005,-1.52)],(x,y,z-2.3),(0,0,1),'gun',20);c.prism([(z+1.4,y+1.3),(z-3.4,y+1.55),(z-3.6,y+1.9),(z+.6,y+1.9)],.32,(x,0,0),mat='paint',lay='B',bev=.06);ring_line(c,e,z+.9,.04,None,40,cx=x,cy=y,R=4);ring_line(c,e,z-.5,.04,None,40,cx=x,cy=y,R=4)
    # the root: torn, with spars and fuel lines
    for i in range(16):u=i/15;zz=4.4-u*8.8;hh=.62*math.sin(min(1,u*1.25+.12)*pi)**.6;l=r.uniform(.2,1.4);c.box(l,.05,.6,(-l/2+.1,hh*(1 if i%2 else -1)*.8,zz),(0,r.uniform(-.2,.2),r.uniform(-.4,.4)),'torn',bev=0)
    for zz in(2.4,-1.4):c.box(1.7,.9,.22,(-.6,0,zz),mat='torn2',bev=.03)
    for i in range(7):zz=r.uniform(-3,3);c.tube([(.2,0,zz),(-.8,.1,zz),(-1.4,-.5,zz+r.uniform(-.4,.4))],r.choice((.05,.08)),r.choice(('wire','wire2','steel')),6,n=4)
    for o in c.ob:o['lay']='f_'+o['lay']
    c.save(OUT+'haulw.npz')
if __name__=='__main__':
    w=sys.argv[1:] or ['jet','jetf','jetr','gunship','lifter','hauler']
    if 'jet' in w:jet()
    if 'jetf' in w:jet('jetf',(.6,1))
    if 'jetr' in w:jet('jetr',(.0,-1))
    if 'gunship' in w:gunship()
    if 'lifter' in w:lifter();lifter('lifterf',(-5.2,1));lifter('liftert',(-5.5,-1))
    if 'hauler' in w:hauler()
