--!strict
-- Феникс. Артист: подсаживает крылом, как рукой, и ждёт оваций. Бежит над самым снегом, толкаясь по очереди лапами, и каждый толчок поддерживает взмахом.
-- Главный миг: обнимает седока крыльями, под перьями разгорается жар, и оба вылупляются заново, столбом искр в небо.
-- Числа в мерках модели (assets/models/phoenix.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Saddle = require(script.Parent.Saddle)
local Sound = require(script.Parent.Parent.Sound)
local Stance = require(script.Parent.Parent.Stance)
local Wings = require(script.Parent.Wings)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local mix, put, both = Wings.mix, Wings.put, Wings.both
local TAU = pi * 2

local TAIL = { 1.25, 0.42, 0.22 }
local LAST = { 1.9, 0.5, 0.1 } -- крайние перья висят ниже всех: на торможении их заносило под снег
local PLUME = { 0.95, 0.36, 0.5 }
local AIR = 0.14 -- доля круга, что стоит одна лапа: остальное время обе в воздухе
local Phoenix: any = {
	height = 13, run = 36, nose = 5, zoom = 23, bounce = 15, start = 0.64, turn = 0.95, spring = 1.15, room = 11, bye = true, fidget = true, print = 1, track = "claw", settle = 0.24, tread = 0.22, toe = 0.6, touch = 0.05,
	glide = { fall = 10, flap = 36, over = 14 },
	hinge = V3(0, 4.4, 0.6), rake = 0.42, seat = V3(0, 6.5, 1.8), grip = { V3(0.72, 7.55, -0.75), V3(0.72, 7.5, -0.6) }, reins = true, upright = true, strut = 0.3, fold = 0.5, wide = 2.6, hang = V3(1.25, -0.95, -0.85), bow = 0.5, close = 0.8,
	pad = { { -0.3, 6.99, 0.20, 1.00 }, { 0, 7.00, 0.20, 1.00 }, { 0.3, 6.99, 0.20, 1.00 }, { -0.3, 6.80, 0.50, 1.00 }, { 0, 6.90, 0.50, 1.00 }, { 0.3, 6.80, 0.50, 1.00 }, { -0.3, 6.63, 0.80, 1.00 }, { 0, 6.73, 0.80, 1.00 }, { 0.3, 6.63, 0.80, 1.00 }, { -0.3, 6.52, 1.10, 1.00 }, { 0, 6.53, 1.10, 1.00 }, { 0.3, 6.52, 1.10, 1.00 }, { -0.3, 6.36, 1.40, 1.00 }, { 0, 6.30, 1.40, 1.00 }, { 0.3, 6.36, 1.40, 1.00 }, { -0.3, 5.83, 1.70, 0.00 }, { 0, 5.88, 1.70, 0.00 }, { 0.3, 5.83, 1.70, 0.00 }, { -0.3, 5.65, 2.00, 0.00 }, { 0, 5.72, 2.00, 0.00 }, { 0.3, 5.65, 2.00, 0.00 }, { -0.3, 5.54, 2.30, 0.00 }, { 0, 5.54, 2.30, 0.00 }, { 0.3, 5.54, 2.30, 0.00 }, { -0.3, 5.45, 2.60, 0.00 }, { 0, 5.48, 2.60, 0.00 }, { 0.3, 5.45, 2.60, 0.00 } },
	push = 1.5,
	legs = { LegBL = { tip = 2.23, heel = 0.63 }, LegBR = { tip = 2.23, heel = 0.63 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.7 + 0.085 * v end, duty = 0.62, high = { B = 0.8 }, curl = { B = 0.8 }, off = { LegBL = 0, LegBR = 0.5 }, hit = 0.3 } },
		{ name = "skim", gait = { from = 11, rate = function(v) return 1.2 + 0.022 * v end, duty = AIR, high = { B = 0.9 }, curl = { B = 0.9 }, off = { LegBL = 0, LegBR = 0.5 }, hit = 0.55 } },
	},
	stride = {
		skim = { B = { roll0 = 0.01, flat = 0.3, from = 0.45, sl = 0.1, ext = 0.975, swing = { { -0.1, V3(0.8, -2.23, 1.94) }, { 0, V3(1, -1.94, 2.31) }, { 0.16, V3(1.35, -1.56, 1.71) }, { 0.34, V3(1.2, -1.37, 0.82) }, { 0.48, V3(0.6, -1.28, 0.18) }, { 0.6, V3(0.05, -1.49, -0.48) }, { 0.78, V3(-0.1, -2.01, -1.27) }, { 0.92, V3(-0.02, -2.41, -1.34) }, { 1, V3(0.01, -2.65, -1.04) }, { 1.1, V3(0.01, -2.76, -0.45) } } } },
	},
	lay = { { "Tail", "Tail2", 0.4 }, { "Tail2" }, { "TailAL1", "TailAL2", 0.3 }, { "TailAL2" }, { "TailAR1", "TailAR2", 0.3 }, { "TailAR2" }, { "TailBL1", "TailBL2", 0.3 }, { "TailBL2" }, { "TailBR1", "TailBR2", 0.3 }, { "TailBR2" }, { "TailCL1", "TailCL2", 0.3 }, { "TailCL2" }, { "TailCR1", "TailCR2", 0.3 }, { "TailCR2" } }, -- перья ложатся на снег, а не уходят в него
	soft = { Tail = TAIL, Tail2 = PLUME, TailAL1 = TAIL, TailAR1 = TAIL, TailBL1 = TAIL, TailBR1 = TAIL, TailCL1 = TAIL, TailCR1 = TAIL, TailAL2 = PLUME, TailAR2 = PLUME, TailBL2 = PLUME, TailBR2 = PLUME, TailCL2 = LAST, TailCR2 = LAST },
	poses = {},
}
local P = Phoenix.poses

