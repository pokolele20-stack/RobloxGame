--!strict
-- Вышка с канатом: лестница, площадка, канат через долину, колокол в конце. Едут гирляндой: первый держится за ручку, второй за его ноги, третий за ноги второго.
-- Сервер знает места и длины, клиент по тем же числам рисует, лепка (tools/sculpt/kit_tower.py) повторяет rope.
-- Оси: ноль на земле под мачтой, -Z вдоль каната, d: сколько проехал по земле.
local Tower = {}
local V3, CF = Vector3.new, CFrame.new
local clamp, sin, cos, exp, max, pi = math.clamp, math.sin, math.cos, math.exp, math.max, math.pi
Tower.AT = CF(-274, 0, 158) -- у озера; канат идёт к воротам за уступами левых участков, над пустым снегом
Tower.TOP = 26 -- площадка
Tower.HALF = 6.5 -- половина площадки
Tower.LONG = 262 -- столько до упора
Tower.HIGH, Tower.LOW, Tower.SAG = 32.6, 13.2, 4 -- канат у мачты, у упора и провис
Tower.FROM = 5.3 -- отсюда стартует тележка: ручка над носками первого
Tower.MEN = 3
Tower.GAP = 2.35 -- в очереди друг за другом
Tower.EDGE = -5.6 -- край настила
Tower.BACK = 1.2 -- ждёт на шаг от края: ручка перед грудью, руки к ней вытянуты
-- Лестница сзади, лицом вперёд
Tower.LADDER = 7.35 -- ступени стоят здесь по Z
Tower.RUNG = 1.45
Tower.WALK = 0.9
Tower.CLIMB = 3.6 -- по ступеням без остановки
Tower.GULP = 1.15 -- посмотрел вниз, вцепился
Tower.OVER = 0.95 -- перевалился на площадку
Tower.SPACE = 1.4 -- второй лезет не раньше
Tower.WAIT, Tower.JOIN, Tower.MOST = 4.6, 2.6, 9
Tower.HANG = 0.7 -- дошёл и берётся за ручку (или за плечи переднего)
Tower.BAR = 1.3 -- ручка ниже каната
Tower.SLIP = 0.1 -- задних срывает раньше, чем первый долетит до колокола
Tower.JUMP = 0.95 -- присел, качнулся, шагнул с края
Tower.YANK = 0.3 -- следующего сдёргивает с края через столько
Tower.KICK = 0.3 -- от упора до колокола
Tower.LAND = 4.2 -- от колокола до «на ногах»
Tower.FREE = 3.0 -- отсюда можно уйти
Tower.DROP = 4.1 -- отпустил руки в пути
Tower.NEXT = 16 -- тележка должна вернуться
Tower.REACH = 15
Tower.BELL = V3(0, 10.4, -(262 + 7.5)) -- середина колокола; висит на оси BELLTOP
Tower.BELLTOP = 16.6

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
Tower.ease = ease
function Tower.rope(d: number): number
	local u = d / Tower.LONG
	return Tower.HIGH + (Tower.LOW - Tower.HIGH) * u - 4 * Tower.SAG * u * (1 - u)
end
-- Сколько проехал и как быстро: трогается с шага, дальше тянет уклон, тормозит воздух.
local TICK = 1 / 60
type Run = { d: { number }, v: { number }, stop: number }
local runs: { Run } = {}
for n = 1, Tower.MEN do
	local d, v = {}, {}
	local at, speed, stop = Tower.FROM, 0, 0
	for i = 0, 60 * 20 do
		table.insert(d, at)
		table.insert(v, speed)
		if at >= Tower.LONG then
			stop = i * TICK
			break
		end
		if i * TICK > Tower.JUMP then
			local slope = (Tower.rope(at) - Tower.rope(at + 1))
			speed = max(speed, 9) + (6 + slope * (150 + 14 * n) - 0.0075 * speed * speed) * TICK
		end
		at = math.min(at + speed * TICK, Tower.LONG)
	end
	runs[n] = { d = d, v = v, stop = stop }
