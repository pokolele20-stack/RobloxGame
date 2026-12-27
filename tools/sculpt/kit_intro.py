"""Начало игры: логово йети изнутри, вход без тёмного горла, сосульки, шапка и ком снега.
Логово: нуль на пороге, вход в -Y, глубина в +Y. Стенки видны только изнутри, снаружи их нет: камера влетает через вход и не встречает преград.
Мысль места: снизу синяя ночь, сверху солнце сквозь тонкий лёд, посередине тёплая берлога с натасканным добром."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
src = (pathlib.Path(__file__).resolve().parent / 'kit_camp.py').read_text().rsplit('K.done()', 1)[0]
camp = {'__file__': str(pathlib.Path(__file__).resolve().parent / 'kit_camp.py'), '__name__': 'camp'}
exec(compile(src, 'kit_camp.py', 'exec'), camp)
from props import *
face, cone, icicles, drift, tube, Rt = (camp[k] for k in ('face', 'cone', 'icicles', 'drift', 'tube', 'Rt'))
K = Kit('intro', {**camp['K'].colors, 'Belt': '#BFEFFF', 'Rope': '#FFE9B4', 'Iron': '#1F2A6B', 'Gold2': '#3A78D8'})
make = K.make
K.make = lambda name, f, nodes: make(name, f, nodes) if name in ('den', 'intro_hat') else camp['ready'](name, f, nodes)     # изнутри наружу лучи не выходят: логово отсев стёр бы целиком

@K.prop
def den_face(m):
    """Та же пещера снаружи, только насквозь: ни горла, ни друз внутри."""
    camp['cave'](m); cut = lambda t: (lambda c: abs(c[0]) < 17.2 and c[1] > -1.6 and c[2] < 30.4)(t[1].mean(0)); m.t = [t for t in m.t if not cut(t)]

RING = ((-1.5, 17.6, 30.6), (4, 23, 33.5), (13, 32, 38), (27, 37, 43), (44, 37, 43), (59, 31, 36), (70, 20, 24), (76, 8, 10))
N = 26
def arch(y, w, h, i, rnd, jit):
    sg = lambda v, p: math.copysign(abs(v) ** p, v); a = math.pi * (1 - i / N); e = 0 if i in (0, N) else jit
    return A(w * sg(math.cos(a), .74) + rnd.uniform(-e, e), y + rnd.uniform(-e, e) * .8, max(-.4, h * max(0, math.sin(a)) ** .74 + rnd.uniform(-e, e)))
@K.prop
def den(m):
    """Стены и пол изнутри. Свод над берлогой тонкий: там лёд светится."""
    rnd = np.random.default_rng(7); G = [[arch(y, w, h, i, rnd, 0 if k == 0 else 1.7) for i in range(N + 1)] for k, (y, w, h) in enumerate(RING)]; G.append([A(0, 78, 4)] * (N + 1))
    def col(c, n):
        sun = math.hypot((c[0] - 9) / 13, (c[1] - 34) / 15) if c[2] > 24 else 9
        if sun < .62: return 'Belt'
        if sun < 1.0: return 'GlowIce'
        z = c[2] / 40 + .13 * math.sin(c[0] * .9 + c[1] * .55) - max(0, c[1] - 52) * .008
        return ('Iron', 'Ice3', 'Gold2', 'Ice2', 'Ice')[int(min(4, max(0, z * 5.2)))]
    for k in range(len(G) - 1):
        for i in range(N):
            a, b, c, d = G[k][i], G[k][i + 1], G[k + 1][i + 1], G[k + 1][i]; mid = A(0, (a[1] + c[1]) / 2, 12)
            for t in (((a, b, c), (a, c, d)) if (i + k) % 2 else ((a, b, d), (b, c, d))):
                n = np.cross(t[1] - t[0], t[2] - t[0]); q = sum(t) / 3
                if np.linalg.norm(n) > 1e-5: face(m, col(q, unit(n)), list(t), mid - q, 'rockface')
    # пол: у входа снег, дальше голый лёд, посередине вылежанная яма
    nx, F = 12, []
    for y, w, _ in RING + ((78, 1, 0),): F.append([A(w * 1.04 * (2 * i / nx - 1), y, .05 + (0 if 0 < i < nx else .5)) + (A(rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0) if 0 < i < nx and y > 0 else 0) for i in range(nx + 1)])
    for k in range(len(F) - 1):
        for i in range(nx):
            a, b, c, d = F[k][i], F[k][i + 1], F[k + 1][i + 1], F[k + 1][i]
            for t in ((a, b, c), (a, c, d)):
                q = sum(t) / 3; face(m, 'Snow' if q[1] < 5 + 3 * math.sin(q[0] * .5) else ('Snow2' if q[1] < 13 + 3 * math.sin(q[0] * .4) else ('Ice' if (int(q[0] + 40) // 5 + k) % 3 else 'Snow2')), list(t), A(0, 0, 1), 'floor')
    # ледяные колонны и друзы у стен: глубина и рамка кадра
    for x, y, r, h in ((-26, 17, 3.0, 30), (29, 23, 3.3, 29.5), (-31, 42, 3.8, 29), (24, 58, 3.5, 27.5)):
        P = [(x + math.sin(z * .4 + x) * .7, y, z) for z in np.linspace(-.5, h, 7)]; tube(m, P, [r * (1.5 - 1.6 * (i / 6) * (1 - i / 6) * 1.9 + (.25 if i == 6 else 0)) for i in range(7)], lambda i, j: ('Ice3', 'Gold2', 'Ice2', 'Ice2', 'Ice', 'Ice')[i] if j % 3 else ('Gold2', 'Ice2', 'Ice', 'Ice', 'GlowIce', 'GlowIce')[i], 7, None, group='ice')
    for x, y, l, w, d, c in ((-23, 10, 8, 2, (.25, .1, 1), 'Ice'), (-20, 7, 4.5, 1.4, (.5, -.1, 1), 'GlowIce'), (25, 14, 9, 2.1, (-.2, .1, 1), 'Ice2'), (28, 11, 5, 1.4, (-.5, -.2, 1), 'GlowIce'), (-34, 30, 9, 2.4, (.35, 0, 1), 'Ice'), (34, 38, 11, 2.6, (-.3, .1, 1), 'Ice'), (32, 47, 6.5, 1.8, (-.55, 0, 1), 'GlowIce'), (-24, 60, 10, 2.4, (.3, -.2, 1), 'Ice2'), (-15, 67, 7, 1.9, (.2, -.4, 1), 'GlowIce'), (12, 69, 9, 2.2, (-.1, -.4, 1), 'Ice2')): m.crystal((x, y, -.4), d, l, w, [c, 'Snow'], 'Body', sides=6, neck=.4, mirror=False)
    for x, y, a, b, c, q in ((-21, 19, 6, 5, 2.2, 1), (22, 31, 6, 5, 2.4, 2), (-29, 52, 7, 6, 3, 3), (15, 62, 8, 5, 2.6, 4), (-13, 5, 5, 4, 1.6, 5), (15, 6, 5, 3.5, 1.5, 6)): drift(m, (x, y, 0), (a, b, c), q)
    # мелкие сосульки, которые не дрожат: бахрома по поясам
    for k, (y, w, h, n) in enumerate(((8, 26, 35, 7), (20, 34, 40.5, 8), (52, 33, 39, 8))):
        for i in range(n): a = math.pi * (.2 + .6 * (i + .5) / n); x = w * .93 * math.cos(a); z = h * math.sin(a) ** .74; cone(m, (x, y + rnd.uniform(-2, 2), z), (x, y, z - rnd.uniform(3, 7)), rnd.uniform(.6, 1.0), ('GlowIce', 'Ice', 'Snow2')[i % 3], 4)
    for t in m.t: t[1] = np.maximum(t[1], (-99, -99, -.5))

@K.prop
def den_spike(m):
    """Гроздь сосулек на своде: нуль у корня, висит вниз. Дрожит от храпа и падает."""
    for x, y, l, r, c in ((0, 0, 9, 1.25, 'Ice'), (1.5, .5, 5.5, .85, 'GlowIce'), (-1.3, -.4, 6.5, .9, 'Snow2'), (.2, -1.3, 3.6, .65, 'GlowIce')):
        S = [(0, 1), (.35, .8), (.7, .42), (1, 0)]; m.lathe([(r * k, l * (1 - u)) for u, k in S[::-1]], [c, c, 'Snow'], (x, y, 9 - l), sides=6, wob=.1, seed=int(l * 7))

@K.prop
def den_rock(m):
    """Обломок стены: скала снаружи, лёд внутри, сверху снег."""
    m.stone((0, 0, 2.4), (3.2, 2.5, 2.4), lambda c, n: 'Ice' if n[1] > .3 else ('Rock' if int(c[0] * 3 + c[2]) % 2 else 'Rock2'), 4, 20, flat=-9, top='Snow', topn=.7)

@K.prop
def intro_hat(m):
    """Вязаная шапка: отворот в рубчик, купол, помпон. Нуль у края, голова шириной 1,2."""
    n = 12; m.lathe([(.66, .0), (.76, .06), (.78, .3), (.72, .38)], ['Red2', 'Red', 'Red2'], sides=n); m.lathe([(.68, .34), (.7, .58), (.6, .92), (.36, 1.18), (.0, 1.26)], ['Red', 'Snow', 'Red', 'Red'], sides=n)
    for j in range(n): a = 2 * math.pi * (j + .5) / n; m.box((.765 * math.cos(a), .765 * math.sin(a), .18), (.12, .1, .3), 'Red', rot=(0, 0, math.degrees(a) + 90), bevel=.03)
    m.stone((0, 0, 1.38), (.3, .3, .28), 'Snow', 3, 22, flat=-9)

@K.prop
def clod_a(m):
    """Ком снега: рваный, с голубой изнанкой. Их сотни висит вокруг стоп-кадра."""
    m.stone((0, 0, .5), (.55, .46, .5), lambda c, n: 'Snow2' if n[2] < -.1 else 'Snow', 3, 12, flat=-9)
@K.prop
def clod_b(m):
    m.stone((0, 0, .34), (.62, .3, .34), lambda c, n: 'Snow2' if n[2] < .1 else 'Snow', 9, 9, flat=-9, rot=(20, 0, 0))

K.done()
