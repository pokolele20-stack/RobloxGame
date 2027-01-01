--!strict
-- Лавовый кабан. Характер: горячее седло. Седок сидит, откинувшись от огненной гривы, по очереди студит ладони, дует на них. Главный миг: рылом докопался до горячего ключа, и пар подбросил обоих.
-- Садятся как на мотоцикл: кабан сел на круп, игрок наступил на его согнутое бедро и перекинул ногу; кабан встал рывком, седло обожгло, подскочил. Слезают боком по опущенному крупу и сбивают дым со штанов.
-- Как скачет кабан на самом деле: ноги короткие, поэтому частит: почти три круга в секунду; задние толкают одна за другой (0 и 0,1), короткий полёт вытянувшись, передние прямые и тоже друг за другом (0,42 и 0,53), полёт собравшись.
--   Спина жёсткая и не гнётся, качается весь: круп вверх, когда стоит на передних. Голова низко, рылом вперёд, и почти не кивает. Рысь быстрая и мелкая, накрест; шаг в четыре такта.
-- Числа в мерках модели (assets/models/lava_babirusa.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Sound = require(script.Parent.Parent.Sound)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp, atan2 = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp, math.atan2
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local Boar: any = {
	toe = 0.2, peel = 0.3, height = 9, run = 36, nose = 6.2, zoom = 16.5, close = 1, bounce = 17, start = 0.7, turn = 0.9, spring = 0.95, room = 12, bye = true, fidget = true, print = 0.8, track = "hoof", bow = 0.25, touch = 0.53,
	seat = V3(0, 4.2, 2.35), grip = { V3(0.5, 5.1, 0.95), V3(0.45, 4.95, 1.2) }, wide = 1.75, hang = V3(2.5, -1.1, -0.8),
	pad = { { -0.4, 4.19, 1.70, 0.00 }, { 0, 4.30, 1.70, 0.00 }, { 0.4, 4.18, 1.70, 0.00 }, { -0.4, 4.07, 1.90, 0.00 }, { 0, 4.30, 1.90, 0.00 }, { 0.4, 4.06, 1.90, 0.00 }, { -0.4, 4.07, 2.10, 0.00 }, { 0, 4.30, 2.10, 0.00 }, { 0.4, 4.07, 2.10, 0.00 }, { -0.4, 4.08, 2.30, 0.00 }, { 0, 4.30, 2.30, 0.00 }, { 0.4, 4.07, 2.30, 0.00 }, { -0.4, 4.04, 2.50, 0.00 }, { 0, 4.30, 2.50, 0.00 }, { 0.4, 4.03, 2.50, 0.00 }, { -0.4, 3.41, 2.70, 0.00 }, { 0.4, 3.42, 2.70, 0.00 }, { -0.4, 3.04, 2.90, 0.00 }, { 0.4, 3.05, 2.90, 0.00 } }, -- гребень посередине мягкий: таз приминает его до 4,3
	legs = { LegFL = { tip = 0.68, heel = 0.24 }, LegFR = { tip = 0.68, heel = 0.24 }, LegBL = { tip = 0.89, heel = 0.03 }, LegBR = { tip = 0.89, heel = 0.03 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.8 + 0.13 * v end, duty = 0.62, high = { F = 0.45, B = 0.4 }, curl = { F = 0.7, B = 0.5 }, off = { LegBL = 0, LegFL = 0.24, LegBR = 0.5, LegFR = 0.74 }, hit = 0.25 } },
		{ name = "trot", gait = { from = 9, rate = function(v) return 1.6 + 0.062 * v end, duty = 0.42, high = { F = 0.65, B = 0.55 }, curl = { F = 0.9, B = 0.65 }, off = { LegFL = 0, LegBR = 0.03, LegFR = 0.5, LegBL = 0.53 }, hit = 0.4 } },
		{ name = "gallop", gait = { from = 18, rate = function(v) return 1.8 + 0.036 * v end, duty = 0.25, high = { F = 0.8, B = 0.75 }, curl = { F = 1.2, B = 0.8 }, off = { LegBL = 0, LegBR = 0.1, LegFL = 0.42, LegFR = 0.53 }, hit = 0.7 } },
	},
	-- Шаг по настоящему кабану: короткая пясть, копыто отрывается последним. Числа сняты tools/preview/gait.py.
	stride = {
		gallop = { B = { roll0 = 0.02, flat = 0.6, from = 0.15, sl = 0.112, ext = 0.922, swing = { { -0.1, V3(-0.562, -0.851, 2.11) }, { 0, V3(0.784, -1.09, 2.02) }, { 0.194, V3(1.13, -1.11, 1.85) }, { 0.405, V3(1.04, -1.2, 1.54) }, { 0.806, V3(0.521, -1.42, 0.85) }, { 0.91, V3(0.655, -0.991, 0.739) }, { 1, V3(0.02, -1.77, 0.489) }, { 1.1, V3(0.654, -0.717, 2.24) } } }, F = { roll0 = 0.02, flat = 0.402, from = 0.15, sl = 0.0232, ext = 0.955, swing = { { -0.1, V3(-0.197, -1.85, 0.885) }, { 0, V3(0.649, -1.75, 1.28) }, { 0.213, V3(1.38, -1.64, 1.29) }, { 0.402, V3(1.59, -1.53, 1.05) }, { 0.789, V3(-0.336, -1.34, -0.368) }, { 0.91, V3(-1.41, -1.02, -1.84) }, { 1, V3(0.02, -2.04, -0.374) }, { 1.1, V3(-1.41, -1.07, -0.478) } } } },
		trot = { B = { roll0 = 0.02, flat = 0.6, from = 0.15, sl = 0.207, ext = 0.95, swing = { { -0.1, V3(0.371, -0.913, 2.12) }, { 0, V3(0.893, -1.54, 1.81) }, { 0.195, V3(1.22, -1.26, 1.87) }, { 0.424, V3(1.18, -1.01, 1.75) }, { 0.734, V3(0.647, -0.944, 1.4) }, { 0.91, V3(-0.135, -0.72, 1.7) }, { 1, V3(0.02, -1.75, 0.602) }, { 1.1, V3(-0.135, -0.636, 2.34) } } }, F = { roll0 = 0.02, flat = 0.458, from = 0.19, sl = -0.166, ext = 0.954, swing = { { -0.1, V3(0.199, -1.37, 1.46) }, { 0, V3(0.803, -1.79, 1.21) }, { 0.237, V3(1.39, -1.5, 1.31) }, { 0.385, V3(1.5, -1.28, 1.24) }, { 0.663, V3(0.376, -1.63, 0.323) }, { 0.91, V3(-0.86, -1.25, -0.33) }, { 1, V3(0.02, -1.96, -0.446) }, { 1.1, V3(-0.861, -1.15, 0.297) } } } },
		walk = { B = { roll0 = 0.02, flat = 0.452, from = 0.15, sl = 0.379, ext = 0.92, swing = { { -0.1, V3(0.673, -0.919, 1.86) }, { 0, V3(0.93, -1.58, 1.67) }, { 0.326, V3(1.19, -1.07, 1.72) }, { 0.688, V3(0.627, -1.31, 1.13) }, { 0.82, V3(0.449, -1.21, 1.12) }, { 0.91, V3(0.0724, -0.983, 1.15) }, { 1, V3(0.02, -1.74, 0.644) }, { 1.1, V3(0.072, -1, 1.43) } } }, F = { roll0 = 0.368, flat = 0.585, from = 0.154, sl = -0.117, ext = 0.893, swing = { { -0.1, V3(1.35, -1.41, 0.809) }, { 0, V3(1.14, -1.87, 0.947) }, { 0.329, V3(1.53, -1.43, 1.23) }, { 0.419, V3(1.35, -1.49, 0.946) }, { 0.64, V3(0.7, -1.61, 0.1) }, { 0.91, V3(0.142, -1.34, -0.429) }, { 1, V3(0.368, -1.86, -0.609) }, { 1.1, V3(0.138, -1.31, -0.158) } } } },
	},
	soft = { Mane = { 3, 0.35, 0.12 }, EarL = { 4, 0.35, 0.3 }, EarR = { 4.3, 0.35, 0.3 }, Tail = { 2, 0.35, 0.35 }, Tail2 = { 2.3, 0.3, 0.5 } },
	poses = {},
}
local P = Boar.poses
local STAND = { walk = { B = 1.4, F = 0.783 }, trot = { B = 1.42, F = 0.667 }, gallop = { B = 1.36, F = 0.629 } } -- куда ступает: вместе со stride

