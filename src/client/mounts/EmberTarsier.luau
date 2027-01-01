--!strict
-- Огненный долгопят. Характер: любопытный глазастый прыгун, ко всему тянется руками. Игрока берёт под мышки, разглядывает нос к носу и перекидывает себе на спину.
-- Главный миг: оборачивается на седока, как сова, получает щелчок по носу, ёрзает и выстреливает в небо свечой.
-- Как скачет на самом деле: кисти касаются одна за другой, спина складывается, задние ставятся снаружи и впереди кистей, толкают обе сразу; после толчка самый длинный полёт.
-- Модель стоит столбиком, а седок на ней едет как на лягушке: корпус лёг вперёд (LIE), руки опорные (Kit, bone и palm). Голову ставит plant: у лежащего корпуса шея Kit крутила бы её набок.
-- Числа в мерках модели (assets/models/ember_tarsier.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, clamp, abs, exp = math.sin, math.cos, math.pi, math.max, math.min, math.clamp, math.abs, math.exp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local LIE = -0.95 -- наклон корпуса под седлом: спина лежит ровно
local HAND: any = { at = V3(-0.95, 0.26, -1.35), pole = V3(-0.8, 0.15, 0.75), tip = 1.05, heel = 0.1,
	palm = CF(0, 0, 0, 0.9981, 0.0552, 0.0276, -0.0467, 0.3808, 0.9235, 0.0405, -0.923, 0.3827) }
local function hand(bone: string): any
	local h = table.clone(HAND)
	h.bone = bone
	return h
end
local Imp: any = {
	height = 10.6, run = 36, nose = 2.3, zoom = 18, bounce = 21, turn = 1, spring = 1.22, room = 8, bye = true, fidget = true, print = 0.4, track = "claw", settle = 0.22, loft = 0.12, touch = 0.05,
	hinge = V3(0, 1.41, 0.53), level = true, rake = -LIE, seat = V3(0, 1.702, 1.367), bow = 0.35, stoop = 0.08, wide = 2.6, hang = V3(2.1, -0.45, -0.6), toe = 0.12, peel = 0.12, firm = true, near = 0.95,
	pad = { { -0.3, 1.929, 1.118, 0.15 }, { 0, 1.975, 1.183, 0.15 }, { 0.3, 1.929, 1.118, 0.15 }, { -0.3, 1.813, 1.213, 0.15 }, { 0, 1.847, 1.262, 0.15 }, { 0.3, 1.813, 1.213, 0.15 }, { -0.3, 1.708, 1.325, 0.15 }, { 0, 1.725, 1.349, 0.15 }, { 0.3, 1.708, 1.325, 0.15 }, { -0.3, 1.592, 1.42, 0.15 }, { 0, 1.603, 1.437, 0.15 }, { 0.3, 1.592, 1.42, 0.15 } },
	legs = { LegFL = hand("ArmL"), LegFR = hand("ArmR"), LegBL = { tip = 1.9, heel = 0.05 }, LegBR = { tip = 1.9, heel = 0.05 } },
	gaits = {
		{ name = "creep", gait = { from = 0, rate = function(v) return 0.75 + 0.17 * v end, duty = 0.58, high = { F = 0.4, B = 0.15 }, curl = { F = 0.5, B = 0.5 }, off = { LegFL = 0.25, LegFR = 0.75, LegBL = 0, LegBR = 0.5 }, hit = 0.1 } },
		{ name = "bound", gait = { from = 9, rate = function(v) return 1.6 + 0.023 * v end, duty = 0.33, high = { F = 0.8, B = 0.9 }, curl = { F = 0.8, B = 1 }, off = { LegFL = 0, LegFR = 0.07, LegBL = 0.38, LegBR = 0.41 }, hit = 0.25 } },
	},
	stride = {
		creep = { B = { roll0 = 0.02, flat = 0.6, from = 0.346, sl = 1.2, ext = 0.857, swing = { { -0.1, V3(-0.327, -1.48, 1.75) }, { 0, V3(0.0128, -1.31, 2.19) }, { 0.193, V3(-0.0546, -0.992, 2.07) }, { 0.462, V3(-0.151, -1.14, 1.32) }, { 0.667, V3(-0.352, -1.43, 0.646) }, { 0.91, V3(-0.896, -1.63, 0.154) }, { 1, V3(0.02, -1.28, 0.023) }, { 1.1, V3(-0.896, -1.67, 0.463) } } }, F = { roll0 = 0.218, flat = 0.564, from = 0.15, sl = 0.272, ext = 0.928, swing = { { -0.1, V3(1.25, -0.59, 1.65) }, { 0, V3(1.06, -0.818, 1.53) }, { 0.189, V3(1.62, -0.451, 1.72) }, { 0.545, V3(1.01, -0.562, 1.64) }, { 0.689, V3(0.474, -1.08, 1.18) }, { 0.91, V3(-0.275, -1.12, 0.602) }, { 1, V3(0.218, -1.44, -0.00189) }, { 1.1, V3(-0.278, -1.09, 0.908) } } } },
		bound = { B = { roll0 = 0.02, flat = 0.6, from = 0.187, sl = 0.723, ext = 0.975, swing = { { -0.1, V3(-0.845, -1.46, 2.58) }, { 0, V3(0.875, -0.341, 2.89) }, { 0.149, V3(0.131, -0.931, 2.67) }, { 0.544, V3(0.00275, -0.648, 1.7) }, { 0.646, V3(-0.125, -0.84, 1.37) }, { 0.91, V3(-0.749, -1.46, 0.842) }, { 1, V3(0.02, -1.04, 0.27) }, { 1.1, V3(-0.749, -1.6, 2.26) } } }, F = { roll0 = 0.204, flat = 0.25, from = 0.421, sl = 0.461, ext = 0.975, swing = { { -0.1, V3(-0.18, -0.526, 1.55) }, { 0, V3(1.24, -0.39, 1.79) }, { 0.2, V3(1.93, -0.708, 1.52) }, { 0.467, V3(2.13, -1.06, 0.831) }, { 0.68, V3(0.844, -1.14, 0.125) }, { 0.91, V3(-0.183, -0.759, 0.186) }, { 1, V3(0.204, -1.34, -0.84) }, { 1.1, V3(-0.219, -0.226, 1.51) } } } },
	},
	soft = {
		EarL = { 3.4, 0.4, 0.1 }, EarR = { 3.3, 0.4, 0.1 },
		Tail = { 3, 0.6, 0.06 }, Tail2 = { 2.5, 0.5, 0.1 }, Tail3 = { 2.1, 0.42, 0.14 }, Tail4 = { 1.9, 0.36, 0.18 },
	},
	poses = {},
}
local P = Imp.poses
local EMBER: Make.Burst = { color = Color3.fromHex("FFB347"), color2 = Color3.fromHex("FF6A1A"), size = 0.34, life = 0.8, speed = 6, spread = 70, glow = 1, gravity = -5, drag = 1.5 }
local PUFF: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 1.1, life = 0.5, speed = 11, spread = 24, smoke = true, gravity = 6, drag = 1.5 }
local HOP: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.45, life = 0.55, speed = 13, spread = 26, gravity = 60 }

