"""Зверь -> FBX со скелетом и весами, описание в assets/models/<id>.json. Запуск: python3 -I tools/sculpt/export.py wolf [...]
Набор предметов (kit_*.py) -> один FBX с сетками <предмет>__<узел>__<слот>, описание в assets/models/kit_<имя>.json.
Файл зверя выполняется как есть, вместо рендера модель уходит в out/models/<id>.fbx. Цвет лежит в UV: столбец палитры и тон (tools/sculpt/palette.py).
Рядом пишется out/models/<id>.skin.json: сетка с весами для tools/preview."""
import sys, os, json, math, pathlib
here = pathlib.Path(__file__).resolve().parent; root = here.parents[1]; sys.path.insert(0, str(here))
import lib, feet, bpy, numpy as np
from split import split
from mathutils import Vector
out = root / 'out/models'; out.mkdir(parents=True, exist_ok=True)

def export(m, *a, **k):
    rig, obs = m.objects(); names = list(m.colors); cols = 32 if getattr(m, 'kit', None) else 16     # хозяева ворот красятся палитрой набора своего мира
    bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode='EDIT')
    for b in rig.data.edit_bones: b.use_connect = False
    for b in rig.data.edit_bones: b.tail = b.head + type(b.head)((0, .5, 0)); b.roll = 0     # все кости смотрят одинаково
    bpy.ops.object.mode_set(mode='OBJECT')
    view = {'bones': {n: [round(float(-a[0]), 4), round(float(a[2]), 4), round(float(a[1]), 4)] for n, (p, a, b) in m.bones.items()}, 'meshes': {}}; bn = list(m.bones)
    for o in obs:
        me = o.data; uv = me.uv_layers.new(name='UV'); slot = [x.value for x in me.attributes['Slot'].data]; shade = [x.value for x in me.attributes['Shade'].data]
        for f in me.polygons:
            for l in f.loop_indices: uv.data[l].uv = ((slot[f.index] + .5) / cols, .02 + .96 * shade[l])
        for v in me.vertices:     # сумма весов вершины всегда 1, иначе её тянет к началу координат
            total = sum(x.weight for x in v.groups)
            for x in v.groups: x.weight /= total
        me.calc_loop_triangles(); print(o.name, 'TRIS', len(me.loop_triangles), 'VERTS', len(me.vertices))
        gn = {g.index: bn.index(g.name) for g in o.vertex_groups}; V = {'p': [], 'n': [], 'c': [], 's': [], 'b': [], 'w': []}
        for t in me.loop_triangles:
            for l in reversed(t.loops):
                v = me.vertices[me.loops[l].vertex_index]; g = sorted(((x.weight, gn[x.group]) for x in v.groups), reverse=True)[:4]; g += [(0, 0)] * (4 - len(g)); no = me.corner_normals[l].vector
                V['p'] += [round(-v.co.x, 3), round(v.co.z, 3), round(v.co.y, 3)]; V['n'] += [round(-no.x, 2), round(no.z, 2), round(no.y, 2)]; V['c'].append(slot[t.polygon_index]); V['s'].append(round(shade[l], 2)); V['b'] += [x[1] for x in g]; V['w'] += [round(x[0], 2) for x in g]
        view['meshes'][o.name[len(m.id) + 1:] or 'Skin'] = V; [me.attributes.remove(me.attributes[k]) for k in ('Col', 'Slot', 'Shade')]
        mt = bpy.data.materials.new(o.name + '_m'); me.materials.clear(); me.materials.append(mt)
    P = np.concatenate([t[1] for t in m.t]); lo, hi = P.min(0), P.max(0); rb = lambda p: [round(float(-p[0]), 3), round(float(p[2]), 3), round(float(p[1]), 3)]
    q = [t[1] for t in m.t if t[3] in ('body', 'head')]; core = np.concatenate(q).max(0) - np.minimum(np.concatenate(q).min(0), [99, 99, 0]) if q else hi - lo     # тело без крыльев, хвостов и рогов: по нему ставится рост и место в упряжке
    core[2] = m.tall or core[2]
    f = out / f'{m.id}.fbx'
    bpy.ops.export_scene.fbx(filepath=str(f), object_types={'ARMATURE', 'MESH'}, apply_scale_options='FBX_SCALE_ALL', bake_anim=False, axis_forward='-Z', axis_up='Y', mesh_smooth_type='FACE', add_leaf_bones=False, colors_type='NONE', use_armature_deform_only=False)
    jf = root / f'assets/models/{m.id}.json'; old = json.loads(jf.read_text()) if jf.exists() else {}; nodes = {n: {**({'parent': p} if p else {}), 'pivot': rb(a)} for n, (p, a, b) in m.bones.items()}
    mark = {'size': [round(float(v), 2) for v in (hi - lo)[[0, 2, 1]]], 'nodes': nodes}; jf.write_text(json.dumps({'id': m.id, 'skin': True, 'assetId': old.get('assetId'), 'mark': old.get('mark'), 'tris': sum(m.tris), 'size': [round(float(v), 2) for v in (hi - lo)[[0, 2, 1]]], 'core': [round(float(v), 2) for v in core[[0, 2, 1]]], 'gait': m.gait,
        'nodes': nodes, **(feet.ground(view, mark) if m.gait and m.gait != 'gate' else {}), **{q: v for q in ('palette', 'looks') if (v := getattr(m, q, None))}, 'slots': m.colors}, ensure_ascii=False, indent=1))
    (out / f'{m.id}.skin.json').write_text(json.dumps(view, separators=(',', ':')))
    print('FBX', f, f.stat().st_size // 1024, 'КБ')

def corners(me, cols):
    """UV палитры и плоский список углов: место, нормаль, цвет, тон (для просмотра)."""
    uv = me.uv_layers.new(name='UV'); slot = [x.value for x in me.attributes['Slot'].data]; shade = [x.value for x in me.attributes['Shade'].data]; me.calc_loop_triangles(); V = {'p': [], 'n': [], 'c': [], 's': []}
    for f in me.polygons:
        for l in f.loop_indices: uv.data[l].uv = ((slot[f.index] + .5) / cols, .02 + .96 * shade[l])
    for t in me.loop_triangles:
        for l in reversed(t.loops): v = me.vertices[me.loops[l].vertex_index].co; no = me.corner_normals[l].vector; V['p'].append((-v.x, v.z, v.y)); V['n'] += [round(-no.x, 2), round(no.z, 2), round(no.y, 2)]; V['c'].append(slot[t.polygon_index]); V['s'].append(round(shade[l], 2))
    [me.attributes.remove(me.attributes[k]) for k in ('Col', 'Slot', 'Shade')]; return V

def inside(bvh, lo, hi, n=90):
    """Худший из 16 ракурсов: сколько процентов видимой площади игрок увидел бы дырой, Roblox рисует грань с одной стороны. Выше 1% смотреть глазами."""
    o, r, worst = (lo + hi) / 2, np.linalg.norm(hi - lo) / 2, (0, 0, 0)
    for el in (8, 40):
        for k in range(8):
            a, e = k * math.pi / 4, math.radians(el); P = []; d = np.array([math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), -math.sin(e)]); x = np.cross(d, (0, 0, 1)); x /= np.linalg.norm(x); y = np.cross(x, d); g = np.linspace(-r, r, n); bad = seen = 0
            for u in g:
                for v in g:
                    hit = bvh.ray_cast(o - d * r * 2 + x * u + y * v, d)
                    if hit[0]: seen += 1; bad += hit[1] @ Vector(d) > 0; P += [tuple(round(c, 1) for c in hit[0])] * (hit[1] @ Vector(d) > 0)
            if bad > 9: print(name if "name" in dir() else "", k * 45, el, bad, seen, P[::max(1, len(P) // 8)])
            worst = max(worst, (100 * bad / max(1, seen), k * 45, el))
    return 'ИЗНАНКА %.1f%% (азимут %d, наклон %d)' % worst

def export_kit(K):
    from mathutils.bvhtree import BVHTree
    names, view, props, keep, boxes = list(K.colors), {}, {}, [], {}; assert len(names) <= 32, 'цветов больше 32'; rb = lambda p: [round(float(-p[0]), 3), round(float(p[2]), 3), round(float(p[1]), 3)]
    for name, f, nodes in K.list:
        m = K.make(name, f, nodes); split(m); P = np.concatenate([t[1] for t in m.t]); lo, hi = P.min(0), P.max(0); view[name] = {}
        props[name] = {'size': [round(float(v), 2) for v in (hi - lo)[[0, 2, 1]]], 'nodes': {n: rb(b[1]) for n, b in m.bones.items()}, 'tris': 0, **({'up': u} if (u := {n: b[0] for n, b in m.bones.items() if b[0] not in (None, 'Body')}) else {}), **({'seat': rb(m.seat)} if m.seat else {})}; bvh = BVHTree.FromPolygons(P.tolist(), [(i, i + 1, i + 2) for i in range(0, len(P), 3)])
        for node in m.bones:
            q = [t for t in m.t if next(iter(t[2][0])) == node]
            if not q: continue
            s = type(m)(name, K.colors, nodes); s.bones = m.bones; s.t, s._bvh, s._lo, s._hi, s._sz = q, bvh if node not in getattr(m, 'free', ()) else BVHTree.FromPolygons([v for t in q for v in t[1].tolist()], [(i, i + 1, i + 2) for i in range(0, 3 * len(q), 3)]), lo[2], hi[2], np.linalg.norm(hi - lo); old = set(bpy.data.objects); rig, obs = s.objects(); props[name]['tris'] += sum(s.tris)
            for o in obs:
                slot = o.name.split('.')[0][len(name) + 1:] or 'Skin'; V = corners(o.data, 32); o.modifiers.clear(); o.parent = None; o.vertex_groups.clear(); o.data.materials.clear(); o.data.materials.append(bpy.data.materials.new('m')); o.name = o.data.name = f'{name}__{node}__{slot}'; keep.append(o)
                a = np.array(V['p']); l, h = a.min(0), a.max(0); V['p'] = ((a - (l + h) / 2) / np.maximum(h - l, 1e-6)).round(4).ravel().tolist(); view[name][f'{node}__{slot}'] = V; boxes.setdefault(name, {})[f'{node}__{slot}'] = [((l + h) / 2).round(3).tolist(), (h - l).round(3).tolist()]
            bpy.data.objects.remove(rig)
        print(name, 'TRIS', props[name]['tris'], 'SIZE', props[name]['size'], inside(bvh, lo, hi))
    f = out / f'{K.id}.fbx'; bpy.ops.export_scene.fbx(filepath=str(f), object_types={'MESH'}, apply_scale_options='FBX_SCALE_ALL', bake_anim=False, axis_forward='-Z', axis_up='Y', mesh_smooth_type='FACE', colors_type='NONE')
    jf = root / f'assets/models/{K.id}.json'; old = json.loads(jf.read_text()) if jf.exists() else {}
    jf.write_text(json.dumps({'id': K.id, 'kit': True, **({'look': K.look} if hasattr(K, 'look') else {}), **({'clear': K.clear} if hasattr(K, 'clear') else {}), 'assetId': old.get('assetId'), 'mark': old.get('mark'), 'slots': K.colors, 'props': props}, ensure_ascii=False, indent=1)); (out / f'{K.id}.skin.json').write_text(json.dumps(view, separators=(',', ':'))); (out / f'{K.id}.box.json').write_text(json.dumps(boxes))     # места сеток: кадры без загрузки (tools/preview/obst.py)
    print('FBX', f, f.stat().st_size // 1024, 'КБ, предметов', len(props), 'треугольников', sum(p['tris'] for p in props.values()))

lib.shots, lib.kit_export = export, export_kit
for name in sys.argv[1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    p = here / f'{name}.py'; exec(compile(p.read_text(), str(p), 'exec'), {'__file__': str(p), '__name__': '__main__'})
