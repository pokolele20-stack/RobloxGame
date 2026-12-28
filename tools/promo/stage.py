"""Сцена для иконки и обложек: звери, сани и миры игры в Blender, свет Cycles. Позы считает код игры (src/client/Beast.luau) на месте, через ~/lt/luau.
Размеры предметов лежат в out/promo/props.json, его пишет tools/promo/props.sh. Координаты как в Roblox: Y вверх, зверь смотрит в -Z.
Пример: python3 -I tools/promo/covers.py icon"""
import json, math, os, pathlib, subprocess, colorsys, hashlib
import bpy, numpy as np
from mathutils import Vector
root = pathlib.Path(__file__).resolve().parents[2]; out = root / 'out/promo'; out.mkdir(parents=True, exist_ok=True)
pal = json.loads((root / 'assets/palettes.json').read_text()); props = json.loads((out / 'props.json').read_text()); _kits, _mat = {}, {}
B = lambda v: np.stack([-v[..., 0], v[..., 2], v[..., 1]], -1)                 # Roblox -> Blender
lin = lambda c: np.where(np.asarray(c) <= .04045, np.asarray(c) / 12.92, ((np.asarray(c) + .055) / 1.055) ** 2.4)
rgb = lambda h: np.array([int(h.lstrip('#')[i:i + 2], 16) / 255 for i in (0, 2, 4)])

def ramp(h, v):
    c = rgb(h)
    if v < .6:
        k = (.6 - v) / .6; hh, ss, vv = colorsys.rgb_to_hsv(*c); to = (.75 - hh + .5) % 1 - .5
        return np.array(colorsys.hsv_to_rgb((hh + max(-.085, min(.085, to * .5)) * k) % 1, min(1, ss * (1 + .3 * k) + .05 * k), vv * (1 - .6 * k)))
    k = (v - .6) / .4; return c * (1 - k) + (c + (np.array([1, .98, .93]) - c) * .42) * k

def rot(x=0, y=0, z=0):
    a, b, c = map(math.radians, (x, y, z)); X = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]]); Y = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]]); Z = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return Y @ X @ Z

def material(key, color=None, glow=0, rough=.72, alpha=1.0):
    if key in _mat: return _mat[key]
    m = bpy.data.materials.new(key); m.use_nodes = True; n = m.node_tree; b = n.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = rough; b.inputs['Alpha'].default_value = alpha
    if color is None:
        a = n.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'Col'; n.links.new(a.outputs[0], b.inputs['Base Color'])
    else:
        c = (*lin(rgb(color)), 1); b.inputs['Base Color'].default_value = c
        if glow: b.inputs['Emission Color'].default_value = c; b.inputs['Emission Strength'].default_value = glow
    _mat[key] = m; return m

def mesh(name, P, N, C, mat):
    """Плоский список углов треугольников -> объект. P, N в координатах Roblox, C цвета sRGB или None."""
    n = len(P) // 3; me = bpy.data.meshes.new(name); P, C, N = [x if x is None else x.reshape(-1, 3, 3)[:, ::-1].reshape(-1, 3) for x in (P, C, N)]; me.from_pydata(B(P).tolist(), [], np.arange(len(P)).reshape(-1, 3).tolist())     # обход граней в файле обратный
    if C is not None: me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER').data.foreach_set('color', np.c_[lin(C), np.ones(len(C))].ravel())
    me.polygons.foreach_set('use_smooth', [N is not None] * n)
    if N is not None: q = B(N); me.normals_split_custom_set((q / np.maximum(np.linalg.norm(q, axis=1, keepdims=True), 1e-6)).tolist())
    me.materials.append(mat); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o

