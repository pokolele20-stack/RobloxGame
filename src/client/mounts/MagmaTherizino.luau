--!strict
-- Теризинозавр. Садовник с косами вместо ногтей: чопорный, носит ладони перед собой, будто лак сохнет, и больше всего боится кого-нибудь уколоть.
-- Главный миг: подбросил глыбу снега, разрубил её в воздухе, и на снег встала фигурка его всадника. Поправил её одним когтем, и она развалилась.
-- Числа в мерках модели (assets/models/magma_therizino.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, clamp, exp = math.sin, math.cos, math.pi, math.max, math.min, math.clamp, math.exp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local Thera: any = {
	height = 10, run = 34.5, nose = 3.6, zoom = 17, bounce = 16, start = 0.59, turn = 0.95, spring = 1.1, room = 7, bye = true, fidget = true, print = 1, track = "claw", settle = 0.22, tread = 0.22, toe = 0.65, touch = 0.05,
	hinge = V3(0, 3.1, 0.6), rake = 0.2, seat = V3(0, 5.2, 0.48), grip = { V3(0.5, 6.1, -0.7), V3(0.5, 6.05, -0.6) }, reins = true, upright = true, strut = 0.3, near = 0.86, fold = 0.5, wide = 2.9, hang = V3(1.25, -1.0, -0.85), bow = 0.1, stoop = -0.14, close = 0.8,
	pad = { { -0.3, 5.43, -0.20, 1.00 }, { 0, 5.48, -0.20, 1.00 }, { 0.3, 5.43, -0.20, 1.00 }, { -0.3, 5.37, 0.05, 1.00 }, { 0, 5.42, 0.05, 1.00 }, { 0.3, 5.37, 0.05, 1.00 }, { -0.3, 5.27, 0.30, 1.00 }, { 0, 5.32, 0.30, 1.00 }, { 0.3, 5.27, 0.30, 1.00 }, { -0.3, 4.59, 0.55, 1.00 }, { 0, 5.21, 0.55, 1.00 }, { 0.3, 4.59, 0.55, 1.00 }, { -0.3, 4.41, 0.80, 1.00 }, { 0.3, 4.41, 0.80, 1.00 }, { -0.3, 4.10, 1.05, 1.00 }, { 0.3, 4.10, 1.05, 1.00 } },
	push = 1.3,
	legs = { LegL = { tip = 1.62, heel = 0.09 }, LegR = { tip = 1.62, heel = 0.09 } },
	gaits = {
		{ name = "mince", gait = { from = 0, rate = function(v) return 0.6 + 0.075 * v end, duty = 0.6, high = { B = 0.7 }, curl = { B = 0.9 }, off = { LegL = 0, LegR = 0.5 }, hit = 0.45 } },
		{ name = "haste", gait = { from = 10, rate = function(v) return 1.5 + 0.03 * v end, duty = 0.21, high = { B = 0.6 }, curl = { B = 1 }, off = { LegL = 0, LegR = 0.5 }, hit = 0.85 } },
	},
	-- Как бегут двуногие ящеры: лапа касается под телом, тело проезжает над ней, толкают пальцы; колено идёт вперёд первым, плюсна отстаёт и раскрывается перед самой землёй.
	stride = {
		mince = { B = { roll0 = 0.08, flat = 0.3, from = 0.45, sl = 0.1, ext = 0.97, swing = { { -0.1, V3(0.6, -2.2, 1.05) }, { 0, V3(0.8, -2.05, 1.05) }, { 0.22, V3(1.15, -1.6, 0.8) }, { 0.48, V3(1.05, -1.4, 0) }, { 0.7, V3(0.45, -1.55, -0.65) }, { 0.86, V3(-0.05, -1.9, -0.85) }, { 1, V3(0.1, -2.15, -0.62) }, { 1.1, V3(0.1, -2.25, -0.25) } } } },
		haste = { B = { roll0 = 0.08, flat = 0.3, from = 0.45, sl = 0.1, ext = 0.975, swing = { { -0.1, V3(0.8, -2, 1.4) }, { 0, V3(1, -1.85, 1.55) }, { 0.18, V3(1.35, -1.5, 1.15) }, { 0.42, V3(1.35, -1.28, 0.12) }, { 0.62, V3(0.8, -1.35, -0.62) }, { 0.8, V3(0.15, -1.65, -1.05) }, { 0.92, V3(-0.05, -1.95, -0.98) }, { 1, V3(0.1, -2.15, -0.72) }, { 1.1, V3(0.1, -2.25, -0.28) } } } },
	},
	soft = { Crest = { 2.6, 0.35, 0.35 }, Tail = { 2.2, 0.45, 0.25 }, Tail2 = { 2.0, 0.4, 0.35 } },
	poses = {},
}
local P = Thera.poses

---------------------------------------------------------------------------
-- Руки. Поза говорит, где запястье, куда смотрит ладонь (out), куда когти (claw) и куда локоть; плечо и локоть считаются здесь. Всё для левой руки.
---------------------------------------------------------------------------
type Arm = { Vector3 } -- запястье, ладонь, когти, локоть
local S, E, W = V3(-0.885, 4.72, -0.5605), V3(-1.77, 4.071, 0.177), V3(-2.5665, 4.838, -0.649)
local KEY = { { "handL", "palmL", "clawL", "bowL" }, { "handR", "palmR", "clawR", "bowR" } }
local LAG = { 0.042, 0.035, 0.05, 0.05 }
local function basis(a: Vector3, b: Vector3): CFrame
	a = a.Unit
	local n = a:Cross(b).Unit
	return CFrame.fromMatrix(Vector3.zero, a, n:Cross(a), n)
end
local L1, L2 = (E - S).Magnitude, (W - E).Magnitude
local B1, B2, B3 = basis(E - S, W - E):Inverse(), basis(W - E, S - E):Inverse(), basis(V3(0, -1, 0), V3(-1, 0, 0)):Inverse()
local function blend(a: Arm, b: Arm, u: number): Arm
	return { a[1]:Lerp(b[1], u), a[2]:Lerp(b[2], u), a[3]:Lerp(b[3], u), a[4]:Lerp(b[4], u) }
end
-- held: 1 запястье и когти стоят в воздухе, даже если тело под ними качается; 0 едут вместе с грудью.
local function arm(o: any, side: number, a: Arm, held: number?)
	local key = KEY[if side < 0 then 1 else 2]
	for i, v in a do
		o[key[i]] = v
	end
	o[if side < 0 then "heldL" else "heldR"] = held or 0
end
local function arms(o: any, a: Arm, held: number?)
	arm(o, -1, a, held)
	arm(o, 1, a, held)
end
-- Запястья у груди, когти свисают вниз: так ходит тот, кто боится задеть соседа.
local PRIM: Arm = { V3(-1.95, 4.15, -0.95), V3(0.05, 0.15, -1), V3(0, -0.96, -0.25), V3(-0.7, -0.4, 1) }
local DRY: Arm = { V3(-1.9, 4.5, -1.1), V3(0.05, 0.5, -1), V3(0, -0.75, -0.66), V3(-0.8, -0.3, 1) } -- на бегу несёт их перед собой
local ADMIRE: Arm = { V3(-2.1, 4.9, -1.5), V3(-0.2, 0.55, -0.8), V3(0.1, 0.8, -0.55), V3(-0.5, -1, 0.3) } -- когти вверх, к глазам
local FLING: Arm = { V3(-2.6, 5.1, -0.3), V3(-0.9, 0.3, -0.35), V3(-0.5, 0.2, 0.8), V3(-0.6, -0.5, 1) } -- отвёл в стороны
local TUCK: Arm = { V3(-1.5, 4.5, -0.55), V3(0.6, 0.3, -0.7), V3(0.75, 0.55, -0.45), V3(-0.9, -0.5, 0.4) } -- когти поперёк груди: рядом человек
local function mirror(cf: CFrame): CFrame
	local x, y, z = cf:ToEulerAnglesXYZ()
	return CF(-cf.X, cf.Y, cf.Z) * A(x, -y, -z)
end
function Thera.finish(o: any, b: any, dt: number)
	local function get(key: string): number
		return o[key] or 0
	end
	o.neck, o.nose = get("neck") - 0.14 - clamp(-b.info.accel * 0.005, 0, 0.16), get("nose") + 0.14 + clamp(-b.info.accel * 0.005, 0, 0.16) -- шея вперёд: грива на затылке не должна лежать у седока на лице
	-- Грудь там, где её сейчас поставит Kit.
	local fast = clamp(b.info.speed / Thera.run, 0, 1)
	local spin = clamp(b.spin[3] * 0.085 * fast, -0.24, 0.24)
	local bend = get("bend") + clamp(b.spin[3] * (0.05 + 0.03 * fast), -0.22, 0.22)
	local roll, arch, hinge = get("roll") + spin, get("arch"), Thera.hinge
	local home = b.homes.Chest / b.s
	local chest = CF(get("x"), get("y") + b.bob / b.s, get("z")) * CF(hinge) * A(get("pitch") + arch / 2 - b.bob * 0.04, get("yaw") - bend * 0.4, roll) * CF(-hinge) * CF(home) * A(-arch + get("chest"), bend, get("twist") - roll * 0.25) * CF(-home)
	b.arm = b.arm or {}
	local guest: Vector3 = b.own.guest or Vector3.zero -- подходит к игроку: ближнюю руку прижал, чтобы не задеть
	local shy = if b.own.guest then ease((7 - Vector3.new(guest.X, 0, guest.Z + 3).Magnitude) / 3) else 0
	for n, key in KEY do
		local side = if n == 1 then "L" else "R"
		local w = b.arm[n]
		if not w then
			w = {}
			b.arm[n] = w
		end
		for i, name in key do
			local to: Vector3 = o[name] or PRIM[i]
			if shy > 0 and (n == 1) == (guest.X < 0) then
				to = to:Lerp(TUCK[i], shy)
			end
			w[i] = if w[i] then w[i]:Lerp(to, 1 - exp(-dt / LAG[i])) else to
		end
		local hand: Vector3, palm: Vector3, claw: Vector3, bow: Vector3 = w[1], w[2], w[3], w[4]
		local held = get("held" .. side)
		if held > 0.001 then
			local back = (if n == 1 then chest else mirror(chest)):Inverse()
			hand, palm, claw = hand:Lerp(back * hand, held), palm:Lerp(back:VectorToWorldSpace(palm), held), claw:Lerp(back:VectorToWorldSpace(claw), held)
		end
		local way = hand - S
		local far = clamp(way.Magnitude, 0.45, (L1 + L2) * 0.985)
		way = way.Unit
		local near = (L1 * L1 + far * far - L2 * L2) / (2 * L1 * far)
		near = clamp(near, -0.99, 0.99)
		local out = (bow - way * bow:Dot(way)).Unit
		local elbow = (way * near + out * math.sqrt(1 - near * near)) * L1
		local r1 = basis(elbow, way * far - elbow) * B1
		local r2 = basis(way * far - elbow, -elbow) * B2
		-- Кисть поворачивается не быстрее, чем умеет запястье: поза сменилась, когти описывают дугу, а не щёлкают.
		local want = basis(claw :: Vector3, palm :: Vector3) * B3
		local now: CFrame = b.arm[n + 2] or want
		local _, turn = (now:Inverse() * want):ToAxisAngle()
		now = Kit.turn(now, want, min(1 - exp(-dt / 0.03), 11.5 * dt / max(math.abs(turn), 1e-3)))
		b.arm[n + 2] = now
		local r3 = now
		for i, r in { r1, r1:Inverse() * r2, r2:Inverse() * r3 } do
			local x, y, z = r:ToEulerAnglesXYZ()
			o[`Arm{side}{i}`] = if n == 1 then V3(x, y, z) else V3(x, -y, -z)
		end
	end
end
-- Голова чопорного: повернулась, застыла, повернулась.
local function peek(t: number, step: number, seed: number): number
	local n = math.floor(t / step)
	local function at(i: number): number
		return sin(i * 12.9 + seed) * 0.9
	end
	return at(n - 1) + (at(n) - at(n - 1)) * ease((t - n * step) / 0.24)
end
local function tail(o: any, lift: number, side: number, f: number, amp: number)
	o.Tail = V3(lift + amp * 0.5 * sin(f), side, 0)
	o.Tail2 = V3(0.8 * lift + amp * sin(f - 0.9), 1.3 * side, 0)
end
-- Лапа в осях земли: v сдвиг щиколотки от места, где она стоит в покое, curl: пальцы отстают.
local FOOT = V3(0, -2, 0.15)
local function paw(o: any, key: string, v: Vector3, curl: number)
	o["f" .. key] = 1
	o[key] = A(-o.pitch, 0, 0) * (FOOT + v + V3(0, -o.y, 0.8 * sin(curl) - (o.z or 0))) - FOOT
	o["c" .. key] = o.pitch + curl
end

---------------------------------------------------------------------------
-- Стоит, семенит, спешит, прыгает
---------------------------------------------------------------------------
-- Любуется когтями: поднял к глазам, повертел, сдул снежинку. u: 0 руки у груди, 1 когти у глаз.
local CYCLE = 7
local function vain(t: number): (number, number)
	local q = t % CYCLE
	return hill(q, 2.4, 2.85, 4.2, 4.7), hill(q, 3.5, 3.62, 3.85, 4)
end
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local breath = sin(t * 1.5)
	o.x, o.y, o.roll = 0.07 * sin(t * 0.55), 0.04 * breath, 0.014 * sin(t * 0.55)
	o.pitch = 0.02 + 0.012 * breath
	o.swell = 0.05 * (1 + breath)
	local look, blow = vain(t)
	o.neck, o.nose = 0.02 + 0.025 * breath - 0.1 * look, 0.02 + 0.05 * peek(t, 1.7, 2) * (1 - look) - 0.12 * look
	o.look, o.tilt = 0.6 * peek(t, 1.9, 0) * (1 - look) + 0.42 * look, 0.22 * peek(t, 2.6, 5) * (1 - look) + 0.16 * look * sin(t * 2.3)
	o.jaw = 0.02 + 0.2 * blow
	o.Crest = V3(0.05 * breath + 0.2 * blow, 0, 0)
	tail(o, 0.06, 0.12 * sin(t * 0.8), t * 1.5, 0.06)
	local drift = V3(0, 0.05 * breath, 0.03 * sin(t * 1.1))
	local a = blend(PRIM, { ADMIRE[1] + V3(0.1 * sin(t * 2.1), 0.1 * sin(t * 2.7), 0), ADMIRE[2] + V3(0.5 * sin(t * 2.3), 0, 0), ADMIRE[3], ADMIRE[4] }, look)
	a[1] += drift
	arm(o, -1, a)
	local right = blend(PRIM, FLING, 0.04 + 0.03 * sin(t * 0.9))
	right[1] += V3(0, 0.05 * sin(t * 1.5 - 0.7), 0)
	arm(o, 1, right)
end
-- Шаг: на цыпочках, колени высоко, запястья покачиваются против ног.
function P.mince(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = 0.14 + 0.1 * wave(p, 0.46, 2)
	o.pitch, o.roll = -0.06 + 0.03 * wave(p, 0.1, 2), 0.05 * wave(p, 0.3)
	o.x, o.yaw = -0.18 * wave(p, 0.3), 0.07 * wave(p, 0.05)
	local nod = wave(p, 0.2, 2)
	o.neck, o.nose = 0.02 + 0.08 * nod, 0.02 - 0.07 * nod
	o.look, o.tilt = -0.07 * wave(p, 0.08), -0.05 * wave(p, 0.3)
	o.jaw = 0.02
	o.Crest = V3(0.1 * wave(p, 0.35, 2), 0, 0.05 * wave(p, 0.4))
	tail(o, 0.1, 0.16 * wave(p, 0.5), TAU * 2 * p, 0.07)
	for side = -1, 1, 2 do
		local swing = wave(p, if side < 0 then 0.3 else 0.8)
		local a = blend(PRIM, DRY, 0.35 + 0.3 * swing)
		a[1] += V3(0, 0.1 * wave(p, 0.5, 2), -0.14 * swing)
		arm(o, side, a)
	end
	local _ = i
end
-- Бег: корпус ложится, хвост балансиром, а ладони по-прежнему впереди и почти не трясутся.
function P.haste(o: Kit.Pose, p: number, i: Kit.Info)
	local on = clamp((i.speed - 9) / 18, 0, 1)
	o.y = 0.2 + 0.13 * wave(p, 0.44, 2)
	o.pitch, o.roll = -0.16 - 0.10 * on + 0.035 * wave(p, 0.1, 2), 0.05 * wave(p, 0.24)
	o.x, o.yaw = -0.13 * wave(p, 0.24), 0.07 * wave(p, 0.02)
	o.neck, o.nose = -0.38 * on - 0.06 * wave(p, 0.28, 2), 0.28 * on + 0.05 * wave(p, 0.4, 2)
	o.look, o.tilt = -0.05 * wave(p, 0.04), -0.05 * wave(p, 0.26)
	o.L, o.R = V3(-0.05, 0, 0.1), V3(-0.05, 0, 0.1)
	o.jaw = 0.06 + 0.05 * wave(p, 0.5, 2)
	local dash = clamp(i.accel / 36, 0, 1)
	o.Crest = V3(-0.25 * on + 0.16 * wave(p, 0.6, 2), 0, 0.1 * wave(p, 0.5))
	tail(o, 0.14 + 0.1 * on, 0.18 * wave(p, 0.5), TAU * 2 * p, 0.12)
	for side = -1, 1, 2 do
		local swing = wave(p, if side < 0 then 0.3 else 0.8)
		local a = blend(DRY, FLING, 0.22 * dash)
		a[1] += V3(0, 0.16 * wave(p, 0.56, 2), -0.2 * swing) -- тело вверх, кисти отстают
		a[3] += V3(0, 0.14 * wave(p, 0.7, 2), 0)
		arm(o, side, a)
	end
end
-- Прыжок: ноги выстрелили, руки взлетели в стороны, чтобы никого не задеть, и сразу снова к груди.
local KICK = { { 0, V3(0, 0, 0.2) }, { 0.14, V3(0, 0.02, 0.6) }, { 0.36, V3(0, 0.55, 0.25) }, { 0.62, V3(0, 0.5, -0.25) }, { 0.86, V3(0, 0.12, -0.45) }, { 1, V3(0, 0, -0.35) } }
local TOES = { { 0, 0.4 }, { 0.14, 1 }, { 0.4, 0.8 }, { 0.7, 0.25 }, { 0.9, -0.12 }, { 1, 0 } }
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	o.pitch = keys({ { 0, 0.02 }, { 0.3, -0.1 }, { 0.7, -0.12 }, { 1, -0.02 } }, u)
	o.y = keys({ { 0, -0.2 }, { 0.2, 0.12 }, { 0.6, 0 }, { 1, 0 } }, u)
	o.neck, o.nose = keys({ { 0, -0.1 }, { 0.3, -0.1 }, { 0.8, -0.16 }, { 1, -0.2 } }, u), keys({ { 0, 0.15 }, { 0.5, 0.04 }, { 1, 0 } }, u)
	o.jaw = 0.04 + 0.35 * hill(u, 0.02, 0.12, 0.3, 0.5)
	o.Crest = V3(keys({ { 0, 0 }, { 0.4, -0.15 }, { 0.9, -0.4 }, { 1, -0.45 } }, u), 0, 0)
	tail(o, keys({ { 0, -0.25 }, { 0.4, 0.1 }, { 0.8, 0.4 }, { 1, 0.45 } }, u), 0, i.t * 5, 0.05)
	arms(o, blend(PRIM, FLING, keys({ { 0, 0.1 }, { 0.22, 0.85 }, { 0.5, 0.7 }, { 0.8, 0.45 }, { 1, 0.3 } }, u)))
	paw(o, "L", keys(KICK, u), keys(TOES, u))
	paw(o, "R", keys(KICK, max(0, u - 0.05)), keys(TOES, max(0, u - 0.05)))
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	P.idle(o, p, i)
	o.y -= 0.3
	o.pitch -= 0.08
	o.neck -= 0.15
	arms(o, blend(PRIM, FLING, 0.4))
end

---------------------------------------------------------------------------
-- Посадка: три когтя лесенкой
---------------------------------------------------------------------------
-- Три когтя в осях кисти (левой): передний, средний, задний.
local RUNG = { V3(-1.5, -1.0, -2.05), V3(-2.0, -1.1, -1.2), V3(-2.0, -1.1, -0.3) }
local LADDER: Arm = { V3(-1.5, 3.03, -1.48), V3(-0.82, 0.19, 0.54), V3(0.48, -0.3, 0.83), V3(-0.3, 0.6, 1) }
-- Точка на кости, как если бы всё шло с левого бока.
local function spot(b: any, side: number, bone: string, p: Vector3): Vector3
	local q = (Kit.bone(b, bone) * CF(V3(p.X * -side, p.Y, p.Z) * b.s)).Position
	return V3(-side * q.X, q.Y, q.Z)
end
local function claw(b: any, side: number, p: Vector3): Vector3
	return spot(b, side, if side < 0 then "ArmL3" else "ArmR3", p)
end
local STEP1, STEP2, STEP3, OVER, SAT = 0.3, 0.52, 0.74, 0.8, 1.14 -- стопа на первом, втором и третьем когте, нога пошла через спину, сел
function P.ladder(o: Kit.Pose, p: number, i: Kit.Info)
	local own = i.own
	local side = own.side or -1
	local give: number, up: number, dip: number, sigh: number = own.give or 0, own.up or 0, own.dip or 0, own.sigh or 0
	P.idle(o, p, i)
	local calm = 1 - give
	o.x, o.roll = o.x * calm + side * 0.3 * give, o.roll * calm + side * (0.03 + 0.05 * dip) * give
	o.y += (-0.5 + 0.35 * up) * give - 0.12 * dip + 0.1 * sigh
	o.pitch += -0.03 * give
	o.yaw = 0.06 * side * give
	-- Не дышит и косится одним глазом, как ставят ногу.
	o.look = o.look * calm - side * give * (1.15 - 0.95 * up)
	o.neck = o.neck * calm + give * (0.08 - 0.1 * dip)
	o.nose = o.nose * calm + give * (-0.28 + 0.24 * up) + 0.2 * sigh
	o.tilt = o.tilt * calm + side * 0.2 * give * (1 - up)
	o.jaw = 0.02 + 0.22 * sigh
	o.Crest = V3(-0.25 * give + 0.3 * sigh, 0, 0)
	local near = blend(PRIM, { LADDER[1] + V3(0, 0.62 * up - 0.1 * dip, 0), LADDER[2], LADDER[3], LADDER[4] }, give)
	arm(o, side, near, give)
	arm(o, -side, blend(PRIM, FLING, 0.3 * give + 0.05 * sin(i.t * 21) * give)) -- дальняя держит равновесие и дрожит от старания
end
Thera.board = { long = 1.5, root = 0.28, free = 1.08, sat = SAT, weight = 6, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side = one.side
	own.give = hill(t, 0, 0.24, SAT - 0.12, SAT + 0.24)
	own.up = ease((t - STEP2) / 0.5)
	own.dip = hill(t, STEP1 - 0.04, STEP1 + 0.05, STEP1 + 0.07, STEP1 + 0.2) + hill(t, STEP2 - 0.04, STEP2 + 0.05, STEP2 + 0.07, STEP2 + 0.2) + hill(t, STEP3 - 0.04, STEP3 + 0.05, STEP3 + 0.07, STEP3 + 0.24)
	own.sigh = hill(t, SAT + 0.06, SAT + 0.16, SAT + 0.2, SAT + 0.34)
	return if t < 1.4 then "ladder" else nil, 0.16
end }
function Thera.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local ride = Saddle.sit(one)
	local s = table.clone(ride)
	local o: any = { step = true }
	local side: number = one.side
	local z0 = Thera.seat.Z * b.s
	local start = V3(-(Thera.wide + 1.05), 0, z0)
	local sit = ride.hip * k + V3(0, st, 0)
	local r1, r2, r3 = claw(b, side, RUNG[1]), claw(b, side, RUNG[2]), claw(b, side, RUNG[3])
	local face = -pi / 2
	-- Таз поднимается над той ступенькой, на которой стоит нога.
	local out = V3(-0.55, 0, 0) * k
	local h0 = start + V3(0, st - 0.16 * k * hill(t, 0.04, 0.16, 0.2, STEP1), 0)
	local h1 = V3(r1.X, r1.Y + st - 0.5 * k, z0 - 0.1) + out * 1.3
	local h2 = V3(r2.X, r2.Y + st - 0.4 * k, z0 + 0.1) + out * 1.1
	local h3 = V3(r3.X, r3.Y + st - 0.3 * k, z0 - 0.05) + out * 0.7
	local hip = h0:Lerp(h1, ease((t - 0.16) / 0.26)):Lerp(h2, ease((t - STEP1 - 0.06) / 0.24)):Lerp(h3, ease((t - STEP2 - 0.06) / 0.24))
	local over = clamp((t - OVER) / (SAT - OVER), 0, 1)
	hip = hip:Lerp(sit, over * over * (3 - 2 * over)) + V3(0, 0.5 * k * sin(pi * over) * (1 - 0.4 * over), 0)
	local yaw = face * (1 - ease((t - OVER - 0.02) / 0.3))
	local settle = ease((t - SAT + 0.06) / 0.28)
	local climb = hill(t, 0.1, 0.24, STEP3, SAT - 0.1)
	local sway = sin((t - STEP1) / (STEP2 - STEP1) * pi) * climb
	s.hip = (hip - V3(0, st, 0)) / k
	s.lean = V3(0.2 * climb, yaw, 0.1 * sway):Lerp(ride.lean, settle)
	s.back = V3(0.12 * climb + 0.2 * hill(t, OVER, OVER + 0.14, OVER + 0.2, SAT) + 0.26 * hill(t, SAT - 0.02, SAT + 0.08, SAT + 0.1, SAT + 0.3), 0, -0.08 * sway):Lerp(ride.back, ease((t - SAT - 0.08) / 0.25))
	s.look = V3(yaw, -0.3 * hill(t, 0.06, 0.16, STEP1, STEP2) + 0.25 * hill(t, STEP1 + 0.06, STEP2, STEP3, SAT), 0):Lerp(ride.look, settle)
	local any: any = s
	-- Левая: первый коготь, третий коготь, стремя. Правая: второй коготь, через круп, стремя.
	local function glide(from: Vector3, to: Vector3, a: number, z: number, lift: number): Vector3
		local u = clamp((t - a) / (z - a), 0, 1)
		return from:Lerp(to, ease(u)) + V3(0, lift * k * sin(pi * u), 0)
	end
	local lf0, rf0 = start + V3(0, 0, -0.42 * k), start + V3(0, 0, 0.42 * k)
	local on1, on2, on3 = r1 + V3(-0.1, 0.05, 0), r2 + V3(-0.1, 0.05, 0.1), r3 + V3(-0.1, 0.05, -0.1)
	local lGoal, rGoal = V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k, V3(ride.rf.X, ride.rf.Y, ride.rf.Z) * k
	local lf = glide(lf0, on1, 0.1, STEP1, 0.35)
	lf = if t > STEP2 then glide(on1, on3, STEP2, STEP3, 0.3) else lf
	lf = if t > OVER + 0.08 then glide(on3, lGoal, OVER + 0.08, SAT + 0.04, 0.1) else lf
	local rf = glide(rf0, on2, STEP1 + 0.02, STEP2, 0.35)
	if t > STEP3 - 0.04 then
		local u = clamp((t - STEP3 + 0.04) / (SAT - STEP3 + 0.06), 0, 1)
		local a, c = on2, rGoal
		local m1, m2 = sit + V3(-1.5, 0.35, 1.5) * k, sit + V3(0.9, 0.6, 1.5) * k -- нога дугой над крупом
		local v = 1 - u
		rf = a * v ^ 3 + m1 * 3 * v * v * u + m2 * 3 * v * u * u + c * u ^ 3
		local e = ease(u)
		rf = a:Lerp(rf, min(1, u * 8)):Lerp(c, e * e * e)
	end
	any.lf, any.rf = V3(-lf.X, lf.Y, lf.Z) / k, rf / k
	any.lt = V3(yaw, 0.2 * climb, 0):Lerp(ride.lt, ease((t - OVER - 0.1) / 0.2))
	any.rt = V3(-yaw, 0.3 * climb, 0):Lerp(ride.rt, ease((t - OVER - 0.1) / 0.2))
	-- Ладони: верхний коготь, потом спина, потом шея.
	local hold1, hold2 = claw(b, side, RUNG[3] + V3(0.2, 0.5, 0)), claw(b, side, RUNG[3] + V3(0.25, -0.75, 0))
	local back = spot(b, side, "Chest", V3(-0.55, 1.5, 0.3) + V3(0, 0, -0.5))
	local rump = spot(b, side, "Chest", V3(-0.1, 1.72, 0.45))
	local u1, u2 = ease((t - STEP2 + 0.02) / 0.18), ease((t - STEP2 - 0.14) / 0.18)
	local lh = hold1:Lerp(back, u1):Lerp(Kit.grip(b, -1), ease((t - SAT + 0.16) / 0.16))
	local rh = hold2:Lerp(rump, u2):Lerp(Kit.grip(b, 1), ease((t - SAT + 0.1) / 0.18))
	s.lh, s.rh = V3(0.3, -0.2, -1.1), V3(0.3, -0.2, -1.1)
	o.lh = { at = lh, n = V3(-0.45, 0.85, 0.1), w = ease((t - 0.06) / 0.16) }
	o.rh = { at = rh, n = V3(0.45, 0.85, 0.1), w = ease((t - 0.12) / 0.16) }
	local base: CFrame = one.goal
	for n, at in { STEP1, STEP2, STEP3 } do
		local key = "rung" .. n
		if t > at and not one.hits[key] then
			one.hits[key] = true
			tools.hear(base.Position, "tok", 1 + 0.18 * n, 0.45)
		end
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход: коготь вместо пожарного шеста
---------------------------------------------------------------------------
local CATCH, FEET = 0.34, 0.84 -- схватился, ноги на снегу
local POLE: Arm = { V3(-1.35, 5.75, -1.4), V3(-0.72, 0, 0.7), V3(0, -1, 0), V3(-0.2, 0.2, 1) }
function P.pole(o: Kit.Pose, p: number, i: Kit.Info)
	local own = i.own
	local side = own.side or -1
	local give: number, down: number, free: number, bow: number = own.give or 0, own.down or 0, own.free or 0, own.bow or 0
	P.idle(o, p, i)
	local k = give * (1 - free)
	local calm = 1 - max(k, bow)
	o.x, o.roll = o.x * calm + side * (0.3 + 0.1 * down) * k, o.roll * calm + side * (0.05 + 0.04 * down) * k
	o.y += -0.12 * k - 0.25 * down * k - 0.35 * bow
	o.pitch += -0.02 * k - 0.16 * bow
	o.look = o.look * calm - side * (0.9 * k + 0.95 * bow)
	o.neck = o.neck * calm + 0.1 * k - 0.3 * bow
	o.nose = o.nose * calm - (0.1 + 0.25 * down) * k - 0.2 * bow
	o.tilt = o.tilt * calm
	o.jaw = 0.02
	o.Crest = V3(0.25 * k - 0.35 * bow, 0, 0)
	arm(o, side, blend(blend(PRIM, { POLE[1] + V3(0, -0.5 * down, 0), POLE[2], POLE[3], POLE[4] }, k), FLING, 0.45 * bow), k)
	-- Поклон: дальняя рука к груди, ближняя в сторону.
	arm(o, -side, blend(blend(PRIM, FLING, 0.25 * k), { V3(-1.0, 4.3, -1.75), V3(0.3, 0.2, -1), V3(0.55, -0.8, -0.3), V3(-1, -0.2, 0.5) }, bow))
end
Thera.leave = { long = 1.2, off = 0.3, watch = FEET, feet = FEET, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side = one.side
	own.give = ease(t / 0.24)
	own.down = ease((t - CATCH) / (FEET - CATCH))
	own.free = ease((t - FEET - 0.02) / 0.3)
	own.bow = ease((t - FEET - 0.08) / 0.3)
	return "pole", 0.12
end }
local SPOT = 6.4
function Thera.spot(one: any): CFrame
	return CF(min(SPOT, (one.free or 99) - 1) * one.side, 0, 0) * A(0, one.side * pi / 2, 0)
end
function Thera.slide(one: any, t: number): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local side: number = one.side
	local X = -min(SPOT, (one.free or 99) - 1)
	local ride = Saddle.sit(one)
	local s = table.clone(ride)
	local sit = ride.hip * k + V3(0, st, 0)
	-- Шест: задний коготь. Обходит его сзади за пол-оборота и съезжает.
	local top, low = claw(b, side, V3(-2.0, -0.5, -0.3)), claw(b, side, V3(-1.85, -2.3, -0.33))
	local u = clamp((t - 0.06) / (CATCH - 0.06), 0, 1) -- прыжок к шесту
	local d = clamp((t - CATCH) / (FEET - CATCH), 0, 1)
	local phi = pi * (0.6 + 0.4 * (d * (1.35 - 0.35 * d)))
	local r = (1.3 + 0.1 * sin(pi * d)) * k
	local floor = st + 0.02
	local fall = d * d * (1.4 - 0.4 * d)
	local y0 = top.Y - 1.05 * k
	if t <= CATCH then
		one.poleAt = V3(top.X, y0, top.Z)
	end
	local pole: Vector3 = one.poleAt or V3(top.X, y0, top.Z)
	local ring = V3(pole.X, 0, pole.Z) + V3(cos(phi), 0, sin(phi)) * r
	local hang = ring + V3(0, y0 + (floor - y0) * fall, 0)
	local hip = sit:Lerp(hang, ease(u)) + V3(0, 1.25 * k * sin(pi * u), 0)
	local sag = max(0, t - CATCH) / 0.06 -- высокому до снега ехать почти некуда: повис на руках и просел, а не встал как вкопанный
	hip -= V3(0, 0.3 * k * sag * exp(1 - sag) * clamp(1.4 - (y0 - floor), 0.5, 1) * max(1, b.look.k or 1) ^ 2, 0)
	local late = max(0, t - FEET)
	local squat = hill(t, FEET - 0.03, FEET + 0.07, FEET + 0.09, FEET + 0.3)
	local away = ease((t - FEET - 0.04) / 0.28)
	local land = V3(pole.X - 1.3 * k, st, pole.Z)
	if late > 0 then
		hip = land:Lerp(V3(X, st, 0), away) + V3(0, (floor - y0) * 1.6 / (FEET - CATCH) * late * exp(-late / 0.045), 0)
	end
	hip += V3(0, -0.3 * squat * k, 0)
	local round = pi / 2 - phi -- лицом к шесту
	local yaw: number = (round * ease(u)) * (1 - away) + -pi / 2 * away
	local hug = hill(t, 0.2, CATCH, FEET - 0.06, FEET + 0.08)
	s.hip = (hip - V3(0, st, 0)) / k
	s.lean = V3(0.06 * hug + 0.18 * squat, yaw, 0.12 * hug * sin(d * pi)):Lerp(ride.lean, 1 - ease(t / 0.18))
	s.back = V3(0.1 * hug + 0.25 * squat, 0, 0):Lerp(ride.back, 1 - ease(t / 0.18))
	s.look = V3(yaw + 0.3 * hug * sin(d * 9), 0.25 * hug - 0.35 * hill(t, 0.6, 0.72, FEET, FEET + 0.1), 0):Lerp(ride.look, 1 - ease(t / 0.2))
	local right = V3(cos(yaw), 0, -sin(yaw))
	local front = V3(-sin(yaw), 0, -cos(yaw))
	local touch = land * V3(1, 0, 1)
	for w = -1, 1, 2 do
		local any: any = s
		local key, toe = if w < 0 then "lf" else "rf", if w < 0 then "lt" else "rt"
		local from = (ride :: any)[key]
		local p = V3(from.X * w, from.Y, from.Z) * k
		-- Дальняя нога перемахнула спину, обе обвили шест.
		p = p:Lerp(hip + (right * 0.5 * w + front * 0.9 + V3(0, -0.5, 0)) * k, hill(t, 0.02 + (if w > 0 then 0 else 0.05), 0.18, 0.24, 0.38))
		local wrap = hip + (front * (0.95 + 0.1 * w) + right * 0.12 * w + V3(0, -1.5 - 0.35 * w, 0)) * k
		p = p:Lerp(wrap, ease((t - 0.2) / 0.16))
		local plant = touch + (right * 0.45 * w + front * (if w < 0 then 0.3 else -0.1)) * k
		p = p:Lerp(plant, ease((t - FEET + 0.15) / 0.15))
		local done = V3(X, 0, 0.45 * w * k)
		local a = clamp((t - (if w < 0 then FEET + 0.17 else FEET + 0.05)) / 0.17, 0, 1) -- отступает спиной, лицом к зверю
		p = p:Lerp(done, ease(a)) + V3(0, 0.35 * k * sin(pi * a), 0)
		any[key] = V3(p.X * w, p.Y, p.Z) / k
		any[toe] = V3(-yaw * w, 0.35 * hug + 0.4 * sin(pi * a), 0):Lerp((ride :: any)[toe], 1 - ease(t / 0.2))
	end
	-- Ладони: сначала одна, потом вторая, и едут вниз вместе с ним.
	local o: any = { step = true }
	local grab, grab2 = ease((t - 0.1) / 0.16), ease((t - 0.18) / 0.16)
	local let = ease((t - FEET + 0.06) / 0.14)
	local line = low - top
	local function at(above: number): Vector3
		local y = hip.Y + above * k
		return top + line * clamp((y - top.Y) / line.Y, -0.15, 1.12)
	end
	local idle = V3(0.4, -1.35, -0.25)
	s.lh, s.rh = V3(0.3, 0.6, -1):Lerp(idle, let), V3(0.3, 0.9, -1):Lerp(idle, let)
	o.lh = { at = Kit.grip(b, -1):Lerp(at(1.15), grab), n = V3(0, 0, 1), w = 1 - let }
	o.rh = { at = Kit.grip(b, 1):Lerp(at(1.65), grab2), n = V3(0, 0, 1), w = 1 - let }
	return s, o
end

---------------------------------------------------------------------------
-- Трюк: скульптор
---------------------------------------------------------------------------
local LONG = 4.9
local DIG, TOSS, LAND, TAP, CRACK, OOPS = 0.56, 0.9, 2.0, 3.16, 3.3, 3.56 -- загрёб, подбросил, встала фигурка, поправил, треснула, понял
local CUTS = { { 1.14, -1 }, { 1.28, 1 }, { 1.42, -1 }, { 1.56, 1 }, { 1.72, 0 } } -- когда режет и какой рукой, 0: обеими накрест
local SCOOP: Arm = { V3(-1.5, 3.0, -2.1), V3(-0.3, 0.3, -0.95), V3(0.25, -0.75, -0.6), V3(-1, 0.3, 0.6) }
local HEAVE: Arm = { V3(-1.9, 5.6, -1.9), V3(-0.3, 0.9, -0.3), V3(0.1, 0.5, -0.85), V3(-0.8, -0.6, 0.4) }
local COCK: Arm = { V3(-2.4, 5.9, -1.0), V3(-0.8, 0.5, -0.1), V3(-0.2, 0.85, -0.3), V3(-0.8, -0.3, 0.7) }
local CUT: Arm = { V3(-0.7, 3.7, -2.5), V3(-0.3, -0.2, -0.9), V3(0.75, -0.45, -0.5), V3(-1, 0.2, 0.5) }
local SHOW: Arm = { V3(-2.7, 4.3, -1.4), V3(-0.6, 0.6, -0.5), V3(-0.35, 0.15, -0.95), V3(-0.3, -1, 0.5) } -- вот, полюбуйтесь
local POKE: Arm = { V3(-1.1, 4.5, -2.5), V3(-0.2, 0.75, -0.5), V3(0.15, -0.3, -0.95), V3(-1, -0.4, 0.5) }
local SHY: Arm = { V3(-1.35, 5.2, -1.4), V3(-0.3, 0.3, -0.9), V3(0.3, 0.75, -0.5), V3(-0.6, -1, 0.2) }
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	P.idle(o, p, i)
	local calm = 1 - hill(t, 0, 0.16, LONG - 0.5, LONG - 0.1)
	local flash = hill(t, 0, 0.14, 0.24, 0.42) -- щёлкнул когтями
	local dig = hill(t, 0.22, DIG, DIG + 0.08, TOSS + 0.04)
	local heave = hill(t, DIG + 0.08, TOSS + 0.08, TOSS + 0.12, TOSS + 0.3)
	local chop, last, turn = 0, 0, 0 -- turn: какая рука бьёт
	local at = { 0, 0 }
	for _, c in CUTS do
		local h = hill(t, c[1] - 0.1, c[1] + 0.03, c[1] + 0.05, c[1] + 0.17)
		chop += h
		turn += h * c[2]
		for n = 1, 2 do
			if c[2] == 0 or c[2] == (if n == 1 then -1 else 1) then
				at[n] = max(at[n], h)
			end
		end
		last = max(last, h)
	end
	local fight = hill(t, TOSS + 0.1, TOSS + 0.24, 1.8, LAND + 0.1)
	local show = hill(t, LAND - 0.04, LAND + 0.2, 2.62, 2.84)
	local judge = hill(t, 2.56, 2.8, TAP - 0.2, TAP - 0.04) -- прищурился: чего-то не хватает
	local poke = hill(t, TAP - 0.34, TAP - 0.02, CRACK - 0.04, CRACK + 0.14)
	local start = hill(t, CRACK + 0.02, CRACK + 0.16, CRACK + 0.2, OOPS + 0.12)
	local shy = hill(t, OOPS - 0.06, OOPS + 0.24, LONG - 0.66, LONG - 0.12)
	o.x, o.look, o.roll = o.x * calm + 0.16 * turn, o.look * calm, o.roll * calm + 0.05 * turn
	o.look += 0.28 * fight * turn - 0.2 * judge * sin((t - 2.56) * 9) + shy * (0.9 * sin((t - OOPS) * 3.4))
	o.tilt = o.tilt * calm + 0.4 * judge * sin((t - 2.56) * 7.5) + 0.2 * shy * sin((t - OOPS) * 3.4)
	o.y += -0.85 * dig + 0.22 * heave - 0.3 * last * fight - 0.2 * judge - 0.15 * poke + 0.12 * start - 0.15 * shy
	o.z = -0.5 * dig - 0.1 * fight - 0.35 * poke + 0.35 * start + 0.25 * shy
	o.pitch += 0.1 * flash - 0.42 * dig + 0.2 * heave - 0.08 * fight - 0.05 * last + 0.14 * show - 0.1 * judge - 0.2 * poke + 0.16 * start + 0.05 * shy
	local view = i.own.view or 1
	local aim = hill(t, 0.2, DIG, OOPS, LONG - 0.6) -- повёрнут к фигурке, она стоит сбоку
	o.yaw = 0.16 * turn - 0.24 * view * aim
	o.look -= 0.14 * view * aim
	o.neck = o.neck * calm - 0.04 * flash - 0.05 * dig + 0.02 * heave - 0.16 * fight + 0.02 * show - 0.3 * judge - 0.24 * poke + 0.06 * start - 0.1 * shy
	o.nose = o.nose * calm - 0.2 * dig + 0.3 * heave + 0.12 * fight + 0.1 * show - 0.12 * judge - 0.2 * poke + 0.1 * start + 0.12 * shy
	o.jaw = 0.02 + 0.25 * flash + 0.3 * hill(t, TOSS - 0.06, TOSS + 0.04, TOSS + 0.1, TOSS + 0.3) + 0.3 * show * (0.5 + 0.5 * sin(t * 11)) + 0.5 * start + 0.12 * shy * max(0, sin(t * 7))
	o.Crest = V3(0.3 * flash + 0.3 * dig - 0.3 * heave + 0.16 * fight * sin(t * 26) - 0.25 * show + 0.35 * judge - 0.5 * start + 0.35 * shy, 0, 0.14 * turn)
	tail(o, 0.08 + 0.35 * dig - 0.1 * heave + 0.15 * show, -0.35 * turn + 0.2 * show * sin(t * 9) + 0.12 * shy * sin(t * 5), t * 3, 0.06 + 0.06 * fight)
	local near = if view < 0 then -1 else 1 -- поправляет фигурку тот коготь, который к ней ближе
	for n, side in { -1, 1 } do
		local a = blend(PRIM, FLING, 0.75 * flash)
		a = blend(a, SCOOP, dig)
		a = blend(a, HEAVE, heave)
		a = blend(a, blend(COCK, CUT, at[n]), fight)
		a = blend(a, SHOW, show * (if side == view then 0.55 else 1)) -- ближняя к камере рука ниже: не закрывает фигурку
		if show > 0 then
			a[1] += V3(0, 0.25 * sin(t * 11 + n) * show, 0)
		end
		a = blend(a, if side ~= near then { V3(-1.3, 4.9, -1.5), V3(0, 0.4, -0.9), V3(0.25, 0.75, -0.6), V3(-0.6, -1, 0.2) } else PRIM, judge) -- коготь к подбородку
		a = blend(a, if side == near then POKE else FLING, poke * (if side == near then 1 else 0.3))
		a = blend(a, FLING, 0.7 * start)
		a = blend(a, SHY, shy)
		if shy > 0 then
			a[1] += V3(0.08 * sin(t * 9 + n * 2), 0.06 * sin(t * 12 + n), 0) * shy -- перебирает когтями
		end
		arm(o, side, a)
	end
end
Thera.trick = { long = LONG, sound = (LAND + 0.1) / LONG, event = "call" }

local PUFF: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 1.2, life = 0.55, speed = 13, spread = 22, smoke = true, gravity = 6, drag = 1.5 }
local HOP: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.5, life = 0.5, speed = 14, spread = 22, gravity = 60 }
local CHIP: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BFE3F8"), size = 0.55, life = 0.7, speed = 17, spread = 55, gravity = 50 }
local EMBER: Make.Burst = { color = Color3.fromHex("FFC933"), color2 = Color3.fromHex("FF7A1A"), size = 0.28, life = 0.6, speed = 9, spread = 60, glow = 1, gravity = 20 }
local function wash(at: CFrame, far: number, count: number, each: number, o: Make.Burst)
	for a = 0, count - 1 do
		local way = (a + 0.37) / count * TAU
		Fx.burst(at * CF(sin(way) * far, 0.3, cos(way) * far) * A(0, way, 0) * A(1.25, 0, 0), each, o)
	end
