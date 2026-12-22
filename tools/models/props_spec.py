"""Сани и реквизит: формы, цвета, точки. Координаты в studs, Z вверх, перёд в сторону -Y."""
import math
from pd import P, ball, limb, rough, ngon, V, f

M = {}


def model(id, title, slots, parts, pivots=None, points=None, budget=800):
    M[id] = dict(title=title, slots=slots, parts=parts, pivots=pivots or {}, points=points or {}, budget=budget)


def floor(z=0.0):
    return f"cut(slab(rect(2000, 2000), 400, on: xy, at: [0, 0, {f(z)} - 200]))"


# ---------- сани ----------
def runner(p, x, w, y0, y1, th, curl):
    """Полоз: ровный низ и загнутый вверх нос."""
    out, inn = [], []
    cy, cz, r = y0, curl, curl
    for a in range(270, 119, -30):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        out.append((cy + r * c, cz + r * s))
        inn.append((cy + (r - th) * c, cz + (r - th) * s))
    p.side([(y1, 0), (y1 + .5, th * .5), (y1, th)] + inn + out[::-1], x - w / 2, x + w / 2)


main = P("Body", "Main")
for i, (x, y0, y1) in enumerate([(-2.6, -4.3, 5.0), (-1.3, -4.7, 5.3), (0, -4.9, 5.1), (1.3, -4.6, 5.4), (2.6, -4.2, 4.9)]):
    main.box((x, (y0 + y1) / 2, 2.35 + (i % 2) * .08), (1.2, y1 - y0, .5), .14)
main.box((0, -4.6, 3.5), (6.6, .55, 2.3), .2, (18, 0, 0)).box((0, -5.05, 4.85), (4.4, .6, 1.2), .25, (18, 0, 0))
main.box((0, 1.25, 4.4), (5.6, .6, 3.4), .25, (-10, 0, 0))
sec = P("Body", "Second")
for y in (-3.2, 0, 3.4):
    sec.box((0, y, 1.85), (6.4, .8, .6), .15)
    for s in (-1, 1):
        sec.box((s * 2.75, y, 1.15), (.7, .75, 1.3), .12, (0, s * 8, 0))
sec.box((0, 2.35, 4.0), (5.6, .5, 2.9), .12).box((0, 5.05, 4.0), (5.6, .5, 2.9), .12)
for s in (-1, 1):
    sec.box((s * 2.65, 3.7, 4.0), (.5, 2.9, 2.8), 0)
acc = P("Body", "Accent")
acc.box((0, -.55, 3.1), (5.2, 2.9, 1.0), .3).box((0, .8, 4.5), (4.6, .55, 2.4), .22, (-10, 0, 0))
acc.box((0, -5.08, 3.75), (6.8, .3, .7), .1, (18, 0, 0))
for y in (2.35, 5.05):
    acc.box((0, y, 4.75), (5.9, .7, .5), .12)
for s in (-1, 1):
    acc.box((s * 2.65, 3.7, 4.75), (.7, 2.9, .44), 0)
dark = P("Body", "Dark")
for s in (-1, 1):
    runner(dark, s * 2.85, .75, -4.6, 5.4, .55, 1.9)
dark.cyl(6, .5, (-3.2, -6.0, 3.2), 6.4, (0, 90, 0)).box((0, -6.25, 3.0), (1.1, .5, .9), .15)
glow = P("Body", "Glow")
for s in (-1, 1):
    glow.box((s * 2.9, -5.1, 5.45), (.95, .95, 1.1), .25)
gd = P("Body", "White")
for s in (-1, 1):
    gd.box((s * 2.9, -5.1, 4.8), (1.2, 1.2, .3), .1).cone(4, 1.25, .3, (s * 2.9, -5.1, 6.0), .55, turn=45)
model("sled_wood", "Деревянные сани", dict(Main="#d9853b", Second="#9a5426", Accent="#e8412f", Dark="#5d6b80", Glow="#ffd23e", White="#ffe9c9"),
      [main, sec, acc, dark, glow, gd], points=dict(seat=(0, -.6, 3.6), basket=(0, 3.7, 2.7), hitch=(0, -6.3, 3.0)), budget=2500)

main = P("Body", "Main")
main.side([(-6.1, 2.2), (-5.0, 1.5), (4.8, 1.5), (5.6, 2.3), (5.6, 4.6), (4.9, 5.3), (2.4, 5.3), (1.5, 6.1), (.7, 6.0), (.9, 3.0), (-2.6, 2.9), (-3.4, 4.3), (-4.4, 4.0)], -2.7, 2.7, .3)
main.cutbox((0, 3.6, 4.6), (4.2, 2.6, 3.4))
sec = P("Body", "Second")
for s in (-1, 1):
    a, b = (2.55, 3.35) if s > 0 else (-3.35, -2.55)
    sec.side([(-5.6, 2.3), (-4.6, 1.9), (4.4, 1.9), (5.9, 3.4), (5.5, 4.4), (1.2, 4.3), (-2.4, 3.5), (-3.6, 3.7)], a, b, .22)
sec.side([(4.3, 5.0), (5.9, 5.0), (6.7, 7.0), (5.6, 7.0)], -.35, .35, .1).box((0, 6.0, 7.1), (6.4, 1.6, .4), .15, (-6, 0, 0))
acc = P("Body", "Accent")
acc.box((0, -.7, 3.2), (4.2, 3.0, .8), .25).box((0, .75, 4.6), (4.0, .6, 2.7), .25, (-7, 0, 0))
for s in (-1, 1):
    acc.box((s * 3.4, .6, 2.9), (.25, 6.0, .5), .08).box((s * 3.15, 6.0, 7.3), (.5, 1.9, 1.3), .15)
acc.side([(-6.35, 2.3), (-5.6, 1.9), (-3.9, 4.35), (-4.5, 4.35)], -.8, .8, .1)
dark = P("Body", "Dark")
for s in (-1, 1):
    runner(dark, s * 2.9, .8, -4.9, 5.6, .5, 1.6)
    for y in (-3.2, 3.2):
        dark.box((s * 2.75, y, 1.1), (.65, 1.4, 1.5), .12, (0, s * 10, 0))
dark.box((0, -6.2, 2.4), (1.3, .6, .8), .15)
glow = P("Body", "Glow")
for s in (-1, 1):
    glow.box((s * 1.75, -5.0, 3.35), (1.1, .5, .7), .15, (-35, 0, 0)).box((s * 1.8, 5.55, 3.4), (1.2, .4, .6), .12)
wh = P("Body", "White")
wh.side([(-3.7, 4.0), (-3.3, 4.0), (-2.1, 6.0), (-2.5, 6.1)], -2.3, 2.3, .1)
model("sled_steel", "Стальные сани", dict(Main="#2f7df6", Second="#dfe8f2", Accent="#ffb11f", Dark="#44506a", Glow="#5ff2ff", White="#c9f4ff"),
      [main, sec, acc, dark, glow, wh], points=dict(seat=(0, -.8, 3.6), basket=(0, 3.6, 2.9), hitch=(0, -6.4, 2.4)), budget=2500)

