"""Картинки пропусков и товаров: python3 -I tools/promo/items.py [Имя ...] [s]  -> out/promo/items/<Имя>.png, 512x512.
Предмет из моделей игры на однотонном фоне, всё важное внутри круга: Roblox обрезает картинку пропуска по кругу."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from stage import *
from PIL import Image, ImageFilter
import bmesh
(out / 'items').mkdir(exist_ok=True)
RUN, IDLE, JOY, ROAR = [((m, 3, ''),) for m in ('run', 'idle', 'joy', 'roar')]

def lathe(prof, color, at=(0, 0, 0), R=np.eye(3), n=28, **k):
    """Тело вращения вокруг Y: prof = [(радиус, высота)] снизу вверх."""
    V = [(r * math.sin(t), y, -r * math.cos(t)) for r, y in prof for t in np.linspace(0, 2 * math.pi, n, endpoint=False)]
    F = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(prof) - 1) for j in range(n)]
    return solid(V, F, color, at, R, **k)
def tube(path, r, color, n=12, **k):
    """Трубка по точкам; r число или список, color строка или функция от номера отрезка."""
    P = np.array(path, float); r = np.broadcast_to(r, len(P)); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); u = np.cross(T[0], (.3, 1, .2)); rings = []
    for p, t, q in zip(P, T, r): u = u - t * (u @ t); u /= np.linalg.norm(u); v = np.cross(t, u); rings.append([p + q * (u * math.cos(a) + v * math.sin(a)) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)])
    for i in range(len(P) - 1): solid(rings[i] + rings[i + 1], [(j, (j + 1) % n, n + (j + 1) % n, n + j)[::-1] for j in range(n)], color(i) if callable(color) else color, smooth=True, **k)
    for q, end in ((rings[0], 0), (rings[-1], -1)): solid(q, [tuple(range(n))], color(end) if callable(color) else color, **k)
def coins(c, s, n, k=.5, seed=2):
    """Горка монет: полулежат, верхние ближе к середине."""
    rnd = np.random.default_rng(seed)
    for i in range(n): f = i / n; a = i * 2.4; q = (1 - f) ** .6; prop('coin', (c[0] + math.cos(a) * s[0] * q * rnd.uniform(.5, 1), c[1] + s[1] * f, c[2] + math.sin(a) * s[2] * q * rnd.uniform(.5, 1)), rnd.uniform(0, 360), k, pitch=rnd.uniform(50, 110), roll=rnd.uniform(-20, 20), glow=.5)
def crack(objs, y):
    """Скорлупа: всё выше y срезано по граням."""
    for o in objs:
        m = bmesh.new(); m.from_mesh(o.data); bmesh.ops.delete(m, geom=[f for f in m.faces if min(v.co.z for v in f.verts) > y], context='FACES'); m.to_mesh(o.data); m.free()

def SpeedX2(): prop('mill_4', (0, 0, 0), 34, 1); beast('storm_wolf', (0, 1.6, 0), 34, 6.4, RUN, 1.52); return '#35b6ff'
def CoinsX2(): prop('coin', (1.7, 0, .8), 22, 1.6, glow=.4, roll=8); prop('coin', (-1.9, -.7, -1), -16, 1.6, glow=.4, roll=-10); return '#7a3cf0'
def PackLeader(): beast('storm_wolf', (4.4, 0, 0), -16, 8, IDLE, 1.2); beast('sun_lion', (-4.6, 0, -.5), 16, 8, IDLE, 1.6); return '#ff7a2f'
def Vip():
    rider((0, 3.4, 0), 10, 2, big=1.3, face='smile', arms=((-168, 0, -26), (-20, 0, 16)), head=(4, 0, -4), legs=(0, 0), shirt='#4b35c9', trousers='#2b2358'); prop('flag_gold', (5.2, 0, 1), 0, 1); return '#e8344e'
def Nests():
    for n, x, z, y in (('egg_crystal', 5.6, 1, 14), ('egg_lava', -5.6, 1, -14), ('egg_candy', 0, -5, 0)): prop('nest', (x, 0, z), y * 5, 1); prop(n, (x, .8, z), y, 1.05, glow=1.6)
    return '#22b8a6'
def Magnet():
    P = [(-2.2, 4, 0), (-2.2, 2, 0)] + [(2.2 * math.cos(t), 2.2 * math.sin(t), 0) for t in np.linspace(math.pi, 2 * math.pi, 16)] + [(2.2, 2, 0), (2.2, 4, 0)]; A = rot(0, 24, -16)
    for s in (0, 1): tube([A @ np.array(p) for p in P], .95, '#e02f3c', 20) if s == 0 else [tube([A @ np.array((x, y, 0)) for y in (3.9, 5.2)], .97, '#f4f4f4', 20) for x in (-2.2, 2.2)]
    for x, y, z, k in ((-3.6, 7.4, -1, .5), (.6, 8.4, 0, .62), (4.4, 6.6, -1, .5)): prop('coin', (x, y, z), 20, k, glow=.4, roll=x * 5)
    return '#2f7bff'
def Drakkar(): prop('sled_drakkar', (0, 0, 0), -38, 1); return '#ffc23a'
def Lucky(): beast('frost_jerboa', (0, 0, 0), 14, 6, JOY, 1.1, look='gold'); return '#36c25a'
def StarterPack(): beast('hoop_cobra', (.6, 0, 2), -20, 9, (), 1.2); prop('potion_speed', (-4.4, 0, -4), 0, 1.1, glow=1.4); prop('potion_coins', (-1.4, 0, -5.4), 20, 1.1, glow=1.4); return '#3e8cf0'
def PhoenixPack(): beast('shatter_bull', (0, 0, 0), -26, 9, (), 1, glow=.5); return '#e8502e'
def DomePack(): beast('prism_ceratops', (0, 0, 0), -24, 10, (), 1, glow=.5); return '#5a3fd0'
def TrackReroll(): prop('sign', (0, 0, 0), 14, 1); return '#3fa9ff'
def Lasso():
    T = np.linspace(0, 1, 90); tube([(3.0 * math.cos(a) * 1.15, 4.8 + 2.3 * math.sin(a), .5 * math.sin(a * 2)) for a in np.linspace(-math.pi / 2, 3 * math.pi / 2, 60)], .3, lambda i: '#e0a65a' if i % 4 < 2 else '#b9793a')
    for j in range(4): tube([(2.5 * math.cos(a) * (1 - .04 * j), -.3 + .62 * j, 2.5 * math.sin(a) * (1 - .04 * j)) for a in np.linspace(0, 2 * math.pi, 50)], .34, lambda i: '#e0a65a' if i % 4 < 2 else '#b9793a')
    return '#27b36b'
def TrainHour():
    A = rot(-8, 16, 0); w = lambda *p: A @ np.array(p, float); D = A @ rot(90)
    lathe([(0, -.6), (4.2, -.6), (4.5, -.3), (4.5, .5), (4.1, .8), (3.8, .5), (0, .5)][::-1], '#c6473a', D @ np.array((0, 0, 0.)), D, 40); lathe([(0, -.62), (3.8, -.62)], '#fff6e2', (0, 0, 0), D, 40)
    for a in range(0, 360, 30): box((.34, .12, .9 if a % 90 == 0 else .5), '#5b3a26', A @ np.array((3.1 * math.sin(math.radians(a)), 3.1 * math.cos(math.radians(a)), -.68)), A @ rot(0, 0, -a) @ rot(90), 0)
    for a, l, q in ((0, 2.7, .42), (90, 1.9, .5)): box((q, l, .14), '#33241a', A @ np.array((0, 0, -.78)), A @ rot(0, 0, -a), .03, off=(0, l / 2 - .3, 0))
    for x in (-1, 1): solid(*ball(1.15), '#ffc23a', w(x * 2.7, 4.3, 0), smooth=True); box((.8, 1.6, .8), '#8a3a2e', w(x * 2.4, -4.6, 0), A @ rot(0, 0, x * 24), .1)
    beast('frost_jerboa', (-5.2, -5.3, -2.5), 10, 5.2, RUN, 1.3); return '#ff8f3f'
def ball(r, n=20):
    V = [(r * math.sin(b) * math.sin(a), r * math.cos(b), -r * math.sin(b) * math.cos(a)) for b in np.linspace(math.pi, 0, n // 2 + 1) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)]; return V, [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(n // 2) for j in range(n)]
def CoinsS():
    P = [(0, 5.6 - .55 * i, 0) for i in range(9)] + [(-1.7 * (1 - math.cos(a)) , 1.2 - 1.7 * math.sin(a), 0) for a in np.linspace(.2, math.pi / 2, 6)] + [(-1.7 - .6 * i, -.5, 0) for i in range(1, 6)]; n = len(P); A = rot(0, 24, 4)
    P = [A @ np.array(p) for p in P]; tube(P + [P[-1] + A @ np.array((-x, 0, 0)) for x in (.5, .85, 1.0)], [1.75] * 3 + [1.6] * (n - 3) + [1.35, .8, .1], lambda i: '#fff4e0' if i < 2 else '#e8483f' if i > n - 3 or 9 <= i % n <= 12 else ('#2f6fd0' if (i // 2) % 2 else '#4f9bf0'), 22)
    coins(A @ np.array((0, 5.4, 0)), (1.2, 1.7, 1.2), 9, .5); return '#35b8c9'
def CoinsM():
    lathe([(0, 0), (2.7, 0), (3.5, 5.6), (3.2, 5.6), (3.1, 4.6), (0, 4.6)], '#a86a3a'); [lathe([(q, y - .32), (q + .14, y - .28), (q + .18, y + .28), (q + .04, y + .32)], '#59636f') for q, y in ((2.86, .9), (3.4, 4.6))]
    for a in range(0, 360, 24): t = math.radians(a); box((.1, 5.4, .1), '#7c4a26', (3.12 * math.sin(t), 2.8, -3.12 * math.cos(t)), rot(0, -a) @ rot(-8), 0)
    coins((0, 4.7, 0), (2.1, 2.3, 2.1), 26, .62); return '#4a7dff'
def CoinsL(): prop('sled_start', (0, 0, 0), -34, 1); s = seat('sled_start'); coins(rot(0, -34) @ (s + (0, .2, .6)), (2.6, 3.4, 2.6), 46, .62); return '#e0407a'
def Potions():
    for i in range(6): prop('potion_speed' if i % 2 == 0 else 'potion_coins', ((i % 3 - 1) * 3.4 + (.0 if i < 3 else .0), 0, 2.4 if i < 3 else -1.6), i * 40, 1.1, glow=1.4)
    return '#8b46e8'
def YetiEvent():
    def e(W): turn(W, 'Jaw', x=-22); turn(W, 'Head', x=-2, y=8)
    beast('yeti_king', (0, 0, 0), 0, 16, ROAR, 1.3, edit=e); return '#ff5a3c', (0, .6, .72)
def bo(yaw=0, h=16, wave=1.0, tree=True):
    """Большой Бо с рябиной на плече: улыбка (углы из FACE в src/client/Bo.luau), wave: насколько поднята правая рука."""
    def e(W):
        for n, x, y, z in (('LipL', 0, 0, -6), ('BrowL', 4, 0, 6), ('LidL', 6, 0, 0), ('LowL', 22, 0, 0)): turn(W, n, x, y, z); turn(W, n[:-1] + 'R', x, -y, -z)
        turn(W, 'Chest', 2 * wave, -5 * wave, 3 * wave); turn(W, 'Neck', z=-3 * wave); turn(W, 'ArmR1', 14 * wave, 8 * wave, 44 * wave); turn(W, 'ArmR2', 26 * wave, 0, 96 * wave); turn(W, 'ArmR3', -14 * wave, 0, -6 * wave); keep.update(W)
    keep = {}; res = beast('big_bo', (0, 0, 0), yaw, h, IDLE, 1.3, edit=e); k = h / json.loads((root / 'assets/models/big_bo.json').read_text())['core'][1]; home = json.loads((root / 'out/models/big_bo.skin.json').read_text())['bones']['Chest']
    if not tree: return res
    # Рябина вылеплена в координатах Бо и держится за грудь.
    c = keep['Chest']; R, A = np.array(c[3:]).reshape(3, 3), rot(0, yaw); g = json.loads((root / 'out/models/bo_rowan.skin.json').read_text()); colors = pal['bo_rowan:normal']['colors']
    for m in g['meshes'].values(): P, N = [np.array(m[q]).reshape(-1, 3) for q in 'pn']; res.append(mesh('rowan', ((P - home) @ R.T + c[:3]) * k @ A.T, N @ R.T @ A.T, np.array([ramp(colors[a], b) for a, b in zip(m['c'], m['s'])]), material('skin')))
    return res
def Revive(): bo(-8); return '#28b0f0', (0, .5, .92)
def SkipHatch():
    prop('nest', (0, 0, 0), 20, 1.1); crack(prop('egg_snow', (0, .8, 0), 0, 1.25, glow=1.4), 4.4); beast('frost_jerboa', (0, 2.4, 0), 10, 5.4, JOY, 1.1); return '#ffb52e'

def rope(path, r=.3): tube(path, r, lambda i: '#e0a65a' if i % 4 < 2 else '#b9793a')
def Pull50():
    beast('storm_wolf', (-4.3, 0, -1.6), 10, 7.4, RUN, 1.34); beast('snow_markhor', (4.3, 0, -1.6), -10, 7.4, RUN, 1.5); beast('sun_lion', (0, 0, 2.2), 0, 9, RUN, 1.42)
    P = [(-7.6, 6.2, 8), (-7.3, 4.6, 3), (-6.6, 3.6, -2), (-5, 3.2, -4.6), (-2.6, 2.9, -4.6), (0, 2.8, -4), (2.6, 2.9, -4.6), (5, 3.2, -4.6), (6.6, 3.6, -2), (7.3, 4.6, 3), (7.6, 6.2, 8)]
    rope(smooth(P, 90), .46); return '#36a852'
def smooth(P, n):
    P = np.array([P[0]] + list(P) + [P[-1]], float); o = []
    for u in np.linspace(0, len(P) - 3.001, n): i = int(u); t = u - i; a, b, c, d = P[i:i + 4]; o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return o
def Pull100():
    def e(W):
        for s, k in (('L', 1), ('R', -1)): turn(W, f'Arm{s}1', x=-77, z=k * 8); turn(W, f'Arm{s}2', x=-16)
        turn(W, 'Head', x=-8)
    beast('yeti_king', (0, 0, 6), 0, 17, ROAR, 1.3, edit=e)
    box((19, 8, 8), '#8fdcff', (0, 5.2, -4), bevel=.5, rough=.25); box((19.4, 1.1, 8.4), '#ffffff', (0, 9.4, -4), bevel=.4, rough=.9)
    for x in (-7, 7): box((1.4, 1.2, 12), '#8a5a34', (x, .6, -4.6), bevel=.2)
    for x in (-4, 4): tube([(x, 1.4, -8.2), (x, 10.2, -8.4), (x, 10.2, .4)], .4, '#d8362f', 10)
    return '#4b35c9'

INK = (58, 40, 30)
def make(name, small):
    start(('#ffffff', '#ffffff'), sun=(44, -34), power=3.3, warm='#fff4e0', fill=.85); bg = globals()[name](); bg, crop = (bg if isinstance(bg, tuple) else (bg, None)); crop = None if isinstance(crop, str) else crop
    light('AREA', (-20, 16, 22), 2600, '#cfe4ff', (0, 4, 0), 10); bpy.context.view_layer.update()
    P = np.concatenate([np.array([o.matrix_world @ v.co for v in o.data.vertices]) for o in bpy.data.objects if o.type == 'MESH' and len(o.data.vertices)]); P = np.stack([-P[:, 0], P[:, 2], P[:, 1]], 1)      # назад в координаты Roblox
    d = np.array((-.12, .3, -1.)); d /= np.linalg.norm(d); f = -d; x = np.cross(f, (0, 1, 0)); x /= np.linalg.norm(x); y = np.cross(x, f); fov = 24; h = math.tan(math.radians(fov / 2)); sc = bpy.context.scene; sc.render.film_transparent = True; sc.render.image_settings.color_mode = 'RGBA'
    to, far = P.mean(0), 60
    for _ in range(12):      # камера подбирается так, чтобы предмет в перспективе встал по центру круга
        e = to + d * far; z = (P - e) @ f; q = np.stack([(P - e) @ x / z, (P - e) @ y / z], 1) / h; lo, hi = q.min(0), q.max(0); c, r = (lo + hi) / 2, np.linalg.norm(q - (lo + hi) / 2, axis=1).max() * .5 + (hi - lo).max() * .25
        if crop: c, r = lo + (hi - lo) * (.5 + crop[0], crop[1]), r * crop[2]
        to = to + (x * c[0] + y * c[1]) * far * h; far *= r / .93
    f = shoot(f'items/{name}', to + d * far, to, fov, (1024, 1024), 64, small, bloom=0)
    im = Image.open(f).convert('RGBA'); s = im.width; k = s / 1024; a = im.split()[3]; edge = a.point(lambda v: 255 if v > 90 else 0).filter(ImageFilter.MaxFilter(int(10 * k) | 1)).filter(ImageFilter.GaussianBlur(1.6 * k)); full = Image.new('RGBA', im.size, bg)
    low = Image.new('L', im.size); low.paste(edge, (0, int(16 * k))); full.paste(tuple(int(v * .62) for v in Image.new('RGB', (1, 1), bg).getpixel((0, 0))), mask=low); full.paste(INK, mask=edge); full.alpha_composite(im); full.convert('RGB').resize((512, 512) if not small else (300, 300), 3).save(f); print(f)

if __name__ == '__main__':
    a = sys.argv[1:]; small = 's' in a; names = [x for x in a if x != 's'] or [n for n in list(globals()) if n[0].isupper() and n in 'SpeedX2 CoinsX2 PackLeader Vip Nests Magnet Drakkar Lucky StarterPack PhoenixPack DomePack TrackReroll Lasso TrainHour CoinsS CoinsM CoinsL Potions YetiEvent Revive SkipHatch Pull50 Pull100'.split()]
    for n in names: make(n, small)
