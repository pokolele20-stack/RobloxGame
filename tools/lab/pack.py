"""Модели зверей и вещей двора для местного прогона (tools/lab): скелеты и сетки -> out/lab. python3 -I tools/lab/pack.py
Скелеты берутся из assets/rbxm через rojo, сетки зверей из SKIN (out/models главной папки), сетки вещей из DECOR (out/models/kit_decor.{skin,box}.json)."""
import base64, colorsys, json, os, pathlib, re, struct, subprocess, sys
import xml.etree.ElementTree as ET
import numpy as np
root = pathlib.Path(__file__).resolve().parents[2]; out = root / 'out/lab'; out.mkdir(parents=True, exist_ok=True)
main = pathlib.Path(subprocess.run(['git', '-C', str(root), 'rev-parse', '--git-common-dir'], capture_output=True, text=True).stdout.strip()).resolve().parent
SKIN = pathlib.Path(os.environ.get('SKIN', main / 'out/models'))
DECOR = pathlib.Path(os.environ.get('DECOR', next((p for p in (root / 'out/models', root / 'out/decor/models', root.parent / 'yd_things/out/models') if (p / 'kit_decor.skin.json').exists()), root)))
pets = re.findall(r'\n\t(\w+) = \{ [-\d.]+, [-\d.]+, [-\d.]+, [-\d.]+, [-\d.]+, [-\d.]+ \}', (root / 'src/shared/Walk.luau').read_text())
pets += [i for i in os.environ.get('EXTRA', '').split() if i not in pets] # звери не из двора: EXTRA='post_walrus' tools/lab/pack.py
decor = ['decor_' + i for i in re.findall(r'\t(\w+) = \{ n = \d+', (root / 'src/shared/Decor.luau').read_text())]
pal = json.loads((root / 'assets/palettes.json').read_text())

def attrs(b):
    b = base64.b64decode(b or ''); o = {}
    if not b: return o
    i = 4
    for _ in range(struct.unpack('<I', b[:4])[0]):
        l = struct.unpack('<I', b[i:i + 4])[0]; k = b[i + 4:i + 4 + l].decode(); i += 4 + l; t = b[i]; i += 1
        if t == 2: l = struct.unpack('<I', b[i:i + 4])[0]; o[k] = json.dumps(b[i + 4:i + 4 + l].decode()); i += 4 + l
        elif t == 3: o[k] = 'true' if b[i] else 'false'; i += 1
        elif t == 5: o[k] = repr(struct.unpack('<f', b[i:i + 4])[0]); i += 4
        elif t == 6: o[k] = repr(struct.unpack('<d', b[i:i + 8])[0]); i += 8
        elif t == 17: o[k] = 'Vector3.new(%r, %r, %r)' % struct.unpack('<3f', b[i:i + 12]); i += 12
        else: raise SystemExit(f'атрибут {k}: тип {t}')
    return o
def prop(it, tag, name): return it.find(f"Properties/{tag}[@name='{name}']")
def name(it): e = prop(it, 'string', 'Name'); return e.text if e is not None else ''
def cf(it, n='CFrame'):
    e = prop(it, 'CoordinateFrame', n)
    return 'CFrame.new(' + ', '.join('%.7g' % float(e.find(k).text) for k in ('X', 'Y', 'Z', 'R00', 'R01', 'R02', 'R10', 'R11', 'R12', 'R20', 'R21', 'R22')) + ')'
def dump(it):
    c = it.get('class'); s = f'{{ c = "{c}", n = {json.dumps(name(it))}'
    a = attrs(prop(it, 'BinaryString', 'AttributesSerialize').text) if prop(it, 'BinaryString', 'AttributesSerialize') is not None else {}
    if a: s += ', a = { ' + ', '.join(f'{k} = {v}' for k, v in a.items()) + ' }'
    if prop(it, 'CoordinateFrame', 'CFrame') is not None: s += ', cf = ' + cf(it)
    z = prop(it, 'Vector3', 'size')
    if z is not None: s += ', size = Vector3.new(%s)' % ', '.join(z.find(k).text for k in 'XYZ')
    kids = [dump(k) for k in it.findall('Item') if k.get('class') in ('Bone', 'MeshPart', 'Part', 'Model')]
    r = prop(it, 'Ref', 'PrimaryPart')
    if r is not None and r.text and r.text != 'null':
        for i, k in enumerate([k for k in it.findall('Item') if k.get('class') in ('Bone', 'MeshPart', 'Part', 'Model')]):
            if k.get('referent') == r.text: s += f', main = {i + 1}'
    if kids: s += ', k = { ' + ', '.join(kids) + ' }'
    return s + ' }'
place = out / 'place.rbxlx'; subprocess.run(['rojo', 'build', str(root / 'default.project.json'), '-o', str(place)], check=True, capture_output=True)
rows = []; want = set(pets + decor)
for it in ET.parse(place).getroot().iter('Item'):
    if it.get('class') == 'Model' and name(it) in want: rows.append(f'M.{name(it)} = {dump(it)}'); want.discard(name(it))
