"""Листы пяти зверей на выбор владельцу: герой в мире игры, виды, главный миг, общий ряд. Кадры рисует обычный просмотрщик (render.mjs).
Мир берётся из снятых в облаке сцен: BASE=<папка с run.json, camp.json, kits.json, icons> (по умолчанию out/preview), сетки зверей из export.py.
python3 tools/preview/trio.py bull|owl|cobra|all   -> out/donpet/<имя>.jpg"""
import json, math, os, pathlib, subprocess, sys, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFont
root = pathlib.Path(__file__).resolve().parents[2]; os.chdir(root); out = root / 'out/preview'; base = pathlib.Path(os.environ.get('BASE', out)); done = root / 'out/donpet'; done.mkdir(parents=True, exist_ok=True)
def mat(c): M = np.eye(4); M[:3, 3] = c[:3]; M[:3, :3] = np.array(c[3:12]).reshape(3, 3); return M
def comps(M): return [round(float(v), 3) for v in (*M[:3, 3], *M[:3, :3].ravel())]
def move(x=0, y=0, z=0): M = np.eye(4); M[:3, 3] = (x, y, z); return M
def aim(eye, to): z = np.array(eye, float) - np.array(to, float); z /= np.linalg.norm(z); x = np.cross((0, 1, 0), z); x /= np.linalg.norm(x); M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2], M[:3, 3] = x, np.cross(z, x), z, eye; return M
def rot(x=0, y=0, z=0):
    x, y, z = (math.radians(v) for v in (x, y, z)); c, s = math.cos, math.sin; M = np.eye(4)
    M[:3, :3] = np.array([[c(y), 0, s(y)], [0, 1, 0], [-s(y), 0, c(y)]]) @ np.array([[1, 0, 0], [0, c(x), -s(x)], [0, s(x), c(x)]]) @ np.array([[c(z), -s(z), 0], [s(z), c(z), 0], [0, 0, 1]]); return M
class Beast:
    def __init__(self, i):
        self.id = i; self.d = json.loads((root / f'assets/models/{i}.json').read_text()); self.rest = {n: np.array(v) for n, v in json.loads((root / f'out/models/{i}.skin.json').read_text())['bones'].items()}; self.up = {n: v.get('parent') for n, v in self.d['nodes'].items()}
        self.glow = {n: c.lstrip('#') for n, c in self.d['slots'].items() if n.startswith('Glow')}
    def put(self, P, pose=None, k=1.0, world=None, glow=None):
        """pose: кость -> (rx, ry, rz) или (rx, ry, rz, dx, dy, dz) в градусах и studs модели, оси Roblox: x вправо, y вверх, зверь смотрит в -z. Правая сторона без записи зеркалит левую."""
        q = dict(pose or {}); memo = {}
        for n in list(q):
            r = n[:-1] + 'R' if n.endswith('L') else n[:-2] + 'R' + n[-1] if n[-1].isdigit() and n[-2] == 'L' else None
            if r and r in self.rest and r not in q: v = list(q[n]) + [0] * (6 - len(q[n])); q[r] = (v[0], -v[1], -v[2], -v[3], v[4], v[5])
        def W(n):
            if n not in memo:
                if world and n in world: memo[n] = world[n]; return memo[n]
                p = self.up[n]; v = list(q.get(n, (0,) * 6)); v += [0] * (6 - len(v)); o = self.rest[n] - (self.rest[p] if p else 0); memo[n] = (W(p) if p else np.eye(4)) @ move(*(o + v[3:])) @ rot(*v[:3])
            return memo[n]
        B = {}
        for n in self.rest: M = W(n).copy(); M[:3, 3] *= k; B[n] = comps(P @ M)
        return ['s:' + self.id, B, k, self.id + ':normal', 0, 0, {**self.glow, **(glow or {})}]
