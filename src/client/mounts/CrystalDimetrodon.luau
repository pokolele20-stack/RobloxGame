--!strict
-- Кристальный диметродон. Характер: парусник. Парус на спине сложен веером к голове, седок сидит верхом за парусом, как рулевой на корме, и держится за последний луч, как за мачту. Главный миг: порыв ветра кладёт зверя на два борта по очереди, он скользит на двух лапах, а седок висит за бортом.
-- Как ходили диметродоны (Hopson 2015, следы Dimetropus): бёдра расставлены, но следы узкие, брюхо и хвост не волочатся; шаг с диагональной связкой, спина ходит змейкой, хвост в противоход. Быстро: рысь накрест, задняя толкает до прямой ноги.
-- Посадка: хвост опущен трапом; игрок вбегает по хвосту на круп, хватается за мачту, перекидывает ногу через хвост и садится. Сход: парус, как гик, выносит его за борт и опускает на снег.
-- Числа в мерках и радианах модели (assets/models/crystal_dimetrodon.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Sea = require(script.Parent.Sea)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local TAU = 2 * math.pi
local sin, cos, pi, max, min, abs, clamp, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.sqrt
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease

local Beast: any = {
	firm = true, toe = 0.2, peel = 0.2, height = 8.9, loft = 0.2, run = 32, nose = 6, zoom = 26, bounce = 13, start = 0.3, wide = 2.9, turn = 0.95, print = 0.75, track = "claw", room = 12, spring = 1, soak = 0.5, touch = 0.05, close = 0.9, bye = true, fidget = true, bow = 0.25, off = 9,
	hinge = V3(0, 3.3, 1), on = "Body", seat = V3(0, 4.5, 3.85), hang = V3(1.7, -1.5, -0.2), grip = { V3(0.16, 6.4, 3) },
	pad = { { -0.5, 4.44, 3.1, 0 }, { 0.5, 4.44, 3.1, 0 }, { 0, 4.5, 3.4, 0 }, { -0.5, 4.42, 3.6, 0 }, { 0.5, 4.42, 3.6, 0 }, { 0, 4.4, 4, 0 } },
	lay = { { "Tail2", "Tail3", 0.5 }, { "Tail3" } },
	legs = { LegFL = { tip = 1.5, heel = 0.3 }, LegFR = { tip = 1.5, heel = 0.3 }, LegBL = { tip = 1.8, heel = 0.25 }, LegBR = { tip = 1.8, heel = 0.25 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.45 + 0.13 * v end, duty = 0.66, high = { F = 0.6, B = 0.6 }, curl = { F = 0.5, B = 0.5 }, off = { LegBL = 0, LegFL = 0.4, LegBR = 0.5, LegFR = 0.9 }, hit = 0.25 } },
		{ name = "trot", gait = { from = 7.5, rate = function(v) return 1.1 + 0.07 * v end, duty = 0.52, high = { F = 0.9, B = 0.8 }, curl = { F = 0.7, B = 0.7 }, off = { LegBL = 0, LegFR = 0.02, LegBR = 0.5, LegFL = 0.52 }, hit = 0.4 } },
		{ name = "dash", gait = { from = 19, rate = function(v) return 1.45 + 0.052 * v end, duty = 0.46, high = { F = 1.1, B = 1 }, curl = { F = 0.8, B = 0.8 }, off = { LegBL = 0, LegFR = 0.03, LegBR = 0.5, LegFL = 0.53 }, hit = 0.55 } },
	},
	stride = {
		walk = { B = { roll0 = 0.0498, flat = 0.508, from = 0.186, sl = 0.371, ext = 0.92, swing = { { -0.1, V3(0.237, -1.35, 2.13) }, { 0, V3(0.466, -1.7, 2.5) }, { 0.296, V3(0.556, -1.17, 2.21) }, { 0.452, V3(0.557, -1.12, 1.78) }, { 0.71, V3(0.137, -2.01, 0.922) }, { 0.91, V3(-0.374, -2.27, 0.0715) }, { 1, V3(0.0498, -2.25, -6.59e-05) }, { 1.1, V3(-0.374, -2.19, 0.393) } } }, F = { roll0 = 0.05, flat = 0.384, from = 0.15, sl = 0.0318, ext = 0.92, swing = { { -0.1, V3(1.06, -2.12, 2.43) }, { 0, V3(0.746, -2.38, 2.19) }, { 0.151, V3(1.23, -1.98, 2.57) }, { 0.485, V3(1.58, -1.78, 1.96) }, { 0.631, V3(0.934, -2.2, 1.12) }, { 0.91, V3(0.0692, -2.31, 0.224) }, { 1, V3(0.05, -3.06, 2.87e-05) }, { 1.1, V3(0.0682, -2.3, 0.567) } } } },
		trot = { B = { roll0 = 0.0492, flat = 0.516, from = 0.15, sl = 0.292, ext = 0.921, swing = { { -0.1, V3(-0.0145, -1.24, 2.01) }, { 0, V3(0.589, -1.51, 2.62) }, { 0.423, V3(0.747, -0.802, 2.23) }, { 0.615, V3(0.685, -1.13, 1.65) }, { 0.82, V3(0.108, -2.06, 1.29) }, { 0.91, V3(-0.92, -2.89, 0.0793) }, { 1, V3(0.0492, -2.18, 0.000159) }, { 1.1, V3(-0.92, -2.9, 0.723) } } }, F = { roll0 = 0.05, flat = 0.587, from = 0.15, sl = 0.125, ext = 0.923, swing = { { -0.1, V3(0.814, -2.05, 2.43) }, { 0, V3(0.871, -2.25, 2.33) }, { 0.181, V3(1.35, -1.95, 2.5) }, { 0.449, V3(1.68, -1.76, 2.08) }, { 0.641, V3(0.738, -2.18, 0.931) }, { 0.91, V3(-0.254, -2.24, 0.0463) }, { 1, V3(0.05, -3.03, 0.00061) }, { 1.1, V3(-0.255, -2.41, 0.683) } } } },
		dash = { B = { roll0 = 0.036, flat = 0.6, from = 0.15, sl = 0.331, ext = 0.921, swing = { { -0.1, V3(0.378, -0.934, 2.58) }, { 0, V3(0.905, -1.23, 2.76) }, { 0.188, V3(1.06, -0.886, 2.59) }, { 0.562, V3(0.727, -1.02, 1.54) }, { 0.792, V3(0.185, -1.56, 0.966) }, { 0.91, V3(-0.113, -0.597, 0.47) }, { 1, V3(0.036, -2.12, -2.44e-05) }, { 1.1, V3(-0.114, -0.707, 1.48) } } }, F = { roll0 = 0.05, flat = 0.578, from = 0.153, sl = -0.0344, ext = 0.922, swing = { { -0.1, V3(0.596, -1.83, 2.42) }, { 0, V3(1.19, -2.08, 2.48) }, { 0.17, V3(1.53, -2.16, 2.2) }, { 0.443, V3(2.01, -1.93, 1.72) }, { 0.69, V3(0.829, -1.91, 0.528) }, { 0.91, V3(0.257, -2.01, 0.0719) }, { 1, V3(0.05, -2.97, -0.119) }, { 1.1, V3(0.256, -2.33, 1.07) } } } },
	},
	soft = { Tail = { 3.2, 0.5, 0.12 }, Tail2 = { 2.6, 0.42, 0.25 }, Tail3 = { 2.4, 0.4, 0.35 }, SailA = { 3.4, 0.3, 0.05 }, SailB = { 3, 0.28, 0.06 }, SailC = { 3.2, 0.5, 0.03 }, Jaw = { 4, 0.6, 0.08 } },
	poses = {},
}
local P = Beast.poses
local SIDES: { [string]: number } = { FL = -1, FR = 1, BL = -1, BR = 1 }
local function grow(one: any): number -- числа в studs сняты при росте 8,9, рост зависит от уровня питомца
	return one.look.height / 8.9
