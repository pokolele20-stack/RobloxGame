-- Великаны: каждая форма удара на пяти скоростях. Кто едет: быстрый бот, бот с задержкой 0,35 с, сани без руля.
-- Проверяет: от предупреждения до удара 1,5–1,9 с, увернуться можно с любого края, вокруг пусто, поймать сразу после удара нельзя.
local Balance, Sim, Track, Zones, Strike = require("Balance"), require("Sim"), require("Track"), require("Zones"), require("Strike")
for zone in Zones.list do Strike.AWAKE[zone] = true end -- проверяем все восемь форм, даже если великана ещё не слепили
local SPEEDS = { 45, 70, 110, 150, 230 }
local TRIES = 60
local HARD = { block = true, roller = true, swing = true, pulse = true, drop = true, mud = true, bounce = true, gap = true }
local fails = 0
local function check(ok, text) if not ok then fails += 1 if fails < 12 then print("ОШИБКА", text) end end end

-- Одна встреча. late: на сколько бот видит позже, nil: руля нет. x: откуда едет.
local function meet(seed, spot, v, late, x, dt, edge)
	local s = Sim.new(seed, { speed = 0, force = v, cruise = v, shields = 0, magnet = 0, nitro = 1, basket = 1, coins = 0 }, false, { 1, 2, 3, 4, 5, 6, 7, 8 }, spot.zone)
	local reach = v * Strike.WARN
	s.giantNext, s.d, s.v, s.x, s.lead, s.ghost, s.zone = spot.id, spot.d - reach - v * 0.5, v, x, 150, 0, Zones.indexAt(spot.d - reach - v * 0.5)
	Sim.clear(s, { 50, v * 0.5 + reach + 40 }) -- сюда же попадают препятствия до места: здесь проверяется только великан
	s.lane = x // 18
	local out, warned, first, hitAt = nil, nil, nil, nil
	while s.t < 8 do
		local steer, jump = 0, false
		local g = s.giant
		if late and g and g.t > late then
			if g.shape == "wave" then
				-- Прыжок: волна дойдёт примерно через треть секунды.
				local a = Strike.span(g.blows[1], g.t)
				jump = (a - s.d) / (s.v + g.blows[1].run) < 0.3 and not s.air
			elseif g.shape == "wind" then
				steer = Sim.toward(s, if g.blows[1].x < -1 then 18 else 18)
			else
				local to = Strike.free(g, s.x, 1)
				if to then steer = Sim.toward(s, to) end
			end
		end
		s.lead = math.max(s.lead, 60)
		for _, e in Sim.step(s, dt, { steer = steer, jump = jump, nitro = false }) do
			if e.kind == "giant" then warned = s.t
				-- Удар приходится туда, где сани будут через WARN.
				for _, blow in s.giant.blows do
					if blow.kind == "hit" and not first then first = blow end
				end
				local free = Strike.free(s.giant, edge or 0, 1)
				check(free or s.giant.shape == "wave", `{s.giant.shape}: свободного места нет, зерно {seed}`)
			elseif e.kind == "giant_hit" then hitAt = s.t s.lead = 5 check(s.t - warned > Strike.WARN - 0.4, `{Strike.SHAPE[spot.zone]}: удар через {s.t - warned} с`)
			elseif e.kind == "giant_end" then out = e.value
			elseif e.kind == "giant_skip" then return nil
			elseif e.kind == "caught" then check(hitAt and s.t - hitAt > 1, `{Strike.SHAPE[spot.zone]}: пойман через {hitAt and s.t - hitAt} с после удара`) s.caught = false s.lead = 60 end
		end
		if out then break end
	end
	if first then check(first.at >= 1.5 and first.at <= 1.9, "предупреждение " .. first.at) end
	return out
end

