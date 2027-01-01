--!strict
-- Небесный цилинь. Древний и учтивый: первым кланяется, ступает по облакам и не мнёт снега. Седока поднимает к седлу облако.
-- Солнечное кольцо уходит с холки назад и встаёт за спиной седока, как нимб. Главный миг: по облакам вверх, свечка в небе, седок раскинул руки перед солнцем.
-- Числа в мерках и радианах модели (assets/models/celestial_qilin.json), что значит каждое, сказано в Kit.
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

local Beast: any = {
	firm = true, height = 14, run = 38, touch = 0.55, alight = 0.43, fidget = true, close = 0.95, bye = true, nose = 8.9, zoom = 23, bounce = 15, start = 0.7, early = 1.6, turn = 0.9, pin = true, spring = 1.35, loft = 0.22, bow = 0.25, stoop = 0,
	seat = V3(0, 10.98, 2.35), reins = true, grip = { V3(0.75, 11.75, 0.1), V3(0.65, 11.6, 0.45) }, wide = 2.05, hang = V3(1.95, -1.6, -0.6),
	pad = { { -0.3, 11.02, 1.1, 0.59 }, { 0, 11.1, 1.1, 0.59 }, { 0.3, 11.02, 1.1, 0.59 }, { -0.3, 11.02, 1.4, 0.59 }, { 0, 11.1, 1.4, 0.59 }, { 0.3, 11.02, 1.4, 0.59 }, { -0.3, 10.98, 1.7, 0.59 }, { 0, 11.06, 1.7, 0.59 }, { 0.3, 10.98, 1.7, 0.59 }, { -0.3, 11.07, 2, 0 }, { 0, 11.2, 2, 0 }, { 0.3, 11.07, 2, 0 }, { -0.3, 11.1, 2.3, 0 }, { 0, 11.25, 2.3, 0 }, { 0.3, 11.1, 2.3, 0 }, { -0.3, 10.93, 2.6, 0 }, { 0, 11.25, 2.6, 0 }, { 0.3, 10.93, 2.6, 0 } },
	push = 2.2, track = "hoof", print = 0,
	legs = { LegFL = { tip = 1.34, heel = 0.03 }, LegFR = { tip = 1.34, heel = 0.03 }, LegBL = { tip = 1.9, heel = -0.5 }, LegBR = { tip = 1.9, heel = -0.5 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.7 + 0.055 * v end, duty = 0.6, high = { F = 2, B = 1.4 }, curl = { F = 0.95, B = 0.5 }, off = { LegBL = 0, LegFL = 0.25, LegBR = 0.5, LegFR = 0.75 }, hit = 0.2 } },
		{ name = "trot", gait = { from = 12, rate = function(v) return 1.28 + 0.042 * v end, duty = 0.4, high = { F = 2.8, B = 2 }, curl = { F = 1.2, B = 0.7 }, off = { LegFL = 0, LegBR = 0.02, LegFR = 0.5, LegBL = 0.52 }, hit = 0.3 } },
		{ name = "gallop", gait = { from = 27, rate = function(v) return 1.56 + 0.02 * v end, duty = 0.28, high = { F = 2.9, B = 2.6 }, curl = { F = 1.3, B = 0.8 }, off = { LegBL = 0, LegBR = 0.07, LegFL = 0.42, LegFR = 0.55 }, hit = 0.45 } },
	},
	stride = {
		walk = { B = { roll0 = 0.45, flat = 0.6, from = 0.193, sl = 0.102, ext = 0.921, swing = { { -0.1, V3(0.512, -2.85, 3.8) }, { 0, V3(0.353, -3.23, 3.75) }, { 0.113, V3(0.625, -2.84, 3.82) }, { 0.484, V3(1.17, -3.36, 1.96) }, { 0.681, V3(1.33, -3.35, 0.817) }, { 0.91, V3(2.36, -2.68, 1.65) }, { 1, V3(0.45, -3.07, -1.22) }, { 1.1, V3(2.36, -2.79, 2.25) } } }, F = { roll0 = 0.0809, flat = 0.487, from = 0.177, sl = 0.237, ext = 0.938, swing = { { -0.1, V3(0.732, -2.86, 3.4) }, { 0, V3(0.654, -3.77, 1.8) }, { 0.237, V3(1.3, -3.64, 1.81) }, { 0.508, V3(1.1, -3, 1.33) }, { 0.809, V3(0.536, -3.05, 0.684) }, { 0.91, V3(-0.313, -2.08, -1.2) }, { 1, V3(0.0809, -3.72, -0.0228) }, { 1.1, V3(-0.314, -1.94, -0.642) } } } },
		trot = { B = { roll0 = 0.375, flat = 0.6, from = 0.15, sl = -0.098, ext = 0.921, swing = { { -0.1, V3(0.583, -2.11, 4.07) }, { 0, V3(0.45, -3.38, 3.6) }, { 0.301, V3(1.17, -2.87, 3.36) }, { 0.588, V3(1.19, -3.19, 1.92) }, { 0.82, V3(1.13, -2.91, 0.858) }, { 0.91, V3(1.82, -0.0715, 1.51) }, { 1, V3(0.375, -3.25, -0.000857) }, { 1.1, V3(1.81, 0.4, 2.67) } } }, F = { roll0 = 0.0288, flat = 0.25, from = 0.452, sl = -0.285, ext = 0.975, swing = { { -0.1, V3(0.189, -2.49, 4.85) }, { 0, V3(0.442, -4.05, 1.55) }, { 0.279, V3(1.41, -3.97, 1.31) }, { 0.574, V3(0.911, -3.06, 0.0506) }, { 0.816, V3(0.0301, -2.87, -1.21) }, { 0.91, V3(-1.1, -2.16, -2.96) }, { 1, V3(0.0288, -4.07, -0.465) }, { 1.1, V3(-1.1, -1.71, -1.83) } } } },
		gallop = { B = { roll0 = 0.264, flat = 0.6, from = 0.15, sl = -0.0747, ext = 0.92, swing = { { -0.1, V3(0.244, -1.48, 4.17) }, { 0, V3(0.426, -2.83, 4.05) }, { 0.253, V3(1.29, -2.51, 3.35) }, { 0.614, V3(0.626, -3.03, 1.62) }, { 0.707, V3(0.428, -3.13, 1.24) }, { 0.895, V3(0.144, -3.26, -0.363) }, { 1, V3(0.264, -3.35, -5.52e-06) }, { 1.1, V3(0.131, -2.55, 2.61) } } }, F = { roll0 = 0.0999, flat = 0.588, from = 0.162, sl = -0.0435, ext = 0.945, swing = { { -0.1, V3(0.0847, -2.59, 3.13) }, { 0, V3(0.439, -3.31, 2.6) }, { 0.254, V3(1.16, -3.5, 2.19) }, { 0.584, V3(1.02, -2.92, 1.14) }, { 0.795, V3(0.794, -3.46, 0.953) }, { 0.91, V3(0.718, -3.59, 0.754) }, { 1, V3(0.0999, -4.16, -0.00189) }, { 1.1, V3(0.714, -3.27, 3.19) } } } },
	},
	soft = {
		EarL = { 3.1, 0.32, 0.5 }, EarR = { 2.9, 0.32, 0.5 }, WhiskL = { 1.5, 0.35, 0.35 }, WhiskR = { 1.45, 0.35, 0.35 }, WhiskL2 = { 1.2, 0.32, 0.5 }, WhiskR2 = { 1.15, 0.32, 0.5 },
		ManeA = { 2, 0.38, 0.28 }, ManeB = { 1.9, 0.38, 0.28 }, ManeC = { 2.2, 0.45, 0.16 },
		Tail = { 2.2, 0.42, 0.25 }, Tail2 = { 1.8, 0.38, 0.35 }, Tail3 = { 1.6, 0.36, 0.45 }, Tail4 = { 1.4, 0.34, 0.5 },
	},
	poses = {},
}
local P = Beast.poses