def pose(i, line, t, seed=7, yaw=0):
    """Кости зверя в мгновение t. line: [(настроение, секунд, жест, поворот рад/с)]."""
    d = json.loads((root / f'assets/models/{i}.json').read_text()); order = []
    if not line: return {n: np.array([*v['pivot'], 1, 0, 0, 0, 1, 0, 0, 0, 1], float) for n, v in d['nodes'].items()}     # стоит как вылеплен
    def add(n):
        if n in order: return
        p = d['nodes'][n].get('parent'); p and add(p); order.append(n)
    for n in d['nodes']: add(n)
    key = hashlib.md5(json.dumps([i, line, t, seed, d.get('mark'), (root / 'src/client/Beast.luau').stat().st_mtime]).encode()).hexdigest()[:12]; f = out / f'pose_{key}.json'
    if not f.exists():
        def lua(v): return '{' + ','.join((f'["{k}"]=' + lua(x)) for k, x in v.items()) + '}' if isinstance(v, dict) else '{' + ','.join(map(lua, v)) + '}' if isinstance(v, (list, tuple)) else json.dumps(v)
        beast = (root / 'src/client/Beast.luau').read_text().replace('local Rig = require(script.Parent.Rig)', 'local Rig = {}').replace('--!strict', ''); beast = beast[:beast.rindex('return Beast')].replace('local Beast = {}', 'Beast = {}').replace('local Jump = require(script.Parent.Jump)', '').replace('local Haul = require(script.Parent.Haul)', '').replace('local Act = require(script.Parent.Act)', '').replace('local Hunt = require(script.Parent.Hunt)', 'local Hunt = nil -- только у хранителей в погоне').replace('local Acting = require(script.Parent.Acting)', 'local Act, Acting = nil, nil -- нужны только сценам вылупления')
        jump = ''     # поза прыжка и поза тяги лежат отдельными файлами
        for name in ('Jump', 'Haul'): part = (root / f'src/client/{name}.luau').read_text().replace('--!strict', ''); jump += 'do\n' + part[:part.rindex('return ' + name)].replace(f'local {name} = {{}}', name + ' = {}') + '\nend\n'
        keep = {k: d.get(k) for k in ('id', 'size', 'core', 'gait', 'feet', 'low', 'nodes') if d.get(k)}; keep['order'] = order
        code = (root / 'tools/anim/math.luau').read_text() + f'math.randomseed({seed})\nlocal Beast, Jump, Haul\n{jump}do\n{beast}\nend\nlocal D, LINE, STOP = {lua(keep)}, {lua([list(x) + ["", 0][len(x) - 2:] for x in line])}, {t}\n' + '''
local rig = makeRig(D, (D.core or D.size)[2]) local yaw, T = 0, 0
rig.full, rig.size = Vector3.new(table.unpack(D.size)), Vector3.new(table.unpack(D.core or D.size))
for _, part in LINE do local mood, was = part[1], T
	while T < was + part[2] and T < STOP do
		if part[3] ~= "" and rig.anim.next and not rig.anim.want and T - was < 0.6 then rig.anim.want, rig.anim.next, rig.anim.dir = part[3], T * 0 + rig.anim.t, 1 end
		yaw += part[4] / 60 Beast.step(rig, 1 / 60, CFrame.Angles(0, yaw, 0), mood, if mood == "run" or mood == "panic" or mood == "air" then 60 else 0) T += 1 / 60
	end
end
for _, n in rig.nodes do local w = {} local c = CFrame.Angles(0, -yaw, 0) * n.world for i = 1, 12 do w[i] = string.format("%.4f", c[i]) end print(table.concat(w, ",")) end'''
        q = out / f'pose_{key}.luau'; q.write_text(code); r = subprocess.run([os.path.expanduser('~/lt/luau'), str(q)], capture_output=True, text=True); q.unlink()
        assert r.returncode == 0, r.stderr[-500:] + r.stdout[-300:]
        f.write_text(json.dumps(dict(zip(order, [[float(v) for v in l.split(',')] for l in r.stdout.strip().split('\n')]))))
    return {k: np.array(v) for k, v in json.loads(f.read_text()).items()}