end

-- Снежная фигурка: глыба и девять частей. Собирается один раз на зверя.
local GONE = CF(0, -300, 0)
local SNOW, SHADE, COAL = Color3.fromHex("C6E6FA"), Color3.fromHex("93CBF0"), Color3.fromHex("2B2F45") -- голубее снега под ногами, иначе фигурку не видно
-- Размер, место в фигурке (низ у земли), куда отлетает, когда треснула, и на сколько позже.
local BITS = {
	{ V3(1.05, 1.5, 1), CF(-0.55, 0.95, 0), V3(-1.2, 1, 0.6), 0.34, SHADE },
	{ V3(1.05, 1.5, 1), CF(0.55, 0.95, 0), V3(1.4, 1.2, 0.3), 0.28, SHADE },
	{ V3(2.2, 2, 1.1), CF(0, 2.7, 0), V3(0.6, 2.5, 1.6), 0.16, SNOW },
	{ V3(1, 2, 1), CF(-1.62, 2.66, 0) * A(0, 0, -0.12), V3(-4, 2, 0), 0.1, SHADE },
	{ V3(1, 2, 1), CF(1.55, 4.25, 0) * A(0, 0, -0.35), V3(4.5, 4, -0.5), 0.05, SHADE }, -- машет
	{ V3(1.35, 1.3, 1.3), CF(0, 4.4, 0), V3(-1.5, 5, 2.4), 0, SNOW },
	{ V3(0.2, 0.34, 0.16), CF(-0.3, 4.5, 0.66), V3(-1.5, 5, 2.4), 0, COAL }, -- глаза: смотрит на всадника
	{ V3(0.2, 0.34, 0.16), CF(0.3, 4.5, 0.66), V3(-1.5, 5, 2.4), 0, COAL },
	{ V3(3, 0.4, 2.2), CF(0, 0.15, 0), V3(0, 0, 0), 0.5, SNOW },
}
local function statue(b: any): { BasePart }
	local list: { BasePart }? = b.statue
	if list then
		return list
	end
	local made: { BasePart } = {}
	for n = 0, #BITS do
		local bit = BITS[n]
		local part = Make.part(if bit then bit[1] :: Vector3 else Vector3.one * 3.4, GONE, if bit then bit[5] :: Color3 else SNOW, b.rig.model.Parent :: Instance)
		part.CastShadow = true
		made[n + 1] = part
	end
	b.statue = made
	b.rig.model.Destroying:Once(function()
		for _, part in made do
			part:Destroy()
		end
	end)
	return made
