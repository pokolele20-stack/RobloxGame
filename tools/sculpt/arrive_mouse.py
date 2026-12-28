"""Мышонок-гонщик, смельчак обочины грибного леса. Двое верхом на жуке-рогаче: передний держится за рога, как за руль.
Силуэт: уши-блюдца, лётные очки, шарф по ветру. Кости: biped, EarL, Tail, Tail2, Scarf1..Scarf3 шарф."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
E = [((.66, -1.2, 5.25), .45, 'Head', '')]; B, P = biped(w=.8, head=1.0, arm=.9, leg=.9)
m = new('arrive_mouse', dict(Main='#fff0dc', Deep='#e0a890', Ear='#ff4f9e', EarD='#d42a7c', Nose='#ff4a78', Scarf='#ffe03a', ScarfL='#ff3a4a', Gold='#ffb52e', Glass='#7ff0ff', Strap='#6a3a2a', Iris='#7a3ae8'), {**B,
 'EarL': ('Head', (.95, .05, 5.95), (1.8, .2, 7.2)), 'Tail': ('Body', (0, 1.1, .8), (0, 3.0, .8)), 'Tail2': ('Tail', (0, 3.0, .8), (0, 5.2, 2.2)), 'Scarf1': ('Spine', (0, .8, 4.0), (0, 2.2, 4.1)), 'Scarf2': ('Scarf1', (0, 2.2, 4.1), (0, 3.7, 4.1)), 'Scarf3': ('Scarf2', (0, 3.7, 4.1), (0, 5.2, 4.1))}, E)
skin(m, P + [('l', 'Head', (0, -.9, 4.9), (0, -1.85, 4.8), .72, .34, .4)], (0, -2.7, -.1), (2.4, 1.8, 6.9), 1150)
m.poly('Deep', [(-.8, .5), (.8, .5), (.95, 1.6), (.7, 3.1), (-.7, 3.1), (-.95, 1.6)], 'front', far=-.3, both=False)
ball(m, (0, -2.12, 4.95), (.28, .24, .24), 'Nose', 'Head', 'nose', (4, 7), mirror=False); slab(m, 'Jaw', (0, -1.4, 4.28), (.75, .9, .22), 'Deep', 'jaw', taper=(1.1, 1.05), bev=.06); slab(m, 'Head', (0, -1.86, 4.42), (.36, .12, .4), 'White', 'teeth', bev=.03)
look(m, E, d=(.55, -.85, .08))
ball(m, (1.62, .1, 6.75), (1.15, .24, 1.15), 'Main', 'EarL', 'ear', (5, 11)); ball(m, (1.62, -.12, 6.75), (.82, .13, .82), ['Ear', 'Ear', 'EarD', 'EarD'], 'EarL', 'ear', (4, 10))
# очки на лбу
for s in (1,): o, d = A(.62, -1.22, 6.1), unit(A(.35, -.8, .5)); drum(m, 'Head', o - d * .12, o + d * .26, [(0, 0), (0, .56), (1, .56), (1, .42)], ['Gold'], 10, 'hard', mirror=True); drum(m, 'Head', o + d * .1, o + d * .3, [(0, .46), (.6, .44), (1, 0)], ['Glass'], 10, 'hard', mirror=True)
m.pipe([(-1.25, -.7, 6.0), (-.5, -1.35, 6.2), (.5, -1.35, 6.2), (1.25, -.7, 6.0)], lambda s: .13, ['Strap'], 'Head', 'hard', n=6, sides=5); m.pipe([(1.1, -.8, 6.0), (1.5, .1, 5.7), (1.1, .9, 5.5), (0, 1.0, 5.4)], lambda s: .12, ['Strap'], 'Head', 'hard', n=7, sides=5, mirror=True)
torus(m, 'Spine', (0, -.05, 4.05), 1.0, .32, lambda i, j: 'ScarfL' if i % 5 == 0 else 'Scarf', n=15, k=6, axis=(0, .1, 1))
def cloth(bn, y0, y1, w0, w1, col): m.loft([[A(-w, y, 4.05 + z), A(w, y, 4.05 + z), A(w, y, 4.2 + z), A(-w, y, 4.2 + z)] for y, w, z in ((y0, w0, 0), ((y0 + y1) / 2, (w0 + w1) / 2, .12), (y1, w1, 0))], col, [one(bn)] * 3, 'scarf', mirror=False); y, w = y1, w1; m.loft([[A(-w, y, 4.05), A(w, y, 4.05), A(w, y, 4.2), A(-w, y, 4.2)], [A(0, y + .02, 4.12)]], [col[-1]], [one(bn)] * 2, 'scarf', mirror=False)
cloth('Scarf1', .7, 2.25, .42, .56, ['Scarf']); cloth('Scarf2', 2.15, 3.75, .55, .64, ['ScarfL', 'Scarf']); cloth('Scarf3', 3.65, 5.3, .62, .75, ['Scarf', 'ScarfL'])
T = [(0, .9, .8), (0, 2.8, .1), (0, 4.0, 1.2), (0, 5.4, 2.8)]; tail(m, T, lambda s: .24 * (1 - s) + .07, ['Deep', 'Ear'], [('Tail', 0), ('Tail2', .5)], border=(.5,))
if __name__ == '__main__': show(m)
