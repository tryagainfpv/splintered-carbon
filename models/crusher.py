from kit import *
c=Car('crusher',W=1.10,R=.52,fa=1.98,ra=-1.82,tr=.88,trr=.90,roof=2.42,zF=2.98,zR=-2.90,sill=.6)
tp=lambda y,z:max(0,(y-1.5)*.10)
# cab, then the bonnet as a separate, narrower box between round-topped wings
k=c.slab([(-.62,.72),(-.62,2.30),(-.50,2.40),(.42,2.42),(.56,2.34),(1.02,1.60),(1.02,.72)],1.0,bev=.045,seg=3,taper=tp)
h=c.slab([(.95,.92),(.95,1.62),(2.60,1.44),(2.82,1.36),(2.86,.86),(2.80,.80)],.70,bev=.05,seg=3,taper=lambda y,z:max(0,(y-1.0)*.16)+max(0,(z-1.0)*.05))
for q in(1,-1):
    Rr=[]
    for i in range(15):
        a=lerp(-22,196,i/14);t=math.radians(a);R0=.66;z,y=1.98+math.cos(t)*R0,.52+math.sin(t)*R0
        if a>150:z=min(z,1.36)
        Rr.append([(q*x,y+math.sin(t)*u,z+math.cos(t)*u) for x,u in((.60,.09),(.98,.075),(1.09,.03),(1.10,-.05),(1.06,-.05),(1.04,.0),(.60,.0))])
    c.loft(Rr if q>0 else Rr[::-1],'paint',lay='B',sharp=24)
    c.box(.42,.42,.66,(q*.80,.98,2.46),mat='paint',lay='B',bev=.05,seg=2)
c.box(1.30,.50,1.5,(0,.86,1.95),mat='inner',bev=0)
# deck: side lockers, a flat bed, hazard stripes on the arches
for q in(1,-1):
    b=c.slab([(-.70,.74),(-.70,1.66),(-1.18,1.66),(-1.36,1.40),(-2.70,1.36),(-2.82,1.26),(-2.82,.74)],1.09 if q>0 else -.62,x0=.62 if q>0 else -1.09,bev=.03);c.cut(b,c.cyl(.66,1.4,(q*1.2,.52,-1.82),(1,0,0),'x',28,bev=0));
    if q>0:bl=b
    v=[(q*x,.52+math.sin(t)*.655,-1.82+math.cos(t)*.655) for x in(.60,1.05) for t in np.linspace(-.2,pi+.2,18)];c.add(v,[(j,j+1,19+j-1+0,18+j) if 0 else (j,j+1,18+j+1,18+j) for j in range(17)]+[tuple(range(18))],'inner')
    N=16
    for i in range(N):
        a0,a1=(math.radians(lerp(2,178,(i+u)/N)) for u in(0,1));c.add([(q*1.094,.52+math.sin(a)*r,-1.82+math.cos(a)*r) for a,r in((a0,.68),(a1+.0,.68),(a1+.10,.80),(a0+.10,.80))],[(0,1,2,3) if q<0 else (3,2,1,0)],'black' if i%2 else 'hazard')
        a0,a1=(math.radians(lerp(-4,172,(i+u)/N)) for u in(0,1));c.add([(q*(1.104 if 1 else 1),.52+math.sin(a)*r,1.98+math.cos(a)*r) for a,r in((a0,.615),(a1,.615),(a1+.06,.70),(a0+.06,.70))],[(0,1,2,3) if q<0 else (3,2,1,0)],'black' if i%2 else 'hazard')
