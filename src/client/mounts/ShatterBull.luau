--!strict
-- Бык-осколок. Характер: родео. Одной рукой держится за гриву, вторая над головой ловит равновесие. Главный миг: третий взбрык, фарфор на быке лопается, черепки висят вокруг обоих и по одному щёлкают обратно.
-- Садятся по его же черепкам: два висячих осколка ложатся ступенями, игрок взбегает по ним. Слезают с его помощью: бык поддаёт крупом, и седок слетает на ноги.
-- Тяжёлый галоп настоящего быка (доли круга): задняя 0, вторая задняя 0,12, передняя 0,42, ведущая передняя 0,54; нога на земле около трети круга, в воздухе один раз, собравшись, 0,86..1. Спина почти не гнётся: качается весь,
--   плечи выше всего на толчке задних (0,3), ниже всего на передних (0,75). Голова не держит горизонт, а тяжело кивает: вниз, когда грудь падает на передние. Шаг и рысь коровьи: задняя ступает почти в след передней, на рыси диагональ.
-- Числа в мерках модели (assets/models/shatter_bull.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Sound = require(script.Parent.Parent.Sound)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local Bull: any = {
	height = 8.9, run = 36, nose = 13.3, zoom = 18.5, close = 0.8, bounce = 13, start = 0.72, turn = 0.64, spring = 0.9, room = 16, bye = true, fidget = true, print = 1.15, track = "hoof",
	lay = { { "TailA", "TailA2", 0.3 }, { "TailA2" }, { "TailBL", "TailBL2", 0.3 }, { "TailBL2" }, { "TailBR", "TailBR2", 0.3 }, { "TailBR2" }, { "TailCL" }, { "TailCR" } }, -- кисть хвоста ложится на снег, а не уходит в него
	tread = 0.24, early = 0.8, touch = 0.66,
	seat = V3(0, 11.65, 3.9), grip = { V3(0.55, 14.7, 1.3), V3(0.5, 14, 1.7) }, wide = 2.35, hang = V3(1.95, -1.75, -0.1),
	pad = { { -1, 12.30, 2.00, 0.75 }, { -0.5, 11.83, 2.00, 0.60 }, { 0, 12.32, 2.00, 1.00 }, { 0.5, 11.16, 2.00, 0.35 }, { 1, 11.96, 2.00, 0.00 }, { -1, 11.82, 2.30, 0.61 }, { -0.5, 12.07, 2.30, 0.00 }, { 0, 10.90, 2.30, 0.31 }, { 0.5, 12.07, 2.30, 0.00 }, { 1, 11.79, 2.30, 0.00 }, { -1, 11.73, 2.60, 0.00 }, { -0.5, 10.88, 2.60, 0.32 }, { 0, 10.84, 2.60, 0.27 }, { 0.5, 11.02, 2.60, 0.27 }, { 1, 11.72, 2.60, 0.00 }, { -1, 11.66, 2.90, 0.00 }, { -0.5, 10.59, 2.90, 0.22 }, { 0, 10.77, 2.90, 0.23 }, { 0.5, 10.96, 2.90, 0.23 }, { 1, 11.65, 2.90, 0.00 }, { -1, 11.59, 3.20, 0.00 }, { -0.5, 10.52, 3.20, 0.18 }, { 0, 10.71, 3.20, 0.19 }, { 0.5, 10.89, 3.20, 0.19 }, { 1, 11.58, 3.20, 0.00 }, { -1, 11.14, 3.50, 0.00 }, { -0.5, 10.46, 3.50, 0.14 }, { 0, 10.64, 3.50, 0.15 }, { 0.5, 10.83, 3.50, 0.15 }, { 1, 11.29, 3.50, 0.00 }, { -1, 10.21, 3.80, 0.10 }, { -0.5, 10.39, 3.80, 0.10 }, { 0, 10.58, 3.80, 0.11 }, { 0.5, 10.76, 3.80, 0.11 }, { 1, 10.81, 3.80, 0.04 }, { -1, 10.14, 4.10, 0.06 }, { -0.5, 10.33, 4.10, 0.06 }, { 0, 10.51, 4.10, 0.06 }, { 0.5, 10.70, 4.10, 0.07 }, { 1, 10.75, 4.10, 0.02 }, { -1, 10.07, 4.40, 0.02 }, { -0.5, 10.26, 4.40, 0.02 }, { 0, 10.45, 4.40, 0.02 }, { 0.5, 10.63, 4.40, 0.03 }, { 1, 10.69, 4.40, 0.00 }, { -1, 10.68, 4.70, 0.00 }, { -0.5, 10.76, 4.70, 0.00 }, { 0, 10.76, 4.70, 0.00 }, { 0.5, 10.76, 4.70, 0.00 }, { 1, 10.64, 4.70, 0.00 }, { -1, 10.72, 5.00, 0.00 }, { -0.5, 10.60, 5.00, 0.00 }, { 0, 10.75, 5.00, 0.00 }, { 0.5, 10.80, 5.00, 0.00 }, { 1, 10.61, 5.00, 0.00 } },
	legs = { LegFL = { tip = 1.7, heel = 0.4 }, LegFR = { tip = 1.7, heel = 0.4 }, LegBL = { tip = 1.96, heel = 0.14 }, LegBR = { tip = 1.96, heel = 0.14 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.42 + 0.082 * v end, duty = 0.64, high = { F = 1.1, B = 0.9 }, curl = { F = 0.65, B = 0.5 }, off = { LegBL = 0, LegFL = 0.23, LegBR = 0.5, LegFR = 0.73 }, hit = 0.4 } },
		{ name = "trot", gait = { from = 11, rate = function(v) return 1 + 0.03 * v end, duty = 0.43, high = { F = 1.6, B = 1.3 }, curl = { F = 0.9, B = 0.65 }, off = { LegFL = 0, LegBR = 0.04, LegFR = 0.5, LegBL = 0.54 }, hit = 0.6 } },
		{ name = "gallop", gait = { from = 23, rate = function(v) return 1.3 + 0.0125 * v end, duty = 0.31, high = { F = 2, B = 1.8 }, curl = { F = 1.4, B = 0.9 }, off = { LegBL = 0, LegBR = 0.12, LegFL = 0.42, LegFR = 0.54 }, hit = 0.9 } },
	},
	-- Шаг по настоящему быку: пясть коротка, копыто отрывается последним, на выносе нога складывается под брюхо. Числа сняты tools/preview/gait.py.
	stride = {
		gallop = { B = { roll0 = 0.02, flat = 0.548, from = 0.257, sl = 0.105, ext = 0.949, swing = { { -0.1, V3(-0.223, -1.32, 5.49) }, { 0, V3(0.757, -3.06, 4.55) }, { 0.0964, V3(0.942, -2.5, 4.65) }, { 0.678, V3(0.137, -4.13, 1.62) }, { 0.82, V3(-0.343, -3.73, 0.103) }, { 0.91, V3(-0.791, -1.79, -2.47) }, { 1, V3(0.02, -4.37, -1.03) }, { 1.1, V3(-0.792, -1, 1.05) } } }, F = { roll0 = 0.02, flat = 0.25, from = 0.174, sl = -0.122, ext = 0.973, swing = { { -0.1, V3(-0.136, -4.33, 3.44) }, { 0, V3(0.768, -4.8, 3.14) }, { 0.133, V3(1.24, -4.49, 3.3) }, { 0.439, V3(1.57, -4.03, 2.21) }, { 0.679, V3(0.532, -4.41, -0.876) }, { 0.91, V3(0.0167, -4.29, -2.91) }, { 1, V3(0.0731, -5.37, -2.2) }, { 1.1, V3(-1.63, -7.07, 4.2) } } } },
		trot = { B = { roll0 = 0.02, flat = 0.455, from = 0.15, sl = 0.00603, ext = 0.92, swing = { { -0.1, V3(0.403, -2.99, 3.77) }, { 0, V3(0.688, -4.03, 3.46) }, { 0.27, V3(1.16, -3.24, 3.35) }, { 0.58, V3(1.15, -2.81, 2.5) }, { 0.82, V3(0.6, -3.32, 1.73) }, { 0.91, V3(0.3, -3.48, -0.228) }, { 1, V3(0.02, -4.47, 1.02) }, { 1.1, V3(-0.2, -3.17, 0.967) } } }, F = { roll0 = 0.331, flat = 0.592, from = 0.15, sl = -0.186, ext = 0.924, swing = { { -0.1, V3(0.452, -4.24, 2.95) }, { 0, V3(0.817, -4.88, 2.42) }, { 0.236, V3(1.4, -4.65, 2.25) }, { 0.479, V3(1.55, -4.19, 1.41) }, { 0.661, V3(1.1, -4.16, 0.124) }, { 0.91, V3(0.495, -3.2, -1.07) }, { 1, V3(0.331, -4.79, -1.01) }, { 1.1, V3(0.488, -2.83, 0.0808) } } } },
		walk = { B = { roll0 = 0.0202, flat = 0.376, from = 0.15, sl = 0.179, ext = 0.92, swing = { { -0.1, V3(0.736, -3.21, 3.7) }, { 0, V3(0.732, -4.02, 3.47) }, { 0.223, V3(0.977, -3.14, 3.75) }, { 0.641, V3(0.831, -2.94, 2.36) }, { 0.82, V3(0.524, -3.22, 1.83) }, { 0.91, V3(0.1, -3.65, 0.192) }, { 1, V3(0.0202, -4.41, 0.851) }, { 1.1, V3(-0.1, -3.67, 0.777) } } }, F = { roll0 = 0.375, flat = 0.561, from = 0.168, sl = 0.139, ext = 0.932, swing = { { -0.1, V3(1.38, -4.12, 2.44) }, { 0, V3(1.09, -5.03, 2.47) }, { 0.287, V3(1.4, -4.11, 3.18) }, { 0.455, V3(1.12, -3.73, 2.57) }, { 0.638, V3(0.72, -3.94, 0.696) }, { 0.91, V3(0.25, -3.96, -0.489) }, { 1, V3(0.375, -5.01, -0.895) }, { 1.1, V3(0.0163, -3.91, 0.0518) } } } },
	},
	soft = {
		ManeA = { 2.6, 0.32, 0.25 }, ManeB = { 2.3, 0.32, 0.3 }, ManeC = { 2, 0.34, 0.3 }, ManeDL = { 2.2, 0.35, 0.35 }, ManeDR = { 2.1, 0.35, 0.35 },
		Tail = { 1.5, 0.45, 0.3 }, TailA = { 1.5, 0.35, 0.4 }, TailBL = { 1.45, 0.35, 0.4 }, TailBR = { 1.5, 0.35, 0.4 }, TailCL = { 1.35, 0.35, 0.4 }, TailCR = { 1.4, 0.35, 0.4 },
		TailA2 = { 1.7, 0.3, 0.5 }, TailBL2 = { 1.6, 0.3, 0.5 }, TailBR2 = { 1.65, 0.3, 0.5 },
	},
	poses = {},
}
local P = Bull.poses
local STAND = { walk = { B = 2.38, F = 3.01 }, trot = { B = 2.4, F = 2.54 }, gallop = { B = 1.94, F = 1.9 } } -- куда ступает: вместе со stride

