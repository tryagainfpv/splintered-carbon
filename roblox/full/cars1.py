# the vehicles' moving groups, for the visibility pass
import json,numpy as np
S=json.load(open('out/specs.json'));I=json.load(open('out/cars/info.json'));G={}
def rd(c,k):return np.fromfile(f'out/cars/{c}_{k}.f32','<f4').reshape(-1,3,12)
for c in S['order']:
    P={k:rd(c,k) for k in I['cars'][c]['parts']};g={'body':[P[k] for k in('B','T','GL','TL','RB') if k in P]}
    if 'TU' in P:g['turret']=[P['TU']]
    for k in P:
        if k[0]=='G' and k[1:].isdigit():g['spin'+k[1:]]=[P[k]]
    g['wheelF']=[P['WF']];g['wheelR']=[P['WR']]
    if 'FK' in P:g['fork']=[P['FK'],P['FB']];g['head']=[P['RH'],P['RV']]
    if 'RA' in P:
        a=P['RA'];u=a[:,:,10].mean(1);f=a[:,:,11].mean(1);x=a[:,:,0].mean(1);g['body'].append(a[(u<=.5)&(f<=.5)])
        for q,n in((x>0,'L'),(x<=0,'R')):g['armU'+n]=[a[q&(u>.5)]];g['armF'+n]=[a[q&(f>.5)]]
    for n,L in g.items():
        a=np.concatenate(L);a.astype('<f4').tofile(f'out/cars/g_{c}_{n}.f32');a[:,:,:3].astype('<f4').tofile(f'out/cars/g_{c}_{n}.tri');G[f'{c}_{n}']=len(a)
json.dump(G,open('out/cars/groups.json','w'));print(len(G),sum(G.values()))
