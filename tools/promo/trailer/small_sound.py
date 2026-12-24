"""Звук ролика 02 «Nobody picked him». Музыка из каталога Roblox: шутливое пиццикато (pizz2 1846056921) до толчка, дальше «Triumph of the Underdog» (underdog 9043700845, 130 в минуту): тихая часть под тренировку, громкая входит с рывком зайчика."""
import numpy as np
from sound import SR, cut, rng
from amb import wind, song, hush
D = 60 / 130
SH = 6.1
def make(m, at, now):
    end = m.n / SR; shove = now(1.72, 'hook'); run = lambda t, s: now(t - SH, s); J = run(12.58, 'free'); tired = at('tired')
    song(m, 'pizz2', 0, .04, .04 + shove, 3.0); hush(m, shove, .35)
    song(m, 'underdog', tired - 10.63, 1.13, 11.95, 1.9, fall=.25); song(m, 'underdog', J - .58, 17.86, 17.86 + end - J + .58, 1.25, fall=.3)
    wind(m, 0, end, .05, 150, 700); wind(m, now(4.2, 'gone'), at('see') + .3, .10, 200, 900, 8)
    step = lambda t, g=1., pitch=1.3, pan=0: m.put(cut('snowst1', dur=.16, pitch=pitch, lo=200, out=.08), t, .5 * g, pan)
    hop = lambda t, g=1., pan=0, k=1.: (m.put(cut('lunge2', dur=.16, pitch=2.3 * k), t, .2 * g, pan), step(t + .02, .8 * g, 1.7 * k, pan))
    squeak = lambda t, g=1., k=1., pan=0: m.put(cut('eltrum', dur=.2, pitch=2.9 * k, out=.12), t, .5 * g, pan)
    pad = lambda t, g=1., k=1.: (m.put(cut('woodth', dur=.12, pitch=1.4 * k), t, .3 * g), step(t, .5 * g, 1.5 * k))
    # встал в ряд, писк, мамонт переступает
    hop(now(.2, 'hook')); step(now(.46, 'hook'), 1); squeak(now(.5, 'hook')); squeak(now(.72, 'hook'), .8, 1.12); m.put(cut('elgrowl', dur=.7, pitch=1.0, out=.3), now(.85, 'hook'), .45, .4)
    for t in (1.5, 1.72, 1.95): m.stomp(now(t, 'hook'), 1.2, .4)
    m.put(cut('bubdeep', dur=.2, pitch=1.7, out=.1), shove, 1.1); squeak(shove + .06, 1.1, 1.3); m.whoosh(shove + .15, .9, 1.7); t = now(2.24, 'hook'); m.put(cut('snowbig', dur=.6, pitch=1.3, out=.4), t, .8); m.put(cut('dino2', dur=.25, pitch=1.9, out=.2), t, .5); squeak(t + .05, .7, .8)
    m.put(cut('eltrum', dur=.7, pitch=1.15, out=.3), now(2.35, 'hook'), .35, .3)
    # поехали: рывок, топот, сани, снег
    hop(now(3.12, 'gone')); m.put(cut('bells', frm=.2, dur=1.6, out=.6), now(3.25, 'gone'), .3); m.put(cut('beast1', dur=.6, pitch=.95, out=.3), now(3.3, 'gone'), .4); hop(now(3.55, 'gone'), 1.3); squeak(now(3.6, 'gone'), .9, 1.2); step(now(4.02, 'gone'), 1.3)
    for i, t in enumerate(np.arange(3.45, 4.75, .11)): m.stomp(now(t, 'gone'), .9 - .35 * abs(t - 4.05), -.4 + .3 * (i % 3))
    m.put(cut('sandsl', dur=1.1, pitch=1.2, out=.6), now(4.1, 'gone'), .5); m.whoosh(now(4.5, 'gone'), 1.0, .8); m.put(cut('snowbig', dur=1.0, pitch=.9, out=.6), now(4.68, 'gone'), .8); m.put(cut('snowsm', dur=.2), now(4.74, 'gone'), .5)
    squeak(now(5.15, 'gone'), .45, .78); m.put(cut('snowsm', dur=.25, pitch=.9), now(6.0, 'gone'), .5); m.put(cut('tired2', dur=.7, pitch=1.7, out=.4), now(5.35, 'gone'), .3)
    # дорожка гудит сама, лапы стучат по ленте
    hop(now(.02, 'see'), .5); step(now(.3, 'see'), .6); squeak(now(.72, 'see'), .8, 1.1); hop(now(1.1, 'see'), 1)
    hum = lambda a, b, k, g: (wind(m, a, b, .20 * g, 70 * k, 190 * k, 3, .1, .15), [m.put(cut('woodth', dur=.05, pitch=2.2), t, .07 * g) for t in np.arange(a, b, .17 / k)])
    hum(at('see'), at('d1'), 1, .6); hum(at('d1'), at('d7'), 1.1, 1); hum(at('d7'), at('d30'), 1.5, 1); hum(at('d30'), tired, 2.2, 1.1)
    for i in range(5): pad(now(.2 * i + .05, 'd1'), .8, 1.2)
    m.put(cut('dino2', dur=.2, pitch=2.1, out=.15), now(1.02, 'd1'), .5); squeak(now(1.04, 'd1'), 1, .85); m.put(cut('sandsl', dur=.8, pitch=1.6, out=.3), now(1.1, 'd1'), .3); squeak(now(1.9, 'd1'), .8, 1.25); m.whoosh(now(2.05, 'd1'), .6, 1.8); t = now(2.38, 'd1'); m.put(cut('snowbig', dur=.5, pitch=1.4, out=.3), t, .7); m.put(cut('dino2', dur=.25, pitch=1.7, out=.2), t, .6); m.put(cut('bells', frm=.2, dur=.6, pitch=1.9, out=.4), t + .08, .2)
    for i in range(5): pad(now(.19 * i + .05, 'd7'), .9, 1.15)
    squeak(now(.95, 'd7'), .8, 1.2); m.whoosh(now(1.25, 'd7'), .8, 1.7); pad(now(1.48, 'd7'), 1.2); pad(now(1.75, 'd7'), 1.4, .9); squeak(now(1.8, 'd7'), .9, 1.0)
    for i in range(5): pad(now(1.96 + .2 * i, 'd7'), 1, 1.1) if now(1.96 + .2 * i, 'd7') < at('d30') else None
    for i in range(14): t = now(.2 * i + .19, 'd30'); (pad(t, 1.5, .85), m.put(cut('dino2', dur=.16, pitch=1.8, out=.1), t, .3), m.put(cut('icech1', dur=.12, pitch=1.6), t, .09)) if t < tired - .05 else None
    # беда: йети рядом, звери задыхаются, сердце
    ears = at('paw'); m.king(tired + .05, 1.5, .8); m.put(cut('thlion', dur=1.2, pitch=.75, out=.4), run(8.25, 'fear'), .55); m.put(cut('beast2', dur=1.1, pitch=.8, out=.5), run(8.7, 'fear'), .5)
    for i, t in enumerate(np.arange(tired, J, .23)): m.stomp(t, .95 if t < ears else .6, .3 * (-1) ** i)
    for i, t in enumerate(np.arange(tired + .3, ears + .4, .42)): m.put(cut('tired2', dur=.36, pitch=1.0 + .15 * (i % 3), out=.12), t, .5, -.4 + .4 * (i % 3))
    [m.put(cut('deep1', dur=.5, pitch=1.1, out=.35), t, .55) for t in np.arange(tired, ears, 2 * D)]; [m.heart(t, .7) for t in np.arange(ears, J - .8, 2 * D)]; m.paws(tired, end if False else at('strain'), .8)
    # лапа над санями, прыжок со лба мамонта в петлю, упёрся
    m.put(cut('elgrowl', dur=1.1, pitch=.7, out=.4), at('paw') + .05, .7)
    for t in (9.45, 9.7, 9.95, 10.2): hop(run(t, 'paw'), .9, .4, .8)
    m.whoosh(run(10.3, 'paw'), .8, 1.5); squeak(run(10.25, 'paw'), 1, 1.0, .3); t = run(10.95, 'first'); m.put(cut('bubdeep', dur=.2, pitch=1.5, out=.1), t, 1.0, .3); m.put(cut('eltrum', dur=.4, pitch=1.5, out=.2), t + .04, .35, .4); m.whoosh(t + .1, .9, 1.7)
    t = run(11.42, 'first'); step(t, 1.4, 1.1); m.put(cut('flag', frm=1.05, dur=.18, pitch=1.3, out=.1), t + .05, 1.4); m.put(cut('woodcr', dur=.22, pitch=1.9), t + .07, .7); m.put(cut('dino2', dur=.16, pitch=1.9, out=.1), t + .05, .5); squeak(t + .22, .8, .95)
    for i in range(6): step(run(11.9, 'strain') + .11 * i, 1.1, 1.5 + .06 * i); m.put(cut('woodcr', dur=.12, pitch=1.5 + .12 * i), run(11.92, 'strain') + .11 * i, .22)
    m.put(cut('sandsl', dur=.8, pitch=1.5, out=.2), at('strain'), .5); squeak(run(12.2, 'strain'), .9, .8)
    # рывок
    m.put(cut('revsuck', pitch=1.5), J, .7, end=True); m.slam(J, 1.0, False); hit = run(13.02, 'free'); m.slam(hit, 1.4, False); m.put(cut('snowbig', dur=1.2, pitch=.8, out=.8), hit, 1.1); m.put(cut('boom2', dur=1.2, pitch=1.1, out=.8), J, .5); m.whoosh(J + .1, 1.1, 1.0); squeak(J + .05, 1, .8)
    for i, (n, k, t) in enumerate((('eltrum', 1.0, .22), ('beast1', 1.35, .42), ('eltrum', 1.25, 1.45), ('beast1', 1.5, 1.8))): m.put(cut(n, dur=.55, pitch=k, out=.25), J + t, .38, -.4 + .4 * (i % 3))
    for i in range(9): hop(J + .27 + .31 * i, .9 if i < 4 else .5, 0, .8)
    wind(m, J, at('end'), .25, 400, 2600, 6, .2, .2); m.king(J + .5, .9, .6)
    # расступились
    for t in (.3, .6, .9, 1.2): hop(now(t, 'end'), 1, 0, .8)
    for i, t in enumerate((.6, .8, .95, 1.1, 1.25, 1.35)): m.stomp(now(t, 'end'), .9, .4 * (-1) ** i)
    m.put(cut('elgrowl', dur=.8, pitch=1.3, out=.4), now(1.5, 'end'), .35, .3); squeak(now(2.45, 'end'), .9, .85, .1); squeak(now(2.75, 'end'), .7, 1.3, -.5); hop(now(3.0, 'end'), 1, .2, .8); step(now(3.3, 'end'), 1.1)
    for t in (3.45, 3.8): hop(now(t, 'end'), .8, -.2)
    step(now(4.15, 'end'), .9); hop(now(4.4, 'end'), .8); squeak(now(4.5, 'end'), .9, 1.15); squeak(now(4.72, 'end'), .8, 1.3)