local WHITE, LAV, GOLD, SUN = Color3.fromHex("FBF8FF"), Color3.fromHex("C9BFFF"), Color3.fromHex("FFD95E"), Color3.fromHex("FFF3B8")
local MIST: Make.Burst = { color = WHITE, color2 = LAV, size = 1.5, life = 0.7, speed = 5, smoke = true, spread = 75, gravity = -1 }
local PUFFS: Make.Burst = { color = WHITE, color2 = LAV, size = 6, life = 0.9, speed = 9, smoke = true, spread = 180, gravity = -1 }
local SPARK: Make.Burst = { color = SUN, color2 = GOLD, size = 0.45, life = 0.8, speed = 7, spread = 180, gravity = -2, glow = 1 }

-- Грива и хвост это пламя: back насколько его сдувает назад, t фаза. Нижний ряд гривы стоит вперёд, иначе седок сидел бы в огне.
local function flame(o: Kit.Pose, back: number, sway: number, t: number)
	o.ManeA = V3(0.02 + 0.2 * back + 0.05 * sin(t * 2.1), 0, 0.4 * sway * sin(t))
	o.ManeB = V3(-0.5 + 0.1 * back + 0.05 * sin(t * 2.1 - 0.7), 0, 0.3 * sway * sin(t - 0.5))
	o.ManeC = V3(-1.45 + 0.04 * sin(t * 2.1 - 1.4), 0, 0.15 * sway * sin(t - 1))
	o.Tail = V3(0.12 - 0.12 * back + 0.03 * sin(t * 1.3), 0.5 * sway * sin(t), 0)
	o.Tail2 = V3(0.15 + 0.1 * back + 0.05 * sin(t * 1.3 - 0.7), 0.8 * sway * sin(t - 0.7), 0)
	o.Tail3 = V3(0.55 + 0.45 * back + 0.08 * sin(t * 1.3 - 1.4), sway * sin(t - 1.4), 0)
	o.Tail4 = V3(0.35 + 0.1 * back + 0.1 * sin(t * 1.3 - 2.1), 1.2 * sway * sin(t - 2.1), 0)
end
-- Усы плывут в воздухе: back насколько их сдувает.
local function whisk(o: Kit.Pose, back: number, t: number)
	for name, side in { WhiskL = -1, WhiskR = 1 } :: { [string]: number } do
		o[name] = V3(0.14 * sin(t * 1.1 + side), side * (0.12 * sin(t * 0.9) - 0.5 * back), 0.1 * side * sin(t * 0.7))
		o[name .. "2"] = V3(0.2 * sin(t * 1.1 + side - 0.9), side * (0.2 * sin(t * 0.9 - 0.9) - 0.35 * back), 0.14 * sin(t * 0.7 + side))
	end
end
local function ears(o: Kit.Pose, back: number, drop: number)
	o.EarL, o.EarR = V3(0, back, drop), V3(0, -back, -drop)
end

