--!nonstrict
-- Куча листьев, а в ней енот. Видно один хвост, и он дразнится: ткнул здесь, вылез там. Хищник прыгает на хвост, рогатый и рукастый подкидывают листья на себя, птица сдувает, парящий закручивает вихрь, панголин катится кувырком, великану хвост щекочет нос.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local Touch = require(script.Parent.Touch)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, sin, cos, abs, clamp, exp = math.pi, math.min, math.max, math.sin, math.cos, math.abs, math.clamp, math.exp
local ease, hill = Kit.ease, Kit.hill
local TAIL = V3(-1.6, 1.6, 3.2)

local function heap(k: any): any
	local o: any = { c = k:at(0, 0, 0), body = Acts.thing(k, "Body") }
	local home = k:at(TAIL.X, TAIL.Y, TAIL.Z)
	local spots, wags = { { at = -99, to = home } }, {}
	-- Хвост нырнул в секунду at и вылез в месте to (оси сцены, nil домой) к at + 0.3 + rest.
	function o.pop(at: number, to: Vector3?, rest: number?)
		table.insert(spots, { at = at, to = to or home, rest = rest or 0 })
		k:cue(at, "leaves", 0.25)
		Touch.burst(k, at + 0.2 + (rest or 0), (to or home) + V3(0, 0.3, 0), "leaf", 5, 0.8)
	end
	-- Машет с a до b. w: частота.
	function o.wag(a: number, b: number, amp: number, w: number)
		table.insert(wags, { a, b, amp, w })
	end
	o.pull = nil -- функция(t) -> (наклон, растяжка)
	k:toy("Tail", function(t: number): (CFrame, Vector3?)
		local now, was = spots[1], spots[1]
		for i, q in spots do
			if t >= q.at then
				now, was = q, spots[max(1, i - 1)]
			end
		end
		local u = t - now.at
		local up = now.at + 0.14 + (now.rest or 0)
		local at = if t < up then was.to else now.to
		local s = if now.at < -9 then 1 elseif t < up then 1 - ease(u / 0.12) else ease((t - up) / 0.14) + 0.35 * sin(17 * max(0, t - up)) * exp(-7 * max(0, t - up))
		local a = 0
		for _, q in wags do
			a += q[3] * sin(q[4] * (t - q[1])) * hill(t, q[1], q[1] + 0.12, q[2] - 0.12, q[2])
		end
		local turn, long = CFrame.identity, 1
		if o.pull then
			turn, long = o.pull(t)
		end
		local place = k.thing:PointToObjectSpace(at) -- тело кучи несёт хвост само
		local tilt = A(0, 0, a) * A(0.3 * a * cos(5 * t), 0, 0) * turn
		s = max(0.02, s)
		return CF(place - TAIL) * tilt, V3(0.6 + 0.4 * s, s * long, 0.6 + 0.4 * s)
	end)
	k.floor = k.flat
	-- Листья фонтаном: r разброс, power сила.
	function o.poof(at: number, where: Vector3, r: number, power: number)
		k:cue(at, "leaves", 0.4 + 0.5 * power)
		for i, q in { { 0, 0, 1.4, 12 }, { 0.03, 0.8, 1.1, 8 }, { 0.05, -0.8, 1.1, 8 }, { 0.12, 0.3, 1.5, 6 } } do
			Touch.burst(k, at + q[1], where + V3(q[2] * r, 0.3 * i, 0), "leaf", math.floor(q[4] * (0.4 + 0.6 * power)), q[3])
		end
	end
	-- Кружатся и падают сверху на того, кто накидал.
	function o.rain(a: number, b: number, high: number, r: number)
		local n = math.floor((b - a) / 0.16)
		for i = 1, n do
			Touch.burst(k, a + (b - a) * i / n, function(t: number): Vector3
				local p = k.path(t).at.Position
				return V3(p.X + r * sin(2.4 * i), p.Y + high, p.Z + r * cos(2.4 * i) - 0.2 * k.h)
			end, "leaf", 4, 1)
		end
	end
	return o
end
-- Стряхнул листья. Возвращает конец.
local function shake(k: any, at: number): number
	k:move("shake", at, 0.8, 1)
	Touch.burst(k, at + 0.25, Acts.on(k, "back"), "leaf", 7, 0.8)
	return at + 0.75
