"""Замеры голосов вместо ушей: python3 tools/sound/voices_check.py [кто ...]  -> таблица out/sound/voices.tsv (длина, пик, LUFS, яркость) и пары, которые звучат похоже.
Похожесть: средний спектр в 24 полосах слуха, его движение по трём третям клипа и огибающая. Меньше 4,5 дБ для одного события: на слух легко спутать."""
import sys, re, tempfile; from voices import *
def ear(x):
    f = np.fft.rfftfreq(2048, 1 / SR); edge = np.geomspace(90, 13000, 25); y = np.pad(x, (0, max(0, 4096 - len(x)))); S = np.stack([np.abs(np.fft.rfft(y[i:i + 2048] * np.hanning(2048))) ** 2 for i in range(0, len(y) - 2047, 512)], 1)
    B = np.stack([S[(f >= a) & (f < b)].sum(0) if ((f >= a) & (f < b)).any() else S[np.argmin(abs(f - a))] for a, b in zip(edge, edge[1:])]); third = [10 * np.log10(p.mean(1) + 1e-9) for p in np.array_split(B, 3, 1)]
    third = [np.maximum(t, max(p.max() for p in third) - 45) for t in third]; e = np.sqrt(np.convolve(x ** 2, np.ones(1024) / 1024, 'same')); e = np.interp(np.linspace(0, len(x), 12), np.arange(len(x)), e); e = 20 * np.log10(e / e.max() + .03)
    return np.concatenate([np.concatenate(third) - np.mean(third), e * .7, [12 * np.log2(len(x) / SR)]])
def lufs(x):
    with tempfile.NamedTemporaryFile(suffix='.wav') as f:
        write_wav(f.name, np.concatenate([x, np.zeros(max(0, SR // 2 - len(x)))])); r = subprocess.run(['ffmpeg', '-i', f.name, '-af', 'ebur128', '-f', 'null', '-'], capture_output=True, text=True).stderr
    return max(float(m) for m in re.findall(r'M:\s*(-?[\d.]+)', r))
def write_wav(f, x):
    from scipy.io import wavfile; wavfile.write(f, SR, x.astype('f4'))
def row(a): x = a[1]; S = np.abs(np.fft.rfft(x)) ** 2; return lufs(x), float((np.fft.rfftfreq(len(x), 1 / SR) * S).sum() / S.sum()), ear(x)
if __name__ == '__main__':
    J, X = everything(sys.argv[1:])
    with ProcessPoolExecutor() as ex: R = list(ex.map(row, [(j, x) for j, x in zip(J, X)]))
    V = {}
    with open(out / 'voices.tsv', 'w') as f:
        for (w, e, _), x, (l, c, v) in zip(J, X, R):
            f.write(f'{w}\t{e}\t{len(x) / SR:.2f}\t{np.abs(x).max():.2f}\t{l:.1f}\t{c:.0f}\n'); V.setdefault(e, {}).setdefault(w, []).append(v)
    for e in ('call', 'big', 'soft', 'roar', 'effort', 'pain', 'win'):
        P = []; W = list(V.get(e, {}))
        for i, a in enumerate(W):
            for b in W[i + 1:]: P.append((min(np.sqrt(np.mean((p - q) ** 2)) for p in V[e][a] for q in V[e][b]), a, b))
        print(e, f'всего пар {len(P)}, похожих {sum(p[0] < 4.5 for p in P)}:', '; '.join(f'{a} и {b} {d:.1f}' for d, a, b in sorted(P)[:9]))
    for e in V:
        L = [(r[0], len(x) / SR, np.abs(x).max()) for (w, k, _), x, r in zip(J, X, R) if k == e]; a = np.array(L); print(f'{e:7} штук {len(a):3}  длина {a[:, 1].min():.2f}–{a[:, 1].max():.2f}  громкость {a[:, 0].min():.1f}…{a[:, 0].max():.1f} LUFS  пик до {a[:, 2].max():.2f}')
