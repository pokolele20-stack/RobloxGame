--!nonstrict
-- Ледянка: отошёл на край, прыгнул на лёд и поехал, каждый на своём: заяц доской, кошка на заду волчком, копытный врастопырку, черепаха шайбой, птица ласточкой, парящий на крыле. В конце сугроб, от него отскочил обратно на место.
-- Панголин поскользнулся, со страху свернулся и катится на спине. Кому разъехаться негде, у того на льду расползаются лапы.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Curl = require(script.Parent.Curl)
local Ride = require(script.Parent.Ride)
local Acts = require(script.Parent.Acts)
local Lanes = require(script.Parent.Lanes)
local Lie = require(script.Parent.Lie)
local Touch = require(script.Parent.Touch)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, abs, sin, cos, exp, clamp = math.pi, math.min, math.max, math.abs, math.sin, math.cos, math.exp, math.clamp
local ease, hill = Kit.ease, Kit.hill
local ICE = 6.4 -- полдлины льда
local function airtime(up: number): number
	return math.sqrt(8 * up / Kit.G)
end

type Lane = Lanes.Lane
local body = Lanes.body
-- Лёд: ведёт плиту вслед за ударом, крошка из-под лап, снег в конце.
local function ice(k: any): any
	local o: any = { body = Acts.thing(k, "Body"), shoves = {} }
	table.insert(o.body.layers, function(t: number): CFrame
		local p = Vector3.zero
		for _, q in o.shoves do
			local u = t - q[1]
			if u > 0 then
				p += q[2] * sin(13 * u) * exp(-4.5 * u)
			end
		end
		return CF(k.thing:VectorToObjectSpace(p))
	end)
	function o.shove(at: number, by: Vector3) -- плита поддалась и вернулась
		table.insert(o.shoves, { at, by })
	end
	function o.chips(at: number, where: any, count: number, size: number?)
		Touch.burst(k, at, where, "crumb", count, size or 1)
	end
	function o.bank(at: number, where: Vector3, power: number) -- въехал в снег
		k:cue(at, "thud", 0.4 + 0.4 * power)
		k:snow(at, V3(where.X, 0.2, where.Z), 1.2 + 0.1 * k.h, power)
		for i, q in { { 0, 0, 1.2 }, { 0.03, 1, 0.9 }, { 0.03, -1, 0.9 } } do
			Touch.burst(k, at + q[1], V3(where.X + q[2] * (0.8 + 0.08 * k.h), 0.5, where.Z), if i == 1 then "snow" else "crumb", math.floor(4 + 5 * power), q[3] * (0.7 + 0.5 * power))
		end
	end
	return o
end

type Trip = { on: number, -- уже на льду
	 back: number, go: number,
	 bump: number, -- первый раз в сугробе
	 out: number, -- кончил ехать
	 rise: number, up: number, -- когда встаёт
	 home: number, stop: number, two: boolean, r: any, r2: any }
-- Весь путь: отошёл на край, поехал, въехал в снег. Есть время: оттолкнулся от сугроба и обратно через всю полосу задом, оттуда прыжком на место. Нет: докатился до места.
-- Скорость такая, чтобы юз занял всё дело. spin: сколько довернётся за заезд, turn: сколько лишних по дороге домой, up: сколько встаёт перед прыжком.
-- start(t, ready): чем трогается, возвращает { секунда, с какого места едет, скорость } или nil: оттолкнулся ногами.
local function trip(k: any, o: any, l: Lane, t: number, q: { spin: number?, turn: number?, wind: number?, start: any?, speed: number?, rest: number?, side: number?, rate: number?, two: boolean?, up: number? }): Trip
	local side, rest, up = q.side or 0, q.rest or 0.2, q.up or 0.1
	local back = Lanes.back(k, t, l, q.rate or 1)
	local go, from, v = back + (q.wind or 0.25), l.lo, 3
	if q.start then
		go, from, v = q.start(back, go)
	end
	local long, whole = l.hi - from, l.hi - l.lo
	local mid = k.foot.mid
	local jump = 1 + 0.05 * k.h
	local left: number = k.full - Lanes.REST - go -- столько можно ехать
	local fly = airtime(jump) + k.body.sink + up
	local two = q.two ~= false and k.kind ~= "heavy" and k.kind ~= "hand" and 1.2 * (long + whole) / max(0.1, left - rest - fly) < 21
	local need: any = if two then 1.2 * (long + whole) / (left - rest - fly) else (1.2 * long + 1.4 * abs(l.hi)) / max(0.3, left - rest)
	local top = clamp(need, 5, q.speed or 17)
	local spin = q.spin or 0
	local r = Ride.run(k, go, { way = function(s: number): (number, number, number)
		local x, z = l.at(from + s)
		return x, z, l.yaw + side + spin * ease(s / max(1, long))
	end, long = long, push = min(v, top), rub = if v > 6 then 2 else -38, most = top, hold = max(long * 0.5, long - 1.6), least = 3 })
	if q.start then -- приземлился и сразу едет: ноги гасят прыжок на ходу
		local before = k.over
		k.over = function(now: number, p: any)
			if before then
				before(now, p)
			end
			if now >= go and now < go + 0.36 then
				p.tau = 1 + (now - go) / 0.4
			end
		end
	end
	local function crash(at: number, e: number, s: number) -- въехал в снег на конце e
		local x, z = l.at(e + s * (k.foot.half + 0.6))
		o.shove(at - 0.08, l.d * 0.35 * s)
		o.bank(at - 0.1, V3(x, 0, z), if k.big then 1.4 else 0.9)
		k:pose(at - 0.05, at + 0.05, at + 0.1, at + 0.28, { neck = -0.16 * s, ears = -0.9 * s, chest = -0.04 * s })
	end
	local bump = r.t
	crash(bump, l.hi, 1)
	k:cue(go + 0.05, "skid", 0.6)
	local cx, cz = l.at(l.hi)
	local yaw = l.yaw + side + spin
	local out, home, stop, r2
	if two then
		local start = yaw -- yaw ниже меняется, а путь считается потом
		local b = Ride.run(k, bump + rest, { way = function(s: number): (number, number, number)
			local x, z = l.at(l.hi - s)
			return x, z, start + spin * ease(s / whole)
		end, long = whole, push = 4, rub = -38, most = top, hold = whole - 1.6, least = 3 })
		yaw += spin
		r2 = b
		out = b.t
		crash(out, l.lo, -1)
		k:cue(bump + rest + 0.05, "skid", 0.6)
		local to = if spin ~= 0 or side ~= 0 then 2 * pi * math.round((yaw + (q.turn or 0) * 2 * pi) / (2 * pi)) else (q.turn or 0) * 2 * pi
		home = out + up
		stop = k:leap(home, 0, 0, 0, jump, to)
	else -- обратно: оттолкнулся от сугроба и приехал на место, доворачиваясь мордой, как стоял
		out = bump
		home = bump + rest
		local to = (q.turn or 0) * 2 * pi
		if spin ~= 0 or side ~= 0 then -- докручивается в ту же сторону
			to = 2 * pi * math.round((yaw + (q.turn or 0) * 2 * pi) / (2 * pi))
		end
		local far = V3(cx, 0, cz - mid).Magnitude
		stop = home
		if far > 0.4 or abs(yaw - to) > 0.1 then
			local span = max(far, 1.6 * abs(yaw - to), 1.5)
			local b = Ride.run(k, home, { way = function(s: number): (number, number, number)
				local u = s / span
				return cx * (1 - u), cz + (mid - cz) * u, yaw + (to - yaw) * u
			end, long = span, push = 1.5, rub = -30, most = min(9, 4 + 0.7 * span), hold = 0.6 * span, least = 2.6 })
			stop = b.t
		end
		table.insert(k.stops, { stop + 0.3, 0, 0, y = 0, yaw = to })
	end
	return { on = max(go + 0.24, r.when(max(0, -ICE - from + 1 + (if k.kind == "heavy" then k.foot.half else 0)))), back = back, go = go, bump = bump, out = out, home = home, stop = stop, two = two, r = r, r2 = r2, rise = if two then out + 0.04 else max(home, stop - 0.45), up = if two then home + 0.05 else stop } -- докатывается домой ещё сидя
