--!strict
-- Горка с ватрушками: форма, поезд, полёт с трамплина, сугроб. Сервер знает места и длины, клиент по тем же числам рисует, лепка (tools/sculpt/kit_hill.py) повторяет height и bend.
-- Оси горки: ноль под краем площадки, -Z вниз по склону, d: сколько проехал по земле.
local Hill = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, sin, pi, sqrt, max = math.clamp, math.sin, math.pi, math.sqrt, math.max
Hill.AT = CFrame.lookAt(V3(301, 0, 172), V3(301 - 0.933, 0, 172 + 0.36))
Hill.TOP, Hill.BACK, Hill.FOOT, Hill.LIP, Hill.HALF = 24, 27, 68, 84, 17
Hill.SEATS, Hill.GAP = 5, 4.7
Hill.FRONT = -2.6 -- где стоит первая ватрушка
Hill.WALK, Hill.PLOP = 1.1, 0.55 -- дошёл, плюхнулся
Hill.PUSH = 1.45 -- раскачка и толчок
Hill.WAIT, Hill.JOIN, Hill.MOST = 5.2, 2.6, 11 -- первый ждёт друзей, каждый новый добавляет, дольше не ждут
Hill.REST = 5.6 -- от сугроба до «снова на ногах»
Hill.TADA = 3.1 -- то же, если устоял
Hill.SIT = 3.0 -- в сугробе: вынырнул и сел
Hill.SPILL = 3.0 -- кувыркается по склону и встаёт
Hill.NEXT = 7 -- следующий поезд уходит не раньше
Hill.REACH = 16 -- откуда садятся
Hill.DRIFT = V3(0, 0, -125)

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
Hill.ease = ease
local function bump(d: number, at: number): number
	local u = clamp(1 - math.abs(d - at) / 5, 0, 1)
	return 1.15 * ease(u)
end
-- Земля под серединой жёлоба: площадка, склон, две кочки, трамплин.
function Hill.ground(d: number): number -- без кочек: по бокам жёлоба
	return if d <= 0 then Hill.TOP else 0.4 + (Hill.TOP - 0.4) * (1 - ease(d / Hill.FOOT))
end
function Hill.height(d: number): number
	local kick = clamp((d - 71) / (Hill.LIP - 71), 0, 1)
	return Hill.ground(d) + bump(d, 27) + bump(d, 45) + 4.8 * kick ^ 1.8
end
function Hill.bend(d: number): number -- жёлоб виляет
	return 3.4 * sin(2 * pi * clamp(d / Hill.FOOT, 0, 1)) * ease(d / 14) * ease((Hill.FOOT + 4 - d) / 14)
end

