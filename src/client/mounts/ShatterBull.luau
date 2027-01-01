--!strict
-- Бык-осколок. Характер: таран. Одной рукой держится за гриву, вторая над головой ловит равновесие. Главный миг: бык пятится, из снега встаёт глыба, он разгоняется и разбивает её лбом. Сам зверь всегда целый, пластины панциря только щёлкают.
-- Садятся по снегу: из сугроба встают две ступени, игрок взбегает по ним. Слезают с его помощью: бык поддаёт крупом, и седок слетает на ноги.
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
	height = 13, run = 36, nose = 13.3, zoom = 23.5, close = 0.8, swing = 1.1, bounce = 13, start = 0.72, turn = 0.64, spring = 0.9, room = 20, bye = true, fidget = true, print = 1.15, track = "hoof",
	lay = { { "TailA", "TailA2", 0.3 }, { "TailA2" }, { "TailBL", "TailBL2", 0.3 }, { "TailBL2" }, { "TailBR", "TailBR2", 0.3 }, { "TailBR2" }, { "TailCL" }, { "TailCR" } }, -- кисть хвоста ложится на снег, а не уходит в него
	tread = 0.27, early = 0.8, touch = 0.66,
	seat = V3(0, 11.65, 3.9), grip = { V3(0.55, 14.7, 1.3), V3(0.5, 14, 1.7) }, wide = 3.3, hang = V3(2.5, -1.15, -0.35),
	pad = { { -1, 12.30, 2.00, 0.75 }, { -0.5, 11.83, 2.00, 0.60 }, { 0, 12.32, 2.00, 1.00 }, { 0.5, 11.16, 2.00, 0.35 }, { 1, 11.96, 2.00, 0.00 }, { -1, 11.82, 2.30, 0.61 }, { -0.5, 12.07, 2.30, 0.00 }, { 0, 10.90, 2.30, 0.31 }, { 0.5, 12.07, 2.30, 0.00 }, { 1, 11.79, 2.30, 0.00 }, { -1, 11.73, 2.60, 0.00 }, { -0.5, 10.88, 2.60, 0.32 }, { 0, 10.84, 2.60, 0.27 }, { 0.5, 11.02, 2.60, 0.27 }, { 1, 11.72, 2.60, 0.00 }, { -1, 11.66, 2.90, 0.00 }, { -0.5, 10.59, 2.90, 0.22 }, { 0, 10.77, 2.90, 0.23 }, { 0.5, 10.96, 2.90, 0.23 }, { 1, 11.65, 2.90, 0.00 }, { -1, 11.59, 3.20, 0.00 }, { -0.5, 10.52, 3.20, 0.18 }, { 0, 10.71, 3.20, 0.19 }, { 0.5, 10.89, 3.20, 0.19 }, { 1, 11.58, 3.20, 0.00 }, { -1, 11.14, 3.50, 0.00 }, { -0.5, 10.46, 3.50, 0.14 }, { 0, 10.64, 3.50, 0.15 }, { 0.5, 10.83, 3.50, 0.15 }, { 1, 11.29, 3.50, 0.00 }, { -1, 10.21, 3.80, 0.10 }, { -0.5, 10.39, 3.80, 0.10 }, { 0, 10.58, 3.80, 0.11 }, { 0.5, 10.76, 3.80, 0.11 }, { 1, 10.81, 3.80, 0.04 }, { -1, 10.14, 4.10, 0.06 }, { -0.5, 10.33, 4.10, 0.06 }, { 0, 10.51, 4.10, 0.06 }, { 0.5, 10.70, 4.10, 0.07 }, { 1, 10.75, 4.10, 0.02 }, { -1, 10.07, 4.40, 0.02 }, { -0.5, 10.26, 4.40, 0.02 }, { 0, 10.45, 4.40, 0.02 }, { 0.5, 10.63, 4.40, 0.03 }, { 1, 10.69, 4.40, 0.00 }, { -1, 10.68, 4.70, 0.00 }, { -0.5, 10.76, 4.70, 0.00 }, { 0, 10.76, 4.70, 0.00 }, { 0.5, 10.76, 4.70, 0.00 }, { 1, 10.64, 4.70, 0.00 }, { -1, 10.72, 5.00, 0.00 }, { -0.5, 10.60, 5.00, 0.00 }, { 0, 10.75, 5.00, 0.00 }, { 0.5, 10.80, 5.00, 0.00 }, { 1, 10.61, 5.00, 0.00 } },
	legs = { LegFL = { tip = 1.7, heel = 0.4 }, LegFR = { tip = 1.7, heel = 0.4 }, LegBL = { tip = 1.96, heel = 0.14 }, LegBR = { tip = 1.96, heel = 0.14 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.42 + 0.082 * v end, duty = 0.64, high = { F = 1.1, B = 0.85 }, curl = { F = 0.65, B = 0.44 }, off = { LegBL = 0, LegFL = 0.23, LegBR = 0.5, LegFR = 0.73 }, hit = 0.4 } },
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
	o.pitch = keys({ { 0, 0.11 - fast * 0.13 }, { 0.2, 0.17 - fast * 0.13 }, { 0.56, -0.34 * k }, { 0.72, -0.3 * k }, { 1, -0.05 } }, u)
	o.y = keys({ { 0, -0.62 + fast * 0.5 }, { 0.2, -0.4 + fast * 0.2 }, { 0.6, 0 }, { 1, -0.2 } }, u)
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
-- Осколки. Туша всегда целая: на ходу приоткрываются только пластины панциря, а четыре висячих черепка служат ступенями.
---------------------------------------------------------------------------
-- Кого из кусков открывает волна на галопе: у холки первой, у крупа последней. Круп открывается назад: рядом колени седока.
local PLATES: { { any } } = {
	{ "ShHump", V3(0, 1.5, -1.1), V3(-0.45, 0, 0), 0.3 },
	{ "ShHumpL", V3(-1.7, 0.7, -0.2), V3(0, 0, 0.5), 0.42 }, { "ShHumpR", V3(1.7, 0.7, -0.2), V3(0, 0, -0.5), 0.42 },
	{ "ShRumpL", V3(-0.8, 0.6, 1.4), V3(0.35, 0, 0.15), 0.6 }, { "ShRumpR", V3(0.8, 0.6, 1.4), V3(0.35, 0, -0.15), 0.6 },
}
local ASIDE, AHEAD = V3(0.8, -3.4, 5), V3(0.3, 0.8, -3.4) -- нижние осколки висят у крупа, верхние у гривы: седок между ними виден сбоку
local FLOATS: { { any } } = { { "FloatAL", AHEAD }, { "FloatAR", AHEAD * V3(-1, 1, 1) }, { "FloatBL", ASIDE }, { "FloatBR", ASIDE * V3(-1, 1, 1) } }
-- Осколок плашмя: середина пластины, её лицо и длинная сторона в осях кости. Так он становится ступенью.
local function flat(middle: Vector3, face: Vector3, long: Vector3): CFrame
	local z = (long - face * long:Dot(face)).Unit
	return CFrame.fromMatrix(middle, face:Cross(z), face, z)
