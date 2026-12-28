"""Замеры спящего йети по записи сцены doze: python3 -I tools/preview/dozenum.py doze_hold_film [гц].
Перо и подошва, лапа и тело игрока, стопы на месте, тело ниже снега, щелчки суставов, статуи, тела друг в друге."""
import json, sys, numpy as np
n = sys.argv[1]; hz = float(sys.argv[2]) if len(sys.argv) > 2 else 30; K = 1.6414
F = [json.loads(l) for l in open(f'out/trailer/{n}.jsonl')]; F = [f['p'] for f in F if f.get('p')]
C3 = lambda c: (np.array(c[3:]).reshape(3, 3), np.array(c[:3]))
def M(k): R, p = C3(k[0]); return R, p, np.array(k[1]) / 2
C = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)])
def deep(a, b):
    Ra, pa, sa = a; Rb, pb, sb = b; best = 9
    for x in [Ra[:, i] for i in range(3)] + [Rb[:, i] for i in range(3)] + [np.cross(Ra[:, i], Rb[:, j]) for i in range(3) for j in range(3)]:
        l = np.linalg.norm(x)
        if l < 1e-4: continue
        x = x / l; best = min(best, np.abs(Ra.T @ x) @ sa + np.abs(Rb.T @ x) @ sb - abs((pb - pa) @ x))
        if best <= 0: return 0
    return best
t0 = F[0]['t']; T = [f['t'] - t0 for f in F]
top = lambda L, k=3: ', '.join(f'{v:.2f}@{t:.2f} {w}' for v, t, w in sorted(L, key=lambda x: -x[0])[:k])
men = len(F[0]['men']); P = [[{k: M(v) for k, v in m.items() if k != 'HumanoidRootPart'} for m in f['men']] for f in F]
kind = [f.get('kind') or '' for f in F]
for m in range(men):
    low = [max((max(0, -(p + (C * s) @ R.T)[:, 1].min()), t, b) for b, (R, p, s) in q[m].items() if 'LowerLeg' not in b) for q, t in zip(P, T)]
    slip = []
    for i in range(1, len(P)):
        for f in ('LeftFoot', 'RightFoot', 'Left Leg', 'Right Leg'):
            if f in P[i][m]:
                R, p, s = P[i][m][f]; R0, p0, s0 = P[i - 1][m][f]; a, b = p + (C * s) @ R.T, p0 + (C * s0) @ R0.T; j = b[:, 1].argmin()
                if a[:, 1].min() < .06 and b[:, 1].min() < .06: slip.append((np.linalg.norm((a[j] - b[j])[[0, 2]]), T[i], f))
    J = {}; ang = lambda R: np.arccos(np.clip((np.trace(R) - 1) / 2, -1, 1)); UP = {}
    for s in ('Left', 'Right'): UP.update({s + 'UpperArm': 'UpperTorso', s + 'LowerArm': s + 'UpperArm', s + 'UpperLeg': 'LowerTorso', s + 'LowerLeg': s + 'UpperLeg', s + ' Arm': 'Torso', s + ' Leg': 'Torso'})
    UP.update({'Head': 'UpperTorso' if 'UpperTorso' in P[0][m] else 'Torso'})
    for i in range(1, len(P)):
        for b, u in UP.items():
            if b in P[i][m]: J.setdefault(b, []).append((ang((P[i - 1][m][u][0].T @ P[i - 1][m][b][0]).T @ (P[i][m][u][0].T @ P[i][m][b][0])) * hz / 30, T[i]))
    pop = [(g[i][0], g[i][1], b) for b, g in J.items() for i in range(1, len(g) - 1) if g[i][0] > .35 and max(g[i - 1][0], g[i + 1][0]) < .4 * g[i][0]]
    still = most = at = 0
    for i in range(1, len(P)):
        still = still + 1 if all(np.linalg.norm(P[i][m][b][1] - P[i - 1][m][b][1]) * hz < .05 for b in P[i][m]) else 0
        if still > most: most, at = still, T[i]
    print(f'  {m + 1}: ниже снега {top(low, 2)} | стопа едет {top(slip, 4)} | щелчки {len(pop)} {top(pop)} | замер {most / hz:.2f}@{at:.2f}')
H, G, B = [], [], []
for i, f in enumerate(F):
    y = f['extra']['yeti']
    if kind[i] in ('hug', 'held'):
        q = P[i][0]; body = q.get('UpperTorso') or q['Torso']
        for s in 'LR':
            R, p = C3(y[f'Arm{s}3']); 
            pts = [p + R @ (np.array(v) * K) for v in ((0, -.9, -.6), (0, -.9, -1.6), (.5, -.9, -1.6), (-.5, -.9, -1.6))]
            H.append((min(np.linalg.norm(np.maximum(np.abs(body[0].T @ (v - body[1])) - body[2], 0)) for v in pts), T[i], s))
    feathers = [o for o in f['extra']['things'] if o[0] == 'doze_feather' and i and o[1] not in [v[1] for v in F[i - 1]['extra']['things']]]     # торчащие из снега не в счёт
    if kind[i] == 'tickle':
        for o in feathers:
            R, p, s = M(o[1]); tips = [p + R @ (np.array([0, k * s[1], z * s[2]])) for k in (.97, .9) for z in (-1, 0, 1)]; g = []
            for S in 'LR':
                Rf, pf = C3(y[f'Leg{S}3']); g += [(abs((Rf.T @ (v - pf))[1] + 1.27 * K), 0) for v in tips if np.linalg.norm((Rf.T @ (v - pf))[[0, 2]]) < 5]
            if g: G.append((min(g)[0], T[i], ''))
    for a in range(men):
        for b in range(a + 1, men):
            B += [(d, T[i], f'{a + 1}/{b + 1} {x}/{z}') for x in P[i][a] for z in P[i][b] for d in [deep(P[i][a][x], P[i][b][z])] if d > .03]
if H:
    for s in 'LR': h = [x for x in H if x[2] == s]; print(f'  лапа {s} до груди: ', ' '.join(f'{v:.1f}' for v, t, _ in h[::5]))
late = [g for g in G if g[1] > 2.2]
if late: print('  кончик пера до подошвы: худшее', top(late), '| середина', f'{np.median([g[0] for g in late]):.2f}')
if men > 1: print('  тела друг в друге', top(B, 5) or 'нет')
