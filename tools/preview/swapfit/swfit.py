# fit.py: подбирает числа ключей SwapMoves так, чтобы сцена держала нормы (шаг сустава, опоры, проникновение), не уходя далеко от задуманного.
import os; os.environ['JAX_PLATFORMS']='cpu'
import sys; sys.path.insert(0,'out')
from act import *
import jax, jax.numpy as jnp, functools, subprocess
from scipy.ndimage import distance_transform_edt
jax.config.update('jax_enable_x64',False)
PULL=14.
def smooth(u): u=np.clip(u,0,1); return u*u*u*(u*(6*u-15)+10)
def jsmooth(u): u=jnp.clip(u,0,1); return u*u*u*(u*(6*u-15)+10)
def load(way):
    src=open(R0+'src/client/SwapMoves.luau').read()
    J='''
local M=require("SwapMoves")["%s"]
local function enc(v) if type(v)=="number" then return string.format("%%.6g",v) elseif type(v)=="boolean" then return tostring(v) elseif type(v)=="string" then return '"'..v..'"' elseif v.X then return '{"v":['..v.X..","..v.Y..","..v.Z.."]}" end
 local n=#v local o={} if n>0 then for i=1,n do o[i]=enc(v[i]) end return "["..table.concat(o,",").."]" end
 for k,x in v do table.insert(o,'"'..k..'":'..enc(x)) end if #o==0 then return "[]" end return "{"..table.concat(o,",").."}" end
print(enc(M))'''%way
    open(R0+'out/_m.luau','w').write('require("Cf")\n'+J)
    subprocess.run(['python3','tools/test/bundle.py','out/_m.luau'],cwd=R0,check=True)
    r=subprocess.run(['/root/lt/luau','out/test.luau'],cwd=R0,capture_output=True,text=True)
    if not r.stdout.startswith('{'): print(r.stdout[:800],r.stderr[:800]); sys.exit(1)
    return json.loads(r.stdout)
def Wm(T,q): # вес ключей: кривая линейна по значениям
    T=np.array(T,float); q=np.atleast_1d(q); n=len(T); W=np.zeros((len(q),n))
    S=np.zeros((n,n))
    for j in range(1,n-1):
        h,g=T[j]-T[j-1],T[j+1]-T[j]
        S[j,j]+=(g/h-h/g)/(h+g); S[j,j-1]-=(g/h)/(h+g); S[j,j+1]+=(h/g)/(h+g)
    for r,t in enumerate(q):
        if t<=T[0]: W[r,0]=1
        elif t>=T[-1]: W[r,-1]=1
        else:
            i=np.searchsorted(T,t)-1; h=T[i+1]-T[i]; u=(t-T[i])/h; w=u*u*(3-2*u)
            W[r,i]+=1-w; W[r,i+1]+=w; W[r]+=S[i]*h*u*(1-u)**2-S[i+1]*h*u*u*(1-u)
    return W
def rx(a): c,s,o,z=jnp.cos(a),jnp.sin(a),jnp.ones_like(a),jnp.zeros_like(a); return jnp.stack([o,z,z,z,c,-s,z,s,c],-1).reshape(a.shape+(3,3))
def ry(a): c,s,o,z=jnp.cos(a),jnp.sin(a),jnp.ones_like(a),jnp.zeros_like(a); return jnp.stack([c,z,s,z,o,z,-s,z,c],-1).reshape(a.shape+(3,3))
def rz(a): c,s,o,z=jnp.cos(a),jnp.sin(a),jnp.ones_like(a),jnp.zeros_like(a); return jnp.stack([c,-s,z,s,c,z,z,z,o],-1).reshape(a.shape+(3,3))
def axang(ax,a):
    c,s=jnp.cos(a),jnp.sin(a); o=1-c; x,y,z=ax[...,0],ax[...,1],ax[...,2]
    return jnp.stack([c+x*x*o,x*y*o-z*s,x*z*o+y*s,y*x*o+z*s,c+y*y*o,y*z*o-x*s,z*x*o-y*s,z*y*o+x*s,c+z*z*o],-1).reshape(a.shape+(3,3))