def turn(W, bone, x=0, y=0, z=0):
    """Довернуть кость и всё, что на ней: turn(поза, 'Head', x=10). Дети ищутся по именам в W['_tree']."""
    R = rot(x, y, z); o = W[bone][:3].copy(); M0 = W[bone][3:].reshape(3, 3); Q = M0 @ R @ M0.T; todo = [bone]
    while todo:
        b = todo.pop(); W[b][:3] = o + Q @ (W[b][:3] - o); W[b][3:] = (Q @ W[b][3:].reshape(3, 3)).ravel(); todo += [k for k, p in W['_tree'].items() if p == b]
    return W

def beast(i, at=(0, 0, 0), yaw=0, h=None, line=(('run', 2, ''),), t=1.5, look='normal', edit=None, glow=2.2, pitch=0, roll=0, seed=7):
    """h: рост тела (core) в studs; без него размер модели как есть."""
    d = json.loads((root / f'assets/models/{i}.json').read_text()); g = json.loads((root / f'out/models/{i}.skin.json').read_text()); W = pose(i, line, t, seed); W['_tree'] = {n: v.get('parent') for n, v in d['nodes'].items()}
    if edit: edit(W)
    k = (h / (d.get('core') or d['size'])[1]) if h else 1; names = list(g['bones']); home = np.array([g['bones'][n] for n in names]); M = np.array([W[n] for n in names]); R, T = M[:, 3:].reshape(-1, 3, 3), M[:, :3]; A = rot(pitch, yaw, roll); colors = pal[f'{i}:{look}']['colors']; res = []
    for n, m in g['meshes'].items():
        P, N, b, w = np.array(m['p']).reshape(-1, 3), np.array(m['n']).reshape(-1, 3), np.array(m['b']).reshape(-1, 4), np.array(m['w']).reshape(-1, 4); w = w / w.sum(1, keepdims=True)
        p = ((np.einsum('nkij,nkj->nki', R[b], P[:, None] - home[b]) + T[b]) * w[..., None]).sum(1); q = (np.einsum('nkij,nj->nki', R[b], N) * w[..., None]).sum(1)
        p = p * k @ A.T + np.array(at); q = q @ A.T
        if n == 'Skin':
            memo = {}; C = np.array([memo.setdefault((c, s), None) if memo.get((c, s)) is not None else memo.__setitem__((c, s), ramp(colors[c], s)) or memo[(c, s)] for c, s in zip(m['c'], m['s'])]); res.append(mesh(i, p, q, C, material('skin')))
        else:
            slot = list(d['slots']).index(n) if n in d['slots'] else 0; res.append(mesh(i + n, p, None, None, material(f'{i}{look}{n}{glow}', colors[slot] if slot < len(colors) else d['slots'][n], glow)))
    return res

def prop(name, at=(0, 0, 0), yaw=0, k=1, glow=2.0, hide=(), pitch=0, roll=0, tint=None):
    q = props[name]; A = rot(pitch, yaw, roll); kit = next(n for n in _load() if name in _kits[n]); V = _kits[kit][name]; res = []
    for key, c, z, col, tr, neon in [p[:6] for p in q['parts']]:
        part = key.split('/')[1]
        if any(part.startswith(x) for x in hide): continue
        m = V[part]; R = np.array(c[3:]).reshape(3, 3); P = (np.array(m['p']).reshape(-1, 3) * np.array(z)) @ R.T + np.array(c[:3]); N = np.array(m['n']).reshape(-1, 3) @ R.T
        P, N = P * k @ A.T + np.array(at), N @ A.T
        if part.endswith('__Skin'): memo = {}; C = np.array([memo[x] if x in memo else memo.setdefault(x, ramp(pal[kit]['colors'][x[0]], x[1])) for x in zip(m['c'], m['s'])]); res.append(mesh(name, P, N, C if tint is None else np.tile(rgb(tint), (len(C), 1)), material('skin')))
        else: res.append(mesh(name + part, P, None, None, material(f'g{col}{glow}', col, glow)))
    return res
