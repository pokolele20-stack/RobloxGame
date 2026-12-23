"""Контактный лист: python3 tools/models/props_sheet.py выход.jpg колонок id ..."""
import json, sys
from PIL import Image, ImageDraw, ImageFont
out, n, ids = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
w, h = 420, 460
im = Image.new("RGB", (w * n, h * -(-len(ids) // n)), "white")
d = ImageDraw.Draw(im)
ft = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 22)
for i, k in enumerate(ids):
    x, y = i % n * w, i // n * h
    im.paste(Image.open(f"out/models/render/{k}.png").convert("RGB"), (x, y))
    j = json.load(open(f"assets/models/{k}.json"))
    d.text((x + 8, y + 426), f"{k}  {j['tris']} тр.", "black", ft)
im.save(out, quality=88)
