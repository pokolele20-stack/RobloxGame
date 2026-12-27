"""Числа сцены trace: отпечаток от подошвы, колея от полоза, деталей следа в кадре. python3 -I tools/preview/tracenum.py <имя записи>"""
import sys, json, pathlib
root = pathlib.Path(__file__).resolve().parents[2] / 'out/trailer'
for name in sys.argv[1:]:
    P, R, N, J = {}, [], [], {}
    for i, l in enumerate(open(root / f'{name}.jsonl')):
        d = json.loads(l); m = d.get('m')
        for k, a in d.get('j') or []: J[k] = max(J.get(k, (0, 0)), (a, i))
        if not m: continue
        N.append(m['n']); R += [(*g, i) for g in m['r']]
        if i: [P.setdefault(p[2], []).append((p[0], p[1], i, p[3])) for p in m['p']]
    print(name, 'сустав за кадр, рад:', ', '.join('%s %.2f (%d)' % (k, *v) for k, v in sorted(J.items(), key=lambda x: -x[1][0])[:7]))
    if not N: continue
    G = {}
    for l in open(root / f'{name}.jsonl'):
        for g in (json.loads(l).get('m') or {}).get('g') or []: G.setdefault(g[0], []).append((g[2], g[3], g[1]))
    for k, v in G.items(): v.sort(); print(name, k, 'стопа на дороге проехала: половина %.2f, 90%% %.2f, макс %.2f (%s, кадров %d), шагов %d' % (v[len(v) // 2][0], v[int(.9 * len(v))][0], v[-1][0], v[-1][2], v[-1][1], len(v)))
    for k, v in P.items(): v.sort(); H = sorted(x[1] for x in v); q = lambda u: H[min(len(H) - 1, int(u * len(H)))]; print(name, k, 'отпечатков', len(v), 'вбок от подошвы средн %.3f макс %.3f (кадр %d %s)' % (sum(x[0] for x in v) / len(v), v[-1][0], v[-1][2], v[-1][3]), 'подошва над дорогой мин %.2f, половина %.2f, 90%% %.2f, макс %.2f' % (H[0], q(.5), q(.9), H[-1]))
    on = [r for r in R if r[0] < 1.5]; on.sort(key=lambda r: abs(r[1])); print(name, 'колея: вбок макс %.3f, по высоте от полоза 90%% %.3f, макс %.3f (кадр %d); разорвана в %d из %d замеров; деталей следа макс %d' % (max(r[0] for r in on), abs(on[int(.9 * len(on))][1]), on[-1][1], on[-1][2], len(R) - len(on), len(R), max(N)))