mv=lambda R,v: jnp.einsum('...ij,...j->...i',R,v)
tv=lambda R,v: jnp.einsum('...ji,...j->...i',R,v)
nrm=lambda v: jnp.sqrt((v*v).sum(-1)+1e-9)
def relrot(a,b): return jnp.einsum('...ji,...jk->...ik',a,b)
def ang(a,b): # угол между поворотами
    d=((a-b)**2).sum((-1,-2)); return 2*jnp.arcsin(jnp.clip(jnp.sqrt(d+1e-10)/(2*np.sqrt(2)),0,.9999))
def slerp(a,b,u): # малые углы: через ось
    R=relrot(a,b); tr=jnp.clip((R[...,0,0]+R[...,1,1]+R[...,2,2]-1)/2,-.9999,.9999); an=jnp.arccos(tr)
    ax=jnp.stack([R[...,2,1]-R[...,1,2],R[...,0,2]-R[...,2,0],R[...,1,0]-R[...,0,1]],-1); ax=ax/nrm(ax)[...,None]
    return a@axang(ax,an*u)
J=D['joints']
BP={k:np.array(v[0][:3]) for k,v in J.items()}; BK={k:-np.array(v[1][:3]) for k,v in J.items()}
MASS={k:float(np.prod(SZ[k])) for k in J}; ALL=sum(MASS.values())
ORDER=["Root","Waist","Neck","LeftShoulder","LeftElbow","LeftWrist","RightShoulder","RightElbow","RightWrist","LeftHip","LeftKnee","LeftAnkle","RightHip","RightKnee","RightAnkle"]
def arc(p,q,w):
    a=jnp.arccos(jnp.clip((p*q).sum(-1),-.9999,.9999)); r=p*jnp.sin((1-w)*a)[:,None]+q*jnp.sin(w*a)[:,None]; return r/nrm(r)[:,None]
def align(fr,to,mid):
    f=rx(jnp.broadcast_to(jnp.asarray(mid,float),to.shape[:-1])); u=mv(f,fr); ax=jnp.cross(u,to); m=jnp.sqrt((ax*ax).sum(-1)+1e-10)
    return axang(ax/m[...,None],jnp.arctan2(m,(u*to).sum(-1)))@f
def reach(a,b,to,bend,turn,mid):
    l1,l2=np.hypot(a[1],a[2]),np.hypot(b[1],b[2]); off=a[0]+b[0]
    far=nrm(to); most=l1+l2; least=abs(l1-l2)+.25
    raw=jnp.sqrt(jnp.maximum(.01,far*far-off*off)); soft=most*.93; lim=most*.998-soft
    rho=jnp.where(raw>soft,soft+lim*(1-jnp.exp(-jnp.maximum(0,raw-soft)/lim)),raw)
    miss=jnp.maximum(0,raw-rho)+jnp.maximum(0,least-rho); rho=jnp.maximum(rho,least)
    lon=jnp.sqrt(rho*rho+off*off); d=to/far[...,None]
    one=jnp.arccos(jnp.clip((l1*l1+rho*rho-l2*l2)/(2*l1*rho),-.99999,.99999)); two=np.pi-jnp.arccos(jnp.clip((l1*l1+l2*l2-rho*rho)/(2*l1*l2),-.99999,.99999))
    ax=jnp.stack([off/lon,-rho/lon,jnp.zeros_like(rho)],-1)
    return align(ax,d,mid)@axang(ax,turn)@rx(bend*one),rx(-bend*two),miss
def tilts(hill,sled):
    H=json.loads(open(R0+'out/hills.json').read())[hill-1]
    def h(d):
        a,cr,lip,land,foot,high,drop=[H[k] for k in ('a','crest','lip','land','foot','high','drop')]
        if d<=a or d>=foot: return 0
        if d<cr:
            u=(d-a)/(cr-a); y=u*u/.6 if u<.3 else u-.15 if u<.7 else .55+(u-.7)-(u-.7)**2/.6; return high*y/.7
        if d<=lip: return high
        if d<land: u=(d-lip)/(land-lip); return high-drop*u*u
        u=(foot-d)/(foot-land); return (high-drop)*u*u
    def f(t):
        u=t/1.3; d=H['lip']+u*(H['land']-H['lip']); p=np.arctan((h(d+3)-h(d-3))/6); fl=np.clip(u,0,1)
        r=.1*np.clip(fl/.04,0,1)*np.clip((1-fl)/.04,0,1)+.34*np.sin(np.pi*np.clip(fl/.42,0,1))+.2*np.sin(np.pi*np.clip((fl-.6)/.4,0,1))
        def X(a): c,s=np.cos(a),np.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
        return X(p)@X(r), X(p)@np.array([0,.1,0])
    return f
