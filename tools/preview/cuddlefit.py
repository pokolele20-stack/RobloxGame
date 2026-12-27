"""Разводит тела в сцене поглаживания: по записи (cuddle, strip.sh) считает, на сколько игроку подвинуться и куда увести локти, чтобы не проходить сквозь зверя.
python3 -I tools/preview/cuddlefit.py wolf_film storm_wolf Wolf 1. Добавляет поправку к той, с какой снята запись, и пишет в src/client/cuddles/Fit.luau: { секунда, x, y, z, локоть левый, правый }.
Ладони остаются, где были: сдвигается тело, а локоть обходит руку по кругу. Если игрок тянулся за ладонью всем телом, он встаёт ближе."""
import json, re, sys
import numpy as np
clip, pet, name, n = sys.argv[1:5]; n = int(n)
RIDE = {('Tarsier', 1): [(4.3, 20)], ('Tarsier', 3): [(1.15, 5.1)]}
PATH = 'src/client/cuddles/Fit.luau'; NORM = .1
d = json.load(open(f'out/models/{pet}.skin.json')); names = list(d['bones']); rest = np.array([d['bones'][k] for k in names], float)
cat = lambda k, t, w: np.concatenate([np.array(m[k], t).reshape(-1, w) for m in d['meshes'].values()])
P, B, W = cat('p', float, 3), cat('b', int, 4), cat('w', float, 4); W /= W.sum(1, keepdims=True)
_, one = np.unique(P.round(3), axis=0, return_index=True); P, B, W = P[one], B[one], W[one]
keep = np.array([n != 'Crown' and not n.startswith('HornCloud') for n in names])[B[np.arange(len(B)), W.argmax(1)]]; P, B, W = P[keep], B[keep], W[keep] # листва мягкая
R = [f['p'] for f in map(json.loads, open(f'out/trailer/{clip}.jsonl')) if f.get('p')]
def mat(k): k = np.array(k, float); return k[3:].reshape(3, 3), k[:3]
def mesh(f):
    A = [mat(f['bones'][k]) for k in names]; Q = np.stack([a[0] for a in A]); T = np.stack([a[1] for a in A])
    return sum(W[:, j, None] * (np.einsum('nij,nj->ni', Q[B[:, j]], (P - rest[B[:, j]]) * f['scale']) + T[B[:, j]]) for j in range(4))
def depth(V, Q, o, h, D): # V вершины, брусок Q o h, сдвинутый на каждую строку D
    if not len(V): return np.zeros(len(D))
    q = np.abs((V - o) @ Q - (D @ Q)[:, None]); return np.maximum(np.where((q < h).all(2), (h - q).min(2), 0).max(1), 0)
unit = lambda v: v / max(np.linalg.norm(v), 1e-9)
def turn(v, a, x): return v * np.cos(x) + np.cross(a, v) * np.sin(x) + a * (a @ v) * (1 - np.cos(x))
def path(cost, step): # самый дешёвый непрерывный путь: cost[кадр, выбор], step[выбор, выбор]
    best, back = cost[0], []
    for c in cost[1:]:
        k = best[:, None] + step; i = k.argmin(0); back.append(i); best = k[i, np.arange(len(i))] + c
    out = [int(best.argmin())]
    for i in reversed(back): out.append(int(i[out[-1]]))
    return out[::-1]
FLAT = np.array([[0, 0, 0]] + [[r * np.sin(a), 0, r * np.cos(a)] for r in (.08, .16, .25, .36, .5, .7, .95) for a in np.arange(0, 2 * np.pi, np.pi / 6)])
UP = np.concatenate([FLAT, FLAT + [0, .3, 0], FLAT * .8 + [0, .7, 0]])
BODY = ('UpperTorso', 'LowerTorso', 'Head', 'LeftUpperLeg', 'RightUpperLeg', 'LeftLowerLeg', 'RightLowerLeg', 'LeftUpperArm', 'RightUpperArm'); SW = np.arange(-2.25, 2.26, .15)
fly = [not (f['on'].get('LF') or f['on'].get('RF')) for f in R]; M = [mesh(f) for f in R]; t = np.array([f['t'] for f in R])
def near(V, o, r): return V[np.abs(V - o).max(1) < r]
def smooth(x, k=.09):
    g = np.exp(-((t[:, None] - t[None]) / k) ** 2 / 2); g /= g.sum(1, keepdims=True); return g @ x
lift = any(fly); CH = UP if lift else FLAT; jump = np.linalg.norm(CH[:, None] - CH[None], axis=2); move = np.zeros((len(R), 3))
for turn_no in range(3): # сглаживание съедает короткие толчки: остаток добирается ещё двумя проходами
    cost = []
    for f, V, up, m in zip(R, M, fly, move):
        c = np.linalg.norm(CH + m, axis=1) * .35; o = mat(f['parts']['UpperTorso'][0])[1] + m; V = near(V, o, 5)
        for p in BODY:
            if p in f['parts']: (Q, o), s = mat(f['parts'][p][0]), f['parts'][p][1]; o = o + m; c = c + (30 if 'Arm' in p else 60) * np.maximum(depth(near(V, o, 1.9), Q, o, np.array(s) / 2, CH) - NORM, 0)
        if lift and not up: c = c + 60 * np.abs(CH[:, 1] + m[1])
        for side in ('Left', 'Right'): # рука должна доставать
            if f['on'].get(side[0] + 'H'):
                (Q, o), h = mat(f['parts'][side + 'UpperArm'][0]), f['parts'][side + 'UpperArm'][1]; (Q2, o2), h2 = mat(f['parts'][side + 'LowerArm'][0]), f['parts'][side + 'LowerArm'][1]
                c = c + 14 * np.maximum(np.linalg.norm(o + m + Q[:, 1] * h[1] * .36 + CH - o2 + Q2[:, 1] * h2[1] * .36, axis=1) - 1.6, 0)
        cost.append(c)
    add = CH[path(np.array(cost), 12 * jump ** 2 + .05 * jump)]
    if np.abs(add).max() < .05: break
    move = smooth(move + add)
