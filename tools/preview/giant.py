"""Великан без облака и Studio: настоящий Giants.luau и файл великана исполняются в luau CLI, здесь только рисуются. Секунды вместо минут.
python3 -I tools/preview/giant.py snow|snow2 [dodge|hit|still] [вид: game|side|near|front|top|back|left] [кадров в секунду] [от,до в секундах от удара]
Лист: out/giant_<мир>_<режим>_<вид>.jpg. В отчёте: насколько тело уходит под землю или висит, рывки, самое близкое к саням место, когда сетка пересекла сани или упряжку.
game это камера заезда вместе с поправками великана, PHONE=1 даёт пропорции телефона. SPEED: скорость саней, WIDE: ширина кадра, FOV, SHIFT: сдвиг неподвижной камеры вдоль дороги.
SIDE=right: удар с другой стороны (dice[1] > 0,5). Окончательный вид всё равно смотри сценой giant (shoot.sh): там свет, земля, частицы и камера игры."""
import sys, json, re, pathlib, subprocess, os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont
root = pathlib.Path(__file__).resolve().parents[2]; a = sys.argv[1:] + [''] * 5
file = a[0] or 'snow'; zone, act, mode, view, fps = file.rstrip('2'), 2 if file.endswith('2') else 1, a[1] or 'dodge', a[2] or 'side', int(a[3] or 8); lo, hi = map(float, (a[4] or '-5,5.2').split(',')); speed = float(os.environ.get('SPEED', 95))
src = {p.stem: p.read_text() for p in [*(root / 'src/shared').glob('*.luau'), root / 'src/client/Giants.luau', *(root / f'src/client/{n}.luau' for n in ('Thread', 'Goo', 'Breeze', 'Art')), *(root / 'src/client/giants').glob('*.luau')] if p.stem not in ('Net', 'L10n')}
ids = [m for z in (root / 'src/client/giants').glob('*.luau') for m in re.findall(r'id = "(\w+)"', z.read_text())] + ['giant_goo']; rigs = []
for i in ids:
    j = json.loads((root / f'assets/models/{i}.json').read_text()); names = list(j['nodes']); order = []
    def add(n):
        if n not in order: (add(j['nodes'][n]['parent']) if 'parent' in j['nodes'][n] else 0); order.append(n)
    [add(n) for n in names]
    rigs.append('%s = { height = %s, nodes = { %s } }' % (i, j['core'][1], ', '.join('{ "%s", %d, %s }' % (n, order.index(j['nodes'][n]['parent']) + 1 if 'parent' in j['nodes'][n] else 0, ', '.join(map(str, j['nodes'][n]['pivot']))) for n in order)))
clean = lambda s: re.sub(r'(?<![\w.])(Balance|Track|Sim|Zones|PetData|Eggs|Weather|Journey|Merchant|Strike|Giants|Rig|Make|Thread|Goo|Breeze)\.([A-Z][A-Z_]*[a-z]\w*)(?=\??\s*[,)}=\n]| \|)', 'any', re.sub(r'^\s*export type', 'type', s, flags=re.M))
head = (root / 'tools/preview/giant.luau').read_text().replace('--RIG', '{ ' + ', '.join(rigs) + ' }').replace('--SIDE', repr(os.environ.get('SIDE', '')).replace("'", '"') + f', {act}').replace('--ARGS', f'"{zone}", "{mode}", {speed}, {fps}')
top, tail = head.split('-- ---------- клиентские соседи ----------')
code = 'local __m, __c = {}, {}\n' + top + '\n'.join(f'__m["{n}"] = function()\n{clean(s)}\nend' for n, s in src.items()) + '\n' + tail
f = root / f'out/giant_{file}.luau'; f.parent.mkdir(exist_ok=True); f.write_text(code)
r = subprocess.run([os.environ.get('LUAU', str(pathlib.Path('/root/lt/luau'))), str(f)], capture_output=True, text=True)
lines = r.stdout.splitlines(); frames = [l.split('\t') for l in lines if l.startswith('К\t')]; print(*[l for l in lines if not l.startswith('К\t')], r.stderr[:1500], sep='\n')
if not frames: sys.exit('нет кадров')
me = re.search(r'id = "(giant_\w+)"', (root / f'src/client/giants/{zone}.luau').read_text())[1]; sk = json.loads((root / f'out/models/{me}.skin.json').read_text()); spec = json.loads((root / f'assets/models/{me}.json').read_text()); slots = list(spec['slots'].values())
bn = list(sk['bones']); order = []
def add(n):
    if n not in order: (add(spec['nodes'][n]['parent']) if 'parent' in spec['nodes'][n] else 0); order.append(n)