end

local KICK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.55, life = 0.5, speed = 13, spread = 30, gravity = 58 }

---------------------------------------------------------------------------
-- Парус и мачта
---------------------------------------------------------------------------
-- fold: сложен к голове (1 как в езде, 0 раскрыт до самого хвоста); sway: наклонён влево; rip: рябь от переднего луча к заднему, ph её фаза.
function Beast.finish(o: any, b: any, _: number)
	local fold, sway, rip, ph = o.fold or 1, o.sway or 0, o.rip or 0, o.ph or 0
	sway += clamp(b.spin[3] * 0.06, -0.3, 0.3) * clamp(b.info.speed / Beast.run, 0, 1)
	o.SailA = V3(-0.15 * fold, 0, 0.6 * sway + rip * sin(ph))
	o.SailB = V3(-0.45 * fold, 0, sway + 1.1 * rip * sin(ph - 1.1))
	o.SailC = V3(-1.15 * fold, 0, 1.1 * sway + 0.5 * rip * sin(ph - 2.2))
	local away: number = b.own.away or 0 -- убегая, уносит хвост от игрока
	if away ~= 0 then
		o.Tail = (o.Tail or Vector3.zero) + V3(0, 0.35 * away, 0)
		o.Tail2 = (o.Tail2 or Vector3.zero) + V3(0, 0.45 * away, 0)
		o.Tail3 = (o.Tail3 or Vector3.zero) + V3(0, 0.35 * away, 0)
	end
	if (o.skid or 0) > 0.001 then -- скользит накренясь: лапы стоят на снегу под зверем, где бы ни было тело
		local hinge = Beast.hinge
		local full = CF(o.x or 0, o.y or 0, o.z or 0) * CF(hinge) * A(o.pitch or 0, o.yaw or 0, o.roll or 0) * CF(-hinge)
		local flat = CF((o.x or 0) - (o.over or 0), 0, o.z or 0) * CF(hinge) * A(0, o.yaw or 0, 0) * CF(-hinge)
		for key, side in SIDES do
			local home = b.homes["Leg" .. key .. "3"] / b.s
			local dig: Vector3 = o["k" .. key] or Vector3.zero -- где упёрлась: x наружу, y над снегом
			local off = full:Inverse() * (flat * (home + V3(dig.X * side, dig.Y, dig.Z))) - home
			local lift: number = o["l" .. key] or 0 -- оторвана: висит на теле
			local hang: Vector3 = V3(0.35, 0.1, if string.sub(key, 1, 1) == "F" then -0.5 else 0.5)
			local at = V3(off.X * side, off.Y, off.Z):Lerp(hang, lift)
			local was: Vector3 = o[key] or Vector3.zero
			o[key], o["f" .. key], o["c" .. key] = was:Lerp(at, o.skid), 1, 0.45 * lift
		end
	end
