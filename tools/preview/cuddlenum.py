"""Числа сцены поглаживания по записи strip.sh (SCENE=cuddle): python3 -I tools/preview/cuddlenum.py wolf_side storm_wolf [частота].
Зазор ладони до шерсти, пока она на ней лежит, проход тел друг в друга, скольжение и высота стоп, рывки суставов, застывшие позы. Печатает худшее и секунду."""
import json, sys
import numpy as np
clip, pet = sys.argv[1:3]; F = float(sys.argv[3]) if len(sys.argv) > 3 else 30
d = json.load(open(f'out/models/{pet}.skin.json')); names = list(d['bones']); rest = np.array([d['bones'][n] for n in names], float)
P = np.concatenate([np.array(m['p'], float).reshape(-1, 3) for m in d['meshes'].values()]); B = np.concatenate([np.array(m['b'], int).reshape(-1, 4) for m in d['meshes'].values()]); W = np.concatenate([np.array(m['w'], float).reshape(-1, 4) for m in d['meshes'].values()])
W /= W.sum(1, keepdims=True); dom = B[np.arange(len(B)), W.argmax(1)]
leaf = np.array([n == 'Crown' or n.startswith('HornCloud') for n in names])[dom]; fur = leaf | np.array([n.startswith(('Mane', 'Beard')) for n in names])[dom] # листва не в счёт, шерсть и грива не в счёт для рук и ног
# Перья и шерсть считаются отдельно: в них при объятии можно до 0,45. Голова, пасть, кисти и голени твёрдые у всех.
PLUME = ('phoenix', 'nebula_quetzal', 'dune_secretary', 'magma_therizino', 'moss_shoebill', 'storm_wolf', 'sun_lion', 'frost_mammoth', 'yeti_king', 'ember_tarsier', 'moon_moth')
hard = lambda n: not (sys.argv[2] == 'ember_tarsier' and n[-1] == '2') and (n.startswith(('Head', 'Jaw', 'Eye', 'Trunk', 'Tusk')) or n[:3] in ('Leg', 'Arm') and (n[-1] in '23' or n[-1] not in '1'))
SOFT = {n for n in names if n.startswith(('Mane', 'Crown', 'Beard', 'HornCloud')) or sys.argv[2] in PLUME and not hard(n)}
R = []
for line in open(f'out/trailer/{clip}.jsonl'):
    f = json.loads(line)
    if f.get('p'): R.append(f['p'])
def mat(k): k = np.array(k, float); return k[3:].reshape(3, 3), k[:3]
def mesh(f):
    out = np.zeros_like(P)
    for j in range(4):
        w = W[:, j]; on = w > 0
        Rm = np.stack([mat(f['bones'][n])[0] for n in names]); T = np.stack([mat(f['bones'][n])[1] for n in names]); b = B[on, j]
        out[on] += w[on, None] * (np.einsum('nij,nj->ni', Rm[b], (P[on] - rest[b]) * f['scale']) + T[b])
    return out
def dist(T, p): # от точки до треугольников
    a, b, c = T[:, 0], T[:, 1], T[:, 2]; ab, ac, ap = b - a, c - a, p - a; n = np.cross(ab, ac); nn = np.maximum((n * n).sum(1), 1e-12)
    g = (np.cross(ab, ap) * n).sum(1) / nn; be = (np.cross(ap, ac) * n).sum(1) / nn; al = 1 - g - be; inn = (al >= 0) & (be >= 0) & (g >= 0)
    best = np.where(inn, np.abs((ap * n).sum(1)) / nn ** .5, 1e9)
    for u, v in ((a, b), (b, c), (c, a)):
        e = v - u; t = np.clip(((p - u) * e).sum(1) / np.maximum((e * e).sum(1), 1e-12), 0, 1); best = np.minimum(best, np.linalg.norm(u + e * t[:, None] - p, axis=1))
    return best.min() if len(best) else 9.
