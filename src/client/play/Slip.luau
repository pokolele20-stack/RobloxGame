--!strict
-- Ледянка: отошёл на край, прыгнул на лёд и поехал, каждый на своём: заяц доской, кошка на заду волчком, копытный врастопырку, черепаха шайбой, птица ласточкой, парящий на крыле. В конце сугроб, от него отскочил обратно на место.
-- Панголин поскользнулся, со страху свернулся и катится на спине. Кому разъехаться негде, у того на льду расползаются лапы.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Ride = require(script.Parent.Ride)
local Acts = require(script.Parent.Acts)
local Touch = require(script.Parent.Touch)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, abs, sin, cos, exp, clamp = math.pi, math.min, math.max, math.abs, math.sin, math.cos, math.exp, math.clamp
local ease, hill = Kit.ease, Kit.hill
local ICE = 6.4 -- полдлины льда
local function airtime(up: number): number
	return math.sqrt(8 * up / Kit.G)
end

type Lane = { d: Vector3, yaw: number, lo: number, hi: number, at: (number) -> (number, number) }
-- Место лап при этой середине и повороте -> место зверя.
local function body(k: any, x: number, z: number, yaw: number): Vector3
	return V3(x, 0, z) - A(0, yaw, 0) * V3(0, 0, k.foot.mid)
end
local function free(k: any, x: number, z: number, yaw: number): boolean
	local p = body(k, x, z, yaw)
	return Kit.free(k.info, p.X, p.Z, yaw)
end
-- Дорожка: по льду в ту сторону, куда зверь почти смотрит. lo, hi: докуда назад и вперёд от середины льда пускает двор.
local function lane(k: any): Lane?
	local best: Lane?, most = nil, 0
	for _, s in { 1, -1 } do
		local d = k.thing.LookVector * s
		local yaw = Kit.face(d)
		if abs(yaw) > pi / 2 + 0.05 then
			continue
		end
		local function reach(way: number, far: number): number
			local r = 0
			while r < far and free(k, d.X * way * (r + 0.5), d.Z * way * (r + 0.5), yaw) do
				r += 0.5
			end
			return min(r, far)
		end
		local half = k.foot.half
		local hi, lo = reach(1, max(ICE + 0.5 - half, 3.6)), reach(-1, ICE - 0.2 + half)
		local own = hi + lo - 1.5 * abs(yaw)
		if hi + lo > 5 and own > most then
			most = own
			best = { d = d, yaw = yaw, lo = -lo, hi = hi, at = function(q: number): (number, number)
				return d.X * q, d.Z * q
			end }
		end
	end
	return best
end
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

