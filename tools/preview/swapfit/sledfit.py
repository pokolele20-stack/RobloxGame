# sledfit.py сани шагов: сдвиги опор и центра тяжести сцены под сани. Углы не меняются. Пишет out/sf_<сани>.json
import sys,os,json; S_,N_=sys.argv[1],int(sys.argv[2]); W_=sys.argv[3] if len(sys.argv)>3 else 'over'; sys.path.insert(0,'out')
BASE='out/cur.json' if W_=='over' else f'out/opt_{W_}.json'; OUT=f'out/sf_{S_}.json' if W_=='over' else f'out/sf_{W_}_{S_}.json'
import numpy as np
H=json.load(open('out/holds.json'))[S_]; OV=json.load(open('out/holds_over.json')).get(S_,{}); H.update(OV)
if S_=='start': H=None
RID=json.load(open('out/seatfit.json')); RD=np.array([0,*RID[S_]['rider'][:2]])-(np.array([0,*RID['start']['rider'][:2]]) if S_=='start' else 0)
PD=np.array([0,*RID[S_]['pal'][:2]])-(np.array([0,*RID['start']['pal'][:2]]) if S_=='start' else 0)
if H: # начало каюра и конец нового каюра: стопы там же, где в обычной езде
    sys.argv=['x']; sys.path.insert(0,'tools/preview'); import seatfk,importlib.util; sys.path.remove('tools/preview')
    src_=open('out/seatplace.py').read().split("if __name__")[0]; g_={'__name__':'q'}; exec(compile(src_,'sp','exec'),g_)
    hs=open('out/holds.py').read(); g2={}; exec(compile(hs[:hs.index('out={}')],'h','exec'),g2)
    st=np.array([0,*(np.array(list(map(float,next(l for l in open('out/seats.txt') if l.startswith(S_+' ')).split()[2:4]))))])
    bd=g_['rider'](np.array(RID[S_]['rider']),st)[0]; bd=seatfk.body(*bd)
    for names,side in ((('O.LF1','N.LF3'),'Left'),(('O.RF1','N.RF2'),'Right')):
        c,r,z_=bd[side+'Foot']; q=c-np.array([0,z_[1]/2,0]); best=(99,)
        for x in (q[0]-.1,q[0],q[0]+.1):
            for zz in np.arange(q[2]-.5,q[2]+.51,.1):
                k,y=g2['foot'](g2['S'][S_],x,zz,0,q[1],1.); k+=.6*abs(zz-q[2])+.6*abs(x-q[0])
                if k<best[0]: best=(k,x,y,zz)
        for n_ in names: H[n_]=[float(v) for v in best[1:]]
        print(S_,names,np.round(q,2),'->',np.round(best,2))
seats={l.split()[0]:np.array(list(map(float,l.split()[1:]))).reshape(2,3) for l in open('out/seats.txt')}
SW=float(os.environ.get('SW','60')); MG=float(os.environ.get('MG','0'))
F=seats[S_][0]-seats['start'][0]; Hd=seats[S_][1]-seats['start'][1]
ID0={('old','LF',0):'O.LF1',('old','RF',0):'O.RF1',('old','LF',1):'O.LF2',('old','RF',1):'O.RF2',('old','RH',0):'O.RH',('old','LH',1):'O.LH',('new','RH',0):'N.RH',('new','LF',0):'N.LF1',('new','LF',1):'N.LF2',('new','LF',2):'N.LF3',('new','RF',0):'N.RF1',('new','RF',1):'N.RF2'}
m0_=json.load(open('out/cur.json')); mw=json.load(open(BASE)); ID={}
for b in('old','new'):
    for l in('LH','RH','LF','RF'):
        for i,h in enumerate(mw[b][l]['hold']):
            if 'at' not in h: continue
            nm=[v for (b2,l2,i2),v in ID0.items() if b2==b and l2==l and np.linalg.norm(np.array(m0_[b][l]['hold'][i2]['at']['v'])-h['at']['v'])<.02]
            ID[(b,l,i)]=nm[0] if nm else f'{b[0].upper()}.{l}+{i}'
