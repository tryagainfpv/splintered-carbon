from kit import *
import rider
c=Car('marrow',W=.44,R=.35,Rr=.35,fa=.88,ra=-.80,tr=.24,trr=.24,roof=1.60,zF=1.24,zR=-1.20,sill=.24)
c.bike=1
c.pal.update(shell=(.84,.80,.70),stripe=(.80,.36,.10),gloved=(.13,.125,.135),boot=(.115,.11,.12),neck=(.10,.10,.11),suitg=(.225,.22,.235),leatherb=(.105,.10,.112),plate=(.52,.51,.50))
SEAT=.735
# ---- the front end turns: fork, wheel, bars, lamp. It pivots on the steering head
ax=nrm(A(0,.63,-.36));top=A(0,1.0,.505);c.fork=[0,.86,.585,*[round(float(v),4) for v in ax]]
with c.on('FK'):
    for x in(.105,):
        a=A(x,.35,.88);b=A(x,1.0,.509);u=nrm(b-a);c.tube([tuple(a+u*.02),tuple(lerp(a,b,.52))],.031,'gunl',14,True,smooth=False);c.tube([tuple(lerp(a,b,.48)),tuple(b+u*.03)],.023,'chrome',14,True,smooth=False);c.rev([(.036,-.02),(.036,.015),(.028,.02)],lerp(a,b,.52),u,'dark',14,True);c.box(.05,.09,.075,tuple(a),(.0,0,0),'gunl',True,bev=.015)
        c.prism([(-.055,-.02),(.055,-.02),(.040,.26),(-.030,.30)],.012,tuple(lerp(a,b,.16)+A(.030,0,.02)),(-math.atan2(.36,.63),0,0),'plate',True)
    for t,h in((.74,.040),(.985,.034)):p=lerp(A(0,.35,.88),A(0,1.0,.509),t);c.box(.30,h,.085,tuple(p),(-math.atan2(.36,.63),0,0),'gunl',bev=.014,seg=2)
    c.cyl(.034,.30,tuple(lerp(A(0,.35,.88),A(0,1.0,.509),.865)+A(0,-.012,-.03)),tuple(ax),'dark',16)
    # front fender with three bolts, close over the tyre
    Rr=[]
    for i in range(15):t=math.radians(lerp(28,152,i/14));r=.392;Rr.append([(x,.35+math.sin(t)*(r-abs(x)**2*2.2+dr),.88+math.cos(t)*(r-abs(x)**2*2.2+dr)) for x,dr in((-.082,-.03),(-.078,.0),(-.04,.006),(0,.008),(.04,.006),(.078,0),(.082,-.03),(.074,-.034),(0,-.004),(-.074,-.034))])
    c.loft(Rr,'paint',lay='FB',sharp=30)
    for z in(-.12,.0,.12):c.cone(.014,.055,(0,.35+math.sqrt(.40**2-z*z)-.004,.88+z),(0,1,z*2),'steel',6)
    # bars: risers, one bent tube, grips, levers with guards, mirrors
    for x in(.055,):c.tube([(x,.99,.515),(x,1.045,.495),(x,1.075,.485)],.018,'gunl',10,True)
    gA=A(.305,1.072,.352);gB=A(.442,1.058,.312);G=lerp(gA,gB,.52);gax=nrm(gB-gA)
    c.tube([tuple(gB*A(-1,1,1)),tuple(gA*A(-1,1,1)),(-.18,1.095,.432),(-.06,1.080,.480),(.06,1.080,.480),(.18,1.095,.432),tuple(gA),tuple(gB)],.0120,'dark',10,n=6)
    c.cyl(.0178,.137,tuple(lerp(gA,gB,.5)),tuple(gax),'rubber',14,m=True,bev=.003);c.cyl(.0210,.014,tuple(gB),tuple(gax),'steel',14,m=True);c.box(.036,.042,.046,tuple(gA-gax*.020),(0,.28,0),'dark',True,bev=.008)
    fw=A(0,.04,1)
    c.tube([tuple(gA-gax*.012+fw*.030),tuple(gA+gax*.030+fw*.066),tuple(gA+gax*.115+fw*.071+A(0,-.004,0)),tuple(gB+gax*.004+fw*.062)],[.0065,.0060,.0055,.0062],'alu',8,True)
    c.loft([[tuple(p+A(0,h,0)+fw*d) for h,d in((-.030,.0),(.026,-.004),(.030,.004),(-.030,.008))] for p in(gA-gax*.02+fw*.080,gA+gax*.05+fw*.108,gB+gax*.0+fw*.108,gB+gax*.032+fw*.060,gB+gax*.034-fw*.004)],'gun',True,sharp=25)
    c.tube([tuple(gA-gax*.03+A(0,.01,.01)),tuple(gA+A(.02,.10,.03)),tuple(gA+A(.065,.150,.03))],.0065,'dark',7,True);c.box(.115,.062,.022,tuple(gA+A(.10,.165,.030)),(0,.18,-.10),'gun',True,bev=.012,seg=2);c.box(.100,.048,.004,tuple(gA+A(.097,.165,.0185)),(0,.18,-.10),'chrome',True,bev=0)
    # headlamp in a square-jawed shroud, small screen
    c.prism([(.46,.80),(.62,.76),(.70,.80),(.695,.99),(.62,1.075),(.50,1.05)],.215,mat='paint',bev=.022,lay='FB');c.box(.196,.150,.03,(0,.890,.700),(-.03,0,0),'gun',bev=.012)
    c.prism([(.60,1.06),(.685,.985),(.635,1.155),(.60,1.170)],.17,mat='gun',bev=.006)
