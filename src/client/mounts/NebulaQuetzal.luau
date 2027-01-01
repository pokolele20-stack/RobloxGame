--!strict
-- Кетцаль. Звездочёт ростом с жирафа: ходит на четырёх, опираясь на сложенные крылья, и всё время поглядывает в небо. Кланяется гостю шеей до снега, и тот съезжает по ней в седло.
-- Главный миг: натыкал клювом пять звёзд, они соединились в созвездие, а он оттолкнулся руками от земли и раскрыл крылья, где такое же небо.
-- Как ходят птерозавры на самом деле: кисть ставится раньше стопы той же стороны, летательный палец сложен вдоль бока; скачут и взлетают толчком рук, ноги только помогают.
-- Руки для Kit не лапы: их след и суставы считает plant. Числа в мерках модели (assets/models/nebula_quetzal.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local Wings = require(script.Parent.Wings)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, clamp, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.clamp, math.sqrt
local exp = math.exp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local mix, put, both = Wings.mix, Wings.put, Wings.both
local TAU = pi * 2
local FLAT = V3(1, 0, 1)

local PLUME = { 1.5, 0.35, 0.35 }
local AIR = 0.205 -- доля круга, что стоит задняя лапа на скаку
local Quetzal: any = {
	height = 9.5, run = 33, nose = 5.5, zoom = 18, bounce = 15, start = 0.62, turn = 0.9, spring = 1.15, room = 9, bye = true, fidget = true, print = 0.8, track = "claw", settle = 0.24, tread = 0.24, toe = 0.6, touch = 0.05,
	glide = { fall = 10, flap = 42, over = 14 },
	hinge = V3(0, 3.4, 0.7), rake = 0.3, seat = V3(0, 4.45, 0.62), grip = { V3(0.42, 5.5, -0.5), V3(0.42, 5.4, -0.5) }, reins = true, upright = true, strut = 0.3, fold = 0.5, wide = 2.2, hang = V3(1.25, -1.05, -0.35), bow = 0.4, close = 0.62,
	pad = { { -0.3, 4.62, 0.10, 1.00 }, { 0, 4.73, 0.10, 1.00 }, { 0.3, 4.62, 0.10, 1.00 }, { -0.3, 4.46, 0.40, 1.00 }, { 0, 4.49, 0.40, 1.00 }, { 0.3, 4.46, 0.40, 1.00 }, { -0.3, 4.23, 0.70, 0.00 }, { 0, 4.30, 0.70, 0.00 }, { 0.3, 4.23, 0.70, 0.00 }, { -0.3, 3.78, 1.00, 0.00 }, { 0, 4.10, 1.00, 0.00 }, { 0.3, 3.78, 1.00, 0.00 }, { -0.3, 3.59, 1.30, 0.00 }, { 0, 3.69, 1.30, 0.00 }, { 0.3, 3.59, 1.30, 0.00 }, { -0.3, 3.37, 1.60, 0.00 }, { 0, 3.53, 1.60, 0.00 }, { 0.3, 3.37, 1.60, 0.00 } },
	push = 1.2,
	legs = { LegBL = { tip = 1.63, heel = 0.3 }, LegBR = { tip = 1.63, heel = 0.3 } },
	gaits = {
		{ name = "stalk", gait = { from = 0, rate = function(v) return 0.55 + 0.075 * v end, duty = 0.62, high = { B = 0.7 }, curl = { B = 0.8 }, off = { LegBL = 0, LegBR = 0.5 }, hit = 0.25 } },
		{ name = "vault", gait = { from = 5, rate = function(v) return 1.5 + 0.034 * v end, duty = AIR, high = { B = 0.8 }, curl = { B = 0.9 }, off = { LegBL = 0, LegBR = 0.11 }, hit = 0.5 } },
	},
	stride = {
		stalk = { B = { roll0 = 0.02, flat = 0.3, from = 0.45, sl = 0.1, ext = 0.97, swing = { { -0.1, V3(0.6, -1.85, 1.3) }, { 0, V3(0.8, -1.7, 1.35) }, { 0.2, V3(1.15, -1.3, 1.05) }, { 0.42, V3(0.95, -1.15, 0.45) }, { 0.62, V3(0.45, -1.25, -0.25) }, { 0.82, V3(0, -1.65, -0.85) }, { 1, V3(0.02, -2.05, -0.8) }, { 1.1, V3(0.02, -2.15, -0.5) } } } },
		vault = { B = { roll0 = 0.01, flat = 0.3, from = 0.45, sl = 0.1, ext = 0.975, swing = { { -0.1, V3(0.8, -1.87, 1.63) }, { 0, V3(1, -1.63, 1.94) }, { 0.16, V3(1.35, -1.31, 1.44) }, { 0.34, V3(1.2, -1.15, 0.69) }, { 0.48, V3(0.6, -1.08, 0.15) }, { 0.6, V3(0.05, -1.25, -0.4) }, { 0.78, V3(-0.1, -1.69, -1.07) }, { 0.92, V3(-0.02, -2.02, -1.13) }, { 1, V3(0.01, -2.23, -0.87) }, { 1.1, V3(0.01, -2.32, -0.38) } } } },
	},
	soft = { Crest = { 1.9, 0.35, 0.18 }, TailL1 = PLUME, TailR1 = PLUME, TailL2 = PLUME, TailR2 = PLUME, TailL3 = PLUME, TailR3 = PLUME },
	lay = { { "TailL2", "TailL3", 0.3 }, { "TailL3" }, { "TailR2", "TailR3", 0.3 }, { "TailR3" } },
	poses = {},
}
local P = Quetzal.poses

---------------------------------------------------------------------------
-- Крылья: в воздухе крылья, на земле руки
---------------------------------------------------------------------------
type Wing = Wings.Wing
-- Плечо, предплечье, летательный палец: куда смотрит кость и куда от неё перепонка. Левое крыло.
local HOME: Wing = { V3(-0.84, -0.11, 0.52), V3(0.36, -0.83, 0.41), V3(-0.37, 0.81, -0.46), V3(-0.75, 0.04, 0.67), V3(-0.75, 0.52, 0.41), V3(-0.13, -0.72, 0.68) }
local FOLD: Wing = { V3(-0.45, -0.6, 0.66), V3(0.2, -0.5, 0.85), V3(-0.15, -0.8, -0.58), V3(-0.45, -0.1, 0.9), V3(-0.25, 0.88, 0.4), V3(-0.05, -0.36, 0.93) }
local LEAP: Wing = { V3(-0.7, -0.3, 0.64), V3(0, -0.4, 0.9), V3(-0.55, -0.6, -0.58), V3(-0.3, -0.1, 0.95), V3(-0.48, 0.78, 0.4), V3(0, -0.38, 0.92) } -- полусложены: на скаку
local LEVEL: Wing = { V3(-0.97, 0.1, 0.2), V3(0, -0.15, 1), V3(-0.94, 0.16, -0.3), V3(-0.1, -0.05, 1), V3(-0.94, 0.08, 0.34), V3(0.3, -0.05, 0.95) }
local HIGH: Wing = { V3(-0.78, 0.6, 0.18), V3(0, -0.2, 1), V3(-0.7, 0.68, -0.22), V3(-0.1, 0, 1), V3(-0.62, 0.74, 0.28), V3(0.3, 0.05, 0.95) }
local DOWN: Wing = { V3(-0.9, -0.38, 0.2), V3(0, -0.2, 0.98), V3(-0.78, -0.58, -0.22), V3(-0.1, -0.1, 1), V3(-0.66, -0.7, 0.28), V3(0.2, -0.1, 0.97) }
local PLAN = Wings.plan(HOME, FOLD, { 0.02, 0.04, 0.075 })
local function beat(v: number): Wing
	return Wings.beat(HIGH, LEVEL, DOWN, v)
end
local function basis(lead: Vector3, low: Vector3): CFrame
	lead = lead.Unit
	local n = lead:Cross(low).Unit
	return CFrame.fromMatrix(Vector3.zero, lead, n:Cross(lead), n)
end
-- То же, но задано, куда смотрит плоскость крыла: рука ходит вперёд и назад, и перепонка на ней не переворачивается.
local function blade(lead: Vector3, face: Vector3): CFrame
	lead = lead.Unit
	local low = face:Cross(lead).Unit
	return CFrame.fromMatrix(Vector3.zero, lead, low, lead:Cross(low))
end
local function mirror(c: CFrame): CFrame
	local x, y, z, a, b, d, e, f, g, h, i, j = c:GetComponents()
	return CF(-x, y, z, a, -b, -d, -e, f, g, -h, i, j)
end
local WRIST = V3(-0.867, 1.887, -1.071) -- от локтя до запястья
local UPPER, LOWER = V3(-1.148, -0.153, 0.714), V3(-0.65, 2.2, -1.65) -- плечо до локтя, локоть до кончиков когтей
local ONE, TWO = basis(UPPER, HOME[2]):Inverse(), basis(LOWER, HOME[4]):Inverse()
local HAND = V3(-1.1, 0, -1.35) -- где стоит кисть, когда стоит
local POLE = V3(-0.5, -0.05, 0.85) -- локоть смотрит назад и наружу
-- off: когда касается кисть; duty: сколько стоит; lift: как высоко проносит.
local STEPS: { [string]: any } = {
	stalk = { L = 0.24, R = 0.74, duty = 0.62, lift = 0.9 },
	vault = { L = 0.47, R = 0.58, duty = 0.22, lift = 1.1, back = 0.45 },
}
Quetzal.STEPS = STEPS
function Quetzal.finish(o: any, b: any, dt: number)
	local own = b.own
	own.adt = (own.adt or 0) + dt
	if dt > 0 then
		own.rate = ((b.phase - (own.phaseWas or b.phase)) % 1) / dt
		own.phaseWas = b.phase
	end
	Wings.solve(PLAN, o, b, dt)
end
local function toward(was: CFrame, now: CFrame, most: number): CFrame
	local _, turn = (was:Inverse() * now):ToAxisAngle()
	return if math.abs(turn) > most then Kit.turn(was, now, most / math.abs(turn)) else now
end
-- Кость смотрит в эту сторону: шея на поклоне. w: насколько.
local NECK, NAPE = { V3(0, 1.734, -0.497), V3(0, 2.04, -0.421), V3(0, 0, -1) }, { V3(0, 0.27, 0.96), V3(0, 0.2, 0.98), V3(0, 1, 0) }
local BONES = { "Neck", "Neck2", "Head" }
local function lean(side: number, down: number, rise: number, w: number): any -- шея: отклонилась к гостю, легла набок, поднялась
	local function way(a: Vector3, d: Vector3, u: Vector3): Vector3
		return V3(side * a.X, a.Y, a.Z):Lerp(V3(side * d.X, d.Y, d.Z), down):Lerp(V3(side * u.X, u.Y, u.Z), rise)
	end
	return {
		way(V3(0.55, 0.8, -0.15), V3(0.88, 0.02, -0.4), V3(0.1, 0.94, -0.3)),
		way(V3(0.7, 0.7, -0.05), V3(0.95, -0.1, -0.1), V3(0.05, 0.97, -0.2)),
		way(V3(0.95, -0.14, -0.05), V3(0.72, -0.66, -0.08), V3(0, -0.05, -1)),
		back = way(V3(-0.5, 0.75, 0.45), V3(-0.1, 1, 0.1), V3(0, 0.2, 1)),
		w = w,
	}
end
function Quetzal.plant(b: any, _: CFrame)
	local nodes, own, o, s = b.rig.nodes, b.own, b.o, b.s
	local base: CFrame = b.base
	local dt: number = own.adt or 0
	own.adt = 0
	local chest = Kit.bone(b, "Chest")
	local guest: Vector3?, bow = own.guest, own.bow
	own.guest = nil
	if bow and bow.w <= 0 then
		bow = nil
	end
	local near = guest ~= nil and b.info.speed < 14 and ((guest :: Vector3) * FLAT).Magnitude < 7
	if near then
		own.side = if (guest :: Vector3).X < 0 then -1 else 1
	end
	own.early = clamp((own.early or 0) + (if near or bow then dt / 0.42 else -dt / 0.5), 0, 1) -- гость подходит: шея уже отклонилась к нему
	if not bow and own.early > 0 then
		bow = lean(own.side or -1, 0, 0, ease(own.early))
	end
	if bow and bow.w > 0 then
		local up = chest.Rotation
		for n, name in BONES do
			local node = nodes[b.index[name]]
			local goal = basis(bow[n], bow.back) * basis(NECK[n], NAPE[n]):Inverse()
			local was = up * node.rot.Rotation
			local now = was:Lerp(goal, bow.w)
			node.rot = up:Inverse() * now
			up = now
		end
	end
	own.neck = own.neck or {}
	for n, name in BONES do -- где шея на самом деле: до plant кости стоят ещё по позе
		own.neck[n] = Kit.bone(b, name)
	end
	local gait = STEPS[b.gait]
	if b.state ~= b.gait then
		gait = nil
	end
	own.arms = own.arms or {}
	for _, key in { "L", "R" } do
		local side = if key == "L" then -1 else 1
		local function flip(v: Vector3): Vector3
			return V3(-side * v.X, v.Y, v.Z)
		end
		local want = clamp(o["q" .. key] or 0, 0, 1)
		local trunk = if side < 0 then chest else mirror(chest)
		local joint = b.homes.WingL1 - b.homes.Chest
		local S: Vector3 = trunk * joint
		local home = (HAND + V3(0, 0, if gait then gait.back or 0 else 0) + flip(o["h" .. key] or Vector3.zero)) * s
		local function ground(v: Vector3, late: number): any -- v: от зверя, late: где он будет
			local _, yaw = base:ToEulerAnglesYXZ()
			local p = (CF(base.Position + b.vel * late) * A(0, yaw + clamp(b.turn * late, -0.6, 0.6), 0)) * (flip(v) * FLAT)
			if b.ground then
				local y: number = (b.ground :: any)(p)
				if math.abs(y - base.Y) < 2.4 then
					p = V3(p.X, y, p.Z)
				end
			end
			return p
		end
		local a = own.arms[key]
		if not a then
			a = { mode = "on", p = ground(home, 0), w = want, u = 1, dur = 0.24 }
			own.arms[key] = a
		end
		local function lift(timed: number?, u0: number?)
			a.mode, a.u, a.dur, a.u0 = "step", 0, timed, u0
			a.from = a.loc
		end
		a.loc = flip(base:PointToObjectSpace(a.p))
		if want < 0.5 then
			a.mode = "free"
		elseif a.mode == "free" then
			a.loc = a.claw or home
			lift(0.2)
		end
		local full = (UPPER.Magnitude + LOWER.Magnitude) * s * 0.995
		local long = if (own.rate or 0) > 0.1 then (gait and gait.duty or 0.5) / own.rate else 0
		if a.mode == "on" and dt > 0 then
			local lost = (a.loc - S).Magnitude > full * (if gait and a.loc.Z > S.Z then 0.9 else 1) -- позади плеча отпускает заранее
			if gait then
				local u = (b.phase - gait[key]) % 1
				if u > gait.duty and u < 0.93 or lost and u > 0.1 and u < 0.93 then
					lift(nil, u)
				end
			else
				a.wait = (a.wait or 0) + dt
				local far = ((a.loc - home) * FLAT).Magnitude
				local other = own.arms[if key == "L" then "R" else "L"]
				if (far > 0.5 * s or far > 0.12 * s and b.still > 0.25 or lost) and (not other or other.mode ~= "step") and a.wait > 0.06 then
					lift(0.24)
				end
			end
		end
		if a.mode == "step" then
			local left
			if a.dur then
				a.u = min(1, a.u + dt / a.dur)
				left = (1 - a.u) * a.dur
				a.to = ground(home, left)
			else
				local u = if gait then (b.phase - gait[key]) % 1 else 1
				local v = if u < a.u0 then 1 else (u - a.u0) / (1 - a.u0)
				if not gait then
					v = a.u + dt / 0.15
				end
				a.u = clamp(max(v, a.u), 0, min(1, a.u + dt / 0.07))
				left = if (own.rate or 0) > 0.1 then (1 - a.u) * (1 - a.u0) / own.rate else 0
				if a.u < 0.86 or not a.to then
					a.to = ground(home, left + 0.5 * long)
				end
			end
			local to = flip(base:PointToObjectSpace(a.to))
			local e = ease(a.u / 0.94)
			local high = (if gait then gait.lift else 0.55) * s * sin(pi * a.u ^ 0.8)
			a.loc = (a.from :: Vector3):Lerp(to, e) + V3(-0.12 * s * sin(pi * a.u), high, 0)
			local d: Vector3 = a.loc - S
			local flat = (d * FLAT).Magnitude
			if d.Magnitude > full * 0.985 and flat < full * 0.985 then -- не тянется прямой палкой: кисть идёт выше
				a.loc = V3(a.loc.X, max(a.loc.Y, S.Y - sqrt((full * 0.985) ^ 2 - flat * flat)), a.loc.Z)
			end
			a.p = base * flip(a.loc)
			if a.u >= 1 then
				a.mode, a.p, a.wait, a.loc = "on", a.to, 0, to
				Kit.hit(b, (if gait == STEPS.vault then 0.9 else 0.3) * s)
				if b.onFoot ~= nil then
					local _, yaw = base:ToEulerAnglesYXZ()
					;(b.onFoot :: any)("Arm" .. key, a.p, yaw, if gait == STEPS.vault then 0.6 else 0.25)
				end
			end
		end
		a.w += clamp(want - a.w, -dt / 0.14, dt / 0.14)
		local i1, i2, i3 = b.index[`Wing{key}1`], b.index[`Wing{key}2`], b.index[`Wing{key}3`]
		local r1, r2, r3 = nodes[i1].rot.Rotation, nodes[i2].rot.Rotation, nodes[i3].rot.Rotation
		if side > 0 then
			r1, r2, r3 = mirror(r1), mirror(r2), mirror(r3)
		end
		if a.w > 0 then
			local T: Vector3 = if a.mode == "free" then a.claw or home else a.loc
			local d = T - S
			local l1, l2 = UPPER.Magnitude * s, LOWER.Magnitude * s
			local far = clamp(d.Magnitude, l2 - l1 + 0.05, full)
			local dir = d.Unit
			local along = (far * far + l1 * l1 - l2 * l2) / (2 * far)
			local out = POLE - dir * POLE:Dot(dir)
			local E = S + dir * along + out.Unit * sqrt(max(0, l1 * l1 - along * along))
			local g1 = blade(E - S, V3(-0.93, 0.3, 0.2)) * ONE
			local g2 = blade(S + dir * far - E, V3(-0.8, 0.33, -0.45)) * TWO
			local w3 = b.wing[key]
			local g3 = Wings.rest(b, "WingL3", basis(w3[5], w3[6]) * PLAN.back[3], (S + dir * far + g2 * (WRIST - LOWER) * s).Y)
			local k = ease(a.w)
			r1 = r1:Lerp(trunk.Rotation:Inverse() * g1, k)
			r2 = r2:Lerp(g1:Inverse() * g2, k)
			r3 = r3:Lerp(g2:Inverse() * g3, k)
		end
		local most = 22.5 * dt
		if a.r1 and dt > 0 then
			r1, r2, r3 = toward(a.r1, r1, most), toward(a.r2, r2, most), toward(a.r3, r3, most)
		end
		a.r1, a.r2, a.r3 = r1, r2, r3
		local elbow = trunk * CF(joint) * r1 * CF(UPPER * s) * r2
		a.claw = elbow * (LOWER * s)
		a.dbg = { a.mode, a.u, (a.loc - S).Magnitude / full, (a.claw - a.loc).Magnitude, S.Y }
		if side > 0 then
			r1, r2, r3 = mirror(r1), mirror(r2), mirror(r3)
		end
		nodes[i1].rot, nodes[i2].rot, nodes[i3].rot = r1, r2, r3
	end
end

---------------------------------------------------------------------------
-- Стоит, вышагивает, скачет, планирует
---------------------------------------------------------------------------
local function quad(o: any, w: number)
	o.qL, o.qR = w, w
end
local function tails(o: any, rise: number, out: number, wag: number, late: number)
	for side = -1, 1, 2 do
		local key = if side < 0 then "TailL" else "TailR"
		o[key .. 1] = V3(rise, side * out + wag, 0)
		o[key .. 2] = V3(rise * 0.5 + late, 0.5 * wag, 0)
		o[key .. 3] = V3(0.8 * late, 0.7 * wag, 0)
	end
end
local FOOT = V3(0, -2.1, 0.2)
local function paw(o: any, key: string, pitch: number, v: Vector3, curl: number)
	o["f" .. key] = 1
	o[key] = A(-pitch, 0, 0) * (FOOT + v) - FOOT
	o["c" .. key] = pitch + curl
end
function P.idle(o: any, _: number, i: Kit.Info)
	local t = i.t
	local breath = sin(t * 1.25)
	local shift = sin(t * 0.55)
	quad(o, 1)
	o.x, o.y, o.roll = 0.1 * shift, -0.16 + 0.04 * breath, -0.015 * shift
	o.pitch = -0.32 + 0.012 * breath
	o.swell = 0.05 * (1 + breath)
	local sky = max(0, sin(t * 0.43)) ^ 4 -- поглядел в небо
	o.neck, o.neck2, o.nose = 0.02 + 0.03 * breath + 0.06 * sky, 0, -0.08 + 0.5 * sky
	o.look, o.tilt = 0.5 * sin(t * 0.37) + 0.14 * sin(t * 1.1), 0.1 * sin(t * 0.7)
	o.jaw = 0.02 + 0.12 * max(0, sin(t * 0.8)) ^ 12
	o.Crest = V3(0.05 * breath, 0, 0)
	tails(o, 0.04 * breath, 0.05, 0.14 * sin(t * 0.8), 0.06 * sin(t * 0.8 - 0.8))
	both(o, mix(FOLD, LEAP, 0.06 + 0.06 * breath + 0.5 * max(0, sin(t * 0.29)) ^ 18))
end
-- Шаг жирафа: кисть и стопа одной стороны почти вместе, шея качается им навстречу.
function P.stalk(o: any, p: number, i: Kit.Info)
	quad(o, 1)
	o.y = -0.2 + 0.07 * wave(p, 0.46, 2)
	o.pitch, o.roll = -0.36 + 0.025 * wave(p, 0.3, 2), 0.05 * wave(p, 0.3)
	o.x, o.yaw = -0.14 * wave(p, 0.32), 0.06 * wave(p, 0.05)
	o.chest = 0.02 * wave(p, 0.5, 2)
	local nod = wave(p, 0.1, 2)
	o.neck, o.nose = -0.05 + 0.07 * nod, -0.04 - 0.06 * nod
	o.look, o.tilt = -0.06 * wave(p, 0.08) + 0.14 * sin(i.t * 0.6), -0.05 * wave(p, 0.3)
	o.jaw = 0.02
	o.Crest = V3(0.05 * wave(p, 0.3, 2), 0, 0.05 * wave(p, 0.4))
	tails(o, 0.05 + 0.04 * wave(p, 0.3, 2), 0.04, 0.16 * wave(p, 0.5), 0.08 * wave(p, 0.7, 2))
	put(o, -1, mix(FOLD, LEAP, 0.1 + 0.12 * wave(p, 0.3)))
	put(o, 1, mix(FOLD, LEAP, 0.1 - 0.12 * wave(p, 0.3)))
end
-- Скок: задние почти вместе (0 и 0,11), полёт вытянувшись, руки друг за другом (0,47 и 0,58) принимают вес и выталкивают вверх сильнее ног, полёт собравшись.
function P.vault(o: any, p: number, i: Kit.Info)
	local on = clamp((i.speed - 10) / 18, 0, 1)
	local turn = min(1, math.abs(i.turn) / 2)
	quad(o, 1)
	local hop = (0.17 * wave(p, 0.92, 2) + 0.07 * wave(p, 0.92)) * (0.5 + 0.5 * on)
	o.y, o.fall = -0.22 - 0.11 * turn + hop, max(0, hop)
	o.pitch = -0.42 - 0.08 * on + 0.1 * (0.5 + 0.5 * on) * wave(p, 0.08)
	o.chest = 0.06 * wave(p, 0.2)
	o.roll, o.x, o.yaw = 0.02 * wave(p, 0.5), -0.04 * wave(p, 0.5), 0.03 * wave(p, 0.5)
	o.neck = -0.26 - 0.08 * on - 0.1 * wave(p, 0.86)
	o.nose = 0.2 + 0.06 * on + 0.06 * wave(p, 0.98)
	o.look, o.tilt = 0, 0.02 * wave(p, 0.5)
	o.jaw = 0.04 + 0.05 * wave(p, 0.9)
	o.Crest = V3(-0.1 * on + 0.1 * wave(p, 0.2), 0, 0)
	tails(o, 0.16 + 0.12 * wave(p, 0.35), -0.04, 0.05 * wave(p, 0.5), 0.14 * wave(p, 0.6))
	local dash = clamp(i.accel / 36, 0, 1)
	for side = -1, 1, 2 do -- палец раскрывается, пока рука в воздухе, и складывается на опоре
		local open = 0.45 + 0.3 * wave(p, if side < 0 then 0.95 else 0.05) + 0.2 * dash
		put(o, side, mix(FOLD, LEAP, open * (0.5 + 0.5 * on)))
	end
end
local TRAIL = { { 0, V3(0, -0.2, 0.7) }, { 0.14, V3(0, -0.2, 1.3) }, { 0.36, V3(0, 0.5, 1.5) }, { 0.7, V3(0, 0.8, 1.2) }, { 1.5, V3(0, 0.7, 1.35) } }
local HEAVE = { { 0, -0.3 }, { 0.1, -0.1 }, { 0.28, 0.28 }, { 0.5, 0.08 }, { 0.78, -0.1 }, { 1.1, 0 } }
local STROKE = { { 0, 0.9 }, { 0.12, 0.8 }, { 0.27, -0.8 }, { 0.37, -1 }, { 0.6, 0.1 }, { 0.8, 0.32 }, { 1, 0.18 } }
-- Прыжок: руки ещё толкаются от снега, потом взмах во всю ширину и парит, лапы сзади.
function P.air(o: any, _: number, i: Kit.Info)
	local f = i.own.flap or 0.8
	local fall = clamp(-i.vy / 5.5, 0, 1)
	local near = if i.up <= 0 and f > 0.3 then 1 else ease((3.6 - i.up) / 2.8) * fall
	local rise = 1 - ease((f - 0.18) / 0.3)
	local v = keys(STROKE, min(f, 1)) + 0.05 * sin(i.t * 2.5) * ease(f - 0.6)
	v = v * (1 - near) + near * (0.35 + 0.35 * sin(i.t * 11))
	quad(o, 0)
	o.pitch = -0.72 + 0.34 * rise + 0.4 * near
	o.y = (keys(HEAVE, min(f, 1.1)) :: number) * (1 - near) - 0.1 * near
	o.roll = 0.035 * sin(i.t * 1.9)
	both(o, mix(LEAP, beat(v), 0.35 + 0.65 * ease(f / 0.12)))
	o.neck, o.nose = -0.1 + 0.2 * near - 0.1 * rise, 0.1 + 0.1 * rise - 0.15 * near
	o.jaw = 0.04 + 0.25 * hill(f, 0.05, 0.15, 0.3, 0.45)
	o.Crest = V3(-0.15 * (1 - near) + 0.2 * near, 0, 0)
	tails(o, 0.3 - 0.3 * near - 0.3 * rise, 0, 0.1 * sin(i.t * 2.2), 0.12 * sin(i.t * 2.2 - 0.9))
	local open = ease((4.5 - i.up) / 2.4) * fall
	if i.up <= 0 and f > 0.3 then
		open = 1
	end
	local dig = clamp(i.speed / Quetzal.run, 0, 1) * (1.1 * ease((0.95 - i.up) / 0.9) - 0.6)
	for _, key in { "BL", "BR" } do
		local late = if key == "BL" then 0 else 0.08
		local u = max(0, f - late)
		local hang: Vector3 = keys(TRAIL, min(u, 1.5)) + V3(0, 0.08 * sin(i.t * 2.7 + late * 9), 0.12 * sin(i.t * 2.1 + late * 12)) * ease((u - 0.7) / 0.4)
		local low = V3(0, 0.1 - min(0.5, 0.8 * max(0, i.up)), -0.1 + 2 * late + dig)
		paw(o, key, o.pitch :: number, hang:Lerp(low, open), 0.9 * (1 - open) - 0.2 * open * clamp(i.up / 1.5, 0, 1))
	end
end
function P.land(o: any, p: number, i: Kit.Info)
	P.idle(o, p, i)
	o.y -= 0.35
	o.pitch -= 0.12
	o.neck -= 0.12
	both(o, mix(FOLD, LEAP, 0.9))
end

---------------------------------------------------------------------------
-- Посадка: шея горкой
---------------------------------------------------------------------------
-- Точка, как если бы всё шло с левого бока.
local function port(side: number, v: Vector3): Vector3
	return V3(-side * v.X, v.Y, v.Z)
end
local STEP, UP, SAT = 0.56, 0.62, 1.26 -- сел на шею, шея пошла вверх, съехал в седло
function P.bow(o: any, p: number, i: Kit.Info)
	local own = i.own
	local side = own.side or -1
	local low: number = own.low or 0
	P.idle(o, p, i)
	local calm = 1 - low
	o.x, o.roll = o.x * calm, o.roll * calm + side * 0.08 * low
	o.y += -0.7 * low + 0.12 * (own.kick or 0)
	o.z = 0.25 * low
	o.pitch += -0.5 * low + 0.06 * (own.kick or 0)
	o.yaw = -0.16 * side * low
	o.look, o.neck, o.nose, o.tilt = o.look * calm, o.neck * calm, o.nose * calm, o.tilt * calm
	o.Crest = V3(-0.25 * low + 0.2 * (own.kick or 0), 0, 0)
	tails(o, 0.25 * low, 0.05, 0.1 * sin(i.t * 2), 0)
	both(o, mix(FOLD, LEAP, 0.1 + 0.5 * low))
end
local function throat(b: any, n: number): CFrame
	return b.own.neck and b.own.neck[n] or Kit.bone(b, BONES[n])
end
local function curve(b: any, side: number, v: number): (Vector3, Vector3) -- место на загривке, v от седла (0) к голове (1), и куда там вверх от шеи
	local n0, n1, n2 = throat(b, 1), throat(b, 2), throat(b, 3)
	local p: Vector3 = keys({ { 0, n0.Position }, { 0.47, n1.Position }, { 1, n2.Position } }, v)
	local back = n0:VectorToWorldSpace(NAPE[1]):Lerp(n1:VectorToWorldSpace(NAPE[2]), ease((v - 0.15) / 0.6)).Unit
	return port(side, p), port(side, back)
end
Quetzal.board = { long = 1.62, view = 2, root = 0.34, free = 1.12, sat = SAT, weight = 5, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side = one.side
	own.low = hill(t, 0, 0.44, UP, UP + 0.46)
	own.kick = hill(t, UP + 0.05, UP + 0.24, UP + 0.3, SAT)
	local side = one.side
	local rise = ease((t - UP) / 0.46)
	if t > UP then
		own.early = 0
	end
	own.bow = lean(side, ease(t / 0.44), rise, (if t > 0.5 then 1 else max(ease(own.early or 0), ease(t / 0.3))) * (1 - ease((t - UP - 0.4) / 0.4)))
	return if t < 1.44 then "bow" else nil, 0.16
end }
local OUT, AHEAD = 3.2, -3.7 -- гость стоит у плеча, перед рукой: сложенное крыло остаётся позади него
function Quetzal.berth(one: any): CFrame
	return A(0, -one.side * pi / 2, 0) * CF(-one.side * OUT, 0, -AHEAD)
end
function Quetzal.call(one: any, t: number, left: number, look: Vector3): (Stance.Spec, any)
	local s, how = (Saddle.call :: any)(one, t, left, look)
	how.at = (throat(one.body, 2) * CF(0, 0.9 * one.body.s, 0)).Position
	return s, how
end
function Quetzal.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local ride = Saddle.sit(one)
	local s = table.clone(ride)
	local o: any = { step = true }
	local start = V3(-OUT, 0, AHEAD)
	local sit = ride.hip * k + V3(0, st, 0)
	-- Шаг к шее, перекинул ногу, съехал спиной вниз: шея поднимается у него под ногами.
	local slide = clamp((t - UP - 0.06) / (SAT - UP - 0.06), 0, 1)
	local v = 0.52 * (1 - slide * slide * (1.6 - 0.6 * slide))
	local on, back = curve(b, one.side, v)
	local top = on + back * (0.52 * b.s + one.low)
	local go = ease((t - 0.08) / (STEP - 0.08))
	local hop = clamp((t - 0.2) / (STEP - 0.2), 0, 1)
	local hip = (start + V3(0, st, 0)):Lerp(top, go) + V3(0, 0.75 * k * sin(pi * hop) ^ 1.5, 0)
	local home = ease((slide - 0.62) / 0.38)
	hip = hip:Lerp(sit, home)
	local n1 = port(one.side, throat(b, 3).Position) - port(one.side, throat(b, 1).Position)
	local yawTo = math.atan2(-n1.X, -n1.Z) -- лицом к голове зверя
	local upright = ease((t - UP - 0.1) / 0.34)
	local yaw = (-pi / 2) * (1 - go) + yawTo * go * (1 - upright)
	yaw = yaw * (1 - home)
	local lie = hill(t, UP + 0.08, UP + 0.3, SAT - 0.16, SAT + 0.04)
	local settle = ease((t - SAT + 0.1) / 0.26)
	s.hip = (hip - V3(0, st, 0)) / k
	s.lean = V3(0.12 * hill(t, 0.02, 0.16, 0.26, STEP) + 0.2 * lie, yaw, 0):Lerp(ride.lean, settle)
	s.back = V3(0.25 * hill(t, 0.04, 0.18, 0.28, STEP + 0.06) - 0.18 * lie + 0.3 * hill(t, SAT - 0.04, SAT + 0.06, SAT + 0.08, SAT + 0.28), 0, 0.1 * lie * sin(t * 14)):Lerp(ride.back, ease((t - SAT - 0.06) / 0.25))
	s.look = V3(yaw, -0.35 * hill(t, 0.02, 0.14, 0.3, STEP) + 0.35 * lie, 0):Lerp(ride.look, settle)
	local right, front = V3(cos(yaw), 0, -sin(yaw)), V3(-sin(yaw), 0, -cos(yaw))
	for side = -1, 1, 2 do
		local any: any = s
		local key, toe = if side < 0 then "lf" else "rf", if side < 0 then "lt" else "rt"
		local to = (ride :: any)[key]
		local goal = V3(to.X * side, to.Y, to.Z) * k
		local near = side > 0 -- эта нога остаётся по свою сторону шеи, другая перелетает через неё
		local a = clamp((t - (if near then 0.16 else 0.2)) / (if near then 0.26 else 0.36), 0, 1)
		local foot = start + V3(0, 0, 0.45 * side * k)
		local ride2 = hip + (right * 0.72 * side + front * 0.18 + V3(0, -1.35, 0)) * k -- верхом на шее
		ride2 = V3(ride2.X, max(ride2.Y, 0.02), ride2.Z)
		local p = foot:Lerp(ride2, ease(a)) + V3(0, (if near then 0.3 else 1.35) * k * sin(pi * a), 0)
		local kick = V3(0, 0.25 * sin(t * 15 + side), 0) + front * 0.75
		p = p:Lerp(hip + (right * 0.78 * side + kick + V3(0, -1.0, 0)) * k, lie)
		p = p:Lerp(goal, home)
		any[key] = V3(p.X * side, p.Y, p.Z) / k
		any[toe] = V3(-yaw * side * (1 - home), 0.35 * sin(pi * a) + 0.3 * lie, 0):Lerp((ride :: any)[toe], settle)
	end
	-- Оперся о шею, на спуске руки вверх, у седла поймал шею.
	local lean = hill(t, 0.08, 0.22, STEP, UP + 0.14)
	local grab = on + back * 0.5 * b.s + front * 0.7 * k
	s.lh = V3(0.45, -1.2, -0.3):Lerp(V3(0.75, 1.0 + 0.15 * sin(t * 21), 0.1), lie)
	s.rh = V3(0.45, -1.2, -0.3):Lerp(V3(0.75, 1.0 - 0.15 * sin(t * 21), 0.1), lie)
	if t < SAT - 0.14 then
		o.lh = { at = grab - right * 0.3 * k, n = V3(-0.3, 0.9, 0), w = lean }
		o.rh = { at = grab + right * 0.3 * k, n = V3(0.3, 0.9, 0), w = lean }
	else
		o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = ease((t - SAT + 0.14) / 0.18) }
		o.rh = { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = ease((t - SAT + 0.07) / 0.18) }
	end
	local base: CFrame = one.goal
	if t > STEP - 0.02 and not one.hits.neck then
		one.hits.neck = true
		tools.hear(base.Position, "coat", 1, 0.5)
	end
	if t > UP + 0.12 and not one.hits.slide then
		one.hits.slide = true
		tools.hear(base.Position, "jump", 1.15, 0.5)
		Fx.burst(base * CF(port(one.side, on)), 7, Quetzal.DUST)
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход: крыло трамплином до самого снега
---------------------------------------------------------------------------
local RAMP: Wing = { V3(-0.94, -0.2, 0.28), V3(0, -0.1, 1), V3(-0.93, -0.34, -0.12), V3(0, -0.1, 1), V3(-0.9, -0.42, 0.06), V3(0, -0.05, 1) }
local ON, FEET = 0.27, 0.86 -- пересел на плечо крыла, ноги на снегу
function P.ramp(o: any, p: number, i: Kit.Info)
	local own = i.own
	local side = own.side or -1
	local open: number = own.open or 0
	P.idle(o, p, i)
	local calm = 1 - open
	o.x, o.roll = o.x * calm - side * 0.15 * open, o.roll * calm - side * 0.14 * open
	o.y += -0.25 * open
	o.pitch += -0.02 * open
	o.look = o.look * calm + side * 0.9 * (own.glance or 0)
	o.neck, o.nose = o.neck * calm + 0.05 * open, o.nose * calm - 0.3 * (own.glance or 0)
	o.Crest = V3(0.1 * open, 0, 0)
	local key = if side < 0 then "L" else "R"
	o["q" .. key] = 1 - open
	o["h" .. (if side < 0 then "R" else "L")] = V3(0.35 * side * open, 0, 0)
	put(o, side, mix(FOLD, RAMP, open))
	put(o, -side, mix(FOLD, LEAP, 0.1 + 0.5 * open))
