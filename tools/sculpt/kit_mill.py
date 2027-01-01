"""Общая дорожка питомцев на настиле: рисунок четырёх ступеней берётся из kit_camp.py (mill_1..4), отличается только то, что мешало бы зверю
входить и разворачиваться: барабаны вровень с полотном, сзади пологий заход, у первой ступени нет столбов и верёвок вдоль полотна.
Перёд смотрит в -Z, полотно на высоте 2,2, заход от z = 8,5 до 12,7. Эти же числа в Shared/Kerb.luau (Kerb.mill)."""
import sys, pathlib; here = pathlib.Path(__file__).resolve().parent; sys.path.insert(0, str(here))
src = (here / 'kit_camp.py').read_text()
exec(compile(src[:src.rindex('K.done()')], 'kit_camp.py', 'exec'))     # краски и приёмы лагеря
camp = K; K = Kit('mill', camp.colors); K.look = 'kit_camp'
body = src[src.index('# ---------- беговые дорожки ----------'):src.index("@K.prop(nodes={'FlagL'")]
for n in '1234': body = body.replace(f'def mill_{n}(m)', f'def run_{n}(m)')
# Первая ступень: задние столбы, верёвка от них к передним и задние сугробы на столбах уходят.
def cut(a, b=''):
    global body
    assert body.count(a) == 1, (body.count(a), a); body = body.replace(a, b)
cut("; log(m, (s * 4.35, 6.6, .6), (s * 4.3, 6.7, 5.0), .5, 'Log2', 1, sides=6, ends=None)")
cut("; drift(m, (s * 4.3, 6.7, 4.9), (.74, .74, .7), 3, 7)")
cut("        tube(m, [(s * 4.2, -6.4, 5.0), (s * 4.35, -2.6, 3.95), (s * 4.35, 2.2, 3.8), (s * 4.3, 6.6, 4.7)], .22, 'Rope', 4, None)\n")
# Вторая: кристаллы на заднем конце бортов, четвёртая: плавники там же. Зверь, разворачиваясь, задевал бы их боком и хвостом.
cut(", (4.4, 7.4, 2.6, .5, (.05, .35, 1), 'Ice'), (3.7, 8.0, 1.6, .4, (-.2, .5, 1), 'Ice2')", ",")
cut("        m.lock([(s * 4.3, 6.6, 1.6), (s * 4.7, 8.8, 2.8), (s * 4.7, 9.0, 5.2)], .9, .24, (1, 0, 0), ['Vio', 'Pink'], 'Body', 'fin', n=3, w0=.9, border=.6, mirror=False)\n")
exec(compile(body, 'kit_camp.py', 'exec'))

# Барабан вровень с полотном: через прежний, на две трети stud выше, лапа переступала бы.
def drum(m, color, cap, r=1.45, sides=8, seg=3, rings=()):
    r = .92
    for y in (-7.55, 7.55): tube(m, [(-4.8 + 9.6 * i / seg, y, 1.3) for i in range(seg + 1)], [r - (.08 if i in (0, seg) else 0) for i in range(seg + 1)], color, sides, cap, group='drum'); [flat(m, c, [ngon(8, r * k)], (s * 4.8, y, 1.3), (s, 0, 0), .03 + .03 * i) for s in (1, -1) for i, (c, k) in enumerate(rings)]
SKIN = {'run_1': ('Log', 'Log2', 'Dark', 'Rope', None), 'run_2': ('Steel', 'Iron', 'Blue2', 'Ice2', 'GlowIce'), 'run_3': ('Gold', 'Gold2', 'Red2', 'Ruby', None), 'run_4': ('Night', 'Vio', 'Night', 'Pink', 'GlowIce')}
def climb(m, side, trim, deep, cleat, glow):
    """Заход сзади: пологий помост с поперечными рейками, по нему взбегают и сходят все, и тяжёлые тоже."""
    a, b, h, w = 8.5, 12.7, 2.2, 3.85; n = unit(A(0, h, b - a)); z = lambda y: h * (b - y) / (b - a)
    face(m, deep, [A(-w, a, h), A(w, a, h), A(w, b, .06), A(-w, b, .06)], n, 'ramp')
    face(m, deep, [A(-w, a, h), A(w, a, h), A(w, a, 0), A(-w, a, 0)], A(0, -1, 0), 'ramp')
    for s in (1, -1):
        face(m, side, [A(s * w, a, h), A(s * w, b, .06), A(s * w, b, 0), A(s * w, a, 0)], A(s, 0, 0), 'ramp')
        P = [A(s * (w + .2), a - .1, h + .12), A(s * (w + .2), (a + b) / 2, z((a + b) / 2) + .12), A(s * (w + .2), b + .1, .22)]; tube(m, [tuple(p) for p in P], .3, trim, 5, 'End' if trim == 'Log2' else trim)
    for i in range(5):
        y = a + .55 + i * .78; c = A(0, y, z(y)); L = w - .25
        m.cyl(tuple(c + n * .02 - A(L, 0, 0)), tuple(c + n * .02 + A(L, 0, 0)), .13, .13, cleat, 5)
    if glow: face(m, glow, [A(-.5, a + .2, z(a + .2)) + n * .05, A(.5, a + .2, z(a + .2)) + n * .05, A(.5, b - .3, z(b - .3)) + n * .05, A(-.5, b - .3, z(b - .3)) + n * .05], n, 'mark')
for i, (name, f, nodes) in enumerate(K.list):
    if name in SKIN:
        def both(m, f=f, skin=SKIN[name]): f(m); climb(m, *skin)
        both.__doc__ = f.__doc__; K.list[i] = (name, both, nodes)
K.done()
