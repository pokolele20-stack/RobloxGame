"""Магмовый бегемот, великан мира лавы. Лежит в лавовом озере: над лавой только глаза, уши, ноздри и дымящая сопка на спине. Встаёт, прыгает бомбочкой, брызги ложатся кляксами на дорогу.
Наброски силуэта: А) стоящий зверь боком, как в зоопарке (обычный бегемот, ничего своего), Б) вылезшая из озера пасть во весь кадр (не видно тела и прыжка), В) шар на коротких ножках: морда-чемодан шире лба,
глаза и уши торчком на макушке, на спине остывшая корка с трещинами и маленькая сопка с дымком. Взят В: в воздухе это круглая бомбочка, в озере узнаётся по двум глазам и сопке.
Главное: 1) морда-чемодан, четыре толстых зуба, розовая пасть; 2) базальтовая корка с горящими щелями и сопка, она пыхает, когда он выдыхает; 3) круглое пузо, которое трясётся.
Lake озеро, Wave1..4 языки всплеска, Swell круговая волна, DropA..E капли в воздухе, PudA..E лужи на дороге: стоят в мире отдельно от тела, их двигает src/client/giants/lava.luau."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from giant_kit import *
EYE = A(1.62, -5.3, 8.05); ER = .86
far = lambda i: 7.2 + i * 2.9      # капли и лужи в покое лежат в ряд перед мордой, чтобы коробка сетки накрывала дорогу
bones = {'Body': (None, (0, 1.0, 4.4), (0, 2, 4.4)), 'Hip': ('Body', (0, 2.8, 4.3), (0, 4.5, 4.2)), 'Chest': ('Body', (0, -1.4, 4.7), (0, -2.8, 4.9)), 'Head': ('Chest', (0, -3.5, 5.6), (0, -6, 5.8)), 'Jaw': ('Head', (0, -5.2, 4.1), (0, -7.6, 3.4)),
 'EyeL': ('Head', tuple(EYE), tuple(EYE + A(0, -.5, 0))), 'LidL': ('Head', tuple(EYE), tuple(EYE + A(0, -.5, 0))), 'BrowL': ('Head', (1.6, -5.4, 9.0), (2.4, -5.2, 9)), 'EarL': ('Head', (1.75, -3.7, 8.1), (2.4, -3.5, 9.2)), 'CheekL': ('Head', (2.5, -6.8, 5.2), (3.2, -7, 5.2)), 'NoseL': ('Head', (1.3, -8.6, 6.6), (1.3, -9, 7.2)),
 'BellyC': ('Body', (0, -.3, 2.4), (0, -.3, 1.4)), 'FlankL': ('Body', (3.2, 1.0, 3.8), (4.4, 1, 3.8)), 'Tail': ('Hip', (0, 5.7, 4.6), (0, 6.9, 4.0)),
 'LegFL1': ('Chest', (2.3, -2.0, 3.2), (2.5, -2.2, 1.5)), 'LegFL2': ('LegFL1', (2.5, -2.2, 1.6), (2.5, -2.5, .3)), 'LegBL1': ('Hip', (2.4, 3.6, 3.2), (2.6, 3.7, 1.5)), 'LegBL2': ('LegBL1', (2.6, 3.7, 1.6), (2.6, 3.4, .3)),
 'Lake': (None, (0, 1, 0), (0, 1, 1)), **{f'Wave{i + 1}': (None, (3.9 * math.sin(q), 1 - 3.9 * math.cos(q), 0), (3.9 * math.sin(q), 1 - 3.9 * math.cos(q), 1)) for i in range(4) for q in [i * math.pi / 2 + .3 + math.pi / 8]}, 'Swell': (None, (0, 1, 0), (0, 1, 1)), **{f'{k}{c}': (None, (x, -far(i) - 6, 1.6 if k == 'Drop' else 0), (x, -far(i) - 6, 2.6)) for k, x in (('Drop', -2.2), ('Pud', 2.2)) for i, c in enumerate('ABCDE')}}
m = Model('giant_hippo', dict(Main='#dc6f9d', Deep='#b14a83', Belly='#ffc9a8', Muz='#ffa9b8', Rock='#654261', RockD='#432b46', RockL='#9a6f86', White='#fffaf0', Iris='#ffb52a', Dark='#260f22', Mouth='#8e1740', Pink='#ff7d86', Tooth='#fff3cf', Glow='#ffffff', GlowLava='#ff8a1e', GlowHot='#ffd23e'), bones, gait='walk')
m.flat = .004

# ---------- туша ----------
b = Body()
b.ball('Body', (0, 1.0, 4.5), (4.0, 4.0, 3.75), k=.9).ball('Hip', (0, 3.5, 4.3), (3.5, 2.9, 3.35), k=1.0).ball('Chest', (0, -1.8, 4.7), (3.3, 2.5, 3.2), k=1.0).ball('BellyC', (0, .2, 2.7), (3.35, 3.7, 2.2), k=.9).ball('FlankL', (2.7, 1.0, 3.7), (1.75, 3.2, 2.3), k=.9)
for n, y in (('LegF', -2.1), ('LegB', 3.6)): b.ball(n + 'L1', (2.35, y, 2.7), (1.55, 1.6, 1.7), k=.8).limb(n + 'L1', (2.5, y, 2.4), (2.55, y, 1.3), 1.42, 1.28, .5).ball(n + 'L2', (2.55, y - .15, .75), (1.42, 1.5, .8), k=.35)
b.ball('Head', (0, -4.7, 6.3), (2.6, 2.2, 2.1), k=.8).ball('Head', (0, -6.0, 5.9), (2.4, 2.0, 1.5), (10, 0, 0), k=.8)
b.ball('Head', (0, -7.7, 5.35), (2.75, 1.75, 1.35), (6, 0, 0), k=.7).ball('Head', (0, -8.55, 5.45), (1.7, 1.05, 1.1), k=.6).ball('CheekL', (1.75, -7.6, 5.15), (1.6, 1.7, 1.4), k=.8).ball('Head', (1.62, -5.05, 7.85), (.98, 1.05, .85), k=.4).ball('NoseL', (1.35, -8.45, 6.35), (.72, .7, .55), (-14, 0, 0), k=.35)
b.carve((0, -7.6, 3.55), (2.6, 3.0, .75), k=.2).slab((0, 0, .03), (0, 0, -1), .06)
V, F = b.mesh((0, -10, -.3), (5.2, 7, 10.2), .17, 1800); V, F = b.tidy(V, F); m.body(V, F, b.weights(V, .5), 'Main')
m.poly('Belly', [(-1.9, 0), (1.9, 0), (2.4, 2.4), (2.2, 4.4), (1.2, 5.4), (-1.2, 5.4), (-2.2, 4.4), (-2.4, 2.4)], 'front', far=-2.0, near=-4.6, both=False)
m.under('Belly', [(-3.6, 2.6), (-2.4, 2.9), (-.6, 2.4), (.8, 2.1), (2.2, 2.3), (4.4, 1.8)], (0, 1.7))
m.poly('Muz', [(-10, 3), (-10, 6.1), (-8.9, 6.45), (-7.2, 5.9), (-5.9, 4.9), (-5.5, 3)], 'side')      # светлая морда
for y, z, s in ((-1.2, 5.8, .6), (.2, 4.6, .45), (3.9, 5.2, .55), (4.6, 3.8, .5), (2.4, 3.4, .4)): m.poly('Deep', [(y - s, z), (y - s * .3, z + s * .7), (y + s * .7, z + s * .5), (y + s, z - s * .2), (y + .1, z - s * .6)], 'side', near=1.8, only=('Main',))
for n, y in (('F', -2.1), ('B', 3.6)):      # ногти
    for i, a in enumerate((-34, 2, 38)): t = math.radians(a); d = A(math.sin(t), -math.cos(t), 0); p = A(2.55, y - .15, .1) + d * 1.3; m.lock([p - d * .2 + A(0, 0, .5), p + d * .25 + A(0, 0, .42), p + d * .3 - A(0, 0, .08)], .36, .24, tuple(d), ['RockD'], f'Leg{n}L2', 'nail', n=3, sides=6, w0=.8, peak=.3)
# ---------- корка на спине: плиты базальта, между ними горит ----------
wt = lambda p: b.weights(p[None], .6)[0]
def crack(P, w, col='GlowLava'):      # трещина: лента на теле вдоль ломаной
    q = []
    for x, y in P: p, n = hit(b, (x, y, 14), (0, 0, -1), 14); q.append((p, n))
    for i in range(len(q) - 1):
        (a, n), (c, k) = q[i], q[i + 1]; d = unit(c - a); s = unit(np.cross(d, n)) * w; R = [[p + s * u + e * h for u, h in ((-1, -.05), (-.7, .1), (.7, .1), (1, -.05))] for p, e in ((a - d * .1, n), (c + d * .1, k))]; m.loft(R, [col], [wt(a), wt(c)], 'crack', mirror=False)
ro = np.random.default_rng(3)
SL = [(x * 1.62 + (.8 if j % 2 else 0), -2.6 + j * 1.55) for j in range(6) for x in range(-2, 3)]
for i, (x, y) in enumerate(SL):
    if abs(x) > 3.1 or (abs(x) < 1.0 and .6 < y < 2.6) or (y < -2 and abs(x) > 1.8) or (y > 4.8 and abs(x) > 2.3): continue
    p, n = hit(b, (x, y, 14), (0, 0, -1), 14)
    if p is None or n[2] < .3: continue
    X = unit(np.cross(A(0, 1, 0), n)); Y = np.cross(n, X); k = 5 + i % 2; R = [(1.0 + .22 * ro.uniform(-1, 1)) * (.86, .84)[j % 2] for j in range(k)]; ph = ro.uniform(0, 6)
    g = lambda q, h: [p + (X * math.cos(ph + 2 * math.pi * j / k) * .92 + Y * math.sin(ph + 2 * math.pi * j / k) * .88) * R[j] * q + n * h for j in range(k)]; m.loft([g(1, -.3), g(1.0, .22), g(.68, .46 + .16 * (i % 3))], ['RockD', 'Rock'] if i % 3 else ['RockD', 'RockL'], [wt(p)] * 3, 'plate', mirror=False)
for P in ([(-2.4, -2.0), (-1.2, -1.1), (-.2, -1.9), (1.0, -1.0), (2.3, -1.5)], [(-3.0, .3), (-1.7, .5), (-1.4, 2.0), (-2.5, 3.2), (-1.4, 4.3)], [(3.0, .1), (1.8, .8), (1.6, 2.2), (2.7, 3.0), (1.5, 4.5)], [(-1.4, 3.6), (0, 3.1), (1.2, 3.8), (.3, 5.2)]): crack(P, .3)
c0 = A(0, 1.6, 7.75); cr = lambda r, z, q=.0: [c0 + A(r * (1 + q * (-1) ** j) * math.cos(2 * math.pi * j / 9), r * (1 + q * (-1) ** j) * math.sin(2 * math.pi * j / 9), z + .1 * (j % 3)) for j in range(9)]      # сопка
m.loft([cr(1.75, -.2, .06), cr(1.2, .8, .08), cr(.82, 1.7, .05), cr(.6, 1.72), cr(.5, 1.35)], ['Rock', 'RockL', 'RockD', 'RockD'], [one('Body')] * 5, 'cone', mirror=False); m.loft([cr(.62, 1.42), [c0 + A(0, 0, 1.6)]], ['GlowHot'], [one('Body')] * 2, 'cone', mirror=False)
for a, L in ((20, 1.5), (150, 1.2), (265, 1.7)):      # потёки
    t = math.radians(a); d = A(math.cos(t), math.sin(t), 0); m.lock([c0 + d * .55 + A(0, 0, 1.75), c0 + d * .95 + A(0, 0, 1.75 - L * .4), c0 + d * (1.12 + .3 * (L - 1)) + A(0, 0, 1.72 - L)], .27, .14, tuple(d), ['GlowLava'], 'Body', 'cone', n=4, sides=5, w0=.9, peak=.3, mirror=False)
# ---------- голова ----------
eye(m, EYE, ER, (.38, -1, .06), skin=('Main', 'Deep'), lid=14)
m.lock([(.8, -5.75, 8.95), (1.6, -5.95, 9.35), (2.6, -5.3, 9.05)], .34, .3, (.1, -.5, .85), ['Rock', 'RockD'], 'BrowL', 'brow', n=5, sides=6, w0=.7, peak=.4, border=.7)
m.lock([(1.7, -3.7, 7.95), (2.2, -3.75, 8.8), (2.75, -3.55, 9.5)], .62, .3, (.1, -1, 0), ['Main', 'Deep'], 'EarL', 'ear', n=5, sides=6, w0=.6, peak=.55, border=.8); m.lock([(1.85, -3.98, 8.25), (2.22, -4.02, 8.8), (2.58, -3.82, 9.2)], .36, .12, (.1, -1, 0), ['Pink'], 'EarL', 'ear', n=4, sides=5, w0=.6, peak=.5)
ball(m, (0, -9.12, 5.2), (.62, .42, .95), 'Muz', 'Head', 'pad', (5, 9), (-8, 0, 0), mirror=False)      # подушечка посередине губы, закрывает шов
ball(m, (1.38, -8.88, 6.5), (.46, .3, .4), 'Dark', 'NoseL', 'nose', (4, 8), (-24, 0, 10))
# пасть: нёбо, язык, зубы-столбики
ball(m, (0, -7.1, 4.3), (2.35, 2.35, .5), 'Mouth', 'Head', 'mouth', (6, 12), mirror=False)
J = lump(m, 'Jaw', [(None, (0, -7.35, 3.15), (2.55, 1.95, .95), (4, 0, 0), .5), (None, (1.25, -8.0, 3.2), (1.35, 1.25, .85), (0, 0, 0), .5), (None, (0, -5.4, 3.5), (2.1, 1.4, 1.0), (0, 0, 0), .8)], (0, -10, 1.7), (3.4, -3.6, 5), .14, 300, 'Muz', 'jaw', cut=[((0, -7.3, 4.05), (2.05, 1.8, .5), (0, 0, 0), .12)])
ball(m, (0, -7.2, 3.72), (2.0, 1.8, .28), 'Mouth', 'Jaw', 'mouth', (5, 12), mirror=False); ball(m, (0, -6.9, 3.9), (1.15, 1.6, .36), 'Pink', 'Jaw', 'mouth', (6, 10), mirror=False)
flat = lambda s: 1 if s < .72 else .8
for x, y, h, r in ((1.75, -8.55, 1.5, .4), (.62, -9.0, .95, .3)): m.lock([(x, y, 3.6), (x * 1.03, y - .08, 3.6 + h * .5), (x, y, 3.6 + h)], r, r * .9, (0, -1, 0), ['Tooth'], 'Jaw', 'tooth', n=3, sides=7, prof=flat)
for x, y in ((1.25, -8.75), (2.15, -7.7)): m.lock([(x, y, 4.75), (x, y - .05, 4.3), (x, y, 3.95)], .33, .3, (0, -1, 0), ['Tooth'], 'Head', 'tooth', n=3, sides=6, prof=flat)
m.lock([(0, 5.7, 4.9), (0, 6.6, 4.9), (0, 7.3, 4.0)], .34, .3, (0, 0, 1), ['Main', 'RockD'], 'Tail', 'tail', n=5, sides=6, border=.6, zig=.12, mirror=False)
# ---------- озеро: лава, корка у берега, камни ----------
def ring(o, r, z, n, lump=.07, t=0.0): return [A(*o) + A(r * q * math.sin(a), -r * q * math.cos(a), z) for a in np.linspace(0, 2 * math.pi, n, endpoint=False) for q in [1 + lump * math.sin(3 * a + 1 + t) + lump * .7 * math.sin(5 * a + t)]]
O = (0, 1, 0); m.loft([ring(O, 9.6, -.4, 22), ring(O, 9.5, .34, 22), ring(O, 8.7, .55, 22), ring(O, 8.2, .1, 22)], ['RockD', 'Rock', 'RockD'], [one('Lake')] * 4, 'round_lake', mirror=False)
m.loft([ring(O, 8.6, .16, 22), ring(O, 6.2, .2, 22, .1, 1), ring(O, 3, .18, 22, .1), [A(0, 1, .2)]], ['GlowLava', 'GlowLava', 'GlowHot'], [one('Lake')] * 4, 'round_lake', mirror=False)
for i in range(11): a = i * 2 * math.pi / 11 + .2; k = .9 + .7 * ((i * 7) % 5) / 4; m.rock([(1.0 * math.cos(t) * (1 + .2 * (q % 2)), .8 * math.sin(t)) for q, t in enumerate(np.arange(5) * 2 * math.pi / 5)], 1.1, (9.1 * math.sin(a), 1 - 9.1 * math.cos(a), .25), (8 * (i % 3 - 1), 6, 50 * i), 'Lake', 'bank', ('RockD', 'Rock', 'RockL' if i % 3 == 0 else 'Rock'), k=k, mirror=False)
for i in range(7): a = i * 2.4; r = 4.6 + 2.6 * ((i * .618) % 1); q = lambda k, z: [A(r * math.sin(a), 1 - r * math.cos(a), z) + A(math.cos(t) * k * 1.1, math.sin(t) * k * .75, 0) for t in np.arange(6) * math.pi / 3 + i]; m.loft([q(.95, .1), q(.8, .32)], ['RockD', 'Rock'], [one('Lake')] * 2, 'crust', mirror=False)      # плавающая корка
TONGUE = (1.0, .72, 1.12, .8, .95, .7, 1.08, .84)
for i in range(8):      # восемь языков всплеска, по два на кость: каждая пара растёт сама, загибается наружу и кончается круглой каплей
    a = i * math.pi / 4 + .3; d = A(math.sin(a), -math.cos(a), 0); e = A(math.cos(a), math.sin(a), 0); c = A(0, 1, 0) + d * 3.9; h = 5.6 * TONGUE[i]; w = one(f'Wave{i // 2 + 1}'); G = []
    for r_, z, k in ((-.1, -.7, 1.55), (.2, .28, 1.3), (.85, .6, .78), (1.6, .8, .6), (2.4, .85, .84), (3.0, .74, .62)):
        n = unit(A(0, 0, 1) - d * .8 * z); G.append([c + d * (r_ + math.sin(t) * k * .62) + e * math.cos(t) * k * 1.15 + A(0, 0, z * h + math.sin(t) * k * .5 * z) for t in np.arange(6) * math.pi / 3])
    G.append([c + d * 3.25 + A(0, 0, .68 * h)]); m.loft(G, ['GlowLava', 'GlowLava', 'GlowLava', 'GlowHot', 'GlowHot', 'GlowHot'], [w] * 7, 'round_wave', mirror=False)
m.loft([ring(O, 5.6, -.5, 16, .03), ring(O, 6.0, .5, 16, .03), ring(O, 6.5, 1.0, 16, .03), ring(O, 7.0, .7, 16, .03), ring(O, 7.6, -.5, 16, .03)], ['GlowLava', 'GlowHot', 'GlowHot', 'GlowLava'], [one('Swell')] * 5, 'round_swell', mirror=False)      # круговая волна по озеру
# ---------- капли и лужи ----------
for i, c in enumerate('ABCDE'):
    o = A(-2.2, -far(i) - 6, 1.6); q = lambda r, z, t=0: [o + A(r * math.cos(a + t), r * math.sin(a + t), z) for a in np.arange(7) * 2 * math.pi / 7]
    # Клякса: мягкий круглый ком, чуть грушей, без хвоста. Рядом шарик помельче на перемычке.
    m.loft([[o - A(0, 0, 1.12)], q(.72, -.86), q(1.1, -.34, .2), q(1.16, .2, .4), q(.92, .76, .6), q(.5, 1.12, .8), [o + A(.05, 0, 1.26)]], ['GlowLava'], [one('Drop' + c)] * 7, 'round_drop', mirror=False)
    e = o + A(math.cos(i * 1.3) * 1.18, math.sin(i * 1.3) * 1.18, .55); m.loft([[e - A(0, 0, .52)]] + [[e + A(k * math.cos(t), k * math.sin(t), z) for t in np.arange(6) * math.pi / 3] for k, z in ((.44, -.26), (.44, .26))] + [[e + A(0, 0, .52)]], ['GlowLava', 'GlowHot', 'GlowHot'], [one('Drop' + c)] * 4, 'round_drop', mirror=False)
    o = A(2.2, -far(i) - 6, 0); rag = lambda a: 1 + .16 * math.sin(3 * a + i * 1.7) + .13 * math.sin(5 * a + i * 2.9) + .06 * math.sin(8 * a + i)      # рваный край, у каждой лужи свой
    blot = lambda r, z, l=1.0, n=15: [o + A(r * (1 + (rag(t) - 1) * l) * math.cos(t), r * (1 + (rag(t) - 1) * l) * math.sin(t), z) for t in np.arange(n) * 2 * math.pi / n]
    m.loft([blot(1.5, -.15), blot(1.46, .12), blot(1.24, .2)], ['RockD', 'Rock'], [one('Pud' + c)] * 3, 'round_pud', mirror=False); m.loft([blot(1.27, .16), blot(.8, .27, .7), [o + A(0, 0, .3)]], ['GlowLava', 'GlowHot'], [one('Pud' + c)] * 3, 'round_pud', mirror=False)
print('ТРЕУГОЛЬНИКОВ', len(m.t), 'КОСТЕЙ', len(m.bones))
if __name__ == '__main__': shots(m, face=(A(0, -6.4, 6.0), 4.6))
