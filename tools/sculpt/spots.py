"""Куда на звере ложится снег и какой у него след, по сетке: src/client/Spots.luau.
back: три пятна (холка, круп, макушка): кость, точка от её начала, вверх, радиус, насколько спина круче лепки пятна. feet: подошва каждой стопы: середина, ширина и длина.
Запуск после export.py: python3 -I tools/sculpt/spots.py"""
import json, math, pathlib, re
import numpy as np
root = pathlib.Path(__file__).resolve().parents[2]
BODY = ('Body', 'Chest', 'Neck', 'Spine', 'Mantle', 'Hip', 'Shell', 'S1', 'S2', 'Core')
BEND = .34 / .8  # на сколько пятно в лепке опускается к краю, в долях радиуса
OWN = json.loads(pathlib.Path(__file__).with_suffix('.json').read_text())  # правки руками: зверь -> место -> поля

def mesh(i):
    s = json.loads((root / f'out/models/{i}.skin.json').read_text()); names = list(s['bones']); P, O = [], []
    for m in s['meshes'].values():
        p = np.array(m['p'], float).reshape(-1, 3); w = np.array(m['w']).reshape(-1, 4); b = np.array(m['b']).reshape(-1, 4); P.append(p); O.append(b[np.arange(len(b)), w.argmax(1)])
    return {k: np.array(v, float) for k, v in s['bones'].items()}, names, np.concatenate(P).reshape(-1, 3, 3), np.concatenate(O).reshape(-1, 3)