---------------------------------------------------------------------------
-- Голова и кисти
---------------------------------------------------------------------------
-- Голова смотрит от земли, а не от корпуса: o.look влево, o.nose вверх, o.tilt набок. o.own 1: наклон корпуса ей тоже передан (седок держится за затылок).
function Imp.plant(b: any, _: CFrame)
	local o, nodes = b.o, b.rig.nodes
	local trunk = Kit.bone(b, "Chest")
	local shy: number = b.own.shy or 0
	local side = (o.look or 0) * (1 - abs(shy)) + 0.9 * shy + clamp(b.spin[1] * 0.14, -0.45, 0.45)
	local face = A(0, (o.spin or 0) + (o.yaw or 0) + clamp(side, -2.75, 2.75), 0) * A((o.nose or 0) + b.tilt, 0, (o.tilt or 0))
	nodes[b.index.Head].rot = trunk.Rotation:Inverse() * face
end
-- Сидят не на морде, а за ней: держится за огненные вихры на затылке. Низ кисти ложится на 0,2 ниже и дальше назад, чем цель: вихор с кончиком в (0,8 3,89 0,85), у короткой руки средний (0,31 3,67 0,82).
local TUFT = V3(0.73, 4.04, 0.58)
function Imp.rest(b: any, side: number): Vector3
	local h = TUFT:Lerp(V3(0.37, 3.68, 0.74), b.own.short or 0)
	return Kit.bone(b, "Head") * ((V3(h.X * side, h.Y, h.Z) - b.homes.Head / b.s) * b.s)
end

---------------------------------------------------------------------------
-- Стоит и ходит
---------------------------------------------------------------------------
-- Хвост: up поднят, side вбок, flick кончик. В ноль вытянут назад от лежащего корпуса; пламя ниже седла и сбоку, чтобы камера видела седока.
local function tail(o: any, up: number, side: number, flick: number, t: number)
	o.Tail = V3(1.35 - 0.7 * up, 0.5 * side + 0.05 * sin(t * 1.3), 0)
	o.Tail2 = V3(0.85 - 0.5 * up, 0.55 * side + 0.07 * sin(t * 1.3 - 0.7), 0)
	o.Tail3 = V3(0.1 - 0.3 * flick, 0.35 * side + 0.1 * sin(t * 1.3 - 1.4), 0)
	o.Tail4 = V3(-0.25 * flick + 0.06 * sin(t * 2.3), 0.12 * sin(t * 1.3 - 2), 0)
end
local function ears(o: any, back: number, out: number) -- назад и врозь
	o.EarL, o.EarR = V3(back, 0, out), V3(back, 0, -out)
end
-- Рывками из одного положения в другое: держит, потом быстро переводит.
local function dart(t: number, size: number): number
	local n = math.floor(t)
	local a, b = sin(n * 12.9) * size, sin((n + 1) * 12.9) * size
	return a + (b - a) * ease((t - n) / 0.24)
end
local function rest(o: any, i: Kit.Info)
	local t = i.t
	o.pitch, o.roll, o.yaw = LIE + 0.02 * sin(t * 1.9), 0.02 * sin(t * 1.1), 0
	o.x, o.y, o.z = 0.05 * sin(t * 1.1), 0.1 + 0.03 * sin(t * 3.8) , 0
	o.arch, o.swell, o.bend = 0.02 * sin(t * 3.8), 0.035 * sin(t * 3.8 + 0.6), 0
	o.look, o.nose, o.tilt = dart(t * 0.62, 0.38), 0.04 * sin(t * 1.3) + dart(t * 0.62 + 0.4, 0.07), dart(t * 0.62 + 0.3, 0.2)
	o.jaw = 0
	o.BL, o.BR = V3(0.1, 0, 0.28), V3(0.1, 0, 0.28)
	o.FL, o.FR = V3(0, 0, 0), V3(0, 0, 0)
	ears(o, 0.05 * sin(t * 1.7), 0.06 * sin(t * 1.2))
	o.EarL += V3(0.22 * abs(dart(t * 0.8 + 2, 1)), 0.3 * dart(t * 0.8 + 2, 1), 0)
	o.EarR += V3(0.22 * abs(dart(t * 0.7 + 7, 1)), 0.3 * dart(t * 0.7 + 7, 1), 0)
	tail(o, 0.1 + 0.1 * sin(t * 0.9), 0.75, 0.5 + 0.3 * sin(t * 1.7), t)
end
-- Круг 9 с: наклонил голову и прислушался; поднял кисть, рассмотрел и стряхнул снег; поёрзал.
function P.idle(o: any, _: number, i: Kit.Info)
	rest(o, i)
	local t = (i.t + 7.4) % 9
	local calm = ease((i.own.calm or 0) / 0.8)
	local hark = calm * hill(t, 0.3, 0.6, 1.7, 2.1)
	local look = calm * hill(t, 3, 3.45, 4.9, 5.4)
	local wig = calm * hill(t, 6.6, 6.8, 7.4, 7.7)
	local free = 1 - max(hark, look)
	o.look, o.tilt = o.look * free + 0.25 * hark + 0.34 * look, o.tilt * free + 0.42 * hark * sin((t - 0.3) * 2.6) - 0.16 * look
	o.nose = o.nose * free - 0.2 * look + 0.08 * hark
	o.EarL += V3(-0.1, -0.35, 0) * hark
	o.EarR += V3(-0.1, 0.35, 0) * hark
	if look > 0 then -- левая кисть к глазам, пальцы шевелятся, стряхнула
		local shake = hill(t, 4.2, 4.35, 4.7, 4.9) * sin(t * 42)
		if look > 0.04 then
			o.fFL = 1
		end
		o.FL = V3(-0.15, 1.0, -0.75) * look
		o.sFL = V3(0.95 + 0.25 * shake, 0.2, 0.5 + 0.3 * shake + 0.2 * sin(t * 5)) * look
		o.x += 0.14 * look
		o.roll -= 0.04 * look
	end
	o.x += 0.09 * wig * sin(t * 15)
	o.roll += 0.05 * wig * sin(t * 15 + 0.5)
	o.y -= 0.1 * wig
