--!strict
-- Трасса из числа-зерна. Клиент и сервер получают одинаковые препятствия, монеты и яйца.
-- Чистый Luau без Roblox Random, чтобы тот же файл работал в tools/test.
local Zones = require(script.Parent.Zones)
local Balance = require(script.Parent.Balance)
local PetData = require(script.Parent.PetData)
local Strike = require(script.Parent.Strike)
local Hills = require(script.Parent.Hills)
local Pieces = require(script.Parent.Pieces)
local Fork = require(script.Parent.Fork)

export type Item = {
	kind: string, -- препятствия миров описаны в Pieces, остальное: block | log | bar | roller | swing | pulse | drop | mud | bounce | coin | boost | power | rage | egg | ramp | gap
	d: number,
	x: number,
	r: number, -- полуширина
	h: number, -- высота, выше которой можно перелететь
	y: number, -- высота монеты или яйца
	model: string?, -- роль модели мира (o1, o2, r, s) или вид подарка
	move: number?, -- размах качения
	phase: number?,
	zone: number,
	id: number,
	cue: number?, -- когда проснулся (Pieces)
	on: number?, -- сколько секунд сани на нём едут
	side: number?, -- на какой из двух дорог развилки лежит
}

local T = {}
T.CHUNK = 200
local HALF, LANE = Balance.TRACK_HALF, Balance.LANE
T.WIDE = 6.4 -- полуширина препятствия на одну полосу

-- Пробная укладка: нужна только длина.
local function nothing(...: any): any
	return {}
end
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

local function wind(d: number): (number, number)
	local k = math.clamp((d - 150) / 400, 0, 1)
	return (math.sin(d / 310) * 46 + math.sin(d / 137 + 1.3) * 14) * k, (math.sin(d / 240 + 0.6) * 9 + math.sin(d / 97) * 2.5) * k
end
-- На горке дорога прямая, а земля вокруг ровная: модель горки одна на всю её длину.
local straight: { { x: number, slope: number, y: number } } = {}
for i, h in Hills.list do
	local x0, y0 = wind(h.a)
	local x1, y1 = wind(h.foot)
	straight[i] = { x = x0, slope = (x1 - x0) / (h.foot - h.a), y = (y0 + y1) / 2 }
end
-- Повороты и холмы: смещение оси трассы на расстоянии d. plain: без горок, то есть высота земли вокруг.
function T.curve(d: number, plain: boolean?): (number, number)
	local x, y = wind(d)
	local h = Hills.at(d)
	if h then
		local u = if d < h.a then (d - h.from) / (h.a - h.from) elseif d > h.foot then (h.to - d) / (h.to - h.foot) else 1
		local line = straight[h.id]
		u *= u * (3 - 2 * u)
		x += (line.x + line.slope * (d - h.a) - x) * u
		y += (line.y - y) * u
	end
	return x, if plain then y else y + Hills.height(d)
end

-- Дикие звери: не больше одного на мир, в первом мире всегда, в остальных через раз (pet == "" значит пусто). Зверь ждёт на расстоянии d, дальше бежит перед санями.
export type Wild = { zone: number, d: number, pet: string, phase: number }
local CHANCE = { 55, 28, 13, 4 }
T.CHANCE, T.SHOWS = CHANCE, 0.55 -- какой редкости дикий зверь и как часто он вообще есть (в первом мире всегда)
function T.wild(seed: number): { Wild }
	local rand = rng(seed * 17 + 3)
	rand()
	local out: { Wild } = {}
	for zone, z in Zones.list do
		local stop = if Zones.list[zone + 1] then Zones.list[zone + 1].start else z.start + 6000
		local at, rarity = rand() * 100, 1
		for i, w in CHANCE do
			at -= w
			if at < 0 then
				rarity = i
				break
			end
		end
		local pet = ""
		for _, id in PetData.order do
			if PetData.pets[id].zone == zone and PetData.pets[id].rarity == rarity then
				pet = id
			end
		end
		if rand() > T.SHOWS and zone > 1 then
			pet = ""
		end
		-- В первом мире зверь близко: его видно уже во втором заезде. В остальных в ближней половине, куда доезжают от ворот.
		local from = if zone == 1 then 700 else z.start + 400
		local d = math.floor(from + rand() * (stop - from - 500) * (if zone == 1 then 0.15 else 0.55))
		local hill = Hills.over(d - 100, d + Balance.paceAt(d) * 8)
		if hill then -- по горке не бегает
			d = math.floor(hill.to + 100)
		end
		out[zone] = { zone = zone, d = d, pet = pet, phase = rand() * 6.28 }
	end
	return out
