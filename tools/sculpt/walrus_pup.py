"""Моржонок: толстый малыш из сияющего яйца в фуражке отца, которая ему велика.
Силуэт: капля: голова и грудь высоко на двух широких ластах, сзади тело стелется к хвостовым ластам; фуражка съехала на одно ухо, усы-одуванчик, один бивень длиннее другого.
Варианты были: малыш столбиком (не запрягается), длинный тюлень (терялась голова), круглый морж на ластах (взят).
Главное: 1) глаза вполлица и подушки усов; 2) отцовская фуражка с конвертом; 3) полосы сияния по спине и звёздные веснушки.
Главный миг: разбег на ластах, шлёп на пузо, и едет, разбросав ласты.
Кости сверх обычных: Cap фуражка, PadL усы, LidL веки, TailL хвостовые ласты стоят вместо задних ног (LegBL), Whisk вихор."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
EYE = A(1.5, -5.92, 7.5); ER = .74
m = Model('walrus_pup', dict(Main='#b9796c', Deep='#84485a', Belly='#ffd9b8', Muz='#fff1df', Nose='#5a2b52', Dark='#1a1030', White='#ffffff', Tusk='#fffbe8', Mouth='#c2456c', Coat='#2f55a8', CoatD='#1d3573', Gold='#ffc23d', Red='#e2443f', GlowEye='#ffffff', GlowBand='#7ff5d0', GlowStar='#ffd0ff'), {
 'Body': (None, (0, 4.4, 2.5), (0, .2, 3.3)), 'Chest': ('Body', (0, .2, 3.3), (0, -2.4, 4.3)), 'Neck': ('Chest', (0, -2.4, 4.4), (0, -3.5, 5.6)), 'Head': ('Neck', (0, -3.5, 5.8), (0, -6.6, 6.6)), 'Jaw': ('Head', (0, -5.2, 5.5), (0, -7.0, 5.0)),
 'PadL': ('Head', (.5, -6.3, 6.2), (1.3, -7.5, 5.9)), 'LidL': ('Head', tuple(EYE), tuple(EYE + A(0, -.6, 0))), 'Cap': ('Head', (0, -3.9, 9.2), (0, -3.9, 10.6)),
 'LegFL1': ('Chest', (2.3, -1.9, 4.2), (3.75, -1.5, 2.7)), 'LegFL2': ('LegFL1', (3.75, -1.5, 2.7), (4.0, -2.4, .75)), 'LegFL3': ('LegFL2', (4.0, -2.4, .75), (4.3, -4.4, .3)),
 'LegBL1': ('Body', (1.0, 4.6, 2.5), (1.35, 6.1, 1.5)), 'LegBL2': ('LegBL1', (1.35, 6.1, 1.5), (1.75, 7.2, .5)),
 'Tail': ('Body', (0, 5.9, 2.5), (0, 7.3, 2.6))}, gait='gallop')
m.flat = .004
one = lambda n: {n: 1.0}
b = Body()
b.ball('Body', (0, 1.7, 3.15), (3.6, 3.6, 2.85), (6, 0, 0), k=.7).ball('Body', (0, 4.7, 2.5), (2.55, 2.3, 2.0), (4, 0, 0), k=.9)
b.ball('Chest', (0, -1.5, 3.9), (3.15, 2.6, 2.85), (-18, 0, 0), k=.8).ball('Neck', (0, -3.0, 5.2), (2.35, 2.0, 2.0), k=.7)
b.ball('Head', (0, -4.0, 7.2), (2.75, 2.5, 2.4), k=.4).ball('Head', (0, -5.3, 6.4), (2.2, 1.6, 1.5), k=.6)
b.limb('LegFL1', (2.1, -1.9, 4.1), (3.75, -1.5, 2.7), 1.35, 1.0, .5).limb('LegFL2', (3.75, -1.5, 2.7), (4.0, -2.3, .95), .95, .72, .3).ball('LegFL3', (4.1, -2.9, .6), (.95, 1.0, .5), k=.3)
b.limb('LegBL1', (1.0, 4.9, 2.2), (1.35, 6.1, 1.5), 1.1, .72, .5).limb('LegBL2', (1.35, 6.1, 1.5), (1.65, 6.9, .7), .68, .6, .3)
b.limb('Tail', (0, 5.8, 2.6), (0, 7.2, 2.65), .75, .3, .5)
b.carve(tuple(EYE + A(.05, -.35, 0)), (.86, .6, .84), k=.25).slab((0, 0, .08), (0, 0, -1), .08)
V, F = b.mesh((0, -7.4, -.1), (5.6, 8.0, 10.0), .16, 2300); V, F = b.tidy(V, F); m.body(V, F, b.weights(V, .5), 'Main')
def hit(o, d, far=16):
    o, d = A(*o), unit(A(*d)); T = np.linspace(0, far, 320); g = b.field(o + d * T[:, None]); j = np.argmax(g < 0)
    if not (g < 0).any(): return None, None
    p = o + d * T[j]; e = np.eye(3) * .08; q = np.concatenate([p + e, p - e]); f = b.field(q); return p, unit(f[:3] - f[3:])
wt = lambda p: b.weights(p[None], .5)[0]
# светлое пузо и грудь
m.poly('Belly', [(-.4, -.5), (2.0, -.5), (2.2, 1.6), (1.9, 3.6), (1.5, 5.4), (-.4, 5.4)], 'front', far=-1.2)
m.paint('Belly', [(A(0, 0, 1.25), (0, 0, 1)), (A(2.3, 0, 0), (1, 0, 0)), (A(-2.3, 0, 0), (-1, 0, 0)), (A(0, 5.4, 0), (0, 1, 0)), (A(0, -2.2, 0), (0, -1, 0))], only=('Main',))
# полосы сияния: ленты лежат на спине и колышутся вместе с ней
def ribbon(pts, w, col, h=.1):
    R = []
    P = []
    for x, y in pts:
        p, n = hit((x, y, 14), (0, 0, -1)); P.append((p, n))
    for i, (p, n) in enumerate(P):
        d = unit(P[min(len(P) - 1, i + 1)][0] - P[max(0, i - 1)][0]); s = unit(np.cross(d, n)); k = w * (math.sin(math.pi * (i + .6) / (len(P) + .2)) ** .6)
        R.append([p + s * k - n * .08, p + s * k * .85 + n * h, p + n * (h + .05), p - s * k * .85 + n * h, p - s * k - n * .08])
    m.loft(R, [col], [wt(p) for p, _ in P], 'band', mirror=True)
wave = lambda x, a, y0, y1, n, f=1.5, ph=0: [(x + a * math.sin(f * t * 4 + ph), y0 + (y1 - y0) * t) for t in np.linspace(0, 1, n)]
ribbon(wave(.8, .34, -1.3, 6.0, 15), .46, 'GlowBand', .04); ribbon(wave(2.15, .26, -.6, 4.9, 12, 1.6, 1.2), .34, 'GlowStar', .04)
def spark(p, n, r, col='GlowStar', mirror=True):      # звезда о четырёх лучах
    X = unit(np.cross(A(0, .1, 1), n)); Y = np.cross(n, X); q = []
    for i in range(8): a = math.pi * i / 4; k = r if i % 2 == 0 else r * .36; q.append(X * math.cos(a) * k + Y * math.sin(a) * k)
    m.loft([[p + v - n * .06 for v in q], [p + v * .9 + n * .07 for v in q], [p + n * .16]], [col], [wt(p)] * 3, 'spark', mirror=mirror)
for y, z, r in ((-.2, 3.4, .42), (1.7, 2.5, .34), (2.9, 3.5, .4), (4.6, 2.4, .3), (.9, 4.4, .26)):
    p, n = hit((9, y, z), (-1, 0, 0)); spark(p, n, r)
# ---------- ласты ----------
def flip(o, bn, L, dirs, w, th, group, plane, n_, curl=.1):
    f0, s0 = unit(A(*plane[0])), unit(A(*plane[1])); N = unit(A(*n_))
    for a, k in dirs:
        t = math.radians(a); d = f0 * math.cos(t) + s0 * math.sin(t); p = A(*o)
        m.lock([p - d * .5, p + d * L * k * .55 + N * curl, p + d * L * k], w, th, tuple(N), ['Main', 'Deep'], bn, group, n=5, sides=6, prof=lambda s: .82 + .28 * s if s < .85 else .7, border=.84)
flip((4.05, -2.7, .36), 'LegFL3', 2.2, ((-36, .72), (-15, .94), (6, 1.0), (28, .9), (50, .72)), .52, .26, 'flip', ((.12, -1, 0), (1, .12, 0)), (0, 0, 1), .16)
flip((1.6, 6.8, .42), 'LegBL2', 1.75, ((-34, .74), (-12, .96), (12, 1.0), (36, .8)), .44, .24, 'fluke', ((.22, 1, 0), (1, -.22, 0)), (0, 0, 1), .12)
# ---------- морда ----------
def ballm(c, r, col, bn, group, n=(7, 10), rot=(0, 0, 0), mirror=True):
    R = rotm(*rot); r = A(*(r if hasattr(r, '__len__') else (r, r, r))); G = []
    for i in range(n[0] + 1):
        a = math.pi * i / n[0]; y, k = -math.cos(a), math.sin(a)
        G.append([A(*c) + (A(0, y, 0) * r) @ R.T] if k < 1e-6 else [A(*c) + (A(k * math.cos(2 * math.pi * j / n[1]), y, k * math.sin(2 * math.pi * j / n[1])) * r) @ R.T for j in range(n[1])])
    m.loft(G, [col] if isinstance(col, str) else col, [one(bn)] * len(G), group, mirror=mirror)
D = unit(A(.36, -1, .02)); X = unit(np.cross(A(0, 0, 1), D)); U = np.cross(D, X)
ballm(EYE, ER, 'White', 'Head', 'eye', (6, 10), (0, 0, 20))
disc = lambda k, a0, x=0, z=0, n=9: [[EYE + (D * math.cos(g) + (X * math.cos(a) + U * math.sin(a)) * math.sin(g) + X * x + U * z) * ER * k for a in np.arange(n) * 2 * math.pi / n] for g in np.radians([a0, a0 * .5])] + [[EYE + (D + X * x + U * z) * ER * k]]
m.loft(disc(1.06, 60, -.04, -.03, 11), ['Dark'], [one('Head')] * 3, 'eye')
m.loft(disc(1.08, 19, -.26, .3, 7), ['GlowEye'], [one('Head')] * 3, 'eye'); m.loft(disc(1.08, 10, .24, -.28, 5), ['GlowEye'], [one('Head')] * 3, 'eye')
m.loft([[EYE + (X * math.cos(a) + D * math.sin(a) * math.sin(g) + U * (math.sin(a) * math.cos(g))) * (ER + .14) for a in np.linspace(0, math.pi, 8)] for g in np.radians([-88, -58, -28, -6, 10])], ['Deep', 'Main', 'Main', 'Deep'], [one('LidL')] * 5, 'eye')
for s in (1,): m.lock([(.7, -6.05, 8.5), (1.35, -6.15, 8.72), (2.0, -5.7, 8.5)], .16, .14, (0, -.4, 1), ['Deep'], 'Head', 'brow', n=4, sides=5, w0=.5, peak=.5)
ballm((.86, -6.75, 6.0), (1.12, .98, .9), ['Muz'], 'PadL', 'pad', (7, 11), (-6, 0, 12))
ballm((0, -7.45, 6.72), (.62, .42, .4), 'Nose', 'Head', 'nose', (5, 8), (-16, 0, 0), mirror=False)
for r_, (z, n_, L) in enumerate(((6.2, 3, .8), (5.85, 4, 1.0), (5.55, 3, .8))):
    for i in range(n_):
        a = math.radians(4 + (i + .4 * (r_ % 2)) * 80 / n_); o = A(.86 + 1.08 * math.sin(a), -6.75 - .94 * math.cos(a), z); d = unit(A(math.sin(a) * .9 + .15, -math.cos(a) * .7, .12 - .28 * r_))
        m.lock([o - d * .1, o + d * L * .5, o + d * L * .95 - A(0, 0, L * .22)], .1, .1, (0, 0, 1), ['White'], 'PadL', 'whisk', n=3, sides=4, prof=lambda s: 1 - .7 * s ** 1.6)
for s, L in ((1, 1.0), (-1, .62)):      # один бивень уже вырос, второй только лезет
    m.lock([(.72 * s, -6.8, 5.5), (.84 * s, -7.1, 5.5 - .8 * L), (.8 * s, -7.0, 5.5 - 1.45 * L)], .27, .27, (1, 0, 0), ['Tusk'], 'Head', 'tusk', n=5, sides=7, prof=lambda s: 1 - .3 * s if s < .8 else .7 - 1.6 * (s - .8), mirror=False)
j = Body(); j.ball('Jaw', (0, -6.0, 5.2), (1.15, 1.2, .55), rot=(10, 0, 0)).ball('Jaw', (0, -6.7, 5.1), (.65, .5, .4), k=.2); V, F = j.mesh((0, -7.6, 4.2), (1.5, -4.4, 6.0), .12, 170); m.body(V, F, [one('Jaw')] * len(V), 'Muz', 'jaw')
ballm((0, -6.0, 5.55), (.85, 1.05, .3), 'Mouth', 'Head', 'mouth', (5, 9), mirror=False); m.lock([(0, -5.6, 5.5), (0, -6.4, 5.76), (0, -7.0, 5.5)], .44, .13, (0, 0, 1), ['Mouth'], 'Jaw', 'jaw', n=4, sides=6, mirror=False)
# ---------- фуражка отца: велика, съехала набок ----------
CP, CR = A(.42, -3.95, 9.35), rotm(-13, 15, -8)
C_ = lambda x, y, z: CP + A(x, y, z) @ CR.T
def ring(r, z, n=12): return [C_(r * math.sin(a), -r * math.cos(a), z) for a in np.arange(n) * 2 * math.pi / n]
m.loft([ring(2.0, -.7), ring(2.16, -.25), ring(2.16, .12), ring(2.22, .18), ring(2.3, .62), ring(2.8, 1.3), ring(2.45, 1.62), [C_(0, .1, 1.72)]], ['CoatD', 'Gold', 'Gold', 'Coat', 'Coat', 'Coat', 'CoatD'], [one('Cap')] * 8, 'cap', mirror=False)
G = []
for r, z in ((1.95, -.22), (2.6, -.34), (3.1, -.6)):
    G.append([C_(r * math.sin(a), -r * math.cos(a) * (1 + .1 * math.cos(a)), z - .12 * abs(math.sin(a))) for a in np.linspace(-1.0, 1.0, 8)] + [C_(r * math.sin(a), -r * math.cos(a) * (1 + .1 * math.cos(a)), z - .18 - .12 * abs(math.sin(a))) for a in np.linspace(1.0, -1.0, 8)])
m.loft(G, ['Dark', 'Dark'], [one('Cap')] * 3, 'cap', mirror=False)
BO, BN, UPc = C_(0, -2.4, .66), A(0, -1, .28) @ CR.T, A(0, .28, 1) @ CR.T
m.badge('Gold', [[(-.8, -.52), (.8, -.52), (.8, .52), (-.8, .52)]], BO, BN, UPc, .26, 'Cap', 'cap'); m.badge('White', [[(-.62, -.38), (.62, -.38), (.62, .38), (-.62, .38)]], BO + BN * .11, BN, UPc, .14, 'Cap', 'cap'); m.badge('Red', [[(-.58, .36), (0, -.1), (.58, .36)]], BO + BN * .18, BN, UPc, .12, 'Cap', 'cap')
print('ТРЕУГОЛЬНИКОВ', len(m.t), 'КОСТЕЙ', len(m.bones))
if __name__ == '__main__': shots(m, face=((0, -5.6, 6.9), 3.9))
