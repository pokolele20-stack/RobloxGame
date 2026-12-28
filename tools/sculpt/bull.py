"""Бык-осколок: фарфоровый исполин, разбитый и собранный обратно. Черепки держит внутренний бык из чистого света.
Силуэт: гора-грудь, шея дугой, рога лирой, за ними костёр гривы из живого света и веер хвоста; вокруг холки висят отколотые черепки.
Поза: голова высоко, подбородок к груди, вес на расставленных передних, хвост трубой.
Главное: 1) крупные черепки с широкими щелями и окнами, из которых бьёт свет; 2) грива и хвост языками света, сзади они занимают весь силуэт; 3) висящие черепки.
Главный миг: черепки разлетаются, сквозь стену идёт бык из света, за стеной куски слетаются обратно.
Кости сверх обычных: Sh* (черепки, у каждого крупного куска своя), Mane* (языки гривы), Float* (висящие черепки)."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez, _chain, _split
m = Model('shatter_bull', dict(Por='#fff3e2', PorD='#c9bccb', Cob='#1d3fd0', CobD='#0e1d6b', Gold='#ffb72b', GoldD='#c9741a', Dark='#0f0b26', Horn='#f3e2c4', Mouth='#7a2450', Volt='#2a35ff', GlowCore='#1fc8ff', GlowVein='#d2fbff', GlowEye='#ffd92e'), {
 'Body': (None, (0, 5.0, 9.6), (0, 0, 10.2)), 'Chest': ('Body', (0, 0, 10.2), (0, -4.6, 11.4)), 'Neck': ('Chest', (0, -4.6, 12.0), (0, -8.2, 14.6)), 'Head': ('Neck', (0, -8.6, 15.0), (0, -13.4, 12.6)), 'Jaw': ('Head', (0, -10.0, 12.6), (0, -12.6, 10.4)),
 'LegFL1': ('Chest', (3.8, -3.6, 9.2), (4.2, -3.2, 5.8)), 'LegFL2': ('LegFL1', (4.2, -3.2, 5.8), (4.2, -3.9, 2.6)), 'LegFL3': ('LegFL2', (4.2, -3.9, 2.6), (4.2, -4.4, .3)),
 'LegBL1': ('Body', (2.5, 6.8, 9.0), (3.1, 5.8, 5.7)), 'LegBL2': ('LegBL1', (3.1, 5.8, 5.7), (3.0, 8.1, 3.6)), 'LegBL3': ('LegBL2', (3.0, 8.1, 3.6), (3.0, 7.4, .3)),
 'ShHump': ('Chest', (0, -2.2, 15.4), (0, -2.2, 17.4)), 'ShHumpL': ('Chest', (3.4, -2.6, 11.6), (5.4, -2.6, 12.4)), 'ShRumpL': ('Body', (2.2, 5.6, 10.8), (4.2, 6.2, 11.4)),
 'ManeA': ('Neck', (0, -7.8, 17.0), (0, -5, 22)), 'ManeB': ('Neck', (0, -5.4, 17.0), (0, -1.5, 23)), 'ManeC': ('Chest', (0, -.6, 17.0), (0, 4.6, 21)), 'ManeDL': ('Neck', (2.4, -6.4, 14.4), (5.6, -2.6, 13)),
 'FloatAL': ('Chest', (7.4, -1.6, 19.6), (8.4, -1.6, 21)), 'FloatBL': ('Chest', (8.0, 1.8, 14.8), (9, 1.8, 16)),
 'Tail': ('Body', (0, 9.2, 11.6), (0, 12.6, 14.4)), 'TailA': ('Tail', (0, 12.6, 14.4), (0, 14.8, 19)), 'TailA2': ('TailA', (0, 14.8, 19), (0, 15.6, 24)), 'TailBL': ('Tail', (.5, 12.6, 14.2), (4.0, 14.6, 17.4)), 'TailBL2': ('TailBL', (4.0, 14.6, 17.4), (7, 15.4, 21)), 'TailCL': ('Tail', (.6, 12.6, 13.6), (5, 14.4, 13.6))}, gait='gallop')
m.objects = (lambda f: lambda **k: f(smooth=14, **k))(m.objects)      # фарфор гранёный: сглаживать нечего

# ---------- масса: гора-грудь, шея дугой, крепкий зад ----------
def mass(t=0.0):
    """t: на сколько тоньше. 0 шкура, больше: бык света внутри."""
    b = Body(); q = lambda r: tuple(max(.2, x - t) for x in r)
    b.ball('Chest', (0, -3.0, 10.7), q((5.0, 4.6, 4.9)), (10, 0, 0), k=1.0).ball('Chest', (0, -1.4, 14.6), q((2.7, 3.7, 2.9)), (-14, 0, 0), k=1.8).ball('Body', (0, 2.8, 10.5), q((3.3, 4.2, 2.9)), (-7, 0, 0), k=1.4).ball('Body', (0, 6.9, 10.2), q((3.3, 2.9, 2.9)), k=1.2)
    b.limb('Neck', (0, -4.4, 13.2), (0, -8.4, 14.8), 3.5 - t, 2.6 - t, 1.4).ball('Chest', (0, -6.6, 9.6), q((2.3, 1.7, 3.0)), (-14, 0, 0), k=1.2)
    b.ball('LegFL1', (4.2, -3.3, 9.0), q((2.1, 2.4, 3.0)), (8, 0, 0), k=.8).limb('LegFL1', (4.0, -3.3, 7.8), (4.2, -3.1, 5.8), 2.05 - t, 1.4 - t * .9, .5).limb('LegFL2', (4.2, -3.1, 5.6), (4.2, -3.9, 2.7), 1.35 - t * 1.1, .9 - t * .9, .3).ball('LegFL2', (4.2, -3.6, 4.1), q((1.15, 1.15, 1.1)), k=.3).limb('LegFL3', (4.2, -3.9, 2.6), (4.2, -4.2, 1.1), .95 - t, 1.15 - t * 1.2, .25)
    b.ball('LegBL1', (2.6, 6.8, 8.7), q((1.95, 2.9, 3.0)), (-14, 0, 0), k=.8).limb('LegBL1', (2.9, 6.2, 7.2), (3.1, 5.6, 5.8), 1.9 - t, 1.3 - t * .8, .5).limb('LegBL2', (3.1, 5.7, 5.7), (3.0, 8.2, 3.8), 1.35 - t * 1.1, .85 - t * .8, .3).limb('LegBL3', (3.0, 8.2, 3.7), (3.0, 7.5, 1.1), .88 - t * .8, 1.1 - t * 1.2, .25)
    return b
b = mass(); b.slab((0, 0, 1.45), (0, 0, -1), .05)
SH, SF = b.mesh((0, -11.5, .4), (7.4, 11, 19), .25, 900)
c = mass(.55)
V, F = c.mesh((0, -12, -.1), (6.6, 11, 18.4), .25, 440); m.body(V, F, c.weights(V, .5), 'GlowCore', 'core')
for t in m.t:      # неон в игре плоский: грани света двух тонов, иначе от быка останется пятно
    n = unit(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])); t[0] = 'GlowVein' if n @ A(.25 * np.sign(n[0]), -.35, .9) > .72 else 'GlowCore'

# ---------- черепки: тело режется плоскостями между точками, у каждого куска золотой край и светящийся излом ----------
import mathutils
def plate(bm0, planes):
    """Кусок замкнутой сетки внутри planes. Возвращает (наружные грани, грани излома)."""
    bm = bm0.copy(); lay = bm.faces.layers.int.new('cut')
    for o, n in planes:
        r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-4, plane_co=o, plane_no=n, clear_outer=True); e = [x for x in r['geom_cut'] if isinstance(x, bmesh.types.BMEdge)]
        if not bm.faces: return [], []
        for f in (bmesh.ops.triangle_fill(bm, edges=e, use_beauty=True, use_dissolve=False, normal=n)['geom'] if e else ()):
            if isinstance(f, bmesh.types.BMFace):
                f[lay] = 1; f.normal_update()
                if f.normal @ mathutils.Vector(n) < 0: f.normal_flip()
    bmesh.ops.triangulate(bm, faces=bm.faces[:]); S, C = [], []
    for f in bm.faces: (C if f[lay] else S).append(np.array([v.co[:] for v in f.verts]))
    bm.free(); return S, C
def solid(T):
    bm = bmesh.new()
    for t in T: bm.faces.new([bm.verts.new(p.tolist()) for p in t])
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); return bm
def shards(T, cells, gap=.2, rim=.17, group='shell', far=9, tilt=13, seed=3, wall='GlowVein', cols={}, deep=.7):
    """cells: [(кость, точка)]. Точки с x > 0 зеркалятся. tilt: наклон разлома в градусах, иначе выходит футбольный мяч."""
    bm0 = solid(T); P = [(n, A(*p)) for n, p in cells]; allp = [q for n, p in P for q in ([p] if p[0] < .01 else [p, p * A(-1, 1, 1)])]
    def plane(p, q):      # одна на двоих: у соседа та же плоскость с обратной стороны, у зеркальной пары зеркальная
        a, c = (p, q) if tuple(p.round(3)) < tuple(q.round(3)) else (q, p); M = abs(p[0] + q[0]) < .01 and np.linalg.norm((p - q)[1:]) < .01
        k1 = tuple(sorted([tuple((p * A(1, 100, 100)).round()), tuple((q * A(1, 100, 100)).round())])); fl = p[0] + q[0] < 0; u, v = (p * A(-1, 1, 1), q * A(-1, 1, 1)) if fl else (p, q); a, c = (u, v) if tuple(u.round(3)) < tuple(v.round(3)) else (v, u)
        r = np.random.default_rng(abs(hash((seed, *a.round(2), *c.round(2)))) % 2**32); d = unit(c - a); e = r.normal(size=3); e = e * A(0, 1, 1) if abs(a[0]) < .01 and abs(c[0]) < .01 else e; d = d if M else unit(d + (e - d * (e @ d)) * math.tan(math.radians(tilt)) * .7)
        o = (a + c) / 2; d = d if (v - u) @ d > 0 else -d; s = A(-1, 1, 1) if fl else A(1, 1, 1); return o * s, d * s
    for n, p in P:
        p0 = tuple(p.round(2)); cut = [(o - d * gap / 2, d) for o, d in (plane(p, q) for q in allp if 1e-6 < np.linalg.norm(q - p) < far)]; S, C = plate(bm0, cut)
        if not S: print('ПУСТО', n, p); continue
        if n is None: continue      # окно: черепка нет, наружу бьёт свет
        for sx in ((1,) if p[0] < .01 else (1, -1)):
            w = {side(n, sx < 0): 1.0}; put = lambda c, T: m.t.append([c, T if sx > 0 else (T * A(-1, 1, 1))[[0, 2, 1]], [w] * 3, group])
            # черепок тонкий: борт светится, изнанка тёмная, под ним виден бык из света
            key = lambda v: tuple(v.round(3)); E, N_, at = {}, {}, {}
            for q in S:
                nn = np.cross(q[1] - q[0], q[2] - q[0])
                for i in range(3): a_, b_ = key(q[i]), key(q[(i + 1) % 3]); E[(a_, b_)] = E.get((a_, b_), 0) + 1; N_[a_] = N_.get(a_, 0) + nn; at[a_] = q[i]
            rimE = [(a_, b_) for a_, b_ in E if (b_, a_) not in E and a_ != b_]; dp = deep * (.45 if n[:4] == 'LegF' or n[:4] == 'LegB' else 1); ctr = np.mean(list(at.values()), axis=0); inn = {v: at[v] + (ctr - at[v]) * .22 - unit(N_[v]) * dp for e_ in rimE for v in e_}
            if inn:
                mid = np.mean(list(inn.values()), axis=0) - unit(sum(N_.values())) * dp * .3
                for a_, b_ in rimE: put(wall, A(at[b_], at[a_], inn[a_])); put(wall, A(at[b_], inn[a_], inn[b_])); put('CobD', A(inn[b_], inn[a_], mid))
            for q in S:
                ins = [q]
                for o, d in cut:
                    nx = []
                    for Q in ins:
                        a, r = _split(Q, [{}] * 3, o - d * rim, d); nx += [x for x, _ in a]
                        for x, _ in r: put('Gold', x)
                    ins = nx
                for x in ins: put(cols.get(p0, cols.get(n, 'Por')), x)
    bm0.free()
# крупные черепки; None это окно
CELLS = [('ShHump', (0, -3.4, 17.4)), ('ShHump', (0, 1.4, 16.2)), ('ShHumpL', (3.0, -1.2, 15.2)), ('ShHumpL', (5.6, -2.4, 10.8)), ('Chest', (2.2, -6.4, 11.6)), (None, (0, -8.2, 9.6)), (None, (0, -5.0, 5.8)), (None, (3.9, 1.5, 11.2)), ('Body', (2.6, 2.4, 8.0)), ('Body', (2.2, 3.4, 13.4)), (None, (0, 5.4, 13.0)),
 ('ShRumpL', (3.6, 6.8, 11.0)), ('ShRumpL', (2.0, 9.6, 10.2)), ('Neck', (0, -8.0, 17.2)), ('Neck', (2.9, -7.6, 14.2)), ('Neck', (0, -8.6, 11.8)), ('LegFL1', (5.1, -3.6, 7.0)), ('LegFL2', (4.3, -3.4, 4.4)), ('LegFL3', (4.2, -4.0, 1.8)), ('LegBL1', (3.9, 6.0, 7.2)), ('LegBL2', (3.1, 6.8, 4.8)), ('LegBL3', (3.0, 7.8, 2.4))]
shards([SH[list(f)] for f in SF], CELLS, gap=.42, rim=.2, deep=.75, seed=3, cols={'LegFL3': 'Cob', 'LegBL3': 'Cob', (0., -3.4, 17.4): 'Cob', (0., 1.4, 16.2): 'Cob', (0., -8., 17.2): 'Cob', (2., 9.6, 10.2): 'Cob'})
H0, HN = (0, -8.0, 9.9), (0, -1, .1)
for kx, th, cc in ((1.0, .5, 'Gold'), (.8, .8, 'GlowVein')): m.badge(cc, [[(0, 2.2 * kx), (1.35 * kx, .5 * kx), (0, -2.4 * kx), (-1.35 * kx, .5 * kx)]], H0, HN, thick=th, bone='Chest', group='heart')
def rosette(o, v, r, n=8, turn=0):
    for i in range(n):
        a = 2 * math.pi * (i + turn) / n; R = lambda x, y: (r * (x * math.cos(a) - y * math.sin(a)), r * (x * math.sin(a) + y * math.cos(a)))
        m.decal('Cob', o, v, [R(-.09, .34), R(.09, .34), R(.22, .66), R(0, 1.0), R(-.22, .66)], 'shell', depth=2, only=('Por',))
    m.decal('Gold', o, v, [(.2 * r * math.cos(k * math.pi / 4), .2 * r * math.sin(k * math.pi / 4)) for k in range(8)], 'shell', depth=2, only=('Por',))
rosette((6.0, -2.6, 11.4), (1, -.1, .15), 2.3); rosette((4.4, 7.0, 10.0), (1, .15, .1), 1.9, turn=.5)
for x0, y0, y1, z in ((2.2, -7, -.5, 5.3), (1.7, 3.6, 10, 5.0)):
    for s in (1, -1): m.paint('Cob', [(A(0, 0, z + .5), (0, 0, 1)), (A(0, 0, z), (0, 0, -1)), (A(s * x0, 0, 0), (-s, 0, 0)), (A(0, y0, 0), (0, -1, 0)), (A(0, y1, 0), (0, 1, 0))], 'shell', only=('Por',))

# ---------- копыта: золото, раздвоены ----------
for bone, x0, y in (('LegFL3', 4.2, -4.35), ('LegBL3', 3.0, 7.35)):
    for s in (-1, 1):
        X = x0 + s * .6; m.loft([[A(X + dx * k * 1.2, y + dy * k * 1.2 + sh, z * 1.1) for dx, dy in ((-.42, .75), (.42, .75), (.46, -.3), (.2 if s > 0 else -.0, -.98), (-.2 if s < 0 else .0, -.98), (-.46, -.3))] for z, k, sh in ((1.4, .82, .16), (.35, 1.1, -.08), (0, 1.14, -.14))], ['Gold', 'Gold'], [{bone: 1.0}] * 3, 'hoof')

# ---------- голова около нуля: широкий лоб, тяжёлая бровь, глубокая морда ----------
R7 = [(-.75, [(0, .7), (.7, .66), (1.05, .2), (.95, -.4), (.55, -.75), (0, -.8)]), (-.1, [(0, 1.02), (.9, .98), (1.4, .45), (1.2, -.3), (.75, -.9), (0, -.95)]), (.5, [(0, 1.0), (.84, .94), (1.24, .42), (1.02, -.28), (.7, -.84), (0, -.9)]),
 (1.0, [(0, .74), (.52, .68), (.76, .26), (.8, -.2), (.62, -.68), (0, -.74)]), (1.5, [(0, .56), (.5, .5), (.72, .14), (.8, -.2), (.6, -.6), (0, -.66)]), (1.95, [(0, .54), (.6, .46), (.94, .06), (.96, -.32), (.64, -.62), (0, -.66)]), (2.35, [(0, .34), (.5, .26), (.76, -.02), (.76, -.34), (.5, -.54), (0, -.58)])]
m.head(R7, 'Por')
m.loft([[A(sx * xx, -f, zz) for sx, xx, zz in ((1, w_, h1), (1, w_ * .8, h0), (-1, w_ * .8, h0), (-1, w_, h1))] for f, w_, h1, h0 in ((.1, .74, -.76, -1.12), (1.0, .64, -.68, -1.14), (1.7, .66, -.62, -1.16), (2.12, .5, -.6, -1.0))], ['PorD'], [{'Jaw': 1.0}] * 4, 'jaw', mirror=False)
for q in ([(-.5, -.35), (.5, -.35), (.78, .5), (0, 1.1), (-.78, .5)], [(-.2, -1.35), (.2, -1.35), (.5, -.35), (-.5, -.35)]): m.decal('Cob', (0, -.7, .95), (0, -.35, 1), q, 'head', depth=1.0, only=('Por',), both=False)      # маска на лбу и переносице
m.decal('Gold', (0, -.7, .95), (0, -.35, 1), [(-.07, -1.3), (.07, -1.3), (.07, 1.0), (-.07, 1.0)], 'head', depth=1.0, only=('Cob',), both=False)
EYE, Z = ((1.0, -.62, .22), (.85, -1, .15)), 1.75; sc = lambda q: [(x * Z, y * Z) for x, y in q]
m.decal('Dark', *EYE, sc([(-.42, -.24), (-.34, .04), (.0, .18), (.36, .3), (.46, .1), (.2, -.2), (-.1, -.32)]), 'head', depth=1.0)
m.decal('GlowEye', *EYE, sc([(-.24, -.12), (-.05, .07), (.27, .19), (.3, .04), (.1, -.16)]), 'head', depth=1.0)
m.decal('Dark', *EYE, sc([(.03, -.14), (.01, .02), (.06, .12), (.13, .02), (.1, -.14)]), 'head', depth=1.0)
for q in ([(-.1, -.36), (.06, -.4), (-.12, -.78), (-.2, -.72)], [(-.2, -.72), (-.12, -.78), (.06, -1.16), (-.02, -1.2)]): m.decal('GlowVein', EYE[0], EYE[1], [(x * 1.7, y * 1.5) for x, y in q], 'head', depth=1.0, only=('Por',))      # трещина от глаза, из неё свет
m.decal('Dark', (.62, -1.95, -.45), (.7, -1, -.1), [(-1.0, -.05), (-1.0, .02), (.55, .1), (.78, .22), (.75, .1), (.55, .0)], 'head', depth=.8, only=('Por',))
m.decal('Dark', (.58, -2.3, .02), (.62, -1, .2), [(-.3, -.15), (-.14, .18), (.24, .14), (.2, -.16)], 'head', depth=.6)      # ноздри
RP = lambda s: A(.55 * math.cos(math.pi * s), -2.36 - .2 * math.sin(math.pi * s), -.3 - .78 * math.sin(math.pi * s)); m.pipe(RP, lambda s: .11, ['Gold'], 'Head', 'ring', n=8, sides=5, tip=False)
m.lock([(.18, -1.12, .7), (.95, -1.02, .74), (2.1, -.05, 1.2)], .27, .26, (.4, -.6, .7), ['Cob', 'Gold'], 'Head', 'brow', n=4, w0=.8, peak=.35, border=.6, zig=.05)      # бровь
m.badge('Gold', [[(0, .62), (.36, .1), (0, -.72), (-.36, .1)]], (0, -.62, 1.02), (0, -.35, 1), thick=.34, group='mark'); m.badge('GlowVein', [[(0, .4), (.21, .06), (0, -.46), (-.21, .06)]], (0, -.64, 1.12), (0, -.35, 1), thick=.3, group='mark')
m.lock([(1.0, .2, .45), (1.9, .25, .5), (2.75, .55, -.05)], .44, .17, (.1, -.8, .5), ['Por', 'Cob'], 'Head', 'ears', n=4, w0=.55, peak=.4, border=.6, zig=.05)
for P, w, c_ in (([(.95, -.25, -.45), (1.4, .1, -.75), (1.35, .8, -1.45)], .4, 'Por'), ([(.6, -.6, -.8), (.8, -.2, -1.35), (.6, .5, -2.1)], .4, 'Cob')): m.lock(P, w, .17, (.7, -.6, -.2), [c_, 'Gold'], 'Head', 'cheek', n=3, border=.72, zig=.04)
HEAD, PITCH, K = (0, -9.3, 15.5), 26, 2.45
m.place(('head', 'jaw', 'ring', 'brow', 'mark', 'ears', 'cheek'), HEAD, (PITCH, 0, 0), K)

# ---------- рога лирой: куски висят на луче ----------
HP = [A(1.8, -8.6, 16.6), A(8.8, -6.4, 14.6), A(12.0, -10.4, 20.0), A(5.8, -11.4, 27.0)]; hr = lambda s: 1.5 * (1 - s) ** .7 + .1; HT = [0, .24, .47, .69, 1.0]
m.pipe(HP, lambda s: hr(s) * .6, ['GlowCore', 'GlowVein'], 'Head', 'horncore', n=9, sides=6, border=(.5,), mirror=True)
for i, (a, z) in enumerate(zip(HT, HT[1:])):
    a += .02 if i else 0; z -= .02 if i < 3 else 0; f = lambda s, a=a, z=z: _bez(HP, a + (z - a) * s); r = lambda s, a=a, z=z: hr(a + (z - a) * s) * (1.0 if i < 3 else 1.05)
    m.pipe(f, r, ['Gold', ('Cob', 'Horn', 'Cob')[i], 'Gold'] if i < 3 else ['Gold', 'Gold'], 'Head', 'horn', n=5 if i < 3 else 6, sides=7, border=(.13, .87) if i < 3 else (.2,), tip=i == 3, mirror=True)

# ---------- живой свет: языки от белого корня к синему концу ----------
def lick(s, w0=.5, peak=.34): return w0 + (1 - w0) * math.sin(math.pi / 2 * s / peak) if s < peak else (1 - (s - peak) / (1 - peak)) ** 1.05
def flame(P, w, t, up, bone, mirror=False, n=7, licks=((.36, 1), (.56, -1)), k=1.0, white=.26):
    """Язык пламени: синяя кайма, в ней свет от белого корня к голубому, по бокам отрываются малые языки."""
    P = [A(*p) for p in P]; L = sum(np.linalg.norm(np.diff([_bez(P, s) for s in np.linspace(0, 1, 9)], axis=0), axis=1)); u0 = unit(A(*up)); q = .88; a, b_, c, d = P; ab, bc, cd = a + (b_ - a) * q, b_ + (c - b_) * q, c + (d - c) * q; e, f = ab + (bc - ab) * q, bc + (cd - bc) * q; IP = [a, ab, e, e + (f - e) * q]
    m.lock(P, w, t * .55, up, ['Volt'], bone, 'flame', n=n, mirror=mirror, prof=lick)
    m.lock(IP, w * .8, t, up, ['GlowVein', 'GlowCore'], bone, 'flame', n=n - 1, border=white, zig=.3 * w, mirror=mirror, prof=lick)
    for s, q in licks:
        c, d = _bez(P, s), unit(_bez(P, s + .03) - _bez(P, s - .03)); x = unit(np.cross(d, u0)) * q; l = L * .34 * k; o = c + x * w * .55
        bn = _chain(bone, s); m.lock([o - d * l * .3 - x * w * .2, o + d * l * .4 + x * w * .55, o + d * l * 1.1 + x * w * .5], w * .42, t * .5, up, ['GlowCore', 'Volt'], max(bn, key=bn.get), 'flame', n=4, border=.55, zig=.1 * w, mirror=mirror, prof=lick)
S1 = (1, 0, 0)      # языки гривы стоят ребром: сбоку широкие, сзади расходятся парами
flame([(0, -8.2, 16.2), (0, -10.0, 20.6), (0, -4.6, 20.4), (0, -5.4, 26.2)], 1.8, .6, S1, 'ManeA'); flame([(.7, -8.0, 16.2), (2.6, -8.6, 19.8), (1.8, -4.4, 19.8), (4.0, -4.4, 23.8)], 1.5, .5, (1, .2, -.5), 'ManeA', True, licks=((.42, 1),))
flame([(0, -5.6, 16.6), (0, -6.6, 22.4), (0, .4, 21.0), (0, -.6, 28.0)], 2.2, .7, S1, 'ManeB'); flame([(1.0, -5.4, 16.6), (4.2, -5.4, 20.4), (2.8, .2, 20.0), (6.2, 0, 24.8)], 1.9, .55, (1, .2, -.6), 'ManeB', True, licks=((.42, 1),))
flame([(0, -1.6, 16.8), (0, -1.0, 22.4), (0, 5.4, 19.6), (0, 6.0, 25.4)], 2.1, .7, S1, 'ManeC'); flame([(1.2, -.8, 16.8), (4.2, .4, 19.6), (2.8, 5.4, 17.8), (6.0, 6.8, 22)], 1.8, .55, (1, .2, -.6), 'ManeC', True, licks=((.42, 1),))
for P, w in (([(2.0, -7.6, 15.6), (5.0, -6.6, 15.8), (5.2, -4.0, 12.6), (6.8, -2.2, 13.4)], 1.35), ([(2.2, -7.8, 13.6), (4.6, -7.2, 12.6), (4.6, -5.4, 9.8), (6.0, -4.0, 9.4)], 1.1)): flame(P, w, .45, (.6, -.7, .4), 'ManeDL', True, n=6, licks=((.45, 1),))

# ---------- хвост трубой и веер света: его видно с саней весь заезд ----------
TP = [A(0, 8.8, 11.8), A(0, 10.8, 11.6), A(0, 11.4, 13.6), A(0, 12.8, 14.8)]
m.pipe(TP, lambda s: .62, ['GlowCore'], 'Tail', 'tail', n=5, sides=5, tip=False)
for i in range(3):
    a = .06 + .32 * i; f = lambda s, a=a: _bez(TP, a + .25 * s); m.pipe(f, lambda s, i=i: 1.25 * (.82 + .18 * math.sin(math.pi * s)), ['Gold', 'Cob' if i % 2 else 'Por', 'Gold'], 'Tail', 'tail', n=5, sides=7, border=(.2, .8), tip=False)
BK = (0, 1, .1)
flame([(0, 12.6, 14.2), (0, 12.8, 19.0), (0, 17.4, 20.0), (0, 14.4, 28.4)], 2.4, .7, BK, [('TailA', 0), ('TailA2', .45)], white=.14)
flame([(.3, 12.6, 14.2), (3.4, 12.8, 18.4), (5.4, 17.2, 17.6), (8.8, 14.6, 25.0)], 2.1, .65, BK, [('TailBL', 0), ('TailBL2', .45)], True, white=.14)
flame([(.4, 12.6, 13.8), (4.4, 12.6, 16.2), (6.8, 16.4, 12.0), (12.2, 14.6, 17.2)], 1.8, .6, BK, 'TailCL', True, white=.14)

# ---------- висящие черепки: гнутая фарфоровая плита с золотым краем, изнанка светится ----------
def piece(o, n, up, pts, k, bone, col='Por', sign='Cob', bow=.3):
    n = unit(A(*n)); x = unit(np.cross(A(*up), n)); y = np.cross(n, x); o = A(*o); P = lambda s, h: [o + (x * a + y * b_) * k * s + n * (h - bow * (a * a + b_ * b_) * s * s) * k for a, b_ in pts]
    m.loft([P(.55, -.34), P(.92, -.24), P(1.0, .02), P(.88, .16)], ['CobD', 'GlowCore', 'Gold'], [{bone: 1.0}] * 4, 'float'); m.loft([P(.55, -.34), [o - n * .42 * k]], ['CobD'], [{bone: 1.0}] * 2, 'float'); G, H = P(.88, .16), P(.42, .2); c = o + n * .2 * k; j = len(pts)
    for sx in (1, -1):      # роспись: черепок отбит от большой розетки, рисунок у него на половине
        w = [{side(bone, sx < 0): 1.0}] * 3; put = lambda cc, *T: m.t.append([cc, A(*T) * A(sx, 1, 1) if sx > 0 else (A(*T) * A(-1, 1, 1))[[0, 2, 1]], w, 'float'])
        for i in range(j): q = (i + 1) % j; cc = sign if i < 2 else col; put(cc, G[i], G[q], H[q]); put(cc, G[i], H[q], H[i]); put(col if i < 2 else sign if i == 3 else col, H[i], H[q], c)
Q1 = [(-1.0, -.9), (.1, -1.25), (.95, -.35), (.75, .5), (.1, 1.35), (-.75, .55)]; Q2 = [(-.8, -.4), (.2, -1.1), (.9, .1), (.3, .6), (-.35, 1.2)]
piece((8.6, -1.8, 20.8), (.6, .75, .3), (.35, .1, 1), Q1, 2.3, 'FloatAL'); piece((11.2, .4, 24.4), (.6, .8, .3), (.5, 0, 1), Q2, 1.05, 'FloatAL', 'Cob', 'Por')
piece((9.4, 2.6, 14.4), (.75, .65, .1), (.1, .1, 1), Q2, 2.0, 'FloatBL', 'Cob', 'Por'); piece((8.6, 6.8, 18.2), (.6, .75, .3), (.3, 0, 1), Q1, 1.0, 'FloatBL')
S = .88
for t in m.t: t[1] = t[1] * S
m.bones = {n: (p, a * S, c * S) for n, (p, a, c) in m.bones.items()}
if __name__ == '__main__': shots(m, face=(A(0, -11.4, 12.6), 5.4))
