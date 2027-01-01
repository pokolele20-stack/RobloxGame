--!strict
-- Тараск, чудовище из легенды: львиная голова, шесть медвежьих лап, панцирь с обсидианом, а над провалом в панцире висит маленькая планета с кольцом. Характер: гора с душой барабанщика, всё переводит в ритм. Седок сидит на загривке, в гриве.
-- Главный миг: «ба-дум-тсс». Дробь шестью лапами волной, два удара передними и жалом по кольцу планеты, как по тарелке.
-- Как идёт: медведь ходит иноходью, обе лапы одной стороны вместе; шесть лап идут волной сзади вперёд. На бегу волна парами: задние, средние, передние, кто-то всегда на земле, поэтому бежит тяжело, как поезд.
-- Посадка и сход: планета вместо лифта. Опускается к игроку, он берётся за кольцо, и она несёт его на загривок; обратно так же, как на парашюте.
-- Числа в мерках и радианах модели (assets/models/void_tarasque.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, max, min, abs, clamp = math.sin, math.pi, math.max, math.min, math.abs, math.clamp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local Beast: any = {
	firm = true, toe = 0.25, peel = 0.1, settle = 0.16, near = 0.92, height = 14.56, loft = 0.2, run = 32, nose = 11, zoom = 30, bounce = 9, start = 0.6, wide = 6.4, turn = 0.75, print = 1.1, track = "claw", room = 15, spring = 0.9, soak = 0.7, touch = 0.25, close = 0.85, swing = 1.85, bye = true, fidget = true, bow = 0.45, off = 14, hop = 0.35,
	hinge = V3(0, 6, 2.5), on = "Neck", seat = V3(0, 15.45, -3.9), hang = V3(1.45, 0.1, -1.65), grip = { V3(0.6, 15.05, -6) },
	pad = { { 0, 15.47, -3.4, 0 }, { -0.8, 15.42, -3.4, 0 }, { 0.8, 15.42, -3.4, 0 }, { 0, 15.57, -4, 0 }, { -0.8, 15.47, -4, 0 }, { 0.8, 15.47, -4, 0 }, { 0, 15.57, -4.6, 0 }, { -0.8, 15.42, -4.6, 0 }, { 0.8, 15.42, -4.6, 0 } },
	legs = {
		LegFL = { tip = 2.6, heel = 0.34 }, LegFR = { tip = 2.6, heel = 0.34 }, LegML = { tip = 2.6, heel = 0.34 }, LegMR = { tip = 2.6, heel = 0.34 }, LegBL = { tip = 2.7, heel = 0.29 }, LegBR = { tip = 2.7, heel = 0.29 },
	},
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.35 + 0.075 * v end, duty = 0.66, high = { F = 1, B = 0.9 }, curl = { F = 0.5, B = 0.35 }, off = { LegBL = 0, LegML = 0.17, LegFL = 0.34, LegBR = 0.5, LegMR = 0.67, LegFR = 0.84 }, hit = 0.5 } },
		{ name = "amble", gait = { from = 8, rate = function(v) return 0.5 + 0.048 * v end, duty = 0.43, high = { F = 1.2, B = 1.1 }, curl = { F = 0.6, B = 0.4 }, off = { LegBL = 0, LegML = 0.09, LegFL = 0.18, LegBR = 0.5, LegMR = 0.59, LegFR = 0.68 }, hit = 0.9 } },
		{ name = "gallop", gait = { from = 18, rate = function(v) return 0.051 * v end, duty = 0.3, high = { F = 1.4, B = 1.3 }, curl = { F = 0.7, B = 0.5 }, off = { LegBL = 0, LegBR = 0.07, LegML = 0.31, LegMR = 0.38, LegFL = 0.62, LegFR = 0.69 }, hit = 1 } },
	},
	stride = {
		walk = { B = { roll0 = 0.05, flat = 0.481, from = 0.15, sl = -0.113, ext = 0.928, swing = { { -0.1, V3(0.977, -2.84, 3.85) }, { 0, V3(0.837, -4.17, 3.22) }, { 0.243, V3(1.21, -2.71, 4.02) }, { 0.334, V3(1.37, -2.02, 4.14) }, { 0.708, V3(0.366, -4.43, 1.73) }, { 0.91, V3(-0.291, -4.93, -0.799) }, { 1, V3(0.05, -5.28, -2.49e-05) }, { 1.1, V3(-0.292, -4.96, -0.275) } } }, F = { roll0 = 0.05, flat = 0.577, from = 0.15, sl = 0.154, ext = 0.921, swing = { { -0.1, V3(1.33, -2.38, 4.35) }, { 0, V3(0.707, -3.21, 3.87) }, { 0.205, V3(1.52, -2.08, 4.58) }, { 0.511, V3(1.68, -2.62, 3.07) }, { 0.816, V3(0.349, -2.99, 1.03) }, { 0.91, V3(0.121, -3.13, 0.63) }, { 1, V3(0.05, -4.54, 4.93e-05) }, { 1.1, V3(0.121, -3.1, 1.14) } } } },
		amble = { B = { roll0 = 0.05, flat = 0.426, from = 0.151, sl = 0.00367, ext = 0.938, swing = { { -0.1, V3(-0.0842, -2.76, 3.8) }, { 0, V3(0.827, -3.89, 3.64) }, { 0.372, V3(1.03, -2.64, 3.91) }, { 0.604, V3(0.724, -3.42, 2.82) }, { 0.785, V3(0.186, -4.69, 1.36) }, { 0.91, V3(-0.765, -4.96, -2.13) }, { 1, V3(0.05, -5.47, -0.000304) }, { 1.1, V3(-0.767, -4.91, -0.723) } } }, F = { roll0 = 0.05, flat = 0.57, from = 0.15, sl = 0.163, ext = 0.921, swing = { { -0.1, V3(0.824, -3.03, 3.83) }, { 0, V3(0.816, -3.18, 3.89) }, { 0.177, V3(1.43, -2.35, 4.26) }, { 0.489, V3(1.72, -2.72, 3.05) }, { 0.783, V3(0.622, -2.86, 1.21) }, { 0.91, V3(-0.25, -2.39, -0.82) }, { 1, V3(0.05, -4.34, -0.000377) }, { 1.1, V3(-0.251, -2.33, 0.511) } } } },
		gallop = { B = { roll0 = 0.05, flat = 0.6, from = 0.15, sl = 0.0179, ext = 0.969, swing = { { -0.1, V3(0.425, -3.39, 3.86) }, { 0, V3(0.858, -3.63, 4.14) }, { 0.0931, V3(1.09, -2.8, 4.58) }, { 0.403, V3(1.04, -2.34, 3.93) }, { 0.709, V3(0.199, -4.59, 1.5) }, { 0.91, V3(-1.05, -5.01, -1.61) }, { 1, V3(0.05, -5.38, 6.44e-05) }, { 1.1, V3(-1.05, -5, 1.1) } } }, F = { roll0 = 0.05, flat = 0.596, from = 0.15, sl = 0.0635, ext = 0.92, swing = { { -0.1, V3(-0.498, -4.61, 1.59) }, { 0, V3(0.849, -2.89, 4.11) }, { 0.453, V3(1.71, -2.49, 3.35) }, { 0.638, V3(0.941, -3.22, 2.02) }, { 0.82, V3(0.302, -3.54, 1.38) }, { 0.91, V3(-0.863, -3.32, -0.619) }, { 1, V3(0.05, -4.59, 1.4e-05) }, { 1.1, V3(-0.865, -3.05, 1.91) } } } },
	},
	soft = { Tail = { 2.6, 0.6, 0.06 }, Tail2 = { 2.3, 0.5, 0.1 }, Tail3 = { 2.1, 0.5, 0.14 }, Tail4 = { 2, 0.45, 0.2 }, ManeL = { 2.6, 0.4, 0.08 }, ManeR = { 2.5, 0.4, 0.08 }, EarL = { 4, 0.35, 0.12 }, EarR = { 4, 0.35, 0.12 }, Jaw = { 3.6, 0.6, 0.06 } },
	lay = { { "Tail", "Tail2", 0.9 }, { "Tail2", "Tail3", 0.8 } },
	poses = {},
}
local P = Beast.poses
local function grow(one: any): number -- числа в studs сняты при росте 14,56, рост зависит от уровня питомца
	return one.look.height / 14.56
