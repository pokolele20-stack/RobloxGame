--!strict
-- Посадка третьего на ходу (docs/third.md): ждёт у саней с ватрушкой под мышкой, бежит за ними, верёвка кончается, рывок, животом на ватрушку, перекинул ноги, сел.
-- Ватрушка и тело это два груза: верёвка и руки только тянут, остальное тяжесть и снег. Места в осях дороги: x вбок, высота над дорогой, z назад от места старта.
local Balance = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Balance"))
local Cord = require(script.Parent.Cord)
local Double = require(script.Parent.Double)
local Face = require(script.Parent.Face)
local Fx = require(script.Parent.Fx)
local HillMan = require(script.Parent.HillMan)
local Path = require(script.Parent.Path)
local Sound = require(script.Parent.Sound)
local Stance = require(script.Parent.Stance)

local Start = {}
Start.CLOSE, Start.DRAG, Start.EDGE = 9.5, 6, Balance.TRACK_HALF - 3 -- ближе к крюку ватрушку тормозит снег, доля разницы скоростей за секунду, и докуда ей можно вбок
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, exp, max, min, abs, clamp = math.sin, math.cos, math.pi, math.exp, math.max, math.min, math.abs, math.clamp
local ease, of, mix = Stance.ease, Stance.of, Stance.mix
local FLAT = V3(1, 0, 1)

local LONG = 12.3 -- верёвка: от крюка на санях до узла
local TIE = V3(0, 1.4, -2.2) -- узел на ватрушке
local WAIT, SIDE, AWAY = V3(8.8, 0, 7.5), 1.25, 0.7 -- где он ждёт, куда повёрнут и куда отшатнулся
local EARLY = 0.55 -- за столько до конца сцены второго он побежал
local JOG, FAST, PUSH = 9, 17, 60 -- трусцой, во весь дух, разгон
local G = 95
local THROW = 0.3 -- столько выносит ватрушку вперёд
local PULL, LAND, FLIP, DONE = 0.27, 0.42, 1.0, 1.62 -- после рывка: подтягивается, уже на ватрушке, перекидывает ноги, сел

type Foot = { at: Vector3, from: Vector3, yaw: number, was: number, up: number, roll: number, down: boolean }
export type Start = {
	k: number, stand: number, d0: number, t: number, go: number, land: number, kick: number, over: number,
	mode: string, since: number, -- "wait" | "run" | "fly", секунд после рывка
	c: Vector3, v: Vector3, yaw: number, -- середина таза, в беге место на земле
	tube: Vector3, tv: Vector3, turn: Vector3, spin: Vector3, hold: CFrame, -- ватрушка: дно, скорость, наклоны (x нос вверх, y поворот, z крен) и их скорости
	hook: Vector3, hv: Vector3, cord: Cord.Cord, feet: { Foot }, beat: number, hop: number, throw: number, pitch: number, pv: number, way: number, dip: number, dv: number,
	said: { [string]: boolean }, links: { Part }, drawn: { Vector3 }, size: { number }, eye: { Vector3 }, seen: number, fov: number,
}
Start.on = nil :: Start? -- сцена, которую ещё держит камера третьего

local function world(b: Start, p: Vector3): CFrame -- дорога под точкой, начало в самой точке
	return Path.frame(b.d0 - p.Z, p.X, p.Y)
end
Start.world = world
local function toward(a: number, b: number): number
	return (b - a + pi) % (2 * pi) - pi
end

