"""Подписывает ленту кадров tools/lab: out/lab/strip.ppm и strip.txt -> png."""
import pathlib, sys
from PIL import Image, ImageDraw, ImageFont
d = pathlib.Path('out/lab'); img = Image.open(d / 'strip.ppm').convert('RGB'); rows = (d / 'strip.txt').read_text().split('\n')
w, h, col = map(int, rows[0].split()); draw = ImageDraw.Draw(img); font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 13)
for i, t in enumerate(rows[2:]): draw.text((i % col * w + 4, i // col * h + 3), t, fill=(20, 30, 60), font=font); draw.rectangle((i % col * w, i // col * h, i % col * w + w - 1, i // col * h + h - 1), outline=(190, 200, 215))
draw.text((4, h - 18), rows[1], fill=(120, 40, 40), font=font); img.save(sys.argv[1]); (d / 'strip.ppm').unlink(); print(sys.argv[1], img.size)
