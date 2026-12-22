"""Звуки игры: каждый собран из ударов, свиста, шума и колокольчиков. Имя функции = имя звука в игре."""
from dsp import *

def bell(f, d, bright=1.0): return sum(g * osc(f * k, d) * env(d, .002, 0, None, c) for k, g, c in ((1, 1, 5), (2.0, .5 * bright, 7), (3.01, .28 * bright, 9), (4.23, .16 * bright, 12), (6.1, .08 * bright, 16)))
def thump(f0, f1, d, k=1.6): return drive(osc(glide(d, [(0, f0), (.18, f1 * 1.15), (1, f1)])) * env(d, .002, .01, None, 5.5), k)
def crunch(d, lo, hi, grain=70):
    """Хруст: редкие щелчки поверх шума, так звучат снег, скорлупа, лёд."""
    n = int(d * SR); g = np.zeros(n); i = R.integers(0, n, int(grain * d)); g[i] = R.uniform(-1, 1, len(i)); g = lfilter([1], [1, -.93], g); return bp(g * 2 + .25 * noise(d), lo, hi)
def whoosh(d, pts, q=1.6, peak=.45): return sweep(noise(d), glide(d, pts), q) * glide(d, [(0, 0), (peak, 1), (1, 0)])
def pings(d, n, lo, hi, late=.5, l=.35):
    y = np.zeros(int(d * SR))
    for k in range(n): t = min(d * late * (k / n) ** 1.3 * R.uniform(.8, 1.2), d - .1); f = np.exp(R.uniform(np.log(lo), np.log(hi))); x = bell(f, min(l, d - t - .02), .7) * R.uniform(.3, 1); i = int(t * SR); y[i:i + len(x)] += x[:len(y) - i]
    return y
def horn(f, d, a=.05, cut=(900, 2600, 1400), vib=0.0):
    """Медный голос: пила с открывающимся фильтром, лёгкий разнобой трёх труб."""
    v = 1 + vib * np.sin(2 * np.pi * 5.2 * T(d)) * glide(d, [(0, 0), (.4, 1), (1, 1)]); x = sum(osc(np.full(int(d * SR), f * k) * v, kind='saw', ph=p) for k, p in ((1, 0), (1.004, .3), (.996, .6))) / 3
    return sweep(x, glide(d, [(0, cut[0]), (.12, cut[1]), (1, cut[2])]), .8, 'low') * glide(d, [(0, 0), (min(a / d, .5), 1), (.75, .85), (1, 0)])
def beast(d, f, form, growl=28, breath=.5, dirt=3.0):
    """Глотка зверя: пульс связок с дрожью, рычащая модуляция, две бегущие форманты, хрип дыхания."""
    n = int(d * SR); jit = lp(R.normal(0, 1, n), 14) ; jit = 1 + .05 * jit / jit.std(); f0 = glide(d, f) * jit
    g = 1 - .55 * (.5 + .5 * osc(growl * jit ** 2)) ** 2; v = (osc(f0, kind='saw') + .7 * osc(f0 * .5, kind='saw') + .35 * osc(f0 * 1.51, kind='saw')) * g; air = noise(d) * (.6 + .4 * g)
    src = drive(v + breath * air, 1.4); F1 = glide(d, [(p, a) for p, a, _ in form]); F2 = glide(d, [(p, b) for p, _, b in form])
    return drive(1.5 * sweep(src, F1, 3) + 1.1 * sweep(src, F2, 4) + .35 * sweep(src, F2 * 1.9, 4) + .5 * lp(v, 220), dirt)