---------------------------------------------------------------------------
-- Крылья и хвост
---------------------------------------------------------------------------
type Wing = Wings.Wing
local HOME: Wing = { V3(-0.76, 0.39, 0.53), V3(-0.14, -0.88, 0.45), V3(-0.48, 0.79, -0.39), V3(-0.85, -0.3, 0.43), V3(-0.56, 0.75, 0.35), V3(-0.8, -0.61, 0.02) }
local FOLD: Wing = { V3(-0.5, 0.2, 0.85), V3(-0.25, -0.95, 0), V3(-0.3, 0.5, 0.8), V3(-0.5, -0.85, 0.2), V3(-0.12, -0.1, 0.98), V3(-0.35, -0.93, 0) }
local RUN: Wing = { V3(-0.52, 0.28, 0.8), V3(-0.2, -0.85, 0.4), V3(-0.3, 0.3, 0.9), V3(-0.4, -0.85, 0.3), V3(-0.06, 0.02, 0.98), V3(-0.45, -0.85, 0.1) }
local FLAT: Wing = { V3(-0.9, 0.25, 0.3), V3(0, -0.3, 0.95), V3(-0.95, 0.1, -0.25), V3(-0.1, -0.1, 1), V3(-0.95, 0.1, 0.25), V3(-0.2, -0.1, 0.97) }
local HIGH: Wing = { V3(-0.7, 0.68, 0.2), V3(-0.3, -0.3, 0.9), V3(-0.72, 0.66, -0.2), V3(-0.45, -0.2, 0.87), V3(-0.6, 0.78, 0.15), V3(-0.55, -0.25, 0.8) }
local DOWN: Wing = { V3(-0.9, -0.2, 0.3), V3(0, -0.3, 0.95), V3(-0.85, -0.5, -0.25), V3(-0.1, -0.1, 1), V3(-0.75, -0.65, 0.1), V3(-0.3, 0, 0.95) }
local HUG: Wing = { V3(-0.8, -0.3, -0.5), V3(0.1, -0.9, 0.1), V3(-0.72, -0.4, 0.55), V3(0.2, -0.85, 0.35), V3(0.42, -0.06, 0.9), V3(0.15, -0.95, 0.1) } -- обнял стоящего рядом: кисть за его спиной
local HOIST: Wing = { V3(-0.62, 0.72, 0.2), V3(0.2, -0.8, 0.5), V3(-0.5, 0.45, 0.74), V3(0.3, -0.8, 0.45), V3(0.62, 0.05, 0.75), V3(0.35, -0.9, 0.1) } -- поднял
local SHELL: Wing = { V3(-0.62, 0.74, 0.28), V3(-0.45, -0.88, 0), V3(-0.12, 0.45, 0.88), V3(-0.45, -0.85, 0.1), V3(0.55, -0.05, 0.83), V3(-0.25, -0.95, 0.1) } -- занавесью вокруг седока
local NEST: Wing = { V3(-0.9, 0.02, 0.4), V3(-0.1, -0.4, 0.9), V3(-0.6, -0.12, 0.78), V3(-0.3, -0.75, 0.5), V3(0, 0.02, 1), V3(-0.55, -0.75, 0.1) } -- край гнезда: крыло с той стороны, откуда смотрит игрок, не закрывает седока
local PLAN = Wings.plan(HOME, FOLD)
local function beat(v: number): Wing
	return Wings.beat(HIGH, FLAT, DOWN, v)
end
function Phoenix.finish(o: any, b: any, dt: number)
	Wings.solve(PLAN, o, b, dt)
	local side = clamp((o.look or 0) + b.spin[1] * 0.16, -0.6, 0.6)
	o.Neck2 = V3((o.neck2 or 0), 0.3 * side, 0)
end
-- Хвост: семь перьев, шлейф за спиной. rise: куда смотрит начало, tip: куда концы, fan раскрывает веер, sway качает. Зовётся после pitch.
local PLUMES = { { "Tail", "Tail2" }, { "TailA", "TailA" }, { "TailB", "TailB" }, { "TailC", "TailC" } }
local AT: { { Vector3 } } = { { V3(0, 0.22, 0.97), V3(0, 0.93, 0.37) }, { V3(-0.37, 0.11, 0.92), V3(-0.35, 0.85, 0.4) }, { V3(-0.64, -0.1, 0.76), V3(-0.7, 0.59, 0.4) }, { V3(-0.79, -0.4, 0.47), V3(-0.93, 0.21, 0.31) } }
local function tail(o: Kit.Pose, rise: number, tip: number, fan: number, sway: number, t: number)
	for i, q in PLUMES do
		local k = i - 1
		local out, drop = (0.1 + 0.34 * fan) * k, (0.07 + 0.1 * fan) * k
		for side = -1, if k == 0 then -1 else 1, 2 do
			local late = t - 0.3 * k
			local yaw1, yaw2 = sway * sin(late), 1.3 * sway * sin(late - 1.1)
			local a = Wings.way(rise - drop + 0.3 * sway * sin(1.3 * late), out + yaw1 * -side)
			local b = Wings.way(tip - 1.2 * drop + 0.5 * sway * sin(1.3 * late - 1), out * (0.75 + 0.5 * fan) + yaw2 * -side)
			local right = side > 0
			local letter = if k == 0 then "" else if right then "R" else "L"
			Wings.feather(o, q[1] .. letter .. (if k == 0 then "" else "1"), if k == 0 then q[2] else q[2] .. letter .. "2", right, AT[i], a, b)
		end
	end
end
-- Лапа в воздухе: v это место от своего в покое по отвесу, curl: носок вниз.
local FOOT = V3(0, -4.3, 0.2)
local function paw(o: Kit.Pose, key: string, pitch: number, v: Vector3, curl: number)
	o["f" .. key] = 1
	o[key] = A(-pitch, 0, 0) * (FOOT + v) - FOOT
	o["c" .. key] = pitch + curl
end

---------------------------------------------------------------------------
-- Стоит, идёт, бежит, летит
---------------------------------------------------------------------------
-- Стоит гордо: шея змеёй, медленно поворачивает профиль, перебирает хвостом, раз в несколько секунд отряхивает крылья.
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local breath, lean = sin(t * 1.5), sin(t * 0.57)
	o.x, o.y, o.roll = 0.14 * lean, -0.18 + 0.05 * breath, -0.02 * lean
	o.pitch = -0.33 + 0.015 * sin(t * 0.7)
	o.swell = 0.05 * (1 + breath)
	local glance = clamp(1.6 * sin(t * 0.41 + 1), -1, 1) * 0.55 + 0.22 * sin(t * 1.07)
	o.neck = 0.1 + 0.05 * breath + 0.06 * sin(t * 0.47)
	o.neck2 = 0.1 - 0.05 * sin(t * 0.9)
	o.nose, o.look, o.tilt = -0.02 + 0.08 * sin(t * 0.63 + 1), glance, 0.16 * sin(t * 0.71) - 0.12 * glance
	o.jaw = 0.03 + 0.15 * max(0, sin(t * 0.8)) ^ 8
	local shrug = max(0, sin(t * 0.55)) ^ 14
	both(o, mix(FOLD, FLAT, 0.03 + 0.02 * breath + 0.26 * shrug))
	tail(o, -0.3 + 0.2 * shrug, -0.12 + 0.2 * shrug, 0.12 + 0.4 * shrug, 0.07, t * 1.1)