main = P("Body", "Main")
main.cone(8, 4.8, 5.2, (0, 5.2, 3.2), 8.0, (90, 0, 0), turn=22.5)
main.cone(8, 5.2, 3.4, (0, -2.8, 3.2), 2.2, (90, 0, 0), turn=22.5)
main.cutbox((0, -.6, 5.2), (3.7, 3.4, 3.2)).cutbox((0, 3.3, 5.2), (3.7, 3.0, 3.2))
acc = P("Body", "Accent")
acc.cone(8, 3.5, .9, (0, -4.9, 3.2), 2.0, (90, 0, 0), turn=22.5)
for s in (-1, 1):
    acc.side([(1.8, 3.0), (5.8, 1.6), (6.6, 2.2), (5.0, 4.0), (2.2, 4.4)], *((2.3, 2.8) if s > 0 else (-2.8, -2.3)), .12)
    acc.ext([(-2.6, 0), (.4, 0), (2.4, 2.0), (1.6, 2.3)], (s * 2.4, 3.6, 3.4), .45, (90, 0, 90), .1) if False else None
    acc.box((s * 3.15, 5.2, 4.5), (.5, 2.8, 3.0), .2, (-24, s * 24, 0))
acc.side([(2.8, 5.4), (5.2, 5.4), (6.8, 8.6), (5.4, 8.6)], -.35, .35, .12)
acc.box((0, .95, 5.8), (3.5, .6, 2.6), .25, (-8, 0, 0))
sec = P("Body", "Second")
sec.box((0, -.7, 3.8), (3.6, 3.0, .7), .2)
sec.cyl(8, 5.55, (0, 1.75, 3.2), .8, (90, 0, 0), .12, 22.5).cyl(8, 5.0, (0, 5.9, 3.2), .8, (90, 0, 0), .12, 22.5)
for s in (-1, 1):
    sec.cyl(8, 2.0, (s * 1.55, 4.8, 1.75), 3.4, (90, 0, 0), .2, 22.5)
sec.cutbox((0, .8, 6.6), (3.6, 1.8, 4.2)).cutbox((0, 3.3, 5.2), (3.7, 3.0, 3.2))
dark = P("Body", "Dark")
for s in (-1, 1):
    runner(dark, s * 2.95, .75, -4.6, 5.0, .5, 1.5)
    for y in (-2.6, 3.0):
        dark.box((s * 2.55, y, 1.25), (.6, 1.1, 2.0), .12, (0, s * 22, 0))
dark.cone(8, 2.4, 3.6, (0, 5.6, 3.2), 1.0, (-90, 0, 0), turn=22.5)
for s in (-1, 1):
    dark.cone(8, 1.1, 1.8, (s * 1.55, 4.7, 1.75), .8, (-90, 0, 0), turn=22.5)
dark.cyl(8, 1.5, (0, -6.5, 3.2), .6, (90, 0, 0), .15, 22.5)
glow = P("Body", "Glow")
glow.cyl(8, 2.9, (0, 6.45, 3.2), .3, (-90, 0, 0), 0, 22.5)
for s in (-1, 1):
    glow.cyl(6, 1.5, (s * 2.1, -2.0, 4.0), .55, (0, s * 90, 0), .12)
wh = P("Body", "White")
wh.side([(-3.1, 5.0), (-2.65, 5.1), (-1.9, 6.9), (-2.3, 6.9)], -1.7, 1.7, .1)
fl = P("Flame", "Glow")
fl.cone(7, 2.6, .1, (0, 6.7, 3.2), 3.6, (-90, 0, 0), turn=10)
for s in (-1, 1):
    fl.cone(6, 1.3, .1, (s * 1.55, 5.5, 1.75), 2.0, (-90, 0, 0))
model("sled_rocket", "Ракетные сани", dict(Main="#f4f7ff", Second="#8b4dff", Accent="#ff3d5a", Dark="#3e4663", Glow="#ffb52e", White="#9be8ff"),
      [main, acc, sec, dark, glow, wh, fl], pivots=dict(Flame=(0, 6.6, 3.0)),
      points=dict(seat=(0, -.8, 4.15), basket=(0, 3.3, 3.6), hitch=(0, -6.9, 3.2)), budget=2500)

# ---------- лагерь ----------
main = P("Body", "Main")
for s in (-1, 1):
    main.side([(-9, .3), (-8.5, 0), (8.6, 0), (9, .4), (9, 1.5), (8.3, 2.2), (-8, 2.2), (-9, 1.6)], *((3.6, 5.0) if s > 0 else (-5.0, -3.6)), .22)
    main.box((s * 4.2, -7.6, 6.0), (1.2, 1.5, 8.6), .25, (12, 0, s * -2))
main.box((0, -8.4, 10.6), (9.6, 1.3, 4.6), .4, (12, 0, 0))
sec = P("Body", "Second")
sec.box((0, 0, .8), (7.4, 17.2, 1.2), .15)
for s in (-1, 1):
    sec.box((s * 4.3, -4.6, 6.3), (.9, 5.2, .9), .2, (6, 0, 0)).box((s * 4.3, -2.3, 4.3), (.8, .8, 4.6), .15, (-14, 0, 0))
acc = P("Body", "Accent")
for s in (-1, 1):
    acc.box((s * 4.3, 0, 2.25), (.7, 15.0, .35), .1)
acc.box((0, -8.55, 13.3), (5.6, 1.1, 1.3), .3, (12, 0, 0)).cyl(6, 1.8, (-1.6, -7.35, 12.9), .5, (-90, 0, 0), .12).box((1.8, -7.5, 8.7), (2.4, .5, .9), .15, (12, 0, 0))
glow = P("Body", "Glow")
glow.box((0, -7.75, 10.75), (7.8, .35, 2.9), .1, (12, 0, 0))
for s in (-1, 1):
    glow.box((s * 5.0, .4, 1.15), (.25, 14.0, .45), .08)
belt = P("Belt", "Dark")
belt.side([(-8.2, 1.3), (-7.7, .8), (7.9, .8), (8.4, 1.3), (7.9, 1.85), (-7.7, 1.85)], -3.5, 3.5)
bs = P("Belt", "Second")
for i in range(8):
    y = -7 + i * 2
    bs.front([(-3.4, 1.8), (3.4, 1.8), (3.3, 1.98), (-3.3, 1.98)], y - .22, y + .22)
model("treadmill", "Дорожка", dict(Main="#ff8a1f", Second="#5b6b8c", Accent="#ffd630", Glow="#4de8ff", Dark="#36405a"),
      [main, sec, acc, glow, belt, bs], pivots=dict(Belt=(0, 0, 1.3)), points=dict(stand=(0, .6, 1.98), screen=(0, -7.5, 10.75)), budget=1200)