end

-- Прыжок на лёд: возвращает функцию для trip.start.
local function pounce(k: any, l: Lane, up: number, far: number, yaw: number?): any
	return function(_: number, go: number): (number, number, number)
		local to = min(l.lo + far, l.hi - 3)
		if to < l.lo + 1 then
			return go, l.lo, 3
		end
		local x, z = l.at(to)
		local w = l.yaw + (yaw or 0)
		local p = body(k, x, z, w)
		local land = k:leap(go - k.body.sink, p.X, p.Z, k:top(x, z), up, w)
		return land, to, clamp((to - l.lo) / airtime(up), 5, 12)
	end
end
-- Проба: коготь на лёд, а он едет вперёд сам. Возвращает, когда отдёрнул.
local function test(k: any, t: number): number
	local leg = k:front(k.dir)
	if not leg then
		return t
	end
	local down = t + 0.28
	local function at(now: number): Vector3
		return k:home(leg, now) + V3(0, k:top(0, 0), -0.12 * k.len - 0.3 * k.len * ease((now - down) / 0.22))
	end
	k:paw(leg, t, down + 0.42, { { t + 0.14, function(now: number): Vector3
		return at(now) + V3(0, 0.3 * k.len, 0)
	end, -0.5 }, { down, at, 0 }, { down + 0.24, at, 0.1 } })
	k:pose(t, down, down + 0.15, down + 0.3, { neck = if k.kind == "heavy" then 0 else -0.16, ears = 0.4, slide = 0.02 })
	k:pose(down + 0.12, down + 0.24, down + 0.32, down + 0.5, { neck = 0.2, ears = 0.9, tail = 0.5 })
	k:cue(down, "peck", 0.3)
	return down + 0.32
end

---------------------------------------------------------------------------
-- Чем едет
---------------------------------------------------------------------------
local function wobble(k: any, a: number, b: number, name: string, amp: number, w: number, late: number?)
	k:curve(a, b, name, function(t: number): number
		return amp * sin(w * (t - a) - (late or 0)) * hill(t, a, a + 0.2, b - 0.2, b)
	end)
end
local function trail(k: any, o: any, a: number, b: number, many: number, size: number)
	for t = a + 0.05, b - 0.1, 0.12 do
		o.chips(t, function(now: number): Vector3
			return k.path(now).at.Position + V3(0, 0.3, 0)
		end, many, size)
	end
end

-- Подход: недолго присмотрелся и пошёл. Робкий, если есть время, сперва трогает лёд.
local function approach(k: any): number
	local t = min(0.3, k:notice(true) * 0.35)
	return if k.temper == "shy" and k.full > 7 and not k.fan then test(k, t) else t
end
-- После катания голова кругом.
local function dizzy(k: any, t: number, power: number)
	k:curve(t, t + 0.9, "tilt", function(now: number): number
		return 0.3 * power * sin(9 * (now - t)) * exp(-1.6 * (now - t))
	end)
	k:curve(t, t + 0.9, "neck", function(now: number): number
		return 0.13 * power * cos(9 * (now - t)) * exp(-1.6 * (now - t)) * min(1, 8 * (now - t))
	end)
