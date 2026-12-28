"""Замеры горки по записи сцены hill: python3 -I tools/preview/hillnum.py hill_solo_film [гц].
Ладони и ручки ватрушки, стопы на месте, щелчки суставов, статуи, тела друг в друге, наделась ли ватрушка."""
import json, sys, numpy as np
src = open('tools/preview/dozenum.py').read().split('H, G, B = ')[0].replace('-(p + (C * s) @ R.T)[:, 1].min()', 'FLOOR(p) - (p + (C * s) @ R.T)[:, 1].min()').replace('if a[:, 1].min() < .06 and b[:, 1].min() < .06', 'if a[:, 1].min() - FLOOR(p) < .06 and b[:, 1].min() - FLOOR(p) < .06')
ORG = np.array([301, 0, 172]); FWD = np.array([-.933, 0, .36]); FWD /= np.linalg.norm(FWD)
def FLOOR(p): d = (p - ORG) @ FWD; return 24 if d < 0 else -9 if d < 140 else 0
exec(src)
B, H = [], []
for i, fr in enumerate(F):
    tubes = [(o[0], M(o[1])) for o in fr['extra']['things'] if 'Body' in o[0] or True]
    for a in range(men):
        hands = [P[i][a].get(k) for k in ('LeftHand', 'RightHand', 'Left Arm', 'Right Arm') if P[i][a].get(k)]
        g = []
        for h, x in zip(hands, (-1, 1)):
            R, p, s = h; tip = p - R[:, 1] * s[1] * .3; best = 9
            for _, (Rt, pt, st) in tubes: best = min(best, np.linalg.norm(pt + Rt @ np.array([x * 1.93, 1.86 - st[1], 0]) - tip))
            g.append(best)
        H.append((g, a, T[i]))
        for b in range(a + 1, men): B += [(d, T[i], f'{a + 1}/{b + 1} {x}/{z}') for x in P[i][a] for z in P[i][b] if np.linalg.norm(P[i][a][x][1] - P[i][b][z][1]) < 2.4 for d in [deep(P[i][a][x], P[i][b][z])] if d > .05]
for a in range(men): print(f'  {a + 1} ладони до ручек:', ' '.join(f'{min(g):.1f}/{max(g):.1f}' for g, q, t in H[::10] if q == a) if men == 1 else ' '.join(f'{min(g):.1f}' for g, q, t in H[a::men][::15]))
if men > 1: print('  тела друг в друге', top(B, 6) or 'нет')