EGG = limb([(0, 0, 1.05), (0, 0, 1.75), (0, 0, 2.35)], [2.1, 1.75, 1.2])
EGG2 = limb([(0, 0, 1.05), (0, 0, 1.75), (0, 0, 2.35)], [2.22, 1.87, 1.32])
e1 = P("Body", "Main", 320).sculpt([EGG], 0, .06)
sp = [((.85, -.85, 1.5), 1.05), ((-.9, -.6, 2.1), .8), ((-.35, -1.05, .85), .8), ((1.0, .5, .9), .85), ((.3, .9, 2.0), 1.0),
      ((-1.05, .45, 1.2), 1.0), ((.55, -.45, 2.7), .7), ((-.2, 1.0, .75), .7)]
e2 = P("Body", "Accent", 300).sculpt([EGG2, "keep(group([" + ", ".join(ball(a, d) for a, d in sp) + "]))", "cut(" + limb([(0, 0, 1.05), (0, 0, 1.75), (0, 0, 2.35)], [1.9, 1.55, 1.0]) + ")"], 0, .05)
model("egg", "Яйцо", dict(Main="#fff1d6", Accent="#38c8ff"), [e1, e2])

main = P("Body", "Main", 420).sculpt([
    "group([" + limb([(2.6 * math.cos(math.radians(a)), 2.6 * math.sin(math.radians(a)), .8) for a in list(range(0, 360, 45)) + [0]], 1.9) + "])",
    rough((0, 0, 1), 9, .28, .9), floor()], .3, .12)
sec = P("Body", "Second")
for i in range(11):
    a = i * 33 + (i % 3) * 7
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    r = 2.7 + (i % 2) * .45
    sec.box((r * c, r * s, 1.0 + (i % 3) * .28), (2.5, .36, .36), 0, (0, (-1) ** i * 10, a + 90 + (i % 3 - 1) * 9))
acc = P("Body", "Accent", 120).sculpt([ball((0, 0, .75), (4.2, 4.2, 1.1)), rough((0, 0, 1), 5, .15, .8), floor(.2)], .2, .15)
model("nest", "Гнездо", dict(Main="#c98b45", Second="#8d5a2b", Accent="#ffe07a"), [main, sec, acc], points=dict(egg=(0, 0, 1.2)))

main = P("Body", "Main").box((0, 0, 1.5), (5.4, 3.6, 2.7), .2)
acc = P("Body", "Accent")
for s in (-1, 0, 1):
    acc.box((s * 2.35, 0, 1.55), (.75, 3.9, 2.9), .14)
acc.box((0, 0, 2.75), (5.75, 3.95, .45), .12).box((0, 0, .2), (5.75, 3.95, .4), .12)
lm = P("Lid", "Main").side([(-1.8, 3.0), (1.8, 3.0), (1.8, 3.7), (1.1, 4.7), (-1.1, 4.7), (-1.8, 3.7)], -2.7, 2.7, .15)
la = P("Lid", "Accent")
for s in (-1, 0, 1):
    la.side([(-1.98, 3.0), (1.98, 3.0), (1.98, 3.75), (1.2, 4.9), (-1.2, 4.9), (-1.98, 3.75)], s * 2.35 - .4, s * 2.35 + .4, .12)
lg = P("Lid", "Glow").box((0, -2.1, 3.05), (1.1, .5, 1.2), .2)
model("chest", "Сундук", dict(Main="#a8572a", Accent="#ffc62b", Glow="#6ff5ff"), [main, acc, lm, la, lg], pivots=dict(Lid=(0, 1.85, 3.0)), budget=900)

star = [(math.cos(math.radians(90 + 36 * i)) * (.95 if i % 2 == 0 else .45), math.sin(math.radians(90 + 36 * i)) * (.95 if i % 2 == 0 else .45)) for i in range(10)]
main = P("Body", "Main").cyl(12, 3.0, (0, .3, 1.55), .6, (90, 0, 0), .16)
sec = P("Body", "Accent").cyl(12, 2.3, (0, .36, 1.55), .72, (90, 0, 0), .05)
wh = P("Body", "White").front([(x, z + 1.55) for x, z in star], -.46, .46)
model("coin", "Монета", dict(Main="#ffb400", Accent="#ffd84a", White="#fff6b8"), [main, sec, wh], budget=300)

main = P("Body", "Main").cone(6, .1, 2.6, (0, 0, .1), 1.9).cone(6, 2.6, 1.5, (0, 0, 2.0), .8)
wh = P("Body", "White").cone(6, 1.3, .9, (0, 0, 2.72), .16)
model("gem", "Самоцвет", dict(Main="#28e0ff", White="#c8fbff"), [main, wh], budget=100)

dark = P("Body", "Dark").box((0, .6, .4), (2.4, 2.4, .8), .2).box((0, .6, 4.6), (.85, .85, 8.4), .15, (2, 0, 0)).box((0, -.6, 8.3), (.7, 3.4, .7), .15, (-6, 0, 0)).box((0, -.4, 7.3), (.45, 2.2, .45), .08, (42, 0, 0))
main = P("Body", "Main").cone(4, 2.2, .6, (0, -1.8, 7.0), .9, turn=45).box((0, -1.8, 4.75), (1.7, 1.7, .4), .1).box((0, -1.8, 7.9), (.4, .4, .7), .05)
for sx in (-1, 1):
    for sy in (-1, 1):
        main.box((sx * .68, -1.8 + sy * .68, 5.95), (.24, .24, 2.2), 0)
glow = P("Body", "Glow").cone(6, 1.2, .8, (0, -1.8, 4.95), 1.9)
wh = P("Body", "White", 60).sculpt([ball((0, .6, 8.95), (1.9, 1.9, .9)), ball((0, -.7, 8.8), (1.1, 2.2, .6)), rough((0, 0, 9), 5, .1, .7)], .4, .1)
model("lantern", "Фонарь", dict(Dark="#7b4a2b", Main="#47546e", Glow="#ffc93c", White="#ffffff"), [dark, main, glow, wh])

main = P("Body", "Main")
Y = 9
for i in range(6):
    z = 1.9 + i * 1.75
    o = (i % 2) * .35
    main.cyl(6, 1.95, (-13 - o, -Y, z), 26 + 2 * o, (0, 90, 0), 0, 30).cyl(6, 1.95, (-13 - o, Y, z), 26 + 2 * o, (0, 90, 0), 0, 30)
    for s in (-1, 1):
        main.cyl(6, 1.95, (s * 11.4, Y + 1.8, z + .85), 2 * Y + 3.6, (90, 0, 0), 0, 0)
main.front([(-11.5, 11), (11.5, 11), (0, 20.5)], -Y - .4, Y + .4)
sec = P("Body", "Second").box((0, 0, .6), (28, 23, 1.2), .3).box((0, -11.9, .4), (9, 3.4, .8), .2)
for s in (-1, 1):
    sec.box((s * 5.0, -13.2, 5.4), (1.1, 1.1, 9.6), .2, (0, s * 2, 0))