end
-- Шаг: вышагивает, как на сцене. Голова стоит в воздухе и догоняет тело толчком, по разу на шаг.
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.05 + 0.13 * wave(p, 0.5, 2)
	o.pitch, o.roll = -0.36 + 0.025 * wave(p, 0.12, 2), 0.06 * wave(p, 0.3)
	o.x, o.yaw = -0.24 * wave(p, 0.3), 0.07 * wave(p, 0.05)
	local nod = wave(p, 0.18, 2)
	o.neck, o.neck2, o.nose = 0.08 - 0.13 * nod, 0.12 + 0.16 * nod, -0.02 - 0.03 * nod
	o.look, o.tilt = -0.08 * wave(p, 0.1), -0.05 * wave(p, 0.32)
	o.BL, o.BR = V3(-0.25, 0, 0), V3(-0.25, 0, 0)
	o.jaw = 0.03
	put(o, -1, mix(FOLD, FLAT, 0.05 + 0.04 * wave(p, 0.3)))
	put(o, 1, mix(FOLD, FLAT, 0.05 - 0.04 * wave(p, 0.3)))
	tail(o, -0.26, -0.1, 0.08, 0.12, TAU * p)
	local _ = i
end
-- Бег: летит над самым снегом. Лапы толкаются по очереди, на каждый толчок крылья подгребают и тут же прижимаются.
function P.skim(o: Kit.Pose, p: number, i: Kit.Info)
	-- Разбег перед взлётом: крылья бьют широко, раз на два толчка, тело каждый раз отрывается и приходит на одну лапу.
	local on = clamp((i.speed - 9) / 20, 0, 1)
	local dash = clamp(i.accel / 36, 0, 1)
	local hop = Wings.bound(p, AIR, 0.72, 0.52) * (0.35 + 0.65 * on)
	o.y, o.fall = hop + 0.02 * on, max(0, hop) -- fall: настолько тело ещё опустится к касанию
	o.pitch, o.roll = -0.5 - 0.1 * on + 0.05 * wave(p, 0.16) + 0.03 * wave(p, 0.3, 2), 0.04 * wave(p, 0.15)
	o.x, o.yaw = -0.12 * wave(p, 0.1), 0.04 * wave(p, 0.02)
	o.neck, o.neck2, o.nose = -0.12 - 0.06 * wave(p, 0.3, 2), 0.16 + 0.07 * wave(p, 0.38, 2), -0.06
	o.tilt = -0.04 * wave(p, 0.14)
	o.BL, o.BR = V3(-0.35, 0, 0.1), V3(-0.35, 0, 0.1)
	o.jaw = 0.06
	both(o, Wings.row(RUN, HIGH, FLAT, DOWN, p + 0.04, 0.95, 0.5 + 0.25 * dash, 0.24 + 0.2 * dash))
	tail(o, -0.1 + 0.09 * wave(p, 0.5), -0.02 + 0.15 * wave(p, 0.64), 0.02 + 0.1 * dash, 0.07, TAU * p)
end
local TRAIL = { { 0, V3(0, -0.6, 0.9) }, { 0.15, V3(0, -0.5, 1.8) }, { 0.36, V3(0, 0.5, 2.1) }, { 0.7, V3(0, 1.0, 1.5) }, { 1.5, V3(0, 0.9, 1.7) } }
local HEAVE = { { 0, -0.22 }, { 0.1, -0.1 }, { 0.28, 0.25 }, { 0.5, 0.06 }, { 0.78, -0.08 }, { 1.1, 0 } }
local STROKE = { { 0, 0.95 }, { 0.03, 0.85 }, { 0.16, -0.85 }, { 0.25, -1 }, { 0.54, 0.1 }, { 0.74, 0.3 }, { 1, 0.14 } }
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local f = i.own.flap or 0.8
	local fall = clamp(-i.vy / 5.5, 0, 1)
	local near = if i.up <= 0 and f > 0.3 then 1 else ease((3.6 - i.up) / 2.8) * fall
	local rise = 1 - ease((f - 0.18) / 0.3)
	local v = keys(STROKE, min(f, 1)) + 0.07 * sin(i.t * 3.1) * ease(f - 0.6)
	v = v * (1 - near) + near * (0.5 + 0.45 * sin(i.t * 14))
	o.pitch = -0.78 + 0.25 * rise + 0.36 * near
	o.y = (keys(HEAVE, min(f, 1.1)) :: number) * (1 - near)
	o.roll = 0.04 * sin(i.t * 2.3)
	both(o, mix(RUN, beat(v), 0.4 + 0.6 * ease(f / 0.1)))
	o.neck, o.neck2, o.nose = 0.08 + 0.1 * near - 0.1 * rise, 0.14, -0.05 + 0.1 * rise - 0.15 * near
	o.jaw = 0.05 + 0.2 * rise
	local open = ease((4.5 - i.up) / 2.4) * fall
	if i.up <= 0 and f > 0.3 then
		open = 1
	end
	for _, key in { "BL", "BR" } do
		local late = if key == "BL" then 0 else 0.09
		local u = max(0, f - late)
		local hang: Vector3 = keys(TRAIL, min(u, 1.5)) + V3(0, 0.12 * sin(i.t * 3.1 + late * 9), 0.2 * sin(i.t * 2.3 + late * 12)) * ease((u - 0.7) / 0.4)
		local low = V3(0, 0.15 - min(0.8, 1.1 * max(0, i.up)), -0.7 + 4 * late)
		paw(o, key, o.pitch :: number, hang:Lerp(low, open), 1.0 * (1 - open) - 0.25 * open * clamp(i.up / 1.5, 0, 1))
	end
	tail(o, -0.15 - 0.1 * near - 0.2 * rise, 0.05 + 0.15 * near - 0.45 * rise, 0.1 + 0.55 * near, 0.06, i.t * 2.2)
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	P.idle(o, p, i)
	o.y -= 0.8
	o.pitch -= 0.14
	o.neck -= 0.12
	o.look, o.tilt = 0.3 * o.look, 0.3 * o.tilt -- смотрит, куда садится и куда прыгать, а не по сторонам
	both(o, mix(FOLD, beat(0.5), 0.5))
end

