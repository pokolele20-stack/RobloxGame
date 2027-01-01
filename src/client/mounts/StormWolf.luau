--!strict
-- Грозовой волк. За загривок держатся, ложится на локти; галоп волчий: спина то дугой, то стрелой, уши назад; прыжок длинный и стелющийся; трюк вой.
-- Числа в studs и радианах модели (assets/models/storm_wolf.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Sound = require(script.Parent.Parent.Sound)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF = Vector3.new, CFrame.new
local sin, pi, max, min, abs = math.sin, math.pi, math.max, math.min, math.abs
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local TAILS = { TailA = 0, TailBL = -0.5, TailBR = 0.5, TailCL = -1, TailCR = 1 } :: { [string]: number }
-- Пять хвостов: root и tip клонят корень и конец назад, fan сводит веер к середине, sway качает, волна бежит от середины к краям. open: насколько раскрылся каждый (вой).
local function tail(o: Kit.Pose, root: number, tip: number, fan: number, sway: number, t: number, open: { [string]: number }?)
	for name, side in TAILS do
		local lag = t - 0.7 * abs(side)
		local w = if open then open[name] else 0
		o[name] = V3(root + 0.1 * sway * sin(lag * 1.7) - 0.3 * w, sway * 0.3 * sin(lag) + side * fan - 0.55 * side * w, 0)
		o[name .. "2"] = V3(tip + 0.16 * sway * sin(lag * 1.7 - 1) - 0.8 * w, sway * 0.42 * sin(lag - 0.9) + side * fan * 1.2 - 0.3 * side * w, 0)
	end
end

local Wolf: any = {
	firm = true, height = 13, touch = 0.54, run = 40, fidget = true, close = 0.82, bye = true, nose = 4.6, zoom = 21, bounce = 17, loft = 0.18, start = 0.72,
	seat = V3(0, 5.74, 1.05), grip = { V3(0.55, 6.62, -1.02), V3(0.42, 6.53, -0.62) }, reins = true, wide = 2.8, hang = V3(2.4, -1.35, -0.1),
	pad = { { 0, 6.81, -0.88, 1 }, { -0.3, 6.53, -0.58, 1 }, { 0, 6.65, -0.58, 1 }, { 0.3, 6.53, -0.58, 1 }, { -0.3, 6.39, -0.28, 1 }, { 0, 6.47, -0.28, 1 }, { 0.3, 6.39, -0.28, 1 }, { -0.3, 6.22, 0.02, 1 }, { 0, 6.22, 0.02, 1 }, { 0.3, 6.22, 0.02, 1 }, { -0.3, 6.01, 0.32, 1 }, { 0, 5.97, 0.32, 1 }, { 0.3, 6.01, 0.32, 1 }, { -0.3, 5.76, 0.62, 0.7 }, { 0, 5.71, 0.62, 0.7 }, { 0.3, 5.76, 0.62, 0.7 }, { -0.3, 5.72, 0.92, 0.29 }, { 0, 5.8, 0.92, 0.33 }, { 0.3, 5.72, 0.92, 0.27 }, { -0.3, 5.68, 1.22, 0.15 }, { 0, 5.75, 1.22, 0.18 }, { 0.3, 5.68, 1.22, 0.14 }, { 0, 5.71, 1.52, 0.06 }, { 0, 5.72, 1.82, 0.03 } },
	thigh = { { "LegB", 0.73, 5.41, 1.89, 0.36 }, { "LegB", 1.02, 5.33, 2.09, 0.66 }, { "LegB", 0.82, 5.17, 1.6, 0.43 }, { "LegB", 1.22, 2.84, 1.22, 0.65, true }, { "LegB", 1.26, 2.64, 1.34, 0.63, true } },
	push = 2.2, -- до этой высоты задние ещё толкаются от земли
	legs = { LegFL = { tip = 1.05, heel = 0.2 }, LegFR = { tip = 1.05, heel = 0.2 }, LegBL = { tip = 1.43, heel = -0.2 }, LegBR = { tip = 1.43, heel = -0.2 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.72 + 0.075 * v end, duty = 0.6, high = { F = 0.75, B = 0.55 }, curl = { F = 0.8, B = 0.5 }, off = { LegBL = 0, LegFL = 0.25, LegBR = 0.5, LegFR = 0.75 }, hit = 0.3 } },
		{ name = "trot", gait = { from = 10, rate = function(v) return 1.25 + 0.05 * v end, duty = 0.42, high = { F = 1.15, B = 0.85 }, curl = { F = 1.1, B = 0.7 }, off = { LegFL = 0, LegBR = 0.03, LegFR = 0.5, LegBL = 0.53 }, hit = 0.5 } },
		{ name = "gallop", gait = { from = 21, rate = function(v) return 1.75 + 0.021 * v end, duty = 0.27, high = { F = 1.3, B = 1.1 }, curl = { F = 1.35, B = 0.8 }, off = { LegBL = 0, LegBR = 0.1, LegFL = 0.45, LegFR = 0.56 }, hit = 0.7 } },
	},
	-- Шаг по настоящему волку: задняя распрямляется далеко назад, передняя тянется, кисть подогнута, пока лапа не прошла под плечом. Числа сняты tools/preview/gait.py.
	stride = {
		walk = { B = { roll0 = 0.02, flat = 0.52, from = 0.15, sl = 0.334, ext = 0.945, swing = { { -0.1, V3(0.679, -1.09, 3.13) }, { 0, V3(1.04, -2.16, 2.73) }, { 0.243, V3(1.23, -1.51, 2.81) }, { 0.627, V3(0.707, -1.58, 1.87) }, { 0.82, V3(0.214, -1.82, 1.36) }, { 0.91, V3(-0.94, -2.48, 0.12) }, { 1, V3(0.02, -2.35, 1.14) }, { 1.1, V3(-0.94, -2.54, 0.616) } } }, F = { roll0 = 0.336, flat = 0.509, from = 0.159, sl = -0.0551, ext = 0.908, swing = { { -0.1, V3(1.37, -2.28, 1.27) }, { 0, V3(1.26, -2.7, 1.63) }, { 0.241, V3(1.54, -2.23, 1.86) }, { 0.615, V3(0.938, -2.5, 0.118) }, { 0.82, V3(0.693, -2.43, -0.422) }, { 0.91, V3(0.169, -1.81, -1.34) }, { 1, V3(0.336, -2.74, -0.852) }, { 1.1, V3(0.164, -1.72, -0.871) } } } },
		trot = { B = { roll0 = 0.02, flat = 0.423, from = 0.153, sl = 0.226, ext = 0.921, swing = { { -0.1, V3(0.516, -1.47, 3) }, { 0, V3(0.789, -1.9, 2.81) }, { 0.09, V3(0.921, -1.63, 2.88) }, { 0.548, V3(0.867, -1.28, 2.45) }, { 0.82, V3(0.387, -1.61, 2.17) }, { 0.91, V3(-0.0708, -0.769, 2.34) }, { 1, V3(0.02, -2.34, 1.39) }, { 1.1, V3(-0.0716, -0.622, 3.13) } } }, F = { roll0 = 0.119, flat = 0.315, from = 0.346, sl = 0.139, ext = 0.964, swing = { { -0.1, V3(0.18, -1.82, 2.26) }, { 0, V3(0.839, -2.58, 2) }, { 0.323, V3(1.57, -2.2, 1.88) }, { 0.48, V3(1.35, -2.32, 1.03) }, { 0.658, V3(0.501, -2.28, 0.0349) }, { 0.91, V3(-0.536, -1.74, -1.21) }, { 1, V3(0.119, -2.8, 0.0356) }, { 1.1, V3(-0.545, -1.59, -0.421) } } } },
		gallop = { B = { roll0 = 0.02, flat = 0.352, from = 0.15, sl = -0.0828, ext = 0.92, swing = { { -0.1, V3(-0.597, -0.982, 3.2) }, { 0, V3(0.669, -1.6, 2.98) }, { 0.09, V3(0.6, -1.42, 2.85) }, { 0.28, V3(0.6, -0.78, 2.5) }, { 0.489, V3(0.45, -0.85, 1.76) }, { 0.769, V3(-0.128, -2.07, 0.755) }, { 0.91, V3(-1.22, -2.01, -1.01) }, { 1, V3(0.02, -2.12, 0.0482) }, { 1.1, V3(-1.22, -1.6, 1.25) } } }, F = { roll0 = 0.332, flat = 0.365, from = 0.15, sl = -0.187, ext = 0.972, swing = { { -0.1, V3(-0.206, -1.3, 2.94) }, { 0, V3(0.912, -1.91, 2.68) }, { 0.135, V3(1.38, -1.62, 2.82) }, { 0.457, V3(1.36, -1.75, 1.9) }, { 0.769, V3(-0.041, -2.82, -0.356) }, { 0.91, V3(-0.633, -2.37, -2.99) }, { 1, V3(0.332, -3.27, -0.324) }, { 1.1, V3(-0.671, -1.99, -0.788) } } } },
	},
	soft = {
		TailA = { 1.5, 0.35, 0.5 }, TailBL = { 1.4, 0.35, 0.5 }, TailBR = { 1.45, 0.35, 0.5 }, TailCL = { 1.3, 0.35, 0.5 }, TailCR = { 1.35, 0.35, 0.5 },
		TailA2 = { 1.7, 0.3, 0.6 }, TailBL2 = { 1.6, 0.3, 0.6 }, TailBR2 = { 1.65, 0.3, 0.6 }, TailCL2 = { 1.5, 0.3, 0.6 }, TailCR2 = { 1.55, 0.3, 0.6 },
		EarL = { 3.6, 0.35, 0.8 }, EarR = { 3.4, 0.35, 0.8 },
	},
	lay = { { "TailA", "TailA2", 0.85 }, { "TailA2" }, { "TailBL", "TailBL2", 0.85 }, { "TailBL2" }, { "TailBR", "TailBR2", 0.85 }, { "TailBR2" }, { "TailCL", "TailCL2", 0.85 }, { "TailCL2" }, { "TailCR", "TailCR2", 0.85 }, { "TailCR2" } }, -- сел: хвосты лежат на снегу
	poses = {},
}
local P = Wolf.poses

