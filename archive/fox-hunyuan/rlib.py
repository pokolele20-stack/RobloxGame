import bpy, math
from mathutils import Vector
def bbox(obs):
    mn=Vector((1e9,)*3); mx=Vector((-1e9,)*3)
    for o in obs:
        for c in o.bound_box:
            w=o.matrix_world@Vector(c)
            for i in range(3): mn[i]=min(mn[i],w[i]); mx[i]=max(mx[i],w[i])
    return mn,mx
def views(prefix, views=((-35,15),(90,5),(180,10),(0,5)), res=800, color='SINGLE', pad=1.15):
    sc=bpy.context.scene
    obs=[o for o in sc.objects if o.type=='MESH' and not o.hide_render]
    mn,mx=bbox(obs); ctr=(mn+mx)/2; size=max(mx-mn)
    sc.render.engine='BLENDER_WORKBENCH'
    sh=sc.display.shading; sh.light='STUDIO'; sh.color_type=color
    sh.single_color=(0.8,0.8,0.82); sh.show_cavity=True; sh.cavity_type='BOTH'; sh.show_shadows=False
    sc.render.resolution_x=res; sc.render.resolution_y=res
    if not sc.world: sc.world=bpy.data.worlds.new('w')
    cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
    cam.data.type='ORTHO'; cam.data.ortho_scale=size*pad
    out=[]
    for i,(az,el) in enumerate(views):
        r=size*3; azr=math.radians(az); elr=math.radians(el)
        cam.location=ctr+Vector((r*math.sin(azr)*math.cos(elr), -r*math.cos(azr)*math.cos(elr), r*math.sin(elr)))
        d=ctr-cam.location; cam.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
        sc.render.filepath=f'{prefix}_{i}.png'; bpy.ops.render.render(write_still=True); out.append(sc.render.filepath)
    bpy.data.objects.remove(cam)
    from PIL import Image
    ims=[Image.open(p) for p in out]; n=len(ims); cols=2 if n>2 else n; rows=(n+cols-1)//cols
    s=Image.new('RGB',(cols*res,rows*res))
    for i,im in enumerate(ims): s.paste(im,((i%cols)*res,(i//cols)*res))
    s.save(prefix+'_sheet.png')
