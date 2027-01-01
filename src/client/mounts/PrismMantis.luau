--!strict
-- Рак-богомол. Тренер по боксу: подсаживает кулаком, на ходу держит стойку и косит глазами в разные стороны, прощается кулаком в кулак.
-- Главный миг: раунд с тенью. Апперкотом выбил из снега ледяную глыбу и двумя кулаками сразу разбил её в радужную пыль.
-- Как бегает на самом деле: шесть ног ходят тройками, две крайние с одной стороны и средняя с другой; на бегу между тройками короткий полёт. Средние ставятся шире, чтобы не задевать соседей.
-- Ноги для Kit не лапы: у них нет стопы и они растут вбок. След, колени и кулаки считает plant. Числа в мерках модели (assets/models/prism_mantis.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, clamp, sqrt, abs, exp = math.sin, math.cos, math.pi, math.max, math.min, math.clamp, math.sqrt, math.abs, math.exp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2
local FLAT = V3(1, 0, 1)

local Mantis: any = {
	height = 8, run = 32, nose = 5.2, zoom = 17, bounce = 21, turn = 1, spring = 1, room = 9, bye = true, fidget = true, print = 0.3, track = "claw", settle = 0.2, loft = 0.12, touch = 0.05,
	hinge = V3(0, 2.2, 1.1), seat = V3(0, 3.3, 0.3), grip = { V3(0.5, 4.72, -1.75), V3(0.45, 4.6, -1.5) }, reins = true, wide = 2.4, hang = V3(1.3, -0.85, -0.4), close = 0.66,
	pad = { { -0.3, 3.33, -0.70, 0.84 }, { 0, 3.61, -0.70, 0.67 }, { 0.3, 3.33, -0.70, 0.84 }, { -0.3, 3.14, -0.40, 0.11 }, { 0, 3.38, -0.40, 0.67 }, { 0.3, 3.14, -0.40, 0.11 }, { -0.3, 3.00, -0.10, 0.00 }, { 0, 3.4, -0.10, 0.00 }, { 0.3, 3.00, -0.10, 0.00 }, { -0.3, 3.02, 0.20, 0.00 }, { 0, 3.4, 0.20, 0.00 }, { 0.3, 3.02, 0.20, 0.00 }, { -0.3, 2.93, 0.50, 0.00 }, { 0, 3.4, 0.50, 0.00 }, { 0.3, 2.93, 0.50, 0.00 }, { -0.3, 3.03, 0.80, 0.00 }, { 0, 3.36, 0.80, 0.00 }, { 0.3, 3.03, 0.80, 0.00 } },
	legs = {},
	gaits = {
		{ name = "prowl", gait = { from = 0, rate = function(v) return 0.45 + 0.115 * v end, duty = 0.6, high = {}, curl = {}, off = {}, hit = 0 } },
		{ name = "dash", gait = { from = 9, rate = function(v) return 0.95 + 0.072 * v end, duty = 0.3, high = {}, curl = {}, off = {}, hit = 0 } },
	},
	soft = {
		WhiskL1 = { 2.7, 0.35, 0.05 }, WhiskR1 = { 2.6, 0.35, 0.05 }, WhiskL2 = { 2.1, 0.3, 0.07 }, WhiskR2 = { 2, 0.3, 0.07 }, EyeL = { 4.4, 0.42, 0.02 }, EyeR = { 4.2, 0.42, 0.02 },
		Spine2 = { 4.2, 0.65, 0.002 }, Spine3 = { 3.7, 0.65, 0.003 }, Spine4 = { 3.2, 0.65, 0.003 }, TailL = { 3.4, 0.6, 0.004 }, TailR = { 3.3, 0.6, 0.004 },
	},
	poses = {},
}
local P = Mantis.poses
Mantis.DUST = { color = Color3.fromHex("38F0C8"), color2 = Color3.fromHex("FF6AC8"), size = 0.34, life = 0.8, speed = 5, spread = 180, glow = 1, gravity = 2 } :: Make.Burst

---------------------------------------------------------------------------
-- Ноги и кулаки
---------------------------------------------------------------------------
-- Всё для левой стороны, правая зеркалит. hip, knee, foot: суставы модели; stand: где стоит; at: когда касается по кругу.
local LEGS: { any } = {
	{ key = "A", hip = V3(-0.609, 2.351, -0.784), knee = V3(-1.915, 2.742, -1.277), foot = V3(-2.66, 0, -1.96), stand = V3(-2.75, 0, -2.05), L = 0.05, R = 0.55 },
	{ key = "B", hip = V3(-0.609, 2.22, -0.174), knee = V3(-1.915, 2.742, -0.046), foot = V3(-2.66, 0, 0.13), stand = V3(-3.25, 0, 0.1), L = 0.52, R = 0.02 },
	{ key = "C", hip = V3(-0.609, 2.133, 0.435), knee = V3(-1.915, 2.742, 1.258), foot = V3(-2.66, 0, 2.39), stand = V3(-3.1, 0, 2.5), L = 0, R = 0.5 },
}
local ARM: any = { hip = V3(-0.653, 3.221, -1.698), knee = V3(-1.524, 2.089, -1.959), foot = V3(-0.9, 2.85, -4) } -- плечо, локоть, середина кулака
local FIST = 0.76 -- радиус кулака
local WIDE = V3(-0.6, 1, 0) -- колено смотрит вверх и наружу
local OUTER = V3(-0.75, -0.65, 0.1) -- локоть вниз и наружу
-- lead вдоль кости, side поперёк плоскости сустава: при любом развороте кость не перекручивается.
local function frame(lead: Vector3, side: Vector3): CFrame
	lead = lead.Unit
	local n = (side - lead * side:Dot(lead)).Unit
	return CFrame.fromMatrix(Vector3.zero, lead, n:Cross(lead), n)
end
local function prepare(l: any, pole: Vector3)
	l.one, l.two = l.knee - l.hip, l.foot - l.knee
	local n = (l.foot - l.hip):Cross(pole)
	l.b1, l.b2 = frame(l.one, n):Inverse(), frame(l.two, n):Inverse()
	l.full = l.one.Magnitude + l.two.Magnitude
end
for _, l in LEGS do
	prepare(l, WIDE)
end
prepare(ARM, OUTER)
-- Два звена от S до T: повороты костей в осях земли и куда дотянулись.
local function bend(l: any, S: Vector3, T: Vector3, pole: Vector3, s: number): (CFrame, CFrame, Vector3)
	local d = T - S
	local l1, l2 = l.one.Magnitude * s, l.two.Magnitude * s
	local far = clamp(d.Magnitude, abs(l2 - l1) + 0.06 * s, (l1 + l2) * 0.992)
	local dir = d.Unit
	local along = (far * far + l1 * l1 - l2 * l2) / (2 * far)
	local out = (pole - dir * pole:Dot(dir)).Unit
	local E = S + dir * along + out * sqrt(max(0, l1 * l1 - along * along))
	local reach = S + dir * far
	local n = d:Cross(pole)
	return frame(E - S, n) * l.b1, frame(reach - E, n) * l.b2, reach
end
local function mirror(c: CFrame): CFrame
	local x, y, z, a, b, d, e, f, g, h, i, j = c:GetComponents()
	return CF(-x, y, z, a, -b, -d, -e, f, g, -h, i, j)
end
local function toward(was: CFrame, now: CFrame, most: number): CFrame
	local _, turn = (was:Inverse() * now):ToAxisAngle()
	return if abs(turn) > most then Kit.turn(was, now, most / abs(turn)) else now
end
local LOW, TALL = V3(-3.3, 0.72, -2.6), V3(-2.2, 3.35, -1.85) -- кулак стременем: лежит на снегу и поднят
local STEPS: { [string]: any } = { prowl = { duty = 0.6, lift = 0.7 }, dash = { duty = 0.3, lift = 0.85 } }
function Mantis.finish(o: any, b: any, dt: number)
	local own = b.own
	local low = ease(own.offer or 0) * (1 - ease(b.w.boost or 0)) -- наклонился к гостю, пока тот подходит: иначе кулак не достаёт до снега
	if low > 0 then
		local side: number = own.side or -1
		o.y, o.pitch = (o.y or 0) - 0.33 * low, (o.pitch or 0) - 0.1 * low
		o.x, o.roll = (o.x or 0) * (1 - low) + 0.35 * side * low, (o.roll or 0) * (1 - low) - 0.14 * side * low
	end
	own.adt = (own.adt or 0) + dt
	if dt > 0 then
		own.rate = ((b.phase - (own.phaseWas or b.phase)) % 1) / dt
		own.phaseWas = b.phase
	end
end
-- Кости без прохода через чужую позу: суставы всегда считаются от того места, где тело сейчас.
function Mantis.plant(b: any, _: CFrame)
	local nodes, own, o, s = b.rig.nodes, b.own, b.o, b.s
	local base: CFrame = b.base
	local dt: number = own.adt or 0
	own.adt = 0
	local gait = if b.state == b.gait then STEPS[b.gait] else nil
	-- Гость подходит: кулак уже лёг на снег ступенькой.
	local guest: Vector3? = own.guest
	own.guest = nil
	local near = guest ~= nil and b.info.speed < 22 and ((guest :: Vector3) * FLAT).Magnitude < 11
	if near then
		own.side = if (guest :: Vector3).X < 0 then -1 else 1
	end
	own.offer = clamp((own.offer or 0) + (if near then dt / 0.34 elseif b.state == "boost" then 0 else -dt / 0.5), 0, 1)
	if own.offer > 0 and b.state ~= "boost" and b.state ~= "tap" then
		own.palm = { side = own.side or -1, at = LOW * s, w = ease(own.offer) }
	end
	local trunk, chest = Kit.bone(b, "Body"), Kit.bone(b, "Chest")
	local _, yaw = base:ToEulerAnglesYXZ()
	own.legs = own.legs or {}
	local moving: { [number]: boolean } = {}
	for _, a in own.legs do
		if a.mode == "step" then
			moving[a.set] = true
		end
	end
	for side = -1, 1, 2 do
		local letter = if side < 0 then "L" else "R"
		local function flip(v: Vector3): Vector3
			return V3(-side * v.X, v.Y, v.Z)
		end
		local body = if side < 0 then trunk else mirror(trunk)
		for n, l in LEGS do
			local id = l.key .. letter
			local want = clamp(o["q" .. l.key] or 0, 0, 1)
			local S: Vector3 = body * ((l.hip - b.homes.Body / s) * s)
			local off: Vector3 = (o["h" .. l.key] or Vector3.zero) + flip(o["h" .. id] or Vector3.zero)
			local home = (l.stand + off) * s
			local function ground(v: Vector3, late: number): any -- v: от зверя, late: через сколько он там будет
				local p = (CF(base.Position + b.vel * late) * A(0, yaw + clamp(b.turn * late, -0.6, 0.6), 0)) * (flip(v) * FLAT)
				if b.ground then
					local y: number = (b.ground :: any)(p)
					if abs(y - base.Y) < 2.4 then
						p = V3(p.X, y, p.Z)
					end
				end
				return p
			end
			local a = own.legs[id]
			if not a then
				a = { mode = "on", p = ground(home, 0), w = want, u = 1, set = if (n == 2) == (side < 0) then 2 else 1, wait = 0 }
				own.legs[id] = a
			end
			a.loc = flip(base:PointToObjectSpace(a.p))
			local function lift(timed: number?, u0: number?)
				a.mode, a.u, a.dur, a.u0, a.from, a.to = "step", 0, timed, u0, a.loc, nil
				moving[a.set] = true
			end
			if want < 0.5 then
				a.mode = "free"
			elseif a.mode == "free" then
				lift(0.13)
			end
			local full = l.full * s * 0.985
			local long = if gait and (own.rate or 0) > 0.1 then gait.duty / own.rate else 0
			if a.mode == "on" and dt > 0 then
				local lost = (a.loc - S).Magnitude > full
				if gait then
					local u = (b.phase - l[letter]) % 1
					if u > gait.duty and u < 0.93 or lost and u > 0.08 and u < 0.93 then
						lift(nil, u)
					end
				else
					a.wait += dt
					local far = ((a.loc - home) * FLAT).Magnitude
					if (far > 0.5 * s or far > 0.14 * s and b.still > 0.2 or lost) and not moving[3 - a.set] and a.wait > 0.05 then
						lift(0.17)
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
					local u = if gait then (b.phase - l[letter]) % 1 else 1
					local v = if gait then (if u < a.u0 then 1 else (u - a.u0) / (1 - a.u0)) else a.u + dt / 0.12
					a.u = clamp(max(v, a.u), 0, min(1, a.u + dt / 0.05))
					left = if (own.rate or 0) > 0.1 then (1 - a.u) * (1 - a.u0) / own.rate else 0
					if a.u < 0.84 or not a.to then
						a.to = ground(home, left + 0.5 * long)
					end
				end
				local to = flip(base:PointToObjectSpace(a.to))
				local arc = sin(pi * a.u ^ 0.85)
				a.loc = (a.from :: Vector3):Lerp(to, ease(a.u / 0.96)) + V3(-0.2 * s * arc, (if gait then gait.lift else 0.5) * s * arc, 0)
				a.p = base * flip(a.loc)
				if a.u >= 1 then
					a.mode, a.p, a.wait, a.loc = "on", a.to, 0, to
					Kit.hit(b, (if gait == STEPS.dash then 0.55 else 0.18) * s)
					if b.onFoot ~= nil then
						local _ = a.mode
						;(b.onFoot :: any)("Leg" .. id, a.p, yaw, if gait == STEPS.dash then 0.5 else 0.25)
					end
				end
			elseif a.mode == "free" then -- в воздухе нога едет вместе с телом
				local T = body * ((l.stand + off - b.homes.Body / s) * s)
				T = V3(T.X, max(T.Y, -max(0, b.info.up)), T.Z)
				a.loc = a.loc:Lerp(T, 1 - exp(-dt * 16))
				if a.rel then -- от тела, а не от земли: иначе на взлёте ноги отставали бы от него
					a.loc = body * ((a.rel :: Vector3):Lerp(body:PointToObjectSpace(T), 1 - exp(-dt * 14)))
				end
				a.p = base * flip(a.loc)
			end
			a.rel = body:PointToObjectSpace(a.loc)
			local i1, i2 = b.index[`Leg{id}1`], b.index[`Leg{id}2`]
			local g1, g2, tip = bend(l, S, a.loc, body:VectorToWorldSpace(WIDE), s)
			a.gap, a.tip = (tip - a.loc).Magnitude, tip
			local r1, r2 = body.Rotation:Inverse() * g1, g1:Inverse() * g2
			if a.r1 and dt > 0 then
				r1, r2 = toward(a.r1 :: any, r1, 26 * dt), toward(a.r2 :: any, r2, 26 * dt)
			end
			a.r1, a.r2 = r1, r2
			if side > 0 then
				r1, r2 = mirror(r1 :: CFrame), mirror(r2 :: CFrame)
			end
			nodes[i1].rot, nodes[i2].rot = r1, r2
		end
		-- Кулак: c от места в покое, own.palm от земли под зверем.
		local up = if side < 0 then chest else mirror(chest)
		local S: Vector3 = up * ((ARM.hip - b.homes.Chest / s) * s)
		local T: Vector3 = up * ((ARM.foot + (o["c" .. letter] or Vector3.zero) - b.homes.Chest / s) * s)
		local palm = own.palm
		if palm and palm.w > 0 and palm.side == side then
			T = T:Lerp(palm.at, palm.w)
		end
		T = V3(T.X, max(T.Y, FIST * s * 0.9 - max(0, b.info.up)), T.Z)
		local pole = up:VectorToWorldSpace(OUTER + (o["e" .. letter] or Vector3.zero))
		local g1, g2, tip = bend(ARM, S, T, pole, s)
		local i1, i2 = b.index[`Claw{letter}1`], b.index[`Claw{letter}2`]
		local r1, r2 = up.Rotation:Inverse() * g1, g1:Inverse() * g2
		own.arm = own.arm or {}
		local was = own.arm[letter]
		if was and dt > 0 then
			r1, r2 = toward(was[1] :: any, r1, 22.5 * dt), toward(was[2] :: any, r2, 22.5 * dt)
		end
		own.arm[letter] = { r1, r2 }
		own.fist = own.fist or {}
		own.fist[letter] = flip(up * ((ARM.hip - b.homes.Chest / s) * s) + (up.Rotation * r1) * (ARM.one * s + r2 * (ARM.two * s)))
		local _ = tip
		if side > 0 then
			r1, r2 = mirror(r1 :: CFrame), mirror(r2 :: CFrame)
		end
		nodes[i1].rot, nodes[i2].rot = r1, r2
	end
end

---------------------------------------------------------------------------
-- Стоит, крадётся, несётся, летит
---------------------------------------------------------------------------
local function six(o: any, a: number, b: number, c: number)
	o.qA, o.qB, o.qC = a, b, c
end
-- Хвост: lay веер ложится назад, rise всё брюшко вверх, shut веер сложен, wag вбок.
local function tail(o: any, lay: number, rise: number, shut: number, wag: number, late: number)
	o.Spine2 = V3(-0.3 * rise + 0.5 * late, 0.5 * wag, 0)
	o.Spine3 = V3(-0.35 * rise + late, 0.8 * wag, 0)
	o.Spine4 = V3(lay - 0.35 * rise + 1.3 * late, wag, 0)
	o.TailL, o.TailR = V3(0.8 * late, 0, -shut), V3(0.8 * late, 0, shut)
end
-- Глаза на стеблях смотрят каждый сам по себе; lock: оба на одно. side, up: куда.
local function eyes(o: any, t: number, lock: number, side: number, up: number)
	local k = 1 - lock
	o.EyeL = V3(0.3 * k * sin(t * 1.9) + up * lock, 0.5 * k * sin(t * 1.3 + 1) + side * lock, 0.25 * k * sin(t * 1.6))
	o.EyeR = V3(0.3 * k * sin(t * 1.5 + 2) + up * lock, 0.5 * k * sin(t * 2.1) + side * lock, 0.25 * k * sin(t * 1.2 + 3))
end
local function whisk(o: any, back: number, spread: number, t: number)
	for side = -1, 1, 2 do
		local key = if side < 0 then "WhiskL" else "WhiskR"
		o[key .. 1] = V3(back + 0.07 * sin(t * 2.3 + side), side * spread * -1, 0.06 * sin(t * 1.7 + 2 * side))
		o[key .. 2] = V3(0.8 * back + 0.1 * sin(t * 2.3 + side - 0.9), 0, 0)
	end
	o.EarL, o.EarR = V3(0, 0.12 * sin(t * 3.1), 0), V3(0, -0.12 * sin(t * 3.1 + 0.6), 0)
end
local GUARD = V3(0, 0.3, 0.35)
function P.idle(o: any, _: number, i: Kit.Info)
	local t = i.t
	local breath, shift = sin(t * 1.6), sin(t * 0.7)
	six(o, 1, 1, 1)
	o.x, o.y, o.roll = 0.16 * shift, -0.12 + 0.05 * breath, -0.03 * shift
	o.pitch, o.yaw = 0.02 + 0.012 * breath, 0.04 * sin(t * 0.45)
	o.swell = 0.03 * (1 + breath)
	o.nose, o.neck = -0.03 + 0.03 * sin(t * 1.6 - 0.7), 0
	o.look, o.tilt = 0.4 * sin(t * 0.43) + 0.1 * sin(t * 1.3), 0.08 * sin(t * 0.8)
	eyes(o, t, 0, 0, 0)
	whisk(o, 0.05, 0, t)
	tail(o, 0.72 + 0.05 * breath, 0.05, 0.12 + 0.12 * sin(t * 0.9), 0.07 * sin(t * 0.8), 0.03 * sin(t * 1.6 - 1))
	-- Иногда разминает кулаки: короткая двойка в воздух.
	local spar = max(0, sin(t * 0.37 + 0.4)) ^ 10
	for side = -1, 1, 2 do
		local punch = spar * max(0, sin(t * 7 + side * 1.2)) ^ 3
		o[if side < 0 then "cL" else "cR"] = GUARD + V3(0, 0.08 * sin(t * 1.6 - 0.4 + side), 0.05 * sin(t * 1.1 + side)) + V3(0.15, 0.3, -0.9) * punch + V3(0, 0, 0.3 * spar)
	end
end
function P.prowl(o: any, p: number, i: Kit.Info)
	local t = i.t
	six(o, 1, 1, 1)
	o.y = -0.14 + 0.05 * wave(p, 0.35, 2)
	o.x, o.roll, o.yaw = 0.09 * wave(p, 0.3), 0.045 * wave(p, 0.3), 0.045 * wave(p, 0.1)
	o.pitch = 0.02 + 0.02 * wave(p, 0.2, 2)
	o.chest = 0.02 * wave(p, 0.3, 2)
	o.nose = -0.02 + 0.04 * wave(p, 0.45, 2)
	o.look, o.tilt = 0.12 * sin(t * 0.9), -0.04 * wave(p, 0.3)
	eyes(o, t, 0.25, 0, 0)
	whisk(o, 0.2, 0.05, t)
	tail(o, 0.9, 0.1, 0.35 + 0.06 * wave(p, 0.2, 2), 0.1 * wave(p, 0.6), 0.05 * wave(p, 0.55, 2))
	for side = -1, 1, 2 do -- кулаки ходят по очереди, как у боксёра, который пританцовывает
		local k = wave(p, if side < 0 then 0.2 else 0.7)
		o[if side < 0 then "cL" else "cR"] = GUARD + V3(0, 0.1 * k, 0.22 * k)
	end
end
function P.dash(o: any, p: number, i: Kit.Info)
	local t = i.t
	local on = clamp((i.speed - 11) / 17, 0, 1)
	six(o, 1, 1, 1)
	local hop = 0.08 * (0.5 + 0.5 * on) * wave(p, 0.44, 2)
	o.y = -0.24 + hop
	o.pitch = -0.03 - 0.05 * on + 0.03 * wave(p, 0.3, 2)
	o.roll, o.x, o.yaw = 0.035 * wave(p, 0.18), 0.05 * wave(p, 0.18), 0.05 * wave(p, 0.05)
	o.chest = 0.025 * wave(p, 0.42, 2)
	o.nose = 0.05 * on - 0.04 * wave(p, 0.5, 2)
	o.look, o.tilt = -0.03 * wave(p, 0.05), -0.02 * wave(p, 0.18)
	eyes(o, t, 0.45 + 0.3 * on, 0, -0.1 - 0.25 * on)
	whisk(o, 0.35 + 0.45 * on, 0.2 * on, t)
	tail(o, 1.1 + 0.3 * on, 0.25, 0.75 - 0.55 * clamp(i.accel / -30, 0, 1), 0.07 * wave(p, 0.6), 0.022 * wave(p, 0.75, 2)) -- волна бежит к вееру
	for side = -1, 1, 2 do
		local k = wave(p, if side < 0 then 0.1 else 0.6)
		o[if side < 0 then "cL" else "cR"] = V3(0.05, 0.2 + 0.1 * k, 0.75 + 0.22 * k)
	end
end
local FLICK = { { 0, 0 }, { 0.1, 1 }, { 0.2, 1.05 }, { 0.45, -0.25 }, { 0.8, 0 }, { 2, 0 } }
-- Прыжок: хлопнул веером вниз, как раки прыгают от врага, и парит на раскрытом веере, ноги врозь.
function P.air(o: any, _: number, i: Kit.Info)
	local f = i.own.flap or 0.8
	local fall = clamp(-i.vy / 6, 0, 1)
	local near = if i.up <= 0 and f > 0.3 then 1 else ease((3 - i.up) / 2.2) * fall
	local rise = 1 - ease((f - 0.15) / 0.3)
	local flick: number = keys(FLICK, min(f, 2))
	six(o, 0, 0, 0)
	o.pitch = 0.22 * rise - 0.1 * (1 - near) * (1 - rise) + 0.08 * near
	o.y, o.roll = 0.1 * rise - 0.05 * near, 0.04 * sin(i.t * 2.1)
	o.chest = 0.08 * rise
	o.nose = 0.1 * rise - 0.12 * near
	o.look = 0.06 * sin(i.t * 1.7)
	eyes(o, i.t, 0.8, 0, 0.25 * near - 0.2)
	whisk(o, 0.75 - 0.35 * near, 0.3, i.t)
	tail(o, 0.95 + 0.55 * flick, 0.55 - 1.3 * flick, 0.5 * (1 - near) - 0.35 * max(0, flick) - 0.1 * near, 0.05 * sin(i.t * 2.4), 0.05 * sin(i.t * 2.4 - 1))
	local hang = 1 - near
	local kick = 0.16 * sin(i.t * 5.5) * hang
	local push = rise * hang -- отталкиваются, вытянувшись, потом раскидываются
	o.hA = V3(-0.55, 1.5, -1.1) * (hang - push) + V3(0.1, -0.2, 0.3) * push + V3(0, 0.1, -0.2) * near
	o.hB = V3(-0.75, 1.35 + kick, 0.1) * (hang - push) + V3(0.1, -0.25, 0.5) * push
	o.hC = V3(-0.5, 1.15, 1.4) * (hang - push) + V3(0.1, -0.2, 0.7) * push + V3(0, 0.1, -0.15) * near
	o.hAL, o.hAR = V3(0, kick, 0), V3(0, -kick, 0)
	o.hCL, o.hCR = V3(0, -kick, 0), V3(0, kick, 0)
	for side = -1, 1, 2 do
		o[if side < 0 then "cL" else "cR"] = V3(-0.2, 0.75 - 0.2 * near, -0.35 + 0.6 * near):Lerp(V3(0, 0.1, 0.8), rise)
	end
end
function P.land(o: any, p: number, i: Kit.Info)
	P.idle(o, p, i)
	o.y -= 0.4
	o.pitch -= 0.03
	tail(o, 0.9, 0.2, -0.05, 0, 0)
	o.cL, o.cR = V3(-0.25, -0.1, 0.25), V3(-0.25, -0.1, 0.25)
end

---------------------------------------------------------------------------
-- Посадка: кулак стременем
---------------------------------------------------------------------------
local function port(side: number, v: Vector3): Vector3 -- как если бы всё шло с левого бока
	return V3(-side * v.X, v.Y, v.Z)
end
local STEP, LIFT, LET, SAT = 0.24, 0.36, 0.58, 0.98 -- наступил, кулак пошёл вверх, оттолкнулся, сел
function P.boost(o: any, p: number, i: Kit.Info)
	local own = i.own
	local side: number = own.side or -1
	local low: number, load: number = own.low or 0, own.load or 0
	P.idle(o, p, i)
	local calm = 1 - low
	o.x, o.roll, o.yaw = o.x * calm + 0.35 * side * low - 0.3 * side * load, o.roll * calm - side * (0.14 * low - 0.1 * load), o.yaw * calm
	o.y += -0.45 * low + 0.3 * load
	o.pitch += -0.1 * low + 0.1 * load
	o.look = o.look * calm - side * 0.75 * low
	o.nose = -0.12 * low + 0.2 * load
	o.tilt = o.tilt * calm + 0.14 * side * low
	eyes(o, i.t, low, -0.35 * side, 0.15 - 0.3 * load)
	tail(o, 0.5 + 0.35 * low, 0.1 + 0.2 * load, 0.1 - 0.25 * load, 0.15 * side * low, 0)
	local key = if side < 0 then "WhiskL" else "WhiskR" -- усы с дороги
	o[key .. 1], o[key .. 2] = V3(-0.75 * max(low, load), 0.35 * side * low, 0), V3(-0.3 * max(low, load), 0, 0)
	o[if side < 0 then "cR" else "cL"] = GUARD + V3(-0.1, -0.15 * low + 0.45 * load, 0.35 * load)
end
Mantis.board = { long = 1.4, view = 1.9, root = 0.24, free = 0.92, sat = SAT, weight = 6, pose = function(one: any, t: number): (string?, number)
	local own, s = one.body.own, one.body.s
	own.side = one.side
	if t > 0.3 then
		own.offer = 0
	end
	own.low = hill(t, -0.3, 0.02, LIFT + 0.04, LET + 0.3)
	own.load = hill(t, LIFT, LET, LET + 0.06, SAT)
	local up = ease((t - LIFT + 0.03) / 0.36)
	local dip = hill(t, STEP - 0.1, STEP + 0.1, LIFT, LIFT + 0.1)
	own.palm = { side = one.side, at = LOW:Lerp(TALL, up) * s + V3(-0.25 * sin(pi * up), -0.06 * dip, 0) * s, w = max(if t < 0.3 then ease(own.offer or 0) else 0, ease(t / 0.3)) * (1 - ease((t - LET - 0.14) / 0.34)) }
	return if t < SAT then "boost" else nil, 0.14
end }
function Mantis.berth(one: any): CFrame
	local s = one.body.s
	return A(0, -one.side * pi / 2, 0) * CF(-one.side * (1.15 - LOW.X * s), 0, -LOW.Z * s)
end
function Mantis.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local s = b.s
	local ride = Saddle.sit(one)
	local spec = table.clone(ride)
	local o: any = { step = true }
	local start = V3(LOW.X * s - 1.15, 0, LOW.Z * s)
	local sit = ride.hip * k + V3(0, st, 0)
	local fist = port(one.side, b.own.fist[if one.side < 0 then "L" else "R"])
	local top = fist + V3(0, FIST * s, 0)
	-- Наступил, присел вместе с кулаком, кулак вытолкнул, дальше летит сам.
	local go = ease(t / 0.38)
	local stand = top + V3(0, st * (0.8 - 0.12 * hill(t, 0.12, LIFT, LIFT + 0.04, LET) + 0.16 * ease((t - LIFT - 0.06) / 0.14)), 0)
	local hip = (start + V3(0, st - 0.12 * k * hill(t, 0, 0.1, 0.14, 0.26), 0)):Lerp(stand, go)
	local fly = if t < LET then 0 else clamp((t - (one.hipT or LET)) / (SAT - (one.hipT or LET)), 0, 1)
	if t < LET then
		if one.hipAt and t > one.hipT then
			one.hipV = (hip - one.hipAt) / (t - one.hipT)
		end
		one.hipAt, one.hipT = hip, t
	else
		local h = SAT - (one.hipT or LET)
		local v0: Vector3, p0: Vector3 = one.hipV or Vector3.zero, one.hipAt or hip
		local u, uu, uuu = fly, fly * fly, fly * fly * fly
		v0 = V3(clamp(v0.X, -4, 12), clamp(v0.Y, 4, 24), clamp(v0.Z, -4, 8))
		hip = p0 * (2 * uuu - 3 * uu + 1) + v0 * h * (uuu - 2 * uu + u) + sit * (3 * uu - 2 * uuu) + V3(2, -11, 1) * h * (uuu - uu)
	end
	local yaw = -pi / 2 * (1 - ease((t - 0.3) / 0.5))
	local home = ease((fly - 0.72) / 0.28)
	local settle = ease((t - SAT + 0.04) / 0.24)
	local push, air = hill(t, 0.1, 0.24, LIFT, LET), hill(t, LET - 0.08, LET + 0.1, SAT - 0.2, SAT - 0.02)
	local slump = hill(t, SAT - 0.02, SAT + 0.08, SAT + 0.1, SAT + 0.34)
	spec.hip = (hip - V3(0, st, 0)) / k
	spec.lean = V3(0.16 * push - 0.08 * air, yaw, -0.12 * air):Lerp(ride.lean, settle)
	spec.back = V3(0.24 * push - 0.14 * air + 0.34 * slump, 0, 0.1 * air):Lerp(ride.back + V3(0.34 * slump, 0, 0), settle)
	spec.look = V3(yaw, -0.45 * hill(t, 0, 0.1, 0.2, 0.34) + 0.3 * hill(t, LIFT - 0.06, LIFT + 0.1, LET, LET + 0.14) - 0.3 * air, 0):Lerp(ride.look, settle)
	local right, front = V3(cos(yaw), 0, -sin(yaw)), V3(-sin(yaw), 0, -cos(yaw))
	for side = -1, 1, 2 do
		local any: any = spec
		local key, toe = if side < 0 then "lf" else "rf", if side < 0 then "lt" else "rt"
		local to = (ride :: any)[key]
		local goal = V3(to.X * side, to.Y, to.Z) * k
		local foot = start + V3(0, 0, 0.45 * side * k)
		local p: Vector3, lift: number = foot, 0
		if side < 0 then -- левая на кулаке до самого толчка
			local a = clamp((t - 0.02) / (STEP - 0.02), 0, 1)
			p = foot:Lerp(top + V3(-0.08, 0, -0.1) * k, ease(a)) + V3(0, 0.55 * k * sin(pi * a), 0)
			lift = sin(pi * a)
			local off = ease((t - LET) / 0.14)
			p = p:Lerp(hip + (right * -0.75 + front * 0.15 + V3(0, -1.95, 0)) * k, off)
		else -- правая отрывается от снега и махом идёт через спину
			local a = ease((t - 0.2) / 0.24)
			p = foot:Lerp(hip + (right * 0.55 - front * 0.5 + V3(0, -st / k * 0.72, 0)) * k, a)
			lift = a * (1 - a) * 4
			local over = ease((t - LET + 0.05) / 0.2)
			p = p:Lerp(hip + (right * 1.5 - front * 0.55 + V3(0, -0.45, 0)) * k, over)
		end
		p = p:Lerp(goal, home)
		any[key] = V3(p.X * side, p.Y, p.Z) / k
		any[toe] = V3(-yaw * side * (1 - home), 0.3 * lift + 0.5 * air, 0):Lerp((ride :: any)[toe], settle)
	end
	-- Руки: мах на шаге, вверх на толчке, в седле ловит панцирь.
	local swing = hill(t, 0.04, 0.2, LIFT, LET - 0.04)
	spec.lh = V3(0.4, -1.3, -0.3):Lerp(V3(0.5, -0.7, -1.15), swing):Lerp(V3(1.15, 1, -0.2), air)
	spec.rh = V3(0.4, -1.3, -0.3):Lerp(V3(0.5, -1.1, 0.55), swing):Lerp(V3(1.15, 0.8, -0.35), air)
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = ease((t - SAT + 0.1) / 0.16) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = ease((t - SAT + 0.06) / 0.17) }
	local base: CFrame = one.goal
	if t > LIFT + 0.02 and not one.hits.toss then
		one.hits.toss = true
		tools.hear(base.Position, "jump", 1.2, 0.6)
		Fx.burst(base * CF(port(one.side, top)), 8, Mantis.DUST)
	end
	return spec, o
