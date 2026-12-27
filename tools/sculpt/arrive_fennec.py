"""Фенек, житель обочины пустыни. Двое роют яму и докапываются до саркофага.
Силуэт: уши больше головы, острая мордочка, пышный хвост со светлым кончиком. Кости: quad, EarL, Tail, Tail2."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
B, P, H = quad(L=1.75, w=.85, h=1.9, head=.95, hy=.35, legs=.3, neck=.5); E = [(tuple(H + A(.62, -.72, .16)), .42, 'Head', '')]
m = new('arrive_fennec', dict(Main='#d4562a', Deep='#8c2f22', Cream='#fff4e0', Ear='#ffb3a0', EarD='#5a2230', Tip='#fff4e0', Nose='#2a1622', Mouth='#8c2f3c', Iris='#3c8a4a', Band='#28b8b0', Gold='#ffd04a'), {**B,
 'EarL': ('Head', tuple(H + A(.55, .1, .65)), tuple(H + A(1.4, .3, 3.0))), 'Tail': ('Body', (0, 1.9, 2.0), (0, 3.6, 2.2)), 'Tail2': ('Tail', (0, 3.6, 2.2), (0, 5.4, 3.2))}, E)
P[3] = ('o', 'Head', tuple(H), (1.05, .98, .88), .4); P.append(('l', 'Head', tuple(H + A(0, -.6, -.22)), tuple(H + A(0, -1.75, -.36)), .52, .26, .4)); skin(m, P, (0, -4.9, -.1), (2.0, 2.6, 4.4), 1150)
m.poly('Cream', [(-5, -.3), (2.6, -.3), (2.6, 1.35), (-1.2, 1.45), (-1.9, 2.3), (-2.9, 2.68), (-5, 2.72)], 'side')
ball(m, tuple(H + A(0, -1.98, -.3)), (.22, .2, .18), 'Nose', 'Head', 'nose', (4, 7), mirror=False)
slab(m, 'Jaw', tuple(H + A(0, -1.02, -.68)), (.62, 1.2, .18), 'Cream', 'jaw', taper=(1.1, 1.05), bev=.06); slab(m, 'Head', tuple(H + A(0, -.95, -.57)), (.5, 1.0, .08), 'Mouth', 'mouth', bev=.02)
look(m, E, d=(.72, -.7, .1))
e = lambda x, y, z: tuple(H + A(x, y, z)); m.lock([e(.62, .1, .5), e(1.25, .1, 1.6), e(1.65, .3, 3.4)], .86, .3, (-.25, -1, .05), ['Main', 'EarD'], 'EarL', 'ear', n=5, border=.82, w0=.55, peak=.5); m.lock([e(.7, -.2, .75), e(1.22, -.2, 1.65), e(1.54, .0, 2.85)], .54, .12, (-.25, -1, .05), ['Ear', 'Cream'], 'EarL', 'ear', n=4, border=.7, w0=.6, peak=.5)
for x, z, l in ((.95, -.25, .75), (.9, -.55, .7), (.72, -.75, .6)): m.lock([e(x * .8, .1, z), e(x + .2, .15, z - .1), e(x + l * .55, .45, z - .3)], .34, .18, (.4, -1, 0), ['Cream'], 'Head', 'fluff', n=3)
for a in (-.7, -.25, .25, .7): m.lock([(a * .8, -2.0, 2.35), (a * 1.1, -2.35, 1.8), (a * .9, -2.3, 1.15)], .42, .24, (a * .4, -1, 0), ['Cream'], 'Chest', 'fluff', n=3, mirror=False)
T = [(0, 1.6, 2.0), (0, 3.2, 1.6), (0, 4.6, 2.4), (0, 5.8, 3.6)]; tail(m, T, lambda s: .22 + .85 * math.sin(math.pi * min(1, s * .86 + .08)) ** .9, ['Main', 'Tip'], [('Tail', 0), ('Tail2', .45)], border=(.62,), zig=.18, n=9)
drum(m, 'Chest', (0, -1.55, 2.05), (0, -1.95, 2.62), [(0, .72), (0, .86), (1, .8), (1, .66)], ['Band'], 10, 'hard'); ball(m, (0, -2.52, 2.02), (.24, .16, .28), 'Gold', 'Chest', 'round', (4, 7), mirror=False)
if __name__ == '__main__': show(m)
