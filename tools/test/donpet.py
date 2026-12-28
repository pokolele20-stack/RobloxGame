"""Во сколько раз зверь за Robux ускоряет развитие. Берёт полный симулятор хозяйства (econ.luau), даёт зверя на первой минуте и подмешивает его способности в общий Sim.
Способности здесь опытные: в игру их переносят, когда владелец выберет зверя.
python3 tools/test/donpet.py [часы=8] [прогонов=4] [start: звери стартового набора]"""
import pathlib, subprocess, sys, re, os, concurrent.futures as cf
root = pathlib.Path(__file__).resolve().parents[2]; os.chdir(root); hours, seeds = (int(v) for v in (sys.argv[1:3] + ['8', '4'][len(sys.argv[1:3]):]))
subprocess.run(['python3', 'tools/test/bundle.py', 'tools/test/econ.luau'], check=True, stdout=subprocess.DEVNULL); src = pathlib.Path('out/test.luau').read_text()
GIFT = '''
if BEAST then
	PetData.pets.phoenix.power = 60
	-- сила: как у сильнейшего в упряжке, умноженная на MULT
	local power = PetData.power
	Balance.teamPower = function(team)
		local sum, top, own = 0, 1, nil
		for _, p in team do local n = power(p.s, p.m, p.x, p.g) if p.s == "phoenix" then own = n else sum += n top = math.max(top, n) end end
		return math.max(1, sum + (if own then math.max(own, top * MULT) else 0))
	end
	local perks = Balance.perks
	Balance.perks = function(stats, team)
		perks(stats, team)
		for _, p in team do if p.s == "phoenix" then stats.beast = BEAST end end
		if stats.beast == "bull" then stats.magnet += 10 elseif stats.beast == "owl" or stats.beast == "cobra" then stats.nitro += 1 end
	end
	local hit, strike, step = Sim.hit, Sim.strike, Sim.step
	USED = { pass = 0, save = 0, blow = 0, back = 0, runs = 0 }
	Sim.hit = function(s, item, ev)
		local b = s.stats.beast
		if s.nitro > 0 or s.ghost > 0 then
			if b == "cobra" and s.nitro > 0 then s.coins += Zones.list[s.zone].coin * 6 end
		elseif b == "bull" and s.t >= (s.passAt or 0) then
			s.passAt = s.t + 12 s.taken[item.id] = true s.smashCount += 1 USED.pass += 1
			return
		end
		return hit(s, item, ev)
	end
	Sim.strike = function(s, dt, before, ev)
		if s.stats.beast ~= "cobra" or s.t < (s.mirrorAt or 0) then return strike(s, dt, before, ev) end
		local had = s.shields
		s.shields += 1
		strike(s, dt, before, ev)
		if s.shields <= had then s.shields = had s.mirrorAt = s.t + 25 s.aid += 15 USED.blow += 1 else s.shields -= 1 end
	end
	Sim.step = function(s, dt, input)
		local ev = step(s, dt, input)
		local b = s.stats.beast
		-- жираф: каждые 25 монет окна загораются, рывок на 1,6 с
		if b == "giraffe" and s.coinCount // 25 > (s.lit or 0) then s.lit = s.coinCount // 25 s.boost = math.max(s.boost, 1.6) USED.back += 1 end
		-- аксолотль: каждые 25 с пузырь на один удар; второй не копится
		if b == "axolotl" and s.t >= (s.bubbleAt or 5) then s.bubbleAt = s.t + 25 if s.shields == 0 then s.shields = 1 USED.pass += 1 end end
		if b == "owl" and s.lead < 20 and s.t >= (s.stareAt or 0) and not s.caught then s.stareAt = s.t + 20 s.aid += 12 USED.back += 1 end
		if s.t < 0.05 then USED.runs += 1 end
		if (b == "bull" or b == "owl" or b == "cobra") and s.caught and not s.saved then
			s.saved, s.caught, s.ghost, s.lead, s.held, s.slow = true, false, 3, 45, 1.5, 0
			USED.save += 1
		end
		return ev
	end
end
'''
a = src.index('if TUNE then TUNE'); a = src.index('\n', a) + 1; src = src[:a] + GIFT + src[a:]
b = src.index('pets[1].g = nil'); src = src[:b] + 'pets[1].g = nil if BEAST or WITH then table.insert(pets, { s = "phoenix", m = "normal", x = 0 }) team() end ' + src[b + len('pets[1].g = nil'):]
src += '\nif BEAST then print(string.format("USED за заезд: проход или пузырь %.2f, спасение %.2f, удар отбит %.2f, взгляд или рывок %.2f", USED.pass / USED.runs, USED.save / USED.runs, USED.blow / USED.runs, USED.back / USED.runs)) end\n'
RUNS = [('без зверя', 'BEAST=nil'), ('феникс, как сейчас', 'WITH=true')] + [(f'только сила x{m}', f'BEAST="none" MULT={m}') for m in (1.25, 1.5, 2)] + [(f'{n} x{m}', f'BEAST="{b}" MULT={m}') for n, b in (('бык', 'bull'), ('филин', 'owl'), ('кобра', 'cobra')) for m in (1.25, 1.5)]
if 'start' in sys.argv: RUNS = RUNS[:1] + [('только сила x1', 'BEAST="none" MULT=1')] + [(f'{n} x{m}', f'BEAST="{b}" MULT={m}') for n, b in (('жираф', 'giraffe'), ('аксолотль', 'axolotl')) for m in (1, 1.25)]
def go(j):
    i, (name, head) = j; f = pathlib.Path(f'out/donpet_{i}.luau'); f.write_text(f'WHO={{"active"}} PASS=false HOURS={hours} SEEDS={seeds} TUNE=nil {head}\n' + src); r = subprocess.run([os.environ.get('LUAU', '/root/lt/luau'), '-O2', str(f)], capture_output=True, text=True); f.unlink()
    o = r.stdout; av = re.search(r'СРЕДНЕЕ (.*)', o); return name, av.group(1) if av else (o + r.stderr)[-400:], (re.search(r'USED.*', o) or [''])[0], re.findall(r'заездов (\d+) \((\d+) с\)', o)
with cf.ThreadPoolExecutor(3) as ex: R = list(ex.map(go, enumerate(RUNS)))
base = None
for name, av, used, rr in R:
    v = [float(x) if re.fullmatch(r'[\d.]+', x) else None for x in av.split()]; base = base or v
    k = [b / x for b, x in zip(base[1:6], v[1:6]) if b and x]; print(f'{name:22} миры на минуте {av} | миры 3-7 быстрее в {sum(k) / len(k):.2f} раза | средний заезд {sum(int(x[1]) for x in rr) / max(1, len(rr)):.0f} с {used}' if k else f'{name}: {av}')
