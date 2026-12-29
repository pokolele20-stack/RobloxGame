--!strict
-- Прыжок зверя: присел, оттолкнулся задними, пролетел, приземлился на передние. Высота и длина считаются по препятствию и по самому зверю.
-- Начатый прыжок всегда доводится до конца, даже если сани уже свернули.
-- Зверь ниже стены вскакивает на неё и отталкивается от верха. Слишком высокое (сосулька, маятник, гейзер) не перепрыгнуть: звери расступаются, это Leap.aside.
local Sim = require(script.Parent.Sim)
local Strike = require(script.Parent.Strike)
local Track = require(script.Parent.Track)
local Pieces = require(script.Parent.Pieces)

-- Откуда, докуда и какой высоты. Без to прыжка нет. tau: фаза для позы (Jump), load: сколько studs приседал, rise: доля полёта до верхней точки (с опорой: коснулся верха), leave: оторвался от него, land: где приземлился, top: верх препятствия, на который зверь вскакивает.
export type Hop = { from: number, to: number?, tall: number, load: number, rise: number, leave: number, tau: number?, land: number?, top: number?, deck: number?, sink: number?, clock: number? }
-- half: половина ширины, long: длина, tall: рост.
export type Body = { half: number, long: number, tall: number, ram: boolean? } -- ram: сам сносит то, что перед ним (Sim.beast)

local Leap = {}
Leap.LAND = 0.24 -- посадка, секунды
local AIR, LOAD, LATE, SHORT = 0.33, 0.2, 0.09, 0.52 -- половина полёта, присед, самый короткий присед, самый короткий полёт; секунды
local MARGIN = 2.5 -- прыгает и рядом с препятствием: сани ещё могут довернуть
local RISE = 0.45 -- доля полёта до верхней точки: вниз дольше по дуге, но быстрее, зверь не висит
local HURDLE: { [string]: { top: number, deep: number } } = { block = { top = 7.8, deep = 4.5 }, roller = { top = 8.2, deep = 4.2 }, bounce = { top = 3.4, deep = 6 },
	log = { top = 5.5, deep = 4 }, bar = { top = 11, deep = 3 }, fall = { top = 6.5, deep = 4.5 }, column = { top = 7.4, deep = 4.5 }, vine = { top = 4.5, deep = 4 }, wheel = { top = 5, deep = 4 }, pit = { top = 3, deep = 10 } }
local TOWER: { [string]: number } = { drop = 6.4, swing = 6, pulse = 6.4, ball = 6.6, wheel = 7, flame = 6.4 } -- половина ширины
local EDGE = 31 -- дальше от середины дороги звери не отходят
Leap.HURDLE, Leap.TOWER = HURDLE, TOWER
-- Стоит ли препятствие для этого зверя: приговорённое быком или коброй остальные ещё перепрыгивают.
local function stands(s: Sim.State, item: Track.Item, body: Body): boolean
	return not s.taken[item.id] or s.doom[item.id] ~= nil and not body.ram
end

function Leap.new(): Hop
	return { from = 0, tall = 0, load = 1, rise = RISE, leave = 0.6 }
end

function Leap.body(rig: { size: Vector3, height: number }): Body
	return { half = rig.size.X / 2, long = rig.size.Z, tall = rig.height }
end

-- Верх препятствия для этого зверя, nil: прыгать не надо. wait: через сколько секунд он там будет, x: на какой полосе.
local function height(item: Track.Item, body: Body, t: number, x: number): number?
	local wall = HURDLE[item.kind]
	if not wall then
		return nil
	elseif item.kind == "bar" then
		return if body.tall < Pieces.DUCK - 0.6 then nil else wall.top -- низкий пробегает под балкой
	elseif item.kind == "log" then
		return item.h + 0.5
	elseif item.kind == "wheel" then
		return if math.abs(x) > 9 and Pieces.arm(item, t, x, 0, 4 + body.half) then wall.top else nil
	end
	return wall.top
end

Leap.height = height

local function curve(u: number, rise: number): number
	return if u <= 0 or u >= 1 then 0 elseif u < rise then 1 - (1 - u / rise) ^ 2 else 1 - ((u - rise) / (1 - rise)) ^ 2
end

local function arc(hop: Hop, u: number): number
	local top = hop.top
	if top then
		-- Опустился на верх сверху, перебрал лапами, оттолкнулся и спрыгнул. u здесь уже растянута: 0.34 коснулся верха, 0.6 оторвался.
		if u < 0.34 then
			local q = u / 0.34
			return top * q + 13 * q * (1 - q)
		elseif u < 0.6 then
			return top
		end
		local q = (u - 0.6) / 0.4
		return top * (1 - q ^ 2.2) + top * 2 * q * (1 - q) ^ 2
	end
	return hop.tall * curve(u, hop.rise)
end

-- Что на пути: от a до b, need: на какую высоту поднять тело.
type Wall = { a: number, b: number, mid: number, need: number, top: number? }

