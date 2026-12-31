-- По частям: tools/test/parts.sh tape 7. PART из PARTS: только эти заезды.
-- Лента заезда: 420 заездов бота на разной частоте экрана. Сервер по кускам ленты должен получить ровно тот же заезд, до последнего бита.
local Balance, Sim, Track, Zones, Tape, Strike = require("Balance"), require("Sim"), require("Track"), require("Zones"), require("Tape"), require("Strike")
for zone in Zones.list do Strike.AWAKE[zone] = true end -- проверяем все восемь форм, даже если великана ещё не слепили
local FPS = { 24, 30, 60, 75, 144, 240 }
local HARD = { block = true, roller = true, swing = true, pulse = true, drop = true }

-- Чем отличаются два состояния. chunks не сравнивается: это кэш, клиент смотрит трассу дальше вперёд.
local function differ(a, b, path)
	if type(a) ~= "table" or type(b) ~= "table" then return if a == b then nil else path .. ": " .. tostring(a) .. " и " .. tostring(b) end
	for k, v in a do if k ~= "chunks" then local bad = differ(v, b[k], path .. "." .. tostring(k)) if bad then return bad end end end
	for k in b do if a[k] == nil then return path .. "." .. tostring(k) .. " лишнее" end end
	return nil
end

-- Куда рулить: мимо препятствий, к яйцам и диким зверям.
local function aim(s)
	if s.giant then return Strike.free(s.giant, s.x, 1) or s.x end
	local best, egg
	for index = math.floor(s.d / Track.CHUNK), math.floor((s.d + s.v * 1.1) / Track.CHUNK) do
		for _, it in Sim.chunk(s, index) do
			if it.d > s.d + 2 and it.d < s.d + s.v * 1.1 and not s.taken[it.id] then
				if HARD[it.kind] and (not best or it.d < best.d) then best = it end
				if it.kind == "egg" then egg = it end
			end
		end
	end
	if s.wild then return s.wild.x end
	if not best then return if egg then egg.x else s.x end
	local to, top = s.x, -1e9
	for x = -18, 18, 18 do
		local free = 11
		for _, it in Sim.chunk(s, math.floor(best.d / Track.CHUNK)) do
			if HARD[it.kind] and math.abs(it.d - best.d) < 6 then free = math.min(free, math.abs(Sim.itemX(it, s.t + (it.d - s.d) / s.v) - x)) end
		end
		local score = free * 10 - math.abs(x - s.x)
		if score > top then to, top = x, score end
	end
	return to
end