end

-- Содержимое куска трассы номер index (с нуля). intro — погоня первой минуты.
-- stop: за этим местом закрытые ворота, на торможении ничего не лежит.
function T.chunk(seed: number, index: number, intro: boolean?, stop: number?): { Item }
	local items = T.fill(seed, index, intro)
	if stop and (index + 1) * T.CHUNK > stop then
		for i = #items, 1, -1 do
			if items[i].d > stop then
				table.remove(items, i)
			end
		end
	end
	return items
end
function T.fill(seed: number, index: number, intro: boolean?): { Item }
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
			if d + i * 9 >= from + T.CHUNK then
				break -- дальше своего куска монеты не лежат: там чужие препятствия
			end
			add("coin", d + i * 9, x + ((x2 or x) - x) * t, 1.4, 99, y)
		end
	end
	local function wall(d: number, free: number?)
		for lane = -1, 1 do
			if lane ~= free then
				add("block", d, lane * LANE, T.WIDE, 7, 0, if rand() < 0.5 then "o1" else "o2")
			end
		end
	end

	-- Любая из трёх полос, и любая другая.
	local function some(): number
		return math.floor(rand() * 3) - 1
	end
	local function other(lane: number): number
		return (lane + 2 + math.floor(rand() * 2)) % 3 - 1
	end

	if intro then
		-- Погоня учит по одному действию: объехать, прыгнуть, пробить рывком. Дальше «ярость» сквозь две стены и трамплин через пропасть.
		if index == 1 then
			coins(from + 20, 0, 8)
			coins(from + 128, LANE, 7) -- сани выходят из фильма за двадцать studs до этого места: препятствие ставить рано
		elseif index == 2 then
			add("boost", from + 40, LANE, 6, 2, 0)
			add("block", from + 60, 0, T.WIDE, 7, 0, "o2") -- здесь учится руль
			coins(from + 60, LANE, 8, 0)
			add("block", from + 170, LANE, T.WIDE, 7, 0, "o2")
		elseif index == 3 then
			wall(from + 130)
			coins(from + 112, 0, 5, 0, 9)
		elseif index == 4 then
			coins(from + 20, -LANE, 6, 0)
			wall(from + 150)
		elseif index == 5 then
			add("rage", from + 90, 0, HALF, 99, 3)
			coins(from + 100, 0, 6)
			wall(from + 190)
		elseif index == 6 then
			wall(from + 100)
			coins(from + 110, -LANE, 6, LANE)
		elseif index == 7 then
			add("ramp", from + 62, 0, HALF, 99, 0)
			add("gap", from + 80, 0, HALF, 4, 0).move = 60
		end -- дальше пропасти первая погоня не едет
		return items
	end

	if index == 0 then
		coins(120, 0, 6)
		return items
	end

	-- Крутой поворот пуст: на нём одни монеты. На первой дуге они по внутренней полосе, на второй посередине: каждое нажатие уводит на одну полосу.
	local turn = T.turnOver(seed, from - 400, from + T.CHUNK + 400)
	if turn then
		for n = 1, 2 do
			local at, side = Fork.corner(turn, n)
			for i = 0, 6 do
				local d = at + turn.arc * (0.3 + 0.1 * i)
				if d >= from and d < from + T.CHUNK then
					add("coin", d, if n == 1 then side * LANE else 0, 1.4, 99, 2.2)
				end
			end
		end
	end

	-- На горке одни монеты: дорожка вверх посередине и по дуге над каждой полосой в полёте.
	local hill = Hills.over(from, from + T.CHUNK)
	if hill then
		local function trail(a: number, b: number, count: number, x: number)
			for i = 0, count - 1 do
				local at = a + (b - a) * i / (count - 1)
				if at >= from and at < from + T.CHUNK then
					add("coin", at, x, 1.4, 99, 2.2)
				end
			end
		end
		trail(hill.a + 14, hill.crest - 14, 6, 0)
		for lane = -1, 1 do
			trail(hill.lip + 24, hill.land - 24, 6, lane * LANE)
		end
	end

	-- Развилка: у каждой из двух дорог своё. Номера от 700, обычные предметы куска до них не доходят.
	local fork = T.forkOver(seed, from, from + T.CHUNK)
	if fork then
		local count = 700
		Fork.fill(fork, rng(seed * 7 + fork.id * 911), function(side: number)
			return function(kind: string, d: number, x: number, r: number, h: number, y: number, model: string?): any
				count += 1
				if d >= from and d < from + T.CHUNK then
					table.insert(items, { kind = kind, d = d, x = x + side * Fork.base(fork, d), r = r, h = h, y = y, model = model, zone = zone, id = index * 1000 + count, side = side })
				end
				return nil
			end
		end)
	end

	-- Большое препятствие мира. Хвост прошлого заходит в этот кусок: до него дорога уже занята.
	local piece = T.piece(seed, index)
	local tail = T.piece(seed, index - 1)
	if piece then
		local rand2 = rng(seed * 3 + index * 6011)
		rand2()
		Pieces.place(piece.which, piece.from, Balance.paceAt(from), rand2, add, function(at: number, x: number, count: number, x2: number?, arc: number?)
			for i = 0, count - 1 do
				local u = if count > 1 then i / (count - 1) else 0
				add("coin", at + i * 9, x + ((x2 or x) - x) * u, 1.4, 99, 2.2 + (if arc then math.sin(u * math.pi) * arc else 0))
			end
		end)
	end

	-- Там, где бежит дикий зверь, стен нет: только одиночные препятствия.
	local calm = false
	for _, w in T.wildOf(seed) do
		if w.pet ~= "" and from + T.CHUNK > w.d and from < w.d + Balance.paceAt(w.d) * 8 then
			calm = true
		end
	end

	-- Ряды препятствий на расстоянии полутора секунд езды, к дальним мирам секунды. Отступы от краёв куска держат этот промежуток и на стыке.
	local pace = Balance.paceAt(from)
	local step = math.clamp(pace * (1.45 - math.min(0.4, from / 200000)), 72, 190)
	-- Между двумя стенами хватает времени переехать от края до края: в дальних мирах ряды иначе сходились на 0,75 с.
	local cross = pace * 0.85
	local d = math.max(from + step * (0.3 + rand() * 0.2), from - step * 0.33 + cross)
	if tail then
		d = math.max(d, tail.to + math.max(step * 0.75, cross))
	end
	if index % 8 == 4 then
		d = math.max(d, from - T.CHUNK + 117 + pace * 1.6) -- сюда приземляются из пропасти прошлого куска
	end
	local last = if piece then piece.from - math.max(step * 0.75, cross) else math.huge -- перед большим препятствием тоже нужен разгон
	local border = z.start > from - T.CHUNK and z.start > 0 or Zones.indexAt(from + T.CHUNK) > zone -- у ворот мира пропасти нет: там стартуют
	local giants = T.giantsOf(seed)
	-- Перед великаном пропасти нет подольше: иначе сани прилетят к удару с трамплина.
	local gapHere = index % 8 == 3 and not calm and not border and not T.giantAt(giants, from + 50, from + 210 + pace * 1.6) and not Hills.over(from + 50, from + 210 + pace * 1.6) and not T.forkOver(seed, from + 30, from + 210 + pace * 1.6) and not T.turnOver(seed, from + 30 - pace, from + 210 + pace * 2.6)
	-- Одно яйцо на 20–48 кусков, чем дальше мир, тем реже: за заезд попадается одно-два.
	local eggAt = if index == 1 or (index + seed) % (16 + 4 * zone) == 7 then from + T.CHUNK * (0.3 + rand() * 0.4) else nil
	-- У ворот мира пусто: камера наезжает на замок, а потом возвращается к саням, и врезаться в это время было бы нечестно.
	local function quiet(at: number): boolean
		for _, zone in Zones.list do
			if zone.start > 0 and at > zone.start - pace * 1.35 - 40 and at < zone.start + pace * 0.8 then
				return true
			end
		end
		return false
	end
	while d < math.min(last, from + T.CHUNK - step * 0.33) do
		local ahead = Hills.over(d, d + 8)
		if ahead then
			d = ahead.to + 1
			continue
		end
		if fork and d > fork.from - step * 0.6 and d < fork.to + step * 0.4 then
			d = fork.to + step * 0.4
			continue
		end
		if turn and d > turn.from - pace * 1.3 and d < turn.to + pace * 0.8 then
			d = turn.to + pace * 0.8
			continue
		end
		if T.giantAt(giants, d, d + 6) or quiet(d) then
			-- Здесь бьёт великан или стоят ворота: ничего, кроме монет, на дороге нет.
			coins(d, some() * LANE, 4)
			d += step * (0.85 + rand() * 0.4)
			continue
		end
		local roll = rand()
		if calm then
			roll = roll * 0.24
		end
		if gapHere and d + step * 0.85 > from + 130 then
			d = math.max(d, from + 72) -- на быстрых санях ряды реже: следующий прошёл бы мимо места для пропасти
		end
		if gapHere and d > from + 70 and d < from + 130 then
			d = math.round((d - 2) / 20) * 20 + 2 -- край пропасти совпадает со стыком плит дороги
			add("ramp", d, 0, HALF, 99, 0)
			add("gap", d + 18, 0, HALF, 4, 0).move = 40
			coins(d + 10, 0, 7, 0, 14)
			gapHere = false
			d += pace * 1.6 + 20 -- длина полёта с трамплина
		elseif roll < 0.24 then
			local lane = some()
			add("block", d, lane * LANE, T.WIDE, 7, 0, if rand() < 0.5 then "o1" else "o2")
			coins(d - 18, other(lane) * LANE, 5)
		elseif roll < 0.46 then
			-- Стена с проходом.
			local free = some()
			wall(d, free)
			coins(d - 9, free * LANE, 4)
		elseif roll < 0.58 and (d > T.EASY or zone > 1) then
			-- Низкая балка через всю дорогу: пригнуться.
			add("bar", d, 0, HALF, 99, 0, "beam")
			coins(d - 18, some() * LANE, 5)
		elseif roll < 0.66 then
			local item = add("roller", d, 0, 5, 7, 0, "r")
			item.move = HALF - 8
			item.phase = rand() * 6.28
		elseif roll < 0.84 then
			local lane = some()
			local x = lane * LANE
			if z.special == "bounce" then
				add("bounce", d, x, 6, 2, 0, "s")
				coins(d + 6, x, 7, x, 15)
			elseif z.special == "mud" then
				add("mud", d, x, 9, 0.5, 0, "s")
				coins(d - 18, other(lane) * LANE, 5)
			elseif z.special == "swing" then
				if d < z.start + 140 then
					coins(d, 0, 9) -- у ворот арку не ставим: хранителю негде приземлиться между ними
				else
					local item = add("swing", d, 0, 4.6, 99, 0, "s")
					item.move = HALF - 10
					item.phase = rand() * 6.28
				end
			else
				-- Два рядом: пышут или падают со сдвигом.
				local next = other(lane)
				add(z.special, d, x, T.WIDE, if z.special == "pulse" then 30 else 7, 0, "s").phase = rand() * 2.4
				add(z.special, d + 4, next * LANE, T.WIDE, if z.special == "pulse" then 30 else 7, 0, "s").phase = rand() * 2.4
				coins(d - 18, -(lane + next) * LANE, 5)
			end
		elseif roll < 0.92 then
			add("boost", d, some() * LANE, 6, 2, 0)
		else
			coins(d, some() * LANE, 9, some() * LANE)
		end
		d += step * (0.85 + rand() * 0.4)
	end
	-- Подарки и яйца встают только на свободное место, монеты внутри препятствий убираются.
	local function free(at: number, x: number, r: number): boolean
		for _, item in items do
			local long = if item.kind == "gap" or item.kind == "thin" or item.kind == "cap" or item.kind == "ramp" then item.move or 0 else 0
			if item.kind ~= "coin" and at > item.d - 14 and at < item.d + long + 14 and math.abs(item.x - x) < item.r + r + 1.5 then
				return false
			end
		end
		return true
	end
	local function gift(kind: string, at: number, x: number, model: string?)
		for try = 0, 9 do
			local d2 = from + 16 + (at - from - 16 + try * 37) % (T.CHUNK - 32)
			-- Под ударом великана подарок не лежит: Sim расчищает это место, и подобрать его было бы нельзя.
			for _, x2 in if T.giantAt(giants, d2 - 14, d2 + 14) or Hills.at(d2) or T.forkOver(seed, d2 - 14, d2 + 14) or T.turnOver(seed, d2 - 14 - pace, d2 + 14 + pace) then {} else { x, 0, -x } do
				if free(d2, x2, 3.4) then
					add(kind, d2, x2, 3.4, 99, 3, model)
					return
				end
			end
		end
	end
	if eggAt then
		-- Яйцо лежит в воздухе с одного из краёв: за ним надо свернуть.
		gift("egg", eggAt, (if rand() < 0.5 then -1 else 1) * LANE)
	elseif index % 4 == 2 then
		-- Подарок на дороге: ярость, щит или магнит.
		local which = 1 + math.floor(rand() * 3)
		gift("power", from + T.CHUNK * (0.25 + rand() * 0.5), some() * LANE, ({ "rage", "shield", "magnet" })[which])
	end
	if fork then -- ряд монет мог зайти на развилку: ни на одной из её дорог он не лежит
		for i = #items, 1, -1 do
			if not items[i].side and items[i].d > fork.at - 20 and items[i].d < fork.to then
				table.remove(items, i)
			end
		end
	end
	for i = #items, 1, -1 do
		local coin = items[i]
		if coin.kind == "coin" and coin.y < 9 then
			for _, item in items do
				if (item.kind == "block" or item.kind == "ball" or item.kind == "column" or item.kind == "drop" or item.kind == "pulse") and math.abs(item.d - coin.d) < 7 and math.abs(item.x - coin.x) < item.r + 1.2 then
					table.remove(items, i)
					break
				end
			end
		end
	end
	return items