-- d0: где стоят сани, film: сцена второго, d: дублёр третьего.
function Start.new(d0: number, x: number, film: any, stand: number, links: { Part }): Start
	local k = stand / 3
	local at = V3(x, 0, 0) + WAIT
	local hook = V3(x, 2.2, 6.5)
	local yaw = SIDE
	local b: Start = {
		k = k, stand = stand, d0 = d0, t = 0, go = film.over - EARLY, land = film.land, kick = film.kick, over = film.over,
		mode = "wait", since = 0, c = at, v = Vector3.zero, yaw = yaw, tube = at, tv = Vector3.zero, turn = Vector3.zero, spin = Vector3.zero, hold = CFrame.identity,
		hook = hook, hv = Vector3.zero, cord = nil :: any, feet = {}, beat = 0, hop = 0, throw = 0, pitch = 0, pv = 0, way = 0, dip = 0, dv = 0,
		said = {}, links = links, drawn = {}, size = {}, eye = {}, seen = 0, fov = 62,
	}
	for i, side in { -1, 1 } do
		local spot = at + CFrame.Angles(0, yaw, 0) * V3(0.5 * k * side, 0, 0)
		b.feet[i] = { at = spot, from = spot, yaw = yaw, was = yaw, up = 0, roll = 0, down = true }
	end
	-- Верёвка кольцом на снегу между санями и ним.
	b.hold = Start.carry(b)
	local tie = (b.hold * TIE)
	local spots, n = {}, #links + 1
	local ring, r = V3(x + 3, 0.2, 8.6), 0.62
	local lead = (ring + V3(-r, 0, 0) - hook).Magnitude
	for i = 1, n do
		local s = (i - 1) / (n - 1) * LONG
		local a = (s - lead) / r
		spots[i] = if s < lead then hook:Lerp(ring + V3(-r, 0, 0), s / lead) elseif a < 2 * pi + 1.2 then ring + V3(-r * cos(a), 0, r * sin(a)) else (ring + V3(-r * cos(2 * pi + 1.2), 0, r * sin(2 * pi + 1.2))):Lerp(tie, min(1, (a - 2 * pi - 1.2) * r / max(0.1, LONG - lead - (2 * pi + 1.2) * r)))
	end
	b.cord = Cord.new(spots, LONG)
	for _ = 1, 240 do -- улеглась
		Cord.step(b.cord, 1 / 240, hook, tie)
	end
	return b
end

---------------------------------------------------------------------------
-- Ватрушка в руках
---------------------------------------------------------------------------
-- У левого бока, верёвкой вперёд: рука сверху держит ближний край.
local UNDER = CF(-3.66, 0.99, -0.05) * A(0.16, 0.04, 0.16)
local AHEAD = CF(0, 2.35, -3.5) * A(0.4, 0, 0)
local function ground(b: Start): CFrame -- в осях дороги: точка под телом
	return CF(b.c * FLAT) * A(0, b.yaw, 0)
end
function Start.carry(b: Start): CFrame
	local run = clamp(b.v.Magnitude / FAST, 0, 1)
	local bob = 0.16 * run * sin(b.beat * 4 * pi + 0.6) + b.hop + 0.07 * (1 - run) * sin(b.t * 5.2)
	local under = CF(0, bob, 0) * UNDER * A(0.1 * run * sin(b.beat * 2 * pi), 0, 0.1 * run * sin(b.beat * 4 * pi))
	local w = ease(b.throw)
	local at = under:Lerp(CF(0, 0.12 * run * sin(b.beat * 4 * pi + 0.6), 0) * AHEAD, w)
	return ground(b) * (at + V3(-0.7 * sin(pi * w), 0.5 * sin(pi * w), -0.9 * sin(pi * w)))
end

