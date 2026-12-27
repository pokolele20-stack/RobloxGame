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
    i = best.argmin(); t = T[i]; e = 1e9
    for u in np.linspace(0, 1, 7):
        for v in np.linspace(0, 1 - u, 7):
            x = t[0] + (t[1] - t[0]) * u + (t[2] - t[0]) * v - q
            if x @ x < e: e, way = x @ x, x
    return best[i] ** .5, i, way
def deep(pts, T, C, tree, R):
    near = [i for i, d in enumerate(tree.query(pts)[0]) if d < R]
    worst = (0, '', 0)
    y0, y1, z0, z1 = T[:, :, 1].min(1), T[:, :, 1].max(1), T[:, :, 2].min(1), T[:, :, 2].max(1)
    for i in near:
        q = pts[i] + 1.3e-5 # луч вправо: сколько раз вошёл минус вышел
        c = T[(y0 < q[1]) & (y1 > q[1]) & (z0 < q[2]) & (z1 > q[2])] - q
        a, b, d = c[:, 0], c[:, 1], c[:, 2]
        f = lambda u, v: u[:, 1] * v[:, 2] - u[:, 2] * v[:, 1]
        A0, A1, A2 = f(b, d), f(d, a), f(a, b); S = A0 + A1 + A2
        hit = ((A0 > 0) & (A1 > 0) & (A2 > 0)) | ((A0 < 0) & (A1 < 0) & (A2 < 0))
        x = (A0 * a[:, 0] + A1 * b[:, 0] + A2 * d[:, 0]) / np.where(S == 0, 1, S)
        s = np.sign(S[hit]); x = x[hit]
        if abs(s[x > 0].sum()) > .5 and abs(s[x < 0].sum()) > .5: # луч в обе стороны: мех не замкнут, и один луч ошибается
            n = tree.query(pts[i], 40)[1]; v, k, way = far(pts[i], T[n])
            if v > worst[0]: worst = (v, MAIN[n[k]], way)
    return worst
g = np.linspace(-.5, .5, 4); BOX = np.array([(x, y, z) for x in g for y in g for z in g]) * .98
for log in [a for a in sys.argv[1:] if '.' in a]:
    s = open(log).read(); s = s[s.index("COMPLETE") + 9:]; s = s[:s.rindex('}') + 1]
    F = json.loads(ast.literal_eval(s)['results'][0]); F = json.loads(F[0]) if isinstance(F[0], str) else F
    w = {}; rows = {}
    for f in F[::2]:
        T = pose(f['bones'], f['k']); C = T.mean(1); tree = cKDTree(C)
        items = {k: BOX * np.array(v[1]) @ cf(v[0])[1].T + cf(v[0])[0] for k, v in f['parts'].items() if k != 'HumanoidRootPart'}
        if f.get('sled'): p, R = cf(f['sled']); items['сани'] = DECK @ R.T + p
        for k, pts in items.items():
            d, bone, way = deep(pts, T, C, tree, 2.5)
            if d > .15:
                body = cf(f['parts'].get('LowerTorso', f['parts'].get('Torso'))[0])[1]; rows.setdefault(f['q'], []).append((round(float(d), 2), k, str(bone), [round(float(x), 1) for x in way @ body]))
                w.setdefault(k, []).append((f['q'], round(float(d), 2), str(bone)))
    print('==', log)
    for k, v in w.items(): print(f'{k:14}', max(v, key=lambda x: x[1]), f'{v[0][0]}..{v[-1][0]}', len(v))
    print('-- по времени: глубина, часть, кость, куда выйти (вправо, вверх, назад от тела)')
    for q, r in rows.items(): print(q, ' '.join(f'{d}{k}/{b}{w}' for d, k, b, w in sorted(r, reverse=True)[:3]))