sec.box((0, -10.15, 4.9), (4.8, .7, 8.0), .2)
for x in (-8, 8):
    sec.box((x, -10.1, 6.6), (4.6, .7, 4.6), .2)
dark = P("Body", "Accent")
for s in (-1, 1):
    dark.front([(s * 15.6, 9.0), (s * 15.0, 7.9), (0, 20.6), (0, 22.0)] if s > 0 else [(0, 22.0), (0, 20.6), (-15.0, 7.9), (-15.6, 9.0)], -12.2, 12.2)
    dark.front([(s * 7.0, 9.0), (s * 6.7, 8.1), (0, 12.3), (0, 13.4)] if s > 0 else [(0, 13.4), (0, 12.3), (-6.7, 8.1), (-7.0, 9.0)], -14.6, -9.5)
dark.box((0, -10.5, 4.7), (3.6, .5, 7.0), .15)
wh = P("Body", "White", 420).sculpt([
    limb([(-14.6, 0, 10.3), (-7, 0, 16.4), (0, 0, 22.1)], [(3.4, 26.5, 2.3), (3.2, 26, 2.3), (4, 26, 2.6)]),
    limb([(14.6, 0, 10.3), (7, 0, 16.4), (0, 0, 22.1)], [(3.4, 26.5, 2.3), (3.2, 26, 2.3), (4, 26, 2.6)]),
    limb([(-6.6, -12.2, 9.7), (0, -12.2, 13.9), (6.6, -12.2, 9.7)], [(2, 6, 1.4), (2.4, 6, 1.8), (2, 6, 1.4)]),
    rough((0, 0, 16), 44, .5, 3)], .8, .3)
glow = P("Body", "Glow")
for x in (-8, 8):
    for dx in (-1, 1):
        for dz in (-1, 1):
            glow.box((x + dx * .98, -10.5, 6.6 + dz * .98), (1.65, .4, 1.65), 0)
glow.box((1.1, -10.85, 4.6), (.5, .4, .7), 0).front([(-1.5, 14.4), (1.5, 14.4), (1.5, 16.2), (0, 17.4), (-1.5, 16.2)], -9.8, -9.3)
ch = P("Body", "Dark").box((7.5, 4, 18.2), (3.6, 3.6, 9.0), .3).box((7.5, 4, 22.8), (4.6, 4.6, 1.3), .3)
model("cabin", "Домик", dict(Main="#c7793a", Second="#7d4a28", Accent="#e34b3a", Dark="#7c869c", Glow="#ffd95e", White="#ffffff"), [main, sec, dark, wh, glow, ch],
      points=dict(door=(0, -14, 0)), budget=1800)

sec = P("Body", "Second")
for i in range(8):
    a = i * 45 + 10
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    sec.box((2.9 * c, 2.9 * s, .55), (1.5 + .3 * (i % 2), 1.2, 1.2 + .25 * (i % 3)), .32, (8 * (i % 3 - 1), 10, a + 60))
main = P("Body", "Main")
for i in range(5):
    a = i * 72
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    main.cyl(6, .8, (2.0 * c, 2.0 * s, .3), 3.4, (0, -48, a), 0)
fl = P("Flame", "Glow")
for x, y, d, h, l in [(0, 0, 2.2, 4.2, .3), (.8, .4, 1.4, 2.7, .5), (-.75, .35, 1.3, 2.4, -.4), (.1, -.85, 1.4, 2.6, .1)]:
    fl.cone(5, d * .7, d, (x, y, .7), h * .28, turn=x * 40).cone(5, d, .1, (x, y, .7 + h * .28), h * .72, lean=(l, 0), turn=x * 40)
model("campfire", "Костёр", dict(Main="#8a4f28", Second="#8f9bb0", Glow="#ff9a1f"), [sec, main, fl], pivots=dict(Flame=(0, 0, .7)))

sec = P("Body", "Second").box((0, .3, 4.3), (.95, .95, 8.6), .18, (0, 2, 0)).box((0, .3, .35), (2.6, 2.2, .8), .3)
main = P("Body", "Main")
for z, d, t in ((6.9, 1, 3), (4.7, -1, -4)):
    q = [(-2.6 * d, -.8), (1.9 * d, -.8), (3.3 * d, 0), (1.9 * d, .8), (-2.6 * d, .8)]
    main.ext(q if d > 0 else q[::-1], (0, 0, z), .55, (90, t, 0), .13)
acc = P("Body", "Accent")
for z, d, t in ((6.9, 1, 3), (4.7, -1, -4)):
    q = [(-1.6 * d, -.22), (.8 * d, -.22), (.8 * d, -.5), (1.7 * d, 0), (.8 * d, .5), (.8 * d, .22), (-1.6 * d, .22)]
    acc.ext(q if d > 0 else q[::-1], (0, -.5, z), .15, (90, t, 0))
wh = P("Body", "White", 90).sculpt([ball((.15, .3, 8.75), (1.8, 1.8, 1.0)), ball((0, -.2, 7.85), (4.2, .9, .45)), ball((0, .3, .55), (3.2, 2.8, .9)), rough((0, 0, 5), 14, .1, .7), floor()], .1, .1)
model("signpost", "Указатель", dict(Main="#e59a4e", Second="#7d4a28", Accent="#fff3d6", White="#ffffff"), [sec, main, acc, wh])

main = P("Body", "Main")
for s in (-1, 1):
    main.box((s * 40, 0, 4), (12, 12, 8), 1.0).box((s * 39.6, 0, 14.1), (9, 9, 11), .8, (0, s * -2, 0)).box((s * 39.2, 0, 25.6), (8, 8, 9.8), .8, (0, s * 2, 0))
main.front([(-43, 31), (43, 31), (40, 38), (20, 41), (-20, 41), (-40, 38)], -4, 4, .9)
sec = P("Body", "Second")
for s in (-1, 1):
    sec.box((s * 40, 0, 8.4), (13.4, 13.4, 2.2), .6).box((s * 39.3, 0, 20.5), (10.2, 10.2, 2.0), .5).box((s * 39, 0, 31.4), (10.4, 10.4, 2.6), .6)
    sec.cone(4, 11, 1, (s * 39, 0, 40), 9, turn=45).box((s * 39, 0, 39.5), (9.6, 9.6, 2.4), .5)
sec.box((0, 0, 37), (22, 10, 11), 1.2).cone(4, 0.8, 6, (0, 0, 28.5), 3.2, turn=45)
glow = P("Body", "Glow")
for s in (-1, 1):
    glow.box((s * 39.6, -4.75, 14.3), (2.2, .8, 8), .3).box((s * 39.2, -4.2, 26), (2.2, .8, 6), .3).box((s * 39.6, 4.75, 14.3), (2.2, .8, 8), .3)
    glow.box((s * 24, -4.1, 35.3), (15, .8, 1.6), .25, (0, 0, 0))