---------------------------------------------------------------------------
-- Мелкий шаг
---------------------------------------------------------------------------
-- Стопа стоит, где поставили, и переносится туда, где тело будет.
local function gait(b: Start, h: number)
	local v = b.v.Magnitude
	local k = b.k
	local step = clamp(1.5 + 0.12 * v, 1.6, 4.2) * k
	local duty = 0.4 - 0.13 * clamp(v / FAST, 0, 1)
	if v > 0.8 then
		b.beat += h * v / (2 * step)
	end
	for i, f in b.feet do
		local side = if i == 1 then -1 else 1
		local u = (b.beat + (i - 1) * 0.5) % 1
		local home = A(0, b.yaw, 0) * V3(0.45 * k * side, 0, 0.35 * k) -- таз позади: он наклонён
		if b.mode == "wait" or v <= 0.8 then
			continue
		elseif u < duty then
			if not f.down then
				f.down, f.up = true, 0
				b.said.step = true
			end
			f.roll = 0.85 * ease((u / duty - 0.55) / 0.45)
			continue
		end
		if f.down then
			f.down, f.from, f.was = false, f.at, f.yaw
		end
		local w = min(1, (u - duty) / (1 - duty) / 0.93) -- на месте чуть раньше: сустав догоняет
		local left = (1 - u) * 2 * step / max(v, 1) -- секунд до опоры
		local goal = b.c * FLAT + b.v * (left + duty * step / max(v, 1)) + home
		local e = ease(w)
		f.at = f.from:Lerp(goal, e)
		f.yaw = f.was + toward(f.was, b.yaw) * e
		f.up = (0.35 + 0.4 * clamp(v / FAST, 0, 1)) * k * sin(pi * w ^ 0.85)
		f.roll = 0.75 * (1 - ease(w / 0.7)) + 0.35 * sin(pi * w)
	end
end

local function run(b: Start, h: number, hook: Vector3, hv: Vector3)
	local t = b.t
	local moving = -hv.Z > 1
	if b.mode == "wait" then
		-- Дорога подпрыгнула: подлетел и развернулся к саням спиной к хранителю.
		local u = clamp((t - b.land) / 0.3, 0, 1)
		b.hop = 4 * 0.95 * u * (1 - u)
		b.yaw = SIDE + (AWAY - SIDE) * ease(u)
		for i, f in b.feet do
			f.at = (b.c * FLAT) + A(0, b.yaw, 0) * V3((0.5 + 0.2 * ease(u)) * b.k * (if i == 1 then -1 else 1), 0, (if i == 1 then -0.35 else 0.35) * ease(u))
			f.yaw, f.up = b.yaw, b.hop * 1.15
		end
		if t >= b.go or moving then
			b.mode, b.hop = "run", 0
			b.beat = 0.62 -- правая уже оторвалась
		end
		return
	end
	-- Бежит вдоль саней. Пока они стоят, вперёд них не уходит.
	local ahead = b.c.Z + 2.5 - (hook.Z - 6.5)
	local want = if moving then FAST else min(JOG, max(0.9, ahead * 3))
	local speed = -b.v.Z
	speed += clamp(want - speed, -PUSH * h, PUSH * h)
	b.v = V3(0, 0, -speed)
	b.c += b.v * h
	b.yaw += toward(b.yaw, 0) * (1 - exp(-9 * h))
	-- Увидел, что верёвка кончается.
	local way = b.hold * TIE - hook
	local left, gone = LONG - way.Magnitude, (hv - b.v):Dot(-way.Unit)
	if b.throw > 0 or moving and gone > 3 and left / gone < THROW * 0.85 then
		b.throw = min(1, b.throw + h / THROW)
	end
	gait(b, h)
end

-- Верёвка держит ватрушку. Возвращает, с какой силой дёрнула.
local function tied(b: Start, hook: Vector3, hv: Vector3): number
	local way = Start.tube(b) * TIE - hook
	local far = way.Magnitude
	if far <= LONG then
		return 0
	end
	local n = way / far
	b.tube -= n * (far - LONG)
	local out = (b.tv - hv):Dot(n)
	if out > 0 then
		b.tv -= n * out
	end
	return max(out, 0)
end

