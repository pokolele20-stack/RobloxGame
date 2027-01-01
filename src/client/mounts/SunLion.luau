--!strict
-- Солнечный лев. Характер: царь. Ничего не просит и никуда не торопится, пока не увидит кончик собственного хвоста: тогда он на две секунды котёнок. Главный миг: гонится за хвостом, накрывает лапами воздух, вспоминает, кто он такой, выпрямляется и рычит так, что по снегу идёт солнце.
-- Садятся на него за гриву: игрок берётся за лепесток, лев закидывает голову и сам забрасывает его на спину. Седок сидит внутри гривы, как в венце, и держится за два лепестка. Слезают с горки: лев садится, седок съезжает боком по крестцу.
-- Как ходят львы на самом деле: голова ниже холки, лопатки по очереди поднимаются над спиной, лапы мягкие и почти не поднимаются; галоп тяжёлый, вся сила в спине: собрался, распрямился, завис.
-- Числа в мерках и радианах модели (assets/models/sun_lion.json), что значит каждое, сказано в Kit.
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
	firm = true, height = 11.3, run = 37, touch = 0.55, fidget = true, close = 0.72, bye = true, nose = 5.5, zoom = 22, bounce = 14, loft = 0.13, start = 0.72, spring = 0.95, bow = 0.55,
	seat = V3(0, 7.5, 2.5), reins = true, grip = { V3(2.7, 9.3, 0.55), V3(2.5, 9.3, 0.3) }, wide = 1.9, hang = V3(1.85, -1.75, -0.2),
	pad = { { -0.3, 7.97, 1.00, 1.00 }, { 0, 7.99, 1.00, 1.00 }, { 0.3, 7.97, 1.00, 1.00 }, { -0.3, 7.84, 1.30, 1.00 }, { 0, 7.86, 1.30, 1.00 }, { 0.3, 7.84, 1.30, 1.00 }, { -0.3, 7.66, 1.60, 1.00 }, { 0, 7.78, 1.60, 0.00 }, { 0.3, 7.66, 1.60, 1.00 }, { -0.3, 7.55, 1.90, 1.00 }, { 0, 7.80, 1.90, 0.00 }, { 0.3, 7.55, 1.90, 1.00 }, { -0.3, 7.43, 2.20, 1.00 }, { 0, 7.73, 2.20, 0.00 }, { 0.3, 7.43, 2.20, 1.00 }, { -0.3, 7.33, 2.50, 0.00 }, { 0, 7.68, 2.50, 0.00 }, { 0.3, 7.33, 2.50, 0.00 }, { -0.3, 7.32, 2.80, 0.00 }, { 0, 7.64, 2.80, 0.00 }, { 0.3, 7.32, 2.80, 0.00 }, { -0.3, 7.28, 3.10, 0.00 }, { 0, 7.66, 3.10, 0.00 }, { 0.3, 7.28, 3.10, 0.00 }, { -0.3, 7.28, 3.40, 0.00 }, { 0, 7.67, 3.40, 0.00 }, { 0.3, 7.28, 3.40, 0.00 }, { -0.3, 7.30, 3.70, 0.00 }, { 0, 7.58, 3.70, 0.00 }, { 0.3, 7.30, 3.70, 0.00 }, { -0.3, 7.31, 4.00, 0.00 }, { 0, 7.62, 4.00, 0.00 }, { 0.3, 7.31, 4.00, 0.00 } },
	push = 1.8,
	legs = { LegFL = { tip = 1.5, heel = 0.55 }, LegFR = { tip = 1.5, heel = 0.55 }, LegBL = { tip = 2.1, heel = -0.1 }, LegBR = { tip = 2.1, heel = -0.1 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.7 + 0.07 * v end, duty = 0.62, high = { F = 0.7, B = 0.5 }, curl = { F = 0.8, B = 0.45 }, off = { LegBL = 0, LegFL = 0.23, LegBR = 0.5, LegFR = 0.73 }, hit = 0.35 } },
		{ name = "trot", gait = { from = 11, rate = function(v) return 1.25 + 0.05 * v end, duty = 0.44, high = { F = 1.05, B = 0.8 }, curl = { F = 1, B = 0.65 }, off = { LegFL = 0, LegBR = 0.03, LegFR = 0.5, LegBL = 0.53 }, hit = 0.5 } },
		{ name = "gallop", gait = { from = 23.5, rate = function(v) return 1.68 + 0.02 * v end, duty = 0.32, high = { F = 1.3, B = 1.1 }, curl = { F = 1.3, B = 0.8 }, off = { LegBL = 0, LegBR = 0.09, LegFL = 0.45, LegFR = 0.57 }, hit = 0.8 } },
	},
	stride = {
		walk = { B = { roll0 = 0.218, flat = 0.6, from = 0.158, sl = 0.34, ext = 0.92, swing = { { -0.1, V3(0.627, -1.92, 3.49) }, { 0, V3(0.407, -2.52, 3.63) }, { 0.141, V3(0.779, -1.69, 3.65) }, { 0.474, V3(0.918, -1.41, 2.14) }, { 0.785, V3(0.153, -2.38, 0.831) }, { 0.91, V3(-0.385, -2.13, -0.448) }, { 1, V3(0.218, -2.61, 0.000117) }, { 1.1, V3(-0.387, -2.2, 0.0591) } } }, F = { roll0 = 0.22, flat = 0.528, from = 0.15, sl = 0.124, ext = 0.92, swing = { { -0.1, V3(1.03, -2.24, 2.6) }, { 0, V3(1.2, -3.16, 2.32) }, { 0.333, V3(1.61, -2.32, 2.53) }, { 0.423, V3(1.5, -2.39, 2.17) }, { 0.662, V3(0.688, -3.05, 0.756) }, { 0.91, V3(-0.22, -2.61, -1.13) }, { 1, V3(0.22, -3.48, -0.0822) }, { 1.1, V3(-0.222, -2.52, -0.672) } } } },
		trot = { B = { roll0 = 0.22, flat = 0.597, from = 0.15, sl = 0.0785, ext = 0.921, swing = { { -0.1, V3(0.573, -1.74, 3) }, { 0, V3(0.374, -2.45, 3.68) }, { 0.282, V3(1.12, -1.14, 3.43) }, { 0.613, V3(0.859, -1.61, 1.86) }, { 0.82, V3(0.0902, -2.6, 1.29) }, { 0.91, V3(-0.822, -3.28, -0.0608) }, { 1, V3(0.22, -2.66, 0.000299) }, { 1.1, V3(-0.826, -3.19, 0.909) } } }, F = { roll0 = 0.111, flat = 0.328, from = 0.196, sl = 0.0795, ext = 0.921, swing = { { -0.1, V3(0.162, -2.38, 2.15) }, { 0, V3(0.885, -3.08, 2.43) }, { 0.429, V3(1.57, -2.51, 2.15) }, { 0.638, V3(0.798, -2.8, 0.784) }, { 0.82, V3(0.512, -2.85, 0.17) }, { 0.91, V3(0.177, -2.61, -0.77) }, { 1, V3(0.111, -3.53, -0.222) }, { 1.1, V3(0.17, -2.47, 0.191) } } } },
		gallop = { B = { roll0 = 0.124, flat = 0.6, from = 0.15, sl = -0.0248, ext = 0.921, swing = { { -0.1, V3(0.0526, -1.1, 3.9) }, { 0, V3(0.634, -2.15, 3.86) }, { 0.146, V3(1.01, -1.53, 3.68) }, { 0.504, V3(1.05, -1.26, 2.21) }, { 0.816, V3(0.0496, -2.62, 0.99) }, { 0.91, V3(-0.671, -2.25, -0.714) }, { 1, V3(0.124, -2.6, -0.000251) }, { 1.1, V3(-0.676, -1.83, 1.49) } } }, F = { roll0 = 0.14, flat = 0.403, from = 0.153, sl = -0.119, ext = 0.954, swing = { { -0.1, V3(-0.223, -1.98, 3.08) }, { 0, V3(0.801, -2.34, 3.33) }, { 0.249, V3(1.42, -2.11, 3.19) }, { 0.46, V3(1.47, -2.11, 2.39) }, { 0.807, V3(-0.165, -3.73, 0.755) }, { 0.91, V3(-0.0121, -3.53, 0.724) }, { 1, V3(0.14, -4.15, -0.0448) }, { 1.1, V3(-0.0224, -3.12, 2.76) } } } },
	},
	soft = {
		Tail = { 1.9, 0.4, 0.4 }, Tail2 = { 1.7, 0.36, 0.5 }, Tail3 = { 1.5, 0.32, 0.6 }, EarL = { 3.4, 0.35, 0.7 }, EarR = { 3.2, 0.35, 0.7 },
	},
	lay = { { "Tail", "Tail2", 0.6 }, { "Tail2", "Tail3", 0.5 }, { "Tail3" } },
	poses = {},
}
local P = Beast.poses

