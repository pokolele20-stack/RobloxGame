"""Пятна земли: плоские рваные островки, которые лежат на дороге и обочине вразброс и прячут стыки плит. Без своего цвета: красит их код (TrackView.blots).
blot_a круглое, blot_b длинное поперёк, blot_c мелкое, blot_d с двумя заливами. Верх 0,12, скат пологий, чтобы край не темнел, край уходит под плиту: щели на изгибе дороги не видно. Перед в -Y, пол z = 0."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from ob_kit import *

W = world('snow'); K = Kit('patch', W.K.colors); K.look = 'kit_snow'

def blot(m, w, l, n, seed, bays=()):
    """Контур из n точек: края рваные, bays (угол в градусах, глубина) вдаются внутрь."""
    r = np.random.default_rng(seed); P = []
    for i in range(n):
        a = TAU * (i + r.uniform(-.28, .28)) / n; k = r.uniform(.82, 1.08)
        for b, d in bays: k *= 1 - d * max(0, math.cos(a - math.radians(b))) ** 10
        P.append(A(w / 2 * k * math.cos(a), l / 2 * k * math.sin(a), 0))
    G = [[p + A(0, 0, -.4) for p in P], [p * .96 + A(0, 0, .03) for p in P]]
    def put(q):
        q = np.array(q); q = q[::-1] if np.cross(q[1] - q[0], q[2] - q[0])[2] < 0 else q; m.t.append(['Snow', q, [{'Body': 1.0}] * 3, 'blot'])
    for i in range(n):
        j = (i + 1) % n; put((G[0][i], G[0][j], G[1][j])); put((G[0][i], G[1][j], G[1][i])); put((A(0, 0, .12), G[1][i], G[1][j]))

@K.prop
def blot_a(m): blot(m, 13, 11, 13, 3)
@K.prop
def blot_b(m): blot(m, 21, 9, 16, 8, ((100, .3),))
@K.prop
def blot_c(m): blot(m, 7, 6, 10, 5)
@K.prop
def blot_d(m): blot(m, 17, 13, 18, 11, ((70, .5), (215, .45)))
K.done()