local function fly(b: Start, h: number, hook: Vector3, hv: Vector3)
	b.since += h
	local q, k = b.since, b.k
	-- Ватрушка
	b.tv += V3(0, -G * h, 0)
	b.tube += b.tv * h
	if b.tube.Y <= 0 then
		local hit = -b.tv.Y
		b.tube = b.tube * FLAT
		b.tv = V3(b.tv.X, if hit > 9 then 0.36 * hit else 0, b.tv.Z)
		b.dv -= 0.2 * hit
		if hit > 9 then
			b.said.slap = true
		end
		b.spin += V3(-0.05 * hit, 0, 0.03 * hit)
	end
	if b.tube.Y <= 0.02 then -- снег тормозит, вбок ребро держит сильнее
		local flat = b.tv * FLAT
		if flat.Magnitude > 0.5 then
			b.tv -= flat.Unit * 22 * h
		end
		-- Рывок саней вбок выстреливает ею вперёд: вне колеи снег глубже, вровень с санями она не выезжает. У бровки он сталкивает обратно.
		local over = if b.tube.Z - hook.Z < Start.CLOSE then max(0, hv.Z - b.tv.Z) else 0
		local side = max(0, abs(b.tube.X) - Start.EDGE + 1.5)
		b.tv = V3(b.tv.X * exp(-1.6 * h) - math.sign(b.tube.X) * 140 * side * h, b.tv.Y, b.tv.Z + over * min(1, Start.DRAG * h))
	end
	tied(b, hook, hv)
	local pull = hook - b.tube
	local want = V3(if b.tube.Y > 0.3 then 0.15 else 0, math.atan2(-pull.X, -pull.Z), clamp(-b.tv.X * 0.012, -0.3, 0.3))
	local gap = want - b.turn
	gap = V3(gap.X, toward(b.turn.Y, want.Y), gap.Z)
	b.spin += (gap * 170 - b.spin * 13) * h
	b.turn += b.spin * h
	-- Тело: руки тянут, пока не вытянуты, потом он подтягивается сам.
	b.v += V3(0, -G * h, 0)
	local at = CF(b.tube) * A(0, b.turn.Y, 0)
	if q < PULL then
		local r = b.c + A(0, b.way, 0) * V3(0, cos(b.pitch), -sin(b.pitch)) * 1.3 * k - at * V3(0, 1.86, 0) -- от плеч до ручек
		local far = r.Magnitude
		local e = far - 2.1 * k
		if e > 0 then
			local n = r / far
			b.v -= n * (e * 260 + max(0, (b.v - b.tv):Dot(n)) * 45) * h
		end
	else
		local lie = at * V3(0, 0, 0.8 * k)
		if q > FLIP then -- сел: зад в дырке
			lie = at * V3(0, 0, (0.8 - 0.5 * ease((q - FLIP) / 0.4)) * k)
		end
		local gap2, rel = (lie - b.c) * FLAT, (b.tv - b.v) * FLAT
		local w = 15
		b.v += (gap2 * w * w + rel * 2 * w) * h
	end
	b.c += b.v * h
	-- Лежит на ватрушке: она пружинит.
	local sit = ease((q - FLIP - 0.16) / 0.34) -- отжался, перекинул ноги, осел в дырку
	local rest = b.tube.Y + (2.45 * k + 0.75 * HillMan.bell(q, FLIP - 0.08, FLIP + 0.1, FLIP + 0.14, FLIP + 0.4)) * (1 - sit) + 1.5 * sit
	rest -= 0.9 * max(0, ((b.c - b.tube) * FLAT).Magnitude - 1.3) -- с края съезжает
	if q > 0.12 and b.c.Y < rest then
		b.v += V3(0, ((rest - b.c.Y) * 1300 + (b.tv.Y - b.v.Y) * 72 + G) * h, 0)
	end
	-- Наклон тела: в рывке вытягивает в струну, потом лежит, потом садится.
	local lay = if q < LAND then 1.36 elseif q < FLIP then 1.36 else 1.36 * (1 - ease((q - FLIP) / 0.42))
	b.pv += ((lay - b.pitch) * 420 - b.pv * 30) * h
	b.pitch += b.pv * h
	local line = b.tube - b.c
	local face = if q < PULL then math.atan2(-line.X, -line.Z) else b.turn.Y
	b.way += toward(b.way, face) * (1 - exp(-16 * h))
	b.dv += (-b.dip * 420 - b.dv * 15) * h
	b.dip += b.dv * h
end

-- Середина таза, пока он на ногах.
local function sink(b: Start): number
	local v = clamp(b.v.Magnitude / FAST, 0, 1)
	local low = if b.mode == "wait" then 0.42 * ease((b.t - b.land - 0.24) / 0.12) + 0.05 * (1 - cos(b.t * 6)) else 0.42 * (1 - ease(v * 3)) + v * (0.24 - 0.13 * cos(b.beat * 4 * pi + 0.9))
	return -low
