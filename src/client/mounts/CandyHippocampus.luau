--!strict
-- Карамельный морской конь. Характер: цирковой скакун на пружине, гордый и щекотливый. Главный миг: встал на распрямлённом хвосте во весь рост и распахнул крылья, как конь на гербе.
-- Чем толкается: задних ног нет, вместо них завиток хвоста. Завиток это колесо и пружина сразу: коснулся снега под крупом, сжался, катится вперёд без скольжения, распрямился и выстрелил телом вперёд и вверх.
-- Дальше как у лошади в карьере: полёт с вытянутыми передними, копыта принимают вес по очереди, тело переваливается через них, хвост в это время подбирается под живот. Крылья бьют вниз в миг толчка хвоста.
-- Шагом он прыгает на одном хвосте, как на пружинке, а копытами перебирает в воздухе.
-- Числа в мерках модели (assets/models/candy_hippocampus.json); у посадки, схода и трюка в studs земли.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Sea = require(script.Parent.Sea)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp, sqrt, atan2 = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp, math.sqrt, math.atan2
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2
local flip_ = Sea.flip

local SPRAY: Make.Burst = { color = Color3.fromHex("8FC9EA"), color2 = Color3.fromHex("D3ECF9"), size = 1.4, life = 0.55, speed = 15, smoke = true, glow = 0, spread = 28, drag = 1.5, gravity = 26 }
local CLOD: Make.Burst = { color = Color3.fromHex("8CC6E8"), color2 = Color3.fromHex("CDE9F8"), size = 0.5, life = 0.65, speed = 22, smoke = true, glow = 0, spread = 24, gravity = 70 }

local Horse: any = {
	height = 10.6, run = 38, soak = 0.5, nose = 4, zoom = 20, bounce = 12, bow = 0.2, stoop = -0.07, turn = 1.05, room = 9, spring = 1.15, loft = 0.16, settle = 0.2, off = 6.4, print = 0, fidget = true, bye = true, close = 0.8, touch = 0.9,
	seat = V3(0, 3.6, 1.05), grip = { V3(0.5, 6.35, -0.3), V3(0.48, 6.15, -0.15) }, reins = true, wide = 2.2, hang = V3(1.95, -1.55, -0.85), legs = {},
	pad = { { 0, 4.41, 0.2, 0.3 }, { 0.3, 4.2, 0.3, 0.2 }, { -0.3, 4.2, 0.3, 0.2 }, { 0, 4.22, 0.5, 0 }, { 0.35, 4.14, 0.5, 0 }, { -0.35, 4.14, 0.5, 0 }, { 0, 3.88, 0.8, 0 }, { 0.35, 3.78, 0.8, 0 }, { -0.35, 3.78, 0.8, 0 }, { 0, 3.45, 1.1, 0 }, { 0.3, 3.3, 1.1, 0 }, { -0.3, 3.3, 1.1, 0 } },
	gaits = { -- шаг это один толчок хвоста
		{ name = "hop", gait = { from = 0, rate = function(v) return 1.25 + 0.05 * v end, duty = 0.5, high = {}, curl = {}, hit = 0, off = {} } },
		{ name = "gallop", gait = { from = 13, rate = function(v) return 1.12 + 0.0155 * v end, duty = 0.5, high = {}, curl = {}, hit = 0, off = {} } },
	},
	soft = { Mane = { 3.2, 0.4, 0.06 }, EarL = { 4, 0.45, 0.15 }, EarR = { 3.8, 0.45, 0.15 } },
	poses = {},
}
local P = Horse.poses

---------------------------------------------------------------------------
-- Хвост-пружина
---------------------------------------------------------------------------
-- t1..t5: пять суставов, плюс вниз и под себя. hold: завиток стоит на снегу (t1 тогда считается сам). ty: весь хвост влево, tf: веер вбок.
-- hL hR: где копыто от плеча (щиколотка), hc: наклон копыта, run: копыта ставит шаг. wu wb: крылья вверх и назад, wf: концы крыльев, mn: грива вперёд, n2: вторая половина шеи.
local DEFAULT: { [string]: any } = { t1 = 0, t2 = 0, t3 = 0, t4 = 0, t5 = 0, hold = 0, tall = 0, up = 0, ty = 0, tf = 0, hL = V3(0, -1.45, -1.5), hR = V3(0, -1.3, -1.35), hc = 0.1, run = 0, wu = 0, wb = 0, wf = 0, wr = 0, ul = 0, ur = 0, bl = 0, br = 0, mn = -0.85, n2 = 0 }
local J = { { 3.04, 0.42 }, { 0.74, 2.57 }, { 1.91, 4.81 }, { 2.68, 3 }, { 1.28, 4.39 } } -- суставы хвоста сбоку: высота, назад
local RIM = { -- чем каждое звено может лечь на снег
	{ { 2.39, -0.25 }, { 0.78, 1.09 }, { 0.14, 2.29 } },
	{ { 0.59, 2.4 }, { 0, 2.92 }, { 0.2, 4.26 }, { 0.6, 4.79 }, { 1.75, 5.32 } },
	{ { 2.38, 5.25 }, { 2.92, 4.98 }, { 3.5, 4.04 }, { 3.29, 3.03 } },
	{ { 0.71, 3.73 }, { 1.58, 2.48 }, { 2.94, 2.67 } },
	{ { 2.83, 8.19 }, { 4.82, 8.18 }, { 6.37, 7.46 }, { 6.76, 5.15 } },
}
-- Нижняя точка хвоста, если первый сустав повернут на a1. up: высота корня хвоста над снегом, tilt: наклон тела. Отдаёт высоту и где она (назад).
local function low(q: { number }, a1: number, up: number, tilt: number, last: number?): (number, number, number)
	local y, z, sum = up, 0, tilt
	local best, back, mid = 99, 0, 0 -- mid: середина завитка
	for n = 1, 5 do
		sum += if n == 1 then a1 else q[n]
		local c, s = cos(sum), sin(sum)
		for _, p in if n <= (last or 5) then RIM[n] else {} do
			local py, pz = p[1] - J[n][1], p[2] - J[n][2]
			local h = y + py * c - pz * s
			if h < best then
				best, back = h, z + py * s + pz * c
			end
		end
		if n < 5 then
			local py, pz = J[n + 1][1] - J[n][1], J[n + 1][2] - J[n][2]
			y, z = y + py * c - pz * s, z + py * s + pz * c
			mid += if n > 1 then z / 3 else 0
		end
	end
	return best, back, mid
end
Horse.low = low
local function stand(q: { number }, up: number, tilt: number): number -- первый сустав, при котором хвост лежит на снегу
	local a, c = -1.9, 1.7
	for _ = 1, 11 do
		local mid = (a + c) / 2
		if low(q, mid, up, tilt) > 0 then
			a = mid
		else
			c = mid
		end
	end
	return (a + c) / 2
end

