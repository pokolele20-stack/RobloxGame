import os, sys, json, numpy as np; sys.path.insert(0,'tools/preview')
from seatfk import *
import ctypes
_L=ctypes.CDLL('out/deep.so'); _L.deep.restype=ctypes.c_double; _dp=ctypes.POINTER(ctypes.c_double); _a=lambda x:np.ascontiguousarray(x,dtype=np.float64).ctypes.data_as(_dp)
def deep(P,b): c,r,z=b; h=np.asarray(z,float)/2; r=np.ascontiguousarray(r,dtype=np.float64); c=np.ascontiguousarray(c,dtype=np.float64); return _L.deep(P.ctypes.data_as(_dp),len(P),c.ctypes.data_as(_dp),r.ctypes.data_as(_dp),h.ctypes.data_as(_dp))
TH=float(os.environ.get('TH','.13')); WH=float(os.environ.get('WH','4'))
S=np.load('out/sleds2.npz')
seats={}
for l in open('out/seats.txt'):
    a=l.split(); seats[a[0]]=(np.array(list(map(float,a[1:4]))),np.array(list(map(float,a[4:7]))))
def vox(P,h=.1):
    k=np.unique(np.round(P/h).astype(int),axis=0,return_index=True)[1]; return P[k]
def boxes(moods):
    return [body(f,root,R) for f,root,R in moods]
def rider(x,seat,all=True):
    dy,dz,hip,knee,arm,fold,wide=x; root=seat+np.array([0,1.2+dy,-1.5+dz]); M=[]
    for k in (0,1,-1):
        a=abs(k); f=.35+.35*a+fold
        M.append((([hip,hip,knee,knee,1.1+arm+.5*k,1.1+arm-.5*k,f,f,.05+wide,.05+wide,.1+.16*a,0,-.65*k,-.25*k,0,0]),root,E(0,0,-.1*k)))
    for t in (1,-1):
        M.append((([hip+.15,hip+.15,knee,knee]+[1.6+arm+.25*t]*2+[.6+fold-.2*t]*2+[.05+wide]*2+[.6+.08*t,.4,0,0,0,0]),root,np.eye(3)))
    M.append((([hip-.05]*2+[knee-.25]*2+[1.25+arm]*2+[.75+fold]*2+[.05+wide]*2+[-.28,.25,0,0,0,0]),root,np.eye(3)))
    M.append((([hip,hip,knee,knee]+[1.5+arm]*2+[.1+fold]*2+[.05+wide]*2+[.5,.35,0,0,0,0]),root,np.eye(3)))
    return M
def pal(x,hind):
    dy,dz,hip,knee,arm,fold,wide=x[:7]; lean=x[7] if len(x)>7 else 0; root=hind+np.array([0,dy,dz]); M=[]; P=E(0,np.pi)
    for k in (0,1,-1): M.append((([hip+.05,hip-.05,knee+.07,knee-.08,.8+arm,1.25+arm,.7+fold,1.35+fold,.2+wide,.3+wide,0,0,0,-.12,0,0]),root,P@E(0,0,.1*k)))
    for t in (1,-1):
        g=.12*t; M.append((([hip-.1+g*.5,hip-.2+g*.5,knee-.35,knee-.45,-.5+arm*0,-.4+arm*0,.35,.35,.35+wide,.35+wide,-.42*.5+g+lean,-.15,0,0,0,0]),root,P))
    M.append((([hip-.1,hip-.2,knee-.3,knee-.4,-.45,-.35,.3,.3,.4+wide,.4+wide,-.3+lean,.3,0,0,0,0]),root,P))
    M.append((([hip+.55,hip+.45,knee+.38,knee+.28,.9+arm,1.1+arm,1.1+fold,1.+fold,.5+wide,.5+wide,.95,-.4,0,0,0,0]),root,P))
    M.append((([hip+.05,hip-.05,knee+.07,knee-.08,.4+arm,1.25+arm,.2+fold,1.35+fold,.55+wide,.3+wide,.3,-.12,0,-.12,0,0]),root,P))
    return M
