"""Соня с батута, житель обочины грибного леса. Трое прыгают на шляпке гриба.
Силуэт: круглые уши, чёрная маска, хвост щёткой больше тела. Кости: biped, EarL, Tail, Tail2; Cap шляпка-батут, Stem1..Stem3 ножка гармошкой, Para гриб-парашют."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
E = [((.72, -1.2, 5.35), .47, 'Head', '')]; B, P = biped(w=1.08, head=1.04, arm=1.0)
m = new('arrive_dormouse', dict(Main='#ffb347', Deep='#d9702a', Mask='#4a2440', Cream='#fff4dc', Ear='#ff9ab0', Nose='#ff5a7a', Cap='#ff3f7f', CapD='#b81f5f', Dot='#fff6e0', Fly='#fff2a8', FlyD='#ff9a3c', Gill='#ffd9a8', Stem='#fff0d0', StemD='#e0b080', Iris='#3ad0b0'), {**B,
 'EarL': ('Head', (1.0, .05, 6.1), (1.6, .2, 7.0)), 'Tail': ('Body', (0, 1.2, 1.0), (0, 2.7, 2.2)), 'Tail2': ('Tail', (0, 2.7, 2.2), (0, 3.3, 5.0)),
 'Cap': (None, (0, 26, 0), (0, 26, 1)), 'Stem1': (None, (0, 44, 0), (0, 44, 1)), 'Stem2': (None, (0, 50, 0), (0, 50, 1)), 'Stem3': (None, (0, 56, 0), (0, 56, 1)), 'Para': (None, (0, 66, 0), (0, 66, 1))}, E)
skin(m, P + [('o', 'Head', (.7, -.95, 4.75), (.62, .6, .5), .4)], (0, -2.7, -.1), (2.7, 1.9, 6.9), 1200)
m.poly('Cream', [(-1.15, .5), (1.15, .5), (1.3, 1.7), (1.0, 3.2), (.6, 4.1), (-.6, 4.1), (-1.0, 3.2), (-1.3, 1.7)], 'front', far=-.3, both=False); m.poly('Cream', [(-1.3, 4.2), (1.3, 4.2), (1.2, 4.85), (.4, 5.05), (-.4, 5.05), (-1.2, 4.85)], 'front', far=-.7, both=False)
m.poly('Mask', [(.42, 5.0), (1.05, 4.75), (1.6, 5.1), (1.5, 5.75), (.95, 6.0), (.42, 5.7)], 'front', far=-.1)
ball(m, (0, -1.78, 5.0), (.26, .22, .2), 'Nose', 'Head', 'nose', (4, 7), mirror=False); slab(m, 'Jaw', (0, -1.38, 4.3), (.95, .75, .24), 'Cream', 'jaw', taper=(1.1, 1.05), bev=.06); slab(m, 'Head', (0, -1.68, 4.5), (.4, .14, .36), 'White', 'teeth', bev=.03)
look(m, E, skin_=('Mask', 'Mask'), d=(.55, -.86, .08))
ball(m, (1.38, .1, 6.6), (.82, .26, .82), 'Main', 'EarL', 'ear', (5, 10)); ball(m, (1.38, -.12, 6.6), (.56, .14, .56), 'Ear', 'EarL', 'ear', (4, 9))
T = [(0, 1.1, .9), (0, 3.1, .9), (0, 3.1, 3.4), (0, 3.6, 5.8)]; tail(m, T, lambda s: .3 + .86 * math.sin(math.pi * min(1, s * .9 + .06)) ** .8, ['Main', 'Mask', 'Cream'], [('Tail', 0), ('Tail2', .45)], border=(.5, .76), zig=.18, n=10)
# шляпка-батут: купол с крапом, снизу пластинки; верх посередине почти плоский, начало кости у верха
def cap(bn, y, R, h, dots, n=16, seed=4, top='Cap', rim='CapD', spot='Dot'):
    drum(m, bn, (0, y, -h), (0, y, 0), [(.12, 0), (.1, R * .45), (.0, R * .93), (.14, R), (.42, R * .96), (.74, R * .78), (.93, R * .5), (1, 0)], ['Stem', 'Gill', rim, top, top, top, top], n, 'round', wob=.02, seed=seed)
    for i in range(n): t = TAU * i / n; c = A(math.cos(t), math.sin(t), 0); m.lock([A(0, y, -h * .92) + c * R * .3, A(0, y, -h * .97) + c * R * .6, A(0, y, -h * 1.0) + c * R * .9], .16, .16, (0, 0, 1), ['StemD'], bn, 'gill', n=3, mirror=False)
    for a, q, r in dots:
        p = A(math.cos(a), math.sin(a), 0) * R * q; z = -h * (1 - math.sqrt(max(0, 1 - q * q)) ** .8) * .9; u = unit(A(math.cos(a) * q, math.sin(a) * q, 1.15 * math.sqrt(1 - q * q))); o = A(0, y, z) + p; drum(m, bn, o - u * .3 * r, o + u * .3 * r, [(0, 0), (0, r), (.5, r * .95), (1, 0)], [spot], 8, 'spot')
cap('Cap', 26, 5.7, 2.7, [(.3, .8, .75), (1.25, .84, .55), (2.1, .8, .85), (3.1, .84, .6), (4.0, .8, .8), (4.9, .84, .55), (5.6, .8, .7), (.8, .5, .45), (2.7, .5, .5), (4.5, .5, .48)])
for i, y in enumerate((44, 50, 56)): r = 1.6 + .25 * (2 - i); drum(m, f'Stem{i+1}', (0, y, 0), (0, y, 3.2), [(0, 0), (0, r), (.2, r * 1.14), (.45, r * .98), (1, r * .92), (1, 0)], ['StemD', 'StemD', 'Stem', 'Stem', 'Stem'], 10, 'stem', wob=.04, seed=i)
cap('Para', 66, 4.4, 2.5, [(.4, .7, .9), (1.9, .74, .75), (3.2, .7, .92), (4.5, .72, .78), (5.6, .74, .7)], n=12, seed=7, top='Fly', rim='FlyD', spot='FlyD')
drum(m, 'Para', (0, 66, -5.0), (0, 66, -2.3), [(0, 0), (0, .5), (.1, .62), (.5, .38), (1, .5)], ['StemD', 'StemD', 'Stem', 'Stem'], 7, 'stem')
if __name__ == '__main__': show(m, Cap=(-9, -24, 6), Stem1=(-9, -42, 0), Stem2=(-9, -48, 1.2), Stem3=(-9, -54, 2.4), Para=(7, -66, 7))
