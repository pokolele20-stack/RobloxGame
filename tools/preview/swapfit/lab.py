import json,numpy as np,ast
raw=open('out/dump.log').read()
D=json.loads(ast.literal_eval(raw[raw.index('{'):raw.rindex(']} None')+2])['results'][0])
K=json.load(open('out/preview/kits.json'))
def tris(sled, skip=()):
    out=[]
    for n,(c,z) in D['sleds'][sled]['parts'].items():
        V=K['sled_'+sled]['m'].get(n)
        if not V or n in skip: continue
        v=np.array(V['p']).reshape(-1,3)*np.array(z); r=np.array(c[3:]).reshape(3,3); out.append((v@r.T+np.array(c[:3])).reshape(-1,3,3))
    return np.concatenate(out)
def cloud(sled,den=60):
    rng=np.random.default_rng(1); t=tris(sled); a=np.linalg.norm(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]),axis=1)/2
    k=np.maximum(1,(a*den).astype(int)); i=np.repeat(np.arange(len(t)),k); u=rng.random((len(i),2)); fl=u.sum(1)>1; u[fl]=1-u[fl]
    return t[i,0]+u[:,:1]*(t[i,1]-t[i,0])+u[:,1:]*(t[i,2]-t[i,0])
def frames(name):
    F=[json.loads(l) for l in open(f'out/trailer/{name}.jsonl')][1:]
    kind={};size={};pos={};R=[]
    for f in F:
        for a in f['ad']: kind[a[0]],pos[a[0]],size[a[0]]=a[1],a[2],a[3]
        for m in f['mv']: pos[m[0]]=m[1]
        for r in f['rm']: pos.pop(r,None)
        R.append({i:pos[i] for i in pos if 'Double/' in kind[i] or kind[i]=='h' or 'sled_' in kind[i]})
    return F,kind,size,R
def M(c): return np.array(c[:3],float),np.array(c[3:],float).reshape(3,3)
def depth(P,c,z): # насколько точки внутри коробки
    p,R=M(c); q=np.abs((P-p)@R)-np.array(z)/2; return np.maximum(0,-q.max(1))
