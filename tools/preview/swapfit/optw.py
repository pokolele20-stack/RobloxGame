# optw.py способ шагов: подбор ключей нового способа на санях start. Читает out/way_<способ>.json (или INIT=out/opt_<способ>.json), пишет out/opt_<способ>.json
import os,sys; W_=sys.argv[1]; N_=sys.argv[2]; os.environ['REF']=os.environ.get('REF',f'out/way_{W_}.json')
S=open('out/opt.py').read()
def r(a,b,n=1):
    global S; assert S.count(a)>=1,a[:80]; S=S.replace(a,b)
r("FPS=60;",f"FPS={os.environ.get('FPS','40')};")
i=S.index("def kw(b,k,v)"); j=S.index("KW={b:"); S=S[:i]+"def kw(b,k,v):\n    r=m['old' if b=='o' else 'new']; T=np.array([x[0] for x in (r[k] if k in r and isinstance(r[k],list) else r[k]['free'] if k in r else r[k[4:]]['turn'])]); w=np.where(T>1.25,20.,np.where(T<-.3,10.,1.))*(4. if k in('mass','pitch') else 1.); return jnp.array(w).reshape((-1,)+(1,)*(v.ndim-1))*jnp.ones(v.shape)\n"+S[j:]
i=S.index("EX={'o'"); j=S.index("hg=lambda x"); S=S[:i]+"EX={'o':float(os.environ.get('EXO','.03'))+0*gate(0,1),'n':float(os.environ.get('EXN','.02'))+0*gate(0,1)}\nBK_=m['new'].get('back'); BW=gate(BK_[0]-.001,BK_[1]+.001) if BK_ else 0*gate(0,1)\n"+S[j:]
r("*FPS/24*(1+.35*gate(.72,.95)[1:]*(b=='n')+(.35+.25*(b=='n'))*gate(-1.2,-.85)[1:]+.25*gate(-.8,-.4)[1:]*(b=='o')+.45*gate(-.32,.12)[1:]+.6*gate(-.02,.12)[1:]*(b=='o')+.7*gate(.6,.8)[1:]*(b=='o')+.2*gate(-.5,-.36)[1:]*(b=='o')+.25*gate(1.18,1.34)[1:]+(b=='o')*(.35*gate(.97,1.1)[1:]+.2*gate(.6,.72)[1:]))","*FPS/30*1.12*(1+.3*gate(-1.2,-.85)[1:])")
r("for b,rl,s in (('o',o,sa),('n',n,sb)):\n        X,turn,miss,root,h=rl.pose(P[b],palms,s)","for b,rl,s in (('n',n,sb),('o',o,sa)):\n        X,turn,miss,root,h=rl.pose(P[b],palms,s)\n        if b=='n' and BK_: palms=onback(X,rl); T['cx']=(300*hg(jnp.abs(tv(rl.B,X['Waist'][0]-rl.b)[:,0])-.1)**2*BW[:,0]).sum()")
r("def terms(z):","def onback(X,rl):\n    c=tv(rl.B,X['Waist'][0]+mv(X['Waist'][1],jnp.array([0,.45,.5]))-rl.b); e=tv(rl.B,mv(X['Waist'][1],jnp.array([.5,0,0]))); i=int(np.argmin(abs(ts-sum(BK_)/2)))\n    return c,e,jnp.clip(-c[i,0]/e[i,0],-.9,.9)\ndef terms(z):")
i=S.index("        if b=='o': # в группировке"); j=S.index("        T[b+'self']=0"); S=S[:i]+S[j:]
r("fre=gate(.655,9)[:,:,None]","fre=gate(-9,9)[:,:,None]")
r("    T['body']=900*hg(need-d).sum()","    need=need-9*BW[:,:,None]*E(lambda a,b:1. if 'Wrist' in a and ('Waist' in b or 'Sho' in b) else 0)\n    T['body']=900*hg(need-d).sum()")
r("np.zeros(F)","np.zeros(F)") if "np.zeros(F)" in S else None
r("i%200==0","i%100==0")
# итог: ладони на спине записываются как путь
r("sa,sb=sights(o,n,P['o'],P['n'])\nfor b,rl,sg","sa,sb=sights(o,n,P['o'],P['n'])\nif BK_: pl=onback(n.pose(P['n'],pl,sb)[0],n)\nfor b,rl,sg")
r("P=tu.tree_map(lambda a,b,c:np.array(a+b*c),Z0,z,S1)","PB=np.array(pl[0]*jnp.array([0,1.,1.])+jnp.array([.5,0,0]) if BK_ else pl); P=tu.tree_map(lambda a,b,c:np.array(a+b*c),Z0,z,S1)")
r("for q,x in zip(m['palms'],P['palms']): q[1]={'v':x.tolist()}","T_=np.arange(.02,.71,.04)\nif BK_: m['palms']=[[round(float(t),3),{'v':[float(np.interp(t,ts,PB[:,k])) for k in range(3)]}] for t in T_]")
sys.argv=['opt.py',W_,'1','start',N_]; exec(S)
C=None
def steps():
    for b,rl,sg in (('o',o,sa),('n',n,sb)):
        X,turn,miss,root,h=rl.pose({k:jnp.array(v) for k,v in P[b].items()},pl,sg); v=np.array(jnp.stack([ang(turn[k][1:],turn[k][:-1]) for k in ORDER],1))*FPS/30; i=np.argsort(-v.max(1))[:6]; print(b,'шаг',[(round(float(ts[a]),2),ORDER[int(v[a].argmax())],round(float(v[a].max()),2)) for a in i])
steps()