c.lamp('head',(0,.905,.712),(0,-.03,1),'head',.058,ring='steel',m=False,guard=True,lay='FK',depth=.05);c.lamp('fog',(.074,.846,.712),(0,-.03,1),'headw',(.030,.024),'box',ring='dark',lay='FK',depth=.02);c.lamp('turn',(.150,.955,.560),(.3,0,1),'amber',.020,ring='dark',lay='FK',depth=.04)
# dial between the bars
with c.on('FK'):c.rev([(.046,-.03),(.050,.0),(.046,.010),(.043,.004)],(0,1.095,.555),(0,.55,-.84),'dark',20);c.cyl(.043,.004,(0,1.0985,.5497),(0,.55,-.84),'bone',20,bev=0);c.box(.004,.004,.030,(.006,1.103,.545),(1.0,.5,0),'red',bev=0)
# ---- frame: two broad side rails from the steering head round the engine
for q in(1,-1):
    c.tube([(q*.045,.90,.53),(q*.115,.80,.36),(q*.145,.66,.02),(q*.150,.52,-.28),(q*.120,.40,-.42)],.028,'dark',10,n=6)
    c.tube([(q*.040,.80,.56),(q*.090,.50,.46),(q*.110,.25,.32),(q*.115,.215,.0),(q*.120,.26,-.36),(q*.120,.40,-.42)],.022,'dark',10,n=6)
    c.tube([(q*.135,.62,-.10),(q*.115,.68,-.42),(q*.10,.70,-.80)],.017,'dark',9,n=5)
c.cyl(.045,.17,(0,.86,.56),tuple(ax),'dark',16)
# tank: long teardrop with knee cut-outs, a filler and a dash strip
def tk(z,w,y0,y1,wt):return [(z,[(w*.72,y0),(w,lerp(y0,y1,.42)),(wt,y1-.018),(0,y1)])]
o=c.skin([(-.13,[(.075,.735),(.085,.765),(.070,.795),(0,.805)]),(-.06,[(.085,.725),(.105,.775),(.085,.835),(0,.850)]),(.10,[(.095,.715),(.145,.785),(.115,.895),(0,.918)]),(.28,[(.095,.725),(.158,.815),(.128,.935),(0,.958)]),(.42,[(.085,.750),(.128,.835),(.100,.932),(0,.950)]),(.49,[(.055,.790),(.080,.845),(.060,.900),(0,.912)])],sub=6,cor=[.02,.05,.045,0],lay='B')
c.rev([(.034,-.01),(.034,.010),(.028,.014),(.0005,.014)],(0,.945,.21),(0,1,-.12),'chrome',18)
for q in(1,-1):c.patch(o,rnd([(-.02,.765),(.13,.770),(.12,.845),(-.01,.815)],.02),'x' if q>0 else '-x',.004,'rubber','T')
c.text(o,'03',(.27,.838),.085,mat='dark')
# engine: two finned cylinders in a V, cases, covers, intake
c.box(.24,.21,.46,(0,.38,-.02),mat='gunl',bev=.04,seg=2);c.box(.20,.10,.40,(0,.265,.02),mat='dark',bev=.03)
for a,z in((.40,.12),(-.46,-.07)):
    d=A(0,math.cos(a),math.sin(a));b=A(0,.44,z)
    for i in range(9):p=b+d*(.03+i*.021);c.box(.168 if i<7 else .15,.009,.150,tuple(p),(a,0,0),'gun' if i%2 else 'gunl',bev=.003)
    c.box(.125,.21,.112,tuple(b+d*.11),(a,0,0),'dark',bev=.01);c.box(.150,.055,.130,tuple(b+d*.245),(a,0,0),'alu',bev=.018,seg=2)
    for x in(.055,):
        for u in(-.045,.045):c.cyl(.008,.012,tuple(b+d*.276+A(0,-math.sin(a),math.cos(a))*u+A(x,0,0)),tuple(d),'steel',6,m=True)
