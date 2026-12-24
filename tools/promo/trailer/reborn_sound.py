"""Звук ролика 09 «He gave it all away». Музыка из каталога Roblox: погоня-комедия (chasecops) обрывается о ворота, крадучись (sleuth), «Epic Journey» (epicj 9043253359): тихая часть, пока отдаёт, громкая со взрыва. Номера в snd.sh."""
import numpy as np
from sound import SR, cut, rng
from amb import wind, song, hush
HIT, FLY, DOWN, LATE = 1.6, 2.06, 3.02, 2.4
def make(m, at, now):
    end = m.n / SR; h1, h2 = now(HIT, 'wall1'), now(FLY, 'wall2'); grab = now(LATE + 1.72, 'wall3'); on, burst, land = now(1.55, 'rich'), now(3.32, 'give3'), now(4.2, 'give3'); mill, h3 = at('mill') + .55, now(HIT, 'next'); sly = now(HIT + 1.7, 'idea'); again = at('again')
    song(m, 'chasecops', 0, 1.02, 1.02 + h1 + .02, 1.0); hush(m, h1 + .02, .45); song(m, 'chasecops', at('wall2') - .02, 3.5, 3.5 + h2 - at('wall2'), 1.0); hush(m, h2, .45)
    song(m, 'sleuth', at('wall3'), .18, .18 + grab - at('wall3'), 1.7); hush(m, grab, .3)
    song(m, 'epicj', on, 14.25, 14.25 + burst - on, 2.4, rise=.05, fall=.1); song(m, 'epicj', burst, 79.79, 79.79 + at('zero') - burst + .5, 1.25, fall=.5)
    song(m, 'chasecops', mill, 27.09, 27.09 + h3 - mill, 1.0); hush(m, h3, .45); song(m, 'sleuth', sly, 2.62, 2.62 + again - sly, 1.7, rise=.02, fall=.05); song(m, 'chasecops', again, 24.41, 24.41 + end - again, .95, fall=.25)
    wind(m, 0, end, .05, 150, 700); wind(m, at('rich'), on + .5, .07, 200, 900, 8); wind(m, at('zero'), at('mill'), .16, 220, 1000, 6)
    step = lambda t, g=1., pitch=1.3, pan=0: m.put(cut('snowst1', dur=.16, pitch=pitch, lo=200, out=.08), t, .5 * g, pan)
    clink = lambda t, g=1., k=1., pan=0: (m.put(cut('donk8b', dur=.12, pitch=3.1 * k, out=.09), t, .32 * g, pan), m.put(cut('glass4', dur=.16, pitch=2.0 * k, out=.12), t, .10 * g, pan))
    def coins(t, n, over, g=1.):
        for i in range(n): clink(t + over * (rng.random() ** .8), g * rng.uniform(.4, 1), rng.uniform(.8, 1.3), rng.uniform(-.5, .5))
    glow = lambda t, g=1., k=1.: m.put(cut('magicb', dur=1.0, pitch=1.4 * k, out=.7), t, .35 * g)
    squeak = lambda t, g=1., k=1., pan=0: m.put(cut('eltrum', dur=.2, pitch=2.9 * k, out=.12), t, .5 * g, pan)
    def crash(t, g=1.): # лев, дракон, сани: три удара подряд
        m.slam(t, 1.0 * g, False); m.put(cut('woodcr', dur=.5, pitch=1.0, out=.3), t, .8 * g); m.stomp(t + .06, 1.3, -.2); m.slam(t + .11, .8 * g, False); m.put(cut('woodth', dur=.3, pitch=.7), t + .12, .9 * g, .2); m.put(cut('beast1', dur=.4, pitch=1.3, out=.2), t + .08, .45, .3); m.put(cut('snowbig', dur=.8, out=.5), t + .05, .7)
        coins(t + .05, 9, .25, .8); coins(t + .5, 20, .8, 1.0)
    # три попытки
    m.paws(0, h1, 1.0); m.whoosh(.25, .9, 1.0, .3); m.put(cut('beast1', dur=.4, pitch=1.1, out=.2), .05, .45); crash(h1); m.put(cut('elgrowl', dur=.6, pitch=1.4, out=.3), h1 + .45, .5)
    m.whoosh(h2 - .2, 1.0, 1.7, -.3); squeak(h2 - .28, .8, 1.2); m.put(cut('snowbig', dur=.5, pitch=1.4, out=.3), h2, .8); m.put(cut('woodth', dur=.4, pitch=.8, out=.25), h2, 1.4); m.put(cut('bubdeep', dur=.2, pitch=1.2, out=.1), h2 + .01, 1.0); m.put(cut('woodcr', dur=.3, pitch=1.4), h2 + .06, .4)
    m.put(cut('sandsl', dur=.6, pitch=1.7, out=.2), h2 + .42, .7); [squeak(h2 + .45 + .13 * i, .35, 1.3 - .12 * i) for i in range(4)]; d = now(DOWN + .4, 'wall2'); m.put(cut('snowbig', dur=.5, pitch=1.2, out=.3), d, .9); [clink(d + .1 + .12 * i, .35, 1.3) for i in range(3)]; coins(at('wall2') + .1, 12, .9, .7)
    for i in range(4): step(now(LATE + .24 * (i + 1), 'wall3') if LATE + .24 * (i + 1) > 2.68 else 99, .6, 1.6)
    m.put(cut('woodcr', dur=.25, pitch=2.0), now(LATE + 1.2, 'wall3'), .18); m.stomp(grab - .3, .6); m.put(cut('bubdeep', dur=.2, pitch=1.6, out=.1), grab, 1.1); squeak(grab + .1, .9, 1.25); m.whoosh(grab + .35, .8, .9); m.put(cut('elgrowl', dur=.8, pitch=.75, out=.4), grab + .3, .8, -.3)
    # гора монет: вздох, монета покатилась, круг загорелся
    m.put(cut('tired2', dur=.8, pitch=1.5, out=.4), now(.35, 'rich'), .6); coins(at('rich') + .02, 5, .3, .5); clink(now(.92, 'rich'), .9, 1.1); clink(now(1.2, 'rich'), 1.0, .95, .2); [clink(now(1.22, 'rich') + .05 * i, .3, 1.5 - .06 * i, .3) for i in range(6)]
    m.put(cut('revsuck', pitch=1.7), on, .5, end=True); glow(on, 1.6, .9); glow(on + .25, 1.0, 1.35); m.put(cut('bells', frm=.2, dur=1.6, pitch=1.1, out=1.0), on, .22)
    # отдаёт: монеты вьются, звери воют, тишина, взрыв
    m.put(cut('tired2', dur=.3, pitch=1.9, out=.15), now(.6, 'give1'), .35); m.whoosh(now(1.2, 'give1'), .8, 1.1)
    for i in range(24):
        t = now(.95 + i * .06, 'give1' if .95 + i * .06 < 2.05 else 'give2'); clink(t, .55, .8 + .03 * i, .4 * (-1) ** i)
    [glow(now(t, 'give1' if t < 2.05 else 'give2'), .8, 1 + .15 * i) for i, t in enumerate((1.1, 1.6, 2.1, 2.5))]
    for i in range(14): t = now(2.08, 'give2') + .055 * i; clink(t, .5, 1.1 + .05 * i, .5 * (-1) ** i)
    m.put(cut('thlion', dur=1.2, pitch=.95, out=.5), now(2.1, 'give2') - .3, .5, .4); m.put(cut('beast2', dur=1.0, pitch=1.0, out=.4), now(2.2, 'give2'), .45, -.4); m.put(cut('revsuck', pitch=1.0), burst, 1.0, end=True)
    m.slam(burst, 1.2, False); m.put(cut('boom2', dur=1.6, pitch=.9, out=1.1), burst, .8); m.put(cut('pyro1', dur=1.2, pitch=1.0, out=.8), burst + .02, .4); glow(burst + .1, 1.5, .8); m.whoosh(burst + .55, .7, .9); m.slam(land, .9, False); m.put(cut('snowbig', dur=.7, out=.4), land, .9)
    # ноль: хлопает по карманам, одна монета, смех
    for i in range(3): m.put(cut('flag', frm=1.05, dur=.12, pitch=1.8, out=.06), now(.45 + i * .16, 'zero'), .5); m.put(cut('woodth', dur=.08, pitch=2.0), now(.45 + i * .16, 'zero'), .25)
    m.put(cut('flag', frm=1.05, dur=.2, pitch=2.3, out=.1), now(.98, 'zero'), .7); squeak(now(1.02, 'zero'), .5, 1.4); clink(now(1.36, 'zero'), 1.1, 1.0); clink(now(1.6, 'zero'), .8, 1.1); clink(now(1.72, 'zero'), .5, 1.2)
    la = at('laugh'); [m.put(cut('dino2', dur=.10, pitch=k * (1 - .02 * (i % 5)), out=.06), la + d + .13 * i, .34, p) for k, d, p in ((2.0, 0, .0), (2.5, .05, .35), (1.65, .09, .6)) for i in range(12)]; m.put(cut('tired2', dur=.8, pitch=1.4, out=.4), now(2.5, 'laugh'), .5, -.4)
    # дорожка: шаги чаще, гул растёт, искры
    t, k = at('mill'), 0
    while t < at('pass') - .03:
        u = t - at('mill'); step(t, .9, 1.4 + .1 * u); m.put(cut('woodth', dur=.08, pitch=1.6), t, .35); t += .175 if u < .65 else .117 if u < 1.35 else .095
    wind(m, at('mill'), at('pass'), .16, 90, 300, 3, .4, .1); wind(m, now(1.4, 'mill'), at('pass'), .22, 400, 2400, 6, .4, .1); [m.put(cut('donk7', dur=.04, pitch=3.0 + .035 * i), at('mill') + .5 + .055 * i, .05) for i in range(58)]; glow(now(1.4, 'mill'), 1.2, 1.1); squeak(now(1.6, 'mill'), .5, .8, .5)
    # ворота распахнулись сами
    m.paws(at('pass'), h3, 1.0); b = at('pass') + .36; m.put(cut('woodcr', dur=.5, pitch=.9, out=.3), b, .8); m.slam(b + .22, .8, False); m.whoosh(b + .5, 1.2, .8); m.put(cut('elgrowl', dur=.5, pitch=1.7, out=.3), b + .3, .5); m.whoosh(at('look') + .1, .8, 1.0); squeak(now(2.78, 'look'), .4, 1.1)
    # новая стена, пауза, улыбка, круг
    crash(h3, 1.0); m.put(cut('tired2', dur=.5, pitch=1.6, out=.3), now(HIT + 1.1, 'idea'), .4); glow(now(3.0, 'idea'), 1.0, .9); m.put(cut('bubdeep', dur=.15, pitch=2.0, out=.08), sly, .7)
    for i in range(5): step(again + .02 + .19 * i, 1.0, 1.3)
    a = now(3.95, 'again'); m.whoosh(a - .25, .6, 1.5); glow(a, 1.5, .9); m.put(cut('snowbig', dur=.4, pitch=1.5, out=.25), a, .6); [clink(now(4.6, 'again') + .06 * i, .5, .8 + .04 * i, .4 * (-1) ** i) for i in range(20)]; m.put(cut('revsuck', pitch=1.2), end - .02, .8, end=True)