c.box(1.30,.05,2.1,(0,1.18,-1.76),mat='rust');c.box(1.30,.44,.05,(0,1.40,-.72),mat='dark')
for i in range(7):c.box(1.24,.012,.04,(0,1.21,-.95-i*.27),mat='dark',bev=0)
c.tube([(1.02,1.68,-.80),(1.02,1.74,-1.2),(1.02,1.50,-1.42),(1.02,1.47,-2.66)],.022,'dark',8,True,n=4)
for z in(-1.7,-2.2,-2.66):c.cyl(.016,.12,(1.02,1.42,z),(0,1,0),'dark',7,m=True)
c.line(bl,[(-.76,.82),(-.76,1.56),(-1.10,1.56),(-1.10,.82),(-.76,.82)],w=.016);c.box(.03,.05,.12,(1.10,1.24,-1.02),mat='dark',m=True)
# windows
c.patch(k,rnd([(-.82,1.68),(.82,1.68),(.76,2.24),(-.76,2.24)],.05),'z',.006,m=True);c.patch(k,rnd([(.78,1.68),(-.36,1.66),(-.36,2.24),(.46,2.24)],.05),'x',.006,m=True);c.patch(k,rnd([(-.60,1.76),(.60,1.76),(.60,2.22),(-.60,2.22)],.05),'-z',.006)
c.box(.05,.68,.05,(0,1.96,.82),(-.56,0,0),'dark')
for i in range(6):t=(i+.5)/6;c.tube([(-.84+.05*t,1.68+.56*t,1.0-.35*t),(.84-.05*t,1.68+.56*t,1.0-.35*t)],.014,'dark',7,smooth=False)
for i in range(6):t=(i+.5)/6;y=1.67+.57*t;c.tube([(1.0-(y-1.5)*.10+.015,y,.74-.30*t),(1.0-(y-1.5)*.10+.015,y,-.34)],.012,'dark',7,True,smooth=False)
c.line(k,[(.86,1.62),(.86,.80),(-.44,.80),(-.44,2.30),(.44,2.30),(.86,1.62)],m=True,w=.016);c.box(.04,.05,.18,(1.01,1.50,-.30),mat='dark',m=True)
c.box(1.72,.05,.20,(0,2.36,.66),(.35,0,0),'dark')
c.box(.14,.40,.06,(1.24,1.94,.86),(0,.15,0),'dark',True,bev=.03,seg=2);c.box(.11,.36,.01,(1.235,1.94,.828),(0,.15,0),'glass',True,bev=0,lay='GL')
for y in(2.12,1.76):c.tube([(.97,y,.80),(1.22,y,.86)],.014,'dark',7,True,smooth=False)
# bonnet: dark lid, louvres, big grille with a mesh, bull bar, chained hooks
c.line(h,[(0,1.02),(0,2.78)],'y',.018)
for i in range(4):c.box(.02,.10,.055,(.665-.012*i,1.24-.012*i,1.20+i*.11),mat='black',m=True,bev=.004)
c.patch(h,rnd([(-.52,.90),(.52,.90),(.48,1.32),(-.48,1.32)],.05),'z',.012,'grille','T')
for i in range(6):c.box(.98-.01*i,.026,.03,(0,.94+i*.068,2.88),mat='steel',bev=.004)
c.cyl(.055,.03,(0,1.38,2.83),(0,.4,1),'steel',16)
c.lamp('head',(.80,1.05,2.80),(.05,0,1),'head',(.24,.17),'box',ring='dark',guard=True,depth=.06);c.lamp('turn',(.80,.90,2.80),(.05,0,1),'amber',(.24,.06),'box',ring='dark');c.lamp('turn',(1.09,1.20,1.98+.2),(1,.3,.2),'amber',(.10,.05),'box',depth=.03)
c.box(2.14,.30,.24,(0,.66,2.98),mat='rust',bev=.03)
for q in(1,-1):
    for i in range(5):c.add([(q*(.62+i*.085+d),y,3.103) for d,y in((0,.53),(.045,.53),(.10,.79),(.055,.79))],[(0,1,2,3) if q>0 else (3,2,1,0)],'hazard' if i%2 else 'black')
