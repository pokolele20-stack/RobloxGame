--!strict
-- Красный ковёр: каждый проходит по нему важно и по-своему, хлопушки снега по краям, в конце поклон. Низкие валяются, большие вытирают ноги.
-- Солнечный лев идёт медленно, в конце заносит лапу над голым снегом, думает и возвращается ещё важнее.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local Lanes = require(script.Parent.Lanes)
local Lie = require(script.Parent.Lie)
local Touch = require(script.Parent.Touch)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, abs, sin, exp, clamp = math.pi, math.min, math.max, math.abs, math.sin, math.exp, math.clamp
local ease, hill = Kit.ease, Kit.hill
local LONG, WIDE = 6.6, 3.2 -- полдлины и полширины
type Lane = Lanes.Lane

local function rug(k: any): any
	local o: any = { body = Acts.thing(k, "Body"), tugs = {} }
	table.insert(o.body.layers, function(t: number): CFrame
		local p = Vector3.zero
		for _, q in o.tugs do
			local u = t - q[1]
			if u > 0 then
				p += q[2] * ease(u / 0.09) * exp(-5 * u) * math.cos(9 * u)
			end
		end
		return CF(k.thing:VectorToObjectSpace(p))
	end)
	function o.tug(at: number, by: Vector3) -- дёрнули лапой: сдвинулся и расправился
		table.insert(o.tugs, { at, by })
	end
	-- Хлопушка снега с края ковра. q: вдоль дорожки, side: с какой стороны.
	function o.pop(at: number, l: Lane?, q: number, side: number, power: number)
		local d = if l then l.d else k.thing.LookVector
		local r = V3(-d.Z, 0, d.X)
		local p = d * q + r * side * (WIDE + 0.3)
		Touch.burst(k, at, p + V3(0, 0.4, 0), "snow", math.floor(4 + 5 * power), 0.9 * power)
		Touch.burst(k, at + 0.05, p + V3(0, 1.2 + power, 0), if k.s == "sun_lion" then "spark" else "crumb", math.floor(4 + 4 * power), 0.9 * power)
	end
	function o.salute(at: number, l: Lane?, q: number) -- с обоих краёв разом
		for i = 0, 2 do
			for _, side in { 1, -1 } do
				o.pop(at + 0.09 * i, l, q - 1.8 * i, side, 1.3 - 0.2 * i)
			end
		end
		k:cue(at, "toss", 0.8)
	end
	return o
end
-- Домой с конца ковра: лёгкие одним прыжком, тяжёлые пятятся.
local function home(k: any, t: number): number
	local s = k:last()
	local far = V3(s[2], 0, s[3]).Magnitude
	if k.air then
		local on = t + max(0.7, far / k.body.speed + abs(s.yaw) * 0.25)
		k:glide(on, 0, 0, 0, 0)
		return on
	end
	if k.kind == "hand" or k.kind == "heavy" or k.s == "grove_tortoise" or far + abs(s.yaw) < 0.6 then
		return k:go(t, 0, 0, 0, 0.7 * (1 + 0.4 * (k.hurry or 0)))
	end
	return k:leap(t + 0.22, 0, 0, 0, min(2.4, 0.8 + 0.05 * k.h + 0.05 * far), 0)
