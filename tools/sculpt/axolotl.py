"""Аксолотль-пузырь: розовый великан с шестью перьями-жабрами вокруг улыбки.
Силуэт: широкая плоская голова, за ней корона из шести пышных жабр, низкое тело, плавник от затылка и хвост-весло; сзади жабры веером и светящийся край хвоста.
Варианты были: аксолотль-дракон (злой и колючий, таких хватает), аксолотль в аквариуме (стекло прячет зверя), аксолотль-пузырь (самый сильный: добрый, жабры живут сами).
Поза: стоит на растопыренных лапах, голова приподнята, улыбается.
Главное: 1) жабры-перья со светящимися кончиками шевелятся всегда; 2) улыбка шире глаз; 3) хвост-весло с перепонкой от розового к лиловому.
Главный миг: надувает щёки, жабры встают торчком, вокруг саней вырастает пузырь, глыба отскакивает, пузырь лопается.
Кости сверх обычных: GillA..C (жабры, по два звена), Cheek (щека)."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
G0 = {'A': ((2.5, -5.6, 9.6), (5.4, -4.0, 14.6), (6.6, -2.4, 18.4)), 'B': ((3.4, -5.2, 8.2), (8.4, -3.2, 10.8), (12.4, -1.4, 12.6)), 'C': ((3.4, -5.2, 6.6), (7.8, -2.8, 6.6), (11.2, -.6, 5.6))}
m = Model('bubble_axolotl', dict(Main='#ff9ec4', Deep='#ec6aa6', Light='#ffd3df', Belly='#fff1e4', Gill='#e0307e', GillD='#8f2a86', Violet='#8a5cf0', Dark='#2a1238', Mouth='#8c2560', White='#ffffff', Blush='#ff7f9e', GlowTip='#6ff5ff', GlowSpot='#ffe86b'), {
 'Body': (None, (0, 3.6, 5.2), (0, .4, 5.6)), 'Chest': ('Body', (0, .4, 5.6), (0, -3.2, 6.0)), 'Neck': ('Chest', (0, -3.2, 6.0), (0, -4.8, 6.4)), 'Head': ('Neck', (0, -4.8, 6.6), (0, -11, 6.6)), 'Jaw': ('Head', (0, -5.4, 5.0), (0, -10.6, 4.6)), 'CheekL': ('Head', (3.6, -7.0, 5.6), (5.2, -7.2, 5.6)),
 **{f'Gill{k}L{i + 1}': ('Head' if not i else f'Gill{k}L1', P[i], P[i + 1]) for k, P in G0.items() for i in range(2)},
 'LegFL1': ('Chest', (2.4, -1.8, 5.0), (4.6, -2.0, 3.0)), 'LegFL2': ('LegFL1', (4.6, -2.0, 3.0), (5.2, -2.6, .6)), 'LegFL3': ('LegFL2', (5.2, -2.6, .7), (5.6, -4.4, .2)), 'LegBL1': ('Body', (2.2, 4.2, 4.8), (4.4, 4.4, 2.9)), 'LegBL2': ('LegBL1', (4.4, 4.4, 2.9), (4.9, 4.2, .6)), 'LegBL3': ('LegBL2', (4.9, 4.2, .7), (5.4, 2.4, .2)),
 'Tail': ('Body', (0, 5.6, 5.4), (0, 9.4, 5.8)), 'Tail2': ('Tail', (0, 9.4, 5.8), (0, 13.2, 7.0)), 'Tail3': ('Tail2', (0, 13.2, 7.0), (0, 17.4, 9.0))}, gait='gallop')
# тело собрано поясами: круглому гладкому зверю нужны ровные грани, сетка из шаров мнётся складками
def ring(y, w, top, bot, mid, n=14, sq=.86):
    R = []
    for i in range(n):
        a = 2 * math.pi * (i + .5) / n; c, q = math.cos(a), math.sin(a); R.append(A(w * math.copysign(abs(c) ** sq, c), y, mid + (top - mid if q > 0 else mid - bot) * math.copysign(abs(q) ** sq, q)))
    return R
def hull(P, wts, group='body', n=14): m.loft([ring(*p, n=n) for p in P], ['Main'], wts, group, mirror=False)
hull([(-3.3, 2.7, 8.6, 3.9, 6.2), (-4.6, 4.1, 9.6, 3.6, 6.3), (-6.3, 4.85, 10.0, 3.6, 6.3), (-8.0, 4.75, 9.85, 3.8, 6.2), (-9.6, 4.1, 9.0, 4.05, 6.05), (-10.8, 3.0, 7.9, 4.5, 6.0), (-11.5, 1.6, 6.9, 5.0, 5.95)], [{'Head': 1.0}] * 7, 'hd', n=16)
HD = np.array([t[1] for t in m.t if t[3] == 'hd'])
mix = lambda a, b, k: {a: 1 - k, b: k}
hull([(-5.6, 2.6, 8.2, 3.6, 6.0), (-3.9, 2.9, 8.4, 3.2, 5.9), (-2.0, 3.35, 8.6, 2.9, 5.7), (0, 3.4, 8.6, 2.7, 5.6), (2.2, 3.55, 8.5, 2.6, 5.5), (4.4, 3.4, 8.2, 2.75, 5.5), (6.6, 2.6, 7.7, 3.4, 5.5), (9.2, 1.85, 7.4, 4.2, 5.8), (11.8, 1.35, 7.6, 5.2, 6.4), (14.4, .95, 8.4, 6.6, 7.5), (17.0, .45, 9.4, 8.6, 9.0)],
     [{'Neck': 1.0}, mix('Neck', 'Chest', .5), {'Chest': 1.0}, mix('Chest', 'Body', .5), {'Body': 1.0}, {'Body': 1.0}, mix('Body', 'Tail', .5), {'Tail': 1.0}, mix('Tail', 'Tail2', .6), mix('Tail2', 'Tail3', .5), {'Tail3': 1.0}])
for P, r0, bn in (([(1.6, -1.6, 5.6), (4.9, -1.6, 5.4), (5.0, -2.2, 1.9), (5.2, -2.7, .5)], 1.55, 'F'), ([(1.6, 3.8, 5.4), (4.8, 4.2, 5.4), (4.7, 4.5, 1.9), (4.9, 4.1, .5)], 1.7, 'B')):
    m.pipe(P, lambda s, r0=r0: r0 * (1 - .52 * s), ['Main'], [(f'Leg{bn}L1', 0), (f'Leg{bn}L2', .5)], 'leg', n=6, sides=8, tip=False, mirror=True)
C0, CN = A(3.55, -8.1, 5.75), unit(A(.82, -.62, -.05)); CX = unit(np.cross(A(0, 0, 1), CN)); CU = np.cross(CN, CX)
def puff(r, z, n=9): return [C0 + (CX * math.cos(2 * math.pi * i / n) * 1.1 + CU * math.sin(2 * math.pi * i / n)) * r + CN * z for i in range(n)]
m.loft([puff(1.75, -.6), puff(1.6, .35), puff(1.0, .95), [C0 + CN * 1.15]], ['Main', 'Blush', 'Blush'], [{'CheekL': 1.0}] * 4, 'cheek')
# роспись: светлое брюхо и подбородок, пятна
for y0, y1, z0, z1 in ((-13, -8.6, 5.1, 4.9), (-8.6, -3, 4.9, 4.5), (-5.8, -2, 4.6, 4.3), (-2, 3, 4.3, 4.0), (3, 8, 4.0, 4.7), (8, 13, 4.7, 5.9)):
    for s in (1, -1): m.paint('Belly', [(A(0, y0, 0), (0, -1, 0)), (A(0, y1, 0), (0, 1, 0)), (A(0, y0, z0), (0, -(z1 - z0), y1 - y0)), (A(0, 0, 0), (-s, 0, 0)), (A(s * 4.3, 0, 0), (s, 0, 0))], 'hd' if y1 < -2.5 else 'body', only=('Main',))
EYE = ((2.75, -9.6, 8.15), (.62, -1, .5)); c8 = lambda r, k=1.0, dx=0, dy=0, n=8: [(dx + r * math.cos(2 * math.pi * (i + .5) / n), dy + r * k * math.sin(2 * math.pi * (i + .5) / n)) for i in range(n)]
for y, x, z, r in ((-1.5, 1.5, 8.2, .62), (2.6, 1.2, 8.2, .55), (4.6, 2.1, 7.0, .6), (7.6, 1.0, 7.0, .5)): m.decal('Deep', (x, y, z), (x * .45, 0, 1), c8(r, 1, n=7), depth=2, only=('Main',))
for y, z, r in ((-3.0, 6.5, .5), (.8, 6.15, .8), (5.9, 6.4, .6), (8.2, 6.2, .48), (10.6, 6.6, .36)):
    m.decal('Violet', (3, y, z), (1, 0, .35), c8(r * 1.5, n=9), depth=4, only=('Main', 'Deep')); m.decal('GlowSpot', (3, y, z), (1, 0, .35), c8(r, n=9), depth=4, only=('Violet',))
# улыбка от щеки до щеки
def face_y(x, z):
    best = 0
    for a, b_, c in HD:
        d = (b_[0] - a[0]) * (c[2] - a[2]) - (c[0] - a[0]) * (b_[2] - a[2])
        if abs(d) < 1e-9: continue
        u = ((x - a[0]) * (c[2] - a[2]) - (c[0] - a[0]) * (z - a[2])) / d; v = ((b_[0] - a[0]) * (z - a[2]) - (x - a[0]) * (b_[2] - a[2])) / d
        if u > -1e-6 and v > -1e-6 and u + v < 1 + 1e-6: best = min(best, a[1] + u * (b_[1] - a[1]) + v * (c[1] - a[1]))
    return best
Lp = [(-.02, 5.55), (.6, 5.35), (1.3, 5.3), (2.0, 5.45), (2.65, 5.85), (3.15, 6.45), (3.35, 6.95)]; SM = np.array([(x, face_y(max(0, x), z) - .02, z) for x, z in Lp])
m.pipe(lambda s: np.array([np.interp(s * 6, range(7), SM[:, i]) for i in range(3)]), lambda s: .2 - .07 * s, ['Mouth'], 'Head', 'mouth', n=12, sides=5, tip=False, mirror=True)
N = unit(A(.62, -1, .42)); X = unit(np.cross(A(0, 0, 1), N)); U = np.cross(N, X); EY = A(2.7, -9.55, 8.2); H1 = {'Head': 1.0}
def disc(r, z, n=12, dx=0, dy=0): return [EY + X * (dx + r * math.cos(2 * math.pi * (i + .5) / n)) + U * (dy + r * math.sin(2 * math.pi * (i + .5) / n)) + N * z for i in range(n)]
m.loft([disc(1.3, -1.1), disc(1.35, .1), disc(1.1, .3)], ['Deep', 'Light'], [H1] * 3, 'eye'); m.loft([disc(1.12, .05), disc(1.05, .55), disc(.62, .92), [EY + N * 1.0]], ['Dark'], [H1] * 4, 'eye'); m.loft([disc(.36, .5, 6, -.36, .4), disc(.3, .98, 6, -.36, .4)], ['White'], [H1] * 2, 'eye'); m.loft([disc(.17, .5, 5, .38, -.32), disc(.15, .93, 5, .38, -.32)], ['White'], [H1] * 2, 'eye')
m.decal('Deep', (.7, -11.4, 6.9), (.1, -1, .1), c8(.2, 1, n=5), 'hd', depth=2)
for x, y, z, r in ((1.1, -6.2, 9.8, .5), (2.3, -5.4, 9.1, .38), (0, -7.6, 10, .42)): m.decal('Deep', (x, y, z), (x * .2, -.2, 1), c8(r, 1, n=7), 'hd', depth=2)
# ---------- жабры: стебель и бахрома в два ряда ----------
def gill(k, r, L, cnt):
    P = [A(*p) for p in G0[k]]; Q = [P[0], P[1] + (P[1] - (P[0] + P[2]) / 2) * .8, P[2]]; bn = [(f'Gill{k}L1', 0), (f'Gill{k}L2', .5)]
    m.pipe([Q[0] - (Q[1] - Q[0]) * .12, Q[1], Q[2]], lambda s: r * (1 - .7 * s), ['Deep', 'Gill'], bn, 'gill', n=7, sides=6, border=(.3,), mirror=True)
    for i in range(cnt):
        s = .1 + .88 * i / (cnt - 1); o = _bez(Q, s); d = unit(_bez(Q, min(1, s + .03)) - _bez(Q, s - .03)); f = unit(np.cross(d, A(0, 1, 0))); f = f if f[2] > 0 else -f; l = L * (.55 + .6 * math.sin(math.pi * min(1, .15 + s * .85))); b_ = f'Gill{k}L1' if s < .5 else f'Gill{k}L2'
        for sg in (1, -1):
            e = unit(f * sg + d * .75 + A(0, .15, 0)); m.lock([o - e * .1, o + e * l * .55 + A(0, .25, 0), o + e * l + d * l * .25], .42, .2, (0, 1, 0), ['Gill', 'GillD', 'GlowTip'] if i % 2 else ['Deep', 'Gill', 'GlowTip'], b_, 'gill', n=4, w0=.6, peak=.5, border=(.45, .8), zig=.07)
        e = unit(A(0, 1, 0) + d * .6 + f * .2); m.lock([o, o + e * l * .4, o + e * l * .75], .36, .18, tuple(f), ['GillD', 'Violet'], b_, 'gill', n=3, w0=.6, border=.55, zig=.06)
    m.lock([Q[2] - (Q[2] - Q[1]) * .1, Q[2] + unit(Q[2] - Q[1]) * L * .5, Q[2] + unit(Q[2] - Q[1]) * L], .45, .24, (0, 1, 0), ['Gill', 'GillD', 'GlowTip'], f'Gill{k}L2', 'gill', n=4, border=(.4, .75), zig=.06)
gill('A', .75, 2.6, 8); gill('B', .85, 2.9, 9); gill('C', .7, 2.3, 8)
# ---------- плавник от затылка до кончика хвоста: пластины, край светится ----------
SP = [(0, -3.6, 8.3), (0, 0, 8.4), (0, 4, 8.2), (0, 8, 7.2), (0, 12, 7.3), (0, 15, 8.3), (0, 17.6, 9.2)]; HT = [.3, 1.6, 2.4, 3.6, 5.2, 5.0, 3.2]; BT = [0, 0, 0, 1.4, 3.4, 3.6, 2.2]
bone_at = lambda y: {'Chest': 1.0} if y < 0 else {'Body': 1.0} if y < 5.5 else {'Tail': 1.0} if y < 9.5 else {'Tail2': 1.0} if y < 13.4 else {'Tail3': 1.0}
Y = np.linspace(-3.6, 17.6, 15); ip = lambda q, y: float(np.interp(y, [p[1] for p in SP], q)); Z0 = [p[2] for p in SP]
for up, H in ((1, HT), (-1, BT)):
    for i, y in enumerate(Y):
        h = ip(H, y)
        if h < .5: continue
        z = ip(Z0, y) - (.6 if up > 0 else 1.4 if y < 13 else .7); lean = 1.5 if up > 0 else 1.2; o = A(0, y, z)
        m.lock([o, o + A(0, lean * .4, up * h * .55), o + A(0, lean + h * .25, up * (h + .5))], 1.15 + .1 * h, .2, (1, 0, 0), ['Main', 'Deep', 'Violet', 'GlowTip'], bone_at(y), 'fin', n=5, w0=.8, peak=.45, border=(.3, .58, .86), zig=.16, mirror=False)
e = A(0, 17.2, 9.0)
for dz, l in ((.9, 3.6), (0, 4.2), (-.9, 3.4)): d = unit(A(0, 1, dz * .7 + .3)); m.lock([e - d * .6, e + d * l * .5, e + d * l], 1.0, .2, (1, 0, 0), ['Deep', 'Violet', 'GlowTip'], 'Tail3', 'fin', n=4, border=(.3, .8), zig=.12, mirror=False)
# ---------- лапы: круглые пальцы ----------
for bn, x, y in (('LegFL3', 5.2, -2.6), ('LegBL3', 4.9, 4.2)):
    for a in (-46, -14, 18, 50): r = math.radians(a); d = A(math.sin(r) * 1, -math.cos(r), 0); o = A(x, y, .42); m.lock([o - d * .5 + A(0, 0, .35), o + d * 1.1 + A(0, 0, .25), o + d * 2.2 - A(0, 0, .2)], .55, .5, (0, 0, 1), ['Main', 'Deep'], bn, 'paws', n=4, sides=6, w0=.95, peak=.4, border=.62, prof=lambda s: 1 - .25 * s if s < .9 else 0)
S_ = .88
UP = A(0, 0, -min(t[1][:, 2].min() for t in m.t) * S_)
for t in m.t: t[1] = t[1] * S_ + UP
m.bones = {n: (p, a * S_ + UP, c * S_ + UP) for n, (p, a, c) in m.bones.items()}
if __name__ == '__main__': shots(m, face=(A(0, -7.5, 6.4), 4.8))
