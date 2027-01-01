--!strict
-- Снежный мамонт. Подсаживает хоботом: игрок встаёт на изгиб, мамонт поднимает его и забрасывает на загривок. Ходит иноходью, снег подскакивает от шага.
-- На месте не прыгает, а встаёт на дыбы и бьёт передними. Трюк: набирает снег хоботом и обливает себя и седока.
-- Числа в мерках и радианах модели (assets/models/frost_mammoth.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, abs = math.sin, math.cos, math.pi, math.max, math.abs
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local Beast: any = {
	height = 12.2, loft = 0.17, run = 32, soak = 0.65, nose = 10.2, zoom = 25, bounce = 10, start = 0.7, bow = 0.45, hop = 0.35, spring = 0.63, room = 24, rear = 1.15, turn = 0.72, touch = 0.2, print = 1.05, fidget = true, close = 0.74, bye = true,
	from = CF(17, 0, -15) * A(0, pi / 2, 0),
	seat = V3(0, 9.95, 0.95), grip = { V3(0.92, 10.68, 0) }, wide = 2.7, hang = V3(1.95, -1.05, -0.05),
	pad = { { -0.3, 10.02, 0.6, 1 }, { 0.3, 10.02, 0.6, 1 }, { -0.3, 9.8, 0.72, 1 }, { 0, 9.65, 0.72, 1 }, { 0.3, 9.8, 0.72, 1 }, { 0, 9.75, 0.95, 0 }, { 0, 9.95, 1.12, 0 }, { 0.3, 9.8, 1.12, 0 }, { -0.3, 9.9, 1.28, 0 }, { 0, 10.17, 1.28, 0 }, { 0.3, 9.95, 1.28, 0 } },
	legs = { LegFL = { tip = 1.25, heel = 0.85, y = 0.15, z = -2.3 }, LegFR = { tip = 1.25, heel = 0.85, y = 0.15, z = -2.3 }, LegBL = { tip = 1, heel = 0.85, y = 0.15, z = 2.75 }, LegBR = { tip = 1, heel = 0.85, y = 0.15, z = 2.75 } },
	gaits = { -- иноходь: ноги одной стороны идут почти вместе
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.5 + 0.1 * v end, duty = 0.62, high = { F = 0.75, B = 0.6 }, curl = { F = 0.3, B = 0.3 }, off = { LegBL = 0, LegFL = 0.14, LegBR = 0.5, LegFR = 0.64 }, hit = 0.25 } },
		{ name = "amble", gait = { from = 9, rate = function(v) return 0.85 + 0.055 * v end, duty = 0.42, high = { F = 0.95, B = 0.75 }, curl = { F = 0.4, B = 0.35 }, off = { LegBL = 0, LegFL = 0.12, LegBR = 0.5, LegFR = 0.62 }, hit = 0.3 } },
		{ name = "charge", gait = { from = 20, rate = function(v) return 1.3 + 0.039 * v end, duty = 0.41, high = { F = 1.25, B = 0.95 }, curl = { F = 0.5, B = 0.45 }, off = { LegBL = 0, LegFL = 0.16, LegBR = 0.5, LegFR = 0.66 }, hit = 0.35 } },
	},
	-- Шаг по слону: нога стоит столбом, тело проезжает над ней, пятка отрывается последней, кисть на выносе подогнута назад. Числа сняты tools/preview/gait.py.
	stride = {
		walk = { B = { roll0 = -0.249, flat = 0.252, from = 0.419, sl = 1.39, ext = 0.908, swing = { { -0.1, V3(3.64, -3.21, 3) }, { 0, V3(0.457, -4.17, 2.05) }, { 0.128, V3(3.72, -3.18, 3.4) }, { 0.519, V3(-0.0217, -3.68, 2.56) }, { 0.638, V3(0.144, -3.76, 1.41) }, { 0.91, V3(-0.182, -3.14, -1.02) }, { 1, V3(-0.249, -4.41, -1.12) }, { 1.1, V3(-0.101, -3.14, -0.647) } } }, F = { roll0 = -0.223, flat = 0.289, from = 0.155, sl = -0.353, ext = 0.899, swing = { { -0.1, V3(1.91, -2.81, 3.33) }, { 0, V3(0.499, -4.17, 2.27) }, { 0.255, V3(2.02, -2.84, 3.95) }, { 0.551, V3(2.12, -3.31, 3.24) }, { 0.643, V3(-1.49, -3.76, 2.04) }, { 0.91, V3(1.17, -3.32, -0.625) }, { 1, V3(-0.223, -4.51, -1.02) }, { 1.1, V3(1.24, -3.18, -0.256) } } } },
		amble = { B = { roll0 = -0.268, flat = 0.462, from = 0.272, sl = 0.0332, ext = 0.975, swing = { { -0.1, V3(2.7, -3.22, 2.67) }, { 0, V3(0.585, -3.82, 2.53) }, { 0.0933, V3(2.88, -3.05, 3.53) }, { 0.488, V3(0.833, -3.17, 3.39) }, { 0.581, V3(1.34, -3.74, 2.41) }, { 0.91, V3(1.39, -3.52, -0.445) }, { 1, V3(-0.268, -4.11, -1.13) }, { 1.1, V3(1.54, -3.52, 0.237) } } }, F = { roll0 = -0.232, flat = 0.382, from = 0.401, sl = -0.243, ext = 0.92, swing = { { -0.1, V3(1.45, -3.05, 3.22) }, { 0, V3(0.643, -3.79, 2.84) }, { 0.134, V3(1.6, -2.83, 3.94) }, { 0.546, V3(1.79, -3.18, 3.49) }, { 0.648, V3(1.09, -3.79, 2.15) }, { 0.844, V3(0.677, -3.44, -0.131) }, { 1, V3(-0.232, -4.29, -1.01) }, { 1.1, V3(0.938, -3.41, 1.06) } } } },
		charge = { B = { roll0 = -0.279, flat = 0.567, from = 0.543, sl = 0.0445, ext = 0.933, swing = { { -0.1, V3(0.245, -3.36, 1.94) }, { 0, V3(0.64, -3.69, 2.75) }, { 0.09, V3(0.56, -3.07, 3.52) }, { 0.547, V3(2.58, -3.46, 3.03) }, { 0.637, V3(-0.642, -3.81, 2.1) }, { 0.86, V3(1.39, -3.04, 0.713) }, { 1, V3(-0.279, -3.96, -1.14) }, { 1.1, V3(1.72, -3.14, 2.09) } } }, F = { roll0 = -0.24, flat = 0.262, from = 0.209, sl = 0.271, ext = 0.925, swing = { { -0.1, V3(2.31, -2.9, 3.22) }, { 0, V3(0.722, -3.62, 3.19) }, { 0.09, V3(2.52, -2.51, 4.18) }, { 0.593, V3(1.13, -3.29, 3.39) }, { 0.818, V3(0.487, -4.19, 1.43) }, { 0.91, V3(2.17, -3.88, -0.612) }, { 1, V3(-0.24, -4.1, -1) }, { 1.1, V3(2.54, -4.2, 0.956) } } } },
	},
	soft = {
		Trunk1 = { 3.2, 0.6, 0.12 }, Trunk2 = { 3, 0.5, 0.16 }, Trunk3 = { 2.8, 0.45, 0.2 }, Trunk4 = { 2.8, 0.4, 0.24 },
		EarL = { 1.9, 0.3, 0.35 }, EarR = { 1.8, 0.3, 0.35 }, Tail = { 1.6, 0.25, 0.6 },
	},
	lay = { { "Trunk2", "Trunk3", 1.3, -1 }, { "Trunk3", "Trunk4", 0.9, -1 }, { "Trunk4", nil, nil, -1 } }, -- хобот не уходит в снег
	poses = {},
}
local P = Beast.poses

