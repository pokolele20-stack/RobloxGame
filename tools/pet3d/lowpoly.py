# python3 -I lowpoly.py -- body.blend out.blend target_tris : decimate, mirror, flat facets
import bpy, bmesh, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.append('/usr/local/lib/python3.13/site-packages')
import rlib
a = sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.open_mainfile(filepath=os.path.abspath(a[0]), use_scripts=False)
o=bpy.data.objects['FoxBody']; bpy.context.view_layer.objects.active=o; o.select_set(True)
me=o.data
# centre on x
xs=[v.co.x for v in me.vertices]; cx=(min(xs)+max(xs))/2
for v in me.vertices: v.co.x-=cx
T=int(a[2])
# straighten the head: Hunyuan left it turned, and a mirrored turned head gets a double nose
import math
from mathutils import Matrix, Vector
head=[v for v in me.vertices if v.co.z>0.62]
nose=min(head, key=lambda v: v.co.y).co.copy()
top=[v.co for v in me.vertices if v.co.z>0.93]
piv=Vector((sum(c.x for c in top)/len(top), sum(c.y for c in top)/len(top), 0))
ang=math.atan2(nose.x-piv.x, -(nose.y-piv.y)); print('HEAD TURN deg', round(math.degrees(ang),1), 'nose', [round(c,3) for c in nose])
for v in me.vertices:
    w=min(1,max(0,(v.co.z-0.56)/0.10)); w=w*w*(3-2*w)
    if w>0:
        p=v.co-Vector((piv.x,piv.y,v.co.z)); q=Matrix.Rotation(-ang*w,3,'Z')@p
        v.co.x=piv.x+q.x; v.co.y=piv.y+q.y
nose2=min(head, key=lambda v: v.co.y).co; print('nose after', [round(c,3) for c in nose2])
m=o.modifiers.new('d','DECIMATE'); m.ratio=(T*1.08)/len(me.polygons)
bpy.ops.object.modifier_apply(modifier='d')
bm=bmesh.new(); bm.from_mesh(me)
bmesh.ops.symmetrize(bm, input=bm.verts[:]+bm.edges[:]+bm.faces[:], direction='X', dist=0.004)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.004)
bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=0.002)
loose=[v for v in bm.verts if not v.link_faces]
bmesh.ops.delete(bm, geom=loose, context='VERTS')
bmesh.ops.triangulate(bm, faces=bm.faces)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
bm.to_mesh(me); bm.free()
for p in me.polygons: p.use_smooth=False
nm=sum(1 for e in me.edges if False)
print('TRIS',len(me.polygons),'VERTS',len(me.vertices))
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(a[1]))
rlib.views(os.path.splitext(a[1])[0], views=((-40,15),(90,0),(0,0),(-140,20)))