end
-- Задний луч паруса, снизу вверх: точка в покое и доля SailC, остальное Body.
local MAST = { { V3(0, 4.95, 3.96), 0.48 }, { V3(0, 5.19, 4.66), 0.61 }, { V3(0, 5.58, 4.86), 0.81 }, { V3(0, 5.69, 5.35), 0.87 }, { V3(0, 6.32, 6), 0.9 } }
local function mast(b: any, n: number, side: number): Vector3 -- n от 1 до 5, дробное между точками; в осях земли под зверем
	local i = clamp(math.floor(n), 1, #MAST - 1)
	local one, two = MAST[i], MAST[i + 1]
	local u = clamp(n - i, 0, 1)
	local p: Vector3, w: number = (one[1] :: any):Lerp(two[1], u), (one[2] :: any) + ((two[2] :: any) - (one[2] :: any)) * u
	local q = (p + V3(0.16 * side, 0, 0)) * b.s
	return (Kit.bone(b, "Body") * (q - b.homes.Body)):Lerp(Kit.bone(b, "SailC") * (q - b.homes.SailC), w)
end
local function hold(b: any): number -- на какой высоте берётся за мачту: на уровне груди
	return b.own.hold or 2.2
end
function Beast.rest(b: Kit.Body, side: number): Vector3
	return mast(b, hold(b) + 0.35 * side, side)
end
---------------------------------------------------------------------------
-- Рулевой: сидит верхом на корне хвоста, за парусом, корпус прямой, руки на мачте
---------------------------------------------------------------------------
local function high(one: any): number -- таз над чешуёй: под ним лежат бёдра
	return if one.doll.d.knees then 0.38 + 0.35 * max(0, one.doll.k - 1) else 0.55
end
function Beast.sit(one: any): Stance.Spec
	local b, k = one.body, one.doll.k
	local s = Saddle.sit(one)
	local yaw = b.o.yaw or 0
	s.hip += V3(0, high(one) / k, 0)
	s.lean += V3(0, yaw, 0)
	s.look += V3(yaw, 0, 0)
	s.lt, s.rt = V3(0.5 + yaw, s.lt.Y, -0.5), V3(0.5 - yaw, s.rt.Y, -0.5)
	b.own.hold = clamp(1.9 + 0.6 * (k - 1) - 0.8 * (b.s - 1.24), 1.4, 3.4)
	-- Грудь не входит в парус: откидывается назад ровно на столько.
	local face, over = A(0, yaw, 0), 0
	local pelvis = s.hip * k + V3(0, one.doll.d.stand, 0)
	for n = 1, 5 do
		local q = face:Inverse() * (mast(b, n, 0) - pelvis)
		local h = q.Y / k
		if h > -0.2 and h < 2.6 then
			local front = -0.85 * k - max(0, h) * k * sin(s.lean.X) - max(0, h - 0.4) * k * sin(s.back.X)
			over = max(over, (q.Z - front) / max(0.8, h))
		end
	end
	over = min(0.5, Sea.soft(one, "room", b.t, V3(math.log(1 + math.exp(9 * over)) / 9, 0, 0), 45).X / k)
	s.lean -= V3(over, 0, 0)
	s.back += V3(0.4 * over, 0, 0)
	return s
end

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
local function tail(o: Kit.Pose, down: number, side: number) -- хвост почти прямой, веер на конце поднят; side вправо
	o.Tail, o.Tail2, o.Tail3 = V3(0.1 + down, 0.2 + 0.5 * side, 0), V3(0.05 * down, 0.5 + 0.7 * side, 0), V3(-0.5 * down, 0.3 + 0.6 * side, 0)
end
local function breathe(o: Kit.Pose, t: number)
	local air = sin(t * 1.5)
	o.y, o.swell, o.pitch = -0.1 + 0.03 * air, 0.05 * air, 0
	o.x, o.roll = 0.1 * sin(t * 0.6), -0.015 * sin(t * 0.6)
	o.look, o.tilt = 0.35 * sin(t * 0.45) + 0.12 * sin(t * 1.15), 0.05 * sin(t * 0.6 - 0.6)
	o.nose, o.jaw = 0.03 * sin(t * 1.5 - 0.7), 0.06 + 0.04 * sin(t * 1.5)
	o.fold, o.sway, o.rip, o.ph = 1 - 0.03 * air, 0.03 * sin(t * 0.8), 0.025, t * 2.1
	tail(o, 0.05 * sin(t * 0.9), 0.3 * sin(t * 0.7))
end
-- Круг 15 с: ловит ветер носом, парус ходит; ставит парус к солнцу и греется; дрожь по парусу от переднего луча к заднему; зевает во всю пасть; оглядывается на рулевого.
local CYCLE = 15
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
	local t = (i.t + 14) % CYCLE
	local sniff, bask = hill(t, 0.3, 0.9, 2, 2.6), hill(t, 3, 4, 5.8, 6.8)
	local shiver, yawn, peek = hill(t, 7.2, 7.4, 8.1, 8.6), hill(t, 9.4, 10.1, 10.9, 11.5), hill(t, 12.2, 12.8, 14, 14.6)
	o.look *= 1 - max(sniff, bask, yawn, peek)
	o.neck = 0.25 * sniff + 0.1 * bask + 0.3 * yawn
	o.nose += 0.12 * sniff + 0.05 * sniff * sin(t * 15) + 0.35 * yawn - 0.1 * bask
	o.look += 0.6 * sniff * sin((t - 0.3) * 1.9) + 0.95 * peek
	o.tilt += 0.2 * peek
	o.jaw += 0.95 * yawn
	o.sway += 0.3 * bask + 0.06 * sniff * sin(t * 3)
	o.roll += 0.05 * bask
	o.fold -= 0.12 * bask
	o.rip, o.ph = 0.025 + 0.14 * shiver, if shiver > 0.01 then t * 26 else o.ph
	o.roll += 0.03 * shiver * sin(t * 26)
	o.pitch = 0.03 * sniff + 0.03 * yawn
	tail(o, 0.05 * sin(t * 0.9) - 0.1 * yawn, 0.3 * sin(t * 0.7) + 0.5 * shiver * sin(t * 13))
end
local function snake(o: Kit.Pose, p: number, bend: number, swing: number) -- спина змейкой, хвост в противоход, парус качается следом
	o.bend, o.yaw = bend * wave(p, 0.02), 0
	o.look = -0.7 * bend * wave(p, 0.04)
	o.Tail, o.Tail2, o.Tail3 = V3(0, 0.2 + swing * wave(p, 0.42), 0), V3(0, 0.5 + 1.2 * swing * wave(p, 0.3), 0), V3(0, 0.3 + 1.1 * swing * wave(p, 0.16), 0)
end
function P.walk(o: Kit.Pose, p: number)
	o.y = 0.3 + 0.07 * wave(p, 0.3, 2)
	o.x, o.roll = -0.18 * wave(p, 0.28), 0.045 * wave(p, 0.28)
	o.pitch, o.twist = 0.015 * wave(p, 0.1, 2) - 0.07, 0.05 * wave(p, 0.35)
	snake(o, p, 0.15, 0.22)
	o.neck, o.nose, o.tilt, o.jaw = -0.04 + 0.05 * wave(p, 0.2, 2), -0.03, -0.04 * wave(p, 0.3), 0.07
	o.fold, o.sway, o.rip, o.ph = 1, -0.05 * wave(p, 0.4), 0.03, p * pi * 2
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.17), V3(0, 0, 1.17), V3(0, 0, 1.73), V3(0, 0, 1.73)
end
function P.trot(o: Kit.Pose, p: number)
	o.y = 0.34 + 0.14 * wave(p, 0.24, 2)
	o.x, o.roll = -0.1 * wave(p, 0.22), 0.05 * wave(p, 0.22)
	o.pitch, o.twist = 0.025 * wave(p, 0.08, 2) - 0.09, 0.06 * wave(p, 0.27)
	snake(o, p, 0.17, 0.26)
	o.neck, o.nose, o.tilt, o.jaw = -0.08 + 0.07 * wave(p, 0.34, 2), 0, -0.05 * wave(p, 0.25), 0.1
	o.fold, o.sway, o.rip, o.ph = 1.02, -0.07 * wave(p, 0.36), 0.04, p * pi * 4
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.35), V3(0, 0, 1.35), V3(0, 0, 1.89), V3(0, 0, 1.89)
end
function P.dash(o: Kit.Pose, p: number)
	P.trot(o, p)
	o.y = 0.3 + 0.17 * wave(p, 0.2, 2)
	o.pitch -= 0.01
	snake(o, p, 0.2, 0.3)
	o.neck, o.jaw = -0.16 + 0.08 * wave(p, 0.32, 2), 0.16 + 0.05 * wave(p, 0.3, 2)
	o.nose = 0.1
	o.fold = 1.06 -- ветер прижал
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.82), V3(0, 0, 1.82), V3(0, 0, 2.18), V3(0, 0, 2.18)
end
local function legs(o: Kit.Pose, front: Vector3, back: Vector3, c: number, d: number)
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	o.FL, o.FR, o.BL, o.BR = front, front, back, back
	o.cFL, o.cFR, o.cBL, o.cBR = c, c, d, d
