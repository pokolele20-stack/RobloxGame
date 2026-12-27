"""Жук-рогач, скакун двух мышат на обочине грибного леса.
Силуэт: рога рулём, выпуклая спина, шесть лап. Кости: Body, Head, HornL рога, AntL усы, LegFL LegML LegBL и ShinFL ShinML ShinBL, ElyL надкрылья, FlapL крылья, ReinL поводья, Saddle седло."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
E = [((1.42, -4.25, 3.2), .6, 'Head', '')]
legs = {'F': (-2.3, -3.6), 'M': (.2, .3), 'B': (2.2, 3.7)}
B = {'Body': (None, (0, 1, 2.0), (0, 1, 3.4)), 'Head': ('Body', (0, -3.0, 2.4), (0, -4.8, 2.4)), 'Jaw': ('Head', (0, -4.2, 1.9), (0, -5.2, 1.7)), 'HornL': ('Head', (.95, -5.0, 2.6), (1.7, -8.0, 4.6)), 'AntL': ('Head', (1.5, -4.6, 2.5), (3.0, -5.6, 2.9)), 'ElyL': ('Body', (.4, -1.4, 4.0), (1.6, 4.0, 3.0)), 'FlapL': ('Body', (.7, -1.0, 3.9), (5.5, 1.6, 4.4)), 'ReinL': ('Head', (1.6, -6.9, 3.0), (.95, -2.5, 6.8)), 'Saddle': ('Body', (0, -.6, 4.6), (0, -.6, 5.4))}
for k, (y, f) in legs.items(): B[f'Leg{k}L'] = ('Body', (1.7, y, 1.8), (3.4, (y + f) / 2, 2.3)); B[f'Shin{k}L'] = (f'Leg{k}L', (3.4, (y + f) / 2, 2.3), (4.2, f, .1))
m = new('arrive_beetle', dict(Main='#2f8cff', Deep='#1a4ab8', Light='#8fd8ff', Horn='#ffb02e', HornD='#d9661e', Belly='#ffd9a0', Wing='#e8fbff', Under='#ff7a4a', Saddle='#ff4a7a', SaddleD='#b0204f', Gold='#ffe07a', Iris='#ff7a1e'), B, E)
P = [('o', 'Body', (0, 1.0, 2.3), (2.25, 3.3, 1.5), .6), ('o', 'Body', (0, -1.9, 2.5), (2.0, 1.35, 1.45), .5), ('o', 'Head', (0, -4.1, 2.45), (1.6, 1.25, 1.1), .3)]
skin(m, P, (0, -6, .3), (2.8, 5, 4.6), 1100); m.poly('Belly', [(-6, 0), (5, 0), (5, 1.5), (-6, 1.6)], 'side')
look(m, E, d=(.72, -.62, .3)); slab(m, 'Jaw', (0, -4.75, 1.62), (1.5, .95, .26), 'Belly', 'jaw', taper=(1.05, 1.0), bev=.08); ball(m, (0, -5.25, 2.2), (.3, .2, .2), 'Deep', 'Head', 'nose', (4, 7), mirror=False)
# рога: руль мотоцикла, с отростком и рукояткой
H = [(.9, -4.9, 2.7), (1.7, -7.2, 2.9), (3.4, -8.0, 5.4), (1.9, -8.6, 7.0)]
m.pipe(H, lambda s: .52 - .34 * s, ['HornD', 'Horn', 'Horn'], 'HornL', 'horn', n=11, sides=7, border=(.15, .8), wave=.05, mirror=True); m.lock([(2.35, -7.35, 4.3), (1.6, -8.0, 4.7), (1.05, -8.2, 5.3)], .3, .28, (0, -1, 0), ['Horn', 'HornD'], 'HornL', 'horn', n=4, border=.6); m.lock([(2.55, -7.7, 5.6), (3.3, -8.2, 6.1), (3.5, -8.2, 6.9)], .26, .24, (0, -1, 0), ['Horn', 'HornD'], 'HornL', 'horn', n=4, border=.6)
m.pipe([(1.5, -4.7, 2.3), (2.4, -5.4, 2.2), (3.0, -5.9, 2.8), (3.5, -6.0, 3.5)], lambda s: .12 + .1 * s, ['Deep', 'Gold'], 'AntL', 'ant', n=6, sides=5, border=(.6,), mirror=True)
for k, (y, f) in legs.items():
    a, b, c = (1.6, y, 1.9), (3.5, (y + f) / 2, 2.55), (4.3, f, .1); m.pipe([a, tuple((A(*a) + A(*b)) / 2 + A(0, 0, .4)), b], lambda s: .36 - .06 * s, ['Deep', 'Main'], f'Leg{k}L', 'leg', n=5, sides=6, border=(.4,), mirror=True, tip=False)
    m.pipe([b, tuple((A(*b) + A(*c)) / 2 + A(.35, 0, .25)), c], lambda s: .32 - .16 * s, ['Main', 'HornD'], f'Shin{k}L', 'leg', n=6, sides=6, border=(.62,), mirror=True, tip=False); ball(m, b, (.36, .36, .36), 'Deep', f'Shin{k}L', 'leg', (4, 7)); ball(m, (c[0] + .1, c[1] - .25, .14), (.34, .52, .2), 'HornD', f'Shin{k}L', 'leg', (4, 7))
m.pipe([(1.55, -6.9, 3.05), (1.5, -5.6, 3.9), (1.3, -4.0, 4.9), (.95, -2.5, 6.8)], lambda s: .1, ['SaddleD'], 'ReinL', 'hard', n=7, sides=5, tip=False, mirror=True)
# под надкрыльями тёплая спинка, крылья, сами надкрылья половинками яйца
ball(m, (0, 1.4, 2.75), (2.0, 2.9, 1.5), 'Under', 'Body', 'round', (6, 11), mirror=False)
def ely():
    G = []; C = A(0, 1.3, 2.35); R = A(2.62, 3.75, 2.2)
    for i in range(9):
        u = math.pi * (.04 + .92 * i / 8); G.append([C + R * A(math.sin(u) * math.sin(v), -math.cos(u), math.sin(u) * math.cos(v)) for v in np.linspace(.03, 1.72, 7)])
    I = [[C + (p - C) * .93 for p in g] for g in G]; rings = [g + q[::-1] for g, q in zip(G, I)]; n0 = len(m.t); m.loft([[sum(rings[0]) / 14]] + rings + [[sum(rings[-1]) / 14]], ['Deep', 'Main', 'Main', 'Light', 'Main', 'Main', 'Main', 'Deep', 'Deep', 'Deep'], [one('ElyL')] * 11, 'shell')
ely()
for p, r in (((1.35, -.6, 3.98), .42), ((1.75, 1.4, 3.98), .5), ((1.3, 3.2, 3.78), .4)): ball(m, p, (r, r, r * .5), 'Gold', 'ElyL', 'spot', (4, 8), rot=(0, 30, 0))
for y, l, w in ((-.2, 7.2, 1.35), (1.6, 5.8, 1.1)): m.lock([(.6, -.8, 3.85), (3.2, y * .7 + .3, 4.6), (l, y * 1.8 + 1.2, 4.7)], w, .07, (0, 0, 1), ['Light', 'Wing'], 'FlapL', 'web', n=6, border=.3, w0=.3, peak=.7)
# седло на двоих
slab(m, 'Saddle', (0, -.2, 4.35), (2.0, 4.6, .5), ('SaddleD', 'Saddle', 'Saddle'), 'saddle', taper=(.85, .95), bev=.18); slab(m, 'Saddle', (0, 2.1, 4.75), (1.7, .5, .9), ('SaddleD', 'Saddle', 'Gold'), 'saddle', bev=.15); slab(m, 'Saddle', (0, -2.4, 4.6), (1.5, .45, .6), ('SaddleD', 'Saddle', 'Gold'), 'saddle', bev=.15)
if __name__ == '__main__': show(m)
