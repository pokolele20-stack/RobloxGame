"""Горки мира 4 «пустыня».
Силуэт: каньон слоёным пирогом, красный песчаник и белые жилы ступенями, сверху через край переливается бархан.
Три главные вещи: под обрывом в нише сидит каменная кошка ростом с утёс, полосатый платок, светящиеся глаза, у лап чаши с огнём; через край свисают языки песка; на левом боку в стене скелет древнего зверя, на правом пещерный городок со светлыми окнами.
hill_desert_up подъём и обрыв; hill_desert_pit сухое русло с рёбрами, черепом и барабанами колонн; hill_desert_land уступ каньона с солнечным знаком лапы."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from hill_kit import *
W = world('desert'); K = W.K; h = hill('desert'); tone = W.tone; EDGE = 32.4
# слои: низ слоя, краска, выступ
LAY = ((-5, 'sand', 3.2), (4, 'terra', 0), (13, 'cream', 1.9), (17, 'terra', 0), (29, 'sand', 1.7), (33, 'terra', 0), (45, 'cream', 2.1), (49, 'terra', 0), (61, 'cream', 1.7), (64.5, 'terra', 0)); TOP = 90
S_ = (-2, 8, 16, 23, 30, 36, 42, 48, 54, 60, 66, 72, 78, 84, 90, 96, 102, 108, 114, 120, 126, 132, 138, 144)

def belt():
    """Точки вокруг каньона: бок, угол, торец. (место края, наружу, s, доля торца)."""
    side = [(A(-EDGE, -s, 0), A(-1, 0, 0), s, 0.0) for s in S_]; turn = [(A(-EDGE + 1.5 * math.sin(a), -(148 + 11 * math.sin(a) ** 1.2), 0), A(-math.cos(a), -math.sin(a), 0), 159, math.sin(a) ** 2) for a in (.25, .55, .85, 1.15, 1.4)]
    L = side + turn + [(A(x, -160, 0), A(0, -1, 0), 160, 1.0) for x in (-29, -26, -23, -20.5)]; mid = [(A(x, -160, 0), A(0, -1, 0), 160, 1.0) for x in (-17, -11, -5, 0, 5, 11, 17)]
    return L + mid + [(p * A(-1, 1, 1), n * A(-1, 1, 1), s, t) for p, n, s, t in reversed(L)]
BELT = belt(); N = len(BELT)
def swell(j, q): return min(1, q * 1.7) * (2.3 * math.sin(j * .92 + .6) + 1.2 * math.sin(j * 2.3))      # контрфорсы стены
def wall(j, z, H, t, x):
    """Вылет стены на высоте z: ступенями на 17 и 49, к низу шире."""
    q = H / h.high; g = 1 - min(1, max(0, z) / max(H, 1)); e = 3 + 14 * min(1, q * 1.2) ** .75; side = 5.5 + e * (.5 * g + .24 * (z < 17) + .24 * (z < 49)) + swell(j, q)
    f = max(0, 1 - max(0, abs(x) - 19) / 2.6); front = (3.4 + 3 * g) * (1 - f) - 13 * f + .5 * swell(j, q) * (1 - f); return side * (1 - t) + front * t
def shell():
    r = np.random.default_rng(7); R = [[] for _ in range(4 + 2 * len(LAY))]
    for j, (p, n, s, t) in enumerate(BELT):
        H = h.road(s); q = H / h.high; b = min(1.6 + 3.0 * q + 1.5 * math.sin(j * .8) + .8 * math.sin(j * 1.9), 6.4 if s < 128 else 2.7); wob = 1.1 * math.sin(j * .5 + 1) * min(1, q * 3); top = H - 4.5 - 1.6 * math.sin(j * 1.3) * q - 3.5 * q * t; rows = []; jit = r.uniform(-.4, .4)
        for i, (z0, pal, out) in enumerate(LAY):
            z1 = LAY[i + 1][0] if i + 1 < len(LAY) else TOP
            for z, k in ((z1, .55), (z0, 1.0)): zz = min(z + wob * (z > 0), max(top, -4.5)); rows.append((jit + wall(j, min(z0 + .01, top) if k == 1 else min(z1 - .02, top), H, t, p[0]) + out * k * min(1, .3 + q) * (zz < max(top, -4.5) - .01) + (.9 if j % 2 else -.9) * min(1, q * 2), zz))
        rows = [v for i in reversed(range(len(LAY))) for v in (rows[2 * i], rows[2 * i + 1])]
        o0 = wall(j, top, H, t, p[0]); lip = 5.0 + 1.2 * math.sin(p[0] * .4)
        cap = [((-3.4) * (1 - t) - 4 * t, H - 3.1), (.2 * (1 - t) - .4 * t, H - .7 - 1.6 * t), (3.4 * (1 - t) + lip * t, (H + b) * (1 - t) + (H - 2.2) * t), ((o0 + 2.0) * (1 - t) + (lip + 2.2) * t, (H + b * .2 - 1.2) * (1 - t) + (H - 4.8) * t)]
        for i, (o, z) in enumerate(cap + rows): v = p + n * o; R[i].append(A(v[0], v[1], max(z, -5)))
    return R
NET = shell()
def paint(i, j, c, n):
    if i < 4: return ('SandM' if c[1] > -150 and i == 2 and abs(c[0]) > 32.6 else 'Sand' if n[2] > .25 else 'SandM' if n[2] > -.3 else 'SandD')
    if n[2] > .55: return 'Sand' if c[2] < 6 or (j + i) % 3 else 'SandM'
    if n[2] < -.6: return 'TerraD'
    k = len(LAY) - 1 - (i - 4) // 2; pal = LAY[k][1]
    if c[1] < -146 and abs(c[0]) < 19.5: return {'terra': 'TerraD', 'cream': 'TerraM', 'sand': 'TerraD'}[pal]
    up = 1 if c[1] < -150 or pal == 'cream' or c[0] > 0 else 0; return tone(pal, n, up + (pal == 'terra' and (j + k) % 5 == 2))
def spot(sg, s, z, lift=0.0):
    """Точка на боку: sg -1 левый, 1 правый."""
    j = float(np.interp(s, S_, range(len(S_)))); J = j if sg < 0 else N - 1 - j; H = h.road(s); k = max(i for i, l in enumerate(LAY) if l[0] <= z + 1e-6); return A(sg * (EDGE + wall(J, z, H, 0, 40) + LAY[k][2] * .8 + lift), -s, z)

def cactus(m, at, H, r, arms=((1, .4, .75), (-1, .55, .9)), yaw=0.0, bloom=True):
    n0 = len(m.t); up = lambda P, w, c: W.tube(m, W.spline(P), W.steps(w), c, [('green', 'GreenL')], sides=6, star=.1)
    up([(0, 0, -.6), (.1, 0, H * .5), (0, .1, H)], [r * .9, r * 1.12, r * .8], (0, .3, .7, 1))
    for s, a, b in arms: up([(0, 0, H * a), (s * r * 2.2, 0, H * a - r * .1), (s * r * 2.7, 0, H * a + r * 1.0), (s * r * 2.6, 0, H * b)], [r * .5, r * .66, r * .7, r * .56], (.1, .45, .7, 1))
    if bloom: W.flower(m, (0, 0, H + r * .3), (0, -.3, 1), r * 1.1, 5)
    m.turn(n0, (0, 0, yaw), at)
def palm(m, at, H, seed=0, lean=(3, 0), n=6):
    o = A(*at); d = A(*lean, 0); W.tube(m, W.spline([o + A(0, 0, -1), o + d * .2 + A(0, 0, H * .4), o + d + A(0, 0, H)]), W.steps([1.0, .75, .6]), np.linspace(0, 1, 6), ['trunk'], sides=6, wave=.12)
    for i in range(n): W.frond(m, o + d + A(0, 0, H), seed * 40 + 360 * i / n + 9 * (i % 2), H * (.62 + .1 * (i % 3)), H * .13, .42, .85, K_=3, sweep=.12)
def bones(m, P, w, n=6): m.lock([tuple(p) for p in P], w, w * .9, (0, -.3, 1), ['Cream', 'CreamD'], 'Body', 'bone', n=n, sides=5, w0=1, peak=.12, mirror=False)
def drum(m, o, rot, L, r=3.6, seed=0, band='Gold'):
    """Барабан рухнувшей колонны: каннелюры, пояс, рваный скол."""
    n0 = len(m.t); rnd = np.random.default_rng(seed); n = 14; ring = lambda z, k, jag=0: [A(r * k * (.9 if j % 2 else 1) * math.cos(TAU * j / n), r * k * (.9 if j % 2 else 1) * math.sin(TAU * j / n), z + jag * rnd.uniform(-1, 1)) for j in range(n)]
    G = [ring(0, 1.16), ring(1.0, 1.16), ring(1.2, 1), ring(L, 1, .9)]; m.net(G[::-1], lambda i, j, c, q: (('Cream', 'CreamD')[j % 2], band + 'D', band)[i], 'plate', loop=True); [W.tri(m, ('CreamD', 'CreamD', 'SandM')[j % 3], (A(.3, 0, L - .8), G[3][j], G[3][(j + 1) % n]), (0, 0, 1), 'plate') or W.tri(m, 'CreamD', (A(0, 0, 0), G[0][j], G[0][(j + 1) % n]), (0, 0, -1), 'plate') for j in range(n)]; m.turn(n0, rot, o)

def cat(m, o, k):
    """Кошка-изваяние. Нуль в середине головы, лицом к -Y, сидит, передние лапы столбами."""
    n0 = len(m.t); skin = lambda c, n: 'Cream' if n[2] > -.1 and n[0] < .55 else 'CreamD' if n[2] > -.93 else 'SandM'
    # платок: раструбом вниз, полосы
    Z = [13.4, 12.2, 9.6, 7, 4.2, 1.4, -1.6, -4.6, -7.6, -10.8, -14, -17.4, -21]; X = [5, 9.6, 12.8, 14.6, 15.6, 16.4, 17.2, 18, 18.8, 19.5, 20, 19.8, 18.4]; F = [0, -3, -4.6, -5, -5, -4.8, -4.6, -4.8, -5.2, -5.8, -6.2, -6.4, -6.0]
    G = [[A(x, y, z) for x, y in ((-w, 6), (-w * .98, 1), (-w * .86, f), (-w * .5, f - .9), (0, f - 1.2), (w * .5, f - .9), (w * .86, f), (w * .98, 1), (w, 6))] for z, w, f in zip(Z, X, F)]
    m.net(G, lambda i, j, c, n: ('Gold' if n[2] > -.4 else 'GoldD') if i % 2 else ('Terra' if j in (1, 2, 5) else 'TerraM'), 'cloth')
    for a, b, f in ((G[-1], 1, -1), ): [W.tri(m, 'TerraD', (A(0, 3, -21), a[j], a[j + 1]), (0, 0, -1), 'cloth') for j in range(8)]
    # грудь, воротник, лапы
    m.stone((0, 3, -27), (13.6, 10.5, 17), 'Cream', 3, 34, flat=-9, group='round'); W.recol(m, len(m.t) - len([t for t in m.t[n0:] if t[3] == 'round']), lambda c, n, q: skin(c, n))
    for i, (z, w, c) in enumerate(((-12.6, 10.6, 'Gold'), (-14.8, 12.4, 'TerraM'), (-17.2, 13.8, 'GreenM'), (-19.6, 14.8, 'Gold'))):
        ring = lambda q, zz: [A(q * math.sin(a), 1.5 - (q * .84) * math.cos(a), zz - 2.6 * math.cos(a)) for a in np.linspace(-1.35, 1.35, 13)]; m.net([ring(w, z), ring(w + 1.4, z - 2.1)], lambda e, j, cc, n, c=c: c if c != 'Gold' else ('Gold', 'GoldD')[j % 2], 'collar')
    for s in (1, -1):
        W.tube(m, W.spline([(s * 6.6, -3.0, -20), (s * 7.0, -5.4, -32), (s * 7.2, -6.4, -44)]), W.steps([5.0, 4.4, 4.7]), (0, .3, .62, 1), ['cream', 'cream', 'cream'], sides=9, tip=False, up=0)
        m.pipe([(s * 7.15, -6.0, -36.6), (s * 7.2, -6.2, -39.2)], lambda u: 5.3, ['Gold'], 'Body', 'hard', n=1, sides=9, tip=False)
        orb(m, (s * 7.4, -10.0, -45.6), (6.0, 7.6, 4.2), lambda d, n: skin(d, n), 2)
        for e in (-1, 0, 1): m.stone((s * 7.4 + e * 3.6, -16.0 + abs(e) * 1.3, -46.4), (2.1, 2.7, 2.7), 'Cream', 5 + e, 12, flat=-9, group='round')
        orb(m, (s * 14.5, 2, -40), (6.5, 9, 10), lambda d, n: skin(d, n), 2)      # бёдра
    # голова
    def bump(v):
        x, y, z = v; f = max(0, -y); return 1 + .06 * f * (z < -.1) - .10 * math.exp(-((abs(x) - .42) ** 2 + (z - .16) ** 2) / .05) * (y < 0) + .07 * abs(x) * math.exp(-(z + .25) ** 2 / .1)
    orb(m, (0, -2, 0), (13.0, 11.4, 11.4), lambda d, n: skin(d, n), 4, bump)
    for s in (1, -1):
        orb(m, (s * 3.1, -12.6, -4.6), (4.1, 3.2, 3.2), lambda d, n: skin(d, n), 2)
        m.stone((s * 5.5, -10.9, 2.1), (4.1, 1.5, 2.9), 'Ink', 3, 14, flat=-9, rot=(0, s * -14, s * 16), group='eye'); m.stone((s * 5.45, -11.7, 1.9), (3.1, 1.3, 2.15), 'Glow', 3, 14, flat=-9, rot=(0, s * -14, s * 16), group='eye'); m.stone((s * 5.2, -12.9, 1.9), (.65, .5, 1.75), 'Ink', 3, 8, flat=-9, group='eye')
        m.lock([(s * 2.4, -12.2, 4.6), (s * 5.6, -12.4, 5.7), (s * 9.6, -9.8, 6.0), (s * 11.4, -7.4, 5.2)], 1.3, 1.6, (0, -1, .5), ['Cream'], 'Body', 'brow', n=4, sides=6, w0=.6, peak=.4, mirror=False)
        m.lock([(s * 8.6, -9.9, 1.6), (s * 11.0, -8.0, 1.2), (s * 12.8, -5.2, 1.8)], .8, .5, (0, -1, 0), ['Ink'], 'Body', 'eye', n=2, sides=4, w0=.9, peak=.3, mirror=False)
        tip = 24.0 if s < 0 else 21.0      # правое ухо сколото
        m.lock([(s * 7.6, -1, 8.4), (s * 9.8, -1.4, 15.5), (s * 11.6, -1, tip)], 6.0, 2.6, (0, -1, 0), ['Cream', 'CreamD'], 'Body', 'ear', n=4, sides=6, w0=1, peak=.12 if s < 0 else .4, mirror=False); m.lock([(s * 7.9, -3.2, 9.6), (s * 9.7, -3.6, 15.0), (s * 11.1, -3.0, tip - 3)], 3.6, 1.4, (0, -1, 0), ['TerraL', 'Terra'], 'Body', 'ear', n=3, sides=5, w0=1, peak=.12 if s < 0 else .4, mirror=False)
    m.stone((0, -15.4, -2.6), (2.1, 1.3, 1.4), 'Terra', 4, 10, flat=-9, group='round'); m.stone((0, -12.4, -7.6), (2.6, 2.2, 1.9), 'CreamD', 4, 10, flat=-9, group='round')
    m.pipe(W.spline([(-13.2, -5.5, 6.4), (-8, -11.0, 8.2), (0, -12.8, 8.8), (8, -11.0, 8.2), (13.2, -5.5, 6.4)]), lambda u: 1.25, ['Gold', 'GoldL'], 'Body', 'hard', n=8, sides=5, tip=False)      # обруч
    m.cyl((0, -12.6, 11.2), (0, -14.4, 11.2), 3.3, 3.0, 'GoldD', 12); orb(m, (0, -14.2, 11.2), (2.4, 1.3, 2.4), 'GlowGold', 1); m.turn(n0, (0, 0, 0), o, k)

@K.prop
def hill_desert_up(m):
    m.lit = lambda v: (.78 if v[1] < -151 else .2) if v[1] < -140 and abs(v[0]) < 21 else .58 if v[1] < -150 else .4 if v[0] > 33 else .1
    m.net(NET, paint, 'hill'); G = [[A(q * 29, -s, h.road(s) - 3) for q in (-1, 0, 1)] for s in np.linspace(-2, 160, 18)]; m.net(G, 'Sand', 'lid')
    cat(m, (0, -157.5, 46), .98)
    # песок льётся из-под бархана по углам и собирается в кучи
    for q, (x, r, l) in enumerate(((-31.5, 3.6, 30), (-26.6, 2.6, 52), (-22.6, 1.7, 17), (-15, 2.3, 7), (-8, 1.6, 4.6), (2.5, 2.0, 5), (10.5, 2.6, 8), (16.5, 1.7, 5), (22.6, 2.2, 24), (27.4, 3.2, 40), (32.4, 2.4, 19))):      # языки песка через край
        y = -165.6 + .9 * (l < 10); P = [(x + .35 * math.sin(4 * u + q) * l / 20, y - 2.0 * math.sin(math.pi * min(1, .25 + u)) + 1.4 * u, 75.6 - l * u) for u in np.linspace(0, 1, 6)]; cord(m, W.spline(P), W.steps([r * 1.5, r * 1.1, r * .8, r * .62, r * .55, r * .3]), lambda s, c, n: 'Sand' if s < .55 or n[0] < 0 else 'SandM', 6 if l > 10 else 4, 6, .0, 0, True, 'fall', squash=.6, up=(0, 1, 0), seed=q)
    for x, y, a, b, c, q in ((-27.5, -170, 14, 8.5, 12, 3), (27, -170, 11, 8, 8.5, 5), (-46, -160, 13, 12, 7, 8), (47, -158, 14, 12, 8, 9), (-13, -174, 7, 4.5, 3, 2), (13, -174.5, 8, 4.5, 3.4, 4), (0, -170, 9, 5, 3, 6)): W.heap(m, (x, y, -2), (a, b, c), q, 22)
    for s in (1, -1):      # чаши с огнём
        x = s * 20.5; y = -172; m.lathe([(0, 1), (2.6, 1), (2.6, 2.4), (1.5, 3.2), (1.3, 11), (2.4, 12), (4.0, 14.6), (4.3, 15.6), (3.4, 15.6), (0, 14.8)], ['TerraM', 'Terra', 'Gold', 'Cream', 'Gold', 'TerraM', 'Gold', 'GoldL', 'TerraD'], at=(x, y, 0), sides=10, group='round')
        for i in range(5): a = TAU * i / 5; m.lock([(x + 1.5 * math.cos(a), y + 1.5 * math.sin(a), 14.6), (x + 2.2 * math.cos(a), y + 2.2 * math.sin(a), 17.4), (x + .7 * math.cos(a + .5), y + .7 * math.sin(a + .5), 20.6 + 1.6 * (i % 3))], 1.6, 1.0, (math.cos(a), math.sin(a), .2), ['GlowGold'], 'Body', 'fire', n=2, sides=4, w0=.7, peak=.4, mirror=False)
    # левый бок: скелет древнего зверя вдоль верхнего уступа
    sp = lambda s: spot(-1, s, 19 + (s - 78) * .16, 2.5); P = [sp(s) for s in (72, 84, 96, 108, 120, 131)]; cord(m, W.spline(P), W.steps([.5, 1.4, 1.8, 1.8, 1.6, 1.3]), lambda s, c, n: ('Cream', 'CreamD')[int(s * 20) % 2] if n[2] > -.4 else 'SandM', 20, 5, .12, 0, True, 'bone')
    for i, s in enumerate(np.linspace(82, 126, 9)): o = sp(s); L = 10 + 7 * math.sin(math.pi * (i + 1) / 10); bones(m, [o, o + A(-3.6, -1, L * .35), o + A(-3.0, -2, L * .75), o + A(1.5, -2.6, L)], 1.0, 4)
    o = sp(137) + A(-2.5, 0, 1); orb(m, o, (5.4, 8.4, 5.2), lambda d, n: 'Cream' if n[2] > -.2 else 'CreamD', 2, lambda v: 1 - .28 * max(0, -v[1]) * (1 if abs(v[2]) > .2 else .7)); m.stone(o + A(-4.3, -.5, 1.4), (1.5, 2.2, 1.9), 'Ink', 3, 12, flat=-9, group='eye'); m.stone(o + A(-5.1, -.5, 1.3), (.9, 1.1, 1.0), 'Glow', 3, 10, flat=-9, group='eye'); bones(m, [o + A(-1.5, 4, -3.4), o + A(-3.0, -1, -5.0), o + A(-2.0, -7.5, -3.6)], 1.5, 4)
    for e in (0, 1): bones(m, [o + A(-2.0 - e, 3 + e, 3.4), o + A(-5.5 - e, 6, 7.5), o + A(-7.5, 3 - 2 * e, 11 - 2 * e)], 1.2, 5)
    # правый бок: пещерный городок
    for i, (s, z, w, H, door) in enumerate(((84, 17, 2.4, 6.4, 1), (93, 17.4, 1.6, 4.4, 0), (101, 17, 2.8, 7.4, 1), (111, 17.4, 1.7, 4.6, 0), (121, 17, 2.6, 7, 1), (131, 17.4, 1.7, 4.4, 0), (112, 49.2, 2.2, 6, 1), (121, 50, 1.5, 4, 0), (129, 49.2, 2.4, 6.4, 1), (139, 50, 1.5, 4, 0), (106, 34, 1.5, 4, 0), (118, 36, 1.6, 4.2, 0), (127, 35, 1.4, 3.8, 0), (136, 37, 1.6, 4.2, 0))):
        x = max(spot(1, s + d, z + H * f)[0] for d in (-w, 0, w) for f in (.2, .9)) + .3; y = -s; b = z + (0 if door else 1.4); D = lambda k, xx: [A(xx, y + w * k * a, b + (H - (0 if door else 1.4)) * q * (1 + (k - 1) * .25)) for a, q in ((-1, 0), (-1, .66), (-.6, .92), (0, 1.04), (.6, .92), (1, .66), (1, 0))]
        a, c, d = D(1.45, x + .7), D(1.0, x + 1.0), D(1.0, x + .3); back_ = D(1.6, x - 3)
        m.net([back_, a, c, d], lambda i_, j, cc, n, i=i: ('CreamD', 'Cream', 'TerraD')[i_], 'door'); [W.tri(m, 'GlowGold', (d[0], d[e], d[e + 1]), (1, 0, 0), 'glowwin') for e in range(1, 6)]
        if door: W.quad(m, 'TerraM', *[A(x - 1.5, y + e * w * 1.7, b + H * 1.14) for e in (-1, 1)], *[A(x + 4.0, y + e * w * 1.9, b + H * .84) for e in (1, -1)], (.4, 0, 1), 'awn'); W.quad(m, 'TerraD', *[A(x - 1.5, y + e * w * 1.7, b + H * 1.12) for e in (-1, 1)], *[A(x + 4.0, y + e * w * 1.9, b + H * .82) for e in (1, -1)], (-.4, 0, -1), 'awn'); [m.beam((x + 3.6, y + e * w * 1.8, b - .8), (x + 3.6, y + e * w * 1.8, b + H * .84), .4, .4, 'TrunkD', bevel=0) for e in (1, -1)]
    for s, z0, z1 in ((90, -2, 17), (115, 17, 34), (124.5, 33, 49)):      # лестницы
        a, b = spot(1, s, z0, 4.6), spot(1, s, z1, .9)
        for e in (-1, 1): m.beam(a + A(0, e * 1.1, 0), b + A(0, e * 1.1, 1.6), .45, .45, 'Trunk', bevel=0)
        for u in np.linspace(.1, .93, 6): p = a + (b - a) * u; m.beam(p + A(.1, -1.2, 0), p + A(.1, 1.2, 0), .35, .35, 'TrunkD', bevel=0)
    # зелень и камни на уступах и у подножия
    for sg, s, z, l, H, r in ((-1, 64, 0, 1.5, 12, 1.6), (1, 60, 0, 1.5, 10, 1.4), (-1, 112, 0, -1, 8, 1.2), (1, 106, 0, -1, 9, 1.2), (1, 142, 0, -1, 7, 1.1)): cactus(m, tuple(spot(sg, s, max(z, .1), l) * A(1, 1, 0) + A(0, 0, z or -1.6)), H + 1.6 * (not z), r, yaw=70 + 20 * sg + s, arms=((1, .4, .75), (-1, .55, .9)) if int(s) % 3 else ((1, .45, .85),))
    for sg, s, l, H, q in ((-1, 28, 1, 12, 1), (1, 40, 1, 13, 2), (1, 78, -2, 11, 4)): palm(m, tuple(spot(sg, s, .1, l) * A(1, 1, 0)), H, q, (sg * -1.5, 3 * (-1) ** q))
    for sg in (1, -1):
        for i, (s, l, a, c) in enumerate(((4, 3, 7, 3), (22, 2, 8, 4), (50, 1, 9, 4.4), (80, -1, 11, 5), (99, -1, 9, 4), (128, -2, 12, 6))): W.heap(m, tuple(spot(sg, s, .1, l) * A(1, 1, 0) + A(0, 0, -2.4)), (a * .62, a, c + .6), i + 3 + sg, 12)
        for i, (s, l, a) in enumerate(((14, 5, 2.4), (34, 4, 3), (70, 3, 3.4), (112, 1, 3), (138, 0, 3.6))): m.stone(tuple(spot(sg, s + sg, .1, l) * A(1, 1, 0) + A(0, 0, -.5)), (a, a * 1.2, a * 1.2), W.shade(('terra', 'cream')[(i + (sg > 0)) % 2]), i + 5, 11, flat=-.6)
    def cap(sg, s): j = float(np.interp(s, S_, range(len(S_)))); i = int(j); f = lambda e: NET[2][e if sg < 0 else N - 1 - e]; return f(i) + (f(i + 1) - f(i)) * (j - i)
    for sg, s, H, r in ((-1, 47, 5.4, .9), (1, 66, 5.8, 1.0)): p = cap(sg, s); cactus(m, tuple(p + A(sg * .8, 0, -.5)), min(H, 7 - (p[2] - h.road(s))), r, ((sg, .45, .9),), 70, False)
    back = lambda t: t[3] in ('round', 'cloth', 'fall', 'hard', 'collar', 'tube') and abs(t[1][:, 0]).max() < 26 and t[1][:, 1].max() < -146 and unit(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0]))[1] > .4; m.t[:] = [t for t in m.t if not back(t)]
    for t in m.t:
        for q in t[1]:
            q[2] = max(q[2], -5); q[0] = min(62, max(-62, q[0]))
            if abs(q[0]) < 31.2: q[2] = min(q[2], h.road(-q[1]) - 1.6)

@K.prop
def hill_desert_pit(m):
    # сухое русло: растрескавшаяся глина, на ней рёбра и череп исполина, рухнувшая колонна, кактусы
    r = np.random.default_rng(5); R = ragged(56, 98, 16, .16, 3, 3.0); S = [(r.uniform(-28, 28), r.uniform(-49, 49)) for _ in range(24)]
    for i, q in enumerate(cells(R, S, 1.5)):
        if len(q) > 2 and abs(area(q)) > 12: plate(m, q, -4, -.9 + .3 * (i % 3), ('SandM', 'TerraL', 'SandM', 'Sand')[i % 4], 'TerraM', 'Sand', .7, tuple(r.uniform(-.03, .03, 2)), bottom=False)
    q = ragged(54, 96, 16, .16, 3, 3.0); [W.tri(m, 'TerraD', [A(*p, -2.1) for p in ((0, 0), q[i], q[(i + 1) % 16])], (0, 0, 1), 'mark') for i in range(16)]
    cord(m, W.spline([(-3, 30, .2), (-1, 18, 1.4), (1, 4, 1.8), (-1, -10, 1.2), (-4, -22, .0)]), W.steps([.6, 1.5, 1.9, 1.6, .8]), lambda s, c, n: ('Cream', 'CreamD')[int(s * 22) % 2], 22, 6, .14, 0, True, 'bone')
    for i, y in enumerate((22, 14, 6, -2, -10)):
        H = (7, 9.6, 10.6, 9.4, 6.6)[i]
        for s in (1, -1):
            if (i, s) != (1, 1): bones(m, [(0, y, 1), (s * 9, y - 1, H * .45), (s * 10.5, y - 2, H * .9), (s * 5.5, y - 3, H)], 1.15, 5)
    o = A(-3, 41, 2.6); orb(m, o, (6, 8, 5), lambda d, n: 'Cream' if n[2] > -.1 else 'CreamD', 2, lambda v: 1 - .25 * max(0, v[1]))
    for s in (1, -1): m.stone(o + A(s * 3.7, 2.4, 1.9), (1.8, 2.0, 1.6), 'Ink', 3, 10, flat=-9, group='eye'); bones(m, [o + A(s * 3.5, -3, 3), o + A(s * 9, -4, 5), o + A(s * 9.5, 1, 8)], 1.3, 5)
    drum(m, (20, 24, 3.0), (90, 0, 30), 11, 4.0, 1); drum(m, (24, 7, 2.6), (84, 0, -14), 7, 3.8, 2, 'Terra'); drum(m, (-23, -14, -1.5), (6, -8, 0), 8.5, 4.0, 3); drum(m, (17, -28, 2.6), (80, 0, 110), 9, 3.8, 4)
    cactus(m, (-24, 16, -2), 11, 1.6, yaw=30); cactus(m, (25, -14, -2), 12, 1.7, yaw=-20); cactus(m, (-13, -40, -2), 8.5, 1.3, ((1, .45, .85),), 60); cactus(m, (12, 45, -2), 7.5, 1.2, ((-1, .45, .85),), 10)
    for i, (x, y, a, b, c) in enumerate(((-31, 28, 10, 13, 5), (32, 34, 9, 11, 4), (33, -4, 8, 14, 4.4), (-32, -6, 8, 12, 4), (-28, -36, 12, 10, 5), (27, -42, 12, 10, 5), (0, -52, 13, 6, 3.4))): W.heap(m, (x, y, -3), (a, b, c), i + 2, 16)
    for t in m.t:
        for q in t[1]: q[2] = min(max(q[2], -5), 12)

@K.prop
def hill_desert_land(m):
    # уступ каньона, на лице каменный круг со светящейся лапой, по углам обломанные колонны
    m.lit = lambda v: .5 if v[1] > 1 else 0
    r = np.random.default_rng(4); Zl = ((-5, 'sand', 3.4), (2.4, 'terra', 0), (6.6, 'cream', 1.4), (9, 'terra', .1), (13, 'cream', 1.2), (30, 'x', 0)); L = [(A(-32.4, -s, 0), A(-1, 0, 0), s, 0) for s in (42, 36, 30, 24, 18, 12, 7, 2)] + [(A(-31.4, -.4, 0), A(-.72, .7, 0), 0, .5)] + [(A(x, 0, 0), A(0, 1, 0), 0, 1) for x in (-28.5, -24.5, -20, -15.5, -11, -5.5)]
    B = L + [(A(0, 0, 0), A(0, 1, 0), 0, 1)] + [(p * A(-1, 1, 1), n * A(-1, 1, 1), s, t) for p, n, s, t in reversed(L)]; G = [[] for _ in range(4 + 10)]
    for j, (p, n, s, t) in enumerate(B):
        H = h.ramp(s); q = H / h.low; e = 3 + 7 * q; w = .4 * math.sin(j * 1.4) + .5 * math.sin(j * 2.9); top = H - 3 - .6 * w * q; f = lambda z: (3.0 + e * (1 - max(z, 0) / max(H, 1)) * (1 - .55 * t) + (.7 if j % 2 else -.7) + 1.1 * w * q * (1 - .4 * t)); rows = [(f(min(z, top)) + o * k * (z < top), max(min(z, top), -5)) for i in reversed(range(5)) for z, o, k in ((Zl[i + 1][0], Zl[i][2], .6), (Zl[i][0], Zl[i][2], 1))]
        cap = [(-3, H - 3.2), (.1 * (1 - t), H - .6 - 1.8 * t), (2.8, (H + 1.4 + .7 * w) * (1 - t) + (H - 2.2) * t), (f(top) + 1.5, H - 1.0 - 2.6 * t)]
        for i, (o, z) in enumerate(cap + rows): v = p + n * (o); G[i].append(A(v[0], v[1], max(z, -5)))
    m.net([g[::-1] for g in G], lambda i, j, c, n: ('Sand' if n[2] > 0 else 'SandM') if i < 4 else 'Sand' if n[2] > .55 else 'TerraD' if n[2] < -.6 else tone(Zl[4 - (i - 4) // 2][1], n, 1), 'hill')
    T = [[A(x, -s, h.ramp(s) - 3) for x in (31, 0, -31)] for s in np.linspace(0, 42, 9)]; m.net([g[::-1] for g in T], 'Sand', 'lid')
    y = 6.0; C = (0, y, 7.0); m.cyl((0, y - 3, 7), (0, y + 1.6, 7), 7.8, 7.2, 'CreamD', 18); m.cyl((0, y + 1.6, 7), (0, y + 2.2, 7), 6.8, 6.4, 'Terra', 18); W.sign(m, W.PAW, (0, y + 2.2, 7), (0, 1, 0), 3.9, 'GlowGold', .12)
    for i in range(12): a = TAU * (i + .5) / 12; m.stone((7.2 * math.sin(a), y + 1.4, 7 + 7.2 * math.cos(a)), (1.2, 1.0, 1.2), ('Gold', 'Cream')[i % 2], i, 8, flat=-9)
    for s in (1, -1):
        drum(m, (s * 38, 4, -3), (0, 0, 10), 17.5 if s > 0 else 12, 3.4, 5 + s); m.box((s * 38, 4, .6), (9.6, 9.6, 2.4), 'CreamD', bevel=.5); W.heap(m, (s * 36, 11, -2), (10, 5, 4.4), 4 + s, 16); W.heap(m, (s * 45, -16, -2), (7, 13, 5), 7 + s, 16); W.heap(m, (s * 41, -34, -2), (6, 9, 3), 9 + s, 14); W.heap(m, (s * 15, 11.5, -2), (9, 4.4, 3.4), 3 + s, 14)
        cactus(m, (s * 46, -4 - 3 * s, -1), 10 + 2 * s, 1.5, yaw=40 * s)
    drum(m, (-47, 11, 1.4), (84, 0, 60), 7, 3.2, 9); palm(m, (45, -24, 0), 15, 2, (3, 2))
    for t in m.t:
        for q in t[1]:
            q[2] = max(q[2], -5)
            if abs(q[0]) < 31.2 and q[1] < 3: q[2] = min(q[2], h.ramp(max(0, -q[1])) - 1.6)
K.done()