if H: # опоры, которых в стойке нет
    TS=np.array(H['N.RF1'][:3])-[.6,6.14,2.95]
    for (b,l,i),nm in ID.items():
        if nm in H: continue
        h=mw[b][l]['hold'][i]; q=np.array(h['at']['v'])
        if l[1]=='F':
            q=q+np.array(H['O.LF2'][:3])-[.45,3.08,.2]; best=(99,)
            for x in np.arange(-1.7,-.7,.1):
                for zz in np.arange(q[2]-.5,q[2]+.51,.1):
                    k,y=g2['foot'](g2['S'][S_],x,zz,h.get('yaw',0),q[1],.6); k+=.7*abs(zz-q[2])+.7*abs(x-q[0])
                    if k<best[0]: best=(k,x,y,zz)
            H[nm]=[float(v) for v in best[1:]]
        else: H[nm]=[H['N.RH'][0]+q[0]+.75,H['N.RH'][1]+q[1]-6.22,H['N.RH'][2]+q[2]-2.95]
        print(S_,nm,np.round(q,2),'->',np.round(H[nm],2))
SH={}
def shift(m):
    for (b,l,i),n in ID.items():
        h=m[b][l]['hold'][i]; new=np.array(H[n][:3]) if H else np.array(h['at']['v']); SH[n]=new-np.array(h['at']['v']); h['at']['v']=new.tolist()
    return m
os.environ['REF']=BASE
if W_=='over': S=open('out/opt.py').read()
else: exec(open('out/optw.py').read().split("sys.argv=['opt.py'")[0].replace('W_=sys.argv[1]; N_=sys.argv[2]; ',''))
src=S.split("loss=lambda")[0].replace('FPS=60;',f"FPS={os.environ.get('FPS','30')};")
src=src.replace("if os.path.exists(R0+f'out/tempo.py')","m=shift(m)\nif os.path.exists(R0+f'out/tempo.py')")
src=src.replace("T[b+'sled']=60*hg(r+EX[b]-fld(loc))","T[b+'sled']=SW*hg(AL[:,None]*(r+EX[b]+MG-fld(loc)))")
src=src.replace('hg(sp-float(os.environ.get("SP",".24")))','hg(AL[1:,None]*(sp-float(os.environ.get("SP",".24"))))')
assert 'AL[1:,None]' in src and 'AL[:,None]' in src
src=src.replace("P=tu.tree_map(lambda a,b,c:a+b*c,Z0,z,S1); T={}","P=build(z); T={}")
i=src.index("    T['keep']="); j=src.index("    return T",i); src=src[:i]+"    T['keep']=keep(z)\n"+src[j:]
src=src.replace("T[b+'speed']=","T[b+'speed']=",1).replace('''        sp=jnp.stack([ang(''','''        X0=X; X,turn=melt(b,X,turn); T[b+'melt']=sum(900*(jnp.where((k>=1)&(ts>-.86),1.,0.)*hg(nrm(X[l.replace('Hand','Wrist').replace('Foot','Ankle')][0]-X0[l.replace('Hand','Wrist').replace('Foot','Ankle')][0])-.03)).sum() for l,(v,k) in miss.items() if 'Palm' not in l)
        sp=jnp.stack([ang(''',1)
assert 'melt(b' in src
sys.path[:]=['out']+[p for p in sys.path if p!='tools/preview']; sys.argv=['opt.py','over','1',S_,'0']
exec(src)
# Как на экране: поза обычной езды тает 0,48 с (руки 0,54 с), см. Swap.luau
def _rest(): # последний кадр обычной езды перед сценой, запись swap_1_<сани>_old_pre
    for l in open(f'out/trailer/swap_1_{S_}_old_pre.jsonl'):
        q=json.loads(l).get('p')
        if isinstance(q,dict) and q['t']<-3: p=q
    M_=lambda c:(np.array(c[:3],float),np.array(c[3:],float).reshape(3,3)); sp_,sr=M_(p['sled']); R_={}
    for b,w in zip('on',p['who']):
        fr={k:M_(w[PART[k]][0]) for k in ORDER}; UPj={"Waist":"Root","Neck":"Waist","LeftShoulder":"Waist","RightShoulder":"Waist","LeftElbow":"LeftShoulder","RightElbow":"RightShoulder","LeftWrist":"LeftElbow","RightWrist":"RightElbow","LeftHip":"Root","RightHip":"Root","LeftKnee":"LeftHip","RightKnee":"RightHip","LeftAnkle":"LeftKnee","RightAnkle":"RightKnee"}
        R_[b]=dict(turn={k:fr[u][1].T@fr[k][1] for k,u in UPj.items()},root=(sr.T@(fr['Root'][0]-sp_),sr.T@fr['Root'][1]),up=UPj)
    return -1.15,R_
