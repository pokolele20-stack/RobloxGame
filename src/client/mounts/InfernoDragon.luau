--!strict
-- Огненный дракон. Слетает с неба, бьёт крыльями о снег и кладёт левое крыло трапом: игрок взбегает по нему и садится за шею.
-- Бежит на двух ногах, как большая птица, крылья подрабатывают на каждом шаге. Прыжок это взмах, дальше он планирует; второе нажатие в воздухе это ещё один взмах (Mount.fall, поле glide).
-- Трюк: набирает воздуха, выдыхает огонь в небо; всадник закрывается рукой, снег вокруг подтаивает и потом схватывается.
-- Числа в мерках модели (assets/models/inferno_dragon.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Wings = require(script.Parent.Wings)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Saddle = require(script.Parent.Saddle)
local Sound = require(script.Parent.Parent.Sound)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp, rad = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp, math.rad
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local AIR = 0.25 -- доля круга, что стоит одна лапа: остальное время обе в воздухе
local Dragon: any = {
	height = 12, run = 36, nose = 13.5, zoom = 21, bounce = 14, start = 0, turn = 0.8, spring = 1.15, room = 13, off = 9.6, bye = true, fidget = true, print = 1.1, settle = 0.26, tread = 0.26, quick = 0.19, toe = 1.1, touch = 0.05,
	glide = { fall = 12, flap = 36, over = 14 }, -- как быстро спускается, как сильно толкает второй взмах, выше чего от места толчка не поднимется
	hinge = V3(0, 6.5, 1.8), rake = 0.64, seat = V3(0, 11.6, 1.32), grip = { V3(0.8, 12.4, 0.05), V3(0.8, 12.32, 0.22) }, upright = true, strut = 0.2, thick = { 1.3, 1.1, 1 }, wide = 3, hang = V3(1.75, -1.1, -0.75), bow = 0.1, stoop = -0.1,
	pad = { { 0.45, 11.25, 1, 1 }, { -0.45, 11.25, 1, 1 }, { 0.45, 10.7, 1.35, 1 }, { -0.45, 10.7, 1.35, 1 }, { 0.45, 12.39, 0.00, 1 }, { 0.75, 12.33, 0.00, 1 }, { -0.45, 12.39, 0.00, 1 }, { -0.75, 12.33, 0.00, 1 }, { 0.45, 12.30, 0.30, 1 }, { 0.75, 12.32, 0.30, 1 }, { -0.45, 12.30, 0.30, 1 }, { -0.75, 12.32, 0.30, 1 }, { 0.45, 11.65, 0.60, 1 }, { 0.75, 11.66, 0.60, 1 }, { -0.45, 11.65, 0.60, 1 }, { -0.75, 11.66, 0.60, 1 }, { 0.45, 10.57, 0.90, 1 }, { 0.75, 10.51, 0.90, 1 }, { -0.45, 10.57, 0.90, 1 }, { -0.75, 10.51, 0.90, 1 }, { 0.45, 10.10, 1.20, 1 }, { 0.75, 9.96, 1.20, 1 }, { -0.45, 10.10, 1.20, 1 }, { -0.75, 9.96, 1.20, 1 }, { 0.45, 9.78, 1.50, 1 }, { 0.75, 9.61, 1.50, 1 }, { -0.45, 9.78, 1.50, 1 }, { -0.75, 9.61, 1.50, 1 }, { 0.45, 9.33, 1.80, 1 }, { 0.75, 9.17, 1.80, 1 }, { -0.45, 9.33, 1.80, 1 }, { -0.75, 9.17, 1.80, 1 }, { 0.45, 8.70, 2.10, 1 }, { 0.75, 8.42, 2.10, 1 }, { -0.45, 8.70, 2.10, 1 }, { -0.75, 8.42, 2.10, 1 } },
	push = 2.4,
	legs = { LegBL = { tip = 6.05, heel = 1.25 }, LegBR = { tip = 6.05, heel = 1.25 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.35 + 0.045 * v end, duty = 0.62, high = { B = 1.6 }, curl = { B = 0.7 }, off = { LegBL = 0, LegBR = 0.5 }, hit = 0.5 } },
		{ name = "stride", gait = { from = 12, rate = function(v) return 1 + 0.0165 * v end, duty = AIR, high = { B = 1.1 }, curl = { B = 0.7 }, off = { LegBL = 0, LegBR = 0.5 }, hit = 0.9 } },
	},
	stride = {
		stride = { B = { roll0 = 0.01, flat = 0.3, from = 0.45, sl = 0.1, ext = 0.975, swing = { { -0.1, V3(0.15, -4.6, 3.6) }, { 0, V3(0.25, -4.2, 4) }, { 0.14, V3(0.42, -3, 3.3) }, { 0.34, V3(0.46, -2.6, 1.6) }, { 0.48, V3(0.35, -2.8, 0.3) }, { 0.6, V3(0.08, -3.1, -1.1) }, { 0.78, V3(-0.1, -3.9, -2.5) }, { 0.92, V3(-0.02, -4.6, -2.6) }, { 1, V3(0.01, -5, -2.1) }, { 1.1, V3(0.01, -5.1, -1) } } } },
	},
	lay = { { "Tail", "Tail2", 0.7 }, { "Tail2", "Tail3", 0.7 }, { "Tail3", "Tail4", 0.7 }, { "Tail4" } }, -- хвост ложится на снег, а не уходит в него
	soft = { Tail = { 1.2, 0.45, 0.2 }, Tail2 = { 1.4, 0.4, 0.3 }, Tail3 = { 1.7, 0.35, 0.4 }, Tail4 = { 2, 0.32, 0.45 } },
	poses = {},
}
local P = Dragon.poses

---------------------------------------------------------------------------
-- Крылья. Поза говорит, куда смотрят плечо, предплечье и два края перепонки (в осях зверя, левое крыло); повороты костей считает finish.
---------------------------------------------------------------------------
type Wing = { Vector3 }
local FOLD: Wing = { V3(-1.2, 1.5, 4.5), V3(-0.6, 5.9, 2.6), V3(-0.05, 0.62, 0.8), V3(0, -0.8, 0.6) } -- прижаты вдоль спины, ребром к камере: сзади видно дорогу
local LOW: Wing = { V3(-1.4, 1.6, 4.5), V3(-0.9, 5.8, 3), V3(-0.08, 0.5, 0.86), V3(0, -0.72, 0.7) } -- на бегу: вытянуты назад
local MID: Wing = { V3(-4.5, 0.8, 1.5), V3(-6.2, 1.2, -4), V3(-0.97, 0.1, 0.15), V3(-0.1, -0.05, 1) }
local UP: Wing = { V3(-3.5, 3.5, 1), V3(-4.5, 5.5, -3), V3(-0.6, 0.8, 0.1), V3(-0.45, 0, 0.9) }
local DOWN: Wing = { V3(-4.6, -1.2, 1), V3(-6.5, -2.5, -3), V3(-0.8, -0.6, 0), V3(-0.1, -0.3, 0.95) }
local RAMP: Wing = { V3(-4.2, -2.2, 0.3), V3(-6.6, -3.3, -0.6), V3(-0.86, -0.02, 0.5), V3(0.35, 0.02, 0.94) }
local function mix(a: Wing, b: Wing, u: number): Wing
	local out = {}
	for i = 1, 4 do
		out[i] = a[i]:Lerp(b[i], u)
	end
	return out
end
local function beat(v: number): Wing -- 1 вверху, 0 ровно, -1 внизу
	return if v > 0 then mix(MID, UP, v) else mix(MID, DOWN, -v)
end
-- Взмах на разбеге, как Wings.row: плечо ведёт, дальше всё позже, вверх крыло идёт сложенным.
local LATE = { 0, 0.05, 0.09, 0.11 }
local function row(p: number, size: number, open: number, shut: number): Wing
	local out = {}
	for i = 1, 4 do
		local q = (p - LATE[i]) % 1
		local fall = if q < 0.4 then sin(pi * q / 0.4) else -sin(pi * (q - 0.4) / 0.6)
		out[i] = LOW[i]:Lerp(beat(size * Wings.stroke(q))[i], shut + (open - shut) * (0.5 + 0.5 * fall))
	end
	return out
end
local PART = { "Arm", "Fore", "Lead", "Low" }
local function wing(o: Kit.Pose, side: number, w: Wing)
	for i, name in PART do
		o[(if side < 0 then "L" else "R") .. name] = w[i]
	end
end
local function wings(o: Kit.Pose, w: Wing)
	wing(o, -1, w)
	wing(o, 1, w)
