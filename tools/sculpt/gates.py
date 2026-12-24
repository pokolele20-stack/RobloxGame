"""Хозяева ворот: арка мира оживает. Скелет один на арку, хозяина и обе створки, цвет берётся из палитры набора мира (32 столбца).
Арка лепится функцией <мир>_gate набора kit_<мир>.py, здесь её детали получают кости, хозяин получает живое лицо, а проём створки.
Сторона игрока это +Y. Хозяин лепится мордой в -Y у нуля и потом ставится на арку лицом к игроку (Gate.face), поэтому L у костей это левая сторона самого хозяина.
Файлы host_<мир>.py вызывают host('<мир>'), замок лежит в gate_lock.py. Просмотр: OUT=папка python3 -I tools/sculpt/host_pine.py [повороты костей json]. Описание: docs/gates.md."""
import sys, os, json, pathlib, math
import lib, props
from lib import *
here = pathlib.Path(__file__).resolve().parent
WIDE, TALL = 31.3, 22.6      # створка: от петли до середины проёма и высота
TAU = 2 * math.pi

def kit(world, patch=()):
    """Набор мира без выгрузки: его помощники и функция арки."""
    old = getattr(lib, 'kit_export', None); lib.kit_export = lambda K: None; f = here / f'kit_{world}.py'; src = f.read_text()
    for a, b in patch: assert a in src, a; src = src.replace(a, b)
    env = {'__file__': str(f), '__name__': '__main__'}; exec(compile(src, str(f), 'exec'), env); lib.kit_export = old; return env

class Gate(props.Prop):
    def __init__(self, world, patch=()):
        self.env = e = kit(world, patch); c = e['K'].colors; super().__init__('host_' + world, c if any(k.startswith('Glow') for k in c) else {**c, 'Glow': '#FFE96B'}); self.gait, self.kit, self.palette, self.world = 'gate', True, 'kit_' + world, world; e[f'{world}_gate'](self); self.shell = len(self.t)
        for n, p, x in (('DoorL1', None, WIDE), ('DoorL2', 'DoorL1', WIDE * .67), ('DoorL3', 'DoorL2', WIDE * .34)): self.bone(n, p or 'Body', (x, 0, 0))
    def bone(self, name, parent, at, yaw=None, base=(0, 0, 0)):
        """Новая кость; у левой правая пара создаётся сама. yaw и base: точка дана в осях хозяина, см. face."""
        for s in (1, -1):
            n, p = (side(name, s < 0), side(parent, s < 0)); q = A(at[0] * s, at[1], at[2])
            if yaw is not None: q = rotm(0, 0, yaw) @ q + A(*base)
            self.bones[n] = (p, q, q + A(0, 0, 1))
            if n == name and s < 0 or side(name, True) == name: break
    def bind(self, pick, w):
        """Вес деталям, у которых pick(центр, группа, цвет): w имя кости или функция(точка) -> веса."""
        for t in self.t:
            if pick(t[1].mean(0), t[3], t[0]): t[2] = [{w: 1.0}] * 3 if isinstance(w, str) else [w(p) for p in t[1]]
    def drop(self, pick): self.t = [t for t in self.t if not pick(t[1].mean(0), t[3], t[0])]
    def on(self, n0, bone):
        for t in self.t[n0:]: t[2] = [{bone: 1.0}] * 3
    def tint(self, n0, f, bone=None):
        """Перекраска после n0: f(центр, нормаль, цвет) -> цвет."""
        for t in self.t[n0:]:
            n = np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0]); t[0] = f(t[1].mean(0), unit(n), t[0])
    def meat(self, build, color, lo, hi, h=.3, tris=600, group='host', soft=.5):
        """Тело из мышц: кость каждой мышцы даёт вес, соседние кости сливаются плавно."""
        b = Body(); build(b); V, F = b.mesh(lo, hi, h, tris); self.body(V, F, b.weights(V, soft), color, group); return b
    def flip(self, n0):
        """Левая деталь -> правая."""
        self.t += [[t[0], (t[1] * A(-1, 1, 1))[[0, 2, 1]], [{side(z, True): v for z, v in t[2][k].items()} for k in (0, 2, 1)], t[3]] for t in self.t[n0:]]
    def eye(self, at, r, yaw=0, pitch=0, white='Cream', iris='Honey', ink='Coal', lid='Wood', brow=None, browat=(0, -.55, 1.25), browlen=1.5, head='Head', wide=.62, slit=None, sides=9):
        """Живой глаз: шар на своей кости (зрачок смотрит), веко полушарием на кости Lid, бровь на кости Brow. Левый, правый зеркалом."""
        at = A(*at); n0 = len(self.t); R = rotm(pitch, 0, yaw)      # ось взгляда -Y
        def ball(prof, cols, bone, sides=sides): self.lathe([(a, b) for a, b in prof], cols, (0, 0, 0), (90, 0, 0), sides, bone=bone, group='round' if bone.startswith('Eye') else 'lid')
        w = wide; ball([(r * .8, -r * .45), (r, 0), (r * .92, r * .4), (r * w, r * .8), (r * w * .62, r * .93), (0, r * 1.0)], [white, white, white, iris, ink], 'EyeL'); n1 = len(self.t)
        g = r * w * .3; self.lathe([(g, r * .93), (g * .7, r * 1.02)], [white], (-g * .9, 0, g * 1.1), (90, 0, 0), 5, bone='EyeL', group='mark')
        # веко: верхняя половина чуть большего шара, в покое откинуто назад
        k = 1.13; n2 = len(self.t); self.lathe([(r * k * .7, -r * .08), (r * k, -r * .02), (r * k * .9, r * k * .45), (r * k * .55, r * k * .83), (0, r * k)], [lid], (0, 0, 0), (0, 0, 0), 9, bone='LidL', group='lid'); self.turn(n2, (-52, 0, 0))
        if brow:
            n3 = len(self.t); b = A(*browat) * r; l = browlen * r; self.lock([b + A(-l * .75, .05 * r, -.12 * r), b + A(-.1 * l, -.12 * r, .22 * r), b + A(l * .85, .35 * r, .1 * r)], r * .42, r * .3, (0, -1, .5), [brow], 'BrowL', 'brow', n=4, sides=5, w0=.75, peak=.4, mirror=False)
        for t in self.t[n0:]: t[1] = t[1] @ R.T + at
        self.flip(n0)
        for n in ('EyeL', 'LidL') + (('BrowL',) if brow else ()): self.want.append((n, head, tuple(at)))
    def face(self, n0, at, yaw=180, k=1.0, bones=()):
        """Ставит слепленное после n0 хозяйское тело на арку. bones: [(имя, родитель, точка в осях хозяина)...], кости глаз добавляются сами."""
        self.turn(n0, (0, 0, yaw), at, k); base = A(*at)
        for n, p, q in [*bones, *self.want]: self.bone(n, p, A(*q) * k, yaw, base)
        self.want = []
    want: list = []
    def leaf(self, n0):
        """Створка слеплена при x от 0 (середина) до WIDE (петля): веса по ширине, правая зеркалом."""
        a, b, g = WIDE * .34, WIDE * .67, 2.2
        def w(p):
            x = p[0]; u, v = np.clip((x - a) / g + .5, 0, 1), np.clip((x - b) / g + .5, 0, 1); return {k: q for k, q in (('DoorL3', 1 - u), ('DoorL2', u * (1 - v)), ('DoorL1', v * u)) if q > .001}
        # Длинная грань режется там, где гнутся кости: иначе полотно остаётся прямым, а накладки на нём уходят внутрь.
        done = []
        for t in self.t[n0:]:
            polys = [t[1]]
            if np.ptp(t[1][:, 0]) > 12:
                for cut in (a - g / 2, a + g / 2, b - g / 2, b + g / 2):
                    out = []
                    for P in polys:
                        for s in (1, -1):
                            Q = []
                            for i in range(len(P)):
                                p, q = P[i], P[(i + 1) % len(P)]; u, v = (p[0] - cut) * s, (q[0] - cut) * s
                                if u >= 0: Q.append(p)
                                if u * v < 0: Q.append(p + (q - p) * u / (u - v))
                            if len(Q) > 2: out.append(np.array(Q))
                    polys = out
            for P in polys:
                for i in range(1, len(P) - 1):
                    T = np.array([P[0], P[i], P[i + 1]])
                    if np.linalg.norm(np.cross(T[1] - T[0], T[2] - T[0])) > 1e-4: done.append([t[0], T, t[2], t[3] if len(polys) == 1 else 'web'])      # web: лепка не склеит разрезы обратно
        self.t[n0:] = done
        for t in self.t[n0:]: t[2] = [w(p) for p in t[1]]
        self.flip(n0)
    def paw(self, at, k, color, bone='Body', dirs=(1, -1), y=1.0, off=.25):
        """След лапы: общий знак ворот, на обеих сторонах створки."""
        P = ([(-1.0, -.9), (0, -1.15), (1.0, -.9), (1.15, -.2), (.45, .55), (-.45, .55), (-1.15, -.2)], [(-1.75, .1), (-1.25, .1), (-1.05, .75), (-1.4, 1.15), (-1.85, .75)], [(-.95, .95), (-.35, .9), (-.2, 1.6), (-.55, 2.0), (-1.0, 1.65)])
        P = P + tuple([(-x, z) for x, z in q[::-1]] for q in P[1:])
        for d in dirs: self.badge(color, [[(x * k, z * k) for x, z in q] for q in P], (at[0], at[1] + d * y, at[2]), (0, d, 0), thick=off * 2, bone=bone, group='sign')

