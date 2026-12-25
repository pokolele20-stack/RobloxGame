"""Кадры горок с ещё не загруженными моделями. Дорога, сани и мир снимаются в облаке один раз (сцена hill, вид kit), модели набора kit_hill_<мир> ставит сюда просмотр.
  base 1            снять дорогу мира 1 (нужны RBX_KEY_FILE, WEB, черновик в out/draft)
  show 1            девять видов горки мира 1 с моделями -> out/preview/hill1.jpg
Модели отдельно, с четырёх сторон: python3 tools/preview/obst.py studio 1 с KIT=kit_hill_"""
import sys, os, json, pathlib, subprocess
os.environ.setdefault('KIT', 'kit_hill_'); mode, w = sys.argv[1], int(sys.argv[2]); sys.argv = ['obst.py', 'none', str(w)]
root = pathlib.Path(__file__).resolve().parents[2]; sys.path.insert(0, str(root / 'tools/preview'))
from obst import *
if mode == 'base': r = subprocess.run(['bash', 'out/ln.sh', f'hillb{w}=hill:{w}:kit'], capture_output=True, text=True); print((r.stdout + r.stderr)[-600:]); print((out / f'hillb{w}.json').stat().st_size)
else:
    shelf = Shelf(w); base = json.loads((out / f'hillb{w}.json').read_text()); name = 'hill_' + WORLDS[w - 1]; shots = []
    for i, b in enumerate(base):
        parts = list(b['parts'])
        for key in ('up', 'pit', 'land'):
            if f'{name}_{key}' in shelf.props: parts += shelf.put(f'{name}_{key}', mat(b['spots'][key]))
        if f'{name}_seg' in shelf.props:
            for c in b['spots']['seg']: parts += shelf.put(f'{name}_seg', mat(c) @ move(0, 0, -10))     # место в сцене записано у начала секции, в игре её середина на 10 дальше
        shots.append({**{k: b[k] for k in ('view', 'fog', 'sky', 'clock', 'gloom', 'gui', 'cam')}, 'parts': parts, 'name': f'hs{w}_{i}'})
    sheet(render(f'hs{w}', shots), ['сбоку', 'подъезд', 'снизу', 'подъём', 'подъём сбоку', 'гребень', 'полёт', 'полёт сбоку', 'посадка'], 3, 960, out / f'hill{w}.jpg')
