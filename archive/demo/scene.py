# Sled-team demo scene. python3 -I scene.py -- <outdir> <first> <last> [step]
import bpy, bmesh, math, os, sys, random, importlib.util
from mathutils import Matrix, Euler, Vector
TAU = math.tau
argv = sys.argv[sys.argv.index('--') + 1:]
OUT = argv[0]; F0, F1 = int(argv[1]), int(argv[2]); STEP = int(argv[3]) if len(argv) > 3 else 1
D = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PACK = os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel')
FPS, NF = 24, 96                 # 4 s loop
V, P = 9.0, 36.0                 # speed m/s, scenery period (V * 4 s = P)
RES = (1280, 720)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c) + (1.0,)

# ---------- critters + sled (built by the pack's studlib) ----------
def load(folder, name):
    with bpy.data.libraries.load(os.path.join(D, 'crit', folder, name + '.blend')) as (src, dst):
        dst.objects = [name + 'Rig', name]
    rig, mesh = dst.objects
    for o in dst.objects: sc.collection.objects.link(o)
    return rig, mesh
def clipfn(path, clip):
    spec = importlib.util.spec_from_file_location('c_' + os.path.basename(path)[:-3], path); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    return m.CLIPS[clip]
def apply(rig, p):
    for pb in rig.pose.bones:
        pb.rotation_mode = 'QUATERNION'
        R = Euler([math.radians(a) for a in p.get(pb.name, (0, 0, 0))], 'XYZ').to_matrix()
        B = pb.bone.matrix_local.to_3x3()
        pb.rotation_quaternion = (B.inverted() @ R @ B).to_quaternion()
        pb.location = (0, 0, 0)
    r = rig.pose.bones['root']
    r.location = r.bone.matrix_local.to_3x3().inverted() @ Vector(p.get('root_loc', (0, 0, 0)))

EX = PACK + '/examples/'
TEAM = [  # folder, Name, clip, cycles per loop, x, y, scale, phase
    ('arctic_fox', 'ArcticFox', 'Walk', 10, 1.0, -22.6, 0.95, 0.0),
    ('red_panda', 'RedPanda', 'Walk', 10, -1.0, -22.6, 0.95, 0.5),
    ('bunny', 'Bunny', 'Hop', 8, 1.0, -20.4, 0.95, 0.2),
    ('penguin', 'Penguin', 'Walk', 12, -1.0, -20.4, 0.95, 0.1),
]
ids = []; pets = []
for folder, name, clip, n, x, y, s, ph in TEAM:
    rig, mesh = load(folder, name)
    rig.location = (x, y, 0); rig.scale = (s, s, s)
    L, fn = clipfn(EX + folder + '.py', clip)
    pets.append((rig, L, fn, n, ph)); ids.append(mesh)
sled_rig, sled_mesh = load('sled', 'Sled'); ids.append(sled_mesh); sled_rig.scale = (1.4, 1.4, 1.4)
# boss-size pets from the pack's brick pipeline (rigged GLBs)
GLOWOBJ = []   # (object, colour) for the glow pass
def boss(folder, gid, length, x, y, z):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(D, 'boss', folder, gid + '_rig.glb'))
    new = [o for o in bpy.data.objects if o not in before]
    arm = next(o for o in new if o.type == 'ARMATURE'); meshes = [o for o in new if o.type == 'MESH']
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    lo3 = [min(p[i] for p in pts) for i in range(3)]; hi3 = [max(p[i] for p in pts) for i in range(3)]
    root = bpy.data.objects.new(gid + 'Root', None); sc.collection.objects.link(root)
    for o in [o for o in new if o.parent is None]: o.parent = root
    k = length / (hi3[1] - lo3[1]); root.scale = (k, k, k)
    root.location = (x, y - k * (hi3[1] + lo3[1]) / 2, z - k * lo3[2])
    for o in meshes:
        m = o.data.materials[0] if o.data.materials else None
        if m and m.name.startswith('Glow'):
            Pn = m.node_tree.nodes['Principled BSDF']; Pn.inputs['Emission Strength'].default_value = 3.0
            GLOWOBJ.append((o, tuple(Pn.inputs['Emission Color'].default_value)))
    print('BOSS', gid, 'size m', [round(k * (hi3[i] - lo3[i]), 1) for i in range(3)])
    return root, arm, meshes, k
