"""Краб-сумоист, великан кристального мира. Спит поджав ноги: издалека это друза у дороги, потом друза встаёт на ноги.
Силуэт: широкая трапеция на двух ногах-столбах, на спине корона кристаллов, клешни-кулаки вверх, глаза на стеблях.
Варианты были: отшельник с башней-жеодой (одна большая нога не читается), паук на ходулях (жутко и нечем топнуть), сумоист (взят: видно, какой ногой он сейчас топнет).
Главное: 1) передние ноги толщиной с дерево, в хрустальных башмаках; 2) корона из бирюзовых кристаллов в каменном гнезде; 3) глаза на стеблях, тяжёлые веки, усы.
Кости сверх обычных: StalkL стебель глаза, MustL усы, PinchL подвижный палец клешни, Crys корона (дрожит от удара), WaveA..WaveE пять кусков волны на дороге."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
EYE = A(1.45, -3.75, 9.5); ER = .72
m = Model('giant_crab', dict(Main='#ff5a45', Deep='#c22a55', Light='#ff9a5c', Cream='#ffe6c4', Dark='#22123f', White='#ffffff', Rock='#5a42b0', RockD='#36226f', Teal='#35dbe4', TealD='#1787c4', TealL='#c4fff7', Pink='#ff7ad6', Gold='#ffc63a', Floor='#b79cff', Glow='#8cfff4'), {
 'Body': (None, (0, .6, 5.4), (0, -2.0, 5.6)), 'Crys': ('Body', (0, 1.0, 7.4), (0, 1.2, 11)),
 'StalkL': ('Body', (1.1, -2.9, 7.2), tuple(EYE - A(.05, .15, .5))), 'EyeL': ('StalkL', tuple(EYE), tuple(EYE + A(0, -.5, 0))), 'LidL': ('StalkL', tuple(EYE), tuple(EYE + A(0, -.5, 0))), 'BrowL': ('StalkL', (.95, -4.0, 10.25), (2.0, -3.9, 10.3)),
 'MustL': ('Body', (.25, -3.75, 5.75), (1.9, -4.3, 5.2)), 'Jaw': ('Body', (0, -3.3, 5.1), (0, -3.9, 4.7)),
 'ArmL1': ('Body', (3.1, -2.6, 5.7), (4.9, -4.2, 6.5)), 'ArmL2': ('ArmL1', (4.9, -4.2, 6.5), (5.2, -4.8, 8.2)), 'ClawL': ('ArmL2', (5.2, -4.8, 8.2), (5.0, -5.0, 10.6)), 'PinchL': ('ClawL', (4.35, -4.95, 9.7), (3.9, -5.0, 11.4)),
 'LegAL1': ('Body', (3.9, -1.1, 5.6), (6.9, -2.1, 6.3)), 'LegAL2': ('LegAL1', (6.9, -2.1, 6.3), (7.4, -2.6, 2.1)), 'LegAL3': ('LegAL2', (7.4, -2.6, 2.1), (7.4, -2.7, 0)),
 'LegBL1': ('Body', (4.6, .7, 5.4), (7.9, 1.0, 6.9)), 'LegBL2': ('LegBL1', (7.9, 1.0, 6.9), (9.3, 1.3, 2.8)), 'LegBL3': ('LegBL2', (9.3, 1.3, 2.8), (9.7, 1.5, 0)),
 'LegCL1': ('Body', (3.9, 2.4, 5.4), (6.6, 4.2, 6.6)), 'LegCL2': ('LegCL1', (6.6, 4.2, 6.6), (8.0, 5.2, 2.7)), 'LegCL3': ('LegCL2', (8.0, 5.2, 2.7), (8.4, 5.6, 0)),
 **{'Wave' + 'ABCDE'[i]: (None, ((i - 2) * 2.8, -11, 0), ((i - 2) * 2.8, -11, 1)) for i in range(5)}}, gait='scuttle')
m.flat = .004
one = lambda n: {n: 1.0}
lerp = lambda a, b, t: A(*a) * (1 - t) + A(*b) * t

# ---------- панцирь: широкий купол с валиком по краю ----------
b = Body()
b.ball('Body', (0, .5, 5.8), (4.9, 3.5, 1.9), k=.3).ball('Body', (0, .8, 6.6), (4.0, 2.9, 1.75), k=.7).ball('Body', (0, -1.6, 5.5), (3.4, 2.3, 1.5), k=.6)
b.ball('Body', (4.1, -.6, 5.7), (1.25, 1.6, 1.15), k=.5).ball('Body', (1.15, -2.7, 7.0), (.85, .85, .7), k=.4)
b.carve((0, -4.1, 5.25), (1.5, .8, .5), k=.25)
V, F = b.mesh((0, -5, 3), (6.4, 5, 9.4), .13, 1150); V, F = b.tidy(V, F); m.body(V, F, [one('Body')] * len(V), 'Main')
def hit(o, d, far=16):
    o, d = A(*o), unit(A(*d)); T = np.linspace(0, far, 320); h = b.field(o + d * T[:, None]); j = np.argmax(h < 0)
    if not (h < 0).any(): return None, None
    p = o + d * T[j]; e = np.eye(3) * .08; q = np.concatenate([p + e, p - e]); f = b.field(q); return p, unit(f[:3] - f[3:])
m.under('Cream', [(-4.4, 5.2), (-3.4, 5.0), (-2.2, 5.35), (-1, 5.0), (.2, 5.3), (1.4, 5.0), (2.6, 5.4), (4.4, 5.1)], (0, 6))
m.under('Light', [(-4.4, 5.75), (-3.2, 5.6), (-2.0, 5.95), (-.8, 5.6), (.4, 5.9), (1.6, 5.55), (2.8, 5.9), (4.4, 5.6)], (0, 6), only=('Main',))
for x, y, s in ((2.9, -1.5, .5), (3.7, -.2, .42), (2.0, -2.2, .34), (3.2, .4, .3)): m.poly('Deep', [(x - s, y), (x - s * .4, y + s * .7), (x + s * .6, y + s * .6), (x + s, y - s * .1), (x + s * .1, y - s * .7)], 'top', near=6.2, only=('Main',))      # пятна
for i, a in enumerate((26, 48, 72, 98)):       # зубцы по краю панциря, тупые
    t = math.radians(a); p, n = hit((9 * math.sin(t), .5 - 7 * math.cos(t), 6.0), (-math.sin(t), .78 * math.cos(t), 0)); m.lock([p - n * .3, p + n * .35 + A(0, 0, .1), p + n * .75 + A(0, 0, .28)], .52, .42, (0, 0, 1), ['Main', 'Light'], 'Body', 'rim', n=3, sides=6, border=.5, prof=lambda s: 1 - .5 * s)

# ---------- корона: каменное гнездо и кристаллы ----------
rock = lambda x, y, z, s, turn, bn, h=1.0, mir=True: m.rock([(math.cos(k * 1.047 + turn) * (1 + .16 * (k % 2)), .9 * math.sin(k * 1.047 + turn) * (1 + .12 * ((k + 1) % 2))) for k in range(6)], h, (x, y, z), (12 * math.sin(turn * 3), 14 * math.cos(turn * 2), 0), bn, 'rocks', ('RockD', 'Rock', 'Rock'), s, mirror=mir)
rock(1.0, -.7, 7.9, 1.05, .2, 'Body', .8); rock(2.7, -.2, 7.4, 1.1, 1.1, 'Body', .8); rock(3.3, 1.4, 6.9, 1.1, 2.0, 'Body', .9); rock(2.2, 2.9, 6.8, 1.1, .6, 'Body', .9); rock(0, 3.2, 7.0, 1.2, 1.4, 'Body', 1.0, False)
cr = lambda at, d, l, w, bn, c=('TealD', 'TealL'), mir=True, spin=0., s=6: m.crystal(at, d, l, w, c, bn, 'crystal', s, .66, mir, spin)
def gem(at, d, l, w, bn, cols=('TealD', 'Teal', 'TealL'), mir=True, spin=0.):      # крупный кристалл: три пояса цвета и скошенная макушка
    d = unit(A(*d)); x = unit(np.cross(d, A(.3, 1, .2))); u = np.cross(d, x); o = A(*at); ring = lambda t, k, sk=0: [o + d * l * (t + sk * math.cos(2 * math.pi * j / 6 + spin)) + (x * math.cos(2 * math.pi * j / 6 + spin) + u * math.sin(2 * math.pi * j / 6 + spin)) * w * k for j in range(6)]
    m.loft([ring(-.1, .7), ring(.3, .92), ring(.72, 1.0, .05), [o + d * l + x * w * .3]], list(cols), [one(bn)] * 4, 'crystal', mirror=mir)
gem((0, .9, 7.6), (0, .1, 1), 7.0, 1.3, 'Crys', mir=False); gem((.95, .3, 7.6), (.24, -.12, 1), 4.3, .78, 'Crys', ('Pink', 'Pink', 'TealL'), False, .4); gem((-.9, 1.5, 7.6), (-.22, .2, 1), 5.0, .8, 'Crys', mir=False, spin=.7)
gem((2.1, 1.1, 7.2), (.42, .08, 1), 5.0, 1.0, 'Crys', spin=.3); gem((3.0, .7, 7.0), (.8, -.1, 1), 2.6, .62, 'Crys', ('Pink', 'Pink', 'TealL'), spin=.9); gem((2.7, 2.0, 7.0), (.7, .4, 1), 3.0, .66, 'Crys', spin=.1)
gem((1.4, 2.7, 7.0), (.2, .6, 1), 2.8, .66, 'Crys', ('Rock', 'TealD', 'Teal'))
for at, d, l in (((1.7, -.7, 8.1), (.25, -.5, 1), 1.1), ((3.9, .5, 7.2), (1, -.1, .8), 1.0), ((3.4, 2.5, 7.0), (.9, .7, .8), 1.0)): m.crystal(at, d, l, .26, ('Glow', 'Glow'), 'Body', 'crystal', 5, .6)

# ---------- ноги: сегменты с наколенниками ----------
def seg(bn, a, c, r, cols, border, bow=(0, 0, 0), sides=7, n=5, tip=False, sq=1.0):
    P = [A(*a), lerp(a, c, .5) + A(*bow), A(*c)]; m.pipe(P, r, cols, bn, 'leg', n=n, sides=sides, border=border, zig=.1, tip=tip, mirror=True, squash=sq)
def cap(c, r, bn, col='Deep'):       # наколенник: гранёная шапка
    c = A(*c); G = [[c + A(math.cos(q * math.pi / 3.5), math.sin(q * math.pi / 3.5), 0) * r * k + A(0, 0, z * r) for q in range(7)] for k, z in ((.86, -.5), (1.12, 0), (.8, .62))]; m.loft(G + [[c + A(0, 0, .9 * r)]], [col, col, 'Main'], [one(bn)] * 4, 'round_knee')
seg('LegAL1', (3.7, -1.0, 5.6), (6.9, -2.1, 6.25), lambda s: 1.0 + .35 * math.sin(math.pi * min(1, s * .8 + .1)), ['Light', 'Main'], (.35,), (0, 0, .35))
cap((6.95, -2.1, 6.35), 1.42, 'LegAL2')
seg('LegAL2', (6.95, -2.1, 6.4), (7.4, -2.6, 1.9), lambda s: 1.22 + .32 * math.sin(math.pi * s) ** 2 + .12 * s, ['Main', 'Light', 'Cream'], (.5, .8), (.35, 0, 0), sides=8)
def boot():        # хрустальный башмак: широкий, плоский снизу, по краю кристаллы
    c = A(7.4, -2.65, 0); ring = lambda r, z, w=0, n=9: [c + A(r * (1 + w * (k % 2)) * math.cos(2 * math.pi * k / n), 1.06 * r * (1 + w * (k % 2)) * math.sin(2 * math.pi * k / n), z) for k in range(n)]
    m.loft([ring(1.25, 2.3), ring(1.62, 2.05), ring(1.66, 1.7), ring(1.5, 1.5)], ['Gold'], [one('LegAL3')] * 4, 'boot'); m.loft([ring(1.46, 1.75), ring(1.9, .75, .05), ring(1.98, .12, .06), ring(1.7, 0)], ['TealD', 'Teal', 'TealD'], [one('LegAL3')] * 4, 'boot')
    for a, l in ((-130, 1.7), (-80, 2.1), (-30, 1.8), (35, 1.5)): t = math.radians(a); d = A(math.cos(t), math.sin(t), 0); m.crystal(c + d * 1.62 + A(0, 0, .1), d * .12 + A(0, 0, 1), l, .46, ('Teal', 'TealL'), 'LegAL3', 'crystal', 5, .55)
boot()
for q, (a, k, c, e) in {'B': ((4.5, .7, 5.4), (7.9, 1.0, 6.9), (9.3, 1.3, 2.7), (9.75, 1.5, 0)), 'C': ((3.7, 2.3, 5.4), (6.6, 4.2, 6.6), (8.0, 5.2, 2.6), (8.45, 5.65, 0))}.items():
    seg(f'Leg{q}L1', a, k, lambda s: .62 + .22 * math.sin(math.pi * s), ['Light', 'Main'], (.4,), (0, 0, .4), sides=6, n=4)
    cap(k, .86, f'Leg{q}L2'); seg(f'Leg{q}L2', k, c, lambda s: .74 - .1 * s + .12 * math.sin(math.pi * s), ['Main', 'Light'], (.6,), (.4, 0, .2), sides=6, n=4)
    seg(f'Leg{q}L3', lerp(k, c, .96), e, lambda s: .72 - .34 * s, ['Gold', 'Rock'], (.25,), (.1, 0, 0), sides=6, n=3)

# ---------- клешни-кулаки ----------
seg('ArmL1', (2.9, -2.5, 5.7), (4.9, -4.2, 6.45), lambda s: .62 + .24 * s, ['Light', 'Main'], (.4,), (.1, 0, -.1), sides=6, n=4); cap((4.9, -4.2, 6.5), .95, 'ArmL2')
seg('ArmL2', (4.9, -4.2, 6.4), (5.2, -4.8, 8.3), lambda s: .8 + .12 * s, ['Main', 'Gold'], (.7,), (.15, 0, 0), sides=7, n=4)
c = Body(); c.ball('ClawL', (5.25, -4.95, 9.7), (1.6, 1.15, 1.75), k=.3).ball('ClawL', (5.7, -5.0, 10.9), (.98, .86, 1.35), rot=(0, 10, 0), k=.5).ball('ClawL', (5.3, -5.0, 12.05), (.55, .55, .75), rot=(0, -26, 0), k=.4).carve((4.35, -5, 11.4), (.75, 1.6, 1.15), k=.2)
V, F = c.mesh((3.0, -6.6, 7.6), (7.6, -3.4, 13.2), .12, 520)
if V[:, 0].mean() < 0: V, F = V * A(-1, 1, 1), [f[::-1] for f in F]      # mesh оставляет одну из двух половин, нужна левая
for sx in (1, -1):
    q = V * A(sx, 1, 1)
    for f in F: z = V[list(f)][:, 2].mean() + .12 * math.sin(f[0] * 2.4); m.body(q, [f if sx > 0 else f[::-1]], [one(side('ClawL', sx < 0))] * len(V), 'Cream' if z > 11.85 else 'Light' if z > 11.1 else 'Main', 'claw')
m.pipe([(4.4, -4.95, 9.4), (3.35, -5.05, 10.5), (4.35, -5.0, 11.9)], lambda s: .72 - .06 * s if s < .75 else .67 - 1.1 * (s - .75), ['Main', 'Light', 'Cream'], 'PinchL', 'pinch', n=6, sides=7, border=(.5, .8), zig=.06, tip=True, mirror=True)
for x, z in ((4.98, 10.55), (4.95, 11.15)): m.lock([(x + .15, -5, z), (x - .15, -5, z + .02), (x - .4, -5, z + .05)], .24, .22, (0, 0, 1), ['Cream'], 'ClawL', 'teeth', n=2, sides=5, w0=1)
for dx, dz, s in ((.7, 9.6, .34), (.1, 9.0, .28), (1.0, 10.5, .26)): m.lock([(5.1 + dx, -5.75, dz), (5.1 + dx, -6.0, dz), (5.1 + dx, -6.04, dz)], s, s, (0, 0, 1), ['Deep'], 'ClawL', 'spots', n=2, sides=6, w0=1)

# ---------- морда ----------
def ballm(c, r, col, bn, group, n=(6, 10), rot=(0, 0, 0), mirror=True):
    R = rotm(*rot); r = A(*(r if hasattr(r, '__len__') else (r, r, r))); G = []
    for i in range(n[0] + 1):
        a = math.pi * i / n[0]; y, k = -math.cos(a), math.sin(a)
        G.append([A(*c) + (A(0, y, 0) * r) @ R.T] if k < 1e-6 else [A(*c) + (A(k * math.cos(2 * math.pi * j / n[1]), y, k * math.sin(2 * math.pi * j / n[1])) * r) @ R.T for j in range(n[1])])
    m.loft(G, [col] if isinstance(col, str) else col, [one(bn)] * len(G), group, mirror=mirror)
m.pipe([(1.1, -2.7, 6.9), (1.0, -3.3, 8.3), tuple(EYE - A(0, -.1, .35))], lambda s: .46 - .1 * s, ['Main', 'Light'], [('Body', 0), ('StalkL', .3)], 'stalk', n=5, sides=7, border=(.55,), zig=.06, tip=False, mirror=True)
D = unit(A(.2, -1, -.02)); X = unit(np.cross(A(0, 0, 1), D)); U = np.cross(D, X)
ballm(EYE, ER, 'White', 'StalkL', 'eye', (7, 11), (0, 0, 11))
disc = lambda k, a0, x=0, z=0, n=10: [[EYE + (D * math.cos(g) + (X * math.cos(a) + U * math.sin(a)) * math.sin(g) + X * x + U * z) * ER * k for a in np.arange(n) * 2 * math.pi / n] for g in np.radians([a0, a0 * .5])] + [[EYE + (D + X * x + U * z) * ER * k]]
m.loft(disc(1.04, 40), ['Dark'], [one('EyeL')] * 3, 'eye'); m.loft(disc(1.09, 14, -.22, .26, 6), ['Glow'], [one('EyeL')] * 3, 'eye'); m.loft(disc(1.1, 7, .24, -.22, 5), ['Glow'], [one('EyeL')] * 3, 'eye')
m.loft([[EYE + (X * math.cos(a) + D * math.sin(a) * math.sin(g) + U * (math.sin(a) * math.cos(g))) * (ER + .12) for a in np.linspace(0, math.pi, 9)] for g in np.radians([-92, -60, -28, 4, 24])], ['Main', 'Main', 'Main', 'Deep'], [one('LidL')] * 5, 'eye')
m.lock([(.72, -4.2, 10.15), (1.4, -4.35, 10.62), (2.35, -3.85, 10.4)], .3, .24, (.1, -.5, .85), ['Rock', 'Teal'], 'BrowL', 'brow', n=5, sides=6, border=.66, w0=.7, peak=.35)      # каменные брови с хрустальным кончиком
ballm((0, -3.55, 5.2), (1.25, .55, .5), 'Dark', 'Body', 'mouth', (5, 10), mirror=False); m.lock([(0, -3.3, 5.0), (0, -3.9, 5.1), (0, -4.05, 4.95)], .6, .16, (0, 0, 1), ['Pink'], 'Jaw', 'mouth', n=3, sides=6, mirror=False)
j = Body(); j.ball('Jaw', (0, -3.45, 4.62), (1.3, .8, .42), rot=(-8, 0, 0)); VJ, FJ = j.mesh((0, -4.7, 4.0), (1.7, -2.4, 5.3), .1, 120); m.body(VJ, FJ, [one('Jaw')] * len(VJ), 'Cream', 'jaw')
for p, w in (([(.12, -4.1, 5.85), (1.0, -4.75, 5.95), (2.25, -4.35, 5.0)], .5), ([(.3, -4.15, 5.6), (.9, -4.6, 5.45), (1.6, -4.45, 4.55)], .38)): m.lock(p, w, .3, (0, -1, .5), ['Light', 'Cream'], 'MustL', 'must', n=5, sides=6, border=.55, zig=.08, w0=.7, peak=.4)       # усы сенсея

# ---------- волна на дороге: вздыбленная плита, по гребню кристаллы ----------
for i in range(5):
    bn = 'Wave' + 'ABCDE'[i]; cx = (i - 2) * 2.8; xs = np.linspace(-1.42, 1.42, 6); G = []
    for q, x in enumerate(xs): z = .74 + .12 * math.sin(q * 2.3 + i * 1.9); k = .1 * math.sin(q * 3.1 + i); G.append([A(cx + x, -11 + y + k, zz) for y, zz in ((1.5, -.35), (.95, .18), (.2, z * .8), (-.42, z), (-.62, z * .72), (-.42, .1), (-.5, -.35))])
    n0 = len(m.t); m.loft(G, ['Floor'], [one(bn)] * 6, 'round_wave', mirror=False)
    for t in m.t[n0:]:
        if t[1][:, 1].mean() < -11.35: t[0] = 'Rock'      # крутой передний скат тёмный: волну видно издалека
    for q, (x, l, lean) in enumerate(((-1.05, .62, -.2), (-.3, .78, .1), (.42, .66, -.05), (1.1, .74, .22))): m.crystal((cx + x, -11.3 + .1 * (q % 2), .5), (lean, -.42, 1), l, .24, ('Glow', 'Glow') if q % 2 else ('Teal', 'TealL'), bn, 'crystal', 5, .5, mirror=False, spin=q)
from collections import Counter; print(Counter(t[3] for t in m.t).most_common())
print('ТРЕУГОЛЬНИКОВ', len(m.t), 'КОСТЕЙ', len(m.bones))
import os
if os.environ.get('ONLY'): m.t = [t for t in m.t if not any(k.startswith('Wave') for w in t[2] for k in w)]
shots(m, face=(A(0, -3.6, 7.4), 4.0))