end
function P.creep(o: any, p: number, i: Kit.Info)
	rest(o, i)
	o.x, o.roll = 0.06 * wave(p, 0.55), 0.04 * wave(p, 0.55)
	o.y = 0.46 + 0.05 * wave(p, 0.1, 2)
	o.pitch = LIE + 0.03 * wave(p, 0.3, 2)
	o.bend = 0.07 * wave(p, 0.2)
	o.look, o.tilt, o.nose = 0.35 * o.look, 0.3 * o.tilt, 0.02 * wave(p, 0.35, 2)
	tail(o, 0.15, 0.62 + 0.16 * wave(p, 0.4), 0.4, i.t)
	o.BL, o.BR = V3(0.1, 0, 0.83), V3(0.1, 0, 0.83)
	o.FL, o.FR = V3(0, 0, 1.9), V3(0, 0, 1.9)
end
-- Высота тела за скачок: после толчка честное падение, дальше руки и ноги принимают вес.
local BOUND: { any } = { { 0, 0.55, -3.22 }, { 0.13, 0.27, -0.9 }, { 0.28, 0.22, 0.1 }, { 0.5, 0.42, 1.7 }, { 0.72, 0.8, 1.43 }, { 0.806, 0.861, 0 }, { 1, 0.55, -3.22 } }
-- Круг: 0 кисти, 0,36 стопы, 0,66 оторвался, выше всего в 0,84.
function P.bound(o: any, p: number, i: Kit.Info)
	o.pitch = LIE - 0.04 + 0.25 * wave(p, 0.67)
	o.arch = 0.05 + 0.17 * wave(p, 0.3)
	o.y = Kit.herm(BOUND, p)
	o.z = 0.06 * wave(p, 0.3)
	o.roll, o.x, o.yaw, o.bend, o.look, o.jaw, o.swell = 0.015 * sin(TAU * p), 0, 0, 0, 0, 0, 0
	o.nose, o.tilt = 0.05 * wave(p, 0.8), 0.02 * sin(TAU * p)
	o.BL, o.BR = V3(0.1, 0, 2.35), V3(0.1, 0, 2.35)
	o.FL, o.FR = V3(0, 0, 1.72), V3(0, 0, 1.72)
	ears(o, 0.42 + 0.16 * wave(p, 0.95), 0.12)
	tail(o, 0.12 + 0.3 * wave(p, 0.5), 0.55, 0.3 + 0.5 * wave(p, 0.68), i.t)
end
-- Прыжок: вытянулся за руками, наверху растопырился, к земле собрал ноги под себя.
function P.air(o: any, _: number, i: Kit.Info)
	local u, t = i.own.leap or 0.5, i.t
	rest(o, i)
	local open = hill(u, 0.15, 0.4, 0.6, 0.9)
	o.pitch = LIE + keys({ { 0, 0.22 }, { 0.35, 0.14 }, { 0.75, -0.06 }, { 1, 0 } }, u)
	o.arch = keys({ { 0, -0.06 }, { 0.5, 0.02 }, { 1, 0.1 } }, u)
	o.y, o.x, o.roll, o.look, o.tilt = 0.3, 0, 0, 0, 0.05 * sin(t * 5)
	o.nose = keys({ { 0, 0.18 }, { 0.5, 0.02 }, { 1, -0.08 } }, u)
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	for side = -1, 1, 2 do
		local key = if side < 0 then "L" else "R"
		local flap = 0.1 * sin(t * 14 + side) * open
		o["F" .. key] = keys({ { 0, V3(-0.1, 1.5, -0.6) }, { 0.45, V3(0.6, 1.25, -0.35) }, { 1, V3(0, 0.35, -0.5) } }, u) + V3(0, flap, 0)
		o["s" .. "F" .. key] = V3(0.35, 0.3, 0) * open + V3(0.25, 0, 0)
		o["B" .. key] = keys({ { 0, V3(0, 0.1, 1.5) }, { 0.45, V3(0.35, 0.38, 1.05) }, { 0.8, V3(0.1, 0.4, 0.3) }, { 1, V3(0.1, 0.05, 0.3) } }, u) + V3(0, -flap, 0)
		o["cB" .. key] = keys({ { 0, 1.2 }, { 0.5, 0.85 }, { 0.85, 0.15 }, { 1, 0 } }, u)
	end
	ears(o, 0.3 - 0.5 * open, 0.25 * open)
	tail(o, 0.35 * open, 0.5, 0.6, t)
end
function P.land(o: any, _: number, i: Kit.Info)
	rest(o, i)
	o.look, o.tilt, o.nose = 0, 0, 0.06
	o.y, o.pitch = -0.05, LIE - 0.03
	ears(o, 0.3, 0.2)
	tail(o, 0.5, 0.5, 0.9, i.t)
end

---------------------------------------------------------------------------
-- Посадка: взял под мышки, поднял к глазам, рассмотрел, перекинул через голову и поднырнул
---------------------------------------------------------------------------
local function toss(u: number): number -- руки разгоняются и отпускают седока на ровном ходу
	return if u < 0.4 then u * u / 0.64 else (2 * u - 0.4) / 1.6
end
local GRAB, UP, DIP, LET, SAT = 0.34, 0.6, 0.82, 1.06, 1.82
local PHI = 0.95 -- насколько игрок сбоку от морды
local FAR = 2.68 -- от таза зверя до игрока в руках
local PALM = V3(-0.1, 0.5, -0.3) -- середина ладони от запястья в позе модели
local function port(side: number, v: Vector3): Vector3
	return if side > 0 then V3(-v.X, v.Y, v.Z) else v