RH_ROOT, RH, rh_m, _ = boss('out_war_rhino_brick', 'FBRhino', 4.6, 0, -16.0, 0)
MA_ROOT, MA, ma_m, MK = boss('out_frost_mammoth_brick', 'FrostMammoth', 9.5, 0, -7.6, 0)
DR_ROOT, DR, dr_m, DK = boss('out_ember_dragon_brick', 'EmberDragon', 17.0, -5.0, -11.5, 7.2)
IDG = [[m] for m in ids] + [rh_m, ma_m, dr_m]                    # outline groups
def pose_arm(arm, p, root_loc=(0, 0, 0)):
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
        R = Euler([math.radians(a) for a in p.get(pb.name, (0, 0, 0))], 'XYZ').to_matrix()
        B = pb.bone.matrix_local.to_3x3(); pb.rotation_quaternion = (B.inverted() @ R @ B).to_quaternion()
    r = arm.pose.bones['root']; r.location = r.bone.matrix_local.to_3x3().inverted() @ Vector(root_loc)
def quad_walk(ph, amp, prefix=''):
    a = amp * math.sin(ph); p = {}
    for leg, sg in (('legFL', 1), ('legBR', 1), ('legFR', -1), ('legBL', -1)):
        v = a * sg; p[leg + '_up'] = (v, 0, 0); p[leg + '_low'] = (-max(0, -v) * 0.9, 0, 0)
    return p
def boss_poses(u):
    ph = TAU * u * 8                                               # rhino: quick trot
    p = quad_walk(ph, 24); p.update({'head': (5 * math.sin(ph * 2), 0, 0), 'jaw': (6 + 6 * math.sin(ph), 0, 0), 'tail': (0, 0, 14 * math.sin(ph))})
    pose_arm(RH, p, (0, 0, 0.9 * abs(math.sin(ph))))
    ph = TAU * u * 4                                               # mammoth: heavy walk, swinging trunk
    p = quad_walk(ph, 20)
    p.update({'head': (6 * math.sin(ph * 2), 0, 4 * math.sin(ph)), 'neck': (2 * math.sin(ph * 2 + .5), 0, 0), 'spine': (0, 2.5 * math.sin(ph), 0),
              'hips': (0, -2.5 * math.sin(ph), 0), 'tail': (0, 0, 22 * math.sin(ph * 2)),
              'trunk1': (8 * math.sin(ph), 0, 6 * math.sin(ph)), 'trunk2': (10 * math.sin(ph - .7), 0, 8 * math.sin(ph - .7)),
              'trunk3': (-14 * math.sin(ph - 1.4), 0, 8 * math.sin(ph - 1.4)), 'trunk4': (-18 * math.sin(ph - 2.1), 0, 0)})
    pose_arm(MA, p, (0, 0, 2.2 * abs(math.sin(ph))))
    ph = TAU * u * 4                                               # dragon: flight
    fl = math.sin(ph); fl2 = math.sin(ph - 0.7); fl3 = math.sin(ph - 1.3)
    p = {}
    for sd, sg in (('L', 1), ('R', -1)):
        p['wing%s_arm' % sd] = (0, sg * (-8 + 30 * fl), 0); p['wing%s_fore' % sd] = (0, sg * 16 * fl2, 0)
        for f in ('f0a', 'f0b', 'f1', 'f2', 'f3'): p['wing%s_%s' % (sd, f)] = (0, sg * 12 * fl3, 0)
        p['legF%s_up' % sd] = (-38, 0, 0); p['legF%s_low' % sd] = (30, 0, 0); p['legB%s_up' % sd] = (-42, 0, 0); p['legB%s_low' % sd] = (34, 0, 0)
    for i in range(1, 6): p['tail_%d' % i] = (6 * math.sin(ph - i * 0.6), 0, 7 * math.sin(ph / 2 - i * 0.7) if False else 6 * math.sin(TAU * u * 2 - i * 0.7))
    for i in range(1, 5): p['neck_%d' % i] = (2.5 * math.sin(ph + i * 0.5), 0, 0)
    p['head'] = (-4 + 4 * math.sin(ph + 2.5), 0, 0); p['jaw'] = (14 + 8 * math.sin(TAU * u * 2), 0, 0)
    pose_arm(DR, p, (0, 0, -9 * fl2))