class World:
    def __init__(self, f, name):
        s = next(x for x in json.loads((base / f'{f}.json').read_text()) if x['name'] == name); self.s = s; s['gui'] = []; P = s['parts']
        sled = next((p for p in P if p[0].startswith('m:sled') and '/Body' in p[0]), None); self.sled = mat(sled[1]) if sled else None; c = np.array(sled[1][:3]) if sled else np.array([0, 0, 0]); flat = lambda p: isinstance(p[1], list) and len(p[1]) == 12
        mine = lambda p: flat(p) and (p[0].startswith(('m:sled', 't:sled')) or np.linalg.norm(np.array(p[1][:3]) - c) < 40 and p[0] == 'b' and max(p[2]) < 15 and (p[2][0] < .6 and p[2][2] > 6 or p[3] in ('2f7bff', 'ffd8a8', '2b2b4a')) or p[0] in ('img', 'ray', 'belt'))
        self.ride = [p for p in P if sled and mine(p) and not (p[2][0] < .6 and p[0] == 'b')]; junk = ('m:coin', 't:coin', 'm:potion', 't:potion', 'm:magnet', 't:magnet')
        self.parts = [p for p in P if p[0][:2] != 's:' and not (sled and mine(p)) and not (p[0] == 'b' and flat(p) and p[3] == 'ff4d5e' and p[2][0] < .6) and not p[0].startswith(junk) and p[0] not in ('img', 'ray', 'belt', 'spot', 'dust')]
        self.road = [(mat(p[1]), p[2]) for p in P if p[0] == 'b' and flat(p) and p[2][0] > 40 and p[2][2] > 12 and p[2][1] > 2]; self.fwd = -self.sled[:3, 2] if sled else np.array([0, 0, -1.])
    def spot(self, d, x=0, turn=0, y=0):
        """Место на дороге: d вперёд от саней, x вправо, лицом вперёд с поворотом."""
        f = self.fwd * [1, 0, 1]; f /= np.linalg.norm(f); r = np.cross(f, [0, 1, 0]); p = self.sled[:3, 3] + f * d + r * x; best = None
        for M, z in self.road:
            q = M[:3, :3].T @ (p + [0, 0, 0] - M[:3, 3])
            if abs(q[0]) < z[0] / 2 + 9 and abs(q[2]) < z[2] / 2 + .5: best = (M, z, q)
        if best: M, z, q = best; top = M[:3, 3] + M[:3, :3] @ np.array([q[0], z[1] / 2, q[2]]); R = np.eye(4); u = M[:3, 1]; ff = f - u * (f @ u); ff /= np.linalg.norm(ff); R[:3, 1], R[:3, 2], R[:3, 0] = u, -ff, np.cross(ff, u); R[:3, 3] = top
        else: R = np.eye(4); R[:3, 2], R[:3, 0] = -f, r; R[:3, 3] = [p[0], self.sled[1, 3], p[2]]
        return R @ move(0, y, 0) @ rot(0, turn, 0)
    def shift(self, parts, M0, M1): T = M1 @ np.linalg.inv(M0); return [[p[0], comps(T @ mat(p[1])), *p[2:]] for p in parts]
    def shot(self, name, parts, eye, to, fov=50, view=(1280, 800)): return {**{q: v for q, v in self.s.items() if q not in ('parts', 'gui')}, 'gui': [], 'name': name, 'view': list(view), 'parts': self.parts + parts, 'cam': [comps(aim(eye, to)), fov]}
def man(M):
    """Игрок ростом 5: для размера."""
    B = lambda x, y, z, s, c: ['b', comps(M @ move(x, y, z)), list(s), c, 0, 0]; return [B(0, 3, 0, (2, 2, 1), '2f7bff'), B(0, 4.65, 0, (1.3, 1.3, 1.3), 'ffd8a8'), B(-.5, 1, 0, (.95, 2, .95), '2b2b4a'), B(.5, 1, 0, (.95, 2, .95), '2b2b4a'), B(-1.5, 3, 0, (.95, 2, .95), 'ffd8a8'), B(1.5, 3, 0, (.95, 2, .95), 'ffd8a8')]
def box(M, s, c, neon=0, tr=0): return ['b', comps(M), list(s), c, tr, neon]
def draw(shots, tag='trio'):
    if len(shots) > 0: (out / f'{tag}.json').write_text(json.dumps(shots)); r = subprocess.run(['node', 'tools/preview/render.mjs', tag], capture_output=True, text=True, env={**os.environ, 'JOBS': os.environ.get('JOBS', '2')}); print('\n'.join(l for l in (r.stdout + r.stderr).split('\n') if 'ошиб' in l or 'Error' in l))
    return [Image.open(out / f"{s['name']}.png").convert('RGB') for s in shots]
KITS = os.environ.get('KITS', 'out/models')
def prop(world, name, M, k=1.0, bits=None):
    """Препятствие игры. bits(номер, место) -> сдвиг и поворот куска, когда оно разбито."""
    box = json.loads(pathlib.Path(KITS, f'kit_ob_{world}.box.json').read_text())[name]; slots = json.loads((root / f'assets/models/kit_ob_{world}.json').read_text())['slots']; L = []
    for mesh, (c, s) in box.items():
        node, slot = mesh.split('__'); neon = slot != 'Skin'; T = M @ move(*(np.array(c) * k))
        if bits and node != 'Body': T = M @ bits(int(node[3:]), np.array(c) * k)
        elif bits: continue
        L.append([('t:' if neon else 'm:') + name + '/' + mesh, comps(T), [round(v * k, 3) for v in s], slots[slot].lstrip('#') if neon else 'FFFFFF', 0, int(neon)])
    return L
