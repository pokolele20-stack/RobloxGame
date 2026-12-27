"""Числа сценки у обочины из записи сцены roadside: python3 tools/preview/sidenum.py out/trailer/<имя>.jsonl
Сустав: поворот кости за кадр относительно родителя. Опора: нижняя вершина сетки от снега (плюс висит, минус утонула), когда зверь не в прыжке. Глубина одного зверя в другом: по вершинам и треугольникам."""
import sys, json, numpy as np
F = [json.loads(l) for l in open(sys.argv[1])]; SK = {}; FREE = set()
def loose(id):
    N = json.load(open(f'assets/models/{id}.json'))['nodes']; top = 'Body' if 'Body' in N else next(iter(N)); up = lambda n: n if 'parent' not in N[n] else up(N[n]['parent']); return {n for n in N if up(n) != top} | {'Snow', 'Mush', 'Nut', 'Ball', 'Shell', 'Prop', 'Fish'} & set(N)
def cf(c): return np.array(c[:3]), np.array(c[3:12]).reshape(3, 3)
def mesh(id):
    if id not in SK:
        d = json.load(open(f'out/models/{id}.skin.json')); m = d['meshes']['Skin']; SK[id] = (list(d['bones']), {k: np.array(v) for k, v in d['bones'].items()}, *(np.array(m[k]).reshape(-1, n) for k, n in (('p', 3), ('b', 4), ('w', 4))))
        FREE.update(loose(id)); N, H, P, B, W = SK[id]; SK[id] = (N, H, P, B, W / W.sum(1)[:, None])
    return SK[id]
def verts(a, skip=FREE):
    N, H, P, B, W = mesh(a['id']); out = np.zeros_like(P)
    for i, n in enumerate(N):
        p, R = cf(a['bones'][n][0])
        for j in range(4):
            m = (B[:, j] == i) & (W[:, j] > 0)
            if m.any(): out[m] += W[m, j][:, None] * (p + (P[m] - H[n]) * a['k'] @ R.T)
    own = np.array(N)[B[np.arange(len(B)), W.argmax(1)]]; keep = ~np.isin(own, list(skip)); return out, keep, own
turn = lambda a, b: float(np.arccos(np.clip((np.trace(a.T @ b) - 1) / 2, -1, 1)))
def depth(q, T):  # точки внутри тела (число оборотов больше половины) и расстояние от них до ближайшей поверхности
    A, B, C = (T[None, :, k] - q[:, None] for k in range(3)); a, b, c = (np.linalg.norm(v, axis=2) for v in (A, B, C))
    w = 2 * np.arctan2((A * np.cross(B, C)).sum(2), a * b * c + (A * B).sum(2) * c + (B * C).sum(2) * a + (C * A).sum(2) * b); q = q[abs(w.sum(1)) / (4 * np.pi) > .5]
    if not len(q): return 0
    s = np.concatenate([T.reshape(-1, 3), T.mean(1), (T[:, 0] + T[:, 1]) / 2, (T[:, 1] + T[:, 2]) / 2, (T[:, 0] + T[:, 2]) / 2]); return float(np.linalg.norm(q[:, None] - s[None], axis=2).min(1).max())
best, low, deep, wide = [], [], [], []
S = [f['side'] for f in F]
for i, s in enumerate(S):
    bodies = []
    for j, a in enumerate(s['actors']):
        if i and j < len(S[i - 1]['actors']):
            b = S[i - 1]['actors'][j]
            for n, (c, up) in a['bones'].items():
                if up and n not in FREE: best.append((turn(cf(b['bones'][up][0])[1].T @ cf(b['bones'][n][0])[1], cf(a['bones'][up][0])[1].T @ cf(c)[1]), f"{a['id'][7:]}{j + 1}.{n}", i))
        if i % 2: continue
        V, keep, own = verts(a); p, R = cf(a['base']); y = (V - p) @ R[:, 1]
        if s.get('road') and y.max() > -100:
            o, Q = cf(s['road']); x = abs((V - o) @ Q[:, 0]); x[(V - o) @ Q[:, 1] < -.5] = 99; wide.append((float(x.min()), f"{a['id'][7:]}{j + 1}.{own[x.argmin()]}", i))
        if a['id'] != 'arrive_ermine' and y[keep].min() > -8: low.append((float(y[keep].min()), f"{a['id'][7:]}{j + 1}.{own[keep][y[keep].argmin()]}", i))
        bodies.append((V, keep))
    if i % 4 == 0:
        for x in range(len(bodies)):
            for z in range(len(bodies)):
                if x == z: continue
                V, k = bodies[x]; U, m = bodies[z]; T = U.reshape(-1, 3, 3)[m.reshape(-1, 3).all(1)]; q = V[k]; lo, hi = T.min((0, 1)), T.max((0, 1)); q = np.unique(q[((q > lo) & (q < hi)).all(1)].round(2), axis=0)
                if len(q): deep.append((depth(q[::max(1, len(q) // 150)], T), f'{x + 1} в {z + 1}', i))
best.sort(reverse=True); low.sort(); d = 1 / 30
print(sys.argv[1], S[0].get('id'), 'кадров', len(S), 'расстояние до саней', S[0].get('near'), '..', S[-1].get('near'))
print('суставы, рад за кадр:', ', '.join(f'{v:.2f} {n} к{i}' for v, n, i in best[:6]), '| больше 0,35:', sum(v > .35 for v, _, _ in best), 'из', len(best))
if low: print('ниже снега:', [(round(v, 3), n, i) for v, n, i in low[:3]], '| в прыжке до', round(low[-1][0], 1))
if wide: wide.sort(); print('ближе всего к оси дороги:', [(round(v, 1), n, i) for v, n, i in wide[:2]], '(бордюр кончается у 31)')
deep.sort(reverse=True); print('друг в друге, studs:', [(round(v, 2), n, i) for v, n, i in deep[:4]] or 'нет')