def score(x,x0,make,seat,P,full=False):
    c=0; worst={}
    for i,b in enumerate(boxes(make(x,seat))):
        for n,q in b.items():
            d=deep(P,q); worst[n]=max(worst.get(n,0),d); c+=max(0,d-.06)**2*30+max(0,d-TH)*WH
        if i==0:
            lo=b['LowerTorso']; tops=P[(np.abs(P[:,0]-lo[0][0])<.8)&(np.abs(P[:,2]-lo[0][2])<.5)&(P[:,1]<lo[0][1]+.1)]
            gap=lo[0][1]-.2-(tops[:,1].max() if len(tops) else -5); c+=max(0,gap-.12)*8+max(0,-.15-gap)*8
            fg=[]
            for s in ('Left','Right'):
                f=b[s+'Foot']; t=P[(np.abs(P[:,0]-f[0][0])<.4)&(np.abs(P[:,2]-f[0][2])<.4)&(P[:,1]<f[0][1]+.05)]; g=f[0][1]-.156-(t[:,1].max() if len(t) else -5); fg.append(g); c+=min(max(0,g-.1),1)*.5
    w=np.array([.6,.6,.8,.5,.5,.3,.8,.3])[:len(x)]; c+=((x-x0)**2*w).sum()
    return (c,worst,gap,fg) if full else c
if __name__=='__main__':
    s=sys.argv[1]; rng=np.random.default_rng(3); C=vox(S[s])
    for who,make,x0,zr in (('rider',rider,np.array([0,0,1.5,1.4,0,0,0.]),(-6,3)),('pal',pal,np.array([0,0,1.4,1.12,0,0,0.,0]),(1.5,9))):
        if os.environ.get('ONLY',who)!=who: continue
        seat=seats[s][0 if who=='rider' else 1]; P=C[(C[:,1]>.8)&(C[:,2]>zr[0])&(C[:,2]<zr[1])&(np.abs(C[:,0])<2.8)].copy()
        LO=np.array([-1.3,-1.5,-.7,-1.2,-.6,-.4,float(os.environ.get('WL','-.2'))]); HI=np.array([1.6,1.5,.7,.9,1.0,.9,.6]); lo,hi=x0[:7]+LO,x0[:7]+HI
        if who=='pal': lo=np.append(x0[:7]+LO,0); hi=np.append(x0[:7]+HI,.5)
        if len(sys.argv)>2: lo[1],hi[1]=-2.5,2.5
        import time; t0=time.time(); base=score(x0,x0,make,seat,P,True)
        xs=np.array((json.load(open('out/seatfit.json'))[s][who]+[0]*8)[:len(x0)]) if os.environ.get('WARM') else x0+np.array(json.loads(os.environ.get('D0',str([0]*len(x0))))); best=(score(xs,x0,make,seat,P),xs)
        # разброс, потом уточнение
        for _ in range(1500):
            x=lo+(hi-lo)*rng.random(len(x0)); x=np.clip(xs+(x-xs)*rng.random()**2,lo,hi); v=score(x,x0,make,seat,P)
            if v<best[0]: best=(v,x)
        tops=[best]; sg=(hi-lo)*.12
        for i in range(6000):
            x=np.clip(best[1]+sg*rng.normal(size=len(x0))*(rng.random(len(x0))<.45),lo,hi); v=score(x,x0,make,seat,P)
            if v<best[0]: best=(v,x)
            if i%600==599: sg*=.72
        c,w,g,fg=score(best[1],x0,make,seat,P,True)
        f=lambda w:' '.join(f'{k}:{v:.2f}' for k,v in sorted(w.items(),key=lambda a:-a[1]) if v>.12)
        print(s,who,json.dumps(np.round(best[1],3).tolist()),f'цена {base[0]:.1f}->{c:.2f} зазор {g:.2f} стопы {fg[0]:.2f} {fg[1]:.2f} | было {max(base[1].values()):.2f}: {f(base[1])} | стало {max(w.values()):.2f}: {f(w)}',flush=True)
