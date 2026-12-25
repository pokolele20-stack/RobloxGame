# Лист героев: python3 tools/promo/trailer/cast.py <папка кадров> <папка для карточек>. Карточки 720×900 и общий лист 4×3, на листе только номера.
import sys, glob, os
from PIL import Image, ImageDraw, ImageFont
src, dst = sys.argv[1:3]; os.makedirs(dst, exist_ok=True); F = sorted(glob.glob(src + '/*.jpg')); NUM = [1, *range(3, 13)]; assert len(F) == len(NUM), len(F)  # 02 снят
W, H, G = 720, 900, 16; sheet = Image.new('RGB', (4 * W + 5 * G, 3 * H + 4 * G), '#16325c'); font = ImageFont.truetype(sys.argv[3] if len(sys.argv) > 3 else '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 128)
for i, f in zip([n - 1 for n in NUM], F):
    im = Image.open(f).convert('RGB').resize((W, H), Image.LANCZOS); im.save(f'{dst}/{i + 1:02}.png', optimize=True)
    d = ImageDraw.Draw(im); d.text((30, 14), str(i + 1), font=font, fill='white', stroke_width=11, stroke_fill='#101828')
    sheet.paste(im, (G + i % 4 * (W + G), G + i // 4 * (H + G)))
sheet.save(dst + '/all.jpg', quality=92)