q = [(-6, 0), (0, -4), (6, 0), (0, 4)]
glow.front([(-7, 37), (0, 33), (7, 37), (0, 41)], -5.7, 5.7, .4)
acc = P("Body", "Accent")
for s in (-1, 1):
    acc.front([(s * 17 - 3.4, 34), (s * 17 - 3.4, 24), (s * 17, 21.5), (s * 17 + 3.4, 24), (s * 17 + 3.4, 34)], -4.9, -4.2, .15)
    acc.front([(s * 29 - 3, 33.5), (s * 29 - 3, 26), (s * 29, 24), (s * 29 + 3, 26), (s * 29 + 3, 33.5)], -4.9, -4.2, .15)
model("gate_arch", "Арка ворот", dict(Main="#6fa8dc", Second="#e8f3ff", Glow="#5ff2ff", Accent="#ff5a4a"), [main, sec, glow, acc], budget=1500)

# ---------- препятствия ----------
main = P("Body", "Main", 420).sculpt([ball((0, 0, 4.2), 9.4), ball((2.6, 1.0, 2.2), 5.6), ball((-3.0, -.8, 1.9), 5.0), rough((0, 0, 4), 15, .5, 2.2), floor()], 1.2, .25)
sec = P("Body", "Second", 240).sculpt([ball((-1.8, -3.3, 5.6), 3.0), ball((2.6, -2.8, 3.6), 2.6), ball((.6, -2.2, 7.7), 2.4), ball((-3.6, -2.4, 2.4), 2.4), ball((3.2, 2.6, 5.4), 2.8), rough((0, 0, 4), 15, .35, 1)], 0, .16)
model("snowball_rock", "Снежный ком", dict(Main="#eef7ff", Second="#5f7fa8"), [main, sec])

main = P("Body", "Main").cone(8, 4.2, 3.6, (-5.6, 0, 2.1), 11.2, (0, 90, 0), turn=22.5, jit=[1, .94, 1.04, .97])
main.cone(6, 1.5, 1.1, (-2.2, 0, 3.3), 2.6, (-20, -24, 0)).cone(6, 1.4, 1.0, (2.4, -.6, 2.6), 2.8, (48, 20, 0))
sec = P("Body", "Second")
for x, d, r in ((-5.6, 3.5, -90), (5.6, 3.0, 90)):
    sec.cyl(8, d, (x - (.05 if r > 0 else -.05), 0, 2.1), .3, (0, r, 0), 0, 22.5)
acc = P("Body", "Accent")
for x, d, r in ((-5.6, 1.7, -90), (5.6, 1.4, 90)):
    acc.cyl(6, d, (x, 0, 2.1), .38, (0, r, 0))
wh = P("Body", "White", 170).sculpt([limb([(-4.6, 0, 3.9), (-1.6, .2, 4.0), (1.2, -.1, 3.8), (4.6, .1, 3.7)], [(2.5, 3.0, 1.0), (3, 3.3, 1.5), (3, 2.8, 1.1), (2.4, 2.8, 1.0)]), rough((0, 0, 4), 14, .2, 1)], .4, .14)
model("log", "Бревно", dict(Main="#9a5a2c", Second="#f0b878", Accent="#c98545", White="#ffffff"), [main, sec, acc, wh])

SP = [(0, 0, 3.4, 10.5, .5, 0), (2.7, -.5, 2.6, 7.2, 1.3, -.3), (-2.8, .2, 2.7, 8.0, -1.4, .2), (1.2, 2.2, 2.2, 5.2, .7, 1.0), (-1.2, -2.2, 2.2, 5.4, -.4, -1.2), (4.7, .6, 1.8, 4.2, 1.6, .3), (-4.8, -.7, 1.8, 4.6, -1.5, -.4)]
main = P("Body", "Main")
wh = P("Body", "White")
for i, (x, y, d, h, lx, ly) in enumerate(SP):
    k = .62
    main.cone(5, d, d * .55, (x, y, 0), h * k, lean=(lx * k, ly * k), turn=i * 31)
    wh.cone(5, d * .56, .1, (x + lx * k, y + ly * k, h * k), h * (1 - k), lean=(lx * (1 - k), ly * (1 - k)), turn=i * 31)
sec = P("Body", "Second", 160).sculpt([ball((0, 0, .3), (12, 7, 2.2)), rough((0, 0, .5), 14, .3, 1.5), floor()], .4, .2)
model("ice_spikes", "Ледяные шипы", dict(Main="#4cc7ff", White="#d8f8ff", Second="#ffffff"), [main, wh, sec])


def cactus_arm(p, x, z0, up, d):
    s = 1 if x > 0 else -1
    p.cyl(8, d, (0, 0, z0), abs(x), (0, 90 * s, 0), .2, 22.5).cyl(8, d * 1.05, (x, 0, z0 - d * .5), up, (0, 0, 0), .45, 22.5)


main = P("Body", "Main").cyl(8, 3.5, (0, 0, 0), 11, (0, 0, 0), .8, 22.5)
cactus_arm(main, 3.6, 4.4, 5.0, 2.1)
cactus_arm(main, -3.5, 6.2, 3.8, 1.9)
sec = P("Body", "Second")
for a in range(8):
    c, s = math.cos(math.radians(a * 45)), math.sin(math.radians(a * 45))
    sec.box((1.78 * c, 1.78 * s, 5.2), (.3, .45, 9.2), 0, (0, 0, a * 45))
acc = P("Body", "Accent")
for x, y, z, d in ((0, 0, 11.0, 2.4), (3.6, 0, 8.3, 1.6), (-3.5, 0, 9.0, 1.5)):
    acc.cone(6, d * .5, d, (x, y, z - .1), .7).cone(6, d * .55, .2, (x, y, z + .55), .4)
model("cactus", "Кактус", dict(Main="#2fb457", Second="#7be07c", Accent="#ff5fa8"), [main, sec, acc])

main = P("Body", "Main", 420).sculpt([limb([(0, 0, 2.8), (0, 0, 5.6)], [9.6, 6.0]), rough((0, 0, 4), 14, .12, 1), floor()], .5, .2)
sg = []
for i in range(20):
    z = 1.5 + 6.6 * i / 19
    r = 4.8 if z < 2.8 else 4.95 * math.sqrt(1 - ((z - 2.8) / 6.0) ** 2)
    a = i * 137.5
    sg.append((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z, a))
wh = P("Body", "White")
for i, (x, y, z, a) in enumerate(sg):
    wh.box((x, y, z), (.75, .75, .75), 0, (i * 40, 25, a))
sec = P("Body", "Second").cyl(10, 10.6, (0, 0, 0), .9, (0, 0, 0), .25)
model("gumdrop", "Мармеладина", dict(Main="#ff4f9a", White="#ffffff", Second="#ffc0dd"), [main, wh, sec])

