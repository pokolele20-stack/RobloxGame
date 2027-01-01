--!strict
-- Лесной олень-дух. Характер: благородный хозяин леса, ничего не делает второпях и со всеми вежлив. Главный миг: касается снега рогами, и под ним расцветает весна, а он танцует на ней на месте.
-- С ним сперва здороваются: олень и игрок кланяются друг другу, потом олень подаёт согнутую ногу ступенькой. Держатся за светлую гриву. Слезают на роге: олень поворачивает голову к седлу, седок берётся за ветку, и тот опускает его на снег.
-- Как ходят олени на самом деле: шаг высокий, в четыре такта, голова кивает; рысь парит: ноги накрест и долгая пауза в воздухе; галоп лёгкий, задние заходят за передние, через ограду переносит себя с подобранными ногами.
-- Рога тяжёлые: шея отдаёт под ними, когда тело дёрнулось вверх, и догоняет его потом (finish).
-- Числа в мерках и радианах модели (assets/models/spirit_stag.json), что значит каждое, сказано в Kit.
local Art = require(script.Parent.Parent.Art)
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Sound = require(script.Parent.Parent.Sound)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local Beast: any = {
	firm = true, height = 11.3, run = 37, touch = 0.55, alight = 0.43, fidget = true, close = 0.72, bye = true, nose = 5.9, zoom = 19, bounce = 16, start = 0.7, spring = 1.35, loft = 0.22, bow = 0.5,
	seat = V3(0, 7.98, 1.6), reins = true, grip = { V3(0.5, 9.55, -0.75), V3(0.45, 9.3, -0.45) }, wide = 1.75, hang = V3(1.75, -1.65, -0.15),
	pad = { { -0.3, 8.33, 1, 1 }, { 0, 8.4, 1, 1 }, { 0.3, 8.33, 1, 1 }, { -0.3, 8.23, 1.3, 1 }, { 0, 8.3, 1.3, 1 }, { 0.3, 8.23, 1.3, 1 }, { -0.3, 8.07, 1.6, 0 }, { 0, 8.11, 1.6, 0 }, { 0.3, 8.07, 1.6, 0 }, { -0.3, 8.02, 1.9, 0 }, { 0, 8.06, 1.9, 0 }, { 0.3, 8.02, 1.9, 0 }, { -0.3, 7.92, 2.2, 0 }, { 0, 7.94, 2.2, 0 }, { 0.3, 7.92, 2.2, 0 } },
	push = 1.6, track = "hoof",
	legs = { LegFL = { tip = 0.9, heel = 0.03 }, LegFR = { tip = 0.9, heel = 0.03 }, LegBL = { tip = 1.32, heel = -0.39 }, LegBR = { tip = 1.32, heel = -0.39 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.78 + 0.065 * v end, duty = 0.6, high = { F = 1.5, B = 1 }, curl = { F = 0.95, B = 0.5 }, off = { LegBL = 0, LegFL = 0.25, LegBR = 0.5, LegFR = 0.75 }, hit = 0.2 } },
		{ name = "trot", gait = { from = 12, rate = function(v) return 1.45 + 0.046 * v end, duty = 0.4, high = { F = 2, B = 1.5 }, curl = { F = 1.2, B = 0.7 }, off = { LegFL = 0, LegBR = 0.02, LegFR = 0.5, LegBL = 0.52 }, hit = 0.3 } },
		{ name = "gallop", gait = { from = 27, rate = function(v) return 1.65 + 0.02 * v end, duty = 0.26, high = { F = 2.1, B = 1.9 }, curl = { F = 1.3, B = 0.8 }, off = { LegBL = 0, LegBR = 0.06, LegFL = 0.42, LegFR = 0.54 }, hit = 0.5 } },
	},
	stride = {
		walk = { B = { roll0 = 0.02, flat = 0.593, from = 0.151, sl = 0.292, ext = 0.951, swing = { { -0.1, V3(0.602, -1.59, 3.42) }, { 0, V3(0.748, -2.9, 2.64) }, { 0.223, V3(1.04, -2.11, 2.86) }, { 0.467, V3(0.868, -1.88, 2.21) }, { 0.815, V3(-0.0906, -2.54, 0.946) }, { 0.91, V3(-0.526, -2.14, -0.0537) }, { 1, V3(0.02, -2.79, 0.98) }, { 1.1, V3(-0.526, -2.23, 0.479) } } }, F = { roll0 = 0.02, flat = 0.256, from = 0.289, sl = 0.176, ext = 0.926, swing = { { -0.1, V3(0.667, -2.29, 2.6) }, { 0, V3(0.641, -2.92, 1.31) }, { 0.264, V3(1.48, -2.93, 1.22) }, { 0.533, V3(1.1, -2.52, 0.051) }, { 0.778, V3(0.648, -2.62, -0.304) }, { 0.91, V3(-0.0342, -2.08, -1.15) }, { 1, V3(0.02, -3.01, -1.02) }, { 1.1, V3(-0.0353, -1.97, -0.637) } } } },
		trot = { B = { roll0 = 0.02, flat = 0.42, from = 0.231, sl = -0.0139, ext = 0.922, swing = { { -0.1, V3(0.282, -1.78, 3.07) }, { 0, V3(0.46, -2.69, 2.68) }, { 0.259, V3(1.03, -2.29, 2.52) }, { 0.617, V3(0.898, -1.97, 1.65) }, { 0.82, V3(0.29, -2.28, 1.12) }, { 0.91, V3(-0.976, -1.32, 0.0503) }, { 1, V3(0.02, -2.83, 0.375) }, { 1.1, V3(-0.976, -0.939, 1.11) } } }, F = { roll0 = 0.02, flat = 0.25, from = 0.346, sl = -0.215, ext = 0.968, swing = { { -0.1, V3(0.864, -2.5, 0.873) }, { 0, V3(0.617, -3.21, 1.05) }, { 0.0992, V3(1.02, -2.9, 1.56) }, { 0.388, V3(1.52, -2.76, 0.691) }, { 0.636, V3(0.43, -2.3, -0.738) }, { 0.91, V3(-0.287, -2.18, -1.37) }, { 1, V3(0.02, -3.11, -0.951) }, { 1.1, V3(-0.29, -1.83, -0.294) } } } },
		gallop = { B = { roll0 = 0.02, flat = 0.575, from = 0.173, sl = -0.0454, ext = 0.921, swing = { { -0.1, V3(-0.347, -0.962, 3.67) }, { 0, V3(0.552, -2.01, 3.22) }, { 0.09, V3(0.532, -1.9, 3.08) }, { 0.613, V3(0.996, -1.81, 1.8) }, { 0.82, V3(0.86, -1.83, 1.37) }, { 0.91, V3(1.02, -0.0151, 0.59) }, { 1, V3(0.02, -2.76, 0.41) }, { 1.1, V3(1.02, 0.747, 3.12) } } }, F = { roll0 = 0.02, flat = 0.25, from = 0.379, sl = 0.0211, ext = 0.941, swing = { { -0.1, V3(-0.395, -1.75, 1.94) }, { 0, V3(0.476, -2.16, 2.43) }, { 0.323, V3(1.52, -3.14, 0.972) }, { 0.545, V3(0.996, -2.37, -0.564) }, { 0.701, V3(0.171, -1.69, -1.3) }, { 0.91, V3(-0.394, -1.85, -2.13) }, { 1, V3(0.02, -3.1, -0.24) }, { 1.1, V3(-0.399, -1.53, 0.181) } } } },
	},
	soft = {
		EarL = { 3.1, 0.32, 0.6 }, EarR = { 2.9, 0.32, 0.6 },
		Tail = { 2.4, 0.4, 0.35 }, Tail2 = { 2, 0.36, 0.5 }, Tail3 = { 1.8, 0.34, 0.6 }, TailBL = { 2.3, 0.4, 0.35 }, TailBL2 = { 1.9, 0.36, 0.5 }, TailBL3 = { 1.7, 0.34, 0.6 }, TailBR = { 2.5, 0.4, 0.35 }, TailBR2 = { 2.1, 0.36, 0.5 }, TailBR3 = { 1.9, 0.34, 0.6 },
	},
	lay = { { "Tail2", "Tail3", 0.5 }, { "Tail3" }, { "TailBL2", "TailBL3", 0.5 }, { "TailBL3" }, { "TailBR2", "TailBR3", 0.5 }, { "TailBR3" } },
	poses = {},
}
local P = Beast.poses

