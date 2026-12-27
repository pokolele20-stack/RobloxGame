import sys; sys.path.insert(0,'tools/preview')
from seatnum import load
import numpy as np
S=dict(np.load('out/sleds.npz'))
for s in 'crystal sun candy lava shroom comet yeti aurora'.split():
    g=load(f'out/trailer/swap_1_{s}_old.jsonl'); add=[]; n=0
    for f in g['F']:
        g['advance'](f); P=f.get('p')
        if not isinstance(P,dict): continue
        n+=1
        if n%5: continue
        p,r=g['M'](P['sled'])
        for i,c in g['pos'].items():
            if isinstance(c,list) and len(c)==12 and '/Spin' in g['info'][i][0] and g['info'][i][0].startswith('m:sled_') and g['points'](i) is not None:
                a,b=g['M'](c); q=g['points'](i); q=q[::max(1,len(q)//6000)]; L=((q@b.T+a)-p)@r
                if abs(L).max()<12: add.append(L)
    A=np.concatenate(add); k=np.unique(np.round(A/.08).astype(int),axis=0,return_index=True)[1]; A=A[k]; S[s]=np.concatenate([S[s],A]); print(s,len(A),np.round(A.min(0),1),np.round(A.max(0),1),flush=True)
np.savez('out/sleds2.npz',**S)
