"""Иконка и обложки игры: python3 -I tools/promo/covers.py <имя> [s]  (s: черновик втрое меньше) -> out/promo/<имя>.png"""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from stage import *

def icon(small):
    start(('#ff7a3c', '#ffe07a'), sun=(34, -30), power=3.9, warm='#fff3e0', fill=.95)
    ground('#d6e8ff', bump=.35)
    def yeti(W): turn(W, 'Jaw', x=-22); turn(W, 'Head', x=-6); turn(W, 'ArmR1', x=88, z=-6); turn(W, 'ArmR2', x=44)
    beast('yeti_king', (2.0, 0, 15), 4, 16.5, line=(('run', .8, ''), ('roar', 2, '')), t=1.3, edit=yeti)
    beast('storm_wolf', (7.6, 0, -3.5), -16, h=6.6, t=1.52, edit=lambda W: turn(turn(W, 'Head', y=16, x=4), 'Jaw', x=-14))
    o = np.array((-3.5, -1.2, -3)); prop('sled_start', o, -14, roll=3); rider(o + rot(0, -14, 3) @ seat('sled_start'), -14, 2.05, roll=3, big=1.25, arms=((-140, 0, -50), (-88, 0, 22)), head=(2, 2, -8))
    puffs([((-4, .4, -12), (4, .5, 1.5), 26, .5), ((8, .5, -12), (2.5, .5, 1.5), 22, .45), ((-12, 1, 4), (2, 1, 3), 16, .7)])
    light('AREA', (-26, 20, 26), 1500, '#ffb060', (0, 14, 10), 14); light('AREA', (26, 16, 24), 1200, '#ff7ad0', (0, 12, 10), 14)
    light('AREA', (16, 24, -16), 1800, '#fff0dc', (6, 12, 12), 12)
    return shoot('icon', (-.3, 5.4, -28), (.4, 9.0, 0), 44, (1024, 1024), small=small, roll=-5)