def smooth(a, b, x): t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t)
def mix(a, b, u): return {k: v for k, v in ((a, 1 - u), (b, u)) if v > .001}

# ================= сосны: олень =================
def pine(g):
    e = g.env; g.drop(lambda c, q, k: q in ('stag', 'eyes', 'ruff', 'gem', 'antler'))
    # фонари: у каждого своя кость, верёвка наверху
    n = 0
    for x in (27.6, 15.6, -27.6, -15.6):
        n += 1; g.bone(f'Lamp{n}', 'Body', (x, 0, 32.2)); g.bind(lambda c, q, k, x=x: abs(c[0] - x) < 2.8 and 24 < c[2] < 33.4 and k in ('BarkD', 'Glow', 'Cap2', 'Rope') and q != 'trunk' and q != 'vine', f'Lamp{n}')
    g.bone('CrownL', 'Body', (33, 0, 30)); g.bind(lambda c, q, k: c[0] > 16 and c[2] > 27 and k in ('Pine', 'PineD', 'PineL', 'Lime', 'Moss') and q not in ('ivy', 'vine'), 'CrownL'); g.bind(lambda c, q, k: c[0] < -16 and c[2] > 27 and k in ('Pine', 'PineD', 'PineL', 'Lime', 'Moss') and q not in ('ivy', 'vine'), 'CrownR')
    n0 = len(g.t)
    def head(b):
        b.limb('Neck', (0, 3, -.5), (0, -3, 2.6), 4.4, 4.5, k=2).ball('Head', (0, -6.6, 5.0), (5.0, 5.2, 4.9), k=2).limb('Head', (0, -9.0, 3.6), (0, -16.0, 1.3), 3.9, 2.75, k=1.6).ball('Head', (3.0, -7.5, 2.4), (2.4, 3.2, 2.7), k=1.4)
        b.limb('Head', (0, -7.6, 8.6), (0, -14.4, 3.6), 1.7, 1.2, k=1)
    g.meat(head, 'Wood', (-1, -20, -7), (8, 9, 12), .32, 820)
    g.tint(n0, lambda c, n, o: 'Coal' if n[2] < -.72 and c[1] < -9 else 'Cream' if c[1] < -12.2 and c[2] < 2.6 or c[2] < .2 and c[1] < -5 else 'Bark' if c[1] > -2.6 else 'Wood2' if n[2] < -.35 or c[1] > -4.4 else 'BarkL' if abs(c[0]) < 1.3 and c[2] > 5 else 'Wood')
    n1 = len(g.t); g.meat(lambda b: b.limb('Jaw', (0, -5.5, -.6), (0, -14.6, -1.2), 2.5, 1.9, k=.6).slab((0, -10, -.35), (0, .05, 1), .3), 'Cream', (-1, -18, -5), (4, -2, 2.5), .26, 200); g.tint(n1, lambda c, n, o: 'Cap2' if n[2] > .6 else 'Cream' if c[1] < -9 else 'Wood')
    g.stone((0, -18.0, 2.3), (1.9, 1.35, 1.35), 'Coal', 3, 12, flat=-9, bone='Head', group='round')
    for s in (1, -1): g.stone((s * .95, -18.5, 1.2), (.45, .5, .4), 'BarkD', 4, 8, flat=-9, bone='Head')
    g.eye((3.5, -10.2, 6.0), 2.1, 26, 0, 'Cream', 'Honey', 'Coal', 'Wood2', 'BarkD', (0, -.75, 1.05), 1.35)
    n1 = len(g.t); g.lock([(4.2, -4.0, 7.2), (8.4, -4.6, 8.8), (12.4, -3.6, 6.6)], 2.2, .9, (0, -1, .35), ['Wood2'], 'EarL', 'ear', n=4, w0=.55, mirror=False); g.lock([(5.2, -4.9, 7.4), (8.4, -5.5, 8.6), (11.2, -4.4, 6.9)], 1.3, .5, (0, -1, .35), ['Cream'], 'EarL', 'ear', n=3, w0=.6, mirror=False); g.flip(n1)
    n1 = len(g.t); g.pipe(e['spline']([(2.4, -4.2, 8.6), (4.4, -3.2, 11.8), (8.0, -2.2, 13.6), (11.8, -1.6, 15.2), (13.6, -1.2, 21.0)]), e['steps']([1.45, 1.3, 1.1, .85, .3]), ['BarkL', 'Cream'], 'Head', 'antler', n=6, sides=6, border=(.7,), mirror=False)
    for a, b, c, w in (((4.4, -3.2, 11.8), (3.2, -4.6, 14.8), (4.6, -4.4, 18.6), 1.0), ((7.8, -2.2, 13.2), (7.4, -3.0, 16.6), (8.8, -2.6, 20.6), .95), ((11.2, -1.6, 14.6), (15.4, -2.0, 14.8), (17.0, -1.6, 18.4), .85)): g.lock([a, b, c], w, w, (0, 1, 0), ['BarkL', 'Cream'], 'Head', 'antler', n=3, sides=5, border=.5, w0=.95, peak=.1, mirror=False)
    g.flip(n1)
    g.badge('GlowG', [[(0, -1.2), (.85, 0), (0, 1.5), (-.85, 0)]], (0, -10.4, 8.6), (0, -.75, .65), thick=.8, bone='Head', group='gem')
    for i, (a, l, y) in enumerate(((-90, 6.6, -1), (-122, 7.2, -.6), (-58, 7.2, -.6), (-150, 8.6, 0), (-30, 8.6, 0), (178, 9.2, .6), (2, 9.2, .6), (150, 8.4, 1), (30, 8.4, 1), (122, 6.6, 1), (58, 6.6, 1))):      # грива-воротник из листьев
        a = math.radians(a); o = A(math.cos(a), 0, math.sin(a)); z = A(0, 0, 1.2); g.lock([o * 3 + A(0, y - .4, 0) + z, o * l * .75 + A(0, y - 3.2, 0) + z, o * l + A(0, y - 1.4, 0) + z], 2.5, .8, (0, -1, 0), [('Pine', 'Lime', 'PineL', 'PineL', 'Pine')[i % 5]], 'Neck', 'ruff', n=3, w0=.8, mirror=False)
    g.lock([(-.5, -16.8, -2.4), (0, -17.0, -5.0), (.2, -15.6, -7.0)], 1.2, .9, (0, -1, 0), ['Moss'], 'Jaw', 'beard', n=3, w0=.8, mirror=False)
    g.face(n0, (0, 1.0, 31.6), bones=(('Neck', 'Body', (0, 3, 0)), ('Head', 'Neck', (0, -3.4, 3.0)), ('Jaw', 'Head', (0, -5.5, .4)), ('EarL', 'Head', (4.2, -4.0, 7.2))))
    # створки: частокол из круглых брёвен, перетянут верёвкой
    n0 = len(g.t); rnd = np.random.default_rng(5); X = np.linspace(1.95, WIDE - 1.75, 8)
    for i, x in enumerate(X):
        h = TALL - 2.4 + 2.2 * math.sin(math.pi * (i + .5) / 8) - (i % 2) * 1.1; r = 2.0; g.cyl((x, 0, .25), (x, 0, h), r * 1.03, r * .94, (lambda c, n, i=i: 'BarkL' if n[2] > .8 else ('Bark', 'BarkD', 'Bark', 'BarkL')[(i * 3 + int(5 * abs(n[0]))) % 4] if i % 3 else ('Bark' if n[0] > 0 else 'BarkD')), 7, .3, spin=.5 * (i % 2))
        g.puff((x, 0, h - .5), (r * 1.15, r * 1.15, 1.7), ['PineL' if i % 2 else 'Moss'], 7, low=-.2, n=2, group='moss', wob=.1, seed=i)
    for z in (5.0, 15.6):
        for y in (2.1, -2.1): g.box((WIDE / 2 - .1, y, z), (WIDE - 1.2, 1.2, 2.3), 'Wood2', bevel=.25)
        for x in (X[1] + .1, X[5]): g.box((x, 0, z), (1.5, 6.0, 2.9), 'Rope', bevel=.3)
    g.beam((WIDE - 3, 2.2, 6), (4.2, 2.2, 14.8), 2.0, .9, 'Wood', up=(0, 1, 0), bevel=.2); g.beam((WIDE - 3, -2.2, 6), (4.2, -2.2, 14.8), 2.0, .9, 'Wood', up=(0, 1, 0), bevel=.2)
    g.leaf(n0)