# harness: gangline + tug lines
def bar(a, b, w, col, parent=None):
    a, b = Vector(a), Vector(b); me = bpy.data.meshes.new('bar'); bm = bmesh.new()
    z = (b - a).normalized(); up = Vector((0, 0, 1)) if abs(z.z) < .95 else Vector((0, 1, 0)); x = up.cross(z).normalized()
    R = Matrix((x, z.cross(x), z)).transposed().to_4x4()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation((a + b) / 2) @ R @ Matrix.Diagonal((w, w, (b - a).length, 1)))
    bm.to_mesh(me); bm.free(); o = bpy.data.objects.new('bar', me); sc.collection.objects.link(o); me.materials.append(col); return o
def flat(name, hexc, rough=0.6, emit=0):
    m = bpy.data.materials.new(name); m.use_nodes = True; B = m.node_tree.nodes['Principled BSDF']
    B.inputs['Base Color'].default_value = lin(hexc); B.inputs['Roughness'].default_value = rough
    if emit: B.inputs['Emission Color'].default_value = lin(hexc); B.inputs['Emission Strength'].default_value = emit
    return m
ROPE = flat('rope', '5a3a1e'); HARN = flat('harn', 'e8413c')
for sx in (1, -1):
    bar((0.5 * sx, -1.5, 0.7), (1.6 * sx, -3.6, 2.6), 0.12, HARN)                   # sled -> mammoth
    bar((1.2 * sx, -12.0, 1.6), (0.7 * sx, -14.0, 1.2), 0.1, HARN)                  # mammoth -> rhino
bar((0, -18.2, 0.8), (0, -22.9, 0.5), 0.09, HARN)                                   # rhino -> small pets
for _, _, _, _, x, y, sc_, _ in TEAM:
    bar((0, y + 1.0, 0.52), (x * 0.8, y + 0.2, 0.5), 0.07, ROPE)

# ---------- world: big clean shapes, standard studs, saturated colours ----------
STUD = bpy.data.images.load(PACK + '/assets/roblox_square_studs.png'); STUD.colorspace_settings.name = 'Non-Color'
def studmat(name, hexc, hex2=None, rough=0.5, emit=0.0, tile=0.8):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; B = nt.nodes['Principled BSDF']
    B.inputs['Roughness'].default_value = rough
    tc = nt.nodes.new('ShaderNodeTexCoord'); mp = nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (5 / 8, 5 / 8, 5 / 8)
    tx = nt.nodes.new('ShaderNodeTexImage'); tx.image = STUD; tx.projection = 'BOX'
    nt.links.new(tc.outputs['Object'], mp.inputs[0]); nt.links.new(mp.outputs[0], tx.inputs[0])
    x2 = nt.nodes.new('ShaderNodeVectorMath'); x2.operation = 'SCALE'; x2.inputs['Scale'].default_value = 2.0
    nt.links.new(tx.outputs['Color'], x2.inputs[0])
    mx = nt.nodes.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'; mx.inputs['Factor'].default_value = 1
    mx.inputs[6].default_value = lin(hexc)
    if hex2:                                                       # checker of 4x4-stud tiles
        ck = nt.nodes.new('ShaderNodeTexChecker'); ck.inputs['Scale'].default_value = 1 / tile
        ck.inputs['Color1'].default_value = lin(hexc); ck.inputs['Color2'].default_value = lin(hex2)
        off = nt.nodes.new('ShaderNodeVectorMath'); off.operation = 'ADD'; off.inputs[1].default_value = (0.001, 0.001, 0.37)
        nt.links.new(tc.outputs['Object'], off.inputs[0]); nt.links.new(off.outputs[0], ck.inputs['Vector']); nt.links.new(ck.outputs['Color'], mx.inputs[6])
    nt.links.new(x2.outputs[0], mx.inputs[7]); nt.links.new(mx.outputs[2], B.inputs['Base Color'])
    if emit: nt.links.new(mx.outputs[2], B.inputs['Emission Color']); B.inputs['Emission Strength'].default_value = emit
    return m