end

---------------------------------------------------------------------------
-- Сход: махом через борт и кулак в кулак
---------------------------------------------------------------------------
local OVER, FEET, BUMP = 0.3, 0.66, 1.02 -- обе ноги за бортом, стоит на снегу, кулаки встретились
local SIDE, FORE, FACE = 4.5, -0.9, 0.62 -- куда спрыгнул и насколько повернулся к голове
function P.tap(o: any, p: number, i: Kit.Info)
	local own = i.own
	local side: number = own.side or -1
	local w: number = own.glance or 0
	P.idle(o, p, i)
	local calm = 1 - w
	o.x, o.roll = o.x * calm + 0.15 * side * w, o.roll * calm + side * 0.05 * (own.press or 0) - 0.05 * side * w
	o.y += -0.14 * (own.press or 0)
	o.look, o.nose = o.look * calm - side * 0.8 * w, -0.05 * w
	o.tilt = o.tilt * calm - 0.12 * side * w
	eyes(o, i.t, w, -0.3 * side, 0.1)
	tail(o, 1.05 - 0.15 * (own.cheer or 0), 0.1, 0.4 - 0.5 * (own.cheer or 0), 0.12 * side * w + 0.1 * (own.cheer or 0) * sin(i.t * 15), 0)
	o[if side < 0 then "cR" else "cL"] = GUARD
