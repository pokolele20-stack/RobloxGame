"""Утка в какао, житель обочины сладостей. Купается в кружке с зефиром, от топота какао ходит волной.
Силуэт: хохолок, широкий клюв, крылышки. Кости: Body, Neck, Head, Jaw, WingL, LegL, Tail; Cup кружка, Cocoa1 и Cocoa2 гладь (наклоняется), Mallow1..3 зефирки, Drop1..4 брызги."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
E = [((.6, -.95, 4.55), .42, 'Head', '')]
B = {'Body': (None, (0, 0, .9), (0, 0, 2.2)), 'Neck': ('Body', (0, -.9, 2.0), (0, -1.0, 3.4)), 'Head': ('Neck', (0, -.9, 3.5), (0, -1.2, 5.2)), 'Jaw': ('Head', (0, -1.6, 3.95), (0, -2.8, 3.9)), 'WingL': ('Body', (1.25, -.4, 2.1), (1.9, 1.4, 1.9)), 'LegL': ('Body', (.7, .3, .6), (.8, 0, -.4)), 'Tail': ('Body', (0, 1.5, 1.8), (0, 2.6, 2.8)),
 'Cup': (None, (0, 24, 0), (0, 24, 1)), 'Cocoa': (None, (0, 40, 0), (0, 40, 1))}
for i in range(3): B[f'Mallow{i+1}'] = (None, (0, 52 + 6 * i, 0), (0, 52 + 6 * i, 1))
for i in range(4): B[f'Drop{i+1}'] = (None, (0, 72 + 4 * i, 0), (0, 72 + 4 * i, 1))
m = new('arrive_duck', dict(Main='#ffe03a', Deep='#f5a81c', Light='#fff6b0', Beak='#ff7a1e', BeakD='#d2521a', Mouth='#8a2440', Cup='#25b7c9', CupD='#127a94', CupL='#ffffff', Cocoa='#8a4a2a', CocoaD='#5a2c1e', Foam='#e8c49a', Mal='#fff4f8', MalD='#ffb8d4', Iris='#2a5ac8'), B, E)
skin(m, [('o', 'Body', (0, .15, 1.55), (1.45, 1.85, 1.15), .6), ('l', 'Neck', (0, -.95, 1.9), (0, -.95, 3.5), .85, .6, .5), ('o', 'Head', (0, -.95, 4.2), (1.12, 1.1, 1.0), .35)], (0, -2.4, 0), (2.0, 2.6, 5.6), 700)
m.pipe([(0, 1.6, 1.8), (0, 2.1, 1.9), (0, 2.6, 2.4), (0, 2.7, 3.1)], lambda s: .62 * (1 - s) + .05, ['Main', 'Deep'], 'Tail', 'tail', n=5, sides=6, border=(.6,), tip=True)
for x, z, l in ((0, .1, 1.1), (.3, 0, .8), (-.3, 0, .8)): m.lock([(x, -.8, 5.0), (x * 1.6, -.5, 5.5 + z), (x * 2.2, -.1, 5.2 + l)], .26, .16, (0, 1, .2), ['Main', 'Deep'], 'Head', 'tuft', n=3, border=.6, mirror=False)
G = [[A(w * math.cos(t), y, z + h * math.sin(t)) for t in -np.arange(8) * TAU / 8] for y, z, w, h in ((-1.75, 4.05, .62, .34), (-2.3, 4.0, .85, .2), (-2.9, 4.02, 1.02, .16), (-3.25, 4.1, .7, .1))]
m.loft(G, ['BeakD', 'Beak', 'Beak', 'Beak'], [one('Head')] * 4, 'beak', mirror=False); slab(m, 'Jaw', (0, -2.35, 3.72), (1.3, 1.5, .18), 'BeakD', 'jaw', bev=.06); look(m, E, d=(.68, -.72, .1))
for i, (y, z, l) in enumerate(((-.3, 2.3, 1.7), (.1, 1.95, 1.9), (.35, 1.55, 1.6))): m.lock([(1.3, y - .4, z), (1.75, y + l * .35, z + .05), (1.65, y + l, z + .1)], .52, .2, (1, 0, .2), ['Main', 'Deep'], 'WingL', 'wing', n=4, border=.65, w0=.8)
m.pipe([(.7, .3, .8), (.72, .25, .4), (.75, .2, 0), (.75, .15, -.3)], lambda s: .2, ["Beak"], "LegL", 'leg', n=3, sides=5, mirror=True); slab(m, 'LegL', (.78, -.25, -.35), (.9, 1.2, .2), "Beak", "leg", bev=.05, mirror=True)
drum(m, 'Cup', (0, 24, 0), (0, 24, 4.4), [(0, 0), (0, 2.3), (.05, 2.65), (.35, 3.05), (.62, 3.15), (.92, 3.25), (1, 3.25), (1, 2.9), (.86, 2.85), (.2, 2.5), (.2, 0)], ['CupD', 'CupD', 'Cup', 'CupL', 'Cup', 'CupD', 'CupL', 'CupD', 'CocoaD', 'CocoaD'], 16, 'cup')
m.pipe([(3.0, 24, 3.6), (4.9, 24, 3.9), (5.0, 24, 1.3), (2.8, 24, 1.4)], lambda s: .42, ['CupD'], 'Cup', 'cup', n=8, sides=7, mirror=False)
drum(m, 'Cocoa', (0, 40, -.5), (0, 40, .1), [(0, 0), (0, 2.75), (.8, 2.82), (1, 2.66), (1, 2.1), (1, 0)], ['CocoaD', 'CocoaD', 'Foam', 'Foam', 'Cocoa'], 16, 'cup')
for i, s in enumerate((1.0, .85, .75)): slab(m, f'Mallow{i+1}', (0, 52 + 6 * i, 0), (1.35 * s, 1.35 * s, 1.1 * s), ('Mal', 'Mal', 'Mal'), 'hard', bev=.28); [ball(m, (.5 * s * a, 52 + 6 * i - .66 * s * b, -.3 * s), (.17, .13, .34 * s), 'Cocoa', f'Mallow{i+1}', 'hard', (4, 6), mirror=False) for a, b in ((1, 1), (-.4, 1), (-1, -1), (.6, -1))]
for i in range(4): ball(m, (0, 72 + 4 * i, 0), (.26, .26, .62), 'Cocoa', f'Drop{i+1}', 'round', (5, 7), mirror=False)
if __name__ == '__main__': show(m, Cup=(-9, -24, 0), Cocoa=(-9, -40, 4.6), Mallow1=(-10.5, -51, 5), Mallow2=(5, -58, 1), Mallow3=(7, -64, 1), Drop1=(4, -74, 3))
