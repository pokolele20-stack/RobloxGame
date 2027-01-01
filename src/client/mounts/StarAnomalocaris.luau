--!strict
-- Звёздная креветка, аномалокарис. Характер: лихой байкер, сама себе мотоцикл: седок держится за её глаза на стеблях, как за высокий руль. Главный миг: мёртвая петля, за хвостом остаётся кольцо звёзд, щелчок клешнёй, и кольцо осыпается звездопадом.
-- Как плывёт на самом деле: тело почти жёсткое, гребут лопасти по бокам. Волна бежит от хвоста к голове: каждая идёт вниз и назад (толчок), поворачивается ребром и возвращается вверх и вперёд чуть позже задней соседки.
-- На рыси волна длинная и тяга ровная; на бегу лопасти бьют почти разом, и тело рвётся вперёд ровно пока они идут вниз. Хвостовой веер рулит, хватальца впереди сложены.
-- Числа в мерках модели; у посадки, схода и трюка в studs земли.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Sea = require(script.Parent.Sea)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp, math.sqrt
local wave, hill, keys, ease, near = Kit.wave, Kit.hill, Kit.keys, Kit.ease, Kit.near
local flip = Sea.flip
local ZERO = Vector3.zero
local LONG = 4.5 -- трюк, секунды

local SPRAY: Make.Burst = { color = Color3.fromHex("8FC9EA"), color2 = Color3.fromHex("D3ECF9"), size = 1.1, life = 0.5, speed = 14, smoke = true, glow = 0, spread = 24, drag = 1.5, gravity = 28 }
local STAR: Make.Burst = { color = Color3.fromHex("FFE27A"), color2 = Color3.fromHex("FF9DE2"), size = 0.7, life = 0.55, speed = 9, glow = 1, spread = 70, gravity = 18 }
local RAIN: Make.Burst = { color = Color3.fromHex("FFE27A"), color2 = Color3.fromHex("FFFFFF"), size = 0.8, life = 0.9, speed = 13, glow = 1, spread = 180, gravity = 34, drag = 1 }

local Shrimp: any = {
	height = 9.8, run = 37, soak = 0.5, nose = 7.5, zoom = 21.5, bounce = 11, bow = 0.28, stoop = -0.04, turn = 1.1, room = 12, spring = 1.15, loft = 0.14, settle = 0.24, off = 8, print = 0, fidget = true, bye = true, close = 0.8, touch = 0.5,
	seat = V3(0, 6.5, -1.15), on = "Body", grip = { V3(1.75, 8.5, -2.85) }, wide = 3, hang = V3(2.9, -0.8, -0.3), legs = {},
	pad = { { 0, 6.72, -2, 0 }, { 0, 6.6, -1.5, 0 }, { 0, 6.35, -1, 0 }, { 0.5, 6.7, -2, 0 }, { -0.5, 6.7, -2, 0 }, { 0.5, 6.33, -1.5, 0 }, { -0.5, 6.33, -1.5, 0 } },
	gaits = { -- шаг это одна волна лопастей
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.75 + 0.05 * v end, duty = 0.5, high = {}, curl = {}, hit = 0, off = {} } },
		{ name = "gallop", gait = { from = 14, rate = function(v) return 1.15 + 0.022 * v end, duty = 0.5, high = {}, curl = {}, hit = 0, off = {} } },
	},
	soft = {
		Spine1 = { 3.6, 0.55, 0.02 }, Spine2 = { 3.1, 0.5, 0.03 }, Tail = { 2.7, 0.45, 0.05 }, TailL1 = { 3.4, 0.4, 0.06 }, TailR1 = { 3.4, 0.4, 0.06 },
		ArmL1 = { 3.4, 0.5, 0.05 }, ArmR1 = { 3.3, 0.5, 0.05 }, ArmL2 = { 3.2, 0.42, 0.05 }, ArmR2 = { 3.1, 0.42, 0.05 }, ArmL3 = { 3.6, 0.4, 0.05 }, ArmR3 = { 3.5, 0.4, 0.05 },
		EyeL = { 5, 0.55, 0.01 }, EyeR = { 4.9, 0.55, 0.01 },
	},
	poses = {},
}
local P = Shrimp.poses

---------------------------------------------------------------------------
-- Лопасти: девять пар, A у шеи, I у хвоста
---------------------------------------------------------------------------
-- Угол лопасти это V3(отвести назад, опустить, повернуть вокруг своей длины: 0 лежит плашмя, 1,5 стоит ребром). Поза пишет w.AL .. w.IR; чего нет, то покой.
local ROWS = { "A", "B", "C", "D", "E", "F", "G", "H", "I" }
local REST = { V3(0.49, -0.1, 1.45), V3(0.58, -0.08, 1.4), V3(0.46, -0.02, 1.35), V3(0.25, 0.19, 1.13), V3(0.21, 0.39, 0.82), V3(0.35, 0.32, 0.49), V3(0.39, -0.09, 0.17), V3(0.2, -0.5, -0.12), V3(-0.1, -0.64, -0.43) }
local BEAT = { 0.3, 0.42, 0.55, 0.6, 0.55, 0.5, 0.42, 0.34, 0.28 }
local function frame(v: Vector3, side: number): CFrame -- оси лопасти с таким углом
	local a = V3(side * cos(v.Y) * cos(v.X), -sin(v.Y), cos(v.Y) * sin(v.X))
	local u = (V3(0, 1, 0) - a * a.Y).Unit
	local n = u * cos(v.Z) + u:Cross(a) * -side * sin(v.Z)
	return CFrame.fromMatrix(ZERO, a, n, a:Cross(n))
end
local function blades(b: any): any
	local list = {}
	for n, name in ROWS do
		for _, side in { -1, 1 } do
			local key = name .. (if side < 0 then "L" else "R")
			table.insert(list, { key = "w" .. key, n = n, side = side, i = b.index["Fin" .. key], back = frame(REST[n], side):Inverse(), x = REST[n], v = ZERO, w = (6.4 - 0.15 * n) * pi * 2 })
		end
	end
	b.blades = list
	return list