-- Грива: седок сидит за ней, поэтому дальний гребень (C) всегда поднят вперёд, остальные лежат по ветру. lay: насколько прижата, sway: волна от головы к холке.
local function mane(o: Kit.Pose, lay: number, sway: number, t: number)
	o.ManeA = V3(0.15 + 0.5 * lay + 0.5 * sway * sin(t), 0, 0.5 * sway * sin(t * 0.5))
	o.ManeB = V3(0.05 + 0.6 * lay + 0.6 * sway * sin(t - 0.7), 0, 0.5 * sway * sin(t * 0.5 - 0.5))
	o.ManeC = V3(-1.25 - 0.3 * lay + 0.7 * sway * sin(t - 1.5), 0, 0.5 * sway * sin(t * 0.5 - 1))
	o.ManeDL, o.ManeDR = V3(0.3 * lay + 0.5 * sway * sin(t - 0.4), 0, -0.25 * lay), V3(0.3 * lay + 0.5 * sway * sin(t - 0.6), 0, 0.25 * lay)
end
-- Хвост с кистью: drop опускает корень, hang саму кисть, fan собирает пряди к середине.
local function tail(o: Kit.Pose, drop: number, hang: number, fan: number, sway: number, t: number)
	o.Tail = V3(drop + 0.06 * sway * sin(t * 1.7), 0.5 * sway * sin(t), 0)
	local function lock(side: number, late: number): Vector3
		return V3(hang + 0.16 * sway * sin(t * 1.7 - late), 0.6 * sway * sin(t - late), side * fan)
	end
	o.TailA, o.TailBL, o.TailBR, o.TailCL, o.TailCR = lock(0, 0.8), lock(-0.5, 1), lock(0.5, 1.1), lock(-1, 1.2), lock(1, 1.3)
	local tip = V3(0.35 * hang + 0.2 * sway * sin(t * 1.7 - 1.9), 0.6 * sway * sin(t - 1.9), 0)
	o.TailA2, o.TailBL2, o.TailBR2 = tip, tip - V3(0, 0, 0.3 * fan), tip + V3(0, 0, 0.3 * fan)
end

