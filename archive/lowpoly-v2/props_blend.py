"""STL реквизита → гранёный low-poly → FBX, GLB-описание и рендер.
Запуск: python3 -I tools/models/props_blend.py id [id ...]   (в одном процессе не больше двух рендеров, запускать по 1–2 модели)
"""
import json, math, os, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import bpy, bmesh
from mathutils import Vector, Matrix
from props_spec import M

ROOT = HERE.parents[1]
STL, OUT = ROOT / "out/models/stl", ROOT / "out/models"


def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c] + [1]


def tri(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def mod(o, kind, **k):
    m = o.modifiers.new("m", kind)
    for a, b in k.items():
        setattr(m, a, b)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=m.name)


def load(id, p, spec):
    bpy.ops.wm.stl_import(filepath=str(STL / f"{id}_{p.node}_{p.slot}.stl".lower()))
    o = bpy.context.selected_objects[0]
    # мм → studs. Без разворота: импорт Roblox сам поворачивает FBX на 180°, и перёд -Y становится -Z
    o.data.transform(Matrix.Scale(.1, 4))
    o.matrix_world = Matrix()
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.004)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=.004)
    bm.to_mesh(o.data); bm.free()
    if not p.mesh:
        mod(o, "DECIMATE", decimate_type="DISSOLVE", angle_limit=math.radians(2.5))
    mod(o, "TRIANGULATE")
    goal = p.tris or None
    if p.mesh and not goal:
        goal = 300
    if goal and tri(o) > goal:
        mod(o, "DECIMATE", ratio=goal / tri(o))
        mod(o, "TRIANGULATE")
    o.name = o.data.name = f"{p.node}__{p.slot}"
    m = bpy.data.materials.new(o.name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    col = lin(spec["slots"][p.slot])
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = .55
    if p.slot == "Glow":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = 1.6
    o.data.materials.clear(); o.data.materials.append(m)
    for f in o.data.polygons:
        f.use_smooth = False
    return o


def render(id, objs, path):
    sc = bpy.context.scene
    lo = Vector([min((v.co[i] for o in objs for v in o.data.vertices)) for i in range(3)])
    hi = Vector([max((v.co[i] for o in objs for v in o.data.vertices)) for i in range(3)])
    c, r = (lo + hi) / 2, (hi - lo).length / 2
    bpy.ops.mesh.primitive_plane_add(size=r * 60, location=(c.x, c.y, lo.z - .01))
    g = bpy.context.object; gm = bpy.data.materials.new("g"); gm.use_nodes = True
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = lin("#a9d6f5"); g.data.materials.append(gm)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.lens = 50
    d = Vector((.72, 1.0 if os.environ.get('BACK') else -1.0, .55)).normalized()   # вид спереди-сбоку; BACK=1 сзади
    cam.location = c + d * r * 3.1
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    s = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); s.data.energy = 3.2; s.data.angle = .1
    s.rotation_euler = Vector((-.25, .8, -.9)).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(s)
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.62, .8, 1, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .75
    sc.render.engine = "CYCLES"; sc.cycles.samples = 24; sc.cycles.use_denoising = True; sc.render.threads_mode = "FIXED"; sc.render.threads = 2
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x = sc.render.resolution_y = 420
    sc.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def one(id):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    spec = M[id]
    objs = [load(id, p, spec) for p in spec["parts"]]
    low = min(v.co.z for o in objs for v in o.data.vertices)
    cut = -low if id not in ("coin", "gem") else 0
    if abs(low) > 1e-4 and id != "x":
        for o in objs:
            o.data.transform(Matrix.Translation((0, 0, -low)))
    n = {o.name: tri(o) for o in objs}
    lo = [min(v.co[i] for o in objs for v in o.data.vertices) for i in range(3)]
    hi = [max(v.co[i] for o in objs for v in o.data.vertices) for i in range(3)]
    R = lambda p: [round(-p[0], 3) + 0, round(p[2] - low, 3), round(p[1], 3)]   # Partdown → Roblox
    nodes = {"Body": {"pivot": [0, 0, 0]}}
    for k, v in spec["pivots"].items():
        nodes[k] = {"parent": "Body", "pivot": R(v)}
    js = dict(id=id, assetId=None, size=[round(hi[0] - lo[0], 3), round(hi[2] - lo[2], 3), round(hi[1] - lo[1], 3)],
              nodes=nodes, slots=spec["slots"], tris=sum(n.values()))
    if spec["points"]:
        js["points"] = {k: R(v) for k, v in spec["points"].items()}
    jp = ROOT / f"assets/models/{id}.json"
    if jp.exists():
        js["assetId"] = json.loads(jp.read_text()).get("assetId")
    jp.write_text(json.dumps(js, ensure_ascii=False, indent=1) + "\n")
    for o in bpy.data.objects:
        o.select_set(o in objs)
    (OUT / "fbx").mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.fbx(filepath=str(OUT / f"fbx/{id}.fbx"), use_selection=True, apply_scale_options="FBX_SCALE_ALL", object_types={"MESH"}, bake_anim=False, mesh_smooth_type="FACE")
    print("MODEL", id, sum(n.values()), "of", spec["budget"], js["size"], n, flush=True)
    (OUT / "render").mkdir(exist_ok=True)
    render(id, objs, OUT / f"render/{id}{'_back' if os.environ.get('BACK') else ''}.png")


for a in sys.argv[1:]:
    if a in M:
        one(a)