-- Грива одна: пламя дышит. Хвост торчал бы седоку в спину, поэтому он всегда отведён назад. drop: насколько.
local function fire(o: Kit.Pose, lay: number, k: number, t: number)
	o.Mane = V3(0.05 * lay + 0.05 * k * sin(t * 2.3) + 0.03 * k * sin(t * 5.1), 0, 0.05 * k * sin(t * 1.9 + 1))
end
local function tail(o: Kit.Pose, drop: number, sway: number, t: number)
	o.Tail = V3(drop + 0.08 * sway * sin(t * 1.7), 0.5 * sway * sin(t), 0)
	o.Tail2 = V3(0.3 * drop + 0.2 * sway * sin(t * 1.7 - 1), 0.8 * sway * sin(t - 0.9), 0)
end
local function ears(o: Kit.Pose, back: number, flick: number)
	o.EarL, o.EarR = V3(back, 0, 0.25 * back + flick), V3(back, 0, -0.25 * back + flick)
end

-- Стоит: бочка ходит, рыло всё время нюхает.
local function rest(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local breath, lean = sin(t * 2.3), sin(t * 0.67)
	o.x, o.y, o.roll = 0.08 * lean, -0.1 + 0.02 * breath, -0.02 * lean
	o.arch, o.pitch, o.swell = 0.012 * breath, 0.01 * sin(t * 0.8), 0.03 * (1 + breath)
	local glance = sin(t * 0.53) + 0.5 * sin(t * 1.23 + 2)
	local sniff = max(0, sin(t * 0.71 + 1)) ^ 2
	o.neck, o.nose = -0.08 + 0.03 * breath, -0.04 + 0.04 * sin(t * 0.63 + 1) + 0.03 * sniff * sin(t * 17)
	o.look, o.tilt = 0.26 * glance + (i.own.shy or 0), 0.05 * sin(t * 0.8)
	o.bend, o.twist, o.chest, o.yaw, o.z, o.jaw = 0, 0, 0, 0, 0, 0
	fire(o, 0, 1, t)
	tail(o, 0.75, 0.4, t * 1.6)
	ears(o, 0.12, 0.16 * max(0, sin(t * 0.9)) ^ 8 * sin(t * 23))
end
-- Стоит, но не столбом: роется рылом в снегу, выдыхает жаром, встряхивается. Круг 12 с.
local function steam(t: number): number
	return hill(t, 6, 6.1, 6.3, 6.6)
end
local function shaken(o: Kit.Pose, k: number, t: number) -- волна от головы к хвосту
	o.tilt = (o.tilt or 0) + 0.34 * k * sin(t)
	o.look = (o.look or 0) + 0.1 * k * sin(t - 0.3)
	o.twist = (o.twist or 0) + 0.12 * k * sin(t - 0.8)
	o.roll = (o.roll or 0) + 0.07 * k * sin(t - 1.5)
	o.EarL = (o.EarL or Vector3.zero) + V3(0, 0, 0.7 * k * sin(t - 0.6))
	o.EarR = (o.EarR or Vector3.zero) + V3(0, 0, 0.7 * k * sin(t - 0.6))
	o.Mane = (o.Mane or Vector3.zero) + V3(0, 0, 0.1 * k * sin(t - 1))
	o.Tail2 = (o.Tail2 or Vector3.zero) + V3(0, 0.8 * k * sin(t - 2.2), 0)
end
-- Наклон вокруг точки c: она остаётся на месте, остальное качается. Ось корпуса в Chest.
local AXIS = V3(0, 3.404, 0.444)
local FORE, HIND = V3(0, 3.0, -0.96), V3(0, 3.1, 1.85)
local function pivot(o: Kit.Pose, a: number, c: Vector3)
	local p = c - AXIS
	o.pitch = (o.pitch or 0) + a
	o.y = (o.y or 0) + p.Y - (p.Y * cos(a) - p.Z * sin(a))
	o.z = (o.z or 0) + p.Z - (p.Y * sin(a) + p.Z * cos(a))
end
-- Рыло в снегу: down насколько опущено, push толкает вперёд и вверх.
local function root(o: Kit.Pose, down: number, push: number)
	pivot(o, -0.3 * down + 0.05 * push, HIND) -- приседает на передние, круп выше плеч
	o.neck = (o.neck or 0) - 0.24 * down + 0.1 * push
	o.nose = (o.nose or 0) - 0.1 * down + 0.3 * push
	o.z = (o.z or 0) - 0.16 * push
end
function P.idle(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	local t = (i.t + 11.4) % 12
	local down = hill(t, 0.2, 0.6, 2.3, 2.8)
	local push = hill(t, 0.75, 0.95, 1, 1.25) + hill(t, 1.35, 1.55, 1.6, 1.85) + 0.8 * hill(t, 1.95, 2.1, 2.15, 2.4)
	root(o, down, push * down)
	o.look = o.look * (1 - down) + 0.14 * down * sin(t * 2.4)
	local hot = steam(t)
	o.neck += 0.12 * hill(t, 5.5, 5.85, 5.95, 6.1) - 0.1 * hot
	o.jaw = 0.25 * hot
	local back = hill(t, 3.6, 4.1, 4.9, 5.4)
	o.look = o.look * (1 - back) + 1 * back
	o.tilt += 0.1 * back
	shaken(o, hill(t, 8.6, 8.8, 9.3, 9.6), (t - 8.6) * TAU * 3.6)
	if hill(t, 10.2, 10.3, 11, 11.1) > 0.5 then -- роет копытом
		o.fFR = 1
	end
	local paw = hill(t, 10.2, 10.4, 10.9, 11.1)
	if paw > 0 then
		local w = (t - 10.3) * TAU / 0.4
		o.FR, o.cFR = V3(0, 0.15 + 0.35 * max(0, sin(w)), -0.2 - 0.45 * cos(w)) * paw, (0.2 + 0.5 * max(0, sin(w))) * paw
		o.x -= 0.1 * paw
	end
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.12 + 0.035 * wave(p, 0.1, 2)
	o.pitch, o.roll = 0.014 * wave(p, 0.2, 2), 0.045 * wave(p, 0.05)
	o.x, o.bend = -0.06 * wave(p, 0.05), 0.05 * wave(p, 0.28)
	o.FL, o.FR, o.BL, o.BR = V3(0, 0, STAND.walk.F), V3(0, 0, STAND.walk.F), V3(0, 0, STAND.walk.B), V3(0, 0, STAND.walk.B)
	o.neck, o.nose = -0.14 + 0.04 * wave(p, 0.36, 2), -0.08 + 0.03 * wave(p, 0.42, 2)
	o.look, o.tilt = 0.05 * sin(i.t * 1.3) + (i.own.shy or 0), 0.04 * wave(p, 0.1)
	fire(o, 0.5, 1, i.t)
	tail(o, 0.75, 0.35, TAU * p)
	ears(o, 0.2, 0)
end
function P.trot(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.18 + 0.075 * wave(p, 0.42, 2)
	o.pitch, o.roll = -0.01 + 0.025 * wave(p, 0.28, 2), 0.04 * wave(p, 0.2)
	o.FL, o.FR, o.BL, o.BR = V3(0, 0, STAND.trot.F), V3(0, 0, STAND.trot.F), V3(0, 0, STAND.trot.B), V3(0, 0, STAND.trot.B)
	o.bend = 0.04 * wave(p, 0.25)
	o.neck, o.nose = -0.2 + 0.05 * wave(p, 0.52, 2), -0.08 + 0.04 * wave(p, 0.6, 2)
	o.tilt = 0.03 * wave(p, 0.3)
	fire(o, 1.5, 1, i.t * 1.4)
	tail(o, 0.7, 0.3, TAU * p)
	ears(o, 0.4, 0)
end
-- Таран: голова низко, рылом вперёд; круп подбрасывает, плечи идут почти ровно, и передние под грузом прямые.
function P.gallop(o: Kit.Pose, p: number, i: Kit.Info)
	local on = 0.8 + 0.2 * clamp((i.speed - 20) / 16, 0, 1)
	local turn = min(abs(i.turn), 2)
	o.y = -0.1 - 0.05 * turn + on * 0.19 * wave(p, 0.76)
	o.z = -0.08 * wave(p, 0.35)
	o.pitch = on * 0.135 * wave(p, 0.3) - 0.02 + 0.03 * turn
	o.arch = 0.015 + on * 0.06 * wave(p, 0.9)
	o.roll = 0.03 * wave(p, 0.06)
	o.BL, o.BR, o.FL, o.FR = V3(0.08, 0, STAND.gallop.B), V3(0.08, 0, STAND.gallop.B), V3(0, 0, STAND.gallop.F), V3(0, 0, STAND.gallop.F)
	o.neck = -0.2 - on * 0.1 * wave(p, 0.3)
	o.nose = 0.02 - on * 0.05 * wave(p, 0.35)
	o.tilt, o.jaw = 0.03 * wave(p, 0.12), 0.1
	fire(o, 3, 1.2, i.t * 2)
	tail(o, 0.85 + 0.12 * wave(p, 0.6), 0.16, TAU * p)
	ears(o, 0.75, 0.06 * wave(p, 0.7))
end
-- Сел на круп, как пёс: q от 0 до 1.
local function squat(o: Kit.Pose, q: number)
	pivot(o, 0.36 * q, FORE)
	o.y -= 0.1 * q
	o.z += 0.5 * q -- оседает назад, на пятки
	o.neck = (o.neck or 0) - 0.2 * q
	o.nose = (o.nose or 0) - 0.1 * q
	o.FL, o.FR, o.BL, o.BR = nil, nil, nil, nil -- копыта стоят, где стояли: приседает над ними
	o.Tail = (o.Tail or Vector3.zero) + V3(0.55 * q, 0, 0)
	o.Mane = (o.Mane or Vector3.zero) + V3(-0.5 * q, 0, 0) -- пламя отклоняется от седока
end
-- Прыжок: поджался комком, вытянул передние, плюх. На бегу ниже.
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	local fast = clamp(i.speed / Boar.run, 0, 1)
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	local tuck = { { 0, V3(0, 0.3, 0.2) }, { 0.22, V3(0, 0.95, 0.25) }, { 0.5, V3(0, 0.85, -0.25) }, { 0.8, V3(0, 0.35, -0.5) }, { 1, V3(0, 0.16, -0.3) } }
	o.FL, o.FR = keys(tuck, u + 0.03), keys(tuck, u - 0.04)
	o.cFL = keys({ { 0, 0.5 }, { 0.22, 1.5 }, { 0.5, 1.1 }, { 0.8, 0.15 }, { 1, 0 } }, u)
	o.cFR = o.cFL
	local back = { { 0, V3(0, 0, 0.45) }, { 0.18, V3(0, 0.2, 0.75) }, { 0.42, V3(0, 0.75, 0.55) }, { 0.68, V3(0, 0.85, 0) }, { 0.9, V3(0, 0.5, -0.3) }, { 1, V3(0, 0.16, -0.3) } }
	o.BL, o.BR = keys(back, u), keys(back, u - 0.05)
	-- Прыгнул, пока на снегу были передние: задние в воздухе. Они догибаются под круп и сразу бьют назад, как толчок.
	local shove = { { 0, V3(0, 1.1, -0.35) }, { 0.17, V3(0, 1.15, -0.35) }, { 0.36, V3(0, 0.1, 1.2) }, { 0.54, V3(0, 0.75, 0.5) }, { 0.68, V3(0, 0.85, 0) }, { 0.9, V3(0, 0.5, -0.3) }, { 1, V3(0, 0.16, -0.3) } }
	o.BL = o.BL:Lerp(keys(shove, u), i.own.shoveL or 0)
	o.BR = o.BR:Lerp(keys(shove, u - 0.02), i.own.shoveR or 0)
	o.cBL = keys({ { 0, 0.7 }, { 0.18, 1 }, { 0.45, 1.1 }, { 0.7, 0.8 }, { 0.9, 0.2 }, { 1, 0 } }, u)
	o.cBR = o.cBL
	local bent = keys({ { 0, 1.5 }, { 0.17, 1.5 }, { 0.36, 0.7 }, { 0.54, 1.1 }, { 0.7, 0.8 }, { 0.9, 0.2 }, { 1, 0 } }, u)
	o.cBL += (bent - o.cBL) * (i.own.shoveL or 0)
	o.cBR += (bent - o.cBR) * (i.own.shoveR or 0)
	o.pitch = keys({ { 0, 0.14 - 0.16 * fast }, { 0.2, 0.2 - 0.08 * fast }, { 0.55, 0 }, { 0.8, -0.16 }, { 1, -0.08 } }, u)
	o.y = keys({ { 0, -0.3 + 0.08 * fast }, { 0.2, -0.1 }, { 0.6, 0 }, { 1, -0.1 } }, u)
	o.neck, o.nose = keys({ { 0, 0 }, { 0.3, 0.12 }, { 0.65, -0.05 }, { 1, -0.25 } }, u), keys({ { 0, 0 }, { 0.3, 0.1 }, { 0.7, -0.1 }, { 1, -0.1 } }, u)
	o.jaw = 0.25
	fire(o, keys({ { 0, 3 }, { 0.5, 0 }, { 1, -4 } }, u), 1, i.t * 2)
	tail(o, keys({ { 0, 0.9 }, { 0.5, 0.7 }, { 1, 0.3 } }, u), 0.2, i.t * 6)
	ears(o, keys({ { 0, 0.5 }, { 0.5, 0 }, { 1, -0.5 } }, u), 0)
end
-- В миг отрыва запоминает, какая задняя уже была в воздухе.
function Boar.finish(_: Kit.Pose, b: any, _: number)
	if b.state == "air" and not b.own.flew then
		for _, l in b.legs do
			if not l.front then
				b.own[if l.side < 0 then "shoveL" else "shoveR"] = if l.mode == "on" then 0 else 1
			end
		end
	end
	b.own.flew = if b.state == "air" then 1 else nil
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.y -= 0.34
	o.FL, o.FR, o.BL, o.BR = V3(0.12, 0, -0.15), V3(0.12, 0, -0.15), V3(0.1, 0, 0), V3(0.1, 0, 0)
	o.neck -= 0.14
end
-- Ждёт седока и отпускает его: own.squat насколько сел.
function P.lie(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.x, o.roll = 0, 0
	squat(o, i.own.squat or 0)
	o.look, o.tilt = i.own.glance or 0, -0.12 * (i.own.glance or 0)
end

---------------------------------------------------------------------------
-- Жар: пар из-под копыт и из ноздрей, искры
---------------------------------------------------------------------------
local CLOD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 0.55, life = 0.55, speed = 20, spread = 24, gravity = 75 }
local HISS: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DCE9F5"), size = 0.9, life = 0.5, speed = 6, smoke = true, spread = 30, gravity = -6 }
local SPARK: Make.Burst = { color = Color3.fromHex("FFD64A"), color2 = Color3.fromHex("FF5A1F"), size = 0.4, life = 0.5, speed = 17, spread = 40, gravity = 40, glow = 1 }
local BREATH: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("FFD9B8"), size = 0.8, life = 0.55, speed = 9, smoke = true, spread = 13, gravity = -4 }
local JET: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("E3EEF8"), size = 2, life = 0.42, speed = 17, smoke = true, spread = 17, gravity = -4 }
local CLOUD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("D5E4F2"), size = 2.6, life = 0.8, speed = 13, smoke = true, spread = 70, gravity = 8 }
local SMOKE: Make.Burst = { color = Color3.fromHex("F3F6FA"), color2 = Color3.fromHex("B9C4D2"), size = 0.55, life = 0.6, speed = 4, smoke = true, spread = 35, gravity = -5 }
local function ring(base: CFrame, far: number, count: number, each: number, o: Make.Burst)
	for a = 0, count - 1 do
		local way = (a + 0.37) / count * TAU
		Fx.burst(base * CF(sin(way) * far, 0.1, cos(way) * far * 1.2), each, o)
	end
