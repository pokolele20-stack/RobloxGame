--!strict
-- Птица-секретарь. Барабанщица на ходулях: всё делает в такт и со щелчком, ноги длиннее всего остального. Подставляет гостю лапу, как лифт.
-- Главный миг: «трата-та-та», удар двумя ногами, и из снега встаёт ледяной веер, такой же, как её хохолок. Ткнула клювом, и веер рассыпался по нотам.
-- Числа в мерках модели (assets/models/dune_secretary.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local Wings = require(script.Parent.Wings)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, clamp, exp = math.sin, math.cos, math.pi, math.max, math.min, math.clamp, math.exp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local mix, put, both = Wings.mix, Wings.put, Wings.both
local TAU = pi * 2

local AIR = 0.22 -- доля круга, что стоит одна лапа: остальное время обе в воздухе
local PLUME, FAN = { 2.4, 0.35, 0.3 }, { 3.1, 0.32, 0.3 }
local Bird: any = {
	height = 10.4, run = 38.5, nose = 3, zoom = 17, bounce = 18, start = 0.59, turn = 0.95, spring = 1.28, room = 6, bye = true, fidget = true, print = 0.9, track = "claw", settle = 0.2, tread = 0.2, toe = 0.7, touch = 0.05,
	hinge = V3(0, 3.7, 0.3), rake = 0.45, seat = V3(0, 4.5, 0.62), grip = { V3(0.42, 5.3, -0.3), V3(0.42, 5.25, -0.25) }, reins = true, upright = true, strut = 0.3, fold = 0.5, wide = 1.7, hang = V3(1.15, -1.0, -0.75), bow = 0.5, close = 0.8,
	pad = { { -0.3, 4.79, 0.00, 1.00 }, { 0, 4.85, 0.00, 1.00 }, { 0.3, 4.79, 0.00, 1.00 }, { -0.3, 4.57, 0.30, 1.00 }, { 0, 4.66, 0.30, 1.00 }, { 0.3, 4.57, 0.30, 1.00 }, { -0.3, 4.44, 0.60, 1.00 }, { 0, 4.51, 0.60, 0.00 }, { 0.3, 4.44, 0.60, 1.00 }, { -0.3, 4.37, 0.90, 0.00 }, { 0, 4.45, 0.90, 0.00 }, { 0.3, 4.37, 0.90, 0.00 }, { -0.3, 4.32, 1.20, 0.00 }, { 0, 4.27, 1.20, 0.00 }, { 0.3, 4.32, 1.20, 0.00 } },
	push = 1.3,
	legs = { LegL = { tip = 1.25, heel = 0.18 }, LegR = { tip = 1.25, heel = 0.18 } },
	gaits = {
		{ name = "strut", gait = { from = 0, rate = function(v) return 0.6 + 0.075 * v end, duty = 0.6, high = { B = 0.8 }, curl = { B = 1.0 }, off = { LegL = 0, LegR = 0.5 }, hit = 0.4 } },
		{ name = "jog", gait = { from = 10.5, rate = function(v) return 1.0 + 0.055 * v end, duty = 0.4, high = { B = 0.7 }, curl = { B = 1.1 }, off = { LegL = 0, LegR = 0.5 }, hit = 0.55 } },
		{ name = "race", gait = { from = 21, rate = function(v) return 1.35 + 0.029 * v end, duty = AIR, high = { B = 0.62 }, curl = { B = 1.1 }, off = { LegL = 0, LegR = 0.5 }, hit = 0.7 } },
	},
	-- Как бежит длинноногая птица: лапа тянется вперёд и касается далеко перед тазом, колено принимает вес, тело проезжает над ней, пальцы выталкивают;
	-- пока одна стоит, другая подтянула пятку и проходит под телом, вперёд её выносит уже полёт.
	stride = {
		strut = { B = { roll0 = -0.12, flat = 0.25, from = 0.5, sl = 0.1, ext = 0.965, swing = { { -0.1, V3(0.7, -1.3, 1.1) }, { 0, V3(0.9, -1.2, 1.0) }, { 0.2, V3(1.25, -1.0, 0.62) }, { 0.42, V3(1.2, -0.88, 0.05) }, { 0.62, V3(0.75, -0.9, -0.5) }, { 0.82, V3(0.1, -1.08, -0.95) }, { 1, V3(-0.12, -1.3, -0.98) }, { 1.1, V3(-0.12, -1.35, -0.9) } } } },
		jog = { B = { roll0 = -0.12, flat = 0.25, from = 0.5, sl = 0.1, ext = 0.965, swing = { { -0.1, V3(0.7, -1.3, 1.1) }, { 0, V3(0.9, -1.2, 1.0) }, { 0.2, V3(1.35, -0.95, 0.68) }, { 0.42, V3(1.35, -0.84, 0.05) }, { 0.62, V3(0.8, -0.86, -0.55) }, { 0.82, V3(0.1, -1.08, -0.95) }, { 1, V3(-0.12, -1.3, -0.98) }, { 1.1, V3(-0.12, -1.35, -0.9) } } } },
		race = { B = { roll0 = -0.12, flat = 0.25, from = 0.45, sl = 0.1, ext = 0.975, swing = { { -0.1, V3(0.9, -1.25, 1.25) }, { 0, V3(1.1, -1.12, 1.25) }, { 0.16, V3(1.45, -0.95, 1.0) }, { 0.34, V3(1.5, -0.84, 0.45) }, { 0.5, V3(1.3, -0.78, -0.05) }, { 0.66, V3(0.8, -0.84, -0.55) }, { 0.82, V3(0.15, -1.0, -0.98) }, { 0.94, V3(-0.12, -1.16, -1.12) }, { 1, V3(-0.12, -1.22, -1.05) }, { 1.1, V3(-0.12, -1.3, -0.9) } } } },
	},
	soft = { Crest = FAN, CrestL = FAN, CrestR = FAN, Tail = { 2.6, 0.4, 0.25 }, TailAL = PLUME, TailAR = PLUME, TailAL2 = { 1.9, 0.35, 0.4 }, TailAR2 = { 1.9, 0.35, 0.4 } },
	poses = {},
}
local P = Bird.poses

---------------------------------------------------------------------------
-- Крылья, хохолок, хвост
---------------------------------------------------------------------------
type Wing = Wings.Wing
local HOME: Wing = { V3(-0.41, -0.38, 0.83), V3(-0.8, -0.28, -0.53), V3(0.06, -0.45, 0.89), V3(-0.01, -0.89, -0.45), V3(0.09, -0.48, 0.87), V3(-0.97, 0.14, 0.18) }
local FOLD: Wing = { V3(-0.41, -0.33, 0.85), V3(-0.8, -0.28, -0.53), V3(0.02, -0.38, 0.92), V3(-0.01, -0.92, -0.38), V3(0.04, -0.36, 0.93), V3(-0.97, 0.14, 0.1) }
local RUN: Wing = { V3(-0.72, 0.00, 0.69), V3(-0.57, 0.56, -0.60), V3(-0.42, -0.02, 0.91), V3(-0.75, -0.55, -0.36), V3(-0.20, -0.05, 0.98), V3(-0.30, 0.95, -0.01) } -- локти врозь, для равновесия
local FLAT: Wing = { V3(-0.96, 0.20, 0.20), V3(0.11, 0.90, -0.42), V3(-0.99, 0.10, -0.10), V3(0.11, 0.11, -0.99), V3(-0.95, 0.05, 0.30), V3(0.13, 0.95, 0.27) }
local HIGH: Wing = { V3(-0.74, 0.64, 0.20), V3(0.55, 0.74, -0.38), V3(-0.72, 0.68, -0.10), V3(0.16, 0.02, -0.99), V3(-0.62, 0.75, 0.22), V3(0.78, 0.57, 0.26) }
local DOWN: Wing = { V3(-0.90, -0.36, 0.26), V3(-0.43, 0.81, -0.40), V3(-0.81, -0.58, -0.10), V3(0.02, 0.14, -0.99), V3(-0.62, -0.77, 0.15), V3(-0.68, 0.63, 0.37) }
local PLAN = Wings.plan(HOME, FOLD, { 0.012, 0.025, 0.045 })
local function beat(v: number): Wing
	return Wings.beat(HIGH, FLAT, DOWN, v)
end
-- Крыло раскрывается через локоть: сначала отошло от бока, потом развернулось. v от 0 до 1.
local function spread(w: Wing, v: number): Wing
	return if v < 0.5 then mix(FOLD, RUN, v * 2) else mix(RUN, w, v * 2 - 1)
end
function Bird.finish(o: any, b: any, dt: number)
	Wings.solve(PLAN, o, b, dt)
end
-- Хохолок: back назад, open раскрыт веером. Верхом он поднят: прижатый, он колол седока в лицо.
local function fan(o: any, back: number, open: number)
	o.Crest = V3(back, 0, 0)
	o.CrestL, o.CrestR = V3(back * 0.9, 0, 0.5 * open), V3(back * 0.9, 0, -0.5 * open)
end
-- Две длинные ленты хвоста: одна чуть позже другой.
local function plumes(o: any, lift: number, side: number, open: number, f: number, amp: number)
	o.Tail = V3(lift, side, 0)
	o.TailAL, o.TailAR = V3(0.5 * lift + amp * sin(f), side - open, 0), V3(0.5 * lift + amp * sin(f - 0.5), side + open, 0)
	o.TailAL2, o.TailAR2 = V3(0.3 * lift + 1.3 * amp * sin(f - 1.1), 1.4 * side - 0.6 * open, 0), V3(0.3 * lift + 1.3 * amp * sin(f - 1.6), 1.4 * side + 0.6 * open, 0)
end
-- Голова птицы: стоит, потом вдруг уже повёрнута.
local function peek(t: number, step: number, seed: number): number
	local n = math.floor(t / step)
	local function at(i: number): number
		return sin(i * 12.9 + seed) * 0.9
	end
	return at(n - 1) + (at(n) - at(n - 1)) * ease((t - n * step) / 0.15)
end
-- Лапа в осях земли: v это сдвиг щиколотки от места, где она стоит в покое, curl: плюсна свисает, пальцы отстают. x наружу.
local FOOT = V3(0, -3.7, -0.3)
local function paw(o: any, key: string, v: Vector3, curl: number)
	o["f" .. key] = 1
	o[key] = A(-o.pitch, 0, 0) * (FOOT + v + V3(0, -o.y, 0.95 * sin(curl) - (o.z or 0))) - FOOT
	o["c" .. key] = o.pitch + curl
end

---------------------------------------------------------------------------
-- Стоит, вышагивает, несётся, прыгает
---------------------------------------------------------------------------
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local breath = sin(t * 1.7)
	o.x, o.y, o.roll = 0.05 * sin(t * 0.6), 0.04 * breath, 0.012 * sin(t * 0.6)
	o.pitch = -0.2 + 0.012 * breath
	o.swell = 0.05 * (1 + breath)
	o.neck, o.nose = 0.06 + 0.02 * breath + 0.05 * peek(t, 1.1, 7), 0.02 + 0.06 * peek(t, 1.5, 2)
	o.look, o.tilt = 0.6 * peek(t, 1.3, 0), 0.25 * peek(t, 1.9, 5)
	o.jaw = 0.02
	fan(o, -0.95 + 0.04 * breath, 0.25 + 0.5 * max(0, sin(t * 0.7)) ^ 8)
	plumes(o, 0.1, 0.05 * sin(t * 0.8), 0.06, t * 1.6, 0.05)
	both(o, spread(FLAT, 0.02 + 0.01 * breath))
end
-- Шаг на параде: колено вверх, носок вниз, лапа щёлкает о снег. Голова стоит в воздухе и догоняет рывком.
function P.strut(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.14 + 0.09 * wave(p, 0.46, 2)
	o.pitch, o.roll = -0.24 + 0.03 * wave(p, 0.1, 2), 0.04 * wave(p, 0.3)
	o.x, o.yaw = -0.14 * wave(p, 0.3), 0.07 * wave(p, 0.05)
	local nod = wave(p, 0.2, 2) + 0.3 * wave(p, 0.16, 4)
	o.neck, o.nose = 0.02 + 0.11 * nod, 0.03 - 0.09 * nod
	o.look, o.tilt = -0.07 * wave(p, 0.08), -0.04 * wave(p, 0.3)
	o.jaw = 0.02
	fan(o, -0.85 - 0.1 * wave(p, 0.32, 2), 0.35 + 0.2 * wave(p, 0.44, 2))
	plumes(o, 0.14, 0.1 * wave(p, 0.5), 0.07, TAU * p, 0.07)
	put(o, -1, spread(FLAT, 0.04 + 0.03 * wave(p, 0.35)))
	put(o, 1, spread(FLAT, 0.04 - 0.03 * wave(p, 0.35)))
	local _ = i
end
-- Бег: шея вперёд, локти врозь, ленты хвоста стелются, ноги меряют снег саженями.
function P.race(o: Kit.Pose, p: number, i: Kit.Info)
	local on = clamp((i.speed - 10) / 20, 0, 1)
	local hop = Wings.bound(p, AIR, 0.2, 0.2) * (0.35 + 0.65 * on)
	o.y, o.fall = -0.05 - 0.02 * min(1, math.abs(i.turn) / 2) + hop, max(0, hop)
	o.pitch, o.roll = -0.3 - 0.12 * on + 0.035 * wave(p, 0.1, 2), 0.045 * wave(p, 0.24)
	o.x, o.yaw = -0.1 * wave(p, 0.24), 0.06 * wave(p, 0.02)
	o.neck, o.nose = -0.12 - 0.14 * on - 0.06 * wave(p, 0.28, 2), 0.24 + 0.1 * on + 0.06 * wave(p, 0.4, 2)
	o.look, o.tilt = -0.05 * wave(p, 0.04), -0.05 * wave(p, 0.26)
	o.L, o.R = V3(-0.08, 0, 0), V3(-0.08, 0, 0)
	o.jaw = 0.05 + 0.04 * wave(p, 0.5, 2)
	local dash = clamp(i.accel / 36, 0, 1)
	fan(o, -0.7 - 0.55 * on + 0.1 * wave(p, 0.6, 2), 0.3 - 0.1 * wave(p, 0.6, 2))
	plumes(o, 0.28 + 0.1 * wave(p, 0.5, 2), 0.1 * wave(p, 0.5), 0.05, TAU * 2 * p, 0.1)
	for side = -1, 1, 2 do
		local pump = 0.1 * wave(p, if side < 0 then 0.3 else 0.8) -- крыло против ноги, как руки у бегуна
		put(o, side, spread(beat(0.4), 0.17 + 0.23 * on + 0.5 * pump + 0.25 * dash))
	end
end
-- Прыжок: выстрелила обеими ногами, поджала их по очереди, крылья раскрыла зонтом и ставит лапы вперёд.
P.jog = P.race
local KICK = { { 0, V3(0, 0, 0.2) }, { 0.14, V3(0, 0.05, 0.35) }, { 0.36, V3(0, 0.62, 0.1) }, { 0.62, V3(0, 0.5, -0.2) }, { 0.86, V3(0, 0.12, -0.35) }, { 1, V3(0, 0, -0.3) } }
local TOES = { { 0, 0.5 }, { 0.14, 1.1 }, { 0.4, 0.9 }, { 0.7, 0.3 }, { 0.9, -0.15 }, { 1, 0 } }
local SPAN = { { 0, 0.95 }, { 0.1, 0.5 }, { 0.26, -0.8 }, { 0.38, -0.6 }, { 0.62, 0.5 }, { 0.85, 0.75 }, { 1, 0.6 } }
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	o.pitch = keys({ { 0, -0.05 }, { 0.3, -0.16 }, { 0.7, -0.24 }, { 1, -0.1 } }, u)
	o.y = keys({ { 0, -0.25 }, { 0.2, 0.15 }, { 0.6, 0 }, { 1, 0 } }, u)
	both(o, spread(beat(keys(SPAN, u)), keys({ { 0, 0.2 }, { 0.2, 0.9 }, { 0.6, 0.95 }, { 0.9, 1 }, { 1, 0.9 } }, u)))
	o.neck, o.nose = keys({ { 0, 0.15 }, { 0.3, 0 }, { 0.8, -0.2 }, { 1, -0.25 } }, u), keys({ { 0, 0.1 }, { 0.5, 0.05 }, { 1, 0 } }, u)
	o.jaw = 0.04 + 0.3 * hill(u, 0.02, 0.12, 0.3, 0.5)
	fan(o, keys({ { 0, -1.05 }, { 0.4, -1 }, { 0.8, -1.2 }, { 1, -1.15 } }, u), keys({ { 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 } }, u))
	plumes(o, keys({ { 0, -0.3 }, { 0.4, 0.1 }, { 0.8, 0.5 }, { 1, 0.6 } }, u), 0, 0.12 + 0.12 * u, i.t * 5, 0.05)
	paw(o, "L", keys(KICK, u), keys(TOES, u))
	paw(o, "R", keys(KICK, max(0, u - 0.05)), keys(TOES, max(0, u - 0.05)))
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	P.idle(o, p, i)
	o.y -= 0.2
	o.pitch -= 0.06
	o.neck -= 0.15
	fan(o, -0.8, 1)
	both(o, spread(beat(0.4), 0.7))
end

---------------------------------------------------------------------------
-- Посадка: лапа вместо лифта
---------------------------------------------------------------------------
local STEP = V3(0.95, 0.38, 0.5) -- куда ставит лапу: в сторону, над снегом, вперёд
local ON, TOP, SAT = 0.4, 0.84, 1.18 -- гость встал на лапу, лапа наверху, сел
-- Точка на кости, как если бы всё шло с левого бока. p: в мерках модели от начала кости.
local function spot(b: any, side: number, bone: string, p: Vector3): Vector3
	local q = (Kit.bone(b, bone) * CF(V3(p.X * -side, p.Y, p.Z) * b.s)).Position
	return V3(-side * q.X, q.Y, q.Z)
end
local function perch(b: any, side: number): Vector3 -- верх пальцев
	return spot(b, side, if side < 0 then "LegL3" else "LegR3", V3(0, -1.95, -0.55))
end
function P.lift(o: Kit.Pose, p: number, i: Kit.Info)
	local own = i.own
	local side = own.side or -1
	local give: number, up: number, stamp: number = own.give or 0, own.up or 0, own.stamp or 0
	P.idle(o, p, i)
	local calm = 1 - give
	o.x, o.look, o.tilt, o.roll = o.x * calm - side * 0.42 * give, o.look * calm, o.tilt * calm, o.roll * calm + side * 0.05 * give
	o.y += (-0.5 + 0.42 * up) * give - 0.25 * stamp
	o.pitch += -0.06 * give
	o.look -= side * (0.95 - 0.7 * up) * give -- смотрит, куда гость ставит ногу
	o.neck += (-0.3 + 0.4 * up) * give
	o.nose += (-0.25 + 0.3 * up) * give
	fan(o, -0.7 - 0.15 * give, 0.4 + 0.6 * max(give * (1 - up), stamp))
	both(o, spread(FLAT, 0.03 + 0.1 * give * up))
	put(o, -side, spread(FLAT, 0.03 + 0.22 * give)) -- дальнее крыло держит равновесие
	if own.held then
		paw(o, if side < 0 then "L" else "R", STEP * give + V3(0, 0.5 * up, 0), 0.25 * give * (1 - own.load) - 0.06 * give)
	end
end
Bird.board = { long = 1.5, root = 0.3, free = 1.1, sat = SAT, weight = 7, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side = one.side
	own.give = hill(t, 0.02, 0.3, TOP + 0.12, TOP + 0.34)
	own.up = ease((t - ON - 0.04) / (TOP - ON - 0.04))
	own.load = hill(t, ON - 0.06, ON + 0.04, TOP, TOP + 0.1)
	own.stamp = hill(t, TOP + 0.3, TOP + 0.38, TOP + 0.42, TOP + 0.6)
	own.held = t < TOP + 0.34
	return if t < 1.36 then "lift" else nil, 0.14
end }
function Bird.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local ride = Saddle.sit(one)
	local s = table.clone(ride)
	local o: any = { step = true }
	local z0 = Bird.seat.Z * b.s
	local start = V3(-(Bird.wide + 1.05), 0, z0)
	local sit = ride.hip * k + V3(0, st, 0)
	local toe = perch(b, one.side)
	-- Левая нога встала на лапу, правая толкнулась, и лапа поехала вверх.
	local lean = ease((t - 0.16) / (ON - 0.1))
	local stand = toe + V3(-0.5 * k, st - 0.12 * k * hill(t, ON, ON + 0.16, TOP - 0.2, TOP), 0.28 * k)
	local push = ease((t - ON + 0.1) / 0.24)
	local hip = (start + V3(0.25 * lean, st - 0.18 * hill(t, 0.2, 0.34, ON - 0.02, ON + 0.1), -0.1 * lean)):Lerp(stand, push)
	local v = clamp((t - TOP + 0.08) / (SAT - TOP + 0.08), 0, 1)
	hip = hip:Lerp(sit, ease((v - 0.12) / 0.88)) + V3(0, 1.15 * hill(v, 0, 0.42, 0.5, 1), 0)
	local yaw = -pi / 2 * (1 - ease((v - 0.1) / 0.8))
	local settle = ease((t - SAT + 0.1) / 0.28)
	local ride1 = hill(t, ON, ON + 0.2, TOP - 0.1, TOP + 0.05)
	local thump = hill(t, TOP + 0.34, TOP + 0.4, TOP + 0.44, TOP + 0.6)
	s.hip = (hip - V3(0, st, 0)) / k
	s.lean = V3(-0.04 * hill(t, 0.16, 0.34, ON + 0.05, TOP) + 0.3 * hill(v, 0.02, 0.3, 0.5, 0.95), yaw, 0.06 * ride1 * sin(t * 9)):Lerp(ride.lean, settle)
	s.back = V3(-0.04 * hill(t, 0.1, 0.3, ON, ON + 0.2) - 0.06 * ride1 + 0.3 * hill(v, 0.1, 0.35, 0.6, 1), 0, 0):Lerp(ride.back, settle) + V3(0.22 * thump, 0, 0)
	s.look = V3(yaw * 0.9 + 0.7 * hill(t, 0.04, 0.16, 0.24, 0.36) * -1 + pi / 2 * 0.2, -0.45 * hill(t, 0.1, 0.24, ON, ON + 0.12) + 0.22 * ride1, 0):Lerp(ride.look, settle)
	for side = -1, 1, 2 do
		local any: any = s
		local key, toeKey = if side < 0 then "lf" else "rf", if side < 0 then "lt" else "rt"
		local to = (ride :: any)[key]
		local goal = V3(to.X * side, to.Y, to.Z) * k
		-- Стоит лицом к боку: левая нога ближе к голове птицы.
		local home = start + V3(0, 0, 0.42 * side * k)
		local p
		if side < 0 then
			local u = ease((t - 0.14) / (ON - 0.16))
			p = home:Lerp(toe, u) + V3(0, 0.35 * sin(pi * u), 0)
			p = p:Lerp(goal, ease((v - 0.35) / 0.65)) + V3(-0.35, 0.1, 0) * hill(v, 0.3, 0.5, 0.6, 0.95)
		else
			-- Отталкивается последней, висит рядом с опорной, потом махом через хвост.
			local off = ease((t - ON + 0.02) / 0.22)
			p = home:Lerp(hip + V3(-0.25, 0.3 - st, 0.5 * k), off) + V3(0, 0.1 * sin(pi * off), 0)
			local over = sit + V3(0.1, 0.45, 1.75 * k)
			p = p:Lerp(over, ease(v / 0.45)):Lerp(goal, ease((v - 0.42) / 0.55))
			p += V3(0.5, 0, 0) * hill(v, 0.45, 0.62, 0.7, 0.98)
		end
		any[key] = V3(p.X * side, p.Y, p.Z) / k
		any[toeKey] = V3(-yaw * side, if side > 0 then 0.6 * hill(t, ON, ON + 0.15, TOP + 0.1, SAT) else 0, 0):Lerp((ride :: any)[toeKey], ease((v - 0.5) / 0.5))
	end
	-- Левая рука за загривок, правая за спину; потом обе в повод.
	local mane = spot(b, one.side, "Chest", V3(-0.42, 0.75, 0.1))
	local back = spot(b, one.side, "Chest", V3(-0.3, 0.55, 0.95))
	local free = V3(0.4, -1.25, -0.35)
	local reach = ease((t - 0.16) / 0.2)
	s.lh, s.rh = free, free
	local swap = ease((t - SAT + 0.06) / 0.14)
	local swap2 = ease((t - SAT + 0.14) / 0.16)
	o.lh = if swap > 0 then { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = swap } else { at = mane, n = V3(-0.5, 0.85, 0), w = reach * (1 - ease((t - SAT + 0.16) / 0.1)) }
	o.rh = if swap2 > 0 then { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = swap2 } else { at = back, n = V3(-0.3, 0.95, 0), w = reach * (1 - ease((v - 0.1) / 0.3)) }
	s.rh = free:Lerp(V3(0.75, 0.1, -0.5), hill(v, 0.1, 0.4, 0.6, 1))
	local base: CFrame = one.goal
	if t > ON and not one.hits.step then
		one.hits.step = true
		tools.hear(base.Position, "tok", 0.8, 0.5)
	end
	if t > TOP + 0.34 and not one.hits.stamp then
		one.hits.stamp = true
		Fx.burst(base * CF(V3(-one.side * toe.X, 0.2, toe.Z)), 9, Bird.HOP)
		tools.hear(base.Position, "snow_hit", 1.25, 0.5)
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход: опорный прыжок с шеи, и оба щёлкают каблуками
---------------------------------------------------------------------------
local PUSH, FEET = 0.2, 0.72
function P.vault(o: Kit.Pose, p: number, i: Kit.Info)
	local own = i.own
	local side = own.side or -1
	local low: number, kick: number, snap: number = own.low or 0, own.kick or 0, own.snap or 0
	P.idle(o, p, i)
	local calm = 1 - (own.quiet or 0)
	o.x, o.look, o.tilt, o.roll = o.x * calm, o.look * calm, o.tilt * calm, o.roll * calm - side * 0.05 * kick
	o.y += -0.45 * low + 0.16 * kick - 0.12 * snap
	o.pitch += 0.05 * low - 0.05 * kick
	o.neck += -0.14 * low + 0.1 * kick + 0.08 * snap
	o.look -= side * (0.85 * own.glance)
	o.nose += -0.15 * own.glance
	fan(o, -1 + 0.2 * low - 0.2 * snap, 0.3 + 0.9 * snap)
	both(o, spread(FLAT, 0.03 + 0.2 * kick))
	put(o, -side, spread(FLAT, 0.03 + 0.3 * kick))
	if own.held then
		paw(o, if side < 0 then "R" else "L", V3(0.05, 0.65, -0.08) * own.knee, 0.35 * own.knee)
	end
end
Bird.leave = { long = 1.19, off = PUSH + 0.04, feet = FEET, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side = one.side
	own.low = hill(t, 0, 0.13, 0.15, PUSH + 0.1)
	own.quiet = ease(t / 0.24) -- смотрит на гостя до конца, а не дёргает головой вслед своим мыслям
	own.kick = hill(t, PUSH - 0.04, PUSH + 0.1, PUSH + 0.14, FEET - 0.1)
	own.glance = ease((t - 0.26) / 0.28)
	own.knee = hill(t, FEET + 0.07, FEET + 0.19, FEET + 0.2, FEET + 0.27) -- раньше нельзя: если игрок сразу ушёл, лапа обрывалась бы на взмахе
	own.held = t > FEET + 0.07 and t < FEET + 0.27
	own.snap = hill(t, FEET + 0.22, FEET + 0.27, FEET + 0.34, FEET + 0.5)
	return "vault", 0.12
end }
local SPOT = 5.8
function Bird.spot(one: any): CFrame
	return CF(min(SPOT, (one.free or 99) - 1) * one.side, 0, Bird.seat.Z * one.body.s) * A(0, -one.side * pi / 2, 0)
end
function Bird.slide(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local X = -min(SPOT, (one.free or 99) - 1)
	local z0 = Bird.seat.Z * b.s
	local ride = Saddle.sit(one)
	local s = table.clone(ride)
	local sit = ride.hip * k + V3(0, st, 0)
	-- Руки упёрлись в загривок, таз взлетел, ноги вместе махнули влево.
	local long = FEET - PUSH
	local u = clamp((t - PUSH) / long, 0, 1)
	local goal = V3(X + 0.7, st - 0.3, z0)
	if t <= PUSH then
		one.hopAt = sit
	end
	local from: Vector3 = one.hopAt or sit
	local rise = from.Y - goal.Y
	local peak = 1.1 * k
	-- Бросок: скорости такие, чтобы на вершине таз был на peak выше седла.
	local g = 2 * (math.sqrt(peak) + math.sqrt(max(0.1, peak + rise))) ^ 2 / (long * long)
	local vy = math.sqrt(2 * g * peak)
	local x = t - PUSH
	local hip: Vector3
	if x <= 0 then
		hip = sit + V3(0, 0.12 * hill(t, 0.04, PUSH, PUSH, 9), 0)
	else
		local w = min(x, long)
		hip = V3(from.X + (goal.X - from.X) * u, from.Y + 0.12 + vy * w - g * w * w / 2, from.Z + (goal.Z - from.Z) * u)
		local late = max(0, x - long)
		hip += V3((goal.X - from.X) / long, vy - g * long, 0) * late * exp(-late / 0.068)
	end
	local squat = hill(t, FEET, FEET + 0.09, FEET + 0.1, FEET + 0.26)
	local away = ease((t - FEET - 0.03) / 0.22)
	hip = hip:Lerp(V3(X, st, z0), away) + V3(0, -0.3 * squat * k, 0)
	if not one.doll.d.knees and x > 0.2 then -- прямые ноги не пружинят: последнюю пядь гасит сам
		local low = st - 0.02 - hip.Y
		hip += V3(0, (low + math.sqrt(low * low + 0.5)) / 2, 0)
	end
	local yaw: number = pi / 2 * ease((t - PUSH - 0.05) / 0.3)
	local air = hill(t, PUSH, PUSH + 0.12, FEET - 0.16, FEET)
	local knee = hill(t, FEET + 0.1, FEET + 0.19, FEET + 0.2, FEET + 0.27) -- топнул вместе с ней
	s.hip = (hip - V3(0, st, 0)) / k
	s.lean = V3(0.32 * hill(t, 0.02, 0.14, PUSH, PUSH + 0.16) - 0.2 * air + 0.2 * squat, yaw, 0.35 * hill(u, 0.02, 0.3, 0.45, 0.85)):Lerp(ride.lean, 1 - ease(t / 0.14))
	s.back = V3(0.3 * hill(t, 0.02, 0.14, PUSH, PUSH + 0.14) + 0.12 * air + 0.26 * squat, 0, 0):Lerp(ride.back, 1 - ease(t / 0.14))
	s.look = V3(yaw, 0.1 - 0.35 * hill(t, PUSH + 0.1, PUSH + 0.25, FEET, FEET + 0.12), 0):Lerp(ride.look, 1 - ease(t / 0.16))
	local right, front = V3(cos(yaw), 0, -sin(yaw)), V3(-sin(yaw), 0, -cos(yaw))
	for w = -1, 1, 2 do
		local any: any = s
		local from2 = (ride :: any)[if w < 0 then "lf" else "rf"]
		local p = V3(from2.X * w, from2.Y, from2.Z) * k
		-- Правая идёт назад и через спину к левой, дальше летят вместе, носки вытянуты.
		if w > 0 then
			p = p:Lerp(sit + V3(0.35, 0.5, 1.6 * k), hill(t, 0.1, PUSH + 0.06, PUSH + 0.08, PUSH + 0.26))
		end
		local legs = hip + (V3(-0.75, -1.35, 0.35) + right * 0.2 * w) * k
		p = p:Lerp(legs, ease((t - (if w < 0 then PUSH - 0.04 else PUSH + 0.06)) / 0.2))
		local plant = V3(goal.X - 0.1, 0, goal.Z) + (right * 0.4 * w + front * 0.1) * k
		p = p:Lerp(plant, ease((t - FEET + 0.14) / 0.14))
		local done = V3(X, 0, z0) + right * 0.4 * w * k
		local a = clamp((t - (if w < 0 then FEET + 0.03 else FEET + 0.1)) / 0.16, 0, 1)
		p = p:Lerp(done, ease(a)) + V3(0, (if w < 0 then 0.25 else 0) * sin(pi * a), 0)
		if w > 0 then
			p += (front * 0.35 + V3(0, 0.85, 0)) * knee * k
		end
		any[if w < 0 then "lf" else "rf"] = V3(p.X * w, p.Y, p.Z) / k
		any[if w < 0 then "lt" else "rt"] = V3(-yaw * w, 0.7 * air + 0.4 * sin(pi * a) * (if w < 0 then 1 else 0) + 0.3 * (if w > 0 then knee else 0), 0):Lerp((ride :: any)[if w < 0 then "lt" else "rt"], 1 - ease(t / 0.16))
	end
	local hold = 1 - ease((t - PUSH - 0.06) / 0.1)
	local drop = ease((t - FEET) / 0.24)
	local wing = V3(1.05, 0.55, -0.25) -- руки в стороны, как гимнаст
	local tuck = ease((t - PUSH - 0.04) / 0.16)
	s.lh = s.lh:Lerp(wing, tuck):Lerp(V3(0.38, -1.4, -0.2), drop)
	s.rh = s.rh:Lerp(wing, tuck):Lerp(V3(0.38, -1.4, -0.2), drop)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = hold }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = hold }
	if t > FEET + 0.25 and not one.hits.heel then
		one.hits.heel = true
		local base: CFrame = one.at
		Fx.burst(base * CF(one.side * 0.9, 0.2, -0.3), 8, Bird.HOP)
		if tools then
			tools.hear(base.Position, "snow_hit", 1.3, 0.55)
			tools.hear(base.Position, "tok", 0.7, 0.5)
		end
	end
	return s, o
end

---------------------------------------------------------------------------
-- Трюк: дробь и ледяной веер
---------------------------------------------------------------------------
local LONG = 4.7
local BEATS = { { 0.62, "L" }, { 0.92, "R" }, { 1.14, "L" }, { 1.32, "R" }, { 1.47, "L" } } -- дробь всё чаще
local JUMP, SLAM, TAP = 1.84, 2.42, 3.34 -- оторвалась, ударила, ткнула клювом
local SHARDS = { 0, -0.36, 0.36, -0.72, 0.72, -1.06, 1.06 } -- наклон осколков веера, от середины к краям
local FLY = { { 0, 0 }, { 0.08, 0.27 }, { 0.16, 0.57 }, { 0.3, 0.97 }, { 0.42, 0.78 }, { 0.5, 0.42 }, { 0.58, 0 } }
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	P.idle(o, p, i)
	local calm = 1 - hill(t, 0, 0.14, LONG - 0.5, LONG - 0.1)
	local spy = hill(t, 0.02, 0.16, 0.4, 0.56) -- одним глазом в снег, другим
	local drum = hill(t, 0.46, 0.6, 1.5, 1.66)
	local coil = hill(t, 1.5, JUMP - 0.1, JUMP - 0.07, JUMP + 0.17)
	local fly = if t > JUMP and t < SLAM then keys(FLY, t - JUMP) else 0
	local air = hill(t, JUMP - 0.02, JUMP + 0.1, SLAM - 0.06, SLAM + 0.02)
	local sink = hill(t, SLAM - 0.02, SLAM + 0.08, SLAM + 0.12, SLAM + 0.46)
	local proud = hill(t, SLAM + 0.06, SLAM + 0.3, TAP - 0.34, TAP - 0.16)
	local aim = hill(t, TAP - 0.34, TAP - 0.12, TAP - 0.1, TAP)
	local tap = hill(t, TAP - 0.1, TAP, TAP + 0.03, TAP + 0.22)
	local bask = hill(t, TAP + 0.16, TAP + 0.36, LONG - 0.55, LONG - 0.2)
	local bump, lean, shake = 0, 0, 0
	local up: { [string]: number } = { L = 0, R = 0 }
	for n, hit in BEATS do
		local at, key = hit[1] :: number, hit[2] :: string
		local wind = if n == 1 then 0.2 else 0.15
		up[key] += hill(t, at - wind, at - 0.07, at - 0.06, at)
		bump += hill(t, at - 0.02, at + 0.03, at + 0.04, at + 0.13)
		lean += (if key == "L" then 1 else -1) * hill(t, at - wind, at - 0.06, at, at + 0.1)
		shake += hill(t, at - 0.03, at + 0.02, at + 0.03, at + 0.1)
	end
	o.x = o.x * calm + 0.34 * lean * drum
	o.y += -0.16 * drum - 0.14 * bump - 0.75 * coil + 1.8 * fly - 0.7 * sink
	o.z = -0.25 * tap
	o.pitch += -0.05 * drum - 0.14 * coil + 0.2 * air - 0.12 * sink + 0.1 * proud - 0.32 * tap + 0.06 * aim + 0.06 * bask
	o.roll = o.roll * calm - 0.06 * lean * drum
	o.look = o.look * calm + 0.5 * spy * keys({ { 0, 0 }, { 0.14, 1 }, { 0.26, 1 }, { 0.36, -1 }, { 0.5, -1 }, { 0.62, 0 } }, min(t, 0.62)) + 0.2 * proud * sin(t * 4)
	o.tilt = o.tilt * calm + 0.45 * spy * keys({ { 0, 0 }, { 0.14, 1 }, { 0.26, 1 }, { 0.36, -1 }, { 0.5, -1 }, { 0.62, 0 } }, min(t, 0.62))
	o.neck = o.neck * calm - 0.2 * spy - 0.14 * drum + 0.14 * bump - 0.1 * coil + 0.14 * air - 0.3 * sink + 0.22 * proud + 0.2 * aim - 0.75 * tap + 0.18 * bask
	o.nose = o.nose * calm - 0.35 * spy - 0.3 * drum - 0.12 * shake - 0.1 * air - 0.1 * sink + 0.1 * proud - 0.1 * aim - 0.25 * tap + 0.1 * bask
	o.jaw = 0.02 + 0.35 * hill(t, SLAM - 0.04, SLAM + 0.04, SLAM + 0.2, SLAM + 0.4) + 0.25 * bask * max(0, sin(t * 13))
	local open = 0.9 * spy + drum * (0.5 + 0.5 * shake) + 1.2 * max(sink, proud) + 0.5 * air + 0.9 * bask
	fan(o, -0.2 - 0.25 * spy - 0.1 * drum + 0.3 * air - 0.35 * sink - 0.1 * proud + 0.3 * tap, 0.2 + open)
	plumes(o, 0.1 + 0.2 * drum - 0.25 * hill(t, JUMP, JUMP + 0.12, JUMP + 0.2, JUMP + 0.4) + 0.5 * hill(t, JUMP + 0.28, SLAM, SLAM + 0.05, SLAM + 0.5) + 0.25 * bask, 0.1 * lean, 0.08 + 0.2 * max(sink, proud), t * 7, 0.06 + 0.05 * drum)
	local stroke = keys({ { 0, 0.3 }, { JUMP - 0.14, 0.7 }, { JUMP, 0.95 }, { JUMP + 0.2, -0.6 }, { JUMP + 0.34, 0.1 }, { SLAM - 0.16, 0.8 }, { SLAM + 0.16, -0.15 }, { SLAM + 0.4, 0.3 }, { TAP, 0.2 }, { TAP + 0.3, 0.55 }, { LONG, 0.2 } }, t)
	local wide = min(1, 0.16 * spy + 0.34 * drum + 0.06 * shake + 0.7 * coil * (1 - air) + 0.95 * max(air, hill(t, SLAM - 0.3, SLAM - 0.2, SLAM + 0.06, SLAM + 0.46)) + 0.4 * proud + 0.16 * tap + 0.5 * bask)
	both(o, spread(beat(stroke), wide))
	for _, key in { "L", "R" } do
		local side = if key == "L" then 1 else -1
		if air > 0.1 and t < SLAM - 0.02 then
			local u = (t - JUMP) / (SLAM - JUMP)
			paw(o, key, V3(0, 1.8 * fly + keys({ { 0, 0 }, { 0.2, -0.3 }, { 0.5, 0.15 }, { 0.8, -0.1 }, { 1, 0 } }, u), keys({ { 0, 0.05 }, { 0.2, 0.3 }, { 0.55, 0 }, { 1, -0.15 } }, u) + 0.06 * side), keys({ { 0, 0.2 }, { 0.2, 0.9 }, { 0.5, 0.5 }, { 0.85, -0.1 }, { 1, 0 } }, u))
		elseif up[key] > 0.02 then
			local h: number = up[key]
			paw(o, key, V3(0.05, 0.6 * h, 0.02 * h), 0.5 * h)
		end
	end
end
Bird.trick = { long = LONG, sound = 0.03, event = "call" }

Bird.HOP = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.5, life = 0.5, speed = 13, spread = 24, gravity = 60 } :: Make.Burst
local HOP: Make.Burst = Bird.HOP
local PUFF: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 1.2, life = 0.55, speed = 13, spread = 22, smoke = true, gravity = 6, drag = 1.5 }
local CHIP: Make.Burst = { color = Color3.fromHex("C9F2FF"), color2 = Color3.fromHex("49E6F5"), size = 0.36, life = 0.8, speed = 12, spread = 80, gravity = 34 }
local GLINT: Make.Burst = { color = Color3.fromHex("E9FDFF"), color2 = Color3.fromHex("49E6F5"), size = 0.3, life = 0.9, speed = 3, spread = 180, glow = 1, gravity = -2 }
local function wash(at: CFrame, far: number, count: number, each: number, o: Make.Burst)
	for a = 0, count - 1 do
		local way = (a + 0.37) / count * TAU
		Fx.burst(at * CF(sin(way) * far, 0.3, cos(way) * far) * A(0, way, 0) * A(1.25, 0, 0), each, o)
	end
