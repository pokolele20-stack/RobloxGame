"""Следы на дороге для всех миров: форма общая, материал свой. Наборы kit_trace_<мир>.py зовут kit(мир, буква).
Настоящей ямы в дороге нет: след это невысокий край с дном чуть выше плиты, ступня и полоз утоплены в него. Перед в -Y, пол z = 0.
tip сход колеи на нет, длина 1,5. rut, skid, grow, taper куски колеи длиной 4 (сетка 4,4, концы сходятся встык): узкий, широкий с валом слева (+X), переход от узкого к широкому и обратно, к полозу. dent вмятина на посадке.
paw, hoof, claw, pad, tent, foot, fist отпечатки: лапа, раздвоенное копыто, три пальца, круглая ступня, щупальце, стопа и кулак йети. Код тянет их под ступню.
Как след исчезает, решает src/client/Trace.luau, но форма ему помогает: у лавы дно лежит ниже края и гаснет, стоит следу чуть осесть, у пустоты кольца расходятся."""
import types
from ob_kit import *

SKIRT = -.2  # край колеи уходит вниз: за приподнятым полозом под ней не видно щели
def paint(m, q, col, g='pit'):
    q = np.array(q, float)
    if g == 'pit' and np.cross(q[1] - q[0], q[2] - q[0])[2] < 0: q = q[::-1]  # рельеф низкий, все его грани смотрят вверх
    if np.linalg.norm(np.cross(q[1] - q[0], q[2] - q[0])) > 1e-6: m.t.append([col, q, [{'Body': 1.0}] * 3, g])
def quad(m, a, b, e, f, col): paint(m, (a, b, e), col); paint(m, (a, e, f), col)
def tent(m, x, y, r, h, col, turn=0, lean=(0, 0), n=3, z=0.0, stretch=1.0):
    """Осколок, ком земли, хвоинка: пирамидка на n граней, stretch вытягивает её вдоль turn."""
    t = math.radians(turn); P = []
    for j in range(n):
        a = TAU * j / n; u, v = r * math.cos(a) * stretch, r * math.sin(a); P.append(A(x + u * math.cos(t) - v * math.sin(t), y + u * math.sin(t) + v * math.cos(t), z))
    o = A(x + lean[0], y + lean[1], z + h)
    for j in range(n): paint(m, (P[j], P[(j + 1) % n], o), col if isinstance(col, str) else col[j % len(col)], 'bit')

def ball(m, x, y, r, cols=None, squash=.62, n=6): m.puff((x, y, 0), (r, r * .9, r * squash), cols, n, low=0, n=2, wob=.1, seed=abs(int(9 + x * 7 + y * 3)))

# Материал: edge ряды края снаружи внутрь (доля ширины от стенки, доля высоты), cols цвет каждого пояса и стенки, floor дно, jit рваность, bits(m, x, y, наружу, rnd) крошка на краю
def snow_bits(m, x, y, d, r): ball(m, x + d[0] * .5, y + d[1] * .5, r.uniform(.09, .15), ['Snow'])
def pine_bits(m, x, y, d, r):
    for _ in range(3): a = r.uniform(0, 360); tent(m, x + d[0] * r.uniform(0, .5) + r.uniform(-.2, .2), y + d[1] * r.uniform(0, .5) + r.uniform(-.2, .2), .035, .07, ('BarkL', 'Bark'), a, n=3, z=.07, stretch=7)
    tent(m, x + d[0] * .55, y + d[1] * .55, .11, .13, ('BarkD', 'Bark'), r.uniform(0, 90), n=4)
def crystal_bits(m, x, y, d, r):
    for _ in range(3): c = [('White', 'TealL', 'RockL'), ('PinkL', 'White', 'RockL'), ('TealL', 'White', 'Teal')][r.integers(3)]; k = r.uniform(.0, .55); tent(m, x + d[0] * k + r.uniform(-.14, .14), y + d[1] * k + r.uniform(-.14, .14), r.uniform(.07, .13), r.uniform(.14, .3), c, r.uniform(0, 120), (d[0] * .1, d[1] * .1))
