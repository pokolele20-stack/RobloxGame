def tempo(tau,k=None): # доля хода сцены за секунду экрана
    k=KN if k is None else k
    if tau<=0: return .75
    if tau>=1: return .85
    u,v=np.clip(tau/.2,0,1),np.clip((tau-.7)/.26,0,1); s=u*u*(3-2*u)*(1-v*v*(3-2*v))
    return (.75+.1*tau)/(1+k*s)
def _tot(k): x=np.linspace(0,1,2001)[:-1]+.00025; return sum(1.3/2000/tempo(max(q,1e-6),k) for q in x)
def _k(S):
    a,b=0,8
    for _ in range(40): c=(a+b)/2; a,b=(c,b) if _tot(c)<S else (a,c)
    return a
KN,KO=_k(2.6),_k(3.4)
