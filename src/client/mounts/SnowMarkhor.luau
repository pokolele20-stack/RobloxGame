--!strict
-- Снежный мархур. Характер: гордый гимнаст со скал: всё делает чисто и с приземлением «как вкопанный». Главный миг: из-под снега вырастает ледяная скала, и он стоит на её верхушке всеми четырьмя копытами сразу.
-- Садятся на него чехардой, как в школе через козла: разбежался, толкнулся руками о круп, сел. Держатся за ледяные иглы холки. Слезают махом обеих ног за спину, руки вверх, как гимнаст.
-- Как скачут козлы на самом деле: шаг в четыре такта, рысь накрест; на скорости задние толкают почти вместе, дальше полёт с подобранными ногами, передние ставятся друг за другом прямыми и перекидывают тело через себя. На месте прыгает сразу с четырёх прямых ног.
-- Числа в мерках и радианах модели (assets/models/snow_markhor.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Saddle = require(script.Parent.Saddle)
local Sound = require(script.Parent.Parent.Sound)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs = math.sin, math.cos, math.pi, math.max, math.min, math.abs
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local Beast: any = {
	near = 0.94, height = 10.1, run = 41, touch = 0.5, fidget = true, close = 0.72, bye = true, nose = 3.9, zoom = 16.5, bounce = 19, start = 0.7, spring = 1.12, bow = 0.72,
	seat = V3(0, 4.03, 1.62), grip = { V3(0.2, 4.72, 0.5), V3(0.2, 4.62, 0.72) }, wide = 1.3, hang = V3(1.55, -1.75, -0.15),
	pad = { { -0.3, 3.91, 1.2, 0 }, { 0, 4.1, 1.2, 0 }, { 0.3, 3.91, 1.2, 0.05 }, { -0.3, 3.96, 1.4, 0 }, { 0, 4.15, 1.4, 0 }, { 0.3, 3.96, 1.4, 0 }, { -0.3, 4, 1.6, 0 }, { 0, 4.17, 1.6, 0 }, { 0.3, 3.99, 1.6, 0 }, { -0.3, 4.01, 1.8, 0 }, { 0, 4.16, 1.8, 0 }, { 0.3, 4.01, 1.8, 0 }, { -0.3, 4.06, 2, 0 }, { 0, 4.18, 2, 0 }, { 0.3, 4.06, 2, 0 }, { -0.3, 4.11, 2.2, 0 }, { 0, 4.21, 2.2, 0 }, { 0.3, 4.11, 2.2, 0 } },
	push = 1.6, track = "hoof",
	legs = { LegFL = { tip = 0.65, heel = 0.02 }, LegFR = { tip = 0.65, heel = 0.02 }, LegBL = { tip = 0.8, heel = -0.17 }, LegBR = { tip = 0.8, heel = -0.17 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.85 + 0.1 * v end, duty = 0.6, high = { F = 0.6, B = 0.45 }, curl = { F = 0.8, B = 0.5 }, off = { LegBL = 0, LegFL = 0.25, LegBR = 0.5, LegFR = 0.75 }, hit = 0.2 } },
		{ name = "trot", gait = { from = 9, rate = function(v) return 1.5 + 0.06 * v end, duty = 0.42, high = { F = 0.9, B = 0.7 }, curl = { F = 1.1, B = 0.7 }, off = { LegFL = 0, LegBR = 0.02, LegFR = 0.5, LegBL = 0.52 }, hit = 0.35 } },
		{ name = "gallop", gait = { from = 20, rate = function(v) return 1.7 + 0.022 * v end, duty = 0.26, high = { F = 1, B = 0.9 }, curl = { F = 1.3, B = 0.8 }, off = { LegBL = 0, LegBR = 0.06, LegFL = 0.42, LegFR = 0.53 }, hit = 0.55 } },
	},
	stride = {
		walk = { B = { roll0 = 0.02, flat = 0.445, from = 0.156, sl = 0.346, ext = 0.945, swing = { { -0.1, V3(0.72, -0.947, 1.86) }, { 0, V3(0.777, -1.55, 1.65) }, { 0.205, V3(1.13, -1.1, 1.74) }, { 0.513, V3(0.919, -1.15, 1.06) }, { 0.82, V3(0.17, -1.32, 0.237) }, { 0.91, V3(-0.619, -1.34, -0.686) }, { 1, V3(0.02, -1.62, 0.238) }, { 1.1, V3(-0.62, -1.38, -0.349) } } }, F = { roll0 = 0.106, flat = 0.526, from = 0.207, sl = -0.00509, ext = 0.899, swing = { { -0.1, V3(1.31, -1.25, 0.558) }, { 0, V3(0.964, -1.6, 0.848) }, { 0.339, V3(1.54, -1.26, 1.02) }, { 0.634, V3(0.603, -1.43, 0.00309) }, { 0.817, V3(0.167, -1.34, -0.461) }, { 0.91, V3(-0.307, -1.03, -1.14) }, { 1, V3(0.106, -1.62, -0.622) }, { 1.1, V3(-0.309, -0.963, -0.818) } } } },
		trot = { B = { roll0 = 0.02, flat = 0.573, from = 0.252, sl = -0.0151, ext = 0.92, swing = { { -0.1, V3(0.413, -0.952, 1.75) }, { 0, V3(0.485, -1.45, 1.66) }, { 0.2, V3(1.15, -1, 1.7) }, { 0.613, V3(0.956, -1.08, 0.72) }, { 0.817, V3(0.126, -1.19, 0.017) }, { 0.91, V3(-1.78, -0.496, -1.75) }, { 1, V3(0.02, -1.62, -0.397) }, { 1.1, V3(-1.78, -0.371, -1.02) } } }, F = { roll0 = 0.02, flat = 0.25, from = 0.338, sl = -0.0655, ext = 0.975, swing = { { -0.1, V3(0.176, -1.08, 1.67) }, { 0, V3(0.735, -1.57, 1.07) }, { 0.09, V3(1.06, -1.44, 1.18) }, { 0.462, V3(1.6, -1.39, 0.506) }, { 0.639, V3(0.527, -1.31, -0.278) }, { 0.91, V3(-1.45, -0.552, -1.35) }, { 1, V3(0.02, -1.64, -0.728) }, { 1.1, V3(-1.45, -0.424, -0.623) } } } },
		gallop = { B = { roll0 = 0.02, flat = 0.6, from = 0.37, sl = 0.0751, ext = 0.92, swing = { { -0.1, V3(-2.09, -0.0952, 1.87) }, { 0, V3(0.515, -1.04, 1.94) }, { 0.407, V3(1.25, -1.02, 1.34) }, { 0.631, V3(0.87, -1.27, 0.688) }, { 0.793, V3(0.306, -1.45, 0.376) }, { 0.91, V3(-0.581, -0.964, -0.503) }, { 1, V3(0.02, -1.58, -0.794) }, { 1.1, V3(-0.582, -0.489, 1.42) } } }, F = { roll0 = 0.02, flat = 0.326, from = 0.179, sl = -0.367, ext = 0.975, swing = { { -0.1, V3(-0.826, 0.0916, 2.29) }, { 0, V3(0.949, -1.12, 1.53) }, { 0.12, V3(1.45, -1.31, 1.34) }, { 0.586, V3(1.34, -1.39, 0.237) }, { 0.713, V3(0.891, -1.4, 0.0265) }, { 0.91, V3(0.519, -1.61, 0.139) }, { 1, V3(0.111, -1.85, -0.518) }, { 1.1, V3(-2.66, -3.09, 6.11) } } } },
	},
	soft = { Beard = { 1.5, 0.3, 0.75 }, EarL = { 3.2, 0.32, 0.7 }, EarR = { 3, 0.32, 0.7 }, Tail = { 3.4, 0.35, 0.4 } },
	poses = {},
}
local P = Beast.poses

