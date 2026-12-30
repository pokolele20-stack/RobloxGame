--!strict
-- Ездок на горке: дошёл до ватрушки и плюхнулся, раскачка, задний толкает с разбега и ныряет животом, спуск, полёт, сугроб, ватрушка сверху, съезд на ровное.
-- Всё считается от секунды дела, одинаково у всех на экране. Тело задаётся серединой таза C и наклоном: ноги и руки от неё.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Hill"))
local Stance = require(script.Parent.Stance)
local Steps = require(script.Parent.Steps)

local Man = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, exp, clamp = math.sin, math.cos, math.pi, math.max, math.min, math.exp, math.clamp
local of, mix, ease = Stance.of, Stance.mix, Stance.ease
local Y = Rules.AT
type Spec = Stance.Spec
export type Body = { k: number, stand: number }
export type Out = { at: CFrame, s: Spec, o: any, name: string, soft: number?, snow: number? }
export type Tube = { at: CFrame, wide: number, high: number } -- wide, high: насколько смята

local function bell(t: number, a: number, b: number, c: number, d: number): number
	return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c)))
end
Man.bell = bell

---------------------------------------------------------------------------
-- Ватрушка
---------------------------------------------------------------------------
Man.HOOP = 1.22 -- столько летит вверх и обратно
Man.POP, Man.SAT = 2.3, 3.0 -- выныривает, сел
Man.SLIDE, Man.DOWN = 3.7, 4.65 -- съезжает, остановился
local function away(i: number): number -- куда смотрит, когда выбрался
	local o = Rules.OUT[i] - Rules.SPOTS[i]
	return math.atan2(-o.X, -o.Z)
end
-- Из сугроба на ровное, w 0…1.
local function down(i: number, w: number): CFrame
	local a, b = Rules.SPOTS[i], Rules.OUT[i]
	local function on(q: number): Vector3
		local p = a:Lerp(b, clamp(q, 0, 1))
		return V3(p.X, Rules.drift(p.X, p.Z), p.Z)
	end
	local p = on(w)
	local way = on(w + 0.04) - on(w - 0.04)
	local flat = (b - a) * V3(1, 0, 1)
	return CFrame.lookAt(p, p + flat.Unit * max(0.2, (way * V3(1, 0, 1)).Magnitude) + V3(0, way.Y, 0))
end
Man.down = down
local function wobble(e: number): CFrame
	local w = 0.34 * exp(-4.5 * e)
	return A(w * cos(17 * e), 0, w * sin(17 * e))
end
-- side: в какую сторону отскакивает мимо.
function Man.tube(n: number, i: number, t: number, roll: number): Tube
	local e = t - Rules.hit(n, i)
	if e < 0 then
		local at, kind, v = Rules.tube(n, i, t)
		if t < Rules.PUSH and i == 1 then -- первая у самого края: клюёт носом, пока раскачивают
			at *= A(-0.16 * bell(t, 0.3, 0.55, 0.6, 0.8) - 0.1 * ease((t - 0.8) / 0.5), 0, 0)
		end
		if kind == "ride" and v > 9 then
			at *= A(0, 0.1 * sin(t * 5.3 + i), 0.03 * sin(t * 31 + i))
		end
		return { at = at, wide = 1, high = 1 }
	end
	local spot = Rules.SPOTS[i]
	local kind, hoop = Rules.ending(roll)
	local yaw = A(0, away(i), 0)
	if kind == "tada" then
		local w = ease(e / 1.15)
		local at = down(i, w)
		return { at = at * wobble(e), wide = 1 + 0.12 * exp(-7 * e), high = 1 - 0.3 * exp(-9 * e) }
	end
	local rest = CF(spot + V3(0, if kind == "neck" then 0 else 0.1, 0)) * yaw
	if not hoop then
		local side = if i == 3 or i == 5 then 1 else -1
		local x, z = spot.X + 4.2 * side, spot.Z - 1.4
		rest = CF(x, Rules.drift(x, z), z) * A(0.25, 0.6 * side, -0.3 * side)
	end
	if e < Man.HOOP then -- взлетела от удара и падает
		local u = e / Man.HOOP
		local p = spot:Lerp(rest.Position, u) + V3(0, 4 * 7.6 * u * (1 - u), 0)
		return { at = CF(p) * rest.Rotation * A(-2 * pi * u * 2, 0, 0.5 * sin(pi * u)), wide = 1, high = 1 }
	end
	local w = e - Man.HOOP
	local squash = 0.34 * exp(-8 * w) * cos(16 * w)
	local at = rest * wobble(w)
	if hoop then
		if e > Man.SAT then -- он плюхнулся в неё, дальше едут вместе
			local s = e - Man.SAT
			squash = 0.3 * exp(-8 * s) * cos(17 * s)
			at = down(i, ease((e - Man.SLIDE) / (Man.DOWN - Man.SLIDE)))
			local ground = CF(spot) * yaw
			at = ground:Lerp(at, ease((e - Man.SLIDE + 0.15) / 0.25)) * A(0, 0, 0.05 * sin(e * 23) * bell(e, Man.SLIDE, Man.SLIDE + 0.2, Man.DOWN - 0.2, Man.DOWN))
		elseif kind == "legs" then -- дрожит вместе с ногами, потом подлетает, пропуская его
			at *= CF(0, 0.12 * max(0, sin(e * 21)) * bell(e, 1.7, 1.8, 2.2, 2.3), 0)
		end
	end
	-- Под конец сдувается
	local out = ease((e - Rules.REST + 0.75) / 0.6)
	return { at = at, wide = (1 + squash * 0.5) * (1 - 0.9 * out ^ 3), high = max(0.04, (1 - squash) * (1 - 0.93 * out)) }