end
-- Волна. p фаза, lag на сколько задняя соседка раньше, on размах. Вниз и назад идут вместе, ребром поворачивается на обратном ходу.
local function row(o: any, p: number, lag: number, on: number, base: ((number, number) -> Vector3)?)
	for n, name in ROWS do
		for _, side in { -1, 1 } do
			local q = p + lag * (9 - n) * -1 + 0.012 * side
			local k = on * BEAT[n]
			local rest = REST[n]
			local at = if base then rest + base(n, side) else rest
			o["w" .. name .. (if side < 0 then "L" else "R")] = at + V3(0.55 * k * wave(q, 0.3), -k * wave(q, 0.25) + 0.12 * k * wave(q, 0.25, 2), 0.75 * k * wave(q, 0))
		end
	end
end

-- Петля: угол помнится, оборвали трюк, докрутится до целого. Центр круга над спиной.
local R = 4.6
function Shrimp.finish(o: any, b: any, dt: number)
	local own = b.own
	if b.state == "trick" then
		own.spin = near(own.turned or 0)
	else
		own.turned = 0
		own.spin = (own.spin or 0) * exp(-dt * 8)
	end
	local spin: number = own.spin
	own.lift = V3(0, R * (1 - cos(spin)), -R * sin(spin)) * b.s
	o.y, o.z, o.pitch = (o.y or 0) + R * (1 - cos(spin)), (o.z or 0) - R * sin(spin), (o.pitch or 0) + spin
	own.head = V3((o.nose or 0) - 1.2 * (o.pitch - spin), 0.58 * (o.look or 0), (o.tilt or 0) - 0.6 * (o.roll or 0))
	-- Глаза это руль: поворот ведёт их за собой.
	local steer = clamp(b.spin[1] * 0.08, -0.16, 0.16)
	for _, x in { "EyeL", "EyeR" } do
		o[x] = (o[x] or ZERO) + V3(0, steer, 0)
	end
	local list = b.blades or blades(b)
	local bank = clamp(b.spin[2] * 0.1, -0.35, 0.35)
	local steps = max(1, math.ceil(dt / 0.009))
	local h = dt / steps
	for _, q in list do
		local goal: Vector3 = o[q.key] or REST[q.n]
		goal += V3(-0.5 * q.side * bank, -q.side * bank, 0)
		if own.pin ~= q.side and b.state ~= "trick" and q.n <= 2 then -- у ног седока
			goal = V3(max(goal.X, 0.35), clamp(goal.Y, -0.2, 0.7), goal.Z)
		end
		for _ = 1, steps do
			q.v += (q.w * q.w * (goal - q.x) - 1.2 * q.w * q.v) * h
			q.x += q.v * h
		end
		b.rig.nodes[q.i].rot = frame(q.x, q.side) * q.back
	end
	-- Ход: нижние лопасти задевают снег на гребке.
	local p, was = b.phase, b.was0 or 0
	b.was0 = p
	if b.base and dt > 0 and (b.state == "gallop" or b.state == "walk") and (p - 0.5) % 1 < 0.5 and (was - 0.5) % 1 >= 0.5 then
		for _, side in { -1, 1 } do
			Fx.burst((b.base :: CFrame) * CF(3.6 * side, 0.2, 1.5) * A(0, 0, 0) * A(0.9, 0, 0), if b.state == "gallop" then 6 else 2, SPRAY)
		end
	end
end
-- Тело без петли: по нему сидит седок, а петлю потом проходит вместе с телом.
local function level(b: any): CFrame
	local spin: number = b.own.spin or 0
	if abs(spin) < 1e-3 then
		return b.body
	end
	local h: Vector3 = b.homes.Body
	local at: Vector3 = b.body * h - b.own.lift
	return CF(at) * A(-spin, 0, 0) * b.body.Rotation * CF(-h)
end
function Shrimp.chair(b: any): CFrame
	return level(b) * CF(Shrimp.seat * b.s)
end
function Shrimp.tall(one: any): number
	return Shrimp.seat.Y * one.body.s
end

---------------------------------------------------------------------------
-- Хватальца: одно подставляет локоть под ноги и опускается, как лифт
---------------------------------------------------------------------------
local function arc(a: Vector3, c: Vector3): CFrame
	local x = a:Cross(c)
	local m = x.Magnitude
	return if m < 1e-5 then CFrame.identity else CFrame.fromAxisAngle(x / m, math.atan2(m, a:Dot(c)))
end
-- Локоть и запястье, когда запястье тянется к to (земля под зверем, studs).
local function reach(b: any, side: number, to: Vector3): (Vector3, Vector3)
	local x = if side < 0 then "L" else "R"
	local homes = b.homes
	local j = Kit.bone(b, "Arm" .. x .. "1").Position
	local l1, l2 = (homes["Arm" .. x .. "2"] - homes["Arm" .. x .. "1"]).Magnitude, (homes["Arm" .. x .. "3"] - homes["Arm" .. x .. "2"]).Magnitude
	local d = to - j
	local far = clamp(d.Magnitude, abs(l1 - l2) + 0.3, (l1 + l2) * 0.985)
	local dir = d.Unit
	local pole = V3(side * 0.3, 0.15, -1)
	local perp = (pole - dir * pole:Dot(dir)).Unit
	local along = (l1 * l1 - l2 * l2 + far * far) / (2 * far)
	return j + dir * along + perp * sqrt(max(0, l1 * l1 - along * along)), j + dir * far
end
local LIE = {}
for _, n in { "C", "D", "E", "F", "G" } do
	for _, x in { "L", "R" } do
		table.insert(LIE, { "Fin" .. n .. x })
	end
end
local function crest(b: any) -- в петле голова едет с телом: общий счёт держит её по горизонту, а горизонт перевернулся
	local h: Vector3, spin: number = b.own.head, b.own.spin or 0
	if h and abs(spin) > 1e-3 then
		b.rig.nodes[b.index.Head].rot = A(0, h.Y, 0) * A(h.X, 0, h.Z)
	end
end
function Shrimp.plant(b: any, full: CFrame?)
	crest(b)
	local claw = b.own.claw
	if claw and claw.w > 0 then
		local x = if claw.side < 0 then "L" else "R"
		local n1, n2, n3 = "Arm" .. x .. "1", "Arm" .. x .. "2", "Arm" .. x .. "3"
		local nodes, homes = b.rig.nodes, b.homes
		local e, w = reach(b, claw.side, claw.to)
		local head = Kit.bone(b, "Head")
		local r1 = arc((homes[n2] - homes[n1]).Unit, head:VectorToObjectSpace((e - Kit.bone(b, n1).Position).Unit))
		local i1, i2, i3 = b.index[n1], b.index[n2], b.index[n3]
		nodes[i1].rot = nodes[i1].rot:Lerp(r1, claw.w)
		local r2 = arc((homes[n3] - homes[n2]).Unit, (head.Rotation * r1):Inverse() * (w - e).Unit)
		nodes[i2].rot = nodes[i2].rot:Lerp(r2, claw.w)
		nodes[i3].rot = nodes[i3].rot:Lerp(A(0.35, -claw.side * 0.5, 0), claw.w)
	end
	if full and b.state ~= "trick" then
		Sea.lie(b, LIE, 14)
	end
