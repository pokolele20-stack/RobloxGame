"""Звук вертикальных роликов: те же записи и приёмы, что в sound.py. make собирает два файла: с музыкой и только с ударами."""
import importlib, os, subprocess
import numpy as np
import sound
from sound import BEAT, Mix, cut, finish

def tt1(m, at):
    """at(план, доля) секунда ролика. Музыка входит со вторым яйцом, глохнет перед ответом и возвращается ударом зверя."""
    B = lambda id, u=0: at(id, u) / BEAT
    m.music(B('em1'), 72, B('hush') - B('em1')); m.tail(B('hush'), .6); m.music(B('slam'), 224, B('dive', .6) - B('slam'), .4)
    for id in ('v1', 'v2', 'v3'): m.dull(at(id), at(id, 1) - .03, 420, .05) # у чужого яйца музыка за стеной
    # крючок: шорох глаза, удар, лапа
    m.put(cut('ice2', frm=1.38, dur=.7, pitch=.7), 0, .5, .2); m.put(cut('elgrowl', dur=.6, pitch=.62, hi=900, out=.3), .02, 1); m.heart(.06, .5); m.whoosh(at('eye', .5), .6, 1.3)
    t = at('paw'); m.egg(t, .8, 0); t = at('paw', .42); m.egg(t, 1.1, 3); m.put(cut('icebr', frm=.5, dur=.6, pitch=1.1), t, .4, .3); m.put(cut('snarl1', dur=.5, pitch=.72, out=.2), t, .9); m.put(cut('revsuck', pitch=2.2), at('em1', .1), .6, end=True)
    # вскрылись: у каждого свой голос
    def burst(id, g, k): t = at(id, .13); m.egg(t, .8 * g, k); m.slam(t, .55 * g, False); m.put(cut('egg2', dur=.6, pitch=.8), t, .4 * g, -.3); m.put(cut('icebr', frm=.5, dur=.8, pitch=1.1, out=.4), t, .25 * g, .3); m.whoosh(t + .05, .5 * g, 1.1)
    burst('em1', .8, 1); m.put(cut('fire5', frm=.25, dur=.7, pitch=1.3, out=.3), at('em1', .3), .45); m.put(cut('eltrum', dur=.3, pitch=2.1, out=.15), at('em2', .12), .5); m.put(cut('lunge2', dur=.25, pitch=1.7), at('em2', .6), .35)
    burst('st1', .9, 2); m.put(cut('flag', frm=1.05, dur=.5, pitch=1), at('st1', .4), .4)
    for u in (.3, .42, .54, .66): m.put(cut('woodth', dur=.12, pitch=1.5), at('st2', u), .5)
    m.put(cut('elgrowl', dur=.5, pitch=1.3, out=.2), at('st2', .3), .5)
    burst('cr1', 1.05, 3); m.put(cut('snarl8', dur=.4, pitch=.8), at('cr2'), .55); m.put(cut('roar4', dur=.75, pitch=.85, out=.3), at('cr3', .3), 1); m.stomp(at('cr3', .55), 1.1); m.put(cut('sandimp', dur=.6, pitch=.8), at('cr3', .55), .5)
    burst('kr1', 1.2, 4)
    for u in (.35, .6, .85): m.stomp(at('kr1', u), .7 + .3 * u, .3 * (-1) ** int(u * 10)); m.put(cut('bubdeep', dur=.4, pitch=1), at('kr1', u), .35)
    m.put(cut('beast2', dur=.7, pitch=.62, hi=1800, out=.3), at('kr2', .1), .7); m.whoosh(at('kr3', .25), 1, .7); m.slam(at('kr3', .66), 1.35); m.put(cut('elroar', dur=.8, pitch=.7, out=.3), at('kr3', .68), .8)
    # наше яйцо между ними, каждый раз сильнее
    for id, u, g in (('v1', .2, .85), ('v2', .15, 1), ('v3', .12, 1.15)): t = at(id, u); m.egg(t, g, 'v1v2v3'.index(id)); m.put(cut('magicb', dur=.5, pitch=1.1, out=.3), t, .3 * g); m.put(cut('snarl1', dur=.4, pitch=.7), t + .06, .5 * g)
    # тишина, сердце, взрыв в темноте
    a, b = at('hush'), at('dark'); m.heart(a + .1, .7); m.heart(a + .48, .95); m.put(cut('revsuck', pitch=1.3), b, .8, end=True); m.slam(b, 1.4); m.put(cut('boom1', dur=1.6, pitch=.8, out=1.1), b, .6); m.put(cut('glassd', dur=1, pitch=.8), b + .02, .3, .3)
    m.put(cut('deep3', dur=1.4, pitch=1, out=.8), at('wake'), .5); m.put(cut('tired2', dur=.9, pitch=.55, hi=900, out=.3), at('wake', .1), .8); m.put(cut('beast1', dur=.8, pitch=.55, out=.3), at('wake', .45), .8)
    m.stomp(at('rise', .2), 1.1, -.2); m.stomp(at('rise', .65), 1.3, .2); m.stomp(at('rear', .15), .9, -.2); m.whoosh(at('rear', .5), .9, .6); m.king(at('rear', .3), 1, .6, .7); m.put(cut('revsuck', pitch=1.8), at('slam'), .6, end=True)
    t = at('slam', .02); m.slam(t, 1.7); m.put(cut('boom2', dur=1.6, pitch=.8, out=1), t, .7); m.king(t + .03, 1.6, 1.35, .66); m.put(cut('thlion', dur=1.3, pitch=.72, out=.5), t + .05, .5)
    m.whoosh(at('ride1'), 1.1, .9); m.slam(at('ride1', .25), .6, False); m.paws(at('ride1'), at('dive', 1), 1.6); m.king(at('ride1', .45), .9, .8, .8); m.put(cut('beast1', dur=.7, pitch=.55, out=.3), at('ride2', .2), .8); m.whoosh(at('dive', .35), 1.1, .8); m.put(cut('revsuck', pitch=1.7), at('dive', 1), .8, end=True)

