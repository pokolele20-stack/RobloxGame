--!strict
-- Китоглав. Каменный дворецкий: стоит статуей, водит одной головой, и всё делает вежливо: поднимает гостя клювом за шиворот, спускает на клюве, как на подносе.
-- Главный миг: прицелился, замер и ударил клювом в снег. Вытащил рыбу, подкинул, седок поймал, а потом рыбу съел сам китоглав.
-- Числа в мерках модели (assets/models/moss_shoebill.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local Wings = require(script.Parent.Wings)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, clamp = math.sin, math.cos, math.pi, math.max, math.min, math.clamp
local exp = math.exp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local mix, put, both = Wings.mix, Wings.put, Wings.both
local TAU = pi * 2

local LEAF = { 1.5, 0.3, 0.4 }
local AIR = 0.175 -- доля круга, что стоит одна лапа: остальное время обе в воздухе
local Shoebill: any = {
	height = 9.7, run = 34, nose = 4.5, zoom = 16, bounce = 16, start = 0.61, turn = 0.95, spring = 1.05, room = 7, bye = true, fidget = true, print = 1, track = "claw", settle = 0.24, tread = 0.24, toe = 0.6, touch = 0.05,
	glide = { fall = 13, flap = 46, over = 11 },
	hinge = V3(0, 4.0, 0.6), rake = 0.5, seat = V3(0, 5.1, 1.35), grip = { V3(0.62, 6.25, 0.3), V3(0.62, 6.2, 0.35) }, reins = true, upright = true, strut = 0.3, fold = 0.55, wide = 2.1, hang = V3(1.2, -1.0, -0.8), bow = 0.15, stoop = -0.1, close = 0.8,
	pad = { { -0.3, 5.74, 0.70, 1.00 }, { 0, 5.66, 0.70, 1.00 }, { 0.3, 5.74, 0.70, 1.00 }, { -0.3, 5.45, 0.95, 1.00 }, { 0, 5.35, 0.95, 1.00 }, { 0.3, 5.45, 0.95, 1.00 }, { -0.3, 4.86, 1.20, 1.00 }, { 0, 5.05, 1.20, 1.00 }, { 0.3, 4.86, 1.20, 1.00 }, { -0.3, 4.52, 1.45, 0.00 }, { 0, 4.57, 1.45, 0.00 }, { 0.3, 4.52, 1.45, 0.00 }, { -0.3, 4.37, 1.70, 0.00 }, { 0, 4.37, 1.70, 0.00 }, { 0.3, 4.37, 1.70, 0.00 }, { -0.3, 3.81, 1.95, 0.00 }, { 0, 4.05, 1.95, 0.00 }, { 0.3, 3.81, 1.95, 0.00 } },
	push = 1.3,
	legs = { LegL = { tip = 2.07, heel = 0.79 }, LegR = { tip = 2.07, heel = 0.79 } },
	gaits = {
		{ name = "stalk", gait = { from = 0, rate = function(v) return 0.62 + 0.08 * v end, duty = 0.62, high = { B = 0.7 }, curl = { B = 0.9 }, off = { LegL = 0, LegR = 0.5 }, hit = 0.35 } },
		{ name = "dash", gait = { from = 10, rate = function(v) return 1.3 + 0.037 * v end, duty = AIR, high = { B = 0.5 }, curl = { B = 0.9 }, off = { LegL = 0, LegR = 0.5 }, hit = 0.75 } },
	},
	-- Как ходит тяжёлая цапля: лапа касается впереди таза, тело проезжает, толкают пальцы; щиколотка идёт вперёд первой, пальцы волочатся за ней и раскрываются перед самой землёй.
	stride = {
		stalk = { B = { roll0 = -0.08, flat = 0.3, from = 0.45, sl = 0.1, ext = 0.97, swing = { { -0.1, V3(0.6, -1.75, 0.85) }, { 0, V3(0.8, -1.65, 0.90) }, { 0.2, V3(1.25, -1.20, 0.85) }, { 0.38, V3(1.15, -0.95, 0.50) }, { 0.56, V3(0.6, -0.9, -0.05) }, { 0.7, V3(0.1, -1.05, -0.5) }, { 0.86, V3(-0.1, -1.4, -0.88) }, { 1, V3(-0.08, -1.65, -0.85) }, { 1.1, V3(-0.08, -1.75, -0.7) } } } },
		dash = { B = { roll0 = 0.01, flat = 0.2, from = 0.3, sl = 0, ext = 0.86, swing = { { -0.1, V3(0.8, -1.50, 1.30) }, { 0, V3(1, -1.30, 1.55) }, { 0.16, V3(1.35, -1.05, 1.15) }, { 0.34, V3(1.08, -1.0, 0.55) }, { 0.49, V3(0.46, -1.02, 0.08) }, { 0.63, V3(0.1, -1.08, -0.38) }, { 0.8, V3(-0.1, -1.33, -0.88) }, { 0.93, V3(-0.03, -1.6, -0.98) }, { 1, V3(0.01, -1.75, -0.82) }, { 1.1, V3(0.01, -1.85, -0.5) } } } },
	},
	soft = { Crest = LEAF, Tail = { 2.2, 0.45, 0.25 } },
	poses = {},
}
local P = Shoebill.poses

---------------------------------------------------------------------------
-- Крылья-фалды
---------------------------------------------------------------------------
type Wing = Wings.Wing
local HOME: Wing = { V3(-0.83, 0.37, 0.41), V3(-0.24, -0.91, 0.33), V3(-0.86, 0.49, 0.16), V3(-0.46, -0.87, 0.18), V3(-0.38, -0.82, 0.42), V3(-0.49, 0.57, 0.66) }
local FOLD: Wing = { V3(-0.5, 0.2, 0.84), V3(-0.3, -0.93, 0.1), V3(-0.3, 0, 0.95), V3(-0.35, -0.93, 0), V3(0.02, -0.5, 0.87), V3(-0.1, 0.86, 0.5) }
local RUN: Wing = { V3(-0.68, 0.25, 0.68), V3(-0.3, -0.88, 0.35), V3(-0.5, 0.15, 0.85), V3(-0.35, -0.85, 0.3), V3(-0.12, -0.25, 0.96), V3(-0.15, 0.95, 0.25) } -- фалды на ветру
local FLAT: Wing = { V3(-0.95, 0.2, 0.2), V3(0, -0.2, 0.97), V3(-0.97, 0.1, -0.1), V3(0, -0.1, 1), V3(-0.95, 0.05, 0.3), V3(-0.3, 0, -0.95) }
local HIGH: Wing = { V3(-0.74, 0.64, 0.2), V3(-0.2, -0.25, 0.94), V3(-0.72, 0.68, -0.1), V3(-0.15, 0, 1), V3(-0.62, 0.75, 0.22), V3(-0.15, 0.19, -0.95) }
local DOWN: Wing = { V3(-0.88, -0.35, 0.25), V3(0, -0.25, 0.95), V3(-0.8, -0.58, -0.1), V3(-0.05, -0.1, 1), V3(-0.62, -0.76, 0.15), V3(-0.1, -0.1, -0.97) }
local PLAN = Wings.plan(HOME, FOLD)
local function beat(v: number): Wing
	return Wings.beat(HIGH, FLAT, DOWN, v)
end
function Shoebill.finish(o: any, b: any, dt: number)
	-- Седок сидит вплотную за шеей: шея чуть вперёд, хохолок торчит назад и вверх, а не лежит у него на лице.
	local brake = clamp(-b.info.accel * 0.005, 0, 0.14)
	o.neck, o.nose = (o.neck or 0) - 0.1 - brake, (o.nose or 0) + 0.1 + brake
	local crest: Vector3 = o.Crest or Vector3.zero
	o.Crest = V3((if crest.X > 0 then 0.35 * crest.X else crest.X) - 0.5, crest.Y, crest.Z)
	Wings.solve(PLAN, o, b, dt)
end
-- Смотрит, как китоглав: голова стоит, потом вдруг уже повёрнута. step: сколько держит взгляд.
local function stare(t: number, step: number, seed: number): number
	local n = math.floor(t / step)
	local function at(i: number): number
		return sin(i * 12.9 + seed) * 0.9
	end
	return at(n - 1) + (at(n) - at(n - 1)) * ease((t - n * step) / 0.2)
end
local FOOT = V3(0, -3.7, -0.1)
local function paw(o: Kit.Pose, key: string, pitch: number, v: Vector3, curl: number)
	o["f" .. key] = 1
	o[key] = A(-pitch, 0, 0) * (FOOT + v) - FOOT
	o["c" .. key] = pitch + curl
end

---------------------------------------------------------------------------
-- Стоит, вышагивает, несётся, планирует
---------------------------------------------------------------------------
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local breath = sin(t * 1.3)
	o.x, o.y, o.roll = 0.08 * sin(t * 0.5), 0.05 + 0.045 * breath, 0.012 * sin(t * 0.5)
	o.pitch = -0.42 + 0.012 * breath
	o.swell = 0.06 * (1 + breath)
	o.neck, o.nose = 0.18 + 0.03 * breath, -0.06 + 0.07 * stare(t, 2.6, 2)
	o.look, o.tilt = 0.75 * stare(t, 2.1, 0), 0.3 * stare(t, 3.1, 5) * 0.6
	o.jaw = 0.02 + 0.1 * max(0, sin(t * 0.9)) ^ 10 * (1 + sin(t * 40))
	o.Crest = V3(0.06 * breath + 0.25 * max(0, sin(t * 0.45)) ^ 6, 0, 0)
	o.Tail = V3(0.05 * breath, 0.1 * sin(t * 0.7), 0)
	both(o, mix(FOLD, FLAT, 0.03 + 0.015 * breath + 0.16 * max(0, sin(t * 0.37)) ^ 16))
end
-- Шаг цапли: лапа высоко, пальцы в кулак, замерла и мягко легла. Голова стоит в воздухе, тело её догоняет.
function P.stalk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = 0.09 + 0.1 * wave(p, 0.48, 2)
	o.pitch, o.roll = -0.46 + 0.03 * wave(p, 0.1, 2), 0.055 * wave(p, 0.3)
	o.x, o.yaw = -0.2 * wave(p, 0.3), 0.08 * wave(p, 0.05)
	local nod = wave(p, 0.2, 2)
	o.neck, o.nose = 0.14 + 0.12 * nod, -0.04 - 0.1 * nod
	o.look, o.tilt = -0.08 * wave(p, 0.08) + 0.2 * stare(i.t, 2.7, 1), -0.05 * wave(p, 0.3)
	o.jaw = 0.02
	o.Crest = V3(0.12 * wave(p, 0.35, 2), 0, 0.05 * wave(p, 0.4))
	o.Tail = V3(0.06 * wave(p, 0.3, 2), 0.14 * wave(p, 0.55), 0)
	put(o, -1, mix(FOLD, FLAT, 0.05 + 0.035 * wave(p, 0.35)))
	put(o, 1, mix(FOLD, FLAT, 0.05 - 0.035 * wave(p, 0.35)))
end
-- Бег: корпус стрелой, клюв вперёд, крылья летят фалдами, лапы машут широко и толкаются до конца.
function P.dash(o: Kit.Pose, p: number, i: Kit.Info)
	local on = clamp((i.speed - 9) / 18, 0, 1)
	local hop = Wings.bound(p, AIR, 0.36, 0.28) * (0.35 + 0.65 * on)
	o.y, o.fall = 0.08 + 0.12 * min(1, math.abs(i.turn) / 2) + hop, max(0, hop)
	o.pitch, o.roll = -0.56 - 0.1 * on + 0.04 * wave(p, 0.16) + 0.03 * wave(p, 0.3, 2), 0.05 * wave(p, 0.15)
	o.x, o.yaw = -0.14 * wave(p, 0.24), 0.07 * wave(p, 0.02)
	o.neck, o.nose = 0.02 - 0.05 * wave(p, 0.28, 2), 0.02 + 0.05 * wave(p, 0.4, 2)
	o.look, o.tilt = -0.06 * wave(p, 0.04), -0.05 * wave(p, 0.26)
	o.L, o.R = V3(-0.1, 0, -0.04), V3(-0.1, 0, -0.04)
	o.jaw = 0.05 + 0.04 * wave(p, 0.5, 2)
	local dash = clamp(i.accel / 36, 0, 1)
	o.Crest = V3(-0.35 * on + 0.14 * wave(p, 0.6, 2), 0, 0.08 * wave(p, 0.5))
	o.Tail = V3(-0.1 + 0.14 * wave(p, 0.5, 2), 0.16 * wave(p, 0.5), 0)
	-- Тяжёлая птица разбегается на взлёт: широкий взмах на каждый второй толчок.
	local w = Wings.row(RUN, HIGH, FLAT, DOWN, p + 0.04, 0.9, 0.6 + 0.2 * dash, 0.28 + 0.2 * dash)
	put(o, -1, w)
	put(o, 1, w)
end
local TRAIL = { { 0, V3(0, -0.4, 0.9) }, { 0.14, V3(0, -0.4, 1.6) }, { 0.36, V3(0, 0.5, 1.9) }, { 0.7, V3(0, 0.9, 1.5) }, { 1.5, V3(0, 0.8, 1.7) } }
local HEAVE = { { 0, -0.35 }, { 0.1, -0.15 }, { 0.28, 0.32 }, { 0.5, 0.08 }, { 0.78, -0.12 }, { 1.1, 0 } }
local STROKE = { { 0, 0.95 }, { 0.1, 0.7 }, { 0.24, -0.85 }, { 0.34, -1 }, { 0.56, 0.15 }, { 0.76, 0.34 }, { 1, 0.2 } }
-- Прыжок: один тяжёлый гребок, и планирует доской, клюв вперёд, лапы сзади.
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local f = i.own.flap or 0.8
	local fall = clamp(-i.vy / 5.5, 0, 1)
	local near = if i.up <= 0 and f > 0.3 then 1 else ease((3.6 - i.up) / 2.8) * fall
	local rise = 1 - ease((f - 0.18) / 0.3)
	local v = keys(STROKE, min(f, 1)) + 0.05 * sin(i.t * 2.9) * ease(f - 0.6)
	v = v * (1 - near) + near * (0.5 + 0.4 * sin(i.t * 12))
	o.pitch = -0.86 + 0.26 * rise + 0.42 * near
	o.y = (keys(HEAVE, min(f, 1.1)) :: number) * (1 - near) - 0.12 * near
	o.roll = 0.035 * sin(i.t * 2.1)
	both(o, mix(RUN, beat(v), 0.4 + 0.6 * ease(f / 0.1)))
	o.neck, o.nose = 0.08 + 0.1 * near - 0.1 * rise, 0.02 + 0.1 * rise - 0.2 * near
	o.jaw = 0.04 + 0.25 * hill(f, 0.05, 0.15, 0.3, 0.45)
	o.Crest, o.Tail = V3(-0.3 * (1 - near) + 0.3 * near, 0, 0), V3(-0.1 - 0.4 * near + 0.2 * rise, 0, 0)
	local open = ease((4.5 - i.up) / 2.4) * fall
	if i.up <= 0 and f > 0.3 then
		open = 1
	end
	local dig = clamp(i.speed / Shoebill.run, 0, 1) * (1.3 * ease((0.95 - i.up) / 0.9) - 0.7) -- на бегу перед касанием лапы уже идут назад, навстречу снегу
	for _, key in { "L", "R" } do
		local late = if key == "L" then 0 else 0.08
		local u = max(0, f - late)
		local hang: Vector3 = keys(TRAIL, min(u, 1.5)) + V3(0, 0.1 * sin(i.t * 2.7 + late * 9), 0.15 * sin(i.t * 2.1 + late * 12)) * ease((u - 0.7) / 0.4)
		local low = V3(0, 0.12 - min(0.7, 1.0 * max(0, i.up)), -0.15 + 3 * late + dig)
		local q = i.t * 9 + (if key == "L" then 0 else pi) -- перед снегом перебирает лапами: следующий шаг уже начат
		low += V3(0, 0.5 + 0.5 * sin(q), 0.95 * cos(q)) * clamp(i.speed / Shoebill.run, 0, 1) * ease(i.up / 1.1)
		paw(o, key, o.pitch :: number, hang:Lerp(low, open), 1.0 * (1 - open) - 0.25 * open * clamp(i.up / 1.5, 0, 1))
	end
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	P.idle(o, p, i)
	o.y -= 0.4
	o.pitch -= 0.16
	o.neck -= 0.12
	both(o, mix(FOLD, beat(0.5), 0.5))
end

---------------------------------------------------------------------------
-- Посадка: за шиворот
---------------------------------------------------------------------------
-- Точка на голове, как если бы всё шло с левого бока. p: в мерках модели от кости головы.
local function bill(b: any, side: number, p: Vector3): Vector3
	local q = (Kit.bone(b, "Head") * CF(p * b.s)).Position
	return V3(-side * q.X, q.Y, q.Z)
end
local NIB = V3(0, -1.45, -2.8) -- кончик клюва, которым держит
local TRAY = V3(0, 0.02, -2.0) -- верх клюва, где сидят
local PINCH, FLICK, SAT = 0.42, 0.92, 1.33 -- взял за шиворот, подкинул, сел
function P.pick(o: Kit.Pose, p: number, i: Kit.Info)
	local own = i.own
	local side = own.side or -1
	local low: number, lift: number, fling: number = own.low or 0, own.lift or 0, own.fling or 0
	P.idle(o, p, i)
	local calm = 1 - low
	o.x, o.roll = o.x * calm - side * 0.2 * low, o.roll * calm + side * (-0.1 + 0.16 * lift) * low
	o.y += (-0.05 + 0.15 * lift) * low
	o.pitch += (-0.12 + 0.26 * lift) * low
	o.yaw = -0.5 * side * low * (1 - 0.3 * lift)
	o.look = o.look * calm - side * low * (1.1 + 0.15 * lift - 0.75 * fling)
	o.neck = o.neck * calm + low * (-0.35 + 0.75 * lift)
	o.nose = o.nose * calm + low * (0.02 + 0.85 * lift + 0.3 * fling)
	o.tilt = o.tilt * calm
	o.jaw = 0.02 + 0.34 * (own.gape or 0)
	o.Crest = V3(-0.9 * lift * low, 0, 0) -- хохолок вперёд: седок летит над ним
	o.Tail = V3(-0.3 * lift * low, 0, 0)
	both(o, mix(FOLD, FLAT, 0.04 + 0.22 * lift * low))
end
Shoebill.board = { long = 1.56, root = 0.3, free = 1.12, sat = SAT, weight = 6, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side = one.side
	own.low = hill(t, 0, 0.32, FLICK + 0.02, SAT + 0.06)
	own.lift = ease((t - PINCH - 0.06) / 0.36)
	own.fling = hill(t, FLICK - 0.17, FLICK + 0.06, FLICK + 0.1, SAT)
	own.gape = hill(t, 0.06, 0.24, 0.32, PINCH) + 0.7 * hill(t, FLICK - 0.02, FLICK + 0.04, FLICK + 0.12, FLICK + 0.3)
	return if t < 1.42 then "pick" else nil, 0.16
end }
function Shoebill.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local ride = Saddle.sit(one)
	local s = table.clone(ride)
	local o: any = { step = true }
	local z0 = Shoebill.seat.Z * b.s
	local start = V3(-(Shoebill.wide + 1.05), 0, z0)
	local sit = ride.hip * k + V3(0, st, 0)
	-- Повернулся спиной, подставил воротник и ждёт.
	local about = ease(t / 0.4)
	local face = -pi / 2 + pi * about
	local nib = bill(b, one.side, NIB)
	local out = V3(-sin(face), 0, -cos(face))
	local collar = nib - V3(0, 1.62, 0) * k + out * 0.95 * k -- таз, когда воротник в клюве
	local on = ease((t - PINCH + 0.12) / 0.22)
	local hip = (start + V3(0, st - 0.1 * hill(t, 0.02, 0.14, 0.2, 0.32), 0)):Lerp(collar, on)
	local v = clamp((t - FLICK) / (SAT - FLICK), 0, 1)
	if v > 0 then
		if not one.tossAt then -- летит с той скоростью, с какой клюв его отпустил
			one.tossAt, one.tossV, one.tossT = one.swayAt or hip, one.swayV or Vector3.zero, if one.swayAt then one.swayT else t -- с прошлого кадра: в этом клюв уже тормозит
		end
		v = clamp((t - one.tossT) / (SAT - one.tossT), 0, 1)
		local from: Vector3, go: Vector3 = one.tossAt, one.tossV
		local long = SAT - one.tossT
		local h1 = v * v * (3 - 2 * v)
		hip = from:Lerp(sit, h1) + go * long * v * (1 - v) * (1 - v) + V3(-0.7, 2.3, 0.7) * (16 * (v * (1 - v)) ^ 2) -- дугой мимо головы, а не сквозь неё
	else
		if one.swayAt and t > one.swayT then
			one.swayV = (hip - one.swayAt) / (t - one.swayT)
		end
		one.swayAt, one.swayT, one.tossAt = hip, t, nil
	end
	local yaw = face * (1 - ease(v * 1.15))
	local settle = ease((t - SAT + 0.06) / 0.28)
	local hung = hill(t, PINCH - 0.02, PINCH + 0.14, FLICK, FLICK + 0.14)
	local swing = hung * sin((t - PINCH) * 12)
	s.hip = (hip - V3(0, st, 0)) / k
	s.lean = V3(-0.12 * hung + 0.16 * swing, yaw, 0.1 * hung * sin((t - PINCH) * 9)):Lerp(ride.lean, settle)
	s.back = V3(0.24 * hung - 0.1 * swing + 0.32 * hill(t, SAT - 0.02, SAT + 0.08, SAT + 0.1, SAT + 0.3), 0, 0):Lerp(ride.back, ease((t - SAT - 0.08) / 0.25))
	s.look = V3(yaw - 0.9 * hill(t, 0.16, 0.3, PINCH, PINCH + 0.1) + 0.5 * hung * sin((t - PINCH) * 8), -0.25 * hung + 0.25 * hill(t, 0, 0.1, 0.16, 0.3), 0):Lerp(ride.look, settle)
	for side = -1, 1, 2 do
		local any: any = s
		local key, toe = if side < 0 then "lf" else "rf", if side < 0 then "lt" else "rt"
		local to = (ride :: any)[key]
		local goal = V3(to.X * side, to.Y, to.Z) * k
		-- Поворот на месте: сначала одна нога, потом другая.
		local a = clamp((t - (if side < 0 then 0.03 else 0.18)) / 0.19, 0, 1)
		local w = -pi / 2 + pi * ease(a)
		local home = start + V3(cos(w), 0, -sin(w)) * 0.42 * side * k + V3(0, 0.3 * sin(pi * a), 0)
		-- Висит и бежит по воздуху.
		local run = (t - PINCH) * 15 + (if side > 0 then pi else 0)
		local hang = hip + (V3(cos(face), 0, -sin(face)) * 0.4 * side + out * (0.15 + 0.6 * sin(run)) + V3(0, -1.7 + 0.35 * max(0, cos(run)), 0)) * k
		local p = home:Lerp(hang, ease((t - PINCH) / 0.14))
		if v > 0 then
			local u = clamp(v * 1.05 - (if side > 0 then 0.05 else 0), 0, 1)
			local over = V3(0.75 * side, -0.35, if side > 0 then 0.7 else -0.3) * k + hip
			p = hang:Lerp(over, ease(u / 0.45)):Lerp(goal, ease((u - 0.42) / 0.58))
		end
		any[key] = V3(p.X * side, p.Y, p.Z) / k
		any[toe] = V3(-yaw * side, 0.5 * hung, 0):Lerp((ride :: any)[toe], ease((v - 0.5) / 0.5))
	end
	local flail = sin((t - PINCH) * 17)
	local wait = hill(t, 0.1, 0.24, PINCH, PINCH + 0.12) -- руки по швам, как у фрака
	local free = V3(0.4, -1.2, -0.3):Lerp(V3(0.5, -0.95, 0.15), wait)
	s.lh = free:Lerp(V3(0.95, 0.35 + 0.4 * flail, -0.35), hung):Lerp(V3(0.95, 0.9, -0.2), hill(t, FLICK, FLICK + 0.1, SAT - 0.14, SAT))
	s.rh = free:Lerp(V3(0.95, 0.35 - 0.4 * flail, -0.35), hung):Lerp(V3(0.95, 0.9, -0.2), hill(t, FLICK, FLICK + 0.1, SAT - 0.14, SAT))
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = ease((t - SAT + 0.06) / 0.16) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = ease((t - SAT + 0.13) / 0.16) }
	local base: CFrame = one.goal
	if t > PINCH - 0.02 and not one.hits.pinch then
		one.hits.pinch = true
		tools.hear(base.Position, "tok", 0.7, 0.7)
		Fx.burst(base * CF(nib * V3(-one.side, 1, 1)), 4, Shoebill.LEAFS)
	end
	if t > FLICK and not one.hits.toss then
		one.hits.toss = true
		tools.hear(base.Position, "jump", 0.9, 0.5)
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход: пересел на клюв, как на поднос, и его опустили
---------------------------------------------------------------------------
local ON, OFFT, FEET = 0.42, 0.72, 0.88 -- сел на клюв, поднос внизу, ноги на снегу
function P.tray(o: Kit.Pose, p: number, i: Kit.Info)
	local own = i.own
	local side = own.side or -1
	local up: number, down: number, free: number = own.ease or 0, own.down or 0, own.free or 0
	local k = up * (1 - free)
	P.idle(o, p, i)
	o.x, o.roll = o.x * (1 - k) + side * 0.25 * k, o.roll * (1 - k) + side * 0.1 * down * k
	o.y += (0.1 - 0.85 * down) * k
	o.pitch += (0.3 - 0.85 * down) * k
	o.yaw = -0.45 * side * k
	local see = (own.glance or 0) * (1 - free) -- голова поворачивается дольше, чем садится тело
	o.look = o.look * (1 - see) - side * 1.25 * see
	o.neck = o.neck * (1 - k) + (0.25 - 0.75 * down) * k
	o.nose = o.nose * (1 - k) + (0.42 + 0.25 * down - 0.75 * (own.tip or 0)) * k
	o.tilt, o.jaw = o.tilt * (1 - k), 0.02
	o.Crest = V3(-0.9 * k, 0, 0)
	o.Tail = V3(-0.25 * k * down, 0, 0)
	both(o, mix(FOLD, FLAT, 0.05 + 0.2 * down * k))