end
local ARM, FORE = V3(-3.85, 1, 2.9), V3(-2.2, 6.8, -2.4) -- кости крыла в покое
local function align(a: Vector3, b: Vector3): CFrame
	a, b = a.Unit, b.Unit
	local c = a:Cross(b)
	return if c.Magnitude < 1e-4 then CFrame.identity else CFrame.fromAxisAngle(c.Unit, math.atan2(c.Magnitude, a:Dot(b)))
end
local function basis(lead: Vector3, low: Vector3): CFrame
	lead = lead.Unit
	local n = lead:Cross(low).Unit
	return CFrame.fromMatrix(Vector3.zero, lead, n:Cross(lead), n)
end
local SAIL = basis(V3(-8.9, 9.5, 4), V3(-5, -13.9, 10.8)):Inverse()
local LAG = { 0.012, 0.03, 0.05, 0.065 } -- кончик крыла опаздывает за плечом
local blaze: any = nil
function Dragon.finish(o: any, b: any, dt: number)
	if b.own.high then -- слетает с неба: высоту над снегом знает только приход, по ней лапы встают на снег, а не уходят под него
		b.near, b.info.up = true, b.own.high
	end
	local brake = clamp(-b.info.accel * 0.004, 0, 0.1) -- пламя на шее не лежит на лице седока
	o.neck, o.nose = (o.neck or 0) - 0.1 - brake, (o.nose or 0) + 0.1 + brake
	local spin = clamp(b.spin[1] * 0.16, -0.5, 0.5)
	local side = (o.look or 0) + spin
	o.neck = (o.neck or 0) - 0.32 * min(abs(side), 0.42) * clamp(((o.neck or 0) - 0.1) / 0.08, 0, 1)
	o.look = clamp(side, -0.42, 0.42) - spin -- шея поворачивается не больше чем на 10 градусов: дальше грива ложится на седока
	local back = A((o.pitch or 0) - (o.arch or 0) / 2 + (o.chest or 0), 0, 0)
	b.wing = b.wing or {}
	for _, side in { -1, 1 } do
		local letter = if side < 0 then "L" else "R"
		local w = b.wing[side]
		if not w then
			w = {}
			b.wing[side] = w
		end
		for i, name in PART do
			local to = o[letter .. name] or FOLD[i]
			w[i] = if w[i] then w[i]:Lerp(to, 1 - exp(-dt / LAG[i])) else to
		end
		local r1 = align(ARM, back:Inverse() * w[1])
		local at = back * r1
		local r2 = align(FORE, at:Inverse() * w[2])
		at *= r2
		-- Крыло, которое идёт вниз или лежит трапом, ложится на снег: угол перепонки не проваливается.
		local hand = basis(w[3], w[4]) * SAIL
		local wrist = Kit.bone(b, "Wing" .. letter .. "1").Position.Y / b.s + w[1].Unit.Y * ARM.Magnitude + w[2].Unit.Y * FORE.Magnitude + (b.info.up or 0) / b.s
		if wrist < 15 and b.rig.ground then
			for _ = 1, 4 do
				local deep, arm = 0, Vector3.zero
				for _, q in b.rig.ground.low.WingL3 do
					local v = hand * V3(q[1], q[2], q[3])
					if 0.2 - wrist - v.Y > deep then
						deep, arm = 0.2 - wrist - v.Y, v
					end
				end
				local flat = V3(arm.X, 0, arm.Z)
				if deep <= 0 or flat.Magnitude < 1 then
					break
				end
				hand = CFrame.fromAxisAngle(flat:Cross(Vector3.yAxis).Unit, min(0.5, deep / flat.Magnitude)) * hand
			end
		end
		local r3 = at:Inverse() * hand
		for i, r in { r1, r2, r3 } do
			local x, y, z = r:ToEulerAnglesXYZ()
			o["Wing" .. letter .. i] = V3(x, if side < 0 then y else -y, if side < 0 then z else -z)
		end
	end
	o.Neck2 = V3(0, 0.12 * clamp(side, -1, 1), 0)
	-- Лапы в воздухе висят на пружине: тело рвануло вверх, они отстали и качнулись.
	local vy: number = b.info.vy
	local jerk = clamp(vy - (b.pawV or vy), -60, 60)
	b.pawV = vy
	b.paws = b.paws or {}
	for i, key in { "BL", "BR" } do
		local stiff = 17.5 - 2.5 * i
		local goal = o[key]
		if (o["f" .. key] or 0) > 0.5 and b.state == "air" and goal then
			local q = b.paws[key]
			if not q then
				q = { x = goal, v = Vector3.zero, c = o["c" .. key], cv = 0 }
				b.paws[key] = q
			end
			q.v += V3(0, -0.28 * jerk, 0.16 * jerk)
			local n = max(1, math.ceil(dt / 0.008))
			for _ = 1, n do
				local h = dt / n
				q.v += (stiff * stiff * (goal - q.x) - 2 * 0.55 * stiff * q.v) * h
				q.x += q.v * h
				q.cv += (stiff * stiff * ((o["c" .. key] or 0) - q.c) - 2 * 0.5 * stiff * q.cv) * h
				q.c += q.cv * h
			end
			local loose = clamp(b.info.up / 1.2, 0, 1) -- у самого снега стоит точно
			o[key] = goal:Lerp(q.x, loose)
			o["c" .. key] += (q.c - o["c" .. key]) * loose
		else
			b.paws[key] = nil
		end
	end
	blaze(b, dt)
end

-- Хвост противовесом: корень поднят, веер лежит ровно.
local function tail(o: Kit.Pose, lift: number, fan: number, sway: number, t: number)
	o.Tail = V3(0.55 - lift, 0.7 * sway * sin(t), 0)
	o.Tail2 = V3(0.25 - 0.4 * lift + 0.04 * sin(t * 1.7 - 0.8), sway * sin(t - 0.9), 0)
	o.Tail3 = V3(-0.1 - 0.3 * lift + 0.05 * sin(t * 1.7 - 1.6), 1.2 * sway * sin(t - 1.8), 0)
	o.Tail4 = V3(fan, 1.2 * sway * sin(t - 2.6), 0.5 * sway * sin(t - 2.2))
end
-- Стопа в воздухе: v это место от бедра по отвесу, а не по корпусу, наклонённому на pitch. flat: насколько стопа ровная.
local FOOT = V3(0, -4, 0.5)
local function paw(o: Kit.Pose, key: string, pitch: number, v: Vector3, curl: number)
	o["f" .. key] = 1
	o[key] = A(-pitch, 0, 0) * (FOOT + v) - FOOT
	o["c" .. key] = pitch + curl
end

-- Стоит высоко, как хищная птица: голова водит дозором, крылья то и дело перекладывает, из ноздрей дымок.
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local breath, lean = sin(t * 1.3), sin(t * 0.53)
	o.x, o.y, o.roll = 0.3 * lean, -0.35 + 0.08 * breath, -0.025 * lean
	o.pitch = -0.44 + 0.015 * sin(t * 0.7)
	o.swell = 0.05 * (1 + breath)
	local glance = clamp(1.5 * sin(t * 0.43 + 1), -1, 1) * 0.55 + 0.25 * sin(t * 1.13)
	o.neck = 0.02 + 0.05 * breath + 0.09 * sin(t * 0.47)
	o.nose, o.look, o.tilt = -0.06 + 0.07 * sin(t * 0.63 + 1), glance, 0.12 * sin(t * 0.71) - 0.08 * glance
	o.jaw = 0.04 + 0.12 * max(0, sin(t * 0.9)) ^ 6
	local shrug = max(0, sin(t * 0.61)) ^ 10 -- приподнял крылья и сложил снова
	wings(o, mix(FOLD, MID, 0.03 + 0.02 * breath + 0.2 * shrug))
	tail(o, 0.16, 0.45, 0.24, t * 0.9)
end
local function jolt(p: number): number -- отдача от каждого удара стопы, две за круг: качнуло и успокоилось
	local q = p * 2 % 1
	return exp(-3.4 * q) * sin(TAU * 1.5 * q)
end
-- Шаг: вразвалку, вес переходит с ноги на ногу, голова кивает вперёд на каждый шаг.
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = 0.15 + 0.22 * wave(p, 0.55, 2)
	o.pitch, o.roll = -0.5 + 0.03 * wave(p, 0.12, 2), 0.075 * wave(p, 0.3)
	o.x, o.yaw = -0.5 * wave(p, 0.3), 0.06 * wave(p, 0.05)
	o.neck, o.nose = 0.12 + 0.09 * wave(p, 0.12, 2), -0.1 - 0.05 * wave(p, 0.16, 2)
	o.look, o.tilt = -0.07 * wave(p, 0.1), -0.05 * wave(p, 0.32)
	o.BL, o.BR = V3(-0.3, 0, 1), V3(-0.3, 0, 1)
	o.jaw = 0.05
	wing(o, -1, mix(FOLD, MID, 0.07 + 0.05 * wave(p, 0.3) + 0.05 * jolt(p)))
	wing(o, 1, mix(FOLD, MID, 0.07 - 0.05 * wave(p, 0.3) + 0.05 * jolt(p)))
	tail(o, 0.14, 0.7, 0.24, TAU * p)
	local _ = i
