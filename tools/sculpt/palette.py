"""Палитры питомцев со скелетом: PetData.luau (цвета) + assets/models/<модель>.json (порядок цветов) -> картинки 16 столбцов -> Roblox.
Пишет src/shared/Palettes.luau и assets/palettes.json (цвета для просмотра и отпечатки, чтобы не грузить повторно).
Запуск: RBX_KEY_FILE=... python3 tools/sculpt/palette.py [--dry]"""
import re, json, pathlib, colorsys, subprocess, sys, tempfile, os, concurrent.futures as cf
from PIL import Image
root = pathlib.Path(__file__).resolve().parents[2]; store = root / 'assets/palettes.json'; old = json.loads(store.read_text()) if store.exists() else {}
models = {p.stem: d for p in (root / 'assets/models').glob('*.json') if (d := json.loads(p.read_text())).get('skin')}
looks = {m: (m, {}) for m in models}
for i, m, c in re.findall(r'add\("(\w+)", "(\w+)", .*?\{(.*?)\}', (root / 'src/shared/PetData.luau').read_text()):
    if m in models: looks[i] = (m, dict(re.findall(r'(\w+) = "(\w+)"', c)))
def mutate(h, kind, i, n):
    r, g, b = (int(h[k:k + 2], 16) / 255 for k in (0, 2, 4)); hh, s, v = colorsys.rgb_to_hsv(r, g, b); lum = .3 * r + .59 * g + .11 * b
    if kind == 'gold': hh, s, v = .115 + .03 * lum, .95 - .6 * lum ** 2, .45 + .55 * lum ** .6
    elif kind == 'ice': hh, s, v = .55 - .03 * lum, .75 - .65 * lum, .5 + .5 * lum ** .5
    elif kind == 'rainbow': hh, s, v = (i / n + .9) % 1, .35 + .4 * (1 - lum), .55 + .45 * lum ** .4
    return ''.join(f'{round(x * 255):02X}' for x in colorsys.hsv_to_rgb(hh % 1, min(1, max(0, s)), min(1, v)))
new, jobs = {}, []
for look, (m, over) in looks.items():
    names = list(models[m]['slots']); base = [(over.get(n) or models[m]['slots'][n]).lstrip('#').upper() for n in names]
    for k in ('normal', 'ice', 'gold', 'rainbow') if look != m or over else ('normal',):
        key = f'{look}:{k}'; col = base if k == 'normal' else [mutate(c, k, i, len(base)) for i, c in enumerate(base)]; o = old.get(key)
        new[key] = {'colors': col, 'id': o['id'] if o and o['colors'] == col else None}
        if not new[key]['id']: jobs.append(key)
def up(key):
    im = Image.new('RGB', (128, 8)); c = new[key]['colors']
    for i in range(16): im.paste(tuple(int((c[min(i, len(c) - 1)])[k:k + 2], 16) for k in (0, 2, 4)), (i * 8, 0, i * 8 + 8, 8))
    f = tempfile.mktemp('.png'); im.save(f); r = subprocess.run(['bash', str(root / 'tools/roblox/upload_asset.sh'), f, 'Image', 'image/png', 'pal ' + key.replace(':', ' ')], capture_output=True, text=True); os.unlink(f)
    w = r.stdout.split(); new[key]['id'] = int(w[0]) if w and w[0].isdigit() else None; return key, r.stdout.strip()[:200]
print('палитр', len(new), 'к загрузке', len(jobs))
if '--dry' not in sys.argv:
    with cf.ThreadPoolExecutor(4) as ex: [print(*x) for x in ex.map(up, jobs)]
store.write_text(json.dumps(new, indent=0))
(root / 'src/shared/Palettes.luau').write_text('--!strict\n-- Пишет tools/sculpt/palette.py. Ключ: питомец:мутация.\nreturn {\n' + ''.join(f'\t["{k}"] = "rbxassetid://{v["id"]}",\n' for k, v in sorted(new.items()) if v['id']) + '} :: { [string]: string }\n')