local function ears(o: Kit.Pose, back: number, out: number)
	o.EarL, o.EarR = V3(back, 0, out), V3(back, 0, -out)
end
-- Хвост: low опущен, tip куда смотрит кисточка (1,2 назад, 0 вверх: вверх она закрывает седока от камеры), sway машет; кисточка отстаёт.
local function tail(o: Kit.Pose, low: number, tip: number, sway: number, t: number)
	o.Tail = V3(low + 0.04 * sin(t * 1.3), sway * sin(t), 0)
	o.Tail2 = V3(0.5 * low + 0.2 * tip, sway * 1.1 * sin(t - 0.9), 0)
	o.Tail3 = V3(0.8 * tip + 0.1 * sin(t * 1.3 - 1.4), sway * 1.3 * sin(t - 1.9), 0)
end
local function flick(t: number, every: number, at: number, long: number): number -- дёрнул
	local u = (t % every - at) / long
	return if u > 0 and u < 1 then sin(u * pi) * sin(u * 15) else 0
end

-- Стоит: дышит всей грудью, вес на одной лапе, смотрит поверх голов.
local function rest(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local breath, lean = sin(t * 1.7), sin(t * 0.6)
	o.x, o.y, o.roll = 0.11 * lean, -0.22 + 0.05 * breath, -0.02 * lean
	o.arch, o.pitch, o.swell = 0.015 * breath, 0.012 * sin(t * 0.53), 0.05 + 0.05 * breath
	o.neck = -0.12 + 0.03 * breath + 0.03 * sin(t * 0.39)
	o.look, o.tilt = 0.2 * sin(t * 0.43) + 0.1 * sin(t * 0.97 + 1), 0.05 * sin(t * 0.7 + 2)
	o.nose, o.jaw = 0.02 + 0.04 * sin(t * 0.6), 0.08 + 0.05 * breath
	ears(o, 0, 0)
	o.EarL += V3(0, 0.5 * flick(t, 3.9, 0, 0.3), 0)
	o.EarR += V3(0, 0.5 * flick(t, 5.3, 1, 0.28), 0)
	tail(o, 0.28, 1.15, 0.3, t * 1.5)
end
-- Круг 13 с: зевнул во всю пасть, оглянулся на седока, встряхнул гривой.
function P.idle(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	local t = (i.t + 6) % 13
	local yawn, back, shake = hill(t, 0.6, 1.5, 2.3, 3), hill(t, 5, 5.7, 6.8, 7.5), hill(t, 9.6, 9.8, 10.5, 10.9)
	o.neck += 0.1 * yawn - 0.12 * back - 0.25 * shake
	o.nose += 0.3 * yawn - 0.1 * shake
	o.jaw += 0.95 * yawn
	o.pitch -= 0.05 * yawn
	o.y -= 0.18 * yawn + 0.1 * shake
	o.look = o.look * (1 - max(back, yawn)) + 0.72 * back
	o.tilt += 0.16 * back + 0.34 * shake * sin((t - 9.6) * 19) + 0.08 * yawn
	o.twist = 0.1 * shake * sin((t - 9.6) * 19 - 1)
	o.bend = 0.06 * back
	ears(o, 0.5 * yawn, 0.25 * shake * sin((t - 9.6) * 19 - 1.4))
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.27 + 0.08 * wave(p, 0.12, 2)
	o.pitch, o.roll = -0.03 + 0.025 * wave(p, 0.2, 2), 0.06 * wave(p, 0.05)
	o.x, o.bend = -0.12 * wave(p, 0.05), 0.09 * wave(p, 0.3)
	o.twist, o.arch = 0.05 * wave(p, 0.28), 0.03 * wave(p, 0.4, 2) -- twist: лопатки ходят поочерёдно
	o.neck, o.nose = -0.22 + 0.06 * wave(p, 0.32, 2), 0.05
	o.look, o.tilt, o.jaw = -0.05 * wave(p, 0.3), 0.03 * wave(p, 0.55), 0.14
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.43), V3(0, 0, 1.43), V3(0, 0, 2.4), V3(0, 0, 2.4)
	ears(o, 0.05, 0)
	tail(o, 0.3, 1.15, 0.26, TAU * p)
	local _ = i
end
function P.trot(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.34 + 0.17 * wave(p, 0.44, 2)
	o.pitch, o.roll = -0.04 + 0.02 * wave(p, 0.3, 2), 0.04 * wave(p, 0.2)
	o.bend, o.arch = 0.07 * wave(p, 0.25), 0.04 + 0.03 * wave(p, 0.4, 2)
	o.neck, o.nose = -0.22 + 0.05 * wave(p, 0.55, 2), 0.04
	o.jaw = 0.2
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.4), V3(0, 0, 1.4), V3(0, 0, 2.04), V3(0, 0, 2.04)
	ears(o, 0.2, 0)
	tail(o, 0.22, 1.1, 0.2, TAU * p)
	local _ = i
end
-- Галоп: собрался, задние под грудь; толчок, спина стрелой, грива ложится назад.
function P.gallop(o: Kit.Pose, p: number, i: Kit.Info)
	local on = 0.8 + 0.2 * clamp((i.speed - 20) / 20, 0, 1)
	o.y = -0.37 + on * (0.14 * wave(p, 0.93) + 0.235 * wave(p, 0.92, 2))
	o.z = -0.14 * wave(p, 0.35)
	o.pitch = -0.05 + on * 0.13 * wave(p, 0.3)
	o.arch = on * 0.38 * wave(p, 0.91)
	o.roll = 0.035 * wave(p, 0.05)
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 2.52), V3(0, 0, 2.52), V3(0, 0, 2.55), V3(0, 0, 2.55)
	o.neck = -0.3 + 0.1 * wave(p, 0.86)
	o.nose, o.jaw = 0.06, 0.28 + 0.08 * wave(p, 0.1)
	ears(o, 0.55, 0.1)
	tail(o, 0.12 + 0.16 * wave(p, 0.6), 1.15 - 0.15 * wave(p, 0.72), 0.1, TAU * p)
