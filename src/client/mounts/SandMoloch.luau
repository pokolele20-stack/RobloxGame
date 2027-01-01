--!strict
-- Песчаная ящерица, молох. Характер: заводной чертёнок пустыни: прежде чем ступить, качается взад-вперёд, замирает и снова качается; на загривке у него вторая, ложная голова, и она живёт сама по себе. Седок сидит на шее между двумя головами: рога впереди вместо руля, ложная голова за спиной вместо спинки. Главный миг: зарылся в снег, как в песок, по самые шипы, проплыл под седоком островком и вылетел свечой.
-- Как ходит молох (Clemente 2004, Pianka 1998): лапы расставлены, колени выше бёдер, медленный шаг с качанием корпуса взад-вперёд; хвост крючком вверх. Быстро: рысь по диагоналям, хребет ходит змейкой и выносит вперёд плечо и бедро той стороны, чья лапа встаёт.
-- Фазы ноги: стопа встаёт впереди бедра и уходит назад, на толчке нога распрямляется, последними отрываются когти; на выносе лапа складывается и проходит сбоку под локтем.
-- Посадка: лёг брюхом в снег; игрок берётся за рог, встаёт на локоть как на ступень, переносит ногу через ложную голову; зверь отжимается вместе с ним. Сход: нога назад через ложную голову, толчок от локтя.
-- Числа в мерках и радианах модели (assets/models/sand_moloch.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, max, min, abs, clamp = math.sin, math.pi, math.max, math.min, math.abs, math.clamp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local Beast: any = {
	firm = true, near = 0.9, toe = 0.2, peel = 0.1, settle = 0.16, height = 5.9, loft = 0.2, run = 30, nose = 4.4, zoom = 21, bounce = 13, start = 0.3, wide = 2.6, turn = 1, print = 0.5, track = "claw", room = 9, spring = 1, soak = 0.45, touch = 0.05, close = 0.85, bye = true, fidget = true, bow = 0.5, off = 9,
	hinge = V3(0, 2.1, 0.5), on = "Neck", seat = V3(0, 3.56, -1.78), hang = V3(2.2, -0.6, 1.1), grip = { V3(1.1, 4.2, -2.72) },
	pad = { { 0, 3.5, -1.6, 0 }, { -0.4, 3.42, -1.6, 0 }, { 0.4, 3.42, -1.6, 0 }, { 0, 3.52, -1.8, 0 }, { -0.4, 3.46, -1.8, 0 }, { 0.4, 3.46, -1.8, 0 }, { 0, 3.56, -2, 0 }, { -0.4, 3.52, -2, 0 }, { 0.4, 3.52, -2, 0 }, { 0, 3.6, -2.2, 0 } },
	lay = { { "Tail2", "Tail3", 0.4 }, { "Tail3" } },
	legs = { LegFL = { tip = 1.06, heel = 0.2 }, LegFR = { tip = 1.06, heel = 0.2 }, LegBL = { tip = 1.39, heel = 0.2 }, LegBR = { tip = 1.39, heel = 0.2 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.6 + 0.16 * v end, duty = 0.66, high = { F = 0.45, B = 0.45 }, curl = { F = 0.5, B = 0.3 }, off = { LegBL = 0, LegFL = 0.4, LegBR = 0.5, LegFR = 0.9 }, hit = 0.2 } },
		{ name = "trot", gait = { from = 7, rate = function(v) return 1.25 + 0.1 * v end, duty = 0.5, high = { F = 0.65, B = 0.6 }, curl = { F = 0.7, B = 0.4 }, off = { LegBL = 0, LegFR = 0.02, LegBR = 0.5, LegFL = 0.52 }, hit = 0.3 } },
		{ name = "dash", gait = { from = 17, rate = function(v) return 0.117 * v end, duty = 0.43, high = { F = 0.8, B = 0.75 }, curl = { F = 0.8, B = 0.8 }, off = { LegBL = 0, LegFR = 0.03, LegBR = 0.5, LegFL = 0.53 }, hit = 0.4 } },
	},
	stride = {
		walk = { B = { roll0 = 0.02, flat = 0.406, from = 0.151, sl = 0.205, ext = 0.926, swing = { { -0.1, V3(-0.435, -1.41, 1.37) }, { 0, V3(0.644, -0.927, 1.75) }, { 0.255, V3(0.0264, -1.18, 1.44) }, { 0.576, V3(-0.0659, -1.33, 0.915) }, { 0.727, V3(-0.137, -1.3, 0.699) }, { 0.91, V3(-0.188, -1.17, 0.702) }, { 1, V3(0.02, -1.38, 1.9e-05) }, { 1.1, V3(-0.188, -1.11, 0.873) } } }, F = { roll0 = 0.05, flat = 0.326, from = 0.156, sl = 0.274, ext = 0.931, swing = { { -0.1, V3(1.14, -1.25, 1.71) }, { 0, V3(0.618, -1.48, 1.54) }, { 0.419, V3(1.63, -1.03, 1.86) }, { 0.714, V3(0.238, -1.34, 1.33) }, { 0.817, V3(-0.046, -1.46, 1.08) }, { 0.91, V3(-0.409, -1.47, 0.656) }, { 1, V3(0.05, -1.48, 0.000246) }, { 1.1, V3(-0.41, -1.43, 0.799) } } } },
		trot = { B = { roll0 = 0.02, flat = 0.599, from = 0.15, sl = 0.372, ext = 0.921, swing = { { -0.1, V3(-0.194, -1.03, 1.54) }, { 0, V3(0.732, -0.732, 1.77) }, { 0.223, V3(0.341, -0.785, 1.59) }, { 0.424, V3(0.249, -0.913, 1.31) }, { 0.774, V3(-0.288, -1.32, 0.546) }, { 0.91, V3(-0.798, -1.38, 0.31) }, { 1, V3(0.02, -1.33, 0.148) }, { 1.1, V3(-0.798, -1.36, 0.814) } } }, F = { roll0 = 0.0498, flat = 0.6, from = 0.15, sl = 0.198, ext = 0.938, swing = { { -0.1, V3(0.567, -1.09, 1.77) }, { 0, V3(0.842, -1.43, 1.56) }, { 0.411, V3(1.57, -0.956, 1.87) }, { 0.615, V3(0.615, -1.26, 1.51) }, { 0.816, V3(-0.258, -1.55, 0.813) }, { 0.91, V3(-0.881, -1.26, -0.405) }, { 1, V3(0.0498, -1.55, -0.000159) }, { 1.1, V3(-0.882, -1.35, 0.0893) } } } },
		dash = { B = { roll0 = 0.02, flat = 0.6, from = 0.15, sl = 0.126, ext = 0.922, swing = { { -0.1, V3(0.388, -0.642, 1.79) }, { 0, V3(0.992, -0.582, 1.82) }, { 0.09, V3(0.811, -0.569, 1.85) }, { 0.401, V3(-0.0964, -1.1, 1.42) }, { 0.82, V3(-0.274, -1.48, 0.593) }, { 0.91, V3(-1.25, -1.54, 0.641) }, { 1, V3(0.02, -1.28, 0.244) }, { 1.1, V3(-1.25, -1.57, 1.4) } } }, F = { roll0 = 0.02, flat = 0.6, from = 0.15, sl = 0.22, ext = 0.947, swing = { { -0.1, V3(-0.0334, -0.807, 1.77) }, { 0, V3(1.01, -1.26, 1.66) }, { 0.435, V3(1.47, -0.849, 1.89) }, { 0.65, V3(0.445, -1.15, 1.59) }, { 0.805, V3(-0.272, -1.58, 1.15) }, { 0.91, V3(-1.16, -1.55, 0.00983) }, { 1, V3(0.02, -1.53, -0.00347) }, { 1.1, V3(-1.16, -1.68, 0.755) } } } },
	},
	soft = { Tail = { 3.6, 0.5, 0.12 }, Tail2 = { 3, 0.42, 0.22 }, Tail3 = { 2.8, 0.4, 0.3 }, Hump = { 4.5, 0.4, 0.1 }, Jaw = { 4, 0.6, 0.08 } },
	poses = {},
}
local P = Beast.poses
local function grow(one: any): number -- числа в studs сняты при росте 5,9, рост зависит от уровня питомца
	return one.look.height / 5.9