type Trip = { back: number, go: number, bump: number, home: number, stop: number, r: any }
-- Весь путь: отошёл на край, поехал, въехал в снег, отскочил на место. spin: сколько довернётся за первый проезд, turn: сколько лишних на обратном.
-- start(t, ready): чем трогается, возвращает { секунда, с какого места едет, скорость } или nil: оттолкнулся ногами.
local function trip(k: any, o: any, l: Lane, t: number, q: { spin: number?, turn: number?, wind: number?, start: any?, speed: number?, rest: number?, side: number?, rate: number? }): Trip
	local side = q.side or 0
	local lo, hi = l.lo, l.hi
	local sx, sz = l.at(lo)
	local p = body(k, sx, sz, l.yaw)
	local back = if lo < -0.6 then k:go(t, p.X, p.Z, l.yaw, min(1.9, (q.rate or if k.kind == "paw" or k.kind == "hop" then 1.05 else 0.85) * (1 + 0.4 * (k.hurry or 0)))) else k:go(t, p.X, p.Z, l.yaw)
	local go, from, v = back + (q.wind or 0.35), lo, 3
	if q.start then
		go, from, v = q.start(back, go)
	end
	local top = q.speed or min(14, 9.5 + 0.35 * k.h)
	local long = hi - from
	local spin = q.spin or 0
	local r = Ride.run(k, go, { way = function(s: number): (number, number, number)
		local x, z = l.at(from + s)
		return x, z, l.yaw + side + spin * ease(s / max(1, long))
	end, long = long, push = v, rub = if v > 6 then 2 else -38, most = top, hold = max(long * 0.5, long - 1.6) })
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
	local ex, ez = l.at(hi + k.foot.half + 0.6)
	local bump = r.t
	o.shove(bump - 0.08, l.d * 0.35)
	o.bank(bump - 0.1, V3(ex, 0, ez), if k.big then 1.4 else 0.9)
	k:cue(go + 0.05, "skid", 0.6)
	-- Обратно: оттолкнулся от сугроба и приехал на место, доворачиваясь мордой, как стоял.
	local home = bump + (q.rest or 0.35)
	local cx, cz = l.at(hi)
	local mid = k.foot.mid
	local yaw = l.yaw + side + spin
	local to = (q.turn or 0) * 2 * pi
	if spin ~= 0 or side ~= 0 then -- докручивается в ту же сторону
		to = 2 * pi * math.round((yaw + (q.turn or 0) * 2 * pi) / (2 * pi))
	end
	local far = V3(cx, 0, cz - mid).Magnitude
	local stop = home
	if far > 0.4 or abs(yaw - to) > 0.1 then
		local span = max(far, 1.6 * abs(yaw - to), 1.5)
		local b = Ride.run(k, home, { way = function(s: number): (number, number, number)
			local u = s / span
			return cx * (1 - u), cz + (mid - cz) * u, yaw + (to - yaw) * u
		end, long = span, push = 1.5, rub = -30, most = min(9, 4 + 0.7 * span), hold = 0.3 * span })
		stop = b.t
	end
	local s = k:last()
	table.insert(k.stops, { stop + 0.3, 0, 0, y = 0, yaw = to })
	local _ = s
	return { back = back, go = go, bump = bump, home = home, stop = stop, r = r }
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
	k:pose(t, down, down + 0.15, down + 0.3, { neck = -0.16, ears = 0.4, slide = 0.02 })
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

-- Заяц и богомол: боком, как на доске.
local function surf(k: any, o: any, l: Lane): number
	local t = test(k, k:notice(true) * 0.7)
	local d = k.dir
	local j = trip(k, o, l, t, { side = 1.35 * d, spin = 0, start = pounce(k, l, 1.3 + 0.08 * k.h, 3.4, 1.35 * d), rest = 0.22, turn = d })
	k:pose(j.back, j.back + 0.15, j.go - airtime(1.3), j.go - 0.1, { ears = 0.6, tail = 0.4, neck = -0.1 })
	k:pose(j.go - 0.1, j.go + 0.12, j.bump - 0.1, j.bump + 0.1, { lift = -0.09, arms = 1, spread = 0.9, tail = 0.5, ears = -0.9, neck = 0.1, look = -0.9 * d, jaw = -0.3 })
	wobble(k, j.go, j.bump, "roll", 0.17, 8)
	wobble(k, j.go, j.bump, "tilt", -0.2, 8, 0.5)
	k:pose(j.bump - 0.12, j.bump, j.bump + 0.05, j.home + 0.2, { roll = -0.22 * d, lift = -0.05, ears = 0.8, arms = 1.2 })
	k:pose(j.home, j.home + 0.2, j.stop - 0.2, j.stop + 0.1, { arms = 1.1, spread = 1, ears = 0.5, neck = 0.16, tail = 0.7, lift = -0.04 })
	trail(k, o, j.go, j.bump, 3, 0.8)
	return j.stop
end
-- Стопа на льду: нога от таза вытянута в сторону dir (оси зверя), почти прямая, иначе колено уходит под лёд.
local function out(k: any, l: any, t: number, body: CFrame, dir: Vector3, share: number): Vector3
	local hip = body * l.h
	local full = share * ((l.l1 or 0.5 * k.len) + (l.l2 or 0.5 * k.len))
	local y = k:top(hip.X, hip.Z)
	local dy = hip.Y - y - l.a.Y
	local far = math.sqrt(max(0.05 * full * full, full * full - dy * dy))
	local p = hip + k.path(t).at.Rotation * dir.Unit * far
	return V3(p.X, k:top(p.X, p.Z) + 0.03, p.Z)
