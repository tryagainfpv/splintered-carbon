"""The rider. Built the way a figure artist would: a skeleton with real proportions, joints placed by solving the pose, muscle over the
bones, then leather over the muscle, each garment a closed skin of its own. Segment lengths are the standard fractions of body height
(Drillis and Contini, 1966), for a man of 1.80 m."""
from kit import *
H=1.80
SEG=dict(upperarm=.186*H,forearm=.146*H,hand=.108*H,thigh=.245*H,shank=.246*H,foot=.152*H,trunk=.288*H,neckhead=.182*H,shoulders=.205*H,hips=.104*H)
def two_bone(a,b,l1,l2,pole):
    "where the middle joint sits, bending toward pole"
    a,b=A(a),A(b);d=b-a;L=min(np.linalg.norm(d),l1+l2-1e-4);u=nrm(d);x=(l1*l1-l2*l2+L*L)/(2*L);h=math.sqrt(max(0,l1*l1-x*x));p=A(pole);p=nrm(p-u*np.dot(p,u));return a+u*x+p*h
def angle(a,b,c):u,v=nrm(A(a)-b),nrm(A(c)-b);return math.degrees(math.acos(np.clip(np.dot(u,v),-1,1)))
def pose(hip,lean,wrist,ankle,knee_pole=(.42,1,.35),elbow_pole=(1,-.55,-.35)):
    "all the joints of his left side, and the middle ones"
    J={};J['hip']=A(SEG['hips']/2,*hip);t=math.radians(lean);up=A(0,math.cos(t),math.sin(t));mid=A(0,*hip);J['pelvis']=mid;J['spine']=up
    # the back is a gentle curve, not a rod: the chest sits a little ahead of the straight line
    J['chest']=mid+up*SEG['trunk'];J['shoulder']=J['chest']+A(SEG['shoulders']/2,0,.012);J['wrist']=A(wrist);J['ankle']=A(ankle)
    J['elbow']=two_bone(J['shoulder'],wrist,SEG['upperarm'],SEG['forearm'],elbow_pole);J['knee']=two_bone(J['hip'],ankle,SEG['thigh'],SEG['shank'],knee_pole)
    J['neck']=J['chest']+A(0,.052,.012);J['head']=J['chest']+A(0,.205,.062);return J
def report(J):
    e,k=angle(J['shoulder'],J['elbow'],J['wrist']),angle(J['hip'],J['knee'],J['ankle']);h=angle(J['chest'],J['pelvis'],A(0,*(J['knee'][1:])))
    r=dict(elbow=e,knee=k,hip=h,upperarm=np.linalg.norm(J['shoulder']-J['elbow'])/H,forearm=np.linalg.norm(J['wrist']-J['elbow'])/H,thigh=np.linalg.norm(J['hip']-J['knee'])/H,shank=np.linalg.norm(J['knee']-J['ankle'])/H,trunk=np.linalg.norm(J['chest']-J['pelvis'])/H)
    print('rider:',{a:round(float(b),3) for a,b in r.items()});assert 100<e<165 and 80<k<135 and 65<h<130,'a joint is bent further than is comfortable';return r
def frame(d,ref=(0,0,1)):
    d=nrm(d);u=A(ref)-d*np.dot(ref,d);u=nrm(u);return u,np.cross(d,u) # front, side
def limb(c,P,R,ref=(0,0,1),n=20,off=None,sub=5,e=2.0):
    "a limb: points along the bone, with (side, front) half widths, and how far the muscle sits in front of it"
    W=[np.concatenate([A(p),A(r),A(o)]) for p,r,o in zip(P,R,off or [(0,0)]*len(P))];W=spline(W,sub);rings=[]
    for i,w in enumerate(W):
        d=nrm(W[min(i+1,len(W)-1)][:3]-W[max(i-1,0)][:3]);f,s=frame(d,ref);ct=w[:3]+f*w[5]+s*w[6];ring=[]
        for j in range(n):
            t=2*pi*j/n;ca,sa=math.cos(t),math.sin(t);q=(abs(ca)**e+abs(sa)**e)**(-1/e);ring.append(ct+s*ca*q*w[3]+f*sa*q*w[4])
        rings.append(ring)
    v=[p for r in rings for p in r];N=len(rings);f=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(N-1) for j in range(n)]
    # round ends, so that joints read as joints
    for i,q in((0,-1),(N-1,1)):
        k=len(v);cen=np.mean(rings[i],0);d=nrm(cen-np.mean(rings[i-q],0));rad=np.mean([np.linalg.norm(p-cen) for p in rings[i]]);prev=[i*n+j for j in range(n)]
        for a in(35,65):
            new=[cen+(A(p)-cen)*math.cos(math.radians(a))+d*rad*.75*math.sin(math.radians(a)) for p in rings[i]];b=len(v);v+=new;cur=list(range(b,b+n));f+=[(prev[j],prev[(j+1)%n],cur[(j+1)%n],cur[j]) for j in range(n)];prev=cur
        v.append(cen+d*rad*.75);f+=[(prev[j],prev[(j+1)%n],len(v)-1) for j in range(n)]
    bm=bmesh.new();vs=[bm.verts.new(p) for p in v]
    for q in f:bm.faces.new([vs[i] for i in q])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);me=bpy.data.meshes.new('l');bm.to_mesh(me);bm.free();o=bpy.data.objects.new('l',me);c.col.objects.link(o);return o
