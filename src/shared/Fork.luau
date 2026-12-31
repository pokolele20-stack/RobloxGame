--!strict
-- Развилки и дуги: где дорога расходится надвое и где уходит вбок. Чистый Luau: по нему же едут Sim и сервер.
-- Развилка: дорога расширяется (from..at), в точке at сани выбирают сторону, дороги расходятся (split), идут порознь и сходятся (back..to).
-- Своя дорога для саней всегда прямая: x отсчитывается от её середины, а вбок её уводит src/client/Path.luau.
local Balance = require(script.Parent.Balance)

-- three: дорог три, средняя идёт прямо, на какой полосе стоишь, на ту и едешь. ask: сторона дороги с вопросом (Ask), на другой стороне монеты, посередине спокойно.
-- kind: heap: одну сторону завалило низко, через завал прыгают, rich: на одной стороне тесно и много монет, shut: одну сторону засыпало совсем, ask: дорог три.
-- open: спокойная сторона, туда же едет тот, кто остался посередине. sep: на сколько середины дорог уходят от прежней.
export type Fork = { id: number, zone: number, kind: string, open: number, from: number, at: number, split: number, back: number, to: number, sep: number, three: boolean?, ask: number? }
export type Bend = { from: number, to: number, side: number, wide: number }
-- Крутой поворот: дорога на самом деле разворачивается в сторону длинной дугой (arc) и второй такой же возвращается к прежнему направлению.
-- lap: на столько вторая дуга начинается раньше, чем кончилась первая, поэтому прямого куска между ними нет.
-- way: ломаная по середине через STEP, её строит Track. shift и lost: на сколько после него трасса ушла вбок и сколько пути не досталось оси Z.
export type Turn = { id: number, zone: number, from: number, to: number, arc: number, lap: number, side: number, way: { { x: number, z: number, h: number } }, shift: number, lost: number, x: number, z: number }

local M = {}
local LANE = Balance.LANE
M.KINDS = { "heap", "rich", "shut" }
-- Секунды езды: расширение, расхождение, порознь, схождение.
M.TIME = { 1.7, 3.3, 3.8, 4.3 }
-- Развилка на три с вопросом. WORLDS: в каких мирах она есть: у каждого своя удача и своя неприятность. EACH: какая по счёту на три, остальные на две.
-- Лес готов и выключен до слова владельца. Признаки обязаны совпасть у сервера и игроков.
M.ASK = true
M.WORLDS = { true, false } :: { boolean }
M.EACH = 2
M.TIME3, M.SEP3 = { 1.7, 4.2, 4.4, 4.6 }, 108
M.BEND = { 7.5, 10 }
-- Крутые повороты. Признак обязан совпасть у сервера и игроков: с ним трасса при том же зерне другая.
M.SHARP = true
M.ANGLE = 0.75 -- на сколько разворачивается, 43 градуса
M.ARC, M.LAP = 2.6, 0.2 -- секунды езды: одна дуга и сколько у них общего
M.STEP = 2
-- Не раньше FIRST секунд от любого старта и не чаще раза в APART секунд: между поворотами нужно место глыбе и горячему яйцу.
M.FIRST, M.APART = 40, 52
-- Правило: нажать в сторону дуги не раньше EARLY и не позже LATE секунд от её начала. Круче всего она на 1,3 с.
M.EARLY, M.LATE = 0.55, 0.75

local function smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

function M.fork(id: number, zone: number, d: number, kind: string, open: number): Fork
	local pace = Balance.paceAt(d)
	local from = math.round(d / 20) * 20
	local ask = kind == "ask"
	local time = if ask then M.TIME3 else M.TIME
	local at = from + pace * time[1]
	local split = pace * time[2]
	local back = at + split + pace * time[3]
	return { id = id, zone = zone, kind = kind, open = if ask then 0 else open, from = from, at = at, split = split, back = back, to = back + pace * time[4], sep = if ask then M.SEP3 else math.clamp(pace * 1.1, 66, 88), three = if ask then true else nil, ask = if ask then open else nil }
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
	local arc, lap = pace * M.ARC, pace * M.LAP
	return { id = id, zone = zone, from = from, to = from + 2 * arc - lap, arc = arc, lap = lap, side = side, way = {}, shift = 0, lost = 0, x = 0, z = 0 }
end
-- Где начинается первая или вторая дуга, и в какую она сторону (1 направо).
function M.corner(t: Turn, n: number): (number, number)
	return if n == 1 then t.from else t.from + t.arc - t.lap, if n == 1 then t.side else -t.side
end
-- Кривизна нарастает и спадает по квадрату синуса: ни у неё, ни у скорости её роста нет ступеньки ни на входе, ни на выходе.
local function swell(u: number): number
	return if u > 0 and u < 1 then math.sin(math.pi * u) ^ 2 else 0
end
local function sweep(u: number): number
	u = math.clamp(u, 0, 1)
	return u - math.sin(2 * math.pi * u) / (2 * math.pi)
end
-- На сколько дорога развёрнута от своего обычного направления.
function M.heading(t: Turn, d: number): number
	return t.side * M.ANGLE * (sweep((d - t.from) / t.arc) - sweep((d - t.from - t.arc + t.lap) / t.arc))
end
-- Насколько круто гнётся здесь: 1 круче всего направо, -1 налево.
function M.steep(t: Turn, d: number): number
	return t.side * (swell((d - t.from) / t.arc) - swell((d - t.from - t.arc + t.lap) / t.arc))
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
	local calm, hard = put(f.open), put(if f.ask then -f.ask else -f.open)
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
	elseif f.kind == "rich" or f.ask then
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
