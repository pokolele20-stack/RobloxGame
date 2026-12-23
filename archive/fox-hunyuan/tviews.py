# python3 -I tviews.py -- in.glb prefix : textured views of a model as it comes from the generator
import bpy, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.append('/usr/local/lib/python3.13/site-packages')
import rlib
a = sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(a[0]))
obs=[o for o in bpy.context.scene.objects if o.type=='MESH']
mn,mx=rlib.bbox(obs)
print('TRIS',sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in obs),'OBJ',len(obs),'DIMS',[round(v,3) for v in (mx-mn)],'MATS',[m.name for m in bpy.data.materials],'IMGS',[(i.name,tuple(i.size)) for i in bpy.data.images])
rlib.views(os.path.abspath(a[1]), views=((-40,15),(90,5),(0,5),(-140,20)), color='TEXTURE')
