"""Игуана у костра: обочина лавы, сценка camp. Двое жарят зефир.
Силуэт: гребень, полосатый хвост, прутик длиннее самой. Кости: biped, Tail..Tail3; Stick прутик, Mal зефир, Coal уголёк, Flame1 и Flame2 огонь, Log бревно, Fire костёр."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
E = [((.78, -1.05, 5.35), .5, 'Head', '')]; B, P = biped(w=.78, head=.95, arm=.95)
free = {n: (None, (0, y, 0), (0, y, 1)) for n, y in (('Stick', 24), ('Mal', 34), ('Coal', 40), ('Flame1', 46), ('Flame2', 54), ('Log', 66), ('Fire', 78))}
m = new('arrive_iguana', dict(Main='#1fd6b4', Deep='#0c7f8c', Light='#c9ffe0', Crest='#ffe03a', CrestD='#ff9a2a', Mouth='#8a2450', Wood='#a8663a', WoodD='#6b3a26', Cut='#f0c58a', Mal='#fff6f2', MalD='#ffc4c8', Coal='#2a2030', Fire='#ff6a1e', FireL='#ffee3a', Tip='#ff7a1e', Hot='#ffffff', Iris='#d2381e'), {**B, **free,
 'Tail': ('Body', (0, 1.0, .9), (0, 2.6, .8)), 'Tail2': ('Tail', (0, 2.6, .8), (0, 4.4, 1.3)), 'Tail3': ('Tail2', (0, 4.4, 1.3), (0, 5.6, 2.9))}, E)
skin(m, P + [('o', 'Head', (0, -1.35, 4.85), (.95, .85, .62), .35)], (0, -2.8, -.1), (2.4, 1.8, 6.8), 1150)
m.poly('Light', [(-.85, .4), (.85, .4), (.95, 1.6), (.7, 3.2), (.42, 4.0), (-.42, 4.0), (-.7, 3.2), (-.95, 1.6)], 'front', far=-.3, both=False)
slab(m, 'Jaw', (0, -1.5, 4.32), (1.35, 1.15, .28), ('Light', 'Light', 'Mouth'), 'jaw', taper=(1.05, 1.05), bev=.08)
for s in (-1, 1): ball(m, (.3 * s, -2.12, 5.12), (.09, .08, .09), 'Dark', 'Head', 'nose', (4, 6), mirror=False)
look(m, E, d=(.66, -.8, .08))
for i, (y, z, h, bn) in enumerate(((-.75, 6.25, 1.0, 'Head'), (-.1, 6.4, 1.35, 'Head'), (.55, 6.1, 1.25, 'Head'), (.85, 5.3, 1.0, 'Head'), (1.0, 3.7, 1.05, 'Spine'), (1.2, 2.8, 1.0, 'Spine'), (1.35, 1.9, .9, 'Body'))):
    m.lock([(0, y, z), (0, y + .3 * h, z + .55 * h), (0, y + .75 * h, z + .8 * h)], .5, .2, (1, 0, 0), ['CrestD', 'Crest'], bn, 'crest', n=3, border=.35, w0=1.0, mirror=False)
T = [(0, .9, .9), (0, 2.9, .3), (0, 4.6, 1.1), (0, 5.4, 3.6)]
m.pipe(T, lambda s: .82 * (1 - s) ** .8 + .1, ['Main', 'Deep'] * 3, [('Tail', 0), ('Tail2', .34), ('Tail3', .68)], 'tail', n=12, sides=8, border=(.17, .34, .51, .68, .85), tip=True)
# прутик с сучком, зефир поверх, уголёк, огонь двух размеров
drum(m, 'Stick', (0, 24, -1.0), (0, 24, 6.2), [(0, 0), (0, .2), (.5, .17), (1, .1), (1, 0)], ['WoodD', 'WoodD', 'Wood', 'Cut'], 6, 'wood'); drum(m, 'Stick', (0, 24, 2.6), (.55, 24, 3.5), [(0, .1), (1, .07), (1, 0)], ['Wood', 'Cut'], 5, 'wood')
drum(m, 'Mal', (0, 34, -.75), (0, 34, .75), [(0, 0), (0, .62), (.12, .78), (.88, .78), (1, .62), (1, 0)], ['MalD', 'MalD', 'Mal', 'Mal', 'Mal'], 10, 'round')
ball(m, (0, 40, 0), (.62, .62, .7), ['Coal', 'Dark', 'Coal', 'Coal'], 'Coal', 'hard', (5, 7), mirror=False)
def flame(bn, y, h, r, out='Tip', core='FireL'):
    """Три языка вокруг высокого: жёлтые, кончики рыжие, у корня белый жар."""
    drum(m, bn, (0, y, -.3 * h), (.12 * r, y, h), [(0, 0), (.14, r * .8), (.3, r * .92), (.55, r * .6), (.8, r * .24), (1, 0)], ['Hot', core, core, core, out], 8, 'glow', wob=.08, seed=int(y))
    for i in range(5):
        t = TAU * i / 5 + .5; c, s = math.cos(t), math.sin(t); k = .8 + .3 * (i % 2); drum(m, bn, (c * r * .55, y + s * r * .55, -.12 * h), (c * r * 1.05, y + s * r * 1.05, .62 * h * k), [(0, 0), (.2, r * .42), (.45, r * .4), (1, 0)], [core, core, out], 5, 'glow')
flame('Flame1', 46, 2.0, .9); flame('Flame2', 54, 4.6, 1.75)
# бревно-лавка поперёк, срезы светлые
drum(m, 'Log', (-5.2, 66, .95), (5.2, 66, .95), [(0, 0), (0, .95), (.02, 1.1), (.5, 1.18), (.98, 1.1), (1, .95), (1, 0)], ['Cut', 'WoodD', 'Wood', 'Wood', 'WoodD', 'Cut'], 9, 'wood', wob=.06, seed=4)
for s in (-1, 1): slab(m, 'Log', (3.2 * s, 66, .2), (1.1, 3.4, .75), 'WoodD', 'wood', bev=.15)  # лежит на двух плахах
# костёр: кольцо камней, поленья шалашом
for i in range(8): t = TAU * i / 8; ball(m, (2.0 * math.cos(t), 78 + 2.0 * math.sin(t), .3), (.62, .62, .55), ['Dark', 'Coal', 'Coal', 'Coal'], 'Fire', 'hard', (4, 6), mirror=False)
for i in range(4): t = TAU * i / 4 + .4; drum(m, 'Fire', (1.35 * math.cos(t), 78 + 1.35 * math.sin(t), .1), (-.25 * math.cos(t), 78 - .25 * math.sin(t), 2.0), [(0, 0), (0, .3), (1, .24), (1, 0)], ['Cut', 'Wood', 'WoodD'], 6, 'wood')
flame('Fire', 78, 2.6, 1.0, 'Fire', 'FireL')
if __name__ == '__main__': show(m, Stick=(-3.4, -26, 1), Mal=(-3.4, -36, 7.2), Coal=(-5.6, -42, 1), Flame1=(3.6, -48, 1), Flame2=(7, -56, 1.6), Log=(0, -63, 0), Fire=(-8, -78, 0))
