# python3 -I build_fox.py -- low.blend fox.blend
# Colours the low-poly body by zones, adds seven tails, eyes, crescent and collar gem.
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
a = sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.open_mainfile(filepath=os.path.abspath(a[0]), use_scripts=False)
body=bpy.data.objects['FoxBody']; me=body.data
YS=0.0534   # rules below were measured on a grid whose y is shifted by this much

def lin(h):
    h=h.lstrip('#'); c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(((v/12.92) if v<=0.04045 else ((v+0.055)/1.055)**2.4) for v in c)+(1,)
PAL={'Orange':'#FF7A14','Rust':'#C2470E','Cream':'#FFF0D2','Brown':'#3A1D12','Cyan':'#19C8F0','Gold':'#FFC81E','GlowCyan':'#30DCFF','GlowGold':'#FFD23C','Ink':'#161018'}
MAT={}
for n,h in PAL.items():
    m=bpy.data.materials.new(n); m.use_nodes=True; B=m.node_tree.nodes['Principled BSDF']
    B.inputs['Base Color'].default_value=lin(h); B.inputs['Roughness'].default_value=0.6; m.diffuse_color=lin(h)
    if n.startswith('Glow'): B.inputs['Emission Color'].default_value=lin(h); B.inputs['Emission Strength'].default_value=3.0
    MAT[n]=m
order=['Orange','Rust','Cream','Brown','Cyan','Gold']
for n in order: me.materials.append(MAT[n])
IDX={n:i for i,n in enumerate(order)}

def zone(c, n):
    x,y,z=abs(c.x), c.y+YS, c.z
    if z>0.875: return 'Brown'                                   # ear tips
    if z>0.62:                                                   # head
        if y<-0.902 and z>0.672: return 'Brown'                  # nose
        if y<-0.70 and z<0.715: return 'Cream'                   # muzzle, cheeks, jaw
        return 'Orange'
    collar = 0.505+0.40*(y+0.87)
    if y<-0.845 and x<0.095 and 0.435<z<0.535: return 'Gold'     # buckle
    if y<-0.55 and abs(z-collar)<0.033 and z>0.44: return 'Cyan' # collar band
    if y<-0.56 and z>0.30: return 'Cream'                        # mane over chest and shoulders
    if z<0.30: return 'Brown'                                    # legs
    if z<0.385 and -0.56<y<-0.20: return 'Rust'                  # belly
    return 'Orange'
for p in me.polygons:
    p.material_index=IDX[zone(p.center, p.normal)]; p.use_smooth=False
# remove single-face speckles: a face takes the colour all three neighbours share
bm=bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
for _ in range(2):
    ch=[]
    for f in bm.faces:
        nb=[g.material_index for e in f.edges for g in e.link_faces if g!=f]
        if len(nb)==3 and nb[0]==nb[1]==nb[2]!=f.material_index: ch.append((f,nb[0]))
    for f,i in ch: f.material_index=i
bm.to_mesh(me)
bvh=BVHTree.FromBMesh(bm)

def new_obj(name, verts, faces, mats, fmat):
    m=bpy.data.meshes.new(name); m.from_pydata([tuple(v) for v in verts],[],faces); m.update()
    for mm in mats: m.materials.append(MAT[mm])
    for p in m.polygons: p.material_index=fmat(p) if callable(fmat) else fmat; p.use_smooth=False
    o=bpy.data.objects.new(name,m); bpy.context.scene.collection.objects.link(o); return o

def on_face(x,z,off):               # point on the front of the head/chest at (x,z), pushed out by off
    hit=bvh.ray_cast(Vector((x,-3,z)), Vector((0,1,0)))
    return Vector((x, hit[0].y-off, z)) if hit[0] else None

# ---- eyes: dark almond with a glowing gold one on top ----
EYES=[]
def eye(side):
    cx,cz=0.088*side,0.782; t=math.radians(16)*side
    def pts(w,h,off):
        out=[]
        for dx,dz in ((-w,0),(0,h),(w,0),(0,-h)):
            px=cx+dx*math.cos(t)-dz*math.sin(t); pz=cz+dx*math.sin(t)+dz*math.cos(t)
            out.append(on_face(px,pz,off))
        return out
    v=pts(0.050,0.030,0.006)+pts(0.034,0.018,0.012)
    if any(p is None for p in v): return
    f=[(0,1,2),(0,2,3),(4,5,6),(4,6,7)] if side>0 else [(0,2,1),(0,3,2),(4,6,5),(4,7,6)]
    o=new_obj('GlowEye'+('L' if side>0 else 'R'), v, f, ['Ink','GlowGold'], lambda p: 0 if p.index<2 else 1); EYES.append(o)
