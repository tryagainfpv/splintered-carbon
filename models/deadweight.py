from kit import *
c=Car('deadweight',W=1.14,R=.53,fa=2.10,ra=-1.62,tr=.90,trr=.86,roof=3.0,zF=3.12,zR=-3.24,sill=.65)
c.extra=-1.10
# a long square bonnet that narrows forward, a split-screen cab with a sleeper box behind
h=c.slab([(1.02,1.0),(1.02,1.98),(2.84,1.80),(3.00,1.72),(3.02,.96),(2.94,.88)],.70,bev=.05,seg=3,taper=lambda y,z:max(0,(z-1.0)*.07)+max(0,(y-1.45)*.16))
k=c.slab([(-.16,.90),(-.16,2.56),(.50,2.56),(.62,2.48),(1.08,1.94),(1.08,.90)],1.02,bev=.05,seg=3,taper=lambda y,z:max(0,(y-1.9)*.12))
b=c.slab([(-1.10,.92),(-1.12,1.4),(-1.08,2.86),(-.94,2.98),(-.22,3.0),(-.02,2.86),(.06,2.56),(-.12,.92)],1.06,bev=.06,seg=3,taper=lambda y,z:max(0,(y-2.5)*.20))
# wings swept back into the steps
for q in(1,-1):
    Rr=[]
    for i in range(17):
        a=lerp(-16,176,i/16);t=math.radians(a);R0=.66;z,y=2.10+math.cos(t)*R0,.54+math.sin(t)*R0
        if a>120:z-=(a-120)/56*.16
        Rr.append([(q*x,y+math.sin(t)*u,z+math.cos(t)*u) for x,u in((.62,.11),(.98,.09),(1.11,.03),(1.13,-.05),(1.09,-.05),(1.07,.01),(.62,.01))])
    c.loft(Rr if q>0 else Rr[::-1],'paint',lay='B',sharp=24)
c.box(1.24,.60,1.7,(0,.92,2.05),mat='inner',bev=0)
# frame, tandem axles under quarter fenders, fifth wheel, drums
for x in(.42,):c.box(.10,.20,3.3,(x,.86,-1.66),mat='dark',m=True)
for z in(-1.3,-2.1,-2.9):c.box(.80,.12,.10,(0,.86,z),mat='dark')
for zc in(-1.62,-2.72):
    c.cyl(.09,1.5,(0,.53,zc),(1,0,0),'dark',12);c.ball(.20,(0,.53,zc),'dark')
for q in(1,-1):
    Rr=[]
    for z,y in((-.90,.62),(-.96,1.02),(-1.16,1.22),(-1.62,1.26),(-2.17,1.20),(-2.72,1.26),(-3.10,1.20),(-3.24,.98)):Rr.append([(q*x,y+dy,z) for x,dy in((.52,.0),(1.10,-.02),(1.13,-.07),(1.10,-.06),(.52,-.04))])
    c.loft(Rr if q>0 else Rr[::-1],'paint',lay='B',sharp=20)
c.cyl(.44,.07,(0,1.05,-1.86),(0,1,0),'steel',26);c.box(.20,.09,.56,(0,1.06,-2.10),mat='dark');c.box(.86,.03,.50,(0,.98,-1.30),mat='steel')
for i in range(6):c.box(.80,.012,.03,(0,1.0,-1.10-i*.08),mat='dark',bev=0)
for z in(-2.42,-2.92):
    c.cyl(.25,.88,(0,1.26,z),(1,0,0),'alu',22,bev=.02)
    for x in(-.40,-.14,.14,.40):c.rev([(.25,-.018),(.268,0),(.25,.018)],(x,1.26,z),(1,0,0),'steel',22,ends=False)
    c.cyl(.03,.012,(.447,1.40,z),(1,0,0),'dark',8,m=True)