end
-- Заяц: боком, как на доске.
local function surf(k: any, o: any, l: Lane): number
	local t = approach(k)
	local d = k.dir
	local j = trip(k, o, l, t, { side = 1.35 * d, start = pounce(k, l, 1.3 + 0.08 * k.h, 3.4, 1.35 * d), turn = d })
	k:pose(j.back, j.back + 0.15, j.go - airtime(1.3), j.go - 0.1, { ears = 0.6, tail = 0.4, neck = -0.1 })
	k:pose(j.go - 0.1, j.go + 0.12, j.out - 0.1, j.out + 0.1, { lift = -0.09, arms = 1, spread = 0.9, tail = 0.5, ears = -0.5, neck = 0.1, jaw = -0.3 })
	k:pose(j.go - 0.1, j.go + 0.12, j.bump - 0.1, j.bump + 0.15, { look = -0.9 * d })
	if j.two then -- едет назад и глядит через другое плечо
		k:pose(j.bump, j.bump + 0.25, j.out - 0.1, j.out + 0.1, { look = 0.9 * d })
	end
	-- Широкая стойка: лапы врозь вдоль доски, центр ходит, руки и уши машут против завала.
	for _, leg in k.legs do
		if leg.down then
			local function wide(now: number): Vector3
				local p = k:home(leg, now) + k.path(now).at.Rotation * V3(leg.side * 0.3 * k.len, 0, if #k.legs > 2 then (if leg.front then -0.25 else 0.2) * k.len else 0)
				return V3(p.X, k:top(p.X, p.Z), p.Z)
			end
			local e = if j.two then j.out + 0.02 else j.out + 0.3
			k.paws[leg.name] = k.paws[leg.name] or {}
			table.insert(k.paws[leg.name], { from = j.go, to = e, l = leg, points = { { j.go + 0.12, wide, 0 }, { e - 0.12, wide, 0 } } })
		end
	end
	wobble(k, j.go, j.out, "roll", 0.26, 7.5)
	wobble(k, j.go, j.out, "pitch", 0.12, 5.5, 0.8)
	wobble(k, j.go, j.out, "tilt", -0.34, 7.5, 0.4)
	wobble(k, j.go, j.out, "arms", 0.6, 15)
	wobble(k, j.go, j.out, "ears", 0.6, 7.5, 1)
	k:pose(j.home, j.home + 0.2, j.stop - 0.2, j.stop + 0.1, { arms = 1.1, spread = 1, ears = 0.5, neck = 0.16, tail = 0.7 })
	trail(k, o, j.go, j.out, 3, 0.8)
	return j.stop
end
-- Богомол: ножки разъехались парами в стороны, брюхом шлёп, и крутится волчком, хвост веером кверху.
local function splat(k: any, o: any, l: Lane): number
	local t = approach(k)
	local d = k.dir
	local j = trip(k, o, l, t, { spin = 3 * pi * d, wind = 0.25, up = 0.3 })
	local a, b, c, e = j.go - 0.3, j.go - 0.02, j.rise, j.up
	Lie.flop(k, a, b, c, e)
	k:raw(function(now: number, out: { [string]: Vector3 })
		local w = hill(now, a, b, c, e)
		if w <= 0 then
			return
		end
		for i, pair in { "A", "B", "C" } do
			local own = ease((now - a - 0.07 * (i - 1)) / 0.24) * min(1, w * 1.5) -- пара за парой
			local kick = 0.14 * sin(15 * (now - a) + 2 * i) * w
			for _, s in { 1, -1 } do
				local up = "Leg" .. pair .. (if s > 0 then "R" else "L")
				out[up] = (out[up] or Vector3.zero) + V3(0, 0, -s * (2.1 * own + kick))
				out[up .. "2"] = (out[up .. "2"] or Vector3.zero) + V3(0, 0, -s * 0.3 * own)
			end
		end
	end)
	k:pose(a, a + 0.15, b, b + 0.3, { neck = 0.25, ears = 1, arms = 1.2, tail = 0.6 })
	k:pose(j.go, j.go + 0.3, j.out, j.out + 0.25, { tail = 1.3, spread = 1.4, neck = 0.2, arms = 1, jaw = -0.4 })
	wobble(k, j.go, j.rise, "tail", 0.25, 11)
	k:cue(b, "thud", 0.5)
	o.shove(j.on, l.d * -0.2)
	dizzy(k, j.rise, 1)
	trail(k, o, j.go, j.out, 4, 1)
	return j.stop
end
-- Мягкие лапы, рукастые, тяжёлые: лапы убежали вперёд, шлёп на зад и поехал; лёгкие ещё и крутятся.
local function sit(k: any, o: any, l: Lane): number
	local t = approach(k)
	local d = k.dir
	local light = k.kind == "paw"
	local j = trip(k, o, l, t, { spin = if light then (if k.joke then 4 else 2) * pi * d else 0, start = if light then pounce(k, l, 1 + 0.06 * k.h, 3 + 0.12 * k.h) else nil, rest = if light then 0.2 else 0.4, up = 0.28 })
	k:pose(j.back - 0.1, j.back + 0.12, j.go - 0.3, j.go - 0.1, { lift = -0.07, slide = 0.05, neck = -0.1, ears = -0.4, tail = 0.4 })
	Lie.rump(k, j.go, j.go + 0.26, j.rise, j.up, if k.kind == "heavy" then 0.62 else 0.78)
	k:pose(j.go, j.go + 0.25, j.out, j.home + 0.2, { neck = -0.3, head = -0.12, ears = 0.8, jaw = -0.4, tail = -0.3, arms = 0.8 })
	wobble(k, j.go, j.rise, "tilt", 0.14, 9)
	dizzy(k, j.rise, if light then 1 else 0.5)
	k:cue(j.go + 0.24, "thud", 0.4)
	o.shove(j.on, l.d * -0.2)
	trail(k, o, j.go, j.out, 3, 0.9)
	return j.stop
end
-- Копыта: молотят на месте, разъехались, шлёп на живот и поехал звездой, доворачиваясь задом наперёд.
local function star(k: any, o: any, l: Lane): number
	local t = approach(k)
	local j = trip(k, o, l, t, { wind = 0.55, spin = (if k.joke then 3 else 1) * pi * k.dir, rest = 0.25, up = 0.32 })
	local a, b = j.back + 0.02, j.go
	for _, leg in k.legs do
		local phase = if (leg.side > 0) == leg.front then 0 else pi
		local function step(now: number): Vector3
			local w = 24 * (now - a) + phase
			local p = k:home(leg, now) + k.path(now).at.Rotation * V3(0, 0, 0.26 * k.len * cos(w))
			return V3(p.X, k:top(p.X, p.Z) + max(0, 0.22 * k.len * sin(w)), p.Z)
		end
		k.paws[leg.name] = k.paws[leg.name] or {}
		table.insert(k.paws[leg.name], { from = a, to = b, l = leg, points = { { a + 0.1, step, -0.15 }, { b - 0.1, step, -0.15 } } })
	end
	for i = 0, 3 do
		k:cue(a + 0.08 + 0.11 * i, "peck", 0.35)
		o.chips(a + 0.1 + 0.11 * i, function(now: number): Vector3
			return k.path(now).at * V3(0, 0.2, k.foot.back or 0)
		end, 2, 0.8)
	end
	wobble(k, a, b, "roll", 0.05, 24)
	k:pose(a, a + 0.12, b - 0.1, b + 0.05, { neck = 0.14, ears = 0.9, tail = 0.5, jaw = -0.3, lift = -0.05 })
	Lie.flop(k, b, b + 0.22, j.rise, j.up)
	k:pose(b - 0.1, b + 0.1, j.out, j.home + 0.25, { neck = 0.24, ears = -0.7, jaw = -0.45, tail = 0.5 })
	wobble(k, b + 0.2, j.out, "look", 0.45, 6)
	dizzy(k, j.rise, 0.8)
	k:cue(b + 0.2, "thud", 0.5)
	o.shove(j.on, l.d * -0.25)
	trail(k, o, j.go, j.out, 4, 1)
	return j.stop
end
-- Цилинь: облачка под копытами едут сами, каждое в свою сторону, он ловит равновесие широким шагом конькобежца.
local function skate(k: any, o: any, l: Lane): number
	local t = approach(k)
	local d = k.dir
	local j = trip(k, o, l, t, { turn = d })
	local a, b = j.go, j.out
	k:pose(a - 0.1, a + 0.2, b - 0.1, b + 0.15, { lift = -0.28 * k.len / k.h, neck = 0.14, tail = 0.6, ears = -0.5, jaw = -0.3 })
	wobble(k, a, b, "roll", 0.16, 7)
	wobble(k, a, b, "tilt", -0.22, 7, 0.4)
	wobble(k, a, b, "whip", 0.6, 7, 0.9)
	for _, leg in k.legs do
		local beat = if (leg.side > 0) == leg.front then 0 else pi
		local function push(now: number): Vector3
			local p = k:home(leg, now) + k.path(now).at.Rotation * V3(leg.side * 0.2 * k.len, 0, 0.42 * k.len * sin(7 * (now - a) + beat))
			return V3(p.X, k:top(p.X, p.Z), p.Z)
		end
		k.paws[leg.name] = k.paws[leg.name] or {}
		table.insert(k.paws[leg.name], { from = a, to = b + (if j.two then 0.03 else 0.3), l = leg, points = { { a + 0.25, push, 0 }, { b - 0.1, push, 0 } } })
	end
	trail(k, o, a, b, 4, 1)
	return j.stop
end
-- Птица: ласточка на одной ноге, обратно на другой.
local function swallow(k: any, o: any, l: Lane): number
	local t = approach(k)
	local d = k.dir
	local j = trip(k, o, l, t, { turn = d * (if k.joke then 2 else 1), start = pounce(k, l, 0.8 + 0.05 * k.h, 3) })
	k:pose(j.back, j.back + 0.12, j.go - 0.3, j.go - 0.1, { neck = -0.1, spread = 0.5, tail = 0.3 })
	local function pass(a: number, b: number, side: number)
		local leg = k:front(-side)
		local function up(now: number): Vector3
			return k:home(leg, now) + k.path(now).at.Rotation * V3(0, 0.75 * k.len, 0.8 * k.len)
		end
		k:paw(leg, a + 0.08, b + 0.03, { { a + 0.33, up, 1 }, { b - 0.2, up, 1 } })
		k:pose(a + 0.05, a + 0.33, b - 0.18, b + 0.02, { pitch = -0.4, neck = 0.42, head = 0.22, shift = 0.03 * side, ears = 0.4 })
		wobble(k, a + 0.1, b, "roll", 0.2, 6.5)
		wobble(k, a + 0.1, b, "tilt", -0.25, 6.5, 0.4)
	end
	pass(j.go, j.bump, d)
	if j.two then
		pass(j.bump + 0.2, j.out, -d)
	end
	k:pose(j.go, j.go + 0.3, j.out - 0.1, j.out + 0.1, { spread = 1.3, beat = 0.45, tail = 0.6 })
	wobble(k, j.go + 0.1, j.out, "beat", 0.35, 13)
	k:pose(j.home, j.home + 0.2, j.stop - 0.2, j.stop + 0.2, { spread = 1, beat = 0.55, neck = 0.2, tail = 0.5 })
	trail(k, o, j.go, j.out, 2, 0.7)
	return j.stop
end
-- Низкие: на животе, лапы назад, как пингвин. Черепаха втянула всё и крутится шайбой.
local function belly(k: any, o: any, l: Lane): number
	local t = approach(k)
	local puck = k.s == "grove_tortoise"
	local d = k.dir
	local j = trip(k, o, l, t, { start = if puck then nil else pounce(k, l, 0.9 + 0.05 * k.h, 3), rest = if puck then 0.4 else 0.2, spin = if puck then 4 * pi * d else if k.joke then 2 * pi * d else 0, wind = if puck then 0.4 else nil, up = 0.3 })
	k:pose(j.back - 0.1, j.back + 0.15, j.go - 0.4, j.go - 0.2, { lift = -0.05, slide = 0.04, neck = -0.1, tail = 0.4 })
	if puck then
		Lie.flop(k, j.go - 0.22, j.go + 0.05, j.bump + 0.25, j.home + 0.35, false, true)
		k:pose(j.go - 0.25, j.go + 0.05, j.bump + 0.2, j.home + 0.2, { neck = -0.5, head = 0.45, shut = 1, tail = -0.5 })
		dizzy(k, j.home + 0.1, 1)
	else
		Lie.flop(k, j.go + 0.02, j.go + 0.18, j.rise, j.up, true)
		k:pose(j.go - 0.2, j.go, j.out, j.home + 0.2, { neck = 0.2, ears = -0.8, tail = 0.5, jaw = -0.35 })
		wobble(k, j.go, j.out, "whip", 0.6, 11, 0.9)
		wobble(k, j.go, j.out, "look", 0.35, 5.5)
	end
	k:cue(j.go + 0.05, "thud", 0.4)
	trail(k, o, j.go, j.out, 4, 0.9)
	return j.stop
end
-- Панголин: лапы разъехались, испугался, свернулся и катится клубком. На том конце из клубка нос: никто не смеётся? И клубком же обратно.
local function ball(k: any, o: any, l: Lane): number
	local t = approach(k)
	local fold = if k.big then 0.9 else 0.65 -- выросший тяжелее: кувыркается дольше
	local rest = 1.2
	local j = trip(k, o, l, t, { wind = (if k.big then 0.42 else 0.34) + 0.7 * fold, rest = rest, speed = 9, up = 0.75 * fold + 0.1 })
	local over = if j.two then j.out else j.bump
	local go, bump = j.go, j.bump
	local a = go - 0.7 * fold -- поехал, ещё не докувыркавшись
	k:pose(j.back - 0.35, j.back + 0.1, a - 0.1, a + 0.1, { neck = 0.35, ears = 0.9, tail = -0.9, lift = -0.05 })
	k:pose(j.back - 0.35, j.back + 0.1, a - 0.35, a - 0.1, { jaw = -0.4 }) -- кувыркается с закрытой пастью
	local long = l.hi - l.lo
	local turns = 2 * pi * max(1, math.round(long / (2 * pi * Curl.BALL[k.s].r * k.rig.scale)))
	if j.two then -- на том конце стоит ровно: вместе с кувырком целые обороты. В один конец перекатился дальше и качнулся назад на лапы
		turns -= Curl.BALL[k.s].tip
	end
	local function part(s: number): number -- доля пути; с места трогается не рывком
		local u = clamp(s / max(0.1, long), 0, 1)
		return u * u / (u + 0.08) * 1.08
	end
	Curl.ball(k, {
		a = a, b = a + fold, c = over - 0.25 * fold, d = over + 0.75 * fold,
		roll = function(now: number): number -- вперёд целые обороты, обратно те же
			local back = if j.r2 and now > bump + rest then part(j.r2.s(now)) else 0
			return -turns * (part(j.r.s(now)) - back)
		end,
		peek = if j.two then function(now: number): number
			return hill(now, bump, bump + 0.3, bump + rest - 0.3, bump + rest + 0.08)
		end else nil,
		look = function(now: number): number
			return 0.9 * k.dir * hill(now, bump + 0.45, bump + 0.6, bump + rest - 0.5, bump + rest - 0.35)
		end,
	})
	k:pose(a, a + fold, bump + 0.2, bump + 0.35, { shut = 1, ears = -0.6 })
	o.shove(bump, l.d * 0.3)
	k:cue(bump, "peck", 0.7)
	if j.two then
		k:pose(bump + 0.3, bump + 0.5, bump + rest - 0.3, bump + rest - 0.1, { ears = 0.8, jaw = -0.3 })
		k:pose(bump + rest - 0.2, bump + rest, over + 0.1, over + 0.35, { shut = 1, ears = -0.6 })
		dizzy(k, over + 0.5, 1)
	else
		dizzy(k, bump + 0.6, 1)
	end
	trail(k, o, go, over, 3, 0.8)
	k:pose(j.stop - 0.3, j.stop - 0.05, j.stop + 0.2, j.stop + 0.45, { neck = 0.4 }) -- длинная морда на посадке не клюёт снег
	return j.stop
end
-- Броненосец: поскользнулся, свернулся со страху под свой панцирь и катится. В конце из клубка сперва нос.
local function shell(k: any, o: any, l: Lane): number
	local t = approach(k)
	local rest = 0.6
	local j = trip(k, o, l, t, { wind = 0.3, rest = rest, speed = 9, two = false })
	local go, bump = j.go, j.bump
	-- Лапы разъехались, испугался.
	k:pose(j.back, j.back + 0.12, go - 0.25, go - 0.1, { neck = 0.2, ears = 0.9, tail = 0.6, lift = -0.05, jaw = -0.4 })
	local r = 0.36 * k.h
	local long = l.hi - l.lo
	local turns = max(1, math.round(long / (2 * pi * r) * 0.9))
	local pivot = k.rig.nodes[k.rig.index.Body].home
	Touch.lay(k, go - 0.18, go + 0.04, bump + 0.12, j.home + 0.1, function(now: number): Vector3
		local u = clamp(j.r.s(now) / max(0.1, long), 0, 1)
		local w = if now <= go or now >= bump then 0 else 2 * pi * turns * u
		return V3(-(w % (2 * pi)), 0, 0)
	end, function(leg: any, _: number, _: number, body: CFrame): Vector3? -- лапы прижаты к животу и крутятся вместе с ним
		return body * (V3(leg.a.X * 0.5, 0, leg.a.Z):Lerp(V3(leg.a.X * 0.5, pivot.Y, pivot.Z), 0.7))
	end, nil, "ball")
	k.balled = function(now: number): boolean
		return now > go - 0.36 and now < bump + 0.45
	end
	k:raw(function(now: number, out: { [string]: Vector3 }) -- хвост обёрнут вокруг живота
		local w = hill(now, go - 0.36, go - 0.02, bump + 0.1, bump + 0.5)
		for name, x in { Tail = -0.9, Tail2 = -1.2, Tail3 = -1.2, Chest = -0.5, Neck = -0.5, Head = -0.4 } do
			out[name] = (out[name] or Vector3.zero) + V3(x * w, 0, 0)
		end
	end)
	k:pose(go - 0.2, go + 0.02, bump + 0.15, bump + 0.4, { neck = -0.7, head = -0.5, chest = -0.35, tail = -0.9, shut = 1, ears = -0.6 })
	local was = k.over
	k.over = function(now: number, p: any) -- кувыркается через нос: подпрыгивает, чтобы не воткнуть его в лёд
		if was then
			was(now, p)
		end
		p.at += V3(0, 0.2 * k.h * hill(now, go - 0.36, go - 0.06, go + 0.02, go + 0.25), 0)
	end
	local leave = k.leave
	k.leave = function()
		if leave then
			leave()
		end
		local raw = k.info.pet.rest and k.info.pet.rest.raw
		if raw and raw.Body then -- оборвали в кувырке: до лап ближней дорогой и носом кверху, а не целый оборот назад
			raw.Body = V3((raw.Body.X + 0.9) % (2 * pi) - 0.9, raw.Body.Y, raw.Body.Z)
		end
	end
	o.shove(bump, l.d * 0.3)
	k:cue(bump, "peck", 0.7)
	dizzy(k, bump + 0.5, 1)
	trail(k, o, go, bump, 3, 0.8)
	return j.stop
end
-- Парящий: зашёл с края, лёг на бок и чертит по льду, взмыл и домой.
local function skim(k: any, o: any, l: Lane): number
	local t = approach(k)
	local d = k.dir
	local tent = k.kind == "tent"
	local sx, sz = l.at(l.lo)
	k:wait(t)
	local far = V3(sx, 0, sz).Magnitude
	local a = t + max(0.6, far / max(5, k.body.speed))
	k:glide((t + a) / 2, sx * 0.5, 0.5, sz * 0.5, l.yaw * 0.5)
	k:glide(a, sx, 0.9, sz, l.yaw)
	k:pose(t, t + 0.3, a - 0.15, a + 0.1, { pitch = 0.2, beat = 0.6, spread = 0.7 })
	local long = l.hi - l.lo
	local b = a + clamp(k.full - Lanes.REST - a - 1.5, 0.35 + long / 9, 0.35 + long / 5.5)
	local n = 8
	for i = 1, n do
		local u = i / n
		local x, z = l.at(l.lo + long * u)
		local spin = if tent then 4 * pi * d * ease(u) else 0
		k:glide(a + (b - a) * u, x, 0, z, l.yaw + spin)
	end
	Touch.lay(k, a, a + 0.35 * (b - a), b - 0.1, b + 0.35, function(): Vector3
		return V3(0, 0, if tent then 0 else 0.55 * d)
	end, nil, nil, "ball")
	k:pose(a, a + 0.3, b - 0.2, b, { arms = if tent then 1 else 0.4, fold = 0.2, neck = 0.1, ears = -0.6, jaw = -0.3, tail = 0.3 })
	for now = a + 0.35 * (b - a), b, 0.07 do
		o.chips(now, function(at: number): Vector3
			local p = k.path(at).at.Position
			return V3(p.X, k:top(p.X, p.Z) + 0.15, p.Z)
		end, 3, 0.9)
	end
	k:cue(a + 0.35 * (b - a), "skid", 0.6)
	k:cue(b, "gust", 0.6)
	o.shove(a + (b - a) * if k.big then 0.85 else 0.6, l.d * 0.2)
	local ex, ez = l.at(l.hi)
	o.bank(b + 0.02, V3(ex, 0, ez) + l.d * (k.body.w * 0.3 + 0.8), 0.8)
	-- Взмыл и вернулся с поворотом.
	local up = b + 0.55
	local yaw = l.yaw + (if tent then 4 * pi * d else 0)
	local to = 2 * pi * math.round((yaw + 2 * pi * d) / (2 * pi))
	local half = yaw + (to - yaw) * 0.45
	k:glide(up, ex * 0.85, 1.6 + 0.06 * k.h, ez * 0.85, half)
	k:pose(b, b + 0.25, up, up + 0.4, { pitch = 0.3, beat = 0.9, spread = 1, tail = -0.3, arms = -0.8 })
	local home = up + max(0.7, abs(to - half) * 0.28, V3(ex, 0, ez).Magnitude / k.body.speed)
	k:glide((up + home) / 2, ex * 0.4, 1, ez * 0.4, (half + to) / 2)
	k:glide(home, 0, 0, 0, to)
	return home
end
-- Разъехаться негде: лапы расползлись на месте, шлёп. Вскочил, и опять разъехались, уже в другую сторону. Лёд под ним ходит ходуном.
local function splits(k: any, o: any): number
	local t = approach(k)
	k:wait(t)
	local rise = 0.4
	local last = k.full - Lanes.REST - rise
	local first = t + 0.1
	local many = if last - first > 2.4 then 2 else 1
	local each = (last - first) / many
	k:pose(t - 0.05, t + 0.05, first, first + 0.15, { neck = 0.12, ears = 0.8, tail = 0.4 })
	local seat = k.kind == "hand" or k.kind == "heavy" or k.kind == "paw"
	for i = 1, many do
		local d = if i % 2 == 0 then -k.dir else k.dir
		local a = first + each * (i - 1)
		local down = a + 0.34
		local up = a + each - (if i < many then rise + 0.05 else 0)
		if seat == (i == 1) then -- раз на зад, раз на живот
			Lie.rump(k, a, down, up, up + rise, 0.8)
			k:pose(a + 0.1, down, up, up + 0.3, { neck = -0.35, head = -0.1, tail = -0.3 })
		else
			Lie.flop(k, a, down, up, up + rise)
		end
		k:pose(a, a + 0.2, down, down + 0.2, { neck = 0.35, ears = 1, jaw = -0.5, tail = 0.8, arms = 1, spread = 1 })
		k:pose(down, down + 0.1, down + 0.2, down + 0.4, { neck = -0.25, ears = -1, chest = -0.05 })
		wobble(k, down + 0.2, up, "roll", 0.12, 11)
		wobble(k, down + 0.2, up, "look", 0.5 * d, 6)
		wobble(k, down + 0.2, up, "whip", 0.6, 12, 0.8)
		k:cue(a, "skid", 0.5)
		k:cue(down, "thud", 0.7)
		o.shove(down, k.thing.LookVector * 0.35 * d)
		k:snow(down, V3(0, 0.2, 0), 1.6 + 0.12 * k.h, 0.8)
		for n = 0, 3 do
			local w = n * pi / 2 + 0.6
			local far = k.foot.half + 1.2
			Touch.burst(k, down + 0.02, V3(far * cos(w) * 0.6, 0.4, far * sin(w)), if n % 2 == 0 then "snow" else "crumb", 5, 0.9)
		end
		for q = down + 0.3, up - 0.1, 0.2 do
			k:cue(q, "peck", 0.4)
			o.shove(q, k.thing.RightVector * (0.2 * (if math.floor(q * 5) % 2 == 0 then 1 else -1)))
		end
	end
	k:wait(last + rise)
	return last + rise
end
-- Выросший: вся полоса ему один конёк. Отступил, поставил лапу, оттолкнулся другой раз и два, лапа уехала вперёд вместе с полосой: шпагат. Замер. Подтянул обратно, будто так и надо.
local function behind(k: any, reach: number): (Vector3, number, Vector3) -- где встать, чтобы полоса лежала перед ним: место, поворот, куда смотрит полоса
	local best, yaw, dir, most = Vector3.zero, 0, V3(0, 0, -1), -99
	for _, s in { 1, -1 } do
		local d = k.thing.LookVector * s
		local w = Kit.face(d)
		if abs(w) > pi / 2 + 0.05 then
			continue
		end
		for far = reach, 0, -0.75 do
			local p = d * -far
			if Kit.free(k.info, p.X, p.Z, w) then
				if far - 1.5 * abs(w) > most then
					best, yaw, dir, most = p, w, d, far - 1.5 * abs(w)
				end
				break
			end
		end
	end
	return best, yaw, dir
end
local function sled(k: any, o: any, d: Vector3, far: (number) -> number) -- полоса едет вместе с тем, что на ней
	table.insert(o.body.layers, function(t: number): CFrame
		return CF(k.thing:VectorToObjectSpace(d * far(t)))
	end)
end
local LONG = { shroom_armadillo = true, lava_babirusa = true } -- длинная челюсть: разинутая достала бы до льда
local function conk(k: any, o: any): number
	local d = k.dir
	local t = min(0.4, k:notice(true) * 0.4)
	local v = k.body.speed * 0.62 * 1.2 / 1.25
	local reach = min(-k.foot.front + ICE - 1.5, 1.1 * k.h)
	local p, yaw, dir = behind(k, clamp(min(reach, (k.full - Lanes.REST - t - 2.6) / 2 * v), 0, 99))
	local calm = 1 + (if k.kind == "low" then 0.9 else 0.4) * abs(yaw) -- с поворотом тяжёлый переступает дольше: не так далеко
	if abs(yaw) > 0.3 then
		v /= calm
		p, yaw, dir = behind(k, clamp(min(reach, (k.full - Lanes.REST - t - 2.6) / 2 * v), 0, 99))
	end
	local a = max(t, k:go(t, p.X, p.Z, yaw, 1.2 / calm))
	local one, two = k:front(d), k:front(-d)
	local left = k.full - Lanes.REST - a - max(p.Magnitude / v, abs(yaw) / (k.body.whirl * 1.2 / calm) * 1.25)
	local m = clamp((left - 0.5) / 2.35, 0.8, 2.1) -- растянуть под всё дело
	local on = a + 0.32 * m
	local kick = 0.34 * m
	local slip = on + 0.1 + 2 * kick
	local wide = slip + 0.26
	local pull = wide + 0.55 * m
	local done = pull + 0.75 * m
	local e = done + 0.15
	local len = k.len
	local S = (if #k.legs == 2 then 0.45 elseif k.kind == "low" then 0.6 else 1) * len
	local function far(now: number): number -- на сколько уехала полоса вместе с лапой
		local x = 0
		for i = 0, 1 do
			x += 0.1 * len * ease((now - on - 0.1 - kick * (i + 0.45)) / (0.4 * kick))
		end
		x += (S - 0.2 * len) * ease((now - slip) / 0.26)
		x += 0.03 * len * sin(26 * (now - wide)) * hill(now, wide, wide + 0.05, pull - 0.15, pull)
		return x * (1 - ease((now - pull) / (done - pull)))
	end
	sled(k, o, dir, far)
	local rot = A(0, yaw, 0)
	local foot = p + rot * V3(one.a.X * (if #k.legs > 4 then 0.3 else 0.75), 0, one.a.Z - 0.12 * len)
	local top = k:top(0, 0)
	local function skate(now: number): Vector3
		return V3(foot.X, top, foot.Z) + dir * far(now)
	end
	k:paw(one, a, e + 0.2, { { on - 0.12, function(now: number): Vector3
		return skate(now) + V3(0, 0.3 * len, 0)
	end, -0.4 }, { on, skate, 0, hit = true }, { slip, skate, 0 }, { wide, skate, 0.2 }, { pull, skate, 0.2 }, { done, skate, 0 } })
	o.body.press(on, on + 0.1, 0.2, 0.05)
	k:cue(on, "peck", 0.6)
	-- Другая гребёт по снегу.
	if two and two ~= one then
		local points: { any } = {}
		for i = 0, 1 do
			local s = on + 0.1 + kick * i
			local function at(z: number, y: number): (number) -> Vector3
				return function(now: number): Vector3
					local q = k:home(two, now) + rot * V3(0, 0, z * len)
					return V3(q.X, k:top(q.X, q.Z) + y * len, q.Z)
				end
			end
			table.insert(points, { s + 0.2 * kick, at(-0.22, 0.2), -0.3 })
			table.insert(points, { s + 0.42 * kick, at(-0.22, 0), 0, hit = true })
			table.insert(points, { s + 0.85 * kick, at(0.22, 0), 0.3 })
			local w = s + 0.6 * kick
			k:cue(w, "gust", 0.4)
			Touch.burst(k, w, function(now: number): Vector3
				return k:home(two, now) + rot * V3(0, 0.4, 0.5 * len)
			end, "snow", 9, 1.6)
			k:pose(s, s + 0.4 * kick, s + 0.8 * kick, s + 1.1 * kick, { pitch = -0.05, neck = -0.1, roll = 0.04 * d, tail = 0.6 })
		end
		k:paw(two, on + 0.06, slip + 0.2, points)
		if #k.legs == 2 then -- гребёт одной лапой, крыльями держит равновесие
			Lanes.live(k, a + 0.1, slip + 0.05, 11, { roll = 0.05, neck = 0.1, spread = 0.35, slide = 0.02, look = 0.12 })
		end
	end
	-- Уехала: осел в шпагат.
	k:cue(slip, "skid", 1)
	k:cue(wide, "thud", 0.8)
	o.chips(slip + 0.1, function(now: number): Vector3
		return skate(now) + V3(0, 0.3, 0)
	end, 10, 1.6)
	k:snow(wide, skate(slip) + dir * S, 1.2 + 0.08 * k.h, 0.8)
	local pair = #k.legs == 2
	if k.kind == "hand" then -- ноги коротки и в шерсти: шпагата не видно, садится со всего маху
		Lie.rump(k, slip + 0.02, wide + 0.1, pull, done, 0.5)
	end
	k:pose(slip, wide, pull, done, { lift = if k.s == "inferno_dragon" then -0.05 elseif pair then -0.1 elseif #k.legs > 4 then -0.03 else -0.13, pitch = if pair then -0.15 elseif #k.legs > 4 then -0.06 else -0.2, slide = if pair then 0.02 else 0.08, roll = 0.05 * d })
	k:pose(slip, wide, wide + 0.2, pull + 0.1, { neck = 0.4, ears = 1.1, jaw = if LONG[k.s] then -0.2 else -0.7, tail = if k.s == "inferno_dragon" then 0.5 else 1, arms = 1.3, spread = 1.3 })
	k:pose(wide + 0.1, wide + 0.3, pull, pull + 0.3, { look = 0.7 * d })
	wobble(k, wide, pull, "roll", 0.03, 24)
	-- Подтянул, нос кверху.
	k:pose(pull + 0.05, pull + 0.3, done, done + 0.5, { neck = 0.26, chest = 0.1, look = -0.45 * d, shut = 0.8, tail = 0.4 })
	return k:go(e, 0, 0, 0, 1.2 / calm)
end
-- Рукастый выросший: полоса перед ним, а не под ним. Катнул её ладонью туда-сюда, понравилось; ступил, она поехала, сел на зад и едет.
local function palm(k: any, o: any): number
	local d = k.dir
	local len = k.len
	local t = min(0.2, k:notice(true) * 0.2)
	local arm = k:front(d)
	local p, yaw, dir = behind(k, clamp(-arm.a.Z + ICE + 0.34 * len, 0, 1.2 * k.h))
	local a = k:go(t, p.X, p.Z, yaw, 1.5)
	local v = k.body.speed * 0.62 * 1.5 / 1.25
	local left = k.full - Lanes.REST - a - 2 * p.Magnitude / v
	local m = clamp((left - 1.5) / 1.6, 0.6, 1.5)
	local on, off = a + 0.3, a + 0.3 + 1.2 * m
	local S = 0.32 * len
	local step = off + 0.12
	local q = p + dir * min(p.Magnitude, 0.75 * p.Magnitude + 0.3) -- стал на неё
	local go = k:go(step, q.X, q.Z, yaw, 1.5)
	local slide = clamp(0.3 * k.h, 1.5, 5)
	while slide > 1 and not Kit.free(k.info, q.X + dir.X * slide, q.Z + dir.Z * slide, yaw) do
		slide -= 0.5
	end
	local e = q + dir * slide
	local stop = k:skid(go, 0.5, e.X, e.Z, yaw)
	local up = stop + 0.7 * m
	k:wait(up + 0.35)
	local back = k:go(up + 0.35, 0, 0, 0, 1.4)
	local function far(now: number): number
		if now < off + 0.1 then -- туда-сюда под ладонью
			return S * sin(2 * pi * (now - on) / (0.6 * m)) * hill(now, on, on + 0.1, off - 0.15, off)
		elseif now < up then -- едет под ним
			return max(0, (k.path(now).at.Position - q):Dot(dir)) * hill(now, go - 0.05, go + 0.05, 99, 99)
		end
		return slide * (1 - ease((now - up) / 0.4)) -- вставая, отпихнул её назад
	end
	sled(k, o, dir, far)
	local hold = V3(0, k:top(0, 0), 0) - dir * (ICE - 1.6) + A(0, yaw, 0) * V3(0.3 * arm.a.X, 0, 0)
	local function hand(now: number): Vector3
		return hold + dir * far(now)
	end
	k:paw(arm, a, off + 0.3, { { on - 0.1, function(now: number): Vector3
		return hand(now) + V3(0, 0.35 * len, 0)
	end, -0.4 }, { on, hand, 0, hit = true }, { off, hand, 0 } })
	k:cue(on, "peck", 0.7)
	for i = 0, 3 do
		k:cue(on + 0.1 + 0.3 * m * i, "skid", 0.5)
	end
	k:pose(a, on, off, off + 0.25, { pitch = -0.16, neck = 0.3, chest = 0.1, lift = -0.05, ears = 0.5 })
	wobble(k, on, off, "tilt", 0.3 * d, 2 * pi / (0.6 * m))
	k:pose(off, off + 0.15, go - 0.1, go + 0.1, { neck = 0.25, jaw = -0.4, ears = 0.8, tail = 0.7 })
	-- Поехала: руки вверх, сел.
	Lie.rump(k, go, go + 0.36, up, up + 0.35, 0.6)
	k:pose(go, go + 0.15, up - 0.1, up + 0.2, { arms = 1.5, neck = 0.3, jaw = -0.8, ears = 1, tail = 1 })
	wobble(k, go + 0.3, up, "roll", 0.12, 9)
	k:cue(go, "skid", 1)
	k:cue(go + 0.34, "thud", 1.2)
	k:snow(go + 0.34, q + dir * slide, 1.5 + 0.08 * k.h, 1)
	for now = go, stop, 0.1 do
		o.chips(now, function(at: number): Vector3
			return dir * (far(at) + ICE)
		end, 6, 1.6)
	end
	return back
end
-- Большой без лап: носом толкает полосу, как санки, и тащит обратно.
local function puck(k: any, o: any): number
	local t = min(0.4, k:notice(true) * 0.4)
	local point = if k.s == "prism_mantis" then "armR" elseif k:has("chin") then "chin" else "nose"
	local tip = k:tip(point)
	local p, yaw, dir = behind(k, clamp(-tip.Z + 3, 0, 1.2 * k.h))
	local low = 0.2
	local down = if k.air then (if k.kind == "tent" or k.s == "crystal_dragon" then 1.6 else 0.5) - Touch.keel(k, -low) else 0
	local function go(at: number, q: Vector3, y: number, w: number, time: number): number
		if k.air then
			k:glide(at + time, q.X, y, q.Z, w)
			return at + time
		end
		return k:go(at, q.X, q.Z, w, 1.4) -- шагом: при 1.1 богомол не успевал вернуться и догонял план бегом
	end
	k:wait(t)
	local on = go(t, p, down, yaw, max(0.9, p.Magnitude / k.body.speed + 0.3 * abs(yaw)))
	local S = 0.42 * k.h
	while S > 1 and not Kit.free(k.info, p.X + dir.X * S, p.Z + dir.Z * S, yaw) do
		S -= 1
	end
	local a = on + 0.12
	local m = clamp((k.full - Lanes.REST - a) / 3.1, 0.7, 1.6)
	k:wait(a)
	local b = go(a, p + dir * S, down, yaw, 0.7 * m)
	local c = b + 0.3 * m
	k:wait(c)
	local e = go(c, p, down, yaw, 0.8 * m)
	local function far(now: number): number
		return if now < a or now > e + 0.05 then 0 else max(0, (k.path(now).at.Position - p):Dot(dir))
	end
	if k.air then
		Touch.aloft(k, t + 0.2, e + 0.9)
	end
	sled(k, o, dir, far)
	local base = V3(0, 0.3, 0) + dir * clamp((p + A(0, yaw, 0) * V3(0, 0, tip.Z)):Dot(dir), -ICE + 1, ICE - 1)
	local BREATH = { toxic_angler = true, crystal_dragon = true, moon_moth = true, candy_hippocampus = true, star_anomalocaris = true }
	if k.kind == "tent" or BREATH[k.s] then -- мордой до льда не достать: выдохнул, полоса уехала, втянул воздух, приехала
		for i, w in { a, c } do
			k:cue(w - 0.05, "gust", 1)
			k:pose(w - 0.4, w - 0.12, w - 0.08, w + 0.05, { chest = 0.14, neck = 0.16, jaw = -0.2, slide = 0.03 })
			k:pose(w - 0.05, w + 0.08, w + 0.4 * m, w + 0.6 * m, { chest = -0.1, neck = if i == 1 then -0.16 else 0.1, jaw = -1, ears = 0.8 })
			for n = 0, 2 do
				Touch.burst(k, w + 0.12 * n, function(now: number): Vector3
					return base + dir * (far(now) - 1) + V3(0, 0.4, 0)
				end, "snow", 6, 1.8)
			end
		end
	else
		k:touch(point, on - 0.3, on, e, e + 0.3, function(now: number): Vector3
			return base + dir * far(now)
		end, 0.5)
	end
	k:pose(on - 0.4, on, e, e + 0.4, { pitch = -low, tail = 0.6, beat = 0.5, spread = 0.8 })
	wobble(k, a, e, "whip", 0.7, 8)
	k:cue(on, "peck", 0.7)
	k:cue(a + 0.1, "skid", 0.9)
	k:cue(c + 0.1, "skid", 0.6)
	for now = a + 0.1, e, 0.12 do
		o.chips(now, function(at: number): Vector3
			return base + dir * (far(at) + (if at < c then 3 else -3))
		end, 4, 1.5)
	end
	k:pose(b - 0.05, b + 0.12, c, c + 0.2, { ears = 0.8 })
	k:pose(e + 0.1, e + 0.4, e + 0.7, e + 1.1, { neck = 0.3, chest = 0.08, spread = 1.2, beat = 0.9, tail = if k.air then -0.3 else 1 })
	k:wait(e + 0.1)
	return go(e + 0.1, Vector3.zero, 0, 0, max(0.8, p.Magnitude / k.body.speed + 0.3 * abs(yaw)))
end

return {
	slip = Bow.hurry(function(k: any): any
		k.straight = true -- едет по льду вдоль, вполоборота его не ставить
		local o = ice(k)
		local kind = k.kind
		local stop
		local l = if k.big then nil else Lanes.find(k, ICE, false, min(4, 0.25 * (k.body.nose + k.body.back) + 1))
		if l then
			if k.kind == "heavy" or k.kind == "hand" then -- пятиться долго: садится, где стоит
				l.lo = max(l.lo, -1)
			elseif not k.air then
				l.lo = max(l.lo, -ICE - 0.3)
			end
		end
		local own = if k.fan and k.big then Lanes.find(k, ICE, false, 0) else nil
		if own then
			stop = ball(k, o, own)
		elseif k.big then
			stop = if k.air or not k.legs[1] then puck(k, o) elseif kind == "hand" then palm(k, o) else conk(k, o)
		elseif k.air then
			if not l then
				return nil
			end
			stop = skim(k, o, l)
		elseif not l then
			stop = splits(k, o)
		elseif k.s == "leaf_pangolin" then
			stop = ball(k, o, l)
		elseif k.s == "shroom_armadillo" then
			stop = shell(k, o, l)
		elseif k.s == "prism_mantis" then
			stop = splat(k, o, l)
		elseif kind == "hop" then
			stop = surf(k, o, l)
		elseif k.s == "celestial_qilin" then
			stop = skate(k, o, l)
		elseif kind == "hoof" then
			stop = star(k, o, l)
		elseif kind == "bird" then
			stop = swallow(k, o, l)
		elseif kind == "low" or k.s == "walrus_pup" then
			stop = belly(k, o, l)
		else
			stop = sit(k, o, l)
		end
		Touch.guard(k)
		Lanes.wings(k)
		Lanes.finish(k, stop)
		return Bow.done(k)
	end),
}
