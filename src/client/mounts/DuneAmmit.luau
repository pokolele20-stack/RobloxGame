--!strict
-- Песчаная Аммат. Характер: придворная особа. Голова крокодила, плечи льва, зад бегемота, и всё это несёт корону: шествует, задрав нос, а зад на бегу живёт своей жизнью. Главный миг: усаживается статуей и обмахивает седока хвостом, как опахалом, пока корона не съедет на глаза.
-- Как двигаются львица и бегемот: лапы мягкие, плечи по очереди выше спины; тяжёлый галоп с длинным толчком задних, круп подскакивает позже плеч; бегемот быстро перебирает ногами и не отрывается высоко.
-- Числа в мерках и радианах модели (assets/models/dune_ammit.json), что значит каждое, сказано в Kit.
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
	firm = true, toe = 0.3, peel = 0.2, near = 0.94, height = 8.88, loft = 0.2, run = 31, nose = 5.4, zoom = 22, bounce = 13, start = 0.5, wide = 2.1, turn = 0.9, room = 9, spring = 0.9, soak = 0.5, touch = 0.43, close = 0.8, way = -1, bye = true,
	hinge = V3(0, 3.4, 1.2), on = "Chest", seat = V3(0, 4.86, 0.75), hang = V3(2.3, -1.85, -0.2), grip = { V3(0.8, 5.75, -0.75) },
	pad = { { 0, 5.17, 0.4, 1 }, { -0.3, 5.14, 0.4, 1 }, { 0.3, 5.14, 0.4, 1 }, { 0, 4.85, 0.7, 1 }, { -0.3, 4.87, 0.7, 1 }, { 0.3, 4.87, 0.7, 1 }, { 0, 4.79, 1, 0.5 }, { -0.3, 4.81, 1, 0.5 }, { 0.3, 4.81, 1, 0.5 }, { 0, 4.88, 1.3, 0 }, { -0.3, 4.89, 1.3, 0 }, { 0.3, 4.89, 1.3, 0 } },
	legs = { LegFL = { tip = 1.2, heel = 0.45 }, LegFR = { tip = 1.2, heel = 0.45 }, LegBL = { tip = 1.1, heel = 0.35 }, LegBR = { tip = 1.1, heel = 0.35 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.5 + 0.13 * v end, duty = 0.64, high = { F = 0.6, B = 0.5 }, curl = { F = 0.6, B = 0.4 }, off = { LegBL = 0, LegFL = 0.24, LegBR = 0.5, LegFR = 0.74 }, hit = 0.35 } },
		{ name = "trot", gait = { from = 8.5, rate = function(v) return 1.1 + 0.07 * v end, duty = 0.46, high = { F = 0.8, B = 0.7 }, curl = { F = 0.8, B = 0.6 }, off = { LegFL = 0, LegBR = 0.03, LegFR = 0.5, LegBL = 0.53 }, hit = 0.5 } },
		{ name = "gallop", gait = { from = 19, rate = function(v) return 1.3 + 0.042 * v end, duty = 0.31, high = { F = 1, B = 0.9 }, curl = { F = 1, B = 0.8 }, off = { LegBL = 0, LegBR = 0.1, LegFL = 0.46, LegFR = 0.58 }, hit = 0.8 } },
	},
	stride = {
		walk = { B = { roll0 = 0.0498, flat = 0.364, from = 0.163, sl = 0.299, ext = 0.921, swing = { { -0.1, V3(0.686, -1.03, 1.99) }, { 0, V3(0.639, -1.76, 2.14) }, { 0.327, V3(1.04, -0.875, 2.12) }, { 0.653, V3(0.429, -1.56, 0.934) }, { 0.812, V3(0.0174, -1.78, 0.357) }, { 0.91, V3(-0.129, -1.44, -0.215) }, { 1, V3(0.0498, -2.02, -0.00025) }, { 1.1, V3(-0.13, -1.49, 0.12) } } }, F = { roll0 = 0.05, flat = 0.382, from = 0.152, sl = 0.087, ext = 0.922, swing = { { -0.1, V3(1.15, -1.56, 2.16) }, { 0, V3(0.972, -2.27, 1.96) }, { 0.298, V3(1.5, -1.43, 2.31) }, { 0.529, V3(1.01, -1.78, 1.6) }, { 0.8, V3(0.454, -2.37, 1.12) }, { 0.91, V3(-0.379, -2.4, -0.184) }, { 1, V3(0.05, -2.9, -0.000953) }, { 1.1, V3(-0.381, -2.34, 0.134) } } } },
		trot = { B = { roll0 = 0.05, flat = 0.574, from = 0.186, sl = 0.0562, ext = 0.92, swing = { { -0.1, V3(0.581, -1.42, 1.9) }, { 0, V3(0.728, -1.69, 2.2) }, { 0.247, V3(1.32, -1.26, 2.04) }, { 0.601, V3(1.16, -1.17, 1.06) }, { 0.82, V3(0.469, -1.54, 0.702) }, { 0.91, V3(-0.635, -1.44, -0.2) }, { 1, V3(0.05, -2.06, 3.91e-05) }, { 1.1, V3(-0.636, -1.34, 0.502) } } }, F = { roll0 = 0.05, flat = 0.254, from = 0.246, sl = 0.0198, ext = 0.931, swing = { { -0.1, V3(0.576, -1.85, 2.07) }, { 0, V3(1.06, -2.35, 1.9) }, { 0.245, V3(1.53, -1.9, 2.06) }, { 0.461, V3(1.22, -1.68, 1.75) }, { 0.7, V3(0.488, -2.3, 1.07) }, { 0.91, V3(-0.77, -2.01, -0.235) }, { 1, V3(0.05, -2.91, -0.00272) }, { 1.1, V3(-0.775, -1.83, 0.471) } } } },
		gallop = { B = { roll0 = 0.0496, flat = 0.25, from = 0.178, sl = 0.348, ext = 0.963, swing = { { -0.1, V3(-0.16, -0.883, 2.68) }, { 0, V3(0.815, -1.43, 2.52) }, { 0.09, V3(0.883, -1.18, 2.51) }, { 0.547, V3(0.978, -0.963, 1.6) }, { 0.813, V3(0.3, -1.65, 1.29) }, { 0.91, V3(-1.06, -1.19, 0.951) }, { 1, V3(0.0496, -2.01, 3.15e-05) }, { 1.1, V3(-1.07, -0.98, 2.52) } } }, F = { roll0 = 0.0363, flat = 0.25, from = 0.296, sl = 0.0292, ext = 0.951, swing = { { -0.1, V3(-0.612, -1.99, 1.72) }, { 0, V3(0.622, -1.96, 2.39) }, { 0.384, V3(1.57, -1.43, 2.35) }, { 0.592, V3(0.866, -1.87, 1.34) }, { 0.82, V3(0.0206, -2.31, 1.18) }, { 0.91, V3(-1.85, -1.96, 0.222) }, { 1, V3(0.0363, -2.86, -0.293) }, { 1.1, V3(-1.86, -1.75, 1.7) } } } },
	},
	soft = { Tail2 = { 2.3, 0.42, 0.25 }, Tail3 = { 2, 0.38, 0.35 }, Crown = { 5, 0.35, 0.05 }, ManeL = { 3, 0.4, 0.15 }, ManeR = { 3, 0.4, 0.15 }, Jaw = { 4, 0.6, 0.06 } },
	lay = { { "Tail", "Tail2", 0.6 }, { "Tail2", "Tail3", 0.5 } },
	poses = {},
}
local P = Beast.poses
local function grow(one: any): number -- числа в studs сняты при росте 8,88, рост зависит от уровня питомца
	return one.look.height / 8.88