end

-- Охота на хвост. Ткнул кучу: хвост вылез сбоку и машет. Присел, повилял, прыгнул: пусто. А хвост стучит ему по спине.
local function hunt(k: any): any?
	local o = heap(k)
	local c, h, d = o.c, k.h, k.dir
	local t = k:notice(true)
	local nose = k:tip("nose")
	local poke = c + V3(0, max(1.2, min(2, nose.Y)), 3.7)
	local x, z = Acts.stand(k, "nose", poke, 0, 0.8, 0.9)
	local ready = Acts.walk(k, t, x, z, 1, 0.8, 0)
	local hit = ready + 0.3
	k:touch("nose", ready, hit, hit + 0.06, hit + 0.3, poke, 0.85)
	k:pose(ready - 0.05, ready + 0.12, hit - 0.08, hit, { slide = 0.04, neck = 0.1, ears = 0.5 })
	o.body.press(hit, hit + 0.05, 0.08, 0.05)
	o.poof(hit, poke, 1, 0.3)
	-- Хвост вылез сбоку и дразнится.
	local lure = c + V3(2.3 * d, 2.3, 0.6)
	o.pop(hit + 0.04, lure)
	k:pose(hit + 0.12, hit + 0.22, hit + 0.32, hit + 0.5, { neck = 0.22, ears = 1, slide = 0.05, flash = 0.4 })
	local yaw = -math.atan2(lure.X - x, z - lure.Z) * 0.9
	k:look(hit + 0.2, "", 0)
	k:pose(hit + 0.2, hit + 0.34, hit + 0.8, hit + 1, { look = clamp(yaw, -0.7, 0.7) })
	-- Присел и виляет задом, хвост в ответ машет в тот же ритм.
	local go = hit + 0.95
	o.wag(hit + 0.35, go + 0.3, 0.5, 14)
	k:pose(hit + 0.4, hit + 0.62, go - 0.05, go + 0.08, { lift = -0.085, neck = -0.16, pitch = -0.05, ears = 0.5, tail = 0.3 })
	k:curve(hit + 0.5, go, "shift", function(now: number): number
		return 0.05 * sin(20 * (now - hit)) * hill(now, hit + 0.5, hit + 0.6, go - 0.1, go)
	end)
	local look = A(0, yaw, 0)
	local p = lure + look * V3(0, 0, -nose.Z * 0.9)
	local bold = k.temper == "brave" or k.temper == "naughty"
	local up = (if bold then 3 else 2) + 0.1 * h
	local land = k:leap(go, p.X, p.Z, 0, up, yaw)
	local air = Acts.time(up)
	k:pose(land - air, land - air * 0.75, land - air * 0.55, land - air * 0.2, { pitch = 0.25, neck = 0.1, F = { 0.3, -0.4, 0 }, B = { 0, 0.3, 0 }, ears = -0.5 })
	k:pose(land - air * 0.5, land - 0.03, land + 0.06, land + 0.2, { pitch = -0.32, neck = -0.3, ears = -1, jaw = -0.4 })
	o.pop(land - 0.06, c + V3(-1.7 * d, 2.3, 2.3), 0.75)
	o.poof(land, V3(lure.X, 1.6, lure.Z), 2.4, if k.big then 1.6 else 1.2)
	o.body.press(land, land + 0.06, 0.24, 0.06)
	k:cue(land, "thud", 0.6)
	-- Роет: где он?
	local out = land + 1
	k:pose(land - 0.02, land + 0.14, out - 0.2, out, { pitch = -0.2, lift = -0.07, neck = -0.45, head = -0.2, tail = 0.8, shut = 0.4 })
	for i = 1, 3 do
		local a, s = land + 0.12 + 0.24 * i, if i % 2 == 0 then 1 else -1
		k:pose(a - 0.12, a, a + 0.04, a + 0.16, { shift = 0.03 * s, look = 0.35 * s, roll = 0.05 * s })
		Touch.burst(k, a, V3(lure.X + s, 1.8, lure.Z + 1), "leaf", 5, 0.8)
		o.body.lean(a, V3(s, 0, 0), 0.05, 14, 5)
		k:cue(a, "leaves", 0.4)
	end
	-- Хвост вылез за спиной и машет. Замер, оглянулся.
	o.wag(land + 1, out + 1.2, 0.55, 17)
	k:pose(out - 0.02, out + 0.1, out + 0.26, out + 0.4, { neck = 0.32, ears = 1, flash = 0.7, jaw = -0.2 })
	k:pose(out + 0.2, out + 0.36, out + 0.62, out + 0.8, { look = 0.85 * d, neck = 0.14, tilt = 0.2 * d, ears = -0.4 })
	-- Соскочил назад, морда в листьях, хвост нырнул и вылез дома.
	local b = Acts.room(k, x, z, 0, 0.4 + 0.05 * h)
	local down = k:leap(out + 0.72, x, z + b, 0, 1 + 0.05 * h, 0)
	o.pop(down - 0.1, nil)
	o.poof(down - Acts.time(1 + 0.05 * h), V3(lure.X, 1.4, lure.Z), 1.6, 0.6)
	local e = shake(k, down + 0.05)
	o.wag(down + 0.3, e + 0.4, 0.4, 13)
	k:look(e, "thing", 0.95)
	k:finish(e)
	return Bow.done(k)