def angle(A, B): return np.arccos(np.clip((np.trace(A.T @ B) - 1) / 2, -1, 1))
gaps, deep, slip, hang, jump, still, thick = [], {}, [], [], [], [], []; sunk = []
SKULL = 'HeadA' if 'hydra' in sys.argv[2] else 'Head' # у гидры лицом считается средняя голова
LINK = {'UpperTorso': 'LowerTorso', 'Head': 'UpperTorso', 'LeftUpperArm': 'UpperTorso', 'RightUpperArm': 'UpperTorso', 'LeftLowerArm': 'LeftUpperArm', 'RightLowerArm': 'RightUpperArm', 'LeftHand': 'LeftLowerArm', 'RightHand': 'RightLowerArm', 'LeftUpperLeg': 'LowerTorso', 'RightUpperLeg': 'LowerTorso', 'LeftLowerLeg': 'LeftUpperLeg', 'RightLowerLeg': 'RightUpperLeg', 'LeftFoot': 'LeftLowerLeg', 'RightFoot': 'RightLowerLeg'}
par = {}
for i, n in enumerate(names): par[n] = None
src = open(f'out/models/{pet}.skin.json')
UP = {}
for n in names: # родители по именам, как в модели
    for tail in ('3', '2'):
        if n.endswith(tail): UP[n] = n[:-1] + (str(int(tail) - 1) if n[:-1] + str(int(tail) - 1) in names else '')
UP |= {n: 'Chest' for n in ('Neck',)}; 
for n in names:
    if n not in UP: UP[n] = {'Chest': 'Body', 'Head': 'Neck' if 'Neck' in names else 'Chest', 'Jaw': 'Head', 'Crest': 'Head'}.get(n, 'Head' if n.startswith('Ear') else 'Chest' if n[:4] in ('LegF', 'ArmL', 'ArmR', 'Wing') else 'Body')
if R[0].get('up'): UP = R[0]['up']
was = None; low_pet = []; landed = {}
feet = {n[:-1]: np.where(dom == names.index(n))[0] for n in names if n.startswith('Leg') and (n.endswith('3') or n.endswith('2') and n[:-1] + '3' not in names)}
for l in feet:
    if 'HornCloud' + l[3:] in names: feet[l] = np.where(np.isin(dom, [names.index(l + '3'), names.index('HornCloud' + l[3:])]))[0] # цилинь стоит на облаках