local function ears(o: Kit.Pose, back: number, drop: number) -- назад и вниз
	o.EarL, o.EarR = V3(0, back, drop), V3(0, -back, -drop)
end
local LOCKS: { [string]: number } = { Tail = 0, TailBL = 1, TailBR = -1 }
-- Хвост из трёх прядей: up поднят, sway размах, t фаза. Кончики запаздывают.
local function tail(o: Kit.Pose, up: number, sway: number, t: number)
	for name, side in LOCKS do
		local lag = t - 0.5 * abs(side)
		o[name] = V3(-up + 0.04 * sin(lag * 1.3), sway * sin(lag) - 0.05 * side, 0)
		o[name .. "2"] = V3(-0.6 * up + 0.07 * sin(lag * 1.3 - 0.8), 1.2 * sway * sin(lag - 0.8), 0)
		o[name .. "3"] = V3(-0.4 * up + 0.1 * sin(lag * 1.3 - 1.6), 1.4 * sway * sin(lag - 1.6), 0)
	end
end
local function beat(t: number, every: number, at: number, long: number): number -- короткий рывок раз в every секунд
	local u = (t + at) % every
	return if u < long then sin(u / long * pi) ^ 2 else 0
end

-- Стоит: шея высоко, слушает лес; уши поворачиваются по одному.
local function rest(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local breath, lean = sin(t * 1.8), sin(t * 0.66)
	o.x, o.y, o.roll = 0.1 * lean, -0.15 + 0.045 * breath, -0.014 * lean
	o.arch, o.pitch = 0.012 * breath, 0.01 * sin(t * 0.57)
	o.neck = 0.02 + 0.025 * breath + 0.035 * sin(t * 0.41)
	o.look, o.tilt = 0.24 * sin(t * 0.46) + 0.13 * sin(t * 1.07 + 1), 0.04 * sin(t * 0.72 + 2)
	o.nose = 0.03 + 0.035 * sin(t * 0.63)
	o.EarL = V3(0, -0.35 * ease(2 * sin(t * 0.9)) + 0.5 * beat(t, 3.7, 0, 0.3), 0.08)
	o.EarR = V3(0, 0.35 * ease(2 * sin(t * 0.9 + 2)) - 0.5 * beat(t, 4.9, 1, 0.28), -0.08)
	tail(o, 0.02 + 0.03 * breath, 0.1, t * 1.25)
end
-- Круг 12,6 с: замер с поднятой ногой и слушает, оглянулся на седока, качнул рогами и стряхнул листья.
function P.idle(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	local t = (i.t + 4) % 12.6
	local hark, back, toss = hill(t, 0.3, 0.9, 2.6, 3.2), hill(t, 4.8, 5.4, 6.5, 7.2), hill(t, 9, 9.25, 9.95, 10.4)
	if t > 0.3 and t < 3.25 then
		o.fFR = 1
	end
	o.FR, o.cFR = V3(0, 1.25, -0.55) * hark + V3(0, 0.1, 0.06) * hark * sin(t * 2.6), 1.15 * hark
	o.x -= 0.2 * hark
	o.neck += 0.1 * hark - 0.16 * toss - 0.2 * back
	o.look = o.look * (1 - max(back, hark)) + 0.75 * back + hark * 0.45 * sin(t * 1.9)
	o.tilt += 0.2 * back + 0.22 * toss * sin((t - 9) * 15)
	o.nose -= 0.14 * toss
	o.bend = 0.11 * back
	o.EarL += V3(0, -0.3 * hark, 0)
	o.EarR += V3(0, 0.3 * hark, 0)
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.38 + 0.1 * wave(p, 0.12, 2)
	o.pitch, o.roll = 0.016 * wave(p, 0.2, 2), 0.035 * wave(p, 0.05)
	o.x, o.bend = -0.1 * wave(p, 0.05), 0.055 * wave(p, 0.3)
	o.arch = 0.018 * wave(p, 0.4, 2)
	o.neck, o.nose = -0.05 + 0.07 * wave(p, 0.3, 2), 0.05 - 0.03 * wave(p, 0.34, 2) -- кивает в такт, рога остаются ровно
	o.look = -0.03 * wave(p, 0.3)
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 2.17), V3(0, 0, 2.17), V3(0, 0, 0.981), V3(0, 0, 0.981)
	ears(o, 0.1 + 0.1 * sin(i.t * 1.1), 0.08 * wave(p, 0.4, 2))
	tail(o, 0.1, 0.13, p * TAU)
end
-- Рысь парит: толкнулся и завис, колени высоко.
function P.trot(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.5 + 0.36 * wave(p, 0.44, 2)
	o.pitch, o.roll = 0.02 + 0.016 * wave(p, 0.3, 2), 0.02 * wave(p, 0.2)
	o.bend, o.arch = 0.04 * wave(p, 0.25), 0.02 + 0.02 * wave(p, 0.4, 2)
	o.neck, o.nose = 0.02, 0.03
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.38), V3(0, 0, 1.38), V3(0, 0, 0.857), V3(0, 0, 0.857)
	ears(o, 0.2, 0.1 * wave(p, 0.6, 2))
	tail(o, 0.28, 0.09, p * TAU)
	local _ = i
end
function P.gallop(o: Kit.Pose, p: number, i: Kit.Info)
	local on = 0.8 + 0.2 * clamp((i.speed - 20) / 20, 0, 1)
	o.y = -0.6 + on * (0.26 * wave(p, 0.93) + 0.27 * wave(p, 0.9, 2))
	o.z = -0.16 * wave(p, 0.35)
	o.pitch = on * 0.13 * wave(p, 0.27)
	o.arch = on * 0.2 * wave(p, 0.9)
	o.roll = 0.02 * wave(p, 0.05)
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.79), V3(0, 0, 1.79), V3(0, 0, 1.66), V3(0, 0, 1.66)
	o.neck = -0.06 - on * 0.08 * wave(p, 0.3)
	o.nose = 0.22
	ears(o, 0.5, 0.15 + 0.1 * wave(p, 0.2))
	tail(o, 0.42 + 0.12 * wave(p, 0.55), 0.07, p * TAU)