end
-- Прыжок: толкнулся задними до прямой ноги, вытянулся, парус раскрылся и держит; к земле передние вперёд, парус схлопнулся.
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	o.dug = if i.own.dug then 1 else nil
	local up = hill(u, 0.05, 0.4, 0.6, 0.92)
	legs(o, V3(0.15, 0.1, -0.2):Lerp(V3(0.2, 1.3, 0.5), up) + V3(0, 0, -0.9 * ease((u - 0.6) / 0.35)), V3(0.1, 0, 0.9):Lerp(V3(0.2, 0.9, 1.2), up) + V3(0, 0.1, -1.3) * ease((u - 0.55) / 0.4), 0.9 * up, 0.9 * ease(u / 0.25) * (1 - ease((u - 0.6) / 0.35)))
	o.y = 0
	o.pitch = keys({ { 0, 0.02 }, { 0.25, 0.13 }, { 0.65, 0 }, { 1, -0.07 } }, u)
	o.neck, o.nose, o.jaw = -0.05, 0.05, 0.3 * up
	o.fold, o.rip, o.ph = 1.05 - 0.2 * up, 0.04 * up, u * 20
	o.Tail, o.Tail2, o.Tail3 = V3(-0.15 + 0.3 * u, 0.2, 0), V3(-0.1 + 0.2 * u, 0.4, 0), V3(0, 0.2, 0)
end
function P.land(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
	o.y, o.pitch = -0.6, -0.02
	o.neck, o.nose, o.jaw = -0.15, 0, 0.25
	o.fold, o.rip, o.ph = 1.05, 0.08, i.t * 24
	tail(o, -0.12, 0)
end

---------------------------------------------------------------------------
-- Трюк «два борта»: ловит ветер, порыв кладёт его на борт, скользит на двух лапах вбок; ветер сменился, плюх на четыре и на другой борт, обратно; седок вывешивается против крена.
---------------------------------------------------------------------------
local LONG = 4.8
local GUST, JIBE, BACK, SLAM = 0.72, 2.12, 2.42, 3.82 -- порыв, парус перекинуло, второй порыв, встал на четыре
local function heel(t: number): (number, number) -- крен на первом и на втором борту
	return hill(t, GUST - 0.05, 1.1, JIBE - 0.22, JIBE + 0.06), hill(t, BACK - 0.06, 2.8, SLAM - 0.3, SLAM)
end
local function windward(t: number): number -- на каком борту седок: -1 первый, 1 второй
	return keys({ { 0.5, 0 }, { 1, -1 }, { JIBE - 0.1, -1 }, { BACK + 0.25, 1 }, { SLAM - 0.12, 1 }, { SLAM + 0.25, 0 } }, t)
end
function P.trick(o: Kit.Pose, _: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	local way = -(i.own.view or 1)
	breathe(o, i.t)
	local calm = 1 - hill(t, 0, 0.12, LONG - 0.35, LONG)
	o.look, o.tilt, o.roll, o.x, o.sway = o.look * calm, o.tilt * calm, o.roll * calm, o.x * calm, o.sway * calm
	local sniff, one, two = hill(t, 0.05, 0.28, 0.5, 0.75), heel(t)
	local both, side = max(one, two), one - two -- side: плюс, когда клонит туда, куда едет первым
	local live = 0.05 * sin(t * 7.3) + 0.03 * sin(t * 12.1)
	local flop = 0.8 * hill(t, JIBE - 0.05, JIBE + 0.08, JIBE + 0.1, JIBE + 0.3) + hill(t, SLAM - 0.04, SLAM + 0.07, SLAM + 0.12, SLAM + 0.5)
	o.skid = hill(t, GUST - 0.1, GUST + 0.08, SLAM + 0.02, SLAM + 0.3)
	local run = keys({ { GUST, 0 }, { 1.1, 0.5 }, { 1.95, 2.7 }, { BACK - 0.04, 3.05 }, { 2.85, 2.5 }, { 3.6, 0.25 }, { SLAM, 0 } }, t)
	o.over = way * 0.85 * side
	o.x += way * run + o.over
	o.z = keys({ { GUST, 0 }, { 1.7, -1 }, { BACK, -1.5 }, { 3.2, -0.8 }, { SLAM, 0 } }, t)
	o.yaw = way * keys({ { GUST, 0 }, { 1.3, -0.5 }, { JIBE, -0.42 }, { 2.95, 0.5 }, { 3.5, 0.36 }, { SLAM + 0.05, 0 } }, t)
	o.roll += -way * (0.54 * one - 0.62 * two) + live * both
	o.y += 0.1 * both - 0.5 * flop - 0.12 * sniff
	o.pitch = 0.05 * sniff + 0.05 * both - 0.03 * flop
	o.bend = way * 0.16 * side
	o.neck = 0.28 * sniff + 0.12 * both - 0.16 * flop
	o.nose += 0.15 * sniff + 0.06 * sniff * sin(t * 30) + 0.1 * both
	o.look += -way * (0.5 * sniff - 0.35 * side)
	o.tilt += way * 0.2 * side
	o.jaw += 0.5 * both + 0.25 * flop
	-- Парус: седок тянет мачту на себя против ветра, на перемене хлопнул, в конце по нему бежит дрожь.
	local clap = hill(t, JIBE - 0.1, JIBE + 0.02, JIBE + 0.12, BACK + 0.25) + hill(t, SLAM - 0.05, SLAM + 0.04, SLAM + 0.15, SLAM + 0.7)
	o.sway += way * 0.7 * side + 0.1 * way * sniff
	o.fold = 1 - 0.1 * sniff - 0.12 * both
	o.rip, o.ph = 0.03 + 0.03 * both + 0.15 * clap, t * 24
	tail(o, 0.06 * both - 0.12 * flop, way * 0.5 * side + 0.25 * live) -- к подветренному борту, не в седока
	for key, edge in SIDES do
		local low = edge * way * side -- плюс: на этих двух едет
		local front = string.sub(key, 1, 1) == "F"
		o["l" .. key] = ease((-low - 0.12) / 0.6)
		o["k" .. key] = V3(0.3 * max(0, low), 0, (if front then -0.5 else 0.35) * max(0, low))
	end
end
Beast.trick = { long = LONG, sound = 0.14, event = "big" }
local SPRAY: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.7, life = 0.6, speed = 17, spread = 24, gravity = 46 }
local DRIFT: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.3, life = 0.55, speed = 44, spread = 6, gravity = 3, smoke = true, glow = 0 }
local SHARD: Make.Burst = { color = Color3.fromHex("FF86EE"), color2 = Color3.fromHex("69DBA0"), size = 0.35, life = 0.6, speed = 12, spread = 40, gravity = 22 }
local function flopped(t: number): number -- плюхнулся: седок оседает
	return hill(t, JIBE + 0.26, JIBE + 0.34, JIBE + 0.36, JIBE + 0.55) + hill(t, SLAM + 0.26, SLAM + 0.34, SLAM + 0.36, SLAM + 0.6)
