"""Числа сцены посадки друга: зовёт pairnum.sh. Сетка хранителя из out/models, друг по коробкам своих частей, время сцены из пометок p в ленте."""
import json, sys
import numpy as np
W = 'yeti_king forest_leshy crystal_dimetrodon dune_ammit candy_kraken inferno_dragon toxic_hydra void_tarasque'.split()
# Чем бьёт и на чём стоит.
ARM = {'yeti_king': 'ArmL3', 'forest_leshy': 'FingersL ArmL3 ThumbL', 'crystal_dimetrodon': 'Head Jaw', 'dune_ammit': 'Head Jaw', 'candy_kraken': 'TentBR3 TentBR2', 'inferno_dragon': 'LegBL3', 'toxic_hydra': 'HeadA JawA', 'void_tarasque': 'LegFL3'}
FEET = {'yeti_king': 'LegL3 LegR3 ArmR3', 'forest_leshy': 'LegFL3 LegFR3 LegBL3 LegBR3', 'crystal_dimetrodon': 'LegFL3 LegFR3 LegBL3 LegBR3', 'dune_ammit': 'LegFL3 LegFR3 LegBL3 LegBR3', 'candy_kraken': 'TentAL2+TentAL3 TentAR2+TentAR3 TentCL2+TentCL3 TentCR2+TentCR3 TentDL2+TentDL3 TentDR2+TentDR3', 'inferno_dragon': 'LegBR3', 'toxic_hydra': 'LegFL3 LegFR3 LegBL3 LegBR3', 'void_tarasque': 'LegFR3 LegML3 LegMR3 LegBL3 LegBR3'}
F = [json.loads(l) for l in open(sys.argv[1])]; F = [f for f in F if 'ad' in f]
g = W[int(sys.argv[2]) - 1]; show = [float(x) for x in sys.argv[3].split(':')] if len(sys.argv) > 3 else None
d = json.load(open(f'out/models/{g}.skin.json')); q = lambda k, n: np.concatenate([np.array(v[k], float).reshape(-1, n) for v in d['meshes'].values()])
P, J, WT = q('p', 3), q('b', 4).astype(int), q('w', 4); _, u = np.unique(np.round(np.c_[P, J[:, :2]], 2), axis=0, return_index=True); P, J, WT = P[u], J[u], WT[u] / np.maximum(WT[u].sum(1, keepdims=True), 1e-6)
names = list(d['bones']); B = np.array([d['bones'][n] for n in names]); top = J[np.arange(len(J)), WT.argmax(1)]; own = lambda s: np.isin(top, [names.index(x) for x in s.split()])
def pose(bones, k):
    C = np.array([bones.get(n, [0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1]) for n in names]); A = C[:, 3:].reshape(-1, 3, 3)
    return sum(WT[:, j:j + 1] * (np.einsum('nij,nj->ni', A[J[:, j]], (P - B[J[:, j]]) * k) + C[J[:, j], :3]) for j in range(4))
def box(V, c, z): # расстояние от точек до коробки, внутри минус
    R = np.array(c[3:]).reshape(3, 3); D = np.abs((V - np.array(c[:3])) @ R) - np.array(z) / 2
    return np.linalg.norm(np.maximum(D, 0), axis=1) + np.minimum(D.max(1), 0)
def low(c, z): R = np.array(c[3:]).reshape(3, 3); return np.array([np.array(c[:3]) + R @ (np.array(z) / 2 * np.array(s)) for s in np.ndindex(2, 2, 2) for s in [[x * 2 - 1 for x in s]]])
gid = scale = None; sled = {}; rows = []
for f in F:
    for a in f['ad']:
        if a[1] == 's:' + g and (scale is None or a[3] > scale): gid, scale = a[0], a[3]
        if a[1].startswith('m:sled') and 'Body__Skin' in a[1]: sled[a[0]] = [a[2], a[3]]
    for m in f['mv']:
        if m[0] in sled: sled[m[0]][0] = m[1]
    if 'p' not in f: continue
    bones = next((m[1] for m in f['mv'] if m[0] == gid and isinstance(m[1], dict)), None)
    if bones is None and rows: bones = rows[-1]['bones']
    h = np.array(sorted(f['h'])); road = lambda V, h=h: V[:, 1] - np.interp(V[:, 2], h[:, 0], h[:, 1])
    H = np.array(f['o2']); hr = H[3:].reshape(3, 3); near = min(sled.values(), key=lambda s: np.linalg.norm(np.array(s[0][:3]) - H[:3])) if sled else None
    rows.append(dict(t=f['p'][0], p=f['p'], bones=bones, j={n: (c, z) for n, c, z in f['j']}, root=np.array(f['root'][:3]), road=road, home=lambda V, H=H, hr=hr: (V - H[:3]) @ hr, sled=near and [list(near[0]), near[1]], d=f['d']))