def tt2(m, at):
    """Каждый следующий зверь ниже голосом и тяжелее шагом. Музыка идёт с первого прыжка, глохнет, пока король йети в воздухе, и бьёт вместе с ним."""
    B = lambda id, u=0: at(id, u) / BEAT; end = B('last', 1)
    m.music(0, 104, B('sky')); m.tail(B('sky'), .6); m.music(B('land', .14), 264, B('last', .55) - B('land', .14), .35)
    step = lambda t, g, pitch, pan=0: m.put(cut('snowst1', dur=.18, pitch=pitch, lo=200, out=.1), t, g, pan)
    # зайчик
    for t in (.05, at('hop', .32), at('hop', .85)): step(t, 1.5, 1.5, -.2); m.whoosh(t + .08, .9, 1.8); m.put(cut('dino2', dur=.25, pitch=2.2, out=.18), t, .35)
    m.put(cut('eltrum', dur=.22, pitch=2.6, out=.12), at('hop', .9), .8); m.put(cut('lunge2', dur=.2, pitch=2), at('pair', .5), .5)
    # кабан юзом
    for k in range(5): step(at('boar1') + k * .07, .7, 1.1, .3)
    t = at('boar1', .5); m.whoosh(at('boar1', .3), .9, 1); m.put(cut('sandimp', dur=.7, pitch=.9), t, .7); m.slam(t, .6, False); m.put(cut('snarl8', dur=.5, pitch=1), at('boar2', .05), .8)
    # раптор
    m.whoosh(at('rap1', .3), 1.1, .8); t = at('rap1', .85); m.slam(t, .85, False); m.put(cut('roar4', dur=.8, pitch=1.05, out=.3), at('rap2', .15), 1)
    # мамонт: шаги, труба, удар
    for id, u in (('mam1', .2), ('mam1', .86)): m.stomp(at(id, u), 1.2, .2); m.put(cut('deep2', dur=.5, pitch=1.5, out=.3), at(id, u), .5)
    m.put(cut('eltrum', dur=.8, pitch=.85, out=.3), at('mam2', .05), .8); m.slam(at('mam2', .55), 1.35)
    # тень и король йети
    a, b = at('sky'), at('land', .14); m.heart(a + .08, .8); m.put(cut('revsuck', pitch=1.2), b, .9, end=True); m.whoosh(b - .22, 1.2, .55)
    m.slam(b, 1.8); m.put(cut('boom2', dur=1.6, pitch=.8, out=1), b, .8); m.put(cut('boom1', dur=1.4, pitch=.8, out=1), b, .5); m.king(at('tilt', .3), .7, .6, .7); m.king(at('roar'), 1.3, 1.35, .66); m.put(cut('thlion', dur=1.1, pitch=.72, out=.5), at('roar', .05), .5)
    # все вместе и рывок
    m.whoosh(at('all'), .8, .9); m.put(cut('eltrum', dur=.5, pitch=1.1, out=.2), at('all', .45), .5); m.put(cut('roar4', dur=.6, pitch=1, out=.25), at('all', .7), .5)
    m.slam(at('go1', .1), 1, False); m.king(at('go1', .25), .8, .8, .8); m.paws(at('go1', .2), at('last', 1), 4)
    n = 0
    for id in ('go2', 'go3', 'last'): # король бежит в упряжке: шаг на каждую долю, под конец дальше
        for t in np.arange(at(id), at(id, 1) - .1, BEAT): m.stomp(t, {'go2': .9, 'go3': .75, 'last': .45}[id], .25 * (-1) ** n); n += 1
    m.put(cut('snarl8', dur=.5, pitch=1, out=.2), at('go3', .3), .5, .3); m.put(cut('roar4', dur=.6, pitch=1.05, out=.25), at('go3', .65), .45, -.3)
    m.whoosh(at('go2'), 1.1, .9); m.whoosh(at('go3'), 1, 1); m.put(cut('eltrum', dur=.2, pitch=2.6, out=.12), at('last', .7), .8); m.put(cut('revsuck', pitch=1.9), at('last', 1), .6, end=True)

def peaks(f):
    """AAC поднимает пики между отсчётами выше нуля. Ограничитель на 192 кГц держит настоящий пик ниже -1 дБ."""
    t = f + '.tmp.mp4'; subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f, '-c:v', 'copy', '-af', 'aresample=192000,alimiter=limit=0.74:attack=2:release=40:level=0,aresample=48000', '-c:a', 'aac', '-b:a', '320k', '-movflags', '+faststart', t], check=True); os.replace(t, f)

def make(which, P, out):
    S = {s['id']: s for s in P['shots']}; at = lambda id, u=0: (S[id]['a'] + (S[id]['b'] - S[id]['a']) * u) / P['fps']; sec = P['frames'] / P['fps']
    def now(T, id): # секунда ролика, когда в плане id наступает миг сцены T
        a, b = S[id]['a'], S[id]['b']; i = min(range(a, b), key=lambda n: abs(P['T'][n] - T)); return i / P['fps']
    own = globals().get(which) or (lambda m, at: importlib.import_module(which + '_sound').make(m, at, now)) # у роликов с сюжетом звук в своём файле
    for tail, loud in (('', 1), ('_fx', 0)): sound.rng = np.random.default_rng(7); m = Mix(sec); own(m, at); m.mu *= loud; finish(m, out + '.v.mp4', out + tail + '.mp4'); peaks(out + tail + '.mp4')