end

-- Подкидывает листья всё выше, они кружатся и садятся на него же. Щупальце напоследок тянет хвост, и тот шлёпает обратно.
local function toss(k: any): any?
	local o = heap(k)
	local c, h, d = o.c, k.h, k.dir
	local t = k:notice(true)
	local pull = k.kind == "tent"
	local n = if pull or (k.hurry or 0) > 0.5 then 2 else 3
	local top = h * 1.05
	local last = Acts.scoop(k, t, c, n, 1.6, function(p: number, i: number, goal: Vector3)
		o.poof(p, goal + V3(0, 0.6, 0), 1.6, 0.4 + 0.4 * i)
		o.body.lean(p, V3(0, 0, -1), 0.05 + 0.03 * i, 13, 4)
		o.body.press(p, p + 0.05, 0.05 * i, 0.05)
		Touch.burst(k, p + 0.1, goal + V3(0, 0.45 * h, 1), "leaf", 4 + 4 * i, 1)
		if i < n then
			local side = if i % 2 == 0 then d else -d
			o.pop(p, c + V3(2 * side, 2.2, 1.4), 0.1) -- потревожил: хвост переехал
			o.wag(p + 0.4, p + 1.4, 0.4, 15)
		else
			o.pop(p, if pull then c + V3(1.2 * d, 2.2, 2.2) else nil, 0.15)
		end
	end)
	-- Смотрит вверх, листья садятся на морду.
	k:pose(last + 0.24, last + 0.4, last + 0.75, last + 0.95, { neck = 0.3, head = 0.12, ears = 0.6, jaw = -0.2, tilt = 0.14 * d })
	o.rain(last + 0.35, last + 1.25, top, 0.18 * h + 0.8)
	if pull then
		local a = last + 1.05
		local arm = if k:tip("tentAL").X * d > 0 then "tentAL" else "tentAR"
		local base = c + V3(1.2 * d, 2.2, 2.2)
		local grab, let = a + 0.35, a + 1.15
		local function far(now: number): number
			return ease((now - grab - 0.1) / 0.5) * (if now < let then 1 else 0)
		end
		local function tip(now: number): Vector3
			return base + V3(0, 1.9 + 1.7 * far(now), 1.5 * far(now))
		end
		k:touch(arm, a, grab, let, let + 0.35, tip, 0.95)
		local lean = k.thing:VectorToObjectSpace(V3(0, 0, 1))
		o.pull = function(now: number): (CFrame, number)
			local f = far(now)
			if now > let then
				f = -0.9 * cos(26 * (now - let)) * exp(-5 * (now - let)) * -1
			end
			local axis = V3(lean.Z, 0, -lean.X)
			return CFrame.fromAxisAngle(axis, 0.42 * f), 1 + 0.85 * abs(f) * (if now > let then 0.4 else 1)
		end
		k:pose(grab, grab + 0.4, let, let + 0.15, { pitch = 0.1, slide = 0.05, shut = 0.3 })
		k:pose(let - 0.02, let + 0.08, let + 0.14, let + 0.5, { pitch = 0.12, slide = 0.06, flash = 0.6, jaw = -0.4, neck = 0.1 })
		k:cue(let, "toss", 0.8)
		o.poof(let, base, 1.4, 0.8)
		o.body.lean(let, V3(0, 0, -1), 0.12, 13, 4)
		o.pop(let + 0.75, nil)
		k:finish(let + 0.8)
		return Bow.done(k)
	end
	local e = shake(k, last + 1.25)
	o.wag(e - 0.4, e + 0.5, 0.4, 13)
	k:look(e - 0.2, "thing", 0.95)
	k:finish(e)
	return Bow.done(k)
