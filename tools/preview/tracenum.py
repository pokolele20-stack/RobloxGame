"""Числа сцены trace: отпечаток от подошвы, колея от полоза, деталей следа в кадре. python3 -I tools/preview/tracenum.py <имя записи>"""
import sys, json, pathlib
root = pathlib.Path(__file__).resolve().parents[2] / 'out/trailer'
for name in sys.argv[1:]:
    P, R, N, J = {}, [], [], {}
    for i, l in enumerate(open(root / f'{name}.jsonl')):
        d = json.loads(l); m = d.get('m')
        for k, a in d.get('j') or []: J[k] = max(J.get(k, (0, 0)), (a, i))
        if not m: continue
        N.append(m['n']); R += [(g, i) for g in m['r']]
        if i: [P.setdefault(p[2], []).append((p[0], p[1], i, p[3])) for p in m['p']]
    print(name, 'сустав за кадр, рад:', ', '.join('%s %.2f (%d)' % (k, *v) for k, v in sorted(J.items(), key=lambda x: -x[1][0])[:7]))
    if not N: continue
    for k, v in P.items(): v.sort(); print(name, k, 'отпечатков', len(v), 'вбок от подошвы средн %.3f макс %.3f (кадр %d %s)' % (sum(x[0] for x in v) / len(v), v[-1][0], v[-1][2], v[-1][3]), 'подошва над дорогой %.2f..%.2f' % (min(x[1] for x in v), max(x[1] for x in v)))
    R.sort(); print(name, 'колея от полоза: средн %.3f макс %.3f (кадр %d), замеров %d; деталей следа макс %d' % (sum(r[0] for r in R) / len(R), *R[-1], len(R), max(N)))