end
Quetzal.leave = { long = 1.2, off = 0.34, watch = 0.7, feet = FEET, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side, own.bow = one.side, nil
	own.open = hill(t, 0, 0.26, FEET - 0.06, FEET + 0.34)
	own.glance = ease(t / 0.4)
	return "ramp", 0.1
end }
local SPOT = 7
function Quetzal.spot(one: any): CFrame
	return CF(min(SPOT, (one.free or 99) - 1) * one.side, 0, 0) * A(0, -one.side * pi / 2, 0)
end
local function slope(b: any, side: number, v: number): Vector3 -- верх крыла: 0 плечо, 1 кончик
	local key = if side < 0 then "L" else "R"
	local w1, w2, w3 = Kit.bone(b, `Wing{key}1`), Kit.bone(b, `Wing{key}2`), Kit.bone(b, `Wing{key}3`)
	local tip = w3 * (V3(-3.3 * -side, 2.3, 1.79) * b.s)
	local p: Vector3 = keys({ { 0, w1.Position }, { 0.17, w2.Position }, { 0.45, w3.Position }, { 1, tip } }, v)
	return port(side, p)
end
function Quetzal.slide(one: any, t: number): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local X = -min(SPOT, (one.free or 99) - 1)
	local ride = Saddle.sit(one)
	local s = table.clone(ride)
	local o: any = { step = true }
	local sit = ride.hip * k + V3(0, st, 0)
	local u = clamp((t - 0.03) / (ON - 0.03), 0, 1)
	local d = clamp((t - ON) / (FEET - ON), 0, 1)
	local v = 0.1 + 0.68 * d * (0.85 + 0.15 * d)
	local on = slope(b, one.side, v) + V3(0, one.low + 0.12 * b.s, 0.35 * b.s)
	local hip = sit:Lerp(on, ease(u)) + V3(-0.2, 1.1, 0) * (16 * (u * (1 - u)) ^ 2)
	-- Крыло уходит из-под него: последнюю пядь спрыгивает на ноги.
	local off = ease((t - FEET + 0.14) / 0.14)
	local late = max(0, t - FEET)
	if t < FEET then
		one.land = nil
	end
	local stand = V3(hip.X, max(hip.Y, st - 0.3), hip.Z)
	hip = hip:Lerp(stand, off)
	if late > 0 then
		one.land = one.land or { at = one.hipWas or hip, v = one.hipV or Vector3.zero }
		local from: Vector3, go: Vector3 = one.land.at, one.land.v
		local away = ease((late - 0.02) / 0.3)
		local spot = V3(X, st, 0)
		hip = (from + go * 0.09 * (1 - exp(-late / 0.09))):Lerp(spot, away)
	elseif one.hipAt and t > one.hipT then
		one.hipV = (hip - one.hipAt) / (t - one.hipT)
	end
	if late <= 0 then
		one.hipAt, one.hipT, one.hipWas = hip, t, hip
	end
	local squat = hill(t, FEET - 0.03, FEET + 0.07, FEET + 0.1, FEET + 0.32)
	hip += V3(0, -0.42 * squat * k, 0)
	local yaw = pi / 2 * ease(t / 0.24)
	local lie = hill(t, ON - 0.08, ON + 0.1, FEET - 0.2, FEET - 0.02)
	s.hip = (hip - V3(0, st, 0)) / k
	s.lean = V3(-0.3 * lie + 0.22 * squat, yaw, 0):Lerp(ride.lean, 1 - ease(t / 0.2))
	s.back = V3(-0.1 * lie + 0.26 * squat, 0, 0.12 * lie * sin(t * 16)):Lerp(ride.back, 1 - ease(t / 0.18))
	s.look = V3(yaw, 0.15 * lie - 0.2 * squat, 0):Lerp(ride.look, 1 - ease(t / 0.2))
	local right, front = V3(cos(yaw), 0, -sin(yaw)), V3(-sin(yaw), 0, -cos(yaw))
	for w = -1, 1, 2 do
		local any: any = s
		local key, toe = if w < 0 then "lf" else "rf", if w < 0 then "lt" else "rt"
		local from = (ride :: any)[key]
		local p = V3(from.X * w, from.Y, from.Z) * k
		local lift = clamp((t - (if w < 0 then 0.02 else 0.06)) / 0.24, 0, 1)
		local legs = hip + (right * 0.45 * w + front * 1.55 + V3(0, -0.35 + 0.2 * sin(t * 15 + w), 0)) * k -- едет сидя, ноги впереди
		p = p:Lerp(legs, ease(lift)) + V3(0, (if w > 0 then 0.9 else 0.35) * k * sin(pi * lift), 0)
		local stepAt = V3((one.hipWas or hip).X - 0.55 * k - 0.3 * max(0, w), 0, (one.hipWas or hip).Z - 0.42 * w * k)
		p = p:Lerp(stepAt, ease((t - FEET + 0.13) / 0.13))
		local done = V3(X, 0, -0.45 * w * k)
		local a = clamp((t - (if w < 0 then FEET + 0.05 else FEET + 0.16)) / 0.16, 0, 1)
		p = p:Lerp(done, ease(a)) + V3(0, 0.3 * sin(pi * a), 0)
		any[key] = V3(p.X * w, p.Y, p.Z) / k
		any[toe] = V3(-yaw * w, 0.2 * lie + 0.4 * sin(pi * a), 0):Lerp((ride :: any)[toe], 1 - ease(t / 0.2))
	end
	local let = ease((t - 0.04) / 0.14)
	local drop = ease((t - FEET) / 0.25)
	local free = V3(0.95, 0.75 + 0.12 * sin(t * 19), 0.15)
	s.lh = s.lh:Lerp(free, let):Lerp(V3(0.4, -1.35, -0.25), drop)
	s.rh = s.rh:Lerp(V3(free.X, free.Y - 0.24 * sin(t * 19), free.Z), let):Lerp(V3(0.4, -1.35, -0.25), drop)
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = 1 - ease(t / 0.12) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = 1 - ease((t - 0.03) / 0.12) }
	return s, o
