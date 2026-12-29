"""Снимки 36 вещей для карточек, тем же светом, что наклейки зверей: python3 -I tools/decor/cards.py [вещь,вещь] -> out/ui/st/decor_<вещь>.png, дальше python3 tools/ui/stickers.py decor."""
import json, pathlib, sys
root = pathlib.Path(__file__).resolve().parents[2]; sys.path.insert(0, str(root / 'tools/ui')); import stickers
# наклон вперёд и поворот. Плоские вещи наклонены сильно, иначе на карточке полоска
POSE = {'post': (-24, 24), 'lantern': (-26, 24), 'ball': (-12, -24), 'piano': (-40, 38), 'carpet': (-48, 24), 'slip': (-48, 24), 'tile': (-60, 8), 'drum': (-30, 10), 'nest': (-22, 14), 'pond': (-26, 24), 'bowl': (-14, 22), 'puff': (-10, 16), 'slide': (-6, 34), 'tunnel': (-8, 32), 'fence': (-6, 30), 'gong': (0, 12), 'fish': (0, 12), 'hoop': (0, 16), 'arch': (-12, 14), 'bench': (-8, 14), 'snail': (0, 52), 'cactus': (0, 12), 'leaves': (-16, 18), 'drift': (-8, 20), 'fire': (-6, 14)}
only = sys.argv[1].split(',') if len(sys.argv) > 1 else [n[6:] for n in stickers.DECOR]
src = (root / 'tools/promo/items.py').read_text().split("if __name__")[0].replace('str(pathlib.Path(__file__).resolve().parent)', repr(str(root / 'tools/promo'))).replace('(1024, 1024), 64, small', '(512, 512), 40, small')
g = {'__name__': 'items', 'ST': stickers.ST}; exec(src[:src.index('    im = Image.open(f)')] + "    Image.open(f).convert('RGBA').save(ST / (name + '.png')); print(name, flush=True)\n", g)
box = json.loads((root / 'out/models/kit_decor.box.json').read_text()); kit = json.loads((root / 'assets/models/kit_decor.json').read_text()); g['pal']['kit_decor'] = {'colors': [c[1:] for c in kit['slots'].values()]}
for id in only:
    n = 'decor_' + id; parts = [[f'kit_decor/{k}', [*c, 1, 0, 0, 0, 1, 0, 0, 0, 1], size, 'FFFFFF' if k.endswith('Skin') else kit['slots'][k.split('__')[1]][1:], 0, not k.endswith('Skin')] for k, (c, size) in box[n].items()]
    g['props'][n] = {'parts': parts}; x, y = POSE.get(id, (0, 24)); g[n] = lambda: (g['prop'](n, (0, 0, 0), y, 1, pitch=x, glow=1.4 if id != 'tile' else .7), '#fff')[1]; g['make'](n, False)
