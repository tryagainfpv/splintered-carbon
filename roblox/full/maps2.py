# One arena as finished Roblox pieces -> out/map_<key>.*
import sys
from lib import *
key=sys.argv[1];O=f'out/{key}/';I=json.load(open(O+'info.json'));S=json.load(open('out/specs.json'));P=Pack();rng=key=='range';log=[key];f4=lambda n,k:np.fromfile(O+n,'<f4').reshape(-1,3,k).astype(float);sun=np.array(I['sun']);LT=I['light'];tot={}
cell_n=0
def quads(H,x0,z0,step,n):
    def h(x,z):
        i=np.clip((x-x0)/step,0,n-1.001);j=np.clip((z-z0)/step,0,n-1.001);a=int(i);b=int(j);u=i-a;v=j-b;return H[a,b]*(1-u)*(1-v)+H[a+1,b]*u*(1-v)+H[a,b+1]*(1-u)*v+H[a+1,b+1]*u*v
    return h
if rng:
    for t,(cx,cz) in enumerate(I['tiles']):
        fl=np.fromfile(O+f'floor{t}.rgba',np.uint8).reshape(-1,4);fl[fl[:,:3].max(1)<14,:3]=(104,64,70);fl.tofile('/tmp/fl.rgba');P.tex(f'floor{t}','/tmp/fl.rgba',1024,1024);q=[(cx-32,0,cz-32),(cx-32,0,cz+32),(cx+32,0,cz+32),(cx+32,0,cz-32)];u=[(0,0),(0,1),(1,1),(1,0)];P.mesh(np.array([[q[0],q[1],q[2]],[q[0],q[2],q[3]]],float),np.array([[u[0],u[1],u[2]],[u[0],u[2],u[3]]]),'uv',group='map',name=f'floor{t}',tex=f'floor{t}')
else:
    H=np.fromfile(O+'height.f32','<f4').reshape(641,641);E=np.fromfile(O+'edge2.f32','<f4').reshape(641,641)
    for t,(cx,cz) in enumerate(I['tiles']):
        T=[];U=[]
        def cell(i,j,s):
            sub=E[i:i+s+1,j:j+s+1]
            if sub.min()>3.5:return
            h=H[i:i+s+1,j:j+s+1];
            if s>2:
                a=np.linspace(0,1,s+1)[:,None];b=np.linspace(0,1,s+1)[None];d=(b>=a);e=h[0,0]*(1-np.maximum(a,b))+np.where(d,h[0,-1]*(b-a),0)+np.where(~d,h[-1,0]*(a-b),0)+h[-1,-1]*np.minimum(a,b)
                if abs(e-h).max()>.03:
                    k=s//2
                    for x in(0,k):
                        for y in(0,k):cell(i+x,j+y,k)
                    return
            x0,x1=-160+i*.5,-160+(i+s)*.5;z0,z1=-160+j*.5,-160+(j+s)*.5;q=[(x0,h[0,0],z0),(x0,h[0,-1],z1),(x1,h[-1,-1],z1),(x1,h[-1,0],z0)];u=[((p[0]-cx+32)/64,(p[2]-cz+32)/64) for p in q]
            for k in((0,1,2),(0,2,3)):T.append([q[y] for y in k]);U.append([u[y] for y in k])
        bi,bj=int((cx-32+160)*2),int((cz-32+160)*2)
        for a in range(4):
            for b in range(4):cell(bi+a*32,bj+b*32,32)
        if T:P.tex(f'floor{t}',O+f'floor{t}.rgba',1024,1024);tot['floor']=tot.get('floor',0)+P.mesh(np.array(T),np.array(U),'uv',300,group='map',name=f'floor{t}',tex=f'floor{t}')
    Q=np.fromfile(O+'outer.f32','<f4').reshape(321,321);G=np.fromfile(O+'edge.f32','<f4').reshape(321,321);T=[];U=[]
    for i in range(0,320,4):
        for j in range(0,320,4):
            h=Q[[i,i,i+4,i+4],[j,j+4,j+4,j]];g=G[[i,i,i+4,i+4],[j,j+4,j+4,j]];x,z=-400+i*2.5,-400+j*2.5
            if h.min()<-900 or g.max()<1 or math.hypot(x+5,z+5)>275:continue
            q=[(x,h[0]-.25,z),(x,h[1]-.25,z+10),(x+10,h[2]-.25,z+10),(x+10,h[3]-.25,z)];u=[((p[0]+400)/800,(p[2]+400)/800) for p in q]
            for k in((0,1,2),(0,2,3)):T.append([q[y] for y in k]);U.append([u[y] for y in k])
    if T:P.tex('outer',O+'outer.rgba',1024,1024);tot['outer']=P.mesh(np.array(T),np.array(U),'uv',100,group='map',name='outer',tex='outer')
