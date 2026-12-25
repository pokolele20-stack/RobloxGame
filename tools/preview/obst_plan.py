"""Как препятствия стоят на дороге в кадрах tools/preview/obst.py. Мир -> сцена -> предметы (имя, вперёд d, вбок x, вверх y, поворот (x, y, z) в радианах, {rots, shift, k}).
base: какая из трёх снятых дорог (1 сани в середине, 2 на правой полосе, 3 на левой в прыжке). eyes: кадр -> глаз (x, y, d) и цель (x, y, d), угол; chase камера игры."""
import math
PI = math.pi
FAR = (0, 13, -30, 0, 3, 60, 60)
def bits(n): return {f'Bit{i + 1}': ((i * 7 % 5 - 2) * .14, 0, (i * 3 % 5 - 2) * .16) for i in range(n)}
def sink(n, k=1): return {f'Bit{i + 1}': (0, -(.25 + (i * 5 % 4) * .35) * k, 0) for i in range(n)}
PLAN = {
1: {
    'roll': {'title': '1А. Снежный ком', 'base': 2, 'put': [('ob_snowball', 46, -4, 0, (0, 0, 0), {'rots': {'Roll': (0, 0, -.5)}}), ('ob_snowball', 130, 14, 0, (0, .3, 0), {'k': .7})], 'eyes': {'a': 'chase', 'near': (6, 8, 14, -4, 7, 46, 50)}},
    'ice': {'title': '1Б. Тонкий лёд', 'base': 1, 'put': [*[('ob_ice', d, 18, 0, (0, 0, 0)) for d in (20, 40.5, 61, 81.5)], ('ob_ice_crack', -4, 0, 0, (0, 0, 0), {'rots': bits(12), 'shift': sink(12)}), ('ob_ice_crack', 16.5, 0, 0, (0, 0, 0)), *[('ob_ice', d, 0, 0, (0, 0, 0)) for d in (37, 57.5)], ('ob_ice_bits', -12, 2, 3, (.4, .5, .3))], 'eyes': {'a': 'chase', 'near': (22, 17, -22, -2, 0, 14, 58)}},
    'beam': {'title': '1. Балка: пригнись', 'base': 3, 'put': [('ob_snow_beam', 62, 0, 0, (0, 0, 0)), ('ob_snow_beam', 190, 0, 0, (0, 0, 0))], 'eyes': {'a': 'chase', 'near': (17, 10, 34, 9, 8, 62, 62)}},
}}
PLAN[2] = {
    'tree': {'title': '2А. Падает дерево', 'base': 1, 'put': [('ob_tree', 62, -32, 0, (0, PI, 0), {'rots': {'Fall': (0, 0, PI / 2)}}), ('ob_tree', 116, 32, 0, (0, 0, 0), {'rots': {'Fall': (0, 0, .75)}}), ('ob_tree', 170, -32, 0, (0, PI, 0))], 'eyes': {'a': 'chase', 'near': (24, 14, 30, -2, 4, 62, 60)}},
    'low': {'title': '2Б. Корень-порог', 'base': 2, 'put': [('ob_root_low', 52, 0, 0, (0, 0, 0)), ('ob_root_low', 150, 0, 0, (0, PI, 0))], 'eyes': {'a': 'chase', 'near': (-10, 9, 27, -6, 2, 52, 50)}},
    'arch': {'title': '2Б. Корень-арка: пригнись', 'base': 3, 'put': [('ob_root_arch', 56, 0, 0, (0, 0, 0)), ('ob_root_low', 118, 0, 0, (0, 0, 0)), ('ob_root_arch', 180, 0, 0, (0, PI, 0))], 'eyes': {'a': 'chase', 'near': (16, 9, 30, 9, 8, 56, 50)}},
}

