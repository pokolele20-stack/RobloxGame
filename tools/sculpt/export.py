"""Зверь -> FBX со скелетом и весами, описание в assets/models/<id>.json. Запуск: python3 -I tools/sculpt/export.py wolf [...]
Файл зверя выполняется как есть, вместо рендера модель уходит в out/models/<id>.fbx. Цвет лежит в UV: столбец палитры и тон (tools/sculpt/palette.py).
Рядом пишется out/models/<id>.skin.json: сетка с весами для tools/preview."""
import sys, os, json, math, pathlib
here = pathlib.Path(__file__).resolve().parent; root = here.parents[1]; sys.path.insert(0, str(here))
import lib, bpy, numpy as np
out = root / 'out/models'; out.mkdir(parents=True, exist_ok=True)

def export(m, *a, **k):
    rig, obs = m.objects(); names = list(m.colors)
    bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode='EDIT')
    for b in rig.data.edit_bones: b.use_connect = False
    for b in rig.data.edit_bones: b.tail = b.head + type(b.head)((0, .5, 0)); b.roll = 0     # все кости смотрят одинаково
    bpy.ops.object.mode_set(mode='OBJECT')
    view = {'bones': {n: [round(float(-a[0]), 4), round(float(a[2]), 4), round(float(a[1]), 4)] for n, (p, a, b) in m.bones.items()}, 'meshes': {}}; bn = list(m.bones)
    for o in obs:
        me = o.data; uv = me.uv_layers.new(name='UV'); slot = [x.value for x in me.attributes['Slot'].data]; shade = [x.value for x in me.attributes['Shade'].data]
        for f in me.polygons:
            for l in f.loop_indices: uv.data[l].uv = ((slot[f.index] + .5) / 16, .02 + .96 * shade[l])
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
    f = out / f'{m.id}.fbx'
    bpy.ops.export_scene.fbx(filepath=str(f), object_types={'ARMATURE', 'MESH'}, apply_scale_options='FBX_SCALE_ALL', bake_anim=False, axis_forward='-Z', axis_up='Y', mesh_smooth_type='FACE', add_leaf_bones=False, colors_type='NONE', use_armature_deform_only=False)
    jf = root / f'assets/models/{m.id}.json'; old = json.loads(jf.read_text()) if jf.exists() else {}
    jf.write_text(json.dumps({'id': m.id, 'skin': True, 'assetId': old.get('assetId'), 'mark': old.get('mark'), 'tris': sum(m.tris), 'size': [round(float(v), 2) for v in (hi - lo)[[0, 2, 1]]], 'core': [round(float(v), 2) for v in core[[0, 2, 1]]], 'gait': m.gait,
        'nodes': {n: {**({'parent': p} if p else {}), 'pivot': rb(a)} for n, (p, a, b) in m.bones.items()}, 'slots': m.colors}, ensure_ascii=False, indent=1))
    (out / f'{m.id}.skin.json').write_text(json.dumps(view, separators=(',', ':')))
    print('FBX', f, f.stat().st_size // 1024, 'КБ')

lib.shots = export
for name in sys.argv[1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    p = here / f'{name}.py'; exec(compile(p.read_text(), str(p), 'exec'), {'__file__': str(p), '__name__': '__main__'})