end

-- Прыжок: own.leap от толчка (0) до земли (1). Кошачий: вытянулся весь, передние лапы вперёд с раскрытой пятернёй, приземляется мягко, на передние, спина складывается.
local FRONT = { { 0, V3(0, 1.1, -0.3) }, { 0.22, V3(0, 1.8, -1.3) }, { 0.5, V3(0, 1.4, -2.1) }, { 0.8, V3(0, 0.45, -1.8) }, { 1, V3(0, 0, -1.1) } }
local BACK = { { 0, V3(0, 0.1, 1.3) }, { 0.3, V3(0, 0.9, 1.9) }, { 0.55, V3(0, 1.3, 1.5) }, { 0.85, V3(0, 1.1, -0.2) }, { 1, V3(0, 0.6, -1.1) } }
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	o.FL, o.FR = keys(FRONT, u), keys(FRONT, u - 0.05)
	o.BL, o.BR = keys(BACK, u), keys(BACK, u - 0.06)
	o.cFL = keys({ { 0, 1.2 }, { 0.3, 0.8 }, { 0.6, 0.2 }, { 1, -0.1 } }, u)
	o.cFR = o.cFL
	o.cBL = keys({ { 0, 0.7 }, { 0.4, 1.1 }, { 0.75, 0.6 }, { 1, 0.1 } }, u)
	o.cBR = o.cBL
	o.pitch = keys({ { 0, 0.24 }, { 0.3, 0.2 }, { 0.6, -0.04 }, { 0.9, -0.18 }, { 1, -0.18 } }, u)
	o.arch = keys({ { 0, -0.1 }, { 0.4, -0.16 }, { 0.75, 0.1 }, { 1, 0.24 } }, u)
	o.y = keys({ { 0, -0.5 }, { 0.19, -0.38 }, { 0.46, 0.06 }, { 1, -0.1 } }, u)
	o.neck, o.nose, o.jaw = keys({ { 0, -0.15 }, { 0.5, -0.4 }, { 1, -0.2 } }, u), keys({ { 0, 0.1 }, { 0.6, -0.12 }, { 1, -0.05 } }, u), 0.35
	ears(o, 0.6, 0.12)
	tail(o, keys({ { 0, 0.35 }, { 0.5, 0 }, { 1, -0.15 } }, u), 1, 0.1, i.t * 6) -- к земле хвост идёт вверх: держит равновесие
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.y -= 0.75
	o.FL, o.FR = V3(0.1, 0, -0.35), V3(0.1, 0, -0.2)
	o.neck -= 0.1
	tail(o, 0.3, 1, 0.2, i.t * 3)
end

-- Принимает седока: own.offer отвёл голову, подставил гриву; own.toss закинул её обратно и вверх; own.sit сел, спина горкой. Всё от 0 до 1, ведут посадка и сход.
function P.lie(o: Kit.Pose, _: number, i: Kit.Info)
	local own, side = i.own, i.own.near or -1
	local breath = sin(i.t * 1.7)
	local offer, toss, sit = own.offer or 0, own.toss or 0, own.sit or 0
	local low = 1 - sit
	o.y = (-2.15 + 0.04 * breath) * low - 1.5 * sit + 0.25 * toss
	o.pitch, o.arch = -0.04 * low + 0.56 * sit + 0.07 * toss, 0.02 + 0.16 * sit
	o.roll = side * (0.05 * offer - 0.07 * toss)
	o.FL, o.FR = V3(0.15, 0, -1.9) * low + V3(0.1, 0, 0.25) * sit, V3(0.15, 0, -1.65) * low + V3(0.1, 0, 0.1) * sit
	o.BL, o.BR = V3(0.5, 0, -0.5) * low + V3(0.6, 0, -1.3) * sit, V3(0.5, 0, -0.3) * low + V3(0.6, 0, -1.15) * sit
	o.neck = -0.06 + 0.03 * breath + 0.2 * offer - 0.34 * toss - 0.52 * sit
	o.nose = 0.02 - 0.1 * toss + 0.05 * sit
	o.look = (own.glance or 0) + side * (0.95 * offer - 1.1 * toss)
	o.tilt = side * (-0.12 * offer + 0.22 * toss)
	o.jaw = 0.1 + 0.3 * toss
	ears(o, 0.15 + 0.3 * toss, 0.1)
	o.Tail = V3(0.42 - 0.1 * sit, -side * (0.4 + 0.25 * sit) + 0.08 * sin(i.t * 1.6), 0) -- хвост в сторону от седока
	o.Tail2, o.Tail3 = V3(0.35 - 0.5 * sit, -side * 0.35, 0), V3(0.8, -side * 0.3 + 0.15 * sin(i.t * 1.6 - 1), 0)