end
local KICK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.5, life = 0.5, speed = 12, spread = 32, gravity = 58 }
local SPRAY: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.7, life = 0.6, speed = 16, spread = 26, gravity = 50 }

function Beast.rest(b: Kit.Body, side: number): Vector3 -- рога: держится у основания, как за руль
	local g = b.look.grip[1]
	return Kit.bone(b, "Head") * (V3(g.X * side, g.Y, g.Z) * b.s - b.homes.Head)
end
local function high(one: any): number -- таз над чешуёй: под ним лежат бёдра
	return if one.doll.d.knees then 0.6 + 0.25 * max(0, one.doll.k - 1) else 0.5
end
function Beast.sit(one: any): Stance.Spec
	local s = Saddle.sit(one)
	s.hip += V3(0, high(one) / one.doll.k, 0)
	s.lt, s.rt = V3(1, s.lt.Y, -0.8), V3(1, s.rt.Y, -0.8) -- колени в стороны над шипами шеи, стопы назад на лопатки, как у жокея
	return s
end

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
-- curl: 1 крючком вверх, как в покое у живого, 0 вытянут; side вправо.
local function tail(o: Kit.Pose, curl: number, side: number)
	o.Tail = V3(0.16 - 0.1 * curl, 0.35 * side, 0)
	o.Tail2, o.Tail3 = V3(0.8 - 0.75 * curl, 0.45 * side, 0), V3(0.6 - 0.55 * curl, 0.5 * side, 0)
end
local function breathe(o: Kit.Pose, t: number)
	local air = sin(t * 2.1)
	o.y, o.swell, o.pitch = 0.05 + 0.02 * air, 0.05 * air, 0.02
	o.x, o.roll = 0.05 * sin(t * 0.7), -0.015 * sin(t * 0.7)
	o.look, o.tilt = 0.16 * sin(t * 0.5) + 0.06 * sin(t * 1.3), 0.05 * sin(t * 0.7 - 0.6)
	o.nose, o.jaw = 0.03 * sin(t * 2.1 - 0.7), 0.04 + 0.03 * air
	o.Hump = V3(0.05 * sin(t * 2.1 - 1), 0.12 * sin(t * 0.6 + 1), 0.05 * sin(t * 0.9))
	tail(o, 0.62 + 0.05 * sin(t * 0.9), 0.35 * sin(t * 0.8))
end
-- Круг 15 с: завёлся и качается, как лист; слизывает муравьёв; отжимается; ложная голова оглядывается на седока и толкает его в спину; потянулся.
local CYCLE = 15
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
	local t = (i.t + 14) % CYCLE
	local rock, lick = hill(t, 0.4, 0.8, 2.2, 2.7), hill(t, 3.6, 4, 5.5, 5.9)
	local push, nudge, stretch = hill(t, 6.6, 6.8, 8.1, 8.4), hill(t, 9.2, 9.5, 11, 11.4), hill(t, 12.4, 12.9, 13.7, 14.2)
	local calm = 1 - max(rock, lick, push, stretch)
	o.look *= calm
	local r = sin((t - 0.4) * 9.5)
	o.z = 0.17 * rock * r
	o.pitch += -0.025 * rock * r
	o.nose -= 0.05 * rock * r
	o.Hump += V3(0.1 * rock * r, 0, 0)
	-- Нос к снегу, язык щёлкает: лизнул, голову приподнял, снова.
	local flick = max(0, sin(t * 14)) ^ 3
	o.neck = -0.16 * lick
	o.nose -= 0.3 * lick - 0.1 * lick * flick
	o.jaw += 0.3 * lick * flick
	o.look += 0.18 * lick * sin((t - 3.6) * 2.6)
	o.y += 0.26 * push * (0.5 - 0.5 * math.cos((t - 6.6) * 8.4)) - 0.1 * stretch
	o.nose += 0.1 * push + 0.12 * stretch
	-- Ложная голова: повернулась, пригляделась, боднула седока.
	local poke = hill(t, 10.1, 10.2, 10.24, 10.45) + hill(t, 10.5, 10.6, 10.64, 10.85)
	o.Hump += V3(0.12 * nudge - 0.3 * poke, 0.55 * nudge * (1 - poke) * (if t < 9.9 then 1 else 0.6), 0.16 * nudge)
	o.z += 0.14 * stretch
	o.pitch += 0.04 * stretch
	o.jaw += 0.5 * stretch
	tail(o, 0.62 + 0.3 * rock - 0.35 * stretch, 0.35 * sin(t * 0.8) * calm + 0.25 * lick * sin(t * 5))