end
Shoebill.leave = { long = 1.2, off = 0.36, watch = OFFT, feet = FEET, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side = one.side
	own.ease = ease(t / 0.26)
	own.glance = ease(t / 0.42)
	own.down = ease((t - 0.34) / (OFFT - 0.34))
	own.tip = ease((t - OFFT + 0.12) / 0.16)
	own.free = ease((t - FEET - 0.04) / 0.3)
	return "tray", 0.12
end }
local SPOT = 6.2
function Shoebill.spot(one: any): CFrame
	return CF(min(SPOT, (one.free or 99) - 1) * one.side, 0, 0) * A(0, -one.side * pi / 2, 0)
end
function Shoebill.slide(one: any, t: number): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local side = one.side
	local X = -min(SPOT, (one.free or 99) - 1)
	local ride = Saddle.sit(one)
	local s = table.clone(ride)
	local sit = ride.hip * k + V3(0, st, 0)
	local seat = bill(b, side, TRAY)
	local nose = bill(b, side, NIB)
	local dir = (nose - seat) * V3(1, 0, 1)
	local way = if dir.Magnitude > 0.1 then dir.Unit else V3(-1, 0, 0)
	local toYaw = math.atan2(-way.X, -way.Z)
	local u = clamp((t - 0.03) / (ON - 0.03), 0, 1)
	local lap = seat + V3(0, one.low + 0.04, 0)
	local hip = sit:Lerp(lap, ease(u)) + V3(-1.0, 1.9, 1.1) * (16 * (u * (1 - u)) ^ 2)
	-- Поднос наклонился: съезжает с кончика.
	local slip = clamp((t - OFFT + 0.06) / (FEET - OFFT + 0.06), 0, 1)
	if slip <= 0 then
		one.slipAt = nil
	else
		local from: Vector3 = one.slipAt or lap
		one.slipAt = from
		one.slipTo = one.slipTo or (nose + way * 0.9) * V3(1, 0, 1)
		local to = one.slipTo + V3(0, st - 0.25, 0)
		local late = max(0, t - FEET)
		hip = from:Lerp(to, slip * (0.55 + 0.45 * slip)) + (way * 1.1 + V3(-way.Z, 0, way.X) * 0.8) * (16 * (slip * (1 - slip)) ^ 2) + (to - from) * (1.45 / (FEET - OFFT + 0.06)) * late * exp(-late / 0.07) -- ноги гасят падение, а не встают колом
	end
	if not one.doll.d.knees and slip > 0 then -- прямые ноги не пружинят: последнюю пядь гасит сам
		local low = st - 0.02 - hip.Y
		hip += V3(0, (low + math.sqrt(low * low + 1.3)) / 2 * ease(slip * 4), 0)
	end
	local touch: Vector3 = one.slipTo or V3(X + 1, 0, 0)
	if t < 0.05 then
		one.slipTo = nil
	end
	local squat = hill(t, FEET - 0.05, FEET + 0.08, FEET + 0.1, FEET + 0.32)
	local away = ease((t - FEET - 0.05) / 0.28)
	hip = hip:Lerp(V3(X, st, 0), away) + V3(0, -0.45 * squat * k, 0)
	local turned = ease((t - 0.08) / 0.3)
	local yaw: number = toYaw * turned * (1 - away) + pi / 2 * away
	local sitting = hill(t, ON - 0.06, ON + 0.08, OFFT, FEET)
	s.hip = (hip - V3(0, st, 0)) / k
	s.lean = V3(-0.1 * sitting + 0.1 * slip * (1 - away) + 0.2 * squat, yaw, 0):Lerp(ride.lean, 1 - ease(t / 0.2))
	s.back = V3(0.18 * hill(t, 0.04, 0.16, 0.22, ON) + 0.08 * sitting + 0.26 * squat, 0, 0):Lerp(ride.back, 1 - ease(t / 0.18))
	s.look = V3(yaw, 0.1 * sitting - 0.35 * hill(t, 0.5, 0.64, 0.8, FEET + 0.1), 0.1 * sitting * sin(t * 9)):Lerp(ride.look, 1 - ease(t / 0.2))
	local right = V3(cos(yaw), 0, -sin(yaw))
	local front = V3(-sin(yaw), 0, -cos(yaw))
	for w = -1, 1, 2 do
		local from = (ride :: any)[if w < 0 then "lf" else "rf"]
		local p = V3(from.X * w, from.Y, from.Z) * k
		p = p:Lerp(hip + (right * 0.5 * w + front * 0.7 + V3(0, -0.5, 0)) * k, hill(t, 0.06 + (if w > 0 then 0 else 0.05), 0.22, 0.26, 0.42)) -- подобрал колени
		local kick = 0.22 * sin(t * 13 + (if w > 0 then pi else 0)) * sitting
		local knees = hip + (right * 0.42 * w + front * (1.05 + kick) + V3(0, -0.95, 0)) * k -- сидит, ноги болтаются
		p = p:Lerp(knees, ease((t - 0.26) / 0.16))
		local plant = V3(touch.X, 0, touch.Z) + (right * 0.45 * w + front * (if w < 0 then 0.25 else -0.1)) * k
		p = p:Lerp(plant, ease((t - FEET + 0.13) / 0.13))
		local done = V3(X, 0, -0.45 * w * k)
		local a = clamp((t - (if w < 0 then FEET + 0.17 else FEET + 0.05)) / 0.17, 0, 1)
		p = p:Lerp(done, ease(a)) + V3(0, 0.35 * sin(pi * a), 0)
		local any: any = s
		any[if w < 0 then "lf" else "rf"] = V3(p.X * w, p.Y, p.Z) / k
		any[if w < 0 then "lt" else "rt"] = V3(-yaw * w, 0.4 * sitting + 0.5 * sin(pi * a), 0):Lerp((ride :: any)[if w < 0 then "lt" else "rt"], 1 - ease(t / 0.2))
	end
	-- Ладони по бокам клюва.
	local hold = hill(t, 0.22, ON, OFFT - 0.02, OFFT + 0.1)
	local drop = ease((t - FEET) / 0.25)
	local free = V3(0.9, 0.2, -0.2)
	local o: any = { step = true }
	local let = ease((t - 0.06) / 0.14)
	s.lh = s.lh:Lerp(free, let):Lerp(V3(0.4, -1.35, -0.25), drop)
	s.rh = s.rh:Lerp(free, let):Lerp(V3(0.4, -1.35, -0.25), drop)
	local rim = bill(b, side, TRAY + V3(0, -0.15, -0.35))
	o.lh = if hold > 0 then { at = rim - right * 0.85 * k, n = V3(0, 1, 0), w = hold } else { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = 1 - ease(t / 0.14) }
	o.rh = if hold > 0 then { at = rim + right * 0.85 * k, n = V3(0, 1, 0), w = hold } else { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = 1 - ease((t - 0.05) / 0.14) }
	return s, o