class Role:
    KEYS=('yaw','pitch','roll','lean','twist','side')
    def __init__(s,r,ts,tilt):
        s.r=r; s.ts=ts; s.tilt=tilt; F=len(ts)
        tl=[tilt(t) for t in ts]; s.B=jnp.array([x[0] for x in tl]); s.b=jnp.array([x[1] for x in tl])
        s.W={k:jnp.array(Wm([x[0] for x in r[k]],ts)) for k in s.KEYS}
        s.lag={}
        for dl in (.05,.035):
            s.lag[dl]=(jnp.array([tilt(t-dl)[0] for t in ts]),{k:jnp.array(Wm([x[0] for x in r[k]],ts-dl)) for k in ('yaw','pitch','roll')})
        s.F={}
        s.mid={l:(jnp.array(Wm([x[0] for x in r[l]['mid']],ts))@jnp.array([x[1] for x in r[l]['mid']],float) if r[l].get('mid') else 2.) for l in ('LH','RH')}
        for l in ('LH','RH','LF','RF'): s.F[l]=(jnp.array(Wm([x[0] for x in r[l]['free']],ts)),jnp.array(Wm([x[0] for x in r[l]['turn']],ts)))
        s.G=[]
        for i,k in enumerate(r['look']):
            s.G.append((k[1],None if i==0 else jnp.array(smooth((ts-k[0])/(k[2] if len(k)>2 else .16)))))
    def params(s):
        r=s.r; P={k:jnp.array([x[1] for x in r[k]],float) for k in s.KEYS}
        P['mass']=jnp.array([x[1]['v'] for x in r['mass']])
        for l in ('LH','RH','LF','RF'): P[l]=jnp.array([x[1]['v'] for x in r[l]['free']]); P['turn'+l]=jnp.array([x[1] for x in r[l]['turn']],float)
        return P
    def fly(s,m,i,q):
        K=s.r['mass']; ta,tb=K[i][0],K[i+1][0]; A_,a_=s.tilt(ta); B_,b_=s.tilt(tb)
        f=A_@m[i]+a_; to=B_@m[i+1]+b_; L=tb-ta; u=np.atleast_1d(q)-ta
        return f+(to-f)*(u/L)[:,None]+jnp.array([0,1.,0])*(PULL/2*u*(L-u))[:,None]
    def mass(s,m):
        K=s.r['mass']; T=np.array([k[0] for k in K]); n=len(T); free=[len(k)>2 for k in K]
        def slope(j):
            if j<=0 or j>=n-1: return jnp.zeros(3)
            if free[j] or free[j-1]:
                k,e=(j,.004) if free[j] else (j-1,-.004); R,p=s.tilt(T[j]+e)
                return (R.T@(s.fly(m,k,T[j]+e)[0]-p)-m[j])/e
            h,g=T[j]-T[j-1],T[j+1]-T[j]; return ((m[j]-m[j-1])*(g/h)+(m[j+1]-m[j])*(h/g))/(h+g)
        out=jnp.zeros((len(s.ts),3)); idx=np.clip(np.searchsorted(T,s.ts)-1,0,n-2); S=[slope(j) for j in range(n)]
        for i in range(n-1):
            w=np.where(idx==i)[0]
            if len(w)==0: continue
            t=np.clip(s.ts[w],T[0],T[-1])
            if free[i]: v=s.fly(m,i,t)
            else:
                h=T[i+1]-T[i]; u=((t-T[i])/h)[:,None]; k=u*u*(3-2*u)
                loc=m[i]*(1-k)+m[i+1]*k+S[i]*h*u*(1-u)**2-S[i+1]*h*u*u*(1-u); v=mv(s.B[w],loc)+s.b[w]
            out=out.at[w].set(v)
        return out
    def place(s,l,free,spot): # -> точка, поворот, вес
        ts=s.ts; H=s.r[l]['hold']; F=len(ts); p=free; k=np.zeros(F); R=None
        def cur(q): return (q['at']['v'] if 'at' in q else None,q)
        for i,h in enumerate(H):
            c=spot(h,ts); a,b=h['a'],h['b']; ins=(ts>=a)&(ts<=b)
            nx=H[i+1] if i+1<len(H) else None; pv=H[i-1] if i else None
            w=np.where(ins,1.,0.)
            if not (h.get('step') and pv): w=np.where(ts<a,smooth((ts-a+h.get('over',.16))/h.get('over',.16)),w)
            if not (nx and nx.get('step')): w=np.where(ts>b,1-smooth((ts-b)/h.get('out',.16)),w)
            if pv is not None: w=np.where(ts<=pv['b'],0,w)
            if nx is not None and nx.get('step') is None: pass
            W=jnp.array(w)[:,None]
            p=p*(1-W)+c[0]*W; R=c[1] if R is None else jnp.where((jnp.array(w)>k)[:,None,None],c[1],R); k=np.maximum(k,w)
            if h.get('step') and pv:
                st=(ts>pv['b'])&(ts<a); u=np.clip((ts-pv['b'])/(a-pv['b']),0,1); e=smooth(u)
                mix=lambda n: pv.get(n,0)*(1-e)+h.get(n,0)*e
                q=dict(at={'v':jnp.array(pv['at']['v'])*(1-e)[:,None]+jnp.array(h['at']['v'])*e[:,None]},yaw=mix('yaw'),tip=mix('tip')-(.55*(1-smooth(u*2)) if pv.get('toe') else 0),a=0,b=9)
                c=spot(q,ts); W=jnp.array(st*1.)[:,None]; up=jnp.array(h['step']*16*(u*(1-u))**2)[:,None]*jnp.array([0,1.,0])
                p=p*(1-W)+(c[0]+up)*W; R=jnp.where(W[...,None]>.5,c[1],R); k=np.maximum(k,st*.999)
        return p,R,jnp.array(k)
    def pose(s,P,palms,sight):
        r=s.r; tr={k:s.W[k]@P[k] for k in s.KEYS}; F=len(s.ts)
        faceF=lambda y,p,ro: ry(y)@rx(-p)@rz(ro)
        fc=faceF(tr['yaw'],tr['pitch'],tr['roll']); face=s.B@fc; heart=s.mass(P['mass'])
        turn={'Root':jnp.broadcast_to(jnp.eye(3),(F,3,3)),'Waist':rx(-tr['lean'])@ry(tr['twist'])@rz(tr['side'])}
        drag={}
        for dl,(Bl,W) in s.lag.items():
            was=Bl@faceF(W['yaw']@P['yaw'],W['pitch']@P['pitch'],W['roll']@P['roll']); L_=relrot(face,was); an=jnp.arccos(jnp.clip((L_[:,0,0]+L_[:,1,1]+L_[:,2,2]-1)/2,-.99999,.99999)); drag[dl]=slerp(jnp.broadcast_to(jnp.eye(3),(F,3,3)),L_,.45*jnp.tanh(an/.45)/an)
        UPD={"Root":None,"Waist":"Root","Neck":"Waist","LeftShoulder":"Waist","RightShoulder":"Waist","LeftElbow":"LeftShoulder","RightElbow":"RightShoulder","LeftWrist":"LeftElbow","RightWrist":"RightElbow","LeftHip":"Root","RightHip":"Root","LeftKnee":"LeftHip","RightKnee":"RightHip","LeftAnkle":"LeftKnee","RightAnkle":"RightKnee"}
        center=jnp.zeros((F,3)); miss={}; ext={}
        for rnd in range(3):
            root=(heart-mv(face,center),face); X={}
            def put(n):
                Ro,po=root if UPD[n] is None else (None,None)
                if UPD[n] is None: po,Ro=root
                else: po,Ro=X[UPD[n]]
                RR=Ro@turn[n]; X[n]=(po+mv(Ro,jnp.array(BP[n]))+mv(RR,jnp.array(BK[n])),RR)
            def joint(n): po,Ro=X[UPD[n]]; return po+mv(Ro,jnp.array(BP[n])),Ro
            put('Root'); put('Waist')
            e,eR=joint('Neck'); g=None; sight=dict(sight,knees=e+mv(eR,jnp.array([0,-.9,-1.6])),back=e+mv(eR,jnp.array([-1.3,-1.2,-.4])),front=e+mv(eR,jnp.array([0,.1,-2.])),left=e+mv(eR,jnp.array([-1.6,.1,-.1])))
            
            for nme,w in s.G: q_=sight[nme]-e; q_=q_/nrm(q_)[:,None]; g=q_ if g is None else arc(g,q_,w)
            to=tv(eR,g); to=to/nrm(to)[:,None]; off=jnp.sqrt(to[:,0]**2+to[:,1]**2+1e-8); an=jnp.arctan2(off,-to[:,2])
            be=1.1*jnp.tanh(an/1.1)*(1-jsmooth((an-1.7)/1.3)); turn['Neck']=axang(jnp.stack([to[:,1]/off,-to[:,0]/off,jnp.zeros(F)],-1),be); put('Neck')
            for i,side in enumerate(('Left','Right')):
                out=i*2-1; l='LH' if i==0 else 'RH'; elb=BK[side+'Shoulder']+BP[side+'Elbow']; wri=BK[side+'Elbow']+BP[side+'Wrist']; palm=-(BK[side+'Wrist'][1]-SZ[side+'Wrist'][1]/2)
                sp,sR=joint(side+'Shoulder'); f=(s.F[l][0]@P[l])*jnp.array([out,1.,1.]); f=mv(drag[.05],f)*.6+f*.4; rest=sp+mv(sR,f)
                def spot(h,ts):
                    if 'palm' in h: pt=mv(s.B,palms[0]+palms[1]*(h['palm']+palms[2]) if isinstance(palms,tuple) else palms*jnp.array([h['palm'],1.,1.]))+s.b
                    else: pt=mv(s.B,jnp.array(h['at']['v']))+s.b
                    d=mv(s.B,jnp.array(h['dir']['v'] if 'dir' in h else [0,-1.,0])); return pt-d*palm,d
                H=r[l]['hold']; p=rest; k=np.zeros(F); dd=jnp.zeros((F,3))
                for h in H:
                    pt,d=spot(h,s.ts); w=np.where(s.ts<h['a'],smooth((s.ts-h['a']+h.get('over',.16))/h.get('over',.16)),np.where(s.ts>h['b'],1-smooth((s.ts-h['b'])/h.get('out',.16)),1.))
                    p=p*(1-w[:,None])+pt*w[:,None]; dd=jnp.where((w>k)[:,None],d,dd); k=np.maximum(k,w)
                r1,r2,ms=reach(elb,wri,tv(sR,p-sp),-1,(s.F[l][1]@P['turn'+l])*out,s.mid[l])
                turn[side+'Shoulder'],turn[side+'Elbow']=r1,r2; miss[side+'Hand']=(ms,k); put(side+'Shoulder'); put(side+'Elbow')
                loose=rx(jnp.array(-.18+.12*np.sin(s.ts*13+(i+1)*2)))@rz(jnp.full(F,.1*out))
                E=X[side+'Elbow'][1]; down=-E[:,:,1]; ax=jnp.cross(down,dd); m=nrm(ax); a=jnp.arctan2(m,(down*dd).sum(-1)); al=ax/m[:,None]
                miss[side+'Palm']=(.3*jnp.maximum(0,a-1.3),k); want=relrot(E,axang(al,jnp.minimum(a,1.5))@E); turn[side+'Wrist']=jnp.where((k>0)[:,None,None],slerp(loose,want,jnp.array(k)),loose); put(side+'Wrist')
                l='LF' if i==0 else 'RF'; kn=BK[side+'Hip']+BP[side+'Knee']; ak=BK[side+'Knee']+BP[side+'Ankle']; sole=-(BK[side+'Ankle'][1]-SZ[side+'Ankle'][1]/2)
                hp,hR=joint(side+'Hip'); f=(s.F[l][0]@P[l])*jnp.array([out,1.,1.]); f=mv(drag[.035],f)*.6+f*.4; rest=hp+mv(hR,f)
                def spot2(h,ts):
                    heel=smooth((ts-h['b']+h['toe'])/h['toe'])*.55 if h.get('toe') else np.zeros(F)
                    at=jnp.broadcast_to(jnp.array(h['at']['v'],float),(F,3)); Rr=ry(jnp.array(np.broadcast_to(h.get('yaw',0),F)*1.))@rx(jnp.array(np.broadcast_to(h.get('tip',0),F)*1.))
                    R2=Rr@rx(jnp.array(-heel)); loc=at+mv(Rr,jnp.array([0,0,-.42]))+mv(R2,jnp.array([0,sole,.42]))
                    return mv(s.B,loc)+s.b,s.B@R2
                an_,ft,k=s.place(l,rest,spot2); to=tv(hR,an_-hp); kt=(s.F[l][1]@P['turn'+l])*out
                nose=tv(hR,-ft[:,:,2]); pl=align(jnp.broadcast_to(jnp.array([0,-1.,0]),to.shape),to/nrm(to)[:,None],.35); v=tv(pl,nose)
                yw=jnp.arctan2(-v[:,0],.3-v[:,2]); kt=kt-.7*k*jsmooth(jnp.sqrt(v[:,0]**2+v[:,2]**2+1e-6)/.7)*jnp.clip(yw,-1.3,1.3)*(1-jsmooth((jnp.abs(yw)-1.3)/1.5))
                r1,r2,ms=reach(kn,ak,to,1,kt,.35); turn[side+'Hip'],turn[side+'Knee']=r1,r2; miss[side+'Foot']=(ms,k); put(side+'Hip'); put(side+'Knee')
                sh=X[side+'Knee'][1]; toe=rx(jnp.array(-.45+.15*np.sin(s.ts*11+i+1))); w2=relrot(sh,ft)
                turn[side+'Ankle']=jnp.where((k>0)[:,None,None],jnp.where((k>=.998)[:,None,None],w2,slerp(toe,w2,k)),toe); put(side+'Ankle')
            c=sum(X[n][0]*MASS[n] for n in ORDER)/ALL; center=tv(face,c-root[0])
        return X,turn,miss,root,heart