function Horse.finish(o: any, b: any, dt: number)
	for k, v in DEFAULT do
		if o[k] == nil then
			o[k] = v
		end
	end
	local tail = b.tail or Sea.chain(b, { { "Tail", 9, 0.8 }, { "Tail2", 8, 0.7 }, { "Tail3", 6.5, 0.6 }, { "Tail4", 5.5, 0.55 }, { "Tail5", 4.2, 0.42 } })
	b.tail = tail
	local wag = clamp(b.spin[4] * 0.11, -0.35, 0.35)
	for n, l in tail do
		Sea.bend(b, l, V3(o["t" .. n], if n == 1 then (o.ty - wag) else 0, if n == 5 then o.tf - wag * 0.8 else 0), dt)
	end
	local bank = clamp(b.spin[2] * 0.1, -0.35, 0.35)
	for _, side in { -1, 1 } do
		local x = if side < 0 then "L" else "R"
		local key = "wing" .. x
		local w = b[key] or { Sea.chain(b, { { "Wing" .. x .. "1", 5.2, 0.6 } })[1], Sea.chain(b, { { "Wing" .. x .. "2", 3.4, 0.45 } })[1] }
		b[key] = w
		local up, back = o.wu + side * bank + o[if side < 0 then "ul" else "ur"], o.wb + o[if side < 0 then "bl" else "br"]
		Sea.bend(b, w[1], V3(o.wr, -side * back, side * up), dt)
		Sea.bend(b, w[2], V3(0, -side * 0.5 * back, side * (0.45 * up + o.wf)), dt)
	end
	o.Neck2 = V3(o.n2, 0, 0)
	o.Mane = V3(o.mn, 0.06 * sin(b.t * 2.1) + clamp(b.spin[3] * 0.05, -0.2, 0.2), 0)
	local back = o.ear or 0
	o.EarL, o.EarR = V3(back + 0.1 * sin(b.t * 1.9), 0, 0.15 * back), V3(back + 0.1 * sin(b.t * 1.9 + 1), 0, -0.15 * back)
	if o.tall > 0 then -- стоит на хвосте: тело поднято ровно настолько, чтобы изгиб хвоста упирался в снег там же, где лежал завиток
		local q, p = {}, o.pitch or 0
		for n, l in tail do
			q[n] = l.x.X
		end
		local c, sn = cos(p), sin(p)
		local up = 3.95 - 0.91 * c - 0.88 * sn
		local deep, _, back = low(q, q[1], up, p, 4)
		local root = -0.46 - 0.91 * sn + 0.88 * c
		local y = -deep + o.up
		o.y = max(y, o.y + (y - o.y) * o.tall)
		o.z += (3.9 - root - back - o.z) * o.tall
	end
	b.ndt = (b.ndt or 0) + dt
end

---------------------------------------------------------------------------
-- Копыта
---------------------------------------------------------------------------
local L1, L2 = V3(-0.27, 0.07, -1.56), V3(0.08, -1.59, 0.19) -- плечо, голень
local R1, R2 = atan2(L1.Y, L1.Z), atan2(L2.Y, L2.Z)
local N1, N2 = sqrt(L1.Y ^ 2 + L1.Z ^ 2), sqrt(L2.Y ^ 2 + L2.Z ^ 2)
local FLAT, HEEL = -0.46, 1.2 -- копыто стоит плашмя; щиколотка над подошвой
local DUTY, FIRST, LAG = 0.19, 0.49, 0.055
local SWING = { -- щиколотка от плеча после отрыва: сложил под грудь, вынес вперёд, потянулся к снегу
	{ -0.15, V3(0, -2.6, 0.2) }, { 0, V3(0, -2.55, 1.0) }, { 0.2, V3(0, -1.75, 1.0) }, { 0.45, V3(0, -1.0, -0.35) }, { 0.7, V3(0, -0.95, -2.1) }, { 0.9, V3(0, -2.0, -2.15) }, { 1, V3(0, -2.5, -1.85) }, { 1.15, V3(0, -2.7, -1.3) },
}
local HOOF = { { -0.1, 0.2 }, { 0, 0.75 }, { 0.2, 1.5 }, { 0.5, 1.1 }, { 0.8, 0.0 }, { 1, -0.3 }, { 1.1, -0.46 } }
local function hoof(b: any, side: number, o: any, dt: number)
	local s = b.s
	local x = if side < 0 then "L" else "R"
	local name = "LegF" .. x
	local nodes = b.rig.nodes
	local chest = Kit.bone(b, "Chest")
	local top = chest * (b.homes[name .. "1"] - b.homes.Chest)
	local l = b["hoof" .. x]
	if not l then
		l = { at = top + o["h" .. x] * s, turn = 0.1, on = false }
		b["hoof" .. x] = l
	end
	local base: CFrame = b.base or CFrame.identity
	local goal, turn = top + o["h" .. x] * s, o.hc
	goal = V3(goal.X, max(goal.Y, HEEL * 0.96 * s), goal.Z)
	local rate = 24
	local run = o.run > 0.5
	if run ~= l.run then -- сменил походку: новое движение набирает силу четверть секунды
		l.run, l.mix = run, 0
	end
	l.mix = min(1, l.mix + dt * 4)
	if run then
		local p = (b.phase - FIRST - (if side < 0 then 0 else LAG)) % 1
		if p < DUTY and (l.on or l.mix > 0.9) then
			if not l.on then -- поставил: дальше копыто стоит на месте
				l.on = true
				local z = -(1.5 * s)
				local at = base * V3(b.homes[name .. "3"].X * 1.05, 0, top.Z + z)
				l.p = V3(at.X, base.Y, at.Z)
				l.hit = true
			end
			local u = p / DUTY
			local roll = 0.55 * ease((u - 0.55) / 0.45) -- катится через зацеп
			local at = base:PointToObjectSpace(l.p)
			goal = at + V3(0, (HEEL * cos(roll) + 0.3 * sin(roll)) * s, (0.1 - 0.9 * sin(roll) * 0.5) * s)
			turn = FLAT - roll
			rate = 60 + 200 * ease(u * 4)
		else
			if l.on then
				l.on = false
			end
			local u = max(0, (p - DUTY) / (1 - DUTY))
			goal = top + keys(SWING, u) * s
			goal = V3(goal.X, max(goal.Y, 0.9 * s), goal.Z)
			turn = -keys(HOOF, u)
			rate = 45
		end
	else
		l.on = false
	end
	-- Догоняет в осях тела: рывка при смене походки нет.
	local k = 1 - exp(-dt * rate * (0.15 + 0.85 * ease(l.mix)))
	l.at += (goal - l.at) * k
	l.turn += (turn - l.turn) * k
	local d = chest:PointToObjectSpace(l.at) - (b.homes[name .. "1"] - b.homes.Chest)
	local far = clamp(sqrt(d.Y ^ 2 + d.Z ^ 2), 0.9 * s, (N1 + N2) * 0.995 * s)
	local to = atan2(d.Y, d.Z) % TAU
	local open = math.acos(clamp(((N1 * s) ^ 2 + far * far - (N2 * s) ^ 2) / (2 * N1 * s * far), -1, 1))
	local one = to - open
	local ky, kz = N1 * s * sin(one), N1 * s * cos(one)
	local two = atan2(sin(to) * far - ky, cos(to) * far - kz)
	local a1, a2 = Kit.near(R1 - one), Kit.near(R2 - two)
	local out = clamp((d.X / s - (L1.X + L2.X) * -side) / 2.6, -0.5, 0.5)
	local cx = select(1, chest:ToEulerAnglesYXZ())
	nodes[b.index[name .. "1"]].rot = A(0, 0, out) * A(a1, 0, 0)
	nodes[b.index[name .. "2"]].rot = A(a2 - a1, 0, 0)
	nodes[b.index[name .. "3"]].rot = A(Kit.near(l.turn - cx - a2), 0, 0)
	if l.hit then
		l.hit = false
		if b.near then
			Fx.burst(CF(l.p) * base.Rotation * A(0.6, side * 0.4, 0), 4, CLOD)
			Sea.hear(l.p, "snow_kick", 1.2 + 0.1 * side, 0.2)
		end
	end