end
-- Сел на зад: корпус вверх, задние лапы вперёд по льду, передние машут в воздухе. a..b садится, c..d встаёт.
local function rump(k: any, a: number, b: number, c: number, d: number, tilt: number)
	local len = k.len
	Touch.lay(k, a, b, c, d, function(): Vector3
		return V3(tilt, 0, 0)
	end, function(l: any, t: number, _: number, body: CFrame): Vector3?
		local here = k.path(t).at
		local hip = body * l.h
		if l.front and #k.legs > 2 then
			return hip + here.Rotation * V3(l.side * 0.3 * len, (-0.3 + 0.16 * sin(15 * (t - a) + l.side)) * len, -0.62 * len)
		end
		return out(k, l, t, body, V3(l.side * 0.3, 0, -1), 0.86)
	end, function(l: any): number
		return if l.front and #k.legs > 2 then -0.7 else -0.5
	end)
end
-- На пузо, лапы врозь звездой. back: все лапы назад, как у пингвина. under: втянул под себя.
local function flop(k: any, a: number, b: number, c: number, d: number, back: boolean?, under: boolean?)
	Touch.lay(k, a, b, c, d, function(): Vector3
		return Vector3.zero
	end, function(l: any, t: number, _: number, body: CFrame): Vector3?
		if under then
			local p = k.path(t).at * V3(0.65 * l.a.X, 0, 0.7 * l.a.Z)
			return V3(p.X, k:top(p.X, p.Z) + 0.05, p.Z)
		end
		return out(k, l, t, body, if back then V3(l.side * 0.45, 0, 1) else V3(l.side, 0, if l.front then -0.9 else 0.9), 0.95)
	end)
end
-- Подход по нраву: пробует лёд, робкий дважды, смелый не пробует вовсе.
local function approach(k: any): number
	local t = k:notice(true) * 0.7
	local n = k.temper
	if n == "brave" or n == "naughty" or n == "proud" then
		return t
	end
	t = test(k, t)
	return if n == "shy" and k.full > 5.8 then test(k, t + 0.25) else t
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

-- Мягкие лапы, рукастые, тяжёлые: лапы убежали вперёд, шлёп на зад и поехал; лёгкие ещё и крутятся.
local function sit(k: any, o: any, l: Lane): number
	local t = approach(k)
	local d = k.dir
	local light = k.kind == "paw"
	local j = trip(k, o, l, t, { spin = if light then (if k.joke then 4 else 2) * pi * d else 0, start = if light then pounce(k, l, 1 + 0.06 * k.h, 3 + 0.12 * k.h) else nil, wind = 0.4, rest = 0.5 })
	k:pose(j.back - 0.1, j.back + 0.15, j.go - 0.3, j.go - 0.1, { lift = -0.07, slide = 0.05, neck = -0.1, ears = -0.4, tail = 0.4 })
	rump(k, j.go, j.go + 0.26, j.bump + 0.05, j.home + 0.25, if k.kind == "heavy" then 0.62 else 0.78)
	k:pose(j.go, j.go + 0.25, j.bump, j.home + 0.2, { neck = -0.3, head = -0.12, ears = 0.8, jaw = -0.4, tail = -0.3, arms = 0.8 })
	wobble(k, j.go, j.bump, "tilt", 0.14, 9)
	k:pose(j.bump - 0.05, j.bump + 0.05, j.bump + 0.12, j.bump + 0.3, { neck = -0.25, ears = -1.4, jaw = 0.3 })
	dizzy(k, j.bump + 0.15, if light then 1 else 0.5)
	k:cue(j.go + 0.24, "thud", 0.4)
	o.shove(j.go + 0.24, l.d * -0.2)
	trail(k, o, j.go, j.bump, 3, 0.9)
	return j.stop