run = {'зверь': [0, 0, 0], 'игрок': [0, 0, 0]}; seen = []
for i, f in enumerate(R):
    M = mesh(f); T = M.reshape(-1, 3, 3); t = f['t']; low_pet.append((M[:, 1].min(), t, names[dom[M[:, 1].argmin()]]))
    for side, name in (('LH', 'LeftHand'), ('RH', 'RightHand')):
        on = f['on'].get(side)
        if on and on not in ('w', 'h', 'r', 'l', 's') and f['parts'].get(name): # буквы: рука на себе или в воздухе
            (Q, o), s = mat(f['parts'][name][0]), f['parts'][name][1]
            near = T[(np.abs(T - o).max(2).min(1) < 2.2)]
            pts = [Q @ np.array([x * s[0], -s[1] / 2, z * s[2]]) + o for x in (-.4, 0, .4) for z in (-.4, 0, .4)]
            gaps.append((min(dist(near, p) for p in pts), t, side, on))
            a, b, c = T[:, 0] - pts[4], T[:, 1] - pts[4], T[:, 2] - pts[4]; w0, w1, w2 = (b[:, 0] * c[:, 2] - b[:, 2] * c[:, 0]), (c[:, 0] * a[:, 2] - c[:, 2] * a[:, 0]), (a[:, 0] * b[:, 2] - a[:, 2] * b[:, 0]); d = w0 + w1 + w2 # луч вверх: нечётное число граней значит ладонь внутри
            hit = ((w0 >= 0) & (w1 >= 0) & (w2 >= 0) | (w0 <= 0) & (w1 <= 0) & (w2 <= 0)) & (abs(d) > 1e-9); sunk.append(int(((w0 * a[:, 1] + w1 * b[:, 1] + w2 * c[:, 1])[hit] / d[hit] > 0).sum()) % 2)
    for name, (k, s) in f['parts'].items():
        Q, o = mat(k); h = np.array(s) / 2
        if 'LowerArm' in name: o = o + Q[:, 1] * h[1] * .4; h = h * [1, .6, 1] # у запястья рука лежит в шерсти, это не в счёт
        q = np.abs((M - o) @ Q); ins = (q < h).all(1) & ~(leaf if name in ('Head', 'UpperTorso', 'LowerTorso') else fur)
        if ins.any(): # по каждой кости своя глубина
            v, k = (h - q[ins]).min(1), dom[ins]
            for b in np.unique(k):
                x = v[k == b].max(); thick.append((round(t, 3), x, name, names[b]))
                if x > deep.get((name, names[b] in SOFT), (0,))[0]: deep[name, names[b] in SOFT] = (x, t, names[b])
    for l, ix in feet.items():
        if f['on'].get(l):
            hang.append((abs(M[ix, 1].min()), t, l))
    for l, name in (('LF', 'LeftFoot'), ('RF', 'RightFoot')):
        if f['on'].get(l) and name in f['parts']:
            low = 9
            for name in (name, name.replace('Foot', 'LowerLeg')): # на коленях на снегу лежит голень
                (Q, o), s = mat(f['parts'][name][0]), f['parts'][name][1]
                if low > .12: low = min(low, min((Q @ np.array([x * s[0], y * s[1], z * s[2]]) + o)[1] for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)))
            hang.append((abs(low), t, l))
    for l in ('LF', 'RF', *feet): landed[l] = landed.get(l, 9) + 1 if f['on'].get(l) else 0 # первые два кадра опоры: нога ещё долетает
    if was:
        for l, ix in feet.items():
            if f['on'].get(l) and was[0]['on'].get(l) and landed.get(l, 9) > 2: lo = ix[np.argsort(M[ix, 1])[:12]]; slip.append((np.linalg.norm((M[lo] - was[1][lo])[:, [0, 2]], axis=1).mean(), t, l))
        for l, name in (('LF', 'LeftFoot'), ('RF', 'RightFoot')):
            if f['on'].get(l) and was[0]['on'].get(l) and name in f['parts'] and landed.get(l, 9) > 2:
                s = f['parts'][name][1]; a, b = [mat(g['parts'][name][0]) for g in (was[0], f)]; e = np.array([0, -s[1] / 2, -s[2] * .42]); slip.append((np.linalg.norm(((a[0] @ e + a[1]) - (b[0] @ e + b[1]))[[0, 2]]), t, l))
        most = {'зверь': 0, 'игрок': 0}
        for who, tab, links in (('игрок', 'parts', LINK), ('зверь', 'bones', UP)):
            for c, p in links.items():
                if c in f[tab] and p in f[tab]:
                    g = lambda x, n: mat(x[tab][n][0] if tab == 'parts' else x[tab][n])
                    a = g(was[0], p)[0].T @ g(was[0], c)[0]; b = g(f, p)[0].T @ g(f, c)[0]; v = angle(a, b); jump.append((v, t, c)); most[who] = max(most[who], v)
            r = 'LowerTorso' if who == 'игрок' else names[0]
            a, b = [mat(x[tab][r][0] if tab == 'parts' else x[tab][r]) for x in (was[0], f)] if r in f[tab] else (None, None)
            if a: most[who] = max(most[who], angle(a[0], b[0]), np.linalg.norm(a[1] - b[1]) / 3)
            c = run[who]; c[0] = c[0] + 1 if most[who] < .12 / F else 0
            if c[0] > c[1]: c[1], c[2] = c[0], t
    if f.get('cam') and 'Head' in f['parts'] and SKULL in f['bones']: # видно ли лицо: смотрит в камеру, в кадре, ничем не закрыто
        C, c0 = mat(f['cam']); fov = np.tan(np.radians(f['fov'] / 2)); both = {}
        for who, tab in (('игрок', 'parts'), ('зверь', 'bones')):
            Q, o = mat(f[tab]['Head'][0] if tab == 'parts' else f[tab][SKULL])
            if who == 'зверь': ix = np.where(dom == names.index(SKULL))[0]; o = M[ix].mean(0); p = o + 0
            else: p = o - Q[:, 2] * .55
            v = c0 - p; far = np.linalg.norm(v); v = v / far; q = C.T @ (p - c0); ok = -Q[:, 2] @ v > (.12 if who == 'зверь' else .2) and q[2] < 0 and abs(q[1]) < -q[2] * fov * .95 and abs(q[0]) < -q[2] * fov * 1.7
            if ok and who == 'игрок':
                w = M - p; k = w @ v; ok = not ((k > .3) & (np.linalg.norm(w - k[:, None] * v, axis=1) < .3)).any()
                for side in ('Left', 'Right'):
                    for part in ('UpperArm', 'LowerArm', 'Hand'):
                        if side + part in f['parts']:
                            (B1, b0), s = mat(f['parts'][side + part][0]), f['parts'][side + part][1]; a = B1.T @ (p - b0); d = B1.T @ v; d = np.where(abs(d) < 1e-9, 1e-9, d); h = np.array(s) / 2; lo, hi = np.minimum((-h - a) / d, (h - a) / d).max(), np.maximum((-h - a) / d, (h - a) / d).min(); ok = ok and not (hi > max(lo, 0))
            both[who] = ok
        seen.append((t, both['игрок'], both['зверь']))
    was = (f, M)