end
local STEP: { [string]: CFrame } = {}
for name, q in { FloatB = { V3(1.15, -0.25, 0.72), V3(0.78, 0.12, 0.61), V3(-0.08, 0.99, -0.1) }, FloatA = { V3(0.92, 0.99, -0.28), V3(0.64, 0.27, 0.72), V3(-0.19, 0.96, -0.19) } } :: { [string]: { Vector3 } } do
	for side, x in { L = -1, R = 1 } :: { [string]: number } do
		local m = V3(x, 1, 1)
		STEP[name .. side] = flat(q[1] * m, (q[2] * m).Unit, q[3] * m)
	end
end
-- Пластина у чьей-то ноги: место, насколько уже пришла, какой дугой летит. Верх пластины в точке at.
type Deck = { at: CFrame, w: number, way: Vector3 }
local THICK = { A = 0.33, B = 0.24 }

-- Трещины на снегу: звезда растёт от копыта и гаснет.
local MARKS = 9
local function crack(b: any, at: Vector3, yaw: number, size: number, tools: any)
	local marks = b.marks
	if not marks then
		marks = { props = {}, list = {}, next = 0 }
		b.marks = marks
	end
	local n = marks.next % MARKS + 1
	marks.next = n
	local c = marks.list[n]
	if not c then
		local p: BasePart = tools.thing(marks, "crack" .. n, "lake_crack", V3(0.1, 0.05, 0.1), CF(at), Color3.fromHex(if n % 2 == 0 then "1FC8FF" else "2F62FF"))
		p.Material, p.CastShadow = Enum.Material.Neon, false
		local shell = p.Parent
		if shell and b.rig.model then
			shell.Parent = b.rig.model -- уйдёт вместе с быком
		end
		c = { p = p }
		marks.list[n] = c
	end
	c.age, c.size, c.at = 0, size, CF(at + V3(0, 0.04 + 0.004 * n, 0)) * A(0, yaw + n * 1.7, 0)
	c.p.CFrame = c.at
end
local LIFE = 0.95
local function fade(b: any, dt: number)
	for _, c in b.marks.list do
		if c.age < LIFE then
			c.age += dt
			local k = ease(c.age / 0.07)
			local far = c.size * k * (1 + 0.18 * clamp(c.age / LIFE, 0, 1))
			c.p.Size = V3(far, 0.05, far)
			c.p.Transparency = if c.age >= LIFE then 1 else clamp((c.age - 0.3) / (LIFE - 0.3), 0, 1)
		end
	end
end

local LONG = 3.9
local BACK = 5 -- на сколько отходит для разбега, studs: удар приходится туда, где стоял
local HIT = 2.3 -- врезался
local SHUT = { 0.62, 0.74, 0.86, 0.98, 1.1 } -- через сколько после удара захлопнулась каждая пластина
function Bull.plant(b: any, _: CFrame)
	local s, dt, own, nodes = b.s, b.dt, b.own, b.rig.nodes
	local t = b.t
	own.rattle = (own.rattle or 0) * exp(-dt * 13)
	local live: { [string]: any } = b.bits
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
	-- Панцирь: звякает от каждого копыта, на галопе расходится и смыкается волной от холки к крупу, и под ним светит.
	local wide = ease(b.w.gallop or 0)
	local clap = if b.state == "trick" then (own.trick or 0) * LONG - HIT else 0
	for k, q in PLATES do
		local w = (0.5 + 0.5 * wave(b.phase, q[4])) ^ 2.5 * wide
		local pop = if k == 1 then own.pop or 0 else 0
		if clap > 0 then -- удар тарана распахнул все разом
			pop = hill(clap, 0, 0.06, SHUT[k] - 0.11, SHUT[k])
		end
		local gap = 1.15 * w + 0.13 * own.rattle + 1.1 * pop
		local turn: Vector3 = q[3] * (w + 0.09 * own.rattle * sin(t * 50 + k) + pop)
		nodes[b.index[q[1]]].rot = CF(q[2] * gap * s) * A(turn.X, turn.Y, turn.Z)
	end
	-- Висячие осколки за быком поспевают с опозданием и покачиваются; кто-то из них может лежать ступенью.
	local upper: CFrame = b.chest
	local deck: { [string]: Deck } = own.deck or {}
	if not own.fresh then -- посадка или сход кончились, а осколок ещё не дома: долетает сам
		for _, d in deck do
			d.w = max(0, d.w - dt / 0.45)
		end
	end
	own.fresh = false
	for k, q in FLOATS do
		local name: string = q[1]
		local hole = b.homes[name] - b.homes.Chest
		local calm = upper * CF(hole + q[2] * s) * CF(0, 0.3 * s * sin(t * 1.3 + 1.7 * k) + (own.aloft or 0) - 6 * sunk * s, 0)
		local p = calm.Position
		local held: Vector3 = if live[name] then (live[name] :: Vector3):Lerp(p, 1 - exp(-dt * 13)) else p
		live[name] = held
		local hover = CF(held) * calm.Rotation * A(0.07 * sin(t * 0.9 + k), 0.06 * sin(t * 0.7 + 2 * k), 0.07 * sin(t * 1.1 + 3 * k))
		local d = deck[name]
		if d and d.w > 0 then
			local m = STEP[name]
			local w = ease(d.w)
			hover = hover:Lerp(d.at * CF(0, -(THICK :: any)[string.sub(name, 6, 6)], 0) * (CF(m.Position * s) * m.Rotation):Inverse(), w) + d.way * sin(pi * w)
		end
		nodes[b.index[name]].rot = (upper * CF(hole)):Inverse() * hover
	end
	if b.marks then
		fade(b, dt)
	end
end

