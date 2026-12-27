"""Ёж, житель обочины лесного мира. Идёт караваном с грибом на спине, от страха сворачивается в шар.
Силуэт: колючий холм, острый нос вверх, сверху гриб в полспины. Кости: Head, Jaw, EarL, LegFL, LegBL; Mush гриб и Ball свёрнутый ёж летают сами."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
E = [((.62, -2.75, 2.55), .4, 'Head', '')]
m = new('arrive_hedgehog', dict(Main='#f6d3a0', Deep='#c98f5e', Back='#5a3340', BackD='#3a2030', Spike='#8a5145', SpikeT='#f3c787', Nose='#2a1624', Cap='#e8412f', CapD='#a8232e', Dot='#fff3df', Stem='#ffe9c6', Iris='#4a7a2e'), {
 'Body': (None, (0, .4, 1.2), (0, .4, 3)), 'Head': ('Body', (0, -1.7, 2.1), (0, -3.6, 2.1)), 'Jaw': ('Head', (0, -2.6, 1.5), (0, -3.6, 1.35)), 'EarL': ('Head', (.85, -2.0, 3.0), (1.1, -2.0, 3.5)),
 'LegFL': ('Body', (1.05, -.9, 1.0), (1.1, -1.1, .1)), 'LegBL': ('Body', (1.15, 1.7, 1.0), (1.2, 1.6, .1)), 'Mush': ('Body', (0, .6, 3.9), (0, .6, 6)), 'Ball': (None, (0, 12, 0), (0, 12, 1))}, E)
skin(m, [('o', 'Body', (0, .5, 2.1), (1.75, 2.35, 1.6), .6), ('o', 'Head', (0, -2.05, 2.25), (1.2, 1.2, 1.1), .5), ('l', 'Head', (0, -2.8, 2.0), (0, -3.9, 1.95), .62, .3, .4), ('l', 'LegFL', (1.0, -.9, 1.0), (1.1, -1.15, .3), .45, .4, .25), ('l', 'LegBL', (1.1, 1.6, 1.0), (1.2, 1.45, .3), .5, .42, .25)], (0, -4.6, -.1), (2.2, 3.4, 4.2), 900)
ball(m, (0, -4.2, 2.1), (.32, .28, .28), 'Nose', 'Head', 'nose', (5, 7), mirror=False)
slab(m, 'Jaw', (0, -3.1, 1.42), (.7, 1.0, .26), 'Deep', 'jaw', taper=(1.1, 1.05), bev=.06)
look(m, E, d=(.6, -.85, .1)); ball(m, (.95, -1.9, 3.15), (.42, .2, .46), 'Main', 'EarL', 'ear', (5, 8)); ball(m, (.97, -2.05, 3.15), (.25, .1, .28), 'Deep', 'EarL', 'ear', (4, 7))
ball(m, (0, .75, 2.4), (1.98, 2.4, 1.75), 'Back', 'Body', 'back', (7, 12), mirror=False)
D = [d for d in sphere(150) if d[2] > -.12 and not (d[1] < -.72 and d[2] < .4)]; spikes(m, 'Body', (0, .75, 2.4), (2.0, 2.4, 1.75), D, 1.25, .34, ['Spike', 'SpikeT'], back=(0, .75, .1))
D = [d for d in sphere(26) if d[2] > .25 and d[1] > -.5]; spikes(m, 'Head', (0, -2.0, 2.3), (1.2, 1.15, 1.1), D, .8, .28, ['Spike', 'SpikeT'], back=(0, .6, .3))
def mush(bn, x, y, z, k):
    drum(m, bn, (x, y, z), (x, y, z + 3.25 * k), [(0, 0), (0, .6 * k), (.3, .5 * k), (.52, .62 * k), (.5, 1.75 * k), (.62, 1.86 * k), (.83, 1.42 * k), (.96, .7 * k), (1, 0)], ['Stem', 'Stem', 'Stem', 'Stem', 'CapD', 'Cap', 'Cap', 'Cap'], 11, 'mush')
    for a, r, h, s in ((.4, 1.35, 2.62, .32), (2.1, 1.2, 2.75, .26), (3.6, 1.45, 2.5, .34), (5.0, 1.0, 2.95, .26), (5.8, 1.62, 2.25, .24)): ball(m, (x + r * k * math.cos(a), y + r * k * math.sin(a), z + h * k), (s * k, s * k, s * k * .7), 'Dot', bn, 'mush', (4, 7), mirror=False)
mush('Mush', 0, .6, 3.9, .95)
c = (0, 12, 0); ball(m, c, (1.95, 1.95, 1.95), 'Back', 'Ball', 'back', (8, 12), mirror=False); spikes(m, 'Ball', c, (1.95,) * 3, [d for d in sphere(120) if not (d[1] < -.8)], 1.1, .34, ['Spike', 'SpikeT'], back=(.3, .3, 0)); ball(m, (0, 10.35, .1), (.95, .6, .85), 'Main', 'Ball', 'face', (5, 9), mirror=False); ball(m, (0, 9.75, .25), .28, 'Nose', 'Ball', 'face', (4, 7), mirror=False); ball(m, (.6, 10.0, -.65), (.32, .42, .3), 'Deep', 'Ball', 'face', (4, 7))
if __name__ == '__main__': show(m, Ball=(5.5, -12, 2))