end
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local own, base: CFrame, o = b.own, one.at, b.o
	local way = -(own.view or 1)
	if u < 0.03 then
		own.lit = 0
	end
	local first, two = heel(t)
	local both, side = max(first, two), first - two
	-- 1 порыв, 2…13 борозды, 14 плюх, 15 второй порыв, 16…27 борозды, 28 встал.
	local n = if t < GUST then 0 elseif t < GUST + 0.2 then 1 elseif t < JIBE - 0.1 then 2 + math.floor((t - GUST - 0.2) / 0.1) elseif t < JIBE + 0.04 then 13 elseif t < BACK then 14 elseif t < BACK + 0.2 then 15 elseif t < SLAM - 0.15 then 16 + math.floor((t - BACK - 0.2) / 0.1) elseif t < SLAM then 27 else 28
	if n > own.lit then
		own.lit = n
		local go = way * (if n < 14 then 1 else -1) -- куда несёт
		if n == 1 or n == 15 then
			for m = -1, 1 do
				Fx.burst(base * CF(-go * 15, 2.5 + 2 * abs(m), 4 * m) * A(0, 0, -go * 1.5), 7, DRIFT)
			end
			tools.hear(base.Position, "whoosh", if n == 1 then 0.8 else 0.95, 0.9)
			Kit.hit(b, -1.5 * b.s)
		elseif n == 14 or n == 28 then
			local at = base * CF((o.x or 0) * b.s, 0.25, (o.z or 0) * b.s)
			for m = 0, 5 do
				Fx.burst(at * A(0, m * pi / 3, 0) * CF(0, 0, -2.6) * A(-0.9, 0, 0), if n == 28 then 5 else 3, SPRAY)
			end
			tools.puff(at.Position, if n == 28 then 1.8 else 1.2)
			tools.hear(base.Position, "land", 0.85, 0.9)
			tools.hear(base.Position, "glass", if n == 28 then 1.15 else 1.35, 0.5)
			Kit.hit(b, 2.5 * b.s)
			if n == 28 then
				Fx.burst(base * CF(mast(b, 5, 0)), 10, SHARD)
			end
		elseif n ~= 13 and n ~= 27 then
			for _, l in b.legs do
				if l.side * go > 0 then
					Fx.burst(CF(l.ankle * V3(1, 0, 1) + V3(0, base.Y + 0.2, 0)) * base.Rotation * A(0, 0, -go * 0.9), 3, SPRAY)
				end
			end
			if n % 3 == 0 then
				tools.hear(base.Position, "snow_shake", 1.15, 0.45)
			end
		end
	end
	-- Седок верхом: слушает ветер; свешивается против крена и тянет мачту на себя; на перемене подскакивает в седле и падает на другой борт; второй раз одной рукой машет за бортом; в конце хлопает себя по колену.
	local w = windward(t) * way
	local lean = (if two > first then 1.1 else 0.95) * both * (0.85 + 0.15 * sin(t * 7.3 - 0.8))
	local hop = hill(t, JIBE + 0.02, JIBE + 0.14, JIBE + 0.16, JIBE + 0.3) + 0.8 * hill(t, SLAM + 0.02, SLAM + 0.14, SLAM + 0.16, SLAM + 0.3)
	s.hip += V3(0, 0.45 * hop, 0)
	s.lean += V3(0.1 * hop, w * 0.15 * both, w * 0.5 * lean)
	s.back += V3(-0.12 * both + 0.2 * flopped(t), w * 0.15 * both, w * 0.3 * lean)
	own.hold -= 0.5 * both
	local glad, sniff = hill(t, SLAM + 0.15, SLAM + 0.35, LONG - 0.3, LONG), hill(t, 0.1, 0.3, 0.55, 0.8)
	s.look += V3(-way * 0.5 * sniff + way * 0.3 * side, 0.2 * sniff - 0.1 * both, -w * 0.35 * lean) - V3(w * 0.5 * both, 0, 0)
	local wag = sin(t * 11)
	local free = hill(t, BACK + 0.35, BACK + 0.6, SLAM - 0.35, SLAM - 0.1)
	local key = if way > 0 then "rh" else "lh" -- второй борт: наружная рука
	hands[key] = { free = free }
	;(s :: any)[key] = (s :: any)[key]:Lerp(V3(1.55, 0.55 + 0.3 * wag, 0.3), free)
	s.back += V3(-0.1 * glad, 0, 0.04 * glad * wag)
end

---------------------------------------------------------------------------
-- Посадка: трап и мачта
---------------------------------------------------------------------------
local X0, Z0 = 2.5, 10.2 -- где стоит игрок: сбоку от хвоста, studs
local STEP1, STEP2, SAT = 0.42, 0.72, 1.3 -- на хвосте, на крупе, обкрутился и встал
function Beast.berth(one: any): CFrame
	local side, g = one.side, grow(one)
	return (CF(side * X0 * g, 0, Z0 * g) * A(0, side * 0.3, 0)):Inverse()
