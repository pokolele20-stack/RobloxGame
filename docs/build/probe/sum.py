
import json,glob
names=["редко, 12","обычно, 30","густо, 60","битком, до 100","стены поперёк","лабиринт","глухие стены","загон вокруг","сетка столбов"]
PL={};FT={};T={};K=[None]*9;n=0;s=0;L={k:[] for k in("cost","late","turn","field")}
for f in sorted(glob.glob("raw_*.txt")):
    t=open(f).read()
    for l in t.splitlines():
        if l.startswith("RAW"): r=json.loads(l[3:])
        elif "СКВОЗЬ" in l[:7] or "ВСТРЕЧА" in l[:8] or "luau:" in l or "было" in l or "ВЕСЬ" in l: print(l)
    for k,v in r["tot"].items(): T[k]=max(T.get(k,0),v) if k in("deep","spin","acc","hop","late","dv","jump") else T.get(k,0)+v
    for a,b in(('pl',PL),('fit',FT)):
        for k,v in r[a].items(): b[k]=max(b.get(k,0),v) if k in('worst','long','most') else b.get(k,0)+v
    n+=r["n"]; s+=r["sum"]
    for k in L: L[k]+=r[k]
    for i,g in enumerate(r["kinds"]):
        if K[i] is None: K[i]=g
        else:
            for k,v in g.items(): K[i][k]=[a+b for a,b in zip(K[i][k],v)] if isinstance(v,list) else K[i][k]+v
print({k:round(v,3) for k,v in T.items()})
q=lambda k,p: sorted(L[k])[min(len(L[k])-1,int(len(L[k])*p))]
print("решений %d, средн %.2f мс, p50 %.2f p95 %.2f макс %.1f | поле p50 %.2f макс %.1f | висит p50 %.2f p95 %.2f макс %.2f | поворот p99 %.1f макс %.1f"%(n,s/n*1000,q("cost",.5)*1e3,q("cost",.95)*1e3,max(L["cost"])*1e3,q("field",.5)*1e3,max(L["field"])*1e3,q("late",.5),q("late",.95),max(L["late"]),q("turn",.99),max(L["turn"])))
for i,g in enumerate(K):
    f=g["fit"]; print("%-16s дворов %d вещей %.0f мелкие %d/%d средние %d/%d огромные %d/%d шагов %.1f прыжков %.1f стояли %d из %d, карман у %d"%(names[i],g["runs"],g["items"]/g["runs"],f[3],f[0],f[4],f[1],f[5],f[2],g["legs"]/g["pets"],g["leaps"]/g["pets"],g["still"],g["pets"],g["pocket"]))

print("игрок",PL); print("сцена",FT)
