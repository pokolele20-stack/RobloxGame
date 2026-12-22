"""Карамельный кракен: чёрная тень это корона над куполом и восемь толстых щупалец-завитков, как лучи.
Поза: купол отклонён назад, морда низко и вперёд, пара щупалец поднята выше короны, передние ползут к зрителю, задние тянутся шлейфом."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from curls import *
# щупальца: А спереди низко, B подняты, C в стороны, D шлейф назад. Присоски всегда на брюшке
ARM = {'A': Curl((1.5, -2.2, 5.3), 13.5, [(0, -48), (.22, -50), (.42, -8), (.6, 36), (.74, 120), (1, 430)], [(0, 36), (.5, 42), (1, 4)]),
       'B': Curl((2.5, -.8, 6.4), 20.5, [(0, -10), (.16, 14), (.34, 68), (.6, 96), (.73, 50), (.83, -50), (1, -300)], [(0, 74), (.5, 78), (1, 40)]),
       'C': Curl((2.5, .8, 5.7), 15.5, [(0, -36), (.25, -34), (.5, 12), (.66, 62), (.8, 170), (1, 430)], [(0, 104), (.5, 92), (1, 70)]),
       'D': Curl((1.6, 2.1, 5.6), 18.0, [(0, -40), (.25, -34), (.5, 12), (.7, 66), (.84, 10), (1, -270)], [(0, 146), (.5, 152), (1, 132)])}
CUT = (0, .3, .62)
AX = unit(A(0, .36, 1)); TOP = A(0, 2.35, 14.55)      # ось купола и место короны
m = Model('candy_kraken', dict(Main='#c2215c', Deep='#8a124e', Dark='#3b0a2c', Cream='#ffe9d2', Pink='#ff86ac', Waffle='#f3ae55', Crust='#a4582a', Gum='#ffb52e', Mint='#5fdcc6', Glow='#ffe04a', GlowEye='#6dffe2'), {
 'Body': (None, (0, 0, 5.4), (0, -.3, 7.2)), 'Head': ('Body', (0, -.3, 6.8), (0, -2.9, 7.4)), 'Mantle': ('Head', (0, .3, 9.4), (0, 1.9, 13.6)), 'Crown': ('Mantle', tuple(TOP), tuple(TOP + AX * 2)), 'Jaw': ('Head', (0, -3.1, 5.9), (0, -4.2, 4.0)),
 'FinL1': ('Mantle', (2.9, 1.9, 11.0), (4.6, 2.6, 12.6)),
 'BeardBL': ('Head', (.8, -3.1, 5.9), (1.3, -4.4, 4.4)), 'BeardCL': ('Head', (1.6, -3.0, 6.1), (2.6, -4.2, 5.4)),
 **{k: v for n, c in ARM.items() for k, v in c.bones(f'Tent{n}L', 'Body', CUT).items()}}, gait='fly')
R0 = {'A': 1.35, 'B': 1.6, 'C': 1.5, 'D': 1.45}
rad = lambda R: (lambda s: R * (1.06 - .94 * s ** .9) + .06)

b = Body()
b.ball('Head', (0, -.6, 7.6), (3.2, 2.85, 2.6), k=.6).ball('Head', (0, -2.0, 8.8), (2.7, 1.5, 1.2), (16, 0, 0), k=.6).ball('Head', (1.5, -2.6, 7.3), (1.2, .9, 1.1), k=.5)
b.ball('Mantle', (0, 1.0, 11.6), (3.6, 3.4, 4.0), (-20, 0, 0), k=1.4).ball('Mantle', (0, 2.0, 13.9), (2.2, 2.2, 1.7), (-20, 0, 0), k=.9)
b.ball('Body', (0, .1, 5.6), (3.0, 2.9, 1.4), k=.8).ball('Head', (0, -2.6, 6.0), (1.5, 1.0, .9), k=.6)
for n, c in ARM.items(): b.limb(f'Tent{n}L', c(0), c(.07), R0[n] * 1.12, R0[n] * 1.0, .8)
V, F = b.mesh((0, -5.4, 2.4), (6, 6.2, 16.4), .17, 1650); m.body(V, F, b.weights(V, .35), 'Main')

# щупальца: кремовые полосы двойной спиралью и тонкая тёмная, розовое брюшко, присоски-мармеладки
def stripe(ph, j, s): return 'Main' if s < .13 and j != 4 else ('Pink' if j == 4 else ('Cream' if ph % 4 == 0 else ('Deep' if ph % 8 == 6 else 'Main')))
BN = {n: c.chain(f'Tent{n}L', CUT) for n, c in ARM.items()}
for n, c in ARM.items():
    r = rad(R0[n]); cane(m, c, r, stripe, BN[n], 'arms', pitch=1.22, lo=.03, wide=1.05)
    for i, s in enumerate(steps(c.L, r, 2.25, .17, .89)):
        p, d, u = c.at(s); gum(m, p - u * r(s) * .72, -u, r(s) * .55, r(s) * .36, ('Gum', 'Mint')[i % 2], wt(BN[n], s), 'suck', dip='Cream', up=tuple(d))
    for q in range(5):      # лепестки глазури на плече щупальца
        a = math.radians((-100, -50, 0, 50, 100)[q]); p, d, u = c.at(.1 if q % 2 else .125); x = np.cross(d, u); o = u * math.cos(a) + x * math.sin(a); k = r(.1)
        m.lock([p + o * k * .7 - d * .6, p + o * k * 1.2 + d * .8, p + o * k * .98 + d * 2.2], .8, .24, tuple(o), ['Deep', 'Cream'], BN[n][0][0], 'cuff', n=3, w0=.7, border=[.6], zig=.1)
# мантия-плащ между щупальцами с кремовой кромкой
for x, y, hi, dip in (('A', 'B', .46, .36), ('B', 'C', .5, .36), ('C', 'D', .46, .34)): drape(m, ARM[x], ARM[y], BN[x], BN[y], .05, hi, dip, ['Deep', 'Deep', 'Deep', 'Cream'], nu=4, nv=6, sag=.2, saw=.03)

# морда: выпуклые глаза под тяжёлой бровью, ниже борода из щупалец
P, N = skin(b, (1.5, -1.5, 7.2), (.4, -1, .0)); eye(m, P, (.45, -1, -.05), 1.3, 'Dark', 'GlowEye', 'Cream', surf=b, t=.12)
m.lock([(.1, -3.55, 7.2), (1.5, -3.9, 8.2), (3.7, -2.0, 9.9)], .62, .5, (.4, -.7, .8), ['Deep', 'Pink'], 'Head', 'brow', n=5, sides=6, w0=.4, peak=.5, border=[.8], zig=.08)
for nm, p, L, el, az, r0 in (('Jaw', (0, -3.1, 6.0), 4.9, [(0, -50), (.35, -84), (.6, -40), (.76, 80), (1, 330)], 0, .62), ('BeardBL', (.95, -3.1, 6.1), 4.6, [(0, -34), (.35, -76), (.6, -20), (.76, 90), (1, 340)], 20, .56), ('BeardCL', (1.75, -3.0, 6.35), 4.0, [(0, -8), (.35, -48), (.6, 10), (.76, 100), (1, 350)], 44, .5)):
    cane(m, Curl(p, L, el, az), lambda s: r0 * (1 - .84 * s), lambda ph, j, s: 'Pink' if ph % 3 else 'Cream', nm, 'beard', sides=6, pitch=1.4, flat=1, mirror=p[0] > 0)
# знак на лбу: три капли
for x, z, k in ((0, 9.75, .85), (.82, 9.5, .6), (1.5, 9.6, .4)):
    P, N = skin(b, (x, 0, z), (x * .3, -1, .35)); m.badge('Glow', [[(-.42 * k, 0), (0, -.62 * k), (.42 * k, 0), (0, 1.0 * k)]], P, N, thick=.3, bone='Head', mirror=x > 0)

# глазурь на куполе: потёки разной длины, посыпка
DR = (6, 36, 12, 44, 14, 36, 10, 46); DR = DR + (30,) + DR[:0:-1]
on = icing(m, b, (0, 1.3, 11.4), AX, 60, DR, 'Cream', 'Mantle', thick=.24)
rnd = np.random.default_rng(4)
for i in range(12):
    th, ph = 10 + i * 15, 40 + 26 * ((i * 7) % 3) / 2; P, N = on(th, ph), unit(on(th, ph, 1.2) - on(th, ph)); t = unit(np.cross(N, rnd.normal(size=3)))
    m.lock([P - t * .3, P + N * .06, P + t * .3], .13, .13, tuple(N), [('Main', 'Mint', 'Gum')[i % 3]], 'Mantle', 'spr', n=2, sides=3, w0=.8, peak=.5)

# пятна: тёмное кольцо, розовая середина
for o, d, k in (((0, 1, 11), (1, -.55, -.1), .75), ((0, 1.2, 10.6), (1, .25, .05), .95), ((0, 1.2, 11.2), (.75, 1, .1), .8), ((0, 1.2, 9.6), (.45, 1, .0), .7), ((0, 1, 9.3), (1, -.25, -.1), .55), ((0, 1.2, 9.2), (1, .75, 0), .5), ((0, 0, 7.6), (1, .55, .3), .62), ((0, 1, 7.4), (.7, 1, .3), .6), ((0, .6, 11.2), (.4, -1, .1), .55), ((0, .6, 10.6), (.85, -1, .1), .6)):
    P, N = skin(b, o, d)
    gum(m, P, N, k * .8, .13, 'Deep', 'Mantle' if P[2] > 8.6 else 'Head', 'spot', sides=6, top=.72, dip='Pink')
# плавники-воротник по бокам купола
FR = [(3.0, 1.7, 10.4), *[(3.0 + l * math.cos(math.radians(t)), 1.7 + l * .34, 10.4 + l * math.sin(math.radians(t))) for t, l in ((80, 5.6), (56, 6.2), (32, 5.2), (8, 3.8))]]
for i in range(1, 4): m.web(FR[0], FR[i], FR[i + 1], {'Mantle': 1.0}, {'FinL1': 1.0}, {'FinL1': 1.0}, ['Main', 'Main', 'Pink', 'Cream'], scallop=.26, sag=.25, nu=4, nv=3, group='fin', face=(0, 1, .2))
for i in range(1, 5): q = A(*FR[i]); o = A(*FR[0]); m.lock([o, o + (q - o) * .5 + A(0, -.1, 0), q + (q - o) * .07], .24, .22, (0, 1, 0), ['Deep', 'Cream'], [('Mantle', 0), ('FinL1', .25)], 'finray', n=4, border=[.8], w0=.9, peak=.1)

# вафельная корона: осколки кольцом, ромбы рельефом
E1, E2 = A(1, 0, 0), np.cross(AX, A(1, 0, 0))      # E2 смотрит назад
def shard(th, R, w, h, tilt=14):
    a = math.radians(th); o = E1 * math.sin(a) - E2 * math.cos(a); x = np.cross(AX, o); t = math.radians(tilt); up = AX * math.cos(t) + o * math.sin(t); n = o * math.cos(t) - AX * math.sin(t); C = TOP + o * R; mid = abs(o[0]) < .05
    O = [(-w, -.7), (w, -.7), (w * 1.15, h * .5), (0, h), (-w * 1.15, h * .5)]; at = lambda p, z: C + x * p[0] + up * p[1] + n * z
    m.loft([[at(p, -.24) for p in O], [at(p, .08) for p in O]], ['Crust'], [{'Crown': 1.0}] * 2, 'crown', mirror=not mid)
    I = [(p[0] * .84, p[1] * .92 + (.03 if p[1] > 0 else .06)) for p in O]; dx, dy = .92, 1.14
    for i in range(-3, 4):
        for j in range(-1, 9):
            c = np.array((i * dx + (j % 2) * dx / 2, j * dy / 2 - .3)); q = clip([c + np.array(v) for v in ((0, -dy * .43), (dx * .43, 0), (0, dy * .43), (-dx * .43, 0))], I)
            if len(q) < 3: continue
            k = sum(q) / len(q)
            if sum(np.linalg.norm(v - k) for v in q) / len(q) < .2: continue
            m.loft([[at(v, .0) for v in q], [at(k + (v - k) * .6, .24) for v in q]], ['Waffle'], [{'Crown': 1.0}] * 2, 'crown', mirror=not mid)
for i in range(5): shard(i * 45, 1.95, .8, (4.4, 2.5, 3.5, 2.5, 3.5)[i])
T_ = lambda r, z, t, n=10: [TOP + AX * z + (E1 * math.sin(a) - E2 * math.cos(a)) * r * (1.0 if j % 2 else .8) for j in range(n) for a in [2 * math.pi * j / n + t]]      # завиток взбитых сливок внутри короны
m.loft([T_(1.75, -.3, 0), T_(1.8, .7, .3), T_(1.35, 1.35, .75), T_(1.05, 1.95, 1.2), T_(.6, 2.5, 1.7), T_(.3, 2.9, 2.2)], ['Cream', 'Cream', 'Pink', 'Cream', 'Pink'], [{'Crown': 1.0}] * 6, 'swirl', mirror=False)
gum(m, TOP + AX * 2.9, tuple(AX), .62, .8, 'Glow', 'Crown', 'swirl', sides=6, mirror=False, top=.45)
for i in range(9):      # крем и леденцы по ободу
    a = math.radians(i * 22.5); o = E1 * math.sin(a) - E2 * math.cos(a); gum(m, TOP + o * 2.2 + AX * (.3 * math.cos(a) - .05), o + AX * .3, .5 if i % 2 else .62, .5, 'Cream' if i % 2 else ('Glow' if i % 4 == 0 else 'Mint'), 'Crown', 'crown', sides=6, mirror=0 < i < 8, up=tuple(AX))
fit(m, .9); tally(m)
if __name__ == '__main__': shots(m, face=(A(0, -2.2, 6.2), 4.2))
