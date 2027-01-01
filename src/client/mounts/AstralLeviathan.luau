--!strict
-- Космический левиафан. Характер: древний кит, важный и медленный, носит над спиной собственную планету, и седок едет на ней верхом, как на мяче. Главный миг: планета с седоком срывается и облетает кита по орбите, за ней остаётся кольцо звёзд, и на секунду кит сам становится планетой с кольцом.
-- Как плывёт на самом деле: кит гребёт хвостом вверх и вниз, волна растёт от поясницы к лопастям, лопасти опаздывают и гнутся. Толкают оба маха, вверх сильнее. Тело качает против хвоста, крылья помогают редким взмахом ската: корень ведёт, кончик догоняет.
-- Планета ни к чему не приделана: её держит притяжение. Она опаздывает за спиной, проносится чуть дальше и возвращается; качка кита до седока почти не доходит.
-- Числа в мерках модели; у посадки, схода и трюка в studs земли.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Sea = require(script.Parent.Sea)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp
local wave, hill, keys, ease, near = Kit.wave, Kit.hill, Kit.keys, Kit.ease, Kit.near
local flip = Sea.flip
local ZERO = Vector3.zero
local LONG = 4.95 -- трюк, секунды

local SPRAY: Make.Burst = { color = Color3.fromHex("8FC9EA"), color2 = Color3.fromHex("D3ECF9"), size = 1.3, life = 0.55, speed = 15, smoke = true, glow = 0, spread = 24, drag = 1.5, gravity = 28 }
local STAR: Make.Burst = { color = Color3.fromHex("9FE8FF"), color2 = Color3.fromHex("C79BFF"), size = 0.7, life = 0.6, speed = 8, glow = 1, spread = 80, gravity = 10 }
local SPOUT: Make.Burst = { color = Color3.fromHex("9FE8FF"), color2 = Color3.fromHex("FFFFFF"), size = 0.9, life = 0.9, speed = 26, glow = 1, spread = 16, gravity = 42, drag = 1 }
local RAIN: Make.Burst = { color = Color3.fromHex("C79BFF"), color2 = Color3.fromHex("FFFFFF"), size = 0.8, life = 0.9, speed = 14, glow = 1, spread = 180, gravity = 30, drag = 1 }

local FACE = -1.16 -- планета повёрнута осколком вперёд: за него седок держится
local TOP, BACK = 2.74, 0.5 -- макушка планеты, где сидят: выше и позади центра
local LIFT = V3(0, 1.5, 0.8) -- висит над кораллами спины
local LOW = -3.5 -- живот в ладони от снега
local Whale: any = {
	height = 11, run = 36, soak = 0.5, nose = 8.5, zoom = 23, bounce = 9, bow = 0.5, stoop = 0.02, turn = 1.0, room = 13, spring = 1.15, loft = 0.14, settle = 0.24, off = 10, print = 0, fidget = true, bye = true, close = 0.88, touch = 0.5,
	seat = V3(0, 18.4 + LOW, 3.3), on = "Planet", grip = { V3(0.9, 17, 0) }, wide = 3.2, hang = V3(1.5, -1.7, -0.5), legs = {},
	gaits = { -- шаг это один мах хвоста вверх и вниз
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.45 + 0.035 * v end, duty = 0.5, high = {}, curl = {}, hit = 0, off = {} } },
		{ name = "gallop", gait = { from = 14, rate = function(v) return 0.78 + 0.014 * v end, duty = 0.5, high = {}, curl = {}, hit = 0, off = {} } },
	},
	soft = {
		Tail = { 2.8, 0.6, 0.02 }, Tail2 = { 2.6, 0.52, 0.03 }, Tail3 = { 2.5, 0.48, 0.04 }, FlukeL = { 3.1, 0.42, 0.05 }, FlukeR = { 3, 0.42, 0.05 },
		FinAL1 = { 2.9, 0.6, 0.02 }, FinAR1 = { 2.9, 0.6, 0.02 }, FinAL2 = { 2.6, 0.45, 0.04 }, FinAR2 = { 2.5, 0.45, 0.04 },
		FinBL1 = { 3.2, 0.55, 0.03 }, FinBR1 = { 3.1, 0.55, 0.03 }, FinBL2 = { 3, 0.45, 0.05 }, FinBR2 = { 2.9, 0.45, 0.05 }, FinCL1 = { 3.2, 0.5, 0.05 }, FinCR1 = { 3.1, 0.5, 0.05 },
	},
	poses = {},
}
local P = Whale.poses

---------------------------------------------------------------------------
-- Планета: груз на пружине притяжения
---------------------------------------------------------------------------
-- own.way = { at, w }: куда её несёт поза, в осях земли под зверем; own.yaw: поворот на орбите; own.squash: прижало.
type Orb = { t: number, p: Vector3, v: Vector3, q: CFrame, goal: Vector3 }
local N0, N1 = V3(0.235, 0.932, -0.276).Unit, V3(0, 0.96, -0.24).Unit -- как кольцо наклонено в модели и как надо под ногами
local function arc(a: Vector3, c: Vector3): CFrame
	local x = a:Cross(c)
	local m = x.Magnitude
	return if m < 1e-5 then CFrame.identity else CFrame.fromAxisAngle(x / m, math.atan2(m, a:Dot(c)))
end
local function orb(b: any): Orb
	local s, own = b.s, b.own
	local home: Vector3 = b.body * (b.homes.Planet + LIFT * s)
	local way = own.way
	local w = if way then way.w else 0
	local goal = if w > 0 then home:Lerp(way.at, w) else home
	local rx, _, rz = b.body:ToEulerAnglesYXZ()
	local e: any = b.orb_
	if not e then
		e = { t = b.t, p = goal, v = ZERO, goal = goal, q = CFrame.identity, tip = ZERO, tipV = ZERO }
		b.orb_ = e
	end
	if e.t ~= b.t then
		local dt = clamp(b.t - e.t, 0, 0.1)
		e.t = b.t
		local n = max(1, math.ceil(dt / 0.008))
		local h = dt / n
		local f = (2.1 + (if own.tight then 5 else 0) + 7 * w) * 2 * pi
		local z = 0.5 + 0.35 * w
		local push = V3(0, 0, if w > 0 then 0 else clamp(b.info.accel, -40, 40) * 0.35) -- рванул: планета отстала
		local gv = if dt > 0 then (goal - e.goal) / dt else ZERO
		for m = 1, n do
			local g = e.goal:Lerp(goal, m / n)
			e.v += ((g - e.p) * f * f + push * (1 - w) - (e.v - gv) * 2 * z * f) * h
			e.p += e.v * h
			local tip = V3(0.35 * rx + 0.03 * (e.p.Z - g.Z), 0, 0.6 * rz - 0.05 * (e.p.X - g.X)) * (1 - w) + (own.tilt or ZERO)
			e.tipV += ((tip - e.tip) * 260 - e.tipV * 22) * h
			e.tip += e.tipV * h
		end
		e.goal = goal
	end
	e.q = CF(e.p) * A(0, own.yaw or 0, 0) * A(e.tip.X, 0, e.tip.Z)
	return e