end

---------------------------------------------------------------------------
-- Трюк: созвездие
---------------------------------------------------------------------------
local LONG = 4.7
local TAP = { 0.42, 0.7, 0.98, 1.26, 1.54 } -- клюнул в небо: зажглась звезда
local SPOTS = { { -0.62, 0.16 }, { -0.3, -0.3 }, { 0, 0.05 }, { 0.3, -0.3 }, { 0.62, 0.16 } } -- поворот головы и наклон: созвездие буквой W
local PUSH, TOPT, DOWNT, CAUGHT, GIVE = 2.1, 2.5, 3.28, 3.62, 4.12 -- толчок руками, верх, встал на руки, звезда в ладони, разлетелась
local SOAR = { { PUSH - 0.02, 0 }, { PUSH + 0.16, 0.55 }, { TOPT, 1 }, { TOPT + 0.28, 0.93 }, { DOWNT - 0.16, 0.42 }, { DOWNT, 0 }, { 9, 0 } }
local STAR_BEAT = { { PUSH - 0.12, 0.7 }, { PUSH + 0.04, 1 }, { PUSH + 0.22, -0.85 }, { PUSH + 0.28, -0.9 }, { PUSH + 0.46, 0.5 }, { PUSH + 0.56, 0.45 }, { PUSH + 0.76, -0.4 }, { PUSH + 0.92, 0.35 }, { PUSH + 1.06, 0.6 }, { PUSH + 1.18, 0 } }
local NIB = V3(0, -0.3, -4.1) -- кончик клюва от кости головы
Quetzal.DUST = { color = Color3.fromHex("8EF4FF"), color2 = Color3.fromHex("E2559B"), size = 0.36, life = 1, speed = 4, spread = 180, glow = 1, gravity = -1 } :: Make.Burst
local function aim(t: number): (number, number, number) -- куда смотрит клюв и насколько ткнул
	local look, nod, jab = 0, 0, 0
	for n, at in TAP do
		local w = ease((t - (at - 0.2)) / 0.17)
		look, nod = look + (SPOTS[n][1] - look) * w, nod + (SPOTS[n][2] - nod) * w
		jab += hill(t, at - 0.1, at, at + 0.02, at + 0.13) - 0.45 * hill(t, at - 0.24, at - 0.13, at - 0.12, at - 0.02)
	end
	local off = 1 - ease((t - 1.66) / 0.26)
	return look * off, nod * off, jab