def toss(seed, p, t, up=16, out=14):
    """Осколок летит: сдвиг и поворот на t секунде после удара."""
    r = np.random.default_rng(seed); v = np.array([p[0] * .9 + r.normal() * 3, up * (.6 + .5 * r.random()), -out * (.4 + .8 * r.random())]); q = np.array(p) + v * t + [0, -40 * t * t / 2, 0]; q[1] = max(q[1], .6); return move(*q) @ rot(*(r.normal(size=3) * 420 * t))

# ---- A: бык ----
def gallop(ph, amp=1.0):
    """Галоп: 0 сбор, .5 растяжка. Положительный rx у ноги несёт её вперёд."""
    a = math.sin(ph * 2 * math.pi); s = amp
    return {'Body': (-4 * a * s, 0, 0, 0, -.8 * abs(a) * s, 0), 'Chest': (5 * a * s, 0, 0), 'Neck': (-6 * s, 0, 0), 'Head': (2, 0, 0),
        'LegFL1': (34 * a * s, 0, 0), 'LegFL2': (-30 * max(0, -a) * s - 8, 0, 0), 'LegFL3': (16 * max(0, -a) * s, 0, 0), 'LegFR1': (46 * a * s + 6, 0, 0), 'LegFR2': (-52 * max(0, -a) * s - 5, 0, 0), 'LegFR3': (20 * max(0, -a), 0, 0),
        'LegBL1': (-36 * a * s, 0, 0), 'LegBL2': (22 * max(0, -a) * s, 0, 0), 'LegBL3': (-14 * max(0, -a) * s, 0, 0), 'LegBR1': (-46 * a * s, 0, 0), 'LegBR2': (30 * max(0, -a) * s, 0, 0), 'LegBR3': (-20 * max(0, -a) * s, 0, 0),
        'Tail': (28 + 10 * a, 0, 0), 'Tail2': (30, 6, 0), 'Tail3': (18, 8, 0)}
def burst(p, k, spin=1.0):
    """Скорлупа разошлась: k = 1 наибольший разлёт, внутри остаётся бык из света."""
    F = {'ShHump': (0, 8.5, 5), 'ShHumpL': (-6.5, 6.5, 4.5), 'ShRibL': (-7.5, 3.2, 5.5), 'ShBack': (0, 8, 7), 'ShRumpL': (-5.5, 4.5, 7.5), 'ShBelly': (0, -1.6, 7), 'ShNeck': (0, 8.5, .5), 'ShLegFL': (-8, 3.5, 7.5), 'ShLegBL': (-6, 1.5, 9), 'ShFace': (0, .5, -.9)}
    R = {'ShHump': (38, 20, 8), 'ShHumpL': (25, 18, 40), 'ShRibL': (10, 30, 30), 'ShBack': (50, -14, 8), 'ShRumpL': (26, 20, 34), 'ShBelly': (32, 0, 4), 'ShNeck': (20, -12, 6), 'ShLegFL': (0, 26, 38), 'ShLegBL': (12, 18, 34), 'ShFace': (-10, 0, 4)}
    q = dict(p)
    for n, d in F.items(): q[n] = (*(spin * k * v for v in R[n]), *(k * v for v in d))
    return q
# ---- B: филин ----
def stride(ph, lean=14):
    a = math.sin(ph * 2 * math.pi); return {'Body': (-lean, 0, 3 * a, 0, -1.5 * abs(a), 0), 'Chest': (-4, 5 * a, 0), 'Head': (lean + 2, 0, -3 * a), 'LegL1': (44 * a + 10, 0, 0), 'LegL2': (-46 * max(0, -a) - 8, 0, 0), 'LegL3': (26 * max(0, -a), 0, 0), 'LegR1': (-44 * a + 10, 0, 0), 'LegR2': (-46 * max(0, a) - 8, 0, 0), 'LegR3': (26 * max(0, a), 0, 0), 'Tail': (-10, 0, 0)}
