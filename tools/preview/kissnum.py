"""Поцелуй рыбины: губы до щеки, губы до туловища и ног. python3 -I tools/preview/kissnum.py fish3_film_late"""
import json, sys, numpy as np
K = json.load(open('out/models/kit_lake.skin.json'))['lake_big']; F = [json.loads(l).get('p') for l in open(f'out/trailer/{sys.argv[1]}.jsonl')]; F = [f for f in F if f]
V = {k[:3]: np.array(v['p']).reshape(-1, 3) for k, v in K.items()}
def M(k): a = np.array(k[0]); return a[3:].reshape(3, 3), a[:3], np.array(k[1]) / 2
def far(P, b): R, p, s = b; q = np.abs((P - p) @ R) - s; return (np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0)).min()
near, body = [], []
for f in F:
    if not f.get('lips'): continue
    P = {k: (V[k] * np.array(v[1])) @ np.array(v[0][3:]).reshape(3, 3).T + np.array(v[0][:3]) for k, v in f['lips'].items()}; m = f['men'][0]; t = f['t'] - F[0]['t']; A_ = np.vstack(list(P.values()))
    near.append((far(P['Pou'], M(m['Head'])), t)); body += [(far(A_, M(b)), t, n) for n, b in m.items() if 'Torso' in n or 'Leg' in n or 'Foot' in n]; [body.append((far(A_, M(b)), t, n)) for n, b in m.items() if 'Arm' in n or 'Hand' in n]
print('губы до головы, меньше нуля внутри:', ' '.join(f'{d:.2f}@{t:.2f}' for d, t in near if d < .5))
w = [t for d, t in near if d < .1]
L = lambda ok: ', '.join(f'{d:.2f}@{t:.2f} {n}' for d, t, n in sorted(x for x in body if ok(x[2]))[:5])
print('до туловища и ног:', L(lambda n: 'Arm' not in n and 'Hand' not in n)); print('до рук:', L(lambda n: 'Arm' in n or 'Hand' in n))

w = [t for d, t in near if d < .1]; print(f'пока целует ({w[0]:.2f}..{w[-1]:.2f}): до туловища и ног не ближе', min((d, t, n) for d, t, n in body if w[0] <= t <= w[-1] and 'Arm' not in n and 'Hand' not in n))