end
function P.trick(o: any, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	P.idle(o, p, i)
	local calm = 1 - hill(t, 0, 0.25, LONG - 0.5, LONG - 0.06)
	local look, nod, jab = aim(t)
	local draw = hill(t, 0.06, 0.3, 1.6, 1.84)
	local crouch = hill(t, 1.72, 1.98, PUSH - 0.06, PUSH + 0.08)
	local fly: number = keys(SOAR, t)
	local cry = hill(t, PUSH + 0.1, PUSH + 0.24, PUSH + 0.8, PUSH + 1)
	local sink = hill(t, DOWNT - 0.05, DOWNT + 0.1, DOWNT + 0.14, DOWNT + 0.46)
	local seek = hill(t, DOWNT + 0.14, CAUGHT, GIVE, GIVE + 0.3) -- смотрит через плечо на ладонь седока
	local puffed = hill(t, GIVE, GIVE + 0.14, GIVE + 0.2, LONG - 0.08)
	local side = i.own.view or 1
	local up = 1 - ease((t - PUSH + 0.04) / 0.1) + ease((t - DOWNT + 0.2) / 0.08)
	quad(o, up)
	o.x, o.roll = o.x * calm, o.roll * calm + 0.05 * look * draw + 0.04 * sin(t * 6) * fly
	o.y += -0.12 * jab - 0.6 * crouch + 2.9 * fly - 0.55 * sink
	o.z = -0.18 * jab + 0.25 * crouch
	o.pitch += 0.16 * draw - 0.16 * crouch + 0.34 * hill(t, PUSH, PUSH + 0.2, TOPT + 0.3, DOWNT - 0.06) - 0.1 * sink + 0.05 * puffed
	o.yaw = 0.12 * look - 0.1 * side * seek
	o.look = o.look * calm + look - side * 0.62 * seek
	o.tilt = o.tilt * calm + 0.25 * look * draw + 0.2 * side * seek
	o.neck = o.neck * calm - 0.18 * jab + 0.06 * draw + 0.45 * nod - 0.4 * crouch + 0.2 * cry - 0.2 * sink + 0.08 * seek + 0.1 * puffed
	o.neck2 = -0.12 * jab
	o.nose = o.nose * calm + 0.1 * draw + 0.75 * nod + 0.1 * jab - 0.1 * crouch + 0.35 * cry - 0.25 * seek + 0.25 * puffed
	o.jaw = 0.02 + 0.12 * max(0, -jab) + 0.55 * cry + 0.35 * puffed
	o.swell += 0.25 * cry + 0.15 * puffed
	o.Crest = V3(0.25 * max(0, jab) - 0.3 * crouch + 0.4 * cry + 0.3 * puffed + 0.05 * cry * sin(t * 23), 0, 0.2 * look * draw)
	local stroke: number = keys(STAR_BEAT, t)
	local wide = hill(t, PUSH - 0.1, PUSH + 0.06, DOWNT - 0.16, DOWNT + 0.06)
	both(o, mix(mix(FOLD, LEAP, 0.15 * draw + 0.9 * crouch + 0.7 * sink + 0.6 * puffed), beat(stroke), wide))
	if fly > 0.03 and t < DOWNT - 0.06 then
		local reach = ease((t - DOWNT + 0.4) / 0.3)
		for _, key in { "BL", "BR" } do
			local late = if key == "BL" then 0 else 0.35
			paw(o, key, o.pitch :: number, V3(0, 0.3 - 0.2 * reach, (1.1 + late) * fly * (1 - reach) - 0.3 * reach), 0.8 * (1 - reach))
		end
	end
	tails(o, 0.15 * draw + 0.5 * fly - 0.1 * crouch, 0.1 + 0.35 * max(draw * 0.4, cry), 0.1 * sin(t * 5), 0.12 * sin(t * 5 - 0.9) - 0.2 * fly)
	i.own.soar = 1.6 * fly
end
Quetzal.trick = { long = LONG, sound = (PUSH + 0.1) / LONG, event = "call" }

local HOP: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.5, life = 0.5, speed = 14, spread = 22, gravity = 60 }
local PUFF: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 1.2, life = 0.55, speed = 13, spread = 22, smoke = true, gravity = 6, drag = 1.5 }
local GLINT: Make.Burst = { color = Color3.fromHex("FFF6D8"), color2 = Color3.fromHex("8EF4FF"), size = 0.4, life = 0.6, speed = 9, spread = 180, glow = 1, drag = 2 }
local RAIN: Make.Burst = { color = Color3.fromHex("8EF4FF"), color2 = Color3.fromHex("E2559B"), size = 0.42, life = 1.5, speed = 6, spread = 180, glow = 1, gravity = 5, drag = 1 }
local GOLD, BLUE = Color3.fromHex("FFF6D8"), Color3.fromHex("8EF4FF")
local function wash(at: CFrame, far: number, count: number, each: number, o: Make.Burst)
	for a = 0, count - 1 do
		local way = (a + 0.37) / count * TAU
		Fx.burst(at * CF(sin(way) * far, 0.3, cos(way) * far) * A(0, way, 0) * A(1.25, 0, 0), each, o)
	end
