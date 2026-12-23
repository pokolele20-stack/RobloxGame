"""Детали интерфейса «наклейки»: сочная заливка, белый кант, чернильная кромка снизу, спилы на углах, как у моделей.
python3 tools/ui/draw.py -> out/ui/*.png. Деталь это две картинки: *_rim (кант и кромка, не красится) и *_fill (белая, красит ImageColor3).
Рисуется вчетверо крупнее и уменьшается вдвое: в игре SliceScale 0.5. Числа среза печатаются и переносятся в PIC в src/client/Ui.luau."""
import pathlib, math
from PIL import Image, ImageDraw
OUT = pathlib.Path(__file__).resolve().parents[2] / 'out/ui'; OUT.mkdir(parents=True, exist_ok=True)
S, INK, W = 4, (34, 25, 74, 255), (255, 255, 255, 255)


def save(im, name, k=2):
    im.resize((im.width // k, im.height // k), Image.LANCZOS).save(OUT / f'{name}.png'); print(name, im.width // k, im.height // k)


def cut(x0, y0, x1, y1, c):
    return [(x * S, y * S) for x, y in [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]]


def slab(name, c, edge, lip, w=None):
    """c: спил, edge: белый кант, lip: кромка снизу."""
    w = w or 2 * c + 16; h = w + lip
    im = Image.new('RGBA', (w * S, h * S), (*INK[:3], 0)); d = ImageDraw.Draw(im); d.polygon(cut(0, lip, w, h, c), fill=INK); d.polygon(cut(0, 0, w, h - lip, c), fill=W)
    if lip: d.rectangle((0, c * S, w * S - 1, (h - c) * S), fill=W); d.polygon([(0, (h - lip - c) * S), (c * S, (h - lip) * S), ((w - c) * S, (h - lip) * S), (w * S, (h - lip - c) * S), (w * S, (h - c) * S), ((w - c) * S, h * S), (c * S, h * S), (0, (h - c) * S)], fill=INK)
    save(im, name + '_rim'); r = edge
    im = Image.new('RGBA', (w * S, h * S), (255, 255, 255, 0)); ImageDraw.Draw(im).polygon(cut(r, r, w - r, h - lip - r, c - r * .59), fill=W); save(im, name + '_fill')
    print('   срез', [2 * (c + 2), 2 * (c + 2), 2 * (w - c - 2), 2 * (h - lip - c - 2)])


slab('win', 31, 7, 11); slab('plank', 15, 4.5, 6); slab('chip', 10, 3.5, 5); slab('card', 19, 5, 7)
# Плоские: без канта и кромки, для вкладок, полей ввода и счётчиков.
for n, c in (('flat', 10), ('slot', 6)):
    w = 2 * c + 12; im = Image.new('RGBA', (w * S, w * S), (255, 255, 255, 0)); ImageDraw.Draw(im).polygon(cut(0, 0, w, w, c), fill=W); save(im, n); print('   срез', [2 * (c + 1), 2 * (c + 1), 2 * (w - c - 1), 2 * (w - c - 1)])

# Круглая кнопка заезда и крестик: восьмиугольник целиком, без среза.
n, lip, edge = 150, 10, 8
im = Image.new('RGBA', (n * S, n * S), (*INK[:3], 0)); d = ImageDraw.Draw(im); m = n - lip; c = 41; d.polygon(cut(0, lip, m, n, c), fill=INK); d.rectangle((0, c * S, m * S, (n - c) * S), fill=INK); d.polygon(cut(0, 0, m, m, c), fill=W); save(im.crop((0, 0, m * S, n * S)), 'octo_rim')
im = Image.new('RGBA', (m * S, n * S), (255, 255, 255, 0)); ImageDraw.Draw(im).polygon(cut(edge, edge, m - edge, m - edge, c - edge * .59), fill=W); save(im, 'octo_fill')

# Вывеска в самом мире: целиком, без среза, вдали срез на углах слипался бы.
w, h, lip, edge, c = 240, 74, 9, 7, 17
im = Image.new('RGBA', (w * S, h * S), (*INK[:3], 0)); d = ImageDraw.Draw(im); d.polygon(cut(0, lip, w, h, c), fill=INK); d.rectangle((0, c * S, w * S, (h - c) * S), fill=INK); d.polygon(cut(0, 0, w, h - lip, c), fill=W); save(im, 'world_rim')
im = Image.new('RGBA', (w * S, h * S), (255, 255, 255, 0)); ImageDraw.Draw(im).polygon(cut(edge, edge, w - edge, h - lip - edge, c - edge * .59), fill=W); save(im, 'world_fill')

# Лучи за зверем и яйцом, полосатые: белые, прозрачность задаёт игра.
R = 512
im = Image.new('RGBA', (R * 2, R * 2), (255, 255, 255, 0)); d = ImageDraw.Draw(im)
for i in range(10): a, b = [math.radians(8 + i * 36 + t) for t in (0, 18)]; d.polygon([(R, R), (R + 2 * R * math.cos(a), R + 2 * R * math.sin(a)), (R + 2 * R * math.cos(b), R + 2 * R * math.sin(b))], fill=W)
save(im, 'rays')
# Косой блик на кнопке меню: одна плоская полоса.
im = Image.new('RGBA', (70 * S, 90 * S), (255, 255, 255, 0)); ImageDraw.Draw(im).polygon([(38 * S, 0), (70 * S, 0), (70 * S, 90 * S), (0, 90 * S)], fill=W); save(im, 'slant')


def glyph(name, *polys, ink=0, n=96):
    """Знак из прямых срезов; ink: толщина чернильной обводки."""
    im = Image.new('RGBA', (n * S, n * S), (255, 255, 255, 0)); d = ImageDraw.Draw(im)
    for v, p in polys:
        if ink: q = [(x * S, y * S) for x, y in p]; d.line(q + q[:2], fill=INK, width=ink * 2 * S, joint='curve')
    for v, p in polys: d.polygon([(x * S, y * S) for x, y in p], fill=v if isinstance(v, str) else (int(255 * v),) * 3 + (255,))
    save(im, name)
glyph('check', (1, [(12, 52), (26, 38), (40, 54), (72, 14), (88, 28), (42, 84)]))
glyph('cross', (1, [(14, 28), (28, 14), (48, 34), (68, 14), (82, 28), (62, 48), (82, 68), (68, 82), (48, 62), (28, 82), (14, 68), (34, 48)]))
glyph('bolt', ('#ff9a1f', [(60, 6), (18, 54), (42, 54), (32, 90), (78, 38), (52, 38)]), ('#ffd23d', [(60, 6), (18, 54), (42, 54)]), ink=5)
glyph('arrow', (1, [(8, 34), (50, 34), (50, 12), (90, 48), (50, 84), (50, 62), (8, 62)]))
glyph('rush', *[(v, [(12, y + 22), (47, y), (84, y + 20), (84, y + 40), (48, y + 21), (12, y + 42)]) for v, y in ((1, 4), (.88, 28), (.74, 52))])
glyph('shield', (1, [(48, 6), (48, 90), (22, 72), (11, 44), (14, 17)]), (.82, [(48, 6), (84, 18), (86, 45), (73, 73), (48, 90)]))
glyph('magnet', (1, [(12, 12), (34, 12), (34, 50), (41, 62), (54, 62), (62, 50), (62, 12), (84, 12), (84, 54), (70, 78), (47, 86), (25, 77), (12, 54)]), (.55, [(12, 12), (34, 12), (34, 30), (12, 30)]))
glyph('lock', ('#22194a', [(26, 44), (26, 24), (38, 10), (58, 10), (70, 24), (70, 44), (58, 44), (58, 28), (52, 22), (44, 22), (38, 28), (38, 44)]), ('#22194a', [(16, 42), (80, 42), (84, 48), (84, 82), (78, 88), (18, 88), (12, 82), (12, 48)]), (1, [(48, 54), (56, 62), (52, 68), (54, 78), (42, 78), (44, 68), (40, 62)]))
# Шестерня для настроек.
def ring(r, n, t=0): return [(48 + r * math.cos(math.radians(a * 360 / n + t)), 48 + r * math.sin(math.radians(a * 360 / n + t))) for a in range(n)]
# Знаки настроек: нота, динамик, глобус.
glyph('note', ('#ffffff', [(34, 16), (82, 6), (82, 24), (34, 34)]), ('#ffffff', [(34, 16), (43, 16), (43, 76), (34, 76)]), ('#ffffff', [(73, 8), (82, 8), (82, 66), (73, 66)]), ('#ffe23d', [(18, 66), (34, 62), (43, 70), (41, 84), (26, 90), (13, 82)]), ('#ffe23d', [(57, 56), (73, 52), (82, 60), (80, 74), (65, 80), (52, 72)]), ink=5)
glyph('speaker', ('#ffffff', [(8, 34), (26, 34), (50, 12), (50, 84), (26, 62), (8, 62)]), ('#cfe0f5', [(8, 48), (50, 48), (50, 84), (26, 62), (8, 62)]), ('#ffe23d', [(58, 36), (66, 30), (73, 48), (66, 66), (58, 60), (63, 48)]), ('#ffe23d', [(72, 24), (80, 17), (91, 48), (80, 79), (72, 72), (81, 48)]), ink=5)
glyph('globe', ('#35a2ff', ring(41, 12)), ('#3fdc5a', [(22, 22), (42, 12), (56, 20), (50, 34), (36, 40), (30, 54), (16, 52), (10, 38)]), ('#3fdc5a', [(60, 38), (76, 34), (86, 48), (80, 64), (66, 74), (56, 60)]), ('#3fdc5a', [(28, 64), (42, 62), (48, 78), (38, 84), (28, 78)]), ink=5)
teeth = [(48 + r * math.cos(math.radians(i * 45 + a)), 48 + r * math.sin(math.radians(i * 45 + a))) for i in range(8) for a, r in ((-13, 30), (-9, 41), (9, 41), (13, 30))]
glyph('gear', ('#cfe0f5', teeth), ('#22194a', ring(15, 8, 22.5)), ('#7f97bd', ring(10, 8, 22.5)), ink=5)