end
local function mate(one: any): Vector3 -- где встречаются кулаки, с левого бока
	local k, s = one.doll.k, one.body.s
	return V3(-min(SIDE * s, (one.free or 99) - 1), 0, FORE * s) + V3(sin(FACE), 0, -cos(FACE)) * 1.5 * k + V3(0.3 * k, one.doll.d.stand + 0.65 * k, 0)
end
Mantis.leave = { long = 1.2, off = 0.36, watch = 0.9, feet = FEET, pose = function(one: any, t: number): (string?, number)
	local own, s = one.body.own, one.body.s
	own.side = one.side
	own.press = hill(t, 0.04, 0.2, 0.24, 0.45)
	own.glance = ease((t - 0.1) / 0.4)
	own.cheer = ease((t - BUMP) / 0.1)
	local hit = hill(t, BUMP - 0.02, BUMP + 0.04, BUMP + 0.05, BUMP + 0.16)
	local draw = hill(t, BUMP - 0.3, BUMP - 0.14, BUMP - 0.12, BUMP)
	own.palm = { side = one.side, at = mate(one) + V3(FIST * s + 0.15 + 0.5 * draw + 0.2 * hit, -0.1, -0.12 - 0.5 * draw), w = ease((t - 0.42) / 0.36) }
	return "tap", 0.12
end }
function Mantis.spot(one: any): CFrame
	local s = one.body.s
	return CF(min(SIDE * s, (one.free or 99) - 1) * one.side, 0, FORE * s) * A(0, one.side * FACE, 0)