end
-- Бег: спина ложится, ноги мечут длинные шаги, крылья полуоткрыты и подгребают вниз на каждом толчке.
function P.stride(o: Kit.Pose, p: number, i: Kit.Info)
	-- Разбег перед взлётом: широкий взмах на каждый второй толчок, тело отрывается от снега и приходит на одну лапу.
	local on, dash = clamp((i.speed - 10) / 22, 0, 1), clamp(i.accel / 38, 0, 1)
	local hop = Wings.bound(p, AIR, 0.72, 0.6) * (0.35 + 0.65 * on)
	o.y, o.fall = 0.1 + 0.95 * on + hop, max(0, hop)
	o.pitch, o.roll = -0.55 - 0.1 * on + 0.045 * wave(p, 0.16) + 0.03 * wave(p, 0.3, 2), 0.05 * wave(p, 0.15)
	o.x, o.yaw = -0.24 * wave(p, 0.12), 0.05 * wave(p, 0.02)
	o.neck, o.nose = 0.1 - 0.07 * wave(p, 0.32, 2), -0.14 + 0.04 * wave(p, 0.4, 2)
	o.tilt = -0.04 * wave(p, 0.14)
	o.BL, o.BR = V3(-0.7, 0, 0.3), V3(-0.7, 0, 0.3)
	o.jaw = 0.1 + 0.05 * wave(p, 0.4, 2)
	wings(o, row(p + 0.04, 0.95, 0.6 + 0.2 * dash, 0.28 + 0.2 * dash))
	-- Хвост ведёт волну от корня к вееру и бьёт в такт ногам.
	tail(o, 0.1 + 0.1 * wave(p, 0.5, 2), 0.9, 0.27, TAU * p)
end

-- Прыжок: взмах, лёг на крылья, у земли привстал, тормозит крыльями и выносит ноги. own.flap: сколько секунд от взмаха.
local TRAIL = { { 0, V3(0, -1.4, 2.2) }, { 0.15, V3(0, -1.0, 3.8) }, { 0.36, V3(0, 0.8, 4.1) }, { 0.64, V3(0, 2.1, 2.1) }, { 0.95, V3(0, 1.1, 3.1) }, { 1.5, V3(0, 1.6, 2.6) } } -- стопа от своего места: толчок, вытянута назад, подобрана
local DROOP = { { 0, 0.7 }, { 0.15, 1.1 }, { 0.36, 1.3 }, { 0.64, 0.75 }, { 0.95, 1.05 }, { 1.5, 0.9 } }
local HEAVE = { { 0, -0.5 }, { 0.1, -0.25 }, { 0.28, 0.45 }, { 0.5, 0.1 }, { 0.78, -0.15 }, { 1.1, 0 } } -- взмах вниз поднимает тело
local STROKE = { { 0, 0.95 }, { 0.09, 0.7 }, { 0.2, -0.85 }, { 0.3, -1 }, { 0.52, 0.1 }, { 0.72, 0.32 }, { 1, 0.16 } }
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local f = i.own.flap or 0.8
	local fall = clamp(-i.vy / 5.5, 0, 1)
	local near = if i.up <= 0 and f > 0.3 then 1 else ease((4.6 - i.up) / 3.6) * fall -- скоро земля; сел, и поза ещё гаснет: остаётся как была
	local rise = 1 - ease((f - 0.18) / 0.3)
	local sway = sin(i.t * 2.3)
	local v = keys(STROKE, f) + 0.07 * sin(i.t * 3.1) * ease(f - 0.6)
	v = v * (1 - near) + near * (0.55 + 0.45 * sin(i.t * 13))
	o.pitch = -0.84 + 0.2 * rise + 0.34 * near
	o.y = ((keys(HEAVE, min(f, 1.1)) :: number) + 1.1 * clamp((i.speed - 10) / 22, 0, 1) * (1 - ease(f / 0.5))) * (1 - near) -- на бегу тело уже шло вверх
	o.roll = 0.03 * sway
	wings(o, mix(LOW, beat(v), 0.45 + 0.55 * ease(f / 0.1)))
	o.neck, o.nose = 0.1 + 0.12 * near - 0.12 * rise, -0.14 + 0.12 * rise - 0.18 * near
	o.jaw = 0.08 + 0.22 * rise
	-- Ноги живут отдельно от крыльев: после толчка тянутся назад, подбираются под хвост, на ровном крыле покачиваются; к снегу раскрываются вперёд. Отставание даёт пружина в finish.
	local open = ease((6 - i.up) / 3) * fall
	if i.up <= 0 and f > 0.3 then
		open = 1
	end
	for _, key in { "BL", "BR" } do
		local late = if key == "BL" then 0 else 0.09
		local u = max(0, f - late)
		local hang: Vector3 = keys(TRAIL, min(u, 1.5)) + V3(0, 0.3 * sin(i.t * 3.1 + late * 9), 0.45 * sin(i.t * 2.3 + late * 12)) * ease((u - 0.7) / 0.4)
		local mine = ease((open - late * 2.5) / (1 - late * 2.5))
		local low = V3(0, 0.25 - min(1.3, 1.2 * max(0, i.up)), -1.5 + 8 * late - 0.8 * clamp(i.up / 2, 0, 1)) -- тянется к снегу, сколько до него осталось
		paw(o, key, o.pitch :: number, hang:Lerp(low, mine), (keys(DROOP, min(u, 1.5)) :: number) * (1 - mine) - 0.35 * mine * clamp(i.up / 1.5, 0, 1))
	end
	tail(o, 0.3 * near - 0.22 * rise + 0.1, 0.9 + 0.25 * near, 0.07, i.t * 2)
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	P.idle(o, p, i)
	o.y -= 1.3
	o.pitch -= 0.16
	o.neck -= 0.1
	wings(o, mix(FOLD, beat(0.45), 0.55))
	o.BL, o.BR = V3(0.3, 0, 0), V3(0.3, 0, 0)
end
local STOOD = V3(0.5, 0, 0.2) -- где стоят лапы, пока крыло лежит трапом
-- В небе: приход и уход. own.beat: фаза взмаха, own.flare: 1 стоит дыбом на крыльях и тормозит.
function P.fly(o: Kit.Pose, _: number, i: Kit.Info)
	local own = i.own
	local p, flare = own.beat or 0, own.flare or 0
	local v = cos(TAU * p) * (0.6 + 0.4 * flare)
	o.pitch = -0.86 + 0.62 * flare + 0.05 * sin(TAU * p)
	o.y = -0.5 * cos(TAU * (p - 0.12))
	wings(o, beat(v + 0.12))
	o.neck, o.nose, o.look = 0.12 - 0.15 * flare, -0.12 - 0.3 * flare, own.glance or 0
	o.jaw = 0.1 + 0.35 * (own.cry or 0)
	-- Тормозит лапами вперёд, а у снега ставит их туда, где им стоять: тело ещё доезжает, лапы уже на месте.
	local touch = if own.high then 1 - ease(((own.high :: any) - 0.7) / 2.2) else 0
	for _, key in { "BL", "BR" } do
		local late = if key == "BL" then 0 else 0.3
		local down = V3(0, 0.3, -2 + late):Lerp(STOOD - V3(0, 0, own.far or 0), touch)
		paw(o, key, o.pitch :: number, V3(0, 1.4, 3) * (1 - flare) + down * flare, 0.95 * (1 - flare) + 0.25 * flare * (1 - touch))
	end
	tail(o, 0.1 - 0.3 * flare, 0.9 - 0.3 * flare, 0.08, i.t * 2.4)
end
-- Припал и положил крыло на снег. own.side: какое, own.sag: прогнулось под шагом.
function P.ramp(o: Kit.Pose, _: number, i: Kit.Info)
	local side, breath = i.own.side or -1, sin(i.t * 1.5)
	local sag = V3(0, -0.55 * (i.own.sag or 0), 0)
	o.y, o.pitch, o.roll = -2.6 + 0.05 * breath, -0.72, -0.05 * side
	o.BL, o.BR = STOOD, STOOD
	if i.own.high then -- только что с неба: лапы стоят, пока тело садится
		paw(o, "BL", o.pitch :: number, STOOD, 0)
		paw(o, "BR", o.pitch :: number, STOOD, 0)
	end
	o.neck, o.nose, o.look = 0.3, -0.2, (i.own.glance or 0)
	o.jaw = 0.04
	wing(o, side, { RAMP[1] + sag, RAMP[2] - sag * 0.6, RAMP[3], RAMP[4] })
	wing(o, -side, mix(FOLD, MID, 0.12))
	tail(o, 0.06, 0.35, 0.1, i.t * 1.3)
