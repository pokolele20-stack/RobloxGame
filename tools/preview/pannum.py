"""Глыба и сковорода числами: pannum.py запись.jsonl... (сцена pair:foe_*, strip.sh). Всё в осях саней.
Кисть и ручка, стопа и опора, поворот сустава за кадр, вещь и тело друг в друге, застывшая поза, ускорение глыбы. Сани берёт из out/deck_<сани>.npy, если есть."""
import json, os, sys
import numpy as np
PAIRS = [('LowerTorso', 'UpperTorso'), ('UpperTorso', 'Head')] + [(a, b) for s in ('Left', 'Right') for a, b in (('UpperTorso', s + 'UpperArm'), (s + 'UpperArm', s + 'LowerArm'), (s + 'LowerArm', s + 'Hand'), ('LowerTorso', s + 'UpperLeg'), (s + 'UpperLeg', s + 'LowerLeg'), (s + 'LowerLeg', s + 'Foot'))]
P = lambda c: np.array(c[:3]); R = lambda c: np.array(c[3:]).reshape(3, 3)
LIMB = {'LH': 'LeftHand', 'RH': 'RightHand', 'LF': 'LeftFoot', 'RF': 'RightFoot'}
OLD = {'LH': 'Left Arm', 'RH': 'Right Arm', 'LF': 'Left Leg', 'RF': 'Right Leg'}  # тело R6
def hinge(m): return float(np.arctan2(m[2, 1], m[1, 1]))  # сгиб локтя вперёд больше нуля, колена меньше
def angle(m): return float(np.arccos(np.clip((np.trace(m) - 1) / 2, -1, 1)))
def disk():  # точки сковороды в её осях: дно, кромка, ручка
    s = .86; out = [(0, y * s, 0) for y in np.linspace(-1.3, 2, 9)]
    for r in (0, .9, 1.7, 2.1): out += [(r * s * np.cos(a), 4.35 * s + r * s * np.sin(a), z) for a in np.linspace(0, 2 * np.pi, 13)[:-1] for z in (-.3, .3)]
    return np.array(out)
def box(z, n=3):
    g = np.linspace(-.5, .5, n); q = np.array([(x, y, w) for x in g for y in g for w in g if max(abs(x), abs(y), abs(w)) == .5]); return q * np.array(z)
def depth(pts, c, z):  # насколько точки внутри коробки
    q = (pts - P(c)) @ R(c); d = np.min(np.array(z) / 2 - abs(q), axis=1); return max(0, float(d.max()))
SLED = None
def take(path):  # сетка саней из имени записи
    global SLED, GRID
    one = 'out/deck_%s.npy' % os.path.basename(path).split('_')[2]; SLED = np.load(one) if os.path.exists(one) else None; GRID = None
def grid(step=.07):  # глубина внутри саней по сетке: винтовое число по столбцам, затем расстояние до выхода
    from scipy.ndimage import distance_transform_edt
    lo, hi = np.array([-4, 0, -6.]), np.array([4, 11, 9.]); n = ((hi - lo) / step).astype(int); inside = np.zeros(n, np.int16); X, Z = lo[0] + (np.arange(n[0]) + .5) * step, lo[2] + (np.arange(n[2]) + .5) * step
    for a, b, c in SLED:
        d = (b[2] - c[2]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[2] - c[2])
        if abs(d) < 1e-9: continue
        t = np.array([a, b, c]); i = np.where((X >= t[:, 0].min()) & (X <= t[:, 0].max()))[0]; k = np.where((Z >= t[:, 2].min()) & (Z <= t[:, 2].max()))[0]
        if not len(i) or not len(k): continue
        x, z = np.meshgrid(X[i], Z[k], indexing='ij'); u = ((b[2] - c[2]) * (x - c[0]) + (c[0] - b[0]) * (z - c[2])) / d; v = ((c[2] - a[2]) * (x - c[0]) + (a[0] - c[0]) * (z - c[2])) / d; ok = (u >= 0) & (v >= 0) & (u + v < 1)
        y = u * a[1] + v * b[1] + (1 - u - v) * c[1]
        for p, q in zip(*np.where(ok)): inside[i[p], :max(0, min(n[1], int((y[p, q] - lo[1]) / step + .5))), k[q]] += 1 if d > 0 else -1
    return lo, step, distance_transform_edt(inside != 0) * step
GRID = None
def sled(pts):
    global GRID
    if GRID is None: GRID = grid()
    lo, step, g = GRID; q = ((pts - lo) / step).astype(int); q = q[((q >= 0) & (q < g.shape)).all(1)]
    return float(max(0, g[q[:, 0], q[:, 1], q[:, 2]].max() - step / 2)) if len(q) else 0
