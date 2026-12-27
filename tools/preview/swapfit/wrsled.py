# out/sf_*.json -> src/client/SwapSleds.luau
import json,os
f=lambda v:', '.join(('%.2f'%(x+0)).rstrip('0').rstrip('.') if abs(x)>=.005 else '0' for x in v)
L=['--!strict','-- Смена мест на разных санях: насколько сдвинуты опоры и центр тяжести против SwapMoves, где всё написано под sled_start. Подобрано tools/preview/swapfit/sledfit.py.','-- hold: точки опор подряд, old, new, palms: ключи центра тяжести и ладоней, oldLimbs, newLimbs: свободные руки и ноги (LH, RH, LF, RF) в миги KNOTS, lean: наклон спины в те же миги, сначала old. Тройки x, y, z подряд.','local M: { [string]: { [string]: { [string]: { number } } } } = { over = {}, frog = {}, flag = {} }']
for w in ('over','frog','flag'):
    mv=json.load(open('out/cur.json' if w=='over' else f'out/opt_{w}.json')); base=json.load(open('out/cur.json')); n=0
    ID0={('old','LF',0):'O.LF1',('old','RF',0):'O.RF1',('old','LF',1):'O.LF2',('old','RF',1):'O.RF2',('old','RH',0):'O.RH',('old','LH',1):'O.LH',('new','RH',0):'N.RH',('new','LF',0):'N.LF1',('new','LF',1):'N.LF2',('new','LF',2):'N.LF3',('new','RF',0):'N.RF1',('new','RF',1):'N.RF2'}
    O=[]
    for b in('old','new'):
        for l in('LH','RH','LF','RF'):
            for i,h in enumerate(mv[b][l]['hold']):
                if 'at' not in h: continue
                nm=[v for (b2,l2,i2),v in ID0.items() if b2==b and l2==l and max(abs(p-q) for p,q in zip(base[b][l]['hold'][i2]['at']['v'],h['at']['v']))<.02]; O.append(nm[0] if nm else f'{b[0].upper()}.{l}+{i}')
    for s in 'start husky moss crystal sun candy lava shroom comet yeti aurora drakkar'.split():
        p=f'out/sf_{s}.json' if w=='over' else f'out/sf_{w}_{s}.json'
        d=json.load(open(p)) if os.path.exists(p) else {}
        if 'ol' not in d: print('нет',w,s); continue
        L.append(f'M.{w}.sled_{s} = {{'); L.append('\thold = { '+f([x for k in O for x in d['hold'][k]])+' },')
        for a,b in (('old','o'),('new','n'))+((('palms','p'),) if w!='flag' else ()): L.append(f'\t{a} = {{ '+f([x for r in d[b] for x in r[1:]])+' },')
        for a,b in (('oldLimbs','ol'),('newLimbs','nl')): L.append(f'\t{a} = {{ '+f([x for l in d[b] for k in l for x in k])+' },')
        if any(abs(x)>=.005 for r in d.get('lean',[]) for x in r): L.append('\tlean = { '+f([x for r in d['lean'] for x in r])+' },')
        L.append('}')
L.append('\nreturn M'); open('src/client/SwapSleds.luau','w').write('\n'.join(L)+'\n')
