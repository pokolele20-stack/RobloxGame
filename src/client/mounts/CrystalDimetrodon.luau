--!strict
-- Кристальный диметродон. Характер: парусник. Парус на спине сложен веером к голове, седок стоит на крупе, как рулевой на корме, и держится за последний луч, как за мачту. Главный миг: порыв ветра кладёт зверя на два борта по очереди, он скользит на двух лапах, а седок висит за бортом.
-- Как ходили диметродоны (Hopson 2015, следы Dimetropus): бёдра расставлены, но следы узкие, брюхо и хвост не волочатся; шаг с диагональной связкой, спина ходит змейкой, хвост в противоход. Быстро: рысь накрест, задняя толкает до прямой ноги.
-- Посадка: хвост опущен трапом; игрок вбегает по хвосту на круп, хватается за мачту и обкручивается вокруг неё на место. Сход: парус, как гик, выносит его за борт и опускает на снег.
-- Числа в мерках и радианах модели (assets/models/crystal_dimetrodon.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Sea = require(script.Parent.Sea)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.sqrt
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease

local Beast: any = {
	height = 8.9, loft = 0.2, run = 32, nose = 6, zoom = 26, bounce = 13, start = 0.3, wide = 2.9, turn = 0.95, print = 0.75, track = "claw", room = 12, spring = 1, soak = 0.5, touch = 0.05, close = 0.9, bye = true, fidget = true, bow = 0.6, off = 9,
	hinge = V3(0, 3.3, 1), seat = V3(0, 4.3, 2.85), hang = V3(0.72, 0, 0), grip = { V3(0.16, 6.4, 3) },
	lay = { { "Tail2", "Tail3", 0.5 }, { "Tail3" } },
	legs = { LegFL = { tip = 1.5, heel = 0.3 }, LegFR = { tip = 1.5, heel = 0.3 }, LegBL = { tip = 1.8, heel = 0.25 }, LegBR = { tip = 1.8, heel = 0.25 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.45 + 0.13 * v end, duty = 0.66, high = { F = 0.6, B = 0.6 }, curl = { F = 0.5, B = 0.5 }, off = { LegBL = 0, LegFL = 0.4, LegBR = 0.5, LegFR = 0.9 }, hit = 0.25 } },
		{ name = "trot", gait = { from = 7.5, rate = function(v) return 1.1 + 0.07 * v end, duty = 0.45, high = { F = 0.9, B = 0.8 }, curl = { F = 0.7, B = 0.7 }, off = { LegBL = 0, LegFR = 0.02, LegBR = 0.5, LegFL = 0.52 }, hit = 0.4 } },
		{ name = "dash", gait = { from = 19, rate = function(v) return 1.45 + 0.052 * v end, duty = 0.36, high = { F = 1.1, B = 1 }, curl = { F = 0.8, B = 0.8 }, off = { LegBL = 0, LegFR = 0.03, LegBR = 0.5, LegFL = 0.53 }, hit = 0.55 } },
	},
	stride = {
		walk = { B = { roll0 = 0.0498, flat = 0.508, from = 0.186, sl = 0.371, ext = 0.92, swing = { { -0.1, V3(0.237, -1.35, 2.13) }, { 0, V3(0.466, -1.7, 2.5) }, { 0.296, V3(0.556, -1.17, 2.21) }, { 0.452, V3(0.557, -1.12, 1.78) }, { 0.71, V3(0.137, -2.01, 0.922) }, { 0.91, V3(-0.374, -2.27, 0.0715) }, { 1, V3(0.0498, -2.25, -6.59e-05) }, { 1.1, V3(-0.374, -2.19, 0.393) } } }, F = { roll0 = 0.05, flat = 0.384, from = 0.15, sl = 0.0318, ext = 0.92, swing = { { -0.1, V3(1.06, -2.12, 2.43) }, { 0, V3(0.746, -2.38, 2.19) }, { 0.151, V3(1.23, -1.98, 2.57) }, { 0.485, V3(1.58, -1.78, 1.96) }, { 0.631, V3(0.934, -2.2, 1.12) }, { 0.91, V3(0.0692, -2.31, 0.224) }, { 1, V3(0.05, -3.06, 2.87e-05) }, { 1.1, V3(0.0682, -2.3, 0.567) } } } },
		trot = { B = { roll0 = 0.0472, flat = 0.519, from = 0.15, sl = 0.284, ext = 0.921, swing = { { -0.1, V3(0.321, -1.77, 2.2) }, { 0, V3(0.396, -1.7, 2.5) }, { 0.125, V3(0.635, -1.31, 2.48) }, { 0.439, V3(1.02, -0.892, 1.73) }, { 0.795, V3(0.257, -1.76, 0.778) }, { 0.91, V3(-0.413, -1.16, -0.0975) }, { 1, V3(0.0472, -2.18, -0.000116) }, { 1.1, V3(-0.414, -1.16, 0.64) } } }, F = { roll0 = 0.05, flat = 0.397, from = 0.153, sl = 0.106, ext = 0.922, swing = { { -0.1, V3(1.09, -2.12, 2.44) }, { 0, V3(0.638, -2.35, 2.23) }, { 0.213, V3(1.58, -1.74, 2.82) }, { 0.447, V3(1.67, -1.89, 1.99) }, { 0.774, V3(0.426, -1.98, 0.615) }, { 0.91, V3(0.0438, -2.04, 0.933) }, { 1, V3(0.05, -3.03, 0.000136) }, { 1.1, V3(0.0416, -2.25, 1.66) } } } },
		dash = { B = { roll0 = 0.0308, flat = 0.598, from = 0.15, sl = 0.174, ext = 0.921, swing = { { -0.1, V3(0.451, -1.51, 2.42) }, { 0, V3(0.517, -1.52, 2.61) }, { 0.1, V3(0.906, -0.847, 2.74) }, { 0.464, V3(1.17, -0.996, 1.84) }, { 0.74, V3(0.4, -1.65, 0.892) }, { 0.91, V3(-0.752, -1.63, -0.119) }, { 1, V3(0.0308, -2.13, 9.02e-05) }, { 1.1, V3(-0.752, -1.75, 1.07) } } }, F = { roll0 = 0.05, flat = 0.6, from = 0.15, sl = 0.0846, ext = 0.921, swing = { { -0.1, V3(0.503, -2.73, 1.47) }, { 0, V3(0.753, -2.15, 2.42) }, { 0.355, V3(1.64, -1.73, 2.25) }, { 0.517, V3(1.6, -1.92, 1.56) }, { 0.791, V3(0.457, -1.92, 0.349) }, { 0.91, V3(-0.0975, -2.11, -0.254) }, { 1, V3(0.05, -2.97, -0.00404) }, { 1.1, V3(-0.0989, -2.48, 0.928) } } } },
	},
	soft = { Tail = { 3.2, 0.5, 0.12 }, Tail2 = { 2.6, 0.42, 0.25 }, Tail3 = { 2.4, 0.4, 0.35 }, SailA = { 3.4, 0.3, 0.05 }, SailB = { 3, 0.28, 0.06 }, SailC = { 3.2, 0.5, 0.03 }, Jaw = { 4, 0.6, 0.08 } },
	poses = {},
}
local P = Beast.poses
local SIDES: { [string]: number } = { FL = -1, FR = 1, BL = -1, BR = 1 }
local function grow(one: any): number -- числа в studs сняты при росте 8,9, рост зависит от уровня питомца
	return one.look.height / 8.9