end
-- Сел столбиком и тянется к игроку. own: up сел, turn повернулся, lift поднял, clasp сомкнул ладони, fling вынес над головой, side где игрок, high где у него подмышки.
local function hold(o: any, i: Kit.Info)
	local own, t = i.own, i.t
	local side: number = own.side or -1
	local up, turn, lift, fling = own.up or 0, own.turn or 0, own.lift or 0, own.fling or 0
	rest(o, i)
	local calm = 1 - max(turn, up)
	o.x, o.roll = o.x * calm, o.roll * calm
	o.pitch = LIE + (0.83 - 0.14 * (own.reach or 0) + 0.3 * fling) * up
	o.y = 0.1 + 0.18 * up * (1 - up) * 4 - 0.1 * up - 0.1 * (own.load or 0) + 0.38 * fling + 0.4 * (own.catch or 0)
	o.yaw = -side * 0.5 * turn
	o.twist = -side * 0.2 * turn
	o.look = o.look * calm - side * 0.45 * turn
	o.nose = o.nose * calm + 0.16 * lift * (1 - fling) - 0.12 * (own.reach or 0) * (1 - lift) + 0.25 * fling
	o.tilt = o.tilt * calm + 0.3 * sin((own.clock or 0) * 9) * hill(own.clock or 0, UP - 0.1, UP + 0.08, DIP - 0.08, DIP + 0.1)
	o.jaw = 0.12 * hill(own.clock or 0, UP + 0.02, UP + 0.1, DIP, DIP + 0.1)
	ears(o, -0.1 * lift + 0.4 * fling, 0.05 - 0.22 * lift)
	tail(o, 0.3 * up, -side * 0.75, 0.5 + 0.3 * sin(t * 6), t)
	if own.hands == 1 then
		o.fFL, o.fFR = 1, 1
	end
	local high: number = own.high or 2.1
	local clasp = own.clasp or 0
	for w = -1, 1, 2 do
		local key = if w < 0 then "L" else "R"
		local wrist = V3((1.02 - 0.34 * clasp + 0.5 * sin(pi * (own.reach or 0))) * w, high - 0.25 + 1.15 * lift - 0.1 * (own.load or 0), -1.72):Lerp(V3(0.8 * w, 3.6, -1.3), fling)
		local at = A(0, -side * (PHI - 0.5) * turn, 0) * (wrist - Imp.hinge) + Imp.hinge
		at = (V3(HAND.at.X * -w, HAND.at.Y + 0.7, HAND.at.Z + 0.1)):Lerp(at, own.reach or 0)
		local off = at - V3(HAND.at.X * -w, HAND.at.Y, HAND.at.Z)
		o["F" .. key] = V3(off.X * w, off.Y, off.Z)
		o["sF" .. key] = V3(0.25 + 0.5 * fling, 0.25 - 0.3 * clasp, 1.45 * clasp) * (own.reach or 0)
		o["tF" .. key] = -side * (PHI - 0.5) * turn * (own.reach or 0)
	end
end
function P.hold(o: any, _: number, i: Kit.Info)
	hold(o, i)
end
Imp.board = { long = 2.1, view = 1.5, root = 0.3, free = 1.82, sat = SAT, weight = 5, pose = function(one: any, t: number): (string?, number)
	local own, s = one.body.own, one.body.s
	own.side, own.clock = one.side, t
	own.high = (one.doll.d.stand + 0.62 * one.doll.k) / s
	own.up = ease(t / 0.32) * (1 - ease((t - LET - 0.02) / 0.42))
	own.turn = ease(t / 0.3) * (1 - ease((t - LET + 0.12) / 0.4))
	own.reach = ease((t - 0.04) / (GRAB - 0.06)) * (1 - ease((t - LET - 0.06) / 0.26))
	own.clasp = ease((t - GRAB + 0.1) / 0.14) * (1 - ease((t - LET + 0.02) / 0.08))
	own.load = hill(t, DIP - 0.16, DIP, DIP + 0.02, DIP + 0.18)
	own.lift = ease((t - GRAB) / (UP - GRAB)) - 0.2 * own.load
	own.fling = if t < LET then toss(clamp((t - DIP) / (LET - DIP), 0, 1)) else 1 - ease((t - LET - 0.04) / 0.3)
	own.catch = hill(t, SAT - 0.4, SAT - 0.08, SAT - 0.06, SAT + 0.2) -- приподнялась навстречу и просела вместе с ним
	own.hands = if t > 0.03 and t < LET + 0.24 then 1 else 0
	return if t < SAT + 0.06 then "hold" else nil, if t < 0.1 then 0.12 else 0.2
end }
-- Где стоит игрок, когда зверь смотрит вперёд: перед мордой и сбоку, лицом к нему.
local function aside(k: number): Vector3 -- рослый отступает: его голова вровень с мордой
	return V3(-sin(PHI), 0, -cos(PHI)) * 1.3 * max(0, k - 1)
end
local function stood(s: number, k: number): (Vector3, number)
	return V3(-sin(PHI) * FAR, 0, Imp.hinge.Z - cos(PHI) * FAR) * s + aside(k), PHI - pi
end
function Imp.berth(one: any): CFrame
	local p, yaw = stood(one.body.s, one.doll.k)
	return (CF(port(one.side, p)) * A(0, if one.side > 0 then -yaw else yaw, 0)):Inverse()
end
local function palms(one: any): (Vector3, Vector3) -- ладони зверя, с той стороны, где игрок
	local b = one.body
	local l = Kit.bone(b, "ArmL3") * (PALM * b.s)
	local r = Kit.bone(b, "ArmR3") * (PALM * V3(-1, 1, 1) * b.s)
	return port(one.side, l), port(one.side, r)