SNOW = studmat('snow', 'f1f7ff', 'd3e6fa'); LANE = studmat('lane', '6ecbff', '8dd8ff')
CURBR = studmat('curbr', 'ff3b3b'); CURBW = studmat('curbw', 'ffffff')
LEAF = studmat('leaf', '18b24a'); LEAF2 = studmat('leaf2', '0f9a3d'); TRUNK = studmat('trunk', '8a5a2e'); WHITE = studmat('white', 'ffffff')
BULB = [flat('bulb%d' % i, c, 0.4, 2.2) for i, c in enumerate(('ff3b3b', 'ffd21f', '2fd05a', '2f8cff', 'ff5fc8'))]
STAR = flat('star', 'ffd21f', 0.4, 2.5); WIRE = flat('wire', '14532b')
GIFT = [studmat('gift%d' % i, c) for i, c in enumerate(('ff4f9a', '2fa8ff', 'ffd21f', '8f5bff'))]; RIB = flat('rib', 'ffffff')

world = bpy.data.objects.new('World', None); sc.collection.objects.link(world)
def cube(c, s, mat, parent=world, rz=0.0):
    me = bpy.data.meshes.new('b'); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Diagonal((*s, 1)))
    bm.to_mesh(me); bm.free(); o = bpy.data.objects.new('b', me); o.location = c; o.rotation_euler = (0, 0, rz); o.parent = parent
    sc.collection.objects.link(o); me.materials.append(mat); return o
Y0, Y1 = -2 * P, 4 * P
cube((0, (Y0 + Y1) / 2, -0.5), (400, Y1 - Y0, 1), SNOW)
cube((0, (Y0 + Y1) / 2, -0.48), (11.0, Y1 - Y0, 1), LANE)
rnd = random.Random(11)
def tree(x, y, k, rz):
    e = bpy.data.objects.new('t', None); e.parent = world; e.location = (x, y, 0); e.scale = (k, k, k); e.rotation_euler = (0, 0, rz); sc.collection.objects.link(e)
    cube((0, 0, 0.6), (0.8, 0.8, 1.2), TRUNK, e); z = 1.2; w = 3.6
    for i in range(4):
        cube((0, 0, z + 0.5), (w, w, 1.0), LEAF if i % 2 == 0 else LEAF2, e); z += 1.0
        cube((0, 0, z + 0.12), (w * 0.86, w * 0.86, 0.24), WHITE, e); z += 0.24
        for j in range(4):                                          # ornaments on the tier corners
            a = j * TAU / 4 + TAU / 8; r = w * 0.5 * 1.42
            cube((math.cos(a) * r * 0.98, math.sin(a) * r * 0.98, z - 0.75), (0.3, 0.3, 0.3), BULB[(i + j) % 5], e, rz=TAU / 8)
        w *= 0.72
    cube((0, 0, z + 0.3), (w * 0.9, w * 0.9, 0.6), LEAF, e); cube((0, 0, z + 0.9), (0.5, 0.5, 0.5), STAR, e, rz=TAU / 8)
def gift(x, y, s, i):
    cube((x, y, s / 2), (s, s, s), GIFT[i % 4]); cube((x, y, s / 2), (s * 1.03, s * 0.2, s * 1.03), RIB); cube((x, y, s / 2), (s * 0.2, s * 1.03, s * 1.03), RIB)
    cube((x, y, s + 0.08), (s * 0.45, s * 0.3, 0.16), RIB)
period = []
for side in (1, -1):
    for i in range(9):
        period.append(('tree', side * (rnd.uniform(26, 44) if side > 0 else rnd.uniform(11.5, 36)), rnd.uniform(0, P), rnd.uniform(0.8, 1.35), rnd.choice((0, TAU / 8))))
for i in range(6): period.append(('gift', -rnd.uniform(8.5, 11.0), rnd.uniform(0, P), rnd.uniform(0.8, 1.4), i))
for k in range(-1, 4):
    for kind, x, y, s, r in period:
        if kind == 'tree': tree(x, y + k * P, s, r)
        else: gift(x, y + k * P, s, r)
    for side in (1, -1):
        for j in range(int(P / 1.2)):                              # red / white curbs
            cube((side * 5.8, k * P + j * 1.2 + 0.6, 0.25), (0.6, 1.2, 0.5), CURBR if j % 2 else CURBW)
    for j in range(int(P / 6)):                                    # candy poles + light garlands on the far side
        y = k * P + j * 6.0
        for q in range(6): cube((-6.9, y, 0.25 + q * 0.5), (0.24, 0.24, 0.5), CURBR if q % 2 else CURBW)
        cube((-6.9, y, 3.12), (0.4, 0.4, 0.24), STAR)
        for q in range(1, 12):
            u = q / 12; zz = 2.9 - 1.0 * math.sin(math.pi * u)
            cube((-6.9, y + u * 6.0, zz), (0.26, 0.26, 0.26), BULB[(q + j) % 5], rz=TAU / 8)
        for q in range(12):
            u0, u1 = q / 12, (q + 1) / 12
            a = Vector((-6.9, y + u0 * 6, 3.0 - 1.0 * math.sin(math.pi * u0))); b = Vector((-6.9, y + u1 * 6, 3.0 - 1.0 * math.sin(math.pi * u1)))
            o = bar(a, b, 0.05, WIRE); o.parent = world
