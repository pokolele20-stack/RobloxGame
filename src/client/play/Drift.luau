--!strict
-- Сугроб-ныряльник: сидит в шапке и ждёт. Лиса ныряет в него головой, тяжёлый плюхается задом, копытный подбрасывает снег рогами, птица купается. Шапка каждый раз взлетает и находит себе голову.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local Touch = require(script.Parent.Touch)
local V3, A = Vector3.new, CFrame.Angles
local pi, min, max, sin, cos, abs, clamp, sqrt = math.pi, math.min, math.max, math.sin, math.cos, math.abs, math.clamp, math.sqrt
local ease, hill = Kit.ease, Kit.hill
local HAT = V3(-0.324, 3, 0.492)
local R = 4.6

type Heap = { c: Vector3, body: any, hat: any, poof: (number, Vector3, number, number) -> (), home: (number) -> () }

local function heap(k: any): Heap
	local o: any = { c = k:at(0, 0, 0), body = Acts.thing(k, "Body") }
	o.hat = Acts.part(k, o.body, "Hat", HAT)
	k.floor = function(): number -- снег рыхлый: сквозь него проходят до земли
		return 0
	end
	-- Пуф: снег столбом. where в осях сцены, r разброс, power сила.
	function o.poof(at: number, where: Vector3, r: number, power: number)
		k:cue(at, "dig", 0.5 + 0.5 * power)
		k:snow(at, V3(where.X, 0.3, where.Z), r, power)
		for i, q in { { 0, 0, 1.2, 7 }, { 0.02, 0.7, 0.8, 5 }, { 0.04, -0.7, 0.8, 5 } } do
			Touch.burst(k, at + q[1], where + V3(q[2] * r, 0.4 * i, 0), if i == 1 then "snow" else "crumb", math.floor(q[4] * (0.5 + 0.6 * power)), q[3] * (0.8 + 0.4 * power))
		end
	end
	-- Шапка домой: дуга, плюх, сугроб вздрогнул.
	function o.home(at: number)
		local time = Acts.time(3.2)
		o.hat.fly(at, time, nil, 1)
		k:cue(at, "toss", 0.4)
		k:cue(at + time, "peck", 0.6)
		o.body.press(at + time, at + time + 0.05, 0.08, 0.05)
	end
	return o
end
-- На какой высоте держать точку морды, чтобы челюсть, бивни и усы не ушли под землю.
local function clear(k: any, point: string, y: number): number
	local own = k:tip(point).Y
	for i = 1, 6 do
		local name = "low" .. i
		if k:has(name) and k:tip(name).Z < k.foot.mid then
			y = max(y, own - k:tip(name).Y + 0.25)
		end
	end
	return y
end
-- Поймал шапку головой: осел, повёл ушами, повернул голову, стряхнул с себя снег и вернул. Возвращает, когда шапка полетела домой.
local function wear(k: any, o: Heap, at: number, long: number): number
	k:pose(at - 0.03, at + 0.05, at + 0.1, at + 0.3, { neck = -0.16, lift = -0.05, ears = -0.7, shut = 0.8 })
	local d = k.dir
	k:pose(at + 0.28, at + 0.45, at + 0.62, at + 0.8, { tilt = 0.35 * d, neck = 0.12, look = 0.2 * d, tail = 0.4 })
	if long > 1.1 then
		k:pose(at + 0.75, at + 0.92, at + 1.05, at + 1.25, { tilt = -0.35 * d, neck = 0.12, look = -0.25 * d, ears = 0.5 })
	end
	local off = at + long
	k:move("shake", off - 0.35, 0.8, 1)
	k:pose(off - 0.2, off - 0.05, off, off + 0.25, { neck = 0.26, ears = -0.8, pitch = 0.03 })
	Touch.burst(k, off - 0.1, function(): Vector3
		return k:now("back")
	end, "crumb", 10, 1)
	o.home(off)
	k:look(off + 0.05, "thing", 0.95)
	return off
end