local rate = {} -- форма, водитель -> увернулся, встреч
for zone = 1, 8 do
	local shape, row = Strike.SHAPE[zone], {}
	for vi, v in SPEEDS do
		for who, late in { fast = 0, slow = 0.35, none = false } do
			local good, all, near, tried = 0, 0, 0, 0
			for n = 1, TRIES * 2 do
				local seed = n * 70 + 13
				local spots = {}
				for _, spot in Track.giantsOf(seed) do if spot.zone == zone and spot.d > Zones.list[zone].start + v * 6 then table.insert(spots, spot) end end
				if #spots == 0 or tried == TRIES then continue end
				tried += 1
				local spot = spots[1 + n % math.min(#spots, 4)]
				local x = (n % 3 - 1) * 18
				local out = meet(seed, spot, v, late or nil, x, 1 / (30 + n % 3 * 30), x)
				if out then all += 1 if out > 0 then good += 1 end if out == 2 then near += 1 end end
			end
			check(tried > 40 and all > tried * 0.9, `{shape} {v}: встреч {all} из {tried}`)
			rate[who] = rate[who] or { 0, 0, 0 }
			rate[who][1] += good rate[who][2] += all rate[who][3] += near
			row[who] = (row[who] or "") .. string.format("%5d%%", good / math.max(1, all) * 100)
			if who == "fast" then check(good == all, `{shape} {v}: быстрый бот увернулся {good} из {all}`)
			elseif who == "slow" then check(good >= all * 0.9, `{shape} {v}: бот с задержкой увернулся {good} из {all}`) end
		end
	end
	print(string.format("%-6s 0 с %s | 0,35 с %s | без руля %s", shape, row.fast, row.slow, row.none))
end
for who, r in rate do print(string.format("%s: увернулся %.0f%%, из них рядом %.0f%%", who, r[1] / r[2] * 100, r[3] / r[1] * 100)) end
local still = rate.none[1] / rate.none[2]
check(still > 0.35 and still < 0.65, "без руля увернулся " .. still)

-- Места: не меньше двух на мир, рядом ни стен, ни пропастей, ни дикого зверя.
local apart, least = {}, 1e9
for n = 1, 300 do
	local seed, count, prev = n * 70 + 13, {}, nil
	for _, spot in Track.giantsOf(seed) do
		if spot.d > 110000 then break end
		count[spot.zone] = (count[spot.zone] or 0) + 1
		if prev and prev.zone == spot.zone then table.insert(apart, spot.d - prev.d) end
		prev = spot
		check(spot.d - Zones.list[spot.zone].start > 4 * Balance.paceAt(spot.d), "рядом с границей " .. spot.d)
		local a, b = Strike.room(spot)
		for _, w in Track.wildOf(seed) do check(w.pet == "" or b < w.d - 90 or a > w.d + 380, "рядом дикий зверь " .. spot.d) end
		if n < 40 then
			for index = math.floor(a / Track.CHUNK), math.floor(b / Track.CHUNK) do
				for _, it in Track.chunk(seed, index) do
					local long = if it.kind == "gap" then it.move else 0
					if HARD[it.kind] and it.d + long > a and it.d < b then check(false, `{it.kind} на {it.d} у великана {spot.d}, зерно {seed}`) end
				end
			end
		end
	end
	for zone = 1, 8 do least = math.min(least, count[zone] or 0) end
end
table.sort(apart)
-- В миг предупреждения с дороги не пропадает ничего, что игрок хотел бы подобрать. Поймали посреди удара: встреча закрыта, после спасения её нет, повтор по ленте такой же.
local gone, held = 0, 0
for n = 1, 60 do
	local seed = n * 70 + 13
	for vi, v in { 50, 110, 230 } do
		local all = Track.giantsOf(seed)
		for _, spot in { all[1 + n % #all], all[1 + (n * 3 + vi) % #all] } do
			local s = Sim.new(seed, { speed = 0, force = v, cruise = v, shields = 0, magnet = 0, nitro = 1, basket = 1, coins = 0 }, false, { 1, 2, 3, 4, 5, 6, 7, 8 }, spot.zone)
			s.giantNext, s.d, s.v, s.zone, s.ghost = spot.id, spot.d - v * 2, v, Zones.indexAt(spot.d - v * 2), 0
			while s.t < 6 do
				s.lead = if s.giant and s.giant.t > 0.3 + n % 5 * 0.4 then -1 else 80
				local was, live = table.clone(s.taken), false
				for _, e in Sim.step(s, 1 / 60, { steer = 0, jump = false, nitro = false }) do
					if e.kind == "giant" then
						live = true
					elseif e.kind == "caught" then
						held += 1
						check(s.giant == nil, "поймали, а великан остался")
					end
				end
				if live then
					for id in s.taken do if not was[id] then for _, list in s.chunks do for _, it in list do
						if it.id == id and (it.kind == "power" or it.kind == "egg" or it.kind == "boost" or it.kind == "coin") and it.d > s.d + 8 then gone += 1 check(false, `пропал {it.kind} на {it.d - spot.d} от удара, скорость {v}`) end
					end end end end
				end
				if s.caught then
					local _, back = nil, Sim.step(s, 1 / 60, { steer = 0, jump = false, nitro = false, revive = true })
					for _, e in back do check(string.sub(e.kind, 1, 5) ~= "giant", "после спасения удар продолжился") end
					check(not s.caught and s.giant == nil, "после спасения великан вернулся")
					break
				end
			end
		end
	end
end
print(`пропало подарков {gone}, поймано посреди удара {held}`)
check(held > 200, "поймано мало")
print(`встреч на мир не меньше {least}, между ними обычно {apart[#apart // 2]} studs, от {apart[1]} до {apart[#apart]}`)
check(least >= 2, "мало встреч")
-- Новичок и первая погоня.
for _, o in { { true, false }, { false, true } } do
	local s = Sim.new(83, Balance.runStats(1e4, {}, Balance.sledList[1]), o[1], nil, nil, nil, o[2])
	while s.t < 60 do s.lead = 100 for _, e in Sim.step(s, 1 / 30, { steer = 0, jump = false, nitro = false }) do check(string.sub(e.kind, 1, 5) ~= "giant", "великан у новичка") end if s.done then break end end
end
print(if fails == 0 then "ВСЁ ПРОШЛО" else "ОШИБОК " .. fails)
assert(fails == 0, "великаны")