-- Стоит: шея высоко, дышит медленно, пламя и усы плывут.
local function rest(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local breath, lean = sin(t * 1.5), sin(t * 0.58)
	o.x, o.y, o.roll = 0.13 * lean, -0.22 + 0.06 * breath, -0.012 * lean
	o.arch, o.pitch = 0.012 * breath, 0.008 * sin(t * 0.53)
	o.neck = -0.16 + 0.025 * breath + 0.03 * sin(t * 0.41)
	o.look, o.tilt = 0.2 * sin(t * 0.4) + 0.1 * sin(t * 0.93 + 1), 0.035 * sin(t * 0.66 + 2)
	o.nose = 0.02 + 0.03 * sin(t * 0.6)
	ears(o, -0.25 * ease(2 * sin(t * 0.8)), 0.06)
	flame(o, 0, 0.1, t * 1.3)
	whisk(o, 0, t)
end
-- Круг 13 с: оглянулся на седока, выдохнул облачко, степенно кивнул с копытом вперёд, тряхнул гривой.
function P.idle(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	local t = (i.t + 3) % 13
	local back, huff, nod, toss = hill(t, 0.6, 1.3, 2.3, 3.1), hill(t, 3.9, 4.4, 4.5, 5.1), hill(t, 6, 6.8, 7.5, 8.3), hill(t, 10, 10.25, 11, 11.5)
	o.look = o.look * (1 - max(back, nod)) + 0.8 * back
	o.tilt += 0.16 * back + 0.16 * toss * sin((t - 10) * 13)
	o.neck += -0.12 * back + 0.14 * huff - 0.5 * nod - 0.1 * toss
	o.nose += 0.1 * huff - 0.5 * nod
	o.Neck2 = V3(-0.25 * nod, 0, 0)
	o.jaw = 0.22 * hill(t, 4.3, 4.5, 4.9, 5.3)
	o.bend = 0.1 * back
	o.y -= 0.35 * nod
	o.pitch -= 0.05 * nod
	if t > 5.95 and t < 8.35 then
		o.fFR = 1
	end
	o.FR, o.cFR = V3(0, 1.5, -1.1) * hill(t, 6, 6.6, 7.6, 8.3), 1.05 * hill(t, 6, 6.6, 7.6, 8.3)
	o.x -= 0.2 * hill(t, 6, 6.6, 7.6, 8.3)
	o.ManeA += V3(0.2 * toss, 0, 0.25 * toss * sin((t - 10.1) * 13))
	o.ManeB += V3(0.1 * toss, 0, 0.2 * toss * sin((t - 10.18) * 13))
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.55 + 0.13 * wave(p, 0.12, 2)
	o.pitch, o.roll = 0.015 * wave(p, 0.2, 2), 0.03 * wave(p, 0.05)
	o.x, o.bend = -0.13 * wave(p, 0.05), 0.05 * wave(p, 0.3)
	o.arch = 0.016 * wave(p, 0.4, 2)
	o.neck, o.nose = -0.22 + 0.06 * wave(p, 0.3, 2), 0.05 - 0.03 * wave(p, 0.34, 2)
	o.look = -0.03 * wave(p, 0.3)
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 2.07), V3(0, 0, 2.07), V3(0, 0, 2.42), V3(0, 0, 2.42)
	ears(o, 0.1, 0.06 * wave(p, 0.4, 2))
	flame(o, 0.2, 0.12, i.t * 2)
	whisk(o, 0.3, i.t * 1.6)
end
-- Рысь парит: оттолкнулся от облака и завис.
function P.trot(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.55 + 0.45 * wave(p, 0.44, 2)
	o.pitch, o.roll = 0.02 + 0.014 * wave(p, 0.3, 2), 0.018 * wave(p, 0.2)
	o.bend, o.arch = 0.035 * wave(p, 0.25), 0.02 + 0.018 * wave(p, 0.4, 2)
	o.neck, o.nose = -0.24, 0.05
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 2.64), V3(0, 0, 2.64), V3(0, 0, 1.47), V3(0, 0, 1.47)
	ears(o, 0.2, 0.08 * wave(p, 0.6, 2))
	flame(o, 0.55, 0.1, i.t * 3)
	whisk(o, 0.7, i.t * 2.4)
end
function P.gallop(o: Kit.Pose, p: number, i: Kit.Info)
	local on = 0.8 + 0.2 * clamp((i.speed - 20) / 20, 0, 1)
	o.y = -0.34 + on * (1 - min(0.8, 0.3 * abs(i.turn))) * (0.28 * wave(p, 0.93) + 0.26 * wave(p, 0.9, 2)) -- в повороте подскок меньше: колено успевает сложиться
	o.z = -0.2 * wave(p, 0.35)
	o.pitch = on * 0.12 * wave(p, 0.27)
	o.arch = on * 0.18 * wave(p, 0.9)
	o.roll = 0.018 * wave(p, 0.05) + 0.03 * clamp(i.turn, -2.5, 2.5)
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 2.45), V3(0, 0, 2.45), V3(0, 0, 2.35), V3(0, 0, 2.35)
	o.neck = -0.42 - on * 0.08 * wave(p, 0.3) -- голова вперёд: дорогу видно
	o.nose = 0.24
	o.Neck2 = V3(-0.1, 0, 0)
	ears(o, 0.45, 0.12 + 0.08 * wave(p, 0.2))
	flame(o, 1, 0.07, i.t * 4.2)
	whisk(o, 1, i.t * 3.2)
end

-- Прыжок. С разбега стелется; на месте лёгкий скачок с четырёх ног.
local FRONT = { { 0, V3(0, 2.4, 0.1) }, { 0.25, V3(0, 3.7, -1) }, { 0.55, V3(0, 3.4, -1.7) }, { 0.82, V3(0, 1.3, -2.9) }, { 1, V3(0, 0.4, -2.1) } }
local BACK = { { 0, V3(0, 0.1, 2.7) }, { 0.25, V3(0, 1.4, 3.5) }, { 0.55, V3(0, 2.8, 2.8) }, { 0.85, V3(0, 2.3, 1.5) }, { 1, V3(0, 1.3, 0.7) } }
local POGO = { { 0, V3(0, 0, 0.2) }, { 0.25, V3(0, 0.1, 0.3) }, { 0.55, V3(0, 2, 0.1) }, { 0.85, V3(0, 0.4, -0.2) }, { 1, V3(0, 0, -0.1) } }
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
	o.cBL = 0.5 * tuck * (1 - far) + far * keys({ { 0, 0.5 }, { 0.3, 0.75 }, { 0.7, 0.75 }, { 1, 0.6 } }, u)
	o.cBR = o.cBL
	o.pitch = far * keys({ { 0, 0.22 }, { 0.3, 0.16 }, { 0.6, -0.02 }, { 0.92, -0.14 }, { 1, -0.14 } }, u) + 0.05 * (1 - far) * sin(u * 9)
	o.arch = far * keys({ { 0, -0.08 }, { 0.4, -0.06 }, { 0.75, 0.08 }, { 1, 0.12 } }, u) + (1 - far) * 0.14 * hill(u, 0.1, 0.4, 0.7, 1)
	o.y = far * keys({ { 0, -0.85 }, { 0.2, -0.5 }, { 1, -0.15 } }, u)
	o.neck = -0.2 + far * keys({ { 0, -0.1 }, { 0.5, -0.3 }, { 1, -0.12 } }, u)
	o.nose = 0.1 - 0.12 * ease(u) * far
	ears(o, 0.35 * far, 0.1 + 0.3 * sin(u * pi))
	flame(o, 0.5 + 0.5 * far - 0.5 * ease(u), 0.05, i.t * 4)
	whisk(o, 0.9 * far, i.t * 3)
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.y -= 1
	flame(o, 0.6, 0.06, i.t * 4)
end

