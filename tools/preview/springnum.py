"""Замеры источника по записи сцены spring: python3 -I tools/preview/springnum.py spring_fly_film [гц].
Ладони и камни, стопы на месте, щелчки суставов, статуи, тела друг в друге."""
import json, sys, numpy as np
src = open('tools/preview/dozenum.py').read().split('H, G, B = ')[0].replace('-(p + (C * s) @ R.T)[:, 1].min()', 'FLOOR(p) - (p + (C * s) @ R.T)[:, 1].min()').replace('if a[:, 1].min() < .06 and b[:, 1].min() < .06', 'if a[:, 1].min() - FLOOR(p) < .06 and b[:, 1].min() - FLOOR(p) < .06')
ORG = np.array([262, 0, 40.]); FWD = np.array([0, 0, 66.]) - ORG; FWD /= np.linalg.norm(FWD)
def FLOOR(p): d = p - ORG; d = d * [1, 0, 1]; r = np.linalg.norm(d); f = d @ FWD; return -9 if r < 8.3 else 2.35 if 7.6 < f < 10.5 and np.linalg.norm(d - f * FWD) < 2.2 else -9 if r < 10.6 else 0
exec(src)
B, H = [], []
for i, fr in enumerate(F):
    th = [(o[0], M(o[1])) for o in fr['extra']['things']]
    for a in range(men):
        g = []
        for h in [P[i][a].get(k) for k in ('LeftHand', 'RightHand', 'Left Arm', 'Right Arm') if P[i][a].get(k)]:
            R, p, s = h; best = 9
            for n, (Q, q, z) in th: # от поверхности ладони до верха шкуры, рукояти или ручки крышки
                if 'skin' in n and np.linalg.norm(q - p) < 3: best = min(best, abs((p - q) @ Q[:, 1] - z[1] / 2) - np.abs(Q[:, 1] @ (R * s)).sum() / 2)
                elif 'skin' not in n: best = min(best, deep((R, p, s), (Q, q, z)) and 0 or np.linalg.norm(q - p) - 1.2)
            g.append(max(0, best))
        H.append((g, a, T[i]))
        for b in range(a + 1, men): B += [(d, T[i], f'{a + 1}/{b + 1} {x}/{z}') for x in P[i][a] for z in P[i][b] if np.linalg.norm(P[i][a][x][1] - P[i][b][z][1]) < 2.4 for d in [deep(P[i][a][x], P[i][b][z])] if d > .05]
for a in range(men): print(f'  {a + 1} ладонь до шкуры или рукояти, лучшее за полсекунды:', ' '.join('/'.join(f'{min(x[0][c] for x in w):.2f}' for c in range(len(w[0][0]))) for w in [[h for h in H if h[1] == a][q:q + 15] for q in range(0, len(F), 15)]))
if men > 1: print('  тела друг в друге', top(B, 6) or 'нет')
