-- Спасение: правила Sim.revive и на сколько дальше уезжает игрок после одного зова на пяти уровнях скорости.
local Balance = require("Balance")
local Sim = require("Sim")
local Track = require("Track")
local Zones = require("Zones")

local HARD = { block = true, roller = true, swing = true, pulse = true, drop = true }
-- Живой игрок: видит ряд за секунду с небольшим и объезжает его в четырёх случаях из пяти.
local function steer(s, seen)
	local best
	for index = math.floor(s.d / Track.CHUNK), math.floor((s.d + s.v * 1.1) / Track.CHUNK) do
		for _, it in Sim.chunk(s, index) do
			if HARD[it.kind] and it.d > s.d + 2 and it.d < s.d + s.v * 1.1 and not s.taken[it.id] and (not best or it.d < best.d) then best = it end
		end
	end
	if not best then return seen.x or 0 end
	local key = math.floor(best.d / 8)
	if seen[key] == nil then seen[key] = math.random() < 0.8 end
	if not seen[key] then return s.x end
	local bx, bs = s.x, -1e9
	for o = -22, 22, 4 do
		local clear = 99
		for _, it in Sim.chunk(s, math.floor(best.d / Track.CHUNK)) do
			if HARD[it.kind] and math.abs(it.d - best.d) < 6 then clear = math.min(clear, math.abs(Sim.itemX(it, s.t + (it.d - s.d) / s.v) - o)) end
		end
		local score = math.min(clear, 11) * 10 - math.abs(o - s.x)
		if score > bs then bx, bs = o, score end
	end
	seen.x = bx
	return bx
end

local bad = 0
local function check(ok, what, ...) if not ok then bad += 1 print("ОШИБКА", what, ...) end end

local function ride(speed, seed, revives)
	math.randomseed(seed)
	local s = Sim.new(seed, Balance.runStats(speed, {}, Balance.sledList[1]), false)
	local seen, left, saved = {}, revives, nil
	while s.t < 900 do
		if s.caught then
			if left == 0 then break end
			left -= 1
			Sim.revive(s)
			saved = { t = s.t, d = s.d, zone = s.zone, hits = 0 }
			for index = math.floor(s.d / Track.CHUNK), math.floor((s.d + 180) / Track.CHUNK) do
				for _, it in Sim.chunk(s, index) do
					if HARD[it.kind] and it.d > s.d and it.d < s.d + 180 then check(s.taken[it.id], "препятствие осталось", speed, seed, it.d - s.d) end
				end
			end
			for index = math.max(0, math.floor((s.d - 170) / Track.CHUNK)), math.floor((s.d + 300) / Track.CHUNK) do
				for _, it in Sim.chunk(s, index) do
					if it.kind == "ramp" and it.d > s.d - 170 and it.d < s.d + 300 then check(s.taken[it.id], "трамплин остался", speed, seed, it.d - s.d) end
					if it.kind == "gap" and it.d > s.d - 170 and it.d < s.d + 300 then check(s.taken[it.id], "пропасть осталась", speed, seed, it.d - s.d) end
				end
			end
			check(s.v >= s.stats.cruise * 1.5 - 0.01, "скорость не рывковая", s.v, s.stats.cruise)
		end
		local lead = s.lead
		local events = Sim.step(s, 1 / 60, { steer = math.clamp((steer(s, seen) - s.x) / 4, -1, 1), jump = false, nitro = s.energy >= 1 and s.lead < 90 })
		if saved then
			local past = s.t - saved.t
			for _, e in events do if e.kind == "crash" or e.kind == "shield" then check(past >= 3, "удар в первые 3 с", past) end end
			-- Граница мира остаток не сжигает: в новом мире правило то же.
			if past < 9.9 then
				check(s.lead >= lead - 1e-6, "хранитель приблизился на", past, "с")
			elseif past > 10.1 then
				check(s.held == 0, "держат дольше 10 с", past)
				saved = nil
			end
		end
	end
	return s.d, s.t
end

for _, speed in { 0, 4e3, 1e5, 3e6, 1e9 } do
	local was, now, far, time, border = 0, 0, 0, 0, 0
	local N = 40
	local gains = {}
	for seed = 1, N do
		local a, ta = ride(speed, seed * 7 + 13, 0)
		local b, tb = ride(speed, seed * 7 + 13, 1)
		was += a / N now += b / N time += (tb - ta) / N
		table.insert(gains, b - a)
		if Zones.indexAt(b) > Zones.indexAt(a) then border += 1 end
	end
	table.sort(gains)
	print(string.format("скорость %7.0e: крейсер %3.0f, без Бо %6.0f, с одним зовом %6.0f, дальше на %5.0f (от %.0f до %.0f), это %2.0f%% заезда и %4.1f с, в следующий мир переехал %d из %d",
		speed, Balance.cruise(speed, 0), was, now, now - was, gains[4], gains[N - 3], (now - was) / was * 100, time, border, N))
end

-- Граница мира: один зов у ворот не хуже, чем посреди мира. Скорость такая, что хранитель у границы чуть быстрее саней.
local function gain(speed, seed, at)
	math.randomseed(seed)
	local s = Sim.new(seed, Balance.runStats(speed, {}, Balance.sledList[1]), false)
	s.d, s.zone, s.t, s.v, s.lead, s.caught = at, Zones.indexAt(at), 60, s.stats.cruise, 0, true
	Sim.revive(s)
	local seen = {}
	while s.t < 900 and not s.caught do
		Sim.step(s, 1 / 60, { steer = math.clamp((steer(s, seen) - s.x) / 4, -1, 1), jump = false, nitro = s.energy >= 1 and s.lead < 90 })
	end
	return s.d - at
end
local edge, middle = 0, 0
for w = 2, 8 do
	local line, speed = Zones.list[w].start, 0
	for e = 0, 15, 0.1 do if Balance.cruise(10 ^ e, 0) * 1.06 < Balance.yetiPace(line) then speed = 10 ^ e end end
	local got = {}
	for i, off in { -1200, -200, 5, 1200 } do
		local sum = 0
		for seed = 1, 16 do sum += gain(speed, seed * 7 + 13, line + off) / 16 end
		got[i] = sum
	end
	middle += (got[1] + got[4]) / 2 edge += (got[2] + got[3]) / 2
	print(string.format("граница мира %d: за 1200 до неё %.0f, за 200 до неё %.0f, сразу за ней %.0f, 1200 за ней %.0f", w, table.unpack(got)))
end
print(string.format("у границы один зов даёт %.0f%% от того, что вдали от неё", edge / middle * 100))
check(edge > middle * 0.9, "у границы мира спасение даёт меньше", edge / middle)
print("нарушений правил", bad)
assert(bad == 0)