end
function Mantis.slide(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local s = b.s
	local spot = V3(-min(SIDE * s, (one.free or 99) - 1), 0, FORE * s)
	local ride = Saddle.sit(one)
	local spec = table.clone(ride)
	local o: any = { step = true }
	local sit = ride.hip * k + V3(0, st, 0)
	-- Оперся рукой, перенёс ноги, улетел вбок по дуге через колени зверя.
	local push, span = 0.14, FEET - 0.06
	local x = max(0, t - 0.06)
	local u = min(1, (if x < push then x * x / (2 * push) else x - push / 2) / (span - push / 2))
	local foot = spot + V3(0, st - 0.34 * k, 0)
	local peak = 1.05 * k
	local flat = u * (1.15 - 0.15 * u)
	local hip = sit:Lerp(foot, flat)
	hip = V3(hip.X, sit.Y + (foot.Y - sit.Y) * u * u + 4 * peak * u * (1 - u), hip.Z) -- падает, а не едет
	local squat = hill(t, FEET - 0.02, FEET + 0.09, FEET + 0.12, FEET + 0.34)
	if t > FEET then -- удар гасят колени: таз ещё идёт вниз и возвращается
		local late = t - (one.hipT or FEET)
		local v: Vector3 = one.hipV or Vector3.zero
		hip = (one.hipAt or hip) + V3(clamp(v.X, -14, 0), clamp(v.Y, -24, 0), clamp(v.Z, -6, 2)) * 0.06 * (1 - exp(-late / 0.06))
		hip = hip:Lerp(spot + V3(0, st, 0), ease((late - 0.04) / 0.36))
	else
		if one.hipAt and t > one.hipT then
			one.hipV = (hip - one.hipAt) / (t - one.hipT)
		end
		one.hipAt, one.hipT = hip, t
	end
	local yaw = -FACE * ease((t - 0.18) / 0.5)
	local tuck = hill(t, 0.06, OVER, 0.44, FEET - 0.04)
	local from = 1 - ease(t / 0.2)
	local punch = hill(t, BUMP - 0.12, BUMP, BUMP + 0.05, BUMP + 0.2)
	local draw = hill(t, BUMP - 0.34, BUMP - 0.16, BUMP - 0.14, BUMP - 0.02)
	spec.hip = (hip - V3(0, st, 0)) / k
	spec.lean = V3(0.18 * squat - 0.05 * tuck, yaw, 0.32 * tuck):Lerp(ride.lean, from)
	spec.back = V3(0.1 * tuck + 0.3 * squat + 0.06 * punch, 0.28 * punch - 0.25 * draw, -0.18 * tuck):Lerp(ride.back, from)
	spec.look = V3(yaw - 0.45 * tuck - 0.25 * ease((t - FEET) / 0.2), -0.25 * tuck - 0.1 * squat + 0.06 * punch, 0):Lerp(ride.look, from)
	local right, front = V3(cos(yaw), 0, -sin(yaw)), V3(-sin(yaw), 0, -cos(yaw))
	for w = -1, 1, 2 do
		local any: any = spec
		local key, toe = if w < 0 then "lf" else "rf", if w < 0 then "lt" else "rt"
		local was = (ride :: any)[key]
		local p = V3(was.X * w, was.Y, was.Z) * k
		local a = clamp((t - (if w < 0 then 0.02 else 0.05)) / (if w < 0 then 0.24 else 0.3), 0, 1)
		-- Ноги вместе, поджаты и вынесены за борт; правая проходит над гребнем перед седоком.
		local held = hip + (right * (-1.05 + 0.24 * w) + front * (0.75 - 0.15 * w) + V3(0, -0.75, 0)) * k
		p = p:Lerp(held, ease(a)) + V3(0, (if w > 0 then 1.15 else 0.2) * k * sin(pi * a), 0)
		local down = spot + (right * 0.44 * w + front * (0.1 - 0.12 * w)) * k
		local reach = ease((t - 0.4) / (FEET - 0.4))
		p = p:Lerp(down, reach)
		p = V3(p.X, max(p.Y, 0), p.Z)
		if t > FEET then
			p = down
		end
		any[key] = V3(p.X * w, p.Y, p.Z) / k
		any[toe] = V3(-yaw * w, 0.35 * tuck, 0):Lerp((ride :: any)[toe], from)
	end
	-- Левая рука толкает панцирь последней, после приземления правый кулак встречает кулак зверя.
	local free = V3(1.05, 0.35, -0.1)
	local drop = ease((t - FEET) / 0.2)
	spec.lh = spec.lh:Lerp(free, ease((t - 0.06) / 0.14)):Lerp(V3(0.5, -1.15, -0.45), drop)
	spec.rh = spec.rh:Lerp(free + V3(0.1, 0.35, 0), ease((t - 0.34) / 0.12)):Lerp(V3(0.35, -0.35, -0.6), drop)
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = 1 - ease((t - 0.02) / 0.1) }
	local prop = Kit.grip(b, 1):Lerp(Kit.grip(b, -1), 0.5)
	if t < 0.5 then
		o.rh = { at = prop:Lerp(Kit.grip(b, 1), from), n = V3(0.1, 1, 0.1), w = 1 - ease((t - 0.3) / 0.12) }
	else
		o.rh = { at = mate(one) - right * 0.1 * k - front * (0.55 * draw + 0.1) * k, n = front, w = hill(t, BUMP - 0.3, BUMP - 0.06, BUMP + 0.08, 1.24) }
	end
	if t > BUMP and not one.hits.bump then
		one.hits.bump = true
		local base: CFrame = one.at
		Fx.burst(base * CF(port(one.side, mate(one))), 9, Mantis.DUST)
		tools.hear(base.Position, "bong", 1.9, 0.3)
	end
	return spec, o
