"""Снегирь Большого Бо (bo.py). Модель одна на обоих, у каждого свой экземпляр: один на ветке рябины BranchB2, второй на правом плече.
Единицы те же, что у Бо, ноги в нуле, клюв вперёд. Вылеплен с расправленными крыльями, складывает их код (FOLD в src/client/Bo.luau).
Силуэт: шар на ветке, чёрная шапка, короткий толстый клюв. Главное: алая грудь, белое пятно на крыле и надхвостье, их видно с саней.
Кости: Body, Head, WingL1, WingL2, Tail."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from bo_parts import *
S1, S2, S3 = (.76, -.3, 1.5), (1.6, -.3, 1.68), (3.0, .1, 1.68)
m = Model('bo_finch', dict(Red='#e2412c', RedL='#f4694a', Slate='#66738c', Black='#2a2230', White='#f3f1ee', Beak='#3d3440', Eye='#fffef8'), {
 'Body': (None, (0, .1, .5), (0, .1, 1.6)), 'Head': ('Body', (0, -.6, 1.75), (0, -.9, 2.5)), 'Tail': ('Body', (0, 1.0, 1.0), (0, 2.1, .75)), 'WingL1': ('Body', S1, S2), 'WingL2': ('WingL1', S2, S3)}, gait=None)
b = Body(); b.ball('Body', (0, .15, 1.12), (.98, 1.2, .95), k=.3).ball('Body', (0, -.42, 1.1), (.95, .82, .98), k=.3).limb('Body', (0, .8, 1.05), (0, 1.35, .9), .55, .34, .3)
V, F = b.mesh((0, -1.6, -.1), (1.4, 1.9, 2.6), .14, 140); m.body(V, F, [{'Body': 1.0}] * len(V), 'Slate')
for t in m.t:
    c = t[1].mean(0); n = unit(np.cross(t[1][1] - t[1][0], t[1][2] - t[1][0]))
    if c[1] > .92: t[0] = 'White'      # надхвостье и подхвостье
    elif n[2] < .3 and c[2] < 1.7 or c[1] < -.7: t[0] = 'RedL' if n[2] > .05 and n[1] < -.5 else 'Red'      # грудь и бока
h = Body(); h.ball('Head', (0, -.92, 2.12), (.7, .72, .64)); V, F = h.mesh((0, -1.9, 1.2), (1, 0, 3), .13, 66); m.body(V, F, [{'Head': 1.0}] * len(V), 'Black', 'head')
for t in m.t:      # щёки алые, шапка чёрная до глаз
    c = t[1].mean(0)
    if t[3] == 'head' and (c[2] < 1.98 and c[1] > -1.38 or c[2] < 1.72): t[0] = 'Red'
m.loft([[A(x * .26, -1.5, 2.02 + z * .22) for x, z in ((-1, 0), (-.5, 1), (.5, 1), (1, 0), (.5, -1), (-.5, -1))], [A(x * .21, -1.68, 1.99 + z * .18) for x, z in ((-1, 0), (-.5, 1), (.5, 1), (1, 0), (.5, -1), (-.5, -1))], [A(0, -1.86, 1.88)]], ['Beak'], [{'Head': 1.0}] * 3, 'beak', mirror=False)
e = A(.52, -1.38, 2.2); n = unit(e - A(0, -.92, 2.12)); x = unit(np.cross(A(0, 0, 1), n)); u = np.cross(n, x); hexa = lambda k, r, n_=6, o=A(0, 0, 0): [e + o + n * k + (x * math.cos(a) + u * math.sin(a)) * r for a in [2 * math.pi * i / n_ for i in range(n_)]]      # чёрный глаз в сером ободке: на чёрной шапке иначе не виден
for k0, k1, r, c, q in ((-.05, .03, .17, 'Slate', A(0, 0, 0)), (.0, .07, .125, 'Beak', A(0, 0, 0)), (.04, .095, .05, 'Eye', u * .045 - x * .03)): m.loft([hexa(k0, r, 5 if c == 'Eye' else 6, q), hexa(k1, r * .85, 5 if c == 'Eye' else 6, q)], [c], [{'Head': 1.0}] * 2, 'eyes')
def feather(p, d, L, w, color, bone, n=(0, 0, 1), t=.05):
    p, d, n = A(*p), unit(A(*d)), unit(A(*n)); x = unit(np.cross(d, n)); u = np.cross(x, d); k = p + d * L * .62; m.loft([[p], [k + x * w, k + u * t, k - x * w, k - u * t], [p + d * L]], [color], [{bone: 1.0}] * 3, 'feather')
for i in range(4): feather((.75 + i * .3, -.05, 1.6 - i * .01), (.12 + i * .1, 1, -.04), 1.0 + i * .03, .24, 'Black', 'WingL1')
for i in range(5): feather((1.6 + i * .2, -.2, 1.62), (.32 + i * .27, 1, 0), 1.3 - i * .05, .23, 'Black', 'WingL2')
def plate(P, z, t, color, bone): m.loft([[A(x, y, z + k * t) for x, y in P] for k in (-1, 1)], [color], [{bone: 1.0}] * 2, 'wing')
plate(((.55, .3), (.6, .52), (1.72, .5), (1.72, .22)), 1.68, .05, 'White', 'WingL1')
plate(((.5, -.5), (.5, .32), (1.7, .24), (1.7, -.52)), 1.7, .09, 'Slate', 'WingL1'); plate(((1.62, -.52), (1.62, .24), (2.3, .12), (2.75, -.12), (2.3, -.42)), 1.7, .08, 'Slate', 'WingL2')
for x, a in ((.12, .1), (.3, .26)): feather((x, 1.05, 1.02 - x * .1), (a, 1, -.2), 1.35 - x * .5, .2, 'Black', 'Tail', t=.06)
for y in (-.35,): m.loft([[A(.32 + a, y + c, z) for a, c in ((-.07, -.07), (.07, -.07), (0, .09))] for z in (.0, .4)], ['Beak'], [{'Body': 1.0}] * 2, 'legs')
shots(m)