[add(n) for n in spec['nodes']]; at = [order.index(n) for n in bn]; home = np.array([sk['bones'][n] for n in bn])
P = np.concatenate([np.array(m['p']).reshape(-1, 3) for m in sk['meshes'].values()]); B = np.concatenate([np.array(m['b']).reshape(-1, 4) for m in sk['meshes'].values()]); W = np.concatenate([np.array(m['w']).reshape(-1, 4) for m in sk['meshes'].values()]); W = W / W.sum(1, keepdims=True)
Cc = np.concatenate([np.array(m['c'])[::3] for m in sk['meshes'].values()]); S = np.concatenate([np.array(m['s']).reshape(-1, 3).mean(1) for m in sk['meshes'].values()])
rgb = np.array([[int(h[i:i + 2], 16) for i in (1, 3, 5)] for h in slots], float)[Cc] * (.62 + .5 * S)[:, None]
apart = np.isin(B[:, 0], [i for i, n in enumerate(bn) if 'parent' not in spec['nodes'][n] and n != 'Body'])      # сугробы и волны отдельно от тела
def skin(fr):
    R = np.array([[float(x) for x in q.split(',')] for q in fr[2].split(';')])[at]; k = float(fr[1].split()[6]); M = R[:, 3:].reshape(-1, 3, 3); T = R[:, :3]
    L = P[:, None] * k - home[B] * k; return (((M[B] @ L[..., None])[..., 0] + T[B]) * W[..., None]).sum(1)
def ball(n=8, m=12):
    g = lambda i, j: (math.sin(math.pi * i / n) * math.cos(2 * math.pi * j / m) / 2, -math.cos(math.pi * i / n) / 2, math.sin(math.pi * i / n) * math.sin(2 * math.pi * j / m) / 2); T = []
    for i in range(n):
        for j in range(m): a, b, c, d = g(i, j), g(i + 1, j), g(i + 1, j + 1), g(i, j + 1); T += [(a, b, c), (a, c, d)]
    return np.array(T)
def cyl(m=12):
    T = []; g = lambda x, j: (x, math.cos(2 * math.pi * j / m) / 2, math.sin(2 * math.pi * j / m) / 2)
    for j in range(m): a, b, c, d = g(-.5, j), g(.5, j), g(.5, j + 1), g(-.5, j + 1); T += [(a, b, c), (a, c, d), ((-.5, 0, 0), a, d), ((.5, 0, 0), c, b)]
    return np.array(T)
def block():
    T = []
    for k in range(3):
        for sg in (-.5, .5):
            q = []
            for u, v in ((-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5)): p = [0, 0, 0]; p[k] = sg; p[(k + 1) % 3] = u; p[(k + 2) % 3] = v; q.append(tuple(p))
            q = q if sg > 0 else q[::-1]; T += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]
    return np.array(T)