T0_,REST=_rest(); print('начало',T0_)
_e=lambda u:(lambda v:v*v*(3-2*v))(np.clip(u,0,1)); K1=_e(np.clip((ts-T0_)/.75/.4,0,9)**1.15); K2=_e(np.clip((ts-T0_)/.75/.44,0,9)**1.15); i0=int(np.argmin(abs(ts-T0_))); AL=jnp.array((ts>=T0_-.02)*1.)
def melt(b,X,turn):
    r=REST[b]; tu_={}; I3=jnp.broadcast_to(jnp.eye(3),(len(ts),3,3)); rl=o if b=='o' else n
    for k in ORDER:
        if k=='Root': continue
        u=K2 if ('Sho' in k or 'Elb' in k or 'Wri' in k) else K1
        if k=='Waist': pass
        off=turn[k][i0].T@jnp.array(r['turn'][k]); tr=turn[k]; w=u<1
        full=tr@slerp(jnp.broadcast_to(off,(len(ts),3,3)),I3,jnp.array(u)); tu_[k]=jnp.where(jnp.array(w)[:,None,None],full,tr)
    tu_['Root']=turn['Root']
    p,R=X['Root']; rp=mv(rl.B,jnp.array(r['root'][0]))+rl.b; rR=rl.B@jnp.array(r['root'][1])
    op=R[i0].T@(rp[i0]-p[i0]); oR=R[i0].T@rR[i0]; u=jnp.array(K1)
    Rn=R@slerp(jnp.broadcast_to(oR,(len(ts),3,3)),I3,u); pn=p+mv(R,op[None]*(1-u)[:,None]); w=jnp.array(K1<1); Y={'Root':(jnp.where(w[:,None],pn,p),jnp.where(w[:,None,None],Rn,R))}
    for k in ORDER[1:]:
        po,Ro=Y[r['up'][k]]; RR=Ro@tu_[k]; Y[k]=(po+mv(Ro,jnp.array(BP[k]))+mv(RR,jnp.array(BK[k])),RR)
    return Y,tu_
def zone(b,t): # сдвиг по высоте тела: у чего он сейчас
    f,h=F,Hd; T_=SH['N.RF1']*np.array([0,1,1]) if H else np.zeros(3)
    L=SH.get('O.LF2',SH['O.RF2'])*np.array([0,1,1]); D=(SH['O.LF1']+SH['O.RF1'])/2*np.array([0,1,1]); Nl=(SH['N.LF1']+SH['N.RF1'])/2*np.array([0,1,1]); Nf=0
    if W_=='frog': A_={'o':[(-1.15,f+RD),(-.76,.5*f+.5*L),(-.5,L),(.06,L),(.26,Nl),(.46,Nl),(1.12,h+.5*PD),(1.4,h+PD),(2.35,h+PD)],'n':[(-1.15,h+PD),(-.72,Nl),(.46,Nl),(.62,.5*Nl+.5*T_),(.95,SH['N.LF2']),(1.35,f+RD),(2.35,f+RD)],'p':[(0,Nl),(9,Nl)]}[b]
    elif W_=='flag': R_=SH['O.LF+1']*np.array([1,1,1]); A_={'o':[(-1.15,f+RD),(-.76,.5*f+.5*L),(-.12,R_),(.3,R_),(.45,.5*R_+.5*T_),(.7,T_),(1.12,h+.5*PD),(1.4,h+PD),(2.35,h+PD)],'n':[(-1.15,h+PD),(-.72,Nl),(-.1,Nl),(.12,T_),(.5,T_),(.95,SH['N.LF2']),(1.35,f+RD),(2.35,f+RD)],'p':[(0,Nl),(9,Nl)]}[b]
    else: A_={'o':[(-1.15,f+RD),(-.76,.5*f+.5*L),(-.5,L),(.06,L),(.28,T_),(.64,T_),(1.12,h+.5*PD),(1.4,h+PD),(2.35,h+PD)],'n':[(-1.15,h+PD),(-.72,Nl),(-.2,Nl),(.63,Nl),(.75,T_),(.96,SH['N.LF2']),(1.35,f+RD),(2.35,f+RD)],'p':[(.1,Nl),(.28,Nl),(.64,T_*.6+Nl*.4)]}[b]
    ts_=[a for a,_ in A_]; return np.array([np.interp(t,ts_,[v[k] for _,v in A_]) for k in range(3)])
