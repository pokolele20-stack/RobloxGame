--!strict
-- Горячий источник: каменная чаша в снегу, капибара с мандарином, шесть мест. Греются вместе, вода от этого закипает и подбрасывает всех на столбах воды.
-- Клиент по этим числам рисует, сервер держит места, жар и гейзер. Оси: ноль на земле посреди чаши, вход со стороны -Z, к лагерю.
local Spring = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, sin, exp, max, pi = math.clamp, math.sin, math.exp, math.max, math.pi
Spring.AT = CFrame.lookAt(V3(262, 0, 40), V3(0, 0, 66))
Spring.WATER = 2.0 -- верх воды
Spring.RIM = 2.35 -- верх камней
Spring.FLOOR = 0.1
Spring.POOL = 8.4 -- до камней
Spring.R = 6.5 -- до сидящих
Spring.HIP = 1.5 -- таз сидящего
Spring.SEATS = 6
Spring.ANGLES = { -0.62, 0.62, -1.24, 1.24, -1.86, 1.86 } -- посередине сзади сидит капибара
function Spring.seat(i: number): CFrame -- лицом к середине
	return CF() * A(0, if i == 0 then 0 else Spring.ANGLES[i], 0) * CF(0, 0, Spring.R)
end
Spring.FOOT = CF(0, 0, -12.6) * A(0, pi, 0) -- перед мостком
Spring.PLANK = CF(0, Spring.RIM, -9.0) * A(0, pi, 0)
Spring.REACH = 16
Spring.HOP, Spring.TOE, Spring.IN, Spring.WADE, Spring.SIT = 0.42, 1.45, 0.4, 1.5, 0.6
Spring.ENTER = 0.42 + 1.45 + 0.4 + 1.5 + 0.6 -- от мостка до «сидит»
function Spring.walk(far: number): number
	return clamp(far / 5, 0.5, 2.6)
end

-- Жар: 0 тепло, 1 закипело. Чем больше людей, тем быстрее.
local RATE = { [0] = -1 / 18, 1 / 24, 1 / 18, 1 / 14, 1 / 12, 1 / 11, 1 / 10 }
function Spring.rate(n: number): number
	return RATE[clamp(n, 0, 6)]
end
export type State = { level: number, from: number, rate: number, boom: number, roll: number } -- boom: когда ударил последний гейзер
function Spring.write(s: State): string
	return string.format("%.3f:%.2f:%.4f:%.2f:%.3f", s.level, s.from, s.rate, s.boom, s.roll)
end
function Spring.read(text: string?): State
	local p = if text then string.split(text, ":") else {}
	return { level = tonumber(p[1]) or 0, from = tonumber(p[2]) or 0, rate = tonumber(p[3]) or 0, boom = tonumber(p[4]) or -1e6, roll = tonumber(p[5]) or 0 }
end
function Spring.level(s: State, now: number): number
	return clamp(s.level + s.rate * max(0, now - s.from), 0, 1)
end

-- Гейзер, секунды от удара: дрожит, выстрелил, держит, вода кончилась, завис, упал, вынырнул
Spring.RUMBLE, Spring.RISE, Spring.OFF, Spring.HANG, Spring.DOWN, Spring.FLY = 1.7, 0.5, 5.3, 0.34, 6.3, 8.2
function Spring.high(i: number): number
	return if i == 0 then 14.5 else 8.5 + 1.7 * ((i * 3) % 4)
end
local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
Spring.ease = ease
-- Насколько поднят сидящий i над своим местом и насколько поднят столб под ним.
function Spring.lift(i: number, e: number): (number, number)
	local h = Spring.high(i)
	local late = 0.07 * ((i * 5) % 6)
	local q = e - Spring.RUMBLE - late
	if q < 0 then
		return 0, 0
	elseif e < Spring.OFF then
		local up = 1 - exp(-7.5 * q) * math.cos(6.5 * q) -- перелёт и пружина
		local bob = 0.55 * sin(q * 4.1 + i) * ease(q - 0.6)
		local y = h * up + bob
		return y, y
	end
	local top = h + 0.55 * sin((Spring.OFF - Spring.RUMBLE - late) * 4.1 + i)
	local column = max(0, top * (1 - ease((e - Spring.OFF) / 0.45)))
	local f = clamp((e - Spring.OFF - Spring.HANG) / (Spring.DOWN - Spring.OFF - Spring.HANG), 0, 1)
	if e < Spring.DOWN then
		return top * (1 - f * f) + 0.25 * sin(pi * clamp((e - Spring.OFF) / Spring.HANG, 0, 1)), column
	end
	local w = e - Spring.DOWN
	return -1.5 * exp(-3.2 * w) * sin(5.2 * w), 0
end
-- Брызги: замах, шлепок, долетело, отряхнулся
Spring.SLAP, Spring.HIT, Spring.SPLASH, Spring.AGAIN = 0.34, 0.6, 1.9, 1.3
Spring.BACK = 1.5 -- капибара отвечает
return Spring