def wings(p, open_, lift=0, sweep=0):
    """open_ 0: прижаты к бокам, 1: как вылеплены, раскрыты."""
    q = dict(p); c = 1 - open_; q['WingL1'] = (0, 16 * c + sweep, 34 * c - lift); q['WingL2'] = (0, 10 * c + sweep * .6, -34 * c - lift * .7); q['WingL3'] = (0, 24 * c, 96 * c - lift * .5); return q
# ---- C: кобра ----
def coil(b, u, turn=0.0, fold=1.0, lift=0.0):
    """Кобра кусает хвост и становится колесом. u: 0 на земле, 1 кольцо. turn: оборот колеса в градусах."""
    line = ['Head', 'Neck2', 'Neck', 'Chest', 'Body'] + [f'Spine{i}' for i in range(1, 15)]; line = [n for n in line if n in b.rest]; P = np.array([b.rest[n] for n in line]); P[3] = P[2] * .55 + P[4] * .45
    step = np.linalg.norm(np.diff(P, axis=0), axis=1); s = np.concatenate([[0], np.cumsum(step)]); full = s[-1] + 3.4; R = full / (2 * math.pi); W = {}; T = np.gradient(P, axis=0); out = {}
    for i, n in enumerate(line):
        t = T[i] / np.linalg.norm(T[i]); vert = max(0, -t[1]); up = np.array([0, 1 - vert, 0]) + np.array([0, 0, 1.0]) * vert; up = up - t * (up @ t); up /= np.linalg.norm(up); F = np.stack([t, up, np.cross(t, up)], 1)
        if n == 'Head': F = np.eye(3)[:, [2, 1, 0]] * [1, 1, -1]
        elif n == 'Neck2': t = np.array([0, -.75, .66]); up = np.array([0, .66, .75]); F = np.stack([t, up, np.cross(t, up)], 1)
        a = s[i] / R + math.radians(turn); o = np.array([0, math.cos(a), -math.sin(a)]); q = np.array([0, -math.sin(a), -math.cos(a)]); G = np.stack([-q * -1, o, np.cross(q, o)], 1); M = np.eye(4); M[:3, :3] = G @ F.T; M[:3, 3] = np.array([0, R + 2.2 + lift, 0]) + o * R; out[n] = M
    for g, w in (('L', 1), ('R', -1)): h1 = out['Neck'] @ move(*(b.rest[f'Hood{g}1'] - b.rest['Neck'])) @ rot(0, -58 * w * fold, 0); out[f'Hood{g}1'] = h1; out[f'Hood{g}2'] = h1 @ move(*(b.rest[f'Hood{g}2'] - b.rest[f'Hood{g}1'])) @ rot(0, -34 * w * fold, 0)
    return out, R

def clear(w, a, b, half=23):
    """Убирает с дороги то, что на ней стояло, от a до b впереди саней."""
    f = w.fwd * [1, 0, 1]; f /= np.linalg.norm(f); r = np.cross(f, [0, 1, 0]); o = w.sled[:3, 3]
    def on(p):
        if not (isinstance(p[1], list) and len(p[1]) == 12) or p[0][:2] not in ('m:', 't:', 'o', 'c', 'w'): return False
        v = np.array(p[1][:3]) - o; m = w.spot(v @ f)[:3, 3] - o; return a < v @ f < b and abs((v - m) @ r) < half
    w.parts = [p for p in w.parts if not on(p)]
class Set:
    """Площадка: точка дороги и съёмка вокруг неё. a: 0 справа, 90 спереди, 180 слева, -90 сзади."""
    def __init__(self, world, d=30, turn=0): self.w = World('run', world); clear(self.w, d - 95, d + 110); self.d = d; self.shots = []; f = self.w.fwd * [1, 0, 1]; self.f = f / np.linalg.norm(f); self.r = np.cross(self.f, [0, 1, 0])
    def at(self, d=0, x=0, turn=0, y=0): return self.w.spot(self.d + d, x, turn, y)
    def shot(self, name, parts, a, far, h, look=(0, 9), fov=42, view=(1280, 960), sky=None):
        c = self.at(look[0])[:3, 3]; e = c + (self.r * math.cos(math.radians(a)) + self.f * math.sin(math.radians(a))) * far + [0, h, 0]; q = self.w.shot(name, parts, e, c + [0, look[1], 0], fov, view)
        if sky: q.update(sky=sky[0], fog=sky[1])
        q['parts'] = [p for p in q['parts'] if not (p[0][:2] in ('m:', 't:', 'k', 'w') and isinstance(p[1], list) and len(p[1]) == 12 and isinstance(p[2], list) and np.linalg.norm(np.array(p[1][:3]) - e) < 9 + max(p[2]) * .6)]; self.shots.append(q)      # декорация перед самым объективом
    def sled(self, d, x=0):      # в снятой сцене сани могли быть в прыжке: ставим полозья на дорогу
        M = self.w.spot(0); lift = (self.w.sled[:3, 3] - M[:3, 3]) @ M[:3, 1]; return self.w.shift(self.w.ride, M @ move(0, lift - 5.1, 0), self.at(d, x))