local function ears(o: Kit.Pose, back: number, drop: number) -- назад и вниз
	o.EarL, o.EarR = V3(0, back, drop), V3(0, -back, -drop)
end
local function beat(t: number, every: number, at: number, long: number): number -- короткий рывок раз в every секунд
	local u = (t + at) % every
	return if u < long then sin(u / long * pi) ^ 2 else 0
end

-- Стоит по-хозяйски: шея высоко, жуёт, ухо и хвост отгоняют снег.
local function rest(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local breath, lean = sin(t * 2), sin(t * 0.74)
	o.x, o.y, o.roll = 0.05 * lean, -0.07 + 0.02 * breath, -0.015 * lean
	o.arch, o.pitch = 0.012 * breath, 0.01 * sin(t * 0.6)
	o.neck = 0.05 + 0.025 * breath + 0.04 * sin(t * 0.43)
	o.look, o.tilt = 0.3 * sin(t * 0.5) + 0.16 * sin(t * 1.17 + 1), 0.05 * sin(t * 0.8 + 2)
	o.nose = 0.04 + 0.04 * sin(t * 0.7)
	local chew = ease((sin(t * 0.5 + 0.4) + 0.2) * 2)
	o.jaw = 0.02 + 0.09 * chew * (0.5 + 0.5 * sin(t * 8.5))
	ears(o, 0.55 * beat(t, 3.1, 0, 0.3), 0.1 + 0.3 * beat(t, 4.3, 1, 0.26))
	o.Tail = V3(0.35 * beat(t, 2.7, 0.5, 0.24) + 0.3 * beat(t, 2.7, 0.2, 0.24), 0.5 * beat(t, 5.3, 2, 0.4) * sin(t * 30), 0)
	o.Beard = V3(0.05 * sin(t * 1.6), 0, 0.06 * sin(t * 1.1))
end
-- Круг 11,4 с: бьёт копытом, оглядывается на седока, встряхивает бородой.
function P.idle(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	local t = (i.t + 9) % 11.4
	local on, back, toss = hill(t, 0.3, 0.7, 2, 2.4), hill(t, 4, 4.5, 5.6, 6.2), hill(t, 8, 8.15, 8.8, 9.1)
	if t > 0.7 and t < 2.1 then
		o.fFR = 1
	end
	local dig = (t - 0.8) * TAU / 0.44
	o.FR = V3(0, 0.3 + 0.35 * max(0, sin(dig)), -0.3 + 0.42 * cos(dig)) * hill(t, 0.6, 0.8, 1.9, 2.15)
	o.cFR = 0.5 * max(0, sin(dig)) * on
	o.x -= 0.14 * on
	o.neck -= 0.3 * on
	o.nose -= 0.3 * on
	o.look = o.look * (1 - max(back, on)) + 1.2 * back
	o.tilt += 0.16 * back + 0.3 * toss * sin(t * 21)
	o.bend = 0.13 * back
	o.neck += 0.16 * toss
	o.Beard += V3(0, 0, 0.5 * toss * sin(t * 21 - 0.9))
	ears(o, 0.35 * toss, 0.1 + 0.5 * toss * sin(t * 21 - 0.5))
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.16 + 0.05 * wave(p, 0.12, 2)
	o.pitch, o.roll = 0.018 * wave(p, 0.2, 2), 0.04 * wave(p, 0.05)
	o.x, o.bend = -0.05 * wave(p, 0.05), 0.06 * wave(p, 0.3)
	o.arch = 0.02 * wave(p, 0.4, 2)
	o.neck, o.nose = -0.06 + 0.075 * wave(p, 0.3, 2), 0.05 - 0.03 * wave(p, 0.34, 2) -- на шагу кивает, нос ровно
	o.look, o.jaw = -0.03 * wave(p, 0.3), 0.03
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 0.933), V3(0, 0, 0.933), V3(0, 0, 0.767), V3(0, 0, 0.767)
	ears(o, 0.15, 0.1 + 0.08 * wave(p, 0.4, 2))
	o.Tail, o.Beard = V3(0.1, 0.12 * wave(p, 0.1), 0), V3(0.1 * wave(p, 0.5, 2), 0, 0.07 * wave(p, 0.3))
	local _ = i
end
function P.trot(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.24 + 0.14 * wave(p, 0.44, 2)
	o.pitch, o.roll = 0.015 * wave(p, 0.3, 2), 0.025 * wave(p, 0.2)
	o.bend, o.arch = 0.045 * wave(p, 0.25), 0.02 + 0.02 * wave(p, 0.4, 2)
	o.neck, o.nose = -0.04 + 0.03 * wave(p, 0.55, 2), 0.06
	o.jaw = 0.05
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 0.379), V3(0, 0, 0.379), V3(0, 0, 0.626), V3(0, 0, 0.626)
	ears(o, 0.25, 0.12 + 0.12 * wave(p, 0.6, 2))
	o.Tail = V3(0.35, 0.08 * wave(p, 0.3), 0)
	local _ = i
end
-- Скок: зад подбирается под себя и выстреливает, перёд перекидывает тело, как на качалке; выше и круче волчьего, шея держит рога.
function P.gallop(o: Kit.Pose, p: number, i: Kit.Info)
	local on = 0.8 + 0.2 * math.clamp((i.speed - 20) / 20, 0, 1)
	o.y = -0.26 + on * (0.14 * wave(p, 0.93) + 0.2 * wave(p, 0.9, 2))
	o.z = -0.08 * wave(p, 0.35)
	o.pitch = on * 0.16 * wave(p, 0.27)
	o.arch = on * 0.26 * wave(p, 0.9)
	o.roll = 0.025 * wave(p, 0.05)
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 0.318), V3(0, 0, 0.318), V3(0, 0, 1.15), V3(0, 0, 1.15)
	o.neck = -0.2 - on * 0.1 * wave(p, 0.3)
	o.nose, o.jaw = 0.1, 0.1 + 0.05 * wave(p, 0.1)
	ears(o, 0.55, 0.25 + 0.15 * wave(p, 0.2))
	o.Tail = V3(0.55 + 0.15 * wave(p, 0.55), 0, 0)