end

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
local function arms(o: any, l1: Vector3, l2: number, l3: number, r1: Vector3, r2: number, r3: number)
	o.ArmL1, o.ArmL2, o.ArmL3 = l1, V3(l2, 0, 0), V3(l3, 0, 0)
	o.ArmR1, o.ArmR2, o.ArmR3 = V3(r1.X, -r1.Y, -r1.Z), V3(r2, 0, 0), V3(r3, 0, 0)
end
local function rest(o: any, i: Kit.Info)
	local t = i.t
	local air = sin(t * 1.6)
	o.y, o.pitch, o.roll = -0.55 + 0.07 * air, 0.02 * sin(t * 1.6 - 0.8), 0.02 * sin(t * 0.8)
	o.look, o.nose, o.tilt = 0.2 * sin(t * 0.55), 0.05 * sin(t * 0.9), 0.06 * sin(t * 0.7)
	o.jaw = 0.06 + 0.05 * sin(t * 2.2)
	row(o, t * 0.55, 0.115, 0.42)
	o.Spine1, o.Spine2, o.Tail = V3(0.05 * sin(t * 1.3), 0.05 * sin(t * 0.7), 0), V3(0.06 * sin(t * 1.3 - 0.7), 0.08 * sin(t * 0.7 - 0.5), 0), V3(0.08 * sin(t * 1.3 - 1.4), 0.1 * sin(t * 0.7 - 1), 0)
	o.TailL1, o.TailR1 = V3(0, 0, 0.1 + 0.08 * sin(t * 1.1)), V3(0, 0, -0.1 - 0.08 * sin(t * 1.1))
	-- Хватальца перебирают: то одно, то другое складывается и раскрывается.
	arms(o, V3(0.06 * sin(t * 1.7), 0.08 * sin(t * 0.9), 0), 0.14 * sin(t * 1.7 - 0.6), -0.2 + 0.25 * sin(t * 1.7 - 1.2), V3(0.06 * sin(t * 1.5 + 2), 0.08 * sin(t * 0.8 + 1), 0), 0.14 * sin(t * 1.5 + 1.4), -0.2 + 0.25 * sin(t * 1.5 + 0.8))
	local peek = hill(t % 6.1, 1, 1.25, 2.3, 2.6) -- один глаз косится назад на седока
	o.EyeL, o.EyeR = V3(0.05 * sin(t * 1.9), 0.5 * peek, 0), V3(0.05 * sin(t * 1.7 + 1), 0.1 * sin(t * 0.9), 0)
end
function P.idle(o: any, _: number, i: Kit.Info)
	rest(o, i)
end
local SURGE = { { -0.14, 0.75 }, { 0.1, 1 }, { 0.44, -0.85 }, { 0.56, -1 }, { 0.86, 0.75 }, { 1.1, 1 } } -- разгон, пока лопасти идут вниз; минус вперёд
local function swim(o: any, p: number, on: number, fast: number)
	row(o, p, 0.115 - 0.05 * fast, 0.75 * on + 0.35 * fast, function(n: number): Vector3
		return V3(0.18 * fast, if n > 6 then 0.25 * fast else 0, 0)
	end)
	o.y = -0.35 + 0.35 * fast + (0.06 + 0.24 * fast) * on * wave(p, 0.5)
	o.z = 0.4 * fast * on * keys(SURGE, p)
	o.pitch = -0.06 - 0.26 * fast + 0.05 * on * fast * wave(p, 0.28)
	o.jaw = 0.06 + 0.08 * fast * (1 + wave(p, 0.6))
	o.nose = 0.04 * on * wave(p, 0.4)
	-- Хвост вытянут следом; волна доходит до веера последней.
	o.Spine1 = V3(0.1 * fast + 0.1 * on * wave(p, 0.5), 0, 0)
	o.Spine2 = V3(0.16 * fast + 0.13 * on * wave(p, 0.64), 0, 0)
	o.Tail = V3(0.3 * fast + 0.2 * on * wave(p, 0.8), 0, 0)
	local fan = 0.12 - 0.2 * fast + 0.12 * on * wave(p, 0.95)
	o.TailL1, o.TailR1 = V3(0, 0, fan), V3(0, 0, -fan)
	-- Хватальца вытянуты вперёд и подбираются на каждом рывке.
	local pull = on * wave(p, 0.7)
	arms(o, V3(0.1 * fast + 0.05 * pull, 0.06, 0), 0.25 * fast + 0.14 * wave(p, 0.82) * on, -0.3 - 0.25 * fast + 0.22 * on * wave(p, 0.95), V3(0.1 * fast + 0.05 * pull, 0.06, 0), 0.25 * fast + 0.14 * wave(p, 0.86) * on, -0.3 - 0.25 * fast + 0.22 * on * wave(p, 0.99))
	o.EyeL, o.EyeR = V3(0.05 * wave(p, 0.6), 0, 0), V3(0.05 * wave(p, 0.6), 0, 0)
end
function P.walk(o: any, p: number, i: Kit.Info)
	swim(o, p, 0.8, 0)
	o.look, o.tilt = 0.12 * sin(i.t * 0.9), 0.05 * sin(i.t * 1.2)
end
function P.gallop(o: any, p: number, i: Kit.Info)
	swim(o, p, 1, 0.6 + 0.4 * clamp((i.speed - 16) / 16, 0, 1))
