# Место пассажира на санях: снять shoot.sh pair:seats_1_1 pair:seats_1_5 pair:seats_1_9, затем python3 -I tools/preview/seatfit.py из корня. Числа это сдвиг от нынешнего места: вверх, назад, зазор под ним.
import json, numpy as np
kits=json.load(open('out/preview/kits.json'))
rng=np.random.default_rng(1)
for f in ('11','15','19'):
    for s in json.load(open(f'out/preview/pairseats{f}.json')):
        if not s['name'].endswith('a'): continue
        ps=s['parts']; sled=[p for p in ps if p[0][2:].startswith('sled_')]
        
        dbl=[p for p in ps if 'Double/' in p[0]]
        tor=[p for p in dbl if 'UpperTorso' in p[0]]
        me=[p for p in tor if p[3]=='e0489d'][0]; he=[p for p in tor if p is not me][0]
        c=np.array(me[1][:3]); d=np.array(he[1][:3])
        body=min((p for p in sled if p[0].endswith('Body__Skin')),key=lambda p:np.linalg.norm(np.array(p[1][:3])-d)); name=body[0][2:].split('/')[0]; sled=[p for p in sled if p[0][2:].startswith(name+'/') and np.linalg.norm(np.array(p[1][:3])-d)<14]
        R=np.array(body[1][3:]).reshape(3,3)
        P=[]
        for p in sled:
            n,m=p[0][2:].split('/'); V=kits.get(n,{}).get('m',{}).get(m)
            if not V: continue
            v=np.array(V['p']).reshape(-1,3)*np.array(p[2]); r=np.array(p[1][3:]).reshape(3,3); v=v@r.T+np.array(p[1][:3])
            t=v.reshape(-1,3,3); a=np.linalg.norm(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]),axis=1)/2
            k=np.maximum(1,(a*30).astype(int)); i=np.repeat(np.arange(len(t)),k)
            u=rng.random((len(i),2)); fl=u.sum(1)>1; u[fl]=1-u[fl]
            P.append(t[i,0]+u[:,:1]*(t[i,1]-t[i,0])+u[:,1:]*(t[i,2]-t[i,0]))
        P=np.concatenate(P); P=P[np.linalg.norm(P-c,axis=1)<8]
        near=[p for p in dbl if np.linalg.norm(np.array(p[1][:3])-c)<np.linalg.norm(np.array(p[1][:3])-d)]
        def hits(dy,dz):
            o=R@np.array([0,dy,dz]); tot=0; det={}
            for p in near:
                r=np.array(p[1][3:]).reshape(3,3); q=(P-np.array(p[1][:3])-o)@r; h=np.array(p[2])/2-0.12
                k=int((np.abs(q)<h).all(1).sum()); part=p[0].split('/')[1]
                w=0.25 if 'Leg' in part or 'Foot' in part else 1
                tot+=w*k; 
                if k: det[part]=k
            return tot,det
        low=[p for p in near if 'LowerTorso' in p[0]][0]
        L=(np.array(low[1][:3])-np.array(body[1][:3]))@R; Q=(P-np.array(body[1][:3]))@R
        def gap(dy,dz):
            m=(abs(Q[:,0]-L[0])<.6)&(abs(Q[:,2]-L[2]-dz)<.5)&(Q[:,1]<L[1]+dy+.1)
            return L[1]+dy-low[2][1]/2-(Q[m,1].max() if m.any() else -9)
        H=(d-c)@R
        res=sorted((hits(y,z)[0]+60*max(0,gap(y,z)-.15)+10*abs(z)+10*abs(y),y,z,round(gap(y,z),2)) for y in np.arange(-1,3.1,.25) for z in np.arange(-1.5,2.1,.25))
        h=hits(0,0); print(name,'сейчас',round(h[0]),h[1],'зазор',round(gap(0,0),2),'| лучшие',[(round(a),float(y),float(z),float(g)) for a,y,z,g in res[:3]],hits(res[0][1],res[0][2])[1])
