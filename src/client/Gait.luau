--!strict
-- Походка обычного персонажа R15: стойка, шаг, трусца, бег, ход в любую сторону, торможение, прыжок и приземление. Только счёт позы,
-- ни одного обращения к игре: кто на экране и когда походка молчит, решает Walk.
-- Фаза растёт от пройденного пути. Стопа, вставшая на землю, запоминает своё место в мире и лежит там, пока нога его достаёт:
-- скользить ей нечем. Таз, грудь, голова и руки догоняют друг друга с опозданием.
local Gait = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, exp, abs, min, max, clamp, sqrt = math.sin, math.cos, math.pi, math.exp, math.abs, math.min, math.max, math.clamp, math.sqrt

-- Мерки тела. base: шарнир таза от середины корня, hips: шарниры ног оттуда же, sole: щиколотка над подошвой, toe: от щиколотки до носка, столько же до пятки.
export type Body = { stand: number, base: Vector3, hips: { Vector3 }, thigh: number, shin: number, sole: number, toe: number }
-- pos и vel: щиколотка от середины корня. Опора: spot, yaw (место носка и поворот стопы в мире), off (остаток высоты, который тает).
-- Перенос: x и u, разница с кривой в начале, тает. Шаг на месте: go.
type Go = { t: number, time: number, from: Vector3, v: Vector3, to: Vector3, yaw: number, lift: number }
type Foot = { down: boolean, early: boolean, spot: Vector3, yaw: number, off: Vector3, since: number, pos: Vector3, vel: Vector3, x: Vector3, u: Vector3, p: Vector3, pv: Vector3, rel: CFrame, go: Go? }
export type Gait = {
	body: Body, clock: number, phase: number, pace: number, slow: Vector3, calm: number, way: number, back: boolean, moving: boolean, air: boolean, fly: number, lead: number, brace: number,
	hip: number, tilt: Vector3, tiltV: Vector3, low: number, lowV: number, sag: number, rise: number, chest: Vector3, look: Vector3, arms: { Vector3 }, feet: { Foot }, out: { [string]: CFrame },
}

-- Кривые ноги в переносе: доля переноса, угол вперёд от отвеса в градусах, длина ноги от полной. Шаг, трусца, бег.
local SWING = {
	{ { 0, -34, 1 }, { 0.18, -44, 0.93 }, { 0.5, -2, 0.8 }, { 0.78, 31, 0.9 }, { 1, 26, 1 } },
	{ { 0, -42, 1 }, { 0.2, -62, 0.93 }, { 0.42, -34, 0.68 }, { 0.6, 18, 0.6 }, { 0.82, 47, 0.84 }, { 1, 30, 1 } },
	{ { 0, -46, 1 }, { 0.13, -78, 1.05 }, { 0.35, -86, 1.04 }, { 0.49, -46, 0.62 }, { 0.6, 12, 0.54 }, { 0.75, 58, 0.82 }, { 0.88, 53, 0.96 }, { 1, 30, 1 } },
}
local SIDES = { "Left", "Right" }
local UP = V3(0, 1, 0)

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function wrap(a: number): number
	return (a + pi) % (2 * pi) - pi
end
-- Смесь трёх: шаг, трусца, бег.
local function mix(e: number, a: number, b: number, c: number): number
	return if e < 1 then a + (b - a) * e else b + (c - b) * (e - 1)
end
-- Наклон в сторону v (вправо и назад в осях корня).
local function toward(v: Vector3): CFrame
	return A(v.Z, 0, -v.X)
end

