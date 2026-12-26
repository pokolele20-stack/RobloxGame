"""Лист кадров: sheet.py итог.jpg столбцов ширина файлы…"""
import sys
from PIL import Image, ImageDraw
out, n, w, files = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4:]; ims = [Image.open(f).convert('RGB') for f in files]; ims = [i.resize((w, round(i.height * w / i.width)), Image.LANCZOS) for i in ims]; h = max(i.height for i in ims); r = -(-len(ims) // n)
S = Image.new('RGB', (n * (w + 4), r * (h + 4)), '#333'); d = ImageDraw.Draw(S)
for k, i in enumerate(ims): x, y = k % n * (w + 4), k // n * (h + 4); S.paste(i, (x, y)); d.text((x + 4, y + 2), files[k].split('/')[-1].split('.')[0].lstrip('0') or '0', fill='#ff4', stroke_width=2, stroke_fill='#000')
S.save(out, quality=88)