end

-- Большое препятствие, которое начинается в этом куске: какое, откуда и докуда. Через кусок, рядом с воротами, великанами и дикими зверями нет.
export type Piece = { which: string, from: number, to: number }
T.EASY = 900 -- до этого места новичку только простые препятствия
function T.piece(seed: number, index: number): Piece?
	if index < 1 or index % 2 == 0 or index % 8 == 3 then
		return nil
	end
	local from = index * T.CHUNK + 60
	local zone = Zones.indexAt(from)
	local pace = Balance.paceAt(index * T.CHUNK)
	local rand = rng(seed * 3 + index * 6011)
	local kinds = Pieces.OF[zone]
	local which = kinds[if rand() < 0.5 then 1 else 2]
	local to = Pieces.place(which, from, pace, rand, nothing, nothing)
	if from < T.EASY or T.giantAt(T.giantsOf(seed), from - 30, to + pace * 1.2) or Hills.over(from - 30, to + pace * 0.3) or T.forkOver(seed, from - pace * 0.8, to + pace * 1.2) or T.turnOver(seed, from - pace * 0.8, to + pace * 1.6) then
		return nil
	end
	for _, z in Zones.list do
		if z.start > 0 and to > z.start - pace * 1.6 - 60 and from < z.start + pace * 2 then
			return nil
		end
	end
	for _, w in T.wildOf(seed) do
		if w.pet ~= "" and to > w.d - 100 and from < w.d + Balance.paceAt(w.d) * 8 then
			return nil
		end
	end
	return { which = which, from = from, to = to }
