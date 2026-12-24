"""Звук ролика 05 «Don't lose him». Музыка из каталога Roblox: погоня «Forest Chase» (fchase 1845205138), её обрывает потеря оленя; дальше «Dream Of A Lifetime» (dreamlt 137345906601673, 136 в минуту): тихое вступление, разбег рядом с оленем, тишина под лапой и развязка с прыжка."""
import numpy as np
from sound import SR, cut, rng
from amb import wind, song, hush
def make(m, at, now):
    end = m.n / SR; tree = now(6.52, 'tree'); roar = now(3.15, 'wolf'); lost, alone, side, strike = at('lost'), at('alone'), at('side'), at('strike'); land = now(2.8, 'between')
    song(m, 'fchase', 0, 1.80, 1.80 + lost + .9, 1.0, fall=.9); hush(m, lost + .75, .3)
    song(m, 'dreamlt', alone + .5, .40, .40 + side - alone - .5, 2.6, rise=.05, fall=.2); song(m, 'dreamlt', side, 30.87, 30.87 + strike - side, 2.2, fall=.08); hush(m, strike, .4)
    song(m, 'dreamlt', land, 97.82, 105.6, 1.0, rise=.01, fall=.6); song(m, 'dreamlt', now(3.6, 'end'), 108.35, 108.35 + end - now(3.6, 'end'), 2.6, rise=.05, fall=.25)
    wind(m, 0, at('out') + .5, .11, 140, 700, 5); wind(m, 0, end, .04, 300, 1600, 8)
    hoof = lambda t, g=1., k=1., pan=0: m.put(cut(['donk7', 'donk8b'][int(rng.integers(2))], frm=float(rng.choice([1.2, 1.4])) if rng.random() < .5 else .9, dur=.13, pitch=rng.uniform(.75, .95) * k, out=.08), t, .22 * g, pan)
    def gallop(a, b, g=1., k=1., pan=0., every=.46):
        for t in np.arange(a, b, every): [hoof(t + d, g * q, k, pan) for d, q in ((0, 1), (.09, .7), (.2, .8))]
    glow = lambda t, g=1., k=1.: m.put(cut('magicb', dur=1.0, pitch=1.4 * k, out=.7), t, .35 * g)
    bird = lambda t, g=1., pan=0: m.put(cut('eltrum', dur=.18, pitch=3.4, out=.12), t, .12 * g, pan)
    # погоня: копыта оленя и козла, свет, полозья
    glow(.0, 1.3); gallop(0, lost + .7, 1.2, .9, .2); gallop(.1, lost, .8, 1.25, -.3, .38); m.paws(0, lost + .8, .5); m.whoosh(1.1, .9, 1.0, .3)
    [m.whoosh(t, .5, .9, p) for t, p in ((at('chase') + .5, -.4), (at('chase') + 1.4, .4), (at('tree') + .4, -.4))]; [glow(t, .5, 1 + .12 * i) for i, t in enumerate((at('chase') + .2, at('chase') + .9, at('tree') + .1))]
    # дерево
    m.put(cut('woodcr', dur=1.0, pitch=.8, out=.4), tree - .95, .9); m.whoosh(tree - .25, 1.0, .6); m.slam(tree, 1.1, False); m.put(cut('snowbd2', frm=1.05, dur=.9, out=.6), tree + .03, .6); m.put(cut('flag', frm=1.05, dur=.9, pitch=.7, out=.6), tree + .1, .5); m.put(cut('sandsl', dur=.7, pitch=1.2, out=.4), tree - .1, .6)
    # хранитель
    m.put(cut('elgrowl', dur=1.0, pitch=.7, hi=900, out=.4), roar - 1.0, .6); m.put(cut('wolf1', dur=1.3, pitch=.6, out=.5), roar, 1.0); m.put(cut('roar4', dur=1.0, pitch=.8, out=.4), roar + .02, .7); [m.stomp(roar - .5 + .25 * i, .7 + .1 * i) for i in range(6)]
    m.whoosh(lost + .15, .8, 1.3, .5); [glow(lost + .1, .8, .7)]
    # один: ветер, вздох, потом свет
    m.put(cut('tired2', dur=.9, pitch=1.2, out=.5), now(.75, 'alone'), .5); bird(now(1.1, 'alone'), 1, -.5); g = now(1.55, 'alone'); glow(g, 1.1, .8); m.put(cut('bells', frm=.2, dur=1.6, pitch=.8, out=1.0), g, .15)
    [hoof(now(t, 'look'), .9, .8) for t in (2.5, 2.75, 3.95, 4.15, 4.35, 4.5)]; m.put(cut('tired2', dur=.35, pitch=1.7, out=.2), now(3.1, 'look'), .4, .2); glow(now(3.0, 'look'), .6, 1.2)
    # рядом
    gallop(side, strike, 1.2, .9, .3); gallop(side + .1, strike, .7, 1.25, -.3, .38); m.paws(side, strike, .45); glow(side + .9, 1.0); glow(now(5.7, 'stay'), 1.0, 1.2)
    for i, t in enumerate(np.arange(at('paw'), strike, .42)): m.stomp(t, .45 + .09 * i, -.3)
    m.put(cut('elgrowl', dur=1.1, pitch=.7, hi=900, out=.4), at('paw') + .3, .8); m.heart(at('paw') + .5, .7); m.heart(at('paw') + 1.3, .8); m.heart(at('stay') + .3, .9); m.heart(at('stay') + 1.1, 1.0); m.put(cut('wolf1', dur=1.0, pitch=.6, out=.4), now(5.6, 'stay'), .6)
    # лапа: тишина и одно дыхание
    m.put(cut('beast2', dur=1.1, pitch=.6, out=.4), strike + .02, .6); m.heart(strike + .35, 1.1); m.heart(strike + .95, 1.2); m.put(cut('tired2', dur=.5, pitch=1.5, out=.2), strike + .6, .35)
    m.whoosh(land - .3, 1.2, .8); gallop(land - .55, land - .1, 1.6, .8); m.slam(land, 1.2, False); m.put(cut('glassd', dur=1.4, pitch=1.0, lo=900, out=.9), land + .3, .35); glow(land + .3, 1.8, .8); m.put(cut('boom2', dur=1.4, pitch=1.1, out=1.0), land + .02, .5); m.put(cut('snarl8', dur=.6, pitch=.8, out=.3), land + .2, .6, .3); hoof(now(4.35, 'between'), 2.2, .7); m.stomp(now(4.35, 'between'), 1.0)
    m.put(cut('tired2', dur=.4, pitch=1.6, out=.25), now(6.4, 'turn'), .5, .2); glow(now(6.2, 'turn'), .8, 1.1); m.put(cut('elgrowl', dur=.8, pitch=.9, hi=900, out=.5), now(5.8, 'turn'), .25, .5)
    gallop(at('out'), at('end'), 1.4, .9); m.paws(at('out'), at('end'), .8); m.whoosh(at('out') + .1, 1.2, 1.0); m.whoosh(at('out') + 1.3, .8, 1.2, .4)
    # рассвет
    for i, t in enumerate((1.5, 1.9, 2.3)): step = now(t, 'end'); m.put(cut('snowst1', dur=.2, pitch=.9, lo=200, out=.08), step, .5, .3)
    m.put(cut('fire5', frm=.25, dur=1.2, pitch=.7, out=.8), at('end'), .12, -.5); bird(at('end') + .5, 1.2, -.5); bird(at('end') + .7, 1.0, -.5); bird(at('end') + 2.0, 1, .6); m.put(cut('tired2', dur=.6, pitch=1.4, out=.4), now(3.85, 'end'), .45, .2); m.put(cut('eltrum', dur=.2, pitch=3.0, out=.12), now(4.5, 'end'), .3, -.3); glow(now(4.0, 'end'), .7, 1.1)
