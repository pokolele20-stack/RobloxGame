"""Хорёк с хвостом кометы, смельчак обочины космоса. Летит рядом с санями, ловит собственный хвост и превращается в огненное колесо.
Силуэт: длинное тело колбаской, маска, хвост-комета длиннее тела. Кости: Body середина, вперёд Chest, Neck, Head, назад Hip, Tail1..Tail5; LegFL, LegBL, EarL."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
Z = 1.75; H = A(0, -5.0, 2.45); E = [(tuple(H + A(.62, -.72, .22)), .44, 'Head', '')]
B = {'Body': (None, (0, 0, Z), (0, 0, Z + 1)), 'Chest': ('Body', (0, -.9, Z), (0, -2.4, Z)), 'Neck': ('Chest', (0, -2.5, Z), (0, -4.0, Z + .4)), 'Head': ('Neck', (0, -4.1, Z + .4), (0, -6.0, 2.5)), 'Jaw': ('Head', tuple(H + A(0, -.4, -.5)), tuple(H + A(0, -1.5, -.6))), 'EarL': ('Head', tuple(H + A(.6, .25, .7)), tuple(H + A(1.1, .4, 1.6))),
     'Hip': ('Body', (0, .9, Z), (0, 2.4, Z)), 'LegFL': ('Chest', (.75, -2.0, 1.5), (.85, -2.3, .1)), 'LegBL': ('Hip', (.8, 2.1, 1.5), (.9, 2.1, .1))}
TY = [2.6, 4.3, 6.0, 7.7, 9.4, 11.4]
for i in range(5): B[f'Tail{i+1}'] = ('Hip' if i == 0 else f'Tail{i}', (0, TY[i], Z), (0, TY[i + 1], Z))
m = new('arrive_ferret', dict(Main='#fff4e4', Deep='#e8b48a', Mask='#5a2a6a', Back='#ff9a4a', Nose='#ff4a7a', Collar='#ff3a6a', Gold='#ffd84a', Fire1='#fff6c0', Fire2='#ffb02a', Fire3='#ff5a9a', Fire4='#a05aff', Mouth='#8a2a5a', Iris='#1ec8e8'), B, E)
m.colors['Glow'] = '#bff8ff'
skin(m, [('l', 'Chest', (0, .1, Z), (0, -2.4, Z), 1.0, 1.02, .5), ('l', 'Body', (0, -.8, Z), (0, .8, Z), 1.0, 1.0, .5), ('l', 'Hip', (0, 0, Z), (0, 2.6, Z), 1.0, 1.0, .5), ('l', 'Neck', (0, -2.4, Z), (0, -4.2, Z + .4), .95, .82, .5), ('o', 'Head', tuple(H), (1.12, 1.05, .95), .4), ('l', 'Head', tuple(H + A(0, -.6, -.2)), tuple(H + A(0, -1.45, -.3)), .6, .36, .4),
 ('l', 'LegFL', (.7, -2.0, 1.5), (.88, -2.35, .3), .44, .36, .3), ('l', 'LegBL', (.75, 2.1, 1.5), (.9, 2.1, .3), .5, .38, .3), ('o', 'LegFL', (.9, -2.6, .22), (.38, .55, .24), .2), ('o', 'LegBL', (.92, 1.8, .22), (.42, .62, .24), .2)], (0, -7, -.1), (2.0, 3.8, 4.3), 1250)
m.poly('Back', [(-4.2, 2.75), (3.6, 2.3), (4.2, 2.3), (4.2, 5), (-4.2, 5)], 'side'); m.poly('Mask', [(.3, 2.35), (1.0, 2.1), (1.6, 2.5), (1.4, 3.1), (.75, 3.3), (.3, 2.95)], 'front', far=-5.0)
for bn, y in (('LegFL', -2.45), ('LegBL', 1.95)): ball(m, (.9, y - .1, .28), (.44, .62, .3), 'Mask', bn, 'round', (5, 8))
ball(m, tuple(H + A(0, -1.78, -.18)), (.24, .22, .2), 'Nose', 'Head', 'nose', (4, 7), mirror=False); slab(m, 'Jaw', tuple(H + A(0, -.95, -.66)), (.8, 1.0, .2), ('Main', 'Main', 'Mouth'), 'jaw', taper=(1.1, 1.05), bev=.06); look(m, E, skin_=('Mask', 'Mask'), d=(.62, -.78, .08))
e = lambda x, y, z: tuple(H + A(x, y, z)); ball(m, e(.85, .15, .95), (.5, .22, .5), 'Mask', 'EarL', 'ear', (5, 9)); ball(m, e(.87, -.02, .95), (.32, .12, .32), 'Nose', 'EarL', 'ear', (4, 8))
drum(m, 'Neck', (0, -3.1, Z + .12), (0, -3.55, Z + .28), [(0, .8), (0, 1.12), (1, 1.06), (1, .8)], ['Collar'], 12, 'hard'); ball(m, (0, -3.55, Z - .95), (.34, .2, .34), 'Gold', 'Neck', 'round', (4, 8), mirror=False)
# хвост: горячее ядро и четыре пера пламени разной длины, концы рваные; светится сердцевина
bones = [(f'Tail{i+1}', (TY[i] - TY[0]) / (TY[5] - TY[0])) for i in range(5)]; ax = lambda s: A(0, TY[0] - .3 + (TY[5] - TY[0]) * s, Z)
m.pipe(ax, lambda s: .72 + .95 * math.sin(math.pi * min(1, s * .78 + .05)) ** .9 - .25 * s - .75 * s ** 4, ['Fire1', 'Fire2', 'Fire3', 'Fire4'], bones, 'tail', n=13, sides=9, border=(.24, .5, .76), zig=.32, tip=True, mirror=False)
for i in range(7):
    t = TAU * i / 7 + .3; c = A(math.cos(t), 0, math.sin(t)); y0 = 4.0 + 1.1 * (i % 3); b = f'Tail{min(5, 2 + i % 3)}'; r = 1.25; p = A(0, y0, Z) + c * r * .8
    m.lock([p, p + c * .75 + A(0, 1.5, 0), p + c * .9 + A(0, 3.3 + .5 * (i % 2), 0)], .52, .3, tuple(c), ['Fire2' if i % 2 else 'Fire1', 'Fire3' if i % 2 else 'Fire2'], [(b, 0), (f'Tail{min(5, 3 + i % 3)}', .5)], 'tail', n=4, border=.5, mirror=False)
for i in range(6):
    t = TAU * i / 6; c = A(math.cos(t), 0, math.sin(t)); y0 = 5.0 + .8 * i; k = min(4, int((y0 - TY[0]) / 1.7)); p = A(0, y0, Z) + c * (1.8 if i % 2 else 1.65) * (1 - .05 * i); drum(m, f'Tail{k+1}', p - A(0, .1, 0) - c * .1, p + c * .5 + A(0, .7, 0), [(0, 0), (.35, .3), (1, 0)], ['Glow'], 5, 'star')
if __name__ == '__main__': show(m)
