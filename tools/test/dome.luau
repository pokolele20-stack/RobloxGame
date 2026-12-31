-- По частям: tools/test/parts.sh dome 4. Купол трицератопса (Sim.shelter): держит ли то, что обещает, и только это.
-- Половина упряжек с быком или коброй, половина на двоих (глыбы хранителя), на горках каюр и друг меняются местами. Сервер по ленте должен получить тот же заезд.
local Balance, Sim, Track, Zones, Tape, Strike, Fork, Ask, Hills, Foe, Pilot = require("Balance"), require("Sim"), require("Track"), require("Zones"), require("Tape"), require("Strike"), require("Fork"), require("Ask"), require("Hills"), require("Foe"), require("Pilot")
for zone in Zones.list do Strike.AWAKE[zone] = true end
Fork.ASK, Fork.WORLDS, Fork.SHARP = true, { true, true, true, true, true, true, true, true }, true
local D = Sim.DOME
local function differ(a, b, path)
	if type(a) ~= "table" or type(b) ~= "table" then return if a == b then nil else path .. ": " .. tostring(a) .. " и " .. tostring(b) end
	for k, v in a do if k ~= "chunks" then local bad = differ(v, b[k], path .. "." .. tostring(k)) if bad then return bad end end end
	for k in b do if a[k] == nil then return path .. "." .. tostring(k) .. " лишнее" end end
	return nil
end
-- Что под стоящим куполом случиться не должно.
local NEVER = { crash = true, shield = true, soft = true, giant_hit = true, giant_shield = true, giant_soft = true, vine = true, mud = true, corner_hit = true, ram = true }
local met, held, opens, cut, saved, secs, rides, most = {}, 0, 0, 0, 0, 0, 0, 0
for n = PART or 1, 200, PARTS or 1 do
	math.randomseed(n)
	local rand = Track.rng(n * 7717)
	local fps = ({ 30, 60, 60, 144 })[n % 4 + 1]
	local home = 1 + n % 8
	local stats = Balance.runStats(10 ^ (rand() * 12), {}, Balance.sledList[1])
	stats.cruise, stats.force = Balance.paceAt(Balance.startAt(home) + 100) * (0.95 + rand() * 0.5), Balance.yetiPace(Balance.startAt(home) + 100) * (0.8 + rand() * 0.6)
	stats.dome = 1
	if n % 4 == 1 then stats.ram = 1 elseif n % 4 == 2 then stats.hoop = 1 end
	local pair, seed, skill = n % 2 == 0, math.floor(rand() * 1e7), 0.3 + rand() * 0.6
	local open = if n % 5 == 0 then home else 8
	local mine, theirs = Sim.new(seed, stats, false, {}, home, open), Sim.new(seed, stats, false, {}, home, open)
	if n % 5 == 1 then -- въезжает под куполом на дорогу с вопросом
		for _, f in Track.forksOf(seed) do
			if f.ask and f.from > mine.d and f.from < 9e4 then
				for _, s in { mine, theirs } do s.d, s.lane, s.x, s.zone, s.lead, s.dome, s.domeAt, s.giantNext = f.at - 160, f.ask, f.ask * 18, f.zone, 60, D.time + D.rise, 20, 0 end
				break
			end
		end
	end
	if pair then Foe.begin(mine) Foe.begin(theirs) end
	local reel, memory, saves, again, asked, wait = Tape.new(), {}, n % 4, false, 0, 0
	local born, last, before = if mine.dome > 0 then 0 else nil, -99, false
	rides += 1
	local function deliver()
		local _, b = Tape.cut(reel, mine)
		assert(Tape.valid(b), "кусок не прошёл проверку")
		for i = 0, Tape.frames(b) - 1 do Tape.ride(theirs, Tape.read(b, i)) end
		local bad = differ(mine, theirs, "заезд " .. n)
		if bad then error(bad) end
	end
	while mine.t < 110 and not mine.done do
		if mine.caught then deliver() if saves == 0 then break end saves -= 1 again = true end
		local s = mine
		local real = 1 / fps * (0.7 + rand() * 0.6)
		local input: any = { steer = 0, jump = false, nitro = s.energy > 0.9 and rand() < 0.01, revive = again or nil }
		again = false
		wait -= real
		if s.ask and not s.ask.what and asked ~= s.ask.id then asked = s.ask.id input.help = Ask.MARK + 1 + math.floor(rand() * 3)
		elseif Sim.canSwap(s) and rand() < 0.05 then input.swap = 1
		elseif pair and rand() < 0.02 then input.help = 1 + math.floor(rand() * 2) end
		if wait <= 0 then
			wait = 0.12
			local x, jump, duck = Pilot.read(s, memory, skill)
			local to = math.clamp(math.round((x - (s.x - Sim.goal(s) + s.lane * 18)) / 18), -1, 1)
			if to ~= s.lane and rand() < 0.8 and (n % 5 ~= 1 or s.t > 4) then input.steer = math.sign(to - s.lane) end
			input.jump, input.duck = jump, duck
		end
		local short, eaten = Tape.write(reel, real, real, input)
		Tape.ride(s, short, eaten, function(now, ev)
			local up = Sim.domed(now) and before -- в кадре, где он только встал, столкновение могло случиться раньше
			before = Sim.domed(now)
			for _, e in ev do
				if e.kind == "dome" then
					assert(now.t - last >= D.wait * 0.99 or now.t >= last + 1 and cut > 0, `{n}: купол слишком рано, через {now.t - last}`)
					assert(e.item and not now.taken[e.item.id], "купол раскрылся ни от чего")
					born, last = now.t, now.t opens += 1
				elseif e.kind == "dome_off" then
					assert(born, "сложился, хотя не вставал")
					local long = now.t - (born :: number)
					assert(long < D.time + D.rise + 0.1, `{n}: стоял {long}`)
					for _, o in ev do if o.kind == "caught" then met.caught = (met.caught or 0) + 1 end end
					if e.value == 1 then cut += 1 last -= D.wait * (1 - math.max(0, long - D.rise) / D.time) + 0.2 else assert(long > D.time + D.rise - 0.1, `{n}: сложился сам через {long}`) end
					born, held = nil, held + long
				elseif e.kind == "dome_hit" then
					saved += 1
					assert(born, "разбил без купола")
				elseif e.kind == "caught" then
					assert(now.dome == 0, "поймали, а купол стоит")
				end
				if up and born then
					assert(not NEVER[e.kind], `{n}: под куполом {e.kind}`)
				end
				if born then met[e.kind] = (met[e.kind] or 0) + 1 end
			end
			assert(not (now.dome > 0 and (now.fly or now.swap or Hills.flying(now.d))), "купол в воздухе или при смене мест")
			most = math.max(most, now.dome)
			if now.dome > 0 and now.nitro > 0 then met.nitro_on = (met.nitro_on or 0) + 1 end
			if now.dome > 0 and now.ask then met.ask_on = (met.ask_on or 0) + 1 end
			if now.dome > 0 and now.foe then met.foe_on = (met.foe_on or 0) + 1 end
			if now.dome > 0 and now.giant then met.giant_on = (met.giant_on or 0) + 1 end
			if now.dome > 0 and now.wild then met.wild_on = (met.wild_on or 0) + 1 end
		end)
		secs += real
		if Tape.full(reel, pair) then deliver() end
	end
	if not mine.caught then deliver() end
