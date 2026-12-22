#!/usr/bin/env python3
"""Модель из 3D Builds -> игровой FBX -> Roblox.

  CAD=<скрипт ядра 3D Builds> python3 -I tools/models/build.py <набор> <id> [--upload] [--render]

Читает assets/partdown/<набор>/<id>.json:
  {"slots": {"Main": "#ff8a2a", ...},
   "nodes": {"Body": {"pivot": [x, y, z], "pieces": [{"part": "fox_body.part", "slot": "Main", "paint": "fox_body.paint.json", "tris": 800}]},
             "Head": {"parent": "Body", ...}}}
Координаты рецепта: studs в осях Partdown (Z вверх, зверь смотрит в -Y), в самих .part 1 stud = 10 мм.
paint (не обязательно): [[слот, [a, b, c]], ...], треугольники в studs; грань берёт слот ближайшего треугольника.
tris (не обязательно): упростить кусок до этого числа треугольников (для sculpt).
Пишет out/models/<id>/ (stl, fbx, png) и assets/models/<id>.json.
"""
import sys, os, json, subprocess, struct, re
sys.path.append('/usr/local/lib/python3.13/site-packages')
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
CAD = os.environ.get('CAD', 'cad')
kit, mid = sys.argv[1], sys.argv[2]
flags = sys.argv[3:]
src = os.path.join(ROOT, 'assets', 'partdown', kit)
out = os.path.join(ROOT, 'out', 'models', mid); os.makedirs(out, exist_ok=True)
rec = json.load(open(os.path.join(src, mid + '.json')))

def stl(part):
    f = os.path.join(out, part.replace('.part', '') + '.stl')
    s = os.path.join(src, part + '.txt')
    if not os.path.exists(f) or os.path.getmtime(f) < os.path.getmtime(s):
        r = subprocess.run([CAD, src, '--only', part, '--stl', f], capture_output=True, text=True)
        bad = [l for l in r.stdout.splitlines() if re.search(r'error|fault|failed|left out', l, re.I)]
        gone = re.findall(r'(?:There is no|no) (s\d+)\.side\(patch\[(\d+)\]\)', r.stdout)
        if gone:   # грань съело слияние тел: её строка color не нужна
            L = open(s).read().split('\n'); G = {f'  color {a}.side(patch[{b}]) ' for a, b in gone}
            open(s, 'w').write('\n'.join(l for l in L if not any(l.startswith(g) for g in G))); os.utime(f)
        bad = [l[:300] for l in bad if 'There is no s' not in l and 'Warnings:' not in l and '--help' not in l]
        if bad or not os.path.exists(f): print('CAD', part, '\n'.join(bad) or (r.stdout + r.stderr)[:1500])
    b = open(f, 'rb').read(); n = struct.unpack('<I', b[80:84])[0]
    return [[tuple(c / 10 for c in struct.unpack_from('<3f', b, 84 + i * 50 + 12 + k * 12)) for k in range(3)] for i in range(n)]

import bpy, bmesh, numpy as np
from mathutils import Vector
from mathutils.geometry import closest_point_on_tri
bpy.ops.wm.read_factory_settings(use_empty=True)
groups = {}
for node, nd in rec['nodes'].items():
    for pc in nd['pieces']:
        bm = bmesh.new()
        for t in stl(pc['part']):
            try: bm.faces.new([bm.verts.new(p) for p in t])
            except ValueError: pass
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.004)
        bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=0.002)
        if pc.get('tris') and len(bm.faces) > pc['tris']:
            me = bpy.data.meshes.new('t'); bm.to_mesh(me); o = bpy.data.objects.new('t', me); bpy.context.scene.collection.objects.link(o)
            m = o.modifiers.new('d', 'DECIMATE'); m.ratio = pc['tris'] / len(bm.faces); m.use_symmetry = bool(pc.get('sym')); m.symmetry_axis = 'X'
            bm.free(); bm = bmesh.new(); bm.from_mesh(o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()); bpy.data.objects.remove(o)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        paint = json.load(open(os.path.join(src, pc['paint']))) if pc.get('paint') else None
        if paint: paint = [(s, [Vector(p) for p in t]) for s, t in paint]
        for f in bm.faces:
            slot = pc.get('slot', 'Main')
            if paint:
                c = f.calc_center_median(); n = f.normal
                def d(t):
                    m = (t[1] - t[0]).cross(t[2] - t[0]); m.normalize()
                    return (closest_point_on_tri(c, *t) - c).length + 0.05 * (1 - abs(m.dot(n)))
                slot = min(paint, key=lambda q: d(q[1]))[0]
            groups.setdefault(node + '__' + slot, []).append([v.co.copy() for v in f.verts])
        bm.free()