local CLOD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 0.75, life = 0.7, speed = 25, spread = 22, gravity = 70 }
local HOP: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.5, life = 0.45, speed = 11, spread = 16, gravity = 60 }
local CLOUD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("CFE4F7"), size = 3, life = 0.75, speed = 15, smoke = true, spread = 60, gravity = 16 }
local STEAM: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("E8F2FF"), size = 1.1, life = 0.6, speed = 11, smoke = true, spread = 14, gravity = -3 }
local GLEAM: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("1FC8FF"), size = 0.6, life = 0.55, speed = 26, spread = 180, gravity = 24 }
local CHIP: Make.Burst = { color = Color3.fromHex("FFF3E2"), color2 = Color3.fromHex("1D3FD0"), size = 0.7, life = 0.8, speed = 30, spread = 180, gravity = 55 }
local DING: Make.Burst = { color = Color3.fromHex("FFF3E2"), color2 = Color3.fromHex("FFB72B"), size = 0.4, life = 0.35, speed = 12, spread = 180, gravity = 20 }
local SPARK: Make.Burst = { color = Color3.fromHex("D2FBFF"), color2 = Color3.fromHex("1FC8FF"), size = 0.45, life = 0.5, speed = 13, spread = 50, gravity = 25, glow = 1 }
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
-- Тяжёлый: снег под копытом трескается синим, из-под него летят комья, пластины звякают.
function Bull.footfall(b: any, name: string, at: Vector3, power: number, tools: any)
	local fast = clamp(b.info.speed / Bull.run, 0, 1)
	b.own.rattle = max(b.own.rattle or 0, 0.35 + 0.65 * fast * power)
	if fast > 0.35 then
		local side = if string.sub(name, 5, 5) == "R" then 1 else -1
		local front = string.sub(name, 4, 4) == "F"
		local from = CF(at) * A(0, b.yaw, 0)
		crack(b, at, b.yaw, (if front then 3.1 else 2.3) + 1.9 * fast, tools)
		if front then
			Fx.burst(from * CF(0.7 * side, 0.1, 0) * A(-0.3, 0, -0.9 * side), math.ceil(4 + 5 * fast), CLOD)
			Fx.burst(from, 4, SPARK)
			tools.hear(at, "land", 0.62, 0.08 + 0.2 * fast)
			tools.hear(at, "tok", if side > 0 then 1.25 else 1.1, 0.16 * fast)
		else
			Fx.burst(from * CF(0, 0.2, 0.4) * A(0.8, 0, 0), math.ceil(3 + 6 * fast), CLOD) -- задние швыряют снег назад
		end
	end
end
function Bull.thud(one: any, power: number, tools: any)
	local base: CFrame = one.at
	one.body.own.rattle = 1.6
	crack(one.body, (base * CF(0, 0, -0.6)).Position, one.body.yaw, 7 + 3 * power, tools)
	ring(base, 4, 8, 4, HOP)
	ring(base * CF(0, 0, -2), 2.4, 6, 3, CLOD)
	ring(base, 2.6, 6, 2, SPARK)
	tools.hear(base.Position, "bo_fall", 1.15, 0.35 * power)
	tools.hear(base.Position, "tok", 1.2, 0.5 * power)
	tools.hear(base.Position, "tok", 1.6, 0.35 * power)
	if one.own then
		Fx.shake(0.3 * power)
	end
end

---------------------------------------------------------------------------
-- Трюк: таран. Пятится, а впереди вспухает снежная глыба; роет, бросается на неё в два маха и разносит. Панцирь от удара распахивается и захлопывается по пластине
---------------------------------------------------------------------------
-- Где туша вдоль дороги, studs: назад шагом, осел, бросок, упёрся.
local SHIFT = { { 0.1, 0 }, { 0.4, 1 }, { 0.68, 2.6 }, { 0.96, 4.2 }, { 1.24, BACK }, { 1.66, BACK + 0.45 }, { 1.78, BACK }, { 2, 2.9 }, { 2.16, 1.3 }, { HIT, -0.3, hold = true }, { HIT + 0.14, 0.45 }, { HIT + 0.5, 0, hold = true } }
local HOPS = { { 1.74, 0 }, { 1.9, 0.5 }, { 2.03, 0.1 }, { 2.12, 0.08 }, { 2.21, 0.45 }, { HIT, 0.15 }, { HIT + 0.1, 0, hold = true } }
local LEAN = { { 0, 0 }, { 0.3, -0.02 }, { 1.24, 0.01 }, { 1.64, 0.06 }, { 1.84, 0.17 }, { 2, -0.04 }, { 2.1, -0.09 }, { 2.22, 0.12 }, { HIT, 0.02 }, { HIT + 0.09, -0.17 }, { HIT + 0.36, 0.1 }, { HIT + 0.62, -0.02 }, { HIT + 0.85, 0 } }
local BOW = { { 0, 0 }, { 0.25, 0.14 }, { 0.9, -0.15 }, { 1.3, -0.5 }, { 1.68, -0.54 }, { 1.84, 0.05 }, { 2.02, -0.25 }, { 2.16, -0.62 }, { HIT, -0.74 }, { HIT + 0.16, -0.4 }, { HIT + 0.42, 0.34 }, { HIT + 0.8, 0.12 }, { 3.2, -0.2 }, { 3.42, 0.3 }, { 3.68, 0.22 }, { LONG, 0 } }
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	rest(o, p, i)
	local calm = 1 - hill(t, 0, 0.3, LONG - 0.5, LONG)
	local gather = hill(t, 1.5, 1.68, 1.72, 1.86) + 0.5 * hill(t, 2.02, 2.1, 2.12, 2.22)
	local sink = hill(t, HIT, HIT + 0.1, HIT + 0.14, HIT + 0.45)
	local step = hill(t, 0.1, 0.3, 1.05, 1.24)
	o.x, o.roll, o.look, o.tilt = o.x * calm + 0.22 * step * sin((t - 0.14) * 5.6), o.roll * calm - 0.035 * step * sin((t - 0.14) * 5.6), o.look * calm, o.tilt * calm
	o.y += -0.85 * gather - 0.6 * sink - 0.1 * step
	o.pitch += keys(LEAN, t)
	o.neck += keys(BOW, t)
	o.nose += 0.75 * (keys(BOW, t) :: number)
	o.arch = 0.1 * gather - 0.06 * hill(t, 1.74, 1.88, 1.92, 2.04) - 0.05 * hill(t, 2.14, 2.22, HIT, HIT + 0.1)
	o.tilt += 0.24 * hill(t, 3.06, 3.14, 3.34, 3.52) * sin((t - 3.06) * 19) -- встряхнул головой: стоит ли панцирь
	o.jaw = 0.05 + 0.4 * hill(t, 3.3, 3.42, 3.6, 3.8)
	o.swell = 0.3 * gather
	mane(o, 0.35 * calm + 0.65 * hill(t, 1.74, 1.9, HIT, HIT + 0.3), 0.14, i.t * 7)
	tail(o, 1.1 - 0.7 * hill(t, 1.7, 1.9, HIT, HIT + 0.35) - 0.3 * hill(t, 3.1, 3.4, 3.6, 3.85), 1, 0.7, 0.35, i.t * 2.4)