# ================= кристаллы: хамелеон =================
def crystal(g):
    e = g.env; g.drop(lambda c, q, k: c[0] < -31 and c[2] > 30.5 and q == 'hard' and k in ('PinkL', 'PinkM', 'Pink', 'GlowGold', 'Ink', 'White'))
    # шкура: голова уходит в шею плавно, лапы стоят; спина дышит костью Belly, хвост шестью
    def front(p): x, y, z = p; leg = smooth(3.4, 5.0, abs(y)) * (1 - smooth(28.5, 31.5, z)); return mix('Body', 'Head', min(1, max(0, (-26.5 - x) / 5.5)) ** 1.3 * (1 - leg))
    g.bind(lambda c, q, k: q in ('cham', 'mouth') and c[0] < -10, front); g.bind(lambda c, q, k: q == 'mouth', 'Head'); g.bind(lambda c, q, k: q == 'gem' and c[0] < -30 and c[2] > 34, 'Head')
    bell = lambda p: mix('Body', 'Belly', math.cos(math.pi / 2 * min(1, abs(p[0] - 1) / 25)) ** 2)
    g.bind(lambda c, q, k: q == 'torso', bell); g.bind(lambda c, q, k: q == 'gem' and -27 < c[0] < 27 and c[2] > 34, lambda p: bell(p))
    T = [A(*v) for v in ((27, 0, 30.8), (34.0, 0, 29.4), (39.8, 0, 30.4), (42.2, 0, 35.4), (39.6, 0, 40.8), (34.4, 0, 40.8), (32.3, 0, 36.8), (35.2, 0, 33.8), (38.3, 0, 35.6), (37.0, 0, 37.8))]; T = e['spline'](T)
    # Вершина знает своё кольцо: ближайшая точка кривой у тугого завитка бывает на соседнем витке, и сетку рвало. Шесть суставов делят поворот поровну.
    CUTS = (0, .06, .11, .16, .205, .255, .30, .345, .385, .43, .47, .52, .57, .63, .69, .76, .83, .91, 1); RAD = e['steps']([5.0, 4.1, 3.1, 2.6, 2.2, 1.9, 1.6, 1.35, 1.1, .8]); N = 6; nm = lambda i: f'Tail{i}' if i else 'Body'
    def tail(t): k = min(N, max(0, (t - .07) / .09)); i = min(int(k), N - 1); return mix(nm(i), nm(i + 1), k - i)
    def off(p, t): d = unit(T(min(1, t + .01)) - T(max(0, t - .01))); q = p - T(t); return abs(q @ d) + abs(np.linalg.norm(q) - RAD(t))
    for n, t in enumerate([t for t in g.t if t[3] == 'tail']): i = min(n // 14, len(CUTS) - 2); t[2] = [tail(min(CUTS[i:i + 2], key=lambda c: off(p, c))) for p in t[1]]
    g.bone('Belly', 'Body', (0, 0, 32))
    for i in range(N): g.bone(nm(i + 1), nm(i), tuple(T(.1 + .09 * i)))
    n0 = len(g.t)
    n1 = len(g.t); g.lathe([(4.9, -2.4), (4.6, -.6), (4.2, .9), (3.5, 1.9)], ['TealM', 'PinkL', 'Pink'], (0, 0, 0), (90, 0, 0), 9, bone='EyeL', group='turret'); g.turn(n1, (0, 0, 74), (4.6, -36.6, 35.4)); g.flip(n1)
    g.eye((5.6, -36.9, 35.4), 3.5, 74, 0, 'White', 'Amb', 'Ink', 'PinkM', None, wide=.66, sides=10)
    g.face(n0, (0, 0, 0), yaw=-90, bones=(('Head', 'Body', (0, -28.0, 31.5)),))
    # створки: сросшиеся друзы, поясами порода
    n0 = len(g.t); rnd = np.random.default_rng(8); X = np.linspace(2.3, WIDE - 2.2, 7)
    for i, x in enumerate(X):
        h = TALL + (1.6, -2.4, .2, -1.2, 1.0, -2.8, -.6)[i]; e['gem'](g, (x, 0, .2), (0, 0, 1), h, 2.75, ('teal', 'pink')[i % 2], sides=6, cut=i % 2 == 0, spin=.52, neck=.84, lean=0)
        if i % 2: e['gem'](g, (x + 1.9, 2.2, .2), (.05, .1, 1), 7.5 + 3 * (i % 3), 1.2, 'glow', sides=5, spin=i); e['gem'](g, (x + 1.9, -2.2, .2), (.05, -.1, 1), 7.5 + 3 * (i % 3), 1.2, 'glow', sides=5, spin=i)
    for z in (5.2, 15.4):
        for x0, x1 in ((.5, 10.4), (10.4, 20.8), (20.8, WIDE - .2)): g.box(((x0 + x1) / 2, 0, z + .3 * math.sin(x0)), (x1 - x0 + .1, 5.9, 2.5), e['rocky'], bevel=.5)
    g.leaf(n0)

# ================= пустыня: два феника =================
YAW = 200
def desert(g):
    e = g.env; at = A(38.6, 1.6, 14); R = rotm(0, 0, YAW); loc = lambda p: R.T @ (p * A(1 if p[0] > 0 else -1, 1, 1) - at); sd = lambda c, n: n if c[0] > 0 else side(n, True); hold = lambda c: abs(c[0]) > 31 and c[2] > 14.1
    near = lambda p: tuple(round(float(x), 1) for x in p); paw = set()
    def lit(v):      # поднятая лапа показывает подошву: у пола она запеклась тёмной
        if not paw: paw.update(near(p) for t in g.t if any(b.startswith('Paw') for w in t[2] for b in w) for p in t[1])
        return .9 if near(v) in paw else 0
    g.lit = lit
    g.drop(lambda c, q, k: q == 'sign' and hold(c)); fox = lambda c, q: hold(c) and q != 'tube'
    for t in g.t:
        c = t[1].mean(0); s = 1 if c[0] > 0 else -1
        if t[3] == 'tube':      # хвост выходит из-за спины, корень уезжает назад
            for p in t[1]: p[1] -= 4.4 * smooth(27, 34.5, abs(p[0]))
            t[2] = [{sd(c, k): v for k, v in (mix('Body', 'TailL1', smooth(19, 26, p[2])) if abs(p[0]) > 30.5 else mix('TailL2', 'TailL1', smooth(18, 28, abs(p[0])))).items()} for p in t[1]]
        elif fox(c, t[3]):
            q = loc(c)
            if .4 < abs(q[0]) < 3.4 and q[1] < -1.6 and q[2] < 10.3 and t[0] in ('TrunkD', 'TerraD', 'TerraM', 'Terra'): t[0] = 'Cream' if t[0] == 'TrunkD' else 'TerraL'      # светлые носочки: поднятая лапа обращена к игроку теневой стороной, тёмная читалась палкой
            if .4 < q[0] < 3.4 and q[1] < -1.6 and q[2] < 10.3: t[2] = [{sd(c, 'PawL'): 1.0}] * 3
            elif t[3] == 'ear': t[2] = [{sd(c, 'EarAL' if q[0] > 0 else 'EarBL'): 1.0}] * 3
            else: t[2] = [{sd(c, k): v for k, v in (mix('FoxL', 'HeadL', smooth(12.2, 14.2, loc(p)[2])) if loc(p)[2] > 6 else mix('Body', 'FoxL', smooth(1, 6, loc(p)[2]))).items()} for p in t[1]]
    g.bind(lambda c, q, k: abs(c[0]) < 12 and c[2] > 25 and q != 'tube' and k in ('Gold', 'GoldD', 'GoldL', 'GlowGold'), 'Sun'); g.bone('Sun', 'Body', (0, 0, 35.8)); g.bone('TailL1', 'Body', (34.6, -4, 20)); g.bone('TailL2', 'TailL1', (24, 0, 33.6))
    for n, p, q in (('FoxL', 'Body', (0, 1, 1)), ('HeadL', 'FoxL', (0, .2, 13.4)), ('EarAL', 'HeadL', (2.6, .7, 20)), ('EarBL', 'HeadL', (-2.6, .7, 20)), ('PawL', 'FoxL', (1.9, -1.8, 9.6))): g.bone(n, p, tuple(R @ A(*q) + at))
    n0 = len(g.t); g.eye((2.95, -2.5, 19.2), 1.55, 34, 0, 'Cream', 'Turq', 'Ink', 'Terra', 'Ink', (0, -.72, 1.0), 1.3, head='HeadL'); g.want = []
    for t in g.t[n0:]: t[2] = [{b[:-1] + ('A' if b.endswith('L') else 'B') + 'L': v for b, v in w.items()} for w in t[2]]
    g.stone((0, -6.9, 16.5), (1.25, .95, 1.0), 'Ink', 3, 9, flat=-9, bone='HeadL'); g.turn(n0, (0, 0, YAW), tuple(at)); g.flip(n0)
    for n in ('Eye', 'Lid', 'Brow'):
        for k, x in (('A', 2.95), ('B', -2.95)): g.bone(f'{n}{k}L', 'HeadL', tuple(R @ A(x, -2.5, 19.2) + at))
    # створки: песчаник с половиной солнца, лучи расходятся от середины
    n0 = len(g.t); W = WIDE
    g.box((W / 2, 0, TALL / 2), (W - .3, 2.6, TALL - .4), 'TerraL', bevel=.3)
    for y in (1.6, -1.6):
        s = 1 if y > 0 else -1
        for z, h in ((1.4, 2.8), (TALL - 1.2, 2.4)): g.box((W / 2, y, z), (W - .1, 1.1, h), 'Cream', bevel=.25)
        g.box((W - 1.3, y, TALL / 2), (2.6, 1.0, TALL - 5), 'Cream', bevel=.25)
        for i in range(5):      # лучи солнца клиньями
            a = math.radians(-62 + 31 * i); d = A(math.cos(a), 0, math.sin(a)); x = A(-d[2], 0, d[0]); o = A(0, y * .95, 11.2); l = (12.4, 13.4, 20, 13.4, 12.4)[i]; l = min(l, 7.6 / max(.01, abs(d[2])))
            g.faces([o + d * 6.4 + x * 1.5 - A(0, .5 * s, 0), o + d * 6.4 - x * 1.5 - A(0, .5 * s, 0), o + d * l - A(0, .5 * s, 0), o + d * 6.4 + x * 1.0 + A(0, .45 * s, 0), o + d * 6.4 - x * 1.0 + A(0, .45 * s, 0), o + d * (l - 1) + A(0, .3 * s, 0)], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], 'Gold' if i % 2 == 0 else 'Turq')
        N = 7; arc = [A(math.cos(math.pi * (j / N - .5)), 0, math.sin(math.pi * (j / N - .5))) for j in range(N + 1)]
        for r0, r1, th, c in ((0, 4.0, 1.5, 'GoldL'), (4.0, 5.5, 1.1, 'GoldD')):
            for j in range(N): V = [A(.05, y * .8, 11.2) + d * r for d in (arc[j], arc[j + 1]) for r in ((r0, r1) if r0 else (r1,))]; V = V if r0 else [A(.05, y * .8, 11.2)] + V; V += [v + A(0, s * th, 0) for v in V]; k = len(V) // 2; q = (0, 1, 3, 2) if k == 4 else (0, 1, 2); g.faces(V, [q, tuple(i + k for i in q)] + [(q[i], q[(i + 1) % k], q[(i + 1) % k] + k, q[i] + k) for i in range(k)], c)
        for x in (18.5, 25.0): g.badge('Lapis' if x < 20 else 'TurqD', [[(0, -1.5), (1.2, 0), (0, 1.5), (-1.2, 0)]], (x, y * .95, 5.0 if x > 20 else 17.6), (0, s, 0), thick=.8, bone='Body', group='sign')
    for i in range(6): x = 2.9 + i * (W - 5) / 5; g.box((x, 0, TALL + .5), (3.4, 3.8, 1.6), 'CreamD' if i % 2 else 'Cream', bevel=.3)
    g.leaf(n0)