KO_=[k[0] for k in m['old']['mass']]; KN_=[k[0] for k in m['new']['mass']]; KP=[k[0] for k in m['palms']]
LIMB=('LH','RH','LF','RF'); KNOT=[-1.15,-.55,.15,.8,1.3]
hat=lambda T: jnp.array([[np.interp(t,KNOT,np.eye(5)[j]) for j in range(5)] for t in T])
WB={b:hat([k[0] for k in m[q]['lean']]) for b,q in(('o','old'),('n','new'))}
WL={b:{l:hat([k[0] for k in m[q][l]['free']]) for l in LIMB} for b,q in(('o','old'),('n','new'))}
def fk(f,l): # кисть от плеча, лодыжка от бедра, x наружу
    i=0 if l[0]=='L' else 1
    if l[1]=='H': a,b_,w=f[4+i],f[6+i],f[8+i]; v=np.array([.5,-.774*np.cos(a)-.807*np.cos(a+b_),-.774*np.sin(a)-.807*np.sin(a+b_)]); return np.array([v[0]*np.cos(w)-v[1]*np.sin(w),v[1]*np.cos(w)+v[0]*np.sin(w),v[2]])
    h,k=f[i],f[2+i]; return np.array([0,-.92*np.cos(h)-1.01*np.cos(h-k),-.92*np.sin(h)-1.01*np.sin(h-k)])
if H:
    seat0=np.zeros(3); ps={w:(g_[w](np.array((RID[S_][w]+[0]*8)[:7 if w=='rider' else 8]),seat0)[0][0]) for w in('rider','pal')}; old_={'rider':g_['rider'](np.array([0,0,1.5,1.4,0,0,0.]),seat0)[0][0],'pal':g_['pal'](np.array([0,0,1.4,1.12,0,0,0.,0]),seat0)[0][0]}
    dl={w:np.array([fk(ps[w],l)-fk(old_[w],l) for l in LIMB]) for w in ps}
else: dl={w:np.zeros((4,3)) for w in('rider','pal')}
def limbs(a,b_): z_=np.zeros((4,5,3)); z_[:,0]=a; z_[:,4]=b_; return jnp.array(z_)
HK=list(ID.values()); H0=jnp.array([m[b][l]['hold'][i]['at']['v'] for b,l,i in ID])
I={'o':jnp.array([zone('o',t) for t in KO_]),'n':jnp.array([zone('n',t) for t in KN_]),'p':jnp.array([zone('p',t) for t in KP]),'ol':limbs(dl['rider'],dl['pal']),'nl':limbs(dl['pal'],dl['rider']),'h':jnp.zeros((len(HK),3)),'lean':jnp.zeros((2,5))}
SC={'o':.4,'n':.4,'p':.3,'ol':.4,'nl':.4,'h':.15,'lean':.3}
z=tu.tree_map(jnp.zeros_like,I)
if os.environ.get('WARM') and os.path.exists(OUT if os.path.exists(OUT) else f'out/sf_{S_}.json') and 'ol' in json.load(open(OUT if os.path.exists(OUT) else f'out/sf_{S_}.json')):
    q=json.load(open(OUT if os.path.exists(OUT) else f'out/sf_{S_}.json'))
    if not os.path.exists(OUT): # первый раз: от стойки на этих же санях, по времени
        ip=lambda K,L: [[t]+[float(np.interp(t,[r[0] for r in L],[r[k] for r in L])) for k in(1,2,3)] for t in K]
        q['o'],q['n'],q['p']=ip(KO_,q['o']),ip(KN_,q['n']),[[t,0,0,0] for t in KP]; q['hold']={k:q['hold'].get(k,np.array(SH[k]).tolist()) for k in HK}
    cur={'o':[r[1:] for r in q['o']],'n':[r[1:] for r in q['n']],'p':[r[1:] for r in q['p']],'ol':q['ol'],'nl':q['nl'],'h':[np.array(q['hold'][k])-SH[k] for k in HK],'lean':q.get('lean',np.zeros((2,5)))}
    z={k:(jnp.array(np.array(cur[k],float))-I[k])/SC[k] for k in I}
def off(z): return {k:I[k]+z[k]*SC[k] for k in I}
def build(z):
    P={'o':dict(Z0['o']),'n':dict(Z0['n'])}; d=off(z)
    P['o']['mass']=Z0['o']['mass']+d['o']; P['n']['mass']=Z0['n']['mass']+d['n']; P['palms']=Z0['palms']+d['p']
    for b in 'on':
        for i,l in enumerate(LIMB): P[b][l]=Z0[b][l]+WL[b][l]@d[b+'l'][i]
    P['o']['lean']=Z0['o']['lean']+WB['o']@d['lean'][0]; P['n']['lean']=Z0['n']['lean']+WB['n']@d['lean'][1]
    for j,(b,l,i) in enumerate(ID): m[b][l]['hold'][i]['at']['v']=H0[j]+d['h'][j]
    return P