def top(rows, n=5, skip=.3):
    out = []
    for r in sorted(rows, key=lambda r: -r[0]):
        if all(r[2] != o[2] or abs(r[1] - o[1]) > skip for o in out): out.append(r)
        if len(out) == n: break
    return ', '.join(f'{r[0]:.2f} {r[2]} {r[1]:.2f}с' + (f' ({r[3]})' if len(r) > 3 else '') for r in out)
print(f'{clip}: {len(R)} кадров, {F:.0f} в секунду')
print('ладонь на шерсти', len(gaps), 'раз; зазор хуже всего:', top(gaps), '| средний', round(float(np.mean([g[0] for g in gaps])), 3) if gaps else '-')
far = []
for lim in (.08, .2): # сколько подряд ладонь не на месте
    best = (0, 0, '')
    for side in ('LH', 'RH'):
        start = last = None
        for (g, t, sd, on), k in zip(gaps, sunk):
            if sd != side: continue
            if g > lim: start = t if start is None or t - last > 1.6 / F else start; last = t; best = max(best, (t - start + 1 / F, t, side + ' ' + on + (' внутри' if k else ' над')))
            else: start = None
    far.append(f'дальше {lim}: {sum(g[0] > lim for g in gaps) / F:.2f} с, подряд {best[0]:.2f} до {best[1]:.2f}с {best[2]}')
print('ладонь мимо шерсти,', '; '.join(far))
print('стопы, скольжение за кадр:', top(slip, 4)); print('стопы, выше или ниже снега:', top(hang, 6))
for title, soft, lim in (('глубже 0,2, секунд:', False, .2), ('в мягком глубже 0,45, секунд:', True, .45)):
    past = [x for x in thick if (x[3] in SOFT) == soft and x[1] > lim]; bad = sorted({x[0] for x in past}); runs = []
    for a in bad:
        if runs and a - runs[-1][1] < .12: runs[-1][1] = a
        else: runs.append([a, a])
    print(title, f'{len(bad) / F:.2f} подряд {max([b - a for a, b in runs], default=0):.2f}', ', '.join(f'{a:.1f}-{b:.1f} ' + '+'.join(sorted({x[2].replace("Left", "Л").replace("Right", "П") + ":" + x[3] for x in past if a <= x[0] <= b})) for a, b in runs if b - a > .09))
for title, soft in (('внутрь зверя:', False), ('внутрь перьев и шерсти:', True)):
    print(title, ', '.join(f'{k[0]} {v[0]:.2f} на {v[1]:.2f}с в {v[2]}' for k, v in sorted(deep.items(), key=lambda x: -x[1][0]) if k[1] == soft) or 'нет')
def longest(k):
    best = start = last = None
    for r in seen:
        if k(r): start = r[0] if start is None else start; best = max(best or (0, 0), (r[0] - start, start)); last = r[0]
        elif start is not None and r[0] - last > .12: start = None
    return f'{best[0]:.2f} с {best[1]:.2f}с' if best else 'нет'
if seen: print('лица, подряд секунд: оба', longest(lambda r: r[1] and r[2]), '| игрок', longest(lambda r: r[1]), '| зверь', longest(lambda r: r[2]))
print('рывки сустава, рад за кадр:', top(jump, 14, .25)); print('застыл дольше всего:', {k: (round(v[1] / F, 2), round(v[2], 2)) for k, v in run.items()})
print('ниже снега:', top([(-a, b, c) for a, b, c in low_pet], 8, .4))
