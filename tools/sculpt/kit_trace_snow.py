"""Снежный мир: следы (формы в trace_kit.py) и то, что ложится на тела в любом мире. Краски снежного мира.
fr<вид>_<место>. Вид: s снег, i иней, g золотая пыль, c конфетти. Место: hat верх шапки, shoulder плечо у шеи, ledge спинка саней, back холка и круп, crown макушка зверя.
Кусок лежит низом на теле, back и crown выгнуты по спине: край вмят в шерсть. Наружу -Y перёд, +Z вверх. fr_ball ком, когда стряхнули."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from trace_kit import *

def bend(m, n0, k, s=0.0):
    """Кладёт кусок на круглую спину: бока ниже середины на k * x^2, концы на s * y^2."""
    for t in m.t[n0:]: t[1] = t[1] - np.stack([t[1][:, 0] * 0, t[1][:, 0] * 0, k * t[1][:, 0] ** 2 + s * t[1][:, 1] ** 2], 1)
# Пятна каждого места: x, y, полуоси. Первое главное.
SPOT = {'hat': ((0, 0, 1.0, 1.0, .78), (.42, -.5, .56, .52, .6), (-.5, .34, .5, .55, .54)), 'shoulder': ((0, 0, .62, .6, .44), (-.3, -.2, .36, .36, .34), (.3, .22, .34, .36, .26)),
        'ledge': ((-1.15, -.08, .8, .62, .52), (-.1, 0, 1.0, .62, .74), (1.05, .12, .85, .62, .58)), 'back': ((0, -.05, .86, .8, .27), (.36, .56, .56, .5, .19), (-.4, .42, .58, .56, .22), (-.3, -.7, .52, .46, .17), (.5, -.42, .42, .5, .15)), 'crown': ((0, 0, .74, .7, .3), (.34, .3, .44, .44, .2), (-.34, -.28, .46, .44, .21))}
CURVE = {'back': (.34, .06), 'crown': (.3, .16)}
def more(K, S):
    for place, spots in SPOT.items():
        def snow(m, spots=spots, place=place):
            for i, (x, y, a, b, h) in enumerate(spots): m.puff((x, y, -.02 * i), (a, b, h), ['SnowB', 'Snow'], 10 if i == 0 else 8, border=(1,), low=-.22, n=4 if i == 0 else 3, wob=.1 if place in ('hat', 'shoulder', 'ledge') else .17, seed=3 + i * 2)
            bend(m, 0, *CURVE.get(place, (0, 0)))
        def ice(m, spots=spots, place=place):
            r = np.random.default_rng(4)
            for i, (x, y, a, b, h) in enumerate(spots):
                m.puff((x, y, 0), (a * .92, b * .92, h * .16), ['Pale', 'Snow'], 9, border=(1,), low=-.2, n=2, wob=.3, seed=5 + i)
                for _ in range(11 if i == 0 else 5): t, k = r.uniform(0, TAU), r.uniform(.25, .95); tent(m, x + a * k * math.cos(t), y + b * k * math.sin(t), r.uniform(.05, .09), r.uniform(.14, .3), ('Pale', 'Snow', 'Ice'), r.uniform(0, 120), (.1 * math.cos(t), .1 * math.sin(t)))
            bend(m, 0, *CURVE.get(place, (0, 0)))
        def gold(m, spots=spots, place=place):
            r = np.random.default_rng(6) # россыпь монет внахлёст: рыжий край, золотая середина
            for i, (x, y, a, b, h) in enumerate(spots):
                for q in range(13 if i == 0 else 6):
                    t, k = r.uniform(0, TAU), ((q + .5) / (13 if i == 0 else 6)) ** .5 * .92; o = A(x + a * k * math.cos(t + q * 2.4), y + b * k * math.sin(t + q * 2.4), .04 + h * .3 * (1 - k * k) + r.uniform(0, .05))
                    up = unit(A(r.uniform(-.4, .4), r.uniform(-.4, .4), 1)); u = unit(np.cross(A(0, 1, .1), up)); v = np.cross(up, u)
                    for c, z, col in ((.19, 0, 'Fish'), (.14, .012, 'Gold')):
                        R = [o + up * z + (u * math.cos(e) + v * math.sin(e)) * c for e in np.linspace(0, TAU, 8)[:-1]]
                        m.t += [[col, np.array([R[0], R[n], R[n + 1]]), [{'Body': 1.0}] * 3, 'coin'] for n in range(1, 6)]
            bend(m, 0, *CURVE.get(place, (0, 0)))
        def bits(m, spots=spots, place=place):
            r = np.random.default_rng(8); C = ('Red', 'Gold', 'Ice', 'FirL', 'Fish', 'Snow')
            for i, (x, y, a, b, h) in enumerate(spots):
                for q in range(12 if i == 0 else 6):
                    t, k, e = r.uniform(0, TAU), r.uniform(.05, 1) ** .5, r.uniform(0, 180); o = A(x + a * k * math.cos(t), y + b * k * math.sin(t), .03 + r.uniform(0, h * .25) * (1 - k * k)); u = A(math.cos(math.radians(e)), math.sin(math.radians(e)), r.uniform(-.35, .35)) * .12; v = A(-math.sin(math.radians(e)), math.cos(math.radians(e)), r.uniform(-.35, .35)) * .075
                    P = [o - u - v, o + u - v, o + u + v, o - u + v]
                    if np.cross(P[1] - P[0], P[2] - P[0])[2] < 0: P = P[::-1]
                    for f in ((P[0], P[1], P[2]), (P[0], P[2], P[3])): m.t.append([C[(q + i) % 6], np.array(f), [{'Body': 1.0}] * 3, 'paper'])
            bend(m, 0, *CURVE.get(place, (0, 0)))
        for l, f in (('s', snow), ('i', ice), ('g', gold), ('c', bits)): f.__name__ = f'fr{l}_{place}'; K.prop(f)
    @K.prop
    def fr_ball(m): orb(m, (0, 0, .5), (.47, .43, .42), lambda d, n: 'SnowB' if d[2] < -.5 else 'Snow', 2, lambda v: 1 + .06 * math.sin(5 * v[0] + 3 * v[1]) + .05 * math.cos(4 * v[2] + 2 * v[0]))

kit('snow', 1, more)