for a, b in RIDE.get((name, n), []): move *= 1 - np.clip(np.minimum(t - a, b - t) / .12 + 1, 0, 1)[:, None] # зверь верхом на игроке: подвинешь одного, едут оба
arms = []

for side in ('Left', 'Right'):
    cost = []
    for i, (f, V) in enumerate(zip(R, M)):
        U, L, H = [mat(f['parts'][side + k][0]) for k in ('UpperArm', 'LowerArm', 'Hand')]; su, sl = [np.array(f['parts'][side + k][1]) for k in ('UpperArm', 'LowerArm')]
        S, E = U[1] + U[0][:, 1] * su[1] * .36, (U[1] - U[0][:, 1] * su[1] * .32 + L[1] + L[0][:, 1] * sl[1] * .34) / 2; Wr = L[1] - L[0][:, 1] * sl[1] * .36
        on = f['on'].get(side[0] + 'H'); S = S + move[i]; Wr = Wr if on else Wr + move[i]; E = E + move[i]; a = unit(Wr - S); l1, l2 = .8, .8; far = min(np.linalg.norm(Wr - S), 1.59); k = far / 2; r = (max(.64 - k * k, 0)) ** .5
        b = unit((E - S) - a * ((E - S) @ a)); V2 = near(V, (S + Wr) / 2, 1.9); c = []
        for x in SW:
            e = S + a * k + turn(b, a, x) * r; v = 0
            for A, C, h in ((S, e, su / 2), (e, Wr + (e - Wr) * .4, sl / 2 * [1, .6, 1])): # у запястья рука лежит в шерсти
                y = unit(A - C); xx = unit(np.cross(y, turn(b, a, x)) + 1e-6); v = max(v, depth(V2, np.stack([xx, y, np.cross(xx, y)], 1), (A + C) / 2 + y * 0, h, np.zeros((1, 3)))[0])
            c.append(60 * max(v - NORM, 0) + .12 * abs(x))
        cost.append(c)
    arms.append(smooth(SW[path(np.array(cost), 14 * (SW[:, None] - SW[None]) ** 2 + .05 * np.abs(SW[:, None] - SW[None]))]))
F = np.column_stack([t, move, *arms])
text = open(PATH).read(); fits = {}
for key, body in re.findall(r'^\t(\w+) = \{(.*?)^\t\},$', text, re.S | re.M): fits[key] = [[[float(x) for x in row.split(',')] for row in re.findall(r'\{ ([-\d., ]+) \}', line)] for line in body.strip().split('\n')]
old = fits.setdefault(name, [[], [], []])
while len(old) < 3: old.append([])
if R[0].get('fit'):
    lean = np.array([f.get('lean') or [0, 0, 0] for f in R], float); lean[:, 1] = 0; far = np.linalg.norm(lean, axis=1, keepdims=True)
    F[:, 1:4] += smooth(lean * np.maximum(1 - .3 / np.maximum(far, .01), 0), .15); F[:, 1:] += np.array([f['fit'] for f in R], float)
F[:, 4:] = np.clip(F[:, 4:], -2.4, 2.4); F[:, 2] *= smooth(np.array(fly, float), .06) # стоит на снегу: вверх не поднимать
def thin(a, b): # прямые между ключами, пока не дальше 0,02
    if b - a < 2: return []
    u = (F[a:b + 1, 0] - F[a, 0]) / max(F[b, 0] - F[a, 0], 1e-9); e = np.abs(F[a:b + 1, 1:] - F[a, 1:] - u[:, None] * (F[b, 1:] - F[a, 1:])) / [1, 1, 1, 2, 2]; i = int(e.max(1).argmax())
    return [] if e.max() < .025 else thin(a, a + i) + [a + i] + thin(a + i, b)
F = F[np.r_[True, np.diff(F[:, 0]) > 1e-4]]; rows = F[[0] + thin(0, len(F) - 1) + [len(F) - 1]]
num = lambda x: ('%.2f' % x).rstrip('0').rstrip('.').replace('-0', '-0') if abs(x) > .004 else '0'
old[n - 1] = [] if np.abs(rows[:, 1:]).max() < .03 else [[float(num(x)) for x in r] for r in rows]
out = '--!strict\n-- Поправки, чтобы тела не проходили друг в друга: { секунда, игрок x, y, z, локоть левый, правый }. Пишет tools/preview/cuddlefit.py, руками не править.\nlocal FIT: { [string]: { { { number } } } } = {\n'
for k in sorted(fits): out += f'\t{k} = {{\n' + ''.join('\t\t{ ' + ', '.join('{ ' + ', '.join(num(x) for x in r) + ' }' for r in w) + (' },\n' if w else '},\n') for w in fits[k]) + '\t},\n'
open(PATH, 'w').write((out + '}\nreturn FIT\n').replace('{ },', '{},'))
print(f'{name} {n}: ключей {len(old[n - 1])}, сдвиг до {np.linalg.norm(move, axis=1).max():.2f} на {t[np.linalg.norm(move, axis=1).argmax()]:.2f}с, локти до {np.abs(arms[0]).max():.2f} {np.abs(arms[1]).max():.2f}')