end
-- Ждёт наверху: scoot от места b к месту a.
function Man.parked(i: number, from: number, t: number, plop: number): Tube
	local at = Rules.seat(i)
	if from > 0 then
		at = Rules.seat(from):Lerp(at, ease(t / 0.55))
	end
	local e = t - plop
	local q = if e > 0 then 0.32 * exp(-7 * e) * cos(16 * e) else 0
	return { at = at * A(0.05 * q, 0, 0.1 * q), wide = 1 + 0.45 * q, high = 1 - q }
end

---------------------------------------------------------------------------
-- Тело
---------------------------------------------------------------------------
-- C: середина таза, поворот тела. Стопы дальше считаются от точки под ним.
local function hang(b: Body, c: CFrame): CFrame
	return Y * c * CF(0, -b.stand, 0)
end
-- Сидит в ватрушке: зад в дырке, ноги на бортик.
local function seat(b: Body, tube: CFrame): CFrame
	return tube * CF(0, b.stand - 1.4 * b.k, 0.3 * b.k)
end
local SEAT = of({ lean = V3(-0.22, 0, 0), back = V3(0.18, 0, 0), look = V3(0, 0.08, 0), lh = V3(0.6, -1.05, -0.35), rh = V3(0.6, -1.05, -0.35), lf = V3(0.5, 2.72, -1.8), rf = V3(0.5, 2.72, -1.8), lt = V3(0.25, -0.5, 0), rt = V3(0.25, -0.5, 0) })
local BELLY = of({ look = V3(0, 0.55, 0), lh = V3(0.4, 0.2, -1.2), rh = V3(0.4, 0.2, -1.2), lf = V3(0.45, 0.3, 0.7), rf = V3(0.45, 0.3, 0.7), lt = V3(0.1, 0.6, 0), rt = V3(0.1, 0.6, 0) })
local function grips(tube: CFrame, w: number, o: any): any
	if w > 0.01 then
		o.lh = { at = Y * (tube * V3(-1.93, 1.86, 0)), w = w }
		o.rh = { at = Y * (tube * V3(1.93, 1.86, 0)), w = w }
	end
	return o
end
local function air(): any
	return { sunk = true, quick = true }
end

-- Подошёл сбоку (идёт long) и плюхнулся. Потом ждёт: оглядывается, машет друзьям, ёрзает.
function Man.sit(i: number, from: number, t: number, long: number, start: CFrame, b: Body): Out
	local plop = long + Rules.PLOP
	local tube = Man.parked(i, from, t, if from > 0 then 0.5 else plop).at
	local by = Y * Rules.seat(i) * CF(3.0, 0, 0.3)
	if from == 0 and t < long then
		local w = Steps.go(start, by, clamp((t - 0.04) / (long - 0.1), 0, 1), b.k, 2.9 * b.k, 0.7, 0.45 * b.k, 0.1)
		local crouch = ease((t - long + 0.16) / 0.16)
		local s = of({ hip = V3(0.06 * w.sway, -0.14 + 0.1 * w.bob - 0.5 * crouch, 0), lean = V3(0.14 + 0.2 * crouch, 0, 0.04 * w.sway), back = V3(0.08, 0.2 * w.sway, 0), look = V3(0.5 * crouch, 0.05, 0), lh = V3(0.4, -1.55, -0.75 * w.sway - 0.2):Lerp(V3(0.6, -1.2, 1.1), crouch), rh = V3(0.4, -1.55, 0.75 * w.sway - 0.2):Lerp(V3(0.6, -1.2, 1.1), crouch), lf = w.lf, rf = w.rf, lt = w.lt, rt = w.rt })
		return { at = w.at, s = s, o = { quick = true }, name = "walk", soft = 0.15 }
	end
	local sat = seat(b, tube)
	if from == 0 and t < plop then -- прыжок задом в дырку
		local u = (t - long) / Rules.PLOP
		local a = Rules.seat(i) * CF(3.0, b.stand - 0.64 * b.k, 0.3)
		local p = a.Position:Lerp(sat.Position, u) + V3(0, 4 * 1.7 * u * (1 - u), 0)
		local s = mix(of({ lh = V3(1.2, 1.2, 0), rh = V3(1.2, 1.2, 0), lf = V3(0.5, 0.35, 0.2), rf = V3(0.5, 0.35, -0.1), lt = V3(0, 0.7, 0), rt = V3(0, 0.7, 0) }), SEAT, ease((u - 0.35) / 0.55))
		return { at = hang(b, CF(p) * sat.Rotation * A(0.2 * sin(pi * u), 0, 0.18 * sin(pi * u))), s = s, o = air(), name = "plop", soft = 0.1 }
	end
	local e = if from > 0 then t + 2 else t - plop
	local dip = 0.4 * exp(-6 * e) * cos(15 * e)
	local s: any = table.clone(SEAT)
	local hold = 1
	local o = air()
	-- Манера у каждого своя: первый заглядывает за край, остальные машут и барабанят по бортику
	local c = e % 5
	if from > 0 and t < 0.6 then -- подвинулся: подтягивается ёрзая
		local q = sin(t / 0.6 * pi)
		s.lean += V3(0.35 * sin(t * 18) * q, 0, 0)
	elseif i == 1 then
		local peek = bell(c, 0.5, 0.9, 1.7, 2.1)
		s.lean += V3(0.55 * peek, 0, 0)
		s.back += V3(0.35 * peek, 0, 0)
		s.look += V3(0, -0.45 * peek, 0)
		local call = bell(c, 2.5, 2.85, 4.1, 4.5)
		s.back += V3(0, -0.45 * call, 0)
		s.look += V3(-1.25 * call, 0.1 * call, 0)
		s.rh = (s.rh :: Vector3):Lerp(V3(0.8 + 0.35 * sin(e * 11), 1.35, 0.1), call)
		hold = 1 - call
	else
		local call = bell(c, 0.4 + 0.3 * (i % 3), 0.8 + 0.3 * (i % 3), 1.9, 2.3)
		local drum = bell(c, 2.7, 2.9, 4.0, 4.3)
		local side = if i % 2 == 0 then 1 else -1
		s.lean += V3(0, 0, 0.12 * side * sin(e * 6) * drum)
		s.look += V3(1.1 * side * call, 0, 0.12 * sin(e * 6) * drum)
		s.lh = (s.lh :: Vector3):Lerp(V3(0.9 + 0.3 * sin(e * 12), 1.3, 0), call):Lerp(V3(0.75, -0.85 + 0.35 * sin(e * 16), -0.5), drum)
		s.rh = (s.rh :: Vector3):Lerp(V3(0.75, -0.85 - 0.35 * sin(e * 16), -0.5), drum)
		hold = 1 - max(call, drum)
	end
	s.lf += V3(0, 0.05 * sin(e * 3.3), 0.05 * sin(e * 2.1))
	s.rf += V3(0, -0.05 * sin(e * 3.3), 0)
	if hold > 0 then
		grips(tube, hold * ease((e - 0.05) / 0.25), o)
	end
	return { at = hang(b, sat * CF(0, -dip * 0.8, 0)), s = s, o = o, name = "sit", soft = 0.2 }