end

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
local function deck(b: any, side: number): Vector3 -- куда встаёт ступня: плечи хвоста по обе стороны от мачты
	return Kit.bone(b, "Body") * (V3(0.72 * side, 4.3, 2.85) * b.s - b.homes.Body)
end
local function hold(b: any): number -- на какой высоте берётся за мачту: на уровне груди
	return b.own.hold or 2.2
end
function Beast.rest(b: Kit.Body, side: number): Vector3
	return mast(b, hold(b) + 0.35 * side, side)
end
function Beast.chair(b: any): CFrame
	return CF((deck(b, -1) + deck(b, 1)) / 2) * b.body.Rotation
end
function Beast.tall(one: any): number
	return 4.3 * one.body.s + 2
end

---------------------------------------------------------------------------
-- Рулевой: стоит на полусогнутых, колени съедают ход зверя, корпус откинут, руки на мачте
---------------------------------------------------------------------------
function Beast.sit(one: any): Stance.Spec
	local b, k = one.body, one.doll.k
	local i, p = b.info, b.phase
	local fast = ease(clamp(i.speed / one.look.run, 0, 1))
	local stiff = not one.doll.d.knees
	local l, r = deck(b, -1), deck(b, 1)
	b.own.hold = clamp(1.95 + 1.3 * ((2.75 * k) / b.s - 2.2), 1.5, 4.3)
	local yaw = b.o.yaw or 0
	local face = A(0, yaw, 0)
	local mid = (l + r) / 2
	local air = one.air > 0
	local slow = Sea.soft(one, "deck", b.t, mid, if air then 60 else 9) -- палуба ходит, а голова плывёт ровно
	local give = if stiff then 0 else clamp(slow.Y - mid.Y, -0.3, 0.3)
	local toss = if air then 0.4 * hill(one.leap, 0.1, 0.3, 0.55, 0.95) else 0 -- на взлёте подошвы отрываются, держится руками
	local bend = (0.24 + 0.1 * fast + 0.9 * max(0, one.crouch) + 0.3 * one.rush) * k
	if stiff then
		bend = 0.1 * k
	end
	local _, _, rz = Kit.seat(b):ToEulerAnglesYXZ()
	local hike = clamp(-one.lean.Z, -0.5, 0.5) -- в повороте вешается внутрь
	local hip = mid + face * V3(-0.9 * hike, 0, 0.55 * k + 0.5 * one.rush + 0.12 * fast) + V3(0, toss - bend + give, 0)
	local s: Stance.Spec = {
		hip = hip / k,
		lean = V3(-0.1 - 0.16 * one.rush + one.lean.X * 0.4, yaw, one.lean.Z * 0.9 - rz * 0.35),
		back = V3(0.22 + 0.1 * fast + 0.2 * one.rush + one.drag.X * 0.7 + 0.5 * one.crouch - 0.05 * fast * wave(p, 0.3, 2), one.drag.Y, one.drag.Z * 0.7),
		look = V3(one.gaze + yaw, 0.02 + 0.04 * fast, -one.drag.Z * 0.5),
		lh = V3(0.3, -0.7, -1.2), rh = V3(0.3, -0.5, -1.2), lf = Vector3.zero, rf = Vector3.zero, lt = V3(0.45 + yaw, 0, 0), rt = V3(0.45 - yaw, 0, 0), tilt = Vector3.zero,
	}
	local up = V3(0, toss * 0.7, 0)
	s.lf, s.rf = V3(-(l + up).X, (l + up).Y, (l + up).Z) / k, (r + up) / k
	-- Грудь не входит в парус: отходит назад ровно на столько.
	local over = 0
	for n = 1, 5 do
		local q = face:Inverse() * (mast(b, n, 0) - s.hip * k)
		local h = q.Y / k - one.doll.d.stand / k
		if h > -0.6 and h < 2.9 then
			local front = -0.55 * k - max(0, h) * k * sin(s.lean.X) - max(0, h - 0.4) * k * sin(s.back.X)
			over = max(over, q.Z - front)
		end
	end
	over = Sea.soft(one, "room", b.t, V3(math.log(1 + math.exp(9 * over)) / 9, 0, 0), 40).X
	s.hip += face * V3(0, 0, over / k)
	s.lean -= V3(0.1 * min(over, 1.4), 0, 0)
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
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.11), V3(0, 0, 1.11), V3(0, 0, 1.65), V3(0, 0, 1.65)
end
function P.dash(o: Kit.Pose, p: number)
	P.trot(o, p)
	o.y = 0.3 + 0.17 * wave(p, 0.2, 2)
	o.pitch -= 0.01
	snake(o, p, 0.2, 0.3)
	o.neck, o.jaw = -0.16 + 0.08 * wave(p, 0.32, 2), 0.16 + 0.05 * wave(p, 0.3, 2)
	o.nose = 0.1
	o.fold = 1.06 -- ветер прижал
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.25), V3(0, 0, 1.25), V3(0, 0, 1.8), V3(0, 0, 1.8)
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
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b, k = u * LONG, one.body, one.doll.k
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
	-- Седок: слушает ветер; вывешивается за наветренный борт, руки вытянуты к мачте; на перемене перебегает; второй раз одной рукой машет за бортом; в конце выпрямляется и хлопает по мачте.
	local w = windward(t) * way
	local turn = Kit.bone(b, "Body").Rotation
	local function spot(edge: number): Vector3
		local on = w * edge
		local p = if on >= 0 then V3(0.72, 4.3, 2.85):Lerp(V3(1.05, 4.18, 2.5), on) else V3(0.72, 4.3, 2.85):Lerp(V3(-0.3, 4.42, 3.25), -on) + V3(0, 0.8 * sin(pi * -on), 0)
		return Kit.bone(b, "Body") * (V3(p.X * edge, p.Y, p.Z) * b.s - b.homes.Body)
	end
	local l, r = spot(-1), spot(1)
	local was = (V3(-s.lf.X, s.lf.Y, s.lf.Z) + s.rf) * k / 2
	local hike = both * (0.85 + 0.15 * sin(t * 7.3 - 0.8))
	local lean = (if two > first then 1.15 else 0.95) * hike
	local out = turn * V3(w * (-0.25 * lean) * k, -0.3 * lean * k, 0)
	s.hip += ((l + r) / 2 - was + out) / k
	s.lf, s.rf = V3(-l.X, l.Y, l.Z) / k, r / k
	s.lean += V3(0, w * 0.45 * both, w * 0.26 * lean)
	s.back += V3(-0.12 * both, w * 0.35 * both, -w * 0.2 * lean)
	-- Таз опускается, пока обе подошвы не достанут до спины.
	if one.doll.d.knees then
		local pelvis = A(0, s.lean.Y, 0) * A(-s.lean.X, 0, -s.lean.Z)
		local drop, leg = -9, one.doll.d.leg - 0.12
		for n, foot in { l, r } do
			local joint = s.hip + V3(0, one.doll.d.stand, 0) + pelvis * V3(0.5 * (2 * n - 3), one.doll.d.leg - one.doll.d.stand, 0) - foot / k
			local flat = V3(joint.X, 0, joint.Z).Magnitude
			drop = max(drop, joint.Y - math.sqrt(max(0.3, leg * leg - flat * flat)))
		end
		s.hip -= V3(0, math.log(1 + math.exp(6 * drop)) / 6 * both, 0)
	end
	own.hold -= 0.8 * hike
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
	local down = ease((t + 0.5) / 0.42) * (1 - ease((t - 1.05) / 0.5))
	local sag = hill(t, STEP1 - 0.03, STEP1 + 0.08, STEP1 + 0.1, STEP1 + 0.3) + 0.7 * hill(t, STEP2 - 0.03, STEP2 + 0.08, STEP2 + 0.1, STEP2 + 0.35) + 0.6 * hill(t, SAT - 0.03, SAT + 0.08, SAT + 0.1, SAT + 0.4)
	local snap = hill(t, SAT - 0.05, SAT + 0.1, SAT + 0.15, 1.9)
	o.y -= 0.75 * down + 0.1 * sag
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
function Beast.arrive(one: any, base: CFrame, _: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local left = one.gap - t
	local want: string?, swift = nil, 0.18
	b.own.side = one.side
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
	local out = m + V3(1.25, 0, 0.75) -- дуга вокруг мачты: справа сзади
	local h2 = on2.Y -- высота палубы
	local S: any = {
		hip = { { 0, v(G) }, { 0.13, v(G + V3(0, -dip * k, -0.1)) }, { 0.29, v(G:Lerp(on1, 0.5) + V3(0, 1.1, 0)) }, { STEP1, v(on1 + V3(-0.1, -0.35 * k, 0.5)) }, { STEP1 + 0.1, v(on1 + V3(-0.1, -0.3 * k, 0)) }, { STEP2, v(on2 + V3(-0.25, -0.2 * k, 0.45)) }, { 0.9, v(V3(m.X - 0.2, h2 + 0.3, m.Z + 1.25)) }, { 1.08, v(V3(out.X, h2 + 0.45, out.Z + 0.35)) }, { SAT, ride.hip } },
		lean = { { 0, V3(0, yaw, 0) }, { 0.13, V3(0.3, yaw, 0) }, { 0.3, V3(0.15, yaw, 0) }, { STEP1, V3(0.35, yaw, 0) }, { STEP2, V3(0.1, yaw - 0.2, 0) }, { 0.9, V3(-0.15, -0.1, 0.15) }, { 1.08, V3(-0.1, 0.55, 0.22) }, { SAT, ride.lean } },
		back = { { 0, Vector3.zero }, { 0.13, V3(0.35, 0, 0) }, { STEP1, V3(0.3, 0, 0.1) }, { STEP2, V3(0.25, -0.1, -0.1) }, { 1.08, V3(0.1, 0.1, 0.1) }, { SAT, ride.back } },
		look = { { 0, V3(yaw, 0.1, 0) }, { STEP1, V3(yaw, -0.2, 0) }, { STEP2, V3(-0.3, 0, 0) }, { 1.08, V3(0.2, 0.1, 0) }, { SAT, ride.look } },
		rf = { { 0, v(G + V3(0.45, 0, -0.05)) }, { 0.15, v(G + V3(0.45, 0, -0.05)) }, { 0.27, v(G:Lerp(on1, 0.4) + V3(0.2, 2, 0)) }, { STEP1, v(on1) }, { STEP2 - 0.08, v(on1) }, { 0.86, v(V3(m.X + 0.9, h2 + 0.5, m.Z + 2.4)) }, { 1.02, v(V3(m.X + 2.3, h2 + 0.9, m.Z + 1.2)) }, { 1.16, v(ride.rf * k + V3(0.9, 0.6, 0.1)) }, { SAT - 0.02, ride.rf } },
		lf = { { 0, l(G + V3(-0.45, 0, 0.05)) }, { 0.2, l(G + V3(-0.45, 0, 0.05)) }, { 0.34, l(G:Lerp(on1, 0.5) + V3(-0.4, 1.6, 0)) }, { STEP2 - 0.14, l(on1:Lerp(on2, 0.6) + V3(-0.3, 1.1, 0.3)) }, { STEP2, l(on2) }, { 0.98, l(on2) }, { 1.12, l(on2:Lerp(V3(-ride.lf.X * k, ride.lf.Y * k, ride.lf.Z * k), 0.5) + V3(0, 0.45, 0)) }, { SAT - 0.08, ride.lf } },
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
local AWAY, ASIDE = 6, 3.6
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
	local y = ride.hip.Y * k
	local S: any = {
		hip = { { 0, ride.hip }, { 0.14, v(ride.hip * k + V3(-0.3, -0.15, 0.1)) }, { 0.32, v(V3(-2, y + 0.5, m.Z + 0.9)) }, { 0.48, v(V3(-3.9 * max(0.9, g), y - 0.4, Z + 0.5)) }, { 0.62, v(V3(X + 0.9, 2, Z + 0.1)) }, { 0.76, v(V3(X + 0.1, 0.1, Z)) }, { 0.9, v(V3(X, -0.6, Z)) }, { 1, v(V3(X, -0.58, Z)) }, { 1.28, v(V3(X, 0, Z)) } },
		lean = { { 0, ride.lean }, { 0.16, V3(0.05, 0.15, -0.15) }, { 0.34, V3(-0.15, -0.2, -0.35) }, { 0.5, V3(-0.25, -0.8, -0.1) }, { 0.66, V3(0.05, yaw, 0) }, { 0.9, V3(0.25, yaw, 0) }, { 1.28, V3(0, yaw, 0) } },
		back = { { 0, ride.back }, { 0.3, V3(0.1, 0, -0.1) }, { 0.6, V3(0.05, 0, 0) }, { 0.94, V3(0.35, 0, 0) }, { 1.28, Vector3.zero } },
		look = { { 0, ride.look }, { 0.2, V3(0.6, -0.2, 0) }, { 0.5, V3(-0.4, -0.3, 0) }, { 0.8, V3(yaw, -0.1, 0) }, { 1.28, V3(yaw, 0.1, 0) } },
		lf = { { 0, ride.lf }, { 0.16, l(V3(-ride.lf.X * k - 0.3, ride.lf.Y * k + 0.4, ride.lf.Z * k)) }, { 0.34, l(V3(-3.2, y - 0.6, m.Z + 0.6)) }, { 0.5, l(V3(-5 * max(0.9, g), y - 1.3, Z + 0.3)) }, { 0.64, l(l0 + V3(0.2, 1.1, 0)) }, { 0.75, l(l0 + V3(0, 0.1, 0)) }, { 0.8, l(l0), hold = true }, { 1.28, l(l0) } },
		rf = { { 0, ride.rf }, { 0.16, ride.rf }, { 0.24, v(ride.rf * k + V3(-0.3, 0.7, 0.4)) }, { 0.38, v(V3(-1.2, y + 0.3, m.Z + 1.7)) }, { 0.52, v(V3(-3.6 * max(0.9, g), y - 0.8, Z + 1.4)) }, { 0.66, v(r0 + V3(0.3, 1.1, 0.2)) }, { 0.77, v(r0 + V3(0, 0.1, 0)) }, { 0.82, v(r0), hold = true }, { 1.28, v(r0) } },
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

local KICK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.55, life = 0.5, speed = 13, spread = 30, gravity = 58 }
function Beast.footfall(b: Kit.Body, _: string, at: Vector3, _: number, tools: any)
	local fast = clamp(b.info.speed / b.look.run, 0, 1)
	if fast > 0.5 then
		local base = b.base :: CFrame
		Fx.burst(CF(at + V3(0, 0.25, 0)) * base.Rotation * A(0.7, 0, 0), 1 + math.floor(3 * fast), KICK)
	end
	local _ = tools
end

return Beast :: Kit.Look