end

-- Трюк. own.trick от 0 до 1. Заметил свой хвост, прицелился, виляя крупом; круг влево за ним, хвост переметнулся, круг обратно и бросок: накрыл лапами пустое место. Замер, огляделся, не видел ли кто. Встал по-царски и зарычал.
local LONG = 5
local AIM, GO, TURN, BACK, DIVE, RISE, ROAR, CALM = 0.42, 0.9, 1.92, 2.14, 2.98, 3.35, 3.93, 4.64
local HOP, LEAP = (TURN - GO) / 4, (DIVE - BACK) / 3 -- четыре скачка на круг, обратно три
local function face(t: number): number -- куда развёрнут: круг влево и обратно
	return TAU * (keys({ { GO - 0.05, 0 }, { GO + 0.14, 0.09 }, { TURN - 0.16, 0.93 }, { TURN + 0.04, 1 }, { TURN + 0.1, 1 } }, t) - keys({ { BACK - 0.05, 0 }, { BACK + 0.12, 0.1 }, { DIVE - 0.1, 0.94 }, { DIVE + 0.06, 1 }, { DIVE + 0.1, 1 } }, t))
end
-- Где лапа: к какому повороту приставлена и насколько поднята. Передние и задние через полскачка.
local function paw(t: number, late: number): (number, number)
	local from, step, count = GO, HOP, 4
	if t > (TURN + BACK) / 2 then
		from, step, count = BACK, LEAP, 3
	end
	local u = (t - from - late * step) / step
	local n = clamp(math.floor(u), -1, count)
	local w = u - n
	local function at(k: number): number
		return if k < 0 then face(from - 0.1) elseif k >= count - 1 then face(from + step * count + 0.1) else face(from + (k + 0.8 + late) * step)
	end
	if u < 0 or n >= count then
		return at(n), 0
	end
	local go = clamp(w / 0.56, 0, 1)
	return at(n - 1) + (at(n) - at(n - 1)) * ease(go), sin(pi * go)
end
local function wiggle(t: number): number -- прицелился: круп ходит из стороны в сторону, всё быстрее
	return hill(t, AIM, AIM + 0.15, GO - 0.1, GO + 0.02) * sin((t - AIM) * 24) + hill(t, TURN + 0.02, TURN + 0.1, BACK - 0.03, BACK + 0.05) * sin((t - TURN) * 30)
end
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	rest(o, p, i)
	local calm = 1 - hill(t, 0, 0.25, LONG - 0.35, LONG - 0.02)
	local spy = hill(t, 0.05, 0.3, 0.55, 0.85)
	local crouch = max(hill(t, AIM - 0.1, AIM + 0.12, GO, GO + 0.12), hill(t, TURN - 0.05, TURN + 0.1, BACK, BACK + 0.1))
	local left, right = hill(t, GO - 0.05, GO + 0.1, TURN - 0.1, TURN + 0.06), hill(t, BACK - 0.05, BACK + 0.08, DIVE - 0.1, DIVE + 0.04)
	local dive = hill(t, DIVE - 0.14, DIVE + 0.02, RISE - 0.06, RISE + 0.26)
	local peek = hill(t, DIVE + 0.1, DIVE + 0.2, RISE - 0.1, RISE + 0.12) -- глаза по сторонам
	local draw, roar = hill(t, RISE + 0.12, ROAR - 0.1, ROAR - 0.05, ROAR + 0.14), hill(t, ROAR - 0.05, ROAR + 0.14, CALM - 0.12, CALM + 0.2)
	local burst = hill(t, ROAR - 0.02, ROAR + 0.1, ROAR + 0.14, ROAR + 0.42) -- первый удар голоса сильнее остального
	local proud = hill(t, RISE, ROAR - 0.1, CALM, LONG - 0.04)
	local spin = left - right
	local beat = if t < (TURN + BACK) / 2 then left * sin((t - GO) / HOP * TAU) else right * sin((t - BACK) / LEAP * TAU)
	local shake = roar * sin(t * 41)
	local wag = wiggle(t)
	i.own.steps = t
	o.yaw = face(t) + 0.09 * wag
	o.x = o.x * calm + 0.16 * wag - 0.25 * spin
	o.y += -0.75 * crouch - 0.45 * (left + right) + 0.16 * beat - 1 * dive - 0.5 * draw + 0.05 * roar + 0.14 * burst + 0.03 * shake
	o.z = 0.25 * crouch - 0.2 * dive + 0.5 * draw - 0.35 * roar - 0.25 * burst
	o.pitch += -0.07 * crouch + 0.08 * beat - 0.3 * dive + 0.06 * proud + 0.2 * draw - 0.02 * roar
	o.roll = o.roll * calm + 0.1 * spin + 0.06 * wag
	o.arch += 0.1 * (left + right) - 0.1 * beat * (left + right) - 0.16 * dive + 0.08 * draw - 0.08 * roar
	o.bend = 0.17 * spin
	o.swell += 0.3 * draw + 0.05 * roar
	o.neck = o.neck * calm - 0.1 * crouch - 0.12 * (left + right) - 0.05 * dive + 0.3 * draw - 0.16 * roar - 0.1 * burst + 0.025 * shake
	o.nose = o.nose * calm - 0.1 * crouch + 0.3 * dive * (1 - peek) + 0.1 * peek - 0.42 * draw + 0.46 * roar + 0.14 * burst + 0.03 * shake
	local sweep = if t > ROAR then cos(clamp((t - ROAR) / (CALM - ROAR), 0, 1) * pi) else 0
	o.look = o.look * calm + 0.72 * spy + 0.62 * spin - 0.7 * hill(t, TURN - 0.04, TURN + 0.1, BACK, BACK + 0.12) + 0.6 * peek * keys({ { DIVE + 0.1, 0 }, { DIVE + 0.18, 1 }, { DIVE + 0.26, 1 }, { DIVE + 0.38, -1 }, { RISE - 0.02, -1 }, { RISE + 0.12, 0 } }, t) + 0.3 * roar * sweep
	o.tilt = o.tilt * calm + 0.25 * spy + 0.2 * spin - 0.1 * roar * sweep + 0.03 * shake
	o.jaw = 0.1 + 0.25 * (left + right) * (0.5 + 0.5 * beat) + 0.1 * peek - 0.05 * draw + 1.02 * roar + 0.12 * burst + 0.05 * shake
	ears(o, 0.1 - 0.15 * spy - 0.15 * crouch + 0.35 * dive * (1 - peek) + 0.7 * roar, 0.1)
	-- Хвост дразнит: сначала машет кончиком у самого бока, на круге держится впереди морды, на втором перелетает на другую сторону, в броске стоит трубой.
	local tease = hill(t, 0, 0.25, GO, GO + 0.2)
	local over = ease((t - TURN + 0.12) / 0.22) * (1 - ease((t - DIVE + 0.05) / 0.2))
	local round = -(0.75 * max(tease, left) * (1 - over)) + 0.75 * over
	local tip = tease * sin(t * 11)
	local up = dive
	round += 0.55 * dive - 0.6 * roar -- отведён вбок: прямо вверх он закрывает седока
	o.Tail = V3(0.28 - 0.1 * tease - 0.5 * up, round + 0.06 * tip, 0)
	o.Tail2 = V3(0.35 - 0.1 * tease - 0.5 * up, 1.15 * round + 0.14 * tip, 0)
	o.Tail3 = V3(0.95 - 0.35 * up, 0.9 * round + 0.4 * tip + 0.5 * roar * sin(t * 9), 0)