---------------------------------------------------------------------------
-- Посадка: крыло вместо руки
---------------------------------------------------------------------------
local HOLD, TOSS, SAT = 0.36, 0.86, 1.22 -- крыло за спиной, подбросило, сел
-- own.lift: 0 крыло обняло, 1 подняло; own.back: вернулось.
function P.hug(o: Kit.Pose, p: number, i: Kit.Info)
	local own = i.own
	local side, lift = own.side or -1, own.lift or 0
	P.idle(o, p, i)
	local low = (own.low or 0) :: number
	o.y = o.y * (1 - low) + (-1.5 + 0.6 * lift) * low
	o.pitch += -0.08 * low + 0.1 * lift
	o.roll = o.roll * (1 - low) + side * (0.1 - 0.05 * lift) * low
	o.look, o.tilt = o.look * (1 - low) - 0.75 * side * low, o.tilt * (1 - low) - 0.18 * side * low
	o.neck -= 0.1 * low
	o.BL, o.BR = V3(0.35, 0, 0) * low, V3(0.35, 0, 0) * low
	put(o, side, mix(mix(FOLD, mix(HUG, HOIST, lift), own.hand or 0), beat(0.3), own.fling or 0))
	put(o, -side, mix(FOLD, FLAT, 0.1 + 0.22 * low + 0.1 * lift))
	tail(o, -0.2 + 0.2 * lift, -0.05 + 0.25 * lift, 0.12 + 0.35 * lift, 0.06, i.t * 1.4)
end
-- Точка на кости крыла, как если бы оно было левым: посадку и сход пишем для левого бока. along: сколько вдоль кисти.
local function at(b: any, side: number, i: number, along: number): Vector3
	local p = (Wings.bone(b, side, i) * CF(V3(0.56 * side, 0.75, 0.35) * along * b.s)).Position
	return V3(-side * p.X, p.Y, p.Z)
end
function Phoenix.enter(one: any, _: CFrame)
	one.gap = max(one.gap, 1.35)
end
Phoenix.board = { view = 1.1, long = 1.5, root = 0.3, free = 1.05, sat = SAT, weight = 5, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side = one.side
	own.low = hill(t, 0, 0.3, 0.92, 1.25)
	own.hand = hill(t, 0, HOLD, TOSS + 0.06, TOSS + 0.4)
	own.lift = ease((t - HOLD - 0.06) / (TOSS - HOLD - 0.06))
	own.fling = hill(t, TOSS, TOSS + 0.14, TOSS + 0.16, TOSS + 0.45)
	return if t < 1.4 then "hug" else nil, 0.16
end }
function Phoenix.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local ride = Saddle.sit(one)
	local s = table.clone(ride)
	local o: any = { step = true }
	local z0 = Phoenix.seat.Z * b.s
	local start = V3(-(Phoenix.wide + 1.05), 0, z0)
	local sit = ride.hip * k + V3(0, st, 0)
	local stand = start + V3(-0.25 * ease((t - 0.1) / 0.3), st - 0.35 * hill(t, 0.12, 0.34, 0.4, 0.55), 0)
	local swing = at(b, one.side, 3, 1.5) + V3(0, 0.75, 0)
	local rise0 = swing.Y - st -- крыло приходит ниже таза: сперва подхватывает, потом поднимает
	swing = V3(swing.X, st + (rise0 + (rise0 * rise0 + 0.5) ^ 0.5) / 2, swing.Z)
	local on = ease((t - HOLD) / 0.18)
	local hip = stand:Lerp(swing, on)
	local v = clamp((t - TOSS) / (SAT - TOSS), 0, 1)
	if v > 0 then
		local from: Vector3 = one.tossAt or swing
		one.tossAt = from
		hip = from:Lerp(sit, v * (1.5 - 0.5 * v)) + V3(0, 1.3 * 4 * v * (1 - v) * (1 - 0.55 * v), 0)
	else
		one.tossAt = nil
	end
	local turn = ease((t - TOSS + 0.1) / 0.36)
	local yaw = -pi / 2 * (1 - turn)
	local settle = ease((t - SAT + 0.06) / 0.28)
	local rise = hill(t, HOLD, 0.55, TOSS, TOSS + 0.2)
	s.hip = (hip - V3(0, st, 0)) / k
	s.lean = V3(-0.22 * rise + 0.12 * hill(t, TOSS, TOSS + 0.12, TOSS + 0.2, SAT), yaw, 0):Lerp(ride.lean, settle)
	s.back = V3(0.1 * hill(t, 0, 0.2, 0.3, 0.5) + 0.2 * rise + 0.35 * hill(t, SAT - 0.02, SAT + 0.08, SAT + 0.1, SAT + 0.3), 0, 0.06 * rise):Lerp(ride.back, ease((t - SAT - 0.08) / 0.25))
	s.look = V3(yaw + 0.5 * hill(t, 0.05, 0.25, 0.5, 0.8), 0.25 * hill(t, 0, 0.2, 0.3, 0.5) - 0.2 * rise, 0):Lerp(ride.look, settle)
	for side = -1, 1, 2 do
		local any: any = s
		local key, toe = if side < 0 then "lf" else "rf", if side < 0 then "lt" else "rt"
		local to = (ride :: any)[key]
		local goal = V3(to.X * side, to.Y, to.Z) * k
		local home = start + V3(0, 0, 0.42 * side * k) -- лицом к зверю: правая рука в сторону хвоста
		local late = if side > 0 then 0.05 else 0
		-- Повисли под сиденьем и качнулись вперёд.
		local kick = 0.35 * sin(clamp((t - 0.5) / 0.4, 0, 1) * pi)
		local hang = hip + V3(0.75 + kick, -1.55 + 0.45 * kick, 0.42 * side) * k
		local p = home:Lerp(hang, ease((t - 0.46 - late) / 0.18))
		if v > 0 then -- правая нога перемахивает через спину
			local u = clamp(v * 1.05 - late, 0, 1)
			local over = V3(0.55 * side, if side > 0 then 0.15 else -1.1, if side > 0 then 0.9 else -0.2) * k + hip
			p = hang:Lerp(over, ease(u / 0.45)):Lerp(goal, ease((u - 0.42) / 0.58))
		end
		any[key] = V3(p.X * side, p.Y, p.Z) / k
		any[toe] = V3(-yaw * side, 0.5 * hill(t, 0.5, 0.65, SAT - 0.2, SAT), 0):Lerp((ride :: any)[toe], ease((v - 0.5) / 0.5))
	end
	-- Левая рука лежит на крыле, правая тянется к шее и первой хватается.
	local wrist = at(b, one.side, 3, 0) + V3(0.1, 0.3, 0)
	local lay = hill(t, 0.14, 0.32, TOSS - 0.04, TOSS + 0.08)
	local fling = hill(t, TOSS - 0.04, TOSS + 0.1, SAT - 0.16, SAT)
	s.lh = V3(0.5, -1.0, -0.7):Lerp(V3(0.95, 0.7, -0.2), fling)
	s.rh = V3(0.55, -0.9, -0.8):Lerp(V3(0.95, 0.85, -0.2), fling)
	local grabL, grabR = ease((t - SAT + 0.06) / 0.16), ease((t - SAT + 0.14) / 0.16)
	o.lh = if grabL > 0 then { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = grabL } else { at = wrist, n = V3(0, 1, 0), w = lay }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = grabR }
	local base: CFrame = one.goal
	if t > HOLD and not one.hits.hold then
		one.hits.hold = true
		tools.hear(base.Position, "rustle", 1, 0.5)
	end
	if t > TOSS - 0.05 and not one.hits.toss then
		one.hits.toss = true
		Phoenix.sparks(base * CF(swing * V3(-one.side, 1, 1)), 16)
		tools.hear(base.Position, "bo_fly", 1.45, 0.6)
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход: ухватился за сгиб крыла, как за перекладину, и крыло опустило его на снег
---------------------------------------------------------------------------
local OFFJ, FEET = 0.26, 0.82
Phoenix.leave = { long = 1.2, off = 0.4, feet = FEET, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side = one.side
	own.ease = ease((t - 0.1) / 0.24)
	own.down = ease((t - 0.36) / (FEET - 0.36))
	own.free = ease((t - FEET - 0.06) / 0.25)
	return "lower", if t < 0.25 then 0.26 else 0.14
end }
local HELD: Wing = { V3(-0.45, 0.85, 0.25), V3(0.3, 0, 0.95), V3(-0.55, 0.2, 0.8), V3(0.5, 0.15, 0.85), V3(-0.8, 0.35, 0.5), V3(-0.2, 0.5, 0.85) } -- сгиб над плечом седока
local LAID: Wing = { V3(-0.9, 0.3, 0.3), V3(0, 0.1, 0.95), V3(-0.85, -0.2, 0.45), V3(0.3, 0.3, 0.9), V3(-0.85, 0.3, 0.45), V3(-0.2, 0.5, 0.85) } -- опустил
function P.lower(o: Kit.Pose, p: number, i: Kit.Info)
	local own = i.own
	local side, up, down, free = own.side or -1, own.ease or 0, own.down or 0, own.free or 0
	P.idle(o, p, i)
	o.y -= 0.5 * up * (1 - free)
	o.roll += 0.1 * side * up * (1 - free)
	o.look = o.look * (1 - up) - 0.7 * side * up
	put(o, side, mix(mix(FOLD, mix(HELD, LAID, down), up), FOLD, free))
	put(o, -side, mix(FOLD, FLAT, 0.3 * up * (1 - free)))
	tail(o, -0.28 + 0.15 * up * (1 - free), -0.1 + 0.15 * up, 0.12 + 0.3 * up * (1 - free), 0.07, i.t * 1.2)
