"""Счастливые яйца: обычное яйцо мира из kit_eggs.py удрало из гнезда на своих ногах. Обычные яйца здесь не меняются, их функции вызываются как есть, макушка со знаками мира не тронута.
Общее у всех восьми: золотые куриные ноги с пухлыми штанинами, рост над землёй LIFT. Обувь и шутка у каждого мира свои:
снег        тормозит плугом на коротких красных лыжах;
лес         грибник: красные резиновые сапоги не по размеру, сбоку корзина с мухоморами;
кристаллы   сбежало с бала и потеряло туфельку: на одной ноге хрустальная с каблуком, другая босая;
пустыня     мумия: ноги в бинтах, сзади развевается размотавшийся конец;
конфеты     вместо тапок два пончика, чулки в красную полоску, как леденец;
лава        босиком по горячему, когти красные, хвост с огнём держит равновесие;
грибы       болото ядовитое, поэтому ласты, а на одной ласте уже вырос гриб;
космос      лунные сапоги великана, на верёвочке, как воздушный шарик, летит месяц.
Узлы одни на всех: Body, Cap макушка, LegL LegR (вращение в бедре), FootL FootR (в щиколотке, чтобы ступня стояла плоско), Tail вещь, которая догоняет (есть у леса, пустыни, лавы, космоса).
Двигает src/client/LuckyEgg.luau. В покое яйцо стоит прямо, обе подошвы на z = 0. Перед в -Y."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import lib; _old = getattr(lib, 'kit_export', None); lib.kit_export = lambda K: None
import kit_eggs as E; lib.kit_export = _old
from kit_eggs import *
from split import lid, pieces, bind
from mathutils.bvhtree import BVHTree

K = Kit('lucky', E.K.colors); K.look = 'kit_eggs'
LIFT = 1.75; HIP = (.95, 0, 2.3); ANKLE = (1.15, 0, .55)
mid = lambda t: t[1].mean(0)

def base(m, egg, ground=lambda t: False, trim=None):
    """Обычное яйцо на высоте ног. ground: что лежало на земле и осталось в гнезде (сугроб, грибы у ног). m.egg: оно же до подъёма и чистки, его режет shells.py."""
    egg(m); m.t = [t for t in m.t if not ground(t)]
    for t in m.t: t[1] = t[1].copy(); t[1][:, 2] = np.maximum(t[1][:, 2], 0)
    if trim: trim(m)
    m.egg = [list(t) for t in m.t]; hidden(m, floor=False); m.whole = [t[1] + A(0, 0, LIFT) for t in m.t]; m.id = m.id.replace('_lucky', ''); lid(m); m.id = m.id.replace('egg_', 'egg_lucky_'); m.turn(0, at=(0, 0, LIFT))
    q, a, b = m.bones['Cap']; m.bones['Cap'] = (q, a + A(0, 0, LIFT), b + A(0, 0, LIFT)); m.own = len(m.t)

def ready(name, f, nodes):
    m = Prop(name, K.colors, nodes); f(m); egg, m.t = m.t[:m.own], m.t[m.own:]
    for t in m.t: t[1] = t[1].copy(); t[1][:, 2] = np.maximum(t[1][:, 2], 0)
    hidden(m, floor=False); P = np.concatenate(m.whole + [t[1] for t in m.t]); m.t = egg + m.t
    m._bvh = BVHTree.FromPolygons(P.tolist(), [(i, i + 1, i + 2) for i in range(0, len(P), 3)]); m._lo, m._hi, m._sz = 0, P[:, 2].max(), np.linalg.norm(P.max(0) - P.min(0))
    m.lit = lambda v: .62 if v[2] < LIFT + .3 else 0; return m     # ноги под яйцом иначе запекаются коричневыми
K.make = ready
NODES = {'LegL': HIP, 'LegR': (-HIP[0], 0, HIP[2]), 'FootL': ANKLE, 'FootR': (-ANKLE[0], 0, ANKLE[2])}
def lucky(tail=None): return K.prop(nodes={**NODES, **({'Tail': tail} if tail else {})})

# ---------- ноги ----------
side_ = lambda s: 'L' if s > 0 else 'R'
def leg(m, s, shin=True, n=8):
    """Штанина и голень до щиколотки."""
    b = 'Leg' + side_(s); n0 = len(m.t); m.turned([(.42, HIP[2] - .72, .06), (1.0, HIP[2] - .1, 0, .06), (.95, HIP[2] + .55)], ['Gold'], n, 'round_leg', b); m.turn(n0, at=(s * HIP[0], 0, 0))
    if shin: m.cyl((s * HIP[0], 0, HIP[2]), (s * ANKLE[0], 0, ANKLE[2] - .1), .46, .38, 'Gold', 6, bone=b)
def foot(m, s, claw='Gold', yaw=9):
    """Босая ступня: три толстых пальца и шпора, подошва плоская."""
    b = 'Foot' + side_(s); o = A(s * ANKLE[0], 0, .27); n0 = len(m.t)
    for a, l, w in ((-38, 1.35, .38), (0, 1.65, .42), (38, 1.35, .38)):
        d = A(math.sin(math.radians(a)), -math.cos(math.radians(a)), 0); m.lock([o + A(0, .12, .12), o + d * l * .6 + A(0, 0, .12), o + d * l], w, .36, (0, 0, 1), ['Gold', claw], b, 'round_toe' + str(a), n=3, sides=5, border=.8, prof=lambda s: .75 if s < .2 else 1.1 if s < .5 else .85, mirror=False)
    m.lock([o + A(0, 0, .05), o + A(0, .4, .1), o + A(0, .85, -.05)], .28, .28, (0, 0, 1), ['Gold'], b, 'round_toe', n=2, sides=4, w0=1, mirror=False); m.turn(n0, (0, 0, yaw * s), about=o)
def sole(m, s, prof, h, color, b=None, top=None, sides=8, group='round_shoe'):
    """Обувь из овальных слоёв снизу вверх: h высоты, prof на каждый слой (полуширина, носок, пятка) от щиколотки."""
    R = []
    for (w, f, k), z in zip(prof, h): R.append([A(s * ANKLE[0] + w * math.sin(t), -(f if math.cos(t) > 0 else k) * math.cos(t), z) for t in (np.arange(sides) + .5) * 2 * math.pi / sides])
    m.loft(R, color, [{b or 'Foot' + side_(s): 1.0}] * len(R), group, mirror=False)

# ---------- яйца ----------
@lucky()
def egg_lucky_snow(m):
    """На лыжах."""
    base(m, E.egg_snow, lambda t: t[3] == 'hard' or t[3] == 'crystal' and mid(t)[2] < 2)
    for s in (1, -1):
        leg(m, s); foot(m, s, yaw=0); x = s * ANKLE[0]; P = [A(x, y, z) for y, z in ((1.35, .08), (-1.75, .08), (-2.3, .32), (-2.55, .95))]; R = []
        for i, p in enumerate(P): d = unit(P[min(i + 1, 3)] - P[max(i - 1, 0)]); n = np.cross(d, A(1, 0, 0)); k = .6 if i == 3 else 1; R.append([p + A(u * .5 * k, 0, 0) + n * v * .09 for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
        m.loft(R, ['Red'], [{'Foot' + side_(s): 1.0}] * 4, 'ski', mirror=False)

@lucky((2.9, .1, 5.0))
def egg_lucky_pine(m):
    """Грибник."""
    base(m, E.egg_pine)
    for s in (1, -1):
        leg(m, s, False, 6); b = 'Leg' + side_(s); m.cyl((s * HIP[0], 0, HIP[2] - .3), (s * 1.08, 0, 1.4), .42, .42, 'Gold', 6, bone=b)
        m.cyl((s * ANKLE[0], 0, .5), (s * 1.08, 0, 1.2), .58, .72, 'Red', 6, bone=b); m.cyl((s * 1.085, 0, 1.1), (s * 1.07, 0, 1.36), .82, .82, 'Cream', 6, bone=b)
        sole(m, s, [(.7, 1.6, .8), (.72, 1.65, .82), (.7, 1.6, .8), (.6, 1.3, .72)], (0, .2, .24, .85), ['Cream', 'Red', 'Red'], sides=7)
    o = A(3.7, .0, 2.6); m.lathe([(.7, 0), (1.12, 1.0), (.9, .62), (0, .6)], ['Straw', 'Wood', 'Bark'], tuple(o), sides=7, bone='Tail', group='basket')
    for x, y, r, h, t in ((-.25, -.3, .78, 1.6, -4), (.55, .2, .52, 1.2, 16)): m.lathe([(.22, .5), (.19, h)], ['Cream'], tuple(o + A(x, y, 0)), (0, t, 0), 3, bone='Tail'); m.lathe([(.1, h - .05), (r, h), (r * .72, h + r * .5), (0, h + r * .72)], ['Cream', 'Red', 'Red'], tuple(o + A(x, y, 0)), (0, t, 0), 5, bone='Tail', group='round_cap')
    m.pipe([o + A(-.95, .1, .9), o + A(-1.1, .1, 3.5), o + A(1.0, .1, 3.5), o + A(1.02, .1, .9)], lambda s: .12, ['Bark'], 'Tail', 'handle', n=3, sides=3, tip=False)

@lucky()
def egg_lucky_crystal(m):
    """Потеряло туфельку."""
    base(m, E.egg_crystal); leg(m, 1); leg(m, -1); foot(m, -1)
    b = 'FootL'; x = ANKLE[0]; f = lambda pts, w: [A(x + u * w, y, z) for u, (y, z) in [(-1, p) for p in pts] + [(1, p) for p in pts[::-1]]]
    R = [[A(x + w * u, y, z0 if v < 0 else z1) for u, v in ((-1, -1), (1, -1), (.72, 1), (-.72, 1))] for y, w, z0, z1 in ((.62, .42, .62, 1.05), (.1, .5, .5, .8), (-.75, .62, 0, .52), (-1.45, .6, 0, .42), (-1.85, .3, 0, .3))]
    m.loft(R, ['GlowIce'], [{b: 1.0}] * 5, 'shoe', mirror=False); m.cyl((x, .36, .7), (x, .5, 0), .34, .17, 'Pink', 5, bone=b); m.stone((x, -1.15, .56), (.34, .26, .26), 'Pink', 4, 10, flat=-.4, bone=b); m.stone((x, -.15, .7), (.4, .75, .34), 'Gold', 5, 12, flat=-9, bone=b)

@lucky((1.5, 1.5, 3.1))
def egg_lucky_desert(m):
    """Мумия с размотавшимся бинтом."""
    base(m, E.egg_desert)
    for s in (1, -1):
        a, b_ = A(s * HIP[0], 0, HIP[2] + .1), A(s * ANKLE[0], 0, .6)
        m.loft([[a + (b_ - a) * t + A(q * math.sin(w), -q * math.cos(w), .1 * math.sin(w)) for w in np.arange(6) * math.pi / 3] for t, q in ((0, .72), (.36, .62), (.4, .5), (.47, .5), (.5, .62), (.7, .57), (.74, .46), (1, .46))], ['Snow', 'Straw', 'Bark', 'Straw', 'Snow', 'Straw', 'Bark'], [{'Leg' + side_(s): 1.0}] * 8, 'wrap', mirror=False)
        sole(m, s, [(.76, 1.55, .74), (.84, 1.66, .8), (.74, 1.5, .7), (.8, 1.52, .76), (.66, 1.1, .66), (.54, .8, .54), (.52, .6, .52)], (0, .3, .38, .46, .74, .82, 1.08), ['Snow', 'Bark', 'Straw', 'Snow', 'Bark', 'Snow'], sides=7, group='bandage')
    P = [A(1.3, 1.7, 3.3), A(2.5, 2.0, 2.4), A(3.2, 1.7, 2.3), A(3.4, 1.4, 3.5), A(3.9, 1.2, 4.3), A(4.6, 1.0, 4.0)]; R = []
    for i, p in enumerate(P): d = unit(P[min(i + 1, 5)] - P[max(i - 1, 0)]); n = unit(np.cross(d, A(0, 1, 0))); w = .62 if i < 5 else .4; R.append([p + A(0, u * w * .8, u * w * .6) + n * v * .06 for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    m.loft(R, ['Snow'], [{'Tail': 1.0}] * 6, 'bandage', mirror=False)

@lucky()
def egg_lucky_candy(m):
    """В тапках-пончиках."""
    def short(m):     # хвосты банта короче: сидя пончики встают под ними
        for t in m.t:
            if t[3] == 'bow' and (z := t[1][:, 2]).mean() < 1.75: t[1][:, 2] = np.where(z < 1.9, 1.9 - (1.9 - z) * .4, z)
    base(m, E.egg_candy, trim=short)
    C = ('Gold', 'Teal', 'Snow', 'Red', 'Lime')
    for s in (1, -1):
        leg(m, s, False, 6); a, b_ = A(s * HIP[0], 0, HIP[2] - .35), A(s * ANKLE[0], 0, .5); b = 'Foot' + side_(s); o = A(s * 1.4, -.2, .5)
        for i in range(4): m.cyl(a + (b_ - a) * i / 4, a + (b_ - a) * (i + 1) / 4, .4, .4, ('Snow', 'Red')[i % 2], 6, bone='Leg' + side_(s))
        N = 9; I = ('Pink', 'Bark')[s < 0]; R = [[o + A((.94 + q) * math.sin(2 * math.pi * j / N), -(.94 + q) * math.cos(2 * math.pi * j / N) * 1.08, h) for j in range(N)] for q, h in ((-.28, -.5), (.24, -.5), (.44, -.05), (.26, .42), (-.12, .44), (-.36, .1))]
        for i in range(5):
            for j in range(N): k = (j + 1) % N; q = [R[i][j], R[i][k], R[i + 1][k], R[i + 1][j]]; g = sum(q) / 4; u = unit((g - o) * A(1, 1, 0)); face(m, ('Straw', 'Straw', I, I, I)[i], q, g - (o + u * .98), 'round_donut', b)
        for j, (t, q, w) in enumerate(((14, .0, 30), (68, .12, 80), (-40, .1, -20), (-95, .0, 60), (150, .08, 10))): t, w = math.radians(t), math.radians(w); p = o + A(math.sin(t) * (1.0 + q), -math.cos(t) * 1.08 * (1.0 + q), .47); d, e = A(math.cos(w), math.sin(w), 0) * .24, A(-math.sin(w), math.cos(w), 0) * .1; face(m, C[(j + (s < 0) * 2) % 5], [p - d - e, p + d - e, p + d + e, p - d + e], A(0, 0, 1), 'sprinkle', b)
        m.stone(A(s * 1.2, -.05, .45), (.42, .42, .42), 'Red', 3, 8, flat=-9, bone=b)

@lucky((1.4, 1.3, 3.0))
def egg_lucky_lava(m):
    """Босиком по горячему."""
    base(m, E.egg_lava); [(leg(m, s), foot(m, s, 'Red')) for s in (1, -1)]
    m.pipe([(1.0, 1.2, LIFT + 1.3), (3.0, 2.0, LIFT - .6), (5.0, 1.4, LIFT - .6), (4.3, 1.2, LIFT + 2.0)], lambda s: .72 * (1 - s) + .2 * s, ['Obs2'], 'Tail', 'tail', n=5, sides=5, tip=False); m.flame((4.33, 1.24, LIFT + 1.8), 2.0, .75, [(.4, 'GlowFire'), (2, 'Orange')], sway=(.35, 0), sides=5, n=4, bone='Tail')

@lucky()
def egg_lucky_shroom(m):
    """В ластах."""
    base(m, E.egg_shroom, lambda t: t[3] == 'hard')
    for p in pieces(m):     # шов косой и режет шляпку сзади: она вся едет с макушкой
        if p.g in ('cap', 'gill') or p.g == 'mark' and np.linalg.norm((c := p.P.mean(0) - A(0, 0, LIFT)) - EGG.on(c)) > .4: bind(m, 'Cap', m.bones['Cap'][1], [p])
    for s in (1, -1):
        leg(m, s); b = 'Foot' + side_(s); x = s * ANKLE[0]; sole(m, s, [(.55, .9, .6), (.6, .95, .66), (.42, .45, .5)], (0, .45, .95), ['Lime', 'Lime'])
        T = np.radians([-30, -15, 0, 15, 30]); L = (2.2, 1.95, 2.45, 1.95, 2.2); H = (.12, .3, .16, .3, .12); root = [A(x + .5 * math.sin(t) / .5, -.35, .5 - .1 * abs(i - 2)) for i, t in enumerate(T)]; tip = [A(x + l * math.sin(t), -l * math.cos(t) - .1, h + .02) for t, l, h in zip(T, L, H)]
        for i in range(4): face(m, ('Lime', 'Leaf')[i % 2], [root[i], tip[i], tip[i + 1], root[i + 1]], A(0, 0, 1), 'fin', b)
        lo = [p * A(1, 1, 0) for p in tip]; [face(m, 'Leaf', [tip[i], tip[i + 1], lo[i + 1], lo[i]], A(0, -1, 0), 'fin', b) for i in range(4)]; rl = [p * A(1, 1, 0) for p in root]; face(m, 'Leaf', [rl[0], *lo, rl[4]], A(0, 0, -1), 'fin', b)
        for i, u in ((0, -1), (4, 1)): face(m, 'Leaf', [root[i], tip[i], lo[i], rl[i]], A(u, -.2, 0), 'fin', b)
    p = (ANKLE[0] + .35, -1.35, .2); m.lathe([(.16, 0), (.13, .6)], ['Cream'], p, (0, 10, 0), 5, bone='FootL'); m.lathe([(.1, .52), (.52, .56), (.4, .9), (0, 1.05)], ['GlowIce', 'Rose', 'Pink'], p, (0, 10, 0), 7, bone='FootL', group='round_cap')

@lucky((1.7, 1.2, 3.2))
def egg_lucky_space(m):
    """С месяцем на верёвочке."""
    base(m, E.egg_space)
    for s in (1, -1):
        leg(m, s, False); b = 'Leg' + side_(s); m.cyl((s * HIP[0], 0, HIP[2] - .3), (s * 1.08, 0, 1.3), .4, .4, 'Gold', 6, bone=b)
        m.cyl((s * ANKLE[0], 0, .5), (s * 1.07, 0, 1.05), .72, .82, 'Snow', 8, bone=b); m.cyl((s * 1.08, 0, 1.0), (s * 1.06, 0, 1.24), .9, .9, 'Orange', 8, bone=b); m.cyl((s * 1.065, 0, 1.2), (s * 1.05, 0, 1.58), .82, .76, 'Snow', 8, bone=b)
        sole(m, s, [(.86, 1.62, .9), (.9, 1.68, .95), (.86, 1.6, .9), (.76, 1.2, .8)], (0, .3, .34, .95), ['Orange', 'Snow', 'Snow'])
    P = [A(1.6, 1.2, 3.1), A(3.0, 1.6, 3.6), A(4.4, 1.5, 4.9), A(4.3, 1.3, 6.4)]; m.pipe(P, lambda s: .1, ['Cream'], 'Tail', 'rope', n=5, sides=3, tip=False)
    c = A(4.35, 1.3, 7.25); q = [A(math.cos(t) * 1.15, 0, math.sin(t) * 1.15) for t in np.radians(np.linspace(-118, 118, 8))]; w = [A(.52 + math.cos(t) * .86, 0, math.sin(t) * .9) * A(1, 1, 1) for t in np.radians(np.linspace(118, 242, 8))]
    I = [A(math.cos(t) * .98 - .78, 0, math.sin(t) * .98) for t in np.radians(np.linspace(-78, 78, 6))]; I = [q[0], *I, q[-1]]
    for i in range(7):
        a, b, a1, b1 = q[i], q[i + 1], I[i], I[i + 1]; h = lambda p, z, k=1.0: c + A(-p[0], z, p[2])
        for z in (-1, 1): mid_a, mid_b = (a + a1) / 2, (b + b1) / 2; face(m, 'GlowGold', [h(a, 0), h(b, 0), h(mid_b, z * .3), h(mid_a, z * .3)], A(0, z, 0) - A(a[0], 0, -a[2]) * .5, 'moon', 'Tail'); face(m, 'Gold', [h(mid_a, z * .3), h(mid_b, z * .3), h(b1, 0), h(a1, 0)], A(0, z, 0) + A(a[0], 0, -a[2]) * .5, 'moon', 'Tail')

if __name__ == '__main__': K.done()
