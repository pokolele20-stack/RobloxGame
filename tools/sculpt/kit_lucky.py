"""Счастливые яйца: обычное яйцо мира из kit_eggs.py и живая добавка. Обычные яйца здесь не меняются, их функции вызываются как есть.
Три замысла на выбор, у каждого один общий признак на все миры и одна вещь от своего мира:
а  «Удрало»: у яйца выросли золотые куриные ноги. Снежное встало на лыжи, лавовое отрастило хвост с огнём.
б  «Подглядывает»: макушка откинута, из-под неё смотрят два глаза, золотые лапы держатся за край. У снежного висят пушистые уши, у лавового хвост с огнём пробил бок.
в  «Наседка»: на огромном яйце сидит золотая курица и обнимает его крыльями. Снежная в наушниках, у лавовой горит хвост.
Добавки сидят на своих узлах, чтобы игра могла их двигать. Перед в -Y, пол z = 0."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import lib; _old = getattr(lib, 'kit_export', None); lib.kit_export = lambda K: None
import kit_eggs as E; lib.kit_export = _old
from kit_eggs import *
from split import cut

K = Kit('lucky', E.K.colors); K.look = 'kit_eggs'; make = K.make
def ready(name, f, nodes):
    m = make(name, f, nodes); m.lit = lambda v: .62 if name[-1] == 'a' and v[2] < LIFT + .3 or name[-1] == 'v' and v[2] > 5.4 else .7 if name[-1] == 'b' and v[1] < -1.2 and abs(v[0]) < 1.6 and 4.3 < v[2] < 5.9 else 0     # ноги под яйцом, грудка под крыльями и глаза под крышкой иначе запекаются тёмными
    for t in m.t: t[1] = t[1].copy(); t[1][:, 2] = np.maximum(t[1][:, 2], 0)
    return hidden(m, floor=False)
K.make = ready

mid = lambda t: t[1].mean(0)
def drop(m, f): m.t = [t for t in m.t if not f(t)]
def islands(T):
    """Отдельные детали: списки номеров треугольников, которые держатся общими точками."""
    p = list(range(len(T))); seen = {}
    def root(i):
        while p[i] != i: i = p[i]
        return i
    for i, t in enumerate(T):
        for v in t[1]: k = tuple(np.round(v, 3)); p[root(i)] = root(seen.setdefault(k, i))
    out = {}
    for i in range(len(T)): out.setdefault(root(i), []).append(i)
    return list(out.values())

def ribbon(m, path, w, t, color, bone):
    """Полоса постоянной толщины вдоль пути в плоскости YZ: лыжа."""
    P = [A(*p) for p in path]; R = []
    for i, p in enumerate(P):
        d = unit(P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]); n = np.cross(d, A(1, 0, 0)); k = .55 if i == len(P) - 1 else 1; R.append([p + A(x * w * k, 0, 0) + n * z * t for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    m.loft(R, [color], [{bone: 1.0}] * len(R), 'ski', mirror=False)

# ---------- а: ноги ----------
LIFT = 1.75
def leg(m, s, hip, foot, pitch, yaw):
    """Куриная нога: толстая голень, три больших пальца вперёд и шпора назад."""
    b = 'LegL' if s > 0 else 'LegR'; f = A(*foot); h = A(*hip); n0 = len(m.t)
    m.turned([(.95, h[2] + .55), (1.0, h[2] - .1, 0, .06), (.42, h[2] - .72, .06)][::-1], ['Gold'], 8, 'round_leg', b); m.turn(n0, at=(h[0], h[1], 0)); m.cyl(h, f + A(0, 0, .3), .46, .4, 'Gold', 5, bone=b); n1 = len(m.t)
    for a, l, w in ((-38, 1.35, .38), (0, 1.65, .42), (38, 1.35, .38)):
        d = A(math.sin(math.radians(a)), -math.cos(math.radians(a)), 0); m.lock([f + A(0, .1, .34), f + d * l * .6 + A(0, 0, .5), f + d * l + A(0, 0, .2)], w, .34, (0, 0, 1), ['Gold', 'Gold'], b, 'round_toe', n=3, sides=5, border=.86, prof=lambda s: .75 if s < .2 else 1.1 if s < .5 else .8, mirror=False)
    m.lock([f + A(0, 0, .32), f + A(0, .4, .4), f + A(0, .75, .16)], .24, .24, (0, 0, 1), ['Gold'], b, 'toe', n=2, sides=4, w0=1, mirror=False)
    m.turn(n1, (pitch, 0, yaw), about=f)

def fire_tail(m, h):
    """Хвост жильца лавового яйца: пробил скорлупу сбоку, на конце огонь. h насколько яйцо поднято."""
    m.pipe([(1.0, 1.2, h + 1.3), (3.0, 2.0, h - .6 if h else .3), (5.0, 1.4, h - .6 if h else .1), (4.3, 1.2, h + 2.0)], lambda s: .72 * (1 - s) + .2 * s, ['Obs2'], 'Tail', 'tail', n=4, sides=5, tip=False, mirror=False)
    m.flame((4.33, 1.24, h + 1.8), 2.0, .75, [(.4, 'GlowFire'), (2, 'Orange')], sway=(.35, 0), sides=5, n=4, bone='Flame')

NA = {'LegL': (.95, 0, 2.2), 'LegR': (-.95, 0, 2.2)}
@K.prop(nodes=NA)
def egg_lucky_snow_a(m):
    """Снежное на лыжах: выскочило из своего сугроба и поехало само."""
    E.egg_snow(m); drop(m, lambda t: t[3] == 'hard' or t[3] == 'crystal' and mid(t)[2] < 2); m.turn(0, (-7, 5, 0), (0, 0, LIFT), about=(0, 0, 2.3))
    for s, y in ((1, -.35), (-1, .1)):     # тормозит плугом: носки вместе, пятки врозь
        x = s * 1.3; leg(m, s, (s * .95, -.1, LIFT + .55), (x, y, .2), 0, -13 * s); n0 = len(m.t); ribbon(m, [(x, y + 1.9, .1), (x, y - 1.9, .1), (x, y - 2.5, .32), (x, y - 2.75, 1.0)], .46, .1, 'Red', 'LegL' if s > 0 else 'LegR'); m.turn(n0, (0, 0, -13 * s), about=(x, y, 0))

@K.prop(nodes={**NA, 'Tail': (1.4, 1.3, 3.0), 'Flame': (4.3, 1.3, 4.0)})
def egg_lucky_lava_a(m):
    """Лавовое с хвостом: удирает вприпрыжку, хвост огнём держит равновесие."""
    E.egg_lava(m); m.turn(0, (-7, 5, 0), (0, 0, LIFT), about=(0, 0, 2.3)); leg(m, 1, (.95, -.1, LIFT + .5), (1.2, -.9, .3), -26, 8); leg(m, -1, (-.95, .1, LIFT + .5), (-1.15, .5, 0), 0, -8); fire_tail(m, LIFT)

# ---------- б: подглядывает ----------
def peek(m, zc, face_, rim, ears, paw=50, open_=40, solid=()):
    """Откидывает макушку выше zc назад на петле и сажает в щель жильца. solid: группы, которые режутся плоскостью, остальное уходит в крышку целыми деталями."""
    o, n = A(0, 0, zc), A(0, 0, 1.0); hinge = (0, 1.5, zc); whole = [t for t in m.t if t[3] not in solid]; m.t = [t for t in m.t if t[3] in solid]
    cut(m, list(range(len(m.t))), o, n); lid = [t for t in m.t if mid(t)[2] > zc]; body = [t for t in m.t if mid(t)[2] <= zc]
    for g in islands(whole): T = [whole[i] for i in g]; (lid if np.mean([mid(t)[2] for t in T]) > zc else body).extend(T)
    m.t = body; N = 11; r = [EGG.at(360 * j / N, zc, .16) for j in range(N)]
    for j in range(N): k = (j + 1) % N; q = [r[j], r[k], r[k] * A(.7, .7, 1), r[j] * A(.7, .7, 1)]; face(m, rim, q, A(0, 0, 1), 'rim')
    n0 = len(m.t); m.t += lid; face(m, 'Night', [p * A(.99, .99, 1) for p in r], A(0, 0, -1), 'lidin'); m.on(n0, 'Cap'); m.turn(n0, (-open_, 0, 0), (0, 0, .12), about=hinge)
    m.puff((0, 0, zc - .1), (1.45, 1.4, 1.35), [face_], sides=9, low=-.05, n=2, bone='Head', group='round')
    for s in (1, -1):
        c = A(s * .74, -1.0, zc + .82); R = (90, 0, s * 10); k = .8
        m.lathe([(k, 0), (k * .8, k * .58), (0, k * .92)], ['Snow'], at=c, rot=R, sides=9, bone='Head', group='round_eye')
        q = [A(x, y, 0) for x, y in ngon(8, .45)]; RR = rotm(*R); D = RR @ A(0, 0, 1); off = c + D * k * .97 + A(-s * .04, 0, -.06)
        for col, kk, dx, dz, up in (('Night', 1, 0, 0, 0), ('Snow', .36, .12, .13, .03)): face(m, col, [off + RR @ (p * kk) + A(dx, 0, dz) + D * up for p in q[::1 if col == 'Night' else 2]], D, 'pupil', 'Head')
        # лапа держится за край
        P, Nn, X, Y = EGG.frame(s * paw, zc); b = 'PawL' if s > 0 else 'PawR'
        for x, l in ((-.36, .8), (.36, .8)): m.lock([P + X * x - Nn * .5 + A(0, 0, .15), P + X * x * 1.1 + Nn * .45 + A(0, 0, .38), P + X * x * 1.25 + Nn * .42 - A(0, 0, l)], .4, .34, tuple(Nn), ['Gold', 'Gold'], b, 'round_paw', n=3, sides=5, border=.88, prof=lambda s: 1 if s < .7 else .74, mirror=False)
        ears(m, s, zc)

NB = {'Cap': (0, 1.5, 4.2), 'Head': (0, 0, 4.0), 'PawL': (1.0, -1.3, 4.2), 'PawR': (-1.0, -1.3, 4.2), 'EarL': (1.3, 0, 4.7), 'EarR': (-1.3, 0, 4.7)}
def ear_snow(m, s, zc):
    b = 'EarL' if s > 0 else 'EarR'; m.lock([(s * 1.0, -.3, zc + .6), (s * 3.0, -.4, zc + 2.0), (s * 2.9, -.5, zc - .9)], .66, .28, (0, -1, 0), ['Snow', 'Ice'], b, 'round_ear', n=3, sides=5, border=.67, w0=.6, peak=.6, mirror=False)
def no_ear(m, s, zc): pass

@K.prop(nodes=NB)
def egg_lucky_snow_b(m):
    """Из-под снежной шапки подглядывает кто-то пушистый с висячими ушами."""
    E.egg_snow(m); drop(m, lambda t: t[3] == 'mark' and mid(t)[1] > 1.2); peek(m, 4.2, 'Navy', 'Snow', ear_snow, solid=('shell', 'drape'))

@K.prop(nodes={**NB, 'Tail': (1.6, 1.2, 1.6), 'Flame': (4.3, 1.2, 2.3)})
def egg_lucky_lava_b(m):
    """Крышка из горящих плит приоткрыта, а хвост с огнём не поместился и пробил бок."""
    E.egg_lava(m); drop(m, lambda t: t[3] == 'flame' and mid(t)[1] > (.02 if t[0] == 'GlowFire' else .35)); peek(m, 4.2, 'Red', 'GlowFire', no_ear, solid=('shell',)); fire_tail(m, 0)

# ---------- в: наседка ----------
def hen(m, z, wing=62, wz=-1.7):
    """Курица меньше яйца, на котором сидит. Крылья накрывают плечи яйца."""
    o = A(0, .1, z); n0 = len(m.t)
    m.blob(lambda b: (b.ball('Body', (0, .1, .7), (1.55, 1.6, 1.05)), b.limb('Body', (0, 1.0, .95), (0, 2.1, 1.9), .6, .25, .6)), 'Gold', (-2, -2, -.6), (2, 2.8, 2.6), .14, 60, 'round_hen', 'Hen'); n1 = len(m.t)
    m.puff((0, -.6, 1.65), (1.02, .98, .98), ['Gold'], sides=9, low=-.6, n=3, bone='HenHead', group='round_h')
    m.lock([(0, -1.45, 1.75), (0, -1.85, 1.72), (0, -2.2, 1.45)], .32, .24, (0, 0, 1), ['Orange'], 'HenHead', 'beak', n=2, sides=4, w0=1, mirror=False)
    for y, h, l in ((-1.05, 2.42, .6), (-.5, 2.5, .85)): m.lock([(0, y, h), (0, y, h + l * .6), (0, y + .15, h + l)], .3, .2, (1, 0, 0), ['Red'], 'HenHead', 'comb', n=2, sides=4, w0=.9, peak=.5, mirror=False)
    for s in (1, -1):
        c, R = A(s * .5, -1.32, 1.9), (90, 0, s * 26); RR = rotm(*R); D = RR @ A(0, 0, 1)
        m.lathe([(.42, 0), (.35, .18), (0, .26)], ['Snow'], at=c, rot=R, sides=8, bone='HenHead', group='round_eye'); face(m, 'Night', [c + D * .26 + RR @ A(x - s * .08, y - .02, 0) for x, y in ngon(6, .23)], D, 'pupil', 'HenHead')
        b = 'WingL' if s > 0 else 'WingR'; a = math.radians(wing); d = A(s * math.sin(a), -math.cos(a), 0); t = A(-s * math.cos(a), -math.sin(a), 0) * -1
        for k, (u, l) in enumerate(((-.5, .8), (0, 1.0), (.5, .85))): m.lock([d * .7 + A(0, 0, 1.15), d * 2.1 + t * u * .8 + A(0, 0, .9), d * 2.75 + t * u * 1.9 + A(0, 0, wz * l)], .5, .2, tuple(d + A(0, 0, .5)), ['Gold', 'Cream', 'Cream'], b, 'round_w', n=4, sides=4, border=[.62, .9], prof=lambda s: .7 if s < .1 else 1 if s < .7 else .62, mirror=False)
    m.turn(n0, (0, 0, 14), tuple(o))

NC = {'Hen': (0, .1, 5.4), 'HenHead': (0, -.6, 6.6), 'WingL': (.7, -.3, 6.4), 'WingR': (-.7, -.3, 6.4), 'Tail': (0, 1.6, 6.8)}
@K.prop(nodes=NC)
def egg_lucky_snow_v(m):
    """Наседка в наушниках сидит в снежной шапке."""
    E.egg_snow(m); drop(m, lambda t: t[3] == 'swirl' or t[3] == 'crystal' and mid(t)[2] > 4); hen(m, 5.3); n0 = len(m.t)
    for s in (1, -1): m.cyl((s * .85, -.55, 1.7), (s * 1.3, -.55, 1.7), .55, .45, 'Red', 8, bone='HenHead')
    m.pipe([(-1.1, -.55, 1.9), (-1.0, -.55, 3.1), (1.0, -.55, 3.1), (1.1, -.55, 1.9)], lambda s: .13, ['Navy'], 'HenHead', 'band', n=5, sides=4, tip=False); m.turn(n0, (0, 0, 14), (0, .1, 5.3))

@K.prop(nodes=NC)
def egg_lucky_lava_v(m):
    """Наседка сидит в костре на макушке, хвост давно горит, ей всё равно."""
    E.egg_lava(m); drop(m, lambda t: t[3] == 'flame' and t[0] == 'GlowFire'); F = [t for t in m.t if t[3] == 'flame']     # костёр раздвинут кругом, чтобы курица села в середину
    for q, a in zip(islands(F), (32, 0, None, None, -34, 180)):
        T = [F[i] for i in q]
        if a is None: drop(m, lambda t: any(t is u for u in T)); continue
        c = np.mean([mid(t) for t in T], 0); w = math.degrees(math.atan2(c[0], -c[1])); R = rotm(0, 0, a - w); b = math.radians(a)
        for t in T: t[1] = t[1] @ R.T + A(math.sin(b), -math.cos(b), 0) * 1.0 - A(0, 0, .15)
    hen(m, 4.9, wing=68); n0 = len(m.t)
    m.flame((0, 1.95, 1.6), 2.5, .8, [(.4, 'GlowFire'), (2, 'Orange')], sway=(-.3, .3), sides=5, n=4, bone='Tail'); m.turn(n0, (0, 0, 14), (0, .1, 4.9))

if __name__ == '__main__': K.done()