end

---------------------------------------------------------------------------
-- Трюк: огонь в небо
---------------------------------------------------------------------------
local LONG = 4.8
local FIRE, PEAK, OUT, SNAP = 1.05, 1.85, 2.95, 4.05 -- пламя пошло, самое сильное, кончилось, щёлкнул пастью
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	P.idle(o, p, i)
	local breath = hill(t, 0.05, 0.72, 0.86, FIRE) -- тянет воздух, голова уходит к груди
	local cough = hill(t, 0.28, 0.35, 0.37, 0.5) + hill(t, 0.55, 0.62, 0.64, 0.78) -- в горле щёлкает искра
	local fire = hill(t, FIRE - 0.12, FIRE + 0.1, OUT - 0.1, OUT + 0.3)
	local kick = hill(t, FIRE - 0.05, FIRE + 0.06, FIRE + 0.1, FIRE + 0.45)
	local surge = hill(t, PEAK - 0.22, PEAK, PEAK + 0.3, PEAK + 0.7) -- сильнее всего: отдача вжимает голову в плечи
	local shake = hill(t, OUT + 0.25, OUT + 0.36, OUT + 0.62, OUT + 0.85)
	local gape, snap = hill(t, SNAP - 0.34, SNAP - 0.12, SNAP - 0.09, SNAP), hill(t, SNAP - 0.06, SNAP, SNAP + 0.03, SNAP + 0.3)
	local calm = 1 - hill(t, 0, 0.3, LONG - 0.75, LONG - 0.2)
	local roar = fire * (sin(t * 31) * 0.5 + sin(t * 23)) * (1 + 0.8 * surge) -- дрожит от напора
	o.x, o.look, o.tilt = o.x * calm, o.look * calm, o.tilt * calm
	o.y += -0.9 * breath - 1.5 * fire - 0.5 * kick - 0.5 * surge
	o.z = 0.6 * breath + 0.5 * kick + 0.5 * surge
	o.pitch += -0.16 * breath + 0.13 * fire + 0.05 * surge + 0.008 * roar
	o.swell += 0.55 * breath - 0.1 * fire
	o.neck += -0.3 * breath - 0.12 * cough + 0.34 * fire - 0.3 * surge - 0.1 * snap
	o.nose += -0.82 * breath + 0.12 * cough + 0.98 * fire + 0.24 * surge + 0.012 * roar + 0.22 * gape - 0.16 * snap
	o.look += 0.34 * fire * sin((t - FIRE) * 2.5) * (1 - 0.5 * surge) + 0.38 * shake * sin(t * 21)
	o.tilt += 0.22 * shake * sin(t * 21 + 0.8)
	o.jaw = 0.04 + 0.18 * cough + 0.78 * fire + 0.12 * surge + 0.03 * roar + 0.5 * gape
	o.BL, o.BR = V3(0.9, 0, -0.5) * max(breath, fire), V3(0.9, 0, -0.5) * max(breath, fire)
	-- Крылья открываются, пока вдыхает, с огнём бьют вниз и упираются в воздух, потом встряхнулись и сложились.
	local w = mix(FOLD, beat(0.5), 0.75 * breath)
	local wide = max(fire, hill(t, FIRE, OUT, OUT + 0.75, LONG - 0.15))
	wings(o, mix(w, beat(keys({ { FIRE - 0.12, 0.6 }, { FIRE + 0.12, -0.55 }, { FIRE + 0.5, 0.05 }, { PEAK, -0.3 }, { OUT, 0.15 }, { OUT + 0.35, -0.35 }, { OUT + 0.75, 0.1 }, { LONG, 0.2 } }, t) + 0.05 * roar), wide))
	tail(o, 0.16 + 0.14 * breath + 0.12 * fire, 0.45 + 0.2 * fire, 0.24 * calm + 0.1 * fire + 0.12 * shake, i.t * (0.9 + 2 * fire))
end
Dragon.trick = { long = LONG, sound = (FIRE - 0.03) / LONG, event = "roar" }

local FLAME: Make.Burst = { color = Color3.fromHex("FFB01E"), color2 = Color3.fromHex("F2380C"), size = 1.6, life = 0.5, speed = 50, spread = 9, smoke = true, glow = 0.3, gravity = -10 }
local EMBER: Make.Burst = { color = Color3.fromHex("FFE27A"), color2 = Color3.fromHex("FF6A1A"), size = 0.6, life = 1.5, speed = 17, spread = 75, glow = 1, gravity = 34, drag = 0.6 }
local STEAM: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("E8F2FF"), size = 1.8, life = 1.1, speed = 7, spread = 25, smoke = true, gravity = -7 }
local DROP: Make.Burst = { color = Color3.fromHex("CFEBFF"), color2 = Color3.fromHex("8CC8F2"), size = 0.4, life = 0.5, speed = 13, spread = 40, gravity = 60 }
local SMOKE: Make.Burst = { color = Color3.fromHex("8C8794"), color2 = Color3.fromHex("C9C6CF"), size = 1, life = 1.3, speed = 5, spread = 12, smoke = true, gravity = -5 }
local CLOUD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("CFE4F7"), size = 3, life = 0.8, speed = 22, spread = 24, smoke = true, gravity = 8, drag = 1.5 }
local CHUNK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 0.8, life = 0.8, speed = 28, spread = 26, gravity = 75 }
local HOP: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.5, life = 0.45, speed = 11, spread = 16, gravity = 60 }
local PUFF: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 1.4, life = 0.55, speed = 14, spread = 22, smoke = true, gravity = 6, drag = 1.5 }

local function nostril(b: any, side: number): CFrame -- ноздря: струйка вверх и вбок
	return Kit.bone(b, "Head") * CF(V3(0.55 * side, 0.1, -4.1) * b.s) * A(-0.5, 0, -0.5 * side)
end
local function mouth(b: any): CFrame -- пасть и куда она смотрит
	return Kit.bone(b, "Head") * CF(V3(0, -1.5, -3.7) * b.s) * A(-0.12, 0, 0)
end
-- Кольцо снега от крыльев: летит по земле наружу.
local function wash(at: CFrame, far: number, count: number, each: number, o: Make.Burst)
	for a = 0, count - 1 do
		local way = (a + 0.37) / count * TAU
		Fx.burst(at * CF(sin(way) * far, 0.3, cos(way) * far) * A(0, way, 0) * A(1.25, 0, 0), each, o)
	end
end

-- Всё горячее живёт отдельно от позы: b.own.burn, сколько секунд назад пошёл огонь. Лужа тает вширь, потом схватывается; свет и уголь в пасти.
-- Столб: язычки огня рождаются в пасти и летят туда, куда она смотрела в тот миг, поэтому на повороте головы струя изгибается. Внутри белые и жёлтые, снаружи рыжие, к концу шире.
type Tongue = { p: BasePart, core: boolean, at: number, born: CFrame?, was: number, x: number, y: number, k: number }
local CORE, MANTLE = 9, 14
local PALE, GOLD, RUST, COAL = Color3.fromHex("FFF9DC"), Color3.fromHex("FFD23C"), Color3.fromHex("FF8A1E"), Color3.fromHex("FF6A14")
local function tongues(hot: any, m: CFrame, t: number, long: number, dt: number, s: number)
	local surge = hill(t, PEAK - FIRE - 0.22, PEAK - FIRE, PEAK - FIRE + 0.35, PEAK - FIRE + 0.8)
	for _, q: Tongue in hot.jet do
		local life = if q.core then 0.34 else 0.5
		local u = (t / life + q.at) % 1
		if u < q.was then
			q.born = if t < long then m else nil
			q.x, q.y, q.k = math.random() - 0.5, math.random() - 0.5, 0.85 + 0.3 * math.random() + 0.3 * surge
		end
		q.was = u
		local p = q.p
		if not q.born then
			if p.Transparency < 1 then
				p.Transparency, p.CFrame = 1, CF(0, -500, 0)
			end
			continue
		end
		local far = (if q.core then 14 else 21) * (0.85 + 0.3 * surge) * (1 - (1 - u) ^ 1.5)
		local tear = max(0, (u - 0.4) / 0.6) -- оторвался: тоньше, острее, уходит в сторону
		local r = (if q.core then (0.85 + 1.9 * u) * (1 - u ^ 2.4) else (1.4 + 2.6 * u) * (1 - tear ^ 0.8)) * q.k * s / 0.62
		local wide = (0.1 + 0.15 * tear) * far
		local len = (if q.core then 2.4 + 4 * u else 4 + 6.5 * u) * (0.9 + 0.35 * abs(q.x + q.y)) * (1 - 0.6 * tear * tear) * s / 0.62
		p.Size = V3(r, r, max(r, len))
		p.CFrame = (q.born :: CFrame) * CF(q.x * wide, q.y * wide, -far - 0.35 * len) * A((0.12 + 0.35 * tear) * q.y, -(0.12 + 0.35 * tear) * q.x, 0) + V3(0, 2.2 * u * u, 0)
		p.Color = if q.core then PALE:Lerp(GOLD, u) elseif u < 0.5 then GOLD:Lerp(RUST, u * 2) else RUST:Lerp(COAL, u * 2 - 1)
		p.Transparency = if q.core then 0.05 + 0.4 * u else 0.3 + 0.12 * u
	end
