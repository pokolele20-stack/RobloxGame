-- Глыба хранителя: места и сроки от зерна, пустая дорога, ответ друга с задержкой и без него, предел помощи.
local Balance, Sim, Track, Zones, Tape, Foe, Hills, Strike = require("Balance"), require("Sim"), require("Track"), require("Zones"), require("Tape"), require("Foe"), require("Hills"), require("Strike")
local PT, Lesson = require("PairTape"), require("Lesson")
local HARD = { block = true, roller = true, swing = true, pulse = true, drop = true, bar = true, wheel = true, flame = true, fall = true, pit = true, thin = true, vine = true, gap = true, ramp = true, cap = true, portal = true, mud = true }

-- Каюр, сервер и друг со своими часами. lag: дорога в одну сторону. how: чем отвечает друг, lose: ответ пропал.
-- fast: каюр всё время жмёт рывок.
-- learn: каюр новичок, на той же дороге идут уроки.
local function ride(seed, home, fps, lag, how, lose, speed, fast, learn)
	local stats = Balance.runStats(speed or 20000, {}, Balance.sledList[1])
	local function new() return Sim.new(seed, stats, false, nil, home, nil, false, learn) end
	local mine, serv, his = new(), new(), new()
	for _, s in { mine, serv, his } do Foe.begin(s) s.held = 1e9 end -- хранителя держат: поимка здесь ни при чём
	local reel, view = Tape.new(), PT.new()
	local mail, cues, clock, told = {}, {}, 0, 0
	local out = { foes = 0, back = 0, miss = 0, late = 0, wrong = 0, at = {}, lessons = 0, crash = 0, dirty = 0, felt = {} }
	local rand = Track.rng(seed * 7 + 5)
	local mineEnd, hisEnd = {}, {}
	local function send(what, wait) table.insert(mail, { at = clock + wait, go = what }) end
	local pressed = 0
	while clock < 200 and not mine.done do
		local dt = 1 / fps
		clock += dt
		table.sort(mail, function(a, b) return a.at < b.at end)
		while mail[1] and mail[1].at <= clock do table.remove(mail, 1).go() end
		local input = { steer = 0, jump = false, nitro = fast == true, help = table.remove(cues, 1) }
		if fast then for _, s in { mine, serv, his } do s.energy = 1 end end
		if mine.foe and mine.foe.rock and mine.lane * Balance.LANE == mine.foe.rock.x and how ~= "blind" and mine.foe.t > Foe.END + 0.5 and not mine.foe.gone then input.steer = if mine.lane > 0 then -1 else 1 end
		local short, eaten = Tape.write(reel, dt, dt, input)
		Tape.ride(mine, short, eaten, function(s, events)
			-- Каюр смотрит назад с END - 0,55 до END + 1,6 и ещё секунду привыкает к дороге: всё это время под полозьями пусто.
			local g = s.foe
			if g and not g.rush and how ~= "none" and how ~= "blind" and g.t > Foe.END - 0.6 and g.t < Foe.END + 2.65 and s.nitro <= 0 then -- на рывке препятствия проходят насквозь, а одного рывка пустой дороги хватает с запасом
				for _, it in Track.chunk(seed, math.floor(s.d / Track.CHUNK), false, s.stop) do
					if HARD[it.kind] and not s.taken[it.id] and it.d > s.d - 3 and it.d < s.d + s.v / 30 + 3 then out.dirty += 1 end
				end
				out.seen = math.max(out.seen or 0, g.t - Foe.END)
			end
			if s.foe and not s.foe.rush and s.lesson then out.dirty += 1 end
			for _, e in events do
				if e.kind == "lesson" then out.lessons += 1 end
				if e.kind == "foe" then
					out.foes += 1
					table.insert(out.at, s.d)
					-- Дорога впереди пуста, и сцена не задевает чужих.
					local far = s.d + s.stats.cruise * (Foe.END + Foe.REST)
					for i = math.floor(s.d / Track.CHUNK), math.floor(far / Track.CHUNK) do
						for _, it in Track.chunk(seed, i, false, s.stop) do
							if it.d > s.d and it.d < far and HARD[it.kind] and not s.taken[it.id] then out.dirty += 1 end
						end
					end
					if Hills.over(s.d, far) or s.giant or s.wild then out.dirty += 1 end
				elseif e.kind == "foe_back" then out.back += 1 table.insert(mineEnd, e.value)
				elseif e.kind == "foe_miss" then out.miss += 1 table.insert(mineEnd, 0)
				elseif e.kind == "crash" and e.item.model == "foe" then out.crash += 1 end
				if (e.kind == "giant" or e.kind == "wild") and s.foe and not s.foe.rush then out.dirty += 1 end
			end
		end)
		if Tape.full(reel, true) then
			local part, b = Tape.cut(reel, mine)
			send(function()
				for i = 0, Tape.frames(b) - 1 do local t, inp = Tape.read(b, i) Tape.ride(serv, t, inp) end
				send(function() PT.push(view, part, b) end, lag / 2 + 0.03 * rand())
			end, lag / 2)
		end
		PT.step(view, his, dt, function(s, events) for _, e in events do if e.kind == "foe_back" then table.insert(hisEnd, e.value) elseif e.kind == "foe_miss" then table.insert(hisEnd, 0) end end end)
		local f = his.foe
		if f and not f.rush and f.id ~= pressed and how ~= "none" and how ~= "blind" and f.t >= Foe.HIT - Foe.SWING + (if how == "side" then 0.14 else 0) then
			pressed = f.id
			local kind = Foe.judge(f.t)
			if not kind then out.wrong += 1 end
			if kind and not lose then
				send(function()
					local g = serv.foe
					if g and g.id == f.id and Foe.open(g) and told ~= g.id then
						told = g.id
						send(function() table.insert(cues, kind) end, lag / 2)
					else out.late += 1 end
				end, lag / 2)
			end
		end
	end
	for i, v in hisEnd do if mineEnd[i] ~= v then out.wrong += 1 end end
	return out
