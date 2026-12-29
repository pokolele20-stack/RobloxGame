"""Кадры препятствий без загрузки моделей в Roblox. Дорога, сани и мир один раз снимаются в облаке (сцена obst), модели подставляются здесь из out/models/kit_ob_*.
  base 1            снять дорогу мира 1 (нужны RBX_KEY_FILE, WEB, черновик)
  studio 1 [id,..]  каждый предмет с четырёх сторон (сторона игрока первая) -> out/preview/ob1_studio.jpg
  road 1 [кадр,..]  предметы на дороге по obst_plan.py -> out/preview/ob1_road.jpg
  SHOW=<папка>      класть кадры и урезанные kits.json, geo.json туда: без неё затрёт полные в out/preview
  real 1            те же кадры, но модели настоящие, из черновика места -> out/preview/ob1_real.jpg"""
import sys, json, math, pathlib, subprocess, os, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFont
root = pathlib.Path(__file__).resolve().parents[2]; out = root / os.environ.get('SHOW', 'out/preview'); models = root / 'out/models'; os.chdir(root); sys.path.insert(0, str(root / 'tools/preview'))
WORLDS = ('snow', 'pine', 'crystal', 'desert', 'candy', 'lava', 'shroom', 'space')
GROUND = ('D3E3F1', '9BE36A', 'CDB8FF', 'FFD98A', 'FFC4E6', '6B4A4A', '4E8C86', '4B4F9E'); SKY = ('8FD3FF', '7CC8FF', 'A78BFF', 'FFC98A', 'FFB3E1', 'FF8A5C', '2B3A7A', '1A1640'); FOG = ('CFEBFF', 'BDEBC8', 'D8C6FF', 'FFE6BF', 'FFE0F3', '8A3B2C', '31507A', '2B2260')
def mat(c): M = np.eye(4); M[:3, 3] = c[:3]; M[:3, :3] = np.array(c[3:12]).reshape(3, 3); return M
def comps(M): return [round(float(v), 3) for v in (*M[:3, 3], *M[:3, :3].ravel())]
def rot(x=0, y=0, z=0):
    """Как CFrame.fromEulerAnglesYXZ, в радианах."""
    c, s = math.cos, math.sin; M = np.eye(4); X = np.array([[1, 0, 0], [0, c(x), -s(x)], [0, s(x), c(x)]]); Y = np.array([[c(y), 0, s(y)], [0, 1, 0], [-s(y), 0, c(y)]]); Z = np.array([[c(z), -s(z), 0], [s(z), c(z), 0], [0, 0, 1]]); M[:3, :3] = Y @ X @ Z; return M
def move(x=0, y=0, z=0): M = np.eye(4); M[:3, 3] = (x, y, z); return M
def aim(eye, to):
    z = np.array(eye, float) - np.array(to, float); z /= np.linalg.norm(z); x = np.cross((0, 1, 0), z); x /= np.linalg.norm(x); M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2], M[:3, 3] = x, np.cross(z, x), z, eye; return M
class Shelf:
    """Предметы набора мира: сетки, места, оси."""
    def __init__(self, w):
        self.id = os.environ.get('KIT', 'kit_ob_') + WORLDS[w - 1]; d = json.loads((root / f'assets/models/{self.id}.json').read_text()); self.props, self.slots, self.clear = d['props'], d['slots'], d.get('clear', {}); self.box = json.loads((models / f'{self.id}.box.json').read_text())
    def put(self, name, M, k=1.0, rots={}, shift={}):
        q = self.props[name]; up = q.get('up', {}); memo = {}
        def world(n):
            if n in memo: return memo[n]
            p = np.array(q['nodes'][n]) * k; par = up.get(n, 'Body') if n != 'Body' else None; base = world(par) @ move(*(p - np.array(q['nodes'][par]) * k)) if par else M @ move(*p)
            memo[n] = base @ move(*shift.get(n, (0, 0, 0))) @ rot(*rots.get(n, (0, 0, 0))); return memo[n]
        L = []
        for mesh, (c, s) in self.box[name].items():
            node, slot = mesh.split('__'); T = world(node) @ move(*((np.array(c) - q['nodes'][node]) * k)); neon = slot != 'Skin'
            L.append([('t:' if neon else 'm:') + name + '/' + mesh, comps(T), [round(v * k, 3) for v in s], self.slots[slot].lstrip('#') if neon else 'FFFFFF', 0 if neon else self.clear.get(name, {}).get(node, 0), int(neon)])
        return L
