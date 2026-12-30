"""Счастливые яйца на листе: слепленное, позы и движение. Движение считает сам src/client/LuckyEgg.luau (tools/test/luckywalk.luau), здесь только рисуется.
OUT=папка python3 -I tools/preview/luckysheet.py render [мир ...]      снимает обычные и счастливые яйца, SIZE точек, VIEWS f спереди q три четверти b сзади s сбоку
OUT=папка python3 -I tools/preview/luckysheet.py sheet                 лист всех восьми <OUT>/lucky_sheet.png
OUT=папка python3 -I tools/preview/luckysheet.py frames                позы из luckywalk.luau на входе -> <OUT>/<мир>_<действие>.json
OUT=папка python3 -I tools/preview/luckysheet.py film мир ...          снимает движение, moves мир ... собирает <OUT>/lucky_moves.png"""
import sys, os, json, math, pathlib
here = pathlib.Path(__file__).resolve(); sys.path.insert(0, str(here.parents[1] / 'sculpt')); OUT = pathlib.Path(os.environ['OUT']); OUT.mkdir(parents=True, exist_ok=True)
VIEWS = {'f': (0, 7), 'q': (36, 14), 'b': (205, 14), 's': (90, 6), 'c': (22, 9)}; S = int(os.environ.get('SIZE', 460))
WORLDS = ('snow', 'pine', 'crystal', 'desert', 'candy', 'lava', 'shroom', 'space'); RU = ('Снежный', 'Лесной', 'Кристальный', 'Пустынный', 'Конфетный', 'Лавовый', 'Токсичный', 'Космический')

class Shot:
    """Модель на сцене. pose(node -> [x y z, 9 чисел поворота] в осях Roblox) двигает узлы, snap рисует."""
    def __init__(self, m):
        import bpy, numpy as np
        self.np, self.bpy = np, bpy; [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]; m.objects(); self.m = m; self.obs = []
        for o in [o for o in bpy.data.objects if o.type == 'MESH']:
            o.modifiers.clear(); name = {g.index: g.name for g in o.vertex_groups}; self.obs.append((o, np.array([v.co[:] for v in o.data.vertices]), [name[v.groups[0].group] for v in o.data.vertices]))
        sc = bpy.context.scene; w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; g = w.node_tree.nodes['Background']; g.inputs[0].default_value = (.42, .57, .8, 1); g.inputs[1].default_value = .75
        sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = int(os.environ.get('SPP', 8)); sc.cycles.use_denoising = True; sc.cycles.max_bounces = 2; sc.cycles.use_adaptive_sampling = False; sc.view_settings.view_transform = 'Standard'; sc.render.film_transparent = True
        sc.render.threads_mode = 'FIXED'; sc.render.threads = 2; sc.render.use_persistent_data = True; sc.render.image_settings.color_mode = 'RGBA'; self.sc = sc; self.view = None
    def pose(self, P):
        np = self.np; C = np.array([[-1, 0, 0], [0, 0, 1], [0, 1, 0]], float)     # Roblox (x, y, z) = (-x, z, y) Blender, перестановка сама себе обратная с точностью до знака
        for o, V, B in self.obs:
            W = V.copy(); B_ = np.array(B)
            for n in set(B):
                q = P[n]; R = C.T @ np.array(q[3:]).reshape(3, 3) @ C; W[B_ == n] = (V[B_ == n] - self.m.bones[n][1]) @ R.T + C.T @ np.array(q[:3])
            o.data.vertices.foreach_set('co', W.ravel()); o.data.update()
    def snap(self, path, view, size=S, wide=9.9, c=(0, 0, 3.95)):
        from mathutils import Vector; from lib import A; bpy, sc = self.bpy, self.sc; az, el = VIEWS[view]; a, b = math.radians(az), math.radians(el); d = A(math.sin(a) * math.cos(b), -math.cos(a) * math.cos(b), math.sin(b))
        if self.view != view:
            for o in [o for o in bpy.data.objects if o.type in ('LIGHT', 'CAMERA')]: bpy.data.objects.remove(o)
            cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); cam.data.lens = 60; cam.rotation_euler = Vector((-d).tolist()).to_track_quat('-Z', 'Y').to_euler(); sc.camera = cam
            for rot, en, cl in (((.75, .1, a + .7), 3.6, (1, .97, .9)), ((1.2, 0, a - 1.4), 1.0, (.7, .82, 1))): l = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); l.data.energy = en; l.data.color = cl; l.data.angle = .02; l.rotation_euler = rot; sc.collection.objects.link(l)
            self.view = view
        sc.camera.location = A(*c) + d * 33; sc.camera.data.sensor_width = wide / 33 * 60 * 1.07; sc.render.resolution_x = sc.render.resolution_y = size; sc.render.filepath = str(path); bpy.ops.render.render(write_still=True)