end
local WET, DEEP = Color3.fromHex("BFDDF2"), Color3.fromHex("8FBFE3")
local function douse(hot: any)
	for _, list in { hot.pool, hot.jet } do
		for _, q in list do
			q.p:Destroy()
		end
	end
	hot.warm:Destroy()
	hot.coal:Destroy()
end
blaze = function(b: any, dt: number)
	local t = b.own.burn
	if not t then
		return
	end
	t += dt
	b.own.burn = t
	local hot: any = b.hot
	if not hot then
		hot = { drip = 0 }
		b.hot = hot
		local function flat(color: Color3): BasePart
			local p = Make.part(V3(0.1, 1, 1), CF(0, -500, 0), color, Rig.root, nil, Enum.PartType.Cylinder)
			p.CastShadow = false
			return p
		end
		hot.pool = {}
		for k = 1, 2 do -- светлый край и тёмная середина, каждая из нескольких кругов: у лужи неровный берег
			for i = 1, 6 do
				local a = i / 6 * TAU + 0.4 * sin(i * 5.1 + k)
				local out = 0.24 + 0.07 * sin(i * 3.7 + k * 2)
				local r = 0.27 + 0.05 * sin(i * 2.3 + k)
				table.insert(hot.pool, { p = flat(if k == 1 then WET else DEEP), at = V3(sin(a) * out * 1.12, 0, cos(a) * out) * (if k == 1 then 1 else 0.74), r = r * (if k == 1 then 1 else 0.8) * 2, y = 0.008 * i + 0.055 * (k - 1), late = 0.05 * (i % 3) })
			end
		end
		-- Отсвет на снегу: мягкие тёплые пятна вспыхивают вразнобой и сливаются в одно, край у него неровный и дрожит с пламенем.
		hot.warm = Make.part(V3(8, 0.1, 7), CF(0, -500, 0), GOLD, Rig.root)
		hot.warm.Name, hot.warm.Transparency, hot.warm.CastShadow = "warm", 1, false
		hot.shine = Make.soft(hot.warm, { tex = "glow", colors = { "FFDC96", "FFB050" }, size = 19, rate = 16, life = 0.42, speed = 0, flat = true, alpha = 0.72, grow = 0.75 })
		hot.jet = {}
		for i = 1, CORE + MANTLE do
			local core = i <= CORE
			local p = Make.part(Vector3.one, CF(0, -500, 0), GOLD, Rig.root, Enum.Material.Neon)
			p.CastShadow, p.Transparency = false, 1
			Instance.new("SpecialMesh", p).MeshType = Enum.MeshType.Sphere
			table.insert(hot.jet, { p = p, core = core, at = if core then i / CORE else (i - CORE) / MANTLE, was = 1, x = 0, y = 0, k = 1 })
		end
		hot.coal = Make.part(V3(1, 1, 1), CF(0, -500, 0), Color3.fromHex("FFB23A"), Rig.root, Enum.Material.Neon, Enum.PartType.Ball)
		hot.coal.CastShadow = false
		hot.light = Instance.new("PointLight")
		hot.light.Color, hot.light.Range, hot.light.Brightness, hot.light.Shadows = Color3.fromHex("FF9A3C"), 46, 0, false
		hot.light.Parent = hot.coal
		hot.gone = b.rig.model.Destroying:Once(function()
			douse(hot)
		end)
		hot.at = b.base * CF(0, 0, -5.4)
	end
	local long = OUT - FIRE
	local at: CFrame = hot.at
	-- Подтаяло: лужа растёт с опозданием за огнём, схватывается от краёв.
	local ice = ease((t - long - 1.6) / 2.2)
	local d = 13 * (1 - (1 - clamp((t - 0.25) / (long + 0.2), 0, 1)) ^ 2)
	for _, q in hot.pool do
		local k = clamp(1 - ice * 1.25 + q.late * 2 * (1 - ice), 0, 1)
		local size = q.r * d * k
		q.p.Size = V3(0.1, max(0.05, size), max(0.05, size))
		q.p.CFrame = if size > 0.3 then at * CF(q.at.X * d * k, q.y - 0.045, q.at.Z * d * k) * A(0, 0, pi / 2) else CF(0, -500, 0)
	end
	local on = hill(t, 0, 0.1, long - 0.1, long + 0.2)
	local m = b.base * mouth(b)
	local glow = max(on, 0.35 * hill(t, long, long + 0.1, long + 0.4, long + 1.4))
	hot.coal.Size = Vector3.one * max(0.05, (0.75 + 0.2 * sin(t * 57)) * glow)
	hot.coal.CFrame = if glow > 0.02 then m * CF(0, 0, 0.7) else CF(0, -500, 0)
	local flicker = 1 + 0.16 * sin(t * 41) + 0.1 * sin(t * 67)
	hot.light.Brightness = on * 5 * flicker
	tongues(hot, m, t, long, dt, b.s)
	hot.shine.Enabled = t < long - 0.1
	hot.warm.CFrame = at * CF(0, 0.12, 0)
	hot.drip += dt
	if hot.drip > 0.11 and t < long + 1.1 and t > 0.3 then -- пар с мокрого, капли
		hot.drip = 0
		local way, far = math.random() * TAU, d * 0.42 * math.random() ^ 0.5
		Fx.burst(at * CF(sin(way) * far, 0.2, cos(way) * far), 2, STEAM)
		if t < long then
			Fx.burst(at * CF(sin(way + 2) * far, 0.1, cos(way + 2) * far), 3, DROP)
		end
	end
	if t > long + 4 then
		b.own.burn = nil
		hot.gone:Disconnect()
		douse(hot)
		b.hot = nil
	end
end

-- Попона: подушка вдоль спины, спинка за седоком и валик перед ним закрывают зубцы гребня. Надета с самого прилёта и улетает с ним.
-- Место и размер в мерках модели, поворот от груди.
local CLOTH, TRIM = Color3.fromHex("A3262A"), Color3.fromHex("FFA62E")
local LEVEL = CFrame.lookAt(Vector3.zero, V3(0, 0.64, -0.77)) -- вперёд вдоль спины, какой она бывает под седоком
local SADDLE: { { size: Vector3, at: Vector3, color: Color3 } } = {
	{ size = V3(1.9, 1.3, 3), at = V3(0, 9.35, 2.69), color = CLOTH },
	{ size = V3(2.2, 0.4, 4.2), at = V3(0, 9.35, 2.4), color = TRIM },
	{ size = V3(2, 1.4, 0.95), at = V3(0, 10.71, 2.46), color = CLOTH },
	{ size = V3(2.2, 0.22, 0.55), at = V3(0, 11.45, 2.74), color = TRIM },
	{ size = V3(0.95, 1.2, 1.8), at = V3(0, 13.26, -0.05), color = CLOTH },
}
function Dragon.dress(b: any, chest: CFrame)
	local worn = b.worn
	if not worn then
		worn = {}
		b.worn = worn
		for i, q in SADDLE do
			local p = Make.part(q.size * b.s, CF(0, -500, 0), q.color, Rig.root)
			p.Name = "cloth"
			worn[i] = p
		end
		b.rig.model.Destroying:Once(function()
			for _, p in worn do
				p:Destroy()
			end
		end)
	end
	local home = CF(-b.homes.Chest)
	for i, q in SADDLE do
		worn[i].CFrame = chest * home * CF(q.at * b.s) * LEVEL
	end
end