end

-- Прыжок. С разбега, как через расщелину: задние остаются далеко позади, передние поджаты под грудь, к земле выброшены вперёд. На месте: сразу с четырёх прямых ног, спина горбом.
local FRONT = { { 0, V3(0, 0.8, 0) }, { 0.25, V3(0, 1.35, -0.1) }, { 0.55, V3(0, 1.15, -0.6) }, { 0.82, V3(0, 0.4, -1.05) }, { 1, V3(0, 0.12, -0.75) } }
local BACK = { { 0, V3(0, 0.05, 0.9) }, { 0.25, V3(0, 0.45, 1.25) }, { 0.55, V3(0, 1, 0.9) }, { 0.85, V3(0, 0.85, -0.2) }, { 1, V3(0, 0.45, -0.7) } }
local POGO = { { 0, V3(0, 0, 0.1) }, { 0.25, V3(0, 0.02, 0.12) }, { 0.55, V3(0, 0.75, 0.05) }, { 0.85, V3(0, 0.15, -0.1) }, { 1, V3(0, 0, -0.05) } }
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	local far = ease((i.speed - 5) / 9)
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	local pogo: Vector3 = keys(POGO, u)
	o.FL, o.FR = pogo:Lerp(keys(FRONT, u), far), pogo:Lerp(keys(FRONT, u - 0.05), far)
	o.BL, o.BR = (pogo * V3(1, 0.8, -1)):Lerp(keys(BACK, u), far), (pogo * V3(1, 0.8, -1)):Lerp(keys(BACK, u - 0.05), far)
	local tuck = 0.9 * hill(u, 0.2, 0.5, 0.6, 0.85)
	o.cFL = tuck * (1 - far) + far * keys({ { 0, 0.9 }, { 0.25, 1.5 }, { 0.55, 0.9 }, { 0.85, 0.05 }, { 1, 0 } }, u)
	o.cFR = o.cFL
	o.cBL = 0.5 * tuck * (1 - far) + far * keys({ { 0, 0.5 }, { 0.3, 0.9 }, { 0.7, 0.6 }, { 1, 0.05 } }, u)
	o.cBR = o.cBL
	o.pitch = far * keys({ { 0, 0.26 }, { 0.3, 0.2 }, { 0.6, -0.02 }, { 0.92, -0.16 }, { 1, -0.16 } }, u) + 0.05 * (1 - far) * sin(u * 9)
	o.arch = far * keys({ { 0, -0.1 }, { 0.4, -0.08 }, { 0.75, 0.1 }, { 1, 0.15 } }, u) + (1 - far) * 0.24 * hill(u, 0.1, 0.4, 0.7, 1)
	o.y = far * keys({ { 0, -0.3 }, { 0.2, -0.1 }, { 1, -0.05 } }, u)
	o.neck = far * keys({ { 0, 0 }, { 0.5, -0.3 }, { 1, -0.1 } }, u) + (1 - far) * keys({ { 0, -0.15 }, { 0.4, 0.15 }, { 1, 0 } }, u)
	o.nose = 0.1 - 0.2 * ease(u) * far
	o.jaw = 0.12
	ears(o, 0.4 * far, 0.1 + 0.6 * sin(u * pi))
	o.Tail = V3(0.7, 0, 0)
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.y -= 0.35
	o.neck -= 0.16
	o.Tail = V3(0.5, 0, 0)
end

