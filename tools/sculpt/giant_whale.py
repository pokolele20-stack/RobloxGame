"""Звёздный кит, великан космоса. Проплывает брюхом над дорогой, встаёт столбом у обочины, поджимает хвост и шлёпает им по половине дороги.
Силуэт: сидячий кит. Круглая голова наверху, ласты-крылья длиной в треть тела врозь, хвост загнут вперёд и кончается широкой лопастью.
Варианты были: вниз головой с хвостом в небе (так шлёпают настоящие горбачи, но лица не видно), боком над дорогой (закрывает удар собственным телом), сидя столбом (взят: лицо сверху, лопасть под ним, видно и кто бьёт, и куда).
Не похож на левиафана: тот тёмный, шестикрылый, четырёхглазый, с планетой; этот светлый, добрый, с двумя глазами, складчатым горлом и созвездием на боку.
Главное: 1) складки горла и живота светятся золотом, горло раздувается мешком; 2) ласты горбача с бугристым краем; 3) созвездие на спине и звёзды-наросты на лбу и подбородке.
Кости сверх обычных: Pouch горло, BellyC живот, FinL1..3 ласты, Tail1..4 хвост, FlukeL1..2 лопасти, WaveL звёздная пыль от удара (стоит отдельно).
Поза лепки: плывёт прямо, носом в -Y, брюхом вниз."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
Z = 6.2; EYE = A(2.3, -8.95, 6.75); ER = 1.06
FIN = [A(2.9, -3.7, 5.2), A(6.2, -2.7, 4.3), A(9.3, -.6, 4.2), A(12.2, 2.3, 5.0)]; FLU = [A(.35, 12.4, 6.95), A(2.6, 13.4, 7.05), A(5.3, 15.6, 7.3)]
m = Model('giant_whale', dict(Main='#35bfd0', Light='#93f2e4', Deep='#1f7fb4', Night='#2b4aa0', Belly='#e6d6ff', FinD='#7fdcec', GlowFold='#ffbe5c', White='#ffffff', Dark='#1a1244', Iris='#e85fb8', Mouth='#8c2a78', Tongue='#ff7fae', Lip='#17639a', Dust='#e9b8ff', DustD='#a97bf0', Glow='#ffffff', GlowStar='#ffe066'), {
 'Body': (None, (0, .6, Z), (0, -1.6, Z)), 'Chest': ('Body', (0, -2.2, Z), (0, -4.6, Z)), 'Head': ('Chest', (0, -5.2, Z), (0, -10, Z)), 'Jaw': ('Head', (0, -4.9, 4.9), (0, -10, 4.7)), 'Pouch': ('Chest', (0, -5.4, 3.6), (0, -6.4, 2.4)), 'BellyC': ('Body', (0, -.6, 3.8), (0, -1.0, 2.6)),
 'Tail1': ('Body', (0, 2.6, Z), (0, 4.8, Z)), 'Tail2': ('Tail1', (0, 5.2, 6.4), (0, 7.4, 6.6)), 'Tail3': ('Tail2', (0, 7.8, 6.6), (0, 9.8, 6.8)), 'Tail4': ('Tail3', (0, 10.2, 6.8), (0, 12.2, 6.95)),
 'FlukeL1': ('Tail4', tuple(FLU[0]), tuple(FLU[1])), 'FlukeL2': ('FlukeL1', tuple(FLU[1]), tuple(FLU[2])), 'FinL1': ('Chest', tuple(FIN[0]), tuple(FIN[1])), 'FinL2': ('FinL1', tuple(FIN[1]), tuple(FIN[2])), 'FinL3': ('FinL2', tuple(FIN[2]), tuple(FIN[3])),
 'EyeL': ('Head', tuple(EYE), tuple(EYE + A(.3, -.4, 0))), 'LidL': ('Head', tuple(EYE), tuple(EYE + A(.3, -.4, 0))), 'BrowL': ('Head', (2.0, -9.3, 8.3), (3.0, -8.9, 8.3)), 'WaveL': (None, (0, 13.5, 0), (0, 13.5, 1))}, gait='fly')
m.flat = .004
one = lambda n: {n: 1.0}
def ballm(c, r, col, bn, group, n=(6, 10), rot=(0, 0, 0), cut=None, mirror=True):
    R = rotm(*rot); r = A(*(r if hasattr(r, '__len__') else (r, r, r))); G = []
    for i in range(n[0] + 1):
        a = math.pi * i / n[0] * (cut or 1); y, k = -math.cos(a), math.sin(a)
        G.append([A(*c) + (A(0, y, 0) * r) @ R.T] if k < 1e-6 else [A(*c) + (A(k * math.cos(2 * math.pi * j / n[1]), y, k * math.sin(2 * math.pi * j / n[1])) * r) @ R.T for j in range(n[1])])
    m.loft(G, [col] if isinstance(col, str) else col, [one(bn)] * len(G), group, mirror=mirror)
# ---------- туша ----------
b = Body()
b.ball('Head', (0, -7.3, 6.75), (3.25, 3.3, 2.25), k=.6).ball('Head', (0, -8.6, 6.3), (2.75, 2.3, 1.5), k=.8)
b.ball('Chest', (0, -4.0, 6.0), (3.75, 3.4, 3.05), k=1.0).ball('Pouch', (0, -4.6, 4.5), (2.9, 2.9, 1.9), k=.8).ball('FinL1', (2.9, -3.7, 5.3), (1.1, 1.5, .85), k=.8)
b.ball('Body', (0, .1, 6.0), (3.5, 3.7, 2.95), k=1.1).ball('BellyC', (0, -1.0, 4.7), (2.9, 3.2, 1.9), k=.9).ball('Tail1', (0, 3.9, 6.2), (2.65, 3.1, 2.35), k=1.0)
b.limb('Tail2', (0, 5.6, 6.35), (0, 7.8, 6.6), 1.9, 1.4, .9).limb('Tail3', (0, 7.8, 6.6), (0, 10.2, 6.8), 1.36, .92, .6).limb('Tail4', (0, 10.2, 6.8), (0, 12.6, 6.98), .9, .6, .5)
b.carve((0, -9.2, 4.55), (3.3, 3.5, .86), rot=(-3, 0, 0), k=.12)
V, F = b.mesh((0, -11.4, 1.5), (4.6, 13.6, 9.8), .16, 2300); V, F = b.tidy(V, F); m.body(V, F, b.weights(V, .75), 'Main')
def hit(o, d, far=14, body=b):
    o, d = A(*o), unit(A(*d)); T = np.linspace(0, far, 320); h = body.field(o + d * T[:, None]); j = np.argmax(h < 0)
    if not (h < 0).any(): return None, None
    p = o + d * T[j]; e = np.eye(3) * .08; q = np.concatenate([p + e, p - e]); f = body.field(q); return p, unit(f[:3] - f[3:])
wt = lambda p: b.weights(p[None], .75)[0]
# светлое брюхо волной по боку, тёмная спина пятнами
m.under('Belly', [(-11, 5.6), (-8.6, 5.3), (-6.6, 5.0), (-5.2, 5.7), (-3.6, 5.2), (-1.8, 5.75), (.2, 5.1), (1.8, 5.6), (3.6, 5.0), (5.4, 5.7), (7.2, 5.6), (9, 6.1)], (-.35, 5))
m.poly('Deep', [(-.35, -3.4), (.9, -3.8), (1.8, -2.4), (1.9, -.2), (1.3, 1.4), (-.35, 2.0)], 'top', near=6.5); m.poly('Deep', [(-.35, 2.6), (1.0, 2.8), (1.2, 4.6), (.7, 6.4), (-.35, 7.2)], 'top', near=6.5)
for y, z, s in ((-1.6, 6.9, .6), (1.6, 7.0, .7), (3.6, 6.6, .5), (5.6, 6.7, .5), (-3.6, 7.5, .5)): m.poly('Deep', [(y - s, z), (y - s * .3, z + s * .6), (y + s * .7, z + s * .45), (y + s, z - s * .2), (y + s * .1, z - s * .55)], 'side', near=1.2, only=('Main',))
m.poly('Night', [(-.35, -10.6), (.5, -10.5), (.75, -9.2), (.45, -8.0), (-.35, -7.6)], 'top', near=6.6)       # тёмная полоса ото лба к дыхалу
# ---------- челюсть: светлый ковш шире верхней губы ----------
j = Body(); j.ball('Jaw', (0, -7.5, 4.75), (3.32, 3.75, 1.75), rot=(-3, 0, 0)).ball('Pouch', (0, -5.6, 4.1), (2.7, 2.2, 1.6), k=.8).slab((0, -7, 5.34), (0, .06, 1), .1)
V, F = j.mesh((0, -11.8, 1.4), (4, -2.6, 5.9), .16, 620); V, F = j.tidy(V, F, low=.2); JV = j.weights(V, .8)
lift = lambda p: 1.0 * (abs(p[0]) / 3.3) ** 2.4 * max(0, min(1, (p[2] - 3.7) / 1.5)) * max(0, min(1, (-p[1] - 4.2) / 1.5))      # уголки рта вверх: улыбка
m.body(V, F, JV, 'Belly', 'jaw'); JW = lambda p: j.weights(p[None], .8)[0]
m.paint('Lip', [((0, -7, 4.72), (0, -.05, -1))], 'jaw')
for t in m.t:
    if t[3] == 'jaw': t[1] = np.array([p + A(0, 0, lift(p)) for p in t[1]])
ballm((0, -7.7, 5.2), (2.6, 2.7, .3), 'Mouth', 'Head', 'mouth', (6, 12), (-3, 0, 0), mirror=False); ballm((0, -7.6, 5.3), (1.5, 2.1, .26), 'Tongue', 'Jaw', 'mouth', (5, 8), (-4, 0, 0), mirror=False)
# складки: светящиеся рёбра от подбородка до живота, лежат на теле
def ridge(x, ys, body, W, col, w=.2):
    R = []; Q = []
    for i, y in enumerate(ys):
        p, n = hit((x * (1 - .12 * max(0, -y - 6.5) / 3), y, -3), (0, 0, 1), 12, body)
        if p is None: continue
        R.append((p, n)); Q.append(W(p))
    G = []
    for i, (p, n) in enumerate(R):
        k = w * math.sin(math.pi * (i + .45) / (len(R) - .1)) ** .5; s = A(1, 0, 0); G.append([p - s * k - n * .1, p + n * .2 * k / w + s * 0, p + s * k - n * .1])
    m.loft(G, [col], Q, 'round_fold', mirror=abs(x) > .01)
for x in (0, .8, 1.6, 2.35): ridge(x, np.linspace(-10.3 + .3 * x, -4.6, 6), j, JW, 'GlowFold')
for x in (0, .8, 1.6, 2.3): ridge(x, np.linspace(-4.5, 1.6 - .5 * x, 6), b, wt, 'GlowFold')
# ---------- глаза ----------
D = unit(A(.36, -1, -.02)); X = unit(np.cross(A(0, 0, 1), D)); U = np.cross(D, X)
ballm(EYE, ER, 'White', 'Head', 'eye', (6, 11), (0, 0, 22))
def disc(k, a0, x=0, z=0, n=10):       # плоский кружок на шаре глаза, x и z сдвигают его вбок и вверх
    d = unit(D + X * x + U * z); r = unit(np.cross(A(0, 0, 1), d)); u = np.cross(d, r)
    return [[EYE + (d * math.cos(g) + (r * math.cos(a) + u * math.sin(a)) * math.sin(g)) * ER * k for a in np.arange(n) * 2 * math.pi / n] for g in np.radians([a0, a0 * .5])] + [[EYE + d * ER * k]]
m.loft(disc(1.03, 54), ['Iris'], [one('EyeL')] * 3, 'eye'); m.loft(disc(1.06, 41), ['Dark'], [one('EyeL')] * 3, 'eye'); m.loft(disc(1.09, 14, -.24, .32, 7), ['Glow'], [one('EyeL')] * 3, 'eye'); m.loft(disc(1.08, 8, .2, -.3, 5), ['Glow'], [one('EyeL')] * 3, 'eye')
m.loft([[EYE + (X * math.cos(a) + D * math.sin(a) * math.sin(g) + U * (math.sin(a) * math.cos(g))) * (ER + .14) for a in np.linspace(0, math.pi, 9)] for g in np.radians([-88, -58, -28, 2, 24])], ['Deep', 'Main', 'Main', 'Lip'], [one('LidL')] * 5, 'eye')
m.lock([(1.3, -9.75, 8.2), (2.3, -9.75, 8.72), (3.45, -8.5, 7.95)], .27, .24, (.3, -.5, .8), ['Lip'], 'BrowL', 'brow', n=5, sides=6, w0=.55, peak=.45)
# ---------- звёзды-наросты и созвездие ----------
def star(p, n, r, bn, spin=0.0, thick=.12, mirror=True):       # пятиконечная, пухлая
    n = unit(A(*n)); x = unit(np.cross(A(.2, .1, 1) if abs(n[2]) < .9 else A(0, 1, .1), n)); y = np.cross(n, x); q = [A(*p) + (x * math.cos(a) + y * math.sin(a)) * r * (1 if i % 2 == 0 else .48) for i in range(10) for a in [spin + math.pi * i / 5]]
    w = one(bn) if isinstance(bn, str) else bn; m.loft([[v - n * .1 for v in q], [v + n * thick * .5 for v in q], [A(*p) + n * thick * 2.2]], ['GlowStar'], [w] * 3, 'star', mirror=mirror)
for x, y, r in ((0, -9.6, .5), (1.0, -8.3, .34), (1.35, -7.3, .3), (.5, -7.7, .3)): p, n = hit((x, y, 13), (0, 0, -1)); star(p, n, r, 'Head', .3 + x, mirror=x > 0)
SKY = [(1.5, -5.6), (2.6, -3.4), (1.7, -1.4), (2.7, .8), (1.5, 2.6), (1.9, 4.6), (.9, 6.4), (.75, 8.8)]; pts = [hit((x, y, 13), (-.12 * x, 0, -1)) for x, y in SKY]
for i, (p, n) in enumerate(pts): star(p, n, (.46, .34, .38, .5, .32, .4, .34, .28)[i], wt(p), i * .7)
for (p, n), (q, k) in zip(pts, pts[1:]):       # нити между звёздами повторяют спину
    c, u = hit(tuple((p + q) / 2 + (n + k) * 1.0), tuple(-(n + k))); m.loft([[a + u_ * .05 + s for s in (A(0, 0, .05), A(.05, .03, -.03), A(-.05, -.03, -.03))] for a, u_ in ((p, n), (c, u), (q, k))], ['Light'], [wt(p), wt(c), wt(q)], 'thread')
for x, y, q in ((1.25, -3.4, .34), (2.05, -.6, .42), (1.15, 1.3, .3)): p, n = hit((x, y, -3), (0, 0, 1)); star(p + n * .05, n, q, wt(p), x)      # звёзды на светлом брюхе светятся вместе со складками
# ---------- ласты горбача: бугры по переднему краю, снизу светлые ----------
def blade(P, chord, th, bones, group, front, knob, sweep=(0, 1, 0), k=10):
    G, W = [], []; n_ = len(P)
    for i, (p, c, t) in enumerate(zip(P, chord, th)):
        d = unit(P[min(n_ - 1, i + 1)] - P[max(0, i - 1)]); y = unit(A(*sweep) - d * (A(*sweep) @ d)); u = unit(np.cross(d, y)); u = u if u[2] > 0 else -u; r = []
        for q in range(k):
            a = 2 * math.pi * q / k; r.append(p + y * c * math.cos(a) * (1 + (knob * (1 if i % 2 else -1) if math.cos(a) * front > .6 else 0)) + u * t * math.sin(a))
        G.append(r); W.append(_w(bones, i / (n_ - 1)))
    tr = []
    for i in range(n_ - 1):
        for q in range(k):
            z = (q + 1) % k; up = q < k // 2; edge = q in (0, k // 2 - 1); c = 'Light' if i >= n_ - 3 and up else ('Deep' if edge and up else 'Main') if up else 'FinD' if group == 'fin' else 'Light' if i >= n_ - 3 else 'Main'
            tr += [(c, (G[i][q], G[i + 1][z], G[i + 1][q]), (i, i + 1, i + 1)), (c, (G[i][q], G[i][z], G[i + 1][z]), (i, i, i + 1))]
    for i, fl in ((0, 0), (n_ - 1, 1)):
        c = sum(G[i]) / k
        for q in range(k): z = (q + 1) % k; tr.append(('Main', (c, G[i][z], G[i][q]) if not fl else (c, G[i][q], G[i][z]), (i,) * 3))
    vol = sum(np.dot(p[0], np.cross(p[1], p[2])) for _, p, _ in tr)
    for s in (1, -1):
        for c, p, w in tr:
            q, ws = np.array(p) * A(s, 1, 1), [{side(x, s < 0): v for x, v in W[z].items()} for z in w]
            if (vol < 0) != (s < 0): q, ws = q[[0, 2, 1]], [ws[0], ws[2], ws[1]]
            m.t.append([c, q, ws, group])
def _w(bones, s):
    from lib import _chain
    return _chain(bones, s)
from lib import _bez
fp = [_bez(FIN, s) for s in np.linspace(0, 1, 9)]
blade(fp, [1.2, 1.6, 1.85, 1.85, 1.75, 1.55, 1.25, .85, .3], [.5, .46, .4, .35, .3, .25, .2, .15, .08], [('FinL1', 0), ('FinL2', .36), ('FinL3', .68)], 'fin', -1, .13)
up_ = [A(.1, 12.3, 6.98), A(1.1, 12.75, 7.0), A(2.3, 13.35, 7.05), A(3.7, 14.2, 7.12), A(4.95, 15.3, 7.22), A(5.8, 16.5, 7.36)]
blade(up_, [.75, 1.55, 1.95, 1.7, 1.1, .25], [.4, .34, .28, .22, .16, .07], [('Tail4', 0), ('FlukeL1', .16), ('FlukeL2', .6)], 'fluke', 1, .1)
m.lock([(0, 3.4, 8.3), (0, 4.6, 9.35), (0, 5.9, 9.1)], .85, .24, (1, 0, 0), ['Main', 'Light'], 'Tail1', 'dorsal', n=5, sides=6, border=.6, zig=.08, mirror=False, w0=.8, peak=.3)
for y, h_ in ((7.0, .42), (8.1, .36), (9.2, .3), (10.3, .25)): p, n = hit((0, y, 13), (0, 0, -1)); m.lock([p - n * .15 + A(0, -.35, 0), p + n * h_ * 1.5, p - n * .05 + A(0, .5, 0)], .3, .24, (1, 0, 0), ['Light'], wt(p), 'dorsal', n=3, sides=5, mirror=False)
ballm((0, -6.2, 8.95), (.42, .55, .22), 'Lip', 'Head', 'hole', (4, 8), mirror=False)       # дыхало
# звёздная пыль от удара: два рыхлых вала
def bank(s):
    G = []
    for i, a in enumerate(np.linspace(4, 118, 6)):
        q = math.sin(math.pi * (i + .5) / 6) ** .6; k = q * (1 + .18 * (-1) ** i); d = A(s * math.sin(math.radians(a)), -math.cos(math.radians(a)), 0); c = A(0, 13.5, 0) + d * A(3.4, 2.6, 0)
        G.append([c + d * r * k + A(0, 0, z * k - .1) for r, z in ((-.8, 0), (-.4, .75), (.2, 1.2), (.65, .75), (1.0, 0))])
    return G
for n, x in (('WaveL', 1), ('WaveR', -1)): m.loft(bank(x), ['Dust', 'Dust'], [one(n)] * 6, 'round_dust', mirror=False)
print('ТРЕУГОЛЬНИКОВ', len(m.t), 'КОСТЕЙ', len(m.bones))
shots(m, views=((30, -4), (90, 6), (4, 8), (150, 40)), face=(A(0, -7.6, 5.9), 4.6))
