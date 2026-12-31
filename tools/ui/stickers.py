"""Наклейки: звери, яйца, сани, предметы и товары с белым кантом, снятые с моделей игры.
python3 -I tools/ui/stickers.py render [часть/частей]  -> out/ui/st/<имя>.png 512x512, готовые пропускает
python3 tools/ui/stickers.py pack                      -> out/ui/atlas_<n>.png 1024x1024 по 9 штук и out/ui/atlas.json
python3 tools/ui/stickers.py sheet                     -> out/ui/sheet.jpg, посмотреть глазами"""
import sys, pathlib, json, re
root = pathlib.Path(__file__).resolve().parents[2]; ST = root / 'out/ui/st'; ST.mkdir(parents=True, exist_ok=True)
pets = [p for p in re.findall(r'^add\("(\w+)"', (root / 'src/shared/PetData.luau').read_text(), re.M) if p != 'walrus_pup']
sleds = [p.stem for p in sorted((root / 'assets/rbxm').glob('sled_*.rbxm'))]
eggs = [p.stem for p in sorted((root / 'assets/rbxm').glob('egg_*.rbxm')) if '_lucky_' not in p.stem and p.stem != 'egg_radiant']
# Счастливые яйца лежат отдельным листом: python3 -I tools/ui/lucky_st.py снимает, python3 tools/ui/stickers.py lucky выкладывает.
LUCKY = [e.replace('egg_', 'egg_lucky_') for e in eggs if e != 'egg_yeti']
THINGS = {'tower_climb': 20, 'tower_cart': 60, 'drum_jump': 20, 'drum_tall': 205, 'drum_bongo': 20, 'drum_lid': 24, 'spring_towel': 25, 'spring_wave': 155, 'hill_tube1': 24, 'doze_feather': 30, 'doze_bear': 20, 'lake_fish': 64, 'lake_hands': 8, 'nest': 0, 'coin': 20, 'treat': 14, 'tuft': 14, 'sign': 14, 'potion_speed': 14, 'potion_coins': 14, 'potion_luck': 14, 'chest': 30, 'podium': 14, 'flag_gold': 0, 'stall': 24, 'garage': 24, 'mill_1': 34, 'mill_2': 34, 'mill_3': 34, 'mill_4': 34, 'campfire': 0, 'lantern': 0, 'cabin': 24}
GOODS = [g for g in 'SpeedX2 CoinsX2 PackLeader Vip Nests Magnet Drakkar Lucky StarterPack PhoenixPack TrackReroll Lasso TrainHour CoinsS CoinsM CoinsL Potions YetiEvent Revive SkipHatch Pull50 Pull100'.split()]
# Миры: островок из дороги, большого предмета, предмета поменьше и камня. (роль, рост, x, z, поворот)
WORLDS = {w: [('a', 15, -3.4, 3, 20), ('b', 10, 5, 2.5, -20), ('o1', 5.2, 3.4, -4.6, 10), ('bit1', 3.2, -4.6, -5, 0)] for w in 'snow pine crystal desert candy lava shroom space'.split()}
# Вещи на кнопках мест лагеря. Кадра остальных в рабочей папке нет: python3 -I tools/ui/stickers.py render, потом python3 tools/ui/stickers.py places снимает только их и кладёт отдельным листом.
PLACES = ['lake_fish', 'lake_hands', 'doze_feather', 'doze_bear', 'hill_tube1', 'tower_climb', 'tower_cart', 'drum_jump', 'drum_tall', 'drum_bongo', 'drum_lid', 'spring_towel', 'spring_wave']
# Шар и постройки лагеря: отдельный лист, python3 tools/ui/stickers.py trek. Шар снят кадром из сцены (bluff home_film, кадр 30): его лицо живёт на костях, render такое не умеет.
TREK = ['yeti_balloon', 'haul_snow', 'crate_1', 'wheel_2', 'kettle_2', 'horn_2', 'scope_2']
TURN = {'haul_snow': 20, 'crate_1': 28, 'wheel_2': 24, 'kettle_2': 26, 'horn_2': -120, 'scope_2': 32}
PACKS = ['shatter_bull', 'hoop_cobra', 'prism_ceratops'] # звери наборов: стоят как вылеплены и лежат отдельными листами, остальные листы не трогает. python3 tools/ui/stickers.py packs бык и кобра, dome трицератопс и картинка его набора
# Событие у моржа: сияющие звери и яйцо. Отдельный лист: python3 tools/ui/stickers.py post
POST = ['egg_radiant', 'yeti_king.radiant', 'celestial_qilin.radiant', 'void_tarasque.radiant', 'walrus_pup.radiant', 'walrus_pup.normal']
LOOKS = ('normal', 'ice', 'gold', 'rainbow')
names = [f'{p}.normal' for p in pets] + eggs + [n for n in THINGS if n not in PLACES] + sleds + GOODS + ['yeti_king.normal'] * ('yeti_king' not in pets) + [f'{p}.{k}' for k in LOOKS[1:] for p in pets] + [f'w_{w}' for w in WORLDS] + ['s_shield', 's_nitro', 's_power', 'big_bo', 'snow_mitt', 'snow_hero', 'snow_legs', 'forest_leshy.normal', 's_pan']
names += PLACES + TREK + ['DomePack'] + POST; GOODS.append('DomePack')
THINGS.update(TURN)
# Кнопки во дворе: чем угощают и мяч, отдельный лист, python3 tools/ui/stickers.py guest. Снимает tools/ui/guest_st.py: этих вещей нет в out/promo/props.json.
GUEST = ['treat_fish', 'treat_corn', 'treat_bone', 'treat_nut', 'treat_hay', 'treat_honey', 'yard_ball']
# Верхом: седло «Верхом» и сапог со стрелкой «Слезть», python3 -I tools/ui/stickers.py render 0/1 ride ride_off, потом python3 tools/ui/stickers.py ride.
RIDE = ['ride', 'ride_off']
names += RIDE
# Вещи для стройки во дворе, четыре листа: python3 -I tools/decor/cards.py снимает, python3 tools/ui/stickers.py decor выкладывает.
DECOR = ['decor_' + n for n in re.findall(r'^\t(\w+) = \{ n = \d+', (root / 'src/shared/Decor.luau').read_text(), re.M)]