def sand_bits(m, x, y, d, r): ball(m, x + d[0] * .75, y + d[1] * .75, r.uniform(.05, .08), ['Sand'], .5, 5)
def candy_bits(m, x, y, d, r):
    ball(m, x + d[0] * .55, y + d[1] * .55, r.uniform(.12, .18), ['Cream'], .8, 7)
    a = r.uniform(0, 180); tent(m, x + d[0] * .3, y + d[1] * .3, .05, .09, ('Mint', 'Yel', 'Blue')[r.integers(3)], a, n=4, z=.14, stretch=2.6)
def lava_bits(m, x, y, d, r): a = math.degrees(math.atan2(d[1], d[0])); tent(m, x + d[0] * .35, y + d[1] * .35, r.uniform(.14, .22), r.uniform(.16, .26), ('Slate', 'Char', 'SlateD', 'Char'), a + r.uniform(-25, 25), (d[0] * .12, d[1] * .12), n=4)
def slime_bits(m, x, y, d, r): ball(m, x + d[0] * .35, y + d[1] * .35, r.uniform(.08, .16), ['Moss', 'MossL'], .95, 7)
def none(m, x, y, d, r): pass

# seam(m, a, b, наружу, ширина, высота, rnd): что стоит вдоль кромки между точками контура
def crystal_seam(m, a, b, d, w, h, r):
    L = np.linalg.norm(b - a)
    for i in range(max(1, int(L / .17 + r.uniform(0, 1)))):
        p = a + (b - a) * r.uniform(.02, .98) + d * w * r.uniform(0, .8); c = (('White', 'TealL', 'RockL'), ('PinkL', 'White', 'Rock'), ('White', 'PinkL', 'RockL'), ('TealL', 'Teal', 'RockL'))[r.integers(4)]; k = r.uniform(.6, 1.35)
        tent(m, p[0], p[1], .075 * k + .02, max(.14, h * 1.05) * k, c, r.uniform(0, 120), (d[0] * .1 * k, d[1] * .1 * k))
def lava_seam(m, a, b, d, w, h, r):
    L = np.linalg.norm(b - a); n = max(1, round(L / .75)); d3 = A(*d, 0); f = lambda p, z: A(p[0], p[1], z)
    for i in range(n):
        g = min(.05, L / n * .14); u0, u1 = i / n + g / L, (i + 1) / n - g / L; z = h * r.uniform(.75, 1.2); k = w * r.uniform(.75, 1.1); e = r.uniform(-.06, .06) * w; q0, q1 = a + (b - a) * u0, a + (b - a) * u1; top = ('Slate', 'CharL', 'SlateD', 'Char')[r.integers(4)]
        A0, A1, B0, B1 = f(q0 + d * .02, z), f(q1 + d * .02, z * r.uniform(.8, 1)), f(q0 + d * (k + e), z * .28), f(q1 + d * (k - e), z * .28)
        for q in ((A0, A1, B1), (A0, B1, B0)): paint(m, q, top)
        for q0, q1, c in ((A0, A1, 'SlateD'), (B0, B1, 'Char'), (A0, B0, 'Char'), (A1, B1, 'SlateD')):
            lo = (f(q0, .02), f(q1, .02)); o = (A0 + A1 + B0 + B1) / 4
            for q in ((q0, q1, lo[1]), (q0, lo[1], lo[0])):
                q = np.array(q)
                if np.cross(q[1] - q[0], q[2] - q[0]) @ (q.mean(0) - o) < 0: q = q[::-1]
                paint(m, q, c, 'bit')