def views(s, tag, b, size):
    """Сбоку, спереди, сзади: рядом игрок."""
    s.shot(tag + 'side', [b.put(s.at(0))] + man(s.at(13, 9, -60)), 180, size * 1.75, 8, (0, 8.5)); s.shot(tag + 'front', [b.put(s.at(0))] + man(s.at(4, -12 if s.w.s['name'] != 'shroom' else -9, 180)), 90, size * 1.75, 9, (0, 9.5))
    s.shot(tag + 'back', [b.put(s.at(0))] + s.sled(-25), -90, 58, 24, (0, 6), 40)
def bull():
    b = Beast('shatter_bull'); L = Set('lava'); L.shot('hero', [b.put(L.at(0, 0, 150), {'Head': (4, 14, 4), 'Neck': (-6, 8, 0), 'LegFL1': (16, 0, 0), 'LegFR1': (-10, 0, 0), 'LegBL1': (-10, 0, 0), 'LegBR1': (8, 0, 0), 'Tail': (24, 20, 0)})] + man(L.at(1, 13, 160)), -90, 39, 5.5, (0, 11.6), 42, (1920, 1080)); views(L, 'v_', b, 27)
    C = Set('crystal', 30); w = lambda t: prop('crystal', 'ob_glass_crack', C.at(16), 1.15, lambda i, p: toss(i, p, t)) if t >= 0 else prop('crystal', 'ob_glass', C.at(16), 1.15); V = dict(fov=44, view=(960, 800))
    C.shot('m1', [b.put(C.at(-3), {**gallop(.75), 'Neck': (-18, 0, 0), 'Head': (-14, 0, 0)})] + w(-1) + C.sled(-30), 140, 44, 9, (3, 8), **V); C.shot('m2', [b.put(C.at(9), burst(gallop(.25), .45))] + w(.05) + C.sled(-18), 140, 44, 9, (10, 8.5), **V)
    C.shot('m3', [b.put(C.at(22), burst(gallop(.75), 1))] + w(.2) + C.sled(-5), 140, 46, 9, (18, 9.5), **V); C.shot('m4', [b.put(C.at(44), burst(gallop(.25), .1))] + w(.55) + C.sled(17), 140, 46, 9, (40, 8), **V); return L.shots + C.shots
def owl():
    b = Beast('dawn_owl'); g = Beast('forest_leshy'); L = Set('danger2'); L.shot('hero', [b.put(L.at(0, 0, 155), {'Head': (0, 12, 6), 'WingL1': (0, 0, -8), 'WingR1': (0, 0, 4), 'LegL1': (14, 0, 0), 'LegR1': (-8, 0, 0)})] + man(L.at(1, 15, 165)), -90, 40, 5.5, (0, 11.2), 42, (1920, 1080)); views(L, 'v_', b, 27)
    C = Set('danger2', 10); V = dict(fov=46, view=(960, 800)); arm = {'ArmL1': (95, 0, -18), 'ArmL2': (35, 0, 0), 'ArmR1': (80, 0, 14), 'ArmR2': (40, 0, 0), 'Chest': (-14, 0, 0), 'Body': (-10, 0, 0)}; back = {'ArmL1': (120, 0, -60), 'ArmL2': (70, 0, 0), 'ArmR1': (115, 0, 55), 'ArmR2': (75, 0, 0), 'Chest': (24, 0, 0), 'Body': (18, 0, 0), 'Head': (16, 0, 0)}
    dawn = ('FF9E6B', 'FFD9A0'); rays = [box(C.at(20, 0, 0, 13) @ rot(0, 0, i * 22.5 + 8) @ move(0, 42, -1.5), (3.6 if i % 2 else 6, 70, .1), 'FFE08A', 1, .62) for i in range(16)]
    C.shot('m1', [b.put(C.at(24), wings(stride(.2), .12))] + C.sled(0) + [g.put(C.at(-19), arm, 1.15)], 180, 60, 13, (3, 10), **V)
    C.shot('m2', [b.put(C.at(20), wings({**stride(.7), 'Head': (14, 178, 0)}, .25))] + C.sled(-4), -72, 44, 17, (12, 10), **V)
    C.shot('m3', [b.put(C.at(20), wings({**stride(.2, 4), 'Head': (4, 180, 0)}, 1, 10))] + C.sled(-4) + rays, -90, 48, 14, (12, 12), sky=dawn, **V)
    C.shot('m4', [b.put(C.at(34, 0, 0, 5), wings({**stride(.45, 34), 'Head': (30, 0, 0)}, 1, 24))] + C.sled(8) + [g.put(C.at(-40, 4), back, 1.25)], 128, 50, 12, (22, 10), sky=dawn, **V); return L.shots + C.shots
