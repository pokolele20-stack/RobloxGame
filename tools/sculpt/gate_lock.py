"""Замок ворот на цепи: корень наверху цепи (z = 0), всё висит вниз, лицо в -Y. Цифры и полоса рисуются в игре поверх пластины и доски.
Половинки Half... расходятся по трещине, когда мир открывается. Излом светится: Glow. Цвета семи миров в LOOKS, порядок как в основном наборе."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
import lib, props
from lib import *
C = ('Metal', 'MetalL', 'MetalD', 'Rim', 'Plate', 'Chain', 'ChainD', 'Board', 'BoardD', 'Glow')
LOOKS = {
    'pine': ('#FFB422', '#FFE08A', '#C76A14', '#86C93A', '#3A2433', '#C9C3D4', '#7D7890', '#EE9A52', '#8A4430', '#7DFFB8'),
    'crystal': ('#FF62CF', '#FFC9F3', '#A92AA8', '#5CEBC9', '#24124E', '#BFFFF6', '#2B8FB8', '#6F58C9', '#3A2780', '#8CFFF4'),
    'desert': ('#FFC72C', '#FFF1A0', '#D07A1C', '#24CFBD', '#2A1630', '#E8C598', '#A06A48', '#E2653B', '#8A3433', '#7DFFE9'),
    'candy': ('#F52C4C', '#FF8FA0', '#AE113F', '#FFF6E4', '#4B2430', '#5CE5C6', '#1BA69E', '#FF8F2B', '#B4511C', '#FFF08A'),
    'lava': ('#7A78B4', '#B3B0E6', '#43406E', '#FF7420', '#1E1732', '#B3A3AE', '#5C5470', '#5F5F92', '#2F2C52', '#FFAE1C'),
    'shroom': ('#FF5CAE', '#FFAAD6', '#B92C80', '#FFE9C4', '#2A1B4A', '#B4F060', '#2F9A6C', '#A25C7C', '#613069', '#5CFFD0'),
    'space': ('#F4F1FF', '#FFFFFF', '#9A9EDC', '#FFC23A', '#23245C', '#B7BBEA', '#5E66B0', '#5E66B0', '#2F3478', '#7DF6FF')}
m = props.Prop('gate_lock', dict(zip(C, LOOKS['pine'])), None); m.gait = 'gate'; m.looks = {k: list(v) for k, v in LOOKS.items()}
def bone(n, p, a): m.bones[n] = (p, A(*a), A(*a) + A(0, 0, 1))
bone('Chain1', 'Body', (0, 0, 0)); bone('Chain2', 'Chain1', (0, 0, -2.6)); bone('Lock', 'Chain2', (0, 0, -5.0)); bone('HalfL', 'Lock', (3.6, 0, -13.4)); bone('HalfR', 'Lock', (-3.6, 0, -13.4)); bone('Board', 'Lock', (0, 0, -18.6))
TAU = 2 * math.pi
def link(at, h, w, r, turn, b, cols=('Chain', 'ChainD')):
    """Звено: сплющенное кольцо."""
    N = 8; o = A(*at); R = rotm(0, 0, turn); c = [A(w * math.cos(TAU * (j + .5) / N), 0, h * math.sin(TAU * (j + .5) / N)) for j in range(N)]; G = []
    for j in range(N): d = unit(A(c[j][0] / w, 0, c[j][2] / h)); G.append([o + R @ (c[j] + d * r * u + A(0, r * v, 0)) for u, v in ((1, 0), (0, 1), (-1, 0), (0, -1))])
    for j in range(N):
        k = (j + 1) % N; mid = sum(G[j] + G[k]) / 8
        for i in range(4): n = (i + 1) % 4; q = [G[j][i], G[j][n], G[k][n], G[k][i]]; f = np.cross(q[1] - q[0], q[2] - q[0]); q = q[::-1] if f @ (sum(q) / 4 - mid) < 0 else q; col = cols[0] if i in (0, 3) else cols[1]; m.t += [[col, np.array([q[0], q[1], q[2]]), [{b: 1.0}] * 3, 'link'], [col, np.array([q[0], q[2], q[3]]), [{b: 1.0}] * 3, 'link']]
for i in range(3): link((0, 0, 4.6 - i * 2.3), 1.62, .95, .42, 90 * (i % 2), 'Chain1')      # верх цепи прячется в арке
link((0, 0, -2.3), 1.62, .95, .42, 90, 'Chain2'); link((0, 0, -4.6), 1.62, 1.05, .45, 0, 'Chain2')
# дужка: каждая половина держится за свою половинку замка
for s, b in ((1, 'HalfL'), (-1, 'HalfR')):
    P = [A(.04 * s, 0, -6.1), A(1.9 * s, 0, -6.35), A(3.5 * s, 0, -7.6), A(4.1 * s, 0, -9.4), A(4.1 * s, 0, -11)]; X = np.linspace(0, 1, 5)
    m.pipe(lambda t, P=P: A(*[np.interp(t, X, [p[i] for p in P]) for i in range(3)]), lambda t: 1.02, ['MetalL'], b, 'shackle', n=6, sides=6, tip=False)
# корпус: плечи скруглены, посередине трещина зигзагом
Z = [-19.4, -18.9, -17.2, -15.4, -13.6, -11.8, -10.2, -9.5]; W = [6.3, 7.1, 7.5, 7.5, 7.4, 7.0, 5.9, 4.7]; ZZ = [.5, -.6, .9, -.9, .8, -.8, .5, -.3]; D = [1.7, 2.2, 2.3, 2.3, 2.3, 2.2, 2.0, 1.6]
def half(s, b, W, D, x0, y0, y1, cols, cut, zs=Z, zz=ZZ):
    G = []
    for z, w, d, c in zip(zs, W, D, zz):
        f, k = y0(d), y1(d); v = .7 if x0 else .3; q = [(w, f + v), (w - v, f), (c * s + .02, f), (c * s + .02, k), (w - v, k), (w, k - v)] if y1(1) != y0(1) else None; G.append([A(x * s, y, z) for x, y in q])
    n0 = len(m.t); m.loft(G, ['Metal'], [{b: 1.0}] * len(G), 'case', mirror=False)
    for t in m.t[n0:]:
        n = unit(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0])); c = t[1].mean(0); inner = n[0] * s < -.4 and abs(c[0]) < 1.6
        t[0] = cut if inner else cols(c, n)
for s, b in ((1, 'HalfL'), (-1, 'HalfR')):
    half(s, b, W, D, True, lambda d: -d, lambda d: d, lambda c, n: 'MetalL' if n[2] > .5 or abs(n[0]) > .35 and n[1] < -.3 else 'MetalD' if n[2] < -.4 or n[1] > .3 else 'Metal', 'Glow')
    half(s, b, [w * k for w, k in zip([6.0] * 6, (.9, 1, 1, 1, 1, .9))], [1] * 6, False, lambda d: -2.95, lambda d: -1.6, lambda c, n: 'Rim', 'Glow', [-17.9, -17.4, -15.4, -13.6, -11.9, -11.4], [-.6, .9, -.9, .8, -.8, .2])
    half(s, b, [w * k for w, k in zip([5.4] * 6, (.93, 1, 1, 1, 1, .93))], [1] * 6, False, lambda d: -3.1, lambda d: -2.5, lambda c, n: 'Plate', 'Glow', [-17.3, -16.9, -15.4, -13.6, -12.4, -12.0], [-.6, .9, -.9, .8, -.8, .2])
    for x, z in ((6.55, -17.6), (6.5, -11.6)): m.lathe([(.55, 0), (.42, .4), (0, .5)], ['MetalL'], (x * s, -2.1, z), (90, 0, 0), 6, bone=b)
    link((s * 5.2, 0, -19.9), .95, .7, .3, 90, 'Board')
# доска с полосой
m.box((0, 0, -22.9), (17.6, 1.5, 4.8), 'Board', bevel=.35, bone='Board'); m.box((0, -.55, -22.9), (16.2, 1.0, 3.6), 'Plate', bevel=.2, bone='Board')
for s in (1, -1): m.box((s * 8.7, 0, -22.9), (1.3, 2.3, 5.4), 'BoardD', bevel=.3, bone='Board'); m.lathe([(.5, 0), (.4, .35), (0, .45)], ['Rim'], (s * 8.7, -1.1, -22.9), (90, 0, 0), 6, bone='Board')
lib.shots(m, views=((20, 6), (180, 6), (4, 2), (150, 28)))