end

-- Прыжок. С разбега: передние подобраны под грудь, задние догоняют и складываются под животом, к земле передние раскрываются. На месте: лёгкий скачок с четырёх ног.
local FRONT = { { 0, V3(0, 1.7, 0.1) }, { 0.25, V3(0, 2.7, -0.7) }, { 0.55, V3(0, 2.5, -1.2) }, { 0.82, V3(0, 0.9, -2.1) }, { 1, V3(0, 0.3, -1.5) } }
local BACK = { { 0, V3(0, 0.1, 1.9) }, { 0.25, V3(0, 1, 2.5) }, { 0.55, V3(0, 2, 2) }, { 0.85, V3(0, 2.1, 1.3) }, { 1, V3(0, 1.7, 1) } } -- вперёд их выносит уже скок, когда передние стоят
local POGO = { { 0, V3(0, 0, 0.2) }, { 0.25, V3(0, 0.1, 0.25) }, { 0.55, V3(0, 1.5, 0.1) }, { 0.85, V3(0, 0.3, -0.2) }, { 1, V3(0, 0, -0.1) } }
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	local far = ease((i.speed - 5) / 9)
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	local pogo: Vector3 = keys(POGO, u)
	o.FL, o.FR = pogo:Lerp(keys(FRONT, u), far), pogo:Lerp(keys(FRONT, u - 0.06), far)
	o.BL, o.BR = (pogo * V3(1, 0.8, -1)):Lerp(keys(BACK, u), far), (pogo * V3(1, 0.8, -1)):Lerp(keys(BACK, u - 0.06), far)
	local tuck = 0.9 * hill(u, 0.2, 0.5, 0.6, 0.85)
	o.cFL = tuck * (1 - far) + far * keys({ { 0, 0.9 }, { 0.25, 1.5 }, { 0.55, 1 }, { 0.85, 0.05 }, { 1, 0 } }, u)
	o.cFR = o.cFL
	o.cBL = 0.5 * tuck * (1 - far) + far * keys({ { 0, 0.5 }, { 0.3, 0.9 }, { 0.7, 0.9 }, { 1, 0.7 } }, u)
	o.cBR = o.cBL
	o.pitch = far * keys({ { 0, 0.24 }, { 0.3, 0.18 }, { 0.6, -0.02 }, { 0.92, -0.15 }, { 1, -0.15 } }, u) + 0.06 * (1 - far) * sin(u * 9)
	o.arch = far * keys({ { 0, -0.08 }, { 0.4, -0.06 }, { 0.75, 0.08 }, { 1, 0.12 } }, u) + (1 - far) * 0.16 * hill(u, 0.1, 0.4, 0.7, 1)
	o.y = far * keys({ { 0, -0.6 }, { 0.2, -0.35 }, { 1, -0.1 } }, u)
	o.neck = far * keys({ { 0, 0 }, { 0.5, -0.24 }, { 1, -0.08 } }, u)
	o.nose = 0.06 - 0.14 * ease(u) * far
	ears(o, 0.35 * far, 0.1 + 0.35 * sin(u * pi))
	tail(o, 0.3 + 0.2 * sin(u * pi), 0.05, i.t * 4)
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.y -= 0.7
	tail(o, 0.35, 0.05, i.t * 4)
end

-- Принимает седока: own.bowed поклон, own.knee ступенька из согнутой ноги с его стороны, own.give рог подан к седлу, own.set рог опущен до снега. Всё от 0 до 1, ведут посадка и сход.
function P.lie(o: Kit.Pose, _: number, i: Kit.Info)
	local own, side = i.own, i.own.near or -1
	local breath = sin(i.t * 2)
	local bowed, knee, give, set = own.bowed or 0, own.knee or 0, own.give or 0, own.set or 0
	o.y, o.pitch, o.arch = -0.95 + 0.04 * breath - 0.25 * bowed - 0.65 * set, -0.08 - 0.04 * bowed - 0.07 * set, 0.03
	o.x = 0.28 * knee * -side -- вес на другую ногу
	o.FL, o.FR = V3(0.15, 0, -0.35), V3(0.15, 0, -0.35)
	o.BL, o.BR = V3(0.3, 0, 0.35), V3(0.3, 0, 0.5)
	o.neck = 0.02 * breath - 0.42 * bowed - 0.2 * give - 0.2 * set
	o.nose = 0.04 - 0.34 * bowed - 0.24 * give
	o.look = (own.glance or 0) * (1 - max(give, set)) - side * (0.9 * give * (1 - set) + 0.19 * set)
	o.tilt = -0.1 * (own.glance or 0) * (1 - max(give, set)) - side * (0.3 * give + 0.43 * set)
	if knee > 0.01 then
		local key = if side < 0 then "FL" else "FR"
		o["f" .. key], o[key], o["c" .. key] = 1, V3(0.15, 1.83, -0.75) * knee, 1.45 * knee
	end
	ears(o, 0.25, 0.1)
	tail(o, -0.3, 0.06, i.t * 1.4) -- прижат: через него несут ногу
end

