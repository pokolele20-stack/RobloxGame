"""gap.py <вид> <метка> <начало имён костей через запятую> [с какого кадра метки] [части тела] : сколько studs от этих костей зверя до игрока. Меньше нуля: задевает."""
import sys,json,numpy as np
sys.path.insert(0,'tools/local'); import pv
from view import cf
k,mark,pre=sys.argv[1:4]; go=int(sys.argv[4]) if len(sys.argv)>4 else 0; part=sys.argv[5].split(',') if len(sys.argv)>5 and sys.argv[5]!='-v' else None
D=json.load(open(f'out/local/{k}.json')); bones,names,par,ms,pal=pv.load(D['kind'])
ids={i for i,n in enumerate(names) if any(n.startswith(p) for p in pre.split(','))}
L=[]
for key,P,c,b,wt in ms:
    wt=wt/wt.sum(1)[:,None]; own=b[np.arange(len(b)),wt.argmax(1)].astype(int).reshape(-1,3)[:,0]; m=np.isin(own,list(ids)); m3=np.repeat(m,3)
    if m.any(): L.append((P[m3],[(i,np.where(b[m3]==i,wt[m3],0).sum(1)) for i in range(len(names))],own[m]))
best={}; line=[]; s=None; n0=None
for n,f in enumerate(D['frames']):
    s=f.get('s') or s
    if f['mark']!=mark or 'rig' not in f: continue
    n0=n if n0 is None else n0
    if n-n0<go: continue
    low=9
    for P,wl,own in L:
        q=np.zeros_like(P)
        for i,ww in wl:
            m=ww>0
            if m.any(): R,t=cf(f['rig'][names[i]]); q[m]+=ww[m,None]*(((P[m]-np.array(bones[names[i]]))*s)@R.T+t)
        T=q.reshape(-1,3,3); pts=np.concatenate([T.mean(1)]+[T[:,a]*(1-w)+T[:,(a+1)%3]*w for a in range(3) for w in (0,.25,.5,.75)]); who=np.tile(own,13)
        for nm,(a,size) in f['man'].items():
            if nm=='HumanoidRootPart' or part and not any(p in nm for p in part): continue
            R,t=cf(a); v=np.abs((pts-t)@R)-np.array(size)/2; d=np.linalg.norm(np.maximum(v,0),axis=1)+np.minimum(v.max(1),0)
            j=d.argmin(); low=min(low,d[j])
            for i in set(who[d<best.get('lim',1.2)]):
                x=d[who==i].min(); z=(names[i],nm)
                if x<best.get(z,(9,0))[0]: best[z]=(x,n-n0)
    line.append((n-n0,low))
best.pop('lim',None)
if "-v" in sys.argv: print(" ".join("%d:%.1f"%x for x in line))
print(k,mark,'ближе всего %.2f на кадре %d'%min((x,n) for n,x in line))
for z,(x,n) in sorted(best.items(),key=lambda a:a[1])[:12]: print('  %s - %s %.2f кадр %d'%(*z,x,n))
