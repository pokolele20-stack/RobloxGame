"""Обстановка сцен въезда (src/client/arrives). Рост настоящий, в studs.
statue каменный Аммат в той же позе и того же роста, что и живой хранитель пустыни, на постаменте; plinth тот же постамент, на нём сидит настоящий."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *
import bpy

K = Kit('arrive', {'Stone': '#E0A35C', 'StoneM': '#C98A48', 'StoneL': '#EDBB78', 'StoneD': '#A86C38', 'StoneX': '#6B4326', 'Sand': '#FFE7AE', 'SandM': '#EBA24A', 'Lapis': '#2F63EA', 'Turq': '#24CFBD', 'Gold': '#FFC72C', 'Cream': '#FFF7E2'})
AMMIT = 30 / 7.32       # рост хранителя пустыни в игре: Zones guardSize к росту тела
SKIN = dict(Main='Stone', Second='StoneM', Cream='StoneL', Croc='Stone', CrocD='StoneD', CrocL='StoneL', Mane='StoneD', Mane2='StoneM', Tip='Stone', Hippo='StoneM', HippoD='StoneD', Gold='StoneL', Lapis='StoneD', Dark='StoneX', Glow='StoneL', GlowEye='StoneD')

def plinth(m):
    """Постамент с поясом росписи, верх на высоте 6. Под лапами песок."""
    m.box((0, 2, 1.1), (27, 46, 2.6), 'StoneM', bevel=.5); m.box((0, 2, 3.6), (23.5, 42, 3.2), 'Stone', bevel=0, taper=(.97, .985)); m.box((0, 2, 3.7), (23.7, 42.2, 1.3), 'Lapis', bevel=0, taper=(.985, .99)); m.box((0, 2, 5.5), (25.5, 44, 1.2), 'StoneL', bevel=.35)
    for i in range(5): x = -8.6 + 4.3 * i; m.box((x, -19.2, 3.7), (1.5, .7, 1.5), ('Gold', 'Turq')[i % 2], rot=(0, 45, 0), bevel=0)
    for s in (1, -1):
        for i in range(7): m.box((s * 11.85, -14 + 5.3 * i, 3.7), (.7, 1.5, 1.5), ('Gold', 'Turq')[i % 2], rot=(45, 0, 0), bevel=0)
    for x, y, r, h, k in ((-12, -14, 8, 2.4, 3), (12.5, 10, 9, 3.0, 5), (-11, 20, 7, 2.2, 7), (4, -22, 6, 1.5, 9)): m.stone((x, y, 0), (r, r * .8, h), 'SandM', k, 14, flat=0, top='Sand', topn=.5)

@K.prop
def arrive_plinth(m): plinth(m)

@K.prop
def arrive_statue(m):
    import ammit
    me = bpy.data.meshes.new('st'); cols = sorted(set(SKIN.values())); T = ammit.m.t; P = np.concatenate([t[1] for t in T]); me.from_pydata(P.tolist(), [], [(i, i + 1, i + 2) for i in range(0, len(P), 3)])
    for c in cols: me.materials.append(bpy.data.materials.new(c))
    for p, t in zip(me.polygons, T): p.material_index = cols.index(SKIN[t[0]])
    o = bpy.data.objects.new('st', me); bpy.context.collection.objects.link(o)
    w = o.modifiers.new('w', 'WELD'); w.merge_threshold = .004; d = o.modifiers.new('d', 'DECIMATE'); d.ratio = .3; d.use_collapse_triangulate = True
    q = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); V = [A(*v.co) for v in q.vertices]
    for p in q.polygons:
        i = list(p.vertices)
        for k in range(1, len(i) - 1): m.t.append([cols[p.material_index], np.array([V[i[0]], V[i[k]], V[i[k + 1]]]) * AMMIT + A(0, 0, 6), [{'Body': 1.0}] * 3, 'statue'])
    bpy.data.objects.remove(o); plinth(m)

K.done()