-- Стоит: дышит всей бочкой, переминается, голова ходит тяжело.
local function rest(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local breath, lean = sin(t * 1.7), sin(t * 0.61)
	o.x, o.y, o.roll = 0.2 * lean, -0.3 + 0.06 * breath, -0.018 * lean
	o.arch, o.pitch = 0.012 * breath, 0.01 * sin(t * 0.7)
	o.swell = 0.05 * (1 + breath)
	local glance = sin(t * 0.47) + 0.5 * sin(t * 1.11 + 2)
	o.neck, o.nose = -0.16 + 0.03 * breath + 0.05 * sin(t * 0.4), -0.06 + 0.04 * sin(t * 0.63 + 1)
	o.look, o.tilt = 0.24 * glance, 0.05 * sin(t * 0.8)
	o.jaw = 0.04 + 0.1 * max(0, sin(t * 0.37)) ^ 6 * (1 + sin(t * 9)) -- жуёт
	mane(o, 0, 0.1, t * 1.2)
	tail(o, 1.1, 1.0, 0.75, 0.4, t * 1.2)
end
-- Стоит, но не столбом: роет копытом и фыркает, вскидывает рога, оглядывается на седока, хлещет хвостом. Круг 13 с.
local function steam(t: number): number -- когда выдыхает паром
	return hill(t, 1.5, 1.6, 1.75, 2)
end
function P.idle(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	local t = (i.t + 12.5) % 13
	local dig, on = hill(t, 0.3, 0.6, 2.1, 2.5), hill(t, 0, 0.5, 2.2, 2.8)
	local toss = hill(t, 4.4, 4.62, 4.7, 5.1) - 0.5 * hill(t, 4.1, 4.35, 4.4, 4.6) + 0.6 * hill(t, 5.1, 5.3, 5.35, 5.7)
	local back = hill(t, 7.2, 7.8, 9, 9.7)
	local shake = hill(t, 10.8, 11, 11.5, 11.9)
	o.neck += -0.3 * on + 0.24 * toss + 0.04 * back
	o.nose += -0.22 * on + 0.24 * toss - 0.1 * hill(t, 1.45, 1.55, 1.7, 2)
	o.look = o.look * (1 - max(back, on)) + 1.15 * back - 0.12 * on
	o.tilt += 0.12 * back + 0.3 * shake * sin(t * 21)
	o.bend = 0.1 * back
	o.y -= 0.35 * on
	o.x += 0.4 * on
	o.roll -= 0.03 * on
	o.ManeA += V3(0.1, 0, 0.35 * sin(t * 21 - 0.8)) * shake
	o.ManeB += V3(0.1, 0, 0.35 * sin(t * 21 - 1.4)) * shake
	o.Tail += V3(-0.25 * on, 0.7 * hill(t, 3.2, 3.5, 3.6, 4) - 0.7 * hill(t, 3.6, 3.9, 4, 4.5), 0)
	if dig > 0.5 then
		o.fFL = 1
	end
	if dig > 0 then -- три гребка: вынес, врезал, выгреб под себя
		local w = (t - 0.6) * TAU / 0.56
		o.FL, o.cFL = V3(0, 0.25 + 0.75 * max(0, sin(w)), -0.5 - 1.1 * cos(w)) * dig, (0.25 + 0.5 * max(0, sin(w))) * dig
	end
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.3 + 0.1 * wave(p, 0.1, 2)
	o.pitch, o.roll = 0.018 * wave(p, 0.2, 2), 0.05 * wave(p, 0.05)
	o.x, o.bend = -0.2 * wave(p, 0.05), 0.06 * wave(p, 0.28)
	o.FL, o.FR, o.BL, o.BR = V3(0, 0, STAND.walk.F), V3(0, 0, STAND.walk.F), V3(0, 0, STAND.walk.B), V3(0, 0, STAND.walk.B)
	o.neck, o.nose = -0.26 + 0.09 * wave(p, 0.36, 2), -0.1 + 0.04 * wave(p, 0.42, 2) -- кивает на каждую переднюю
	o.look, o.tilt, o.jaw = -0.06 * wave(p, 0.3), 0.04 * wave(p, 0.1), 0.05
	mane(o, 0.2, 0.1, TAU * p * 2)
	tail(o, 1.05, 0.95, 0.75, 0.45, TAU * p)
	local _ = i
end
function P.trot(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.55 + 0.24 * wave(p, 0.42, 2)
	o.pitch, o.roll = -0.01 + 0.03 * wave(p, 0.28, 2), 0.05 * wave(p, 0.2)
	o.FL, o.FR, o.BL, o.BR = V3(0, 0, STAND.trot.F), V3(0, 0, STAND.trot.F), V3(0, 0, STAND.trot.B), V3(0, 0, STAND.trot.B)
	o.bend = 0.05 * wave(p, 0.25)
	o.neck, o.nose = -0.34 + 0.1 * wave(p, 0.52, 2), -0.16 + 0.05 * wave(p, 0.6, 2)
	o.tilt, o.jaw = 0.04 * wave(p, 0.3), 0.08
	mane(o, 0.5, 0.14, TAU * p * 2)
	tail(o, 0.75, 1.0, 0.8, 0.3, TAU * p)
	local _ = i
end
-- Таран: задние толкают вдвоём, плечи взлетают; потом туша падает на передние, голова с рогами ныряет, зад подбирается.
function P.gallop(o: Kit.Pose, p: number, i: Kit.Info)
	local on = 0.8 + 0.2 * clamp((i.speed - 20) / 16, 0, 1)
	o.y = -0.36 - 0.12 * min(abs(i.turn), 2) + on * 0.48 * wave(p, 0.75)
	o.z = -0.2 * wave(p, 0.35)
	o.pitch = on * 0.118 * wave(p, 0.3) - 0.034 + 0.03 * min(abs(i.turn), 2) -- вместе с o.y: круп ходит, а плечи на опоре передних идут почти ровно, и нога под грузом прямая
	o.arch = 0.02 + on * 0.1 * wave(p, 0.9)
	o.roll = 0.035 * wave(p, 0.06)
	o.BL, o.BR, o.FL, o.FR = V3(0.3, 0, STAND.gallop.B), V3(0.3, 0, STAND.gallop.B), V3(0, 0, STAND.gallop.F), V3(0, 0, STAND.gallop.F)
	o.neck = -0.44 + on * 0.24 * wave(p, 0.2)
	o.nose = -0.26 + on * 0.14 * wave(p, 0.25)
	o.tilt = 0.035 * wave(p, 0.12)
	o.jaw = 0.12
	mane(o, 1, 0.16, TAU * p)
	tail(o, 0.5 + 0.16 * wave(p, 0.6), 1.15, 0.85, 0.14, TAU * p)
end
-- Наклон вокруг таза, а не груди: зад остаётся, где стоит.
local HIP, HINGE = V3(0, 7.9, 6), V3(0, 9, 0)
local function rear(o: Kit.Pose, a: number)
	local p = HIP - HINGE
	o.pitch = (o.pitch or 0) + a
	o.y = (o.y or 0) + p.Y - (p.Y * cos(a) - p.Z * sin(a))
	o.z = (o.z or 0) + p.Z - (p.Y * sin(a) + p.Z * cos(a))
end
-- Удар задними: подобрал, выстрелил назад и вверх, сложил, поставил. u от 0 до 1.
local KICK = { { 0, V3(0, 0, 0) }, { 0.2, V3(0, 1.5, 0.2) }, { 0.45, V3(0, 1.5, 4) }, { 0.6, V3(0, 1.5, 3.5) }, { 0.82, V3(0, 1.4, 0.5) }, { 1, V3(0, 0, -0.3) } }
local HEEL = { { 0, 0 }, { 0.2, 0.7 }, { 0.45, 1.7 }, { 0.6, 1.5 }, { 0.82, 0.6 }, { 1, 0 } }
local function kick(o: Kit.Pose, u: number, k: number)
	if u <= 0 or u >= 1 then
		return
	end
	o.fBL, o.fBR = 1, 1
	o.BL, o.BR = (keys(KICK, u) :: Vector3) * k, (keys(KICK, u - 0.05) :: Vector3) * (0.92 * k)
	o.cBL, o.cBR = keys(HEEL, u) * k, keys(HEEL, u - 0.05) * k
end
-- Прыжок это взбрык: плечи вверх, потом круп, задние стреляют назад, садится на передние. На бегу ниже и длиннее.
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	local fast = clamp(i.speed / Bull.run, 0, 1)
	local k = 1 - 0.45 * fast
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	local tuck = { { 0, V3(0, 0.9, 0.6) }, { 0.2, V3(0, 2.2, 0.6) }, { 0.5, V3(0, 1.9, -0.6) }, { 0.8, V3(0, 0.7, -1.1) }, { 1, V3(0, 0.4, -0.6) } }
	o.FL, o.FR = keys(tuck, u + 0.03), keys(tuck, u - 0.03)
	o.cFL = keys({ { 0, 0.6 }, { 0.2, 1.5 }, { 0.5, 1.1 }, { 0.8, 0.1 }, { 1, 0 } }, u)
	o.cFR = o.cFL
	local back = { { 0, V3(0, 0, 0.9) }, { 0.18, V3(0, 1, 1.2) }, { 0.34, V3(0, 1.8, 0.4) }, { 0.56, V3(0, 1.3 + 0.9 * k, 1.8 + 2 * k) }, { 0.68, V3(0, 1.3 + 0.8 * k, 1.4 + 1.8 * k) }, { 0.88, V3(0, 1.4, 0) }, { 1, V3(0, 0.3, -0.6) } }
	o.BL, o.BR = keys(back, u), keys(back, u - 0.04)
	o.cBL = keys({ { 0, 0.5 }, { 0.2, 0.9 }, { 0.34, 0.8 }, { 0.56, 1 + 0.7 * k }, { 0.68, 0.9 + 0.6 * k }, { 0.88, 0.4 }, { 1, 0 } }, u)
	o.cBR = o.cBL
	o.pitch = keys({ { 0, 0.16 - fast * 0.22 }, { 0.2, 0.2 - fast * 0.1 }, { 0.56, -0.34 * k }, { 0.72, -0.3 * k }, { 1, -0.05 } }, u)
	o.y = keys({ { 0, -0.9 + fast * 0.2 }, { 0.2, -0.4 }, { 0.6, 0 }, { 1, -0.2 } }, u)
	o.neck, o.nose = keys({ { 0, -0.05 }, { 0.3, -0.25 }, { 0.6, -0.5 }, { 1, -0.35 } }, u), keys({ { 0, 0 }, { 0.3, -0.1 }, { 0.6, -0.35 }, { 1, -0.15 } }, u)
	o.jaw = 0.2
	mane(o, keys({ { 0, 1 }, { 0.5, 0 }, { 1, -0.3 } }, u), 0.1, i.t * 8)
	tail(o, keys({ { 0, 1 }, { 0.4, 0.5 }, { 0.7, 0.1 }, { 1, 0.5 } }, u), 1, 0.7, 0.2, i.t * 5)
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.y -= 0.9
	o.FL, o.FR = V3(0.2, 0, -0.4), V3(0.2, 0, -0.4)
	o.neck -= 0.22
	o.nose -= 0.12
end
-- Просел и ждёт седока; own.heave: поддал крупом, own.duck: насколько просел.
function P.lie(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	local heave, duck = i.own.heave or 0, i.own.duck or 1
	o.x, o.roll = 0, 0
	o.y -= 1.15 * duck - 0.5 * heave
	o.pitch = -0.05 * duck - 0.27 * heave
	o.FL, o.FR, o.BL, o.BR = V3(0.2, 0, -0.5), V3(0.2, 0, -0.5), V3(0.2, 0, 0), V3(0.2, 0, 0)
	o.look, o.tilt = i.own.glance or 0, -0.1 * (i.own.glance or 0)
	o.neck -= 0.06 * duck + 0.2 * heave + 0.42 * (i.own.bow or 0)
	o.nose -= 0.14 * heave + 0.38 * (i.own.bow or 0)
	if heave > 0.12 then
		o.fBL, o.fBR = 1, 1
		o.BL, o.BR = V3(0, 1.5, 1.5) * heave, V3(0, 1.3, 1.2) * heave
		o.cBL, o.cBR = 0.9 * heave, 0.8 * heave
	end
	o.Tail += V3(-0.7 * heave, 0, 0)
end

---------------------------------------------------------------------------
-- Черепки: пять пластин панциря и четыре висячих осколка. Ставятся после позы, в осях земли под быком.
---------------------------------------------------------------------------
type Bit = { name: string, up: string, dir: Vector3, far: number, spin: Vector3, back: number, hang: boolean }
local BOOM, LAND = 2.7, 3.14 -- лопнул, встал на передние
local BITS: { Bit } = {
	{ name = "ShRumpL", up = "Body", dir = V3(-0.85, 0.45, 0.35), far = 3.4, spin = V3(0.5, -0.9, 0.7), back = 3.2, hang = false },
	{ name = "ShRumpR", up = "Body", dir = V3(0.85, 0.45, 0.35), far = 3.4, spin = V3(0.5, 0.9, -0.7), back = 3.3, hang = false },
	{ name = "ShHumpL", up = "Chest", dir = V3(-0.9, 0.35, -0.2), far = 3.8, spin = V3(-0.4, 0.8, 0.8), back = 3.42, hang = false },
	{ name = "ShHumpR", up = "Chest", dir = V3(0.9, 0.35, -0.2), far = 3.8, spin = V3(-0.4, -0.8, -0.8), back = 3.52, hang = false },
	{ name = "ShHump", up = "Chest", dir = V3(0, 0.9, -0.5), far = 3.2, spin = V3(-1, 0.3, 0.2), back = 3.68, hang = false },
	{ name = "FloatAL", up = "Chest", dir = V3(-0.8, 0.2, 0.5), far = 4, spin = V3(0, TAU, 0), back = 3.7, hang = true },
	{ name = "FloatAR", up = "Chest", dir = V3(0.8, 0.2, 0.5), far = 4, spin = V3(0, -TAU, 0), back = 3.78, hang = true },
	{ name = "FloatBL", up = "Chest", dir = V3(-0.7, 0.3, 0.9), far = 4.4, spin = V3(0, -TAU, 0), back = 3.86, hang = true },
	{ name = "FloatBR", up = "Chest", dir = V3(0.7, 0.3, 0.9), far = 4.4, spin = V3(0, TAU, 0), back = 3.94, hang = true },
}
local ASIDE, AHEAD = V3(0.8, -3.4, 5), V3(0.3, 0.8, -3.4) -- нижние осколки висят у крупа, верхние у гривы: седок между ними виден сбоку
local SNAP = 0.17 -- столько летит обратно
-- Осколок плашмя: середина пластины, её лицо и длинная сторона в осях кости. Так он становится ступенью.
local function flat(middle: Vector3, face: Vector3, long: Vector3): CFrame
	local z = (long - face * long:Dot(face)).Unit
	return CFrame.fromMatrix(middle, face:Cross(z), face, z)
end
local STEP: { [string]: CFrame } = {
	FloatBL = flat(V3(-1.15, -0.25, 0.72), V3(-0.78, 0.12, 0.61).Unit, V3(0.08, 0.99, -0.1)),
	FloatAL = flat(V3(-0.92, 0.99, -0.28), V3(-0.64, 0.27, 0.72).Unit, V3(0.19, 0.96, -0.19)),
}
-- Ступени слева от быка, studs: где середина, насколько повёрнута, верх пластины над серединой. way: в какую сторону дугой летит на место: задняя между быком и игроком, иначе шла сквозь него.
local DECK: { [string]: { at: Vector3, yaw: number, top: number, way: number } } = {
	FloatBL = { at = V3(-3.95, 1.5, 3.1), yaw = 0.35, top = 0.24, way = 1.3 },
	FloatAL = { at = V3(-2.9, 3.35, 1.1), yaw = pi - 0.4, top = 0.33, way = -0.9 },
}
function Bull.plant(b: any, _: CFrame)
	local s, dt, own, nodes = b.s, b.dt, b.own, b.rig.nodes
	local t = b.t
	local trick = if b.state == "trick" then (own.trick or 0) * Bull.trick.long else 0
	own.rattle = (own.rattle or 0) * exp(-dt * 13)
	local live: { [number]: any } = b.bits
	if not live then
		live = {}
		b.bits = live
	end
	local sunk = own.sunk or 0
	if sunk > 0.001 then
		for name, x in { Neck = -0.7, ManeC = -0.9, Tail = -0.5 } :: { [string]: number } do
			local n = nodes[b.index[name]]
			n.rot = n.rot * A(x * sunk, 0, 0)
		end
	end
	nodes[b.index.Body].rot = CF(0, -7 * sunk * s, 0)
	local upper = { Body = b.body * CF(b.homes.Body), Chest = b.chest }
	for k, q in BITS do
		local e: any = live[k]
		if not e then
			e = { out = 0, turn = 0, at = nil }
			live[k] = e
		end
		-- Разлёт: выстрелил, повис и медленно плывёт, потом его втягивает обратно всё быстрее.
		local back = clamp((trick - q.back) / SNAP, 0, 1)
		local goal = if trick <= BOOM then 0 else (1 + 0.16 * clamp((trick - BOOM) / 0.8, 0, 1)) * (1 - back * back)
		e.out += (goal - e.out) * (1 - exp(-dt * (if goal > e.out then 15 else 34)))
		if e.out < 0.003 then
			e.out = 0
		end
		local turn = if trick <= BOOM then 0 elseif q.hang then ease((trick - BOOM) / (q.back + SNAP - BOOM)) else e.out
		e.turn = if q.hang and trick > BOOM then turn elseif q.hang and e.turn > 0.5 then 1 else e.turn + (turn - e.turn) * (1 - exp(-dt * 20))
		if q.hang and trick <= BOOM and e.turn >= 1 then
			e.turn = 0
		end
		local gap = q.far * e.out + (if q.hang then 0 else 0.13 * own.rattle)
		local hole = b.homes[q.name] - b.homes[q.up]
		local home = hole + (if q.hang then (if k > 7 then ASIDE else AHEAD) * V3(if k % 2 == 0 then -s else s, s, s) else Vector3.zero)
		local spin = q.spin * e.turn
		local own0: CFrame = CF(q.dir * gap * s - V3(0, if q.hang then 6 * sunk * s else 0, 0)) * A(spin.X, spin.Y, spin.Z)
		local node = nodes[b.index[q.name]]
		if q.hang then
			-- Висит сам по себе: за быком поспевает с опозданием и покачивается.
			own0 = CF(0, 0.3 * s * sin(t * 1.3 + 1.7 * k) + (own.aloft or 0), 0) * own0 * A(0.07 * sin(t * 0.9 + k), 0.06 * sin(t * 0.7 + 2 * k), 0.07 * sin(t * 1.1 + 3 * k))
			local hover = upper[q.up] * CF(home) * own0
			local p = hover.Position
			local held: Vector3 = if e.at then e.at:Lerp(p, 1 - exp(-dt * 13)) else p
			e.at = held
			hover = CF(held) * hover.Rotation
			local deck = DECK[q.name]
			local to = if deck then own["deck" .. q.name] or 0 else 0
			if deck and to > 0 then
				local dip = own["dip" .. q.name] or 0
				local lying = CF(deck.at + (own["hide" .. q.name] or 0) * V3(0.9, -0.5, 0) - V3(0, deck.top + dip, 0)) * A(0, deck.yaw, 0) * A(0, 0, 0.25 * dip)
				local m = STEP[q.name] :: CFrame
				local target = lying * (CF(m.Position * s) * m.Rotation):Inverse()
				hover = hover:Lerp(target, ease(to)) + V3(deck.way * sin(pi * ease(to)), 0, 0)
			end
			node.rot = (upper[q.up] * CF(hole)):Inverse() * hover
		else
			node.rot = own0
		end
	end
end

local CLOD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 0.75, life = 0.7, speed = 25, spread = 22, gravity = 70 }
local HOP: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.5, life = 0.45, speed = 11, spread = 16, gravity = 60 }
local CLOUD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("CFE4F7"), size = 3, life = 0.75, speed = 15, smoke = true, spread = 60, gravity = 16 }
local STEAM: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("E8F2FF"), size = 1.1, life = 0.6, speed = 11, smoke = true, spread = 14, gravity = -3 }
local GLEAM: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("1FC8FF"), size = 0.6, life = 0.55, speed = 26, spread = 180, gravity = 24 }
local CHIP: Make.Burst = { color = Color3.fromHex("FFF3E2"), color2 = Color3.fromHex("1D3FD0"), size = 0.7, life = 0.8, speed = 30, spread = 180, gravity = 55 }
local DING: Make.Burst = { color = Color3.fromHex("FFF3E2"), color2 = Color3.fromHex("FFB72B"), size = 0.4, life = 0.35, speed = 12, spread = 180, gravity = 20 }
local function ring(base: CFrame, far: number, count: number, each: number, o: Make.Burst)
	for a = 0, count - 1 do
		local way = (a + 0.37) / count * TAU
		Fx.burst(base * CF(sin(way) * far, 0.1, cos(way) * far * 1.15), each, o)
	end