-- Нырок лисой: присел, повилял задом, дуга, голова и передние лапы в снегу, зад торчит и копает.
local function dive(k: any): any?
	local o = heap(k)
	local c, h = o.c, k.h
	local t = k:notice(true)
	local s = k:last()
	local into = c.Z + 1.2 - k:tip("nose").Z * 0.92 -- здесь морда в середине сугроба
	local start = max(into + 2.2 + 0.08 * h, s[3])
	local gap = start - s[3]
	if gap > 0.4 then
		start = s[3] + Acts.room(k, c.X, s[3], 0, gap)
		t = Acts.walk(k, t, c.X, start, 1, 0.8, 0)
	end
	local go = t + 0.6
	k:look(t, "thing", 1)
	k:pose(t - 0.1, t + 0.12, go - 0.05, go + 0.08, { lift = -0.085, pitch = -0.05, neck = -0.16, ears = 0.5, tail = 0.35, slide = 0.03 })
	k:curve(t + 0.05, go, "shift", function(now: number): number -- виляет задом перед прыжком
		return 0.05 * sin(20 * (now - t)) * hill(now, t + 0.05, t + 0.15, go - 0.12, go)
	end)
	local bold = k.temper == "brave" or k.temper == "naughty"
	local up = (if bold then 2.6 else 1.7) + 0.1 * h
	local hit = k:leap(go - k.body.sink, c.X, into, 0, up, 0)
	local air = sqrt(8 * up / Kit.G)
	k:look(hit - air, "", 0)
	k:pose(hit - air, hit - air * 0.75, hit - air * 0.6, hit - air * 0.25, { pitch = 0.3, neck = 0.12, ears = -0.5, F = { 0.3, -0.35, 0 }, B = { 0, 0.3, 0 }, tail = -0.2 })
	k:pose(hit - air * 0.55, hit - 0.03, hit + 0.02, hit + 0.12, { pitch = -0.5, neck = -0.35, head = -0.2, ears = -1 })
	-- Внутри: морда у земли, зад выше головы, хвост метёт.
	local digs = if k.full > 6.4 and (k.hurry or 0) < 0.5 then 5 else 3
	local pace = 0.2
	local out = hit + 0.3 + digs * pace + 0.15
	local deep = if k.two then 0.3 else 0.26
	k:pose(hit - 0.05, hit + 0.1, out - 0.1, out + 0.12, { pitch = -deep, lift = -0.1, neck = -0.55, head = -0.25, shut = 1, ears = -0.8, tail = 0.9 })
	o.poof(hit, V3(c.X, 1.6, c.Z + 1.5), 3, if k.big then 1.6 else 1.1)
	o.body.press(hit, hit + 0.06, 0.24, 0.06)
	o.body.lean(hit, V3(0, 0, -1), 0.12, 11, 4)
	local time = Acts.time(4)
	o.hat.fly(hit, time, nil, 1)
	k:cue(hit, "thud", 0.6)
	k:curve(hit + 0.2, out, "roll", function(now: number): number
		return 0.075 * sin(2 * pi * (now - hit) / (2 * pace)) * hill(now, hit + 0.2, hit + 0.3, out - 0.15, out)
	end)
	k:curve(hit + 0.15, out + 0.1, "whip", function(now: number): number
		return 0.8 * sin(2 * pi * (now - hit) / (2 * pace) - 0.9) * hill(now, hit + 0.15, hit + 0.3, out - 0.1, out + 0.1)
	end)
	for i = 1, digs do -- роет: снег летит назад, сугроб ходит ходуном
		local a, d = hit + 0.25 + pace * (i - 1), if i % 2 == 0 then 1 else -1
		Touch.burst(k, a, V3(c.X + 1.2 * d, 1.8, c.Z + 3), "crumb", 5, 1)
		o.body.lean(a, V3(d, 0, 0), 0.07, 14, 5)
		k:cue(a, "dig", 0.4)
	end
	-- Выдернул голову: шапка соскочила с макушки сугроба прямо ему на голову.
	o.poof(out, V3(c.X, 2, c.Z + 2.4), 2, 0.7)
	k:pose(out - 0.02, out + 0.14, out + 0.24, out + 0.5, { pitch = 0.1, neck = 0.34, head = 0.1, ears = 0.9, flash = 0.5, jaw = -0.3 })
	local back = Acts.room(k, c.X, into, 0, 1.6 + 0.05 * h)
	local down = k:leap(out, c.X, into + back, 0, 0.5 + 0.03 * h, 0)
	local on = down + 0.12
	o.hat.fly(on - Acts.time(2.6), Acts.time(2.6), o.hat.head(-0.12, 0.1), 0)
	k:cue(on - Acts.time(2.6), "toss", 0.5)
	k:cue(on, "peck", 0.5)
	local off = wear(k, o, on, clamp(k.long - on - 1.1, 0.75, 1.5))
	k:finish(off + 0.45)
	return Bow.done(k)
