# Открывает .blend без запуска встроенных скриптов и печатает, что внутри.
import bpy, sys
path = sys.argv[-1]
bpy.ops.wm.open_mainfile(filepath=path, use_scripts=False)
print('scripts/texts in file:', [t.name for t in bpy.data.texts])
print('scene', bpy.context.scene.name, 'frames', bpy.context.scene.frame_start, bpy.context.scene.frame_end, 'fps', bpy.context.scene.render.fps, 'engine', bpy.context.scene.render.engine)
def walk(col, d=0):
    print('  ' * d + '[' + col.name + ']')
    for o in col.objects:
        extra = ''
        if o.type == 'MESH':
            me = o.data
            tris = sum(len(p.vertices) - 2 for p in me.polygons)
            extra = f' tris={tris} mats={[m.name for m in me.materials if m]} vgroups={len(o.vertex_groups)} mods={[m.type for m in o.modifiers]}'
        if o.type == 'ARMATURE':
            extra = f' bones={len(o.data.bones)} action={o.animation_data.action.name if o.animation_data and o.animation_data.action else None}'
        print('  ' * (d + 1) + f'{o.type} {o.name} dims={[round(x,1) for x in o.dimensions]} loc={[round(x,1) for x in o.location]}{extra}')
    for c in col.children: walk(c, d + 1)
walk(bpy.context.scene.collection)
print('actions:', [(a.name, tuple(round(x) for x in a.frame_range)) for a in bpy.data.actions])
print('materials:', [(m.name, m.use_nodes) for m in bpy.data.materials])
print('images:', [(i.name, i.size[:]) for i in bpy.data.images])
print('cameras:', [o.name for o in bpy.data.objects if o.type == 'CAMERA'], 'lights:', [o.name for o in bpy.data.objects if o.type == 'LIGHT'])