end
local function snort(b: any, base: CFrame)
	local nose = base * Kit.bone(b, "Head") * CF(V3(0, -2.2, -5.4) * b.s)
	Fx.burst(nose * A(-pi / 2 - 0.35, 0, 0.5), 6, STEAM)
	Fx.burst(nose * A(-pi / 2 - 0.35, 0, -0.5), 6, STEAM)
end
-- Тяжёлый: из-под копыт летят комья, пластины звякают, земля глухо отвечает.
function Bull.footfall(b: any, name: string, at: Vector3, power: number, tools: any)
	local fast = clamp(b.info.speed / Bull.run, 0, 1)
	b.own.rattle = max(b.own.rattle or 0, 0.35 + 0.65 * fast * power)
	if fast > 0.35 then
		local side = if string.sub(name, 5, 5) == "R" then 1 else -1
		local from = CF(at) * A(0, b.yaw, 0)
		if string.sub(name, 4, 4) == "F" then
			Fx.burst(from * CF(0.7 * side, 0.1, 0) * A(-0.3, 0, -0.9 * side), math.ceil(4 + 5 * fast), CLOD)
			tools.hear(at, "land", 0.62, 0.08 + 0.2 * fast)
		else
			Fx.burst(from * CF(0, 0.2, 0.4) * A(0.8, 0, 0), math.ceil(3 + 6 * fast), CLOD) -- задние швыряют снег назад
		end
	end