-- Трюк «весна». own.trick от 0 до 1. Поклон до снега, от рогов расходится поляна; шесть тактов пиаффе, под каждым копытом вырастает цветок; привстал на задних, с рогов взлетели огоньки; один сел седоку на ладонь, тот его сдул; олень дважды встряхнул рогами, с них сорвались листья, и весна ушла под снег.
local LONG = 5
local DIP, BLOOM, DANCE, STEP, REAR, SET, BLOW, TOSS, FADE = 0.3, 0.72, 1.36, 0.285, 3.07, 3.7, 3.94, 4.1, 4.48
-- Встряхнул рогами: рывок в одну сторону, в другую, и рога ещё доходят по весу. late: насколько опаздывает эта часть тела.
local JERK = { { -0.16, 0 }, { -0.07, -0.25 }, { 0.05, 1 }, { 0.12, 0.9 }, { 0.28, -1 }, { 0.35, -0.9 }, { 0.49, 0.3 }, { 0.62, -0.08 }, { 0.72, 0 } }
local function jerk(t: number, late: number): number
	return keys(JERK, t - TOSS - late)
end
local function lifted(t: number, pair: number): number -- насколько поднята пара ног: 0 левая передняя с правой задней, 1 другая
	local u = (t - DANCE) / STEP
	if u < 0 or u >= 6 or math.floor(u) % 2 ~= pair then
		return 0
	end
	return sin((u % 1) * pi) ^ 1.3
end
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	rest(o, p, i)
	local calm = 1 - hill(t, 0.05, 0.25, 4.65, 4.97)
	local up = hill(t, 0, 0.2, 0.24, 0.42)
	local dip = hill(t, DIP, BLOOM, BLOOM + 0.16, DANCE - 0.02)
	local dance = hill(t, DANCE - 0.1, DANCE + 0.15, REAR - 0.15, REAR + 0.05)
	local rear, land = hill(t, REAR, REAR + 0.28, SET - 0.22, SET), hill(t, SET - 0.02, SET + 0.1, SET + 0.12, SET + 0.42)
	local press = hill(t, REAR - 0.14, REAR, REAR + 0.02, REAR + 0.16)
	local q = (t - DANCE) / STEP
	local hop = dance * sin((q % 1) * pi)
	local sway = dance * sin((q - 0.5) * pi / 2 * 2) -- с ноги на ногу
	o.x = o.x * calm + 0.2 * sway
	o.y += 0.1 * up - 0.75 * dip + 0.3 * hop - 0.1 * dance - 0.35 * press + 1.15 * rear - 0.55 * land
	o.z = 0.25 * rear
	o.pitch += 0.03 * up - 0.1 * dip + 0.05 * dance - 0.04 * press + 0.42 * rear - 0.05 * land
	o.roll = o.roll * calm - 0.045 * sway
	o.yaw = 0.07 * dance * sin(q * pi / 3)
	o.arch += 0.06 * dance + 0.04 * rear
	o.neck = o.neck * calm + 0.14 * up - 1.25 * dip + 0.1 * dance - 0.12 * hop + 0.12 * rear - 0.2 * land
	o.nose = o.nose * calm - 1.55 * dip - 0.26 * dance - 0.1 * rear -- в танце подбородок к груди
	o.Neck2 = V3(-0.45 * dip - 0.08 * dance, 0, 0)
	o.look = o.look * calm + 0.16 * sway + 0.14 * dip * sin((t - BLOOM) * 20) * hill(t, BLOOM, BLOOM + 0.05, 0.95, 1.1)
	o.tilt = o.tilt * calm + 0.09 * sway
	o.BL, o.BR = V3(0.1, 0, 0.1), V3(0.1, 0, 0.1)
	-- Рога тяжёлые: первой идёт голова, шея за ней, плечи последними.
	local shake = hill(t, TOSS - 0.14, TOSS, TOSS + 0.36, TOSS + 0.68)
	o.tilt += 0.44 * jerk(t, 0)
	o.look += 0.3 * jerk(t, 0.05)
	o.neck -= 0.2 * shake
	o.nose -= 0.1 * shake
	o.twist = -0.07 * jerk(t, 0.08)
	o.roll -= 0.05 * jerk(t, 0.1)
	o.x -= 0.14 * jerk(t, 0.1)
	o.y -= 0.16 * shake
	i.own.soar = 0.7 * rear
	i.own.steps = if t > DANCE - 0.25 and t < SET + 0.12 then t else 0
	ears(o, 0.3 * dip + 0.25 * rear, 0.08 + 0.08 * hop + 0.3 * jerk(t, 0.07))
	tail(o, 0.05 + 0.12 * dance + 0.25 * rear + 0.15 * dip, 0.1 + 0.16 * dance, if dance > 0 then q * pi else i.t * 1.25)
end
Beast.trick = { long = LONG, sound = 0.62 / LONG, event = "big" }

-- Рога тянут голову: пружина от ускорения груди. Ещё здесь копыта танца: их место на снегу, поза переводит его в оси качающегося тела.
function Beast.finish(o: any, b: Kit.Body, dt: number)
	local own, s = b.own, b.s
	local h = (o.y or 0) * s + b.bob
	local v = clamp((h - (own.hornH or h)) / max(dt, 1e-3), -25, 25) + clamp(b.info.vy, -45, 45)
	local push = clamp((v - (own.hornV or v)) / max(dt, 1e-3), -260, 260)
	own.hornH, own.hornV = h, v
	push = if push < 0 then push * 0.15 else push -- в полёте голова почти невесома, вниз её тянет толчок и удар о землю
	own.pull = (own.pull or 0) + (push - (own.pull or 0)) * (1 - math.exp(-dt / 0.03))
	local x, w: number = own.nod or 0, own.nodV or 0
	local n = max(1, math.ceil(dt / 0.01))
	for _ = 1, n do
		w += (-72 * x - 9.5 * w - 0.27 * own.pull) * dt / n
		x = clamp(x + w * dt / n, -0.5, 0.35)
	end
	own.nod, own.nodV = x, w
	local free = 1 - 0.75 * max(own.give or 0, own.set or 0) * (if b.state == "lie" then 1 else 0) -- на роге висит человек: не мотает
	o.neck, o.nose = (o.neck or 0) + 0.8 * x * free, (o.nose or 0) + 1.1 * x * free
	local sway = clamp(b.spin[1] - b.spin[4], -3, 3) -- повернул: рога отстают
	o.tilt = (o.tilt or 0) + 0.05 * sway

	local t: number = own.steps or 0
	if b.state ~= "trick" then
		own.steps, t = 0, 0
	end
	if t <= 0 then
		return
	end
	local hinge = CF(b.homes.Chest)
	local at = CF((o.x or 0) * s, (o.y or 0) * s + b.bob, (o.z or 0) * s) * hinge * A((o.pitch or 0) + (o.arch or 0) / 2, (o.yaw or 0) - (o.bend or 0) * 0.4, o.roll or 0) * hinge:Inverse()
	local rear = hill(t, REAR + 0.02, REAR + 0.26, SET - 0.2, SET)
	for _, l in b.legs do
		local left = l.side < 0
		local lift = lifted(t, if l.front == left then 0 else 1)
		local p = V3(l.a.X / s, 0, l.a.Z / s + (if l.front then 0 else 0.1)) + V3(0, (if l.front then 1.7 else 1.05) * lift, (if l.front then -0.55 else 0) * lift)
		local curl = (if l.front then 1.25 else 0.5) * lift
		if l.front and rear > 0 then -- привстал: подобраны под грудь, перебирает ими
			local paw = 0.25 * sin(t * 13 + (if left then 0 else pi))
			p = p:Lerp(V3(l.a.X / s, 4.1 + paw, l.a.Z / s - 1.5 + (if left then 0.4 else 0)), rear)
			curl += 1.35 * rear
		end
		local q = at:Inverse() * (p * s + V3(0, l.a.Y, 0)) - l.a
		o["f" .. l.key] = 1
		o[l.key] = V3(q.X * l.side, q.Y, q.Z) / s
		o["c" .. l.key] = curl + (o.pitch or 0) + (o.arch or 0) / 2
	end