def _load():
    if not _kits:
        for f in sorted((root / 'out/models').glob('kit_*.skin.json')): _kits[f.name.split('.')[0]] = json.loads(f.read_text())
    return _kits
def seat(name):
    for f in (root / 'assets/models').glob('kit_*.json'):
        p = json.loads(f.read_text())['props']
        if name in p: return np.array(p[name]['seat'])

def solid(verts, faces, color, at=(0, 0, 0), R=np.eye(3), bevel=0, glow=0, rough=.6, smooth=False, name='solid'):
    me = bpy.data.meshes.new(name); me.from_pydata(B(np.array(verts, float) @ np.asarray(R).T + np.array(at)).tolist(), [], faces); me.materials.append(material(f'c{color}{glow}{rough}', color, glow, rough)); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    if bevel: m = o.modifiers.new('b', 'BEVEL'); m.width = bevel; m.segments = 4; m.limit_method = 'ANGLE'
    if bevel or smooth: me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); m = o.modifiers.new('w', 'WEIGHTED_NORMAL') if bevel else None
    return o
def box(size, color, at, R=np.eye(3), bevel=.06, off=(0, 0, 0), **k):
    s = np.array(size) / 2; v = [(x * s[0] + off[0], y * s[1] + off[1], z * s[2] + off[2]) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    return solid(v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], color, at, R, bevel, **k)

def rider(at, yaw=0, k=1, pitch=0, roll=0, face='scream', big=1, arms=((-160, 0, 14), (-160, 0, -14)), head=(0, 0, 0), legs=(-90, -90), skin='#f5cd30', shirt='#1d74d8', trousers='#8fc63d'):
    """Простой человечек Roblox. at: место таза. arms, legs: наклон конечностей вперёд, градусы (отрицательный поднимает вперёд)."""
    A = rot(pitch, yaw, roll); w = lambda p: np.array(at) + A @ (np.array(p, float) * k)
    box((2 * k, 2 * k, 1 * k), shirt, w((0, 1, 0)), A, .07 * k)
    for s, a, l in ((-1, arms[0], legs[0]), (1, arms[1], legs[1])):
        R = A @ rot(*a); box((1 * k, 2 * k, 1 * k), skin, w((s * 1.5, 1.65, 0)), R, .07 * k, off=(0, -.65 * k, 0))
        R = A @ rot(l, 0, 0); box((.98 * k, 2 * k, .98 * k), trousers, w((s * .5, .15, 0)), R, .07 * k, off=(0, -.85 * k, 0))
    H = A @ rot(*head); c = w((0, 2, 0)); n = 40; k = k * big; r, y0, y1, bv = .625 * k, .02 * k, 1.23 * k, .17 * k      # голова: цилиндр со скруглёнными краями
    prof = [(0, y0)] + [(r - bv + bv * math.sin(a), y0 + bv - bv * math.cos(a)) for a in np.linspace(0, math.pi / 2, 6)] + [(r - bv + bv * math.cos(a), y1 - bv + bv * math.sin(a)) for a in np.linspace(0, math.pi / 2, 6)] + [(0, y1)]
    V = [(x * math.sin(t), y, -x * math.cos(t)) for x, y in prof for t in np.linspace(0, 2 * math.pi, n, endpoint=False)]; F = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(prof) - 1) for j in range(n)]
    solid(V, F, skin, c, H, smooth=True)
    def patch(pts, color, lift):     # рисунок лица лежит на цилиндре
        P = [np.array(p) * k for p in pts]; m = np.mean(P, 0); V, F = [], []; rings = 6; N = len(P)
        for i in range(rings + 1):
            for p in P: x, y = m + (p - m) * i / rings; q = (r + lift * k); V.append((q * math.sin(x / r), y, -q * math.cos(x / r)))
        for i in range(rings):
            for j in range(N): F.append((i * N + j, i * N + (j + 1) % N, (i + 1) * N + (j + 1) % N, (i + 1) * N + j))
        solid(V, F, color, c, H, smooth=True, rough=.5)
    el = lambda x, y, a, b, n=26: [(x + a * math.cos(t), y + b * math.sin(t)) for t in np.linspace(0, 2 * math.pi, n, endpoint=False)]
    for s in (-1, 1):
        if face == 'scream':
            patch(el(s * .235, .79, .175, .215), '#141414', .004); patch(el(s * .235, .79, .145, .185), '#ffffff', .012); patch(el(s * .215, .77, .062, .078), '#141414', .02)
            patch([(s * (.235 + .15 * a), 1.075 + b + .05 * (1 if s * a < 0 else 0) * 1.0) for a, b in ((-1, -.03), (1, -.03), (1, .03), (-1, .03))][::1 if s > 0 else -1], '#141414', .02)
        elif face == 'awe': patch(el(s * .22, .8, .13, .17), '#141414', .004); patch(el(s * .22 - .035, .86, .05, .06), '#ffffff', .012)
        else: patch(el(s * .22, .78, .085, .14), '#141414', .004); patch(el(s * .22 - .02, .84, .03, .04), '#ffffff', .012)
    if face == 'scream': patch(el(0, .34, .2, .235), '#141414', .004); patch(el(0, .33, .165, .2), '#8f1d2c', .012); patch(el(0, .235, .12, .09), '#ff7d8a', .02); patch([(-.13, .47), (.13, .47), (.1, .54), (-.1, .54)], '#ffffff', .022)
    elif face == 'awe': patch(el(0, .38, .12, .14), '#141414', .004); patch(el(0, .36, .085, .1), '#8f1d2c', .012)
    else:
        a = [(.34 * math.cos(t), .5 + .3 * math.sin(t)) for t in np.linspace(math.pi, 2 * math.pi, 22)]; patch(a, '#141414', .004); patch([(.29 * math.cos(t), .475 + .1 * math.sin(t) * 1) for t in np.linspace(math.pi, 2 * math.pi, 22)], '#ffffff', .012)

