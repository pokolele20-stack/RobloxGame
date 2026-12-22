--!strict
-- Трасса из числа-зерна. Клиент и сервер получают одинаковые препятствия, монеты и яйца.
-- Чистый Luau без Roblox Random, чтобы тот же файл работал в tools/test.
local Zones = require(script.Parent.Zones)
local Balance = require(script.Parent.Balance)

export type Item = {
	kind: string, -- block | roller | coin | boost | egg | ramp | gap
	d: number,
	x: number,
	r: number, -- полуширина
	h: number, -- высота, выше которой можно перелететь
	y: number, -- высота монеты или яйца
	model: string?,
	move: number?, -- размах качения
	phase: number?,
	zone: number,
	id: number,
}

local T = {}
T.CHUNK = 200
local HALF = Balance.TRACK_HALF

local function rng(seed: number)
	local s = (seed * 48271 + 11) % 2147483647
	if s <= 0 then
		s += 2147483646
	end
	return function(): number
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end
T.rng = rng

-- Повороты и холмы: смещение оси трассы на расстоянии d.
function T.curve(d: number): (number, number)
	local k = math.clamp((d - 150) / 400, 0, 1)
	local x = (math.sin(d / 310) * 46 + math.sin(d / 137 + 1.3) * 14) * k
	local y = (math.sin(d / 240 + 0.6) * 9 + math.sin(d / 97) * 2.5) * k
	return x, y
end

-- Содержимое куска трассы номер index (с нуля). intro — погоня первой минуты.
function T.chunk(seed: number, index: number, intro: boolean?): { Item }
	local items: { Item } = {}
	local from = index * T.CHUNK
	local zone = Zones.indexAt(from + T.CHUNK / 2)
	local z = Zones.list[zone]
	local rand = rng(seed + index * 7919)
	local n = 0
	local function add(kind: string, d: number, x: number, r: number, h: number, y: number, model: string?): Item
		n += 1
		local item: Item = { kind = kind, d = d, x = x, r = r, h = h, y = y, model = model, zone = zone, id = index * 1000 + n }
		table.insert(items, item)
		return item
	end
	local function coins(d: number, x: number, count: number, x2: number?, arc: number?)
		for i = 0, count - 1 do
			local t = if count > 1 then i / (count - 1) else 0
			local y = 2.2 + (if arc then math.sin(t * math.pi) * arc else 0)
			add("coin", d + i * 9, x + ((x2 or x) - x) * t, 1.4, 99, y)
		end
	end

	if intro then
		-- Погоня: 3 препятствия, ускорение и трамплин. Остальное — монеты.
		if index == 1 then
			coins(from + 20, 0, 8)
			add("block", from + 150, -9, 6, 7, 0, z.obstacle[1])
		elseif index == 2 then
			coins(from + 10, 12, 8)
			add("boost", from + 120, 8, 6, 2, 0)
		elseif index == 3 then
			add("block", from + 60, 12, 6, 7, 0, z.obstacle[1])
			coins(from + 80, -12, 10)
		elseif index == 4 then
			add("block", from + 40, -4, 6, 7, 0, z.obstacle[2])
			coins(from + 60, 0, 10)
		elseif index == 5 then
			add("ramp", from + 60, 0, HALF, 99, 0)
			add("gap", from + 78, 0, HALF, 4, 0).move = 60
			coins(from + 70, 0, 9, 0, 16)
		elseif index >= 6 then
			coins(from + 10, (rand() - 0.5) * 20, 12, (rand() - 0.5) * 20)
		end
		return items
	end

	if index == 0 then
		coins(120, 0, 6)
		return items
	end

	-- Ряды препятствий на расстоянии примерно одной секунды езды.
	local step = math.clamp(Balance.yetiPace(from) * (1.15 - math.min(0.35, from / 40000)), 62, 190)
	local d = from + step * (0.2 + rand() * 0.3)
	local gapHere = index % 4 == 3
	local eggAt = if index % 2 == 1 then from + T.CHUNK * (0.3 + rand() * 0.4) else nil
	while d < from + T.CHUNK - 8 do
		local roll = rand()
		local model = z.obstacle[1 + math.floor(rand() * #z.obstacle)]
		if gapHere and d > from + 70 and d < from + 130 then
			add("ramp", d, 0, HALF, 99, 0)
			add("gap", d + 18, 0, HALF, 4, 0).move = 46
			coins(d + 10, 0, 7, 0, 14)
			gapHere = false
			d += 90
		elseif roll < 0.34 then
			local x = (rand() - 0.5) * (HALF * 2 - 14)
			add("block", d, x, 5.5, 7, 0, model)
			local side = if x > 0 then x - 14 else x + 14
			coins(d - 18, side, 5)
		elseif roll < 0.62 then
			-- Стена с проходом.
			local free = 1 + math.floor(rand() * 4)
			for lane = 1, 4 do
				if lane ~= free then
					add("block", d, -HALF + (lane - 0.5) * HALF / 2, 5.6, 7, 0, model)
				end
			end
			coins(d - 9, -HALF + (free - 0.5) * HALF / 2, 4)
		elseif roll < 0.78 then
			local item = add("roller", d, 0, 5, 7, 0, z.obstacle[1])
			item.move = HALF - 8
			item.phase = rand() * 6.28
		elseif roll < 0.9 then
			add("boost", d, (rand() - 0.5) * 34, 6, 2, 0)
		else
			coins(d, (rand() - 0.5) * 36, 9, (rand() - 0.5) * 36)
		end
		d += step * (0.85 + rand() * 0.4)
	end
	if eggAt then
		-- Яйцо лежит в воздухе с одного из краёв: за ним надо свернуть.
		local x = (if rand() < 0.5 then -1 else 1) * (10 + rand() * 12)
		add("egg", eggAt, x, 3.4, 99, 3)
	end
	return items
end

-- Сколько монеток лежит до расстояния d и сколько стоит каждая (для проверки на сервере).
function T.coinValueUpTo(seed: number, d: number, intro: boolean?): number
	local total = 0
	for index = 0, math.floor(d / T.CHUNK) do
		for _, item in T.chunk(seed, index, intro) do
			if item.kind == "coin" and item.d <= d then
				total += Zones.list[item.zone].coin
			end
		end
	end
	return total
end

return T
