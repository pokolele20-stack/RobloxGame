"""Мармеладный глаукус, голубой ангел: чёрная тень это летящая ящерка с тремя парами салютов вместо лап и хвостом-лентой.
Поза: парит изогнувшись, грудь вверх, вееры раскрыты, хвост закручен. Три черты: пальцы-червячки от голубого к розовому, глаза-леденцы на широкой улыбчивой мордочке, лента со светящейся кромкой."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from curls import *
HEAD = (0, -2.0, 3.55); PITCH = 8; K = 1.12
TL = Curl((0, .9, 2.3), 6.9, [(0, -6), (.16, 2), (.32, 46), (.48, 108), (.64, 134), (.8, 96), (1, 22)], [(0, 180), (.3, 168), (.6, 188), (1, 172)]); TC = (0, .22, .44, .66)
FA, FC, FD = ((.5, -.95, 2.75), (1.2, -1.0, 3.1)), ((.45, .2, 2.35), (1.05, .4, 2.45)), ((.3, 1.05, 2.3), (.72, 1.35, 2.3))
class Twist(Curl):
    """Лента: спинка поворачивается вокруг оси на угол tw(s)."""
    def __init__(self, c, tw): self.__dict__.update(c.__dict__); self.tw = tw
    def at(self, s): p, d, u = Curl.at(self, s); a = math.radians(self.tw(s)); return p, d, u * math.cos(a) + np.cross(d, u) * math.sin(a)
m = Model('candy_glaucus', dict(Main='#3fb2f2', Deep='#2458c8', Light='#a5ecff', Cream='#f4fbff', Violet='#8d78f5', Pink='#ff6cb8', Dark='#1b1747', Lemon='#ffcf4d', Glow='#ffb0e6', GlowEye='#ffe250'), {
 'Body': (None, (0, .5, 2.3), (0, -.4, 2.45)), 'Chest': ('Body', (0, -.4, 2.45), (0, -1.2, 2.9)), 'Head': ('Chest', (0, -1.35, 3.1), (0, -2.9, 3.6)), 'Jaw': ('Head', (0, -1.9, 3.25), (0, -2.8, 3.2)), 'AntL': ('Head', (.32, -1.95, 4.1), (.6, -2.3, 5.1)),
 'FinAL1': ('Chest', *FA), 'FinAL2': ('FinAL1', FA[1], (2.6, -.6, 4.4)), 'FinCL1': ('Body', *FC), 'FinCL2': ('FinCL1', FC[1], (2.1, .8, 3.0)), 'FinDL1': ('Body', *FD), 'FinDL2': ('FinDL1', FD[1], (1.5, 1.8, 2.4)), **TL.bones('Tail', 'Body', TC)}, gait='fly')
b = Body()
b.ball('Chest', (0, -.95, 2.72), (.62, .8, .56), (24, 0, 0)).ball('Body', (0, .1, 2.34), (.5, .9, .46)).limb('Chest', (0, -1.1, 2.85), (0, -1.75, 3.35), .52, .5, .3).chain('Tail', [TL(0), TL(.1), TL(.2)], [.42, .27, .12], .3)
b.limb('FinAL1', (.3, -.95, 2.72), FA[1], .36, .28, .2).limb('FinCL1', (.2, .2, 2.35), FC[1], .3, .22, .2).limb('FinDL1', (.1, 1.0, 2.3), FD[1], .24, .17, .2)
V, F = b.mesh((0, -2.4, 1.4), (1.8, 2.6, 4.0), .07, 560); m.body(V, F, b.weights(V), 'Main')
m.decal('Cream', (0, 0, 0), (0, 0, -1), [(-.34, -2.4), (.34, -2.4), (.3, 0), (.12, 1.3), (-.12, 1.3), (-.3, 0)], up=(0, 1, 0), both=False)
for q in ([(.12, -1.9), (.42, -1.9), (.52, -1.0), (.14, -.6)], [(.12, -.55), (.46, -.15), (.42, .2), (.1, .55)], [(.1, .55), (.3, .75), (.2, 1.5), (.05, 1.5)]): m.decal('Deep', (0, 0, 0), (0, 0, 1), q, up=(0, 1, 0))      # узор спинки ромбами

def worm(bn, o, d, l, r, side_, n=5):
    """Мармеладный червячок: перетяжки, цвет от голубого к розовому, светящийся кончик."""
    o, d, u = A(*o), unit(A(*d)), unit(A(*side_)); u = unit(u - d * (d @ u)); x = np.cross(d, u); at = lambda s: o + d * l * s + u * l * .22 * s * s; G = []
    for s, k in ((-.12, .8), (.2, 1.05), (.36, .82), (.58, 1.0), (.72, .74), (.86, .72)): G.append([at(s) + (x * math.cos(2 * math.pi * j / n) + u * math.sin(2 * math.pi * j / n)) * r * k for j in range(n)])
    m.loft(G + [[at(1.04)]], ['Main', 'Violet', 'Violet', 'Pink', 'Glow', 'Glow'], [{bn: 1.0}] * 7, 'worms')
def fan_(bn, o, a0, a1, n, l, r, up, out=(1, 0, 0)):
    """Салют из n пальцев: углы от a0 до a1 в плоскости out и up, средние длиннее."""
    o, X, Y = A(*o), unit(A(*out)), unit(A(*up)); Z = np.cross(X, Y)
    for i in range(n): t = i / (n - 1); a = math.radians(a0 + (a1 - a0) * t); worm(bn, o + Z * .05 * (i % 2 * 2 - 1), X * math.cos(a) + Y * math.sin(a) + Z * .14 * (i % 2 * 2 - 1), l * (.66 + .34 * math.sin(math.pi * (.12 + .76 * t))) * (1 if i % 2 == 0 else .88), r, Y * .4 - Z)
fan_('FinAL2', FA[1], -40, 124, 9, 2.45, .19, (0, .5, .86), (1, -.12, 0)); fan_('FinCL2', FC[1], -50, 84, 7, 1.6, .15, (0, .72, .6), (1, .12, -.05)); fan_('FinDL2', FD[1], -30, 82, 5, 1.0, .115, (0, .9, .25), (1, .2, 0))

# голова
m.head([(-.98, [(0, .2), (.15, .16), (.24, .0), (.2, -.16), (.12, -.24), (0, -.26)]), (-.66, [(0, .46), (.34, .39), (.56, .02), (.48, -.26), (.27, -.4), (0, -.43)]), (-.2, [(0, .62), (.46, .5), (.82, .04), (.74, -.28), (.42, -.44), (0, -.48)]), (.3, [(0, .56), (.44, .46), (.84, .02), (.8, -.24), (.46, -.36), (0, -.38)]), (.78, [(0, .34), (.34, .28), (.62, -.02), (.6, -.2), (.36, -.28), (0, -.3)]), (1.08, [(0, .12), (.2, .09), (.34, -.06), (.33, -.17), (.2, -.22), (0, -.23)])], 'Main')
m.loft([[A(x, -d_, z) for x, z in ((-w, zt), (w, zt), (w * .7, zb), (-w * .7, zb))] for d_, w, zt, zb in ((-.1, .66, -.32, -.6), (.42, .68, -.32, -.6), (.8, .5, -.26, -.48), (1.02, .26, -.22, -.36))], ['Cream'], [{'Jaw': 1.0}] * 4, 'jaw', mirror=False)
m.decal('Deep', (0, 0, 0), (0, 0, 1), [(-.36, -.6), (-.1, -.74), (-.05, .4), (-.3, .0)], 'head', up=(0, -1, 0))
def bigeye(o, n, k):
    """Глаз-леденец: тёмная оправа, жёлтая радужка, щель ящерки, блики."""
    n = unit(A(*n)); o = A(*o); X = unit(np.cross(A(0, 0, 1), n)); Y = np.cross(n, X); rg = lambda r, h, sx=1, q=10: [o + (X * math.cos(2 * math.pi * (j + .5) / q) * r * sx + Y * math.sin(2 * math.pi * (j + .5) / q) * r) * k + n * h * k for j in range(q)]
    m.loft([rg(1.22, -.6), rg(1.22, .06), rg(.98, .2), rg(.62, .42), rg(.6, .42, .62), [o + n * .5 * k]], ['Dark', 'Dark', 'GlowEye', 'GlowEye', 'Dark'], [{'Head': 1.0}] * 6, 'eye')
    for x, y, r in ((.34, .38, .19), (-.2, -.36, .1)): c = o + (X * x + Y * y) * k; m.loft([[c + (X * math.cos(1.257 * j) + Y * math.sin(1.257 * j)) * r * k + n * h * k for j in range(5)] for h in (.3, .52)], ['Cream'], [{'Head': 1.0}] * 2, 'eye')
bigeye((.65, -.3, .32), (.8, -.62, .3), .41)
m.lock([(.3, -.64, .54), (.65, -.44, .79), (.89, .04, .66)], .13, .1, (.6, -.3, .7), ['Deep'], 'Head', 'brow', n=4, w0=.6, peak=.45)
for p0, p1, p2, bn, r in (((.3, -.05, .5), (.3, .0, 1.05), (.66, -.42, 1.35), 'AntL', .11),):      # усики-ринофоры с шариком-леденцом
    c = Path([p0, p1, p2], up=(1, 0, 0)); cane(m, c, lambda s, r=r: r * (1.2 - .4 * s), lambda ph, j, s: 'Pink' if ph % 3 == 0 else 'Cream', bn, 'horn', sides=5, pitch=2.0, flat=1, most=5, tip=False)
    e, d, u = c.at(1); x = np.cross(d, u); m.loft([[e + d * r * h + (x * math.cos(math.pi / 3 * j) + u * math.sin(math.pi / 3 * j)) * r * k for j in range(6)] for h, k in ((-.6, .9), (.4, 2.0), (1.8, 1.9), (2.9, .9))], ['Glow'], [{bn: 1.0}] * 4, 'horn')
for x in (.13,): m.badge('Dark', [[(-.035, .02), (.03, .04), (.035, -.02), (-.03, -.03)]], (x, -1.07, .0), (.2, -1, .6), thick=.06, mirror=True)
for x, y, z, r in ((.7, -.42, -.18, .1),): m.badge('Pink', [[(r * math.cos(1.047 * j), r * .7 * math.sin(1.047 * j)) for j in range(6)]], (x, y, z), (.9, -.5, -.1), thick=.06, mirror=True, group='mark')      # румянец
m.place(('head', 'jaw', 'eye', 'brow', 'horn', 'mark'), HEAD, (PITCH, 0, 0), K)

# драже по хребту и лента хвоста
for i, (y, r) in enumerate(((-1.35, .17), (-.85, .21), (-.3, .19), (.2, .16), (.62, .13))): P, N = skin(b, (0, y, 2.4), (0, 0, 1), far=2); gum(m, P, N, r, r * .9, ('Lemon', 'Pink')[i % 2], 'Chest' if y < -.4 else 'Body', 'drop', sides=6, mirror=False, up=(0, 1, 0))
RB = Twist(TL, lambda s: 96 * min(1, max(0, (s - .12) / .3)) + 70 * max(0, (s - .5) / .5))
RW = lambda s: .13 + .11 * math.sin(math.pi / 2 * min(1, s / .7))
grad = lambda s: 'Main' if s < .3 else ('Violet' if s < .56 else 'Pink')
cane(m, RB, RW, lambda ph, j, s: 'Glow' if j in (1, 4) else ('Light' if ph % 4 == 0 and s < .5 else ('Cream' if ph % 4 == 0 else grad(s))), TL.chain('Tail', TC), 'ribbon', sides=6, pitch=1.35, wide=2.9, flat=1, lo=.05, mirror=False, chev=True, tip=False)
p, d, u = RB.at(1); x = np.cross(d, u)
for sg in (1, -1): m.lock([p + x * sg * .32 - d * .15, p + x * sg * .42 + d * .5, p + x * sg * .8 + d * 1.1 + u * .2], .36, .16, tuple(u), ['Pink', 'Glow'], 'Tail4', 'ribbon', n=4, w0=.95, peak=.1, border=[.6], zig=.05, mirror=False)      # раздвоенный конец
fit(m, .92); tally(m)
if __name__ == '__main__': shots(m, face=(A(0, -1.75, 2.75), 1.6))
