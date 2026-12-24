--!strict
-- Великаны у дороги: где стоят и куда бьют. Чистый Luau: место зависит только от зерна, удар только от зерна и скорости саней.
-- Заезд на сервере повторяет то же самое, поэтому здесь нет ни часов, ни случайности. Рисует всё это src/client/Giants.luau.
local Zones = require(script.Parent.Zones)
local Balance = require(script.Parent.Balance)

-- dice: пять чисел 0..1, из них складывается рисунок удара.
export type Spot = { id: number, zone: number, d: number, dice: { number } }
-- Один удар. at: через сколько секунд после предупреждения, hold: сколько место остаётся опасным, a и b: отрезок дороги, x и r: середина и полуширина,
-- h: выше этого не задевает, round: пятно, а не полоса, run: полоса сама бежит навстречу саням с такой скоростью.
-- kind: hit бьёт, lift подбрасывает, wind сносит к левому краю с силой x.
export type Blow = { kind: string, at: number, hold: number, a: number, b: number, x: number, r: number, h: number, round: boolean, run: number }
-- Удар, который идёт сейчас. t: секунды от предупреждения, gap: насколько близко прошли, hit: уже задел (второй раз за встречу не бьёт).
export type Live = { id: number, zone: number, shape: string, d: number, v: number, t: number, blows: { Blow }, hit: boolean, gap: number, lifted: boolean, last: number }

local M = {}
local HALF = Balance.TRACK_HALF
M.WARN = 1.75 -- от предупреждения до удара, секунды. Каждый удар цепочки виден столько же
M.WIDE = 2.2 -- насколько сани шире своей середины: та же мера, что у обычных препятствий (Sim)
M.SHAPE = { "half", "chain", "wave", "arc", "rows", "blobs", "wind", "toss" } -- по номеру мира
-- Миры, чей великан уже умеет себя показать (src/client/giants). В остальных его нет: невидимый удар игрок принял бы за ошибку.
M.AWAKE = { true, true, true, true, true, true, true, true } :: { [number]: boolean }
M.EVERY = { 2000, 2700 } -- расстояние между встречами
-- Сколько секунд после первого удара ещё опасно: столько дороги за ним пусто.
local TAIL: { [string]: number } = { half = 0.3, chain = 0.95, wave = 0.3, arc = 0.3, rows = 0.9, blobs = 0.95, wind = 1.6, toss = 0.5 }
local FAR = 400000 -- дальше за 15 минут не уехать

-- Отрезок, на котором нет обычных препятствий: перед ударом есть время его разглядеть.
function M.room(spot: Spot): (number, number)
	local pace = Balance.yetiPace(spot.d)
	return spot.d - math.clamp(pace * 1.7, 150, 520), spot.d + 60 + pace * 1.4 * TAIL[M.SHAPE[spot.zone]]
end