end

-- По частям: tools/test/parts.sh foe 33. PART: только один мир или одна задержка, без него всё подряд.
local job = 0
local function mine() job += 1 return PART == nil or (job - 1) % PARTS + 1 == PART end
local sum = {}
for home = 1, 8 do
	if not mine() then continue end
	local n, a, b = 0, {}, 0
	for seed = 1, 24 do -- на шести число глыб скачет
		local r = ride(seed, home, 60, 0.15, "face")
		n += r.foes
		assert(r.dirty == 0, `мир {home} зерно {seed}: на дороге что-то есть`)
		assert(r.foes == 0 or r.back >= r.foes - 1 and r.miss == 0 and r.late == 0 and r.wrong == 0, `мир {home} зерно {seed}: отбил {r.back} из {r.foes}, мимо {r.miss}, опоздало {r.late}, разошлись {r.wrong}`)
	end
	print("мир", home, "глыб за 200 с:", math.floor(n / 24 * 10) / 10)
	assert(n >= 32, "глыб слишком мало") -- через одну идёт бросок хранителя
end
for home = 1, 8 do
	if not mine() then continue end
	for _, speed in { 0, 400, 1e6, 1e12 } do
		for _, fast in { false, true } do
			local r = ride(20 + home, home, 30, 0.15, "face", false, speed, fast)
			assert(r.dirty == 0, `мир {home} скорость {speed} рывок {fast}: под слепым каюром препятствие, {r.dirty}, до {r.seen}`)
			assert(r.foes == 0 or fast or r.seen > 2.5, "дорогу держали пустой слишком мало")
		end
	end
end
print("оглядка каюра: дорога пуста во всех мирах на четырёх скоростях, с рывком и без")
for home = 1, 8 do
	if not mine() then continue end
	local n, m = 0, 0
	for seed = 1, 4 do
		local r = ride(seed, home, 30, 0.15, "face", false, nil, false, Lesson.left({}, {}))
		n += r.foes m += r.lessons
		assert(r.dirty == 0 and r.wrong == 0 and r.miss == 0, `мир {home} зерно {seed}: урок и глыба встретились, на дороге {r.dirty}, разошлись {r.wrong}, мимо {r.miss}`)
	end
	print("новичок, мир", home, "глыб за 200 с:", n / 4, "уроков:", m / 4)
	assert(n >= 4 and m > 8, "уроки вытеснили глыбы или наоборот")
end
for _, lag in { 0.05, 0.15, 0.4 } do
	for _, fps in { 24, 30, 60 } do
		if not mine() then continue end
		for _, how in { "face", "side", "none", "blind" } do
			local all = { foes = 0, back = 0, miss = 0, late = 0, wrong = 0, crash = 0 }
			for seed = 11, 14 do local r = ride(seed, 1 + seed % 3, fps, lag, how) for k in all do all[k] += r[k] end end
			print(`дорога {lag} с, {fps} к/с, {how}: глыб {all.foes}, отбито {all.back}, мимо {all.miss}, врезался {all.crash}, опоздало {all.late}, разошлись {all.wrong}`)
			local hit = how == "face" or how == "side"
			assert(all.wrong == 0 and (not hit or all.miss == 0) and (hit or all.back == 0), "каюр и друг увидели разное")
			assert(how ~= "none" or all.crash == 0, "упавшую глыбу не объехать")
			assert(how ~= "blind" or all.crash > 0, "упавшая глыба никого не задевает")
		end
	end
end
do
	local r = ride(11, 1, 60, 0.15, "face", true)
	assert(r.back == 0 and r.miss > 0 and r.wrong == 0, "ответ пропал: у обоих должно быть мимо")
	local slow = ride(11, 1, 60, 1.2, "face")
	print("дорога 1,2 с: отбито", slow.back, "мимо", slow.miss, "сервер отверг", slow.late)
	assert(slow.wrong == 0, "опоздавший ответ развёл экраны")
end
-- Один едет: ничего не меняется. Прыжок друга и метка 9 кончают глыбы.
do
	local stats = Balance.runStats(20000, {}, Balance.sledList[1])
	for _, kind in { 0, 4, Foe.ALONE } do
		local s, n = Sim.new(3, stats, false), 0
		if kind > 0 then Foe.begin(s) Sim.step(s, 1 / 60, { steer = 0, jump = false, nitro = false, help = kind }) end
		while s.t < 150 do s.lead, s.caught = 90, false for _, e in Sim.step(s, 1 / 60, { steer = 0, jump = false, nitro = false }) do if string.sub(e.kind, 1, 3) == "foe" then n += 1 end end end
		assert(n == 0, "глыба прилетела одному")
	end
	local s = Sim.new(3, stats, false)
	Sim.step(s, 1 / 60, { steer = 0, jump = false, nitro = false, help = Foe.FACE })
	assert(s.aid == 0, "отбил глыбу, которой не было")
end
-- Лента: ответ и руль в одном кадре.
for _, kind in { 7, 8, 9 } do
	for steer = -1, 1 do
		local reel = Tape.new()
		local _, a = Tape.write(reel, 0.016, 0.016, { steer = steer, jump = true, nitro = false, help = kind })
		assert(a.help == kind and a.steer == steer and a.jump and not a.quit, "лента потеряла нажатие")
	end
end
assert(Foe.judge(Foe.HIT - Foe.SWING) == Foe.FACE and Foe.judge(Foe.HIT - Foe.SWING + 0.15) == Foe.SIDE and Foe.judge(Foe.HIT + 0.1) == nil, "окно")
print("ок")
