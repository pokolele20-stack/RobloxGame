"""Голоса зверей из настоящих записей библиотеки Roblox. В репозитории только номера записей и рецепты, сами записи качаются в out/sound/raw.
python3 tools/sound/voices.py            всё: out/sound/voices1.ogg, voices2.ogg и места голосов в src/shared/Voices.luau
python3 tools/sound/voices.py late       только звери из LATE, каждый в своём файле: места в первых двух не сдвигаются
python3 tools/sound/voices.py test кто   только клипы кто в out/sound/v/, без общего файла
Рецепт: варианты через |, слои через +. Слой: запись.голос ^скорость (ниже 1 голос крупнее и дольше) *громкость @начало !длина, секунды, <срез сверху >срез снизу, герцы.
Голос это кусок записи между паузами, по счёту с нуля: запись часто хранит несколько рыков подряд."""
import sys, re, pathlib, subprocess, json; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from dsp import *
from concurrent.futures import ProcessPoolExecutor
from fractions import Fraction
from scipy.signal import resample_poly
from casting import CAST
root = pathlib.Path(__file__).resolve().parents[2]; out = root / 'out/sound'; raw = out / 'raw'; raw.mkdir(parents=True, exist_ok=True)
# Громкость события, дБ. Хранители громче питомцев, ласка тише зова.
LOUD = dict(roar=-13, effort=-16, pain=-15, win=-14, step=-18, call=-20, big=-17, soft=-23, puff=-24, hum=-18, growl=-16, breath=-20, laugh=-17, snore=-19, sniff=-20, grunt=-18, sneeze=-16)
LATE = {'prism_ceratops': 3, 'walrus_pup': 4, 'post_walrus': 4}   # кто пришёл после выпуска и в каком он файле: места в первых двух не сдвигаются. voices.py late пишет только эти файлы
BIG = {'roar', 'effort', 'pain', 'win', 'step', 'hum', 'growl', 'breath', 'laugh', 'snore', 'sniff', 'grunt', 'sneeze'}
LAYER = re.compile(r'(\d+)\.(\d+)((?:[\^*@!<>][\d.]+)*)$')
_got = {}
def fetch(i):
    f = raw / f'{i}.ogg'
    if not f.exists(): subprocess.run(['bash', '-c', '. tools/roblox/common.sh; for k in 1 2 3 4; do L=$(rbx "$API/asset-delivery-api/v1/assetId/$0" | python3 -c "import json,sys;print(json.load(sys.stdin).get(\'location\',\'\'))"); [ -n "$L" ] && curl -sf --compressed -o "$1" "$L" && exit; sleep $((k*4)); done; exit 1', str(i), str(f)], cwd=root, check=True)
    return f
def phrases(i):
    """Запись по голосам: режется там, где дольше 0,11 с тихо."""
    if i in _got: return _got[i]
    x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', str(fetch(i)), '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, '<f4').astype(float)
    h = 441; d = 20 * np.log10(np.sqrt(np.convolve(x ** 2, np.ones(882) / 882, 'same')[::h] + 1e-14)); top, floor = d.max(), np.percentile(d, 8); on = d > max(top - 32, min(floor + 9, top - 12)); r, s, last = [], None, 0
    for k in range(len(on) + 1):
        if k < len(on) and on[k]: s = k if s is None else s; last = k
        elif s is not None and (k == len(on) or k - last > 11):
            if last - s >= 5: r.append(x[max(0, s - 1) * h:(last + 3) * h])
            s = None
    _got[i] = r; return r
