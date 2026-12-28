"""Разрезы морды хранителя поперёк (sect.py id): z вдоль морды, верх и низ, ширина на трёх высотах. Мерки как в FACE: от кости головы, рост 30."""
import json, sys
import numpy as np
from face import H, HEAD
for id in sys.argv[1:]:
    d = json.load(open(f'out/models/{id}.skin.json')); names = list(d['bones']); base = np.array(d['bones'][HEAD.get(id, 'Head')]); P = []; J = []
    for g in d['meshes'].values():
        p = (np.array(g['p'], float).reshape(-1, 3) - base) * H[id]; b = np.array([names[i] for i in np.array(g['b']).reshape(-1, 4)[:, 0]]); p3 = p.reshape(-1, 3, 3); b3 = b[::3]
        P.append(p3); J.append(b3)
    P = np.concatenate(P); J = np.concatenate(J); print(id, {k: (np.round((np.array(v) - base) * H[id], 1)).tolist() for k, v in d['bones'].items() if k.startswith(('Jaw', 'Head', 'Beard', 'Brow', 'Ear', 'Crown', 'Neck', 'Mane', 'Hive', 'Chest', 'Mantle', 'Tent', 'Sail', 'Sun'))})
    use = np.array([n in (HEAD.get(id, 'Head'), 'Head', 'Jaw', 'JawA') for n in J]); T = P[use]
    # точки поверхности: густо по треугольникам
    r = np.random.default_rng(1); a = r.random((60, 2)); a[a.sum(1) > 1] = 1 - a[a.sum(1) > 1]; Q = (T[:, None, 0] + a[None, :, :1] * (T[:, None, 1] - T[:, None, 0]) + a[None, :, 1:] * (T[:, None, 2] - T[:, None, 0])).reshape(-1, 3)
    for z in np.arange(np.floor(Q[:, 2].min()), 3, 1.):
        s = Q[np.abs(Q[:, 2] - z) < .4]; m = s[np.abs(s[:, 0]) < .6]
        if len(m) < 5: continue
        top, low = m[:, 1].max(), m[:, 1].min(); w = [round(float(np.abs(s[np.abs(s[:, 1] - (low + (top - low) * k)) < .4][:, 0]).max(initial=0)), 1) for k in (.2, .5, .8)]
        print(f'  z {z:.0f}: верх {top:.1f} низ {low:.1f}, полуширина у низа/середины/верха {w}')