def fuse(c,obs,vox,smooth=6,tris=6000,shape=None,mat='leatherb',lay='RB',colour=None,sharp=55):
    "melt the parts into one skin, relax it, press it into shape, and thin it out"
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs:o.select_set(True)
    bpy.context.view_layer.objects.active=obs[0];bpy.ops.object.join();o=bpy.context.view_layer.objects.active
    md=o.modifiers.new('r','REMESH');md.mode='VOXEL';md.voxel_size=vox;c.apply(o)
    md=o.modifiers.new('s','SMOOTH');md.factor=.5;md.iterations=smooth;c.apply(o)
    if shape:
        me=o.data;n=len(me.vertices);co=np.empty(n*3);no=np.empty(n*3);me.vertices.foreach_get('co',co);me.vertices.foreach_get('normal',no);co=shape(co.reshape(-1,3),no.reshape(-1,3));me.vertices.foreach_set('co',co.reshape(-1));me.update()
    k=sum(len(p.vertices)-2 for p in o.data.polygons)
    if k>tris:md=o.modifiers.new('d','DECIMATE');md.ratio=tris/k;md.use_symmetry=False;c.apply(o)
    me=o.data;me.calc_loop_triangles();n=len(me.vertices);P=np.empty(n*3);me.vertices.foreach_get('co',P);P=P.reshape(-1,3);N=np.empty(n*3);me.vertices.foreach_get('normal',N);N=N.reshape(-1,3);t=np.empty(len(me.loop_triangles)*3,int);me.loop_triangles.foreach_get('vertices',t);t=t.reshape(-1,3);bpy.data.objects.remove(o)
    # panels: each is a field that is positive inside. The skin is cut along the edge of the panel, so that seams are clean, and keeps its own shading
    cols=np.array([mat]*len(t),dtype=object)
    for m,f in colour or []:
        P,N,t,src=slice_(P,N,t,f(P));cols=cols[src];ce=P[t].mean(1);cols[f(ce)>0]=m
    c.more=getattr(c,'more',[])
    for m in sorted(set(cols)):k=t[cols==m];c.more.append((lay,m,P[k],N[k]))
    return P,t
def slice_(P,N,t,g):
    "cut every triangle that a field's zero line crosses"
    g=np.where(np.abs(g)<1e-9,1e-9,g);P,N=list(P),list(N);E={};T=[];S=[]
    def cut(i,j):
        k=(min(i,j),max(i,j))
        if k not in E:i,j=k;u=g[i]/(g[i]-g[j]);u=min(.97,max(.03,u));E[k]=len(P);P.append(lerp(P[i],P[j],u));N.append(nrm(lerp(N[i],N[j],u)))
        return E[k]
    for q,r in enumerate(t):
        s=[g[i]>0 for i in r];k=sum(s)
        if k in(0,3):T.append(tuple(r));S.append(q);continue
        i=s.index(True) if k==1 else s.index(False);a,b,c=r[i],r[(i+1)%3],r[(i+2)%3];x,y=cut(a,b),cut(a,c);T+=[(a,x,y),(x,b,c),(x,c,y)];S+=[q]*3
    return np.array(P),np.array(N),np.array(T),np.array(S)
