"""Глыба и сковорода числами: pannum.py запись.jsonl... (сцена pair:foe_*, strip.sh). Всё в осях саней.
Кисть и ручка, стопа и опора, поворот сустава за кадр, вещь и тело друг в друге, застывшая поза, ускорение глыбы. Сани берёт из out/deck_T.npy, если есть."""
import json, os, sys
import numpy as np
PAIRS = [('LowerTorso', 'UpperTorso'), ('UpperTorso', 'Head')] + [(a, b) for s in ('Left', 'Right') for a, b in (('UpperTorso', s + 'UpperArm'), (s + 'UpperArm', s + 'LowerArm'), (s + 'LowerArm', s + 'Hand'), ('LowerTorso', s + 'UpperLeg'), (s + 'UpperLeg', s + 'LowerLeg'), (s + 'LowerLeg', s + 'Foot'))]
P = lambda c: np.array(c[:3]); R = lambda c: np.array(c[3:]).reshape(3, 3)
LIMB = {'LH': 'LeftHand', 'RH': 'RightHand', 'LF': 'LeftFoot', 'RF': 'RightFoot'}
def angle(m): return float(np.arccos(np.clip((np.trace(m) - 1) / 2, -1, 1)))
def disk():  # точки сковороды в её осях: дно, кромка, ручка
    s = .86; out = [(0, y * s, 0) for y in np.linspace(-1.3, 2, 9)]
    for r in (0, .9, 1.7, 2.1): out += [(r * s * np.cos(a), 4.35 * s + r * s * np.sin(a), z) for a in np.linspace(0, 2 * np.pi, 13)[:-1] for z in (-.3, .3)]
    return np.array(out)
def box(z, n=3):
    g = np.linspace(-.5, .5, n); q = np.array([(x, y, w) for x in g for y in g for w in g if max(abs(x), abs(y), abs(w)) == .5]); return q * np.array(z)
def depth(pts, c, z):  # насколько точки внутри коробки
    q = (pts - P(c)) @ R(c); d = np.min(np.array(z) / 2 - abs(q), axis=1); return max(0, float(d.max()))
SLED = np.load('out/deck_T.npy') if os.path.exists('out/deck_T.npy') else None
if SLED is not None: SLED = SLED - np.array([-.33, SLED.reshape(-1, 3)[:, 1].min(), .64])
def sled(pts):  # точка внутри саней: нечётное число пересечений лучом, глубина до ближней вершины грани
    pts = pts[(abs(pts[:, 0]) < 4) & (pts[:, 1] > 0) & (pts[:, 1] < 7.5) & (abs(pts[:, 2]) < 7)]
    if not len(pts): return 0
    a, b, c = SLED[:, 0], SLED[:, 1], SLED[:, 2]; n = np.cross(b - a, c - a); n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]; best = 0
    for p in pts:
        A, B, C = a - p, b - p, c - p; la, lb, lc = (np.linalg.norm(x, axis=1) for x in (A, B, C)); det = (A * np.cross(B, C)).sum(1)
        w = 2 * np.arctan2(det, la * lb * lc + (A * B).sum(1) * lc + (B * C).sum(1) * la + (C * A).sum(1) * lb).sum() / (4 * np.pi)
        if abs(w) > .5:
            d = abs((A * n).sum(1)); q = p + n * (A * n).sum(1)[:, None]; ok = np.ones(len(a), bool)
            for u, v in ((a, b), (b, c), (c, a)): ok &= (np.cross(v - u, q - u) * n).sum(1) >= -1e-6
            best = max(best, float(np.where(ok, d, np.minimum(np.minimum(la, lb), lc)).min()))
    return best
def run(path, full):
    F = [json.loads(l) for l in open(path)]; F = [f['foe'] for f in F if 'foe' in f]; D = disk()
    fps = 1 / np.median(np.diff([f['clock'] for f in F])); worst = {}
    def hit(name, v, f):
        if v > worst.get(name, (-1,))[0]: worst[name] = (v, round(f['q'], 2), None if f.get('w') is None else round(f['w'], 2))
    still = most = 0; when = 0
    for i, f in enumerate(F):
        g = F[i - 1] if i else None; pal = f['pal']
        for k, (c, w, st) in (f['held'] or {}).items():
            if w < 1 or st < 1: continue
            b, z = pal[LIMB[k]]; edge = P(b) - R(b)[:, 1] * z[1] / 2
            hit('кисть' if k[1] == 'H' else 'стопа', float(np.linalg.norm(edge - P(c))), f)
        if g:
            for a, b in PAIRS:
                m = lambda h: R(h['pal'][a][0]).T @ R(h['pal'][b][0]); hit('сустав ' + ('рука' if 'Arm' in b or 'Hand' in b else 'нога' if 'Leg' in b or 'Foot' in b else 'тело'), angle(m(g).T @ m(f)), f)
            hit('сковорода поворот', angle(R(g['pan']).T @ R(f['pan'])), f); hit('тело поворот', angle(R(g['pal']['LowerTorso'][0]).T @ R(pal['LowerTorso'][0])), f)
            hit('таз сдвиг', float(np.linalg.norm(P(pal['LowerTorso'][0]) - P(g['pal']['LowerTorso'][0]))), f)
            T, G = pal['UpperTorso'][0], g['pal']['UpperTorso'][0]
            m = max(np.linalg.norm((P(pal[k][0]) - P(T)) @ R(T) - (P(g['pal'][k][0]) - P(G)) @ R(G)) for k in pal); m = max(m, np.linalg.norm(P(T) - P(G)))
            still = still + 1 if m < .012 else 0
            if still > most: most, when = still, f['q']
        pts = D @ R(f['pan']).T + P(f['pan'])
        for k in ('Head', 'UpperTorso', 'LowerTorso', 'LeftUpperLeg', 'RightUpperLeg', 'LeftLowerLeg', 'RightLowerLeg'): hit('сковорода в друге', depth(pts, *pal[k]), f)
        if f.get('mate'):
            for k, v in f['mate'].items():
                hit('сковорода в каюре', depth(pts, *v), f)
                for n, w in pal.items(): hit('друг в каюре', depth(box(w[1]) @ R(w[0]).T + P(w[0]), *v), f)
        arms = [n for n in pal if 'LowerArm' in n or 'Hand' in n]
        for n in arms:
            w = pal[n]
            for k in ('Head', 'LowerTorso'): hit('рука в теле', depth(box(w[1]) @ R(w[0]).T + P(w[0]), *pal[k]), f)
        if SLED is not None and full:
            hit('сковорода в санях', sled(pts), f)
            for n in ('LeftLowerLeg', 'RightLowerLeg', 'LeftFoot', 'RightFoot', 'LowerTorso', 'LeftLowerArm', 'RightLowerArm'):
                w = pal[n]; hit('друг в санях ' + n, sled(box(w[1]) @ R(w[0]).T + P(w[0])), f)
        c, st, size = f['rock']
        if st == 'fly' or st == 'home': hit('глыба в друге', max(0, size / 2 * .9 - min(np.linalg.norm(P(c) - P(pal[k][0])) - min(pal[k][1]) / 2 for k in ('Head', 'UpperTorso'))), f)
    print(f'{os.path.basename(path)}: кадров {len(F)}, {fps:.0f} к/с, застывал {most / fps:.2f} с к q {when:.2f}')
    for k, v in sorted(worst.items()): print(f'  {k:26} {v[0]:.3f}  q {v[1]} w {v[2]}')
for p in sys.argv[1:]:
    if p != 'full': run(p, 'full' in sys.argv)