end
local function lean(b: Start): number
	local v = clamp(b.v.Magnitude / FAST, 0, 1)
	return 0.1 * ease((b.t - b.land) / 0.3) + 0.34 * v - 0.25 * ease(b.throw)
end
function Start.pelvis(b: Start): Vector3
	return b.c * FLAT + V3(0, b.stand + sink(b) * b.k + b.hop, 0)
end

local function step(b: Start, h: number, hook: Vector3, hv: Vector3)
	b.t += h
	if b.mode ~= "fly" then
		run(b, h, hook, hv)
		local was = b.hold
		b.hold = Start.carry(b)
		b.tube = b.hold.Position
		b.tv = (b.tube - was.Position) / h
		if b.mode == "run" and (b.hold * TIE - hook).Magnitude >= LONG and -hv.Z > 1 then
			-- Рывок. Он как раз отталкивался: дальше его несёт верёвка.
			b.mode, b.said.yank = "fly", true
			local x, y, z = b.hold:ToOrientation()
			b.turn, b.spin = V3(x, y, z), Vector3.zero
			b.tv = b.v + V3(0, 13, 0)
			b.pitch, b.way = 0.38, b.yaw
			b.c = Start.pelvis(b)
			b.v += V3(0, 21, 0)
			tied(b, hook, hv)
			b.throw = 1
		end
	else
		fly(b, h, hook, hv)
	end
end
-- Ватрушка в осях дороги.
function Start.tube(b: Start): CFrame
	return if b.mode == "fly" then CF(b.tube) * CFrame.fromEulerAnglesYXZ(b.turn.X, b.turn.Y, b.turn.Z) else b.hold
end

---------------------------------------------------------------------------
-- Поза
---------------------------------------------------------------------------
local RIM, NL, NR, L, R = V3(0.36, 1.82, -0.97), V3(-1.05, 1.45, 1.35), V3(1.05, 1.45, 1.35), V3(-1.93, 1.86, 0), V3(1.93, 1.86, 0) -- за что держится: край под рукой, ближний край в замахе, ручки
local FLAG = of({ look = V3(0, 0.75, 0), lf = V3(0.4, 0.05, 0.3), rf = V3(0.4, 0.05, 0.3), lt = V3(0.1, 0.9, 0), rt = V3(0.1, 0.9, 0) })
local BELLY = of({ look = V3(0, 0.6, 0), lf = V3(0.5, 0.35, 0.7), rf = V3(0.5, 0.35, 0.7), lt = V3(0.1, 0.6, 0), rt = V3(0.1, 0.6, 0) })
local TUCK = of({ back = V3(0.35, 0, 0.3), look = V3(0, 0.2, 0), lf = V3(0.2, 2.9, -0.5), rf = V3(1.7, 3.1, -0.6), rh = V3(1.1, 0.75, 0), lt = V3(0, 0.3, 0), rt = V3(0, 0.3, 0) })
local SEAT = of({ lean = V3(-0.22, 0, 0), back = V3(0.3, 0, 0), look = V3(0, 0.05, 0), lf = V3(0.5, 2.95, -1.9), rf = V3(0.5, 2.95, -1.9), lt = V3(0.25, -0.5, 0), rt = V3(0.25, -0.5, 0) })