end

-- Дикие звери, великаны, развилки и повороты трассы: chunk зовут сотни раз подряд с одним зерном.
-- Помним трассы всех, кто едет на сервере: посчитать одну заново стоит десятки миллисекунд, а сервер проигрывает игроков по очереди.
local KEEP = 24
local known: { [number]: any }, order: { number } = {}, {}
local lastSeed = -1
local lastWild: { Wild } = {}
local lastGiants: { Strike.Spot } = {}
local lastForks: { Fork.Fork } = {}
local lastTurns: { Fork.Turn } = {}
local forkNear: { [number]: Fork.Fork }, bendNear: { [number]: Fork.Bend } = {}, {} -- по кускам трассы
local function recall(seed: number)
	if lastSeed == seed then
		return
	end
	lastSeed = seed
	local old = known[seed]
	if old then
		lastWild, lastGiants, lastForks, lastTurns, forkNear, bendNear = old.wild, old.giants, old.forks, old.turns, old.forkNear, old.bendNear
		return
	end
	lastWild = T.wild(seed) :: { Wild }
	lastGiants = T.giants(seed, lastWild) :: { Strike.Spot }
	local bends: { Fork.Bend }
	lastForks, bends, lastTurns = T.ways(seed, lastWild, lastGiants)
	forkNear, bendNear = {}, {}
	for _, f in lastForks do
		for k = f.from // T.CHUNK, f.to // T.CHUNK do
			forkNear[k] = f
		end
	end
	for _, b in bends do
		for k = b.from // T.CHUNK, b.to // T.CHUNK do
			bendNear[k] = b
		end
	end
	known[seed] = { wild = lastWild, giants = lastGiants, forks = lastForks, turns = lastTurns, forkNear = forkNear, bendNear = bendNear }
	table.insert(order, seed)
	if #order > KEEP then
		known[table.remove(order, 1) :: number] = nil
	end