end
function P.board(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = i.own.board or 0, i.own.side or -1
	breathe(o, i.t)
	-- Осел на круп, хвост трапом, косится назад; принял вес, проводил взглядом, поднялся и хлопнул парусом.
	local down = ease((t + 0.34) / 0.4) * (1 - ease((t - 1.05) / 0.5)) -- не раньше, чем встали задние
	local sag = hill(t, STEP1 - 0.03, STEP1 + 0.08, STEP1 + 0.1, STEP1 + 0.3) + 0.7 * hill(t, STEP2 - 0.03, STEP2 + 0.08, STEP2 + 0.1, STEP2 + 0.35) + 0.6 * hill(t, SAT - 0.03, SAT + 0.08, SAT + 0.1, SAT + 0.4)
	local snap = hill(t, SAT - 0.05, SAT + 0.1, SAT + 0.15, 1.9)
	o.y -= 0.42 * down + 0.1 * sag
	o.pitch = 0.13 * down
	o.look = side * keys({ { -0.35, 0 }, { -0.05, -1.05 }, { 0.5, -1.05 }, { 0.95, -0.5 }, { 1.5, 0 } }, t)
	o.tilt = -side * 0.12 * down
	o.neck = 0.12 * down
	o.jaw += 0.2 * sag
	o.sway = -side * 0.1 * down + side * 0.28 * hill(t, STEP2 + 0.02, 0.98, 1.02, SAT + 0.3) -- мачту тянут за собой
	o.rip, o.ph = 0.03 + 0.12 * snap, if snap > 0.01 then t * 24 else o.ph
	o.fold = 1 + 0.1 * down - 0.15 * snap
	o.Tail, o.Tail2, o.Tail3 = V3(0.1 + 0.05 * down - 0.05 * sag, 0.2 + side * 0.12 * down, 0), V3(0, 0.45 + side * 0.1 * down, 0), V3(0, 0.3, 0)
end
Beast.board = { view = 1.2, long = 1.75, root = 0.5, free = 1.45, sat = SAT, weight = 2.5, pose = function(one: any, t: number): (string?, number)
	one.body.own.board, one.body.own.side = t, one.side
	return if t < 1.68 then "board" else nil, if t < 1.68 then 0.4 else 0.3
end }
local DIG = 0.4
function Beast.arrive(one: any, base: CFrame, dt: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local left = one.gap - t
	local want: string?, swift = nil, 0.18
	b.own.side = one.side
	local w = one.way
	if w and abs(w.turn) > 2.6 then
		w.turn = if abs(w.turn) > 3.6 then w.turn - TAU * (if w.turn > 0 then 1 else -1) else w.turn -- доворачивает короткой стороной и начинает сразу
		w.out, w.late = 0, 0
	end
	if not one.hits.dig then -- и не крутится на месте: не быстрее 3,8 рад/с
		local _, yaw = base:ToEulerAnglesYXZ()
		local off = (yaw - (one.face or yaw) + pi) % TAU - pi
		one.face = (one.face or yaw) + clamp(off, -3.8 * dt, 3.8 * dt)
		base = CF(base.Position) * A(0, one.face, 0)
	end
	if one.hits.dig then
		local p = one.start.Position
		local w = if t < DIG then ease(t / DIG) else 1 - ease((t - DIG) / 0.3)
		tools.mound(one, p, w, if t < DIG then w * sin(t * 46) else 0, 1.1)
		if t > DIG and not one.hits.out then
			one.hits.out = true
			tools.blast(p)
		end
		local j = (t - DIG) / 0.5
		if j < 1 then
			b.own.leap = clamp(0.1 + 0.9 * j, 0, 1)
			base *= CF(0, -10.5 * grow(one) * (1 - ease((j + 0.08) / 0.42)) + 2 * max(0, sin(pi * clamp((j - 0.1) / 0.9, 0, 1))), 0)
			want, swift = "air", 0.05
			b.own.dug = j < 0.45
		elseif not one.hits.down then
			one.hits.down = true
			Kit.hit(b, 4 * b.s)
			tools.puff(base.Position, 1.4)
			tools.hear(base.Position, "land", 0.9, 0.8)
		end
	end
	if left < 0.46 and want == nil then
		b.own.board = -left
		want, swift = "board", 0.3
	end
	return base, want, swift
end
function Beast.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s, how = Saddle.call(one, t, left + 0.35, at)
	how.reach = 0
	return s, how
end
local function spine(one: any, bone: string, p: Vector3): Vector3 -- точка на хвосте для левой стороны, там, где она сейчас
	local b = one.body
	local r = Kit.bone(b, bone) * (V3(-one.side * p.X, p.Y, p.Z) * b.s - b.homes[bone])
	return V3(-one.side * r.X, r.Y, r.Z)
end
local function pole(one: any, n: number): Vector3 -- мачта для левой стороны
	local m = mast(one.body, n, 0)
	return V3(-one.side * m.X, m.Y, m.Z)
end
function Beast.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, g = one.body, one.doll.k, grow(one)
	local ride = Beast.sit(one)
	if one.side > 0 then
		ride = Stance.flip(ride)
	end
	local function v(p: Vector3): Vector3
		return p / k
	end
	local function l(p: Vector3): Vector3
		return V3(-p.X, p.Y, p.Z) / k
	end
	local yaw = -0.3
	local G = V3(-X0, 0, Z0) * g
	local stiff = not one.doll.d.knees
	local dip = if stiff then 0.12 else 0.5
	local on1, on2 = spine(one, "Tail", V3(-0.45, 3.85, 4.9)), spine(one, "Body", V3(-1.1, 4.12, 2.5))
	local m = pole(one, hold(b))
	local seat = ride.hip * k
	local h2 = on2.Y -- высота палубы
	local S: any = {
		hip = { { 0, v(G) }, { 0.13, v(G + V3(0, -dip * k, -0.1)) }, { 0.29, v(G:Lerp(on1, 0.5) + V3(0, 1.1, 0)) }, { STEP1, v(on1 + V3(-0.1, -0.35 * k, 0.5)) }, { STEP1 + 0.1, v(on1 + V3(-0.1, -0.3 * k, 0)) }, { STEP2, v(on2 + V3(-0.25, -0.2 * k, 0.45)) }, { 0.92, v(on2:Lerp(seat, 0.45) + V3(0, 0.35, 0.1)) }, { 1.1, v(V3(seat.X, h2 - 0.7 * k, seat.Z + 0.1)) }, { SAT, ride.hip } },
		lean = { { 0, V3(0, yaw, 0) }, { 0.13, V3(0.3, yaw, 0) }, { 0.3, V3(0.15, yaw, 0) }, { STEP1, V3(0.35, yaw, 0) }, { STEP2, V3(0.1, yaw - 0.2, 0) }, { 0.92, V3(0.1, -0.1, -0.2) }, { 1.1, V3(0.05, 0.05, -0.08) }, { SAT, ride.lean } },
		back = { { 0, Vector3.zero }, { 0.13, V3(0.35, 0, 0) }, { STEP1, V3(0.3, 0, 0.1) }, { STEP2, V3(0.25, -0.1, -0.1) }, { 1.08, V3(0.1, 0.1, 0.1) }, { SAT, ride.back } },
		look = { { 0, V3(yaw, 0.1, 0) }, { STEP1, V3(yaw, -0.2, 0) }, { STEP2, V3(-0.3, 0, 0) }, { 1.08, V3(0.2, 0.1, 0) }, { SAT, ride.look } },
		rf = { { 0, v(G + V3(0.45, 0, -0.05)) }, { 0.15, v(G + V3(0.45, 0, -0.05)) }, { 0.27, v(G:Lerp(on1, 0.4) + V3(0.2, 2, 0)) }, { STEP1, v(on1) }, { STEP2 - 0.08, v(on1) }, { 0.86, v(on1 + V3(0.6, 1.9, 0.3)) }, { 1, v(V3(1.5, h2 + 1.2, seat.Z + 0.9)) }, { 1.16, v(ride.rf * k + V3(0.5, 1, 0.2)) }, { SAT, ride.rf } },
		lf = { { 0, l(G + V3(-0.45, 0, 0.05)) }, { 0.2, l(G + V3(-0.45, 0, 0.05)) }, { 0.34, l(G:Lerp(on1, 0.5) + V3(-0.4, 1.6, 0)) }, { STEP2 - 0.14, l(on1:Lerp(on2, 0.6) + V3(-0.3, 1.1, 0.3)) }, { STEP2, l(on2) }, { 0.98, l(on2) }, { 1.14, l(on2:Lerp(V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k, 0.5) + V3(-0.35, 0.1, 0)) }, { SAT, ride.lf } },
		lt = { { 0, V3(yaw + 0.1, 0, 0) }, { STEP2, V3(0.1, 0.1, 0) }, { SAT, ride.lt } },
		rt = { { 0, V3(0.1 - yaw, 0, 0) }, { STEP1, V3(0.2, 0.1, 0) }, { SAT, ride.rt } },
		lh = { { 0, V3(0.3, -1.6, 0) }, { 0.13, V3(0.5, -1.3, 0.8) }, { 0.3, V3(0.9, 0.5, -0.6) }, { STEP1, V3(1.2, 0.1, -0.3) }, { STEP2, V3(0.9, 0.3, -0.4) }, { 1, V3(1.3, 0.2, 0.3) }, { SAT, ride.lh } },
		rh = { { 0, V3(0.3, -1.6, 0) }, { 0.13, V3(0.5, -1.3, 0.8) }, { 0.3, V3(0.9, 0.7, -0.6) }, { STEP1, V3(1.1, 0.3, 0) }, { STEP2, V3(0.5, 0, -1.4) }, { SAT, ride.rh } },
	}
	local s = if t < SAT then Stance.play(S, t, ride) else ride
	if t >= SAT - 0.02 then
		local sag = hill(t, SAT - 0.02, SAT + 0.1, SAT + 0.13, SAT + 0.4)
		if not stiff then
			s.hip -= V3(0, 0.4 * sag, 0)
		end
		s.back += V3(0.2 * sag, 0, 0)
	end
	for n, at in { STEP1, STEP2, SAT } do
		if t > at and not one.hits["s" .. n] then
			one.hits["s" .. n] = true
			Kit.hit(b, 1.6 * b.s)
			tools.hear(one.goal.Position, if n == 3 then "land" else "step", 1.2 + 0.1 * n, 0.45)
		end
	end
	local o: any = { step = true }
	local function palm(n: number): Vector3
		return mast(b, hold(b) + 0.35 * n, n)
	end
	local right, left = ease((t - STEP2 + 0.14) / 0.14), ease((t - SAT + 0.16) / 0.16)
	o.rh, o.lh = { at = palm(1), n = V3(0.3, 0.3, 0.9), w = right }, { at = palm(-1), n = V3(-0.3, 0.3, 0.9), w = left }
	return s, o
end

---------------------------------------------------------------------------
-- Сход: гик за борт
---------------------------------------------------------------------------
local QUICK = 1.28 / 1.13 -- запись на 1,28 с, управление отдаётся раньше 1,2
function P.ramp(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = (i.own.ramp or 0) * QUICK, i.own.side or -1
	breathe(o, i.t)
	local tip = hill(t, 0.08, 0.5, 0.58, 0.9)
	o.y -= 0.45 * tip
	o.roll = -side * 0.2 * tip
	o.x = side * 0.3 * tip
	o.sway = -side * 1.05 * tip -- парус уносит седока за борт и отпускает
	o.fold = 1 + 0.05 * tip
	local back = hill(t, 0.62, 0.8, 0.84, 1.28)
	o.rip, o.ph = 0.025 + 0.12 * back, if back > 0.01 then t * 24 else o.ph
	o.look = side * keys({ { 0, 0 }, { 0.4, -0.5 }, { 0.8, -0.9 }, { 1.28, -0.9 } }, t)
	o.jaw += 0.2 * tip
	tail(o, 0, side * 0.3 * tip)
end
Beast.leave = { long = 1.13, off = 0.4, feet = 0.74, pose = function(one: any, t: number): (string?, number)
	one.body.own.ramp, one.body.own.side = t, one.side
	return "ramp", 0.2
end }
local AWAY, ASIDE = 6.3, 3.8
function Beast.spot(one: any): CFrame
	return CF(one.side * min(AWAY * max(0.85, grow(one)), (one.free or 99) - 1), 0, ASIDE * grow(one)) * A(0, one.side * 1.1, 0)
end
function Beast.slide(one: any, t: number): (Stance.Spec, any)
	t *= QUICK
	local b, k, g = one.body, one.doll.k, grow(one)
	local ride = Beast.sit(one)
	if one.side > 0 then
		ride = Stance.flip(ride)
	end
	local function v(p: Vector3): Vector3
		return p / k
	end
	local function l(p: Vector3): Vector3
		return V3(-p.X, p.Y, p.Z) / k
	end
	local yaw = -1.1 -- лицом к зверю
	local X, Z = -min(AWAY * max(0.85, g), (one.free or 99) - 1), ASIDE * g
	local f = A(0, yaw, 0)
	local r0, l0 = V3(X, 0, Z) + f * V3(0.45, 0, 0), V3(X, 0, Z) + f * V3(-0.45, 0, 0)
	local m = pole(one, hold(b))
	local y = ride.hip.Y * k + 1.7 * k -- высота стоп, когда привстал
	local S: any = {
		hip = { { 0, ride.hip }, { 0.14, v(ride.hip * k + V3(-0.25, 0.5, 0)) }, { 0.32, v(V3(-2, y + 0.3, m.Z + 1.5)) }, { 0.48, v(V3(-3.9 * max(0.9, g), y - 0.4, Z + 0.6)) }, { 0.62, v(V3(X + 0.9, 2, Z + 0.1)) }, { 0.76, v(V3(X + 0.1, 0.1, Z)) }, { 0.9, v(V3(X, -0.6, Z)) }, { 1, v(V3(X, -0.58, Z)) }, { 1.28, v(V3(X, 0, Z)) } },
		lean = { { 0, ride.lean }, { 0.16, V3(0.05, 0.15, -0.15) }, { 0.34, V3(-0.15, -0.2, -0.35) }, { 0.5, V3(-0.25, -0.8, -0.1) }, { 0.66, V3(0.05, yaw, 0) }, { 0.9, V3(0.25, yaw, 0) }, { 1.28, V3(0, yaw, 0) } },
		back = { { 0, ride.back }, { 0.3, V3(0.1, 0, -0.1) }, { 0.6, V3(0.05, 0, 0) }, { 0.94, V3(0.35, 0, 0) }, { 1.28, Vector3.zero } },
		look = { { 0, ride.look }, { 0.2, V3(0.6, -0.2, 0) }, { 0.5, V3(-0.4, -0.3, 0) }, { 0.8, V3(yaw, -0.1, 0) }, { 1.28, V3(yaw, 0.1, 0) } },
		lf = { { 0, ride.lf }, { 0.16, l(V3(-ride.lf.X * k - 0.4, ride.lf.Y * k + 0.3, ride.lf.Z * k)) }, { 0.34, l(V3(-3.2, y - 0.6, m.Z + 0.6)) }, { 0.5, l(V3(-5 * max(0.9, g), y - 1.3, Z + 0.3)) }, { 0.64, l(l0 + V3(0.2, 1.1, 0)) }, { 0.75, l(l0 + V3(0, 0.1, 0)) }, { 0.8, l(l0), hold = true }, { 1.28, l(l0) } },
		rf = { { 0, ride.rf }, { 0.1, ride.rf }, { 0.24, v(V3(0.9, y + 0.7, m.Z + 1.6)) }, { 0.38, v(V3(-1.2, y + 0.5, m.Z + 1.9)) }, { 0.52, v(V3(-3.6 * max(0.9, g), y - 0.8, Z + 1.4)) }, { 0.66, v(r0 + V3(0.3, 1.1, 0.2)) }, { 0.77, v(r0 + V3(0, 0.1, 0)) }, { 0.82, v(r0), hold = true }, { 1.28, v(r0) } },
		lt = { { 0, ride.lt }, { 0.55, V3(yaw + 0.1, 0.25, 0) }, { 0.8, V3(yaw + 0.1, 0, 0) }, { 1.28, V3(yaw + 0.1, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.55, V3(-yaw + 0.1, 0.25, 0) }, { 0.8, V3(-yaw + 0.1, 0, 0) }, { 1.28, V3(-yaw + 0.1, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.5, V3(0.6, 0.9, -0.9) }, { 0.76, V3(1, 0.3, -0.4) }, { 1, V3(0.6, -1, -0.5) }, { 1.28, V3(0.3, -1.7, 0) } },
		rh = { { 0, ride.rh }, { 0.5, V3(0.6, 0.9, -0.9) }, { 0.76, V3(1, 0.3, -0.4) }, { 1, V3(0.6, -1, -0.5) }, { 1.28, V3(0.3, -1.7, 0) } },
	}
	local s = Stance.play(S, t, ride)
	local o: any = { step = true }
	o.lh = { at = mast(b, hold(b) - 0.35, -1), n = V3(-0.3, 0.3, 0.9), w = 1 - ease((t - 0.5) / 0.14) }
	o.rh = { at = mast(b, hold(b) + 0.35, 1), n = V3(0.3, 0.3, 0.9), w = 1 - ease((t - 0.46) / 0.14) }
	return s, o
end

---------------------------------------------------------------------------
-- Прощание: приспускает парус перед седоком, как флаг, дважды, кланяется; разворачивается, убегает и ныряет в сугроб
---------------------------------------------------------------------------
function P.bye(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = i.own.bid or 0, i.own.side or -1
	breathe(o, i.t)
	local one, two = hill(t, 0.05, 0.38, 0.42, 0.68), hill(t, 0.56, 0.84, 0.88, 1.2)
	local both = one + 0.8 * two
	o.y -= 0.18 * both
	o.roll -= side * 0.07 * both
	o.look = side * -0.75 * hill(t, 0, 0.3, 0.95, 1.25)
	o.neck, o.nose = 0.12 * one - 0.2 * two, 0.08 * one - 0.1 * two
	o.jaw += 0.4 * one
	o.sway = -side * 0.55 * both -- парус ложится к седоку
	o.fold = 1 - 0.1 * both
	o.rip, o.ph = 0.03 + 0.06 * hill(t, 0.4, 0.55, 0.6, 1.1), t * 20
	tail(o, 0, 0.5 * sin(t * 7) * min(1, both + 0.3))
end
function Beast.depart(s: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = s.body
	local look, own, t = b.look, b.own, s.t
	own.bid = t
	own.away = -s.side * hill(t, 0.7, 1.3, 1.75, 2.3)
	local go = t - 1.1
	if go <= 0 then
		return s.at, "bye", 0.22, false
	end
	s.v = min(look.run * (if abs(s.turn) > 0.8 then 0.25 else 0.85), s.v + 32 * dt)
	local curve = clamp(s.turn * 6, -3.8, 3.8) * ease((go - 0.5) / 0.35) * dt -- сначала прямо: хвост не должен задеть игрока
	s.turn -= curve
	s.at = s.at * A(0, curve, 0) * CF(0, 0, -s.v * dt)
	local dive = clamp((go - 1.15) / 0.62, 0, 1)
	if dive <= 0 then
		return s.at, nil, 0.25, false
	end
	local G = grow(b)
	own.leap = 0.1 + 0.6 * dive
	if dive > 0.5 and not s.dug then
		s.dug = true
		tools.blast((s.at * CF(0, 0, -5 * G)).Position)
		tools.puff((s.at * CF(0, 0, -5 * G)).Position, 1.6)
	end
	return s.at * CF(0, (2.4 * sin(pi * min(1, dive * 1.5)) - 19 * max(0, dive - 0.45) ^ 1.3 * 2) * G, 0) * A(-1.3 * ease((dive - 0.15) / 0.5), 0, 0), "air", 0.12, dive >= 1
end
function Beast.thud(one: any, power: number, tools: any)
	local base: CFrame = one.at
	for n = 0, 5 do
		Fx.burst(base * A(0, n * pi / 3, 0) * CF(0, 0.3, -2.4) * A(-0.8, 0, 0), 2 + math.floor(3 * power), KICK)
	end
	tools.puff(base.Position + V3(0, 0.2, 0), 0.9 + 0.7 * power)
end

function Beast.footfall(b: Kit.Body, _: string, at: Vector3, _: number, tools: any)
	local fast = clamp(b.info.speed / b.look.run, 0, 1)
	if fast > 0.5 then
		local base = b.base :: CFrame
		Fx.burst(CF(at + V3(0, 0.25, 0)) * base.Rotation * A(0.7, 0, 0), 1 + math.floor(3 * fast), KICK)
	end
	local _ = tools
end

return Beast :: Kit.Look
