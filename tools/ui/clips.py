"""Ролики окна «Вдвоём»: 66 кадров настоящей игры на пяти листах 1024 в ширину, три в ряд, пять рядов. Лист крупнее 1024 Roblox сжимает, и клетки сбиваются. Видео в Roblox стоит 2000 Robux за штуку, картинки бесплатны.
Записи: DRESS=1 SCENE=pair strip.sh film_1_husky | shots_1_husky | foe_2_moss_face | swap_3_crystal_new, SCENE=dive strip.sh 6:0:330:1:d6:me:film (переименовать в d6).
python3 -I tools/ui/clips.py            нарезать листы out/clips/<имя>_1.png … _5.png из готовых записей (нужен WEB)
Сцена идёт одним куском, без вырезок: первый и последний кадр записи (30 в секунду). Конец растворяется в начале, это делает Duo.luau.
crop: { кадр: середина x, y и доля кадра, которая видна }, между ними плавно, повтор кадра это склейка."""
import os, pathlib, subprocess, sys
from PIL import Image
CELL, COLS, PAGE, N = (340, 186), 3, 15, 66
CLIPS = {
    'invite': ('film_1_husky', 1, 138, [(1, .42, .52, .85), (24, .5, .5, 1)]),
    'throw': ('shots_1_husky', 1, 93, [(1, .47, .58, .78)]),
    'bat': ('foe_2_moss_face', 36, 152, [(1, .5, .5, 1)]),
    'swap': ('swap_3_crystal_new', 24, 146, [(1, .5, .5, 1)]),
    'save': ('d6', 34, 184, [(34, .46, .34, .60), (78, .70, .27, .60), (84, .72, .27, .60), (85, .5, .5, 1)]),
}
out = pathlib.Path('out/clips'); out.mkdir(exist_ok=True)
def crop(keys, f):
    a = b = keys[0]
    for k in keys:
        if k[0] <= f: a = k
    b = next((k for k in keys if k[0] > f), a)
    u = (f - a[0]) / (b[0] - a[0]) if b[0] > a[0] and f >= a[0] else 0
    if b[0] - a[0] == 1: u = 0
    return [p + (q - p) * u for p, q in zip(a[1:], b[1:])]
def one(name):
    src, a, b, keys = CLIPS[name]
    want = [round(a + (b - a) * i / (N - 1)) for i in range(N)]
    if '--packed' not in sys.argv: subprocess.run(['node', 'tools/promo/trailer/render.mjs', src, '1', '816', ','.join(str(f) for f in sorted(set(want)))], check=True, env={**os.environ, 'PAGES': '1'})
    cells = []
    for i, f in enumerate(want):
        x, y, k = crop(keys, f)
        im = Image.open(f'out/trailer/{src}/{f:05d}.jpg').convert('RGB'); w, h = im.size
        cw, ch = w * k, w * k * CELL[1] / CELL[0]
        if ch > h: cw, ch = cw * h / ch, h
        l, t = min(max(0, x * w - cw / 2), w - cw), min(max(0, y * h - ch / 2), h - ch)
        cells.append(im.resize(CELL, Image.LANCZOS, (l, t, l + cw, t + ch)))
    for k in range(0, N, PAGE):
        page = cells[k:k + PAGE]
        sheet = Image.new('RGB', (1024, -(-len(page) // COLS) * CELL[1]))
        for i, im in enumerate(page): sheet.paste(im, (i % COLS * CELL[0], i // COLS * CELL[1]))
        sheet.save(out / f'{name}_{k // PAGE + 1}.png', optimize=True)
    print(name, f'{(b - a) / 30:.2f} с')
for name in [a for a in sys.argv[1:] if a in CLIPS] or CLIPS: one(name)
