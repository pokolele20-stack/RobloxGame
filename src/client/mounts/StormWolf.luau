--!strict
-- Грозовой волк. За загривок держатся, ложится на локти; галоп волчий: спина то дугой, то стрелой, уши назад; прыжок длинный и стелющийся; трюк вой.
-- Числа в studs и радианах модели (assets/models/storm_wolf.json), что значит каждое, сказано в Kit.
local Kit = require(script.Parent.Kit)
local V3 = Vector3.new
local sin, pi, max, abs = math.sin, math.pi, math.max, math.abs
local wave, hill, keys = Kit.wave, Kit.hill, Kit.keys
local TAU = pi * 2

local TAILS = { TailA = 0, TailBL = -0.5, TailBR = 0.5, TailCL = -1, TailCR = 1 } :: { [string]: number }
-- Пять хвостов: root и tip клонят корень и конец назад, fan сводит веер к середине, sway качает, волна бежит от середины к краям.
local function tail(o: Kit.Pose, root: number, tip: number, fan: number, sway: number, t: number)
	for name, side in TAILS do
		local lag = t - 0.7 * abs(side)
		o[name] = V3(root + 0.1 * sway * sin(lag * 1.7), sway * 0.3 * sin(lag) + side * fan, 0)
		o[name .. "2"] = V3(tip + 0.16 * sway * sin(lag * 1.7 - 1), sway * 0.42 * sin(lag - 0.9) + side * fan * 1.2, 0)
	end
end

local Wolf: any = {
	height = 8.2, run = 40, nose = 4.6, zoom = 17, bounce = 17, start = 0.72,
	seat = V3(0, 5.72, 0.62), grip = { V3(0.55, 6.62, -1.02) }, reins = true, wide = 1.25, hang = V3(1.62, -1.8, -0.1),
	push = 2.2, -- до этой высоты задние ещё толкаются от земли
	lie = 1.9, -- насколько опускается спина, когда ложится
	legs = { LegFL = { tip = 1.05, heel = 0.2 }, LegFR = { tip = 1.05, heel = 0.2 }, LegBL = { tip = 1.43, heel = -0.2 }, LegBR = { tip = 1.43, heel = -0.2 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.72 + 0.075 * v end, duty = 0.6, high = { F = 0.75, B = 0.55 }, curl = { F = 0.8, B = 0.5 }, off = { LegBL = 0, LegFL = 0.25, LegBR = 0.5, LegFR = 0.75 }, hit = 0.3 } },
		{ name = "trot", gait = { from = 10, rate = function(v) return 1.25 + 0.05 * v end, duty = 0.42, high = { F = 1.15, B = 0.85 }, curl = { F = 1.1, B = 0.7 }, off = { LegFL = 0, LegBR = 0.03, LegFR = 0.5, LegBL = 0.53 }, hit = 0.5 } },
		{ name = "gallop", gait = { from = 21, rate = function(v) return 1.75 + 0.021 * v end, duty = 0.27, high = { F = 1.3, B = 1.1 }, curl = { F = 1.35, B = 0.8 }, off = { LegBL = 0, LegBR = 0.1, LegFL = 0.45, LegFR = 0.56 }, hit = 0.7 } },
	},
	soft = {
		TailA = { 1.5, 0.35, 0.5 }, TailBL = { 1.4, 0.35, 0.5 }, TailBR = { 1.45, 0.35, 0.5 }, TailCL = { 1.3, 0.35, 0.5 }, TailCR = { 1.35, 0.35, 0.5 },
		TailA2 = { 1.7, 0.3, 0.6 }, TailBL2 = { 1.6, 0.3, 0.6 }, TailBR2 = { 1.65, 0.3, 0.6 }, TailCL2 = { 1.5, 0.3, 0.6 }, TailCR2 = { 1.55, 0.3, 0.6 },
		EarL = { 3.6, 0.35, 0.8 }, EarR = { 3.4, 0.35, 0.8 },
	},
	poses = {},
}
local P = Wolf.poses

local function ears(o: Kit.Pose, back: number, out: number) -- прижаты назад и врозь
	o.EarL, o.EarR = V3(back, 0, out), V3(back, 0, -out)
end

