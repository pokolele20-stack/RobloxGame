# Рендер одного животного из чужого .blend на CPU (Cycles), без запуска встроенных скриптов.
# Аргументы после "--": путь к .blend, имя коллекции, кадр, выходной png, угол камеры в градусах, studs=0/1
import bpy, sys, math
from mathutils import Vector
args = sys.argv[sys.argv.index('--') + 1:]
path, colname, out, angle, studs = args[0], args[1], args[3], float(args[4]), args[5] == '1'
seq = [int(x) for x in args[2].split(':')] if ':' in args[2] else None
frame = seq[0] if seq else int(args[2])
bpy.ops.wm.open_mainfile(filepath=path, use_scripts=False)
sc = bpy.context.scene
for c in sc.collection.children: c.hide_render = (c.name != colname)
sc.frame_set(frame)

# габариты выбранной коллекции в мировых координатах
dg = bpy.context.evaluated_depsgraph_get()
lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
for o in bpy.data.collections[colname].objects:
    if o.type != 'MESH': continue
    ev = o.evaluated_get(dg); me = ev.to_mesh()
    for v in me.vertices:
        w = ev.matrix_world @ v.co
        lo = Vector(map(min, lo, w)); hi = Vector(map(max, hi, w))
    ev.to_mesh_clear()
center, size = (lo + hi) / 2, hi - lo
print('bbox', [round(x, 1) for x in lo], [round(x, 1) for x in hi])

if studs:
    # предпросмотр материала с пупырками: в Roblox его добавляют уже в Studio
    import numpy as np
    N = 128; yy, xx = np.mgrid[0:N, 0:N]; d = np.hypot(xx - N / 2 + 0.5, yy - N / 2 + 0.5)
    h = np.clip((N * 0.30 - d) / 5, 0, 1)
    img = bpy.data.images.new('stud_h', N, N); img.colorspace_settings.name = 'Non-Color'
    img.pixels = np.dstack([h, h, h, np.ones_like(h)]).astype('f4').ravel(); img.pack()
    for m in bpy.data.materials:
        if 'Glow' in m.name or not m.node_tree: continue
        nt = m.node_tree; bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
        if not bsdf: continue
        tc = nt.nodes.new('ShaderNodeTexCoord'); mp = nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (0.5, 0.5, 0.5)
        tex = nt.nodes.new('ShaderNodeTexImage'); tex.image = img; tex.projection = 'BOX'; tex.projection_blend = 0.0
        bump = nt.nodes.new('ShaderNodeBump'); bump.inputs['Strength'].default_value = 0.9; bump.inputs['Distance'].default_value = 0.6
        nt.links.new(tc.outputs['Object'], mp.inputs['Vector']); nt.links.new(mp.outputs['Vector'], tex.inputs['Vector'])
        nt.links.new(tex.outputs['Color'], bump.inputs['Height']); nt.links.new(bump.outputs['Normal'], bsdf.inputs['Normal'])

# земля, свет, небо
bpy.ops.mesh.primitive_plane_add(size=4000, location=(center.x, center.y, lo.z))
g = bpy.context.object; gm = bpy.data.materials.new('ground'); gm.diffuse_color = (0.30, 0.62, 0.22, 1); g.data.materials.append(gm)
gm.use_nodes = True; gm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (0.25, 0.55, 0.18, 1)
sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); sc.collection.objects.link(sun)
sun.data.energy = 4.0; sun.data.angle = math.radians(3); sun.rotation_euler = (math.radians(50), 0, math.radians(angle + 35))
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs['Color'].default_value = (0.45, 0.70, 1.0, 1); w.node_tree.nodes['Background'].inputs['Strength'].default_value = 1.1

cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 60; cam.data.clip_end = 5000
r = max(size) * 2.3; a = math.radians(angle)
cam.location = center + Vector((math.sin(a) * r, -math.cos(a) * r, size.z * 0.35))
look = center + Vector((0, 0, size.z * 0.02)) - cam.location
cam.rotation_euler = look.to_track_quat('-Z', 'Y').to_euler()

sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 40; sc.cycles.use_denoising = True
sc.render.resolution_x, sc.render.resolution_y = 1280, 720; sc.render.film_transparent = False
sc.view_settings.view_transform = 'Standard'
sc.render.image_settings.file_format = 'PNG'
if seq:
    sc.render.resolution_x, sc.render.resolution_y = 768, 432; sc.cycles.samples = 24
    for i, f in enumerate(range(seq[0], seq[1], seq[2])):
        sc.frame_set(f); sc.render.filepath = f'{out}/f_{i:04d}.png'; bpy.ops.render.render(write_still=True)
else:
    sc.render.filepath = out; bpy.ops.render.render(write_still=True)
print('saved', out)