end

-- Парящий: взмыл назад, пикирует клином, торчит хвост и бьёт по воздуху, вынырнул в шапке.
local function swoop(k: any): any?
	local o = heap(k)
	local c, h = o.c, k.h
	local t = k:notice(true)
	local s = k:last()
	local into = c.Z + 1.4 - k:now("nose").Z
	local back = Acts.room(k, c.X, max(s[3], into), 0, 1.8 + 0.06 * h)
	local low = clamp(1.4 - k:now("nose").Y, -k:room(), 0)
	k:wait(t)
	k:glide(t + 0.65, c.X, 1.2 + 0.09 * h, max(s[3], into) + back, 0)
	k:pose(t, t + 0.45, t + 0.7, t + 0.9, { pitch = 0.22, beat = 0.6, spread = 0.8, tail = 0.4, neck = 0.1 })
	local hit = t + 1.15
	k:glide(hit, c.X, low, into, 0)
	k:look(t + 0.7, "", 0)
	k:pose(t + 0.7, hit - 0.1, hit, hit + 0.2, { pitch = -0.5, spread = -0.3, fold = 0.8, ears = -0.8, tail = -0.2 })
	o.poof(hit - 0.04, V3(c.X, 1.8, c.Z + 1.4), 3, if k.big then 1.6 else 1.1)
	o.body.press(hit, hit + 0.06, 0.2, 0.06)
	o.body.lean(hit, V3(0, 0, -1), 0.13, 11, 4)
	k:cue(hit, "thud", 0.4)
	o.hat.fly(hit, Acts.time(4), nil, 1)
	local out = hit + (if k.full > 6.4 and (k.hurry or 0) < 0.5 then 1.35 else 0.95)
	k:pose(hit - 0.05, hit + 0.15, out - 0.12, out + 0.15, { pitch = -0.32, neck = -0.35, head = -0.2, shut = 1, tail = 0.5 })
	for _, q in { { "whip", 1, 0 }, { "roll", 0.09, 0.8 }, { "curl", 0.4, 0.4 } } do
		k:curve(hit + 0.1, out, q[1], function(now: number): number
			return q[2] * sin(15 * (now - hit) - q[3]) * hill(now, hit + 0.1, hit + 0.25, out - 0.15, out)
		end)
	end
	for i = 1, 3 do
		o.body.lean(hit + 0.3 * i, V3(if i % 2 == 0 then 1 else -1, 0, 0), 0.07, 13, 4)
		Touch.burst(k, hit + 0.3 * i, V3(c.X, 2.4, c.Z + 2.2), "crumb", 5, 1)
	end
	o.poof(out, V3(c.X, 2.2, c.Z + 1.8), 2.2, 0.8)
	k:glide(out + 0.5, c.X, 0.5 + 0.03 * h, into + back, 0)
	k:pose(out, out + 0.2, out + 0.35, out + 0.7, { pitch = 0.24, neck = 0.2, spread = 1, beat = 0.7, ears = 0.8, flash = 0.5 })
	k:glide(out + 1, c.X, 0, into + back, 0)
	local on = out + 0.75
	o.hat.fly(on - Acts.time(3), Acts.time(3), o.hat.head(-0.12, 0.1), 0)
	k:cue(on, "peck", 0.5)
	local off = wear(k, o, on, clamp(k.long - on - 1.1, 0.75, 1.5))
	k:finish(off + 0.45)
	return Bow.done(k)
end