-- Подставил круп: зад присел, копыта врозь, голова вниз и вбок, косится назад. Так и ждёт того, кто прыгает, и так же отпускает.
function P.lie(o: Kit.Pose, _: number, i: Kit.Info)
	local breath = sin(i.t * 2.2)
	o.y, o.pitch, o.arch = -0.62 + 0.02 * breath, 0.1, 0.05
	o.FL, o.FR = V3(0.12, 0, -0.35), V3(0.12, 0, -0.2)
	o.BL, o.BR = V3(0.3, 0, 0.18), V3(0.3, 0, 0.3)
	o.neck, o.nose = -0.34 + 0.02 * breath, -0.12
	o.look, o.tilt = i.own.glance or 0, -0.12 * (i.own.glance or 0)
	o.jaw = 0.03
	ears(o, 0.3, 0.25)
	o.Tail = V3(-0.5, 0, 0) -- хвост прижат: через него прыгают
	o.Beard = V3(0.1, 0, 0)
end

-- Трюк: топнул, скала выросла под ним, собрал все четыре копыта на верхушке, поймал равновесие, постоял хозяином, топнул ещё раз, скала рассыпалась. own.trick от 0 до 1.
local LONG = 4.9
local STAMP, UP, TOP, CRACK, OFF, HIT = { 0.24, 0.5 }, 0.72, 1.16, 3.1, 3.3, 3.84
local HIGH = 2.3 -- верхушка скалы
local SPOT = { LegFL = V3(-0.42, 0, -0.42), LegFR = V3(0.42, 0, -0.3), LegBL = V3(-0.42, 0, 0.62), LegBR = V3(0.42, 0, 0.78) } :: { [string]: Vector3 } -- где на ней копыта
local function tower(t: number): number -- высота скалы
	return HIGH * keys({ { UP - 0.04, 0 }, { UP + 0.16, 0.72 }, { TOP - 0.06, 1 } }, t)
end
local function body(t: number): number -- на сколько поднят зверь
	if t < UP then
		return 0
	elseif t < TOP then
		local u = (t - UP) / (TOP - UP)
		u = u * u * 1.16 / (u + 0.16) -- сначала поддаются ноги, потом поехало тело
		return HIGH * u + 1 * u * (1 - u)
	elseif t < OFF then
		return HIGH
	elseif t < HIT then
		local u = (t - OFF) / (HIT - OFF)
		return HIGH * (1 - u) + 3.2 * u * (1 - u)
	end
	return 0
end
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	rest(o, p, i)
	local press = hill(t, 0.5, 0.64, 0.68, 0.8)
	local on = hill(t, TOP - 0.1, TOP + 0.06, OFF - 0.05, OFF + 0.05)
	local wob = hill(t, TOP, TOP + 0.08, 1.35, 1.85)
	local king = hill(t, 1.7, 2.1, 2.95, 3.1)
	local calm = 1 - max(on, hill(t, 0.05, 0.2, 4.6, 4.85))
	local down, land = hill(t, OFF + 0.08, OFF + 0.34, HIT + 0.02, HIT + 0.3), hill(t, HIT - 0.01, HIT + 0.17, HIT + 0.18, HIT + 0.5)
	local stamp = 0
	for _, at in STAMP do
		stamp = max(stamp, hill(t, at - 0.17, at - 0.06, at - 0.05, at))
	end
	local again = hill(t, CRACK - 0.3, CRACK - 0.1, CRACK - 0.08, CRACK)
	local q = t * 9.5
	i.own.soar = 0.9 * body(t) / HIGH * HIGH * 0.8
	o.x = o.x * calm + wob * 0.14 * sin(q)
	o.y += body(t) - 0.5 * press - 0.16 * on + 0.1 * king - 0.68 * land - 0.1 * again
	o.z = wob * 0.1 * cos(q * 0.8)
	o.roll = o.roll * calm + wob * 0.13 * sin(q + 0.6)
	o.pitch += 0.05 * press + wob * 0.06 * cos(q * 0.8) + 0.05 * king + 0.16 * cos(min(1, max(0, (t - OFF) / (HIT - OFF))) * pi) * hill(t, OFF - 0.02, OFF + 0.14, HIT - 0.06, HIT + 0.16) - 0.07 * land
	o.arch += 0.16 * on + 0.1 * press - 0.05 * king
	o.twist = wob * 0.1 * sin(q - 0.5)
	o.swell = 0.1 * king
	o.neck = o.neck * calm - 0.22 * stamp - 0.28 * press + 0.2 * king - 0.1 * wob + 0.06 * wob * sin(q * 1.2) - 0.75 * down
	o.nose = o.nose * calm + 0.14 * king - 0.2 * press - 0.3 * down
	o.look = o.look * calm + 0.2 * wob * sin(q * 0.7) + king * 0.75 * sin((t - 2) * 2.9) -- обводит взглядом всё, что ниже
	o.tilt = o.tilt * calm - 0.16 * wob * sin(q + 0.6)
	o.jaw = 0.03 + 0.2 * hill(t, 1.95, 2.05, 2.5, 2.65)
	ears(o, 0.5 * max(wob, down), 0.1 + 0.4 * wob * sin(q - 0.5))
	o.Tail = V3(0.5 * max(on, press), 0.3 * wob * sin(q - 1), 0)
	o.Beard += V3(0.3 * king * sin(t * 4), 0, 0.3 * wob * sin(q - 1.2))
	if t > 0.07 and t < STAMP[2] then
		o.fFR = 1
	end
	o.FR, o.cFR = V3(0, 0.75 * stamp, -0.25 * stamp), 0.8 * stamp
	i.own.perch = if t > UP and t < HIT then t else 0
	-- Встряхнулся от крошки.
	local shake = hill(t, 4.05, 4.2, 4.5, 4.75)
	if shake > 0 then
		local w = (t - 4.05) * TAU * 3.9
		o.tilt += 0.34 * shake * sin(w)
		o.twist += 0.15 * shake * sin(w - 0.8)
		o.roll += 0.1 * shake * sin(w - 1.3)
		o.Beard += V3(0, 0, 0.7 * shake * sin(w - 1))
		ears(o, 0.3 * shake, 0.6 * shake * sin(w - 0.6))
		o.Tail += V3(0.4 * shake, 0.6 * shake * sin(w - 2.2), 0)
	end