end
function Imp.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local s = b.s
	local ride = Saddle.sit(one)
	local spec = table.clone(ride)
	local o: any = { step = true }
	local start, face = stood(s, k)
	local l, r = palms(one)
	local held = (l + r) / 2 - V3(0, 0.62 * k, 0) + 0.75 * aside(k)
	local sit = ride.hip * k + V3(0, st, 0)
	-- Стоял, подхватили, висит в ладонях, улетел.
	local got = ease((t - GRAB + 0.04) / 0.14)
	local hip = (start + V3(0, st - 0.1 * hill(t, GRAB - 0.14, GRAB - 0.02, GRAB, GRAB + 0.12), 0)):Lerp(held, got)
	if t < LET and got > 0 then -- ладони ещё ниже: стоит, пока не поднимут, и отрывается плавно
		local low = st - 0.1
		hip = V3(hip.X, low + 0.3 * math.log(1 + math.exp(min(30, (hip.Y - low) / 0.3))), hip.Z):Lerp(hip, 1 - got)
	end
	local fly = if t < LET then 0 else clamp((t - (one.hipT or LET)) / (SAT - (one.hipT or LET)), 0, 1)
	if t < LET then
		if one.hipAt and t > one.hipT then
			one.hipV = (hip - one.hipAt) / (t - one.hipT)
		end
		one.hipAt, one.hipT = hip, t
	else
		local h = SAT - (one.hipT or LET)
		local v: Vector3, p: Vector3 = one.hipV or Vector3.zero, one.hipAt or hip
		v = V3(clamp(v.X, -4, 8), clamp(v.Y, 14, 25), clamp(v.Z, -4, 10))
		local spring = 0.75 * (1 - clamp((t - SAT) / (0.07 + 0.06 * max(0, k - 1)), 0, 1)) ^ 2 -- последние полстада принимают согнутые ноги
		hip = p + v * h * fly + (sit + V3(0, spring, 0) - p - v * h) * fly * fly -- летит с той скоростью, с какой отпустили, и попадает в седло
	end
	local yaw = face * (1 - ease((t - LET + 0.06) / 0.42))
	local hang = got * (1 - ease((t - LET + 0.04) / 0.12))
	local air = hill(t, LET - 0.04, LET + 0.14, SAT - 0.18, SAT - 0.02)
	local home, settle = ease((fly - 0.66) / 0.34), ease((t - SAT + 0.06) / 0.26)
	local slump = hill(t, SAT - 0.02, SAT + 0.08, SAT + 0.1, SAT + 0.34)
	local gawk = hill(t, UP - 0.1, UP + 0.04, DIP - 0.06, DIP + 0.06)
	spec.hip = (hip - V3(0, st, 0)) / k
	spec.lean = V3(-0.1 * hang - 0.2 * air, yaw, 0.1 * air):Lerp(ride.lean, settle)
	spec.back = V3(0.14 * hang - 0.1 * gawk - 0.1 * air, 0, 0.05 * sin(t * 13) * hang):Lerp(ride.back + V3(0.3 * slump, 0, 0), max(settle, 0))
	local meet = 1 - ease((t - 0.3) / 0.3)
	spec.look = V3(yaw, 0.42 * meet * ease(t / 0.2) + 0.1 * gawk - 0.35 * air, 0.14 * gawk * sin(t * 9)):Lerp(ride.look, settle)
	local right, front = V3(cos(yaw), 0, -sin(yaw)), V3(-sin(yaw), 0, -cos(yaw))
	for w = -1, 1, 2 do
		local any: any = spec
		local key, toe = if w < 0 then "lf" else "rf", if w < 0 then "lt" else "rt"
		local to = (ride :: any)[key]
		local goal = V3(to.X * w, to.Y, to.Z) * k
		local foot = start + (V3(cos(face), 0, -sin(face)) * 0.5 * w) * k
		-- Повис: ноги болтаются вразнобой; в полёте расходятся над спиной.
		local kick = sin(t * 15 + 1.5 * w)
		local limp = hip + (right * (0.42 * w) + front * (0.16 + 0.34 * kick) + V3(0, -st / k * 0.94 + 0.16 * max(0, kick), 0)) * k
		local wide = hip + (right * 1.25 * w + front * (0.3 + 0.15 * w) + V3(0, -1.15, 0)) * k
		local p = foot:Lerp(limp, ease((t - GRAB - 0.02) / 0.14)):Lerp(wide, ease((t - LET + 0.02) / 0.2)):Lerp(goal, home)
		any[key] = V3(p.X * w, max(p.Y, 0), p.Z) / k
		any[toe] = V3(-yaw * w * (1 - home), 0.55 * hang + 0.35 * air, 0):Lerp((ride :: any)[toe], settle)
	end
	-- Руки: развёл навстречу, держится за пальцы зверя, в полёте машет, в седле ловит вихры.
	local open = ease(t / 0.24)
	local wave2 = sin(t * 24)
	spec.lh = V3(0.4, -1.3, -0.3):Lerp(V3(1.1, 0.15, -0.5), open):Lerp(V3(0.95, 1.3 + 0.2 * wave2, -0.3), air)
	spec.rh = V3(0.4, -1.3, -0.3):Lerp(V3(1.1, 0.15, -0.5), open):Lerp(V3(0.95, 1.4 - 0.2 * wave2, -0.2), air)
	local grip = ease((t - GRAB) / 0.12) * (1 - ease((t - LET + 0.06) / 0.08))
	if t < LET + 0.04 then -- лицом к зверю: его правая ладонь под левой рукой игрока
		o.lh = { at = r + V3(0, 0.45 * k, 0), n = V3(0, 1, 0), w = grip }
		o.rh = { at = l + V3(0, 0.45 * k, 0), n = V3(0, 1, 0), w = grip }
	else
		o.lh = { at = Kit.grip(b, -1), n = V3(-0.3, 0.9, 0.2), w = ease((t - SAT + 0.1) / 0.16) }
		o.rh = { at = Kit.grip(b, 1), n = V3(0.3, 0.9, 0.2), w = ease((t - SAT + 0.06) / 0.17) }
	end
	local base: CFrame = one.goal
	if t > UP and not one.hits.gawk then
		one.hits.gawk = true
		tools.hear(base.Position, "call", 1.1, 0.5)
	end
	if t > LET - 0.05 and not one.hits.toss then
		one.hits.toss = true
		tools.hear(base.Position, "jump", 1.2, 0.6)
	end
	if t > SAT and not one.hits.sat then
		one.hits.sat = true
		tools.puff((base * CF(0, 0.2, -2.2)).Position, 0.9)
	end
	if t > SAT - 0.02 and not one.hits.sag then
		one.hits.sag = true
		Kit.hit(b, 4 * s)
	end
	return spec, o
end