for x in(-.26,.26):c.box(.05,.02,1.06,(x,1.525,-2.67),mat='dark',bev=0)
# glass and visor
c.patch(k,rnd([(.04,2.02),(.86,2.02),(.82,2.42),(.04,2.42)],.05),'z',.006,m=True);c.patch(k,rnd([(.84,1.94),(-.02,1.94),(-.02,2.42),(.56,2.42)],.05),'x',.006,m=True)
for i in range(5):t=(i+.5)/5;c.tube([(-.88+.03*t,2.02+.40*t,1.05-.36*t),(0,2.03+.40*t,1.06-.36*t),(.88-.03*t,2.02+.40*t,1.05-.36*t)],.014,'dark',7,smooth=False)
for i in range(4):t=(i+.5)/4;y=1.95+.46*t;c.tube([(1.035-max(0,(y-1.9)*.12),y,.78-.26*t),(1.035-max(0,(y-1.9)*.12),y,.0)],.012,'dark',7,True,smooth=False)
c.box(1.86,.035,.34,(0,2.52,.80),(.42,0,0),'paint',lay='B')
c.line(k,[(.92,1.88),(.92,1.0),(-.08,1.0),(-.08,2.48),(.50,2.48)],m=True,w=.016);c.box(.04,.05,.18,(1.03,1.74,.06),mat='dark',m=True)
c.line(b,[(-.28,1.2),(-.28,2.62),(-.92,2.62),(-.92,1.2),(-.28,1.2)],m=True,w=.016);c.rivets(b,[(z,y) for y in(1.06,2.72) for z in np.linspace(-1.0,-.24,6)],m=True,r=.016);c.patch(b,rnd([(-.40,2.16),(-.66,2.16),(-.66,2.46),(-.40,2.46)],.06),'x',.006,m=True)
c.line(b,[(-.32,1.2),(-.32,2.4),(.32,2.4),(.32,1.2),(-.32,1.2)],'-z',.016);c.patch(b,rnd([(.52,1.96),(.84,1.96),(.84,2.26),(.52,2.26)],.05),'-z',.006,m=True)
for y in(1.5,1.9,2.3):
    for x in(.40,.94):pass
    c.tube([(.46,y-.16,-1.14),(.46,y-.16,-1.18),(.90,y-.16,-1.18),(.90,y-.16,-1.14)],.013,'steel',6,True,smooth=False)
c.rivets(b,[(x,y) for x in(-.96,-.42,.42,.96) for y in np.linspace(1.1,2.7,8)],'-z',.015);c.box(.05,.14,.04,(.24,1.76,-1.15),mat='steel')
# face: a tall barred radiator with a shoulder, lamp pods out on the wings
c.patch(h,rnd([(-.46,1.0),(.46,1.0),(.46,1.62),(.36,1.70),(-.36,1.70),(-.46,1.62)],.02),'z',.02,'steel','T',skirt=.04);c.box(.82,.62,.03,(0,1.33,3.045),mat='black')
for i in range(12):c.box(.018,.60,.03,(-.374+i*.068,1.33,3.066),mat='steel',bev=.004)
c.box(.10,.10,.05,(0,1.76,2.99),(-.3,0,0),'steel',bev=.02)
c.lamp('head',(.80,1.05,2.98),(.05,0,1),'head',(.32,.17),'box',ring='steel',guard=True,depth=.20);c.lamp('turn',(.80,1.19,2.98),(.05,0,1),'amber',(.32,.05),'box',ring='steel');c.lamp('turn',(1.02,1.30,2.32),(.5,.5,.7),'amber',.045,ring='steel')
c.line(h,[(0,1.06),(0,2.92)],'y',.02);
for i in range(5):c.box(.02,.20,.05,(.665-.007*i,1.62-.012*i,1.20+i*.11),mat='black',m=True,bev=.004)
c.box(2.10,.30,.26,(0,.70,3.06),mat='dark',bev=.03);c.plow(3.36,.20,.92,1.18,.42,teeth=0,curl=.16)
for x in(.46,):c.box(.12,.14,.40,(x,.60,3.28),mat='steel',m=True)
# roof gear
for x in(-.62,-.31,0,.31,.62):c.lamp('beacon',(x,2.60,.50),(0,.25,1),'amber',(.11,.05),'box',m=False,depth=.05)
c.lamp('fog',(.66,2.70,.30),(0,-.04,1),'head',.10,ring='steel',guard=True,depth=.10);c.cyl(.018,.10,(.66,2.60,.26),(0,1,0),'dark',8,m=True)
for x in(-.24,.24):c.rev([(.022,-.30),(.024,.0),(.030,.12),(.065,.22),(.060,.215),(.02,.10)],(x,2.66,.16),(0,.03,1),'chrome',14)
# side tanks, steps, air cans, twin stacks, mirrors
c.cyl(.29,1.05,(.96,.72,.44),(0,0,1),'alu',22,m=True,bev=.05)
for z in(.04,.44,.84):c.cyl(.296,.05,(.96,.72,z),(0,0,1),'steel',22,m=True)
c.box(.26,.04,.90,(1.04,1.03,.44),mat='steel',m=True);c.box(.30,.05,.40,(1.02,.42,1.12),mat='steel',m=True);c.box(.30,.05,.40,(1.02,.78,1.12),mat='steel',m=True);c.box(.03,.40,.40,(.90,.60,1.12),mat='dark',m=True)
c.cyl(.12,.52,(1.02,1.76,1.24),(0,1,0),'alu',18,m=True,bev=.03);c.rev([(.13,0),(.14,.05),(.05,.10),(.0005,.105)],(1.02,2.02,1.24),(0,1,0),'steel',18,True);c.tube([(1.02,1.50,1.24),(1.0,1.40,1.26),(.72,1.38,1.30)],.06,'dark',10,True)
c.tube([(.80,.80,-.05),(1.08,.80,-.02),(1.16,.94,.0),(1.16,1.4,.0),(1.16,2.2,.0)],.062,'dark',12,True);c.rev([(.095,-.52),(.098,.52)],(1.16,1.86,.0),(0,1,0),'steel',18,True)
for i in range(9):
    for q in(-.9,0,.9):c.cyl(.016,.006,(1.16+math.cos(q)*.099,1.46+i*.10,math.sin(q)*.099),(math.cos(q),0,math.sin(q)),'black',6,bev=0,m=True)
