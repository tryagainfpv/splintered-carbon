from kit import *
c=Car('frostbite',W=1.06,R=.44,fa=1.62,ra=-1.52,tr=.86,trr=.88,roof=2.62,zF=2.54,zR=-2.60,sill=.5)
# a tall delivery box with a stub nose; the roof is slightly domed and the nose drops in two steps
o=c.slab([(-2.56,.62),(-2.60,.80),(-2.56,2.50),(-2.44,2.60),(1.18,2.62),(1.36,2.54),(1.86,1.60),(1.94,1.52),(2.40,1.38),(2.50,1.26),(2.54,.80),(2.46,.62)],1.02,bev=.05,seg=3,taper=lambda y,z:max(0,(y-1.5)*.035)+(max(0,z-1.86)*.16 if z>1.86 else 0))
c.arches(o,.56,[1.62,-1.52],.47,x0=.44)
c.flare(1.62,.56,.47,.06,.055,'dark',.985,riv=7);c.flare(-1.52,.56,.47,.06,.055,'dark',1.0,riv=7)
c.patch(o,rnd([(-.86,1.72),(-.04,1.72),(-.04,2.40),(-.84,2.40)],.06),'z',.006,m=True)
c.patch(o,rnd([(1.60,1.62),(.98,1.62),(.98,2.30),(1.28,2.30)],.05),'x',.006,m=True)
# meshed windows: windscreen, doors, and the serving hatch
def mesh(P,w,h,nx,ny,ax,r=.007,m=True):
    for i in range(nx+1):t=i/nx;c.tube([P(t,0),P(t,1)],r,'dark',5,m,smooth=False)
    for j in range(ny+1):t=j/ny;c.tube([P(0,t),P(1,t)],r,'dark',5,m,smooth=False)
mesh(lambda u,v:(.05+.80*u,1.72+.68*v,1.815-.362*v+.035),0,0,8,6,'z');mesh(lambda u,v:(1.045-.024*v,1.64+.65*v,lerp(1.56-.28*v,.99,u)),0,0,5,6,'x')
c.line(o,[(1.72,1.58),(.90,1.58),(.90,.70),(1.02,.70)],m=True,w=.016);c.line(o,[(.90,1.58),(.90,2.38),(1.34,2.38)],m=True,w=.016);c.box(.035,.18,.04,(1.045,1.46,.98),mat='dark',m=True)
c.box(.03,.80,1.12,(1.015,1.86,-.62),mat='black',m=True);c.box(.07,.06,1.24,(1.045,2.29,-.62),mat='steel',m=True);c.box(.07,.06,1.24,(1.045,1.43,-.62),mat='steel',m=True)
for z in(-1.22,-.02):c.box(.07,.90,.06,(1.045,1.86,z),mat='steel',m=True)
mesh(lambda u,v:(1.065,1.47+.80*v,-1.18+1.12*u),0,0,9,7,'x',.009);c.box(.26,.03,1.24,(1.15,1.39,-.62),(0,0,-.05),'steel',True)
for z in(-1.05,-.2):c.tube([(1.24,1.375,z),(1.05,1.18,z)],.014,'steel',6,True,smooth=False)
for y in(1.18,2.52):c.box(.02,.035,3.5,(1.025-.035*max(0,y-1.5),y,-.78),mat='steel',m=True,bev=.004)
c.rivets(o,[(z,2.44) for z in np.linspace(-2.4,1.0,16)],m=True,r=.013);c.rivets(o,[(z,1.10) for z in np.linspace(-2.4,.8,15) if abs(z+1.52)>.6],m=True,r=.013)
# running gear along the side: gas bottles in a rack, crates, stack
c.box(.30,.05,1.05,(1.02,.52,-.10),mat='dark',m=True)
for z in(.26,.08):c.cyl(.085,.36,(1.03,.74,z),(0,1,0),'bone',14,m=True,bev=.03);c.cyl(.03,.05,(1.03,.945,z),(0,1,0),'brass',8,m=True)
for z in(-.16,-.44):c.box(.24,.26,.24,(1.02,.68,z),mat='olive',m=True);c.box(.25,.03,.25,(1.02,.80,z),mat='olive',m=True)
c.box(.02,.05,1.05,(1.17,.86,-.10),mat='dark',m=True)
c.box(.16,.05,.40,(1.0,.44,.72),mat='dark',m=True)
c.tube([(-1.0,.70,.66),(-1.12,.74,.62),(-1.13,1.0,.60),(-1.13,2.2,.60)],.055,'rust',12);c.rev([(.075,-.45),(.078,.45)],(-1.13,1.60,.60),(0,1,0),'steel',14)
for i in range(7):
    for q in(-.5,.5):c.cyl(.013,.006,(-1.13-math.cos(q)*.078,1.26+i*.11,.60+math.sin(q)*.078),(-math.cos(q),0,math.sin(q)),'black',6,bev=0)
