"""Тупик-рыболов, житель обочины снежного мира. Ходит гуськом с уловом, у дороги вечно не вовремя.
Силуэт: яйцо на оранжевых ластах, клюв-топор в полосах вполовину головы, хохолок набок.
Кости: WingL крылышки, LegL и FootL, Jaw нижняя половина клюва, Tuft хохолок, Fish рыба в клюве (улетает отдельно)."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from giant_kit import eye, ball
E_, R_ = A(.86, -1.12, 5.0), .4
m = Model('arrive_puffin', dict(Main='#2b3566', Deep='#1b2147', Light='#5868ad', Belly='#fbfdff', BellyD='#c9ddf5', Beak='#ff7a2e', BeakD='#d9402f', BeakY='#ffd04a', Slate='#4d6fa8', Foot='#ff8a3a', FootD='#d85a2a', White='#ffffff', Iris='#c9541f', Dark='#160f22', Fish='#7fc4e8', Glow='#ffffff'), {
 'Body': (None, (0, .1, 1.5), (0, 0, 2.8)), 'Chest': ('Body', (0, 0, 2.7), (0, -.1, 3.8)), 'Head': ('Chest', (0, -.05, 3.9), (0, -.2, 5.4)), 'Jaw': ('Head', (0, -1.2, 4.35), (0, -2.6, 4.3)), 'EyeL': ('Head', tuple(E_), tuple(E_ + A(.1, -.3, 0))), 'LidL': ('Head', tuple(E_), tuple(E_ + A(.1, -.3, 0))),
 'Tuft': ('Head', (0, .1, 6.0), (0, .9, 6.7)), 'WingL': ('Chest', (1.45, .1, 3.5), (2.2, .3, 1.8)), 'Tail': ('Body', (0, 1.25, 1.35), (0, 2.2, 1.0)), 'LegL': ('Body', (.72, .05, 1.2), (.78, -.05, .5)), 'FootL': ('LegL', (.78, -.05, .42), (.9, -1.3, .1)), 'Fish': ('Head', (0, -2.3, 4.4), (0, -2.3, 3.6))}, gait=None)
one = lambda n: {n: 1.0}
b = Body()
b.ball('Body', (0, .15, 1.95), (1.62, 1.5, 1.4), k=.6).ball('Chest', (0, -.12, 3.1), (1.42, 1.3, 1.35), k=.9).ball('Head', (0, -.12, 4.95), (1.22, 1.2, 1.15), k=.55).ball('Head', (0, -.75, 4.75), (.85, .75, .8), k=.4).ball('Tail', (0, 1.5, 1.35), (.7, .75, .45), rot=(-18, 0, 0), k=.5)
V, F = b.mesh((0, -2.2, 0), (2.4, 2.8, 6.6), .1, 1050); V, F = b.tidy(V, F); m.body(V, F, b.weights(V, .35), 'Main')
m.poly('Belly', [(-1.15, .75), (-.6, .3), (.6, .3), (1.15, .75), (1.32, 1.9), (1.05, 3.1), (.5, 3.7), (-.5, 3.7), (-1.05, 3.1), (-1.32, 1.9)], 'front', far=-.05, both=False)
m.poly('BellyD', [(-1.3, .3), (1.3, .3), (1.1, 1.1), (-1.1, 1.1)], 'front', far=-.05, only=('Belly',), both=False)
m.poly('Belly', [(-1.9, 4.2), (-.35, 4.0), (.45, 4.55), (.5, 5.05), (-.1, 5.55), (-.9, 5.6), (-1.9, 5.2)], 'side', near=.42)          # белая щека
for z, w in ((5.95, .5), (5.5, .42)): m.poly('Light', [(-.9, z - .22), (.6, z - .1), (.75, z + .12), (-.6, z + .12)], 'side', near=.2, only=('Main',))
# клюв: две половины, полосы поперёк
def half(up, bn):
    G, C = [], ['Slate', 'BeakY', 'Beak', 'BeakD', 'Beak', 'BeakD']
    for y, h, w in ((-1.0, 1.0, .52), (-1.45, 1.06, .5), (-1.62, 1.04, .46), (-2.05, .9, .38), (-2.3, .76, .32), (-2.7, .46, .2)):
        z0 = 4.62; k = 1 if up else -.62; G.append([A(-w, y, z0), A(-w * .8, y, z0 + h * k * .6), A(0, y, z0 + h * k), A(w * .8, y, z0 + h * k * .6), A(w, y, z0)])
    G.append([A(0, -3.0, 4.6 + (.04 if up else -.06))]); m.loft(G, C, [one(bn)] * 7, 'beak' + bn, mirror=False)
half(True, 'Head'); half(False, 'Jaw')
eye(m, E_, R_, (.75, -.8, .08), skin=('Belly', 'BellyD'))
for x, l, a in ((0, 1.25, 0), (.28, 1.0, .35), (-.26, .85, -.3)): m.lock([(x, .1, 5.9), (x + a, .5, 6.6), (x * 2 + a, 1.0 * l, 6.55 + .35 * l)], .22, .13, (0, 0, 1), ['Main', 'Light'], 'Tuft', 'tuft', n=4, border=.5, mirror=False)
# крылышки: три ряда перьев поверх лопасти
m.lock([(1.3, .1, 3.75), (2.0, .2, 3.0), (2.25, .45, 1.35)], .85, .24, (1, 0, .3), ['Main', 'Deep'], 'WingL', 'wing', n=5, sides=6, border=.55, zig=.12, peak=.4)
for i, (y, z) in enumerate(((-.35, 1.75), (.2, 1.45), (.75, 1.65))): m.lock([(1.95, y, z + 1.1), (2.35, y + .05, z + .5), (2.35, y + .2, z - .25)], .3, .14, (1, 0, .2), ['Deep', 'Light'], 'WingL', 'wing', n=3, border=.6)
for x in (0, .42): m.lock([(x, 1.5, 1.55), (x * 1.4, 2.1, 1.35), (x * 1.8, 2.75, 1.45)], .32, .14, (0, 0, 1), ['Main', 'Deep'], 'Tail', 'tail', n=3, border=.5, mirror=x > 0)
# ласты
m.pipe([(.72, .05, 1.1), (.78, -.02, .3)], lambda s: .27, ['Foot'], 'LegL', 'leg', n=3, sides=6, tip=False, mirror=True)
P = [(.78, .3, .1), (.25, -1.15, .1), (.62, -1.05, .1), (.88, -1.45, .1), (1.14, -1.02, .1), (1.6, -1.0, .1), (1.02, .2, .1)]; o = A(.82, -.35, .42)
m.loft([[A(*p) - A(0, 0, .1) for p in P], [A(*p) + A(0, 0, .1) for p in P], [(A(*p) * .45 + o * .55) for p in P]], ['FootD', 'Foot', 'Foot'], [one('FootL')] * 3, 'foot')
# рыба поперёк клюва
m.loft([[A(-1.35, -2.3, 4.45)], *[[A(x, -2.3 + r * .55 * math.cos(a), 4.45 + r * math.sin(a)) for a in np.arange(6) * math.pi / 3] for x, r in ((-1.0, .3), (-.3, .46), (.45, .38), (1.0, .16))], [A(1.2, -2.3, 4.45)]], ['Fish', 'Fish', 'BellyD', 'Fish', 'Fish'], [one('Fish')] * 6, 'fish', mirror=False)
m.lock([(1.0, -2.3, 4.45), (1.5, -2.3, 4.75), (1.75, -2.3, 5.1)], .28, .08, (0, 1, 0), ['Slate'], 'Fish', 'fish', n=2, mirror=False); m.lock([(1.0, -2.3, 4.45), (1.5, -2.3, 4.15), (1.75, -2.3, 3.8)], .28, .08, (0, 1, 0), ['Slate'], 'Fish', 'fish', n=2, mirror=False)
ball(m, (-1.0, -2.5, 4.55), .1, 'Dark', 'Fish', 'fish', (3, 5), mirror=False)
if __name__ == '__main__': shots(m)
