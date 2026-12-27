# Опоры сцены на каждых санях: куда ставить стопы и ладони. Пишет out/holds.json
import numpy as np, json, sys
S=np.load('out/sleds.npz'); seats={l.split()[0]:np.array(list(map(float,l.split()[1:]))).reshape(2,3) for l in open('out/seats.txt')}
A0=seats['start']
# имя: точка на start, зона, что держит, размах поиска (x,z), разворот
FEET={'O.LF1':((-.5,2.225,-1.5),'F',0,.35,.6),'O.RF1':((.48,2.18,-1.55),'F',0,.35,.6),'O.LF2':((.45,3.08,.2),'F',3.14,.25,.7),'O.RF2':((-.45,3.1,.45),'F',-2.67,.25,.7),
 'N.LF1':((-.62,4.56,4.02),'H',.25,.7,1.),'N.LF2':((-.45,3.1,-.2),'F',0,.25,.7),'N.LF3':((-.5,2.18,-2),'F',0,.35,.8),'N.RF1':((.6,6.14,2.95),'T',-.157,.6,.8),'N.RF2':((.42,2.18,-1.95),'F',0,.35,.8)}
HANDS={'O.RH':((.5,5.1,2.5),(0,0,1),.5,.6),'O.LH':((.72,6.2,3.2),(0,-.6,-.8),.6,1.2),'N.RH':((-.75,6.22,2.95),(0,-1,0),.6,.8)}
def foot(P,x,z,yaw,y0,lift):
    c,s=np.cos(yaw),np.sin(yaw); d=P[:,[0,2]]-[x,z]; u=np.stack([c*d[:,0]-s*d[:,1],s*d[:,0]+c*d[:,1]],1); m=(np.abs(u)<.46).all(1); q=P[m,1]; near=P[m&((u**2).sum(1)<.12),1]
    best=(99,0)
    for y in np.arange(y0-1.6,y0+3.6,.05):
        k=((q>y+.1)&(q<y+1.3)).sum()/60.; t=((near>y-.12)&(near<=y+.05)).sum()
        flat=((q>y-.25)&(q<=y+.1)).sum()/max(1,(q>y-1.2).sum())
        c_=min(k,6)*1.5+(2 if t<2 else 0)+1.2*(1-flat)+lift*abs(y-y0)
        if c_<best[0]: best=(c_,y)
    return best
out={}
for s in S:
    P=S[s]; F=seats[s][0]-A0[0]; H=seats[s][1]-A0[1]; r={}
    # верх спинки: ищется около z спинки
    for n,(p,zone,yaw,dx,dz) in FEET.items():
        sh=F if zone=='F' else H if zone=='H' else np.array([0,.5*H[1],.35*H[2]]); q=np.array(p)+sh; best=(99,)
        lift=.35 if zone=='T' else .5 if zone=='H' else .25 if 'LF1' in n+'' or 'RF1' in n or 'LF3' in n or n=='N.RF2' else .8
        for x in np.arange(q[0]-dx,q[0]+dx+.01,.05 if dx<.3 else .1):
            if abs(x)<.38 : continue
            for z in np.arange(q[2]-dz,q[2]+dz+.01,.1):
                c,y=foot(P,x,z,yaw,q[1],lift); c+=.9*abs(x-q[0])+.7*abs(z-q[2])
                if c<best[0]: best=(c,x,y,z)
        r[n]=[round(float(v),2) for v in best[1:]]+[round(float(best[0]),2)]
    T=np.array(r['N.RF1'][:3])-np.array(FEET['N.RF1'][0])
    for n,(p,d,dx,dz) in HANDS.items():
        q=np.array(p)+[0,T[1],T[2]]; d=np.array(d)/np.linalg.norm(d); m=(np.abs(P[:,0]-q[0])<dx)&(np.abs(P[:,2]-q[2])<dz)&(np.abs(P[:,1]-q[1])<1.4); C=P[m]; best=(99,)
        for a in C[::max(1,len(C)//500)]:
            w=P-a; al=w@-d; si=np.linalg.norm(w+al[:,None]*d,axis=1); k=((al>.12)&(al<.8)&(si<.5)).sum()/30.; touch=((np.abs(al)<.1)&(si<.45)).sum()
            c=min(k,6)*1.5+(1 if touch<8 else 0)+np.abs(a-q)@[.8,.8,.8]
            if c<best[0]: best=(c,*a)
        r[n]=[round(float(v),2) for v in best[1:]]+[round(float(best[0]),2)]
    out[s]=r; print(s,'F',np.round(F,2),'H',np.round(H,2)); print('  ',' '.join(f'{k}:{v}' for k,v in r.items()),flush=True)
json.dump(out,open('out/holds.json','w'))
