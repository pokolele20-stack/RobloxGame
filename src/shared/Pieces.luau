--!strict
-- Большие препятствия миров: у каждого мира два своих. Здесь написано, как они разложены по дороге, как движутся и что делают с санями.
-- Предмет просыпается (cue), когда до него остаётся P.CUE секунд езды: ком выкатывается, дерево падает, жерло разгорается.
local Balance = require(script.Parent.Balance)

local P = {}
P.CUE = 2.1
local HALF, LANE = Balance.TRACK_HALF, Balance.LANE
local WIDE = 6.4 -- полуширина препятствия на одну полосу
P.DUCK = 7.5 -- низ балки
P.DECK = 8 -- высота шляпок верхней дороги
P.LOW = 38 -- притяжение в невесомости, обычное 105
P.VINE = 2.4 -- лоза держит столько секунд, рывок в сторону снимает по половине
P.ARM, P.SPIN = 26, 1.6 -- длина лапы карусели и как быстро она крутится
P.ROLL = 22 -- колонна катится навстречу, studs/с
P.DOWN = { 0.75, 1.35 } -- дерево начало падать и легло
P.OF = { { "ball", "thin" }, { "fall", "roots" }, { "beam", "glass" }, { "pit", "column" }, { "jelly", "wheel" }, { "sink", "flame" }, { "caps", "vine" }, { "portal", "float" } }
-- Эти виды просыпаются заранее и живут, пока сани их не проедут. Остальные считаются только рядом с санями.
P.LIVE = { ball = true, thin = true, fall = true, pit = true, column = true, wheel = true, flame = true, cap = true } :: { [string]: boolean }

type Add = (string, number, number, number, number, number, string?) -> any
type Coins = (number, number, number, number?, number?) -> ()