def shard(): A_, B__, C_, D_, E_ = (-.5, -.5, -.5), (.5, -.5, -.5), (.5, -.5, .5), (-.5, -.5, .5), (.5, .5, -.5); return np.array([(A_, E_, B__), (B__, E_, C_), (C_, E_, D_), (D_, E_, A_), (A_, B__, C_), (A_, C_, D_)])
FORM = {'Ball': ball(), 'Cylinder': cyl(), 'Block': block(), 'Shard': shard()}; KIN = {}
def other(i):
    if i not in KIN:
        k, e = json.loads((root / f'out/models/{i}.skin.json').read_text()), json.loads((root / f'assets/models/{i}.json').read_text()); o = []
        def ad(n):
            if n not in o: (ad(e['nodes'][n]['parent']) if 'parent' in e['nodes'][n] else 0); o.append(n)
        [ad(n) for n in e['nodes']]; ms = k['meshes'].values(); cat = lambda c, w: np.concatenate([np.array(m[c]).reshape(-1, w) for m in ms]); w = cat('w', 4)
        KIN[i] = (cat('p', 3), cat('b', 4), w / w.sum(1, keepdims=True), np.array([[int(h[q:q + 2], 16) for q in (1, 3, 5)] for h in e['slots'].values()], float)[np.concatenate([np.array(m['c'])[::3] for m in ms])] * (.62 + .5 * cat('s', 3).mean(1))[:, None], [o.index(n) for n in k['bones']], np.array(list(k['bones'].values())))
    return KIN[i]
def extra(fr):      # детали и чужие сетки: треугольники, цвет, светится ли
    T, C_, N = [np.zeros((0, 3, 3))], [np.zeros((0, 3))], [np.zeros(0, bool)]
    for b in filter(None, fr[3].split(';')):
        q = b.split(',')
        if float(q[1]) < .4 or float(q[16]) > .05: continue
        n = [float(g) for g in q[:15]]; t = FORM[q[17]] * np.array(n[:3]); t = t @ np.array(n[6:15]).reshape(3, 3).T + np.array(n[3:6]); T.append(t); C_.append(np.tile([int(q[15][:2], 16), int(q[15][2:4], 16), int(q[15][4:], 16)], (len(t), 1))); N.append(np.full(len(t), q[18] == 'Neon'))
    for r in filter(None, fr[6].split('#') if len(fr) > 6 else []):
        i, k, rows = r.split('|'); k = float(k); p, b_, w, c, at_, h = other(i); R = np.array([[float(x) for x in q.split(',')] for q in rows.split(';')])[at_]; M = R[:, 3:].reshape(-1, 3, 3); L = p[:, None] * k - h[b_] * k
        T.append((((M[b_] @ L[..., None])[..., 0] + R[:, :3][b_]) * w[..., None]).sum(1).reshape(-1, 3, 3)); C_.append(c); N.append(np.full(len(c), i == 'giant_goo'))
    return np.concatenate(T), np.concatenate(C_), np.concatenate(N)
info = [l for l in lines if l.startswith('ВСТРЕЧА')][0].split('\t'); D = float(info[1]) + float(os.environ.get('SHIFT', 0)); H = 27.5
floor = lambda x: np.where(np.abs(x) < 28, .05, np.where(np.abs(x) < 31.5, 1.4, -2.4))
def cam(fr):
    g = fr[1].split(); far, sd = float(g[8]) - 17, int(g[9])      # великан стоит дальше или слева: камера вместе с ним
    if view in ('game', 'sled'): q = [float(x) for x in g[10:17]]; return (q[1], q[2], -q[0]), (q[4], q[5], -q[3]), q[6]
    eye, to, fov = _cam(fr); fov = float(os.environ.get('FOV', fov))
    return (eye[0] * sd, eye[1], eye[2] - far), (to[0] * sd, to[1], to[2] - far), fov
def _cam(fr):
    d, x, y = (float(q) for q in fr[1].split()[3:6])
    if view == 'side': return (-62, 34, -(D - 88)), (38, 18, -(D + 14)), 50
    if view == 'near': return (14, 26, -(D - 62)), (76, 19, -(D + 14)), 48
    if view == 'left': return (14, 26, -(D - 78)), (-60, 22, -(D + 17)), 50      # там, где он показывается впереди слева
    if view == 'front': return (-40, 24, -(D + 20)), (60, 20, -(D + 17)), 60
    if view == 'back': return (150, 45, -(D + 90)), (40, 12, -(D + 17)), 50
    if view == 'top': return (30, 190, -(D + 12)), (30.1, 0, -(D + 17)), 50
    raise SystemExit('нет вида ' + view)
