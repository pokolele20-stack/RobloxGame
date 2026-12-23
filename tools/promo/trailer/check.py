"""Сводка замера вида: python3 -I tools/promo/trailer/check.py <клип> [...]. Кадры за порогами печатает по одному.
Пороги: сани видны хотя бы на 35 %, дорога впереди закрыта зверями не больше чем на 45 %, хранитель и один зверь не занимают больше 45 % экрана, до камеры не ближе 6 стадов, лапы не ниже 1 стада под дорогой."""
import json, sys
for name in sys.argv[1:]:
    R = json.load(open(f'out/trailer/{name}.check.json')); parts = {}
    for r in R: parts.setdefault(r['part'], []).append(r)
    for part, L in parts.items():
        bad = []
        for r in L:
            why = []
            if part != 'catch' and 0 <= r['sled'] < .35: why.append(f"сани {r['sled']:.0%}")
            if part == 'chase' and r['road'] + r['roadG'] > .45: why.append(f"дорога {r['road'] + r['roadG']:.0%}")
            if r['guard'] > .45: why.append(f"хранитель {r['guard']:.0%}")
            if r['pets'] > .45: why.append(f"упряжка {r['pets']:.0%}")
            near = min(r['near'].items(), key=lambda x: x[1]) if r['near'] else ('', 99)
            if near[1] < 6: why.append(f"{near[0]} в {near[1]} от камеры")
            low = min(r['low'].items(), key=lambda x: x[1]) if r['low'] else ('', 0)
            if low[1] < -1 and part != 'enter': why.append(f"{low[0]} под дорогой на {-low[1]} ({r.get('bone', {}).get(low[0], '')})")
            for k, h in r.get('hit', {}).items(): why.append(f"{k} насквозь: {h[0]} точек, {h[1]}")
            if why: bad.append((r['i'], r['n'], ', '.join(why)))
        m = lambda k: sum(x[k] for x in L) / len(L)
        print(f"{name} {part}: кадров {len(L)}, за порогом {len(bad)}; в среднем сани {m('sled'):.0%}, дорога закрыта {m('road') + m('roadG'):.0%}, хранитель {m('guard'):.0%}, упряжка {m('pets'):.0%}")
        for b in bad[:: max(1, len(bad) // 6)]: print('   ', *b)