def rgb(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c] + [1]
total = 0; objs = []; lo = Vector((1e9,) * 3); hi = -lo
for name, tris in groups.items():
    bm = bmesh.new()
    for t in tris: bm.faces.new([bm.verts.new(p) for p in t])   # Roblox сам разворачивает FBX: -Y Blender становится -Z
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.003)
    bmesh.ops.dissolve_limit(bm, angle_limit=0.012, verts=bm.verts, edges=bm.edges)   # слить осколки плоских граней после слияния тел
    bmesh.ops.triangulate(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for v in me.vertices:
        for i in range(3): lo[i] = min(lo[i], v.co[i]); hi[i] = max(hi[i], v.co[i])
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); objs.append(o)
    slot = name.split('__')[1]; mt = bpy.data.materials.get(slot) or bpy.data.materials.new(slot)
    mt.diffuse_color = rgb(rec['slots'][slot]); mt.use_nodes = True
    mt.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = mt.diffuse_color
    me.materials.append(mt); total += len(me.polygons)
    if len(me.polygons) == 0: print('EMPTY', name)
print('MODEL', mid, 'TRIS', total, 'MESHES', len(objs), 'SIZE', [round(hi[i] - lo[i], 2) for i in (0, 2, 1)], 'FLOOR', round(lo.z, 3))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, mid + '.blend'))
fbx = os.path.join(out, mid + '.fbx')
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, apply_scale_options='FBX_SCALE_ALL', bake_anim=False, axis_forward='-Z', axis_up='Y', mesh_smooth_type='FACE')

jf = os.path.join(ROOT, 'assets', 'models', mid + '.json')
old = json.load(open(jf)) if os.path.exists(jf) else {}
rbx = lambda p: [round(-p[0], 3), round(p[2], 3), round(p[1], 3)]
desc = {'id': mid, 'assetId': old.get('assetId'), 'tris': total, 'size': [round(hi[i] - lo[i], 2) for i in (0, 2, 1)], 'nodes': {}, 'slots': rec['slots']}
for node, nd in rec['nodes'].items():
    desc['nodes'][node] = {**({'parent': nd['parent']} if nd.get('parent') else {}), 'pivot': rbx(nd['pivot'])}
for k, v in rec.get('markers', {}).items(): desc.setdefault('markers', {})[k] = rbx(v)
if '--upload' in flags:
    r = subprocess.run(['bash', os.path.join(ROOT, 'tools/roblox/upload_model.sh'), fbx, '' if old.get('assetId') else 'sled_' + mid] + ([str(old['assetId'])] if old.get('assetId') else []), capture_output=True, text=True)
    print(r.stdout.strip(), r.stderr.strip()); m = re.search(r'assetId (\d+)', r.stdout)
    if m: desc['assetId'] = int(m.group(1))
json.dump(desc, open(jf, 'w'), ensure_ascii=False, indent=1)

if '--render' in flags:
    from math import radians as R, sin, cos
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.use_denoising = False; sc.cycles.max_bounces = 3
    sc.render.threads_mode = 'FIXED'; sc.render.threads = 2; sc.view_settings.view_transform = 'Standard'
    sc.world = bpy.data.worlds.new('w'); sc.world.use_nodes = True; sc.world.node_tree.nodes['Background'].inputs[0].default_value = (.62, .8, 1, 1); sc.world.node_tree.nodes['Background'].inputs[1].default_value = .75
    for m in bpy.data.materials: m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = .55; m.node_tree.nodes['Principled BSDF'].inputs['Emission Color'].default_value = m.diffuse_color; m.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = 1.0 if m.name == 'Glow' else 0
    sun = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); sc.collection.objects.link(sun); sun.data.energy = 3.2; sun.data.angle = .1
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'
    ctr = (lo + hi) / 2; size = max(hi - lo); cam.data.ortho_scale = size * 1.25; sc.render.resolution_x = sc.render.resolution_y = 560
    from PIL import Image
    sheet = Image.new('RGB', (1120, 1120))
    for i, (az, el) in enumerate(((-35, 14), (0, 4), (-90, 6), (150, 22))):   # 3/4 спереди, спереди, сбоку, сзади
        cam.location = ctr + Vector((sin(R(az)) * cos(R(el)), -cos(R(az)) * cos(R(el)), sin(R(el)))) * size * 3
        sun.rotation_euler = (R(52), 0, R(az + 38))
        cam.rotation_euler = (ctr - cam.location).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = os.path.join(out, f'v{i}.png'); bpy.ops.render.render(write_still=True)
        sheet.paste(Image.open(sc.render.filepath).convert('RGB'), ((i % 2) * 560, (i // 2) * 560))
    sheet.save(os.path.join(out, 'sheet.jpg'), quality=88); print('SHEET', os.path.join(out, 'sheet.jpg'))
