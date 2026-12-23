# python3 -I rig_fox.py -- fox.blend fox_rigged.blend : skeleton, weights, idle and run loops
import bpy, sys, os, math, json
from mathutils import Vector, Matrix
a = sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.open_mainfile(filepath=os.path.abspath(a[0]), use_scripts=False)
sc=bpy.context.scene; YS=0.0534
def P(x,yg,z): return Vector((x, yg-YS, z))
TP=[[Vector(p) for p in tp] for tp in json.loads(sc['tailpath'])]; TVT=json.loads(sc['tailvt'])
B=[('Root',None,P(0,-0.40,0),P(0,-0.40,0.12)),
   ('Hips','Root',P(0,-0.12,0.47),P(0,-0.38,0.47)),
   ('Chest','Hips',P(0,-0.38,0.47),P(0,-0.64,0.50)),
   ('Neck','Chest',P(0,-0.64,0.52),P(0,-0.74,0.66)),
   ('Head','Neck',P(0,-0.74,0.66),P(0,-0.78,0.86))]
for s,n in ((1,'L'),(-1,'R')):
    B+=[('Ear'+n,'Head',P(0.13*s,-0.74,0.85),P(0.15*s,-0.74,1.0)),
        ('FLegUp'+n,'Chest',P(0.13*s,-0.66,0.44),P(0.13*s,-0.70,0.22)),
        ('FLegLo'+n,'FLegUp'+n,P(0.13*s,-0.70,0.22),P(0.13*s,-0.74,0.03)),
        ('HLegUp'+n,'Hips',P(0.12*s,-0.14,0.44),P(0.12*s,-0.03,0.22)),
        ('HLegLo'+n,'HLegUp'+n,P(0.12*s,-0.03,0.22),P(0.12*s,-0.02,0.03))]
for i,tp in enumerate(TP):
    B+=[(f'Tail{i}A','Hips',tp[0],tp[1]),(f'Tail{i}B',f'Tail{i}A',tp[1],tp[2])]
ad=bpy.data.armatures.new('FoxRig'); arm=bpy.data.objects.new('FoxRig',ad); sc.collection.objects.link(arm)
bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='EDIT')
for n,par,h,t in B:
    e=ad.edit_bones.new(n); e.head=h; e.tail=t; e.roll=0
    if par: e.parent=ad.edit_bones[par]; e.use_connect=False
bpy.ops.object.mode_set(mode='OBJECT')
ad.bones['Root'].use_deform=False
body=bpy.data.objects['FoxBody']; tails=bpy.data.objects['FoxTails']
# body: automatic weights from the body bones only
for b in ad.bones:
    if b.name.startswith('Tail'): b.use_deform=False
for o in sc.objects: o.select_set(False)
body.select_set(True); arm.select_set(True); bpy.context.view_layer.objects.active=arm
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
unw=sum(1 for v in body.data.vertices if not any(g.weight>0 for g in v.groups))
print('BODY groups',len(body.vertex_groups),'unweighted verts',unw,'of',len(body.data.vertices))
if 0<unw<=len(body.data.vertices)*0.02:      # stragglers follow the nearest bone
    segs=[(b.name,b.head_local.copy(),b.tail_local.copy()) for b in ad.bones if b.use_deform]
    for v in body.data.vertices:
        if any(g.weight>0 for g in v.groups): continue
        best=min(segs,key=lambda s_: (v.co-(s_[1]+(s_[2]-s_[1])*max(0,min(1,(v.co-s_[1]).dot(s_[2]-s_[1])/(s_[2]-s_[1]).length_squared)))).length)
        body.vertex_groups[best[0]].add([v.index],1.0,'REPLACE')
if unw>len(body.data.vertices)*0.02:      # fallback: nearest bones by distance
    segs=[(b.name,b.head_local.copy(),b.tail_local.copy()) for b in ad.bones if b.use_deform]
    for n,_,_ in segs:
        if n not in body.vertex_groups: body.vertex_groups.new(name=n)
    for v in body.data.vertices:
        ds=[]
        for n,h,t in segs:
            ab=t-h; u=max(0,min(1,(v.co-h).dot(ab)/ab.length_squared)); ds.append(((v.co-(h+ab*u)).length,n))
        ds.sort(); w=[1/(d+1e-4)**4 for d,_ in ds[:2]]; tot=sum(w)
        for (d,n),ww in zip(ds[:2],w): body.vertex_groups[n].add([v.index],ww/tot,'REPLACE')
    print('fallback weights used')
for b in ad.bones:
    if b.name.startswith('Tail'): b.use_deform=True