-- Места на всю трассу. busy(a, b): бежит ли на этом отрезке дикий зверь; возвращает, докуда.
function M.places(rand: () -> number, busy: (number, number) -> number?): { Spot }
	local out: { Spot } = {}
	for zone, z in Zones.list do
		if not M.AWAKE[zone] then
			continue
		end
		local pace = Balance.yetiPace(z.start)
		-- После границы: 4 секунды покоя, сцена хранителя и само предупреждение.
		local at = z.start + 500 + pace * 5 + rand() * 500
		local stop, count = if Zones.list[zone + 1] then Zones.list[zone + 1].start - 460 else FAR, 0
		while at < stop do
			local spot: Spot = { id = #out + 1, zone = zone, d = math.floor(at), dice = { rand(), rand(), rand(), rand(), rand() } }
			for _ = 1, 200 do
				local a, b = M.room(spot)
				local free = busy(a, b)
				if not free then
					break
				end
				spot.d = math.floor(free + (spot.d - a) + 1)
			end
			local _, b = M.room(spot)
			if b > stop then
				break
			end
			table.insert(out, spot)
			count += 1
			local more = rand() * (M.EVERY[2] - M.EVERY[1])
			at = spot.d + M.EVERY[1] + more
			if count == 1 and at + 260 > stop then
				at -= more -- двух встреч в коротком мире хватает, если вторая чуть ближе
			end
		end
	end
	return out
end

local MAKE: { [string]: (spot: Spot, v: number, add: (kind: string, late: number, x: number, r: number, o: any?) -> ()) -> () } = {}

-- Половина дороги справа. Граница то ближе середины, то дальше: стоящему посередине достаётся через раз.
function MAKE.half(spot, v, add)
	local q = spot.dice
	local edge = if q[1] < 0.5 then -3 - 5 * q[2] else 4.5 + 4 * q[2]
	add("hit", 0, (edge + HALF) / 2, (HALF - edge) / 2, { long = 30, hold = 1 })
end
-- Три бугра по очереди. Либо по краям с проездом посередине, либо посередине с проездом у одного из краёв.
function MAKE.chain(spot, v, add)
	local q = spot.dice
	local side = if q[2] < 0.5 then -1 else 1
	for i, x in if q[1] < 0.5 then { 14 * side, -14 * side, 14 * side } else { 1 * side, 13 * side, 0 } do
		add("hit", (i - 1) * 0.42, x, 10, { round = true, hold = 0.45 })
	end
end
-- Низкая волна по всей дороге: перепрыгнуть.
function MAKE.wave(spot, v, add)
	add("hit", 0, 0, HALF, { long = 5, hold = 1.4, h = 4.5, run = 70 + v * 0.25 })
end
-- Вход червя слева от дуги: справа и под дугой свободно.
function MAKE.arc(spot, v, add)
	local q = spot.dice
	add("hit", 0, if q[1] < 0.5 then -16 + 2 * q[2] else -7 + 7 * q[2], 11, { round = true, hold = 0.9 })
end
-- Три ряда, один из них всё время свободен.
function MAKE.rows(spot, v, add)
	local q = spot.dice
	local free = if q[1] < 0.46 then 2 elseif q[1] < 0.73 then 1 else 3
	local rows = {}
	for row = 1, 3 do
		if row ~= free then
			table.insert(rows, row)
		end
	end
	if q[2] < 0.5 then
		rows[1], rows[2] = rows[2], rows[1]
	end
	for i, row in { rows[1], rows[2], rows[1] } do
		add("hit", (i - 1) * 0.36, (row - 2) * 18, 9, { long = 36, hold = 0.4 })
	end
end
-- Пять клякс, между ними остаётся одна прямая полоса.
function MAKE.blobs(spot, v, add)
	local q = spot.dice
	local lane = if q[1] < 0.5 then -2 + 4 * q[2] else (if q[2] < 0.5 then -17 else 17)
	local turn = q[3]
	for i = 1, 5 do
		-- Места по обе стороны от полосы, без кучи в одном углу.
		turn = (turn + 0.618) % 1
		local left, right = math.max(0, lane - 11.5 - -21), math.max(0, 21 - (lane + 11.5))
		local at = turn * (left + right)
		local x = if at < left then -21 + at else lane + 11.5 + at - left
		if i == 2 and math.abs(lane) > 8 then
			x = 2 * (q[4] - 0.5) * 4 -- одна обязательно посередине: стоять на месте нельзя
		end
		add("hit", (i - 1) * 0.19, x, 7, { round = true, hold = 0.6 })
	end
end
-- Боковой ветер: сильный сносит до края, слабый не успевает. У левого края отбойники.
function MAKE.wind(spot, v, add)
	local strong = spot.dice[1] < 0.5
	local k = 48 / (40 + v * 0.13) -- руль на скорости сильнее, а сносит одинаково
	add("wind", 0, (if strong then -0.64 else -0.42) * k, HALF, { hold = if strong then 1.3 else 0.85, long = 1e6 })
	add("hit", 0, -25, 5, { hold = if strong then 1.3 else 0.85, long = v * 1.5 })
end
-- Половина дороги, другая подбрасывает.
function MAKE.toss(spot, v, add)
	local q = spot.dice
	local side, edge = if q[1] < 0.5 then -1 else 1, if q[2] < 0.5 then -3 - 3 * q[3] else 4.5 + 3 * q[3]
	add("hit", 0, side * (edge + HALF) / 2, (HALF - edge) / 2, { long = 34, hold = 0.8 })
	add("lift", 0, side * (edge - HALF) / 2, (HALF + edge) / 2 - 3, { long = 60, hold = 0.8 })
end

-- Удар великана по саням, которые едут со скоростью v и будут на месте spot.d через WARN секунд.
function M.new(spot: Spot, v: number): Live
	local shape = M.SHAPE[spot.zone]
	local blows: { Blow } = {}
	local last = 0
	MAKE[shape](spot, v, function(kind, late, x, r, o)
		local round = o.round == true
		-- Пятно вытянуто вдоль дороги: на большой скорости круг промелькнул бы за кадр.
		local long = if round then 2 * math.max(r, v * 0.07) else o.long
		local a = spot.d + 2 + late * v
		table.insert(blows, { kind = kind, at = M.WARN + late, hold = o.hold, a = a, b = a + long, x = x, r = r, h = o.h or 99, round = round, run = o.run or 0 })
		last = math.max(last, M.WARN + late + o.hold)
	end)
	return { id = spot.id, zone = spot.zone, shape = shape, d = spot.d, v = v, t = 0, blows = blows, hit = false, gap = 99, lifted = false, last = last }
end

-- Где сейчас опасный отрезок: волна бежит навстречу, остальное стоит на месте.
function M.span(blow: Blow, t: number): (number, number)
	local off = (blow.at - t) * blow.run
	return blow.a + off, blow.b + off
end

-- Сколько свободного места между санями и ударом вбок. Меньше нуля: задевает.
function M.miss(blow: Blow, d: number, x: number, t: number): number
	local r = blow.r
	if blow.round then
		local a, b = M.span(blow, t)
		local u = math.clamp((d - (a + b) / 2) / ((b - a) / 2 + 3), -1, 1)
		r *= math.sqrt(1 - u * u)
	end
	return math.abs(x - blow.x) - r - M.WIDE
end

-- Можно ли с этой минуты до конца встречи ехать прямо по x. pad: запас.
function M.clear(live: Live, x: number, pad: number): boolean
	for _, blow in live.blows do
		if blow.kind == "hit" and blow.h > 50 and live.t < blow.at + blow.hold and math.abs(x - blow.x) < blow.r + M.WIDE + pad then
			return false
		end
	end
	return true
end

-- Ближайшее к x такое место. nil: рулём не уйти, надо прыгать.
function M.free(live: Live, x: number, pad: number): number?
	local best: number? = nil
	for spot = -23, 23 do
		if M.clear(live, spot, pad) and (not best or math.abs(spot - x) < math.abs(best - x)) then
			best = spot
		end
	end
	return best
end

return M
