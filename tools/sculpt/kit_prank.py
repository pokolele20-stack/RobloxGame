"""Приколы между игроками: снеговик, в которого закатали игрока (голова у него своя, торчит сверху), снежок и ноги из сугроба там, где кого-то поймал йети.
Снеговик ростом под персонажа: нос и ведро это отдельные узлы, код ставит их на настоящую голову. Ноги брыкаются от бедра и колена, шапка лежит рядом и слетает, когда хозяина откопали."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from props import *

K = Kit('prank', {'Snow': '#F6FAFF', 'SnowB': '#C2DCF8', 'Coal': '#2B2E48', 'Bark': '#7A4B36', 'Red': '#EE3B4C', 'Red2': '#AE2145', 'Gold': '#FFC23A', 'Carrot': '#FF7F2E', 'Tin': '#8FA3C8', 'Tin2': '#5C6C98',
    'Jean': '#3F7DE6', 'Jean2': '#294894', 'Boot': '#8A4B2C', 'Sole': '#4A2A22', 'Fur': '#FFF0D2', 'Wood': '#D08C4A', 'Wood2': '#9A5C32'})

def ball(m, at, r, s, n=11, squash=1): m.lathe([(r * math.cos(a), r * squash * math.sin(a)) for a in (-1.2, -.7, -.2, .3, .8, 1.2)] + [(0, r * squash)], ['SnowB', 'Snow'], at, (0, 0, 17 * s), n, group='round', wob=.03, seed=s + 5)

@K.prop
def snowball(m):
    m.stone((0, 0, .5), (.55, .55, .52), 'Snow', 3, 26, flat=-9, group='round')

def snowman(m):
    ball(m, (0, 0, 1.45), 2.05, 1, 12, .84); ball(m, (0, 0, 3.15), 1.42, 2, 10, .86)
    m.puff((0, 0, -.1), (2.7, 2.6, .8), ['SnowB', 'Snow'], 10, border=(1,), low=.12, wob=.08)
    m.pipe(lambda s: A(1.0 * math.cos(6.283 * s), 1.0 * math.sin(6.283 * s), 4.12 - .1 * math.sin(6.283 * s)), lambda s: .33, ['Red'], 'Body', 'scarf', n=10, sides=5, tip=False)
    for i in range(3): m.box((.52 + .06 * i, (-1.16, -1.4, -1.45)[i], 3.86 - .5 * i), (.66, .26, .56), ('Red', 'Fur', 'Red')[i], ((-34, -14, 8)[i], 0, 14), .05)
    for z, y in ((3.45, -1.38), (2.85, -1.42), (1.9, -2.02), (1.1, -2.05)): m.stone((-.25, y, z), (.2, .16, .2), 'Coal', 3, 8, flat=-9)
    for s, n in ((1, 'ArmL'), (-1, 'ArmR')):
        n0 = len(m.t); a, b = A(s * 1.15, 0, 3.4), A(s * 2.75, -.25, 4.35); d = unit(b - a)
        m.pipe([a, (a + b) / 2 + A(0, 0, -.14), b], lambda t: .14, ['Bark'], 'Body', 'hard', n=3, sides=5); m.cyl((a + b) / 2, (a + b) / 2 + A(s * .1, -.1, .5), .08, .05, 'Bark', 4)
        m.cyl(b - d * .1, b + d * .2, .3, .33, 'Fur', 7); m.stone(b + d * .55, (.4, .3, .44), 'Red', 4, 16, flat=-9, group='round'); m.stone(b + d * .42 + A(0, -.32, .12), (.17, .24, .17), 'Red2', 6, 10, flat=-9); m.on(n0, n)
    n0 = len(m.t); m.lathe([(.2, 0), (.15, .45), (.0, 1.05)], ['Carrot'], (0, 0, 0), (90, 0, 0), 6); m.on(n0, 'Nose')
    n0 = len(m.t); m.lathe([(.98, 0), (1.04, .1), (.98, .2), (.8, 1.2), (.86, 1.28), (.78, 1.36)], ['Tin2', 'Tin2', 'Tin', 'Tin2', 'Tin2'], (0, 0, 5.1), (0, 0, 0), 10); m.cyl((0, 0, 6.38), (0, 0, 6.42), .8, .78, 'Tin', 10); m.puff((.1, 0, 6.35), (.7, .66, .42), ['Snow'], 8, low=.0, wob=.08); m.on(n0, 'Cap')
K.prop(snowman, {'ArmL': (1.15, 0, 3.4), 'ArmR': (-1.15, 0, 3.4), 'Nose': (0, 0, 0), 'Cap': (0, 0, 5.1)})

HIP, KNEE = (.95, 0, 1.5), (1.15, -.1, 4.5)
def snow_legs(m):
    for s, n in ((1, 'L'), (-1, 'R')):
        m.bones['Shin' + n] = ('Leg' + n, A(KNEE[0] * s, *KNEE[1:]), A(KNEE[0] * s, *KNEE[1:]) + A(0, 0, 1)); h, k = A(HIP[0] * s, *HIP[1:]), A(KNEE[0] * s, *KNEE[1:]); f = k + A(.1 * s, .15, 2.6)
        n0 = len(m.t); m.cyl(h - A(0, 0, .8), k + A(0, 0, .15), 1.0, .82, 'Jean', 9, bevel=.12, group='round'); m.ball(k, .84, 'Jean'); m.on(n0, 'Leg' + n)
        n0 = len(m.t); m.cyl(k, f, .8, .74, 'Jean', 9, group='round'); m.cyl(f - A(0, 0, .35), f + A(0, 0, .12), .9, .9, 'Jean2', 9, bevel=.08, group='round')
        m.cyl(f, f + A(0, 0, 1.1), .78, .84, 'Boot', 9, group='round'); m.cyl(f + A(0, 0, .08), f + A(0, 0, .5), .98, .98, 'Fur', 9, bevel=.12, group='round')      # ботинок подошвой вверх, носок вперёд
        m.box(f + A(0, -.55, 1.45), (1.6, 2.7, .95), 'Boot', (0, 0, 0), .28); m.box(f + A(0, -.55, 2.05), (1.75, 2.9, .34), 'Sole', (0, 0, 0), .12)
        for y in (-1.45, -.75, -.05, .45): m.box(f + A(0, y, 2.26), (1.3, .26, .16), 'Sole', bevel=0)
        m.puff(f + A(.25 * s, -.9, 2.2), (.55, .6, .34), ['Snow'], 7, low=0, wob=.1); m.on(n0, 'Shin' + n)
    m.puff((0, 0, -.4), (4.6, 3.9, 2.5), ['SnowB', 'Snow'], 12, border=(1,), low=.16, n=4, wob=.07, seed=3)
    for x, y, r in ((3.5, -2.2, 1.0), (-3.7, -1.7, .85), (-2.6, 2.7, .9), (2.6, 2.9, .7)): m.ball((x, y, r * .5), (r, r, r * .85), 'Snow')
    n0 = len(m.t); m.lathe([(1.0, 0), (1.12, .3), (1.0, .62)], ['Fur'], sides=9, group='round'); m.lathe([(.95, .5), (.98, 1.0), (.7, 1.6), (.0, 1.95)], ['Red', 'Red', 'Red2'], sides=9, group='round'); m.ball((0, 0, 2.05), .42, 'Fur'); m.turn(n0, (0, 24, 0), (-3.1, -2.7, .55)); m.on(n0, 'Hat')
    for t in m.t: t[1] = np.stack([t[1][:, 0], t[1][:, 1], np.maximum(t[1][:, 2], 0)], 1)
K.prop(snow_legs, {'LegL': HIP, 'LegR': (-HIP[0], *HIP[1:]), 'ShinL': KNEE, 'ShinR': (-KNEE[0], *KNEE[1:]), 'Hat': (-3.1, -2.7, .55)})

@K.prop
def legs_sign(m):
    m.box((0, .35, 3.6), (.75, .6, 7.2), 'Wood2', (0, 2, 0), .1); m.box((0, 0, 6.6), (9.6, .55, 3.5), 'Wood', (0, -3, 0), .14)
    for z in (5.55, 7.65): m.box((0, -.02, z), (9.7, .58, .12), 'Wood2', (0, -3, 0), 0)
    for x in (-4.1, 4.1): m.cyl((x, -.36, 6.6 + x * .052), (x, -.26, 6.6 + x * .052), .24, .24, 'Tin', 6)
    m.puff((-1.4, 0, 8.25), (3.0, .62, .62), ['SnowB', 'Snow'], 9, border=(1,), low=.0, wob=.08); m.puff((2.9, 0, 8.48), (1.5, .5, .45), ['Snow'], 8, low=.0, wob=.1); m.puff((0, .2, -.2), (1.8, 1.6, 1.1), ['SnowB', 'Snow'], 9, border=(1,), low=.18, wob=.07)
@K.prop
def snow_hero(m):
    """Тот же снеговик со своей головой: наклейка на кнопку."""
    snowman(m)
    for q in m.t: q[2] = [{'Body': 1.0}] * 3
    m.t = [q for q in m.t if q[0] not in ('Tin', 'Tin2', 'Carrot') and not (q[0] == 'Snow' and q[1][:, 2].min() > 5.5)]
    ball(m, (0, 0, 5.15), 1.2, 3, 10); n0 = len(m.t)
    m.lathe([(1.02, 0), (1.08, .1), (1.0, .2), (.82, 1.2), (.9, 1.28), (.8, 1.36)], ['Tin2', 'Tin2', 'Tin', 'Tin2', 'Tin2'], (0, 0, 0), sides=10); m.cyl((0, 0, 1.3), (0, 0, 1.34), .82, .8, 'Tin', 10); m.puff((.1, 0, 1.28), (.72, .68, .42), ['Snow'], 8, low=.0, wob=.08); m.turn(n0, (-6, 12, 0), (.15, .1, 5.95))
    n0 = len(m.t); m.lathe([(.24, 0), (.17, .6), (.0, 1.35)], ['Carrot'], sides=6); m.turn(n0, (90, 0, 0), (0, -1.05, 5.1))
    for x in (.42, -.42): m.stone((x, -1.02, 5.5), (.2, .16, .23), 'Coal', 3, 8, flat=-9)
    for x, z in ((.55, 4.78), (.28, 4.62), (0, 4.57), (-.28, 4.62), (-.55, 4.78)): m.stone((x, -1.08 + abs(x) * .16, z), (.11, .1, .11), 'Coal', 3, 8, flat=-9)

@K.prop
def snow_mitt(m):
    """Варежка со снежком: наклейка на кнопку броска."""
    m.cyl((0, 0, 0), (0, 0, 1.0), 1.25, 1.35, 'Fur', 10, bevel=.2, group='round'); m.stone((0, .35, 2.5), (1.65, .85, 1.9), 'Red', 4, 30, flat=-9, group='round'); m.stone((1.55, .0, 2.0), (.62, .62, 1.15), 'Red2', 6, 16, (0, 38, 0), flat=-9, group='round')
    m.stone((-.1, -1.0, 3.0), (1.12, 1.1, 1.1), 'Snow', 3, 34, flat=-9, group='round')
    for x, z in ((-1.0, 3.75), (-.3, 4.2), (.5, 4.1)): m.stone((x, -.6, z), (.44, .95, .44), 'Red', 5, 14, (18, 0, 0), flat=-9, group='round')
    for x, y, z, r in ((-2.1, -.6, 4.6, .3), (1.9, -.6, 4.6, .24), (-2.3, -.6, 2.9, .2)): m.ball((x, y, z), r, 'SnowB')
K.done()
