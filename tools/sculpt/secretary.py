"""Птица-секретарь, писарь пустыни. Силуэт: ноги-ходули в чёрных «брюках», корпус фраком с длинными фалдами крыльев, гордая шея, веер перьев за затылком, хвост двумя лентами.
Поза: вытянулась во весь рост, грудь вперёд, голова чуть опущена, смотрит сверху вниз. Три черты: корона из перьев-лопаток, коралловая маска с длинными ресницами и орлиным клювом, золото на лапах и груди.
Палитра: слоновая кость, синий фрак, индиго на брюках и маховых, коралл на лице и ногах, бирюзовые глазки на перьях, золото."""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from lib import *
from kit_b import *
HEAD = (0, -2.1, 9.55); PITCH = 9; K = 1.25
B = {'Body': (None, (0, 1.2, 5.6), (0, -.2, 6.0)), 'Chest': ('Body', (0, -.2, 6.0), (0, -1.3, 6.8)), 'Neck': ('Chest', (0, -1.2, 6.9), (0, -1.75, 9.0)), 'Head': ('Neck', (0, -1.75, 9.0), (0, -3.9, 9.25)), 'Jaw': ('Head', (0, -2.6, 9.2), (0, -3.8, 8.95)), 'Crest': ('Head', (0, -1.4, 9.95), (0, .1, 11.9)), 'CrestL': ('Head', (.3, -1.3, 9.75), (1.5, .3, 11.1)),
 'LegL1': ('Body', (.7, .5, 5.5), (.95, -.15, 4.55)), 'LegL2': ('LegL1', (.95, -.15, 4.55), (.95, .55, 2.75)), 'LegL3': ('LegL2', (.95, .55, 2.75), (.95, -.1, -.95)),
 'WingL1': ('Chest', (.95, -.7, 6.8), (1.5, .4, 6.3)), 'WingL2': ('WingL1', (1.5, .4, 6.3), (1.4, 2.0, 5.5)), 'WingL3': ('WingL2', (1.4, 2.0, 5.5), (1.2, 4.2, 4.6)),
 'Tail': ('Body', (0, 2.0, 5.5), (0, 3.4, 5.0)), 'TailAL': ('Tail', (.2, 3.4, 5.0), (.3, 5.0, 4.5)), 'TailAL2': ('TailAL', (.3, 5.0, 4.5), (.8, 7.6, 4.9))}
m = Model('dune_secretary', dict(Main='#fff3dc', Second='#ffae78', Coat='#3f6be0', Coat2='#6fa0ff', Dark='#2a2150', Dark2='#4b3f94', Teal='#22b8b0', Coral='#ff6242', Coral2='#ff9a5c', Beak='#5a6fae', BeakT='#2b2a55', Gold='#ffcb2e', Mouth='#a3264a', Glow='#4dffe0', GlowEye='#ffe95a'), B, gait='biped')

# ---------- тело: лодочка грудью вперёд, тонкая шея ----------
b = Body(); b.ball('Chest', (0, -.75, 6.35), (1.05, 1.25, 1.2), (28, 0, 0)).ball('Body', (0, .6, 5.75), (1.0, 1.5, .98), (22, 0, 0)).limb('Body', (0, 1.2, 5.6), (0, 2.3, 5.3), .72, .34)
b.limb('Neck', (0, -1.0, 7.0), (0, -1.4, 8.0), .72, .44).limb('Neck', (0, -1.4, 8.0), (0, -1.75, 9.4), .44, .42)
b.ball('LegL1', (.72, .35, 5.2), (.62, .86, .95), (-20, 0, 0)).limb('LegL1', (.85, .1, 5.0), (.95, -.1, 4.5), .6, .52, .3).limb('LegL2', (.95, -.1, 4.5), (.95, .45, 2.95), .5, .24, .2)
V, F = cast(b, (0, -2.6, 2.4), (1.9, 3.0, 10.1), .08, 460); m.body(V, F, b.weights(V), 'Main')
m.paint('Coat', [(A(0, .5, 5.75), (0, -.55, -1))]); m.paint('Dark', [(A(0, 0, 5.75), (-.35, .5, 1)), (A(.22, 0, 0), (-1, 0, .1))]); m.paint('Dark', [(A(0, 0, 5.75), (.35, .5, 1)), (A(-.22, 0, 0), (1, 0, .1))])