def ray(d, h, col): return ('Block', (56, .9, .9), d, 0, h, (0, 0, 0), col, .15, True)
PLAN[3] = {
    'ray': {'title': '3А. Излучатели и лучи (сам луч делает код)', 'base': 1, 'put': [(('ob_ray'), d, x, 0, (0, r, 0)) for d in (56, 104) for x, r in ((32, 0), (-32, PI))], 'extra': [ray(56, 3, 'FF9BF2'), ray(104, 8.5, '8CFFF4')], 'eyes': {'a': 'chase', 'near': (2, 8, 34, 26, 6, 56, 56)}},
    'glass': {'title': '3Б. Стеклянная стена: цела, треснула, осколки', 'base': 2, 'put': [('ob_glass', 66, -18, 0, (0, 0, 0)), ('ob_glass_crack', 66, 0, 0, (0, 0, 0)), ('ob_glass', 66, 18, 0, (0, 0, 0)), ('ob_glass_bits', 48, 0, 0, (0, 0, 0)), ('ob_glass_crack', 150, -18, 0, (0, 0, 0)), ('ob_glass', 150, 0, 0, (0, 0, 0)), ('ob_glass', 150, 18, 0, (0, 0, 0))], 'eyes': {'a': 'chase', 'near': (-6, 9, 34, 0, 5, 66, 56)}},
    'beam': {'title': '3. Балка: пригнись', 'base': 3, 'put': [('ob_crystal_beam', 56, 0, 0, (0, 0, 0)), ('ob_crystal_beam', 150, 0, 0, (0, PI, 0))], 'eyes': {'a': 'chase', 'near': (14, 8, 26, 9, 8, 56, 56)}},
}
PLAN[4] = {
    'pit': {'title': '4А. Песчаная воронка', 'base': 1, 'put': [('ob_pit', 70, 0, 0, (0, 0, 0)), ('ob_pit', 190, 0, 0, (0, 2, 0), {'rots': {'Turn': (0, 1, 0)}})], 'eyes': {'a': 'chase', 'near': (24, 22, 40, 2, 0, 72, 56)}},
    'roll': {'title': '4Б. Катятся колонны', 'base': 2, 'put': [('ob_column', 58, 0, 0, (0, 0, 0)), ('ob_column', 84, -18, 0, (0, 0, 0), {'rots': {'Roll': (.9, 0, 0)}}), ('ob_column', 130, 18, 0, (0, 0, 0), {'rots': {'Roll': (.5, 0, 0)}}), ('ob_column_bits', 30, -18, 0, (0, .3, 0))], 'eyes': {'a': 'chase', 'near': (-4, 10, 26, -8, 3, 58, 60)}},
    'beam': {'title': '4. Балка: пригнись', 'base': 3, 'put': [('ob_desert_beam', 56, 0, 0, (0, 0, 0)), ('ob_desert_beam', 150, 0, 0, (0, PI, 0))], 'eyes': {'a': 'chase', 'near': (14, 8, 26, 9, 8, 56, 60)}},
}
PLAN[5] = {
    'jelly': {'title': '5А. Желейный батут и вафельная стена', 'base': 1, 'put': [('ob_jelly', 34, x, 0, (0, 0, 0)) for x in (-18, 18)] + [('ob_jelly', 62, 0, 0, (0, 0, 0))] + [('ob_waffle', 92, x, 0, (0, 0, 0)) for x in (-18, 0, 18)], 'eyes': {'a': 'chase', 'near': (20, 15, 6, -2, 4, 66, 60)}},
    'spin': {'title': '5Б. Карусель', 'base': 2, 'put': [('ob_carousel', 74, 0, 0, (0, 0, 0), {'rots': {'Turn': (0, .35, 0)}}), ('ob_carousel', 160, 0, 0, (0, 0, 0), {'rots': {'Turn': (0, 1.5, 0)}})], 'eyes': {'a': 'chase', 'near': (-14, 15, 44, 0, 6, 74, 60)}},
    'beam': {'title': '5. Балка: пригнись', 'base': 3, 'put': [('ob_candy_beam', 56, 0, 0, (0, 0, 0)), ('ob_candy_beam', 150, 0, 0, (0, PI, 0))], 'eyes': {'a': 'chase', 'near': (14, 8, 26, 9, 8, 56, 60)}},
}

def gap(d0, d1):
    """Убирает плиты дороги и разметку на отрезке: видно, что лежит на уровне дороги и ниже."""
    def f(p, at):
        if p[0] != 'b' or p[2][0] not in (56, .9): return False
        M = at((d0 + d1) / 2); v = M[:3, :3].T @ (__import__('numpy').array(p[1][:3]) - M[:3, 3]); return abs(v[2]) < (d1 - d0) / 2 and abs(v[0]) < 16
    return f