def puffs(spots, color='#ffffff', seed=1, rough=.9, glow=0):
    """Комья снега и пыли: гранёные шарики. spots: [(место, разлёт, сколько, размер)]."""
    rnd = np.random.default_rng(seed)
    for c, s, n, r in spots:
        for _ in range(n):
            p = np.array(c) + rnd.normal(size=3) * np.array(s); q = r * rnd.uniform(.35, 1.1); bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2 if q > .5 else 1, radius=q, location=B(p).tolist(), rotation=rnd.uniform(0, 6, 3).tolist()); o = bpy.context.object; o.scale = rnd.uniform(.75, 1.2, 3); o.data.materials.append(material(f'c{color}{glow}{rough}', color, glow, rough))

def ground(color, size=900, bump=.5, y=0, seed=3, hill=0, flat=26):
    """Земля гранями, посередине ровная дорога."""
    rnd = np.random.default_rng(seed); n = 120; g = np.linspace(-1, 1, n + 1); g = np.sign(g) * np.abs(g) ** 1.8 * size; X, Z = np.meshgrid(g, g); step = np.maximum(np.abs(X), np.abs(Z)) / 60 + 1; far = np.clip((np.abs(X) - flat) / 30, 0, 1); Y = y + rnd.uniform(-1, 1, X.shape) * bump * np.minimum(step, 5) * (.12 + far) + hill * far * np.minimum(np.abs(X) - flat, 200).clip(0) / 60
    V = np.stack([X, Y, Z], -1).reshape(-1, 3); F = [(i * (n + 1) + j, (i + 1) * (n + 1) + j, (i + 1) * (n + 1) + j + 1, i * (n + 1) + j + 1) for i in range(n) for j in range(n)]
    return solid(V, F, color, rough=.95, name='ground')