def kits(names):
    """kits.json только из нужных предметов: целиком он весит 55 МБ."""
    K = {}
    for p in models.glob('kit_*.skin.json'):
        i = p.name[:-10]; f = root / f'assets/models/{i}.json'
        if f.exists():
            d = json.loads(f.read_text()); mine = names & set(d['props'])
            if mine: view = json.loads(p.read_text()); K.update({n: {'kit': d.get('look', i), 'm': view[n]} for n in mine if n in view})
    (out / 'kits.json').write_text(json.dumps(K, separators=(',', ':'))); (out / 'geo.json').write_text('{}')
def render(tag, shots):
    kits({p[0][2:].split('/')[0] for s in shots for p in s['parts'] if p[0][:2] in ('m:', 't:')}); (out / f'{tag}.json').write_text(json.dumps(shots)); r = subprocess.run(['node', 'tools/preview/render.mjs', tag], capture_output=True, text=True, env={**os.environ, 'JOBS': '1'}); print('\n'.join(l for l in (r.stdout + r.stderr).split('\n') if 'ошиб' in l or 'Error' in l))
    return [out / f"{s['name']}.png" for s in shots]
def sheet(files, names, cols, w, path):
    I = [Image.open(f).convert('RGB') for f in files]; h = round(w * I[0].height / I[0].width); S = Image.new('RGB', (w * cols, h * math.ceil(len(I) / cols))); font = ImageFont.truetype(glob.glob('/usr/share/fonts/**/DejaVuSans-Bold.ttf', recursive=True)[0], 17); g = ImageDraw.Draw(S)
    for i, (im, n) in enumerate(zip(I, names)): x, y = i % cols * w, i // cols * h; S.paste(im.resize((w, h), Image.LANCZOS), (x, y)); g.text((x + 8, y + 6), n, font=font, fill='white', stroke_width=3, stroke_fill='#22194A')
    S.save(path, quality=90); print(path); [f.unlink() for f in files]
def frames(w, take=None, real=False):
    from obst_plan import PLAN
    shelf = None if real else Shelf(w); base = json.loads((out / f'base{w}.json').read_text()); shots, put = [], {1: [], 2: [], 3: []}
    for key, scene in PLAN[w].items():
        if take and key not in take: continue
        b = base[scene['base'] - 1]; line = [mat(c) for c in b['line']]
        def at(d, x=0, y=0): f = (d + 60) / 4; i = max(0, min(len(line) - 1, round(f))); return line[i] @ move(x, y, -(d - (i * 4 - 60)))
        parts = list(b['parts'])
        for e in scene.get('hide', ()): parts = [p for p in parts if not e(p, at)]
        for name, d, x, y, r, *more in scene['put']:
            o = more[0] if more else {}; M = at(d, x, y) @ rot(*r)
            if real: put[scene['base']].append({'id': name, 'at': comps(M), 'k': o.get('k'), 'rot': o.get('rots'), 'shift': o.get('shift')})
            else: parts += shelf.put(name, M, o.get('k', 1), o.get('rots', {}), o.get('shift', {}))
        for kind, size, d, x, y, r, col, tr, neon in scene.get('extra', ()): parts.append([kind, comps(at(d, x, y) @ rot(*r)), list(size), col, tr, neon])
        for n, v in scene['eyes'].items():
            cam = [b['chase'], b['fov']] if v == 'chase' else [comps(aim(at(-v[2], v[0], v[1])[:3, 3], at(v[5], v[3], v[4])[:3, 3])), v[6]]
            shots.append({**{k: b[k] for k in ('view', 'fog', 'sky', 'clock', 'gloom', 'gui')}, 'parts': parts, 'cam': cam, 'name': f'ob{w}_{key}_{n}', 'title': scene['title'] + ('' if n == 'a' else ', ' + {'chase': 'камера игры', 'far': 'издалека', 'near': 'вблизи', 'side': 'сбоку', 'back': 'глазами пассажира'}.get(n, n))})
    return shots, put