end

-- Птица разгоняет листья крыльями: взмах, взмах, шквал. Хвост вытянуло ветром, а один лист сел на клюв.
local function gust(k: any): any?
	local o = heap(k)
	local c, h, d = o.c, k.h, k.dir
	local t = k:notice(true)
	local z = c.Z + 4.6 - Touch.front(k, 2, 2)
	local ready = Acts.walk(k, t, c.X, z, 1, 0.8, 0)
	k:look(ready, "", 0)
	k:pose(ready - 0.1, ready + 0.1, ready + 0.35, ready + 0.5, { tilt = 0.35 * d, neck = -0.1, ears = 0.5 })
	local at = ready + 0.45
	local wind = {}
	for i = 1, 3 do
		local s = 0.5 + 0.25 * i
		local up, hit = at + 0.28, at + 0.5
		k:pose(at, up, up + 0.05, hit, { spread = 1, beat = 1.1 * s, pitch = 0.12 * s, neck = 0.14, lift = 0.01, slide = 0.03 })
		k:pose(up + 0.05, hit, hit + 0.06, hit + 0.28, { spread = 1, beat = -0.9 * s, pitch = -0.1 * s, neck = 0.12, slide = -0.04, lift = -0.05, tail = -0.5 * s, jaw = -0.2 })
		k:cue(hit - 0.05, "gust", 0.5 * s)
		o.poof(hit, c + V3(0, 1.2, 2.4), 2, 0.5 + 0.4 * i)
		Touch.burst(k, hit + 0.12, c + V3(1.6 * d, 1.8, -0.5), "leaf", 4 + 3 * i, 1)
		o.body.lean(hit, V3(0, 0, -1), 0.05 + 0.04 * i, 11, 3.5)
		o.body.press(hit, hit + 0.12, 0.05 + 0.04 * i, 0.06)
		table.insert(wind, { hit, s })
		at = hit + 0.12
	end
	local axis = (k.thing:VectorToObjectSpace(V3(-1, 0, 0)) :: Vector3)
	o.pull = function(now: number): (CFrame, number) -- хвост полощет по ветру
		local a = 0
		for _, q in wind do
			local u = now - q[1]
			if u > 0 then
				a += q[2] * (0.7 * ease(u / 0.08) * exp(-3 * u) + 0.12 * sin(30 * u) * exp(-4 * u))
			end
		end
		return CFrame.fromAxisAngle(axis, min(1.1, a)), 1
	end
	-- Листья оседают на него. Один щекочет клюв: скосил глаза, сдул.
	local e = at + 0.1
	o.rain(e, e + 0.9, h * 1.05, 0.2 * h + 0.8)
	k:pose(e, e + 0.2, e + 0.45, e + 0.6, { neck = 0.26, tilt = -0.25 * d, ears = 0.8, spread = 0.3 })
	k:pose(e + 0.5, e + 0.7, e + 1, e + 1.12, { neck = -0.12, head = -0.2, tilt = 0.3 * d, shut = 0.5, ears = -0.3 })
	k:pose(e + 1.02, e + 1.14, e + 1.2, e + 1.45, { neck = 0.2, head = 0.2, jaw = -0.5, slide = -0.02 })
	Touch.burst(k, e + 1.12, Acts.on(k, "nose"), "leaf", 2, 1)
	k:cue(e + 1.12, "gust", 0.3)
	local f = shake(k, e + 1.3)
	o.wag(e + 0.8, f + 0.4, 0.4, 13)
	k:look(f - 0.2, "thing", 0.95)
	k:finish(f)
	return Bow.done(k)
end

