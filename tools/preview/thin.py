# Сводка сцены thin: python3 -I tools/preview/thin.py <журнал> ...
import json, re, sys
kits = json.load(open('/home/user/robloxgame/out/preview/kits.json'))
tri = {k: (sum(len(m['p']) // 9 for m in v['m'].values()), len(v['m'])) for k, v in kits.items()}
for path in sys.argv[1:]:
    for m in re.finditer(r'ВИД (\d+) (\w+) начало ([\d.]+) стройка на 1000 studs ([\d.]+) всего ([\d.]+) \| ([^\n\\"]+)', open(path).read().replace('\\n', '\n')):
        parts = shade = t = st = 0; big = {}
        for one in m[6].split():
            k, n = one.rsplit('=', 1); n = float(n); id = k.rstrip('*'); per = tri.get(id, (12, 1)); add = n * per[0] / per[1]
            parts += n; t += add; big[id] = big.get(id, 0) + add
            if k[-1] == '*': shade += n; st += add
        top = ', '.join(f'{k} {v/1000:.1f}k' for k, v in sorted(big.items(), key=lambda x: -x[1])[:9])
        print(f'мир {m[1]} {m[2]:5}: деталей в кадре {parts:.0f}, с тенью {shade:.0f}, треугольников {t/1000:.0f}k (в тени {st/1000:.0f}k), всего деталей {float(m[5]):.0f}, стройка {m[4]} мс на 1000 studs, старт {m[3]} мс\n    {top}')