-- Принимает седока: own.bowed поклон с вытянутой вперёд ногой, own.sag просел под весом. Ведут посадка и сход.
function P.lie(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	local own, side = i.own, i.own.near or -1
	local bowed, glance = own.bowed or 0, own.glance or 0
	o.y, o.pitch = o.y - 0.5 - 0.75 * bowed, -0.1 * bowed
	o.neck -= 0.55 * bowed
	o.nose -= 0.42 * bowed
	o.Neck2 = V3(-0.25 * bowed, 0, 0)
	o.look, o.tilt = o.look * 0.3 + glance, -0.12 * glance
	o.FL, o.FR = V3(0.1, 0, if side < 0 then 0 else -1.5 * (own.stretch or 0)), V3(0.1, 0, if side < 0 then -1.5 * (own.stretch or 0) else 0)
	ears(o, 0.2, 0.1)
end

-- Трюк «лестница в небо». Присел; восемь тактов рыси по облакам, каждое копыто ставит под себя облако выше прежнего; наверху свечка на большом облаке перед солнцем;
-- облако лопнуло, зверь плавно падает и садится в клубы, кивает.
local LONG = 5
local T0, STEP, H, LEAP, LAND = 0.42, 0.27, 6, 3.62, 4.28
local TOP = T0 + 8 * STEP
local DRIFT = 1.7 -- на сколько облако уплывает назад под стоящим копытом: зверь идёт, а не топчется
local RISE = { { T0, 0 }, { T0 + STEP, 0.45 }, { T0 + 4 * STEP, 0.5 * H }, { T0 + 6.6 * STEP, 0.93 * H }, { T0 + 7.8 * STEP, H }, { LEAP, H } }
local V0 = 2.6
local G = (H + V0 * (LAND - LEAP)) * 2 / (LAND - LEAP) ^ 2
local function aloft(t: number): number -- высота тела, мерки модели
	if t < LEAP then
		return max(0, keys(RISE, t))
	elseif t < LAND then
		local u = t - LEAP
		return H + V0 * u - G * u * u / 2
	end
	return 0
end
local function level(beat: number): number -- высота облака такта
	return if beat < 0 then 0 else min(H, H * (beat + 1) / 7)
end
-- Где копыто на лестнице: вынос и высота над снегом, насколько согнуто. pair 0 это левая передняя с правой задней.
local function rung(t: number, pair: number): (number, number, number)
	local n = math.floor((t - T0) / STEP)
	local u = (t - T0) / STEP - n
	if t < T0 then
		return 0, 0, 0
	end
	local function back(beat: number, v: number): number -- куда уплыло облако: v доли такта после касания
		return if beat < 0 or beat > 5 then 0 else DRIFT * (v - 0.5)
	end
	if n % 2 == pair and n < 8 then -- вынос
		local was = back(n - 2, 1)
		local e = ease(u)
		return was + (back(n, 0) - was) * e, level(n - 2) + (level(n) - level(n - 2)) * ease(u * 1.25), sin(pi * u ^ 0.9)
	end
	local beat = min(n - 1, if pair == 0 then 6 else 7)
	return back(beat, if beat > 5 then 0 else (t - T0) / STEP - beat - 1), level(beat), 0
end
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	rest(o, p, i)
	local calm = 1 - hill(t, 0.05, 0.3, 4.6, 4.97)
	local press = hill(t, 0, 0.26, 0.34, 0.56)
	local climb = hill(t, T0 - 0.05, T0 + 0.25, TOP - 0.25, TOP + 0.1)
	local rear = hill(t, TOP + 0.08, TOP + 0.5, 3.28, LEAP - 0.06)
	local crouch = hill(t, 3.3, LEAP - 0.08, LEAP - 0.06, LEAP + 0.1)
	local fall = hill(t, LEAP, LEAP + 0.18, LAND - 0.12, LAND + 0.05)
	local hit, nod = hill(t, LAND - 0.01, LAND + 0.1, LAND + 0.13, LAND + 0.45), hill(t, LAND + 0.15, LAND + 0.38, LAND + 0.42, LONG - 0.06)
	local q = (t - T0) / STEP
	local beat, sway = climb * sin((q % 1) * pi), climb * sin(q * pi)
	o.x = o.x * calm + 0.16 * sway
	o.y += aloft(t) - 0.75 * press + 0.34 * beat - 0.25 * climb + 2 * rear - 0.9 * crouch - 0.9 * hit
	o.z = 0.35 * rear
	o.pitch += -0.05 * press + 0.16 * climb + 0.6 * rear - 0.06 * crouch + fall * keys({ { LEAP, 0.06 }, { LEAP + 0.25, -0.03 }, { LAND, -0.07 } }, t) - 0.03 * hit
	o.roll = o.roll * calm - 0.035 * sway
	o.arch += 0.05 * climb + 0.04 * rear + 0.05 * fall
	o.neck = o.neck * calm - 0.16 * (1 - calm) - 0.12 * press + 0.1 * climb - 0.08 * beat + 0.06 * rear - 0.2 * fall - 0.12 * hit - 0.42 * nod
	o.nose = o.nose * calm - 0.12 * climb - 0.06 * rear + 0.1 * fall - 0.45 * nod
	o.Neck2 = V3(-0.05 * climb - 0.25 * nod, 0, 0)
	o.look, o.tilt = o.look * calm + 0.08 * sway, o.tilt * calm + 0.04 * sway
	o.jaw = 0.3 * hill(t, TOP + 0.4, TOP + 0.6, 3.1, 3.35)
	i.own.soar = aloft(t) * 0.5 + 0.5 * rear
	i.own.steps = if t < LAND then t else 0
	ears(o, 0.3 * climb + 0.2 * rear, 0.08 + 0.1 * beat + 0.3 * fall)
	flame(o, 0.35 * climb - 0.35 * rear - 0.6 * fall + 0.3 * hit, 0.1 + 0.1 * climb, i.t * (1.3 + climb))
	whisk(o, 0.35 * climb - 0.4 * fall, i.t * 1.6)
end
Beast.trick = { long = LONG, sound = (TOP + 0.35) / LONG, event = "big", high = H }

-- Солнечное кольцо: висит за спиной седока, хвост проходит в него. Не трясётся с телом, а плывёт за ним.
local DOCK = V3(0, -1.6, 5.1)
function Beast.finish(o: any, b: Kit.Body, dt: number)
	local own, s = b.own, b.s
	local shy = own.shy or 0 -- хвост в сторону от того, кто садится и слезает
	if shy ~= 0 then
		o.Tail += V3(-0.12 * abs(shy), -0.35 * shy, 0)
		o.Tail2 += V3(0, -0.35 * shy, 0)
	end
	local node = b.rig.nodes[b.index.Halo]
	local y = ((o.y or 0) * s + b.bob) / s
	own.haloY = (own.haloY or y) + (y - (own.haloY or y)) * (1 - exp(-dt * 5))
	local bx, _, bz = b.chest:ToEulerAnglesYXZ()
	own.haloX = (own.haloX or 0) + (clamp(b.spin[1] * 0.1, -0.35, 0.35) - (own.haloX or 0)) * (1 - exp(-dt * 6))
	node.rot = CF((DOCK + V3(own.haloX, clamp(own.haloY - y, -0.45, 0.45) + 0.12 * sin(b.t * 1.2), 0)) * s) * A(-0.55 * clamp(bx, -0.5, 0.5), 0, 0.09 * sin(b.t * 0.8) - 0.5 * bz)

	local t: number = own.steps or 0
	if b.state ~= "trick" then
		own.steps, t = 0, 0
	end
	if t <= 0 then
		return
	end
	local hinge = CF(b.homes.Chest)
	local at = CF((o.x or 0) * s, (o.y or 0) * s + b.bob, (o.z or 0) * s) * hinge * A((o.pitch or 0) + (o.arch or 0) / 2, (o.yaw or 0) - (o.bend or 0) * 0.4, o.roll or 0) * hinge:Inverse()
	local rear = hill(t, TOP + 0.1, TOP + 0.48, 3.3, LEAP - 0.08)
	local off = ease((t - LEAP) / 0.16) -- облако пропало: копыта держатся тела
	for _, l in b.legs do
		local left = l.side < 0
		local z, y2, lift = rung(t, if l.front == left then 0 else 1)
		local p = V3(l.a.X / s, y2 + (if l.front then 1.9 else 1.1) * lift, l.a.Z / s + z - (if l.front then 0.8 else 0) * lift)
		local curl = (if l.front then 1.15 else 0.5) * lift
		if l.front and rear > 0 then -- свечка: подобраны под грудь
			p = p:Lerp(V3(l.a.X / s, H + 6.6 + 0.3 * sin(t * 7 + (if left then 0 else pi)), l.a.Z / s - 1.5 + (if left then 0.5 else -0.1)), rear)
			curl += 1.35 * rear
		end
		if off > 0 then
			local open = ease((t - LAND + 0.3) / 0.28)
			local tuck = (if l.front then V3(0, 2.6, -0.9) else V3(0, 1.5, 1.6)):Lerp(if l.front then V3(0, 0.1, -0.7) else V3(0, 0.1, 0.5), open)
			p = p:Lerp(V3(l.a.X / s, aloft(t), l.a.Z / s) + tuck, off)
			curl += off * (1 - open) * (if l.front then 1.1 else 0.6)
		end
		local q = at:Inverse() * (p * s + V3(0, l.a.Y, 0)) - l.a
		o["f" .. l.key] = 1
		o[l.key] = V3(q.X * l.side, q.Y, q.Z) / s
		o["c" .. l.key] = curl + (o.pitch or 0) + (o.arch or 0) / 2
	end
end
-- Облачка на копытах: лежат ровно под носком, а не встают на ребро вместе с пяткой.
function Beast.plant(b: Kit.Body, _: CFrame)
	local s = b.s
	for _, l in b.legs do
		local node = b.rig.nodes[b.index["HornCloud" .. l.key]]
		if node and l.sole then
			local foot = CF(l.ankle) * (l.sole :: CFrame).Rotation
			local look = foot.LookVector
			local tipped = math.asin(clamp(look.Y, -1, 1)) -- минус: пятка вверху
			local face = math.atan2(-look.X, -look.Z)
			if abs(look.Y) > 0.95 then -- копыто отвесно: куда смотрит, говорит подъём
				face = math.atan2(-foot.UpVector.X * -math.sign(look.Y), -foot.UpVector.Z * -math.sign(look.Y))
			end
			local toe = foot * V3(0, -l.a.Y, -l.tip)
			local goal = CF(toe) * A(0, face, 0) * A(clamp(0.45 * tipped, -0.5, 0.5), 0, 0) * CF(0, 0.66 * s, (l.tip - 0.4 * s) * (1 - 0.7 * ease(-tipped / 1.2)))
			node.rot = (foot * CF(node.offset.Position)):Inverse() * goal
		end
	end
end

-- Облако: ком в середине, комья вокруг и сиреневое дно. size 1: на одно копыто. full: ещё два кома, большому облаку.
local PUFF: { any } = { { V3(0, -0.5, 0), V3(2.5, 1.7, 2.3), 0 }, { V3(1.15, -0.62, 0.55), V3(1.8, 1.35, 1.7), 1 }, { V3(-1.1, -0.66, -0.4), V3(1.9, 1.25, 1.7), 2.2 }, { V3(0, -1, 0), V3(3.1, 0.9, 2.8), 0.6 }, { V3(0.35, -0.5, -1.05), V3(1.8, 1.4, 1.6), 3 }, { V3(-0.45, -0.58, 1.1), V3(1.9, 1.3, 1.5), 4 } }
local function cloud(one: any, tools: any, key: string, at: CFrame, size: number, full: boolean?)
	for n, q in PUFF do
		if n > 4 and not full then
			break
		elseif size < 0.04 then
			tools.bare(one, key .. n)
		else
			tools.lump(one, key .. n, q[2] * size, at * CF(q[1] * size) * A(0, q[3], 0), if n == 4 then LAV else WHITE)
		end
	end
end
local function pop(t: number, born: number, gone: number): number -- надулось с перелётом, сдулось
	return keys({ { born, 0 }, { born + 0.1, 1.12 }, { born + 0.2, 1 }, { max(born + 0.25, gone), 1 }, { max(born + 0.25, gone) + 0.28, 0 } }, t)
end
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame, size = one.at, b.s
	local climb = hill(t, T0, T0 + 0.25, TOP - 0.2, TOP + 0.1)
	local rear = hill(t, TOP + 0.1, TOP + 0.5, 3.25, LEAP - 0.04)
	local fall, hit = hill(t, LEAP + 0.02, LEAP + 0.2, LAND - 0.1, LAND + 0.04), hill(t, LAND, LAND + 0.12, LAND + 0.15, LAND + 0.5)
	local wide = hill(t, TOP + 0.15, TOP + 0.55, 3.2, LEAP - 0.1)
	local q = (t - T0) / STEP
	local sway, beat = climb * sin(q * pi), climb * sin((q % 1) * pi)
	-- Лестница: пригнулся и ведёт бёдрами. Свечка: раскинул руки, лицо к небу. Падение: привстал над седлом, приземление принимают ноги.
	s.back += V3(0.16 * climb - 0.08 * beat + 0.3 * rear - 0.16 * wide + 0.12 * fall + 0.34 * hit, -0.1 * sway, 0.12 * sway)
	s.lean += V3(0.1 * climb + 0.14 * rear, 0, -0.05 * sway)
	s.look += V3(0.06 * sway, 0.18 * climb + 0.3 * wide - 0.3 * fall - 0.15 * hit, 0)
	hands.lh, hands.rh = { free = wide }, { free = wide }
	local flap = 0.12 * sin(t * 6)
	s.lh = s.lh:Lerp(V3(1.5, 0.5 + flap, -0.25), wide)
	s.rh = s.rh:Lerp(V3(1.5, 0.5 + flap, -0.25), wide)
	Saddle.rest(one, s, 0.12 * fall)
	for n = 0, 7 do -- облака под копытами: пара на такт
		local lands = T0 + (n + 1) * STEP
		local gone = if n > 5 then LEAP else min(LEAP - 0.3, lands + 3.6 * STEP)
		for _, l in b.legs do
			if (if l.front == (l.side < 0) then 0 else 1) == n % 2 then
				local v = (t - lands) / STEP
				local z = if n > 5 then 0 else DRIFT * (v - 0.5)
				cloud(one, tools, "step" .. n .. l.key, base * CF(l.a.X, level(n) * size, l.a.Z + (z - 0.4) * size), 1.15 * size * pop(t, lands - 0.14, gone))
			end
		end
	end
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
	for k = 0, 7 do
		on(T0 + (k + 1) * STEP, function()
			Kit.hit(b, 1 * b.s)
			for _, l in b.legs do
				if (if l.front == (l.side < 0) then 0 else 1) == k % 2 then
					Fx.burst(base * CF(l.a.X, level(k) * size, l.a.Z), 3, MIST)
					Fx.burst(base * CF(l.a.X, level(k) * size, l.a.Z), 2, SPARK)
				end
			end
			tools.hear((base * CF(0, level(k) * size, 0)).Position, "step", 1.1 + 0.07 * k, 0.6)
		end)
	end
	on(TOP + 0.5, function()
		local ring = base * Kit.bone(b, "Halo")
		for a = 0, 11 do
			Fx.burst(ring * CF(5.8 * size * sin(a * TAU / 12), 5.8 * size * cos(a * TAU / 12), 0), 2, SPARK)
		end
	end)
	on(LEAP, function()
		for _, l in b.legs do
			Fx.burst(base * CF(l.a.X, H * size, l.a.Z), 5, MIST)
		end
		tools.hear(base.Position, "snow_out", 1.3, 0.5)
	end)
	on(LAND, function()
		Kit.hit(b, 8 * b.s)
		for a = 0, 7 do
			Fx.burst(base * A(0, a * TAU / 8, 0) * CF(0, 0.5, -3) * A(-1.2, 0, 0), 3, MIST)
		end
		tools.hear(base.Position, "land", 1, 0.8)
	end)
end

-- Посадка. Зверь кланяется с вытянутой ногой; под игроком надувается облако и поднимает его вровень со спиной; он переносит ногу и садится, облако тает.
local STAND = 1.2 -- где стоит игрок вдоль зверя, studs
local SAT = 1.34
local UP, HIGH = 0.3, 0.86 -- облако поднимается
local function bedside(one: any): number
	return one.look.wide + 1.55
end
function Beast.berth(one: any): CFrame
	return A(0, -one.side * pi / 2, 0) * CF(-one.side * bedside(one), 0, -STAND)
end
local function manners(one: any)
	local own = one.body.own
	own.near, own.bowed, own.stretch = one.side, 0, 0
	return own
end
Beast.board = { long = 1.85, root = 0.8, free = 1.46, sat = SAT, weight = 7, pose = function(one: any, t: number): (string?, number)
	local own = manners(one)
	own.glance = one.side * -0.5 * hill(t, 0, 0.25, 0.9, 1.2)
	own.shy = one.side * hill(t, 0, 0.3, 1.3, 1.85)
	own.bowed = hill(t, 0, 0.3, 0.75, 1.1)
	own.stretch = hill(t, 0, 0.2, 0.9, 1.2)
	return if t < SAT + 0.02 then "lie" else nil, if t < SAT then 0.24 else 0.4
end }
local function deck(one: any): number -- докуда поднимает облако: ступни там, откуда таз чуть выше седла
	local k = one.doll.k
	return Saddle.sit(one).hip.Y * k + 0.35
end
type Trip = { [string]: { any } }
function Beast.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X, Z = -bedside(one), STAND
	local top = deck(one)
	local c = top * keys({ { UP, 0 }, { UP + 0.12, 0.08 }, { (UP + HIGH) / 2, 0.55 }, { HIGH - 0.06, 1.02 }, { HIGH + 0.06, 1 } }, clamp(t, UP, HIGH + 0.06)) -- высота облака
	c += 0.32 * hill(t, 0, 0.14, 9, 10) -- надулось под ногами
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local S: Trip = {
		hip = { { 0, v(X, 0, Z) }, { 0.16, v(X, c - 0.3 * k, Z) }, { 0.32, v(X + 0.05, c - 0.45 * k, Z) }, { 0.56, v(X + 0.1, c - 0.2 * k, Z) }, { HIGH, v(X + 0.3, c - 0.05 * k, Z + 0.2) }, { 1, v(X * 0.62, y + 0.6, Z * 0.5 + z * 0.5 - 0.2) }, { 1.16, v(X * 0.22, y + 0.7, z - 0.3) }, { 1.24, v(X * 0.08, y + 0.42, z - 0.25) }, { SAT, v(0, y, z), hold = true }, { 1.54, ride.hip } },
		lean = { { 0, V3(0.05, -1.57, 0) }, { 0.3, V3(0.16, -1.4, 0) }, { 0.6, V3(0.02, -0.9, 0) }, { HIGH, V3(0.1, -0.45, 0.06) }, { 1.02, V3(0.3, -0.2, 0.16) }, { 1.18, V3(0.22, -0.05, 0.06) }, { SAT, V3(0, 0, 0) }, { 1.54, ride.lean } },
		back = { { 0, V3(0.12, 0, 0) }, { 0.3, V3(0.3, 0, 0) }, { 0.6, V3(-0.04, 0, 0) }, { 1, V3(0.2, 0.05, 0) }, { 1.2, V3(0.04, 0, 0) }, { 1.42, V3(0.38, 0, 0), hold = true }, { 1.62, V3(-0.08, 0, 0) }, { 1.85, ride.back } },
		look = { { 0, V3(-1.2, 0.05, 0) }, { 0.24, V3(-0.3, -0.5, 0) }, { 0.6, V3(-0.5, -0.1, 0) }, { HIGH, V3(-0.4, -0.3, 0) }, { SAT, V3(0, -0.25, 0) }, { 1.6, V3(0, 0.12, 0) }, { 1.85, ride.look } },
		lf = { { 0, v(-X + 0.1, c, Z - 0.5), hold = true }, { HIGH + 0.18, v(-X + 0.05, c, Z - 0.45), hold = true }, { 1.18, v(ride.lf.X * k + 0.4, max(c - 0.5, h - 1.5 * k), Z * 0.5 + z * 0.5) }, { 1.34, v(ride.lf.X * k + 0.25, h - 1.75 * k, z - 0.2) }, { 1.56, ride.lf } },
		rf = { { 0, v(X + 0.1, c, Z + 0.5), hold = true }, { HIGH - 0.06, v(X + 0.15, c, Z + 0.55), hold = true }, { HIGH + 0.06, v(X * 0.8, c + 1, z + 0.6) }, { 1.04, v(-0.7, h + 1.4, z + 0.35) }, { 1.16, v(1.35, h + 1, z + 0.35) }, { 1.28, v(ride.rf.X * k + 0.35, h - 1.1 * k, z + 0.1) }, { 1.4, v(ride.rf.X * k + 0.22, h - 1.75 * k, z - 0.25) }, { 1.58, ride.rf } },
		lt = { { 0, V3(-1.57, 0, 0) }, { 0.6, V3(-0.9, 0.2, 0) }, { 1.1, V3(-0.3, 0.4, 0) }, { 1.4, ride.lt } },
		rt = { { 0, V3(1.57, 0, 0) }, { 0.6, V3(0.9, 0.2, 0) }, { 0.98, V3(0.5, 0.9, 0) }, { 1.4, ride.rt } },
		lh = { { 0, V3(0.5, -1.4, -0.3) }, { 0.3, V3(0.95, -0.9, -0.4) }, { 0.6, V3(1.3, -0.25, -0.2) }, { HIGH, V3(1.1, -0.3, -0.5) }, { 1.34, ride.lh } },
		rh = { { 0, V3(0.5, -1.4, -0.3) }, { 0.3, V3(0.95, -0.9, -0.5) }, { 0.6, V3(1.2, -0.1, -0.4) }, { 0.8, V3(0.5, -0.4, -1.1) }, { 1.34, ride.rh } },
	}
	local s = Stance.play(S :: any, t, ride)
	if t > 1.14 then
		local low = Kit.touch(b, s.hip * k + V3(0, one.doll.d.stand, 0), A(0, s.lean.Y, 0) * A(-s.lean.X, 0, -s.lean.Z), one.low, one.deep) * ease((t - 1.16) / 0.1)
		s.hip += V3(0, if t > SAT + 0.02 then low else max(0, low), 0) / k
	end
	local face = one.at * CF(-X * one.side, 0, Z)
	cloud(one, tools, "lift", face * CF(0, c, 0), 1.5 * pop(t, 0, 1.12), true)
	if not one.hits.lift then
		one.hits.lift = true
		Fx.burst(face, 8, MIST)
		tools.hear(face.Position, "snow_out", 1.4, 0.45)
	elseif t > 1.14 and not one.hits.melt then
		one.hits.melt = true
		Fx.burst(face * CF(0, c, 0), 8, MIST)
	end
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.6, 0.7, 0.1), w = ease((t - 1.02) / 0.22) }
	local palm, grab = hill(t, 0.72, 0.92, 1.08, 1.2), ease((t - 1.16) / 0.16)
	o.rh = if grab > 0 then { at = Kit.grip(b, 1), n = V3(0.6, 0.7, 0.1), w = grab } else { at = q * V3(-0.1, 0.2, -1.1), n = V3(0, 1, 0), w = palm }
	return s, o