def pine_seam(m, a, b, d, w, h, r):
    L = np.linalg.norm(b - a)
    for i in range(max(1, int(L / .24 + r.uniform(0, 1)))):
        p = a + (b - a) * r.uniform(0, 1) + d * w * r.uniform(.05, .6); k = r.uniform(.8, 1.5); tent(m, p[0], p[1], .055, .1 + h * .75 * k, (('PineL', 'Moss', 'Pine'), ('Moss', 'Lime', 'PineL'))[r.integers(2)], r.uniform(0, 120), (d[0] * .16 * k, d[1] * .16 * k), z=.02)
    if r.uniform() < min(.8, L): p = a + (b - a) * r.uniform(0, 1) + d * w * r.uniform(-.2, .8); tent(m, p[0], p[1], .03, .05, ('BarkL', 'Wood2'), r.uniform(0, 180), n=3, z=max(.1, h * .8), stretch=8)
def slime_seam(m, a, b, d, w, h, r):
    if r.uniform() < .3 * np.linalg.norm(b - a) + .06: p = a + (b - a) * r.uniform(0, 1) - d * w * r.uniform(.2, .8); ball(m, p[0], p[1], r.uniform(.07, .13), ['Moss', 'MossL'], 1.5, 6)

# low: на какой высоте дно
MAT = {
    'snow': dict(edge=((1, 0), (.55, 1), (.16, .92)), cols=('Snow', 'Snow', 'SnowB'), floor='SnowD', jit=.22, bits=snow_bits, seam=None, low=.12),
    'pine': dict(edge=((1, 0), (.6, .5), (.1, .75)), cols=('Moss', 'PineL', 'BarkD'), floor='BarkD', jit=.5, bits=pine_bits, seam=pine_seam, low=.1),
    'crystal': dict(edge=((1, 0), (.5, .3), (.1, .36)), cols=('PinkL', 'White', 'RockL'), floor='RockL', jit=.35, bits=none, seam=crystal_seam, low=.07),
    'desert': dict(edge=((1.25, 0), (.6, .5), (.34, .52), (-.16, .32)), cols=('Sand', 'Sand', 'SandM', 'SandM'), floor='SandD', jit=.12, bits=sand_bits, seam=None, low=.06),
    'candy': dict(edge=((.86, 0), (.84, .55), (.56, 1), (.2, .85)), cols=('Cream', 'Cream', 'Cream', 'PinkD'), floor='Pink', jit=.05, bits=candy_bits, seam=None, low=.1),
    'lava': dict(edge=((.95, 0), (.2, .12)), cols=('Char', 'RedD'), floor='RedD', jit=.1, bits=none, seam=lava_seam, low=.045),
    'shroom': dict(edge=((.62, 0), (.36, .7), (.12, 1.15)), cols=('Moss', 'MossL', 'MossD'), floor='MossD', jit=.1, bits=slime_bits, seam=slime_seam, low=.1),
    'space': dict(edge=((1.5, 0), (1.34, .55), (1.16, .06), (.62, .06), (.44, .8), (.2, .1)), cols=('Rock', 'RockD', 'RockD', 'Rock', 'RockL', 'Navy'), floor='Navy', jit=.03, bits=none, seam=None, low=.05),
}