end
function T.wildOf(seed: number): { Wild }
	recall(seed)
	return lastWild
end
function T.giantsOf(seed: number): { Strike.Spot }
	recall(seed)
	return lastGiants
end

-- Великаны трассы. Туда, где бежит дикий зверь, не встают, а пропасти сами уступают им место (fill).
function T.giants(seed: number, wild: { Wild }): { Strike.Spot }
	return Strike.places(rng(seed * 29 + 71), function(a: number, b: number): number?
		for _, w in wild do
			local stop = w.d + Balance.paceAt(w.d) * 8
			if w.pet ~= "" and stop > a and w.d - 100 < b then
				return stop
			end
		end
		local hill = Hills.over(a, b)
		return if hill then hill.to else nil
	end)
end
-- Великан, чьё место задевает отрезок от d до stop.
function T.giantAt(giants: { Strike.Spot }, d: number, stop: number?): Strike.Spot?
	for _, spot in giants do
		if spot.d > d - 1200 then
			local a, b = Strike.room(spot)
			if a > (stop or d) then
				return nil
			elseif b > d then
				return spot
			end
		end
	end
	return nil
end

-- Развилки и дуги трассы: по очереди, между ними несколько секунд прямой. Там, где великан, горка, ворота или дикий зверь, их нет.
function T.ways(seed: number, wild: { Wild }, giants: { Strike.Spot }): ({ Fork.Fork }, { Fork.Bend }, { Fork.Turn })
	local rand = rng(seed * 41 + 19)
	rand()
	local forks: { Fork.Fork }, bends: { Fork.Bend }, turns: { Fork.Turn } = {}, {}, {}
	local beasts: { { from: number, to: number } } = {}
	for _, w in wild do
		if w.pet ~= "" then
			table.insert(beasts, { from = w.d - 100, to = w.d + Balance.paceAt(w.d) * 8 })
		end
	end
	-- Свободен ли отрезок. Возвращает, где кончается помеха.
	local function busy(a: number, b: number): number?
		for _, w in beasts do
			if w.to > a and w.from < b then
				return w.to
			end
		end
		local hill = Hills.over(a, b)
		if hill then
			return hill.to
		end
		local giant = T.giantAt(giants, a, b)
		if giant then
			local _, stop = Strike.room(giant)
			return stop
		end
		return nil
	end
	for zone, z in Zones.list do
		local pace = Balance.paceAt(z.start)
		local stop = if Zones.list[zone + 1] then Zones.list[zone + 1].start - 420 else z.start + 60000
		local d = if zone == 1 then T.EASY + rand() * 200 else z.start + pace * (9 + 3 * rand())
		-- После развилки две дуги: между развилками нужно место глыбам хранителя, горячему яйцу и урокам.
		local turn = math.floor(rand() * 2)
		local kind = math.floor(rand() * 3)
		while d < stop do
			pace = Balance.paceAt(d)
			local side = if rand() < 0.5 then -1 else 1
			local split = turn % 3 == 0
			local f = Fork.fork(#forks + 1, zone, d, if Fork.ASK and Fork.WORLDS[zone] and #forks % Fork.EACH == 0 then "ask" else Fork.KINDS[kind % 3 + 1], side)
			local bend: Fork.Bend = { from = d, to = d + pace * (Fork.BEND[1] + rand() * (Fork.BEND[2] - Fork.BEND[1])), side = side, wide = 0 }
			bend.wide = (bend.to - bend.from) * 0.115
			local to = if split then f.to else bend.to
			if to > stop then
				break
			end
			local clash = busy(d - pace * 0.5, to + pace * 0.4)
			if clash then
				-- Развилке нужно много места: не влезла, пробует дуга, она короче.
				if split and not busy(d - pace * 0.3, bend.to + pace * 0.3) then
					table.insert(bends, bend)
					d = bend.to + pace * (1 + rand() * 2)
				else
					d = math.max(clash + pace * 0.55, d + 20)
				end
				continue
			end
			if split then
				table.insert(forks, f)
				kind += if f.ask then 0 else 1
			else
				table.insert(bends, bend)
			end
			turn += 1
			d = to + pace * (1.5 + rand() * 3)
		end
		if Fork.SHARP then
			T.sharpen(zone, stop, forks, bends, turns, busy)
		end
	end
	return forks, bends, turns
end
-- Крутые повороты встают последними, вместо пологих дуг: развилки и остальное стоят там же, где без них.
-- Горячее яйцо (Egg3.place) выбирает дорогу раньше поворота: от старта в этом мире ему нужны чистое место появления и чистое место вылупления.
-- Поворот берёт ту дугу и ту её часть, где для яйца остаётся больше всего мест, и не встаёт вовсе, если их почти не останется.
T.EGG = { first = { 15, 36 }, roll = 4.4, trip = { 28, 34 }, shift = { 0, 3, -3, 6, -6, 9 }, film = 6.4 }
function T.sharpen(zone: number, stop: number, forks: { Fork.Fork }, bends: { Fork.Bend }, turns: { Fork.Turn }, busy: (number, number) -> number?)
	local start = Balance.startAt(zone)
	local pace = Balance.paceAt(start)
	-- По секундам от старта, для медленных и быстрых саней: можно ли здесь яйцу появиться (1) и вылупиться (2).
	local grids = {}
	for _, k in { 1.05, 1.35 } do
		local v = pace * k
		local grid = { v = v, first = {}, last = {} }
		local function clean(a: number, b: number): boolean
			if busy(a, b) then
				return false
			end
			for _, f in forks do
				if f.to > a and f.from < b and f.back + (f.to - f.back) * 0.3 > a then
					return false
				end
			end
			return true
		end
		for t = T.EGG.first[1], T.EGG.first[2] do
			grid.first[t] = clean(start + v * (t - 1), start + v * (t + T.EGG.roll + 1))
		end
		for t = T.EGG.first[1] + 26, T.EGG.first[2] + 48 do
			local at = start + v * t
			if at + v * T.EGG.film < stop + 420 and clean(at - 2 * v, at + v * T.EGG.film) then
				grid.last[t] = true
			end
		end
		table.insert(grids, grid)
	end
	-- Все пары «появилось, вылупилось» и для каждой чистые секунды вылупления.
	local trips: { { v: number, t: number, ends: { number } } }, all = {}, 0
	for _, g in grids do
		for t = T.EGG.first[1], T.EGG.first[2] do
			for trip = T.EGG.trip[1], T.EGG.trip[2], 3 do
				all += 1
				local ends = {}
				for _, shift in if g.first[t] then T.EGG.shift else {} do
					if g.last[t + 4 + trip + shift] then
						table.insert(ends, t + 4 + trip + shift)
					end
				end
				if #ends > 0 then
					table.insert(trips, { v = g.v, t = t, ends = ends })
				end
			end
		end
	end
	local far = start + pace * 1.35 * (T.EGG.first[2] + 48 + T.EGG.film) -- дальше яйцу поворот не мешает
	-- Доля удачных пар, когда отрезок a..b занят поворотом.
	local function places(a: number, b: number): number
		if a > far then
			return #trips / all
		end
		local good = 0
		for _, one in trips do
			local v = one.v
			if start + v * (one.t + T.EGG.roll + 1) > a and start + v * (one.t - 1) < b then
				continue
			end
			for _, at in one.ends do
				if not (start + v * (at + T.EGG.film) > a and start + v * (at - 2) < b) then
					good += 1
					break
				end
			end
		end
		return good / all
	end
	local whole = places(0, 0)
	local free = start + pace * 1.2 * Fork.FIRST -- сани быстрее pace
	local last = turns[#turns]
	if last then
		free = math.max(free, last.to + pace * 1.2 * Fork.APART)
	end
	while true do
		-- Первая же дуга, где яйцу почти не тесно, а если такой нет, то лучшая.
		local best, spot: Fork.Turn?, slot = whole * 0.5, nil, 0
		for i, b in bends do
			if b.to < free or best >= whole * 0.85 and spot then
				continue
			end
			local p = Balance.paceAt(b.from)
			local size = p * (2 * Fork.ARC - Fork.LAP)
			for k = 0, 1, 0.25 do
				local t = Fork.turn(#turns + 1, zone, b.from + (b.to - b.from - size) * k, if #turns % 2 == 0 then 1 else -1)
				if t.from < free or t.to > stop or zone == 1 and t.to > Balance.NEAR - 400 or busy(t.from - 110, t.to + 110) then -- дорога у него выравнивается с обеих сторон (Path.EVEN)
					continue
				end
				local left = places(t.from - p, t.to + p)
				if left > best or left == best and not spot then
					best, spot, slot = left, t, i
				end
			end
		end
		if not spot then
			break
		end
		table.remove(bends, slot)
		table.insert(turns, spot)
		free = spot.to + pace * 1.2 * Fork.APART
	end
end
-- Ломаная каждого поворота: d это путь по дороге, поэтому сани не ускоряются оттого, что едут вбок.
function T.lay(turns: { Fork.Turn })
	local shift, lost = 0, 0
	for _, t in turns do
		local n = math.ceil((t.to - t.from) / Fork.STEP)
		local step = (t.to - t.from) / n
		local x0, x1 = wind(t.from), wind(t.to)
		local a, b = math.atan(wind(t.from + 0.5) - wind(t.from - 0.5)), math.atan(wind(t.to + 0.5) - wind(t.to - 0.5))
		local x, z = x0 + shift, 0
		t.x, t.z = x0 + shift, t.from - lost
		for i = 0, n do
			local h = a + (b - a) * i / n + Fork.heading(t, t.from + i * step)
			if i > 0 then
				local mid = a + (b - a) * (i - 0.5) / n + Fork.heading(t, t.from + (i - 0.5) * step)
				x += math.sin(mid) * step
				z += math.cos(mid) * step
			end
			t.way[i + 1] = { x = x, z = t.from - lost + z, h = h }
		end
		shift, lost = x - x1, lost + (t.to - t.from) - z
		t.shift, t.lost = shift, lost
	end
end
-- С ломаной: она нужна только картинке, сервер её не считает.
function T.turnsOf(seed: number): { Fork.Turn }
	recall(seed)
	if lastTurns[1] and #lastTurns[1].way == 0 then
		T.lay(lastTurns)
	end
	return lastTurns
end
-- Крутой поворот, который задевает отрезок от d до stop.
function T.turnOver(seed: number, d: number, stop: number): Fork.Turn?
	recall(seed)
	for _, t in lastTurns do
		if t.to > d then
			return if t.from < stop then t else nil
		end
	end
	return nil
end
function T.forksOf(seed: number): { Fork.Fork }
	recall(seed)
	return lastForks
end
-- Развилка, которая задевает отрезок от d до stop.
function T.forkOver(seed: number, d: number, stop: number): Fork.Fork?
	recall(seed)
	for k = d // T.CHUNK, stop // T.CHUNK do
		local f = forkNear[k]
		if f and f.to > d and f.from < stop then
			return f
		end
	end
	return nil
end
-- То же, но без схождения: там дорога уже одна на вид, и яйцу с глыбой на ней место есть.
-- skip: крутые повороты не помеха, с ними разберётся тот, кто спросил.
function T.forkBusy(seed: number, d: number, stop: number, skip: boolean?): number?
	local f = T.forkOver(seed, d, stop)
	local clear = f and f.back + (f.to - f.back) * 0.3
	if clear and clear > d then
		return clear
	end
	local pace = Balance.paceAt(d)
	local t = if skip then nil else T.turnOver(seed, d - pace, stop + pace)
	return if t then t.to + pace else nil
end
function T.bendAt(seed: number, d: number): Fork.Bend?
	recall(seed)
	local b = bendNear[d // T.CHUNK]
	return if b and d > b.from and d < b.to then b else nil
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