# ---------- голова ----------
m.head([(-.75, [(0, .42), (.36, .32), (.52, .0), (.42, -.36), (0, -.46)]), (-.2, [(0, .66), (.44, .52), (.68, .06), (.54, -.42), (0, -.52)]), (.3, [(0, .62), (.42, .5), (.66, .08), (.52, -.4), (0, -.5)]), (.72, [(0, .42), (.3, .34), (.48, .04), (.4, -.34), (0, -.42)]), (1.0, [(0, .26), (.18, .2), (.34, .0), (.28, -.26), (0, -.32)])], 'Main')
m.paint('Dark', [(A(0, .12, 0), (0, -1, -.25)), (A(0, 0, -.12), (0, 0, -1))], 'head')      # тёмная шапочка, из неё растёт корона
EYE = ((.6, -.3, .1), (.86, -.5, .1))
for q in ([(-.78, .12), (-.4, .34), (.4, .3), (.74, .06), (.5, -.3), (-.2, -.4), (-.66, -.22)], [(.3, .24), (.74, .06), (1.15, .2), (.5, .3)]): m.decal('Coral', *EYE, q, 'head')      # маска из голой кожи
m.decal('Coral', (0, -.9, 0), (0, -1, .2), [(-.4, -.4), (-.44, .1), (0, .34), (.44, .1), (.4, -.4)], 'head', both=False)
m.decal('Dark', *EYE, [(-.36, -.06), (-.2, .18), (.2, .22), (.42, .1), (.24, -.2), (-.12, -.24)], 'head'); m.decal('GlowEye', *EYE, [(-.25, -.03), (-.13, .14), (.16, .17), (.31, .08), (.17, -.13), (-.08, -.16)], 'head'); m.decal('Dark', *EYE, [(-.07, .02), (.0, .16), (.12, .12), (.14, .0), (.04, -.1)], 'head')
m.lock([(.2, -.92, .34), (.5, -.62, .42), (.78, -.1, .36), (.84, .3, .5)], .17, .13, (.5, -.3, .8), ['Coral2', 'Coral'], 'Head', 'brow', n=4, border=[.5])      # надбровье козырьком
for i, (y, l) in enumerate(((-.5, .5), (-.3, .66), (-.08, .72), (.14, .62))): m.lock([(.66 + .04 * i, y, .36), (1.0 + .03 * i, y - .12, .5), (1.16 + .04 * i, y - .02 + .1 * i, .36 + l)], .07, .06, (0, 1, 0), ['Dark'], 'Head', 'brow', n=3, sides=3, w0=1, peak=.1)      # ресницы
bk = lambda f, w, t, l, z=0: [A(0, -f, t), A(w * .6, -f, t - (t - l) * .22), A(w, -f, l + (t - l) * .3), A(w * .7, -f, l), A(-w * .7, -f, l), A(-w, -f, l + (t - l) * .3), A(-w * .6, -f, t - (t - l) * .22)]
m.loft([bk(.72, .38, .36, -.16), bk(1.05, .33, .34, -.18), bk(1.45, .24, .22, -.2), bk(1.78, .15, -.02, -.32), bk(1.95, .08, -.3, -.56), [A(0, -1.92, -.74)]], ['Coral2', 'Beak', 'Beak', 'BeakT', 'BeakT'], [{'Head': 1.0}] * 6, 'beak', mirror=False)
m.decal('Dark', (.3, -1.12, .12), (1, -.2, .2), [(-.12, -.05), (.02, .06), (.12, .02), (.0, -.07)], 'beak')
m.loft([[A(-w, -f, t), A(w, -f, t), A(w * .6, -f, t - h), A(-w * .6, -f, t - h)] for f, w, t, h in ((.7, .34, -.28, .2), (1.1, .26, -.32, .2), (1.5, .13, -.38, .13))] + [[A(0, -1.66, -.42)]], ['Coral2', 'Beak', 'BeakT'], [{'Jaw': 1.0}] * 4, 'beak', mirror=False)
m.loft([[A(-w, -f, -.24), A(w, -f, -.24), A(0, -f, -.36)] for f, w in ((.6, .3), (1.3, .2))], ['Mouth'], [{'Head': 1.0}] * 2, 'beak', mirror=False)
def quill(p, d, l, w_, n, bone, mir, bow=.25):
    """Перо-лопатка: тонкий стержень, широкий конец, светящийся глазок."""
    d = unit(A(*d)); n = unit(A(*n) - d * (A(*n) @ d)); p = A(*p); P = [p, p + d * l * .45 + n * bow, p + d * l * .8 + n * bow * .6, p + d * l - n * bow * .5]
    m.lock(P, w_, .07, tuple(n), ['Dark', 'Coat', 'Gold'], bone, 'crest', n=5, sides=4, prof=lambda s: .2 if s < .3 else (.2 + .8 * math.sin(math.pi / 2 * min(1, (s - .3) / .42)) if s < .74 else math.cos(math.pi / 2 * ((s - .74) / .26) ** 1.3)), border=[.52, .84], zig=.06, mirror=mir)
    c = p + d * l * .72 + n * bow * .62; q = np.cross(d, n)
    for sg in (1,): m.badge('Glow', [[tuple(v) for v in ((0, .3 * w_ / .3), (.12, .02), (0, -.2), (-.12, .02))]], c + n * sg * .05, tuple(n * sg), up=tuple(d), thick=.05, bone=bone, group='crest', mirror=mir)
