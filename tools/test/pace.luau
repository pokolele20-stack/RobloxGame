HOURS = 15
-- Симулятор темпа: бот играет заезды подряд, покупает улучшения, открывает яйца.
-- Печатает, на какой минуте игрок доходит до каждой зоны.
local Balance = require("Balance")
local Sim = require("Sim")
local Track = require("Track")
local Zones = require("Zones")
local PetData = require("PetData")
local Eggs = require("Eggs")
local Weather = require("Weather")
local Drill = require("Drill")
local Strike = require("Strike")

math.randomseed(SEED or 7)

local HARD = { block = true, roller = true, swing = true, pulse = true, drop = true }

-- skill 0..1: точность уклонения
local function playRun(stats, skill, seed, done, home, open, calm)
	local s = Sim.new(seed, stats, false, done, home, open, calm)
	local hits, near = 0, 0
	local target, seen = 0, {}
	local calls = CALLS or 0 -- сколько раз за заезд игрок зовёт Большого Бо
	while not s.done and s.t < 400 do
		if s.caught then
			if calls == 0 then break end
			calls -= 1
			Sim.revive(s)
		end
		-- ближайшее препятствие впереди
		local best, eggX = nil, nil
		for index = math.floor(s.d / Track.CHUNK), math.floor((s.d + s.v * 1.2) / Track.CHUNK) do
			for _, it in Sim.chunk(s, index) do
				if it.d > s.d + 2 and it.d < s.d + s.v * 1.1 and not s.taken[it.id] then
					if HARD[it.kind] and (not best or it.d < best.d) then best = it end
					if it.kind == "egg" then eggX = it.x end
				end
			end
		end
		local g, jump = s.giant, false
		if g and not seen[g] then seen[g] = math.random() < skill and 1 or 2 end
		if g and g.t > 0.35 then
			if seen[g] == 1 then
				local b = g.blows[1]
				if g.shape == "wave" then jump = (Strike.span(b, g.t) - s.d) / (s.v + b.run) < 0.3 else target = Strike.free(g, s.x, 1) or target end
			end
		elseif best then
			local key = math.floor(best.d / 8)
			if seen[key] == nil then seen[key] = math.random() < skill end
			if seen[key] then
				-- выбираем свободное место среди препятствий ряда
				local options, row = { -22, -14, -7, 0, 7, 14, 22 }, {}
				for _, it in Sim.chunk(s, math.floor(best.d / Track.CHUNK)) do
					if HARD[it.kind] and math.abs(it.d - best.d) < 6 then table.insert(row, it) end
				end
				local bx, bs = s.x, -1e9
				for _, o in options do
					local clear = 99
					for _, it in row do
						clear = math.min(clear, math.abs(Sim.itemX(it, s.t + (it.d - s.d) / s.v) - o))
					end
					local score = math.min(clear, 11) * 10 - math.abs(o - s.x)
					if score > bs then bx, bs = o, score end
				end
				target = bx
			end
		elseif s.wild and math.random() < 0.9 then target = s.wild.x
		elseif eggX then target = eggX end
		local steer = math.clamp((target - s.x) / 4, -1, 1)
		for _, e in Sim.step(s, 1 / 30, { steer = steer, jump = jump, nitro = s.energy >= 1 and s.lead < 90 }) do
			if e.kind == "crash" or e.kind == "giant_hit" then hits += 1 elseif e.kind == "near" then near += 1 end
		end
	end
	return s, hits, near
end