end

-- На ватрушке за санями (Tube). tube: где она в мире. side: куда его тянет (-1..1), back: верёвка дёрнула, air: подбросило, duck: ложится под перекладину, joy: ловит монету, reel: закружило, fear: оглядывается на хранителя.
export type Pull = { side: number, back: number, air: number, duck: number, joy: number, reel: number, fear: number, way: number, t: number, arc: number?, turn: number? } -- arc: как быстро ватрушку заворачивает (1 вправо), turn: крутой поворот
function Man.tow(b: Body, tube: CFrame, p: Pull): Out
	local t = p.t
	local s: any = table.clone(SEAT)
	local o = air()
	-- Тело отваливается наружу виража, голова остаётся ровно и смотрит, куда едет.
	s.lean += V3(-0.26 * p.back - 0.5 * p.duck + 0.05 * sin(t * 2.1), 0, 0.42 * p.side)
	s.back += V3(0.3 * p.back - 0.25 * p.duck + 0.12 * p.air, 0.22 * p.side, 0.16 * p.side)
	s.look += V3(-0.55 * p.side, 0.1 + 0.25 * p.duck - 0.2 * p.back, -0.4 * p.side)
	-- Ноги: на рывке вытягивает вперёд, в полёте взлетают, на вираже одна уходит в сторону.
	local arc, turn, abs = p.arc or 0, p.turn or 0, math.abs
	local kick = 0.16 * sin(t * 13) * (1 - turn)
	for _, f in { { "lf", -1 }, { "rf", 1 } } do
		local sgn = f[2] :: number
		s[f[1]] += V3(0.28 * p.air + 0.3 * max(0, p.side * sgn) + 0.12 * p.reel, 0.62 * p.air + 0.18 * p.back + 0.3 * max(0, p.side * sgn) + kick * (0.3 + p.air + p.reel) * sgn, -0.25 * p.back + 0.3 * p.duck)
	end
	-- Крутой поворот: клонится внутрь дуги, ноги отстают и тянутся наружу, свободная рука с наружной стороны держит равновесие. arc приходит с опозданием, поэтому тело догоняет ватрушку.
	local free = ease((abs(arc) - 0.12) / 0.6) * (1 - p.duck) * (1 - p.fear)
	if arc ~= 0 then
		s.lean += V3(0, 0, -0.26 * arc)
		s.back += V3(0.06 * abs(arc), -0.16 * arc, -0.1 * arc)
		s.look += V3(-0.25 * arc, 0, 0.16 * arc)
		s.lf += V3(0.4 * arc, 0.12 * abs(arc), 0.1 * abs(arc))
		s.rf += V3(-0.4 * arc, 0.12 * abs(arc), 0.1 * abs(arc))
		local key = if arc > 0 then "lh" else "rh"
		s[key] = (s[key] :: Vector3):Lerp(V3(1.35, 0.2 + 0.25 * abs(arc), 0.15), free)
	end
	-- Закружило: голова болтается по кругу.
	s.look += V3(0.35 * sin(t * 11), 0.22 * cos(t * 11), 0.3 * sin(t * 11)) * p.reel
	-- Хранитель близко: через плечо назад, не отпуская бортик той рукой, что впереди.
	s.back += V3(0, 0.55 * p.way * p.fear, 0)
	s.look += V3(1.25 * p.way * p.fear, 0.12 * p.fear, 0)
	-- Монета: тянется рукой с той стороны, откуда она пришла.
	local reach = p.joy * (1 - p.duck) * (1 - p.fear) * (1 - turn)
	local right = p.side >= 0
	if reach > 0 then
		local key = if right then "rh" else "lh"
		s[key] = (s[key] :: Vector3):Lerp(V3(1.15, 1.25 + 0.15 * sin(t * 18), -0.35), reach)
		s.back += V3(0, if right then -0.3 * reach else 0.3 * reach, 0)
	end
	local function grip(x: number, w: number): any
		return { at = tube * V3(x, 1.86, 0), w = max(0.001, w) }
	end
	o.lh = grip(-1.93, (if right then 1 else 1 - reach) * (if arc > 0 then 1 - free else 1))
	o.rh = grip(1.93, (if right then 1 - reach else 1) * (if arc < 0 then 1 - free else 1))
	return { at = seat(b, tube) * CF(0, 0.55 * p.air - 0.12 * p.back, 0.35 * p.back) * CF(0, -b.stand, 0), s = s, o = o, name = "tow", soft = 0.15 }