local function curve(keys: { { number } }, q: number): (number, number)
	local n, i = #keys, 1
	while i < n - 1 and keys[i + 1][1] < q do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local before, after = keys[max(1, i - 1)], keys[min(n, i + 2)]
	local span = b[1] - a[1]
	local u = clamp((q - a[1]) / span, 0, 1)
	local u2, u3 = u * u, u * u * u
	local ka, kb = span / (b[1] - before[1]), span / (after[1] - a[1])
	local h0, h1, h2, h3 = 2 * u3 - 3 * u2 + 1, (u3 - 2 * u2 + u) * ka, 3 * u2 - 2 * u3, (u3 - u2) * kb
	return a[2] * h0 + (b[2] - before[2]) * h1 + b[2] * h2 + (after[2] - a[2]) * h3, a[3] * h0 + (b[3] - before[3]) * h1 + b[3] * h2 + (after[3] - a[3]) * h3
end
-- Нога не распрямляется до щелчка: последние сантиметры берёт мягко.
local function soft(r: number): number
	return if r < 0.94 then r else 0.94 + 0.05 * (1 - exp((0.94 - r) / 0.05))
end
local function hard(r: number): number
	return if r < 0.94 then r else 0.94 - 0.05 * math.log(1 - min(0.98, (r - 0.94) / 0.05))
end
-- Нога в переносе: угол, длина, вбок.
local function swing(e: number, q: number): Vector3
	local i = if e < 1 then 1 else 2
	local a, r = curve(SWING[i], q)
	local a2, r2 = curve(SWING[i + 1], q)
	local w = e - i + 1
	return V3(math.rad(a + (a2 - a) * w), r + (r2 - r) * w, 0)
end

function Gait.new(body: Body, clock: number): Gait
	local feet: { Foot } = {}
	for i = 1, 2 do
		local pos = V3(body.hips[i].X * 1.35, body.sole - body.stand, (i * 2 - 3) * 0.07 * (body.thigh + body.shin))
		feet[i] = { down = false, early = false, spot = Vector3.zero, yaw = 0, off = Vector3.zero, since = 9, pos = pos, vel = Vector3.zero, x = Vector3.zero, u = Vector3.zero, p = V3(0, 1, 0), pv = Vector3.zero, rel = CFrame.identity }
	end
	return {
		body = body, clock = clock, phase = 0, pace = 0, slow = Vector3.zero, calm = 0, way = 0, back = false, moving = false, air = false, fly = 0, lead = 1, brace = 0,
		hip = 0, tilt = Vector3.zero, tiltV = Vector3.zero, low = 0, lowV = 0, sag = 0, rise = 0, chest = Vector3.zero, look = Vector3.zero, arms = { V3(0, 0.2, 0.1), V3(0, 0.2, 0.1) }, feet = feet, out = {},
	}
end