function Dragon.stunt(one: any, u: number, s: Stance.Spec, hands: any, dt: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local curious = hill(t, 0.1, 0.4, 0.62, 0.88) -- что это он набирает воздух
	local flinch = hill(t, FIRE - 0.08, FIRE + 0.1, FIRE + 0.12, FIRE + 0.6)
	local heat = hill(t, FIRE - 0.02, FIRE + 0.16, OUT + 0.1, OUT + 0.4)
	local peek = hill(t, OUT - 0.55, OUT - 0.35, OUT - 0.25, OUT - 0.08) -- выглянул из-под локтя и спрятался опять
	local fan = hill(t, OUT + 0.22, OUT + 0.42, 3.75, 3.95) -- машет ладонью у лица: жарко
	local glad = hill(t, 3.85, 4.08, 4.42, 4.76)
	s.back += V3(0.16 * curious - 0.22 * heat - 0.14 * flinch - 0.1 * glad, 0.32 * heat - 0.12 * peek, 0.12 * heat + 0.05 * heat * sin(t * 19) * 0.4)
	s.lean += V3(-0.04 * heat, 0, 0.07 * heat)
	s.look += V3(0.5 * curious - 0.62 * heat + 0.35 * peek, 0.12 * curious - 0.42 * heat + 0.4 * peek + 0.25 * glad, -0.2 * heat + 0.1 * glad * sin(t * 9))
	-- Правая рука козырьком: предплечье перед лицом, ладонь наружу.
	local wag = sin(t * 17)
	s.rh = s.rh:Lerp(V3(-0.5, 0.42 - 0.16 * peek, -0.72), heat):Lerp(V3(-0.15 + 0.22 * wag, 0.25, -0.75), fan):Lerp(V3(0.35, 1.72 + 0.12 * abs(sin(t * 8)), -0.15), glad)
	s.lh = s.lh:Lerp(V3(0.35, 1.72 + 0.12 * abs(sin(t * 8)), -0.15), glad)
	hands.rh, hands.lh = { free = max(heat, fan, glad) }, { free = glad }
	Saddle.rest(one, s, 0.16 * flinch + 0.1 * glad * abs(sin(t * 8)))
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
	for _, at in { 0.3, 0.58 } do
		on(at, function() -- искра в горле
			Fx.burst(base * mouth(b) * A(-pi / 2, 0, 0), 5, EMBER)
			Fx.burst(base * mouth(b) * A(-pi / 2, 0, 0), 3, SMOKE)
			tools.hear(base.Position, "tok", 0.6, 0.5)
		end)
	end
	on(FIRE, function()
		b.own.burn = 0
		Kit.hit(b, 5 * b.s)
		wash(base, 4.5, 12, 4, CLOUD)
		wash(base, 3.6, 9, 4, CHUNK)
		tools.hear(base.Position, "fire", 0.8, 1)
		if one.own then
			Fx.shake(0.6)
		end
	end)
	on(PEAK, function() -- прибавил: снег отшатнулся ещё раз
		Kit.hit(b, 7 * b.s)
		wash(base, 4, 10, 3, CLOUD)
		tools.hear(base.Position, "fire", 0.62, 1)
		if one.own then
			Fx.shake(0.45)
		end
	end)
	on(OUT + 0.1, function()
		tools.hear(base.Position, "steam", 0.9, 0.7)
	end)
	on(OUT + 0.3, function()
		Sound.voice(b.rig.id, "puff", base.Position, 0.8)
	end)
	on(SNAP, function() -- щёлкнул пастью
		Fx.burst(base * mouth(b) * A(-pi / 2, 0, 0), 6, EMBER)
		tools.hear(base.Position, "tok", 0.45, 0.9)
	end)
	if t > OUT + 0.1 and t < SNAP + 0.35 then -- дым из ноздрей: шлейф тянется за головой
		b.fume = (b.fume or 0) + dt
		if b.fume > 0.07 then
			b.fume = 0
			for side = -1, 1, 2 do
				Fx.burst(base * nostril(b, side), 2, SMOKE)
			end
		end
	end
	if t > FIRE and t < OUT then
		b.jet = (b.jet or 0) + dt
		if b.jet > 0.045 then
			b.jet = 0
			local jet = base * mouth(b) * A(-pi / 2, 0, 0)
			Fx.burst(jet, 5, FLAME)
			Fx.burst(jet * CF(0, 6 + 9 * math.random(), 0), 3, EMBER) -- искры сыплются из столба
			if one.own then
				Fx.shake(0.12)
			end
		end
	end
end

-- Снег от каждого шага летит назад; на взмахе его сдувает в стороны.
function Dragon.footfall(b: any, name: string, at: Vector3, power: number, tools: any)
	local fast = b.info.speed / Dragon.run
	if fast > 0.35 then
		local side = if name == "LegBR" then 1 else -1
		local from = CF(at) * A(0, b.yaw, 0)
		Fx.burst(from * CF(0.5 * side, 0.1, 0.5) * A(0.6, 0, -0.5 * side), math.ceil(4 + 5 * fast), CHUNK)
		Fx.burst(from * CF(1.2 * side, 0.2, 0) * A(0, 0, -1.2 * side), 2, PUFF)
		tools.hear(at, "bo_push", 1.6, 0.1 + 0.16 * fast)
	end
	local _ = power
end
function Dragon.flap(one: any, tools: any) -- взмах: зовёт Mount на толчке и на втором нажатии
	local base: CFrame = one.at
	local down = CF(base.X, base.Y - one.up, base.Z) * base.Rotation
	local power = clamp(1.2 - one.up / 12, 0.25, 1)
	wash(down, 3.5, 10, math.ceil(3 * power), PUFF)
	wash(down, 2.6, 7, math.ceil(3 * power), HOP)
	tools.hear(base.Position, "bo_fly", 1.1, 0.8)
	Sound.voice(one.body.rig.id, "effort", base.Position, 0.45)
end
function Dragon.thud(one: any, power: number, tools: any)
	wash(one.at, 3, 10, 3, PUFF)
	wash(one.at, 2.4, 8, 3, HOP)
	tools.hear(one.at.Position, "bo_fall", 1.2, 0.35 * power)
end

---------------------------------------------------------------------------
-- Приход, посадка, сход, уход
---------------------------------------------------------------------------
local START = V3(-8.9, 0, -3) -- где стоит игрок в осях зверя: перед кончиком крыла
function Dragon.berth(_: any): CFrame
	return CF(-START.Z, 0, START.X) * A(0, pi / 2, 0)
end
local DOWNED, GAP = 1.5, 1.72 -- коснулся снега, крыло легло
local LAY = 0.34 -- столько крыло ложится на снег
function Dragon.enter(one: any, _: CFrame)
	one.gap = if one.hits.dig then GAP else max(one.gap, 1.2) + LAY -- стоял рядом: подходит сам, с неба не падает
end
function Dragon.arrive(one: any, _: CFrame, dt: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local g: CFrame = one.goal
	local own = b.own
	own.side, own.sag = one.side, 0
	own.high, own.far = if one.hits.dig then 0 else nil, 0
	if not one.hits.dig then
		local left = one.gap - LAY - t
		own.glance = -0.5 * one.side * ease(1 - left / 0.4)
		return Kit.way(one, 1 - max(0, left) / (one.gap - LAY)), if left <= 0 then "ramp" else nil, 0.3
	end
	if t >= DOWNED then
		if not one.hits.down then
			one.hits.down = true
			Kit.hit(b, 9 * b.s)
			tools.blast(g.Position)
			wash(g, 4.5, 14, 5, CLOUD)
			wash(g, 4, 10, 4, CHUNK)
			tools.hear(g.Position, "bo_fall", 1, 0.8)
			if one.own then
				Fx.shake(0.5)
			end
		end
		own.glance = -0.5 * one.side
		return g, "ramp", 0.2
	end
	-- Дугой с неба: издалека и сверху, последние полсекунды стоит на крыльях.
	local u = clamp(t / DOWNED, 0, 1)
	local left = 1 - u
	local far, high = 54 * left ^ 1.7, 36 * left ^ 1.45
	local swing = 22 * left ^ 2
	local flare = ease((t - DOWNED + 0.72) / 0.5)
	own.flare = flare
	own.beat = ((own.beat or 0) + dt * (0.95 + 1.35 * flare)) % 1
	own.cry = hill(t, 0.3, 0.45, 0.75, 0.95)
	own.glance = -0.35 * one.side * (1 - flare)
	local at = g * CF(swing, high, far)
	local before = g * CF(22 * (left + 0.02) ^ 2, 36 * (left + 0.02) ^ 1.45, 54 * (left + 0.02) ^ 1.7)
	local way = at.Position - before.Position
	local yaw = math.atan2(-way.X, -way.Z)
	own.high, own.far = at.Y - g.Y, far
	local _, y1 = g:ToEulerAnglesYXZ()
	local miss = Kit.near(yaw - y1)
	if not one.hits.cry and t > 0.35 then
		one.hits.cry = true
		Sound.voice(b.rig.id, "call", at.Position, 1)
	end
	for k, second in { DOWNED - 0.5, DOWNED - 0.14 } do -- два тормозных взмаха: снег разлетается ещё до касания
		if t > second and not one.hits["flap" .. k] then
			one.hits["flap" .. k] = true
			wash(g, 2.5 + k, 10, 4, CLOUD)
			tools.hear(g.Position, "bo_fly", 1.05 - 0.1 * k, 0.9)
		end
	end
	return CF(at.Position) * A(0, y1 + miss * (1 - flare), 0) * A(0, 0, -0.5 * left * (1 - flare)), "fly", 0.1
end
-- Свистнул, задрал голову, ведёт его взглядом; от удара крыльев заслонился и присел; крыло легло, качнулся к нему.
function Dragon.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s, how = Saddle.call(one, min(t, 0.7), 9, at)
	local to = one.spot:PointToObjectSpace(at)
	local up = clamp(math.atan2(to.Y - 2, max(2, (to * V3(1, 0, 1)).Magnitude)), -0.2, 0.95)
	local see = hill(t, 0.05, 0.4, DOWNED - 0.2, DOWNED)
	local wind = hill(t, DOWNED - 0.52, DOWNED - 0.34, DOWNED + 0.05, DOWNED + 0.32)
	local go = ease(1 - left / 0.3)
	s.look += V3(0, (0.9 * up + 0.1) * see - 0.45 * wind + 0.1 * go, 0)
	s.back += V3(-0.16 * up * see + 0.34 * wind + 0.2 * go, 0.25 * wind, 0)
	s.lh = s.lh:Lerp(V3(-0.45, 0.4, -0.75), wind):Lerp(V3(0.4, -0.95, -0.95), go)
	s.rh = s.rh:Lerp(V3(0.35, -1.1, -0.95), 0.7 * wind):Lerp(V3(0.35, -1.35, 0.45), go)
	how.reach = 0
	return s, how
end

-- Настил из крыла: 0 снег перед ним, 1 кисть, 2 локоть, 3 плечо, 4 седло. Считается для левого, правое отражается.
local function deck(b: any, side: number, u: number, from: Vector3): Vector3
	local function bone(i: number): Vector3
		local p = Kit.bone(b, "Wing" .. (if side < 0 then "L" else "R") .. i).Position
		return V3(p.X * -side, p.Y, p.Z)
	end
	local list = { from, bone(3) + V3(0, 0.32, 0), bone(2) + V3(0, 0.45, 0), bone(1) + V3(-0.25, 0.5, 0), Kit.seat(b).Position }
	local i = clamp(math.floor(u), 0, 3)
	return list[i + 1]:Lerp(list[i + 2], u - i)
end
local function track(b: any, side: number, u: number, from: Vector3): Vector3 -- то же без углов
	return (deck(b, side, max(0, u - 0.35), from) + deck(b, side, u, from) * 2 + deck(b, side, min(4, u + 0.35), from)) / 4
end

-- Взбегает: шесть шагов, крыло пружинит под каждым, с плеча прыжок с разворотом, нога через гриву.
local STEPS = { { 1, 0.36, 0.75 }, { -1, 0.52, 1.25 }, { 1, 0.67, 1.72 }, { -1, 0.82, 2.18 }, { 1, 0.97, 2.62 }, { -1, 1.12, 3 } } -- нога, когда встала, где
local HOP0, SAT = 1.17, 1.56
local PACE = 1.12 -- во сколько раз взбегает быстрее, чем размечено
Dragon.board = { long = 1.78, root = 0.27, free = 1.3, sat = SAT / PACE, weight = 7, pose = function(one: any, t: number): (string?, number)
	t *= PACE
	local own = one.body.own
	local sag = 0
	for _, q in STEPS do
		sag += hill(t, q[2] - 0.03, q[2] + 0.05, q[2] + 0.06, q[2] + 0.2)
	end
	own.high = nil
	own.side, own.sag = one.side, sag
	own.glance = -0.5 * one.side * (1 - ease((t - 1.1) / 0.4))
	return if t < 1.72 then "ramp" else nil, if t < 1.72 then 0.2 else 0.5
end }
function Dragon.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	t *= PACE
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local ride = Saddle.sit(one)
	local s = table.clone(ride)
	local o: any = { step = true }
	local sit = ride.hip * k + V3(0, st, 0)
	-- Таз: качнулся назад, побежал, толкнулся с плеча, лёг в седло.
	local u = keys({ { 0.1, 0 }, { 0.34, 0.5 }, { 0.67, 1.55 }, { 0.97, 2.45 }, { HOP0, 3.05 } }, t)
	local rock = hill(t, 0, 0.12, 0.14, 0.32)
	local bounce = 0
	for _, q in STEPS do
		bounce += hill(t, q[2] - 0.02, q[2] + 0.05, q[2] + 0.06, q[2] + 0.15)
	end
	local run = hill(t, 0.12, 0.32, HOP0, HOP0 + 0.12)
	local hip = track(b, -1, u, START) + V3(-0.3 * rock, st - 0.16 * run - 0.2 * bounce - 0.3 * rock - 0.4 * hill(t, HOP0 - 0.14, HOP0 - 0.03, HOP0, HOP0 + 0.1), 0)
	if t > HOP0 then
		local v = clamp((t - HOP0) / (SAT - HOP0), 0, 1)
		hip = hip:Lerp(sit, v) + V3(0, 1.35 * 4 * v * (1 - v), 0)
	end
	local turn = ease((t - HOP0 + 0.08) / 0.38)
	local yaw = -pi / 2 * (1 - turn)
	local settle = ease((t - SAT + 0.05) / 0.3)
	s.hip = (hip - V3(0, st, 0)) / k
	s.lean = V3(0.34 * run - 0.1 * rock + 0.12 * bounce * (1 - turn), yaw, 0.2 * hill(t, HOP0, HOP0 + 0.15, HOP0 + 0.2, SAT)):Lerp(ride.lean, settle)
	s.back = V3(0.16 * run + 0.1 * rock + 0.4 * hill(t, SAT - 0.02, SAT + 0.08, SAT + 0.1, SAT + 0.36), 0.22 * run * sin((t - 0.36) / 0.155 * pi), 0):Lerp(ride.back, ease((t - SAT - 0.1) / 0.3))
	s.look = V3(yaw + 0.5 * hill(t, 0.6, 0.9, 1.1, 1.4), -0.32 * run + 0.1, 0):Lerp(ride.look, settle)
	local c, q = cos(yaw), sin(yaw)
	local function step(side: number): (Vector3, number)
		local home = START + V3(0, 0, 0.42 * side * k)
		local p: Vector3, lift: number = home, 0
		local was: Vector3, at0: number = home, 0.1
		for _, w in STEPS do
			if w[1] == side then
				local to = deck(b, -1, w[3], START) + V3(0, 0, 0.26 * side)
				local a = clamp((t - max(at0, w[2] - 0.27)) / 0.27, 0, 1)
				if a > 0 then
					local e = ease(a)
					p, lift = was:Lerp(to, e) + V3(0, 0.75 * sin(pi * a) * (1 - 0.3 * a), 0), sin(pi * a)
				end
				if a >= 1 then
					was, at0 = to, w[2]
				else
					break
				end
			end
		end
		return p, lift :: number
	end
	for side = -1, 1, 2 do
		local p: Vector3, lift: number? = step(side)
		local w: any, key, toe = s, if side < 0 then "lf" else "rf", if side < 0 then "lt" else "rt"
		local to = (ride :: any)[key]
		local goal = V3(to.X * side, to.Y, to.Z) * k
		-- С плеча: левая повисает снаружи, правая идёт через гриву махом.
		local v: number = clamp((t - HOP0 - (if side > 0 then -0.06 else 0.04)) / (SAT - HOP0), 0, 1)
		if v > 0 then
			local f = V3((if side > 0 then 0.9 else 0.45) * side, if side > 0 then -0.75 else -1.5, if side > 0 then -1.1 else 0.35) * k
			local hang = hip + V3(f.X * c + f.Z * q, f.Y, -f.X * q + f.Z * c)
			p = p:Lerp(hang, ease(v / 0.4)):Lerp(goal, ease((v - 0.45) / 0.55))
		end
		w[key] = V3(p.X * side, p.Y, p.Z) / k
		w[toe] = V3(-yaw * side, 0.75 * (lift :: number) * run, 0):Lerp((ride :: any)[toe], ease((v - 0.4) / 0.6))
	end
	-- Руки работают в разнобой с ногами, перед прыжком взлетают вверх, потом ложатся на шею.
	local pump = sin((t - 0.36) / 0.155 * pi + pi / 2) * run
	local fling = hill(t, HOP0 - 0.02, HOP0 + 0.12, SAT - 0.16, SAT + 0.02)
	s.lh = V3(0.4, -1.05, -0.5 - 0.62 * pump):Lerp(V3(0.95, 0.5, -0.2), fling)
	s.rh = V3(0.4, -1.05, -0.5 + 0.62 * pump):Lerp(V3(0.95, 0.65, -0.2), fling)
	local grab = ease((t - SAT + 0.08) / 0.2)
	if grab > 0 then
		o.lh, o.rh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = grab }, { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = grab }
	end
	for i, w in STEPS do
		if t > w[2] and not one.hits["step" .. i] then
			one.hits["step" .. i] = true
			tools.hear(one.goal.Position, "step", 1.15 + 0.05 * i, 0.4)
			if i <= 2 then
				tools.puff((one.goal * CF(deck(b, one.side, w[3], START))).Position, 0.2)
			end
		end
	end
	return s, o
end

local GLIDE = 1.17
-- Сход: перекинул ногу, сел боком на плечо и съехал по крылу, как с горки; внизу вскочил и пробежал два шага.
Dragon.leave = { long = 1.2, off = 0.43, feet = 0.84, pose = function(one: any, t: number): (string?, number)
	t *= GLIDE
	local own = one.body.own
	own.side = one.side
	own.sag = 0.8 * hill(t, 0.36, 0.5, 0.8, 1)
	own.glance = -0.6 * one.side * ease((t - 0.2) / 0.4)
	return "ramp", 0.24
end }
local SPOT = V3(-10.2, 0, -2.6)
function Dragon.spot(one: any): CFrame
	local room = one.free or 99 -- сколько там свободно: у стены встаёт ближе
	return CF(min(-SPOT.X, room - 1) * one.side, 0, SPOT.Z) * A(0, -one.side * pi / 2, 0)
end
function Dragon.slide(one: any, t: number): (Stance.Spec, any)
	t *= GLIDE
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local side = one.side
	local ride = Saddle.sit(one)
	local X = -min(-SPOT.X, (one.free or 99) - 1)
	local last = V3(X, 0, SPOT.Z)
	local foot0 = V3(max(X + 1, -8.6), 0, SPOT.Z)
	local s = table.clone(ride)
	local sit = ride.hip * k + V3(0, st, 0)
	local yaw: number = pi / 2 * ease((t - 0.04) / 0.32)
	-- Едет: сперва перевалился с седла на плечо, дальше быстрее и быстрее, у кисти на ногах.
	local u = keys({ { 0.3, 3.1 }, { 0.46, 2.85 }, { 0.72, 1.95 }, { 0.94, 0.85 }, { 1.05, 0.4 } }, t)
	local ground = track(b, side, max(0, u), foot0)
	local up = ease((t - 0.82) / 0.24)
	local hip = ground + V3(0, 0.62 + (st - 0.62) * up - 0.45 * hill(t, 0.94, 1.02, 1.05, 1.24), 0)
	hip = sit:Lerp(hip, ease((t - 0.08) / 0.34)) + V3(0, 0.3 * hill(t, 0.04, 0.18, 0.2, 0.4), 0)
	hip = hip:Lerp(last + V3(0, st, 0), ease((t - 0.98) / 0.34))
	s.hip = (hip - V3(0, st, 0)) / k
	local ride0 = 1 - ease(t / 0.24)
	local glide = hill(t, 0.3, 0.46, 0.82, 1)
	s.lean = V3(-0.32 * glide + 0.3 * hill(t, 0.92, 1.02, 1.06, 1.3), yaw, 0):Lerp(ride.lean, ride0)
	s.back = V3(0.24 * glide + 0.18 * hill(t, 0.92, 1.02, 1.1, 1.34), 0, 0.08 * glide * sin(t * 14)):Lerp(ride.back, ride0)
	s.look = V3(yaw + 0.1 * glide * sin(t * 9), -0.15 * glide, 0):Lerp(ride.look, ride0)
	-- Ноги вместе перед ним, у земли встаёт на левую, добегает правой.
	for w = -1, 1, 2 do
		local z = hip.Z - 0.3 * w * k -- лицом влево: правая рука в сторону носа
		local out = V3(hip.X - 1.55 * k, hip.Y - 0.72 * k, z)
		local floor = deck(b, side, clamp(u - 0.55, 0, 4), foot0).Y + 0.3
		out = V3(out.X, max(out.Y, floor), out.Z)
		local from = (ride :: any)[if w < 0 then "lf" else "rf"]
		local p = V3(from.X * w, from.Y, from.Z) * k
		if w > 0 then -- правая идёт через шею
			p = p:Lerp(V3(-0.2, hip.Y + 0.35, hip.Z - 1.7), hill(t, 0, 0.14, 0.17, 0.4))
		end
		p = p:Lerp(out, ease((t - 0.14) / 0.26))
		local plant = V3(foot0.X - (if w < 0 then 0.35 else 0.9), 0, SPOT.Z - 0.42 * w * k)
		p = p:Lerp(plant, ease((t - (if w < 0 then 0.86 else 0.9)) / 0.12))
		local done = V3(X, 0, SPOT.Z - 0.5 * w * k)
		local a = clamp((t - (if w < 0 then 1.02 else 1.16)) / 0.2, 0, 1)
		p = p:Lerp(done, ease(a)) + V3(0, 0.4 * sin(pi * a), 0)
		local any: any = s
		any[if w < 0 then "lf" else "rf"] = V3(p.X * w, p.Y, p.Z) / k
		any[if w < 0 then "lt" else "rt"] = V3(-yaw * w, 0.55 * hill(t, 0.2, 0.4, 0.8, 0.95) + 0.5 * sin(pi * a), 0):Lerp((ride :: any)[if w < 0 then "lt" else "rt"], ride0)
	end
	-- Руки вверх, как на горке.
	local free = V3(0.75, 1.25 + 0.15 * sin(t * 23), -0.15)
	local down = ease((t - 0.92) / 0.25)
	s.lh = s.lh:Lerp(free, glide):Lerp(V3(0.35, -1.45, -0.2), down)
	s.rh = s.rh:Lerp(free + V3(0, 0.1, 0), glide):Lerp(V3(0.35, -1.45, -0.2), down)
	local hold = 1 - ease((t - 0.2) / 0.16)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = hold }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = 1 - ease((t - 0.02) / 0.12) }
	return s, o