# Шкуры барабанов игра кладёт отдельно, чтобы гнулись: место, наклон, радиус, глубина.
SKINS = {'drum_jump': [((0, 2.02, 0), 0, 2.7, .1)], 'drum_tall': [((0, 1.55 + 2.35 * .6157, -4.05 + 2.35 * .788), 52, 1.66, .1)], 'drum_bongo': [((-.86, 2.2, -1.75), 0, .93, .06), ((.86, 2.3, -1.75), 0, .75, .06)]}
def skinned(g, n, yaw):
    import math
    g['prop'](n, (0, 0, 0), yaw, 1, glow=1.4); key, _, _, *rest = g['props']['drum_skin']['parts'][0]; was = g['props']['drum_skin']
    for (x, y, z), a, r, d in SKINS[n]:
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); g['props']['drum_skin'] = {'parts': [[key, [x, y - c * d / 2, z - s * d / 2, 1, 0, 0, 0, c, -s, 0, s, c], [2 * r, d, 2 * r], *rest]]}; g['prop']('drum_skin', (0, 0, 0), yaw, 1)
    g['props']['drum_skin'] = was


def render(part, of, only=None):
    src = (root / 'tools/promo/items.py').read_text().split("if __name__")[0].replace('str(pathlib.Path(__file__).resolve().parent)', repr(str(root / 'tools/promo')))
    src = src.replace('(1024, 1024), 64, small', '(512, 512), 40, small')
    src = src[:src.index('    im = Image.open(f)')] + "    Image.open(f).convert('RGBA').save(ST / (name + '.png')); print(name, flush=True)\n"
    g = {'__name__': 'items', 'ST': ST}; exec(src, g)
    for n in names[part::of]:
        if (ST / f'{n}.png').exists() or only and n not in only: continue
        if n[:2] == 'w_':
            g[n] = lambda: (island(g, n[2:]), '#fff')[1]
        elif n[:2] == 's_':
            g[n] = lambda: (skill(g, n[2:]), '#fff')[1]
        elif n in RIDE:
            g[n] = lambda: (riding(g, n), '#fff')[1]
        elif n == 'big_bo':
            g[n] = lambda: (g['bo'](-8, 16, 0, False), ('#fff', (.02, .74, .58)))[1]
        elif '.' in n:
            i, look = n.split('.'); g[n] = lambda: (g['beast'](i, (0, 0, 0), 24, 8, () if i in PACKS or i == 'post_walrus' else g['IDLE'], 1.3, look=look), '#fff')[1]
        elif n in SKINS:
            g[n] = lambda: (skinned(g, n, THINGS[n]), '#fff')[1]
        elif n not in GOODS:
            g[n] = lambda: (g['prop'](n, (0, 0, 0), -38 if n in sleds else {'snow_hero': -24, 'snow_mitt': 14, 'snow_legs': -40}.get(n, THINGS.get(n, 14)), 1, glow=1.4), '#fff')[1]
        try: g['make'](n, False)
        except Exception as e: print('НЕТ', n, repr(e)[:160], flush=True)
        if n == 'big_bo': round_(ST / f'{n}.png')