def avatar(small, back='#ff9a2e', hill='#f27a14'):
    """Аватарка канала: голова короля йети наклейкой с белым кантом на ровном фоне, под круглую обрезку."""
    from PIL import Image, ImageDraw; from scipy import ndimage
    start(('#7fb4ff', '#e8f4ff'), sun=(34, -30), power=2.7, warm='#fff3e0', fill=.8); sc = bpy.context.scene; sc.render.film_transparent = True; sc.render.image_settings.color_mode = 'RGBA'
    def head(W):        # всё, кроме головы, стягивается в точку внутри черепа
        turn(turn(W, 'Head', x=2), 'Jaw', x=-26); keep = {'Head'}
        for _ in range(6): keep |= {k for k, q in W['_tree'].items() if q in keep}
        for n in W['_tree']:
            if n not in keep: W[n][:3] = W['Head'][:3]; W[n][3:] = np.eye(3).ravel() * 1e-4
    made = beast('yeti_king', (0, 0, 0), 12, 16.5, line=(('idle', 3, ''),), t=1.0, edit=head, glow=1.25)
    vs = [v for m in made for v in m.data.vertices if (v.co - made[0].data.vertices[0].co).length < 30]; z = [v.co.z for v in vs]; lo, hi = min(z), max(z); brow, chin = lo + .63 * (hi - lo), lo + .19 * (hi - lo)
    for v in vs:        # корона и борода короче, чтобы лицо заняло круг
        if v.co.z > brow: v.co.z = brow + (v.co.z - brow) * .5
        elif v.co.z < chin: v.co.z = chin + (v.co.z - chin) * .6
    light('AREA', (-20, 12, -20), 900, '#fff0dc', (0, 12, 0), 12); light('AREA', (20, 18, 10), 1800, '#ff7ad0', (0, 13, 0), 10)
    f = shoot('avatar', (-1, 9.5, -34), (0, 14, 0), 46, (1400, 1400), small=small, roll=-4, bloom=0); im = Image.open(f).convert('RGBA')
    im = im.crop(im.getchannel('A').point(lambda v: 255 * (v > 40)).getbbox()); y, x = np.nonzero(np.array(im)[..., 3] > 40); far = lambda c: np.hypot(x - im.width / 2, y - c).max()
    cy = min(range(0, im.height, 2), key=far); k = 452 / far(cy); im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)     # голова вписана в круг с запасом на кант
    pad = Image.new('RGBA', (1024, 1024)); pad.paste(im, ((1024 - im.width) // 2, 512 - round(cy * k))); a = pad.getchannel('A')
    away = ndimage.distance_transform_edt(~ndimage.binary_fill_holes(np.array(a) > 128)); fat = lambda r: Image.fromarray((np.clip(r + .5 - away, 0, 1) * 255).astype('uint8'))
    res = Image.new('RGBA', (1024, 1024), back); ImageDraw.Draw(res).polygon([(0, 1024), (0, 640), (150, 520), (270, 650), (400, 560), (560, 760), (700, 600), (800, 660), (900, 500), (1024, 620), (1024, 1024)], fill=hill)
    res.paste('#b8500a', (0, 14), fat(24)); res.paste('#ffffff', (0, 0), fat(24)); res.paste('#241536', (0, 0), fat(7)); res.alpha_composite(pad); res.convert('RGB').save(f); return f

def rope(a, b, color='#b5783f', r=.12, sag=.6):
    a, b = np.array(a, float), np.array(b, float); T = np.linspace(0, 1, 9); P = [a + (b - a) * t - np.array((0, 4 * sag * t * (1 - t), 0)) for t in T]
    for p, q in zip(P, P[1:]):
        d = q - p; l = np.linalg.norm(d); z = -d / l; x = np.cross((0, 1, 0), z); x /= np.linalg.norm(x); box((2 * r, 2 * r, l + .05), color, (p + q) / 2, np.stack([x, np.cross(z, x), z], 1), 0)

def road(edge, curb, z0=-160, z1=260, w=22):
    """Бордюр игры: чередование цветов по краю трассы."""
    for i, z in enumerate(np.arange(z0, z1, 9)):
        for s in (-1, 1): box((2.2, 1.5, 8.6), edge if i % 2 else curb, (s * w, .5, z), bevel=.15)

def trees(names, seed, count, near, z, k=(.8, 1.3), far=110):
    rnd = np.random.default_rng(seed)
    for i in range(count): s = 1 if i % 2 else -1; prop(names[i % len(names)], (s * rnd.uniform(near, far), 0, rnd.uniform(*z)), rnd.uniform(0, 360), rnd.uniform(*k))

def ride(name, at, yaw=0, k=1, pitch=0, roll=0, man=1.95, **who):
    """Сани с человечком. who: руки, голова, лицо."""
    o = np.array(at, float); prop(name, o, yaw, k, pitch=pitch, roll=roll); rider(o + rot(pitch, yaw, roll) @ seat(name) * k, yaw, man, pitch=pitch, roll=roll, **who); return o

def chase(small):
    """Погоня: сани в прыжке, по бокам волк и лев, йети замахнулся."""
    start(('#1f7dff', '#c8f0ff'), sun=(36, -36), power=3.9, warm='#fff1d8', fill=.95); ground('#f2f8ff', bump=.5, hill=3, flat=34); road('#ffffff', '#3f8cf0', w=32)
    trees(['snow_a', 'snow_b', 'snow_c'], 4, 24, 44, (30, 190)); prop('mount_a', (-190, -10, 330), 20, 1.3); prop('mount_b', (190, -10, 360), 200, 1.2)
    def yeti(W): turn(W, 'Jaw', x=-22); turn(W, 'Head', x=-4, y=-10); turn(W, 'ArmR1', x=88, z=-6); turn(W, 'ArmR2', x=44)
    beast('yeti_king', (6.5, 0, 22), -4, 25, line=(('run', .8, ''), ('roar', 2, '')), t=1.3, edit=yeti)
    ride('sled_husky', (-6.6, 2.6, -7), -8, 1, pitch=9, roll=4, man=2.8, big=1.25, arms=((-150, 0, -48), (-160, 0, 40)), head=(-4, 4, -6))
    beast('storm_wolf', (13.6, 0, -9), -10, h=9.4, t=1.52, edit=lambda W: turn(turn(W, 'Head', y=10), 'Jaw', x=-16)); beast('sun_lion', (-19.5, 0, -6), 12, h=9.6, t=1.63, edit=lambda W: turn(turn(W, 'Head', y=-8, x=-6), 'Jaw', x=-14))
    puffs([((-6, 1.2, 0), (4.5, .8, 3), 60, .8), ((14, .5, -10), (3, .5, 3), 34, .6), ((-20, .5, -8), (3, .5, 3), 34, .6), ((6, 1.2, 14), (10, 1.2, 3), 50, 1.4)])
    light('AREA', (-34, 30, 50), 5600, '#7ae0ff', (4, 18, 24), 16); light('AREA', (10, 26, -34), 3600, '#fff0dc', (-2, 10, 4), 16)
    return shoot('chase', (-.5, 6.2, -41), (-1.4, 12.6, 0), 43, small=small, roll=-4)

def dusk():
    """Закат над снегом: небо, солнце и земля."""
    start(('#2f7bea', '#ffa24a'), sun=(26, -48), power=4.4, warm='#ffdcae', fill=.95); sky = next(n for n in bpy.context.scene.world.node_tree.nodes if n.type == 'VALTORGB').color_ramp; sky.elements[1].position = .72; sky.elements.new(.36).color = (*lin(rgb('#ff8f86')), 1); ground('#fbfaff', bump=.28, hill=4, flat=34)

def wall(small, empty=0):
    """Вертикальный фон 1080×1920 на закате. wall 1: та же долина без героев, под текст или под человека в кадре."""
    dusk()
    trees(['snow_a'], 9, 26, 30, (20, 200), (.9, 1.6), 90)
    prop('mount_a', (-120, -40, 360), 30, 1.6); prop('mount_b', (120, -40, 400), 190, 1.7); prop('mount_a', (10, -50, 480), 120, 2.0)
    prop('snow_big', (-46, -2, 104), 20, .9); prop('snow_big', (52, -2, 140), 200, .95)
    prop('snow_a', (-17, -1, -26), 40, .8); prop('snow_a', (17.5, -1, -22), 200, .95)
    if not empty:
        def yeti(W): turn(W, 'Jaw', x=-24); turn(W, 'Head', x=8, y=0); turn(W, 'ArmR1', x=88, z=-6); turn(W, 'ArmR2', x=44)
        beast('yeti_king', (.8, 1, 32), 0, 37, line=(('run', .8, ''), ('roar', 2, '')), t=1.3, edit=yeti)
        ride('sled_husky', (.6, 1.6, -20), -6, .9, pitch=6, roll=5, man=2.3, big=1.25, arms=((-150, 0, -40), (-160, 0, 32)), head=(-4, 4, -6))
        beast('storm_wolf', (9.2, 0, -15), -4, h=7.4, t=1.52, edit=lambda W: turn(turn(W, 'Head', y=6), 'Jaw', x=-16))
        beast('sun_lion', (-9.0, 0, -14), 6, h=7.6, t=1.63, edit=lambda W: turn(turn(W, 'Head', y=-4, x=-6), 'Jaw', x=-14))
        puffs([((.6, .8, -11), (4, .7, 3), 60, .7), ((9, .5, -13), (2.6, .5, 3), 34, .55), ((-9, .5, -12), (2.6, .5, 3), 34, .55), ((3, 1.2, 20), (12, 1.2, 3), 60, 1.6)])
        light('AREA', (34, 36, 60), 9000, '#ff9a5a', (3, 26, 30), 18); light('AREA', (-16, 44, -20), 16000, '#fff0dc', (4, 26, 26), 16); light('AREA', (-12, 30, -56), 5000, '#fff0dc', (0, 6, -10), 18)
    return shoot('wall_empty' if empty else 'wall', (0, 21, -69), (0, 20.6, 0), 60, (1080, 1920), 64, small=small, roll=0 if empty else -3)

def banner(small):
    """Широкая шапка профиля: герои по краям, середина спокойная, всё важное в средней полосе 3:1."""
    dusk(); trees(['snow_a'], 12, 34, 40, (30, 200), (.9, 1.6), 130); prop('mount_a', (-150, -40, 360), 30, 1.6); prop('mount_b', (170, -40, 400), 190, 1.7); prop('mount_a', (10, -50, 420), 120, 1.7)
    prop('snow_big', (-14, -2, 118), 10, .8); prop('snow_big', (62, -2, 130), 20, .8); prop('snow_big', (-92, -2, 140), 200, .9)
    def yeti(W): turn(W, 'Jaw', x=-24); turn(W, 'Head', x=6, y=0); turn(W, 'ArmL1', x=88, z=6); turn(W, 'ArmL2', x=44)
    beast('yeti_king', (-18, -5, 12), -10, 27, line=(('run', .8, ''), ('roar', 2, '')), t=1.3, edit=yeti)
    ride('sled_husky', (18.5, 3.4, -10), 4, 1.1, pitch=8, roll=5, man=2.9, big=1.25, arms=((-150, 0, -40), (-160, 0, 32)), head=(-4, 4, -6))
    beast('storm_wolf', (29.5, 1, -6), 6, h=10, t=1.52, edit=lambda W: turn(turn(W, 'Head', y=6), 'Jaw', x=-16)); beast('sun_lion', (7.6, 1, -5), 2, h=10, t=1.63, edit=lambda W: turn(turn(W, 'Head', y=-4, x=-6), 'Jaw', x=-14))
    puffs([((18.5, 1.4, -4), (4, .9, 3), 60, .8), ((29.5, 1, -4), (3, .7, 3), 34, .6), ((7.6, 1, -3), (3, .7, 3), 34, .6)])
    light('AREA', (-44, 44, -36), 14000, '#fff0dc', (-24, 20, 6), 16); light('AREA', (14, 34, -56), 7000, '#fff0dc', (20, 8, -8), 18)
    return shoot('banner', (0, 13, -64), (0, 11, 0), 40, (1800, 1000), 64, small=small)

def giants(small):
    """Маленький зверь на руках, над игроком нависли редкие великаны."""
    start(('#4a2be0', '#ff9ec4'), sun=(34, -30), power=3.8, warm='#fff0dc', fill=1.0); ground('#efe9ff', bump=.4, hill=2); trees(['space_a', 'space_b', 'space_c'], 5, 18, 50, (60, 190))
    look = lambda x, y=0: lambda W: turn(W, 'Head', x=x, y=y)
    beast('void_tarasque', (-3.5, 0, 22), -6, h=27, line=(('idle', 3, ''),), t=1.1, edit=lambda W: turn(turn(W, 'Head', x=-22, y=-4), 'Jaw', x=-16))
    beast('inferno_dragon', (-29, 0, 24), 16, h=24, line=(('idle', 3, ''),), t=1.4, edit=look(-12, -6)); beast('celestial_qilin', (25, 0, 34), -14, h=27, line=(('idle', 3, ''),), t=1.2, edit=look(-10, 6))
    beast('frost_mammoth', (47, 0, 48), -20, h=24, line=(('idle', 3, ''),), t=1.0); beast('phoenix', (-54, 0, 46), 24, h=26, line=(('joy', 3, ''),), t=1.0)
    rider((14.6, 4.1, -12), -16, 2.4, big=1.35, arms=((-24, 0, -34), (-150, 0, 34)), head=(8, 4, 0), legs=(0, 0), face='scream'); beast('frost_jerboa', (6.4, 0, -15), 0, h=5.4, line=(('idle', 3, ''),), t=1.0, edit=look(12, -10))
    light('AREA', (0, 50, 64), 15000, '#ff8ad8', (0, 16, 26), 30); light('AREA', (12, 26, -40), 7600, '#fff0e0', (0, 12, 14), 24)
    return shoot('giants', (1.5, 4.4, -43), (-.5, 12.4, 4), 41, small=small, roll=2)

def lava(small):
    """Мимо вулкана: дракон над санями, игрок доволен."""
    start(('#c2264a', '#ffcf5a'), sun=(38, -28), power=4.0, warm='#ffe6c0', fill=1.05); ground('#7a4a48', bump=.9, hill=5, flat=34); road('#ff7a2a', '#4a2f33', w=32)
    trees(['lava_a', 'lava_b', 'lava_c'], 8, 22, 46, (30, 190)); prop('lava_big', (36, -6, 210), 200, 1.15)
    beast('inferno_dragon', (-9, 14, 26), 10, h=19, line=(('run', 3, ''),), t=1.62, edit=lambda W: turn(turn(W, 'Head', x=-10), 'Jaw', x=-22))
    ride('sled_lava', (7.5, 2.2, -5), 10, 1, pitch=8, roll=-4, man=2.8, big=1.25, arms=((-168, 0, -34), (-168, 0, 34)), head=(-4, -6, 6), face='smile')
    beast('night_panther', (-5.5, 0, -10), 10, h=9, t=1.5, edit=lambda W: turn(W, 'Jaw', x=-16)); beast('crystal_dimetrodon', (-20, 0, -4), 14, h=9.5, t=1.6, edit=lambda W: turn(W, 'Jaw', x=-14)); beast('lava_babirusa', (22, 0, 2), -8, h=9.5, t=1.55, edit=lambda W: turn(W, 'Jaw', x=-10))
    puffs([((6, .8, 1), (5, .6, 3), 46, .8), ((-6, .5, -10), (3, .4, 3), 26, .5)], '#ffc89a'); puffs([((0, 16, 40), (38, 12, 20), 60, .3)], '#ff8a2a', glow=5)
    light('AREA', (0, 36, 70), 15000, '#ff8a3a', (0, 12, 16), 34); light('AREA', (4, 24, -40), 7000, '#fff0dc', (0, 10, 6), 22)
    return shoot('lava', (.5, 6, -41), (-.4, 12.4, 0), 43, small=small, roll=4)

def eggs(small):
    """Редкое яйцо над головой, вокруг яйца миров, сзади гидра."""
    start(('#0f9ae6', '#b8ffe8'), sun=(38, -26), power=3.9, warm='#fff2dc', fill=1.0); ground('#f2f8ff', bump=.4, hill=2); trees(['snow_a', 'snow_b', 'snow_c'], 6, 22, 46, (50, 170))
    beast('toxic_hydra', (-13, 0, 27), 6, h=25, line=(('roar', 2, ''),), t=1.0); beast('phoenix', (18, 0, 26), -10, h=22, line=(('joy', 3, ''),), t=.95)
    for n, x, z, y in (('egg_lava', 21, -5, 20), ('egg_crystal', 12.4, -9, 8), ('egg_candy', -10.4, -9, -8), ('egg_pine', -19.5, -5, -20)): prop('nest', (x, -.4, z), x * 9, 1.15); prop(n, (x, .4, z), y, 1.35, glow=1.8)
    rider((1, 4.6, -7), 0, 2.7, big=1.3, arms=((-172, 0, -20), (-172, 0, 20)), head=(6, 0, 0), legs=(0, 0), face='smile'); prop('egg_space', (1, 13.4, -7), 12, 1.25, glow=2.6)
    light('AREA', (1, 19, -18), 700, '#d07aff', (1, 14, -7), 5); light('AREA', (0, 40, 60), 9000, '#8affc8', (0, 16, 26), 26); light('AREA', (6, 24, -40), 5200, '#fff4e4', (0, 10, 0), 20)
    return shoot('eggs', (0, 7.4, -42), (.2, 11.8, 0), 40, small=small, roll=-2)

def tame(small):
    """Дикий олень в лесу: игрок накинул петлю."""
    start(('#1f8bff', '#dcffd0'), sun=(40, -36), power=4.1, warm='#fff0c8', fill=1.0); ground('#7fcf55', bump=.8, hill=3, flat=34); road('#ffffff', '#2f8b3d', w=32)
    trees(['pine_a', 'pine_b', 'pine_c'], 6, 34, 42, (20, 200)); prop('pine_big', (-96, -2, 200), 200, .8)
    beast('spirit_stag', (10.5, 0, 3), -10, h=19, t=1.5, edit=lambda W: turn(W, 'Head', y=-4, x=-8))
    ride('sled_moss', (-7.6, 1.8, -7), 8, 1.05, pitch=8, roll=-3, man=2.8, big=1.3, arms=((-168, 0, -44), (-168, 0, 40)), head=(-2, -2, -4), face='smile')
    beast('leaf_pangolin', (-19.5, 0, -6), 10, h=8.6, t=1.5); beast('snow_markhor', (20.5, 0, -3), -8, h=9.5, t=1.6, edit=lambda W: turn(W, 'Head', x=-6))
    puffs([((-9, .8, 0), (5, .6, 3), 46, .8), ((10, .5, 2), (4, .5, 3), 34, .6)], '#f4e6b8')
    light('AREA', (-34, 32, 48), 6000, '#fff09a', (0, 14, 6), 18); light('AREA', (6, 26, -40), 5200, '#ffffff', (0, 10, 2), 18)
    light('AREA', (22, 14, -34), 3000, '#fff6d8', (10, 13, 0), 12); return shoot('tame', (0, 5.4, -42), (.2, 13.4, 0), 46, small=small, roll=3)

if __name__ == '__main__': print(globals()[sys.argv[1]]('s' in sys.argv[2:], *[int(x) for x in sys.argv[2:] if x.isdigit()]))