-- Тяжёлый: развернулся, примерился, плюх задом. Кресло. Шапка перелетела через спину на голову.
local function sit(k: any): any?
	local o = heap(k)
	local c, h, d = o.c, k.h, k.dir
	local rump = k:tip("rump").Z
	local rest = c.Z + R * 0.55 + rump * 0.72
	if not Kit.free(k.info, c.X, rest + 1.5, pi) then
		return nil
	end
	local t = k:notice(true)
	local a = k:spin(t - 0.1, c.X, rest + 1.8, d * pi)
	k:look(t, "", 0)
	-- Оглянулся через плечо: на месте ли сугроб. Повёл бёдрами.
	k:pose(a - 0.1, a + 0.12, a + 0.32, a + 0.5, { look = 0.7 * d, tilt = 0.2 * d, neck = 0.08, tail = 0.3 })
	k:curve(a, a + 0.55, "shift", function(now: number): number
		return 0.045 * sin(17 * (now - a)) * hill(now, a, a + 0.1, a + 0.42, a + 0.55)
	end)
	k:wait(a + 0.45)
	local hit = k:go(a + 0.45, c.X, rest, d * pi, 1.1)
	local up = hit + (if (k.hurry or 0) > 0.5 then 1.5 else clamp(k.long - hit - 1.9, 1.5, 2.4))
	k:pose(hit - 0.32, hit, up - 0.15, up + 0.25, { pitch = 0.3, hinge = 1, lift = -0.02, slide = 0.03, neck = -0.12, tail = 0.5 })
	k:pose(hit - 0.02, hit + 0.06, hit + 0.12, hit + 0.45, { lift = -0.03, neck = 0.2, ears = 0.9, jaw = -0.4, flash = 0.4 })
	o.poof(hit - 0.03, V3(c.X, 1.6, c.Z + 1.6), 4, 1.4)
	o.poof(hit + 0.02, V3(c.X, 1.2, c.Z), 4.6, 0.8)
	o.body.press(hit, hit + 0.07, 0.34, 0.08)
	k:cue(hit, "thud", 1)
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3) -- пока сидит, сугроб под ним примят и дышит
		local s = 0.2 * hill(now, hit, hit + 0.1, up, up + 0.5) * (1 + 0.12 * sin(4.4 * (now - hit)))
		return CFrame.identity, V3(1 + 0.3 * s, 1 - s, 1 + 0.3 * s)
	end)
	local time = 0.62 + 0.014 * h
	o.hat.fly(hit + 0.02, time, o.hat.head(-0.12, 0.1), 1)
	k:cue(hit + time, "peck", 0.6)
	k:pose(hit + time - 0.02, hit + time + 0.06, hit + time + 0.1, hit + time + 0.35, { neck = -0.15, ears = -0.6 })
	-- Блаженство: качается, жмурится, топчет передними.
	k:curve(hit + 0.5, up, "roll", function(now: number): number
		return 0.06 * sin(4.4 * (now - hit)) * hill(now, hit + 0.5, hit + 0.8, up - 0.2, up)
	end)
	k:pose(hit + time + 0.1, hit + time + 0.4, up - 0.3, up, { shut = 0.9, tilt = 0.24 * d, neck = 0.14, jaw = -0.15 })
	k:wait(up)
	o.poof(up + 0.05, V3(c.X, 1.6, c.Z + 2), 2.4, 0.5)
	local off = up + 0.45
	table.insert(k.stops, { up + 0.4, c.X, rest + 0.9, y = 0, yaw = d * pi })
	k:move("shake", off - 0.35, 0.8, 1)
	k:pose(off - 0.2, off - 0.05, off, off + 0.25, { neck = 0.26, ears = -0.8 })
	o.home(off)
	k:finish(off + 0.2)
	return Bow.done(k)
end