# ================= сладости: мармеладный мишка =================
def candy(g):
    e = g.env; g.drop(lambda c, q, k: q in ('bear', 'chunk') or c[2] > 34.5 and -3 < c[0] < 14 and k in ('ChocD', 'LimeD', 'Lime') and q in ('rock', 'bear'))
    n0 = len(g.t)
    def body(b):
        b.ball('Hips', (0, .4, 4.8), (5.4, 4.7, 5.2), k=2).ball('Chest', (0, -.2, 9.4), (4.4, 3.8, 4.0), k=2.2).ball('Head', (0, -.7, 15.6), (5.2, 4.5, 4.5), k=.9).ball('Head', (0, -4.4, 14.0), (2.5, 2.1, 1.9), k=1).ball('Head', (4.1, .2, 19.0), (2.1, 1.3, 2.1), k=.7)
        b.limb('ArmL1', (3.8, -.6, 10.6), (7.0, -1.6, 7.8), 2.1, 1.9, k=.8).limb('ArmL2', (7.0, -1.6, 7.8), (6.6, -5.4, 6.8), 1.9, 2.1, k=.6).limb('LegL', (3.2, -2.0, 2.8), (4.9, -7.4, 2.2), 2.6, 2.5, k=1).ball('LegL', (5.0, -8.6, 3.0), (2.4, 1.7, 2.9), k=.7)
    g.meat(body, 'Lime', (-1, -12, -2), (11, 7, 23), .38, 1050); g.tint(n0, lambda c, n, o: 'Cream' if c[1] < -4.7 and 11 < c[2] < 16.2 and abs(c[0]) < 2.6 else 'LimeD' if n[2] < -.5 and c[2] < 11.6 or c[2] > 18 and n[1] < -.8 and 3 < abs(c[0]) < 5.2 else 'Lime')
    n1 = len(g.t); g.meat(lambda b: b.ball('Belly', (0, -2.9, 5.6), (3.6, 2.4, 3.9)), 'Cream', (-1, -7, 0), (5, 1, 11), .34, 110)
    n1 = len(g.t); g.meat(lambda b: b.ball('Jaw', (0, -4.0, 12.6), (1.9, 1.9, 1.2)).slab((0, -4, 12.7), (0, 0, 1), .2), 'Lime', (-1, -7, 10), (3, -1, 14.5), .22, 90); g.tint(n1, lambda c, n, o: 'ChocD' if n[2] > .6 else 'Cream')
    g.stone((0, -6.5, 14.9), (1.0, .7, .75), 'ChocD', 5, 10, flat=-9, bone='Head')
    for s in (1, -1): g.stone((s * 5.0, -10.2, 3.0), (1.35, .5, 1.5), 'LimeD', 4, 10, flat=-9, bone='LegL' if s > 0 else 'LegR')
    g.eye((2.35, -4.2, 16.7), 1.35, 20, 0, 'Cream', 'Choc', 'ChocD', 'LimeD', 'LimeD', (0, -.55, 1.35), 1.15, wide=.74)
    g.stone((4.5, -5.7, 6.9), (.5, 1.45, 1.45), 'Cream', 4, 10, flat=-9, bone='ArmL2')      # светлая ладонь: видна, когда лапа поднята
    n1 = len(g.t); w = e['circ']; e['rings'](g, [w(3.0, -2.8, 7), w(4.6, -1.0, 7, .3), w(4.4, 1.0, 7), w(2.8, 2.4, 7)], lambda i, j: 'Pink' if i > 1 else 'Waffle', 'chunk')
    for a, r, k in ((.3, 2.6, 'Mint'), (1.6, 3.0, 'Yel'), (2.9, 2.4, 'Blue'), (4.2, 3.1, 'Cream'), (5.4, 2.7, 'Vio')): q = A(r * math.cos(a), r * math.sin(a), 2.1); e['sprinkle'](g, q, A(q[0] * .3, q[1] * .3, 1), a * 2, 1.9, .42, k, 4)
    g.turn(n1, (62, 0, -14), (-6.2, -7.0, 7.6), .82)
    for t in g.t[n1:]: t[2] = [{'ArmR2': 1.0}] * 3
    g.face(n0, (4.6, -.6, 34.4), bones=(('Hips', 'Body', (0, 0, 1)), ('Chest', 'Hips', (0, 0, 7)), ('Belly', 'Hips', (0, -1, 5.6)), ('Head', 'Chest', (0, 0, 12.4)), ('Jaw', 'Head', (0, -2.6, 13)), ('ArmL1', 'Chest', (3.8, -.6, 10.6)), ('ArmL2', 'ArmL1', (7.0, -1.6, 7.8)), ('LegL', 'Hips', (3.2, -2.0, 2.8))))
    # створки: вафля в карамельной раме, сверху течёт глазурь
    n0 = len(g.t); W = WIDE; g.box((W / 2, 0, 10.6), (W - 1.0, 1.7, 20.4), 'CakeL', bevel=.2)
    for x in (6.0, 15.7, 25.4): [g.ball((x, y, 9.6), 1.5, 'Glow') for y in (1.9, -1.9)]      # леденцы светятся; без второй сетки Roblox не ставит модели RootPart
    for y in (1.05, -1.05):
        for i in range(6):
            for j in range(4): g.box((3.6 + i * 4.85, y, 3.6 + j * 4.5), (4.0, .9, 3.7), 'Waffle', bevel=0, taper=(1, 1))
    for a, b in (((1.2, 0, .8), (1.2, 0, 21.6)), ((W - 1.2, 0, .8), (W - 1.2, 0, 21.6)), ((1.2, 0, 1.4), (W - 1.2, 0, 1.4))): e['stripes'](g, [a, tuple((A(*a) + A(*b)) / 2), b], 1.35, ('Red', 'Cream'), 2, 7, 1.0)
    rnd = np.random.default_rng(2); D = [3.2, 6.4, 3.6, 8.2, 4.6, 2.8, 7.2, 3.4, 5.0]
    for i, d in enumerate(D): x = 1.9 + i * (W - 3.8) / 8; g.box((x, 0, 21.6 - d / 2), (3.5, 3.5, d), 'Pink', bevel=.9, taper=(1.0, 1.0)); g.puff((x, 0, 21.0), (1.9, 1.95, 1.9), ['Pink'], 7, low=-.1, n=2)
    for i in range(7): x = 3.5 + i * 4.1; y = (1.85, -1.85)[i % 2]; [e['sprinkle'](g, A(x, s * 1.9, 20.2 - (i * 7 % 3)), A(0, s, 0), i * 1.3, 1.9, .4, ('Mint', 'Yel', 'Cream', 'Blue', 'Vio', 'Lime')[i % 6], 4) for s in (1, -1)]
    g.leaf(n0)