def start(sky=('#3f9bff', '#cfeaff'), sun=(38, -35), power=4.2, warm='#fff1dc', fill=.9, fog=None):
    bpy.ops.wm.read_factory_settings(use_empty=True); _mat.clear(); sc = bpy.context.scene; w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; n = w.node_tree
    bg = n.nodes['Background']; g = n.nodes.new('ShaderNodeTexGradient'); t = n.nodes.new('ShaderNodeTexCoord'); m = n.nodes.new('ShaderNodeMapping'); m.inputs['Rotation'].default_value = (0, math.pi / 2, 0); r = n.nodes.new('ShaderNodeValToRGB')
    r.color_ramp.elements[0].position = .0; r.color_ramp.elements[0].color = (*lin(rgb(sky[1])), 1); r.color_ramp.elements[1].position = .55; r.color_ramp.elements[1].color = (*lin(rgb(sky[0])), 1)
    n.links.new(t.outputs['Generated'], m.inputs[0]); n.links.new(m.outputs[0], g.inputs[0]); n.links.new(g.outputs[0], r.inputs[0]); n.links.new(r.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = fill
    light('SUN', None, power, warm, sun)
def light(kind, at, power, color='#ffffff', look=None, size=6):
    l = bpy.data.objects.new('l', bpy.data.lights.new('l', kind)); l.data.energy = power; l.data.color = lin(rgb(color)); bpy.context.scene.collection.objects.link(l)
    if kind == 'SUN': e, a = map(math.radians, look); d = np.array([math.sin(a) * math.cos(e), -math.sin(e), math.cos(a) * math.cos(e)]); l.data.angle = .05       # look: высота и азимут; азимут 0 светит вдоль +Z
    else:
        l.location = B(np.array(at, float)).tolist(); d = np.array(look, float) - np.array(at, float)
        if kind == 'AREA': l.data.size = size
    l.rotation_euler = Vector(B(d).tolist()).to_track_quat('-Z', 'Y').to_euler(); return l

def shoot(name, eye, to, fov=50, size=(1920, 1080), samples=96, small=False, roll=0, bloom=.55, dof=None):
    """fov: вертикальный угол, как в Roblox."""
    sc = bpy.context.scene; cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.sensor_fit = 'VERTICAL'; cam.data.angle = math.radians(fov); cam.data.clip_end = 5000; cam.location = B(np.array(eye, float)).tolist(); d = B(np.array(to, float) - np.array(eye, float)); q = Vector(d.tolist()).to_track_quat('-Z', 'Y'); cam.rotation_euler = q.to_euler(); cam.rotation_euler.rotate_axis('Z', math.radians(roll))
    if dof: cam.data.dof.use_dof = True; cam.data.dof.focus_distance = dof[0]; cam.data.dof.aperture_fstop = dof[1]
    if small: size = (size[0] // 3, size[1] // 3); samples = 12
    sc.render.engine = 'CYCLES'; c = sc.cycles; c.device = 'CPU'; c.samples = samples; c.use_denoising = True; c.max_bounces = 4; c.use_adaptive_sampling = True; c.adaptive_threshold = .03; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x, sc.render.resolution_y = size; f = out / f'{name}{"_s" if small else ""}.png'; sc.render.filepath = str(f); sc.render.threads_mode = 'AUTO'; bpy.ops.render.render(write_still=True)
    if bloom:       # свечение считается отдельным кадром, где горят только светящиеся детали
        from PIL import Image, ImageFilter, ImageChops
        for l in bpy.data.lights: l.energy = 0
        sc.world.node_tree.nodes['Background'].inputs[1].default_value = 0; c.samples = 8; c.max_bounces = 0; c.use_denoising = False; sc.render.filepath = str(f) + '.glow.png'; bpy.ops.render.render(write_still=True)
        g = Image.open(sc.render.filepath).convert('RGB'); os.unlink(sc.render.filepath); s = size[1] / 1080; b = ImageChops.add(g.filter(ImageFilter.GaussianBlur(8 * s)), g.filter(ImageFilter.GaussianBlur(30 * s))).point(lambda v: int(v * bloom)); ImageChops.screen(Image.open(f).convert('RGB'), b).save(f)
    return f
