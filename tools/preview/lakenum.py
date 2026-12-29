"""Замеры озера по записи сцены lake: python3 -I tools/preview/lakenum.py ring2_side [гц]. Тело ниже льда, стопы, рывки суставов, статуи, руки в хороводе, тела друг в друге."""
import json, sys, numpy as np
n = sys.argv[1]; hz = float(sys.argv[2]) if len(sys.argv) > 2 else 30; ICE = .5
F = [json.loads(l) for l in open(f'out/trailer/{n}.jsonl')]; F = [f['p'] for f in F if f.get('p')]
def M(k): a = np.array(k[0]); return a[3:].reshape(3, 3), a[:3], np.array(k[1]) / 2
C = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)])
def low(b): R, p, s = b; return (p + (C * s) @ R.T)[:, 1].min()
def deep(a, b):
    """Насколько коробки зашли друг в друга: наименьший сдвиг по осям обеих."""
    Ra, pa, sa = a; Rb, pb, sb = b; best = 9
    ax = [Ra[:, i] for i in range(3)] + [Rb[:, i] for i in range(3)] + [np.cross(Ra[:, i], Rb[:, j]) for i in range(3) for j in range(3)]
    for x in ax:
        l = np.linalg.norm(x)
        if l < 1e-4: continue
        x = x / l; best = min(best, np.abs(Ra.T @ x) @ sa + np.abs(Rb.T @ x) @ sb - abs((pb - pa) @ x))
        if best <= 0: return 0
    return best
men = len(F[0]['men']); t0 = F[0]['t']; T = [f['t'] - t0 for f in F]; kinds = [f.get('kind', '') for f in F]
UP = {'UpperTorso': 'LowerTorso', 'Head': 'UpperTorso', 'LowerTorso': None, 'Torso': None}
for s in ('Left', 'Right'): UP.update({s + 'UpperArm': 'UpperTorso', s + 'LowerArm': s + 'UpperArm', s + 'Hand': s + 'LowerArm', s + 'UpperLeg': 'LowerTorso', s + 'LowerLeg': s + 'UpperLeg', s + 'Foot': s + 'LowerLeg', s + ' Arm': 'Torso', s + ' Leg': 'Torso'})
ang = lambda R: np.arccos(np.clip((np.trace(R) - 1) / 2, -1, 1))
top = lambda L, k=4: ', '.join(f'{v:.2f}@{t:.2f}' + (f' {w}' if w else '') for v, t, w in sorted(L, key=lambda x: -x[0])[:k])
for m in range(men):
    P = [{k: M(v) for k, v in f['men'][m].items() if k != 'HumanoidRootPart'} for f in F]
    print(f'--- {m + 1}: ниже льда', top([(max(0, ICE - min((low(b), 0)[0] for b in p.values())), t, min(p, key=lambda k: low(p[k]))) for p, t in zip(P, T)], 3))
    J = {}
    for i in range(1, len(P)):
        for b, u in UP.items():
            if b in P[i]:
                a, c = (P[i - 1][u][0].T @ P[i - 1][b][0], P[i][u][0].T @ P[i][b][0]) if u and u in P[i] else (P[i - 1][b][0], P[i][b][0]); J.setdefault(b, []).append((ang(a.T @ c) * hz / 30, T[i]))
    pop = [(g[i][0], g[i][1], b) for b, g in J.items() for i in range(1, len(g) - 1) if g[i][0] > .35 and max(g[i - 1][0], g[i + 1][0]) < .4 * g[i][0]]
    print('    щелчки', len(pop), top(pop), '| быстрее всего', top([(max(g)[0], max(g)[1], b) for b, g in J.items()], 4))
    jump = [(np.linalg.norm(P[i][b][1] - P[i - 1][b][1] - (P[i - 1][b][1] - P[i - 2][b][1])), T[i], b) for i in range(2, len(P)) for b in P[i] if 'Torso' in b]
    print('    рывок тела (скачок скорости, шт за кадр)', top(jump, 4))
    still = most = 0; at = 0
    for i in range(1, len(P)):
        still = still + 1 if all(np.linalg.norm(P[i][b][1] - P[i - 1][b][1]) * hz < .05 for b in P[i]) else 0
        if still > most: most, at = still, T[i]
    print(f'    замер {most / hz:.2f} с @{at:.2f}')
if men > 1:
    A = [{k: M(v) for k, v in f['men'][0].items() if k != 'HumanoidRootPart'} for f in F]; D = []; H = []
    for i, f in enumerate(F):
        for m in range(1, men):
            Q = {k: M(v) for k, v in f['men'][m].items() if k != 'HumanoidRootPart'}
            D += [(d, T[i], a + '/' + b) for a in A[i] for b in Q if 'Hand' not in a and 'Hand' not in b for d in [deep(A[i][a], Q[b])] if d > .02]
        if kinds[i].startswith('ring'):
            n_ = men; g = []
            B = [{k: M(v) for k, v in q.items()} for q in f['men']]
            def hand(b, s): return b[s + 'Hand' if s + 'Hand' in b else s + ' Arm']
            def gap(a, b):
                P_ = [(a[0] @ (a[2] * np.array([x, y, z])) + a[1]) for x in np.linspace(-1, 1, 7) for y in np.linspace(-1, 1, 5) for z in np.linspace(-1, 1, 7)]
                return min(np.linalg.norm(np.maximum(np.abs(b[0].T @ (q - b[1])) - b[2], 0)) for q in P_)
            for k in range(n_): g.append(gap(hand(B[k], 'Left'), hand(B[(k + 1) % n_], 'Right')))
            H.append((max(g), T[i], ''))
    print('тела друг в друге', top(D, 6)); 
    if H: late = [h for h in H if h[1] > H[0][1] + .8]; print('зазор между кистями: худшее', top(late, 3), '| середина', f'{np.median([h[0] for h in late]):.2f}')