# ================= вулкан: каменный титан =================
def lava(g):
    e = g.env; h = g.h0; up = lambda z: 25.2 + (z - 25.2) * 1.27; head = g.t[h:]; k3 = lambda *p: (p[0] * 1.27, 8 + (p[1] - 8) * 1.27, up(p[2])); S = lambda c, n: side(n, c[0] > 0)      # титан смотрит на игрока, его левая рука при x < 0
    for t in head:
        c = t[1].mean(0); t[2] = [{'Jaw' if t[3] == 'teeth' or t[0] in ('SlateL', 'AshD') and t[3] == 'hard' and c[2] < up(29.4) else S(c, 'BrowL') if t[3] == 'hard' and t[0] == 'Ash' and c[2] > up(35) else S(c, 'EyeL') if t[3] == 'eyes' else 'Head': 1.0}] * 3
    for t in g.t[:h]:
        c = t[1].mean(0)
        if abs(c[0]) > 26 and t[3] != 'ground':
            t[2] = [{S(c, k): v for k, v in (mix('ArmL1', 'ArmL2', 1 - smooth(19.4, 22.4, p[2])) if p[2] < 28 else mix('ArmL1', 'Chest', 1 - smooth(27, 33, abs(p[0])))).items()} for p in t[1]]
        else: t[2] = [{'Chest': 1.0}] * 3
    n0 = len(g.t)
    for s in (1, -1): x, y, z = k3(3.5 * s, 16.4, 36.4); g.box((x, y - .4, z), (5.2, 1.8, 3.0), 'SlateD', bevel=.4, bone=side('LidL', s > 0))
    for s in (1, -1): x, y, z = k3(3.3 * s, 17.0, 34.1); g.stone((x, y + .1, z), (.85, .5, 1.05), 'Obs', 2, 9, flat=-9, bone=side('EyeL', s > 0))
    b = lambda n, p, q: g.bone(n, p, (-q[0], q[1], q[2]))
    b('Chest', 'Body', (0, -2, 30)); b('Head', 'Chest', k3(0, 5, 32)); b('Jaw', 'Head', k3(0, 8.6, 29.6)); b('ArmL1', 'Chest', (31, -2, 33)); b('ArmL2', 'ArmL1', (38.6, -1, 21))
    for n, q in (('BrowL', (3.4, 15.8, 36.7)), ('LidL', (3.5, 16.4, 36.4)), ('EyeL', (3.5, 16.5, 33.9))): b(n, 'Head', k3(*q))
    # створки: базальтовые плиты, в щелях жар
    n0 = len(g.t); W = WIDE; g.box((W / 2, 0, 10.6), (W - 1.4, 1.5, 20.0), 'GlowRed', bevel=0); rnd = np.random.default_rng(11); col = [0, 6.6, 12.4, 19.2, 25.0, W]
    for i in range(5):
        cut = [.2, (8.4, 11.6, 6.6, 12.8, 9.0)[i], (17.2, 20.6, 15.2, 19.6, 17.0)[i], (22.4, 23.6, 21.2, 23.0, 22.0)[i]]
        for j in range(3):
            x0, x1, z0, z1 = col[i] + .35, col[i + 1] - .35, cut[j] + .35, cut[j + 1] - .35 + (.35 if j == 2 else 0); q = [(x0 + .1, z0), (x1, z0 + rnd.uniform(0, .5)), (x1 - rnd.uniform(0, .4), z1), (x0 + rnd.uniform(0, .4), z1 - rnd.uniform(0, .5))]; d = 1.9 + rnd.uniform(0, .7); m_ = A(sum(p[0] for p in q) / 4, 0, sum(p[1] for p in q) / 4)
            R3 = [[(m_ + (A(p[0], 0, p[1]) - m_) * k) + A(0, y, 0) for p in q] for k, y in ((.8, -d - .5), (1, -d + .3), (1, d - .3), (.8, d + .5))]; g._rings(R3, e['basalt'], 'Body', 'rock', False)
        x = (col[i] + col[i + 1]) / 2; e['wisp'](g, [(x, 0, cut[3] - 1), (x + .4, 0, cut[3] + 1.4), (x + 1.0, 0, cut[3] + 3.6)], 2.0, 1.7, e['glass'], 3, 5)
    g.leaf(n0)

