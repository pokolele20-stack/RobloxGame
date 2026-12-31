"""Во сколько раз зверь за Robux ускоряет развитие. Берёт полный симулятор хозяйства (econ.luau) и даёт зверя с первой минуты, уровень как в наборе. Способности считает сам Sim.
python3 tools/test/donpet.py [часы=8] [прогонов=4]"""
import pathlib, subprocess, sys, re, os, concurrent.futures as cf
root = pathlib.Path(__file__).resolve().parents[2]; os.chdir(root); hours, seeds = (int(v) for v in (sys.argv[1:3] + ['8', '4'][len(sys.argv[1:3]):]))
subprocess.run(['python3', 'tools/test/bundle.py', 'tools/test/econ.luau'], check=True, stdout=subprocess.DEVNULL); src = pathlib.Path('out/test.luau').read_text()
GIFT = '''
local USED = { ram = 0, hoop = 0, dome = 0, dome_hit = 0, runs = 0 }
if WITH then
	local step = Sim.step
	Sim.step = function(s, dt, input)
		local ev = step(s, dt, input)
		for _, e in ev do if USED[e.kind] then USED[e.kind] += 1 end end
		if s.t < 0.05 then USED.runs += 1 end
		return ev
	end
end
'''
a = src.index('if TUNE then TUNE'); a = src.index('\n', a) + 1; src = src[:a] + GIFT + src[a:]
b = src.index('pets[1].g = nil'); src = src[:b] + 'pets[1].g = nil if WITH then table.insert(pets, { s = WITH, m = "normal", x = PetData.levelXp(LEVEL) + 1 }) team() end ' + src[b + len('pets[1].g = nil'):]
src += '\nif WITH then print(string.format("USED за заезд: снёс бык %.2f, снесла кобра %.2f, купол встал %.2f и разбил %.2f", USED.ram / USED.runs, USED.hoop / USED.runs, USED.dome / USED.runs, USED.dome_hit / USED.runs)) end\n'
RUNS = [('без зверя', '')] + [(f'{p} {l}', f'WITH="{p}" LEVEL={l}') for p, l in (('shatter_bull', 20), ('prism_ceratops', 20), ('storm_wolf', 10), ('hoop_cobra', 10))]
def go(j):
    i, (name, head) = j; f = pathlib.Path(f'out/donpet_{i}.luau'); f.write_text(f'WHO={{"active"}} PASS=false HOURS={hours} SEEDS={seeds} TUNE=nil {head}\n' + src); r = subprocess.run([os.environ.get('LUAU', '/root/lt/luau'), '-O2', str(f)], capture_output=True, text=True); f.unlink()
    o = r.stdout; av = re.search(r'СРЕДНЕЕ (.*)', o); return name, av.group(1) if av else (o + r.stderr)[-400:], (re.search(r'USED.*', o) or [''])[0], re.findall(r'заездов (\d+) \((\d+) с\)', o)
with cf.ThreadPoolExecutor(3) as ex: R = list(ex.map(go, enumerate(RUNS)))
base = None
for name, av, used, rr in R:
    v = [float(x) if re.fullmatch(r'[\d.]+', x) else None for x in av.split()]; base = base or v
    k = [b / x for b, x in zip(base[1:6], v[1:6]) if b and x]; print(f'{name:22} миры на минуте {av} | миры 3-7 быстрее в {sum(k) / len(k):.2f} раза | средний заезд {sum(int(x[1]) for x in rr) / max(1, len(rr)):.0f} с {used}' if k else f'{name}: {av}')
