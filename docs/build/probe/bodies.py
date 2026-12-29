# габариты зверей двора из assets/models (те же формулы, что Bodies.trunk и YardLife.size)
import json,re
R='/home/user/robloxgame/'
src=open(R+'src/shared/PetData.luau').read(); yard=open(R+'src/shared/Yard.luau').read()
role=dict(re.findall(r'(\w+) = "(chief|guard|imp)"',yard.split('Yard.ROLE')[1].split('} ::')[0]))
SIZE=[0,6,8.5,11.5,16,22]; REACH={}
rar={m[1]:int(m[2]) for m in re.finditer(r'add\("(\w+)", \d+, (\d)',src)}
for a,b in re.findall(r'add\("(\w+)", \d+, (\d)',src): rar[a]=int(b)
rows=[]
for s,r in role.items():
    d=json.load(open(f'{R}assets/models/{s}.json')); size=d['size']; core=d.get('core') or size
    if s not in rar: print('нет',s); continue
    grown=0.7+0.6*9/99
    m=re.search(r'MAX_LEVEL = (\d+)',src); grown=0.7+0.6*9/(int(m[1])-1)
    reach=(6+(SIZE[rar[s]]-6)*.55)*grown
    h=reach*core[1]/max(core[1],core[2]*.6,core[0]*.75); k=h/core[1]
    fr=bk=wd=tail=0
    for n,v in d['nodes'].items():
        x,z=v['pivot'][0]*k,v['pivot'][2]*k; kind=n[:4]
        if kind=='Tail': tail=max(tail,z)
        elif kind not in('Wing','Tent','Whis'): fr=min(fr,z);bk=max(bk,z);wd=max(wd,abs(x))
    f=-(fr-.12*h); b=bk+.14*h; w=max(wd+.08*h,.42*core[0]*k)
    rows.append(dict(s=s,role=r,rar=rar[s],h=h,front=f,back=b,tail=max(tail,b),wide=w,fullw=size[0]*k/2,fulll=size[2]*k/2))
rows.sort(key=lambda r:r['front']+r['tail'])
if __name__=='__main__':
    print(re.search(r'MAX_LEVEL = \d+',src)[0])
    print('%-20s %-5s %s %5s %5s %5s %5s %5s | %5s %5s | %s'%('вид','роль','р','рост','нос','круп','хвост','полшир','кр.шир','кр.дл','радиус круга'))
    for r in rows: print('%-20s %-5s %d %5.1f %5.1f %5.1f %5.1f %5.1f | %5.1f %5.1f | %5.1f'%(r['s'],r['role'],r['rar'],r['h'],r['front'],r['back'],r['tail'],r['wide'],r['fullw'],r['fulll'],max(r['front'],r['tail'],r['wide'])))
json.dump(rows,open('bodies.json','w'))
