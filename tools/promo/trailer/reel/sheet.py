"""Раскладка кадров: sheet.py <итог.jpg> <в ряд> <ширина кадра> <кадры...>. Номер кадра в углу."""
import sys, pathlib
from PIL import Image, ImageDraw
out, cols, w, files = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4:]
im = [Image.open(f).convert('RGB') for f in files]
h = round(w * im[0].height / im[0].width); rows = -(-len(im) // cols)
s = Image.new('RGB', (cols * (w + 4), rows * (h + 4)), 'white'); d = ImageDraw.Draw(s)
for i, (a, f) in enumerate(zip(im, files)):
    x, y = i % cols * (w + 4), i // cols * (h + 4); s.paste(a.resize((w, h), Image.LANCZOS), (x, y))
    d.rectangle((x, y, x + 40, y + 13), fill='black'); d.text((x + 3, y + 1), pathlib.Path(f).stem.lstrip('0') or '0', fill='yellow')
s.save(out, quality=88)