def cobra():
    b = Beast('hoop_cobra'); L = Set('desert'); L.shot('hero', [b.put(L.at(0, 0, 152), {'Neck': (-6, 0, 0), 'Head': (0, 10, 0)})] + man(L.at(2, 14, 165)), -90, 38, 5.5, (0, 10.4), 42, (1920, 1080)); views(L, 'v_', b, 28)
    C = Set('desert', 30); w = lambda t: prop('desert', 'ob_column_bits', C.at(16), 1.1, lambda i, p: toss(i, p, t, 20, 18)) if t >= 0 else prop('desert', 'ob_column', C.at(16), 1.1); V = dict(fov=46, view=(960, 800)); wheel = lambda q: coil(b, 1, turn=q)[0]
    C.shot('m1', [b.put(C.at(-8), {'Neck': (-22, 0, 0), 'Neck2': (-10, 0, 0), 'Head': (12, 0, 0)})] + w(-1) + C.sled(-36), 140, 48, 10, (0, 8), **V); C.shot('m2', [b.put(C.at(2), world=wheel(-60))] + w(-1) + C.sled(-24), 150, 46, 9, (4, 9), **V)
    C.shot('m3', [b.put(C.at(18), world=wheel(35))] + w(.16) + C.sled(-10), 140, 46, 9, (16, 9.5), **V); C.shot('m4', [b.put(C.at(42), {'Neck': (8, 0, 0), 'Head': (-10, -20, 0)})] + w(.6) + C.sled(14), 128, 50, 10, (36, 8.5), **V); return L.shots + C.shots
def ball(P, d, c, tr=0, neon=0): return ['o', comps(P), [d] * 3 if not isinstance(d, (list, tuple)) else list(d), c, tr, neon]
def giraffe():
    b = Beast('glass_giraffe'); L = Set('shroom'); L.shot('hero', [b.put(L.at(0, 0, 148), {'Neck': (-3, 4, 0), 'Head': (0, 10, 5), 'LegFL1': (12, 0, 0), 'LegBR1': (10, 0, 0), 'LampL': (0, 0, 6), 'LampR': (0, 0, 6)})] + man(L.at(2, 11, 160)), -90, 45, 5.5, (0, 14.6), 42, (1920, 1080)); views(L, 'v_', b, 30)
    C = Set('shroom', 30); V = dict(fov=48, view=(960, 800)); D = {'GlowSun': '7a5a1c', 'GlowRose': '7a2a52', 'GlowSea': '1f5f78'}; hx = lambda n: b.glow[n]
    run = lambda p, a: {**gallop(p, a), 'Neck': (-6, 0, 0), 'Neck2': (-3, 0, 0), 'Head': (8, 0, 0), 'LampL': (26, 0, 10), 'LampR': (30, 0, -8), 'Tail': (34, 0, 0), 'Tail2': (20, 0, 0)}
    coin = lambda d, x=0, y=3.4: [['c', comps(C.at(d, x, 90, y)), [.6, 3, 3], 'ffcf3f', 0, 0]]
    lit = lambda d, k: [['c', comps(C.at(d + dd, x, 0, .12) @ rot(0, 0, 90)), [.1, r, r * 1.3], c, .35, 1] for dd, x, r, c in ((-6, -7, 6, hx('GlowRose')), (1, -10, 5, hx('GlowSun')), (9, -8, 7, hx('GlowSea')), (-13, -9, 5, hx('GlowSea')), (4, 8, 6, hx('GlowRose')), (-8, 8, 6, hx('GlowSun')), (15, 1, 6, hx('GlowRose')), (-22, -6, 5, hx('GlowSun')))[:k]]
    C.shot('m1', [b.put(C.at(0), run(.75, .75), glow=D)] + sum((coin(d) for d in (12, 18, 24)), []) + C.sled(-26), 140, 52, 11, (2, 11), **V); C.shot('m2', [b.put(C.at(10), run(.25, .75), glow={**D, 'GlowRose': hx('GlowRose'), 'GlowSea': hx('GlowSea')})] + coin(24) + C.sled(-16) + lit(10, 1), 140, 52, 11, (12, 11), **V)
    C.shot('m3', [b.put(C.at(24), run(.75, 1))] + C.sled(-2) + lit(22, 8), 140, 52, 11, (24, 11), **V); C.shot('m4', [b.put(C.at(26), run(.25, 1))] + C.sled(0) + lit(22, 8) + [box(C.at(d, x, 0, y), (.12, .12, 16), c, 1, .35) for d, x, y, c in ((-4, -12, 9, hx('GlowSea')), (8, 13, 14, hx('GlowRose')), (2, 11, 5, hx('GlowSun')), (14, -14, 17, hx('GlowSun')))], -90, 46, 15, (20, 11), **V); return L.shots + C.shots