end

---------------------------------------------------------------------------
-- Трюк: рыбалка без лунки
---------------------------------------------------------------------------
local LONG = 3.92
local AIM, HIT, PULL, CATCH, GIVE, GULP = 0.3, 0.8, 1.42, 2.05, 3.01, 3.39 -- прицел, удар, вытащил, поймал седок, кинул, проглотил
-- Седок дразнит: рыба над головой ходит вправо и влево, клюв тянется за ней и не успевает. late: на сколько секунд отстаёт тот, кто следит.
local function lure(t: number, late: number): number
	t -= late
	return sin((t - CATCH - 0.1) * 8.6) * hill(t, CATCH + 0.08, CATCH + 0.26, GIVE - 0.2, GIVE - 0.02)
end
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	P.idle(o, p, i)
	local calm = 1 - hill(t, 0, 0.14, LONG - 0.35, LONG - 0.05)
	local peer = hill(t, 0.01, 0.1, AIM - 0.04, AIM + 0.1) -- одним глазом, другим глазом
	local aim = hill(t, AIM - 0.1, AIM + 0.16, HIT - 0.1, HIT)
	local cock = hill(t, HIT - 0.16, HIT - 0.04, HIT - 0.03, HIT + 0.04) -- отвёл голову
	local hit = hill(t, HIT - 0.25, HIT + 0.08, PULL - 0.18, PULL + 0.2)
	local dig = hill(t, HIT + 0.14, HIT + 0.24, PULL - 0.18, PULL - 0.06)
	local yank = hill(t, PULL - 0.1, PULL + 0.13, PULL + 0.2, PULL + 0.5)
	local watch = hill(t, PULL + 0.14, PULL + 0.28, CATCH - 0.02, CATCH + 0.14)
	local arc = sin(pi * clamp((t - PULL - 0.14) / (CATCH - PULL - 0.1), 0, 1)) -- рыба летит вверх и вниз, клюв за ней
	local clap = hill(t, CATCH + 0.02, CATCH + 0.16, GIVE - 0.28, GIVE - 0.12) -- тянется за рыбой и щёлкает клювом
	local bait, drag = lure(t, 0.11), lure(t, 0.19) -- голова отстаёт от рыбы, тело от головы
	local beg = hill(t, GIVE - 0.2, GIVE, GULP - 0.05, GULP + 0.05)
	local gulp = hill(t, GULP - 0.02, GULP + 0.07, GULP + 0.14, GULP + 0.32) -- голова вверх, рыба прошла по горлу
	local down = hill(t, GULP + 0.1, GULP + 0.2, GULP + 0.24, GULP + 0.42)
	local ruffle = hill(t, GULP + 0.14, GULP + 0.2, GULP + 0.3, GULP + 0.5) * sin(t * 44) -- встряхнулся
	local quiver = sin(t * 47) * aim
	o.x, o.look = o.x * calm, o.look * calm + 0.32 * peer * sin(t * 17) - 0.1 * watch - 0.62 * bait
	o.tilt = o.tilt * calm + 0.55 * peer * keys({ { 0, 0 }, { 0.1, 1 }, { 0.17, 1 }, { 0.27, -1 }, { 0.34, -1 }, { 0.46, 0 } }, min(t, 0.46)) + 0.2 * dig * sin(t * 31) - 0.3 * bait + 0.12 * ruffle
	o.y += -0.4 * aim - 0.75 * hit + 0.25 * yank + 0.1 * dig * sin(t * 31) + 0.12 * gulp - 0.34 * down
	o.x += 0.42 * drag
	o.z = 0.35 * aim - 0.5 * hit + 0.1 * yank
	o.pitch += 0.06 * peer - 0.1 * aim + 0.18 * cock - 0.72 * hit + 0.28 * yank + 0.16 * clap + 0.1 * beg + 0.1 * gulp - 0.12 * down
	o.roll += 0.07 * dig * sin(t * 31 + 0.6) - 0.09 * drag + 0.05 * ruffle
	o.yaw = 0.1 * dig * sin(t * 15.5) - 0.16 * drag
	o.neck = o.neck * calm + -0.1 * peer + 0.3 * aim + 0.35 * cock - 0.75 * hit + 0.3 * yank + (0.05 + 0.1 * arc) * watch + (0.16 + 0.12 * math.abs(bait)) * clap + 0.08 * beg + 0.06 * gulp - 0.2 * down
	o.nose = o.nose * calm - 0.25 * peer - 0.45 * aim - 0.05 * cock - 0.5 * hit + 0.75 * yank + (0.1 + 0.6 * arc) * watch + 0.5 * clap + 0.65 * beg + 0.5 * gulp - 0.15 * down
	o.jaw = 0.02 + 0.3 * hill(t, HIT - 0.1, HIT - 0.02, HIT, HIT + 0.06) + 0.24 * clap * (0.5 + 0.5 * sin(t * 58)) + 0.5 * beg + 0.3 * hill(t, PULL + 0.06, PULL + 0.12, PULL + 0.2, PULL + 0.4)
	o.swell += 0.3 * down + 0.1 * clap
	o.Crest = V3(0.4 * peer - 0.45 * aim + 0.02 * quiver + 0.5 * yank + 0.45 * clap + 0.1 * clap * sin(t * 29) + 0.55 * down + 0.2 * ruffle, 0, 0.2 * dig * sin(t * 31 + 1) + 0.3 * drag + 0.25 * ruffle)
	o.Tail = V3(0.3 * aim - 0.6 * hit + 0.3 * dig * sin(t * 31) + 0.1 * clap * sin(t * 29) + 0.15 * down, 0.3 * dig * sin(t * 15) - 0.3 * drag + 0.35 * ruffle, 0)
	local spread = 0.13 * aim + 0.03 * quiver + 0.62 * hit + 0.8 * yank + 0.3 * clap + 0.1 * gulp + 0.5 * down
	local flap = 0.35 * hit + 0.5 * dig * sin(t * 20) - 0.5 * yank + 0.25 * clap * sin(t * 14) + 0.3 * down + 0.35 * ruffle
	for side = -1, 1, 2 do -- тянется за рыбой: крыло с той стороны поджато, другое раскрыто, чтобы не упасть
		put(o, side, mix(FOLD, beat(flap + 0.25 * side * drag), clamp(spread - 0.3 * side * drag * clap, 0, 1)))
	end