end

-- Сход: перекинул ногу, соскочил на подплывшее облако, и оно опускает его на снег.
Beast.leave = { long = 1.2, off = 0.42, feet = 0.9, aside = 1.6, pose = function(one: any, t: number): (string?, number)
	local own = manners(one)
	own.bowed = 0.7 * hill(t, 0.3, 0.8, 1.2, 1.5)
	own.stretch = 0
	own.glance = 0
	own.shy = one.side * ease(t / 0.3)
	return "lie", 0.22
end }
local DROP = 1.2
local function side(one: any): number
	return one.look.wide + 1.7
end
function Beast.spot(one: any): CFrame
	return CF(one.side * side(one), 0, DROP) * A(0, -one.side * pi / 2, 0)
end
function Beast.slide(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X, Z = -side(one), DROP
	local c = (y - 0.5) * keys({ { 0.38, 1 }, { 0.46, 0.95 }, { 0.66, 0.5 }, { 0.84, 0.05 }, { 0.92, 0 } }, clamp(t, 0.38, 0.92)) + 0.3 * (1 - ease((t - 0.86) / 0.24))
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local S: Trip = {
		hip = { { 0, ride.hip }, { 0.14, v(0, y + 0.18 * k, z - 0.3 * k) }, { 0.28, v(X * 0.3, y + 0.35, z - 0.25) }, { 0.42, v(X * 0.85, c + 0.1, (z + Z) / 2) }, { 0.54, v(X, c - 0.5 * k, Z) }, { 0.74, v(X, c - 0.25 * k, Z) }, { 0.9, v(X, c - 0.4 * k, Z) }, { 1.1, v(X, c, Z) }, { 1.2, v(X, 0, Z) } },
		lean = { { 0, ride.lean }, { 0.16, V3(0.05, 0.5, 0) }, { 0.3, V3(0, 1.2, 0) }, { 0.46, V3(0.08, 1.57, 0) }, { 0.7, V3(0, 1.57, 0) }, { 0.92, V3(0.12, 1.57, 0) }, { 1.2, V3(0, 1.57, 0) } },
		back = { { 0, ride.back }, { 0.3, V3(0.15, 0, 0) }, { 0.54, V3(0.25, 0, 0) }, { 0.76, V3(0, 0, 0) }, { 0.93, V3(0.2, 0, 0) }, { 1.2, V3(0, 0, 0) } },
		look = { { 0, ride.look }, { 0.18, V3(0.7, -0.2, 0) }, { 0.45, V3(0.9, -0.5, 0) }, { 0.75, V3(0.5, -0.2, 0) }, { 1.2, V3(0.75, 0.15, 0) } },
		rf = { { 0, ride.rf }, { 0.1, v(1.55, h - 0.8 * k, z + 0.3) }, { 0.19, v(0.9, h + 0.75, z + 0.7) }, { 0.29, v(-0.8, h + 0.65, z + 0.85) }, { 0.42, v(X * 0.85, c + 0.25, Z + 0.55) }, { 0.5, v(X - 0.1, c, Z + 0.45), hold = true }, { 1.2, v(X - 0.1, c, Z + 0.45), hold = true } },
		lf = { { 0, ride.lf }, { 0.2, v(2.1, h - 1.6 * k, z - 0.1) }, { 0.34, v(-X * 0.8, c + 0.2, z) }, { 0.46, v(-X + 0.1, c, Z - 0.45), hold = true }, { 1.2, v(-X + 0.1, c, Z - 0.45), hold = true } },
		lt = { { 0, ride.lt }, { 0.3, V3(1, 0.5, 0) }, { 0.5, V3(1.57, 0.2, 0) }, { 1.2, V3(1.57, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.2, V3(-0.5, 1, 0) }, { 0.36, V3(-1.3, 0.5, 0) }, { 0.5, V3(-1.57, 0.2, 0) }, { 1.2, V3(-1.57, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.3, V3(1, 0.1, -0.7) }, { 0.55, V3(1.35, -0.1, -0.3) }, { 0.8, V3(1.1, -0.5, -0.3) }, { 1.2, V3(0.35, -1.5, -0.1) } },
		rh = { { 0, ride.rh }, { 0.3, V3(1, 0.1, -0.7) }, { 0.55, V3(1.35, 0, -0.3) }, { 0.8, V3(1.1, -0.5, -0.3) }, { 1.2, V3(0.35, -1.5, -0.1) } },
	}
	local s = Stance.play(S :: any, t, ride)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.6, 0.7, 0.1), w = 1 - ease((t - 0.1) / 0.16) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.6, 0.7, 0.1), w = 1 - ease((t - 0.02) / 0.14) }
	local face = one.at * CF(-X * one.side, 0, Z)
	cloud(one, tools, "lift", face * CF(0, c, 0), 1.5 * pop(t, 0.14, 0.92), true)
	if t > 0.86 and not one.hits.melt then
		one.hits.melt = true
		Fx.burst(face, 8, MIST)
	end
	return s, o