LV = [((0, 0, 3.4), (10, 8.4, 9.2)), ((2.8, 1, 5.6), (5, 5, 5)), ((-3.4, .4, 2.2), (5.6, 5.6, 5.6))]
CR = [[(-4.6, -3.6, 1.6), (-2.2, -4.6, 3.4), (.2, -4.8, 3.0), (2.0, -4.4, 4.6), (4.4, -3.2, 4.4)], [(-2.2, -4.6, 3.4), (-2.4, -3.8, 6.0), (-.6, -2.4, 8.2), (1.2, 0, 8.6)],
      [(2.0, -4.4, 4.6), (1.4, -3.6, 6.6), (3.6, -1.6, 7.6)], [(.2, -4.8, 3.0), (.8, -4.4, .8)], [(-4.4, 3.4, 2.2), (-1.6, 4.4, 4.2), (1.4, 4.4, 3.4), (4.4, 3.2, 4.6)], [(-1.6, 4.4, 4.2), (-.8, 2.6, 7.4)]]
main = P("Body", "Main", 640).sculpt([ball(a, d) for a, d in LV] + [rough((0, 0, 4), 16, .5, 2.4), "cut([" + ", ".join(limb(q, 1.9) for q in CR) + "], on_surface: 0, blend: 1)", floor()], .7, .2)
glow = P("Body", "Glow", 160).sculpt([ball(a, tuple(v - .55 for v in d)) for a, d in LV] + [floor(.05)], .7, .25)
model("lava_rock", "Лавовый камень", dict(Main="#4a3f52", Glow="#ff6a1a"), [main, glow])


def crystal(p, x, y, d, h, lx, ly, t, tip=.3):
    k = 1 - tip
    p.cone(6, d * .72, d, (x, y, 0), h * .3, lean=(lx * .3, ly * .3), turn=t)
    p.cone(6, d, d * .82, (x + lx * .3, y + ly * .3, h * .3), h * (k - .3), lean=(lx * (k - .3), ly * (k - .3)), turn=t)
    p.cone(6, d * .82, .1, (x + lx * k, y + ly * k, h * k), h * tip, lean=(lx * tip, ly * tip), turn=t)


main = P("Body", "Main")
crystal(main, 0, 0, 3.6, 11, .5, .2, 10)
crystal(main, -2.7, -.6, 2.5, 7.2, -2.2, -.4, 35)
glow = P("Body", "Glow")
crystal(glow, 2.6, -.4, 2.6, 8.0, 2.1, -.3, 0)
crystal(glow, .3, -2.5, 2.0, 4.8, .2, -1.6, 20)
crystal(glow, -4.4, .8, 1.6, 3.8, -1.7, .4, 0)
sec = P("Body", "Second", 170).sculpt([ball((0, 0, .4), (10.5, 7, 2.6)), rough((0, 0, .5), 14, .45, 1.5), floor()], .4, .2)
model("crystal", "Кристалл", dict(Main="#a04dff", Glow="#ff7bf2", Second="#574a86"), [main, glow, sec])

main = P("Body", "Main").box((0, 0, 5.6), (3.8, 3.8, 5.0), .6).cone(8, 3.4, 2.0, (0, 0, 8.0), 1.2, turn=22.5)
main = main
sec = P("Body", "Second")
for s in (-1, 1):
    sec.box((s * 4.6, 0, 5.8), (4.6, .45, 4.4), .1, (18, 0, 0))
acc = P("Body", "Accent").box((0, 0, 5.6), (4.1, 4.1, 1.1), .25)
for s in (-1, 1):
    acc.box((s * 2.3, 0, 5.8), (1.4, .7, .7), .1)
dark = P("Body", "Dark").cone(8, 1.0, 2.4, (0, 0, 3.2), -.0 or .1, turn=22.5) if False else P("Body", "Dark")
dark.cone(8, 2.6, 1.4, (0, 0, 2.2), 1.2, turn=22.5)
for s in (-1, 1):
    dark.box((s * 4.6, 0, 5.8), (.35, .6, 4.5), 0, (18, 0, 0)).box((s * 4.6, 0, 5.8), (4.7, .6, .35), 0, (18, 0, 0)).box((s * 1.6, 0, 1.1), (.5, .5, 3.0), .08, (0, s * -28, 0))
dark.box((0, 0, 1.1), (.5, .5, 3.4), .08, (30, 0, 0)).box((0, .3, 10.0), (.35, .35, 2.4), 0)
wh = P("Body", "White").cone(10, 1.2, 4.2, (0, -2.0, 7.6), 1.2, (62, 0, 0)).box((0, -2.1, 7.6), (.8, 1.4, .8), 0)
glow = P("Body", "Glow").box((0, .3, 11.4), (.95, .95, .95), .2).box((0, -1.95, 4.2), (1.9, .3, .6), .08).cone(8, 1.0, .5, (0, -3.3, 8.35), .5, (62, 0, 0))
model("satellite", "Спутник", dict(Main="#dfe6f3", Second="#2f6bff", Accent="#ffb52e", Dark="#59637d", White="#ffffff", Glow="#ff4b5c"), [main, sec, acc, dark, wh, glow])


# ---------- декорации ----------
def tiers(p, rows, n=7):
    for i, (z, d, h, lx, ly) in enumerate(rows):
        j = [1, .93, 1.06, .97, 1.03, .92, 1.05]
        p.cone(n, d * .8, d, (lx, ly, z - h * .16), h * .16, turn=i * 23, jit=j)
        p.cone(n, d, d * .12, (lx, ly, z), h, lean=(.2 * (-1) ** i, 0), turn=i * 23, jit=j)


ROWS = [(3.4, 10.5, 6.4, 0, 0), (7.4, 8.4, 6.0, .3, 0), (11.4, 6.2, 5.4, -.1, .2), (15.0, 4.2, 5.4, .2, 0)]
trunk = P("Body", "Dark").cone(6, 2.6, 1.6, (0, 0, 0), 5)
main = P("Body", "Main")
tiers(main, ROWS)
model("pine", "Ель", dict(Main="#2fae5a", Dark="#8a5630"), [trunk, main], budget=400)
trunk = P("Body", "Dark").cone(6, 2.6, 1.6, (0, 0, 0), 5)
main = P("Body", "Main")
tiers(main, ROWS)
snow = P("Body", "White")
for i, (z, d, h, lx, ly) in enumerate(ROWS):
    k = .4
    j = [1, .88, 1.12, .94, 1.1, .86, 1.08]
    snow.cone(7, d * (1 - .88 * k) * 1.07, d * .16, (lx + .2 * (-1) ** i * k, ly, z + h * k), h * (1 - k) + .15, turn=i * 23, jit=j)
snow.cone(9, 6.6, 3.6, (0, 0, 0), .7)
model("pine_snow", "Ель в снегу", dict(Main="#1f8f86", White="#f4fbff", Dark="#8a5630"), [trunk, main, snow], budget=500)