end
print(string.format("заездов %d, секунд %d, раскрылся %d (раз в %.0f с), раньше срока сложился %d, разбил %d (%.1f за раз), стоял %.1f с", rides, secs, opens, secs / opens, cut, saved, saved / opens, held / opens))
local list = {} for kind, count in met do table.insert(list, kind .. " " .. count) end table.sort(list) print("пока стоит: " .. table.concat(list, ", "))
for _, kind in { "lane", "jump", "zone", "fork", "caught", "dome_hit", "giant_on", "ask_on", "foe_on", "wild_on", "nitro_on", "giant_smash", "coin", "hit", "corner" } do if PARTS then print("есть", kind, met[kind] or 0) else assert(met[kind], "пока купол стоял, не встретилось: " .. kind) end end

-- Включить купол со стороны нельзя: без зверя, в гонке и в первой погоне его нет, а ленте его просить нечем.
for _, how in { "нет зверя", "гонка", "первая погоня" } do
	local stats = Balance.runStats(1e4, {}, Balance.sledList[1])
	stats.dome = if how == "нет зверя" then nil else 1
	local s = Sim.new(9, stats, how == "первая погоня")
	if how == "гонка" then s.race = { time = 999, speed = function() return 60 end, after = function() end, chunk = function(seed, i) return Track.chunk(seed, i, false, nil) end, pace = function() return 0 end } :: any end
	for i = 1, 60 * 60 do
		if s.caught or s.done then break end
		for mark = 0, 0 do local ev = Sim.step(s, 1 / 60, { steer = 0, jump = false, nitro = false }) for _, e in ev do assert(string.sub(e.kind, 1, 4) ~= "dome", how) end end
		assert(s.dome == 0, how)
	end
end
print("купол в порядке")
