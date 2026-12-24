"""Общее для великанов: круглые глаза с веками и бликами, гранёные шары, лепка куска тела в модель. Пользуются giant_worm, giant_octopus, giant_hippo."""
import math
from lib import *
one = lambda n: {n: 1.0}

def ball(m, c, r, col, bn, group, n=(7, 10), rot=(0, 0, 0), cut=1.0, mirror=True):
    """Гранёный шар кольцами вдоль -Y. col: цвет или список поясов, cut: доля шара."""
    R = rotm(*rot); r = A(*(r if hasattr(r, '__len__') else (r, r, r))); G = []
    for i in range(n[0] + 1):
        a = math.pi * i / n[0] * cut; y, k = -math.cos(a), math.sin(a)
        G.append([A(*c) + (A(0, y, 0) * r) @ R.T] if k < 1e-6 else [A(*c) + (A(k * math.cos(2 * math.pi * j / n[1]), y, k * math.sin(2 * math.pi * j / n[1])) * r) @ R.T for j in range(n[1])])
    m.loft(G, [col] if isinstance(col, str) else col, [bn if isinstance(bn, dict) else one(bn)] * len(G), group, mirror=mirror)

def eye(m, o, r, d, iris='Iris', skin=('Main', 'Deep'), head='Head', n='', pupil=1.0, lid=24, low=True, flat=1.0):
    """Живой глаз: белок, радужка, зрачок, два блика, верхнее веко отдельной костью (LidL; закрывается поворотом на -114..-124, верх глаза при этом остаётся под ним), нижнее стоит. d: куда смотрит. Имена костей EyeL и LidL + n."""
    o, D = A(*o), unit(A(*d)); X = unit(np.cross(A(0, 0, 1), D)); U = np.cross(D, X); e, l = 'EyeL' + n, 'LidL' + n
    az = math.degrees(math.atan2(D[0], -D[1])); ball(m, o, r, 'White', head, 'eye', (7, 12), (0, 0, az))
    disc = lambda k, a0, x=0, z=0, q=10: [[o + (D * math.cos(g) + (X * math.cos(a) + U * math.sin(a)) * math.sin(g) + X * x + U * z) * r * k for a in np.arange(q) * 2 * math.pi / q] for g in np.radians([a0, a0 * .5])] + [[o + (D + X * x + U * z) * r * k]]
    shine = lambda k, *q: [[o + unit(p - o) * r * k for p in ring] for ring in disc(1, *q)]  # каждая точка блика на сфере k: выше он проткнул бы закрытое веко
    m.loft(disc(1.03, 50 * pupil, q=12), [iris], [one(e)] * 3, 'eye'); m.loft(disc(1.065, 33 * pupil), ['Dark'], [one(e)] * 3, 'eye')
    m.loft(shine(1.115, 13, -.22, .27, 7), ['Glow'], [one(e)] * 3, 'eye'); m.loft(shine(1.115, 7, .24, -.2, 5), ['Glow'], [one(e)] * 3, 'eye')
    shell = lambda g0, g1, k, bn, c: m.loft([[o + (X * math.cos(a) + D * math.sin(a) * math.sin(g) + U * (math.sin(a) * math.cos(g))) * r * k for a in np.linspace(0, math.pi, 10)] for g in np.radians(np.linspace(g0, g1, 5))], c, [one(bn)] * 5, 'eye')
    shell(-122, lid, 1.21, l, [skin[1], skin[0], skin[0], skin[1]])
    if low: shell(128, 172, 1.12, head, [skin[1], skin[0], skin[0], skin[0]])
    return D, X, U

def lump(m, bn, parts, lo, hi, h, tris, color, group, soft=.3, tidy=False, cut=()):
    """Кусок тела из шаров parts [(кость, центр, радиусы, поворот, слияние)...]. Возвращает поле для посадки деталей."""
    b = Body()
    for q in parts: b.ball(q[0] or bn, q[1], q[2], q[3] if len(q) > 3 else (0, 0, 0), k=q[4] if len(q) > 4 else .5)
    for q in cut: b.carve(*q)
    V, F = b.mesh(lo, hi, h, tris)
    if tidy: V, F = b.tidy(V, F)
    m.body(V, F, b.weights(V, soft), color, group); return b

def hit(b, o, d, far=16):
    """Куда попадает луч из o вдоль d: точка на теле и нормаль."""
    o, d = A(*o), unit(A(*d)); T = np.linspace(0, far, 400); h = b.field(o + d * T[:, None]); j = np.argmax(h < 0)
    if not (h < 0).any(): return None, None
    p = o + d * T[j]; e = np.eye(3) * .08; f = b.field(np.concatenate([p + e, p - e])); return p, unit(f[:3] - f[3:])
