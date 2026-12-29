"""Препятствия мира 1 «снег» и снежок для броска уже есть (snowball).
ob_snowball ком, скатанный с горы: слои наката спиралью, внутрь закатались ёлка, лыжа, ведро и шарф; ob_ice тонкий лёд на одну полосу в снежной кромке, подо льдом рыба; ob_ice_crack тот же лёд на осколках, каждый на своём узле;
ob_ice_bits толстые куски для разлёта; ob_snow_beam ледяное бревно на двух снежных столбах, сосульки до 7,5 и красные флажки: пригнись."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from ob_kit import *
W = world('snow'); K = W.K

BALL = 7.0
@K.prop(nodes={'Roll': (0, 0, BALL)})
def ob_snowball(m):
    # лента снега намотана вокруг оси Y: каждый виток начинается порожком, на торцах видна спираль
    N, S, C = 7, 18, A(0, 0, BALL)
    def pt(t, a, lip): th = math.pi * min(1, max(0, t)); r = BALL * (1 + lip * math.sin(th) ** .5 + .016 * math.sin(3 * a) + .014 * math.sin(2 * a + 9 * t)); return C + A(math.sin(th) * math.cos(a), -math.cos(th), math.sin(th) * math.sin(a)) * r      # t от торца -Y до торца +Y
    step = 1 / (N * S); k = 1 / N
    for q in range(-S, N * S // 2 + 1):
        for u0, u1, l0, l1, col in ((0, .1, -.05, .045, 'SnowD'), (.1, .5, .045, .035, 'Snow'), (.5, 1, .035, -.05, 'Snow')):      # порожек в тени, дальше чистый снег
            f = lambda u, l, i: pt((q + i) * step + u * k, TAU * (q + i) / S, l); a, b, c, d = f(u0, l0, 0), f(u0, l0, 1), f(u1, l1, 1), f(u1, l1, 0)
            for P in ((a, c, b), (a, d, c)):
                if np.linalg.norm(np.cross(P[1] - P[0], P[2] - P[0])) > 1e-4: m.t.append([col, np.array(P), [{'Body': 1.0}] * 3, 'round'])
    for t in list(m.t): m.t.append([t[0], (t[1] * A(1, -1, 1))[[0, 2, 1]], t[2], t[3]])      # вторая половина зеркалом: порожки видны и каюру, и пассажиру
    on = lambda th, ph, r=BALL: C + A(math.cos(ph) * math.cos(th), math.sin(ph), math.cos(ph) * math.sin(th)) * r      # th вокруг оси качения, ph к торцу +Y
    def stick(n0, th, ph, spin=0, r=BALL):       # деталь, слепленная стоймя, встаёт на поверхность кома
        p = on(th, ph, r); d = unit(p - C); m.turn(n0, (0, 0, spin)); m.turn(n0, (0, math.degrees(math.acos(d[2])), math.degrees(math.atan2(d[1], d[0]))), tuple(p))
    n0 = len(m.t); W.minifir(m, (0, 0, -.6), 6.6, 2.7, 3, 5, .4); m.lathe([(.5, -1), (.42, 1.4)], ['Bark'], sides=5); stick(n0, 2.25, .42)
    n0 = len(m.t); m.lathe([(1.25, 0), (1.55, 2.3), (1.75, 2.35), (1.75, 2.7), (1.35, 2.7), (1.1, .6), (0, .55)], ['Gold', 'Red2', 'Red2', 'Red2', 'Coal', 'Coal'], sides=9, group='round'); m.pipe([(1.6, 0, 2.5), (1.4, 0, 5.0), (-1.4, 0, 5.0), (-1.6, 0, 2.5)], lambda s: .2, ['Coal'], 'Body', 'hard', n=6, sides=5, tip=False); m.puff((0, 0, 1.6), (1.35, 1.35, .8), ['Snow'], 8, low=0, n=2); m.turn(n0, (24, 14, 0)); stick(n0, .95, .6, 40, BALL * .93)
    n0 = len(m.t)      # лыжа с загнутым носом
    for a, b in (((0, 0, -2), (0, 0, 4.6)), ((0, 0, 4.4), (0, -.5, 6.0)), ((0, -.42, 5.8), (0, -1.6, 6.9))): m.beam(a, b, 1.3, .42, 'Red', up=(0, 1, 0), bevel=.1)
    m.beam((0, .02, 1.2), (0, .02, 2.2), 1.4, .56, 'Gold', up=(0, 1, 0), bevel=0); stick(n0, 4.3, .35, 200)
    for (a0, a1, ph) in ((2.95, 5.6, -.05),):     # шарф: полосами по окружности, конец хлопает
        n = 9
        for i in range(n):
            q = [[on(a, ph + v, BALL * r) for v, r in ((-.17, 1.0), (-.15, 1.09), (.15, 1.09), (.17, 1.0))] for a in (a0 + (a1 - a0) * i / n, a0 + (a1 - a0) * (i + 1) / n)]; V = [*q[0], *q[1]]; m.faces(V, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (0, 1, 2, 3), (4, 5, 6, 7)], ('Red', 'Snow')[i % 2])
    n0 = len(m.t); m.box((0, 0, 1.0), (2.2, .6, 2.2), 'Red', (0, 0, 0), .1); m.box((.1, .1, 2.7), (2.2, .6, 1.5), 'Snow', (0, 6, 0), .1); m.box((.3, .2, 4.0), (2.2, .6, 1.4), 'Red', (0, 10, 0), .1); m.turn(n0, (52, 0, 0)); stick(n0, 5.62, -.05, 90, BALL * 1.0)
    for th, ph, l in ((.2, -.5, 3.2), (3.4, .75, 2.6), (1.6, -.7, 2.8)):     # ветки
        p = on(th, ph); d = unit(p - C); m.pipe([p - d * .6, p + d * l * .5 + A(.2, 0, .2), p + d * l + A(0, .5, .5)], W.steps([.36, .26, .16]), ['Bark'], 'Body', 'hard', n=3, sides=5); m.pipe([p + d * l * .45, p + d * l * .75 + A(.6, .6, -.3)], W.steps([.2, .12]), ['Bark'], 'Body', 'hard', n=1, sides=4)
    for th, ph, r in ((5.0, .75, 1.5), (.55, -.95, 1.3), (3.9, -.55, 1.7), (2.6, -.95, 1.2), (1.45, 1.1, 1.0)): orb(m, on(th, ph, BALL * .97), r, 'Snow', 2, lambda v: 1 + .06 * math.sin(9 * v[0] + 5 * v[1]))      # налипшие комья
    m.on(0, 'Roll')

# ---------- тонкий лёд ----------
ICE = ragged(17.4, 20.6, 24, .03, 5, 9.0)
SEED = [(-1.2, 1.0), (3.6, 3.4), (-5.0, 4.6), (.6, 7.4), (5.6, 8.2), (-5.8, -.6), (4.6, -2.2), (-2.6, -4.6), (2.2, -6.6), (6.2, -7.6), (-6.0, -7.8), (-3.6, 8.8)]
def rim(m):
    """Снежная кромка, одна у целого и треснувшего льда: лёд меняется без скачка."""
    r = np.random.default_rng(3); n = len(ICE); h = [.45 + .22 * r.uniform(-1, 1) for _ in ICE]; w = [r.uniform(.3, 1.0) for _ in ICE]
    G = [[A(x * k(i), y * k(i), z * (h[i] if z > .3 else 1)) for i, (x, y) in enumerate(ICE)] for k, z in ((lambda i: 1.0, 0), (lambda i: .985, .7), (lambda i: .96 - .05 * w[i], 1.0), (lambda i: .93 - .1 * w[i], .75), (lambda i: .9 - .11 * w[i], .2))]
    m.net([list(reversed(g)) for g in G], ['SnowB', 'Snow', 'Snow', 'Snow'], 'round', loop=True)
    for i, r_, q in ((1, 1.0, .5), (8, .7, .4), (15, 1.15, .35), (20, .8, .5)): x, y = ICE[i]; m.puff((x * .93, y * .94, 0), (r_ * 2.0, r_ * 1.6, r_), ['Snow'], 8, low=.0, n=2, wob=.12, seed=i)
IN = [(x * .86, y * .86) for x, y in ICE]

@K.prop
def ob_ice(m):
    m.lit = lambda v: .56; rim(m); S = SEED; col = ('Pale', 'Ice', 'Ice', 'Pale', 'Ice', 'Ice', 'Pale', 'Ice', 'Ice', 'Pale', 'Ice', 'Ice')
    for q, c in zip(cells(IN, S), col): m.t += [[c, np.array([A(*np.mean(q, 0), .36), A(*a, .3), A(*b, .3)]), [{'Body': 1.0}] * 3, 'ice'] for a, b in ((q[i], q[(i + 1) % len(q)]) for i in range(len(q)))]
    for t in m.t:       # все ячейки против часовой
        if t[3] == 'ice' and np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])[2] < 0: t[1] = t[1][[0, 2, 1]]
    up = lambda P, c, z=.4: flat(m, P, c, z)
    def place(P, x, y, a, k=1): c, s = math.cos(a) * k, math.sin(a) * k; return [(x + p * c - q * s, y + p * s + q * c) for p, q in P]
    for x, y, a, k in ((-2.4, 2.6, .9, 1.0), (3.4, -4.0, -2.3, .72)):      # рыбы подо льдом
        up(place([(2.6, 0), (1.6, .95), (0, 1.15), (-1.6, .5), (-1.6, -.5), (0, -1.15), (1.6, -.95)], x, y, a, k), 'IceD'); up(place([(-1.4, 0), (-3.0, 1.2), (-2.5, 0), (-3.0, -1.2)], x, y, a, k), 'IceD'); up(place([(1.75, .25), (1.45, .5), (1.2, .25), (1.45, 0)], x, y, a, k), 'Snow', .43)
    for x, y, a, l in ((-4.4, -3.4, .5, 4.2), (-3.4, -4.3, .5, 2.4), (4.4, 5.6, .5, 3.8), (5.2, 4.6, .5, 1.9), (-1.0, 7.0, .5, 2.6)): up(place([(-l / 2, 0), (0, -.17), (l / 2, 0), (0, .17)], x, y, a), 'Snow')      # блики
    for x, y, r in ((.6, -1.4, .45), (1.4, -.7, .28), (.2, -.3, .22), (-5.4, 6.2, .4), (-4.8, 6.9, .24), (5.6, -6.6, .36), (-4.6, -7.2, .42)): up([(x + r * math.cos(TAU * i / 7), y + r * math.sin(TAU * i / 7)) for i in range(7)], 'Snow')       # пузыри

def shards(gap): return [q for q in cells(IN, SEED, gap)]
def ob_ice_crack(m):
    m.lit = lambda v: .52; rim(m); n = len(IN); q = [(x * (.66 + .1 * (i % 2)), y * (.66 + .1 * (i % 2))) for i, (x, y) in enumerate(IN)]     # вода: у кромки светлее, посередине глубоко
    for i in range(n): j = (i + 1) % n; m.t += [[c, np.array([A(*p, .16) for p in P]), [{'Body': 1.0}] * 3, 'water'] for c, P in (('IceD', ((0, 0), q[i], q[j])), ('Ice2', (q[i], IN[i], IN[j])), ('Ice2', (q[i], IN[j], q[j])))]
    r = np.random.default_rng(8)
    for i, q in enumerate(shards(.5)):
        n0 = len(m.t); plate(m, q, .1, .62, ('Pale', 'Ice', 'Pale', 'Ice')[i % 4], 'Ice2', 'Snow', .3, tuple(r.uniform(-.045, .045, 2))); m.on(n0, f'Bit{i + 1}')
K.prop(ob_ice_crack, {f'Bit{i + 1}': (*np.mean(q, 0), .35) for i, q in enumerate(shards(.5))})

BITS = {'Bit1': (0, 0, 1.6), 'Bit2': (8.0, .5, 1.3), 'Bit3': (-7.6, -.4, 1.2), 'Bit4': (3.6, 6.6, .9), 'Bit5': (-3.8, 6.0, .8)}
SHARD = ([(-3.4, -1.6), (.4, -3.0), (3.6, -1.0), (2.2, 2.6), (-1.6, 2.2)], [(-2.6, -2.2), (2.8, -2.0), (1.2, 2.8), (-1.0, 2.2)], [(-2.8, -1.0), (-.4, -2.4), (2.8, .2), (.2, 2.6)], [(-1.8, -1.2), (1.9, -.8), (.2, 1.8)], [(-1.5, -1.0), (.6, -1.6), (1.6, .6), (-.6, 1.5)])
@K.prop(nodes=BITS)
def ob_ice_bits(m):
    # толстые колотые куски: косой скол, снежная корка только сверху, на изломе полосы
    for i, ((n, at), q, h, rot) in enumerate(zip(BITS.items(), SHARD, (2.0, 1.8, 1.7, 1.3, 1.2), ((14, -10, 0), (-16, 8, 20), (10, 18, -30), (-12, -14, 0), (20, 0, 40)))):
        n0 = len(m.t); c = np.mean(q, 0); R = [[A(*(c + (np.array(p) - c) * k + sh), z) for p in q] for k, z, sh in ((.62, -h * .62, (.35, .2)), (.96, -h * .1, (.1, 0)), (1.0, h * .22, (0, 0)), (.98, h * .3, (0, 0)), (.8, h * .5, (0, 0)))]
        if area(q) < 0: R = [r[::-1] for r in R]
        m.loft(R, ['IceD', 'Ice2', 'Snow', 'Snow'], [{'Body': 1.0}] * 5, 'ice', mirror=False); W.recol(m, n0, lambda c, nn, o: 'Ice' if o == 'Ice2' and nn[0] > .25 else 'Pale' if o == 'Ice2' and nn[1] > .6 else 'Ice2' if o == 'IceD' and nn[0] > .2 and nn[2] > -.8 else o)
        m.turn(n0, rot, at); m.on(n0, n)

def limbo(m, s):
    """Снеговик держит край бревна на варежках: стоит за бровкой, лицом к игроку."""
    n0 = len(m.t); ball = lambda at, r, sd, q=3: orb(m, at, (r, r, r * .92), lambda v, n: 'SnowB' if n[2] < -.45 else 'Snow', q, lambda v: 1 + .03 * math.sin(6 * v[0] + sd) * math.cos(5 * v[1] + sd))
    ball((0, 0, 3.4), 4.3, 1); ball((0, 0, 8.6), 3.3, 2); ball((-.2, 0, 13.0), 2.6, 3, 2); m.puff((0, 0, -.2), (6.2, 5.6, 1.7), ['Snow'], 11, low=.1, wob=.08)
    m.pipe(lambda t: A(2.35 * math.cos(TAU * t), 2.35 * math.sin(TAU * t), 11.0 - .2 * math.sin(TAU * t)), lambda t: .72, ['Red'], 'Body', 'scarf', n=9, sides=4, tip=False)
    for i in range(3): m.box((.9 + .25 * i, 2.75 + .32 * i, 10.0 - 1.35 * i), (1.7, .6, 1.42), ('Red', 'Snow', 'Red')[i], (10, 0, 0), .08); m.box((-.9 - .25 * i, -2.75 - .32 * i, 10.0 - 1.35 * i), (1.7, .6, 1.42), ('Red', 'Snow', 'Red')[i], (-10, 0, 0), .08)
    n1 = len(m.t); m.lathe([(2.15, -.5), (2.5, .1), (2.15, .8)], ['Gold'], sides=10, group='round'); m.lathe([(2.05, .6), (2.0, 1.7), (1.4, 2.9), (.5, 3.5)], ['Red', 'Red2', 'Red'], sides=10, group='round'); m.ball((.2, 0, 3.9), 1.0, 'Gold'); m.turn(n1, (0, -14 * s, 0), (-.2, 0, 14.4))
    for sy in (1, -1):      # глаза, нос и пуговицы с обеих сторон: пассажир смотрит назад
        for x in (.95, -.95): m.stone((x - .2, sy * 2.25, 13.6), (.36, .3, .42), 'Coal', 3, 10, flat=-9, group='round')
        n1 = len(m.t); m.lathe([(.5, 0), (.36, 1.1), (0, 2.5)], ['Fish'], sides=7); m.turn(n1, (-90 * sy, 0, 0), (-.2, sy * 2.2, 12.8))
        for z, y in ((9.3, 3.2), (7.7, 3.2)): m.stone((0, sy * y, z), (.42, .32, .42), 'Coal', 3, 10, flat=-9, group='round')
    for y in (1.9, -1.9):       # руки к бревну
        a, b = A(-s * 2.2, y * .9, 9.0), A(-s * 5.6, y, 7.9); d = unit(b - a); m.pipe([a, (a + b) / 2 - A(0, 0, .8), b], lambda t: .42, ['Bark'], 'Body', 'hard', n=3, sides=5); m.cyl(b - d * .5, b + d * .5, 1.05, 1.1, 'Gold', 8, bevel=.15, group='round')
        m.stone(tuple(b + d * 1.4 + A(0, 0, -.1)), (1.6, 1.35, 1.15), 'Red', 4, 16, flat=-9, group='round'); m.stone(tuple(b + d * 1.5 + A(0, y * .42, .95)), (.75, .5, 1.0), 'Red2', 6, 14, flat=-9, group='round')
    m.turn(n0, (0, 0, 0), (s * 34.0, 0, 0))

@K.prop
def ob_snow_beam(m):
    # лимбо: два снеговика держат бревно изо льда, снег на нём подушками, спереди красные флажки
    H = lambda x: 9.5 - .35 * math.cos(x / 27 * math.pi / 2) ** 2; X = np.linspace(-32, 32, 11); r = np.random.default_rng(5); G = []
    for i, x in enumerate(X): k = 1 + .08 * r.uniform(-1, 1) - .25 * (i in (0, 10)); G.append([A(x + r.uniform(-.8, .8), 2.1 * k * math.cos(a), H(x) + 1.15 * k * math.sin(a)) for a in (TAU * (j + .5) / 6 for j in range(6))])
    n0 = len(m.t); m.loft(G, ['Ice2'], [{'Body': 1.0}] * len(G), 'ice', mirror=False); W.recol(m, n0, lambda c, n, o: 'Pale' if n[2] > .3 and abs(n[1]) > .2 else 'IceD' if n[2] < -.3 else 'Ice' if int(c[0] * .16 + 40) % 2 else 'Ice2')
    for a, b, h in ((-27, -17.5, 1.2), (-17.0, -8.6, .95), (-7.6, 4.6, 1.3), (4.4, 13.4, 1.0), (14.2, 27, 1.25)):      # снег подушками, между ними виден лёд
        q = np.linspace(0, 1, 7); f = lambda u: max(.3, math.sin(math.pi * u) ** .45)
        rows = [[A(a + (b - a) * u, y * (2.0 + .12 * math.sin(7 * u + a)) * f(u), min(11, H(a + (b - a) * u) + .35 + z * h * f(u) - (.35 + .3 * math.sin(9 * u + b) if abs(y) == 1 else 0))) for y, z in ((-1, 0), (-.98, .4), (-.6, .95), (0, 1.1), (.6, .95), (.98, .4), (1, 0))] for u in q]
        m.net(rows, lambda i, j, c, n: 'SnowB' if j in (0, 5) and n[2] < .3 else 'Snow', 'round')
        for e, o in ((rows[0], -1), (rows[-1], 1)): c = sum(e) / len(e); [W.tri(m, 'Snow', (c, e[i], e[i + 1]), (o, 0, 0), 'snow') for i in range(len(e) - 1)]
    for i in range(17):      # сосульки гребёнкой, ни одна не ниже 7,5
        x = -24.4 + 3.05 * i; z = H(x) - .7; l = min((1.0, 1.6, 1.2, 1.9, .8)[i % 5], z - 7.5); W.icicle(m, (x, (-.5, .5)[i % 2], z), l, .7, ('Pale', 'Ice')[i % 2], sides=4)
    for lane in (-18, 0, 18):       # флажки перекинуты через бревно: полосы видны и сверху, с камеры игры
        for i in (-1, 0, 1):
            x = lane + i * 4.6; w = 1.4; c = ('Red', 'Gold', 'Red')[i + 1]; top = 11.15 if i else 11.0; R = [(-2.45, 7.6, .1), (-2.55, 9.3, .92), (-2.1, 10.6, 1), (-.8, top, 1), (.8, top, 1), (2.1, 10.6, 1), (2.55, 9.3, .92), (2.45, 7.6, .1)]
            for dy, dz, cc, f in ((0, 0, c, 1), (-.16, -.16, 'Red2' if i else 'Fish', -1)):
                P = [[A(x + e * w * k, y + dy * np.sign(y), z) for e in (1, -1)] for y, z, k in R]; [m.net([r[::f] for r in q], cc, 'flag') for q in ((P,) if f > 0 else (P[:2], P[-2:]))]
    for s in (1, -1): limbo(m, s)
    floor(m)
@K.prop
def ob_ammo_ice(m):
    # кусок льда: скруглённый кубик, на боках снежинка, сверху снег с потёками
    m.lit = lambda v: .55 + .1 * v[2]; n0 = len(m.t); m.box((0, 0, .72), (1.36, 1.3, 1.36), 'Ice', bevel=.24, taper=(.94, .94))
    for t in m.t[n0:]: n = unit(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])); t[0] = 'Pale' if n[2] > .5 else 'Ice2' if n[2] < -.3 or n[0] > .8 else 'Ice' if max(abs(n[0]), abs(n[1])) > .9 else 'Snow'
    for f in (1, -1):
        for u in range(3): a = math.pi * u / 3 + .2; d = A(math.cos(a), 0, math.sin(a)); m.beam(tuple(A(0, f * .66, .72) - d * .36), tuple(A(0, f * .66, .72) + d * .36), .1, .1, 'Snow', bevel=0)
    m.puff((0, 0, 1.3), (.56, .52, .24), ['Snow'], 8, low=.1, n=2, wob=.1)
    for x, y, l in ((.5, .34, .7), (-.42, -.4, .5), (.3, -.45, .62), (-.45, .3, .55)): m.lock([(x, y, 1.34), (x * 1.3, y * 1.4, 1.34 - l * .5), (x * 1.26, y * 1.36, 1.34 - l)], .17, .12, (x, y, 0), ['Snow'], 'Body', 'drip', n=3, sides=5, w0=.9, peak=.7, mirror=False)
    m.turn(0, (0, 0, 24)); floor(m)
# ---------- вал, который оставляет морж, проехав дорогу на пузе ----------
N8, WIDE8 = 8, 58.0
@K.prop(nodes={f'Bit{i + 1}': (-WIDE8 / 2 + WIDE8 / N8 * (i + .5), 0, 0) for i in range(N8)})
def ob_snow_bank(m):
    # восемь кусков подряд, гребень загнут к саням; каждый встаёт отдельно, когда мимо проехал морж
    m.lit = lambda v: .5 + .09 * v[2]; r = np.random.default_rng(12); step = WIDE8 / N8
    prof = [(-3.6, 0), (-2.9, 1.5), (-1.7, 3.2), (-.2, 4.25), (1.25, 4.3), (2.1, 3.55), (1.55, 2.7), (2.3, 1.2), (3.3, 0)]
    for i in range(N8):
        n0 = len(m.t); a = -WIDE8 / 2 + step * i; rows = []
        for u in (-.12, .3, .7, 1.12):      # куски заходят друг в друга, края ниже
            k = 1 - .14 * abs(2 * u - 1) ** 2 + r.uniform(-.05, .03); rows.append([A(a + step * u, y * (.96 + r.uniform(-.06, .1)) + .5 * math.sin(i * 1.7 + 3 * u), z * k) for y, z in prof])
        m.net(rows, lambda i, j, c, n: ('SnowD' if n[2] < .12 else 'Ice' if c[2] < 2.6 else 'Snow') if c[1] > 1.2 else 'SnowB' if c[1] < -2 else 'Snow', 'round')      # к саням синий срез под белой шапкой: на снегу его видно издали
        for e, o in ((rows[0], -1), (rows[-1], 1)): c = sum(e) / len(e); [W.tri(m, 'SnowB', (c, e[q], e[q + 1]), (o, 0, 0), 'snow') for q in range(len(e) - 1)]
        x = a + step * .5
        for dx, y, q in ((-2.2, 3.3, .95), (1.6, 3.9, .7), (2.6, -3.4, .9)): m.puff((x + dx, y, 0), (q * 1.3, q, q * 1.1), ['Snow'], 6, low=.0, n=2, wob=.16, seed=i * 5 + 1)
        if i in (1, 4, 6): m.box((x + .8, 1.9, 4.2), (1.7, 1.3, 1.3), 'Pale', (r.uniform(-30, 30), 24, r.uniform(0, 90)), .18)      # льдинки в гребне
        m.on(n0, f'Bit{i + 1}')
    n0 = len(m.t); W.minifir(m, (-14.6, .2, 3.0), 4.6, 1.9, 3, 5, .3); m.on(n0, 'Bit3')
    floor(m)
K.done()