-- Хобот: каждое звено прибавляет наклон вперёд-вверх (плюс) или под себя (минус), side качает его вбок волной.
local function trunk(o: Kit.Pose, a: number, b: number, c: number, d: number, side: number, t: number)
	o.Trunk1, o.Trunk2 = V3(a, 0.25 * side * sin(t), 0.35 * side * sin(t)), V3(b, 0, 0.45 * side * sin(t - 0.6))
	o.Trunk3, o.Trunk4 = V3(c, 0, 0.5 * side * sin(t - 1.2)), V3(d, 0, 0.5 * side * sin(t - 1.8))
end
local function ears(o: Kit.Pose, out: number, back: number) -- out: оттопырены
	o.EarL, o.EarR = V3(0, -out, back), V3(0, out, -back)
end

local function rest(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local sway = sin(t * 0.95) -- слоны качаются с боку на бок
	o.x, o.y, o.roll = 0.22 * sway, -0.12 + 0.03 * sin(t * 1.6), -0.03 * sway
	o.arch, o.pitch = 0.015 * sin(t * 1.6), 0.008 * sin(t * 0.7)
	o.neck, o.nose = 0.03 * sin(t * 1.6 - 0.6), -0.04 + 0.04 * sin(t * 0.8)
	o.look, o.tilt = 0.22 * sin(t * 0.5) + 0.1 * sin(t * 1.3), 0.05 * sin(t * 0.95 - 0.5)
	ears(o, 0.12 + 0.3 * max(0, sin(t * 0.9)) ^ 4 * sin(t * 7), 0)
	trunk(o, 0.04 + 0.06 * sin(t * 0.8), 0.05 * sin(t * 0.8 - 0.7), -0.1 + 0.1 * sin(t * 0.8 - 1.4), -0.15 + 0.15 * sin(t * 0.8 - 2), 0.5, t * 0.95)
	o.Tail = V3(0.1, 0.35 * sin(t * 2.3) * max(0, sin(t * 0.6)), 0)
end
-- Стоит: шарит хоботом по снегу, хлопает ушами, тянется хоботом к седоку, переступает передней. Круг 14 с.
function P.idle(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	local t = (i.t + 13) % 14
	local grope = hill(t, 0.3, 1.1, 2.6, 3.4)
	local flap = hill(t, 4.2, 4.5, 5.6, 6.1)
	local reach = hill(t, 7, 8, 9.3, 10.2)
	local dig, on = hill(t, 11, 11.3, 12.3, 12.7), hill(t, 10.8, 11.2, 12.4, 12.9)
	o.nose += -0.18 * grope + 0.12 * reach - 0.06 * on
	o.neck += -0.14 * grope + 0.06 * flap + 0.05 * reach
	o.look = o.look * (1 - max(grope, reach)) + 0.35 * reach
	o.tilt += 0.09 * flap * sin(t * 9)
	local beat = sin(t * 13)
	o.EarL += V3(0, -0.45 - 0.45 * beat, 0) * flap
	o.EarR += V3(0, 0.45 + 0.45 * beat, 0) * flap
	o.Trunk1 += V3(0.12 * grope + 1.9 * reach, 0.3 * grope * sin(t * 2.2), 0.3 * grope * sin(t * 2.2))
	o.Trunk2 += V3(0.1 * grope + 0.75 * reach, 0, 0.25 * grope * sin(t * 2.2 - 0.6))
	o.Trunk3 += V3(-0.1 * grope + 0.55 * reach, 0, 0.2 * grope * sin(t * 2.2 - 1.1))
	o.Trunk4 += V3(-0.45 * grope + (0.5 + 0.35 * sin(t * 6)) * reach + 0.18 * grope * sin(t * 11), 0, 0)
	o.x += 0.25 * on
	o.roll -= 0.03 * on
	if dig > 0.5 then
		o.fFL = 1
	end
	if dig > 0 then
		local scrape = (t - 11.3) * TAU / 0.6
		o.FL, o.cFL = V3(0, 0.25 + 0.3 * max(0, sin(scrape)), -0.4 + 0.6 * cos(scrape)) * dig, 0.15 + 0.2 * max(0, sin(scrape))
	end
end
-- Удар: резко вниз под нагрузкой и медленно вверх. at: доля круга, где ступила первая нога, вторая через половину.
local function thump(p: number, at: number): number
	local u = (p * 2 - at * 2) % 1
	return if u < 0.46 then ease(u / 0.46) else 1 - ease((u - 0.46) / 0.54)
end
-- Тело проезжает над стоящей ногой, как над столбом: выше всего, когда она отвесна. Таз поднимается над задней, плечи над передней, каждые в свой срок. rear и fore: середина опоры.
local function vault(o: Kit.Pose, p: number, rear: number, fore: number, base: number, amp: number)
	local hips, chest = amp * cos(2 * TAU * (p - rear)), amp * cos(2 * TAU * (p - fore))
	o.pitch = (chest - hips) / 5
	o.y = base + chest -- корпус поворачивается вокруг груди
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	local late = thump(p, 0.12)
	vault(o, p, 0.31, 0.45, -0.06, 0.1)
	o.x, o.roll = -0.36 * wave(p, 0.3), 0.05 * wave(p, 0.3) -- тело валится на ту сторону, что стоит
	o.arch = 0.02 * wave(p, 0.4, 2)
	o.bend, o.twist = 0.07 * wave(p, 0.05), 0.05 * wave(p, 0.42)
	o.BL, o.BR, o.FL, o.FR = V3(0.45, 0, 0.935), V3(0.45, 0, 0.935), V3(0.45, 0, 1.23), V3(0.45, 0, 1.23)
	o.neck, o.nose = 0.05 - 0.15 * late, -0.03 - 0.08 * thump(p, 0.2)
	o.look, o.tilt = -0.08 * wave(p, 0.35), -0.1 * wave(p, 0.45)
	ears(o, 0.1 + 0.4 * thump(p, 0.2), 0)
	trunk(o, 0.06 + 0.12 * wave(p, 0.5, 2), 0, -0.1, -0.15, 1.5, TAU * (p + 0.1))
	o.Tail = V3(0.12, 0.45 * wave(p, 0.5), 0)
	local _ = i
end
-- Разогнался: на каждый удар туша оседает и валится вбок, голова кивает следом, хобот поджат и догоняет, уши парусом.
function P.amble(o: Kit.Pose, p: number, i: Kit.Info)
	local late = thump(p, 0.12)
	vault(o, p, 0.21, 0.33, -0.12, 0.12) -- ноги столбами: вес видно по крену, голове и ушам
	o.x, o.roll = -0.5 * wave(p, 0.26), 0.09 * wave(p, 0.26)
	i.own.swayX, i.own.swayR = o.x, o.roll
	o.arch = 0.02 + 0.03 * wave(p, 0.55, 2) -- круп ныряет, грудь догоняет: волна по шерсти
	o.bend, o.z = 0.09 * wave(p, 0.05), -0.18 * wave(p, 0.4, 2)
	o.twist = 0.13 * wave(p, 0.42)
	o.BL, o.BR, o.FL, o.FR = V3(0.45, 0, 1.04), V3(0.45, 0, 1.04), V3(0.45, 0, 1.68), V3(0.45, 0, 1.68)
	o.swell = 0.07 * thump(p, 0.2)
	o.neck, o.nose = 0.16 - 0.34 * late, 0.08 - 0.22 * thump(p, 0.21)
	o.look, o.tilt = -0.07 * wave(p, 0.3), -0.13 * wave(p, 0.4)
	ears(o, 0.35 + 0.75 * thump(p, 0.24), 0)
	trunk(o, 0.6 - 0.3 * thump(p, 0.24), 0.32 - 0.26 * thump(p, 0.32), 0.36 - 0.26 * thump(p, 0.4), 0.35, 0.55, TAU * (p + 0.1))
	o.Tail = V3(-0.7 + 0.35 * wave(p, 0.6, 2), 0.5 * wave(p, 0.5), 0)
	local _ = i
end

function P.charge(o: Kit.Pose, p: number, i: Kit.Info)
	P.amble(o, p, i)
	vault(o, p, 0.17, 0.33, -0.16, 0.1)
	o.x *= 0.7 -- седок высоко: на бегу качает вдвое чаще, и размах меньше
	o.roll *= 0.7
	o.z = -0.2 -- таз впереди опоры: толкает назад, а не поднимает
	o.BL, o.BR, o.FL, o.FR = V3(0.45, 0, 1.34), V3(0.45, 0, 1.34), V3(0.45, 0, 1.83), V3(0.45, 0, 1.83)
end

-- Прыжок. На месте: садится на задние, встаёт на дыбы, бьёт передними (own.rear 0…1). На бегу: тяжёлый подскок, own.leap от толчка до земли.
function P.air(o: Kit.Pose, p: number, i: Kit.Info)
	local r = i.own.rear or 0
	rest(o, p, i)
	if r > 0 then
		local up = keys({ { 0, 0 }, { 0.1, -0.12 }, { 0.42, 1 }, { 0.55, 1.02, hold = true }, { 0.78, 0 }, { 1, 0 } }, r)
		o.fFL, o.fFR = if r > 0.1 and r < 0.69 then 1 else 0, if r > 0.13 and r < 0.71 then 1 else 0
		local kick = sin((r - 0.3) * 30) * hill(r, 0.3, 0.38, 0.55, 0.62)
		o.pitch, o.y, o.z = 0.58 * up, 1.3 * up - 0.2 * hill(r, 0, 0.09, 0.11, 0.22), 0.75 * up
		o.y -= 0.35 * hill(r, 0.74, 0.82, 0.84, 1)
		o.arch = -0.12 * up
		o.FL, o.FR = V3(0, 1.1 * up, -0.9 * up + 0.7 * kick), V3(0, 1.1 * up, -0.9 * up - 0.7 * kick)
		o.cFL, o.cFR = 0.5 * up, 0.5 * up
		o.neck, o.nose = 0.1 * up, 0.35 * up - 0.12 * hill(r, 0.7, 0.8, 0.85, 1)
		trunk(o, 1.5 * max(0, up), 0.5 * max(0, up), 0.3 * max(0, up), 0.3 * max(0, up), 0.2, i.t * 6)
		ears(o, 0.9 * max(0, up), 0)
	else
		local u = i.own.leap or 0.5
		o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
		o.FL, o.FR = keys({ { 0, V3(0, 0.6, 0) }, { 0.4, V3(0, 1.2, -1.1) }, { 1, V3(0, 0.55, -0.7) } }, u), keys({ { 0, V3(0, 0.4, 0.3) }, { 0.45, V3(0, 1, -0.7) }, { 1, V3(0, 0.45, -0.4) } }, u)
		o.BL, o.BR = keys({ { 0, V3(0, 0, 0.7) }, { 0.5, V3(0, 0.8, 0.8) }, { 1, V3(0, 0.2, -0.3) } }, u), keys({ { 0, V3(0, 0, 0.9) }, { 0.5, V3(0, 0.6, 1.1) }, { 1, V3(0, 0.1, 0) } }, u)
		o.pitch, o.y = keys({ { 0, 0.1 }, { 0.4, 0.08 }, { 1, -0.07 } }, u), -0.3
		local sway = 1 - ease(u / 0.6) -- крен бега гаснет в полёте, а не на толчке
		o.x, o.roll = (i.own.swayX or 0) * sway, (i.own.swayR or 0) * sway
		o.neck, o.nose = 0.1, 0.08
		trunk(o, 0.7, 0.3, 0.25, 0.3, 0.3, i.t * 6)
		ears(o, 1 - 0.4 * u, 0)
	end
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.y -= 0.45
	o.neck -= 0.1
	ears(o, 0.6, 0)
end
-- Опустился на передние колени: слезать ближе.
function P.lie(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.x, o.roll = 0, 0
	o.y, o.pitch = -1.5, -0.13
	o.FL, o.FR = V3(0.2, 0, -0.9), V3(0.2, 0, 0.5)
	o.nose = 0.05
	trunk(o, 0.35, 0.1, 0.1, 0.2, 0.4, i.t)
end

-- Трюк, 5 с: хоботом сбоку, где его видит игрок, втягивает снег, три вздутия идут по хоботу снизу вверх; закинул хобот, залп столбом выше ушей окатил обоих. Стоят в снегу. Отряхивается всем телом, хлопает ушами и трубит. own.trick от 0 до 1.
local LONG = 5
local GULP, HOLD, BLOW, STOP, SHED, GLAD = { 0.4, 0.62, 0.84 }, 1.4, 1.62, 2.65, 2.95, 3.65
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	rest(o, p, i)
	local dip = hill(t, 0.02, 0.34, 1.04, 1.32)
	local suck = hill(t, 0.4, 1.15, BLOW, BLOW + 0.7)
	local swing = keys({ { 1.05, 0 }, { 1.42, 1.12 }, { BLOW - 0.04, 0.92 }, { BLOW + 0.12, 1.1 }, { STOP - 0.1, 1 }, { STOP + 0.25, 0.25 }, { SHED + 0.2, 0 } }, t)
	local hold = hill(t, HOLD, HOLD + 0.1, BLOW - 0.05, BLOW + 0.03)
	local blow = hill(t, BLOW, BLOW + 0.1, STOP - 0.2, STOP)
	local shake = hill(t, SHED, SHED + 0.14, GLAD - 0.2, GLAD + 0.05)
	local glad = hill(t, GLAD - 0.1, GLAD + 0.15, LONG - 0.35, LONG)
	local calm = 1 - max(dip, math.min(1, max(0, swing)), shake, glad)
	local gulp = 0
	for _, from in GULP do
		gulp += hill(t, from - 0.08, from, from + 0.04, from + 0.2)
	end
	o.x, o.roll = o.x * calm, o.roll * calm
	o.y += -0.55 * dip + 0.12 * gulp + 0.12 * hold - 0.3 * hill(t, BLOW, BLOW + 0.08, BLOW + 0.1, BLOW + 0.4)
	o.pitch += -0.06 * dip + 0.03 * gulp - 0.05 * hold + 0.1 * blow
	o.swell = 0.2 * suck
	o.neck, o.nose = o.neck * calm - 0.24 * dip + 0.06 * gulp + 0.12 * max(0, swing), -0.24 * dip + 0.05 * gulp - 0.12 * hold + 0.1 * blow + 0.02 * (blow + hold) * sin(t * 42)
	local way = i.own.view or 1 -- с какого бока камера: хобот загребает там
	local sweep = blow * sin((t - BLOW) * 6.2)
	o.look, o.tilt = o.look * calm + 0.24 * sweep - 0.42 * way * dip, 0.1 * sweep - 0.1 * way * dip
	o.Trunk1 = V3(-0.05 * dip + 1.75 * swing + 0.1 * gulp, 0, 0.26 * sweep + 0.55 * way * dip)
	o.Trunk2 = V3(0.12 * dip + 0.75 * swing - 0.1 * gulp, 0, 0.3 * blow * sin((t - BLOW) * 6.2 - 0.5) + 0.35 * way * dip)
	o.Trunk3 = V3(-0.1 * dip + 0.3 * swing + 0.12 * gulp, 0, 0.3 * blow * sin((t - BLOW) * 6.2 - 1))
	o.Trunk4 = V3(-0.9 * dip - 0.75 * swing + 0.35 * hold + 0.45 * blow + 0.08 * blow * sin(t * 42), 0, 0.35 * blow * sin((t - BLOW) * 6.2 - 1.5))
	ears(o, 0.2 * dip + 0.25 * gulp + 0.9 * hold + 0.3 * blow, 0)
	-- Отряхивается: рывок идёт от головы к хвосту, хобот и уши летят вслед.
	local q = (t - SHED) * TAU * 3.3
	if shake > 0 then
		o.tilt += 0.34 * shake * sin(q)
		o.look += 0.14 * shake * sin(q + 0.5)
		o.twist = 0.12 * shake * sin(q - 0.7)
		o.roll += 0.13 * shake * sin(q - 1.1)
		o.x += 0.22 * shake * sin(q - 1.1)
		o.y -= 0.25 * shake
		o.EarL += V3(0, -0.55 * shake * (1 + sin(q - 0.6)), 0.3 * shake * sin(q - 0.9))
		o.EarR += V3(0, 0.55 * shake * (1 - sin(q - 0.6)), 0.3 * shake * sin(q - 0.9))
		o.Trunk1 += V3(0.2 * shake, 0.3 * shake * sin(q - 0.9), 0.5 * shake * sin(q - 0.9))
		o.Trunk2 += V3(0, 0, 0.6 * shake * sin(q - 1.5))
		o.Trunk3 += V3(0, 0, 0.6 * shake * sin(q - 2.1))
		o.Tail += V3(0, 0.9 * shake * sin(q - 2.3), 0)
	end
	-- Доволен: трубит, пританцовывает передними, уши хлопают.
	if glad > 0 then
		local step = (t - GLAD) * TAU * 1.5
		local l, r = max(0, sin(step)), max(0, -sin(step))
		o.x += 0.3 * glad * sin(step + 0.4) * -1
		o.roll += 0.06 * glad * sin(step + 0.4)
		o.y += 0.1 * glad * abs(sin(step))
		o.pitch += 0.06 * glad
		o.neck += 0.12 * glad
		o.nose += 0.16 * glad + 0.06 * glad * sin(step * 2)
		o.tilt += 0.1 * glad * sin(step)
		if glad > 0.6 then
			o.fFL, o.fFR = if l > 0.05 then 1 else 0, if r > 0.05 then 1 else 0
		end
		o.FL, o.FR = V3(0, 1 * l, -0.25 * l) * glad, V3(0, 1 * r, -0.25 * r) * glad
		o.cFL, o.cFR = 0.35 * l * glad, 0.35 * r * glad
		local flap = sin((t - GLAD) * 21)
		o.EarL += V3(0, -(0.5 + 0.5 * flap) * glad, 0)
		o.EarR += V3(0, (0.5 + 0.5 * flap) * glad, 0)
		o.Trunk1 += V3(1.5, 0, 0.2 * sin(step - 0.5)) * glad
		o.Trunk2 += V3(0.5 + 0.1 * sin(step * 2), 0, 0.25 * sin(step - 1)) * glad
		o.Trunk3 += V3(0.3 + 0.15 * sin(step * 2 - 0.6), 0, 0.25 * sin(step - 1.5)) * glad
		o.Trunk4 += V3(0.35 + 0.2 * sin(step * 2 - 1.2), 0, 0) * glad
	end
end
Beast.trick = { long = LONG, sound = (GLAD + 0.15) / LONG, event = "big" }

local KICK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 1, life = 0.75, speed = 21, spread = 34, gravity = 62 }
-- Тяжёлый: снег подскакивает от каждого шага, под ногой глухо бухает.
function Beast.footfall(b: Kit.Body, _: string, at: Vector3, _: number, tools: any)
	local fast = math.clamp(b.info.speed / b.look.run, 0, 1)
	tools.puff(at + V3(0, 0.2, 0), 0.4 + 0.6 * fast)
	if fast > 0.3 then -- комья из-под ноги, назад и вверх
		Fx.burst(CF(at + V3(0, 0.3, 0)) * (b.base :: CFrame).Rotation * A(0.6, 0, 0), 4 + math.floor(8 * fast), KICK)
	end
	Kit.hit(b, 0.6 + 0.6 * fast)
	tools.hear(at, "land", 0.6, 0.1 + 0.25 * fast)
end
local SUCK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("D5E8F8"), size = 0.6, life = 0.35, speed = 5, spread = 70, gravity = -20 }
local JET: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("CFE4F7"), size = 3.6, life = 1.5, speed = 30, smoke = true, spread = 15, gravity = 42 }
local POST: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("D5E8F8"), size = 3.2, life = 1.2, speed = 38, smoke = true, spread = 7, gravity = 55 }
local HIGH: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 1.1, life = 1.4, speed = 41, spread = 9, gravity = 55 }
local BITS: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 1, life = 1.6, speed = 33, spread = 18, gravity = 48 }
local FALL: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("D5E8F8"), size = 1.1, life = 0.45, speed = 12, spread = 26, gravity = 40 }
local SPLASH: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 2.2, life = 0.6, speed = 8, smoke = true, spread = 80, gravity = 14 }
local SKIN = Color3.fromHex("3A4C7A") -- цвет хобота
-- Середина хобота от кончика к голове: { кость, место в мерках модели, толщина }.
local LINE = { { "Trunk4", V3(0, 3.2, -9.2), 0.8 }, { "Trunk4", V3(0, 2.05, -8.4), 0.95 }, { "Trunk3", V3(0, 1.95, -7.2), 1.2 }, { "Trunk2", V3(0, 3.9, -6.7), 1.5 }, { "Trunk1", V3(0, 6, -6.4), 1.85 }, { "Trunk1", V3(0, 7.4, -5.6), 1.9 } } :: { any }
local OFF: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("D5E8F8"), size = 0.45, life = 0.7, speed = 13, spread = 90, gravity = 40 }
-- Конец хобота относительно земли под мамонтом; изгиб, на который встают.
local function tip(b: Kit.Body): CFrame
	return Kit.bone(b, "Trunk4") * CF((V3(0, 3.3, -9.3) - b.homes.Trunk4 / b.s) * b.s)