end
-- Копыта: молотят на месте, разъехались, шлёп на живот и поехал звездой, доворачиваясь задом наперёд.
local function star(k: any, o: any, l: Lane): number
	local t = k:notice(true) * 0.7
	local j = trip(k, o, l, t, { wind = 0.75, spin = (if k.joke then 3 else 1) * pi * k.dir, rest = 0.6 })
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
	for i = 0, 5 do
		k:cue(a + 0.08 + 0.11 * i, "peck", 0.35)
		o.chips(a + 0.1 + 0.11 * i, function(now: number): Vector3
			return k.path(now).at * V3(0, 0.2, k.foot.back or 0)
		end, 2, 0.8)
	end
	wobble(k, a, b, "roll", 0.05, 24)
	k:pose(a, a + 0.12, b - 0.1, b + 0.05, { neck = 0.14, ears = 0.9, tail = 0.5, jaw = -0.3, lift = -0.05 })
	flop(k, b, b + 0.22, j.bump + 0.12, j.home + 0.3)
	k:pose(b, b + 0.2, j.bump, j.home + 0.25, { neck = 0.24, ears = -0.7, jaw = -0.45, tail = 0.5 })
	dizzy(k, j.bump + 0.1, 0.8)
	k:cue(b + 0.2, "thud", 0.5)
	o.shove(b + 0.2, l.d * -0.25)
	trail(k, o, j.go, j.bump, 4, 1)
	return j.stop
end
-- Птица: ласточка на одной ноге.
local function swallow(k: any, o: any, l: Lane): number
	local t = k:notice(true) * 0.7
	local d = k.dir
	local j = trip(k, o, l, t, { wind = 0.35, rest = 0.35, turn = d * (if k.joke then 2 else 1), start = pounce(k, l, 0.8 + 0.05 * k.h, 3) })
	local leg = k:front(-d)
	local function up(now: number): Vector3
		return k:home(leg, now) + k.path(now).at.Rotation * V3(0, 0.75 * k.len, 0.8 * k.len)
	end
	k:paw(leg, j.go + 0.1, j.bump + 0.15, { { j.go + 0.35, up, 1 }, { j.bump - 0.12, up, 1 } })
	k:pose(j.back, j.back + 0.15, j.go - 0.3, j.go - 0.1, { neck = -0.1, spread = 0.5, tail = 0.3 })
	k:pose(j.go + 0.05, j.go + 0.35, j.bump - 0.15, j.bump + 0.05, { pitch = -0.4, neck = 0.42, head = 0.22, spread = 1.3, beat = 0.45, tail = 0.6, shift = 0.03 * d, ears = 0.4 })
	wobble(k, j.go + 0.1, j.bump, "roll", 0.08, 7)
	k:pose(j.bump - 0.12, j.bump, j.bump + 0.1, j.home + 0.2, { beat = 1, spread = 1, pitch = 0.12, neck = 0.1, jaw = -0.3, lift = -0.05 })
	k:pose(j.home, j.home + 0.2, j.stop - 0.2, j.stop + 0.2, { spread = 1, beat = 0.55, neck = 0.2, tail = 0.5 })
	trail(k, o, j.go, j.bump, 2, 0.7)
	return j.stop