def make(name):
    """Помощники лепки для материала name: S.pit и S.groove."""
    M = types.SimpleNamespace(**MAT[name]); low = M.low
    def pit(m, P, h=.2, rim=.2, seed=1, bits=2):
        """Вмятина по контуру P. h высота края, rim его ширина, bits сколько крошки."""
        if area(P) < 0: P = P[::-1]
        P = np.array(P, float); c = P.mean(0); n = len(P); r = np.random.default_rng(abs(seed) + 5); w = 1 + M.jit * r.uniform(-1, 1, n)
        d = P - c; L = np.linalg.norm(d, axis=1, keepdims=True); d = d / L
        E, C = (M.edge, M.cols) if name != 'space' or rim > .18 else (((.8, 0), (.44, .8), (.2, .1)), ('Rock', 'RockL', 'Navy'))  # у мелких пальцев кольцо одно
        R = [[A(*(P[j] + d[j] * rim * k * (w[j] if k > .5 else 1)), h * z * (w[j] if z else 1)) for j in range(n)] for k, z in E] + [[A(*(P[j] - d[j] * min(.08, L.min() * .3)), low) for j in range(n)]]
        for i, col in enumerate(C):
            for j in range(n): k = (j + 1) % n; quad(m, R[i][j], R[i][k], R[i + 1][k], R[i + 1][j], col)
        flat(m, [(p[0], p[1]) for p in R[-1]], M.floor, low, 'pit')
        for j in range(n if M.seam else 0): k = (j + 1) % n; M.seam(m, P[j], P[k], unit(A(*(d[j] + d[k])))[:2], rim, h, r)
        for j in r.permutation(n)[:bits]: M.bits(m, P[j][0], P[j][1], d[j] * rim, r)
    def groove(m, wide, left, right, seed, bits=(), Y=None, deep=None):
        """Кусок колеи: left и right высота и ширина края по точкам длины, от зада к переду. bits: (точка, сторона) где лежит крошка. deep: высота дна по точкам."""
        Y = np.linspace(2.2, -2.2, len(wide)) if Y is None else Y; deep = deep or [low] * len(Y); G = []; r = np.random.default_rng(seed); e = M.edge
        for i, y in enumerate(Y):
            a, (hl, bl), (hr, br) = wide[i] / 2, left[i], right[i]
            G.append([A(-a - bl * k, y, hl * z or SKIRT) for k, z in e] + [A(-a + min(.06, a * .3), y, deep[i]), A(a - min(.06, a * .3), y, deep[i])] + [A(a + br * k, y, hr * z or SKIRT) for k, z in e[::-1]])
        c = [*M.cols, M.floor, *M.cols[::-1]]
        for i in range(len(G) - 1):
            for j in range(len(c)): quad(m, G[i][j], G[i][j + 1], G[i + 1][j + 1], G[i + 1][j], c[j])
        for i in range(len(G) - 1 if M.seam else 0):
            for s, B in ((-1, left), (1, right)): M.seam(m, A(s * wide[i] / 2, Y[i]), A(s * wide[i + 1] / 2, Y[i + 1]), A(s, 0), (B[i][1] + B[i + 1][1]) / 2, (B[i][0] + B[i + 1][0]) / 2, r)
        for i, s in bits:
            h, b = (left, right)[s > 0][i]; M.bits(m, s * (wide[i] / 2 + b * .1), Y[i], A(s * b, 0), r)
    return types.SimpleNamespace(M=M, pit=pit, groove=groove, name=name)

def oval(x, y, rx, ry, n=8, turn=0, tail=0):
    """Овал; tail вытягивает передний край в коготь."""
    t = math.radians(turn); out = []
    for j in range(n):
        a = TAU * j / n - math.pi / 2; u, v = rx * math.cos(a), ry * math.sin(a) - (tail if j == 0 else 0); out.append((x + u * math.cos(t) - v * math.sin(t), y + u * math.sin(t) + v * math.cos(t)))
    return out