main = P("Body", "Main", 260).sculpt([ball((0, 0, 2.2), (8, 6.4, 6.4)), ball((3.2, -.8, 1.2), 4.0), ball((-2.6, 1.2, 3.4), 4.0), rough((0, 0, 3), 14, .8, 2.2), floor()], .5, .25)
sec = P("Body", "Second", 120).sculpt([ball((-1.0, .4, 5.3), (6.6, 5.4, 2.2)), ball((1.6, -.6, 4.7), (4.4, 4.2, 1.9)), rough((0, 0, 5), 14, .25, 1.5)], .5, .18)
model("rock", "Камень", dict(Main="#8292ad", Second="#c3d0e2"), [main, sec], budget=400)

main = P("Body", "Main").box((0, 0, 2.9), (7, 6.4, 5.8), .7, (0, 0, 8)).box((1.2, .4, 7.4), (4.8, 4.6, 4.0), .6, (4, -4, 32)).box((-4.3, -1.6, 1.4), (3.2, 3.2, 2.8), .45, (0, 0, -20))
wh = P("Body", "White", 150).sculpt([ball((1.1, .4, 9.6), (5.4, 5.2, 1.5)), ball((-1.6, -1.2, 5.95), (4.6, 4.6, 1.2)), ball((-4.3, -1.6, 2.9), (3.6, 3.6, 1.1)), rough((0, 0, 5), 16, .2, 1.4)], .2, .16)
model("ice_block", "Ледяные глыбы", dict(Main="#62cdfb", White="#ffffff"), [main, wh], budget=450)

tr = P("Body", "Dark")
px = [(0, 0), (.5, 3.4), (1.3, 6.8), (2.5, 10.2), (4.0, 13.4)]
for i in range(4):
    (x0, z0), (x1, z1) = px[i], px[i + 1]
    tr.cone(7, 2.0 - i * .22, 2.5 - i * .22, (x0, 0, z0), z1 - z0 + .1, lean=(x1 - x0, 0), turn=i * 20)
main = P("Body", "Main")
for i in range(7):
    a = i * 360 / 7 + 8
    r0, up = (0, -a), None
    L = 6.6 + (i % 2) * .8
    # лист: два гранёных ската, согнутых вниз
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    y1, y2 = L * .45, L
    main.ext([(0, -.5), (y1, -1.35), (y1, 1.35), (0, .5)], (4.0, 0, 13.6), .4, (0, -16, a), 0)
    k = math.cos(math.radians(16)) * y1 - .15
    main.ext([(0, -1.35), (L * .38, -.95), (L * .62, 0), (L * .38, .95), (0, 1.35)], (4.0 + k * c, k * s, 13.6 + math.sin(math.radians(16)) * y1), .4, (0, 34, a), 0)
acc = P("Body", "Accent")
for i in range(3):
    a = i * 120 + 40
    acc.cone(6, 1.0, 1.5, (4.0 + math.cos(math.radians(a)) * 1.2, math.sin(math.radians(a)) * 1.2, 12.0), .8).cone(6, 1.5, .8, (4.0 + math.cos(math.radians(a)) * 1.2, math.sin(math.radians(a)) * 1.2, 12.8), .7)
model("palm", "Пальма", dict(Main="#38c45c", Dark="#c58a4a", Accent="#8a4f28"), [tr, main, acc], budget=700)

wh = P("Body", "White").cyl(8, 1.1, (0, 0, 0), 10, (0, 1.5, 0), .1, 22.5)
main = P("Body", "Main").cyl(14, 9.6, (.2, .95, 13.4), 1.9, (90, 0, 0), .5)


def spiral(turns, r0, r1, w, n):
    a, b = [], []
    for i in range(n + 1):
        t = i / n
        an, r = 2 * math.pi * turns * t, r0 + (r1 - r0) * t
        a.append((math.cos(an) * (r + w / 2), math.sin(an) * (r + w / 2)))
        b.append((math.cos(an) * max(r - w / 2, 0.02), math.sin(an) * max(r - w / 2, 0.02)))
    return a + b[::-1]


sec = P("Body", "Second")
sec.front([(x + .2, z + 13.4) for x, z in spiral(2.1, .5, 3.9, .85, 26)], -1.12, 1.12)
acc = P("Body", "Accent").box((0, -.9, 8.4), (.9, .5, .9), .15)
for s in (-1, 1):
    acc.front([(s * .2, 8.4), (s * 2.0, 9.5), (s * 2.2, 7.4)] if s < 0 else [(s * .2, 8.4), (s * 2.2, 7.4), (s * 2.0, 9.5)], -1.05, -.65, .08)
model("lollipop", "Леденец", dict(White="#ffffff", Main="#ff5fb0", Second="#fff0fa", Accent="#5fd7ff"), [wh, main, sec, acc], budget=700)

path = [(0, 0), (0, 7.5)] + [(2.6 - 2.6 * math.cos(math.radians(a)), 7.5 + 2.6 * math.sin(math.radians(a)) * 1.15) for a in range(30, 181, 30)] + [(5.2, 6.2)]
segs = []
ln = 0
for (x0, z0), (x1, z1) in zip(path, path[1:]):
    d = math.hypot(x1 - x0, z1 - z0)
    n = max(1, round(d / 1.35))
    for i in range(n):
        segs.append((x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * i / n, x0 + (x1 - x0) * (i + 1) / n, z0 + (z1 - z0) * (i + 1) / n))
main, wh = P("Body", "Main"), P("Body", "White")
for i, (x0, z0, x1, z1) in enumerate(segs):
    p = main if i % 2 == 0 else wh
    d = math.hypot(x1 - x0, z1 - z0)
    ang = math.degrees(math.atan2(x1 - x0, z1 - z0))
    w = 2.0 if p is main else 1.9
    e = .06 if p is main else .22
    ux, uz = (x1 - x0) / d, (z1 - z0) / d
    p.cyl(8, w, (x0 - 2.6 - ux * e, 0, z0 - uz * e if i else 0), d + 2 * e if i else d + e, (0, ang, 0), 0, 22.5)
model("candy_cane", "Карамельная трость", dict(Main="#ff3b4e", White="#ffffff"), [main, wh], budget=600)

