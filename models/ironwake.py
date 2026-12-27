from kit import *
c=Car('ironwake',W=.97,R=.375,Rr=.395,fa=1.42,ra=-1.42,tr=.84,trr=.83,roof=1.36,zF=2.42,zR=-2.44,sill=.26)
# lower body: long flat bonnet with a dropped, forward-leaning nose, a kick up over the rear wheels
B=lambda z,xb,yb,x1,x2,y2,xh,yh,yc:(z,[(xb,yb),(x1,yb+.10),(x2,y2-.20),(x2-.035,y2),(xh,yh),(0,yc)])
o=c.skin([B(-2.36,.70,.42,.80,.86,.83,.74,.90,.915),B(-2.22,.76,.34,.86,.92,.90,.78,.965,.985),B(-1.75,.80,.27,.90,.965,.95,.80,.985,1.0),B(-1.2,.82,.25,.90,.965,.96,.80,.985,.99),B(-.55,.83,.25,.89,.94,.91,.80,.945,.95),B(.55,.83,.25,.89,.94,.89,.80,.93,.95),B(1.25,.82,.26,.90,.955,.885,.78,.925,.955),B(1.85,.80,.30,.89,.95,.86,.76,.90,.93),B(2.22,.76,.38,.86,.92,.82,.74,.865,.89),B(2.36,.72,.44,.82,.89,.78,.72,.82,.84)],cor=[.03,.05,.09,.05,.06,.0])
c.arches(o,[.455,.475],[1.42,-1.42],[.375,.395])
# the cabin, a fastback with thick shoulders
R=lambda z,x0,y0,x1,y1,y2:(z,[(x0,y0),(x1,y1),(0,y2)])
k=c.skin([R(.80,.80,.90,.70,.925,.95),R(.18,.80,.90,.60,1.315,1.345),R(-.15,.80,.90,.60,1.335,1.362),R(-.62,.81,.90,.60,1.32,1.35),R(-1.30,.82,.92,.62,1.16,1.19),R(-1.98,.82,.93,.72,.975,.995)],cor=[.0,.07,0],hard=(1,3))
gl=c.patch
gl(k,rnd([(-.62,.965),(.62,.965),(.545,1.285),(-.545,1.285)],.05),'z',m=False)
gl(k,rnd([(.62,.95),(-.42,.96),(-.42,1.255),(-.05,1.275),(.16,1.265)],.03),'x',m=True)
gl(k,rnd([(-.52,.97),(-.98,.985),(-.86,1.13),(-.52,1.235)],.03),'x',m=True)
c.box(1.0,.012,.92,(0,1.13,-1.30),(math.radians(-16.5),0,0),'black',bev=0)
for i in range(7):t=i/6;c.box(1.06-.05*t,.018,.15,(0,1.345-.255*t-.012,-.74-1.02*t),(math.radians(4),0,0),'dark')
for x in(-.53,.53):c.box(.035,.03,1.15,(x,1.225,-1.24),(math.radians(-14),0,0),'gunl')
# window bars, door lines, handles
for i in range(4):y=1.0+i*.072;c.tube([(.815-.05*(y-.95)/.1*.48,y,.60-i*.13),(.815-.05*(y-.95)/.1*.48,y,-.42)],.010,'dark',7,True,smooth=False)
c.line(o,[(.62,.93),(.66,.30)],m=True);c.line(o,[(-.46,.94),(-.46,.30)],m=True);c.line(o,[(.66,.30),(-.46,.30)],m=True);c.line(o,[(.76,.80),(.76,1.0)],'y',m=False);c.line(o,[(-.74,.86),(-.74,2.22),(.74,2.22),(.74,.86)],'y');c.line(o,[(-.70,-2.02),(.70,-2.02)],'y')
c.box(.03,.035,.15,(.95,.80,-.32),mat='steel',m=True);c.box(.10,.085,.14,(1.00,1.0,.50),mat='dark',m=True,bev=.02,seg=2);c.box(.08,.02,.03,(.93,.97,.52),mat='dark',m=True)
# riveted arches and side plates
c.flare(1.42,.455,.375,.085,.075,x=.93,riv=9);c.flare(-1.42,.475,.395,.10,.075,x=.94,riv=9)
c.patch(o,rnd([(.88,.42),(.72,.42),(.72,.82),(.90,.82)],.02),'x',.012,'plate','T',m=True);c.rivets(o,[(.86,.46),(.76,.46),(.76,.78),(.86,.78)],m=True,r=.016)
c.patch(o,rnd([(-.70,.34),(-.90,.40),(-.90,.70),(-.62,.62)],.02),'x',.010,'plate','T',m=True)
c.box(.05,.09,1.75,(.90,.25,.0),mat='dark',m=True)
# side pipes: four short primaries into one long pipe that ends ahead of the back wheel
c.pipe([(.86,.30,.86),(.965,.235,.70),(.985,.225,.2),(.985,.225,-.55),(1.015,.235,-.78)],.045,'steel',True)
c.tube([(.86,.33,.60),(.99,.30,.45),(.995,.29,-.40)],.030,'gunl',9,True)
for z in(.35,-.35):c.box(.05,.13,.03,(.96,.26,z),mat='dark',m=True)
# engine: a blower through the bonnet with a square throat
c.box(.52,.03,.74,(0,.945,1.35),mat='gap');c.box(.36,.10,.56,(0,.985,1.35),mat='gun');
for i in range(6):c.box(.385,.115,.022,(0,.995,1.13+i*.088),mat='gunl',bev=.004)
c.cyl(.075,.05,(0,1.0,1.67),(0,0,1),'steel',18);c.cyl(.055,.05,(.12,.93,1.67),(0,0,1),'steel',14);c.box(.30,.05,.42,(0,1.07,1.33),mat='gunl');c.box(.34,.13,.40,(0,1.15,1.34),(-.06,0,0),'plate',taper=(.88,.72),shift=(0,-.03),bev=.03,seg=2);c.box(.27,.07,.02,(0,1.15,1.545),(-.12,0,0),'black')
for x in(-.09,0,.09):c.cyl(.034,.004,(x,1.15,1.558),(0,-.1,1),'red',12,bev=0)
for q in(1,-1):
    for i in range(4):c.tube([(q*.17,.96,1.16+i*.12),(q*.27,1.02,1.15+i*.12),(q*.31,.95,1.13+i*.12)],.018,'steel',8)
