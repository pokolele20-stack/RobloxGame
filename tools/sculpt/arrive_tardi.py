"""Тихоходка-космонавт, житель обочины космоса. Двое ставят флаг на камень, а камень просыпается.
Силуэт: пухлая гусеница на задних лапах, четыре пары лап, шлем-пузырь ободом. Кости: Body, Chest, Head, Jaw, LegL, MidL, Mid2L, ArmL; Flag флаг (Cloth, Cloth2 полотнище)."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
E = [((.62, -1.0, 6.15), .5, 'Head', '')]
m = new('arrive_tardi', dict(Main='#ffd9a4', Deep='#f29a6a', Belly='#fff0d8', Suit='#ffffff', SuitD='#b8c4f0', Stripe='#ff5a8c', Ring='#ffce3a', Tank='#3ae0d0', Mouth='#8a2a5a', Flag='#ff4a5a', FlagL='#ffe04a', Pole='#f4f0ff', Iris='#3a6ae8'), {
 'Body': (None, (0, 0, 1.2), (0, 0, 2.6)), 'Chest': ('Body', (0, 0, 2.7), (0, -.1, 4.4)), 'Head': ('Chest', (0, -.1, 4.9), (0, -.4, 6.6)), 'Jaw': ('Head', (0, -.9, 5.3), (0, -1.6, 5.15)),
 'LegL': ('Body', (.85, 0, 1.0), (1.0, -.5, .2)), 'MidL': ('Body', (1.35, -.4, 2.1), (2.3, -.9, 1.8)), 'Mid2L': ('Chest', (1.4, -.4, 3.2), (2.4, -.9, 3.0)), 'ArmL': ('Chest', (1.15, -.4, 4.3), (2.2, -1.0, 4.4)),
 'Flag': (None, (0, 26, 0), (0, 26, 1)), 'Cloth': ('Flag', (.2, 26, 7.6), (2.0, 26, 7.6)), 'Cloth2': ('Cloth', (2.1, 26, 7.6), (4.0, 26, 7.6))}, E)
skin(m, [('o', 'Body', (0, .1, 1.75), (1.55, 1.45, 1.2), .35), ('o', 'Chest', (0, 0, 3.15), (1.5, 1.35, 1.05), .3), ('o', 'Chest', (0, -.05, 4.4), (1.25, 1.15, .8), .3), ('o', 'Head', (0, -.25, 5.95), (1.3, 1.2, 1.1), .3), ('l', 'Head', (0, -.9, 5.6), (0, -1.6, 5.5), .55, .42, .35),
 ('l', 'LegL', (.85, 0, 1.0), (1.0, -.45, .3), .6, .5, .3), ('l', 'MidL', (1.35, -.4, 2.1), (2.25, -.9, 1.85), .5, .42, .25), ('l', 'Mid2L', (1.35, -.4, 3.2), (2.3, -.9, 3.05), .46, .4, .25), ('l', 'ArmL', (1.1, -.4, 4.3), (2.15, -1.0, 4.4), .42, .38, .25)], (0, -2.4, -.3), (2.9, 1.8, 7.3), 1300)
m.poly('Suit', [(-3, -1), (3, -1), (3, 4.95), (-3, 4.95)], 'side')     # скафандр по шею
for z, q in ((2.42, 1.42), (3.85, 1.2)): m.pipe(lambda s, z=z, q=q: A(math.sin(TAU * s) * q, -math.cos(TAU * s) * q * .92, z), lambda s: .13, ['Stripe'], 'Body' if z < 3 else 'Chest', 'mask', n=14, sides=5, tip=False, mirror=False)
for bn, c, r in (('LegL', (1.02, -.55, .3), .58), ('MidL', (2.3, -.92, 1.82), .48), ('Mid2L', (2.35, -.92, 3.03), .46), ('ArmL', (2.2, -1.02, 4.42), .45)):
    ball(m, c, (r, r * 1.05, r * .85), 'Stripe', bn, 'round', (5, 8))
    for i in (-1, 0, 1): p = A(*c) + A(.16 * i + .12, -r * .8, -.05); m.lock([p, p + A(.05 * i, -.25, -.02), p + A(.08 * i, -.42, -.12)], .12, .1, (0, 0, 1), ['Ring'], bn, 'claw', n=2)
torus(m, 'Head', (0, -.05, 5.0), 1.28, .24, lambda i, j: 'Ring', n=14, k=6, axis=(0, 0, 1))
drum(m, 'Head', (0, -1.62, 5.5), (0, -1.95, 5.46), [(0, .5), (.3, .52), (1, .42), (1, .24)], ['Main', 'Deep', 'Deep'], 9, 'nose'); drum(m, 'Head', (0, -1.8, 5.48), (0, -1.9, 5.47), [(0, 0), (.1, .3), (1, .26), (1, 0)], ['Mouth'], 9, 'nose')
slab(m, 'Jaw', (0, -1.25, 5.05), (.9, .8, .2), 'Deep', 'jaw', bev=.06); look(m, E, d=(.5, -.86, .1))
# обод шлема: обруч вокруг лица и дуга сзади, пузырь угадывается без стекла; антенна с огоньком
torus(m, 'Head', (0, .1, 6.1), 2.0, .16, lambda i, j: 'SuitD', n=22, k=6, axis=(0, 1, 0)); m.pipe(lambda s: A(0, .1 + math.sin(math.pi * s) * 1.95, 6.1 + math.cos(math.pi * s) * 1.95), lambda s: .14, ['SuitD'], 'Head', 'round', n=9, sides=5, tip=False, mirror=False)
m.pipe([(0, 0, 8.0), (.1, .1, 8.5), (-.1, .1, 8.9), (0, 0, 9.3)], lambda s: .1, ['SuitD'], 'Head', 'hard', n=4, sides=5, mirror=False); ball(m, (0, 0, 9.4), (.32, .32, .32), 'Glow', 'Head', 'hard', (5, 8), mirror=False); m.colors['Glow'] = '#8ffcff'
for x in (-.55, .55): drum(m, 'Chest', (x, 1.35, 2.6), (x, 1.35, 4.5), [(0, 0), (.08, .42), (.85, .42), (1, .15), (1, 0)], ['Tank', 'Tank', 'Ring', 'Ring'], 8, 'hard')
# флаг: древко остриём вниз, полотнище в две доли, на нём лапка
drum(m, 'Flag', (0, 26, -1.2), (0, 26, 9.4), [(0, 0), (.1, .2), (.97, .16), (1, 0)], ['Pole'], 7, 'hard'); ball(m, (0, 26, 9.6), (.34, .34, .34), 'Ring', 'Flag', 'hard', (5, 8), mirror=False)
def cloth(bn, x0, x1, col, tail_=False): m.loft([[A(x, 26 - .08, 6.1), A(x, 26 + .08, 6.1), A(x, 26 + .08, 9.1), A(x, 26 - .08, 9.1)] for x in (x0, x1)], [col], [one(bn)] * 2, 'cloth', mirror=False); [m.loft([[A(x, 25.92, 6.1), A(x, 26.08, 6.1), A(x, 26.08, 9.1), A(x, 25.92, 9.1)], [A(x + k, 26, 7.6)]], [col], [one(bn)] * 2, 'cloth', mirror=False) for x, k in ((x0, -.01), (x1, .01))]
cloth('Cloth', .1, 2.2, 'Flag'); cloth('Cloth2', 2.1, 4.4, 'Flag')
for sy in (-.12, .12): ball(m, (2.1, 26 + sy, 7.3), (.62, .06, .52), 'FlagL', 'Cloth', 'cloth', (4, 8), mirror=False); [ball(m, (2.1 + dx, 26 + sy, 7.3 + dz), (.24, .06, .3), 'FlagL', 'Cloth', 'cloth', (4, 6), mirror=False) for dx, dz in ((-.72, .5), (-.25, .85), (.27, .85), (.74, .5))]
if __name__ == '__main__': show(m, Flag=(-5, -26, 1.2))
