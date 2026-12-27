"""Проникновение в начале игры: introdeep.py лог ... Лог пишет сцена intropose. Печатает, когда часть тела игрока или сани глубже 0.15 в йети.
Сетка йети ставится по костям, точки берутся внутри коробок тела и по сетке саней (out/deck_husky.npy)."""
import json, re, sys, ast, numpy as np
from scipy.spatial import cKDTree
SK = json.load(open('out/models/yeti_king.skin.json')); N = list(SK['bones']); H = {k: np.array(v) for k, v in SK['bones'].items()}
m = SK['meshes']['Skin']; P = np.array(m['p'], float).reshape(-1, 3); B = np.array(m['b']).reshape(-1, 4); W = np.array(m['w'], float).reshape(-1, 4); W /= W.sum(1, keepdims=True)
MAIN = np.array(N)[B[np.arange(len(P)), W.argmax(1)]][::3]
DECK = np.unique(np.load('out/deck_husky.npy').reshape(-1, 3).round(1), axis=0)
def cf(c): c = np.array(c, float); return c[:3], c[3:].reshape(3, 3)
def pose(b, S):
    X = np.zeros_like(P)
    for j in range(4):
        for i in np.unique(B[:, j]):
            k = (B[:, j] == i) & (W[:, j] > 0)
            if k.any(): p, R = cf(b[N[i]]); X[k] += W[k, j:j + 1] * (((P[k] - H[N[i]]) * S) @ R.T + p)
    return X.reshape(-1, 3, 3)
def far(q, T):  # от точки до ближайшего треугольника
    a, ab, ac = T[:, 0], T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]; best = 1e9
    for u in np.linspace(0, 1, 7):
        for v in np.linspace(0, 1 - u, 7): best = np.minimum(best, ((a + ab * u + ac * v - q) ** 2).sum(1))
    i = best.argmin(); return best[i] ** .5, i
def deep(pts, T, C, tree, R):
    near = [i for i, d in enumerate(tree.query(pts)[0]) if d < R]
    worst = (0, '')
    for i in near:
        a, b, d = (T[:, k] - pts[i] for k in range(3)); la, lb, ld = (np.linalg.norm(x, axis=1) for x in (a, b, d))
        w = (2 * np.arctan2((a * np.cross(b, d)).sum(1), la * lb * ld + (a * b).sum(1) * ld + (b * d).sum(1) * la + (d * a).sum(1) * lb)).sum() / 4 / np.pi
        if abs(w) > .5:
            v, k = far(pts[i], T)
            if v > worst[0]: worst = (v, MAIN[k])
    return worst
g = np.linspace(-.5, .5, 4); BOX = np.array([(x, y, z) for x in g for y in g for z in g]) * .98
for log in sys.argv[1:]:
    s = open(log).read(); s = s[s.index("COMPLETE") + 9:]; s = s[:s.rindex('}') + 1]
    F = json.loads(ast.literal_eval(s)['results'][0]); F = json.loads(F[0]) if isinstance(F[0], str) else F
    w = {}
    for f in F:
        T = pose(f['bones'], f['k']); C = T.mean(1); tree = cKDTree(C)
        items = {k: BOX * np.array(v[1]) @ cf(v[0])[1].T + cf(v[0])[0] for k, v in f['parts'].items() if k != 'HumanoidRootPart'}
        if f.get('sled'): p, R = cf(f['sled']); items['сани'] = DECK @ R.T + p
        for k, pts in items.items():
            d, bone = deep(pts, T, C, tree, 2.5)
            if d > .15: w.setdefault(k, []).append((f['q'], round(float(d), 2), str(bone)))
    print('==', log)
    for k, v in w.items(): print(f'{k:14}', 'хуже всего', max(v, key=lambda x: x[1]), '| когда', f'{v[0][0]}..{v[-1][0]}', len(v), '|', ' '.join(f'{a}:{b}{c}' for a, b, c in v[::max(1, len(v) // 8)]))