-- Парящий облетает кучу кругом, листья встают вихрем за ним, хвост крутится следом. Завис над кучей, листья сыплются.
local function whirl(k: any): any?
	local o = heap(k)
	local c, h, d = o.c, k.h, k.dir
	local t = k:notice(true)
	local s = k:last()
	local r = min(max(2.2, s[3] - c.Z), 5.5 + 0.1 * h)
	local rise = 1 + 0.06 * h
	k:wait(t)
	local n, loop = 10, 2.1 + 0.012 * h
	local spin = t + max(0.3, V3(c.X - s[2], 0, c.Z + r - s[3]).Magnitude / 32) -- издалека подплывает дольше, а не выстреливает
	k:glide(spin, c.X, 0.6 * rise, c.Z + r, 0)
	k:look(t + 0.1, "", 0)
	k:pose(t, t + 0.2, spin - 0.05, spin + 0.15, { pitch = 0.1, beat = 0.6, tail = 0.4 })
	-- Сошёл с круга на середину: круг сужается, чтобы не задеть соседей по двору.
	for i = 1, n do
		local u = i / n
		local w = 2 * pi * u * d
		local rr = r * (1 - 0.55 * sin(pi * u))
		local x, z = c.X + rr * sin(w), c.Z + rr * cos(w)
		table.insert(k.stops, { spin + loop * u, x, z, y = rise * (0.6 + 0.8 * sin(pi * u)), yaw = w + 0.9 * d * sin(pi * min(1, 2 * u, 2 - 2 * u) / 2), how = "fly" })
		local g = 0.35 + 0.65 * u
		Touch.burst(k, spin + loop * (u - 0.05), c + V3(2.4 * sin(w - 0.6 * d), 1 + 4 * u, 2.4 * cos(w - 0.6 * d)), "leaf", math.floor(9 * g), 1)
		Touch.burst(k, spin + loop * u, c + V3(-1.6 * sin(w), 1 + 2.6 * u, -1.6 * cos(w)), "leaf", math.floor(6 * g), 0.8)
		if i % 2 == 1 then
			k:cue(spin + loop * u, "leaves", 0.3 + 0.5 * u)
		end
	end
	k:pose(spin, spin + 0.3, spin + loop - 0.3, spin + loop, { roll = 0.3 * d, curl = 0.35 * d, spread = 0.6, tail = 0.3, look = 0.25 * d, ears = -0.5 })
	k:cue(spin + 0.2, "gust", 0.4)
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3) -- кучу раскручивает вслед
		local u = clamp((now - spin) / loop, 0, 1)
		local a = hill(now, spin + 0.1, spin + 0.7, spin + loop, spin + loop + 0.9)
		return A(0.07 * a * sin(2 * pi * u * 3), 0, 0.07 * a * cos(2 * pi * u * 3)), V3(1 - 0.06 * a, 1 + 0.16 * a, 1 - 0.06 * a)
	end)
	o.wag(spin + 0.2, spin + loop + 0.4, 0.6, 15)
	local e = spin + loop
	k:glide(e + 0.35, c.X, rise, c.Z + r, 0)
	k:pose(e - 0.1, e + 0.12, e + 0.3, e + 0.5, { pitch = 0.18, neck = 0.24, spread = 1, beat = 0.6, jaw = -0.3, ears = 0.7 })
	o.poof(e - 0.1, c + V3(0, 3.5, 0), 2, 1)
	-- Вихрь осыпался, один лист лёг на рог. Скосил глаза, боднул воздух: не слезает. Так и уплыл с листом.
	local on = e + 0.6
	Touch.leaf(k, e + 0.05, on, k.long + 0.2, if k.s == "frost_narwhal" then 0.8 else 0.35)
	k:pose(on - 0.05, on + 0.08, on + 0.3, on + 0.45, { neck = -0.14, head = -0.1, tilt = 0.4 * d, ears = 0.4 })
	k:pose(on + 0.4, on + 0.55, on + 0.6, on + 0.8, { neck = 0.26, tilt = -0.3 * d, roll = -0.08 * d })
	k:glide(e + 0.95, c.X, 0, c.Z + r, 0)
	o.wag(e + 0.5, on + 1.4, 0.4, 13)
	k:look(on + 0.7, "thing", 0.95)
	k:finish(on + 0.75)
	return Bow.done(k)
end