end

-- Уходит: отвернулся, присел, два взмаха и в небо.
function Dragon.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = q.body
	local own = b.own
	local go = q.t - 0.75
	own.glance, own.cry, own.sag = -0.4 * q.side * hill(go, 0.3, 0.6, 1, 1.4), hill(go, 0.5, 0.65, 1, 1.2), 0
	if go < 0 then
		own.side, own.glance = q.side, -0.6 * q.side
		return q.at, if q.t < 0.2 then "ramp" elseif q.t > 0.45 then "land" else nil, 0.24
	end
	for k, second in { 0, 0.5 } do
		if go > second and not q["flap" .. k] then
			q["flap" .. k] = true
			local ground = CF(q.at.X, q.floor or q.at.Y, q.at.Z)
			q.floor = q.floor or q.at.Y
			wash(ground, 3.5, 12, 5 - 2 * k, CLOUD)
			wash(ground, 3, 8, 4 - 2 * k, CHUNK)
			tools.hear(q.at.Position, "bo_fly", 1.05 - 0.1 * k, 0.9)
			if k == 2 then
				Sound.voice(b.rig.id, "call", q.at.Position, 0.8)
			end
		end
	end
	own.high = nil
	own.beat = if go < dt then 0.05 else (own.beat + dt * (1.75 - 0.6 * ease(go / 2))) % 1
	own.flare = 0.75 * (1 - ease(go / 0.7))
	q.v = min(74, q.v + (18 + 14 * go) * dt)
	q.rise = min(30, (q.rise or 15) + 9 * dt) * (if go < 0.12 then 0.8 else 1)
	local curve = Kit.veer(q, dt, 1.7, (go - 0.1) / 0.5) -- вираж в сторону от игрока
	q.at = q.at * A(0, curve * dt, 0) * CF(-q.side * 9 * dt * (1 - ease((go - 0.5) / 0.5)), 0, -q.v * dt) + V3(0, q.rise * dt, 0)
	return q.at * A(0, 0, 0.55 * curve + 0.2 * q.side * hill(go, 0, 0.15, 0.5, 0.9)), "fly", if go < 0.2 then 0.1 else 0.3, go > 4.6
end

return Dragon :: Kit.Look