end
local function snort(b: any, base: CFrame, n: number)
	local nose = base * Kit.bone(b, "Head") * CF(V3(0, -1, -2.6) * b.s)
	Fx.burst(nose * A(-pi / 2 - 0.3, 0, 0.45), n, BREATH)
	Fx.burst(nose * A(-pi / 2 - 0.3, 0, -0.45), n, BREATH)
end
function Boar.footfall(b: any, name: string, at: Vector3, _: number, tools: any)
	local fast = clamp(b.info.speed / Boar.run, 0, 1)
	if fast > 0.35 then
		local side = if string.sub(name, 5, 5) == "R" then 1 else -1
		local from = CF(at) * A(0, b.yaw, 0)
		if string.sub(name, 4, 4) == "F" then
			Fx.burst(from * CF(0, 0.1, 0) * A(0.5, 0, -0.5 * side), math.ceil(3 * fast), SPARK)
			Fx.burst(from * CF(0, 0.2, 0), 2, HISS)
			tools.hear(at, "land", 1, 0.06 + 0.12 * fast)
		else
			Fx.burst(from * CF(0, 0.2, 0.3) * A(0.9, 0, 0), math.ceil(2 + 4 * fast), CLOD)
		end
	end
end
function Boar.thud(one: any, power: number, tools: any)
	local base: CFrame = one.at
	ring(base, 2.6, 7, 3, CLOD)
	ring(base, 1.6, 5, 2, HISS)
	tools.hear(base.Position, "land", 0.9, 0.5 * power)
	if one.own then
		Fx.shake(0.18 * power)
	end