end

function Horse.plant(b: any, _: CFrame?)
	local o = b.o
	if not o or not o.t1 then
		return
	end
	local dt = b.ndt or 0
	b.ndt = 0
	local s, nodes = b.s, b.rig.nodes
	-- Завиток: стоит на снегу, а не висит и не тонет.
	local root = Kit.bone(b, "Body") * (b.homes.Tail - b.homes.Body)
	local tilt = select(1, Kit.bone(b, "Body"):ToEulerAnglesYXZ())
	local q = {}
	for n, l in b.tail do
		q[n] = l.x.X
	end
	local up = root.Y / s
	local a1 = q[1]
	local flat = stand(q, up, tilt)
	a1 += (flat - a1) * o.hold
	if o.tall == 0 and low(q, a1, up, tilt) < 0 then
		a1 = flat
	end
	local l = b.tail[1]
	nodes[l.i].rot = A(0, l.x.Y, 0) * A(a1, 0, l.x.Z)
	l.x = V3(l.x.X + (a1 - l.x.X) * o.hold, l.x.Y, l.x.Z) -- пружина помнит, где завиток лежит: отрывается без рывка
	if dt > 0 then
		hoof(b, -1, o, dt)
		hoof(b, 1, o, dt)
	end
	if not b.hoofs then
		b.hoofs = { b.index.LegFL1, b.index.LegFL2, b.index.LegFL3, b.index.LegFR1, b.index.LegFR2, b.index.LegFR3 }
	end
	Sea.calm(b, b.hoofs, 23)
	-- Снег из-под завитка: коснулся и вытолкнул.
	local p, was = b.phase, b.was0 or 0
	b.was0 = p
	if b.base and dt > 0 and (b.state == "gallop" or b.state == "hop") then
		local function passed(at: number): boolean
			return (p - at) % 1 < 0.5 and (was - at) % 1 >= 0.5
		end
		local fast = b.state == "gallop"
		local _, z = low(q, a1, up, tilt)
		if passed(0.03) then
			Kit.hit(b, (if fast then 2 else 1) * s)
		end
		if passed(if fast then 0.17 else 0.3) then
			local at = b.base * V3(0, 0.2, root.Z + z * s)
			Fx.burst(CF(at) * b.base.Rotation * A(0.95, 0, 0), if fast then 9 else 3, SPRAY)
			Sea.hear(at, "snow_kick", 0.85, if fast then 0.3 else 0.14)
			if fast then
				Sea.hear(at, "boing", 1.5 + 0.12 * sin(b.t * 31), 0.06)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
local function rest(o: any, i: Kit.Info)
	local t = i.t
	local air = sin(t * 1.8)
	-- Сидит на завитке, как на пружинке: чуть покачивается и перебирает копытами.
	o.y, o.pitch, o.roll = -0.25 + 0.07 * air, -0.16 + 0.025 * sin(t * 1.8 - 0.6), 0.02 * sin(t * 1.1)
	o.neck, o.n2, o.nose = -0.22 + 0.03 * sin(t * 0.9), -0.05, 0.12
	o.look, o.tilt = 0.25 * sin(t * 0.53), 0.06 * sin(t * 0.7)
	o.swell = 0.03 * air
	o.hold, o.t2, o.t3, o.t4, o.t5 = 1, 0.05 * air, 0.04 * sin(t * 1.8 - 0.5), 0.05 * sin(t * 1.8 - 1), 1.15 + 0.1 * sin(t * 1.3) -- веер отложен назад, иначе из-за спины закрывал седоку ноги
	o.tf = 0.45 + 0.1 * sin(t * 0.9)
	local paw = hill(t % 3.4, 0.2, 0.5, 1.5, 1.9)
	o.hL = V3(0, -1.75 + 0.3 * paw * sin(t * 6.5) + 0.05 * air, -1.25 - 0.3 * paw * cos(t * 6.5))
	o.hR = V3(0, -1.65 - 0.3 * paw * sin(t * 6.5) + 0.05 * air, -1.15 + 0.3 * paw * cos(t * 6.5))
	o.hc = -0.35
	o.wu, o.wb, o.wf = -0.28 + 0.06 * sin(t * 1.8 - 1), 0.3, 0
	o.jaw = 0.04 + 0.04 * air
end
function P.idle(o: any, _: number, i: Kit.Info)
	rest(o, i)
	-- Раз в 8 секунд встряхивает гривой и фыркает.
	local t = (i.t + 2) % 8
	local w = hill(t, 0.3, 0.5, 1.1, 1.4)
	o.tilt += 0.3 * w * sin(t * 21)
	o.nose += -0.15 * w
	o.neck += 0.1 * w
	o.wu += 0.25 * w
	o.jaw += 0.2 * w
end
-- Шагом: подпрыгивает на завитке. Копыта в воздухе, перебирают.
function P.hop(o: any, p: number, i: Kit.Info)
	rest(o, i)
	local on = clamp(i.speed / 10, 0.35, 1)
	local sink = keys({ { -0.2, 0.3 }, { 0, 0 }, { 0.16, -1 }, { 0.42, 0 }, { 0.72, 0.75 }, { 1, 0 }, { 1.16, -1 } }, p)
	o.y = -0.2 + 0.5 * on * sink
	o.pitch = -0.2 + 0.07 * on * wave(p, 0.5)
	o.neck = -0.2 - 0.07 * on * wave(p, 0.55)
	o.nose = 0.12
	o.hold = 1 - hill(p, 0.42, 0.5, 0.9, 0.99)
	local z = keys({ { -0.3, 0.3 }, { 0, 0.34 }, { 0.42, -0.34 }, { 0.72, 0 }, { 1, 0.34 }, { 1.42, -0.34 } }, p)
	o.t1 = 0.1 + 0.35 * z
	o.t2, o.t3, o.t4 = 0.55 * on * z, 0.12 * on * wave(p, 0.16), 0.12 * on * wave(p, 0.2)
	o.t5 = 0.95 - 0.1 * on + 0.25 * on * wave(p, 0.35)
	o.tf = 0.4
	local q = p * TAU
	o.hL = V3(0, -1.6 + 0.4 * sin(q), -1.35 - 0.45 * cos(q))
	o.hR = V3(0, -1.6 - 0.4 * sin(q), -1.35 + 0.45 * cos(q))
	o.wu, o.wb = -0.25 + 0.16 * on * wave(p, 0.05), 0.35