end

---------------------------------------------------------------------------
-- Трюк: раунд
---------------------------------------------------------------------------
local LONG = 4.6
local JABS = { { 0.42, -1 }, { 0.68, 1 }, { 0.94, -1 }, { 1.06, 1 }, { 1.18, -1 }, { 1.3, 1 } } -- двойка и серия
local UPPER, BLOW = 1.8, 2.84 -- апперкот в снег, двумя кулаками по глыбе
local CHAMP, DONE = 3.45, 4.15
local AT = V3(0, 3.5, -6.3) -- где глыба в миг удара
local function jab(t: number, side: number): number
	local v = 0
	for n, q in JABS do
		if q[2] == side then
			local quick = n > 2
			v += hill(t, q[1] - 0.06, q[1], q[1] + 0.02, q[1] + (if quick then 0.1 else 0.17)) - 0.4 * hill(t, q[1] - 0.2, q[1] - 0.1, q[1] - 0.08, q[1] - 0.02)
		end
	end
	return v
end
function P.trick(o: any, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	P.idle(o, p, i)
	local calm = 1 - hill(t, 0, 0.2, LONG - 0.4, LONG - 0.02)
	local box = hill(t, 0.04, 0.24, 1.3, 1.5)
	local load = hill(t, 1.36, 1.6, 1.7, UPPER)
	local up = hill(t, UPPER - 0.06, UPPER + 0.08, UPPER + 0.28, UPPER + 0.62)
	local wait = hill(t, UPPER + 0.2, UPPER + 0.6, BLOW - 0.24, BLOW - 0.06)
	local cock = hill(t, BLOW - 0.42, BLOW - 0.16, BLOW - 0.1, BLOW)
	local blow = hill(t, BLOW - 0.06, BLOW, BLOW + 0.12, BLOW + 0.4)
	local recoil = hill(t, BLOW + 0.02, BLOW + 0.22, BLOW + 0.28, BLOW + 0.66)
	local champ = hill(t, CHAMP - 0.3, CHAMP, DONE, LONG - 0.1)
	local l, r = jab(t, -1), jab(t, 1)
	local bounce = abs(sin(t * 8.5)) * (box + 0.8 * champ)
	six(o, 1 - max(up, champ), 1, 1)
	o.x, o.roll = o.x * calm + 0.1 * sin(t * 4.25) * box, o.roll * calm + 0.05 * (l - r) * box + 0.05 * sin(t * 8.5) * champ
	o.y += 0.16 * bounce - 0.55 * load + 0.2 * up - 0.3 * cock + 0.1 * blow - 0.2 * recoil + (0.1 + 0.12 * sin(t * 17)) * champ
	o.z = -0.1 * max(l, r, 0) + 0.4 * load - 0.35 * up + 0.25 * cock - 0.25 * blow + 0.55 * recoil
	o.pitch += -0.14 * load + 0.42 * up + 0.05 * wait - 0.1 * cock + 0.1 * recoil + 0.34 * champ
	o.yaw = o.yaw * calm + 0.13 * (r - l)
	o.chest = 0.1 * up - 0.08 * load + 0.1 * champ
	o.look, o.tilt = o.look * calm + 0.1 * (l - r), o.tilt * calm + 0.14 * sin(t * 5) * champ
	o.nose = o.nose * calm - 0.1 * load + 0.35 * up + 0.5 * wait - 0.25 * cock - 0.05 * blow + 0.1 * champ
	eyes(o, t, calm > 0.98 and 0 or 1 - calm, 0, 0.35 * load - 0.3 * up - 0.45 * wait + 0.15 * cock - 0.25 * champ)
	local wide = 0.5 * blow + 0.35 * champ
	whisk(o, 0.05 - 0.25 * load + 0.5 * max(l, r, up) + 0.7 * blow - 0.1 * champ, 0.2 * champ, t)
	tail(o, 0.55 + 0.3 * load + 0.25 * cock - 0.25 * champ + 0.25 * up, 0.1 - 0.35 * up + 0.3 * load + 0.15 * champ, 0.2 * (1 - wide) - 0.4 * wide, 0.14 * (r - l) + 0.1 * sin(t * 8.5) * champ, 0.05 * sin(t * 8.5 - 1) * box)
	o.swell += 0.12 * cock + 0.12 * champ
	o.hA = V3(-0.1, 1.1, -0.35) * max(up, champ) + V3(0, 0, 0)
	o.hAL, o.hAR = V3(0, 0.25 * sin(t * 12) * champ, 0), V3(0, -0.25 * sin(t * 12) * champ, 0)
	for side = -1, 1, 2 do
		local e = if side < 0 then l else r
		local c: Vector3 = GUARD + V3(0, 0.25, 0.1) * box
		c += V3(-0.3, 0.1, 0) * max(0, -e) * 2 + (if e > 0 then V3(0.25, 0.45, -1.45) * e else V3(0, 0, -1.1) * e)
		c = c:Lerp(V3(0.1, -1.35, 1.25), load) -- отвёл вниз и назад
		c = c:Lerp(V3(0.3, 2.3, -0.1), up) -- вынес вверх
		c = c:Lerp(V3(-0.5, 0.35, 1.35), cock) -- взвёл
		c = c:Lerp(V3(0.5, 0.75, -1.35), blow) -- ударил
		c = c:Lerp(V3(-1.15 + 0.15 * sin(t * 8.5), 2.1 + 0.38 * sin(t * 17 + 1.6 * side), 1.1), champ)
		o[if side < 0 then "cL" else "cR"] = c
		o[if side < 0 then "eL" else "eR"] = V3(-0.6, 0.4, 0.2) * max(cock, champ)
	end
end
Mantis.trick = { long = LONG, sound = (BLOW - 0.05) / LONG, event = "call" }

local HUES = { Color3.fromHex("8CF7E2"), Color3.fromHex("9CCBFF"), Color3.fromHex("FF9BDB"), Color3.fromHex("FFEA9A") }
local HOP: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.45, life = 0.5, speed = 13, spread = 24, gravity = 60 }
local PUFF: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 1.1, life = 0.5, speed = 12, spread = 24, smoke = true, gravity = 6, drag = 1.5 }
local POP: Make.Burst = { color = Color3.fromHex("38F0C8"), color2 = Color3.new(1, 1, 1), size = 0.4, life = 0.3, speed = 14, spread = 180, glow = 1, drag = 3 }
local RAIN: Make.Burst = { color = Color3.fromHex("5CA8FF"), color2 = Color3.fromHex("FFE066"), size = 0.4, life = 1.6, speed = 15, spread = 180, glow = 1, gravity = 9, drag = 1.6 }
local BLUSH: Make.Burst = { color = Color3.fromHex("FF6AC8"), color2 = Color3.fromHex("38F0C8"), size = 0.45, life = 1.4, speed = 11, spread = 180, glow = 1, gravity = 7, drag = 1.4 }
local function wash(at: CFrame, far: number, count: number, each: number, o: Make.Burst)
	for a = 0, count - 1 do
		local way = (a + 0.37) / count * TAU
		Fx.burst(at * CF(sin(way) * far, 0.3, cos(way) * far) * A(0, way, 0) * A(1.25, 0, 0), each, o)
	end