def bind(o):
    o.parent=arm; m=o.modifiers.new('Armature','ARMATURE'); m.object=arm
for i in range(len(TP)):
    tails.vertex_groups.new(name=f'Tail{i}A'); tails.vertex_groups.new(name=f'Tail{i}B')
for vi,(ti,t) in enumerate(TVT):
    wb=max(0,min(1,(t-0.34)/0.30)); wb=wb*wb*(3-2*wb)
    tails.vertex_groups[f'Tail{ti}A'].add([vi],1-wb,'REPLACE'); tails.vertex_groups[f'Tail{ti}B'].add([vi],wb,'REPLACE')
bind(tails)
for n,bone in (('GlowEyeL','Head'),('GlowEyeR','Head'),('GlowCrescent','Head'),('GlowGem','Chest')):
    o=bpy.data.objects.get(n)
    if o: g=o.vertex_groups.new(name=bone); g.add(list(range(len(o.data.vertices))),1.0,'REPLACE'); bind(o)

# ---------- animation: rotations given about world axes (degrees), converted to each bone's frame ----------
bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='POSE')
REST={pb.name: pb.bone.matrix_local.to_3x3() for pb in arm.pose.bones}
for pb in arm.pose.bones: pb.rotation_mode='QUATERNION'
def setrot(name, rx=0, ry=0, rz=0):
    pb=arm.pose.bones[name]; M=REST[name]
    R=Matrix.Rotation(math.radians(rz),3,'Z')@Matrix.Rotation(math.radians(ry),3,'Y')@Matrix.Rotation(math.radians(rx),3,'X')
    pb.rotation_quaternion=(M.inverted()@R@M).to_quaternion()
def make(name, n, fn):
    arm.animation_data_create(); act=bpy.data.actions.new(name); act.use_fake_user=True; arm.animation_data.action=act
    for f in range(0,n+1):
        for pb in arm.pose.bones: pb.rotation_quaternion=(1,0,0,0); pb.location=(0,0,0)
        pose=fn(2*math.pi*f/n)
        for bn,v in pose.items():
            if bn=='loc': arm.pose.bones['Root'].location=REST['Root'].inverted()@Vector(v)
            else: setrot(bn,*v)
        for pb in arm.pose.bones:
            pb.keyframe_insert('rotation_quaternion',frame=f+1)
            if pb.name=='Root': pb.keyframe_insert('location',frame=f+1)
    act.frame_range=(1,n+1)
    return act
S=math.sin
ELEV=[82,62,62,40,40,16,16]
def idle(t):
    p={'loc':(0,0,0.006*S(t)),'Chest':(1.5*S(t),0,0),'Neck':(-2*S(t-0.6),0,5*S(t)),'Head':(-3*S(t-1.0),4*S(t+0.5),9*S(t)),
       'EarL':(6*max(0,S(2*t))**3,0,0),'EarR':(6*max(0,S(2*t+1.2))**3,0,0)}
    for i in range(7):
        ph=i*0.9
        p[f'Tail{i}A']=(4*S(t+ph+1),8*S(t+ph),0); p[f'Tail{i}B']=(6*S(t+ph),12*S(t+ph-0.9),0)
    return p
def run(t):
    p={'loc':(0,0,0.035+0.045*S(t+0.4)),'Hips':(-5*S(t),0,0),'Chest':(5*S(t+1.0),0,0),'Neck':(6*S(t+2.2),0,0),'Head':(-6*S(t+2.2),0,0),
       'EarL':(-22+7*S(2*t),0,0),'EarR':(-22+7*S(2*t+0.6),0,0)}
    for n,ph in (('L',0.0),('R',0.55)):
        p['FLegUp'+n]=(-42*S(t+ph),0,0);          p['FLegLo'+n]=(28+30*S(t+ph+1.9),0,0)
        p['HLegUp'+n]=(-36*S(t+ph+2.6),0,0);      p['HLegLo'+n]=(-(12+22*S(t+ph+2.6+1.9)),0,0)
    for i in range(7):
        ph=i*0.8; e=ELEV[i]/82
        p[f'Tail{i}A']=(-24*e+7*S(t+ph),4*S(t+ph),0); p[f'Tail{i}B']=(-14*e+11*S(t+ph-1.1),6*S(t+ph-1.1),0)
    return p
make('Idle',48,idle); make('Run',16,run)
bpy.ops.object.mode_set(mode='OBJECT')
print('BONES',len(ad.bones),'ACTIONS',[a_.name for a_ in bpy.data.actions])
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(a[1]))