-- Стоит: дышит, переносит вес, оглядывается, хвосты живут.
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local breath = sin(t * 2.1)
	local lean = sin(t * 0.83)
	o.x, o.y, o.roll = 0.09 * lean, -0.14 + 0.035 * breath, -0.018 * lean
	o.arch, o.pitch = 0.02 + 0.015 * breath, 0.012 * sin(t * 0.61)
	o.neck = -0.1 + 0.03 * breath + 0.05 * sin(t * 0.47)
	local glance = sin(t * 0.55) + 0.6 * sin(t * 1.27 + 1)
	o.look, o.tilt = 0.32 * glance, 0.09 * sin(t * 0.9 + 2)
	o.nose = -0.05 + 0.05 * sin(t * 0.7)
	o.jaw = 0.12 + 0.06 * sin(t * 5.2) * max(0, sin(t * 0.4))
	ears(o, 0.12 * max(0, sin(t * 1.9)) ^ 8, 0)
	tail(o, 0.36, 0.72, 0.05, 0.5, t * 1.5)
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.3 + 0.07 * wave(p, 0.12, 2)
	o.pitch, o.roll = 0.025 * wave(p, 0.2, 2), 0.05 * wave(p, 0.05)
	o.x, o.bend = -0.08 * wave(p, 0.05), 0.09 * wave(p, 0.3)
	o.arch = 0.03 * wave(p, 0.4, 2)
	o.neck, o.nose = -0.24 + 0.08 * wave(p, 0.32, 2), -0.05
	o.look, o.jaw = -0.05 * wave(p, 0.3), 0.14
	ears(o, 0.05, 0)
	tail(o, 0.16, 0.85, 0.05, 0.45, TAU * p)
	local _ = i
end
function P.trot(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.42 + 0.17 * wave(p, 0.44, 2)
	o.pitch, o.roll = 0.02 * wave(p, 0.3, 2), 0.035 * wave(p, 0.2)
	o.bend, o.arch = 0.07 * wave(p, 0.25), 0.04 + 0.03 * wave(p, 0.4, 2)
	o.neck, o.nose = -0.26 + 0.05 * wave(p, 0.55, 2), -0.04
	o.jaw = 0.2
	ears(o, 0.25, 0)
	tail(o, 0.28, 1.05, 0, 0.35, TAU * p)
	local _ = i
end
-- Галоп: собрался комом над землёй, задние вынесены вперёд; толчок, вытянулся стрелой, передние тянут.
function P.gallop(o: Kit.Pose, p: number, i: Kit.Info)
	local on = 0.8 + 0.2 * math.clamp((i.speed - 20) / 20, 0, 1)
	o.y = -0.5 + on * (0.14 * wave(p, 0.93) + 0.3 * wave(p, 0.92, 2))
	o.z = -0.12 * wave(p, 0.35)
	o.pitch = on * 0.12 * wave(p, 0.3)
	o.arch = 0.03 + on * 0.42 * wave(p, 0.94)
	o.roll = 0.03 * wave(p, 0.05)
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, -0.95), V3(0, 0, -0.95), V3(0, 0, -0.35), V3(0, 0, -0.35)
	o.neck = -0.4 + 0.13 * wave(p, 0.86)
	o.nose, o.jaw = -0.06, 0.26 + 0.08 * wave(p, 0.1)
	ears(o, 0.75, 0.12)
	tail(o, 0.42 + 0.16 * wave(p, 0.6), 1.12 - 0.2 * wave(p, 0.72), -0.04, 0.12, TAU * p)
end

