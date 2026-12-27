"""Саламандра-сноубордист, житель обочины кристаллов. Дремлет на осколке, а с санями несётся по обочине, как на доске.
Силуэт: длинное тело дугой, гребень из самоцветов, хвост. Кости: quad, Neck нет, Tail..Tail3, EarL гребешки у щёк; Board осколок и Half и Half2 его половины ездят сами."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
B, P, H = quad(L=2.3, w=.95, h=1.45, head=1.05, hy=.25, legs=.36, neck=.62); E = [(tuple(H + A(.72, -.35, .42)), .45, 'Head', '')]
m = new('arrive_newt', dict(Main='#1f2b63', Deep='#121a44', Spot='#ffd23f', SpotD='#ff8a2a', Belly='#ffb84a', Gem='#ff5fb0', GemD='#c22f8c', GemL='#ffc3ea', Ice='#7de0ff', IceD='#4a92e8', IceL='#e2fbff', Mouth='#7a1f4e', Iris='#ff9a2a'), {**B,
 'EarL': ('Head', tuple(H + A(.9, .35, .3)), tuple(H + A(1.9, .9, .9))), 'Tail': ('Body', (0, 2.0, 1.4), (0, 4.2, 1.0)), 'Tail2': ('Tail', (0, 4.2, 1.0), (0, 6.2, .9)), 'Tail3': ('Tail2', (0, 6.2, .9), (0, 8.4, 1.6)), 'Board': (None, (0, 24, 0), (0, 24, 1)), 'Half': (None, (0, 42, 0), (0, 42, 1)), 'Half2': (None, (0, 60, 0), (0, 60, 1))}, E)
P.append(('o', 'Head', tuple(H + A(0, -.75, -.12)), (.85, .75, .5), .4)); skin(m, P, (0, -5.2, -.1), (2.2, 3.4, 4), 1200)
m.poly('Belly', [(-5, -.3), (4, -.3), (4, .95), (-3.2, .95), (-3.6, 1.9), (-5, 1.75)], 'side')
for p, r in (((.75, -1.1, 2.0), .42), ((.9, .2, 1.75), .5), ((.7, 1.4, 1.95), .46), ((.35, -.4, 2.28), .34), ((.3, 1.0, 2.3), .32), ((.55, -2.9, 3.02), .26)): ball(m, p, (r * .8, r, r * .55), 'Spot', 'Chest' if p[1] < -.2 and p[1] > -2 else 'Head' if p[1] < -2 else 'Body', 'spot', (4, 8))
slab(m, 'Jaw', tuple(H + A(0, -.7, -.5)), (1.25, .95, .22), 'Belly', 'jaw', taper=(1.1, 1.05), bev=.08); look(m, E, d=(.6, -.75, .3))
for i in range(3): a = H + A(.85, .3 + .18 * i, .45 - .4 * i); m.lock([a, a + A(.55, .45, .35 - .25 * i), a + A(1.0, 1.15, .6 - .45 * i)], .3, .16, (.4, -1, .2), ['SpotD', 'Spot'], 'EarL', 'ear', n=3, border=.5)
for i, y in enumerate((-1.6, -.7, .25, 1.2, 2.0)): h = (.75, 1.05, 1.2, 1.0, .7)[i]; crystal(m, 'Chest' if y < -.3 else 'Body', (0, y, 2.05), (0, y + .35, 2.25 + h), .34, seed=i)
T = [(0, 1.9, 1.4), (0, 4.0, 1.2), (0, 6.2, .2), (0, 8.4, 1.9)]; tail(m, T, lambda s: .8 * (1 - s) ** .75 + .06, ['Main', 'SpotD', 'Main', 'Spot'], [('Tail', 0), ('Tail2', .34), ('Tail3', .67)], n=12, border=(.3, .5, .8), zig=.04)
def shard(bn, y0, a, b, tip_=True):
    """Доска: длинный гранёный осколок, нос задран."""
    G = []
    for s in np.linspace(a, b, 7): w = 2.0 * (1 - abs(s) ** 3 * .8) + (0 if abs(s) < .99 else -.35); z = 1.6 * max(0, -s - .55) ** 1.5 * 3; y = y0 + 6.6 * s; G.append([A(w, y, .55 + z), A(w * .45, y, .95 + z), A(-w * .45, y, .95 + z), A(-w, y, .55 + z), A(-w * .5, y, .1 + z), A(w * .5, y, .1 + z)][::-1])
    n0 = len(m.t); m.loft([[sum(G[0]) / 6]] + G + [[sum(G[-1]) / 6]], ['Ice'], [one(bn)] * 9, 'ice', mirror=False); shade(m, n0, 'IceL', 'Ice', 'IceD')
shard('Board', 24, -1, 1); shard('Half', 42, -1, .02); shard('Half2', 60, -.02, 1)
if __name__ == '__main__': show(m, Board=(0, -24, -1.1), Half=(5.5, -42, 0), Half2=(5.5, -58, 0))