def round_(f):
    """Портрет по грудь: ниже глаз всё срезано кругом, макушка выходит за него."""
    from PIL import Image, ImageDraw, ImageChops
    im = Image.open(f); w, h = im.size; m = Image.new('L', im.size); d = ImageDraw.Draw(m); d.rectangle((w * .14, 0, w * .86, h * .5), fill=255); d.ellipse((w * .14, h * .14, w * .86, h * .86), fill=255)
    im.putalpha(ImageChops.multiply(im.split()[3], m)); im.save(f)


def skill(g, n):
    """Умения ступеней: щит, ускорение, сила. Объёмные плашки с фаской, повёрнуты как магнит."""
    import math, numpy as np
    A = g['rot'](0, 24, -8)
    def plate(P, color, z=0., d=1., cut=.35, at=(0, 0)):
        P = np.array(P, float); P = P + np.array(at); c = P.mean(0); n = len(P); E = np.roll(P, -1, 0) - P; N = np.stack([E[:, 1], -E[:, 0]], 1); N /= np.linalg.norm(N, axis=1, keepdims=True); M = N + np.roll(N, 1, 0); M /= (M * N).sum(1, keepdims=True)
        I = P - M * cut; V = [A @ np.array((x, y, zz)) for Q, zz in ((P, z + d), (P, z + cut), (I, z)) for x, y in Q]
        F = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in (0, 1) for i in range(n)]; g['solid'](V, F, color)
        # Лицо треугольниками: фигуры невыпуклые.
        import mathutils; T = mathutils.geometry.tessellate_polygon([[mathutils.Vector((x, y, 0)) for x, y in I]]); g['solid']([A @ np.array((x, y, z)) for x, y in I], [tuple(a) if np.linalg.det(np.array((I[a[1]] - I[a[0]], I[a[2]] - I[a[0]]))) < 0 else tuple(a)[::-1] for a in T], color)
    if n == 'shield':
        L = [(0, 5.2), (2.2, 4.3), (4.2, 4.1), (4.2, .6), (3.2, -2.2), (0, -5.2)]; H = L[::-1] + [(-x, y) for x, y in L[1:-1]]
        plate(H, '#ffc23a', 0, 1.6, .4); plate([(x * .78, y * .78) for x, y in H], '#2f8bff', -.35, 1, .25)
        plate([(-1.5, 3.0), (-3.0, 2.9), (-3.0, .5), (-2.2, -1.5), (0, -3.6), (0, 3.6)], '#8fd0ff', -.6, 1, .2)
    elif n == 'nitro':
        for i, c in enumerate(('#ff4b2b', '#ff9a1f', '#ffe04a')):
            y = -4.4 + i * 3.1; k = 1 - .1 * i; plate([(x * k, v + y) for x, v in ((0, 1.2), (4.3, -2), (4.3, 1.2), (0, 4.6), (-4.3, 1.2), (-4.3, -2))], c, -.5 * i, 1.5, .35)
    elif n == 'pan':
        # Сковорода под углом: видны дно, борт изнутри и снаружи, дырка в ручке; рядом три черты удара.
        T = g['rot'](0, 0, 24) @ g['rot'](-26) @ g['rot'](0, 62); go = lambda x, y, z: tuple(T @ np.array((x, y, z)))
        for prof, c in (([(0, -.6), (4.1, -.6), (4.6, -.1), (5.5, 2.2)], '#4a5588'), ([(5.5, 2.2), (5.95, 2.3), (5.9, 2.8), (5.3, 2.75)], '#dfe6ff'), ([(5.3, 2.75), (4.5, .4), (4.1, .1)], '#7d8bc4'), ([(4.1, .1), (0, .1)], '#39426b')): g['lathe'](prof, c, R=T, n=36)
        g['tube']([go(0, 1.6, -4.8), go(0, 1.9, -6.4)], 1.05, '#aeb9e8'); g['tube']([go(0, 1.9, -6.2), go(0, 2.2, -9), go(0, 2.4, -10.6)], [1.2, 1.5, 1.45], '#ee3b4c', n=14)
        g['tube']([go(1.3 * np.sin(t), 2.45, -11.6 + 1.3 * np.cos(t)) for t in np.linspace(0, 2 * np.pi, 19)], .55, '#ffc23a')
        for a in (100, 128, 156): c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); plate([(c * r - s * w, s * r + c * w) for r, w in ((6.4, -.4), (9.6, -.95), (9.6, .95), (6.4, .4))], '#ffd84a', 0, .8, .15)
    else:
        plate([(1.6, 5.6), (-3.6, -.7), (-.4, -.7), (-1.9, -5.6), (3.7, 1.1), (.5, 1.1), (3.0, 5.6)], '#ffc81f', 0, 1.8, .4)