---------------------------------------------------------------------------
-- Дорожка по длине дуги и разгон
---------------------------------------------------------------------------
local STEP = 0.5
local ROAD: { Vector3 } = {}
local FIRST = -Hill.BACK - 2
for i = 0, math.floor((Hill.LIP - FIRST) / 0.25) do
	local d = FIRST + i * 0.25
	local p = V3(Hill.bend(d), Hill.height(d), -d)
	local last = ROAD[#ROAD]
	if not last then
		table.insert(ROAD, p)
	else
		while (p - last).Magnitude >= STEP do
			last += (p - last).Unit * STEP
			table.insert(ROAD, last)
		end
	end
end
local LONG = (#ROAD - 1) * STEP
function Hill.road(s: number): (Vector3, Vector3) -- точка и направление по длине дуги
	local i = clamp(s / STEP, 0, #ROAD - 2)
	local k = math.floor(i)
	local a, b = ROAD[k + 1], ROAD[k + 2]
	local c, e = ROAD[max(1, k - 1)], ROAD[math.min(#ROAD, k + 4)]
	return a:Lerp(b, i - k), (e - c).Unit
end
local EDGE = Hill.FRONT - FIRST -- длина дуги до первой ватрушки (площадка ровная)
-- Сколько проехал первый к секунде t после толчка: n человек толкают сильнее.
local TICK = 1 / 60
type Run = { s: { number }, v: { number } }
local runs: { Run } = {}
for n = 1, Hill.SEATS do
	local s, v = {}, {}
	local at, speed = EDGE, 0
	local go = 7 + 0.9 * n
	for i = 0, 60 * 12 do
		table.insert(s, at)
		table.insert(v, speed)
		local t = i * TICK
		if t < Hill.PUSH then
			-- раз, два (качнулись назад и вперёд), три: поехали
			speed = if t < 0.75 then 1.5 * sin(t / 0.75 * 2 * pi) * -1 else go * ease((t - 0.75) / (Hill.PUSH - 0.75))
		elseif at < LONG then
			local _, way = Hill.road(at)
			speed = clamp(speed - (way.Y * 34 + 1.2) * TICK, 5, 46)
		end
		at += speed * TICK
	end
	runs[n] = { s = s, v = v }
end
function Hill.gone(n: number, t: number): (number, number)
	local r = runs[clamp(n, 1, Hill.SEATS)]
	local i = clamp(t / TICK, 0, #r.s - 2)
	local k = math.floor(i)
	return r.s[k + 1] + (r.s[k + 2] - r.s[k + 1]) * (i - k), r.v[k + 1]
end
-- Когда место i слетает с трамплина, куда и сколько летит.
local SPOTS = { V3(0, 5.6, -131), V3(-7.5, 5.0, -127), V3(7.5, 5.0, -127), V3(-13, 3.2, -120), V3(13, 3.2, -120) }
Hill.SPOTS = SPOTS
-- Сюда съезжает из сугроба: на ровный снег, лицом наружу.
local OUT = { V3(0, 0, -148), V3(-15, 0, -143), V3(15, 0, -143), V3(-24, 0, -127), V3(24, 0, -127) }
Hill.OUT = OUT
type Jump = { at: number, long: number, from: Vector3, way: Vector3, fall: number }
local jumps: { { Jump } } = {}
for n = 1, Hill.SEATS do
	jumps[n] = {}
	for i = 1, n do
		local t = 0
		while Hill.gone(n, t) - Hill.GAP * (i - 1) < LONG do
			t += TICK
		end
		local _, v = Hill.gone(n, t)
		local from, dir = Hill.road(LONG)
		local to = SPOTS[i]
		local far = ((to - from) * V3(1, 0, 1)).Magnitude
		local long = max(1.15, far / (v * sqrt(dir.X ^ 2 + dir.Z ^ 2)))
		-- вверх как с трамплина, тяжесть такая, чтобы попасть в своё место
		local up = v * dir.Y * 1.15
		local fall = (from.Y + up * long - to.Y) * 2 / (long * long)
		jumps[n][i] = { at = t, long = long, from = from, way = V3((to.X - from.X) / long, up, (to.Z - from.Z) / long), fall = fall }
	end
end
function Hill.jump(n: number, i: number): Jump
	return jumps[clamp(n, 1, Hill.SEATS)][clamp(i, 1, clamp(n, 1, Hill.SEATS))]
end
-- Когда место i из n воткнулось в сугроб и когда снова на ногах.
function Hill.hit(n: number, i: number): number
	local j = Hill.jump(n, i)
	return j.at + j.long
end
function Hill.seated(b: number): (number, number) -- b у севшего: место, с которого подвинулся, или минус столько он идёт к ватрушке
	return if b > 0 then math.clamp(math.floor(b), 1, Hill.SEATS) else 0, max(Hill.WALK, -b)
end
function Hill.walk(far: number): number
	return math.clamp(far / 6, Hill.WALK, 2.6)
end
function Hill.long(n: number, i: number, roll: number): number
	return Hill.hit(n, i) + (if Hill.ending(roll) == "tada" then Hill.TADA else Hill.REST)
end
-- Верх сугроба в осях горки (та же формула в kit_hill.py).
function Hill.drift(x: number, z: number): number
	local y = z - Hill.DRIFT.Z
	local a = math.abs(x)
	return max(0, 5.9 * math.exp(-((x / 9.5) ^ 2 + ((y + 5) / 8) ^ 2)), 5.2 * math.exp(-(((a - 8.5) / 7) ^ 2 + ((y + 0.5) / 7.5) ^ 2)), 3.3 * math.exp(-(((a - 14) / 6.5) ^ 2 + ((y - 5) / 7) ^ 2)))
end
-- Ватрушка места i через t секунд после толчка: дно в середине, верх вверх. Второе: едет, летит или уже в сугробе.
function Hill.tube(n: number, i: number, t: number): (CFrame, string, number)
	local j = Hill.jump(n, i)
	if t < j.at then
		local s = Hill.gone(n, t) - Hill.GAP * (i - 1)
		local p, dir = Hill.road(s)
		local v = select(2, Hill.gone(n, t))
		-- крен в вираже: по изгибу жёлоба
		local a, b = select(2, Hill.road(s - 3)), select(2, Hill.road(s + 3))
		local roll = clamp((b.X - a.X) * v * 0.055, -0.5, 0.5)
		return CFrame.lookAt(p, p + dir) * A(0, 0, -roll), "ride", v
	end
	local e = t - j.at
	local w = math.min(e, j.long)
	local p = j.from + j.way * w - V3(0, j.fall * w * w / 2, 0)
	local dir = V3(j.way.X, j.way.Y - j.fall * w, j.way.Z)
	return CFrame.lookAt(p, p + dir), if e < j.long then "fly" else "stuck", e
end
-- Место на площадке: ватрушка i ждёт.
function Hill.seat(i: number): CFrame
	return CF(0, Hill.TOP, -Hill.FRONT + Hill.GAP * (i - 1))
end
-- Чем кончилось: ноги торчат, торчит одна голова, устоял. hoop: ватрушка наделась сверху.
function Hill.ending(roll: number): (string, boolean)
	local hoop = roll * 7.31 % 1 < 0.72
	return if roll < 0.55 then "legs" elseif roll < 0.84 then "neck" else "tada", hoop
end
return Hill