for i, (a, l) in enumerate(((78, 2.3), (52, 2.9), (24, 2.7), (-4, 2.1))): t = math.radians(a); d = A(0, math.cos(t), math.sin(t)); quill(A(0, .35 - .1 * i, .5 - .2 * i), d, l, .34, (0, -math.sin(t), math.cos(t)), 'Crest', False)
for i, (a, sp, l) in enumerate(((82, 22, 2.3), (62, 42, 2.6), (34, 24, 2.7), (12, 44, 2.2))): t, q = math.radians(a), math.radians(sp); d = A(math.sin(q), math.cos(t) * math.cos(q), math.sin(t) * math.cos(q)); quill(A(.2, .3 - .08 * i, .42 - .18 * i), d, l, .34, (.75, -math.sin(t), math.cos(t)), 'CrestL', True)
for x_, z_, l in ((0, .42, 1.25), (.3, .3, 1.2), (.5, .02, 1.05), (.15, .05, 1.15), (.36, -.2, .95)): m.lock([(x_, .55, z_), (x_ * 1.15, 1.0, z_ + .02), (x_ * 1.1, 1.0, z_ - l)], .26, .12, (x_ * .6, 1, .4), ['Main', 'Second'], 'Head', 'brow', n=4, border=[.62], zig=.06, mirror=x_ > 0)
m.place(('head', 'brow', 'beak', 'crest'), HEAD, (PITCH, 0, 0), K)

