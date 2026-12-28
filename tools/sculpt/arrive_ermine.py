"""Горностай-перископ, житель обочины снежного мира. Живёт в сугробе с норой, при погоне выскакивает столбиком и машет варежкой.
Силуэт: длинный тонкий бурый столбик с белой грудью (летняя шуба: белый на снегу терялся) над снежным бубликом, маленькие круглые уши, белый хвост с чёрной кисточкой знаком вопроса.
Кости: Mound сугроб стоит на земле сам, Body ныряет в него; Spine, Neck, Head; ArmL и HandL; Tail, Tail2, Tail3; EarL."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from giant_kit import eye, ball
E_, R_ = A(.55, -.86, 7.5), .27
m = Model('arrive_ermine', dict(Main='#8f5a30', Deep='#5e3822', Back='#b0733c', Pale='#fff6e6', Nose='#e8607c', Ear='#ffb3c4', Tip='#1c1726', Snow='#f4faff', SnowD='#a9cbf0', Hole='#3d5a96', White='#ffffff', Iris='#2a4f8f', Dark='#160f22', Scarf='#e8434f', ScarfD='#a82a44', Glow='#ffffff'), {
 'Mound': (None, (0, 0, 0), (0, 0, 1)), 'Body': (None, (0, .1, .6), (0, .1, 2.6)), 'Spine': ('Body', (0, .1, 2.6), (0, 0, 4.7)), 'Neck': ('Spine', (0, 0, 4.9), (0, -.05, 6.5)), 'Head': ('Neck', (0, -.05, 6.6), (0, -.4, 8.1)), 'Jaw': ('Head', (0, -.75, 7.0), (0, -1.35, 6.9)),
 'EyeL': ('Head', tuple(E_), tuple(E_ + A(.1, -.3, 0))), 'LidL': ('Head', tuple(E_), tuple(E_ + A(.1, -.3, 0))), 'EarL': ('Head', (.66, .2, 7.78), (.98, .24, 8.1)), 'ArmL': ('Spine', (.6, -.25, 4.9), (1.2, -.75, 3.7)), 'HandL': ('ArmL', (1.2, -.75, 3.7), (.95, -1.7, 3.5)),
 'Tail': ('Body', (0, .7, 1.3), (0, 2.0, 2.4)), 'Tail2': ('Tail', (0, 2.0, 2.4), (0, 2.5, 3.9)), 'Tail3': ('Tail2', (0, 2.5, 3.9), (0, 1.9, 5.3)), 'Scarf': ('Neck', (.25, .55, 5.55), (.5, 1.4, 4.8))}, gait=None)
one = lambda n: {n: 1.0}
b = Body()
# Куница, а не кошка: тело трубкой, шея почти не уже головы, голова плоским клином, уши полукругом по бокам.
b.limb('Body', (0, .1, .5), (0, .12, 2.6), .82, .78, .5).limb('Spine', (0, .1, 2.7), (0, 0, 4.7), .74, .7, .6).limb('Neck', (0, 0, 4.9), (0, -.05, 6.5), .68, .66, .5).ball('Head', (0, -.05, 7.4), (.95, 1.0, .74), k=.45).ball('Head', (0, -.85, 7.2), (.5, .52, .4), k=.35).ball('Head', (.42, -.5, 7.12), (.42, .5, .4), k=.35)
b.limb('ArmL', (.55, -.2, 4.85), (1.2, -.75, 3.7), .32, .26, .3).limb('HandL', (1.2, -.75, 3.7), (.97, -1.5, 3.53), .26, .23, .2)
V, F = b.mesh((0, -2.0, -.6), (1.9, 1.5, 8.6), .09, 1150); V, F = b.tidy(V, F); m.body(V, F, b.weights(V, .3), 'Main')
m.poly('Pale', [(-.7, .4), (.7, .4), (.74, 2.6), (.66, 4.9), (.8, 6.6), (1.05, 6.95), (.75, 7.24), (-.75, 7.24), (-1.05, 6.95), (-.8, 6.6), (-.66, 4.9), (-.74, 2.6)], 'front', far=.05, both=False)
ball(m, (0, -1.36, 7.34), (.2, .15, .15), 'Nose', 'Head', 'nose', (4, 6), mirror=False)
m.loft([[A(x, y, z) for x, y, z in ((-.24, -.75, 6.97), (.24, -.75, 6.97), (.15, -1.25, 6.93), (-.15, -1.25, 6.93))], [A(x, y, z) for x, y, z in ((-.18, -.75, 6.82), (.18, -.75, 6.82), (.1, -1.18, 6.8), (-.1, -1.18, 6.8))]], ['Pale'], [one('Jaw')] * 2, 'jaw', mirror=False)
eye(m, E_, R_, (.55, -1, .1), skin=('Main', 'Deep'))
ball(m, (.84, .2, 7.86), (.33, .16, .33), 'Back', 'EarL', 'ear', (6, 9)); ball(m, (.86, .08, 7.86), (.21, .1, .21), 'Ear', 'EarL', 'ear', (4, 7))
for z, y in ((7.05, -.35),): m.lock([(.8, y, z), (1.1, y + .2, z - .1), (1.3, y + .45, z - .25)], .2, .1, (0, 0, 1), ['Main', 'Pale'], 'Head', 'cheek', n=3, border=.5)
T = [(0, .7, 1.2), (0, 2.6, 1.6), (0, 3.2, 3.9), (0, 1.8, 5.4)]
m.pipe(T, lambda s: .24 + .14 * s, ['Main', 'Tip'], [('Tail', 0), ('Tail2', .38), ('Tail3', .7)], 'tail', n=10, sides=7, border=(.66,), zig=.1, tip=True)
for a in (0, 120, 240): a = math.radians(a); m.lock([(.2 * math.cos(a), 2.05, 5.2 + .2 * math.sin(a)), (.4 * math.cos(a), 1.7, 5.6 + .3 * math.sin(a)), (.25 * math.cos(a), 1.2, 5.85 + .3 * math.sin(a))], .24, .16, (1, 0, 0), ['Tip'], 'Tail3', 'tail', n=3, mirror=False)
# варежки и шарф: красное видно издали
ball(m, (.95, -1.82, 3.5), (.42, .48, .4), 'Scarf', 'HandL', 'mitten', (6, 8)); ball(m, (.66, -1.74, 3.8), (.17, .22, .2), 'ScarfD', 'HandL', 'mitten', (4, 6))
G = [[A(r * math.cos(a), -.02 + r * .98 * math.sin(a), z) for a in np.arange(9) * 2 * math.pi / 9] for r, z in ((.6, 5.1), (.88, 5.26), (.88, 5.6), (.6, 5.8))]; m.loft(G, ['ScarfD', 'Scarf', 'Scarf'], [one('Neck')] * 4, 'scarf', mirror=False)
for x, l, c in ((.2, 1.5, 'Scarf'), (.52, 1.1, 'ScarfD')): m.lock([(x, .7, 5.45), (x + .2, 1.2, 5.05), (x + .3, 1.45, 5.45 - l)], .3, .12, (0, 1, 0), [c], 'Scarf', 'scarf', n=3, w0=.9, peak=.6, mirror=False)
# сугроб с норой: бублик, внутри темно
rnd = np.random.default_rng(4); n = 11; ph = rnd.uniform(.9, 1.12, (5, n))
G = [[A(r * ph[k][j] * math.cos(2 * math.pi * j / n), r * ph[k][j] * math.sin(2 * math.pi * j / n), z * (1 if k in (0, 4) else ph[k][j])) for j in range(n)] for k, (r, z) in enumerate(((3.05, -.5), (2.75, .7), (2.15, 1.3), (1.7, 1.1), (1.42, -.6)))]
tr = m.loft(G, ['SnowD', 'Snow', 'Snow', 'Hole'], [one('Mound')] * 5, 'mound', mirror=False)
for x, y, s in ((2.6, -1.0, .65), (-2.5, 1.4, .75), (-1.9, -2.1, .5)): ball(m, (x, y, .15), (s, s, s * .8), 'Snow', 'Mound', 'round', (5, 7), mirror=False)
if __name__ == '__main__': shots(m)
