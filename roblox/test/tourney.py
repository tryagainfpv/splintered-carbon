# bots fight, one of each car: tourney.py <rounds per arena> <seeds>. Rounds are 4 minutes
import subprocess,sys,os,re,collections;from concurrent.futures import ThreadPoolExecutor;os.chdir('/home/claude/rbx')
src=open('test/bots.py').read().replace('test/bots.luau','test/tourney.luau').split('r=subprocess')[0];sys.argv=['x',sys.argv[1],'kiln,breaker,deadstick,whiteout,tangle,foundry']+sys.argv[2:];seeds=int(sys.argv[3]);sys.argv=sys.argv[:3]
exec(src.replace("lv=sys.argv[3] if len(sys.argv)>3 else '2'","lv='2'"));B=open('test/botsall.luau').read()
def go(i):
    f=f'test/t_{i}.luau';open(f,'w').write(B.replace('SEED',str(i*77+5)));r=subprocess.run(['/home/claude/luau-lang/luau/build/luau','-O2','--codegen',f],capture_output=True,text=True);os.remove(f);return r.stdout+r.stderr
C=collections.defaultdict(lambda:[0]*5);D=collections.defaultdict(lambda:[0,0])
with ThreadPoolExecutor(2) as ex:
    for o in ex.map(go,range(seeds)):
        for l in o.split('\n'):
            q=l.split()
            if q[:1]==['CAR']:
                for i in range(5):C[q[1]][i]+=float(q[2+i])
            elif q[:1]==['DMG']:D[q[1]][0]+=float(q[2]);D[q[1]][1]+=int(q[3])
            elif l:print(l[:200])
tot=sum(v[3] for v in C.values())/sum(v[0] for v in C.values())
print('car         min  dmg/min taken/min kills/min deaths/min  k/d   score(1=average)')
for c,v in C.items():
    t=v[0];print(f'{c:10} {t:5.0f} {v[1]/t:7.1f} {v[2]/t:7.1f} {v[3]/t:9.3f} {v[4]/t:9.3f} {v[3]/max(1,v[4]):6.2f} {v[3]/t/tot:6.2f}')
print({k:(round(v[0]/v[1],1),v[1]) for k,v in sorted(D.items()) if v[1]});print({k:round(v[0]) for k,v in sorted(D.items()) if '_' not in k});print({k:round(v[0]/C[k.split('_')[0]][0],1) for k,v in D.items() if '_' in k and k.split('_')[1] in('swarm','ram','bite','artillery','scream','freeze','hook','gun')})