# ---------- оперение ----------
for r_, (z, k_, l, n_, w_) in enumerate(((7.05, 1.0, 1.55, 9, .42), (7.6, .9, 1.35, 8, .36))):      # воротник острых перьев: ложится на плечи, внизу длиннее
    for i in range(n_ // 2 + 1):
        t = 2 * math.pi * i / n_ if r_ == 0 else 2 * math.pi * (i + .5) / n_
        if t > math.pi + .01: continue
        o = A(math.sin(t), -math.cos(t), 0); c = A(0, -1.0 - .3 * r_, z + .3 * (1 - math.cos(t)) * .4); p = hit(b, c, o); e = hit(b, c + A(0, 0, -.5), o + A(0, 0, -.2)); m.lock([p - o * .12 + A(0, 0, .25), p + o * .24 - A(0, 0, .15), e + o * .3 - A(0, 0, .15), e + o * .22 - A(0, 0, l - .5)], w_, .13, tuple(o + A(0, 0, .3)), ['Main', 'Second'], {'Neck': .4, 'Chest': .6} if r_ else 'Chest', 'down', n=4, w0=.55, peak=.5, border=[.62], zig=.09, mirror=t > .01)
for r_, (y0, l, cc) in enumerate(((1.35, 1.35, ['Coat', 'Dark2']), (.75, 1.3, ['Coat', 'Coat2']), (.1, 1.25, ['Coat2', 'Main']), (-.45, 1.1, ['Main', 'Second']))):      # спина: черепица плаща
    for j in range(3 if r_ % 2 else 2): x = j * .5 if r_ % 2 else .27 + j * .5; p = hit(b, (0, y0, 5.6 + .35 * (r_ == 3)), (x * .9, .1, 1)); n = normal(b, p); m.lock([p - n * .1 - A(0, .35, 0), p + n * .2 + A(x * .1, .4, -.08), p + n * .08 + A(x * .15, l, -.45)], .36, .11, tuple(n), cc, 'Body' if r_ < 2 else 'Chest', 'down', n=3, w0=.7, border=[.6], zig=.07, mirror=x > .01)
for i in range(3):      # манишка на груди
    for j in range(4 - i % 2): x = (j + .5 * (i % 2)) * .36; o = A(x * 1.1, -1, -.15 - .25 * i); p = hit(b, (0, -.5, 6.5 - .25 * i), o); n = normal(b, p); scale(m, p, (x * .1, .2, -1), n, .3, .85, .12, 'Main', 'Chest', 'down', x > .01, color2='Second')
def feather(p, d, n, l, w_, cols, bone, border, bend_=.0, k=4, thick=.07, tip=.5):
    d = unit(A(*d)); n = unit(A(*n) - d * (A(*n) @ d)); p = A(*p); m.lock([p, p + d * l * .5 + n * bend_, p + d * l - n * bend_ * .4], w_, thick, tuple(n), cols, bone, 'wing', n=k, sides=4, prof=lambda s: .6 + .4 * min(1, s / .35) if s < .7 else max(.02, math.cos(math.pi / 2 * ((s - .7) / .3) ** 1.6)), border=border, zig=.07)
for i in range(7): t = i / 6; feather((1.5 - .1 * i, .1 + .34 * i, 6.3 - .16 * i), (.2 - .12 * t, 1, -.4 - .02 * i), (1, 0, .25), 2.9 + .75 * math.sin(math.pi * (.25 + .55 * t)), .36, ['Dark', 'Dark2', 'Teal'], [('WingL2', 0), ('WingL3', .45)], [.4, .86], .16, 4)      # маховые фалдами
for i in range(6): t = i / 5; feather((1.55 - .03 * i, -.55 + .36 * i, 6.5 - .16 * i), (.2, 1, -.62), (1, 0, .3), 1.7, .36, ['Coat', 'Coat2'], 'WingL2' if i > 2 else 'WingL1', [.66], .14, 3, .09)
for r_ in range(2):
    for i in range(4): p = A(1.1 + .24 * r_, -1.12 + .4 * i + .16 * r_, 7.12 - .12 * i - .3 * r_); feather(p, (.5, 1, -.75), (1, -.45, .5), 1.2, .4, ['Coat2', 'Second'] if r_ else ['Coat', 'Coat2'], 'WingL1', [.6], .12, 3, .1)
for i in range(-1, 3):      # бахрома «брюк»
    for j in range(6):
        t = 2 * math.pi * (j + .5 * (i % 2)) / 6
        if math.sin(t) < (-.3 if i < 1 else -.6): continue
        z = 4.75 - .55 * i; c = A(.95, -.12 + .3 * max(0, 4.5 - z) * .9, z); o = A(math.sin(t), -math.cos(t), 0); r = (.62, .5, .42, .32)[i + 1]; p = c + o * r; m.lock([p - A(0, 0, -.2), p + o * .2 + A(0, .05, -.45), p + o * .08 + A(0, .24, -1.0 + .1 * i)], .28 - .04 * i, .09, tuple(o), ['Dark', 'Dark2'], 'LegL2' if i > 0 else 'LegL1', 'breech', n=3, border=[.62], zig=.06)
# хвост: веер коротких и две ленты
for i, (x, l) in enumerate(((.55, 2.4), (.34, 3.0))): feather((x * .5, 1.9, 5.45 - .06 * i), (x * .5, 1, -.32), (0, .3, 1), l, .36, ['Coat', 'Dark', 'Main'], 'Tail', [.55, .82], .1, 4)
m.lock([(.14, 1.9, 5.6), (.22, 4.0, 4.4), (.35, 5.8, 3.7), (.95, 8.0, 5.3)], .46, .08, (0, .3, 1), ['Coat', 'Coat2', 'Dark', 'Gold'], [('Tail', 0), ('TailAL', .35), ('TailAL2', .7)], 'tail', n=8, sides=4, prof=lambda s: .5 + .1 * s if s < .6 else (.56 + .44 * math.sin(math.pi / 2 * min(1, (s - .6) / .2)) if s < .82 else max(.02, math.cos(math.pi / 2 * ((s - .82) / .18) ** 1.5))), border=[.5, .7, .88], zig=.08)

# ---------- ноги ----------
AN, FT = A(.95, .5, 2.8), A(.95, -.1, -.85)
ball(m, AN, .27, 'Coral', 'LegL3', 'shank', 6, 4, mirror=True); seg(m, AN, FT, .21, .22, (0, 1, .2), ['Coral', 'Coral2', 'Coral2', 'Coral'], 'LegL3', 'shank', 6, .86, 1.0, ends=(1.0, 1.1))
cuff(m, AN * .72 + FT * .28, AN * .53 + FT * .47, (.36, .36), ('Gold', 'Teal'), 'LegL3', 'gold', 7); cuff(m, AN * .26 + FT * .74, AN * .17 + FT * .83, (.34, .35), ('Gold', 'Gold'), 'LegL3', 'gold', 6)
for a, l in ((-34, .95), (0, 1.15), (34, .95), (180, .55)): t = math.radians(a); d = A(math.sin(t), -math.cos(t), 0); p = FT + A(0, 0, -.08); q = p + d * l; q[2] = -.99; seg(m, p, q, .2, .15, (0, 0, 1), ['Coral', 'Coral2', 'Coral', 'Coral2'], 'LegL3', 'shank', 5, 1.05, .95); m.lock([q - d * .08 + A(0, 0, .02), q + d * .22 + A(0, 0, .12), q + d * .42 + A(0, 0, -.15)], .12, .13, tuple(np.cross(d, A(0, 0, 1))), ['BeakT'], 'LegL3', 'shank', n=2, w0=.95, peak=.1)
# ---------- нагрудник ----------
NA, NB = A(0, -1.36, 8.0), A(0, -1.52, 8.5); cuff(m, NA, NB, (.56, .52), ('Gold', 'Teal'), 'Neck', 'gold', 8, False, up=(1, 0, 0))
gem(m, (0, -1.98, 7.98), (0, -.3, -1), .85, .3, ['Gold', 'Glow', 'Glow', 'Gold'], 'Neck', 'gold', 6, .45, flat=.6); gem(m, (.34, -1.86, 7.98), (.15, -.3, -1), .55, .16, ['Gold', 'Teal', 'Teal', 'Gold'], 'Neck', 'gold', 4, .5, flat=.7, mirror=True)
fit(m, 8.0)
if __name__ == '__main__': shots(m, face=(A(0, -1.6, 6.75), 1.7))