end
function Whale.chair(b: any): CFrame
	return orb(b).q * CF(0, TOP * b.s, BACK * b.s)
end
function Whale.tall(one: any): number
	return Whale.seat.Y * one.body.s
end
function Whale.plant(b: any, full: CFrame?)
	local nodes, homes, index, s = b.rig.nodes, b.homes, b.index, b.s
	local e = orb(b)
	local seat = Kit.bone(b, "Body") * CF(homes.Planet - homes.Body)
	nodes[index.Planet].rot = seat:Inverse() * (e.q * A(0, FACE, 0))
	local nd = A(0, -FACE, 0) * (N1 + V3(0.34 * (b.own.edge or 0), 0, 0.24 * min(1, abs(b.own.edge or 0)))).Unit -- edge: край кольца опущен к ногам игрока, через него он переступает
	local hop = b.own.ring or 0
	nodes[index.Ring].rot = CF(0, (-0.75 + hop) * s, 0) * arc(N0, nd) * CFrame.fromAxisAngle(N0, b.t * 0.7)
	if full and b.state ~= "trick" then
		Sea.lie(b, Whale.LIE, 12)
	end
end
Whale.LIE = { { "FinBL2" }, { "FinBR2" }, { "FinCL1" }, { "FinCR1" }, { "Tail", "Tail2", 1 }, { "Tail2", "Tail3", 0.6 } }

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
local function fin(o: any, name: string, up: number, back: number, twist: number?) -- обе стороны зеркально
	o["Fin" .. string.sub(name, 1, 1) .. "L" .. string.sub(name, 2)] = V3(twist or 0, back, -up)
	o["Fin" .. string.sub(name, 1, 1) .. "R" .. string.sub(name, 2)] = V3(twist or 0, -back, up)
end
local function fluke(o: any, x: number, up: number)
	o.FlukeL, o.FlukeR = V3(x, 0, -up), V3(x, 0, up)
end
local function rest(o: any, i: Kit.Info)
	local t = i.t
	local air = sin(t * 1.15)
	o.y, o.pitch, o.roll = LOW + 0.16 * air, 0.02 * sin(t * 1.15 - 0.8), 0.018 * sin(t * 0.7)
	o.look, o.nose, o.tilt = 0.16 * sin(t * 0.43), 0.03 * sin(t * 0.8), 0.04 * sin(t * 0.6)
	o.jaw, o.swell = 0.05 + 0.03 * sin(t * 1.15 - 0.5), 0.1 * air
	o.Tail, o.Tail2, o.Tail3 = V3(0.06 * sin(t * 1.15 - 0.6), 0.05 * sin(t * 0.5), 0), V3(0.1 + 0.08 * sin(t * 1.15 - 1.2), 0.06 * sin(t * 0.5 - 0.5), 0), V3(0.16 + 0.1 * sin(t * 1.15 - 1.8), 0.07 * sin(t * 0.5 - 1), 0)
	fluke(o, 0.1 * sin(t * 1.15 - 2.5), 0.06 * sin(t * 1.15 - 2.6))
	fin(o, "A1", -0.22 + 0.1 * sin(t * 1.15 - 0.3), 0.12 + 0.03 * sin(t * 0.9))
	fin(o, "A2", -0.1 + 0.13 * sin(t * 1.15 - 1.1), 0.08)
	fin(o, "B1", 0.42 + 0.06 * sin(t * 1.15 - 0.9), 0.25 + 0.05 * sin(t * 1.3))
	fin(o, "B2", 0.2 + 0.08 * sin(t * 1.15 - 1.6), 0.1)
	fin(o, "C1", 0.06 * sin(t * 1.15 - 1.4), 0.05 * sin(t * 1.1))
end
function P.idle(o: any, _: number, i: Kit.Info)
	rest(o, i)
end
local SURGE = { { -0.3, 0.55 }, { 0, 0.5 }, { 0.2, -0.75 }, { 0.36, -0.2 }, { 0.5, 0.1 }, { 0.68, -0.45 }, { 0.84, 0.05 }, { 1, 0.5 }, { 1.2, -0.75 } } -- минус вперёд; большой толчок на махе вверх, малый на махе вниз
-- p: 0 хвост внизу, 0,5 хвост вверху.
local function swim(o: any, p: number, on: number, fast: number)
	o.y = LOW + 0.9 * fast - (0.16 + 0.34 * fast) * on * wave(p, 0.52) -- тело против хвоста
	o.z = (0.25 + 0.45 * fast) * on * keys(SURGE, p)
	o.pitch = -0.02 - 0.03 * fast + (0.035 + 0.055 * fast) * on * wave(p, 0.3)
	o.chest = (0.02 + 0.03 * fast) * on * wave(p, 0.12)
	o.nose = 0.05 * fast - 0.04 * on * wave(p, 0.22)
	o.jaw, o.swell = 0.05 + 0.05 * fast * (1 + wave(p, 0.5)), 0
	local k = on * (0.72 + 0.28 * fast)
	o.Tail = V3(0.06 + 0.18 * k * wave(p, 0.02), 0, 0)
	o.Tail2 = V3(0.22 + 0.26 * k * wave(p, 0.11), 0, 0)
	o.Tail3 = V3(0.4 + 0.32 * k * wave(p, 0.21), 0, 0)
	-- Лопасти гнёт вода: отстают от маха.
	fluke(o, 0.1 + 0.42 * k * wave(p, 0.33), 0.12 * k * wave(p, 0.36))
	-- Взмах крыльев: вниз, пока хвост идёт вверх; на подъёме сложены и ребром.
	local flap = wave(p, 0.02)
	fin(o, "A1", -0.24 - 0.02 * fast + (0.16 + 0.2 * fast) * on * flap, 0.1 + 0.16 * fast - 0.1 * on * wave(p, 0.25), -0.12 * on * wave(p, 0.25))
	fin(o, "A2", -0.12 + (0.2 + 0.26 * fast) * on * wave(p, 0.15), 0.1 + 0.18 * fast - 0.08 * on * wave(p, 0.36), -0.16 * on * wave(p, 0.38))
	fin(o, "B1", 0.42 + 0.06 * fast + (0.08 + 0.1 * fast) * on * wave(p, 0.16), 0.3 + 0.3 * fast)
	fin(o, "B2", 0.2 + (0.12 + 0.12 * fast) * on * wave(p, 0.3), 0.15 + 0.15 * fast)
	fin(o, "C1", 0.14 * k * wave(p, 0.2), 0.2 * fast)