end
local SPRAY: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.7, life = 0.6, speed = 16, spread = 26, gravity = 50 }
local DRIFT: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.35, life = 0.6, speed = 15, spread = 30, gravity = 3, smoke = true, glow = 0 }
local KICK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.5, life = 0.5, speed = 12, spread = 32, gravity = 58 }

-- Хвост: low опущен, side вправо от середины, sway машет; веер на конце отстаёт. В покое модели он загнут вправо.
local function tail(o: Kit.Pose, low: number, side: number, sway: number, t: number)
	o.Tail = V3(0.1 + low + 0.03 * sin(t * 1.3), 0.3 + side + sway * sin(t), 0)
	o.Tail2 = V3(0.4 * low, 0.35 + 0.8 * side + sway * 1.1 * sin(t - 0.9), 0)
	o.Tail3 = V3(0, 0.45 + 0.5 * side + sway * 1.2 * sin(t - 1.8), 0)
end
-- Лапа к короне: сперва вперёд, потом вверх, дугой, а не сквозь плечо.
local function paw(w: number, high: number): Vector3
	return V3(-0.4 * w, high * w, -2.3 * w - 1.5 * sin(pi * w))
end
-- Стоит: грудь вперёд, нос вверх, корона ровно.
local function breathe(o: Kit.Pose, t: number)
	local air = sin(t * 1.7)
	o.y, o.swell, o.pitch = -0.1 + 0.03 * air, 0.05 * air, 0.02 + 0.006 * air
	o.x, o.roll = 0.07 * sin(t * 0.6), -0.015 * sin(t * 0.6)
	o.neck, o.nose = 0.02 + 0.02 * air, 0.05 + 0.03 * sin(t * 0.7)
	o.look, o.tilt = 0.2 * sin(t * 0.43) + 0.06 * sin(t * 1.1 + 1), 0.04 * sin(t * 0.6 + 2)
	o.jaw = 0.04 + 0.03 * air
	tail(o, 0, 0, 0.14, t * 1.2)