end

-- Осколок веера: лезвие с острым концом и самоцветом, как перо её хохолка. Собирается один раз на зверя.
local GONE = CF(0, -300, 0)
type Shard = { parts: { BasePart }, rest: { CFrame }, long: number }
local ICE, EDGE, GEM = Color3.fromHex("9ADCF7"), Color3.fromHex("DDF6FF"), Color3.fromHex("3BF0E6")
local function shards(b: any): { Shard }
	local list: { Shard }? = b.shards
	if list then
		return list
	end
	local made: { Shard } = {}
	for n = 1, #SHARDS do
		local long = if n == 1 then 11.6 elseif n <= 3 then 11 elseif n <= 5 then 9.8 else 8.2 -- выше хохолка и шире крыльев: видно из-за её спины
		local wide = 2.1
		local parts, rest = {}, {}
		local function add(size: Vector3, at: CFrame, color: Color3, material: Enum.Material?, wedge: boolean?)
			local part: BasePart = if wedge then Make.wedge(size, GONE, color, b.rig.model.Parent :: Instance) else Make.part(size, GONE, color, b.rig.model.Parent :: Instance, material)
			part.CastShadow = false
			table.insert(parts, part)
			table.insert(rest, at)
		end
		-- Черешок, лезвие, которое к верху шире, острый конец; самоцвет там же, где у её пера.
		local neck, blade, point = long * 0.42, long * 0.38, long * 0.2
		add(V3(0.34, neck, wide * 0.34), CF(0, neck / 2, 0) * A(0, pi / 2, 0), ICE)
		add(V3(0.42, blade, wide * 0.5), CF(0, neck + blade / 2, 0) * A(0, pi / 2, 0), ICE)
		for side = -1, 1, 2 do
			local turn = A(0, -side * pi / 2, 0)
			add(V3(0.36, blade, wide * 0.25), CF(side * wide * 0.375, neck + blade / 2, 0) * turn * A(pi, pi, 0), EDGE, nil, true)
			add(V3(0.36, point, wide / 2), CF(side * wide / 4, neck + blade + point / 2, 0) * turn, EDGE, nil, true)
		end
		add(V3(0.62, 0.95, 0.95), CF(0, neck + blade * 0.86, 0) * A(0, pi / 2, 0) * A(pi / 4, 0, 0), GEM, Enum.Material.Neon)
		made[n] = { parts = parts, rest = rest, long = long }
	end
	b.shards = made
	b.rig.model.Destroying:Once(function()
		for _, shard in made do
			for _, part in shard.parts do
				part:Destroy()
			end
		end
	end)
	return made
