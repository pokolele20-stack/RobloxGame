"""Кристальный наутилус. Силуэт: большая гранёная раковина-завиток, по гребню растёт друза, снизу спереди голова под капюшоном и пучок коротких щупалец.
Поза: парит чуть носом вверх, щупальца раскинуты веером и подкручены. Три черты: тигровые полосы на жемчуге, светящаяся жеода в центре завитка, большие полуприкрытые глаза ворчуна.
Палитра: жемчуг с тёплым низом, вишнёво-пурпурные полосы, коралловый капюшон в крапинах, щупальца от коралла к золоту, кристаллы аквамарин."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from kit_b import *
C = A(0, .55, 3.7); R0, PH0, B_ = 2.75, 66, math.log(2.25) / 360
ro = lambda p: R0 * math.exp(-B_ * (p - PH0)); dr = lambda p: A(0, -math.cos(math.radians(p)), -math.sin(math.radians(p)))
TE = {'A': ((.62, -2.55, 1.75), (1.9, -3.5, 1.35), (2.5, -3.9, 2.3)), 'B': ((.45, -2.7, 1.5), (1.15, -3.9, .75), (1.7, -4.7, 1.35)), 'C': ((.2, -2.8, 1.65), (.45, -4.2, 1.3), (.55, -5.0, 2.35)), 'D': ((.5, -2.2, 1.25), (1.2, -2.7, .35), (1.75, -3.3, .05))}
B = {'Body': (None, tuple(C + A(0, .8, 0)), tuple(C - A(0, .6, .4))), 'Head': ('Body', (0, -.6, 2.5), (0, -2.6, 2.1)), 'Crest': ('Body', (0, 1.2, 5.0), (0, 2.0, 6.3))}
for k, (a, b_, c_) in TE.items(): B[f'Tent{k}L'] = ('Head', a, b_); B[f'Tent{k}L2'] = (f'Tent{k}L', b_, c_)
m = Model('crystal_nautilus', dict(Main='#fff1e2', Pearl='#d8c8ff', Stripe='#b02468', Stripe2='#7a2a9c', Coral='#ff6a4d', Coral2='#ff9a5f', Hood='#d63f5c', Gold='#ffd04a', Aqua='#35b8e8', Aqua2='#a6efff', Dark='#26183f', Glow='#4affee', GlowEye='#ffe860'), B, gait='fly')

# ---------- раковина ----------
N, SID = 25, 12; PH = [PH0 + 392 * (i / N) for i in range(N + 1)]; V = []
def sec(p, k=1.0, lift=0.0):
    """Сечение витка: киль снаружи, широкие плечи, завиток внутрь."""
    o, x = dr(p), A(1, 0, 0); R = ro(p); h = R * .38; mid = R * .62; w = R * (.62 - .06 * min(1, (p - PH0) / 200))
    return [C + o * (mid + h * u * k + lift) + x * w * v * k for u, v in ((1.0, 0), (.86, .46), (.42, .88), (-.12, 1.0), (-.62, .84), (-.98, .4), (-1.0, 0), (-.98, -.4), (-.62, -.84), (-.12, -1.0), (.42, -.88), (.86, -.46))]
RG = [sec(p) for p in PH]; faces, cols = [], []
V = [v for r in RG for v in r]
for i in range(N):
    t = i / N; plain = i < 3; st = i % 2 == 1 and not plain
    for j in range(SID):
        k = (j + 1) % SID; a, b_, c_, d_ = i * SID + j, i * SID + k, (i + 1) * SID + k, (i + 1) * SID + j; s_ = min(j, SID - 1 - j)      # 0 у киля, 5 внутри
        q = [(a, b_, c_), (a, c_, d_)] if j < 6 else [(a, b_, d_), (b_, c_, d_)]
        for z, T in enumerate(q):
            faces.append(T); base = 'Pearl' if s_ >= 3 else 'Main'; g_ = (i - 3) % 3      # тигровые языки: широкие у киля, сходят на острие к завитку
            on = not plain and ((g_ == 0 and (s_ < 3 or (s_ == 3 and z == (0 if j < 6 else 1)))) or (g_ == 1 and (s_ < 1 or (s_ == 1 and z == (1 if j < 6 else 0)))))
            cols.append(('Stripe2' if s_ > 1 else 'Stripe') if on else ('Coral2' if plain and s_ < 2 and i == 2 else base))
faces.append(tuple(range(SID))); cols.append('Hood'); solid(m, V, faces, lambda i: cols[i], 'Body', 'shell')
for p, k, w_, c_ in ((PH0 - 4, 1.1, 8, 'Gold'), (PH0 + 14, 1.05, 5, 'Coral2'), (PH0 + 28, 1.04, 5, 'Coral2')):      # отогнутая губа и рёбра роста
    a, b_ = sec(p, k), sec(p + w_, k); a2, b2 = sec(p - 1.5, .93), sec(p + w_ + 1.5, .95); V = a2 + a + b_ + b2; solid(m, V, [(r * SID + j, r * SID + (j + 1) % SID, r * SID + SID + (j + 1) % SID, r * SID + SID + j) for r in range(3) for j in range(SID)], c_, 'Body', 'rib')
mt = [sec(PH0 - 1, .93), sec(PH0 - 9, .9), sec(PH0 - 7, .7)]; solid(m, [v for g in mt for v in g], [(r * SID + j, r * SID + (j + 1) % SID, r * SID + SID + (j + 1) % SID, r * SID + SID + j) for r in range(2) for j in range(SID)] + [tuple(range(2 * SID, 3 * SID))], lambda i: 'Coral2' if i < SID else 'Coral', 'Body', 'rib')      # мантия валиком внутри губы
# жеода в центре завитка
ball(m, C, (.8, .8, .8), 'Dark', 'Body', 'geode', 8, 4, (0, 90, 0))      # тёмное ядро: сквозь завиток не видно неба
for a in range(7): t = 2 * math.pi * a / 7; e = A(0, math.cos(t), math.sin(t)); gem(m, C + e * .42 + A(.6, 0, 0), unit(A(1, 0, 0) + e * .55), .62 + .14 * (a % 2), .2, ['Aqua', 'Stripe2', 'Aqua2', 'Aqua2'], 'Body', 'geode', 5, .5, mirror=True)
gem(m, C + A(.5, 0, 0), (1, 0, 0), 1.0, .32, ['Aqua', 'Glow', 'Glow', 'Aqua2'], 'Body', 'geode', 6, .55, mirror=True)
rng = np.random.default_rng(5)
for i in range(9):      # друза по гребню: крупнее всего за теменем
    p = 140 + 186 * i / 8; k_ = .42 + .8 * math.sin(math.pi * (i + .6) / 9.4) ** 1.3; o = dr(p); q = C + o * ro(p) * .97; tg = A(0, math.sin(math.radians(p)), -math.cos(math.radians(p)))
    gem(m, q, unit(o - tg * .35 * (-1 if i > 4 else 1) * .4 + tg * .25), 1.55 * k_, .32 * k_, ['Aqua', 'Aqua2', 'Glow', 'Aqua2'], 'Crest', 'crest', 6, .58, spin=i)
    gem(m, q - o * .08 + A(.24 * k_ + .06, 0, 0) + tg * .1, unit(o + A(.55, 0, 0) + tg * (.4 if i % 2 else -.3)), 1.0 * k_, .22 * k_, ['Aqua', 'Stripe2' if i % 2 else 'Aqua2', 'Aqua2', 'Glow'], 'Crest', 'crest', 5, .55, spin=i * 2, mirror=True)

# ---------- голова под капюшоном ----------
m.head([(-.7, [(0, 1.0), (.72, .84), (1.12, .2), (1.0, -.6), (.5, -1.02), (0, -1.08)]), (.2, [(0, 1.22), (.7, 1.04), (1.16, .3), (1.04, -.52), (.5, -.96), (0, -1.02)]), (.85, [(0, 1.08), (.6, .92), (1.02, .24), (.94, -.48), (.46, -.86), (0, -.92)]), (1.35, [(0, .66), (.42, .54), (.76, .06), (.72, -.46), (.36, -.76), (0, -.8)]), (1.7, [(0, .1), (.24, .04), (.44, -.14), (.42, -.44), (.2, -.62), (0, -.64)])], 'Coral')
m.decal('Hood', (0, 0, .4), (0, -.35, 1), [(-1.3, -1), (-1.3, .5), (0, 1.5), (1.3, .5), (1.3, -1)], 'head', up=(0, -1, .3), both=False); m.decal('Coral2', (0, 0, -.6), (0, -.2, -1), [(-.7, -2), (-.7, 2), (.7, 2), (.7, -2)], 'head', up=(0, 1, 0), both=False)
hx = lambda r, k=1.0: [(r * k * math.cos(a), r * math.sin(a)) for a in (math.pi * (j + .5) / 3 for j in range(6))]
for x_, y_, r in ((0, -.5, .2), (.42, -.12, .16), (.3, -.86, .13), (.74, -.46, .12)): m.decal('Gold', (x_, y_, .8), (.25 * (x_ > 0), -.3, 1), hx(r), 'head', only=('Hood',), up=(0, -1, .3), both=x_ > 0)
EC = A(.86, -.78, .12); ball(m, EC, (.5, .62, .62), 'GlowEye', 'Head', 'eye', 9, 6, (0, 0, 38)); vw = unit(A(.62, -1, .04))      # глаз навыкате, веко и нижняя складка
m.paint('Coral2', [(EC - vw * .02, tuple(vw))], 'eye'); m.decal('Dark', EC, tuple(vw), [(-.17, -.04), (-.1, .3), (.1, .3), (.17, -.04), (.1, -.34), (-.1, -.34)], 'eye', both=False); m.paint('Hood', [(EC + A(0, 0, .2), (-.3, .1, -1))], 'eye'); m.paint('Coral2', [(EC + A(0, 0, -.38), (0, -.05, 1))], 'eye'); twin(m, 'eye')
m.lock([(.34, -1.42, .42), (.86, -1.5, .62), (1.4, -.95, .8), (1.42, -.2, 1.05)], .2, .17, (.4, -.5, 1), ['Hood', 'Gold'], 'Head', 'brow', n=5, border=[.72])      # тяжёлая бровь
m.place(('head', 'eye', 'brow'), (0, -.85, 2.35), (2, 0, 0), 1.0)
def tent(P, r, bones, n, mir=True, c=('Coral', 'Coral2', 'Gold')): m.pipe(P, lambda s: r * (1.05 - .62 * s), list(c), bones, 'tent', n=n, sides=5, border=[.42, .76], mirror=mir)
for k, (a, b_, c_) in TE.items(): a, b_, c_ = A(*a), A(*b_), A(*c_); tent([a, a * .35 + b_ * .65 + A(0, 0, -.25), b_ + (b_ - a) * .35, c_], .24 if k in 'AC' else .27, [(f'Tent{k}L', 0), (f'Tent{k}L2', .5)], 7)
for i, (x_, z_, dx, dz, l) in enumerate(((.13, 1.82, .12, .12, 1.15), (.42, 1.8, .5, .05, 1.05), (.3, 1.3, .35, -.5, 1.1), (.1, 1.4, .05, -.35, 1.25), (.7, 1.5, 1.0, -.25, .9))): p = A(x_, -2.35, z_); d = unit(A(dx, -1, dz)); tent([p, p + d * l * .6, p + d * l + A(dx * .3, 0, .35)], .17, 'Head', 4, True, ('Hood', 'Coral', 'Gold'))
ball(m, (0, -2.25, 1.6), (.62, .5, .45), 'Hood', 'Head', 'tent', 7, 4)      # основание пучка
m.pipe([(0, -1.7, 1.35), (0, -2.2, .95), (0, -2.7, .85)], lambda s: .3 - .08 * s, ['Coral2', 'Hood'], 'Head', 'tent', n=3, sides=6, border=[.6], tip=False)      # воронка-сопло
fit(m, 5.6)
for t in m.t: t[3] = 'body' if t[3] in ('shell',) else t[3]      # раковина входит в рост тела (export.py, core)
if __name__ == '__main__': shots(m, face=(A(0, -1.6, 2.0), 1.8))