def coin(): return hall(mix(.5, (0, .7, bell(midi(88), .16)), (.055, 1, bell(midi(93), .42)), (.055, .25, bell(midi(105), .2))), .12, .5)
def click(): return norm(mix(.12, (0, 1, osc(glide(.05, [(0, 520), (1, 980)])) * env(.05, .002, 0, None, 5)), (0, .35, bp(noise(.02), 2500, 7000) * env(.02, .001))))
def buy(): return hall(mix(.9, (0, .8, thump(190, 70, .16)), *[(.03 + .06 * i, .7, bell(midi(n), .5)) for i, n in enumerate((79, 83, 86, 91))], (.02, .3, pings(.5, 9, 3000, 7000))), .2, .9)
def egg(): return hall(mix(.9, (0, 1, osc(glide(.13, [(0, 260), (1, 900)])) * env(.13, .003, .02)), *[(.07 + .05 * i, .55, bell(midi(n), .45)) for i, n in enumerate((76, 80, 83, 88, 92))], (.1, .3, whoosh(.5, [(0, 2500), (1, 8000)]))), .22, 1.0)
def jump(): return hall(mix(.5, (0, .8, whoosh(.42, [(0, 500), (.6, 2600), (1, 1500)], 1.4, .3)), (0, .55, osc(glide(.22, [(0, 180), (1, 520)]), kind='tri') * env(.22, .004, .05)), (0, .4, crunch(.14, 900, 5000) * env(.14, .002))), .12, .6)
def land(): return hall(mix(.6, (0, 1, thump(150, 46, .34, 2.4)), (0, .8, crunch(.26, 700, 5200, 260) * env(.26, .002)), (.02, .35, whoosh(.4, [(0, 1800), (1, 600)], 1, .1))), .14, .7)
def crash(): return hall(mix(1.5, (0, 1, thump(170, 38, .7, 3.5)), (0, .9, drive(bp(noise(.32), 200, 3800), 3) * env(.32, .001, .02)), (.03, .8, crunch(.6, 500, 6000, 220) * env(.6, .002)), *[(.05 + .07 * i + .03 * R.random(), .5 - .05 * i, bp(noise(.05), 300 + 240 * i, 900 + 500 * i) * env(.05, .001) * 3) for i in range(7)]), .26, 1.4)
def smash(): return hall(mix(1.2, (0, .8, thump(220, 70, .22, 2)), (0, .8, hp(noise(.12), 2000) * env(.12, .001)), (0, .5, crunch(.4, 1500, 9000, 300) * env(.4, .001)), (.01, .55, pings(.9, 26, 1800, 8500, .55, .3))), .24, 1.1)
def boost(): return hall(mix(1.1, (0, .9, whoosh(.95, [(0, 300), (.35, 3400), (1, 900)], 1.2, .25)), (0, .5, thump(120, 52, .3)), *[(.03 * i, .3, horn(midi(n), .7, .02, (700, 4200, 900))) for i, n in enumerate((62, 69, 74, 78))]), .2, .9)
def nitro(): return hall(mix(1.6, (0, 1, thump(140, 40, .6, 3)), (0, .9, whoosh(1.4, [(0, 200), (.3, 2600), (.6, 4200), (1, 700)], 1.1, .22)), (0, .45, sweep(osc(glide(1.2, [(0, 55), (.4, 110), (1, 98)]), kind='saw'), glide(1.2, [(0, 200), (.3, 3200), (1, 300)]), 1.2, 'low') * env(1.2, .02, .5)), (.06, .35, pings(.8, 14, 2500, 7000))), .22, 1.2)
def near(): return norm(hall(mix(.34, (0, 1, whoosh(.3, [(0, 900), (.45, 4600), (1, 1300)], 2.2, .42)), (.1, .22, bell(midi(96), .2))), .06, .3))
def zone():
    ch = (50, 57, 62, 66, 69, 74); pad = sum(horn(midi(n), 2.2, .25, (500, 2200, 700), .004) for n in ch) / 3
    return hall(mix(2.8, (0, .9, thump(110, 41, .9, 2.4)), (0, .6, pad), (0, .4, bp(noise(1.2), 3000, 9000) * env(1.2, .01, 0, None, 5)), *[(.12 + .09 * i, .32, bell(midi(n + 24), 1.2)) for i, n in enumerate(ch[1:])]), .38, 2.4)
def roar(): return hall(mix(2.3, (0, 1, beast(2.0, [(0, 62), (.12, 118), (.35, 104), (.8, 66), (1, 44)], [(0, 300, 900), (.15, 760, 1500), (.55, 680, 1250), (1, 320, 800)], 27, .6, 3.4) * glide(2.0, [(0, 0), (.07, 1), (.55, .9), (1, 0)])), (0, .5, thump(80, 33, 1.0, 2)), (.05, .3, bp(noise(1.7), 120, 420) * glide(1.7, [(0, 0), (.2, 1), (1, 0)]))), .34, 2.2, 3800)
def caught(): return hall(mix(2.4, (0, 1, thump(130, 30, 1.1, 4)), (0, .7, drive(bp(noise(.5), 100, 2400), 3) * env(.5, .001, .04)), (.12, .8, beast(1.3, [(0, 80), (.2, 130), (1, 50)], [(0, 400, 1000), (.2, 820, 1500), (1, 300, 760)], 31, .7, 4) * glide(1.3, [(0, 0), (.08, 1), (1, 0)])), *[(.05, .3, horn(midi(n), 1.6, .02, (600, 2400, 300))) for n in (38, 44, 45)]), .36, 2.2)
def hatch(): return hall(mix(1.5, (0, .8, crunch(.12, 1200, 8000, 420) * env(.12, .001)), (0, .8, osc(glide(.16, [(0, 300), (1, 1200)])) * env(.16, .003, .02)), *[(.1 + .055 * i, .6, bell(midi(n), .8)) for i, n in enumerate((74, 78, 81, 86, 90, 93))], (.1, .35, pings(1.0, 20, 3500, 9000, .8))), .3, 1.5)
def win():
    B = lambda n, d, a=.02: horn(midi(n), d, a, (1200, 4200, 1800), .003)
    return hall(mix(2.6, *[(t, .5, B(n, d)) for t, n, d in ((0, 67, .16), (.13, 72, .16), (.26, 76, .18), (.4, 79, .3), (.62, 76, .16), (.76, 79, 1.4))], *[(.76, .32, B(n, 1.5)) for n in (60, 64, 67, 72)], (.76, .7, thump(120, 50, .5)), (0, .5, thump(120, 60, .25)), (.4, .5, thump(120, 60, .25)), (.76, .35, bp(noise(1.2), 3500, 11000) * env(1.2, .003)), (.8, .35, pings(1.3, 24, 2500, 8000, .8))), .28, 1.8)
