"""Звук ролика 06 «Another one». Музыка: «Трик-трак» Штрауса из каталога Roblox (tritsch 1848051688), 160,5 удара в минуту.
Тихое начало кончается двумя аккордами на первом зайчике, громкая часть входит с первым быстрым ударом, оборвана на общем плане и возвращается погоней."""
import numpy as np
from sound import SR, cut, raw, faded, rng
from amb import wind
D = 60 / 160.5
def song(m, name, at, a, b, gain=1., rise=.004, fall=.03): m.put(faded(raw(name)[:, int(a * SR):int(b * SR)], rise, fall), at, gain, bus=m.mu)
def tail(m, t, gain=.5): from_sound = t / (60 / 152); m.tail(from_sound, gain)
def make(m, at, now):
    G = 1.5; go = at('hit1'); hit = now(.38, 'hit1'); al = at('all')
    song(m, 'tritsch', 0, 14.18 - hit, 14.18 - hit + go, G * 1.5); song(m, 'tritsch', go, 14.18 - hit + go, 19.02, G); song(m, 'tritsch', hit + 13 * D, 23.80, 24.86, G, fall=.12)
    p = now(14.92, 'end'); u = at('uhoh') + .12; song(m, 'tritsch', u, 24.60 - (p - u), 24.86, G, rise=.05, fall=.12)
    step = lambda t, g=1., pitch=1.3, pan=0: m.put(cut('snowst1', dur=.16, pitch=pitch, lo=200, out=.08), t, .5 * g, pan)
    hop = lambda t, g=1., pan=0, k=1.: (m.put(cut('lunge2', dur=.16, pitch=2.3 * k), t, .22 * g, pan), step(t + .02, .8 * g, 1.7 * k, pan))
    squeak = lambda t, g=1., k=1., pan=0: m.put(cut('eltrum', dur=.2, pitch=2.9 * k, out=.12), t, .5 * g, pan)
    pop = lambda t, g=1.: (m.put(cut('bubdeep', dur=.2, pitch=2.1, out=.1), t, .9 * g), m.put(cut('egg3', dur=.25, pitch=1.4), t, .5 * g))
    def burst(t, g=1., k=0): m.egg(t, .9 * g, k); m.put(cut('egg2', dur=.6, pitch=1.), t, .5 * g, -.2); m.put(cut('glassd', dur=.7, pitch=1.4, lo=1200), t, .2 * g, .3); m.put(cut('magicb', dur=.6, pitch=1.5, out=.4), t + .02, .3 * g); m.whoosh(t + .05, .7 * g, 1.6)
    wind(m, 0, m.n / SR, .05); wind(m, al, at('white'), .06, 120, 600, 7)
    # первое и второе яйцо
    m.whoosh(now(.75, 'hook'), .7, 1.4); m.egg(now(1.0, 'hook'), .75, 0); m.egg(now(1.55, 'hook'), 1.0, 1); burst(now(1.76, 'hook'), 1.1); squeak(now(1.95, 'hook')); step(now(2.45, 'nice'), 1.2); squeak(now(3.2, 'nice'), .8, 1.1); hop(now(3.0, 'nice'))
    m.egg(now(5.65, 'two'), .8, 2); m.egg(now(6.15, 'two'), 1.0, 3); burst(now(6.31, 'two'), 1.1, 1); squeak(now(6.45, 'two'), 1, .92); step(now(6.95, 'two'), 1.2); hop(now(7.45, 'again'), .8, -.2); m.put(cut('tired2', dur=.5, pitch=1.15, out=.25), now(7.35, 'again'), .3); squeak(now(8.2, 'again'), .6, 1.15)
    # быстрая часть: удары на долю
    for n in range(1, 6): t = now(.38, f'hit{n}'); burst(t, .95 + .05 * n, n); squeak(t + .12, .7, .9 + .07 * n, .2 * (-1) ** n)
    for i in range(5): t = at('mill') + .07 + i * 4 / 13; [step(t + .02 * j, .7, 1.5 + .1 * j, .3 * (j - 1)) for j in range(3)]; m.put(cut('woodth', dur=.1, pitch=1.3), t, .15)
    for i in range(6): hop(at('sled') + .1 + i * .06, .6, -.3 + .1 * i, .9 + .05 * i)
    m.put(cut('fire5', frm=.25, dur=1.0, pitch=1.2, out=.2), at('fire'), .35); m.put(cut('tired2', dur=.6, pitch=1.2, out=.25), at('fire', .4), .3)
    # тишина: сорок голов поворачиваются
    m.tail(al / (60 / 152) + .75, .4); [hop(al + .3 + .3 * rng.random() + .02 * i, .28, rng.uniform(-.7, .7), rng.uniform(.9, 1.2)) for i in range(16)]; m.put(cut('wind3', frm=.1, dur=5.2, pitch=1, out=.8), al + .3, .22); squeak(al + 1.35, .5, 1.1, .4)
    for i, t in enumerate((2.12, 2.36)): step(now(t, 'bump'), 1.1, 1.05)
    t = now(2.42, 'bump'); m.put(cut('dino2', dur=.3, pitch=1.9, out=.2), t, .5); m.egg(t, .55, 4); m.put(cut('egg3', frm=.84, dur=.25), t + .28, .5); pop(now(2.98, 'bump'), 1.1); squeak(now(3.08, 'bump'), .9)
    m.put(cut('tired2', dur=1.0, pitch=1.05, out=.4), now(3.62, 'bump'), .75)
    for i in range(6): step(at('leave') + .05 + i * .31, .95, .95, .1 * (-1) ** i)
    # вспышка
    a, b = now(5.2, 'leave'), now(6.1, 'leave'); m.put(cut('deep3', dur=1.3, pitch=1.1, out=.4), a, .55); m.put(cut('revsuck', pitch=1.1), b, .9, end=True); m.slam(b, 1.35, False); m.put(cut('boom2', dur=1.8, pitch=.9, out=1.2), b, .7); m.put(cut('glassd', dur=1.2, pitch=.9), b, .35, .3); m.put(cut('magicb', dur=1.6, pitch=.8, out=1), b + .05, .8)
    [squeak(b + .06 + .05 * i, .3, rng.uniform(.9, 1.3), rng.uniform(-.7, .7)) for i in range(9)]; [step(b + .85 + .03 * i, .4, rng.uniform(1.2, 1.7), rng.uniform(-.7, .7)) for i in range(12)]
    m.put(cut('bells', frm=.2, dur=3.2, pitch=.8, out=1.5), at('white') + .1, .35); m.put(cut('magicb', dur=1.4, pitch=1.2, out=.8), at('white', .3), .6); m.put(cut('deep2', dur=1, pitch=1.2, out=.6), at('white', .3), .5); squeak(at('white', .62), .9, .8)
    m.put(cut('flag', frm=1.05, dur=.7, pitch=.8, out=.4), at('bow') + .05, .35); [step(at('bow') + .05 + .045 * i, .3, 1.1, rng.uniform(-.7, .7)) for i in range(18)]; m.put(cut('deep3', dur=1.2, pitch=1, out=.7), at('bow') + .1, .4)
    # повернулись к нему, погоня
    [hop(at('uhoh') - .05 + .012 * i, .3, rng.uniform(-.7, .7), rng.uniform(.9, 1.2)) for i in range(18)]; m.put(cut('lunge2', dur=.3, pitch=1.3), at('uhoh', .5), .5); m.whoosh(at('chase'), .9, 1.2)
    n = 0
    for t in np.arange(at('chase') + .05, p - .7, .155): step(t, 1.0, 1.05, .15 * (-1) ** n); [hop(t + rng.uniform(0, .15), .3, rng.uniform(-.8, .8), rng.uniform(.85, 1.2)) for _ in range(4)]; n += 1
    t = now(14.9, 'end'); m.egg(t, .7, 1); pop(t + .04, 1.3); squeak(t + .16, 1.0)