end
-- Звезда: три вытянутых луча крест-накрест, видна с любой стороны.
local function star(one: any, n: number, size: number, at: CFrame?, tools: any)
	for r = 1, 3 do
		local key = `star{n}{r}`
		if at and size > 0.03 then
			local long = V3(0.2, 1.5, 0.2) * size
			local ray = tools.prop(one, key, long, at * (if r == 1 then A(0, 0, 0) elseif r == 2 then A(0, 0, pi / 2) else A(pi / 2, 0, 0)), GOLD)
			ray.Material = Enum.Material.Neon
		else
			tools.bare(one, key)
		end
	end
end
function Quetzal.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local k: number, z: number = one.doll.k, b.s
	local own = b.own
	local seat = Kit.seat(b).Position
	local side: number = if (own.view or 1) < 0 then -1 else 1
	if u < 0.03 then
		own.lit, own.sky = 0, {}
	end
	local sky: { Vector3 } = own.sky or {}
	local n = 0
	local function on(second: number, run: () -> ())
		n += 1
		if t >= second and own.lit == n - 1 then
			own.lit = n
			run()
		end
	end
	local look, nod, jab = aim(t)
	local draw = hill(t, 0.06, 0.3, 1.6, 1.84)
	local crouch = hill(t, 1.72, 1.98, PUSH - 0.04, PUSH + 0.1)
	local free = hill(t, PUSH + 0.16, PUSH + 0.36, DOWNT - 0.3, DOWNT - 0.1) -- раскинул руки вместе с крыльями
	local sink = hill(t, DOWNT - 0.04, DOWNT + 0.1, DOWNT + 0.14, DOWNT + 0.42)
	local reach = hill(t, DOWNT + 0.04, CAUGHT - 0.06, CAUGHT, CAUGHT + 0.14)
	local hold = hill(t, CAUGHT, CAUGHT + 0.16, GIVE - 0.14, GIVE)
	local throw = hill(t, GIVE - 0.1, GIVE + 0.03, GIVE + 0.16, GIVE + 0.42)
	s.back += V3(0.06 * draw + 0.05 * jab + 0.34 * crouch - 0.24 * free + 0.34 * sink - 0.12 * reach + 0.16 * hold - 0.22 * throw, 0.2 * look - 0.15 * side * reach, 0.05 * sin(t * 9) * free)
	s.lean += V3(0.05 * crouch - 0.08 * free, 0, 0.06 * look)
	s.look += V3(0.7 * look * draw - 0.5 * side * (reach + hold), 0.3 * draw + 0.5 * nod - 0.2 * crouch + 0.25 * free + 0.5 * reach - 0.25 * hold + 0.45 * throw, 0)
	Saddle.rest(one, s, 0.2 * hill(t, PUSH + 0.1, PUSH + 0.3, TOPT + 0.1, DOWNT - 0.2) + 0.1 * throw)
	-- Пальцем показывает на звёзды, в полёте раскидывает руки, ловит звезду ладонью.
	local palm = seat + V3(0.95 * side, 2.9, -0.55) * k
	palm = palm:Lerp(seat + V3(1.3 * side, 3, -0.45) * k, hold):Lerp(seat + V3(1.1 * side, 3.1, -0.3) * k, throw)
	for w = -1, 1, 2 do
		local point = seat + V3(0.5 * w + 2.1 * sin(-look), 1.75 + 1.4 * nod + 0.35, -1.9 - 0.3 * jab) * k
		local open = seat + V3(2.35 * w, 2 + 0.35 * sin(t * 8 + 0.6), -0.2) * k
		local mine = w == side
		local p = point:Lerp(open, ease(free))
		if t > DOWNT - 0.06 then
			p = if mine then palm else seat + V3(0.8 * w, 2.1 + 0.25 * sin(t * 15), -0.5) * k
		end
		local busy = max(if mine then draw else 0, free, if mine then max(reach, hold, throw) else throw)
		hands[if w < 0 then "lh" else "rh"] = { p = p, n = V3(0.35 * w, 1, 0.2), on = busy }
	end
	-- Звёзды висят там, где клюнул; на взмахе созвездие вырастает над зверем, потом падает одной звездой.
	local nib = (throat(b, 3) * CF(NIB * z)).Position
	for j, at in TAP do
		on(at, function()
			sky[j] = nib
			Fx.burst(base * CF(nib), 7, GLINT)
			tools.hear((base * CF(nib)).Position, "ice", 1.1 + 0.14 * j, 0.45)
		end)
	end
	local mid = Vector3.zero
	for _, v in sky do
		mid += v / math.max(1, #sky)
	end
	local grow = ease((t - PUSH - 0.02) / 0.36)
	local fall = clamp((t - DOWNT + 0.06) / (CAUGHT - DOWNT + 0.06), 0, 1)
	local heart = mid:Lerp(V3(0, 12, -1) * z, grow)
	local lot: { Vector3 } = {}
	for j = 1, 5 do
		local was = sky[j]
		local at: CFrame? = nil
		local size = 0
		if was and t < GIVE + 0.02 then
			local off = (was - mid) * V3(1, 1, 1 - 0.5 * grow)
			local p = heart + off * (1 + 0.9 * grow) + V3(0, 0.16 * sin(t * 3 + j), 0)
			local late = clamp((fall - 0.07 * math.abs(j - 3)) / 0.86, 0, 1)
			local e = late * late
			p = p:Lerp(palm, e) + V3(0.8 * side, 1.2, 0) * z * sin(pi * e) * (0.4 + 0.1 * j)
			if t >= CAUGHT then
				p = palm
			end
			lot[j] = p
			local since = t - TAP[j]
			size = ease(since / 0.1) * (1 + 0.9 * exp(-since * 7)) * (0.85 + 0.15 * sin(t * 13 + 2 * j)) * (1 + 0.9 * grow * (1 - fall))
			if t >= CAUGHT then -- в ладони одна, ярче
				size = if j == 3 then 1.15 + 0.12 * sin(t * 21) + 0.5 * hill(t, CAUGHT, CAUGHT + 0.06, CAUGHT + 0.08, CAUGHT + 0.25) else 0
			end
			at = base * CF(p + V3(0, if t >= CAUGHT then 0.55 * k else 0, 0)) * A(0, t * 2 + j, 0) * A(0.7, 0, 0.62)
		end
		star(one, j, size, at, tools)
	end
	for j = 1, 4 do -- линии дотягиваются от звезды к звезде
		local a, c, key = lot[j], lot[j + 1], `line{j}`
		local w = ease((t - (TAP[j + 1] or 0)) / 0.16) * (1 - ease(fall / 0.5))
		if a and c and w > 0.02 then
			local tip = a:Lerp(c, w)
			local line = tools.prop(one, key, V3(0.1 + 0.06 * grow, 0.1 + 0.06 * grow, max(0.1, (tip - a).Magnitude)), base * CFrame.lookAt((a + tip) / 2, tip + V3(0, 0, 1e-3)), BLUE)
			line.Material = Enum.Material.Neon
		else
			tools.bare(one, key)
		end
	end
	on(PUSH - 0.02, function()
		wash(base, 2, 10, 4, HOP)
		tools.hear(base.Position, "snow_out", 1, 0.7)
	end)
	on(PUSH + 0.1, function()
		wash(base, 2.6, 12, 4, PUFF)
		tools.hear(base.Position, "bo_fly", 0.85, 1)
	end)
	on(PUSH + 0.3, function() -- главный миг: крылья и созвездие во всю ширину
		for w = -1, 1, 2 do
			Fx.burst(base * CF(V3(4 * w, 7.5, 0) * z), 12, RAIN)
		end
		Fx.burst(base * CF(heart), 14, GLINT)
		tools.hear(base.Position, "portal", 1.3, 0.5)
	end)
	on(PUSH + 0.72, function()
		wash(base, 2.4, 8, 3, PUFF)
		tools.hear(base.Position, "bo_fly", 1, 0.7)
	end)
	on(DOWNT, function()
		wash(base, 2, 12, 4, HOP)
		tools.hear(base.Position, "bo_fall", 1.15, 0.6)
		Kit.hit(b, 9 * z)
		if one.own then
			Fx.shake(0.25)
		end
	end)
	on(CAUGHT, function()
		Fx.burst(base * CF(palm), 10, GLINT)
		tools.hear(base.Position, "ice", 2, 0.6)
	end)
	on(GIVE, function()
		Fx.burst(base * CF(palm), 18, RAIN)
		tools.hear(base.Position, "glass", 1.5, 0.45)
	end)
end
function Quetzal.footfall(b: any, name: string, at: Vector3, _: number, tools: any)
	local fast = b.info.speed / Quetzal.run
	if fast > 0.35 then
		Fx.burst(CF(at) * A(0, b.yaw, 0) * CF(0, 0.2, 0.4) * A(0.7, 0, 0), math.ceil(3 + 4 * fast), HOP)
		tools.hear(at, "snow_kick", if string.sub(name, 1, 3) == "Arm" then 1 else 1.25, 0.08 + 0.12 * fast)
	end
end
function Quetzal.flap(one: any, tools: any)
	local base: CFrame = one.at
	local down = CF(base.X, base.Y - one.up, base.Z) * base.Rotation
	wash(down, 2.6, 9, math.ceil(3 * clamp(1.2 - one.up / 12, 0.25, 1)), PUFF)
	Fx.burst(base * CF(0, 5, 1), 8, Quetzal.DUST)
	tools.hear(base.Position, "bo_fly", 0.9, 0.8)
end
function Quetzal.thud(one: any, power: number, tools: any)
	wash(one.at, 1.9, 8, 3, PUFF)
	tools.hear(one.at.Position, "bo_fall", 1.2, 0.35 * power)
end
return Quetzal :: Kit.Look
