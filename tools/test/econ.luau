-- Полный симулятор хозяйства: заезды настоящей физикой + лавка, посылки, дела, Путь каюра, событие йети, дикие звери, слияния, зелья, АФК и офлайн.
local Egg3 = require("Egg3")
local Balance, Sim, Track, Zones, PetData, Eggs, Weather, Drill, Strike, Pilot, Journey, QuestPool, Merchant = require("Balance"), require("Sim"), require("Track"), require("Zones"), require("PetData"), require("Eggs"), require("Weather"), require("Drill"), require("Strike"), require("Pilot"), require("Journey"), require("QuestPool"), require("Merchant")
if TUNE then TUNE(Balance, Zones, Eggs) end
local Fork, Ask = require("Fork"), require("Ask")
if ASK then Fork.ASK = ASK ~= "old" end -- дорога с вопросом: "old" её нет, "coin" всегда мимо неё к монетам, "ask" всегда на неё
-- Двор: BUILD = "none" бонусов нет вовсе, "start" стоит только готовый двор, "best" ставит то, что даёт больше за ящик, "any" что попало.
local Decor = require("Decor")
BUILD = BUILD or "start"
local LUCKIES, INCOME = 0, 0
local function playRun(stats, skill, seed, done, home, open, calm, hot)
	local s = Sim.new(seed, stats, false, done, home, open, calm)
	if hot then Egg3.begin(s, hot, Sim.clear) end
	local due, hatched = nil, false
	local seen, target = {}, 0
	while not s.done and not s.caught and s.t < 400 do
		local to, jump, duck, idle = Pilot.read(s, seen, skill)
		local g = s.giant
		if g and not seen[g] then seen[g] = math.random() < skill and 1 or 2 end
		if g and g.t > 0.35 then
			if seen[g] == 1 then
				local to
				to, jump, duck = Strike.play(g, s.d, s.x, s.v)
				target = to or target
			end
		elseif s.wild and idle and math.random() < 0.9 then target = s.wild.x
		else target = to end
		if s.egg3 and s.egg3.mode == "roll" then target = s.egg3.spec.lane * Balance.LANE end
		local help = nil
		if ASK and ASK ~= "old" and not s.giant then
			local f = Track.forkOver(seed, s.d, s.d + s.v * 1.2)
			if f and f.ask and s.d < f.at and s.d > f.at - s.v * 1.1 then target = (if ASK == "ask" then f.ask else -f.ask) * 18 end
			if s.ask and not s.ask.what then help = Ask.MARK + Ask.roll(math.random()) end
		end
		if due and s.t > due then help, due = if math.random() < (HOT.grab or 0.85) then 5 else 6, nil end
		for _, e in Sim.step(s, 1 / 30, { steer = Sim.toward(s, target), jump = jump, duck = duck, nitro = s.energy >= 1 and s.lead < 90, help = help }) do
			if e.kind == "egg_out" then due = s.t + 2 elseif e.kind == "egg_done" then hatched = true end
		end
	end
	return s, hatched
end
local SKIP = nil
local POTION = { potion_speed = "speed", potion_coins = "coins", potion_luck = "luck" }