-- Кладёт препятствие which начиная с from и возвращает, где оно кончается. pace: сколько studs сани проезжают за секунду.
function P.place(which: string, from: number, pace: number, rand: () -> number, add: Add, coins: Coins): number
	local a = math.floor(rand() * 3) - 1
	local b = (a + 2 + math.floor(rand() * 2)) % 3 - 1
	local c = -a - b
	local side = if rand() < 0.5 then -1 else 1
	local function look(): string
		return if rand() < 0.5 then "o1" else "o2"
	end
	if which == "ball" then
		-- Комья с двух сторон. Каждый к приезду саней катится через свою полосу.
		-- По соседству с проходом ком приходит с другой от него стороны: иначе он катился бы сквозь упряжку, она впереди саней.
		for i, lane in { a, b } do
			add("ball", from + (i - 1) * pace * 1.15, lane * LANE, WIDE, 12, 0).phase = if (lane < c) == (math.abs(lane - c) == 1) then 1 else -1
		end
		coins(from - 14, c * LANE, 5)
		return from + pace * 1.15
	elseif which == "thin" then
		-- Две полосы подо льдом, на третьей глыба: на лёд придётся съехать, но ненадолго.
		local long = math.round(pace * 1.5 / 22) * 22
		add("thin", from, a * LANE, 8.6, 1, 0).move = long
		add("thin", from, b * LANE, 8.6, 1, 0).move = long
		add("block", from + long * 0.55, c * LANE, WIDE, 7, 0, look())
		coins(from + 6, c * LANE, 3)
		return from + long
	elseif which == "fall" then
		add("fall", from, 0, HALF, 6, 0).phase = side
		add("fall", from + pace * 1.3, 0, HALF, 6, 0).phase = -side
		coins(from - 6, side * LANE, 3, side * LANE, 8)
		return from + pace * 1.3
	elseif which == "roots" or which == "beam" then
		-- Прыгнуть, пригнуться: порядок каждый раз свой.
		local low, high = if which == "beam" then "beam_low" else "root_low", if which == "beam" then "beam_high" else "root_high"
		local last, at = 0, from
		for _ = 1, 3 do
			local up = if last == 0 then rand() < 0.5 elseif rand() < 0.75 then last == 1 else last ~= 1
			last = if up then 2 else 1
			if up then
				add("bar", at, 0, HALF, 99, 0, high)
			else
				add("log", at, 0, HALF, 5, 0, low)
				coins(at - 13, a * LANE, 3, a * LANE, 7)
			end
			at += pace * 1.05
		end
		return at - pace * 1.05
	elseif which == "glass" then
		for i, free in { a, b } do
			local d = from + (i - 1) * pace * 1.15
			for lane = -1, 1 do
				add(if lane == free then "crack" else "block", d, lane * LANE, if lane == free then 8 else WIDE + 1.6, if lane == free then 99 else 12.2, 0, "glass") -- выше прыжка: проезд только через трещину
			end
			coins(d + 12, free * LANE, 3)
		end
		return from + pace * 1.15
	elseif which == "pit" then
		local d = from + pace * 0.9
		add("pit", d, 0, 9, 3, 0).move = pace * 0.9
		coins(d - 18, side * LANE, 5)
		return d + 20
	elseif which == "column" then
		add("column", from, a * LANE, WIDE, 7, 0)
		add("column", from + pace * 0.85, b * LANE, WIDE, 7, 0)
		coins(from - 14, c * LANE, 6)
		return from + pace * 0.85
	elseif which == "jelly" then
		add("bounce", from, a * LANE, 6, 2, 0, "jelly")
		add("log", from + pace * 0.55, 0, HALF, 11, 0, "waffle")
		coins(from + 4, a * LANE, math.min(8, pace // 9), a * LANE, 14)
		return from + pace * 0.9
	elseif which == "wheel" then
		add("wheel", from + P.ARM, 0, WIDE, 4.8, 0).phase = rand() * 3.14
		coins(from + P.ARM - 22, side * LANE, 5, side * LANE, 7)
		return from + P.ARM * 2
	elseif which == "sink" then
		-- Три ряда плит. На одной плите весь ряд не проехать.
		-- Плиты вместо самой дороги, поэтому идут её шагом.
		local long = math.max(2, math.ceil(pace * 0.75 / 20)) * 20
		from = math.ceil(from / 20) * 20
		for row = 0, 2 do
			for lane = -1, 1 do
				add("thin", from + row * long, lane * LANE, 9, 1, 0, "slab").move = long
			end
		end
		return from + long * 3
	elseif which == "flame" then
		for i, free in { a, b } do
			local d = from + (i - 1) * pace * 1.15
			local wait = 0.45
			for step = 0, 2 do
				local lane = (free + 1 + side * step) % 3 - 1
				add("flame", d, lane * LANE, WIDE, 30, 0).phase = if step == 0 then 99 else wait + step * 0.3
			end
		end
		return from + pace * 1.15
	elseif which == "caps" then
		-- Верхняя дорога: внизу стена, наверху монеты.
		local long = math.max(3, math.round(pace * 1.5 / 24)) * 24
		add("cap", from, a * LANE, 10, 1, 0).move = long
		for lane = -1, 1 do
			if lane ~= a then
				add("block", from + long * 0.5, lane * LANE, WIDE, 7, 0, look())
			end
		end
		for i = 0, long // 9 - 4 do
			add("coin", from + 18 + i * 9, a * LANE, 1.4, 99, P.DECK + 2.2)
		end
		return from + long
	elseif which == "vine" then
		add("vine", from, a * LANE, 7.5, 4, 0)
		add("vine", from, b * LANE, 7.5, 4, 0)
		add("vine", from + pace * 1.2, c * LANE, 7.5, 4, 0)
		add("vine", from + pace * 1.2, a * LANE, 7.5, 4, 0)
		coins(from - 14, c * LANE, 4)
		coins(from + pace * 1.2 - 14, b * LANE, 4)
		return from + pace * 1.2
	elseif which == "portal" then
		-- Мятный портал выводит к проходу, красный прямо к стене.
		add("portal", from, a * LANE, 7, 11, 0, "good").move = b * LANE
		add("portal", from, b * LANE, 7, 11, 0, "bad").move = c * LANE
		for lane = -1, 1 do
			if lane ~= b then
				add("block", from + pace * 0.95, lane * LANE, WIDE, 7, 0, look())
			end
		end
		coins(from + 20, b * LANE, 5)
		return from + pace * 0.95
	end
	-- float: дороги нет, сани плывут. Длина по плитам дороги.
	local d = math.ceil((from - 2) / 20) * 20 + 2
	local long = math.max(3, math.round(pace * 1.25 / 20)) * 20
	add("ramp", d, 0, HALF, 99, 0, "float").move = long
	add("gap", d + 18, 0, HALF, 4, 0, "float").move = long
	local lane = a
	for i = 0, long // 9 do
		if i % 5 == 4 then
			lane = math.clamp(lane + (if rand() < 0.5 then -1 else 1), -1, 1)
		end
		local u = i / (long // 9)
		add("coin", d + 16 + i * 9, lane * LANE, 1.4, 99, 6 + 14 * math.sin(math.pi * math.min(1, 0.12 + u * 0.8)))
	end
	return d + 18 + long + 30
end

-- Сколько секунд назад предмет проснулся. Ещё спит: отрицательное.
function P.age(item: any, t: number): number
	return if item.cue then t - item.cue else -1
end
-- Поперёк дороги.
function P.x(item: any, t: number): number
	if item.kind == "ball" then
		local from = -item.phase * 46
		return from + (item.x - from) * math.max(0, P.age(item, t)) / P.CUE
	end
	return item.x
end
-- Вдоль дороги.
function P.d(item: any, t: number): number
	return if item.kind == "column" then item.d + P.ROLL * (P.CUE - math.max(0, P.age(item, t))) else item.d
end
-- Ком растёт, пока катится.
function P.size(item: any, t: number): number
	return if item.kind == "ball" then 3.5 + 2.9 * math.clamp(P.age(item, t) / P.CUE, 0, 1) else item.r
end
-- Выше какой высоты надо быть над x. У дерева на дальней полосе крона.
function P.high(item: any, x: number): number
	return if item.kind == "fall" and x * item.phase < -9 then 99 else item.h
end
-- Задевает ли лапа карусели точку: ox поперёк от стойки, oz вперёд от неё, r: насколько близко.
function P.arm(item: any, t: number, ox: number, oz: number, r: number): boolean
	local a = t * P.SPIN + item.phase
	local x, z = math.cos(a), math.sin(a)
	return math.abs(ox * x + oz * z) < P.ARM and math.abs(ox * z - oz * x) < r
end
-- Высота верхней дороги в этом месте, 0: её нет.
function P.deck(item: any, d: number, x: number): number
	if item.kind == "cap" and d > item.d and d < item.d + item.move and math.abs(x - item.x) < item.r then
		return P.DECK * math.min(1, (d - item.d) / 14)
	end
	return 0
end

return P