end
Beast.trick = { long = LONG, sound = ROAR / LONG, event = "big" }

-- На круге лапы стоят на снегу там, куда поставлены, а тело крутится над ними: места в осях земли переводятся в оси тела.
function Beast.finish(o: any, b: Kit.Body, _: number)
	local own, s = b.own, b.s
	local t: number = own.steps or 0
	if b.state ~= "trick" then
		own.steps, t = 0, 0
	end
	if t < AIM or t > RISE + 0.5 then
		return
	end
	local hinge = CF(b.homes.Chest)
	local yaw = (o.yaw or 0) - (o.bend or 0) * 0.4
	local at = CF((o.x or 0) * s, (o.y or 0) * s + b.bob, (o.z or 0) * s) * hinge * A((o.pitch or 0) + (o.arch or 0) / 2, yaw, o.roll or 0) * hinge:Inverse()
	local reach = hill(t, DIVE - 0.12, DIVE + 0.02, RISE - 0.02, RISE + 0.24) -- бросок: передние далеко вперёд
	for _, l in b.legs do
		local turn, lift = paw(t, (if l.front then 0 else 0.5) + (if l.side < 0 then 0 else 0.07))
		local out = V3(l.a.X / s * (if l.front then 1 + 0.12 * reach else 1.12), 0, l.a.Z / s - (if l.front then 1.5 * reach else -0.1))
		local place = hinge.Position * V3(1, 0, 1) + A(0, turn, 0) * (out * s - hinge.Position * V3(1, 0, 1)) + V3(0, l.a.Y + (if l.front then 1.1 else 0.75) * s * lift, 0)
		local q = at:Inverse() * place - l.a
		o["f" .. l.key], o["t" .. l.key] = 1, turn - yaw
		o[l.key] = V3(q.X * l.side, q.Y, q.Z) / s
		o["c" .. l.key] = (if l.front then 0.85 else 0.45) * lift + (o.pitch or 0) + (o.arch or 0) / 2
	end
end

