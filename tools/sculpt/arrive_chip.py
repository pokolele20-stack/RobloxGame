"""Бурундук в пончике, смельчак обочины сладостей. Катится внутри пончика рядом с санями.
Силуэт: щёки, полосы по спине, хвост щёткой. Кости: biped, EarL, Tail, Tail2; Donut пончик (ось поперёк), Bite кусочек."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
E = [((.68, -1.18, 5.3), .46, 'Head', '')]; B, P = biped(w=.8, head=.98, arm=.95)
m = new('arrive_chip', dict(Main='#e88a34', Deep='#5a2a1e', Cream='#fff2d6', Nose='#3a1a20', Dough='#f2b45a', DoughD='#c97a2e', Ice='#6a3df0', IceL='#a98aff', S1='#ffe03a', S2='#3ae0c0', S3='#ffffff', S4='#ff5a5a', Iris='#3a7a3a'), {**B,
 'EarL': ('Head', (.8, .1, 6.1), (1.15, .2, 6.9)), 'Tail': ('Body', (0, 1.1, 1.0), (0, 2.4, 2.4)), 'Tail2': ('Tail', (0, 2.4, 2.4), (0, 2.9, 5.0)), 'Donut': (None, (0, 28, 0), (0, 28, 1)), 'Bite': (None, (0, 44, 0), (0, 44, 1))}, E)
skin(m, P + [('o', 'Head', (.85, -.9, 4.75), (.68, .62, .55), .4)], (0, -2.6, -.1), (2.4, 1.8, 6.8), 1150)
m.poly('Cream', [(-.9, .5), (.9, .5), (1.0, 1.6), (.75, 3.2), (.45, 4.0), (-.45, 4.0), (-.75, 3.2), (-1.0, 1.6)], 'front', far=-.3, both=False); m.poly('Cream', [(-1.5, 4.2), (1.5, 4.2), (1.5, 4.95), (.45, 5.1), (-.45, 5.1), (-1.5, 4.95)], 'front', far=-.6, both=False)
for x in (0, .5):
    for bn, Q in (('Head', [(x * .8, -.1, 6.28), (x, .55, 6.05), (x, .95, 5.4), (x, .92, 4.7)]), ('Spine', [(x, .72, 3.9), (x, .84, 3.3), (x, .92, 2.7), (x, .96, 2.2)]), ('Body', [(x, .98, 2.2), (x, 1.02, 1.8), (x, 1.02, 1.4), (x, .98, 1.0)])): m.pipe(Q, lambda s: .17, ['Deep'], bn, 'mask', n=4, sides=5, mirror=x > 0)
ball(m, (0, -1.72, 5.0), (.24, .2, .19), 'Nose', 'Head', 'nose', (4, 7), mirror=False); slab(m, 'Jaw', (0, -1.32, 4.28), (.8, .7, .24), 'Cream', 'jaw', taper=(1.1, 1.05), bev=.06); slab(m, 'Head', (0, -1.72, 4.5), (.38, .14, .42), 'White', 'teeth', bev=.03)
look(m, E, d=(.6, -.85, .08)); m.lock([(.75, 0, 5.95), (1.0, .05, 6.6), (1.15, .15, 7.0)], .5, .22, (0, -1, .1), ['Main', 'Deep'], 'EarL', 'ear', n=4, border=.7, w0=.85)
T = [(0, 1.0, .9), (0, 2.9, .9), (0, 2.8, 3.6), (0, 2.9, 5.6)]; m.pipe(T, lambda s: .25 + .72 * math.sin(math.pi * min(1, s * .9 + .06)) ** .8, ['Main', 'Deep'], [('Tail', 0), ('Tail2', .45)], 'tail', n=9, sides=8, border=(.75,), zig=.16, tip=True)
# пончик: тесто, глазурь снаружи неровным краем, посыпка
rnd = np.random.default_rng(5); drip = [int(q) for q in rnd.integers(0, 2, 20)]; C = (0, 28, 0); R, r = 4.9, 1.75
def col(i, j):
    j = (j + 5) % 10 - 5                      # 0 наружу; глазурь сползает на оба бока, в дырке видно тесто
    return 'Ice' if -3 - drip[i % 20] <= j <= 2 + drip[(i * 7 + 3) % 20] else 'Dough' if abs(j) < 5 else 'DoughD'
torus(m, 'Donut', C, R, r, col, n=20, k=10)
for i in range(48):
    t = TAU * i / 48 + rnd.uniform(-.06, .06); q = rnd.uniform(-1.6, 1.6); d = A(0, math.cos(t), math.sin(t)); n = d * math.cos(q) + A(1, 0, 0) * math.sin(q); p = A(*C) + d * R + n * (r + .06); u = unit(np.cross(n, A(rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))))
    drum(m, 'Donut', p - u * .36, p + u * .36, [(0, 0), (.1, .15), (.9, .15), (1, 0)], [f'S{i % 4 + 1}'], 5, 'hard')
ball(m, (0, 44, 0), (.8, .9, .6), ['Dough', 'DoughD', 'Ice', 'Ice'], 'Bite', 'round', (5, 8), mirror=False)
if __name__ == '__main__': show(m, Donut=(0, -28, 3.9), Bite=(3, -46, 1))