end
-- Копыта стоят на снегу там, куда встали, а туша проходит над ними. Пятится накрест, как все тяжёлые: задняя с чужой передней. Шаги: с какой секунды стоит, до какой, насколько позади дома.
local WALK: { [string]: { { number } } } = {
	LegBR = { { -1, 0.14, 0 }, { 0.38, 0.7, 2.4 }, { 0.94, 1.84, BACK }, { 2.07, 2.19, 1.7 }, { 2.38, 9, 0 } },
	LegFL = { { -1, 0.18, 0 }, { 0.42, 0.74, 2.4 }, { 0.98, 1.75, BACK }, { 1.99, 2.11, 2.3 }, { 2.27, 9, 0 } },
	LegBL = { { -1, 0.42, 0 }, { 0.66, 0.98, 4.1 }, { 1.2, 1.87, BACK }, { 2.1, 2.22, 1.5 }, { 2.41, 9, 0 } },
	LegFR = { { -1, 0.46, 0 }, { 0.7, 1.02, 4.1 }, { 1.24, 1.78, BACK }, { 2.02, 2.14, 2.1 }, { 2.29, 9, 0 } },
}
function Bull.finish(o: any, b: any, dt: number)
	local own, s = b.own, b.s
	local on = b.state == "trick"
	local t = (own.trick or 0) * LONG
	-- Оборвали посреди трюка: доезжает на место сам, без рывка.
	own.slide = if on then keys(SHIFT, t) else (own.slide or 0) - clamp(own.slide or 0, -14 * dt, 14 * dt)
	own.float = if on then keys(HOPS, t) else max(0, (own.float or 0) - 9 * dt)
	-- Щёлкает пластиной раз в 13 с, пока стоит. Встал посреди щелчка (так кончался сход) пропускает его: иначе пластина распахнулась бы за кадр.
	local click = (b.t + 3.5) % 13
	own.click = b.state == "idle" and (own.click or click < 0.1 or click > 1.06)
	own.pop = max(if own.click then hill(click, 0.1, 0.36, 0.8, 1.06) else 0, (own.pop or 0) - 5 * dt) -- позвали посреди щелчка: закрывается, а не пропадает
	if not on and own.slide == 0 and own.float <= 0 then
		return
	end
	o.z = (o.z or 0) + own.slide / s
	o.y = (o.y or 0) + own.float / s
	if not on or t < 0.05 or t > HIT + 0.5 then
		return
	end
	local hinge = b.homes.Chest
	local pitch = (o.pitch or 0) + (o.arch or 0) / 2
	local body = CF((o.x or 0) * s, (o.y or 0) * s + b.bob, (o.z or 0) * s) * CF(hinge) * A(b.tilt, 0, 0) * A(pitch - b.bob * 0.04, (o.yaw or 0) - (o.bend or 0) * 0.4, o.roll or 0) * CF(-hinge)
	local paw = if (own.view or 1) > 0 then "LegFR" else "LegFL"
	for _, l in b.legs do
		local p: Vector3, lift, curl = nil :: any, 0, 0
		local list = WALK[l.name]
		local spot = V3(l.a.X, 0, l.a.Z)
		for n, w in list do
			if t <= w[2] then
				local before = list[n - 1]
				if not before or t >= w[1] then
					p = spot + V3(0, 0, w[3])
				else -- вынос между следами: в броске подбирает высоко, пятясь едва отрывает
					local v = (t - before[2]) / (w[1] - before[2])
					local high = if t > 1.7 then 1 else 0.55
					p = (spot + V3(0, 0, before[3])):Lerp(spot + V3(0, 0, w[3]), ease(v))
					lift, curl = (if l.front then 1.25 else 0.9) * high * sin(pi * v) ^ 0.8, (if l.front then 1.3 else 1) * high * sin(pi * v)
				end
				break
			end
		end
		if l.name == paw and t > 1.24 and t < 1.76 then -- роет: вынес, врезал, выгреб под себя
			local w, k = (t - 1.26) * TAU / 0.25, hill(t, 1.24, 1.32, 1.64, 1.74)
			p += V3(0, 0, -0.25 - 0.45 * cos(w)) * k
			lift, curl = (0.1 + 0.4 * max(0, sin(w))) * k, (0.2 + 0.5 * max(0, sin(w))) * k
		end
		local goal = body:Inverse() * (p + V3(0, l.a.Y + lift, 0))
		local off = (goal - l.a) / s
		o["f" .. l.key] = 1
		o[l.key] = V3(off.X * l.side, off.Y, off.Z)
		o["c" .. l.key] = curl + pitch * (1 - min(1, curl))
	end
end
Bull.trick = { long = LONG, sound = (HIT + 0.02) / LONG, event = "big" }