end
function Bull.thud(one: any, power: number, tools: any)
	local base: CFrame = one.at
	one.body.own.rattle = 1.6
	ring(base, 4, 8, 4, HOP)
	ring(base * CF(0, 0, -2), 2.4, 6, 3, CLOD)
	tools.hear(base.Position, "bo_fall", 1.15, 0.35 * power)
	tools.hear(base.Position, "tok", 1.2, 0.5 * power)
	if one.own then
		Fx.shake(0.3 * power)
	end
end

---------------------------------------------------------------------------
-- Трюк: родео
---------------------------------------------------------------------------
local LONG = 4.9
local ONE, TWO, THREE = 0.5, 1.28, 2.3 -- начало каждого взбрыка
-- Взбрык за 0,75 с: плечи вверх, пал на передние, круп выше головы, встал.
local function rock(u: number, k: number): (number, number) -- плечи вверх, круп вверх
	return k * hill(u, 0, 0.3, 0.32, 0.52), k * hill(u, 0.36, 0.62, 0.68, 0.98)
end
local LEAP = { { THREE, 0 }, { THREE + 0.1, 0.25 }, { BOOM, 3 }, { BOOM + 0.12, 3.4 }, { BOOM + 0.24, 2.9 }, { LAND, 0, hold = true } }
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	rest(o, p, i)
	local calm = 1 - hill(t, 0, 0.3, 4.3, LONG)
	local gather = hill(t, 0.05, 0.42, 0.46, 0.66) + 0.5 * hill(t, TWO - 0.1, TWO, TWO + 0.04, TWO + 0.16) + 1.25 * hill(t, 1.96, 2.22, 2.27, THREE + 0.14)
	local u1, u2 = (t - ONE) / 0.78, (t - TWO) / 0.74
	local f1, r1 = rock(u1, 0.8)
	local f2, r2 = rock(u2, 0.9)
	local f3 = hill(t, THREE, THREE + 0.16, THREE + 0.2, BOOM)
	local r3 = hill(t, THREE + 0.14, BOOM + 0.1, BOOM + 0.22, LAND + 0.24)
	local fore, hind = f1 + f2 + f3, r1 + r2 + 1.1 * r3
	local up = if t > THREE and t < LAND then keys(LEAP, t) else 0
	local sink = hill(t, LAND - 0.02, LAND + 0.1, LAND + 0.14, LAND + 0.55)
	local proud = hill(t, 3.95, 4.2, 4.45, 4.85)
	o.x, o.roll, o.look, o.tilt = o.x * calm, o.roll * calm, o.look * calm, o.tilt * calm
	i.own.soar = 0.45 * up
	rear(o, 0.34 * fore)
	o.pitch -= 0.5 * hind
	o.y += up + 0.5 * hind - 1.15 * gather - 1.15 * sink
	-- Каждый раз его крутит в свою сторону.
	o.yaw = 0.16 * r1 - 0.2 * r2 + 0.1 * r3
	o.roll += 0.08 * r1 - 0.16 * r2 + 0.05 * sin(t * 9) * r3
	o.bend = 0.1 * r1 - 0.14 * r2
	o.arch = 0.05 * gather + 0.14 * hind - 0.05 * fore
	o.neck += -0.3 * gather + 0.12 * fore - 0.42 * hind - 0.2 * sink + 0.26 * proud
	o.nose += -0.25 * gather + 0.05 * fore - 0.35 * hind - 0.1 * sink + 0.2 * proud
	o.look += 0.3 * r1 - 0.35 * r2
	o.tilt += 0.16 * r1 - 0.2 * r2 + 0.16 * hill(t, 3.3, 3.45, 3.9, 4.05) * sin(t * 17)
	o.jaw = 0.05 + 0.35 * max(hind * 0.7, proud)
	o.swell = 0.3 * gather
	-- Передние: поджал, пока плечи вверху; стоят, когда вверх идёт круп.
	local lift = f1 + f2
	if lift > 0.1 then
		o.fFL, o.fFR = 1, 1
		o.FL, o.FR = V3(0, 1.5 * lift, -0.7 * lift), V3(0, 1.1 * lift, -0.1 * lift)
		o.cFL, o.cFR = 1 * lift, 0.8 * lift
	elseif t > THREE + 0.06 and t < LAND - 0.03 then
		local v = (t - THREE) / (LAND - THREE)
		o.fFL, o.fFR = 1, 1
		local tuck = { { 0.08, V3(0, 0, 0) }, { 0.3, V3(0, 2, 0.4) }, { 0.55, V3(0, 1.7, -0.5) }, { 0.8, V3(0, 0.6, -1.3) }, { 1, V3(0, 0, -0.8) } }
		o.FL, o.FR = keys(tuck, v), keys(tuck, v - 0.05)
		o.cFL = keys({ { 0.08, 0 }, { 0.3, 1.5 }, { 0.55, 1.2 }, { 0.8, 0.2 }, { 1, 0 } }, v)
		o.cFR = o.cFL
	else
		o.FL, o.FR = V3(0.3, 0, -0.8) * max(gather, hind, sink), V3(0.3, 0, -0.8) * max(gather, hind, sink)
	end
	kick(o, (u1 - 0.34) / 0.64, 0.8)
	kick(o, (u2 - 0.34) / 0.64, 1)
	kick(o, (t - THREE - 0.1) / (LAND + 0.12 - THREE - 0.1), 1.08)
	mane(o, 0.3 + 0.7 * fore - 0.5 * hind, 0.12, i.t * 7)
	tail(o, 1.1 - 0.3 * hind - 0.35 * proud - 0.2 * gather, 1, 0.7, 0.35, i.t * 2.4)
	o.Tail += V3(0, -0.95 * hind * (i.own.view or 1), 0) -- камера сзади сбоку: хвост хлещет в дальнюю от неё сторону, мимо копыт и седока
