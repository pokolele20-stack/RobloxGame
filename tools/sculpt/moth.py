"""Лунная сатурния. Силуэт: четыре паруса-крыла с длинными закрученными хвостами, над мордой два пера-усика.
Поза: зависла вертикальной дугой, грудь вперёд, брюшко поджато, передние крылья на взмахе вверх.
Главная черта: на каждом крыле горящий полумесяц в тёмном глазке.
Палитра: лунная мята, белый и сиреневый пух, сливовая кромка, бледно-жёлтый свет луны."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
HEAD = (0, -1.75, 6.0); PITCH = 8; KH = 1.15
AB = [(0, .1, 4.9), (0, 1.9, 4.4), (0, 2.9, 2.7), (0, 2.1, 1.5)]      # брюшко
FW = [(.55, -.6, 5.7), (1.6, -1.5, 9.0), (5.2, -1.5, 11.8), (8.6, .4, 11.2)], [(.6, .5, 4.9), (3.4, 1.1, 4.3), (7.0, 1.1, 5.2), (6.4, .8, 9.6), (8.6, .4, 11.2)]
HW = [(.6, .3, 5.3), (3.4, .2, 7.2), (7.2, 1.0, 5.6), (6.2, 2.0, 1.4), (3.7, 2.5, 1.5)], [(.55, .9, 4.4), (.8, 1.6, 2.6), (1.4, 2.2, 1.2), (2.7, 2.5, .5), (3.7, 2.5, 1.5)]
TL = [(3.6, 2.3, 2.2), (5.6, 4.6, -.4), (2.6, 7.6, -1.6), (4.6, 9.4, 3.2)]      # лента хвоста
hw = lambda *P: tuple(rotm(PITCH) @ (A(*P) * KH) + A(*HEAD))
B = {'Body': (None, (0, .6, 4.6), (0, -.9, 5.3)), 'Head': ('Body', (0, -1.2, 5.6), hw(0, -1.2, 0)), 'Abdo1': ('Body', AB[0], (0, 2.2, 3.7)), 'Abdo2': ('Abdo1', (0, 2.2, 3.7), AB[3]),
 'WingFL1': ('Body', (.55, -.1, 5.3), (3.4, -.3, 7.6)), 'WingFL2': ('WingFL1', (3.4, -.3, 7.6), (8.6, .4, 11.2)), 'WingHL1': ('Body', (.55, .6, 4.8), (3.4, 1.3, 4.6)), 'TailL1': ('WingHL1', TL[0], (3.7, 5.0, .4)), 'TailL2': ('TailL1', (3.7, 5.0, .4), TL[3]),
 'FeelL1': ('Head', hw(.3, -.5, .75), hw(1.6, -1.6, 2.6)), 'LegFL': ('Body', (.45, -1.0, 4.6), (.7, -1.8, 3.1)), 'LegML': ('Body', (.55, -.5, 4.3), (1.1, -.9, 2.5)), 'LegBL': ('Body', (.5, .1, 4.2), (1.0, .5, 2.2))}
m = Model('moon_moth', dict(Mint='#8fe8cb', Mint2='#c8f8e2', Teal='#3fb6a8', Plum='#8a2f74', Rose='#f58fb8', Night='#2a2468', Fuzz='#fbf4ff', Fuzz2='#cdb8f5', Body='#7a62c9', Dark='#17112f', Glow='#fff0a0', GlowEye='#ffd84a'), B, gait='fly')

# ---------- крылья: сетка между передним и задним краем, цвет полосами с зубцами ----------
class Wing:
    def __init__(s, lead, trail, nu, V, wt, bell):
        s.L, s.T, s.nu, s.V, s.wt, s.bell = [A(*p) for p in lead], [A(*p) for p in trail], nu, V, wt, bell; s.G = np.array([[s.at(i / nu, v, i) for v in V] for i in range(nu + 1)])
        s.N = np.array([s.norm(i / nu) for i in range(nu + 1)])
    def norm(s, u): a, b = max(0, u - .04), min(1, u + .04); n = unit(np.cross(_bez(s.L, b) + _bez(s.T, b) - _bez(s.L, a) - _bez(s.T, a), _bez(s.T, min(u, .96)) - _bez(s.L, min(u, .96)))); return n if n[1] < 0 or s.bell < 0 else -n
    def at(s, u, v, i=None):
        a, c = _bez(s.L, u), _bez(s.T, u); e = c - a; z = 0 if i is None or i in (0, s.nu) else ((.05 if v > .5 else .02) * (1 if i % 2 else -1) if 0 < v < .99 else (.08 * (1 if i % 2 else -.3) if v > .99 else 0)); return a + e * (v + z) + s.norm(u) * s.bell * math.sin(math.pi * v) * (1 - u * .7)
    def draw(s, col, group):
        for sx in (1, -1):
            for sg in (1, -1):
                for i in range(s.nu):
                    for j in range(len(s.V) - 1):
                        for q, t in enumerate(((0, 1, 2), (0, 2, 3)) if (i + j) % 2 else ((0, 1, 3), (1, 2, 3))):
                            Q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; P = np.array([(s.G[x, y] + s.N[x] * sg * (.05 if 0 < y < len(s.V) - 1 and x < s.nu else .015)) * A(sx, 1, 1) for x, y in (Q[k] for k in t)]); w = [{side(z, sx < 0): x for z, x in s.wt(Q[k][0] / s.nu).items()} for k in t]; nn = np.cross(P[1] - P[0], P[2] - P[0])
                            if np.linalg.norm(nn) < 1e-6: continue
                            if (nn @ (s.N[i] * A(sx, 1, 1))) * sg < 0: P, w = P[[0, 2, 1]], [w[0], w[2], w[1]]
                            m.t.append([col(i, j, sum(Q[k][1] for k in t) / 3 - j - .5), P, w, group])
    def frame(s, u, v): p = s.at(u, v); x = unit(s.at(u, v + .05) - s.at(u, v - .05)); n = s.norm(u); return p, x, unit(np.cross(n, x)), n
    def moon(s, u, v, k, turn=0.0, ns=10):
        """Глазок: розовый ободок, ночь, горящий полумесяц. Плоские веера с обеих сторон крыла."""
        n = s.norm(u); lu, lv = (np.linalg.norm(s.at(u + .04, v) - s.at(u - .04, v)) / .08, np.linalg.norm(s.at(u, v + .04) - s.at(u, v - .04)) / .08); c_, s_ = math.cos(turn), math.sin(turn)
        for sg in (1, -1):
            for c, r, dx, h in (('Rose', 1.0, 0, .11), ('Night', .84, 0, .14), ('Glow', .64, -.05, .17), ('Night', .5, .17, .2)):
                at = lambda a, b: s.at(u + (a * c_ - b * s_) * k / lu, v + (a * s_ + b * c_) * k / lv) + n * sg * h; O = at(dx, 0); R = [at(dx + r * math.cos(2 * math.pi * j / ns), r * math.sin(2 * math.pi * j / ns)) for j in range(ns)]
                for sx in (1, -1):
                    for j in range(ns):
                        P = np.array([O, R[j], R[(j + 1) % ns]]) * A(sx, 1, 1); P = P if (np.cross(P[1] - P[0], P[2] - P[0]) @ (n * A(sx, 1, 1))) * sg > 0 else P[[0, 2, 1]]; m.t.append([c, P, [{side(z, sx < 0): w for z, w in s.wt(u).items()}] * 3, 'moon'])
    def dot(s, u, v, k):
        n = s.norm(u); lu, lv = np.linalg.norm(s.at(u + .04, v) - s.at(u - .04, v)) / .08, np.linalg.norm(s.at(u, v + .04) - s.at(u, v - .04)) / .08; o = s.at(u, v)
        for sg in (1, -1): m.loft([[s.at(u + a * k / lu, v + b * k / lv) + n * sg * .04 for a, b in ((1, 0), (0, 1.2), (-1, 0), (0, -1.2))], [o + n * sg * .2]], ['Mint2'], [s.wt(u)] * 2, 'moon')
    def vein(s, uv, k, c='Teal'):
        P = [s.at(*q) for q in uv]; n = s.norm(uv[1][0]); m.lock([tuple(p) for p in P], k, .1, tuple(n), [c], [(max(s.wt(q[0]), key=s.wt(q[0]).get), t) for q, t in zip(uv, np.linspace(0, .8, len(uv)))], 'vein', n=4, sides=4, w0=1, peak=.05)
def wf(u): k = max(0, min(1, (u - .3) / .35)); return {'Body': 1.0} if u < .01 else {n: v for n, v in (('WingFL1', 1 - k), ('WingFL2', k)) if v > .02}
def wh(u): return {'Body': 1.0} if u < .01 else {'WingHL1': 1.0}
F_ = Wing(*FW, 10, [0, .1, .62, .76, .9, 1], wf, .5); H_ = Wing(*HW, 9, [0, .13, .62, .8, 1], wh, .4)
F_.draw(lambda i, j, q: ('Plum', 'Mint2' if q < 0 else 'Mint', 'Teal', 'Mint2', 'Rose')[j], 'wing')
H_.draw(lambda i, j, q: ('Mint2', 'Mint', 'Teal', 'Rose')[j], 'wing')
F_.moon(.5, .4, 1.15, .5); H_.moon(.42, .42, 1.0, .4)
def ribbon(P, w, x0, x1, cols, border, bone, n=15, zig=.14):
    """Лента с поворотом: поперечник плавно идёт от x0 к x1, на конце расширяется и сходится в точку."""
    P = [A(*p) for p in P]; T = np.linspace(0, 1, n + 1); R, C, W = [], [], []
    for b_ in border: T[np.argmin(np.abs(T[1:-1] - b_)) + 1] = b_
    for i, s in enumerate(T):
        c, d = _bez(P, s), unit(_bez(P, min(1, s + .02)) - _bez(P, max(0, s - .02))); k = min(1, s * 2.2); x = A(*x0) * (1 - k) + A(*x1) * k; x = unit(x - d * (x @ d)); u = np.cross(x, d); f = w * ((1 - .62 * math.sin(math.pi / 2 * min(1, s / .4))) if s < .4 else .38 + .62 * math.sin(math.pi * max(0, (s - .42) / .58)) ** 1.5); z = zig if any(abs(s - q) < 1e-9 for q in border) else 0
        W.append({b_: v for b_, v in (lambda a, c_: (('WingHL1', 1 - a), ('TailL1', a * (1 - c_)), ('TailL2', c_)))(min(1, s / .12), max(0, min(1, (s - .42) / .2))) if v > .02}); C.append(cols[sum(s >= b_ - 1e-9 for b_ in border)]); R.append([c] if i == n else [c + x * f + d * z, c + u * .07, c - x * f + d * z, c - u * .07] if not z else [c + x * f - d * z, c + u * .07 + d * z, c - x * f - d * z, c - u * .07 + d * z])
    m.loft(R, C, W, 'wing')
ribbon(TL, .62, H_.at(.93, 0) - H_.at(.8, 1), (.95, .1, .3), ['Mint', 'Teal', 'Mint2', 'Rose', 'Glow'], [.12, .3, .76, .92], None)
for W_, uv in ((F_, ((.2, .69), (.36, .69), (.52, .69), (.68, .69), )), (H_, ((.3, .72), (.5, .72)))):      # крапины по тёмной полосе
    for u, v in uv: W_.dot(u, v, .2)
for e in ((.03, .3), (.2, .3), (.33, .33)), ((.03, .45), (.25, .62), (.5, .72), (.7, .74)): F_.vein(e, .07)
for e in ((.04, .35), (.15, .38), (.26, .4)), ((.04, .6), (.3, .72), (.55, .75)): H_.vein(e, .06)
m.lock(FW[0], .2, .16, (0, 1, 0), ['Plum'], [('WingFL1', 0), ('WingFL2', .5)], 'vein', n=8, sides=5, w0=1, peak=.05)      # толстая передняя жила

# ---------- брюшко, грудь, пух ----------
m.pipe(AB, lambda s: .82 - .5 * s ** 1.4, ['Body', 'Fuzz2', 'Body', 'Fuzz2', 'Body', 'Fuzz2', 'Body'], [('Body', 0), ('Abdo1', .2), ('Abdo2', .6)], 'abdo', n=9, sides=8, border=(.22, .33, .45, .56, .67, .8), zig=.06)
b = Body(); b.ball('Body', (0, -.35, 5.05), (.95, 1.15, 1.0), (28, 0, 0))
V, F = b.mesh((0, -2, 3.6), (1.4, 1.2, 6.6), .1, 110); m.body(V, F, b.weights(V), 'Fuzz2')
m.fur([(0, -1.75, 5.75), (0, -.7, 5.25), (0, .5, 4.7)], (.95, 1.15), (.02, .34, .66), (7, 7, 6), (1.15, 1.3), (.38, .42), ['Fuzz', 'Fuzz2', 'Fuzz'], 'Body', out=.55, up=(0, .4, 1), n=3, thick=.32, tip='Rose', border=.74)
for x, a in ((.0, 0), (.45, 18), (.85, 40)): m.lock([(x, -1.35, 5.1), (x * 1.3, -1.95, 4.5), (x * 1.35, -1.6, 3.6)], .3, .16, (x * .5, -1, .2), ['Fuzz', 'Fuzz2'], 'Body', 'fur', n=3, border=[.6], w0=.8, mirror=x > 0)      # манишка
m.fur(AB, (.8, .45), (.12, .4, .66), (3, 4, 3), (.8, .55), (.36, .26), ['Fuzz2', 'Fuzz', 'Fuzz2'], lambda s: 'Abdo1' if s < .5 else 'Abdo2', arc=(0, 110), out=.35, up=(0, 1, .6), n=3, thick=.3)
for x, l, c in ((0, 1.7, 'Fuzz'), (.2, 1.35, 'Fuzz2'), (.38, .95, 'Fuzz')): p = A(*AB[3]); m.lock([p + A(x * .5, .25, .45), p + A(x * 1.7, .3, -.3 * l), p + A(x * .7, .1, -l)], .27, .22, (x, 1, .2), [c], 'Abdo2', 'fur', n=3, mirror=x > 0)

# ---------- голова около нуля: пушистый клин, глаза-фасеты, щупики, хоботок ----------
m.head([(-.5, [(0, .75), (.6, .6), (.85, 0), (.6, -.6), (0, -.7)]), (.2, [(0, .85), (.62, .68), (.9, .05), (.6, -.6), (0, -.72)]), (.75, [(0, .55), (.4, .42), (.6, .0), (.4, -.45), (0, -.55)]), (1.05, [(0, .15), (.18, .08), (.25, -.1), (.16, -.3), (0, -.34)])], 'Fuzz', 'Head', 'head')
EC, GA = A(.66, -.48, .1), unit(A(.64, -.77, .06)); xx = unit(np.cross(A(0, 0, 1), GA)); yy = np.cross(GA, xx)
def orb(c, r, col, lim, rings, sides=8, ry=1.2):
    T = np.linspace(math.acos(lim[1]), math.acos(lim[0]), rings); m.loft([[c + GA * r * math.cos(t)] if math.sin(t) < .05 else [c + GA * r * math.cos(t) + (xx * math.cos(2 * math.pi * j / sides) + yy * ry * math.sin(2 * math.pi * j / sides)) * r * math.sin(t) for j in range(sides)] for t in T], [col], [{'Head': 1.0}] * rings, 'head')
orb(EC, .62, 'Dark', (-.3, 1), 4); orb(EC + GA * .07, .6, 'GlowEye', (.76, .96), 2)
o = EC + GA * .66; m.loft([[o - GA * .04 + xx * x + yy * y for x, y in ((-.05, -.36), (.13, -.08), (.05, .34), (-.13, .06))], [o + GA * .09]], ['Dark'], [{'Head': 1.0}] * 2, 'head')
m.lock([(.04, -1.05, .2), (.5, -1.3, .5), (1.15, -.85, .72), (1.6, .0, 1.35)], .3, .15, (.35, -.5, .8), ['Fuzz2', 'Plum'], 'Head', 'head', n=4, sides=5, w0=.5, peak=.4, border=[.7])      # бровь
m.lock([(.2, -.8, -.2), (.34, -1.35, -.5), (.14, -1.75, -.2), (.3, -2.0, .35)], .17, .15, (1, 0, 0), ['Fuzz2', 'Rose'], 'Head', 'head', n=4, sides=5, w0=.8, peak=.2, border=[.6])      # щупики загнуты вверх
m.lock([(.5, -.7, -.25), (.75, -.85, -.6), (1.0, -.55, -1.1)], .24, .15, (.6, -.7, .2), ['Fuzz'], 'Head', 'head', n=3, sides=4, w0=.8)      # щёки
m.lock([(0, -.9, -.3), (0, -1.5, -.6), (0, -1.5, -1.35), (0, -.95, -1.2)], .08, .08, (1, 0, 0), ['Plum'], 'Head', 'head', n=5, sides=4, w0=1, peak=.05, mirror=False)
for a, l in ((35, 1.0), (75, 1.15), (112, 1.05), (145, .9)): t = math.radians(a); o = A(math.sin(t), 0, math.cos(t)); p = o * .72 + A(0, .1, 0); m.lock([p, p + o * .5 * l + A(0, .3, 0), p + o * .7 * l + A(0, .95, 0)], .36, .14, tuple(o + A(0, .3, 0)), ['Fuzz'], 'Head', 'head', n=3, w0=.8)
m.badge('Glow', [[(-.09, -.02), (0, -.2), (.09, -.02), (0, .24)]], (0, -.62, .74), (0, -.6, .8), group='head')
FL = [A(.28, -.55, .7), A(.7, -1.1, 2.0), A(1.6, -2.4, 2.9), A(2.9, -2.2, 3.1)]      # усики-перья
m.lock([tuple(p) for p in FL], .09, .09, (0, 0, 1), ['Plum'], 'FeelL1', 'feel', n=6, sides=4, w0=1, peak=.05)
for i in range(11):
    s = .12 + .08 * i; c, d = _bez(FL, s), unit(_bez(FL, s + .02) - _bez(FL, s - .02)); w = unit(np.cross(d, A(-.3, -.8, .5))); l = 1.05 * math.sin(math.pi * (s * .86 + .12)) ** .8
    for sg in (1, -1): v = w * sg; m.lock([c - v * .03, c + v * l * .55 + d * l * .15, c + v * l * .9 + d * l * .55], .085, .05, tuple(np.cross(v, d)), ['Fuzz', 'Rose'], 'FeelL1', 'feel', n=2, sides=3, w0=.9, peak=.2, border=[.5])
m.place(('head', 'feel'), HEAD, (PITCH, 0, 0), KH)
# ---------- лапки в пуховых штанишках ----------
for bn, P in (('LegFL', ((.4, -1.1, 4.7), (.85, -2.0, 4.3), (.55, -2.1, 3.2), (.7, -2.7, 2.8))), ('LegML', ((.55, -.6, 4.4), (1.45, -1.2, 3.8), (1.05, -1.2, 2.5), (1.3, -1.7, 2.0))), ('LegBL', ((.5, .0, 4.3), (1.4, .5, 3.6), (.95, .7, 2.3), (1.2, .3, 1.6)))):
    a, k, f, e = (A(*p) for p in P); m.lock([a, (a + k) / 2 + A(0, 0, .15), k + (k - a) * .1], .2, .19, (0, -1, 0), ['Fuzz2'], bn, 'leg', n=3, sides=5, w0=.8); m.lock([k + (k - f) * .08, (k + f) / 2 + A(.06, 0, 0), f + (f - k) * .1], .17, .16, (0, -1, 0), ['Fuzz', 'Plum'], bn, 'leg', n=3, sides=5, w0=.7, peak=.4, border=[.66]); m.lock([f + A(0, 0, .12), (f + e) / 2 + A(0, -.05, -.1), e], .09, .09, (0, -1, 0), ['Plum'], bn, 'leg', n=3, sides=4, w0=1, peak=.05)
SC = .52
for t in m.t: t[1] = (t[1] + A(0, 0, .9)) * SC
for n_, (p, u_, v_) in m.bones.items(): m.bones[n_] = (p, (u_ + A(0, 0, .9)) * SC, (v_ + A(0, 0, .9)) * SC)
if __name__ == '__main__': shots(m, face=(A(0, -2.5, 7.4) * SC, 1.5))