-- Глыба: снежные комья встают из снега впереди, от удара разлетаются веером вперёд.
local WALL: { { any } } = {
	{ V3(-2.5, 1.2, 0.3), V3(3.4, 3, 3), 0 }, { V3(0.2, 1.4, 0), V3(3.8, 3.4, 3.2), 0.03 }, { V3(2.7, 1.1, 0.4), V3(3.2, 2.9, 2.9), 0.06 },
	{ V3(-1.4, 3.3, 0.1), V3(3, 2.8, 2.7), 0.1 }, { V3(1.5, 3.4, 0.2), V3(2.9, 2.7, 2.6), 0.13 }, { V3(0.1, 5, 0.2), V3(2.3, 2.2, 2.1), 0.17 },
}
local PALE: { Color3 } = { Color3.fromHex("FFFFFF"), Color3.fromHex("DCEBFB"), Color3.fromHex("C4DCF6") }
local BLOCK, RISE = -6.4, 0.5 -- где встаёт и с какой секунды: он к этому мигу уже отступил
function Bull.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local late = t - 0.05 -- тело седока опаздывает за быком
	local run = hill(late, 1.74, 1.9, HIT, HIT + 0.08)
	local jolt, recoil = hill(late, HIT, HIT + 0.09, HIT + 0.14, HIT + 0.38), hill(late, HIT + 0.16, HIT + 0.42, HIT + 0.55, HIT + 0.95)
	local glad = hill(t, 3, 3.25, 3.6, LONG - 0.04)
	local wary = hill(t, 0.4, 0.8, 1.6, 1.85) -- глыба растёт: подаётся вперёд, не сводя с неё глаз
	s.back += V3(-0.1 * hill(t, 0.1, 0.35, 0.9, 1.2) + 0.16 * wary + 0.36 * run + 0.42 * jolt - 0.34 * recoil - 0.12 * glad, 0, 0)
	s.lean += V3(0.06 * wary + 0.16 * run + 0.2 * jolt - 0.16 * recoil, 0, 0)
	s.look += V3(0, 0.12 * wary - 0.1 * run + 0.25 * recoil + 0.25 * glad, 0)
	for side = -1, 1, 2 do -- на ударе ноги уносит вперёд
		local w, key = s :: any, if side < 0 then "lf" else "rf"
		w[key] += V3(0, 0.1 * recoil, 0.3 * run - 0.5 * jolt - 0.32 * recoil)
	end
	-- Правая: на разбеге над головой, в конце машет.
	local up = hill(t, 1.5, 1.8, HIT - 0.04, HIT + 0.1)
	hands.rh = { free = max(up, glad) }
	s.rh = s.rh:Lerp(V3(0.5, 1.75, 0.25 - 0.3 * run), up):Lerp(V3(0.55 + 0.3 * sin(t * 11), 1.85, -0.15 + 0.3 * cos(t * 11)), glad)
	Saddle.rest(one, s, 0.18 * jolt)
	-- Глыба.
	for n, q in WALL do
		local key = "block" .. n
		local start: number = RISE + 2 * q[3]
		if t > start and t < HIT + 0.95 then
			local grow = ease((t - start) / 0.36)
			local at: Vector3 = q[1]
			local p = V3(at.X + 0.06 * sin(t * 60 + n) * (1 - grow), at.Y * grow - 1.6 * (1 - grow), BLOCK + at.Z)
			local k, turn = 1, n * 1.3
			local after = t - HIT
			if after > 0 then
				local away = V3(at.X * 3.2 + 2 * sin(n * 2.4), 6 + 2.2 * at.Y, -15 - 3 * (n % 3))
				p += away * after - V3(0, 22 * after * after, 0)
				k = 1 - ease((after - 0.45) / 0.45)
				turn += after * 7
			end
			if k > 0.03 then
				tools.lump(one, key, (q[2] :: Vector3) * k * (0.4 + 0.6 * grow), base * CF(p) * A(turn * 0.6, turn, 0), PALE[n % 3 + 1])
			else
				tools.bare(one, key)
			end
		end
	end
	-- События.
	local list = b.own
	if u < 0.03 then
		list.lit = 0
	end
	local n = 0
	local function on(second: number, run2: () -> ())
		n += 1
		if t >= second and list.lit == n - 1 then
			list.lit = n
			run2()
		end
	end
	local hoof = base * CF(0.6 * (b.own.view or 1), 0, BACK - 1.5)
	on(RISE, function()
		Fx.burst(base * CF(0, 0.3, BLOCK), 12, CLOUD)
		tools.hear(base.Position, "bo_fall", 1.5, 0.3)
	end)
	on(1.3, function()
		snort(b, base * CF(0, 0, BACK))
		Sound.voice(b.rig.id, "puff", base.Position, 1)
	end)
	on(1.42, function()
		crack(b, hoof.Position, b.yaw, 3, tools)
		Fx.burst(hoof * A(0.9, 0, 0), 9, CLOD)
		tools.hear(base.Position, "land", 0.8, 0.3)
	end)
	on(1.67, function()
		crack(b, hoof.Position, b.yaw, 4.6, tools)
		Fx.burst(hoof * A(0.9, 0, 0), 12, CLOD)
		tools.hear(base.Position, "land", 0.7, 0.45)
		b.own.rattle = 1.4
	end)
	on(1.84, function()
		ring(base * CF(0, 0, BACK + 2), 1.4, 6, 4, CLOD)
		crack(b, (base * CF(0, 0, BACK + 2)).Position, b.yaw, 5, tools)
		tools.hear(base.Position, "land", 0.6, 0.6)
	end)
	on(2, function()
		Kit.hit(b, 4 * b.s)
		b.own.rattle = 1.6
		crack(b, (base * CF(0, 0, 1.4)).Position, b.yaw, 5, tools)
		ring(base * CF(0, 0, 1.4), 1.2, 6, 3, CLOD)
		tools.hear(base.Position, "land", 0.65, 0.6)
	end)
	on(HIT, function()
		local front = base * CF(0, 2.6, BLOCK + 1.2)
		Kit.hit(b, 6 * b.s)
		Fx.burst(front, 30, CLOD)
		Fx.burst(front * A(-pi / 2, 0, 0), 16, CLOUD)
		Fx.burst(front * CF(0, 0, 3), 24, GLEAM)
		crack(b, (base * CF(0, 0, BLOCK + 2)).Position, b.yaw, 13, tools)
		tools.hear(base.Position, "bo_fall", 0.8, 1)
		tools.hear(base.Position, "glass", 0.75, 0.7)
		if one.own then
			Fx.shake(0.9)
		end
	end)
	for k, late2 in SHUT do -- щёлк, щёлк, щёлк: каждый выше прежнего
		on(HIT + late2, function()
			b.own.rattle = 0.5
			Fx.burst(base * Kit.bone(b, PLATES[k][1]), 6, DING)
			tools.hear(base.Position, "tok", 0.9 + 0.14 * k, if k == #SHUT then 1 else 0.7)
		end)
	end
	on(3.5, function()
		snort(b, base)
		Sound.voice(b.rig.id, "call", base.Position, 0.9)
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
-- Посадка: бык приседает, и из снега одна за другой выпирают глыбы, ступенька под каждую ногу. Последняя подкидывает в седло
---------------------------------------------------------------------------
local START = V3(-9, 0, 6.7) -- где стоит игрок, в осях быка
-- Где верх ступени, когда наступил, когда нога ушла.
local RUNG: { { any } } = {
	{ V3(-6.7, 1.6, 5.2), 0.2, 0.46 },
	{ V3(-5.35, 3.2, 3.7), 0.42, 0.69 },
	{ V3(-4.2, 4.7, 1.4), 0.64, 0.94 },
	{ V3(-3.8, 6.1, 4.1), 0.79, 1 },
}
local SEAT = 1.14 -- в счёте ключей, а на деле дольше: спина высоко, ступени выше
local SAT = 1.34
local function clock(t: number): number
	return if t < SAT then t * SEAT / SAT else t - SAT + SEAT
end
local function springy(t: number): number -- ступень просела под весом и отпружинила
	return if t <= 0 then 0 else 0.24 * exp(-t * 6) * sin(min(t * 13, 40))
end
-- Верх ступени в этот миг: просела под весом, а последняя подбрасывает.
local function rung(n: number, t: number): Vector3
	local q = RUNG[n]
	local p: Vector3 = q[1]
	if n == 4 then
		return p + V3(0.15, 1.5, -0.15) * ease((t - q[2]) / 0.13)
	end
	return p - V3(0, springy(t - q[2]), 0)
end
local KNEEL = 1.7 -- насколько присел под седока
local function stairs(one: any, t: number, tools: any) -- столб с плоской шапкой: вырос, подержал, осыпался
	for n, q in RUNG do
		local up = ease((t - q[2] + 0.24) / 0.2) * (1 - ease((t - q[3]) / 0.18))
		local body, cap = "stair" .. n, "step" .. n
		if up > 0.01 then
			local top = rung(n, t)
			local high = top.Y + 1
			local at = one.at * CF(top.X, top.Y - (1 - up) * (top.Y + 0.8), top.Z) * A(0, 0.9 * n, 0)
			tools.lump(one, body, V3(2 + 0.12 * high, high * 1.15, 2 + 0.12 * high), at * CF(0, -0.35 - high / 2, 0), PALE[2])
			tools.lump(one, cap, V3(2.5, 0.8, 2.3), at * CF(0, -0.36, 0), PALE[1])
		elseif t > q[3] then
			tools.bare(one, body)
			tools.bare(one, cap)
		end
	end
end
function Bull.berth(one: any): CFrame
	one.body.own.sunk = if one.phase == "come" and one.hits.dig then 1 - ease((one.t - 0.44) / 0.22) else 0 -- лежит под снегом целиком, рога и черепки прижаты
	return (CF(START) * A(0, -pi / 2 + 0.45, 0)):Inverse()
end
function Bull.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local own = one.body.own
	own.heave, own.duck, own.bow, own.aloft = 0, KNEEL, 1, 2.6 * ease(1 - left / 0.6) -- висячие осколки уходят вверх, с дороги
	local s, how = Saddle.call(one, t, left, at)
	local see = ease(1 - left / 0.5)
	s.look += V3(0, -0.3 * see, 0) -- смотрит под ноги: там сейчас вспухнет снег
	s.back += V3(0.1 * see, 0, 0)
	how.reach = 0
	return s, how
end
Bull.board = { long = 2.1, view = 1, root = 0.7, free = 1.38, sat = SAT, weight = 8, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	t = clock(t)
	own.glance = one.side * 0.3 * hill(t, 0, 0.2, 0.8, 1.1)
	own.bow = 1 - ease((t - 0.85) / 0.35) -- голова опущена: рога не заслоняют игрока, потом вскидывает
	own.heave, own.duck = 0, KNEEL - (KNEEL - 0.4) * ease((t - 0.84) / 0.3) -- поднимается навстречу седоку и подхватывает его
	own.aloft = 2.6 * (1 - ease((t - SEAT) / 0.5))
	for n, q in RUNG do
		if t > q[2] - 0.2 and not one.hits["rise" .. n] then
			one.hits["rise" .. n] = true
			Fx.burst(one.at * CF(q[1] * V3(1, 0, 1)), 8, CLOD)
		end
		if t > q[2] and not one.hits["rung" .. n] then
			one.hits["rung" .. n] = true
			Fx.burst(one.at * CF(rung(n, t)), 5, HOP)
			Sound.play("step", 0.9 + 0.08 * n, if one.own then 0.9 else 0.3)
		end
	end
	return if t < SEAT + 0.03 then "lie" else nil, if t < SEAT + 0.03 then 0.3 else 0.36
end }
function Bull.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	t = clock(t)
	stairs(one, t, tools)
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local p1, p2, p3, p4 = rung(1, t), rung(2, t), rung(3, t), rung(4, t)
	local X, Z = START.X, START.Z
	local yaw = -pi / 2 + 0.45
	local S: { [string]: { any } } = {
		hip = { { 0, v(X, 0, Z) }, { 0.1, v(X + 0.15, -0.14, Z - 0.05) }, { 0.2, v(X + 0.5, 0.15, Z - 0.3) }, { 0.32, v(p1.X + 0.1, p1.Y - 0.05, p1.Z - 0.1) }, { 0.42, v(p2.X - 0.35, p2.Y - 0.7, p2.Z + 0.45) }, { 0.54, v(p2.X + 0.05, p2.Y - 0.05, p2.Z - 0.1) }, { 0.64, v(p3.X - 0.3, p3.Y - 0.65, p3.Z + 0.5) }, { 0.78, v(p3.X + 0.3, p3.Y - 0.1, p3.Z) }, { 0.9, v(-2.1, y + 1.05, z + 0.2) }, { 1.02, v(-0.65, y + 0.95, z + 0.05) }, { SEAT, v(0, y, z), hold = true }, { 1.3, ride.hip } },
		lean = { { 0, V3(0, yaw, 0) }, { 0.12, V3(0.16, yaw, 0) }, { 0.32, V3(0.12, yaw + 0.3, 0) }, { 0.6, V3(0.14, -0.55, 0) }, { 0.8, V3(0.22, -0.3, 0.05) }, { 0.93, V3(0.3, -0.1, 0.12) }, { SEAT, V3(0.05, 0, 0) }, { 1.3, ride.lean } },
		back = { { 0, Vector3.zero }, { 0.2, V3(0.14, 0.12, 0) }, { 0.42, V3(0.14, -0.12, 0) }, { 0.64, V3(0.16, 0.12, 0) }, { 0.86, V3(-0.08, 0, 0) }, { 1, V3(0.1, 0, 0) }, { SEAT + 0.1, V3(0.46, 0, 0) }, { SEAT + 0.3, V3(-0.2, 0, 0) }, { 1.6, ride.back } },
		look = { { 0, V3(yaw + 0.1, -0.35, 0) }, { 0.3, V3(-0.9, -0.35, 0) }, { 0.6, V3(-0.5, -0.3, 0) }, { 0.9, V3(-0.1, 0.1, 0) }, { SEAT + 0.06, V3(0, -0.3, 0) }, { SEAT + 0.3, V3(0, 0.2, 0) }, { 1.6, ride.look } },
		-- Левая, правая, левая; правую снизу подбрасывает последний осколок, и она летит через круп.
		lf = { { 0, v(-X + 0.45, 0, Z - 0.1), hold = true }, { 0.05, v(-X + 0.45, 0, Z - 0.1) }, { 0.13, v(-p1.X + 0.4, 1.5, Z - 0.25) }, { 0.2, v(-p1.X + 0.2, p1.Y, p1.Z), hold = true }, { 0.45, v(-p1.X + 0.2, p1.Y, p1.Z), hold = true }, { 0.55, v(-p2.X + 0.55, p3.Y + 0.3, p2.Z + 0.1) }, { 0.64, v(-p3.X + 0.12, p3.Y, p3.Z), hold = true }, { 0.9, v(-p3.X + 0.12, p3.Y, p3.Z), hold = true }, { 1.04, v(ride.lf.X * k + 0.5, h - 1.5 * k, z + 0.1) }, { 1.26, ride.lf } },
		rf = { { 0, v(X + 0.3, 0, Z + 0.4), hold = true }, { 0.23, v(X + 0.3, 0, Z + 0.4), hold = true }, { 0.33, v(p1.X + 0.5, p2.Y + 0.3, p1.Z + 0.1) }, { 0.42, v(p2.X + 0.2, p2.Y, p2.Z), hold = true }, { 0.67, v(p2.X + 0.2, p2.Y, p2.Z), hold = true }, { 0.74, v(p4.X - 0.1, p4.Y + 0.35, p4.Z + 0.1) }, { 0.79, v(p4.X, p4.Y, p4.Z), hold = true }, { 0.89, v(p4.X, p4.Y, p4.Z) }, { 0.98, v(-0.3, h + 1.35, z + 1.75) }, { 1.06, v(1.5, h + 0.5, z + 1.1) }, { 1.15, v(ride.rf.X * k + 0.35, h - 1.1 * k, z + 0.2) }, { 1.34, ride.rf } },
		lt = { { 0, V3(yaw, 0, 0) }, { 0.13, V3(-0.9, 0.4, 0) }, { 0.2, V3(-0.7, 0, 0) }, { 0.47, V3(-0.6, 0.1, 0) }, { 0.56, V3(-0.5, 0.6, 0) }, { 0.64, V3(-0.4, 0, 0) }, { 0.92, V3(-0.3, 0.3, 0) }, { 1.02, V3(0, 0.8, 0) }, { 1.3, ride.lt } },
		rt = { { 0, V3(-yaw, 0, 0) }, { 0.24, V3(1, 0.2, 0) }, { 0.34, V3(0.9, 0.6, 0) }, { 0.42, V3(1.1, 0, 0) }, { 0.52, V3(1.5, 0, 0) }, { 0.66, V3(1.3, 0.4, 0) }, { 0.79, V3(0.6, 0, 0) }, { 0.9, V3(0.5, 0.3, 0) }, { 1, V3(0.5, 1, 0) }, { 1.34, ride.rt } },
		lh = { { 0, V3(0.4, -1.6, -0.3) }, { 0.2, V3(0.95, -0.4, 0.2) }, { 0.4, V3(1, 0.7, 0.1) }, { 0.64, V3(0.85, 0.1, -0.5) }, { 1.5, ride.lh } },
		-- Подкинуло: правая взлетает, сел: рисует над головой круг, как с лассо, и берётся за гриву.
		rh = { { 0, V3(0.4, -1.6, -0.3) }, { 0.2, V3(0.7, -0.6, -0.9) }, { 0.42, V3(0.75, -1.2, 0.5) }, { 0.64, V3(0.7, -0.9, -0.5) }, { 0.9, V3(1, 0.7, 0) }, { 1.04, V3(0.9, 1.3, 0.2) }, { SEAT + 0.14, V3(0.9, 1.45, 0.3) }, { SEAT + 0.26, V3(0.35, 1.8, -0.5) }, { SEAT + 0.38, V3(0.5, 0.7, -1) }, { 1.62, ride.rh } },
	}
	local s = Stance.play(S :: any, t, ride)
	if t > 0.95 then -- со спины уже не проваливается
		local low2 = Kit.touch(b, s.hip * k + V3(0, one.doll.d.stand, 0), A(0, s.lean.Y, 0) * A(-s.lean.X, 0, -s.lean.Z), one.low, one.deep)
		s.hip += V3(0, if t > SEAT then low2 else max(0, low2), 0) / k
	end
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = ease((t - 0.68) / 0.18) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = ease((t - SEAT - 0.34) / 0.16) }
	return s, o
end

---------------------------------------------------------------------------
-- Сход: бык поддаёт крупом, осколок ловит седока под обе ноги и везёт с горки на снег
---------------------------------------------------------------------------
local OFF, CATCH, FEET = 0.34, 0.6, 0.96
local SPOT = V3(0, 0, 2.3)
local function board(t: number, X: number): Vector3 -- верх осколка под ногами: подставился, просел, съехал дугой и лёг вровень со снегом
	local u = clamp((t - CATCH) / (FEET - CATCH), 0, 1)
	local q = u * u * (3 - 2 * u)
	return V3(X + 0.35 * (1 - q), 4.2 * (1 - u ^ 1.25) - 0.16 * hill(t, CATCH, CATCH + 0.06, CATCH + 0.08, CATCH + 0.2), SPOT.Z + 0.6 * (1 - q) + 0.9 * sin(pi * u))
end
Bull.leave = { long = 1.2, off = 0.5, feet = FEET, aside = 2.4, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	local X = -(one.look.wide + 2)
	own.duck = hill(t, 0, 0.16, 0.18, 0.34) * 0.8 + 0.45 * hill(t, 0.5, 0.7, 0.9, 1.3)
	own.heave = hill(t, 0.17, OFF, OFF + 0.05, 0.64)
	own.bow = 0.5 * hill(t, 0.95, 1.2, 1.3, 1.6)
	own.glance = -0.9 * one.side * ease((t - 0.55) / 0.4)
	own.aloft = 2.6 * ease((t - 0.5) / 0.6) -- остальные осколки всплывают выше игрока
	local roll = -0.32 * hill(t, CATCH, CATCH + 0.12, FEET - 0.14, FEET)
	own.fresh = true
	own.deck = { FloatBL = { at = CF(board(t, X) + V3(2.2, 0, 0) * ease((t - FEET - 0.06) / 0.25) - V3(0, 0.3 * ease((t - FEET) / 0.1), 0)) * A(0, 0.9, 0) * A(0, 0, roll), w = clamp((t - 0.14) / 0.34, 0, 1) * (1 - clamp((t - FEET - 0.1) / 0.4, 0, 1)), way = V3(-0.6, -0.5, 0.8) } }
	if t > CATCH and not one.hits.catch then
		one.hits.catch = true
		Fx.burst(one.at * CF(board(t, X)), 8, DING)
		Sound.play("tok", 1.1, if one.own then 0.8 else 0.25)
	elseif t > 0.64 and not one.hits.stomp then
		one.hits.stomp = true
		own.rattle = 1.6
		Kit.hit(one.body, 5 * one.body.s)
	elseif t > FEET - 0.08 and not one.hits.skid then -- осколок вспорол снег
		one.hits.skid = true
		Fx.burst(one.at * CF(X, 0.1, SPOT.Z) * A(0, pi / 2, 0) * A(-0.9, 0, 0), 14, CLOD)
	end
	return "lie", 0.2
end }
function Bull.spot(one: any): CFrame -- стоит лицом вполоборота к быку
	return CF(one.side * (one.look.wide + 2), 0, SPOT.Z) * A(0, one.side * 0.9, 0)
end
function Bull.slide(one: any, t: number): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X, Z = -(one.look.wide + 2), SPOT.Z
	local yaw = -0.9
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local p = board(t, X)
	local function foot(side: number): Vector3 -- обе на осколке, потом на снегу
		return V3(p.X + 0.5 * side * cos(yaw), p.Y, p.Z - 0.5 * side * sin(yaw))
	end
	local r, l = foot(1), foot(-1)
	local S: { [string]: { any } } = {
		hip = { { 0, ride.hip }, { 0.14, v(0, y - 0.05, z) }, { 0.3, v(-0.15, y + 0.5, z - 0.05) }, { 0.43, v(-2.9, y + 0.8, z - 0.05) }, { CATCH, v(p.X + 0.05, p.Y - 0.1, p.Z) }, { 0.7, v(p.X - 0.12, p.Y - 0.8, p.Z + 0.1), hold = true }, { 0.84, v(p.X - 0.05, p.Y - 0.6, p.Z + 0.05), hold = true }, { FEET, v(p.X + 0.08, p.Y - 0.5, p.Z) }, { 1.02, v(X, -0.6, Z) }, { 1.13, v(X, -0.16, Z) }, { 1.2, v(X, 0, Z) } },
		lean = { { 0, ride.lean }, { 0.16, V3(0.15, 0, 0) }, { 0.32, V3(0.5, -0.1, -0.1) }, { 0.45, V3(0.35, -0.45, -0.15) }, { CATCH, V3(0.08, yaw, 0) }, { 0.7, V3(0.26, yaw, -0.16) }, { 0.86, V3(0.2, yaw, -0.1) }, { FEET, V3(0.1, yaw, 0.05) }, { 1.05, V3(0.28, yaw, 0) }, { 1.2, V3(0, yaw, 0) } },
		back = { { 0, ride.back }, { 0.14, V3(0.3, 0, 0) }, { 0.32, V3(0, 0, 0) }, { 0.5, V3(-0.15, 0, 0) }, { 0.66, V3(0.36, 0, 0) }, { 0.84, V3(0.2, 0.1, 0) }, { 1.05, V3(0.36, 0, 0) }, { 1.2, Vector3.zero } },
		look = { { 0, ride.look }, { 0.16, V3(0.3, -0.3, 0) }, { 0.45, V3(0.1, -0.5, 0) }, { 0.66, V3(yaw + 0.2, -0.4, 0) }, { FEET, V3(yaw, -0.3, 0) }, { 1.2, V3(yaw - 0.35, 0.15, 0) } },
		-- Правая через круп к левой, на осколок встаёт следом за ней.
		rf = { { 0, ride.rf }, { 0.14, v(2.5, h - 0.8 * k, z + 0.5) }, { 0.25, v(1.7, h + 0.45, z + 1.6) }, { 0.35, v(-0.2, h + 1.25, z + 1.9) }, { 0.46, v(-3.9, h + 0.3, z + 0.8) }, { CATCH + 0.02, v(r.X, r.Y, r.Z), hold = true }, { 1.2, v(r.X, r.Y, r.Z) } },
		lf = { { 0, ride.lf }, { 0.2, v(2.5, h - 1.2 * k, z + 0.1) }, { 0.4, v(4, h - 0.7 * k, z + 0.3) }, { CATCH - 0.02, v(-l.X, l.Y, l.Z), hold = true }, { 1.2, v(-l.X, l.Y, l.Z) } },
		lt = { { 0, ride.lt }, { 0.4, V3(-0.2, 0.7, 0) }, { CATCH, V3(yaw, 0, 0) }, { 1.2, V3(yaw, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.35, V3(0.3, 0.9, 0) }, { CATCH, V3(-yaw, 0.05, 0) }, { 1.2, V3(-yaw, 0, 0) } },
		-- Едет: руки в стороны, как на доске.
		lh = { { 0, ride.lh }, { 0.42, V3(0.9, 0.3, -0.5) }, { CATCH, V3(1.3, 0.5, 0) }, { 0.72, V3(1.4, 0.15, 0.25) }, { 0.88, V3(1.3, 0.35, -0.2) }, { 1.03, V3(0.7, -0.8, -0.8) }, { 1.2, V3(0.35, -1.75, 0) } },
		rh = { { 0, ride.rh }, { 0.42, V3(1.1, 0.5, -0.2) }, { CATCH, V3(0.9, 1.35, 0.1) }, { 0.72, V3(0.7, 1.5, -0.1) }, { 0.88, V3(0.55, 1, -0.6) }, { 1.03, V3(0.7, -0.8, -0.8) }, { 1.2, V3(0.35, -1.75, 0) } },
	}
	local s = Stance.play(S, t, ride)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = 1 - ease((t - 0.36) / 0.12) }
	o.rh = { at = Kit.grip(b, 1):Lerp(Kit.grip(b, -1) + V3(0.5, -0.1, 0.1), ease(t / 0.2)), n = V3(0.3, 0.9, 0.1), w = 1 - ease((t - 0.3) / 0.12) }
	return s, o
end

return Bull :: Kit.Look