end
-- Низкие: на животе, лапы назад, как пингвин. Черепаха втянула всё и крутится шайбой.
local function belly(k: any, o: any, l: Lane): number
	local t = approach(k)
	local puck = k.s == "grove_tortoise"
	local d = k.dir
	local j = trip(k, o, l, t, { start = if puck then nil else pounce(k, l, 0.9 + 0.05 * k.h, 3), rest = 0.5, spin = if puck then 4 * pi * d else if k.joke then 2 * pi * d else 0, wind = 0.45 })
	k:pose(j.back - 0.1, j.back + 0.15, j.go - 0.4, j.go - 0.2, { lift = -0.05, slide = 0.04, neck = -0.1, tail = 0.4 })
	if puck then
		flop(k, j.go - 0.22, j.go + 0.05, j.bump + 0.25, j.home + 0.35, false, true)
		k:pose(j.go - 0.25, j.go + 0.05, j.bump + 0.2, j.home + 0.2, { neck = -0.5, head = 0.45, shut = 1, tail = -0.5 })
		dizzy(k, j.home + 0.1, 1)
	else
		flop(k, j.go + 0.02, j.go + 0.18, j.bump + 0.1, j.home + 0.25, true)
		k:pose(j.go - 0.02, j.go + 0.1, j.bump, j.home + 0.2, { neck = 0.2, ears = -0.8, tail = 0.5, jaw = -0.35 })
		wobble(k, j.go, j.bump, "whip", 0.6, 11, 0.9)
		wobble(k, j.go, j.bump, "look", 0.25, 5.5)
	end
	k:cue(j.go + 0.05, "thud", 0.4)
	trail(k, o, j.go, j.bump, 4, 0.9)
	return j.stop
end
-- Панголин (и броненосец без пробы): поскользнулся, свернулся со страху и катится клубком. В конце из клубка сперва нос.
local function ball(k: any, o: any, l: Lane): number
	local fan = k.fan
	local t = if k.s == "leaf_pangolin" then test(k, k:notice(true) * 0.7) else k:notice(true) * 0.7
	local rest = if fan then 1.5 else 0.75
	local j = trip(k, o, l, t, { wind = 0.5, rest = rest, speed = if fan then 7 else 9 })
	local go, bump = j.go, j.bump
	-- Лапы разъехались, испугался.
	k:pose(j.back, j.back + 0.12, go - 0.25, go - 0.1, { neck = 0.2, ears = 0.9, tail = 0.6, lift = -0.05, jaw = -0.4 })
	local r = 0.36 * k.h
	local long = l.hi - l.lo
	local turns = max(1, math.round(long / (2 * pi * r) * 0.9))
	local pivot = k.rig.nodes[k.rig.index.Body].home
	Touch.lay(k, go - 0.18, go + 0.04, bump + 0.3, j.home + 0.1, function(now: number): Vector3
		local u = clamp(j.r.s(now) / max(0.1, long), 0, 1)
		local w = if now <= go or now >= bump then 0 else 2 * pi * turns * u
		return V3(-(w % (2 * pi)), 0, 0)
	end, function(leg: any, _: number, _: number, body: CFrame): Vector3? -- лапы прижаты к животу и крутятся вместе с ним
		return body * (V3(leg.a.X * 0.6, 0, leg.a.Z):Lerp(V3(leg.a.X * 0.6, pivot.Y, pivot.Z), 0.55))
	end, nil, "^Head")
	k:pose(go - 0.2, go + 0.02, bump + 0.25, bump + 0.5, { neck = -0.7, head = -0.5, chest = -0.35, tail = -0.9, shut = 1, ears = -0.6 })
	o.shove(bump, l.d * 0.3)
	k:cue(bump, "peck", 0.7)
	if fan then -- из клубка нос, огляделся: никто не смеётся
		k:pose(bump + 0.45, bump + 0.65, bump + 0.85, bump + 1.05, { look = 0.6 * k.dir, neck = 0.1, ears = 0.5 })
		k:pose(bump + 0.9, bump + 1.1, bump + 1.25, bump + 1.5, { look = -0.6 * k.dir, neck = 0.14, ears = 0.7 })
	else
		dizzy(k, bump + 0.5, 1)
	end
	trail(k, o, go, bump, 3, 0.8)
	return j.stop