E, F = (.24, .42), (.6, .82)      # край на стыке: малый и вал заноса
NAR, WID = .66, 1.24              # ширина дна
def shapes(K, S, p):
    """Все следы мира в набор K, имена tr<p>_<форма>."""
    def add(name):
        def on(f): f.__name__ = f'tr{p}_{name}'; return K.prop(f)
        return on
    pit, groove = S.pit, S.groove
    @add('rut')
    def _(m): groove(m, [NAR] * 7, [E, (.3, .52), (.22, .42), (.33, .56), (.24, .44), (.28, .48), E], [E, (.22, .4), (.32, .54), (.25, .46), (.31, .52), (.22, .4), E], 1, ((1, -1), (4, 1)))
    @add('skid')
    def _(m): groove(m, [WID] * 7, [E, (.22, .4), (.27, .44), (.21, .4), (.27, .45), (.22, .4), E], [F, (.52, .76), (.68, .92), (.55, .8), (.7, .94), (.54, .78), F], 2, ((1, 1), (3, 1), (5, 1), (4, -1)))
    ramp = lambda a, b, bump: [tuple(np.array(a) * (1 - u) + np.array(b) * u + (np.array(q) if 0 < i < 6 else 0)) for i, (t, q) in enumerate(zip(np.linspace(0, 1, 7), bump)) for u in [t * t * (3 - 2 * t)]]
    wide = lambda a, b: [a + (b - a) * t * t * (3 - 2 * t) for t in np.linspace(0, 1, 7)]; B = [(0, 0), (.03, .04), (-.02, -.02), (.04, .05), (-.02, 0), (.02, .03), (0, 0)]
    @add('grow')
    def _(m): groove(m, wide(NAR, WID), [E] * 7, ramp(E, F, B), 3, ((3, 1), (5, 1)))
    @add('taper')
    def _(m): groove(m, wide(WID, NAR), [E] * 7, ramp(F, E, B), 4, ((1, 1), (3, 1)))
    # Сход на нет: длина 1,5, дно поднимается к дороге, края сходятся и уходят под неё
    @add('tip')
    def _(m): groove(m, [NAR, NAR, .56, .4, .2, .03], [E, (.24, .42), (.2, .37), (.14, .28), (.07, .17), (.012, .08)], [E, (.25, .42), (.19, .36), (.13, .29), (.07, .17), (.012, .08)], 5, (), [.95, .75, .35, -.08, -.48, -.78], [S.M.low] * 2 + [S.M.low * k for k in (.85, .55, .2, -.3)])
    @add('dent')
    def _(m):
        for s in (1, -1): pit(m, [(s * 1.83 + x, y) for x, y in ((-.5, -3.3), (0, -4.1), (.5, -3.3), (.62, -1), (.62, 1.6), (.45, 3.3), (-.45, 3.3), (-.62, 1.6), (-.62, -1))], .42, .62, 3 + s, 5)
        r = np.random.default_rng(7)
        for s in (1, -1):
            for x, y, d in ((3.1, -3.3, (.5, -.7)), (3.4, -1.3, (.8, -.2)), (3.2, .8, (.8, .1)), (2.5, -4.8, (.3, -.9))): splash(m, S, s * x, y, (s * d[0], d[1]), r)
        splash(m, S, 0, -4.2, (0, -1), r)
    @add('paw')
    def _(m):
        pit(m, [(0, -.12), (.4, .06), (.52, .5), (.26, .82), (-.26, .82), (-.52, .5), (-.4, .06)], .2, .24, 2, 2)
        for x, y, t in ((.62, -.18, 24), (.24, -.55, 8), (-.24, -.55, -8), (-.62, -.18, -24)): pit(m, oval(x, y, .17, .24, 7, t, .2), .16, .15, int(9 + x * 9), 0)
    @add('hoof')
    def _(m):
        for s in (1, -1): pit(m, [(s * x, y) for x, y in ((.1, -.86), (.3, -.92), (.55, -.4), (.62, .2), (.5, .66), (.24, .74), (.12, .2))], .22, .2, 4 + s, 1)
    @add('claw')
    def _(m):
        # один контур на всю лапу: четыре отдельных пальца в середине слипались в кашу
        P = []; T = ((-.7, 1.02), (0, 1.22), (.7, 1.02), (math.pi, .66)); at = lambda a, l, s=0: (l * math.sin(a) + s * math.cos(a), .18 - l * math.cos(a) + s * math.sin(a))
        for i, (a, l) in enumerate(T):
            P += [at(a, l * .55, -.17), at(a, l * .88, -.1), at(a, l), at(a, l * .88, .1), at(a, l * .55, .17)]
            b = T[(i + 1) % 4][0] + (TAU if i == 3 else 0); P.append(at((a + b) / 2, .3 if abs(b - a) < 1 else .24))
        pit(m, P, .16, .13, 21, 2)
    @add('pad')
    def _(m):
        pit(m, oval(0, 0, .8, .86, 12), .24, .26, 9, 4)
        for x, y in ((.46, -.82), (0, -.98), (-.46, -.82)): pit(m, oval(x, y, .17, .13, 6), .15, .1, int(30 + x * 9), 0)
    @add('tent')
    def _(m):
        # щупальце шлёпнуло и утекло: дуга, которая тоньшает к концу, вдоль неё ямки присосок
        T = np.linspace(0, 1, 9); C = [A(.62 * math.sin(2.4 * t) - .3, 1.3 - 2.5 * t) for t in T]; W = [.34 * (1 - .72 * t) for t in T]; N = [unit(A(*(C[min(8, i + 1)] - C[max(0, i - 1)]))) for i in range(9)]
        L = [C[i] + A(-N[i][1], N[i][0]) * W[i] for i in range(9)]; Q = [C[i] - A(-N[i][1], N[i][0]) * W[i] for i in range(9)]; e = S.M.edge; low = S.M.low; G = []
        for i in range(9):
            d = A(-N[i][1], N[i][0]); k = .24 * (1 - .4 * T[i]); h = .24 * (1 - .35 * T[i]); z3 = lambda p, z: A(p[0], p[1], z)
            G.append([z3(Q[i] - d * k * a, h * z) for a, z in e] + [z3(Q[i] + d * .05, low), z3(L[i] - d * .05, low)] + [z3(L[i] + d * k * a, h * z) for a, z in e[::-1]])
        c = [*S.M.cols, S.M.floor, *S.M.cols[::-1]]
        for i in range(8):
            for j in range(len(c)): quad(m, *((G[i][j + 1], G[i][j], G[i + 1][j], G[i + 1][j + 1])), c[j])
        for i in (1, 3, 5): pit(m, oval(*C[i][:2], W[i] * .36, W[i] * .36, 6), .16, W[i] * .3, 12 + i, 0)
    @add('foot')
    def _(m):
        pit(m, [(.12, -.42), (.44, -.3), (.5, .1), (.36, .62), (.14, .86), (-.16, .84), (-.36, .5), (-.46, 0), (-.4, -.32)], .3, .2, 6, 3)
        for x, y, r in ((.42, -.58, .15), (.2, -.74, .13), (-.02, -.78, .13), (-.23, -.72, .12), (-.42, -.58, .11)): pit(m, oval(x, y, r, r * 1.25, 7, -x * 40, .07), .24, .12, int(40 + x * 20), 0)
        r = np.random.default_rng(3)
        for x, y, d in ((.72, -.3, (1, -.2)), (.66, .4, (.9, .3)), (-.7, -.2, (-1, 0)), (-.6, .55, (-.8, .5)), (.1, 1.0, (0, 1))): splash(m, S, x, y, d, r, .34)
    @add('fist')
    def _(m):
        for x, y in ((.54, -.1), (.19, -.28), (-.19, -.28), (-.54, -.1)): pit(m, oval(x, y, .2, .4, 7), .28, .14, int(60 + x * 20), 0)
        r = np.random.default_rng(5)
        for x, y, d in ((.86, .1, (1, 0)), (-.86, .1, (-1, 0)), (.35, .5, (.3, 1)), (-.4, .46, (-.3, 1))): splash(m, S, x, y, d, r, .3)
    # Комья из-под полоза и от встряхивания
    if S.name != 'snow':
        c = {'pine': ('Bark', 'BarkD', 'Moss'), 'crystal': ('White', 'TealL', 'PinkL'), 'desert': ('Sand', 'SandM', 'Sand'), 'candy': ('Cream', 'Pink', 'Cream'), 'lava': ('Slate', 'SlateD', 'Char'), 'shroom': ('MossL', 'Moss', 'Moss'), 'space': ('RockL', 'Rock', 'RockD')}[S.name]
        @add('bit')
        def _(m):
            if S.name in ('crystal', 'lava', 'pine', 'space'): m.stone((0, 0, .5), (.5, .42, .4), lambda n0, n: c[0] if n[2] > .3 else c[1] if n[0] > 0 else c[2], 5, 10, flat=-.9, group='rock')
            else: orb(m, (0, 0, .5), (.46, .42, .42), lambda d, n: c[1] if d[2] < -.45 else c[0], 2, group='round')