end
function P.walk(o: any, p: number, i: Kit.Info)
	swim(o, p, 0.85, 0)
	o.look, o.tilt = 0.12 * sin(i.t * 0.8), 0.04 * sin(i.t * 1.1)
end
function P.gallop(o: any, p: number, i: Kit.Info)
	swim(o, p, 1, 0.55 + 0.45 * clamp((i.speed - 16) / 16, 0, 1))
end
-- Прыжок кита: хвост ударил вниз, дуга, крылья раскрыты, нос первым идёт вниз.
function P.air(o: any, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	local clap, glide = 1 - ease((u - 0.1) / 0.3), ease((u - 0.25) / 0.3)
	o.y = LOW + 0.5
	o.pitch = keys({ { 0, 0.2 }, { 0.3, 0.17 }, { 0.65, -0.07 }, { 1, -0.15 } }, u)
	o.nose = 0.05 * glide
	o.jaw = 0.08 + 0.18 * glide
	o.Tail, o.Tail2, o.Tail3 = V3(0.28 * clap - 0.08 * glide, 0, 0), V3(0.4 * clap + 0.02, 0, 0), V3(0.5 * clap + 0.1, 0, 0)
	fluke(o, 0.3 * clap - 0.1 * glide, 0.1 * glide)
	local flap = 0.06 * sin(i.t * 9) * glide
	fin(o, "A1", -0.6 * clap * ease(u / 0.14) + 0.1 * glide + flap, 0.3 * clap)
	fin(o, "A2", -0.45 * clap * ease((u - 0.06) / 0.16) + 0.1 * glide + 1.5 * flap, 0.2 * clap)
	fin(o, "B1", 0.35 + 0.25 * glide, 0.5 * clap + 0.1)
	fin(o, "B2", 0.2 + 0.2 * glide, 0.2)
	fin(o, "C1", 0.2 * glide, 0.2 * clap)
end
function P.land(o: any, _: number, i: Kit.Info)
	rest(o, i)
	o.y, o.pitch = LOW - 0.35, -0.04
	fin(o, "A1", 0.1, 0.05)
	fin(o, "A2", 0.15, 0.05)
	fin(o, "B1", 0.62, 0.3)
	fin(o, "B2", 0.35, 0.1)
end
P.lie = P.land
local KEYS = { "y", "x", "z", "pitch", "roll", "yaw", "look", "nose", "tilt", "jaw", "swell", "chest", "Tail", "Tail2", "Tail3", "FlukeL", "FlukeR", "FinAL1", "FinAR1", "FinAL2", "FinAR2", "FinBL1", "FinBR1", "FinBL2", "FinBR2", "FinCL1", "FinCR1" }
function P.offer(o: any, _: number, i: Kit.Info)
	rest(o, i)
	Sea.offer(o, i.own, KEYS)
end
P.away = P.offer

---------------------------------------------------------------------------
-- Седок: верхом на планете, руки на осколке впереди, ноги по бокам шара
---------------------------------------------------------------------------
function Whale.rest(b: any, side: number): Vector3
	return orb(b).q * (V3(0.62 * side, 2.55, -1.15) * b.s)
end
local function spun(s: any, k: number, about: CFrame, yaw: number) -- вся поза поворачивается вокруг оси планеты
	if abs(yaw) < 1e-3 then
		return
	end
	local rel = about * A(0, yaw, 0) * about:Inverse()
	local l, r = rel * (V3(-s.lf.X, s.lf.Y, s.lf.Z) * k) / k, rel * (s.rf * k) / k
	s.hip = rel * (s.hip * k) / k
	s.lf, s.rf = V3(-l.X, l.Y, l.Z), r
	s.lean += V3(0, yaw, 0)
	s.look += V3(yaw, 0, 0)
	s.lt += V3(yaw, 0, 0)
	s.rt -= V3(yaw, 0, 0)
end
local function ride(one: any): any
	local b, k = one.body, one.doll.k
	local yaw: number = b.own.yaw or 0
	b.own.yaw = 0
	local s: any = Saddle.sit(one)
	local q = orb(b).q
	b.own.yaw = yaw
	-- Ноги обнимают шар: бёдра лежат на нём, голени по бокам снаружи.
	local reach = min(1, 0.55 + 0.45 * k)
	local hang = b.own.swing or 0
	for _, side in { -1, 1 } do
		local f = q * (V3((2.9 - 0.8 * (1 - reach)) * side, 0.3 + (1 - reach) * 1.2, -reach + 0.3 * hang)) / k
		if side < 0 then
			s.lf = V3(-f.X, f.Y, f.Z)
		else
			s.rf = f
		end
	end
	s.lt, s.rt = V3(0.45, 0.12, 0), V3(0.45, 0.12, 0)
	spun(s, k, CF(q.Position), yaw)
	return s
end
function Whale.sit(one: any, _: any, _: number): Stance.Spec
	local own = one.body.own
	own.duck = nil
	own.way, own.yaw, own.tilt, own.ring, own.edge = nil, nil, nil, 0, 0
	return ride(one)
end

---------------------------------------------------------------------------
-- Приход и посадка: планета спускается к игроку, он запрыгивает, и она уносит его на место
---------------------------------------------------------------------------
local X, Z, COME = -8.6, 2.4, -0.2
local REST = 1.52 -- центр планеты, когда она лежит на снегу
function Whale.berth(one: any): CFrame
	return (CF(-X * one.side, 0, Z) * A(0, -one.side * COME, 0)):Inverse()
end
local RING = { { -7, 2.2 }, { -4, 4.4 }, { -1.5, 5.6 }, { 1, 5 }, { 3.5, 4 }, { 6, 2.6 } }
local RISE = 1.45
local function put(side: number, w: number, t: number): any -- повернул морду к игроку, ближнее крыло поднял, плавники прижал
	local x = if side < 0 then "L" else "R"
	local o: any = { y = LOW - 0.5 * w, pitch = 0, roll = side * 0.07 * w, look = -side * 0.8 * w, tilt = side * 0.1 * w, nose = -0.04 * w, jaw = 0.05 + 0.06 * w }
	local m = -side
	-- Ждёт живым: бока ходят, поднятое крыло покачивается, хвост водит по снегу.
	local breath, late, lift = sin(t * 2.4), sin(t * 2.4 - 1), sin(t * 3.6) -- крыло веет, как у ската: корень ведёт, кончик догоняет
	o.y += 0.14 * breath * w
	o.pitch += 0.018 * late * w
	o.jaw += 0.07 * max(0, late) * w
	o.nose += 0.04 * late * w
	o.swell = 0.16 * breath * w
	o.Tail, o.Tail2, o.Tail3 = V3(0.05 * breath, 0.1 * sin(t * 1.9), 0), V3(0.1 + 0.07 * late, 0.14 * sin(t * 1.9 - 0.7), 0), V3(0.16 + 0.1 * sin(t * 2.4 - 1.8), 0.18 * sin(t * 1.9 - 1.4), 0)
	o["FinA" .. x .. "1"] = V3(0, -0.3 * m, (-0.58 + 0.14 * lift) * m) * w + V3(0, 0.12 * m, 0.22 * m) * (1 - w)
	o["FinA" .. x .. "2"] = V3(0, 0.1 * m, (-0.4 + 0.3 * sin(t * 3.6 - 1.1)) * m) * w
	o["FinB" .. x .. "1"] = V3(0, (0.25 - 1.3 * w) * m, (-0.42 - 0.1 * w) * m)
	o["FinB" .. x .. "2"] = V3(0, (0.1 - 0.35 * w) * m, -0.2 * m)
	o["FinC" .. x .. "1"] = V3(0, 0.5 * m, -0.25 * m) * w
	return o
end
local function side3(p: Vector3, side: number): Vector3
	return flip(p, side)
end
function Whale.enter(one: any, _: CFrame)
	if one.hits.dig then
		one.gap = RISE
	end
end
local function splash(base: CFrame, power: number, tools: any)
	for n = 0, 7 do
		Fx.burst(base * A(0, n * pi / 4, 0) * CF(0, 0.2, -2.8) * A(-0.8, 0, 0), math.ceil(5 * power), SPRAY)
	end
	tools.hear(base.Position, "splat", 0.75, 0.45 * power)
end
local SPOT = V3(X + 3.1, REST, Z + 0.1) -- планета рядом с игроком
-- Игрок идёт к планете вдоль бока: ближние плавники расступаются перед ним сразу, ещё пока кит подплывает.
function Whale.finish(o: any, b: any, _: number)
	local duck: number = b.own.duck or 0
	if duck > 0 then
		local side: number = b.own.duckside
		local x, clear = if side < 0 then "L" else "R", put(side, 1, b.t)
		for _, n in { "FinA", "FinB", "FinC" } do
			for _, j in { "1", "2" } do
				local name = n .. x .. j
				local to: Vector3? = clear[name]
				if to then
					o[name] = ((o[name] or ZERO) :: Vector3):Lerp(to, duck)
				end
			end
		end
	end
end
function Whale.arrive(one: any, base: CFrame, dt: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local left = one.gap - t
	local _ = dt
	b.own.put = put(one.side, ease(1 - left / 0.5), b.t)
	local come = ease(1 - left / 0.62)
	-- Поднимается со спины, выходит вбок за крыло и опускается к руке.
	local home: Vector3 = b.body * (b.homes.Planet + LIFT * b.s)
	local way = keys({ { 0, V3(0, home.Y, home.Z) }, { 0.35, V3(-2.6, home.Y + 0.6, home.Z + 1) }, { 0.66, V3(-4.7, home.Y * 0.62, Z + 0.3) }, { 0.88, V3(-4.75, 3.3, Z + 0.1) }, { 1, SPOT } }, come)
	b.own.way = { at = side3(way, one.side), w = ease(1 - left / 0.56) }
	b.own.edge = one.side * (4.2 * ease((0.5 - left) / 0.2) - 3.2 * ease((0.16 - left) / 0.16)) -- кольцо опускается ребром, мимо игрока, и только у самого снега ложится к его ногам
	if not one.hits.dig then
		b.own.duck, b.own.duckside = ease(t / 0.2), one.side
		base = Sea.skirt(one, base, RING)
		return base, if left < 0.5 then "offer" else nil, 0.25
	end
	-- Вызвали: приходит с неба, дугой сзади, и выравнивается над самым снегом.
	base = one.goal
	local u = clamp(t / 1.02, 0, 1)
	local q = 1 - (1 - u) ^ 2
	local y, z = 46 * (1 - q) ^ 1.5, 58 * (1 - q)
	local tip = -0.75 * (1 - ease(u * 1.15)) + 0.2 * hill(t, 0.6, 0.85, 0.9, 1.25)
	if t > 0.1 and t < 0.95 and t > (one.hits.star or 0) then
		one.hits.star = t + 0.07
		Fx.burst(base * CF(0, y + 4, z + 6), 4, STAR)
	end
	if t > 0.5 and not one.hits.fall then
		one.hits.fall = true
		tools.hear(base.Position, "whoosh", 0.7, 0.6)
	end
	if t > 0.95 and not one.hits.flop then
		one.hits.flop = true
		Kit.hit(b, 4 * b.s)
		splash(base, 1, tools)
	end
	return base * CF(0, y, z) * A(tip, 0, 0), if t > 0.8 then "offer" else "gallop", if t > 0.8 then 0.3 else 0.05
end

local PUSH, HOP, UP0, SAT = 0.16, 0.5, 0.66, 1.36 -- толкнулся; сел на планету; она оторвалась от снега; встала над спиной
local function lift(b: any, k: number, t: number): (Vector3, number) -- путь планеты, ось левой стороны
	local home: Vector3 = b.body * (b.homes.Planet + LIFT * b.s)
	home = V3(0, home.Y, home.Z)
	local dip = 0.32 * hill(t, HOP - 0.02, HOP + 0.08, HOP + 0.1, UP0 + 0.06)
	local _ = k
	local under = SPOT + V3(-2 * ease((t - 0.2) / 0.26), -dip, 0)
	local at: Vector3 = if t < UP0 then under else keys({
		{ UP0, V3(SPOT.X - 2, REST, SPOT.Z), hold = true }, { 0.84, V3(SPOT.X - 2.1, REST + 2.2, SPOT.Z + 1.1) }, { 1.06, V3(-4.2, home.Y * 0.86, home.Z + 2) }, { 1.24, V3(-1.1, home.Y + 0.9, home.Z + 0.7) }, { SAT, home + V3(0.25, 0.15, 0) }, { 1.5, home, hold = true },
	}, t)
	return at, 1 - ease((t - SAT) / 0.25)
end
Whale.board = { long = 1.76, root = 0.5, free = 1.4, sat = SAT, weight = 3, pose = function(one: any, t: number): (string?, number)
	local side, b = one.side, one.body
	local done = ease((t - 1.1) / 0.45)
	local w = put(side, 1 - done, b.t)
	-- Ближнее крыло бьёт вниз и отправляет планету вверх.
	local wing = "FinA" .. (if side < 0 then "L" else "R")
	local pump, m = hill(t, UP0 - 0.06, 0.94, 1.0, 1.55), -side
	w[wing .. "1"] += V3(0, 0, 0.95 * m) * pump
	w[wing .. "2"] += V3(0, 0, 0.6 * m) * hill(t, UP0, 1.0, 1.06, 1.6)
	w.y += 0.35 * hill(t, UP0, 0.92, 1.0, SAT)
	local sink = hill(t, SAT - 0.05, SAT + 0.1, SAT + 0.13, SAT + 0.4)
	w.y += -0.5 * sink
	w.look = -side * 0.8 * (1 - ease((t - 0.75) / 0.5))
	w.nose = -0.04 * (1 - done) + 0.08 * hill(t, 0.75, 1, 1.1, 1.4)
	w.pitch = -0.03 * sink
	b.own.put = w
	if t > HOP and not one.hits.ball then
		one.hits.ball = true
		local base: CFrame = b.base
		Sea.hear(base.Position, "boing", 0.9, 0.6)
		Fx.burst(base * CF(side3(V3(SPOT.X - 2, 0.3, SPOT.Z), side)), 8, SPRAY)
	end
	if t > UP0 and t < SAT and t > (one.hits.star or 0) then
		one.hits.star = t + 0.06
		Fx.burst((b.base :: CFrame) * CF(orb(b).p - V3(0, 1.3, 0)), 3, STAR)
	end
	return "offer", 0.1
end }
function Whale.climb(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local own = b.own
	local at, w = lift(b, k, t)
	own.way, own.duck = { at = side3(at, side), w = w }, nil
	own.ring = 1.1 * hill(t, HOP, HOP + 0.18, HOP + 0.2, 0.95) -- кольцо подхватывает ступни
	own.edge = side * (1 - ease((t - HOP + 0.06) / 0.2))
	local sway = hill(t, UP0, 0.9, 1.0, 1.3)
	own.tilt = V3(0.1 * hill(t, UP0 - 0.05, 0.85, 0.95, 1.2), 0, side * 0.22 * sway)
	local r: any = ride(one)
	if side > 0 then
		r = Stance.flip(r)
	end
	local G = V3(X, 0, Z)
	local H: Vector3 = r.hip * k
	local s = Stance.of({})
	local dip, fly = hill(t, 0, PUSH - 0.02, PUSH, PUSH + 0.1), hill(t, PUSH - 0.02, 0.28, 0.34, HOP)
	local u = clamp((t - PUSH) / (HOP - PUSH), 0, 1)
	local hip = (G + V3(0, 0, 0)):Lerp(H, ease(u)) + V3(0, -0.45 * k * dip + (0.95 * k + 0.35 * max(0, H.Y)) * 4 * u * (1 - u) * 0.5, 0)
	s.hip = hip / k
	local turn = COME * (1 - ease(t / HOP))
	s.lean = V3(0.18 * dip + 0.24 * fly, turn, -0.16 * fly)
	s.back = V3(0.3 * dip + 0.12 * fly, 0, 0)
	s.look = V3(-0.25 * hill(t, 0, 0.1, 0.2, 0.4), -0.25 * dip, 0)
	local gl, gr = G + A(0, COME, 0) * V3(-0.5 * k, 0, 0), G + A(0, COME, 0) * V3(0.5 * k, 0, 0)
	local l1, r1 = V3(-r.lf.X, r.lf.Y, r.lf.Z) * k, r.rf * k
	-- Правая перелетает через планету, левая отталкивается последней.
	local rf = gr
	if t > 0.08 then
		local v = clamp((t - 0.08) / (HOP - 0.06), 0, 1)
		local top = own.way.at
		rf = keys({ { 0, gr }, { 0.4, V3(X + 1.0, 2.6 * k + 0.3, Z + 1.7) }, { 0.7, V3((if side > 0 then -top.X else top.X) + 1.1, 3.1 + 0.8 * k, Z + 0.7) }, { 1, r1 } }, v)
	end
	local lf = gl:Lerp(l1, ease((t - PUSH - 0.03) / (HOP - PUSH))) + V3(-0.25, 0.25, 0.3) * sin(pi * clamp((t - PUSH - 0.03) / (HOP - PUSH), 0, 1))
	s.lf, s.rf = V3(-lf.X, max(0, lf.Y), lf.Z) / k, V3(rf.X, max(0, rf.Y), rf.Z) / k
	s.lt, s.rt = V3(turn, 0.5 * fly, 0), V3(-turn, 0.5 * fly, 0)
	s.lh = V3(0.7, -1.1, 0.35):Lerp(V3(1.2, 0.35, -0.3), fly)
	s.rh = V3(0.6, -0.9, -0.8)
	s = Stance.mix(s, r, ease((t - HOP + 0.1) / 0.12))
	-- Едет на ней: на отрыве вжало, на повороте наклонился внутрь, свободная рука держит равновесие.
	local give, up = hill(t, HOP - 0.02, HOP + 0.1, HOP + 0.13, UP0 + 0.12), hill(t, UP0, 0.82, 0.95, 1.25)
	s.back += V3(0.36 * give - 0.14 * up, 0, 0.12 * up)
	s.look += V3(0, -0.2 * give + 0.2 * up, 0)
	local seat = hill(t, SAT - 0.04, SAT + 0.08, SAT + 0.11, 1.74)
	s.back += V3(0.24 * seat, 0, 0)
	s.look += V3(0, -0.15 * seat, 0)
	local free = hill(t, UP0, 0.82, 1.0, 1.22)
	s.lh = s.lh:Lerp(V3(1.25, 0.55 + 0.12 * sin(t * 14), -0.15), free)
	local o: any = { step = t < PUSH + 0.05 }
	local h1, h2 = ease((t - 0.03) / 0.14), ease((t - HOP) / 0.12) * (1 - free)
	local function hold(n: number): Vector3
		return flip(Kit.grip(b, if side < 0 then n else -n), side)
	end
	if h1 > 0 then -- правая ложится на осколок сразу и держит до конца
		o.rh = { at = hold(1), n = V3(0.3, 0.95, 0.1), w = h1 }
	end
	if h2 > 0 then
		o.lh = { at = hold(-1), n = V3(-0.3, 0.95, 0.1), w = h2 }
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход: планета сносит его вбок и вниз, пружинит о снег, он спрыгивает с хода
---------------------------------------------------------------------------
local DIP, OFF, LAND = 0.6, 0.7, 0.9 -- коснулась снега; оттолкнулся; ступил на снег
local GO, TURN = V3(-10.9, 0, 0.7), 0.55
local SET = V3(-7.8, REST, 2.6)
Whale.leave = { long = 1.18, off = 0.3, feet = LAND, pose = function(one: any, t: number): (string?, number)
	local side, b = one.side, one.body
	local w = put(side, ease(t / 0.3), b.t)
	w.y += -0.25 * hill(t, 0, 0.12, 0.14, 0.34) + 0.35 * hill(t, 0.14, 0.34, 0.4, 0.8) -- груз ушёл: всплыл
	w.look = -side * 0.7 * ease(t / 0.35)
	b.own.put, b.own.part = w, side
	if t > DIP and not one.hits.ball then
		one.hits.ball = true
		local base: CFrame = b.base
		Sea.hear(base.Position, "boing", 1, 0.6)
		Fx.burst(base * CF(side3(V3(SET.X, 0.3, SET.Z), side)), 8, SPRAY)
	end
	return "offer", 0.14
end }
function Whale.spot(one: any): CFrame
	return CF(-GO.X * one.side, 0, GO.Z) * A(0, -one.side * TURN, 0)
end
function Whale.slide(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local own = b.own
	local home: Vector3 = b.body * (b.homes.Planet + LIFT * b.s)
	home = V3(0, home.Y, home.Z)
	local at: Vector3 = keys({ { 0, home }, { 0.13, home + V3(0.2, 0.3, 0) }, { 0.34, V3(-4.6, home.Y * 0.84, home.Z + 1.7) }, { DIP, SET, hold = true }, { DIP + 0.1, SET - V3(0, 0.3, 0), hold = true }, { DIP + 0.24, SET + V3(0.5, 0.35, 0.2) }, { 1.2, SET + V3(1.2, 1.1, 0.3), hold = true } }, t)
	own.way = { at = side3(at, side), w = ease(t / 0.12) }
	own.edge = side * ease((t - DIP) / 0.14)
	local sway = hill(t, 0.1, 0.28, 0.36, DIP)
	own.tilt = V3(-0.12 * hill(t, 0.3, 0.45, 0.5, DIP), 0, side * 0.24 * sway)
	local r: any = ride(one)
	if side > 0 then
		r = Stance.flip(r)
	end
	r.back += V3(-0.16 * sway + 0.4 * hill(t, DIP - 0.02, DIP + 0.08, DIP + 0.1, DIP + 0.3), 0, 0.14 * sway)
	r.look += V3(0.3 * hill(t, 0.05, 0.25, 0.5, 0.7), -0.25 * sway, 0)
	if t < OFF then
		one.fly = { h = r.hip * k, l = V3(-r.lf.X, r.lf.Y, r.lf.Z) * k, r = r.rf * k }
	end
	local f = one.fly or { h = r.hip * k, l = V3(-r.lf.X, r.lf.Y, r.lf.Z) * k, r = r.rf * k }
	-- Толчок ногами: таз разгоняется 0,08 с, а не срывается за кадр.
	local push = max(0, t - OFF + 0.05)
	local u = clamp((if push < 0.08 then push * push / 0.16 else push - 0.04) / (LAND - OFF + 0.01), 0, 1)
	local G = V3(GO.X, 0, GO.Z)
	-- Ступни встали впереди таза: он доезжает до них и сразу уходит в просадку, без остановки в воздухе.
	local late = t - LAND
	local dip = sin(pi / 2 * clamp(late / 0.07, 0, 1)) * (1 - ease((late - 0.1) / 0.17))
	local hip = (f.h :: Vector3):Lerp(G, if late < 0 then 0.8 * u else 1 - 0.2 * exp(-late / 0.05)) + V3(0, 4 * u * (1 - u) * 0.75 * k - 0.45 * k * dip, 0)
	local s = Stance.of({})
	s.hip = hip / k
	local turn = TURN * ease((t - OFF + 0.05) / 0.25)
	local fly = hill(t, OFF, OFF + 0.08, LAND - 0.06, LAND)
	s.lean = V3(0.14 * fly + 0.12 * dip, turn, 0.06 * fly)
	s.back = V3(0.1 * fly + 0.26 * dip, 0, 0)
	s.look = V3(0, -0.2 * hill(t, OFF, OFF + 0.1, LAND, 1.1), 0)
	local function leg(x: number, from: Vector3, a: number, c: number): Vector3
		local to = G + A(0, TURN, 0) * V3(0.5 * k * x, 0, if x < 0 then -0.12 else 0.14)
		local v = clamp((t - a) / (c - a), 0, 1)
		local p = from:Lerp(to, ease(v)) + V3(0, (0.55 + 0.25 * k) * sin(pi * v), 0)
		return V3(p.X * x, max(0, p.Y), p.Z) / k
	end
	s.lf, s.rf = leg(-1, f.l, OFF - 0.02, LAND - 0.02), leg(1, f.r, OFF + 0.01, LAND + 0.03)
	local toe = 0.45 * hill(t, OFF, OFF + 0.08, LAND - 0.1, LAND)
	s.lt, s.rt = V3(turn, toe, 0), V3(-turn, toe, 0)
	local calm = ease((t - LAND - 0.02) / 0.22)
	s.lh = V3(1.2, 0.45, -0.3):Lerp(V3(0.9, -0.6, -0.7), dip):Lerp(V3(0.35, -1.9, 0), calm)
	s.rh = V3(1.15, 0.3, -0.2):Lerp(V3(0.9, -0.6, -0.7), dip):Lerp(V3(0.35, -1.9, 0), calm)
	s = Stance.mix(r, s, ease((t - OFF + 0.05) / 0.1))
	local free = hill(t, 0.06, 0.24, 0.4, 0.56)
	s.lh = s.lh:Lerp(V3(1.25, 0.55, -0.15), if t < OFF then free else 0)
	local o: any = { step = t > OFF }
	local h1, h2 = (1 - free) * (1 - ease((t - OFF + 0.02) / 0.06)), 1 - ease((t - OFF - 0.02) / 0.07)
	local function hold(n: number): Vector3
		return flip(Kit.grip(b, if side < 0 then n else -n), side)
	end
	if h1 > 0 then
		o.lh = { at = hold(-1), n = V3(-0.3, 0.95, 0.1), w = h1 }
	end
	if h2 > 0 then
		o.rh = { at = hold(1), n = V3(0.3, 0.95, 0.1), w = h2 }
	end
	return s, o
end
-- Планета возвращается на место, кит кланяется, пускает звёздный фонтан и уплывает в небо.
local SKY = 1.15
function Whale.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b, t = q.body, q.t
	local own = b.own
	local side: number = own.part or -1
	own.bye = t
	q.way = q.way or own.way
	local _ = dt
	if q.way then
		local w = 1 - ease((t - 0.22) / 0.55) -- сперва вверх мимо крыла, потом на место
		local up = ease(t / 0.5)
		own.way = if w > 0 then { at = q.way.at + V3(-side * 1.0 * ease(t / 0.25), 10.5 * up, 1.6 * up), w = q.way.w * w } else nil
	end
	own.tilt = nil
	own.edge = (own.edge or 0) * exp(-dt * 4)
	local nod = hill(t, 0.35, 0.58, 0.64, 0.9)
	local go = ease((t - SKY) / 0.3)
	local o: any = {}
	swim(o, ((t - SKY) * 1.5 + 0.5) % 1, go, go)
	o.y = LOW * (1 - go) + (LOW + 0.9) * go - 0.25 * nod
	-- Ближние крыло и плавник не возвращает, пока игрок отходит: он может уйти сразу и вдоль бока.
	local near1 = put(side, 1, b.t)
	for n, from in { FinA = SKY, FinB = SKY + 0.1 } :: { [string]: number } do -- плавник расправляет уже в воздухе
		local keep = 1 - ease((t - from) / 0.5)
		for _, j in { "1", "2" } do
			local name = n .. (if side < 0 then "L" else "R") .. j
			o[name] = ((o[name] or ZERO) :: Vector3):Lerp(near1[name], keep)
		end
	end
	o.look = -side * 0.7 * (1 - go)
	o.nose = -0.3 * nod + 0.14 * hill(t, 0.85, 1.0, 1.1, 1.3)
	o.pitch = (o.pitch or 0) * go - 0.05 * nod
	if t > 0.95 and not q.spout then
		q.spout = true
		Fx.burst(q.at * CF(Kit.bone(b, "Head") * (V3(0, 4, 0) * b.s)), 16, SPOUT)
		tools.hear(q.at.Position, "whoosh", 1.25, 0.5)
	end
	own.put = o
	-- В небо: разгон, нос вверх, по широкой дуге.
	local u = max(0, t - SKY)
	local climb = 0.95 * ease(u / 0.55)
	if u > 0 then
		q.v += (64 - q.v) * (1 - exp(-dt * 2.6))
		q.high = (q.high or 0) + q.v * sin(climb) * dt
		q.at = q.at * A(0, clamp(near(q.turn), -1, 1) * 0.5 * dt, 0) * CF(0, 0, -q.v * cos(climb) * dt)
		if t > (q.star or 0) then
			q.star = t + 0.07
			Fx.burst(q.at * CF(0, (q.high or 0) + 3, 5), 4, STAR)
		end
		if not q.flew then
			q.flew = true
			splash(q.at * CF(0, 0, 3), 1, tools)
		end
	end
	return q.at * CF(0, q.high or 0, 0) * A(climb, 0, 0), "away", 0.15, u > 1.5
end

---------------------------------------------------------------------------
-- Трюк: орбита
---------------------------------------------------------------------------
Whale.trick = { long = LONG, sound = 0.3, event = "big" }
local T0, T1, BLOW, SLAP, DONE = 0.46, 2.5, 2.92, 3.76, 4.58 -- сорвалась с места; вернулась; кольцо рассыпалось; хвостом об снег; успокоился
local R = V3(10, 7.5, 17) -- орбита: вбок, над рогами, вперёд за морду
local function angle(t: number): number -- сколько прошла, 0..2π
	local u = clamp((t - T0) / (T1 - T0), 0, 1)
	return 2 * pi * (0.55 * u + 0.45 * ease(u))
end
local function course(own: any): number -- улетает в сторону от камеры: 1 влево
	return if (own.view or 1) > 0 then 1 else -1
end
local function over(a: number): number -- назад летит не мимо камеры, а поверху, над рогами
	return ease((a / pi - 1) / 0.45) * (1 - ease((a / pi - 1.5) / 0.5))
end
local function wide(a: number): number
	return 1 - 0.8 * ease((a / pi - 0.7) / 0.6)
end
function P.trick(o: any, _: number, i: Kit.Info)
	rest(o, i)
	local t = (i.own.trick or 0) * LONG
	local a, to = angle(t), course(i.own)
	local wind = hill(t, 0.02, 0.32, 0.38, T0 + 0.12)
	local flick = hill(t, 0.34, T0 + 0.06, T0 + 0.1, T0 + 0.5)
	local fly = ease((t - T0) / 0.2) * (1 - ease((t - T1 + 0.25) / 0.3))
	local catch = hill(t, T1 - 0.06, T1 + 0.1, T1 + 0.14, T1 + 0.45)
	local proud = hill(t, T1 + 0.25, BLOW - 0.04, SLAP - 0.24, SLAP + 0.02)
	local lash, slap = hill(t, BLOW, SLAP - 0.3, SLAP - 0.2, SLAP), hill(t, SLAP - 0.2, SLAP, SLAP + 0.08, DONE)
	o.y = LOW - 0.7 * wind + 0.5 * flick + 0.25 * fly - 0.55 * catch + 1.5 * proud - 0.5 * slap
	o.pitch = 0.1 * wind - 0.1 * flick - 0.05 * catch + 0.24 * proud - 0.07 * slap
	-- Провожает её взглядом и кренится навстречу.
	o.look = to * fly * wide(a) * sin(a) * (if a > pi * 1.5 or a < pi / 2 then 0.6 else 1)
	o.tilt = to * 0.12 * fly * wide(a) * sin(a) + 0.08 * proud * sin(t * 4)
	o.roll = to * -0.14 * fly * sin(a - 0.3)
	o.nose = 0.1 * wind + 0.08 * fly * max(0, -cos(a)) + 0.06 * proud
	o.jaw = 0.06 + 0.16 * fly + 0.32 * proud
	o.swell = 0.3 * hill(t, T1, BLOW - 0.1, BLOW, BLOW + 0.3)
	o.Tail = V3(-0.1 * wind + 0.24 * flick - 0.2 * lash + 0.24 * slap, to * 0.14 * fly * sin(a), 0)
	o.Tail2 = V3(0.1 - 0.3 * wind + 0.4 * flick + 0.05 * sin(t * 3) * proud - 0.34 * lash + 0.3 * slap, to * 0.16 * fly * sin(a - 0.3), 0)
	o.Tail3 = V3(0.16 - 0.4 * wind + 0.5 * flick - 0.42 * lash + 0.3 * slap, to * 0.18 * fly * sin(a - 0.6), 0)
	fluke(o, -0.25 * wind + 0.4 * flick - 0.35 * lash + 0.3 * slap, 0.15 * proud)
	local beat = sin(t * 4.2)
	fin(o, "A1", -0.22 + 0.3 * wind - 0.55 * flick - 0.32 * fly + 0.34 * proud + 0.1 * proud * beat, 0.12 + 0.1 * fly)
	fin(o, "A2", -0.1 + 0.3 * wind - 0.5 * flick - 0.2 * fly + 0.26 * proud + 0.16 * proud * sin(t * 4.2 - 0.7), 0.08)
	fin(o, "B1", 0.42 - 0.1 * fly + 0.1 * proud, 0.25 + 0.3 * fly)
	fin(o, "B2", 0.2 + 0.1 * proud, 0.1 + 0.1 * fly)
	fin(o, "C1", 0.2 * proud, 0.2 * fly)
end
function Whale.stunt(one: any, u: number, s: any, hands: any, _: number, tools: any)
	local b, k, t, hits = one.body, one.doll.k, u * LONG, one.hits
	local own = b.own
	if t < 0.25 then
		hits.slap, hits.zoom, hits.snap, hits.trail, hits.next = false, false, false, nil, T0 + 0.05
	end
	local base: CFrame = one.at
	local home: Vector3 = b.body * (b.homes.Planet + LIFT * b.s)
	local a, to = angle(t), course(own)
	local wind = hill(t, 0.02, 0.32, 0.38, T0 + 0.1)
	local fly = ease((t - T0 + 0.06) / 0.1) * (1 - ease((t - T1) / 0.16))
	-- Орбита наклонена: спереди проходит ниже морды седока не закрывая, сзади выше хвоста. Начинается и кончается над спиной.
	local open = ease((t - T0) / 0.42) * (1 - ease((t - T1 + 0.42) / 0.42))
	local front, size = ((1 - cos(a)) / 2) ^ 1.35, min(1, Sea.small(one))
	local path = V3(-to * R.X * wide(a) * sin(a), -2.6 * front + R.Y * over(a), -R.Z * front) * size
	local hop = 2.4 * size * hill(t, T0 - 0.02, T0 + 0.26, T0 + 0.34, T0 + 0.8) -- взлетает выше рогов
	local at = home + path * open + V3(0, hop - 0.25 * wind, 0)
	own.way = if fly > 0 or wind > 0 then { at = at, w = max(fly, 0.4 * wind) } else nil
	local yaw = near(-max(0, a - pi / 2) * (1 - ease((a - 1.5 * pi) / (pi / 2))) - 2 * pi * ease((a - 1.5 * pi) / (pi / 2)))
	yaw += 0.9 * hill(t, T0, T0 + 0.18, T0 + 0.24, T0 + 0.5)
	own.yaw = to * near(yaw)
	own.tilt = V3(-0.1 * fly, 0, to * 0.34 * open * ease((t - 0.75) / 0.4))
	own.ring = 0
	if t > T0 and not hits.zoom then
		hits.zoom = true
		tools.hear(base.Position, "whoosh", 0.95, 0.6)
	end
	if t > T0 and t < T1 and t > (hits.next or 0) then
		hits.next = t + 0.05
		local p = (base * CF(orb(b).p - V3(0, 1, 0))).Position
		hits.trail = hits.trail or {}
		table.insert(hits.trail, p)
		Fx.burst(CF(p), 2, { color = Color3.fromHex("9FE8FF"), color2 = Color3.fromHex("C79BFF"), size = 1.1, life = max(0.3, BLOW - t), speed = 0.6, glow = 1, spread = 180, gravity = 0 })
	end
	if t > BLOW and not hits.snap then
		hits.snap = true
		tools.hear(base.Position, "near", 0.8, 0.7)
		Fx.burst(base * CF(Kit.bone(b, "Head") * (V3(0, 4, 0) * b.s)), 18, SPOUT)
		for n, p in (hits.trail or {}) :: { Vector3 } do
			if n % 2 == 1 then
				Fx.burst(CF(p), 4, RAIN)
			end
		end
	end
	if t > SLAP and not hits.slap then
		hits.slap = true
		Kit.hit(b, 7 * b.s)
		splash(base * CF(0, 0, 9 * b.s), 1.3, tools)
		tools.hear(base.Position, "slam", 0.85, 0.6)
	end
	local r: any = ride(one)
	for key, v in r do
		s[key] = v
	end
	local proud = hill(t, T1 + 0.25, BLOW - 0.1, SLAP - 0.15, SLAP + 0.15)
	local bump = hill(t, SLAP, SLAP + 0.1, SLAP + 0.14, SLAP + 0.5)
	local out = hill(t, T0, T0 + 0.25, T1 - 0.45, T1 - 0.2)
	s.back += V3(0.3 * wind + 0.14 * out + 0.3 * hill(t, T1 - 0.08, T1 + 0.08, T1 + 0.12, T1 + 0.42) - 0.16 * proud, 0, 0.16 * out)
	s.back += V3(0.3 * bump, 0, 0)
	s.look += V3(0.25 * out, -0.12 * wind + 0.12 * out + 0.2 * proud, 0)
	local pump = abs(sin((t - BLOW) * 7))
	hands.lh = { free = max(if to > 0 then out else 0, proud) }
	hands.rh = { free = max(if to > 0 then 0 else out, proud) }
	local wave = V3(1.3, 0.5 + 0.1 * sin(t * 11), -0.1) -- машет рукой, что снаружи круга
	if to > 0 then
		s.lh = s.lh:Lerp(wave, out)
	else
		s.rh = s.rh:Lerp(wave, out)
	end
	s.lh = s.lh:Lerp(V3(0.6, 1.4 + 0.3 * pump, -0.1), proud)
	s.rh = s.rh:Lerp(V3(0.6, 1.4 + 0.3 * pump, -0.1), proud)
	local _ = k
end
function Whale.thud(one: any, power: number, tools: any)
	splash(one.at, min(1, 0.45 * power), tools)
end

return Whale :: Kit.Look
