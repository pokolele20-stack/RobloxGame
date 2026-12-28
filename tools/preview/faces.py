# Лица для просмотра: настоящие портреты Roblox сюда не приходят, вместо них простые головы. python3 -I tools/preview/faces.py
from PIL import Image, ImageDraw
LOOK = {21: ('F2A65A', 'C8542B', 'fox'), 22: ('F5CD30', '3A2A20', 'cap'), 23: ('FFD8B8', 'F7D45A', 'long'), 24: ('B98A64', '2E3B6E', 'hat'), 1: ('F5CD30', '6B4A2E', 'cap')}
S = 600
for n, (skin, hair, kind) in LOOK.items():
    im = Image.new('RGBA', (S, S), (0x8F, 0xC4, 0xEE, 255)); d = ImageDraw.Draw(im); h = lambda c: '#' + c
    d.rounded_rectangle((130, 470, 470, 700), 40, h(hair if kind == 'hat' else '2F7BFF' if n % 2 else 'D8436E'))
    if kind == 'long': d.rounded_rectangle((130, 110, 470, 520), 90, h(hair))
    d.rounded_rectangle((165, 140, 435, 480), 70, h(skin))
    if kind == 'fox':
        for x in (150, 350): d.polygon([(x, 190), (x + 50, 40), (x + 100, 190)], h(hair))
    d.rounded_rectangle((150, 110, 450, 225), 60, h(hair))
    if kind == 'hat': d.ellipse((260, 50, 340, 130), '#FFFFFF')
    for x in (240, 360): d.ellipse((x - 20, 265, x + 20, 325), '#1D1B33')
    d.arc((230, 300, 370, 420), 25, 155, '#1D1B33', 16)
    im.resize((150, 150), Image.LANCZOS).save(f'out/preview/icons/{900000 + n}.png')