end

---------------------------------------------------------------------------
-- Трюк: гейзер
---------------------------------------------------------------------------
local LONG = 4.2
local DIG = { 0.4, 0.8, 1.2 } -- рывки рылом вперёд и вверх
local BLOW, CUT, LAND = 1.58, 2.6, 3.1 -- рвануло, струя кончилась, плюхнулся
local RISE = { { BLOW, 0 }, { BLOW + 0.1, 0.3 }, { BLOW + 0.3, 2 }, { BLOW + 0.48, 2.65 }, { BLOW + 0.7, 2.35 }, { BLOW + 0.9, 2.62 }, { CUT, 2.5, hold = true } }
local function high(t: number): number
	if t <= BLOW or t >= LAND then
		return 0
	end
	return if t < CUT then keys(RISE, t) else 2.5 * (1 - ((t - CUT) / (LAND - CUT)) ^ 2) -- струя кончилась: падает
end
-- Верх струи гуляет по кругу, кабан на ней догоняет: lag секунд назад.
local function sway(t: number, lag: number): Vector3
	local w = (t - lag - BLOW) * 5.4
	local k = hill(t - lag, BLOW + 0.1, BLOW + 0.4, CUT - 0.1, CUT + 0.15)
	return V3(0.42 * sin(w), 0, 0.3 * sin(w * 0.5 + 0.6)) * k
end
local LAG = 0.13
-- Рывок: wind оседает назад и ниже, heave выбрасывает плечи и рыло вперёд и вверх. side: в какую сторону летит ком.
local function jerk(t: number): (number, number, number)
	local wind, heave, side = 0, 0, 0
	for n, at in DIG do
		local w, h = hill(t, at - 0.22, at - 0.07, at - 0.04, at + 0.04), hill(t, at - 0.05, at + 0.06, at + 0.1, at + 0.25) * (if n == 3 then 1.08 else 1)
		wind, heave, side = wind + w, heave + h, side + h * (if n % 2 == 1 then 1 else -1)
	end
	return wind, heave, side
end
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	rest(o, p, i)
	local calm = 1 - hill(t, 0, 0.25, 4, LONG)
	o.x, o.roll, o.look, o.tilt = o.x * calm, o.roll * calm, o.look * calm, o.tilt * calm
	local down = hill(t, 0, 0.18, 1.32, 1.46)
	local wind, heave, side = jerk(t)
	local first = i.own.view or 1 -- первый ком летит туда, откуда смотрит игрок
	root(o, 0.75 * down + 0.3 * wind - 0.35 * heave, 0)
	pivot(o, 0.13 * heave, HIND) -- плечи вверх, задние держат
	o.y += -0.12 * wind + 0.1 * heave
	o.z += 0.3 * wind - 0.44 * heave
	o.neck += -0.12 * wind + 0.34 * heave
	o.nose += -0.12 * wind + 0.42 * heave
	o.look -= 0.5 * side * first
	o.tilt += 0.3 * side * first
	o.roll += 0.06 * side * first
	o.twist = (o.twist or 0) - 0.1 * side * first
	-- Замер: под ним гудит, уши торчком, смотрит под себя.
	local hark = hill(t, 1.38, 1.48, BLOW - 0.02, BLOW + 0.06)
	o.neck += 0.1 * hark
	o.look += 0.35 * hark
	o.x += 0.03 * hark * sin(t * 47)
	ears(o, 0.1 - 0.4 * hark, 0)
	local up = high(t)
	local fly = hill(t, BLOW, BLOW + 0.16, CUT + 0.1, LAND)
	local sink = hill(t, LAND - 0.01, LAND + 0.15, LAND + 0.3, LAND + 0.72)
	i.own.soar = 0.12 * up -- камера остаётся внизу: видно и струю, и высоту
	-- На струе: балансирует бочкой, ноги ищут опору, как будто плывёт.
	local w = (t - BLOW) * 5.2
	o.y += up - 0.75 * sink - 0.2 * hill(t, 1.38, 1.52, BLOW, BLOW + 0.1)
	local off, was = sway(t, LAG), sway(t, LAG + 0.1)
	o.x += off.X
	o.z += off.Z
	o.roll += -0.55 * (off.X - was.X) / 0.1 * 0.16 - 0.3 * off.X -- струя уходит из-под бока: кренится в неё и догоняет
	o.pitch += 0.6 * off.Z + 0.26 * hill(t, BLOW, BLOW + 0.16, BLOW + 0.26, BLOW + 0.5) - 0.1 * hill(t, CUT, CUT + 0.2, LAND - 0.1, LAND + 0.2)
	o.yaw += 0.22 * fly * sin(w * 0.55)
	o.neck += 0.2 * hill(t, BLOW, BLOW + 0.15, BLOW + 0.5, CUT) - 0.3 * hill(t, CUT - 0.1, CUT + 0.05, CUT + 0.12, LAND) - 0.2 * sink
	o.nose += 0.1 * fly - 0.1 * sink
	o.look += 0.35 * fly * sin(w * 0.8)
	o.jaw = 0.4 * fly + 0.25 * sink
	if fly > 0 then
		o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
		local q = (t - BLOW) * TAU * 2.1
		local reach = hill(t, CUT + 0.02, CUT + 0.2, LAND, LAND + 0.1) -- к земле: все четыре врозь
		local function leg(late: number, side: number): (Vector3, number)
			local c, n = cos(q - late), sin(q - late)
			return V3(0.1 * side, (0.42 + 0.3 * max(0, n)) * (1 - reach) + 0.12 * reach, 0.62 * c * (1 - reach)) * fly + V3(0.35 * reach, 0, 0), (0.55 + 0.6 * max(0, n)) * (1 - reach) * fly
		end
		o.FL, o.cFL = leg(0, 1)
		o.FR, o.cFR = leg(pi, 1)
		o.BL, o.cBL = leg(pi + 0.5, 1)
		o.BR, o.cBR = leg(0.5, 1)
		o.FL -= V3(0, 0, 0.35 * reach)
		o.FR -= V3(0, 0, 0.35 * reach)
		o.BL += V3(0, 0, 0.3 * reach)
		o.BR += V3(0, 0, 0.3 * reach)
	else
		o.FL, o.FR, o.BL, o.BR = V3(0.35 * sink, 0, -0.35 * sink), V3(0.35 * sink, 0, -0.35 * sink), V3(0.35 * sink, 0, 0.3 * sink), V3(0.35 * sink, 0, 0.3 * sink)
	end
	tail(o, 0.8 + 0.5 * sink - 0.3 * fly, 0.5, i.t * 5)
	ears(o, 0.1 - 0.5 * hark + 0.7 * hill(t, BLOW, BLOW + 0.1, BLOW + 0.3, BLOW + 0.5) - 0.6 * hill(t, CUT + 0.05, CUT + 0.25, LAND, LAND + 0.1), 0.1 * fly * sin(w * 3))
	fire(o, 2 * fly - 5 * heave, 1 + fly, i.t * 2)
	shaken(o, 0.9 * hill(t, LAND + 0.45, LAND + 0.6, LAND + 0.88, LAND + 1.08), (t - LAND) * TAU * 3.7)