place.unlink(); (out / 'models.luau').write_text('local M = {}\n' + '\n'.join(rows) + '\nreturn M\n'); print('моделей', len(rows), 'нет', sorted(want))

def ramp(x, v):
    c = [int(x[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    if v < .6:
        k = (.6 - v) / .6; h, s, m = colorsys.rgb_to_hsv(*c); to = ((.75 - h + .5) % 1 + 1) % 1 - .5
        return colorsys.hsv_to_rgb((h + max(-.085, min(.085, to * .5)) * k) % 1, min(1, s * (1 + .3 * k) + .05 * k), m * (1 - .6 * k))
    k = (v - .6) / .4; return [a * (1 - k) + (a + (w - a) * .42) * k for a, w in zip(c, (1, .98, .93))]
def mesh(path, p, c, s, colors, glow, bones=None, b=None, w=None):
    """Файл сетки: числа вершин, треугольников и костей, места костей, вершины (место, кости, веса), тройки номеров, цвет вершины треугольника."""
    p = np.asarray(p, np.float32).reshape(-1, 3); n = len(p); memo = {}
    key = np.round(p, 3); extra = np.zeros((n, 0)) if b is None else np.concatenate([np.asarray(b).reshape(-1, 4), np.round(np.asarray(w).reshape(-1, 4), 3)], 1)
    _, first, back = np.unique(np.concatenate([key, extra], 1), axis=0, return_index=True, return_inverse=True); back = back.ravel()
    col = np.zeros((n, 4), np.uint8)
    for i, (x, v) in enumerate(zip(c, s)):
        if (x, v) not in memo: memo[(x, v)] = [int(max(0, min(1, q)) * 255) for q in ramp(colors[x], v)]
        col[i, :3] = memo[(x, v)]
    col[:, 3] = 255 if glow is True else 0
    bi = np.zeros((len(first), 4), np.int32) if b is None else np.asarray(b, np.int32).reshape(-1, 4)[first]; wi = np.tile([1, 0, 0, 0], (len(first), 1)).astype(np.float32) if w is None else np.asarray(w, np.float32).reshape(-1, 4)[first]
    wi = wi / np.maximum(1e-6, wi.sum(1, keepdims=True))
    turn = np.arange(n).reshape(-1, 3)[:, ::-1].ravel(); back, col = back[turn], col[turn]     # в skin.json обход обратный (turn в page.html)
    with open(path, 'wb') as f:
        names = list(bones or {}); f.write(struct.pack('<3i', len(first), n // 3, len(names)))
        for q in names: f.write(struct.pack('<24s3f', q.encode(), *bones[q]))
        f.write(p[first].astype(np.float32).tobytes()); f.write(bi.tobytes()); f.write(wi.astype(np.float32).tobytes()); f.write(back.astype(np.int32).tobytes()); f.write(col.tobytes())
for id in pets:
    d = json.loads((SKIN / f'{id}.skin.json').read_text()); q = [d['meshes'][k] for k in d['meshes']]; J = lambda k: [x for m in q for x in m[k]]
    mesh(out / f'{id}.mesh', J('p'), J('c'), J('s'), pal[id + ':normal']['colors'], False, d['bones'], J('b'), J('w'))
skin, box = (json.loads((DECOR / f'kit_decor.{k}.json').read_text()) for k in ('skin', 'box'))
for id in decor:
    for part, m in skin[id].items():
        at, size = box[id][part]; mesh(out / f'{id}.{part}.mesh', np.array(m['p']).reshape(-1, 3) * size, m['c'], m['s'], pal['kit_decor']['colors'], 'Glow' in part)
# Предметы наборов не из двора: PROPS='kit_post:post_board kit_eggs:egg_radiant', места деталей из out/promo/props.json (tools/promo/props.sh).
if os.environ.get('PROPS'):
    where = json.loads((root / 'out/promo/props.json').read_text()); table = []
    for kit, id in (q.split(':') for q in os.environ['PROPS'].split()):
        ms = json.loads((SKIN / f'{kit}.skin.json').read_text())[id]; row = []
        for key, c, z, col, tr, neon in [q[:6] for q in where[id]['parts']]:
            part = key.split('/')[1]; m = ms[part]; plain = not part.endswith('__Skin'); mesh(out / f'{id}.{part}.mesh', np.array(m['p']).reshape(-1, 3) * z, [0] * len(m['c']) if plain else m['c'], [.6] * len(m['s']) if plain else m['s'], [col] if plain else pal[kit]['colors'], bool(neon))
            row.append('{ "%s", CFrame.new(%s) }' % (part, ', '.join('%.5g' % v for v in c)))
        table.append(f'{id} = {{ {", ".join(row)} }}')
    (out / 'props.luau').write_text('return { ' + ', '.join(table) + ' }\n')
print('сетки', len(list(out.glob('*.mesh'))), 'из', SKIN, DECOR)