# far hills (static)
HILL = flat('hill', 'a9d4ff', 0.9); HILL2 = flat('hill2', 'ffffff', 0.9)
for i, (x, w, h) in enumerate(((-70, 60, 26), (-20, 50, 38), (35, 64, 30), (90, 50, 22), (-120, 50, 20))):
    for j in range(4):
        cube((x, 170 + 4 * j, h * (j + 0.5) / 4), (w * (1 - j * 0.22), 20, h / 4), HILL2 if j >= 2 else HILL, parent=None)

# ---------- effects ----------
rnd = random.Random(5)
SPR = flat('spray', 'ffffff', 0.8); spray = []
srcs = [(0.64, 1.8, 0.12, 6), (-0.64, 1.8, 0.12, 6)] + [(x, y + 0.3, 0.12, 3) for _, _, _, _, x, y, _, _ in TEAM]
srcs += [(sx * 1.2, yy, 0.16, 3) for sx in (1, -1) for yy in (-14.6, -17.2)] + [(sx * 2.1, yy, 0.3, 5) for sx in (1, -1) for yy in (-4.6, -10.4)]
for sx, sy, size, n in srcs:
    for i in range(n):
        o = cube((0, 0, 0), (size, size, size), SPR, parent=None)
        spray.append((o, sx, sy, rnd.random(), rnd.uniform(-0.8, 0.8) + (1.5 if sx > 1 else -1.5 if sx < -1 else 0), rnd.uniform(1.5, 3.2), rnd.uniform(1.4, 3.0) * (1.6 if size > 0.2 else 1)))
def glowmat(name, hexc, k=4.0): return flat(name, hexc, 0.4, k)
ICE = [glowmat('ice0', '36d1ff'), glowmat('ice1', 'cffaff'), glowmat('ice2', '0a8bff')]
FIRE = [glowmat('fire0', 'ff7a1a'), glowmat('fire1', 'ffd21f'), glowmat('fire2', 'ff3b1a')]
GOLD = glowmat('gold', 'ffd21f', 3.0); PINK = glowmat('pink', 'ff5fc8', 3.0)
fxobj = []   # (object, kind, params...)
def gl(mat, size):
    o = cube((0, 0, 0), (size, size, size), mat, parent=None); GLOWOBJ.append((o, tuple(mat.node_tree.nodes['Principled BSDF'].inputs['Emission Color'].default_value))); return o
for i in range(28): fxobj.append((gl(ICE[i % 3], 0.34), 'ring', 5.6, i / 28, 1, (0, -7.6)))            # mammoth aura: 2 counter-rotating rings
for i in range(18): fxobj.append((gl(ICE[(i + 1) % 3], 0.26), 'ring', 4.4, i / 18, -1, (0, -7.6)))
for i in range(26): fxobj.append((gl(ICE[i % 3], 0.3), 'rise', (rnd.uniform(-2.0, 2.0), rnd.uniform(-10.5, -4.5), rnd.uniform(5.5, 7.5)), rnd.random(), rnd.uniform(1.5, 3.0)))
for i in range(14): fxobj.append((gl(FIRE[i % 3], 0.24), 'ring', 3.0, i / 14, 1, (0, -16.0)))          # rhino aura
for i in range(36): fxobj.append((gl(FIRE[i % 3], 0.5), 'breath', rnd.random(), rnd.uniform(-1, 1), rnd.uniform(-1, 1)))
for i in range(30): fxobj.append((gl(FIRE[i % 3], 0.28), 'ember', (rnd.uniform(-10, 0), rnd.uniform(-18, -6), rnd.uniform(7.0, 10.0)), rnd.random()))
for j, (_, _, _, _, x, y, _, _) in enumerate(TEAM):                                                    # small pets: orbiting sparkles
    for i in range(5): fxobj.append((gl(GOLD if j % 2 == 0 else PINK, 0.14), 'orbit', (x, y, 0.9), i / 5 + j * 0.13, 0.85))