local WHITE, SUN, FIRE = Color3.fromHex("FFFBE0"), Color3.fromHex("FFD84A"), Color3.fromHex("FF8A1F")
local SPARK: Make.Burst = { color = Color3.fromHex("FFF3B0"), color2 = Color3.fromHex("FF9A1F"), size = 0.5, life = 0.6, speed = 9, spread = 70, gravity = 2 }
local FLAME: Make.Burst = { color = Color3.fromHex("FFC62E"), color2 = Color3.fromHex("FF5A18"), size = 0.6, life = 0.45, speed = 5, spread = 50, gravity = -6 }
local DUST: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("FFE9C0"), size = 0.55, life = 0.55, speed = 12, spread = 18, gravity = 55 }
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local yaw = face(t)
	local left, right = hill(t, GO, GO + 0.16, TURN - 0.12, TURN + 0.05), hill(t, BACK, BACK + 0.12, DIVE - 0.1, DIVE + 0.06)
	local whirl, spin = left + right, left - right
	local spy = hill(t, 0.15, 0.4, 0.6, 0.85)
	local stop = hill(t, TURN - 0.06, TURN + 0.06, TURN + 0.1, BACK + 0.06)
	local dive = hill(t, DIVE - 0.06, DIVE + 0.1, DIVE + 0.16, RISE + 0.1)
	local dizzy = hill(t, DIVE + 0.14, DIVE + 0.26, RISE + 0.05, RISE + 0.3)
	local draw, roar = hill(t, RISE + 0.16, ROAR - 0.06, ROAR, ROAR + 0.15), hill(t, ROAR, ROAR + 0.16, CALM - 0.1, CALM + 0.18)
	local wag, pump = wiggle(t - 0.05), sin(t * 9)
	-- Круг: таз со львом, а плечи и голову относит назад и наружу; на разворотах мотает. Потом голова ещё кружится. Рык: вскидывает кулаки вместе с ним.
	s.lean = V3(s.lean.X - 0.1 * whirl, s.lean.Y + yaw, s.lean.Z + 0.1 * spin)
	s.back += V3(-0.16 * whirl + 0.5 * dive + 0.2 * stop + 0.22 * draw - 0.2 * roar + 0.05 * roar * pump, 0.25 * spin - 0.3 * stop + 0.35 * spy, 0.3 * spin - 0.2 * stop - 0.14 * wag + 0.1 * dizzy * sin(t * 11))
	s.look += V3(yaw + 0.7 * spy + 0.45 * spin + 0.25 * dizzy * sin(t * 11 + 1), -0.1 * whirl - 0.25 * dive - 0.2 * draw + 0.35 * roar, 0.2 * spin + 0.3 * dizzy * sin(t * 11 - 0.6))
	hands.lh, hands.rh = { free = roar }, { free = max(roar, right * 0.999) }
	s.lh = s.lh:Lerp(V3(0.45 + 0.15 * pump, 1.75 + 0.2 * pump, -0.5), roar)
	s.rh = s.rh:Lerp(V3(1.35, 0.7 + 0.25 * sin(t * 15), 0.25), right):Lerp(V3(0.45 + 0.15 * pump, 1.75 - 0.2 * pump, -0.5), roar)
	local off = A(0, yaw, 0) * V3(1, 0, 0) * (0.35 * spin) -- ноги отлетают наружу
	s.lf += V3(-off.X, 0.25 * whirl + 0.1 * abs(wag), off.Z)
	s.rf += V3(off.X, 0.25 * whirl + 0.1 * abs(wag), off.Z)
	Saddle.rest(one, s, 0.18 * roar)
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
	local function tuft(power: number)
		Fx.burst(base * Kit.bone(b, "Tail3") * CF(0, 2 * b.s, 0), power, FLAME)
	end
	on(0.12, function()
		tuft(5)
		Sound.voice(one.look.voice or b.rig.id, "puff", base.Position, 0.8)
	end)
	for k = 1, 4 do
		on(GO + HOP * (k - 0.45), function()
			Kit.hit(b, 1.6 * b.s)
			tuft(4)
			tools.puff((base * A(0, yaw, 0) * CF(0, 0.2, -2)).Position, 0.45)
			tools.hear(base.Position, "step", 0.85 + 0.05 * k, 0.8)
		end)
	end
	for k = 1, 3 do
		on(BACK + LEAP * (k - 0.45), function()
			Kit.hit(b, 2 * b.s)
			tuft(4)
			tools.puff((base * A(0, yaw, 0) * CF(0, 0.2, -2)).Position, 0.55)
			tools.hear(base.Position, "step", 0.95 + 0.06 * k, 0.9)
		end)
	end
	on(DIVE + 0.02, function() -- хлоп обеими лапами
		Kit.hit(b, 4.5 * b.s)
		tools.puff((base * CF(0, 0.3, -5 * b.s)).Position, 1)
		tools.hear(base.Position, "land", 0.9, 0.9)
	end)
	for k = 0, 2 do -- рык: три кольца по снегу, из гривы летят искры
		on(ROAR + 0.03 + 0.24 * k, function()
			for a = 0, 15 do
				local way = (a + 0.5 * k) / 16 * TAU
				Fx.burst(base * CF(sin(way) * (3.4 + 1.9 * k), 0.15, cos(way) * (3.8 + 1.9 * k)), 2, DUST)
			end
			local neck: CFrame = base * Kit.bone(b, "Neck")
			for a = -3, 3 do
				Fx.burst(neck * CF(4.6 * sin(a * 0.55) * b.s, (2 + 4.6 * cos(a * 0.55)) * b.s, 3 * b.s), 3, SPARK)
			end
		end)
	end
	-- Первый удар голоса: вокруг гривы встаёт солнце, двенадцать лучей вылетают из неё и гаснут.
	local sun = (t - ROAR - 0.02) / 0.55
	for k = 0, 11 do
		local key = "ray" .. k
		if sun > 0 and sun < 1 then
			local out = 1 - (1 - sun) ^ 3
			local long, thin = (if k % 2 == 0 then 3.1 else 2) * sin(pi * min(1, sun * 1.25 + 0.12)) + 0.05, 0.5 * (1 - sun) + 0.04
			local at: CFrame = base * Kit.bone(b, "Neck") * CF(0, 1.6 * b.s, 1.4 * b.s) * A(0, 0, k / 12 * TAU + 0.5 * sun)
			tools.lump(one, key, V3(thin, long, thin), at * CF(0, 4.3 * b.s + 3.4 * out, 0), if k % 2 == 0 then SUN else FIRE).Material = Enum.Material.Neon
		else
			tools.bare(one, key)
		end
	end
	local glow = b.rig.model:FindFirstChild("Glow", true) -- знаки солнца разгораются
	if glow and #(b.rig.tint or {}) == 0 then
		local own_ = glow:GetAttribute("Own") or glow.Color
		glow:SetAttribute("Own", own_)
		glow.Color = own_:Lerp(WHITE, if u > 0.97 then 0 else max(draw * 0.5, roar * (0.7 + 0.3 * sin(t * 15))))
	end
end

-- Посадка. Лев лежит сфинксом и отводит голову: задний лепесток гривы опускается к игроку. Тот берётся за него обеими руками, левой ногой встаёт на бедро; лев закидывает голову обратно, грива выносит игрока над спиной, он отпускает и садится.
local SAT = 1.3
local STAND = 2.9 -- где стоит игрок вдоль зверя, studs: у крупа, за гривой
local function bedside(one: any): number
	return one.look.wide + 1.8 + 0.5 * max(0, one.doll.k - 1)
end
function Beast.berth(one: any): CFrame
	return A(0, -one.side * pi / 2, 0) * CF(-one.side * bedside(one), 0, -STAND)
end
local function manners(one: any)
	local own = one.body.own
	own.near, own.offer, own.toss, own.sit, own.glance = one.side, 0, 0, 0, 0
	return own
