"""Лист счастливых яиц: строка на замысел, в строке обычное и счастливое яйцо в одном масштабе и значки 64 точки.
OUT=папка python3 -I tools/preview/luckysheet.py render [имя ...]   снимает (уже снятое без имени пропускает)
OUT=папка python3 -I tools/preview/luckysheet.py sheet               собирает <OUT>/lucky_sheet.png"""
import sys, os, json, math, pathlib
here = pathlib.Path(__file__).resolve(); sys.path.insert(0, str(here.parents[1] / 'sculpt')); OUT = pathlib.Path(os.environ['OUT']); OUT.mkdir(parents=True, exist_ok=True)
VIEWS = {'f': (0, 7), 'q': (36, 14), 'b': (205, 14)}; NUM = OUT / 'tris.json'; S = int(os.environ.get('SIZE', 560))
def snap(m, name, views):
    import bpy, numpy as np; from mathutils import Vector; from lib import A, unit
    before = set(bpy.data.objects); m.objects(); sc = bpy.context.scene
    n = json.loads(NUM.read_text()) if NUM.exists() else {}; n[name] = sum(m.tris); NUM.write_text(json.dumps(n)); P = np.concatenate([t[1] for t in m.t]); print('TRIS', name, sum(m.tris), 'SIZE', (P.max(0) - P.min(0)).round(1), 'LO', P.min(0).round(1), flush=True)
    for v in views:
        az, el = VIEWS[v]; a, b = math.radians(az), math.radians(el); d = A(math.sin(a) * math.cos(b), -math.cos(a) * math.cos(b), math.sin(b)); c = A(0, 0, 3.95)
        for o in [o for o in bpy.data.objects if o.type in ('LIGHT', 'CAMERA')]: bpy.data.objects.remove(o)
        cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); cam.data.lens = 60; cam.location = c + d * 33; cam.data.sensor_width = 19.4; cam.rotation_euler = Vector((-d).tolist()).to_track_quat('-Z', 'Y').to_euler(); sc.camera = cam
        for rot, en, cl in (((.75, .1, a + .7), 3.6, (1, .97, .9)), ((1.2, 0, a - 1.4), 1.0, (.7, .82, 1))):
            l = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); l.data.energy = en; l.data.color = cl; l.data.angle = .02; l.rotation_euler = rot; sc.collection.objects.link(l)
        w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; g = w.node_tree.nodes['Background']; g.inputs[0].default_value = (.42, .57, .8, 1); g.inputs[1].default_value = .75
        sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 8; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 2; sc.cycles.use_adaptive_sampling = False; sc.view_settings.view_transform = 'Standard'; sc.render.film_transparent = True
        sc.render.threads_mode = 'FIXED'; sc.render.threads = 2; sc.render.resolution_x = sc.render.resolution_y = S; sc.render.image_settings.color_mode = 'RGBA'; sc.render.filepath = str(OUT / f'{name}_{v}.png'); bpy.ops.render.render(write_still=True)
    for o in [o for o in bpy.data.objects if o not in before]: bpy.data.objects.remove(o)

if sys.argv[1] == 'render':
    import kit_lucky as L
    want = sys.argv[2:]; both = [(n, f, d, L.E.K) for n, f, d in L.E.K.list if n in ('egg_snow', 'egg_lava')] + [(n, f, d, L.K) for n, f, d in L.K.list]
    for n, f, d, k in both:
        if want and n not in want or (OUT / f'{n}_q.png').exists(): continue
        snap(k.make(n, f, d), n, os.environ.get('VIEWS', 'fq'))
    sys.exit()

from PIL import Image, ImageDraw, ImageFont, ImageFilter
font = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s); num = json.loads(NUM.read_text())
def icon(n, k=64):
    """Наклейка: предмет по размеру значка и белый кант, как у Ui.sticker."""
    im = Image.open(OUT / f'{n}_q.png').convert('RGBA'); im = im.crop(im.getbbox()); r = (k - 8) / max(im.size); im = im.resize((round(im.width * r), round(im.height * r)), Image.LANCZOS); t = Image.new('RGBA', (k, k)); t.alpha_composite(im, ((k - im.width) // 2, (k - im.height) // 2))
    a = t.split()[3].filter(ImageFilter.MaxFilter(5)); o = Image.new('RGBA', (k, k), (255, 255, 255, 0)); o.putalpha(a); o.alpha_composite(t); return o
ROWS = (('a', 'А. Удрало'), ('b', 'Б. Подглядывает'), ('v', 'В. Наседка')); T, HEAD, TOP, IC = 310, 56, 64, 152
W = 2 * (3 * T + 0) + 20; W = min(2000, W + 100); half = W // 2; H = TOP + 3 * (HEAD + T + 24)
sh = Image.new('RGB', (W, H), '#8FB2DE'); d = ImageDraw.Draw(sh)
for i, t in enumerate(('Снежный мир', 'Лавовый мир')): d.text((i * half + 24, 12), t, font=font(34), fill='#1C2B5A')
for r, (l, t) in enumerate(ROWS):
    y = TOP + r * (HEAD + T + 24); d.rectangle((0, y, W, y + HEAD - 8), fill='#1C2B5A'); d.text((24, y + 4), t, font=font(32), fill='white')
    for i, w in enumerate(('snow', 'lava')):
        x = i * half; a, b = f'egg_{w}', f'egg_lucky_{w}_{l}'
        for j, (n, v, c) in enumerate(((a, 'f', 'обычное'), (b, 'f', 'спереди'), (b, 'q', 'в три четверти'))):
            im = Image.open(OUT / f'{n}_{v}.png').convert('RGBA').resize((T, T), Image.LANCZOS); px = x + 4 + j * (T - 34); sh.paste(im, (px, y + HEAD - 6), im); d.text((px + T / 2, y + HEAD + T - 2), c + (f', {num[n]} тр.' if j < 2 else ''), font=font(19), fill='#1C2B5A', anchor='mm')
        for j, n in enumerate((a, b)):
            im = icon(n); px = x + half - 88; py = y + HEAD + 30 + j * 130; d.rounded_rectangle((px - 6, py - 6, px + 70, py + 70), 12, fill='#4F7FC4'); sh.paste(im, (px, py), im); d.text((px + 32, py + 86), ('обычное', 'счастливое')[j], font=font(13), fill='#1C2B5A', anchor='mm')
sh.save(OUT / 'lucky_sheet.png', optimize=True); print(sh.size)