end
Bull.trick = { long = LONG, sound = (THREE + 0.12) / LONG, event = "big" }

function Bull.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local late = t - 0.05 -- тело седока опаздывает за быком
	local f1, r1 = rock((late - ONE) / 0.78, 0.8)
	local f2, r2 = rock((late - TWO) / 0.74, 0.9)
	local f3 = hill(late, THREE, THREE + 0.16, THREE + 0.2, BOOM)
	local r3 = hill(late, THREE + 0.14, BOOM + 0.08, BOOM + 0.24, LAND + 0.08)
	local fore, hind = f1 + f2 + f3, r1 + r2 + r3
	local grab = hill(t, 0.05, 0.3, 0.42, 0.62) + hill(t, 1.98, 2.15, 2.22, THREE + 0.1)
	local sink = hill(t, LAND + 0.02, LAND + 0.13, LAND + 0.17, LAND + 0.5)
	local glad = hill(t, 3.85, 4.15, 4.5, LONG - 0.05)
	local toss = 0.16 * (r1 + r2) + 0.5 * r3 -- отрывает от спины
	s.back += V3(0.3 * grab + 0.34 * fore - 0.5 * hind + 0.55 * sink - 0.12 * glad, -0.2 * r1 + 0.28 * r2, 0.22 * r1 - 0.28 * r2)
	s.lean += V3(0.2 * fore - 0.3 * hind, 0, 0.1 * r1 - 0.14 * r2)
	s.look += V3(0.3 * r2 - 0.25 * r1 + 0.85 * hill(t, LAND + 0.15, LAND + 0.3, LAND + 0.4, LAND + 0.55) - 0.85 * hill(t, LAND + 0.45, LAND + 0.6, LAND + 0.7, LAND + 0.85), -0.25 * grab - 0.1 * fore + 0.3 * hind - 0.35 * sink + 0.3 * glad, 0.14 * r1 - 0.18 * r2)
	for side = -1, 1, 2 do -- ноги отлетают вперёд и врозь
		local w, key = s :: any, if side < 0 then "lf" else "rf"
		w[key] += V3(0.1 * hind + 0.55 * r3, 0.25 * hind + 0.25 * r3, -0.75 * (r1 + r2) - 0.35 * r3 + 0.55 * fore)
	end
	-- Правая над головой: плечо ведёт, кисть догоняет.
	local free = max(hill(t, 0.5, 0.72, 2, 2.14), hill(t, THREE + 0.02, THREE + 0.2, LAND + 0.02, LAND + 0.16), hill(t, LAND + 0.3, LAND + 0.6, LONG - 0.2, LONG))
	local lash = hind - fore
	hands.rh = { free = free }
	s.rh = s.rh:Lerp(V3(0.6 - 0.2 * lash + 0.45 * (r2 - r1), 1.7 + 0.3 * r3 - 0.35 * sink, 0.35 * lash - 0.1), free):Lerp(V3(0.55 + 0.3 * sin(t * 11), 1.85, -0.15 + 0.3 * cos(t * 11)), glad)
	Saddle.rest(one, s, toss)
	-- События.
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
	local front, rump = base * CF(0, 0.2, -3.2 * b.s), base * CF(0, 0.2, 6.4 * b.s)
	local function land(at: CFrame, k: number)
		Kit.hit(b, 5 * k * b.s)
		b.own.rattle = 1 + k
		ring(at, 1.6 + 0.8 * k, 6, math.ceil(3 * k), CLOD)
		tools.hear(base.Position, "land", 0.7, 0.4 * k)
	end
	on(0.2, function()
		snort(b, base)
		Sound.voice(b.rig.id, "puff", base.Position, 1)
	end)
	on(ONE + 0.38, function()
		land(front, 0.8)
	end)
	on(ONE + 0.74, function()
		land(rump, 0.8)
	end)
	on(TWO + 0.36, function()
		land(front, 1)
	end)
	on(TWO + 0.7, function()
		land(rump, 1)
	end)
	on(2.02, function() -- сейчас лопнет: дрожит и звенит
		b.own.rattle = 2.4
		tools.hear(base.Position, "tok", 0.7, 0.7)
	end)
	on(2.14, function()
		b.own.rattle = 3
		tools.hear(base.Position, "tok", 0.85, 0.9)
		snort(b, base)
	end)
	on(THREE + 0.1, function()
		ring(rump, 2, 7, 5, CLOD)
		ring(rump, 2.6, 5, 2, CLOUD)
	end)
	on(BOOM, function()
		local heart = base * CF(0, 9 * b.s + 2.4, 1.5 * b.s)
		Fx.burst(heart, 34, CHIP)
		Fx.burst(heart, 30, GLEAM)
		Fx.burst(heart * CF(0, 0, 3 * b.s), 14, GLEAM)
		tools.hear(base.Position, "glass", 0.75, 1)
		if one.own then
			Fx.shake(0.35)
		end
	end)
	on(LAND, function()
		land(front, 1.6)
		ring(front, 3.2, 8, 3, CLOUD)
		tools.hear(base.Position, "bo_fall", 0.9, 0.8)
		if one.own then
			Fx.shake(0.7)
		end
	end)
	on(LAND + 0.14, function()
		land(rump, 1.2)
	end)
	for k, q in BITS do -- щёлк, щёлк, щёлк: каждый выше прежнего
		on(q.back + SNAP, function()
			local at = base * Kit.bone(b, q.name)
			Fx.burst(at, 9, DING)
			Kit.hit(b, 1.6 * b.s)
			tools.hear(base.Position, "tok", 0.85 + 0.09 * k, 0.9)
		end)
	end
	on(4.2, function()
		snort(b, base)
		Sound.voice(b.rig.id, "call", base.Position, 0.8)
	end)
end

---------------------------------------------------------------------------
-- Седок: родео. Левая держит гриву, правая на ходу идёт вверх и ловит равновесие.
---------------------------------------------------------------------------
function Bull.sit(one: any, hands: any, dt: number): Stance.Spec
	local s = Saddle.sit(one)
	local b = one.body
	local i, p = b.info, b.phase
	local fast = clamp(i.speed / Bull.run, 0, 1)
	local air = one.air > 0
	local go = ease((fast - 0.4) / 0.35)
	local want = if air then 1 elseif one.trick then 0 else go
	one.wing = (one.wing or 0) + (want - (one.wing or 0)) * (1 - exp(-dt * (if want > (one.wing or 0) then 6 else 4)))
	local w = one.wing
	if one.gesture and one.calm == 0 then
		one.gesture.side = 1 -- левая на бегу гриву не отпускает
	end
	local beat = if air then 0 else go * one.force
	local fling = if air then hill(one.leap, 0.3, 0.55, 0.75, 1) else 0
	-- Круп поддаёт: плечи назад, на толчке задних вперёд. Сидит, откинувшись, пятки впереди.
	s.back += V3(-0.16 * go + 0.13 * beat * wave(p, 0.3) - 0.34 * fling, -0.06 * w, 0.05 * w)
	s.lean += V3(-0.1 * go - 0.16 * fling, 0, 0)
	s.look += V3(0, 0.06 * go + 0.12 * fling, 0)
	s.lf += V3(0, 0.06 * go + 0.2 * fling, -0.16 * go - 0.5 * fling)
	s.rf += V3(0, 0.06 * go + 0.2 * fling, -0.16 * go - 0.5 * fling)
	if w > 0.01 then
		local sway = clamp(one.drag.Z * 1.4, -0.5, 0.5)
		hands.rh = { free = w }
		s.rh = s.rh:Lerp(V3(0.45 - sway + 0.14 * beat * wave(p, 0.55), 1.85 + 0.1 * beat * wave(p, 0.8) + 0.3 * fling, 0.05 + 0.34 * beat * wave(p, 0.62) + 0.35 * fling), w)
	end
	return s