end
local SPRAY: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.9, life = 0.65, speed = 17, spread = 28, gravity = 50 }
local KICK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.7, life = 0.55, speed = 14, spread = 32, gravity = 56 }
local STAR: Make.Burst = { color = Color3.fromHex("E9DCFF"), color2 = Color3.fromHex("9B6BFF"), size = 0.3, life = 0.7, speed = 15, spread = 12, glow = 1, gravity = 6 }

---------------------------------------------------------------------------
-- Планета. own.sun: где её центр нужен в этом кадре (c, в осях земли под зверем) и насколько; own.held: то же, пока за неё держатся. Иначе висит за седоком над провалом
---------------------------------------------------------------------------
local HEART, RING = V3(0, 16.74, 0.3), 3 -- центр планеты и радиус кольца в модели
local CLEAR = 3.02 -- поворот кольца, при котором внизу нет осколков
local HOVER = CF(0, 15.6, 5.2) * A(2, 0, 0)
function Beast.plant(b: any, _: CFrame)
	local own, s = b.own, b.s
	local node = b.rig.nodes[b.index.Sun]
	local trunk = Kit.bone(b, "Body")
	local c = trunk * CF(-b.homes.Body) * CF(HOVER.Position * s) * CF(0, 0.12 * s * sin(b.t * 1.3), 0) * HOVER.Rotation * A(0.06 * sin(b.t * 0.9), 0.06 * sin(b.t * 1.1 + 1), 0)
	if own.sun then
		c = c:Lerp(own.sun.c, own.sun.w)
	end
	local held = own.held
	if held then
		if not held.now then -- отпустили на полпути: плывёт домой, а не прыгает
			held.w -= b.dt
		end
		local w = ease(held.w) -- летит над панцирем, а не сквозь него
		c = c:Lerp(held.c, w) + V3(0, 2.1 * w * (1 - w) * ((held.c.Position - c.Position) * V3(1, 0, 1)).Magnitude, 0)
		held.now = false
	end
	own.sun = nil
	own.whirl = (own.whirl or 0) + b.dt * (0.5 + 16 * (own.spun or 0))
	own.spun = (own.spun or 0) * math.exp(-b.dt * 1.7)
	if held and held.w > 0 then -- под руками и головой держит просвет между осколками кольца
		own.whirl += ((CLEAR - own.whirl + pi) % TAU - pi) * (1 - math.exp(-b.dt * 14 * min(1, held.w)))
	end
	-- Плывёт за телом с опозданием; когда её кто-то держит, идёт точно.
	local was: CFrame? = own.shone :: any
	local now = if was and b.dt > 0 then was:Lerp(c, 1 - math.exp(-b.dt * (14 + 60 * (if held then clamp(held.w, 0, 1) else 0)))):Orthonormalize() else c
	if was then
		local _, a = (was:Inverse() * now):ToAxisAngle()
		if abs(a) > 0.3 then
			now = Kit.turn(was.Rotation, now.Rotation, 0.3 / abs(a)) + now.Position
		end
	end
	own.shone = now
	local home = trunk * CF(b.homes.Sun - b.homes.Body)
	node.rot = home:Inverse() * now * A(0, 0, own.whirl) * CF(b.homes.Sun - HEART * s)
end

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
-- Хвост жалом вверх: low 0, как в покое, 1 вытянут назад; side вправо.
local function tail(o: Kit.Pose, low: number, side: number, sway: number, t: number)
	o.Tail = V3(-0.05 + 0.1 * low, side + sway * sin(t), 0)
	o.Tail2 = V3(0.35 * low, 0.6 * side + 0.9 * sway * sin(t - 0.6), 0)
	o.Tail3 = V3(0.55 * low, 0.5 * side + 0.8 * sway * sin(t - 1.2), 0)
	o.Tail4 = V3(0.6 * low, 0.4 * side + 0.7 * sway * sin(t - 1.8), 0)
end
local function ears(o: Kit.Pose, back: number, flick: number)
	o.EarL, o.EarR = V3(back + flick, 0, 0.1 * back), V3(back - flick, 0, -0.1 * back)
end
local function mane(o: Kit.Pose, puff: number, sway: number)
	o.ManeL, o.ManeR = V3(0, -0.14 * puff, -0.1 * puff + sway), V3(0, 0.14 * puff, 0.1 * puff + sway)
end
-- Стоит: дышит, как мехи, и отстукивает что-то своё хвостом.
local function breathe(o: Kit.Pose, t: number)
	local air = sin(t * 1.5)
	o.y, o.swell, o.pitch = 0.04 + 0.05 * air, 0.1 * air, 0.006 * air
	o.x, o.roll = 0.1 * sin(t * 0.6), -0.012 * sin(t * 0.6)
	o.nose, o.look, o.tilt = 0.03 * sin(t * 1.5 - 0.7), 0.16 * sin(t * 0.42) + 0.05 * sin(t * 1.1 + 1), 0.04 * sin(t * 0.6 + 2)
	o.jaw = 0.06 + 0.04 * air
	tail(o, 0.45, 0, 0.13, t * 1.1)
	ears(o, 0.04 * air, 0.2 * max(0, sin(t * 0.9) - 0.7) * sin(t * 22))
	mane(o, 0.25 * air, 0)