ZC = re.search(r'id = "%s".*?ground = c\("(\w+)"\), side = c\("(\w+)"\), edge = c\("(\w+)"\), sky = c\("(\w+)"' % zone, src['Zones']).groups(); mixc = lambda a, k: tuple(int(int(a[i:i + 2], 16) * k) for i in (0, 2, 4))
wide = int(os.environ.get('WIDE', 480)); tall = wide * 390 // 844 if os.environ.get('PHONE') else wide * 9 // 16; light = np.array([-.35, .8, .5]); light /= np.linalg.norm(light)
# Глубина по точкам: сортировка треугольников целиком пускала брюшко сквозь щёки.
def solid(im, s, z, c, quads):
    for e, p, k in quads:
        for i in ((0, 1, 2), (0, 2, 3)): s, z, c = np.concatenate([s, p[list(i)][None]]), np.concatenate([z, e[list(i)][None]]), np.concatenate([c, np.array(k)[None]])
    a = np.array(im); lo = np.maximum(np.floor(s.min(1)).astype(int), 0); hi = np.minimum(np.ceil(s.max(1)).astype(int), [wide - 1, tall - 1]); n = np.maximum(hi - lo + 1, 0); m = n[:, 0] * n[:, 1]
    if not m.sum(): return im
    i = np.repeat(np.arange(len(m)), m); k = np.arange(len(i)) - np.repeat(np.cumsum(m) - m, m); x, y = lo[i, 0] + k % n[i, 0], lo[i, 1] + k // n[i, 0]
    A, B_, C = s[:, 0], s[:, 1], s[:, 2]; det = (B_[:, 0] - A[:, 0]) * (C[:, 1] - A[:, 1]) - (C[:, 0] - A[:, 0]) * (B_[:, 1] - A[:, 1]); det = np.where(abs(det) < 1e-9, 1e-9, det)
    u = ((x - A[i, 0]) * (C[i, 1] - A[i, 1]) - (C[i, 0] - A[i, 0]) * (y - A[i, 1])) / det[i]; v = ((B_[i, 0] - A[i, 0]) * (y - A[i, 1]) - (x - A[i, 0]) * (B_[i, 1] - A[i, 1])) / det[i]
    ok = (u >= -.02) & (v >= -.02) & (u + v <= 1.02); i, x, y, u, v = i[ok], x[ok], y[ok], u[ok], v[ok]; d = z[i, 0] + u * (z[i, 1] - z[i, 0]) + v * (z[i, 2] - z[i, 0])
    o = np.argsort(-d, kind='stable'); a[y[o], x[o]] = c[i[o]]; return Image.fromarray(a)
