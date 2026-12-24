"""Комок магмы, который бегемот выплёскивает из озера. Живая густая жижа: в полёте тянется и дрожит, на дороге расплющивается кляксой. Одна сетка на все комки, гнут её кости, двигает src/client/giants/lava.luau.
Покой: шар радиусом 1 с серединой в нуле. Nose низ, им он падает; Rim1..8 бока по кругу, в кляксе это её языки; Tail1, Tail2 хвост, который отстаёт; Bit1..3 мелкие капли, в покое спрятаны внутри."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from giant_kit import *
N = 8; rim = lambda i: 2 * math.pi * i / N
bones = {'Core': (None, (0, 0, 0), (0, 0, .5)), 'Nose': ('Core', (0, 0, -.7), (0, 0, -1)), 'Tail1': ('Core', (0, 0, .5), (0, 0, .8)), 'Tail2': ('Core', (0, 0, .85), (0, 0, 1.1)),
 **{f'Rim{i + 1}': ('Core', (.8 * math.cos(rim(i)), .8 * math.sin(rim(i)), 0), (math.cos(rim(i)), math.sin(rim(i)), 0)) for i in range(N)}, **{f'Bit{i}': ('Core', (0, 0, 0), (0, 0, .2)) for i in (1, 2, 3)}}
m = Model('giant_goo', dict(Main='#ff7426', Deep='#f8501f', Low='#d2341e', Light='#ffa82e', GlowLava='#ff9a26', Glow='#ffcf3f'), bones, gait='walk')
m.flat = 0; m.lit = lambda v: .64      # раскалённая: глубокой тени на ней не бывает
S = 16      # граней по кругу, по две на кость
def side_w(a):      # угол делят два соседних бока, вес переходит плавно: языки круглые
    x = (a / (2 * math.pi) * N) % N; i = int(x); f = x - i; f = f * f * (3 - 2 * f); return {f'Rim{i % N + 1}': 1 - f, f'Rim{(i + 1) % N + 1}': f}
def mix(a, k, other):      # k доля боков, остальное other
    w = {b: v * k for b, v in side_w(a).items()}
    for b, v in other.items(): w[b] = w.get(b, 0) + v * (1 - k)
    return {b: v for b, v in w.items() if v > .02}
# кольца снизу вверх: радиус, высота, доля боков, чему остальное
R = [(.48, -.88, .25, {'Nose': 1}), (.84, -.54, .8, {'Nose': 1}), (1.0, -.1, 1, {}), (.95, .3, .92, {'Core': 1}), (.76, .64, .5, {'Core': .4, 'Tail1': .6}), (.48, .88, .12, {'Tail1': 1}), (.24, 1.0, 0, {'Tail1': .35, 'Tail2': .65})]
bump = lambda i, j: 1 + .05 * math.sin(i * 2.1 + j * 1.7) + .035 * math.sin(j * 3.3 + i)      # неровный, будто мятый
ang = lambda i, j: 2 * math.pi * (j + .5 * (i % 2)) / S
P = [[A(0, 0, -1.0)] * S] + [[A(r * bump(i, j) * math.cos(ang(i, j)), r * bump(i, j) * math.sin(ang(i, j)), z) for j in range(S)] for i, (r, z, k, o) in enumerate(R)] + [[A(0, 0, 1.08)] * S]
W = [[one('Nose')] * S] + [[mix(ang(i, j), k, o) for j in range(S)] for i, (r, z, k, o) in enumerate(R)] + [[one('Tail2')] * S]
BELT = ['Low', 'Low', 'Deep', 'Main', 'Main', 'GlowLava', 'Glow', 'Glow']
def tri(c, q, w, g):
    q = np.array(q)
    if np.linalg.norm(np.cross(q[1] - q[0], q[2] - q[0])) < 1e-6: return
    o = A(0, 0, q[:, 2].mean() * .5); ok = np.cross(q[1] - q[0], q[2] - q[0]) @ (q.mean(0) - o) > 0; m.t.append([c, q if ok else q[[0, 2, 1]], w if ok else [w[0], w[2], w[1]], g])
for i in range(len(P) - 1):
    for j in range(S):
        k = (j + 1) % S; lo, hi = P[i], P[i + 1]; a, b = W[i], W[i + 1]; c = BELT[i]
        # граница поясов рваная: часть граней берёт цвет соседа
        up = BELT[min(i + 1, 7)] if (j * 7 + i * 3) % 5 < 2 else c
        odd = (i - 1) % 2 if i > 0 else 0
        if i == 0: tri(c, (lo[0], hi[j], hi[k]), [a[0], b[j], b[k]], 'goo')
        elif i == len(P) - 2: tri(c, (lo[j], lo[k], hi[0]), [a[j], a[k], b[0]], 'goo')
        elif odd: tri(c, (lo[j], lo[k], hi[k]), [a[j], a[k], b[k]], 'goo'); tri(up, (lo[j], hi[j], hi[k]), [a[j], b[j], b[k]], 'goo')
        else: tri(c, (lo[j], lo[k], hi[j]), [a[j], a[k], b[j]], 'goo'); tri(up, (lo[k], hi[k], hi[j]), [a[k], b[k], b[j]], 'goo')
def skin_at(a, i, f):      # точка на шкуре между кольцами i и i+1 и её веса
    j = a / (2 * math.pi) * S; g = lambda q: (lambda t: P[q][int(t) % S] * (1 - t % 1) + P[q][(int(t) + 1) % S] * (t % 1))((j - .5 * ((q - 1) % 2)) % S); p = g(i) * (1 - f) + g(i + 1) * f
    r, z, k, o = R[i - 1] if f < .5 else R[i]; return p, mix(a, k, o)
# горячие пятна на боках
for a, i, f, s in ((.9, 4, .3, .17), (2.9, 3, .6, .13), (3.9, 4, .1, .2), (5.4, 3, .8, .15)):
    p, w = skin_at(a, i, f); d = unit(p); x = unit(np.cross(A(0, 0, 1), d)); u = np.cross(d, x); q = lambda k, h: [p + d * h + (x * math.cos(t) * 1.4 + u * math.sin(t)) * s * k for t in np.arange(6) * math.pi / 3]
    m.loft([q(1, -.04), q(.8, .03)], ['GlowLava'], [w] * 2, 'spark', mirror=False)
for i, r in ((1, .3), (2, .24), (3, .19)): ball(m, (0, 0, 0), (r, r, r * 1.15), ['Main', 'Light', 'GlowLava', 'GlowLava'], f'Bit{i}', 'bit', (4, 7), (90, 0, 0), mirror=False)
print('ТРЕУГОЛЬНИКОВ', len(m.t), 'КОСТЕЙ', len(m.bones))
if __name__ == '__main__': shots(m)