end
Boar.trick = { long = LONG, sound = (BLOW + 0.1) / LONG, event = "big" }

-- Комья, которые вышибло из-под брюха: летят по дуге и тают в снегу.
local function rubble(one: any, t: number, tools: any)
	local age = t - BLOW
	for n = 1, 6 do
		local key = "clod" .. n
		local way = n * TAU / 6 + 0.5
		local fast, rise = 7 + 1.7 * (n % 3), 24 + 4 * (n * 5 % 4)
		local long = 2 * rise / 90
		if age <= 0 or age >= long + 0.5 then
			if one.props[key] then
				tools.bare(one, key)
			end
			continue
		end
		local u = min(age, long)
		local size = (0.75 + 0.2 * (n % 3)) * (1 - ease((age - long - 0.1) / 0.4))
		tools.lump(one, key, V3(1, 0.85, 1) * max(0.02, size), one.at * CF(sin(way) * (1 + fast * u), max(0.2 * size, rise * u - 45 * u * u), cos(way) * (1 + fast * u)) * A(u * 9 + n, n, u * 6))
	end
end
-- Комья рытья: рыло вывернуло ком снега и камень, они летят вбок и назад, их видно и с камеры игрока.
local STONE = Color3.fromHex("5B4A55")
local function spade(one: any, t: number, tools: any)
	local s = one.body.s
	for n, at in DIG do
		local age = t - at - 0.01
		local side = (if n % 2 == 1 then 1 else -1) * (one.body.own.view or 1)
		for k = 1, 2 do
			local key = "dig" .. k .. n
			local rise, fast = 25 - 3 * k, 13 + 3.5 * k
			local long = 2 * rise / 80
			if age <= 0 or age >= long + 0.35 or t > BLOW + 0.25 then
				if one.props[key] then
					tools.bare(one, key)
				end
				continue
			end
			local u = min(age, long)
			local size = (if k == 1 then 1.55 else 0.85) * min(1, 0.45 + age / 0.08) * (1 - ease((age - long) / 0.35))
			local p = V3(side * (0.7 * s + fast * u), 0.5 * s * (1 - u / long) + rise * u - 40 * u * u + 0.12, -4.4 * s + (5 + 3 * k) * u)
			tools.lump(one, key, V3(1, 0.8, 1.1) * max(0.02, size), one.at * CF(p) * A(u * 8, n + k, side * u * 9), if k == 2 then STONE else nil)
		end
	end