def riding(g, n):
    import math, numpy as np
    T = g['rot'](0, 0, -6) @ g['rot'](24) @ g['rot'](0, 64 if n == 'ride' else 52)
    go = lambda x, y, z: tuple(T @ np.array((x, y, z), float))
    def sheet(f, nu, nv, color, thick):
        # Лист с толщиной: верх, низ и край.
        top = [f(u, v, 0) for u in np.linspace(-1, 1, nu) for v in np.linspace(-1, 1, nv)]; low = [f(u, v, thick) for u in np.linspace(-1, 1, nu) for v in np.linspace(-1, 1, nv)]; k = nu * nv
        F = [(i * nv + j, i * nv + j + 1, (i + 1) * nv + j + 1, (i + 1) * nv + j) for i in range(nu - 1) for j in range(nv - 1)]
        ring = [j for j in range(nv)] + [i * nv + nv - 1 for i in range(1, nu)] + [(nu - 1) * nv + j for j in range(nv - 2, -1, -1)] + [i * nv for i in range(nu - 2, 0, -1)]
        g['solid']([go(*p) for p in top + low], F[:] + [tuple(q + k for q in f_[::-1]) for f_ in F] + [(a, a + k, b + k, b) for a, b in zip(ring, ring[1:] + ring[:1])], color)
    if n == 'ride':
        def seat(wide, long, drop, lift):
            def f(u, v, t):
                a = v * 1.5; back = 3.3 if u > 0 else 2.6; y = lift + back * abs(u) ** 2.6 * math.cos(a * .8) ** 2
                r = (wide - .5 * abs(u)) - t; return (r * math.sin(a), y + r * (math.cos(a) - 1) - (abs(v) ** 2.2) * drop * (1 - .55 * u * u) - t * .3, u * long)
            return f
        sheet(seat(3.3, 5.4, .9, -.1), 17, 21, '#ee3b4c', .5) # потник
        sheet(seat(3.75, 4.5, -.6, .9), 17, 21, '#c8642f', .8) # седло
        g['tube']([go(3.1 * math.sin(a), 4.5 + 2.6 * (math.cos(a) - 1), 4.5) for a in np.linspace(-1.1, 1.1, 13)], .6, '#ffc23a')
        g['tube']([go(0, 3.0, -4.2), go(0, 4.5, -4.7), go(0, 5.2, -5.2)], [.8, .7, .95], '#ffc23a', n=16)
        g['tube']([go(4.0, .2, -.6), go(4.3, -3.4, -.6)], .55, '#7a3818')
        g['tube']([go(4.35, y, -.6 + z) for y, z in ((-3.3, 0), (-4.0, .9), (-5.6, 1.7), (-6.5, 1.75), (-6.6, 0), (-6.5, -1.75), (-5.6, -1.7), (-4.0, -.9), (-3.3, 0))], .42, '#ffc23a')
    else:
        # Сапог: голенище, стопа, каблук, рядом стрелка вниз.
        g['tube']([go(0, 6.4, 1.6), go(0, 2.5, 1.7), go(0, -.6, 1.6), go(0, -2.4, 1.4)], [2.4, 2.05, 1.95, 2.1], '#c8642f', n=22); g['tube']([go(0, 6.9, 1.6), go(0, 5.3, 1.6)], 2.75, '#ffc23a', n=22)
        g['tube']([go(0, -1.6, 1.6), go(0, -1.9, -.6), go(0, -2.2, -2.8), go(0, -2.35, -4.4), go(0, -2.4, -5.3)], [2.0, 2.05, 1.95, 1.6, .7], '#c8642f', n=22)
        for z0, z1, y in ((3.6, .9, -4.35), (-1.0, -5.4, -4.1)): g['solid']([go(x, y + h, z) for h in (0, .9) for x, z in ((-1.8, z0), (1.8, z0), (1.8, z1), (-1.8, z1))], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], '#5a2a14')
        A = g['rot'](0, 12, -4)
        P = np.array([(-1.1, 5), (-1.1, .4), (-2.9, .4), (0, -3.6), (2.9, .4), (1.1, .4), (1.1, 5)], float); P[:, 0] -= 6.2
        c = P.mean(0); I = c + (P - c) * .84; k = len(P); V = [A @ np.array((x, y, z)) for Q, z in ((P, 1.2), (P, .3), (I, 0)) for x, y in Q]
        F = [(r * k + i, r * k + (i + 1) % k, (r + 1) * k + (i + 1) % k, (r + 1) * k + i) for r in (0, 1) for i in range(k)]; g['solid'](V, F, '#36c95f'); g['solid']([A @ np.array((x, y, 0)) for x, y in I], [(6, 5, 1, 0), (4, 3, 2)], '#36c95f')


