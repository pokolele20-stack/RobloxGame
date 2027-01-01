"""Модель зверя для view.py: сетка, веса костей, цвета."""
import json, numpy as np
R=''
C={}
def load(k):
    if k in C: return C[k]
    d=json.load(open(R+f'out/models/{k}.skin.json')); n=json.load(open(R+f'assets/models/{k}.json'))['nodes']
    pal=json.load(open(R+'assets/palettes.json'))
    names=list(d['bones']); par={b:n.get(b,{}).get('parent') for b in names}
    slots=list(json.load(open(R+f'assets/models/{k}.json'))['slots'].values())
    ms=[(key,np.array(m['p']).reshape(-1,3),np.array(m['c']),np.array(m['b']).reshape(-1,4),np.array(m['w']).reshape(-1,4)) for key,m in d['meshes'].items()]
    C[k]=(d['bones'],names,par,ms,slots); return C[k]
def box(c,size,r,col,wedge=False):
    s=np.array(size)/2; q=np.array([[x,y,z] for x in(-1,1) for y in(-1,1) for z in(-1,1)])*s
    if wedge: q[2],q[6]=q[0],q[4] # клин: спереди высоты нет
    v=q@np.array(r).T+np.array(c)
    f=[(0,1,3,2),(4,5,7,6),(0,1,5,4),(2,3,7,6),(0,2,6,4),(1,3,7,5)]
    return [(v[list(a)],col) for a in f]