-- Рогами, руками или щупальцами снизу вверх: каждый раз больше снега, на третий вместе со снегом взлетает шапка.
local function scoop(k: any): any?
	local o = heap(k)
	local c, h, d = o.c, k.h, k.dir
	local arms = if k.kind == "hand" and k:has("armR") then { "armR", "armL" } elseif k.kind == "tent" then { "tentAL", "tentAR" } else { "nose" }
	local head = arms[1] == "nose"
	local goal = c + V3(0, if head then clear(k, "nose", 1.6) else 1.3, if head then 3.1 else 2.4)
	local x, z = Acts.stand(k, arms[1], goal + V3(if head then 0 else k:tip(arms[1]).X * 0.8, 0, 0), 0, 2, 0.9)
	x = c.X
	local t = k:notice(true)
	local ready = Acts.walk(k, t, x, z, 1, 0.9, 0) + 0.12
	local n = if (k.hurry or 0) > 0.5 then 2 else 3
	local high = h * (if head then 0.38 else 0.45)
	local pace = 0.72 + 0.006 * h
	local last = ready + 0.35 + pace * n
	if k.s == "yeti_king" then -- стоит на руках: гребёт одной, потом другой
		arms = {}
		for i = 1, n do
			local l = k:front(if i % 2 == 0 then -d else d)
			local p = ready + 0.35 + pace * (i - 1) + 0.12 * pace
			local low = goal + V3(l.side * 1.6, -0.4, 0.4)
			k:paw(l, p - 0.5, p + 0.48, { { p - 0.2, low + V3(0, 1.4, 1), -0.6 }, { p - 0.08, low, -0.4, hit = true }, { p + 0.12, low + V3(0, 0.75 * k.len, 1.6), -0.9 } })
			k:pose(p - 0.1, p + 0.1, p + 0.16, p + 0.4, { chestY = -0.16 * l.side, look = 0.1 * l.side })
		end
	end
	for j, arm in arms do
		local mine = if #arms == 1 then 0 elseif k:tip(arm).X > 0 then 1 else -1
		k:touch(arm, ready - 0.1, ready + 0.32, last, last + 0.4, function(now: number): Vector3
			local w = (now - ready - 0.35) / pace + 0.35
			local i = clamp(math.floor(w), 0, n - 1)
			local u = w - i -- 0 внизу в снегу, 0.65 бросок
			local grow = 0.6 + 0.4 * (i + 1) / n
			local lift = if w < 0 then 0 else ease((u - 0.33) / 0.2) * (1 - ease((u - 0.74) / 0.26)) * grow
			local side = mine * (1.1 + 0.9 * lift)
			return goal + V3(side, (high + 0.8) * lift + (if u < 0.35 then -0.3 * sin(pi * u / 0.35) else 0), 1.1 * lift + (if u < 0.35 then -0.9 * sin(pi * u / 0.35) else 0))
		end, 0.95)
		_ = j
	end
	k:look(ready, "", 0)
	for i = 1, n do
		local p = ready + 0.35 + pace * (i - 1) + 0.12 * pace -- миг броска
		local s = 0.55 + 0.45 * i / n
		k:pose(p - 0.32, p - 0.14, p - 0.08, p, { pitch = -0.08 * s, lift = -0.07 * s, slide = -0.02, ears = -0.5, chest = -0.05 })
		k:pose(p - 0.06, p + 0.08, p + 0.14, p + 0.36, { pitch = 0.13 * s, neck = if head then 0.2 * s else 0.1, lift = 0.012, tail = 0.5, ears = 0.6, jaw = -0.25, roll = 0.04 * (if i % 2 == 0 then 1 else -1) })
		o.poof(p, goal + V3(0, 0.8, 0), 1.6, 0.4 + 0.35 * i)
		o.body.lean(p, V3(0, 0, -1), 0.05 + 0.03 * i, 13, 4)
		o.body.press(p, p + 0.05, 0.05 * i, 0.05)
		Touch.burst(k, p + 0.38, function(): Vector3 -- снег сыплется на свою же спину
			return k:now("back") + V3(0, 1, 0)
		end, "crumb", 4 + 3 * i, 1)
		if i < n then
			o.hat.fly(p, Acts.time(0.6 + 0.8 * i), nil, 0)
		end
	end
	local toss = ready + 0.35 + pace * (n - 1) + 0.12 * pace
	local time = Acts.time(3.4) + 0.012 * h
	k:pose(toss + 0.25, toss + 0.4, toss + time - 0.08, toss + time, { neck = 0.24, ears = 0.6 }) -- провожает глазами
	o.hat.fly(toss + 0.02, time, o.hat.head(-0.12, 0.1), 1)
	k:cue(toss, "toss", 0.8)
	k:cue(toss + time, "peck", 0.6)
	local off = wear(k, o, toss + time, clamp(k.long - toss - time - 1, 0.75, 1.5))
	k:finish(off + 0.4)
	return Bow.done(k)
end

