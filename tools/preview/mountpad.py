"""Верх спины под седоком для файла вида: mountpad.py storm_wolf <z седла>. Печатает pad = { {x, y, z, w} } в мерках модели, w: насколько точку ведёт Chest, а не Body."""
import json, sys, numpy as np
kind, z0 = sys.argv[1], float(sys.argv[2]); step = float(sys.argv[3]) if len(sys.argv) > 3 else .3; skip = tuple((sys.argv[4] if len(sys.argv) > 4 else 'Head,Neck,Jaw,Ear,Tail').split(','))
m = json.load(open(__file__.rsplit('/tools/', 1)[0] + '/out/models/%s.skin.json' % kind)); g = m['meshes']['Skin']; names = list(m['bones'])
P, B, W = np.array(g['p']).reshape(-1, 3), np.array(g['b']).reshape(-1, 4), np.array(g['w']).reshape(-1, 4); W = W / W.sum(1)[:, None]
def part(pred): return sum(np.where(B == i, W, 0).sum(1) for i, n in enumerate(names) if pred(n))
off, chest, body = part(lambda n: n.startswith(skip)), part(lambda n: n == 'Chest'), part(lambda n: n == 'Body')
T = P.reshape(-1, 3, 3); ok = (off.reshape(-1, 3).max(1) < .3)
def top(x, z): # верх сетки над точкой: луч вниз, а не ближайшая вершина
    a, b, c = T[:, 0], T[:, 1], T[:, 2]; d = (b[:, 2] - c[:, 2]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 2] - c[:, 2])
    with np.errstate(all='ignore'):
        u = ((b[:, 2] - c[:, 2]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (z - c[:, 2])) / d; v = ((c[:, 2] - a[:, 2]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (z - c[:, 2])) / d
        hit = ok & (u >= 0) & (v >= 0) & (u + v <= 1)
    if not hit.any(): return None
    y = u * a[:, 1] + v * b[:, 1] + (1 - u - v) * c[:, 1]; i = np.where(hit)[0][y[hit].argmax()]
    w = np.dot([u[i], v[i], 1 - u[i] - v[i]], (chest / np.maximum(1e-6, chest + body)).reshape(-1, 3)[i]); return y[i], w
out = []
for i in range(-5, 6):
    for x in (-.3, 0, .3):
        z = z0 + i * step; q = top(x, z)
        if q: out.append('{ %g, %.2f, %.2f, %.2f }' % (x, q[0], z, q[1]))
print('pad = { ' + ', '.join(out) + ' },')