end
Shoebill.trick = { long = LONG, sound = (CATCH + 0.1) / LONG, event = "call" }

Shoebill.LEAFS = { color = Color3.fromHex("7BC043"), color2 = Color3.fromHex("3F7D2A"), size = 0.42, life = 1.3, speed = 7, spread = 80, gravity = 9, drag = 2 } :: Make.Burst
local PUFF: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 1.2, life = 0.55, speed = 13, spread = 22, smoke = true, gravity = 6, drag = 1.5 }
local HOP: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.5, life = 0.5, speed = 14, spread = 22, gravity = 60 }
local DROPS: Make.Burst = { color = Color3.fromHex("BFEBFF"), color2 = Color3.new(1, 1, 1), size = 0.34, life = 0.6, speed = 9, spread = 60, gravity = 40 }
local function wash(at: CFrame, far: number, count: number, each: number, o: Make.Burst)
	for a = 0, count - 1 do
		local way = (a + 0.37) / count * TAU
		Fx.burst(at * CF(sin(way) * far, 0.3, cos(way) * far) * A(0, way, 0) * A(1.25, 0, 0), each, o)
	end
end

local GONE = CF(0, -300, 0)
local function trout(b: any): any
	local f: any = b.trout
	if not f then
		f = (Rig :: any).new("lake_fish", 1.15)
		b.trout = f
		b.rig.model.Destroying:Once(function()
			f:destroy()
		end)
	end
	return f
