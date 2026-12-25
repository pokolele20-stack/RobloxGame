"""Леший-пень, хранитель леса. Бежит за игроком по трассе, поэтому главный вид спереди и в три четверти.
Силуэт: замшелый исполинский пень на четырёх корнях-лапах, как паук-краб, колени выше живота. Лицо во весь ствол, сверху корона из сучьев с ульем, впереди две длинные руки-ветви с пальцами-сучьями.
Варианты были: высокое дерево-великан на двух ногах (обычный энт), корневой волк (снова волк), этот самый сильный: у остальных семи нет ни лица во всё тело, ни паучьих корней, ни рук при четырёх ногах.
Поза: корни растопырены, ствол чуть наклонён вперёд, руки разведены и тянутся к добыче, пасть приоткрыта.
Главное: 1) лицо в коре: янтарные глаза в глубине дупел, нос-сук, пасть-трещина со щепками; 2) корона с листьями и улей с мёдом; 3) борода и плащ из мха, трутовики на боку, живая смола в трещинах.
Кости сверх обычных: Beard, Beard2 (борода), BrowL (брови), CrownA, CrownBL, CrownCL (сучья), Hive (улей), FingersL и ThumbL (пальцы), MossL (мох на плечах)."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez
UP = 2.2      # на сколько лицо поднято над местом, где оно вылеплено
m = Model('forest_leshy', dict(BarkD='#33223a', Bark='#5a3a3f', BarkM='#7d5140', BarkL='#b07b4c', Wood='#f3d08c', WoodD='#cf9450', Dark='#190f1f', MossD='#1f6b45', Moss='#3f9c3a', MossL='#a6dc43', Leaf='#e2672c', Cap='#e8452f', Cream='#ffe9bf', Hive='#f4ad34', Glow='#ffb01f', GlowEye='#ffd23c'), {
 'Body': (None, (0, .6, 5.2), (0, .3, 7.6)), 'Chest': ('Body', (0, .3, 7.6), (0, .1, 10.4)), 'Neck': ('Chest', (0, .1, 10.4), (0, 0, 12.4)), 'Head': ('Neck', (0, 0, 12.4), (0, -.3, 17)),
 'Jaw': ('Neck', (0, -1.4, 10.8), (0, -4.4, 9.4)), 'Beard': ('Jaw', (0, -4.7, 9.0), (0, -5.2, 6.4)), 'Beard2': ('Beard', (0, -5.2, 6.4), (0, -5.0, 3.6)),
 'BrowL': ('Head', (.5, -4.3, 14.2), (3.4, -3.8, 15.6)), 'CrownA': ('Head', (0, 2.6, 17.0), (0, 4.2, 22)), 'CrownBL': ('Head', (3.4, -.6, 17.0), (7.4, -1.6, 21)), 'CrownCL': ('Head', (2.0, 2.4, 17.0), (4.2, 4.6, 22)), 'Hive': ('CrownBR', (-8.3, -3.0, 19.0), (-8.3, -3.0, 15)),
 'MossL': ('Chest', (4.2, .2, 13.0), (5.4, .6, 10)),
 'ArmL1': ('Chest', (4.2, -.6, 11.6), (8.6, -.6, 11.2)), 'ArmL2': ('ArmL1', (8.6, -.6, 11.2), (10.2, -5.0, 8.6)), 'ArmL3': ('ArmL2', (10.2, -5.0, 8.6), (9.9, -7.2, 8.3)), 'FingersL': ('ArmL3', (9.9, -6.8, 8.4), (8.8, -10.4, 7.0)), 'ThumbL': ('ArmL3', (9.2, -5.8, 8.2), (7.4, -7.2, 7.2)),
 'LegFL1': ('Body', (2.7, -1.7, 5.4), (6.6, -4.2, 6.2)), 'LegFL2': ('LegFL1', (6.6, -4.2, 6.2), (7.9, -5.6, 1.5)), 'LegFL3': ('LegFL2', (7.9, -5.6, 1.5), (8.6, -7.6, .2)),
 'LegBL1': ('Body', (2.7, 2.4, 5.4), (6.6, 4.7, 6.4)), 'LegBL2': ('LegBL1', (6.6, 4.7, 6.4), (7.8, 6.6, 1.5)), 'LegBL3': ('LegBL2', (7.8, 6.6, 1.5), (8.4, 5.2, .2))}, gait='walk')
rnd = np.random.default_rng(11)

# ---------- ствол, корни, руки ----------
ZR = ((3.2, 2.6), (4.2, 4.0), (5.6, 4.25), (7.5, 3.85), (9.5, 3.6), (11.7, 3.7), (13.7, 3.95), (15.4, 4.1), (16.8, 4.5), (17.8, 4.75))
LEAN = lambda z: -.42 * ((np.maximum(z, 5) - 5) / 10) ** 1.3      # ствол клонится вперёд
def trunk(q):
    z = q[:, 2]; R = np.interp(z, [a for a, _ in ZR], [r for _, r in ZR]); x, y = q[:, 0], (q[:, 1] - LEAN(z)) / .92; a = np.arctan2(x, -y)
    R = R * (1 + .05 * np.cos(9 * a + .5 * np.sin(z * .7)) + .02 * np.cos(17 * a)); d = (np.hypot(x, y) - R) * .8
    return np.maximum(np.maximum(d, z - 14.9 - UP), 3.3 - z)
b = Body(); b.p.append(('Body', .5, lambda q: trunk(q) + np.maximum(0, (q[:, 2] - 7.4) * .3))); b.p.append(('Chest', .5, lambda q: trunk(q) + np.maximum(0, np.abs(q[:, 2] - 9.0) - 1.5) * .3)); b.p.append(('Neck', .5, lambda q: trunk(q) + np.maximum(0, np.abs(q[:, 2] - 11.6) - 1.0) * .3)); b.p.append(('Head', .5, lambda q: trunk(q) + np.maximum(0, 12.6 - q[:, 2]) * .3))
b.ball('Body', (0, .3, 4.0), (3.2, 3.0, 1.4), k=.8)
for n_, h_, kn, an, kr in (('F', (2.5, -1.7, 5.2), (6.6, -4.2, 6.4), (7.9, -5.6, 1.4), 1), ('B', (2.5, 2.4, 5.2), (6.6, 4.7, 6.6), (7.8, 6.6, 1.4), 1.05)):
    h_, kn, an = A(*h_), A(*kn), A(*an); mid = (h_ + kn) / 2 + A(.1, 0, .75)
    b.limb(f'Leg{n_}L1', h_, mid, 2.15 * kr, 1.65 * kr, .9).limb(f'Leg{n_}L1', mid, kn, 1.65 * kr, 1.5 * kr, .4)
    low = (kn * .45 + an * .55) + A(.35, 0, 0); b.limb(f'Leg{n_}L2', kn, low, 1.5 * kr, 1.08 * kr, .4).limb(f'Leg{n_}L2', low, an, 1.08 * kr, 1.0 * kr, .3).ball(f'Leg{n_}L3', an + A(.1, 0, -.35), (1.35 * kr, 1.35 * kr, .85), k=.4)
b.limb('ArmL1', (3.4, -.5, 11.8), (6.2, -.6, 12.1), 1.7, 1.2, .8).limb('ArmL1', (6.2, -.6, 12.1), (8.6, -.6, 11.2), 1.15, 1.05, .4)
b.limb('ArmL2', (8.6, -.6, 11.2), (10.0, -2.8, 9.7), 1.1, 1.4, .4).limb('ArmL2', (10.0, -2.8, 9.7), (10.2, -5.0, 8.6), 1.4, .95, .4).ball('ArmL3', (9.95, -6.0, 8.4), (1.2, 1.35, .75), rot=(12, 0, 8), k=.35)
# дупла глаз, пасть
EYE = A(1.75, -3.75, 11.2 + UP)
b.carve(EYE + A(0, -.1, 0), (1.55, 1.4, 1.1), rot=(0, -20, 0), k=.25)
b.carve((0, -3.9, 8.45 + UP), (2.75, 2.3, .95), k=.25).carve((2.2, -3.5, 8.15 + UP), (1.1, 1.6, .55), rot=(0, 24, 0), k=.25)
b.carve((0, -4.4, 6.9 + UP), (2.9, 1.5, 1.25), k=.3)      # место под челюсть
V, F = b.mesh((0, -10, -.3), (12, 10, 18.6), .2, 1850); m.body(V, F, b.weights(V, .5), 'Bark')

def hit(o, d, far=16):
    """Точка и нормаль поверхности тела на луче снаружи внутрь."""
    o, d = A(*o), unit(A(*d)); T = np.linspace(0, far, 300); h = b.field(o + d * T[:, None])
    if not (h < 0).any(): return None, None
    p = o + d * T[np.argmax(h < 0)]; e = np.eye(3) * .1; q = np.concatenate([p + e, p - e]); f = b.field(q); return p, unit(f[:3] - f[3:])
def wt(p): return b.weights(p[None], .5)[0]
def around(a, z):
    """Точка ствола под углом a градусов (0 вперёд, 90 вбок, 180 назад) на высоте z. Ноги и руки не мешают: луч идёт изнутри наружу."""
    r = math.radians(a); o = A(math.sin(r), -math.cos(r), 0); o = A(0, o[1], 0) if abs(o[0]) < .02 else o; c = A(0, float(LEAN(z)), z); T = np.linspace(1, 7, 140); h = trunk(c + o * T[:, None]); return c + o * T[np.argmax(h > 0)], o
shag = lambda s: .72 + .28 * math.sin(math.pi / 2 * s / .28) if s < .28 else (1 - (s - .28) / .72) ** .82
def tuft(p, n, L, w, col, fall, lift=.42, tip=None, bone=None, thick=.36, border=.55, nn=3, mirror=True, group='fur'):
    """Прядь мха: корень на теле, выгибается наружу и падает по fall."""
    L = max(.7, min(L * rnd.uniform(.82, 1.2), p[2] - .35)); f = A(*fall); f = unit(f - n * min(0, f @ n)); s = np.cross(n, f) * rnd.uniform(-.16, .16) * (1 if mirror else 0); g = f * .72 + n * lift + s
    m.lock([p - n * .25 - f * L * .14, p + g * L * .55, p + (f + s * 2) * L + n * lift * .3 * L], w, w * thick, tuple(n), [col, tip or col], bone or wt(p), group, n=nn, prof=shag, border=border if tip else None, zig=.12 * w if tip else 0, mirror=mirror)
def bark(p, n, d, L, w, col, tip=None, bone=None, mirror=True, out=.1, t=.5, group='bark', sides=5):
    """Плита коры: длинный гранёный клин вдоль d, край чуть отстаёт от ствола."""
    d = unit(A(*d) - n * (A(*d) @ n)); m.lock([p - d * L * .5 - n * .15, p + n * (.2 + out), p + d * L * .5 + n * (out * 1.6)], w, w * t, tuple(n), [col, tip or col], bone or wt(p), group, n=3, sides=sides, prof=lambda s: .62 + .38 * math.sin(math.pi * min(1, s * 1.15)) if s < .8 else .8 - (s - .8) * 3.2, border=.7 if tip else None, zig=.08 if tip else 0, mirror=mirror)
# кора на стволе: ярусы вразбежку, лицо оставлено
C3 = ('BarkM', 'BarkD', 'BarkM', 'BarkL', 'Bark')
for r_, (z, a0, cnt, L) in enumerate(((4.7, 30, 8, 2.6), (6.8, 40, 7, 3.0), (9.0, 58, 7, 3.2), (11.0, 62, 7, 3.2), (13.1, 56, 7, 3.2), (15.3, 34, 9, 3.2))):
    for i in range(cnt + 1):
        a = a0 + (180 - a0) * (i + (.5 if r_ % 2 else 0)) / cnt
        if a > 180.1 or (z > 12 and 95 < a < 179): continue      # там всё закрыл мох
        a = a if abs(a - 180) < 1 else min(174, a + rnd.uniform(-4, 4)); p, n = around(a, z + rnd.uniform(-.5, .5)); mid = abs(n[0]) < .02
        bark(p, n, (rnd.uniform(-.12, .12) * (not mid), 0, 1), L * rnd.uniform(.85, 1.2), 1.02, C3[(i * 2 + r_) % 5], 'BarkL' if (i + r_) % 3 == 0 else None, mirror=not mid)

# ---------- верх пня: годовые кольца и щепа по краю ----------
TOP = 14.55; cy = float(LEAN(TOP + UP))
for k, c in ((.98, 'WoodD'), (.78, 'Wood'), (.58, 'WoodD'), (.38, 'Wood'), (.18, 'WoodD')):
    ring = lambda r, z: [A(r * 4.4 * math.sin(t), cy - r * 4.05 * math.cos(t), z) for t in [2 * math.pi * j / 14 for j in range(14)]]
    m.loft([ring(k, TOP), ring(k * .99, TOP + .42 + .12 * (1 - k))], [c], [{'Head': 1.0}] * 2, 'top', mirror=False)
for i in range(15):       # щепа: пень сломлен, а не спилен
    a = i * 180 / 14; p, n = around(a, 14.5 + UP); p = p - A(0, 0, UP); mid = i in (0, 14); L = (1.5, 2.5, 1.2, 2.1, 3.0, 1.4)[i % 6] * (1.25 if a > 100 else 1)
    m.lock([p - n * .45 - A(0, 0, .9), p + n * .15 + A(0, 0, L * .45), p + n * .25 + A(0, 0, L)], .78, .42, tuple(n), ['BarkM' if i % 2 else 'BarkD', 'Wood'], 'Head', 'splint', n=2, sides=5, prof=lambda s: 1 - .5 * s ** 1.4, border=.55, zig=.12, mirror=not mid)

# ---------- лицо ----------
def eye(c, k=1.0):
    n = unit(A(.24, -1, .04)); P = [(-.78, -.3), (-.2, -.42), (.5, -.16), (.92, .38), (.3, .4), (-.45, .12)]
    m.badge('GlowEye', [[(x * k, y * k) for x, y in P]], c, n, thick=.3, bone='Head', group='eye', mirror=True); m.badge('Dark', [[(.0 * k, -.36 * k), (.16 * k, .02), (.06 * k, .33 * k), (-.08 * k, .0)]], A(*c) + n * .13, n, thick=.1, bone='Head', group='eye', mirror=True)
m.decal('Dark', EYE + A(0, -1.5, 0), (.1, -1, 0), [(-1.4, -.85), (-.3, -1.1), (1.0, -.8), (1.6, .3), (1.1, 1.0), (-.4, .65), (-1.35, -.1)], 'body', depth=3.2)
eye(EYE + A(.0, .3, -.12 - UP), 1.48)
# брови: тяжёлые наплывы коры, сходятся к переносице
m.lock([(.05, -4.35, 11.25), (1.7, -5.55, 12.35), (4.0, -3.7, 13.95)], 1.0, .78, (.1, -.6, .8), ['BarkM', 'BarkL'], 'BrowL', 'brow', n=5, sides=6, w0=.75, peak=.35, border=.62, zig=.12)
m.lock([(.35, -4.6, 11.95), (1.9, -5.3, 13.05), (3.7, -3.7, 14.5)], .8, .6, (.1, -.5, .85), ['BarkD'], 'BrowL', 'brow', n=4, sides=6, w0=.7, peak=.35)
for (x, y, z, L, dx), c, t in zip(((.9, -5.15, 12.15, 1.7, .55), (1.6, -5.35, 12.6, 2.0, .7), (2.35, -5.05, 13.0, 2.2, .8), (3.05, -4.6, 13.4, 2.2, .85), (3.7, -4.0, 13.75, 2.0, .7)), ('Moss', 'MossD', 'Moss', 'MossD', 'Moss'), ('MossL', None, 'MossL', None, 'MossL')):      # мох на бровях свисает наружу
    z += .3; L *= .85; m.lock([(x - .3, y + .35, z), (x + dx * .7, y - .45, z + .35), (x + dx * 1.5, y - .15, z - L * .45)], .5, .24, (0, -.7, .7), [c, t or c], 'BrowL', 'brow', n=4, prof=shag, border=.55 if t else None, zig=.05 if t else 0)
# переносица и нос-сук с обломанным отростком
m.pipe([(0, -3.7, 12.9), (0, -4.9, 11.6), (0, -6.2, 10.9), (0, -6.9, 9.35)], lambda s: .78 - .1 * s + .22 * math.sin(math.pi * min(1, s * 1.05)) ** 2 - .42 * max(0, s - .82) / .18, ['BarkM', 'BarkL'], 'Head', 'nose', n=9, sides=7, border=(.78,), zig=.08, wave=.05, tip=False)
m.lock([(.3, -6.0, 11.0), (.95, -6.7, 11.5), (1.15, -7.3, 12.3)], .24, .24, (0, 0, 1), ['BarkM', 'Wood'], 'Head', 'nose', n=3, sides=5, w0=1, peak=.1, border=.75, mirror=False)
for q in ([(1.1, -7.2, 12.2), (1.7, -7.8, 12.9), (2.3, -7.9, 12.6)], [(1.1, -7.2, 12.2), (.8, -7.9, 13.2), (.35, -8.1, 13.4)]): m.lock(q, .34, .08, (0, -.6, .8), ['MossL'], 'Head', 'nose', n=3, w0=.35, peak=.45, mirror=False)
# скулы, носогубные складки, щёки
for P, w, t, c, tip in (([(.55, -4.75, 9.85), (2.0, -4.85, 9.5), (3.6, -3.1, 10.4)], .55, .5, 'BarkL', None), ([(.7, -4.7, 9.55), (2.2, -4.5, 9.1), (3.5, -2.9, 8.7)], .5, .42, 'BarkM', None), ([(2.6, -3.5, 12.2), (3.6, -2.9, 11.3), (3.7, -2.7, 9.9)], .62, .45, 'BarkM', 'BarkL'), ([(3.1, -3.0, 9.6), (3.6, -2.7, 8.6), (3.3, -2.9, 7.4)], .6, .42, 'BarkD', None), ([(.0, -4.3, 13.0), (.0, -4.75, 13.9), (.0, -4.5, 15.2)], .8, .4, 'BarkM', 'BarkL'), ([(1.5, -4.1, 13.7), (1.6, -4.5, 14.5), (1.6, -4.3, 15.4)], .75, .4, 'BarkD', None)):
    m.lock(P, w, t, (.2 if P[0][0] else 0, -1, .3), [c, tip or c], 'Head' if P[2][2] > 9 else 'Neck', 'cheek', n=4, sides=6, w0=.55, peak=.4, border=.6 if tip else None, zig=.08 if tip else 0, mirror=P[0][0] > 0)
# пасть: тьма, жар смолы в глубине, щепки-зубы
m.decal('Dark', (0, -4, 8.3 + UP), (0, -1, 0), [(-3.2, -.9), (3.2, -.9), (3.3, -.2), (2.5, .5), (-2.5, .5), (-3.3, -.2)], 'body', depth=4, both=False)
g = Body(); g.ball('Neck', (0, -2.2, 8.2), (2.0, 1.0, .75)); V2, F2 = g.mesh((0, -3.4, 7.2), (2.3, -1, 9.2), .2, 90); m.body(V2, F2, [{'Neck': 1.0}] * len(V2), 'Glow', 'maw')
for x, z, L, w in ((.35, 9.25, 1.0, .3), (1.0, 9.2, 1.35, .36), (1.68, 9.02, .95, .3), (2.25, 8.8, 1.15, .32), (2.75, 8.45, .75, .25)):
    y = -4.35 + .1 * x * x * .55; m.lock([(x, y + .15, z + .3), (x + .03, y - .15, z - L * .5), (x - .05, y + .1, z - L)], w, w * .75, (0, 1, 0), ['Cream'], 'Neck', 'teeth', n=2, sides=5, prof=lambda s: 1 - .85 * s ** 1.3)
# челюсть: толстый наплыв коры, внизу борода
j = Body(); j.chain('Jaw', [(3.15, -2.3, 7.9), (2.75, -3.6, 6.95), (1.5, -4.55, 6.5), (0, -4.85, 6.4)], [.6, .78, .9, .98], .4).ball('Jaw', (0, -3.3, 6.3), (2.6, 1.7, .55), k=.4)
V3, F3 = j.mesh((0, -6.2, 5.0), (4.2, -1, 8.9), .16, 300); m.body(V3, F3, [{'Jaw': 1.0}] * len(V3), 'BarkM', 'jaw')
m.decal('Dark', (0, -3.2, 7.6), (0, 0, 1), [(-2.6, -1.2), (2.6, -1.2), (2.6, 1.9), (-2.6, 1.9)], 'jaw', depth=1.6, up=(0, 1, 0), both=False)
for x, z, L, w in ((.0, 7.05, .8, .3), (.68, 7.05, 1.15, .34), (1.4, 7.1, .85, .32), (2.1, 7.2, 1.9, .42), (2.7, 7.4, .8, .28)):
    y = -4.6 + .2 * x * x * .6; m.lock([(x, y + .1, z - .35), (x + .03, y - .2, z + L * .5), (x + .05, y + .05, z + L)], w, w * .75, (0, 1, 0), ['Cream'], 'Jaw', 'teeth', n=2, sides=5, prof=lambda s: 1 - .85 * s ** 1.3, mirror=x > 0)
for x, L, c in ((0, 1.9, 'BarkL'), (1.1, 1.7, 'BarkD'), (2.1, 1.6, 'BarkM'), (2.9, 1.5, 'BarkD')):
    y = -5.95 + .24 * x * x; o = A(x, y, 6.6); m.lock([o + A(0, .45, -1.0), o + A(x * .06, -.15, .1), o + A(x * .1, .35 + .1 * x, 1.25)], .7, .42, (x * .35, -1, .1), [c, 'BarkL'], 'Jaw', 'jaw', n=3, sides=5, w0=.8, peak=.4, border=.6, zig=.06, mirror=x > 0)
# усы и борода
for P, w, c, t in (([(.15, -5.5, 9.75), (2.2, -6.6, 9.9), (4.1, -4.9, 7.7)], .5, 'Moss', 'MossL'), ([(.25, -5.2, 9.95), (2.4, -5.8, 10.3), (4.6, -3.9, 9.0)], .42, 'MossD', 'Moss')): m.lock(P, w, w * .42, (.1, -.8, .5), [c, t], 'Head', 'beard', n=5, prof=shag, border=.55, zig=.08)
for r_, (z, L, xs, y, c, t) in enumerate(((6.45, 5.0, (0, .95, 1.9), -4.3, 'MossD', 'Moss'), (6.55, 3.9, (.5, 1.45, 2.4), -4.85, 'Moss', 'MossL'), (6.5, 2.7, (0, .95, 1.95, 2.85), -5.35, 'MossD', 'MossL'))):
    for x in xs:
        yy = y + .17 * x * x; l = L * (1 - .1 * x) * rnd.uniform(.92, 1.1); m.lock([(x, yy + .35, z + .1), (x * 1.16, yy - .75, z - l * .42), (x * .94, yy - .1, z - l)], .74, .34, (.12 * x, -1, .1), [c, t], [('Jaw', 0), ('Beard', .25), ('Beard2', .62)] if L > 3 else [('Jaw', 0), ('Beard', .4)], 'beard', n=5, prof=shag, border=.58, zig=.1, mirror=x > 0)

for t in m.t:
    if t[3] in ('top', 'splint', 'eye', 'brow', 'nose', 'cheek', 'maw', 'teeth', 'jaw', 'beard'): t[1] = t[1] + A(0, 0, UP)

# ---------- мох: плечи, спина ----------
for z, a0, cnt, L, w, c, t, half in ((16.0, 50, 7, 3.0, .95, 'Moss', 'MossL', 0), (14.2, 70, 6, 3.4, 1.0, 'MossD', 'Moss', 1), (12.4, 110, 5, 3.4, 1.0, 'Moss', 'MossL', 0), (10.2, 124, 4, 3.2, 1.0, 'MossD', 'Moss', 1)):
    for i in range(cnt + 1):
        a = a0 + (180 - a0) * (i + .5 * half) / cnt
        if a > 180.1: continue
        if (i * 7 + int(z)) % 5 == 0 and a < 175: continue      # мох лежит пятнами, под ним видна кора
        p, n = around(a, z + rnd.uniform(-.4, .4)); mid = abs(n[0]) < .02; tuft(p + n * .35, n, L, w, c, (0, .1, -1), .5, t, mirror=not mid)
for x, y, z, L, c, t in ((4.0, -1.9, 12.9, 2.9, 'Moss', 'MossL'), (4.4, -.7, 13.1, 3.4, 'MossD', 'Moss'), (4.5, .5, 13.1, 3.4, 'Moss', 'MossL'), (5.6, -1.5, 12.9, 2.8, 'Moss', 'MossL'), (5.9, -.2, 13.0, 3.0, 'MossD', 'MossL'), (7.0, -1.2, 12.5, 2.2, 'Moss', 'MossL'), (7.2, .1, 12.6, 2.4, 'MossD', 'Moss')):
    m.lock([(x - .8, y, z), (x + .6, y * 1.1, z + .3), (x + .9, y * 1.35 - .2, z - L)], .8, .32, (.6, y * .1, .8), [c, t], 'MossL' if x < 5 else 'ArmL1', 'fur', n=4, prof=shag, border=.55, zig=.1)

# ---------- корни-лапы и руки: жилы коры вдоль, узлы, мох на коленях ----------
def strips(bone, a, c, r, cnt, L, w, cols, rows=2, ph=0., keep=None, tip=None):
    """Жилы коры вдоль конечности от a к c: клинья сидят на теле, ряды вразбежку."""
    a, c = A(*a), A(*c); d = unit(c - a); e = unit(np.cross(d, A(.2, .3, 1))); u = np.cross(d, e); T = np.linspace(.2, r, 60)
    for k in range(rows):
        q = a + (c - a) * (k + .5) / rows
        for i in range(cnt):
            t = 2 * math.pi * (i + (.5 if k % 2 else 0) + ph) / cnt; o = e * math.cos(t) + u * math.sin(t); h = b.field(q + o * T[:, None])
            if not (h > 0).any() or (keep and not keep(q, o)): continue
            bark(q + o * (T[np.argmax(h > 0)] - .05), o, d, L * rnd.uniform(.85, 1.2), w, cols[(i + k) % len(cols)], tip if (i + k) % 2 else None, bone, out=.04, t=.42, group='limb', sides=4)
CL = ('BarkM', 'BarkD', 'BarkM', 'BarkL')
for n_, kn, an, hp in (('F', (6.6, -4.2, 6.2), (7.9, -5.6, 1.4), (3.6, -2.4, 5.9)), ('B', (6.6, 4.7, 6.4), (7.8, 6.6, 1.4), (3.6, 3.0, 5.9))):
    sy = 1 if n_ == 'B' else -1; kn, an = A(*kn), A(*an)
    strips(f'Leg{n_}L1', hp, kn, 3, 6, 3.0, .8, CL, 1, tip='BarkL', keep=lambda q, o: o[2] > -.7); strips(f'Leg{n_}L2', kn + A(0, 0, .2), an, 2.6, 5, 2.9, .84, CL, 2, ph=.3, tip='BarkL')
    # корешок обвивает голень
    ax = unit(an - kn); e = unit(np.cross(ax, A(0, 1, 0))); u = np.cross(ax, e); f = lambda s, kn=kn, an=an, e=e, u=u: kn + (an - kn) * (s * 1.02 - .06) + A(.35, 0, 0) * math.sin(math.pi * s) + (e * math.cos(6.6 * s + 1) + u * math.sin(6.6 * s + 1)) * (1.75 - .45 * s)
    m.pipe(f, lambda s: .4 - .12 * s, ['BarkL', 'BarkM'], f'Leg{n_}L2', 'limb', n=10, sides=4, border=(.5,), tip=False, mirror=True)
    # пальцы-корни: расходятся по земле, на концах острые
    for i, (deg, L, w) in enumerate(((-100, 2.5, .6), (-52, 3.2, .72), (-8, 3.6, .8), (36, 3.1, .72), (84, 2.4, .6), (150, 2.0, .6))):
        g = math.radians((90 - 48 * 1) + deg) if n_ == 'F' else math.radians((90 + 48) + deg); d = A(math.sin(g), -math.cos(g), 0); o = A(an[0], an[1], 0) + d * .6
        m.lock([o + A(0, 0, 1.25), o + d * L * .45 + A(0, 0, 1.15), o + d * L * .8 + A(0, 0, .5), o + d * L + A(0, 0, .02)], w, w * .8, (0, 0, 1), ['BarkM' if i % 2 else 'Bark', 'BarkL'], f'Leg{n_}L3', 'paws', n=4, sides=5, prof=lambda s: 1 - .82 * s ** 1.5, border=.72, zig=.1)
    # колено: узел из коры и мох
    for k_, (dx, dy, dz, L, c, t) in enumerate(((.7, -.6, .4, 2.3, 'Moss', 'MossL'), (1.0, .3, .3, 2.5, 'MossD', 'Moss'), (.2, -1.1 * 1, .35, 2.1, 'MossD', 'MossL'), (.4, .95, .4, 2.2, 'Moss', 'MossL'), (1.0, -.5, -.3, 1.6, 'Moss', 'MossL'))):
        o = kn + A(dx, dy, dz) * 1.5; n = unit(A(dx, dy, dz + .3)); m.lock([o - n * .5 + A(-.3, 0, .5), o + n * .7 + A(0, 0, .3), o + n * .75 - A(0, 0, L)], .72, .28, tuple(n), [c, t], {f'Leg{n_}L1': .5, f'Leg{n_}L2': .5}, 'fur', n=4, prof=shag, border=.55, zig=.08)
strips('ArmL1', (6.0, -.6, 12.0), (8.7, -.6, 11.1), 2.4, 5, 2.4, .7, CL, 1, tip='BarkL'); strips('ArmL2', (8.8, -.9, 11.0), (10.2, -5.0, 8.6), 2.6, 5, 2.6, .78, CL, 2, tip='BarkL')
f = lambda s: A(8.7, -.7, 11.1) * (1 - s) + A(10.2, -5.4, 8.5) * s + A(.45, .2, .35) * math.sin(math.pi * s) + (A(0, .5, .85) * math.cos(6 * s) + A(.95, -.2, .1) * math.sin(6 * s)) * (1.45 - .3 * s); m.pipe(f, lambda s: .32 - .08 * s, ['MossD', 'Moss'], 'ArmL2', 'limb', n=9, sides=4, border=(.5,), tip=False, mirror=True)
for x, y, z, dx, dy, dz, L in ((8.9, -.1, 11.6, .5, .75, .9, 2.4), (9.6, -1.0, 11.0, .9, .5, .6, 1.9), (10.6, -2.6, 10.2, .9, .3, .5, 1.5)): m.lock([(x, y, z), (x + dx * L * .5, y + dy * L * .4, z + dz * L * .5), (x + dx * L, y + dy * L * .6, z + dz * L)], .36, .36, (0, 1, 0), ['BarkM', 'Wood'], 'ArmL2', 'limb', n=3, sides=5, w0=1, peak=.05, border=.7, zig=.06)      # сучки на локте
# кисть: четыре длинных пальца-сучка с узловатыми суставами и большой палец
def finger(P, w, bone):
    P = [A(*p) for p in P]; at = lambda s: _bez(P, s)
    m.pipe(at, lambda s: w * (1 - .55 * s) * (1 + .28 * math.exp(-((s - .36) / .06) ** 2) + .24 * math.exp(-((s - .66) / .05) ** 2)) * (1 if s < .8 else 1 - .85 * (s - .8) / .2), ['BarkM', 'BarkL', 'Wood'], bone, 'hands', n=9, sides=5, border=(.45, .82), zig=.04, mirror=True)
for x0, x1, L, w in ((10.75, 11.9, 3.6, .46), (10.25, 10.7, 4.3, .52), (9.65, 9.4, 4.3, .52), (9.1, 8.1, 3.7, .46)): finger([(x0, -6.2, 8.6), (x0 * .5 + x1 * .5, -6.6 - L * .55, 9.7), (x1, -6.4 - L, 8.6), (x1 - .15, -6.4 - L * .98, 6.7)], w, [('ArmL3', 0), ('FingersL', .22)])
finger([(9.0, -5.4, 8.2), (7.7, -5.8, 8.0), (7.0, -7.4, 7.6), (7.3, -8.7, 6.9)], .5, [('ArmL3', 0), ('ThumbL', .25)])
for i in range(6):       # браслет из мха на запястье
    t = 2 * math.pi * i / 6; o = A(math.cos(t), .15, math.sin(t)); p = A(10.15, -4.9, 8.65) + o * .95; m.lock([p + A(0, .7, 0), p + o * .5 + A(0, -.2, 0), p + o * .35 + A(0, -.9, -.9)], .55, .2, tuple(o), ['MossD' if i % 2 else 'Moss', 'MossL'], 'ArmL2', 'fur', n=3, prof=shag, border=.55)
# живот: корешки свисают, в коре живая смола
for i in range(9):
    a = math.radians((0, 35, 70, 105, 140, 180, 20, 85, 125)[i]); q = 2.9 if i < 6 else 1.6; x, y = q * math.sin(a), .1 - q * math.cos(a); x = 0 if abs(x) < .1 else x; z = 3.35 if q > 2 else 3.0; L = (1.6, 2.2, 1.3, 2.0, 1.5, 2.1, 2.4, 1.7, 2.3)[i]
    m.lock([(x, y, z + .7), (x * 1.12, y * 1.12 - .1, z - L * .45), (x * .9, y * .9 + .25, z - L)], .4, .36, (0, 1, 0), ['Bark', 'BarkL'], 'Body', 'limb', n=3, sides=5, w0=1, peak=.05, border=.65, mirror=x > 0)
def crack(P, w, d=(0, 1, 0), bone=None, mirror=True, up=.1):
    """Трещина со светящейся смолой: ломаная по телу, видимому вдоль d."""
    d = unit(A(*d)); C = [q for q in (hit(A(*p) - d * 9, d) for p in P) if q[0] is not None]; R, W = [], []
    if len(C) < 3: return
    for i, (p, n) in enumerate(C):
        t = unit(C[min(len(C) - 1, i + 1)][0] - C[max(0, i - 1)][0]); s = unit(np.cross(t, n)); k = w * (0 if i == len(C) - 1 else (.5 if i == 0 else 1.0 if i % 2 else .7)); R.append([p + n * up] if k == 0 else [p - s * k - n * .15, p + n * (up + .14), p + s * k - n * .15]); W.append({bone: 1.0} if bone else wt(p))
    m.loft(R, ['Glow'], W, 'crack', mirror=mirror)
crack([(2.6, 0, 9.4), (2.2, 0, 8.6), (2.9, 0, 7.8), (2.4, 0, 7.0), (2.9, 0, 6.2), (2.2, 0, 5.4), (2.3, 0, 4.7)], .2); crack([(2.6, 0, 7.4), (1.8, 0, 6.8), (1.7, 0, 6.0), (1.1, 0, 5.3)], .15); crack([(2.6, 0, 6.5), (3.4, 0, 6.1), (3.5, 0, 5.3)], .13)

# ---------- трутовики ----------
def shelf(p, n, w, bone='Chest', mirror=False, L=None):
    """Гриб-трутовик: полка на стволе, сверху красная с кремовым краем, снизу кремовая."""
    n = unit(A(*n) * A(1, 1, 0)); t = np.cross(A(0, 0, 1), n); L = L or w * .95; arc = [math.pi * (i / 6) for i in range(7)]; g = lambda k, z: [A(*p) - n * .3 + t * w * k * math.cos(a) + n * (.3 + L * k * math.sin(a)) + A(0, 0, z * w) for a in arc] + [A(*p) - n * .5 + A(0, 0, z * w)]
    m.loft([g(.35, -.5), g(1.0, -.08), g(1.04, .08), g(.86, .24), g(.42, .46)], ['Cream', 'Cream', 'Cap', 'Cap', 'Leaf'], [{bone: 1.0}] * 5, 'shelf', mirror=mirror)
for a, z, w, bn in ((62, 9.8, 1.75, 'Chest'), (72, 8.3, 1.4, 'Body'), (50, 7.7, 1.05, 'Body'), (80, 6.95, 1.0, 'Body'), (118, 15.0, 1.5, 'Head'), (132, 13.7, 1.1, 'Head'), (-64, 15.7, 1.2, 'Head'), (-76, 14.6, .85, 'Head')): P, N = around(a, z); shelf(P + N * .3, N, w, bn)
for z, y, w in ((4.6, -5.4, .95), (3.6, -5.7, .7)): shelf((8.6, y, z), (1, -.35, 0), w, 'LegFL2')

# ---------- корона ----------
def leaf(p, d, L, c, bone, mirror, face=(0, -.5, 1)):
    d = unit(A(*d)); m.lock([p - d * .1, p + d * L * .5 + A(0, 0, .16 * L), p + d * L - A(0, 0, .14 * L)], L * .36, .1, tuple(unit(A(*face) + rnd.uniform(-.5, .5, 3))), [c], bone, 'leaf', n=2, sides=4, prof=lambda s: .3 if s < .1 else 1, mirror=mirror)
LC = ('Moss', 'MossL', 'Moss', 'Leaf', 'MossL', 'MossD', 'MossL')
def bunch(p, d, k, bone, mirror=True, n=6, c0=0):
    d = unit(A(*d)); e = unit(np.cross(d, A(.3, 1, .1))); u = np.cross(d, e); k *= 1.15; leaf(p, d, 2.1 * k, LC[c0 % 7], bone, mirror)
    for i in range(n): t = 2 * math.pi * i / n + c0; leaf(p - d * .35 * (i % 2), d * .5 + e * math.cos(t) + u * math.sin(t), (1.9 if i % 2 else 1.6) * k, LC[(i + c0 + 1) % 7], bone, mirror)
def bough(P, w, bone, mirror=True, twigs=(), n=7):
    P = [A(*p) for p in P]; m.pipe(P, lambda s: w * (1 - .8 * s) * (1.25 - .25 * min(1, s * 5)), ['BarkM', 'BarkL', 'Wood'], bone, 'crown', n=n, sides=6, border=(.5, .84), zig=.07, wave=.06, mirror=mirror)
    for s, d, L, k in twigs:
        o = _bez(P, s); d = unit(A(*d)); e = o + d * L; m.lock([o - d * .2, o + d * L * .55 + A(0, 0, -.1 * L), e + A(0, 0, .16 * L)], w * .42, w * .42, (0, 1, 0), ['BarkM', 'BarkL'], bone, 'crown', n=3, sides=5, w0=1, peak=.05, border=.6, mirror=mirror)
        if k: bunch(e + A(0, 0, .1 * L), d, k, bone, mirror, 5 if k > 1.2 else 4, int(s * 100))
bough([(3.2, -1.2, 15.6), (7.0, -3.2, 16.2), (7.6, -3.0, 19.0), (11.6, -2.6, 20.6)], 1.35, 'CrownBL', twigs=((.42, (.9, -.6, -.1), 1.8, 1.0), (.62, (-.35, -.5, 1), 2.6, 1.15), (.8, (.5, -.4, 1), 2.0, 1.1), (.97, (1, 0, .35), .4, 1.35)), n=9)
bough([(2.0, 2.2, 15.8), (4.2, 3.8, 18.4), (2.6, 3.2, 20.6), (5.4, 3.6, 23.0)], 1.25, 'CrownCL', twigs=((.4, (1, .4, .5), 2.4, 1.1), (.62, (-.7, -.4, .8), 1.7, 1.1), (.97, (.5, 0, 1), .4, 1.4)), n=8)
bough([(0, 2.8, 15.6), (.3, 4.8, 18.4), (-.5, 3.4, 20.2), (.2, 4.0, 22.2)], 1.15, 'CrownA', False, ((.5, (.8, .8, .3), 1.8, 1.1), (.58, (-.9, .5, .4), 1.8, 1.1), (.97, (0, -.1, 1), .3, 1.35)), 7)
for d_, x, y, z in ((1, 3.9, -2.6, 16.6), (2, 4.6, 1.2, 16.6)): bunch(A(x, y, z), (x * .3, y * .2, .6), .85, 'Head', True, 4, d_)      # молодая поросль на срезе

# ---------- улей ----------
H = A(-8.3, -3.0, 18.2); prof = ((.9, .16), (.35, .16), (.1, .75), (-.55, 1.35), (-1.25, 1.72), (-2.0, 1.78), (-2.75, 1.5), (-3.4, 1.0), (-3.85, .35)); hr = []
for z, q in prof: hr.append([H + A(q * math.sin(t), -q * math.cos(t), z) for t in [2 * math.pi * (j + .5) / 10 for j in range(10)]])
cen = lambda q: H * A(1, 1, 0) + A(0, 0, q[2])
for i in range(1, len(hr) - 1): m.loft([hr[i], [cen(q) + (q - cen(q)) * 1.1 + (v - q) * .5 + (cen(v) - cen(q)) * 0 for q, v in zip(hr[i], hr[i + 1])], hr[i + 1]], ['Hive', 'WoodD'] if i > 1 else ['BarkM', 'Hive'], [{'Hive': 1.0}] * 3, 'hive', mirror=False)
m.loft(hr[:3], ['BarkM'], [{'CrownBR': 1.0}, {'Hive': 1.0}, {'Hive': 1.0}], 'hive', mirror=False)
hd = [(math.cos(t), math.sin(t)) for t in [2 * math.pi * i / 8 for i in range(8)]]; hp = H + A(0, -1.92, -2.0); m.badge('BarkM', [[(x * .78, y * .78) for x, y in hd]], hp, (0, -1, .06), thick=.25, bone='Hive', group='hive'); m.badge('Dark', [[(x * .56, y * .56) for x, y in hd]], hp + A(0, -.1, 0), (0, -1, .06), thick=.12, bone='Hive', group='hive')
for x, z, L, w in ((-.32, -2.35, 1.5, .2), (.12, -2.4, 2.3, .26), (.5, -2.2, 1.1, .17)): m.lock([H + A(x, -1.8, z + .25), H + A(x, -1.92, z - L * .5), H + A(x, -1.35, z - L)], w, w, (1, 0, 0), ['Glow'], 'Hive', 'hive', n=4, sides=5, prof=lambda s: .7 + .5 * max(0, s - .4) if s < .85 else 1.1 * ((1 - s) / .15) ** .5, mirror=False)
for x, y, z, h_ in ((-2.2, -1.6, -1.0, 40), (1.7, -2.5, -.4, -30), (2.3, -1.4, -2.9, -70)):       # пчёлы
    d = A(math.sin(math.radians(h_)), -math.cos(math.radians(h_)), .1); o = H + A(x, y, z); m.lock([o - d * .42, o, o + d * .42], .27, .27, (0, 0, 1), ['Dark', 'Hive', 'Dark'], 'Hive', 'bee', n=4, sides=6, border=(.3, .75), w0=.6, mirror=False)
    s_ = np.cross(d, A(0, 0, 1))
    for q in (1, -1): m.lock([o + A(0, 0, .2), o + s_ * q * .4 + A(0, 0, .62) - d * .1, o + s_ * q * .75 + A(0, 0, .66) - d * .3], .17, .04, tuple(A(0, 0, 1) - s_ * q * .5), ['Cream'], 'Hive', 'bee', n=2, sides=4, w0=.6, peak=.6, mirror=False)
m.lit = lambda v: .58 if abs(v.x) < 3 and -6 < v.y < -3.9 and 9.3 < v.z < 11.7 else 0      # зубы не тонут в тени усов
from collections import Counter
print(Counter(t[3] for t in m.t).most_common(40))
shots(m, face=(A(0, -4.5, 12.5), 5.0))
