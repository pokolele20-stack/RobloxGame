"""Робот-пылесос, житель обочины космоса. Собирает упавшие звёзды, большая застревает в хоботе, и крышка стреляет салютом.
Силуэт: бочонок на гусеницах, хобот со щёткой, два глаза на стебельках, труба с крышкой. Кости: Body, Head, Hose1..Hose5 хобот, Nozzle щётка, Lid крышка трубы, Bar1..Bar4 огоньки на животе, ArmL клешня, TreadL;
Lump ком в хоботе, Star1..Star6 и Big звёзды сами по себе."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from critter import *
E = [((.95, -.75, 6.6), .74, 'Head', '')]
HP = [A(0, -1.6, 3.5), A(0, -3.0, 4.0), A(0, -4.3, 3.6), A(0, -5.3, 2.7), A(0, -6.0, 1.7), A(0, -6.5, .8)]
B = {'Body': (None, (0, 0, 1.0), (0, 0, 3.4)), 'Head': ('Body', (0, 0, 4.9), (0, -.3, 6.6)), 'Lid': ('Body', (.0, 2.35, 7.2), (0, 1.2, 7.3)), 'ArmL': ('Body', (1.95, -.3, 3.4), (3.3, -1.3, 3.0)), 'TreadL': ('Body', (1.6, 0, .7), (1.6, -1.6, .7))}
for i in range(5): B[f'Hose{i+1}'] = ('Body' if i == 0 else f'Hose{i}', tuple(HP[i]), tuple(HP[i + 1]))
B['Nozzle'] = ('Hose5', tuple(HP[5]), (0, -7.4, .2))
for i in range(4): B[f'Bar{i+1}'] = ('Body', (0, -1.6, 1.55 + .5 * i), (0, -2.2, 1.55 + .5 * i))
for n, y in [('Lump', 24)] + [(f'Star{i+1}', 32 + 6 * i) for i in range(6)] + [('Big', 74)]: B[n] = (None, (0, y, 0), (0, y, 1))
m = new('arrive_sweep', dict(Main='#ff8a3a', Deep='#c4502a', Light='#fff2dc', Steel='#c8d4f4', SteelD='#6a78b8', Hose='#ffd23a', HoseD='#e89a1e', Rubber='#3a3f74', Panel='#2a2f5e', Brush='#ff5a9c', StarD='#ffc02a', Iris='#1ea8ff'), B, E)
m.colors['Glow'] = '#fff27a'
drum(m, 'Body', (0, 0, 1.1), (0, 0, 5.0), [(0, 0), (.0, 1.7), (.1, 2.05), (.42, 2.2), (.6, 2.15), (.86, 1.8), (1, 1.1), (1, 0)], ['Deep', 'Deep', 'Main', 'Light', 'Main', 'Main', 'Steel'], 14, 'hard')
slab(m, 'Body', (0, -2.0, 2.35), (1.5, .5, 2.2), 'Panel', 'hard', bev=.15)
for i in range(4): slab(m, f'Bar{i+1}', (0, -2.27, 1.58 + .51 * i), (1.12, .16, .36), 'Glow', 'hard', bev=.06)
# гусеницы
for s in (1,):
    P = [(-2.0, .75), (-1.6, .15), (1.6, .15), (2.0, .75), (1.5, 1.45), (-1.5, 1.45)]; m.loft([[A(1.35, 0, .8)], [A(1.35, y, z) for y, z in P], [A(2.35, y, z) for y, z in P], [A(2.35, 0, .8)]], ['Rubber', 'Rubber', 'SteelD'], [one('TreadL')] * 4, 'hard', mirror=True)
    for y in (-1.15, 0, 1.15): drum(m, 'TreadL', (2.3, y, .75), (2.5, y, .75), [(0, 0), (0, .42), (1, .36), (1, 0)], ['Steel'], 8, 'hard', mirror=True)
# голова: шея гармошкой, два глаза-телескопа, козырёк-щётка бровей
drum(m, 'Head', (0, 0, 4.8), (0, 0, 5.9), [(0, 0), (0, .6), (.25, .45), (.5, .62), (.75, .45), (1, .6), (1, 0)], ['SteelD', 'SteelD', 'Steel'], 9, 'hard'); slab(m, 'Head', (0, .05, 6.05), (2.6, .9, .5), 'Main', 'hard', bev=.16)
drum(m, 'Head', (.95, .6, 6.6), (.95, -.55, 6.6), [(0, 0), (.05, .7), (.5, .86), (.9, .92), (1, .8), (1, 0)], ['Deep', 'Main', 'Main', 'Steel', 'Panel'], 12, 'hard', mirror=True); look(m, E, skin_=('Main', 'Deep'), d=(.12, -.98, .06))
m.pipe([(0, .1, 6.2), (0, .3, 7.4), (.3, .2, 8.2), (.1, 0, 8.6)], lambda s: .08, ['SteelD'], 'Head', 'hard', n=5, sides=5, mirror=False); ball(m, (.1, 0, 8.7), (.28, .28, .28), 'Brush', 'Head', 'hard', (5, 7), mirror=False)
# хобот: гармошка из колец, щётка
def hose(s): i = min(4, int(s * 5)); f = s * 5 - i; return HP[i] * (1 - f) + HP[i + 1] * f
m.pipe(hose, lambda s: .52, ['Hose', 'HoseD'] * 7 + ['Hose'], [(f'Hose{i+1}', i * .2) for i in range(5)], 'hose', n=20, sides=9, border=tuple((k + 1) / 15 for k in range(14)), wave=.13, tip=False, mirror=False)
o = HP[5]; d = unit(A(0, -.55, -.83)); drum(m, 'Nozzle', o - d * .3, o + d * 1.0, [(0, 0), (0, .58), (.35, .7), (1, 1.15), (1, 0)], ['Steel', 'Steel', 'Steel', 'Panel'], 11, 'hard')
for i in range(9): t = TAU * i / 9; c = A(math.cos(t), math.sin(t) * .83, -math.sin(t) * .55); p = o + d * .95 + c * 1.05; m.lock([p, p + d * .25 + c * .12, p + d * .5 + c * .25], .24, .14, tuple(c), ['Brush'], 'Nozzle', 'hard', n=2, mirror=False)
# руки-клешни
m.pipe([(1.9, -.2, 3.5), (2.8, -.4, 3.7), (3.1, -1.1, 3.3), (3.2, -1.7, 3.0)], lambda s: .22, ['SteelD'], 'ArmL', 'hard', n=6, sides=6, mirror=True); ball(m, (3.2, -1.75, 3.0), (.36, .36, .36), 'Main', 'ArmL', 'hard', (5, 8))
for z in (-.22, .22): m.lock([(3.2, -1.9, 3.0 + z), (3.2, -2.4, 3.0 + z * 2.2), (3.2, -2.75, 3.0 + z * .8)], .16, .14, (0, 0, 1), ['Steel'], 'ArmL', 'hard', n=3)
# труба за спиной с крышкой
drum(m, 'Body', (0, 1.75, 3.2), (0, 1.75, 7.1), [(0, 0), (0, .8), (.6, .8), (.62, .95), (.72, .95), (.74, .8), (.95, .85), (1, 1.05), (1, .8), (.9, 0)], ['SteelD', 'Steel', 'Main', 'Main', 'Main', 'Steel', 'Light', 'Panel', 'Panel'], 10, 'hard'); drum(m, 'Lid', (0, 1.75, 7.12), (0, 1.75, 7.6), [(0, 0), (0, 1.12), (.5, 1.0), (1, .3), (1, 0)], ['Deep', 'Main', 'Main', 'Light'], 10, 'hard'); ball(m, (0, 1.75, 7.75), (.26, .26, .26), 'Hose', 'Lid', 'hard', (4, 7), mirror=False)
torus(m, 'Lump', (0, 24, 0), .66, .5, lambda i, j: 'Hose' if i % 2 else 'HoseD', n=12, k=7, axis=(0, 0, 1))
def star(bn, y, R, th=.42):
    P = [A(math.cos(TAU * i / 10 + math.pi / 2) * R * (1 if i % 2 == 0 else .52), y, math.sin(TAU * i / 10 + math.pi / 2) * R * (1 if i % 2 == 0 else .52)) for i in range(10)]; c = A(0, y, 0)
    m.loft([[c - A(0, th * R, 0)], P, [c + A(0, th * R, 0)]], ['Glow'], [one(bn)] * 3, 'star', mirror=False)
for i in range(6): star(f'Star{i+1}', 32 + 6 * i, .85)
star('Big', 74, 1.95)
if __name__ == '__main__': show(m, Lump=(3.6, -26, 1), Big=(-4, -78, 2), Star1=(-5, -34, .9), Star2=(-6.5, -42, .9), Star3=(5.5, -46, .9), Star4=(6.5, -52, .9), Star5=(4.8, -60, 3), Star6=(-5, -62, 4.5))
