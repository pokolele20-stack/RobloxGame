"""Глыба и дно сковороды: таблица выступов src/client/PanReach.luau и замер касания.
  panreach.py make        собрать таблицу (после смены модели глыбы)
  panreach.py hit 1 2 8   по записям out/trailer/foe_<мир>_start_face.jsonl: + глыба внутри дна, - просвет, studs; норма у касания до 0,15
Сперва размеры частей из игры: { cat tools/preview/head.luau tools/preview/scenes/panparts.luau; } > out/parts.luau; bash tools/roblox/run_luau.sh out/parts.luau > out/parts.log"""
import json,sys,os,re
import numpy as np
K=json.load(open('out/preview/kits_own.json'))
ID={1:'ob_ammo_ice',2:'mate_stump',3:'crystal_o2',4:'ob_column',5:'candy_r',6:'lava_r',7:'shroom_o2',8:'space_s'}
PARTS={}
for l in open('out/parts.log',errors='ignore'):
    for m in re.finditer(r'ЧАСТЬ (\S+) (\S+) ([-\d.,]+) ([-\d.,]+)',l):
        PARTS.setdefault(m[1],{})[m[2]]=(np.array([float(x) for x in m[3].split(',')]),np.array([float(x) for x in m[4].split(',')]))
def cloud(id):
    out=[]
    for n,(size,c) in PARTS[id].items():
        t=np.array(K[id]['m'][n]['p']).reshape(-1,3,3)*size+c[:3]
        for a in np.linspace(0,1,7):
            for b in np.linspace(0,1-a,max(1,round((1-a)*6)+1)): out.append(t[:,0]*(1-a-b)+t[:,1]*a+t[:,2]*b)
    return np.concatenate(out)
SIZE={1:6.2,2:8.57,3:8.6,4:4.0,5:7.933,6:7.68,7:8.613,8:12} # рост глыбы в игре
N=1200; i=np.arange(N); y=1-2*(i+.5)/N; f=i*np.pi*(3-np.sqrt(5)); r=np.sqrt(1-y*y); D=np.stack([r*np.cos(f),y,r*np.sin(f)],1)
def table(C,disc,dirs):
    out=[]
    for d in dirs:
        h=C@d; lat2=(C*C).sum(1)-h*h; k=lat2<disc*disc; out.append(h[k].max() if k.any() else 0)
    return np.array(out)
def make():
    p='src/client/PanReach.luau'; s=open(p).read(); a=s.index('= {\n')+4; z=s.index('}\nlocal DIRS')
    rows=''.join('\t%s = "%s",\n'%(id,''.join('%03d'%round(v*1000) for v in np.clip(table(cloud(id),1.85/SIZE[w],D),0,.999))) for w,id in ID.items())
    open(p,'w').write(s[:a]+rows+s[z:])
def hit(worlds):
  for w in worlds:
    w=int(w); C=cloud(ID[w]); row=[]
    if not os.path.exists('out/trailer/foe_%d_start_face.jsonl'%w): print(w,'нет'); continue
    for l in open('out/trailer/foe_%d_start_face.jsonl'%w):
        f=json.loads(l).get('foe')
        if not f or f.get('w') is None or not f.get('rock') or 'face' not in f: continue
        c,st,size=f['rock']
        if st not in('fly','home') or f['w']>.26 or f['w']<.07: continue
        R=np.array(c[3:]).reshape(3,3); v=(C*size)@R.T+np.array(c[:3]); fc=f['pan']; Q=np.array(fc[3:]).reshape(3,3); p=np.array(fc[:3])+Q@np.array([0,4.35*.86,-.35]); n=-Q[:,2]
        q=(v-p); h=q@n; lat=np.linalg.norm(q-np.outer(h,n),axis=1); k=lat<1.85
        row.append('%.2f:%s'%(f['w'],'%+.2f'%-h[k].min() if k.any() else 'мимо'))
    print(w,ID[w],' '.join(row))
if __name__=='__main__': make() if sys.argv[1]=='make' else hit(sys.argv[2:])