end
local SPOT = 6.4
function Phoenix.spot(one: any): CFrame
	return CF(min(SPOT, (one.free or 99) - 1) * one.side, 0, Phoenix.seat.Z * one.body.s) * A(0, -one.side * pi / 2, 0)
end
function Phoenix.slide(one: any, t: number): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local side = one.side
	local X = -min(SPOT, (one.free or 99) - 1)
	local ride = Saddle.sit(one)
	local s = table.clone(ride)
	local sit = ride.hip * k + V3(0, st, 0)
	local bar = at(b, side, 3, 0) -- сгиб крыла, за который держится
	local reach = ease((t - 0.04) / 0.16)
	local off = ease((t - 0.2) / 0.24)
	local sway = clamp((t - 0.3) / (FEET - 0.3), 0, 1)
	local hung = bar + V3(0.1 - 0.5 * sin(sway * pi), -2.35 - 0.1 * sin(sway * pi), 0.15) * k
	if t > FEET - 0.05 then
		one.letAt = one.letAt or hung
	else
		one.letAt = nil
	end
	local let: Vector3 = one.letAt or hung
	local touch = V3(max(let.X - 0.35, X), 0, let.Z)
	local free = ease((t - FEET + 0.11) / 0.22)
	local hip = sit:Lerp(hung, off) + V3(0, 0.55 * hill(t, 0.06, 0.22, 0.26, 0.46), 0)
	hip = hip:Lerp(V3(touch.X, st - 0.15, touch.Z), free)
	local low = st - 0.15 - hip.Y -- высокий достаёт до снега раньше, чем крыло опустится
	hip += V3(0, (low + (low * low + 0.9) ^ 0.5 - 0.1) / 2 * off * (1 - free), 0)
	local squat = hill(t, FEET - 0.02, FEET + 0.08, FEET + 0.11, FEET + 0.34)
	local out = ease((t - FEET - 0.04) / 0.3)
	local z0 = Phoenix.seat.Z * b.s
	hip = hip:Lerp(V3(X, st, z0), out) + V3(0, -0.45 * squat * k, 0)
	local yaw: number = pi / 2 * ease((t - 0.16) / 0.34)
	local air = hill(t, 0.26, 0.42, FEET - 0.1, FEET + 0.03)
	s.hip = (hip - V3(0, st, 0)) / k
	s.lean = V3(-0.25 * air * cos(sway * pi) + 0.2 * squat, yaw, 0):Lerp(ride.lean, 1 - ease(t / 0.2))
	s.back = V3(-0.14 * reach * (1 - free) + 0.28 * squat, 0, 0):Lerp(ride.back, 1 - ease(t / 0.18))
	s.look = V3(yaw - 0.7 * reach * (1 - ease((t - 0.3) / 0.2)), 0.45 * reach * (1 - ease((t - 0.4) / 0.2)) - 0.35 * hill(t, 0.5, 0.65, FEET, FEET + 0.15) + 0.05, 0):Lerp(ride.look, 1 - ease(t / 0.16))
	for w = -1, 1, 2 do
		local from = (ride :: any)[if w < 0 then "lf" else "rf"]
		local p = V3(from.X * w, from.Y, from.Z) * k
		if w > 0 then -- правая нога перемахивает через шею
			p = p:Lerp(V3(0.1, hip.Y + 0.3, hip.Z - 1.35 * k), hill(t, 0.06, 0.22, 0.26, 0.44))
		end
		local tuck = hill(t, 0.3, 0.46, 0.56, 0.74)
		local hang = hip + V3(-0.25 - 0.75 * tuck - (if w > 0 then 0.25 else 0) * tuck, -1.85 + 0.6 * tuck, -0.4 * w) * k
		p = p:Lerp(hang, ease((t - (if w < 0 then 0.18 else 0.26)) / 0.18))
		local plant = V3(touch.X - (if w < 0 then 0.25 else -0.15), 0, touch.Z - 0.45 * w * k)
		p = p:Lerp(plant, ease((t - FEET + (if w < 0 then 0.1 else 0.07)) / 0.1))
		local done = V3(X, 0, z0 - 0.5 * w * k)
		local a = clamp((t - (if w < 0 then FEET + 0.19 else FEET + 0.06)) / 0.18, 0, 1)
		p = p:Lerp(done, ease(a)) + V3(0, 0.35 * sin(pi * a), 0)
		local any: any = s
		any[if w < 0 then "lf" else "rf"] = V3(p.X * w, p.Y, p.Z) / k
		any[if w < 0 then "lt" else "rt"] = V3(-yaw * w, 0.5 * air * (1 - tuck) + 0.5 * sin(pi * a), 0):Lerp((ride :: any)[if w < 0 then "lt" else "rt"], 1 - ease(t / 0.2))
	end
	local hold = 1 - ease((t - FEET + 0.02) / 0.1)
	local drop = ease((t - FEET) / 0.28)
	s.lh = s.lh:Lerp(V3(0.35, 1.9, -0.3), reach):Lerp(V3(0.4, -1.4, -0.25), drop)
	s.rh = s.rh:Lerp(V3(0.35, 1.9, -0.3), ease((t - 0.14) / 0.14)):Lerp(V3(0.4, -1.4, -0.25), drop)
	local o: any = { step = true }
	local grip = ease((t - 0.14) / 0.1)
	o.lh = if grip > 0 then { at = bar + V3(0, 0, 0.45) * k, n = V3(0, 1, 0), w = grip * hold } else { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = 1 - ease(t / 0.08) }
	local second = ease((t - 0.26) / 0.1)
	o.rh = if second > 0 then { at = bar + V3(0, 0, -0.45) * k, n = V3(0, 1, 0), w = second * hold } else { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = 1 - ease((t - 0.12) / 0.1) }
	return s, o