-- at: корень без наклона, vel: скорость, floor: высота земли под ним (nil в воздухе), slope: наклон земли. Всё в осях мира.
function Gait.step(g: Gait, dt: number, at: CFrame, vel: Vector3, floor: number?, slope: Vector3?): { [string]: CFrame }
	dt = clamp(dt, 1e-4, 0.05)
	local b, out = g.body, g.out
	local long = b.thigh + b.shin
	local k = long / 1.78 -- размер против обычного тела: у коренастого шаг короче и чаще
	g.clock += dt
	local function chase(rate: number): number
		return 1 - exp(-dt * rate)
	end

	-- Скорость, её отставший двойник и разница между ними: толчок при старте, упор при остановке, наклон внутрь поворота.
	local flat = V3(vel.X, 0, vel.Z)
	local speed = flat.Magnitude
	g.pace += (speed - g.pace) * chase(22)
	g.slow = g.slow:Lerp(flat, chase(6))
	local root = sqrt(k)
	local v = g.pace / root
	g.calm += (min(speed, g.slow.Magnitude) / root - g.calm) * chase(12)
	local e = clamp((g.calm - 5) / 9, 0, 1) + clamp((g.calm - 14) / 11, 0, 1)
	local go = ease(g.calm / 5)
	local push = at:VectorToObjectSpace(flat - g.slow) / (28 * root)
	local yaw = math.atan2(-at.LookVector.X, -at.LookVector.Z)

	-- Куда едет тело относительно взгляда. Таз доворачивается по ходу, ноги идут по ходу точно, грудь остаётся прямо.
	if speed > 1 then
		local l = at:VectorToObjectSpace(flat)
		local want = math.atan2(l.X, -l.Z)
		g.way = if g.moving then wrap(g.way + wrap(want - g.way) * chase(18)) else want
	end
	g.back = abs(g.way) > (if g.back then 1.4 else 2.0)
	local dir = V3(sin(g.way), 0, -cos(g.way))
	local side = V3(-dir.Z, 0, dir.X)
	local ahead = -dir.Z -- 1 вперёд, -1 спиной
	g.hip += (clamp(-0.85 * (if g.back then wrap(g.way + pi) else g.way), -1.1, 1.1) * go - g.hip) * chase(10)

	local step = k * (v + 2.5) / 3.75
	local contact = k * mix(e, 2.45, 2.6, 2.7)
	local duty = min(0.62, contact / (2 * step))
	local legs = e * clamp(0.75 + 0.6 * ahead, 0.4, 1)

	-- Прыжок и приземление.
	local fall = clamp(-vel.Y / 45, 0, 1)
	local jump = clamp(vel.Y / 45, 0, 1)
	local feet = g.feet
	local kick = vel.Y - g.rise
	g.rise = vel.Y
	if kick > 8 and vel.Y < 8 then -- только удар о землю: при отрыве таз не проседает, иначе колено складывалось за кадр
		g.lowV += min(kick, 60) * 0.5 * k
	end
	local wasAir = g.air
	g.air = floor == nil
	g.fly += ((if g.air then 1 else 0) - g.fly) * chase(if g.air then 24 else 14)
	local moving = speed > (if g.moving then max(1 * root, 0.45 * g.slow.Magnitude) else max(2 * root, 0.8 * g.slow.Magnitude))
	local start, stop = moving and not g.moving and not g.air, g.moving and not moving and not g.air
	g.moving = moving
	if g.air and not wasAir then
		local one, two = feet[1], feet[2]
		g.lead = if one.down ~= two.down then (if one.down then 2 else 1) elseif one.pos:Dot(dir) >= two.pos:Dot(dir) then 1 else 2
		feet[g.lead].down = false
	elseif start then
		-- Корпус валится вперёд, толкается нога, которая сзади; другая сразу выносит колено.
		g.tiltV += dir * (7 * min(1, speed / (8 * root)))
		local rear = if feet[1].pos:Dot(dir) < feet[2].pos:Dot(dir) then 1 else 2
		g.phase = duty * 0.55 - (if rear == 1 then 0 else 0.5)
	end
	if wasAir and not g.air and moving then
		g.phase = if g.lead == 1 then 0 else 0.5
	end
	if moving and not g.air then
		g.phase += speed * dt / (2 * step)
	end
	g.phase %= 1
	local phase = g.phase

	-- Таз: опускается с разгоном, пружинит в опоре, взлетает между шагами. От удара о землю и от прыжка его пробивает вниз.
	local want = (if g.air then 0 else mix(e, 0.002 + 0.1 * go, 0.1, 0.07) * k) + 0.4 * g.brace * k
	g.lowV += ((want - g.low) * 90 - g.lowV * 13.5) * dt
	g.low = min(g.low + g.lowV * dt, 0.6 * long)
	local still = (1 - go) * (1 - g.fly)
	local ground = 1 - g.fly
	local clock = g.clock
	local breath = sin(clock * 1.9)
	local bob = -mix(e, -0.09, 0.11, 0.16) * cos(2 * pi * (phase * 2 - duty * mix(e, 1, 0.8, 0.6))) * go * ground * k
	local lean = mix(e, 0.05 * go, 0.2, 0.44) * (if ahead > 0 then 0.35 + 0.65 * ahead else 0.35 + 0.45 * ahead)
	local shove = push * ((0.45 + 1.2 * clamp(push:Dot(dir) - 0.15, 0, 1) * ground) * min(1, 0.8 / max(0.01, push.Magnitude)))
	shove = shove:Lerp(at:VectorToObjectSpace(g.slow) * (-0.42 / max(1, g.slow.Magnitude)), g.brace)
	-- В повороте кренится внутрь чуть-чуть, а вместе с наклоном вперёд не больше трети прямого угла: иначе корпус ложится, а ноги остаются.
	local aside = shove:Dot(side)
	shove += side * (clamp(aside * 0.6, -0.2, 0.2) - aside)
	local bow = dir * lean * (1 - 0.6 * g.fly) + shove * (1 - 0.7 * g.fly)
	local much = bow.Magnitude
	if much > 0.36 then
		bow *= (0.36 + 0.2 * (1 - exp((0.36 - much) / 0.2))) / much
	end
	local tiltTo = bow + V3(0, 0, -(0.12 * jump + 0.3 * fall) * g.fly - clamp(g.low / long - 0.2, 0, 0.4) * 1.3 * (1 - g.brace))
	g.tiltV += ((tiltTo - g.tilt) * 300 - g.tiltV * 32) * dt
	g.tilt += g.tiltV * dt
	local tilt = g.tilt
	local wave = cos(2 * pi * (phase + 0.03 * e)) -- 1: левая нога впереди
	local sway = -cos(2 * pi * (phase - duty / 2)) * mix(e, 0.1, 0.07, 0.05) * go
	local rest = sin(clock * 0.55)
	local base = b.base + V3((sway + 0.09 * rest * still) * k, bob - g.low - 0.012 * (1 + breath) * still, 0.012) - V3(tilt.X, 0, tilt.Z) * 0.42 * k - push * 0.4 * k
	local rot = toward(tilt * 0.55) * A(0, g.hip - mix(e, 0.16, 0.2, 0.26) * wave * go * ground, 0.5 * sway * go - 0.045 * rest * still)

	local n = if slope then at:VectorToObjectSpace(slope) else UP
	local floorY = (floor or 0) - at.Position.Y
	local function height(p: Vector3): number
		return floorY - (n.X * p.X + n.Z * p.Z) / max(0.3, n.Y)
	end
	local flatFoot = V3(0, b.sole, b.toe)
	local strike = mix(legs, 0.42, 0.15, 0) * max(0, ahead) * go -- шагом нога встаёт с пятки
	-- Щиколотка и стопа в опоре: встаёт с пятки, к концу отрывает её и стоит на носке. Всё вокруг точки, лежащей на земле.
	local function stand(i: number, f: Foot, hip: Vector3): (Vector3, CFrame, number)
		local u = (phase + (if i == 1 then 0 else 0.5)) % 1 / duty
		local ball = at:PointToObjectSpace(f.spot)
		local r = A(0, wrap(f.yaw - yaw), 0)
		local toe = if moving and not g.air then strike * (1 - ease(u / 0.3)) + 0.45 * max(0, -ahead) * ease((u - 0.4) / 0.6) else 0 -- спиной вперёд стопа сходит с пятки
		if toe > 0.01 then
			local s = r * A(toe, 0, 0)
			return ball + r * V3(0, 0, 2 * b.toe) + s * V3(0, b.sole, -b.toe), s, 0
		end
		local far = (hip - (ball + r * flatFoot)).Magnitude
		local heel = if g.air then 0.9 elseif moving then mix(legs, 0.7, 0.9, 1) * clamp(1 + ahead, 0, 1) * ease((min(u, 1) - 0.4) / 0.6) elseif (hip - ball):Dot(dir) > 0 then clamp((far - 0.997 * long) / (b.toe * 0.7), 0, 0.9) else 0
		local s = r * A(-heel, 0, 0)
		return ball + s * flatFoot, s, heel
	end
	-- Опорная нога не достаёт: таз опускается к ней.
	local sag = 0
	if not g.air then
		for i, f in feet do
			if f.down then
				local hip = base + rot * (b.hips[i] - b.base)
				local d = hip - stand(i, f, hip)
				sag = max(sag, d.Y - sqrt(max(0.1, ((if moving then 0.985 else 0.998) * long) ^ 2 - d.X * d.X - d.Z * d.Z)))
			end
		end
	end
	g.sag += (min(sag, 0.5 * long) - g.sag) * chase(40)
	base -= V3(0, g.sag, 0)
	local pelvis = CF(base) * rot
	local rate = if moving then speed / (2 * step) / (1 - duty) else 0
	if stop then
		-- Нога в воздухе упирается впереди, вторая остаётся сзади.
		local reach = 1.35 * k * min(1, g.slow.Magnitude / (24 * root))
		local first = if not feet[1].down and (feet[2].down or feet[1].pos:Dot(dir) > feet[2].pos:Dot(dir)) then 1 elseif not feet[2].down then 2 else 0
		if first == 0 then
			first = if feet[1].pos:Dot(dir) > feet[2].pos:Dot(dir) then 1 else 2
		end
		g.lead = first
		for i, f in feet do
			if not f.down then
				local to = V3(b.hips[i].X * 1.35, 0, 0) + dir * (if i == first then reach else -0.7 * reach)
				f.go = { t = 0, time = if i == first then 0.15 else 0.12, from = f.pos, v = f.vel, to = to, yaw = g.hip, lift = 0 }
			end
		end
	end
	g.brace += ((if moving or g.air then 0 else min(1, g.slow.Magnitude / (18 * root))) - g.brace) * chase(16)
	local busy = false
	for _, f in feet do
		busy = busy or f.go ~= nil or not f.down
	end
	for i, f in feet do
		-- Тело резко развернулось: стопа не остаётся вывернутой.
		if not moving and not g.air and f.down and (abs(wrap(f.yaw - yaw)) > 1.1 or f.pos.Magnitude > 1.25 * b.stand) then
			f.go = { t = 0, time = 0.14, from = f.pos, v = Vector3.zero, to = V3(b.hips[i].X * 1.35, 0, 0), yaw = 0, lift = 0.3 * k }
			f.down, busy = false, true
		end
	end
	if not moving and not g.air and not busy and g.slow.Magnitude < 5 * root then
		-- Стоит, а стопы не на месте (затормозил, повернулся): переступает по одной.
		local worst, who = 0, 0
		for i, f in feet do
			local home = V3(b.hips[i].X * 1.35, 0, (i * 2 - 3) * 0.13 * k)
			local spot = at:PointToObjectSpace(f.spot)
			local miss = max(V3(spot.X - home.X, 0, spot.Z + b.toe - home.Z).Magnitude / (0.3 * k), abs(wrap(f.yaw - yaw)) / 0.6, abs(spot.Y - height(spot)) / (0.3 * k)) -- высоту тоже сверяет: земля под стопой могла оказаться ложной
			if miss > worst then
				worst, who = miss, i
			end
		end
		if worst > 1 then
			local f = feet[who]
			f.go = { t = 0, time = if worst > 5 then 0.17 else 0.23, from = f.pos, v = Vector3.zero, to = V3(b.hips[who].X * 1.35, 0, (who * 2 - 3) * 0.13 * k), yaw = -(who * 2 - 3) * 0.13, lift = 0.34 * k }
			f.down = false
		end
	end
	for i, f in feet do
		local name, turn = SIDES[i], i * 2 - 3
		local hip = pelvis * (b.hips[i] - b.base)
		local u = (phase + (if i == 1 then 0 else 0.5)) % 1
		local function polar(p: Vector3): Vector3
			local d = p - hip
			local fwd = d:Dot(dir)
			return V3(math.atan2(fwd, -d.Y), hard(sqrt(fwd * fwd + d.Y * d.Y) / long), d:Dot(side))
		end
		local function place(p: Vector3): Vector3
			local far = soft(p.Y) * long
			return hip + dir * (sin(p.X) * far) + V3(0, -cos(p.X) * far, 0) + side * p.Z
		end
		local line = (A(0, g.hip, 0) * V3(b.hips[i].X * mix(e, 0.95, 0.86, 0.76), 0, 0) + V3(-tilt.X, 0, 0) * 0.5 * k - hip):Dot(side) -- на бегу стопы ближе к одной линии, в повороте выносятся наружу
		local q = max(0, (u - duty) / (1 - duty))
		local function free(at_: number): Vector3
			local p = swing(legs, at_)
			local x1 = mix(legs, 0.42, 0.36, 0.28) * contact
			local y1 = hip.Y - height(hip + dir * x1) - b.sole
			local w = ease((at_ - 0.55) / 0.45)
			local tail = swing(legs, 1)
			return V3(p.X + (math.atan2(x1, y1) - tail.X) * w, p.Y + (hard(sqrt(x1 * x1 + y1 * y1) / long) - tail.Y) * w, line)
		end
		local function lift()
			f.down, f.go, f.since = false, nil, dt
			local now, next = free(q), free(min(1, q + 0.01))
			local p = polar(f.pos)
			f.x = p - now
			f.u = (polar(f.pos + f.vel * 0.005) - p) / 0.005 - (next - now) * (rate / 0.01)
		end
		local function plant(turned: number)
			local r = A(0, turned, 0)
			local up = r * (V3(0, 0, b.toe + b.toe) + A(if moving then strike else 0, 0, 0) * V3(0, b.sole, -b.toe))
			local flatPos = f.pos + f.vel * dt - up
			local ball = V3(flatPos.X, height(flatPos), flatPos.Z)
			f.down, f.go, f.since = true, nil, 0
			f.off = V3(0, max(0, flatPos.Y - ball.Y), 0)
			f.spot, f.yaw = at * ball, yaw + turned
		end

		f.since += dt
		local pos: Vector3
		if g.air then
			f.go = nil
			local isLead = i == g.lead
			local top = 1 - max(jump, fall)
			local aim = if isLead then V3(math.rad(72 * jump + 52 * top + 24 * fall), 0.66 * jump + 0.68 * top + 0.93 * fall, 0) else V3(math.rad(-58 * jump - 46 * top - 10 * fall), 0.99 * jump + 0.8 * top + 0.88 * fall, 0)
			if f.down then
				-- Толчковая: стоит, пока достаёт.
				local ball = at:PointToObjectSpace(f.spot)
				if (ball + A(0, f.yaw - yaw, 0) * A(-0.9, 0, 0) * flatFoot - hip).Magnitude > long or f.since > 0.25 and vel.Y < 5 then
					f.down = false
				end
			end
			if not f.down then
				if not wasAir or f.early then
					f.p = polar(f.pos)
					f.pv = (polar(f.pos + f.vel * 0.005) - f.p) / 0.005
				end
				f.pv += ((V3(aim.X, aim.Y, line + turn * 0.12 * k) - f.p) * 420 - f.pv * 38) * dt
				f.p += f.pv * dt
				f.early = false
				pos = place(f.p)
			else
				f.early = true
			end
		elseif moving then
			if f.go then
				lift()
			end
			if wasAir then
				if i == g.lead then
					plant(g.hip)
				else
					lift()
				end
			end
			if u >= duty then
				f.early = false
				if f.down then
					lift()
				end
			elseif not f.down and not f.early then
				plant(g.hip - turn * 0.06)
			end
		else
			local w = f.go
			if not f.down and not w then -- приземлился на месте
				plant(-turn * 0.13)
			elseif w then
				w.t += dt
				local s = min(1, w.t / w.time)
				local r = A(0, w.yaw, 0)
				local to = V3(w.to.X, height(w.to) + b.sole, w.to.Z)
				local s2, s3 = s * s, s * s * s
				f.down = false
				pos = w.from * (2 * s3 - 3 * s2 + 1) + w.v * (w.time * (s3 - 2 * s2 + s) * 0.6) + to * (3 * s2 - 2 * s3) + UP * (w.lift * sin(pi * s))
				if s >= 1 then
					f.pos, f.vel = pos, Vector3.zero
					plant(w.yaw)
				end
			end
		end

		-- Стопа в осях корня: пятка отрывается к концу опоры, в переносе носок тянется назад, перед землёй поднимается.
		local sole: CFrame? = nil
		if f.down then
			f.off *= exp(-dt * 26)
			local p, turned, heel = stand(i, f, hip)
			pos, sole = p + f.off, turned
			f.pv = V3(heel, 0, 0)
			if moving and not g.air and (pos - hip).Magnitude > long * (if u > duty * 0.5 then 1.01 else 1.08) then
				lift() -- дальше нога не тянется
				f.early = true
			end
		end
		if not f.down and not g.air and moving then
			local t = f.since
			local p = free(q) + (f.x + (f.u + f.x * 14) * t) * (exp(-14 * t) * (1 - ease((q - 0.7) / 0.3)))
			pos = place(p)
			local least = height(pos) + b.sole + 0.16 * k * sin(pi * clamp(q, 0, 1))
			if pos.Y < least then
				pos = V3(pos.X, least, pos.Z)
			end
		end
		f.vel = (pos - f.pos) / dt
		f.pos = pos

		-- Две кости: бедро и колено. Колено всегда смотрит вперёд от таза.
		local d = pelvis:VectorToObjectSpace(pos - hip)
		local far = clamp(d.Magnitude, 0.32 * long, 0.999 * long)
		local bend = math.acos(clamp((b.thigh ^ 2 + far ^ 2 - b.shin ^ 2) / (2 * b.thigh * far), -1, 1))
		local knee = pi - math.acos(clamp((b.thigh ^ 2 + b.shin ^ 2 - far ^ 2) / (2 * b.thigh * b.shin), -1, 1))
		local thigh = A(math.atan2(-d.Z, -d.Y), 0, math.asin(clamp(d.X / max(0.01, d.Magnitude), -1, 1))) * A(bend, 0, 0)
		out[name .. "Hip"] = thigh
		out[name .. "Knee"] = A(-knee, 0, 0)
		local shin = pelvis.Rotation * thigh * A(-knee, 0, 0)
		local rel: CFrame
		if sole then
			rel = f.rel:Lerp(shin:Inverse() * sole, min(1, 0.35 + f.since * 14))
		else
			local point = if g.air then -0.55 + 0.5 * fall elseif f.go then 0 else mix(legs, -0.3, -0.5, -0.7) * (1 - ease((q - 0.35) / 0.4)) + 0.12
			rel = A(point, 0, 0)
			local near = if f.go then ease((f.go :: Go).t / (f.go :: Go).time) elseif g.air then 0 else ease((q - 0.7) / 0.3)
			if near > 0 then
				rel = rel:Lerp(shin:Inverse() * A(0, g.hip, 0) * A(if moving then strike else 0, 0, 0), near)
			end
			rel = f.rel:Lerp(rel, chase(30))
		end
		if not g.air then
			-- Носок и пятка не чертят по земле.
			local dip = math.asin(clamp(-(shin * rel).LookVector.Y, -1, 1))
			local size = sqrt(b.sole ^ 2 + b.toe ^ 2)
			local most = math.atan2(b.toe, b.sole) - math.acos(clamp((pos.Y - height(pos)) / size, b.sole / size, 1))
			if pos.Y - height(pos) < size and abs(dip) > most then
				rel *= A(if dip > 0 then dip - most else dip + most, 0, 0)
			end
		end
		f.rel = rel
		out[name .. "Ankle"] = rel
	end

	-- Верх: грудь навстречу тазу, голова держит взгляд, руки навстречу ногам, у крайних точек задерживаются.
	local beat = cos(2 * pi * (phase + 0.05 * e + 0.05))
	beat *= 1.35 - 0.35 * beat * beat
	local swingUp = go * ground
	local chestTo = V3((0.035 * breath + 0.01) * still - 0.03 * cos(4 * pi * phase) * e * swingUp, 0.2 * g.hip + mix(e, 0.13, 0.24, 0.32) * beat * swingUp, 0.07 * e * beat * swingUp - tilt.X * 0.1 + 0.04 * rest * still)
	local pose = if g.lead == 1 then 1 else -1
	chestTo += V3(0.12 * jump - 0.05 * fall, 0.35 * pose * jump, 0.12 * pose * jump) * g.fly + V3(0, 0.3 * pose, 0) * g.brace
	g.chest = g.chest:Lerp(chestTo, chase(24))
	local chest = toward(tilt) * A(g.chest.X, g.chest.Y, g.chest.Z)
	out.Root = CF(base - b.base) * pelvis.Rotation
	out.Waist = pelvis.Rotation:Inverse() * chest
	local gaze = V3(-0.025 * breath * still + 0.1 * fall * -g.fly - 0.04 * cos(4 * pi * (phase - 0.08)) * swingUp * e, (0.13 * sin(clock * 0.37) + 0.08 * sin(clock * 0.83 + 1)) * still - clamp(push.X, -0.6, 0.6) * 0.7, 0)
	g.look = g.look:Lerp(gaze, chase(14))
	out.Neck = chest:Inverse() * toward(tilt * 0.3) * A(g.look.X, g.look.Y, 0)
	for i, name in SIDES do
		local turn = i * 2 - 3
		local s = beat * turn -- левая рука впереди, когда левая нога сзади
		local f = (s + 1) / 2
		local lift = mix(e, -0.62, -0.85, -1.2) + (mix(e, 0.68, 0.95, 1.7) + mix(e, 0.62, 0.85, 1.2)) * f
		local fold = mix(e, 0.1, 1.0, 0.12) + (mix(e, 0.4, 1.4, 1.0) - mix(e, 0.1, 1.0, 0.12)) * f
		local wide = mix(e, 0.12, 0.26, 0.42) + (mix(e, 0.08, 0.08, 0.0) - mix(e, 0.12, 0.26, 0.42)) * f
		local aim = V3(lift, fold, wide) * go + V3(0.04 * sin(clock * 1.9 - 0.6) - 0.02, 0.24 + 0.05 * sin(clock * 1.9 - 0.9), 0.13 + 0.04 * sin(clock * 1.9 - 0.4)) * (1 - go)
		local high = i ~= g.lead -- рука, противоположная ведущей ноге
		if g.fly > 0.01 then
			local top = 1 - max(jump, fall)
			local a = if high then V3(3 * jump + 2.7 * top + 1.6 * fall, 0.45 * jump + 0.6 * top + 0.5 * fall, 0.15 * jump + 0.4 * top + 0.75 * fall) else V3(-0.7 * jump - 0.2 * top + 0.55 * fall, 0.5 * jump + 0.7 * top + 0.6 * fall, 0.35 * jump + 0.7 * top + 0.95 * fall)
			aim = aim:Lerp(a, g.fly)
		end
		aim += V3(if high then 0.75 else -0.35, 0.5, 0.35) * g.brace
		aim += V3(-0.5, 0.25, 0.3) * (clamp(g.low / long - 0.25, 0, 0.35) * 2 * ground)
		local was = g.arms[i]
		local now = was:Lerp(aim, chase(24))
		g.arms[i] = now
		out[name .. "Shoulder"] = A(now.X, 0, turn * now.Z)
		out[name .. "Elbow"] = A(now.Y, 0, 0)
		out[name .. "Wrist"] = A(clamp((aim.X - now.X) * -0.5, -0.45, 0.45), 0, 0)
	end
	return out
end

return Gait