c.rev([(.095,0),(.095,.022),(.082,.034),(.0005,.036)],(.120,.37,.06),(1,0,0),'alu',26);c.rev([(.105,0),(.105,.020),(.090,.032),(.0005,.034)],(-.120,.36,-.02),(1,0,0) if 0 else (-1,0,0),'alu',26);c.rev([(.062,0),(.062,.018),(.0005,.024)],(-.120,.37,.17),(-1,0,0),'gun',20)
for i in range(6):t=i/6*2*pi;c.cyl(.006,.008,(.155,.37+math.sin(t)*.072,.06+math.cos(t)*.072),(1,0,0),'dark',6,bev=0)
c.rev([(.068,0),(.074,.02),(.070,.046),(.055,.052),(.0005,.052)],(-.10,.64,.015),(-1,0,0),'dark',22);c.rev([(.045,.05),(.045,.056),(.0005,.057)],(-.10,.64,.015),(-1,0,0),'plate',18)
c.box(.17,.24,.03,(0,.52,.44),(-.36,0,0),'black')
for i in range(8):c.box(.165,.006,.034,(0,.43+i*.026,.476-i*.0095),(-.36,0,0),'gunl',bev=0)
# exhausts: one from each cylinder, both sides, ending beside the back wheel
c.pipe([(.075,.60,.27),(.150,.52,.33),(.165,.34,.25),(.170,.255,.05),(.178,.250,-.40),(.182,.285,-.80),(.186,.335,-1.10)],.030,'rust',True,tip=.042);c.tube([(.180,.268,-.62),(.183,.290,-.84),(.186,.325,-1.04)],[.043,.046,.044],'steel',14,True)
for i in range(3):c.rev([(.047,-.006),(.050,0),(.047,.006)],(.1815+i*.0015,.276+i*.016,-.70-i*.11),(0,.2,-1),'dark',14,True)
# saddle, side panels, tail and its number plate
s=c.skin([(-.78,[(.080,.775),(.098,.800),(.080,.850),(0,.862)]),(-.66,[(.110,.735),(.135,.755),(.115,.800),(0,.806)]),(-.48,[(.135,.690),(.165,.705),(.150,.738),(0,.735)]),(-.28,[(.125,.690),(.155,.705),(.140,.737),(0,.735)]),(-.10,[(.070,.705),(.095,.725),(.080,.768),(0,.775)]),(-.03,[(.055,.735),(.070,.750),(.060,.785),(0,.792)])],sub=6,mat='leather',lay='T',cor=[.015,.02,.025,0])
for z in(-.40,-.32,-.24):c.line(s,[(-.13,z),(.13,z)],'y',.006,'leatherb')
for q in(1,-1):c.prism([(-.02,.66),(-.16,.52),(-.44,.54),(-.52,.67),(-.20,.70)],.02,(q*.135,0,0),(0,0,q*.06),'paint',bev=.008,lay='B')
Rr=[]
for i in range(17):t=math.radians(lerp(62,188,i/16));r=.405;Rr.append([(x,.35+math.sin(t)*(r+dr),-.80+math.cos(t)*(r+dr)) for x,dr in((-.150,-.055),(-.146,-.012),(-.10,.0),(0,.006),(.10,.0),(.146,-.012),(.150,-.055),(.140,-.056),(0,-.008),(-.140,-.056))])
c.loft(Rr,'paint',lay='B',sharp=30)
c.lamp('tail',(0,.655,-1.115),(0,.35,-1),'tail',(.13,.040),'box',m=False,ring='dark',depth=.03);c.lamp('turn',(.115,.640,-1.09),(0,.2,-1),'amber',.020,ring='dark',depth=.05)
c.box(.15,.10,.008,(0,.545,-1.190),(.15,0,0),'dark');c.tube([(0,.60,-1.13),(0,.56,-1.18)],.012,'dark',7)
# swing arm, shocks, chain, back brake, pegs and pedals
for q in(1,-1):c.tube([(q*.120,.42,-.36),(q*.155,.36,-.58),(q*.150,.35,-.82)],[.030,.027,.026],'dark',10,n=5);c.tube([(q*.158,.40,-.70),(q*.140,.68,-.52)],.012,'chrome',8,smooth=False);c.tube([(q*.1545,.45,-.668),(q*.1435,.62,-.558)],.026,'red',10,smooth=False)
for q in(1,-1):
    for i in range(7):t=i/6;p=lerp(A(q*.1545,.45,-.668),A(q*.1435,.62,-.558),t);c.rev([(.026,-.005),(.031,0),(.026,.005)],p,(0,.84,.54),'dark',12)