end

---------------------------------------------------------------------------
-- Трюк: скорлупа из крыльев и вылупление
---------------------------------------------------------------------------
local LONG = 4.7
local SHUT, BURST, DOWNT = 0.72, 2.15, 3.2 -- крылья сомкнулись, вспышка, снова на снегу
local function pulse(t: number): number -- сердце под перьями бьётся всё чаще
	local sum = 0
	for _, at in { 0.95, 1.38, 1.7, 1.94 } do
		sum += hill(t, at - 0.05, at + 0.03, at + 0.05, at + 0.22)
	end
	return sum
end
-- Взлетает лапами, дальше держится на взмахах: вниз крылья идут, пока тело подбрасывает, вверх, пока оно проседает.
local SOAR = { { -0.02, 0 }, { 0.1, 0.3 }, { 0.24, 0.86 }, { 0.38, 1 }, { 0.48, 0.94 }, { 0.6, 1 }, { 0.72, 0.99 }, { 0.88, 0.64 }, { 1, 0.17 }, { 1.05, 0 } }
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	P.idle(o, p, i)
	local curl = hill(t, 0.05, SHUT, BURST - 0.16, BURST + 0.1)
	local beatH = pulse(t) * curl
	local wind = hill(t, BURST - 0.3, BURST - 0.08, BURST - 0.02, BURST + 0.08)
	local fly: number = keys(SOAR, clamp(t - BURST, -0.02, 1.05))
	local cry = hill(t, BURST, BURST + 0.1, BURST + 0.5, BURST + 0.8)
	local sink = hill(t, DOWNT - 0.06, DOWNT + 0.1, DOWNT + 0.14, DOWNT + 0.5)
	local bow = hill(t, 3.62, 3.86, 4.15, 4.5) -- поклон
	local calm = 1 - hill(t, 0, 0.3, LONG - 0.7, LONG - 0.2)
	o.x, o.look, o.tilt = o.x * calm, o.look * calm, o.tilt * calm
	o.y += -1.15 * curl - 0.25 * wind + 0.14 * beatH + 2.6 * fly - 0.75 * sink - 0.3 * bow
	o.pitch += 0.1 * curl + 0.28 * fly - 0.1 * sink - 0.2 * bow
	o.swell += 0.3 * beatH + 0.3 * cry
	o.neck += -0.5 * curl + 0.3 * cry - 0.1 * sink - 0.35 * bow
	o.neck2 = (o.neck2 :: number) * calm - 0.55 * curl + 0.1 * cry - 0.25 * bow
	o.nose += -0.75 * curl + 0.55 * cry - 0.3 * bow
	o.jaw = 0.03 + 0.75 * cry
	o.tilt += 0.2 * bow * sin(t * 9)
	local hatch = curl * ease((t - 0.8) / 1.2) -- скорлупа качается всё сильнее
	o.roll += 0.1 * hatch * sin(t * 8.5)
	o.yaw = 0.09 * hatch * sin(t * 6.1 + 1)
	o.x += 0.12 * hatch * sin(t * 8.5 - 0.4)
	local stroke = keys({ { BURST - 0.1, 0.9 }, { BURST + 0.05, 1 }, { BURST + 0.2, -0.75 }, { BURST + 0.25, -0.8 }, { BURST + 0.42, 0.85 }, { BURST + 0.58, -0.55 }, { BURST + 0.76, 0.6 }, { BURST + 0.94, -0.35 }, { DOWNT + 0.15, 0.1 }, { LONG, 0.1 } }, max(t, BURST - 0.1))
	local wide = hill(t, BURST - 0.06, BURST + 0.06, DOWNT, DOWNT + 0.45)
	for side = -1, 1, 2 do
		local near = side == (i.own.view or 0)
		local egg = if near then NEST else SHELL
		local w = mix(FOLD, egg, curl)
		w = mix(w, mix(egg, if near then FLAT else HIGH, 0.3), 0.5 * beatH + 0.06 * hatch * (1 + sin(t * 31)))
		put(o, side, mix(mix(w, beat(stroke), wide), FLAT, 0.55 * bow))
	end
	if fly > 0.03 and t < DOWNT - 0.02 then
		for _, key in { "BL", "BR" } do
			local late = if key == "BL" then 0 else 0.5
			paw(o, key, o.pitch :: number, V3(0, 0.15 - 0.25 * fly, (1 + late) * fly), 0.8 * fly)
		end
	end
	local show = max(fly, 0.8 * bow)
	tail(o, -0.28 + 0.1 * curl + 0.3 * show, -0.12 + 0.2 * curl + 0.45 * show, 0.12 + 0.85 * show, 0.07, i.t * 1.4)
	i.own.soar = 1.6 * fly