-- Птица купается: вошла по грудь, бьёт крыльями, снег фонтаном в обе стороны, нахохлилась шаром.
local function bath(k: any): any?
	local o = heap(k)
	local c, h = o.c, k.h
	local t = k:notice(true)
	local z = c.Z + 2.6 - k.foot.front
	local down = k:leap(Acts.walk(k, t, c.X, max(z + 1.2, k:last()[3]), 1, 0.7, 0), c.X, z, 0, 0.9 + 0.06 * h, 0)
	o.poof(down, V3(c.X, 1.2, c.Z + 2.4), 2.2, 0.7)
	o.body.press(down, down + 0.06, 0.12, 0.05)
	k:look(down, "", 0)
	local n = if (k.hurry or 0) > 0.5 then 3 else 5
	local pace = 0.36
	local from = down + 0.25
	local out = from + n * pace
	local d = k.dir
	k:pose(down, from, out - 0.1, out + 0.2, { lift = -0.16, pitch = -0.1, neck = -0.1, shut = 0.8, tail = 0.6 })
	for i = 1, n do
		local a, s = from + pace * (i - 1), if i % 2 == 0 then d else -d
		k:pose(a, a + 0.1, a + 0.14, a + 0.3, { beat = 0.9, spread = 1, roll = 0.12 * s, neck = -0.3, tilt = 0.3 * s, ears = 0.6 })
		k:pose(a + 0.14, a + 0.24, a + 0.26, a + 0.4, { beat = -0.4, neck = 0.24, look = 0.35 * s })
		for _, side in { 1, -1 } do
			Touch.burst(k, a + 0.2, V3(c.X + 2.6 * side, 1.5, c.Z + 3), "crumb", 5, 1)
		end
		o.body.lean(a + 0.18, V3(s, 0, 0), 0.07, 14, 5)
		k:cue(a + 0.18, "dig", 0.35)
	end
	local big = out + 0.1 -- последний взмах: снег столбом, шапка вверх
	k:pose(out - 0.1, out + 0.02, out + 0.06, big + 0.04, { spread = 1, beat = 1, neck = 0.2, lift = -0.03 })
	k:pose(big, big + 0.1, big + 0.16, big + 0.4, { beat = -0.7, spread = 1, pitch = 0.08, neck = 0.1 })
	o.poof(big + 0.06, V3(c.X, 1.8, c.Z + 2), 3, 1.2)
	local time = Acts.time(3.8)
	o.hat.fly(big + 0.06, time, o.hat.head(-0.12, 0.1), 1)
	k:cue(big, "gust", 0.6)
	local on = big + 0.06 + time
	k:cue(on, "peck", 0.5)
	local b = k:leap(big + 0.3, c.X, z + Acts.room(k, c.X, z, 0, 1.4 + 0.05 * h), 0, 0.5 + 0.03 * h, 0)
	-- Нахохлился: втянул шею, перья шаром.
	k:pose(b, b + 0.2, b + 0.5, b + 0.8, { neck = -0.25, spread = 0.45, lift = -0.05, shut = 0.7 })
	local off = wear(k, o, on, clamp(k.long - on - 1.1, 0.9, 1.6))
	k:finish(off + 0.4)
	return Bow.done(k)
end

