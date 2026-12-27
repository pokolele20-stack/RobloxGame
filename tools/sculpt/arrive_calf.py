"""Овцебычок, житель обочины снежного мира. Дремлет под снежной шапкой; один такой решил, что обгонит сани.
Силуэт: копна до земли на коротких ногах, рожки баранкой набок, морда светлая. Снег на спине лежит шапкой и слетает.
Кости: Chest, Neck, Head, Jaw, EarL, HornL стоят в Head; юбка меха SkirtL и SkirtBL качается; LegFL, LegFL2, LegBL, LegBL2; Tail; Snow шапка; Drift сугроб, в который он влетает, стоит сам по себе."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from giant_kit import eye, ball
E_, R_ = A(.98, -4.55, 4.95), .42
m = Model('arrive_calf', dict(Main='#7a4630', Deep='#4d2a28', Light='#b3703f', Tuft='#e8b26a', Pale='#f7dfb8', PaleD='#d9ad83', Nose='#4a2433', Horn='#fff0d0', HornD='#8a6a58', Hoof='#3a2430', Snow='#f4faff', SnowD='#a9cbf0', White='#ffffff', Iris='#3b8f6a', Dark='#160f22', Tongue='#ff7f9c', Glow='#ffffff'), {
 'Body': (None, (0, 1.6, 3.2), (0, 0, 3.8)), 'Chest': ('Body', (0, -.4, 3.8), (0, -2.0, 4.2)), 'Neck': ('Chest', (0, -2.2, 4.4), (0, -3.3, 4.8)), 'Head': ('Neck', (0, -3.3, 4.9), (0, -5.4, 4.4)), 'Jaw': ('Head', (0, -4.3, 3.75), (0, -5.6, 3.4)),
 'EyeL': ('Head', tuple(E_), tuple(E_ + A(.1, -.3, 0))), 'LidL': ('Head', tuple(E_), tuple(E_ + A(.1, -.3, 0))), 'EarL': ('Head', (1.35, -3.5, 5.2), (2.3, -3.3, 4.9)),
 'SkirtL': ('Chest', (1.9, -1.4, 3.6), (2.2, -1.4, 1.2)), 'SkirtBL': ('Body', (1.95, 1.4, 3.4), (2.2, 1.4, 1.2)), 'LegFL': ('Chest', (1.15, -1.7, 2.7), (1.2, -1.7, 1.3)), 'LegFL2': ('LegFL', (1.2, -1.7, 1.35), (1.2, -1.8, .2)), 'LegBL': ('Body', (1.15, 2.4, 2.6), (1.2, 2.5, 1.3)), 'LegBL2': ('LegBL', (1.2, 2.5, 1.35), (1.2, 2.4, .2)),
 'Tail': ('Body', (0, 3.6, 3.9), (0, 4.4, 3.2)), 'Snow': ('Body', (0, .3, 5.8), (0, .3, 7.0)), 'Drift': (None, (0, 10, 0), (0, 10, 1))}, gait=None)
one = lambda n: {n: 1.0}
b = Body()
b.ball('Body', (0, 1.5, 3.7), (1.95, 2.2, 1.85), k=.7).ball('Chest', (0, -1.2, 4.15), (2.0, 1.9, 1.95), k=.8).ball('Neck', (0, -2.8, 4.55), (1.45, 1.3, 1.35), k=.6).ball('Head', (0, -3.95, 4.75), (1.3, 1.25, 1.2), k=.45).ball('Head', (0, -5.05, 4.15), (.92, .95, .8), k=.45)
for f, y in (('F', -1.7), ('B', 2.45)): b.limb(f'Leg{f}L', (1.1, y, 2.7), (1.2, y, 1.35), .75, .56, .4).limb(f'Leg{f}L2', (1.2, y, 1.35), (1.2, y - .05, .55), .54, .5, .2)
V, F = b.mesh((0, -6.4, .3), (2.6, 4.4, 6.8), .13, 1250); V, F = b.tidy(V, F); m.body(V, F, b.weights(V, .35), 'Main')
m.poly('Pale', [(-1.5, 3.0), (1.5, 3.0), (1.3, 4.6), (.6, 4.95), (-.6, 4.95), (-1.3, 4.6)], 'front', far=-4.65, both=False); m.poly('PaleD', [(-1.2, 3.1), (1.2, 3.1), (1.2, 3.55), (-1.2, 3.55)], 'front', far=-4.7, only=('Pale',), both=False)
m.poly('Nose', [(-.3, 4.25), (.3, 4.25), (.55, 4.7), (.35, 4.95), (-.35, 4.95), (-.55, 4.7)], 'front', far=-5.2, both=False)
m.loft([[A(x, y, z) for x, y, z in ((-.62, -4.5, 3.7), (.62, -4.5, 3.7), (.42, -5.75, 3.62), (-.42, -5.75, 3.62))], [A(x, y, z) for x, y, z in ((-.5, -4.5, 3.3), (.5, -4.5, 3.3), (.32, -5.55, 3.3), (-.32, -5.55, 3.3))]], ['Pale', 'PaleD'], [one('Jaw')] * 2, 'jaw', mirror=False)
m.lock([(0, -4.9, 3.72), (0, -5.5, 3.72), (0, -5.95, 3.5)], .28, .08, (0, 0, 1), ['Tongue'], 'Jaw', 'tongue', n=3, w0=.9, peak=.6, mirror=False)
eye(m, E_, R_, (.8, -.75, .06), skin=('Main', 'Deep'))
# рога: шлем и завитки
m.pipe([(.15, -3.85, 5.95), (1.5, -3.7, 6.2), (2.2, -3.9, 4.7), (2.75, -4.7, 5.5)], lambda s: .5 - .34 * s, ['HornD', 'Horn', 'HornD'], 'Head', 'horn', n=9, sides=6, border=(.28, .8), wave=.05, mirror=True)
m.lock([(1.25, -3.35, 5.0), (1.9, -3.1, 4.75), (2.45, -3.0, 4.3)], .34, .16, (0, .4, 1), ['Main', 'Light'], 'EarL', 'ear', n=3, border=.5)
for x, a in ((0, 0), (.42, .25)): m.lock([(x, -4.1, 6.05), (x + a, -4.95, 5.95), (x + a * 1.5, -5.15, 5.1)], .36, .2, (0, -.6, 1), ['Light', 'Tuft'], 'Head', 'fringe', n=4, border=.5, mirror=x > 0)
# юбка: длинные пряди в три тона рядами
for bn, ys in (('SkirtL', (-3.0, -2.35, -1.65, -.95, -.25)), ('SkirtBL', (.45, 1.15, 1.85, 2.55, 3.15))):
    for i, y in enumerate(ys):
        out = 1.0 - .22 * max(0, abs(y) - 2.2) / .9; j = (.12, -.1, .06)[i % 3]
        m.lock([(1.72 * out, y, 4.2), (2.35 * out, y + .1, 2.8), (2.2 * out, y + .15, 1.0 + j)], .56, .26, (1, 0, .1), ['Main', 'Deep'], bn, 'skirt', n=4, border=.62, zig=.1, peak=.45)
        m.lock([(1.5 * out, y + .3, 5.05), (2.15 * out, y + .4, 4.2), (2.4 * out, y + .5, 2.75 + j)], .5, .22, (1, 0, .3), ['Light', 'Main'], bn, 'skirt', n=4, border=.5, zig=.1, peak=.45)
for x in (0, .75): m.lock([(x, 3.3, 4.5), (x * 1.2, 4.05, 3.3), (x * 1.2, 3.75, 1.5)], .56, .24, (0, 1, .1), ['Main', 'Deep'], 'Body', 'skirt', n=4, border=.62, zig=.1, mirror=x > 0)
for x in (0, .62): m.lock([(x, -2.9, 3.7), (x * 1.3, -3.35, 2.7), (x * 1.2, -2.9, 1.5)], .5, .24, (0, -1, .1), ['Main', 'Deep'], 'Chest', 'skirt', n=4, border=.62, zig=.1, mirror=x > 0)
m.lock([(0, 3.5, 4.2), (0, 4.4, 4.0), (0, 4.75, 3.0)], .34, .28, (0, 0, 1), ['Light', 'Tuft'], 'Tail', 'tail', n=4, border=.55, mirror=False)
for y in (-1.7, 2.45): c = 'LegFL2' if y < 0 else 'LegBL2'; m.loft([[A(1.2 + r * math.cos(a), y - .08 + r * 1.1 * math.sin(a), z) for a in np.arange(7) * 2 * math.pi / 7] for r, z in ((.66, 0), (.6, .3), (.46, .62))], ['Hoof'], [one(c)] * 3, 'hoof')
# горб светлым седлом, поверх снежная шапка
for i, y in enumerate((-1.9, -1.0, 0, 1.0, 2.0)): m.lock([(0, y, 5.75 - .06 * abs(y)), (.05, y + .6, 6.35 - .05 * abs(y)), (0, y + 1.3, 5.9 - .1 * abs(y))], .62, .26, (0, 0, 1), ['Light', 'Tuft'], 'Body' if y > -.5 else 'Chest', 'saddle', n=4, border=.45, mirror=False)
rnd = np.random.default_rng(3); n = 10; ph = rnd.uniform(.9, 1.1, (4, n))
m.loft([[A(rx * ph[k][j] * math.cos(2 * math.pi * j / n), .3 + ry * ph[k][j] * math.sin(2 * math.pi * j / n), z - .16 * (rx * math.cos(2 * math.pi * j / n)) ** 2) for j in range(n)] for k, (rx, ry, z) in enumerate(((1.5, 2.2, 5.0), (1.75, 2.45, 5.6), (1.35, 1.9, 6.35), (.6, .9, 6.7)))], ['SnowD', 'Snow', 'Snow'], [one('Snow')] * 4, 'round_snow', mirror=False)
# сугроб: гребень набок, у подножия комья
rnd = np.random.default_rng(8); n = 13; ph = rnd.uniform(.9, 1.1, (5, n))
m.loft([[A(cx + rx * ph[k][j] * math.cos(2 * math.pi * j / n), 10 + cy + ry * ph[k][j] * math.sin(2 * math.pi * j / n), z + (0 if k in (0,) else (ph[k][j] - 1) * 2.2)) for j in range(n)] for k, (rx, ry, z, cx, cy) in enumerate(((5.6, 4.4, -.5, 0, 0), (4.9, 3.9, 1.5, .1, 0), (3.9, 3.0, 3.6, .4, .1), (2.5, 1.9, 5.3, .8, .2), (.9, .7, 6.3, 1.2, .3)))], ['SnowD', 'Snow', 'Snow', 'Snow', 'Snow'], [one('Drift')] * 5, 'drift', mirror=False)
for x, y, s in ((5.3, 7.4, 1.0), (-5.0, 8.4, 1.25), (-3.4, 6.2, .7), (4.4, 13.0, .9)): ball(m, (x, y, .3), (s, s, s * .85), 'Snow', 'Drift', 'round', (5, 7), mirror=False)
if __name__ == '__main__': shots(m)