eye(1); eye(-1)
# ---- crescent on the forehead ----
N=9; R=0.040; cz=0.832; outer=[]; inner=[]
for i in range(N):
    t=math.radians(200+140*i/(N-1))            # lower arc, horns up
    outer.append((R*math.cos(t), cz+R*math.sin(t)))
    inner.append((R*0.9*math.cos(t), cz+0.022+R*0.62*math.sin(t)))
v=[on_face(x,z,0.010) for x,z in outer]+[on_face(x,z,0.010) for x,z in inner]
if all(p is not None for p in v):
    f=[]
    for i in range(N-1): f+= [(i,i+1,N+i+1),(i,N+i+1,N+i)]
    CRES=new_obj('GlowCrescent', v, f, ['GlowCyan'], 0)
    bmc=bmesh.new(); bmc.from_mesh(CRES.data); bmesh.ops.recalc_face_normals(bmc, faces=bmc.faces)
    if sum(fc.normal.y for fc in bmc.faces)>0: bmesh.ops.reverse_faces(bmc, faces=bmc.faces)
    bmc.to_mesh(CRES.data); bmc.free()
# ---- gem on the buckle ----
g=on_face(0,0.487-0.0,0.0)
gy=g.y
v=[Vector((sx*0.040, gy-0.004, 0.487+sz*0.026)) for sx,sz in ((-1,0),(0,1),(1,0),(0,-1))]+[Vector((0,gy-0.030,0.487))]
GEM=new_obj('GlowGem', v, [(0,4,1),(1,4,2),(2,4,3),(3,4,0)], ['GlowCyan'], 0)

# ---- seven tails ----
ROOT=Vector((0,-0.035,0.50)); rnd=random.Random(7)
SPEC=[(0,82,1.05),(20,62,1.00),(-20,62,1.00),(33,40,0.92),(-33,40,0.92),(26,16,0.80),(-26,16,0.80)]   # (side angle, elevation, length)
PROF=[(0.0,0.040),(0.13,0.095),(0.32,0.140),(0.52,0.160),(0.68,0.150),(0.84,0.100),(1.0,0.0)]
tv=[]; tf=[]; tm=[]; tt_=[]; TAILPATH=[]
DIAG=Vector((0,0.72,0.70))
for ti,(az,el,L) in enumerate(SPEC):
    azr,elr=math.radians(az),math.radians(el)
    d=Vector((math.sin(azr)*math.cos(elr), math.cos(azr)*math.cos(elr), math.sin(elr)))
    side=Vector((math.cos(azr), -math.sin(azr), 0))
    p0=ROOT+Vector((math.sin(azr)*0.06,0,(el-45)/45*0.05)); p1=p0+d*L*0.60
    p2=p1+(d*0.55+DIAG*0.60+Vector((math.sin(azr)*0.5,0,0))).normalized()*L*0.52
    def bez(t): return (1-t)**2*p0+2*(1-t)*t*p1+t*t*p2
    def tan(t): return (2*(1-t)*(p1-p0)+2*t*(p2-p1)).normalized()
    TAILPATH.append([bez(t) for t in (0,0.5,1.0)])
    rings=[]
    for k,(t,w) in enumerate(PROF):
        c=bez(t); T=tan(t); nrm=T.cross(side).normalized(); sd=nrm.cross(T).normalized()
        if w==0: rings.append([len(tv)]); tv.append(c); tt_.append((ti,1.0)); continue
        ring=[]
        for j in range(6):
            ang=math.radians(60*j+30*(k%2)*0); zz=(0.075 if j%2 else -0.03) if k==4 else 0
            cc=bez(min(t+zz,0.99)); jit=1+rnd.uniform(-0.10,0.10)
            ring.append(len(tv)); tv.append(cc+sd*math.cos(ang)*w*jit+nrm*math.sin(ang)*w*0.72*jit); tt_.append((ti,t))
        rings.append(ring)
    for k in range(len(rings)-1):
        A,B=rings[k],rings[k+1]; mat = 0 if k==0 else (2 if k>=4 else 1)
        for j in range(6):
            j2=(j+1)%6
            if len(B)==1: tf.append((A[j],A[j2],B[0])); tm.append(mat)
            else: tf.append((A[j],A[j2],B[j2])); tm.append(mat); tf.append((A[j],B[j2],B[j])); tm.append(mat)
TAIL=new_obj('FoxTails', tv, tf, ['Orange','Cream','GlowCyan'], lambda p: tm[p.index])
bmt=bmesh.new(); bmt.from_mesh(TAIL.data); bmesh.ops.recalc_face_normals(bmt, faces=bmt.faces); bmt.to_mesh(TAIL.data); bmt.free()
bm.free()
import json
bpy.context.scene['tailpath']=json.dumps([[list(p) for p in tp] for tp in TAILPATH]); bpy.context.scene['tailvt']=json.dumps(tt_)
tris=sum(len(o.data.polygons) for o in bpy.data.objects if o.type=='MESH')
print('TOTAL TRIS', tris, 'objects', [o.name for o in bpy.data.objects])
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(a[1]))
