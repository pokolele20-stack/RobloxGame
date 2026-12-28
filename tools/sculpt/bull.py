"""Бык-осколок: фарфоровый исполин, разбитый и собранный обратно. Черепки держит внутренний бык из чистого света.
Силуэт: гора-загривок с гребнем черепков, низко опущенный широкий лоб и рога полумесяцем шире тела; сзади круп из плит с сияющими щелями и хвост-цепь.
Варианты были: каменный бык со щитками (уже есть носороги у всех), золотой телец (статуя, а не зверь), разбитый и собранный фарфор (самый сильный: у него есть что показать в движении).
Поза: стоит на расставленных ногах, вес на плечах, лоб вперёд.
Главное: 1) шкура из отдельных черепков с золотыми краями, между ними свет; 2) рога из кусков, которые висят на луче; 3) кобальтовая роспись, розетка на плече и бедре.
Главный миг: черепки разлетаются, сквозь стену идёт бык из света, за стеной куски слетаются обратно.
Кости сверх обычных: Sh* (черепки: у каждого своя, сдвигаются и крутятся отдельно от тела света), HornL."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from lib import _bez, _chain, _split
m = Model('shatter_bull', dict(Por='#f9ecdb', PorD='#cdbcc8', Cob='#1f49c9', CobD='#142a86', Gold='#ffb72b', GoldD='#c9741a', Dark='#140f2e', Horn='#f6e7cf', Mouth='#7a2450', GlowCore='#27d3ff', GlowVein='#c9fbff', GlowEye='#fff04a'), {
 'Body': (None, (0, 5.0, 8.4), (0, 0, 8.8)), 'Chest': ('Body', (0, 0, 8.8), (0, -4.6, 9.6)), 'Neck': ('Chest', (0, -4.8, 10.2), (0, -7.6, 9.8)), 'Head': ('Neck', (0, -7.8, 9.9), (0, -11.8, 7.4)), 'Jaw': ('Head', (0, -8.6, 7.8), (0, -11.2, 6.2)),
 'LegFL1': ('Chest', (2.7, -3.6, 8.2), (3.1, -3.2, 5.2)), 'LegFL2': ('LegFL1', (3.1, -3.2, 5.2), (3.1, -3.9, 2.4)), 'LegFL3': ('LegFL2', (3.1, -3.9, 2.4), (3.1, -4.4, .3)),
 'LegBL1': ('Body', (2.2, 6.2, 8.0), (2.8, 5.2, 5.2)), 'LegBL2': ('LegBL1', (2.8, 5.2, 5.2), (2.7, 7.3, 3.3)), 'LegBL3': ('LegBL2', (2.7, 7.3, 3.3), (2.7, 6.6, .3)),
 'ShHump': ('Chest', (0, -2.6, 13.0), (0, -2.6, 15.0)), 'ShHumpL': ('Chest', (2.4, -2.6, 11.0), (4.4, -2.6, 12.0)), 'ShRibL': ('Body', (2.6, 1.8, 8.6), (4.4, 1.8, 8.8)), 'ShBack': ('Body', (0, 2.6, 11.0), (0, 2.6, 12.6)), 'ShRumpL': ('Body', (1.9, 6.6, 9.2), (3.8, 7.2, 9.8)), 'ShBelly': ('Body', (0, .6, 6.4), (0, .6, 5)),
 'ShNeck': ('Neck', (0, -6.6, 11.6), (0, -7.6, 13)), 'ShLegFL': ('LegFL1', (3.6, -3.4, 6.8), (4.6, -3.4, 6.8)), 'ShLegBL': ('LegBL1', (3.2, 5.8, 6.8), (4.4, 5.8, 6.8)), 'ShFace': ('Head', (0, -9.0, 9.4), (0, -12, 8)), 'HornL': ('Head', (1.6, -8.4, 10.8), (6, -8.6, 12)),
 'Tail': ('Body', (0, 8.4, 9.8), (0, 10.4, 9.0)), 'Tail2': ('Tail', (0, 10.4, 9.0), (0, 11.6, 6.6)), 'Tail3': ('Tail2', (0, 11.6, 6.6), (0, 12.8, 4.2))}, gait='gallop')

m.objects = (lambda f: lambda **k: f(smooth=14, **k))(m.objects)      # фарфор гранёный: сглаживать нечего

# ---------- масса: гора-загривок, поджарый зад ----------
def mass(t=0.0):
    """t: на сколько тоньше. 0 шкура, ~1 бык света внутри."""
    b = Body(); q = lambda r: tuple(max(.2, x - t) for x in r)
    b.ball('Chest', (0, -2.8, 9.4), q((3.6, 3.8, 4.1)), (12, 0, 0), k=1.0).ball('Chest', (0, -1.7, 12.7), q((1.9, 2.8, 2.5)), (-16, 0, 0), k=1.6).ball('Body', (0, 2.8, 9.2), q((2.75, 3.8, 2.4)), (-7, 0, 0), k=1.2).ball('Body', (0, 6.4, 9.2), q((2.8, 2.5, 2.4)), k=1.2)
    b.limb('Neck', (0, -4.4, 10.8), (0, -7.4, 10.0), 3.0 - t, 2.3 - t, 1.2).ball('Chest', (0, -5.4, 7.2), q((1.5, 1.4, 2.6)), (-18, 0, 0), k=1.0)
    b.ball('LegFL1', (2.6, -3.3, 8.0), q((1.75, 2.1, 2.7)), (8, 0, 0), k=.7).limb('LegFL1', (2.9, -3.3, 7.0), (3.1, -3.1, 5.2), 1.7 - t, 1.15 - t * .9, .5).limb('LegFL2', (3.1, -3.1, 5.0), (3.1, -3.9, 2.4), 1.1 - t * .8, .72 - t * .5, .3).ball('LegFL2', (3.1, -3.6, 3.6), q((.95, 1.0, .9)), k=.3).limb('LegFL3', (3.1, -3.9, 2.3), (3.1, -4.2, 1.0), .78 - t * .5, .95 - t * .6, .25)
    b.ball('LegBL1', (2.3, 6.2, 7.9), q((1.55, 2.5, 2.7)), (-14, 0, 0), k=.7).limb('LegBL1', (2.6, 5.6, 6.6), (2.8, 5.0, 5.3), 1.6 - t, 1.05 - t * .8, .5).limb('LegBL2', (2.8, 5.1, 5.2), (2.7, 7.4, 3.5), 1.15 - t * .8, .68 - t * .45, .3).limb('LegBL3', (2.7, 7.4, 3.4), (2.7, 6.7, 1.0), .72 - t * .45, .92 - t * .6, .25)
    return b
b = mass(); b.slab((0, 0, 1.35), (0, 0, -1), .05)
SH, SF = b.mesh((0, -10.5, .4), (5.6, 10, 16), .22, 620)
c = mass(.72); c.limb('Head', (0, -7.4, 9.9), (0, -10.6, 7.7), 1.35, .75, .5)
V, F = c.mesh((0, -13, -.1), (5, 10, 15.6), .22, 460); m.body(V, F, c.weights(V, .5), 'GlowCore', 'core')
for t in m.t:      # неон в игре плоский: грани света двух тонов, иначе от быка останется пятно
    n = unit(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])); t[0] = 'GlowVein' if n @ A(.25 * np.sign(n[0]), -.35, .9) > .52 else 'GlowCore'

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
        cut = [(o - d * gap / 2, d) for o, d in (plane(p, q) for q in allp if 1e-6 < np.linalg.norm(q - p) < far)]; S, C = plate(bm0, cut)
        if not S: print('ПУСТО', n, p); continue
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
                for x in ins: put(cols.get(n, 'Por'), x)
    bm0.free()
CELLS = [('ShHump', (0, -4.6, 13.2)), ('ShHump', (.5, -1.4, 15.2)), ('ShHump', (0, 1.3, 13.2)), ('ShBack', (0, 3.6, 11.6)), ('ShBack', (0, 6.4, 11.8)), ('ShRumpL', (1.6, 8.7, 9.9)), ('ShRumpL', (.9, 8.7, 7.8)),
 ('ShHumpL', (2.2, -3.2, 13.0)), ('ShHumpL', (3.6, -.6, 11.2)), ('ShHumpL', (3.9, -4.1, 9.9)), ('ShRibL', (3.0, 2.6, 10.4)), ('ShRibL', (3.2, 1.5, 8.0)), ('ShRibL', (3.0, 3.8, 8.2)), ('ShBelly', (0, -1.0, 5.6)), ('ShBelly', (0, 3.0, 6.4)),
 ('ShRumpL', (2.6, 6.0, 10.8)), ('ShRumpL', (3.7, 7.4, 8.6)), ('ShNeck', (0, -7.4, 12.4)), ('ShNeck', (2.7, -7.0, 10.8)), ('ShNeck', (1.6, -7.6, 7.9)), ('ShNeck', (0, -6.6, 5.6)),
 ('ShLegFL', (4.0, -3.6, 6.8)), ('LegFL2', (3.3, -3.4, 4.2)), ('LegFL3', (3.1, -4.0, 1.7)),
 ('ShLegBL', (3.7, 5.4, 6.6)), ('LegBL2', (2.8, 6.0, 4.4)), ('LegBL3', (2.7, 7.0, 2.2))]
shards([SH[list(f)] for f in SF], CELLS, cols={'LegFL3': 'Cob', 'LegBL3': 'Cob', 'ShBelly': 'Cob'})
# роспись: розетка на лопатке и бедре, пояса на ногах, лепестки по низу
def rosette(o, v, r, n=8, turn=0):
    for i in range(n):
        a = 2 * math.pi * (i + turn) / n; R = lambda x, y: (r * (x * math.cos(a) - y * math.sin(a)), r * (x * math.sin(a) + y * math.cos(a)))
        m.decal('Cob', o, v, [R(-.09, .34), R(.09, .34), R(.2, .66), R(0, 1.0), R(-.2, .66)], 'shell', depth=2, only=('Por',))
    m.decal('Cob', o, v, [(.24 * r * math.cos(k * math.pi / 4), .24 * r * math.sin(k * math.pi / 4)) for k in range(8)], 'shell', depth=2, only=('Por',))
rosette((4.2, -3.0, 9.7), (1, -.1, .15), 1.9); rosette((3.7, 6.7, 8.8), (1, .15, .1), 1.6, turn=.5)
for x0, y0, y1, z in ((1.5, -6, -.5, 5.3), (1.5, -6, -.5, 2.75), (1.5, 3.2, 9, 4.9), (1.5, 3.2, 9, 2.9)):
    for dz, h, c in ((0, .34, 'Cob'),):
        for s in (1, -1): m.paint(c, [(A(0, 0, z + h), (0, 0, 1)), (A(0, 0, z), (0, 0, -1)), (A(s * x0, 0, 0), (-s, 0, 0)), (A(0, y0, 0), (0, -1, 0)), (A(0, y1, 0), (0, 1, 0))], 'shell', only=('Por',))
for i in range(5): y = -.2 + 1.05 * i; m.poly('Cob', [(y, 6.7), (y + .8, 6.7), (y + .62, 7.5), (y + .4, 8.0), (y + .18, 7.5)], 'side', group='shell', only=('Por',))

# ---------- копыта: золото, раздвоены ----------
for bone, x0, y in (('LegFL3', 3.1, -4.35), ('LegBL3', 2.7, 6.55)):
    for s in (-1, 1):
        X = x0 + s * .5; m.loft([[A(X + dx * k, y + dy * k + sh, z) for dx, dy in ((-.42, .75), (.42, .75), (.46, -.3), (.2 if s > 0 else -.0, -.98), (-.2 if s < 0 else .0, -.98), (-.46, -.3))] for z, k, sh in ((1.3, .82, .16), (.35, 1.1, -.08), (0, 1.14, -.14))], ['Gold', 'Gold'], [{bone: 1.0}] * 3, 'hoof')

# ---------- голова около нуля ----------
R7 = [(-.7, [(0, .72), (.62, .68), (.92, .25), (.88, -.25), (.55, -.6), (0, -.65)]), (0, [(0, .98), (.78, .94), (1.16, .46), (1.02, -.2), (.68, -.68), (0, -.72)]), (.55, [(0, .9), (.68, .86), (1.0, .4), (.9, -.18), (.64, -.64), (0, -.68)]),
 (1.05, [(0, .66), (.48, .62), (.7, .26), (.74, -.16), (.56, -.54), (0, -.58)]), (1.55, [(0, .52), (.44, .47), (.66, .16), (.72, -.16), (.54, -.5), (0, -.54)]), (2.0, [(0, .5), (.52, .43), (.82, .06), (.84, -.28), (.56, -.54), (0, -.58)]), (2.4, [(0, .3), (.42, .24), (.64, -.02), (.64, -.3), (.42, -.48), (0, -.52)])]
k0 = len(m.t); m.head(R7, 'Por', group='tmp'); T = [t[1] for t in m.t[k0:]]; del m.t[k0:]
shards(T, [('ShFace', p) for p in ((0, -.3, 1.25), (1.25, -.6, .1), (0, -2.1, .6), (.8, -2.15, -.15))], gap=.055, rim=.06, group='head', far=9, tilt=10, seed=5, deep=.22)
for f0, x, z in ((1.0, .5, -.62),): m.loft([[A(sx * xx, -f, zz) for sx, xx, zz in ((1, w_, h1), (1, w_ * .8, h0), (-1, w_ * .8, h0), (-1, w_, h1))] for f, w_, h1, h0 in ((.1, .7, -.6, -.92), (1.0, .58, -.58, -.96), (1.8, .58, -.54, -1.0), (2.2, .44, -.54, -.88))], ['PorD'], [{'Jaw': 1.0}] * 4, 'jaw', mirror=False)
EYE, Z = ((.86, -.72, .3), (.78, -1, .2)), 1.45; sc = lambda q: [(x * Z, y * Z) for x, y in q]
m.decal('Dark', *EYE, sc([(-.36, -.24), (-.3, .02), (.0, .16), (.34, .3), (.42, .12), (.2, -.17), (-.08, -.28)]), 'head', depth=.8)
m.decal('GlowEye', *EYE, sc([(-.2, -.11), (-.04, .06), (.24, .18), (.28, .05), (.1, -.13)]), 'head', depth=.8)
m.decal('Dark', *EYE, sc([(.03, -.12), (.01, .02), (.06, .11), (.13, .02), (.1, -.12)]), 'head', depth=.8)
for q in ([(-.16, -.3), (.16, -.3), (.1, .75), (-.1, .75)], [(.26, -.1), (.42, .1), (.4, .62), (.24, .3)]): m.decal('Cob', (0, -1.5, .5), (0, -.45, 1), q, 'head', depth=.7, only=('Por',))      # роспись на переносице
m.decal('Dark', (.6, -2.0, -.4), (.7, -1, -.1), [(-.95, -.03), (-.95, .03), (.55, .1), (.75, .2), (.72, .1), (.55, .02)], 'head', depth=.8, only=('Por',))
m.decal('Dark', (.5, -2.3, .0), (.6, -1, .2), [(-.24, -.13), (-.12, .15), (.2, .12), (.16, -.13)], 'head', depth=.6)      # ноздри
RP = lambda s: A(.46 * math.cos(math.pi * (1.0 * s) - 0) , -2.4 - .16 * math.sin(math.pi * s), -.3 - .62 * math.sin(math.pi * s)); m.pipe(RP, lambda s: .085, ['Gold'], {'ShFace': 1.0}, 'ring', n=8, sides=5, tip=False)
m.lock([(.2, -1.0, .72), (.8, -.95, .8), (1.75, -.1, 1.15)], .2, .2, (.4, -.6, .7), ['Por', 'Cob'], 'ShFace', 'brow', n=4, w0=.8, peak=.35, border=.62, zig=.05)      # бровь
m.badge('Gold', [[(0, .5), (.3, .1), (0, -.62), (-.3, .1)]], (0, -.7, .86), (0, -.45, .9), thick=.24, group='mark', bone='ShFace'); m.badge('GlowCore', [[(0, .3), (.17, .06), (0, -.38), (-.17, .06)]], (0, -.72, .93), (0, -.45, .9), thick=.22, group='mark', bone='ShFace')
m.lock([(.85, .1, .5), (1.5, .1, .5), (2.15, .3, .1)], .36, .14, (.1, -.8, .5), ['Por', 'Cob'], 'ShFace', 'ears', n=4, w0=.55, peak=.4, border=.6, zig=.05)
for P, w, c in (([(.1, -.3, 1.0), (.25, -.75, 1.15), (.3, -1.1, .72)], .2, 'Cob'), ([(.35, -.2, 1.0), (.62, -.6, 1.12), (.74, -.85, .7)], .2, 'Por')): m.lock(P, w, .1, (.2, -.6, .8), [c, 'Gold'], 'ShFace', 'mane', n=3, border=.7)
for P, w, c in (([(.8, -.2, -.3), (1.05, .1, -.7), (.95, .5, -1.3)], .3, 'Por'), ([(.5, -.5, -.6), (.6, -.2, -1.05), (.5, .3, -1.7)], .3, 'Cob')): m.lock(P, w, .13, (.7, -.6, -.2), [c, 'Gold'], 'ShFace', 'mane', n=3, border=.72, zig=.04)
HEAD, PITCH, K = (0, -8.3, 10.0), 32, 2.3
m.place(('head', 'jaw', 'ring', 'brow', 'mark', 'ears', 'mane'), HEAD, (PITCH, 0, 0), K)

# ---------- рога: пять кусков висят на луче ----------
HP = [A(1.3, -8.0, 11.3), A(7.6, -5.6, 9.8), A(10.2, -9.8, 14.2), A(4.6, -11.6, 20.2)]; hr = lambda s: 1.22 * (1 - s) ** .75 + .1; HT = [0, .2, .4, .58, .75, 1.0]
m.pipe(HP, lambda s: hr(s) * .5, ['GlowCore'], 'HornL', 'horncore', n=9, sides=6, mirror=True)
for i, (a, z) in enumerate(zip(HT, HT[1:])):
    a += .014 if i else 0; z -= .014 if i < 4 else 0; f = lambda s, a=a, z=z: _bez(HP, a + (z - a) * s); r = lambda s, a=a, z=z: hr(a + (z - a) * s) * (1.0 if i < 4 else 1.05)
    m.pipe(f, r, ['Gold', 'Cob' if i % 2 else 'Horn', 'Gold'] if i < 4 else ['Gold', 'Gold'], 'HornL', 'horn', n=5 if i < 4 else 6, sides=7, border=(.16, .84) if i < 4 else (.2,), tip=i == 4, mirror=True)

# ---------- грива из черепков: гребень от лба до спины ----------
def hit(o, d, far=16):
    o, d = A(*o), unit(A(*d)); T = np.linspace(0, far, 260); h = b.field(o + d * T[:, None])
    if not (h < 0).any(): return None, None
    p = o + d * T[np.argmax(h < 0)]; e = np.eye(3) * .08; q = b.field(np.concatenate([p + e, p - e])); return p, unit(q[:3] - q[3:])
def blade(p, n, back, L, w, bone, cols=('Por', 'Cob', 'Gold'), mirror=True, lift=.62, off=.18):
    d = unit(n * lift + back * (1 - lift)); s = unit(np.cross(d, n + A(0, 0, .01))); m.lock([p + n * off, p + n * off + (n * .8 + d * .2) * L * .4, p + n * off + d * L], w, w * .3, tuple(np.cross(s, d)), list(cols), bone, 'blade', n=4, w0=.62, peak=.38, border=(.36, .78), zig=.1 * w, mirror=mirror)
rn = np.random.default_rng(4)
for j, (y, L, w, X, bn) in enumerate(((3.2, 2.6, 1.0, (0, 1.1), 'ShBack'), (1.2, 3.6, 1.25, (0, 1.3, 2.4), 'ShHump'), (-.9, 4.6, 1.45, (0, 1.4, 2.7), 'ShHump'), (-3.0, 4.6, 1.4, (0, 1.5, 2.9), 'ShHump'), (-5.0, 3.8, 1.25, (0, 1.4, 2.7), 'ShHump'), (-6.8, 3.0, 1.05, (0, 1.2, 2.2), 'ShNeck'))):
    for i, x in enumerate(X):
        x += .35 * (j % 2) * (x > 0); p, n = hit((x, y + .25 * i, 20), (0, 0, -1), 20); bn_ = 'ShHumpL' if i and bn == 'ShHump' else bn; l = L * (1 - .13 * i) * rn.uniform(.92, 1.08)
        if n is None: continue
        n = unit(n * A(0, 1, 1)) if not i else n; d = unit(n * (.95 - .12 * i) + A(.18 * i, 1, -.05 * i)); m.lock([p - d * .3, p + (n * .75 + d * .45) * l * .5, p + d * l], w * (1 - .1 * i), w * .42, tuple(n), [('Cob', 'Por')[(i + j) % 2], ('Por', 'Cob')[(i + j) % 2], 'Gold'], bn_, 'blade', n=4, w0=.7, peak=.4, border=(.45, .78), zig=.13 * w, mirror=i > 0)
for y, L, w in ((4.8, 1.9, .75), (6.7, 1.6, .65)): p, n = hit((0, y, 20), (0, 0, -1), 20); m.lock([p - n * .2, p + n * L * .5 + A(0, L * .3, 0), p + n * L * .55 + A(0, L, 0)], w, w * .4, (0, 0, 1), ['Cob', 'Gold'], 'ShBack', 'blade', n=3, border=.6, zig=.08, mirror=False)
for x, z, L in ((0, 8.0, 3.4), (.9, 8.4, 2.9), (1.8, 9.0, 2.6)):      # подгрудок
    p, n = hit((x, -14, z), (0, 1, 0), 24); blade(p, unit(n), A(0, .15, -1), L, .72, 'ShNeck', ('Por', 'Cob', 'Gold'), mirror=x > 0, lift=.3)

# ---------- хвост: цепь черепков на луче, кисть-букет ----------
TP = [A(0, 8.2, 10.3), A(0, 11.8, 11.0), A(0, 11.6, 6.4), A(0, 13.6, 4.4)]; tb = [('Tail', 0), ('Tail2', .36), ('Tail3', .7)]
m.pipe(TP, lambda s: .42 - .12 * s, ['GlowCore'], tb, 'tail', n=10, sides=5, tip=False)
for i in range(6):
    a = .03 + .155 * i; f = lambda s, a=a: _bez(TP, a + .115 * s); m.pipe(f, lambda s, i=i: (1.02 - .07 * i) * (.8 + .2 * math.sin(math.pi * s)), ['Gold', 'Cob' if i % 2 else 'Por', 'Gold'], _chain(tb, a + .05), 'tail', n=5, sides=6, border=(.2, .8), tip=False)
E, D = TP[-1], unit(TP[-1] - _bez(TP, .92))
for i in range(8):
    a = 2 * math.pi * i / 8; o = A(math.cos(a), 0, 0) + np.cross(D, A(1, 0, 0)) * math.sin(a); L = 4.6 if i % 2 else 3.4
    m.lock([E - D * .2 + o * .15, E + D * L * .35 + o * 1.7, E + D * L + o * .9], .72, .26, tuple(o), ['Por' if i % 2 else 'Cob', 'Gold'], 'Tail3', 'tail', n=4, w0=.5, border=.72, zig=.05, mirror=False)
m.crystal(E, D, 3.6, .55, ('GlowCore', 'GlowVein'), 'Tail3', 'tail', sides=5, mirror=False)
S = .92      # длина не больше 28 studs
for t in m.t: t[1] = t[1] * S
m.bones = {n: (p, a * S, c * S) for n, (p, a, c) in m.bones.items()}
if __name__ == '__main__': shots(m, face=(A(0, -10.2, 8.4), 4.4))