# ================= грибы: жаба-привратник =================
def shroom(g):
    e = g.env; g.drop(lambda c, q, k: -12 < c[0] < 4 and c[2] > 24 and abs(c[1]) < 11 and (q in ('leaf', 'orb') or q == 'root' or k in ('Moss', 'MossL', 'MossD')))
    def bend(p): z = smooth(6, 30, p[2]); return mix('Body', 'StemL' if p[0] > -3.6 else 'StemR', z)
    g.bind(lambda c, q, k: c[2] > 6, bend); g.bone('StemL', 'Body', (39.4, 0, 7))
    n0 = len(g.t)
    def body(b):
        b.ball('Hips', (0, 1.6, 5.4), (8.4, 6.4, 5.6), k=2).ball('Head', (0, -2.6, 9.6), (7.4, 5.8, 3.9), k=2).ball('Head', (4.4, -3.2, 12.6), (2.9, 2.6, 2.6), k=1.2).ball('Hips', (7.4, 2.0, 2.8), (3.0, 4.6, 3.0), k=1)
        b.limb('ArmL', (6.0, -3.0, 6.0), (9.0, -7.4, 5.0), 2.0, 1.5, k=.8).ball('ArmL', (9.8, -9.2, 4.9), (2.2, 2.2, 1.1), k=.6)
    g.meat(body, 'Moss', (-1, -11, -2), (13, 10, 17), .42, 950); g.tint(n0, lambda c, n, o: 'MossL' if n[2] > .82 and c[2] < 12 else 'MossD' if n[2] < -.4 or c[1] > 5.5 else 'Moss')
    n1 = len(g.t); g.meat(lambda b: b.ball('Jaw', (0, -4.0, 7.2), (6.7, 5.0, 2.5)).slab((0, -4, 7.9), (0, 0, 1), .3), 'MossL', (-1, -11, 3), (8, 3, 11), .36, 220); g.tint(n1, lambda c, n, o: 'RedD' if n[2] > .6 else 'Stem')
    n1 = len(g.t); g.meat(lambda b: b.ball('Throat', (0, -4.4, 4.6), (4.6, 3.9, 3.5)), 'Spot', (-1, -10, 0), (6, 1, 9), .36, 130, soft=1); g.tint(n1, lambda c, n, o: 'Stem' if n[2] < -.2 else 'Spot')
    g.eye((4.7, -4.6, 13.0), 2.35, 20, 0, 'Spot', 'Gold', 'Dark', 'MossD', None, wide=.74)
    for s in (1, -1): g.stone((s * 1.3, -8.3, 10.4), (.4, .4, .35), 'Dark', 4, 8, flat=-9, bone='Head')
    for x, y, z, r in ((6.6, -4.6, 9.8, 1.0), (7.4, -1.0, 9.6, 1.2), (8.0, 2.4, 6.6, 1.3), (5.8, 5.4, 8.4, 1.2)): [g.stone((s * x, y, z), (r, r, r * .8), 'MossL', 6, 9, flat=-9, bone='Head' if z > 9 else 'Hips') for s in (1, -1)]
    # шляпка на макушке
    g.puff((0, .4, 12.4), (6.6, 5.8, 5.6), ['RedL', 'Red', 'Red'], 9, rot=(-8, 0, 0), low=-.12, n=3, bone='Hat', wob=.05); g.puff((0, .4, 12.7), (5.8, 5.0, -1.4), ['Stem2'], 9, low=0, n=1, bone='Hat')
    for x, y, z, r in ((0, -4.1, 15.4, 1.5), (3.6, -1.0, 16.2, 1.3), (-3.4, -.6, 16.4, 1.2), (.4, 1.4, 18.0, 1.3), (-5.0, -3.0, 14.0, .9), (5.4, 2.4, 14.2, 1.0)): g.stone((x, y, z), (r, r, r * .7), 'Spot', 7, 10, flat=-9, bone='Hat')
    g.face(n0, (-3.8, 3.4, 26.4), bones=(('Hips', 'Body', (0, 1, 0)), ('Head', 'Hips', (0, 2.4, 8)), ('Jaw', 'Head', (0, .6, 7.6)), ('Throat', 'Hips', (0, -3, 4.6)), ('ArmL', 'Hips', (6.0, -3.0, 6.0)), ('Hat', 'Head', (0, .4, 12.6))))
    # створки: переплетённые корни с огоньками
    n0 = len(g.t); W = WIDE; rnd = np.random.default_rng(3); t3 = e['tone']
    for i in range(7):
        x = 2.4 + i * (W - 4.6) / 6; h = 20.4 + 2.2 * math.sin(math.pi * (i + .4) / 7); s = 1 if i % 2 else -1; pts = [(x, 0, 0), (x + 1.2 * s, .8 * s, h * .3), (x - 1.1 * s, -.8 * s, h * .64), (x + .3 * s, 0, h)]
        e['rope'](g, pts, [2.3, 2.15, 1.95, 1.5], t3(*(('Root', 'RootL', 'RootD') if i % 2 else ('Wood', 'Stem3', 'RootD'))), 5, 6, ends=(False, True))
    for z, a in ((5.6, .9), (15.4, -.9)): e['rope'](g, [(.6, 2.0, z - a), (10, -2.1, z + a), (20, 2.1, z - a), (W - .4, 0, z)], [1.35, 1.35, 1.35, 1.35], t3('RootD', 'Root', 'RootD'), 9, 5, ends=(True, True)); e['rope'](g, [(.6, -2.0, z + a), (10, 2.1, z - a), (20, -2.1, z + a), (W - .4, 0, z)], [1.35, 1.35, 1.35, 1.35], t3('Moss', 'MossL', 'MossD'), 9, 5, ends=(True, True))
    for i, (x, z, r) in enumerate(((5.0, 10.6, 1.35), (13.4, 9.6, 1.6), (21.8, 11.4, 1.35), (27.4, 9.4, 1.1))): [g.ball((x, s * 2.3, z), r, ('Glow', 'GlowPink')[i % 2]) for s in (1, -1)]
    for i, (x, k) in enumerate(((4.4, 'Pink'), (11.4, 'Blue'), (19.6, 'Vio'), (27.4, 'Pink'))): z = 19.6 + 2.0 * math.sin(math.pi * x / W); g.puff((x, 0, z), (3.9, 3.1, 2.9), [k + 'L' if i % 2 else k], 8, low=-.15, n=2, wob=.05, seed=i); g.puff((x, 0, z + .1), (3.4, 2.7, -1.0), ['Gill'], 8, low=0, n=1); [g.stone((x + dx, dy, z + 2.1), (.75, .7, .5), 'Spot', 3, 9, flat=-9) for dx, dy in ((-1.2, -1.2), (1.3, 1.0), (.1, .1))]
    g.leaf(n0)