end

-- Весна: поляна, по такту танца цветы и папоротник { вещь, где X и Z в studs, рост }. Размеры вещей из tools/sculpt/kit_bloom.py.
local SIZE = { star = V3(1.85, 2.57, 1.47), low = V3(1.12, 1.43, 1.25), fern = V3(2.69, 0.88, 3.42) }
local GREEN: { { any } } = {
	{ "star", -2.1, -2.3, 0.85 }, { "fern", 3.3, 1.9, 1 }, { "low", 2.3, -2.5, 1.15 }, { "fern", -3.4, 0.9, 0.9 }, { "star", -2.9, 2.9, 1.05 }, { "low", 3.7, 0.3, 1 },
	{ "star", 2.8, 3.5, 0.9 }, { "low", -3.9, -0.1, 1.1 }, { "fern", -0.9, -4.1, 0.95 }, { "star", 3.4, -2.9, 1 }, { "low", -1.9, 4.2, 1 }, { "fern", 1.9, 5.7, 0.8 },
}
local BUD = Color3.fromHex("C4FF57")
local PETAL: Make.Burst = { color = Color3.fromHex("B8A0FF"), color2 = Color3.fromHex("7A5AF0"), size = 0.5, life = 0.9, speed = 9, spread = 60, gravity = 14 }
local LEAF: Make.Burst = { color = Color3.fromHex("BCE64A"), color2 = Color3.fromHex("46A84A"), size = 0.85, life = 0.9, speed = 8, spread = 70, gravity = 12, tex = Art.leaf }
local FALL: Make.Burst = { color = Color3.fromHex("BCE64A"), color2 = Color3.fromHex("46A84A"), size = 0.85, life = 0.9, speed = 13, spread = 35, gravity = 22, tex = Art.leaf }
local SPARK: Make.Burst = { color = Color3.fromHex("F4FFC9"), color2 = BUD, size = 0.45, life = 0.5, speed = 7, spread = 80, gravity = 0 }
local TINE = { V3(-4.6, 14.6, -2.2), V3(4.9, 14.2, -2.2), V3(-3, 13.3, -2.9), V3(3.1, 13.4, -2.9), V3(-5.6, 15.4, -2), V3(5.7, 15.2, -2), V3(-2, 12, -3.4) } -- откуда с рогов взлетают огоньки
local PALM = V3(0.95, 2.55, -1.3) -- раскрытая ладонь седока от седла, studs
local function spring(one: any, t: number, tools: any)
	local base: CFrame, s = one.at, one.body.s
	local wide = keys({ { BLOOM, 0 }, { BLOOM + 0.25, 0.62 }, { BLOOM + 0.75, 1 }, { FADE, 1 }, { FADE + 0.5, 0 } }, t) * 6
	if wide > 0.05 then
		tools.thing(one, "glade", "bloom_glade", V3(2.2 * wide, 0.3, 2.18 * wide), base * CF(0, 0.1 * ease(wide), 0.3) * A(0, 0.5, 0))
	else
		tools.bare(one, "glade")
	end
	for n, g in GREEN do
		local key = "bloom" .. n
		local born, gone = DANCE + STEP * (0.95 + (n - 1) // 2), FADE + 0.03 * (n * 5 % 12)
		local k = keys({ { born, 0 }, { born + 0.14, 1.22 }, { born + 0.24, 0.92 }, { born + 0.36, 1 }, { gone, 1 }, { gone + 0.2, 0 } }, t) * g[4] * 1.3
		if k > 0.03 then
			local size: Vector3 = (SIZE :: any)[g[1]] * k
			local bendy = 0.16 * math.exp(-4 * max(0, t - born)) * sin((t - born) * 22) + 0.05 * sin(t * 2.4 + n)
			tools.thing(one, key, "bloom_" .. g[1], size, base * CF(g[2], 0.05, g[3]) * A(bendy, n * 2.1, bendy * 0.7) * CF(0, size.Y / 2 - 0.1 * k, 0))
		else
			tools.bare(one, key)
		end
	end
	-- Светлые листки: кружат вверх вокруг рогов; первый летит седоку на ладонь.
	local head, seat = Kit.bone(one.body, "Head"), Kit.seat(one.body)
	for n, tine in TINE do
		local key = "bud" .. n
		local u = (t - REAR - 0.12 - 0.05 * n) / 1.15
		local mine = n == 1
		if u <= 0 or not mine and u >= 1 or mine and t > BLOW + 0.34 then
			tools.bare(one, key)
			continue
		end
		local from = head * CF(tine * s - one.body.homes.Head).Position
		local at: Vector3, size: number
		if mine then
			local hand = seat * CF(PALM).Position + V3(0, 0.36, 0)
			local w = ease((t - REAR - 0.17) / (BLOW - REAR - 0.32))
			at, size = from:Lerp(hand, w) + V3(-1.2 * sin(w * pi), 1.7 * sin(w * pi), 0), 0.75 * ease(u * 8)
			local off = (t - BLOW) / 0.34
			if off > 0 then -- сдул
				at, size = at + V3(0.5 * off, 1.2 * off, -4.2 * off), 0.75 * (1 - off * 0.8)
			end
		else
			local a = n * 2.3 + 5 * u
			at, size = from + V3(1.1 * sin(a) * u, 4.2 * u - 0.8 * u * u, 1.1 * cos(a) * u), 0.8 * hill(u, 0, 0.15, 0.55, 1)
		end
		tools.lump(one, key, V3(0.6 * size, 1.3 * size, 0.28 * size), base * CF(at) * A(t * 3, t * 2 + n, 0), BUD)
	end
end
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	spring(one, t, tools)
	local dip = hill(t, DIP, BLOOM, BLOOM + 0.16, DANCE - 0.05)
	local dance = hill(t, DANCE, DANCE + 0.25, REAR - 0.2, REAR + 0.02)
	local rear, hit = hill(t, REAR + 0.03, REAR + 0.3, SET - 0.2, SET + 0.04), hill(t, SET, SET + 0.12, SET + 0.15, SET + 0.5)
	local hold, blow = hill(t, REAR + 0.15, REAR + 0.5, BLOW + 0.08, BLOW + 0.3), hill(t, BLOW - 0.18, BLOW - 0.02, BLOW + 0.06, BLOW + 0.2)
	local duck = hill(t, TOSS - 0.12, TOSS + 0.04, TOSS + 0.36, TOSS + 0.66)
	local q = (t - DANCE) / STEP
	local sway = sin((q - 0.5) * pi)
	-- Поклон: откинулся и развёл руки. Танец: бёдра за спиной зверя, руки ведут мелодию. Свечка: прижался. Огонёк: смотрит на ладонь и дует.
	s.back += V3(-0.3 * dip - 0.05 * dance + 0.34 * rear + 0.3 * hit + 0.14 * blow - 0.1 * hill(t, BLOW - 0.42, BLOW - 0.24, BLOW - 0.2, BLOW - 0.06), -0.14 * dance * sway, 0.16 * dance * sway)
	s.back += V3(0.5 * duck, -0.1 * jerk(t, 0.12), 0.12 * jerk(t, 0.12)) -- пригнулся: рога проходят над ним
	s.lean += V3(-0.1 * dip + 0.1 * duck, 0, -0.06 * dance * sway)
	s.look += V3(0.28 * dance * sway + 0.42 * hold, 0.16 * dip - 0.3 * hold + 0.1 * dance, 0.14 * dance * sway)
	s.look -= V3(0, 0.3 * duck, 0)
	local free = max(dip, dance)
	hands.lh, hands.rh = { free = free }, { free = free }
	s.lh = s.lh:Lerp(V3(1.15, -0.5, -0.9), dip):Lerp(V3(1.35, 0.5 - 0.55 * sway, -0.75), dance)
	s.rh = s.rh:Lerp(V3(1.15, -0.5, -0.9), dip):Lerp(V3(1.35, 0.5 + 0.55 * sway, -0.75), dance)
	if hold > 0 then
		hands.rh = { p = Kit.seat(b) * PALM, on = hold }
	end
	Saddle.rest(one, s)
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
	on(BLOOM, function()
		for a = 0, 7 do
			Fx.burst(base * CF(sin(a * TAU / 8) * 1.7, 0.2, -2 + cos(a * TAU / 8) * 1.7), 3, LEAF)
		end
		tools.hear(base.Position, "snow_out", 1.3, 0.6)
	end)
	for beatN = 1, 6 do
		on(DANCE + STEP * (beatN - 0.05), function()
			Kit.hit(b, 1.2 * b.s)
			for k = 2 * beatN - 1, 2 * beatN do
				Fx.burst(base * CF(GREEN[k][2], 0.4, GREEN[k][3]), 4, if GREEN[k][1] == "star" then PETAL else LEAF)
			end
			tools.hear(base.Position, "step", 1.15 + 0.07 * (beatN % 3), 0.75)
		end)
	end
	on(REAR + 0.2, function()
		Sound.voice(one.look.voice or b.rig.id, "soft", base.Position, 1)
	end)
	on(SET, function()
		Kit.hit(b, 4 * b.s)
		Fx.burst(base * CF(0, 0.3, -2), 12, LEAF)
		tools.hear(base.Position, "land", 1.2, 0.7)
	end)
	on(BLOW + 0.17, function()
		Fx.burst(base * CF(Kit.seat(b) * PALM) * CF(0.5, 1.4, -4), 10, SPARK)
	end)
	for side, second in { 0.02, 0.2 } do -- листья срываются с рогов от рывка, в ту сторону, куда мотнул
		on(TOSS + second, function()
			local head: CFrame = base * Kit.bone(b, "Head")
			for _, tine in TINE do
				Fx.burst(CF((head * CF(tine * b.s - b.homes.Head)).Position) * base.Rotation * A(0, 0, if side == 1 then 1.05 else -1.05), 4, FALL)
			end
			tools.hear(base.Position, "snow_shake", 1.35 - 0.1 * side, 0.5)
		end)
	end
	on(FADE + 0.05, function()
		for k, g in GREEN do
			Fx.burst(base * CF(g[2], 0.8, g[3]), 3, if k % 2 == 0 then LEAF else PETAL)
		end
		tools.hear(base.Position, "snow_shake", 1.2, 0.4)
	end)
end

-- Посадка. Поклонились друг другу; олень подал согнутую ногу; левая на неё, рука в гриву, поднялся, правая через круп, сел; олень поставил ногу и распрямился.
local STAND = -0.45 -- где стоит игрок вдоль зверя, studs
local SAT = 1.3
local function bedside(one: any): number
	return one.look.wide + 1.15 + 1.2 * max(0, one.doll.k - 1) -- высокий кланяется дальше
end
function Beast.berth(one: any): CFrame
	return A(0, -one.side * pi / 2, 0) * CF(-one.side * bedside(one), 0, -STAND)
end
local function manners(one: any)
	local own = one.body.own
	own.near, own.bowed, own.knee, own.give, own.set = one.side, 0, 0, 0, 0
	return own
end
Beast.board = { long = 1.8, root = 0.72, free = 1.42, sat = SAT, weight = 7, pose = function(one: any, t: number): (string?, number)
	local own = manners(one)
	own.glance = one.side * (-0.8 * hill(t, 0, 0.2, 0.3, 0.56) + 0.5 * hill(t, 0.4, 0.66, 1.1, 1.5)) -- седок поднимается: рог уходит с дороги
	own.bowed = hill(t, 0, 0.2, 0.28, 0.6)
	own.knee = hill(t, 0.1, 0.38, 1, 1.28)
	return if t < SAT + 0.02 then "lie" else nil, if t < SAT then 0.24 else 0.4
end }
-- Ступенька: верх согнутой ноги, в осях зверя; X всегда в сторону игрока, то есть в минус.
local function rung(one: any): Vector3
	local b = one.body
	local p = Kit.bone(b, if one.side < 0 then "LegFL3" else "LegFR3").Position
	return V3(-abs(p.X) - 0.12, p.Y + 0.42, p.Z)
end
type Trip = { [string]: { any } }
function Beast.climb(one: any, t: number): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X, Z = -bedside(one), STAND
	local r = rung(one)
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local S: Trip = {
		hip = { { 0, v(X, 0, Z) }, { 0.14, v(X - 0.06, -0.06, Z) }, { 0.3, v(X + 0.06, -0.04, Z) }, { 0.46, v(X + 0.45, -0.1, Z) }, { 0.6, v(r.X - 0.62, r.Y * 0.42, Z + 0.1) }, { 0.78, v(r.X - 0.28, r.Y - 0.05, Z + 0.35) }, { 0.94, v(-0.62, y + 0.35, z - 0.75) }, { 1.1, v(-0.1, y + 0.55, z - 0.2) }, { SAT, v(0, y, z), hold = true }, { 1.5, ride.hip } },
		lean = { { 0, V3(0.05, -1.57, 0) }, { 0.14, V3(0.22, -1.5, 0) }, { 0.32, V3(0.08, -1.45, 0) }, { 0.48, V3(0.18, -1.35, 0) }, { 0.64, V3(0.3, -1.2, 0) }, { 0.8, V3(0.38, -0.95, 0.06) }, { 0.96, V3(0.5, -0.5, 0.12) }, { 1.12, V3(0.32, -0.12, 0.05) }, { SAT, V3(0, 0, 0) }, { 1.5, ride.lean } },
		back = { { 0, V3(0.15, 0, 0) }, { 0.14, V3(0.42, 0, 0), hold = true }, { 0.34, V3(0.05, 0, 0) }, { 0.6, V3(0.2, 0.1, 0) }, { 0.94, V3(0.15, 0.1, 0) }, { 1.16, V3(0.02, 0, 0) }, { 1.38, V3(0.4, 0, 0), hold = true }, { 1.58, V3(-0.1, 0, 0) }, { 1.8, ride.back } },
		look = { { 0, V3(-1.3, 0, 0) }, { 0.14, V3(-1.2, -0.35, 0) }, { 0.32, V3(-1, 0.1, 0) }, { 0.5, V3(-1, -0.35, 0) }, { 0.85, V3(-0.5, -0.25, 0) }, { SAT, V3(0, -0.3, 0) }, { 1.55, V3(0, 0.12, 0) }, { 1.8, ride.look } },
		lf = { { 0, v(-X + 0.05, 0, Z - 0.45), hold = true }, { 0.24, v(-X + 0.05, 0, Z - 0.45) }, { 0.36, v(-X - 0.15, r.Y * 0.75 + 0.2, Z - 0.55) }, { 0.47, v(-r.X + 0.1, r.Y + 0.02, r.Z), hold = true }, { 0.84, v(-r.X + 0.1, r.Y + 0.02, r.Z), hold = true }, { 1, v(1.35, h - 1.5 * k, (r.Z + z) / 2) }, { 1.16, v(ride.lf.X * k + 0.25, h - 1.75 * k, z - 0.1) }, { 1.32, v(ride.lf.X * k + 0.28, h - 1.8 * k, z - 0.3) }, { 1.52, ride.lf } },
		rf = { { 0, v(X - 0.05, 0, Z + 0.45), hold = true }, { 0.52, v(X - 0.05, 0, Z + 0.45), hold = true }, { 0.64, v(X - 0.1, 0.45, Z + 0.8) }, { 0.8, v(X + 0.1, h * 0.5, z + 1.1) }, { 0.94, v(-1.3, h + 0.45, z + 2.1) }, { 1.06, v(0.4, h + 0.95, z + 2.15) }, { 1.17, v(1.85, h + 0.25, z + 1.3) }, { 1.28, v(ride.rf.X * k + 0.35, h - 1.35 * k, z) }, { 1.38, v(ride.rf.X * k + 0.25, h - 1.8 * k, z - 0.3) }, { 1.54, ride.rf } },
		lt = { { 0, V3(-1.57, 0, 0) }, { 0.24, V3(-1.5, 0.1, 0) }, { 0.38, V3(-1.35, 0.7, 0) }, { 0.8, V3(-1, 0.25, 0) }, { 1.05, V3(-0.3, 0.5, 0) }, { 1.4, ride.lt } },
		rt = { { 0, V3(1.57, 0, 0) }, { 0.52, V3(1.4, 0.1, 0) }, { 0.8, V3(1, 0.5, 0) }, { 1.02, V3(0.5, 0.9, 0) }, { 1.38, ride.rt } },
		lh = { { 0, V3(0.4, -1.5, -0.2) }, { 0.3, V3(0.4, -1, -0.9) }, { 1.3, ride.lh } },
		rh = { { 0, V3(-0.25, -0.35, -0.85) }, { 0.2, V3(-0.25, -0.35, -0.85) }, { 0.4, V3(0.3, -0.2, -1.2) }, { 1.3, ride.rh } }, -- ладонь к груди
	}
	local s = Stance.play(S :: any, t, ride)
	if t > 1.1 then
		local low = Kit.touch(b, s.hip * k + V3(0, one.doll.d.stand, 0), A(0, s.lean.Y, 0) * A(-s.lean.X, 0, -s.lean.Z), one.low, one.deep) * ease((t - 1.12) / 0.1)
		s.hip += V3(0, if t > SAT + 0.02 then low else max(0, low), 0) / k
	end
	if t > 0.47 and not one.hits.rung then -- вес пришёл на ногу
		one.hits.rung = true
		Kit.hit(b, 2.5 * b.s)
	end
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.6, 0.7, 0.1), w = ease((t - 0.3) / 0.2) }
	local palm, grab = hill(t, 0.4, 0.6, 1.02, 1.14), ease((t - 1.16) / 0.16)
	o.rh = if grab > 0 then { at = Kit.grip(b, 1), n = V3(0.6, 0.7, 0.1), w = grab } else { at = q * V3(0.05, 0.12, -0.55), n = V3(0, 1, 0), w = palm }
	return s, o