-- Великану это подушка: понюхал, плюхнул подбородок, пуф. Шапка на носу и подпрыгивает от каждого вздоха. Чихнул: улетела.
local function pillow(k: any): any?
	local o = heap(k)
	local c, h = o.c, k.h
	local chin = if k:has("chin") and not k.air then "chin" else "nose" -- у длинной морды подбородок далеко сзади: она зарывается носом
	local bird = k.kind == "bird"
	local goal = c + V3(0, clear(k, chin, if bird then 2.6 else 2.1), 1.2)
	local x, z = Acts.stand(k, chin, goal, 0, 3, 0.92)
	local t = k:notice(true)
	local a = Acts.walk(k, t, x, z, 1, 1, 0)
	k:pose(a - 0.1, a + 0.15, a + 0.35, a + 0.5, { neck = 0.22, tilt = 0.25 * k.dir, ears = 0.4 }) -- примерился
	local hit = a + 0.72
	if k.air then
		local y = clamp(goal.Y + 0.6 - k:now(chin).Y, -k:room(), 6)
		k:wait(a + 0.35)
		k:glide(hit, x, y, z, 0)
	end
	local sighs = if (k.hurry or 0) > 0.5 then 1 else 2
	local pace = 0.95
	local boom = hit + 0.55 + sighs * pace + 0.55
	local function swell(now: number): number -- вдох и выдох
		local u = (now - hit - 0.45) / pace
		return if u < 0 or u > sighs then 0 else sin(pi * (u % 1)) ^ 2
	end
	k:touch(chin, a + 0.3, hit, boom - 0.5, boom - 0.15, function(now: number): Vector3
		return goal + V3(0, 2.4 * (1 - ease((now - hit + 0.16) / 0.16)) + 0.35 * swell(now), 0.2)
	end, 0.92)
	k:pose(hit - 0.03, hit + 0.06, hit + 0.12, hit + 0.4, { lift = -0.05, ears = 0.8, tail = 0.4, neck = -0.05 })
	k:pose(hit + 0.1, hit + 0.45, boom - 0.65, boom - 0.45, { shut = 1, ears = -0.4, lift = -0.05, tail = 0.15 })
	k:look(hit, "", 0)
	o.poof(hit, V3(c.X, 1.4, c.Z + 1), 4.8, 1.5)
	o.body.press(hit, hit + 0.07, 0.42, 0.08)
	k:cue(hit, "thud", 1)
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
		local s = 0.3 * hill(now, hit, hit + 0.1, boom - 0.45, boom) - 0.1 * swell(now)
		return CFrame.identity, V3(1 + 0.35 * s, 1 - s, 1 + 0.35 * s)
	end)
	local bone = if k.rig.index.Head then "Head" else "HeadA"
	local tip = k:tip("nose") - k.rig.nodes[k.rig.index[bone]].home
	local time = Acts.time(3.4)
	local function nose(now: number): CFrame
		return Touch.bone(k, bone) * CFrame.new(tip + V3(0, 0.1, 0.4)) * A(-0.25, 0, 0) * CFrame.new(0, 1.3 * max(0, swell(now) - 0.15), 0)
	end
	o.hat.fly(hit + 0.02, time, nose, 1)
	k:cue(hit + time, "peck", 0.5)
	for i = 1, sighs do
		local p = hit + 0.45 + pace * (i - 0.4)
		Touch.burst(k, p, V3(c.X + 1.8, 1.2, c.Z + 2.6), "snow", 4, 0.8)
		Touch.burst(k, p, V3(c.X - 1.8, 1.2, c.Z + 2.6), "snow", 4, 0.8)
		k:cue(p, "gust", 0.25)
	end
	k:move("sneeze", boom - 0.62, 1, if k.air then 0.9 elseif k.kind == "hoof" then 0.4 else 0.55)
	k:pose(boom - 0.45, boom - 0.1, boom - 0.04, boom + 0.03, { neck = 0.24, head = 0.14, ears = 0.6 })
	k:cue(boom, "sneeze", 1.6)
	o.poof(boom + 0.03, V3(c.X, 1.6, c.Z + 1.6), 4, 1.5)
	o.body.lean(boom + 0.03, V3(0, 0, -1), 0.2, 9, 3)
	local fly = Acts.time(9)
	o.hat.fly(boom, fly, nil, 2)
	k:cue(boom, "toss", 1)
	k:cue(boom + fly, "peck", 0.9)
	o.body.press(boom + fly, boom + fly + 0.05, 0.12, 0.05)
	k:pose(boom + 0.25, boom + 0.42, boom + 0.5, boom + 0.85, { neck = 0.32, head = 0.12, ears = 0.7, tilt = 0.12 * k.dir }) -- следит за шапкой
	k:look(boom + 0.75, "thing", 1)
	k:finish(boom + fly + 0.1)
	return Bow.done(k)
end

