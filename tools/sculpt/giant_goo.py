"""Комок магмы, который бегемот выплёскивает из озера. Живая густая жижа: в полёте тянется и дрожит, на дороге расплющивается кляксой. Одна сетка на все комки, гнут её кости, двигает src/client/giants/lava.luau.
Покой: шар радиусом 1 с серединой в нуле. Nose низ, им он падает; Rim1..8 бока по кругу, в кляксе это её языки; Tail1, Tail2, Tail3 шейка и тонкая нить, которая тянется назад к озеру; цвет один, как у лужи: пёстрый комок читался огненным метеором; Bit1..3 мелкие капли, в покое спрятаны внутри."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from giant_kit import *
N = 8; rim = lambda i: 2 * math.pi * i / N
bones = {'Core': (None, (0, 0, 0), (0, 0, .5)), 'Nose': ('Core', (0, 0, -.7), (0, 0, -1)), 'Tail1': ('Core', (0, 0, .5), (0, 0, .8)), 'Tail2': ('Core', (0, 0, .85), (0, 0, 1.1)), 'Tail3': ('Core', (0, 0, 1.05), (0, 0, 1.2)),
 **{f'Rim{i + 1}': ('Core', (.8 * math.cos(rim(i)), .8 * math.sin(rim(i)), 0), (math.cos(rim(i)), math.sin(rim(i)), 0)) for i in range(N)}, **{f'Bit{i}': ('Core', (0, 0, 0), (0, 0, .2)) for i in (1, 2, 3)}}
m = Model('giant_goo', dict(Main='#ff7000', Glow='#ff7000'), bones, gait='walk')
m.flat = 0; m.lit = lambda v: .97      # раскалённая: глубокой тени на ней не бывает
S = 24      # граней по кругу, по три на кость
def side_w(a):      # угол делят два соседних бока, вес переходит плавно: языки круглые
    x = (a / (2 * math.pi) * N) % N; i = int(x); f = x - i; f = f * f * (3 - 2 * f); return {f'Rim{i % N + 1}': 1 - f, f'Rim{(i + 1) % N + 1}': f}
def mix(a, k, other):      # k доля боков, остальное other
    w = {b: v * k for b, v in side_w(a).items()}
    for b, v in other.items(): w[b] = w.get(b, 0) + v * (1 - k)
    return {b: v for b, v in w.items() if v > .02}
# кольца снизу вверх: радиус, высота, доля боков, чему остальное
R = [(.27, -.97, .1, {'Nose': 1}), (.52, -.86, .3, {'Nose': 1}), (.75, -.67, .62, {'Nose': 1}), (.92, -.4, .88, {'Nose': 1}), (1.0, -.08, 1, {}), (.97, .24, .95, {'Core': 1}), (.84, .52, .68, {'Core': .5, 'Tail1': .5}), (.64, .74, .32, {'Core': .3, 'Tail1': .7}), (.42, .89, .1, {'Tail1': 1}),
 (.26, .98, 0, {'Tail1': .5, 'Tail2': .5}), (.17, 1.04, 0, {'Tail1': .1, 'Tail2': .9}), (.12, 1.08, 0, {'Tail2': .7, 'Tail3': .3}), (.085, 1.11, 0, {'Tail2': .3, 'Tail3': .7}), (.07, 1.14, 0, {'Tail3': 1})]
bump = lambda i, j: 1 + .03 * math.sin(i * .7 + j * 2 * math.pi / S * 3) + .02 * math.sin(j * 2 * math.pi / S * 2 + i)      # чуть неровный, но гладкий
ang = lambda i, j: 2 * math.pi * (j + .5 * (i % 2)) / S
P = [[A(0, 0, -1.0)] * S] + [[A(r * bump(i, j) * math.cos(ang(i, j)), r * bump(i, j) * math.sin(ang(i, j)), z) for j in range(S)] for i, (r, z, k, o) in enumerate(R)] + [[A(0, 0, 1.17)] * S]
W = [[one('Nose')] * S] + [[mix(ang(i, j), k, o) for j in range(S)] for i, (r, z, k, o) in enumerate(R)] + [[one('Tail3')] * S]
def tri(c, q, w, g):
    q = np.array(q)
    if np.linalg.norm(np.cross(q[1] - q[0], q[2] - q[0])) < 1e-6: return
    o = A(0, 0, q[:, 2].mean() * .5); ok = np.cross(q[1] - q[0], q[2] - q[0]) @ (q.mean(0) - o) > 0; m.t.append([c, q if ok else q[[0, 2, 1]], w if ok else [w[0], w[2], w[1]], g])
for i in range(len(P) - 1):
    for j in range(S):
        k = (j + 1) % S; lo, hi = P[i], P[i + 1]; a, b = W[i], W[i + 1]; c = up = 'Main'
        odd = (i - 1) % 2 if i > 0 else 0
        if i == 0: tri(c, (lo[0], hi[j], hi[k]), [a[0], b[j], b[k]], 'round_goo')
        elif i == len(P) - 2: tri(c, (lo[j], lo[k], hi[0]), [a[j], a[k], b[0]], 'round_goo')
        elif odd: tri(c, (lo[j], lo[k], hi[k]), [a[j], a[k], b[k]], 'round_goo'); tri(up, (lo[j], hi[j], hi[k]), [a[j], b[j], b[k]], 'round_goo')
        else: tri(c, (lo[j], lo[k], hi[j]), [a[j], a[k], b[j]], 'round_goo'); tri(up, (lo[k], hi[k], hi[j]), [a[k], b[k], b[j]], 'round_goo')
for i, r in ((1, .3), (2, .24), (3, .19)): ball(m, (0, 0, 0), (r, r, r * 1.15), ['Main'], f'Bit{i}', 'round_bit', (6, 10), (90, 0, 0), mirror=False)
ball(m, (0, 0, 0), (.03, .03, .03), ['Glow'], 'Core', 'seed', (3, 4), mirror=False)      # светящаяся крупинка внутри: без второй сетки Roblox не создаёт корневую деталь
print('ТРЕУГОЛЬНИКОВ', len(m.t), 'КОСТЕЙ', len(m.bones))
if __name__ == '__main__': shots(m)