c.box(.012,.030,.52,(.132,.425,-.56),(-.05,0,0),'gun',bev=.004);c.box(.012,.030,.52,(.132,.300,-.56),(.05,0,0),'gun',bev=.004);c.cyl(.085,.014,(.132,.35,-.80),(1,0,0),'steel',24)
PEG=A(.215,.300,.290)
c.tube([(.110,.262,.22),(.155,.285,.28),(.170,.295,.29)],.014,'dark',8,True);c.cyl(.0165,.105,(.222,.300,.290),(1,0,0),'rubber',12,m=True);c.tube([(.17,.285,.29),(.20,.330,.395),(.225,.350,.425)],.008,'steel',7,True);c.cyl(.009,.05,(.245,.350,.425),(1,0,0),'rubber',8,m=True)
# rotary guns on brackets either side of the radiator, ahead of his shins
c.tube([(.085,.60,.49),(.20,.60,.54)],.020,'dark',9,True,smooth=False);c.tube([(.095,.46,.455),(.20,.56,.55)],.014,'dark',8,True,smooth=False);c.gatling((.258,.585,.640),.36,.056)
# rockets: a two-tube box on each side of the tail, tipped up and out past his hips
c.pod((.235,.660,-.780),1,2,.040,.34,(-.24,.46,0),'bone',tip='orange');c.box(.12,.03,.10,(.17,.62,-.82),mat='dark',m=True)
c.antenna((-.10,.76,-1.02),.45)
# ---- wheels, fat tyres. Outer face to both sides
def bwheel(lay,w):
    c.wheel(lay,.35,w,.235,'bead' if 0 else 'five','road','dark')
    with c.on(lay):
        n0=len(c.ob)
        for q in(1,-1):
            c.rev([(.150,-.003),(.150,.003)],(q*(w/2-.010),0,0),(1,0,0),'steel',30,ends=False) if 0 else c.rev([(.155,-.003),(.155,.003),(.095,.003),(.095,-.003),(.155,-.003)],(q*(w/2+.006),0,0),(1,0,0),'steel',34,ends=False)
            for i in range(10):t=2*pi*i/10;c.cyl(.008,.008,(q*(w/2+.006),math.cos(t)*.125,math.sin(t)*.125),(1,0,0),'black',7,bev=0)
            c.cyl(.045,.05,(q*(w/2-.010),0,0),(1,0,0),'gunl',16)
bwheel('WF',.150);bwheel('WR',.235)
# ---- and the man on it
grip=G;back=nrm(A(-.10,.30,-1));wrist=G+back*.088+A(-.004,.010,0)
J=rider.pose((SEAT+.098,-.350),14,wrist,(.222,.300+.0165+.074+.002,.290-.085),knee_pole=(.55,1,.30),elbow_pole=(1,-.70,-.30));rider.report(J)
rider.build(c,J,SEAT,G,gax,(.14,.10,1),PEG)
c.save('/home/claude/npz/marrow.npz')
