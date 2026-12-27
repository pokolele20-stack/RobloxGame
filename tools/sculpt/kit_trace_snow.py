"""Следы в снегу и снег на телах, краски снежного мира. Настоящей ямы в дороге нет: каждый след это невысокий вал с тёмным дном чуть выше плиты (0,12), ступня и полоз утоплены в него.
Перед в -Y, пол z = 0. ts_rut и ts_skid это куски колеи длиной 4: концы одинаковые, соседние куски сходятся встык. ts_paw, ts_hoof, ts_claw, ts_yeti, ts_fist отпечатки длиной 2, код тянет их под ступню.
ts_hat, ts_shoulder, ts_ledge, ts_wither снег на шапке, плече, спинке саней и холке: код топит его в тело и выдвигает, когда намело. ts_chunk, ts_crumb комья, когда стряхнули."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from ob_kit import *

W = world('snow'); K = W.K; K.id = 'kit_trace_snow'
FLOOR = .12

def pit(m, P, h=.2, rim=.26, deep=FLOOR, floor='SnowD', wall='SnowB', out=1.0, seed=1):
    """Вмятина по контуру P [(x, y)...]: снаружи пологий вал, внутри стенка и тёмное дно. h высота вала, rim его ширина."""
    if area(P) < 0: P = P[::-1]
    P = np.array(P, float); c = P.mean(0); n = len(P); rnd = np.random.default_rng(abs(seed)); w = rnd.uniform(.75, 1.2, n)
    d = P - c; L = np.linalg.norm(d, axis=1, keepdims=True); d = d / L
    ring = lambda k, z: [A(*(P[j] + d[j] * k * (w[j] if k > rim * .7 else 1)), z[j] if hasattr(z, '__len__') else z) for j in range(n)]
    R = [ring(rim * 1.75 * out, 0), ring(rim * .75, h * w), ring(rim * .12, h * .82 * w), ring(-min(.08, L.min() * .3), deep)]
    for i, col in enumerate(('Snow', 'Snow', wall)):
        for j in range(n):
            k = (j + 1) % n; a, b, e, f = R[i][j], R[i][k], R[i + 1][k], R[i + 1][j]
            for q in ((a, b, e), (a, e, f)):
                if np.linalg.norm(np.cross(q[1] - q[0], q[2] - q[0])) > 1e-6: m.t.append([col, np.array(q), [{'Body': 1.0}] * 3, 'pit'])
    flat(m, [(p[0], p[1]) for p in R[3]], floor, deep, 'pit')

def oval(x, y, rx, ry, n=8, turn=0, tail=0):
    """Овал; tail вытягивает передний край в коготь."""
    t = math.radians(turn); out = []
    for j in range(n):
        a = TAU * j / n - math.pi / 2; u, v = rx * math.cos(a), ry * math.sin(a) - (tail if j == 0 else 0)
        out.append((x + u * math.cos(t) - v * math.sin(t), y + u * math.sin(t) + v * math.cos(t)))
    return out

def lumps(m, S):
    for x, y, r in S: m.puff((x, y, 0), (r, r * .9, r * .62), ['Snow'], 6, low=0, n=2, wob=.12, seed=abs(int(9 + x * 7 + y * 3)))

def groove(m, wide, left, right, seed):
    """Кусок колеи: left и right высота и ширина вала по точкам длины."""
    Y = np.linspace(2.2, -2.2, len(wide)); rnd = np.random.default_rng(seed); G = []
    for i, y in enumerate(Y):
        a, (hl, bl), (hr, br) = wide[i] / 2, left[i], right[i]
        G.append([A(-a - bl, y, 0), A(-a - bl * .55, y, hl), A(-a - bl * .16, y, hl * .92), A(-a + .06, y, FLOOR), A(a - .06, y, FLOOR), A(a + br * .16, y, hr * .92), A(a + br * .55, y, hr), A(a + br, y, 0)])
    c = ('Snow', 'Snow', 'SnowB', 'SnowD', 'SnowB', 'Snow', 'Snow'); m.net(G, lambda i, j, *_: c[j], 'pit')

@K.prop
def ts_rut(m):
    e = (.27, .46); groove(m, [.66] * 7, [e, (.33, .56), (.24, .44), (.36, .6), (.26, .46), (.31, .52), e], [e, (.24, .42), (.35, .58), (.27, .48), (.34, .56), (.23, .42), e], 1)
    lumps(m, ((-1.0, -.9, .17), (1.02, .7, .2), (.92, -1.3, .12)))

@K.prop
def ts_skid(m):
    # полоз скребёт боком: дно вдвое шире, с левой стороны (+X) вал горбами и комья
    e, f = (.24, .42), (.62, .9); groove(m, [1.3, 1.36, 1.5, 1.42, 1.54, 1.4, 1.3], [e, (.2, .4), (.26, .44), (.2, .38), (.27, .46), (.2, .4), e], [f, (.55, .82), (.86, 1.1), (.6, .92), (.92, 1.15), (.58, .86), f], 2)
    lumps(m, ((1.75, -1.0, .34), (2.0, .5, .27), (1.6, 1.35, .22)))

@K.prop
def ts_dent(m):
    # обе вмятины от полозьев и выплеск вперёд и в стороны
    for s in (1, -1): pit(m, [(s * 1.83 + x, y) for x, y in ((-.5, -3.3), (0, -4.1), (.5, -3.3), (.62, -1), (.62, 1.6), (.45, 3.3), (-.45, 3.3), (-.62, 1.6), (-.62, -1))], .42, .42, seed=3 + s)
    for s in (1, -1):
        for x, y, r, h, d in ((3.0, -3.1, .95, .85, -35), (3.35, -1.2, .8, .7, -62), (3.2, .9, .72, .6, -80), (2.6, -4.7, .8, .75, -18)):
            m.puff((s * x, y, -.05), (r, r * .62, h), ['SnowB', 'Snow'], 7, (0, 0, s * d), border=(1,), low=.05, n=2, wob=.14, seed=int(r * 90))
    m.puff((0, -3.9, -.05), (1.0, .7, .6), ['SnowB', 'Snow'], 7, border=(1,), low=.05, n=2, wob=.12, seed=5); lumps(m, ((.3, -5.3, .3), (-1.5, -5.6, .24), (4.2, -2.4, .26), (-4.3, -1.9, .3)))

@K.prop
def ts_paw(m):
    pit(m, [(0, -.12), (.4, .06), (.52, .5), (.26, .82), (-.26, .82), (-.52, .5), (-.4, .06)], .2, .2, seed=2)
    for x, y, t in ((.62, -.18, 24), (.24, -.55, 8), (-.24, -.55, -8), (-.62, -.18, -24)): pit(m, oval(x, y, .17, .24, 7, t, .2), .17, .13, seed=int(9 + x * 9))
    lumps(m, ((.3, 1.12, .2), (-.35, 1.06, .16)))

@K.prop
def ts_hoof(m):
    for s in (1, -1): pit(m, [(s * x, y) for x, y in ((.1, -.86), (.3, -.92), (.55, -.4), (.62, .2), (.5, .66), (.24, .74), (.12, .2))], .24, .18, seed=4 + s)
    lumps(m, ((.35, 1.05, .22), (-.3, 1.0, .17)))

@K.prop
def ts_claw(m):
    toe = lambda a, l, w, x=0, y=.18: [(x + u * math.cos(a) - v * math.sin(a), y + u * math.sin(a) + v * math.cos(a)) for u, v in ((-w, -.12), (-w * .9, -l * .6), (0, -l), (w * .9, -l * .6), (w, -.12), (0, .12))]
    for a, l, w in ((0, 1.22, .15), (.66, 1.02, .14), (-.66, 1.02, .14), (math.pi, .62, .12)): pit(m, toe(a, l, w), .17, .13, seed=int(20 + a * 5))
    pit(m, oval(0, .18, .26, .26, 7), .15, .1, seed=8); lumps(m, ((.4, .8, .14), (-.36, .74, .16)))

@K.prop
def ts_yeti(m):
    pit(m, [(.12, -.42), (.44, -.3), (.5, .1), (.36, .62), (.14, .86), (-.16, .84), (-.36, .5), (-.46, 0), (-.4, -.32)], .3, .15, seed=6)
    for x, y, r in ((.42, -.58, .15), (.2, -.74, .13), (-.02, -.78, .13), (-.23, -.72, .12), (-.42, -.58, .11)): pit(m, oval(x, y, r, r * 1.25, 7, -x * 40, .07), .24, .09, seed=int(40 + x * 20))
    for x, y, r, d in ((.86, -.35, .3, 70), (.8, .4, .26, 100), (-.82, -.2, .28, 100), (-.7, .55, .24, 60), (.1, 1.16, .3, 0)): m.puff((x, y, -.03), (r, r * .6, r * .85), ['SnowB', 'Snow'], 7, (0, 0, d), border=(1,), low=.05, n=2, wob=.14, seed=int(r * 77))

@K.prop
def ts_fist(m):
    for x, y in ((.54, -.1), (.19, -.28), (-.19, -.28), (-.54, -.1)): pit(m, oval(x, y, .2, .4, 7), .28, .1, seed=int(60 + x * 20))
    for x, y, r, d in ((.95, .1, .28, 90), (-.95, .1, .28, 90), (.35, .66, .26, 10), (-.4, .62, .24, -10)): m.puff((x, y, -.03), (r, r * .6, r * .85), ['SnowB', 'Snow'], 7, (0, 0, d), border=(1,), low=.05, n=2, wob=.14, seed=int(r * 71))

@K.prop
def ts_hat(m):
    # шапка снега: пухлая, набок, с двумя наплывами через край
    m.puff((0, 0, 0), (1.0, 1.0, .78), ['SnowB', 'Snow'], 10, border=(1,), low=-.1, n=4, wob=.07, seed=2)
    m.puff((.42, -.5, .1), (.56, .52, .5), ['SnowB', 'Snow'], 8, border=(1,), low=-.3, n=3, wob=.08, seed=4); m.puff((-.5, .34, .12), (.5, .55, .44), ['SnowB', 'Snow'], 8, border=(1,), low=-.3, n=3, wob=.08, seed=6)

@K.prop
def ts_shoulder(m):
    m.puff((0, 0, 0), (.52, .5, .42), ['SnowB', 'Snow'], 8, border=(1,), low=-.15, n=3, wob=.08, seed=3); m.puff((.26, -.12, .02), (.3, .34, .3), ['SnowB', 'Snow'], 7, border=(1,), low=-.2, n=2, wob=.08, seed=5)

@K.prop
def ts_ledge(m):
    for x, r, h, s in ((-1.15, .8, .52, 3), (-.1, 1.0, .74, 5), (1.05, .85, .58, 8)): m.puff((x, .04 * s - .2, 0), (r, .62, h), ['SnowB', 'Snow'], 9, border=(1,), low=-.12, n=3, wob=.07, seed=s)

@K.prop
def ts_wither(m):
    m.puff((0, 0, 0), (1.0, 1.05, .5), ['SnowB', 'Snow'], 10, border=(1,), low=-.3, n=4, wob=.08, seed=7); m.puff((.25, .75, -.04), (.6, .6, .4), ['SnowB', 'Snow'], 8, border=(1,), low=-.3, n=3, wob=.08, seed=2); m.puff((-.3, -.6, 0), (.5, .5, .4), ['SnowB', 'Snow'], 8, border=(1,), low=-.3, n=3, wob=.08, seed=9)

@K.prop
def ts_chunk(m): m.stone((0, 0, .5), (.55, .44, .36), lambda c, n: 'SnowB' if n[2] < -.2 else 'Snow', 5, 18, flat=-.5, group='rock')

@K.prop
def ts_crumb(m): m.stone((0, 0, .5), (.42, .5, .44), lambda c, n: 'SnowB' if n[2] < -.2 else 'Snow', 8, 12, flat=-.7, group='rock')

K.done()
