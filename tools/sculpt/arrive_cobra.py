"""Змейка из кувшинов, житель обочины пустыни. Три кувшина, голова то в одном, то в другом, хвост в третьем.
Силуэт: капюшон сердцем, шея пружиной. Кости: Neck1..Neck5 цепью, Head, Jaw, HoodL, Tongue; Tip хвост с погремушкой, JugA..JugC кувшины двигаются сами."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
Z = [0, 1.7, 3.4, 5.1, 6.8, 8.3]; E = [((.62, -1.0, 9.35), .46, 'Head', '')]
B = {'Neck1': (None, (0, 0, 0), (0, 0, Z[1]))}
for i in range(2, 6): B[f'Neck{i}'] = (f'Neck{i-1}', (0, 0, Z[i - 1]), (0, 0, Z[i]))
B.update({'Head': ('Neck5', (0, 0, 8.3), (0, -1.6, 9.3)), 'Jaw': ('Head', (0, -.5, 8.75), (0, -2.0, 8.6)), 'Tongue': ('Jaw', (0, -1.6, 8.75), (0, -3, 8.75)), 'HoodL': ('Neck5', (.55, .1, 7.2), (2.2, .2, 7.4)), 'Tip': (None, (0, 24, 0), (0, 24, 1)), 'Tip2': ('Tip', (0, 24, 2.4), (0, 24, 4)), 'JugA': (None, (0, 44, 0), (0, 44, 1)), 'JugB': (None, (0, 64, 0), (0, 64, 1)), 'JugC': (None, (0, 84, 0), (0, 84, 1))})
m = new('arrive_cobra', dict(Main='#1fc27a', Deep='#0f7a5a', Belly='#ffe9b0', BellyD='#f0bf62', Mark='#ff5a3a', Red='#e2413e', Clay='#2f6fd8', ClayD='#1f3f96', ClayL='#5fc0f0', Blue='#ffb52e', Cream='#fff0cf', Mouth='#8a2440', Iris='#ffb21e'), B, E)
m.pipe([(0, 0, -2.5), (0, 0, 2), (0, 0, 5.5), (0, 0, 8.6)], lambda s: .92 - .22 * s, ['Main', 'Deep', 'Main', 'Deep', 'Main'], [('Neck1', 0), ('Neck2', .4), ('Neck3', .54), ('Neck4', .69), ('Neck5', .84)], 'body', n=16, sides=9, border=(.3, .45, .6, .75), zig=.05, mirror=False)
for z in np.linspace(.2, 8.0, 10): slab(m, f'Neck{min(5, 1 + sum(z > q for q in Z[1:5]))}', (0, -.72 + .02 * z, z), (.95 - .02 * z, .3, .62), ('BellyD', 'Belly', 'Belly'), 'belly', bev=.08)
b = Body(); b.ball('Head', (0, -.55, 9.1), (1.12, 1.35, .82), k=.3); b.ball('Head', (0, -1.45, 8.95), (.72, .72, .5), k=.4); V, F = b.mesh((0, -2.8, 7.8), (1.8, 1.4, 10.4), .1, 420); V, F = b.tidy(V, F); m.body(V, F, b.weights(V, .2), 'Main', 'head')
slab(m, 'Jaw', (0, -1.05, 8.5), (1.35, 1.7, .26), 'Belly', 'jaw', taper=(1.1, 1.05), bev=.08); slab(m, 'Head', (0, -1.1, 8.68), (1.1, 1.3, .08), 'Mouth', 'mouth', bev=.02)
m.pipe([(0, -1.9, 8.72), (0, -2.2, 8.72), (0, -2.6, 8.76), (0, -2.9, 8.76)], lambda s: .1, ['Red'], 'Tongue', 'mouth', n=4, sides=4, mirror=False)
m.pipe([(0, -2.8, 8.76), (.1, -3.0, 8.78), (.22, -3.2, 8.8), (.32, -3.35, 8.86)], lambda s: .08, ['Red'], 'Tongue', 'mouth', n=3, sides=4, tip=True); look(m, E, d=(.6, -.78, .12))
# капюшон
O = [(.4, 5.3), (1.5, 5.9), (2.35, 7.0), (2.45, 8.1), (1.7, 9.0), (.5, 9.2)]; f = lambda y, k=1.0: [A(.4 + (x - .4) * k, y - .06 * x * x, 7.3 + (z - 7.3) * k) for x, z in O]
m.loft([[A(1.2, -.42, 7.4)], f(-.12, .8), f(.1), f(.34, .92), [A(1.2, .42, 7.4)]], ['Belly', 'Main', 'Deep', 'Deep'], [one('HoodL')] * 5, 'hood'); ball(m, (1.42, -.5, 7.45), (.42, .14, .6), 'Mark', 'HoodL', 'hood', (4, 8)); ball(m, (1.42, -.6, 7.45), (.2, .12, .32), 'Deep', 'HoodL', 'hood', (4, 7))
for i, z in enumerate((9.75, 9.4)): slab(m, 'Head', (0, .1 + .7 * i, z), (.62 - .15 * i, .5, .14), 'Mark', 'hard', bev=.05)
m.pipe([(0, 24, -2.2), (0, 24, .5), (0, 24, 2.4), (0, 23.9, 3.6)], lambda s: .7 - .38 * s, ['Main', 'Deep', 'Main'], [('Tip', 0), ('Tip2', .72)], 'body', n=9, sides=8, border=(.4, .7), mirror=False)
for i in range(3): ball(m, (0, 23.9, 3.8 + .55 * i), (.5 - .09 * i, .5 - .09 * i, .34), 'BellyD' if i % 2 else 'Mark', 'Tip2', 'round', (5, 8), mirror=False)
def jug(bn, y, k, cols, h):
    p = [(0, 0), (0, 1.0), (.04, 1.25), (.3, 2.2), (.55, 2.3), (.78, 1.5), (.86, 1.25), (.94, 1.65), (1, 1.6), (1, 1.15), (.8, 1.05), (.5, 1.0), (.5, 0)]
    drum(m, bn, (0, y, 0), (0, y, h), [(t, r * k) for t, r in p], cols, 11, 'clay')
    for s in (-1, 1): m.pipe([(1.35 * k * s, y, h * .88), (2.5 * k * s, y, h * .95), (2.8 * k * s, y, h * .66), (2.1 * k * s, y, h * .6)], lambda s_: .2 * k, ['ClayD'], bn, 'clay', n=6, sides=5, mirror=False)
C = 'ClayD'; jug('JugA', 44, 1.0, [C, C, 'Clay', 'Blue', 'Clay', 'ClayL', C, 'ClayL', C, C, C, C], 5.2); jug('JugB', 64, 1.12, [C, C, 'ClayL', 'Red', 'Clay', 'Cream', C, 'Cream', C, C, C, C], 6.4); jug('JugC', 84, .95, [C, C, 'Cream', 'Clay', 'Blue', 'Clay', C, 'ClayL', C, C, C, C], 4.6)
if __name__ == '__main__': show(m, JugA=(0, -44, 0), JugB=(-6.5, -63, 0), JugC=(6.5, -83, 0), Tip=(6.5, -23, 3.5))