end
Phoenix.trick = { long = LONG, sound = (BURST - 0.02) / LONG, event = "call" }

local FIRE, GOLD, PALE, ASH = Color3.fromHex("FF7A2E"), Color3.fromHex("FFD95E"), Color3.fromHex("FFF3C4"), Color3.fromHex("6E6A78")
local EMBER: Make.Burst = { color = GOLD, color2 = FIRE, size = 0.5, life = 1.1, speed = 10, spread = 70, glow = 1, gravity = 8, drag = 0.8 }
local DRIFT: Make.Burst = { color = GOLD, color2 = FIRE, size = 0.34, life = 1.3, speed = 3, spread = 180, glow = 1, gravity = -3 }
local BLAZE: Make.Burst = { color = PALE, color2 = FIRE, size = 1.3, life = 0.75, speed = 30, spread = 26, glow = 1, gravity = -6, drag = 1.2 }
local SOOT: Make.Burst = { color = ASH, color2 = Color3.fromHex("A39DAE"), size = 0.5, life = 1.6, speed = 6, spread = 70, gravity = 7, drag = 1 }
local PUFF: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 1.2, life = 0.55, speed = 13, spread = 22, smoke = true, gravity = 6, drag = 1.5 }
local HOP: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.45, life = 0.45, speed = 11, spread = 18, gravity = 60 }
local function wash(at: CFrame, far: number, count: number, each: number, o: Make.Burst)
	for a = 0, count - 1 do
		local way = (a + 0.37) / count * TAU
		Fx.burst(at * CF(sin(way) * far, 0.3, cos(way) * far) * A(0, way, 0) * A(1.25, 0, 0), each, o)
	end
end
function Phoenix.sparks(at: CFrame, count: number)
	Fx.burst(at, count, EMBER)
end

-- Уголёк, который седок держит в ладонях: с каждым ударом сердца он больше, а свет от него просвечивает между перьев.
local function heat(b: any, power: number, at: CFrame)
	local hot = b.hot
	if not hot then
		if power <= 0 then
			return
		end
		local ball = Make.part(Vector3.one, CF(0, -300, 0), GOLD, Rig.root, Enum.Material.Neon, Enum.PartType.Ball)
		ball.CastShadow, ball.Name = false, "ember"
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Shadows, light.Brightness = Color3.fromHex("FFA640"), 30, false, 0
		light.Parent = ball
		hot = { ball = ball, light = light }
		b.hot = hot
		b.rig.model.Destroying:Once(function()
			ball:Destroy()
		end)
	end
	local ball: BasePart = hot.ball
	if power <= 0.01 then
		ball.CFrame, ball.Transparency, hot.light.Brightness = CF(0, -300, 0), 1, 0
		return
	end
	ball.Size = Vector3.one * (0.3 + 1.15 * power)
	ball.CFrame = at
	ball.Color = FIRE:Lerp(PALE, clamp(power, 0, 1))
	ball.Transparency = 0.45 - 0.2 * clamp(power, 0, 1)
	hot.light.Brightness = 3.5 * power