what, w = sys.argv[1], int(sys.argv[2]); pick = sys.argv[3].split(',') if len(sys.argv) > 3 else None
if what == 'base': subprocess.run(['bash', 'out/ln.sh', f'base{w}=obst:{w}'], capture_output=True); print((out / f'base{w}.json').stat().st_size); [f.unlink() for f in out.glob(f'ob{w}_[123].png')]
elif what == 'studio':
    sh = Shelf(w); shots, names = [], []
    for name, q in sh.props.items():
        if pick and name not in pick: continue
        B = np.array([[np.array(c) - np.array(s) / 2, np.array(c) + np.array(s) / 2] for c, s in sh.box[name].values()]); lo, hi = B[:, 0].min(0), B[:, 1].max(0); c, r = (lo + hi) / 2, np.linalg.norm(hi - lo) / 2
        for i, (az, el) in enumerate(((22, 14), (90, 10), (200, 16), (-35, 48))):
            a, e = math.radians(az), math.radians(el); d = np.array([math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)]); fov = 28; W = 640 / 480; P = np.array([[x, y, z] for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]) - c; X = np.cross((0, 1, 0), d); X /= np.linalg.norm(X); Y = np.cross(d, X); t = math.tan(math.radians(fov / 2)); dist = max((np.abs(P @ X) / t / W + P @ d).max(), (np.abs(P @ Y) / t + P @ d).max()) * 1.06
            shots.append({'name': f'st_{name}_{i}', 'view': [640, 480], 'fog': FOG[w - 1], 'sky': SKY[w - 1], 'clock': 13, 'gloom': 0, 'gui': [], 'cam': [comps(aim(c + d * dist, c)), fov], 'parts': [['b', comps(move(0, lo[1] - .5 if lo[1] < -.2 else -.5, 0)), [r * 40, 1, r * 40], GROUND[w - 1], 0, 0], *sh.put(name, np.eye(4))]}); names.append(f"{name}  {q['tris']}  {q['size'][0]:.1f}x{q['size'][1]:.1f}x{q['size'][2]:.1f}" if i == 0 else ('', 'сбоку', 'сзади', 'сверху')[i])
    sheet(render(f'ob{w}_studio', shots), names, 4, 480, out / f'ob{w}_studio.jpg')
elif what == 'road': shots, _ = frames(w, pick); sheet(render(f'ob{w}_road', shots), [s['title'] for s in shots], 2, 960, out / f'ob{w}_road.jpg')
elif what == 'real':
    shots, put = frames(w, None, True); src = (root / 'tools/preview/scenes/obst.luau').read_text(); (root / 'tools/preview/scenes/_real.luau').write_text(src.replace('local real = nil --REAL', 'local real = H:JSONDecode([==[' + json.dumps([put[1], put[2], put[3]]) + ']==])')); subprocess.run(['bash', 'out/ln.sh', f'real{w}=_real:{w}'], capture_output=True); (root / 'tools/preview/scenes/_real.luau').unlink()
    from obst_plan import PLAN
    b = json.loads((out / f'real{w}.json').read_text()); n = [(k, e) for k, s in PLAN[w].items() for e in s['eyes']]
    for s, (k, e) in zip(shots, n): s['parts'] = b[PLAN[w][k]['base'] - 1]['parts']
    sheet(render(f'ob{w}_realcut', shots), [s['title'] for s in shots], 2, 960, out / f'ob{w}_real.jpg')
