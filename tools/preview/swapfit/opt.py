# opt.py способ горка сани шагов [выход.json]
from swfit import *; import time
import jax.tree_util as tu
way,hill,sled,N=sys.argv[1],int(sys.argv[2]),sys.argv[3],int(sys.argv[4]); dst=sys.argv[5] if len(sys.argv)>5 else R0+f'out/opt_{way}.json'
def tempo(tau): # новый каюр: у него замедление слабее, значит шаг за кадр больше
    u,v=np.clip(tau/.2,0,1),np.clip((tau-.72)/.24,0,1); return 1/(1+1.9*u*u*(3-2*u)*(1-v*v*(3-2*v)))
m=json.load(open(os.environ['REF'])) if os.environ.get('REF') else load(way)
if os.path.exists(R0+f'out/tempo.py'): exec(open(R0+'out/tempo.py').read())
FPS=60; ts=[m['from']]
while ts[-1]<m['over']: ts.append(ts[-1]+tempo(np.clip(ts[-1]/1.3,0,1))/FPS)
ts=np.array(ts); tilt=tilts(hill,sled); o,n=Role(m['old'],ts,tilt),Role(m['new'],ts,tilt); fld=Field(sled)
PW=jnp.array(Wm([k[0] for k in m['palms']],ts))
Z0={'o':o.params(),'n':n.params(),'palms':jnp.array([k[1]['v'] for k in m['palms']])}
SG=dict(mass=.4,yaw=.3,pitch=.35,roll=.2,lean=.3,twist=.3,side=.2,LH=.5,RH=.5,LF=.5,RF=.5,turnLH=.5,turnRH=.5,turnLF=.4,turnRF=.4)
S0={'o':{k:SG[k] for k in Z0['o']},'n':{k:SG[k] for k in Z0['n']},'palms':.3}
pin=lambda k,v: jnp.ones(v.shape).at[0].set(.15).at[-1].set(.5) if (len(v)>2) else jnp.ones(v.shape)
S1={b:({k:SG[k]*pin(k,v) for k,v in Z0[b].items()} if b!='palms' else jnp.full(Z0[b].shape,.3)) for b in Z0}
from chk_s import sights
KEEP=float(os.environ.get('KEEP','.06'))
def kw(b,k,v): # в кульминации линия тела дороже
    r=m['old' if b=='o' else 'new']; T=np.array([x[0] for x in (r[k] if k in r and isinstance(r[k],list) else r[k]['free'] if k in r else r[k[4:]]['turn'])])
    w=np.where((T>.25)&(T<.7),(6. if b=='o' and k in('LF','RF','pitch','lean') else 2.),1.); w=np.where((T>-.65)&(T<-.15)&(k in('mass','pitch','lean')),5.,w);  w=np.where((T>1.25)&(k in('mass','pitch','lean','yaw','roll','twist','side')),12.,w); w=np.where((T>.2)&(T<.7)&(b=='n')&(k in('mass','pitch','lean','LF','RF')),6.,w); big=k in('mass','pitch','lean','yaw','LF','RF'); w=np.where(T<=.62,w*3,np.where(big,60. if b=='n' else 30.,np.where(k in('LH','RH','twist'),25.,5.))); return jnp.array(w).reshape((-1,)+(1,)*(v.ndim-1))*jnp.ones(v.shape)
KW={b:({k:kw(b,k,v) for k,v in Z0[b].items()} if b!='palms' else jnp.ones(Z0[b].shape)) for b in Z0}
NM=[k for k in ORDER]
def cores(X):
    P=[];r=[];g=[]
    for i,k in enumerate(ORDER):
        q,rr=CORE[k]; q=jnp.array(q); P.append(X[k][0][:,None]+jnp.einsum('fij,pj->fpi',X[k][1],q)); r+=[rr]*len(q); g+=[k]*len(q)
    return jnp.concatenate(P,1),np.array(r),g