for k in range(I['pages']):
    a=f4(f'big{k}.f32',5);X=a[:,:,:3];U=a[:,:,3:];X=np.concatenate([X,X[:,::-1]]);U=np.concatenate([U,U[:,::-1]]);P.tex(f'page{k}',O+f'page{k}.rgba',1024,1024,160);tot['pages']=tot.get('pages',0)+P.mesh(X,U,'uv',200,group='map',name=f'page{k}',tex=f'page{k}')
a=f4('small.f32',7);X=a[:,:,:3];FAT=key in('deadstick','foundry');cq=24 if FAT else 10;C=((a[:,0,3:6]+(cq/2-5))//cq*cq).astype(int);far=a[:,0,6]>.5
if key=='deadstick':
    p=X;m=np.zeros(len(p),bool);HX=(-42,0,42)
    for hx in HX:m|=((abs(np.hypot(p[:,:,0]-hx,p[:,:,1])-16.45)<.13)&(abs(p[:,:,2]-72)<19.2)).all(1)
    # dry grass: gold, darker at random, and seen from both sides
    y=np.sort(p[:,:,1],1);i=np.argsort(p[:,:,1],1);b=[np.take_along_axis(p,i[:,k:k+1,None],1)[:,0] for k in(0,1)];h=y[:,2]-y[:,1];r=np.linalg.norm(b[0]-b[1],axis=1)/h.clip(.1);g=(abs(y[:,0]-y[:,1])<1e-3)&(h>.25)&(h<1.5)&(r>.05)&(r<.35)&(C.sum(1)<75)&~far&~m&~((np.abs((p[:,:,0].mean(1)+63)%42-21)>12.5)&(np.abs(p[:,0,2]-72)<19.5)&(np.abs(p[:,0,0])<63))
    c=p[g].mean(1);_,o=np.unique(np.round(np.sort(c,1)*200).astype(int),axis=0,return_index=True);G=p[g][o];q=np.floor(G[:,:,[0,2]].mean(1)*1.1).astype(int);k=(q[:,0]*7+q[:,1]*13+(q[:,0]*q[:,1])%5)%4;GC=light(np.array([[.34,.33,.13],[.66,.52,.21],[.54,.42,.16],[.54,.42,.16]])[k],np.tile([[0,1.,0]],(len(G),1)),sun,LT);qx=np.floor((G[:,:,0].mean(1)+140)/70)*10+np.floor((G[:,:,2].mean(1)+140)/70)
    for u in np.unique(qx):tot['grass']=tot.get('grass',0)+P.mesh(G[qx==u],GC[qx==u],'col',200,group='grass',name='grass')
    import heli
    for name,k,q in heli.take(X):
        k=k&~g;q=X[k];_,_,q=[z for z in heli.take(X) if z[0]==name][0];mz,y0,y1,z0=(.5,2.0,2.45,-6) if name=='gunship' else(.8,2.95,3.62,-9.5);c=q.mean(1);ro=(c[:,1]>y0)&(c[:,1]<y1)&(c[:,2]>z0)&(np.hypot(c[:,0],c[:,2]-mz)>.35);cc=C[k]
        for part,w_ in(('body',~ro),('rotor',ro)):
            T_=[];K_=[]
            for u in np.unique(cc[w_],axis=0):t=thin(q[w_][(cc[w_]==u).all(1)],.05,False);T_.append(t);K_.append(np.repeat(u[None],len(t),0))
            tot['heli']=tot.get('heli',0)+P.mesh(np.concatenate(T_),np.concatenate(K_),'col',1000,group='heli',name=f'{name}_{part}')
        m=m|k
    keep=~(m|g);X=X[keep];C=C[keep];far=far[keep];a=a[keep]
    # the three round hangars: one painted sheet, bent over
    from scipy.ndimage import map_coordinates
    R=np.random.default_rng(7);W,Hh=1024,508;U,Z=np.meshgrid((np.arange(W)+.5)/W*51.5,(np.arange(Hh)+.5)/Hh*38);nz={}
    def ns(x,z,s):
        f=nz.setdefault(s,R.random((256,256)));return map_coordinates(f,[z%256,x%256],order=1,mode='grid-wrap')
    A,B,Dn=ns(U*.12,Z*.12,1),ns(U*.6,Z*.6,2),ns(U*2.6,Z*2.6,3);gi,gj=(U/2.7),(Z/3.17);id1,id2=R.random((40,40)),R.random((40,40));I1=id1[gi.astype(int),gj.astype(int)];I2=id2[gi.astype(int),gj.astype(int)]
    col=np.where((A*.6+B*.4>.5)[...,None],[.165,.245,.098],[.115,.190,.075]);mx=lambda c,on,v:np.where(on[...,None],v,c);col=mx(col,I1>.86,[.235,.300,.150]);col=mx(col,I1<.12,[.085,.135,.062]);col=mx(col,I2>.955,[.36,.37,.33]);run=ns(Z*2.1,U*.10,4);col=mx(col,run*.62+B*.24+Dn*.14>.63,[.215,.105,.045]);col=mx(col,run*.55+Dn*.45>.71,[.30,.155,.060])
    ln=lambda f,w:np.minimum(f%1,1-f%1)<w;col=np.where((ln(gi,.018)|ln(gj,.014))[...,None],col*.62,col);ang=(U/51.5)*math.pi;ho=ns(U*.33,Z*.33,12)*.72+Dn*.28;hole=(ho>.80)&(np.sin(ang)*16.4>5);col=mx(col,(ho>.755)&(np.sin(ang)*16.4>4),[.17,.075,.035]);rib=np.cos(Z/.95*2*math.pi)*.56
    tx=np.zeros((1024,1024,4),np.uint8);tx[...,3]=255
    for s_,o in((1,0),(-1,512)):
        nn=np.stack([np.cos(ang)*s_,np.sin(ang)*s_,rib],-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);sh=light(col.reshape(-1,3),nn.reshape(-1,3) if s_>0 else np.where((nn@sun)[...,None]>0,-nn*[1,0,1]-[0,.6,0],nn).reshape(-1,3),sun,LT).reshape(Hh,W,3);sh[hole]=(20,17,15) if s_>0 else (212,214,205);tx[o:o+Hh,:,:3]=sh
    open('/tmp/shell.rgba','wb').write(tx.tobytes());P.tex('shell','/tmp/shell.rgba',1024,1024,96);T=[];Q_=[]
    for hx in HX:
        for s_,o in((1,0),(-1,512)):
            rr=16.45+.07*s_;f=lambda i,j:(hx+math.cos(i/28*math.pi)*rr,math.sin(i/28*math.pi)*rr,53+j*38);u=lambda i,j:(i/28*.998+.001,(o+2+j*(Hh-4))/1024)
            for i in range(28):
                q=[f(i,0),f(i+1,0),f(i+1,1),f(i,1)];v=[u(i,0),u(i+1,0),u(i+1,1),u(i,1)]
                for t in((0,1,2),(0,2,3)):
                    t=t if s_>0 else t[::-1];T.append([q[k] for k in t]);Q_.append([v[k] for k in t])
    T=np.array(T);P.mesh(T,np.array(Q_),'uv',200,group='map',name='shell',tex='shell')
    n=nrm(T);print('shell out faces out:',((n[:56]*(T[:56].mean(1)-[-42,0,72]))[:,:2].sum(1)>0).mean(),'grass',len(G),'shell tris gone',m.sum())
for fr in(0,1):
    m=far==bool(fr);x=X[m];c=C[m]
    if fr and not rng:
        rad=np.linalg.norm(x[:,:,[0,2]],axis=2).max(1);x=x[rad<283];c=c[rad<283];R=280;h=-9 if key in('kiln','whiteout') else -7.2;disc=[[(0,h,0),(R*math.cos((i+1)/40*2*math.pi),h,R*math.sin((i+1)/40*2*math.pi)),(R*math.cos(i/40*2*math.pi),h,R*math.sin(i/40*2*math.pi))] for i in range(40)];dc=light(np.array([[.13,.075,.11] if key=='kiln' else [.05,.03,.05]]),np.array([[0,1.,0]]),sun,LT)[0]
        if key!='breaker':x=np.concatenate([x,np.array(disc)]);c=np.concatenate([c,np.tile(dc,(40,1))])
    if not len(x):continue
    # the same colour side by side is one surface
    code=c[:,0]*65536+c[:,1]*256+c[:,2];qx=np.floor((x[:,:,0].mean(1)+140)/94)*10+np.floor((x[:,:,2].mean(1)+140)/94);o=np.lexsort((code,));x=x[o];c=c[o];code=code[o];qx=qx[o];cut=np.flatnonzero(np.diff(code))+1;oT=[];oC=[];oQ=[]
    for s,e in zip(np.r_[0,cut],np.r_[cut,len(code)]):
        t=x[s:e]
        if e-s>=3:t=thin(t,.3) if fr else thin(t,.04,False) if FAT else thin(t,.012)
        oT.append(t);oC.append(np.repeat(c[s:s+1],len(t),0))
    x=np.concatenate(oT);c=np.concatenate(oC);qx=np.floor((x[:,:,0].mean(1)+140)/94)*10+np.floor((x[:,:,2].mean(1)+140)/94) if not fr and not rng else np.zeros(len(x))
    for q in np.unique(qx):tot['far' if fr else 'small']=tot.get('far' if fr else 'small',0)+P.mesh(x[qx==q],c[qx==q],'col',200,group='map',name='small')
a=f4('lamps.f32',6)
if len(a):
    c=(a[:,0,3:6]//40*40+20).astype(int).clip(0,255)
    for u in np.unique(c,axis=0):tot['lamps']=tot.get('lamps',0)+P.mesh(a[(c==u).all(1)][:,:,:3],None,'one',200,group='lamp',name='lamp',rgb=[int(v) for v in u])
if I.get('signPages'):
    q=np.fromfile(O+'signs.f32','<f4').reshape(-1,18)
    for k in range(I['signPages']):
        T=[];U=[]
        for r in q[q[:,0]==k]:
            p=r[1:13].reshape(4,3);x0,y0,x1,y1=r[13:17]/1024;u=[(x0,y0),(x0,y1),(x1,y1),(x1,y0)]
            for t in((0,1,2),(0,2,3)):
                T.append(p[list(t)]);U.append([u[i] for i in t])
                if r[17]:T.append(p[list(t[::-1])]);U.append([u[i] for i in t[::-1]])
        P.tex(f'sign{k}',O+f'sign{k}.rgba',1024,1024,200);tot['signs']=tot.get('signs',0)+P.mesh(np.array(T),np.array(U),'uv',200,group='map',name=f'sign{k}',tex=f'sign{k}')
pines=None
if I.get('pines'):
    a=f4('pine.f32',6);t=np.concatenate([a,a[:,::-1]]) if 0 else a;P.mesh(t[:,:,:3],t[:,0,3:6].astype(int),'col',2000,group='pine',name='pine');n=np.fromfile(O+'pines.f32','<f4').reshape(-1,6);n=n[np.hypot(n[:,0],n[:,2])<275];pines=[[round(float(v),2) for v in r] for r in n]
if key=='kiln':
    P.tex('slag',O+'slag.rgba',512,512,24);n=14;s=22/n;T=[];U=[]
    for i in range(n):
        for j in range(n):
            x,z=-11+i*s,-11+j*s;q=[(x,-6.62,z),(x,-6.62,z+s),(x+s,-6.62,z+s),(x+s,-6.62,z)];u=[((p[0]+11)/22,(p[2]+11)/22) for p in q]
            for t in((0,1,2),(0,2,3)):T.append([q[k] for k in t]);U.append([u[k] for k in t])
    P.mesh(np.array(T),np.array(U),'uv',300,group='slag',name='slag',tex='slag')
if key=='breaker':
    P.tex('sea',O+'sea.rgba',1024,512,160);T=[];U=[];y=-.42
    for i in range(20):
        for j in range(10):
            x,z=-200+i*20,-245+j*20;q=[(x,y,z),(x,y,z+20),(x+20,y,z+20),(x+20,y,z)];u=[((p[0]+200)/400,(p[2]+245)/200) for p in q]
            for t in((0,1,2),(0,2,3)):T.append([q[k] for k in t]);U.append([u[k] for k in t])
    P.mesh(np.array(T,float),np.array(U),'uv',100,group='sea',name='sea',tex='sea')
if 1:
    for k in range(4):
        P.tex(f'sky{k}',(O if not rng else 'out/kiln/')+f'sky{k}.rgba',1024,1024,144);T=[];U=[];A,B=24,20;f=lambda i,j:(lambda a,e:(math.cos(e)*math.cos(a),math.sin(e),math.cos(e)*math.sin(a)))((k+i/A)*math.pi/2,-.16+(math.pi/2+.16)*j/B);g=lambda i,j:(np.clip(i/A,.0008,.9992),np.clip(1-j/B,.001,.999))
        for i in range(A):
            for j in range(B):
                q=[f(i,j),f(i,j+1),f(i+1,j+1),f(i+1,j)];u=[g(i,j),g(i,j+1),g(i+1,j+1),g(i+1,j)]
                for t in((0,1,2),(0,2,3)):T.append([q[y] for y in t]);U.append([u[y] for y in t])
        T=np.array(T);U=np.array(U);n=nrm(T);flip=(n*T.mean(1)).sum(1)>0;T[flip]=T[flip][:,::-1];U[flip]=U[flip][:,::-1];P.mesh(T,U,'uv',20000,group='sky',name=f'sky{k}',tex=f'sky{k}')
# below the sky's edge, so that nobody sees out from up high
sk=np.fromfile((O if not rng else 'out/kiln/')+'sky0.rgba',np.uint8).reshape(1024,1024,4)[1000,:,:3].mean(0);T=[];n_=24;E=[-.15,-.5,-1.1,-1.56];pt3=lambda i,j:(math.cos(E[j])*math.cos(i/n_*2*math.pi)*.995,math.sin(E[j])*.995,math.cos(E[j])*math.sin(i/n_*2*math.pi)*.995)
for i in range(n_):
    for j in range(3):
        q=[pt3(i,j),pt3(i+1,j),pt3(i+1,j+1),pt3(i,j+1)]
        for t in((0,1,2),(0,2,3)):T.append([q[y] for y in t])
T=np.array(T);n=nrm(T);flip=(n*T.mean(1)).sum(1)>0;T[flip]=T[flip][:,::-1];P.mesh(T,np.repeat(sk[None].astype(int),len(T),0),'col',20000,group='sky',name='under')
if rng:
    # ground all round the range, for whoever flies over the wall
    q=[(420+280*math.cos(k/48*2*math.pi),-.25,280*math.sin(k/48*2*math.pi)) for k in range(48)];T=np.array([[(420,-.25,0),q[(k+1)%48],q[k]] for k in range(48)],float);P.mesh(T,np.tile([[104,64,70]],(len(T),1)),'col',200,group='map',name='plain')
# the little map in the corner
if not rng:
    from PIL import ImageDraw
    M=json.load(open('out/maps.json'))[key];Z=1024;k=Z/280;im=Image.new('RGBA',(Z,Z),(13,9,15,255));d=ImageDraw.Draw(im);pt=lambda x,z:(Z/2-x*k,Z/2-z*k);poly=[pt(*c) for c in M['corners']];d.polygon(poly,fill=(34,24,36))
    if key=='breaker':d.polygon([pt(140,-59),pt(-140,-59),pt(-90,-100),pt(90,-100)],fill=(31,90,96))
    if key=='deadstick':d.polygon([pt(125,-43),pt(-125,-43),pt(-125,-73),pt(125,-73)],fill=(74,70,80))
    circ=lambda x,z,r,**q:d.ellipse([pt(x+r,z+r),pt(x-r,z-r)],**q)
    if key=='whiteout':circ(0,0,42,fill=(44,74,106),outline=(127,200,232),width=4)
    for o in M['spirals']:circ(o['x'],o['z'],o['r1'],fill=(109,88,102))
    if M['pit']:circ(0,0,34,outline=(109,74,82),width=4);circ(0,0,8,fill=(255,106,33))
    for s_ in M['solids']:
        if s_['k'] in('gantry','skirt') or s_.get('coil'):continue
        c,s2=math.cos(s_['yaw']),math.sin(s_['yaw']);q=[pt(s_['x']+a*s_['hx']*c+b*s_['hz']*s2,s_['z']-a*s_['hx']*s2+b*s_['hz']*c) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))];d.polygon(q,fill=(84,68,80) if s_.get('thick') or s_['y0']>2 else (141,120,128))
    for o in M['rounds']:
        if o['k']!='cab':circ(o['x'],o['z'],o['r'],fill=(141,120,128))
    d.line(poly+[poly[0]],fill=(183,167,172),width=5);im=im.resize((512,512),Image.LANCZOS);open('/tmp/chart.rgba','wb').write(im.tobytes());P.tex('chart','/tmp/chart.rgba',512,512,48)