def axolotl():
    b = Beast('bubble_axolotl'); L = Set('snow2'); L.shot('hero', [b.put(L.at(0, 0, 150), {'Head': (3, 10, 5), 'Tail': (0, 14, 0), 'Tail2': (0, 16, 0), 'Tail3': (0, 14, 0), 'LegFL1': (14, 0, 0)})] + man(L.at(3, 15, 165)), -90, 35, 5.5, (0, 9.4), 42, (1920, 1080)); views(L, 'v_', b, 27)
    C = Set('snow2', 30); V = dict(fov=46, view=(960, 800)); trot = lambda a: {'LegFL1': (24 * a, 0, 0), 'LegFR1': (-24 * a, 0, 0), 'LegBL1': (-24 * a, 0, 0), 'LegBR1': (24 * a, 0, 0), 'Tail': (0, 14 * a, 0), 'Tail2': (0, 18 * a, 0), 'Tail3': (0, 18 * a, 0), 'Chest': (0, -5 * a, 0)}
    puff = {'CheekL': (0, 0, 0, -1.5, .3, -.5), 'Head': (10, 0, 0), 'GillAL1': (-14, 0, 12), 'GillBL1': (-20, 0, 22), 'GillCL1': (-20, 0, 34), 'GillAL2': (-8, 0, 6), 'GillBL2': (-8, 0, 10)}
    snow = lambda d, x, y, q: prop('snow', 'ob_snowball', C.at(d, x, 90, y) @ move(0, 5.6, 0) @ rot(q, 0, 0) @ move(0, -5.6, 0), .85); bub = lambda d, D, tr=.72, sq=(1, 1, 1): [ball(C.at(d, 0, 0, 5.2), [D * v for v in sq], '9ff0ff', tr), ball(C.at(d + D * .2, -D * .3, 0, 5.2 + D * .28), D * .09, 'ffffff', .1, 1), ball(C.at(d + D * .1, -D * .37, 0, 5.2 + D * .19), D * .045, 'ffffff', .1, 1)]
    r = np.random.default_rng(5); drops = [ball(C.at(-6 + 11 * math.cos(a) * k, -9 * math.sin(a) * k, 0, 6 + 9 * h), .35 + .6 * s, 'bff6ff', .15, 1) for a, k, h, s in zip(r.random(46) * 6.28, .7 + .6 * r.random(46), r.random(46) * 1.3 - .4, r.random(46))]
    C.shot('m1', [b.put(C.at(20), trot(1))] + C.sled(-6) + snow(-31, 10, 0, 40), 184, 58, 13, (4, 8), **V); C.shot('m2', [b.put(C.at(20), {**trot(-.6), **puff})] + C.sled(-6) + bub(-6, 17, .62) + snow(-22, 8, 0, 80), 184, 58, 13, (4, 8), **V)
    C.shot('m3', [b.put(C.at(20), {**trot(.4), **puff})] + C.sled(-6) + bub(-6, 23, .66, (.9, 1.04, 1.06)) + snow(-20, 15, 8, 170), 184, 58, 13, (4, 8), **V); C.shot('m4', [b.put(C.at(24), {**trot(1), 'Head': (4, 26, 0)})] + C.sled(-2) + drops + snow(-26, 18, 0, 260), 184, 58, 13, (4, 8), **V); return L.shots + C.shots