for x in(.56,):c.tube([(x,.76,3.08),(x,1.20,3.12),(x,1.44,3.02),(x,1.46,2.86)],.040,'dark',10,True)
for y in(.90,1.10,1.32):c.tube([(-.94,y,2.94),(-.84,y,3.12),(.84,y,3.12),(.94,y,2.94)],.030,'dark',9,n=3)
n=17
for i in range(n):
    t=i/(n-1);x=lerp(-.42,.42,t);y=.62-.20*math.sin(t*pi);c.tube([(x-.03,y,3.13),(x-.012,y+.018,3.13),(x+.012,y+.018,3.13),(x+.03,y,3.13),(x+.012,y-.018,3.13),(x-.012,y-.018,3.13),(x-.03,y,3.13)] if i%2==0 else [(x-.03,y,3.115),(x-.012,y,3.135),(x+.012,y,3.135),(x+.03,y,3.115),(x+.012,y,3.10),(x-.012,y,3.10),(x-.03,y,3.115)],.007,'dark',5,n=2)
for x in(.46,.84):c.tube([(x,.54,3.12),(x,.44,3.14),(x,.38,3.19),(x,.42,3.24)],[.020,.022,.018,.010],'steel',8,True)
# tank steps, stacks
c.cyl(.23,.86,(.98,.66,.18),(0,0,1),'dark',18,m=True,bev=.04);
for z in(-.10,.46):c.cyl(.236,.05,(.98,.66,z),(0,0,1),'steel',18,m=True)
c.box(.24,.04,.62,(1.06,.90,.18),mat='steel',m=True);c.box(.20,.04,.40,(1.06,.40,.18),mat='steel',m=True)
c.tube([(.92,1.0,-.66),(1.0,1.05,-.67),(1.02,1.4,-.67),(1.02,2.1,-.67)],.055,'dark',12,True);c.rev([(.082,-.42),(.085,.42)],(1.02,1.80,-.67),(0,1,0),'steel',16,True)
for i in range(7):
    for q in(-.6,.6,1.6):c.cyl(.014,.006,(1.02+math.cos(q)*.086,1.50+i*.10,-.67-math.sin(q)*.086),(math.cos(q),0,-math.sin(q)),'black',6,bev=0,m=True)
c.pipe([(1.02,2.1,-.67),(1.02,2.52,-.67),(1.02,2.70,-.685),(1.02,2.86,-.76)],.056,'steel',True)
# the crane: an A-frame, a boom that rises to the back, winches, cable and hook
for x in(.36,):c.tube([(x,1.20,-1.86),(x*.72,1.90,-1.36)],.055,'paint',4,True,smooth=False,lay='B')
P0,P1=A(0,1.62,-1.02),A(0,3.02,-2.72);d=nrm(P1-P0);L=np.linalg.norm(P1-P0);an=math.asin(d[1]);md=(P0+P1)/2
c.box(.30,.34,L,tuple(md),(an,0,0),'paint',lay='B',bev=.02);c.box(.21,.24,.52,tuple(P1+d*.10),(an,0,0),'gunl',bev=.02)
for i in range(6):
    p=P0+d*L*(.16+i*.15)
    for q in(1,-1):c.prism([(-.075,-.10),(.075,-.10),(0,.10)],.006,(q*.153,p[1],p[2]),(an,0,0),'dark',bev=0)