class Top:
    """Верх сетки под точкой (x, z)."""
    def __init__(self, T, own): self.T, self.own = T, own; self.lo, self.hi = T.min(1), T.max(1)
    def at(self, x, z):
        k = (self.lo[:, 0] <= x) & (self.hi[:, 0] >= x) & (self.lo[:, 2] <= z) & (self.hi[:, 2] >= z)
        if not k.any(): return None
        a, b, c = self.T[k, 0], self.T[k, 1], self.T[k, 2]; d = (b[:, 2] - c[:, 2]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 2] - c[:, 2]); d[abs(d) < 1e-9] = 1e9
        u = ((b[:, 2] - c[:, 2]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (z - c[:, 2])) / d; v = ((c[:, 2] - a[:, 2]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (z - c[:, 2])) / d; m = (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6)
        if not m.any(): return None
        y = np.where(m, u * a[:, 1] + v * b[:, 1] + (1 - u - v) * c[:, 1], -1e9); j = y.argmax(); return float(y[j]), int(self.own[k][j, 0])

def patch(top, B, names, z, rmax, x=0.0, cap=9.0):
    """Пятно с серединой в (x, z). Радиус: пока спина не стала круче 50 градусов."""
    c = top.at(x, z)
    if not c: return None
    r = rmax = min(rmax, cap)
    for k in np.linspace(.1, 1, 19):
        e = [top.at(x + s * k * rmax, z) for s in (1, -1)]
        if any(q is None or c[0] - q[0] > 1.15 * k * rmax for q in e): r = max(k, .7) * rmax; break  # гребень и шипы узкие, пятно всё равно ложится по обе стороны
    H = []
    for u in np.linspace(-.75, .75, 5):
        for v in np.linspace(-.75, .75, 5):
            q = top.at(x + u * r, z + v * r)
            if q and c[0] - q[0] < 1.8 * r: H.append((u * r, v * r, q[0]))
    if len(H) < 8: return None
    H = np.array(H)
    for _ in range(3):  # плоскость и кривизна поперёк; шипы и рога торчат выше и не считаются
        M = np.stack([np.ones(len(H)), H[:, 1], H[:, 0] ** 2], 1); k = np.linalg.lstsq(M, H[:, 2], rcond=None)[0]; e = H[:, 2] - M @ k; keep = e < max(.12 * r, 1.2 * e.std())
        if keep.all() or keep.sum() < 8: break
        H = H[keep]
    y, slope, bend = k; slope = float(np.clip(slope, -1.2, 1.2)); n = np.array([0, 1, -slope]); n /= np.linalg.norm(n)
    bone = names[c[1]]; p = np.array([x, y, z]) - B[bone]
    return [bone, *[round(float(q), 2) + 0. for q in p], round(math.atan(slope), 2) + 0., round(float(r), 2), round(float(np.clip(-bend * r / BEND, .5, 1.25)), 2)]

def spots(i, d):
    B, names, T, O = mesh(i); size = np.array(d.get('core') or d['size'], float); o = OWN.get(i, {}); fam = lambda pre: np.isin(O[:, 0], [k for k, n in enumerate(names) if n.startswith(pre)]); body, head = fam(BODY), fam(('Head',)); out = []
    P = T[body].reshape(-1, 3); near = P[abs(P[:, 0]) < .12 * size[0] + .2]; z0, z1 = np.percentile(near[:, 2], [2, 98]); chest = B.get('Chest', B['Body'])[2]; half = np.percentile(abs(P[:, 0]), 92); top = Top(T[body], O[body])
    for name, z in (('withers', min(chest, z0 + .45 * (z1 - z0))), ('croup', chest + .8 * (z1 - chest))):
        q = o.get(name, {})
        if q is None: out.append(None); continue
        out.append(patch(top, B, names, q.get('z', z), q.get('r', half * 1.02), q.get('x', 0.), .16 * max(size[1], size[2])))
    q = o.get('crown', {})
    if q is None or not head.any(): out.append(None)
    else:
        P = T[head].reshape(-1, 3); top = Top(T[head], O[head]); w = np.percentile(abs(P[:, 0]), 75); a, b = np.percentile(P[:, 2], [10, 95]); Z = np.linspace(a, b, 25); h = [top.at(0, z) for z in Z]; h = np.array([v[0] if v else -1e9 for v in h]); s = np.array([np.median(h[max(0, j - 2):j + 3]) for j in range(25)])
        out.append(patch(top, B, names, q.get('z', Z[s.argmax()]), q.get('r', w * .95), 0., .11 * max(size[1], size[2])))
    feet = {}
    V, W = T.reshape(-1, 3), O.reshape(-1)
    last = {}
    for n in names:
        g = re.match(r'(Leg|Arm|Tent)(.*?)(\d)$', n)
        if g and g[3] > last.get(g[1] + g[2], ('', '0'))[1]: last[g[1] + g[2]] = (n, g[3])
    last = {v[0] for v in last.values()}
    for k, n in enumerate(names):
        if n not in last: continue
        kids = [j for j, c in enumerate(names) if j == k or d['nodes'].get(c, {}).get('parent') == n and not re.match(r'(Leg|Arm).*\d$', c)]; Q = V[np.isin(W, kids)]
        if len(Q) < 6: continue
        lo = Q[:, 1].min(); H = np.ptp(Q[:, 1]); F = Q[Q[:, 1] < lo + max(.12, min(.45 * H, .035 * size[1]))]; a, b = F.min(0), F.max(0); m = (a + b) / 2 - B[n]; feet[n] = [round(float(q), 2) + 0. for q in (m[0], lo - B[n][1], m[2], b[0] - a[0], b[2] - a[2])]
    return out, feet

if __name__ == '__main__':
    lua = lambda q: 'false' if q is None else '{ "%s", %g, %g, %g, %g, %g, %g }' % tuple(q); rows = []
    for f in sorted((root / 'assets/models').glob('*.json')):
        d = json.loads(f.read_text())
        if not d.get('gait') or d['gait'] == 'gate' or d['id'].startswith(('giant_', 'big_')) or not (root / f'out/models/{d["id"]}.skin.json').exists(): continue
        b, feet = spots(d['id'], d); rows.append(f'\t{d["id"]} = {{ back = {{ ' + ', '.join(map(lua, b)) + ' }, feet = { ' + ', '.join('%s = { %g, %g, %g, %g, %g }' % (n, *q) for n, q in feet.items()) + ' } },')
    (root / 'src/client/Spots.luau').write_text('--!strict\n-- Собрано tools/sculpt/spots.py: куда на звере ложится снег (холка, круп, макушка) и размер каждой подошвы.\n-- back: кость, точка от её начала, наклон вперёд, радиус, крутизна. feet: середина подошвы от начала кости, ширина и длина.\nlocal Spots: { [string]: { back: { any }, feet: { [string]: { number } } } } = {\n' + '\n'.join(rows) + '\n}\n\nreturn Spots\n')
    print(len(rows), 'зверей')