c.pipe([(1.16,2.2,.0),(1.16,2.9,.0),(1.16,3.16,-.015),(1.17,3.34,-.10)],.066,'steel',True)
c.box(.16,.46,.07,(1.32,2.08,.92),(0,.15,0),'dark',True,bev=.03,seg=2);c.box(.13,.40,.01,(1.315,2.08,.882),(0,.15,0),'glass',True,bev=0,lay='GL')
for y in(2.30,1.86):c.tube([(1.0,y,.86),(1.30,y,.92)],.015,'dark',7,True,smooth=False)
# rotary guns on brackets along the bonnet, rocket launcher on the sleeper roof
c.box(.16,.10,.30,(.74,1.72,1.62),mat='dark',m=True);c.gatling((.88,1.80,1.66),.62,.092)
c.cyl(.20,.06,(0,3.02,-.56),(0,1,0),'dark',18)
for x in(.27,):c.prism([(-.70,3.02),(-.42,3.02),(-.48,3.34),(-.62,3.34)],.03,(x,0,0),mat='dark',m=True)
c.pod((0,3.27,-.52),3,2,.060,.56,(-.16,0,0),'gunl',m=False)
# back
c.box(2.10,.20,.10,(0,.86,-3.28),mat='steel')
for i in range(12):c.add([(-.62+i*.105+d,y,-3.334) for d,y in((0,.78),(.05,.78),(.11,.94),(.06,.94))],[(3,2,1,0)],'hazard' if i%2 else 'black')
for x in(.76,.93):c.lamp('tail',(x,.86,-3.33),(0,0,-1),'tail',.065,ring='dark',guard=True)
c.lamp('turn',(.60,.70,-3.33),(0,0,-1),'amber',(.10,.05),'box',depth=.03);c.box(.50,.44,.02,(.86,.46,-3.30),mat='rubber',m=True)
for x in(-.30,.30):c.rev([(.055,-.016),(.072,0),(.055,.016),(.040,0),(.055,-.016)],(x,.72,-3.38),(1,0,0),'steel',12)
c.antenna((1.0,2.5,.62),1.0,m=True)
c.text(k,'05',(.44,1.42),.46,mat='bone')
c.wheel('WF',.53,.30,.30,'truck','mud','alu',lug=22);c.wheel('WR',.53,.25,.30,'truck','mud','alu',lug=22,dual=True)
c.save('/home/claude/npz/deadweight.npz')
