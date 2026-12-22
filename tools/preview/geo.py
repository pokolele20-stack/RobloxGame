"""Геометрия моделей для просмотра кадров: out/models/**/<id>.fbx -> out/preview/geo.json (единичный размер, центр в нуле)."""
import bpy, json, pathlib, sys
root = pathlib.Path(__file__).resolve().parents[2]
geo = {}
files = {p.stem: p for p in (root/'out/models').rglob('*.fbx')}
for i, p in files.items():
    if not (root/f'assets/models/{i}.json').exists(): continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(p))
    for o in bpy.data.objects:
        if o.type != 'MESH': continue
        me = o.data; me.calc_loop_triangles()
        v = [o.matrix_world @ x.co for x in me.vertices]
        v = [(-a.x, a.z, a.y) for a in v]
        lo = [min(a[k] for a in v) for k in range(3)]; hi = [max(a[k] for a in v) for k in range(3)]
        n = [[round((a[k]-(lo[k]+hi[k])/2)/max(hi[k]-lo[k], 1e-6), 4) for k in range(3)] for a in v]
        tri = []
        for t in me.loop_triangles:
            for q in reversed(t.vertices): tri += n[q]
        geo[f'{i}/{o.name}'] = tri
out = root/'out/preview'; out.mkdir(parents=True, exist_ok=True)
(out/'geo.json').write_text(json.dumps(geo, separators=(',', ':')))
print(len(geo), 'сеток')
