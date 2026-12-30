--!strict
-- Развилки и дуги: где дорога расходится надвое и где уходит вбок. Чистый Luau: по нему же едут Sim и сервер.
-- Развилка: дорога расширяется (from..at), в точке at сани выбирают сторону, дороги расходятся (split), идут порознь и сходятся (back..to).
-- Своя дорога для саней всегда прямая: x отсчитывается от её середины, а вбок её уводит src/client/Path.luau.
local Balance = require(script.Parent.Balance)

-- three: дорог три, средняя идёт прямо. Пока такие ставит только сцена съёмки (tools/preview/scenes/roads.luau), Track их не раздаёт.
-- kind: heap: одну сторону завалило низко, через завал прыгают, rich: на одной стороне тесно и много монет, shut: одну сторону засыпало совсем.
-- open: спокойная сторона, туда же едет тот, кто остался посередине. sep: на сколько середины дорог уходят от прежней.
export type Fork = { id: number, zone: number, kind: string, open: number, from: number, at: number, split: number, back: number, to: number, sep: number, three: boolean? }
export type Bend = { from: number, to: number, side: number, wide: number }
-- Крутой поворот: дорога на самом деле разворачивается в сторону (arc), идёт прямо (hold) и вторым поворотом возвращается к прежнему направлению.
-- way: ломаная по середине через STEP, её строит Track. shift и lost: на сколько после него трасса ушла вбок и сколько пути не досталось оси Z.
export type Turn = { id: number, zone: number, from: number, to: number, arc: number, hold: number, side: number, way: { { x: number, z: number, h: number } }, shift: number, lost: number, x: number, z: number }

local M = {}
local LANE = Balance.LANE
M.KINDS = { "heap", "rich", "shut" }
-- Секунды езды: расширение, расхождение, порознь, схождение.
M.TIME = { 1.7, 3.3, 3.8, 4.3 }
M.BEND = { 7.5, 10 }
-- Крутые повороты. Выключены, пока владелец не посмотрел пример: без них трасса и заезд те же, что были.
M.SHARP = false
M.ANGLE = 1.15 -- на сколько разворачивается, 66 градусов
M.STEP = 2
-- Правило: нажать в сторону поворота не раньше EARLY и не позже LATE секунд от его начала.
M.EARLY, M.LATE = 0.9, 0.3

local function smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

function M.fork(id: number, zone: number, d: number, kind: string, open: number): Fork
	local pace = Balance.paceAt(d)
	local from = math.round(d / 20) * 20
	local at = from + pace * M.TIME[1]
	local split = pace * M.TIME[2]
	local back = at + split + pace * M.TIME[3]
	return { id = id, zone = zone, kind = kind, open = open, from = from, at = at, split = split, back = back, to = back + pace * M.TIME[4], sep = math.clamp(pace * 1.1, 66, 88) }
end

-- На сколько середина каждой из дорог отошла от прежней.
function M.apart(f: Fork, d: number): number
	if d <= f.from or d >= f.to then
		return 0
	elseif d < f.at then
		return LANE * smooth((d - f.from) / (f.at - f.from))
	elseif d < f.back then
		return LANE + (f.sep - LANE) * smooth((d - f.at) / f.split)
	end
	return f.sep * (1 - smooth((d - f.back) / (f.to - f.back)))
end

-- Дорога стала шире на полосу раньше, чем разошлась: на столько x саней ещё не совпал с серединой своей дороги.
function M.base(f: Fork, d: number): number
	return if d < f.at then 0 else LANE * (1 - smooth((d - f.at) / (2 * f.split)))
end

function M.bend(b: Bend, d: number): number
	if d <= b.from or d >= b.to then
		return 0
	end
	return b.side * b.wide * math.sin(math.pi * (d - b.from) / (b.to - b.from)) ^ 2
end

