"""Палитры питомцев со скелетом: assets/models/<питомец>.json (цвета) -> картинки 16 столбцов (вверх светлее, вниз темнее, как lib.ramp) -> Roblox.
Пишет src/shared/Palettes.luau и assets/palettes.json (цвета для просмотра и отпечатки, чтобы не грузить повторно).
Запуск: RBX_KEY_FILE=... python3 tools/sculpt/palette.py [--dry]"""
import re, json, pathlib, colorsys, subprocess, sys, tempfile, os, concurrent.futures as cf
import numpy as np
from PIL import Image
root = pathlib.Path(__file__).resolve().parents[2]; store = root / 'assets/palettes.json'; old = json.loads(store.read_text()) if store.exists() else {}
models = {p.stem: d for p in (root / 'assets/models').glob('*.json') if (d := json.loads(p.read_text())).get('skin')}
def mutate(h, kind, i, n):
    r, g, b = (int(h[k:k + 2], 16) / 255 for k in (0, 2, 4)); hh, s, v = colorsys.rgb_to_hsv(r, g, b); lum = .3 * r + .59 * g + .11 * b
    if kind == 'gold': hh, s, v = .07 + .06 * lum ** .6, .95 - .5 * lum ** 2.5, .5 + .5 * lum ** .45
    elif kind == 'ice': hh, s, v = .55 - .03 * lum, .75 - .65 * lum, .5 + .5 * lum ** .5
    elif kind == 'rainbow': hh, s, v = (i / n + .9) % 1, .35 + .4 * (1 - lum), .55 + .45 * lum ** .4
    return ''.join(f'{round(x * 255):02X}' for x in colorsys.hsv_to_rgb(hh % 1, min(1, max(0, s)), min(1, v)))
# Хранитель до пробуждения (Arrive): пень, кристалл, каменная статуя, астероид. Ему возвращается свой окрас, когда он открывает глаза.
GUISE = {
    'forest_leshy': dict(Cream='#5a3a3f', Dark='#33223a', Hive='#5a3a3f', Leaf='#3f9c3a', Cap='#7d5140'),
    'crystal_dimetrodon': dict(Main='#3d3088', Deep='#2e2368', Light='#5546a8', Belly='#6552b8', Dark='#1f1750', Violet='#3a2a82', Magenta='#46308e', Rose='#503a98', Amber='#5a45a2', Lemon='#6450ac', Gem='#6f5cb8', GemL='#8472c8', Claw='#6552b8', Mouth='#1f1750'),
    'dune_ammit': dict(Main='#e0a35c', Second='#c98a48', Cream='#edbb78', Croc='#d3964f', CrocD='#a86c38', CrocL='#e6b06a', Mane='#a86c38', Mane2='#bd7f42', Tip='#d3964f', Hippo='#c98a48', HippoD='#a86c38', Gold='#edbb78', Lapis='#a86c38', Dark='#6b4326'),
    'void_tarasque': dict(Fur='#4c4478', FurL='#625a92', FurD='#352e5c', Dark='#1c1738', Pale='#6f679f', Mane='#2c2550', ManeM='#3c3466', ManeT='#554b84', Obs='#3a3266', ObsL='#574d88', ObsT='#7a70aa', Bone='#6f679f', Mouth='#1c1738'),
}
# Сияющий окрас события (Post): жемчуг, мята и сирень, тёмное в глубокий синий. Подобран руками: формула съедала узор. Только у тех, кто выходит из сияющего яйца.
RADIANT = {
    'yeti_king': dict(Fur='#f7fffb', FurM='#a5f3dc', FurD='#8a7be8', Skin='#3d2f7d', SkinD='#251a57', SkinL='#7264cf', Dark='#120c33', Ice='#ff9fe6', IceL='#ffe3fa', IceD='#c055dd', Horn='#2fbfb0', HornL='#c9fff0', Tooth='#fff6df', Mouth='#d13a8c', Glow='#6dffd6', GlowEye='#ffe9ff'),
    'celestial_qilin': dict(Main='#d9d2ff', Ivory='#fffafd', Jade='#7be8d2', Deep='#6a56d6', Dark='#1d1650', Gold='#ffd6f4', Amber='#d987e6', Rose='#7a4be0', Coral='#ff86d2', Flame='#5fe6cd', Sun='#c8fff0', Cloud='#fdf8ff', Lav='#ffb7ec', Glow='#a5ffe6', GlowEye='#fff3ff'),
    'void_tarasque': dict(Fur='#6fd9cf', FurL='#d6fff2', FurD='#3d62b8', Dark='#0f0d3a', Pale='#f4fffb', Mane='#5a35c4', ManeM='#a35bf0', ManeT='#ffa8ea', Obs='#2b2a86', ObsL='#5a5fd6', ObsT='#b9fff0', Bone='#fff7ea', Mouth='#d13a8c', GlowVoid='#ff8bea', GlowStar='#a5ffe6', GlowEye='#fffbe0'),
    'walrus_pup': dict(Main='#cfc4ff', Deep='#7a5fdc', Belly='#fff3fb', Muz='#ffffff', Nose='#4a2f8f', Dark='#150f3a', Tusk='#fffbe8', Mouth='#e0559c', Coat='#2fbfb0', CoatD='#1d6f8f', Gold='#ffd36a', Red='#ff6fb8', GlowEye='#ffffff', GlowBand='#8affdc', GlowStar='#ffb0f0'),
}
src = (root / 'tools/sculpt/lib.py').read_text(); a = src.index('def ramp('); env = {'np': np, 'A': lambda *v: np.array(v, float)}; exec(src[a:src.index('def _bez(')], env); ramp = env['ramp']      # lib.py тянет Blender, берём одну функцию
new, jobs = {}, []
HERO = ('big_bo', 'post_walrus', 'bo_rowan', 'bo_finch', 'giant_goo')      # не питомцы: окрасов из яиц у них нет, у жителей обочины (arrive_) тоже
for look, d in models.items():
    if d.get('palette') or d.get('looks'): continue
    base = [c.lstrip('#').upper() for c in d['slots'].values()]
    for k in ('normal',) if d.get('fx') or look in HERO or look == 'walrus_pup' or look.startswith('arrive_') else ('normal', 'ice', 'gold', 'rainbow'):     # fx: сияния ступеней, у них один окрас
        key = f'{look}:{k}'; col = base if k == 'normal' else [mutate(c, k, i, len(base)) for i, c in enumerate(base)]; o = old.get(key)
        new[key] = {'colors': col, 'id': o['id'] if o and o['colors'] == col else None}
        if not new[key]['id']: jobs.append(key)
    if look in RADIANT: key = f'{look}:radiant'; col = [RADIANT[look].get(n, c).lstrip('#').upper() for n, c in d['slots'].items()]; o = old.get(key); new[key] = {'colors': col, 'id': o['id'] if o and o['colors'] == col else None}; jobs += [] if new[key]['id'] else [key]
    if look in GUISE: key = f'{look}:guise'; col = [GUISE[look].get(n, c).lstrip('#').upper() for n, c in d['slots'].items()]; o = old.get(key); new[key] = {'colors': col, 'id': o['id'] if o and o['colors'] == col else None}; jobs += [] if new[key]['id'] else [key]