end

local STYLES = { "super", "hurray", "cling", "star" }
local function style(n: number, i: number, roll: number): string
	return if i == n and n > 1 then "super" elseif n == 1 then STYLES[math.floor(roll * 97) % 4 + 1] else STYLES[(i + math.floor(roll * 13)) % 3 + 2]
end
-- Поза в полёте: середина таза от ватрушки и наклон тела вперёд.
local function flying(kind: string, w: number, b: Body): (Vector3, number, Spec, number)
	if kind == "super" then -- держится за ручки, а сам летит над ней
		local kick = sin(w * 15)
		return V3(0, 3.35, 0.95 * b.k), 1.42, of({ look = V3(0, 0.75, 0), lh = V3(0.5, 0.2, -1.4), rh = V3(0.5, 0.2, -1.4), lf = V3(0.5, 0, 0.35 * kick), rf = V3(0.5, 0, -0.35 * kick), lt = V3(0.1, 0.9, 0), rt = V3(0.1, 0.9, 0) }), 1
	elseif kind == "hurray" then
		return V3(0, b.stand + 0.35, 0.3), -0.25, of({ back = V3(-0.25, 0, 0.1 * sin(w * 9)), look = V3(0, 0.35, 0), lh = V3(0.75, 1.6, 0.25 * sin(w * 13)), rh = V3(0.75, 1.6, -0.25 * sin(w * 13)), lf = V3(1.05, 1.5, -1.35), rf = V3(1.05, 1.5, -1.35) }), 0
	elseif kind == "cling" then -- зажмурился, коленки к носу
		return V3(0, b.stand - 0.15, 0.2), 0.35, of({ back = V3(0.55, 0, 0.05 * sin(w * 40)), look = V3(0, -0.4, 0), lh = V3(-0.62, 0.62, -0.8), rh = V3(-0.62, 0.62, -0.8), lf = V3(0.35, 1.7, -0.75), rf = V3(0.35, 1.7, -0.75) }), 0
	end
	return V3(0, b.stand + 1.7, 0), 0.1, of({ back = V3(-0.2, 0, 0), look = V3(0, 0.1, 0), lh = V3(1.45, 1.0 + 0.3 * sin(w * 12), 0), rh = V3(1.45, 1.0 - 0.3 * sin(w * 12), 0), lf = V3(1.35, 0.35, 0), rf = V3(1.35, 0.35, 0), lt = V3(0.4, 0, 0), rt = V3(0.4, 0, 0) }), 0
end
local function flat(at: CFrame, w: number): CFrame -- наклон ватрушки в полёте тело повторяет не целиком
	local _, yaw = at:ToEulerAnglesYXZ()
	return (CF() * A(0, yaw, 0)):Lerp(at.Rotation, w)
end