type Out = { at: CFrame, s: Stance.Spec, o: any, name: string, soft: number }
local function body(b: Start, tube: CFrame, gaze: Vector3?): Out
	local t, k, q = b.t, b.k, b.since
	if b.mode ~= "fly" then
		local v = clamp(b.v.Magnitude / FAST, 0, 1)
		local run = ease(v * 3)
		local at = world(b, b.c * FLAT) * A(0, b.yaw, 0)
		local feet = {}
		for i, f in b.feet do
			local side = if i == 1 then -1 else 1
			local rel = A(0, -b.yaw, 0) * (f.at - b.c * FLAT) / k
			feet[i] = { V3(rel.X * side, f.up / k, rel.Z), V3(side * toward(f.yaw, b.yaw), f.roll, 0) }
		end
		local wave = 1 - ease((t - b.land + 0.05) / 0.12)
		local shy = ease((t - b.land) / 0.25) * (1 - run)
		local beat = sin(b.beat * 2 * pi)
		local s = of({
			hip = V3(0.28 * sin(t * 3.4) * shy, sink(b) + b.hop / k, (0.25 + 0.1 * sin(t * 2.3)) * shy),
			lean = V3(lean(b), 0, 0.05 * beat * run),
			back = V3(0.12 * run + (0.12 + 0.05 * sin(t * 5.2)) * shy, 0.22 * beat * run + (0.35 + 0.2 * sin(t * 3.1)) * shy, -0.1 + 0.025 * sin(t * 31) * shy),
			look = V3(0, 0.1 * run, 0),
			rh = V3(1.3 + 0.35 * sin(t * 12), 1.05, 0.1):Lerp(V3(0.2, -0.5, -1.0), 1 - wave):Lerp(V3(0.35, -1.15 - 0.35 * beat, 0.85 * beat - 0.35), run),
			lf = feet[1][1], rf = feet[2][1], lt = feet[1][2], rt = feet[2][2],
		})
		local w = ease(b.throw * 1.3)
		return { at = at, s = s, name = "foot", soft = 0.12, o = { quick = true, gaze = if run < 0.5 then gaze else nil,
			lh = { at = tube * RIM:Lerp(NL, w), w = 1 }, rh = { at = tube * NR, w = ease((b.throw - 0.3) / 0.5) } } }
	end
	local kick, slide = sin(q * 15), ease(q / 0.2)
	local at = world(b, b.c + V3(0, b.dip * 0.5, 0)) * A(0, b.way, 0) * A(-b.pitch, 0, 0)
	local s: any, right, name
	if q < PULL + 0.06 then
		s = table.clone(FLAG)
		s.lf += V3(0, 0.12 + 0.1 * kick, 0.4 * kick)
		s.rf += V3(0, 0.12 - 0.1 * kick, -0.4 * kick)
		right, name = 1, "flag"
	elseif q < FLIP then
		s = table.clone(BELLY)
		local far = 1 - 0.6 * ease((q - 0.75) / 0.2)
		s.lf += V3(0.12, 0.2 + 0.25 * kick * far, 0.6 * kick * far)
		s.rf += V3(0.12, 0.2 - 0.25 * kick * far, -0.6 * kick * far)
		s.look += V3(0.35 * sin(q * 9), 0, 0.15 * sin(q * 9))
		right, name = 1, "belly"
	else
		local u = (q - FLIP) / 0.42
		s = mix(mix(BELLY, TUCK, ease(u / 0.5)), SEAT, ease((u - 0.45) / 0.55))
		at *= A(0, 0, 0.4 * sin(pi * clamp(u, 0, 1)))
		right, name = 1 - HillMan.bell(u, 0.05, 0.35, 0.75, 1.15), "flip"
	end
	return { at = at * CF(0, -b.stand, 0), s = s, name = name, soft = 0.1, o = { sunk = true, quick = true,
		lh = { at = tube * NL:Lerp(L, slide), w = 1, pole = V3(-0.8, 0.1, 0.8) }, rh = { at = tube * NR:Lerp(R, slide), w = max(right, 0.001), pole = V3(0.8, 0.1, 0.8) } } }
end

---------------------------------------------------------------------------
-- Снег, звук, лицо
---------------------------------------------------------------------------
local WHITE = Color3.new(1, 1, 1)
local function once(b: Start, name: string): boolean
	local new = b.said[name] == true
	b.said[name] = false
	return new