end
local function hook(b: Kit.Body): Vector3
	return Kit.bone(b, "Trunk4") * ((V3(0, 2.35, -8.55) - b.homes.Trunk4 / b.s) * b.s)
end
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local list = b.own
	if u < 0.03 then
		list.lit = 0
	end
	local shake = hill(t, SHED, SHED + 0.14, GLAD - 0.2, GLAD + 0.05)
	local glad = hill(t, GLAD - 0.1, GLAD + 0.15, LONG - 0.35, LONG)
	local q = (t - SHED) * TAU * 3.3
	-- Вздутия идут по хоботу от кончика к голове.
	for k, from in GULP do
		local w = (t - from) / 0.5
		local key = "gulp" .. k
		if w > 0 and w < 1 then
			local a = w * (#LINE - 1)
			local j = math.min(#LINE - 1, 1 + math.floor(a))
			local function spot(m: number): Vector3
				local l = LINE[m]
				return Kit.bone(b, l[1]) * ((l[2] - b.homes[l[1]] / b.s) * b.s)
			end
			local at = spot(j):Lerp(spot(j + 1), a - (j - 1))
			local size = (LINE[j][3] + (LINE[j + 1][3] - LINE[j][3]) * (a - (j - 1))) * b.s * (1 + 0.08 * hill(w, 0, 0.12, 0.8, 1))
			local along = CF(at) * CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, (spot(j + 1) - spot(j)).Unit) -- вытянуто вдоль хобота
			tools.lump(one, key, V3(size, size * 1.9, size), base * along, (b.rig.tint[1] or { Color = SKIN }).Color)
		else
			tools.bare(one, key)
		end
	end
	-- События: втягивает; фонтан залпами; шлепки снега; снег слетает; топает.
	local n = if t < 0.35 then 0 elseif t < 1.1 then 1 + math.floor((t - 0.35) / 0.075) elseif t < BLOW then 11 elseif t < STOP - 0.1 then 12 + math.floor((t - BLOW) / 0.06) elseif t < SHED then 28 elseif t < GLAD - 0.1 then 29 + math.floor((t - SHED) / 0.06) elseif t < GLAD + 0.1 then 50 else 51 + math.floor((t - GLAD - 0.1) * 3)
	if n > list.lit then
		list.lit = n
		local at = base * tip(b)
		if n < 11 then
			Fx.burst(CF(V3(at.X, base.Y + 0.2, at.Z)), 12, SUCK)
			if n % 3 == 1 then
				tools.hear(at.Position, "snow_shake", 1.7, 0.5)
			end
		elseif n >= 12 and n < 28 then
			local root = base * Kit.bone(b, "Trunk4").Position
			local out = (at.Position - root).Unit
			local jet = CFrame.fromMatrix(at.Position, at.RightVector, out, at.RightVector:Cross(out)) -- струя вдоль конца хобота
			Fx.burst(jet, 9, JET)
			Fx.burst(jet, 16, BITS)
			local up = CF(at.Position) * A(0.12 * sin(n * 2.1), 0, 0.12 * cos(n * 3.3)) -- столб выше ушей
			Fx.burst(up, 12, POST)
			Fx.burst(up, 16, HIGH)
			local seat = base * CF(Kit.seat(b).Position + V3(0, 4.5, 0)) -- и обрушивается сверху на седока и спину
			if n > 14 then
				Fx.burst(seat * A(pi, 0, 0), 18, FALL)
				Fx.burst(seat * CF(0, -3.4, 0), 7, SPLASH)
				Fx.burst(base * CF(0, 11.5 * b.s, 2.5 * b.s) * A(pi, 0, 0), 14, FALL)
			end
			if n % 4 == 0 then
				tools.hear(at.Position, "snow_out", 1.15, 0.7)
			end
		elseif n >= 29 and n < 50 then
			local side = if n % 2 == 0 then 1 else -1
			for _, key in { "cap", "peak", "left", "right", "brow", "hump", "hump2" } do
				local lump = one.props[key]
				if lump and shake > 0.3 then
					Fx.burst(CF(lump.Position) * A(0, 0, -side * 1.1), 3, OFF)
				end
			end
			Fx.burst(base * CF(side * 2.6 * b.s, 5.5 * b.s, -1) * A(0, 0, -side * 1.2), 5, OFF)
			if n % 3 == 0 then
				tools.hear(base.Position, "snow_shake", 0.85, 0.7)
			end
		elseif n > 50 then
			local side = if n % 2 == 1 then -1 else 1
			tools.puff((base * CF(1.5 * side * b.s, 0.2, -2.2 * b.s)).Position, 0.6)
			tools.hear(base.Position, "land", 0.7, 0.35)
		end
	end
	-- Седок: косится, что тот задумал; хобот завис над ним, он отшатнулся и закрылся; окатило, вжал голову; сидит в снегу, опускает руки, глядит в сторону; отряхивание мотает его; смеётся и хлопает мамонта.
	local peek, fear, hide = hill(t, 0.2, 0.45, 1, 1.25), hill(t, 1.15, 1.4, BLOW - 0.05, BLOW + 0.1), hill(t, BLOW - 0.12, BLOW + 0.1, STOP - 0.15, STOP + 0.1)
	local numb, laugh = hill(t, STOP - 0.05, STOP + 0.15, SHED + 0.05, SHED + 0.2), hill(t, GLAD - 0.05, GLAD + 0.2, LONG - 0.4, LONG)
	local shiver, ha = sin(t * 37), abs(sin((t - GLAD) * 9.5))
	s.hip += V3(0, 0.05 * laugh * ha, 0)
	s.lean += V3(0, 0, 0.17 * shake * sin(q - 1.4))
	s.back += V3(0.25 * peek - 0.22 * fear + 0.5 * hide + 0.12 * numb + 0.15 * shake - 0.14 * laugh + 0.1 * laugh * ha, 0.3 * peek - 0.12 * hide, 0.16 * peek + 0.015 * numb * shiver - 0.34 * shake * sin(q - 2.1))
	s.look += V3(0.3 * peek + 0.75 * numb * sin((t - STOP) * 7) + 0.25 * shake * sin(q - 2.7), -0.3 * peek + 0.6 * fear - 0.45 * hide + 0.05 * numb + 0.3 * laugh, 0.03 * numb * shiver + 0.35 * shake * sin(q - 2.9))
	s.lf += V3(0.2 * shake * (1 + sin(q - 2)), 0.12 * shake * (1 + sin(q - 2)), 0)
	s.rf += V3(0.2 * shake * (1 - sin(q - 2)), 0.12 * shake * (1 - sin(q - 2)), 0)
	local up = max(fear, hide)
	hands.rh, hands.lh = { free = max(up, 0.9 * numb, laugh) }, { free = max(0.96 * hide, 0.9 * numb) }
	s.rh = s.rh:Lerp(V3(0.5, 0.9, -1.1), fear):Lerp(V3(-0.35, 1.05 + 0.05 * shiver, -0.55), hide):Lerp(V3(1.3, -0.75 + 0.04 * shiver, -0.35), numb):Lerp(V3(0.75 + 0.2 * sin(t * 9.5), 1.7, -0.3), laugh)
	s.lh = s.lh:Lerp(V3(-0.3, 1 + 0.05 * shiver, -0.6), hide):Lerp(V3(1.3, -0.75 - 0.04 * shiver, -0.35), numb)
	Saddle.rest(one, s)
end

-- Снег лежит на голове и плечах седока, на темени и горбу мамонта; стряхивается по кускам. { имя, с какой секунды, до какой, размер, место }.
local HEAP: { any } = {
	{ "brow", 1.95, 3.2, V3(1.7, 0.9, 1.5), V3(-0.55, 11.2, -4.3) }, { "brow2", 2.05, 3.3, V3(1.5, 0.8, 1.4), V3(0.7, 11, -4.5) },
	{ "hump", 1.9, 3.5, V3(2.6, 1.2, 2.2), V3(0.35, 9.2, 2.6) }, { "hump2", 2, 3.4, V3(2, 1, 1.8), V3(-1, 9, 2.2) }, { "hump3", 2.1, 3.3, V3(1.7, 0.9, 1.7), V3(0.2, 8.7, 3.8) },
}
local CLODS, FALLS = 44, 0.85 -- комьев в воздухе и сколько летит каждый
function Beast.wear(one: any, u: number, tools: any)
	local t, b, man, k = u * LONG, one.body, one.doll.man, one.doll.k
	local base: CFrame = one.at
	local function lump(key: string, from: number, off: number, size: Vector3, at: CFrame)
		local w = ease((t - from) / 0.45) * (1 - ease((t - off) / 0.16))
		if w > 0.02 then
			tools.lump(one, key, size * (0.3 + 0.7 * w), at * CF(0, -0.4 * (1 - w) * size.Y, 0))
		else
			tools.bare(one, key)
		end
	end
	local head, chest = one.char:FindFirstChild("Head") :: BasePart?, (one.char:FindFirstChild("UpperTorso") or one.char:FindFirstChild("Torso")) :: BasePart?
	if head and chest then
		local wide, high = chest.Size.X * 0.62, chest.Size.Y * 0.46
		lump("cap", 1.85, 3.45, V3(1.75, 1.15, 1.7) * k, man.head * CF(0, head.Size.Y * 0.55, 0)) -- шапка снега
		lump("peak", 2.15, 3.3, V3(1.15, 1.05, 1.1) * k, man.head * CF(0.08, head.Size.Y * 0.55 + 0.62 * k, 0.05))
		lump("left", 1.95, 3.25, V3(1.45, 0.95, 1.45) * k, man.chest * CF(-wide, high, 0))
		lump("right", 2, 3.35, V3(1.5, 1, 1.4) * k, man.chest * CF(wide, high, 0.1))
	end
	for _, h in HEAP do
		local at = if h[5].Z < 0 then Kit.bone(b, "Head") * CF(h[5] * b.s - b.homes.Head) else b.body * CF(h[5] * b.s)
		lump(h[1], h[2], h[3], h[4] * b.s, base * at)
	end
	-- Комья фонтана: из хобота дугой вверх и на седока, на спину, мимо боков.
	local mouth = tip(b).Position
	for n = 1, CLODS do
		local key, w = "clod" .. n, (t - BLOW - n * 0.021) / FALLS
		if w > 0 and w < 1 then
			local a, r = n * 2.4, (n * 0.37) % 1
			local to = b.body * (V3((0.6 + 3.4 * r) * sin(a), 10.6 - 1.6 * r, 1.2 + (0.4 + 2.4 * r) * cos(a)) * b.s)
			local at = mouth:Lerp(to, w) + V3(0, (4.5 + 5 * r) * 4 * w * (1 - w), 0)
			local size = (0.75 + 0.75 * r) * math.min(1, 0.4 + 3 * w)
			tools.lump(one, key, V3(size, size, size), base * CF(at) * A(a + w * 7, a, 0))
		else
			tools.bare(one, key)
		end
	end
end

-- Зовёт стоя перед мордой: руки к хоботу.
function Beast.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s, how = Saddle.call(one, t, left, at)
	how.at = Kit.bone(one.body, "Trunk3").Position + V3(0.3 * one.side, 0, -0.75)
	return s, how
end
function Beast.berth(one: any): CFrame
	return CF(0, 0, -11.3) * A(0, pi, 0)
end

-- Посадка: встал на изгиб хобота, держится за него; мамонт приседает, поднимает и забрасывает; в воздухе разворот, плюхнулся на загривок.
local LIFT, TOSS, SAT = 0.62, 1.2, 1.78
Beast.board = { long = 2.35, root = 0.75, view = 1.45, free = 1.7, sat = SAT, weight = 8, pose = function(one: any, t: number): (string?, number)
	one.body.own.board = t
	one.body.own.glance = 0
	return if t < 2 then "board" else nil, if t < 2 then 0.22 else 0.35
end }
function P.board(o: Kit.Pose, p: number, i: Kit.Info)
	local t = i.own.board or 0
	rest(o, p, i)
	o.x, o.roll, o.look, o.tilt = 0, 0, 0, 0
	local down = hill(t, 0, 0.25, LIFT - 0.05, LIFT + 0.2)
	local lift = keys({ { LIFT - 0.02, 0 }, { 0.9, 0.42 }, { TOSS, 1 }, { TOSS + 0.12, 1.12 }, { 1.6, 0.7 }, { 2.1, 0 } }, t)
	local squat = hill(t, 0.36, 0.56, 0.6, 0.85)
	o.y += -0.45 * squat + 0.14 * hill(t, 0.8, TOSS, TOSS + 0.1, 1.6)
	o.pitch = -0.05 * squat + 0.1 * lift
	o.neck, o.nose = 0, 0.04 * down - 0.08 * squat + 0.18 * lift - 0.2 * hill(t, TOSS + 0.05, TOSS + 0.25, SAT, 2.1)
	-- Сумма наклонов около нуля: изгиб остаётся ступенькой, пока хобот идёт вверх.
	o.Trunk1 = V3(0.3 * down + 0.05 * squat + 2.05 * lift, 0, 0)
	o.Trunk2 = V3(-0.1 * down - 0.35 * lift, 0, 0)
	o.Trunk3 = V3(-0.1 * down - 0.95 * lift, 0, 0)
	o.Trunk4 = V3(-0.1 * down - 1.15 * lift, 0, 0)
	ears(o, 0.35 * squat + 0.7 * lift, 0)
	o.Tail = V3(-0.5 * lift, 0, 0)
end
-- Доля пути к мигу u: разгон за первую долю a, торможение за последнюю b, между ними ровно.
local function glide(u: number, a: number, b: number): number
	local v = 1 / (1 - a / 2 - b / 2)
	return if u < a then v * u * u / (2 * a) elseif u > 1 - b then 1 - v * (1 - u) ^ 2 / (2 * b) else v * (u - a / 2)
end
function Beast.climb(one: any, t: number): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local ride = Saddle.sit(one)
	local stand = one.look.berth(one):Inverse().Position -- где он стоит, в осях мамонта
	local step = hook(b)
	local y0 = stand.Z
	local function v(p: Vector3): Vector3
		return p / k
	end
	-- Стоит на хоботе: стопы на изгибе, таз над ними, руки на хоботе перед ним. Лицом к мамонту: поворот пи.
	local on = ease((t - 0.16) / 0.24)
	local dip = hill(t, 0.36, 0.56, 0.62, 0.85)
	if t <= TOSS or not one.threw then
		one.threw = math.min(t, TOSS) -- миг последнего кадра на хоботе: полёт считается от него, иначе первый кадр полёта короче и таз запинается
	end
	local fly = if t > TOSS then math.clamp((t - one.threw) / (SAT - one.threw), 0, 1) else 0
	local s = Stance.of({}) :: Stance.Spec
	local feet = V3(0, 0, y0):Lerp(step, on) + V3(0, 0.35 * hill(t, 0.1, 0.22, 0.3, 0.42), 0)
	local hip = feet + V3(0, -0.5 * dip - 0.12 * on, 0)
	if fly > 0 then -- бросок: по дуге через темя, на лету разворот
		one.toss = one.toss or feet
		local from, to = one.toss, ride.hip * k
		local q, u = from:Lerp(to, glide(fly, 0.3, 0.2)), glide(fly, 0, 0.2) -- вверх хобот уже разогнал, вбок разгоняет в полёте
		hip = V3(q.X, from.Y + (to.Y - from.Y) * u + 4 * 2.5 * u * (1 - u), q.Z)
	else
		one.toss = feet
	end
	local turn = ease((fly - 0.12) / 0.62)
	local tuck = hill(fly, 0.05, 0.3, 0.5, 0.85)
	local yaw = pi * (1 - turn)
	local face = A(0, yaw, 0)
	s.hip = v(hip)
	s.lean = V3(0.1 * on + 0.22 * dip - 0.12 * tuck, yaw, 0.18 * sin(pi * turn))
	s.back = V3(0.1 * on + 0.35 * dip + 0.25 * tuck, 0, 0)
	s.look = V3(yaw, 0.25 * on - 0.2 * dip - 0.35 * tuck, 0)
	-- Ноги: сперва правая на хобот, за ней левая; в полёте поджаты и врозь.
	local r1, l1 = ease((t - 0.08) / 0.2), ease((t - 0.24) / 0.2)
	local ground = V3(0, 0, y0)
	local function foot(side: number, u: number): Vector3
		local p = (ground + face * V3(0.5 * side, 0, 0)):Lerp(step + face * V3(0.34 * side, 0.02, 0), u) + V3(0, 0.55 * sin(pi * u), 0)
		if fly > 0 then
			local hang = hip + face * V3((0.5 + 0.75 * tuck) * side, 0.15 + 0.85 * tuck, -0.35 * tuck)
			p = p:Lerp(hang, ease(fly / 0.15))
		end
		return p
	end
	local rf, lf = foot(1, r1), foot(-1, l1)
	s.rf, s.lf = v(rf), v(V3(-lf.X, lf.Y, lf.Z))
	s.lt, s.rt = V3(yaw, 0.15, 0), V3(-yaw, 0.15, 0)
	s.lh, s.rh = V3(0.4 + 0.7 * tuck, -0.9 + 1.7 * tuck, -0.7), V3(0.4 + 0.7 * tuck, -0.9 + 1.7 * tuck, -0.7)
	local o: any = { step = true }
	if fly > 0.72 then -- сел: дальше обычная посадка с просадкой
		s = Stance.mix(s, ride, ease((fly - 0.72) / 0.28))
		s.hip = v(hip) -- таз летит по своей дуге до самого седла
	end
	if t >= SAT then
		s = ride
		local slump = hill(t, SAT, SAT + 0.1, SAT + 0.14, SAT + 0.4)
		s.back += V3(0.45 * slump - 0.14 * hill(t, SAT + 0.25, SAT + 0.4, SAT + 0.42, 2.35), 0, 0)
		s.look += V3(0, -0.2 * slump, 0)
		s.hip -= V3(0, 0.05 * slump, 0)
		Saddle.rest(one, s)
	end
	if t < TOSS + 0.02 then -- держится за хобот
		local t3 = Kit.bone(b, "Trunk3")
		local w = 0.92 + 0.08 * ease(t / 0.2)
		o.lh = { at = t3 * V3(0.45 * b.s, 0.5 * b.s, -0.7 * b.s), n = V3(0.4, 0.2, -1), w = w }
		o.rh = { at = t3 * V3(-0.45 * b.s, 0.9 * b.s, -0.7 * b.s), n = V3(-0.4, 0.2, -1), w = ease((t - 0.1) / 0.2) }
	elseif t > SAT - 0.12 then
		local w = ease((t - SAT + 0.12) / 0.2)
		o.lh, o.rh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = w }, { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = w }
	end
	return s, o
