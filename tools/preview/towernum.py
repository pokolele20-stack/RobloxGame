"""Замеры вышки по записи сцены tower: python3 -I tools/preview/towernum.py tower_zip_film [гц].
Ладони и ручка гуся или щиколотки переднего, стопы на месте, щелчки суставов, статуи, тела друг в друге."""
import json, sys, numpy as np
src = open('tools/preview/dozenum.py').read().split('H, G, B = ')[0].replace('-(p + (C * s) @ R.T)[:, 1].min()', 'FLOOR(p) - (p + (C * s) @ R.T)[:, 1].min()').replace('if a[:, 1].min() < .06 and b[:, 1].min() < .06', 'if a[:, 1].min() - FLOOR(p) < .06 and b[:, 1].min() - FLOOR(p) < .06')
ORG = np.array([-268, 0, 31]); FWD = np.array([.736, 0, .677])
def FLOOR(p): d = (p - ORG) @ FWD; return 26 if d < 6.7 and p[1] > 24 else 0 if d < 270 else -9
exec(src)
def OUT(b, q): R, p, s = b; return max(0, np.linalg.norm(np.maximum(np.abs(R.T @ (q - p)) - s, 0)) - .5) # от ладони до чужой стопы, за вычетом толщины кисти
B, H = [], []
for i, fr in enumerate(F):
    bar = [M(o[1]) for o in fr['extra']['things'] if 'cart' in o[0]]
    for a in range(men):
        g = []
        for h in [P[i][a].get(k) for k in ('LeftHand', 'RightHand', 'Left Arm', 'Right Arm') if P[i][a].get(k)]:
            R, p, s = h; tip = p - R[:, 1] * s[1] * (.3 if s[1] > 1.5 else 0); best = 9
            for o in range(men):
                if o != a: best = min([best] + [OUT(P[i][o][k], tip) for k in ('LeftFoot', 'RightFoot') if k in P[i][o]])
            g.append(best)
        H.append((g, a, T[i]))
        for b in range(a + 1, men): B += [(d, T[i], f'{a + 1}/{b + 1} {x}/{z}') for x in P[i][a] for z in P[i][b] if np.linalg.norm(P[i][a][x][1] - P[i][b][z][1]) < 2.4 for d in [deep(P[i][a][x], P[i][b][z])] if d > .05]
for a in range(men): print(f'  {a + 1} ладони до чужих щиколоток:', ' '.join(f'{min(g):.1f}/{max(g):.1f}' for g, q, t in H[::10] if q == a) if men == 1 else ' '.join(f'{min(g):.1f}' for g, q, t in H[a::men][::15]))
if men > 1: print('  тела друг в друге', top(B, 6) or 'нет')