# nose: one deep slot, lamps paired at each end behind mesh, a heavy bumper
c.patch(o,rnd([(-.78,.56),(.78,.56),(.80,.74),(-.80,.74)],.03),'z',.006,'grille','T')
for i in range(5):c.box(1.02,.012,.03,(0,.585+i*.034,2.375),mat='steel',bev=.003)
c.box(.05,.16,.05,(0,.65,2.39),mat='plate')
for x in(.60,.745):c.lamp('turn' if x<.7 else 'head',(x,.65,2.375 if x<.7 else 2.35),(.06,0,1),'amber' if x<.7 else 'head',.066,ring='plate',guard=True)
c.box(1.72,.12,.11,(0,.47,2.40),mat='plate',bev=.025,seg=2);c.box(.9,.12,.05,(0,.35,2.30),(.3,0,0),'dark');c.lamp('turn',c.snap(o,(.84,.68,2.10),(1,0,.25)),(1,0,.25),'amber',(.02+.10,.045),'box',m=True,depth=.03)
c.plow(2.50,.16,.52,.94,.30,teeth=5)
for x in(.42,):c.box(.07,.09,.34,(x,.42,2.50),mat='steel',m=True)
c.tube([(.62,.30,2.62),(.62,.62,2.63),(.62,.74,2.50)],.028,'steel',8,True)
# tail: a full-width lamp slot with barred lenses, hooks, a ducktail
c.patch(o,rnd([(-.74,.62),(.74,.62),(.76,.80),(-.76,.80)],.02),'-z',.006,'black','T')
for x in(.30,.47,.64):c.lamp('tail',(x,.71,-2.375),(0,0,-1),'tail',(.125,.105),'box',depth=.03)
for x in(.30,.47,.64):c.box(.012,.125,.02,(x,.71,-2.40),mat='dark',m=True,bev=0)
c.box(1.70,.12,.12,(0,.47,-2.38),mat='plate',bev=.03,seg=2);c.box(.36,.20,.03,(0,.40,-2.44),mat='dark');c.box(1.56,.035,.20,(0,1.01,-2.27),(math.radians(14),0,0),'plate',bev=.012)
for x in(.56,):c.box(.05,.09,.05,(x,.40,-2.46),mat='steel',m=True);c.rev([(.045,-.012),(.058,0),(.045,.012),(.032,0),(.045,-.012)],(x,.34,-2.48),(1,0,0),'red',12,True)
c.rivets(o,[(x,.86) for x in np.linspace(-.7,.7,9)],'-z',.014)
# guns either side of the blower, and rocket boxes on the roof
c.box(.12,.05,.30,(.46,.955,1.42),mat='dark',m=True);c.mg((.46,1.05,1.30),.46)
c.box(1.0,.035,.07,(0,1.385,-.12),mat='dark');c.box(1.0,.035,.07,(0,1.375,-.42),mat='dark');c.pod((.36,1.475,-.24),2,2,.045,.36,mat='gunl')
c.antenna((.70,1.0,-1.75),.75,m=True)
c.text(o,'01',(-.02,.64),.42)
with c.on('T'):c.rivets(o,[(z,.90) for z in np.linspace(.5,-.4,8)],m=True)
c.wheel('WF',.375,.27,.215,'five','at' if 0 else 'mud','alu',lug=24);c.wheel('WR',.395,.31,.215,'five','mud','alu',lug=24)
c.lamp('turn',(.47,.625,-2.375),(0,0,-1),'amber',(.40,.026),'box',depth=.03)
c.save('/home/claude/npz/ironwake.npz')