end
-- Столб лавы: две пряди вытянутых капель обвивают друг друга и бегут вверх внахлёст, верх всегда у брюха, там они расплёскиваются в стороны. Под ними проталина, она гаснет, когда кабан лёг.
local HOT = { Color3.fromHex("FFD94A"), Color3.fromHex("FF9A24"), Color3.fromHex("FF6A1C") }
local BELLY = V3(0, 2.45, 0.5) -- низ брюха в модели
local STEM, FLOW, SPLASH = 10, 1.9, 8 -- капель в столбе, столбов в секунду, брызг
local function geyser(one: any, t: number, tools: any)
	local b = one.body
	local s = b.s
	local at: CFrame = one.at * CF(0, 0, BELLY.Z * s)
	local melt = hill(t, 1.36, BLOW + 0.12, LAND + 0.1, LAND + 0.7)
	if melt > 0 then
		local wide = (0.5 + 0.5 * ease((t - BLOW + 0.04) / 0.14)) * melt * (1 + 0.05 * sin(t * 31))
		tools.lump(one, "melt", V3(3.4 * wide, 0.34, 3.1 * wide) * s, at * CF(0, 0.02, 0) * A(0, 0.4, 0), HOT[2])
		tools.lump(one, "core", V3(2.2 * wide, 0.5, 2 * wide) * s, at * CF(0, 0.02, 0) * A(0, 1.3, 0), HOT[1])
	elseif one.props.melt then
		tools.bare(one, "melt")
		tools.bare(one, "core")
	end
	local age = t - BLOW
	local belly: Vector3 = at:ToObjectSpace(one.at * b.body * CF(BELLY * s)).Position -- где брюхо в этом кадре
	local lead = sway(t, 0) * s
	local top = belly.Y * ease(age / 0.07)
	local foot = top * ease((t - CUT + 0.16) / 0.2) -- источник иссяк: низ столба уходит вверх
	local function line(u: number): Vector3 -- середина столба: у земли стоит, верх гуляет
		local tip = V3((belly.X + lead.X) / 2, 0, (belly.Z + lead.Z) / 2)
		return V3(tip.X * u * u + 0.07 * s * sin(u * 5 - t * 14), foot + (top - foot) * u, tip.Z * u * u)
	end
	local live = age > 0 and top - foot > 0.15
	local strand = STEM / 2
	for n = 1, STEM do
		local key = "stem" .. n
		if not live then
			if one.props[key] then
				tools.bare(one, key)
			end
			continue
		end
		local two = n % 2
		local u = ((math.floor((n - 1) / 2) + 0.5 * two) / strand + age * FLOW) % 1
		local wide = (0.85 + 0.65 * (1 - u) ^ 2 + 0.35 * u ^ 3) * (1 + 0.1 * sin(t * 23 + n * 2)) * s
		local long = max((top - foot) / strand * 1.75, 0.5 * wide)
		local edge = min(1, u / 0.1, (1 - u) / 0.1) -- у земли и у брюха рождается и тает, внутри проталины и брюха
		local p, q = line(u), line(min(1, u + 0.05))
		local turn = u * 5 - t * 9 + two * pi
		local axis = CFrame.lookAt(p, q + V3(0, 0.01, 0), V3(0, 0, 1)) * A(-pi / 2, 0, 0)
		tools.lump(one, key, V3(wide, long, wide) * max(0.05, 0.35 + 0.65 * edge), at * axis * CF(0.24 * s * sin(turn), 0, 0.24 * s * cos(turn)) * A(0, n + t * 5, 0), HOT[if two == 1 then 1 + n % 4 // 2 else 3])
	end
	for n = 1, SPLASH do
		local key = "splash" .. n
		local round = age * 2.6 - (n * 3 % SPLASH) / SPLASH - 0.12
		local born = BLOW + (math.floor(round) + (n * 3 % SPLASH) / SPLASH + 0.12) / 2.6
		if round < 0 or born > CUT then
			if one.props[key] then
				tools.bare(one, key)
			end
			continue
		end
		local u = round % 1
		local way = (n + 0.37 * math.floor(round)) / SPLASH * TAU
		local far = (0.35 + 2.5 * (1 - (1 - u) ^ 1.7)) * s
		local y = belly.Y - 0.25 * s - 3.4 * u * u * s
		local tip = atan2(6.8 * u, 4.2 * (1 - u) + 0.6) -- летит носом по своему пути
		local size = V3(0.62, 0.6, 1.35 - 0.5 * u) * (0.85 + 0.15 * (n % 3)) * s * max(0.02, min(1, 0.4 + u / 0.12) * (1 - ease((u - 0.55) / 0.45)))
		tools.lump(one, key, size, at * CF(belly.X + sin(way) * far, max(0.15, y), belly.Z + cos(way) * far) * A(0, way, 0) * A(tip, 0, 0), HOT[1 + n % 3])
	end
end
function Boar.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local late = t - 0.05
	local wind, heave = jerk(late)
	local hark = hill(t, 1.4, 1.5, BLOW - 0.02, BLOW + 0.1)
	local kick = hill(late, BLOW, BLOW + 0.14, BLOW + 0.26, BLOW + 0.5)
	local fly = hill(late, BLOW, BLOW + 0.2, CUT + 0.1, LAND + 0.02)
	local drop = hill(late, CUT + 0.02, CUT + 0.2, LAND - 0.12, LAND + 0.16)
	local sink = hill(t, LAND + 0.02, LAND + 0.14, LAND + 0.24, LAND + 0.6)
	local w = (late - BLOW) * 5.2
	local fan = hill(t, LAND + 0.5, LAND + 0.68, LONG - 0.28, LONG - 0.03)
	s.back += V3(0.4 * heave - 0.16 * wind + 0.34 * hark + 0.4 * kick - 0.3 * drop + 0.5 * sink - 0.1 * fan, 0.45 * hark, -0.2 * hark - 0.2 * fly * sin(w))
	s.lean += V3(0.16 * heave - 0.06 * wind + 0.12 * kick - 0.12 * drop, 0, -0.12 * fly * sin(w))
	s.look += V3(0.7 * hark + 0.5 * fly * sin(w * 0.8) * (1 - drop), -0.45 * heave + 0.12 * wind - 0.55 * hark - 0.4 * fly * (1 - drop) + 0.35 * drop - 0.3 * sink + 0.12 * fan, 0)
	for _, key in { "lf", "rf" } do -- ноги разлетаются, на спуске задраны вперёд
		local q = s :: any
		q[key] += V3(0.3 * fly + 0.3 * kick, 0.1 * fly + 0.3 * drop, -0.3 * drop + 0.25 * kick)
	end
	hands.lh = { free = fan }
	s.lh = s.lh:Lerp(V3(0.05 + 0.3 * sin(t * 17), 0.35, -1.05), fan) -- обмахивается
	hands.rh = { free = drop }
	s.rh = s.rh:Lerp(V3(0.75, 1.75, -0.1), drop)
	Saddle.rest(one, s, 0.16 * kick + 0.1 * fly + 0.22 * drop)
	spade(one, t, tools)
	rubble(one, t, tools)
	geyser(one, t, tools)
	local list = b.own
	if u < 0.03 then
		list.lit, list.jet = 0, 0
	end
	local n = 0
	local function on(second: number, run: () -> ())
		n += 1
		if t >= second and list.lit == n - 1 then
			list.lit = n
			run()
		end
	end
	local belly = base * CF(0, 0.3, 0.5 * b.s)
	for k, at in DIG do
		on(at - 0.02, function()
			local snout = base * CF(0, 0.3, -4.6 * b.s)
			Fx.burst(snout * A(-0.7, 0, 0.5), 6 + 2 * k, CLOD)
			Fx.burst(snout * A(-0.7, 0, -0.5), 6 + 2 * k, CLOD)
			if k > 1 then
				Fx.burst(snout, 2 * k, SPARK)
			end
			tools.hear(snout.Position, "snow_out", 1.3 - 0.1 * k, 0.45)
			Kit.hit(b, 1.5 * b.s)
		end)
	end
	on(1.4, function() -- гудит под землёй
		Fx.burst(belly, 8, HISS)
		tools.hear(base.Position, "bo_fall", 0.55, 0.7)
		if one.own then
			Fx.shake(0.25)
		end
	end)
	on(BLOW, function()
		ring(belly, 1.3, 8, 4, CLOD)
		Fx.burst(belly, 16, JET)
		Fx.burst(belly, 18, SPARK)
		ring(belly, 1.8, 6, 2, CLOUD)
		tools.hear(base.Position, "snow_out", 0.55, 1)
		tools.hear(base.Position, "land", 0.6, 0.9)
		if one.own then
			Fx.shake(0.7)
		end
	end)
	on(LAND, function()
		Kit.hit(b, 6 * b.s)
		ring(base, 2.4, 9, 4, CLOD)
		ring(base, 2, 6, 2, CLOUD)
		tools.hear(base.Position, "land", 0.6, 1)
		tools.hear(base.Position, "bo_fall", 1, 0.5)
		if one.own then
			Fx.shake(0.55)
		end
	end)
	on(LAND + 0.5, function()
		tools.hear(base.Position, "snow_shake", 0.9, 0.5)
	end)
	on(LAND + 0.98, function()
		snort(b, base, 6)
		Sound.voice(b.rig.id, "puff", base.Position, 1)
	end)
	if t > BLOW and t < CUT + 0.06 and (t - BLOW) * 22 > (list.jet or 0) then -- струя: новый клуб каждые 0,045 с
		list.jet = (t - BLOW) * 22 + 1
		local weak = 1 - ease((t - CUT + 0.2) / 0.26)
		Fx.burst(belly, math.ceil(3 * weak + 0.01), JET)
		if list.jet % 4 < 1 then
			Fx.burst(belly, 2, SPARK)
			Fx.burst(base * CF(0, high(t) * b.s * 0.9, 0.3), 3, CLOUD)
		end
	end
end

---------------------------------------------------------------------------
-- Седок: откинулся от огня, ноги вперёд, ладони студит по очереди
---------------------------------------------------------------------------
local BLOWN = V3(-0.3, 0.42, -0.98) -- ладонь у рта
function Boar.sit(one: any, hands: any, dt: number): Stance.Spec
	local s = Saddle.sit(one)
	local b = one.body
	local i, p = b.info, b.phase
	local go = ease((clamp(i.speed / Boar.run, 0, 1) - 0.3) / 0.4)
	local air = one.air > 0
	local beat = if air then 0 else go * one.force
	s.back += V3(-0.16 - 0.08 * go + 0.08 * beat * wave(p, 0.35), 0, 0.03 * beat * wave(p, 0.1))
	s.lean += V3(-0.08, 0, 0)
	s.look += V3(0, 0.06, 0)
	s.lf += V3(0, 0.05 * beat * wave(p, 0.62), 0)
	s.rf += V3(0, 0.05 * beat * wave(p, 0.58), 0)
	-- Только что сел: седло обожгло, подскочил на руках и трясёт правой ладонью. Управление уже у игрока.
	if one.phase == "ride" and one.t < 1.5 and not air and not one.trick then
		local t: number = one.t
		local hot, fan = hill(t, 0.02, 0.13, 0.16, 0.34), hill(t, 0.14, 0.28, 1.05, 1.4)
		if t > 0.03 and not one.hits.hiss then
			one.hits.hiss = true
			Fx.burst(one.at * Kit.seat(b) * CF(0, 0.2, 0.3), 5, SMOKE)
		end
		s.hip += V3(0, 0.5 * hot, 0)
		s.lf += V3(0.1, 0.1, -0.15) * hot
		s.rf += V3(0.1, 0.1, -0.15) * hot
		s.back += V3(0.35 * hot, 0, 0.06 * fan)
		s.look += V3(0.25 * fan, 0.25 * hot - 0.35 * fan * (1 - go), 0)
		hands.rh = { free = fan }
		s.rh = s.rh:Lerp(V3(0.75 + 0.1 * sin(t * 26), 0.1 + 0.25 * sin(t * 26), -0.6), fan)
		one.cool = 0
	end
	-- Горячо: одна ладонь держит, другую трясёт на ветру. Стоит: дует на неё.
	local free = if air or one.trick or one.phase ~= "ride" then 0 else 1
	one.cool = (one.cool or 0) + (free - (one.cool or 0)) * (1 - exp(-dt * (if free > 0 then 5 else 16)))
	local k: number = one.cool
	if k > 0.01 and not (one.gesture and one.calm > 0) then
		local t = (b.t + one.seed) % 3.4
		for side = -1, 1, 2 do
			local w = (if side < 0 then hill(t, 0.2, 0.5, 1.15, 1.5) else hill(t, 1.9, 2.2, 2.85, 3.2)) * k
			if w > 0 then
				local key = if side < 0 then "lh" else "rh"
				local flap = sin(b.t * 24)
				local shake = V3(0.75 + 0.1 * flap, 0.15 + 0.2 * flap, -0.55)
				hands[key] = { free = w }
				local q = s :: any
				q[key] = q[key]:Lerp(BLOWN:Lerp(shake, go), w)
				s.look += V3(-0.1 * side * (1 - go), -0.12 * (1 - go), 0) * w
				s.back += V3(0, -0.12 * side * go, 0.06 * side * go) * w
			end
		end
	end
	return s
end

---------------------------------------------------------------------------
-- Посадка: как на мотоцикл
---------------------------------------------------------------------------
-- Ступенька: согнутое бедро севшего кабана со стороны игрока, в осях земли, отражено на левый бок.
local function thigh(one: any): Vector3
	local p = (Kit.bone(one.body, if one.side > 0 then "LegBR2" else "LegBL2") * CF(V3(one.side * 0.3, 0.3, -0.05) * one.body.s)).Position
	return V3(-abs(p.X), p.Y, p.Z)
end
local OUT = 1.65 -- от бока до игрока: броня на ляжке шире спины, ближе она ходит сквозь него
function Boar.berth(one: any): CFrame
	return (CF(-(one.look.wide + OUT), 0, one.look.seat.Z * one.body.s) * A(0, -pi / 2, 0)):Inverse()
end
function Boar.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local own = one.body.own
	own.squat, own.glance = ease(1 - (left - 0.05) / 0.4), 0
	local s, how = Saddle.call(one, t, left, at)
	local touch, burnt = hill(left, 0.2, 0.3, 0.38, 0.6), hill(left, -0.2, 0, 0.1, 0.24) -- потрогал бок, отдёрнул
	s.rh = s.rh:Lerp(V3(0.2, -0.35, -1.45), touch):Lerp(V3(0.5 + 0.1 * sin(t * 30), -0.5, -0.7), burnt)
	s.back += V3(0.16 * touch - 0.1 * burnt, 0, 0)
	s.look += V3(0, -0.25 * touch, 0)
	-- Разворачивается рядом с игроком: отводит бивни от него.
	local by = (one.at :: CFrame):PointToObjectSpace(one.root.Position) / one.body.s
	own.shy = 0.9 * clamp(by.X / 0.8, -1, 1) * ease(1.6 - (V3(by.X, 0, by.Z + 3.6).Magnitude - 1) / 2)
	how.reach = 0
	return s, how
end
local STEP, SAT, UP = 0.26, 0.86, 0.9 -- встал на бедро, сел, кабан встаёт. Обжигается уже в седле (Boar.sit)
Boar.board = { long = 1.28, root = 0.5, free = 1.14, sat = SAT, weight = 7, view = 0.62, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.squat, own.shy = 1 - ease((t - UP) / 0.26), 0
	own.glance = -one.side * 0.55 * hill(t, 0, 0.25, 0.7, 1)
	return "lie", if t < 1.1 then 0.2 else 0.3
end }
function Boar.climb(one: any, t: number, _: any): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local X, Z = -(one.look.wide + OUT), one.look.seat.Z * b.s
	local yaw = -pi / 2
	local on = thigh(one)
	one.ledge = if t < 0.8 or not one.ledge then on else one.ledge -- кабан уже встаёт: нога ушла, ступенька больше не нужна
	on = one.ledge
	local S: { [string]: { any } } = {
		hip = { { 0, v(X, 0, Z) }, { 0.1, v(X - 0.04, -0.22, Z) }, { STEP, v(X + 0.3, -0.05, Z - 0.05) }, { 0.42, v(on.X - 0.4, on.Y * 0.72, Z + 0.15) }, { 0.56, v(-1.15, y + 0.3, z + 0.12) }, { 0.72, v(-0.3, y + 0.5, z - 0.05) }, { SAT, v(0, y, z), hold = true }, { 1.1, ride.hip } },
		lean = { { 0, V3(0, yaw, 0) }, { 0.12, V3(0.16, yaw, 0) }, { 0.42, V3(0.06, yaw + 0.2, 0) }, { 0.58, V3(-0.04, -0.95, 0.05) }, { 0.74, V3(-0.12, -0.3, 0.05) }, { 1, V3(-0.12, 0, 0) }, { 1.15, ride.lean } },
		back = { { 0, V3(0.05, 0, 0) }, { 0.12, V3(0.2, 0, 0) }, { 0.4, V3(0, 0, 0) }, { 0.56, V3(-0.1, 0, 0) }, { 0.72, V3(-0.16, 0, 0) }, { SAT + 0.1, V3(-0.05, 0, 0) }, { UP + 0.2, V3(-0.24, 0, 0) }, { 1.28, ride.back } },
		look = { { 0, V3(0, -0.3, 0) }, { STEP, V3(0.1, -0.5, 0) }, { 0.5, V3(0.1, -0.2, 0) }, { SAT, V3(0, -0.1, 0) }, { 1.28, ride.look } },
		-- Левая на бедро кабана, на ней весь вес; правая дугой над крупом, хвост для неё опущен.
		lf = { { 0, v(-X, 0, Z - 0.5) }, { 0.13, v(-X - 0.2, 0.75, Z - 0.45) }, { STEP, v(-on.X, on.Y, on.Z), hold = true }, { 0.64, v(-on.X, on.Y, on.Z), hold = true }, { 0.78, v(ride.lf.X * k + 0.35, h - 1.5 * k, z - 0.3) }, { 1, ride.lf } },
		rf = { { 0, v(X, 0, Z + 0.5), hold = true }, { 0.3, v(X, 0, Z + 0.5), hold = true }, { 0.42, v(X + 0.1, 0.95, Z + 0.95) }, { 0.54, v(-1.5, h + 0.15, z + 1.5) }, { 0.65, v(0, h + 0.85, z + 1.5) }, { 0.76, v(1.5, h + 0.25, z + 0.85) }, { 0.9, v(ride.rf.X * k + 0.3, h - 1.1 * k, z - 0.1) }, { 1.08, ride.rf } },
		lt = { { 0, V3(yaw, 0, 0) }, { 0.13, V3(yaw, 0.35, 0) }, { STEP, V3(-1.3, 0, 0) }, { 0.64, V3(-0.9, 0.2, 0) }, { 1, ride.lt } },
		rt = { { 0, V3(-yaw, 0, 0) }, { 0.28, V3(-yaw, 0.1, 0) }, { 0.38, V3(-yaw, 0.8, 0) }, { 0.65, V3(0.7, 0.9, 0) }, { 1.08, ride.rt } },
		lh = { { 0, V3(0.5, -0.7, -0.8) }, { 0.2, V3(0.3, -0.3, -1.3) }, { 1.28, ride.lh } },
		rh = { { 0, V3(0.5, -0.5, -0.7) }, { 0.2, V3(0.3, -0.5, -1.2) }, { 1.28, ride.rh } },
	}
	local s = Stance.play(S :: any, t, ride)
	if t > 0.72 then
		local low = Kit.touch(b, s.hip * k + V3(0, one.doll.d.stand, 0), A(0, s.lean.Y, 0) * A(-s.lean.X, 0, -s.lean.Z), one.low, one.deep)
		s.hip += V3(0, if t > SAT then low else max(0, low), 0) / k
	end
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.6, 0.75, 0.2), w = ease((t - 0.16) / 0.16) }
	local prop = hill(t, 0.3, 0.42, 0.6, 0.74) -- правая ладонь на спине, пока нога летит
	local grab = ease((t - 0.74) / 0.14)
	o.rh = if grab > 0 then { at = Kit.grip(b, 1), n = V3(0.6, 0.75, 0.2), w = grab } else { at = q * V3(-0.1, 0.05, -0.35), n = V3(0, 1, 0), w = prop }
	return s, o