LAVA = [('Block', (56, .6, 21), d, 0, -2.7, (0, 0, 0), 'FF7A1C', 0, True) for d in range(40, 101, 20)]
PLAN[6] = {
    'slab': {'title': '6А. Плиты над лавой: целая, трещит, тонет, осколки', 'base': 1, 'hide': [gap(27, 113)], 'extra': LAVA, 'put': [({(1, 1): 'ob_slab_crack', (0, 2): 'ob_slab_crack', (2, 0): 'ob_slab_crack', (2, 3): 'ob_slab_crack'}.get((i, j), 'ob_slab'), d, x, {(0, 1): -1.3}.get((i, j), 0), (0, 0 if (i + j) % 2 else PI, 0)) for i, x in enumerate((-18, 0, 18)) for j, d in enumerate((40, 60, 80, 100))] + [('ob_slab_bits', 60, -18, .4, (0, 0, 0))], 'eyes': {'a': 'chase', 'near': (-22, 16, 22, -4, 0, 64, 60)}},
    'vent': {'title': '6Б. Жерла: спит, раскалилось, горит', 'base': 2, 'put': [('ob_vent', 64, 18, 0, (0, 0, 0)), ('ob_vent_hot', 64, 0, 0, (0, 0, 0)), ('ob_vent_hot', 64, -18, 0, (0, 0, 0)), ('ob_flame', 64, -18, .8, (0, 0, 0)), ('ob_vent', 150, 0, 0, (0, 0, 0)), ('ob_vent_hot', 150, 18, 0, (0, 0, 0)), ('ob_flame', 150, 18, .8, (0, 1, 0))], 'eyes': {'a': 'chase', 'near': (6, 13, 32, 0, 5, 66, 64)}},
    'beam': {'title': '6. Балка: пригнись', 'base': 3, 'put': [('ob_lava_beam', 56, 0, 0, (0, 0, 0)), ('ob_lava_beam', 150, 0, 0, (0, PI, 0))], 'eyes': {'a': 'chase', 'near': (14, 8, 26, 9, 8, 56, 60)}},
}
PLAN[7] = {
    'cap': {'title': '7А. Верхняя дорога по шляпкам', 'base': 1, 'put': [('ob_cap_ramp', 43, 18, 0, (0, 0, 0))] + [('ob_cap', 62 + 24 * i, 18, 0, (0, PI * (i % 2), 0)) for i in range(4)] + [('ob_cap_ramp', 120, -18, 0, (0, 0, 0)), ('ob_cap', 139, -18, 0, (0, 0, 0)), ('ob_cap', 163, -18, 0, (0, PI, 0))], 'eyes': {'a': 'chase', 'near': (-14, 17, -34, 17, 5, 70, 62)}},
    'vine': {'title': '7Б. Плети', 'base': 2, 'put': [('ob_vine', 58, 0, 0, (0, 0, 0)), ('ob_vine', 96, -18, 0, (0, PI, 0)), ('ob_vine', 150, 18, 0, (0, 0, 0))], 'eyes': {'a': 'chase', 'near': (-10, 11, -30, 0, 2, 60, 60)}},
    'beam': {'title': '7. Балка: пригнись', 'base': 3, 'put': [('ob_shroom_beam', 56, 0, 0, (0, 0, 0)), ('ob_shroom_beam', 150, 0, 0, (0, PI, 0))], 'eyes': {'a': 'chase', 'near': (10, 8, -20, 4, 8, 56, 60)}},
}
VOID = [('Block', (90, .4, 24), d, 0, -26, (0, 0, 0), '120F33', 0, False) for d in range(66, 130, 20)]
PLAN[8] = {
    'portal': {'title': '8А. Порталы: мятный помогает, красный мешает', 'base': 1, 'put': [('ob_portal_good', 58, 18, 0, (0, 0, 0)), ('ob_portal_bad', 58, -18, 0, (0, 0, 0)), ('ob_portal_bad', 120, 0, 0, (0, 0, 0), {'rots': {'Swirl': (0, 0, .5)}}), ('ob_portal_good', 120, -18, 0, (0, 0, 0))], 'eyes': {'a': 'chase', 'near': (0, 11, -28, 0, 6, 60, 64)}},
    'cliff': {'title': '8Б. Обрыв, невесомость, парящие камни', 'base': 2, 'hide': [gap(60, 120)], 'extra': VOID, 'put': [('ob_cliff', 60, 0, 0, (0, 0, 0)), ('ob_cliff', 120, 0, 0, (0, PI, 0)), ('ob_float1', 82, -20, 3, (0, 0, 0)), ('ob_float2', 88, 3, -2, (.15, .5, .1)), ('ob_float3', 98, 20, 6, (0, 0, 0)), ('ob_float1', 104, -6, -7, (0, 2, 0))], 'eyes': {'a': 'chase', 'near': (-14, 17, -36, 4, -2, 86, 64), 'back': (10, 13, -136, 0, -1, 92, 64)}},
    'beam': {'title': '8. Балка: пригнись', 'base': 3, 'put': [('ob_space_beam', 56, 0, 0, (0, 0, 0)), ('ob_space_beam', 150, 0, 0, (0, PI, 0))], 'eyes': {'a': 'chase', 'near': (10, 8, -20, 4, 8, 56, 60), 'back': (-6, 10, -92, 0, 8, 56, 60)}},
}
