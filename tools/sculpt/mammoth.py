"""Ледяной мамонт: шуба ярусами до земли, ледяные плиты со светящимися швами, закрученные бивни, хобот из четырёх костей."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
import lib
HEAD = (0, -3.7, 8.35); PITCH = 6; K = 1.3
m = Model('frost_mammoth', dict(Main='#46639c', Skin='#3a4c7a', Mane='#7296d4', Light='#aecbf5', Pale='#e6efff', Dark='#222e52', Deep='#324879', Ivory='#ffe9bf', Ice='#a4e4ff', IceDark='#58aeea', Glow='#45f0ff', GlowEye='#ffc62e'), {
 'Body': (None, (0, 3.2, 5.8), (0, .4, 6.4)), 'Chest': ('Body', (0, .4, 6.4), (0, -2.2, 6.9)), 'Head': ('Chest', (0, -2.6, 7.6), (0, -4.9, 7.6)),
 'Trunk1': ('Head', (0, -5.7, 7.6), (0, -6.5, 5.4)), 'Trunk2': ('Trunk1', (0, -6.5, 5.4), (0, -6.6, 3.5)), 'Trunk3': ('Trunk2', (0, -6.6, 3.5), (0, -7.0, 1.9)), 'Trunk4': ('Trunk3', (0, -7.0, 1.9), (0, -8.5, 2.1)),
 'EarL': ('Head', (1.6, -3.3, 8.3), (3.0, -2.7, 7.0)),
 'LegFL1': ('Chest', (1.5, -1.8, 5.0), (1.55, -1.9, 2.6)), 'LegFL2': ('LegFL1', (1.55, -1.9, 2.6), (1.55, -2.1, .3)),
 'LegBL1': ('Body', (1.4, 3.2, 4.8), (1.45, 2.9, 2.5)), 'LegBL2': ('LegBL1', (1.45, 2.9, 2.5), (1.45, 3.1, .3)),
 'Tail': ('Body', (0, 4.9, 6.0), (0, 5.7, 3.6))})

# тело: горб над плечами, покатая спина, ноги-столбы
b = Body()
b.ball('Chest', (0, -1.1, 6.4), (2.15, 2.2, 2.45), k=.6).ball('Chest', (0, -.7, 8.35), (1.35, 1.6, 1.0), k=.8).ball('Body', (0, 1.4, 5.95), (2.05, 2.4, 2.1), k=.6).ball('Body', (0, 3.2, 5.6), (1.85, 1.65, 2.0), k=.6)
b.limb('Chest', (0, -1.6, 7.3), (0, -3.6, 7.9), 1.7, 1.3, .5)
b.limb('LegFL1', (1.45, -1.7, 5.0), (1.55, -1.9, 2.6), 1.15, .9, .4).limb('LegFL2', (1.55, -1.9, 2.6), (1.55, -2.05, .7), .9, .95, .3).ball('LegFL2', (1.55, -2.15, .5), (1.05, 1.1, .6), k=.25)
b.limb('LegBL1', (1.35, 3.2, 4.8), (1.45, 2.9, 2.5), 1.2, .88, .4).limb('LegBL2', (1.45, 2.9, 2.5), (1.45, 3.05, .7), .88, .92, .3).ball('LegBL2', (1.45, 2.95, .5), (1.0, 1.05, .6), k=.25)
b.slab((0, 0, .02), (0, 0, -1), .04)
V, F = b.mesh((0, -5.4, -.2), (3.2, 5.4, 9.9), .14, 1100); m.body(V, F, b.weights(V), 'Main')
m.under('Skin', [(-4, 2.4), (6, 2.4)], (0, 4))

def bone_y(y): return 'Chest' if y < .6 else 'Body'
def coat(z, count, L, w, color, out=.3, y0=-1.6, y1=3.2, t0=0, t1=1, half=.5, tip=None, thick=.32, lift=0.0):
    """Ярус шубы: пряди висят вниз по кругу от груди (t = 0) через бок к хвосту (t = 1)."""
    ln = y1 - y0; q = math.pi / 2 * 1.9; S = 2 * q + ln
    for i in range(count + 1):
        t = t0 + (t1 - t0) * (i + half * .999) / count
        if t > t1 + 1e-6: continue
        s = t * S
        if s < q: a = s / 1.9; c, o = A(0, y0, z), A(math.sin(a), -math.cos(a), 0)
        elif s < q + ln: c, o = A(0, y0 + s - q, z), A(1, 0, 0)
        else: a = (s - q - ln) / 1.9; c, o = A(0, y1, z), A(math.cos(a), math.sin(a), 0)
        mid = abs(o[0]) < .02; o = A(0, o[1], 0) if mid else o
        T = np.linspace(.2, 3.6, 90); h = b.field(c + o * T[:, None]); j = np.argmax(h > 0) if (h > 0).any() else -1; p = c + o * (T[j] - .1)
        l = L(t) if callable(L) else L; dn = A(0, 0, -1)
        m.lock([p - dn * l * .12, p + o * out * l + dn * l * .4, p + o * out * .45 * l + dn * l + A(0, .12 * l, 0)], w, w * thick, tuple(o + A(0, 0, lift)), [color, tip or color], bone_y(p[1]), 'fur', n=3, w0=.8, peak=.35, mirror=not mid)
coat(3.7, 13, lambda t: 2.7 + .3 * math.sin(math.pi * t), .66, 'Dark', .13, half=0)
coat(4.75, 12, 2.5, .68, 'Deep', .17, half=1)
coat(5.75, 12, 2.3, .68, 'Main', .2, half=0)
coat(6.75, 11, 2.1, .66, 'Mane', .24, y1=2.6, half=1)
coat(7.6, 9, 1.9, .62, 'Light', .28, y0=-1.3, y1=1.2, half=0)

for x, y, bn in ((1.55, -1.95, 'LegFL2'), (1.45, 2.95, 'LegBL2')):     # мех на ногах до копыт
    m.fur([(x, y, 3.6), (x, y, 2.4), (x, y - .1, 1.2)], (1.0, 1.05), (.0, .35), 7, (1.7, 1.6), .5, ['Deep', 'Dark'], bn, arc=(20, 340), out=.12, up=(-1, 0, 0), group='fur', thick=.3, n=3)
# голова: высокий купол из плоскостей
m.head([(-1.1, [(0, 1.35), (.8, 1.15), (1.3, .4), (1.35, -.4), (.95, -1.1), (0, -1.2)]),
        (-.2, [(0, 2.0), (.85, 1.75), (1.42, .65), (1.5, -.35), (1.1, -1.25), (0, -1.35)]),
        (.7, [(0, 1.95), (.78, 1.7), (1.22, .6), (1.32, -.45), (1.05, -1.3), (0, -1.45)]),
        (1.25, [(0, 1.25), (.66, 1.1), (.92, .35), (1.12, -.5), (.95, -1.3), (0, -1.5)]),
        (1.7, [(0, .2), (.55, .15), (.72, -.25), (.86, -.75), (.76, -1.3), (0, -1.45)]),
        (1.95, [(0, -.35), (.46, -.35), (.6, -.6), (.66, -.9), (.55, -1.25), (0, -1.35)])], 'Skin')
EYE = ((1.06, -1.0, -.12), (.86, -.52, .1))
m.decal('Dark', *EYE, [(-.7, -.56), (-.45, .0), (.7, .68), (.8, .34), (.22, -.3), (-.26, -.5)], 'head')
m.decal('GlowEye', *EYE, [(-.33, -.24), (-.25, .03), (.48, .46), (.56, .22), (.15, -.18)], 'head')
m.decal('Dark', *EYE, [(.09, -.18), (.055, .1), (.13, .28), (.185, .0)], 'head')
m.lock([(.45, -1.75, .0), (1.0, -1.36, .34), (1.62, -.3, .95)], .3, .22, (.6, -.5, .7), ['Skin'], 'Head', 'brow', n=4, w0=.55, peak=.5)      # тяжёлая бровь нависает
# лёд на лбу: щит из двух плит с трещиной, корона осколков в меху
def slab(ring, h, at, rot, bone, group, k=1.0, cols=('IceDark', 'Ice', 'Ice'), top=.55, peak=(0, 0), mirror=True, base=.35):
    """Глыба льда: неровный контур, скошенные бока, смещённая верхняя грань."""
    R = rotm(*rot); G = [[A(x, y, -base) for x, y in ring], [A(x * 1.04, y * 1.04, h * .45) for x, y in ring], [A(x * top + peak[0], y * top + peak[1], h * (1 + .25 * ((i % 3) - 1))) for i, (x, y) in enumerate(ring)]]
    m.loft([[(p * k) @ R.T + A(*at) for p in g] for g in G], list(cols), [{bone: 1.0}] * 3, group, mirror=mirror)
BROW = [(.06, -1.05), (.5, -.72), (.92, .0), (.7, .75), (.06, .95)]
slab(BROW, .34, (.0, -.95, 1.35), (52, 8, 0), 'Head', 'helm', top=.6, peak=(.14, .02))
R = rotm(52, 0, 0); m.loft([[A(x, y, z_) @ R.T + A(0, -.95, 1.35) for x, y in ((-.16, -.72), (.16, -.72), (.16, .95), (-.16, .95))] for z_ in (-.4, .2)], ['Glow'], [{'Head': 1.0}] * 2, 'helm', mirror=False)
for x, y, z, l, w, c in ((0, .0, 1.8, 2.0, .4, 'Ice'), (.55, .1, 1.7, 1.6, .34, 'IceDark'), (.95, .25, 1.1, 1.4, .3, 'Ice')): m.lock([(x, y, z), (x * 1.25, y + .1, z + l * .6), (x * 1.55, y + .3 * l, z + l)], w, w * .8, (0, -1, .2), [c], 'Head', 'helm', n=2, sides=5, w0=.9, peak=.4, mirror=x > 0)
# уши: меховая кромка
for c, o, k in (('Mane', 0, 1), ('Dark', -.12, .7)): m.lock([(1.15, .4 + o, .65), (2.3, .8 + o, .75), (2.35, 1.1 + o, -1.15)], .66 * k, .16, (.25, -1, .2), [c], 'EarL', 'ears', n=5, w0=.55, peak=.5)
# крылья меха от щёк вбок и назад
for p, w, c in (([(1.15, -.45, .1), (1.95, .1, .15), (2.45, 1.35, .15)], .42, 'Mane'), ([(1.15, -.55, -.4), (2.0, -.15, -.65), (2.35, .8, -1.2)], .46, 'Light'), ([(1.0, -.65, -.85), (1.6, -.45, -1.6), (1.65, .25, -2.5)], .46, 'Light')):
    m.lock(p, w, .17, (.8, -.55, .1), [c], 'Head', 'ruff', n=4, w0=.75, peak=.3)
for x, y, l, c in ((0, -.55, 1.9, 'Pale'), (.5, -.55, 1.7, 'Pale')): m.lock([(x, y - .1, -1.15), (x * 1.1, y - .45, -1.15 - l * .45), (x * .85, y - .1, -1.15 - l)], .42, .16, (0, -1, 0), [c], 'Head', 'ruff', n=4, w0=.8, mirror=x > 0)    # борода
m.fur([(0, -.35, .55), (0, .5, .75), (0, 1.5, .3)], (1.35, 1.5), (.0, .3, .6), 5, (1.6, 2.2), (.5, .66), ['Pale', 'Pale', 'Light'], 'Head', arc=(0, 105), out=.24, up=(0, 0, 1), group='ruff')     # копна от темени назад
m.place(('head', 'helm', 'ears', 'ruff', 'brow'), HEAD, (PITCH, 0, 0), K)
# хобот и бивни (в мировых координатах)
def pipe(path, r, n, sides, colors, bones, group, tip=False, mirror=False, border=(), wave=0.0, turn=.5):
    """Труба вдоль кривой, кольца без перекрута. r(s) радиус."""
    P = [A(*p) for p in path]; T = np.linspace(0, 1, n + 1); R, W, C = [], [], []; x = A(1, 0, 0)
    for b_ in border: T[np.argmin(np.abs(T[1:-1] - b_)) + 1] = b_
    for i, s in enumerate(T):
        c = lib._bez(P, s); d = unit(lib._bez(P, min(1, s + .02)) - lib._bez(P, max(0, s - .02))); x = unit(x - d * (x @ d)); u = np.cross(x, d); k = r(s) * (1 + wave * (1 if i % 2 else -1))
        R.append([c] if tip and i == n else [c + x * k * math.cos(2 * math.pi * (j + turn) / sides) + u * k * math.sin(2 * math.pi * (j + turn) / sides) for j in range(sides)]); W.append(lib._chain(bones, s)); C.append(colors[sum(s >= b_ - 1e-9 for b_ in border)])
    m.loft(R, C, W, group, mirror=mirror)
pipe([(0, -5.5, 8.0), (0, -7.6, 6.4), (0, -5.8, 2.6), (0, -7.3, -.5), (0, -9.2, 3.4)], lambda s: .99 - .58 * s, 15, 8, ['Skin'], [('Trunk1', 0), ('Trunk2', .3), ('Trunk3', .55), ('Trunk4', .78)], 'trunk', wave=.045)
pipe([(.72, -4.2, 7.9), (1.9, -7.0, 1.5), (5.6, -10.4, 2.3), (1.3, -10.7, 8.6)], lambda s: .62 * (1 - .8 * s ** 1.5) * min(1, .7 + 3 * s) + .03, 13, 6, ['Ivory', 'Pale', 'Ice'], 'Head', 'tusk', True, True, (.62, .78))

# накидка снежного меха по хребту
m.fur([(0, -2.9, 7.5), (0, -.8, 7.2), (0, 1.6, 6.4), (0, 4.6, 5.0)], 2.3, (.0, .13, .27, .42, .57, .72, .86), 6, (2.3, 2.0), .68, ['Pale', 'Pale', 'Pale', 'Light', 'Light', 'Mane', 'Main'], lambda s: 'Chest' if s < .5 else 'Body', arc=(0, 100), out=.2, up=(0, 0, 1), surf=b, thick=.3, n=3)
# панцирь: пары ледяных глыб вдоль хребта, между ними светится трещина и растут осколки
S1 = [(.12, -1.15), (.85, -1.0), (1.45, -.25), (1.25, .75), (.55, 1.2), (.12, .95)]
def top(y):   # высота спины
    T = np.linspace(4, 11, 200); h = b.field(np.stack([T * 0, T * 0 + y, T], 1)); return T[np.argmax(h > 0)]
for y, k, rx, bn, h in ((-.7, 1.35, -4, 'Chest', .75), (1.6, 1.2, -22, 'Body', .65), (3.6, .95, -36, 'Body', .55)):
    z = top(y) + .5; slab(S1, h, (0, y, z), (rx, 24, 0), bn, 'plates', k, peak=(.32, .1))
    R = rotm(rx, 0, 0); m.loft([[A(x, yy, zz) @ R.T * k + A(0, y, z) for x, yy in ((-.2, -1.0), (.2, -1.0), (.2, .95), (-.2, .95))] for zz in (-.4, .24)], ['Glow'], [{bn: 1.0}] * 2, 'plates', mirror=False)
for x, y, dz, l, w, c, bn in ((0, -1.45, .2, 2.0, .42, 'IceDark', 'Chest'), (0, -.6, .3, 3.1, .6, 'Ice', 'Chest'), (.75, -.5, .2, 2.1, .44, 'IceDark', 'Chest'), (0, 1.0, .2, 2.1, .46, 'Ice', 'Body'), (.6, 1.5, .1, 1.5, .34, 'IceDark', 'Body'), (0, 2.0, .2, 1.5, .34, 'IceDark', 'Body'), (0, 3.2, .2, 1.4, .34, 'Ice', 'Body')):
    z = top(y) + dz; m.lock([(x, y, z - .3), (x * 1.35, y + .1 * l, z + l * .55), (x * 1.8, y + .45 * l, z + l)], w, w * .85, (0, -1, .3), [c], bn, 'plates', n=2, sides=5, w0=.8, peak=.4, mirror=x > 0)
# наплечная глыба с трещиной
SH = [(-1.15, -.5), (-.35, -1.15), (.75, -.95), (1.6, -.1), (.95, .95), (-.55, 1.1)]
slab(SH, .6, (2.25, -1.25, 7.0), (0, 72, 0), 'Chest', 'pauldron', 1.05, top=.62, peak=(-.15, 0))
for q in ([(-.75, .75), (-.55, .8), (-.05, .15), (-.2, .05)], [(-.2, .05), (-.05, .15), (.5, .1), (.42, -.05)], [(.25, .06), (.5, .1), (.42, -.05), (.2, -1.3)]): m.decal('Glow', (3, -1.25, 6.9), (1, 0, .15), q, 'pauldron')

# копыта-льдинки и хвост
for x0, y0, bn in ((1.55, -2.15, 'LegFL2'), (1.45, 2.95, 'LegBL2')):
    for a in (-48, 0, 48):
        t = math.radians(a); c = A(x0 + math.sin(t) * .95, y0 - math.cos(t) * 1.0, .0); o = A(math.sin(t), -math.cos(t), 0); x = A(math.cos(t), math.sin(t), 0)
        m.loft([[c + x * w + o * d + A(0, 0, z) for w, d in ((-.36, -.3), (.36, -.3), (.27, .2), (-.27, .2))] for z in (.02,)] + [[c + x * w * .8 + o * d + A(0, 0, .62) for w, d in ((-.36, -.35), (.36, -.35), (.27, .02), (-.27, .02))]], ['Ice'], [{bn: 1.0}] * 2, 'claws')
m.lock([(0, 4.6, 6.6), (0, 5.7, 5.8), (0, 5.6, 4.2)], .3, .3, (0, 1, .3), ['Main'], 'Tail', 'tail', n=4, w0=1, peak=.05, mirror=False)
m.lock([(0, 5.5, 5.0), (0, 6.0, 3.9), (0, 5.6, 2.6)], .5, .4, (0, 1, 0), ['Light'], 'Tail', 'tail', n=4, sides=6, w0=.5, mirror=False)
m.gait = 'walk'
shots(m, face=(A(0, -5, 8.2), 3.4))
