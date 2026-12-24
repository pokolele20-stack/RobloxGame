--!strict
-- Физика заезда: сани, йети, столкновения. Один шаг — чистая функция над состоянием,
-- поэтому её же гоняет бот в tools/test, а клиент только рисует. «Йети» здесь любой хранитель мира.
local Zones = require(script.Parent.Zones)
local Balance = require(script.Parent.Balance)
local Track = require(script.Parent.Track)
local PetData = require(script.Parent.PetData)

-- revive и gift тоже ввод: спасение после поимки и полная шкала рывка в уроке. Сервер проигрывает заезд по тем же нажатиям.
export type Input = { steer: number, jump: boolean, nitro: boolean, revive: boolean?, gift: boolean? }
export type Event = { kind: string, item: Track.Item?, value: number? }
-- Погоня за диким зверем: zone — чей, x — где бежит, gap — на сколько впереди, meter — насколько приручён.
export type Chase = { zone: number, pet: string, x: number, gap: number, meter: number, t: number, phase: number, rarity: number }
-- Гонка вдвоём (Duel): своя трасса, скорость хранителя и длина по времени. Мир один, диких зверей и ворот нет.
export type Race = { time: number, chunk: (number, number) -> { Track.Item }, pace: (number) -> number }
export type State = {
	race: Race?,
	seed: number, intro: boolean, stats: Balance.RunStats,
	home: number, from: number, stop: number?, ended: number?, -- мир, откуда выехали, где это на трассе, где закрытые ворота и где перед ними кончился заезд
	t: number, d: number, x: number, vx: number, y: number, vy: number, v: number,
	lead: number, slow: number, boost: number, nitro: number, energy: number,
	shields: number, coins: number, coinCount: number, eggs: { number }, combo: number, topCombo: number,
	mud: number, magnet: number, wild: Chase?, wildNext: number, got: { number }, lost: number?,
	revives: number, ghost: number, held: number, air: boolean, caught: boolean, done: boolean, zone: number,
	nearCount: number, smashCount: number, crashes: number, -- crashes: сколько раз врезался и потерял скорость
	tamed: { [number]: boolean }, taken: { [number]: boolean }, near: { [number]: boolean }, chunks: { [number]: { Track.Item } },
}

local S = {}
local HALF = Balance.TRACK_HALF
local SLED = 3.2
S.INTRO_END = 1950
S.MIN_ENERGY = 0.3 -- с какой доли шкалы можно рвануть

-- Сколько секунд надо держаться за зверем каждой редкости, и сколько он терпит.
S.TAME = { 1.2, 1.6, 2.1, 2.8 }
S.PATIENCE = { 8, 8, 8.5, 9 }

-- Сколько дороги позади и впереди саней расчищает сцена: выход хранителя, поимка и Бо, который разнёс всё, пока бежал навстречу.
-- road: на этом отрезке Бо едет без трамплинов и пропастей: сцена идёт по ровной дороге, и толчок не отправляет сани в яму.
S.ROOM = { zone = { 70, 130 }, caught = { 80, 90 }, saved = { 0, 180 }, road = { 170, 300 } }
S.RAMP = 18 -- пропасть начинается через столько после своего трамплина
-- Выход хранителя: камера смотрит назад 2,35 с. Столько дорога пуста, и ещё полторы секунды после этого сани ни за что не цепляются.
S.SCENE, S.SAFE = 2.4, Balance.SAFE
function S.room(s: State): { number }
	return { S.ROOM.zone[1], math.max(S.ROOM.zone[2], math.max(s.v, s.stats.cruise * 1.38) * S.SCENE + 20) }
end

-- Закрытые ворота: за сколько до них заезд кончается. Дальше сани докатываются сами, упряжке перед ними нужно место.
S.BRAKE = 300

