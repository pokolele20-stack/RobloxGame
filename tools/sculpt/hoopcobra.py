"""Кобра-колесо: индиговая кобра-солнце с двойным зеркальным капюшоном, которая умеет взять хвост в зубы и покатиться обручем.
Силуэт в лагере: высокая стойка дугой, за головой солнечный диск, вокруг два ряда лепестков капюшона. В упряжке стелется по дороге, капюшон прижат, диск лежит на шее (src/client/Relic.luau).
Сзади на капюшоне восход: лучи света от хребта к концам перьев, от них по спине к гремучке бежит светящаяся дорожка. Глаз, очков и кругов с точкой на спине нет: владелец их забраковал.
Главное: 1) капюшон в два ряда, второй раскрывается отдельно; 2) солнечный диск, он медленно вращается; 3) восход и дорожка света; 4) тяжёлая гремучка.
Главный миг: кобра хватает хвост, превращается в колесо, катится сквозь стену и на ходу разматывается обратно.
Кости сверх обычных: HoodA..E (первый ряд, у каждого лепестка своя), VeilA..E (второй ряд), Dawn (дуга, по которой диск ложится на шею) и Halo (сам диск), Tongue."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
from kit_b import *
PTS = [(0, -5.0, 19.4), (0, -2.4, 17.4), (0, -1.5, 13.6), (0, -3.2, 9.2), (0, -5.0, 5.2), (.3, -2.6, 2.7), (4.0, .8, 2.6), (5.0, 5.0, 2.5), (.8, 8.0, 2.4), (-4.2, 10.4, 2.2), (-4.0, 14.2, 2.0), (.4, 15.8, 2.0), (3.8, 16.0, 2.8), (4.8, 16.4, 5.6)]
UPS = [(0, .5, 1), (0, 1, .1), (0, 1, -.05), (0, 1, .35), (0, .8, .8), (0, .1, 1)] + [(0, 0, 1)] * 6 + [(0, .6, .8), (0, 1, 0)]
tr = Track(PTS, UPS); k = tr.k; NS = 10
SP = [f'Spine{i + 1}' for i in range(NS)]; CH = ['Neck3', 'Neck2', 'Neck', 'Chest', 'Body'] + SP      # корень у земли: шея складывается вперёд, хвост её не чувствует
K0 = (k[4] + k[5]) / 2 + .01; KN = [.3 * k[1], (k[1] + k[2]) / 2, (k[2] + k[3]) / 2, (k[3] + k[4]) / 2, K0] + [K0 + (.985 - K0) * (i + 1) / NS for i in range(NS)]
wt = hat(CH, KN); at = lambda s: tuple(tr.at(s)); mid = lambda i: at((KN[i] + KN[i + 1]) / 2); HOOD = 'ABCDE'
B = {'Body': (None, at(K0), at(K0 - .02)), 'Chest': ('Body', mid(3), mid(2)), 'Neck': ('Chest', mid(2), mid(1)), 'Neck2': ('Neck', mid(1), mid(0)), 'Neck3': ('Neck2', mid(0), at(.01)), 'Head': ('Neck3', (0, -5.2, 19.6), (0, -10, 18.4)), 'Jaw': ('Head', (0, -6.8, 18.9), (0, -10.2, 17.4)), 'Tongue': ('Jaw', (0, -9.6, 18.0), (0, -12.4, 17.2)),
 'Dawn': ('Neck2', (0, -.9, 18.6), (0, -.9, 20)), 'Halo': ('Dawn', (0, -4.0, 22.2), (0, -5.0, 22.2))}
for q in HOOD: B[f'Hood{q}L'] = ('Neck2', (.4, -2.0, 14.8), (6, -2, 15 + 3 * (2 - HOOD.index(q)))); B[f'Veil{q}L'] = ('Neck2', (.4, -1.2, 14.8), (9, -1, 15 + 4 * (2 - HOOD.index(q))))
for i, n in enumerate(SP): B[n] = (SP[i - 1] if i else 'Body', mid(4 + i), at(KN[5 + i]))
m = Model('hoop_cobra', dict(Ink='#2a2470', InkL='#5546c4', Gold='#ffb52e', GoldD='#cf7a1b', Belly='#ffe2a3', Teal='#0f8f97', Aqua='#35d6cf', MirA='#c9f6ff', MirB='#ffffff', MirC='#ffc4ea', MirD='#8fd8ff', Dark='#0f0b2a', Mouth='#d0305f', GlowEye='#ff5a24', GlowAqua='#4dfff0', GlowSun='#ffe45a'), B, gait='slither')

# ---------- тело: полосы ----------
rad = lambda s: float(np.interp(s, [0, k[1], k[2], k[3], k[4], k[6], k[8], k[10], k[11], k[12], 1], [1.5, 1.7, 2.1, 2.6, 2.75, 2.6, 2.4, 2.0, 1.7, 1.35, .95]))
band = lambda s: (s * 11.0) % 1 > .66
N = 54; S_ = np.linspace(0, 1, N + 1); shape = lambda a: 1.0 - (.08 if abs(a - math.pi) < .8 else 0)
tube(m, tr, rad, S_, 10, lambda i, j: 'Gold' if band(S_[i] + .008) else 'Ink', wt, 'body', shape, tip=False)
NB = 36
for i in range(NB):      # брюшные пластины внахлёст
    a, b_ = .012 + .95 * i / NB, .012 + .95 * (i + 1.25) / NB; V = []
    for s, q in ((a, 1.06), (b_, 1.28)):
        c, d, x, u = tr.fr(s); V += [c + (u * math.cos(t) + x * math.sin(t)) * rad(s) * q for t in (math.pi - .9, math.pi - .4, math.pi + .4, math.pi + .9)] + [c - u * rad(s) * .6]
    if i < 18 or i % 2: solid(m, V, [(0, 1, 6, 5), (1, 2, 7, 6), (2, 3, 8, 7), (5, 6, 7, 8, 9), (3, 4, 9, 8), (4, 0, 5, 9), (0, 4, 3, 2, 1)], 'Belly' if i % 2 else 'GoldD', wt((a + b_) / 2), 'belly')
NR = 34
for i in range(NR):      # чешуя крупная: две-три на бок
    s = .015 + .93 * i / NR; c, d, x, u = tr.fr(s); r = rad(s); L = tr.len / NR; g = band(s + .012)
    for a in ((-104, -52, 52, 104) if i % 2 else (-78, 78)):
        t = math.radians(a); o = u * math.cos(t) + x * math.sin(t); scale(m, c + o * r * .97, d, o, r * .56, L * 1.75, .2 * r, 'Gold' if g else 'InkL' if abs(a) > 60 else 'Ink', wt(s), 'scales', color2='GoldD' if g else 'Ink')
s = k[2] + .01; i = 0      # дорожка света: ромбы в золотой оправе от капюшона до гремучки
while s < .95:
    c, d, x, u = tr.fr(s); r = rad(s); h = r * (.62 if i % 2 == 0 else .36); l = tr.len * .021 * (1.25 if i % 2 == 0 else .7); p = c + u * r * .99
    if i % 2 == 0: solid(m, [p + d * l * 1.35 - u * .3, p + x * h * 1.35 - u * .45, p - d * l * 1.35 - u * .3, p - x * h * 1.35 - u * .45, p + d * l * 1.1 + u * .26, p + x * h * 1.1 + u * .16, p - d * l * 1.1 + u * .26, p - x * h * 1.1 + u * .16], [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (3, 2, 1, 0)], 'Gold', wt(s), 'path')
    solid(m, [p + d * l * .85 + u * .2, p + x * h * .8 + u * .1, p - d * l * .85 + u * .2, p - x * h * .8 + u * .1, p + u * (.62 if i % 2 == 0 else .5), p - u * .3], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 0, 5), (2, 1, 5), (3, 2, 5), (0, 3, 5)], 'GlowAqua', wt(s), 'path'); s += .036; i += 1

# ---------- хвост: погремушка из золотых колец и веер ----------
E, D, X_, U_ = tr.fr(.995); RT_ = SP[-1]
for i in range(4):      # гремучка: золотые кольца, между ними свет
    c = E + D * (-.5 + 1.4 * i); q = 2.35 - .2 * i; m.pipe([c, c + D * .55, c + D * 1.1], lambda s, q=q: q * (.72 + .28 * math.sin(math.pi * s)), ['Gold' if i % 2 else 'GoldD'], RT_, 'tail', n=4, sides=8, tip=False); m.pipe([c + D * 1.0, c + D * 1.25, c + D * 1.5], lambda s, q=q: q * .66, ['GlowAqua'], RT_, 'tail', n=2, sides=8, tip=False)
for a in (-76, -50, -25, 0, 25, 50, 76):
    r = math.radians(a); o = D * math.cos(r) + X_ * math.sin(r); p = E + D * 4.8; l = 5.8 - abs(a) * .028; m.lock([p, p + o * l * .5 + U_ * .3, p + o * l], 1.3, .4, tuple(U_), ['Ink', 'Gold'], RT_, 'tail', n=5, w0=.35, peak=.55, border=.62, zig=.12, mirror=False)
    for sg in (1, -1): m.lock([p + o * l * .2 + U_ * .36 * sg, p + o * l * .5 + U_ * .5 * sg, p + o * l * .86 + U_ * .2 * sg], .26, .16, tuple(U_ * sg), ['GlowAqua'], RT_, 'tail', n=4, w0=.4, peak=.5, mirror=False)

# ---------- капюшон: лепестки с зеркалами, сзади восход ----------
HC = A(0, -2.0, 14.8); FW = unit(A(0, -1, .12)); RT = A(1, 0, 0); UPV = unit(np.cross(RT, FW)); UPV = UPV if UPV[2] > 0 else -UPV
PET = [(31, 8.0, 1.75), (57, 9.2, 2.0), (83, 9.2, 2.0), (109, 8.2, 1.85), (135, 6.4, 1.55)]
for i, (a, L, w) in enumerate(((25, 13.4, 1.4), (48, 13.8, 1.55), (71, 13.2, 1.55), (95, 11.8, 1.5), (120, 9.6, 1.35))):      # второй ряд: длинные перья позади, своя кость
    d = RT * math.sin(math.radians(a)) + UPV * math.cos(math.radians(a)); q = lambda s: HC + d * L * s + FW * (2.6 * s * s - 1.5); P = [q(.1), q(.45), q(.8) + d * .2, q(1.04)]
    m.lock(P, w * 1.15, .34, tuple(FW), ['InkL', 'Teal', 'Gold'], f'Veil{HOOD[i]}L', 'hood2', n=7, w0=.5, peak=.62, border=(.55, .82), zig=.16)
    for sg in (1, -1): m.lock([q(.34) + FW * .3 * sg, q(.62) + FW * .34 * sg, q(.93) + d * .2 + FW * .2 * sg], .3, .16, tuple(FW * sg), ['GlowAqua'], f'Veil{HOOD[i]}L', 'hood2', n=5, w0=.35, peak=.6)      # луч восхода вдоль пера
# солнечный диск за головой: гранёное ядро в золотом ободе, лучи через один
SC, SR = A(0, -4.0, 22.2), 3.4; pol = lambda r, a, y: SC + A(r * math.cos(a), y, r * math.sin(a)); T12 = [2 * math.pi * i / 12 for i in range(12)]; dk = {'Halo': 1.0}
m.loft([[pol(SR * .95, a, .38) for a in T12], [pol(SR * .5, a, .62) for a in T12], [SC + A(0, .75, 0)]], ['GlowSun'], [dk] * 3, 'sun', mirror=False); m.loft([[pol(SR * .95, a, -.38) for a in T12[::-1]], [pol(SR * .5, a, -.62) for a in T12[::-1]], [SC - A(0, .75, 0)]], ['GlowSun'], [dk] * 3, 'sun', mirror=False)
R4 = [[pol(r, a, y) for a in T12] for r, y in ((SR * .84, -.45), (SR * 1.12, -.4), (SR * 1.12, .4), (SR * .84, .45), (SR * .84, -.45))]; m.loft(R4, ['Gold', 'GoldD', 'Gold', 'GoldD'], [dk] * 5, 'sun', mirror=False)
for i, a in enumerate(T12): o = A(math.cos(a), 0, math.sin(a)); l = 2.0 if i % 2 == 0 else 1.1; m.lock([SC + o * SR * 1.0, SC + o * (SR * 1.1 + l * .5), SC + o * (SR * 1.1 + l)], .62 if i % 2 == 0 else .42, .28, (0, 1, 0), ['Gold' if i % 2 == 0 else 'GlowSun'], 'Halo', 'sun', n=3, w0=.95, peak=.1, mirror=False)
def curve(a, L, s): d = RT * math.sin(math.radians(a)) + UPV * math.cos(math.radians(a)); return HC + d * L * s + FW * (1.9 * s * s - .1 + .4 * s)      # чаша открыта вперёд
for i, (a, L, w) in enumerate(PET):
    d = RT * math.sin(math.radians(a)) + UPV * math.cos(math.radians(a)); P = [curve(a, L, s) for s in (.08, .45, .8, 1.0)]; bn = f'Hood{HOOD[i]}L'
    m.lock([P[0] - FW * .2, P[1] - FW * .25, P[2] - FW * .25, P[3] + d * 1.5 - FW * .1], w * 1.32, .3, tuple(FW), ['Ink', 'Gold'], bn, 'hood', n=6, w0=.55, peak=.45, border=.78, zig=.14)      # чёрная подложка с золотым концом
    m.lock([P[0] + FW * .15, P[1] + FW * .1, P[2] + FW * .1, P[3] + d * .7 + FW * .1], w * 1.0, .22, tuple(FW), ['Teal', 'Aqua', 'Gold'], bn, 'hood', n=6, w0=.5, peak=.45, border=(.45, .84), zig=.14)
    m.lock([curve(a, L, .1) - FW * .35, curve(a, L, .5) - FW * .75, curve(a, L, .98) - FW * .5], .3, .2, tuple(-FW), ['GoldD', 'Gold'], bn, 'hood', n=4, w0=.5, peak=.4, border=.5, zig=.05)
    c = curve(a, L, .74) + FW * .42; x = np.cross(FW, d); R = lambda q, h, z=0: c + (x * q[0] + d * q[1]) * h + FW * z      # зеркало: гранёная капля, у каждой грани свой отблеск
    ring = [(0, 1.45), (.72, .75), (.86, -.1), (.5, -.95), (0, -1.25), (-.5, -.95), (-.86, -.1), (-.72, .75)]; h = w * .62; o0, o1, o2 = [R(q, h, -.25) for q in ring], [R(q, h * .98, .12) for q in ring], [R(q, h * .55, .4) for q in ring]
    solid(m, [R(q, h * 1.22, -.3) for q in ring] + [R(q, h * 1.2, .1) for q in ring], [(j, (j + 1) % 8, 8 + (j + 1) % 8, 8 + j) for j in range(8)] + [tuple(range(8, 16)), tuple(range(8))[::-1]], 'Gold', bn, 'mirror', True)
    MC = ['MirB', 'MirA', 'MirD', 'MirC', 'MirA', 'MirB', 'MirC', 'MirD']; solid(m, o0 + o1 + o2, [(j, (j + 1) % 8, 8 + (j + 1) % 8, 8 + j) for j in range(8)] + [(8 + j, 8 + (j + 1) % 8, 16 + (j + 1) % 8, 16 + j) for j in range(8)] + [(16, 17, 18, 23), (23, 18, 19, 22), (22, 19, 20, 21), tuple(range(8))[::-1]], lambda f, i=i: 'MirB' if f in (16, 18) else 'MirA' if f == 17 else MC[(f + i) % 8], bn, 'mirror', True)
for i, (a, L) in enumerate(((18, 3.8), (44, 4.8), (70, 5.2), (96, 5.0), (122, 4.2))):      # внутренний ряд
    d = RT * math.sin(math.radians(a)) + UPV * math.cos(math.radians(a)); m.lock([HC + d * .8 + FW * .7, HC + d * L * .6 + FW * 1.15, HC + d * L + FW * 1.1], 1.1, .3, tuple(FW), ['Ink', 'Gold'], f'Hood{HOOD[i]}L', 'hood', n=4, w0=.6, peak=.5, border=.62, zig=.1)
# восход: из хребта поднимаются золотые лучи
for a, l, q in ((0, 7.2, ''), (25, 5.6, 'A'), (48, 6.4, 'B'), (71, 5.2, 'C'), (95, 5.8, 'D')):
    d = RT * math.sin(math.radians(a)) + UPV * math.cos(math.radians(a)); o = HC - FW * 1.75; m.lock([o + d * .4, o + d * l * .5 - FW * .25, o + d * l], .62, .34, tuple(-FW), ['GoldD', 'Gold'], f'Veil{q}L' if a else 'Neck2', 'dawn', n=4, w0=.9, peak=.2, border=.4, zig=.08, mirror=a > 0)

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
HEAD, PITCH, K = (0, -6.1, 19.7), 20, 2.7
m.place(('head', 'jaw', 'teeth', 'tongue', 'brow', 'crown', 'ruff'), HEAD, (PITCH, 0, 0), K)
UP = A(0, 0, -min(t[1][:, 2].min() for t in m.t))      # нижние чешуи ложатся на дорогу
for t in m.t: t[1] = t[1] + UP
m.bones = {n: (p, a + UP, c + UP) for n, (p, a, c) in m.bones.items()}
if __name__ == '__main__': shots(m, face=(A(0, -7.6, 18.8), 6))
