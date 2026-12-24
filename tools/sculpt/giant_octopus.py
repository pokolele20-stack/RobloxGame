"""Мармеладный осьминог, великан мира сладостей. Дремлет у дороги растёкшейся мармеладкой в луже варенья, просыпается и надувается, как желе из формы.
Наброски силуэта: А) высокий купол на щупальцах-ходулях (это уже кракен-хранитель), Б) осьминог в банке из-под варенья (стекло не читается издали), В) приземистая конфета-горка: дно шире макушки, лицо во всю ширину,
сверху лимонная долька набекрень, три длинные передние лапы кончаются лопатками. Взят В: горка с долькой не похожа ни на кого, а лопатка шлёпает ровно по одному ряду.
Главное: 1) долька на макушке качается; 2) большие глаза и румянец; 3) лапы от лайма к апельсину, снизу розовые присоски, сверху сахар.
Передние лапы вылеплены прямыми вперёд (ArmL, ArmR, ArmM по восемнадцать костей: дуга поворачивает на 250 градусов, на соседнюю кость приходится меньше 20): в мир их кладёт кривой src/client/giants/candy.luau, они тянутся, как мармелад. Mid и Top сжимают купол, FlankL раздаётся вбок."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from giant_kit import *
EYE = A(1.75, -3.72, 4.35); ER = 1.22; LEN = 20.0; CUT = tuple(.68 * i / 14 for i in range(14)) + (.68, .76, .84, .92)      # плечо в 14 звеньев, лопатка в 4
arm = lambda n, x, y: {f'Arm{n}{i + 1}': ('Body' if i == 0 else f'Arm{n}{i}', (x, y - LEN * c, 1.35), (x, y - LEN * c - 1, 1.35)) for i, c in enumerate(CUT)}
PA = [(3.3, -1.2, 1.5), (5.6, -2.0, 1.9), (7.0, -2.6, .1), (8.8, -3.3, .3), (8.7, -3.3, 1.7)]; PB = [(3.0, 2.0, 1.5), (4.9, 3.6, 1.9), (6.1, 4.7, .1), (7.6, 6.0, .3), (7.6, 5.8, 1.6)]; PC = [(0, 3.4, 1.5), (.3, 5.8, 1.9), (.5, 7.4, .1), (1.4, 9.0, .3), (2.4, 8.8, 1.4)]
bones = {'Body': (None, (0, 0, 1.0), (0, 0, 2)), 'Mid': ('Body', (0, 0, 4.0), (0, 0, 5)), 'Top': ('Mid', (0, 0, 7.0), (0, 0, 8)), 'FlankL': ('Body', (3.6, 0, 2.6), (4.6, 0, 2.6)), 'Slice': ('Top', (.5, .2, 8.7), (.8, .2, 10)),
 'EyeL': ('Mid', tuple(EYE), tuple(EYE + A(0, -.5, 0))), 'LidL': ('Mid', tuple(EYE), tuple(EYE + A(0, -.5, 0))), 'BrowL': ('Mid', (1.8, -4.0, 6.0), (2.6, -3.8, 6)), 'Jaw': ('Mid', (0, -4.0, 2.75), (0, -4.8, 2.2)), 'CheekL': ('Mid', (3.0, -3.1, 3.0), (3.6, -3.3, 3)),
 **arm('L', 3.65, -2.3), 'ArmM1': ('Body', (0, -3.6, 1.35), (0, -4.6, 1.35)), **{k: v for k, v in arm('M', 0, -3.6).items() if k != 'ArmM1'},
 'LegAL1': ('Body', PA[0], PA[1]), 'LegAL2': ('LegAL1', (6.3, -2.3, .9), PA[3]), 'LegBL1': ('Body', PB[0], PB[1]), 'LegBL2': ('LegBL1', (5.5, 4.2, .9), PB[3]), 'LegC1': ('Body', PC[0], PC[1]), 'LegC2': ('LegC1', (.4, 6.6, .9), PC[3]), 'Pool': (None, (0, .6, 0), (0, .6, 1))}
m = Model('giant_octopus', dict(Main='#8edb2f', Deep='#55ab22', Light='#d6f76e', Yellow='#ffdf3d', Orange='#ff9a2e', OrangeD='#f0702a', Sugar='#ffffff', Pink='#ff8aa8', Jam='#c81e62', JamL='#f5528f', Pith='#fff3d8', Belly='#ffe6dc', White='#fffdf6', Iris='#f2477f', Dark='#34123a', Mouth='#8c1c52', Glow='#ffffff'), bones, gait='fly')
m.flat = .004
CRUMB = []
def lit(v):      # тон не темнее: изнанка лап светлая даже в тени, сахар белый
    q = A(v.x, v.y, v.z)
    if CRUMB and min(np.linalg.norm(np.array(CRUMB) - q, axis=1)) < .34: return .96
    return float(np.interp(q[2], [1.1, 1.6], [1, .68])) if (q[1] < -4.9 or q[1] < -3.6 and abs(q[0]) > 2.6) and .15 < q[2] < 2.7 else 0
m.lit = lit

# ---------- купол: горка с мягкими рёбрами, как из формочки ----------
b = Body(); K = 9
b.ball('Body', (0, 0, 1.7), (4.9, 4.6, 1.75), k=1.0).ball('Mid', (0, .05, 4.1), (4.25, 4.0, 2.9), k=1.6).ball('Top', (0, .15, 6.9), (3.15, 3.0, 2.05), k=1.6).ball('FlankL', (3.3, .1, 2.6), (1.7, 3.2, 1.9), k=1.0)
b.ball('CheekL', (2.75, -2.75, 3.0), (1.15, 1.1, 1.0), k=.8)
b.carve((1.75, -4.35, 4.4), (1.15, .75, 1.1), k=.35)
for i in range(4):      # вертикальные рёбра формочки
    a = math.radians(66 + i * 36); b.limb('Mid', (3.95 * math.sin(a), -3.75 * math.cos(a), 3.0), (2.7 * math.sin(a), -2.6 * math.cos(a), 7.6), .62, .5, .55)
V, F = b.mesh((0, -6, -.4), (6, 6, 9.6), .17, 1250); V, F = b.tidy(V, F); m.body(V, F, b.weights(V, .9), 'Main')
th = lambda y, x: 0
DZ = (7.7, 6.4, 5.9, 6.5, 7.5, 7.6, 6.9, 6.3, 6.9, 7.7, 6.6, 5.7, 6.2, 7.4, 7.6, 6.8, 6.4, 6.9, 7.6, 7.0, 6.0, 6.6, 7.6, 7.8)
for i in range(24):      # сахарная глазурь: светлый верх с круглыми потёками
    a0, a1 = (i * 15 - 7.5) * math.pi / 180, (i * 15 + 7.5) * math.pi / 180; p = lambda a: A(math.sin(a), -math.cos(a), 0); mid = p((a0 + a1) / 2); q0, q1 = p(a0) * 3.6 + A(0, 0, DZ[i]), p(a1) * 3.6 + A(0, 0, DZ[(i + 1) % 24]); n = np.cross(q1 - q0, mid); n = n if n[2] < 0 else -n
    m.paint('Light', [(A(0, 0, 0), np.cross(p(a0), A(0, 0, 1))), (A(0, 0, 0), -np.cross(p(a1), A(0, 0, 1))), (q0, n), (A(0, 0, 0), -mid)], only=('Main',))
m.paint('Deep', [(A(0, 0, 1.25), (0, 0, 1))], only=('Main',))
rnd = np.random.default_rng(5)
def grain(o, n, k, bn):      # сахарная крошка: круглая бусина, наполовину утопленная
    n = unit(n); x = unit(np.cross(n, rnd.normal(size=3))); y = np.cross(n, x); ring = lambda r, h: [o + n * h * k + (x * math.cos(t) + y * math.sin(t)) * k * r for t in np.arange(5) * 2 * math.pi / 5]; CRUMB.append(o + n * k * .3)
    m.loft([ring(.95, -.15), ring(.86, .42), [o + n * k * .8]], ['Sugar'], [bn] * 3, 'round_sugar', mirror=False)
for i in range(44):
    a, z = i * 2.399, 5.4 + 3.4 * (i / 44) ** .8; d = A(math.sin(a), -math.cos(a), 0)
    if d[1] < -.55 and z < 6.6: continue
    p, n = hit(b, A(0, 0, z - .8) + d * 8, -d + A(0, 0, .12 if z > 8 else 0)); 
    if p is not None: grain(p, n, .2 + .07 * (i % 3), b.weights(p[None], .9)[0])
# ---------- лицо ----------
eye(m, EYE, ER, (.24, -1, .04), head='Mid', skin=('Main', 'Deep'), lid=10, pupil=1.08)
m.lock([(.75, -4.2, 6.0), (1.7, -4.35, 6.42), (2.95, -3.75, 5.95)], .3, .26, (0, -.6, .8), ['Deep'], 'BrowL', 'brow', n=5, sides=6, w0=.6, peak=.4)
P, N = hit(b, (3.05, -9, 2.95), (0, 1, 0)); X = unit(np.cross(A(0, 0, 1), N)); Y = np.cross(N, X); m.loft([[P + (X * math.cos(t) * .78 + Y * math.sin(t) * .46) * k + N * z for t in np.arange(9) * 2 * math.pi / 9] for k, z in ((1, -.12), (.92, .06))], ['Pink'], [one('CheekL')] * 2, 'cheek')      # румянец
ball(m, (0, -3.98, 2.62), (1.12, .55, .6), 'Mouth', 'Mid', 'mouth', (6, 12), mirror=False)
lump(m, 'Jaw', [(None, (0, -4.15, 2.05), (1.25, .6, .42), (0, 0, 0), .4), (None, (1.0, -3.95, 2.5), (.36, .36, .3), (0, 0, 0), .4)], (0, -5.2, 1.2), (1.8, -3, 3.0), .1, 170, 'Main', 'jaw'); ball(m, (0, -4.32, 2.42), (.6, .42, .22), 'Pink', 'Jaw', 'mouth', (5, 8), mirror=False)
# ---------- долька набекрень ----------
O, tl = A(.55, .15, 8.55), math.radians(-24); ux, uz = A(math.cos(tl), 0, math.sin(-tl) * -1), None
ux = A(math.cos(tl), .0, math.sin(tl)); uz = A(-math.sin(tl), .0, math.cos(tl)); uy = A(0, 1, 0)
arc = lambda r, y, a0=0, a1=180, n=12, c=(0, 0): [O + ux * (r * math.cos(math.radians(t)) + c[0]) + uz * (r * math.sin(math.radians(t)) + c[1]) + uy * y for t in np.linspace(a0, a1, n + 1)]
sl = [one('Slice')]; m.loft([arc(2.55, -.5), arc(2.75, -.3), arc(2.75, .3), arc(2.55, .5)], ['Orange'], sl * 4, 'slice', mirror=False)
for s in (-1, 1):
    m.loft([arc(2.4, .46 * s, 2, 178), arc(2.36, .58 * s, 2, 178)], ['Pith'], sl * 2, 'slice', mirror=False)
    for i in range(4): a = 6 + i * 42.5; q = lambda k, y: [O + (p - O) * k + uy * (y * s - (p - O)[1] * k) for p in [O + ux * .34 * math.cos(math.radians(a + 21)) + uz * (.34 * math.sin(math.radians(a + 21)) + .1)] + arc(2.1, 0, a + 1.5, a + 39, 4, (0, .1))]; m.loft([q(1, .5), q(.97, .7)], ['OrangeD', 'Orange'], sl * 2, 'slice', mirror=False)

# ---------- три передние лапы ----------
def wa(n, s):
    for i in range(len(CUT) - 1, -1, -1):
        if s >= CUT[i]:
            nx = CUT[i + 1] if i + 1 < len(CUT) else 1.09; f = (s - CUT[i]) / (nx - CUT[i]); f = f * f * (3 - 2 * f)
            return {f'Arm{n}{i + 1}': 1 - f, f'Arm{n}{i + 2}': f} if i + 1 < len(CUT) and f > .02 else one(f'Arm{n}{i + 1}')
def limb(n, x, y, mirror):
    o = A(x, y, 1.35); T = [.34 * i / 14 for i in range(29)] + [.72, .76, .8, .84, .88, .92, .95, .975, .992]; S = 10
    w = lambda s: 1.22 - .55 * s if s < .55 else float(np.interp(s, [.55, .64, .74, .88, .95, .98, 1.0], [.92, 1.05, 1.62, 1.72, 1.36, .85, .4])); t = lambda s: 1.15 - .5 * s if s < .6 else float(np.interp(s, [.6, .75, .95, 1.0], [.85, .72, .62, .3]))
    G = [[o + A(math.sin(q) * w(s), -LEN * s, math.cos(q) * t(s) * (1 if math.cos(q) > 0 else .62)) for q in (np.arange(S) + .5) * 2 * math.pi / S] for s in T] + [[o + A(0, -LEN, 0)]]
    # цвет: лайм, жёлтый, апельсин; низ светлый, у плеча лаймовый: телесный в тени дуги становился серой палкой перед мордой
    first = len(m.t); m.loft(G, ['Main'], [wa(n, s) for s in T] + [wa(n, 1)], 'web_round_arm' + n, mirror=mirror)      # web: кольца нужны для сгиба, экспорт их не склеивает
    for q in m.t[first:]:
        c = q[1].mean(0); s = -(c[1] - y) / LEN; no = np.cross(q[1][1] - q[1][0], q[1][2] - q[1][0]); q[0] = ('Belly' if s > .5 else 'Light' if s > .4 else 'Main') if no[2] < -.5 * np.linalg.norm(no) else ('Main' if s < .27 else 'Light' if s < .42 else 'Yellow' if s < .72 else 'Orange')
    for s in (.25, .345, .44, .535):      # присоски по одной, на лопатке в два ряда
        k = t(s) * .62; r1 = w(s) * .86; p = o + A(0, -LEN * s, -k * .84); q = lambda r, z: [p + A(math.cos(a) * r * r1, math.sin(a) * r * r1, -z) for a in np.arange(7) * 2 * math.pi / 7]; m.loft([q(.9, -.14), q(1, .2), q(.52, .22)], ['Pink', 'JamL'], [wa(n, s)] * 3, 'suck' + n, mirror=mirror)
    for s, x_ in ((.7, .5), (.78, .8), (.86, .8), (.93, .55)):
        for sx in (-1, 1): p = o + A(x_ * sx, -LEN * s, -t(s) * .62 * .8); r0 = .8 if .75 < s < .9 else .62; q = lambda r, z: [p + A(math.cos(a) * r, math.sin(a) * r, -z) for a in np.arange(7) * 2 * math.pi / 7]; m.loft([q(r0 * .92, -.1), q(r0, .15), q(r0 * .5, .17)], ['Pink', 'JamL'], [wa(n, s)] * 3, 'suck' + n, mirror=mirror)
    old = rnd.uniform(-1, 1, (60, 2))
    for i in range(13 if n == 'M' else 11): s, v = .28 + .68 * ((i * .618) % 1), old[i][0]; ww = w(s) * .8 * v; p = o + A(ww, -LEN * s, t(s) * math.sqrt(max(0, 1 - (.8 * v) ** 2)) * .93); f0 = len(m.t); grain(p, A(v * .5, 0, 1), .2 + .06 * (i % 3), wa(n, s))
limb('M', 0, -3.6, False); limb('L', 3.65, -2.3, True); 
# сахар на правой лапе: крупинки лепятся без зеркала
for t in [t for t in m.t if t[3] == 'round_sugar' and any('ArmL' in k for w in t[2] for k in w)]: m.t.append([t[0], (t[1] * A(-1, 1, 1))[[0, 2, 1]], [{side(k, True): v for k, v in t[2][q].items()} for q in (0, 2, 1)], 'round_sugar'])
# ---------- пять опорных лап ----------
def leg(n, pts, mirror):
    m.pipe(pts, lambda s: 1.2 - .78 * s, ['Main', 'Light', 'Yellow', 'Orange'], [(n + '1', 0), (n + '2', .5)], 'leg', n=11, sides=8, border=(.38, .6, .8), mirror=mirror, squash=.9)
leg('LegAL', PA, True); leg('LegBL', PB, True); leg('LegC', PC, False)
# ---------- лужа варенья ----------
def pool(r, n):
    ring = lambda k, z, l=1.0: [A(0, .6, z) + A(r * k * q * math.sin(a), -r * k * q * 1.02 * math.cos(a), 0) for a in np.linspace(0, 2 * math.pi, n, endpoint=False) for q in [1 + l * (.10 * math.sin(3 * a + 1) + .07 * math.sin(5 * a))]]
    m.loft([ring(1.0, -.3), ring(.985, .12), ring(.93, .26), ring(.86, .2), ring(.4, .16, .4), [A(0, .6, .16)]], ['Jam', 'JamL', 'Jam', 'Jam', 'Jam'], [one('Pool')] * 6, 'round_pool', mirror=False)
pool(9.6, 20)
print('ТРЕУГОЛЬНИКОВ', len(m.t), 'КОСТЕЙ', len(m.bones))
if __name__ == '__main__': shots(m, face=(A(0, -3.6, 4.4), 4.8))