# ================= космос: лунный заяц =================
def space(g):
    e = g.env; I = 0
    for i, x in enumerate((-21, -11, 0, 11, 21)): g.bone(f'Star{i + 1}', 'Body', (x, 0, 33)); g.bind(lambda c, q, k, x=x: abs(c[0] - x) < 3.2 and c[2] < 33 and c[2] > 23 and abs(c[1]) < 2 and (k == 'GlowWarm' or k == 'MoonL' and q == 'hard' and abs(c[0] - x) < .4), f'Star{i + 1}')
    g.bone('Moon', 'Body', (38.6, 0, 40.6)); g.bind(lambda c, q, k: c[0] > 32 and c[2] > 34 and k in ('Coral', 'Peach', 'Plum', 'Glow') and np.linalg.norm(c - A(38.6, 0, 40.6)) < 7 and q != 'moon', 'Moon')
    g.drop(lambda c, q, k: abs(c[0]) < 4.8 and c[1] > 5.5 and 34 < c[2] < 44.5 and q != 'moon')
    n0 = len(g.t); N = 12; ring = lambda r, y: [A(r * math.cos(TAU * j / N), y, r * math.sin(TAU * j / N)) for j in range(N)]      # большой кратер-норка
    G = [ring(6.9, 2.4), ring(6.5, .1), ring(5.6, -.7), ring(4.9, .3), ring(4.6, 3.6)]; g.loft(G, ['Moon', 'MoonL', 'MoonL', 'MoonD'], [{'Body': 1.0}] * 5, 'hole', mirror=False); del g.t[-N:]; g.t[-N:] = g.t[-N:]; g.lathe([(4.7, 0), (0, .01)], ['MoonS'], (0, 3.4, 0), (90, 0, 0), 12)
    def body(b):
        b.ball('Chest', (0, -.6, -3.6), (3.8, 3.4, 3.4), k=1.4).ball('Head', (0, -5.0, 1.8), (4.9, 4.5, 4.3), k=1.4).ball('Head', (2.4, -7.6, -.2), (2.6, 2.3, 2.0), k=1).ball('Head', (0, -8.9, .1), (1.9, 1.6, 1.5), k=.8)
        b.limb('ArmL', (3.2, -2.0, -3.4), (5.0, -5.6, -4.6), 1.5, 1.5, k=.6).ball('ArmL', (5.0, -6.9, -4.8), (1.7, 1.7, 1.4), k=.5)
    n1 = len(g.t); g.meat(body, 'Hull', (-1, -13, -9), (9, 4, 8), .3, 800); g.tint(n1, lambda c, n, o: 'Hull2' if n[2] < -.45 or c[1] > -1.4 and c[2] > 0 else 'Bone' if c[1] < -8.4 and c[2] < 1.4 else 'Hull')
    n1 = len(g.t); g.meat(lambda b: b.ball('Jaw', (0, -7.6, -1.5), (1.7, 2.0, 1.3)).slab((0, -7, -1.2), (0, 0, 1), .2), 'Hull', (-1, -11, -4), (3, -4, 1), .2, 80); g.tint(n1, lambda c, n, o: 'PinkD' if n[2] > .6 else 'Hull2')
    g.stone((0, -10.6, .9), (.85, .6, .6), 'Pink', 5, 9, flat=-9, bone='Head')
    for s in (1, -1): g.box((s * .42, -9.9, -1.1), (.75, .5, 1.3), 'White' if 'White' in g.colors else 'Bone', bevel=.1, bone='Head')
    g.eye((2.75, -7.9, 3.1), 1.75, 30, 0, 'Bone', 'Cry', 'Navy', 'Hull2', 'RockD', (0, -.55, 1.3), 1.0, wide=.8)
    n1 = len(g.t); ear = [('EarL1', 0), ('EarL2', .52)]; g.lock([(2.0, -3.8, 5.0), (2.6, -2.2, 11.0), (5.6, -3.2, 17.6)], 1.9, .85, (0, -1, .1), ['Hull'], ear, 'ear', n=6, w0=.62, peak=.5, mirror=False); g.lock([(2.1, -4.5, 5.8), (2.7, -2.9, 11.0), (5.3, -3.9, 16.2)], 1.15, .5, (0, -1, .1), ['Pink'], ear, 'ear', n=6, w0=.62, peak=.5, mirror=False); g.flip(n1)
    c = [(math.cos(a), math.sin(a)) for a in np.linspace(-2.2, 2.2, 7)]; [g.badge('GlowWarm', [[(p[0] * 1.2, p[1] * 1.2), (q[0] * 1.2, q[1] * 1.2), (q[0] * .85 + .35, q[1] * .85), (p[0] * .85 + .35, p[1] * .85)]], (-.3, -8.4, 5.2), (0, -.8, .6), thick=.5, bone='Head', group='gem') for p, q in zip(c, c[1:])]      # месяц на лбу
    g.face(n0, (0, 8.4, 39.2), bones=(('Chest', 'Body', (0, 2, -4)), ('Head', 'Chest', (0, -2.4, 0)), ('Jaw', 'Head', (0, -5.9, -1.0)), ('EarL1', 'Head', (2.0, -3.8, 5.0)), ('EarL2', 'EarL1', (2.9, -2.7, 11.2)), ('ArmL', 'Chest', (3.2, -2.0, -3.4))))
    # створки: обшивка корабля с круглыми окнами
    n0 = len(g.t); W = WIDE; g.box((W / 2, 0, 10.9), (W - .6, 1.9, 21.2), 'Navy', bevel=0)
    for y in (1.25, -1.25):
        s = 1 if y > 0 else -1
        for x0, x1 in ((.3, 9.9), (10.5, 20.5), (21.1, W - .2)):
            for z0, z1 in ((.4, 6.4), (7.0, 15.4), (16.0, 21.8)): mid = z0 == 7.0; g.box(((x0 + x1) / 2, y, (z0 + z1) / 2), (x1 - x0, .9, z1 - z0), 'Hull2' if mid else 'Hull', bevel=.28)
        for x, r, k in ((5.1, 3.3, 'Glow'), (15.5, 2.7, 'GlowPink'), (26.1, 3.3, 'Glow')): g.cyl((x, y + .2 * s, 11.2), (x, y + 1.25 * s, 11.2), r, r * .92, 'Gold', 10, .2); g.cyl((x, y + 1.0 * s, 11.2), (x, y + 1.5 * s, 11.2), r * .7, r * .62, k, 10)
        for x in (1.5, 8.7, 11.7, 19.3, 22.3, 29.9):
            for z in (1.7, 20.4): g.cyl((x, y + .3 * s, z), (x, y + .8 * s, z), .55, .4, 'GoldD', 5)
        for x, z in ((15.5, 3.4), (5.1, 18.9), (26.1, 18.9)): e['star'](g, (x, y + .65 * s, z), 1.7, .5, 'Gold')
    for i in range(3): x = (5.1, 15.5, 26.1)[i]; g.box((x, 0, 22.4), (8.2, 3.4, 1.7), 'Steel', bevel=.4, taper=(.86, .8))
    g.leaf(n0)