-- С толчка до сугроба.
local function drive(n: number, i: number, t: number, roll: number, b: Body): Out
	local tube = Man.tube(n, i, t, roll).at
	local jump = Rules.jump(n, i)
	local belly = i == n and n > 1
	local o = air()
	if belly and t < 1.8 then
		-- Выскочил назад, упёрся, разбежался, нырнул животом
		local home = Rules.seat(i)
		local back = CF(0, 0, 2.85)
		local up = clamp(t / 0.42, 0, 1)
		if t < 0.42 then
			local p = seat(b, tube).Position:Lerp((home * back * CF(0, b.stand - 0.35 * b.k, 0)).Position, up) + V3(0, 4 * 1.5 * up * (1 - up), 0)
			local s = mix(SEAT, of({ lh = V3(0.9, 0.2, -0.8), rh = V3(0.9, 0.2, -0.8), lf = V3(0.6, 0.35, 0.2), rf = V3(0.6, 0.35, -0.5) }), ease(up * 1.3))
			return { at = hang(b, CF(p) * A(-0.2 * sin(pi * up), 0, 0)), s = s, o = o, name = "out", soft = 0.12 }
		end
		local dive = clamp((t - 1.28) / 0.44, 0, 1)
		if dive <= 0 then
			local stop = Man.tube(n, i, 1.36, roll).at * back
			local far = (stop.Position - home.Position - V3(0, 0, 2.85)).Magnitude
			local now = (tube * back).Position
			local function curve(q: number): number -- шаги равные по времени, а путь вместе с ватрушкой растёт
				local p = (Man.tube(n, i, 0.42 + 0.94 * clamp(q, 0, 1), roll).at * back).Position
				return (p - home.Position - V3(0, 0, 2.85)).Magnitude / max(far, 0.1)
			end
			local w = Steps.go(Y * home * back, Y * CF(stop.Position), clamp((t - 0.42) / 0.94, 0, 1), b.k, max(far / 5, 0.1), 0.65, 0.42 * b.k, 0.55, true, curve)
			local push = ease((t - 0.42) / 0.2)
			local s = of({ hip = V3(0, -0.55 + 0.1 * w.bob, -0.35), lean = V3(0.55 * push, 0, 0.05 * w.sway), back = V3(0.12, 0.08 * w.sway, 0), look = V3(0, 0.35, 0), lh = V3(0.2, -0.3, -1.6), rh = V3(0.2, -0.3, -1.6), lf = w.lf, rf = w.rf, lt = w.lt, rt = w.rt })
			local g: any = { quick = true }
			g.lh = { at = Y * (tube * V3(-0.95, 1.35, 1.95)), w = push }
			g.rh = { at = Y * (tube * V3(0.95, 1.35, 1.95)), w = push }
			return { at = Y * CF(now), s = s, o = g, name = "push", soft = 0.14 }
		end
		local a = tube * CF(0, b.stand - 0.5 * b.k, 2.5)
		local z = tube * CF(0, 2.2, 0.8 * b.k)
		local p = a.Position:Lerp(z.Position, ease(dive)) + V3(0, 1.4 * sin(pi * dive) + 0.45 * bell(dive, 0, 0.08, 0.3, 0.6), 0)
		local s = mix(of({ lh = V3(0.4, 0.6, -1.5), rh = V3(0.4, 0.6, -1.5), look = V3(0, 0.4, 0), lf = V3(0.5, 0.75, 0.9), rf = V3(0.5, 1.4, 0), lt = V3(0, 0.8, 0), rt = V3(0, 0.8, 0) }), BELLY, ease(dive))
		return { at = hang(b, CF(p) * tube.Rotation * A(-0.5 - 0.95 * ease(dive * 1.2), 0, 0)), s = s, o = grips(tube, ease((dive - 0.4) / 0.5), o), name = "dive", soft = 0.1 }
	end
	if t < jump.at then
		local d = -tube.Position.Z
		local _, v = Rules.gone(n, t)
		local hop = 0.85 * bell(d, 26, 30, 31, 35) + 0.85 * bell(d, 44, 48, 49, 53)
		local fast = ease((v - 8) / 22)
		if belly then
			local s: any = table.clone(BELLY)
			local kick = sin(t * 12)
			s.lf += V3(0.1 * hop, 0, 0.45 * kick + 0.4 * hop)
			s.rf += V3(0.1 * hop, 0, -0.45 * kick + 0.4 * hop)
			return { at = hang(b, tube * CF(0, 2.2 + 0.7 * hop, 0.8 * b.k) * A(-1.45, 0, 0)), s = s, o = grips(tube, 1, o), name = "belly", soft = 0.12 }
		end
		local s: any = table.clone(SEAT)
		-- Раскачка: назад, вперёд, пошли
		local rock = if t < Rules.PUSH then 0.5 * sin(t / 0.75 * 2 * pi) * (1 - ease((t - 0.7) / 0.1)) + 0.55 * bell(t, 0.72, 0.95, 1.1, 1.5) else 0
		s.lean += V3(rock * 0.8 - 0.28 * fast, 0, 0)
		s.back += V3(rock * 0.5, 0.05 * sin(t * 9), 0)
		s.look += V3(0, 0.1 * fast - 0.2 * rock, 0)
		-- В вираже заваливается внутрь, на кочке подлетает
		s.lean += V3(0, 0, 0.25 * sin(d / Rules.FOOT * 2 * pi) * fast)
		s.lf += V3(0.15 * hop, 0.35 * hop + 0.06 * sin(t * 27), 0)
		s.rf += V3(0.15 * hop, 0.35 * hop - 0.06 * sin(t * 27), 0)
		-- Рука вверх: каждый по очереди, волной по поезду
		local wave = bell(d, 32 - i * 2, 36 - i * 2, 58, 64)
		local free = if i % 2 == 1 then "rh" else "lh"
		s[free] = (s[free] :: Vector3):Lerp(V3(0.6 + 0.25 * sin(t * 14), 1.55, 0.2), wave)
		grips(tube, 1, o)
		o[free].w = 1 - wave
		return { at = hang(b, seat(b, tube) * CF(0, 0.9 * hop + 0.05 * sin(t * 33) * fast, 0)), s = s, o = o, name = "ride", soft = 0.12 }
	end
	-- Полёт
	local w = t - jump.at
	local u = w / jump.long
	local kind = Rules.ending(roll)
	local off, pitch, pose_, hold = flying(style(n, i, roll), w, b)
	local rise = ease(u / 0.28)
	local s: Spec = pose_
	local home = seat(b, tube)
	local rot = flat(tube, 0.5)
	if belly then
		home = tube * CF(0, 2.2, 0.8 * b.k)
		s = mix(BELLY, pose_, rise)
	else
		s = mix(SEAT, pose_, rise)
	end
	local p = home.Position:Lerp(tube.Position + rot * off, rise)
	pitch = (if belly then 1.45 else 0) * (1 - rise) + pitch * rise
	local fall = ease((u - 0.62) / 0.38)
	local to, last = p, pitch
	local end_: Spec = s
	local spot = Rules.SPOTS[i]
	if kind == "legs" then -- ныряет головой
		to, last = spot + V3(0, 1.5, 0.9), 2.75
		end_ = of({ look = V3(0, 0.2, 0), lh = V3(0.35, 1.7, -0.2), rh = V3(0.35, 1.7, -0.2), lf = V3(0.45, 0.4, 0.5), rf = V3(0.45, 0.1, -0.3), lt = V3(0, 0.6, 0), rt = V3(0, 0.6, 0) })
	elseif kind == "neck" then -- солдатиком
		to, last = spot + V3(0, b.stand + 0.2, 0.4), 0
		end_ = of({ look = V3(0, -0.4, 0), lh = V3(0.7, 1.7, 0), rh = V3(0.7, 1.7, 0), lf = V3(0.35, 0, 0), rf = V3(0.35, 0.25, 0), lt = V3(0, 0.7, 0), rt = V3(0, 0.7, 0) })
	else -- встал на ватрушку ногами
		to, last = (tube * CF(0, 1.5 + b.stand - 0.7 * b.k, 0)).Position, 0.1
		end_ = of({ hip = V3(0, -0.5, 0), lf = V3(1.4 / b.k, 0.5, 0.25), rf = V3(1.4 / b.k, 0.5, -0.25), lh = V3(1.5, 0.3, 0), rh = V3(1.5, 0.3, 0) })
	end
	p, pitch = p:Lerp(to, fall), pitch + (last - pitch) * fall
	s = mix(s, end_, fall)
	if hold > 0 then
		grips(tube, rise * (1 - ease((u - 0.55) / 0.12)), o)
	end
	return { at = hang(b, CF(p) * rot * A(-pitch, 0, 0)), s = s, o = o, name = "fly", soft = 0.1 }