end
type Style = { high: number, tilt: number?, beat: number, over: { [string]: number }?, on: ((number, number, any) -> ())? }
-- Прошёл от одного конца до другого. Возвращает { a: пошёл, b: встал }.
local function parade(k: any, o: any, l: Lane, t: number, q: Style): (number, number)
	local a = Lanes.back(k, t, l, 0.8) + 0.1
	k:wait(a)
	local long = l.hi - l.lo
	local n = max(3, math.round(long / max(1.6, 0.62 * k.len)))
	n = min(n, math.floor(2.9 / q.beat))
	local b = a + n * q.beat * (1 - 0.15 * (k.hurry or 0))
	local x, z = l.at(l.hi)
	local p = Lanes.body(k, x, z, l.yaw)
	table.insert(k.stops, { b, p.X, p.Z, y = 0, yaw = l.yaw, how = "fly" })
	Lanes.march(k, a, b, n, q.high, q.tilt, function(at: number, i: number, leg: any)
		if leg.front or #k.legs == 2 then
			o.pop(at, l, l.lo + long * i / n + (if #k.legs == 2 then 0 else k.foot.half), leg.side, 0.55 + 0.08 * k.h * 0.5)
			k:cue(at, "thud", if k.kind == "heavy" then 0.7 else 0.25)
		end
		if q.on then
			q.on(at, i, leg)
		end
	end)
	Lanes.bob(k, a, b, n, "lift", 0.012, pi / 2, true)
	k:pose(a - 0.1, a + 0.25, b - 0.1, b + 0.2, q.over or {})
	return a, b
end

---------------------------------------------------------------------------
local WALK: { [string]: (k: any, o: any, l: Lane, t: number) -> number } = {}
-- Кошки: подиум. Плечами качает, взгляд через плечо, в конце разворот головы и хвост трубой.
function WALK.paw(k, o, l, t)
	local a, b = parade(k, o, l, t, { high = 0.3, beat = 0.3, tilt = -0.35, over = { neck = 0.18, tail = 0.7, ears = 0.3, chest = 0.05 } })
	local n = (b - a) / 0.3
	Lanes.bob(k, a, b, n, "roll", 0.06)
	Lanes.bob(k, a, b, n, "whip", 0.7, 0.8)
	Lanes.bob(k, a, b, n, "look", -0.18, 0.4)
	k:pose(b - 0.05, b + 0.18, b + 0.5, b + 0.75, { chest = 0.14, neck = 0.26, look = 0.85 * k.dir, tilt = 0.15 * k.dir, tail = 1, slide = -0.03, ears = 0.6 })
	o.salute(b + 0.16, l, l.hi)
	return home(k, b + 0.75)
end
-- Копыта: испанский шаг, в конце на дыбы.
function WALK.hoof(k, o, l, t)
	local a, b = parade(k, o, l, t, { high = 0.62, beat = 0.34, tilt = -0.7, over = { neck = 0.26, head = -0.16, tail = 0.7, chest = 0.05 } })
	Lanes.bob(k, a, b, (b - a) / 0.34, "neck", 0.07, 0, true)
	k:rear(b + 0.05, b + 0.42, b + 0.95, 0.62)
	o.salute(b + 0.95, l, l.hi)
	o.body.press(b + 0.95, b + 1, 0.3, 0.05)
	k:cue(b + 0.95, "thud", 0.7)
	return home(k, b + 1.25)
end
-- Тяжёлые: торжественный марш, ковёр подпрыгивает под каждой ногой, в конце трубит.
function WALK.heavy(k, o, l, t)
	local a, b = parade(k, o, l, t, { high = 0.4, beat = 0.44, tilt = -0.4, over = { neck = 0.16, tail = 0.5, chest = 0.04 }, on = function(at: number)
		o.body.press(at, at + 0.04, 0.2, 0.04)
	end })
	Lanes.bob(k, a, b, (b - a) / 0.44, "roll", 0.07)
	k:pose(b, b + 0.22, b + 0.3, b + 0.42, { neck = -0.24, lift = -0.05 })
	k:pose(b + 0.26, b + 0.5, b + 0.95, b + 1.2, { neck = 0.42, chest = 0.12, jaw = -0.7, ears = 0.9, tail = 0.8 })
	k:cue(b + 0.48, if k.s == "frost_mammoth" then "trumpet" else "roar", 0.7)
	o.salute(b + 0.5, l, l.hi)
	return home(k, b + 1.15)
end
-- Рукастые: идёт прямо, помахивает рукой направо и налево, в конце глубокий поклон.
function WALK.hand(k, o, l, t)
	local a, b = parade(k, o, l, t, { high = 0.4, beat = 0.36, tilt = -0.4, over = { neck = 0.12, pitch = 0.08, arms = 0.9, chest = 0.06 } })
	local n = (b - a) / 0.36
	Lanes.bob(k, a, b, n, "roll", 0.07)
	Lanes.bob(k, a, b, n, "chestY", 0.22)
	Lanes.bob(k, a, b, n, "arms", 0.5, 0.6, true)
	Lanes.bob(k, a, b, n, "look", 0.3, 0.8)
	k:pose(b, b + 0.24, b + 0.5, b + 0.8, { pitch = -0.34, chest = -0.2, neck = -0.25, arms = 1.4, spread = 1, reach = 0.4 })
	o.salute(b + 0.22, l, l.hi)
	return home(k, b + 0.8)
end
-- Птицы: строевой шаг, нога выше живота, крылья за спиной, в конце честь крыльями.
function WALK.bird(k, o, l, t)
	local a, b = parade(k, o, l, t, { high = 0.85, beat = 0.32, tilt = -1.2, over = { neck = 0.22, head = -0.1, chest = 0.1, pitch = 0.08, tail = 0.5, fold = 0.5 } })
	Lanes.bob(k, a, b, (b - a) / 0.32, "roll", 0.08)
	Lanes.bob(k, a, b, (b - a) / 0.32, "neck", 0.08, 0, true)
	k:pose(b - 0.02, b + 0.16, b + 0.6, b + 0.85, { spread = 1.4, beat = 1, chest = 0.12, neck = 0.32, jaw = -0.4, tail = 0.9 })
	k:cue(b + 0.14, "gust", 0.5)
	o.salute(b + 0.16, l, l.hi)
	return home(k, b + 0.8)
end
-- Прыгуны: по ковру вприпрыжку, выше и выше, в конце пируэт.
function WALK.hop(k, o, l, t)
	local at = Lanes.back(k, t, l) + 0.05
	local n = 3
	local keep = k.body.sink
	for i = 1, n do
		local x, z = l.at(l.lo + (l.hi - l.lo) * i / n)
		local p = Lanes.body(k, x, z, l.yaw)
		k.body.sink = if i == 1 then keep else 0.12
		local up = (if i == n then 2.2 else 0.8 + 0.4 * i) + 0.05 * k.h
		local land = k:leap(at, p.X, p.Z, 0, up, l.yaw + (if i == n then 2 * pi * k.dir else 0))
		k:pose(land - 0.42, land - 0.28, land - 0.12, land + 0.1, { ears = 0.9, arms = 1, tail = 0.7, neck = 0.15, spread = 0.8 })
		for _, side in { 1, -1 } do
			o.pop(land, l, l.lo + (l.hi - l.lo) * i / n, side, 0.5 + 0.2 * i)
		end
		o.body.press(land, land + 0.05, 0.25, 0.04)
		k:cue(land, "thud", 0.25 + 0.1 * i)
		at = land + 0.02
	end
	k.body.sink = keep
	k:last().yaw = l.yaw + 2 * pi * k.dir
	o.salute(at, l, l.hi)
	k:pose(at + 0.1, at + 0.3, at + 0.55, at + 0.8, { pitch = -0.2, neck = -0.2, arms = 1, ears = -0.5, tail = 0.8 })
	local s = k:last()
	local e = at + 0.75
	return k:leap(e, 0, 0, 0, 1.1 + 0.05 * k.h, s.yaw - (l.yaw))
end
-- Низкие: прошёл два шага, не удержался, на спину и валяется, как собака на ковре.
function WALK.low(k, o, l, t)
	k:wait(t)
	local a = t + 0.15
	local turn = 0.5 + 0.012 * k.h
	local b = a + turn
	local c = b + clamp(k.full - 4.4, 1.25, 2.4)
	local d = k.dir
	local sail = k.s == "crystal_dimetrodon" -- с парусом на спину не лечь: трётся животом
	k:pose(t - 0.1, a, a + 0.1, a + 0.3, { neck = -0.2, lift = -0.06, tail = 0.4 })
	if sail then
		Lie.flop(k, a, b, c, c + 0.45)
		k:curve(b, c, "roll", function(now: number): number
			return 0.2 * sin(9 * (now - b)) * hill(now, b, b + 0.2, c - 0.2, c)
		end)
		k:curve(b, c, "slide", function(now: number): number
			return 0.05 * sin(9 * (now - b) + 1.2) * hill(now, b, b + 0.2, c - 0.2, c)
		end)
	else
		Lie.back(k, a, b, c, c + turn, d)
		k.balled = function(now: number): boolean
			return now > a and now < c + 0.4
		end
	end
	k:pose(a + 0.1, b, c, c + 0.3, { neck = if sail then 0.15 else -0.35, jaw = -0.5, ears = 0.5, tail = -0.3 })
	k:curve(b, c, "whip", function(now: number): number
		return 0.8 * sin(13 * (now - a) - 0.8) * hill(now, b, b + 0.15, c - 0.15, c)
	end)
	local r = V3(-l.d.Z, 0, l.d.X)
	for i = 0, math.floor((c - b) / 0.24) - 1 do
		local at = b + 0.24 * i
		o.tug(at, r * 0.28 * (if i % 2 == 0 then 1 else -1))
		o.pop(at, l, (if i % 2 == 0 then 1.5 else -1.5), if i % 2 == 0 then 1 else -1, 0.9)
		k:cue(at, "gust", 0.3)
	end
	k:cue(b - 0.05, "thud", 0.5)
	local up = c + turn + 0.05
	k:wait(up)
	k:move("shake", up, 0.8, 1)
	return up + 0.55
end
-- Парящие: низко и плавно, как шлейф, в конце поворот вокруг себя и поклон.
local function float(k: any, o: any, l: Lane, t: number): number
	local d = k.dir
	local x, z = l.at(l.lo)
	local a = t + max(0.6, abs(l.lo) / k.body.speed + 0.3)
	k:wait(t)
	k:glide(a, x, 0.5, z, l.yaw)
	local ex, ez = l.at(l.hi)
	local b = a + 1.7
	k:glide((a + b) / 2, (x + ex) / 2, 0.15, (z + ez) / 2, l.yaw)
	k:glide(b, ex, 0.3, ez, l.yaw)
	k:pose(a - 0.1, a + 0.2, b - 0.1, b + 0.2, { neck = 0.16, tail = 0.4, spread = 1, beat = 0.4, arms = 0.7 })
	k:curve(a, b, "roll", function(now: number): number
		return 0.24 * sin(7.4 * (now - a)) * hill(now, a, a + 0.2, b - 0.2, b)
	end)
	k:curve(a, b, "curl", function(now: number): number
		return 0.5 * sin(7.4 * (now - a) - 0.8) * hill(now, a, a + 0.2, b - 0.2, b)
	end)
	for i = 1, 4 do
		o.pop(a + 0.42 * i - 0.2, l, l.lo + (l.hi - l.lo) * i / 4, if i % 2 == 0 then 1 else -1, 0.8)
	end
	local e = b + 0.95
	k:glide(b + 0.45, ex * 0.8, 1.4 + 0.05 * k.h, ez * 0.8, l.yaw + pi * d)
	k:glide(e, ex * 0.6, 0.3, ez * 0.6, l.yaw + 2 * pi * d)
	k:pose(b, b + 0.2, e - 0.2, e, { spread = 1.2, arms = 1, beat = 0.9, pitch = 0.12 })
	k:cue(b + 0.1, "gust", 0.6)
	o.salute(b + 0.45, l, l.hi)
	k:pose(e - 0.05, e + 0.2, e + 0.45, e + 0.75, { pitch = -0.4, neck = -0.2, arms = -0.6, tail = 0.6 })
	k:glide(e + 0.4, ex * 0.5, 0.2, ez * 0.5, l.yaw + 2 * pi * d)
	local on = e + 0.4 + max(0.6, abs(l.yaw) * 0.35)
	k:glide(on, 0, 0, 0, 2 * pi * d)
	return on
end
-- Большой: ковёр ему как коврик у двери, вытирает ноги. Шаркает раз, два, три одной, потом другой, и притопнул.
local function wipe(k: any, o: any, t: number): number
	k:wait(t)
	local at = t + 0.1
	local len = k.len
	local d0 = k.thing.LookVector
	for _, leg in { k:front(k.dir), k:front(-k.dir) } do
		local a = at
		local n = if k.kind == "heavy" then 3 else 2
		local step = 0.3
		local b = a + 0.2 + n * step
		local function rub(now: number): Vector3
			local u = now - a - 0.2
			local p = k:home(leg, now) + k.path(now).at.Rotation * V3(0, 0, -0.34 * len * math.cos(pi * u / step * 2) * min(1, max(0, u + 0.2) * 5))
			return V3(p.X, k:top(p.X, p.Z) + 0.16 + (if #k.legs > 4 then 0.16 else 0.05) * len + 0.12 * len * max(0, sin(pi * u / step * 2)), p.Z)
		end
		k:paw(leg, a, b + 0.16, { { a + 0.18, rub, 0 }, { b, rub, 0 } })
		k:pose(a, a + 0.2, b - 0.05, b + 0.2, { neck = -0.12, look = 0.2 * leg.side, roll = (if #k.legs > 4 then 0.05 elseif k.kind == "heavy" then 0.12 else 0.2) * leg.side, shift = -0.05 * leg.side, chestY = 0.2 * leg.side, tail = 0.5, ears = 0.4 })
		for i = 1, n do
			local hit = a + 0.2 + step * (i - 0.4)
			o.tug(hit, d0 * 0.32 * (if d0.Z > 0 then 1 else -1))
			k:cue(hit, "skid", 0.4)
			Touch.burst(k, hit, function(now: number): Vector3
				return k:home(leg, now) + k.path(now).at.Rotation * V3(0, 0.5, 0.5 * len)
			end, if i % 2 == 0 then "snow" else "crumb", 6, 1.2)
		end
		at = b + 0.12
	end
	local e = at + 0.1
	if not k:front(1) then -- богомолу вытирать нечем: кланяется на три стороны
		for i = -1, 1 do
			local q = e + 0.75 * (i + 1)
			k:pose(q, q + 0.25, q + 0.45, q + 0.75, { pitch = -0.3, chest = -0.2, neck = -0.2, chestY = 0.35 * i, look = 0.3 * i, arms = 1.2, spread = 1 })
			o.salute(q + 0.25, nil, 2 * i)
		end
		e += 2.4
	end
	local tall = if k.kind == "heavy" then 0.34 elseif k.kind == "hand" then 0.85 else 0.6
	local held = if k.kind == "heavy" then 0.4 else 0.85 -- встал во весь рост и поклонился направо и налево
	k:rear(e, e + 0.36, e + held + 0.4, tall)
	if held > 0.5 then
		k:pose(e + 0.1, e + 0.36, e + held, e + held + 0.3, { arms = 1.5, spread = 1.2, neck = 0.2, tail = 0.8, jaw = -0.6 })
		k:curve(e + 0.3, e + held + 0.2, "roll", function(now: number): number
			return 0.2 * k.dir * sin(2 * pi * (now - e - 0.3) / (held - 0.1)) * hill(now, e + 0.3, e + 0.42, e + held, e + held + 0.2)
		end)
		k:curve(e + 0.3, e + held + 0.2, "look", function(now: number): number
			return 0.6 * k.dir * sin(2 * pi * (now - e - 0.3) / (held - 0.1))
		end)
		k:cue(e + 0.35, "roar", 0.7)
	end
	e += held - 0.32
	o.body.press(e + 0.72, e + 0.78, 0.5, 0.05)
	k:cue(e + 0.72, "thud", 1.3)
	o.salute(e + 0.74, nil, 3)
	o.salute(e + 0.74, nil, -1)
	k:snow(e + 0.72, V3(0, 0.2, -k.foot.half), 1.4 + 0.1 * k.h, 1)
	k:wait(e + 1.1)
	return e + 1.1
end
-- Споткнулся о край: шлёп носом, поднялся, будто так и надо.
local function trip(k: any, o: any, l: Lane, t: number): number
	local a, b = parade(k, o, l, t, { high = 0.35, beat = 0.3, over = { neck = 0.24, chest = 0.06, tail = 0.7, ears = 0.4 } })
	local _ = a
	Lie.flop(k, b + 0.02, b + 0.26, b + 0.85, b + 1.2)
	k:pose(b, b + 0.15, b + 0.25, b + 0.4, { neck = 0.3, ears = 1, jaw = -0.6, tail = 0.9 })
	k:pose(b + 0.24, b + 0.34, b + 0.6, b + 0.8, { neck = -0.1, ears = -0.9, shut = 1 })
	k:pose(b + 0.75, b + 0.95, b + 1.05, b + 1.25, { look = 0.7 * k.dir, neck = 0.1 })
	k:pose(b + 1.05, b + 1.25, b + 1.45, b + 1.7, { look = -0.6 * k.dir, neck = 0.26, chest = 0.1, tail = 0.8 })
	o.tug(b + 0.26, l.d * 0.5)
	o.salute(b + 0.28, l, l.hi)
	k:cue(b + 0.26, "thud", 0.8)
	return home(k, b + 1.5)
end
-- Солнечный лев: туда медленно, лапа над голым снегом, подумал, разворот, обратно ещё важнее.
local function lion(k: any, o: any, l: Lane): number
	local d = k.dir
	k:look(0, "thing", 0.6)
	k:pose(0.1, 0.45, 0.85, 1.05, { chest = 0.16, neck = 0.32, spread = 1, flash = 0.8, tail = 0.7, jaw = -0.2 })
	k:cue(0.4, "gust", 0.4)
	local a = Lanes.back(k, 0.75, l) + 0.1
	k:wait(a)
	local x, z = l.at(l.hi)
	local p = Lanes.body(k, x, z, l.yaw)
	local n, beat = 6, 0.4
	local b = a + n * beat
	table.insert(k.stops, { b, p.X, p.Z, y = 0, yaw = l.yaw, how = "fly" })
	local function spark(at: number, i: number, leg: any, from: number, to: number)
		if leg.front then
			o.pop(at, l, from + (to - from) * i / n, leg.side, 0.8)
			k:cue(at, "thud", 0.3)
		end
	end
	Lanes.march(k, a, b, n, 0.42, -0.5, function(at: number, i: number, leg: any)
		spark(at, i, leg, l.lo, l.hi)
	end)
	k:look(a, "", 0)
	k:pose(a - 0.1, a + 0.3, b - 0.1, b + 0.2, { neck = 0.22, chest = 0.08, tail = 0.7, spread = 0.7 })
	Lanes.bob(k, a, b, n, "roll", 0.05)
	Lanes.bob(k, a, b, n, "neck", 0.05, 0, true)
	-- Конец ковра: лапа над снегом, понюхал, задумался, отдёрнул.
	local leg = k:front(d)
	local function over(now: number): Vector3
		return k:home(leg, now) + k.path(now).at.Rotation * V3(0, 0.34 * k.len + 0.03 * sin(9 * now), -0.45 * k.len)
	end
	k:paw(leg, b + 0.3, b + 1.05, { { b + 0.52, over, -0.4 }, { b + 0.88, over, 0.3 } })
	k:pose(b + 0.3, b + 0.55, b + 0.75, b + 0.95, { neck = -0.26, tilt = 0.32 * d, ears = 0.6, slide = 0.02 })
	k:pose(b + 0.82, b + 0.98, b + 1.05, b + 1.25, { neck = 0.3, ears = -0.6, shut = 0.6, chest = 0.08 })
	-- Разворот и обратно.
	local w = l.yaw + pi * (if l.yaw > 0 then -1 else 1)
	local back = k:spin(b + 1.1, p.X, p.Z, w)
	local n2 = 4
	local e = back + 0.05 + n2 * 0.42
	k:wait(back + 0.05)
	local q = Lanes.body(k, 0, 0, w)
	table.insert(k.stops, { e, q.X, q.Z, y = 0, yaw = w, how = "fly" })
	Lanes.march(k, back + 0.05, e, n2, 0.6, -0.7, function(at: number, i: number, one: any)
		if one.front then
			for _, side in { 1, -1 } do
				o.pop(at, l, l.hi * (1 - i / n2), side, 1.1)
			end
			k:cue(at, "thud", 0.4)
		end
	end)
	k:pose(back - 0.1, back + 0.2, e, e + 0.3, { neck = 0.36, chest = 0.14, tail = 1, spread = 1, flash = 0.6 })
	k:cue(e, "roar", 0.6)
	o.salute(e, l, 0)
	return e + 0.1
end

return {
	carpet = Bow.hurry(function(k: any): any
		k.straight = true
		local l = Lanes.find(k, LONG, true)
		local o = rug(k)
		local fan = k.fan and l ~= nil and k.s == "sun_lion"
		local t = if fan then 0 else k:notice(true) * 0.7
		local stop
		if k.air then
			if not l then
				return nil
			end
			stop = float(k, o, l, t)
		elseif fan and l then
			stop = lion(k, o, l)
		elseif not l or k.big and (k.kind == "hand" or k.kind == "heavy" or k.kind == "paw") then
			stop = wipe(k, o, t)
		elseif k.joke and k.kind ~= "hop" and k.kind ~= "low" then
			stop = trip(k, o, l, t)
		else
			stop = (WALK[k.kind] or WALK.paw)(k, o, l, t)
		end
		Touch.guard(k)
		k:finish(stop + 0.05)
		return Bow.done(k)
	end),
}