end
function Tower.gone(n: number, t: number): (number, number)
	local r = runs[clamp(n, 1, Tower.MEN)]
	local i = clamp(t / TICK, 0, #r.d - 1.001)
	local k = math.floor(i)
	local v = if t >= r.stop then 0 else r.v[k + 1]
	return r.d[k + 1] + (r.d[k + 2] - r.d[k + 1]) * (i - k), v
end
function Tower.stop(n: number): number -- тележка ударилась в упор
	return runs[clamp(n, 1, Tower.MEN)].stop
end
function Tower.hit(n: number): number -- ноги первого в колоколе
	return Tower.stop(n) + Tower.KICK
end
-- Наклон гирлянды: звено i, вперёд плюс. Вбок отдельно.
function Tower.swing(n: number, i: number, t: number): (number, number)
	local stop = Tower.stop(n)
	local function on(q: number): number
		local s = max(0, q - Tower.JUMP - 0.1 * (i - 1))
		local start = (0.85 + 0.12 * i) * exp(-0.55 * s) * sin(2.6 * s) -- вылетел с края и закачался
		local lean = -0.34 * ease(s / 2.5) - 0.05 * (i - 1) * ease(s / 2.5) + 0.07 * sin(2.1 * s + i * 0.8)
		return start + lean
	end
	local side = 0.2 * ease((t - Tower.JUMP - 0.6) / 1.5) * sin(1.75 * (t - Tower.JUMP) - i * 0.55)
	if t < stop then
		return on(t), side
	end
	-- Упор: тележка встала, а люди летят дальше
	local e = t - stop
	local up = if i == 1 then 1.42 else 1.62
	local u = clamp(e / (Tower.KICK + 0.04 * (i - 1)), 0, 1)
	return on(stop) + (up - on(stop)) * u ^ 1.35, side * (1 - u)
end
-- Колокол: насколько отошёл и когда ударил ещё раз.
function Tower.ring(e: number): number
	return if e < 0 then 0 else 0.95 * exp(-0.42 * e) * sin(2.5 * e)
end
-- Чем кончится у первого: flip оттолкнулся и сальто, splat расплющился о колокол.
function Tower.ending(roll: number): string
	return if roll < 0.62 then "flip" else "splat"
end
function Tower.long(n: number): number
	return Tower.hit(n) + Tower.LAND
end
function Tower.climb(roll: number, walk: number): (number, boolean) -- сколько лезет и смотрел ли вниз
	local gulp = roll < 0.45
	return walk + Tower.CLIMB + Tower.OVER + (if gulp then Tower.GULP else 0), gulp
end
function Tower.waits(b: number): (number, number) -- b у стоящего у края: место, с которого подвинулся, или минус столько он идёт
	return if b > 0 then clamp(math.floor(b), 1, Tower.MEN) else 0, max(Tower.WALK, -b)
end
function Tower.walk(far: number): number
	return clamp(far / 6, Tower.WALK, 2.6)
end
function Tower.spot(i: number): CFrame -- место i в очереди у края
	return CF(0, Tower.TOP, Tower.EDGE + 0.5 + Tower.BACK + Tower.GAP * (i - 1))
end
Tower.FOOT = CF(0, 0, Tower.LADDER + 1.05) -- тут начинает лезть
Tower.HOME = CF(0, Tower.TOP, Tower.LADDER - 3.6) -- сюда вылезает
-- Копна снега за колоколом, x и d в осях вышки (та же формула в kit_tower.py).
function Tower.pile(x: number, d: number): number
	d -= Tower.LONG + 7.5
	return max(0, 3 * exp(-((x / 9) ^ 2 + ((d - 16.5) / 5.5) ^ 2)), 4.6 * exp(-((x / 10) ^ 2 + ((d - 24) / 5) ^ 2)))
end
-- Куда падают после колокола: первый спиной от него, остальные пролетают под ним в копну и выезжают из неё вбок.
Tower.LANDS = { V3(0, 0, -(262 - 5.5)), V3(-3.2, 0, -(262 + 24)), V3(3.4, 0, -(262 + 20)) }
Tower.OUTS = { V3(0, 0, -(262 - 11)), V3(-17, 0, -(262 + 20)), V3(17, 0, -(262 + 17)) }
return Tower