def draw(fr):
    v = skin(fr); eye, to, fov = cam(fr); eye, to = np.array(eye, float), np.array(to, float); z = eye - to; z /= np.linalg.norm(z); x = np.cross((0, 1, 0), z); x /= np.linalg.norm(x); y = np.cross(z, x); foc = tall / 2 / math.tan(math.radians(fov) / 2)
    im = Image.new('RGB', (wide, tall), '#' + ZC[3]); dr = ImageDraw.Draw(im, 'RGBA')
    def pr(q):
        q = np.asarray(q, float) - eye; dz = -(q @ z); return np.stack([wide / 2 + (q @ x) * foc / np.maximum(dz, 1), tall / 2 - (q @ y) * foc / np.maximum(dz, 1)], -1), dz
    def quad(q, c):
        q = np.asarray(q, float); n = 12; u = np.linspace(0, 1, n + 1); poly = [q[i] + (q[(i + 1) % 4] - q[i]) * t for i in range(4) for t in u[:-1]]; s, dz = pr(poly); s = s[dz > 2]
        if len(s) > 2: dr.polygon([tuple(p) for p in s], fill=c)
    far, near = -(D + 900), -(D - 900); quad([(31, -2.4, far), (400, -2.4, far), (400, -2.4, near), (31, -2.4, near)], '#' + ZC[1]); quad([(-400, -2.4, far), (-31, -2.4, far), (-31, -2.4, near), (-400, -2.4, near)], '#' + ZC[1])
    for k in range(-888, 888, 24): quad([(-H, 0, -(D + k)), (H, 0, -(D + k)), (H, 0, -(D + k + 24)), (-H, 0, -(D + k + 24))], mixc(ZC[0], 1) if k // 24 % 2 else mixc(ZC[0], .94))
    quad([(-31, 1.4, far), (-28, 1.4, far), (-28, 1.4, near), (-31, 1.4, near)], '#' + ZC[2]); quad([(28, 1.4, far), (31, 1.4, far), (31, 1.4, near), (28, 1.4, near)], '#' + ZC[2])
    for b in filter(None, fr[3].split(';')):
        q = b.split(',')
        if float(q[1]) >= .4: continue
        n = [float(g) for g in q[:15]]; M = np.array(n[6:15]).reshape(3, 3); c = np.array(n[3:6]); X, Z = M[:, 0] * n[0] / 2, M[:, 2] * n[2] / 2; h = q[15]; quad([c + X + Z, c + X - Z, c - X - Z, c - X + Z], (int(h[:2], 16), int(h[2:4], 16), int(h[4:], 16), int(255 * (1 - float(q[16])))))
    ex, ec, en = extra(fr); t = np.concatenate([v.reshape(-1, 3, 3), ex]); rgb_ = np.concatenate([rgb, ec]); m = t.mean(1); ok = m[:, 1] > floor(m[:, 0]) - .2; sh = t.copy(); sh[..., 1] = floor(m[:, 0])[:, None]; s, dz = pr(sh)
    lay = Image.new('L', (wide, tall)); dl = ImageDraw.Draw(lay)
    for i in np.nonzero(ok & (dz.min(1) > 2))[0]: dl.polygon([tuple(p) for p in s[i]], fill=70)
    im.paste(Image.new('RGB', im.size, mixc(ZC[1], .45)), mask=lay); dr = ImageDraw.Draw(im, 'RGBA')
    no = np.cross(t[:, 2] - t[:, 0], t[:, 1] - t[:, 0]); no /= np.maximum(np.linalg.norm(no, axis=1, keepdims=True), 1e-9); face = ((eye - m) * no).sum(1) > 0; li = .66 + .42 * np.maximum(0, no @ light); li[len(rgb):][en] = 1; col = np.clip(rgb_ * li[:, None], 0, 255).astype(int); s, dz = pr(t); see = ok & face & (dz.min(1) > 2)
    items = []; d, sx, sy = (float(q) for q in fr[1].split()[3:6])
    for x0, x1, y0, y1, d0, d1, c in ((-3, 3, 0, 5, -6, 6, (200, 60, 50)), (-5, 5, 0, 7, 12, 34, (90, 90, 190))):     # сани и упряжка коробками
        for nx, q in ((0, [(x0, y1, d0), (x1, y1, d0), (x1, y1, d1), (x0, y1, d1)]), (1, [(x1, y0, d0), (x1, y1, d0), (x1, y1, d1), (x1, y0, d1)]), (2, [(x0, y0, d0), (x1, y0, d0), (x1, y1, d0), (x0, y1, d0)]), (1, [(x0, y0, d0), (x0, y1, d0), (x0, y1, d1), (x0, y0, d1)])):
            p, e = pr([(sx + u[0], sy + u[1], -(d + u[2])) for u in q])
            if e.min() > 2: items.append((e, p, tuple(int(g * (1, .8, .7)[nx]) for g in c)))
    im.paste(solid(im, s[see], dz[see], col[see], items)); dr = ImageDraw.Draw(im, 'RGBA')
    for b in filter(None, fr[3].split(';')):
        q = b.split(',')
        if float(q[1]) < .4 or float(q[16]) <= .05: continue
        n = [float(g) for g in q[:15]]; T_ = FORM[q[17]] * np.array(n[:3]) @ np.array(n[6:15]).reshape(3, 3).T + np.array(n[3:6]); p, e = pr(T_)
        if e.min() < 2: continue
        lay = Image.new('L', im.size); dl = ImageDraw.Draw(lay); [dl.polygon([tuple(w) for w in u], fill=int(255 * (1 - float(q[16])))) for u in p]; im.paste(Image.new('RGB', im.size, '#' + q[15]), mask=lay)
    dr = ImageDraw.Draw(im, 'RGBA')
    for b in filter(None, fr[4].split(';')):
        q = b.split(','); p, e = pr([[float(g) for g in q[1:4]]]); w = float(q[4]) * 1.6 * foc / max(e[0], 1); dr.ellipse((p[0][0] - w, p[0][1] - w, p[0][0] + w, p[0][1] + w), fill=(*(int(q[5][i:i + 2], 16) for i in (0, 2, 4)), 110))
    g = fr[1].split(); dr.text((6, 4), f't {float(g[0]):+.2f} {g[1]} {float(g[2]):.2f}' if g[1] != 'main' else f't {float(g[0]):+.2f}', fill='#123' if zone not in ('shroom', 'space', 'lava') else '#fff', font=ImageFont.load_default(14)); return im
# ---------- где морда на экране ----------
def where(fr):
    global view
    old, view = view, 'game'; (eye, to, fov), v = cam(fr), skin(fr); view = old; eye, to = np.array(eye), np.array(to); z = eye - to; z /= np.linalg.norm(z); x = np.cross((0, 1, 0), z); x /= np.linalg.norm(x); y = np.cross(z, x); f = .5 / math.tan(math.radians(fov) / 2)
    pr = lambda q: (lambda e, dz: (.5 + e @ x * f / dz / (844 / 390), .5 - e @ y * f / dz))(q - eye, np.maximum(-((q - eye) @ z), 1))
    own = v[np.isin(B[:, 0], [i for i, n in enumerate(bn) if n in ('EyeL', 'EyeR')])]; q = pr(own) if len(own) else (np.zeros(1), np.zeros(1)); d, sx, sy = (float(g) for g in fr[1].split()[3:6]); s = pr(np.array([[sx, sy, -d]]))
    return own[:, 1].mean() if len(own) else 0, q[0].mean() * 100, q[1].mean() * 100, s[0][0] * 100, s[1][0] * 100, fov
print('глаза на экране телефона, % слева и сверху (высота в studs) / сани / угол'); last = -9
for fr in frames:
    t = float(fr[1].split()[0])
    if t - last > .24 and -5 <= t <= 3: last = t; q = where(fr); print(f'{t:+.1f}: {q[1]:.0f},{q[2]:.0f} ({q[0]:.0f}) / {q[3]:.0f},{q[4]:.0f} / {q[5]:.0f}', end=' | ')
print()
# ---------- отчёт ----------
was = None; rep = []; low = []; close = 1e9; when = 0; into = {}
for i, fr in enumerate(frames):
    v = skin(fr); g = fr[1].split(); t, d, x = float(g[0]), float(g[3]), float(g[4]); b = v[~apart]; gap = (b[:, 1] - floor(b[:, 0])); low.append((t, g[1], bn[B[~apart][gap.argmin(), 0]], gap.min(), np.sort(gap)[len(gap) // 50])); near = b[(np.abs(-b[:, 2] - d - 12) < 24) & (b[:, 1] < 12) & (gap > .5)]
    if len(near) and np.abs(near[:, 0] - x).min() < close: close, when = np.abs(near[:, 0] - x).min(), t
    y = float(g[5]); m = v.reshape(-1, 3, 3); m = np.concatenate([m.mean(1), (m[:, 0] + m[:, 1]) / 2, (m[:, 1] + m[:, 2]) / 2, (m[:, 0] + m[:, 2]) / 2, v]); own = np.repeat(B[::3, 0], 4).reshape(-1, 4).T.reshape(-1); own = np.concatenate([own, B[:, 0]])
    for name, r, h, d0, d1 in (('сани', 3.4, 9, -7, 7), ('упряжка', 5, 8, 12, 36)):
        q = (np.abs(m[:, 0] - x) < r) & (m[:, 1] > .4) & (m[:, 1] > y) & (m[:, 1] < y + h) & (-m[:, 2] - d > d0) & (-m[:, 2] - d < d1)
        if q.any(): into.setdefault((name, bn[np.bincount(own[q]).argmax()]), []).append(t)
    c = b.mean(0)
    if was is not None and len(was) > 1:
        j = np.linalg.norm(c - 2 * was[-1] + was[-2]) * 60
        if j > 130 and abs(t) > .1: rep.append(f'рывок тела {j:.0f} studs/с на t {t:.2f} {g[1]} {g[2]}')
    was = [*(was or []), c][-2:]
print('низ тела против земли (мин и нижние 2 % точек):'); print(' | '.join(f'{q[0]:+.1f}{"" if q[1] == "main" else q[1][0]}:{q[3]:.1f} {q[2]}/{q[4]:.1f}' for q in low[::15])); print('ближе всего к упряжке по ширине', round(close, 1), 'на t', round(when, 2)); print('сетка в санях или упряжке:', ', '.join(f'{k[0]} {k[1]} {min(q):.2f}..{max(q):.2f}' for k, q in into.items()) or 'нет'); print('\n'.join(rep[:12]))
print('события', ' | '.join(f'{fr[1].split()[0]} {fr[5]}' for fr in frames if len(fr) > 5 and fr[5]))
low = {}; near = []
for fr in frames:
    ex = extra(fr)[0]; v = np.concatenate([skin(fr), ex.reshape(-1, 3)]); g = fr[1].split(); t = float(g[0]); d, x = float(g[3]), float(g[4]); q = v[(np.abs(v[:, 0]) < 19) & (v[:, 1] > -30)]
    if len(q): low[round(t, 2)] = (q[:, 1].min(), q[:, 0].min(), q[:, 0].max(), q[:, 1].max())
    m = ex.mean(1) if len(ex) else np.zeros((0, 3))
    for nm, r, h, d0, d1 in (('сани', 3.4, 7.4, -7, 7), ('упряжка', 6, 7.4, 12, 40)):
        q = (np.abs(m[:, 0] - x) < r) & (m[:, 1] > .4) & (m[:, 1] < h) & (-m[:, 2] - d > d0) & (-m[:, 2] - d < d1)
        if q.any(): near.append(f'{nm} {t:.2f}')
if os.environ.get('DEBUG'):
    for fr in frames[::6]:
        v = skin(fr); t = float(fr[1].split()[0])
        if -.4 < t < 1.3:
            q = (np.abs(v[:, 0]) < 19); r = {}
            for i in np.nonzero(q)[0]: n = bn[B[i, 0]]; r[n] = min(r.get(n, 99), v[i, 1])
            print(f'{t:.2f}', {k: round(float(x), 1) for k, x in r.items()})
print('над дорогой: низ, слева, справа, верх:', ' | '.join(f'{t:+.2f}: {a:.1f} {b:.0f}..{c:.0f} {e:.0f}' for i, (t, (a, b, c, e)) in enumerate(low.items()) if i % 4 == 0)); print('детали в санях:', near[:3], len(near))
pick = []; last = -99
for fr in frames:
    g = fr[1].split(); t = float(g[0])
    if lo <= t <= hi and t - last >= 1 / fps - 1e-3: pick.append(fr); last = t
cols = 6; sheet = Image.new('RGB', (cols * wide, -(-len(pick) // cols) * tall))
for i, fr in enumerate(pick): sheet.paste(draw(fr), (i % cols * wide, i // cols * tall))
o = root / f'out/giant_{file}_{mode}_{view}.jpg'; sheet.save(o, quality=88); print(o, len(pick), 'кадров')