end
-- Прыжок: все лопасти разом хлопнули вниз, наверху раскрылись парашютом, у земли подставились.
function P.air(o: any, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	local clap, glide = 1 - ease((u - 0.1) / 0.3), ease((u - 0.25) / 0.3)
	o.y = -0.2
	o.pitch = keys({ { 0, 0.2 }, { 0.3, 0.16 }, { 0.65, -0.08 }, { 1, -0.16 } }, u)
	local flap = 0.1 * sin(i.t * 17) * glide
	for n, name in ROWS do
		for _, side in { -1, 1 } do
			local late = ease((u - 0.02 * (9 - n)) / 0.12)
			o["w" .. name .. (if side < 0 then "L" else "R")] = REST[n] + V3(0.3 * clap, 0.75 * clap * late - 0.45 * glide + flap, -0.7 * glide * (if n < 6 then 1 else 0))
		end
	end
	o.Spine1, o.Spine2, o.Tail = V3(0.16 * clap - 0.1 * glide, 0, 0), V3(0.2 * clap - 0.12 * glide, 0, 0), V3(0.3 * clap - 0.15 * glide, 0, 0)
	o.TailL1, o.TailR1 = V3(0, 0, 0.3 * glide), V3(0, 0, -0.3 * glide)
	arms(o, V3(-0.25 * clap + 0.1 * glide, 0.2 * glide, 0), 0.3 * glide, -0.5 * clap + 0.1, V3(-0.25 * clap + 0.1 * glide, 0.2 * glide, 0), 0.3 * glide, -0.5 * clap + 0.1)
	o.jaw = 0.1 + 0.2 * glide
	o.EyeL, o.EyeR = ZERO, ZERO
end
function P.land(o: any, _: number, i: Kit.Info)
	rest(o, i)
	o.y, o.pitch = -0.95, -0.05
	row(o, 0, 0, 0, function(): Vector3
		return V3(0, -0.2, -0.2)
	end)
	arms(o, V3(-0.15, 0.1, 0), 0, -0.3, V3(-0.15, 0.1, 0), 0, -0.3)
end
P.lie = P.land
local KEYS = { "y", "x", "z", "pitch", "roll", "yaw", "look", "nose", "tilt", "jaw", "Spine1", "Spine2", "Tail", "TailL1", "TailR1", "ArmL1", "ArmL2", "ArmL3", "ArmR1", "ArmR2", "ArmR3", "EyeL", "EyeR" }
for _, name in ROWS do
	table.insert(KEYS, "w" .. name .. "L")
	table.insert(KEYS, "w" .. name .. "R")
end
function P.offer(o: any, _: number, i: Kit.Info)
	rest(o, i)
	Sea.offer(o, i.own, KEYS)
end
P.away = P.offer

---------------------------------------------------------------------------
-- Седок: держится за шипы на глазах, как за высокий руль
---------------------------------------------------------------------------
local HORN = V3(1.78, 8.4, -2.95)
function Shrimp.rest(b: any, side: number): Vector3
	local name = if side < 0 then "EyeL" else "EyeR"
	return Kit.bone(b, name) * (V3(HORN.X * side, HORN.Y, HORN.Z) * b.s - b.homes[name])
end
function Shrimp.sit(one: any, _: any, _: number): Stance.Spec
	local b = one.body
	b.own.claw, b.own.pin = nil, nil
	local body, spin = b.body, b.own.spin
	b.body, b.own.spin = level(b), 0 -- садится на ровную спину; петлю поза проходит потом вместе с телом (stunt)
	local s = Saddle.sit(one)
	b.body, b.own.spin = body, spin
	s.back, s.lean = V3(s.back.X, s.back.Y, s.back.Z * 0.35), V3(s.lean.X, s.lean.Y, s.lean.Z * 0.5) -- в повороте голова остаётся между шипами
	return s
end

---------------------------------------------------------------------------
-- Приход и посадка: лопасти подставляются лесенкой, каждая проседает под ногой и подбрасывает к следующей
---------------------------------------------------------------------------
local X, Z, COME = -4.9, 3.3, -0.55
local LOW = -1.5 -- как низко присела
function Shrimp.berth(one: any): CFrame
	return (CF(-X * one.side, 0, Z) * A(0, -one.side * COME, 0)):Inverse()
end
local RING = { { -9, 2.2 }, { -5, 3.4 }, { -2, 5.4 }, { 1, 5.6 }, { 4, 4.2 }, { 7.5, 2.2 } }
local RISE, OUT = 1.5, 0.38
-- Лесенка: E D C B лежат плашмя, у остальных ближних дорога свободна.
local STAIR: { [string]: Vector3 } = { E = V3(0.05, -0.02, 0.02), D = V3(0.05, -0.02, 0.05), C = V3(0.02, -0.02, 0.1), B = V3(0.05, -0.04, 0.1), A = V3(1.0, -0.1, 1.45), F = V3(0.95, 0.1, 0.3), G = V3(0.95, -0.1, 0.1), H = V3(0.7, -0.5, 0), I = V3(0.4, -0.64, -0.4) }
local function offer(side: number, w: number, t: number): any
	local x = if side < 0 then "L" else "R"
	local o: any = {
		y = -0.55 + (LOW + 0.55) * w, pitch = 0, roll = side * 0.05 * w, look = -side * 0.9 * w, tilt = side * 0.16 * w, nose = -0.05 * w, jaw = 0.1 + 0.12 * w,
	}
	for n, name in ROWS do
		o["w" .. name .. x] = REST[n]:Lerp(STAIR[name], w)
		o["w" .. name .. (if side < 0 then "R" else "L")] = REST[n] + V3(0.1, -0.3 * w + 0.06 * sin(t * 2 + n), 0)
	end
	local curl = V3(-0.1, 0.25, 0)
	arms(o, curl * w, 0, -0.35 * w, curl * w, 0, -0.35 * w)
	o["Eye" .. x] = V3(0, -side * 0.35 * w, 0)
	return o
end
function Shrimp.enter(one: any, _: CFrame)
	if one.hits.dig then
		one.gap = RISE
	end
end
local function splash(base: CFrame, power: number, tools: any)
	for n = 0, 7 do
		Fx.burst(base * A(0, n * pi / 4, 0) * CF(0, 0.2, -2.4) * A(-0.85, 0, 0), math.ceil(5 * power), SPRAY)
	end
	tools.hear(base.Position, "splat", 1.1, 0.4 * power)
end
function Shrimp.arrive(one: any, base: CFrame, dt: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local left = one.gap - t
	local _ = dt
	b.own.put = offer(one.side, ease(1 - left / 0.5), t)
	if not one.hits.dig then
		base = Sea.skirt(one, base, RING)
		return base, if left < 0.5 then "offer" else nil, 0.25
	end
	base = one.goal
	local y, u = Sea.rise(one, t, tools, OUT, 11, 2.2, 1.2, 2.3)
	local tip = if u > 0 then keys({ { 0, 0.6 }, { 0.24, 0.25 }, { 0.44, -0.12 }, { 0.56, 0 }, { 0.8, 0 } }, u) else 0.6
	if u > 0.5 and not one.hits.flop then
		one.hits.flop = true
		Kit.hit(b, 4 * b.s)
		splash(base, 1, tools)
	end
	return base * CF(0, y, 0) * A(tip, 0, 0), if u > 0.4 then "offer" else "air", if u > 0.4 then 0.25 else 0.05
end

local SE, SD, SC, SB, OFF1, SAT = 0.26, 0.44, 0.61, 0.79, 0.95, 1.3 -- ступил на E, D, C, B; оттолкнулся; сел
local TREAD = { E = 1.95, D = 1.9, C = 1.75, B = 1.3 } -- где на лопасти стоит нога, от сустава
local STEPS: { { any } } = { { "E", SE, SD + 0.02 }, { "D", SD, SC + 0.02 }, { "C", SC, SB + 0.02 }, { "B", SB, OFF1 } }
local function tread(b: any, side: number, name: string): Vector3 -- место ступни на лопасти сейчас, в осях левой стороны
	local key = "Fin" .. name .. (if side < 0 then "L" else "R")
	local n = table.find(ROWS, name) :: number
	local at = frame(REST[n], side) * V3(TREAD[name], 0.16, 0)
	return flip(Kit.bone(b, key) * (at * b.s), side)
end
Shrimp.board = { long = 1.72, root = 0.34, free = 1.34, sat = SAT, weight = 2.6, pose = function(one: any, t: number): (string?, number)
	local side, b = one.side, one.body
	local x = if side < 0 then "L" else "R"
	local done = ease((t - 1.12) / 0.35)
	local w = offer(side, 1 - done, t)
	local sum = 0
	for n, q in STEPS do
		local give = hill(t, q[2] - 0.03, q[2] + 0.07, q[2] + 0.09, q[3] + 0.02) -- просела под ногой
		local kick = hill(t, q[3] - 0.02, q[3] + 0.07, q[3] + 0.09, q[3] + 0.26) -- подбросила
		local key = "w" .. q[1] .. x
		local away = ease((t - q[3] - 0.1) / 0.3) * (1 - done)
		w[key] = w[key]:Lerp(REST[table.find(ROWS, q[1]) :: number] + V3(0.3, 0, 0), away) + V3(0, 0.22 * give - 0.3 * kick, 0)
		sum += give
		if t > (q[2] :: number) and not one.hits["key" .. n] then -- клавиши: каждая выше тоном
			one.hits["key" .. n] = true
			local at = b.base and (b.base :: CFrame) * flip(tread(b, side, q[1]), side)
			if at then
				Sea.hear(at, "near", 1.1 + 0.25 * n, 0.5)
				Fx.burst(CF(at), 5, STAR)
			end
		end
	end
	local sink = hill(t, SAT - 0.03, SAT + 0.09, SAT + 0.12, SAT + 0.42)
	w.y += -0.1 * sum * (1 - done) - 0.3 * sink
	w.roll += side * 0.05 * sum
	w.pitch = -0.05 * sink
	w.look *= 1 - ease((t - 0.7) / 0.4)
	w["Eye" .. x] = V3(0, -side * (0.35 - 0.6 * ease(t / 0.3)) * (1 - ease((t - 0.85) / 0.3)), 0) -- глаз следит за ним, потом встаёт рулём
	b.own.put, b.own.pin = w, side
	return "offer", 0.1
end }
function Shrimp.climb(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local ride: any = Saddle.sit(one)
	b.own.pin = side
	if side > 0 then
		ride = Stance.flip(ride)
	end
	local H: Vector3 = ride.hip * k
	local A0 = V3(X, 0, Z)
	local e, d, c, f = tread(b, side, "E"), tread(b, side, "D"), tread(b, side, "C"), tread(b, side, "B")
	local function on(p: Vector3, x: number, y: number): Vector3
		return V3(p.X + x, p.Y + y, p.Z)
	end
	-- Таз: над опорной ногой, на каждой ступени чуть просел и поднялся.
	local hip: Vector3 = keys({
		{ 0, A0 }, { 0.12, V3(X + 0.35, -0.32 * k, Z - 0.5) }, { SE, on(e, -0.55, -0.55 * k) }, { SD, on(d, 0.05, -0.4 * k) }, { SC, on(c, -0.05, -0.38 * k) }, { SB, on(f, 0.1, -0.36 * k) },
		{ OFF1, on(f, 0.9, 0.3 * k) }, { 1.13, V3(H.X - 0.55, H.Y + 0.75 * k, H.Z + 0.1) }, { SAT, H }, { 2, H },
	}, t)
	local s = Stance.of({})
	s.hip = hip / k
	local turn = COME * (1 - ease(t / 0.3)) - 0.25 * hill(t, 0.2, 0.4, 0.8, 1.05)
	local climb = hill(t, 0.05, 0.25, 0.75, 1.0)
	local over = hill(t, OFF1 - 0.06, 1.06, 1.12, SAT)
	s.lean = V3(0.3 * climb + 0.12 * over, turn, -0.12 * climb - 0.18 * over)
	s.back = V3(0.2 * climb + 0.1 * over, -0.15 * sin(t * 17) * climb, 0)
	s.look = V3(0.1 * climb, -0.3 * climb, 0)
	local gr, gl = A0 + A(0, COME, 0) * V3(0.5 * k, 0, 0), A0 + A(0, COME, 0) * V3(-0.5 * k, 0, 0)
	local r0: Vector3, l0: Vector3 = ride.rf * k, V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k
	local function go(from: Vector3, to: Vector3, a: number, z: number, high: number): Vector3
		return Sea.step(t, from, to, a, z, high) - V3(0.7 * sin(pi * clamp((t - a) / (z - a), 0, 1)), 0, 0) -- снаружи, мимо соседней лопасти
	end
	local rf = if t < SD then go(gr, e, 0.08, SE, 0.75) elseif t < SB then go(e, c, SD + 0.02, SC, 0.5) else go(c, r0, SB + 0.03, 1.24, 0)
	if t > SB then -- правая идёт дугой над спиной, сзади
		local u = clamp((t - SB - 0.03) / (1.24 - SB - 0.03), 0, 1)
		rf = keys({ { 0, c }, { 0.3, V3(c.X - 0.3, H.Y + 1.6 * k, 2.2) }, { 0.62, V3(0.7, H.Y + 3.1 * k, 1.1) }, { 1, r0 } }, u)
	end
	local lf = if t < SC then go(gl, d, 0.27, SD, 0.7) elseif t < OFF1 then go(d, f, SC + 0.02, SB, 0.5) else go(f, l0, OFF1 + 0.02, SAT, 0.25)
	s.lf, s.rf = V3(-lf.X, max(0, lf.Y), lf.Z) / k, V3(rf.X, max(0, rf.Y), rf.Z) / k
	local toe = 0.5 * hill(t, SB, 1, 1.12, 1.26)
	s.lt, s.rt = V3(turn, 0.3 * hill(t, OFF1 - 0.03, OFF1 + 0.06, 1.1, SAT), 0), V3(-turn, toe, 0)
	-- Руки: мах в такт шагам, потом к рулю; левая первой.
	local beat = sin((t - SE) * pi / 0.175)
	s.lh = V3(0.75, -0.75 + 0.5 * beat, -0.35 - 0.4 * beat):Lerp(V3(1.3, 0.3, 0), over)
	s.rh = V3(0.75, -0.75 - 0.5 * beat, -0.35 + 0.4 * beat):Lerp(V3(1.2, 0.7, 0.1), over)
	s = Stance.mix(s, ride, ease((t - SAT + 0.1) / 0.14))
	local give = hill(t, SAT - 0.02, SAT + 0.1, SAT + 0.13, SAT + 0.38)
	s.back += V3(0.3 * give, 0, 0)
	s.look += V3(0, -0.2 * give, 0)
	local o: any = { step = t < OFF1 }
	local h1, h2 = ease((t - 0.98) / 0.16), ease((t - SAT + 0.02) / 0.14)
	if h1 > 0 then
		o.lh = { at = flip(Kit.grip(b, if side < 0 then -1 else 1), side), n = V3(-0.45, 0.85, 0.1), w = h1 }
	end
	if h2 > 0 then
		o.rh = { at = flip(Kit.grip(b, if side < 0 then 1 else -1), side), n = V3(0.45, 0.85, 0.1), w = h2 }
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход: спрыгивает на подставленное хватальце, оно опускается лифтом и ставит его на снег
---------------------------------------------------------------------------
local OFF, CATCH, DOWN = 0.22, 0.44, 0.82
local GO, TURN = V3(-7.4, 0, -5.2), 0.9
local function lift(side: number, t: number): Vector3 -- запястье, studs земли
	return flip(keys({ { 0, V3(-3.4, 5.6, -6.4) }, { 0.3, V3(-4.9, 5.1, -3.7) }, { CATCH, V3(-5, 4.9, -3.6) }, { CATCH + 0.1, V3(-5, 4.2, -3.6) }, { DOWN, V3(-4.7, 1.0, -4.3), hold = true }, { 1.3, V3(-4.7, 1.0, -4.3) } }, t), side)
end
local function palm(b: any, side: number): Vector3 -- где на предплечье стоят ноги, в осях левой стороны
	local e, w = reach(b, side, b.own.claw.to)
	return flip(e:Lerp(w, 0.62) + V3(0, 0.52 * b.s, 0), side)
end
Shrimp.leave = { long = 1.18, off = OFF, feet = DOWN, pose = function(one: any, t: number): (string?, number)
	local side, b = one.side, one.body
	local x = if side < 0 then "L" else "R"
	local w = offer(side, 0, t)
	local down = ease((t - CATCH) / (DOWN - CATCH))
	local load = hill(t, CATCH - 0.02, CATCH + 0.1, CATCH + 0.12, CATCH + 0.3)
	local push = hill(t, 0.06, 0.2, 0.22, 0.4)
	w.y = -0.55 - 0.2 * push - 0.85 * down - 0.2 * load
	w.roll = -side * (-0.06 * push + 0.12 * ease((t - 0.3) / 0.3) * (1 - ease((t - 0.95) / 0.25)))
	w.pitch = -0.1 * down * (1 - ease((t - 0.9) / 0.28))
	w.look, w.nose = -side * 0.55 * ease(t / 0.3), -0.1 * down
	for n, name in ROWS do -- ближние лопасти отведены: здесь он летит и встанет
		w["w" .. name .. x] = REST[n] + V3(0.7, if n < 5 then -0.1 else 0.1, 0) * ease(t / 0.2)
	end
	w["Eye" .. x] = V3(-0.6, side * 0.3, side * 0.7) * hill(t, 0.05, 0.24, 0.5, 0.8) -- убрала глаз с его дороги
	b.own.put, b.own.part = w, side
	b.own.claw = { side = side, w = ease(t / 0.26) * (1 - ease((t - 1.0) / 0.3)), to = lift(side, t), t = t }
	return "offer", 0.12
end }
function Shrimp.spot(one: any): CFrame
	return CF(-GO.X * one.side, 0, GO.Z) * A(0, -one.side * TURN, 0)
end
function Shrimp.slide(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local claw = b.own.claw
	local ride: any = Saddle.sit(one)
	b.own.claw = claw
	if side > 0 then
		ride = Stance.flip(ride)
	end
	local H: Vector3 = ride.hip * k
	if t < OFF then
		one.fly = H
	end
	H = one.fly or H
	local at = palm(b, side)
	local P0 = H + V3(-0.5, 0.35, -0.1) * ease(t / OFF)
	local hip: Vector3
	local step = ease((t - DOWN + 0.02) / 0.3)
	local stand = V3(at.X, at.Y - 0.42 * k * hill(t, CATCH - 0.02, CATCH + 0.1, CATCH + 0.14, DOWN), at.Z)
	if t < OFF then
		hip = P0
	elseif t < CATCH then
		local long = CATCH - OFF
		local u = (t - OFF) / long
		local u2, u3 = u * u, u * u * u
		hip = P0 * (2 * u3 - 3 * u2 + 1) + V3(-9, 9, -5) * long * (u3 - 2 * u2 + u) + stand * (3 * u2 - 2 * u3) + V3(-7, -9, -4) * long * (u3 - u2)
	else
		hip = stand:Lerp(V3(GO.X, 0, GO.Z), step) - V3(0, 0.25 * k * hill(t, DOWN, DOWN + 0.12, DOWN + 0.14, 1.15), 0)
	end
	local turn = keys({ { 0, 0 }, { 0.1, 0.15 }, { CATCH, 1.25 }, { DOWN, 1.35 }, { 1.12, TURN } }, t)
	local s = Stance.of({})
	s.hip = hip / k
	local fly, dip = hill(t, 0.16, 0.3, 0.34, CATCH), hill(t, CATCH - 0.02, CATCH + 0.1, CATCH + 0.14, DOWN)
	s.lean = V3(-0.12 * fly + 0.16 * dip + 0.1 * hill(t, DOWN - 0.05, DOWN + 0.08, 1, 1.16), turn, 0)
	s.back = V3(-0.1 * fly + 0.24 * dip, 0, 0)
	s.look = V3(0, -0.35 * hill(t, 0.15, 0.3, 0.7, 0.95), 0)
	local pel = hip + V3(0, one.doll.d.stand, 0)
	local spin = A(0, turn, 0)
	local r0: Vector3, l0: Vector3 = ride.rf * k, V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k
	local function leg(x: number, from: Vector3, a: number, c: number, over: number, late: number): Vector3
		local tuck = pel + spin * (V3(0.4 * x, -2.2, -0.5) * k)
		local out = from:Lerp(tuck, ease((t - a) / (c - a))) + V3(0, over * sin(pi * clamp((t - a) / (c - a), 0, 1)), 0)
		out = out:Lerp(at + spin * V3(0.38 * k * x, 0, 0), ease((t - CATCH + 0.12) / 0.12))
		out = Sea.step(t, out, V3(GO.X, 0, GO.Z) + A(0, TURN, 0) * V3(0.5 * k * x, 0, 0), late, late + 0.18, 0.75)
		return V3(out.X * x, max(0, out.Y), out.Z) / k
	end
	s.lf, s.rf = leg(-1, l0, 0.1, 0.3, 0, DOWN - 0.02), leg(1, r0, 0.0, 0.26, 2.1, DOWN + 0.07)
	local toe = 0.3 * hill(t, 0.2, 0.3, 0.34, CATCH)
	s.lt, s.rt = V3(turn, toe, 0), V3(-turn, toe, 0)
	local calm = ease((t - DOWN) / 0.3)
	-- Едет стоя на хватальце: ловит равновесие руками и коленями.
	local sway = ease((t - CATCH) / 0.08) * (1 - ease((t - DOWN + 0.04) / 0.2)) * sin((t - CATCH) * 13)
	s.back += V3(0, 0, 0.2 * sway)
	s.lean += V3(0, 0, -0.09 * sway)
	s.look += V3(0, 0, -0.14 * sway)
	local wide = max(fly, hill(t, CATCH - 0.1, CATCH + 0.05, 0.7, 0.95))
	s.lh = V3(0.6, -1.3, 0.2):Lerp(V3(1.35, 0.35, -0.2), wide):Lerp(V3(0.35, -1.9, 0), calm)
	s.rh = V3(0.6, -1.3, 0.2):Lerp(V3(1.35, 0.2, -0.25), wide):Lerp(V3(0.35, -1.9, 0), calm)
	s.lh += V3(0.1, 0.5, 0) * sway
	s.rh += V3(-0.1, -0.5, 0) * sway
	s = Stance.mix(ride, s, ease(t / 0.14))
	local o: any = { step = t > CATCH - 0.03 }
	local h1, h2 = 1 - ease((t - 0.16) / 0.1), 1 - ease((t - 0.05) / 0.1)
	if h1 > 0 then
		o.lh = { at = flip(Kit.grip(b, if side < 0 then -1 else 1), side), n = V3(-0.45, 0.85, 0.1), w = h1 }
	end
	if h2 > 0 then
		o.rh = { at = flip(Kit.grip(b, if side < 0 then 1 else -1), side), n = V3(0.45, 0.85, 0.1), w = h2 }
	end
	return s, o
end
-- Отдаёт честь хватальцем, разворачивается и уходит под снег звёздной волной.
function Shrimp.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b, t = q.body, q.t
	local side: number = b.own.part or -1
	b.own.bye = t
	q.claw = q.claw or b.own.claw
	-- Хваталец уходит тем же движением, каким начал на сходе: сход могли оборвать в любой миг.
	local past = if q.claw then (q.claw.t or 1.18) + t else 9
	b.own.claw = if past < 1.3 then { side = side, w = 1 - ease((past - 1.0) / 0.3), to = lift(side, past) } else nil
	local x = if side < 0 then "L" else "R"
	local up = hill(t, 0.1, 0.36, 1.0, 1.22)
	local at, w, gone = Sea.leave(q, dt, 1.15, 26, 1.8, 0.75)
	local go = ease((t - 1.15) / 0.2)
	local put: any = {}
	swim(put, ((t - 1.15) * 1.7) % 1, go, go)
	put.y = -0.5 * (1 - go) + 0.2 * go
	put.look, put.tilt = -side * 0.75 * (1 - go), side * 0.15 * up
	local clack = 0.35 * sin(t * 15) * up
	put["Arm" .. x .. "1"] = V3(0.85 * up, -side * 0.55 * up, 0)
	put["Arm" .. x .. "2"] = V3(0.9 * up + clack, 0, 0)
	put["Arm" .. x .. "3"] = V3(0.7 * up + clack, 0, 0)
	put.pitch = (put.pitch or 0) * go - 0.95 * ease((w - 0.12) / 0.45)
	b.own.put, b.own.pin = put, nil
	if w > 0.24 and not q.dug then
		q.dug = true
		tools.puff((q.at * CF(0, 0.3, -3.4)).Position, 1.4)
		tools.hear(q.at.Position, "splat", 1.1, 0.5)
	end
	return at * CF(0, 1.8 * sin(pi * min(1, w * 2)) - 13 * ease((w - 0.25) / 0.75), 0), "away", 0.15, gone
end

---------------------------------------------------------------------------
-- Трюк: мёртвая петля и звездопад
---------------------------------------------------------------------------
Shrimp.trick = { long = LONG, sound = 0.3, event = "big" }
local T0, T1, SNAP, DONE = 0.48, 1.9, 2.55, 4.1 -- рванула; вышла из петли; щелчок; опустилась
local UP0, UP1 = 0.2, 0.28 -- разгон и торможение
local function angle(t: number): number
	local long = T1 - T0
	local a = clamp(t - T0, 0, long)
	local total = long - UP0 / 2 - UP1 / 2
	local far = if a < UP0 then a * a / (2 * UP0) elseif a < long - UP1 then a - UP0 / 2 else total - (long - a) ^ 2 / (2 * UP1)
	local u = far / total
	return 2 * pi * u + 0.35 * sin(2 * pi * u) -- внизу быстрее, наверху зависает
end
function P.trick(o: any, _: number, i: Kit.Info)
	rest(o, i)
	local t = (i.own.trick or 0) * LONG
	local a = angle(t)
	i.own.turned = a
	local wind = hill(t, 0.02, 0.34, 0.4, T0 + 0.1)
	local fly = ease((t - T0) / 0.15) * (1 - ease((t - T1 + 0.15) / 0.3))
	local brake = hill(t, T1 - 0.28, T1 - 0.05, T1 + 0.1, T1 + 0.45)
	local proud = hill(t, T1 + 0.2, SNAP - 0.12, DONE - 0.45, DONE)
	local snap = hill(t, SNAP - 0.14, SNAP, SNAP + 0.06, SNAP + 0.3)
	o.y = -0.55 - 0.55 * wind + 0.45 * fly - 0.25 * brake + 0.7 * proud
	o.pitch = -0.16 * wind + 0.16 * brake + 0.5 * proud + 0.03 * proud * sin(t * 5)
	o.z = 0.7 * wind - 0.5 * brake
	o.look, o.tilt = 0, 0.1 * proud * sin(t * 6)
	o.nose = -0.1 * wind + 0.25 * fly + 0.12 * proud
	o.jaw = 0.08 + 0.3 * fly + 0.3 * proud
	-- Хвост гнётся по кругу и раскрывает веер на торможении.
	o.Spine1, o.Spine2, o.Tail = V3(0.2 * wind - 0.3 * fly + 0.1 * proud, 0, 0), V3(0.2 * wind - 0.34 * fly + 0.15 * proud, 0, 0), V3(0.2 * wind - 0.3 * fly + 0.2 * proud, 0, 0)
	o.TailL1, o.TailR1 = V3(0, 0, -0.15 * fly + 0.45 * brake + 0.3 * proud), V3(0, 0, 0.15 * fly - 0.45 * brake - 0.3 * proud)
	-- Лопасти: взведены, гребут волной на подъёме, наверху прижаты, на выходе тормозят.
	local climb = hill(t, T0, T0 + 0.1, T0 + 0.55, T0 + 0.8)
	local sleek = hill(t, T0 + 0.5, T0 + 0.75, T1 - 0.4, T1 - 0.15)
	row(o, t * 2.6, 0.09, 0.4 + 0.9 * climb - 0.25 * sleek + 0.15 * proud, function(n: number): Vector3
		return V3(0.75 * sleek + 0.2 * climb - 0.35 * brake, -0.65 * wind - 0.3 * brake - 0.4 * proud * (1 - 0.05 * n), -0.5 * proud)
	end)
	-- Хватальца: сложены к груди, в петле вытянуты, потом раскинуты и щёлкают над головой.
	local one = V3(-0.35 * wind + 0.3 * fly + 0.5 * proud + 0.25 * snap, 0.15 * wind + 0.5 * proud - 0.55 * snap, 0)
	local two, three = -0.3 * wind + 0.5 * fly + 0.8 * proud - 0.5 * snap, -0.5 * wind - 0.2 * fly + 0.5 * proud - 1.1 * snap
	arms(o, one, two, three, one, two, three)
	o.EyeL, o.EyeR = ZERO, ZERO
end
function Shrimp.stunt(one: any, u: number, s: any, hands: any, _: number, tools: any)
	local b, k, t, hits = one.body, one.doll.k, u * LONG, one.hits
	if t < 0.25 then
		hits.zoom, hits.snap, hits.trail, hits.next = false, false, nil, T0 + 0.06
	end
	local base: CFrame = one.at
	if t > T0 and not hits.zoom then
		hits.zoom = true
		tools.hear(base.Position, "whoosh", 1.05, 0.6)
		splash(base * CF(0, 0, 2), 0.8, tools)
	end
	-- След: хвост роняет звёзды, они висят кольцом до щелчка.
	if t > T0 and t < T1 and t > (hits.next or 0) then
		hits.next = t + 0.055
		local at = base * (Kit.bone(b, "Tail") * CF(V3(0, 3, 1.5) * b.s)).Position
		hits.trail = hits.trail or {}
		table.insert(hits.trail, at)
		Fx.burst(CF(at), 2, { color = Color3.fromHex("FFE27A"), color2 = Color3.fromHex("FF9DE2"), size = 1, life = max(0.3, SNAP - t), speed = 0.7, glow = 1, spread = 180, gravity = 0 })
	end
	if t > SNAP and not hits.snap then
		hits.snap = true
		tools.hear(base.Position, "near", 1.9, 0.7)
		for n, at in (hits.trail or {}) :: { Vector3 } do
			if n % 2 == 1 then
				Fx.burst(CF(at), 4, RAIN)
			end
		end
	end
	crest(b)
	local wind = hill(t, 0.02, 0.34, 0.42, T0 + 0.12)
	local fly = ease((t - T0) / 0.15) * (1 - ease((t - T1 + 0.1) / 0.25))
	local proud = hill(t, T1 + 0.25, SNAP - 0.1, DONE - 0.5, DONE - 0.1)
	s.back += V3(0.3 * wind + 0.32 * fly + 0.2 * hill(t, T1 - 0.1, T1 + 0.05, T1 + 0.1, T1 + 0.4) - 0.2 * proud, 0, 0)
	s.look += V3(0, -0.15 * wind + 0.2 * fly + 0.2 * proud, 0)
	local pump = abs(sin((t - SNAP) * 8))
	hands.rh = { free = proud }
	s.rh = s.rh:Lerp(V3(0.55, 1.45 + 0.3 * pump, -0.1), proud)
	-- Петлю седок проходит вместе с телом: вся поза поворачивается с ним.
	local spin: number = b.own.spin or 0
	if abs(spin) > 1e-3 then
		local turn = b.body * level(b):Inverse()
		local stand = V3(0, one.doll.d.stand, 0)
		s.hip = (turn * (s.hip * k + stand) - stand) / k
		s.lean -= V3(spin, 0, 0)
		s.look += V3(0, spin, 0)
		local l, r = turn * (V3(-s.lf.X, s.lf.Y, s.lf.Z) * k) / k, turn * (s.rf * k) / k
		s.lf, s.rf = V3(-l.X, l.Y, l.Z), r
		s.lt -= V3(0, spin, 0)
		s.rt -= V3(0, spin, 0)
	end
end
function Shrimp.thud(one: any, power: number, tools: any)
	splash(one.at, min(1, 0.4 * power), tools)
end

return Shrimp :: Kit.Look