def run(path, full):
    take(path)
    F = [json.loads(l) for l in open(path)]; F = [f['foe'] for f in F if 'foe' in f]; D = disk()
    fps = 1 / np.median(np.diff([f['clock'] for f in F])); worst = {}; stand = F[0].get("stand", 0)
    def hit(name, v, f):
        if v > worst.get(name, (-1,))[0]: worst[name] = (v, round(f['q'], 2), None if f.get('w') is None else round(f['w'], 2))
    still = most = 0; when = 0; near = None
    for i, f in enumerate(F):
        g = F[i - 1] if i else None; pal = f['pal']; old = 'Torso' in pal; tip = OLD if old else LIMB
        if old: pal['Head'][1][0] = min(pal['Head'][1][0], 1.25)  # деталь головы R6 вдвое шире того, что видно
        body = ('Head', 'Torso', 'Left Leg', 'Right Leg') if old else ('Head', 'UpperTorso', 'LowerTorso', 'LeftUpperLeg', 'RightUpperLeg', 'LeftLowerLeg', 'RightLowerLeg')
        for k, (c, w, st) in (f['held'] or {}).items():
            if w < 1 or st < 1: continue
            b, z = pal[tip[k]]; edge = P(b) - R(b)[:, 1] * z[1] / 2
            hit('кисть' if k[1] == 'H' else 'стопа', float(np.linalg.norm(edge - P(c))), f)
        if g:
            for a, b in [('Torso', x) for x in ('Head', *OLD.values())] if old else PAIRS:
                m = lambda h: R(h['pal'][a][0]).T @ R(h['pal'][b][0]); hit('сустав ' + ('рука' if 'Arm' in b or 'Hand' in b else 'нога' if 'Leg' in b or 'Foot' in b else 'тело'), angle(m(g).T @ m(f)), f)
            hit('сковорода поворот', angle(R(g['pan']).T @ R(f['pan'])), f); hit('тело поворот', angle(R(g['pal'][body[2 - old]][0]).T @ R(pal[body[2 - old]][0])), f)
            hit('таз сдвиг', float(np.linalg.norm(P(pal[body[2 - old]][0]) - P(g['pal'][body[2 - old]][0]))), f)
            T, G = pal[body[1]][0], g['pal'][body[1]][0]
            m = max(np.linalg.norm((P(pal[k][0]) - P(T)) @ R(T) - (P(g['pal'][k][0]) - P(G)) @ R(G)) for k in pal); m = max(m, np.linalg.norm(P(T) - P(G)))
            still = still + 1 if m < .012 else 0
            if still > most: most, when = still, f['q']
        pts = D @ R(f['pan']).T + P(f['pan'])
        for k in body: hit('сковорода в голове' if k == 'Head' else 'сковорода в друге', depth(pts, *pal[k]), f)
        for k, v in (f.get('gear') or {}).items(): hit('сковорода в ' + k[:3], depth(pts, *v), f)
        hit('сустав разошёлся', f.get('tear', 0), f)
        if not old:
            for x in ('Left', 'Right'): hit('локоть назад', max(0, -hinge(R(pal[x + 'UpperArm'][0]).T @ R(pal[x + 'LowerArm'][0]))), f); hit('колено вперёд', max(0, hinge(R(pal[x + 'UpperLeg'][0]).T @ R(pal[x + 'LowerLeg'][0]))), f)
        if f.get('mate'):
            for k, v in f['mate'].items():
                hit('сковорода в каюре', depth(pts, *v), f)
                for n, w in pal.items(): hit('друг в каюре', depth(box(w[1]) @ R(w[0]).T + P(w[0]), *v), f)
        arms = [n for n in pal if 'LowerArm' in n or 'Hand' in n or old and 'Arm' in n]
        for n in arms:
            w = pal[n]
            for k in ('Head',) if old else ('Head', 'LowerTorso'): hit('рука в теле', depth(box(w[1]) @ R(w[0]).T + P(w[0]), *pal[k]), f)
            if not old: hit('рука в груди', depth(box(w[1]) @ R(w[0]).T + P(w[0]), *pal['UpperTorso']), f); hit('рука в бедре', max(depth(box(w[1]) @ R(w[0]).T + P(w[0]), *pal[k]) for k in ('LeftUpperLeg', 'RightUpperLeg')), f)
        if SLED is not None and full:
            hit('сковорода в санях', sled(pts), f)
            for n in ('Left Leg', 'Right Leg', 'Left Arm', 'Right Arm') if old else ('LeftLowerLeg', 'RightLowerLeg', 'LeftFoot', 'RightFoot', 'LowerTorso', 'LeftLowerArm', 'RightLowerArm'):
                w = pal[n]; hit('друг в санях ' + n, sled(box(w[1]) @ R(w[0]).T + P(w[0])), f)
        c, st, size = f['rock']
        if st == 'fly' or st == 'home': hit('глыба в друге', max(0, size / 2 * .9 - min(np.linalg.norm(P(c) - P(pal[k][0])) - min(pal[k][1]) / 2 for k in body[:2])), f)
        if 'face' in f and (st == 'fly' or st == 'home') and (near is None or abs(f['q']) < near[0]): near = (abs(f['q']), float(np.linalg.norm(P(c) - P(f['face']))) - size / 2, np.round(P(f['face']), 2).tolist())
    print(f'{os.path.basename(path)}: кадров {len(F)}, {fps:.0f} к/с, застывал {most / fps:.2f} с к q {when:.2f}' + (f', касание: просвет {near[1]:.2f}, место {near[2]}, рост стоя {F[0]["stand"]:.2f}' if near else ''))
    for k, v in sorted(worst.items()): print(f'  {k:26} {v[0]:.3f}  q {v[1]} w {v[2]}')
for p in sys.argv[1:] if __name__ == "__main__" else []:
    if p != 'full': run(p, 'full' in sys.argv)