for q in(1,-1):c.tube([(q*.24,1.30,-1.95),tuple(P0+d*L*.52+A(q*.13,-.12,0))],.045,'dark',10,smooth=False);c.tube([tuple(lerp(A(q*.24,1.30,-1.95),P0+d*L*.52+A(q*.13,-.12,0),.45)),tuple(P0+d*L*.52+A(q*.13,-.12,0))],.028,'chrome',9,smooth=False)
hd=P1+d*.40
for q in(1,-1):c.prism([(-.16,-.14),(.16,-.14),(.20,.06),(.0,.20),(-.18,.10)],.03,(q*.09,hd[1],hd[2]),mat='dark')
c.rev([(.13,-.05),(.10,-.02),(.10,.02),(.13,.05)],tuple(hd),(1,0,0),'steel',18)
for q in(1,-1):c.rev([(.16,-.12),(.16,-.10),(.10,-.095),(.10,.095),(.16,.10),(.16,.12)],(q*.20,1.40,-1.14),(1,0,0),'steel',16);c.tube([(q*.20,1.50,-1.14),(q*.06,1.95,-1.10),(q*.03,hd[1]+.13,hd[2]+.02)],.010,'black',5,smooth=False)
hk=hd+A(0,-.62,-.11);c.tube([tuple(hd+A(0,0,-.12)),tuple(hk+A(0,.16,0))],.010,'black',5,smooth=False);c.box(.12,.20,.14,tuple(hk+A(0,.07,0)),mat='hazard',bev=.03,seg=2);c.cyl(.055,.13,tuple(hk+A(0,.08,0)),(1,0,0),'dark',14)
c.tube([tuple(hk+A(0,-.03,0)),tuple(hk+A(0,-.13,0)),tuple(hk+A(0,-.22,-.05)),tuple(hk+A(0,-.31,.0)),tuple(hk+A(0,-.27,.09)),tuple(hk+A(0,-.18,.10))],[.022,.026,.034,.036,.026,.008],'steel',10)
c.hook=[round(float(v),3) for v in hk+A(0,-.24,0)];c.info['hook']=c.hook
# twin guns on posts behind the cab, firing over the roof
for q in(1,):c.box(.10,.86,.10,(.52,2.02,-.90),mat='dark',m=True);c.box(.20,.05,.34,(.52,2.46,-.86),mat='gun',m=True)
c.mg((.52,2.56,-.92),.66,1.12)
# roof: light bar, marker lamps, work lamps
c.box(1.16,.05,.26,(0,2.44,.02),mat='dark');
for x,mt in((.42,'redl'),(.16,'amber'),(-.16,'amber'),(-.42,'redl')):
    c.box(.235,.12,.20,(x,2.525,.02),mat=mt,bev=.03,seg=2);c.info['lamps'].append(['beacon',x,2.55,.02,0,1,0])
c.lamp('fog',(.70,2.47,.36),(0,-.05,1),'head',(.18,.10),'box',ring='dark',depth=.09)
for x in(-.44,-.22,0,.22,.44):c.lamp('beacon',(x,2.445,.44),(0,.2,1),'amber',(.09,.035),'box',m=False,depth=.03)
# back
c.box(2.16,.32,.24,(0,.72,-2.90),mat='rust',bev=.03)
for q in(1,-1):
    for i in range(6):c.add([(q*(.50+i*.085+d),y,-3.023) for d,y in((0,.58),(.045,.58),(.10,.86),(.055,.86))],[(3,2,1,0) if q>0 else (0,1,2,3)],'hazard' if i%2 else 'black')
c.lamp('tail',(.84,1.08,-2.83),(0,0,-1),'tail',(.17,.20),'box',ring='dark',guard=True);c.lamp('turn',(.84,.92,-2.83),(0,0,-1),'amber',(.17,.06),'box',ring='dark');c.lamp('fog',(.80,1.86,-.72),(.25,-.05,-1),'head',(.16,.10),'box',ring='dark',depth=.08)
c.box(1.24,.30,.05,(0,1.04,-2.80),mat='paint',lay='B')
for x in(-.5,0,.5):c.rev([(.055,-.016),(.072,0),(.055,.016),(.040,0),(.055,-.016)],(x,.58,-3.06),(1,0,0),'steel',12)
c.box(.42,.36,.02,(.86,.44,-2.56),mat='rubber',m=True)
c.antenna((.80,2.38,-.44),1.0,m=True)
c.text(k,'08',(.22,1.18),.44,mat='black')
c.wheel('WF',.52,.33,.28,'truck','mud','gunl',lug=20);c.wheel('WR',.52,.33,.28,'truck','mud','gunl',lug=20)
c.save('/home/claude/npz/crusher.npz')
