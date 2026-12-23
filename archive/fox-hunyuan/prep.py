# python3 -I prep.py -- in.glb out.blend  : orient, cut the tail off, scale so the fox is 1.0 tall
import bpy, bmesh, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.append('/usr/local/lib/python3.13/site-packages')
import rlib
from mathutils import Vector
a = sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a[0])
obs=[o for o in bpy.context.scene.objects if o.type=='MESH']
for o in bpy.context.scene.objects: o.select_set(o.type=='MESH')
bpy.context.view_layer.objects.active=obs[0]
if len(obs)>1: bpy.ops.object.join()
o=bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for e in [e for e in bpy.context.scene.objects if e!=o]: bpy.data.objects.remove(e)
o.parent=None; o.name='FoxBody'
bm=bmesh.new(); bm.from_mesh(o.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
CUT=float(a[2]) if len(a)>2 else -0.10
g=bm.verts[:]+bm.edges[:]+bm.faces[:]
r=bmesh.ops.bisect_plane(bm, geom=g, plane_co=(0,CUT,0), plane_no=(0,1,0), clear_outer=True, clear_inner=False)
edges=[e for e in bm.edges if e.is_boundary]
bmesh.ops.holes_fill(bm, edges=edges, sides=0)
# scale + ground
zs=[v.co.z for v in bm.verts]; h=max(zs)-min(zs); s=1.0/h
ys=[v.co.y for v in bm.verts]
for v in bm.verts:
    v.co=Vector((v.co.x*s, (v.co.y-CUT)*s, (v.co.z-min(zs))*s))
bmesh.ops.triangulate(bm, faces=bm.faces)
bm.to_mesh(o.data); bm.free()
print('TRIS',len(o.data.polygons),'DIMS',[round(d,3) for d in o.dimensions])
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(a[1]))
rlib.views(os.path.splitext(a[1])[0], views=((-40,15),(90,0),(0,0),(180,10),(90,89),(-140,20)))