t0, land, kick, down, over = rows[-1]['p']; dt = 1 / rows[0]['d']; T = np.array([r['t'] for r in rows]); out = []
def say(k, v, ok, note=''): out.append(f"{'да ' if ok else 'НЕТ'} {k}: {v}{'  ' + note if note else ''}")
mesh = {}
def V(i):
    if i not in mesh: mesh[i] = pose(rows[i]['bones'], scale)
    return mesh[i]
def gap(i, mask=None):
    v = V(i) if mask is None else V(i)[mask]; a = np.min([box(v, c, z) for c, z in rows[i]['j'].values()], axis=0); return a.min(), v[a.argmin()]
strike = own(ARM[g]); feet = [(n, own(n.replace('+', ' '))) for n in FEET[g].split()]
# Удар
hit = [i for i in range(len(T)) if abs(T[i] - kick) < 1e-6]; i = hit[0] if hit else int(np.abs(T - kick).argmin())
a, at = gap(i, strike); say('касание: зазор ударной части до друга в миг удара, studs', f'{a:+.2f}', -.9 < a < .25, f'точка {np.round(rows[i]["home"](at), 1)}, кадров стоит {len(hit)}')
deep = [(gap(k)[0], T[k] - kick) for k in range(len(T)) if land < T[k] < down and abs(T[k] - kick) > .02]; m = min(deep); say('друг внутри хранителя вне удара', f'{min(m[0], 0):+.2f}', m[0] > -.9, f'q {m[1]:+.2f}')
# Дорога и сани
span = [k for k in range(len(T)) if land + .15 < T[k] <= over]
lo = [(rows[k]['road'](V(k)[strike]).min(), T[k] - kick) for k in span]; m = min(lo); say('ударная часть под дорогой', f'{m[0]:+.2f}', m[0] > -.35, f'q {m[1]:+.2f}')
if rows[i]['sled']:
    lo = [(box(V(k)[strike], *rows[k]['sled']).min(), T[k] - kick) for k in span]; m = min(lo); say('ударная часть до саней (коробка кузова)', f'{m[0]:+.2f}', m[0] > -.3, f'q {m[1]:+.2f}')
for n, mask in feet:
    span = [k for k in range(len(T)) if land + .25 < T[k] <= over]; y = [rows[k]['road'](V(k)[mask]) for k in span]; m = np.array([x.min() for x in y]); slip = sq = 0
    for a, b in zip(span, span[1:]):
        w = (rows[a]['road'](V(a)[mask]) < .3) & (rows[b]['road'](V(b)[mask]) < .3)
        if w.sum() > 2: slip, sq = max((slip, sq), (np.percentile(np.linalg.norm((V(b)[mask] - V(a)[mask])[w][:, [0, 2]], axis=1), 30) / dt, T[a] - kick))
    say(f'опора {n}: висит / под дорогой / едет, studs/с', f'{m.max():+.2f} / {m.min():+.2f} / {slip:.1f}', m.max() < .5 and m.min() > (-1.7 if '+' in n else -.5) and slip < 6, f'висит при q {T[span[m.argmax()]] - kick:+.2f}, едет при q {sq:+.2f}, ниже всего при q {T[span[m.argmin()]] - kick:+.2f}, выше 0,3 до q {max([T[k] - kick for k, x in zip(span, m) if x > .3], default=-9):+.2f}')
# Бег друга
run = [k for k in range(len(T)) if land + .36 < T[k] < kick - 1e-6]; stood, sl, under, air = 0, 0, 0, 0
for a, b in zip(run, run[1:]):
    for s in ('LeftFoot', 'RightFoot'):
        A, C = low(*rows[a]['j'][s]), low(*rows[b]['j'][s]); ya, yc = rows[a]['road'](A), rows[b]['road'](C); under = min(under, ya.min())
        w = (ya < .03) & (yc < .03)
        if w.sum() >= 3: sl = max(sl, np.linalg.norm((C - A)[w][:, [0, 2]], axis=1).min() / dt)
    air = max(air, 0)