end
function Phoenix.stunt(one: any, u: number, s: Stance.Spec, hands: any, dt: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local look = hill(t, 0.05, 0.3, 0.55, 0.8) -- что это за шатёр
	local duck = hill(t, 0.45, 0.75, BURST - 0.08, BURST + 0.02)
	local throb = pulse(t)
	local joy = hill(t, BURST, BURST + 0.14, BURST + 0.75, DOWNT - 0.02)
	local land = hill(t, DOWNT - 0.03, DOWNT + 0.09, DOWNT + 0.12, DOWNT + 0.45)
	local brush = hill(t, 3.45, 3.62, 4.2, 4.5) -- стряхивает искры с плеча
	s.back += V3(-0.14 * look + 0.3 * duck - 0.06 * throb * duck - 0.3 * joy + 0.3 * land - 0.05 * brush, 0.25 * look * sin(t * 7) - 0.25 * brush, 0.05 * duck * sin(t * 23) * throb)
	s.look += V3(0.7 * look * sin(t * 7) - 0.55 * brush, 0.55 * look - 0.25 * duck + 0.5 * joy - 0.2 * brush, 0.14 * duck * sin(t * 5))
	local sway = sin(t * 13)
	s.lh = s.lh:Lerp(V3(0.12, -0.2 + 0.08 * throb, -0.95), duck):Lerp(V3(0.85 + 0.12 * sway, 1.6, -0.15), joy):Lerp(V3(-0.05, 0.1 + 0.16 * sin(t * 16), -0.65), brush)
	s.rh = s.rh:Lerp(V3(0.12, -0.2 + 0.08 * throb, -0.95), duck):Lerp(V3(0.85 - 0.12 * sway, 1.6, -0.15), joy)
	hands.lh, hands.rh = { free = max(duck, joy, brush) }, { free = max(duck, joy) }
	s.hip += V3(0, (0.45 * hill(t, BURST + 0.34, BURST + 0.55, BURST + 0.66, BURST + 0.95) + 0.1 * land) / one.doll.k, 0) -- на спину его уже положил Saddle.sit
	heat(b, hill(t, 0.55, 0.9, BURST - 0.06, BURST + 0.16) * (0.45 + 0.35 * ease((t - 0.9) / 1.2) + 0.35 * throb), base * CF(Kit.seat(b).Position + V3(0, 1.0 + 0.5 * duck * (one.doll.k :: number), -1.15) + V3(0, 7 * ease((t - BURST) / 0.3), 0)))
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
	on(0.2, function()
		tools.hear(base.Position, "rustle", 0.8, 0.7)
	end)
	for k, at in { 0.95, 1.38, 1.7, 1.94 } do
		on(at, function() -- удар сердца: пепел сыплется, искры лезут между перьев
			Kit.hit(b, (1.5 + 0.6 * k) * b.s)
			for side = -1, 1, 2 do
				Fx.burst(base * CF(1.5 * side, 5 + 0.3 * k, 1) * A(0, 0, -0.9 * side), 3 + k, DRIFT)
				Fx.burst(base * CF(1.2 * side, 4, 0.5), 2, SOOT)
			end
			tools.hear(base.Position, "tok", 0.45 + 0.1 * k, 0.5 + 0.1 * k)
		end)
	end
	on(BURST, function()
		local top = base * CF(0, 5, 1)
		Fx.burst(top, 26, BLAZE)
		Fx.burst(top, 22, EMBER)
		wash(base * CF(0, 4, 0), 2.5, 12, 3, EMBER)
		wash(base, 3, 12, 4, PUFF)
		wash(base, 2.4, 9, 3, HOP)
		tools.hear(base.Position, "fire", 1.15, 1)
		if one.own then
			Fx.shake(0.45)
		end
	end)
	on(BURST + 0.34, function()
		wash(base, 2.6, 9, 3, PUFF)
		tools.hear(base.Position, "bo_fly", 1.2, 0.7)
	end)
	on(BURST + 0.76, function()
		wash(base, 2.2, 8, 2, PUFF)
		tools.hear(base.Position, "bo_fly", 1.3, 0.5)
	end)
	on(DOWNT, function()
		Kit.hit(b, 6 * b.s)
		wash(base, 2, 9, 3, HOP)
		tools.hear(base.Position, "bo_fall", 1.5, 0.5)
	end)
	if t > BURST and t < DOWNT + 0.5 then -- перья роняют искры
		b.shed = (b.shed or 0) + dt
		if b.shed > 0.06 then
			b.shed = 0
			for side = -1, 1, 2 do
				Fx.burst(base * Wings.bone(b, side, 3) * CF(0, 1 + 2 * math.random(), 0), 2, DRIFT)
			end
		end
	end
end

function Phoenix.footfall(b: any, name: string, at: Vector3, _: number, tools: any)
	local fast = b.info.speed / Phoenix.run
	if fast > 0.35 then
		local side = if name == "LegBR" then 1 else -1
		local from = CF(at) * A(0, b.yaw, 0)
		Fx.burst(from * CF(0, 0.2, 0.4) * A(0.7, 0, -0.5 * side), math.ceil(3 + 4 * fast), HOP)
		Fx.burst(from * CF(0, 0.3, 0.6) * A(0.9, 0, 0), 2, DRIFT)
		tools.hear(at, "rustle", 1.5, 0.05 + 0.1 * fast)
	end
end
function Phoenix.flap(one: any, tools: any)
	local base: CFrame = one.at
	local down = CF(base.X, base.Y - one.up, base.Z) * base.Rotation
	local power = clamp(1.2 - one.up / 12, 0.25, 1)
	wash(down, 2.4, 9, math.ceil(3 * power), PUFF)
	for side = -1, 1, 2 do
		Fx.burst(base * CF(3.5 * side, 4, 1), 6, DRIFT)
	end
	tools.hear(base.Position, "bo_fly", 1.35, 0.7)
	Sound.voice(one.body.rig.id, "effort", base.Position, 0.4)
end
function Phoenix.thud(one: any, power: number, tools: any)
	wash(one.at, 1.8, 8, 3, PUFF)
	tools.hear(one.at.Position, "bo_fall", 1.6, 0.3 * power)
end

---------------------------------------------------------------------------
-- Уход: поклонился, взлетел винтом и рассыпался искрами
---------------------------------------------------------------------------
function P.fly(o: Kit.Pose, _: number, i: Kit.Info)
	local p = i.own.beat or 0
	local v = cos(TAU * p)
	o.pitch = -0.3 + 0.04 * v
	o.y = -0.4 * cos(TAU * (p - 0.12))
	both(o, beat(0.15 + 0.85 * v))
	o.neck, o.neck2, o.nose, o.look = 0.05, 0.1, 0.05, i.own.glance or 0
	o.jaw = 0.05 + 0.5 * (i.own.cry or 0)
	paw(o, "BL", o.pitch :: number, V3(0, 0.5, 1.5), 1)
	paw(o, "BR", o.pitch :: number, V3(0, 0.3, 1.8), 1)
	tail(o, -0.5, -0.35, 0.3, 0.08, i.t * 2.2)
end
function Phoenix.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = q.body
	local own = b.own
	local go = q.t - 0.55
	if go < 0 then
		-- Крыло доезжает на место, даже если сход оборвали: разгоняется и встаёт плавно.
		local free: number = own.free or 0
		q.pace = min((q.pace or 0) + 32 * dt, 9 * (1 - free) + 0.4)
		own.side, own.free = q.side, min(1, free + q.pace * dt)
		return q.at, if q.t > 0.36 then "land" else "lower", 0.18
	end
	if not q.flew then
		q.flew = true
		q.floor = q.at.Y
		own.beat = 0
		wash(q.at, 2.6, 10, 4, PUFF)
		wash(q.at, 2, 8, 3, EMBER)
		tools.hear(q.at.Position, "bo_fly", 1.2, 0.9)
		Sound.voice(b.rig.id, "call", q.at.Position, 0.8)
	end
	own.beat = (own.beat + dt * (2.6 - 0.8 * ease(go / 1.2))) % 1
	own.cry, own.glance = hill(go, 0.1, 0.25, 0.6, 0.8), -0.5 * q.side * (1 - ease(go / 0.8))
	q.v = min(20, q.v + 16 * dt)
	q.rise = min(26, (q.rise or 9) + 15 * dt)
	local curve = Kit.veer(q, dt, 2, go / 0.5) + 2.2 * q.side * -1 * ease((go - 0.5) / 0.5)
	q.at = q.at * A(0, curve * dt, 0) * CF(0, 0, -q.v * dt) + V3(0, q.rise * dt, 0)
	b.shed = (b.shed or 0) + dt
	if b.shed > 0.05 then
		b.shed = 0
		Fx.burst(q.at * CF(0, 3, 3), 3, DRIFT)
	end
	local gone = go > 1.75
	if gone then
		local at = q.at * CF(0, 4, 0)
		Fx.burst(at, 30, BLAZE)
		Fx.burst(at, 30, EMBER)
		Fx.burst(at, 20, DRIFT)
		tools.hear(at.Position, "fire", 1.5, 0.6)
	end
	return q.at * A(0.25 * ease(go / 0.6), 0, 0.3 * ease((go - 0.3) / 0.6) * -q.side), "fly", 0.3, gone
end

local _ = abs, exp
return Phoenix :: Kit.Look
