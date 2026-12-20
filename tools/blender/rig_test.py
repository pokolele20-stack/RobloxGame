# Проверка цепочки: импорт модели -> склейка вершин -> кости с автовесами -> анимация -> FBX -> обратное чтение.
import bpy, sys, math
src, out_fbx = sys.argv[-2:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
for o in meshes:
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')  # иначе масштаб родителя из glTF не запечётся в вершины
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=1e-4); bpy.ops.object.mode_set(mode='OBJECT')
body = max(meshes, key=lambda o: len(o.data.vertices))
print('verts after merge', [(o.name, len(o.data.vertices)) for o in meshes])
import mathutils
lo = [min((o.matrix_world @ mathutils.Vector(c))[i] for o in meshes for c in o.bound_box) for i in range(3)]
hi = [max((o.matrix_world @ mathutils.Vector(c))[i] for o in meshes for c in o.bound_box) for i in range(3)]
print('bbox', [round(x, 2) for x in lo], [round(x, 2) for x in hi])
s = (hi[2] - lo[2]) / 24.0  # модель 24 вокселя в высоту

arm = bpy.data.objects.new('Rig', bpy.data.armatures.new('Rig')); bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
def bone(name, head, tail, parent=None):
    b = arm.data.edit_bones.new(name); b.head = [c * s for c in head]; b.tail = [c * s for c in tail]
    if parent: b.parent = arm.data.edit_bones[parent]
    return b
bone('Root', (0, 2, 2), (0, 2, 6)); bone('Spine', (0, 2, 6), (0, -2, 9), 'Root'); bone('Head', (0, -2, 9), (0, -6, 16), 'Spine')
bone('Tail1', (0, 6, 6), (0, 10, 10), 'Root'); bone('Tail2', (0, 10, 10), (0, 11, 20), 'Tail1')
bone('EarL', (4.5, -4, 19), (4.5, -4, 23), 'Head'); bone('EarR', (-4.5, -4, 19), (-4.5, -4, 23), 'Head')
bpy.ops.object.mode_set(mode='OBJECT')
for o in meshes:
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); arm.select_set(True); bpy.context.view_layer.objects.active = arm
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')
print('vertex groups', [(o.name, [g.name for g in o.vertex_groups]) for o in meshes])
unweighted = sum(1 for v in body.data.vertices if not v.groups)
print('unweighted verts', unweighted, 'of', len(body.data.vertices))

sc = bpy.context.scene; sc.render.fps = 30; sc.frame_start, sc.frame_end = 0, 60
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='POSE')
def key(name, frame, rot=None, loc=None):
    pb = arm.pose.bones[name]; pb.rotation_mode = 'XYZ'
    if rot is not None: pb.rotation_euler = [math.radians(a) for a in rot]; pb.keyframe_insert('rotation_euler', frame=frame)
    if loc is not None: pb.location = loc; pb.keyframe_insert('location', frame=frame)
for f, k in [(0, 0), (15, 1), (30, 0), (45, -1), (60, 0)]:
    key('Head', f, rot=(0, k * 18, k * 6)); key('Tail1', f, rot=(0, 0, -k * 20)); key('Tail2', f, rot=(0, 0, -k * 25))
    key('EarL', f, rot=(k * 10, 0, 0)); key('EarR', f, rot=(-k * 10, 0, 0))
for f, z in [(0, 0), (15, 0.4 * s), (30, 0), (45, 0.4 * s), (60, 0)]: key('Root', f, loc=(0, z, 0))
bpy.ops.object.mode_set(mode='OBJECT')
arm.animation_data.action.name = 'Fox_Idle'

bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.fbx(filepath=out_fbx, use_selection=True, add_leaf_bones=False, apply_scale_options='FBX_SCALE_ALL', bake_anim=True, bake_anim_use_all_actions=False, bake_anim_use_nla_strips=False)

# обратное чтение FBX в пустую сцену
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=out_fbx)
for o in bpy.context.scene.objects:
    if o.type == 'ARMATURE': print('FBX armature', o.name, 'bones', len(o.data.bones), 'action', o.animation_data.action.name if o.animation_data and o.animation_data.action else None, tuple(o.animation_data.action.frame_range) if o.animation_data and o.animation_data.action else None)
    if o.type == 'MESH': print('FBX mesh', o.name, 'tris', sum(len(p.vertices) - 2 for p in o.data.polygons), 'groups', len(o.vertex_groups), 'color attrs', [a.name for a in o.data.color_attributes])
# движется ли сетка: сравнить положение вершин в кадрах 0 и 15
dg = bpy.context.evaluated_depsgraph_get(); sc = bpy.context.scene
m = max((o for o in sc.objects if o.type == 'MESH'), key=lambda o: len(o.data.vertices))
def snap(f):
    sc.frame_set(f); dg = bpy.context.evaluated_depsgraph_get(); ev = m.evaluated_get(dg); return [ev.matrix_world @ v.co for v in ev.data.vertices]
a, b = snap(0), snap(15)
print('max vertex move between frames 0 and 15:', round(max((p - q).length for p, q in zip(a, b)), 3))