sec = P("Body", "Second").cone(8, 3.4, 2.2, (0, 0, 0), 5.6, lean=(.3, 0), turn=22.5)
sec.cone(7, 1.9, 1.3, (3.6, -1.2, 0), 2.8, lean=(.2, 0))
main = P("Body", "Main", 260).sculpt([ball((.3, 0, 5.4), (10, 10, 7.4)), "cut(" + ball((.3, 0, 3.2), (11, 11, 4.6)) + ")", "group([" + ball((3.8, -1.2, 2.6), (4.6, 4.6, 3.6)) + ", cut(" + ball((3.8, -1.2, 1.5), (5.4, 5.4, 2.4)) + ")])"], .3, .16)
wh = P("Body", "White", 260).sculpt(["group([" + ball((.3, 0, 5.4), (10.35, 10.35, 7.75)) + ", " + ball((3.8, -1.2, 2.6), (4.85, 4.85, 3.85)) + "])", "keep(group([" + ", ".join(ball(a, d) for a, d in [((-1.6, -3.4, 7.6), 2.6), ((2.6, -2.4, 8.4), 2.0), ((.4, .6, 9.3), 2.6), ((-3.8, .8, 7.4), 2.4), ((3.8, 2.2, 7.4), 2.6), ((-.6, 4.2, 7.0), 2.4), ((3.2, -3.2, 3.6), 1.2), ((4.9, -1.6, 4.0), 1.1)]) + "]))", "cut(" + ball((.3, 0, 5.4), (9.5, 9.5, 6.9)) + ")"], 0, .1)
model("mushroom", "Гриб", dict(Main="#ff4a3d", Second="#ffe9cf", White="#ffffff"), [sec, main, wh], budget=700)

main = P("Body", "Main", 420).sculpt([limb([(0, 0, 0), (0, 0, 7), (.3, 0, 13)], [(20, 18, 8), (12, 11, 8), (7.4, 7, 4)]), ball((6, -4, 1.5), 7), ball((-6.5, 3, 1), 7), rough((0, 0, 6), 30, 1.0, 3.4), "cut(" + ball((.3, 0, 15.6), (5.2, 5.2, 5.0)) + ")", floor()], 1.5, .35)
glow = P("Body", "Glow", 260).sculpt([ball((.3, 0, 14.0), (5.6, 5.6, 1.6)), limb([(.2, -2.6, 14.6), (.3, -4.2, 12.2), (-.6, -5.3, 8.6), (.8, -7.4, 4.6), (.2, -9.4, .8)], [1.5, 1.9, 1.7, 2.0, 2.6]), limb([(2.4, 1.2, 14.6), (4.2, 1.6, 12.0), (5.6, 2.0, 8.0)], [1.2, 1.5, 1.2]), floor()], .6, .2)
model("volcano_rock", "Вулкан", dict(Main="#5a4650", Glow="#ff7a1c"), [main, glow])

main = P("Body", "Main")
for i, (x, y, d, h, lx, ly) in enumerate([(0, 0, 5.4, 18, 1.6, .4), (3.4, -.6, 3.6, 11, 2.0, -.6), (-3.4, .4, 3.8, 12.5, -1.6, .4), (.6, -3.0, 2.8, 7, .4, -1.4)]):
    main.cone(5, d, d * .6, (x, y, 0), h * .66, lean=(lx * .66, ly * .66), turn=i * 40, jit=[1, .85, 1.1])
    main.cone(5, d * .6, .3, (x + lx * .66, y + ly * .66, h * .66), h * .34, lean=(lx * .34 + .5, ly * .34), turn=i * 40, jit=[1, .85, 1.1])
glow = P("Body", "Glow")
for x, y, z, h, r in ((-.4, -2.55, 5.5, 6, 6), (4.0, -2.2, 3.5, 4, 12), (-3.9, -1.45, 4.2, 4.6, -9)):
    glow.ext([(-.42, 0), (0, -h / 2), (.42, 0), (0, h / 2)], (x, y + .3, z), .7, (90, r, 0))
model("obsidian_spire", "Обсидиановый шпиль", dict(Main="#3b3357", Glow="#ff5a2a"), [main, glow], budget=400)

main = P("Body", "Main")
for a in ((0, 0, 3.4, 13, .6, .4, 5), (3.0, .6, 2.4, 9, 2.4, .3, 30), (-3.0, -.2, 2.6, 8, -2.6, -.2, 12)):
    crystal(main, *a)
glow = P("Body", "Glow")
for a in ((1.4, -2.6, 1.9, 5.6, .8, -2.0, 0), (-1.6, 2.4, 2.0, 6.4, -.8, 2.0, 25), (4.8, -1.4, 1.4, 3.8, 1.6, -.8, 10), (-4.8, -1.6, 1.5, 3.6, -1.8, -1.0, 40)):
    crystal(glow, *a)
model("crystal_cluster", "Друза", dict(Main="#38b6ff", Glow="#8dfff2"), [main, glow], budget=500)

main = P("Body", "Main", 320).sculpt([ball((0, 0, 10), 12), rough((0, 0, 10), 14, .15, 2)], 0, .25)
def band(z, d):
    rr = math.sqrt(36 - (z - 10) ** 2)
    return limb([(rr * math.cos(math.radians(a)), rr * math.sin(math.radians(a)), z + (.5 if a % 90 else -.1)) for a in list(range(0, 360, 45)) + [0]], d)


sec = P("Body", "Second", 420).sculpt([band(12.6, 1.7), band(7.6, 1.3), band(14.7, .9), "keep(" + ball((0, 0, 10), 12.5) + ")"], 0, .15)
gl = P("Body", "Glow")
ring = ngon(18, 21)
gl.ext(ring, (0, 0, 10), .5, (22, 14, 0)).cutpoly(ngon(18, 15.5), (0, 0, 10), 0, (22, 14, 0)) if False else None
gl.raw("frame rp = place(origin: [0, 0, 98], z: %s, x: %s)" % ("[0.2243, -0.3746, 0.8996]", "[0.9703, 0, -0.2419]"))
gl.raw("sketch rs on rp { o = polygon(%s) - polygon(%s) }" % ("[" + ", ".join(f"[{f(a)}, {f(b)}]" for a, b in ngon(18, 21)) + "]", "[" + ", ".join(f"[{f(a)}, {f(b)}]" for a, b in ngon(18, 15)) + "]"))
gl.raw("re = extrude(rs, 5)")
model("planet_ring", "Планета", dict(Main="#ff9d4d", Second="#ffd08a", Glow="#9b7bff"), [main, sec, gl], budget=900)

main = P("Body", "Main", 300).sculpt([ball((0, 0, 2.0), (6.5, 5.6, 5.4)), ball((2.8, -.6, 1.4), 4.0), ball((-2.8, .4, 1.6), 4.2), ball((.6, -1.8, 1.4), 3.8), rough((0, 0, 2), 12, .4, 1.3), floor()], .4, .18)
acc = P("Body", "Accent")
for i, (x, y, z) in enumerate([(-1.0, -2.5, 3.0), (1.2, -3.3, 2.2), (2.6, -2.2, 3.0), (-3.2, -1.6, 2.4), (.2, -.6, 4.7), (-1.8, 1.4, 4.2), (2.6, 1.4, 3.0)]):
    acc.box((x, y, z), (.8, .8, .8), .15, (i * 25, 30, i * 40))
model("bush", "Куст", dict(Main="#3cc65a", Accent="#ff4f7d"), [main, acc], budget=450)
