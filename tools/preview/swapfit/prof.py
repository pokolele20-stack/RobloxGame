import sys, runpy, io, contextlib, numpy as np, json
# облако саней в их осях из записи
def cloud(path):
    sys.argv=['x',path]
    src=open('tools/preview/swapnum.py').read()
    src=src.split('worst = {}')[0]
    g={'__file__':'tools/preview/swapnum.py','__name__':'q'}
    exec(compile(src,'q','exec'),g)
    for f in g['F']:
        g['advance'](f)
        if isinstance(f.get('p'),dict) and f['p']['t']>-1.2:
            p,r=g['M'](f['p']['sled']); return (g['world'](p)-p)@r
if __name__=='__main__':
    S='start husky moss crystal sun candy lava shroom comet yeti aurora drakkar'.split()
    zs=np.arange(-4.5,7,.5)
    print('z       ',*(f'{z:5.1f}' for z in zs))
    out={}
    for s in S:
        W=cloud(f'out/trailer/swap_1_{s}_old.jsonl'); out[s]=W
        for name,lo,hi in (('серед',-.8,.8),('борт',1.0,2.6)):
            m=(np.abs(W[:,0])>=lo)&(np.abs(W[:,0])<hi) if lo>0 else np.abs(W[:,0])<hi
            print(f'{s:8}{name}',*(f'{W[m&(np.abs(W[:,2]-z)<.25),1].max():5.1f}' if (m&(np.abs(W[:,2]-z)<.25)).any() else '    -' for z in zs))
    np.savez('out/sleds.npz',**out)