end
Beast.board = { long = 1.85, root = 0.66, free = 1.42, sat = SAT, weight = 8, pose = function(one: any, t: number): (string?, number)
	local own = manners(one)
	own.glance = -0.5 * one.side * (1 - ease(t / 0.3))
	own.offer = hill(t, 0.05, 0.38, 0.5, 0.78)
	own.toss = hill(t, 0.52, 0.86, 0.92, 1.24)
	return if t < SAT + 0.04 then "lie" else nil, if t < SAT then 0.3 else 0.42
end }
local PETAL = { V3(-3.65, 8.5, 2.3), V3(-3.05, 8.5, 1.5) } -- задний нижний лепесток: левая рука у кончика, правая ближе к корню, мерки модели
local function petal(one: any, n: number): Vector3 -- в осях зверя, X в сторону игрока: в минус
	local b = one.body
	local left = one.side < 0
	local p = Kit.bone(b, "Neck") * (PETAL[n] * (if left then V3(1, 1, 1) else V3(-1, 1, 1)) * b.s - b.homes.Neck)
	return V3(if left then p.X else -p.X, p.Y, p.Z)
end
local function haunch(one: any): Vector3 -- бедро, на которое встают
	local b = one.body
	local p = Kit.bone(b, "Body") * (V3(2.15 * one.side, 5.7, 3.3) * b.s - b.homes.Body)
	return V3(-abs(p.X) - 0.05, p.Y + 0.1, p.Z)
end
type Trip = { [string]: { any } }
function Beast.climb(one: any, t: number): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X, Z = -bedside(one), STAND
	local r, g, g2 = haunch(one), petal(one, 1), petal(one, 2)
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local S: Trip = {
		hip = { { 0, v(X, 0, Z) }, { 0.2, v(X + 0.2, -0.05, Z) }, { 0.44, v(X + 0.3, -0.5, Z), hold = true }, { 0.62, v(X + 0.85, max(0.2, y * 0.35), Z + 0.05) }, { 0.8, v(-1.5, y * 0.85 + 0.2, z + 1.2) }, { 0.97, v(-0.55, y + 0.75, z + 0.75) }, { 1.13, v(0, y + 0.55, z + 0.15) }, { SAT, v(0, y, z), hold = true }, { 1.5, ride.hip } },
		lean = { { 0, V3(0, -1.57, 0) }, { 0.2, V3(0.1, -1.2, 0) }, { 0.44, V3(0.1, -0.95, 0), hold = true }, { 0.64, V3(0.1, -0.85, 0) }, { 0.82, V3(0.35, -0.6, 0.1) }, { 0.98, V3(0.5, -0.2, 0.1) }, { 1.14, V3(0.2, 0, 0) }, { SAT, V3(-0.02, 0, 0) }, { 1.5, ride.lean } },
		back = { { 0, V3(0.1, 0, 0) }, { 0.44, V3(0.24, 0, 0), hold = true }, { 0.64, V3(-0.1, 0, 0) }, { 0.9, V3(0.12, 0.1, 0) }, { 1.14, V3(0.02, 0, 0) }, { 1.4, V3(0.42, 0, 0), hold = true }, { 1.62, V3(-0.12, 0, 0) }, { 1.85, ride.back } },
		look = { { 0, V3(-1.3, 0.1, 0) }, { 0.3, V3(-0.8, 0.45, 0) }, { 0.6, V3(-0.6, 0.4, 0) }, { 0.9, V3(-0.2, 0, 0) }, { SAT, V3(0, -0.3, 0) }, { 1.55, V3(0, 0.12, 0) }, { 1.85, ride.look } },
		lf = { { 0, v(-X + 0.05, 0, Z - 0.45) }, { 0.06, v(-X + 0.05, 0, Z - 0.45) }, { 0.14, v(-X - 0.15, 0.25, Z - 0.5) }, { 0.23, v(-X - 0.35, 0, Z - 0.5), hold = true }, { 0.5, v(-X - 0.35, 0, Z - 0.5), hold = true }, { 0.62, v(-r.X + 0.05, r.Y, r.Z), hold = true }, { 0.84, v(-r.X + 0.05, r.Y, r.Z), hold = true }, { 1, v(1.45, h - 1.1 * k, z + 0.6) }, { 1.16, v(ride.lf.X * k + 0.15, h - 1.5 * k, z) }, { 1.32, v(ride.lf.X * k + 0.25, h - 1.75 * k, z - 0.25) }, { 1.52, ride.lf } },
		rf = { { 0, v(X - 0.05, 0, Z + 0.45), hold = true }, { 0.2, v(X - 0.05, 0, Z + 0.45) }, { 0.28, v(X + 0.1, 0.22, Z + 0.45) }, { 0.37, v(X + 0.3, 0, Z + 0.4), hold = true }, { 0.52, v(X + 0.3, 0, Z + 0.4), hold = true }, { 0.66, v(X + 0.25, h * 0.35, Z + 0.95) }, { 0.82, v(-1.9, h * 0.9 + 0.3, z + 2.35) }, { 0.95, v(-0.4, h + 0.95, z + 2.5) }, { 1.06, v(1.2, h + 0.75, z + 1.7) }, { 1.17, v(2, h - 0.4, z + 0.7) }, { 1.27, v(ride.rf.X * k + 0.35, h - 1.4 * k, z) }, { 1.38, v(ride.rf.X * k + 0.25, h - 1.75 * k, z - 0.25) }, { 1.54, ride.rf } },
		lt = { { 0, V3(-1.57, 0, 0) }, { 0.25, V3(-1.1, 0, 0) }, { 0.5, V3(-0.9, 0.2, 0) }, { 0.64, V3(-0.9, 0.3, 0) }, { 1.05, V3(-0.2, 0.6, 0) }, { 1.35, ride.lt } },
		rt = { { 0, V3(1.57, 0, 0) }, { 0.35, V3(1.1, 0, 0) }, { 0.52, V3(1, 0.4, 0) }, { 0.8, V3(0.7, 1, 0) }, { 1.05, V3(0.3, 0.9, 0) }, { 1.35, ride.rt } },
		lh = { { 0, V3(0.3, -1.3, -0.5) }, { 0.2, V3(0.2, 0.3, -1.2) }, { 1.1, V3(0.4, 0.3, -1.2) }, { SAT, ride.lh } },
		rh = { { 0, V3(0.3, -1.3, -0.5) }, { 0.25, V3(0.2, 0.3, -1.2) }, { 1.1, V3(0.4, 0.3, -1.2) }, { SAT, ride.rh } },
	}
	local s = Stance.play(S :: any, t, ride)
	if t > 1.08 then
		local low = Kit.touch(b, s.hip * k + V3(0, st, 0), A(0, s.lean.Y, 0) * A(-s.lean.X, 0, -s.lean.Z), one.low, one.deep) * ease((t - 1.1) / 0.1)
		s.hip += V3(0, if t > SAT + 0.02 then low else max(0, low), 0) / k
	end
	if t > 0.62 and not one.hits.step then -- вес пришёл на бедро
		one.hits.step = true
		Kit.hit(b, 2 * b.s)
	end
	local o: any = { step = true }
	local take, let = ease((t - 0.14) / 0.2), 1 - ease((t - 0.95) / 0.12)
	local grab = ease((t - 1.12) / 0.16)
	local up = V3(-0.5, 0.8, 0.3)
	o.lh = if t > 1.09 then { at = Kit.grip(b, -1), n = V3(-0.6, 0.7, 0.1), w = grab } else { at = g, n = up, w = take * let }
	o.rh = if t > 1.09 then { at = Kit.grip(b, 1), n = V3(0.6, 0.7, 0.1), w = grab } else { at = g2, n = up, w = ease((t - 0.2) / 0.18) * let }
	return s, o
