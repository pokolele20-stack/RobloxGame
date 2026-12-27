"""Горностай-перископ, житель обочины снежного мира. Живёт в сугробе с норой, при погоне выскакивает столбиком и машет варежкой.
Силуэт: белый столбик с большой мордой над снежным бубликом, хвост с чёрной кисточкой знаком вопроса.
Кости: Mound сугроб стоит на земле сам, Body ныряет в него; Spine, Neck, Head; ArmL и HandL; Tail, Tail2, Tail3; EarL."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from giant_kit import eye, ball
E_, R_ = A(.7, -1.2, 7.0), .45
m = Model('arrive_ermine', dict(Main='#fdf6ee', Deep='#d9bfae', Back='#c98a5a', BackD='#8f5a3f', Pale='#ffffff', Nose='#ff7f9c', Ear='#ffb3c4', Tip='#241a33', Snow='#f4faff', SnowD='#a9cbf0', Hole='#3d5a96', White='#ffffff', Iris='#2f7fd6', Dark='#160f22', Scarf='#e8434f', ScarfD='#a82a44', Glow='#ffffff'), {
 'Mound': (None, (0, 0, 0), (0, 0, 1)), 'Body': (None, (0, .1, .6), (0, .1, 2.4)), 'Spine': ('Body', (0, .1, 2.4), (0, 0, 4.2)), 'Neck': ('Spine', (0, 0, 4.4), (0, -.1, 5.6)), 'Head': ('Neck', (0, -.1, 5.7), (0, -.5, 7.6)), 'Jaw': ('Head', (0, -.95, 6.25), (0, -1.7, 6.1)),
 'EyeL': ('Head', tuple(E_), tuple(E_ + A(.1, -.3, 0))), 'LidL': ('Head', tuple(E_), tuple(E_ + A(.1, -.3, 0))), 'EarL': ('Head', (.72, .1, 7.6), (1.05, .2, 8.4)), 'ArmL': ('Spine', (.82, -.25, 4.3), (1.5, -.75, 3.1)), 'HandL': ('ArmL', (1.5, -.75, 3.1), (1.2, -1.8, 2.95)),
 'Tail': ('Body', (0, .9, 1.3), (0, 2.0, 2.4)), 'Tail2': ('Tail', (0, 2.0, 2.4), (0, 2.5, 3.9)), 'Tail3': ('Tail2', (0, 2.5, 3.9), (0, 1.9, 5.3)), 'Scarf': ('Neck', (.3, .75, 4.95), (.6, 1.6, 4.2))}, gait=None)
one = lambda n: {n: 1.0}
b = Body()
b.limb('Body', (0, .1, .5), (0, .15, 2.4), 1.0, 1.0, .5).limb('Spine', (0, .12, 2.5), (0, 0, 4.2), .98, .82, .6).limb('Neck', (0, 0, 4.4), (0, -.08, 5.5), .84, .92, .5).ball('Head', (0, -.15, 6.9), (1.42, 1.28, 1.12), k=.5).ball('Head', (0, -1.2, 6.5), (.72, .8, .52), k=.35).ball('Head', (.72, -.6, 6.42), (.6, .65, .55), k=.35)
b.limb('ArmL', (.78, -.2, 4.25), (1.5, -.75, 3.1), .42, .32, .3).limb('HandL', (1.5, -.75, 3.1), (1.22, -1.6, 2.98), .32, .28, .2)
V, F = b.mesh((0, -2.2, -.6), (2.2, 1.6, 8.2), .1, 1150); V, F = b.tidy(V, F); m.body(V, F, b.weights(V, .3), 'Main')
m.poly('Back', [(.1, -.6), (0, 4.4), (-.1, 5.6), (-.5, 6.9), (-1.0, 7.5), (-1.5, 8.4), (2.5, 8.4), (2.5, -.6)], 'side', only=('Main',))      # летняя спинка: на белом снегу его видно
m.poly('BackD', [(-.4, 1), (.4, 1), (.3, 8.4), (-.3, 8.4)], 'back', near=.3, only=('Back',), both=False)
ball(m, (0, -1.98, 6.72), (.28, .2, .2), 'Nose', 'Head', 'nose', (4, 6), mirror=False)
m.loft([[A(x, y, z) for x, y, z in ((-.3, -1.0, 6.2), (.3, -1.0, 6.2), (.2, -1.8, 6.14), (-.2, -1.8, 6.14))], [A(x, y, z) for x, y, z in ((-.22, -1.0, 6.02), (.22, -1.0, 6.02), (.14, -1.7, 5.98), (-.14, -1.7, 5.98))]], ['Deep'], [one('Jaw')] * 2, 'jaw', mirror=False)
eye(m, E_, R_, (.5, -1, .06), skin=('Main', 'Deep'))
m.lock([(.8, .1, 7.55), (1.2, .08, 8.05), (1.3, .14, 8.6)], .52, .2, (0, 1, 0), ['Back'], 'EarL', 'ear', n=4); m.lock([(.9, -.1, 7.7), (1.17, -.12, 8.05), (1.24, -.06, 8.4)], .33, .12, (0, 1, 0), ['Ear'], 'EarL', 'ear', n=3)
for z, y in ((6.45, -.45), (6.2, -.2)): m.lock([(1.2, y, z), (1.6, y + .15, z - .12), (1.9, y + .4, z - .3)], .26, .12, (0, 0, 1), ['Main', 'Pale'], 'Head', 'cheek', n=3, border=.5)
T = [(0, .8, 1.2), (0, 2.6, 1.6), (0, 3.2, 3.9), (0, 1.8, 5.2)]
m.pipe(T, lambda s: .34 + .16 * math.sin(math.pi * min(1, s * 1.1)), ['Back', 'Tip'], [('Tail', 0), ('Tail2', .38), ('Tail3', .7)], 'tail', n=10, sides=7, border=(.68,), zig=.12, tip=True)
for a in (0, 120, 240): a = math.radians(a); m.lock([(.2 * math.cos(a), 2.05, 5.0 + .2 * math.sin(a)), (.4 * math.cos(a), 1.7, 5.4 + .3 * math.sin(a)), (.25 * math.cos(a), 1.2, 5.65 + .3 * math.sin(a))], .24, .16, (1, 0, 0), ['Tip'], 'Tail3', 'tail', n=3, mirror=False)
# варежки и шарф: красное видно издали
ball(m, (1.2, -1.95, 2.95), (.5, .56, .46), 'Scarf', 'HandL', 'mitten', (6, 8)); ball(m, (.86, -1.85, 3.3), (.2, .26, .24), 'ScarfD', 'HandL', 'mitten', (4, 6))
G = [[A(r * math.cos(a), -.05 + r * .98 * math.sin(a), z) for a in np.arange(9) * 2 * math.pi / 9] for r, z in ((.74, 4.55), (1.04, 4.72), (1.04, 5.05), (.74, 5.24))]; m.loft(G, ['ScarfD', 'Scarf', 'Scarf'], [one('Neck')] * 4, 'scarf', mirror=False)
for x, l, c in ((.25, 1.5, 'Scarf'), (.62, 1.1, 'ScarfD')): m.lock([(x, .85, 4.9), (x + .2, 1.35, 4.5), (x + .3, 1.6, 4.9 - l)], .3, .12, (0, 1, 0), [c], 'Scarf', 'scarf', n=3, w0=.9, peak=.6, mirror=False)
# сугроб с норой: бублик, внутри темно
rnd = np.random.default_rng(4); n = 11; ph = rnd.uniform(.9, 1.12, (5, n))
G = [[A(r * ph[k][j] * math.cos(2 * math.pi * j / n), r * ph[k][j] * math.sin(2 * math.pi * j / n), z * (1 if k in (0, 4) else ph[k][j])) for j in range(n)] for k, (r, z) in enumerate(((3.7, -.5), (3.2, .75), (2.35, 1.45), (1.75, 1.2), (1.45, -.6)))]
tr = m.loft(G, ['SnowD', 'Snow', 'Snow', 'Hole'], [one('Mound')] * 5, 'mound', mirror=False)
for x, y, s in ((3.3, -1.2, .8), (-3.1, 1.6, .95), (-2.4, -2.6, .6)): ball(m, (x, y, .15), (s, s, s * .8), 'Snow', 'Mound', 'round', (5, 7), mirror=False)
if __name__ == '__main__': shots(m)