end

-- Сход: мамонт опускается на передние, седок перекидывает ногу и съезжает по лопатке спиной к ней.
local QUICK = 1.35 / 1.18 -- сход записан на 1,35 с, а управление отдаётся раньше 1,2: всё движение идёт быстрее
Beast.leave = { long = 1.18, off = 0.4, feet = 0.8, aside = 3, pose = function(one: any, t: number): (string?, number)
	one.body.own.glance = one.side * -0.35 * hill(t, 0.3, 0.7, 5, 6)
	return "lie", 0.42
end }
function Beast.spot(one: any): CFrame -- слезает лицом от мамонта
	return CF(one.side * (one.look.wide + 1.35), 0, 0.2) * A(0, -one.side * pi / 2, 0)
end
function Beast.slide(one: any, t: number): (Stance.Spec, any)
	t *= QUICK
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X = -(one.look.wide + 1.35)
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local S: any = {
		hip = { { 0, ride.hip }, { 0.2, v(-0.3, y + 0.15, z) }, { 0.42, v(-1.5, y - 0.35, z) }, { 0.62, v(-2.75, y * 0.62, 0.3) }, { 0.8, v(X + 0.45, y * 0.2, 0.2) }, { 0.92, v(X + 0.1, -0.25, 0.2) }, { 1.03, v(X, -0.8, 0.2) }, { 1.2, v(X, -0.12, 0.2) }, { 1.35, v(X, 0, 0.2) } },
		lean = { { 0, ride.lean }, { 0.25, V3(-0.05, 0.7, 0) }, { 0.45, V3(-0.35, 1.5, 0) }, { 0.7, V3(-0.4, 1.57, 0) }, { 0.92, V3(0.05, 1.57, 0) }, { 1.05, V3(0.35, 1.57, 0) }, { 1.35, V3(0, 1.57, 0) } },
		back = { { 0, ride.back }, { 0.4, V3(0.1, 0, 0) }, { 0.9, V3(0.1, 0, 0) }, { 1.05, V3(0.35, 0, 0) }, { 1.35, Vector3.zero } },
		look = { { 0, ride.look }, { 0.25, V3(0.9, -0.3, 0) }, { 0.6, V3(1.57, -0.45, 0) }, { 1.05, V3(1.57, -0.2, 0) }, { 1.35, V3(1.1, 0.1, 0) } },
		rf = { { 0, ride.rf }, { 0.16, v(1.5, h + 0.2, z - 1.1) }, { 0.3, v(0, h + 0.75, z - 1.6) }, { 0.44, v(-2.2, h - 0.2, z - 0.85) }, { 0.64, v(-4, y * 0.62 + 0.3, -0.25) }, { 0.8, v(X - 0.55, y * 0.18, -0.25) }, { 0.92, v(X - 0.15, 0, -0.28), hold = true }, { 1.35, v(X, 0, -0.28) } },
		lf = { { 0, ride.lf }, { 0.3, v(2.6, h - 0.9, z + 0.2) }, { 0.44, v(3, h - 0.9, z + 0.35) }, { 0.64, v(3.9, y * 0.62 + 0.1, 0.65) }, { 0.8, v(-X + 0.45, y * 0.18, 0.68) }, { 0.92, v(-X + 0.1, 0, 0.68), hold = true }, { 1.35, v(-X, 0, 0.68) } },
		lt = { { 0, ride.lt }, { 0.45, V3(1.4, 0.15, 0) }, { 1.35, V3(1.57, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.45, V3(-1.4, 0.15, 0) }, { 1.35, V3(-1.57, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.5, V3(0.9, -0.9, 0.3) }, { 0.8, V3(1.2, -0.3, 0) }, { 1.05, V3(0.6, -1.1, -0.6) }, { 1.35, V3(0.3, -1.6, 0) } },
		rh = { { 0, ride.rh }, { 0.5, V3(0.9, -0.9, 0.3) }, { 0.8, V3(1.2, -0.3, 0) }, { 1.05, V3(0.6, -1.1, -0.6) }, { 1.35, V3(0.3, -1.6, 0) } },
	}
	local s = Stance.play(S, t, ride)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = 1 - ease((t - 0.2) / 0.2) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = 1 - ease((t - 0.12) / 0.2) }
	return s, o
end

return Beast :: Kit.Look
