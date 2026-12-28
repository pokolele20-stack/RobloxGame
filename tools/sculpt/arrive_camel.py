"""Верблюжонок-смельчак, житель обочины пустыни. Летит рядом с санями на ковре.
Силуэт: два горбика, длинная шея, губа, чубчик. Кости: Body, Chest, Neck, Head, Jaw, EarL, ноги, Tail, Hump1, Hump2; Rug1..Rug3 ковёр волной, Roll ковёр свёрнутый."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
E = [((.6, -3.55, 6.15), .46, 'Head', '')]
B = {'Body': (None, (0, .2, 2.2), (0, .2, 3.6)), 'Chest': ('Body', (0, -.2, 2.6), (0, -1.7, 2.9)), 'Neck': ('Chest', (0, -1.7, 2.9), (0, -2.8, 4.9)), 'Head': ('Neck', (0, -2.8, 5.1), (0, -4.0, 5.9)), 'Jaw': ('Head', (0, -3.5, 5.3), (0, -4.7, 5.2)), 'EarL': ('Head', (.65, -2.75, 6.5), (1.4, -2.6, 7.0)),
 'LegFL': ('Chest', (.8, -1.15, 1.9), (.9, -1.2, .2)), 'LegBL': ('Body', (.85, 1.35, 1.9), (.95, 1.35, .2)), 'Tail': ('Body', (0, 2.2, 2.8), (0, 2.8, 1.6)), 'Hump1': ('Chest', (0, -.75, 3.6), (0, -.8, 4.9)), 'Hump2': ('Body', (0, 1.0, 3.6), (0, 1.1, 4.8)),
 'Rug1': (None, (0, 17.5, 0), (0, 21.8, 0)), 'Rug2': ('Rug1', (0, 21.8, 0), (0, 26.2, 0)), 'Rug3': ('Rug2', (0, 26.2, 0), (0, 30.5, 0)), 'Roll': (None, (0, 44, 0), (0, 44, 1))}
m = new('arrive_camel', dict(Main='#fff0d0', Deep='#d9a060', Light='#ffffff', Tuft='#8c4a26', Hoof='#4a2e2a', Nose='#3c2028', Rug='#e02f4c', RugD='#8c1c48', RugL='#ffb52e', RugB='#2a50d8', RugC='#fff0cf', Iris='#3a7ad8'), B, E)
skin(m, [('o', 'Body', (0, .85, 2.75), (1.2, 1.5, 1.1), .6), ('o', 'Chest', (0, -.75, 2.8), (1.15, 1.4, 1.1), .6), ('l', 'Neck', (0, -1.6, 2.9), (0, -2.8, 5.0), .82, .6, .5), ('o', 'Head', (0, -3.0, 5.85), (.98, 1.05, .9), .4), ('l', 'Head', (0, -3.5, 5.75), (0, -4.6, 5.55), .7, .56, .35), ('o', 'Hump1', (0, -.75, 4.15), (.72, .72, .95), .4), ('o', 'Hump2', (0, 1.05, 4.1), (.7, .72, .9), .4),
 ('l', 'LegFL', (.8, -1.15, 2.0), (.92, -1.2, .3), .5, .32, .35), ('l', 'LegBL', (.85, 1.35, 2.0), (.95, 1.35, .3), .56, .34, .35)], (0, -5.6, -.1), (2.0, 2.8, 7.2), 1350)
m.poly('Light', [(-6, -.4), (3, -.4), (3, .0), (1.6, 1.9), (-1.4, 1.9), (-2.4, 3.6), (-3.4, 5.0), (-4.0, 5.65), (-6, 5.6)], 'side')
for bn, x, y in (('LegFL', .92, -1.25), ('LegBL', .95, 1.3)):
    for s in (-1, 1): ball(m, (x + .16 * s, y - .16, .16), (.24, .42, .24), 'Hoof', bn, 'hoof', (4, 7))
ball(m, (.22, -5.0, 5.72), (.12, .1, .09), 'Nose', 'Head', 'nose', (4, 6)); slab(m, 'Jaw', (0, -4.1, 5.08), (.95, 1.5, .3), 'Deep', 'jaw', taper=(1.1, 1.05), bev=.1); slab(m, 'Head', (0, -4.15, 5.25), (.75, 1.2, .08), 'RugD', 'mouth', bev=.02); slab(m, 'Head', (0, -5.0, 5.18), (.42, .16, .3), 'White', 'teeth', bev=.03)
look(m, E, d=(.72, -.68, .12)); m.lock([(.7, -2.75, 6.4), (1.2, -2.7, 6.8), (1.7, -2.6, 6.9)], .38, .2, (0, -1, .2), ['Main', 'Deep'], 'EarL', 'ear', n=4, border=.6)
def tuft(bn, c, r, n, l):
    for d in sphere(n * 2):
        if d[2] < .15: continue
        p = A(*c) + d * A(*r); m.lock([p, p + d * l * .5 + A(0, .05, .1), p + d * l * .8 + A(0, .3, l * .2)], .34, .22, tuple(np.cross(d, A(1, .2, 0))), ['Tuft', 'Deep'], bn, 'tuft', n=3, border=.5, mirror=False)
tuft('Hump1', (0, -.75, 4.35), (.55, .55, .75), 9, .7); tuft('Hump2', (0, 1.05, 4.3), (.55, .55, .7), 9, .7); tuft('Head', (0, -2.85, 6.4), (.5, .5, .35), 8, .8)
for s in (.15, .4, .65, .9): p = A(0, -1.6, 2.9) + (A(0, -2.8, 5.0) - A(0, -1.6, 2.9)) * s + A(0, -.55, -.25); m.lock([p, p + A(0, -.3, -.3), p + A(0, -.25, -.85)], .42, .24, (0, -1, 0), ['Tuft', 'Deep'], 'Neck', 'tuft', n=3, border=.5, mirror=False)
m.pipe([(0, 2.1, 2.9), (0, 2.6, 2.6), (0, 2.8, 2.0), (0, 2.85, 1.6)], lambda s: .14, ['Deep'], 'Tail', 'tail', n=5, sides=5, mirror=False); ball(m, (0, 2.85, 1.35), (.26, .26, .42), 'Tuft', 'Tail', 'round', (5, 7), mirror=False)
# ковёр: полосы поперёк, кайма, кисти
Y = np.linspace(17.5, 30.5, 14); W = 3.5; cz = .12
def wt(y): u = (y - 17.5) / 13 * 3 - .5; i = int(np.clip(math.floor(u), 0, 1)); f = float(np.clip(u - i, 0, 1)); return {f'Rug{i+1}': 1 - f, f'Rug{i+2}': f}
for i in range(13):
    a, b = Y[i], Y[i + 1]; c = ['RugL', 'RugB', 'Rug', 'RugC', 'Rug', 'RugD', 'RugL', 'RugD', 'Rug', 'RugC', 'Rug', 'RugB', 'RugL'][i]
    for x0, x1, q in ((-W, -W + .5, 'RugL'), (-W + .5, W - .5, c), (W - .5, W, 'RugL')): R = [[A(x1, y, -cz), A(x1, y, cz), A(x0, y, cz), A(x0, y, -cz)][::-1] for y in (a, b)]; m.loft(R, [q], [wt(a), wt(b)], 'rug', mirror=False)
    if i in (3, 6, 9):
        for x in (-1.8, 0, 1.8): slab(m, f'Rug{1 + i // 4}', (x, (a + b) / 2, .16), (.75, .75, .14), 'RugL' if c != 'RugL' else 'RugB', 'rug', rot=(0, 0, math.pi / 4), bev=.03)
for y, s, bn in ((17.5, -1, 'Rug1'), (30.5, 1, 'Rug3')):
    for x in np.linspace(-3.2, 3.2, 8): m.lock([(x, y, 0), (x, y + .4 * s, -.05), (x, y + 1.0 * s, -.15)], .24, .16, (0, 0, 1), ['RugC', 'RugL'], bn, 'rug', n=3, border=.4, w0=.8, mirror=False)
q = [(0, 1.05, 'RugL'), (0, 2.0, 'RugL'), (.07, 2.0, 'Rug'), (.3, 2.0, 'RugB'), (.4, 2.0, 'Rug'), (.6, 2.0, 'RugC'), (.7, 2.0, 'Rug'), (.93, 2.0, 'RugL'), (1, 2.0, 'RugD'), (1, 1.05, 'RugD'), (.8, 1.0, 'RugD'), (.2, 1.0, 'RugD'), (0, 1.05, 'RugD')]
drum(m, 'Roll', (-3.5, 44, 0), (3.5, 44, 0), [(a, b) for a, b, c in q], [c for a, b, c in q], 12, 'rug')
slab(m, 'Roll', (0, 42.2, -1.35), (7.0, 2.6, .24), ('RugD', 'Rug', 'Rug'), 'rug', rot=(-.35, 0, 0), bev=.04)
if __name__ == '__main__': show(m, Rug1=(0, -24, -1.2), Roll=(0, -36.5, 2.0))