end
local function around(b: Start, d: Double.Double?, tube: CFrame, party: any, mine: boolean)
	local loud = if mine then 1 else 0.45
	if once(b, "step") then
		Fx.burst(world(b, b.c * FLAT) * CF(0, 0.3, 0.6), 4, { color = WHITE, size = 1.3, life = 0.4, speed = 9, smoke = true })
		Sound.play("step", 1.3 + 0.2 * math.random(), 0.5 * loud)
	end
	if once(b, "yank") then
		party.noseV += 1.1 -- сани клюнули задком
		for _, i in { 5, 9, 13, 17 } do -- с верёвки сыплется снег
			local p = b.cord.p[i]
			if p then
				Fx.burst(world(b, p), 3, { color = WHITE, size = 1, life = 0.45, speed = 7, smoke = true })
			end
		end
		Fx.burst(world(b, b.c * FLAT) * CF(0, 0.4, 0.5), 12, { color = WHITE, size = 2.4, life = 0.5, speed = 17, smoke = true })
		Sound.play("snap", 0.9, loud)
		if mine then
			Fx.shake(1.6)
		end
	end
	if once(b, "slap") then
		Fx.burst(tube * CF(0, 0.2, 0), 9, { color = WHITE, size = 2.3, life = 0.45, speed = 18, smoke = true })
		Sound.play("land", 1.2, 0.7 * loud)
	end
	if b.since > LAND and not b.said.belly then
		b.said.belly = true
		Fx.burst(tube * CF(0, 0.4, -1.5), 10, { color = WHITE, size = 2.6, life = 0.5, speed = 20, smoke = true })
		Sound.play("snow_hit", 1, loud)
	end
	if b.since > FLIP + 0.4 and not b.said.sat then
		b.said.sat = true
		b.dv -= 4
		Sound.play("boing", 1.2, 0.6 * loud)
	end
	if d then
		local t, q = b.t, b.since
		Face.set(d, if b.mode == "fly" then (if q < LAND then "scream" elseif q < LAND + 0.2 then "oof" elseif q < FLIP then "scared" elseif q < FLIP + 0.4 then "effort" else "cheer")
			elseif b.mode == "run" then "effort" elseif t < b.land then "grin" elseif t < b.kick then "scared" else "shock")
	end
end

---------------------------------------------------------------------------
-- Кадр
---------------------------------------------------------------------------
-- hook: мировая точка крюка. gaze: на что он смотрит, пока ждёт. pull: поза, с которой дальше поедет Tube. Возвращает место ватрушки и правду, когда сел.
function Start.step(b: Start, dt: number, s: any, party: any, hook: Vector3, d: Double.Double?, doll: Stance.Doll?, gaze: Vector3?, pull: HillMan.Pull, mine: boolean): (CFrame, boolean)
	local local_ = Path.frame(s.d):PointToObjectSpace(hook)
	local to = V3(local_.X, local_.Y, local_.Z - (s.d - b.d0))
	if dt > 0 then
		local from, tie, n = b.hook, Start.tube(b) * TIE, max(1, math.ceil(dt * 240 - 0.01))
		b.hv = (to - from) / dt
		for i = 1, n do
			step(b, dt / n, from:Lerp(to, i / n), b.hv)
		end
		local now, m = Start.tube(b) * TIE, max(1, math.ceil(dt * 120 - 0.01))
		for i = 1, m do
			Cord.step(b.cord, dt / m, from:Lerp(to, i / m), tie:Lerp(now, i / m))
		end
	end
	b.hook = to
	local flat = Start.tube(b)
	local rough = if b.mode == "fly" and flat.Y < 0.05 then 0.05 + 0.12 * abs(sin(b.since * 24)) else if b.mode == "fly" then 0.05 else 0
	local tube = world(b, flat.Position + V3(0, rough, 0)) * flat.Rotation
	local p = b.cord.p
	local last = hook
	-- Дорога под верёвкой почти прямая: хватает двух её мест, у саней и у ватрушки.
	local z0, z1 = to.Z, flat.Z
	local near, far = world(b, V3(0, 0, z0)), world(b, V3(0, 0, z1))
	local long = z1 - z0
	local moved = true
	for i, link in b.links do
		local q = p[i + 1]
		local was = moved
		moved = not b.drawn[i] or (q - b.drawn[i]).Magnitude > 0.01
		if moved then
			b.drawn[i] = q
		end
		local at = near * V3(q.X, q.Y, q.Z - z0)
		if long > 1 then
			at = at:Lerp(far * V3(q.X, q.Y, q.Z - z1), clamp((q.Z - z0) / long, 0, 1))
		end
		if was or moved then -- лежащие звенья не трогаю
			local size = (at - last).Magnitude + 0.12
			if abs(size - (b.size[i] or 0)) > 0.03 then
				b.size[i], link.Size = size, V3(0.35, 0.35, size)
			end
			link.CFrame = CFrame.lookAt((last + at) / 2, at)
		end
		last = at
	end
	around(b, d, tube, party, mine)
	if d and doll then
		local o = body(b, tube, gaze)
		local spec, at = Stance.turnTo(doll, o.name, o.s, dt, o.soft), o.at
		local w = ease((b.since - FLIP - 0.36) / (DONE - FLIP - 0.36))
		if w > 0 then -- дальше его держит Tube: поза перетекает в ту, что там
			local ride = HillMan.tow({ k = b.k, stand = b.stand }, tube, pull)
			at, spec = at:Lerp(ride.at, w), mix(spec, ride.s, w)
		end
		d.root.CFrame = at * CF(0, d.stand, 0)
		Stance.put(doll, at, spec :: Stance.Spec, dt, o.o)
	end
	return tube, b.since >= DONE