---------------------------------------------------------------------------
-- Сход: сел столбиком, седок съехал по спине, как с горки
---------------------------------------------------------------------------
local OFF, FEET = 0.24, 0.6
local DROP = V3(-1.15, 0, 2.75)
Imp.leave = { long = 1.2, off = 0.5, watch = 0.9, feet = FEET, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side, own.clock = one.side, 0
	own.up = 0.8 * ease(t / 0.4)
	own.turn, own.reach, own.clasp, own.load, own.lift, own.fling, own.catch = 0, 0, 0, 0, 0, 0, 0
	own.hands = if t > 0.02 then 1 else 0
	own.peek = ease((t - 0.45) / 0.55)
	return "slip", 0.14
end }
function P.slip(o: any, _: number, i: Kit.Info)
	hold(o, i)
	local side: number = i.own.side or -1
	local peek: number = i.own.peek or 0
	o.look = o.look * (1 - peek) - side * 2.2 * peek
	o.nose = 0.04 - 0.12 * peek
	o.tilt = 0.12 * side * peek
	o.FL, o.FR = V3(-0.1, 1.15, 0.1), V3(-0.1, 1.15, 0.1) -- руки поджаты к груди
	o.sFL, o.sFR = V3(-0.5, 0, 0.5), V3(-0.5, 0, 0.5)
	tail(o, 0.25, -side * 1.05, 0.4, i.t)
end
function Imp.spot(one: any): CFrame
	local s = one.body.s
	return CF(port(one.side, DROP * s)) * A(0, one.side * 0.3, 0)
end
function Imp.slide(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local s = b.s
	local spot = DROP * s
	local ride = Saddle.sit(one)
	local spec = table.clone(ride)
	local o: any = { step = true }
	local sit = ride.hip * k + V3(0, st, 0)
	local foot = spot + V3(0, st - 0.3 * k, 0)
	-- Спина встала горкой: едет вниз и вбок от хвоста, внизу отрывается и встаёт.
	local u = clamp((t - 0.1) / (FEET - 0.1), 0, 1)
	local down = 0.35 * u + 0.65 * u * u
	local hip = V3(sit.X + (foot.X - sit.X) * ease(u), sit.Y + (foot.Y - sit.Y) * down, sit.Z + (foot.Z - sit.Z) * (0.75 * u + 0.25 * u * u))
	local squat = hill(t, FEET - 0.02, FEET + 0.1, FEET + 0.12, FEET + 0.36)
	if t > FEET then
		local late = t - (one.hipT or FEET)
		local v: Vector3 = one.hipV or Vector3.zero
		hip = (one.hipAt or hip) + V3(clamp(v.X, -8, 0), clamp(v.Y, -18, 0), clamp(v.Z, 0, 8)) * 0.06 * (1 - exp(-late / 0.06))
		hip = hip:Lerp(spot + V3(0, st, 0), ease((late - 0.04) / 0.38))
	else
		if one.hipAt and t > one.hipT then
			one.hipV = (hip - one.hipAt) / (t - one.hipT)
		end
		one.hipAt, one.hipT = hip, t
	end
	local yaw = -0.3 * ease((t - 0.2) / 0.5)
	local from = 1 - ease(t / 0.18)
	local glide = hill(t, 0.08, 0.24, FEET - 0.14, FEET)
	spec.hip = (hip - V3(0, st, 0)) / k
	spec.lean = V3(0.22 * squat - 0.28 * glide, yaw, 0):Lerp(ride.lean, from)
	spec.back = V3(0.26 * glide + 0.3 * squat, 0, -0.08 * glide):Lerp(ride.back, from)
	spec.look = V3(yaw, -0.3 * glide - 0.1 * squat + 0.3 * ease((t - FEET - 0.05) / 0.3), 0):Lerp(ride.look, from)
	local right, front = V3(cos(yaw), 0, -sin(yaw)), V3(-sin(yaw), 0, -cos(yaw))
	for w = -1, 1, 2 do
		local any: any = spec
		local key, toe = if w < 0 then "lf" else "rf", if w < 0 then "lt" else "rt"
		local was = (ride :: any)[key]
		local p = V3(was.X * w, was.Y, was.Z) * k
		local held = hip + (right * 0.75 * w + front * 0.35 + V3(0, -1.5, 0)) * k
		p = p:Lerp(held, ease(t / 0.28))
		local stand = spot + (right * 0.46 * w + front * (0.1 - 0.16 * w)) * k
		p = p:Lerp(stand, ease((t - 0.34) / (FEET - 0.34)))
		p = V3(p.X, max(p.Y, 0), p.Z)
		if t > FEET then
			p = stand
		end
		any[key] = V3(p.X * w, p.Y, p.Z) / k
		any[toe] = V3(-yaw * w, 0.3 * glide, 0):Lerp((ride :: any)[toe], from)
	end
	local free = V3(1.1, 0.55, -0.35)
	local drop = ease((t - FEET) / 0.24)
	spec.lh = spec.lh:Lerp(free, ease((t - 0.1) / 0.16)):Lerp(V3(0.5, -1.15, -0.4), drop)
	spec.rh = spec.rh:Lerp(free + V3(0.05, 0.2, 0), ease((t - 0.12) / 0.16)):Lerp(V3(0.5, -1.15, -0.4), drop)
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.3, 0.9, 0.2), w = 1 - ease((t - 0.03) / 0.12) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.3, 0.9, 0.2), w = 1 - ease((t - 0.05) / 0.12) }
	local _ = tools
	return spec, o
end

