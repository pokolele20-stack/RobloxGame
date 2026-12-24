"""Звук ролика 01 «One more». Музыка из каталога Roblox: «Пицикато-полька» (pizz 1846056720) на цыпочках, «Эльен» (eljen 1848051758) в погоне. Между ними тишина: йети перестал сопеть."""
import numpy as np
from sound import SR, cut, rng
from amb import wind, song, hush
PI2 = 2.6
def make(m, at, now):
    end = m.n / SR; pop = now(1.75, 'pull'); G = 2.6
    # музыка: крадёмся, обрыв на рывке, погоня, снова крадёмся
    song(m, 'pizz', 0, 1.28, 1.28 + pop, G); hush(m, pop, .4); r1 = at('ride1'); stop = now(3.4 + 1.2, 'found'); song(m, 'eljen', r1, 24.79, 24.79 + stop - r1, 1.5, fall=.06); hush(m, stop, .35); e = at('end') + .1; song(m, 'pizz', e, 1.28, 1.28 + end - e, G, rise=.02)
    wind(m, 0, end, .06, 120, 620)
    # сопение: вдох рокочет, выдох шипит. Фаза та же, что у груди и у пара в сцене.
    def snore(shot, t0, t1, phase, g=1., stop=99):
        for n in range(-1, 5):
            a, b = (n - .25 - phase) * PI2, (n + .27 - phase) * PI2
            if t0 - .3 < a < min(t1 - .6, stop): d = min(1.25, t1 - max(a, t0)); s = max(a, t0); m.put(cut('roarlow2', frm=.1, dur=d, pitch=.62, lo=45, hi=520, out=.35), now(s, shot), .8 * g)
            if t0 - .2 < b < min(t1 - .5, stop): s = max(b, t0); wind(m, now(s, shot), now(s, shot) + min(1.0, t1 - s), .5 * g, 260, 1500, 11 + n, .12, .5)
    snore('hook', 0, 2.6, -.1, 1.1); snore('take', .12, 2.1, .1, .8); snore('shift', .35, 3.7, .42, 1.1); snore('load', .05, 2.95, .2, .6); snore('one', .05, 1.15, -.02, 1.2); snore('pull', .2, 1.75, .05, 1.2, 1.5); snore('end', .15, 2.95, .1, 1.1)
    tip = lambda t, g=1., pan=0: m.put(cut('snowst1', dur=.2, pitch=1.55, lo=250, out=.12), t, .42 * g, pan)
    clink = lambda t, g=1., k=1., pan=0: (m.put(cut('egg3', dur=.18, pitch=1.7 * k), t, .4 * g, pan), m.put(cut('glass4', dur=.3, pitch=1.9 * k, lo=1500, out=.2), t, .10 * g, pan))
    pop1 = lambda t, g=1.: m.put(cut('bubdeep', dur=.2, pitch=1.9, out=.1), t, .7 * g)
    for i in range(3): tip(now(.317 * (i + 1), 'hook'), 1, .1)
    for i in range(2): tip(now(1.65 + .35 * (i + 1), 'hook'), 1, .2)
    # первое яйцо
    m.put(cut('woodcr', dur=.5, pitch=1.4), now(.3, 'take'), .22); pop1(now(.64, 'take')); clink(now(.66, 'take')); m.put(cut('magicb', dur=.9, pitch=1.4, out=.6), now(1.08, 'take'), .35); m.put(cut('eltrum', dur=.18, pitch=2.7, out=.1), now(1.12, 'take'), .28)
    # повернулся во сне
    for i in range(2): tip(now(.283 * (i + 1.4), 'shift'), 1, -.1)
    for t in (.95, 1.22, 1.5): m.put(cut('bubdeep', dur=.22, pitch=.95, hi=1400, out=.12), now(t, 'shift'), .9); m.put(cut('snowsm', dur=.12, pitch=.8, hi=1500), now(t + .06, 'shift'), .35)
    m.put(cut('snarl1', dur=.8, pitch=.62, hi=900, out=.4), now(1.05, 'shift'), .45); t = now(1.8, 'shift'); m.stomp(t, 1.4, .3); m.put(cut('snowbig', dur=.9, pitch=.9), t, .6, .3); [m.heart(now(1.95 + .42 * i, 'shift'), .55) for i in range(3)]; m.put(cut('tired2', dur=.6, pitch=1.4, out=.3), now(2.98, 'shift'), .5)
    # гора яиц
    for n in range(1, 4): t = now(.18, f'pile{n}'); pop1(t, 1 + .1 * n); clink(t, 1.2, 1 + .12 * n); m.whoosh(t - .12, .4, 1.7)
    t = now(.2, 'load'); clink(t, 1.4, .9); m.put(cut('woodth', dur=.2, pitch=1.1), t, .4); [m.put(cut('snowst1', dur=.08, pitch=2.2, lo=500), now(x, 'load'), .5) for x in (.65, .95)]
    m.put(cut('magicb', dur=1.6, pitch=1.1, out=1), at('one') + .05, .55); m.put(cut('bells', frm=.2, dur=1.4, pitch=1.3, out=1), at('one') + .1, .16)
    # рывки, хлоп, подбородок упал, тишина
    for t, g in ((.66, .7), (1.22, .9)): m.put(cut('sandsl', dur=.25, pitch=1.3, out=.1), now(t, 'pull'), .5 * g); m.put(cut('woodcr', dur=.3, pitch=1.7), now(t, 'pull'), .25 * g)
    pop1(pop, 1.8); m.put(cut('egg3', dur=.25, pitch=1.2), pop, .6); m.stomp(pop + .16, 1.7); m.put(cut('deep1', dur=.8, pitch=1.2, out=.5), pop + .16, .6); m.put(cut('snowsm', dur=.3), pop + .2, .4)
    a = at('eye'); [m.put(cut('eltrum', dur=.14, pitch=2.8 + .2 * i, out=.08), a + .25 + .4 * i, .22) for i in range(2)]
    for i, t in enumerate((.75, 1.25, 1.6)): m.put(cut('icech1', dur=.25, pitch=.8 + .1 * i, out=.15), now(t, 'eye'), .25 + .12 * i)
    m.put(cut('deep3', dur=1.9, pitch=.85, out=.9), now(1.55, 'eye'), .75); [m.heart(now(1.75 + .38 * i, 'eye'), .7 + .1 * i) for i in range(4)]
    # рёв
    r = at('roar'); m.put(cut('revsuck', pitch=1.2), now(.36, 'roar'), .8, end=True); m.king(now(.38, 'roar'), 1.4, 1.25); m.put(cut('thlion', dur=1.5, pitch=.8, out=.4), now(.38, 'roar'), .9); m.slam(now(.5, 'roar'), 1.2, False); wind(m, now(.4, 'roar'), at('ride1') + .1, .5, 300, 2500, 3, .05, .2); m.put(cut('eltrum', dur=.6, pitch=2.2, out=.2), now(1.18, 'roar'), .55)
    # погоня: полозья, топот, яйца стучат
    r2 = now(3.45, 'ride2'); wind(m, r1, r2, .22, 500, 3500, 5, .03, .05); m.put(cut('sandsl', dur=3.2, pitch=1, out=.2), r1, .35)
    for i, t in enumerate(np.arange(r1 + .05, r2, .26)): m.stomp(t, 1.05, .25 * (-1) ** i)
    for i in range(16): clink(r1 + .1 + i * .19, .8, rng.uniform(.8, 1.3), rng.uniform(-.4, .4))
    m.put(cut('roar4', dur=1.0, pitch=.8, out=.3), r1 + .5, .8); m.put(cut('beast2', dur=1.0, pitch=.85, out=.3), at('ride2') + .1, .8); t = now(3.0, 'ride2'); m.whoosh(t, .8, 1.5); m.put(cut('eltrum', dur=.35, pitch=2.5, out=.15), t + .03, .55)
    # яйцо катится, йети тормозит, смотрит
    f = lambda t: now(t, 'found'); clink(f(3.72), 1.4, .8); m.stomp(f(3.72), .5); clink(f(4.1), .9, .9)
    for i, t in enumerate(np.arange(3.55, 4.6, .2)): m.stomp(f(t), .7 + .7 * (t - 3.5), .15 * (-1) ** i)
    m.put(cut('snowbig', dur=1.1, pitch=.8, out=.6), f(4.4), .9); m.put(cut('sandsl', dur=.7, pitch=.7, out=.4), f(4.35), .6)
    m.put(cut('elgrowl', dur=.8, pitch=1.35, hi=1400, out=.4), f(5.15), .4); m.put(cut('eltrum', dur=.45, pitch=1.25, hi=2200, out=.3), f(5.6), .35)
    for i, k in enumerate((1.0, 1.26, 1.5, 2.0)): m.put(cut('bells', frm=.2, dur=1.8, pitch=k, out=1.4), f(5.35 + .3 * i), .2)
    m.put(cut('snowbig', dur=.9, pitch=.7, hi=1500, out=.5), f(6.1), .45); m.put(cut('roarlow', dur=1.1, pitch=.7, hi=500, out=.5), f(6.6), .5)
    for i in range(4): tip(at('end') - .15 * .0 + (.3125 * (i + 1) - .15), .9, -.3 + .1 * i)