end

-- В сугробе. e: секунда от удара.
local function stuck(n: number, i: number, t: number, roll: number, b: Body): Out
	local e = t - Rules.hit(n, i)
	local spot = Rules.SPOTS[i]
	local yaw = A(0, away(i), 0)
	local kind, hoop = Rules.ending(roll)
	local o = air()
	local out = Rules.OUT[i]
	local done = CF(out) * yaw * CF(0, 0, -2.9)
	if kind == "tada" then
		local tube = Man.tube(n, i, t, roll).at
		if e < 1.15 then -- едет стоя, руки ловят воздух
			local s = of({ hip = V3(0, -0.55, 0), lean = V3(0.1 + 0.18 * sin(e * 9), 0.9 * ease(e / 0.3), 0.2 * sin(e * 11)), back = V3(0.15, 0, 0.2 * sin(e * 11 + 1)), look = V3(0, 0, 0), lh = V3(1.5, 0.5 + 0.7 * sin(e * 15), 0.2), rh = V3(1.5, 0.5 - 0.7 * sin(e * 15), 0.2), lf = V3(0.7 / b.k, 0, -1.25 / b.k), rf = V3(0.7 / b.k, 0, 1.25 / b.k) })
			return { at = Y * tube * CF(0, 1.42, 0), s = s, o = o, name = "surf", soft = 0.14 }
		end
		local u = clamp((e - 1.15) / 0.42, 0, 1)
		if u < 1 then
			local p = (CF(out) * CF(0, 1.42 + b.stand - 0.5, 0)).Position:Lerp((done * CF(0, b.stand - 0.7 * b.k, 0)).Position, u) + V3(0, 4 * 1.6 * u * (1 - u), 0)
			return { at = hang(b, CF(p) * yaw * A(0.3 * sin(pi * u), 0, 0)), s = of({ lh = V3(1.2, 1.3, 0), rh = V3(1.2, 1.3, 0), lf = V3(0.6, 0.5, 0.3), rf = V3(0.6, 0.6, -0.2) }), o = o, name = "off", soft = 0.12 }
		end
		local q = e - 1.57
		local s: any = Stance.play({
			hip = { { 0, V3(0, -0.7, 0) }, { 0.12, V3(0, -1.0, 0) }, { 0.45, V3(0, 0.05, 0) }, { 1.1, V3(0, 0, 0) }, { 1.5, V3(0, 0, 0) } },
			back = { { 0, V3(0.3, 0, 0) }, { 0.45, V3(-0.25, 0, 0) }, { 1.0, V3(-0.2, 0, 0) }, { 1.4, V3(0, 0, 0) } },
			look = { { 0, V3(0, -0.2, 0) }, { 0.45, V3(0, 0.35, 0) }, { 1.1, V3(0, 0.2, 0) } },
			lh = { { 0, V3(1.2, -0.6, 0.5) }, { 0.45, V3(1.1, 1.6, 0) }, { 1.0, V3(1.15, 1.5, 0) }, { 1.4, V3(0.4, -1.8, 0) } },
			rh = { { 0, V3(1.2, -0.6, 0.5) }, { 0.45, V3(1.1, 1.6, 0) }, { 1.0, V3(1.15, 1.5, 0) }, { 1.4, V3(0.4, -1.8, 0) } },
			lf = { { 0, V3(0.65, 0, 0) } }, rf = { { 0, V3(0.65, 0, -0.1) } },
		}, q)
		return { at = Y * done, s = s, o = { quick = true }, name = "tada", soft = 0.1 }
	end
	if e < Man.POP then
		local deep = if e < 0.16 then 1 - e / 0.16 else 0
		local bob = 0.45 * exp(-7 * max(0, e - 0.16)) * sin(max(0, e - 0.16) * 14)
		local tug = bell(e, 1.75, 1.9, 2.0, 2.28) -- тужится перед рывком
		if kind == "legs" then
			local c = CF(spot + V3(0, -0.6 + 2.1 * deep + bob - 0.25 * tug, 0.9 * deep)) * yaw * A(-(2.75 + (pi - 2.75) * (1 - deep)), 0, 0.12 * sin(e * 5))
			-- Дрыгает; шлёпнулась ватрушка: замер, подумал, дрыгает снова
			local land = Man.HOOP
			local calm = if hoop then bell(e, land - 0.03, land + 0.06, land + 0.32, land + 0.5) else 0
			local a = 1 - calm
			local f = 11 + 6 * tug
			local s = of({ look = V3(0, 0, 0), lh = V3(0.6, 1.4, -0.3), rh = V3(0.6, 1.4, -0.3), lf = V3(0.28 + 0.4 * a * (1 - tug), 0.1 + 0.55 * a * max(0, sin(e * f)), 0.95 * a * sin(e * f + 0.8)), rf = V3(0.28 + 0.4 * a * (1 - tug), 0.1 + 0.55 * a * max(0, -sin(e * f)), -0.95 * a * sin(e * f + 0.8)), lt = V3(0.3, 0.7 * (1 - calm), 0), rt = V3(0.3, 0.7 * (1 - calm), 0) })
			return { at = hang(b, c), s = s, o = o, name = "legs", soft = 0.08 }
		end
		-- По шею: голова и руки снаружи, крутит головой, ватрушка легла воротником
		local c = CF(spot + V3(0, -0.2 * b.k + (b.stand + 0.4) * deep + bob * 0.7 + 0.35 * tug, 0.4 * deep)) * yaw
		local hit = bell(e, Man.HOOP, Man.HOOP + 0.06, Man.HOOP + 0.12, Man.HOOP + 0.4)
		local flap = sin(e * 13) * (0.35 + 0.6 * tug)
		local up = if hoop then bell(e, 0.75, 0.95, Man.HOOP - 0.04, Man.HOOP + 0.03) else 0 -- увидел, что летит сверху
		local s = of({ look = V3(0.95 * sin(e * 5.2) * (1 - up) * (1 - hit), 0.1 + 0.9 * up - 0.5 * hit, 0.15 * sin(e * 5.2)), lh = V3(1.35, 0.75 + flap * 0.5, -0.35):Lerp(V3(0.2, 1.35, -0.5), up), rh = V3(1.35, 0.75 - flap * 0.5, -0.35):Lerp(V3(0.2, 1.35, -0.5), up), lf = V3(0.4, 0, 0), rf = V3(0.4, 0, 0) })
		return { at = hang(b, c), s = s, o = o, name = "neck", soft = 0.12, snow = 1 }
	end
	-- Вынырнул свечкой, сел, отряхнул голову
	local ground = CF(spot) * yaw
	local sit = if hoop then seat(b, ground) else ground * CF(0, b.stand - 1.75 * b.k, 0)
	local SIT: Spec = if hoop then SEAT else of({ lean = V3(-0.1, 0, 0), back = V3(0.2, 0, 0), lh = V3(0.9, -1.4, 0.7), rh = V3(0.9, -1.4, 0.7), lf = V3(0.7, 1.75, -1.75), rf = V3(0.7, 1.75, -1.75), lt = V3(0.35, -0.7, 0), rt = V3(0.35, -0.7, 0) })
	if e < Man.SAT then
		local u = (e - Man.POP) / (Man.SAT - Man.POP)
		local low = spot + V3(0, if kind == "legs" then -0.6 else -0.2 * b.k, 0)
		local p = low:Lerp(sit.Position, u) + V3(0, 4 * 3.1 * u * (1 - u), 0)
		local spin = if kind == "legs" then A(-pi - pi * ease(u * 1.1), 0, 0) else A(0, 2 * pi * ease(u), 0)
		local s = mix(of({ lh = V3(1.3, 0.8, 0), rh = V3(1.3, 0.8, 0), lf = V3(0.6, 0.5, -0.3), rf = V3(0.6, 0.6, 0.2), lt = V3(0, 0.5, 0), rt = V3(0, 0.5, 0) }), SIT, ease((u - 0.45) / 0.5))
		return { at = hang(b, CF(p) * yaw * spin), s = s, o = o, name = "pop", soft = 0.1, snow = 1 }
	end
	local ride = ease((e - Man.SLIDE) / (Man.DOWN - Man.SLIDE))
	if e < Man.DOWN + 0.12 then
		local tube = if hoop then Man.tube(n, i, t, roll).at else (ground:Lerp(down(i, ride), ease((e - Man.SLIDE + 0.15) / 0.25)))
		local c = if hoop then seat(b, tube) else tube * CF(0, b.stand - 1.75 * b.k, 0)
		local q = e - Man.SAT
		local dip = 0.4 * exp(-7 * q) * cos(15 * q)
		local s: any = table.clone(SIT)
		-- Мотает головой, как пёс, снег летит; потом руки вверх и вниз с горки
		local shake = bell(q, 0.18, 0.26, 0.5, 0.62)
		s.look += V3(0.85 * sin(q * 34) * shake, -0.35 * shake + 0.1, 0.3 * sin(q * 34 + 1) * shake)
		s.back += V3(0.25 * shake, 0.3 * sin(q * 34 + 0.5) * shake, 0)
		local whee = bell(e, Man.SLIDE - 0.1, Man.SLIDE + 0.15, Man.DOWN - 0.15, Man.DOWN + 0.1)
		s.lean += V3(-0.25 * whee + 0.3 * bell(e, Man.DOWN - 0.12, Man.DOWN, Man.DOWN + 0.02, Man.DOWN + 0.2), 0, 0)
		s.lh = (s.lh :: Vector3):Lerp(V3(0.7, 1.6, 0.2 * sin(e * 14)), whee)
		s.rh = (s.rh :: Vector3):Lerp(V3(0.7, 1.6, -0.2 * sin(e * 14)), whee)
		if hoop then
			grips(tube, 1 - whee, o)
		end
		return { at = hang(b, c * CF(0, -0.7 * dip, 0)), s = s, o = o, name = "sat", soft = 0.12, snow = if q < 0.36 then 1 else nil }
	end
	-- Выпрыгнул из кольца и встал
	local u = clamp((e - Man.DOWN - 0.12) / 0.4, 0, 1)
	local from = CF(out) * yaw
	local c0 = if hoop then seat(b, from) else from * CF(0, b.stand - 1.75 * b.k, 0)
	if u < 1 then
		local p = c0.Position:Lerp((done * CF(0, b.stand - 0.6 * b.k, 0)).Position, u) + V3(0, 4 * 1.3 * u * (1 - u), 0)
		return { at = hang(b, CF(p) * yaw * A(-0.25 * sin(pi * u), 0, 0)), s = mix(SIT, of({ lh = V3(0.9, -0.6, 0.5), rh = V3(0.9, -0.6, 0.5), lf = V3(0.55, 0.6, -0.1), rf = V3(0.55, 0.6, 0) }), ease(u * 1.2)), o = o, name = "hop", soft = 0.12 }
	end
	local q = e - Man.DOWN - 0.52
	local s = of({ hip = V3(0, -0.75 * exp(-7 * q), 0), back = V3(0.4 * exp(-6 * q), 0, 0), look = V3(0.5 * bell(q, 0.05, 0.2, 0.3, 0.5), 0, 0), lh = V3(0.7, -1.3, 0.3):Lerp(V3(0.35, -1.9, 0), ease(q / 0.4)), rh = V3(0.7, -1.3, 0.3):Lerp(V3(0.35, -1.9, 0), ease(q / 0.4)), lf = V3(0.55, 0, -0.1), rf = V3(0.55, 0, 0) })
	return { at = Y * done, s = s, o = { quick = true }, name = "up", soft = 0.1 }