# parked cars, lit where they stand
done={}
for c,x,y,z,yaw in I.get('cars',[]):
    k=(c,round(yaw%(2*math.pi),2))
    if k not in done:
        A=[]
        for g in['body','turret','wheelF','wheelR']:
            try:a=np.fromfile(f'out/cars/g_{c}_{g}.f32','<f4').reshape(-1,3,12).astype(float);s=np.fromfile(f'out/cars/g_{c}_{g}.see','<u4')
            except FileNotFoundError:continue
            a=a[s>12]
            if g[:5]=='wheel':
                R=g=='wheelR';q=S[c]
                for sd in(1,-1):b=a.copy();b[:,:,[0,3]]*=sd;b[:,:,[2,5]]*=sd;b[:,:,:3]+=[sd*(q['trr'] if R else q['trf']),(q['Rr'] if R else q['R']),q['ra'] if R else q['fa']];A.append(b)
            else:A.append(a)
        a=np.concatenate(A);co,si=math.cos(yaw),math.sin(yaw);r=lambda v:np.stack([v[...,0]*co+v[...,2]*si,v[...,1],-v[...,0]*si+v[...,2]*co],-1);T=r(a[:,:,:3]);nn=r(a[:,:,3:6]).sum(1);nn/=np.linalg.norm(nn,axis=1,keepdims=True)+1e-9;col=np.where(a[:,:1,9]>.5,np.minimum(a[:,0,6:9],1)*.12,a[:,0,6:9]);cl=light(col,nn,sun,LT)//14*14;u,ix=np.unique(cl,axis=0,return_inverse=True);ix=ix.ravel();oT=[];oC=[]
        for i in range(len(u)):t=thin(T[ix==i],.028,False);oT.append(t);oC.append(np.repeat(u[i:i+1],len(t),0))
        done[k]=dict(T=np.concatenate(oT),C=np.concatenate(oC),at=[])
    done[k]['at'].append([round(v,3) for v in(x,y,z)])
parked=[]
for i,(k,d) in enumerate(done.items()):
    r=.0;tot['parked']=tot.get('parked',0)+len(d['T'])*len(d['at']);P.mesh(d['T'],d['C'],'col',5000,group='parked',name=f'car{i}');parked.append(d['at'])
n=P.save(f'out/map_{key}',sun=I['sun'],light=LT,air=I['look']['air'],dust=I['look']['dust'],pines=pines,parked=parked or None);print(key,tot,'pages',I['pages'],round(I.get('D',9),1),'MB',round(n/1e6,2),'items',len(P.blobs))
