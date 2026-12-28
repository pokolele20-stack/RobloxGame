"""Скольжение лап на бегу: python3 -I tools/preview/guest/slip.py WolfBall_bare storm_wolf 1.88 2.42
Опора: низ лапы у снега или в нём, первый и последний кадр опоры не в счёт (лапа ещё садится или уже толкается)."""
import json, sys
import numpy as np
clip, pet, a, b = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4])
d = json.load(open(f'out/models/{pet}.skin.json')); N = list(d['bones'])
P, B, W = [np.concatenate([np.array(m[k], float).reshape(-1, n) for m in d['meshes'].values()]) for k, n in (('p', 3), ('b', 4), ('w', 4))]
dom = B[np.arange(len(B)), W.argmax(1)].astype(int); was = {}; rows = {}; go = []; T = []
for l in open(f'out/trailer/{clip}.jsonl'):
    f = json.loads(l).get('p')
    if not f or not a <= f['t'] <= b: continue
    o = np.array(f['bones'][N[0]][:3]); T.append(f['t'])
    if 'o' in was: go.append(np.linalg.norm((o - was['o'])[[0, 2]]))
    was['o'] = o
    for n in N:
        if n.startswith('Leg') and n.endswith('3'):
            k = np.array(f['bones'][n], float); M = (P[dom == N.index(n)] - np.array(d['bones'][n])) * f['scale'] @ k[3:].reshape(3, 3).T + k[:3]; low = M[:, 1].argsort()[:12]
            rows.setdefault(n, []).append((M[low, 1].mean(), np.linalg.norm((M[was[n][1]] - was[n][0][was[n][1]])[:, [0, 2]].mean(0)) if n in was else 0)); was[n] = (M, low)
out = []
for n, r in rows.items():
    i = 0
    while i < len(r):
        j = i
        while j < len(r) and r[j][0] < .1: j += 1
        out += [(r[k][1], T[k], n) for k in range(i + 2, j - 2)]; i = j + 1
v = [x[0] for x in out]
print(f'{clip} {a}-{b}: тело за кадр {np.mean(go):.2f}, стоящая лапа среднее {np.mean(v):.2f}, худшее', *[f'{x[0]:.2f} {x[2]} {x[1]:.2f}с' for x in sorted(out)[::-1][:3]], f'| кадров опоры {len(v)}' if v else 'опор нет') if v else print('опор нет')