for i in range(8): fxobj.append((gl(GOLD, 0.16), 'orbit', (0, -0.2, 1.5), i / 8, 0.95))                 # egg sparkle
def fx_update(u, t):
    hb = DR.matrix_world @ DR.pose.bones['head'].matrix
    mouth = hb @ Vector((0, DR.pose.bones['head'].length * 1.05, 0)); fwd = (hb.to_3x3() @ Vector((0, 1, 0))).normalized()
    for it in fxobj:
        o, kind = it[0], it[1]
        if kind == 'ring':
            _, _, r, ph, sg, c = it; a = TAU * (ph + sg * u); pulse = 1 + 0.06 * math.sin(TAU * u * 4)
            o.location = (c[0] + math.cos(a) * r * pulse, c[1] + math.sin(a) * r * pulse, 0.25 + 0.12 * math.sin(TAU * (u * 4 + ph * 5)))
            o.rotation_euler = (0, 0, a); o.scale = (1, 1, 1)
        elif kind == 'rise':
            _, _, p0, ph, sp = it; a = (u * 4 + ph) % 1.0
            o.location = (p0[0], p0[1] + 3.0 * a, p0[2] + sp * a); k = math.sin(math.pi * a); o.scale = (k, k, k); o.rotation_euler = (a * 4, a * 3, ph * 6)
        elif kind == 'breath':
            _, _, ph, jx, jz = it; a = (u * 8 + ph) % 1.0; d = 1.0 + 9.0 * a
            p = mouth + fwd * d + Vector((jx, 0, jz)) * (0.25 + 1.5 * a) + Vector((0, 0, -1.2 * a * a))
            o.location = p; k = (0.5 + 2.2 * a) * (1 - a) ** 0.5; o.scale = (k, k, k); o.rotation_euler = (a * 6, ph * 6, a * 4)
        elif kind == 'ember':
            _, _, p0, ph = it; a = (u * 4 + ph) % 1.0
            o.location = (p0[0], p0[1] + 6.0 * a, p0[2] - 5.0 * a * a - 1.0 * a); k = 1 - a; o.scale = (k, k, k); o.rotation_euler = (a * 5, a * 2, ph * 6)
        elif kind == 'orbit':
            _, _, c, ph, r = it; a = TAU * (ph + u * 4)
            o.location = (c[0] + math.cos(a) * r, c[1] + math.sin(a) * r, c[2] + 0.35 * math.sin(a * 2 + ph * 9)); o.rotation_euler = (a, a * 0.7, 0)
            k = 0.7 + 0.3 * math.sin(TAU * (u * 8 + ph * 3)); o.scale = (k, k, k)
for o in sc.objects:                                               # scenery lights also bloom
    if o.type == 'MESH' and o.data.materials and o.data.materials[0].name.split('.')[0].startswith(('bulb', 'star')):
        GLOWOBJ.append((o, tuple(o.data.materials[0].node_tree.nodes['Principled BSDF'].inputs['Emission Color'].default_value)))
# two coloured lights so the giants tint the snow
for nm, col, loc, en in (('IceL', (0.2, 0.75, 1.0), (0, -7.6, 3.0), 2500), ('FireL', (1.0, 0.45, 0.1), (-4.0, -20.0, 6.0), 4000)):
    L = bpy.data.objects.new(nm, bpy.data.lights.new(nm, 'POINT')); sc.collection.objects.link(L); L.location = loc
    L.data.energy = en; L.data.color = col; L.data.shadow_soft_size = 2.0; L.data.use_shadow = False