end
local GY = { { -0.17, 0.11 }, { 0, -0.12 }, { 0.09, -0.3 }, { 0.25, -0.02 }, { 0.4, 0.2 }, { 0.5, 0.1 }, { 0.62, -0.06 }, { 0.72, 0.02 }, { 0.83, 0.11 }, { 1, -0.12 }, { 1.09, -0.3 } }
local GP = { { -0.17, -0.34 }, { 0, -0.24 }, { 0.12, -0.14 }, { 0.27, -0.03 }, { 0.4, -0.1 }, { 0.52, -0.32 }, { 0.64, -0.46 }, { 0.83, -0.34 }, { 1, -0.24 }, { 1.12, -0.14 } }
local T1 = { { -0.15, 0.95 }, { 0, 0.85 }, { 0.25, -0.1 }, { 0.4, -0.15 }, { 0.6, 0.15 }, { 0.8, 0.9 }, { 1, 0.85 }, { 1.25, -0.2 } } -- в полёте: вытянут назад, потом подобран под живот
local T2 = { { -0.15, 0.5 }, { 0, 0.55 }, { 0.12, 0.1 }, { 0.25, -0.2 }, { 0.4, -0.2 }, { 0.6, 0 }, { 0.8, 0.45 }, { 1, 0.55 }, { 1.12, 0.1 } }
function P.gallop(o: any, p: number, i: Kit.Info)
	local on = 0.75 + 0.25 * clamp((i.speed - 18) / 18, 0, 1)
	o.y = -0.3 + on * keys(GY, p)
	o.pitch = -0.24 + on * (keys(GP, p) + 0.24)
	o.z = -0.2 * on * wave(p, 0.27)
	o.arch = 0.06 * on * wave(p, 0.85)
	-- Шея кивает навстречу: голова остаётся ровной и тянется вперёд на толчке.
	o.neck = -0.36 - 0.1 * on * wave(p, 0.3)
	o.n2 = -0.08 - 0.06 * on * wave(p, 0.36)
	o.nose = 0.25 + 0.05 * on * wave(p, 0.45)
	o.hold = 1 - hill(p, 0.24, 0.32, 0.9, 0.99)
	o.t1, o.t2 = keys(T1, p), on * keys(T2, p)
	o.t3 = on * (0.75 * hill(p, 0.1, 0.27, 0.36, 0.66) - 0.14 * hill(p, 0.9, 1.02, 1.05, 1.16) - 0.14 * hill(p, -0.1, 0.02, 0.05, 0.16)) -- сжался, распрямился, снова свился
	o.t4 = on * (0.9 * hill(p, 0.13, 0.3, 0.4, 0.7) - 0.16 * hill(p, 0.92, 1.04, 1.07, 1.2) - 0.16 * hill(p, -0.08, 0.04, 0.07, 0.2))
	o.t5 = on * (0.1 + 0.2 * wave(p, 0.55) + 0.85 * max(0, wave(p, 0.97)) ^ 2) -- хвост подобран высоко: веер ложится назад и не закрывает седока
	o.run = 1
	o.wu = on * (0.4 * wave(p, 0.9) - 0.16) -- вниз вместе с толчком хвоста
	o.wb, o.wf, o.wr = 0.45, 0.12 * on * wave(p, 0.02), 0
	o.ear = 0.35
	o.jaw = 0.05 + 0.1 * hill(p, 0.1, 0.25, 0.4, 0.7)