end
local function plant(shard: Shard, at: CFrame?)
	for n, part in shard.parts do
		part.CFrame = if at then at * shard.rest[n] else GONE
	end
end

function Bird.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local bump = 0
	for _, hit in BEATS do
		local at = hit[1] :: number
		bump += hill(t, at - 0.01, at + 0.05, at + 0.06, at + 0.15)
	end
	local peer = hill(t, 0.06, 0.2, 0.42, 0.58)
	local duck = hill(t, 1.5, JUMP - 0.08, JUMP, JUMP + 0.12)
	local fly = hill(t, JUMP + 0.02, JUMP + 0.16, SLAM - 0.12, SLAM)
	local jolt = hill(t, SLAM - 0.01, SLAM + 0.09, SLAM + 0.14, SLAM + 0.42)
	local wow = hill(t, SLAM + 0.3, SLAM + 0.5, TAP - 0.3, TAP - 0.1)
	local lead = hill(t, TAP - 0.1, TAP + 0.08, TAP + 0.62, TAP + 0.86) -- дирижирует: руки идут от середины в стороны вместе с нотами
	local sweep = ease((t - TAP) / 0.62)
	s.back += V3(0.28 * peer + 0.12 * bump + 0.34 * duck - 0.16 * fly + 0.4 * jolt - 0.14 * wow - 0.1 * lead, 0.25 * peer * sin(t * 9), 0.05 * wow * sin(t * 7))
	s.look += V3(0.5 * peer * sin(t * 8), -0.3 * peer + 0.12 * wow + 0.08 * lead - 0.1 * jolt, 0.12 * wow * sin(t * 7))
	local wing = V3(1.1, 0.75, -0.3)
	local gasp = V3(0.55, 0.9, -0.75)
	local baton = V3(0.25 + 0.85 * sweep, 0.95 - 0.35 * sweep + 0.18 * sin(t * 24) * (1 - sweep), -1.1 + 0.55 * sweep)
	s.lh = s.lh:Lerp(wing, fly):Lerp(gasp, wow):Lerp(baton, lead)
	s.rh = s.rh:Lerp(wing, fly):Lerp(gasp, wow):Lerp(baton, lead)
	local free = max(fly, wow, lead)
	hands.lh, hands.rh = { free = free }, { free = free }
	Saddle.rest(one, s, 0.2 * hill(t, JUMP + 0.14, JUMP + 0.3, JUMP + 0.36, SLAM) + 0.1 * bump)
	-- Веер.
	local list = shards(b)
	local heart = base * CF(0, 0, -6.6)
	for n, shard in list do
		local late = 0.035 * math.floor(n / 2)
		local rise = t - SLAM - 0.03 - late
		local done = TAP + 0.02 + 0.085 * (n - 1)
		if rise <= 0 or t > done or t < 0.1 then
			plant(shard, nil)
		else
			-- Выскочил выше, чем надо, осел и звенит.
			local x = min(1, rise / 0.15)
			local out = (1 - (1 - x) ^ 3) + 0.12 * sin(min(rise, 0.5) * 22) * exp(-rise * 9)
			local ring = 0.03 * sin(t * 60 + n) * hill(t, TAP - 0.01, TAP, done, done + 0.1)
			plant(shard, heart * A(-0.12, 0, 0) * A(0, 0, -SHARDS[n] * (0.55 + 0.45 * x) + ring) * CF(0, 0.4 - shard.long * (1 - out), 0.07 * n))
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
	for j, hit in BEATS do
		on(hit[1] :: number, function()
			local foot = base * CF(if hit[2] == "L" then -0.85 else 0.85, 0.15, -0.5)
			wash(foot, 0.5, 5, 2, HOP)
			tools.hear(foot.Position, "snow_hit", 1.25 + 0.06 * j, 0.5)
			tools.hear(foot.Position, "tok", 0.75 + 0.08 * j, 0.45)
		end)
	end
	on(JUMP, function()
		wash(base, 1.4, 8, 3, PUFF)
		tools.hear(base.Position, "jump", 0.9, 0.7)
	end)
	on(SLAM, function()
		wash(base, 1.6, 12, 4, HOP)
		wash(base, 1.2, 8, 3, PUFF)
		tools.hear(base.Position, "land", 0.9, 1)
		if one.own then
			Fx.shake(0.5)
		end
	end)
	on(SLAM + 0.05, function()
		for a = -3, 3 do
			Fx.burst(heart * CF(a * 0.5, 0.2, 0) * A(0, 0, -0.25 * a), 3, HOP)
		end
		tools.hear(heart.Position, "ice", 1, 0.9)
	end)
	for j = 1, #SHARDS do
		on(TAP + 0.02 + 0.085 * (j - 1), function()
			local shard = list[j]
			local at = heart * A(-0.12, 0, 0) * A(0, 0, -SHARDS[j]) * CF(0, shard.long * 0.55, 0)
			Fx.burst(at * CF(0, 1.6, 0), 10, CHIP)
			Fx.burst(at * CF(0, -1.6, 0), 6, CHIP)
			Fx.burst(at * CF(0, 2.4, 0), 5, GLINT)
			tools.hear(at.Position, "glass", 0.8 * 2 ^ (({ 0, 2, 4, 7, 9, 12, 16 })[j] / 12), 0.5)
		end)
	end
end

function Bird.footfall(b: any, name: string, at: Vector3, _: number, tools: any)
	local fast = b.info.speed / Bird.run
	if fast > 0.3 then
		local side = if name == "LegR" then 1 else -1
		Fx.burst(CF(at) * A(0, b.yaw, 0) * CF(0, 0.2, 0.3) * A(0.8, 0, -0.4 * side), math.ceil(3 + 5 * fast), HOP)
		tools.hear(at, "snow_kick", 1.35, 0.08 + 0.12 * fast)
	else
		tools.hear(at, "tok", 0.9, 0.1)
	end
end
function Bird.thud(one: any, power: number, tools: any)
	wash(one.at, 1.4, 8, 3, PUFF)
	tools.hear(one.at.Position, "land", 1.2, 0.35 * power)
end
return Bird :: Kit.Look