def sculpt(world, lucky=True):
    import kit_lucky as L; from split import split
    k, n = (L.K, f'egg_lucky_{world}') if lucky else (L.E.K, f'egg_{world}'); _, f, d = next(x for x in k.list if x[0] == n); m = k.make(n, f, d); split(m); return m

if sys.argv[1] == 'render':
    NUM = OUT / 'tris.json'
    for w in sys.argv[2:] or WORLDS:
        for lucky in (False, True):
            n = ('egg_lucky_' if lucky else 'egg_') + w; views = [v for v in (os.environ.get('VIEWS', 'fq') if lucky else os.environ.get('PLAIN', 'fq')) if not (OUT / f'{n}_{v}.png').exists()]
            if not views: continue
            s = Shot(sculpt(w, lucky)); num = json.loads(NUM.read_text()) if NUM.exists() else {}; num[n] = sum(s.m.tris); NUM.write_text(json.dumps(num)); print('TRIS', n, num[n], flush=True); step = OUT / f'{w}_step.json'
            if lucky and step.exists(): s.pose(json.loads(step.read_text())[0])
            for v in views: s.snap(OUT / f'{n}_{v}.png', v)
    sys.exit()
MOVES = (('stand', 'c', 'Стоит и переминается'), ('notice', 'c', 'Заметило, подпрыгнуло'), ('run', 'f', 'Удирает, спереди'), ('run', 's', 'Удирает, сбоку'), ('caught', 'c', 'Поймано'), ('sit', 'q', 'Садится в гнездо'))
if sys.argv[1] == 'frames':
    got = {}
    for line in sys.stdin: w, act, q = line.split(' ', 2); got.setdefault((w, act), []).append(json.loads(q))
    for (w, act), q in got.items(): (OUT / f'{w}_{act}.json').write_text(json.dumps(q))
    for w, act, i in (('lava', 'run', 2), ('snow', 'stand', 0)): (OUT / f'{w}_step.json').write_text(json.dumps([got[w, act][i]]))     # для листа: лавовое на бегу, снежное тормозит плугом
    sys.exit()
if sys.argv[1] == 'film':
    (OUT / 'film').mkdir(exist_ok=True)
    for w in sys.argv[2:]:
        s = Shot(sculpt(w))
        for act, v, _ in MOVES:
            for i, P in enumerate(json.loads((OUT / f'{w}_{act}.json').read_text())):
                f = OUT / 'film' / f'{w}_{act}_{v}{i}.png'
                if not f.exists(): s.pose(P); s.snap(f, v, S, 11.6, (.6, 0, 3.9) if act == 'caught' else (0, 0, 4.7))
        print('FILM', w, flush=True)
    sys.exit()