end

-- Сход на роге. Олень повернул голову к седлу, седок перекинул ногу через холку, взялся за ветку обеими руками, повис; олень опускает голову и ставит его на снег; поклон.
local BRANCH = V3(-3.6, 12.2, -1.1) -- за что берётся: левый рог, мерки модели
Beast.leave = { long = 1.2, off = 0.38, feet = 0.82, aside = 2.6, pose = function(one: any, t: number): (string?, number)
	local own = manners(one)
	own.give = ease(t / 0.3)
	own.set = keys({ { 0.34, 0 }, { 0.78, 1 } }, t)
	own.glance = 0
	return "lie", 0.22
end }
local DROP = 1.3 -- где встаёт вдоль зверя, studs на обычный рост: позади ветки, голова её не задевает
function Beast.spot(one: any): CFrame -- слезает лицом от оленя
	return CF(one.side * (one.look.wide + 1.25), 0, DROP + 3 * max(0, one.doll.k - 1)) * A(0, -one.side * pi / 2, 0)
end
local function branch(one: any): Vector3 -- ветка в осях зверя, X в сторону игрока: в минус
	local b = one.body
	local left = one.side < 0
	local p = Kit.bone(b, if left then "HornL" else "HornR") * ((if left then BRANCH else BRANCH * V3(-1, 1, 1)) * b.s - b.homes[if left then "HornL" else "HornR"])
	return V3(if left then p.X else -p.X, p.Y, p.Z)
