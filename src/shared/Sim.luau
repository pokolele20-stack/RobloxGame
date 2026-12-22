--!strict
-- Физика заезда: сани, йети, столкновения. Один шаг — чистая функция над состоянием,
-- поэтому её же гоняет бот в tools/test, а клиент только рисует.
local Zones = require(script.Parent.Zones)
local Balance = require(script.Parent.Balance)
local Track = require(script.Parent.Track)

export type Input = { steer: number, jump: boolean, nitro: boolean }
export type Event = { kind: string, item: Track.Item?, value: number? }
export type State = {
	seed: number, intro: boolean, stats: Balance.RunStats,
	t: number, d: number, x: number, vx: number, y: number, vy: number, v: number,
	lead: number, slow: number, boost: number, nitro: number, energy: number,
	shields: number, coins: number, coinCount: number, eggs: { number }, combo: number,
	ghost: number, air: boolean, caught: boolean, done: boolean, zone: number,
	taken: { [number]: boolean }, near: { [number]: boolean }, chunks: { [number]: { Track.Item } },
}

local S = {}
local HALF = Balance.TRACK_HALF
local SLED = 3.2
S.INTRO_END = 1950

function S.new(seed: number, stats: Balance.RunStats, intro: boolean?): State
	return {
		seed = seed, intro = intro == true, stats = stats,
		t = 0, d = 0, x = 0, vx = 0, y = 0, vy = 0, v = 20,
		lead = if intro then 60 else Balance.LEAD_START, slow = 0, boost = 0, nitro = 0, energy = 0.5,
		shields = stats.shields, coins = 0, coinCount = 0, eggs = {}, combo = 0,
		ghost = 0, air = false, caught = false, done = false, zone = 1,
		taken = {}, near = {}, chunks = {},
	}
end

function S.chunk(s: State, index: number): { Track.Item }
	local c = s.chunks[index]
	if not c then
		c = Track.chunk(s.seed, index, s.intro)
		s.chunks[index] = c
		s.chunks[index - 4] = nil
	end
	return c
end

function S.itemX(item: Track.Item, t: number): number
	if item.kind == "roller" then
		return math.sin(t * 1.5 + (item.phase :: number)) * (item.move :: number)
	end
	return item.x
end

-- Воскрешение после поимки: йети отброшен, сани на 3 секунды неуязвимы.
function S.revive(s: State)
	s.caught = false
	s.lead = Balance.LEAD_MAX
	s.ghost = 3
	s.slow = 0
	s.boost = 1.5
end

function S.step(s: State, dt: number, input: Input): { Event }
	local events: { Event } = {}
	if s.caught or s.done then
		return events
	end
	s.t += dt
	s.ghost = math.max(0, s.ghost - dt)
	s.slow = math.max(0, s.slow - dt)
	s.boost = math.max(0, s.boost - dt)
	s.nitro = math.max(0, s.nitro - dt)

	-- Скорость вперёд.
	local cruise = if s.intro then 86 else s.stats.cruise
	local target = cruise
	if s.slow > 0 then
		target *= 0.42
	elseif s.nitro > 0 then
		target *= 1.5
	elseif s.boost > 0 then
		target *= 1.38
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

	-- Нитро тратит полную шкалу.
	if input.nitro and s.energy >= 1 and s.nitro <= 0 then
		s.energy = 0
		s.nitro = s.stats.nitro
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

	-- Йети.
	local pace = Balance.yetiPace(s.d)
	if s.intro then
		-- В первой погоне йети держится рядом и не догоняет.
		local want = if s.slow > 0 then 22 else 48
		s.lead += (want - s.lead) * math.min(1, 0.9 * dt)
		if s.d >= S.INTRO_END then
			s.done = true
			table.insert(events, { kind = "finish" })
		end
	else
		s.lead = math.min(Balance.LEAD_MAX, s.lead + (s.v - pace) * dt)
		if s.lead <= 0 and s.ghost <= 0 then
			s.lead = 0
			s.caught = true
			table.insert(events, { kind = "caught" })
		end
	end

	local zone = Zones.indexAt(s.d)
	if zone ~= s.zone then
		s.zone = zone
		s.boost = math.max(s.boost, 1.2)
		table.insert(events, { kind = "zone", value = zone })
	end
	return events
end

function S.touch(s: State, item: Track.Item, before: number, events: { Event })
	local x = S.itemX(item, s.t)
	local dx = math.abs(x - s.x)
	if item.kind == "coin" then
		local reach = s.stats.magnet
		if item.d > before - 6 and item.d < s.d + 5 + reach * 0.4 and dx < reach and math.abs(item.y - 2 - s.y) < 6 + reach * 0.4 then
			s.taken[item.id] = true
			s.coins += Zones.list[item.zone].coin
			s.coinCount += 1
			s.energy = math.min(1, s.energy + 0.007)
			table.insert(events, { kind = "coin", item = item })
		end
	elseif item.kind == "egg" then
		if item.d > before - 6 and item.d < s.d + 6 and dx < item.r + SLED + 1.5 then
			s.taken[item.id] = true
			table.insert(s.eggs, item.id)
			table.insert(events, { kind = "egg", item = item })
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
		elseif item.kind == "block" or item.kind == "roller" then
			if dx < item.r + SLED - 1 and s.y < item.h then
				s.taken[item.id] = true
				if s.nitro > 0 or s.ghost > 0 then
					table.insert(events, { kind = "smash", item = item })
				elseif s.shields > 0 then
					s.shields -= 1
					table.insert(events, { kind = "shield", item = item })
				else
					s.slow = 0.85
					s.boost = 0
					s.combo = 0
					s.v *= 0.5
					table.insert(events, { kind = "crash", item = item })
				end
			elseif not s.near[item.id] and dx < item.r + SLED + 4 and s.d > item.d then
				s.near[item.id] = true
				s.combo += 1
				s.energy = math.min(1, s.energy + 0.05)
				table.insert(events, { kind = "near", item = item, value = s.combo })
			end
		end
	end
end

return S