def layer(text):
    i, k, rest = LAYER.match(text.strip()).groups(); o = dict((c, float(v)) for c, v in re.findall(r'([\^*@!<>])([\d.]+)', rest)); x = phrases(int(i))[int(k)]
    q = Fraction(1 / o.get('^', 1)).limit_denominator(60); x = resample_poly(x, q.numerator, q.denominator); n = int(o['!'] * SR) if '!' in o else len(x); cut = n < len(x); x = x[:n].copy()
    if '>' in o: x = hp(x, o['>'])
    if '<' in o: x = lp(x, o['<'])
    k = min(len(x) // 3, int(.22 * SR) if cut else 900); x[-k:] *= np.linspace(1, 0, k) ** 1.5; x[:90] *= np.linspace(0, 1, 90)
    e = np.convolve(x ** 2, np.ones(4096) / 4096, 'same').max() ** .5; return o.get('@', 0), o.get('*', 1) * .12 / max(e, 1e-6), x
def heard(x):
    """Громкость самого громкого места так, как слышит ухо: низ легче, верх тяжелее."""
    y = hp(x, 80, 1); y = y + .6 * hp(y, 1600, 1); return 20 * np.log10(np.sqrt(np.convolve(y ** 2, np.ones(8820) / 8820, 'same').max()) + 1e-9)
def clip(who, event, text):
    L = [layer(p) for p in text.split('+')]; big = event in BIG; x = mix(max(t + len(v) / SR for t, _, v in L) + .02, *L); x = hp(x, 45 if big else 110)
    x = drive(x * 1.6, 1.1) if big else x                          # лёгкий перегруз даёт низкому рыку верх, слышный в телефоне
    y = hall(x, .13, .9, 3200).mean(0) if big else hall(x, .05, .3, 5000).mean(0); e = np.abs(y); y = y[np.argmax(e > e.max() * .02):np.nonzero(e > e.max() * .012)[0][-1] + 1]
    k = min(1500, len(y) // 4); y[-k:] *= np.linspace(1, 0, k); y[:60] *= np.linspace(0, 1, 60)
    y = y * 10 ** ((LOUD[event] - heard(y)) / 20); m = np.abs(y).max(); return y if m < .9 else .9 * np.tanh(y / .9)
def job(a): return clip(*a)
def everything(only=()):
    J = [(w, e, t) for w, E in CAST.items() if not only or w in only for e, T in E.items() for t in T.split('|')]
    with ProcessPoolExecutor() as ex: return J, list(ex.map(job, J, chunksize=4))
def write(f, x): subprocess.run(['ffmpeg', '-y', '-v', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '5', str(f)], input=x.astype('<f4').tobytes(), check=True)
def line(w, E): return f'\t{w} = {{ ' + ', '.join(f'{e} = {{ {", ".join(v)} }}' for e, v in E.items()) + ' },\n'
def late():
    T = {}
    for n in sorted(set(LATE.values())):
        J, X = everything({w for w, k in LATE.items() if k == n}); parts, t = [np.zeros(SR // 4)], .25
        for (w, e, _), x in zip(J, X): T.setdefault(w, {}).setdefault(e, []).append(f'{{ {t:.3f}, {t + len(x) / SR:.3f}, {n} }}'); gap = np.zeros(int(.12 * SR)); parts += [x, gap]; t += (len(x) + len(gap)) / SR
        write(out / f'voices{n}.ogg', np.concatenate(parts)); print(f'voices{n}.ogg: {t:.0f} с')
    return T
if __name__ == '__main__':
    if sys.argv[1:2] == ['late']:
        f = root / 'src/shared/Voices.luau'; s = f.read_text()
        for w, E in late().items(): s = re.sub(rf'\t{w} = .*\n', '', s).replace('} :: {', line(w, E) + '} :: {', 1)
        f.write_text(s); sys.exit()
    J, X = everything(sys.argv[2:] if sys.argv[1:2] == ['test'] else set(CAST) - set(LATE))
    if sys.argv[1:2] == ['test']:
        (out / 'v').mkdir(exist_ok=True); n = {}
        for (w, e, _), x in zip(J, X): n[w, e] = n.get((w, e), 0) + 1; write(out / 'v' / f'{w}-{e}{n[w, e]}.ogg', x)
        sys.exit()
    T = {}
    for n, big in enumerate((False, True), 1):                     # два файла: короче семи минут каждый, иначе Roblox не примет
        parts, t = [np.zeros(SR // 4)], .25
        for (w, e, _), x in zip(J, X):
            if (e in BIG) != big: continue
            T.setdefault(w, {}).setdefault(e, []).append(f'{{ {t:.3f}, {t + len(x) / SR:.3f}{", 2" if big else ""} }}'); gap = np.zeros(int(.12 * SR)); parts += [x, gap]; t += (len(x) + len(gap)) / SR
        f = out / f'voices{n}.ogg'; write(f, np.concatenate(parts)); print(f'{f.name}: {t:.0f} с, {f.stat().st_size // 1024} КБ')
    T |= late()
    (root / 'src/shared/Voices.luau').write_text('--!strict\n-- Голоса зверей: кто, событие, варианты { с какой секунды, до какой, номер файла } в Assets.voices. Пишет tools/sound/voices.py, руками не править.\nreturn {\n' + ''.join(line(w, E) for w, E in T.items()) + '} :: { [string]: { [string]: { { number } } } }\n')
