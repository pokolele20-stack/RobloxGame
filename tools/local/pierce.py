"""pierce.py <вид> [метки через запятую|all] [head: только голова и туловище] : какие кости зверя проходят сквозь игрока, на какую глубину и в каких кадрах. Сидящий в седле касается бёдрами, поэтому смотреть приход, посадку, сход, прощание.
Запускать после прогона: W=sit,down bash tools/local/ride.sh <вид> && python3 tools/local/pierce.py <вид>. Без меток берёт всё от прихода до прощания. Плохо: голова, торс, ноги и туловище зверя глубже 0,2 дольше пары кадров; шерсть и грива у рук и бёдер это касание."""
import sys,json,numpy as np
sys.path.insert(0,'tools/local'); import pv
from view import cf
D=json.load(open(f'out/local/{sys.argv[1]}.json')); F=D['frames']; bones,names,par,ms,pal=pv.load(D['kind'])
want=sys.argv[2].split(',') if len(sys.argv)>2 else ['приход','посадка','сел','сход','ушёл']
if want==['all']: want=list(dict.fromkeys(f['mark'] for f in F))
HEAD=len(sys.argv)>3
L=[]
for key,P,c,b,wt in ms:
    wt=wt/wt.sum(1)[:,None]; L.append((key,P,[(i,np.where(b==i,wt,0).sum(1)) for i in range(len(names))],b[np.arange(len(b)),wt.argmax(1)].astype(int)))
res={}; s=None
for n,f in enumerate(F):
    s=f.get('s') or s
    if 'rig' not in f or f['mark'] not in want: continue
    for key,P,wl,own in L:
        if key in ('GlowCore','GlowVein') and f.get('core',0)>.3: continue # растянутый свет почти прозрачен
        q=np.zeros_like(P)
        for i,ww in wl:
            m=ww>0
            if m.any(): R,t=cf(f['rig'][names[i]]); q[m]+=ww[m,None]*(((P[m]-np.array(bones[names[i]]))*s)@R.T+t)
        T=q.reshape(-1,3,3); pts=np.concatenate([T.mean(1),(T[:,0]+T[:,1])/2,(T[:,1]+T[:,2])/2,(T[:,0]+T[:,2])/2,T[:,0],T[:,1],T[:,2]]); who=np.tile(own.reshape(-1,3)[:,0],7)
        for nm,(a,size) in f['man'].items():
            if HEAD and nm!='Head' and 'Torso' not in nm: continue
            R,t=cf(a); v=np.abs((pts-t)@R); d=(np.array(size)/2-v).min(1); m=d>.1
            for i in set(who[m]):
                k=(f['mark'],names[i],nm); r=res.setdefault(k,[0,[],n]); x=d[m&(who==i)].max(); r[0]=max(r[0],x); r[1].append(n)
base={m:next(i for i,f in enumerate(F) if f['mark']==m) for m in want if any(f['mark']==m for f in F)}
for (m,bn,nm),(d,ns,_) in sorted(res.items(),key=lambda x:(x[0][0],x[1][1][0])):
    print(f'{m:8} {bn:10} сквозь {nm:14} {d:.2f}  кадры {ns[0]-base[m]}..{ns[-1]-base[m]} ({len(ns)})')