end
Beast.trick = { long = LONG, sound = 1.95 / LONG, event = "big" }

-- Копыта на скале: место задано в мире, поза переводит его в оси качающегося тела. Ещё здесь мотает головой, когда на него сели.
function Beast.finish(o: any, b: Kit.Body, dt: number)
	local own = b.own
	local t: number = own.perch or 0
	if b.state ~= "trick" then
		own.perch, t = 0, 0
	end
	own.nod = max(0, (own.nod or 0) - dt / 0.75)
	if own.nod > 0 then
		local u = 1 - own.nod
		local w = sin(u * pi) ^ 2
		o.neck, o.nose = (o.neck or 0) + 0.3 * w, (o.nose or 0) + 0.12 * w
		o.tilt = (o.tilt or 0) + 0.2 * w * sin(u * 15)
	end
	if t <= 0 then
		return
	end
	local s = b.s
	local hinge = CF(b.homes.Chest)
	local at = CF((o.x or 0) * s, (o.y or 0) * s + b.bob, (o.z or 0) * s) * hinge * A((o.pitch or 0) + (o.arch or 0) / 2, 0, o.roll or 0) * hinge:Inverse()
	local lift = ease((t - UP) / (TOP - UP - 0.02)) * (1 - ease((t - OFF) / 0.2)) -- собирает копыта; к земле снова врозь
	local shuffle = hill(t, TOP, TOP + 0.08, 1.35, 1.8)
	local knock = hill(t, CRACK - 0.3, CRACK - 0.1, CRACK - 0.07, CRACK)
	for n, l in b.legs do
		local home = V3(l.a.X / s, 0, l.a.Z / s + (if l.front then 0.25 else -0.2))
		local p = home:Lerp(SPOT[l.name], lift)
		local y = if t < TOP then max(tower(t), body(t)) * 1 elseif t < OFF then HIGH else body(t) - 0.15 * hill(t, OFF, OFF + 0.1, HIT - 0.1, HIT) + 0.7 * hill(t, OFF + 0.02, OFF + 0.2, HIT - 0.24, HIT - 0.04)
		local tap = max(0, sin(t * 19 + n * pi / 2 * 3)) * shuffle * 0.22 -- переступает, пока ловит равновесие
		if l.name == "LegFR" then
			tap += 0.7 * knock
			p -= V3(0, 0, 0.2 * knock)
		end
		local q = at:Inverse() * ((p + V3(0, y + tap, 0)) * s + V3(0, l.a.Y, 0)) - l.a
		o["f" .. l.key] = 1
		o[l.key] = V3(q.X * l.side, q.Y, q.Z) / s
		o["c" .. l.key] = (o.pitch or 0) + (o.arch or 0) / 2 + 0.8 * knock * (if l.name == "LegFR" then 1 else 0) + 0.7 * hill(t, OFF + 0.02, OFF + 0.2, HIT - 0.24, HIT - 0.04) -- подошва ровно на льду
	end
end