local function ears(o: Kit.Pose, back: number, out: number) -- прижаты назад и врозь
	o.EarL, o.EarR = V3(back, 0, out), V3(back, 0, -out)
end

-- Стоит: дышит, переносит вес, оглядывается, хвосты живут.
local function rest(o: Kit.Pose, _: number, i: Kit.Info)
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
	tail(o, 0.6, 1, 0.1, 0.5, t * 1.5)
end
-- Стоит, но не столбом: нюхает снег, оглядывается на седока, скребёт лапой, потягивается. Круг 12,6 с.
function P.idle(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	local t = (i.t + 11.6) % 12.6
	local sniff = hill(t, 0.2, 0.9, 1.9, 2.7)
	local back = hill(t, 3.5, 4.1, 5.1, 5.8)
	local dig, on = hill(t, 6.7, 7, 8.2, 8.5), hill(t, 6.4, 6.9, 8.3, 8.8)
	local yawn = hill(t, 9.7, 10.4, 11.2, 11.9)
	o.neck += -0.8 * sniff + 0.05 * back - 0.3 * on + 0.3 * yawn
	o.nose += -0.35 * sniff + 0.05 * sniff * sin(t * 19) - 0.25 * on + 0.22 * yawn
	o.look = o.look * (1 - max(back, on, 0.6 * sniff)) + 0.28 * sniff * sin(t * 2.6) + 1.35 * back - 0.25 * on
	o.tilt += 0.2 * back - 0.12 * on
	o.bend = 0.16 * back
	o.y += -0.3 * sniff - 0.12 * on - 0.22 * yawn
	o.pitch += -0.07 * sniff - 0.12 * yawn
	o.x += 0.2 * on
	o.roll -= 0.03 * on
	o.jaw += 0.62 * yawn + 0.05 * sniff * max(0, sin(t * 19))
	ears(o, 0.45 * yawn + 0.1 * sniff, 0.15 * back)
	if dig > 0.5 then -- три гребка
		o.fFL = 1
	end
	if dig > 0 then
		local scrape = (t - 7) * TAU / 0.42
		o.FL = V3(0, 0.22 + 0.28 * max(0, sin(scrape)), -0.45 + 0.65 * math.cos(scrape)) * dig
		o.cFL = 0.3 + 0.4 * max(0, sin(scrape))
	end
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.3 + 0.07 * wave(p, 0.12, 2)
	o.pitch, o.roll = 0.025 * wave(p, 0.2, 2), 0.05 * wave(p, 0.05)
	o.x, o.bend = -0.08 * wave(p, 0.05), 0.09 * wave(p, 0.3)
	o.arch = 0.03 * wave(p, 0.4, 2)
	o.neck, o.nose = -0.24 + 0.08 * wave(p, 0.32, 2), -0.05
	o.look, o.jaw = -0.05 * wave(p, 0.3), 0.14
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 2.25), V3(0, 0, 2.25), V3(0, 0, 1.5), V3(0, 0, 1.5)
	ears(o, 0.05, 0)
	tail(o, 0.5, 1.05, 0.1, 0.45, TAU * p)
	local _ = i