local seen, bytes, secs, parts, frames, shortest = {}, {}, {}, 0, 0, math.huge
for n = PART or 1, 420, PARTS or 1 do
	local rand = Track.rng(n * 6151)
	local fps = FPS[n % #FPS + 1]
	local speed = 10 ^ (rand() * 12)
	local stats = Balance.runStats(speed, { runners = math.floor(rand() * 25), magnet = math.floor(rand() * 10), nitro = math.floor(rand() * 10) }, Balance.sledList[1 + math.floor(rand() * 9)])
	local seed, done = math.floor(rand() * 1e7), if rand() < 0.3 then { 1, 3 } else {}
	local open = Zones.ready(speed)
	local home = 1 + n % open
	local mine, theirs = Sim.new(seed, stats, false, done, home, open), Sim.new(seed, stats, false, done, home, open)
	local reel, saves, saved, gift = Tape.new(), n % 4, false, n % 5 == 0
	local skill, target, look, film, lesson = 0.5 + rand() * 0.5, 0, 0, 0, 0
	local function react(s, events)
		for _, e in events do
			seen[e.kind] = (seen[e.kind] or 0) + 1
			if e.kind == "zone" then film = 1.55 end
		end
	end
	local pal = n % 3 == 0 -- на задке сидит пассажир и кидается
	local leap, quit = n % 6 == 0, n % 7 == 0 -- друг сам прыгнет на хранителя, каюр сам спрыгнет с саней
	local at = 0
	local function deliver()
		local part, b = Tape.cut(reel, mine)
		assert(Tape.valid(b), "кусок не прошёл проверку")
		at += 1
		assert(part == at, "номера не подряд")
		for i = 0, Tape.frames(b) - 1 do
			local dt, input = Tape.read(b, i)
			Tape.ride(theirs, dt, input)
		end
		local bad = differ(mine, theirs, "заезд " .. n .. " кусок " .. part)
		if bad then error(bad) end
		local d, x = Tape.place(b)
		assert(math.abs(d - theirs.d) < 0.01 and math.abs(x - theirs.x) < 0.01, "место в конце куска")
		bytes[fps] = (bytes[fps] or 0) + buffer.len(b)
		parts += 1
		frames += Tape.frames(b)
	end
	while mine.t < 150 and not mine.done and not mine.quit do
		if mine.caught then
			deliver() -- при поимке кусок уходит сразу
			shortest = math.min(shortest, mine.d)
			if saves == 0 then break end
			saves -= 1
			saved = true
		end
		-- Кадр дрожит, изредка экран замирает; сцены и уроки замедляют игру.
		local real = math.min(0.1, (0.6 + rand() * 0.8) / fps + (if rand() < 0.004 then 0.2 * rand() else 0))
		local dt = real
		film -= real
		if film > 0 then dt *= 0.45 end
		lesson -= real
		if lesson < -9 and rand() < 0.01 then lesson = 1.5 end
		if lesson > 0 then dt *= if lesson > 0.7 then 0.02 else 0.38 end
		look -= real
		if look < 0 then look = 0.12 target = if rand() < skill then aim(mine) else (rand() - 0.5) * 44 end
		local input = { steer = Sim.toward(mine, target), duck = rand() < 0.4 * real, jump = rand() < 0.6 * real, nitro = mine.energy > 0.7 and rand() < 0.05, revive = saved, gift = gift and mine.t > 5 }
		if pal and rand() < 1.2 * real then input.help = if mine.wild and n % 2 == 0 then 3 elseif rand() < 0.4 then 2 else 1 seen.help = (seen.help or 0) + 1 end
		if leap and mine.t > 20 then leap, input.help = false, 4 end
		if quit and mine.t > 60 then input.quit = true end
		if input.gift then gift = false seen.gift = (seen.gift or 0) + 1 end
		if saved then seen.revive = (seen.revive or 0) + 1 end
		saved = false
		local short, eaten = Tape.write(reel, real, dt, input)
		Tape.ride(mine, short, eaten, react)
		secs[fps] = (secs[fps] or 0) + real
		if Tape.full(reel, pal) then deliver() end
	end
	deliver()
end
local list = {}
for kind, count in seen do table.insert(list, kind .. " " .. count) end
table.sort(list)
print("заездов 420, кусков", parts, "кадров", frames, "расхождений 0; самый короткий заезд", math.floor(shortest))
print(table.concat(list, ", "))
for _, fps in FPS do if secs[fps] then print(fps .. " к/с:", math.floor(bytes[fps] / secs[fps]), "байт в секунду") end end
for _, kind in { "zone", "gate", "caught", "revive", "gift", "wild", "tamed", "escaped", "egg", "near", "smash", "crash", "nitro", "jump", "bounce", "ramp", "mud", "boost", "shield", "giant", "giant_hit", "giant_smash", "giant_shield", "giant_end", "help", "hit", "lane", "swerve", "duck", "leap", "quit" } do if PARTS then print("есть", kind, seen[kind] or 0) else assert(seen[kind], "в заездах не встретилось: " .. kind) end end

-- Кадр, которого настоящая игра не пишет.
local function raw(long, marks, side) local b = buffer.create(12) buffer.writeu16(b, 0, long) buffer.writei8(b, 2, side or 0) buffer.writeu8(b, 3, marks) return Tape.read(b, 0) end
assert(raw(0, 0) == nil and raw(65535, 0) == nil and raw(9000, 160) ~= nil and raw(9000, 176) == nil and raw(9000, 176, 14) == nil and select(2, raw(9000, 176, 15)).help == 5 and select(2, raw(9000, 176, 29)).help == 9 and select(2, raw(9000, 176, 32)).help == 10 and select(2, raw(9000, 176, 33)).help == 11 and select(2, raw(9000, 176, 41)).help == 13 and select(2, raw(9000, 176, 44)).help == 14 and raw(9000, 176, 45) == nil and raw(9000, 240) == nil and raw(9000, 127) ~= nil, "невозможный кадр принят")
assert(select(2, raw(9000, 128)).help == 4 and select(2, raw(9000, 144)).quit and not select(2, raw(9000, 144)).help, "прыжок с саней")

-- Спрыгнул: дальше лента ничего не прибавляет. В гонке и в первой погоне спрыгнуть нельзя. Прыжок друга слабее оглушения снежками.
do
	local stats, still = Balance.runStats(1e6, {}, Balance.sledList[1]), { steer = 0, jump = false, nitro = false }
	for _, how in { "ride", "race", "intro" } do
		local s = Sim.new(5, stats, how == "intro")
		if how == "race" then s.race = { time = 999, speed = function() return 60 end, after = function() end, chunk = function() return {} end, pace = function() return 0 end } :: any end
		for _ = 1, 300 do Tape.ride(s, 1 / 60, table.clone(still)) end
		local d, coins = s.d, s.coins
		local go = table.clone(still) go.quit = true
		Tape.ride(s, 1 / 60, go)
		for _ = 1, 60 do s.caught = false Tape.ride(s, 1 / 60, table.clone(still)) end
		assert(if how == "ride" then s.quit and not s.done and s.d == d and s.coins == coins else not s.quit and s.d > d, "досрочный конец: " .. how)
	end
	local hit, leap = Sim.new(5, stats, false), Sim.new(5, stats, false)
	for _ = 1, Sim.DAZE do Sim.help(hit, 2, {}) end
	Sim.help(leap, 4, {})
	assert(leap.aid > 0 and leap.aid <= Sim.STAGGER and leap.aid < hit.aid and leap.dazed == 0, `прыжок друга {leap.aid}, три мишени {hit.aid}`)
end
assert(not Tape.valid("строка") and not Tape.valid(buffer.create(4)) and not Tape.valid(buffer.create(14)) and not Tape.valid(buffer.create(4096)) and Tape.valid(buffer.create(8)), "проверка куска")

-- Цена на сервере: одна секунда заезда.
for _, fps in { 60, 240, 360 } do
	local s, input = Sim.new(977, Balance.runStats(1e6, {}, Balance.sledList[5]), false), { steer = 0, jump = false, nitro = false }
	local clock = os.clock()
	for i = 1, 60 * fps do s.ghost = 1 input.steer = if i % 40 == 0 then 1 - i // 40 % 2 * 2 else 0 Tape.ride(s, 1 / fps, input) end
	print("цена секунды заезда при " .. fps .. " к/с, мс", math.floor((os.clock() - clock) / 60 * 1e6) / 1e3)
end
