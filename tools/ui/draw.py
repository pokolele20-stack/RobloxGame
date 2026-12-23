"""Материалы интерфейса: доски с неровно спиленными углами, как у указателя в лагере.
python3 tools/ui/draw.py -> out/ui/*.png. Белые картинки красит ImageColor3, лист окна цветной.
Всё рисуется вчетверо крупнее и уменьшается вдвое: в игре SliceScale 0.5."""
import pathlib, random
from PIL import Image, ImageDraw
OUT = pathlib.Path('out/ui'); OUT.mkdir(parents=True, exist_ok=True)
S = 4  # пикселей черновика на точку экрана


def save(im, name, k=2):
    im.resize((im.width // k, im.height // k), Image.LANCZOS).save(OUT / f'{name}.png'); print(name, im.width // k, im.height // k)


def g(v):
    return (int(255 * v),) * 3 + (255,)


def cut(w, h, c, y0=0):
    """Прямоугольник со спилами c = (лв, пв, пн, лн), у каждого угла свои катеты."""
    a, b, d, e = c
    return [(a[0], y0), (w - b[0], y0), (w, y0 + b[1]), (w, h - d[1]), (w - d[0], h), (e[0], h), (0, h - e[1]), (0, y0 + a[1])]


def board(name, w, h, c, lip, shade=True):
    im = Image.new('RGBA', (w * S, h * S)); d = ImageDraw.Draw(im); q = lambda p: [(x * S, y * S) for x, y in p]
    if lip:
        d.polygon(q(cut(w, h, c, lip)), fill=g(.66))
    d.polygon(q(cut(w, h - lip, c)), fill=g(.93 if shade else 1))
    if shade:  # верхняя грань светлее, правая кромка темнее: свет слева сверху, как в мире
        a, b, _, _ = c
        d.polygon(q([(a[0], 0), (w - b[0], 0), (w - b[0] - 3, 3), (a[0] + 1, 3)]), fill=g(1))
        d.polygon(q([(a[0], 0), (a[0] + 1, 3), (3, a[1] + 1), (0, a[1])]), fill=g(1))
    save(im, name)


board('plank', 120, 100, ((13, 9), (20, 13), (10, 14), (17, 8)), 6)
board('station', 240, 68, ((13, 9), (20, 13), (10, 14), (17, 8)), 6)  # над кругами в лагере: целиком, без нарезки
board('chip', 60, 48, ((6, 4), (9, 6), (5, 7), (8, 4)), 4)
board('card', 120, 100, ((9, 7), (16, 10), (8, 11), (12, 6)), 0, False)
board('slot', 40, 32, ((4, 3), (6, 4), (3, 5), (5, 3)), 0, False)

# Стрелка указателя: высота всегда 58, тянется только в ширину.
w, h, l = 160, 58, 6
im = Image.new('RGBA', (w * S, h * S)); d = ImageDraw.Draw(im)
arrow = lambda y: [((x) * S, (y + v) * S) for x, v in [(7, 0), (w - 26, 0), (w, 24), (w - 22, h - l), (3, h - l), (9, 36), (0, 22)]]
d.polygon(arrow(l), fill=g(.62)); d.polygon(arrow(0), fill=g(.93)); d.polygon([(7 * S, 0), ((w - 26) * S, 0), ((w - 28) * S, 3 * S), (6 * S, 3 * S)], fill=g(1)); save(im, 'arrow')

# Восьмиугольник для кнопок заезда, как плита ускорения на трассе.
n = 150
def octo(p, y=0, k=0):
    c = 40; a, b = k, n - k - p
    return [(x * S, (v + y) * S) for x, v in [(a + c, a), (n - k - c + 6, a), (n - k, a + c - 3), (n - k, b - c + 6), (n - k - c, b), (a + c - 5, b), (a, b - c), (a, a + c + 2)]]
im = Image.new('RGBA', (n * S, n * S)); d = ImageDraw.Draw(im)
d.polygon(octo(9, 9), fill=g(.62)); d.polygon(octo(9), fill=g(.93)); d.polygon(octo(9, 0, 9), fill=g(1)); save(im, 'octo')

# Вспышка за зверем: рваная гранёная звезда вместо лучей.
import math
rnd = random.Random(5); N = 9; R = 256
im = Image.new('RGBA', (R * 4, R * 4)); d = ImageDraw.Draw(im); mid = (R * 2, R * 2)
for i in range(N):
    a, b, c = [2 * math.pi * (i + t) / N for t in (0, .5, 1)]
    far, near = 2 * R * rnd.uniform(.84, .99), 2 * R * .66
    p = lambda an, r: (mid[0] + math.cos(an) * r, mid[1] + math.sin(an) * r)
    d.polygon([mid, p(a, near), p(b, far)], fill=g(1)); d.polygon([mid, p(b, far), p(c, near)], fill=g(.84))
save(im, 'burst')

# Верёвка, на которой висит окно.
im = Image.new('RGBA', (14 * S, 28 * S)); d = ImageDraw.Draw(im)
for k in range(-2, 5):
    y = k * 14 * S
    d.polygon([(2 * S, y + 10 * S), (12 * S, y), (12 * S, y + 9 * S), (2 * S, y + 19 * S)], fill=g(1)); d.polygon([(2 * S, y + 5 * S), (12 * S, y - 5 * S), (12 * S, y), (2 * S, y + 10 * S)], fill=g(.72))
save(im, 'rope')

# Отметки: галка и крест, вырезанные теми же прямыми срезами.
im = Image.new('RGBA', (48 * S, 48 * S)); ImageDraw.Draw(im).polygon([(x * S, y * S) for x, y in [(3, 26), (11, 17), (19, 26), (37, 5), (46, 13), (20, 43)]], fill=g(1)); save(im, 'check')
im = Image.new('RGBA', (48 * S, 48 * S)); d = ImageDraw.Draw(im)
d.polygon([(x * S, y * S) for x, y in [(4, 11), (12, 4), (44, 36), (36, 45)]], fill=g(1)); d.polygon([(x * S, y * S) for x, y in [(37, 3), (45, 12), (13, 44), (4, 37)]], fill=g(1)); save(im, 'cross')

# Монета и яйцо сняты с моделей (shoot.sh pics): обрезать поля, монету высветлить.
for name, gain in (('coin', 1.32), ('egg_snow', 1.12)):
    if (OUT / f'{name}.png').exists():
        im = Image.open(OUT / f'{name}.png').convert('RGBA'); im = im.crop(im.getbbox()); r, gg, b, a = im.split()
        im = Image.merge('RGBA', [c.point(lambda v: min(255, int(v * gain))) for c in (r, gg, b)] + [a]); im.save(OUT / ('egg.png' if name == 'egg_snow' else 'coin_ui.png'))

# Знаки подарков на трассе: рывок, щит, магнит.
def glyph(name, *polys):
    im = Image.new('RGBA', (96 * S, 96 * S)); d = ImageDraw.Draw(im)
    for v, p in polys:
        d.polygon([(x * S, y * S) for x, y in p], fill=g(v))
    save(im, name)
glyph('rush', *[(v, [(12, y + 22), (47, y), (84, y + 20), (84, y + 40), (48, y + 21), (12, y + 42)]) for v, y in ((1, 4), (.88, 28), (.74, 52))])
glyph('shield', (1, [(48, 6), (48, 90), (22, 72), (11, 44), (14, 17)]), (.82, [(48, 6), (84, 18), (86, 45), (73, 73), (48, 90)]))
glyph('magnet', (1, [(12, 12), (34, 12), (34, 50), (41, 62), (54, 62), (62, 50), (62, 12), (84, 12), (84, 54), (70, 78), (47, 86), (25, 77), (12, 54)]), (.55, [(12, 12), (34, 12), (34, 30), (12, 30)]), (.55, [(62, 12), (84, 12), (84, 30), (62, 30)]))

# Лист окна 960x620: берёзовая доска, набранная крупными гранями, тёмная кромка снизу и справа.
W, H, L, k = 960, 620, 10, 2
rnd = random.Random(11); im = Image.new('RGBA', (W * k, H * k)); d = ImageDraw.Draw(im); e = ((26, 15), (38, 22), (18, 27), (30, 14)); q = lambda p: [(x * k, y * k) for x, y in p]
d.polygon(q(cut(W, H, e, L)), fill='#6f4a2f')
face = Image.new('RGBA', im.size); f = ImageDraw.Draw(face); nx, ny = 6, 4
pt = [[((i + (rnd.uniform(-.3, .3) if 0 < i < nx else 0)) * W / nx, (j + (rnd.uniform(-.3, .3) if 0 < j < ny else 0)) * H / ny) for i in range(nx + 1)] for j in range(ny + 1)]
base = (236, 225, 200)
for j in range(ny):
    for i in range(nx):
        a, b, c, z = pt[j][i], pt[j][i + 1], pt[j + 1][i + 1], pt[j + 1][i]
        for t in ((a, b, z), (b, c, z)) if rnd.random() < .5 else ((a, b, c), (a, c, z)):
            v = rnd.uniform(-5, 5); f.polygon(q(t), fill=tuple(int(x + v) for x in base) + (255,))
mask = Image.new('L', im.size); ImageDraw.Draw(mask).polygon(q(cut(W, H - L, e)), fill=255); im.paste(face, (0, 0), mask); d = ImageDraw.Draw(im)
d.polygon(q([(26, 0), (W - 38, 0), (W - 40, 4), (27, 4)]), fill='#fbf3e0')
for x in (150, W - 150):
    d.regular_polygon((x * k, 15 * k, 7 * k), 6, fill='#6f4a2f'); d.regular_polygon(((x - 1) * k, 14 * k, 5 * k), 6, fill='#c9b48c')
save(im.resize((W * 2, H * 2)), 'sheet', 2)