end

-- По небу. Копыто, вставшее выше снега, оставляет под собой облако. Так зверь сбегает по зову и так уходит.
local trail: { [Kit.Body]: { { at: Vector3, born: number, key: string } } } = setmetatable({}, { __mode = "k" }) :: any
function Beast.footfall(b: Kit.Body, _: string, at: Vector3, _: number, tools: any)
	local list = trail[b]
	if list and (b.own.sky or 0) > 1.3 then
		b.own.trod = ((b.own.trod or 0) + 1) % 8
		table.insert(list, 1, { at = at, born = b.t, key = "sky" .. b.own.trod })
		list[9] = nil
		Fx.burst(CF(at), 2, SPARK)
		tools.hear(at, "step", 1.3, 0.4)
	else
		Fx.burst(CF(at), 1, MIST)
	end
end
local function steps(one: any, tools: any, over: boolean?)
	local b = one.body
	local list = trail[b]
	if not list or over then
		trail[b] = nil
		tools.bare(one)
		return
	end
	for _, q in list do
		cloud(one, tools, q.key, CF(q.at), 1.2 * b.s * pop(b.t, q.born - 0.05, q.born + 0.7))
	end
end
local SKY, FAR = 5.5, 26 -- откуда сбегает, studs
function Beast.enter(one: any, floor: CFrame)
	if one.hits.dig then
		one.gap = 1.8
		one.start = floor * Beast.berth(one) * CF(0, SKY, FAR)
	end