end
function P.trot(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.42 + 0.17 * wave(p, 0.44, 2)
	o.pitch, o.roll = 0.02 * wave(p, 0.3, 2), 0.035 * wave(p, 0.2)
	o.bend, o.arch = 0.07 * wave(p, 0.25), 0.04 + 0.03 * wave(p, 0.4, 2)
	o.neck, o.nose = -0.26 + 0.05 * wave(p, 0.55, 2), -0.04
	o.jaw = 0.2
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 2.11), V3(0, 0, 2.11), V3(0, 0, 1.69), V3(0, 0, 1.69)
	ears(o, 0.25, 0)
	tail(o, 0.52, 1.2, 0.1, 0.35, TAU * p)
	local _ = i
end
-- Галоп: собрался комом над землёй, задние вынесены вперёд; толчок, вытянулся стрелой, передние тянут.
function P.gallop(o: Kit.Pose, p: number, i: Kit.Info)
	local on = 0.8 + 0.2 * math.clamp((i.speed - 20) / 20, 0, 1)
	o.y = -0.5 + on * (0.12 * wave(p, 0.93) + 0.225 * wave(p, 0.92, 2))
	o.z = -0.12 * wave(p, 0.35)
	o.pitch = on * 0.13 * wave(p, 0.3)
	o.arch = on * 0.46 * wave(p, 0.91)
	o.roll = 0.03 * wave(p, 0.05)
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.75), V3(0, 0, 1.75), V3(0, 0, 2.18), V3(0, 0, 2.18)
	o.neck = -0.4 + 0.13 * wave(p, 0.86)
	o.nose, o.jaw = -0.06, 0.26 + 0.08 * wave(p, 0.1)
	ears(o, 0.75, 0.12)
	tail(o, 0.56 + 0.16 * wave(p, 0.6), 1.3 - 0.2 * wave(p, 0.72), 0.08, 0.12, TAU * p)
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
	o.y = keys({ { 0, -0.3 }, { 0.16, -0.25 }, { 0.4, 0.1 }, { 1, -0.1 } }, u)
	o.neck, o.nose, o.jaw = keys({ { 0, -0.1 }, { 0.5, -0.45 }, { 1, -0.2 } }, u), keys({ { 0, 0.1 }, { 0.6, -0.2 }, { 1, -0.1 } }, u), 0.3
	ears(o, 0.85, 0.15)
	tail(o, keys({ { 0, 0.5 }, { 0.5, 0.45 }, { 1, 0.35 } }, u), keys({ { 0, 1.2 }, { 1, 1 } }, u), 0, 0.1, i.t * 6)
