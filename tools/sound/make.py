"""Делает звуки игры: python3 tools/sound/make.py [имя ...]  -> out/sound/<имя>.ogg и таблица (длина, пик, размер).
Эффекты в effects.py, музыка в music.py. Слово pack: все эффекты подряд в одном файле out/sound/effects.ogg и места каждого в src/shared/SoundMap.luau.
Один файл вместо двадцати: у Roblox месячный предел на число загруженных звуков, и первый удар играет без задержки на загрузку."""
import sys, pathlib, subprocess, inspect; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from dsp import *
import effects, music
root = pathlib.Path(__file__).resolve().parents[2]; out = root / 'out/sound'; out.mkdir(parents=True, exist_ok=True)
skip = {'bell', 'thump', 'crunch', 'whoosh', 'pings', 'horn', 'beast'}
ALL = {n: f for n, f in vars(effects).items() if inspect.isfunction(f) and f.__module__ == 'effects' and n not in skip} | {'rescue': music.rescue, 'music_camp': music.camp, 'music_run': music.run}
LOUD = {'music_camp': -17, 'music_run': -14, 'ride': -20, 'click': -20, 'step': -18, 'near': -18, 'lane': -19, 'coin': -18, 'rescue': -11, 'bo_far': -17, 'bo_hum': -16, 'bo_breath': -19, 'drum_boom': -15, 'drum_tall': -16, 'drum_palm': -17, 'drum_lid': -19, 'geyser': -13, 'tok': -18}     # средняя громкость, дБ
def make(name):
    x = ALL[name](); x = np.stack([x, x]) if x.ndim == 1 else x; loop = name.startswith('music') or name == 'ride'
    if not loop: e = np.abs(x).max(0); last = np.nonzero(e > e.max() * .004)[0][-1]; x = x[:, :last + 1]; k = min(2000, x.shape[1]); x[:, -k:] *= np.linspace(1, 0, k)
    w = np.sqrt(np.convolve((x ** 2).mean(0), np.ones(4096) / 4096, 'same')).max() if not loop else np.sqrt((x ** 2).mean()); x = x * 10 ** ((LOUD.get(name, -14)) / 20) / w
    hot = np.abs(x).max(); x = np.tanh(x * 1.0) if hot > .9 else x; return x
def save(name, x):
    f = out / (name + '.ogg')
    p = subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '5', str(f)], input=x.T.astype('<f4').tobytes()); assert p.returncode == 0
    print(f'{name:11} {x.shape[1] / SR:5.2f} с  пик {np.abs(x).max():.2f}  {f.stat().st_size // 1024} КБ')
if sys.argv[1:] == ['pack']:
    parts, rows, t = [np.zeros((2, SR // 4))], [], .25
    for name in ALL:
        if name.startswith('music'): continue
        x = make(name); d = x.shape[1] / SR; rows.append(f'\t{name} = {{ {t:.3f}, {t + d:.3f} }},'); gap = np.zeros((2, int(.3 * SR)))
        if name == 'ride': gap[:, :SR // 5] = x[:, :SR // 5]     # хвост петли, чтобы круг не щёлкал
        parts += [x, gap]; t += d + gap.shape[1] / SR
    save('effects', np.concatenate(parts, 1))
    (root / 'src/shared/SoundMap.luau').write_text('--!strict\n-- Где какой звук лежит в общем файле эффектов, секунды. Пишет tools/sound/make.py pack.\nreturn {\n' + '\n'.join(rows) + '\n} :: { [string]: { number } }\n')
else:
    for name in sys.argv[1:] or ALL: save(name, make(name))