-- Прыжок: own.leap идёт от толчка (0) до земли (1). Стелется: передние вперёд, задние назад, спина прямая; к земле собирается.
local FRONT = { { 0, V3(0, 1.0, -0.2) }, { 0.22, V3(0, 1.7, -1.2) }, { 0.5, V3(0, 1.25, -2.3) }, { 0.8, V3(0, 0.35, -1.9) }, { 1, V3(0, 0, -1.2) } }
local BACK = { { 0, V3(0, 0.1, 1.2) }, { 0.3, V3(0, 1.0, 2.3) }, { 0.55, V3(0, 1.5, 1.7) }, { 0.85, V3(0, 1.2, -0.3) }, { 1, V3(0, 0.6, -1.3) } }
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	o.FL, o.FR = keys(FRONT, u), keys(FRONT, u - 0.05)
	o.BL, o.BR = keys(BACK, u), keys(BACK, u - 0.06)
	o.cFL = keys({ { 0, 1.3 }, { 0.3, 0.9 }, { 0.6, 0.35 }, { 1, -0.1 } }, u)
	o.cFR = o.cFL
	o.cBL = keys({ { 0, 0.7 }, { 0.4, 1.2 }, { 0.75, 0.6 }, { 1, 0.1 } }, u)
	o.cBR = o.cBL
	o.pitch = keys({ { 0, 0.26 }, { 0.3, 0.2 }, { 0.6, -0.04 }, { 0.9, -0.2 }, { 1, -0.2 } }, u)
	o.arch = keys({ { 0, -0.12 }, { 0.4, -0.2 }, { 0.75, 0.12 }, { 1, 0.26 } }, u)
	o.y = keys({ { 0, -0.9 }, { 0.16, -0.7 }, { 0.4, 0.1 }, { 1, -0.1 } }, u)
	o.neck, o.nose, o.jaw = keys({ { 0, -0.1 }, { 0.5, -0.45 }, { 1, -0.2 } }, u), keys({ { 0, 0.1 }, { 0.6, -0.2 }, { 1, -0.1 } }, u), 0.3
	ears(o, 0.85, 0.15)
	tail(o, keys({ { 0, 0.5 }, { 0.5, 0.45 }, { 1, 0.35 } }, u), keys({ { 0, 1.2 }, { 1, 1 } }, u), 0, 0.1, i.t * 6)
end
-- Сел с прыжка на месте: просел и встал.
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	P.idle(o, p, i)
	o.y -= 0.5
	o.FL, o.FR = V3(0.1, 0, -0.35), V3(0.1, 0, -0.2)
	o.neck -= 0.12
	tail(o, 0.3, 0.9, 0.05, 0.3, i.t * 3)
end

-- Лёг на локти, спина ниже: можно садиться. Зад опускается следом за грудью.
function P.lie(o: Kit.Pose, _: number, i: Kit.Info)
	local breath = sin(i.t * 2.1)
	o.y, o.pitch, o.arch = -1.95 + 0.03 * breath, -0.05, 0.02
	o.FL, o.FR = V3(0.25, 0, -1.7), V3(0.25, 0, -1.45)
	o.BL, o.BR = V3(0.35, 0, -0.35), V3(0.35, 0, -0.2)
	o.neck, o.nose = 0.02 + 0.03 * breath, -0.05
	o.look = i.own.glance or 0 -- косится на того, кто садится
	o.jaw = 0.1
	ears(o, 0.2, 0.1)
	tail(o, 0.62, 0.85, 0.08, 0.4, i.t * 1.6)
end

-- Трюк: опустил морду, набрал воздуха и завыл в небо, грудь вверх. own.trick от 0 до 1.
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local u = i.own.trick or 0
	P.idle(o, p, i)
	local draw, cry = hill(u, 0, 0.17, 0.2, 0.33), hill(u, 0.2, 0.38, 0.82, 1)
	local shake = sin(i.t * 27) * cry
	o.y += -0.35 * draw - 0.12 * cry
	o.pitch += -0.09 * draw + 0.22 * cry
	o.arch += 0.12 * draw - 0.16 * cry
	o.BL, o.BR = V3(0.12, 0, -0.5) * cry, V3(0.12, 0, -0.25) * cry
	o.neck += -0.55 * draw + 0.12 * cry
	o.nose += -0.35 * draw + 1.2 * cry + 0.012 * shake
	o.look = o.look * (1 - max(draw, cry)) + 0.14 * sin(u * 9) * cry
	o.tilt *= 1 - cry
	o.jaw = 0.1 + 0.42 * hill(u, 0.24, 0.36, 0.78, 0.92) + 0.02 * shake
	ears(o, 0.9 * cry, 0.1 * cry)
	tail(o, 0.36 - 0.12 * cry, 0.72 - 0.35 * cry, 0.05 + 0.12 * cry, 0.5 - 0.3 * cry, i.t * 1.5)
end
Wolf.trick = { long = 3, sound = 0.24, event = "big" }

return Wolf :: Kit.Look