end

---------------------------------------------------------------------------
-- Камера третьего: спереди сбоку, на рывке сбоку, потом за ним и на своё место
---------------------------------------------------------------------------
local WAY: { [string]: { any } } = { -- откуда, куда (от его середины) и угол
	wait = { V3(3.4, 2.2, -12.6), V3(-6.4, 2.6, 4.5), 62 },
	run = { V3(8.5, 1.6, -11), V3(-4.5, 1, 1), 62 },
	chase = { V3(12.5, 1.4, -5), V3(-3.4, 0.2, -1.5), 60 },
	fly = { V3(13, 1.2, 3), V3(-1.8, -0.4, -2.8), 58 },
	belly = { V3(9, 4, 11), V3(-0.6, 0, -4), 60 },
}
function Start.view(dt: number, view: CFrame, fov: number): (CFrame, number)
	local b = Start.on :: Start
	local fly = b.mode == "fly"
	b.seen += if fly then dt else 0 -- сцена могла уже отдать его, а камера ещё едет
	local w = WAY[if fly then (if b.seen < 0.5 then "fly" else "belly") elseif b.mode == "wait" then "wait" elseif -b.hv.Z > 1 then "chase" else "run"]
	local mid = if fly then b.c else V3(b.c.X, 3, b.c.Z)
	local e = b.eye
	if #e == 0 then
		e[1], e[2], e[3], e[4], e[5], e[6] = mid, b.v, w[1], Vector3.zero, w[2], Vector3.zero
	end
	local n = max(1, math.ceil(dt * 120))
	local h = dt / n
	for _ = 1, n do
		e[2] += ((mid - e[1]) * 100 + (b.v - e[2]) * 20) * h
		e[1] += e[2] * h
		e[4] += ((w[1] - e[3]) * 30 - e[4] * 11) * h
		e[3] += e[4] * h
		e[6] += ((w[2] - e[5]) * 42 - e[6] * 13) * h
		e[5] += e[6] * h
	end
	b.fov += (w[3] - b.fov) * (1 - exp(-5 * dt))
	local eye, look = e[1] + e[3], e[1] + e[5]
	local at = CFrame.lookAt(world(b, V3(eye.X, max(1.6, eye.Y), eye.Z)).Position, world(b, look).Position)
	local k = ease((b.seen - FLIP + 0.15) / 1.1)
	if k >= 1 then
		Start.on = nil
		return view, fov
	end
	return CFrame.lookAt(at.Position:Lerp(view.Position, k), at.Position:Lerp(view.Position, k) + at.LookVector:Lerp(view.LookVector, k)) * Fx.shakeOffset(dt), b.fov + (fov - b.fov) * k
end
return Start