end
local STAND, ASIDE = -7, 2.9 -- где стоит фигурка: studs перед зверем и в сторону камеры, чтобы он её не закрывал

function Thera.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local brace = hill(t, 0.2, DIG, TOSS, TOSS + 0.14)
	local gasp = hill(t, TOSS + 0.06, TOSS + 0.24, 1.72, LAND)
	local same = hill(t, LAND + 0.16, LAND + 0.4, 2.9, TAP) -- узнал себя и встал так же
	local lean = hill(t, TAP - 0.3, TAP - 0.06, CRACK, CRACK + 0.1)
	local grab = hill(t, CRACK + 0.04, CRACK + 0.2, 4.0, 4.24) -- за голову
	local laugh = hill(t, 4.02, 4.2, 4.5, 4.78)
	local jolt = 0
	for _, c in CUTS do
		jolt += hill(t, c[1] - 0.02, c[1] + 0.04, c[1] + 0.05, c[1] + 0.13) * (if c[2] == 0 then 1 else c[2])
	end
	s.back += V3(0.3 * brace - 0.08 * gasp - 0.12 * same + 0.24 * lean + 0.14 * grab + 0.16 * laugh + 0.05 * laugh * sin(t * 24), 0.1 * jolt, 0.05 * jolt + 0.1 * same * sin(t * 8) + 0.1 * grab * sin(t * 6))
	s.look += V3(0.14 * jolt + 0.16 * grab * sin(t * 7), -0.2 * brace + 0.35 * gasp + 0.05 * same - 0.16 * lean - 0.16 * grab, 0.12 * same * sin(t * 8) + 0.1 * laugh * sin(t * 12))
	local up = V3(0.45, 1.55 + 0.08 * sin(t * 10), -0.1 + 0.2 * sin(t * 10))
	s.rh = s.rh:Lerp(up, same):Lerp(V3(-0.1, 1.35, -0.45), grab):Lerp(V3(0, -0.5, -0.8), laugh)
	s.lh = s.lh:Lerp(V3(0.35, -1.1, 0.1), same):Lerp(V3(-0.1, 1.35, -0.45), grab):Lerp(V3(0, -0.5, -0.8), laugh)
	local free = max(same, grab, laugh)
	hands.lh, hands.rh = { free = free }, { free = free }
	Saddle.rest(one, s, 0.12 * hill(t, TOSS, TOSS + 0.1, TOSS + 0.14, TOSS + 0.34) + 0.05 * laugh * math.abs(sin(t * 12)))
	-- Глыба: вырвалась из снега, крутится и с каждым ударом меньше; фигурка падает на снег уже готовой.
	local own = b.own
	local parts = statue(b)
	local spot0 = base * CF(ASIDE * (own.view or 1), 0, STAND) * A(0, 0.35 * (own.view or 1), 0)
	local block = parts[1]
	local cut = 0
	for _, c in CUTS do
		cut += ease((t - c[1]) / 0.05)
	end
	local DROP = 1.78 -- с этого мига вместо глыбы фигурка
	local off = TOSS + 0.02 -- до этого мига глыбу поднимают когти, дальше летит сама с той же скорости
	local flight = (t - off) / (LAND - off)
	local high = 3.1 - 2.7 * flight + 29 * flight * (1 - flight)
	if t > DIG - 0.02 and t < DROP then
		local size = 3.5 - 0.28 * cut
		block.Size = Vector3.one * size
		local rise = if t < off then -1.6 + 4.4 * clamp((t - DIG) / (off - DIG), 0, 1) ^ 2 else high - 0.3
		block.CFrame = spot0 * CF(0, rise, 0) * A(4.4 * max(0, t - TOSS), 3.1 * max(0, t - TOSS), 0)
	else
		block.CFrame = GONE
	end
	for n, bit in BITS do
		local part = parts[n + 1]
		local rest = bit[2] :: CFrame
		if t < DROP or t > LONG - 0.1 or u < 0.02 then
			part.CFrame = GONE
		elseif t < CRACK then
			local y = if t < LAND then max(0, high - 1.6) else 0
			local squash = 1 - 0.14 * hill(t, LAND - 0.01, LAND + 0.05, LAND + 0.06, LAND + 0.2) + 0.05 * hill(t, LAND + 0.14, LAND + 0.22, LAND + 0.24, LAND + 0.36)
			local nudge = 0.05 * hill(t, TAP - 0.02, TAP + 0.04, TAP + 0.06, CRACK)
			part.Size = (bit[1] :: Vector3) * V3(1, squash, 1)
			part.CFrame = spot0 * CF(0, y, 0) * A(0, 2.4 * (1 - ease((t - DROP) / (LAND - DROP))), 0) * A(-nudge, 0, 0) * CF(rest.X, rest.Y * squash, rest.Z) * rest.Rotation
		else
			local late = max(0, t - CRACK - (bit[4] :: number))
			local go = bit[3] :: Vector3
			local at = rest.Position + go * late + V3(0, -26 * late * late, 0)
			local ground = (bit[1] :: Vector3).Y * 0.2
			local sink = 0
			if at.Y < ground then -- упала, осела и тает
				local hitAt = (go.Y + math.sqrt(go.Y * go.Y + 104 * max(0, rest.Y - ground))) / 52
				at = V3(rest.X + go.X * hitAt, ground, rest.Z + go.Z * hitAt)
				sink = ease((late - hitAt - 0.1) / 0.9)
				late = hitAt
			end
			part.Size = (bit[1] :: Vector3) * V3(1, 1 - 0.75 * sink, 1)
			part.CFrame = spot0 * CF(at - V3(0, 0.9 * sink, 0)) * rest.Rotation * A(go.Z * late * 1.4, 0, -go.X * late * 0.8)
		end
	end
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
	on(0.1, function()
		tools.hear(base.Position, "glass", 1.5, 0.35)
	end)
	on(DIG, function()
		wash(spot0, 1.4, 10, 4, HOP)
		tools.hear(spot0.Position, "snow_hit", 0.8, 0.8)
	end)
	on(TOSS - 0.06, function()
		wash(spot0, 1.3, 8, 3, PUFF)
		tools.hear(spot0.Position, "snow_out", 0.9, 1)
	end)
	for j, c in CUTS do
		on(c[1] :: number, function()
			local at = block.CFrame
			local way: number = c[2] :: number
			Fx.burst(CF(at.Position) * base.Rotation * A(0, 0, 0.9 * way) * A(-0.4, 0, 0), 9, CHIP)
			Fx.burst(CF(at.Position) * base.Rotation * A(0, 0, -2.1 * way) * A(-0.4, 0, 0), 7, CHIP)
			Fx.burst(CF(at.Position), 3, EMBER)
			tools.hear(at.Position, "whoosh", 1.5 + 0.08 * j, 0.6)
			tools.hear(at.Position, "ice", 1.3 + 0.1 * j, 0.45)
		end)
	end
	on(LAND, function()
		wash(spot0, 1.5, 12, 4, HOP)
		wash(spot0, 1.2, 8, 3, PUFF)
		tools.hear(spot0.Position, "land", 1.1, 0.8)
	end)
	on(LAND + 0.24, function()
		tools.hear(base.Position, "win", 1.1, 0.35)
	end)
	on(TAP, function()
		tools.hear(spot0.Position, "tok", 1.7, 0.5)
		Fx.burst(spot0 * CF(0, 5, 0), 4, EMBER)
	end)
	on(CRACK, function()
		tools.hear(spot0.Position, "ice", 0.9, 0.8)
	end)
	on(CRACK + 0.5, function()
		wash(spot0, 1.3, 10, 4, HOP)
		wash(spot0, 1, 6, 3, PUFF)
		tools.hear(spot0.Position, "snow_out", 1.1, 0.9)
	end)
	on(CRACK + 0.72, function()
		tools.hear(spot0.Position, "snow_hit", 1.3, 0.5)
	end)
end

function Thera.footfall(b: any, name: string, at: Vector3, _: number, tools: any)
	local fast = b.info.speed / Thera.run
	if fast > 0.3 then
		local side = if name == "LegR" then 1 else -1
		Fx.burst(CF(at) * A(0, b.yaw, 0) * CF(0, 0.2, 0.3) * A(0.8, 0, -0.45 * side), math.ceil(3 + 5 * fast), HOP)
		tools.hear(at, "snow_kick", 1.15, 0.1 + 0.14 * fast)
	end
end
function Thera.thud(one: any, power: number, tools: any)
	wash(one.at, 1.6, 8, 3, PUFF)
	tools.hear(one.at.Position, "land", 1.05, 0.4 * power)
end
return Thera :: Kit.Look