# ---------- light, sky, camera ----------
w = bpy.data.worlds.new('W'); sc.world = w; w.use_nodes = True
nt = w.node_tree; bg = nt.nodes['Background']; bg.inputs['Strength'].default_value = 1.0
tc = nt.nodes.new('ShaderNodeTexCoord'); sp = nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['Generated'], sp.inputs[0])
ramp = nt.nodes.new('ShaderNodeValToRGB'); nt.links.new(sp.outputs['Z'], ramp.inputs[0])
ramp.color_ramp.elements[0].position = 0.0; ramp.color_ramp.elements[0].color = lin('d9efff')
ramp.color_ramp.elements[1].position = 0.45; ramp.color_ramp.elements[1].color = lin('3f9bff')
lp = nt.nodes.new('ShaderNodeLightPath'); mxw = nt.nodes.new('ShaderNodeMix'); mxw.data_type = 'RGBA'
nt.links.new(lp.outputs['Is Camera Ray'], mxw.inputs['Factor']); mxw.inputs[6].default_value = lin('c9dcf5'); nt.links.new(ramp.outputs[0], mxw.inputs[7]); nt.links.new(mxw.outputs[2], bg.inputs['Color'])
for nm, en, rot, col in (('Sun', 2.7, (52, 0, 215), (1, 0.96, 0.88)), ('Fill', 0.9, (60, 0, 20), (0.8, 0.9, 1))):
    L = bpy.data.objects.new(nm, bpy.data.lights.new(nm, 'SUN')); sc.collection.objects.link(L)
    L.data.energy = en; L.data.color = col; L.rotation_euler = [math.radians(a) for a in rot]
    if nm == 'Fill': L.data.use_shadow = False
cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 27; cam.data.clip_end = 400
sc.render.engine = 'BLENDER_EEVEE'
sc.render.resolution_x, sc.render.resolution_y = RES
sc.view_settings.view_transform = 'Standard'
try: sc.eevee.taa_render_samples = 16
except Exception: pass

def setframe(f):
    t = f / FPS; u = f / NF
    world.location = (0, (V * t) % P - P, 0)
    for rig, L, fn, n, ph in pets: apply(rig, fn(((u * n + ph) % 1.0) * L))
    boss_poses(u)
    apply(sled_rig, {'egg': (4 * math.sin(TAU * u * 8), 0, 5 * math.sin(TAU * u * 4)), 'root': (1.2 * math.sin(TAU * u * 8), 0, 0),
                     'rhead': (0, 0, 6 * math.sin(TAU * u * 2)), 'root_loc': (0, 0, 0.015 * abs(math.sin(TAU * u * 8)))})
    for o, sx, sy, ph, vx, vy, vz in spray:
        a = (t / 0.5 + ph) % 1.0; tt = a * 0.5
        o.location = (sx + vx * tt, sy + vy * tt, 0.05 + vz * tt - 9 * tt * tt); k = max(0.0, 1 - a) ** 0.6
        if o.location.z < 0: k = 0
        o.scale = (k, k, k); o.rotation_euler = (a * 5, a * 3, ph * 6)
    bpy.context.view_layer.update(); fx_update(u, t)
    shake = 0.05 * abs(math.sin(TAU * u * 4)) 
    tgt = Vector((-1.0, -11.5, 4.3))
    cam.location = Vector((19.5 + 1.5 * math.sin(TAU * u), -25.5 - 1.5 * math.sin(TAU * u), 4.6 + 0.3 * math.sin(TAU * u) + shake))
    cam.rotation_euler = (tgt - cam.location).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.view_layer.update()

os.makedirs(OUT, exist_ok=True)
allmesh = [o for o in sc.objects if o.type == 'MESH']
idset = set(m for g in IDG for m in g); glowmap = {o: c for o, c in GLOWOBJ}
for f in range(F0, F1 + 1, STEP):
    setframe(f)
    sc.render.engine = 'BLENDER_EEVEE'; sc.render.film_transparent = False
    for o in allmesh: o.hide_render = False
    sc.render.filepath = os.path.join(OUT, f'f{f:03d}.png'); bpy.ops.render.render(write_still=True)
    sc.render.engine = 'BLENDER_WORKBENCH'; sc.render.film_transparent = True
    sc.display.shading.light = 'FLAT'; sc.display.shading.color_type = 'OBJECT'; sc.display.render_aa = 'OFF'
    # id pass: pets + sled, flat colour per pet -> outline in post
    for i, g in enumerate(IDG):
        v = (i + 1) / (len(IDG) + 1)
        for o in g: o.color = (v, 1 - v, (i % 3) / 2, 1)
    for o in allmesh: o.hide_render = o not in idset
    sc.render.filepath = os.path.join(OUT, f'id{f:03d}.png'); bpy.ops.render.render(write_still=True)
    # glow pass: everything black except emitters -> bloom in post
    for o in allmesh: o.hide_render = False; o.color = glowmap.get(o, (0, 0, 0, 1))
    sc.render.filepath = os.path.join(OUT, f'gl{f:03d}.png'); bpy.ops.render.render(write_still=True)
    print('FRAME_OK', f, flush=True)