end
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info) -- шествует: плечи по очереди, круп вразвалку
	o.y = -0.1 + 0.07 * wave(p, 0.12, 2)
	o.x, o.roll = -0.12 * wave(p, 0.05), 0.06 * wave(p, 0.05)
	o.pitch, o.bend, o.twist = 0.02 * wave(p, 0.2, 2), 0.09 * wave(p, 0.3), 0.06 * wave(p, 0.28)
	o.neck, o.nose, o.jaw = 0.02 + 0.05 * wave(p, 0.32, 2), 0.06 - 0.03 * wave(p, 0.32, 2), 0.05
	o.look = -0.06 * wave(p, 0.3)
	tail(o, 0.02, 0, 0.2, TAU * p)
	local _ = i
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.09), V3(0, 0, 1.09), V3(0, 0, 1.53), V3(0, 0, 1.53)
end
function P.trot(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.16 + 0.13 * wave(p, 0.44, 2)
	o.pitch, o.roll = 0.02 * wave(p, 0.3, 2), 0.05 * wave(p, 0.2)
	o.bend, o.twist, o.arch = 0.07 * wave(p, 0.25), 0.05 * wave(p, 0.3), 0.03 * wave(p, 0.4, 2)
	o.neck, o.nose, o.jaw = -0.06 + 0.05 * wave(p, 0.55, 2), 0.05 - 0.03 * wave(p, 0.55, 2), 0.1
	tail(o, -0.03 + 0.05 * wave(p, 0.5, 2), 0, 0.16, TAU * p)
	local _ = i
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.18), V3(0, 0, 1.18), V3(0, 0, 1.56), V3(0, 0, 1.56)
end
function P.gallop(o: Kit.Pose, p: number, i: Kit.Info) -- круп подскакивает позже плеч, пасть хлопает
	o.y = -0.2 + 0.12 * wave(p, 0.93) + 0.14 * wave(p, 0.92, 2)
	o.z = -0.1 * wave(p, 0.35)
	o.pitch, o.arch = -0.03 + 0.1 * wave(p, 0.32), 0.24 * wave(p, 0.91)
	o.roll = 0.035 * wave(p, 0.05)
	o.neck, o.nose = -0.26 + 0.1 * wave(p, 0.86), 0.16 - 0.06 * wave(p, 0.84)
	o.jaw = 0.22 + 0.14 * wave(p, 0.1)
	tail(o, -0.1 + 0.16 * wave(p, 0.6), -0.1, 0.1, TAU * p)
	local _ = i
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.39), V3(0, 0, 1.39), V3(0, 0, 1.34), V3(0, 0, 1.34)
end
local function legs(o: Kit.Pose, front: Vector3, back: Vector3, c: number, d: number)
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	o.FL, o.FR, o.BL, o.BR = front, front, back, back
	o.cFL, o.cFR, o.cBL, o.cBR = c, c, d, d
end
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	o.dug = if i.own.dug then 1 else nil
	legs(o, keys({ { 0, V3(0, 0.8, -0.3) }, { 0.25, V3(0, 1.3, -0.9) }, { 0.55, V3(0, 1, -1.3) }, { 0.85, V3(0, 0.25, -1) }, { 1, V3(0, 0, -0.7) } }, u), keys({ { 0, V3(0, 0.1, 0.8) }, { 0.3, V3(0, 0.7, 1.2) }, { 0.6, V3(0, 0.9, 0.7) }, { 0.85, V3(0, 0.6, -0.2) }, { 1, V3(0, 0.3, -0.6) } }, u), keys({ { 0, 0.9 }, { 0.3, 0.7 }, { 0.65, 0.15 }, { 1, 0 } }, u), keys({ { 0, 0.6 }, { 0.4, 0.9 }, { 0.75, 0.5 }, { 1, 0.1 } }, u))
	o.y = keys({ { 0, -0.3 }, { 0.2, -0.2 }, { 0.5, 0.05 }, { 1, -0.05 } }, u)
	o.pitch = keys({ { 0, 0.18 }, { 0.3, 0.15 }, { 0.6, -0.02 }, { 1, -0.12 } }, u)
	o.arch = keys({ { 0, -0.06 }, { 0.4, -0.1 }, { 0.75, 0.06 }, { 1, 0.15 } }, u)
	o.neck, o.nose, o.jaw = -0.12, 0.08, 0.3
	tail(o, keys({ { 0, 0.15 }, { 0.5, 0 }, { 1, -0.25 } }, u), 0, 0.06, i.t * 6)