HOSTS = dict(pine=pine, crystal=crystal, desert=desert, candy=candy, lava=lava, shroom=shroom, space=space)

def host(world):
    g = Gate(world, PATCH.get(world, ())); HOSTS[world](g); print('ЦВЕТОВ', len({t[0] for t in g.t}), 'КОСТЕЙ', len(g.bones)); show(g); return g

T_ = "tone('terra', A(-n[1], n[0], n[2]), 1)"
PATCH = {      # правки арки, которые проще внести в исходник набора: куда смотрят лисы, где начинается голова титана, пояс вокруг месяца закрывал бы зайца
    'desert': ((T_, "tone('terra', A(-.94 * n[0] + .34 * n[1], -.34 * n[0] - .94 * n[1], n[2]), 1)"), ('(0, 0, 90), (38.6, 0, 14)', f'(0, 0, {YAW}), (38.6, 1.6, 14)')),
    'lava': (('h0 = len(m.t)\n', 'h0 = m.h0 = len(m.t)\n'),), 'space': (('    belt(m, (0, 0, 39.6)', '    0 and belt(m, (0, 0, 39.6)'),)}
def show(g):
    """В export.py уходит в игру, иначе снимок со стороны игрока. Поза для проверки костей: {"Head": [x, y, z]} в градусах, оси хозяина."""
    used = {b for t in g.t for w in t[2] for b in w}
    while empty := [b for b in g.bones if b != 'Body' and b not in used and all(q[0] != b for q in g.bones.values())]: [g.bones.pop(b) for b in empty]      # кость без единой вершины Roblox выбрасывает
    if getattr(lib, 'kit_export', None): return lib.shots(g)
    out = os.environ.get('OUT', 'out/sculpt'); os.makedirs(out, exist_ok=True); pose = json.loads(sys.argv[1]) if len(sys.argv) > 1 else {}
    if pose: bend(g, pose)
    rig, obs = g.objects(); print('TRIS', g.id, g.tris, sum(g.tris)); P = np.concatenate([t[1] for t in g.t]); print('SIZE', (P.max(0) - P.min(0)).round(1), 'FLOOR', P[:, 2].min().round(2))
    for i, (a, e, near) in enumerate(json.loads(os.environ.get('VIEWS', '[[180,6,null],[158,8,[[0,8,34],15]]]'))): lib.render(f'{out}/{g.id}_{i}.png', a, e, (900, 640), objs=[o for o in obs if o.type == 'MESH'], near=near)

def bend(g, pose):
    F = rotm(0, 0, 180); M = {}
    def world(n):
        if n in M: return M[n]
        p, a, _ = g.bones[n]; q = pose.get(n, (0, 0, 0)); R = rotm(*q[:3]); R = F @ R @ F.T if not n.startswith('Door') else R; s = A(*q[3:]) if len(q) > 3 else 0; L = (R, a - R @ a + s)
        if p: B = world(p); L = (B[0] @ L[0], B[0] @ L[1] + B[1])
        M[n] = L; return L
    for t in g.t: t[1] = np.array([sum(w * (world(b)[0] @ p + world(b)[1]) for b, w in ws.items()) for p, ws in zip(t[1], t[2])])