---------------------------------------------------------------------------
-- Трюк: сова и свеча
---------------------------------------------------------------------------
local LONG = 4.7
local BACK, BOOP, FRONT = 0.72, 1.22, 1.5 -- лицом к седоку, щелчок по носу, отвернулся
local G = 36
local CROUCH = 2.12
local HIGH, FROM, INTO = 3.9, 0.55, 0.15 -- вершина, отрыв и касание, мерки модели
local V = math.sqrt(2 * G * (HIGH - FROM))
local OUT = CROUCH + 2 * (FROM + 0.55) / V
local TOP = OUT + V / G
local W2 = math.sqrt(2 * G * (HIGH - INTO))
local HIT = TOP + W2 / G
local LOW = HIT + 2 * (INTO + 0.6) / W2
local WAY: { any } = { { 0, 0.1, 0 }, { 1.62, 0.1, 0 }, { CROUCH, -0.55, 0 }, { OUT, FROM, V }, { TOP, HIGH, 0 }, { HIT, INTO, -W2 }, { LOW, -0.6, 0 }, { LOW + 0.42, 0.16, 0 }, { LOW + 0.66, 0.1, 0 }, { 9, 0.1, 0 } }
function P.trick(o: any, _: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	rest(o, i)
	local calm = 1 - hill(t, 0, 0.25, LONG - 0.35, LONG - 0.02)
	local stare = hill(t, 0.2, BACK, BOOP + 0.06, FRONT + 0.1)
	local flinch = hill(t, BOOP, BOOP + 0.07, BOOP + 0.12, BOOP + 0.3)
	local wig = hill(t, 1.6, 1.76, CROUCH - 0.12, CROUCH + 0.02)
	local fly = if t > OUT and t < HIT then 1 else 0
	local u = clamp((t - OUT) / (HIT - OUT), 0, 1)
	local open = hill(u, 0.12, 0.38, 0.62, 0.9) * fly
	local squash = hill(t, HIT - 0.02, LOW, LOW + 0.05, LOW + 0.4)
	local shake = hill(t, 3.55, 3.75, 4.05, 4.35)
	o.y = Kit.herm(WAY, t) + 0.1 * (1 - calm) * hill(t, 0.2, 0.5, 1.3, 1.6)
	o.x = o.x * calm + 0.1 * wig * sin(t * 21)
	o.roll = o.roll * calm + 0.06 * wig * sin(t * 21 + 0.5) + 0.05 * shake * sin(t * 26)
	o.pitch = LIE + 0.16 * stare - 0.05 * flinch - 0.08 * hill(t, 1.7, CROUCH - 0.05, CROUCH, OUT) + 0.5 * hill(t, CROUCH, OUT, OUT + 0.04, TOP + 0.1) - 0.05 * squash
	o.arch = 0.12 * wig + 0.1 * squash - 0.06 * open
	o.spin = (TAU * ease((t - OUT + 0.02) / (HIT - OUT - 0.02)) + pi) % TAU - pi
	local side: number = if (i.own.view or 0) == 1 then -1 else 1
	o.look = o.look * calm + side * 2.65 * stare
	o.nose = o.nose * calm + 0.1 * stare - 0.16 * flinch + 0.12 * wig + 0.3 * hill(t, CROUCH, OUT, OUT + 0.1, TOP) - 0.12 * squash
	o.tilt = o.tilt * calm + 0.3 * hill(t, BACK - 0.05, BACK + 0.14, BACK + 0.2, BOOP) * sin((t - BACK) * 8) + 0.26 * shake * sin(t * 26 - 0.6)
	o.jaw = 0.25 * flinch + 0.2 * open
	local pass = hill(abs(o.look), 0.5, 1.2, 1.9, 2.5) * stare -- ухо проходит мимо седока: сложила
	ears(o, -0.5 * pass + 0.35 * flinch + 0.25 * wig + 0.3 * hill(t, OUT, OUT + 0.1, OUT + 0.2, TOP) - 0.35 * open + 0.45 * squash, 0.1 - 0.25 * stare + 0.35 * open - pass)
	o.EarL += V3(0, 0.4 * shake * sin(t * 26 - 1.2), 0)
	o.EarR += V3(0, 0.4 * shake * sin(t * 26 - 1.2), 0)
	-- side: хвост на дальней от камеры стороне, огонь не закрывает седока.
	tail(o, 0.1 + 0.35 * wig + 0.5 * open - 0.1 * squash, side * (0.9 * (1 - 0.5 * open) + 0.35 * wig * sin(t * 13)), 0.5 + 0.5 * wig + 0.4 * shake * sin(t * 15), t)
	if t > CROUCH and t < OUT then -- толкает до самых пальцев, руки уже в небе
		o.rBL = 0.75 * ease((t - CROUCH) / (OUT - CROUCH)) ^ 2
		o.rBR = o.rBL
	end
	if t > CROUCH + 0.03 and t < HIT then
		o.fFL, o.fFR = 1, 1
	end
	if fly == 1 then
		o.fBL, o.fBR = 1, 1
	end
	for w = -1, 1, 2 do
		local key = if w < 0 then "L" else "R"
		local flap = 0.14 * sin(t * 15 + w) * open
		o["F" .. key] = V3(0, 0.3, -0.1):Lerp(V3(-0.15, 1.7, -0.55), ease((t - CROUCH - 0.03) / 0.16)):Lerp(V3(0.75, 1.35 + flap, -0.3), open):Lerp(V3(0, 0.15, -0.35), ease((u - 0.72) / 0.28))
		o["sF" .. key] = V3(0.5, 0.3, 0) * open + V3(0.2, 0, 0) * fly
		o["B" .. key] = keys({ { 0, V3(0, -0.4, 0.95) }, { 0.3, V3(0.3, 0.45, 1.15) }, { 0.55, V3(0.5, 0.38, 0.8) }, { 0.85, V3(0.1, 0.35, 0.05) }, { 1, V3(0.1, 0, 0) } }, u) + V3(0, -flap, 0)
		o["cB" .. key] = keys({ { 0, 1.25 }, { 0.5, 0.8 }, { 0.85, 0.15 }, { 1, 0 } }, u)
		if fly == 0 then
			o["B" .. key], o["cB" .. key] = V3(0.1, 0, 0.28), 0
		end
	end
	o.swell = o.swell * calm + 0.06 * wig
end
Imp.trick = { long = LONG, sound = (OUT - 0.03) / LONG, event = "big", high = HIGH }
function Imp.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local k: number, z: number = one.doll.k, b.s
	local own = b.own
	local seat = Kit.seat(b).Position
	local yaw: number = b.o.spin or 0 -- седок крутится вместе с ней
	s.lean += V3(0, yaw, 0)
	s.look += V3(yaw, 0, 0)
	s.lt += V3(yaw, 0, 0)
	s.rt -= V3(yaw, 0, 0)
	local round = A(0, yaw, 0)
	if u < 0.02 then
		own.lit = 0
	end
	local n = 0
	local function on(second: number, run: () -> ())
		n += 1
		if t >= second and own.lit == n - 1 then
			own.lit = n
			run()
		end
	end
	local stare = hill(t, 0.3, BACK, BOOP + 0.06, FRONT)
	local gasp = hill(t, BACK - 0.16, BACK, BACK + 0.12, BACK + 0.34)
	local poke = hill(t, BOOP - 0.26, BOOP, BOOP + 0.05, BOOP + 0.24)
	local laugh = hill(t, BOOP + 0.06, BOOP + 0.2, BOOP + 0.45, BOOP + 0.7)
	local hug = hill(t, CROUCH - 0.3, CROUCH, OUT + 0.06, OUT + 0.24)
	local f = clamp((t - OUT) / (HIT - OUT), 0, 1)
	local cheer = hill(f, 0.24, 0.44, 0.66, 0.86)
	local slam = hill(t, HIT, LOW + 0.03, LOW + 0.08, LOW + 0.4)
	local shake = hill(t, 3.6, 3.8, 4.05, 4.35)
	local wig = hill(t, 1.64, 1.8, CROUCH - 0.1, CROUCH)
	s.back += V3(-0.3 * gasp - 0.08 * stare + 0.14 * poke - 0.1 * laugh + 0.32 * hug - 0.24 * cheer + 0.42 * slam, 0.2 * poke, 0.04 * laugh * sin(t * 22) + 0.06 * wig * sin(t * 21 - 1) + 0.07 * shake * sin(t * 26 - 1))
	local pass = hill(abs(b.o.look or 0), 0.5, 1.2, 1.9, 2.5) * stare
	s.back += V3(-0.3 * pass, 0, 0)
	s.hip += round * V3(0, 0, (if one.doll.d.knees then 0.12 else 0.4) * pass) -- отодвигается, пока морда идёт мимо
	s.lean += V3((if one.doll.d.knees then -0.34 else -0.62) * pass - 0.1 * gasp + 0.1 * hug - 0.06 * cheer, 0, 0)
	s.look += V3(0.15 * cheer * sin(t * 5), 0.12 * stare + 0.18 * laugh + 0.3 * cheer - 0.25 * slam - 0.1 * hug, -0.1 * stare * sin((t - BACK) * 8))
	Saddle.rest(one, s, 0.5 * hill(f, 0.3, 0.5, 0.6, 0.95))
	-- Руки: отпустил вихры, пока морда смотрит на него; щёлкнул по носу; наверху обе в небо.
	local nose = Kit.bone(b, "Head") * ((V3(0, 3.1, -1.72) - b.homes.Head / b.s) * b.s)
	local free = hill(t, 0.3, 0.44, FRONT - 0.02, FRONT + 0.16)
	for w = -1, 1, 2 do
		local p = V3(0.85 * w, 1.15, 0.1):Lerp(V3(0.95 * w, 2.0, -0.25), gasp)
		local key = if w < 0 then "lh" else "rh"
		if cheer > 0 then
			hands[key] = { p = seat + round * V3(1.0 * w, 3.5 + 0.15 * sin(t * 17 + w), -0.3) * k, n = round * V3(0.3 * w, 1, 0.2), on = cheer }
		elseif free > 0 then
			local at = seat + p * k
			if w > 0 then
				at = at:Lerp(nose + V3(0, 0.05, 0.12 + 0.35 * (1 - poke)) * k, ease(poke * 1.4))
			end
			hands[key] = { p = at, n = V3(0.3 * w, 1, 0.2), on = free }
		end
	end
	on(BACK, function()
		tools.hear(base.Position, "call", 1.1, 0.5)
	end)
	on(BOOP, function()
		tools.hear(base.Position, "bong", 2.1, 0.3)
	end)
	on(OUT - 0.04, function() -- выстрелил
		for a = 0, 9 do
			Fx.burst(base * A(0, a / 10 * TAU, 0) * CF(0, 0.3, 1.1 * z) * A(1.2, 0, 0), 3, HOP)
		end
		tools.puff(base.Position + V3(0, 0.3, 0), 1.6)
		tools.hear(base.Position, "jump", 0.95, 0.8)
	end)
	on(TOP - 0.06, function()
		Fx.burst(base * (Kit.bone(b, "Tail4") * CF(0, 1.1 * z, 0)), 16, EMBER)
	end)
	on(HIT, function()
		for a = 0, 11 do
			Fx.burst(base * A(0, a / 12 * TAU, 0) * CF(0, 0.3, 1.4 * z) * A(1.25, 0, 0), 4, PUFF)
			Fx.burst(base * A(0, (a + 0.5) / 12 * TAU, 0) * CF(0, 0.3, 1.4 * z) * A(1.0, 0, 0), 3, HOP)
		end
		tools.hear(base.Position, "land", 0.9, 0.9)
		Kit.hit(b, 3 * z)
		if one.own then
			Fx.shake(0.25)
		end
	end)
	on(3.66, function()
		Fx.burst(base * (Kit.bone(b, "Chest") * CF(0, 0.6 * z, 0)), 14, HOP)
		tools.hear(base.Position, "snow_shake", 1.2, 0.5)
	end)
end
function Imp.finish(o: any, b: any, dt: number)
	local own = b.own
	-- Поворачивается на месте привстав: сложенной ноге иначе некуда деть колено.
	local rise = if b.state == "idle" or b.state == "creep" then 0.72 * ease(abs(b.turn) / 1.1) * clamp(1.6 - b.info.speed / 6, 0, 1) else 0
	own.rise = (own.rise or 0) + (rise - (own.rise or 0)) * (1 - exp(-dt * 13))
	o.y = (o.y or 0) + own.rise
	-- Простился: голова отворачивается от седока с разгона, а не срывается.
	if b.state == "slip" then
		own.eyesV = if own.eyes then (o.look - own.eyes) / max(dt, 1e-3) else 0
		own.eyes, own.after = o.look, 1.3
	elseif (own.after or 0) > 0 then
		own.after -= dt
		own.eyesV += (36 * (o.look - own.eyes) - 12 * own.eyesV) * min(dt, 0.05)
		own.eyes += own.eyesV * min(dt, 0.05)
		o.look += (own.eyes - o.look) * clamp(own.after / 0.4, 0, 1)
	else
		own.eyes = nil
	end
	local t = (own.trick or 0) * LONG -- камера поднимается за прыжком и опускается вместе с ним
	own.soar = if b.state == "trick" and t > CROUCH and t < HIT - 0.28 then 0.85 * HIGH * b.s else 0
	own.calm = clamp((own.calm or 0) + (if b.state == "idle" then dt else -3 * dt), 0, 0.8)
end

return Imp :: Kit.Look
