"""Морж-почтальон: сидит у площади, держит в ластах последнее сияющее яйцо и ждёт, кому его отдать.
Силуэт: груша в фуражке: огромное пузо, усы шире головы, фуражка набекрень, сбоку почтовая сумка с письмами.
Варианты были: морж в полном мундире (пузо пропадало, читался человеком), голый морж с сумкой (путался с моржом-горой у трассы), куртка, которая не сходится на пузе (взят: видно и профессию, и моржа).
Главное: 1) усы-подушки и два бивня; 2) куртка нараспашку, пузо наружу; 3) фуражка с медным конвертом, сумка, красный шарф.
Поза лепки: ласты вперёд и в стороны, на полпути между объятием и взмахом: и туда, и туда кожа гнётся поровну.
Кости сверх обычных: Belly ходит от дыхания, PadL усы, CheekL щёки (ими дует), BrowL брови, LidL веки, EyeL зрачки, Cap фуражка, Bag и Flap сумка, ScarfA, ScarfA2 конец шарфа."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
HG, HC, HK = A(0, -3.55, 8.75), A(0, -.95, 8.0), 1.06      # голова лепится в мерках моржа-горы (giant_walrus) и ставится сюда
h = lambda *p: tuple((A(*p) - HG) * HK + HC)
EYE = A(1.02, -4.86, 9.0); ER = .45
m = Model('post_walrus', dict(Main='#9a6450', Deep='#6d4040', Belly='#e8b592', Muz='#ffe2c2', Nose='#4a2438', Dark='#1d1026', White='#ffffff', Tusk='#fff8e0', Mouth='#a83256', Coat='#2f55a8', CoatD='#1d3573', Gold='#ffc23d', Red='#e2443f', Bag='#a8683a', Paper='#fff6e2', Glow='#ffffff'), {
 'Body': (None, (0, .6, 1.0), (0, .4, 3.4)), 'Belly': ('Body', (0, -1.0, 2.7), (0, -3.0, 2.5)), 'Chest': ('Body', (0, .3, 4.2), (0, .1, 6.0)), 'Neck': ('Chest', (0, 0, 6.1), (0, -.3, 7.0)), 'Head': ('Neck', (0, -.3, 7.0), (0, -2.8, 7.4)),
 'FlukeL': ('Body', (1.5, -1.9, .7), (2.6, -4.2, .7)),
 'Jaw': ('Head', h(0, -3.9, 7.6), h(0, -5.4, 7.0)), 'PadL': ('Head', h(.5, -4.9, 8.1), h(1.1, -5.9, 7.9)), 'CheekL': ('Head', h(1.3, -4.0, 8.0), h(2.0, -4.2, 7.8)), 'BrowL': ('Head', h(.8, -4.9, 9.5), h(1.6, -4.7, 9.6)), 'LidL': ('Head', h(*EYE), h(*(EYE + A(0, -.4, 0)))), 'EyeL': ('Head', h(*EYE), h(*(EYE + A(0, -.4, 0)))),
 'Cap': ('Head', (0, -.6, 9.3), (0, -.6, 10.6)),
 'FlipL1': ('Chest', (2.2, -.3, 5.9), (3.7, -1.3, 4.5)), 'FlipL2': ('FlipL1', (3.7, -1.3, 4.5), (3.9, -3.1, 3.9)), 'FlipL3': ('FlipL2', (3.9, -3.1, 3.9), (3.7, -5.0, 4.2)),
 'ScarfA': ('Chest', (1.35, -2.0, 6.3), (1.6, -2.7, 5.0)), 'ScarfA2': ('ScarfA', (1.6, -2.7, 5.0), (1.75, -3.1, 3.7)),
 'Bag': ('Body', (-3.0, .2, 4.0), (-3.6, .1, 2.0)), 'Flap': ('Bag', (-3.55, .2, 3.35), (-4.1, .1, 2.3))}, gait='walk')
m.flat = .004
one = lambda n: {n: 1.0}

# ---------- туша ----------
b = Body()
b.ball('Body', (0, .7, 2.35), (3.35, 3.0, 2.45), k=.6).ball('Body', (0, 1.9, 1.3), (2.6, 2.0, 1.35), k=.7)
b.ball('Belly', (0, -1.05, 2.75), (2.95, 2.35, 2.3), k=.35)
b.ball('Chest', (0, .25, 4.9), (2.75, 2.2, 1.75), k=.7).ball('Chest', (0, .1, 6.1), (2.2, 1.8, 1.0), k=.5)
b.ball('Neck', (0, -.15, 6.75), (1.95, 1.65, .8), k=.3)
b.limb('FlukeL', (1.25, -1.1, 1.0), (1.8, -2.55, .62), .95, .58, .5)
b.limb('FlipL1', (2.1, -.3, 5.7), (3.65, -1.25, 4.5), 1.1, .86, .5).limb('FlipL2', (3.65, -1.25, 4.5), (3.9, -3.0, 3.9), .84, .7, .3)
b.ball('Head', h(0, -3.55, 8.75), A(1.78, 1.6, 1.5) * HK, k=.25).ball('Head', h(0, -4.35, 8.35), A(1.5, 1.0, .95) * HK, k=.4).ball('CheekL', h(1.25, -3.95, 7.95), A(.8, .95, .82) * HK, k=.35)
b.carve(h(1.12, -5.1, 9.0), A(.44, .34, .42) * HK, k=.2).slab((0, 0, .03), (0, 0, -1), .06)
V, F = b.mesh((0, -6.2, -.2), (5.4, 4.6, 10.6), .13, 2500); V, F = b.tidy(V, F); m.body(V, F, b.weights(V, .45), 'Main')
def hit(o, d, far=16):
    o, d = A(*o), unit(A(*d)); T = np.linspace(0, far, 320); g = b.field(o + d * T[:, None]); j = np.argmax(g < 0)
    if not (g < 0).any(): return None, None
    p = o + d * T[j]; e = np.eye(3) * .08; q = np.concatenate([p + e, p - e]); f = b.field(q); return p, unit(f[:3] - f[3:])
wt = lambda p: b.weights(p[None], .5)[0]
# светлое пузо и складки
m.poly('Belly', [(-.4, -.2), (1.9, -.2), (2.5, 1.2), (2.55, 3.0), (2.1, 4.4), (1.3, 5.6), (.6, 6.6), (-.4, 6.8)], 'front', far=-.3)
for z, w_ in ((1.05, 1.7), (4.35, 1.7)): m.poly('Deep', [(0, z - .07), (w_, z + .1), (w_ + .4, z + .34), (w_, z + .26), (0, z + .06)], 'front', far=-.9, only=('Belly',))
for x, z, s in ((0, 2.1, .2),): m.poly('Deep', [(-s, z), (0, z - s * .7), (s, z), (0, z + s * .7)], 'front', far=-2.6, only=('Belly',), both=False)      # пупок
# ---------- куртка: краска по телу, край нараспашку; рукав до локтя ----------
arm = lambda t: sum(w for q in t[2] for k, w in q.items() if k.startswith('Flip') and not k.startswith('Fluke')) > 1.5
for t in m.t:
    if arm(t): t[3] = 'arm'
band = lambda z0, z1: [(A(0, 0, z0), (0, 0, -1)), (A(0, 0, z1), (0, 0, 1))]
SKIN = ('Main', 'Belly', 'Deep')
m.paint('Gold', band(2.3, 2.62), only=SKIN); m.paint('Coat', band(2.62, 6.6), only=SKIN); m.paint('CoatD', band(3.25, 3.5), only=('Coat',))
for c_, d_ in (('Gold', .3), ('Belly', 0)): m.poly(c_, [(-.4, 2.2 - d_), (2.3 + d_, 2.2 - d_), (1.8 + d_, 4.4), (.85 + d_, 6.7), (-.4, 6.7)], 'front', far=-.3, only=('Gold', 'Coat', 'CoatD'))
for z, w_ in ((4.35, 1.55),): m.poly('Deep', [(0, z - .07), (w_, z + .1), (w_ + .3, z + .3), (w_, z + .26), (0, z + .06)], 'front', far=-.9, only=('Belly',))
E0, E1 = A(3.65, -1.25, 4.5), A(3.9, -3.0, 3.9); D2 = unit(E1 - E0)
for s in (1, -1):      # рукав до локтя, жёлтый обшлаг, дальше голый ласт
    f_ = A(s, 1, 1); o_, d_ = E0 * f_, D2 * f_; own = (A(0, 0, 0), (-s, 0, 0))
    m.paint('Coat', [(o_ + d_ * .5, d_), own], 'arm'); m.paint('Gold', [(o_ + d_ * .5, -d_), (o_ + d_ * .82, d_), own], 'arm')
for t in m.t:
    if t[3] == 'arm': t[3] = 'body'
def button(x, z):
    p, n = hit((x, -8, z), (0, 1, 0)); X = unit(np.cross(A(0, 0, 1), n)); Y = np.cross(n, X); R = lambda r, u: [p + n * u + (X * math.cos(a) + Y * math.sin(a)) * r for a in np.arange(7) * 2 * math.pi / 7]
    m.loft([R(.2, -.05), R(.23, .08), R(.13, .16)], ['Gold'], [wt(p)] * 3, 'button', mirror=False)
for x, z in ((2.42, 3.75), (2.14, 4.65), (1.72, 5.55)): button(x, z); button(-x, z)

# ---------- ласты: пять пальцев под кожей, ладонь к середине ----------
def flip(o, bn, L, dirs, w, th, group, plane, n_, c=('Main', 'Deep'), curl=.2):
    f0, s0 = unit(A(*plane[0])), unit(A(*plane[1])); N = unit(A(*n_))
    for a, k in dirs:
        t = math.radians(a); d = f0 * math.cos(t) + s0 * math.sin(t); p = A(*o)
        m.lock([p - d * .45, p + d * L * k * .55 + N * curl * .3, p + d * L * k - N * curl], w, th, tuple(N), [c[0], c[1]], bn, group, n=5, sides=6, prof=lambda s: .8 + .3 * s if s < .85 else .68, border=.93)
flip((3.9, -3.2, 3.95), 'FlipL3', 2.0, ((-38, .74), (-18, .95), (2, 1.0), (22, .92), (42, .72)), .46, .24, 'flip', ((-.02, -1, .12), (0, .12, 1)), (1, 0, 0), curl=.35)
b2 = Body(); b2.ball('FlipL3', (3.92, -3.45, 3.98), (.44, .95, .95)); V, F = b2.mesh((3.2, -4.8, 2.6), (4.8, -2.2, 5.2), .11, 130); keep = [f for f in F if all(V[i][0] > 0 for i in f)]
for s in (1, -1):
    q = V * A(s, 1, 1); m.body(q, [f if s > 0 else f[::-1] for f in keep], [one(side('FlipL3', s < 0))] * len(V), 'Main', 'flip')
# задние ласты торчат вперёд, как ступни
flip((1.75, -2.4, .62), 'FlukeL', 2.35, ((-34, .78), (-12, .98), (10, 1.0), (32, .82)), .5, .28, 'fluke', ((.42, -.9, .1), (.9, .42, .06)), (0, 0, 1), curl=-.25)
b3 = Body(); b3.ball('FlukeL', (1.75, -2.55, .62), (.95, 1.0, .55)); V, F = b3.mesh((.4, -4, -.1), (3.2, -1.2, 1.6), .12, 110); keep = [f for f in F if all(V[i][0] > 0 for i in f)]
for s in (1, -1):
    q = V * A(s, 1, 1); m.body(q, [f if s > 0 else f[::-1] for f in keep], [one(side('FlukeL', s < 0))] * len(V), 'Main', 'fluke')

# ---------- морда (в мерках моржа-горы) ----------
FACE = ('eye', 'brow', 'pad', 'nose', 'whisk', 'tusk', 'jaw', 'mouth')
def ballm(c, r, col, bn, group, n=(7, 10), rot=(0, 0, 0), cut=None, mirror=True):
    R = rotm(*rot); r = A(*(r if hasattr(r, '__len__') else (r, r, r))); G = []
    for i in range(n[0] + 1):
        a = math.pi * i / n[0] * (cut or 1); y, k = -math.cos(a), math.sin(a)
        G.append([A(*c) + (A(0, y, 0) * r) @ R.T] if k < 1e-6 else [A(*c) + (A(k * math.cos(2 * math.pi * j / n[1]), y, k * math.sin(2 * math.pi * j / n[1])) * r) @ R.T for j in range(n[1])])
    m.loft(G, [col] if isinstance(col, str) else col, [one(bn)] * len(G), group, mirror=mirror)
D = unit(A(.3, -1, .0)); X = unit(np.cross(A(0, 0, 1), D)); U = np.cross(D, X)
ballm(EYE, ER, 'White', 'Head', 'eye', (6, 10), (0, 0, 17))
disc = lambda k, a0, x=0, z=0, n=9: [[EYE + (D * math.cos(g) + (X * math.cos(a) + U * math.sin(a)) * math.sin(g) + X * x + U * z) * ER * k for a in np.arange(n) * 2 * math.pi / n] for g in np.radians([a0, a0 * .5])] + [[EYE + (D + X * x + U * z) * ER * k]]
m.loft(disc(1.13, 54, -.06, -.04), ['Dark'], [one('EyeL')] * 3, 'eye'); m.loft(disc(1.2, 17, -.26, .28, 6), ['Glow'], [one('EyeL')] * 3, 'eye'); m.loft(disc(1.21, 9, .2, -.3, 5), ['Glow'], [one('EyeL')] * 3, 'eye')
m.loft([[EYE + (X * math.cos(a) + D * math.sin(a) * math.sin(g) + U * (math.sin(a) * math.cos(g))) * (ER + .13) for a in np.linspace(0, math.pi, 8)] for g in np.radians([-88, -58, -28, -4, 16])], ['Deep', 'Main', 'Main', 'Deep'], [one('LidL')] * 5, 'eye')      # веко, поднято высоко: взгляд добрый
m.lock([(.42, -5.35, 9.8), (1.15, -5.55, 9.98), (2.05, -4.75, 9.42)], .27, .24, (.2, -.5, .85), ['White', 'Paper'], 'BrowL', 'brow', n=5, sides=6, border=.62, zig=.07, w0=.6, peak=.4)
ballm((.86, -5.3, 8.02), (1.06, .96, .84), ['Muz'] * 6, 'PadL', 'pad', (7, 11), (-8, 0, 12))
ballm((0, -5.85, 8.66), (.6, .42, .38), 'Nose', 'Head', 'nose', (5, 8), (-14, 0, 0), mirror=False)
for r_, (z, n_, L) in enumerate(((8.24, 3, .9), (7.93, 4, 1.15), (7.62, 3, 1.0))):
    for i in range(n_):
        a = math.radians(6 + (i + .4 * (r_ % 2)) * 78 / n_); o = A(.86 + 1.0 * math.sin(a), -5.3 - .92 * math.cos(a), z); d = unit(A(math.sin(a) * .9 + .15, -math.cos(a) * .7, .05 - .32 * r_))
        m.lock([o - d * .1, o + d * L * .5, o + d * L * .92 - A(0, 0, L * .42)], .115, .115, (0, 0, 1), ['White'], 'PadL', 'whisk', n=3, sides=5, prof=lambda s: 1 - .7 * s ** 1.6)
m.lock([(.74, -5.4, 7.75), (1.0, -5.85, 6.6), (.86, -5.6, 5.55)], .32, .32, (1, 0, 0), ['Tusk'], 'Head', 'tusk', n=7, sides=8, prof=lambda s: 1 - .42 * s if s < .86 else (.64 - 1.9 * (s - .86)))
j = Body(); j.ball('Jaw', (0, -4.75, 7.3), (1.02, 1.05, .52), rot=(10, 0, 0)).ball('Jaw', (0, -5.35, 7.22), (.6, .5, .38), k=.2); V, F = j.mesh((0, -6.4, 6.3), (1.4, -3.4, 8.2), .1, 200); m.body(V, F, [one('Jaw')] * len(V), 'Muz', 'jaw')
ballm((0, -4.75, 7.62), (.82, .95, .3), 'Mouth', 'Head', 'mouth', (5, 9), mirror=False); m.lock([(0, -4.3, 7.62), (0, -5.1, 7.86), (0, -5.75, 7.6)], .46, .13, (0, 0, 1), ['Mouth'], 'Jaw', 'jaw', n=4, sides=6, mirror=False)
m.place(FACE, tuple(HC - HG * HK), (0, 0, 0), HK)

# ---------- фуражка набекрень ----------
CP, CR = A(.12, -.62, 9.62), rotm(-9, 9, 0)
def ring(r, z, n=12, sy=1.0, y=0): return [CP + A(r * math.sin(a), -r * sy * math.cos(a) + y, z) @ CR.T for a in np.arange(n) * 2 * math.pi / n]
m.loft([ring(1.5, -.5), ring(1.56, -.1), ring(1.56, .16), ring(1.6, .2), ring(1.66, .62), ring(2.0, 1.15), ring(1.75, 1.42), [CP + A(0, .1, 1.5) @ CR.T]], ['CoatD', 'Gold', 'Gold', 'Coat', 'Coat', 'Coat', 'CoatD'], [one('Cap')] * 8, 'cap', mirror=False)
G = []
for r, z, t in ((1.45, -.12, 0), (1.95, -.2, .06), (2.35, -.42, .1)):      # козырёк
    G.append([CP + A(r * math.sin(a), -r * math.cos(a) * (1 + .1 * math.cos(a)), z - .1 * abs(math.sin(a))) @ CR.T for a in np.linspace(-1.05, 1.05, 8)] + [CP + A(r * math.sin(a), -r * math.cos(a) * (1 + .1 * math.cos(a)), z - .14 - .1 * abs(math.sin(a))) @ CR.T for a in np.linspace(1.05, -1.05, 8)])
m.loft(G, ['Dark', 'Dark'], [one('Cap')] * 3, 'cap', mirror=False)
BO, BN = CP + A(0, -1.72, .62) @ CR.T, A(0, -1, .28) @ CR.T; UPc = A(0, .28, 1) @ CR.T
m.badge('Gold', [[(-.58, -.38), (.58, -.38), (.58, .38), (-.58, .38)]], BO, BN, UPc, .22, 'Cap', 'cap'); m.badge('Paper', [[(-.44, -.27), (.44, -.27), (.44, .27), (-.44, .27)]], BO + BN * .09, BN, UPc, .12, 'Cap', 'cap'); m.badge('Red', [[(-.42, .26), (0, -.06), (.42, .26)]], BO + BN * .15, BN, UPc, .1, 'Cap', 'cap')      # конверт

# ---------- шарф ----------
def neck(z, r, ry, dy, bump): return [A(r * (1 + bump * (i % 2)) * math.sin(a), -ry * (1 + bump * (i % 2)) * math.cos(a) + dy, z + .16 * math.cos(a)) for i, a in enumerate(np.arange(16) * 2 * math.pi / 16)]
m.loft([neck(5.95, 1.9, 1.6, .05, 0), neck(5.95, 2.72, 2.3, .05, .05), neck(6.3, 2.95, 2.5, .02, .05), neck(6.72, 2.85, 2.45, -.02, .05), neck(7.05, 2.5, 2.2, -.06, .05), neck(7.05, 1.7, 1.5, -.1, 0)], ['Red'], [one('Chest')] * 3 + [{'Chest': .5, 'Neck': .5}] * 3, 'scarf', mirror=False)
m.lock([(1.4, -2.2, 6.5), (1.62, -2.95, 5.5), (1.8, -3.15, 4.3), (1.95, -3.35, 3.5)], .52, .17, (0, -1, .15), ['Red', 'Paper'], [('ScarfA', 0), ('ScarfA2', .45)], 'scarf', n=7, sides=6, prof=lambda s: .8 + .25 * s, border=.84, mirror=False)
m.badge('Red', [[(-.42, -.34), (.42, -.34), (.5, .1), (.3, .42), (-.3, .42), (-.5, .1)]], (1.4, -2.55, 6.4), (.3, -1, .1), (0, 0, 1), .62, 'ScarfA', 'scarf')      # узел

# ---------- сумка на ремне ----------
S0 = [(-6, 0), (-26, 0), (0, 0)]
P_ = []
for t in np.linspace(0, 1, 11):      # ремень: от левого плеча через грудь к правому боку
    x, z = 1.95 - 4.75 * t, 6.05 - 2.75 * t + .35 * math.sin(math.pi * t); p, n = hit((x, -9, z), (0, 1, 0))
    if p is None: p, n = hit((x * 3, -2.0, z), (-x, 1.4, 0))
    P_.append((p + n * .07, n, wt(p)))
R = []
for i, (p, n, w) in enumerate(P_):
    d = unit(P_[min(10, i + 1)][0] - P_[max(0, i - 1)][0]); s_ = unit(np.cross(d, n)); R.append([p + s_ * .3 - n * .1, p + s_ * .27 + n * .1, p - s_ * .27 + n * .1, p - s_ * .3 - n * .1])
m.loft(R, ['Bag'], [w for _, _, w in P_], 'strap', mirror=False)
BR = rotm(0, -8, -14); BC = A(-3.75, .15, 2.55)
bx = lambda x, y, z: BC + A(x, y, z) @ BR.T
def box(c, s, col, bn, grp='bag', t=(1, 1), sh=0):
    c, s = A(*c), A(*s) / 2; q = lambda z, k: [bx(c[0] + a * s[0] * k[0], c[1] + e * s[1] * k[1], c[2] + z) for a, e in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    m.loft([q(-s[2], t), q(-s[2] * .7, (1.06, 1.04)), q(s[2], (1, 1))], [col], [one(bn)] * 3, grp, mirror=False)
box((0, 0, -.1), (1.15, 2.7, 2.1), 'Bag', 'Bag', t=(.8, .86))
for i, (y, z, r, c) in enumerate(((-.75, 1.25, 8, 'Paper'), (-.1, 1.42, -9, 'Paper'), (.6, 1.22, 12, 'Paper'), (.25, 1.12, 3, 'Red'))):      # письма торчат
    a = math.radians(r); q = [bx(.05 - .14 * i, y + u * math.cos(a) - v * math.sin(a), z + u * math.sin(a) + v * math.cos(a)) for u, v in ((-.62, -.6), (.62, -.6), (.62, .42), (-.62, .42))]; nn = unit(np.cross(q[1] - q[0], q[2] - q[0])) * .05
    m.loft([[p - nn for p in q], [p + nn for p in q]], [c], [one('Bag')] * 2, 'bag', mirror=False)
q0 = lambda x, z, y: [bx(x - .06, -y, z), bx(x + .06, -y, z), bx(x + .06, y, z), bx(x - .06, y, z)]
m.loft([[bx(.5, -1.42, .98), bx(.5, -1.42, 1.1), bx(.5, 1.42, 1.1), bx(.5, 1.42, .98)], [bx(-.55, -1.45, .98), bx(-.62, -1.45, 1.12), bx(-.62, 1.45, 1.12), bx(-.55, 1.45, .98)], [bx(-.62, -1.42, .3), bx(-.76, -1.42, .3), bx(-.76, 1.42, .3), bx(-.62, 1.42, .3)], [bx(-.62, -.95, -.35), bx(-.74, -.95, -.35), bx(-.74, .95, -.35), bx(-.62, .95, -.35)]], ['CoatD', 'Coat', 'Coat'], [one('Flap')] * 4, 'bag', mirror=False)
m.badge('Gold', [[(-.3, -.24), (.3, -.24), (.3, .24), (-.3, .24)]], tuple(bx(-.72, 0, -.12)), tuple(A(-1, 0, 0) @ BR.T), (0, 0, 1), .2, 'Flap', 'bag')
print('ТРЕУГОЛЬНИКОВ', len(m.t), 'КОСТЕЙ', len(m.bones))
if __name__ == '__main__': shots(m, face=(HC + A(0, -1.6, -.4), 3.6))