function M.turn(id: number, zone: number, d: number, side: number): Turn
	local pace = Balance.paceAt(d)
	local from = math.round(d / 20) * 20
	-- Короче 80 нельзя: внутренний вал сложился бы сам в себя.
	local arc, hold = math.max(80, pace * 1.15), pace * 0.9
	return { id = id, zone = zone, from = from, to = from + 2 * arc + hold, arc = arc, hold = hold, side = side, way = {}, shift = 0, lost = 0, x = 0, z = 0 }
end
-- Где начинается первый или второй изгиб, и в какую он сторону (1 направо).
function M.corner(t: Turn, n: number): (number, number)
	return if n == 1 then t.from else t.from + t.arc + t.hold, if n == 1 then t.side else -t.side
end
-- На сколько дорога развёрнута от своего обычного направления.
function M.heading(t: Turn, d: number): number
	return t.side * M.ANGLE * (smooth((d - t.from) / t.arc) - smooth((d - t.from - t.arc - t.hold) / t.arc))
end
-- Насколько круто гнётся здесь: 1 круче всего направо, -1 налево.
function M.steep(t: Turn, d: number): number
	local u = (d - t.from) / t.arc
	local v = u - 1 - t.hold / t.arc
	return t.side * ((if u > 0 and u < 1 then 4 * u * (1 - u) else 0) - (if v > 0 and v < 1 then 4 * v * (1 - v) else 0))
end

-- Куда поедут сани с этой полосы.
function M.side(f: Fork, lane: number): number
	return if f.three then lane elseif f.kind == "shut" or lane == 0 then f.open else lane
end

type Add = (kind: string, d: number, x: number, r: number, h: number, y: number, model: string?) -> any
-- Что лежит на двух дорогах. put(side) отдаёт add для своей стороны.
function M.fill(f: Fork, rand: () -> number, put: (number) -> Add)
	local pace = Balance.paceAt(f.from)
	local HALF, WIDE = Balance.TRACK_HALF, 6.4
	local start = f.at + f.split + pace * 0.5
	local calm, hard = put(f.open), put(-f.open)
	local function coins(add: Add, d: number, lane: number, count: number, arc: number?)
		for i = 0, count - 1 do
			add("coin", d + i * 9, lane * LANE, 1.4, 99, 2.2 + (if arc then math.sin(i / (count - 1) * math.pi) * arc else 0))
		end
	end
	local function wall(add: Add, d: number, free: number)
		for lane = -1, 1 do
			if lane ~= free then
				add("block", d, lane * LANE, WIDE, 7, 0, if rand() < 0.5 then "o1" else "o2")
			end
		end
	end
	local function some(): number
		return math.floor(rand() * 3) - 1
	end
	-- Спокойная дорога: стена с проходом и одна глыба.
	local free = some()
	wall(calm, start + pace * 0.4, free)
	coins(calm, start + pace * 0.4 - 9, free, 4)
	local lane = some()
	calm("block", start + pace * 2.2, lane * LANE, WIDE, 7, 0, "o1")
	coins(calm, start + pace * 2.2 - 18, if lane == 0 then 1 else 0, 5)
	if f.kind == "heap" then
		-- Завал через всю дорогу, за ним монеты во всю ширину и подарок.
		hard("block", start + pace * 0.5, 0, HALF, 7, 0, "heap")
		coins(hard, start + pace * 0.5 - 27, 0, 7, 9)
		local at = start + pace * 1.5
		for i = -1, 1 do
			coins(hard, at + math.abs(i) * 12, i, if i == 0 then 4 else 6)
		end
		hard("power", at + pace * 1.1, 0, 3.4, 99, 3, ({ "rage", "shield", "magnet" })[1 + math.floor(rand() * 3)])
	elseif f.kind == "rich" then
		-- Три стены подряд, проход каждый раз на соседней полосе, и вдоль всей змейки монеты.
		local at = if rand() < 0.5 then -1 else 1
		local gap = pace * 1.25
		for i = 0, 2 do
			local open = if i == 1 then 0 else at
			local d = start + pace * 0.2 + gap * i
			wall(hard, d, open)
			coins(hard, d - 18, open, 6)
		end
	end
end

return M
