"""Сияния ступеней (src/client/Aura.luau): 13 моделей aura_* со скелетом. Одна модель это всё сияние зверя, каждая бабочка, перо и язык пламени сидит на своей кости.
Мерка: зверь ростом 10. Оси здесь как в игре: X вправо, Y вверх, Z назад, перевод в оси Blender делает P. Кости лежат врозь, на места их ставит игра.
Просмотр: OUT=папка python3 -I tools/sculpt/auras.py [имя ...]. Выгрузка: python3 -I tools/sculpt/export.py auras"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import lib
from lib import *
from props import Prop
P = lambda x, y, z=0.0: A(-x, z, y)
S = math.sin; C = math.cos; pi = math.pi; radians = math.radians
MODELS = []
def model(colors):
    def add(f): MODELS.append((f.__name__, colors, f)); return f
    return add
def bone(m, name, at=(0, 0, 0), parent='Body'): m.bones[name] = (parent, P(*at), P(*at) + A(0, 0, 1))
def plate(m, pts, n, t, color, w, group='plate'):
    """Плоский многоугольник толщиной t вдоль n: лепесток, панель крыла, плита."""
    n = unit(P(*n)) * t / 2; q = [P(*p) for p in pts]; m.loft([[p - n for p in q], [p + n for p in q]], [color], [{w: 1.0}] * 2, group, mirror=False)
def strip(m, line, bones, half, thick, front, back, edge, side=lambda u: (0, 1, 0), n=28, group='web'):
    """Лента вдоль line(u): лицо и изнанка разного цвета, по краю кант. front: полосы поперёк. half(u) полуширина, bones кости по длине, вес переходит плавно."""
    U = np.linspace(0, 1, n + 1); R, W = [], []; K = len(front); cols = lambda j: front[j] if j < K else edge if j == K or j == 2 * K + 1 else back[(2 * K - j) * len(back) // K] if isinstance(back, list) else back
    for u in U:
        c = P(*line(u)); d = unit(P(*line(min(1, u + .01))) - P(*line(max(0, u - .01)))); s = P(*side(u)); s = unit(s - d * (s @ d)); nn = np.cross(d, s) * thick / 2; h = half(u)
        up = [c + s * h * (2 * j / K - 1) + nn for j in range(K + 1)]; dn = [c + s * h * (1 - 2 * j / K) - nn for j in range(K + 1)]; R.append(up + dn)
        x = u * (len(bones) - 1); i = min(int(x), len(bones) - 2); f = x - i; W.append({bones[i]: 1 - f, bones[i + 1]: f} if 1e-6 < f < 1 - 1e-6 else {bones[i + (f > .5)]: 1.0})
    N = len(R[0])
    for i in range(n):
        for j in range(N):
            k = (j + 1) % N; a, b, c, d = R[i][j], R[i + 1][j], R[i + 1][k], R[i][k]
            for q, w in (((a, c, b), (i, i + 1, i + 1)), ((a, d, c), (i, i, i + 1))):
                q = np.array(q); ok = np.cross(q[1] - q[0], q[2] - q[0]) @ (q.mean(0) - (sum(R[i]) + sum(R[i + 1])) / 2 / N) > 0
                m.t.append([cols(j), q if ok else q[[0, 2, 1]], [W[x] for x in (w if ok else (w[0], w[2], w[1]))], f'{group}{0 if j < K else 1 if j in (K, N - 1) else 2}'])
    for r, w, fl in ((R[0], W[0], 1), (R[-1], W[-1], 0)):
        o = sum(r) / N; out = o - sum(R[1 if fl else -2]) / N
        for j in range(N): q = np.array((o, r[j], r[(j + 1) % N])); m.t.append([edge, q if np.cross(q[1] - q[0], q[2] - q[0]) @ out > 0 else q[[0, 2, 1]], [w] * 3, group + '3'])
def gem(m, at, d, l, w, cols, b, sides=6, neck=.72, foot=-.12, seed=0, lean=.25):
    """Кристалл: соседние грани разного тона, вершина скошена. cols: светлая, основная, тёмная грань и верхушка."""
    d = unit(P(*d)); x = unit(np.cross(d, A(.3, 1, .2))); u = np.cross(d, x); o = P(*at); ring = lambda t, k: [o + d * l * (t + .06 * (j % 2)) + (x * C(2 * pi * j / sides + seed) + u * S(2 * pi * j / sides + seed)) * w * k for j in range(sides)]
    G = [ring(foot, .78), ring(neck, 1.0), [o + d * l + x * w * lean]]; n0 = len(m.t); m.loft(G, [cols[1], cols[3]], [{b: 1.0}] * 3, 'gem', mirror=False)
    for t in m.t[n0:]:
        q = t[1]; nn = unit(np.cross(q[1] - q[0], q[2] - q[0])); a = math.atan2(nn @ u, nn @ x) - seed; k = int((a % (2 * pi)) / (2 * pi / sides)) % sides
        t[0] = (cols[3] if k % 2 else cols[0]) if t[0] == cols[3] else cols[(0, 1, 2)[k % 3]]
def bipyr(m, at, up, down, w, cols, b, sides=6, seed=0.0, waist=0.0):
    """Гранёная подвеска: верх и низ сходятся в точки, грани по кругу разного цвета."""
    o = P(*at); ring = lambda z, k=1: [o + P(C(2 * pi * j / sides + seed) * w * k, z, S(2 * pi * j / sides + seed) * w * k) for j in range(sides)]
    G = [[o + P(0, -down)], ring(-waist), ring(waist), [o + P(0, up)]] if waist else [[o + P(0, -down)], ring(0), [o + P(0, up)]]; n0 = len(m.t); m.loft(G, ['x'], [{b: 1.0}] * len(G), 'gem', mirror=False)
    for t in m.t[n0:]: c = t[1].mean(0) - o; k = int(((math.atan2(c[1], -c[0]) - seed) % (2 * pi)) / (2 * pi / sides)) % sides; t[0] = cols[(k + (0 if c[2] > 0 else 1)) % len(cols)]
def star(m, at, r, cols, b, pinch=.2, long=1.0):
    """Объёмная звезда о шести лучах: с любой стороны видна четырёхконечной, каждая грань своего тона."""
    o = P(*at); X = [P(1, 0), P(0, long), P(0, 0, 1)]
    for sx in (1, -1):
        for sy in (1, -1):
            for sz in (1, -1):
                a, b_, c = X[0] * r * sx, X[1] * r * sy, X[2] * r * sz; mid = (a / r + b_ / r + c / r) * r * pinch
                for i, (p, q) in enumerate(((a, b_), (b_, c), (c, a))):
                    e = (p + q) / 2 * pinch * 1.35; t = [(p, e, mid), (e, q, mid)]
                    for k, tri in enumerate(t):
                        v = np.array(tri) + o; n = np.cross(v[1] - v[0], v[2] - v[0]); v = v if n @ (v.mean(0) - o) > 0 else v[[0, 2, 1]]
                        m.t.append([cols[(i + k + (sx > 0) + (sy > 0)) % len(cols)], v, [{b: 1.0}] * 3, 'star'])
def tongue(m, at, l, w, cols, bones, lean=(0, 0), curl=.22, border=(.3, .62), sides=6, squash=.62, twist=0.0, n=9, zig=.35):
    """Язык пламени: полный у корня, хвост тонкий и загнут. bones: кости от корня к кончику."""
    o = A(*at); path = lambda s: P(*(o + A(lean[0] * l * s ** 1.5 + curl * l * S(2.6 * s + twist) * s, l * s, lean[1] * l * s ** 1.5 + curl * .5 * l * S(3.6 * s + twist + 1) * s)))
    r = lambda s: w * ((.55 + .45 * S(pi / 2 * s / .26)) if s < .26 else max(0, 1 - ((s - .26) / .74) ** 1.05) ** 1.0)
    m.pipe(path, r, cols, bones, 'round' + bones[0][0], n=n, sides=sides, border=border, zig=zig * w, mirror=False, squash=squash)

# ---------- мифический ----------
@model({'Deep': '5A17C4', 'Main': 'B23BFF', 'Pink': 'FF7BEA', 'Pale': 'FFE0FB', 'Body': '3A1170', 'Glow': 'FFB8F6'})
def aura_flies(m):
    """Семь бабочек: тело F1, крылья F1A (вправо) и F1B (влево) на петлях вдоль тела."""
    for i in range(7):
        k = (1.75, 1.45, 1.6, 1.2, 1.4, 1.1, 1.3)[i]; c = A((i % 4) * 4.5 - 6.7, 2.5 + 4.2 * (i // 4), 0); f = f'F{i + 1}'; bone(m, f, c)
        rim, mid, inn = (('Deep', 'Main', 'Pale'), ('Deep', 'Pink', 'Pale'), ('Main', 'Pink', 'Pale'))[i % 3]
        m.loft([[P(*(c + A(x * r * k, y * r * k, z * k))) for x, y in ((.07, 0), (0, .07), (-.07, 0), (0, -.07))] if r else [P(*(c + A(0, 0, z * k)))] for r, z in ((0, -.5), (1.1, -.36), (.75, -.22), (1.3, 0), (.9, .3), (0, .62))], ['Body'], [{f: 1.0}] * 6, 'body', mirror=False)
        for s in (1, -1):
            m.lock([P(*(c + A(.03 * s, .03, -.42) * k)), P(*(c + A(.12 * s, .22, -.72) * k)), P(*(c + A(.3 * s, .3, -.95) * k))], .025 * k, .025 * k, (0, 0, 1), ['Body'], f, 'feel', n=3, mirror=False)
            b = f + ('A' if s > 0 else 'B'); bone(m, b, c, f); q = lambda L, y=0: [tuple(c + A(x * s, y, z) * k) for x, z in L]
            fore = [(.04, -.2), (.35, -.62), (.8, -.95), (1.12, -1.0), (1.24, -.82), (1.12, -.45), (.86, -.1), (.5, .08), (.05, .06)]; hind = [(.05, 0), (.5, .06), (.86, .16), (.95, .42), (.78, .74), (.62, .84), (.6, 1.18), (.42, .86), (.2, .62)]
            plate(m, q(fore), (0, 1, 0), .05 * k, rim, b, 'fore'); plate(m, q(hind, -.012), (0, 1, 0), .05 * k, rim, b, 'hind')
            ins = lambda L, o, j: [(o[0] + (x - o[0]) * j, o[1] + (z - o[1]) * j) for x, z in L]
            plate(m, q(ins(fore, (.6, -.42), .72)), (0, 1, 0), .085 * k, mid, b, 'fmid'); plate(m, q(ins(hind[:6] + hind[7:], (.5, .42), .68), -.012), (0, 1, 0), .085 * k, mid, b, 'hmid')
            plate(m, q(ins(fore[:3] + fore[5:], (.42, -.28), .5)), (0, 1, 0), .12 * k, inn if i % 2 else 'Glow', b, 'finn'); plate(m, q(ins(hind[:4] + hind[8:], (.42, .3), .45), -.012), (0, 1, 0), .12 * k, 'Glow', b, 'hinn')
            for x, z in ((1.02, -.8), (.98, -.52)): plate(m, q([(x + .07 * C(a), z + .07 * S(a)) for a in np.arange(5) * 2 * pi / 5]), (0, 1, 0), .075 * k, 'Pale', b, 'dot')
@model({'Deep': '5514B8', 'Main': '9A35F5', 'Light': 'CE86FF', 'Pink': 'FF9DF0', 'Tip': 'FFE3FC', 'Glow': 'FF8CF0'})
def aura_gems(m):
    """Девять друз G1…G9 растут из земли, десять осколков H1…H10 вылетают из них."""
    rnd = np.random.default_rng(5)
    for i in range(9):
        g = f'G{i + 1}'; c = ((i % 5) * 4.2 - 8.4, 0, 6.0 * (i // 5) - 2); bone(m, g, c); l = (4.6, 3.6, 4.1, 2.9, 3.4, 2.6, 3.9, 2.4, 3.1)[i]; cols = (('Light', 'Main', 'Deep', 'Tip'), ('Pink', 'Light', 'Main', 'Tip'), ('Light', 'Main', 'Deep', 'Pink'))[i % 3]
        gem(m, c, (0, 1, 0), l, l * .2, cols, g, seed=i)
        for j in range(2 + i % 2):
            a = i * 1.7 + j * 2.3; d = (C(a) * .75, 1, S(a) * .75); q = A(*c) + A(C(a), 0, S(a)) * l * .13; gem(m, q, d, l * (.62, .46, .36)[j], l * .13, cols if j else ('Tip', 'Pink', 'Light', 'Tip'), g, sides=5, seed=j + i)
        if i % 2 == 0: a = i * 1.7 + 4.4; gem(m, A(*c) + A(C(a), 0, S(a)) * l * .15, (C(a) * .9, 1, S(a) * .9), l * .3, l * .075, ('Glow',) * 4, g, sides=5)
    for i in range(10): h = f'H{i + 1}'; c = (i * 1.7 - 7.6, 8, 2); bone(m, h, c); bipyr(m, c, .5, .32, .24, ('Glow',) if i % 3 == 0 else ('Light', 'Tip', 'Main', 'Pink'), h, sides=4)
@model({'Rose': 'FF6FE4', 'Pink': 'FF9BEF', 'Violet': '8E2BF0', 'Main': 'B548FF', 'Edge': 'FFE6FC', 'Glow': 'FFC9F8'})
def aura_silk(m):
    """Две шёлковые ленты, кости A1…A12 и B1…B12 от плеча к концу. Лицо розовое, изнанка фиолетовая, кант светлый."""
    for k, x in (('A', 3), ('B', -3)):
        B = [f'{k}{i + 1}' for i in range(12)]; line = lambda u: (x, 5, 14 * u - 5)
        for i, b in enumerate(B): bone(m, b, line(i / 11))
        half = lambda u: .78 * (min(1, .3 + u * 4)) * (1 if u < .86 else 1 - .35 * S((u - .86) / .14 * pi / 2))
        strip(m, line, B, half, .09, ['Rose', 'Pink', 'Rose'], ['Main', 'Rose', 'Main'] if k == 'A' else ['Violet', 'Main', 'Violet'], 'Edge', n=44)
        for j, s in enumerate((1, -1)): gem(m, (x, 5 + .35 * s, 9), (0, .25 * s, 1), .9, .13, ('Glow',) * 4, B[-1], sides=4)   # кисти на конце

# ---------- апокалипсис ----------
@model({'Ember': 'B3140C', 'Red': 'F02A12', 'Orange': 'FF6A14', 'Amber': 'FFA41F', 'Yellow': 'FFE04D', 'Glow': 'FFC23A', 'GlowB': 'FFF2A6'})
def aura_mane(m):
    """Грива: десять больших языков M1A, M1B, M1C от корня к кончику, по бокам каждого два малых светящихся N1, O1, и шесть оторвавшихся L1…L6."""
    for i in range(10):
        c = A((i % 5) * 4 - 8, 0, 7 * (i // 5) - 3.5); l = (3.4, 4.6, 5.2, 4.9, 4.6, 4.3, 4.0, 3.6, 3.1, 2.7)[i]; b = [f'M{i + 1}{q}' for q in 'ABC']
        bone(m, b[0], c); bone(m, b[1], c + A(0, l * .34, 0), b[0]); bone(m, b[2], c + A(0, l * .66, 0), b[1])
        tongue(m, c, l, l * .2, ['Yellow', 'Amber', 'Orange', 'Red'], [(b[0], 0), (b[1], .3), (b[2], .62)], lean=(0, .2), curl=.34, border=(.2, .42, .7), twist=i * 1.3, sides=7, n=11)
        for q, s in (('N', 1), ('O', -1)): n = f'{q}{i + 1}'; o = c + A(s * 1.5, 0, .4); bone(m, n, o); tongue(m, o, l * (.52 if s > 0 else .44), l * .115, ['GlowB', 'Glow'], [(n, 0)], lean=(s * .18, .25), border=(.4,), twist=i + s, n=6)
    for i in range(6): b = f'L{i + 1}'; c = (i * 2.4 - 6, 9, 0); bone(m, b, c); tongue(m, A(*c), 1.15, .3, ['Glow'] if i % 2 else ['Amber', 'Red'], [(b, 0)], border=() if i % 2 else (.45,), n=6, sides=5)
@model({'Crust': '2B1512', 'Coal': '43201A', 'Ash': '6B352A', 'Red': 'F02A12', 'Orange': 'FF6A14', 'Amber': 'FFB52B', 'Glow': 'FF5A12', 'GlowB': 'FFE88A'})
def aura_lava(m):
    """Восемь разломов под лапами: C плиты корки, G лава в трещинах, H раскалённая середина. Лава уходит вниз, корка остаётся тёмной. Десять языков W1A, W1B бьют из трещин."""
    rnd = np.random.default_rng(11)
    for i in range(8):
        c = A((i % 4) * 5.4 - 8.1, 0, 6 * (i // 4) - 3); cb, g, h = f'C{i + 1}', f'G{i + 1}', f'H{i + 1}'; [bone(m, b, c) for b in (cb, g, h)]; N = 7; a0 = i * .9
        A_ = [a0 + 2 * pi * (j + rnd.uniform(-.22, .22)) / N for j in range(N)]; R = [rnd.uniform(1.35, 2.3) for _ in range(N)]
        # трещины: ломаные клинья от середины наружу
        for a, r in zip(A_, R):
            k = r * 1.25; e = lambda t, w, da=0: tuple(c + A(C(a + da) * t - S(a) * w, 0, S(a + da) * t + C(a) * w)); da = rnd.uniform(-.25, .25)
            plate(m, [e(.25, -.24), e(k * .5, -.17, da), e(k, 0, da * .3), e(k * .5, .15, da), e(.25, .24)], (0, 1, 0), .2, 'Glow', g, 'crack')
            plate(m, [e(.1, -.12), e(k * .42, -.07, da), e(k * .62, 0, da), e(k * .42, .06, da), e(.1, .12)], (0, 1, 0), .34, 'GlowB', h, 'hot')
        plate(m, [tuple(c + A(C(a) * r, 0, S(a) * r)) for a, r in zip(np.arange(9) * 2 * pi / 9 + a0, rnd.uniform(.5, .85, 9))], (0, 1, 0), .22, 'Glow', g, 'pool')
        plate(m, [tuple(c + A(C(a) * r, 0, S(a) * r)) for a, r in zip(np.arange(7) * 2 * pi / 7 + a0, rnd.uniform(.25, .5, 7))], (0, 1, 0), .38, 'GlowB', h, 'pool2')
        # плиты корки между трещинами, вздыблены краем к середине
        for j in range(N):
            a, b_ = A_[j], A_[(j + 1) % N]; b_ += 2 * pi if b_ < a else 0; am = (a + b_) / 2; w = (b_ - a) * .36; r0, r1 = rnd.uniform(.5, .75), min(R[j], R[(j + 1) % N]) * rnd.uniform(.82, 1.05); up = rnd.uniform(.25, .6); q = lambda t, d, y: P(*(c + A(C(am + d) * t, y, S(am + d) * t)))
            top = [q(r0, -w * .7, up), q(r1 * .7, -w, up * .55), q(r1, -w * .35, .1), q(r1 * .95, w * .4, .08), q(r1 * .65, w, up * .5), q(r0, w * .7, up)]
            m.loft([[p - A(0, 0, up * .6 + .3) for p in top], top], [('Crust', 'Coal', 'Ash')[j % 3]], [{cb: 1.0}] * 2, 'slab', mirror=False)
    for i in range(10): c = A(i * 1.9 - 8.5, 0, 9); a, b = f'W{i + 1}A', f'W{i + 1}B'; bone(m, a, c); bone(m, b, c + A(0, 1.2, 0), a); tongue(m, c, (2.6, 1.9, 2.3)[i % 3], .46, ['Amber', 'Orange', 'Red'], [(a, 0), (b, .5)], lean=(.1, .1), border=(.3, .6), twist=i, n=7)
@model({'Crust': '2B1512', 'Coal': '4A221B', 'Ash': '7A3A2C', 'Red': 'F02A12', 'Orange': 'FF6A14', 'Amber': 'FFA41F', 'Yellow': 'FFE04D', 'Glow': 'FF7A1C', 'GlowB': 'FFF0A0'})
def aura_meteors(m):
    """Пять углей-метеоров R1…R5 с хвостами из огня R1A…R1C (кончиком вверх), десять искр-осколков S1…S10, пять кратеров K (корка) и J (лава)."""
    rnd = np.random.default_rng(3)
    for i in range(5):
        c = A(i * 4.4 - 8.8, 3, 0); r = (.95, .72, .85, .62, .78)[i]; b = f'R{i + 1}'; t = [f'{b}{q}' for q in 'ABC']; bone(m, b, c)
        for q in range(3): bone(m, t[q], c + A(0, r * (.2 + 1.5 * q), 0), t[q - 1] if q else b)
        k = 16; g = (1 + 5 ** .5) / 2; n = np.arange(k) + .5; ph = np.arccos(1 - 2 * n / k); th = 2 * pi * n / g; V = np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1) * rnd.uniform(.82, 1.15, (k, 1)) * r + P(*c)
        from scipy.spatial import ConvexHull
        F = [tuple(s) for s in ConvexHull(V).simplices]; pal = {f: ('Glow' if rnd.random() < .22 else ('Crust', 'Coal', 'Ash')[rnd.integers(3)]) for f in F}
        for f in F: m.faces(V, [f], 'x', b, 'rock'); q = m.t[-1]; o = q[1].mean(0) - P(*c); nn = np.cross(q[1][1] - q[1][0], q[1][2] - q[1][0]); q[1] = q[1] if nn @ o > 0 else q[1][[0, 2, 1]]; q[0] = pal[f]
        tongue(m, c + A(0, -r * .1, 0), r * 5.2, r * .84, ['Yellow', 'Amber', 'Orange', 'Red'], [(b, 0), (t[0], .16), (t[1], .4), (t[2], .68)], curl=.05, border=(.24, .46, .72), sides=7, squash=.95, twist=i, n=10)
        tongue(m, c + A(r * .75, r * .1, .1), r * 2.5, r * .34, ['GlowB', 'Glow'], [(t[0], 0)], curl=.12, border=(.45,), twist=i, n=6); tongue(m, c + A(-r * .7, r * .2, .2), r * 2.0, r * .3, ['GlowB', 'Glow'], [(t[0], 0)], curl=.12, border=(.45,), twist=i + 2, n=6)
        kb, j_ = f'K{i + 1}', f'J{i + 1}'; o = A(i * 4.4 - 8.8, 0, 7); bone(m, kb, o); bone(m, j_, o); a0 = i * 1.1
        for j in range(6):
            a = a0 + 2 * pi * (j + rnd.uniform(-.2, .2)) / 6; e = lambda t, w: tuple(o + A(C(a) * t - S(a) * w, 0, S(a) * t + C(a) * w)); k_ = rnd.uniform(1.5, 2.3); plate(m, [e(0, -.2), e(k_ * .5, -.13), e(k_, 0), e(k_ * .5, .13), e(0, .2)], (0, 1, 0), .2, 'Glow', j_, 'crack')
            a += pi / 6; w = .34; q = lambda t, d, y: P(*(o + A(C(a + d) * t, y, S(a + d) * t))); top = [q(.55, -w * .7, .5), q(1.05, -w, .3), q(1.45, 0, .06), q(1.05, w, .3), q(.55, w * .7, .5)]
            m.loft([[p - A(0, 0, .55) for p in top], top], [('Crust', 'Coal', 'Ash')[j % 3]], [{kb: 1.0}] * 2, 'slab', mirror=False)
    for i in range(10): b = f'S{i + 1}'; c = (i * 1.8 - 8, 9, 3); bone(m, b, c); bipyr(m, c, .42, .3, .2, ('Glow', 'GlowB'), b, sides=4)

# ---------- целестиал ----------
@model({'White': 'FFFFFF', 'Ice': 'CDEEFF', 'Sky': '6CCBFF', 'Blue': '2E9BFF', 'Deep': '1F5FE6', 'Gold': 'FFD24A', 'Pale': 'FFF0B0', 'Glow': 'FFF0A8'})
def aura_wings(m):
    """Крылья из света. Справа (A) и слева (B) по шесть маховых P с гибким концом Q, пять второстепенных S, четыре кроющих U, плечо T. Перо растёт вверх, плоское в XY, лицо в +Z."""
    for k, s in (('A', 1), ('B', -1)):
        def feather(name, c, l, w, cols, border, tip=None, rib=True):
            b = [(name, 0)] + ([(tip, .5)] if tip else []); bow = .1 * l
            prof = lambda t: .22 if t < .02 else (.3 + .7 * S(pi / 2 * min(1, t / .34)) if t < .34 else (max(0, 1 - ((t - .34) / .66) ** 2.0)) ** .8)
            m.lock([P(*(c + A(0, 0, 0))), P(*(c + A(0, l * .4, bow))), P(*(c + A(s * l * .04, l * .8, bow * .8))), P(*(c + A(s * l * .1, l, 0)))], w, w * .16, (0, 1, 0), cols, b, 'feather', n=9, sides=4, prof=prof, border=border, zig=.22 * w, mirror=False)
            if rib: m.lock([P(*(c + A(0, 0, .02))), P(*(c + A(0, l * .4, bow + w * .1))), P(*(c + A(s * l * .03, l * .72, bow * .85 + w * .1)))], w * .1, w * .13, (0, 1, 0), ['Glow'], b, 'rib', n=5, sides=4, mirror=False)
        for i in range(6): c = A(s * (1.5 + i * 1.7), 0, -4); n = f'P{i + 1}{k}'; l = (6.0, 6.7, 7.0, 6.8, 6.1, 5.2)[i]; bone(m, n, c); bone(m, f'Q{i + 1}{k}', c + A(0, l * .5, .1 * l), n); feather(n, c, l, .74, ['Ice', 'Sky', 'Blue', 'Deep'], [.2, .48, .78], f'Q{i + 1}{k}')
        for i in range(5): c = A(s * (1.5 + i * 1.7), 0, 0); n = f'S{i + 1}{k}'; bone(m, n, c); feather(n, c, (4.7, 4.4, 4.0, 3.6, 3.1)[i], .72, ['Pale', 'Ice', 'Sky'], [.3, .68])
        for i in range(4): c = A(s * (1.5 + i * 1.9), 0, 4); n = f'U{i + 1}{k}'; bone(m, n, c); feather(n, c, (2.5, 2.4, 2.2, 1.9)[i], .62, ['Gold', 'Pale'], [.62], rib=False)
        n = f'T{k}'; c = A(s * 1.5, 0, 8); bone(m, n, c)
        m.pipe([P(*c), P(*(c + A(0, 1.5, .25))), P(*(c + A(0, 3.2, 0)))], lambda t: .42 * (1 - .55 * t), ['Gold', 'Pale'], [(n, 0)], 'arm', n=5, sides=6, border=(.6,), zig=.12, mirror=False)
@model({'White': 'FFFFFF', 'Pale': 'FFF3C2', 'Gold': 'FFD257', 'Sky': '7FD4FF', 'Blue': '3AA6FF', 'Glow': 'FFF6CF', 'GlowB': '58C4FF'})
def aura_stars(m):
    """Созвездие: девять звёзд D1…D9 (первые три большие), падающая звезда E с хвостом E1…E5 вдоль +Z, искорки V1…V6."""
    for i in range(9): b = f'D{i + 1}'; c = (i * 2.4 - 9.6, 4, 0); bone(m, b, c); r = (1.25, 1.1, 1.0, .82, .74, .8, .66, .72, .6)[i]; star(m, c, r, ('White', 'Gold', 'Pale') if i % 3 != 1 else ('White', 'Sky', 'Blue'), b); star(m, c, r * .62, ('Glow',), b, pinch=.36)
    c = A(0, 9, -4); bone(m, 'E', c); star(m, tuple(c), 1.0, ('White', 'Gold', 'Pale'), 'E', pinch=.24); star(m, tuple(c), .6, ('Glow',), 'E', pinch=.4)
    for i in range(5): bone(m, f'E{i + 1}', c + A(0, 0, 1.6 * i))
    m.pipe(lambda s: P(*(c + A(0, 0, 6.6 * s))), lambda s: .42 * (1 - s) ** .8, ['White', 'Pale', 'Gold', 'Sky'], [(f'E{i + 1}', i * .22) for i in range(5)], 'webt', n=14, sides=5, border=(.15, .4, .7), zig=.1, mirror=False)
    for i in range(6): b = f'V{i + 1}'; c = (i * 1.6 - 4, 7, 4); bone(m, b, c); star(m, c, .34, ('Glow',) if i % 2 else ('GlowB',), b, pinch=.22)
@model({'Gold': 'FFC93C', 'Amber': 'FFAE2B', 'Pale': 'FFF0B0', 'White': 'FFFFFF', 'Sky': '5CC8FF', 'Blue': '3AA6FF', 'Glow': 'FFF6CF'})
def aura_moon(m):
    """Золотой месяц M и пять звёзд на нитях H1…H5: кость звезды там, где нить привязана к месяцу, звезда висит вниз."""
    c = A(0, 7, 0); bone(m, 'M', c); R = 2.5; arc = lambda s: radians(100 + 235 * s); at = lambda s, r=R, z=0: c + A(C(arc(s)) * r, S(arc(s)) * r, z)
    N = 15; G = []
    for i in range(N + 1):      # серп: толстый посередине, острый к концам, с гранью по лицу
        s = i / N; w = max(.0, S(pi * s)) ** .8 * .82 + .02; d = w * .62; o = R + .12; G.append([P(*at(s, o, 0)), P(*at(s, o - w * .7, d)), P(*at(s, o - 1.75 * w, 0)), P(*at(s, o - w * .7, -d))])
    n0 = len(m.t); m.loft(G, ['Gold'], [{'M': 1.0}] * (N + 1), 'gem', mirror=False)
    for t in m.t[n0:]:
        q = t[1].mean(0) - P(*c); r = np.hypot(q[0], q[2]); t[0] = 'Amber' if r > R - .32 else 'Gold'
    for i, (s, l) in enumerate(((.28, 1.5), (.4, 2.7), (.52, 1.8), (.64, 3.0), (.76, 1.6))):
        b = f'H{i + 1}'; a = at(s, R - .35); bone(m, b, a); m.pipe([P(*a), P(*(a - A(0, l * .5, 0))), P(*(a - A(0, l, 0)))], lambda t: .045, ['Pale'], [(b, 0)], 'thread', n=2, sides=4, mirror=False)
        q = tuple(a - A(0, l + .5, 0)); star(m, q, (.62, .74, .56, .8, .6)[i], ('White', 'Sky', 'Blue') if i % 2 else ('White', 'Gold', 'Pale'), b, pinch=.26); star(m, q, .36, ('Glow',), b, pinch=.4)
@model({'Mint': '7CFFD8', 'Aqua': '5CE6FF', 'Sky': '5CC8FF', 'Blue': '5A8CFF', 'Violet': 'A97CFF', 'Gold': 'FFF0A8', 'Glow': 'C8FFF0'})
def aura_veil(m):
    """Северное сияние: два полотна X1…X12 (дальнее) и W1…W12 (ближнее, ниже). Верх из зубцов разной высоты, снизу светлая кромка."""
    for k, y, hh, seed in (('X', 4, 4.4, 1), ('W', 4, 3.0, 5)):
        z = 2 if k == 'X' else -2; B = [f'{k}{i + 1}' for i in range(12)]; [bone(m, b, (0, y, z) if 0 else (i / 11 * 16 - 8, y, z)) for i, b in enumerate(B)]; n = 44; rnd = np.random.default_rng(seed); top = []; v = .6
        for i in range(n + 1): v = .55 + .45 * abs(S(i * .83 + seed)) * (.7 + .3 * S(i * .31)); top.append(v)
        env = lambda u: S(pi * min(1, max(0, u)) ) ** .55 * .9 + .1; W = []
        for i in range(n + 1): x = i / n * 11; q = min(int(x), 10); f = x - q; W.append({B[q]: 1 - f, B[q + 1]: f} if 1e-6 < f < 1 - 1e-6 else {B[q + (f > .5)]: 1.0})
        rows = (0, .06, .3, .58, 1); cols = ('Gold', 'Mint', 'Aqua' if k == 'X' else 'Sky', 'Violet' if k == 'X' else 'Blue')
        g = [[P(i / n * 16 - 8, y + hh * env(i / n) * (r * (top[i] if r > .5 else .75 + .25 * top[i]) if r else 0), z) for r in rows] for i in range(n + 1)]
        for i in range(n):
            for j in range(4):
                a, b, c, d = g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]
                for sg in (1, -1):
                    o = A(0, .02 * sg, 0)
                    for q, w in (((a, b, c), (i, i + 1, i + 1)), ((a, c, d), (i, i + 1, i))): q = np.array(q) + o; nn = np.cross(q[1] - q[0], q[2] - q[0])[1] * sg > 0; m.t.append([cols[j], q if nn else q[[0, 2, 1]], [W[x] for x in (w if nn else (w[0], w[2], w[1]))], f'web{k}{sg}'])

        for i in range(1, 11, 3): star(m, (i / 11 * 16 - 8 + .4, y + hh + .7 - .2 * (i % 2), z), .3 if i % 2 else .22, ('Glow',), B[i], pinch=.2)

# ---------- вечный ----------
RAIN = {'R1': 'FF4F6D', 'R2': 'FF9A3D', 'R3': 'FFE04A', 'R4': '4FE38A', 'R5': '43C8FF', 'R6': '5B7BFF', 'R7': 'C06BFF'}
@model({**RAIN, 'White': 'FFFFFF', 'Pink': 'FFD6F4', 'Ice': 'D6F4FF', 'Gold': 'FFF0B8', 'Glow': 'FFFFFF'})
def aura_crown(m):
    """Семь призм короны K1…K7 (K4 средняя, самая высокая) и радужный шлейф из семи полос, кости N1…N12 от загривка к концу."""
    for i in range(7):
        b = f'K{i + 1}'; c = (i * 2.2 - 6.6, 11, 0); bone(m, b, c); l = (1.35, 1.7, 2.1, 2.7, 2.1, 1.7, 1.35)[i]; bipyr(m, c, l, l * .55, l * .26, ('White', f'R{i + 1}', 'Pink' if i % 2 else 'Ice', f'R{i + 1}'), b, sides=6, waist=l * .08); bipyr(m, A(*c) + A(0, -l * .55 - .42, 0), .26, .26, .17, ('Glow',), b, sides=4)
    B = [f'N{i + 1}' for i in range(12)]; line = lambda u: (0, 5, 15 * u - 5); [bone(m, b, line(i / 11)) for i, b in enumerate(B)]
    strip(m, line, B, lambda u: 1.75 * (.42 + .58 * min(1, u * 2.4)) , .14, [f'R{i}' for i in range(7, 0, -1)], [f'R{i}' for i in range(7, 0, -1)], 'White', side=lambda u: (1, 0, 0), n=44)
    for i in range(7): star(m, (1.5 * (i / 3 - 1), 5, 10.6 + .5 * (i % 2)), .42, ('White', 'Gold', 'Pink'), B[-1], pinch=.24)
@model({**RAIN, 'White': 'FFFFFF', 'Pink': 'FFD6F4', 'Glow': 'FFFFFF'})
def aura_comets(m):
    """Семь комет: голова A1…A7 и хвост A1a…A1g. Хвост лежит вдоль +Z, кости вдоль пути ставит игра. Звезда O, в которую они сходятся."""
    for i in range(7):
        b = f'A{i + 1}'; c = A(i * 2.4 - 7.2, 5, -4); bone(m, b, c); T = [b + q for q in 'abcdefg']; [bone(m, t, c + A(0, 0, 1.35 * (j + .3))) for j, t in enumerate(T)]
        star(m, tuple(c), .8, ('White', f'R{i + 1}', 'Pink'), b, pinch=.3); star(m, tuple(c), .5, ('Glow',), b, pinch=.5)
        m.pipe(lambda s: P(*(c + A(0, 0, 9.0 * s))), lambda s: .36 * (.75 + .25 * S(pi * min(1, s * 3))) * (1 - s) ** .7, ['White', f'R{i + 1}'], [(t, max(0, (j - .1) * .143)) for j, t in enumerate(T)], f'webt{i}', n=22, sides=6, border=(.1,), zig=.15, mirror=False)
    c = (0, 10, 2); bone(m, 'O', c); star(m, c, 2.6, ('White', 'Pink', 'R3', 'R5'), 'O', pinch=.18); star(m, c, 1.5, ('Glow',), 'O', pinch=.34)
@model({**RAIN, 'White': 'FFFFFF', 'Pink': 'FFE3F7', 'Glow': 'FFFFFF'})
def aura_tails(m):
    """Семь хвостов кицунэ: T1a…T1e от корня к кончику, растут вдоль +Z. Кончик белый с рваной границей."""
    for i in range(7):
        c = A(i * 3.2 - 9.6, 5, -5); T = [f'T{i + 1}{q}' for q in 'abcde']; L = 10.5; [bone(m, t, c + A(0, 0, L * .2 * j), T[j - 1] if j else 'Body') for j, t in enumerate(T)]
        r = lambda s: 1.0 * ((.2 + .8 * S(pi / 2 * s / .5) ** 1.5) if s < .5 else max(0, 1 - ((s - .5) / .5) ** 1.45) ** 1.05)
        m.pipe(lambda s: P(*(c + A(0, .5 * S(pi * s), L * s))), r, [f'R{i + 1}', 'White'], [(t, .2 * j) for j, t in enumerate(T)], f'round{i}', n=17, sides=8, border=(.66,), zig=.5, mirror=False, squash=.86)
        star(m, tuple(c + A(0, 0, L + .9)), .36, ('Glow',), T[-1], pinch=.22)   # лисий огонёк у кончика

# ---------- удачливый, призрачный, космический, теневой ----------
@model({'Green': '4FD04A', 'Lime': '9BEB4E', 'Deep': '1FA044', 'Pale': 'E2FFB0', 'Gold': 'FFD43B', 'Glow': 'FFF08A'})
def aura_clover(m):
    """Семь клеверов о четырёх листьях L1…L7 (лицо вверх, стебель вниз) и восемь кустиков S1…S8, которые проклёвываются из земли."""
    def head(c, k, b, gold, small=False):
        c = A(*c)
        for q in range(4):
            a = q * pi / 2 + pi / 4; rot = lambda x, z, y=0: tuple(c + A(C(a) * x - S(a) * z, y, S(a) * x + C(a) * z) * k); L = [(.06, 0), (.45, -.46), (.98, -.34), (.84, 0), (.98, .34), (.45, .46)] if small else [(.06, 0), (.34, -.36), (.66, -.5), (.95, -.36), (1.02, -.14), (.86, 0), (1.02, .14), (.95, .36), (.66, .5), (.34, .36)]; h = len(L) // 2
            up = lambda x: .06 + .26 * x      # листья приподняты к краю, как чашка
            for half, col in ((L[:h + 1], 'Lime' if not gold else 'Gold'), ([L[0]] + L[h:], 'Green')):
                top = [P(*rot(x, z, up(x))) for x, z in half]; m.loft([[t - A(0, 0, .13 * k) for t in top], top], [col], [{b: 1.0}] * 2, 'leaf', mirror=False)
            if small: continue
            mark = [(.3, 0), (.52, -.22), (.7, -.2), (.6, 0), (.7, .2), (.52, .22)]; m.loft([[P(*rot(x, z, up(x) - .02)) for x, z in mark], [P(*rot(x, z, up(x) + .035)) for x, z in mark]], ['Pale'], [{b: 1.0}] * 2, 'mark', mirror=False)
        if small: return
        m.pipe([P(*c), P(*(c + A(.05, -.55, .02) * k)), P(*(c + A(.28, -1.05, .05) * k))], lambda t: .07 * k, ['Deep'], [(b, 0)], 'stem', n=4, sides=5, mirror=False)
        bipyr(m, c + A(0, .1, 0) * k, .14 * k, .06 * k, .12 * k, ('Glow',), b, sides=6)
    for i in range(7): b = f'L{i + 1}'; c = ((i % 4) * 2.7 - 4, 5 + 3.4 * (i // 4), 0); bone(m, b, c); head(c, (1.0, .82, .92, .74, .88, .7, .8)[i], b, i in (0, 3))
    for i in range(8):
        b = f'S{i + 1}'; c = A(i * 1.9 - 6.6, 0, 5); bone(m, b, tuple(c))
        for j, (x, z, h, k) in enumerate(((0, 0, 1.15, .42), (.42, .2, .75, .33), (-.36, .28, .9, .36))[:3 if i % 2 == 0 else 2]):
            m.pipe([P(*(c + A(x * .3, -.2, z * .3))), P(*(c + A(x * .5, h * .5, z * .5))), P(*(c + A(x, h, z)))], lambda t: .06, ['Deep'], [(b, 0)], 'stem', n=3, sides=5, mirror=False); head(c + A(x, h, z), k, b, j == 0 and i % 4 == 0, True)
@model({'White': 'DDFFF6', 'Mint': '8CF7DD', 'Teal': '2FD0B6', 'Deep': '1B8F9C', 'Ink': '143A4A', 'Rose': 'FFB3D9', 'Glow': 'B8FFF0'})
def aura_ghosts(m):
    """Четыре призрака: голова G1 (лицом к -Z), хвост G1a, G1b, G1c назад и вниз. Шесть блуждающих огоньков W1…W6."""
    for i in range(4):
        k = (1.25, 1.0, 1.1, .9)[i]; c = A(i * 4.4 - 6.6, 6, 0); g = f'G{i + 1}'; bone(m, g, tuple(c)); T = [g + q for q in 'abc']; at = lambda s: c + A(0, -1.9 * s + .55 * S(3.1 * s) * s, 3.5 * s) * k
        for j, t in enumerate(T): bone(m, t, tuple(at(.25 + .25 * j)), T[j - 1] if j else g)
        R, W, Q = [], [], []; w = lambda s: next(({(T[j - 1] if j else g): 1 - (s - .25 * j) / .25, T[j]: (s - .25 * j) / .25} for j in range(3) if .25 * j < s < .25 * (j + 1)), {T[2]: 1.0} if s >= .75 else {g: 1.0})
        def ring(o, d, r, z=0): u = np.cross(A(1, 0, 0), d); return [P(*(o + A(1, 0, 0) * C(2 * pi * (j + .5) / 10) * r - u * S(2 * pi * (j + .5) / 10) * r + d * (z if j % 2 else -z))) for j in range(10)]
        d0 = unit(at(.05) - at(0)); R.append([P(*(c - d0 * 1.04 * k))]); W.append({g: 1.0}); Q.append('White')
        for e in (1.18, .82, .42): R.append(ring(c - d0 * S(e) * k, d0, C(e) * k)); W.append({g: 1.0}); Q.append('White')
        for n_, s_ in enumerate((0, .13, .27, .42, .57, .72, .87, 1)):
            d = unit(at(min(1, s_ + .02)) - at(max(0, s_ - .02))); R.append([P(*at(s_))] if n_ == 7 else ring(at(s_), d, k * (1.0, .97, .88, .74, .56, .37, .18)[n_], .13 * k if n_ in (2, 4) else 0)); W.append(w(s_)); Q.append(('White', 'White', 'Mint', 'Mint', 'Teal', 'Teal', 'Teal', 'Teal')[n_])
        m.loft(R, Q, W, f'round{i}', mirror=False)
        for sx in (1, -1):
            f = lambda x, y, z=0: tuple(c + A(x * sx, y, z) * k)
            m.ball(P(*f(.36, .16, -.9)), (.16 * k, .1 * k, .26 * k), 'Ink', bone=g); m.ball(P(*f(.41, .28, -.985)), .06 * k, 'Glow', bone=g); m.ball(P(*f(.62, -.14, -.78)), (.13 * k, .06 * k, .08 * k), 'Rose', bone=g)
            m.lock([P(*f(.8, -.2, -.2)), P(*f(1.25, -.1, -.45)), P(*f(1.5, .2 if (i + sx) % 2 else -.4, -.7))], .26 * k, .2 * k, (0, 0, 1), ['White', 'Mint'], g, 'arm', n=4, sides=6, border=.6, mirror=False)
        m.ball(P(*(c + A(0, -.2, -.96) * k)), ((.1 if i % 2 else .17) * k, .07 * k, .13 * k), 'Ink', bone=g)
    for i in range(6): b = f'W{i + 1}'; c = (i * 1.8 - 4.5, 10, 0); bone(m, b, c); tongue(m, c, .95, .27, ['Glow'], [(b, 0)], border=(), n=5, sides=5); tongue(m, (c[0], c[1] - .12, c[2]), 1.5, .2, ['Teal', 'Mint'], [(b, 0)], border=(.5,), n=5, sides=5)
@model({'Night': '2B2A8C', 'Deep': '1A1A5E', 'Indigo': '4A4FE0', 'Belly': '8FD8FF', 'Pale': 'E8F4FF', 'Orange': 'FF9A4D', 'Sand': 'FFD9A0', 'Teal': '3FD6C0', 'Green': '7BEB9A', 'Pink': 'FF7BC8', 'Plum': 'A24DD6', 'Glow': 'FFF3B8', 'GlowB': '7CE8FF'})
def aura_whale(m):
    """Космический кит: голова W (к -Z), середина Wb, хвост Wc, плавник хвоста Wd, плавники FR и FL. Планеты P1…P3, звёздочки S1…S6."""
    rnd = np.random.default_rng(3); c = A(0, 6, 0); prof = ((-2.5, .0, 0), (-2.35, .55, -.05), (-1.8, .98, .02), (-1.0, 1.2, .06), (-.1, 1.18, .06), (.8, .95, .1), (1.6, .66, .16), (2.4, .4, .24), (3.1, .24, .32)); N = 12
    B = (('W', 0), ('Wb', .6), ('Wc', 1.8), ('Wd', 3.0)); [bone(m, b, tuple(c + A(0, .1 + .06 * z, z)), B[i - 1][0] if i else 'Body') for i, (b, z) in enumerate(B)]
    def w(z):
        for (a, x), (b, y) in zip(B, B[1:]):
            mid = (x + y) / 2 if x else .1
            if z < y: f = min(1, max(0, (z - y + .7) / .7)); return {a: 1 - f, b: f} if 1e-6 < f < 1 - 1e-6 else {(b if f > .5 else a): 1.0}
        return {'Wd': 1.0}
    R = [[P(*(c + A(C(2 * pi * j / N) * r * 1.08, S(2 * pi * j / N) * r * (.92 if S(2 * pi * j / N) > 0 else .8) + y, z))) for j in range(N)] if r else [P(*(c + A(0, y, z)))] for z, r, y in prof]
    n0 = len(m.t); m.loft(R, ['Night'], [w(z) for z, _, _ in prof], 'roundw', mirror=False)
    for t in m.t[n0:]: q = t[1].mean(0) - P(*c); h = q[2] - .03 * q[1]; t[0] = 'Belly' if h < -.42 and -q[1] * 0 + q[1] < 1.9 else 'Indigo' if h < .3 else 'Night'
    for i in range(16):      # звёзды на спине и боках
        z = rnd.uniform(-1.9, 2.2); a = rnd.uniform(.25, pi - .25); r = np.interp(z, [p[0] for p in prof], [p[1] for p in prof]); y = np.interp(z, [p[0] for p in prof], [p[2] for p in prof]); o = c + A(C(a) * r * 1.08, S(a) * r * .92 + y, z); ww = w(z); b = max(ww, key=ww.get); star(m, tuple(o), (.2, .13, .16)[i % 3], ('Glow',) if i % 3 else ('GlowB',), b, pinch=.3)
    for sx, b in ((1, 'FR'), (-1, 'FL')):
        o = c + A(.95 * sx, -.35, -.9); bone(m, b, tuple(o), 'W'); m.lock([P(*o), P(*(o + A(1.1 * sx, -.15, .35))), P(*(o + A(2.1 * sx, -.1, 1.25)))], .46, .1, (0, 0, 1), ['Night', 'Indigo'], b, 'fin', n=5, sides=4, border=.55, mirror=False)
        t = c + A(.05 * sx, .3, 3.0); m.lock([P(*t), P(*(t + A(.8 * sx, .12, .35))), P(*(t + A(1.55 * sx, .3, 1.05)))], .42, .1, (0, 0, 1), ['Night', 'Belly'], 'Wd', 'fluke', n=5, sides=4, border=.6, mirror=False)
        e = c + A(1.06 * sx, -.12, -1.72); m.ball(P(*e), (.1, .16, .19), 'Pale', bone='W'); m.ball(P(*(e + A(.07 * sx, 0, -.03))), (.06, .1, .13), 'Deep', bone='W'); m.ball(P(*(e + A(.12 * sx, .06, -.06))), .045, 'Glow', bone='W')
    for i, (r, cols) in enumerate(((1.0, ('Orange', 'Sand', 'Orange', 'Sand', 'Orange')), (.72, ('Teal', 'Green', 'Teal', 'Teal', 'Green')), (.56, ('Plum', 'Pink', 'Pink', 'Plum', 'Pink')))):
        b = f'P{i + 1}'; o = A(i * 2.6 - 2.6, 10.5, 0); bone(m, b, tuple(o)); E = (-pi / 2, -.95, -.42, .02, .5, 1.0, pi / 2)
        m.loft([[P(*(o + A(C(2 * pi * j / 10) * C(e), S(e), S(2 * pi * j / 10) * C(e)) * r)) for j in range(10)] if abs(e) < 1.5 else [P(*(o + A(0, S(e) * r, 0)))] for e in E], list(cols) + [cols[0]], [{b: 1.0}] * 7, f'roundp{i}', mirror=False)
    for i in range(6): b = f'S{i + 1}'; q = (i * 1.5 - 4, 13, 0); bone(m, b, q); star(m, q, (.42, .3, .36)[i % 3], ('Glow',) if i % 2 else ('GlowB',), b, pinch=.22)
@model({'Black': '1B1330', 'Night': '2C1B52', 'Violet': '5B2FB0', 'Rose': 'C23BD6', 'Moon': 'D9B8FF', 'Pale': 'F3E6FF', 'Glow': 'E05CFF', 'GlowB': 'B07BFF'})
def aura_shade(m):
    """Тени: восемь щупалец мрака T1…T8 (a, b, c, d снизу вверх) со светящейся кромкой и завитком, тёмный месяц M с горящим краем, шесть осколков ночи S1…S6."""
    for i in range(8):
        k = (1.15, 1.0, 1.25, .95, 1.1, .9, 1.2, 1.0)[i]; c = A(i * 2.6 - 9.1, 0, 0); T = [f'T{i + 1}{q}' for q in 'abcd']; L = 6.4 * k; curl = lambda s: A(.5 * S(2.2 * s) + (1.0 * (s - .62) ** 2 * 6 if s > .62 else 0), L * (s if s < .8 else .8 + (s - .8) * .55), -.2 * S(3 * s))
        at = lambda s: c + curl(s) - A(0, .7, 0) * (1 - s)
        for j, t in enumerate(T): bone(m, t, tuple(at(.25 * j)), T[j - 1] if j else 'Body')
        ch = [(t, .25 * j) for j, t in enumerate(T)]; r = lambda s: k * .66 * (.75 + .25 * S(pi * min(1, s * 2.4))) * max(0, 1 - s) ** .72
        m.pipe(lambda s: P(*at(s)), r, ['Black', 'Night', 'Violet', 'Rose'], ch, f'round{i}', n=15, sides=7, border=(.34, .62, .86), zig=.22 * k, mirror=False)
        m.pipe(lambda s: P(*(at(.12 + .8 * s) + A(.8, .1, -.55) * r(.12 + .8 * s) * .92)), lambda s: .1 * k * S(pi * min(1, .08 + s * .92)) ** .5, ['Glow'], [(t, max(0, (.25 * j - .12) / .8)) for j, t in enumerate(T)], f'edge{i}', n=12, sides=4, mirror=False)
        for q, s in enumerate((.4, .62)): o = at(s); b = T[min(3, int(s * 4))]; m.lock([P(*o), P(*(o + A(-.55, .35, .1) * k)), P(*(o + A(-.75, .95, .2) * k))], .2 * k, .14 * k, (0, 0, 1), ['Night', 'Violet'], b, 'thorn', n=3, sides=4, border=.5, mirror=False)
    c = A(0, 12, 0); bone(m, 'M', tuple(c)); R = 2.7; arc = lambda s: radians(118 + 215 * s); at = lambda s, r=R, z=0: c + A(C(arc(s)) * r, S(arc(s)) * r, z); N = 16; G, H = [], []
    for i in range(N + 1):
        s = i / N; w = max(.0, S(pi * s)) ** .8 * .84 + .02; d = w * .6; o = R + .12; G.append([P(*at(s, o, 0)), P(*at(s, o - w * .7, d)), P(*at(s, o - 1.75 * w, 0)), P(*at(s, o - w * .7, -d))]); q = max(0, S(pi * s)) ** .7 * .13 + .01; H.append([P(*at(s, o + .02 + q * 1.4, 0)), P(*at(s, o + .02, q)), P(*at(s, o + .02 - q, 0)), P(*at(s, o + .02, -q))])
    n0 = len(m.t); m.loft(G, ['Night'], [{'M': 1.0}] * (N + 1), 'gem', mirror=False)
    for t in m.t[n0:]: q = t[1].mean(0) - P(*c); r_ = np.hypot(q[0], q[2]); t[0] = 'Violet' if r_ > R - .32 else 'Night'
    m.loft(H, ['GlowB'], [{'M': 1.0}] * (N + 1), 'rim', mirror=False)
    for i in range(6): b = f'S{i + 1}'; q = (i * 1.6 - 4, 16, 0); bone(m, b, q); bipyr(m, q, .5, .36, .2, ('Violet', 'Glow', 'Night', 'Rose'), b, sides=4)

for name, colors, f in MODELS:
    pick = [a for a in sys.argv[1:] if a.startswith('aura_')]
    if pick and name not in pick: continue
    bpy.ops.wm.read_factory_settings(use_empty=True); m = Prop(name, colors); f(m); q = [t[1] for t in m.t]; print(name, 'треугольников', len(q), 'костей', len(m.bones), 'размер', (np.concatenate(q).max(0) - np.concatenate(q).min(0)).round(1))
    if lib.shots.__name__ == 'export':
        import json, pathlib      # свечение есть у каждой модели: из одной сетки Roblox не делает RootPart
        lib.shots(m); jf = pathlib.Path(__file__).resolve().parents[2] / f'assets/models/{name}.json'; d = json.loads(jf.read_text())
        # fx: это не зверь, тренировочный ремень, ступни и три лишние окраски ему не нужны
        for k in ('gait', 'feet', 'low', 'wing'): d.pop(k, None)
        d['fx'] = True; jf.write_text(json.dumps(d, ensure_ascii=False, indent=1))
    else:
        out = os.environ.get('OUT', 'out/sculpt'); os.makedirs(out, exist_ok=True); m.objects(); render(f'{out}/{name}.png', 30, 24, (900, 620))