-- Тушканчик любит сугроб: весь под снегом, торчат одни уши и ходят кругами, как плавник. Потом выстрелил свечкой в шапке.
local function shark(k: any): any?
	local o = heap(k)
	local c, h = o.c, k.h
	local t = k:notice(true)
	local mid = k.foot.mid
	local start = Acts.walk(k, t, c.X, max(k:last()[3], c.Z + 6 - mid), 1, 0.7, 0)
	k:pose(start - 0.1, start + 0.1, start + 0.3, start + 0.4, { lift = -0.08, ears = 0.4, tail = 0.4 })
	local hit = k:leap(start + 0.2, c.X, c.Z - mid, 0, 4.5, 0)
	local air = sqrt(8 * 4.5 / Kit.G)
	k:pose(hit - air, hit - air * 0.7, hit - air * 0.5, hit - air * 0.2, { ears = -0.6, arms = 0.8, pitch = 0.15 })
	k:pose(hit - air * 0.4, hit - 0.04, hit, hit + 0.1, { ears = 1, arms = 0.9, pitch = -0.1 })
	o.poof(hit, V3(c.X, 2, c.Z), 4, 1.5)
	o.body.press(hit, hit + 0.06, 0.3, 0.06)
	o.hat.fly(hit, Acts.time(4.5), o.hat.head(-0.06, 0.15), 1) -- шапка дальше ездит кругами сама, под ней уши
	k:cue(hit + Acts.time(4.5), "peck", 0.5)
	k:look(hit, "", 0)
	-- Круги под снегом: рулит ушами.
	local pop = max(hit + 2.4, k.long - 3)
	local loop = pop - hit - 0.5
	k:pose(hit - 0.02, hit + 0.12, pop - 0.12, pop, { lift = -0.17, neck = -0.2, head = -0.1, pitch = -0.08, tail = -0.6, shut = 0.8, arms = -0.3 })
	local n = math.max(6, math.floor(loop / 0.32))
	for i = 1, n do
		local u = i / n
		local w = u * 4 * pi
		local r = 1.7 * sin(pi * min(1, u * 1.05)) ^ 0.5
		if i == n then
			r = 0
		end
		local yaw = -w * 1 * k.dir
		local at = V3(c.X, 0, c.Z) + V3(r * sin(w) * k.dir, 0, -r * cos(w) + r) * (if i == n then 0 else 1)
		local look = A(0, if i == n then -4 * pi * k.dir else yaw, 0)
		local p = at - look * V3(0, 0, mid)
		table.insert(k.stops, { hit + 0.4 + loop * u, p.X, p.Z, y = 0, yaw = if i == n then -4 * pi * k.dir else yaw })
		if i < n then
			local a = hit + 0.4 + loop * u
			Touch.burst(k, a, at + V3(0, 2.6, 0), "crumb", 4, 0.9)
			o.body.lean(a, V3(sin(w), 0, cos(w)), 0.05, 12, 4)
			if i % 2 == 0 then
				k:cue(a, "dig", 0.3)
				k:pose(a - 0.1, a + 0.05, a + 0.1, a + 0.3, { ears = if i % 4 == 0 then 0.9 else -0.5, tilt = 0.3 * (if i % 4 == 0 then 1 else -1) })
			end
		end
	end
	-- Затих, уши переглянулись, и свечкой вверх.
	k:pose(pop - 0.35, pop - 0.22, pop - 0.1, pop + 0.02, { lift = -0.06, ears = -1 })
	local up = 7
	local far = c.Z + R + 1.6 - k.foot.front
	far = c.Z - mid + Acts.room(k, c.X, c.Z - mid, 0, far - c.Z + mid)
	local down = k:leap(pop, c.X, far, 0, up, -4 * pi * k.dir)
	local off0 = down - sqrt(8 * up / Kit.G)
	o.poof(off0, V3(c.X, 2.2, c.Z), 4, 1.8)
	o.body.press(off0, off0 + 0.04, -0.2, 0.05)
	k:cue(off0, "yip", 1)
	k:pose(off0, off0 + 0.15, down - 0.25, down - 0.05, { arms = 1.1, ears = 0.8, jaw = -0.5, tail = 0.8, flash = 0.6 })
	k:cue(down, "thud", 0.6)
	local off = wear(k, o, down + 0.1, 0.8)
	local s = k:last()
	k.stops[#k.stops].yaw = s.yaw
	k:finish(off + 0.4)
	return Bow.done(k)
end

return {
	drift = Bow.hurry(function(k: any): any
		local kind = k.kind
		if k.fan then
			return shark(k)
		elseif k.big then
			return pillow(k)
		elseif kind == "heavy" then
			return sit(k) or scoop(k)
		elseif kind == "hoof" or kind == "hand" or kind == "tent" then
			return scoop(k)
		elseif kind == "bird" then
			return bath(k)
		elseif k.air then
			return swoop(k)
		end
		return dive(k)
	end),
}