gate=lambda a,b: ((ts>a)&(ts<b))[:,None]*1.
EX={'o':.03+.11*gate(-.32,-.05)+.07*gate(-.46,-.28)+.05*gate(-.95,-.68)+float(os.environ.get('MORE','0'))*.5+.045*gate(1.4,9)+.04*gate(.98,1.3)+.07*gate(-.75,-.35),'n':.03*gate(-9,9)+.05*gate(.05,.3)+.05*gate(.3,.5)+.08*gate(-.66,-.42)+float(os.environ.get('MORE','0'))*(gate(-.7,.3)+2.*gate(-.62,-.32))+.04*gate(.28,.52)}
hg=lambda x: jnp.maximum(0,x)**2
def terms(z):
    P=tu.tree_map(lambda a,b,c:a+b*c,Z0,z,S1); T={}
    palms=PW@P['palms']; sa,sb=sights(o,n,P['o'],P['n']); C={}
    for b,rl,s in (('o',o,sa),('n',n,sb)):
        X,turn,miss,root,h=rl.pose(P[b],palms,s)
        sp=jnp.stack([ang(turn[k][1:],turn[k][:-1]) for k in ORDER],1)*FPS/24*(1+.35*gate(.72,.95)[1:]*(b=='n')+(.35+.25*(b=='n'))*gate(-1.2,-.85)[1:]+.25*gate(-.8,-.4)[1:]*(b=='o')+.45*gate(-.32,.12)[1:]+.6*gate(-.02,.12)[1:]*(b=='o')+.7*gate(.6,.8)[1:]*(b=='o')+.2*gate(-.5,-.36)[1:]*(b=='o')+.25*gate(1.18,1.34)[1:]+(b=='o')*(.35*gate(.97,1.1)[1:]+.2*gate(.6,.72)[1:]))
        T[b+"speed"]=110*hg(sp-float(os.environ.get("SP",".24"))).sum()
        T[b+'jerk']=.6*((sp[1:]-sp[:-1])**2).sum()
        T[b+'gap']=sum(900*(jnp.where(k>=1,1.,0.)*hg(v-.01)).sum()+3*(k*k*hg(v)).sum() for v,k in miss.values())
        p,r,g=cores(X); loc=jnp.einsum('fji,fpj->fpi',rl.B,p-rl.b[:,None]); C[b]=(p,r,g)
        T[b+'sled']=60*hg(r+EX[b]-fld(loc)).sum()
        if b=='o': T['flag']=60*hg(.75-nrm(loc-jnp.array([-1.05,6.35,5.25])))[:,np.array(['RightS' in q or 'RightE' in q for q in g])].sum()
        if b=='o': # в группировке ладони на голенях
            T['shin']=0; g=gate(.76,1.0)[:,0]
            for q,c in(('Left',-1),('Right',1)):
                W,E,K,A,H=(X[q+x][0] for x in('Wrist','Elbow','Knee','Ankle','Hip'))
                T['shin']+=(60*hg(nrm(W-K-mv(X[q+'Knee'][1],jnp.array([c*.95,-.15,-.25])))-.12)*g).sum()
        T[b+'self']=0
        for q in('Left','Right'): # рука не проходит сквозь ноги
            seg=lambda k,l: [X[k][0]+mv(X[k][1],jnp.array([0,u*l,0.])) for u in(-1,0,1)]
            arm=jnp.stack(seg(q+'Elbow',.14)+[X[q+'Wrist'][0]],1)
            for q2 in('Left','Right'):
                leg=jnp.stack(seg(q2+'Hip',.22)+seg(q2+'Knee',.2)+[X[q2+'Ankle'][0]],1)
                T[b+'self']+=60*(hg(.98-nrm(arm[:,:,None]-leg[:,None]))*gate(.02,1.25)[:,:,None]).sum()
        dv=h[2:]-2*h[1:-1]+h[:-2]; dt=np.diff(ts); a=dv/(dt[1:]*dt[:-1])[:,None]; T[b+'acc']=2e-6*hg(nrm(a)-60).sum()
    d=nrm(C['o'][0][:,:,None]-C['n'][0][:,None]); need=C['o'][1][:,None]+C['n'][1][None]+float(os.environ.get('GAP','.27'))
    E=lambda f: np.array([[f(a,b) for b in C['n'][2]] for a in C['o'][2]])
    we=lambda a,b: 'Wrist' in a and ('Elbow' in b or 'Sho' in b) or 'Wrist' in b and ('Elbow' in a or 'Sho' in a)
    fre=gate(.655,9)[:,:,None]
    need=need-E(lambda a,b:-.25 if a==b=='Neck' else -.1 if ('Neck' in (a,b) and 'Wrist' in a+b) else 9 if ('Wrist' in a and 'Wrist' in b) else 0)-(1-fre)*E(lambda a,b:.02 if we(a,b) and 'Elbow' in a+b else 0)+fre*E(lambda a,b:.08 if we(a,b) else 0)
    T['body']=900*hg(need-d).sum()
    T['keep']=KEEP*sum((v**2*w).sum() for v,w in zip(tu.tree_leaves(z),tu.tree_leaves(KW)))
    return T