def wild():
    """Зов дикого зверя вдалеке: рог, ответный вой и дрожь бубенцов."""
    howl = beast(1.2, [(0, 180), (.3, 330), (.7, 300), (1, 210)], [(0, 420, 1100), (.4, 700, 1500), (1, 420, 1000)], 9, .22, 1.6) * glide(1.2, [(0, 0), (.2, 1), (.7, .8), (1, 0)])
    return hall(mix(2.0, (0, .6, horn(midi(57), .5, .06)), (.3, .7, horn(midi(64), .9, .05, (900, 3000, 900), .006)), (.42, .5, howl), (0, .22, pings(1.6, 40, 5000, 9500, .95, .12))), .42, 2.0)
def tame():
    N = (69, 74, 78, 81, 86, 90, 93, 98)
    return hall(mix(2.0, *[(.06 * i, .6, bell(midi(n), 1.1)) for i, n in enumerate(N)], *[(.5, .24, horn(midi(n), 1.2, .12, (700, 2400, 900), .004)) for n in (62, 69, 74, 78)], (.5, .6, thump(140, 60, .3)), (.66, .4, thump(140, 60, .3)), (.4, .3, pings(1.2, 24, 3500, 9000, .8))), .34, 1.7)
def crack(): return norm(hall(mix(.4, *[(t, g, bp(noise(.03), a, a * 3.4) * env(.03, .0005) * 3) for t, g, a in ((0, 1, 900), (.018, .7, 1900), (.05, .6, 1300), (.085, .45, 2600), (.12, .3, 3400))], (0, .5, thump(260, 120, .08))), .1, .4))
def feed(): return norm(hall(mix(.8, *[(t, 1, (crunch(.14, 350, 3600, 260) * 1.2 + .5 * bp(noise(.14), 250, 1300)) * env(.14, .012, .02)) for t in (0, .19, .38)], (.56, .5, osc(glide(.12, [(0, 240), (.5, 170), (1, 330)])) * env(.12, .01, .03))), .08, .4))
def step(): return norm(hall(mix(.3, (0, 1, thump(110, 48, .2, 2)), (0, .6, crunch(.12, 800, 4200, 260) * env(.12, .003))), .08, .4))
def level(): return hall(mix(1.3, *[(.07 * i, .6, bell(midi(n), .7)) for i, n in enumerate((72, 76, 79, 84))], (.21, .3, horn(midi(72), .7, .03)), (.21, .3, horn(midi(79), .7, .03)), (0, .4, whoosh(.5, [(0, 700), (1, 5000)]))), .26, 1.2)
def ride():
    """Скольжение полозьев и ветер, 4 секунды по кругу: конец сшит с началом."""
    d = 5.0; w = lambda f, ph: 1 + .22 * np.sin(2 * np.pi * f * T(d) / 4 * 1 + ph)
    x = .8 * bp(noise(d), 300, 1100) * w(3, 0) + .5 * bp(noise(d), 1800, 5200) * w(5, 1) + .3 * lp(noise(d), 160) * 3 + .3 * crunch(d, 900, 4800, 90); n, k = int(4 * SR), int(1 * SR)
    f = np.linspace(0, 1, k); y = x[:n].copy(); y[:k] = x[:k] * np.sqrt(f) + x[n:n + k] * np.sqrt(1 - f); return np.stack([y, np.roll(y, SR // 3)])