from PIL import Image, ImageDraw, ImageFont, ImageFilter
font = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s)
def icon(n, k=64):
    """Наклейка: предмет по размеру значка и белый кант, как у Ui.sticker."""
    im = Image.open(OUT / f'{n}_q.png').convert('RGBA'); im = im.crop(im.getbbox()); r = (k - 8) / max(im.size); im = im.resize((round(im.width * r), round(im.height * r)), Image.LANCZOS); t = Image.new('RGBA', (k, k)); t.alpha_composite(im, ((k - im.width) // 2, (k - im.height) // 2))
    a = t.split()[3].filter(ImageFilter.MaxFilter(5)); o = Image.new('RGBA', (k, k), (255, 255, 255, 0)); o.putalpha(a); o.alpha_composite(t); return o
if sys.argv[1] == 'moves':
    T, N, W = 236, 8, sys.argv[2:]; H = T + 34; sh = Image.new('RGB', (T * N, len(W) * (len(MOVES) * H + 46)), '#8FB2DE'); d = ImageDraw.Draw(sh); y = 0; k = T / 11.6 / 1.07     # точек в одном stud
    for w in W:
        d.rectangle((0, y, T * N, y + 40), fill='#1C2B5A'); d.text((14, y + 4), RU[WORLDS.index(w)], font=font(28), fill='white'); y += 46
        for act, v, name in MOVES:
            Q = json.loads((OUT / f'{w}_{act}.json').read_text()); d.text((14, y + 2), name, font=font(20), fill='#1C2B5A')
            for i, P in enumerate(Q):
                x, base = i * T, y + 22 + T / 2 + 4.7 * k     # пол под яйцом
                if v == 's':     # отметки на земле через stud: ступня, которая стоит, едет вместе с ними
                    d.line((x, base + 2, x + T, base + 2), fill='#5F86BC', width=3)
                    for q in range(-8, 9):
                        u = x + T / 2 + (q * 2 + P['d'] % 2) * k
                        if x < u < x + T: d.line((u, base, u, base + 9), fill='#1C2B5A', width=3)
                im = Image.open(OUT / 'film' / f'{w}_{act}_{v}{i}.png').convert('RGBA').resize((T, T), Image.LANCZOS); sh.paste(im, (x, y + 22), im); d.text((x + T - 8, y + H - 10), f"{P['t']:.2f} с", font=font(14), fill='#1C2B5A', anchor='rm')
            y += H
    sh.save(OUT / 'lucky_moves.png', optimize=True); print(sh.size); sys.exit()
num = json.loads((OUT / 'tris.json').read_text())
T, HEAD, half = 310, 48, 990; ROW = HEAD + T + 24; sh = Image.new('RGB', (half * 2, 4 * ROW), '#8FB2DE'); d = ImageDraw.Draw(sh)
for i, w in enumerate(WORLDS):
    x, y = i % 2 * half, i // 2 * ROW; a, b = f'egg_{w}', f'egg_lucky_{w}'; d.rectangle((x, y, x + half - 6, y + HEAD - 8), fill='#1C2B5A'); d.text((x + 20, y + 3), RU[i], font=font(28), fill='white')
    for j, (n, v, c) in enumerate(((a, 'f', 'обычное'), (b, 'f', 'спереди'), (b, 'q', 'в три четверти'))):
        im = Image.open(OUT / f'{n}_{v}.png').convert('RGBA').resize((T, T), Image.LANCZOS); px = x + 4 + j * (T - 34); sh.paste(im, (px, y + HEAD - 6), im); d.text((px + T / 2, y + HEAD + T - 2), c + (f', {num[n]} тр.' if j < 2 else ''), font=font(19), fill='#1C2B5A', anchor='mm')
    for j, n in enumerate((a, b)): im = icon(n); px = x + half - 94; py = y + HEAD + 30 + j * 130; d.rounded_rectangle((px - 6, py - 6, px + 70, py + 70), 12, fill='#4F7FC4'); sh.paste(im, (px, py), im); d.text((px + 32, py + 86), ('обычное', 'счастливое')[j], font=font(13), fill='#1C2B5A', anchor='mm')
sh.save(OUT / 'lucky_sheet.png', optimize=True); print(sh.size)