end
-- Сел с прыжка на месте: просел и встал.
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.y -= 0.5
	o.FL, o.FR = V3(0.1, 0, -0.35), V3(0.1, 0, -0.2)
	o.neck -= 0.12
	tail(o, 0.56, 1.1, 0.1, 0.3, i.t * 3)
end

-- Лёг на локти, спина ниже: можно садиться. Зад опускается следом за грудью.
function P.lie(o: Kit.Pose, _: number, i: Kit.Info)
	local breath = sin(i.t * 2.1)
	o.y, o.pitch, o.arch = -2.75 * (i.own.sink or 1) + 0.03 * breath, -0.05, 0.02
	o.FL, o.FR = V3(0.25, 0, -1.7), V3(0.25, 0, -1.45)
	o.BL, o.BR = V3(0.45, 0, 0.1), V3(0.45, 0, 0.25)
	o.neck, o.nose = 0.02 + 0.03 * breath, -0.05
	o.look = i.own.glance or 0 -- косится на того, кто садится
	o.jaw = 0.1
	ears(o, 0.2, 0.1)
	tail(o, 0.62, 0.85, 0.08, 0.4, i.t * 1.6)
end

-- Трюк. Садится на зад, набирает воздух, воет дважды, хвосты раскрываются по одному, потом встаёт и отряхивается. own.trick от 0 до 1.
local LONG = 5.8
-- Записан он на 6,75 с, а показывается быстрее там, где волк садится, набирает воздух и встаёт. { секунда на экране, секунда записи }
local PACE = { { 0, 0 }, { 0.8, 1.4 }, { 1.95, 2.55 }, { 2.4, 3.2 }, { 3.85, 4.65 }, { 4.35, 5.3 }, { LONG, 6.75 } }
local function script(t: number): number
	local n = 1
	while n < #PACE - 1 and t > PACE[n + 1][1] do
		n += 1
	end
	local a, b = PACE[n], PACE[n + 1]
	return a[2] + (b[2] - a[2]) * (t - a[1]) / (b[1] - a[1])
end
local CRY = { { 1.45, 2.75 }, { 3.35, 4.75 } } -- два воя, между ними опускает голову и набирает воздух; второй выше
local OPEN: { [string]: number } = { TailA = 1.6, TailBL = 1.78, TailBR = 1.92, TailCL = 2.1, TailCR = 2.24 }
local SHAKE = { 5.35, 6.35 }
local function shaking(t: number): number
	return hill(t, SHAKE[1], SHAKE[1] + 0.16, SHAKE[2] - 0.35, SHAKE[2])
end
local function voices(t: number): (number, number, number) -- первый вой, вдох перед вторым, второй
	return hill(t, CRY[1][1], CRY[1][1] + 0.34, CRY[1][2] - 0.25, CRY[1][2] + 0.1), hill(t, 2.7, 3.02, 3.14, 3.42), hill(t, CRY[2][1] - 0.06, CRY[2][1] + 0.26, CRY[2][2] - 0.3, CRY[2][2] + 0.12)