loss=lambda z: sum(terms(z).values())
vg=jax.jit(jax.value_and_grad(loss)); tj=jax.jit(terms)
z=tu.tree_map(jnp.zeros_like,Z0)
if os.environ.get('INIT'):
    m0=json.load(open(os.environ['INIT'])); zz={b:Role(m0[k],ts,tilt).params() for b,k in(('o','old'),('n','new'))}; zz['palms']=jnp.array([k[1]['v'] for k in m0['palms']]); z=tu.tree_map(lambda a,b,c:(a-b)/c,zz,Z0,S1)
if len(sys.argv)>6: pass
m1=tu.tree_map(jnp.zeros_like,z); m2=tu.tree_map(jnp.zeros_like,z)
show=lambda: print({k:round(float(v),2) for k,v in tj(z).items()},flush=True)
MASK=None
if os.environ.get('SPAN'): # двигаются только ключи каюра в этом отрезке
    lo,hi=map(float,os.environ['SPAN'].split(',')); MASK=tu.tree_map(jnp.zeros_like,z)
    B=os.environ.get('WHO','o'); BB={'o':'old','n':'new'}[B]
    for k,v in MASK[B].items():
        src=m[BB]['mass'] if k=='mass' else m[BB][k[4:]]['turn'] if k.startswith('turn') else m[BB][k]['free'] if k in('LH','RH','LF','RF') else m[BB][k]
        w=np.array([1. if lo<q[0]<hi else 0. for q in src]); MASK[B][k]=jnp.array(w.reshape((-1,)+(1,)*(v.ndim-1))*np.ones(v.shape))
    MASK[B]['mass']=MASK[B]['mass']*0
t0=time.time(); show(); print('сборка',time.time()-t0,len(ts))
for i in range(1,N+1):
    l,g=vg(z); gn=float(jnp.sqrt(sum((x**2).sum() for x in tu.tree_leaves(g))))
    if not np.isfinite(gn): print('nan',i); break
    g=tu.tree_map(lambda x:x*min(1,200/gn),g); lr=.03*min(1,i/30)*(.5*(1+np.cos(np.pi*i/N))+.03)
    if MASK is not None: g=tu.tree_map(lambda x,w:x*w,g,MASK)
    m1=tu.tree_map(lambda a,b:.9*a+.1*b,m1,g); m2=tu.tree_map(lambda a,b:.99*a+.01*b*b,m2,g)
    z=tu.tree_map(lambda a,p,q:a-lr*(p/(1-.9**i))/(jnp.sqrt(q/(1-.99**i))+1e-6),z,m1,m2)
    if i%200==0: print(i,round(float(l),2),round(time.time()-t0)); show()
P=tu.tree_map(lambda a,b,c:a+b*c,Z0,z,S1); pl=PW@P['palms']; sa,sb=sights(o,n,P['o'],P['n'])
for b,rl,sg in (('o',o,sa),('n',n,sb)):
    X,turn,miss,root,h=rl.pose(P[b],pl,sg); p,r,g=cores(X); loc=jnp.einsum('fji,fpj->fpi',rl.B,p-rl.b[:,None]); q=np.array(30*hg(r-.05-fld(loc)))
    e={}
    for i,j in zip(*np.where(q>.02)): e.setdefault(g[j],[]).append((round(float(ts[i]),2),round(float(q[i,j]),2)))
    print(b,'сани',{k:(len(v),max(v,key=lambda x:x[1])) for k,v in e.items()}); print(b,'не достал',{k:(round(float((v*(w>=1)).max()),3),round(float(ts[int((v*(w>=1)).argmax())]),2)) for k,(v,w) in miss.items()})
P=tu.tree_map(lambda a,b,c:np.array(a+b*c),Z0,z,S1)
for b,k0 in (('o','old'),('n','new')):
    for k,v in P[b].items():
        if k=='mass' :
            for q,x in zip(m[k0]['mass'],v): q[1]={'v':x.tolist()}
        elif k.startswith('turn'):
            for q,x in zip(m[k0][k[4:]]['turn'],v): q[1]=float(x)
        elif k in ('LH','RH','LF','RF'):
            for q,x in zip(m[k0][k]['free'],v): q[1]={'v':x.tolist()}
        else:
            for q,x in zip(m[k0][k],v): q[1]=float(x)
for q,x in zip(m['palms'],P['palms']): q[1]={'v':x.tolist()}
json.dump(m,open(dst,'w'))
