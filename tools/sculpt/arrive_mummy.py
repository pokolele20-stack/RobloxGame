"""Мумия котёнка, житель обочины пустыни. Спит в саркофаге, который откопали фенеки.
Силуэт: бинты, уши, глаза плошками, хвост ленты. Кости: biped, EarL, Rag лента; Box саркофаг, Lid крышка, Sand куча."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
E = [((.62, -1.15, 5.25), .52, 'Head', '')]; B, P = biped(w=.85, head=1.0, arm=1.1)
m = new('arrive_mummy', dict(Main='#fff6e0', Deep='#c9a878', Shade='#5a3c5c', Iris='#22c9b0', Gold='#ffc63a', GoldD='#c97f22', Blue='#2456c9', BlueL='#35b8e8', Red='#e2483c', Stone='#3a2450', Sand='#e8a84e', SandD='#b8743a'), {**B,
 'EarL': ('Head', (.8, .1, 6.1), (1.2, .2, 7.2)), 'Rag': ('Spine', (0, .95, 3.4), (0, 1.6, 2.0)), 'Rag2': ('Rag', (0, 1.6, 2.0), (0, 2.2, .7)), 'Box': (None, (0, 24, 0), (0, 24, 1)), 'Lid': (None, (0, 44, 0), (0, 44, 1)), 'Sand': (None, (0, 64, 0), (0, 64, 1))}, E)
skin(m, P, (0, -2.6, -.1), (2.4, 1.8, 6.8), 900)
def wrap(bn, c, r, tilt, z, w=.42):
    """Бинт кольцом вокруг эллипсоида, внахлёст и с наклоном."""
    c = A(*c); n = 12; k = math.sqrt(max(.05, 1 - z * z)); G = []
    for h, o in ((-w / 2, 1.0), (-w / 2, 1.075), (w / 2, 1.085), (w / 2, 1.0)): G.append([c + A(math.cos(TAU * j / n) * r[0] * k * o, math.sin(TAU * j / n) * r[1] * k * o, z * r[2] + h + tilt * math.cos(TAU * j / n)) for j in range(n)])
    m.loft(G, ['Deep', 'Main', 'Deep'], [one(bn)] * 4, 'wrap', mirror=False)
for z, t in ((-.62, .1), (.44, .12), (.74, -.08)): wrap('Head', (0, -.3, 5.2), (1.42, 1.27, 1.22), t, z, .4)
for z, t in ((-.55, .12), (-.1, -.12), (.4, .14)): wrap('Body', (0, 0, 1.6), (1.36, 1.44, 1.5), t, z, .46)
for z, t in ((-.05, .14), (.42, -.1)): wrap('Spine', (0, -.05, 3.2), (1.1, 1.1, 1.25), t, z, .4)
slab(m, 'Jaw', (0, -1.3, 4.3), (.9, .75, .26), 'Deep', 'jaw', taper=(1.1, 1.05), bev=.07); look(m, E, skin_=('Main', 'Shade'), d=(.35, -.93, .05))
m.lock([(.75, 0, 5.95), (1.05, .05, 6.7), (1.25, .15, 7.3)], .6, .26, (-.1, -1, .1), ['Main', 'Deep'], 'EarL', 'ear', n=4, border=.6, w0=.8)
for a, b, q in (((0, .95, 3.5), (0, 1.6, 2.0), 'Rag'), ((0, 1.6, 2.0), (.2, 2.3, .6), 'Rag2')): a, b = A(*a), A(*b); m.lock([a, (a + b) / 2 + A(.1, .2, 0), b], .34, .08, (0, 1, .3), ['Main', 'Deep'], q, 'wrap', n=4, border=.7, w0=.9, peak=.5, mirror=False)
def coffin(bn, y0, top):
    """Саркофаг стоя: гроб с плечами. top: крышка с лицом, иначе ящик с тёмным нутром."""
    O = [(-1.7, 0), (1.7, 0), (2.35, 5.6), (1.9, 7.2), (.95, 8.6), (-.95, 8.6), (-1.9, 7.2), (-2.35, 5.6)]
    ring = lambda k, y: [A(x * k, y0 + y, 4.3 + (z - 4.3) * (1 - (1 - k) * .55)) for x, z in O]
    if top:
        m.loft([[A(0, y0 + .3, 4.2)], ring(.8, .3), ring(1.0, .3), ring(1.0, -.25), ring(.86, -.7), [A(0, y0 - .95, 4.6)]], ['Stone', 'GoldD', 'Gold', 'Gold', 'Gold'], [one(bn)] * 6, 'gold', mirror=False)
        for s in (-1, 1):
            slab(m, bn, (.42 * s, y0 - .98, 6.75), (.42, .2, .22), 'Stone', 'gold', bev=.04)
            m.lock([(.95 * s, y0 - .7, 7.5), (1.45 * s, y0 - .75, 6.4), (1.25 * s, y0 - .75, 5.2)], .5, .3, (0, -1, 0), ['Blue', 'BlueL'], bn, 'gold', n=4, border=.5, w0=.7, mirror=False)
        slab(m, bn, (0, y0 - 1.02, 6.1), (.5, .2, .14), 'Red', 'gold', bev=.03); slab(m, bn, (0, y0 - .85, 7.75), (1.9, .4, .5), 'Blue', 'gold')
        for i, (z, c) in enumerate(((4.7, 'Blue'), (3.9, 'Red'), (3.1, 'BlueL'), (2.3, 'Blue'), (1.5, 'Red'))): slab(m, bn, (0, y0 - .62, z), (3.2 - .22 * i, .55, .36), c, 'gold', bev=.05)
    else:
        m.loft([[A(0, y0 + 2.1, 4.3)], ring(.82, 2.1), ring(1.0, 1.7), ring(1.0, 0), ring(.84, 0), ring(.82, 1.3), [A(0, y0 + 1.3, 4.3)]], ['GoldD', 'GoldD', 'Gold', 'Gold', 'Stone', 'Stone'], [one(bn)] * 7, 'gold', mirror=False)
        for z, c in ((1.2, 'Blue'), (3.0, 'Red'), (4.8, 'BlueL')):
            for s in (-1, 1): k = 1.7 + .65 * z / 5.6; slab(m, bn, (k * s, y0 + .85, z), (.3, 1.5, .4), c, 'gold', bev=.05)
coffin('Box', 24, False); coffin('Lid', 44, True)
n0 = len(m.t)
for x, y, r, h in ((0, 0, 4.2, 1.5), (2.9, .5, 2.2, 1.0), (-3.1, .2, 2.4, 1.2), (.4, 2.2, 2.6, 1.1)): ball(m, (x, 64 + y, -.2), (r, r * .8, h), 'Sand', 'Sand', 'sand', (6, 11), mirror=False)
shade(m, n0, 'Sand', 'SandD', 'SandD', .5)
if __name__ == '__main__': show(m, Box=(5.5, -24, 0), Lid=(-5.5, -44, 0), Sand=(0, -57, 0))