def low(*a):return np.min(np.stack(a),0)
def unit(X):return X/(np.linalg.norm(X,axis=1)[:,None]+1e-9)
def smoothstep(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def folds(P,N,at,axis,size,amp,pitch,inner=None):
    "leather gathers in rings where a joint bends, deepest on the inside of the bend"
    d=P-at;r=np.linalg.norm(d,axis=1);s=d@axis;w=np.exp(-(r/size)**2)
    if inner is not None:w=w*(.35+.65*smoothstep(-.3,.6,(d@inner)/(r+1e-6)))
    wob=np.sin(P[:,0]*61+P[:,1]*37)*.9+np.sin(P[:,2]*53-P[:,1]*29)*.7;return P+N*(amp*w*(np.sin(2*pi*s/pitch+wob)-.35))[:,None]
def glove(c,grip,ax,wrist,q,lay='FK'):
    "a hand closed round a bar. grip: middle of the grip. ax: along the bar, away from the thumb. Every finger has its three bones"
    ax=nrm(ax);back=A(wrist)-A(grip);back=nrm(back-ax*np.dot(back,ax));up=nrm(np.cross(ax,back)) # seen along the bar
    if up[1]<0:up=-up
    fw=-back;g=A(grip);P=lambda a,u,f:g+ax*a+up*u+fw*f;ob=[];rg=.0185
    for a,L,r in((-.031,(.044,.027,.022),.0112),(-.0095,(.047,.030,.023),.0115),(.0120,(.044,.028,.022),.0111),(.0325,(.035,.021,.019),.0100)):
        R=rg+r*.92;t=math.radians(112);pts=[]
        kn=P(a*.92,R*math.sin(t)+.004,R*math.cos(t)-.004);pts=[kn]
        for l in L:t-=l/R;pts.append(P(a+.0015*(len(pts)),R*math.sin(t),R*math.cos(t)))
        rr=[r*1.10,r*1.03,r*.98,r*.90];ob.append(limb(c,pts,[(x,x) for x in rr],ref=tuple(ax),n=12,sub=5))
    w=A(wrist);k=P(.0005,.036,-.012)
    # palm: broad at the knuckles, narrower at the wrist, with the heel of the hand resting behind the bar
    ob.append(limb(c,[w,lerp(w,k,.30),lerp(w,k,.68)+up*.004,k],[(.029,.024),(.036,.024),(.043,.021),(.0445,.0155)],ref=tuple(up),n=18,sub=4,e=2.6))
    ob.append(limb(c,[P(-.026,.010,-.046),P(-.041,.004,-.026)],[(.0185,.0165),(.0145,.0145)],ref=tuple(ax),n=12,sub=3)) # ball of the thumb
    ob.append(limb(c,[P(-.041,.004,-.028),P(-.049,-.016,-.012),P(-.043,-.030,.010),P(-.032,-.0325,.022)],[(.0140,.0140),(.0122,.0122),(.0116,.0112),(.0098,.0095)],ref=tuple(ax),n=12,sub=5))
    kn=[P(a*.92,.042,-.004) for a in(-.031,-.0095,.012,.0325)]
    kn=[k+up*.004 for k in kn];col=[('plate',lambda P_:.0115-np.min([np.linalg.norm(P_-x,axis=1) for x in kn],0))]
    fuse(c,ob,.0030,3,3000,None,'gloved',lay,col,60);return P
def helmet(c,ct,tilt=0,lay='RH'):
    "a full-face helmet: shell, chin bar, eye port with a shield on side pivots, vents, a small lip at the back"
    ct=A(ct);R=rot((math.radians(tilt),0,0));RT=A(R)
    def r(az,el):
        # az 0 is forward. The shell is longer than it is wide, fuller at the back, and the chin bar comes forward low down
        ca,sa,ce,se=math.cos(az),math.sin(az),math.cos(el),math.sin(el);d=A(sa*ce,se,ca*ce);a,b,l=.1235,.136,.152 if ca<0 else .149
        k=(abs(d[0]/a)**2.25+abs(d[1]/b)**2.15+abs(d[2]/l)**2.2)**(-1/2.2);f=smoothstep(.15,.95,ca);lo=math.exp(-((math.degrees(el)+40)/17)**2);k*=1+.155*f*lo;k*=1-.035*math.exp(-((math.degrees(el)-6)/14)**2)*f;return k,d
    def P(az,el,lift=0):k,d=r(az,el);return tuple(ct+RT@(d*(k+lift)))
    na,ne=48,26;E0=math.radians(-58);els=[lerp(E0,pi/2-.02,j/ne) for j in range(ne+1)];az=[2*pi*i/na for i in range(na)]
    port=lambda a,e:abs((a+pi)%(2*pi)-pi)<math.radians(80) and math.radians(-17)<e<math.radians(27)
    v=[P(a,e) for e in els for a in az]+[P(0,pi/2)];F={}
    for j in range(ne):
        for i in range(na):
            a=(i+.5)/na*2*pi;e=(els[j]+els[j+1])/2;w=(a+pi)%(2*pi)-pi;m='shell'
            if port(a,e):m='black'
            elif abs(math.degrees(w))<9 and e>.4 or abs(abs(math.degrees(w))-180)<9:m='stripe'
            elif 9<abs(math.degrees(w))<14 and e>.4:m='black'
            elif math.degrees(e)<-46:m='black'
            elif 96<abs(math.degrees(w))<150 and -.55<e<-.02:m='stripe' if (math.degrees(e)+abs(math.degrees(w))*.35)%16<8 else 'shell'
            F.setdefault(m,[]).append((j*na+i,j*na+(i+1)%na,(j+1)*na+(i+1)%na,(j+1)*na+i))
    for i in range(na):F.setdefault('stripe' if i in(0,1,na-1,na-2) else 'shell',[]).append((ne*na+i,ne*na+(i+1)%na,(ne+1)*na))
    for m,f in F.items():
        used=sorted({i for q in f for i in q});ix={a:b for b,a in enumerate(used)};c.add([v[i] for i in used],[tuple(ix[i] for i in q) for q in f],m,lay=lay,sharp=60)['skin']=2
    # the opening for the neck is closed with padding, not left as a hole
    ring=[P(a,E0) for a in az];c.add(ring+[tuple(np.mean(ring,0)+RT@A(0,.03,0))],[((i+1)%na,i,na) for i in range(na)],'black',lay=lay)
    c.tube([P(a,E0,.001) for a in az]+[P(0,E0,.001)],.0055,'black',7,n=1,smooth=False,lay=lay)
    # shield: one curved pane, thick enough to see its edge
    A0,E1,E2=78,-15,25;U=28;V_=9;vs=[]
    for lift in(.0065,.0015):
        for j in range(V_+1):
            for i in range(U+1):
                u=i/U*2-1;e=lerp(E1,E2,j/V_);e=lerp(e,4,smoothstep(.72,1,abs(u))*.62);vs.append(P(math.radians(u*A0),math.radians(e),lift))
    n=(U+1)*(V_+1);f=[(j*(U+1)+i,j*(U+1)+i+1,(j+1)*(U+1)+i+1,(j+1)*(U+1)+i) for j in range(V_) for i in range(U)];g=[tuple(x+n for x in reversed(q)) for q in f]
    rim=[i for i in range(U+1)]+[j*(U+1)+U for j in range(1,V_+1)]+[V_*(U+1)+i for i in range(U-1,-1,-1)]+[j*(U+1) for j in range(V_-1,0,-1)];g+=[(rim[k],rim[k]+n,rim[(k+1)%len(rim)]+n,rim[(k+1)%len(rim)]) for k in range(len(rim))]
    c.add(vs,f,'glass',lay='RV',sharp=60);c.add(vs,g,'black',lay=lay)
    edge=[];
    for q in rim+[rim[0]]:edge.append(vs[q])
    c.tube(edge,.0030,'black',6,n=1,smooth=False,lay=lay)
    for q in(1,-1):
        p=A(P(math.radians(q*80),math.radians(4)));d=nrm(p-ct);c.rev([(.021,-.004),(.021,.007),(.015,.011),(.0005,.012)],p,d,'gunl',18,lay=lay);c.rev([(.006,.010),(.0005,.014)],p,d,'steel',8,lay=lay)
    def slot(a,e,w,h,m='black'):
        p=A(P(math.radians(a),math.radians(e),.001));d=nrm(p-ct);t=nrm(np.cross((0,1,0),d));b=np.cross(d,t);c.add([tuple(p+t*x*w/2+b*y*h/2+d*z) for z in(.003,-.006) for x,y in((-1,-.6),(1,-1),(1,1),(-1,.6))],[(0,1,2,3),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],m,lay=lay,sharp=20)
    for x in(-13,0,13):slot(x,-37,.026,.011)
    for x in(-24,24):slot(x,48,.032,.011)
    # rear lip
    R_=[]
    for i in range(13):
        a=math.radians(180+lerp(-52,52,i/12));k=1-abs(i-6)/6;h=.020*math.sqrt(max(0,k))+.002;R_.append([P(a,math.radians(24),-.004),P(a,math.radians(21),h),P(a,math.radians(17),h),P(a,math.radians(13),-.004)])
    c.loft(R_,'shell',lay=lay,sharp=30)
def build(c,J,seat_y,grip,gax,foot_dir,peg):
    "J: from pose(). seat_y: top of the saddle. The left side is made, and the right is its mirror"
    mir=lambda p:A(-p[0],p[1],p[2]);S=[(1,lambda p:A(p)),(-1,mir)];up=J['spine'];pel,ch=J['pelvis'],J['chest'];fwd=nrm(A(0,-up[2],up[1]))
    bow=lambda t:pel+up*SEG['trunk']*t-fwd*.018*math.sin(min(1,max(0,t))*pi) # a rider's back is slightly rounded
    # ---- trousers: seat, hips, thighs, knees, calves
    ob=[limb(c,[bow(-.10),bow(.06),bow(.20),bow(.36)],[(.150,.112),(.172,.128),(.166,.120),(.150,.108)],ref=tuple(fwd),n=26,e=2.3)]
    for q,m in S:
        h,k,a=m(J['hip']),m(J['knee']),m(J['ankle']);bend=nrm(k-(h+a)/2) # the front of the knee
        ob.append(limb(c,[h-nrm(k-h)*.03,lerp(h,k,.18),lerp(h,k,.45),lerp(h,k,.75),lerp(h,k,.97)],[(.090,.098),(.090,.096),(.081,.085),(.068,.070),(.060,.060)],ref=tuple(bend),n=22,off=[(0,0),(.006,q*.004),(.010,q*.004),(.007,0),(.002,0)]))
        ob.append(limb(c,[k+nrm(h-k)*.004,lerp(k,a,.12),lerp(k,a,.30),lerp(k,a,.55),lerp(k,a,.80),lerp(k,a,1.0)],[(.059,.061),(.057,.060),(.059,.063),(.052,.055),(.043,.045),(.040,.043)],ref=tuple(bend),n=22,off=[(.004,0),(.0,0),(-.013,q*.002),(-.010,0),(-.003,0),(0,0)]))
        g=pel+A(q*.078,-.018,0)-fwd*.052;ob.append(limb(c,[g-A(0,.012,0),g+A(0,.030,0)],[(.082,.076),(.074,.070)],n=18,sub=3))
    kn=[m(J['knee']) for _,m in S];hp=[m(J['hip']) for _,m in S];an=[m(J['ankle']) for _,m in S]
    def shp(P,N):
        for q in(0,1):
            b=nrm(kn[q]-(hp[q]+an[q])/2);P=folds(P,N,kn[q]-b*.030,nrm(an[q]-kn[q]),.075,.0050,.026,-b);P=folds(P,N,hp[q]+fwd*.075+up*.035,nrm(kn[q]-hp[q]+up*.6),.075,.0052,.030);P=folds(P,N,lerp(kn[q],an[q],.72),nrm(an[q]-kn[q]),.060,.0036,.030)
        lo=P[:,1]<seat_y+.002;in_=lo&(P[:,2]<J['hip'][2]+.20)&(np.abs(P[:,0])<.17);P[in_,1]=seat_y+.002-(seat_y+.002-P[in_,1])*.12;return P
    def side(P,L):q=(P[:,0]<=0).astype(int);return np.array(L)[q]
    def knee(P):
        K,h,a=side(P,kn),side(P,hp),side(P,an);b=unit(K-(h+a)/2);d=P-K;s=np.sum(d*unit(a-K),1);return low((np.sum(unit(d)*b,1)-.30)*.06,s+.085,.095-s,.13-np.linalg.norm(d,axis=1))
    def tst(w):
        def f(P):
            K,h=side(P,kn),side(P,hp);u=unit(K-h);t=np.sum((P-h)*u,1);r=P-h-u*t[:,None];o=np.where(P[:,0]>0,1,-1)[:,None]*A(1,0,0)+A(0,.18,0);o=o-u*np.sum(o*u,1)[:,None];o=unit(o);x=np.sum(r*np.cross(u,o),1);return low(w-np.abs(x),np.sum(r*o,1),t-.055,.80*SEG['thigh']-t)
        return f
    tcol=[('suitg',knee),('bone',tst(.0225)),('stripe',tst(.0145))]
    fuse(c,ob,.0068,7,8000,shp,'leatherb','RB',tcol)
    # knee armour: a cup that follows the knee, with a rib
    for q,m in S:
        k=m(J['knee']);b=nrm(k-(m(J['hip'])+m(J['ankle']))/2);ax=nrm(m(J['ankle'])-m(J['hip']));sd=np.cross(ax,b);R_=[]
        for i in range(9):
            t=i/8*2-1;w=.046*math.sqrt(1-(abs(t)*.80)**2.4);R_.append([tuple(k+ax*t*.070+b*(.064+.012*math.cos(t*1.3)-.030*(x/.05)**2*1.2+(.004 if abs(x)<.3*w else 0))+sd*x) for x in np.linspace(-w,w,9)]+[tuple(k+ax*t*.068+b*(.048-.028*(x/.05)**2*1.2)+sd*x) for x in np.linspace(w,-w,9)])
        o=c.loft(R_,'plate',lay='RB',sharp=38);bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(o.data);bm.free()
    # ---- jacket: chest, back, shoulders, arms to the wrist
    ob=[limb(c,[bow(.10),bow(.24),bow(.42),bow(.62),bow(.80),bow(.93),bow(1.02)],[(.180,.136),(.170,.128),(.166,.124),(.180,.134),(.190,.136),(.172,.118),(.120,.086)],ref=tuple(fwd),n=30,e=2.35,off=[(0,0),(0,0),(.002,0),(.008,0),(.012,0),(.006,0),(.002,0)])]
    nk=J['neck'];ob.append(limb(c,[ch-up*.03,nk],[(.082,.076),(.066,.066)],ref=(0,0,1),n=20,sub=3))
    for q,m in S:
        s,e,w=m(J['shoulder']),m(J['elbow']),m(J['wrist']);f=nrm((s+w)/2-e);u1=nrm(e-s)
        ob.append(limb(c,[nk+A(q*.030,-.012,-.010),lerp(nk,s,.58)+A(0,.010,-.006),s+A(-q*.006,.012,0)],[(.046,.052),(.054,.056),(.062,.062)],ref=(0,1,0),n=18,sub=4)) # trapezius down to the shoulder
        ob.append(limb(c,[s-u1*.012+A(-q*.012,0,0),lerp(s,e,.16),lerp(s,e,.42),lerp(s,e,.72),lerp(s,e,.98)],[(.066,.068),(.069,.070),(.060,.062),(.053,.054),(.049,.050)],ref=tuple(f),n=20,off=[(0,0),(0,q*.004),(.006,0),(.004,0),(0,0)]))
        ob.append(limb(c,[e+nrm(s-e)*.003,lerp(e,w,.14),lerp(e,w,.36),lerp(e,w,.68),lerp(e,w,.93)],[(.049,.050),(.052,.052),(.050,.049),(.042,.041),(.0385,.0375)],ref=tuple(f),n=20))
        # chest muscle and shoulder blade under the leather
        ob.append(limb(c,[bow(.76)+A(q*.060,0,0)+fwd*.082,bow(.80)+A(q*.118,0,0)+fwd*.070],[(.055,.044),(.048,.040)],n=14,sub=3));ob.append(limb(c,[bow(.66)+A(q*.085,0,0)-fwd*.078,bow(.86)+A(q*.095,0,0)-fwd*.070],[(.055,.040),(.052,.040)],n=14,sub=3))
    sh=[m(J['shoulder']) for _,m in S];el=[m(J['elbow']) for _,m in S];wr=[m(J['wrist']) for _,m in S]
    def shj(P,N):
        for q in(0,1):
            f=nrm((sh[q]+wr[q])/2-el[q]);P=folds(P,N,el[q]+f*.026,nrm(wr[q]-sh[q]),.066,.0050,.022,f);P=folds(P,N,lerp(el[q],wr[q],.80),nrm(wr[q]-el[q]),.050,.0034,.021);P=folds(P,N,sh[q]+A((-1 if q==0 else 1)*.030,-.045,0)+fwd*.035,nrm(el[q]-sh[q]),.058,.0044,.026)
        P=folds(P,N,bow(.36)+fwd*.09,up,.105,.0036,.041);return folds(P,N,bow(.30)-fwd*.09,up,.090,.0022,.047)
    def dseg(P,a,b):t=np.clip(np.sum((P-a)*(b-a),1)/np.sum((b-a)**2,1),0,1);return np.linalg.norm(P-a-(b-a)*t[:,None],axis=1),t
    def onarm(P):return low(.086-np.minimum(dseg(P,side(P,sh),side(P,el))[0],dseg(P,side(P,el),side(P,wr))[0]),np.abs(P[:,0])-.125)
    def ast(w):
        def f(P):
            S,E,W=side(P,sh),side(P,el),side(P,wr);d1,t1=dseg(P,S,E);d2,t2=dseg(P,E,W);up_=(d1<d2)[:,None];a=np.where(up_,S,E);b=np.where(up_,E,W);u=unit(b-a);o=np.where(P[:,0]>0,1,-1)[:,None]*A(1,0,0)+A(0,.45,-.10);o=unit(o-u*np.sum(o*u,1)[:,None]);r=P-a;x=np.sum(r*np.cross(u,o),1);return low(w-np.abs(x),np.sum(r*o,1),np.where(up_[:,0],(t1-.30)*.3,(.78-t2)*.26),onarm(P))
        return f
    V_=lambda P:((P-pel)@up)/SEG['trunk'];fr=lambda P:(P-pel)@fwd
    band=lambda a,b:lambda P:low((V_(P)-a)*.5,(b-V_(P))*.5,fr(P)+.03,-onarm(P))
    jcol=[('suitg',lambda P:low((V_(P)-.50)*.5,(.97-V_(P))*.5,-fr(P)-.05,.135-np.abs(P[:,0]))),('bone',band(.685,.800)),('stripe',band(.705,.780)),('bone',ast(.0235)),('stripe',ast(.0155))]
    JP,JT=fuse(c,ob,.0066,6,10000,shj,'leatherb','RA',jcol)
    # shoulder and elbow cups
    for q,m in S:
        s,e,w=m(J['shoulder']),m(J['elbow']),m(J['wrist']);o_=nrm(A(q*1,.75,.05));a=nrm(e-s);a=nrm(a-o_*np.dot(a,o_));b=np.cross(o_,a)
        def cup(ct,o_,a,b,la,lb,R,mat):
            v=[];n,k=16,5
            for lift in(0,-.007):
                for j in range(k+1):
                    for i in range(n):t=2*pi*i/n;r=j/k;x,y=math.cos(t)*r,math.sin(t)*r;g=(abs(math.cos(t))**3+abs(math.sin(t))**3)**(-1/3);x*=g;y*=g;v.append(tuple(ct+a*x*la+b*y*lb+o_*(R*math.sqrt(max(0,1-.62*(x*x+y*y)))+lift+(.0035 if abs(y)<.30 and r<.9 else 0))))
            N=n*(k+1);f=[]
            for h in(0,N):
                for j in range(k):
                    for i in range(n):w_=(h+j*n+i,h+j*n+(i+1)%n,h+(j+1)*n+(i+1)%n,h+(j+1)*n+i);f.append(w_ if h==0 else w_[::-1])
            f+=[(k*n+i,k*n+(i+1)%n,N+k*n+(i+1)%n,N+k*n+i) for i in range(n)];ob=c.add(v,f,mat,lay='RA',sharp=40);bm=bmesh.new();bm.from_mesh(ob.data);bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=1e-5);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(ob.data);bm.free()
        cup(s+A(-q*.004,.004,0),o_,a,b,.062,.056,.078,'plate')
        f=nrm(e-(s+w)/2);x=nrm(w-s);cup(e,f,x,np.cross(f,x),.052,.036,.058,'plate')
        # cuff, a strap round the arm above it
        for t,r,mt in((.905,.0425,'black'),(.60,.0480,'black')):p=lerp(e,w,t);d=nrm(w-e);c.rev([(r-.004,-.013),(r,-.010),(r,.010),(r-.004,.013)],p,d,mt,22,lay='RA',ends=False)
    # collar, zip, belt
    c.rev([(.074,-.026),(.077,-.010),(.0735,.020),(.0700,.024),(.0660,.018)],nk+A(0,-.002,.002),nrm(up+A(0,.8,0)),'black',26,lay='RA',ends=False)
    T=None
    T=BVHTree.FromPolygons([tuple(p) for p in JP],[tuple(int(x) for x in q) for q in JT])
    def onto(p,d,lift):h=T.ray_cast(V(tuple(p)),V(tuple(d)));return A(h[0])+A(h[1])*lift*(1 if h[1].dot(V(tuple(d)))<0 else -1) if h[0] else None
    L=[onto(bow(t)+A(.050*(1-t)*1.0-.004,0,0)+fwd*.6,-fwd,.0025) for t in np.linspace(.16,.98,22)];L=[p for p in L if p is not None];c.tube(L,.0042,'steel',6,n=1,smooth=False,lay='RA')
    for sx in(-1,1):
        L=[onto(bow(t)+A(.050*(1-t)-.004+sx*.0115,0,0)+fwd*.6,-fwd,.0015) for t in np.linspace(.16,.98,22)];c.tube([p for p in L if p is not None],.0024,'black',5,n=1,smooth=False,lay='RA')
    for q in(1,-1):
        L=[onto(bow(.36)+A(q*(.085+.055*t),0,0)-up*.055*t+fwd*.6,-fwd,.0025) for t in np.linspace(0,1,7)];c.tube([p for p in L if p is not None],.0030,'steel',5,n=1,smooth=False,lay='RA')
    # spine guard: five plates down the back
    for i in range(6):
        t=.44+i*.092;p=onto(bow(t)-fwd*.6,fwd,.006)
        if p is not None:w=.040+.006*math.sin(i/5*pi);R=M((A(1,0,0),up,-fwd)).transposed() if 0 else None;c.loft([[tuple(p+A(x,0,0)+up*y-fwd*z) for x,y,z in((-w,.018*k,-.004),(-w*.7,.021*k,.008),(w*.7,.021*k,.008),(w,.018*k,-.004))] for k in(-1,-.6,.6,1)],'plate',lay='RA',cap=True,sharp=25)
    # ---- boots: a shaft over the trousers, an ankle, a foot with a heel and a sole
    fd=nrm(A(foot_dir))
    for q,m in S:
        k,a=m(J['knee']),m(J['ankle']);d=A(fd[0]*q,fd[1],fd[2]);dn=A(0,-1,0);dn=nrm(dn-d*np.dot(dn,d));sd=np.cross(d,dn);ob=[]
        FL=SEG['foot'];sole=.074;P=lambda f,u,s=0:a+d*f+dn*u+sd*s
        ob.append(limb(c,[lerp(k,a,.40),lerp(k,a,.60),lerp(k,a,.82),a+dn*.004],[(.0600,.0640),(.0560,.0600),(.0475,.0500),(.0450,.0500)],ref=tuple(d),n=20,off=[(-.012,0),(-.009,0),(-.002,0),(0,0)]))
        ob.append(limb(c,[P(-.050,.034),P(-.020,.030),P(.030,.026),P(.085,.036),P(.140,.044),P(.178,.047)],[(.034,.036),(.040,.043),(.042,.046),(.0455,.036),(.0465,.0285),(.036,.0235)],ref=tuple(-dn),n=20,e=2.4))
        def sb(P_,N,a=a,d=d,dn=dn,k=k):
            P_=folds(P_,N,a+d*.030-dn*.012,nrm(d-dn),.050,.0042,.020);P_=folds(P_,N,a+d*.120,d,.040,.0030,.016);u=(P_-a)@dn;h=u>sole-.012;P_[h]-=np.outer(u[h]-(sole-.012),dn);return P_
        fuse(c,ob,.0056,5,3200,sb,'boot','RB')
        out=[(-.080,.026),(-.086,.0),(-.080,-.026),(-.040,-.034),(.030,-.034),(.090,-.046),(.140,-.047),(.178,-.036),(.196,-.008),(.192,.018),(.165,.040),(.110,.046),(.040,.036),(-.040,.035)];out=[tuple(p) for p in spline(out,3,True)]
        ring=lambda u,g=1:[tuple(P(.055+(f-.055)*g,u,s*g*(-1 if q>0 else 1))) for f,s in out]
        o=c.loft([ring(sole-.016,.97),ring(sole-.012,1.02),ring(sole+.006,1.02),ring(sole+.009,.98)],'rubber',lay='RB',sharp=40)
        hl=[p for p in out if p[0]<-.020];hl=[(-.082,.028),(-.088,0),(-.082,-.028),(-.022,-.034),(-.018,.0),(-.022,.034)];o=c.loft([[tuple(P(f,u,s)) for f,s in hl] for u in(sole+.004,sole+.026)],'rubber',lay='RB',sharp=30)
        for x in c.ob[-2:]:bm=bmesh.new();bm.from_mesh(x.data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(x.data);bm.free()
        # shin plate and two buckled straps
        sh_=nrm(k-(m(J['hip'])+a)/2);R_=[]
        for i in range(7):
            t=lerp(.42,.86,i/6);p=lerp(k,a,t);r=lerp(.064,.052,i/6);w=lerp(.95,.72,i/6);R_.append([tuple(p+(sh_*math.cos(g)+np.cross(nrm(a-k),sh_)*math.sin(g))*(r+h)+sh_*lerp(-.008,.0,i/6)) for h,G in((.007,np.linspace(-w,w,9)),(-.004,np.linspace(w,-w,9))) for g in G])
        o=c.loft(R_,'plate',lay='RB',sharp=35);bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(o.data);bm.free()
        for t,r in((.50,.0665),(.72,.0590)):p=lerp(k,a,t)-sh_*.008;c.rev([(r-.004,-.011),(r,-.008),(r,.008),(r-.004,.011)],p,nrm(a-k),'black',24,lay='RB',ends=False);c.box(.012,.022,.026,tuple(p+A(q*1,0,0)*(r+.001)),(0,0,0),'steel',lay='RB',bev=.003)
    # ---- hands, neck, head
    P=glove(c,grip,gax,J['wrist'],1);n0=len(c.ob)
    glove(c,mir(grip),mir(gax),mir(J['wrist']),-1)
    for q,m in S:e,w=m(J['elbow']),m(J['wrist']);d=nrm(w-e);c.rev([(.0340,-.030),(.0405,-.026),(.0375,.012),(.0330,.018)],w-d*.012,d,'gloved',22,lay='FK',ends=False)
    o=limb(c,[nk-A(0,.02,.002),lerp(nk,J['head'],.62)],[(.0585,.0600),(.0560,.0600)],n=20,sub=3);fuse(c,[o],.005,3,700,None,'neck','RA')
    helmet(c,J['head'],4)
    # how much each point of the jacket follows the upper arm and the forearm. The rest follows the chest
    s,e,w=A(J['shoulder']),A(J['elbow']),A(J['wrist']);ua,fa=nrm(e-s),nrm(w-e)
    def weigh(p):
        P=p.copy();P[:,0]=np.abs(P[:,0]);nn=nrm(ua*.6+A(.9,0,0));d=(P-s)@nn
        def dist(a,b):t=np.clip(((P-a)@(b-a))/np.dot(b-a,b-a),0,1);return np.linalg.norm(P-a-t[:,None]*(b-a),axis=1)
        near=1-smoothstep(.078,.112,np.minimum(dist(s,e),dist(e,w)));arm=smoothstep(-.028,.052,d)*near;f=smoothstep(-.034,.034,(P-e)@nrm(ua+fa))*smoothstep(.02,.10,(P-s)@ua);return np.column_stack([arm*(1-f),arm*f])
    c.weigh=dict(RA=weigh);c.rig=dict(hip=[0,round(float(pel[1]),4),round(float(pel[2]),4)],shoulder=[round(float(x),4) for x in s],elbow=[round(float(x),4) for x in e],wrist=[round(float(x),4) for x in w],head=[round(float(x),4) for x in J['neck']+A(0,.03,0)])
