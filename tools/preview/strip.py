"""Лист раскадровки: strip.py лист.jpg колонок кадр ... На каждом кадре номер и секунда от начала записи (30 кадров в секунду)."""
import sys, pathlib
from PIL import Image, ImageDraw
out, cols, *files = sys.argv[1:]; cols = int(cols); ims = [Image.open(f).convert('RGB') for f in files]; w, h = ims[0].size
sheet = Image.new('RGB', (cols * w, (len(ims) + cols - 1) // cols * h))
for i, (f, im) in enumerate(zip(files, ims)):
    n = int(pathlib.Path(f).stem); d = ImageDraw.Draw(im); t = f'{n}  {n / 30:.2f}'; d.rectangle((0, 0, 8 + 6 * len(t), 14), fill=(0, 0, 0)); d.text((4, 1), t, fill=(255, 255, 255)); sheet.paste(im, (i % cols * w, i // cols * h))
sheet.save(out, quality=88); print(out, len(ims), 'кадров')