FOOT=np.array([n[2:4] in('LF','RF') for n in HK])
def keep(z):
    k=0; d=off(z)
    for b,K in(('o',KO_),('n',KN_),('p',KP)):
        s=d[b]; dt=np.diff(K)[:,None]; k+=.25*(z[b]**2).sum()+.35*(((s[1:]-s[:-1])**2)/dt).sum()
    k+=1.5*(d["o"][:,0]**2).sum()+1.5*(d["n"][:,0]**2).sum()
    k+=.3*(z['ol']**2).sum()+.3*(z['nl']**2).sum()+.3*(z['h']**2).sum()+.5*(z['lean']**2).sum()
    at=H0+d['h']; k+=(60*hg(fld(at)-.03)).sum() if H else 0 # опора остаётся на поверхности
    return k
_g=lambda n:float(os.environ.get(n,'1')); WT={'body':_g('BW'),'ogap':_g('GW'),'ngap':_g('GW'),'ospeed':_g('VW'),'nspeed':_g('VW')}
def loss(z): T=terms(z); return sum(v*WT.get(k,1) for k,v in T.items())
vg=jax.jit(jax.value_and_grad(loss)); tj=jax.jit(terms)
show=lambda: print({k:round(float(v),2) for k,v in tj(z).items()},flush=True)
t0=time.time(); show(); print('сборка',time.time()-t0,len(ts),flush=True)
m1=tu.tree_map(jnp.zeros_like,z); m2=tu.tree_map(jnp.zeros_like,z)
for i in range(1,N_+1):
    l,g=vg(z); gn=float(jnp.sqrt(sum((x**2).sum() for x in tu.tree_leaves(g))))
    if not np.isfinite(gn): print('nan',i); break
    g=tu.tree_map(lambda x:x*min(1,200/gn),g); lr=.05*min(1,i/20)*(.5*(1+np.cos(np.pi*i/N_))+.03)
    m1=tu.tree_map(lambda a,b:.9*a+.1*b,m1,g); m2=tu.tree_map(lambda a,b:.99*a+.01*b*b,m2,g)
    z=tu.tree_map(lambda a,p,q:a-lr*(p/(1-.9**i))/(jnp.sqrt(q/(1-.99**i))+1e-6),z,m1,m2)
    if i%100==0 or i==N_: print(i,round(float(l),2),round(time.time()-t0)); show()
P=build(z); pl=PW@P['palms']; sa,sb=sights(o,n,P['o'],P['n']); d=off(z); DP=np.array(d['p'])
if W_!='over' and BK_: pl=onback(n.pose(P['n'],pl,sb)[0],n); PB_=np.array(pl[0]*jnp.array([0,1.,1.])+jnp.array([.5,0,0])); DP=np.array([[np.interp(t,ts,PB_[:,k]) for k in range(3)] for t in KP])-np.array([k[1]['v'] for k in m['palms']])

for b,rl,sg in (('o',o,sa),('n',n,sb)):
    X,turn,miss,root,h=rl.pose(P[b],pl,sg); X,turn=melt(b,X,turn); p,r,g=cores(X); loc=jnp.einsum('fji,fpj->fpi',rl.B,p-rl.b[:,None]); q=np.array(r-fld(loc)); q[:i0]=0; e={}
    for i,j in zip(*np.where(q>.02)): e.setdefault(g[j],[]).append((round(float(ts[i]),2),round(float(q[i,j]),2)))
    v_=np.array(jnp.stack([ang(turn[k][1:],turn[k][:-1]) for k in ORDER],1))*FPS/30; i_=np.unravel_index(v_[i0:].argmax(),v_[i0:].shape); print(b,'шаг %.3f'%v_[i0:].max(),round(float(ts[i0+i_[0]]),2),ORDER[i_[1]])
    print(b,'в сани',{k:(len(v),max(v,key=lambda x:x[1])) for k,v in sorted(e.items(),key=lambda a:-max(x[1] for x in a[1]))[:6]}); print(b,'не достал',{k:(round(float((v*(w>=1)).max()),3),round(float(ts[int((v*(w>=1)).argmax())]),2)) for k,(v,w) in miss.items() if float((v*(w>=1)).max())>.03})
R=lambda v:np.round(np.array(v),3).tolist(); d=off(z)
json.dump({'hold':{k:R(np.array(SH[k])+np.array(d['h'][j])) for j,k in enumerate(HK)},'o':[[t]+R(v) for t,v in zip(KO_,d['o'])],'n':[[t]+R(v) for t,v in zip(KN_,d['n'])],'p':[[t]+R(v) for t,v in zip(KP,DP)],'ol':R(d['ol']),'nl':R(d['nl']),'lean':R(d['lean'])},open(OUT,'w'))