def splash(m, S, x, y, d, r, k=.9):
    """Выплеск за краем вмятины: чем брызгает этот материал. d куда летело, k размер."""
    n = S.name; a = math.degrees(math.atan2(d[1], d[0])); d = unit(A(*d))[:2]
    if n == 'snow': m.puff((x, y, -.05), (k * r.uniform(.8, 1), k * .6, k * r.uniform(.75, .95)), ['SnowB', 'Snow'], 7, (0, 0, a - 90), border=(1,), low=.05, n=2, wob=.14, seed=int(90 * abs(x) + 9 * abs(y)))
    elif n == 'desert': m.puff((x, y, -.05), (k * 1.1, k * .8, k * .42), ['Sand'], 7, (0, 0, a - 90), low=.05, n=2, wob=.1, seed=int(90 * abs(x)))
    elif n == 'candy':
        for i in range(3): q = .3 * i * k + .1; ball(m, x + d[0] * q * 1.5 + r.uniform(-.1, .1), y + d[1] * q * 1.5 + r.uniform(-.1, .1), k * (.42 - .1 * i), ['Cream' if i % 2 else 'Pink'], .7, 8)
    elif n == 'shroom':
        for i in range(3): q = .35 * i * k + .1; ball(m, x + d[0] * q * 1.5, y + d[1] * q * 1.5, k * (.4 - .1 * i), ['MossL' if i % 2 else 'Moss'], .9, 7)
    elif n == 'space':
        for i in range(2): q = .5 * i * k; b = [(x + d[0] * q + k * (.5 + .1 * i) * math.cos(t) * .35 * d[0] - k * (.6 - .2 * i) * math.sin(t) * d[1], y + d[1] * q + k * .35 * math.cos(t) * d[1] + k * (.6 - .2 * i) * math.sin(t) * d[0]) for t in np.linspace(0, TAU, 9)[:-1]]; pit_ring(m, b, k * .1)
    else:
        c = {'pine': (('BarkD', 'Bark', 'Moss', 'Bark'), 4, .5), 'crystal': (('White', 'TealL', 'RockL'), 3, 1.0), 'lava': (('Slate', 'Char', 'SlateD', 'CharL'), 4, .62)}[n]
        for i in range(4): q = r.uniform(-.4, .5) * k; e = r.uniform(-.45, .45) * k; h = k * r.uniform(.5, 1) * c[2]; tent(m, x + d[0] * q - d[1] * e, y + d[1] * q + d[0] * e, k * r.uniform(.2, .32), h, c[0], a + r.uniform(-40, 40), (d[0] * h * .5, d[1] * h * .5), c[1])
def pit_ring(m, P, h):
    """Волна кольцом: гребень без дна."""
    if area(P) < 0: P = P[::-1]
    P = np.array(P); c = P.mean(0); n = len(P); f = lambda k, z: [A(*(c + (p - c) * k), z) for p in P]; R = [f(1.12, 0), f(1, h), f(.86, 0)]
    for i, col in enumerate(('RockD', 'Rock')):
        for j in range(n): k = (j + 1) % n; quad(m, R[i][j], R[i][k], R[i + 1][k], R[i + 1][j], col)

def kit(name, p, more=None):
    W = world(name); K = W.K; K.id = 'kit_trace_' + name; S = make(name); shapes(K, S, p)
    if more: more(K, S)
    K.done()