end
function Man.ride(n: number, i: number, t: number, roll: number, b: Body): Out
	return if t < Rules.hit(n, i) then drive(n, i, t, roll, b) else stuck(n, i, t, roll, b)
end

-- Спрыгнул на ходу: вбок с жёлоба, два кувырка, на пузо, встал. at0: секунда поезда.
function Man.spill(n: number, i: number, at0: number, t: number, b: Body): Out
	local tube = Rules.tube(n, i, at0)
	local _, v = Rules.gone(n, at0)
	local p0 = tube.Position
	local d0 = -p0.Z
	local far = min(v * 0.55, max(2, Rules.FOOT + 14 - d0))
	local x1 = p0.X + 7.5
	local u = clamp(t / 1.45, 0, 1)
	local go = 1 - (1 - u) ^ 2
	local x, d = p0.X + (x1 - p0.X) * go, d0 + far * go
	local ground = Rules.ground(d)
	local o = air()
	if u < 1 then
		local hop = 4 * 1.9 * clamp(t / 0.55, 0, 1) * (1 - clamp(t / 0.55, 0, 1)) + 0.5 * math.abs(sin((t - 0.55) * 7)) * (if t > 0.55 then 1 - u else 0)
		local c = CF(x, ground + 1.35 * b.k + hop, -d) * A(-4 * pi * ease(u) - 1.45 * ease((u - 0.8) / 0.2), 0, 0)
		local s = mix(of({ back = V3(0.6, 0, 0), look = V3(0, -0.5, 0), lh = V3(0.1, -0.9, -1.2), rh = V3(0.1, -0.9, -1.2), lf = V3(0.4, 1.5, -1), rf = V3(0.4, 1.4, -1) }), of({ lh = V3(1.2, 1.2, 0), rh = V3(1.2, 1.2, 0), lf = V3(0.7, 0, 0.1), rf = V3(0.7, 0, 0.1), look = V3(0, 0.6, 0) }), ease((u - 0.78) / 0.22))
		return { at = hang(b, c), s = s, o = o, name = "roll", soft = 0.1, snow = if u > 0.4 then 1 else nil }
	end
	local e = t - 1.45
	local w = ease((e - 0.35) / 0.75)
	local at = CF(x, ground, -d)
	local lie = CF(x, ground + 0.55 * b.k, -d) * A(-1.45, 0, 0)
	if w < 1 then
		local c = lie:Lerp(at * CF(0, b.stand - 0.35, 0.2), w)
		local s = mix(of({ lh = V3(1.2, 1.2, 0), rh = V3(1.2, 1.2, 0), lf = V3(0.7, 0, 0.1), rf = V3(0.7, 0, 0.1), look = V3(0.4 * sin(e * 9), 0.6, 0) }), of({ lh = V3(0.7, -1.4, -0.6), rh = V3(0.7, -1.4, -0.6), lf = V3(0.5, 0.35, -0.3), rf = V3(0.5, 0.35, 0.2) }), w)
		return { at = hang(b, c), s = s, o = o, name = "lie", soft = 0.12, snow = if e < 0.9 then 1 else nil }
	end
	return { at = Y * at, s = of({ hip = V3(0, -0.35 * exp(-5 * (e - 1.1)), 0), look = V3(0.6 * sin(e * 12) * bell(e, 1.05, 1.15, 1.3, 1.45), 0, 0) }), o = { quick = true }, name = "stand", soft = 0.12 }
end
return Man