local function ahead(s: Sim.State, d: number, x: number, v: number, body: Body?): { Wall }
	local list: { Wall } = {}
	local long = if body then body.long else 20
	for index = math.max(0, math.floor(d / Track.CHUNK)), math.floor((d + v * 1.3 + long) / Track.CHUNK) do
		for _, item in Sim.chunk(s, index) do
			local wall = HURDLE[item.kind]
			local at = Pieces.d(item, s.t)
			if at <= d + v * LATE * 1.6 then
				continue -- поздно свернули, препятствие под носом: бежит мимо, мгновенных прыжков нет
			elseif item.kind == "gap" then
				if s.taken[item.id] then
					continue -- закрыта после спасения
				end
				local pad = 4 + long * 0.35
				table.insert(list, { a = item.d - pad, b = item.d + (item.move :: number) + pad, mid = item.d + (item.move :: number) / 2, need = 0 })
			elseif wall and body and stands(s, item, body) then
				-- Где окажется зверь, когда добежит: сани сейчас поворачивают.
				local back = if item.kind == "column" and item.cue then Pieces.ROLL else 0 -- катится навстречу
				local wait = (at - d) / (v + back)
				local mid = d + v * wait
				local spot = x + Sim.drift(s, wait)
				local high = height(item, body, s.t + wait, spot)
				if high and (item.kind == "wheel" or math.abs(Sim.itemX(item, s.t + wait) - spot) < item.r + body.half + MARGIN) then
					local pad = (wall.deep + long * 0.3) * v / (v + back)
					table.insert(list, { a = mid - pad, b = mid + pad, mid = mid, need = high + 1.2, top = if item.kind == "block" and high > body.tall * 1.15 then high else nil })
				end
			end
		end
	end
	-- Волна великана бежит навстречу: прыжок там, где зверь с ней встретится.
	local g = s.giant
	if g and body and g.how == "jump" then
		local blow = g.blows[#g.blows]
		local a, b = Strike.span(blow, g.t)
		-- Через скакалку все прыгают разом: она проходит под всей упряжкой в один миг.
		local wait = if g.shape == "rope" then Strike.WARN - g.t else ((a + b) / 2 - d) / (v + blow.run)
		if wait > LATE * 1.6 and g.t + wait < blow.at + blow.hold then
			local mid = d + v * wait
			local pad = (4 + long * 0.3) * v / (v + blow.run)
			table.insert(list, { a = mid - pad, b = mid + pad, mid = mid, need = blow.h + 3 })
		end
	end
	table.sort(list, function(p: Wall, q: Wall)
		return p.a < q.a
	end)
	return list
end

-- Следующий прыжок. На большой скорости одним прыжком берётся два ряда и больше, если между ними негде приземлиться.
local function plan(hop: Hop, s: Sim.State, d: number, x: number, v: number, body: Body?)
	local list = ahead(s, d, x, v, body)
	local first = list[1]
	if not first or first.a - v * (AIR + LOAD) > d then
		return
	end
	local a, b, count = first.a, first.b, 1
	local from, to = 0, 0
	while true do
		local half = (b - a) / 2
		local reach = math.max(v * AIR, half * (if first.need > 0 or count > 1 then 1.55 else 1))
		from, to = (a + b) / 2 - reach * RISE * 2, (a + b) / 2 + reach * (1 - RISE) * 2
		local more = list[count + 1]
		if not more or more.a > to + v * LATE * 1.8 or more.b - a > v * 1.1 + 30 then
			break
		end
		b = math.max(b, more.b)
		count += 1
	end
	if from - v * LOAD > d then
		return
	end
	from = math.max(from, d + v * LATE)
	to = math.max(to, from + v * SHORT)
	-- Наклон взлёта, при котором хватает самого низкого прыжка: поздно оттолкнулся, взлетает круче.
	local tall, rise = math.huge, RISE
	for _, try in { RISE, 0.35, 0.25, 0.16 } do
		local want = if first.need > 0 then 0 else 9 + (first.b - first.a) * 0.05
		for i = 1, count do
			local w = list[i]
			for _, at in { w.mid - (w.mid - w.a) * 0.6, w.mid, w.mid + (w.b - w.mid) * 0.6 } do
				want = math.max(want, w.need / math.max(0.45, curve((at - from) / (to - from), try)))
			end
		end
		if want < tall - 0.5 then
			tall, rise = want, try
		end
	end
	hop.from, hop.to, hop.load, hop.rise, hop.tall = from, to, from - d, rise, tall
	hop.top = if count == 1 then first.top else nil
	if hop.top then
		local deep = HURDLE.block.deep
		hop.rise = math.clamp((first.mid - deep * 0.8 - from) / (to - from), 0.12, 0.6)
		hop.leave = math.clamp((first.mid + deep * 0.8 - from) / (to - from), hop.rise + 0.06, 0.8)
	end
end

-- Большой прыжок хранителя через арки над дорогой. at: середина арки, pad: сколько до неё и после неё тело должно быть выше need.
function Leap.over(hop: Hop, d: number, v: number, list: { { at: number, pad: number, need: number } })
	local first = list[1]
	if hop.to or not first then
		return
	end
	v = math.max(v, 40)
	local reach = math.max(v * 0.5, first.pad * 1.7, 45)
	local from, to, count = first.at - reach * RISE * 2, first.at + reach * (1 - RISE) * 2, 1
	if from - v * LOAD > d then
		return
	end
	-- Следующая арка сразу за первой: приземлиться между ними негде, берутся одним прыжком.
	while list[count + 1] and list[count + 1].at - list[count + 1].pad < to + v * LOAD do
		count += 1
		to = list[count].at + reach * (1 - RISE) * 2
	end
	from = math.max(from, d + v * LATE)
	local tall = 0
	for i = 1, count do
		for _, at in { list[i].at - list[i].pad, list[i].at, list[i].at + list[i].pad } do
			tall = math.max(tall, list[i].need / math.max(0.4, curve((at - from) / (to - from), RISE)))
		end
	end
	hop.from, hop.to, hop.load, hop.rise, hop.tall, hop.top = from, to, from - d, RISE, tall, nil
end

-- Высота зверя на расстоянии d. Без body прыгает только через пропасти: хранитель препятствия сносит.
-- На верхней дороге зверь бежит по шляпкам: ниже них он не опускается.
function Leap.at(hop: Hop, s: Sim.State, d: number, x: number, body: Body?): (number, number)
	local dt = math.clamp(s.t - (hop.clock or s.t), 0, 0.1)
	hop.clock = s.t
	local deck, sink = hop.deck or 0, hop.sink or 0
	local floor = Sim.floor(s, d, x, deck)
	if floor >= deck then
		deck, sink = math.min(floor, deck + 130 * dt), 0
	else -- шляпка кончилась: спрыгнул вниз
		sink += 105 * dt
		deck = math.max(floor, deck - sink * dt)
	end
	hop.deck, hop.sink = deck, sink
	return math.max(deck, Leap.jump(hop, s, d, x, body)), deck
end
function Leap.jump(hop: Hop, s: Sim.State, d: number, x: number, body: Body?): number
	local v = math.max(s.v, 40)
	hop.tau = nil
	if hop.to and d < hop.from - 150 then
		hop.to = nil
	end
	if not hop.to then
		plan(hop, s, d, x, v, body)
	end
	local to = hop.to
	if not to then
		local after = if hop.land then (d - hop.land) / (v * Leap.LAND) else -1
		hop.tau = if after >= 0 and after < 1 then 1 + after else nil
		return 0
	elseif d < hop.from then
		hop.tau = math.clamp((d - hop.from) / hop.load, -1, 0)
		return 0
	end
	local u = (d - hop.from) / (to - hop.from)
	if u >= 1 then
		hop.to, hop.land, hop.tau = nil, to, 1
		return 0
	end
	if hop.top then
		-- Верх под лапами ровно там, где стоит препятствие, поэтому время опоры зависит от скорости.
		local a, b = hop.rise, hop.leave
		u = if u < a then u / a * 0.34 elseif u < b then 0.34 + (u - a) / (b - a) * 0.26 else 0.6 + (u - b) / (1 - b) * 0.4
	end
	hop.tau = u
	return arc(hop, u)
end

-- Где зверю пройти мимо высокого: ближайшее к x свободное место на дороге. Обычное препятствие он обходит, только если прыгать уже поздно.
function Leap.aside(hop: Hop, s: Sim.State, d: number, x: number, body: Body): number
	local v = math.max(s.v, 40)
	local bad: { { number } } = {}
	local back = body.long * 0.6 + 4
	for index = math.max(0, math.floor((d - back) / Track.CHUNK)), math.floor((d + v * 0.55 + 20) / Track.CHUNK) do
		for _, item in Sim.chunk(s, index) do
			local half = TOWER[item.kind]
			if item.kind == "flame" and (item.phase :: number) > 90 then
				half = nil
			elseif HURDLE[item.kind] and item.r < 12 and item.kind ~= "wheel" and not hop.to and item.d < d + v * LATE * 1.6 and not (hop.land and hop.land > item.d) then
				half = item.r
			end
			if half and stands(s, item, body) and item.d > d - back and item.d < d + v * 0.55 + 20 then
				local wait = math.max(0, (item.d - d) / v)
				local at = Sim.itemX(item, s.t + wait) - Sim.drift(s, wait)
				table.insert(bad, { at - half - body.half, at + half + body.half })
			end
		end
	end
	local best, cost = x, math.huge
	local function try(spot: number)
		local sum = math.abs(spot - x) + math.max(0, math.abs(spot) + body.half - EDGE) * 3
		for _, b in bad do
			sum += math.max(0, math.min(spot - b[1], b[2] - spot)) * 20
		end
		if sum < cost - 0.01 then
			best, cost = spot, sum
		end
	end
	try(x)
	for _, b in bad do
		try(b[1])
		try(b[2])
	end
	return best
end

-- Отдаёт прыжок позе зверя.
function Leap.pose(anim: any, hop: Hop, up: number, floor: number?)
	local tau = hop.tau
	anim.tau, anim.up, anim.vault = tau, up, hop.top ~= nil
	anim.floor = math.max(floor or 0, if hop.top and tau and tau > 0.2 and tau < 0.82 then hop.top else 0)
end

return Leap