-- done: миры, чьи звери на этой трассе уже пойманы. home: из какого мира едем, open: последний открытый, за ним ворота закрыты.
function S.new(seed: number, stats: Balance.RunStats, intro: boolean?, done: { number }?, home: number?, open: number?): State
	local taken = {}
	local from = Balance.startAt(home or 1)
	local shut = Zones.list[(open or #Zones.list) + 1]
	for _, zone in done or {} do
		taken[zone] = true
	end
	local s: State = {
		home = home or 1, from = from, stop = if shut and not intro then shut.start - S.BRAKE else nil,
		mud = 0, magnet = 0, wild = nil, wildNext = home or 1, got = {}, lost = nil, topCombo = 0, tamed = taken,
		seed = seed, intro = intro == true, stats = stats,
		t = 0, d = from, x = 0, vx = 0, y = 0, vy = 0, v = 20,
		lead = if intro then 60 else Balance.LEAD_START, slow = 0, boost = 0, nitro = 0, energy = 0.5,
		shields = stats.shields, coins = 0, coinCount = 0, eggs = {}, combo = 0,
		nearCount = 0, smashCount = 0, crashes = 0, revives = 0, ghost = 0, held = 0, air = false, caught = false, done = false, zone = home or 1,
		taken = {}, near = {}, chunks = {},
	}
	if from > 0 then
		S.clear(s, S.ROOM.zone) -- у ворот мира хранителю и саням нужно место
	end
	return s
end

function S.chunk(s: State, index: number): { Track.Item }
	local c = s.chunks[index]
	if not c then
		c = if s.race then s.race.chunk(s.seed, index) else Track.chunk(s.seed, index, s.intro, s.stop)
		s.chunks[index] = c
		s.chunks[index - 4] = nil
	end
	return c
end

function S.itemX(item: Track.Item, t: number): number
	if item.kind == "roller" or item.kind == "swing" then
		return math.sin(t * 1.5 + (item.phase :: number)) * (item.move :: number)
	end
	return item.x
end

-- Гейзер и кристалл опасны половину времени.
function S.pulseOn(item: Track.Item, t: number): boolean
	return (t + (item.phase :: number)) % 2.4 < 1.2
end

-- На время сцены препятствия закрывали бы хранителя: сани и звери их больше не видят. Монеты, яйца, трамплин и пропасть остаются, кроме спасения.
local STAYS = { coin = true, egg = true, ramp = true, gap = true }
function S.clear(s: State, room: { number }, road: boolean?)
	local from, to = s.d - room[1], s.d + room[2]
	for index = math.max(0, math.floor(from / Track.CHUNK)), math.floor(to / Track.CHUNK) do
		for _, item in S.chunk(s, index) do
			local which = if road then item.kind == "ramp" or item.kind == "gap" else not STAYS[item.kind]
			if which and item.d > from and item.d - (if item.kind == "gap" then S.RAMP else 0) < to then
				s.taken[item.id] = true
			end
		end
	end
end

-- Сколько пойманные сани ещё скользят, пока их хватают.
function S.skid(s: State): number
	return math.min(Balance.SKID, s.v * 0.3)
end

-- Спасение после поимки: Большой Бо отбил хранителя и толкнул сани. Толчок это рывок на 3 с, и пока он длится, сани неуязвимы.
function S.revive(s: State)
	s.caught = false
	s.d += S.skid(s)
	s.lead = Balance.LEAD_MAX
	s.held = Balance.HELD
	s.ghost = 3
	s.revives += 1
	s.slow, s.mud = 0, 0
	s.nitro = math.max(s.nitro, 3)
	s.v = s.stats.cruise * 1.5
	s.y, s.vy, s.air = 0, 0, false -- поймать могли в прыжке, а сцена поимки ставит сани на дорогу
	S.clear(s, S.ROOM.saved)
	S.clear(s, S.ROOM.road, true)
end

function S.step(s: State, dt: number, input: Input): { Event }
	local events: { Event } = {}
	if input.revive and s.caught then
		S.revive(s)
	end
	if input.gift then
		s.energy = 1
	end
	if s.caught or s.done then
		return events
	end
	s.t += dt
	s.ghost = math.max(0, s.ghost - dt)
	s.held = math.max(0, s.held - dt)
	s.slow = math.max(0, s.slow - dt)
	s.boost = math.max(0, s.boost - dt)
	s.nitro = math.max(0, s.nitro - dt)
	s.mud = math.max(0, s.mud - dt)
	s.magnet = math.max(0, s.magnet - dt)

	-- Скорость вперёд.
	local cruise = if s.intro then 86 else s.stats.cruise
	local target = cruise
	if s.slow > 0 then
		target *= 0.42
	elseif s.nitro > 0 then
		target *= 1.5
	elseif s.boost > 0 then
		target *= 1.38
	elseif s.mud > 0 then
		target *= 0.72
	end
	local rate = if s.v > target then 3.2 else 1.9
	s.v += (target - s.v) * math.min(1, rate * dt)
	local before = s.d
	s.d += s.v * dt

	-- Руль.
	local side = (40 + s.v * 0.13) * math.clamp(input.steer, -1, 1)
	s.vx += (side - s.vx) * math.min(1, 9 * dt)
	s.x = math.clamp(s.x + s.vx * dt, -HALF + SLED, HALF - SLED)

	-- Прыжок.
	if input.jump and not s.air then
		s.air = true
		s.vy = 44
		table.insert(events, { kind = "jump" })
	end
	if s.air then
		s.vy -= 105 * dt
		s.y += s.vy * dt
		if s.y <= 0 then
			s.y = 0
			s.vy = 0
			s.air = false
			table.insert(events, { kind = "land" })
		end
	end

	-- Рывок тратит всё, что накоплено: неполная шкала даёт рывок короче.
	if input.nitro and s.energy >= S.MIN_ENERGY and s.nitro <= 0 then
		s.nitro = s.stats.nitro * s.energy
		s.energy = 0
		s.slow = 0
		table.insert(events, { kind = "nitro" })
	end

	-- Предметы на пройденном отрезке.
	for index = math.floor((before - 60) / Track.CHUNK), math.floor((s.d + 6) / Track.CHUNK) do
		if index >= 0 then
			for _, item in S.chunk(s, index) do
				if not s.taken[item.id] then
					S.touch(s, item, before, events)
				end
			end
		end
	end

	S.chase(s, dt, events)

	-- Йети.
	local pace = if s.race then s.race.pace(s.t) else Balance.chasePace(s.d, s.t, s.from)
	if s.intro then
		-- В первой погоне йети то догоняет, то отстаёт, но не ловит.
		local want = if s.slow > 0 then 11 else 36 + 17 * math.cos(s.t * 0.6)
		s.lead += (want - s.lead) * math.min(1, 0.9 * dt)
		if s.d >= S.INTRO_END then
			s.done = true
			table.insert(events, { kind = "finish" })
		end
	else
		local gain = (s.v - pace) * dt
		s.lead = math.min(Balance.LEAD_MAX, s.lead + if s.held > 0 then math.max(0, gain) else gain) -- пока Бо держит хранителя, тот не приближается. На границе мира остаток не сгорает: новый выходит, но догонять начинает после
		if s.lead <= 0 and s.ghost <= 0 then
			s.lead = 0
			s.caught = true
			S.clear(s, S.ROOM.caught)
			table.insert(events, { kind = "caught" })
		end
	end

	if s.race then
		if s.t >= s.race.time and not s.caught then
			s.done = true
			table.insert(events, { kind = "finish" })
		end
		return events
	end
	if s.stop and s.d >= s.stop and not s.caught then
		s.done, s.ended = true, s.d
		table.insert(events, { kind = "gate", value = s.zone + 1 })
	end
	local zone = Zones.indexAt(s.d)
	if zone ~= s.zone then
		s.zone = zone
		s.boost = math.max(s.boost, 1.2)
		s.ghost = math.max(s.ghost, S.SAFE)
		S.clear(s, S.room(s))
		table.insert(events, { kind = "zone", value = zone })
	end
	return events
end

-- Дикий зверь: появляется впереди, петляет, приручается, если держаться за ним.
function S.chase(s: State, dt: number, events: { Event })
	if s.intro or s.race then
		return
	end
	local w = s.wild
	if not w then
		local spot = Track.wildOf(s.seed)[s.wildNext]
		if spot and s.d > spot.d - 90 then
			s.wildNext += 1
			if spot.pet ~= "" and not s.tamed[spot.zone] and s.d < spot.d + 200 then
				s.wild = { zone = spot.zone, pet = spot.pet, x = 0, gap = 90, meter = 0, t = 0, phase = spot.phase, rarity = PetData.pets[spot.pet].rarity }
				table.insert(events, { kind = "wild", value = spot.zone })
			end
		end
		return
	end
	w.t += dt
	-- Чем реже зверь, тем шире и чаще петляет.
	local swing = HALF - 9
	w.x = math.sin(w.t * (0.75 + 0.18 * w.rarity) + w.phase) * swing * (0.55 + 0.11 * w.rarity)
	w.gap += (20 - w.gap) * math.min(1, 1.7 * dt)
	local close = w.gap < 34 and math.abs(w.x - s.x) < 7.5 and s.slow <= 0
	w.meter = math.clamp(w.meter + (if close then dt / S.TAME[w.rarity] else -dt * 0.18), 0, 1)
	if w.meter >= 1 then
		s.wild = nil
		s.tamed[w.zone] = true
		table.insert(s.got, w.zone)
		s.energy = 1
		s.boost = math.max(s.boost, 1.2)
		table.insert(events, { kind = "tamed", value = w.zone })
	elseif w.t > S.PATIENCE[w.rarity] then
		s.wild = nil
		s.lost = w.zone
		table.insert(events, { kind = "escaped", value = w.zone })
	end
end

function S.touch(s: State, item: Track.Item, before: number, events: { Event })
	local x = S.itemX(item, s.t)
	local dx = math.abs(x - s.x)
	if item.kind == "coin" then
		local reach = s.stats.magnet + (if s.magnet > 0 then 16 else 0)
		if item.d > before - 6 and item.d < s.d + 5 + reach * 0.4 and dx < reach and math.abs(item.y - 2 - s.y) < 6 + reach * 0.4 then
			s.taken[item.id] = true
			s.coins += Zones.list[item.zone].coin * Balance.comboMult(s.combo)
			s.coinCount += 1
			s.energy = math.min(1, s.energy + (if s.race then 0.02 else 0.007)) -- в гонке монеты дают только силы на рывок
			table.insert(events, { kind = "coin", item = item })
		end
	elseif item.kind == "egg" then
		if item.d > before - 6 and item.d < s.d + 6 and dx < item.r + SLED + 1.5 then
			s.taken[item.id] = true
			table.insert(s.eggs, item.id)
			table.insert(events, { kind = "egg", item = item })
		end
	elseif item.kind == "power" or item.kind == "rage" then
		if item.d > before - 6 and item.d < s.d + 6 and dx < item.r + SLED + 1.5 then
			s.taken[item.id] = true
			local what = item.model or "rage"
			if what == "shield" then
				s.shields += 1
			elseif what == "magnet" then
				s.magnet = 7
			else
				-- Ярость: упряжка сносит всё на пути.
				s.nitro = math.max(s.nitro, if item.kind == "rage" then 5.2 else 3)
				s.slow = 0
			end
			table.insert(events, { kind = if what == "rage" then "rage" else what .. "_up", item = item })
		end
	elseif item.kind == "mud" then
		if item.d + 8 > before and item.d - 8 < s.d and dx < item.r and s.y < item.h and s.nitro <= 0 then
			if s.mud <= 0 then
				table.insert(events, { kind = "mud", item = item })
			end
			s.mud = 0.25
		end
	elseif item.d + 4 > before and item.d - 4 < s.d then
		if item.kind == "boost" then
			if dx < item.r + SLED and s.y < item.h then
				s.taken[item.id] = true
				s.boost = 1.6
				s.energy = math.min(1, s.energy + 0.08)
				table.insert(events, { kind = "boost", item = item })
			end
		elseif item.kind == "ramp" then
			if s.y < 3 then
				s.taken[item.id] = true
				s.air = true
				s.vy = 56
				table.insert(events, { kind = "ramp", item = item })
			end
		elseif item.kind == "bounce" then
			if dx < item.r + SLED and s.y < 3 then
				s.taken[item.id] = true
				s.air = true
				s.vy = 60
				table.insert(events, { kind = "bounce", item = item })
			end
		elseif item.kind == "pulse" and not S.pulseOn(item, s.t) then
			return
		elseif item.kind == "block" or item.kind == "roller" or item.kind == "swing" or item.kind == "pulse" or item.kind == "drop" then
			if dx < item.r + SLED - 1 and s.y < item.h then
				s.taken[item.id] = true
				if s.nitro > 0 or s.ghost > 0 then
					s.smashCount += 1
					table.insert(events, { kind = "smash", item = item })
				elseif s.shields > 0 then
					s.shields -= 1
					table.insert(events, { kind = "shield", item = item })
				else
					s.crashes += 1
					s.slow = 0.85
					s.boost = 0
					s.combo = 0
					s.v *= 0.5
					table.insert(events, { kind = "crash", item = item })
				end
			elseif not s.near[item.id] and dx < item.r + SLED + 4 and s.d > item.d then
				s.near[item.id] = true
				s.nearCount += 1
				s.combo += 1
				s.topCombo = math.max(s.topCombo, s.combo)
				s.energy = math.min(1, s.energy + 0.05)
				table.insert(events, { kind = "near", item = item, value = s.combo })
			end
		end
	end
end

return S