end

---------------------------------------------------------------------------
-- Посадка: по двум черепкам, как по ступеням
---------------------------------------------------------------------------
local START = V3(-5.35, 0, 3.75) -- где стоит игрок, в осях быка
function Bull.berth(one: any): CFrame
	one.body.own.sunk = if one.phase == "come" and one.hits.dig then 1 - ease((one.t - 0.44) / 0.22) else 0 -- лежит под снегом целиком, рога и черепки прижаты
	return (CF(START) * A(0, -pi / 2 + 0.25, 0)):Inverse()
end
function Bull.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local own = one.body.own
	own.deckFloatBL, own.deckFloatAL = 1 - clamp((left + 0.02) / 0.42, 0, 1), 1 - clamp((left + 0.12) / 0.42, 0, 1)
	own.dipFloatBL, own.dipFloatAL, own.heave, own.duck, own.bow = 0, 0, 0, 1, 1
	own.hideFloatAL = 1
	own.aloft = 0
	local s, how = Saddle.call(one, t, left, at)
	local see = ease(1 - left / 0.5)
	s.look += V3(0, -0.3 * see, 0) -- черепок лёг под ноги: смотрит на него
	s.back += V3(0.1 * see, 0, 0)
	how.reach = 0
	return s, how
end
local SAT = 0.98
local FIRST, SECOND = 0.2, 0.44 -- наступил на первый, на второй
local function springy(t: number): number -- ступень просела под весом и отпружинила
	return if t <= 0 then 0 else 0.24 * exp(-t * 6) * sin(min(t * 13, 40)) * (if t > 0 then 1 else 0)
end
Bull.board = { long = 1.85, view = 1, root = 0.52, free = 1, sat = SAT, weight = 10, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.glance = one.side * 0.3 * hill(t, 0, 0.2, 0.7, 1)
	own.bow = 1 - ease((t - 0.7) / 0.35) -- голова опущена: рога не заслоняют игрока, потом вскидывает
	own.deckFloatBL, own.deckFloatAL = 1 - clamp((t - 0.52) / 0.4, 0, 1), max(own.deckFloatAL or 0, clamp(t / 0.1, 0, 1)) * (1 - clamp((t - 0.82) / 0.4, 0, 1))
	own.dipFloatBL, own.dipFloatAL = springy(t - FIRST), springy(t - SECOND) + 0.2 * hill(t, 0.56, 0.66, 0.68, 0.8)
	own.hideFloatAL = 1 - ease((t - 0.3) / 0.12) -- вторая ступень ждёт у самого бока и выезжает под ногу, когда игрок уже поднялся: иначе он шёл сквозь неё
	own.heave, own.duck = 0, 1
	if t > FIRST and not one.hits.tok then
		one.hits.tok = true
		one.body.own.rattle = 0.6
		Sound.play("tok", 0.95, if one.own then 0.7 else 0.25)
	elseif t > SECOND and not one.hits.tok2 then
		one.hits.tok2 = true
		Sound.play("tok", 1.15, if one.own then 0.7 else 0.25)
	end
	return if t < SAT + 0.03 then "lie" else nil, if t < SAT + 0.03 then 0.3 else 0.36
end }
function Bull.climb(one: any, t: number): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local own = b.own
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local low, top = DECK.FloatBL.at - V3(0, own.dipFloatBL or 0, 0), DECK.FloatAL.at - V3(0, own.dipFloatAL or 0, 0)
	local X, Z = START.X, START.Z
	local yaw = -pi / 2 + 0.25
	local S: { [string]: { any } } = {
		hip = { { 0, v(X, 0, Z) }, { 0.1, v(X + 0.25, -0.22, Z - 0.05) }, { FIRST, v(X + 0.75, 0.35, Z - 0.2) }, { 0.32, v(low.X + 0.25, low.Y - 0.28 * k, low.Z - 0.2) }, { SECOND, v(top.X - 0.25, top.Y - 0.75, top.Z + 0.15) }, { 0.56, v(top.X + 0.2, top.Y - 0.35 * k, top.Z - 0.05) }, { 0.7, v(-1.75, y + 0.45, z + 0.1) }, { 0.83, v(-0.6, y + 0.85, z + 0.05) }, { SAT, v(0, y, z), hold = true }, { 1.15, ride.hip } },
		lean = { { 0, V3(0, yaw, 0) }, { 0.12, V3(0.22, yaw, 0) }, { 0.32, V3(0.2, yaw + 0.15, 0) }, { 0.56, V3(0.24, -0.95, 0) }, { 0.72, V3(0.45, -0.5, 0.18) }, { 0.86, V3(0.35, -0.15, 0.12) }, { SAT, V3(0.05, 0, 0) }, { 1.2, ride.lean } },
		back = { { 0, V3(0.1, 0, 0) }, { 0.14, V3(0.2, -0.15, 0) }, { 0.34, V3(0.12, 0.15, 0) }, { 0.56, V3(0.2, 0, 0) }, { 0.8, V3(0.1, 0.1, 0) }, { SAT, V3(0.1, 0, 0) }, { SAT + 0.1, V3(0.5, 0, 0) }, { SAT + 0.3, V3(-0.2, 0, 0) }, { 1.5, ride.back } },
		look = { { 0, V3(yaw, -0.35, 0) }, { 0.2, V3(yaw + 0.1, -0.35, 0) }, { 0.45, V3(-0.9, -0.2, 0) }, { 0.75, V3(-0.3, -0.35, 0) }, { SAT + 0.06, V3(0, -0.35, 0) }, { SAT + 0.3, V3(0, 0.2, 0) }, { 1.5, ride.look } },
		-- Правая на первую ступень, с неё толчок; левая на вторую, на ней весь вес; правая дугой через круп.
		rf = { { 0, v(X + 0.13, 0, Z + 0.5) }, { 0.1, v(X + 0.55, 0.9, Z + 0.15) }, { FIRST, v(low.X - 0.05, low.Y, low.Z + 0.1), hold = true }, { 0.45, v(low.X - 0.05, low.Y, low.Z + 0.1), hold = true }, { 0.55, v(low.X + 0.2, low.Y + 0.75, low.Z + 0.8) }, { 0.68, v(-2.2, h + 0.2, z + 1.9) }, { 0.79, v(-0.6, h + 1.15, z + 1.95) }, { 0.9, v(1.5, h + 0.45, z + 1.15) }, { 1, v(ride.rf.X * k + 0.3, h - 1.25 * k, z + 0.1) }, { 1.2, ride.rf } },
		lf = { { 0, v(-X + 0.13, 0, Z - 0.5), hold = true }, { 0.2, v(-X + 0.13, 0, Z - 0.5), hold = true }, { 0.27, v(-X - 0.3, 1.2, Z - 1.5) }, { 0.35, v(-low.X + 0.1, low.Y + 1.2, low.Z - 1.5) }, { SECOND, v(-top.X + 0.05, top.Y, top.Z - 0.05), hold = true }, { 0.7, v(-top.X + 0.05, top.Y, top.Z - 0.05), hold = true }, { 0.84, v(ride.lf.X * k + 0.45, h - 2 * k, z - 0.1) }, { 1, v(ride.lf.X * k + 0.3, h - 1.7 * k, z - 0.2) }, { 1.2, ride.lf } },
		lt = { { 0, V3(yaw, 0, 0) }, { 0.2, V3(yaw, 0.3, 0) }, { 0.34, V3(yaw, 0.1, 0) }, { SECOND, V3(-1, 0, 0) }, { 0.6, V3(-0.8, 0.05, 0) }, { 0.72, V3(-0.6, 0.7, 0) }, { 1.2, ride.lt } },
		rt = { { 0, V3(-yaw, 0, 0) }, { FIRST, V3(1.2, 0, 0) }, { 0.36, V3(1.1, 0.05, 0) }, { 0.47, V3(1, 0.6, 0) }, { 0.75, V3(0.6, 0.9, 0) }, { 1.2, ride.rt } },
		lh = { { 0, V3(0.4, -1.5, -0.3) }, { 0.14, V3(0.6, -1.2, 0.5) }, { 0.3, V3(0.3, -0.5, -1.1) }, { 1.5, ride.lh } },
		-- Сел: правая рисует над головой круг, как с лассо, и берётся за гриву.
		rh = { { 0, V3(0.4, -1.5, -0.3) }, { 0.14, V3(0.3, -0.7, -1) }, { 0.32, V3(0.6, -1.3, 0.55) }, { 0.5, V3(0.5, -0.9, -0.7) }, { SAT - 0.06, V3(0.9, 0.4, 0.4) }, { SAT + 0.12, V3(0.9, 1.45, 0.3) }, { SAT + 0.24, V3(0.35, 1.8, -0.5) }, { SAT + 0.36, V3(0.5, 0.7, -1) }, { 1.5, ride.rh } },
	}
	local s = Stance.play(S :: any, t, ride)
	if t > 0.86 then -- со спины уже не проваливается
		local low2 = Kit.touch(b, s.hip * k + V3(0, one.doll.d.stand, 0), A(0, s.lean.Y, 0) * A(-s.lean.X, 0, -s.lean.Z), one.low, one.deep)
		s.hip += V3(0, if t > SAT then low2 else max(0, low2), 0) / k
	end
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = ease((t - 0.36) / 0.16) }
	local prop = hill(t, 0.56, 0.68, 0.82, 0.92) -- опёрся о круп, пока нога летит
	local grab = ease((t - SAT - 0.32) / 0.16)
	o.rh = if grab > 0 then { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = grab } else { at = q * V3(0.15, 0.03, 1), n = V3(0, 1, 0), w = prop }
	return s, o