end
function P.land(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
	o.y, o.pitch, o.arch = -0.45, -0.04, 0.1
	o.neck, o.nose, o.jaw = -0.12, 0.02, 0.2
	tail(o, -0.15, 0, 0.1, i.t * 2)
end

function Beast.rest(b: Kit.Body, side: number): Vector3 -- держится за гриву на холке
	local g = b.look.grip[1]
	return Kit.bone(b, "Chest") * (V3(g.X * side, g.Y, g.Z) * b.s - b.homes.Chest)
end

---------------------------------------------------------------------------
-- Трюк «опахало»: усаживается статуей, хвостом с веером трижды обмахивает седока, сама задремала; веер сел ему на голову, корона съехала на глаза; встрепенулась, поправила корону лапой и встала как ни в чём не бывало
---------------------------------------------------------------------------
local LONG = 4.9
local SAT0, FAN, BEAT, DOZE, WAKE, FIX, RISE = 0.55, 0.95, 0.62, 2.75, 3.3, 3.62, 4.38 -- села, махи и шаг между ними, дремлет, проснулась, лапа у короны, встаёт
local HIGH = { V3(-1.57, 0, 0.48), V3(-0.07, -0.62, -0.18), V3(0.84, -0.53, -0.45) } -- веер вверху сбоку
local OVER = { V3(-1.66, 0, 0.49), V3(0.12, -0.45, 0.45), V3(0.55, -0.4, -0.4) } -- над седоком
local DROP = { V3(-1.57, -0.05, 0.48), V3(-0.02, -0.38, 0.5), V3(0.45, -0.35, -0.4) } -- лёг ему на голову
local function fan(t: number, late: number): number -- 0 вверху, 1 над седоком; махи всё ленивее
	local u = t - late
	return keys({ { FAN, 0 }, { FAN + 0.5 * BEAT, 1 }, { FAN + BEAT, 0 }, { FAN + 1.5 * BEAT, 1 }, { FAN + 2 * BEAT, 0.12 }, { FAN + 2.55 * BEAT, 0.9 }, { DOZE + 0.05, 0.3 }, { WAKE - 0.12, 1 } }, u)
end
local function seated(t: number): number
	return hill(t, 0.06, SAT0 + 0.1, RISE, LONG - 0.06)
end
function P.trick(o: Kit.Pose, _: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	local way = -(i.own.view or 1)
	breathe(o, i.t)
	local calm = 1 - hill(t, 0, 0.15, LONG - 0.3, LONG)
	o.look, o.tilt, o.roll, o.x = o.look * calm, o.tilt * calm, o.roll * calm, o.x * calm
	local sit, raised = seated(t), hill(t, 0.3, FAN - 0.05, WAKE + 0.12, WAKE + 0.5)
	local doze = hill(t, DOZE - 0.5, WAKE - 0.12, WAKE - 0.02, WAKE + 0.12)
	local jolt = hill(t, WAKE - 0.03, WAKE + 0.07, WAKE + 0.1, WAKE + 0.32)
	local fix = hill(t, FIX - 0.24, FIX + 0.04, RISE - 0.2, RISE + 0.14)
	local pat = sin((t - FIX) * 21) * hill(t, FIX - 0.05, FIX + 0.05, RISE - 0.25, RISE - 0.12)
	local proud = hill(t, 0.3, 0.75, DOZE - 0.5, DOZE)
	local stroke = fan(t, 0)
	o.y += -1.35 * sit + 0.14 * jolt - 0.1 * doze
	o.z = 0.35 * sit
	o.pitch += 0.42 * sit - 0.05 * doze + 0.05 * jolt - 0.12 * fix
	o.roll += way * 0.03 * proud * (stroke - 0.5)
	o.arch = 0.06 * sit
	o.neck += 0.12 * proud - 0.34 * doze + 0.1 * jolt - 0.48 * fix
	o.nose += -0.25 * sit + 0.25 * proud - 0.42 * doze + 0.2 * jolt - 0.4 * fix
	o.look += 0.1 * proud * sin(t * 4) - 0.25 * fix
	o.tilt += 0.16 * doze - 0.38 * fix + 0.05 * pat
	o.jaw += 0.1 * doze + 0.5 * jolt
	o.swell += 0.12 * doze
	-- Корона: пока дремлет, съезжает на глаза; лапой назад и ещё два хлопка.
	o.Crown = V3(-0.75 * keys({ { DOZE - 0.25, 0 }, { WAKE - 0.15, 0.55 }, { WAKE, 0.75 }, { WAKE + 0.08, 1 }, { FIX + 0.05, 1 }, { FIX + 0.25, 0.1 }, { RISE, 0 } }, t) + 0.05 * pat, 0, 0.2 * doze)
	-- Хвост: корень ведёт, веер догоняет.
	local lag, tip = clamp(fan(t, 0.06), 0, 1.1), clamp(fan(t, 0.14), 0, 1.1)
	local low, side = 0.1, 0.3
	o.Tail = V3(low, side, 0):Lerp(HIGH[1]:Lerp(OVER[1], stroke):Lerp(DROP[1], doze), raised)
	o.Tail2 = V3(0, 0.35, 0):Lerp(HIGH[2]:Lerp(OVER[2], lag):Lerp(DROP[2], doze), raised)
	o.Tail3 = V3(0, 0.45, 0):Lerp(HIGH[3]:Lerp(OVER[3], tip):Lerp(DROP[3], doze) + V3(0.3 * (lag - tip), 0, 0), raised)
	if fix > 0.001 then
		o.fFR, o.FR, o.cFR = ease(fix * 4), paw(fix, 2.95) + V3(0.25 * fix, 0.16 * pat, 0), 0.3 * fix
	end
end
Beast.trick = { long = LONG, sound = 0.19, event = "soft" }
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local own, base: CFrame = b.own, one.at
	local way = -(own.view or 1)
	if u < 0.03 then
		own.lit = 0
	end
	-- 1 села, 2…4 махи, 5 веер лёг, 6 проснулась, 7…9 лапа по короне, 10 встала.
	local n = if t < SAT0 then 0 elseif t < FAN + 0.2 then 1 elseif t < DOZE then min(4, 2 + math.floor((t - FAN - 0.2) / BEAT)) elseif t < WAKE - 0.15 then 4 elseif t < WAKE then 5 elseif t < FIX then 6 elseif t < RISE then 7 + min(2, math.floor((t - FIX) / 0.3)) else 10
	if n > own.lit then
		own.lit = n
		if n == 1 then
			tools.puff(base * V3(0, 0.3, 3 * b.s), 1.4)
			tools.hear(base.Position, "land", 0.8, 0.7)
			for m = -2, 2 do
				Fx.burst(base * CF(1.2 * m * b.s, 0.2, 3.6 * b.s) * A(0.9, 0, -0.35 * m), 3, SPRAY)
			end
			Kit.hit(b, 1.6 * b.s)
		elseif n <= 4 then
			tools.hear(base.Position, "whoosh", 1.25 - 0.12 * (n - 2), 0.55 - 0.08 * (n - 2))
			local head = one.doll.d and base * Kit.seat(b) * CF(0.6, 3.6, 0)
			Fx.burst(head * A(0, 0, 1.2), 6, DRIFT)
		elseif n == 6 then
			tools.hear(base.Position, "snow_shake", 1.3, 0.6)
			Fx.burst(base * Kit.seat(b) * CF(0, 4.4, 0), 8, KICK)
			Kit.hit(b, -1.4 * b.s)
		elseif n >= 7 and n <= 9 then
			tools.hear(base.Position, "glass", 1.5 + 0.12 * (n - 7), 0.25)
		end
	end
	-- Седок: откинулся, как на троне, подставляет лицо ветру, рука на бедре; веер ложится на голову, он приседает и щурится вверх; подпрыгнул в седле; смеётся, хлопает её по холке.
	local sit, doze = seated(t), hill(t, DOZE + 0.05, WAKE - 0.14, WAKE - 0.02, WAKE + 0.1)
	local bask = hill(t, FAN - 0.3, FAN + 0.1, DOZE - 0.1, DOZE + 0.2)
	local hop, sag = hill(t, WAKE, WAKE + 0.13, WAKE + 0.16, WAKE + 0.32), hill(t, WAKE + 0.28, WAKE + 0.36, WAKE + 0.38, WAKE + 0.6)
	local glad = hill(t, WAKE + 0.45, WAKE + 0.65, RISE + 0.1, LONG - 0.1)
	local blow = clamp(fan(t, 0.1), 0, 1) * bask
	s.lean += V3(0.2 * sit - 0.1 * bask + 0.12 * doze, 0, 0)
	s.back += V3(-0.12 * bask - 0.08 * blow + 0.3 * doze + 0.22 * sag + 0.1 * glad, 0.1 * way * bask, 0.06 * blow)
	s.look += V3(0.25 * way * bask * sin(t * 2.2), 0.2 * bask + 0.12 * blow - 0.35 * doze + 0.3 * hop - 0.1 * glad, 0.1 * blow)
	s.hip += V3(0, 0.45 * hop, 0)
	local free = hill(t, 0.5, 0.85, DOZE, DOZE + 0.25)
	local key = if way > 0 then "rh" else "lh"
	hands[key] = { free = max(free, glad) }
	;(s :: any)[key] = (s :: any)[key]:Lerp(V3(0.95, -0.35, 0.1), free):Lerp(V3(0.5, -0.1 + 0.22 * sin(t * 16), -1.25), glad)
end

---------------------------------------------------------------------------
-- Посадка: поклон царице, она присела; руки на гриву и спину, махом через круп
---------------------------------------------------------------------------
local X0, Z0 = 3.5, 0.85 -- где стоит игрок: у седла, лицом к боку, studs
local JUMP, SAT = 0.24, 0.94 -- оттолкнулся, сел
function Beast.berth(one: any): CFrame
	local side, g = one.side, grow(one)
	return (CF(side * X0 * g, 0, Z0 * g) * A(0, side * pi / 2, 0)):Inverse()
end
local function curtsy(o: Kit.Pose, w: number) -- присела: грудь ниже крупа
	o.y -= 0.95 * w
	o.pitch -= 0.1 * w
	o.neck += 0.12 * w
	o.nose -= 0.1 * w
end
function P.board(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = i.own.board or 0, i.own.side or -1
	breathe(o, i.t)
	local down = ease((t + 0.1) / 0.36) * (1 - ease((t - SAT - 0.1) / 0.42))
	local sag = hill(t, SAT - 0.03, SAT + 0.08, SAT + 0.1, SAT + 0.36) + 0.5 * hill(t, JUMP, JUMP + 0.1, JUMP + 0.12, JUMP + 0.35)
	local proud = hill(t, SAT + 0.25, SAT + 0.5, SAT + 0.55, 1.9)
	curtsy(o, down)
	o.y -= 0.14 * sag
	o.roll = -side * 0.05 * hill(t, JUMP, JUMP + 0.15, 0.6, SAT) -- тянут за гриву к себе
	o.look = side * keys({ { -0.35, 0 }, { -0.05, -0.5 }, { 0.1, -0.4 }, { 0.36, 0.15 }, { 0.6, 0.1 }, { 1, 0 } }, t)
	o.tilt = -side * 0.1 * down
	o.nose += 0.14 * proud
	o.Crown = V3(-0.12 * down + 0.1 * proud, 0, side * 0.06 * down)
	tail(o, 0.05 + 0.1 * down, if side > 0 then -0.55 * ease((t + 0.1) / 0.3) else 0.1 * down, 0.1, i.t * 1.4) -- с правого бока убирает хвост с дороги
end
Beast.board = { view = 1.25, long = 1.62, root = 0.4, free = 1.3, sat = SAT, weight = 3, pose = function(one: any, t: number): (string?, number)
	one.body.own.board, one.body.own.side = t, one.side
	return if t < 1.55 then "board" else nil, if t < 1.55 then 0.3 else 0.25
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
		tools.mound(one, p, w, if t < DIG then w * sin(t * 46) else 0, 1.1)
		if t > DIG and not one.hits.out then
			one.hits.out = true
			tools.blast(p)
		end
		local j = (t - DIG) / 0.5
		if j < 1 then
			b.own.leap = clamp(0.1 + 0.9 * j, 0, 1)
			base *= CF(0, -11.5 * grow(one) * (1 - ease((j + 0.08) / 0.42)) + 2 * max(0, sin(pi * clamp((j - 0.1) / 0.9, 0, 1))), 0)
			want, swift = "air", 0.05
			b.own.dug = j < 0.45
		elseif not one.hits.down then
			one.hits.down = true
			Kit.hit(b, 4 * b.s)
			tools.puff(base.Position, 1.4)
			tools.hear(base.Position, "land", 0.9, 0.8)
		end
	end
	if left < 0.16 and want == nil then
		b.own.board = -left
		want, swift = "board", 0.26
	end
	return base, want, swift
end
function Beast.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any) -- пока она подходит, кланяется: одна рука к поясу, другая в сторону
	local s, how = Saddle.call(one, t, left + 0.35, at)
	how.reach = 0
	local bow = hill(-left, -0.85, -0.55, -0.35, -0.02)
	s.back += V3(0.75 * bow, 0, 0)
	s.look += V3(0, -0.15 * bow, 0)
	s.rh = s.rh:Lerp(V3(-0.35, -0.55, -0.85), bow)
	s.lh = s.lh:Lerp(V3(1.35, -0.15, 0.55), bow)
	return s, how
end
local function spot(one: any, bone: string, p: Vector3): Vector3 -- точка зверя там, где она сейчас, как для левой стороны
	local b = one.body
	local r = Kit.bone(b, bone) * (V3(-one.side * p.X, p.Y, p.Z) * b.s - b.homes[bone])
	return V3(-one.side * r.X, r.Y, r.Z)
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
	local dip = if stiff then 0.15 else 0.5
	local seat = ride.hip * k
	local top = spot(one, "Body", V3(0, 5.1, 2.2)).Y -- над крупом проносит ногу
	local lf0 = V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k
	local S: any = {
		hip = { { 0, v(G) }, { 0.14, v(G + V3(0.1, -dip * k, 0)) }, { JUMP, v(G + V3(0.25, 0.1, 0)) }, { 0.42, v(G:Lerp(seat, 0.35) + V3(0, 1 + 0.25 * max(0, seat.Y), 0)) }, { 0.6, v(seat + V3(-0.95, 0.95, 0.05)) }, { 0.77, v(seat + V3(-0.2, 0.7, 0)) }, { SAT, ride.hip } },
		lean = { { 0, V3(0, yaw, 0) }, { 0.14, V3(0.25, yaw, 0) }, { JUMP, V3(0.15, yaw, 0) }, { 0.42, V3(0.55, yaw * 0.9, -0.1) }, { 0.6, V3(0.6, yaw * 0.55, -0.2) }, { 0.77, V3(0.3, yaw * 0.15, -0.1) }, { SAT, ride.lean } },
		back = { { 0, Vector3.zero }, { 0.14, V3(0.25, 0, 0) }, { 0.42, V3(0.1, 0, 0) }, { 0.77, V3(0.1, 0, 0) }, { SAT, ride.back } },
		look = { { 0, V3(yaw, 0, 0) }, { 0.3, V3(yaw + 0.2, -0.1, 0) }, { 0.7, V3(-0.3, 0.1, 0) }, { SAT, ride.look } },
		lf = { { 0, l(G + V3(0.02, 0, -0.45)) }, { JUMP, l(G + V3(0.02, 0, -0.45)) }, { 0.42, l(G + V3(0.15, 1.5, 0.35)) }, { 0.6, l(V3(-2.25 * g - 0.2, seat.Y + 0.35, seat.Z + 0.9)) }, { 0.77, l(V3(lf0.X - 0.45, seat.Y + 0.3, seat.Z + 0.4)) }, { SAT, ride.lf } },
		rf = { { 0, v(G + V3(-0.02, 0, 0.45)) }, { JUMP - 0.02, v(G + V3(-0.02, 0, 0.45)) }, { 0.4, v(G + V3(0.1, 2, 2.1)) }, { 0.54, v(V3(-1.1 * g, top + 0.75, 3.6 * g)) }, { 0.68, v(V3(0.9 * g, top + 0.75, 3 * g)) }, { 0.8, v(V3(ride.rf.X * k + 0.5, seat.Y + 1.1, seat.Z + 1)) }, { SAT + 0.03, ride.rf } },
		lt = { { 0, V3(yaw + 0.1, 0, 0) }, { JUMP, V3(yaw + 0.2, 0, 0) }, { 0.6, V3(yaw * 0.5, 0.3, 0) }, { SAT, ride.lt } },
		rt = { { 0, V3(0.1 - yaw, 0, 0) }, { JUMP, V3(0.1 - yaw, 0.1, 0) }, { 0.54, V3(1, 0.7, 0) }, { 0.7, V3(0.5, 0.7, 0) }, { SAT, ride.rt } },
		lh = { { 0, V3(0.3, -1.6, 0) }, { 0.12, V3(0.3, -0.5, -0.9) }, { 0.3, V3(0.4, 0.3, -1.2) }, { SAT, ride.lh } },
		rh = { { 0, V3(0.3, -1.6, 0) }, { 0.12, V3(0.3, -0.5, -0.9) }, { 0.3, V3(0.4, 0, -1.2) }, { 0.77, V3(0.8, 0.5, -0.8) }, { SAT, ride.rh } },
	}
	local s = if t < SAT + 0.03 then Stance.play(S, t, ride) else ride
	if t >= SAT - 0.02 and not stiff then
		local sag = hill(t, SAT - 0.02, SAT + 0.08, SAT + 0.1, SAT + 0.3)
		s.back += V3(0.25 * sag, 0, 0)
		s.look += V3(0, -0.12 * sag, 0)
	end
	for n, at in { JUMP, SAT } do
		if t > at and not one.hits["s" .. n] then
			one.hits["s" .. n] = true
			Kit.hit(b, (if n == 1 then 0.7 else 1.8) * b.s)
			tools.hear(one.goal.Position, if n == 2 then "land" else "step", 1.15, 0.5)
			if n == 1 then
				tools.puff(one.goal * V3(one.side * X0 * g, 0.2, Z0 * g), 0.6)
			end
		end
	end
	-- Левая в гриве до конца, правая упирается в спину у седла и отпускает, когда над ней идёт нога.
	local near, far = holds(one)
	local pad = spot(one, "Body", V3(-0.55, 4.95, 1.35))
	local to = ease((t - 0.5) / 0.3)
	return s, {
		step = true,
		lh = { at = near, n = V3(-0.3, 0.6, 0.5), w = ease((t - 0.13) / 0.16) },
		rh = { at = pad:Lerp(far, to) + V3(0, 1.1 * sin(pi * to), 0), n = V3(0, 0.9, 0.3), w = ease((t - 0.15) / 0.16) },
	}
end

---------------------------------------------------------------------------
-- Сход: нога назад через круп, обе ноги вместе, съезжает по боку
---------------------------------------------------------------------------
local QUICK = 1.28 / 1.13 -- запись на 1,28 с, управление отдаётся раньше 1,2
function P.ramp(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = (i.own.ramp or 0) * QUICK, i.own.side or -1
	breathe(o, i.t)
	local down = hill(t, 0, 0.3, 0.55, 0.95)
	local kick = hill(t, 0.44, 0.53, 0.56, 0.78)
	curtsy(o, 0.85 * down)
	o.y -= 0.08 * kick
	o.roll = -side * 0.05 * down + side * 0.04 * kick
	o.look = side * keys({ { 0, 0 }, { 0.45, 0.1 }, { 0.9, -0.5 }, { 1.28, -0.6 } }, t)
	o.Crown = V3(-0.12 * down, 0, side * 0.05 * down)
	tail(o, 0.05 + 0.1 * down, if side > 0 then -0.55 * ease((t + 0.1) / 0.3) else 0.1 * down, 0.1, i.t * 1.4) -- с правого бока убирает хвост с дороги
end
Beast.leave = { long = 1.13, off = 0.4, feet = 0.74, pose = function(one: any, t: number): (string?, number)
	one.body.own.ramp, one.body.own.side = t, one.side
	return "ramp", 0.2
end }
local AWAY, ASIDE = 5.2, 0.75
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
	local f = A(0, yaw, 0)
	local r0, l0 = V3(X, 0, Z) + f * V3(0.45, 0, 0), V3(X, 0, Z) + f * V3(-0.45, 0, 0)
	local seat = ride.hip * k
	local top = spot(one, "Body", V3(0, 5.1, 2.2)).Y
	local lf0 = V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k
	local S: any = {
		hip = { { 0, ride.hip }, { 0.14, v(seat + V3(-0.1, 0.45, 0)) }, { 0.3, v(seat + V3(-0.95, 0.65, 0.05)) }, { 0.44, v(V3(-2.3 * g - 0.25, seat.Y + 0.05, Z)) }, { 0.56, v(V3(X * 0.72, max(0.5, seat.Y * 0.75), Z)) }, { 0.74, v(V3(X + 0.15, 0.1, Z)) }, { 0.88, v(V3(X, -0.6, Z)) }, { 0.98, v(V3(X, -0.58, Z)) }, { 1.28, v(V3(X, 0, Z)) } },
		lean = { { 0, ride.lean }, { 0.16, V3(0.4, -0.2, -0.1) }, { 0.32, V3(0.5, -0.8, -0.1) }, { 0.48, V3(0.1, yaw, 0) }, { 0.66, V3(-0.05, yaw, 0) }, { 0.9, V3(0.25, yaw, 0) }, { 1.28, V3(0, yaw, 0) } },
		back = { { 0, ride.back }, { 0.3, V3(0.1, 0, 0) }, { 0.56, V3(-0.05, 0, 0) }, { 0.94, V3(0.35, 0, 0) }, { 1.28, Vector3.zero } },
		look = { { 0, ride.look }, { 0.25, V3(-0.5, -0.25, 0) }, { 0.5, V3(yaw, -0.2, 0) }, { 0.8, V3(yaw, -0.1, 0) }, { 1.28, V3(yaw, 0.1, 0) } },
		lf = { { 0, ride.lf }, { 0.16, l(lf0 + V3(-0.25, 0.1, 0.1)) }, { 0.32, l(V3(-2.1 * g - 0.35, seat.Y - 1.1, Z + 0.1)) }, { 0.46, l(V3(-2.5 * g - 0.35, seat.Y - 1, Z - 0.2)) }, { 0.6, l(V3(X * 0.78, 0.9, Z - 0.35)) }, { 0.69, l(l0 + V3(0.15, 0.5, 0)) }, { 0.77, l(l0), hold = true }, { 1.28, l(l0) } },
		rf = { { 0, ride.rf }, { 0.11, v(V3(ride.rf.X * k + 0.5, seat.Y + 0.9, seat.Z + 1.2)) }, { 0.21, v(V3(0.5 * g, top + 0.75, 3.1 * g)) }, { 0.31, v(V3(-1.3 * g, top + 0.5, 3.4 * g)) }, { 0.43, v(V3(-2.9 * g, seat.Y - 0.2, Z + 1.3)) }, { 0.58, v(V3(X * 0.8, 1, Z + 0.6)) }, { 0.7, v(r0 + V3(0.15, 0.5, 0.1)) }, { 0.79, v(r0), hold = true }, { 1.28, v(r0) } },
		lt = { { 0, ride.lt }, { 0.3, V3(yaw * 0.6, 0.2, 0) }, { 0.5, V3(yaw + 0.1, 0.25, 0) }, { 0.8, V3(yaw + 0.1, 0, 0) }, { 1.28, V3(yaw + 0.1, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.2, V3(0.6, 0.6, 0) }, { 0.36, V3(1, 0.5, 0) }, { 0.55, V3(-yaw + 0.1, 0.25, 0) }, { 0.8, V3(-yaw + 0.1, 0, 0) }, { 1.28, V3(-yaw + 0.1, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.5, V3(0.7, 0.5, -0.9) }, { 0.76, V3(1, 0.3, -0.4) }, { 1, V3(0.6, -1, -0.5) }, { 1.28, V3(0.3, -1.7, 0) } },
		rh = { { 0, ride.rh }, { 0.5, V3(0.7, 0.5, -0.9) }, { 0.76, V3(1, 0.3, -0.4) }, { 1, V3(0.6, -1, -0.5) }, { 1.28, V3(0.3, -1.7, 0) } },
	}
	local s = Stance.play(S, t, ride)
	local near, far = holds(one)
	local pad = spot(one, "Body", V3(-0.75, 4.85, 1.2))
	local to = ease((t - 0.02) / 0.26)
	local go = 1 - ease((t - 0.44) / 0.12)
	return s, {
		step = true,
		lh = { at = near, n = V3(-0.3, 0.6, 0.5), w = go },
		rh = { at = far:Lerp(pad, to) + V3(0, 1 * sin(pi * to), 0), n = V3(0, 0.9, 0.3), w = go },
	}
end

---------------------------------------------------------------------------
-- Прощание: милостиво кивнула, корона съехала на глаза, поправила лапой; потрусила прочь и ушла в снег
---------------------------------------------------------------------------
function P.bye(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = i.own.bid or 0, i.own.side or -1
	breathe(o, i.t)
	local nod, fix = hill(t, 0, 0.16, 0.2, 0.4), hill(t, 0.22, 0.58, 0.7, 1.08)
	local proud = hill(t, 0.8, 0.95, 1.1, 1.3)
	o.look = side * -0.45 * hill(t, -0.3, 0, 0.85, 1.1) * (1 - 0.8 * fix)
	o.neck -= 0.26 * nod + 0.2 * fix - 0.08 * proud
	o.nose -= 0.24 * nod + 0.32 * fix - 0.12 * proud
	o.tilt = -side * 0.14 * fix
	o.y -= 0.1 * fix
	o.Crown = V3(-0.7 * keys({ { 0.05, 0 }, { 0.22, 1 }, { 0.52, 1 }, { 0.66, 0.1 }, { 0.8, 0 } }, t), 0, 0)
	if fix > 0.001 then
		local key = if side < 0 then "FR" else "FL"
		;(o :: any)["f" .. key], (o :: any)[key], (o :: any)["c" .. key] = ease(fix * 4), paw(fix, 3.9), 0.3 * fix
	end
	tail(o, 0, 0, 0.2, i.t * 3)
end
function Beast.depart(s: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = s.body
	local look, own, t = b.look, b.own, s.t
	own.bid = t
	local go = t - 1.2
	if go <= 0 then
		return s.at, "bye", 0.16, false
	end
	s.v = min(look.run * (if abs(s.turn) > 0.8 then 0.25 else 0.8), s.v + 30 * dt)
	local curve = clamp(s.turn * 6, -3.8, 3.8) * ease((go - 0.15) / 0.3) * dt
	s.turn -= curve
	local dive = clamp((go - 1.1) / 0.7, 0, 1)
	s.at = s.at * A(0, curve, 0) * CF(0, 0, -s.v * (1 - 0.6 * ease(dive / 0.6)) * dt)
	if dive <= 0 then
		return s.at, nil, 0.22, false
	end
	-- Ныряет, как крокодил в реку: носом вниз, последним уходит веер.
	own.leap = 0.3 + 0.5 * dive
	if not s.threw and dive > 0.25 then
		s.threw = true
		tools.blast(s.at * V3(0, 0, -4 * b.s))
		tools.hear(s.at.Position, "snow_shake", 0.9, 0.9)
	end
	return s.at * CF(0, 1.6 * sin(pi * min(1, dive * 1.6)) * grow(b) - 12 * grow(b) * ease((dive - 0.2) / 0.8) ^ 1.2, 0) * A(0.22 * ease(dive / 0.25) - 0.75 * ease((dive - 0.15) / 0.5), 0, 0), "dive", 0.1, dive >= 1
end
function P.dive(o: Kit.Pose, p: number, i: Kit.Info)
	P.air(o, p, i)
	o.dug = 1
	tail(o, -0.5, -0.2, 0.15, i.t * 9)
end
function Beast.thud(one: any, power: number, tools: any)
	local base: CFrame = one.at
	for n = 0, 5 do
		Fx.burst(base * A(0, n * pi / 3, 0) * CF(0, 0.3, -2.8) * A(-0.8, 0, 0), 2 + math.floor(3 * power), KICK)
	end
	tools.puff(base.Position + V3(0, 0.2, 0), 0.9 + 0.6 * power)
end
function Beast.footfall(b: Kit.Body, _: string, at: Vector3, _: number, _: any)
	if b.info.speed > 0.5 * b.look.run then
		Fx.burst(CF(at + V3(0, 0.2, 0)) * (b.base :: CFrame).Rotation * A(0.7, 0, 0), 2, KICK)
	end
end

return Beast :: Kit.Look
