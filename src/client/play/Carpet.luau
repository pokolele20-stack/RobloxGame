--!nonstrict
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
local BOWED = 0.86 -- докуда достаёт пасть до снега, в долях вылета морды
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
-- Выросший тараск закрывает ковёр целиком: отскакивает назад, тянется мордой через весь ковёр, хватает зубами дальний край и дёргает. Край срывается с зубов, хлопает его по носу, и ковёр ложится ровно.
local function yank(k: any, o: any, t: number): number?
	local d = k.thing.LookVector
	local s = if d.Z < 0 then 1 else -1
	local e, hinge = d * LONG * s, d * -LONG * s -- край под зубами и край, на котором ковёр поворачивается
	local z = e.Z + BOWED * k.body.nose
	local x = e.X
	while abs(x) > 0.5 and not Kit.free(k.info, x, z, 0) do
		x *= 0.6
	end
	if e.Z > -0.5 * LONG or not Kit.free(k.info, x, z, 0) then
		return nil
	end
	k.body.sink *= 0.6
	local on = k:leap(t, x, z, 0, 5, 0)
	k:cue(on, "thud", 1)
	k:snow(on, V3(x, 0, z), 2.5, 1)
	local bite = on + 0.4
	local n = clamp(math.floor((k.full - Lanes.REST - bite - 2.35) / 0.42), 2, 5)
	local off = bite + 0.15 + 0.42 * n
	local slap = off + 0.16
	local function turn(now: number): number -- на сколько поднят край
		local a = 0
		for i = 0, n - 1 do
			local q = bite + 0.15 + 0.42 * i
			a += (0.2 + 0.14 * i / (n - 1)) * hill(now, q, q + 0.16, if i == n - 1 then off else q + 0.22, if i == n - 1 then off + 0.4 else q + 0.42)
		end
		a += 0.68 * hill(now, off, slap, slap + 0.02, slap + 0.34) -- сорвался
		if now > slap + 0.34 then
			a += 0.03 * exp(-7 * (now - slap - 0.34)) * abs(sin(14 * (now - slap - 0.34)))
		end
		return a
	end
	table.insert(o.body.layers, function(now: number): CFrame
		local a = turn(now)
		return if a == 0 then CFrame.identity else CF(0, 0, LONG * s) * A(s * a, 0, 0) * CF(0, 0, -LONG * s)
	end)
	local function edge(now: number): Vector3
		local a = turn(now)
		return hinge + (e - hinge) * math.cos(a) + V3(0, 0.3 + 2 * LONG * sin(a), 0)
	end
	k:touch("jaw", bite - 0.35, bite, off, off + 0.12, edge, 1.1)
	k:pose(on, bite, off, off + 0.15, { pitch = -0.12, neck = -0.45 })
	k:pose(bite - 0.35, bite - 0.12, bite - 0.05, bite, { jaw = -0.9 })
	k:cue(bite, "chomp", 0.8)
	for i = 0, n - 1 do
		local q = bite + 0.15 + 0.42 * i
		k:pose(q, q + 0.16, q + 0.22, q + 0.42, { slide = 0.05, tail = 0.8, ears = -0.5, roll = 0.04 * (if i % 2 == 0 then 1 else -1) })
		k:cue(q + 0.08, "skid", 0.6)
		Touch.burst(k, q + 0.1, edge, "crumb", 8, 1.3)
	end
	k:cue(slap, "thud", 1.2)
	k:cue(slap + 0.05, "yip", 0.8)
	Touch.burst(k, slap, edge, "snow", 24, 2.2)
	k:pose(off, slap + 0.06, slap + 0.2, slap + 0.7, { neck = 0.4, pitch = 0.1, jaw = -0.8, shut = 1, ears = -1, slide = 0.06 })
	k:curve(slap + 0.15, slap + 0.75, "tilt", function(now: number): number -- трясёт носом
		return 0.35 * sin(24 * (now - slap)) * hill(now, slap + 0.15, slap + 0.25, slap + 0.55, slap + 0.75)
	end)
	k:cue(slap + 0.36, "thud", 0.5)
	for i = -2, 2 do
		local p = V3(-d.Z, 0, d.X) * (WIDE * 0.5 * i) + e
		Touch.burst(k, slap + 0.36, p + V3(0, 0.3, 0), "snow", 5, 1.2)
	end
	local back = k:leap(slap + 0.55, 0, 0, 0, 5, 0)
	k:cue(back, "thud", 0.8)
	return back + 0.15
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
type Style = { high: number, tilt: number?, beat: number, after: number, over: { [string]: number }?, on: ((number, number, any) -> ())? }
-- Прошёл до конца ковра. after: сколько секунд нужно после этого, всё прочее время он идёт. Возвращает, когда пошёл и когда встал.
local function parade(k: any, o: any, l: Lane, t: number, q: Style): (number, number)
	local a = Lanes.back(k, t, l, 0.9) + 0.04
	k:wait(a)
	local long = l.hi - l.lo
	local time = clamp(k.full - Lanes.REST - q.after - a, 3 * q.beat * 0.8, max(long / (0.35 * k.len) * q.beat, 3 * q.beat))
	local n = max(3, math.round(time / q.beat))
	local b = a + time
	local x, z = l.at(l.hi)
	local p = Lanes.body(k, x, z, l.yaw)
	table.insert(k.stops, { b, p.X, p.Z, y = 0, yaw = l.yaw, how = "fly" })
	Lanes.march(k, a, b, n, q.high, q.tilt, function(at: number, i: number, leg: any)
		if leg.front or #k.legs == 2 then
			o.pop(at, l, l.lo + long * i / n + (if #k.legs == 2 then 0 else k.foot.half), leg.side, 0.55 + 0.04 * k.h)
			k:cue(at, "thud", if k.kind == "heavy" then 0.7 else 0.25)
		end
		if q.on then
			q.on(at, i, leg)
		end
	end)
	Lanes.bob(k, a, b, n, "lift", 0.016, pi / 2, true)
	k:pose(a - 0.1, a + 0.2, b - 0.1, b + 0.2, q.over or {})
	return a, b
end
-- Прыжком на месте мордой назад.
local function about(k: any, t: number, yaw: number): number
	local s = k:last()
	return k:leap(t, s[2], s[3], 0, 1.7 + 0.05 * k.h, yaw)
end
local function fly(k: any, up: number): number -- сколько займёт прыжок
	return math.sqrt(8 * up / Kit.G) + k.body.sink
end

---------------------------------------------------------------------------
local WALK: { [string]: (k: any, o: any, l: Lane, t: number) -> number } = {}
-- Кошки и волк: рысью с задранным хвостом до края, сел, выпятил грудь, развернулся прыжком и рысью обратно.
function WALK.paw(k, o, l, t)
	local up = 1.7 + 0.05 * k.h
	local yaw = l.yaw
	local x0, z0 = l.at(0)
	local p0 = Lanes.body(k, x0, z0, yaw)
	if abs(yaw) > 0.1 or p0.Magnitude > 0.3 then -- сперва повернулся вдоль ковра
		t = k:leap(t, p0.X, p0.Z, 0, 0.7 + 0.04 * k.h, yaw)
	end
	local total = k.full - Lanes.REST - t - 2 * fly(k, up) - 0.1
	local sat = clamp(0.32 * total, 0.95, 1.5)
	local run = clamp((total - sat) / 2, 0.7, 1.8) -- столько рысью в одну сторону
	local function trot(a: number, b: number, from: number, to: number, w: number)
		local n = max(3, math.round((b - a) / 0.23))
		local x, z = l.at(to)
		local p = Lanes.body(k, x, z, w)
		k:wait(a)
		table.insert(k.stops, { b, p.X, p.Z, y = 0, yaw = w, how = "fly" })
		Lanes.march(k, a, b, n, 0.42, -0.5, function(at: number, i: number, leg: any)
			if leg.front then
				o.pop(at, l, from + (to - from) * i / n, leg.side, 0.8)
				k:cue(at, "thud", 0.25)
			end
		end)
		Lanes.bob(k, a, b, n, "lift", 0.03, pi / 2, true)
		Lanes.bob(k, a, b, n, "roll", 0.07)
		Lanes.bob(k, a, b, n, "whip", 0.8, 0.8)
		Lanes.bob(k, a, b, n, "neck", 0.06, 0, true)
		k:pose(a - 0.05, a + 0.15, b - 0.05, b + 0.15, { neck = 0.24, tail = 1.2, ears = 0.4, chest = 0.08, pitch = 0.03 })
	end
	local b = t + run
	trot(t, b, 0, l.hi, yaw)
	local c = b + sat - 0.28
	Lie.perch(k, b + 0.02, b + 0.3, c, c + 0.26, 0.25, 1.6)
	k:pose(b + 0.1, b + 0.34, c - 0.05, c + 0.2, { chest = 0.18, neck = 0.34, tail = -0.5, ears = 0.6, shut = 0.7 })
	k:pose(b + 0.3, b + 0.45, c - 0.25, c, { look = 0.7 * k.dir, tilt = 0.15 * k.dir })
	k:curve(b + 0.3, c, "whip", function(now: number): number
		return 0.9 * sin(11 * (now - b)) * hill(now, b + 0.3, b + 0.45, c - 0.15, c)
	end)
	o.salute(b + 0.32, l, l.hi)
	local back = yaw + pi * k.dir
	local e = about(k, c + 0.26, back) + 0.04
	trot(e, e + run, l.hi, 0, back)
	return k:leap(e + run + 0.02, 0, 0, 0, up, 2 * pi * k.dir)
end
-- Копыта: испанский шаг, в конце на дыбы.
function WALK.hoof(k, o, l, t)
	local a, b = parade(k, o, l, t, { high = 0.62, beat = 0.34, tilt = -0.7, after = 1.95, over = { neck = 0.26, head = -0.16, tail = 0.7, chest = 0.05 } })
	Lanes.bob(k, a, b, max(3, math.round((b - a) / 0.34)), "neck", 0.07, 0, true)
	k:rear(b + 0.05, b + 0.42, b + 0.95, 0.62)
	o.salute(b + 0.95, l, l.hi)
	o.body.press(b + 0.95, b + 1, 0.3, 0.05)
	k:cue(b + 0.95, "thud", 0.7)
	return home(k, b + 1.25)
end
-- Тяжёлые: торжественный марш, ковёр подпрыгивает под каждой ногой, в конце трубит.
function WALK.heavy(k, o, l, t)
	local a, b = parade(k, o, l, t, { high = 0.4, beat = 0.44, tilt = -0.4, after = 2, over = { neck = 0.16, tail = 0.5, chest = 0.04 }, on = function(at: number)
		o.body.press(at, at + 0.04, 0.2, 0.04)
	end })
	Lanes.bob(k, a, b, max(3, math.round((b - a) / 0.44)), "roll", 0.07)
	k:pose(b, b + 0.22, b + 0.3, b + 0.42, { neck = -0.24, lift = -0.05 })
	k:pose(b + 0.26, b + 0.5, b + 0.95, b + 1.2, { neck = 0.42, chest = 0.12, jaw = -0.7, ears = 0.9, tail = 0.8 })
	Lanes.live(k, b + 0.3, b + 1.1, 15, { neck = 0.09, chest = 0.05, roll = 0.07, look = 0.2, slide = 0.02 }) -- трубит, весь ходуном
	k:cue(b + 0.48, if k.s == "frost_mammoth" then "trumpet" else "roar", 0.7)
	o.salute(b + 0.5, l, l.hi)
	return home(k, b + 1.15)
end
-- Рукастые: идёт прямо, помахивает рукой направо и налево, в конце глубокий поклон.
function WALK.hand(k, o, l, t)
	local a, b = parade(k, o, l, t, { high = 0.4, beat = 0.36, tilt = -0.4, after = 1.7, over = { neck = 0.12, pitch = 0.08, arms = 0.9, chest = 0.06 } })
	local n = max(3, math.round((b - a) / 0.36))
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
	local a, b = parade(k, o, l, t, { high = 0.85, beat = 0.32, tilt = -1.2, after = 1.45, over = { neck = 0.22, head = -0.1, chest = 0.1, pitch = 0.08, tail = 0.5, fold = 0.5 } })
	Lanes.bob(k, a, b, max(3, math.round((b - a) / 0.32)), "roll", 0.08)
	Lanes.bob(k, a, b, max(3, math.round((b - a) / 0.32)), "neck", 0.08, 0, true)
	k:pose(b - 0.02, b + 0.16, b + 0.6, b + 0.85, { spread = 1.4, beat = 1, chest = 0.12, neck = 0.32, jaw = -0.4, tail = 0.9 })
	k:cue(b + 0.14, "gust", 0.5)
	o.salute(b + 0.16, l, l.hi)
	return home(k, b + 0.6)
end
-- Прыгуны: по ковру вприпрыжку, выше и выше, в конце пируэт.
function WALK.hop(k, o, l, t)
	local at = Lanes.back(k, t, l) + 0.05
	local n = clamp(math.floor((k.full - Lanes.REST - 1.5 - at) / 0.48), 3, 6)
	local keep = k.body.sink
	for i = 1, n do
		local x, z = l.at(l.lo + (l.hi - l.lo) * i / n)
		local p = Lanes.body(k, x, z, l.yaw)
		k.body.sink = if i == 1 then keep else 0.12
		local up = (if i == n then 2.2 else 0.8 + 0.4 * min(i, 3)) + 0.05 * k.h
		local land = k:leap(at, p.X, p.Z, 0, up, l.yaw + (if i == n then 2 * pi * k.dir else 0))
		k:pose(land - 0.42, land - 0.28, land - 0.12, land + 0.1, { ears = 0.9, arms = 1, tail = 0.7, neck = 0.15, spread = 0.8 })
		for _, side in { 1, -1 } do
			o.pop(land, l, l.lo + (l.hi - l.lo) * i / n, side, 0.5 + 0.2 * min(i, 4))
		end
		o.body.press(land, land + 0.05, 0.25, 0.04)
		k:cue(land, "thud", 0.25 + 0.1 * min(i, 4))
		at = land + 0.02
	end
	k.body.sink = keep
	k:last().yaw = l.yaw + 2 * pi * k.dir
	o.salute(at, l, l.hi)
	k:pose(at + 0.05, at + 0.22, at + 0.4, at + 0.6, { pitch = -0.2, neck = -0.2, arms = 1, ears = -0.5, tail = 0.8 })
	local s = k:last()
	local e = at + 0.5
	return k:leap(e, 0, 0, 0, 1.1 + 0.05 * k.h, s.yaw - (l.yaw))
end
-- Низкие: прошёл два шага, не удержался, на спину и валяется, как собака на ковре.
function WALK.low(k, o, l, t)
	k:wait(t)
	local a = t + 0.08
	local turn = 0.5 + (if k.big then 0.032 else 0.015) * k.h
	local b = a + turn
	local c = max(b + 1, k.full - Lanes.REST - 0.78 - (if k.s == "crystal_dimetrodon" then 0.45 else turn)) -- валяется всё дело, на то, чтобы отряхнуться, 0,8 с
	local d = k.dir
	local sail = k.s == "crystal_dimetrodon" -- с парусом на спину не лечь: трётся животом
	local scaly = k.s == "leaf_pangolin" -- плечи выше крупа: на спине лежал бы на морде, поэтому запрокидывается и подбирает голову к груди
	k:pose(t - 0.1, a, a + 0.1, a + 0.3, { neck = -0.2, lift = -0.06, tail = if scaly then 0.2 else 0.4 })
	if sail then
		Lie.flop(k, a, b, c, c + 0.45)
		k:curve(b, c, "roll", function(now: number): number
			return 0.2 * sin(9 * (now - b)) * hill(now, b, b + 0.2, c - 0.2, c)
		end)
		k:curve(b, c, "slide", function(now: number): number
			return 0.05 * sin(9 * (now - b) + 1.2) * hill(now, b, b + 0.2, c - 0.2, c)
		end)
	else
		Lie.back(k, a, b, c, c + turn, d, if scaly then 0.55 else 0)
		if k.s == "sand_moloch" then -- перекатывается с шипа на шип: опору находит рывком
			Lie.smooth(k, a, c + turn, 70)
		end
		k.balled = function(now: number): boolean
			return now > a and now < c + 0.4
		end
	end
	k:pose(a + 0.1, b, c, c + 0.3, { neck = if sail then 0.15 elseif scaly then -0.9 else -0.3, head = 0, jaw = if sail then -0.5 else -0.9, ears = 0.5, tail = if sail then -0.3 elseif scaly then 2.4 else 0.3 })
	k:curve(b, c, "whip", function(now: number): number
		return (if sail then 0.8 * sin(13 * (now - a) - 0.8) else -(if scaly then 0.6 else 0.8) * d * sin(Lie.SWAY * (now - b) - 0.5)) * hill(now, b, b + 0.15, c - 0.15, c)
	end)
	if scaly then -- на боку длинный хвост ушёл бы в снег: закидывает его вслед за телом
		k:curve(a, b + 0.1, "whip", function(now: number): number
			return 1.8 * d * hill(now, a + 0.1 * turn, a + 0.4 * turn, a + 0.75 * turn, b + 0.1)
		end)
	end
	if scaly then -- разбудили лежачего: встаёт с бока сам, хвост и тут закидывает вверх, а не метёт им под снегом
		local each, leave, clock = k.each, k.leave, 0
		k.each = function(now: number)
			if each then
				each(now)
			end
			clock = now
		end
		k.leave = function()
			if leave then
				leave()
			end
			local fade, anim = k.info.pet.act.fade, k.rig.anim
			if fade and clock > a and clock < c + turn then
				local r = if clock < b then (clock - a) / turn elseif clock < c then 1 else 1 - (clock - c) / turn -- насколько перевёрнут
				r = clamp((r - 0.12) / 0.88, 0, 1)
				fade.p.whip = 2 * d * min(1, 3 * r)
				fade.p.tail = 0.5 * r
				anim.fade, anim.fresh = 1, true
			end
		end
	end
	if scaly then -- и обратно так же
		k:curve(c, c + turn, "whip", function(now: number): number
			return 1.8 * d * hill(now, c, c + 0.2 * turn, c + 0.6 * turn, c + 0.95 * turn)
		end)
	end
	local r = V3(-l.d.Z, 0, l.d.X)
	for i = 0, math.floor((c - b) / 0.24) - 1 do
		local at = b + 0.24 * i
		o.tug(at, r * 0.28 * (if i % 2 == 0 then 1 else -1))
		o.pop(at, l, (if i % 2 == 0 then 1.5 else -1.5), if i % 2 == 0 then 1 else -1, 0.9)
		k:cue(at, "gust", 0.3)
	end
	k:cue(b - 0.05, "thud", 0.5)
	local up = c + (if sail then 0.45 else turn)
	k:wait(up + 0.78) -- встал и отряхнулся от носа до хвоста
	for name, q in { neck = { 0.12, -1.6 }, look = { 0.5, -1.1 }, tilt = { 0.7, -1 }, chestY = { 0.34, -0.4 }, roll = { 0.3, 0.3 }, whip = { 1.6, 1.5 } } do
		k:curve(up - 0.12, up + 0.8, name, function(now: number): number
			return q[1] * sin(17 * (now - up) - q[2]) * hill(now, up - 0.12 + 0.05 * (q[2] + 1), up + 0.1 + 0.05 * (q[2] + 1), up + 0.5, up + 0.78)
		end)
	end
	Touch.burst(k, up + 0.1, V3(0, 0.5 * k.h, 0), "snow", 12, 1.2)
	return up + 0.78
end
-- Парящие: низко и плавно, как шлейф, в конце поворот вокруг себя и поклон.
local function float(k: any, o: any, l: Lane, t: number): number
	local d = k.dir
	local x, z = l.at(l.lo)
	local a = t + max(0.6, abs(l.lo) / k.body.speed + 0.3)
	k:wait(t)
	k:glide(a, x, 0.5, z, l.yaw)
	local ex, ez = l.at(l.hi)
	local b = a + clamp(k.full - Lanes.REST - a - 1.35 - max(0.6, abs(l.yaw) * 0.35), 1.3, 2.8)
	k:glide((a + b) / 2, (x + ex) / 2, 0.15, (z + ez) / 2, l.yaw)
	k:glide(b, ex, 0.3, ez, l.yaw)
	k:pose(a - 0.1, a + 0.2, b - 0.1, b + 0.2, { neck = 0.16, tail = 0.4, spread = 1, beat = 0.4, arms = 0.7 })
	k:curve(a, b, "roll", function(now: number): number
		return 0.3 * sin(6 * (now - a)) * hill(now, a, a + 0.2, b - 0.2, b)
	end)
	k:curve(a, b, "curl", function(now: number): number
		return 0.5 * sin(7.4 * (now - a) - 0.8) * hill(now, a, a + 0.2, b - 0.2, b)
	end)
	for i = 1, 4 do
		o.pop(a + (b - a) * (i - 0.5) / 4, l, l.lo + (l.hi - l.lo) * i / 4, if i % 2 == 0 then 1 else -1, 0.8)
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
	t = if k.big then 0.12 else t
	k:wait(t)
	local at = t + 0.05
	local len = k.len
	local slow = k.kind == "heavy"
	local pace = if k:front(1) then clamp((k.full - Lanes.REST - t - (if slow then 1.9 else 2.35)) / (if slow then 2.44 else 1.84), 0.75, 1.5) else 1 -- трёт столько, сколько есть времени
	local d0 = k.thing.LookVector
	for _, leg in { k:front(k.dir), k:front(-k.dir) } do
		local a = at
		local n = if k.kind == "heavy" then 3 else 2
		local step = 0.3 * pace
		local b = a + 0.2 + n * step
		local function rub(now: number): Vector3
			local u = now - a - 0.2
			if #k.legs > 4 then -- коротколапому не вытереть: топает на месте, и ковёр подпрыгивает
				return k:home(leg, now) + V3(0, 0.22 * len * abs(sin(pi * clamp(u - 0.1 * step, 0, n * step) / step)), 0)
			end
			local p = k:home(leg, now) + k.path(now).at.Rotation * V3(0, 0, -0.34 * len * math.cos(pi * u / step * 2) * min(1, max(0, u + 0.2) * 5))
			return V3(p.X, k:top(p.X, p.Z) + 0.16 + 0.05 * len + 0.12 * len * max(0, sin(pi * u / step * 2)), p.Z)
		end
		k:paw(leg, a, b + 0.16, { { a + 0.18, rub, 0 }, { b, rub, 0 } })
		k:pose(a, a + 0.2, b - 0.05, b + 0.2, { neck = -0.12, look = 0.2 * leg.side, roll = (if #k.legs > 4 then 0 elseif k.kind == "heavy" then 0.12 else 0.2) * leg.side, shift = (if #k.legs > 4 then 0 else -0.05) * leg.side, chestY = (if #k.legs > 4 then 0 else 0.2) * leg.side, tail = 0.5, ears = 0.4 })
		if slow and #k.legs == 4 then -- трёт всем телом: налегает на лапу и отдаёт назад в такт
			local w = 2 * pi / step
			for name, amp in if k.s == "grove_tortoise" then { slide = 0.01, neck = 0.18, look = 0.15, whip = 0.6 } else { slide = 0.045, neck = 0.14, pitch = 0.025, chestY = 0.09, whip = 0.6, lift = 0.02 } do
				k:curve(a + 0.1, b + 0.15, name, function(now: number): number
					return amp * math.cos(w * (now - a - 0.2) - (if name == "neck" or name == "whip" then 0.9 else 0)) * hill(now, a + 0.1, a + 0.3, b, b + 0.15)
				end)
			end
		end
		for i = 1, n do
			local hit = a + 0.2 + step * (if #k.legs > 4 then i - 0.9 + 1 else i - 0.4)
			o.tug(hit, d0 * 0.32 * (if d0.Z > 0 then 1 else -1))
			k:cue(hit, if #k.legs > 4 then "thud" else "skid", if #k.legs > 4 then 0.8 else 0.4)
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
	local tall = if k.s == "inferno_dragon" then 0.15 elseif k.kind == "heavy" then 0.34 elseif k.kind == "hand" then 0.85 else 0.6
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
	k:wait(e + 1)
	return e + 1
end
-- Споткнулся о край: шлёп носом, поднялся, будто так и надо.
local function trip(k: any, o: any, l: Lane, t: number): number
	local a, b = parade(k, o, l, t, { high = 0.35, beat = 0.3, after = 2.1, over = { neck = 0.24, chest = 0.06, tail = 0.7, ears = 0.4 } })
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
-- Солнечный лев: выход. Встал за ковром и пошёл: лапа высоко, на середине грива раскрылась солнцем, за краем поклон до земли, разворот, грива сложилась, и одним прыжком на место.
local function lion(k: any, o: any, l: Lane): number
	local d = k.dir
	k:pose(0.05, 0.2, 0.3, 0.5, { neck = 0.2, chest = 0.08, tail = 0.6 })
	local a = Lanes.back(k, 0.25, l) + 0.15
	k:wait(a)
	local yaw = l.yaw
	local x, z = l.at(l.hi)
	local p = Lanes.body(k, x, z, yaw)
	local up = 1.6 + 0.05 * k.h
	local spin = (if k.big then 0.85 else 0.7) * (0.25 + pi * max(0.36, 0.8 / k.body.whirl))
	k.again = true -- выросшему до дома дальше: на коротком деле марш короче, сцена та же
	local time = clamp(k.full - Lanes.REST - a - 1.3 - spin - fly(k, up) - 0.1, if k.tight then 1.3 else 2.4, 4.4)
	local n = max(if k.tight then 4 else 6, 2 * math.round(time / 0.8)) -- чётное: каждая передняя поднимается поровну
	local b = a + time
	local long = l.hi - l.lo
	table.insert(k.stops, { b, p.X, p.Z, y = 0, yaw = yaw, how = "fly" })
	Lanes.march(k, a, b, n, 0.8, -0.9, function(at: number, i: number, leg: any)
		if leg.front then
			for _, side in { 1, -1 } do
				o.pop(at, l, l.lo + long * i / n + k.foot.half, side, if at > (a + b) / 2 then 1.2 else 0.7)
			end
			k:cue(at, "thud", 0.4)
		end
	end)
	k:look(a, "", 0)
	k:pose(a - 0.1, a + 0.3, b - 0.05, b + 0.15, { neck = 0.2, chest = 0.08, tail = 0.9 })
	Lanes.bob(k, a, b, n, "roll", 0.08)
	Lanes.bob(k, a, b, n, "chestY", 0.12, 0.4)
	Lanes.bob(k, a, b, n, "neck", 0.07, 0, true)
	Lanes.bob(k, a, b, n, "whip", 0.6, 0.8)
	-- Грива: прижата, на середине раскрылась разом.
	local open = (a + b) / 2
	k:pose(a - 0.2, a + 0.1, open - 0.05, open + 0.12, { spread = -0.5 })
	k:pose(open, open + 0.18, b + 1.25, b + 1.25 + 0.6 * spin, { spread = 1.6, flash = 1, chest = 0.08 })
	k:pose(open, open + 0.15, open + 0.4, open + 0.7, { neck = 0.12, jaw = -0.6 })
	k:cue(open + 0.05, "roar", 0.8)
	k:cue(open + 0.02, "gust", 0.6)
	o.salute(open + 0.08, l, 1.8)
	-- Поклон до земли: передние лапы вперёд, грудь вниз.
	local bow, low, rise, done = b + 0.05, b + 0.38, b + 0.95, b + 1.25
	k:pose(bow, low, rise, done, { pitch = -0.5, hinge = 1, neck = -0.2, chest = -0.15, tail = 1.3, lift = -0.06 })
	Lanes.live(k, low - 0.05, rise + 0.1, 11, { neck = 0.16, look = 0.3, tilt = 0.12, whip = 1.3, spread = 0.2 }) -- тянется, подметая хвостом
	for _, side in { d, -d } do
		local leg = k:front(side)
		local function out(now: number): Vector3
			local q = k:home(leg, now) + k.path(now).at.Rotation * V3(0, 0, -0.35 * k.len)
			return V3(q.X, k:top(q.X, q.Z), q.Z)
		end
		local late = if side == d then -0.05 else 0.2
		local back = if side == d then rise - 0.12 else rise + 0.2 -- подбирает по одной: на второй стоит, пока поднимается
		k:paw(leg, bow + late, back + 0.3, { { low - 0.05 + late, out, 0 }, { back, out, 0 } })
	end
	o.salute(low, l, l.hi)
	k:cue(low, "thud", 0.5)
	-- Разворот шагом, грива складывается, и прыжок домой.
	k:spin(done, p.X, p.Z, yaw + pi * d)
	local e = done + spin -- тело доворачивает раньше, чем отпускает k:spin
	k:last()[1] = e
	k:pose(done + 0.1, done + 0.4, e, e + 0.4, { neck = 0.26, chest = 0.1, tail = 1.1, shut = 0.5 })
	k.body.sink *= 0.45 -- присел в конце разворота, прыгает сразу
	return k:leap(e - 0.05, 0, 0, 0, up, 2 * pi * d)
end
return {
	carpet = Bow.hurry(function(k: any): any
		k.straight = true
		local fan = k.fan and k.s == "sun_lion"
		local l = Lanes.find(k, LONG, true, if fan then 2 * k.foot.half + 1 elseif k.kind == "paw" then 2.5 else 1.5)
		if l and (k.kind == "heavy" or k.kind == "hand") then -- пятиться долго: шаг назад, и пошёл
			l.lo = max(l.lo, -2)
		end
		local o = rug(k)
		local t = if fan then 0 else min(0.35, k:notice(true) * 0.4)
		local stop
		if k.air then
			if not l then
				return nil
			end
			stop = float(k, o, l, t)
		elseif fan and l then
			stop = lion(k, o, l)
		elseif not l or k.big and (k.kind == "hand" or k.kind == "heavy" or k.kind == "paw") then
			stop = k.big and k.s == "void_tarasque" and yank(k, o, 0.05) or wipe(k, o, t)
		elseif k.joke and k.kind ~= "hop" and k.kind ~= "low" then
			stop = trip(k, o, l, t)
		else
			stop = (WALK[k.kind] or WALK.paw)(k, o, l, t)
		end
		Touch.guard(k)
		Lanes.wings(k)
		Lanes.finish(k, stop)
		return Bow.done(k)
	end),
}