end
function Beast.arrive(one: any, base: CFrame, _: number, tools: any): (CFrame, string?, number)
	one.body.own.glance = 0.5 * one.side
	if not one.hits.dig then
		return base, nil, 0.16
	end
	local u = clamp(one.t / one.gap, 0, 1)
	local b = one.body
	local sky = SKY * (1 - ease(u / 0.66))
	b.own.sky = sky
	if sky > 0.05 then -- ступает по облакам, а не тянется к снегу
		b.ground = nil
	end
	base = one.goal * CF(0, sky, FAR * (1 - u) ^ 2)
	if not trail[b] and u < 0.9 then
		trail[b] = {}
		Fx.burst(base * CF(0, 7, 0), 24, PUFFS)
		Fx.burst(base * CF(0, 7, 0), 14, SPARK)
		tools.hear(base.Position, "snow_out", 1.2, 0.7)
		Sound.voice(b.rig.id, "call", base.Position, 0.8)
	end
	steps(one, tools, u >= 1)
	return base, nil, 0.16
end
-- Уходит по облакам вверх и скрывается в большом облаке.
local STAY, CLIMB = 0.75, 2
local HIDE = { V3(0, 6.5, -6.5), V3(0, 5, 0), V3(0, 7.5, 7), V3(0, 13.5, -7), V3(0, 12.5, 1), V3(0, 18, -4), V3(0, 18, 4), V3(0, 9, 12), V3(0, 15, 11) }
function Beast.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = q.body
	q.props = q.props or {}
	local go = q.t - STAY
	b.own.shy = (b.own.near or -1) * (1 - ease((go - 0.9) / 0.4))
	if go > 0 then
		trail[b] = trail[b] or {}
		q.v = min(30, q.v + 30 * dt)
		local curve = clamp(q.turn * 6, -3.5, 3.5) * ease((go - 0.35) / 0.35) * dt
		q.turn -= curve
		q.at = q.at * A(0, curve, 0) * CF(0, 0, -q.v * dt)
	end
	local sky = 13 * ease((go - 0.3) / (CLIMB - 0.1))
	b.own.sky, b.ground = if q.hid then 0 else sky, nil
	local base = q.at * CF(0, sky, 0)
	steps(q, tools)
	local hide, melt = ease((go - CLIMB + 0.26) / 0.24), clamp((go - CLIMB) / 0.45, 0, 1)
	if hide > 0 then -- облако растёт вокруг него, закрывает целиком и тает уже пустым
		for n, at in HIDE do
			cloud(q, tools, "hide" .. n, base * CF(at * b.s * (1 + 0.45 * melt)) * A(0, n * 1.3, 0), 5.2 * b.s * hide * (1 - ease(melt)), true)
		end
	end
	if melt > 0 and not q.hid then
		q.hid = true
		b.rig.model.Parent = nil
		for _, at in HIDE do
			Fx.burst(base * CF(at * b.s), 6, PUFFS)
		end
		Fx.burst(base * CF(0, 9, 0), 16, SPARK)
		tools.hear(base.Position, "snow_out", 1.1, 0.6)
	end
	local gone = melt >= 1
	if gone then
		steps(q, tools, true)
	end
	return base, nil, 0.3, gone
end

return Beast :: Kit.Look
