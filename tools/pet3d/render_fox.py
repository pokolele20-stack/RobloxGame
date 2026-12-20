# python3 -I render_fox.py -- fox.blend out.png az el [frame] [action] [studs 0/1] [res]
# Beauty frame (EEVEE) + glow-only frame, combined into bloom. Two renders per process on purpose.
import bpy, sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.append('/usr/local/lib/python3.13/site-packages')
import numpy as np
from mathutils import Vector
from PIL import Image, ImageFilter
a = sys.argv[sys.argv.index('--')+1:]
out=os.path.abspath(a[1]); az=float(a[2]); el=float(a[3]); frame=int(a[4]) if len(a)>4 else 1
action=a[5] if len(a)>5 else ''; studs=(a[6]=='1') if len(a)>6 else True; RES=a[7] if len(a)>7 else '1280x720'
bpy.ops.wm.open_mainfile(filepath=os.path.abspath(a[0]), use_scripts=False)
sc=bpy.context.scene
arm=next((o for o in sc.objects if o.type=='ARMATURE'),None)
if arm and action and action in bpy.data.actions:
    arm.animation_data_create(); arm.animation_data.action=bpy.data.actions[action]
    try:
        act=arm.animation_data.action
        if hasattr(arm.animation_data,'action_slot') and act.slots: arm.animation_data.action_slot=act.slots[0]
    except Exception as e: print('slot',e)
sc.frame_set(frame)
meshes=[o for o in sc.objects if o.type=='MESH']
if studs:
    N=128; yy,xx=np.mgrid[0:N,0:N]; d=np.hypot(xx-N/2+0.5,yy-N/2+0.5); h=np.clip((N*0.30-d)/5,0,1)
    img=bpy.data.images.new('stud_h',N,N); img.colorspace_settings.name='Non-Color'
    img.pixels=np.dstack([h,h,h,np.ones_like(h)]).astype('f4').ravel(); img.pack()
    for m in bpy.data.materials:
        if 'Glow' in m.name or m.name=='Ink' or not m.node_tree: continue
        nt=m.node_tree; B=nt.nodes.get('Principled BSDF')
        if not B: continue
        tc=nt.nodes.new('ShaderNodeTexCoord'); mp=nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(14,14,14)
        tex=nt.nodes.new('ShaderNodeTexImage'); tex.image=img; tex.projection='BOX'; tex.projection_blend=0.0
        bump=nt.nodes.new('ShaderNodeBump'); bump.inputs['Strength'].default_value=0.55; bump.inputs['Distance'].default_value=0.02
        nt.links.new(tc.outputs['Object'],mp.inputs['Vector']); nt.links.new(mp.outputs['Vector'],tex.inputs['Vector'])
        nt.links.new(tex.outputs['Color'],bump.inputs['Height']); nt.links.new(bump.outputs['Normal'],B.inputs['Normal'])
ctr=Vector((0,-0.05,0.72)); size=2.3
bpy.ops.mesh.primitive_plane_add(size=400, location=(0,0,0)); g=bpy.context.object
gm=bpy.data.materials.new('ground'); gm.use_nodes=True; gm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(0.25,0.55,0.18,1); gm.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=0.9
g.data.materials.append(gm)
SCROLL=float(os.environ.get('SCROLL','0'))
if SCROLL:
    sm=bpy.data.materials.new('stripe'); sm.use_nodes=True; sm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(0.17,0.42,0.12,1)
    for k in range(-12,13):
        y=k*0.8+((frame-1)*SCROLL)%0.8
        bpy.ops.mesh.primitive_plane_add(size=1, location=(0,y,0.002)); s_=bpy.context.object; s_.scale=(60,0.16,1); s_.data.materials.append(sm)
sun=bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN')); sc.collection.objects.link(sun)
sun.data.energy=2.6; sun.data.angle=math.radians(4); sun.rotation_euler=(math.radians(52),0,math.radians(az+40))
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
bg=w.node_tree.nodes['Background']; bg.inputs['Color'].default_value=(0.36,0.62,1.0,1); bg.inputs['Strength'].default_value=0.75
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
cam.data.lens=60; r=size*2.6; azr=math.radians(az); elr=math.radians(el)
cam.location=ctr+Vector((r*math.sin(azr)*math.cos(elr), -r*math.cos(azr)*math.cos(elr), r*math.sin(elr)))
cam.rotation_euler=(ctr-cam.location).to_track_quat('-Z','Y').to_euler()
sc.render.engine='BLENDER_EEVEE'; sc.view_settings.view_transform='Standard'
try: sc.eevee.taa_render_samples=24
except Exception: pass
W,H=[int(v) for v in RES.split('x')]; sc.render.resolution_x=W; sc.render.resolution_y=H
sc.render.filepath=out; bpy.ops.render.render(write_still=True)
# glow-only pass
blk=bpy.data.materials.new('blk'); blk.use_nodes=True; nt=blk.node_tree; nt.nodes.clear()
o_=nt.nodes.new('ShaderNodeOutputMaterial'); e_=nt.nodes.new('ShaderNodeEmission'); e_.inputs['Color'].default_value=(0,0,0,1); nt.links.new(e_.outputs[0],o_.inputs[0])
for o in meshes+[g]:
    for i,s in enumerate(o.material_slots):
        if s.material and 'Glow' in s.material.name:
            s.material.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=1.0
            s.material.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(0,0,0,1)
        else: s.material=blk
bg.inputs['Strength'].default_value=0; sun.data.energy=0
gp=out[:-4]+'_gl.png'; sc.render.filepath=gp; bpy.ops.render.render(write_still=True)
im=np.asarray(Image.open(out).convert('RGB'),np.float32)/255; G=Image.open(gp).convert('RGB')
for rad,k in ((5,0.5),(16,0.55),(44,0.4)):
    b=np.asarray(G.filter(ImageFilter.GaussianBlur(rad*W/1280)),np.float32)/255
    im=1-(1-im)*(1-np.clip(b*k*1.6,0,1))
Image.fromarray((np.clip(im,0,1)*255).astype(np.uint8)).save(out); os.remove(gp)
print('saved',out)