end
-- Глыба сложена из двенадцати осколков: после удара разлетаются они же.
local CHIPS: { any } = {}
for n = 1, 12 do
	local up = 1 - 2 * (n - 0.5) / 12
	local way = n * 2.4
	local dir = V3(sqrt(1 - up * up) * cos(way), up, sqrt(1 - up * up) * sin(way))
	CHIPS[n] = { dir = dir, size = V3(0.62 + 0.16 * sin(n * 5), 2 + 0.45 * sin(n * 3), 0.58), turn = CFrame.lookAt(Vector3.zero, dir) * A(-pi / 2, n, 0), spin = V3(sin(n * 7), cos(n * 4), sin(n * 2.2)) * 7 }
end
local RING = 10
function Mantis.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local k: number, z: number = one.doll.k, b.s
	local own = b.own
	local seat = Kit.seat(b).Position
	if u < 0.02 then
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
	local l, r = jab(t, -1), jab(t, 1)
	local box = hill(t, 0.06, 0.26, 1.36, 1.56)
	local load = hill(t, 1.38, 1.62, 1.72, UPPER)
	local up = hill(t, UPPER - 0.05, UPPER + 0.1, UPPER + 0.3, UPPER + 0.6)
	local wait = hill(t, UPPER + 0.2, UPPER + 0.5, BLOW - 0.24, BLOW - 0.06)
	local cock = hill(t, BLOW - 0.42, BLOW - 0.18, BLOW - 0.1, BLOW)
	local blow = hill(t, BLOW - 0.05, BLOW + 0.02, BLOW + 0.12, BLOW + 0.36)
	local recoil = hill(t, BLOW + 0.04, BLOW + 0.18, BLOW + 0.26, BLOW + 0.62)
	local champ = hill(t, CHAMP - 0.26, CHAMP + 0.04, DONE, LONG - 0.14)
	-- Седок бьёт вместе со зверем: плечо за кулаком, в откате откинулся, потом руки вверх.
	s.back += V3(0.16 * box + 0.3 * load - 0.2 * up + 0.08 * cock + 0.16 * blow - 0.26 * recoil - 0.12 * champ, 0.34 * (r - l), 0.05 * sin(t * 4.25) * box + 0.1 * sin(t * 8.5) * champ)
	s.lean += V3(0.06 * load - 0.14 * up - 0.06 * recoil - 0.1 * champ, 0, 0)
	s.look += V3(0.1 * (l - r), -0.25 * load + 0.25 * up + 0.5 * wait - 0.2 * cock + 0.2 * champ, 0.1 * sin(t * 5) * champ)
	Saddle.rest(one, s, 0.08 * abs(sin(t * 8.5)) * box + 0.16 * up + 0.14 * champ * abs(sin(t * 8.5)))
	for w = -1, 1, 2 do
		local e = if w < 0 then l else r
		local p = V3(0.5 * w, 1.95 + 0.06 * sin(t * 8.5 + w), -0.85) + V3(-0.2 * w, 0.1, -1.35) * max(0, e) + V3(0.1 * w, -0.05, 0.3) * max(0, -e)
		p = p:Lerp(V3(0.65 * w, 1, -0.35), load)
		p = p:Lerp(V3(0.5 * w, if w > 0 then 3.5 else 2.9, -0.95), up)
		p = p:Lerp(V3(0.7 * w, 2.05, -0.35), cock):Lerp(V3(0.32 * w, 2.1, -2.15), blow)
		p = p:Lerp(V3(1.15 * w, 3.55 + 0.15 * sin(t * 17 + w), -0.25), champ)
		hands[if w < 0 then "lh" else "rh"] = { p = seat + p * k, n = V3(0.3 * w, 1, 0.2), on = hill(t, 0.02, 0.26, LONG - 0.4, LONG - 0.14) }
	end
	-- Глыба: вылетела из снега, зависла, упала точно под кулаки.
	local dug = V3(0, -1.6, -5.4) * z
	local hit = AT * z
	if t > UPPER - 0.02 and t < BLOW + 1.15 then
		local q = clamp((t - UPPER) / (BLOW - UPPER), 0, 1)
		local at = dug:Lerp(hit, q) + V3(0, 4 * 7.4 * z * q * (1 - q), 0)
		local turn = A(0.9 * sin(q * 3), q * 5, 0.4 * q)
		local since = max(0, t - BLOW)
		for j, c in CHIPS do
			local p = at + turn * (c.dir * 0.62 * z)
			local r0 = turn * c.turn
			local size = 1
			if since > 0 then
				local go = (turn * c.dir + V3(0, 0.45, -0.9)) * (9 + 3 * sin(j * 5)) * z
				local way = (1 - exp(-since * 2.2)) / 2.2
				p = p + go * way + V3(0, -9 * since * since, 0)
				p = V3(p.X, max(p.Y, 0.15), p.Z)
				r0 = A(c.spin.X * since, c.spin.Y * since, c.spin.Z * since) * r0
				size = 1 - ease((since - 0.55) / 0.55)
			end
			if size > 0.03 then
				local part = tools.prop(one, `chip{j}`, c.size * z * size, base * CF(p) * r0.Rotation, HUES[1 + j % 4])
				part.Material = Enum.Material.Neon
				part.Transparency = 0.12
			else
				tools.bare(one, `chip{j}`)
			end
		end
	else
		for j = 1, #CHIPS do
			tools.bare(one, `chip{j}`)
		end
	end
	-- Волна от удара: пузырь схлопнулся, кольцо разошлось.
	local wash2 = (t - BLOW) / 0.42
	for j = 1, RING do
		if wash2 >= 0 and wash2 < 1 then
			local far = (0.9 + 6.2 * (1 - (1 - wash2) ^ 2.4)) * z
			local a = j / RING * TAU
			local dir = V3(cos(a), sin(a), 0)
			local part = tools.prop(one, `ring{j}`, V3(0.34 * (1 - wash2) + 0.05, 0.2, TAU * far / RING * 0.9), base * CFrame.lookAt(hit + dir * far, hit + dir * far + V3(-sin(a), cos(a), 0)), HUES[1 + j % 4])
			part.Material = Enum.Material.Neon
			part.Transparency = clamp(0.1 + 0.9 * wash2, 0, 1)
		else
			tools.bare(one, `ring{j}`)
		end
	end
	for j, q in JABS do
		on(q[1], function()
			local fist = own.fist[if q[2] < 0 then "L" else "R"]
			Fx.burst(base * CF(fist + V3(0, 0, -FIST * z)), if j > 2 then 5 else 8, POP)
			Fx.burst(base * CF(fist.X, 0.2, fist.Z - 1.6) * A(-1.1, 0, 0), 3, PUFF)
			tools.hear(base.Position, "snow_throw", 1.25 + 0.06 * j, 0.45)
		end)
	end
	on(UPPER, function()
		Fx.burst(base * CF(0, 0.2, -4.6 * z), 16, HOP)
		wash(base * CF(0, 0, -4.8 * z), 1, 8, 4, PUFF)
		tools.hear(base.Position, "snow_out", 0.85, 0.9)
		if one.own then
			Fx.shake(0.15)
		end
	end)
	on(BLOW, function() -- главный миг: щелчок, и глыба стала радугой
		Fx.burst(base * CF(hit), 26, RAIN)
		Fx.burst(base * CF(hit), 18, BLUSH)
		Fx.burst(base * CF(hit), 14, POP)
		wash(base, 2.4, 12, 4, HOP)
		tools.hear(base.Position, "crack", 1, 1)
		tools.hear(base.Position, "glass", 1.1, 0.7)
		Kit.hit(b, 5 * z)
		if one.own then
			Fx.shake(0.35)
		end
	end)
	on(CHAMP, function()
		Fx.burst(base * CF(0, 7 * z, -1), 16, BLUSH)
		tools.hear(base.Position, "win", 1.3, 0.35)
	end)
end
function Mantis.footfall(b: any, name: string, at: Vector3, _: number, _: any)
	local fast = b.info.speed / Mantis.run
	if fast > 0.35 and string.sub(name, 4, 4) ~= "B" then
		Fx.burst(CF(at) * A(0, b.yaw, 0) * CF(0, 0.15, 0.3) * A(0.8, 0, 0), math.ceil(1 + 2 * fast), HOP)
	end
end
function Mantis.flap(one: any, tools: any) -- хлопок веером под себя
	local base: CFrame = one.at
	local down = CF(base.X, base.Y - one.up, base.Z) * base.Rotation
	Fx.burst(down * CF(0, 0.2, 4 * one.body.s) * A(0.5, 0, 0), 12, PUFF)
	Fx.burst(base * CF(0, 1.5, 4), 6, Mantis.DUST)
	tools.hear(base.Position, "bo_push", 1.3, 0.6)
end
function Mantis.thud(one: any, power: number, tools: any)
	wash(one.at, 1.8, 8, 3, PUFF)
	tools.hear(one.at.Position, "bo_fall", 1.35, 0.35 * power)
end
return Mantis :: Kit.Look