-- Скала: семь ледяных клиньев, растут вразнобой, по краям ниже, сверху снег.
local ICE = { Color3.fromHex("5AA9DC"), Color3.fromHex("7CC8EE"), Color3.fromHex("3E86C4"), Color3.fromHex("A5E1F7") }
local CHIP: Make.Burst = { color = Color3.fromHex("DDF6FF"), color2 = Color3.fromHex("6FBCE8"), size = 0.55, life = 0.6, speed = 15, spread = 75, gravity = 60 }
local DUST: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.5, life = 0.5, speed = 11, spread = 30, gravity = 55 }
local function rock(one: any, t: number)
	local base: CFrame, s = one.at, one.body.s
	local broken = t - OFF
	for n = 0, 7 do
		local key = "ice" .. n
		local p = one.props[key]
		if t < UP - 0.03 or broken > 0.62 then
			if p then
				p:Destroy()
				one.props[key] = nil
			end
			continue
		end
		local way = n * TAU / 6 + 0.4
		local cap = n == 7
		local r = if n == 0 or cap then 0 else 0.95
		local top = if n == 0 or cap then 1 else 0.45 + 0.13 * ((n * 5) % 4)
		local long = HIGH + 0.6
		local size = if cap then V3(1.75, 0.16, 2.05) else V3(if n == 0 then 1.55 else 1, long, if n == 0 then 1.85 else 1.05)
		local h = tower(t - 0.02 * n * (if cap then 0 else 1)) * top
		local at = CF(r * sin(way), h - (if cap then 0.02 else long / 2), 0.16 + 1.15 * r * cos(way)) * A(0, way, 0) * A(if r > 0 then 0.2 else 0, if n == 0 or cap then 0.1 else 0.6, 0)
		if cap then
			at = CF(0, h + 0.03, 0.16) * A(0, 0.1, 0)
		end
		if broken > 0 then -- разлетается: клин валится наружу и уходит в снег
			local out = if n == 0 or cap then Vector3.zero else V3(sin(way), 0, cos(way)) * 6.4 * broken
			local down = if n == 0 or cap then -30 * broken * broken else 2.5 * broken - 13 * broken * broken -- середина уходит из-под копыт раньше зверя
			at = CF(out + V3(0, down, 0)) * at * (if n == 0 or cap then A(0.35 * broken, 0, 0.5 * broken) else A(1.7 * broken, 0, 1.2 * broken * (if n % 2 == 0 then 1 else -1)))
		end
		if not p then
			p = Make.part(size * s, base, if cap then Color3.new(1, 1, 1) else ICE[n % #ICE + 1], Rig.root, if cap then nil else Enum.Material.Glass)
			one.props[key] = p
		end
		p.CFrame = base * CF(at.Position * s) * at.Rotation
	end
end
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	rock(one, t)
	local wob = hill(t, TOP - 0.05, TOP + 0.1, 1.45, 1.85)
	local look, cheer = hill(t, 1.85, 2.1, 2.45, 2.65), hill(t, 2.55, 2.72, 2.95, 3.08)
	local fall, hit = hill(t, OFF + 0.05, OFF + 0.25, HIT - 0.08, HIT + 0.16), hill(t, HIT, HIT + 0.14, HIT + 0.18, HIT + 0.5)
	local squash = hill(t, UP - 0.02, UP + 0.1, UP + 0.16, TOP + 0.02)
	local q = t * 9.5
	-- Прижало на подъёме; ловит равновесие руками против крена; козырьком смотрит с вершины; кулак вверх; на спуске привстал.
	s.back += V3(0.34 * squash + 0.1 * wob - 0.12 * look - 0.16 * cheer + 0.16 * fall + 0.45 * hit, 0.12 * wob * sin(q * 0.7), -0.3 * wob * sin(q + 0.2))
	s.lean += V3(0, 0, -0.13 * wob * sin(q + 0.3))
	s.look += V3(0.3 * wob * sin(q * 0.7) + 0.7 * look * sin((t - 2) * 3.4), -0.3 * squash - 0.35 * wob + 0.2 * cheer - 0.3 * fall, 0.25 * wob * sin(q + 0.6))
	hands.lh, hands.rh = { free = wob }, { free = max(wob, look, cheer) }
	s.lh = s.lh:Lerp(V3(1.7, 0.1 + 0.6 * sin(q + 0.4), 0.1 + 0.2 * cos(q)), wob)
	s.rh = s.rh:Lerp(V3(1.7, 0.1 - 0.6 * sin(q + 0.4), 0.1 - 0.2 * cos(q)), wob):Lerp(V3(-0.42, 0.86, -0.86), look):Lerp(V3(0.35, 1.85 + 0.12 * sin(t * 22), -0.25), cheer)
	local splay = 0.3 * wob
	s.lf += V3(splay * (1 + 0.5 * sin(q)), 0.2 * splay, -0.25 * hit)
	s.rf += V3(splay * (1 - 0.5 * sin(q)), 0.2 * splay, -0.25 * hit)
	Saddle.rest(one, s, 0.28 * fall)
	local own = b.own
	if u < 0.03 then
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
	local hoof = base * CF(0.6 * b.s, 0.1, -1.6 * b.s)
	for _, at in STAMP do
		on(at, function()
			Kit.hit(b, 1.5 * b.s)
			Fx.burst(hoof, 9, DUST)
			tools.hear(hoof.Position, "step", 0.9, 0.7)
		end)
	end
	on(UP, function()
		for a = 0, 9 do
			Fx.burst(base * CF(sin(a * TAU / 10) * 1.9 * b.s, 0.1, cos(a * TAU / 10) * 2.1 * b.s), 3, CHIP)
		end
		tools.puff(base.Position, 1)
		tools.hear(base.Position, "land", 1.3, 0.9)
	end)
	on(TOP, function() -- четыре копыта сразу
		Kit.hit(b, 4 * b.s)
		Fx.burst(base * CF(0, HIGH * b.s, 0), 14, CHIP)
		tools.hear(base.Position, "step", 1.5, 0.9)
	end)
	on(CRACK, function()
		Kit.hit(b, 2 * b.s)
		Fx.burst(base * CF(0.4 * b.s, HIGH * b.s, -0.4 * b.s), 12, CHIP)
		tools.hear(base.Position, "land", 1.6, 0.6)
	end)
	on(OFF + 0.03, function()
		for k = 1, 4 do
			Fx.burst(base * CF(0, k * 0.5 * b.s, 0), 9, CHIP)
		end
		tools.hear(base.Position, "snow_out", 1.1, 0.8)
	end)
	on(HIT, function()
		Kit.hit(b, 6 * b.s)
		tools.puff((base * CF(0, 0.2, -1.5 * b.s)).Position, 1.2)
		tools.puff((base * CF(0, 0.2, 1.8 * b.s)).Position, 0.8)
		tools.hear(base.Position, "land", 0.9, 0.9)
	end)
	on(4.15, function()
		tools.hear(base.Position, "snow_shake", 1, 0.4)
	end)
end

-- Посадка чехардой. Игрок стоит за крупом; разбег в три шага, толчок двумя, руки на круп, ноги врозь, сел. Козёл подставил зад, от рук просел, от седока подбоченился и мотнул рогами.
local RUN, KICK = 8.5, 5.55 -- откуда бежит и где толкается: за серединой зверя, круп кончается на 4.6
local SAT = 1.14
function Beast.berth(_: any): CFrame
	return CF(0, 0, -RUN)
end
Beast.board = { long = 1.62, root = 0.5, free = 1.26, sat = SAT, weight = 8, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.glance = one.side * -0.75 * hill(t, 0, 0.2, 0.5, 0.72)
	if t > SAT and not one.hits.nod then
		one.hits.nod, own.nod = true, 1
	end
	return if t < SAT then "lie" else nil, if t < SAT then 0.3 else 0.34
end }
function Beast.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s, how = Saddle.call(one, t, left, at)
	local go = ease(1 - left / 0.35) -- уже клонится в разбег
	s.back += V3(0.16 * go, 0, 0)
	how.reach = 0
	return s, how
end
type Trip = { [string]: { any } }
function Beast.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local R, J = RUN, KICK
	local S: Trip = {
		hip = { { 0, v(0, 0, R) }, { 0.12, v(0, -0.12, R - 0.3) }, { 0.26, v(0, -0.02, R - 1.2) }, { 0.4, v(0, -0.1, J + 0.7) }, { 0.5, v(0, -0.5, J + 0.1) }, { 0.6, v(0, 0.2, J - 0.35) }, { 0.74, v(0, y * 0.72 + 0.3, J - 0.95) }, { 0.9, v(0, y + 0.95, z + 1.15) }, { 1.03, v(0, y + 0.55, z + 0.25) }, { SAT, v(0, y, z), hold = true }, { 1.36, ride.hip } },
		lean = { { 0, Vector3.zero }, { 0.14, V3(0.24, 0, 0) }, { 0.4, V3(0.2, 0, 0) }, { 0.5, V3(0.02, 0, 0) }, { 0.62, V3(0.3, 0, 0) }, { 0.78, V3(0.85, 0, 0) }, { 0.9, V3(0.55, 0, 0) }, { 1.05, V3(0.05, 0, 0) }, { SAT, V3(-0.05, 0, 0) }, { 1.4, ride.lean } },
		back = { { 0, V3(0.08, 0, 0) }, { 0.26, V3(0.14, 0.12, 0) }, { 0.4, V3(0.1, -0.12, 0) }, { 0.5, V3(0.34, 0, 0) }, { 0.62, V3(-0.05, 0, 0) }, { 0.8, V3(0.3, 0, 0) }, { 1.04, V3(0.02, 0, 0) }, { 1.24, V3(0.44, 0, 0), hold = true }, { 1.44, V3(-0.1, 0, 0) }, { 1.62, ride.back } },
		look = { { 0, V3(0, -0.1, 0) }, { 0.5, V3(0, 0.15, 0) }, { 0.78, V3(0, 0.15, 0) }, { 1.05, V3(0, -0.25, 0) }, { 1.3, V3(0, -0.2, 0) }, { 1.62, ride.look } },
		-- Разбег: правая, левая, обе. Стоит, пока тело проезжает над ней.
		rf = { { 0, v(0.5, 0, R) }, { 0.04, v(0.5, 0.05, R) }, { 0.13, v(0.45, 0.5, R - 0.65) }, { 0.22, v(0.42, 0, R - 1.45), hold = true }, { 0.33, v(0.42, 0.02, R - 1.45) }, { 0.41, v(0.5, 0.45, J + 0.65) }, { 0.48, v(0.6, 0, J), hold = true }, { 0.57, v(0.6, 0, J), hold = true }, { 0.7, v(1.2, 0.8, J) }, { 0.84, v(1.95, h * 0.5, z + 2.1) }, { 0.98, v(1.95, h - 1.35 * k, z + 0.9) }, { 1.12, v(ride.rf.X * k + 0.35, h - 1.6 * k, z - 0.05) }, { 1.24, v(ride.rf.X * k + 0.25, h - 1.75 * k, z - 0.3) }, { 1.42, ride.rf } },
		lf = { { 0, v(0.5, 0, R), hold = true }, { 0.16, v(0.5, 0, R) }, { 0.25, v(0.45, 0.5, R - 1.05) }, { 0.33, v(0.45, 0.35, R - 2.2) }, { 0.42, v(0.6, 0, J + 0.05), hold = true }, { 0.57, v(0.6, 0, J + 0.05), hold = true }, { 0.7, v(1.2, 0.8, J + 0.05) }, { 0.84, v(1.95, h * 0.5, z + 2.1) }, { 0.98, v(1.95, h - 1.35 * k, z + 0.9) }, { 1.12, v(ride.lf.X * k + 0.35, h - 1.6 * k, z - 0.05) }, { 1.24, v(ride.lf.X * k + 0.25, h - 1.75 * k, z - 0.3) }, { 1.42, ride.lf } },
		lt = { { 0, Vector3.zero }, { 0.2, V3(0, 0.6, 0) }, { 0.42, V3(0.1, 0.05, 0), hold = true }, { 0.54, V3(0.1, 0.2, 0) }, { 0.66, V3(0.3, 1, 0) }, { 0.95, V3(0.6, 0.6, 0) }, { 1.35, ride.lt } },
		rt = { { 0, Vector3.zero }, { 0.1, V3(0, 0.7, 0) }, { 0.22, V3(0, 0.05, 0), hold = true }, { 0.36, V3(0, 0.7, 0) }, { 0.48, V3(0.1, 0.05, 0) }, { 0.66, V3(0.3, 1, 0) }, { 0.95, V3(0.6, 0.6, 0) }, { 1.35, ride.rt } },
		lh = { { 0, V3(0.35, -1.8, 0) }, { 0.14, V3(0.35, -1.5, -0.7) }, { 0.3, V3(0.35, -1.6, 0.6) }, { 0.44, V3(0.45, -1.5, 0.85) }, { 0.6, V3(0.4, -0.3, -1.4) }, { 0.95, V3(0.5, -1.4, -0.9) }, { 1.3, ride.lh } },
		rh = { { 0, V3(0.35, -1.8, 0) }, { 0.14, V3(0.35, -1.6, 0.6) }, { 0.3, V3(0.35, -1.5, -0.7) }, { 0.44, V3(0.45, -1.5, 0.85) }, { 0.6, V3(0.4, -0.3, -1.4) }, { 0.95, V3(0.5, -1.4, -0.9) }, { 1.3, ride.rh } },
	}
	local s = Stance.play(S :: any, t, ride)
	if t > 0.95 then
		local low = Kit.touch(b, s.hip * k + V3(0, one.doll.d.stand, 0), A(0, s.lean.Y, 0) * A(-s.lean.X, 0, -s.lean.Z), one.low, one.deep) * ease((t - 0.98) / 0.1)
		s.hip += V3(0, if t > SAT + 0.02 then low else max(0, low), 0) / k
	end
	if t > 0.68 and not one.hits.push then -- руки ударили о круп
		one.hits.push = true
		Kit.hit(b, 5 * b.s)
		tools.hear((q * V3(0, 0, 1)), "step", 1.2, 0.4)
	elseif t > 0.56 and not one.hits.kick then
		one.hits.kick = true
		tools.puff(one.at * V3(0, 0, KICK), 0.45)
	end
	local o: any = { step = true }
	local palm, grab = hill(t, 0.56, 0.68, 0.84, 0.95), ease((t - 1.02) / 0.16)
	local function hand(side: number): any
		return if grab > 0 then { at = Kit.grip(b, side), n = V3(0.7 * side, 0.6, 0.2), w = grab } else { at = q * V3(0.36 * side, 0.06, 0.95), n = V3(0, 1, 0.1), w = palm }
	end
	o.lh, o.rh = hand(-1), hand(1)
	return s, o
end

-- Сход гимнаста: качнулся, обе ноги махом назад и через круп на свою сторону, приземлился, руки вверх. Козёл держит спину ровно и потом кивает.
Beast.leave = { long = 1.16, off = 0.34, feet = 0.68, aside = 3, pose = function(one: any, t: number): (string?, number)
	one.body.own.glance = one.side * -0.7 * hill(t, 0.4, 0.75, 5, 6)
	return "lie", 0.34
end }
function Beast.slide(one: any, t: number): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X = -(one.look.wide + 1.15)
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local S: Trip = {
		hip = { { 0, ride.hip }, { 0.1, v(0, y - 0.02, z + 0.02) }, { 0.28, v(-0.1, y + 0.75, z - 0.12) }, { 0.42, v(X * 0.45, y + 0.85, z + 0.05) }, { 0.56, v(X * 0.88, y * 0.5, z + 0.05) }, { 0.68, v(X, -0.1, z) }, { 0.8, v(X, -0.66, z) }, { 0.96, v(X, 0, z) }, { 1.12, v(X, 0, z) } },
		lean = { { 0, ride.lean }, { 0.1, V3(0.1, 0, 0) }, { 0.28, V3(1.05, 0, 0.1) }, { 0.42, V3(0.95, -0.1, -0.3) }, { 0.58, V3(0.25, -0.4, -0.1) }, { 0.7, V3(0.1, -0.7, 0) }, { 0.82, V3(0.28, -0.85, 0) }, { 1, V3(-0.06, -1.25, 0) }, { 1.14, V3(0, -1.57, 0) } },
		back = { { 0, ride.back }, { 0.1, V3(0.28, 0, 0) }, { 0.3, V3(-0.1, 0, 0) }, { 0.45, V3(-0.15, 0, -0.15) }, { 0.66, V3(0.05, 0, 0) }, { 0.8, V3(0.34, 0, 0) }, { 0.98, V3(-0.14, 0, 0) }, { 1.14, Vector3.zero } },
		look = { { 0, ride.look }, { 0.3, V3(0, 0.3, 0) }, { 0.5, V3(0.3, -0.2, 0) }, { 0.8, V3(0, 0, 0) }, { 0.98, V3(-0.1, 0.25, 0) }, { 1.14, V3(-0.5, 0.1, 0) } },
		rf = { { 0, ride.rf }, { 0.08, v(1.45, h - 1.6 * k, z - 0.5) }, { 0.2, v(1.3, h - 0.5 * k, z + 1.9) }, { 0.31, v(0.5, h + 0.9, z + 2.5) }, { 0.42, v(-0.9, h + 0.95, z + 2.2) }, { 0.56, v(X + 0.3, h * 0.45, z + 1) }, { 0.68, v(X + 0.24, 0, z + 0.42), hold = true }, { 1.2, v(X + 0.24, 0, z + 0.42) } },
		lf = { { 0, ride.lf }, { 0.08, v(1.45, h - 1.6 * k, z - 0.5) }, { 0.2, v(1.6, h - 0.7 * k, z + 1.8) }, { 0.31, v(1.3, h + 0.45, z + 2.4) }, { 0.42, v(1.9, h + 0.3, z + 2) }, { 0.56, v(-X + 0.25, h * 0.35, z + 0.7) }, { 0.67, v(-X + 0.2, 0, z - 0.3), hold = true }, { 1.2, v(-X + 0.2, 0, z - 0.3) } },
		lt = { { 0, ride.lt }, { 0.25, V3(0.1, 1.3, 0) }, { 0.5, V3(-0.3, 0.9, 0) }, { 0.68, V3(-0.8, 0.1, 0) }, { 1.12, V3(-1.4, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.25, V3(0.1, 1.3, 0) }, { 0.5, V3(0.4, 0.9, 0) }, { 0.68, V3(0.9, 0.1, 0) }, { 1.12, V3(1.4, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.5, V3(0.7, -1, -0.8) }, { 0.7, V3(1, -1.1, -0.3) }, { 0.82, V3(0.8, -0.9, -0.9) }, { 0.95, V3(0.75, 1.75, -0.2) }, { 1.02, V3(0.75, 1.7, -0.15) }, { 1.16, V3(0.4, -1.5, -0.3) } },
		rh = { { 0, ride.rh }, { 0.5, V3(0.9, -0.8, -0.3) }, { 0.7, V3(1, -1.1, -0.3) }, { 0.82, V3(0.8, -0.9, -0.9) }, { 0.95, V3(0.75, 1.75, -0.2) }, { 1.02, V3(0.75, 1.7, -0.15) }, { 1.16, V3(0.4, -1.5, -0.3) } },
	}
	local s = Stance.play(S :: any, t, ride)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.7, 0.6, 0.2), w = 1 - ease((t - 0.3) / 0.14) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.7, 0.6, 0.2), w = 1 - ease((t - 0.36) / 0.16) }
	return s, o
end

return Beast :: Kit.Look