-- mill: сколько секунд обычного прироста даёт дорожка за секунду. После каждого заезда бот проводит на ней MILL_TIME секунд.
local MILL_TIME = 30
local function simulate(skill, hours, label, mill, quiet)
	local print = if quiet then function() end else print
	local opened = {}
	local speed, coins, rebirths, tread = 0, 0, 0, 1
	local up = {}
	local pets = { { s = "frost_jerboa", m = "normal", x = 0 } }
	local pity, owned, hatched, species, wilds, wildDone, lastWindow = { 0, 0, 0 }, { sled_start = true }, 0, {}, 0, {}, -1
	-- Ступени на своём счётчике случайностей: тот же SEED даёт те же броски при любой таблице ступеней.
	local dice = (SEED or 7) * 7919 + 13
	local function give(id, m, luck)
		dice = (dice * 48271) % 2147483647
		table.insert(pets, { s = id, m = m, x = 0, g = Eggs.tier(dice / 2147483647, luck) })
		species[id] = true
	end
	local t, runs, best = 0, 0, 0
	local reached = {}
	local nests = {}
	local lastZone = 1
	local longest, runTime, drills = 0, 0, 0
	local open, shut, from, long, short = 1, {}, {}, {}, {} -- открытые миры, заезды до закрытых ворот, по мирам: заездов, секунд, самый короткий
	local function team()
		table.sort(pets, function(a, b) return PetData.power(a.s, a.m, a.x, a.g) > PetData.power(b.s, b.m, b.x, b.g) end)
		local out = {}
		for i = 1, math.min(#pets, Balance.teamSlots(rebirths, false)) do out[i] = pets[i] end
		return out
	end
	while t < hours * 3600 do
		local window = math.floor(t / Balance.WINDOW)
		local w = Weather.of(window * 10 + 777770)
		if window ~= lastWindow then lastWindow, wildDone = window, {} end
		local crew = team()
		local rate = Balance.trainRate(Balance.teamPower(crew), tread, rebirths) * w.train
		local stats = Balance.runStats(speed, up, Balance.bestSled(owned))
		Balance.perks(stats, crew)
		local seed = (window * 10 + 777770) * 7 + 13
		local s, hits = playRun(stats, skill, seed, wildDone, Zones.from(speed, best), open, runs < 1)
		for _, zone in s.got do
			table.insert(wildDone, zone)
			wilds += 1
			give(Track.wild(seed)[zone].pet, Eggs.mutation(math.random(), w.luck * w.mutation), w.luck)
		end
		for _, pet in crew do pet.x += s.t * Balance.RUN_TRAIN + 22 end
		-- Тренировка вдвоём: каждый зверь упряжки раз на трассу, 35 с тяги и 8 с на переходы, остальные тем временем на дорожках.
		for _, pet in (if DRILL == false then {} else crew) do
			if PetData.level(pet.x) < PetData.MAX_LEVEL and pet.t ~= window then
				pet.t = window
				for _ = 1, 100 do pet.x += Drill.xp(PetData.level(pet.x)) end
				for _, other in crew do other.x += 35 * Balance.RUN_TRAIN + 8 end
				t += 43
				speed += rate * (35 * Balance.RUN_TRAIN + 8)
				drills += 1
			end
		end
		if mill then
			for _, pet in crew do pet.x += MILL_TIME * Balance.MILL_TRAIN end
			t += MILL_TIME
			speed += rate * MILL_TIME * mill
		end
		runs += 1
		runTime += s.t
		shut[s.home] = (shut[s.home] or 0) + (if s.done then 1 else 0)
		from[s.home], long[s.home], short[s.home] = (from[s.home] or 0) + 1, (long[s.home] or 0) + s.t, math.min(short[s.home] or 999, s.t)
		if VERBOSE and from[s.home] <= 3 then print(string.format("  %-8s   заезд %d из мира %s: %.0f с, %.0f м%s", label, runs, Zones.list[s.home].id, s.t, s.d - s.from, (if s.done then ", ворота" else "") .. string.format(", крейсер %.0f", stats.cruise))) end
		best = math.max(best, s.d)
		t += s.t + 22 -- 22 с на базе между заездами
		speed += rate * (s.t * Balance.RUN_TRAIN + 22)
		coins += (Balance.distanceCoins(s.d, s.from) + s.coins * (1 + stats.coins)) * Balance.rebirthMult(rebirths) * w.coins
		while Zones.ready(speed) > open do
			open += 1
			opened[open] = t / 60
			print(string.format("  %-8s   мир %s открыт на %.1f мин, заезд %d", label, Zones.list[open].id, t / 60, runs))
		end
		local z = Zones.indexAt(s.d)
		for i = 1, z do
			if not reached[i] then
				reached[i] = t
				print(string.format("  %-8s зона %d (%s): %6.1f мин, заезд %d, скорость %.3g, перерождений %d, дорожка %d, монет %.3g", label, i, Zones.list[i].id, t / 60, runs, speed, rebirths, tread, coins))
			end
		end
		-- яйца
		for i = 1, math.min(#s.eggs, stats.basket) do
			if #nests < 3 then
				local zoneOfEgg = Zones.indexAt(math.floor(s.eggs[#s.eggs - i + 1] / 1000) * Track.CHUNK + 100)
				table.insert(nests, { zone = zoneOfEgg, at = t + Eggs.eggs[Eggs.forZone(zoneOfEgg)].seconds })
			end
		end
		for i = #nests, 1, -1 do
			if nests[i].at <= t then
				hatched += 1
				local least = 0
				for k, row in Balance.PITY do
					pity[k] += 1
					if pity[k] >= row.every then least = math.max(least, row.rarity) end
				end
				local id = Eggs.species(Eggs.eggs[Eggs.forZone(nests[i].zone)], w.luck, math.random(), least)
				if hatched == 1 then id = "snow_markhor" end
				for k, row in Balance.PITY do
					if PetData.pets[id].rarity >= row.rarity then pity[k] = 0 end
				end
				give(id, Eggs.mutation(math.random(), w.luck * w.mutation), w.luck)
				table.remove(nests, i)
			end
		end
		-- покупки
		for _, sled in Balance.sledList do
			if sled.cost and not owned[sled.id] and Zones.indexAt(best) >= sled.zone and coins >= sled.cost then
				coins -= sled.cost
				owned[sled.id] = true
				print(string.format("  %-8s   %s на %.1f мин", label, sled.id, t / 60))
			end
		end
		while Balance.treadmills[tread + 1] and coins >= Balance.treadmills[tread + 1].cost do
			tread += 1
			print(string.format("  %-8s   дорожка %d на %.1f мин", label, tread, t / 60))
			coins -= Balance.treadmills[tread].cost
		end
		for _, id in Balance.UPGRADE_ORDER do
			local lvl = up[id] or 0
			if lvl < Balance.upgrades[id].max and Balance.upgradeCost(id, lvl) < coins * 0.4 then
				coins -= Balance.upgradeCost(id, lvl)
				up[id] = lvl + 1
			end
		end
		if speed >= Balance.rebirthNeed(rebirths) then
			rebirths += 1
			speed, coins = 0, 0
			if rebirths <= 12 then print(string.format("  %-8s   перерождение %d на %.1f мин", label, rebirths, t / 60)) end
		end
	end
	local kinds, top = 0, 0
	for _ in species do kinds += 1 end
	for _, pet in pets do top = math.max(top, PetData.level(pet.x)) end
	print(string.format("  тренировок вдвоём %d", drills))
	for i, n in from do print(string.format("  из мира %s: заездов %d, средний %.0f с, самый короткий %.0f с, до закрытых ворот %d%%", Zones.list[i].id, n, long[i] / n, short[i], shut[i] / n * 100)) end
	print(string.format("  диких поймано %d, видов %d, яиц %d, лучший уровень %d", wilds, kinds, hatched, top))
	print(string.format("%s: заездов %d, средний %.0f с, лучший %.0f studs, перерождений %d, петов %d, runners %d", label, runs, runTime / runs, best, rebirths, #pets, up.runners or 0))
	return opened
end

for _, k in { 0.6, 0.85, 0.97 } do
	local s, h = playRun(Balance.runStats(0, {}, Balance.sledList[1]), k, 5)
	print(string.format("первый заезд, точность %.2f: %.0f с, %.0f studs, ударов %d, яиц %d, монет %d+%d", k, s.t, s.d, h, #s.eggs, s.coins, Balance.distanceCoins(s.d)))
end
simulate(0.8, HOURS or 3, "средний")

-- Игра на дорожке: не открывает ли она миры слишком быстро. Обычный игрок получает на ней ×1,75 стояния, идеальный ×2,9 (tools/test/mill.luau).
if COMPARE ~= false then
	local ways = { { "без дорожки", nil }, { "стоит на дорожке", 2 }, { "играет обычно", 2 * 1.75 }, { "играет идеально", 2 * 2.9 } }
	local sum, seeds = {}, { 7, 11, 23, 42, 77 }
	for i, way in ways do
		sum[i] = {}
		for _, seed in seeds do
			math.randomseed(seed)
			for world, at in simulate(0.8, 6, "", way[2], true) do sum[i][world] = (sum[i][world] or 0) + at / #seeds end
		end
	end
	for world = 2, 5 do
		local row = {}
		for i, way in ways do table.insert(row, string.format("%s %.0f мин (%+.0f%%)", way[1], sum[i][world], (sum[2][world] / sum[i][world] - 1) * 100)) end
		print("мир " .. Zones.list[world].id .. ": " .. table.concat(row, ", "))
	end
end