end

---------------------------------------------------------------------------
-- Сход: боком вниз по опущенному крупу, как с горки, и сбил дым со штанов
---------------------------------------------------------------------------
local FEET = 0.7
Boar.leave = { long = 1.2, off = 0.42, feet = FEET, aside = 1.6, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.squat = hill(t, 0, 0.24, 0.72, 1.25)
	own.glance = -one.side * 0.8 * ease((t - 0.5) / 0.35)
	if t > 0.9 and not one.hits.smoke then
		one.hits.smoke = true
		Fx.burst(CF(one.root.Position) * CF(0, -0.4, 0), 6, SMOKE)
	end
	return "lie", 0.2
end }
function Boar.slide(one: any, t: number): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X, Z = -(one.look.wide + OUT + 0.1), one.look.seat.Z * b.s
	local yaw = -pi / 2
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local S: { [string]: { any } } = {
		hip = { { 0, ride.hip }, { 0.12, v(0, y + 0.05, z) }, { 0.26, v(-0.25, y + 0.42, z - 0.05) }, { 0.4, v(-1.05, y + 0.2, z) }, { 0.54, v(-1.75, y * 0.55, Z * 0.5 + z * 0.5) }, { FEET, v(X + 0.35, -0.12, Z) }, { 0.8, v(X + 0.1, -0.6, Z) }, { 0.98, v(X, -0.05, Z) }, { 1.2, v(X, 0, Z) } },
		lean = { { 0, ride.lean }, { 0.14, V3(0.1, 0, 0) }, { 0.28, V3(-0.04, -0.3, 0) }, { 0.42, V3(0, -0.95, 0) }, { 0.56, V3(0.12, yaw + 0.1, 0) }, { FEET, V3(0.06, yaw, 0) }, { 0.82, V3(0.22, yaw, 0) }, { 1.02, V3(-0.02, yaw, 0) }, { 1.2, V3(0, yaw, 0) } },
		back = { { 0, ride.back }, { 0.14, V3(0.02, 0, 0) }, { 0.28, V3(-0.12, 0, 0) }, { 0.44, V3(-0.05, 0, 0) }, { FEET, V3(0.1, 0, 0) }, { 0.82, V3(0.35, 0, 0) }, { 0.98, V3(0.12, 0.35, 0) }, { 1.2, Vector3.zero } },
		look = { { 0, ride.look }, { 0.16, V3(0, -0.2, 0) }, { 0.42, V3(0.35, -0.45, 0) }, { FEET, V3(0, -0.3, 0) }, { 0.94, V3(0.8, -0.35, 0) }, { 1.2, V3(0.1, 0.1, 0) } },
		rf = { { 0, ride.rf }, { 0.12, v(1.75, h - 0.8 * k, z + 0.5) }, { 0.22, v(1.2, h + 0.35, z + 1.35) }, { 0.32, v(-0.2, h + 0.85, z + 1.55) }, { 0.44, v(-1.7, h - 0.2, z + 1.1) }, { 0.57, v(X + 0.3, h * 0.25, Z + 0.6) }, { FEET, v(X, 0, Z + 0.45), hold = true }, { 1.2, v(X, 0, Z + 0.45) } },
		lf = { { 0, ride.lf }, { 0.18, v(1.95, h - 1.75 * k, z - 0.35) }, { 0.38, v(2.2, h - 2 * k, z - 0.3) }, { 0.54, v(-X - 0.1, 0.55, Z - 0.4) }, { FEET - 0.03, v(-X, 0, Z - 0.45), hold = true }, { 1.2, v(-X, 0, Z - 0.45) } },
		lt = { { 0, ride.lt }, { 0.38, V3(-0.6, 0.5, 0) }, { 0.56, V3(yaw, 0.55, 0) }, { FEET, V3(yaw, 0.05, 0) }, { 1.2, V3(yaw, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.3, V3(0.5, 0.9, 0) }, { 0.57, V3(-yaw, 0.55, 0) }, { FEET, V3(-yaw, 0.05, 0) }, { 1.2, V3(-yaw, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.55, V3(0.5, -0.1, -1.1) }, { FEET, V3(0.8, -0.8, -0.6) }, { 0.84, V3(0.5, -1.2, -0.5) }, { 1.2, V3(0.35, -1.75, 0) } },
		rh = { { 0, ride.rh }, { 0.6, V3(0.5, -0.1, -1.1) }, { 0.78, V3(0.7, -1.1, 0) }, { 0.88, V3(0.3, -1.3, 0.62) }, { 0.94, V3(0.55, -1.25, 0.72) }, { 1, V3(0.28, -1.35, 0.6) }, { 1.06, V3(0.5, -1.3, 0.66) }, { 1.2, V3(0.35, -1.75, 0) } }, -- похлопал сзади
	}
	local s = Stance.play(S :: any, t, ride)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.6, 0.75, 0.2), w = 1 - ease((t - 0.44) / 0.14) }
	o.rh = { at = Kit.grip(b, 1):Lerp(q * V3(-0.1, 0.05, -0.5), ease((t - 0.06) / 0.16)), n = V3(0, 1, 0), w = 1 - ease((t - 0.52) / 0.12) }
	return s, o
end

return Boar :: Kit.Look