function simulate(who, seed, hours, pass, log)
	math.randomseed(seed)
	local skill = 0.8
	local speed, coins, rebirths, tread, best, open = 0, 100, 0, 1, 0, 1
	local up, owned, pets, bag, nests, boosts = {}, { sled_start = true }, {}, {}, {}, {}
	local pity, index, species, hatched = { 0, 0, 0 }, {}, {}, 0
	local t, gone, runs, ridden = 60, 0, 0, 0 -- t: минуты за игрой. gone: сколько времени прошло без игрока
	local session, gifts = 0, {}
	local hotDay, hotSeen = 0, 0
	local quests, jstep, jhave, album = {}, 1, 0, 0
	local wildWindow, wildDone, trade, tradeWindow, yeti, tuft = -1, {}, {}, -1, -1, 0
	local eggMoney, treats = 0, 0
	local got, from, opened, buys, last, dry = {}, {}, {}, {}, 0, 0 -- яйца по источникам, «Скорость» по источникам
	local gotAt, hatchAt = {}, {}
	local baseSec, spd = 0, 0 -- секунды обычного прироста по источникам
	local units = {}
	local egprice = {}
	local wait = 0
	local seedday = seed % 30
	local clock = function() return t + gone end
	-- Двор строят из ящиков: один за трассу (Runs.BOX), десять из шара после первых минут и ещё десять за ночь.
	local yard, box, boxes, boxed, flown = Decor.owned(Decor.START[1], { fire = 1, nest = 1, lantern = 1, slip = 1, drift = 1, snowball = 1, puffer = 1 }), 0, 0, -1, -1
	local gain: { [string]: number } = if BUILD == "none" then { speed = 0, coins = 0, luck = 0 } else Decor.bonus(yard)
	local bonusAt, thing = {}, 0
	local function home(k) return 1 + gain[k] / 100 end
	local function build()
		local day = math.floor(t / (SESSION * 60))
		if t > 600 and flown < day then flown = day box += 10 boxes += 10 end
		if BUILD == "none" or BUILD == "start" then return end
		while true do
			local pick, top = nil, 0
			local fit = {}
			for _, id in Decor.order do
				local it = Decor.items[id]
				local n = Decor.count(yard, id)
				local plus = Decor.gives(id, n + 1)
				if it.world <= open and n < Decor.many(id) and #yard < Decor.MAX and gain[Decor.KIND[it.group]] < Decor.TOP and plus > 0 then
					if BUILD == "best" and plus / it.cost > top then pick, top = id, plus / it.cost end
					if BUILD == "any" and it.cost <= box then table.insert(fit, id) end
				end
			end
			if BUILD == "any" and #fit > 0 then thing += 1 pick = fit[(thing * 7919 + seed) % #fit + 1] end
			if not pick or Decor.items[pick].cost > box then break end
			box -= Decor.items[pick].cost
			table.insert(yard, { id = pick, cx = 0, cz = 0, r = 0 })
			gain = Decor.bonus(yard)
		end
		local h = math.floor(t / 3600)
		bonusAt[h] = { gain.speed, gain.coins, gain.luck, #yard, boxes }
	end
	local function mark(what) if t - last > dry and open < 8 then dry = t - last wait = t end last = t if log then print(string.format("  %6.1f мин  %s", t / 60, what)) end end
	local function weather() return Weather.of(math.floor(clock() / Balance.WINDOW) * 10 + 777770 + seed * 1000) end
	local function slots() return Balance.teamSlots(rebirths, pass) end
	local crew = {}
	local function team()
		crew = {}
		for i, at in Balance.best(pets, slots()) do crew[i] = pets[at] end
		return crew
	end
	local function count(map) local n = 0 for _ in map do n += 1 end return n end
	local function boosted(k) return (boosts[k] or 0) > t end
	local function rate()
		return Balance.trainRate(Balance.teamPower(crew), tread, rebirths) * (1 + (Balance.INDEX or 0.02) * count(index)) * weather().train * (if boosted("speed") then 2 else 1) * (if pass then 2.4 else 1) * home("speed")
	end
	local function coinMult() return Balance.rebirthMult(rebirths) * weather().coins * (if boosted("coins") then 2 else 1) * (if pass then 2.4 else 1) * home("coins") end
	local function luck() return (weather().luck + (if boosted("luck") then weather().luck else 0)) * home("luck") end
	local report
	local function add(source, sec, mult)
		if sec <= 0 then return end
		local gain = rate() * sec * mult
		speed += gain
		from[source] = (from[source] or 0) + gain
		units[source] = (units[source] or 0) + sec * mult
		for _, pet in crew do pet.x += sec * mult end
	end
	local function camp(source, sec)
		add(source, sec, Balance.PASSIVE)
		t += sec
	end
	local function give(id, m, luckNow)
		table.insert(pets, { s = id, m = m, x = 0, g = Eggs.tier(math.random(), luckNow) })
		index[id .. m] = true
		species[id] = true
		-- слить по четыре
		for order = 1, 3 do
			local same = {}
			for i, p in pets do if p.s == id and p.m == PetData.MUTATION_ORDER[order] and not p.g then table.insert(same, i) end end
			if #same >= Balance.FUSE_COUNT then
				local x = 0
				for k = Balance.FUSE_COUNT, 1, -1 do x = math.max(x, pets[same[k]].x) table.remove(pets, same[k]) end
				table.insert(pets, { s = id, m = PetData.MUTATION_ORDER[order + 1], x = x })
				index[id .. PetData.MUTATION_ORDER[order + 1]] = true
				report("fuse", 1)
			end
		end
		while #pets > 150 do table.sort(pets, function(a, b) return PetData.power(a.s, a.m, a.x, a.g) * (if a.m == "radiant" then 1e9 else 1) > PetData.power(b.s, b.m, b.x, b.g) * (if b.m == "radiant" then 1e9 else 1) end) table.remove(pets) end
		team()
	end
	local function item(id, n, source)
		id = Eggs.fit(id, Zones.indexAt(best))
		if Eggs.eggs[id] then
			bag[id] = (bag[id] or 0) + n
			got[source] = (got[source] or 0) + n
			for _ = 1, n do table.insert(gotAt, t) end
		elseif id == "treat" then treats += n
		elseif id == "tuft" then tuft += n
		else bag[id] = (bag[id] or 0) + n end
	end
	local function earn(n) coins += n * coinMult() end
	local function value(kind)
		if kind == "far" then return best elseif kind == "tread" then return tread elseif kind == "sled" then return Balance.bestSled(owned).tier
		elseif kind == "rebirth" then return rebirths elseif kind == "index" then return count(species)
		elseif kind == "level" then local top = 1 for _, p in pets do top = math.max(top, PetData.level(p.x)) end return top end
		return nil
	end
	local function check()
		while Journey.steps[jstep] do
			local step = Journey.steps[jstep]
			if (value(step.kind) or jhave) < step.goal then break end
			jstep += 1 jhave = 0
			if step.item then item(step.item, step.count, "путь") else local c = math.max(60, Balance.distanceCoins(best)) * step.runs earn(c) end
		end
		local prize = Journey.album[album + 1]
		if prize and count(species) >= prize.at then album += 1 item(prize.item, prize.count, "альбом") end
	end
	function report(kind, n)
		local step = Journey.steps[jstep]
		if step and step.kind == kind and not value(kind) then jhave = if kind == "combo" then math.max(jhave, n) else jhave + n end
		for _, q in quests do
			if q.kind == kind and q.have < q.goal then
				q.have += n
				if q.have >= q.goal then item(q.reward.item, q.reward.count, "задания") end
			end
		end
	end
	local function newday()
		gifts, session, quests = {}, 0, {}
		hotDay = 0
		for _, q in QuestPool.forDay(20800 + seedday + math.floor(clock() / 86400)) do table.insert(quests, { kind = q.kind, goal = q.goal, have = 0, reward = q.reward }) end
	end
	local function hatch()
		local n = if pass then Balance.NEST_SLOTS_PASS else Balance.NEST_SLOTS
		while true do
			for i = #Eggs.order, 1, -1 do
				local id = Eggs.order[i]
				while #nests < n and (bag[id] or 0) > 0 do bag[id] -= 1 table.insert(nests, { id = id, at = clock() + (if hatched == 0 then 5 else Eggs.eggs[id].seconds) }) end
			end
			local ready = nil
			for i, nest in nests do if nest.at <= clock() then ready = i break end end
			if not ready then return end
			local egg = Eggs.of(table.remove(nests, ready).id, Zones.indexAt(best))
			local least = 0
			if egg.zone > 0 then for k, row in Balance.PITY do pity[k] += 1 if pity[k] >= row.every then least = math.max(least, row.rarity) end end end
			local first = hatched == 0
			local id = if first then Eggs.first(math.random()) else Eggs.species(egg, luck() * egg.luck, math.random(), least)
			if egg.zone > 0 then for k, row in Balance.PITY do if PetData.pets[id].rarity >= row.rarity then pity[k] = 0 end end end
			hatched += 1
			table.insert(hatchAt, t)
			give(id, if first then "normal" else Eggs.mutation(math.random(), math.max(luck() * egg.luck, weather().mutation)), luck() * egg.luck)
			report("hatch", 1)
			t += 6 -- сцена вылупления
		end
	end
	local function drill()
		local window = math.floor(clock() / Balance.WINDOW)
		for _, pet in crew do
			if PetData.level(pet.x) < PetData.MAX_LEVEL and pet.t ~= window then
				pet.t = window
				for _ = 1, 100 do pet.x += Drill.xp(PetData.level(pet.x)) end
				if not pet.flag then pet.flag = true treats += 1 end
				add("питомец", 35, Balance.DRILL_TRAIN)
				t += 35
				camp("лагерь", 8)
				report("drill", 1)
				return true
			end
		end
		return false
	end
	local function trades(all)
		local window = math.floor(clock() / Balance.WINDOW) * 10 + 777770 + seed * 1000
		if tradeWindow ~= window then tradeWindow, trade = window, { 0, 0, 0, 0, 0 } end
		local stock = 0
		for id, n in bag do if Eggs.eggs[id] then stock += n end end
		for _, slot in { 5, 1, 2 } do
			local good = Merchant.goods(window)[slot]
			if string.sub(good.kind, 1, 3) == "egg" then
				while trade[slot] < good.stock and stock < 6 do
					local id, cost = Merchant.offer(good, best, rebirths)
					if coins < cost or not all and eggMoney < cost then break end
					coins -= cost eggMoney -= cost trade[slot] += 1 stock += 1
					item(id, 1, "лавка")
					mark("яйцо из лавки " .. id)
					report("trade", 1)
				end
			end
		end
	end
	local function shop()
		build()
		for id, key in POTION do if (bag[id] or 0) > 0 and not boosted(key) then bag[id] -= 1 boosts[key] = t + Balance.POTION_SECONDS end end
		if treats > 0 and crew[1] then for _, p in crew do while treats > 0 and PetData.level(p.x) < 20 do p.x += Balance.TREAT_XP treats -= 1 end end end
		for i, gift in Balance.gifts do
			if session >= gift.at and not gifts[i] then
				gifts[i] = true
				if gift.kind == "coins" then earn(math.max(150, Balance.distanceCoins(best) * gift.amount))
				else item(if gift.kind == "egg" then Eggs.forZone(Zones.indexAt(best)) else gift.kind, gift.amount, "посылки") end
			end
		end
		hatch()
		for _, sled in Balance.sledList do
			if sled.cost and not owned[sled.id] and Zones.indexAt(best) >= sled.zone and coins >= sled.cost then coins -= sled.cost owned[sled.id] = true mark(sled.id) end
		end
		while Balance.treadmills[tread + 1] and coins >= Balance.treadmills[tread + 1].cost do tread += 1 coins -= Balance.treadmills[tread].cost buys[tread] = t / 60 mark("дорожка " .. tread) end
		for _, id in Balance.UPGRADE_ORDER do
			local lvl = up[id] or 0
			if lvl < Balance.upgrades[id].max and Balance.upgradeCost(id, lvl) < coins * 0.4 then coins -= Balance.upgradeCost(id, lvl) up[id] = lvl + 1 report("up", 1) mark(id) end
		end
		trades(false)
		check()
		if OLD and speed >= Balance.rebirthNeed(rebirths) or Balance.canRebirth(speed, best, rebirths) then
			trades(true)
			rebirths += 1 speed, coins, eggMoney = 0, 0, 0
			mark("ребёрт " .. rebirths)
			check()
		end
		team()
	end
	local function world() while Zones.ready(speed) > open do open += 1 opened[open] = t / 60 mark("МИР " .. Zones.list[open].id) if CREW then local o = {} for _, p in crew do table.insert(o, string.format("%s/%s/%s/%d=%.0f", p.s, p.m, p.g or "", PetData.level(p.x), PetData.power(p.s, p.m, p.x, p.g))) end print(string.format("%.0f мин мир %d ребёрт %d дорожка %d сила %.0f альбом %d скорость/с %.3g: ", t / 60, open, rebirths, tread, Balance.teamPower(crew), count(index), rate()) .. table.concat(o, " ")) end end end
	give("frost_jerboa", "normal", 0)
	pets[1].g = nil
	newday()
	item("egg_snow", 1, "заезд")
	local prices, came = {}, {}
	local function race()
		local window = math.floor(clock() / Balance.WINDOW) * 10 + 777770 + seed * 1000
		if wildWindow ~= window then wildWindow, wildDone = window, {} end
		local stats = Balance.runStats(speed, up, Balance.bestSled(owned))
		if pass then stats.magnet += 14 end
		Balance.perks(stats, crew)
		local event = clock() % (Balance.EVENT_PERIOD or 1200) < 240 and math.floor(clock() / (Balance.EVENT_PERIOD or 1200)) or nil
		-- Горячее яйцо: HOT = { chance, day, luck }, все заезды вдвоём. Стоит столько же, сколько обычное яйцо этого мира.
		local hot = nil
		if HOT and hotDay < HOT.day and runs >= 2 and math.random() < HOT.chance then hot = Egg3.place(window * 7 + 13, (OLD and Zones.from or Zones.launch)(speed, best), open, stats.cruise, math.random) end
		hotSeen += if hot then 1 else 0
		local s, born = playRun(stats, skill, window * 7 + 13, wildDone, (OLD and Zones.from or Zones.launch)(speed, best), open, runs < 2, hot)
		if born then
			hotDay += 1
			got["горячее"] = (got["горячее"] or 0) + 1
			give(Eggs.species(Eggs.eggs[Eggs.forZone(hot.zone)], 1, math.random()), Eggs.mutation(math.random(), 1), 1)
		end
		local sky = weather()
		local was = coinMult()
		add("заезд", s.t, Balance.RUN_TRAIN)
		t += s.t
		runs += 1 ridden += s.t
		if s.d - s.from >= 600 and runs > 1 and boxed ~= window then boxed = window box += 1 boxes += 1 end
		for _, zone in s.got do
			table.insert(wildDone, zone)
			got["дикие"] = (got["дикие"] or 0) + 1
			give(Track.wild(window * 7 + 13)[zone].pet, Eggs.mutation(math.random(), math.max(luck(), sky.mutation)), luck())
			report("wild", 1)
		end
		best = math.max(best, s.d)
		for w = 2, 8 do if best >= Zones.list[w].start and not came[w] then came[w] = t / 60 end end
		local income = (Balance.distanceCoins(s.d, s.from) + s.coins * (1 + stats.coins)) * was
		coins += income
		eggMoney += income * 0.35
		local _, cost = Merchant.offer({ kind = "egg_best", runs = Merchant.goods(1)[1].runs }, best, rebirths)
		local z = Zones.indexAt(best)
		prices[z] = prices[z] or { 0, 0, 0 }
		prices[z][1] += income / cost prices[z][2] += 1 prices[z][3] += s.t
		world()
		local z = {}
		for _, id in s.eggs do table.insert(z, Zones.indexAt((math.floor(id / 1000) + 0.5) * Track.CHUNK) + (if Ask.lucky(id) then 8 else 0)) end
		table.sort(z, function(a, b) return a > b end)
		for i = 1, math.min(#z, stats.basket) do if z[i] > 8 then LUCKIES += 1 item(Eggs.lucky(z[i] - 8), 1, "счастливые") else item(Eggs.forZone(z[i]), 1, "заезд") end end
		if event and s.d - s.from >= 800 and yeti ~= event then
			yeti = event item("egg_yeti", 1, "йети") tuft += 1 report("event", 1)
		end
		report("run", 1) report("distance", s.d - s.from) report("pickup", s.coinCount) report("near", s.nearCount) report("smash", s.smashCount) report("combo", s.topCombo)
		return s
	end
	local hist = {}
	local glowing = false
	local day0 = 0
	local parity = 0
	local tick = 0
	while t < hours * 3600 do
		local at = t
		if GLOW and not glowing and t >= GLOW.at * 60 then glowing = true if GLOW.pet then table.insert(pets, { s = GLOW.pet, m = "radiant", x = 0 }) team() else item(Eggs.lucky(Zones.indexAt(best)), 1, "морж") end end -- событие: сияющий зверь на минуте at, без pet утешительное счастливое яйцо
		if who == "afk" and t > 600 then
			camp("лагерь", 60)
			world()
		elseif who == "lazy" and t > 600 then -- раз в 20 минут подходит: покупки и один заезд
			shop()
			local s = race()
			shop()
			for _ = 1, 20 do camp("лагерь", 60) world() end
		else
			local s = race()
			shop()
			local share = if who == "mixed" then 0.35 else 0.6
			local rest = s.t * (1 / share - 1)
			local menu = math.min(rest, if who == "mixed" then 30 else 20)
			camp("лагерь", menu)
			rest -= menu
			tick += 1
			if rest > 20 and (who == "mixed" or tick % 2 == 0) and drill() then rest -= 43 end
			camp("лагерь", math.max(rest, 0))
			world()
			shop()
		end
		session += t - at
		hist[math.floor(t / 1800)] = speed
		if math.floor(t / (SESSION * 60)) ~= day0 then
			day0 = math.floor(t / (SESSION * 60))
			local gap = 86400 - SESSION * 60
			local away = math.min(Balance.OFFLINE_CAP, gap)
			if who ~= "afk" then
				local sky = weather().train
				local r = rate() / sky
				speed += r * away * Balance.OFFLINE_RATE
				from["офлайн"] = (from["офлайн"] or 0) + r * away * Balance.OFFLINE_RATE
				units["офлайн"] = (units["офлайн"] or 0) + away * Balance.OFFLINE_RATE
				for _, pet in crew do pet.x += away * Balance.OFFLINE_RATE end
				gone += gap
				world()
				newday()
				shop()
			end
		end
	end
	return { came = came, opened = opened, got = got, units = units, runs = runs, hatched = hatched, t = t, ridden = ridden, rebirths = rebirths, tread = tread, buys = buys, dry = dry / 60, dryAt = wait / 60, gotAt = gotAt, hatchAt = hatchAt, prices = prices, speed = speed, crew = Balance.teamPower(team()), jstep = jstep, bag = bag, species = count(species), best = best, trend = rate(), bonusAt = bonusAt }
end
local function main()
	SESSION = SESSION or 120
	local seeds = SEEDS or 4
	for _, who in WHO do
		local list = {}
		for i = 1, seeds do list[i] = simulate(who, (FROM or 0) + i * 7, HOURS, PASS == true, LOG and i == 1) end
		print("== " .. who .. (if PASS then " с пропусками" else ""))
		for i, r in list do
			local o = {}
			for w = 2, 8 do table.insert(o, if r.opened[w] then string.format("%.0f", r.opened[w]) else "-") end
			local tr = {}
			for w = 2, 8 do table.insert(tr, if r.buys[w] then string.format("%.0f", r.buys[w]) else "-") end
			print(string.format("R %s | дорожки %s | ребёртов %d, заездов %d (%.0f с), сухо %.0f мин у %.0f-й, виды %d, путь %d", table.concat(o, " "), table.concat(tr, " "), r.rebirths, r.runs, r.ridden / math.max(1, r.runs), r.dry, r.dryAt, r.species, r.jstep))
		end
		local av = {}
		for w = 2, 8 do local a, n = 0, 0 for _, r in list do if r.opened[w] then a += r.opened[w] n += 1 end end table.insert(av, if n == 0 then "-" else string.format("%.0f%s", a / n, if n < seeds then "(" .. n .. ")" else "")) end
		print("СРЕДНЕЕ " .. table.concat(av, " "))
		if ASK then local n, sum = 0, 0 for _, r in list do n += 1 sum += math.log10(math.max(1, r.crew)) end print(string.format("ВОПРОС %s: сила упряжки в конце 10^%.3f, счастливых в час %.2f", ASK, sum / n, LUCKIES / n / HOURS)) end
		-- Когда доехал сам: середина и девятый из десяти.
		local ride = {}
		for w = 2, 8 do
			local a = {}
			for _, r in list do table.insert(a, r.came[w] or math.huge) end
			table.sort(a)
			table.insert(ride, string.format("%.0f/%.0f", a[math.ceil(#a / 2)], a[math.ceil(#a * 0.9)]))
		end
		for h = 0, HOURS - 1 do local b, n = { 0, 0, 0, 0, 0 }, 0 for _, r in list do if r.bonusAt[h] then n += 1 for i, v in r.bonusAt[h] do b[i] += v end end end if n > 0 then print(string.format("ДВОР к концу часа %d: тренировка +%.0f%%, монеты +%.0f%%, удача +%.0f%%, вещей %.0f, ящиков %.0f", h + 1, b[1] / n, b[2] / n, b[3] / n, b[4] / n, b[5] / n)) end end
		print("ДОЕХАЛ " .. table.concat(ride, " "))
		local bags = 0 for _, r in list do for id, n in r.bag do if Eggs.eggs[id] then bags += n end end end print("лежит яиц в сумке в конце: " .. bags / seeds)
		local function sum(field) local out, all = {}, 0 for _, r in list do for k, v in r[field] do out[k] = (out[k] or 0) + v all += v end end return out, all end
		local g = sum("got")
		local row, all = {}, 0
		for k, v in g do table.insert(row, string.format("%s %.1f", k, v / seeds / HOURS)) all += if k ~= "дикие" then v else 0 end
		table.sort(row)
		print(string.format("яиц в час всего %.1f: %s", all / seeds / HOURS, table.concat(row, ", ")))
		local function per(field)
			local bins = {}
			for _, r in list do for _, at in r[field] do local b = math.min(9, math.floor(at / 3600)) bins[b] = (bins[b] or 0) + 1 end end
			local o = {}
			for b = 0, math.min(8, HOURS - 1) do table.insert(o, string.format("%.0f", (bins[b] or 0) / seeds)) end
			return table.concat(o, " ")
		end
		print("яиц по часам: " .. per("gotAt") .. " | вылуплений по часам: " .. per("hatchAt"))
		local u, total = sum("units")
		row = {}
		for k, v in u do table.insert(row, string.format("%s %.0f%%", k, v / total * 100)) end
		table.sort(row)
		local online = total - (u["офлайн"] or 0)
		print(string.format("множитель онлайн %.2f; доли прироста: %s", online / seeds / HOURS / 3600, table.concat(row, ", ")))
		row = {}
		for w = 1, 8 do local a, n, tt = 0, 0, 0 for _, r in list do if r.prices[w] then a += r.prices[w][1] n += r.prices[w][2] tt += r.prices[w][3] end end if n > 0 then table.insert(row, string.format("%d: %.2f (%.0f с)", w, n / a, tt / n)) end end
		print("цена яйца своего мира в заездах: " .. table.concat(row, ", "))
	end
end
main()