for p in (root / 'assets/models').glob('kit_*.json'):       # наборы предметов: одна палитра на 32 цвета
    if 'look' in json.loads(p.read_text()): continue        # берёт палитру другого набора
    col = [c.lstrip('#').upper() for c in json.loads(p.read_text())['slots'].values()]; o = old.get(p.stem); new[p.stem] = {'colors': col, 'id': o['id'] if o and o['colors'] == col else None}
    if not new[p.stem]['id']: jobs.append(p.stem)
for look, d in models.items():      # замок ворот: свой вид на каждый мир, без мутаций
    for k, col in d.get('looks', {}).items(): key = f'lock_{k}:normal'; col = [c.lstrip('#').upper() for c in col]; o = old.get(key); new[key] = {'colors': col, 'id': o['id'] if o and o['colors'] == col else None}; jobs += [] if new[key]['id'] else [key]
def up(key):
    c = new[key]['colors']; g = np.zeros((64, 256, 3)); n = 32 if key.startswith('kit_') else 16; w = 256 // n
    for i in range(n):
        for y in range(64): g[y, i * w:i * w + w] = ramp(c[min(i, len(c) - 1)], (1 - (y + .5) / 64 - .02) / .96)
    f = tempfile.mktemp('.png'); Image.fromarray((np.clip(g, 0, 1) * 255).round().astype('uint8')).save(f); r = subprocess.run(['bash', str(root / 'tools/roblox/upload_asset.sh'), f, 'Image', 'image/png', 'pal ' + key.replace(':', ' ')], capture_output=True, text=True); os.unlink(f)
    w = r.stdout.split(); new[key]['id'] = int(w[0]) if w and w[0].isdigit() else None; return key, r.stdout.strip()[:200]
print('палитр', len(new), 'к загрузке', len(jobs))
only = [a for a in sys.argv[1:] if not a.startswith('-')]      # без имён грузит всё изменённое, с именами только их
if only: [new.__setitem__(k, old[k]) for k in jobs if k.split(':')[0] not in only and k in old]; jobs = [k for k in jobs if k.split(':')[0] in only]
if '--dry' not in sys.argv:
    with cf.ThreadPoolExecutor(4) as ex: [print(*x) for x in ex.map(up, jobs)]
for look, d in models.items():      # хозяин ворот берёт палитру набора своего мира
    if d.get('palette'): new[f'{look}:normal'] = new[d['palette']]
store.write_text(json.dumps(new, indent=0))
(root / 'src/shared/Palettes.luau').write_text('--!strict\n-- Пишет tools/sculpt/palette.py. Ключ: питомец:мутация.\nreturn {\n' + ''.join(f'\t["{k}"] = "rbxassetid://{v["id"]}",\n' for k, v in sorted(new.items()) if v['id'] and ':' in k) + '} :: { [string]: string }\n')
