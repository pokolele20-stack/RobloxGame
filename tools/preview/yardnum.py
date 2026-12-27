"""Замеры жизни двора по записи сцены yard: python3 -I tools/preview/yardnum.py wide_14_30 [гц]. Стопы: юз и высота, прыжки суставов, статуи, как близко питомцы друг к другу."""
import json,sys,numpy as np
n=sys.argv[1]; hz=float(sys.argv[2]) if len(sys.argv)>2 else 30
F=[json.loads(l) for l in open(f'out/trailer/{n}.jsonl')]; F=[f['p'] for f in F if f.get('p')]; F=[f for f in F if 'visit' in f['pets']] if 'chase' in n else F
geo={}
def M(k): a=np.array(k); return a[3:].reshape(3,3),a[:3]
B=M(F[0]['base']); roles=sorted(F[0]['pets'])
UP={}
import pathlib
env=__import__('os').environ.get
ids={'chief':env('CHIEF','storm_wolf'),'guard':env('GUARD','moss_shoebill'),'imp':env('IMP','frost_jerboa'),'visit':env('VISIT','snow_markhor')}
for r in roles: UP[r]={k:v.get('parent') for k,v in json.load(open(f'assets/models/{ids[r]}.json'))['nodes'].items()}
ang=lambda R:np.arccos(np.clip((np.trace(R)-1)/2,-1,1))
for r in roles:
    P=[{k:M(v) for k,v in f['pets'][r][0].items()} for f in F]; C=[f['pets'][r][1] for f in F]
    legs=[b for b in P[0] if b.startswith('Leg') and (b.endswith('3') or b.endswith('2') and b[:-1]+'3' not in P[0])]
    out=[]
    for b in legs:
        y=np.array([p[b][1][1] for p in P]); xz=np.array([p[b][1][[0,2]] for p in P]); 
        base=np.percentile(y,8); worst=(0,0); start=None
        for i in range(1,len(P)):
            step=np.linalg.norm(xz[i]-xz[i-1])*hz
            if abs(y[i]-y[i-1])*hz<0.35 and y[i]<base+.35 and step<2.5:
                if start is None: start=i-1
                far=np.linalg.norm(xz[i]-xz[start])
                if far>worst[0]: worst=(far,C[i])
            else: start=None
        out.append(f'{b} {worst[0]:.2f}@{worst[1]:.1f}')
    J=[]
    for i in range(1,len(P)):
        for b,u in UP[r].items():
            if not u: continue
            a=P[i-1][u][0].T@P[i-1][b][0]; c=P[i][u][0].T@P[i][b][0]; J.append((ang(a.T@c)*hz/30,b,C[i]))
    # Щелчок: поворот больше 0,35 за один кадр, а кадр до и после почти стоит. Быстрый шаг тянется несколько кадров и сюда не попадает.
    G={}
    for v,b,c in J: G.setdefault(b,[]).append((v,c))
    pop=sorted([(round(g[i][0],2),b,round(g[i][1],2),i+1) for b,g in G.items() for i in range(1,len(g)-1) if g[i][0]>.35 and max(g[i-1][0],g[i+1][0])<.45*g[i][0]],reverse=True)
    print(r,'щелчков поз:',len(pop),pop[:8])
    J.sort(reverse=True); best={}
    for v,b,c in J:
        if b not in best: best[b]=(v,c)
    still=0; most=(0,0)
    for i in range(1,len(P)):
        mv=max(np.linalg.norm(P[i][b][1]-P[i-1][b][1]) for b in P[i])*hz
        still=still+1 if mv<0.02 else 0
        if still>most[0]: most=(still,C[i])
    print(r,'юз опорной:',', '.join(out)); print('   суставы, рад за кадр:',', '.join(f'{b} {v:.2f}@{c:.1f}' for b,(v,c) in list(best.items())[:7]),'| замер:',f'{most[0]/hz:.2f} c @{most[1]:.1f}')
R={'chief':1.5,'guard':1.0,'imp':.8}
for i,a in enumerate(roles):
    for b in roles[i+1:]:
        d=[]
        for f in F:
            A=np.array([M(v)[1] for v in f['pets'][a][0].values()]); Q=np.array([M(v)[1] for v in f['pets'][b][0].values()]); d.append((np.linalg.norm(A[:,None]-Q[None],axis=2).min(),f['pets'][a][1]))
        d.sort(); print(a,b,'ближе всего между костями',' '.join(f'{x:.1f}@{c:.1f}' for x,c in d[::max(1,len(d)//40)][:4]))