end
function Beast.slide(one: any, t: number): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X, Z = -(one.look.wide + 1.25), DROP + 3 * max(0, k - 1)
	local g = branch(one)
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local S: Trip = {
		hip = { { 0, ride.hip }, { 0.14, v(0, y + 0.1, z) }, { 0.3, v(-0.35, y + 0.12, z - 0.1) }, { 0.44, v(-0.95, y - 0.15, z - 0.25) }, { 0.64, v(X + 0.35, y * 0.42, (z + Z) / 2) }, { 0.82, v(X + 0.02, -0.02, Z), hold = false }, { 0.93, v(X, -0.45, Z) }, { 1.1, v(X, 0, Z) }, { 1.2, v(X, 0, Z) } },
		lean = { { 0, ride.lean }, { 0.16, V3(-0.12, 0.6, 0) }, { 0.3, V3(-0.1, 1.3, 0) }, { 0.5, V3(0.05, 1.57, 0) }, { 0.7, V3(-0.12, 1.57, 0) }, { 0.84, V3(0, 1.57, 0) }, { 0.94, V3(0.16, 1.57, 0) }, { 1.2, V3(0, 1.57, 0) } },
		back = { { 0, ride.back }, { 0.3, V3(0.1, 0, 0) }, { 0.5, V3(-0.05, 0, 0) }, { 0.84, V3(0.02, 0, 0) }, { 0.95, V3(0.24, 0, 0) }, { 1.2, V3(0, 0, 0) } },
		look = { { 0, ride.look }, { 0.16, V3(0.9, 0.15, 0) }, { 0.45, V3(1.57, 0.2, 0) }, { 0.66, V3(1.57, -0.4, 0) }, { 0.86, V3(1.57, -0.3, 0) }, { 1.05, V3(0.9, 0.15, 0) }, { 1.2, V3(0.75, 0.15, 0) } },
		rf = { { 0, ride.rf }, { 0.1, v(1.5, h - 0.9 * k, z - 1) }, { 0.2, v(0.75, h + 0.75, z - 1.5) }, { 0.3, v(-0.7, h + 0.45, z - 1.35) }, { 0.42, v(-1.9, h - 0.7, z - 0.75) }, { 0.64, v(X - 0.1, y * 0.42 + 0.15, (z + Z) / 2 - 0.3) }, { 0.82, v(X - 0.05, 0, Z - 0.35), hold = true }, { 1.2, v(X - 0.05, 0, Z - 0.35) } },
		lf = { { 0, ride.lf }, { 0.2, v(1.7, h - 1.6 * k, z - 0.1) }, { 0.42, v(2, h - 1.5 * k, z + 0.1) }, { 0.64, v(-X + 0.2, y * 0.42 + 0.3, (z + Z) / 2 + 0.3) }, { 0.84, v(-X - 0.02, 0, Z + 0.35), hold = true }, { 1.2, v(-X - 0.02, 0, Z + 0.35) } },
		lt = { { 0, ride.lt }, { 0.3, V3(1.2, 0.5, 0) }, { 0.5, V3(1.57, 0.3, 0) }, { 0.84, V3(1.57, 0.1, 0) }, { 1.2, V3(1.57, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.2, V3(-0.5, 1.2, 0) }, { 0.36, V3(-1.3, 0.8, 0) }, { 0.5, V3(-1.57, 0.4, 0) }, { 0.84, V3(-1.57, 0.1, 0) }, { 1.2, V3(-1.57, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.3, V3(0.4, 0.9, -1) }, { 0.86, V3(0.35, 1.2, -0.8) }, { 1.04, V3(0.5, -1.1, -0.7) }, { 1.2, V3(0.35, -1.5, -0.1) } },
		rh = { { 0, ride.rh }, { 0.3, V3(0.4, 0.9, -1) }, { 0.86, V3(0.35, 1.2, -0.8) }, { 1.04, V3(0.4, -0.9, -0.8) }, { 1.2, V3(0.35, -1.5, -0.1) } },
	}
	local s = Stance.play(S :: any, t, ride)
	-- Висит на ветке: таз идёт за ней, а не сам по себе.
	local hang = hill(t, 0.34, 0.5, 0.6, 0.8)
	s.hip = s.hip:Lerp(v(g.X + 0.0, max(0, g.Y - st - 2.7 * k), g.Z + 1.3 + 4.5 * max(0, k - 1)), 0.75 * hang)
	local o: any = { step = true }
	local let = 1 - ease((t - 0.84) / 0.12)
	o.lh = if t < 0.16 then { at = Kit.grip(b, -1), n = V3(-0.6, 0.7, 0.1), w = 1 - ease(t / 0.14) } else { at = g + V3(0, 0, 0.3), n = V3(0, -0.3, 1), w = ease((t - 0.18) / 0.16) * let }
	o.rh = if t < 0.2 then { at = Kit.grip(b, 1), n = V3(0.6, 0.7, 0.1), w = 1 - ease((t - 0.04) / 0.14) } else { at = g + V3(0, 0, -0.35), n = V3(0, -0.3, -1), w = ease((t - 0.22) / 0.16) * let }
	return s, o
end

return Beast :: Kit.Look