-- Великану хвост щекочет нос: принюхался, зажмурился, апчхи, и вся куча в воздухе. Хвост переждал и погрозил.
local function tickle(k: any): any?
	local o = heap(k)
	local c, h, d = o.c, k.h, k.dir
	local t = k:notice(true)
	local goal = c + V3(0, Acts.clear(k, "nose", 4), 1.9)
	local x, z = Acts.stand(k, "nose", goal, 0, 2.4, 0.9)
	local ready = Acts.walk(k, t, x, z, 1, 1, 0)
	local hit = ready + 0.35
	local tail = V3(goal.X, 2.2, goal.Z - 0.5)
	o.pop(hit, tail)
	local boom = hit + 1.55
	k:touch("nose", ready - 0.05, hit, boom - 0.75, boom - 0.45, function(now: number): Vector3
		return goal + V3(0.35 * d * sin(9 * (now - hit)) * ease((now - hit) / 0.3), 0.2 * sin(7 * (now - hit)), 0)
	end, 0.9)
	o.poof(hit, goal * V3(1, 0, 1) + V3(0, 1.6, 0), 1, 0.4)
	if k.air then
		k:glide(hit, x, clamp(goal.Y - k:now("nose").Y, -k:room(), 6), z, 0)
	end
	o.wag(hit + 0.2, boom + 0.05, 0.42, 21) -- щекочет
	k:pose(hit + 0.1, hit + 0.3, boom - 0.9, boom - 0.7, { shut = 0.5, ears = 0.4, tilt = 0.12 * d })
	k:look(hit, "", 0)
	if k.air then -- на вдохе всплыл: разинутой пасти нужно место
		k:wait(boom - 0.6)
		k:glide(boom - 0.05, x, k:last().y + 0.16 * h, z + 0.05 * h, 0)
	end
	Acts.sneeze(k, boom - 0.85, 1.6)
	o.pop(boom + 0.02, nil, 0.75)
	o.poof(boom + 0.02, c + V3(0, 1.6, 1.6), 3, 1.7)
	Touch.burst(k, boom + 0.05, c + V3(0, 1.6, -1), "leaf", 14, 1.2)
	Touch.burst(k, boom + 0.16, c + V3(0, 4, 0), "leaf", 12, 1.2)
	o.body.press(boom + 0.02, boom + 0.25, 0.42, 0.07)
	o.body.lean(boom + 0.02, V3(0, 0, -1), 0.2, 9, 3)
	-- Листья сыплются на него, хвост вылез и машет.
	o.rain(boom + 0.35, boom + 1.3, h * 1.02, 0.18 * h)
	k:pose(boom + 0.35, boom + 0.55, boom + 0.85, boom + 1.05, { neck = 0.24, ears = 0.6, tilt = -0.15 * d })
	o.wag(boom + 1, boom + 2.2, 0.5, 14)
	k:look(boom + 1, "thing", 1)
	k:finish(boom + 1.2)
	return Bow.done(k)
end

