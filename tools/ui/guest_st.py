"""Снимки угощений и мяча для кнопок во дворе: python3 -I tools/ui/guest_st.py -> out/ui/st/<имя>.png, дальше python3 tools/ui/stickers.py places GUEST."""
import json, pathlib, sys
root = pathlib.Path(__file__).resolve().parents[2]; sys.path.insert(0, str(root / 'tools/ui')); import stickers
POSE = {'treat_fish': (0, 62, 38), 'treat_corn': (0, 24, -34), 'treat_bone': (0, 8, -48), 'treat_nut': (12, 24, 14), 'treat_hay': (0, 30, -32), 'treat_honey': (16, 24, 0), 'yard_ball': (14, 24, 18)}
src = (root / 'tools/promo/items.py').read_text().split("if __name__")[0].replace('str(pathlib.Path(__file__).resolve().parent)', repr(str(root / 'tools/promo'))).replace('(1024, 1024), 64, small', '(512, 512), 40, small')
g = {'__name__': 'items', 'ST': stickers.ST}; exec(src[:src.index('    im = Image.open(f)')] + "    Image.open(f).convert('RGBA').save(ST / (name + '.png')); print(name, flush=True)\n", g)
for n, (x, y, z) in POSE.items():
    kit = 'kit_yard' if n == 'yard_ball' else 'kit_guest'; c, size = json.loads((root / f'out/models/{kit}.box.json').read_text())[n]['Body__Skin']
    g['props'][n] = {'parts': [[f'{kit}/Body__Skin', [*c, 1, 0, 0, 0, 1, 0, 0, 0, 1], size, 'FFFFFF', 0, False]]}; g['pal'].setdefault(kit, g['pal']['kit_yard'])
    g[n] = lambda: (g['prop'](n, (0, 0, 0), y, 1, pitch=x, roll=z), '#fff')[1]; g['make'](n, False)