def island(g, w):
    zones = (root / 'src/shared/Zones.luau').read_text(); row = zones[zones.index(f'id = "{w}"'):][:400]; top, side = (re.search(k + r' = c\("(\w+)"\)', row)[1] for k in ('ground', 'edge'))
    g['lathe']([(0, -5.2), (3.4, -4.6), (7.6, -2.4), (9.6, -.9), (9.9, 0)], '#' + side, n=40); g['lathe']([(9.9, 0), (9.7, .5), (0, .5)], '#' + top, n=40)
    for role, tall, x, z, yaw in WORLDS[w]:
        o = g['prop'](f'{w}_{role}', (0, 0, 0), yaw, 1, glow=1.4); g['bpy'].context.view_layer.update(); z0 = [(q.matrix_world @ v.co).z for q in o for v in q.data.vertices]; k = tall / (max(z0) - min(z0))
        for q in o: g['bpy'].data.objects.remove(q)
        g['prop'](f'{w}_{role}', (x, .4 - min(z0) * k, z), yaw, k, glow=1.4)


CELL, EDGE = 341, 7
def sticker(p):
    from PIL import Image, ImageFilter
    im = Image.open(p).convert('RGBA'); a = im.split()[3].point(lambda v: 255 if v > 40 else 0); im = im.crop(a.getbbox()); k = (CELL - 2 * EDGE - 6) / max(im.size)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS); box = Image.new('RGBA', (CELL, CELL)); box.paste(im, ((CELL - im.width) // 2, (CELL - im.height) // 2))
    big = box.split()[3].resize((CELL * 2,) * 2, Image.LANCZOS).point(lambda v: 255 if v > 70 else 0)
    # Кант закрывает и щели между частями: иначе между лапами белая каша.
    big = big.filter(ImageFilter.MaxFilter(2 * EDGE * 2 + 1)).filter(ImageFilter.GaussianBlur(5)).point(lambda v: 255 if v > 118 else 0).filter(ImageFilter.GaussianBlur(1)); edge = big.resize((CELL, CELL), Image.LANCZOS)
    o = Image.new('RGBA', (CELL, CELL), (255, 255, 255, 0)); o.paste((255, 255, 255, 255), mask=edge); o.alpha_composite(box); return o


def pack():
    from PIL import Image
    have = [n for n in names if (ST / f'{n}.png').exists()]; at = {}
    for page in range(0, len(have), 9):
        im = Image.new('RGBA', (1024, 1024), (255, 255, 255, 0))
        for k, n in enumerate(have[page:page + 9]): im.paste(sticker(ST / f'{n}.png'), (k % 3 * CELL, k // 3 * CELL)); at[n] = [page // 9 + 1, k % 3 * CELL, k // 3 * CELL]
        im.save(root / f'out/ui/atlas_{page // 9 + 1}.png')
    (root / 'out/ui/atlas.json').write_text(json.dumps(at)); module(at); print(len(have), 'из', len(names), 'наклеек,', (len(have) + 8) // 9, 'листов')


def module(at):
    """src/client/Stickers.luau: на каком листе и где лежит наклейка. Номера листов из assets/stickers.json, их пишет upload."""
    ids = json.loads((root / 'assets/stickers.json').read_text()) if (root / 'assets/stickers.json').exists() else {}; n = max(v[0] for v in at.values())
    (root / 'src/client/Stickers.luau').write_text('--!strict\n-- Собирает tools/ui/stickers.py: листы наклеек и место каждой.\nlocal S = { CELL = %d }\nS.pages = { %s }\nS.at = {\n%s\n} :: { [string]: { number } }\nreturn S\n' % (CELL, ', '.join('"%s"' % ids.get(str(i + 1), 0) for i in range(n)), '\n'.join('\t["%s"] = { %d, %d, %d },' % (k, *v) for k, v in at.items())))


def upload():
    """Листы в Roblox: bash tools/roblox/common.sh должен найти ключ (RBX_KEY_FILE или прокси)."""
    import subprocess, hashlib
    f = root / 'assets/stickers.json'; ids = json.loads(f.read_text()) if f.exists() else {}
    for p in sorted((root / 'out/ui').glob('atlas_*.png')):
        n = p.stem.split('_')[1]; h = hashlib.md5(p.read_bytes()).hexdigest()
        if ids.get(n + 'h') == h: continue
        r = subprocess.run(['bash', str(root / 'tools/roblox/upload_asset.sh'), str(p), 'Image', 'image/png', f'stickers {n}'], capture_output=True, text=True).stdout.split('\n')[-2]; print(n, r, flush=True); ids[n], ids[n + 'h'] = r.split()[0], h; f.write_text(json.dumps(ids))
        (root / 'out/preview/icons').mkdir(parents=True, exist_ok=True); (root / f'out/preview/icons/{ids[n]}.png').write_bytes(p.read_bytes())
    module(json.loads((root / 'out/ui/atlas.json').read_text()))


def trek(): places(TREK)
def packs(): places([f"{p}.{k}" for p in PACKS[:2] for k in LOOKS])
def dome(): places([f"prism_ceratops.{k}" for k in LOOKS] + ['DomePack'])
def post(): places(POST)
def guest(): places(GUEST)
def ride(): places(RIDE)
def lucky(): places(LUCKY)
def decor(): places(DECOR)
def places(PLACES=PLACES):
    """Лист для одних PLACES: дописывается к уже выложенным, остальные листы не трогает."""
    import subprocess
    from PIL import Image
    f = root / 'assets/stickers.json'; ids = json.loads(f.read_text()); lua = root / 'src/client/Stickers.luau'; t = lua.read_text(); rows = re.findall(r'\["([^"]+)"\] = \{ (\d+), (\d+), (\d+) \}', t); at = {k: [int(x) for x in v] for k, *v in rows if k not in PLACES}
    (root / 'out/preview/icons').mkdir(parents=True, exist_ok=True)
    for i in range(0, len(PLACES), 9):
        n = max(v[0] for v in at.values()) + 1; im = Image.new('RGBA', (1024, 1024), (255, 255, 255, 0))
        for k, name in enumerate(PLACES[i:i + 9]): im.paste(sticker(ST / f'{name}.png'), (k % 3 * CELL, k // 3 * CELL)); at[name] = [n, k % 3 * CELL, k // 3 * CELL]
        p = root / f'out/ui/atlas_{n}.png'; im.save(p); r = subprocess.run(['bash', str(root / 'tools/roblox/upload_asset.sh'), str(p), 'Image', 'image/png', f'stickers {n}'], capture_output=True, text=True).stdout.split('\n')[-2]; ids[str(n)] = r.split()[0]; ids.pop(f'{n}h', 0); print(n, r)
        (root / f'out/preview/icons/{ids[str(n)]}.png').write_bytes(p.read_bytes())
    f.write_text(json.dumps(ids)); module(at)



def sheet():
    from PIL import Image
    have = [n for n in names if (ST / f'{n}.png').exists()]; w = 14; im = Image.new('RGB', (w * 140, -(-len(have) // w) * 140), '#2ec4f0')
    for k, n in enumerate(have): s = sticker(ST / f'{n}.png').resize((136, 136), Image.LANCZOS); im.paste(s, (k % w * 140 + 2, k // w * 140 + 2), s)
    im.save(root / 'out/ui/sheet.jpg', quality=90)


if __name__ == '__main__':
    a = sys.argv[1:]
    if a[0] == 'render': render(*(int(x) for x in (a[1] if len(a) > 1 else '0/1').split('/')), a[2:]) # третье слово и дальше: только эти наклейки
    elif a[0] == 'post' and a[1:] == ['render']: render(0, 1, POST)
    else: globals()[a[0]](*a[1:])