end

-- Сход с горки: лев сел, седок перенёс ногу через холку, сел боком, съехал по крестцу и бедру, руки вверх; на снегу присел и пробежал.
local EXIT = 3.5
Beast.leave = { long = 1.2, off = 0.4, feet = 0.8, aside = 2.4, pose = function(one: any, t: number): (string?, number)
	local own = manners(one)
	own.sit = 1
	own.glance = one.side * -0.5 * hill(t, 0.75, 1.1, 5, 6)
	return "lie", 0.36
end }
function Beast.spot(one: any): CFrame
	return CF(one.side * (one.look.wide + 1.5), 0, EXIT) * A(0, -one.side * pi / 2, 0)
end
function Beast.slide(one: any, t: number): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X, Z = -(one.look.wide + 1.5), EXIT
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local function on(x: number, back: number, up: number): Vector3 -- таз на спине: вбок, вдоль неё к хвосту и над ней
		local p = q * V3(x, up + one.low, back)
		return v(p.X, p.Y - st, p.Z)
	end
	local S: Trip = {
		hip = { { 0, ride.hip }, { 0.16, on(0, 0.05, 0.12) }, { 0.34, on(-0.3, 0.5, 0.05) }, { 0.5, on(-1.05, 1.3, -0.12) }, { 0.64, v(X + 0.95, max(0.5, y * 0.3), Z - 0.1) }, { 0.8, v(X + 0.1, -0.05, Z) }, { 0.92, v(X, -0.5, Z) }, { 1.1, v(X, 0, Z) }, { 1.2, v(X, 0, Z) } },
		lean = { { 0, ride.lean }, { 0.18, V3(-0.12, 0.55, 0) }, { 0.34, V3(-0.28, 1.35, 0) }, { 0.5, V3(-0.5, 1.75, 0) }, { 0.66, V3(-0.35, 1.7, 0) }, { 0.8, V3(0, 1.57, 0) }, { 0.92, V3(0.28, 1.57, 0) }, { 1.2, V3(0, 1.57, 0) } },
		back = { { 0, ride.back }, { 0.3, V3(0.12, 0, 0) }, { 0.5, V3(0.02, 0, 0) }, { 0.8, V3(0.05, 0, 0) }, { 0.93, V3(0.32, 0, 0) }, { 1.2, V3(0, 0, 0) } },
		look = { { 0, ride.look }, { 0.2, V3(0.9, -0.2, 0) }, { 0.45, V3(1.57, -0.2, 0) }, { 0.8, V3(1.57, -0.35, 0) }, { 1, V3(1.45, 0.1, 0) }, { 1.2, V3(1.3, 0.1, 0) } },
		rf = { { 0, ride.rf }, { 0.1, v(1.45, h - 0.5 * k, z - 0.7) }, { 0.2, v(0.7, h + 0.75, z - 1) }, { 0.3, v(-0.7, h + 0.75, z - 0.5) }, { 0.42, v(-1.9, h + 0.05, z + 0.4) }, { 0.6, v(X - 0.35, h * 0.4, Z - 0.5) }, { 0.78, v(X - 0.1, 0, Z - 0.35), hold = true }, { 1.2, v(X - 0.05, 0, Z - 0.35) } },
		lf = { { 0, ride.lf }, { 0.2, v(1.95, h - 1.3 * k, z + 0.15) }, { 0.4, v(2.35, h - 1 * k, z + 1.1) }, { 0.6, v(-X + 0.4, h * 0.35, Z + 0.2) }, { 0.8, v(-X + 0.05, 0, Z + 0.35), hold = true }, { 1.2, v(-X + 0.02, 0, Z + 0.35) } },
		lt = { { 0, ride.lt }, { 0.3, V3(1, 0.5, 0) }, { 0.5, V3(1.57, 0.5, 0) }, { 0.8, V3(1.57, 0, 0) }, { 1.2, V3(1.57, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.2, V3(-0.5, 1, 0) }, { 0.36, V3(-1.3, 0.8, 0) }, { 0.5, V3(-1.57, 0.5, 0) }, { 0.8, V3(-1.57, 0, 0) }, { 1.2, V3(-1.57, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.3, V3(0.9, 0.2, -0.6) }, { 0.5, V3(0.9, 1.3, -0.3) }, { 0.78, V3(1, 0.9, -0.5) }, { 0.95, V3(0.7, -0.6, -0.8) }, { 1.2, V3(0.35, -1.5, -0.1) } },
		rh = { { 0, ride.rh }, { 0.3, V3(0.9, 0.2, -0.6) }, { 0.5, V3(0.9, 1.3, -0.3) }, { 0.78, V3(1, 0.9, -0.5) }, { 0.95, V3(0.7, -0.6, -0.8) }, { 1.2, V3(0.35, -1.5, -0.1) } },
	}
	local s = Stance.play(S :: any, t, ride)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.6, 0.7, 0.1), w = 1 - ease((t - 0.14) / 0.14) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.6, 0.7, 0.1), w = 1 - ease((t - 0.02) / 0.14) }
	return s, o
end

return Beast :: Kit.Look
