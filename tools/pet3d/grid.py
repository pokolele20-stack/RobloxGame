# python3 -I grid.py -- file.blend out.png [color]  : side + front orthographic views with a 0.1 grid in model coordinates
import bpy, sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.append('/usr/local/lib/python3.13/site-packages')
import rlib
from mathutils import Vector
from PIL import Image, ImageDraw
a = sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.open_mainfile(filepath=os.path.abspath(a[0]), use_scripts=False)
sc=bpy.context.scene
obs=[o for o in sc.objects if o.type=='MESH']
mn,mx=rlib.bbox(obs); ctr=(mn+mx)/2; S=1.3; res=1300
sc.render.engine='BLENDER_WORKBENCH'; sh=sc.display.shading; sh.light='STUDIO'; sh.color_type=a[2] if len(a)>2 else 'SINGLE'; sh.show_cavity=True
sc.render.resolution_x=res; sc.render.resolution_y=res
if not sc.world: sc.world=bpy.data.worlds.new('w')
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
cam.data.type='ORTHO'; cam.data.ortho_scale=S
sheets=[]
for name,loc,h_axis,h_sign in (('side',Vector((5,0,0)),1,1),('front',Vector((0,-5,0)),0,1),('top',Vector((0,0,5)),0,1)):
    cam.location=ctr+loc; d=ctr-cam.location
    cam.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=os.path.join(os.path.dirname(os.path.abspath(a[1])), f'_g_{name}.png'); bpy.ops.render.render(write_still=True)
    im=Image.open(sc.render.filepath).convert('RGB'); dr=ImageDraw.Draw(im)
    R=cam.matrix_world.to_3x3(); right=R@Vector((1,0,0)); up=R@Vector((0,1,0))
    def px(p):
        q=p-ctr; return (res/2+q.dot(right)/S*res, res/2-q.dot(up)/S*res)
    hax = 1 if name=='side' else 0; vax = 2 if name!='top' else 1
    for k in range(-12,13):
        v=k/10
        p0=Vector(ctr); p1=Vector(ctr); p0[hax]=v; p1[hax]=v; p0[vax]-=1; p1[vax]+=1
        dr.line([px(p0),px(p1)], fill=(255,255,0) if k%5==0 else (120,120,60), width=1); dr.text((px(p0)[0]+2, res-14 if True else 0), f'{"xyz"[hax]}{v:+.1f}', fill=(255,255,0))
        p0=Vector(ctr); p1=Vector(ctr); p0[vax]=v; p1[vax]=v; p0[hax]-=1; p1[hax]+=1
        dr.line([px(p0),px(p1)], fill=(0,255,255) if k%5==0 else (60,120,120), width=1); dr.text((2, px(p0)[1]+1), f'{"xyz"[vax]}{v:+.1f}', fill=(0,255,255))
    sheets.append(im)
out=Image.new('RGB',(res*len(sheets),res)); [out.paste(s,(i*res,0)) for i,s in enumerate(sheets)]; out.save(a[1])