-- Панголин сам как лист. Свернулся и катится кувырком через кучу, туда и обратно, с каждым разом листьев больше. Развернулся и раскланялся.
local function wheel(k: any): any?
	local o = heap(k)
	k.again = true
	local tight = k.tight == true -- времени мало: туда два кувырка, обратно один, без поклона
	local c, h, d = o.c, k.h, k.dir
	local t = k:notice(true)
	local s = k:last()
	local far = max(s[3], c.Z + 6)
	local span = far - c.Z
	local ready = Acts.walk(k, t, c.X, far, 1, 0.8, 0)
	k:look(ready, "", 0)
	k:pose(ready - 0.05, ready + 0.2, ready + 0.45, ready + 0.6, { lift = -0.07, neck = -0.2, tail = 0.5, ears = 0.5, slide = 0.04 })
	local go = ready + 0.5
	local low = c.Z - span
	-- Весь путь, а не только конец: туда лицом, обратно спиной к своему месту.
	while low < c.Z - 0.5 and not (Acts.open(k, V3(c.X, 0, far), V3(c.X, 0, low), 0) and Acts.open(k, V3(c.X, 0, c.Z), V3(c.X, 0, low), pi)) do
		low += 1
	end
	low = min(low, c.Z - 0.5)
	local n = 0
	local turns: { { number } } = {}
	k:raw(function(now: number, out: { [string]: Vector3 }) -- кувырок через голову вокруг середины тела, пока в воздухе
		for _, q in turns do
			if now > q[1] and now < q[2] then
				out.Body = V3(Acts.lap(-ease((now - q[1]) / (q[2] - q[1]))), 0, 0)
			end
		end
	end)
	local function roll(from: number, a: number, b: number, yaw: number, hops: number, power: number): number
		local at = from
		for i = 1, hops do
			local z = a + (b - a) * i / hops
			local high = 1.9 + 0.1 * h
			local land = k:leap(at, c.X, z, 0, high, yaw)
			local air = Acts.time(high)
			local off = land - air
			table.insert(turns, { off, land })
			k:pose(off - 0.02, off + 0.14, land - 0.45 * air, land - 0.2 * air, { neck = -0.7, head = -0.5, chest = -0.35, tail = -0.8, F = { 0.5, -0.1, 0 }, B = { 0.5, 0.1, 0 }, shut = 0.6 })
			n += 1
			if abs(z - c.Z) < 4.6 then
				o.poof(land, V3(c.X, 1.4, z), 2, power + 0.12 * n)
				o.body.press(land, land + 0.06, 0.16, 0.06)
				o.body.lean(land, V3(0, 0, if b > a then 1 else -1), 0.1, 12, 4)
			end
			k:cue(land, "thud", 0.4)
			at = land + 0.02
		end
		return at
	end
	o.pop(go + 0.2, c + V3(2.3 * d, 2.2, 0.4))
	o.wag(go + 0.5, go + 2.6, 0.5, 15)
	local one = roll(go, far, low, 0, if tight then 2 else 3, 0.7)
	k:pose(one, one + 0.12, one + 0.3, one + 0.45, { neck = 0.25, ears = 0.8, jaw = -0.3, tail = 0.4 })
	local back = k:spin(one + 0.1, c.X, low, pi * d)
	local two = roll(back + 0.05, low, c.Z - k.foot.mid * -1, pi * d, if tight then 1 else 2, 1)
	-- Сел посреди кучи, один нос торчит; хвост енота встал рядом с его хвостом.
	local sit = if tight then clamp(k.long - 2.5 - two, 0.5, 1.6) else 1.1
	k:pose(two, two + 0.14, two + sit - 0.1, two + sit + 0.1, { lift = -0.13, neck = 0.18, shut = 0.7, tail = 0.6, tilt = 0.25 * d })
	o.pop(two, nil, 0.1)
	o.wag(two + 0.3, two + 1.7, 0.5, 13)
	k:curve(two + 0.2, two + 1.1, "whip", function(now: number): number
		return 0.7 * sin(13 * (now - two)) * hill(now, two + 0.2, two + 0.35, two + 0.95, two + 1.1)
	end)
	o.rain(two + 0.1, two + 1, h * 1.2, 1.2)
	local e = shake(k, two + sit)
	local home = k:leap(e, c.X, far, 0, 1.2, 2 * pi * d)
	o.poof(e + 0.05, V3(c.X, 1.4, c.Z), 1.6, 0.8)
	if tight then
		k:finish(home + 0.3)
		return Bow.done(k)
	end
	-- Поклон.
	k:pose(home + 0.05, home + 0.3, home + 0.55, home + 0.8, { pitch = -0.12, neck = -0.3, lift = -0.05, tail = 0.8, shut = 0.6 })
	o.wag(home + 0.1, home + 0.9, 0.4, 13)
	k:finish(home + 0.8)
	return Bow.done(k)
end

return {
	leaves = Bow.hurry(function(k: any): any
		Acts.call(k, V3(0, 4, 0), "leaf", 9, function(s: number, node: string): (CFrame?, Vector3?) -- ветер поворошил листья
			return nil, if node == "Body" then V3(1 + 0.05 * s, 1 - 0.08 * s, 1 + 0.05 * s) else nil
		end)
		local kind = k.kind
		if k.fan then
			return wheel(k)
		elseif k.big then
			return tickle(k)
		elseif kind == "hoof" or kind == "hand" or kind == "tent" or kind == "heavy" then
			return toss(k)
		elseif kind == "bird" then
			return gust(k)
		elseif k.air then
			return whirl(k)
		end
		return hunt(k)
	end),
}