end
function P.air(o: any, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	o.y = 0.1
	o.pitch = keys({ { 0, 0.05 }, { 0.2, 0.16 }, { 0.55, -0.15 }, { 0.85, -0.4 }, { 1, -0.25 } }, u)
	o.neck, o.n2, o.nose = -0.3, -0.05, 0.18
	o.t1 = keys({ { 0, -0.3 }, { 0.3, -0.45 }, { 0.65, 0.2 }, { 1, 0.7 } }, u)
	o.t2 = keys({ { 0, -0.75 }, { 0.3, -0.7 }, { 0.7, 0 }, { 1, 0.3 } }, u)
	o.t3, o.t4, o.t5 = -0.35 * (1 - u), -0.3 * (1 - u), 0.3 * sin(u * 7)
	o.hL = keys({ { 0, V3(0, -0.9, -2.2) }, { 0.4, V3(0, -0.9, -1.1) }, { 0.8, V3(0, -2, -2) }, { 1, V3(0, -2.3, -1.8) } }, u)
	o.hR = keys({ { 0, V3(0, -1.3, -1.9) }, { 0.4, V3(0, -1.1, -0.9) }, { 0.85, V3(0, -2, -1.8) }, { 1, V3(0, -2.3, -1.6) } }, u)
	o.hc = -0.8 + 0.4 * u
	o.wu, o.wb = keys({ { 0, -0.5 }, { 0.25, -0.35 }, { 0.5, 0.3 }, { 1, 0.25 } }, u), 0.25
	o.ear = 0.3
end
function P.land(o: any, _: number, i: Kit.Info)
	rest(o, i)
	o.y, o.pitch, o.wu = -0.55, -0.22, 0.25
end
P.lie = P.land

---------------------------------------------------------------------------
-- Приход и посадка: кланяется, приподняв крыло; игрок берётся за гриву и вскакивает, как вольтижёр; завиток пружинит под новым весом
---------------------------------------------------------------------------
local X, Z, FACE, COME = -3, 1.7, -1.05, -1.9 -- где стоит игрок: слева, у крупа, лицом к седлу. COME: куда смотрел, пока конь проходил мимо него слева; доворачивает уже у бока
function Horse.berth(one: any): CFrame
	return (CF(-X * one.side, 0, Z) * A(0, -one.side * COME, 0)):Inverse()
end
local KEYS = { "y", "pitch", "roll", "neck", "n2", "nose", "look", "tilt", "yaw", "jaw", "wu", "wb", "wf", "ul", "ur", "bl", "br", "hL", "hR", "hc", "hold", "t1", "t2", "t3", "t4", "t5", "ty", "ear", "mn", "x", "z", "swell" }
function P.offer(o: any, _: number, i: Kit.Info)
	rest(o, i)
	Sea.offer(o, i.own, KEYS)
end
P.away = P.offer
local function bowed(side: number, w: number): any -- поклон: одна нога вперёд, другая поджата, крыло со стороны игрока поднято
	local near_, far = if side < 0 then "L" else "R", if side < 0 then "R" else "L"
	return {
		y = -0.25 - 0.45 * w, pitch = -0.16 - 0.3 * w, roll = -side * 0.05 * w, neck = -0.22 - 0.22 * w, n2 = -0.05 - 0.1 * w, nose = 0.12 - 0.05 * w, look = -side * 0.55 * w,
		["h" .. far] = V3(0, -1.75 - 0.55 * w, -1.25 - 0.95 * w), ["h" .. near_] = V3(0, -1.65 + 0.2 * w, -1.15 + 0.35 * w), hc = -0.35 - 0.1 * w,
		[if side < 0 then "ul" else "ur"] = 0.5 * w, [if side < 0 then "bl" else "br"] = -0.75 * w, ear = 0.2 * w,
	}
end
local RISE, OUT = 1.5, 0.4
function Horse.enter(one: any, _: CFrame)
	if one.hits.dig then
		one.gap = RISE
	end
end
function Horse.arrive(one: any, base: CFrame, dt: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local left = one.gap - t
	b.own.put = bowed(one.side, ease(1 - left / 0.45))
	if not one.hits.dig then
		return base, if left < 0.45 then "offer" else nil, 0.25
	end
	base = one.goal
	local y, u = Sea.rise(one, t, tools, OUT, 11, 2.4, 1.05, 1.8)
	local x = if one.side < 0 then "l" else "r"
	local up = 1 - ease((u - 0.5) / 0.4)
	b.own.near = x
	b.own.put["u" .. x], b.own.put["b" .. x] = max(b.own.put["u" .. x], 1.1 * up), min(b.own.put["b" .. x], -0.75 * up)
	if u > 0.5 and not one.hits.flop then
		one.hits.flop = true
		Kit.hit(b, 6 * b.s)
		for n = 0, 5 do
			Fx.burst(base * A(0, n * pi / 3, 0) * CF(0, 0.2, 0.5) * A(-0.9, 0, 0), 4, SPRAY)
		end
		tools.hear(base.Position, "boing", 0.9, 0.4)
	end
	local _ = dt
	return base * CF(0, y, 0), if u > 0.46 then "offer" else "pop", if u > 0.46 then 0.22 else 0.05
end
function P.pop(o: any, _: number, i: Kit.Info) -- вылетел свечкой: хвост распрямлён, крылья вниз
	rest(o, i)
	o.y, o.pitch, o.neck = 0, 0.12, 0
	o.hold, o.t1, o.t2, o.t3, o.t4 = 0, 0.2, -0.7, -0.3, -0.3
	o.wu, o.wb = -0.45, 0.1
	local x = i.own.near
	if x then -- рядом стоит игрок: ближнее крыло сложено вверх
		o["u" .. x], o["b" .. x] = 1.55, -0.75
	end
	o.hL, o.hR = V3(0, -0.8, -1.9), V3(0, -1.1, -1.6)
end

local DIP, JUMP, TOP, SAT = 0.3, 0.4, 0.62, 0.86
Horse.board = { long = 1.5, root = 0.34, free = 0.95, sat = SAT, weight = 4.5, pose = function(one: any, t: number): (string?, number)
	local side = one.side
	local w = bowed(side, 1 - ease((t - 0.62) / 0.5))
	local u = max(0, t - SAT)
	local ring = if u > 0 then exp(-4.2 * u) * sin(15 * u) else 0 -- завиток сжался под весом, подбросил, успокоился
	w.y += -0.42 * ring - 0.1 * hill(t, 0.12, 0.3, 0.36, 0.5)
	w.pitch += 0.1 * ring
	w.neck -= 0.12 * ring
	w.roll += side * 0.08 * hill(t, 0.1, DIP, JUMP, 0.6) -- повис на гриве: его тянет вбок
	w.t2, w.t3 = -0.25 * ring, -0.12 * ring
	w.wu = -0.28 + 0.3 * hill(t, SAT - 0.02, SAT + 0.1, SAT + 0.16, SAT + 0.45)
	w.nose = (w.nose or 0) + 0.18 * hill(t, SAT, SAT + 0.1, SAT + 0.2, SAT + 0.5)
	w[if side < 0 then "ur" else "ul"], w[if side < 0 then "br" else "bl"] = -0.4 * hill(t, 0.74, 0.86, 0.95, 1.25), 0 -- дальнее крыло опустил: над ним проходит рука
	w.hold = 1
	one.body.own.put = w
	return "offer", 0.1
end }
function Horse.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s, o = Saddle.call(one, t, left, at)
	return s, o
end
function Horse.climb(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local ride: any = Saddle.sit(one)
	if side > 0 then
		ride = Stance.flip(ride)
	end
	local H = ride.hip * k
	local flip = Sea.flip
	local s = Stance.of({})
	local hip: Vector3
	local A0, A1 = V3(X, 0, Z), V3(X + 0.45, 0, Z - 0.25)
	if t < JUMP then
		hip = A0:Lerp(A1, ease(t / 0.24)) - V3(0, 0.75 * k * hill(t, 0.14, DIP, DIP + 0.02, JUMP + 0.02), 0)
	else
		local u = clamp((t - JUMP) / (SAT - JUMP), 0, 1)
		local v = V3(2.5, 13, -1)
		local long = SAT - JUMP
		local u2, u3 = u * u, u * u * u
		hip = A1 * (2 * u3 - 3 * u2 + 1) + v * long * (u3 - 2 * u2 + u) + H * (3 * u2 - 2 * u3) + V3(1, -9, 0) * long * (u3 - u2)
	end
	s.hip = hip / k
	local turn = (FACE + (COME - FACE) * (1 - ease((t + 0.02) / 0.26))) * (1 - ease((t - 0.36) / 0.34))
	local air = hill(t, JUMP - 0.04, 0.56, 0.7, SAT)
	s.lean = V3(0.16 * hill(t, 0.1, DIP, JUMP, 0.5) + 0.62 * air, turn, 0.18 * air)
	s.back = V3(0.25 * hill(t, 0.1, DIP, 0.34, 0.46) + 0.1 * air, 0, 0)
	s.look = V3(0.25 * hill(t, 0, 0.12, 0.5, 0.7), 0.25 * air, 0)
	-- Ноги: шагнул, присел, оттолкнулся; левая поджата, правая по дуге над крупом.
	local function floor(x: number, from: Vector3, yaw: number): Vector3
		return from + A(0, yaw, 0) * V3(0.5 * k * x, 0, 0)
	end
	local rf = Sea.step(t, floor(1, A0, COME), floor(1, A1, FACE) + V3(0.1, 0, 0), 0, 0.15, 0.3)
	local lf = Sea.step(t, floor(-1, A0, COME), floor(-1, A1, FACE), 0.1, 0.25, 0.3)
	local off = ease((t - JUMP + 0.02) / 0.09)
	local r0: Vector3, l0: Vector3 = ride.rf, ride.lf
	local hang, hangl = r0 * k, V3(-l0.X, l0.Y, l0.Z) * k
	local over = keys({ { JUMP - 0.06, hip + V3(-0.3, 0.2, 0.9) }, { 0.52, hip + V3(0.1, 1.2, 2.1) }, { 0.66, hip + V3(1.5, 1.95, 1.55) }, { 0.78, hip + V3(1.9, 1.3, 0.2) }, { SAT, hang } }, t)
	local tuck = keys({ { JUMP - 0.06, hip + V3(-0.35, 0.05, 0.5) }, { 0.54, hip + V3(-0.35, 0.5, 0.75) }, { 0.7, hip + V3(-0.75, 0.5, 0.3) }, { SAT, hangl } }, t)
	rf = rf:Lerp(over, off)
	lf = lf:Lerp(tuck, off)
	s.lf, s.rf = V3(-lf.X, lf.Y, lf.Z) / k, rf / k
	local toe = 0.55 * hill(t, JUMP - 0.05, JUMP + 0.05, 0.72, SAT)
	s.lt, s.rt = V3(turn, toe, 0), V3(-turn, toe, 0)
	s.lh, s.rh = V3(0.35, -1.4, -0.7), V3(0.4, -1.5, -0.6)
	s = Stance.mix(s, ride, ease((t - SAT + 0.12) / 0.18))
	local give = hill(t, SAT - 0.02, SAT + 0.09, SAT + 0.12, SAT + 0.36)
	s.back += V3(0.08 * give, 0, 0)
	s.look += V3(0, -0.2 * give, 0)
	local o: any = { step = t < 0.3 }
	local one_, two = ease((t - 0.06) / 0.16), ease((t - SAT + 0.02) / 0.14)
	o.lh = { at = flip(Kit.grip(b, if side < 0 then -1 else 1), side), n = V3(-0.5, 0.5, 0.5), w = one_ }
	local push = hill(t, 0.16, 0.3, 0.6, 0.74) -- правая толкается от спины
	if push > two then
		o.rh = { at = flip((b.body * (V3(side * 0.42, 4.5, 0.75) * b.s)), side), n = V3(0, 1, 0), w = push }
	elseif two > 0 then
		o.rh = { at = flip(Kit.grip(b, if side < 0 then 1 else -1), side), n = V3(0.5, 0.5, 0.5), w = two }
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход: перемахнул через круп, пружина подтолкнула, спрыгнул вбок
---------------------------------------------------------------------------
local OFF, LAND = 0.36, 0.68
local GO, TURN = V3(-5.9, 0, 1.9), 0.9
Horse.leave = { long = 1.12, off = OFF - 0.04, feet = LAND, pose = function(one: any, t: number): (string?, number)
	local side = one.side
	local up = ease(t / 0.18) * (1 - ease((t - 0.7) / 0.3))
	local near_ = if side < 0 then "L" else "R"
	local w: any = bowed(side, 0)
	w[if side < 0 then "ul" else "ur"], w[if side < 0 then "bl" else "br"] = 0.5 * up, -0.75 * up
	local sink = hill(t, 0.08, 0.26, 0.28, 0.42)
	w.y = -0.25 - 0.45 * sink + 0.4 * hill(t, 0.3, 0.44, 0.5, 0.8) - 0.12 * hill(t, 0.66, 0.8, 0.84, 1.1)
	w.pitch = -0.16 - 0.08 * sink + 0.06 * hill(t, 0.3, 0.44, 0.5, 0.8)
	w.roll = -side * (0.1 * sink - 0.07 * hill(t, 0.36, 0.5, 0.56, 0.9))
	w.look = -side * 0.9 * ease((t - 0.3) / 0.35)
	w.n2, w.neck = 0.14 * up, -0.3 * up - 0.22 * (1 - up) -- отвёл шею от лица седока
	w.hold = 1
	local _ = near_
	one.body.own.put, one.body.own.part = w, side
	return "offer", 0.1
end }
function Horse.spot(one: any): CFrame
	return CF(-GO.X * one.side, 0, GO.Z) * A(0, -one.side * TURN, 0)
end
function Horse.slide(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local ride: any = Saddle.sit(one)
	if side > 0 then
		ride = Stance.flip(ride)
	end
	local H = ride.hip * k
	if t < OFF then
		one.fly = H
	end
	H = one.fly or H
	local swing = ease(t / 0.3)
	local P0 = H + V3(-0.9, 0.75, 0.7) * ease(t / OFF)
	local hip: Vector3
	if t < OFF then
		hip = P0
	else
		local u = clamp((t - OFF) / (LAND - OFF), 0, 1)
		hip = P0:Lerp(V3(-5.1, -0.15, 1.7), u) + V3(0, 4 * 0.8 * u * (1 - u), 0)
		if not one.doll.d.knees then -- у R6 нога палкой: скорость гасит заранее, коленом не сможет
			local u2, u3 = u * u, u * u * u
			hip = V3(hip.X, P0.Y * (2 * u3 - 3 * u2 + 1) + (3.05 - P0.Y) * (u3 - 2 * u2 + u) - 1.6 * (u3 - u2), hip.Z)
		end
		if t > LAND then
			local v = ease((t - LAND) / 0.34)
			hip = V3(-5.1, -0.15, 1.7):Lerp(V3(GO.X, 0, GO.Z), v) - V3(0, (if one.doll.d.knees then 23 else 0) * k * (t - LAND) * exp(-11 * (t - LAND)) * (1 - ease((t - LAND - 0.2) / 0.2)), 0) -- ноги гасят скорость падения
		end
	end
	local turn = keys({ { 0, 0 }, { 0.16, 0 }, { OFF, 0.25 }, { LAND, 0.75 }, { 0.95, TURN } }, t)
	local s = Stance.of({})
	s.hip = hip / k
	local lift = hill(t, 0.02, 0.2, 0.32, 0.5)
	s.lean = V3(0.06 * lift + 0.22 * hill(t, LAND - 0.02, LAND + 0.1, LAND + 0.12, LAND + 0.32), turn, 0.12 * lift)
	s.back = V3(0.15 * lift + 0.25 * hill(t, LAND - 0.02, LAND + 0.1, LAND + 0.12, LAND + 0.32), 0, 0)
	s.look = V3(0.2 * hill(t, 0.3, 0.45, 0.6, 0.75), -0.25 * hill(t, 0.34, 0.46, 0.6, 0.76), 0)
	local r0: Vector3, l0: Vector3 = ride.rf, ride.lf
	local hang, hangl = r0 * k, V3(-l0.X, l0.Y, l0.Z) * k
	local over = keys({ { 0, hang }, { 0.12, hip + V3(1.7, 1.3, 0.9) }, { 0.22, hip + V3(0.9, 1.9, 1.9) }, { 0.32, hip + V3(0, 1.0, 1.7) }, { 0.46, hip + V3(0.3, 0.35, 0.6) }, { LAND, hip + V3(0.45, 0.2, -0.1) } }, t)
	local left = keys({ { 0, hangl }, { 0.2, hip + V3(-0.3, 0.3, 0.1) }, { 0.34, hip + V3(-0.4, 0.05, 0.1) }, { 0.5, hip + V3(-0.5, 0.55, 0.2) }, { LAND, hip + V3(-0.5, 0.2, -0.3) } }, t)
	local spin = A(0, 0.75, 0)
	local landL, landR = V3(-5.1, 0, 1.7) + spin * V3(-0.55 * k, 0, 0), V3(-5.1, 0, 1.7) + spin * V3(0.55 * k, 0, 0)
	local endL, endR = V3(GO.X, 0, GO.Z) + A(0, TURN, 0) * V3(-0.5 * k, 0, 0), V3(GO.X, 0, GO.Z) + A(0, TURN, 0) * V3(0.5 * k, 0, 0)
	local down = ease((t - LAND + 0.12) / 0.12)
	local rf, lf = over:Lerp(landR, down), left:Lerp(landL, down)
	lf = Sea.step(t, lf, endL, LAND + 0.1, LAND + 0.27, 0.3)
	rf = Sea.step(t, rf, endR, LAND + 0.22, LAND + 0.4, 0.3)
	s.lf, s.rf = V3(-lf.X, max(0, lf.Y), lf.Z) / k, V3(rf.X, max(0, rf.Y), rf.Z) / k
	local toe = 0.45 * hill(t, 0.06, 0.2, 0.5, LAND - 0.04)
	s.lt, s.rt = V3(turn, toe, 0), V3(-turn, toe, 0)
	local wide, calm = hill(t, OFF, 0.5, 0.76, 1), ease((t - 0.8) / 0.25)
	s.lh = V3(0.5, -1.3, -0.5):Lerp(V3(1.25, -0.3, -0.1), wide):Lerp(V3(0.35, -1.95, 0), calm)
	s.rh = V3(0.5, -1.3, -0.5):Lerp(V3(1.25, -0.1, -0.1), wide):Lerp(V3(0.35, -1.95, 0), calm)
	s = Stance.mix(ride, s, ease(t / 0.12))
	local o: any = { step = t > 0.5 }
	local hold = 1 - ease((t - OFF + 0.02) / 0.1)
	if hold > 0 then
		o.lh = { at = flip_(Kit.grip(b, if side < 0 then -1 else 1), side), n = V3(-0.5, 0.5, 0.5), w = hold }
		o.rh = { at = flip_(Kit.grip(b, if side < 0 then 1 else -1), side), n = V3(0.5, 0.5, 0.5), w = hold }
	end
	local _ = swing
	return s, o
end

-- Прощается: встал на дыбы, помахал копытами и крыльями, приземлился, в два скачка ушёл и нырнул.
function Horse.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b, t = q.body, q.t
	local side: number = b.own.part or -1
	b.own.bye = t
	local up = hill(t, 0.1, 0.4, 1.0, 1.25)
	local at, w, gone = Sea.leave(q, dt, 1.3, 24, 1.85, 0.75)
	local go = ease((t - 1.3) / 0.15)
	local hop = abs(sin((t - 1.3) * 7)) * go
	b.own.put = {
		y = -0.25 + 0.5 * up - 0.3 * hill(t, 1.05, 1.22, 1.26, 1.36), pitch = -0.16 + 0.55 * up - 0.1 * go - 0.9 * ease((w - 0.15) / 0.4), neck = -0.22 + 0.1 * up, look = -side * 0.7 * (1 - go), roll = 0,
		hL = V3(0, -1.2 + 0.6 * up * sin(t * 15), -1.5 - 0.4 * up * cos(t * 15)), hR = V3(0, -1.2 - 0.6 * up * sin(t * 15), -1.5 + 0.4 * up * cos(t * 15)),
		wu = 0.35 * up * sin(t * 13) - 0.4 * go * sin((t - 1.3) * 14), wb = 0.35 - 0.3 * up, hold = (1 - go) * (1 - w), [if side < 0 then "ul" else "ur"] = 0.7 * (1 - go), [if side < 0 then "bl" else "br"] = -0.75 * (1 - go), t1 = 0.5 * sin((t - 1.3) * 14) * go, t2 = -0.3 * go, jaw = 0.25 * up, nose = 0.12 + 0.2 * up,
	}
	if w > 0.25 and not q.dug then
		q.dug = true
		tools.puff((q.at * CF(0, 0.3, -3)).Position, 1.4)
		tools.hear(q.at.Position, "snow_hit", 0.95, 0.5)
	end
	return at * CF(0, 1.6 * hop * (1 - w) + 1.5 * sin(pi * min(1, w * 2)) - 13 * ease((w - 0.25) / 0.75), 0), "away", 0.15, gone
end

---------------------------------------------------------------------------
-- Трюк
---------------------------------------------------------------------------
-- Сжал завиток до отказа, выстрелил и встал на нём во весь рост. Держит равновесие на хвосте, боксирует копытами, дважды подпрыгивает на пружине и бьёт копытами в снег.
local LONG, SHOT, HOP1, HOP2, FALL, SLAM = 4.7, 0.36, 1.35, 1.9, 2.5, 3.0
Horse.trick = { long = LONG, sound = 0.3, event = "big" }
local function jumpy(t: number, at: number, long: number): number -- подскок: парабола
	local u = (t - at) / long
	return if u > 0 and u < 1 then 4 * u * (1 - u) * ease(u / 0.22) * ease((1 - u) / 0.15) else 0
end
function P.trick(o: any, _: number, i: Kit.Info)
	rest(o, i)
	local t = (i.own.trick or 0) * LONG
	local squat = hill(t, 0, 0.24, 0.3, SHOT + 0.06)
	local tall = ease((t - SHOT) / 0.6) * (1 - ease((t - FALL) / (SLAM - FALL)))
	local over = exp(-6 * max(0, t - SHOT - 0.4)) * sin(15 * max(0, t - SHOT - 0.4)) * tall -- качнулся за точку равновесия и вернулся
	local up = jumpy(t, SHOT + 0.14, 0.34) * 0.5 + jumpy(t, HOP1, 0.36) * 0.9 + jumpy(t, HOP2, 0.44) * 1.6
	local press = hill(t, HOP1 - 0.2, HOP1 - 0.06, HOP1 - 0.05, HOP1 + 0.06) + hill(t, HOP1 + 0.36, HOP2 - 0.1, HOP2 - 0.08, HOP2 + 0.06) + 0.9 * hill(t, HOP2 + 0.43, HOP2 + 0.52, HOP2 + 0.54, FALL + 0.05)
	local sway = sin((t - SHOT) * 4.2) * tall * (1 - 0.5 * press)
	local slam = hill(t, FALL, SLAM, SLAM + 0.1, SLAM + 0.5)
	local u = max(0, t - SLAM)
	local ring = exp(-4.5 * u) * sin(14 * u) * (if u > 0 then 1 else 0)
	o.y += -0.6 * squat - 0.35 * slam - 0.45 * ring
	o.tall, o.up = tall, up
	o.pitch += -0.16 * squat + 1.0 * tall + 0.22 * over + 0.06 * sway + 0.12 * hill(t, FALL - 0.16, FALL, FALL + 0.02, FALL + 0.16) - 0.2 * slam + 0.1 * ring
	o.z = -0.5 * slam
	o.roll += 0.09 * sin((t - SHOT) * 3.1) * tall
	o.neck += 0.15 * squat - 0.3 * tall - 0.1 * over + 0.16 * press - 0.14 * slam - 0.16 * ring
	o.n2 -= 0.15 * tall
	o.nose += 0.1 * squat - 0.2 * tall + 0.2 * slam
	o.jaw += 0.3 * hill(t, SHOT, SHOT + 0.12, 1.1, 1.3) + 0.2 * hill(t, SLAM, SLAM + 0.1, SLAM + 0.3, SLAM + 0.6)
	o.look = o.look * (1 - tall) + 0.25 * tall * sin((t - SHOT) * 2.6)
	o.ear = 0.35 * squat + 0.3 * slam
	local off = hill(t, SHOT + 0.04, SHOT + 0.1, SHOT + 0.32, SHOT + 0.4) + hill(t, HOP1, HOP1 + 0.04, HOP1 + 0.32, HOP1 + 0.36) + hill(t, HOP2, HOP2 + 0.04, HOP2 + 0.4, HOP2 + 0.44)
	o.hold = 1 - hill(t, SHOT, SHOT + 0.08, SLAM - 0.1, SLAM + 0.1)
	o.t1 = 0.6 * tall - 0.25 * press * tall
	o.t2 += -0.1 * squat + tall * (0.2 - 0.2 * press)
	o.t3 += -0.16 * squat + tall * (0.75 - 0.4 * press + 0.2 * off)
	o.t4 += -0.16 * squat + tall * (0.7 - 0.35 * press + 0.2 * off)
	o.t5 += (-3.05 + 0.35 * press - 0.35 * off) * min(1, 1.35 * tall) + 0.2 * sway
	o.ty = 0.12 * sway
	local box = tall * hill(t, SHOT + 0.2, SHOT + 0.45, FALL - 0.2, FALL)
	local q = t * 13
	local down = ease((t - FALL - 0.04) / (SLAM - FALL - 0.04)) * (1 - ease((t - SLAM - 0.35) / 0.4))
	local function paw(side: number): Vector3
		local w = sin(q + (if side < 0 then 0 else pi))
		local p = V3(0, -1.5, -1.5):Lerp(V3(0, -0.6 + 0.55 * w, -2.1 - 0.35 * cos(q + (if side < 0 then 0 else pi))), box)
		p = p:Lerp(V3(0, -0.5, -1.1), squat):Lerp(V3(0, 0.5, -2.4), hill(t, SHOT, SHOT + 0.15, SHOT + 0.25, SHOT + 0.5))
		return p:Lerp(V3(0, -2.65, -1.5), down)
	end
	local calm = 1 - ease((t - SLAM - 0.3) / 0.5)
	o.hL, o.hR = o.hL:Lerp(paw(-1), calm), o.hR:Lerp(paw(1), calm)
	o.hc = -0.35 + 0.5 * box * calm
	local beat = hill(t, HOP1 - 0.03, HOP1 + 0.08, HOP1 + 0.12, HOP1 + 0.3) + hill(t, HOP2 - 0.03, HOP2 + 0.08, HOP2 + 0.14, HOP2 + 0.36)
	o.wu += 0.5 * squat - 0.3 * hill(t, SHOT, SHOT + 0.1, SHOT + 0.14, SHOT + 0.34) + tall * 0.18 + 0.3 * press - 0.5 * beat + 0.3 * hill(t, FALL, FALL + 0.2, SLAM - 0.04, SLAM + 0.1) - 0.25 * hill(t, SLAM - 0.03, SLAM + 0.08, SLAM + 0.2, SLAM + 0.6)
	o.wb += 0.3 * squat - 1.05 * tall -- распахнуты, как на гербе
	o.wf = 0.15 * tall
	o.swell += 0.12 * tall
	local shake = hill(t, 3.45, 3.6, 4.05, 4.3)
	o.tilt += 0.28 * shake * sin(t * 22)
	o.mn = -0.85 + 0.1 * tall
end
function Horse.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local b, t, hits = one.body, u * LONG, one.hits
	local base: CFrame = one.at
	if t < 0.2 then
		hits.shot, hits.hop1, hits.hop2, hits.slam = false, false, false, false
	end
	local root = Kit.bone(b, "Body") * (b.homes.Tail - b.homes.Body)
	local function spray(power: number, n: number)
		for k = 1, 6 do
			Fx.burst(base * CF(0, 0.2, root.Z + 1.6) * A(0, k * pi / 3, 0) * A(0.7, 0, 0) * CF(0, 0, -0.8), n, if power > 0.7 then SPRAY else CLOD)
		end
		tools.hear(base.Position, "boing", 1.25 - 0.3 * power, 0.3 + 0.2 * power)
		tools.hear(base.Position, "snow_kick", 0.9, 0.3)
	end
	if t > SHOT and not hits.shot then
		hits.shot = true
		spray(1, 5)
		tools.hear(base.Position, "whoosh", 1.1, 0.4)
	elseif t > HOP1 and not hits.hop1 then
		hits.hop1 = true
		spray(0.5, 3)
	elseif t > HOP2 and not hits.hop2 then
		hits.hop2 = true
		spray(0.8, 4)
	elseif t > SLAM and not hits.slam then
		hits.slam = true
		Kit.hit(b, 6 * b.s)
		for k = 0, 9 do -- снег расходится кольцом от копыт
			Fx.burst(base * CF(0, 0.2, -3.4 * b.s) * A(0, k * pi / 5, 0) * A(0.45, 0, 0) * CF(0, 0, -1), 6, SPRAY)
		end
		tools.puff((base * CF(0, 0.3, -3.6 * b.s)).Position, 1.3)
		tools.hear(base.Position, "snow_hit", 0.8, 0.8)
		tools.hear(base.Position, "land", 0.75, 0.6)
	end
	-- Седок: вжался, откинулся на рывке и вцепился; освоился, машет свободной рукой, как на родео; клюнул на ударе; кулак вверх.
	local brace = hill(t, 0.05, 0.25, SHOT, SHOT + 0.12)
	local yank = hill(t, SHOT, SHOT + 0.12, SHOT + 0.2, SHOT + 0.6)
	local cling = hill(t, SHOT + 0.1, SHOT + 0.35, FALL, SLAM)
	local rodeo = hill(t, 1.0, 1.3, 2.3, 2.6)
	local bump = hill(t, HOP1 + 0.3, HOP1 + 0.38, HOP1 + 0.4, HOP1 + 0.55) + hill(t, HOP2 + 0.38, HOP2 + 0.46, HOP2 + 0.48, HOP2 + 0.65)
	local nod = hill(t, SLAM - 0.02, SLAM + 0.08, SLAM + 0.12, SLAM + 0.5)
	local joy = hill(t, 3.4, 3.65, 4.25, 4.6)
	local pump = abs(sin((t - 3.4) * 9))
	s.lean += V3(-0.05 * cling, 0, 0)
	s.back += V3(0.3 * brace - 0.1 * yank + 0.02 * cling + 0.15 * bump + 0.35 * nod - 0.12 * joy, 0.12 * rodeo * sin(t * 6), 0.1 * rodeo * sin(t * 5))
	s.look += V3(0.35 * rodeo * sin(t * 2.4), 0.12 * yank + 0.1 * cling + 0.2 * brace - 0.3 * nod + 0.2 * joy, 0)
	s.hip += V3(0, 0.08 * joy * pump, 0)
	hands.rh = { free = max(rodeo, joy) }
	s.rh = s.rh:Lerp(V3(1.15 + 0.15 * sin(t * 9), 1.15, 0.35 + 0.3 * cos(t * 9)), rodeo):Lerp(V3(0.55, 1.45 + 0.35 * pump, -0.1), joy)
end
return Horse