end
-- Парящий: зашёл с края, лёг на бок и чертит по льду, взмыл и домой.
local function skim(k: any, o: any, l: Lane): number
	local t = k:notice(true) * 0.7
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
	local b = a + 0.35 + long / 9
	local n = 8
	for i = 1, n do
		local u = i / n
		local x, z = l.at(l.lo + long * u)
		local spin = if tent then 4 * pi * d * ease(u) else 0
		k:glide(a + (b - a) * u, x, 0, z, l.yaw + spin)
	end
	Touch.lay(k, a, a + 0.35 * (b - a), b - 0.1, b + 0.35, function(): Vector3
		return V3(0, 0, if tent then 0 else 0.55 * d)
	end, nil, nil, ".", -0.09 * k.h)
	k:pose(a, a + 0.3, b - 0.2, b, { arms = if tent then 1 else 0.4, fold = 0.2, neck = 0.1, ears = -0.6, jaw = -0.3, tail = 0.3 })
	for now = a + 0.35 * (b - a), b, 0.07 do
		o.chips(now, function(at: number): Vector3
			local p = k.path(at).at.Position
			return V3(p.X, k:top(p.X, p.Z) + 0.15, p.Z)
		end, 3, 0.9)
	end
	k:cue(a + 0.35 * (b - a), "skid", 0.6)
	k:cue(b, "gust", 0.6)
	o.shove(a + 0.37 * (b - a), l.d * 0.2)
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
-- Разъехаться негде: лапы расползлись на месте, шлёп на пузо, лёд ходит ходуном; поскрёбся и вскочил.
local function splits(k: any, o: any): number
	local t = approach(k)
	k:wait(t)
	local a = t + 0.25
	local down = a + 0.34
	local up = down + (if k.big then 1.35 else 1.1)
	k:pose(t - 0.05, t + 0.12, a, a + 0.15, { neck = 0.12, ears = 0.8, tail = 0.4 })
	flop(k, a, down, up, up + 0.4)
	k:pose(a, a + 0.2, down, down + 0.2, { neck = 0.35, ears = 1, jaw = -0.5, tail = 0.8, arms = 1, spread = 1 })
	k:pose(down, down + 0.1, down + 0.2, down + 0.4, { neck = -0.25, ears = -1, chest = -0.05 })
	wobble(k, down + 0.35, up, "roll", 0.09, 14)
	wobble(k, down + 0.35, up, "look", 0.4, 7)
	wobble(k, down + 0.35, up, "whip", 0.5, 14, 0.8)
	k:cue(a, "skid", 0.5)
	k:cue(down, "thud", if k.big then 1.2 else 0.7)
	o.shove(down, k.thing.LookVector * 0.35)
	k:snow(down, V3(0, 0.2, 0), 1.6 + 0.12 * k.h, if k.big then 1.4 else 0.8)
	for i = 0, 3 do
		local w = i * pi / 2 + 0.6
		local r = k.foot.half + 1.2
		Touch.burst(k, down + 0.02, V3(r * cos(w) * 0.6, 0.4, r * sin(w)), if i % 2 == 0 then "snow" else "crumb", 5, if k.big then 1.3 else 0.9)
	end
	for q = down + 0.4, up - 0.1, 0.2 do
		k:cue(q, "peck", 0.4)
		o.shove(q, k.thing.RightVector * (0.12 * (if math.floor(q * 5) % 2 == 0 then 1 else -1)))
	end
	k:wait(up + 0.42)
	return up + 0.42
end

return {
	slip = Bow.hurry(function(k: any): any
		k.straight = true -- едет по льду вдоль, вполоборота его не ставить
		local l = lane(k)
		local o = ice(k)
		local kind = k.kind
		local stop
		if k.air then
			if not l then
				return nil
			end
			stop = skim(k, o, l)
		elseif not l then
			stop = splits(k, o)
		elseif k.s == "leaf_pangolin" or k.s == "shroom_armadillo" then
			stop = ball(k, o, l)
		elseif kind == "hop" or k.s == "prism_mantis" then
			stop = surf(k, o, l)
		elseif kind == "hoof" then
			stop = star(k, o, l)
		elseif kind == "bird" then
			stop = swallow(k, o, l)
		elseif kind == "low" then
			stop = belly(k, o, l)
		else
			stop = sit(k, o, l)
		end
		k:finish(stop + 0.05)
		return Bow.done(k)
	end),
}
