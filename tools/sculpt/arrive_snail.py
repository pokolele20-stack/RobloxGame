"""Улитка-гонщица, житель обочины лесного мира. На раковине вертушка из кленовых крылаток: раскрутится и несётся рядом с санями.
Силуэт: раковина колесом, над ней вертушка, глаза на длинных стебельках. Под раковиной трусы в сердечко: видно, когда та уезжает вперёд.
Кости: Body нога, Neck, Head, Jaw, StalkL, StalkL2, Tail; Shell раковина с Prop вертушкой ездит сама."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
E = [((.95, -3.2, 6.1), .62, 'StalkL2', '')]
m = new('arrive_snail', dict(Main='#ffb98a', Deep='#d97f6a', Light='#ffdcb8', Shell='#7a4fc0', ShellL='#b98cf0', Gold='#ffc445', Wing='#ff5a3c', WingL='#ffb13c', Seed='#7a4a2a', Short='#fffaf0', Heart='#f0415f', Iris='#2f8f5a'), {
 'Body': (None, (0, .5, .3), (0, .5, 1.5)), 'Neck': ('Body', (0, -1.4, 1.1), (0, -2.4, 2.6)), 'Head': ('Neck', (0, -2.4, 2.7), (0, -2.9, 4.2)), 'Jaw': ('Head', (0, -3.2, 2.7), (0, -3.9, 2.6)), 'StalkL': ('Head', (.5, -2.7, 3.9), (.75, -2.9, 5.0)), 'StalkL2': ('StalkL', (.75, -2.9, 5.0), (.95, -3.1, 6.0)),
 'Tail': ('Body', (0, 2.6, .5), (0, 4.6, .3)), 'Shell': (None, (0, .9, 3.4), (0, .9, 5)), 'Prop': ('Shell', (0, .9, 6.3), (0, .9, 8.5))}, E)
skin(m, [('o', 'Body', (0, .4, .9), (1.15, 2.4, .85), .6), ('l', 'Tail', (0, 2.4, .6), (0, 4.8, .25), .75, .15, .5), ('l', 'Neck', (0, -1.3, 1.0), (0, -2.4, 2.7), .95, .8, .6), ('o', 'Head', (0, -2.7, 3.25), (1.15, 1.1, 1.0), .5), ('o', 'Head', (.45, -3.35, 2.9), (.55, .5, .45), .35), ('l', 'StalkL', (.5, -2.7, 3.9), (.75, -2.9, 5.0), .3, .22, .2), ('l', 'StalkL2', (.75, -2.9, 5.0), (.93, -3.05, 5.8), .22, .24, .2)], (0, -4.4, -.1), (2.0, 5.2, 6.4), 1200, h=.09)
m.poly('Light', [(-5, -.2), (6, -.2), (6, .42), (-5, .42)], 'side'); m.poly('Short', [(-.75, -1), (2.15, -1), (2.15, 3), (-.75, 3)], 'side')
for p in ((.95, .5, 1.05), (.75, 1.5, 1.2), (.35, -.1, 1.7)): ball(m, p, (.28, .28, .24), 'Heart', 'Body', 'round', (4, 7))
slab(m, 'Jaw', (0, -3.45, 2.5), (.95, .6, .26), 'Deep', 'jaw', taper=(1.15, 1.05), bev=.06)
look(m, E, d=(.35, -.95, .05)); ball(m, (.78, -3.42, 3.3), (.32, .16, .2), 'Heart', 'Head', 'round', (4, 7))
c = A(0, .9, 3.4); drum(m, 'Shell', tuple(c - A(1.25, 0, 0)), tuple(c + A(1.25, 0, 0)), [(0, 0), (0, 1.5), (.08, 2.45), (.3, 2.85), (.7, 2.85), (.92, 2.45), (1, 1.5), (1, 0)], ['ShellL', 'ShellL', 'Shell', 'Gold', 'Shell', 'ShellL', 'ShellL'], 16, 'shell')
N = 30; S = lambda s: c + A(1.2 + .75 * s ** 1.2, *(((1 - s) * 2.2 + .12) * np.array([math.cos(s * 13 + .4), math.sin(s * 13 + .4)]))); P = [S(i / N) for i in range(N + 1)]; G = []
for i, p in enumerate(P):
    t = unit(P[min(N, i + 1)] - P[max(0, i - 1)]); o = unit(np.cross(t, A(1, 0, 0))); r = .62 * (1 - .55 * i / N); G.append([p + o * r * math.cos(a) + A(1, 0, 0) * r * .8 * math.sin(a) for a in np.arange(7) * TAU / 7])
m.loft([[P[0]]] + G + [[P[-1] + A(.5, 0, 0)]], ['ShellL'] + [('Shell', 'ShellL')[i // 2 % 2] for i in range(N)] + ['Gold'], [one('Shell')] * (N + 3), 'spiral')
drum(m, 'Prop', (0, .9, 5.9), (0, .9, 8.7), [(0, .34), (.8, .2), (.8, .45), (1, .4), (1, 0)], ['Seed', 'Gold', 'Gold', 'Gold'], 7, 'prop')
for q in range(3):
    a = q * TAU / 3; d, s = A(math.cos(a), math.sin(a), 0), A(-math.sin(a), math.cos(a), 0); o = A(0, .9, 8.45); m.lock([o + d * .2, o + d * 2.0 + s * .35 + A(0, 0, .2), o + d * 4.0 + s * .1 + A(0, 0, .55)], .95, .14, (s[0] * .35, s[1] * .35, 1), ['Wing', 'WingL'], 'Prop', 'prop', n=5, border=.6, zig=.1, w0=.5, peak=.55, mirror=False); ball(m, tuple(o + d * .75), (.45, .45, .3), 'Seed', 'Prop', 'prop', (4, 7), mirror=False)
if __name__ == '__main__': shots(m)
