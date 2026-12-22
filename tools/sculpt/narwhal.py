"""Нарвал северного сияния летит, выгнувшись лодкой.
Силуэт: дуга-полумесяц: витой светящийся рог продолжает линию спины вперёд и вверх, сзади поднят огромный хвост-полумесяц, по бокам раскрыты ледяные паруса.
Варианты были: прыжок дугой вниз (морда смотрит в пол), прямая торпеда (скучно), лодка с поднятой головой и хвостом (взята: видно морду, брюхо и хвост сразу).
Поза: грудь вперёд, голова поднята, хвост взмыл выше головы, паруса держат ветер.
Главное: 1) двойной витой рог в треть длины; 2) паруса с лучами-сосульками; 3) шевроны ледяной брони по спине.
Палитра: арктическая синева, белое брюхо в складках, лёд, лиловый перелив сияния, бирюзовый свет."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from scipy.interpolate import CubicSpline
HEAD = (0, -4.35, 6.35); PITCH = -13
SP = np.array([(-3.9, 6.15), (-2.1, 5.15), (.2, 4.55), (2.5, 4.75), (4.5, 5.8), (5.9, 7.4), (6.7, 9.2)]); RR = [1.2, 1.95, 2.02, 1.6, 1.02, .6, .36]
_t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(SP, axis=0), axis=1))]); _t /= _t[-1]; _c, _r = CubicSpline(_t, SP), CubicSpline(_t, RR)
sp = lambda s: A(0, *_c(min(1, max(0, s)))); rad = lambda s: float(_r(min(1, max(0, s))))
def frame(s): d = unit(sp(s + .01) - sp(s - .01)); u = unit(np.cross(d, A(1, 0, 0))); return sp(s), d, u if u[2] > 0 or u[1] < -.5 else -u      # точка, к хвосту, вверх
P_ = [tuple(sp(s)) for s in (.0, .16, .36, .55, .72, .86, 1.0)]
F0, F1, F2 = (1.6, -2.0, 4.6), (4.2, -1.5, 5.8), (7.0, .2, 7.8)
m = Model('frost_narwhal', dict(Main='#3b78bd', Deep='#274b8c', Dark='#131f45', Belly='#f1f7ff', BellyD='#a9c4ea', Ice='#c4f1ff', IceD='#6cc4f0', Violet='#7565e0', Lilac='#c3aefc', Ivory='#fff7e2', Glow='#62f6ff', GlowEye='#ffd84a'), {
 'Body': (None, P_[3], P_[2]), 'Chest': ('Body', P_[2], P_[1]), 'Head': ('Chest', (0, -3.4, 5.9), (0, -5.8, 6.6)), 'Jaw': ('Head', (0, -4.4, 5.5), (0, -6.1, 5.5)),
 'Tail': ('Body', P_[3], P_[4]), 'Tail2': ('Tail', P_[4], P_[5]), 'Tail3': ('Tail2', P_[5], P_[6]), 'FlukeL': ('Tail3', (.3, 6.6, 8.8), (3.4, 7.2, 10.6)),
 'FinL1': ('Chest', F0, F1), 'FinL2': ('FinL1', F1, F2), 'FinBL1': ('Tail', (1.0, 3.2, 4.6), (2.9, 4.6, 4.0))}, gait='fly')
one = lambda n: {n: 1.0}

# ---------- тело ----------
b = Body(); S_ = np.linspace(0, 1, 13)
for i in range(12):
    s = (S_[i] + S_[i + 1]) / 2; bn = 'Chest' if s < .3 else ('Body' if s < .5 else ('Tail' if s < .7 else ('Tail2' if s < .87 else 'Tail3')))
    b.limb(bn, sp(S_[i]), sp(S_[i + 1]), rad(S_[i]), rad(S_[i + 1]), .5)
b.ball('Chest', (0, -2.2, 4.75), (1.75, 1.7, 1.6), k=.6).ball('Chest', (1.35, -1.9, 4.5), (.8, 1.1, .75), k=.5)
V, F = b.mesh((0, -6, 1.8), (2.7, 7.6, 9.9), .11, 1150); m.body(V, F, b.weights(V, .4), 'Main')
L = [(-5.6, 6.1), (-4.6, 5.9), (-4.1, 5.35), (-3.5, 5.6), (-2.9, 4.75), (-2.2, 5.05), (-1.5, 4.2), (-.7, 4.45), (.1, 3.6), (.9, 3.95), (1.7, 3.45), (2.5, 4.05), (3.2, 4.0), (4.0, 4.75), (4.6, 4.85)]
m.under('IceD', [(y + .1, z + (.42 if i % 2 else .3)) for i, (y, z) in enumerate(L)], (0, 4)); m.under('Belly', L, (0, 4))
for a in (.28, .68, 1.08, 1.45): m.paint('BellyD', [(A(a, 0, 0), (-1, 0, 0)), (A(a + .1, 0, 0), (1, 0, 0))], only=('Belly',)); m.paint('BellyD', [(A(-a, 0, 0), (1, 0, 0)), (A(-a - .1, 0, 0), (-1, 0, 0))], only=('Belly',))

# ---------- броня: шевроны льда поперёк спины ----------
def surf(s, a):
    """Точка поверхности: a угол от верха спины в градусах."""
    c, d, e = frame(s); o = e * math.cos(math.radians(a)) + A(1, 0, 0) * math.sin(math.radians(a)); T = np.linspace(.1, 3, 90); h = b.field(c + o * T[:, None]); return c + o * T[np.argmax(h > 0)], o
def chevron(s, ln, wide, h, cols, bn):
    A_ = np.linspace(-wide, wide, 7); R = []
    for k, lift, th in ((0, .0, .12), (.5, h * .6, .2), (1, h, .16)):
        top, bot = [], []
        for i, a in enumerate(A_):
            q = abs(a) / wide; p, o = surf(s + ln * (.22 * q ** 1.5 * (1 - k) + k * (1 - .72 * q ** 1.2 + (.12 if i in (1, 5) else 0))), a); x = p + o * (lift * (1 - .75 * q)); top.append(x); bot.append(x - o * (th + lift * .3))
        R.append(top + bot[::-1])
    m.loft(R, cols, [one(bn)] * 3, 'armor', mirror=False)
for i, (s, ln, wd, h, bn) in enumerate(((.0, .2, 70, .36, 'Chest'), (.14, .2, 74, .46, 'Chest'), (.275, .195, 66, .5, 'Body'), (.405, .185, 62, .46, 'Body'), (.535, .17, 62, .4, 'Tail'), (.655, .155, 62, .33, 'Tail2'), (.77, .13, 62, .26, 'Tail2'))):
    chevron(s, ln, wd, h, ['IceD', 'Ice'] if i % 2 else ['Violet', 'Lilac'], bn)
    p, o = surf(s + ln * .55, 0); c, d, e = frame(s); k = (1.0, 1.7, 2.0, 1.75, 1.4, 1.05, .75)[i]
    m.lock([p - o * .1 - d * .15, p + o * .75 * k + d * .05 * k, p + o * 1.0 * k + d * 1.0 * k], .17 * k, .36 * k, (1, 0, 0), ['IceD', 'Glow' if i in (1, 3, 5) else 'Ice'], bn, 'spines', n=4, sides=4, w0=.95, peak=.2, border=[.4], zig=.06 * k, mirror=False)

# ---------- голова: купол-мелон, короткая морда, лоб венчает рог в короне льда ----------
m.head([(-1.35, [(0, 1.32), (.75, 1.18), (1.35, .55), (1.45, -.25), (1.0, -1.05), (0, -1.3)]),
        (-.5, [(0, 1.5), (.8, 1.34), (1.45, .6), (1.6, -.25), (1.15, -1.05), (0, -1.25)]),
        (.3, [(0, 1.42), (.76, 1.26), (1.32, .52), (1.48, -.3), (1.12, -.95), (0, -1.1)]),
        (.95, [(0, 1.08), (.62, .95), (1.0, .32), (1.18, -.35), (.95, -.82), (0, -.92)]),
        (1.45, [(0, .55), (.42, .46), (.68, .05), (.86, -.42), (.72, -.74), (0, -.8)]),
        (1.85, [(0, .02), (.3, -.03), (.46, -.25), (.54, -.5), (.44, -.7), (0, -.75)]),
        (2.02, [(0, -.24), (.18, -.27), (.25, -.38), (.27, -.52), (.2, -.62), (0, -.65)])])
m.decal('Belly', (0, -.9, -.5), (1, 0, 0), [(-2.2, -1.2), (-2.2, .22), (-1.0, .02), (-.35, -.12), (.3, .18), (1.0, -.05), (2.3, .4), (2.3, -1.2)], 'head')
rb = lambda h: [A(x, -h[0], z) for x, z in h[1]] + [A(-x, -h[0], z) for x, z in reversed(h[1]) if x > 1e-6]
m.loft([rb(h) for h in ((-.2, [(0, -.95), (1.0, -.93), (.8, -1.28), (0, -1.4)]), (.9, [(0, -.8), (.82, -.8), (.64, -1.06), (0, -1.16)]), (1.7, [(0, -.66), (.4, -.68), (.28, -.84), (0, -.9)]))], ['Belly'], [one('Jaw')] * 3, 'jaw', mirror=False)
m.decal('Dark', (0, -.9, -.5), (1, 0, 0), [(-.5, -.32), (-.44, -.14), (.35, -.26), (1.3, -.16), (1.3, -.3), (.3, -.42)], 'head')      # линия рта с улыбкой
MASK = [(.04, -1.0), (.34, -.62), (.52, .0), (.4, .5), (.04, .62)]
m.rock(MASK, .2, (0, -1.52, .5), (56, 0, 0), 'Head', 'crown', ('IceD', 'Ice', 'Ice'), 1.0, top=.6, peak=(.06, 0))
EYE = ((1.0, -1.02, -.08), (.74, -.67, .1))
m.decal('Dark', *EYE, [(-.62, -.42), (-.42, .0), (.52, .5), (.74, .28), (.34, -.2), (-.12, -.36)], 'head')
m.decal('GlowEye', *EYE, [(-.27, -.19), (-.21, .05), (.32, .34), (.44, .18), (.2, -.14)], 'head')
m.decal('Dark', *EYE, [(.08, -.15), (.03, .08), (.1, .24), (.18, .05)], 'head')
m.lock([(.42, -1.42, .3), (1.0, -1.08, .5), (1.75, -.1, .98)], .26, .2, (.6, -.45, .7), ['Ice'], 'Head', 'brow', n=4, w0=.5, peak=.45)
# щёки: ледяные клинья назад, борода из сосулек
for p, w, c in (([(1.2, -.25, .55), (1.95, .25, .85), (2.45, 1.35, 1.55)], .34, 'Lilac'), ([(1.35, -.3, .12), (2.2, .25, .2), (2.85, 1.3, .5)], .4, 'Ice'), ([(1.35, -.3, -.35), (2.05, .2, -.55), (2.5, 1.15, -.7)], .36, 'IceD'), ([(1.05, -.35, -.75), (1.5, .05, -1.25), (1.75, .75, -1.75)], .32, 'Ice')):
    m.lock(p, w, .16, (.75, -.6, .1), [c], 'Head', 'ruff', n=4, w0=.75, peak=.3)
for x, y, l, c in ((0, -1.45, 1.5, 'Ice'), (.3, -1.15, 1.2, 'IceD'), (.55, -.7, 1.0, 'Ice'), (.8, -.2, .8, 'IceD')): m.lock([(x, y, -1.0), (x * 1.1, y - .1, -1.05 - l * .5), (x, y + .2, -1.1 - l)], .19, .17, (0, -1, 0), [c], 'Jaw', 'ruff', n=2, sides=5, w0=.9, peak=.1, mirror=x > 0)
# рог: светящийся стержень и две костяные пряди винтом
H0, HD, HL = A(0, -1.0, .72), unit(A(0, -1, .5)), 6.9
hr = lambda s: .62 * (1 - s) ** .8 + .015
X, Y = A(1, 0, 0), np.cross(HD, A(1, 0, 0))
for ph, c in ((0, 'Ivory'), (120, 'Glow'), (240, 'Ivory')):      # три пряди жгутом: две белые, одна светится
    off = lambda s, ph=ph: (X * math.cos(math.radians(ph + 1500 * s ** .8)) + Y * math.sin(math.radians(ph + 1500 * s ** .8))) * hr(s)
    m.pipe(lambda s, o=off: H0 + HD * HL * s * (.97 if s < 1 else 1) + o(s) * .5, lambda s: hr(s) * .66, [c], 'Head', 'horn', n=30, sides=4)
UP = Y if Y[2] > 0 else -Y
for i in range(7):      # корона осколков у корня рога
    a = math.radians(-22 + 224 * i / 6); o = X * math.cos(a) + UP * math.sin(a); l = (1.15, .95, 1.4, 1.75, 1.4, .95, 1.15)[i]
    m.lock([H0 + o * .3 - HD * .1, H0 + o * (.45 + .35 * l) + HD * .35 * l, H0 + o * (.6 + .65 * l) + HD * .4 * l], .27, .22, tuple(HD), [('Ice', 'Lilac')[i % 2]], 'Head', 'crown', n=2, sides=5, w0=.8, peak=.3, mirror=False)
for y, z, l, w, c in ((-.45, 1.32, 1.5, .62, 'Lilac'), (.25, 1.3, 1.6, .66, 'Ice'), (.9, 1.12, 1.6, .66, 'Lilac')):      # пластины на темени: ряд по середине и по бокам
    m.lock([(0, y - .5, z), (0, y + .35 * l, z + .32), (0, y + l, z + .2)], w, .2, (0, -.2, 1), [c], 'Head', 'ruff', n=3, w0=.6, peak=.4, mirror=False)
    m.lock([(.62, y - .3, z - .2), (.9, y + .4 * l, z + .06), (1.1, y + l, z + .02)], w * .8, .18, (.5, -.2, 1), ['Ice' if c == 'Lilac' else 'IceD'], 'Head', 'ruff', n=3, w0=.6, peak=.4)
m.place(('head', 'jaw', 'ruff', 'brow', 'horn', 'crown'), HEAD, (PITCH, 0, 0), 1.08)

# ---------- паруса ----------
def sail(root, rays, wts, bows, tip_l, w):
    """Плавник: лучи-сосульки, концы торчат за перепонку."""
    Rt = A(*root)
    for i, (e, wt, bo) in enumerate(zip(rays, wts, bows)):
        e, bo = A(*e), A(*bo); q = lambda s, e=e, bo=bo: Rt + (e - Rt) * s + bo * 2 * s * (1 - s); d = unit(q(1) - q(.9))
        m.pipe(lambda s, q=q, d=d: q(min(1, s * 1.12)) + d * max(0, s * 1.12 - 1) * tip_l * 8, lambda s, i=i: w * (1.35 if i == 0 else .8) * (1 - .8 * s), ['Deep', 'IceD', 'Ice'], wt, 'rays', n=6, sides=5, border=(.35, .7), zig=.08, mirror=True)
fw = [('FinL1', 0), ('FinL2', .42)]
RAYS = [(5.9, -.7, 9.6), (7.7, .6, 7.4), (7.5, 1.9, 4.9), (5.2, 2.7, 2.9)]; BOW = [(1.0, -.6, -1.1), (.5, -.2, -.6), (.1, .1, -.2), (0, 0, .3)]
sail(F0, RAYS, [fw, fw, fw, 'FinL1'], BOW, 1.3, .3)
for i in range(3): m.web(F0, RAYS[i], RAYS[i + 1], one('FinL1'), one('FinL2'), one('FinL2') if i < 2 else {'FinL1': .7, 'FinL2': .3}, ['Deep', 'Main', 'Violet', 'Violet', 'Lilac'], nu=5, scallop=.2, sag=.4, bow_a=BOW[i], bow_b=BOW[i + 1], face=(0, 1, .3))
R2 = [(3.5, 4.4, 5.2), (3.6, 5.6, 3.9), (2.5, 6.0, 3.1)]; B2 = [(0, -.2, -.3), (0, 0, -.1), (0, 0, .1)]; q0 = (.9, 3.1, 4.6)
sail(q0, R2, ['FinBL1'] * 3, B2, .7, .2)
for i in range(2): m.web(q0, R2[i], R2[i + 1], one('Tail'), one('FinBL1'), one('FinBL1'), ['Main', 'Violet', 'Lilac'], scallop=.2, sag=.2, nu=3, nv=3, bow_a=B2[i], bow_b=B2[i + 1], face=(0, 0, 1))

SH = [(-.95, -.55), (-.2, -.95), (.75, -.6), (1.0, .1), (.35, .8), (-.7, .6)]      # ледяной наплечник прячет корень паруса
m.rock(SH, .34, (1.75, -1.95, 4.95), (-6, 48, 14), 'Chest', 'armor', ('IceD', 'Ice', 'Ice'), 1.12, top=.6, peak=(.1, .05))
m.rock(SH, .3, (2.35, -1.75, 5.0), (-6, 34, 14), 'FinL1', 'armor', ('Violet', 'Lilac', 'Lilac'), .72, top=.55, peak=(.1, .05))

# ---------- хвост-полумесяц ----------
c, d, e = frame(.98); N = tuple(-e); O = c
fl = lambda x, u, n_=0: tuple(O + A(x, 0, 0) + d * u + e * n_); fb = [('Tail3', 0), ('FlukeL', .2)]
m.lock([fl(.0, -.6), fl(1.7, .1, .1), fl(4.3, .7, .4), fl(4.6, 3.4, 1.0)], 1.0, .3, N, ['Main', 'Violet', 'Ice'], fb, 'fluke', n=8, sides=6, w0=.55, peak=.4, border=[.42, .74], zig=.2)
m.lock([fl(.1, .2, -.12), fl(1.5, .9, -.1), fl(3.2, 1.3, .1), fl(3.5, 3.0, .5)], .62, .2, N, ['Deep', 'Lilac'], fb, 'fluke', n=6, w0=.5, peak=.45, border=[.5], zig=.15)
for x, u, l in ((.55, .5, 1.5), (1.5, .85, 1.35), (2.5, 1.15, 1.2)): m.lock([fl(x, u - .3), fl(x + .1, u + l * .5), fl(x + .35, u + l, .15)], .28, .14, N, ['IceD', 'Ice'], 'FlukeL' if x > .6 else 'Tail3', 'fluke', n=2, border=[.5], w0=.8)
m.lock([fl(0, -.4), fl(0, .7), fl(0, 1.9, .1)], .34, .2, N, ['Glow'], 'Tail3', 'fluke', n=3, w0=.4, peak=.4, mirror=False)

# ---------- знаки: снежинка на боку и огни вдоль борта ----------
q, o = surf(.42, 80); view = (1, 0, 0)
for i in range(6):
    a = math.radians(60 * i + 30); u, v = A(math.cos(a), math.sin(a)), A(-math.sin(a), math.cos(a)); g = lambda x, y: tuple(u * x + v * y)
    m.decal('Glow', q, view, [g(.08, 0), g(.4, .09), g(.85, 0), g(.4, -.09)], depth=1.2)
    for sg in (1, -1): m.decal('Glow', q, view, [g(.36, 0), g(.58, .24 * sg), g(.7, .24 * sg), g(.5, 0)], depth=1.2)
for s, k in ((.555, .24), (.615, .2), (.67, .17), (.72, .14), (.765, .11)): q, o = surf(s, 86); m.decal('Glow', q, (1, 0, .05), [(-k, 0), (0, k * .62), (k, 0), (0, -k * .62)], depth=1.0)
for s, a, k in ((.58, 72, .3), (.67, 70, .26)): q, o = surf(s, a); m.decal('Deep', q, tuple(o), [(-k, -.1 * k), (-.4 * k, .5 * k), (.5 * k, .55 * k), (k, .0), (.2 * k, -.5 * k)], depth=1.0, only=('Main',))
dz = A(0, 0, min(t[1][:, 2].min() for t in m.t))
for t in m.t: t[1] = t[1] - dz
m.bones = {n: (p, a - dz, b_ - dz) for n, (p, a, b_) in m.bones.items()}
if __name__ == '__main__': shots(m, face=(A(0, -5.6, 6.7) - dz, 3.0))
