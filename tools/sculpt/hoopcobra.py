"""Кобра-колесо: чёрно-золотая кобра с зеркальным капюшоном, которая умеет взять хвост в зубы и покатиться обручем.
Силуэт: огромный зубчатый щит капюшона, над ним маленькая рогатая голова, снизу толстые петли; сзади на щите горят два глаза-обманки, и щит глядит на того, кто гонится.
Варианты были: змей в кольце (уже есть у хрустального дракона), двухголовая змея (уродство), капюшон-зеркало (самый сильный: работает и щитом, и вторым лицом).
Поза: шея столбом, S-дуга, хвост поднят гремучкой.
Главное: 1) капюшон из десяти лепестков с зеркалами; 2) глаза-обманки сзади; 3) тело полосами: когда катится, полосы сливаются в спицы.
Главный миг: кобра пригибается, хватает хвост, превращается в колесо выше саней, катится сквозь стену и на ходу разматывается обратно.
Кости сверх обычных: HoodL1..2 (створка капюшона), Tongue."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
from kit_b import *
PTS = [(0, -4.9, 15.6), (0, -3.1, 13.2), (0, -2.7, 10.0), (0, -4.0, 6.8), (0, -5.0, 3.6), (.3, -2.2, 2.1), (3.8, .9, 2.1), (4.8, 5.0, 2.0), (.6, 7.9, 1.95), (-4.0, 10.0, 1.8), (-3.8, 13.8, 1.5), (.6, 15.4, 1.35), (3.0, 17.0, 2.8), (2.2, 18.0, 6.0)]
UPS = [(0, .5, 1), (0, 1, .1), (0, 1, -.05), (0, 1, .35), (0, .8, .8), (0, .1, 1)] + [(0, 0, 1)] * 6 + [(0, .6, .8), (0, 1, 0)]
tr = Track(PTS, UPS); k = tr.k; NS = 14
KN = [k[3] + (.985 - k[3]) * (i + 1) / NS for i in range(NS)]; SP = [f'Spine{i + 1}' for i in range(NS)]
wt = hat(['Neck2', 'Neck', 'Chest'] + SP, [0, k[1], k[2]] + KN); at = lambda s: tuple(tr.at(s))
B = {'Body': (None, at(k[3]), at(k[3] - .02)), 'Chest': ('Body', at(k[3] - .01), at(k[2])), 'Neck': ('Chest', at(k[2]), at(k[1])), 'Neck2': ('Neck', at(k[1]), at(.01)), 'Head': ('Neck2', (0, -5.2, 15.7), (0, -9, 15)), 'Jaw': ('Head', (0, -6.4, 15.1), (0, -9.4, 14.4)), 'Tongue': ('Jaw', (0, -8.6, 14.8), (0, -11.0, 14.6)),
 'HoodL1': ('Neck', (1.0, -3.0, 12.4), (4, -3, 12.6)), 'HoodL2': ('HoodL1', (4, -3, 12.6), (8, -3.4, 13))}
for i, n in enumerate(SP): B[n] = (SP[i - 1] if i else 'Body', at((KN[i] + (KN[i - 1] if i else k[3])) / 2), at(KN[i]))
m = Model('hoop_cobra', dict(Ink='#1c1a33', InkL='#3a3a66', Gold='#ffb52e', GoldD='#cf7a1b', Belly='#ffe2a3', Teal='#0f8f97', Aqua='#35d6cf', MirA='#c9f6ff', MirB='#ffffff', MirC='#ffc4ea', MirD='#8fd8ff', Dark='#0d0b1c', Mouth='#d0305f', GlowEye='#ff5a24', GlowAqua='#4dfff0'), B, gait='slither')

# ---------- тело: полосы ----------
rad = lambda s: float(np.interp(s, [0, k[1], k[2], k[3], k[4], k[6], k[8], k[10], k[11], k[12], 1], [1.2, 1.4, 1.8, 2.15, 2.2, 2.1, 1.95, 1.6, 1.3, 1.0, .62]))
band = lambda s: (s * 13.0) % 1 > .62
N = 60; S_ = np.linspace(0, 1, N + 1); shape = lambda a: 1.0 - (.08 if abs(a - math.pi) < .8 else 0)
tube(m, tr, rad, S_, 10, lambda i, j: 'Gold' if band(S_[i] + .008) else 'Ink', wt, 'body', shape, tip=False)
NB = 44
for i in range(NB):      # брюшные пластины внахлёст
    a, b_ = .012 + .95 * i / NB, .012 + .95 * (i + 1.25) / NB; V = []
    for s, q in ((a, 1.0), (b_, 1.2)):
        c, d, x, u = tr.fr(s); V += [c + (u * math.cos(t) + x * math.sin(t)) * rad(s) * q for t in (math.pi - .9, math.pi - .4, math.pi + .4, math.pi + .9)] + [c - u * rad(s) * .6]
    if i < 20 or i % 2: solid(m, V, [(0, 1, 6, 5), (1, 2, 7, 6), (2, 3, 8, 7), (5, 6, 7, 8, 9), (3, 4, 9, 8), (4, 0, 5, 9), (0, 4, 3, 2, 1)], 'Belly' if i % 2 else 'GoldD', wt((a + b_) / 2), 'belly')
NR = 52
for i in range(NR):      # чешуя
    s = .015 + .95 * i / NR; c, d, x, u = tr.fr(s); r = rad(s); L = tr.len / NR; g = band(s + .01)
    for a in ((-90, -45, 0, 45, 90) if i % 2 else (-68, -23, 23, 68)):
        t = math.radians(a); o = u * math.cos(t) + x * math.sin(t); scale(m, c + o * r * .97, d, o, r * .42, L * 1.8, .16 * r, 'Gold' if g else 'InkL' if abs(a) > 50 else 'Ink', wt(s), 'scales', color2='GoldD' if g else 'Ink')
s = k[3] - .02; i = 0
while s < .93:      # гребень: зеркальные шипы, свет между ними
    c, d, x, u = tr.fr(s); r = rad(s); big = i % 2 == 0; gem(m, c + u * r * .85, u + d * .8, (1.0 + .6 * r) * (1.25 if big else .75), r * (.42 if big else .3), ['MirD', 'MirA', 'MirB', 'MirC'] if big else ['Teal', 'Aqua', 'GlowAqua', 'GlowAqua'], wt(s), 'crystal', 5, .5, flat=.6, x=d); s += .034; i += 1

# ---------- хвост: погремушка из золотых колец и веер ----------
E, D, X_, U_ = tr.fr(.995)
for i in range(4): c = E + D * (.1 + .62 * i); q = .85 - .12 * i; m.pipe([c, c + D * .3, c + D * .6], lambda s, q=q: q * (.7 + .3 * math.sin(math.pi * s)), ['Gold' if i % 2 else 'GoldD'], 'Spine14', 'tail', n=3, sides=7, tip=False)
for a in (-52, -26, 0, 26, 52):
    r = math.radians(a); o = D * math.cos(r) + X_ * math.sin(r); p = E + D * 2.3; m.lock([p, p + o * 1.8 + U_ * .2, p + o * (3.6 - abs(a) * .016)], .62, .24, tuple(U_), ['Ink', 'Gold', 'GlowAqua'], 'Spine14', 'tail', n=4, w0=.35, peak=.55, border=(.4, .78), zig=.08, mirror=False)

# ---------- капюшон: лепестки с зеркалами, сзади глаза-обманки ----------
HC = A(0, -3.0, 12.2); FW = unit(A(0, -1, .12)); RT = A(1, 0, 0); UPV = unit(np.cross(RT, FW)); UPV = UPV if UPV[2] > 0 else -UPV
PET = [(22, 7.6, 1.35), (44, 8.7, 1.6), (66, 9.3, 1.7), (88, 9.0, 1.7), (110, 7.8, 1.55), (133, 6.2, 1.35)]
def hw(t): return {'HoodL1': 1 - t, 'HoodL2': t} if .02 < t < .98 else {'HoodL2' if t > .5 else 'HoodL1': 1.0}
def curve(a, L, s): d = RT * math.sin(math.radians(a)) + UPV * math.cos(math.radians(a)); return HC + d * L * s + FW * (1.9 * s * s - .1 + .4 * s)      # чаша открыта вперёд
for i, (a, L, w) in enumerate(PET):
    d = RT * math.sin(math.radians(a)) + UPV * math.cos(math.radians(a)); P = [curve(a, L, s) for s in (.08, .45, .8, 1.0)]; bn = [('HoodL1', 0), ('HoodL2', .5)]
    m.lock([P[0] - FW * .2, P[1] - FW * .25, P[2] - FW * .25, P[3] + d * 1.5 - FW * .1], w * 1.32, .3, tuple(FW), ['Ink', 'Gold'], bn, 'hood', n=6, w0=.55, peak=.45, border=.78, zig=.14)      # чёрная подложка с золотым концом
    m.lock([P[0] + FW * .15, P[1] + FW * .1, P[2] + FW * .1, P[3] + d * .7 + FW * .1], w * 1.0, .22, tuple(FW), ['Teal', 'Aqua', 'Gold'], bn, 'hood', n=6, w0=.5, peak=.45, border=(.45, .84), zig=.14)
    m.lock([curve(a, L, .1) - FW * .35, curve(a, L, .5) - FW * .75, curve(a, L, .98) - FW * .5], .3, .2, tuple(-FW), ['GoldD', 'Gold'], bn, 'hood', n=4, w0=.5, peak=.4, border=.5, zig=.05)
    c = curve(a, L, .74) + FW * .42; x = np.cross(FW, d); R = lambda q, h, z=0: c + (x * q[0] + d * q[1]) * h + FW * z      # зеркало: гранёная капля, у каждой грани свой отблеск
    ring = [(0, 1.45), (.72, .75), (.86, -.1), (.5, -.95), (0, -1.25), (-.5, -.95), (-.86, -.1), (-.72, .75)]; h = w * .62; o0, o1, o2 = [R(q, h, -.25) for q in ring], [R(q, h * .98, .12) for q in ring], [R(q, h * .55, .4) for q in ring]
    solid(m, [R(q, h * 1.22, -.3) for q in ring] + [R(q, h * 1.2, .1) for q in ring], [(j, (j + 1) % 8, 8 + (j + 1) % 8, 8 + j) for j in range(8)] + [tuple(range(8, 16)), tuple(range(8))[::-1]], 'Gold', hw(.8), 'mirror', True)
    MC = ['MirB', 'MirA', 'MirD', 'MirC', 'MirA', 'MirB', 'MirC', 'MirD']; solid(m, o0 + o1 + o2, [(j, (j + 1) % 8, 8 + (j + 1) % 8, 8 + j) for j in range(8)] + [(8 + j, 8 + (j + 1) % 8, 16 + (j + 1) % 8, 16 + j) for j in range(8)] + [(16, 17, 18, 23), (23, 18, 19, 22), (22, 19, 20, 21), tuple(range(8))[::-1]], lambda f, i=i: 'MirB' if f in (16, 18) else 'MirA' if f == 17 else MC[(f + i) % 8], hw(.8), 'mirror', True)
for a, L in ((11, 3.6), (33, 4.4), (55, 5.0), (77, 5.2), (99, 5.0), (121, 4.4), (144, 3.6)):      # внутренний ряд
    d = RT * math.sin(math.radians(a)) + UPV * math.cos(math.radians(a)); m.lock([HC + d * .8 + FW * .7, HC + d * L * .6 + FW * 1.15, HC + d * L + FW * 1.1], .85, .25, tuple(FW), ['Ink', 'Gold'], 'HoodL1', 'hood', n=4, w0=.6, peak=.5, border=.62, zig=.1)
for ra in (2.3, 3.6, 4.9):
    for j, a in enumerate(range(28, 146, 15)):
        if ra > 3 and 48 < a < 104: continue      # здесь глаз
        d = RT * math.sin(math.radians(a + (7 if ra in (3.6, 6.2) else 0))) + UPV * math.cos(math.radians(a + (7 if ra in (3.6, 6.2) else 0))); s_ = ra / 8.5; p = HC + d * ra + FW * (1.9 * s_ * s_ - .1 + .4 * s_) - FW * .55; scale(m, p, d, -FW, .62, 1.7, .28, 'InkL', hw(.0 if ra < 3 else .6), 'scales', True, color2='Ink')
# обманка: два глаза на спине капюшона
O = curve(74, 5.2, 1) * A(1, 1, 1) - FW * 1.3; n = unit(-FW + RT * .28); ex = unit(np.cross(UPV, n)); ey = np.cross(n, ex)
ell = lambda r, z, kx=1.0, ky=1.0, nn=12, o=(0, 0): [O + n * z + ex * (r * kx * math.cos(2 * math.pi * i / nn) + o[0]) + ey * (r * ky * math.sin(2 * math.pi * i / nn) + o[1]) for i in range(nn)]
H_ = hw(.6)
m.loft([ell(2.9, -.25), ell(2.9, .15), ell(2.6, .32)], ['Gold'], [H_] * 3, 'false'); m.loft([ell(2.55, 0), ell(2.5, .42)], ['Dark'], [H_] * 2, 'false'); m.loft([ell(2.05, .2), ell(1.95, .62), ell(1.2, .85)], ['GlowEye'], [H_] * 3, 'false')
m.loft([ell(1.15, .5, .42, 1.6, 8), ell(1.1, .98, .42, 1.6, 8)], ['Dark'], [H_] * 2, 'false'); m.loft([ell(.32, .5, 1, 1, 6, (.62, .72)), ell(.3, 1.05, 1, 1, 6, (.62, .72))], ['MirB'], [H_] * 2, 'false')
m.lock([O - ex * 2.9 * np.sign(ex[0]) + ey * 1.0 + n * .5, O + ey * 3.0 + n * .7, O + ex * 3.6 * np.sign(ex[0]) + ey * 3.3 + n * .3], .6, .4, tuple(n), ['Gold'], [('HoodL1', 0), ('HoodL2', .4)], 'false', n=5, w0=.5, peak=.45)      # бровь обманки

# ---------- голова около нуля ----------
m.head([(-1.0, [(0, .5), (.5, .44), (.78, .1), (.74, -.25), (.4, -.42), (0, -.45)]), (-.25, [(0, .76), (.62, .68), (1.14, .16), (1.04, -.2), (.6, -.4), (0, -.44)]), (.45, [(0, .78), (.52, .72), (1.0, .2), (.94, -.16), (.6, -.34), (0, -.38)]),
 (1.05, [(0, .56), (.42, .52), (.72, .14), (.72, -.14), (.48, -.3), (0, -.34)]), (1.65, [(0, .4), (.32, .36), (.54, .08), (.54, -.14), (.36, -.28), (0, -.32)]), (2.05, [(0, .2), (.22, .17), (.34, .02), (.34, -.12), (.22, -.24), (0, -.27)])], 'Ink')
m.loft([[A(x, -f, z) for x, z in ((-w_, h1), (w_, h1), (w_ * .8, h0), (-w_ * .8, h0))] for f, w_, h1, h0 in ((-.2, .85, -.42, -.7), (.6, .8, -.5, -.86), (1.3, .56, -.6, -.92), (1.85, .34, -.68, -.88))], ['Gold'], [{'Jaw': 1.0}] * 4, 'jaw', mirror=False)
m.loft([[A(x, -f, z) for x, z in ((-w_, h1), (w_, h1), (w_ * .9, h0), (-w_ * .9, h0))] for f, w_, h1, h0 in ((-.2, .72, -.3, -.46), (.7, .68, -.3, -.5), (1.6, .36, -.24, -.6))], ['Mouth'], [{'Head': 1.0}, {'Head': 1.0}, {'Head': .5, 'Jaw': .5}], 'jaw', mirror=False)
for x, y, z, l in ((.36, -1.6, -.22, .55),): m.lock([(x, y, z), (x, y - .06, z - l * .5), (x - .02, y + .1, z - l)], .09, .09, (0, 1, 0), ['Belly'], 'Head', 'teeth', n=3, sides=5, prof=lambda s: 1 - .8 * s)
m.pipe([(0, -1.2, -.62), (0, -2.0, -.6), (0, -2.7, -.5)], lambda s: .1, ['Mouth'], 'Tongue', 'tongue', n=3, sides=4, tip=False); m.lock([(.02, -2.65, -.5), (.12, -3.0, -.4), (.36, -3.3, -.56)], .08, .06, (0, 0, 1), ['Mouth'], 'Tongue', 'tongue', n=2)
EYE = ((.8, -.72, .28), (.85, -.85, .3)); sc = lambda q, z=1.25: [(x * z, y * z) for x, y in q]
m.decal('Dark', *EYE, sc([(-.4, -.24), (-.32, .02), (.0, .2), (.4, .32), (.46, .14), (.2, -.16), (-.08, -.28)]), 'head', depth=.8); m.decal('GlowEye', *EYE, sc([(-.22, -.1), (-.04, .08), (.28, .19), (.32, .07), (.1, -.13)]), 'head', depth=.8); m.decal('Dark', *EYE, sc([(.05, -.13), (.03, .02), (.08, .14), (.13, .02), (.1, -.12)]), 'head', depth=.8)
for y, x in ((0, 0),): m.decal('Gold', (0, -1.2, .5), (0, -.4, 1), [(-.12, -1.0), (.12, -1.0), (.2, .2), (0, .7), (-.2, .2)], 'head', depth=.6, both=False)
m.lock([(.16, -1.3, .5), (.62, -1.05, .62), (1.35, -.1, .72)], .2, .17, (.4, -.5, .75), ['Gold'], 'Head', 'brow', n=4, w0=.6, peak=.4)
for (x, y, z), d, L, w in (((0, -.1, .7), (0, .55, 1), 2.0, .3), ((.4, .1, .62), (.32, .7, .9), 1.7, .26), ((.75, .3, .4), (.7, .8, .6), 1.35, .22)): gem(m, (x, y, z), d, L, w, ['MirD', 'MirA', 'MirB', 'MirC'], 'Head', 'crown', 5, .45, mirror=x > 0); m.rock([(.34 * math.cos(q * math.pi / 3), .34 * math.sin(q * math.pi / 3)) for q in range(6)], .3, (x, y, z), (-30, 25 * (x > 0), 0), 'Head', 'crown', ('Gold', 'Gold', 'Gold'), k=w * 4, top=.8, mirror=x > 0)
for P, w in (([(.95, -.1, .05), (1.5, .3, .1), (1.7, .95, .3)], .28), ([(.8, -.1, -.22), (1.2, .3, -.4), (1.25, .95, -.5)], .26)): m.lock(P, w, .13, (.6, -.6, .2), ['InkL', 'Gold'], 'Head', 'ruff', n=3, border=.55, zig=.05)
HEAD, PITCH, K = (0, -5.9, 16.0), 14, 2.0
m.place(('head', 'jaw', 'teeth', 'tongue', 'brow', 'crown', 'ruff'), HEAD, (PITCH, 0, 0), K)
UP = A(0, 0, -min(t[1][:, 2].min() for t in m.t))      # нижние чешуи ложатся на дорогу
for t in m.t: t[1] = t[1] + UP
m.bones = {n: (p, a + UP, c + UP) for n, (p, a, c) in m.bones.items()}
if __name__ == '__main__': shots(m, face=(A(0, -7.0, 15.6), 5))
