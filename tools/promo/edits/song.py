#!/usr/bin/env python3
"""Сетка музыки из tools/promo/trailer/song.mjs для обработки и звука. song.py <dance|chase> <итог.wav>: музыка ролика, готовая дорожка MUSIC=…wav как есть, свой трек из song.mjs или phonk.py.
song.py --frames: кадр чёрного фона под титр и длина ролика."""
import json, math, os, pathlib, re, subprocess, sys
HERE = pathlib.Path(__file__).resolve().parent; SONG = json.loads((HERE.parent / 'trailer/song.mjs').read_text().split('export default', 1)[1])
FPS, BEAT, DROP, STOP, NUDGE = 30, SONG['beat'], SONG['drop'], SONG['stop'], dict(map(tuple, SONG['cuts']))
fr = lambda b: (DROP + b * BEAT) * FPS                                  # доля -> кадр, дробный
beat = lambda n: (n / FPS - DROP) / BEAT                                # кадр -> доля
cut = lambda b: max(0, math.floor(fr(NUDGE.get(b, b)) + .5))            # склейка раскадровки -> кадр, как в edkit.mjs
HIT, JOKE, TITLE, END = cut(0), cut(30), cut(33), cut(36); LAST = TITLE + 10   # вход, шутка, титр, конец; с LAST фон титра чёрный
SEC = int(END / FPS * 20) / 20                                          # длина звука, с
def lufs(p): return float(re.findall(r'I:\s+(-?[\d.]+) LUFS', subprocess.run(['ffmpeg', '-nostats', '-i', p, '-af', 'ebur128', '-f', 'null', '-'], capture_output=True, text=True).stderr)[-1])
if __name__ == '__main__':
    if sys.argv[1] == '--frames': print(LAST, END, SEC); sys.exit()
    name, dst = sys.argv[1:3]; t = SONG['track']
    if os.environ.get('MUSIC'): subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', os.environ['MUSIC'], '-t', str(SEC), '-ar', '44100', '-ac', '2', '-c:a', 'pcm_s16le', dst], check=True); sys.exit()
    if not t['file']: sys.exit(subprocess.run([sys.executable, str(HERE / 'phonk.py'), name, dst]).returncode)
    a = t['at'] - DROP; assert a >= 0, 'в файле нет %.2f с перед входом' % -a; fade = f'afade=t=out:st={SEC - t["fade"]}:d={t["fade"]}:curve=qsin'; run = lambda *f: subprocess.run(['ffmpeg', '-y', '-v', 'error', *f], check=True)
    run('-ss', f'{a:.5f}', '-t', str(SEC), '-i', t['file'], '-ar', '44100', '-ac', '2', '-c:a', 'pcm_f32le', dst + '.0.wav'); db = t['lufs'] - lufs(dst + '.0.wav')
    for _ in range(3):   # потолок срезает часть громкости, добираем
        run('-i', dst + '.0.wav', '-af', f'volume={db}dB,aresample=176400,alimiter=limit=.84:attack=2:release=60:level=0,aresample=44100,{fade}', '-c:a', 'pcm_s16le', dst); db += t['lufs'] - lufs(dst)
    pathlib.Path(dst + '.0.wav').unlink(); print(name, 'трек с %.3f с, %.1f LUFS' % (a, lufs(dst)))