SHEET = {'bull': (bull, 'A', 'Shatter Bull', 'Бык-осколок', 'Он уже разбивался. Собрался обратно и теперь ничего не боится.', ('видит стену', 'рассыпается на черепки', 'сквозь стену идёт бык из света', 'черепки слетаются обратно')),
    'owl': (owl, 'B', 'Dawn Owl', 'Филин зари', 'Хранитель не любит, когда ему смотрят в глаза.', ('хранитель почти достал', 'голова поворачивается назад', 'распахивает рассвет', 'уносит сани')),
    'cobra': (cobra, 'C', 'Hoop Cobra', 'Кобра-колесо', 'Ползать ей надоело, поэтому она катится.', ('впереди колонна', 'кусает себя за хвост', 'катится насквозь', 'раскрылась и ползёт дальше')),
    'giraffe': (giraffe, 'D', 'Glass Giraffe', 'Жираф-витраж', 'Собери монет, и он зажжёт свет во всех окнах.', ('окна тёмные, впереди монеты', 'монеты зажигают окна', 'горят все: рывок', 'так это видно из саней')),
    'axolotl': (axolotl, 'E', 'Bubble Axolotl', 'Аксолотль', 'Надувает пузыри. Иногда прямо вокруг саней.', ('сбоку катится ком', 'надул щёки, растёт пузырь', 'ком отскочил', 'пузырь лопнул, сани целы'))}
def font(n): return ImageFont.truetype(glob.glob('/usr/share/fonts/**/DejaVuSans-Bold.ttf', recursive=True)[0], n)
def text(g, xy, t, n, fill='white'): g.text(xy, t, font=font(n), fill=fill, stroke_width=max(2, n // 9), stroke_fill='#22194A')
def sheet(k):
    make, mark, en, ru, line, steps = SHEET[k]; shots = make()
    for q in shots: q['name'] = f'trio_{k}_' + q['name']
    I = dict(zip([q['name'].split('_', 2)[2] for q in shots], draw(shots, f'trio_{k}'))); W = 1920; S = Image.new('RGB', (W, 1080 + 480 + 400), '#22194A'); g = ImageDraw.Draw(S); S.paste(I['hero'], (0, 0)); text(g, (40, 26), mark, 110, '#FFE14A'); text(g, (160, 40), f'{en} / {ru}', 52); text(g, (160, 108), line, 27)
    for i, (n, t) in enumerate((('v_side', 'сбоку, рядом игрок'), ('v_front', 'спереди'), ('v_back', 'сзади, так видит игрок в езде'))): S.paste(I[n].resize((640, 480), Image.LANCZOS), (i * 640, 1080)); text(g, (i * 640 + 14, 1090), t, 21)
    for i, t in enumerate(steps): S.paste(I[f'm{i + 1}'].resize((480, 400), Image.LANCZOS), (i * 480, 1560)); text(g, (i * 480 + 12, 1570), f'{i + 1}. {t}', 19)
    S.save(done / f'{k}.jpg', quality=90); print(done / f'{k}.jpg')
LINE = [('shatter_bull', 'A', 'Бык-осколок'), ('dawn_owl', 'B', 'Филин зари'), ('hoop_cobra', 'C', 'Кобра-колесо'), ('glass_giraffe', 'D', 'Жираф-витраж'), ('bubble_axolotl', 'E', 'Аксолотль')]
def line():
    """Все рядом: одна дорога, один свет, одна камера, игрок у каждого."""
    L = Set('snow2'); W = 1920; top, low = 640, 960; H = 700; S = Image.new('RGB', (W, H * 2 + 8), '#22194A'); g = ImageDraw.Draw(S)
    for i, (n, _, _) in enumerate(LINE): w = top if i < 3 else low; L.shot('row_' + n, [Beast(n).put(L.at(0, (-3, -4, -3, 0, 0)[i], 146))] + man(L.at(1, (12.5, 14, 13.5, 12, 14.5)[i], 165)), -90, 49, 7, (0, 11), 42, (w * 2, H * 2))
    for q in L.shots: q['name'] = 'trio_' + q['name']
    for i, (I, (_, mark, ru)) in enumerate(zip(draw(L.shots, 'trio_row'), LINE)): w = top if i < 3 else low; x, y = (i * top, 0) if i < 3 else ((i - 3) * low, H + 8); S.paste(I.resize((w, H), Image.LANCZOS), (x, y)); text(g, (x + 22, y + 12), mark, 84, '#FFE14A'); text(g, (x + 104, y + 36), ru, 32)
    S.save(done / 'all.jpg', quality=92); print(done / 'all.jpg')
if __name__ == '__main__':
    if sys.argv[1:] == ['line']: line(); sys.exit()
    for k in (SHEET if sys.argv[1:] in ([], ['all']) else sys.argv[1:]): sheet(k)