c.pipe([(-1.13,2.10,.60),(-1.13,2.45,.60),(-1.13,2.62,.585),(-1.15,2.76,.52)],.055,'steel',False)
c.tube([(1.0,.70,.66),(1.12,.74,.62),(1.13,1.0,.60),(1.13,2.2,.60)],.055,'rust',12);c.rev([(.075,-.45),(.078,.45)],(1.13,1.60,.60),(0,1,0),'steel',14);c.pipe([(1.13,2.10,.60),(1.13,2.45,.60),(1.13,2.62,.585),(1.15,2.76,.52)],.055,'steel',False)
c.box(.13,.34,.05,(1.24,1.96,1.52),(0,.15,0),'dark',True,bev=.03,seg=2);c.tube([(1.0,2.24,1.36),(1.20,2.18,1.50)],.016,'dark',7,True);c.tube([(1.02,1.70,1.58),(1.20,1.78,1.52)],.016,'dark',7,True)
# face
c.patch(o,rnd([(-.50,.86),(.50,.86),(.50,1.16),(-.50,1.16)],.04),'z',.006,'grille','T')
for i in range(5):c.box(.98,.022,.03,(0,.90+i*.055,2.535),mat='steel',bev=.004)
c.lamp('head',(.70,1.04,2.515),(.12,0,1),'head',.095,ring='steel',guard=True,depth=.06);c.lamp('turn',c.snap(o,(.70,.87,2.515),(.12,0,1)),(.12,0,1),'amber',(.20,.06),'box',ring='steel')
c.box(2.10,.22,.22,(0,.60,2.62),mat='rust',bev=.03)
for x in(.34,.86):c.tube([(x,.60,2.70),(x,1.10,2.76),(x,1.28,2.66),(x,1.30,2.52)],.030,'dark',9,True)
for y in(.78,1.02,1.22):c.cyl(.026,1.76,(0,y,2.755-.03*(y>1.1)*2),(1,0,0),'dark',9)
for i in range(6):c.cone(.05,.26,((i-2.5)*.34,.56,2.70),(0,-.05,1),'plate',6)
c.patch(o,rnd([(-.60,2.0),(.60,2.0),(.55,2.34),(-.55,2.34)],.05),'y',.012,'dark','T',skirt=.02);c.tube([(.02,1.66,1.94),(.42,1.98,1.76)],.010,'dark',6);c.tube([(-.78,1.66,1.92),(-.40,1.98,1.76)],.010,'dark',6)
for x in(-.80,-.40,0,.40,.80):c.lamp('beacon',(x,2.555,1.345),(0,.2,1),'amber',(.10,.05),'box',m=False,depth=.03)
# back: riveted double doors, ladder, lamps in cages
c.line(o,[(-.72,.82),(-.72,2.36),(.72,2.36),(.72,.82),(-.72,.82)],'-z',.02);c.line(o,[(0,.82),(0,2.36)],'-z',.02);c.patch(o,rnd([(.16,1.76),(.58,1.76),(.58,2.10),(.16,2.10)],.04),'-z',.006,m=True)
for i in range(6):c.tube([(.17+i*.081,1.76,-2.625),(.17+i*.081,2.10,-2.61)],.007,'dark',5,True,smooth=False)
for j in range(5):c.tube([(.16,1.76+j*.085,-2.625+j*.003),(.58,1.76+j*.085,-2.625+j*.003)],.007,'dark',5,True,smooth=False)
for y in(1.0,1.55,2.2):c.box(.22,.05,.03,(.66,y,-2.615),mat='steel',m=True)
for q in(1,-1):c.tube([(q*.10,1.50,-2.625),(q*.52,1.12,-2.63)],.016,'steel',7,smooth=False);c.box(.05,.14,.05,(q*.09,1.40,-2.63),mat='dark')
c.rivets(o,[(x,y) for x in(-.66,-.06,.06,.66) for y in np.linspace(.92,2.28,8)],'-z',.013)
for x in(-1.0,-.80):c.tube([(x,.80,-2.68),(x,2.55,-2.66),(x,2.70,-2.56),(x,2.70,-2.36)],.018,'steel',7,n=4)
for i in range(8):c.cyl(.014,.20,(-.90,.96+i*.21,-2.68),(1,0,0),'steel',6)
c.lamp('tail',(.90,1.12,-2.60),(.05,0,-1),'tail',(.13,.20),'box',ring='steel',guard=True);c.lamp('turn',(.90,.94,-2.60),(.05,0,-1),'amber',(.13,.07),'box',ring='steel');c.lamp('tail',(.70,2.46,-2.57),(0,0,-1),'redl',(.14,.05),'box',ring='dark')
c.box(2.08,.18,.22,(0,.62,-2.66),mat='rust',bev=.03)
for x in(.60,):c.rev([(.05,-.014),(.066,0),(.05,.014),(.036,0),(.05,-.014)],(x,.54,-2.80),(1,0,0),'steel',12,True)
c.box(.40,.34,.02,(.84,.40,-2.18),mat='rubber',m=True)
# roof: hatch, turret with two guns and tubes on its cheeks, beacons
c.box(.66,.06,.66,(0,2.64,-1.60),mat='dark',bev=.015);c.cyl(.52,.06,(0,2.645,.18),(0,1,0),'dark',28)
c.tu=[0,2.68,.18]
with c.on('TU'):
    c.rev([(.44,0),(.42,.10),(.33,.32),(.29,.37),(.0005,.385)],(0,2.68,.18),(0,1,0),'paint',10,lay='TU',sharp=20);c.cyl(.12,.05,(0,3.075,.08),(0,1,0),'dark',14);c.box(.44,.18,.20,(0,2.86,.52),(-.10,0,0),'dark',bev=.02)
    for i in range(10):t=(i+.5)/10*2*pi;c.rev([(.014,0),(.0005,.012)],(math.cos(t)*.40,2.80,.18+math.sin(t)*.40),(math.cos(t),.3,math.sin(t)),'steel',6)
    c.cyl(.045,.30,(.13,2.86,.70),(0,0,1),'gun',12,m=True);c.cyl(.028,.46,(.13,2.86,1.02),(0,0,1),'gunl',10,m=True);c.cyl(.044,.12,(.13,2.86,1.26),(0,0,1),'brass',10,m=True);c.cyl(.022,.004,(.13,2.86,1.322),(0,0,1),'black',8,bev=0,m=True)
