"""Склеивает кадры out/preview в один лист: python3 tools/preview/sheet.py лист.jpg кадр кадр ... (по 2 в ряд)."""
import sys
from PIL import Image
out, names = sys.argv[1], sys.argv[2:]
rows = (len(names) + 1) // 2; sheet = Image.new('RGB', (1920, 540 * rows))
for i, n in enumerate(names): sheet.paste(Image.open(f'out/preview/{n}.png').convert('RGB').resize((960, 540)), (i % 2 * 960, i // 2 * 540))
sheet.save(out, quality=90)