end
function Shoebill.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local k: number = one.doll.k
	local seat = Kit.seat(b).Position
	local peer = hill(t, 0.04, 0.16, AIM, AIM + 0.16)
	local hush = hill(t, AIM, AIM + 0.16, HIT - 0.12, HIT - 0.02)
	local jolt = hill(t, HIT - 0.02, HIT + 0.1, HIT + 0.3, PULL - 0.06)
	local back = hill(t, PULL - 0.08, PULL + 0.06, PULL + 0.14, PULL + 0.34)
	local reach = hill(t, PULL + 0.22, PULL + 0.46, CATCH, CATCH + 0.12)
	local proud = hill(t, CATCH, CATCH + 0.12, GIVE - 0.14, GIVE + 0.02)
	local throw = hill(t, GIVE - 0.14, GIVE - 0.02, GIVE + 0.06, GIVE + 0.24)
	local laugh = hill(t, GULP, GULP + 0.12, GULP + 0.26, GULP + 0.48)
	local lead, sway = lure(t, 0), lure(t, 0.07)
	s.back += V3(0.2 * peer + 0.3 * hush + 0.32 * jolt + 0.05 * jolt * sin(t * 31) - 0.35 * back - 0.16 * reach - 0.1 * proud + 0.25 * throw - 0.1 * laugh, 0.3 * peer * sin(t * 6), 0.06 * jolt * sin(t * 31 + 0.5) + 0.05 * proud * sin(t * 12) + 0.24 * sway)
	s.lean += V3(0, 0, 0.1 * sway)
	s.look += V3(0.4 * peer * sin(t * 7), -0.15 * peer - 0.1 * hush + 0.75 * reach + 0.35 * proud - 0.1 * throw, 0.2 * peer * sin(t * 11) + 0.2 * sway)
	-- Ладони ловят рыбу над головой, водят ею, бросают.
	local palms = seat + V3(1.15 * lead, 3.1 - 0.2 * math.abs(lead) + 0.05 * sin(t * 40), -0.5) * k
	local busy = max(reach, proud, throw, laugh)
	for side = -1, 1, 2 do
		local p = palms + V3(0.4 * side, -0.12 - 0.14 * lead * side, 0) * k
		p = p:Lerp(seat + V3(0.38 * side, 2.35, -1.75) * k, throw):Lerp(seat + V3(0.24 * side, 1.15 + 0.12 * sin(t * 26), -0.85) * k, laugh)
		hands[if side < 0 then "lh" else "rh"] = { p = p, n = V3(0.35 * side, 1, 0.2), on = busy }
	end
	Saddle.rest(one, s, 0.14 * jolt + 0.25 * back + 0.16 * proud * math.abs(sin(t * 9)))
	-- Рыба: в клюве, в воздухе, в руках, снова в воздухе.
	local head = Kit.bone(b, "Head")
	local nib = (head * CF(NIB * b.s)).Position
	local f = trout(b)
	local at: CFrame? = nil
	local wag = sin(t * 38)
	if t > HIT + 0.3 and t <= PULL + 0.1 then
		at = CF(nib) * head.Rotation * A(0, pi / 2, 0) * A(0, 0.3 * wag, 0)
	elseif t > PULL + 0.1 and t <= CATCH then
		local v = (t - PULL - 0.1) / (CATCH - PULL - 0.1)
		one.trout = one.trout or nib
		at = CF((one.trout :: Vector3):Lerp(palms, v) + V3(0, 3.6 * 4 * v * (1 - v), 0)) * A(v * 9.5, 1.2 * v, 0) * A(0, 0.35 * wag, 0)
	elseif t > CATCH and t <= GIVE then
		at = CF(palms) * A(0, pi / 2, 0) * A(0, 0.3 * wag * hill(t, CATCH, CATCH + 0.05, CATCH + 0.5, GIVE), 0.12 * wag - 0.35 * lead)
	elseif t > GIVE and t <= GULP + 0.06 then
		local v = (t - GIVE) / (GULP - GIVE + 0.06)
		local mouth = (head * CF(V3(0, -0.35, -1.2) * b.s)).Position
		at = CF(palms:Lerp(mouth, v) + V3(0, 1.5 * 4 * v * (1 - v), 0)) * A(-pi / 2 * v, pi / 2 * (1 - v), 0)
	end
	if t < HIT then
		one.trout = nil
	end
	f:place(if at then base * at else GONE)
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
	local hole = base * CF(nib.X, 0.1, nib.Z)
	on(0.1, function()
		tools.hear(base.Position, "tok", 1.3, 0.3)
	end)
	on(0.27, function()
		tools.hear(base.Position, "tok", 1.5, 0.3)
	end)
	on(HIT + 0.02, function()
		Fx.burst(hole, 14, PUFF)
		wash(hole, 0.8, 10, 4, HOP)
		tools.hear(hole.Position, "snow_hit", 0.8, 1)
		tools.hear(hole.Position, "bo_hit", 1.3, 0.6)
		if one.own then
			Fx.shake(0.4)
		end
	end)
	for j = 1, 3 do
		on(HIT + 0.08 + 0.13 * j, function()
			Fx.burst(hole * A(0.9, 0, 0), 5, HOP)
			tools.hear(hole.Position, "snow_kick", 1 + 0.1 * j, 0.5)
		end)
	end
	on(PULL, function()
		Fx.burst(hole, 12, HOP)
		Fx.burst(base * CF(nib), 12, DROPS)
		tools.hear(hole.Position, "snow_out", 1.1, 0.9)
		tools.hear(hole.Position, "drip", 1.2, 0.5)
	end)
	on(CATCH, function()
		Fx.burst(base * CF(palms), 9, DROPS)
		tools.hear(base.Position, "splat", 1.4, 0.6)
	end)
	for j = 0, 6 do
		on(CATCH + 0.18 + 0.065 * j, function()
			tools.hear(base.Position, "tok", 0.9 + 0.05 * (j % 3), 0.35)
		end)
	end
	on(GULP + 0.04, function()
		tools.hear(base.Position, "chomp", 0.9, 0.8)
		Fx.burst(base * CF(nib), 5, DROPS)
	end)
end

function Shoebill.footfall(b: any, name: string, at: Vector3, _: number, tools: any)
	local fast = b.info.speed / Shoebill.run
	if fast > 0.35 then
		local side = if name == "LegR" then 1 else -1
		Fx.burst(CF(at) * A(0, b.yaw, 0) * CF(0, 0.2, 0.4) * A(0.7, 0, -0.5 * side), math.ceil(3 + 5 * fast), HOP)
		tools.hear(at, "snow_kick", 1.25, 0.08 + 0.12 * fast)
	end
end
function Shoebill.flap(one: any, tools: any)
	local base: CFrame = one.at
	local down = CF(base.X, base.Y - one.up, base.Z) * base.Rotation
	wash(down, 2.2, 9, math.ceil(3 * clamp(1.2 - one.up / 12, 0.25, 1)), PUFF)
	Fx.burst(base * CF(0, 6, 1), 5, Shoebill.LEAFS)
	tools.hear(base.Position, "bo_fly", 1.1, 0.7)
end
function Shoebill.thud(one: any, power: number, tools: any)
	wash(one.at, 1.7, 8, 3, PUFF)
	tools.hear(one.at.Position, "bo_fall", 1.3, 0.35 * power)
end
return Shoebill :: Kit.Look