for x in(.13,-.13):c.info['guns'].append(dict(at=[x,2.86,1.325],tu=1))
with c.on('TU'):
    for y in(2.80,2.94):
        c.cyl(.055,.52,(.50,y,.26),(0,0,1),'olive',12,m=True);c.cyl(.045,.006,(.50,y,.521),(0,0,1),'black',12,bev=0,m=True);c.cyl(.060,.04,(.50,y,.48),(0,0,1),'steel',12,m=True)
    c.box(.12,.24,.12,(.42,2.86,.22),mat='dark',m=True)
c.info['pods']=[[x,y,.55,1,0,0,1] for y in(2.94,2.80) for x in(.50,-.50)]
for x,z,mt in((.84,1.0,'amber'),(-.84,1.0,'amber'),(.84,-2.30,'redl'),(-.84,-2.30,'redl')):c.cyl(.07,.04,(x,2.635,z),(0,1,0),'dark',12);c.rev([(.058,0),(.056,.09),(.036,.12),(.0005,.125)],(x,2.655,z),(0,1,0),mt,12);c.info['lamps'].append(['beacon',x,2.72,z,0,1,0])
c.antenna((.60,2.62,-1.0),.95,m=True)
c.text(o,'06',(1.16,1.0),.40,mat='dark')
c.wheel('WF',.44,.27,.24,'truck','at','steel',lug=22);c.wheel('WR',.44,.25,.24,'truck','at','steel',lug=22)
c.save('/home/claude/npz/frostbite.npz')
