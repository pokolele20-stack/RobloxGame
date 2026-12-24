"""Музыка ролика: те же инструменты и та же тема, что в заезде (tools/sound/music.py), но разложенные по раскадровке. Счёт в долях от начала ролика."""
import numpy as np
from music import *

def score(beats, at):
    """at: с какой доли начинается план."""
    s = Song(152, int(beats // 4) + 3); hatch, burst, train, match, run, worlds, jump, end = (at[k] for k in ('egg1', 'lion1', 'paws', 'match', 'over2', 'w3', 'jump1', 'title')); slam = end + 2
    # крючок: гул, удары под склейки, подъём к темноте
    for n, g in ((28, .5), (35, .25), (40, .2)): s.put(0, strings(n, hatch * s.q, 700), g, 0, .4)
    s.put(0, drum('taiko'), .8, 0, .5); s.put(1, drum('taiko'), .35, -.3, .5); s.kick(at['over'], 'taiko', .7); s.kick(at['over'] + 1.45, 'taiko', 1.1); s.put(at['over'] + 1.45, drum('crash'), .22, .2, .5); s.kick(at['maw'], 'taiko', .9)
    for k, m in enumerate((40, 46, 52)): s.put(at['maw'], brass(m, 1.7 * s.q), .22, -.4 + .4 * k, .5)
    up = drum('rise')[-int(2.2 * s.q * SR):]; s.put(hatch - 2.2, up, .3, 0, .3)
    # яйцо: тихо, звонкие ноты, удар на каждый стук, дробь к взрыву
    line = [64, 67, 71, 76, 74, 71, 67, 71, 72, 76, 79, 83, 84, 86]
    for k in range(int((burst - hatch) * 2)): s.put(hatch + k / 2, bell(midi(line[k % 14] + 12), .9), .16 + .008 * k, .4 * (-1) ** k, .5); s.put(hatch + k / 2, marimba(line[k % 14], .4), .3, -.2, .3)
    for b, g in ((hatch, .6), (hatch + 1, .8), (hatch + 3.5, .7), (at['egg4'] + .5, 1), (at['egg5'], .9), (at['egg5'] + .5, 1.1)): s.kick(b, 'taiko', g) # сами удары по яйцу: два, лапа, два последних
    for k in range(4): s.put(burst - 1 + k / 4, drum('snare'), .1 + .06 * k, 0, .3)
    s.put(burst - 2, drum('rise')[-int(2 * s.q * SR):], .3, 0, .2)
    # зверь вышел: широкий ход вдвое медленнее
    def chord(b, c, d, g=1):
        N = [num(x) for x in CH[c].split()]
        for k, n in enumerate(N): s.put(b, strings(n + 12, d * s.q), .2 * g, (-.5, .5, -.2, .2)[k], .4); s.put(b, brass(n, d * s.q), .17 * g, (.4, -.4, .2, -.2)[k], .35)
        s.put(b, bass(ROOT[c] + (12 if ROOT[c] < 34 else 0) - 12 + 12, d * s.q), .6 * g, 0, .05)
    s.put(burst, drum('crash'), .35, .2, .4)
    for b, c, d in ((0, 'Em', 2), (2, 'C', 1), (3, 'D', 1.5), (4.5, 'B', 1), (5.5, 'Em', 1.5)): # взрыв, глаза, рёв, вдох дракона, огонь
        chord(burst + b, c, d - .1); s.kick(burst + b, g=.9); s.kick(burst + b, 'taiko', .8); s.put(burst + b + 1 if d > 1 else burst + b + .5, drum('snare'), .4, 0, .4)
    s.line(burst, 'E5:1 B5:1 G5:.5 A5:.5 F#5:1 D5:.5 D#5:1 E5:1.5', brass, .24, 0, .4, -12)
    s.kick(burst + 1.56, 'taiko', 1); s.put(burst + 5.5, drum('crash'), .28, -.2, .4)
    # тренировка: ровный шаг, без баса мелодия коротко, дробь к погоне
    for k in range(int((match - train) * 4)):
        b = train + k / 4; n = [52, 52, 59, 52, 55, 52, 59, 62][k % 8]; s.put(b, strings(n, .3 * s.q, 1500 + 90 * k), .26 if k % 4 == 0 else .17, -.4 if k % 2 else .4, .15); s.put(b, drum('hat'), .06 + .003 * k, .3, .05)
        if k % 4 == 0: s.kick(b, g=.75); s.put(b + .5, drum('bells'), .09, -.4, .2)
        if k % 8 == 4: s.put(b, drum('clap'), .3, 0, .3)
    for k in range(6): s.put(match - 1.5 + k / 4, drum('tom'), .25 + .07 * k, -.5 + .2 * k, .3)
    # погоня: полный состав. Аккорды по тактам от матч-ката
    way = 'Em C D Em C D G B Em C D B'.split()
    for i, c in enumerate(way):
        t = match + i * 4
        if t >= end: break
        N = [num(x) for x in CH[c].split()]; r = ROOT[c] + (12 if ROOT[c] < 34 else 0); third = N[1] if (N[1] - r) % 12 in (3, 4) else next(n for n in N if (n - r) % 12 in (3, 4)); th = third + (12 if third < r + 12 else 0)
        pat = [r + 12, r + 12, r + 19, r + 12, th, r + 12, r + 19, r + 12, r + 12, r + 12, r + 19, r + 12, r + 24, r + 19, r + 12, r + 19]
        ok = lambda b: b < end - .01 and not (at['rush2'] + .6 < b < at['rush2'] + 2.2) # рывок в замедлении: ударные молчат
        for k, n in enumerate(pat):
            if t + k / 4 < end: s.put(t + k / 4, strings(n, .3 * s.q, 2600), .25 if k % 4 == 0 else .16, -.45 if k % 2 else .45, .15, True)
        for k in range(8):
            if ok(t + k / 2): s.put(t + k / 2, bass(r - 12 if r > 40 else r, .45 * s.q), .5 if k % 2 == 0 else .36, 0, .03, True)
        for k in range(4):
            if ok(t + k): s.kick(t + k, g=.75)
            if ok(t + k + .5): s.put(t + k + .5, drum('bells'), .07, -.4, .2)
        for k, g in ((0, .55), (.75, .3), (1.5, .42), (2.5, .5), (3, .3), (3.5, .42)):
            if ok(t + k): s.put(t + k, drum('taiko'), g * .8, -.25 if k % 1 else .25, .25)
        for k in (1, 3):
            if ok(t + k): s.put(t + k, drum('snare'), .42, .05, .25)
        for k in range(16):
            if ok(t + k / 4): s.put(t + k / 4, drum('hat'), .12 if k % 4 == 2 else .055, .3, .05)
        if i:
            for k, n in enumerate(N[1:]):
                for o, d, g in ((0, .5, .12), (2.5, .4, .09)):
                    if ok(t + o): s.put(t + o, brass(n + 12, d * s.q), g, (-.4, 0, .4)[k], .3)
    s.put(match, drum('crash'), .28, .2, .3); s.put(run, drum('crash'), .22, -.2, .3); s.put(at['rush2'] + 2.2, drum('crash'), .25, 0, .3); s.kick(at['rush2'] + 2.2, 'taiko', 1)
    s.put(at['rush2'] - 1.4, drum('rise')[-int(2 * s.q * SR):], .28, 0, .2)
    theme = 'E5:.75 E5:.25 G5:.5 A5:.5 B5:1 A5:.5 G5:.5 E5:.5 G5:.5 C6:1 G5:1 E5:1 F#5:.5 A5:.5 D6:1 A5:1 F#5:1 G5:.5 B5:.5 E6:1.5 D6:.5 B5:1 C6:1 G5:1 E5:1 G5:1 A5:1 F#5:1 D6:1 A5:1'
    s.line(match, theme, strings, .5, -.1, .3); s.line(match + 4, ' '.join(theme.split()[7:]), brass, .24, .15, .35, -12)
    hot = worlds; s.put(hot, drum('crash'), .3, .2, .3)
    s.line(hot, 'E6:.5 D6:.5 B5:1 G5:1 E6:1 D6:.5 C6:.5 A5:1 B5:2 D6:1 F#6:1', strings, .42, .1, .35); s.line(hot, 'E5:.5 D5:.5 B4:1 G4:1 E5:1 D5:.5 C5:.5 A4:1 B4:2 D5:1 F#5:1', brass, .3, -.1, .35)
    s.line(jump, 'E6:1 F#6:1 G6:1 F#6:1 B6:1', strings, .4, .1, .4); s.line(jump, 'E5:1 F#5:1 G5:1 F#5:1 B5:1', brass, .3, -.1, .4)
    for k in range(8): s.put(end - 2 + k / 4, drum('snare'), .12 + .03 * k, 0, .25)
    # прыжок йети: две доли тишины и гула, потом название и последний аккорд
    s.put(end, strings(28, 2.2 * s.q, 600), .7, 0, .4); s.kick(end, 'taiko', 1.1); s.put(end, drum('rise')[-int(2 * s.q * SR):], .42, 0, .3)
    s.kick(slam, 'taiko', 1.2); s.kick(slam, g=1); s.put(slam, drum('crash'), .42, .2, .4); s.put(slam, bass(28, 3), .9, 0, .1)
    for k, m in enumerate((52, 59, 64, 67, 71, 76)): s.put(slam, strings(m, 3.2), .42, -.6 + .24 * k, .45); s.put(slam, brass(m, 1.7), .22, .5 - .2 * k, .4)
    s.line(slam + 1, 'E6:.5 G6:.5 B6:2', lambda n, d: bell(midi(n + 12), 1.4), .16, .3, .6); s.kick(slam + 3, 'taiko', .5)
    return s.master(1.7, .8)