end
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = script((i.own.trick or 0) * LONG)
	rest(o, p, i)
	local sit, tuck = hill(t, 0.55, 1.3, 4.75, 5.25), hill(t, 0, 0.05, 5, 5.05) -- tuck: сначала подставляет задние под себя, потом садится; обратно шагают, когда круп уже поднялся
	i.own.soar = -1.7 * sit -- сидит низко: камера опускается вместе с ним
	local first, gulp, second = voices(t)
	local draw = hill(t, 0.7, 1.28, 1.34, 1.6) + 1.15 * gulp
	local cry = max(first, second)
	local calm = 1 - max(sit, shaking(t))
	-- Волна идёт от груди к морде: грудь, шея, нос, челюсть, каждый позже прежнего.
	local ring = t * 8.6
	local function roll(late: number): number
		return cry * sin(ring - late)
	end
	-- Морда ведёт по небу: на первом вое слева направо, на втором обратно и шире.
	local sweep = first * 0.42 * math.cos((t - CRY[1][1]) / (CRY[1][2] - CRY[1][1]) * pi) - second * 0.6 * math.cos((t - CRY[2][1]) / (CRY[2][2] - CRY[2][1]) * pi)
	-- Сел: круп на снегу, передние стоят, грудь высоко. На втором вое тянется вверх и переступает передними.
	o.x, o.roll = o.x * calm + 0.1 * sweep, o.roll * calm - 0.05 * sweep
	o.arch = o.arch * calm + 0.1 * sit + 0.1 * draw - 0.13 * first - 0.2 * second + 0.045 * roll(0)
	o.y = o.y * calm - 1.68 * sit - 0.12 * draw + 0.06 * first + 0.2 * second + 0.045 * roll(0)
	o.z = 0.2 * sit
	o.pitch = o.pitch * calm + 0.66 * sit - 0.07 * draw + 0.02 * first + 0.07 * second
	o.BL, o.BR = V3(0.5, 0, -1.5) * tuck, V3(0.5, 0, -1.35) * tuck
	local lift = hill(t, 3.3, 3.55, 3.85, 4.15) -- передняя лапа поджата на верхней ноте
	o.FL, o.FR = V3(0.05, 0, 0.3) * sit, V3(0.05, 0, 0.12) * sit + V3(0, 0.75, -0.35) * lift
	if lift > 0.02 then
		o.fFR = 1
	end
	o.cFR = 0.9 * lift
	o.swell = 0.26 * draw + 0.05 * cry + 0.05 * roll(0.4)
	o.neck = o.neck * calm - 0.3 * sit - 0.42 * draw + 0.34 * first + 0.5 * second + 0.085 * roll(0.7)
	o.nose = o.nose * calm - 0.34 * draw + 0.72 * first + 0.95 * second + 0.1 * roll(1.5)
	o.look, o.tilt = o.look * calm + sweep + 0.5 * hill(t, 0, 0.25, 0.45, 0.8), o.tilt * calm - 0.3 * sweep + 0.05 * roll(2)
	o.jaw = 0.1 + 0.1 * draw + 0.42 * first + 0.55 * second + 0.09 * roll(2.1)
	ears(o, 0.8 * first + 1 * second - 0.2 * draw + 0.08 * roll(2.4), 0.12 * cry + 0.1 * draw)
	-- Хвосты раскрываются по одному и дышат веером каждый в свой срок, на вдохе прикрываются.
	local open: { [string]: number } = {}
	for name, from in OPEN do
		open[name] = Kit.keys({ { from, 0 }, { from + 0.28, 1.2 }, { from + 0.5, 0.95 }, { 2.8, 0.95 }, { 3.15, 0.5 }, { 3.6, 1.18 }, { 4.6, 1.05 }, { 5.2, 0 } }, t) + 0.17 * max(cry, 0.4 * sit) * sin(t * 4.4 - 2.6 * from * from)
	end
	tail(o, 0.6 - 0.56 * sit, 1 - 0.2 * sit, 0.1 * calm, 0.5 + 0.35 * sit, i.t * 1.5 + 1.4 * sit * t, open)
	-- Отряхивается: рывок начинается с головы и уходит в хвосты.
	local shake = shaking(t)
	if shake > 0 then
		local s = (t - SHAKE[1]) * TAU * 3.7
		o.tilt += 0.5 * shake * sin(s)
		o.look += 0.12 * shake * sin(s + 0.6)
		o.twist = 0.26 * shake * sin(s - 0.8)
		o.roll += 0.22 * shake * sin(s - 1.3)
		o.x += 0.12 * shake * sin(s - 1.3)
		o.neck -= 0.32 * shake
		o.y -= 0.3 * shake
		ears(o, 0.35 * shake * (1 + sin(s + 1)), 0.4 * shake * sin(s + 1.2))
		for name, side in TAILS do
			o[name] += V3(0, 0.34 * shake * sin(s - 2.2 - 0.3 * abs(side)), 0)
			o[name .. "2"] += V3(0, 0.5 * shake * sin(s - 3.1 - 0.3 * abs(side)), 0)
		end
	end
end
Wolf.trick = { long = LONG, sound = 0.85 / LONG, event = "big" }