# Из чего сложено тело для зазоров: точки и радиус
CORE={'Root':([(-.75,0,0),(-.4,0,-.28),(.4,0,-.28),(-.4,0,.28),(.4,0,.28),(.75,0,0)],.21),'Waist':([(x,y,0) for x in(-.47,0,.47) for y in(-.35,0,.35)],.49),'Neck':([(0,0,0),(0,.1,0)],.57)}
for sd in('Left','Right'):
    CORE[sd+'Shoulder']=([(0,-.25,0),(0,0.05,0),(0,.2,0)],.48); CORE[sd+'Elbow']=([(0,-.2,0),(0,.1,0)],.48); CORE[sd+'Wrist']=([(-.3,0,-.3),(.3,0,-.3),(-.3,0,.3),(.3,0,.3)],.15)
    CORE[sd+'Hip']=([(0,-.3,0),(0,0,0),(0,.3,0)],.47); CORE[sd+'Knee']=([(0,-.3,0),(0,0,0),(0,.3,0)],.47); CORE[sd+'Ankle']=([(-.3,0,-.3),(.3,0,-.3),(-.3,0,.3),(.3,0,.3)],.15)
class Field:
    def __init__(s,sled,h=.125):
        P=np.load(R0+'out/sleds2.npz')[sled]; s.lo=np.array([-5.,-1,-8]); s.h=h; n=((np.array([5.,14,11])-s.lo)/h).astype(int)+1
        g=np.ones(n,bool); i=((P-s.lo)/h).round().astype(int); ok=((i>=0)&(i<n)).all(1); i=i[ok]; g[i[:,0],i[:,1],i[:,2]]=False
        s.D=jnp.array(distance_transform_edt(g)*h,jnp.float32)
    def __call__(s,p):
        q=(p-s.lo)/s.h; return jax.scipy.ndimage.map_coordinates(s.D,[q[...,0],q[...,1],q[...,2]],1,mode='nearest')