ground = np.array([min(rows[k]['road'](low(*rows[k]['j'][s])).min() for s in ('LeftFoot', 'RightFoot')) for k in run]); fly = longest = 0
for y in ground: fly = fly + dt if y > .12 else 0; longest = max(longest, fly)
way = rows[run[0]]['home'](rows[run[0]]['root'][None])[0, 2] - rows[run[-1]]['home'](rows[run[-1]]['root'][None])[0, 2]
say('бег: пробежал studs / стопа едет, studs/с / под дорогой / обе в воздухе, с', f'{way:.1f} / {sl:.1f} / {under:+.2f} / {longest:.2f}', way > 4 and sl < 3.2 and under > -.15 and longest < .2)
# Полёт
fl = [k for k in range(len(T)) if kick + 1e-6 < T[k] < down - 1e-6]; X = np.array([rows[k]['root'] for k in fl]); t = T[fl]; v = np.diff(X, axis=0) / np.diff(t)[:, None]; ac = np.diff(v, axis=0) / np.diff(t)[1:, None]; tm = t[1:-1] - kick
free = tm > (.34 if g == 'dune_ammit' else .02); g0 = np.median(ac[free][:, 1]); say('полёт: тяжесть / наибольшее отклонение, studs/с2', f'{-g0:.0f} / {np.abs(ac[free][:, 1] - g0).max():.1f}', 60 < -g0 < 140 and np.abs(ac[free][:, 1] - g0).max() < 12)
R = [np.array(rows[k]['j']['UpperTorso'][0][3:]).reshape(3, 3) for k in fl]; w = np.array([np.arccos(np.clip((np.trace(a.T @ b) - 1) / 2, -1, 1)) for a, b in zip(R, R[1:])]) / np.diff(t); say('вертится, рад/с: от / до / оборотов', f'{w.min():.1f} / {w.max():.1f} / {(w * np.diff(t)).sum() / 6.283:.1f}', w.min() > 1.5 and w.max() < 26)
say('наивысшая точка над дорогой', f'{max(rows[k]["road"](rows[k]["root"][None])[0] for k in fl):.1f}', True)
# Посадка: где таз относительно саней против того, где он окажется, когда всё успокоится
if rows[i]['sled']:
    rel = lambda k: ((rows[k]['root'] - np.array(rows[k]['sled'][0][:3])) @ np.array(rows[k]['sled'][0][3:]).reshape(3, 3))
    last = [k for k in range(len(T)) if down + 1.1 < T[k] < down + 1.45]; end = np.mean([rel(k) for k in last], axis=0) if last else rel(len(T) - 1); on = [k for k in range(len(T)) if down <= T[k] < down + 1.45]; y = np.array([rel(k)[1] - end[1] for k in on]); k0 = on[0]
    say('посадка: в миг падения выше места / провал / подскок', f'{y[0]:+.2f} / {y.min():+.2f} / {y.max():+.2f}', abs(y[0]) < .35 and y.min() > -.5 and .5 < y.max() < 2.2)
    s = [rows[k]['road'](np.array(rows[k]['sled'][0][:3])[None])[0] for k in range(len(T)) if down - .3 < T[k] < down + .6]; say('сани просели', f'{s[0] - min(s):.2f}', s[0] - min(s) > .1)
# Застыл
def still(get, eps, a, b):
    run = most = 0; when = 0; prev = None
    for k in [k for k in range(len(T)) if a < T[k] < b]:
        x = get(k)
        if prev is not None: run = run + dt if np.abs(x - prev).max() / dt < eps else 0
        if run > most: most, when = run, T[k] - kick
        prev = x
    return most, when
turn = lambda k: np.concatenate([np.array(rows[k]['root'][3:] if len(rows[k]['root']) > 3 else [0]), *[np.array(c[0][3:]) for c in rows[k]['j'].values()]])
m = still(turn, .5, 0, down + 1.4); say('друг застыл, с', f'{m[0]:.2f}', m[0] <= .2, f'q {m[1]:+.2f}')
pick = np.random.default_rng(1).choice(len(P), 400); m = still(lambda k: V(k)[pick], 2.5, land, over); say('хранитель застыл, с', f'{m[0]:.2f}', m[0] <= .2, f'q {m[1]:+.2f}')
print(f'== {g}, удар на {kick:.2f} с'); print('\n'.join(out))
if show:
    for k in range(len(T)):
        if show[0] <= T[k] - kick <= show[1]: a, at = gap(k, strike); print(f'q {T[k] - kick:+.3f} зазор {a:+.2f} точка {np.round(rows[k]["home"](at), 1)} друг {np.round(rows[k]["home"](rows[k]["root"]), 1)} ударная от дороги {rows[k]["road"](V(k)[strike]).min():+.2f} перёд ударной z {rows[k]["home"](V(k)[strike])[:, 2].min():.1f}')