end
-- Круг 13 с: кивает в такт и притопывает передней; принюхался, фыркнул; встряхнул гривой.
local CYCLE = 13
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
	local t = (i.t + 11.5) % CYCLE
	local beat, sniff, toss = hill(t, 0.5, 1, 4, 4.5), hill(t, 6, 6.5, 7.6, 8), hill(t, 9.6, 9.8, 10.4, 10.8)
	o.look *= 1 - max(beat, toss)
	local nod = max(0, sin((t - 0.5) * pi * 2)) ^ 2 -- раз в секунду
	o.nose -= 0.14 * beat * nod
	o.y -= 0.05 * beat * nod
	local lift = beat * max(0, sin((t - 0.5) * pi * 2 + 1.4)) ^ 2
	o.Tail4 += V3(0.1 * beat * nod, 0, 0)
	o.rFR = 0.3 * lift
	o.nose += sniff * (0.1 + 0.05 * sin(t * 24)) - 0.25 * hill(t, 7.55, 7.65, 7.7, 8)
	o.jaw += 0.35 * hill(t, 7.55, 7.65, 7.7, 8)
	local r = sin(t * 19)
	o.look += 0.12 * toss * r
	o.tilt += 0.1 * toss * sin(t * 19 - 1)
	mane(o, 0.25 + toss, 0.14 * toss * sin(t * 19 - 1.5))
end
-- Шесть лап не задевают друг друга: средние идут шире крайних. На повороте круп заносит наружу, там средняя ещё шире, а задняя под брюхом.
local function spread(o: Kit.Pose, front: number, mid: number, back: number, i: Kit.Info)
	local l, r, out = clamp(-i.turn / 2.4, 0, 1), clamp(i.turn / 2.4, 0, 1), if i.dir < 0 then 1.4 else 0.9 -- пятится: ещё шире
	o.FL, o.FR = V3(-0.3 - 1.2 * r, 0, front), V3(-0.3 - 1.2 * l, 0, front)
	o.ML, o.MR = V3(out + l + 0.6 * r, 0, mid), V3(out + r + 0.6 * l, 0, mid)
	o.BL, o.BR = V3(-0.3 - 1.8 * l, 0, back), V3(-0.3 - 1.8 * r, 0, back)
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info) -- вразвалку, плечи ходят
	o.y = 0.1 + 0.08 * wave(p, 0.2, 2)
	o.x, o.roll = -0.22 * wave(p, 0.15), 0.035 * wave(p, 0.15)
	o.pitch, o.bend, o.twist = 0.008 * wave(p, 0.3, 2), 0.05 * wave(p, 0.3), 0.025 * wave(p, 0.3)
	o.nose, o.look, o.jaw = -0.04 + 0.04 * wave(p, 0.34, 2), -0.05 * wave(p, 0.3), 0.08
	tail(o, 0.5, 0, 0.13, TAU * p)
	ears(o, 0.08, 0)
	mane(o, 0.1 * wave(p, 0.3, 2), 0.05 * wave(p, 0.4))
	spread(o, 3.44, 3.13, 2.01, i)
end
function P.amble(o: Kit.Pose, p: number, i: Kit.Info) -- иноходь: качается с борта на борт, как лодка
	o.y = -0.15 + 0.13 * wave(p, 0.46, 2)
	o.x, o.roll = -0.16 * wave(p, 0.25), 0.045 * wave(p, 0.25)
	o.pitch, o.bend = 0.01 * wave(p, 0.3, 2), 0.04 * wave(p, 0.3)
	o.nose, o.jaw = 0.02 + 0.04 * wave(p, 0.58, 2), 0.16
	tail(o, 0.65 + 0.06 * wave(p, 0.5, 2), 0, 0.1, TAU * p)
	ears(o, 0.2 + 0.07 * wave(p, 0.6, 2), 0)
	mane(o, 0.3 * wave(p, 0.6, 2), 0.06 * wave(p, 0.4))
	spread(o, 3.57, 3.30, 2.18, i)
end
function P.gallop(o: Kit.Pose, p: number, i: Kit.Info) -- волна идёт сквозь всё тело: круп, середина, плечи
	o.y = 0.05 + 0.14 * wave(p, 0.95) + 0.06 * wave(p, 0.5, 3)
	o.z = -0.12 * wave(p, 0.3)
	o.pitch, o.arch = 0.045 * wave(p, 0.4), 0.05 * wave(p, 0.95)
	o.roll = 0.02 * wave(p, 0.1)
	o.nose, o.jaw = 0.06 - 0.05 * wave(p, 0.42), 0.3 + 0.12 * wave(p, 0.1)
	tail(o, 0.85 + 0.15 * wave(p, 0.65), 0, 0.06, TAU * p)
	ears(o, 0.45 + 0.1 * wave(p, 0.6), 0)
	mane(o, 0.5 * wave(p, 0.62), 0.04 * wave(p, 0.2))
	spread(o, 3.79, 4.8, 3.3, i)
end
local ALL = { "FL", "FR", "ML", "MR", "BL", "BR" }
local function legs(o: any, front: Vector3, mid: Vector3, back: Vector3, c: number, d: number)
	for _, k in ALL do
		local f = string.sub(k, 1, 1)
		o["f" .. k], o[k], o["c" .. k] = 1, if f == "F" then front elseif f == "M" then mid else back, if f == "F" then c else d
	end
end
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	o.dug = if i.own.dug then 1 else nil
	legs(o, keys({ { 0, V3(0, 0.6, -0.5) }, { 0.3, V3(0.3, 1.3, -1.3) }, { 0.65, V3(0.25, 0.9, -1.2) }, { 1, V3(0, 0.45, -0.5) } }, u), keys({ { 0, V3(0, 0.1, 0.4) }, { 0.35, V3(0.3, 0.9, 0.4) }, { 0.7, V3(0.2, 0.7, -0.2) }, { 1, V3(0, 0.35, -0.3) } }, u), keys({ { 0, V3(0, 0.5, 1) }, { 0.35, V3(0.25, 0.9, 1.4) }, { 0.7, V3(0.15, 0.8, 0.4) }, { 1, V3(0, 0.1, -0.3) } }, u), keys({ { 0, 0.6 }, { 0.4, 0.5 }, { 1, 0 } }, u), keys({ { 0, 0 }, { 0.4, 0.45 }, { 0.8, 0.3 }, { 1, 0 } }, u))
	o.y = keys({ { 0, -0.5 }, { 0.25, -0.15 }, { 0.5, 0.05 }, { 1, 0 } }, u)
	o.pitch = keys({ { 0, 0.12 }, { 0.35, 0.09 }, { 0.7, -0.02 }, { 1, -0.07 } }, u)
	o.nose, o.jaw = 0.08, 0.35
	tail(o, keys({ { 0, 0.9 }, { 0.5, 0.5 }, { 1, 0.1 } }, u), 0, 0.05, i.t * 5)
	ears(o, keys({ { 0, 0.5 }, { 1, -0.2 } }, u), 0)
	mane(o, keys({ { 0, -0.5 }, { 0.5, 0.3 }, { 1, 1 } }, u), 0)
