"""Летучая мышь, житель обочины кристаллов. Хор висит на хрустальной дуге и поёт саням.
Силуэт: уши больше головы, круглое тело, крылья шалью. Кости: Head, Jaw, EarL, WingL, WingL2, LegL; Perch дуга и Note звонкая капля летают сами."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
E = [((.68, -1.15, 3.75), .5, 'Head', '')]
m = new('arrive_bat', dict(Main='#ffb02e', Deep='#c4581c', Fluff='#fff6da', FluffD='#ffdc8a', Ear='#ff7a8a', Wing='#a83a2a', WingL='#f2742e', Nose='#2c1a52', Gem='#eafcff', GemD='#a8d8f4', GemL='#ffffff', Mouth='#7a1f4e', Iris='#ff7ac2'), {
 'Body': (None, (0, 0, .8), (0, 0, 2.4)), 'Head': ('Body', (0, -.1, 2.7), (0, -.3, 4.6)), 'Jaw': ('Head', (0, -1.0, 3.05), (0, -1.6, 2.9)), 'EarL': ('Head', (.75, .1, 4.4), (1.5, .3, 6.4)), 'WingL': ('Body', (1.05, .15, 2.5), (2.6, .2, 2.3)), 'WingL2': ('WingL', (2.7, .25, 2.4), (5.0, .3, 2.0)), 'LegL': ('Body', (.5, .1, .7), (.55, 0, -.3)),
 'Perch': (None, (0, 20, 0), (0, 20, 1)), 'Arc': (None, (0, 60, 0), (0, 60, 1)), 'Arc1': (None, (-7.9, 70, 11), (-7.9, 70, 12)), 'Arc2': (None, (7.9, 80, 11), (7.9, 80, 12)), 'Flash': (None, (0, 90, 0), (0, 90, 1)), **{f'Sh{i+1}': (None, (0, 96 + 4 * i, 0), (0, 96 + 4 * i, 1)) for i in range(5)}, 'Note': (None, (0, 32, 0), (0, 32, 1))}, E)
skin(m, [('o', 'Body', (0, 0, 1.75), (1.35, 1.25, 1.45), .6), ('o', 'Head', (0, -.2, 3.6), (1.45, 1.25, 1.2), .45), ('o', 'Head', (.42, -1.1, 3.25), (.5, .5, .42), .3), ('l', 'LegL', (.5, .1, .8), (.55, 0, -.2), .3, .2, .25)], (0, -2.2, -.5), (2.0, 1.8, 5.2), 900)
for i, d in enumerate(d for d in sphere(46) if d[1] < .1 and -.7 < d[2] < .62): p = A(0, 0, 1.95) + d * A(1.3, 1.22, 1.3); m.lock([p, p + d * .4 + A(0, 0, -.25), p + d * .35 + A(0, 0, -.85)], .42, .22, tuple(d), ['FluffD', 'Fluff'], 'Body', 'fluff', n=3, border=.35, mirror=False)
ball(m, (0, -1.62, 3.55), (.26, .2, .2), 'Nose', 'Head', 'nose', (4, 7), mirror=False); slab(m, 'Jaw', (0, -1.25, 2.93), (.85, .7, .24), 'Main', 'jaw', taper=(1.1, 1.05), bev=.06); slab(m, 'Head', (0, -1.05, 3.02), (.7, .5, .1), 'Mouth', 'mouth', bev=.02)
m.lock([(.35, -1.55, 3.12), (.36, -1.62, 2.95), (.36, -1.62, 2.72)], .1, .08, (0, -1, 0), ['Fluff'], 'Head', 'teeth', n=2)
look(m, E, d=(.45, -.9, .1))
# уши: чаша с розовым нутром
m.lock([(.8, .12, 4.3), (1.25, .15, 5.4), (1.75, .35, 6.9)], .82, .34, (-.2, -1, .1), ['Main', 'Deep'], 'EarL', 'ear', n=5, border=.75, w0=.6, peak=.45); m.lock([(.86, -.2, 4.5), (1.27, -.22, 5.4), (1.66, .02, 6.4)], .5, .12, (-.2, -1, .1), ['Ear'], 'EarL', 'ear', n=4, w0=.6, peak=.45)
# крыло: пальцы и перепонка
def wing():
    S, W = A(1.05, .15, 2.7), A(2.8, .3, 3.5); tips = [A(5.3, .6, 2.6), A(4.6, .55, .7), A(3.2, .45, -.1)]; root = A(1.0, .3, .9); web = [S, W] + tips + [root]
    m.pipe([S, S + (W - S) * .35 + A(0, 0, .2), S + (W - S) * .7 + A(0, 0, .2), W], lambda s: .2 - .04 * s, ['Deep'], 'WingL', 'arm', n=3, sides=5)
    for t in tips: m.pipe([W, W + (t - W) * .33 + A(0, 0, .16), W + (t - W) * .66 + A(0, 0, .16), t], lambda s: .13 - .09 * s, ['Deep'], [('WingL', 0), ('WingL2', .15)], 'arm', n=4, sides=4)
    def sheet(P, Q, R, bn, col):       # перепонка между пальцами: вогнутый край, две стороны
        mid = (Q + R) / 2 + (P - (Q + R) / 2) * .28; o = A(0, .07, 0); V = [P, Q, mid, R]; w = [bn] * 4
        for tri in ((0, 1, 2), (0, 2, 3)):
            a, b, c = (V[k] for k in tri); m.loft([[a - o, b - o, c - o], [a + o, b + o, c + o]], [col], [bn] * 2, 'web'); m.loft([[a - o, b - o, c - o][::-1], [(a + b + c) / 3 - o * 1.02]], [col], [bn] * 2, 'web'); m.loft([[a + o, b + o, c + o], [(a + b + c) / 3 + o * 1.02]], ['Wing'], [bn] * 2, 'web')
    b2 = {'WingL': .3, 'WingL2': .7}; sheet(W, tips[0], tips[1], b2, 'WingL'); sheet(W, tips[1], tips[2], b2, 'Wing'); sheet(W, tips[2], root, {'WingL': .8, 'WingL2': .2}, 'WingL'); sheet(W, root, S, {'WingL': 1.0}, 'Wing')
wing()
# дуга: две колонны и перекладина из кристаллов, начало у земли посередине
def perch():
    for s in (-1, 1):
        x = 7.9 * s; crystal(m, 'Perch', (x, 20, -.6), (x * .97, 20, 12.2), 1.15, n=6, tip=.12, seed=3 + s)
        for dx, dy, h, r, q in ((1.9, .8, 7, .95, .3), (-1.6, -.9, 5, .8, -.25), (.4, 1.9, 4, .7, .1)): crystal(m, 'Perch', (x + dx, 20 + dy, -.5), (x + dx * 1.7 + q, 20 + dy * 1.6, h), r, seed=int(h) + s)
    # целая дуга и две её половины с рваными концами, у каждой начало на своей колонне
    for bn, y, a, b in (('Arc', 60, -8.2, 8.2), ('Arc1', 70, -8.2, -.9), ('Arc2', 80, .9, 8.2)):
        n = 7 if bn == 'Arc' else 4; P = [A(x, y, 11 + 1.4 * math.cos(math.pi * x / 16.4)) for x in np.linspace(a, b, n + 1)]
        if bn != 'Arc':
            e, k = (P[-1], 1) if bn == 'Arc1' else (P[0], -1)
            for dz, l in ((.3, 1.0), (-.25, .7)): crystal(m, bn, e - A(.6 * k, 0, 0), e + A(l * k, .1, dz), .34, seed=int(l * 10))
        bar(bn, P, n)
def bar(bn, P, n):
    for i in range(n): drum(m, bn, P[i] - (P[i + 1] - P[i]) * .06, P[i + 1], [(0, 0), (0, .5), (.5, .66), (1, .48), (1, 0)], ['GemD', 'Gem', 'GemL' if i % 2 else 'Gem', 'GemL'], 6, 'gem', seed=i)
perch()
m.colors['Glow'] = '#ffffff'
for i in range(9): t = TAU * i / 9; l = 5.4 if i % 2 else 3.4; drum(m, 'Flash', (0, 90, 0), (math.cos(t) * l, 90, math.sin(t) * l), [(0, 0), (.12, .75), (1, 0)], ['Glow'], 4, 'star')
for i in range(5): crystal(m, f'Sh{i+1}', (0, 96 + 4 * i, -.75 - .1 * i), (0, 96 + 4 * i, .8 + .12 * (i % 3)), .42 + .06 * (i % 3), tip=.5, seed=i)
drum(m, 'Note', (0, 32, -1.1), (0, 32, 1.3), [(0, 0), (.45, .85), (.6, .85), (1, 0)], ['Gem', 'GemL', 'GemL'], 6, 'gem')
if __name__ == '__main__': show(m, Perch=(0, -17, 0), Note=(-6, -33, 5))