-- Огни по знакам-молниям: { кость, место в мерках модели }, от крупа к голове.
local BOLT = { { "LegBL1", V3(-1.6, 4, 2.4) }, { "LegBR1", V3(1.6, 4, 2.4) }, { "Body", V3(0, 6, 1.9) }, { "Chest", V3(-1.4, 5.6, -0.6) }, { "Chest", V3(1.4, 5.6, -0.6) }, { "Head", V3(0, 8.5, -3.2) } }
local SPARK: Make.Burst = { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("52F3FF"), size = 0.55, life = 0.35, speed = 7, spread = 180, gravity = 6 }
local DUST: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.5, life = 0.55, speed = 12, spread = 16, gravity = 60 }
local WHITE = Color3.fromHex("F2FFFF")
-- Что делает седок и что видно вокруг.
function Wolf.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = script(u * LONG), one.body
	local base: CFrame = one.at
	local rock = hill(t, 0.5, 0.95, 1.1, 1.5)
	local first, gulp, second = voices(t - 0.1)
	local draw = hill(t, 0.85, 1.3, 1.38, 1.6) + 1.2 * gulp
	local cry = max(first, second)
	local pump = sin(t * 8.6 - 1)
	-- Волк садится: седока тянет назад, он хватается. Потом кричит с ним: первый раз откинулся и вскинул руку; сгорбился, набрал воздух; второй раз привстал и тянется выше обеими.
	s.hip += V3(0, 0.3 * second, 0)
	s.back += V3(0.3 * rock + 0.42 * draw - 0.18 * first - 0.32 * second + 0.07 * cry * pump, 0.2 * first - 0.22 * second, 0.09 * cry * sin(t * 4.3))
	s.look += V3(0.35 * cry * sin(t * 2.2), -0.15 * rock - 0.35 * draw + 0.5 * first + 0.72 * second + 0.05 * cry * pump, 0.1 * cry * sin(t * 4.3 - 1))
	hands.rh, hands.lh = { free = max(cry, 0.75 * gulp) }, { free = second }
	s.rh = s.rh:Lerp(V3(0.2, -0.9, -1), min(1, 0.8 * gulp)):Lerp(V3(0.3 + 0.25 * sin(t * 5), 2 + 0.14 * pump, -0.8 + 0.25 * math.cos(t * 5)), cry)
	s.lh = s.lh:Lerp(V3(0.55 + 0.25 * sin(t * 5 + 1), 2.1 - 0.14 * pump, -0.6 + 0.25 * math.cos(t * 5 + 1)), second)
	local shake = shaking(t - 0.05)
	if shake > 0 then -- болтает, как мокрую тряпку: таз с волком, плечи и голова против него, рука отлетает, ноги болтаются
		local q = (t - SHAKE[1]) * TAU * 3.7
		s.lean += V3(0.12 * shake, 0, 0.24 * shake * sin(q - 1.7))
		s.back += V3(0.26 * shake + 0.1 * shake * sin(2 * q), 0.26 * shake * sin(q - 2), -0.44 * shake * sin(q - 2.5))
		s.look += V3(0.3 * shake * sin(q - 3), -0.2 * shake, 0.42 * shake * sin(q - 3.2))
		s.lf += V3(0.22 * shake * (1 + sin(q - 2.4)), 0.16 * shake * (1 + sin(q - 2.4)), 0.12 * shake * sin(q))
		s.rf += V3(0.22 * shake * (1 - sin(q - 2.4)), 0.16 * shake * (1 - sin(q - 2.4)), -0.12 * shake * sin(q))
		local off = hill(t, 5.55, 5.7, 6, 6.2)
		hands.rh = { free = off }
		s.rh = s.rh:Lerp(V3(1.25, 0.2 + 0.7 * sin(q - 3), 0.1), off)
	end
	if t > 6.35 then -- мотнул головой: приходит в себя
		s.look += V3(0.3 * sin((t - 6.35) * 26), 0, 0) * hill(t, 6.35, 6.45, 6.55, 6.7)
	end
	local over = 0.3 * second
	Saddle.rest(one, s, over)
	-- События. own.lit: сколько уже случилось.
	local list = b.own
	if u < 0.03 then
		list.lit = 0
	end
	local n = 0
	local function on(second: number, run: () -> ())
		n += 1
		if t >= second and list.lit == n - 1 then
			list.lit = n
			run()
		end
	end
	on(0.72, function() -- круп на снегу
		Kit.hit(b, 4 * b.s)
		tools.puff((base * CF(0, 0.3, 3.4 * b.s)).Position, 0.7)
		tools.hear(base.Position, "land", 1, 0.35)
	end)
	for k, from in { CRY[1][1] + 0.05, CRY[2][1] } do
		for i = 1, 3 * #BOLT do -- свет бежит по молниям от крупа к голове, три раза за вой
			local q = BOLT[(i - 1) % #BOLT + 1]
			on(from + 0.066 * i, function()
				Fx.burst(b.rig:node(q[1] :: string) * CF(((q[2] :: Vector3) - b.homes[q[1] :: string] / b.s) * b.s), 5, SPARK)
				if i % 4 == 2 and i > 6 then -- снег подпрыгивает кольцом, каждый раз шире
					local wide = (i - 6) / 4
					for a = 0, 11 do
						local way = a / 12 * TAU + 0.26 * wide
						Fx.burst(base * CF(sin(way) * (2.4 + 1.5 * wide), 0.1, math.cos(way) * (2.8 + 1.5 * wide)), 2, DUST)
					end
				end
			end)
		end
		if k == 1 then
			on(CRY[2][1] - 0.05, function()
				Sound.voice(b.rig.id, "big", base.Position, 1)
			end)
		end
	end
	on(SHAKE[1] + 0.12, function()
		tools.puff((base * CF(0, 4, 0)).Position, 0.6)
		tools.hear(base.Position, "snow_shake", 0.9, 0.5)
	end)
	-- Сами знаки на вое белеют волной.
	local glow = b.rig.model:FindFirstChild("Glow", true)
	if glow and #(b.rig.tint or {}) == 0 then
		local own = glow:GetAttribute("Own") or glow.Color
		glow:SetAttribute("Own", own)
		glow.Color = own:Lerp(WHITE, cry * (0.45 + 0.45 * sin(t * 13)) * (if u > 0.97 then 0 else 1))
	end
end

-- Посадка слева. Обе руки на звере, глубокий присед, толчок левой, нога и таз дугой через круп, плюхнулся; волк просел и встал.
-- pose: чем занят зверь; root..free: когда корень игрока уезжает под седло; sat: когда сел.
local WAIT = 0.24 -- спина выше головы игрока: сначала волк ложится на брюхо, потом игрок берётся за гриву
Wolf.board = { long = 1.78 + WAIT, root = 0.62 + WAIT, free = 1.32 + WAIT, sat = 1.2 + WAIT, weight = 9, pose = function(one: any, t: number): (string?, number)
	local b = one.body
	b.own.glance = one.side * -0.85 * hill(t, 0, 0.25, 0.85, 1.2)
	local lag = 0 -- передняя лапа ещё позади плеча: грудь ждёт, пока она шагнёт вперёд
	for _, l in b.legs do
		if l.front then
			lag = max(lag, math.clamp((one.at:PointToObjectSpace(l.p).Z - l.a.Z * b.s) / b.s * 0.5 + 0.6, 0, 1))
		end
	end
	b.own.sink = 1 - 0.75 * lag * (1 - ease((t - 0.3) / 0.25))
	return if t < 1.36 + WAIT then "lie" else nil, if t < 1.36 + WAIT then 0.3 else 0.42
end }
local function flank(one: any, side: number): Vector3 -- бок перед игроком: до гривы стоящего волка он не достаёт
	return V3(1.85 * side, 4.1, Kit.seat(one.body).Z - 0.35)
end
function Wolf.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s, how = Saddle.call(one, t, left, at)
	how.at = flank(one, one.side)
	return s, how
end
type Trip = { [string]: { any } }
function Wolf.climb(one: any, t: number): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local early = t
	t -= WAIT
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y -- седло
	local y = ride.hip.Y * k -- таз в седле
	local X = -(one.look.wide + 1.05)
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local S: Trip = {
		hip = { { 0, v(X, 0, z) }, { 0.2, v(X + 0.3, -0.1, z) }, { 0.44, v(X + 0.32, -0.95, z - 0.3), hold = true }, { 0.62, v(X + 0.5, y * 0.34 + 0.2, z - 0.4) }, { 0.8, v(X * 0.62, y + 0.45, z - 0.35) }, { 0.96, v(X * 0.24, y + 0.85, z - 0.42) }, { 1.1, v(0, y + 0.55, z - 0.15) }, { 1.22, v(0, y, z), hold = true }, { 1.4, ride.hip } },
		lean = { { 0, V3(0, -1.57, 0) }, { 0.24, V3(0.12, -1.45, 0) }, { 0.44, V3(0.42, -1.3, 0), hold = true }, { 0.64, V3(0.5, -1.0, 0.1) }, { 0.82, V3(0.88, -0.6, 0.2) }, { 0.98, V3(0.85, -0.2, 0.1) }, { 1.12, V3(0.35, 0, 0) }, { 1.24, V3(0.02, 0, 0) }, { 1.42, ride.lean } },
		back = { { 0, V3(0.1, 0, 0) }, { 0.44, V3(0.38, 0.1, 0), hold = true }, { 0.66, V3(0.05, 0.1, 0) }, { 0.95, V3(0.2, 0.12, 0) }, { 1.16, V3(0.05, 0, 0) }, { 1.3, V3(0.52, 0, 0), hold = true }, { 1.52, V3(-0.12, 0, 0) }, { 1.78, ride.back } },
		look = { { 0, V3(-1.57, -0.1, 0) }, { 0.44, V3(-1.1, -0.1, 0) }, { 0.8, V3(-0.4, -0.5, 0) }, { 1.24, V3(0, -0.45, 0) }, { 1.5, V3(0, 0.1, 0) }, { 1.78, ride.look } },
		lf = { { 0, v(-X + 0.05, 0, z - 0.5) }, { 0.06, v(-X + 0.02, 0.05, z - 0.5) }, { 0.15, v(-X - 0.2, 0.26, z - 0.36) }, { 0.24, v(-X - 0.34, 0, z - 0.25), hold = true }, { 0.6, v(-X - 0.34, 0, z - 0.25), hold = true }, { 0.74, v(-X - 0.36, h * 0.2, z + 0.1) }, { 0.95, v(-X - 0.42, h * 0.36, z + 0.45) }, { 1.12, v(ride.lf.X * k + 0.15, h - 1.6 * k, z + 0.2) }, { 1.26, v(ride.lf.X * k + 0.3, h - 1.75 * k, z - 0.25) }, { 1.45, ride.lf } },
		rf = { { 0, v(X - 0.05, 0, z + 0.5), hold = true }, { 0.16, v(X - 0.05, 0, z + 0.5) }, { 0.28, v(X - 0.45, 0.3, z + 0.4) }, { 0.38, v(X - 0.45, 0, z + 0.45), hold = true }, { 0.5, v(X - 0.45, 0.05, z + 0.5) }, { 0.64, v(X - 0.45, h * 0.6, z + 0.8) }, { 0.8, v(X * 0.66, h + 1, z + 1.5) }, { 0.94, v(0.3, h + 1.35, z + 1.7) }, { 1.07, v(1.65, h + 0.45, z + 1.2) }, { 1.2, v(ride.rf.X * k + 0.35, h - 1.2 * k, z + 0.1) }, { 1.3, v(ride.rf.X * k + 0.25, h - 1.75 * k, z - 0.25) }, { 1.45, ride.rf } },
		lt = { { 0, V3(-1.57, 0, 0) }, { 0.44, V3(-1.35, 0.1, 0) }, { 0.62, V3(-1.25, 0.95, 0) }, { 0.95, V3(-0.5, 0.8, 0) }, { 1.3, ride.lt } },
		rt = { { 0, V3(1.57, 0, 0) }, { 0.3, V3(1.4, 0.4, 0) }, { 0.45, V3(1.4, 0.3, 0) }, { 0.64, V3(1.2, 1, 0) }, { 0.95, V3(0.6, 0.9, 0) }, { 1.3, ride.rt } },
	}
	local s = Stance.play(S :: any, t, ride)
	local low = 0
	if t > 0.9 then -- со спины уже не проваливается
		low = Kit.touch(b, s.hip * k + V3(0, st, 0), CFrame.Angles(0, s.lean.Y, 0) * CFrame.Angles(-s.lean.X, 0, -s.lean.Z), one.low, one.deep) * ease((t - 0.95) / 0.1)
		s.hip += V3(0, if t > 1.22 then low else max(0, low), 0) / k
	end
	local o: any = { step = true }
	o.lh = { at = flank(one, -1):Lerp(Kit.grip(b, -1), ease((early - 0.16) / 0.3)), n = V3(-0.45, 0.85, 0.1), w = 0.92 + 0.08 * ease(early / 0.4) }
	-- Правая: на спину за седлом, на неё опирается, пока таз летит; потом тоже за загривок.
	local prop, grab = hill(t, 0.12, 0.34, 0.92, 1.06), ease((t - 1.06) / 0.2)
	o.rh = if grab > 0 then { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = max(grab, 0.001) } else { at = q * V3(0.1, 0.05, 0.75), n = V3(0, 1, 0), w = prop }
	return s, o
end

-- Сход на ту же сторону: наклон, нога назад через круп, соскользнул по боку, присел, выпрямился, похлопал.
Wolf.leave = { long = 1.15, off = 0.35, feet = 0.65, aside = 3.2, pose = function(one: any, t: number): (string?, number)
	one.body.own.glance = one.side * -0.6 * hill(t, 0.3, 0.7, 5, 6)
	one.body.own.fold = 1 -- хвосты сложены и опущены: с телефона они закрывали бы половину экрана
	return "lie", 0.4
end }
function Wolf.finish(o: any, b: Kit.Body, dt: number)
	local own = b.own
	if not own.fold then
		return
	end
	own.folded = (own.folded or 0) + (1 - (own.folded or 0)) * (1 - math.exp(-dt * 7))
	for name, side in TAILS do
		local wag = 0.06 * sin(b.t * 2.2 - abs(side))
		local root: Vector3, tip: Vector3 = o[name] or Vector3.zero, o[name .. "2"] or Vector3.zero
		o[name], o[name .. "2"] = root:Lerp(V3(0.95, wag - side * 0.34, 0), own.folded), tip:Lerp(V3(0.75, wag - side * 0.16, 0), own.folded)
	end
end
function Wolf.slide(one: any, t: number): (Stance.Spec, any)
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
		hip = { { 0, ride.hip }, { 0.16, v(0, y + 0.1, z - 0.12) }, { 0.36, v(-0.55, y + 0.3, z - 0.22) }, { 0.52, v(X * 0.62, y * 0.72, z - 0.1) }, { 0.66, v(X * 0.93, -0.12, z) }, { 0.78, v(X, -0.62, z) }, { 0.95, v(X - 0.02, -0.12, z) }, { 1.12, v(X, 0, z) } },
		lean = { { 0, ride.lean }, { 0.2, V3(0.5, -0.12, 0) }, { 0.4, V3(0.62, -0.8, -0.05) }, { 0.62, V3(0.22, -1.4, 0) }, { 0.8, V3(0.35, -1.5, 0) }, { 1.12, V3(0, -1.57, 0) } },
		back = { { 0, ride.back }, { 0.35, V3(0.3, 0, 0) }, { 0.7, V3(0.1, 0, 0) }, { 0.82, V3(0.3, 0, 0) }, { 1.12, Vector3.zero } },
		look = { { 0, ride.look }, { 0.2, V3(0.5, -0.4, 0) }, { 0.6, V3(-0.6, -0.5, 0) }, { 1.12, V3(-1.1, 0.1, 0) } },
		rf = { { 0, ride.rf }, { 0.14, v(1.35, h - 0.7 * k, z + 0.9) }, { 0.27, v(0.8, h + 0.75, z + 1.7) }, { 0.4, v(-0.7, h + 0.55, z + 1.75) }, { 0.54, v(X + 0.35, h * 0.42, z + 0.95) }, { 0.66, v(X + 0.02, 0, z + 0.5), hold = true }, { 1.2, v(X, 0, z + 0.5) } },
		lf = { { 0, ride.lf }, { 0.3, v(ride.lf.X * k + 0.05, h - 1.8 * k, z) }, { 0.5, v(-X - 0.2, h * 0.32, z - 0.25) }, { 0.64, v(-X + 0.05, 0, z - 0.45), hold = true }, { 1.2, v(-X, 0, z - 0.45) } },
		lt = { { 0, ride.lt }, { 0.35, V3(-0.4, 0.5, 0) }, { 0.6, V3(-1.4, 0.55, 0) }, { 0.7, V3(-1.5, 0.1, 0) }, { 1.12, V3(-1.57, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.3, V3(0.8, 0.9, 0) }, { 0.6, V3(1.4, 0.5, 0) }, { 0.7, V3(1.5, 0.1, 0) }, { 1.12, V3(1.57, 0, 0) } },
	}
	local s = Stance.play(S :: any, t, ride)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = 1 - ease((t - 0.44) / 0.18) }
	local lean = hill(t, 0.08, 0.2, 0.42, 0.66)
	o.rh = if t < 0.08 then { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = 1 - ease(t / 0.08) } else { at = (q * V3(-0.1, 0.03, 0.5)), n = V3(-0.1, 1, 0), w = lean }
	return s, o
end

return Wolf :: Kit.Look