end
function P.land(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
	o.y, o.pitch = -0.75, -0.02
	o.nose, o.jaw = -0.08, 0.3
	tail(o, 0.9, 0, 0.1, i.t * 2)
	ears(o, 0.35, 0)
	mane(o, -0.8, 0)
end

function Beast.rest(b: Kit.Body, side: number): Vector3 -- держится за гриву перед собой
	local g = b.look.grip[1]
	return Kit.bone(b, "Neck") * (V3(g.X * side, g.Y, g.Z) * b.s - b.homes.Neck)
end

---------------------------------------------------------------------------
-- Трюк «ба-дум-тсс»
---------------------------------------------------------------------------
local LONG = 4.6
local ROLL: { { any } } = { -- когда бьёт какая лапа; последние четыре по трое
	{ 0.45, "FL" }, { 0.61, "FR" }, { 0.76, "ML" }, { 0.9, "MR" }, { 1.03, "BL" }, { 1.15, "BR" }, { 1.27, "FL" }, { 1.38, "FR" }, { 1.48, "ML" }, { 1.58, "MR" }, { 1.68, "BL" }, { 1.78, "BR" },
	{ 1.92, "FL", "MR", "BL" }, { 2.06, "FR", "ML", "BR" }, { 2.2, "FL", "MR", "BL" }, { 2.34, "FR", "ML", "BR" },
}
local BA, DUM, TSS = 2.84, 3.04, 3.34
local BACK = 4.2 -- планета и хвост пошли на место
function P.trick(o: Kit.Pose, _: number, i: Kit.Info)
	local t, own = (i.own.trick or 0) * LONG, i.own
	local way = -(own.view or 1)
	breathe(o, i.t)
	local calm = 1 - hill(t, 0, 0.15, LONG - 0.35, LONG)
	o.look, o.tilt, o.roll, o.x = o.look * calm, o.tilt * calm, o.roll * calm, o.x * calm
	local q: any = o
	local low = hill(t, 0.05, 0.32, 2.4, 2.6) + hill(t, DUM - 0.05, DUM + 0.05, 3.7, LONG - 0.1)
	local hold = hill(t, 0.05, 0.25, 3.5, 3.75)
	for _, k in ALL do
		q["f" .. k], q[k] = hold, V3(0, 0, 0)
	end
	o.y -= 0.3 * low
	local rock = 0
	for n, hit in ROLL do
		local at: number = hit[1]
		local w = hill(t, at - 0.24, at - 0.1, at - 0.07, at)
		for m = 2, #hit do
			local k: string = hit[m]
			q[k] += V3(0, (if n > 12 then 2.2 else 3.3) * w, -0.9 * w)
			q["c" .. k] = (q["c" .. k] or 0) + 0.25 * w
		end
		local thump = hill(t, at - 0.01, at + 0.04, at + 0.05, at + 0.16)
		o.y -= 0.12 * thump
		if #hit == 2 then
			rock += (if string.sub(hit[2], 2) == "L" then 1 else -1) * (w - 0.5 * thump)
		end
		o.nose -= (if n > 12 then 0.1 else 0.13) * thump
	end
	o.roll -= 0.035 * rock
	-- Встал на четыре задние, обе передние вверху: ба, дум.
	local rear = keys({ { 2.34, 0 }, { 2.7, 1 }, { 2.76, 1 }, { BA, 0.62 }, { BA + 0.09, 0.66 }, { DUM, 0 } }, t)
	local left, right = hill(t, 2.38, 2.64, BA - 0.07, BA), hill(t, 2.38, 2.64, DUM - 0.08, DUM)
	o.pitch += 0.25 * rear
	o.FL += V3(0.7 * left, 4.2 * left, -2.2 * left)
	o.FR += V3(0.7 * right, 4.2 * right, -2.2 * right)
	o.cFL, o.cFR = (o.cFL or 0) + 0.3 * left, (o.cFR or 0) + 0.3 * right
	local boom = hill(t, DUM - 0.01, DUM + 0.06, DUM + 0.08, DUM + 0.3) + 0.6 * hill(t, BA - 0.01, BA + 0.05, BA + 0.06, BA + 0.18)
	o.y -= 0.22 * boom
	-- Глаза: косится на седока, прицелился, а после «тсс» оборачивается и ждёт смеха.
	local sly, grin = hill(t, 0.05, 0.3, 0.9, 1.2), hill(t, TSS + 0.08, TSS + 0.3, BACK, LONG - 0.05)
	o.look += way * (-0.4 * sly - 0.5 * grin)
	o.tilt += way * (0.12 * sly + 0.18 * grin)
	o.nose += 0.12 * rear - 0.12 * boom + 0.08 * grin
	o.jaw += 0.5 * rear + 0.35 * grin + 0.05 * grin * sin(t * 21)
	ears(o, 0.35 * rear - 0.25 * grin, 0.2 * grin * sin(t * 21))
	mane(o, 0.4 + 0.8 * rear - 0.6 * boom + 0.3 * grin, 0)
	-- Хвост замахнулся и жалом по кольцу.
	local cock = keys({ { 2.3, 0 }, { 2.95, 1 }, { TSS - 0.13, 1.1 }, { TSS, -0.25 }, { TSS + 0.1, 0.1 }, { TSS + 0.3, 0.35 }, { BACK, 0.45 }, { LONG, 0.45 } }, t)
	local out = ease(t / 0.4) * (1 - ease((t - BACK) / 0.35))
	tail(o, 0.45 * (1 - out) + out * (if t < 2.3 then 0.15 + 0.08 * sin(t * 13) else cock), 0, 0.13 * (1 - out), i.t * 1.1)
	-- Планета плашмя под жалом; от удара качается, как тарелка.
	local after = t - TSS
	local ring = if after > 0 then math.exp(-2.6 * after) else 0
	;(own :: any).chime = { w = out, c = CF(0, 19 + 0.5 * out - 0.5 * ring * math.cos(after * 15), 4.8) * A(1.8 + 0.42 * ring * sin(after * 15), 0.3 * ring * sin(after * 11), 0) }
end
Beast.trick = { long = LONG, sound = 0.09, event = "soft" }
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local own, base: CFrame = b.own, one.at
	local way = -(own.view or 1)
	if u < 0.03 then
		own.lit = 0
	end
	if own.chime then
		local c: CFrame = own.chime.c
		own.sun = { c = Kit.bone(b, "Body") * CF(-b.homes.Body) * CF(c.Position * b.s) * c.Rotation, w = own.chime.w }
	end
	local n = 0
	for _, hit in ROLL do
		n += if t >= hit[1] then 1 else 0
	end
	n += (if t >= BA then 1 else 0) + (if t >= DUM then 1 else 0) + (if t >= TSS then 1 else 0)
	local function stomp(key: string, count: number)
		local l = b.homes["Leg" .. key .. "3"]
		local at = base * CF(l.X, 0.2, l.Z - 1.4 * b.s)
		for m = -1, 1 do
			Fx.burst(at * A(0, m * 2.1, 0) * A(0.9, 0, 0), count, KICK)
		end
	end
	if n > own.lit then
		own.lit = n
		if n <= #ROLL then
			local hit = ROLL[n]
			for m = 2, #hit do
				stomp(hit[m], if n > 12 then 1 else 2)
			end
			Kit.hit(b, (if n > 12 then 0.5 else 0.35) * b.s)
			tools.hear(base.Position, if n > 12 then "land" else "tok", if n > 12 then 0.95 + 0.04 * n % 2 else 0.62 + 0.05 * ((n - 1) % 6), if n > 12 then 0.5 else 0.6)
		elseif n <= #ROLL + 2 then
			stomp(if n == #ROLL + 1 then "FL" else "FR", 5)
			tools.puff((base * CF((if n == #ROLL + 1 then -3 else 3) * grow(one), 0.3, -4 * grow(one))).Position, 1.7)
			tools.hear(base.Position, "land", if n == #ROLL + 1 then 0.8 else 0.62, 0.9)
			Kit.hit(b, (if n == #ROLL + 1 then 1.2 else 2) * b.s)
			if n == #ROLL + 2 then
				Kit.quake(b, 26, 3)
			end
		else -- звёзды сыплются с кольца по кругу
			local sun = base * (own.shone or Kit.seat(b))
			for m = 0, 9 do
				Fx.burst(sun * A(0, 0, m * TAU / 10) * CF(RING * b.s, 0, 0) * A(0, -pi / 2, 0), 2, STAR)
			end
			own.spun = 1
			tools.hear(base.Position, "crystal", 1.5, 0.9)
			tools.hear(base.Position, "glass", 1.25, 0.5)
		end
	end
	-- Седок играет вместе с ним: дробь в воздухе, обе руки вверх, «ба», «дум» по очереди, на «тсс» пальцем назад, на планету; смеётся.
	local drum, both = hill(t, 0.15, 0.4, 2.36, 2.5), hill(t, 2.38, 2.62, DUM, DUM + 0.1)
	local tss, glad = hill(t, TSS - 0.16, TSS, TSS + 0.3, TSS + 0.55), hill(t, TSS + 0.45, TSS + 0.65, LONG - 0.35, LONG - 0.05)
	local function stick(odd: number): number -- поднята перед своим ударом
		local w = 0
		for m, hit in ROLL do
			if m % 2 == odd then
				w += hill(t, hit[1] - 0.17, hit[1] - 0.07, hit[1] - 0.05, hit[1])
			end
		end
		return min(1, w)
	end
	local l = V3(0.45, -0.75 + 0.75 * stick(1), -1.15)
	local r = V3(0.45, -0.75 + 0.75 * stick(0), -1.15)
	local lUp, rUp = hill(t, 2.38, 2.62, BA - 0.07, BA), hill(t, 2.38, 2.62, DUM - 0.07, DUM)
	l = l:Lerp(V3(0.6, -0.5, -1.1):Lerp(V3(0.75, 1.45, -0.1), lUp), both)
	r = r:Lerp(V3(0.6, -0.5, -1.1):Lerp(V3(0.75, 1.45, -0.1), rUp), both)
	local free = min(1, drum + both)
	hands.lh, hands.rh = { free = max(free, glad) }, { free = max(free, tss) }
	local ha = sin(t * 18)
	s.lh = s.lh:Lerp(l, free):Lerp(V3(0.55, -0.9 + 0.2 * ha, -0.75), glad)
	s.rh = s.rh:Lerp(r, free):Lerp(V3(0.8, 0.95, 0.75), tss)
	s.back += V3(0.06 * drum - 0.14 * hill(t, 2.38, 2.62, BA - 0.05, BA + 0.05) + 0.25 * hill(t, DUM - 0.02, DUM + 0.06, DUM + 0.08, DUM + 0.26) + 0.14 * glad + 0.05 * glad * ha, -0.35 * tss, 0)
	s.look += V3(-0.55 * tss + 0.3 * way * glad, -0.1 * drum + 0.2 * both + 0.15 * tss - 0.05 * glad, 0.05 * drum * sin(t * 24))
	s.hip += V3(0, 0.25 * hill(t, DUM, DUM + 0.11, DUM + 0.13, DUM + 0.26), 0)
end

---------------------------------------------------------------------------
-- Посадка: планета опустилась к игроку, он взялся за кольцо, она подняла его на загривок и вернулась
---------------------------------------------------------------------------
local X0, Z0 = 7.6, -5.2 -- где стоит игрок: у гривы, лицом к ней, studs
local LIFT, LET, SAT = 0.22, 0.98, 1.1 -- оторвался от снега, отпустил кольцо, сел
local OVER = 2.25 -- насколько кольцо над корнем тела, в мерках игрока
function Beast.berth(one: any): CFrame
	local side, g = one.side, grow(one)
	return (CF(side * X0 * g, 0, Z0 * g) * A(0, side * pi / 2, 0)):Inverse()
end
-- Планета над седоком: hip, где низ его тела (левая сторона, studs), yaw: куда он смотрит. Кольцо стоит поперёк его взгляда.
local function above(one: any, hip: Vector3, yaw: number): CFrame
	local c = CF(hip + V3(0, one.doll.d.stand + OVER * one.doll.k + RING * one.body.s, 0)) * A(0, yaw, 0)
	return if one.side > 0 then CF(-c.X, c.Y, c.Z) * A(0, -yaw, 0) else c
end
local function ring(one: any, side: number): Vector3 -- где на кольце кисть, как для левой стороны; side в осях игрока
	local now: CFrame = one.body.own.shone :: any
	if one.side > 0 then
		local _, yaw = now:ToEulerAnglesYXZ()
		now = CF(-now.X, now.Y, now.Z) * A(0, -yaw, 0)
	end
	local a = 0.34 * side
	return now * V3(RING * one.body.s * sin(a), -RING * one.body.s * math.cos(a), 0)
end
local function bowed(o: Kit.Pose, w: number) -- припал на брюхо, загривок ниже
	o.y -= 1.35 * w
	o.nose -= 0.16 * w
end
function P.board(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = i.own.board or 0, i.own.side or -1
	breathe(o, i.t)
	local down = ease((t + 0.3) / 0.5) * (1 - ease((t - SAT - 0.1) / 0.45))
	local sag = hill(t, SAT - 0.02, SAT + 0.09, SAT + 0.12, SAT + 0.4)
	bowed(o, down)
	o.y -= 0.2 * sag
	o.look = side * keys({ { -0.3, 0 }, { 0.1, 0.12 }, { 0.9, 0.05 }, { 1.3, 0 } }, t)
	o.tilt = -side * 0.1 * hill(t, -0.2, 0.1, 0.5, 0.9)
	o.nose += 0.2 * hill(t, 0.15, 0.6, SAT - 0.1, SAT + 0.1) -- следит за планетой глазами
	o.jaw += 0.12 * down
	tail(o, 0.45 - 0.2 * down, 0, 0.16, i.t * 1.4)
	ears(o, -0.15 * down + 0.3 * sag, side * 0.12 * down)
	mane(o, 0.5 * down - 0.9 * sag, 0)
end
Beast.board = { view = 1.25, long = 1.68, root = 0.4, free = 1.36, sat = SAT, weight = 1.6, pose = function(one: any, t: number): (string?, number)
	one.body.own.board, one.body.own.side = t, one.side
	return if t < 1.62 then "board" else nil, if t < 1.62 then 0.34 else 0.28
end }
local DIG = 0.4
function Beast.arrive(one: any, base: CFrame, dt: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local left = one.gap - t
	local want: string?, swift = nil, 0.18
	b.own.side = one.side
	local way = one.way
	if way and abs(way.turn) > 2.6 then
		way.turn = if abs(way.turn) > 3.6 then way.turn - TAU * (if way.turn > 0 then 1 else -1) else way.turn -- доворачивает короткой стороной и начинает сразу
		way.out, way.late = 0, 0
	end
	if not one.hits.dig then -- и не крутится на месте: не быстрее 3,8 рад/с
		local _, yaw = base:ToEulerAnglesYXZ()
		local off = (yaw - (one.face or yaw) + pi) % TAU - pi
		one.face = (one.face or yaw) + clamp(off, -3.8 * dt, 3.8 * dt)
		base = CF(base.Position) * A(0, one.face, 0)
	else
		local p = one.start.Position
		local w = if t < DIG then ease(t / DIG) else 1 - ease((t - DIG) / 0.3)
		tools.mound(one, p, w, if t < DIG then w * sin(t * 46) else 0, 2.4 * grow(one))
		if t > DIG and not one.hits.out then
			one.hits.out = true
			tools.blast(p)
		end
		local j = (t - DIG) / 0.5
		if j < 1 then
			b.own.leap = clamp(0.1 + 0.9 * j, 0, 1)
			base *= CF(0, -27 * grow(one) * (1 - ease((j + 0.1) / 0.7)) + 2 * max(0, sin(pi * clamp((j - 0.1) / 0.9, 0, 1))), 0)
			want, swift = "air", 0.05
			b.own.dug = j < 0.55
		elseif not one.hits.down then
			one.hits.down = true
			Kit.hit(b, 5 * b.s)
			tools.puff(base.Position, 2.2)
			tools.hear(base.Position, "land", 0.65, 1)
		end
	end
	if left < 0.6 then -- планета уже летит к игроку
		b.own.held = { c = above(one, V3(-X0, 0, Z0) * grow(one), -pi / 2), w = (0.6 - left) / 0.6, now = true }
	end
	if left < 0.16 and want == nil then
		b.own.board = -left
		want, swift = "board", 0.26
	end
	return base, want, swift
end
function Beast.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any) -- хлопает ритм, зверь топает в ответ
	local s, how = Saddle.call(one, t, left + 0.35, at)
	how.reach = 0
	local w = hill(-left, -0.95, -0.75, -0.3, -0.05)
	local clap = math.abs(sin((left - 0.3) * 13))
	s.lh, s.rh = s.lh:Lerp(V3(-0.35 + 0.4 * clap, -0.05, -1.15), w), s.rh:Lerp(V3(-0.35 + 0.4 * clap, -0.05, -1.15), w)
	s.back += V3(0.06 * w * (1 - clap), 0, 0)
	local up = ease((0.25 - left) / 0.3) -- поднял руки навстречу кольцу
	s.lh, s.rh = s.lh:Lerp(V3(0.35, 1.3, -0.45), up), s.rh:Lerp(V3(0.35, 1.3, -0.45), up)
	s.look += V3(0, 0.45 * up, 0)
	return s, how
end
local function holds(one: any): (Vector3, Vector3)
	local near, far = Beast.rest(one.body, one.side), Beast.rest(one.body, -one.side)
	if one.side > 0 then
		near, far = V3(-near.X, near.Y, near.Z), V3(-far.X, far.Y, far.Z)
	end
	return near, far
end
function Beast.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, g = one.body, one.doll.k, grow(one)
	local ride = Saddle.sit(one)
	if one.side > 0 then
		ride = Stance.flip(ride)
	end
	local function v(p: Vector3): Vector3
		return p / k
	end
	local function l(p: Vector3): Vector3
		return V3(-p.X, p.Y, p.Z) / k
	end
	local yaw = -pi / 2
	local G = V3(-X0, 0, Z0) * g
	local stiff = not one.doll.d.knees
	local dip = if stiff then 0.12 else 0.4
	local seat = ride.hip * k
	local hip: any = { { 0, v(G) }, { 0.1, v(G + V3(0, -dip * k, 0)) }, { LIFT, v(G + V3(0, 0.25, 0)) }, { 0.42, v(V3(-(X0 + 0.5) * g, 0.45 * seat.Y, (Z0 - 0.3) * g)) }, { 0.64, v(V3(-0.82 * X0 * g, seat.Y + 1, 0.5 * (Z0 * g + seat.Z))) }, { 0.84, v(seat + V3(-0.9, 1.7, -0.1)) }, { LET, v(seat + V3(-0.1, 0.9, 0)) }, { SAT, ride.hip } }
	local lean: any = { { 0, V3(0, yaw, 0) }, { LIFT, V3(0, yaw, 0) }, { 0.42, V3(0.25, yaw, 0) }, { 0.64, V3(-0.15, yaw * 0.8, 0.1) }, { 0.84, V3(-0.25, yaw * 0.15, 0) }, { SAT, ride.lean } }
	local now = Stance.play({ hip = hip, lean = lean } :: any, clamp(t, 0, SAT), ride)
	-- Ноги висят от таза: лягнул воздух, поджал над гривой, расставил и сел верхом.
	local h = now.hip * k
	local f = A(0, now.lean.Y, 0)
	local function hung(x: number, y: number, z: number): Vector3
		return h + f * V3(x, y, z)
	end
	local S: any = {
		hip = hip, lean = lean,
		back = { { 0, Vector3.zero }, { 0.1, V3(-0.05, 0, 0) }, { 0.42, V3(-0.15, 0, 0) }, { 0.84, V3(0.1, 0, 0) }, { SAT, ride.back } },
		look = { { 0, V3(yaw, 0.4, 0) }, { 0.3, V3(yaw, 0.45, 0) }, { 0.64, V3(yaw * 0.8, -0.3, 0) }, { 0.86, V3(0, -0.35, 0) }, { SAT, ride.look } },
		lf = { { 0, l(G + V3(0.02, 0, -0.45)) }, { LIFT, l(G + V3(0.02, 0, -0.45)) }, { 0.36, l(hung(-0.45, 0.25, 0.35)) }, { 0.5, l(hung(-0.45, 0.7, -0.5)) }, { 0.66, l(hung(-0.55, 1.35, -0.7)) }, { 0.86, l(hung(-1.1, 1.1, -1.2)) }, { SAT, ride.lf } },
		rf = { { 0, v(G + V3(-0.02, 0, 0.45)) }, { LIFT - 0.03, v(G + V3(-0.02, 0, 0.45)) }, { 0.36, v(hung(0.45, 0.4, 0.75)) }, { 0.5, v(hung(0.45, 0.6, 0.1)) }, { 0.66, v(hung(0.55, 1.45, -0.6)) }, { 0.86, v(hung(1.1, 1.1, -1.2)) }, { SAT, ride.rf } },
		lt = { { 0, V3(yaw + 0.1, 0, 0) }, { 0.42, V3(yaw + 0.1, 0.4, 0) }, { 0.66, V3(yaw * 0.8 + 0.1, 0.2, 0) }, { 0.86, V3(0.4, 0.2, 0) }, { SAT, ride.lt } },
		rt = { { 0, V3(0.1 - yaw, 0, 0) }, { 0.42, V3(0.1 - yaw, 0.5, 0) }, { 0.66, V3(0.1 - yaw * 0.8, 0.2, 0) }, { 0.86, V3(0.4, 0.2, 0) }, { SAT, ride.rt } },
		lh = { { 0, V3(0.35, 1.3, -0.45) }, { 0.12, V3(0.3, 1.6, -0.1) }, { LET, V3(0.3, 1.6, -0.1) }, { LET + 0.12, V3(1, 0.5, -0.6) }, { SAT + 0.12, ride.lh } },
		rh = { { 0, V3(0.35, 1.3, -0.45) }, { 0.12, V3(0.3, 1.6, -0.1) }, { LET, V3(0.3, 1.6, -0.1) }, { LET + 0.12, V3(1, 0.5, -0.6) }, { SAT + 0.12, ride.rh } },
	}
	local s = if t < SAT + 0.12 then Stance.play(S, t, ride) else ride
	if t >= SAT - 0.02 and not stiff then
		local sag = hill(t, SAT - 0.02, SAT + 0.08, SAT + 0.1, SAT + 0.3)
		s.back += V3(0.28 * sag, 0, 0)
		s.look += V3(0, -0.15 * sag, 0)
	end
	b.own.held = { c = above(one, if t < LIFT then G + V3(0, 0.25 * ease((t - 0.1) / (LIFT - 0.1)), 0) elseif t < LET then h else seat + V3(-0.1, 0.9 + 3 * (t - LET), 0), now.lean.Y), w = 1 - (t - LET) / 0.5, now = true }
	for n, at in { LIFT, SAT } do
		if t > at and not one.hits["s" .. n] then
			one.hits["s" .. n] = true
			tools.hear(one.goal.Position, if n == 2 then "land" else "whoosh", if n == 2 then 1.1 else 1.3, 0.5)
			if n == 1 then
				tools.puff(one.goal * V3(one.side * X0 * g, 0.2, Z0 * g), 0.6)
			end
		end
	end
	local near, far = holds(one)
	local held = if t < LET then ease((t - 0.02) / 0.1) else 0
	local down = ease((t - SAT + 0.02) / 0.14)
	return s, {
		step = true,
		lh = if t < LET + 0.04 then { at = ring(one, -1), n = V3(0, 0.2, -1), w = held } else { at = near, n = V3(-0.3, 0.7, -0.4), w = down },
		rh = if t < LET + 0.04 then { at = ring(one, 1), n = V3(0, 0.2, -1), w = held } else { at = far, n = V3(0.3, 0.7, -0.4), w = down },
	}
end

---------------------------------------------------------------------------
-- Сход: планета подхватила седока с загривка и спустила на снег, как парашют
---------------------------------------------------------------------------
local QUICK = 1.28 / 1.19 -- запись на 1,28 с, управление отдаётся раньше 1,2
local TAKE, DOWN = 0.21, 0.92 -- взялся, встал на снег
function P.ramp(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = (i.own.ramp or 0) * QUICK, i.own.side or -1
	breathe(o, i.t)
	local down = hill(t, 0, 0.3, 0.6, 1.05)
	bowed(o, 0.8 * down)
	o.look = side * keys({ { 0, 0 }, { 0.4, 0.15 }, { 0.8, -0.1 }, { 1.28, -0.3 } }, t)
	o.nose += 0.12 * hill(t, 0, 0.2, 0.3, 0.7)
	o.tilt = -side * 0.1 * down
	tail(o, 0.45 - 0.2 * down, 0, 0.16, i.t * 1.4)
	ears(o, 0, side * 0.12 * down)
	mane(o, 0.5 * down, 0)
end
Beast.leave = { long = 1.19, off = 0.4, feet = 0.84, pose = function(one: any, t: number): (string?, number)
	one.body.own.ramp, one.body.own.side = t, one.side
	return "ramp", 0.2
end }
local AWAY, ASIDE = 9, -5
function Beast.spot(one: any): CFrame
	return CF(one.side * min(AWAY * max(0.85, grow(one)), (one.free or 99) - 1), 0, ASIDE * grow(one)) * A(0, one.side * 1.3, 0)
end
function Beast.slide(one: any, t: number): (Stance.Spec, any)
	t *= QUICK
	local b, k, g = one.body, one.doll.k, grow(one)
	local ride = Saddle.sit(one)
	if one.side > 0 then
		ride = Stance.flip(ride)
	end
	local function v(p: Vector3): Vector3
		return p / k
	end
	local function l(p: Vector3): Vector3
		return V3(-p.X, p.Y, p.Z) / k
	end
	local yaw = -1.3 -- лицом к зверю
	local X, Z = -min(AWAY * max(0.85, g), (one.free or 99) - 1), ASIDE * g
	local f0 = A(0, yaw, 0)
	local r0, l0 = V3(X, 0, Z) + f0 * V3(0.45, 0, 0), V3(X, 0, Z) + f0 * V3(-0.45, 0, 0)
	local seat = ride.hip * k
	local hip: any = { { 0, ride.hip }, { TAKE, v(seat + V3(-0.1, 0.6, 0)) }, { 0.28, v(seat + V3(-1.5, 1.35, -0.1)) }, { 0.43, v(V3(0.68 * X, seat.Y - 0.1, Z)) }, { 0.6, v(V3(0.94 * X, seat.Y * 0.62, Z)) }, { 0.76, v(V3(X, seat.Y * 0.27, Z)) }, { DOWN, v(V3(X, 0.02, Z)) }, { 1, v(V3(X, -0.5, Z)) }, { 1.06, v(V3(X, -0.48, Z)) }, { 1.28, v(V3(X, 0, Z)) } }
	local lean: any = { { 0, ride.lean }, { TAKE, V3(0, 0, 0) }, { 0.32, V3(-0.1, yaw * 0.4, 0) }, { 0.48, V3(-0.2, yaw, 0) }, { 0.66, V3(0.05, yaw, 0) }, { 0.94, V3(0.22, yaw, 0) }, { 1.28, V3(0, yaw, 0) } }
	local now = Stance.play({ hip = hip, lean = lean } :: any, t, ride)
	local h = now.hip * k
	local f = A(0, now.lean.Y, 0)
	local function hung(x: number, y: number, z: number): Vector3
		return h + f * V3(x, y, z)
	end
	local S: any = {
		hip = hip, lean = lean,
		back = { { 0, ride.back }, { TAKE, V3(-0.1, 0, 0) }, { 0.5, V3(0, 0, 0) }, { 0.96, V3(0.3, 0, 0) }, { 1.28, Vector3.zero } },
		look = { { 0, ride.look }, { TAKE, V3(0, 0.4, 0) }, { 0.4, V3(yaw * 0.7, -0.3, 0) }, { 0.8, V3(yaw, -0.1, 0) }, { 1.28, V3(yaw, 0.25, 0) } },
		lf = { { 0, ride.lf }, { 0.07, l(hung(-1.3, 1.75, -1.6)) }, { TAKE, l(hung(-1.1, 1.5, -1.3)) }, { 0.32, l(hung(-0.9, 1.5, -0.7)) }, { 0.48, l(hung(-0.45, 0.9, -0.5)) }, { 0.66, l(hung(-0.45, 0.4, -0.15)) }, { 0.8, l(hung(-0.45, 0.1, -0.1)) }, { DOWN, l(l0), hold = true }, { 1.28, l(l0) } },
		rf = { { 0, ride.rf }, { 0.07, v(hung(1.3, 1.75, -1.6)) }, { TAKE, v(hung(1.1, 1.5, -1.3)) }, { 0.32, v(hung(0.8, 1.6, -0.5)) }, { 0.48, v(hung(0.45, 1, 0.1)) }, { 0.66, v(hung(0.45, 0.5, 0.3)) }, { 0.8, v(hung(0.45, 0.2, 0.1)) }, { DOWN + 0.03, v(r0), hold = true }, { 1.28, v(r0) } },
		lt = { { 0, ride.lt }, { 0.32, V3(yaw * 0.4 + 0.2, 0.2, 0) }, { 0.5, V3(yaw + 0.1, 0.3, 0) }, { DOWN, V3(yaw + 0.1, 0, 0) }, { 1.28, V3(yaw + 0.1, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.32, V3(0.2 - yaw * 0.4, 0.2, 0) }, { 0.5, V3(0.1 - yaw, 0.4, 0) }, { DOWN, V3(0.1 - yaw, 0, 0) }, { 1.28, V3(0.1 - yaw, 0, 0) } },
		lh = { { 0, ride.lh }, { TAKE, V3(0.3, 1.6, -0.1) }, { DOWN, V3(0.3, 1.6, -0.1) }, { 0.98, V3(0.8, 0.2, -0.4) }, { 1.28, V3(0.3, -1.65, 0) } },
		rh = { { 0, ride.rh }, { TAKE, V3(0.3, 1.6, -0.1) }, { DOWN, V3(0.3, 1.6, -0.1) }, { 0.98, V3(0.8, 0.2, -0.4) }, { 1.28, V3(0.3, -1.65, 0) } },
	}
	local s = Stance.play(S, t, ride)
	b.own.held = { c = above(one, if t < DOWN then h else V3(X, 2 * (t - DOWN), Z), now.lean.Y), w = min(t / TAKE, 1 - (t - DOWN) / 1.08), now = true }
	local held = ease((t - 0.08) / 0.09) * (1 - ease((t - DOWN + 0.02) / 0.08))
	return s, { step = true, lh = { at = ring(one, -1), n = V3(0, 0.2, -1), w = held }, rh = { at = ring(one, 1), n = V3(0, 0.2, -1), w = held } }
end

---------------------------------------------------------------------------
-- Прощание: кивнул и приподнял планету над головой, как шляпу; побежал и ушёл в снег
---------------------------------------------------------------------------
function P.bye(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = i.own.bid or 0, i.own.side or -1
	breathe(o, i.t)
	local nod = hill(t, 0.3, 0.5, 0.72, 0.98)
	o.look = side * -0.3 * hill(t, -0.3, 0, 0.9, 1.15)
	o.nose -= 0.24 * nod
	o.y -= 0.2 * nod
	o.jaw += 0.2 * nod
	tail(o, 0.45, 0, 0.2, i.t * 2)
	mane(o, 0.5 * nod, 0)
	;(i.own :: any).hat = V3(hill(t, 0, 0.32, 0.8, 1.1), nod, 0)
end
function Beast.depart(s: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = s.body
	local look, own, t = b.look, b.own, s.t
	own.bid = t
	local go = t - 1.2
	local hat = own.hat :: any
	if hat and go < 0.2 then
		own.sun = { c = Kit.bone(b, "Neck") * CF(-b.homes.Neck) * CF(V3(0, 18.6 + 2.4 * hat.Y, -6.5 - 0.8 * hat.Y) * b.s) * A(1.35 - 0.45 * hat.Y, 0, 0), w = hat.X }
	end
	if go <= 0 then
		return s.at, "bye", 0.16, false
	end
	-- Широкий, а игрок стоит у самого бока: сперва вперёд и боком от него, поворот потом, иначе круп проедет по игроку.
	s.v = min(look.run * 0.8, s.v + 30 * dt)
	local aside = -s.side * 8 * ease(go / 0.25) * ease((1 - go) / 0.4) * dt
	local curve = clamp(s.turn * 6, -3, 3) * ease((go - 0.6) / 0.3) * dt
	s.turn -= curve
	local dive = clamp((go - 1.3) / 0.9, 0, 1)
	s.at = s.at * A(0, curve, 0) * CF(aside, 0, -s.v * (1 - 0.6 * ease(dive / 0.6)) * dt)
	if dive <= 0 then
		return s.at, nil, 0.22, false
	end
	-- Гора уходит под снег носом вперёд, последним жало.
	own.leap = 0.3 + 0.5 * dive
	if not s.threw and dive > 0.25 then
		s.threw = true
		tools.blast(s.at * V3(0, 0, -9 * b.s))
		tools.hear(s.at.Position, "snow_shake", 0.9, 0.9)
	end
	return s.at * CF(0, 1.8 * sin(pi * min(1, dive * 1.6)) * grow(b) - 31 * grow(b) * ease((dive - 0.15) / 0.85) ^ 1.2, 0) * A(0.22 * ease(dive / 0.25) - 0.75 * ease((dive - 0.15) / 0.5), 0, 0), "dive", 0.1, dive >= 1
end
function P.dive(o: Kit.Pose, p: number, i: Kit.Info)
	P.air(o, p, i)
	o.dug = 1
	tail(o, 0.4, 0, 0.12, i.t * 7)
end
function Beast.thud(one: any, power: number, tools: any)
	local base: CFrame, s = one.at, one.body.s
	for n = 0, 7 do
		Fx.burst(base * A(0, n * pi / 4, 0) * CF(0, 0.3, -5.5 * s) * A(-0.8, 0, 0), 2 + math.floor(3 * power), KICK)
	end
	tools.puff(base.Position + V3(0, 0.3, 0), 1.6 + power)
end
function Beast.footfall(b: Kit.Body, _: string, at: Vector3, _: number, _: any)
	if b.info.speed > 0.5 * b.look.run then
		Fx.burst(CF(at + V3(0, 0.2, 0)) * (b.base :: CFrame).Rotation * A(0.7, 0, 0), 2, KICK)
	end
end

return Beast :: Kit.Look