end
-- Хребет змейкой: плечи и таз поворачиваются навстречу, голова держит дорогу, хвост продолжает волну с опозданием.
local function snake(o: Kit.Pose, p: number, bend: number, swing: number, curl: number)
	o.bend, o.yaw = bend * wave(p, 0.02), 0
	o.look = -0.75 * bend * wave(p, 0.04)
	tail(o, curl, 0)
	o.Tail += V3(0, swing * wave(p, 0.42), 0)
	o.Tail2 += V3(0.05 * wave(p, 0.5, 2), 1.2 * swing * wave(p, 0.3), 0)
	o.Tail3 += V3(0.08 * wave(p, 0.6, 2), 1.1 * swing * wave(p, 0.16), 0)
end
-- Шаг молоха: на каждую пару лап подаётся вперёд, сдаёт назад и только потом ступает.
function P.walk(o: Kit.Pose, p: number)
	o.y = 0.2 + 0.05 * wave(p, 0.3, 2)
	o.z = 0.16 * wave(p, 0.05, 2)
	o.x, o.roll = -0.1 * wave(p, 0.28), 0.04 * wave(p, 0.28)
	o.pitch = -0.02 + 0.025 * wave(p, 0.18, 2)
	snake(o, p, 0.16, 0.2, 0.7)
	o.neck, o.nose, o.jaw = 0.02, -0.03 + 0.06 * wave(p, 0.12, 2), 0.05
	o.Hump = V3(0.09 * wave(p, 0.22, 2), 0.1 * wave(p, 0.2), 0)
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 0.755), V3(0, 0, 0.755), V3(0, 0, 1.51), V3(0, 0, 1.51)
end
function P.trot(o: Kit.Pose, p: number)
	o.y = 0.1 + 0.07 * wave(p, 0.24, 2)
	o.x, o.roll = -0.06 * wave(p, 0.22), 0.045 * wave(p, 0.22)
	o.pitch = 0.02 * wave(p, 0.08, 2)
	snake(o, p, 0.2, 0.24, 0.3)
	o.neck, o.nose, o.jaw = 0.04 + 0.03 * wave(p, 0.34, 2), 0.03, 0.1
	o.Hump = V3(0.1 * wave(p, 0.4, 2), 0.12 * wave(p, 0.2), 0)
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 0.838), V3(0, 0, 0.838), V3(0, 0, 1.59), V3(0, 0, 1.59)
end
function P.dash(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = 0.27 + 0.075 * wave(p, 0.2, 2)
	o.x, o.roll = -0.04 * wave(p, 0.2), 0.05 * wave(p, 0.2)
	o.pitch = -0.02 + 0.02 * wave(p, 0.06, 2)
	snake(o, p, 0.24, 0.3, 0.05)
	o.neck, o.nose, o.jaw = 0.02 + 0.03 * wave(p, 0.32, 2), 0.06, 0.22 + 0.06 * wave(p, 0.3, 2)
	o.Hump = V3(0.14 + 0.1 * wave(p, 0.38, 2), 0.12 * wave(p, 0.2), 0)
	local on = min(1, abs(i.turn) / 1.5) -- на повороте ставит задние под себя, а внешняя толкает короче
	o.BL, o.BR, o.FL, o.FR = V3(-0.3 * on, 0, 1.2 - 0.35 * on), V3(-0.3 * on, 0, 1.2 - 0.35 * on), V3(0, 0, 1.73), V3(0, 0, 1.73)
end
local function legs(o: Kit.Pose, front: Vector3, back: Vector3, c: number, d: number)
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	o.FL, o.FR, o.BL, o.BR = front, front, back, back
	o.cFL, o.cFR, o.cBL, o.cBR = c, c, d, d
end
-- Прыжок: толкнулся задними до прямой ноги, в полёте распластался, как белка-летяга; к земле собрал лапы под себя.
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	o.dug = if i.own.dug then 1 else nil
	local up = hill(u, 0.05, 0.4, 0.58, 0.92)
	legs(o, V3(0.05, 0.1, -0.1):Lerp(V3(0.45, 1, -0.35), up) + V3(0, -0.15, -0.2 * ease((u - 0.6) / 0.35)), V3(0.05, 0, 0.6):Lerp(V3(0.45, 0.95, 0.75), up) + V3(0, 0.05, -0.7) * ease((u - 0.55) / 0.4), 0.55 * up, 0.8 * ease(u / 0.25) * (1 - ease((u - 0.6) / 0.35)))
	o.y = 0
	o.pitch = keys({ { 0, 0.03 }, { 0.25, 0.16 }, { 0.65, 0.02 }, { 1, -0.08 } }, u)
	o.neck, o.nose, o.jaw = 0, 0.06, 0.35 * up
	o.Hump = V3(0.2 * up, 0, 0)
	tail(o, 0.1 + 0.5 * ease((u - 0.5) / 0.4), 0)
	o.Tail -= V3(0.25 * up, 0, 0)
end
function P.land(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
	o.y, o.pitch = -0.5, -0.02
	o.neck, o.nose, o.jaw = -0.05, 0, 0.25
	o.Hump = V3(-0.25, 0, 0)
	tail(o, 0.9, 0)
end

---------------------------------------------------------------------------
-- Трюк «островок»: завёлся, закачался, виляя зарылся в снег по шипы, проплыл под седоком, затаился и вылетел свечой.
---------------------------------------------------------------------------
local LONG = 4.95
local DIGIN, UNDER, HUSH, OUT, DOWN = 0.75, 1.55, 2.62, 3.13, 3.98 -- начал зарываться, весь под снегом, затих, вылетел, встал
local DEEP, SPEED = -2.35, 13.5 -- глубина и с какой скоростью выходит из снега, мерки в секунду
local RISE = OUT - 2 * 2.8 / SPEED -- пошёл вверх
local function depth(t: number): number -- где тело относительно снега, в мерках модели
	if t > DOWN then -- принял на лапы и отпружинил
		return -SPEED / 22 * sin(22 * (t - DOWN)) * math.exp(-10 * (t - DOWN))
	elseif t > OUT then -- летит
		return SPEED * (t - OUT) * (1 - (t - OUT) / (DOWN - OUT))
	elseif t > RISE then -- разгоняется под снегом
		return -2.8 + 2.8 * ((t - RISE) / (OUT - RISE)) ^ 2
	end
	return DEEP * ease((t - DIGIN) / (UNDER - DIGIN)) + 0.22 * hill(t, UNDER - 0.1, UNDER + 0.2, HUSH - 0.3, HUSH) * sin((t - UNDER) * 5.2) - 0.45 * ease((t - HUSH + 0.05) / 0.19)
end
local function buried(t: number): number
	return hill(t, DIGIN, UNDER - 0.2, OUT - 0.02, OUT + 0.1)
end
function P.trick(o: Kit.Pose, _: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	local way = -(i.own.view or 1)
	breathe(o, i.t)
	local calm = 1 - hill(t, 0, 0.12, LONG - 0.35, LONG)
	o.look, o.tilt, o.roll, o.x = o.look * calm, o.tilt * calm, o.roll * calm, o.x * calm
	local rock = hill(t, 0.02, 0.25, 0.55, 0.8)
	local r = sin(t * 15)
	local dig, under = hill(t, DIGIN - 0.1, DIGIN + 0.1, UNDER - 0.15, UNDER + 0.1), buried(t)
	local wag = sin((t - DIGIN) * 25)
	local swim = hill(t, UNDER - 0.1, UNDER + 0.2, HUSH - 0.25, HUSH)
	local fly = hill(t, OUT, OUT + 0.12, DOWN - 0.25, DOWN)
	local u = clamp((t - OUT) / (DOWN - OUT), 0, 1)
	local flop = hill(t, DOWN - 0.05, DOWN + 0.07, DOWN + 0.12, DOWN + 0.45)
	local shake = hill(t, DOWN + 0.3, DOWN + 0.42, LONG - 0.35, LONG - 0.1)
	o.y += depth(t) + 0.12 * hill(t, DOWN - 0.01, DOWN, LONG - 0.3, LONG)
	-- Плывёт дугой: вперёд с заносом вбок и обратно к месту.
	o.z = 0.2 * rock * r + keys({ { UNDER - 0.2, 0 }, { 2, -1.5 }, { 2.5, -0.9 }, { HUSH + 0.1, 0 } }, t)
	o.x += way * keys({ { UNDER - 0.2, 0 }, { 1.85, 0.5 }, { 2.3, -0.5 }, { HUSH, 0 } }, t)
	o.yaw = way * keys({ { UNDER - 0.3, 0 }, { 1.7, -0.3 }, { 2.15, 0.34 }, { HUSH, 0 } }, t) + 0.16 * dig * wag
	o.bend = 0.3 * dig * wag + way * 0.25 * swim * sin((t - UNDER) * 5.2)
	o.roll += 0.07 * dig * sin((t - DIGIN) * 25 - 0.9) + 0.09 * shake * sin(t * 30)
	o.twist = 0.07 * shake * sin(t * 30 - 0.8)
	o.pitch = -0.03 * rock * r - 0.06 * dig + 0.06 * swim * sin((t - UNDER) * 5.2 + 1.4) + (0.5 * hill(t, RISE, OUT + 0.14, OUT + 0.24, DOWN - 0.2) - 0.22 * hill(u, 0.55, 0.85, 0.92, 1)) - 0.03 * flop
	o.neck = -0.04 * rock * r + 0.1 * swim - 0.12 * hill(t, HUSH - 0.05, HUSH + 0.15, OUT - 0.05, OUT + 0.05) + 0.08 * fly
	o.nose += -0.06 * rock * r + 0.08 * swim + 0.1 * fly
	o.look += -0.5 * o.bend
	o.jaw += 0.2 * dig + 0.75 * hill(t, OUT, OUT + 0.1, DOWN - 0.1, DOWN + 0.3)
	-- Под снегом за дорогой следит ложная голова: крутится, как перископ.
	o.Hump = V3(0.12 * rock * r - 0.25 * flop, way * 0.75 * under * (1 - dig) * keys({ { UNDER, 0 }, { 1.85, 1 }, { 2.3, -1 }, { HUSH, 0.1 }, { OUT, 0 } }, t) + 0.25 * shake * sin(t * 30 - 1.4), 0.1 * dig * wag)
	tail(o, 0.62 + 0.3 * rock + 0.35 * under - 0.6 * fly + 0.3 * flop, 0.8 * dig * sin((t - DIGIN) * 25 - 1.4) + way * 0.7 * swim * sin((t - UNDER) * 5.2 - 1) + 0.6 * shake * sin(t * 30 - 1.8))
	if under > 0.01 or t > DIGIN and t < DOWN + 0.02 then
		-- Гребёт в стороны, в воздухе распластан, к снегу лапы под себя.
		o.dug = 1
		local stroke = sin((t - DIGIN) * 25)
		local hold = min(ease((t - DIGIN) / 0.15), 1 - ease((t - DOWN + 0.1) / 0.1))
		local paddle = sin((t - UNDER) * 10.4)
		for key, side in { FL = -1, FR = 1, BL = -1, BR = 1 } :: { [string]: number } do
			local front = string.sub(key, 1, 1) == "F"
			local turn = side * (if front then 1 else -1)
			local scoop = V3(0.35 + 0.12 * stroke * turn, 1, (if front then -0.25 else 0.35) + 0.5 * stroke * turn)
			local row = V3(0.45, 1.25 + 0.12 * paddle * turn, (if front then 0.1 else 0.3) + 0.45 * paddle * turn)
			local wide = if front then V3(0.5, 1, -0.5) else V3(0.5, 0.9, 0.9)
			local near = if front then V3(0.05, 0, -0.1) else V3(0.05, 0, 0)
			local at = scoop:Lerp(row, swim):Lerp(wide:Lerp(near, ease((u - 0.5) / 0.4)), fly)
			o["f" .. key], o[key] = hold, at
			o["c" .. key] = 0.5 * (1 - ease((u - 0.5) / 0.4))
		end
	end
end
Beast.trick = { long = LONG, sound = 0.16, event = "big" }
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local own, base: CFrame, o = b.own, one.at, b.o
	local way = -(own.view or 1)
	if u < 0.03 then
		own.lit = 0
	end
	local at = base * CF((o.x or 0) * b.s, 0.2, (o.z or 0) * b.s) * A(0, o.yaw or 0, 0)
	-- 1…8 зарывается, 9…18 плывёт, 19 затих, 20 вылетел, 21 встал, 22… отряхивается.
	local n = if t < DIGIN then 0 elseif t < UNDER then 1 + math.floor((t - DIGIN) / 0.1) elseif t < HUSH - 0.1 then 9 + math.floor((t - UNDER) / 0.12) elseif t < OUT - 0.02 then 19 elseif t < DOWN then 20 elseif t < DOWN + 0.34 then 21 else 22 + math.floor((t - DOWN - 0.34) / 0.09)
	if n > own.lit then
		own.lit = n
		if n <= 8 and n > 0 then
			for _, q in { -1, 1 } do
				Fx.burst(at * CF(q * 2.2 * b.s, 0, (n % 3 - 1) * 1.6) * A(0, 0, -q * 0.9), 5, SPRAY)
			end
			if n % 3 == 1 then
				tools.hear(base.Position, "snow_shake", 1.05 + 0.03 * n, 0.7)
				tools.puff(at.Position, 1.1)
			end
		elseif n >= 9 and n < 19 then -- борозда: снег расходится от шеи и от хвоста
			for _, q in { -1, 1 } do
				Fx.burst(at * CF(q * 1.3 * b.s, 0, -2.6 * b.s) * A(0.35, 0, -q * 0.8), 2, KICK)
			end
			if n % 4 == 1 then
				tools.hear(base.Position, "step", 0.8, 0.4)
			end
		elseif n == 20 then
			tools.blast(at.Position)
			for m = 0, 7 do
				Fx.burst(at * A(0, m * pi / 4, 0) * CF(0, 0, -1.8 * b.s) * A(-0.5, 0, 0), 4, SPRAY)
			end
			tools.hear(base.Position, "jump", 0.8, 0.8)
		elseif n == 21 then
			for m = 0, 5 do
				Fx.burst(at * A(0, m * pi / 3, 0) * CF(0, 0, -2 * b.s) * A(-0.9, 0, 0), 4, SPRAY)
			end
			tools.puff(at.Position, 1.6)
			tools.hear(base.Position, "land", 0.9, 0.9)
			Kit.hit(b, 2.2 * b.s)
		elseif n >= 22 and t < LONG - 0.3 then
			Fx.burst(at * CF(0, 2.6 * b.s, 0) * A(0, n * 1.3, 0) * A(-0.9, 0, 0), 3, KICK)
		end
	end
	-- Седок: качается против зверя; зверь уходит вниз, он поджимает ноги из снега и озирается; тишина, наклонился посмотреть, где он; вылетели, откинулся с рукой вверх; сел глубоко.
	local rock, under = hill(t, 0.02, 0.25, 0.55, 0.8), buried(t)
	local seek, fly = hill(t, HUSH - 0.25, HUSH, OUT - 0.08, OUT + 0.05), hill(t, OUT, OUT + 0.14, DOWN - 0.22, DOWN)
	local sag = hill(t, DOWN, DOWN + 0.09, DOWN + 0.13, DOWN + 0.45)
	local r = sin(t * 15 - 0.9)
	local k = one.doll.k
	s.back += V3(0.16 * rock * r + 0.28 * seek - 0.3 * fly + 0.3 * sag, 0.25 * way * seek, 0)
	s.lean += V3(0.12 * seek - 0.14 * fly, 0, 0)
	s.look += V3(way * (0.9 * hill(t, 1.5, 1.75, 1.95, 2.15) - 0.9 * hill(t, 2.05, 2.25, 2.4, 2.6) + 0.5 * seek), -0.1 * under - 0.3 * seek + 0.25 * fly - 0.15 * sag, 0)
	s.hip += V3(0, 0.3 * hill(t, OUT + 0.3, OUT + 0.5, DOWN - 0.15, DOWN + 0.02) / k, 0)
	local tuck = V3(0.15, 1.15, -0.35) * (under * (1 - 0.3 * seek)) / k
	s.lf += tuck
	s.rf += tuck
	s.lt += V3(0, 0.5 * under, 0)
	s.rt += V3(0, 0.5 * under, 0)
	local free = hill(t, OUT + 0.02, OUT + 0.2, DOWN - 0.25, DOWN - 0.02)
	local key = if way > 0 then "rh" else "lh"
	hands[key] = { free = free }
	;(s :: any)[key] = (s :: any)[key]:Lerp(V3(0.75, 1.5, 0.15 + 0.2 * sin(t * 13)), free)
end

---------------------------------------------------------------------------
-- Посадка: рог, локоть, через ложную голову; отжался
---------------------------------------------------------------------------
local X0, Z0 = 4.3, -2.2 -- где стоит игрок: у локтя, лицом к шее, studs
local STEP, SAT = 0.44, 1.02 -- на локте, сел
function Beast.berth(one: any): CFrame
	local side, g = one.side, grow(one)
	return (CF(side * X0 * g, 0, Z0 * g) * A(0, side * pi / 2, 0)):Inverse()
end
local function flat(o: Kit.Pose, down: number) -- лёг: лапы разъехались в стороны
	o.y -= 0.65 * down
	o.FL, o.FR, o.BL, o.BR = V3(0.25, 0, -0.1) * down, V3(0.25, 0, -0.1) * down, V3(0.25, 0, 0.1) * down, V3(0.25, 0, 0.1) * down
end
function P.board(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = i.own.board or 0, i.own.side or -1
	breathe(o, i.t)
	local down = ease(t / 0.28) * (1 - ease((t - SAT - 0.06) / 0.2))
	local sag = hill(t, STEP - 0.03, STEP + 0.07, STEP + 0.1, STEP + 0.3) + 0.9 * hill(t, SAT - 0.03, SAT + 0.06, SAT + 0.08, SAT + 0.2)
	local push = hill(t, SAT + 0.1, SAT + 0.26, SAT + 0.28, SAT + 0.42) + 0.8 * hill(t, SAT + 0.42, SAT + 0.55, SAT + 0.57, SAT + 0.74) -- отжался два раза
	flat(o, down)
	o.y += 0.28 * push - 0.1 * sag
	o.roll = -side * 0.05 * down
	o.look = side * keys({ { -0.35, 0 }, { -0.05, -0.22 }, { 0.45, -0.22 }, { 0.9, 0 } }, t) -- рог подан к руке
	o.tilt = -side * 0.1 * down
	o.nose = 0.06 * down + 0.1 * push
	o.jaw += 0.12 * sag
	o.Hump = V3(0.35 * hill(t, STEP, STEP + 0.16, 0.86, SAT) - 0.2 * sag, side * 0.3 * hill(t, -0.1, 0.1, 0.3, 0.5), 0) -- пригнулась, пока над ней проносят ногу
	tail(o, 0.62 + 0.3 * push, 0.3 * side * down)
end
Beast.board = { view = 1.3, long = 1.72, root = 0.4, free = 1.3, sat = SAT, weight = 2, pose = function(one: any, t: number): (string?, number)
	one.body.own.board, one.body.own.side = t, one.side
	return if t < 1.66 then "board" else nil, if t < 1.66 then 0.34 else 0.25
end }
local DIG = 0.4
function Beast.arrive(one: any, base: CFrame, dt: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local left = one.gap - t
	local want: string?, swift = nil, 0.18
	b.own.side = one.side
	local way = one.way
	if way and abs(way.turn) > 2.6 then
		way.turn = if abs(way.turn) > 3.6 then way.turn - TAU * (if way.turn > 0 then 1 else -1) else way.turn -- доворачивает короткой стороной и начинает сразу
		way.out, way.late = 0, 0
	end
	if not one.hits.dig then -- и не крутится на месте: не быстрее 3,8 рад/с
		local _, yaw = base:ToEulerAnglesYXZ()
		local off = (yaw - (one.face or yaw) + pi) % TAU - pi
		one.face = (one.face or yaw) + clamp(off, -3.8 * dt, 3.8 * dt)
		base = CF(base.Position) * A(0, one.face, 0)
	else
		local p = one.start.Position
		local w = if t < DIG then ease(t / DIG) else 1 - ease((t - DIG) / 0.3)
		tools.mound(one, p, w, if t < DIG then w * sin(t * 46) else 0, 1)
		if t > DIG and not one.hits.out then
			one.hits.out = true
			tools.blast(p)
		end
		local j = (t - DIG) / 0.5
		if j < 1 then
			b.own.leap = clamp(0.1 + 0.9 * j, 0, 1)
			base *= CF(0, -8 * grow(one) * (1 - ease((j + 0.08) / 0.42)) + 1.8 * max(0, sin(pi * clamp((j - 0.1) / 0.9, 0, 1))), 0)
			want, swift = "air", 0.05
			b.own.dug = j < 0.45
		elseif not one.hits.down then
			one.hits.down = true
			Kit.hit(b, 3 * b.s)
			tools.puff(base.Position, 1.2)
			tools.hear(base.Position, "land", 1, 0.8)
		end
	end
	if left < 0.16 and want == nil then
		b.own.board = -left
		want, swift = "board", 0.26
	end
	return base, want, swift
end
function Beast.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s, how = Saddle.call(one, t, left + 0.35, at)
	how.reach = 0
	return s, how
end
local function spot(one: any, bone: string, p: Vector3): Vector3 -- точка зверя там, где она сейчас, как для левой стороны
	local b = one.body
	local r = Kit.bone(b, bone) * (V3(-one.side * p.X, p.Y, p.Z) * b.s - b.homes[bone])
	return V3(-one.side * r.X, r.Y, r.Z)
end
local function elbow(one: any): Vector3 -- ступень; зверь переступит, пока на него лезут, и она уходит плавно
	local p, hits = spot(one, if one.side < 0 then "LegFL1" else "LegFR1", V3(-1.75, 2.72, -0.78)), one.hits
	hits.elbow = if hits.elbow then hits.elbow:Lerp(p, 0.2) else p
	return hits.elbow
end
function Beast.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, g = one.body, one.doll.k, grow(one)
	local ride = Beast.sit(one)
	if one.side > 0 then
		ride = Stance.flip(ride)
	end
	local function v(p: Vector3): Vector3
		return p / k
	end
	local function l(p: Vector3): Vector3
		return V3(-p.X, p.Y, p.Z) / k
	end
	local yaw = -pi / 2
	local G = V3(-X0, 0, Z0) * g
	local stiff = not one.doll.d.knees
	local dip = if stiff then 0.12 else 0.45
	local on = elbow(one)
	local seat = ride.hip * k
	local top = spot(one, "Hump", V3(-0.3, 4.5, -0.4)).Y -- над ложной головой проносит ногу
	local over = V3(seat.X - 0.5, max(seat.Y, on.Y - 0.5 * k) + 0.75, seat.Z + 0.35)
	local S: any = {
		hip = { { 0, v(G) }, { 0.12, v(G + V3(0, -dip * k, 0)) }, { 0.28, v(G:Lerp(on, 0.5) + V3(0, 0.95, 0)) }, { STEP, v(on + V3(-0.25, -0.3 * k, -0.1)) }, { 0.6, v(on + V3(0.1, 0, -0.1)) }, { 0.8, v(over) }, { SAT, ride.hip } },
		lean = { { 0, V3(0, yaw, 0) }, { 0.12, V3(0.3, yaw, 0) }, { STEP, V3(0.3, yaw + 0.1, 0) }, { 0.62, V3(0.25, yaw * 0.7, -0.1) }, { 0.82, V3(0.12, yaw * 0.2, -0.15) }, { SAT, ride.lean } },
		back = { { 0, Vector3.zero }, { 0.12, V3(0.3, 0, 0) }, { STEP, V3(0.25, 0, 0) }, { 0.82, V3(0.15, 0.1, 0.1) }, { SAT, ride.back } },
		look = { { 0, V3(yaw, 0, 0) }, { STEP, V3(yaw + 0.3, -0.2, 0) }, { 0.8, V3(-0.2, 0, 0) }, { SAT, ride.look } },
		lf = { { 0, l(G + V3(0.02, 0, -0.45)) }, { 0.13, l(G + V3(0.02, 0, -0.45)) }, { 0.28, l(G:Lerp(on, 0.55) + V3(-0.1, 1.5, -0.1)) }, { STEP, l(on) }, { 0.78, l(on) }, { 0.92, l(on:Lerp(V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k, 0.55) + V3(-0.35, 0.15, -0.1)) }, { SAT, ride.lf } },
		rf = { { 0, v(G + V3(-0.02, 0, 0.45)) }, { 0.2, v(G + V3(-0.02, 0, 0.45)) }, { 0.36, v(G:Lerp(on, 0.4) + V3(-0.4, 1.1, 0.8)) }, { 0.54, v(V3(-1.9 * g, max(on.Y, top) - 0.2, 0.9)) }, { 0.7, v(V3(-0.1, top + 0.7, seat.Z + 2)) }, { 0.86, v(V3(1.9, max(seat.Y + 1.2, top - 0.1), seat.Z + 1)) }, { SAT, ride.rf } },
		lt = { { 0, V3(yaw + 0.1, 0, 0) }, { STEP, V3(yaw + 0.3, 0.1, 0) }, { 0.8, V3(0.2, 0.1, 0) }, { SAT, ride.lt } },
		rt = { { 0, V3(0.1 - yaw, 0, 0) }, { STEP, V3(0.1 - yaw, 0.4, 0) }, { 0.7, V3(0.6, 0.5, 0) }, { SAT, ride.rt } },
		lh = { { 0, V3(0.3, -1.6, 0) }, { 0.12, V3(0.4, -0.9, -0.6) }, { 0.3, V3(0.5, 0.2, -1.2) }, { SAT, ride.lh } },
		rh = { { 0, V3(0.3, -1.6, 0) }, { 0.12, V3(0.5, -1.2, 0.5) }, { 0.3, V3(0.7, 0.3, -1) }, { STEP, V3(0.5, 0, -1.2) }, { 0.78, V3(0.9, 0.4, -0.7) }, { SAT, ride.rh } },
	}
	local s = if t < SAT then Stance.play(S, t, ride) else ride
	if t >= SAT - 0.02 and not stiff then
		local sag = hill(t, SAT - 0.02, SAT + 0.08, SAT + 0.1, SAT + 0.3)
		s.back += V3(0.25 * sag, 0, 0)
		s.look += V3(0, -0.12 * sag, 0)
	end
	for n, at in { STEP, SAT } do
		if t > at and not one.hits["s" .. n] then
			one.hits["s" .. n] = true
			Kit.hit(b, 1.3 * b.s)
			tools.hear(one.goal.Position, if n == 2 then "land" else "step", 1.25, 0.45)
		end
	end
	-- Левая берётся за ближний рог с земли, правая опирается о ложную голову, потом ложится на дальний.
	local o: any = { step = true }
	local near, far = Beast.rest(b, one.side), Beast.rest(b, -one.side)
	if one.side > 0 then
		near, far = V3(-near.X, near.Y, near.Z), V3(-far.X, far.Y, far.Z)
	end
	local lump = spot(one, "Hump", V3(-0.62, 4.3, -0.75))
	local to = ease((t - 0.74) / 0.2)
	o.lh = { at = near, n = V3(-0.3, 0.6, 0.5), w = ease((t - 0.24) / 0.14) }
	o.rh = { at = lump:Lerp(far, to) + V3(0, 0.5 * sin(pi * to), 0), n = V3(0.2, 0.9, 0.2), w = ease((t - 0.3) / 0.14) }
	return s, o
end

---------------------------------------------------------------------------
-- Сход
---------------------------------------------------------------------------
local QUICK = 1.28 / 1.13 -- запись на 1,28 с, управление отдаётся раньше 1,2
function P.ramp(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = (i.own.ramp or 0) * QUICK, i.own.side or -1
	breathe(o, i.t)
	local down = hill(t, 0, 0.3, 0.5, 0.85)
	local kick = hill(t, 0.44, 0.52, 0.55, 0.75) -- оттолкнулись от него
	flat(o, 0.75 * down)
	o.y -= 0.1 * kick
	o.roll = side * 0.1 * down - side * 0.06 * kick
	o.look = side * keys({ { 0, 0 }, { 0.3, -0.15 }, { 0.8, -0.5 }, { 1.28, -0.5 } }, t)
	o.Hump = V3(0.35 * hill(t, 0.02, 0.16, 0.3, 0.45), side * -0.5 * ease((t - 0.5) / 0.4), 0)
	o.jaw += 0.15 * kick
	tail(o, 0.62, 0.4 * side * down)
end
Beast.leave = { long = 1.13, off = 0.4, feet = 0.74, pose = function(one: any, t: number): (string?, number)
	one.body.own.ramp, one.body.own.side = t, one.side
	return "ramp", 0.2
end }
local AWAY, ASIDE = 5.6, -2.2
function Beast.spot(one: any): CFrame
	return CF(one.side * min(AWAY * max(0.85, grow(one)), (one.free or 99) - 1), 0, ASIDE * grow(one)) * A(0, one.side * 1.3, 0)
end
function Beast.slide(one: any, t: number): (Stance.Spec, any)
	t *= QUICK
	local b, k, g = one.body, one.doll.k, grow(one)
	local ride = Beast.sit(one)
	if one.side > 0 then
		ride = Stance.flip(ride)
	end
	local function v(p: Vector3): Vector3
		return p / k
	end
	local function l(p: Vector3): Vector3
		return V3(-p.X, p.Y, p.Z) / k
	end
	local yaw = -1.3 -- лицом к зверю
	local X, Z = -min(AWAY * max(0.85, g), (one.free or 99) - 1), ASIDE * g
	local f = A(0, yaw, 0)
	local r0, l0 = V3(X, 0, Z) + f * V3(0.45, 0, 0), V3(X, 0, Z) + f * V3(-0.45, 0, 0)
	local on = elbow(one)
	local seat = ride.hip * k
	local top = spot(one, "Hump", V3(-0.3, 4.5, -0.4)).Y
	local S: any = {
		hip = { { 0, ride.hip }, { 0.12, v(seat + V3(-0.15, 0.4, 0)) }, { 0.3, v(V3(on.X + 0.75, max(on.Y, seat.Y) + 0.25, seat.Z + 0.2)) }, { 0.42, v(on + V3(-0.1, -0.15 * k, 0)) }, { 0.52, v(V3(on.X * 0.6 + X * 0.4, on.Y + 0.05, Z)) }, { 0.74, v(V3(X + 0.15, 0.1, Z)) }, { 0.88, v(V3(X, -0.6, Z)) }, { 0.98, v(V3(X, -0.58, Z)) }, { 1.28, v(V3(X, 0, Z)) } },
		lean = { { 0, ride.lean }, { 0.16, V3(0.15, -0.15, -0.1) }, { 0.32, V3(0.2, -0.75, 0) }, { 0.5, V3(-0.05, yaw, 0) }, { 0.66, V3(-0.05, yaw, 0) }, { 0.9, V3(0.25, yaw, 0) }, { 1.28, V3(0, yaw, 0) } },
		back = { { 0, ride.back }, { 0.3, V3(0.2, -0.1, 0) }, { 0.56, V3(-0.05, 0, 0) }, { 0.94, V3(0.35, 0, 0) }, { 1.28, Vector3.zero } },
		look = { { 0, ride.look }, { 0.25, V3(-0.5, -0.25, 0) }, { 0.5, V3(yaw, -0.2, 0) }, { 0.8, V3(yaw, -0.1, 0) }, { 1.28, V3(yaw, 0.1, 0) } },
		lf = { { 0, ride.lf }, { 0.14, l(V3(-ride.lf.X * k, ride.lf.Y * k, ride.lf.Z * k):Lerp(on, 0.5) + V3(-0.45, 0.35, 0)) }, { 0.26, l(on) }, { 0.45, l(on) }, { 0.58, l(V3((on.X + X) / 2 + 0.2, on.Y * 0.55, Z - 0.4)) }, { 0.68, l(l0 + V3(0.2, 0.7, 0)) }, { 0.76, l(l0), hold = true }, { 1.28, l(l0) } },
		rf = { { 0, ride.rf }, { 0.11, v(V3(1.9, max(seat.Y + 1.1, top - 0.3), seat.Z + 1)) }, { 0.21, v(V3(-0.1, top + 0.7, seat.Z + 2)) }, { 0.32, v(V3(-1.9 * g, max(on.Y, top) - 0.2, 0.7)) }, { 0.44, v(on + V3(-0.35, 0.2, 0.75)) }, { 0.6, v(V3((on.X + X) / 2, on.Y * 0.5, Z + 0.6)) }, { 0.7, v(r0 + V3(0.2, 0.7, 0.1)) }, { 0.79, v(r0), hold = true }, { 1.28, v(r0) } },
		lt = { { 0, ride.lt }, { 0.3, V3(yaw * 0.6, 0.2, 0) }, { 0.55, V3(yaw + 0.1, 0.25, 0) }, { 0.8, V3(yaw + 0.1, 0, 0) }, { 1.28, V3(yaw + 0.1, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.2, V3(0.6, 0.5, 0) }, { 0.55, V3(-yaw + 0.1, 0.25, 0) }, { 0.8, V3(-yaw + 0.1, 0, 0) }, { 1.28, V3(-yaw + 0.1, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.5, V3(0.7, 0.5, -0.9) }, { 0.76, V3(1, 0.3, -0.4) }, { 1, V3(0.6, -1, -0.5) }, { 1.28, V3(0.3, -1.7, 0) } },
		rh = { { 0, ride.rh }, { 0.5, V3(0.7, 0.5, -0.9) }, { 0.76, V3(1, 0.3, -0.4) }, { 1, V3(0.6, -1, -0.5) }, { 1.28, V3(0.3, -1.7, 0) } },
	}
	local s = Stance.play(S, t, ride)
	local o: any = { step = true }
	local near, far = Beast.rest(b, one.side), Beast.rest(b, -one.side)
	if one.side > 0 then
		near, far = V3(-near.X, near.Y, near.Z), V3(-far.X, far.Y, far.Z)
	end
	local lump = spot(one, "Hump", V3(-0.62, 4.3, -0.75))
	local to = ease((t - 0.02) / 0.2)
	local go = 1 - ease((t - 0.42) / 0.12)
	o.lh = { at = near, n = V3(-0.3, 0.6, 0.5), w = go }
	o.rh = { at = far:Lerp(lump, to) + V3(0, 0.5 * sin(pi * to), 0), n = V3(0.2, 0.9, 0.2), w = go }
	return s, o
end

---------------------------------------------------------------------------
-- Прощание: качнулся дважды, кивнул обеими головами; отбежал и, виляя, зарылся в снег
---------------------------------------------------------------------------
function P.bye(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = i.own.bid or 0, i.own.side or -1
	breathe(o, i.t)
	local rock, nod, false2 = hill(t, 0.05, 0.25, 0.5, 0.7), hill(t, 0.55, 0.68, 0.72, 0.88), hill(t, 0.72, 0.86, 0.9, 1.08)
	local r = sin(t * 15)
	o.z = 0.16 * rock * r
	o.pitch -= 0.03 * rock * r
	o.look = side * -0.45 * hill(t, -0.3, 0, 0.95, 1.2)
	o.neck, o.nose = -0.16 * nod, -0.16 * nod
	o.jaw += 0.2 * nod
	o.Hump = V3(0.1 * rock * r - 0.45 * false2, side * -0.5 * hill(t, -0.3, 0, 1, 1.2), 0) -- ложная кивает следом
	tail(o, 0.62 + 0.3 * rock, 0.5 * sin(t * 8) * hill(t, 0.5, 0.65, 1, 1.15))
end
function Beast.depart(s: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = s.body
	local look, own, t = b.look, b.own, s.t
	own.bid = t
	local go = t - 1.1
	if go <= 0 then
		return s.at, "bye", 0.2, false
	end
	s.v = min(look.run * (if abs(s.turn) > 0.8 then 0.25 else 0.8), s.v + 32 * dt)
	local curve = clamp(s.turn * 6, -3.8, 3.8) * ease((go - 0.15) / 0.3) * dt
	s.turn -= curve
	local dive = clamp((go - 1.05) / 0.7, 0, 1)
	s.at = s.at * A(0, curve, 0) * CF(0, 0, -s.v * (1 - 0.75 * ease(dive / 0.5)) * dt)
	if dive <= 0 then
		return s.at, nil, 0.22, false
	end
	own.dive = dive
	local n = math.floor(dive * 7)
	if n ~= (own.threw or 0) then
		own.threw = n
		for _, q in { -1, 1 } do
			Fx.burst(s.at * CF(q * 2.2 * b.s, 0.2, 0) * A(0, 0, -q * 0.9), 5, SPRAY)
		end
		if n % 3 == 1 then
			tools.hear(s.at.Position, "snow_shake", 1.1, 0.7)
			tools.puff(s.at.Position, 1.1)
		end
	end
	return s.at * CF(0, -6.2 * grow(b) * ease(dive * 1.02) ^ 1.3, 0) * A(-0.12 * ease(dive / 0.5), 0.18 * sin(dive * 17) * (1 - dive), 0), "dig", 0.12, dive >= 1
end
function P.dig(o: Kit.Pose, _: number, i: Kit.Info) -- виляет всем телом и гребёт в стороны
	breathe(o, i.t)
	local q = sin((i.own.dive or 0) * 17)
	o.dug = 1
	o.bend = 0.3 * q
	o.look = -0.15 * q
	tail(o, 0.9, 0.8 * sin((i.own.dive or 0) * 17 - 1.4))
	legs(o, V3(0.35, 0.9, -0.2), V3(0.35, 0.9, 0.3), 0.5, 0.5)
end
function Beast.thud(one: any, power: number, tools: any)
	local base: CFrame = one.at
	for n = 0, 5 do
		Fx.burst(base * A(0, n * pi / 3, 0) * CF(0, 0.3, -2.2) * A(-0.8, 0, 0), 2 + math.floor(3 * power), KICK)
	end
	tools.puff(base.Position + V3(0, 0.2, 0), 0.8 + 0.6 * power)
end
function Beast.footfall(b: Kit.Body, _: string, at: Vector3, _: number, tools: any)
	local fast = clamp(b.info.speed / b.look.run, 0, 1)
	if fast > 0.5 then
		local base = b.base :: CFrame
		Fx.burst(CF(at + V3(0, 0.2, 0)) * base.Rotation * A(0.7, 0, 0), 1 + math.floor(2 * fast), KICK)
	end
	local _ = tools
end

return Beast :: Kit.Look
