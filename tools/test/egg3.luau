-- Горячее яйцо: где появляется, сколько его везут, как часто оно выскальзывает и чем кончается. bash out/pure.sh egg3 или tools/test/bundle.py
local Balance, Sim, Track, Zones, Hills, Egg3, Pilot, Tape, Strike = require("Balance"), require("Sim"), require("Track"), require("Zones"), require("Hills"), require("Egg3"), require("Pilot"), require("Tape"), require("Strike")
local Lesson = require("Lesson")
math.randomseed(5)
local STATS = {}
for w, z in Zones.list do
	STATS[w] = Balance.runStats(math.max(z.need or 0, 300) * 60, {}, Balance.sleds.sled_start)
end

-- skill: ловкость каюра, grab: доля пойманных, careful: видит, что везёт яйцо, и зря не дёргается.
local function ride(w, seed, skill, grab, careful, spec, learn)
	local s = Sim.new(seed, STATS[w], false, {}, w, nil, false, learn)
	Egg3.begin(s, spec, Sim.clear)
	local seen, target, log, due = {}, 0, {}, nil
	local blocked = false
	while not s.done and not s.caught and s.t < 200 and not log.over do
		local to, jump, duck, idle = Pilot.read(s, seen, skill)
		local g, egg = s.giant, s.egg3
		if g and not seen[g] then seen[g] = math.random() < skill and 1 or 2 end
		if g and g.t > 0.35 then
			if seen[g] == 1 then
				local to
				to, jump, duck = Strike.play(g, s.d, s.x, s.v)
				target = to or target
			end
		elseif egg and egg.mode == "roll" then target = egg.spec.lane * Balance.LANE jump = false
		else target = to end
		local help = nil
		if due and s.t >= due.at then help, due = due.kind, nil end
		local input = { steer = Sim.toward(s, target), jump = jump, duck = duck, nitro = s.energy >= 1 and s.lead < 90 and not (careful and egg), help = help }
		if egg and egg.mode == "hatch" then
			for _, item in Sim.chunk(s, s.d // Track.CHUNK) do
				if not s.taken[item.id] and item.d > s.d and item.d < s.d + 60 and item.kind ~= "coin" and item.kind ~= "egg" and item.kind ~= "power" and item.kind ~= "boost" then blocked = true end
			end
		end
		for _, e in Sim.step(s, 1 / 60, input) do
			if string.sub(e.kind, 1, 4) == "egg_" then
				log[e.kind] = (log[e.kind] or 0) + 1
				log[e.kind .. "_t"] = s.t
				if e.kind == "egg_roll" then assert(not s.lesson and not (s.plans[1] and s.plans[1].from < spec.goal), "яйцо покатилось в урок") end
				if e.kind == "egg_out" then due = { at = s.t + 1.6 + math.random() * 0.8, kind = if math.random() < grab then 5 else 6 }
				elseif e.kind ~= "egg_roll" and e.kind ~= "egg_got" and e.kind ~= "egg_catch" and e.kind ~= "egg_hatch" then log.over = true end
			elseif e.kind == "lesson" then
				log.lessons = (log.lessons or 0) + 1
				assert(not s.egg3, "урок начался при яйце")
			elseif e.kind == "zone" and egg and egg.mode == "hatch" then log.gate = true
			end
		end
	end
	return s, log, blocked
end

print("мир | место нашлось | до ворот | появится, с | везти, с | подхвачено | выскользнуло за дорогу | довезли при ловле 80%")
for w = 1, 8 do
	local n, found, gate, at, trip = 200, 0, 0, 0, 0
	local got, outs, hatched, rides, lost, caught = 0, 0, 0, 0, 0, 0
	local v = STATS[w].cruise
	for i = 1, n do
		local seed = i * 7919 + w
		local spec = Egg3.place(seed, w, nil, v, math.random)
		if spec then
			found += 1
			gate += if spec.gate then 1 else 0
			at += (spec.at - Balance.startAt(w)) / v trip += (spec.goal - spec.at) / v - Egg3.ROLL
			assert(not Hills.over(spec.goal, spec.goal + v * Egg3.FILM) and not Hills.over(spec.at, spec.at + v * Egg3.ROLL), "яйцо на горке")
			local next = Zones.list[Zones.indexAt(spec.at) + 1]
			assert(not next or spec.goal + v * Egg3.FILM < next.start, "вылупление в воротах")
			if i <= 60 then
				rides += 1
				local s, log, blocked = ride(w, seed, 0.85, 0.8, true, spec)
				assert(not blocked, "во время вылупления на дороге препятствие")
				assert(not log.gate, "ворота посреди вылупления")
				got += log.egg_got or 0 outs += log.egg_out or 0 hatched += log.egg_done or 0 lost += log.egg_lost or 0 caught += if s.caught then 1 else 0
				if log.egg_hatch and log.egg_done then assert(math.abs(log.egg_done_t - log.egg_hatch_t - Egg3.FILM) < 0.1, "длина сцены") end
			end
		end
	end
	print(string.format("%d | %d%% | %d%% | %.0f | %.0f | %d%% | %.1f | %d%% (упустил %d%%, поймали %d%%) ход %.0f", w, found / n * 100, gate / found * 100, at / found, trip / found, got / rides * 100, outs / got, hatched / rides * 100, lost / rides * 100, caught / rides * 100, v))
end

-- Правила по одному
local function fresh()
	local s = Sim.new(77, STATS[2], false, {}, 2, nil, true)
	s.d += 400
	s.egg3 = { spec = { zone = 2, lane = 0, side = 1, at = 0, goal = s.d + 1e5, gate = false }, mode = "hold", t = 0, gap = 0, shake = 0, safe = 0, outs = 0, way = 0 }
	Sim.clear(s, { 0, 9000 }) Sim.clear(s, { 0, 9000 }, "road")
	return s
end
local function step(s, input, secs)
	local kinds = {}
	for _ = 1, math.max(1, math.floor((secs or 0) * 60)) do
		for _, e in Sim.step(s, 1 / 60, input) do kinds[e.kind] = true end
		input = { steer = 0, jump = false, nitro = false }
	end
	return kinds
end
local none = { steer = 0, jump = false, nitro = false }
local s = fresh()
assert(not step(s, { steer = 1, jump = false, nitro = false }, 3).egg_out, "одна спокойная смена полосы не выбивает")
s = fresh() step(s, { steer = 1, jump = false, nitro = false }, 0.4)
local e = step(s, { steer = -1, jump = false, nitro = false }) assert(e.egg_out and not e.swerve, "две подряд выбивают, друг из саней не летит")
assert(s.egg3.mode == "air") step(s, { steer = 0, jump = false, nitro = false, help = 5 }) assert(s.egg3.mode == "hold" and s.egg3.safe > 1, "поймал")
s = fresh() assert(step(s, { steer = 0, jump = true, nitro = false }, 1).egg_out, "прыжок выбивает") assert(step(s, none, Egg3.LIMIT).egg_lost and not s.egg3, "никто не нажал: потеряно")
s = fresh() step(s, { steer = 0, jump = true, nitro = false }, 1) assert(step(s, { steer = 0, jump = false, nitro = false, help = 6 }).egg_lost, "упустил")
s = fresh() step(s, { steer = 0, jump = false, nitro = false, help = 5 }) assert(s.egg3.mode == "hold" and s.egg3.safe == 0, "ловить нечего: нажатие ничего не даёт")
s = fresh() local e4 = step(s, { steer = 0, jump = false, nitro = false, help = 4 }) assert(e4.leap and e4.egg_gone and not s.egg3, "друг спрыгнул: яйца нет")
s = fresh() s.egg3.spec.tow = true e4 = step(s, { steer = 0, jump = false, nitro = false, help = 4 }) assert(e4.leap and not e4.egg_gone and s.egg3.mode == "hold", "везёт третий: друг спрыгнул, яйцо едет")
step(s, { steer = 0, jump = false, nitro = false, help = 9 }) assert(s.egg3, "и когда друга просто нет") step(s, { steer = 0, jump = false, nitro = false, help = 6 }) assert(not s.egg3, "третьего нет: яйца нет")
s = fresh() s.lead = -5 s.held = 0 assert(step(s, none).caught and not s.egg3, "поймали: яйца нет")
s = fresh() s.egg3.spec.goal = s.d + 1 s.nitro = 1 s.energy = 0 e = step(s, none, 0.1) assert(e.egg_hatch and s.nitro == 0 and s.energy > 0.3 and s.ghost > 4, "вылупление")
local lane = s.lane step(s, { steer = 1, jump = true, nitro = true }) assert(s.lane == lane and not s.air and s.nitro == 0, "руль отдан сцене") assert(step(s, none, Egg3.FILM).egg_done and not s.egg3)
-- Кто едет один, яйца не видит, и правила его заезда прежние
local a = Sim.new(77, STATS[2], false, {}, 2) for _ = 1, 3000 do Sim.step(a, 1 / 60, { steer = 0, jump = false, nitro = false }) assert(a.egg3 == nil and a.egg3at == nil) end
-- Лента несёт обе новые отметки
local reel = Tape.new()
for k = 1, 6 do local _, input = Tape.write(reel, 0.016, 0.016, { steer = 0, jump = true, nitro = false, duck = true, help = k }) assert(input.help == k and input.duck and input.jump and not input.quit, "лента: " .. k) end
local _, q = Tape.write(reel, 0.016, 0.016, { steer = 0, jump = false, nitro = false, quit = true }) assert(q.quit and not q.help)
-- Новичок: уроки и яйцо делят дорогу, но не встречаются
local rolls, taught = 0, 0
for w = 1, 8 do
	for i = 1, 40 do
		local seed = i * 131 + w
		local spec = Egg3.place(seed, w, nil, STATS[w].cruise, math.random)
		if spec then
			local _, log = ride(w, seed, 0.9, 0.8, true, spec, Lesson.left({}, {}))
			rolls += if log.egg_roll then 1 else 0 taught += log.lessons or 0
		end
	end
end
print("новички: яиц", rolls, "уроков до конца пути яйца", taught)
assert(rolls > 160 and taught > 200) -- половина заездов новичка: место находится в двух третях, часть ловят раньше
print("правила: всё сошлось")
