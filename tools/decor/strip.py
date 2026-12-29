# Полосы вариантов: python3 -I tools/decor/strip.py <папка кадров> <папка картинок>
import sys, io; from PIL import Image, ImageDraw, ImageFont; from fontTools.ttLib import TTFont
src, out = sys.argv[1:3]; K = '/tmp/claude-0/s/778446382413/scratchpad/web/node_modules/@fontsource/fira-sans/files/fira-sans-%s-900-normal.woff2'
def font(n):
    b = io.BytesIO(); f = TTFont(K % n); f.flavor = None; f.save(b); return b.getvalue()
CY, LA = font('cyrillic'), font('latin')
CAP = {'a': ['взял с полки', 'тянет пальцем', 'встала', 'зверь прибежал', 'занято: сама встаёт рядом', 'зверь обходит'], 'b': ['выбрал', 'несёт', 'поставил', 'зверь прибежал', 'занято: встанет рядом', 'зверь обходит'], 'c': ['взял с полки', 'тянет по клеткам', 'встала', 'зверь прибежал', 'занято: сама встаёт рядом', 'зверь обходит'], 'd': ['ткнул в снег', 'ткнул в картинку', 'встала', 'зверь прибежал', 'ткнул в вещь: убрать, перенести, повернуть', 'зверь обходит']}
W, G, C = 620, 24, 54; H = round(W * 390 / 844); BW = 2 * W + G; BH = round(BW * 390 / 844)
def cap(d, x, y, w, t, n):
    a, b = (ImageFont.truetype(io.BytesIO(f), n) for f in (CY, LA)); x += 6
    for c in t: f = a if c == ' ' or ord(c) >= 1024 else b; d.text((x, y + 40), c, font=f, fill='#22194A', anchor='ls'); x += f.getlength(c)
for v, T in CAP.items():
    S = Image.new('RGB', (4 * W + 5 * G, G + C + H + G + C + BH + G), '#DDF3FF'); d = ImageDraw.Draw(S)
    for i, t in enumerate(T):
        x, y, w, h = (G + i * (W + G), G, W, H) if i < 4 else (G + (i - 4) * (BW + G), G + C + H + G, BW, BH)
        cap(d, x, y, w, t, 32); I = Image.open(f'{src}/s_{v}{i+1}.png').convert('RGB').resize((w, h), 3); S.paste(I, (x, y + C)); d.rectangle((x - 3, y + C - 3, x + w + 2, y + C + h + 2), outline='#22194A', width=3)
    S.save(f'{out}/{v}_strip.png', optimize=True)
