"""Снимки счастливых яиц для наклеек: python3 -I tools/ui/lucky_st.py -> out/ui/st/<имя>.png, дальше python3 tools/ui/stickers.py lucky."""
import json, pathlib, sys
root = pathlib.Path(__file__).resolve().parents[2]; sys.path.insert(0, str(root / 'tools/ui')); import stickers
src = (root / 'tools/promo/items.py').read_text().split("if __name__")[0].replace('str(pathlib.Path(__file__).resolve().parent)', repr(str(root / 'tools/promo'))).replace('(1024, 1024), 64, small', '(512, 512), 40, small')
g = {'__name__': 'items', 'ST': stickers.ST}; exec(src[:src.index('    im = Image.open(f)')] + "    Image.open(f).convert('RGBA').save(ST / (name + '.png')); print(name, flush=True)\n", g)
box = json.loads((root / 'out/models/kit_lucky.box.json').read_text()); slots = json.loads((root / 'assets/models/kit_lucky.json').read_text())['slots']; g['pal'].setdefault('kit_lucky', g['pal']['kit_eggs'])
for n in stickers.LUCKY:
    g['props'][n] = {'parts': [[f'kit_lucky/{k}', [*c, 1, 0, 0, 0, 1, 0, 0, 0, 1], size, slots.get(k.split('__')[1], '#FFFFFF')[1:], 0, not k.endswith('__Skin')] for k, (c, size) in box[n].items()]}
    g[n] = lambda: (g['prop'](n, (0, 0, 0), 14, 1, glow=1.4), '#fff')[1]; g['make'](n, False)