end

---------------------------------------------------------------------------
-- Сход: бык поддаёт крупом, седок слетает и приземляется на обе
---------------------------------------------------------------------------
local OFF, FEET = 0.34, 0.76
Bull.leave = { long = 1.18, off = 0.5, feet = FEET, aside = 2.4, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.duck = hill(t, 0, 0.16, 0.18, 0.34) * 0.8 + 0.45 * hill(t, 0.5, 0.7, 0.9, 1.3)
	own.heave = hill(t, 0.17, OFF, OFF + 0.05, 0.64)
	own.bow = 0
	own.glance = -0.9 * one.side * ease((t - 0.55) / 0.4)
	own.aloft = 2.6 * ease((t - 0.5) / 0.6) -- черепки всплывают выше игрока: уходит, не задев его
	if t > 0.6 and not one.hits.stomp then
		one.hits.stomp = true
		own.rattle = 1.6
		Kit.hit(one.body, 5 * one.body.s)
	end
	return "lie", 0.2
end }
local SPOT = V3(0, 0, 1.6)
function Bull.spot(one: any): CFrame -- стоит лицом вполоборота к быку
	return CF(one.side * (one.look.wide + 1.5), 0, SPOT.Z) * A(0, one.side * 0.9, 0)
end
function Bull.slide(one: any, t: number): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X, Z = -(one.look.wide + 1.5), SPOT.Z
	local yaw = -0.9
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local function foot(side: number): Vector3 -- куда встаёт
		return V3(X + 0.5 * side * cos(yaw), 0, Z - 0.5 * side * sin(yaw))
	end
	local r, l = foot(1), foot(-1)
	local S: { [string]: { any } } = {
		hip = { { 0, ride.hip }, { 0.14, v(0, y - 0.05, z) }, { 0.3, v(-0.15, y + 0.5, z - 0.05) }, { 0.44, v(-1.2, y + 1.45, z - 0.1) }, { 0.58, v(X * 0.72, y * 0.72, Z + 0.1) }, { FEET, v(X + 0.1, -0.2, Z) }, { 0.88, v(X, -0.85, Z) }, { 1.05, v(X, -0.1, Z) }, { 1.2, v(X, 0, Z) } },
		lean = { { 0, ride.lean }, { 0.16, V3(0.15, 0, 0) }, { 0.32, V3(0.55, -0.1, -0.1) }, { 0.46, V3(0.5, -0.4, -0.2) }, { 0.62, V3(0.1, -0.75, -0.05) }, { FEET, V3(0.05, yaw, 0) }, { 0.9, V3(0.4, yaw, 0) }, { 1.1, V3(0.02, yaw, 0) }, { 1.2, V3(0, yaw, 0) } },
		back = { { 0, ride.back }, { 0.14, V3(0.3, 0, 0) }, { 0.32, V3(0, 0, 0) }, { 0.5, V3(-0.15, 0, 0) }, { FEET, V3(0.1, 0, 0) }, { 0.9, V3(0.42, 0, 0) }, { 1.1, V3(-0.04, 0, 0) }, { 1.2, Vector3.zero } },
		look = { { 0, ride.look }, { 0.16, V3(0.3, -0.3, 0) }, { 0.45, V3(0.3, -0.5, 0) }, { FEET, V3(yaw, -0.35, 0) }, { 1.2, V3(yaw - 0.35, 0.15, 0) } },
		-- Правая через круп к левой, в воздухе обе врозь, на снег вместе.
		rf = { { 0, ride.rf }, { 0.16, v(1.9, h - 1.1 * k, z + 0.5) }, { 0.28, v(1.35, h + 0.35, z + 1.5) }, { 0.38, v(-0.2, h + 1.25, z + 1.9) }, { 0.5, v(-2, h + 0.1, z + 1.3) }, { 0.63, v(r.X + 0.35, h * 0.3, r.Z + 0.5) }, { FEET, v(r.X, 0, r.Z), hold = true }, { 1.2, v(r.X, 0, r.Z) } },
		lf = { { 0, ride.lf }, { 0.2, v(2.1, h - 1.7 * k, z + 0.1) }, { 0.4, v(2.9, h - 0.9 * k, z + 0.3) }, { 0.55, v(-l.X - 0.1, h * 0.5, l.Z) }, { FEET - 0.02, v(-l.X, 0, l.Z), hold = true }, { 1.2, v(-l.X, 0, l.Z) } },
		lt = { { 0, ride.lt }, { 0.4, V3(-0.2, 0.7, 0) }, { 0.62, V3(yaw, 0.5, 0) }, { FEET, V3(yaw, 0.05, 0) }, { 1.2, V3(yaw, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.35, V3(0.3, 0.9, 0) }, { 0.62, V3(-yaw, 0.5, 0) }, { FEET, V3(-yaw, 0.05, 0) }, { 1.2, V3(-yaw, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.42, V3(0.9, 0.3, -0.5) }, { 0.58, V3(1.35, 0.75, 0) }, { FEET, V3(1.2, 0.2, -0.3) }, { 0.9, V3(0.6, -0.9, -0.95) }, { 1.2, V3(0.35, -1.75, 0) } },
		rh = { { 0, ride.rh }, { 0.42, V3(1.1, 0.5, -0.2) }, { 0.58, V3(1.3, 0.95, 0) }, { FEET, V3(1.2, 0.3, -0.3) }, { 0.9, V3(0.6, -0.9, -0.95) }, { 1.2, V3(0.35, -1.75, 0) } },
	}
	local s = Stance.play(S, t, ride)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = 1 - ease((t - 0.36) / 0.12) }
	o.rh = { at = Kit.grip(b, 1):Lerp(Kit.grip(b, -1) + V3(0.5, -0.1, 0.1), ease(t / 0.2)), n = V3(0.3, 0.9, 0.1), w = 1 - ease((t - 0.3) / 0.12) }
	return s, o
end

return Bull :: Kit.Look
