--!strict
-- Печка-бубличница: пузатая, с усами и трубой. Ткнут в бок, она надуется, усы завертятся, и из трубы вылетает бублик. Дальше каждый ловит его по-своему (Ways).
local Bow = require(script.Parent.Bow)
local Craft = require(script.Parent.Craft)
local Bits = require(script.Parent.Bits)
local Kit = require(script.Parent.Kit)
local Ways = require(script.Parent.Ways)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, max, min, exp, sin, cos, clamp = math.pi, math.max, math.min, math.exp, math.sin, math.cos, math.clamp
local ease, hill = Kit.ease, Kit.hill
local TOP = 8.9 -- верх трубы
local CRUST = "C98236"

type Life = { hits: { { number } }, pops: { number }, swell: ((number) -> number)?, squeeze: ((number) -> number)?, side: Vector3? }
-- Печка живая. hits { секунда, сила }: ткнули, pops: выстрелила бубликом, swell(t): насколько раздута, squeeze(t): сжали с боков. Возвращает, где верх трубы.
local function alive(k: any, o: Life): (number) -> Vector3
	local away = (k:at(0, 0, 0) * V3(1, 0, 1)).Unit
	local first = o.hits[1][1]
	local function body(t: number): (CFrame, Vector3)
		if t < first then
			return CFrame.identity, Vector3.one
		end
		local lean, tall, fat = 0, 0, 0
		for _, q in o.hits do
			local u = t - q[1]
			if u > 0 then
				local v = max(0, u - 0.3)
				lean += q[2] * (0.09 * hill(u, 0, 0.08, 0.16, 0.42) - 0.035 * exp(-5 * v) * sin(16 * v))
				fat += q[2] * 0.05 * hill(u, 0, 0.08, 0.14, 0.4)
			end
		end
		for _, p in o.pops do -- набрала в живот, выстрелила вверх и вытянулась, осела
			local u = t - p
			fat += 0.15 * hill(u, -0.42, -0.08, -0.05, 0.05)
			tall -= 0.1 * hill(u, -0.42, -0.08, -0.05, 0.05)
			if u > 0 then
				tall += 0.2 * exp(-6 * u) * cos(19 * u) * min(1, u * 25)
			end
		end
		if o.swell then
			local s = o.swell(t)
			fat += 0.17 * s + 0.025 * s * sin(t * 34)
			tall += 0.07 * s
		end
		local breath = 0.012 * sin((t - first) * 5) * hill(t, first, first + 0.5, k.long, k.long + 0.5)
		local size = V3(1 + fat, 1 + tall + breath, 1 + fat)
		if o.squeeze and o.side then -- обнимают: сплющилась поперёк, вытянулась вверх
			local s, side = o.squeeze(t), k.thing:VectorToObjectSpace(o.side)
			local x, z = math.abs(side.X), math.abs(side.Z)
			size *= V3(1 - 0.24 * s * x + 0.08 * s * z, 1 + 0.13 * s, 1 - 0.24 * s * z + 0.08 * s * x)
		end
		return Bits.tilt(k, if lean >= 0 then away else -away, math.abs(lean), 2.7), size
	end
	k:toy("Body", function(t: number): (CFrame, Vector3?)
		local at, size = body(t)
		return at, size
	end)
	for i, name in { "Whisker1", "Whisker2" } do -- усы: от тычка вздрогнули, перед выстрелом крутятся
		local s = if i == 1 then 1 else -1
		k:toy(name, function(t: number): (CFrame, Vector3?)
			local a = 0
			for _, q in o.hits do
				local u = t - q[1]
				if u > 0 then
					a += 0.5 * q[2] * exp(-4 * u) * sin(17 * u)
				end
			end
			for _, p in o.pops do
				a += 0.9 * hill(t, p - 0.4, p - 0.1, p, p + 0.1)
				if t > p then
					a -= 0.75 * exp(-3.5 * (t - p)) * cos(13 * (t - p)) * min(1, (t - p) * 20)
				end
			end
			if o.swell then
				a += 0.7 * o.swell(t) + 0.12 * o.swell(t) * sin(t * 40)
			end
			return A(0, 0, s * a), nil
		end)
	end
	return function(t: number): Vector3
		local at, size = body(t)
		return Bits.on(k, at, V3(0, TOP, 0) * size)
	end
end
-- Печка выстрелила: пар, искры, звук.
local function pop(k: any, b: any, t: number, top: any, power: number?)
	local p = power or 1
	k:cue(t, "toss", 0.9 * p)
	b:burst(t, top, 12, "steam", { speed = 12 * p, spread = 30 })
	b:burst(t, top, 8, "spark", { speed = 16 * p, spread = 35 })
end
-- Горячий: дышит паром, пока жуёт.
local function hot(k: any, b: any, t: number, chews: number): any
	b:spray(t + 0.05, t + 0.75, 0.17, function()
		return b:bite()
	end, 3, "steam", { size = 0.7 + 0.03 * k.h, speed = 5 })
	return Ways.fed(k, b, t, chews)
end

local function bagel(k: any, at: number, from: any, up: number?): any
	return { at = at, from = from, kind = "bagel", color = CRUST, size = clamp(0.2 * k.h, 1.5, 3), up = up, look = "food" }
end

local function normal(k: any, b: any): any
	local t = Craft.notice(k)
	local kind = k.kind
	local hits, m = {}, nil
	if kind == "bird" then -- стучит клювом, как в дверь
		m = Craft.bump(k, t, { y = 3, top = 6.2, hold = 0.72, wind = 0.24 })
		for i = 0, 2 do
			table.insert(hits, { m.hit + i * 0.27, 0.45 })
			k:cue(m.hit + i * 0.27, "peck", 0.9)
			if i > 0 then -- между ударами голова отскакивает
				k:pose(m.hit + i * 0.27 - 0.2, m.hit + i * 0.27 - 0.1, m.hit + i * 0.27 - 0.08, m.hit + i * 0.27, { neck = 0.16, slide = 0.02 })
			end
		end
	elseif kind == "tent" then -- обхватил и сжал
		m = Craft.bump(k, t, { y = 2.4, top = 4.6, ways = { "tentAL", "nose" }, hold = 0.6 })
		hits = { { m.hit, 0.5 } }
		k:pose(m.hit + 0.1, m.hit + 0.4, m.free, m.free + 0.3, { slide = -0.03, spread = 0.6, shut = 0.6 })
	else
		m = Craft.bump(k, t, { y = 2, top = 5.6, hold = 0.12, ways = if kind == "paw" or kind == "hoof" then { "brow", "nose" } else nil })
		hits = { { m.hit, if kind == "heavy" or kind == "hoof" then 1.2 else 1 } }
	end
	k:cue(m.hit, "thud", 0.7)
	local at = m.free + 0.5
	local top = alive(k, { hits = hits, pops = { at }, swell = nil })
	pop(k, b, at, top)
	Craft.aside(k, m.free + 0.05, 0.7, 0.2)
	Ways.start(k, at + 0.02, 0.6)
	if k.joke and kind ~= "tent" then -- шутка: бублик сел на макушку, а он ищет его в небе
		local sit = at + 0.85
		local gone = sit + 1.9
		local r = clamp(0.24 * k.h, 1.7, 3.4)
		b:put("bagel", r, CRUST, function(now: number): (any, any)
			if now < at or now > gone + 0.7 then
				return nil, nil
			end
			local crown = function()
				return b:tip("brow") + V3(0, 0.1 * r, 0.1 * r)
			end
			if now < sit then
				return CF(b:fly(top, crown, at, sit, 3 + 0.3 * k.h, now)) * A((now - at) * 7 * (1 - ease((now - sit + 0.2) / 0.2)), 0, 0), nil
			elseif now < gone then
				return CF(crown()) * A(0, now * 0.6, 0.1 * sin(now * 7)), nil
			end
			return CF(b:fly(crown, function()
				return b:bite()
			end, gone, gone + 0.62, 0.18 * k.h, now)) * A((now - gone) * 9, 0, 0), nil
		end)
		k:look(at, "", 0)
		k:pose(sit, sit + 0.07, sit + 0.1, sit + 0.3, { neck = -0.1, lift = -0.02, shut = 1 })
		k:pose(sit + 0.35, sit + 0.55, sit + 0.8, sit + 1, { look = 0.5 * k.dir, neck = 0.12, ears = 0.6 })
		k:pose(sit + 0.85, sit + 1.05, sit + 1.3, sit + 1.5, { look = -0.5 * k.dir, neck = 0.16, tilt = 0.2 * k.dir, ears = 0.6 })
		k:pose(gone - 0.25, gone - 0.08, gone - 0.06, gone + 0.06, { neck = -0.2, lift = -0.03 })
		k:pose(gone - 0.04, gone + 0.1, gone + 0.58, gone + 0.8, { neck = 0.26, head = 0.2 })
		k:pose(gone + 0.35, gone + 0.5, gone + 0.6, gone + 0.68, { jaw = -0.65 })
		k:cue(gone + 0.62, "chomp", 1)
		return hot(k, b, gone + 0.7, 2)
	end
	return hot(k, b, Ways.catch(k, b, bagel(k, at, top)), 3)
end

-- Йети присел, обнял печку и жмёт, как тюбик: бублик вылез и сел ему на палец. Повертел перед носом, рассмотрел и съел. Выросший выжал три, нанизал и съел все разом.
local function yeti(k: any, b: any): any
	local t = 0.3 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local l = k:front(-1)
	local go, F, W = Craft.beside(k, t, clamp(c.Z + 2.4 - l.a.Z - 0.1 * k.len, -0.2 * k.h, 0.3 * k.h), c, 0.36)
	local h = go + 0.42
	local many = if k.big and (k.hurry or 0) < 0.9 then 3 else 1
	local beat = 0.45
	local pops = {}
	for i = 1, many do
		table.insert(pops, h + 0.45 + (i - 1) * beat)
	end
	local off = pops[1] - 0.05 -- эта рука отпускает печку и ловит, вторая ещё жмёт
	local sit = pops[many] + 0.62
	local bite = sit + 1.15
	local function press(now: number): number
		local s = 0.35 * hill(now, h, h + 0.12, pops[many], pops[many] + 0.25)
		for _, p in pops do
			s += 0.65 * hill(now, p - 0.22, p - 0.02, p + 0.05, p + 0.25)
		end
		return s
	end
	local top = alive(k, { hits = { { h, 0.2 } }, pops = pops, squeeze = press, side = W * V3(1, 0, 0) })
	local s = if (k.info.spot:Inverse() * V3(0, 0, 0)).X > 0 then 1 else -1 -- рука со стороны двора: оттуда смотрят
	local size = clamp(0.25 * k.h, 2.6, 7)
	for _, side in { -1, 1 } do
		local function hug(now: number): Vector3
			return F * V3(side * (3.1 - 0.7 * press(now)), 3.4, c.Z + 0.3)
		end
		local keys: { any } = { { h - 0.14, function(now: number): Vector3
			return hug(now) + W * V3(side * 0.12 * k.h, 0.04 * k.h, 0.05 * k.h)
		end, 0 }, { h, hug, 0, hit = true } }
		if side == s then
			local function up(now: number): Vector3 -- палец с бубликом перед мордой, вертит
				local u = hill(now, sit + 0.15, sit + 0.35, bite - 0.35, bite - 0.05)
				return b:tip("brow") + W * V3(side * (0.2 - 0.06 * u) * k.h, -0.08 * k.h + 0.02 * k.h * sin(now * 8) * u, -(0.3 - 0.06 * u) * k.h)
			end
			table.insert(keys, { off, hug, 0 })
			table.insert(keys, { pops[1] + 0.4, up, 1 })
			table.insert(keys, { bite - 0.12, up, 1 })
			table.insert(keys, { bite, function(): Vector3
				return b:bite() + W * V3(side * 0.06 * k.h, -0.05 * k.h, -0.08 * k.h)
			end, 1 })
			table.insert(keys, { bite + 0.12, function(): Vector3
				return b:bite() + W * V3(side * 0.1 * k.h, -0.08 * k.h, -0.1 * k.h)
			end, 1 })
			k:paw(k:front(side), h - 0.5, bite + 0.6, keys)
		else
			local own = k:front(side)
			local function lap(now: number): Vector3 -- сидит, свободная рука на пузе
				return Craft.at(k, now) * V3(side * 0.13 * k.h, 0.36 * k.h, own.a.Z + 0.12 * k.h)
			end
			table.insert(keys, { pops[many] + 0.1, hug, 0 })
			table.insert(keys, { sit, lap, 0.6 })
			table.insert(keys, { bite + 0.1, lap, 0.6 })
			k:paw(own, h - 0.5, bite + 0.6, keys)
		end
	end
	Craft.squat(k, h - 0.55, h - 0.1, pops[many], pops[many] + 0.5)
	Craft.sit(k, pops[many] + 0.1, sit, bite - 0.1, bite + 0.45)
	k:cue(h, "thud", 0.6)
	k:look(h, "", 0)
	local arm = k:front(s)
	local wrist = arm.bones[#arm.bones]
	local function finger(): Vector3 -- бублик сидит над кистью
		return b:bone(wrist) + W * V3(0, (if k.big then 0.09 else 0.05) * k.h + 0.3 * size, -0.1 * k.h)
	end
	for i, p in pops do
		pop(k, b, p, top)
		k:pose(p - 0.24, p - 0.04, p + 0.02, p + 0.2, { neck = -0.08, shut = 1, slide = -0.02 }) -- поднатужился
		local on = p + 0.62
		b:put("bagel", size, CRUST, function(now: number): (any, any)
			if now < p or now > bite + 0.02 then
				return nil, nil
			end
			local up = V3(0, (i - 1) * 0.36 * size, 0)
			local at = if now < on then b:fly(top, function()
				return finger() + up
			end, p, on, 0.1 * k.h + 2, now) else finger() + up
			return CF(at) * W * A((now - p) * 6 * (1 - ease((now - on + 0.25) / 0.25)), if now > on then (now - on) * 3.2 else 0, 0), nil
		end)
		k:cue(on, "peck", 0.7)
		b:burst(on, finger, 5, "spark", { speed = 7 })
	end
	k:pose(off + 0.1, off + 0.4, sit, sit + 0.2, { neck = 0.12, head = 0.1, ears = 0.4 })
	k:pose(sit, sit + 0.22, sit + 0.36, sit + 0.56, { tilt = 0.32 * s, look = -0.14 * s, neck = 0.04 }) -- одним глазом
	k:pose(sit + 0.4, sit + 0.62, sit + 0.76, sit + 0.95, { tilt = -0.3 * s, look = -0.1 * s, neck = 0.04 }) -- другим
	k:pose(bite - 0.32, bite - 0.12, bite - 0.02, bite + 0.06, { jaw = -0.7, neck = 0.06 })
	k:cue(bite, "chomp", 1.2)
	b:burst(bite, function()
		return b:bite()
	end, 10, "food", { speed = 9 })
	return hot(k, b, bite + 0.1, 3)
end

-- Большой заткнул трубу носом: печка раздувается, усы дрожат, он отпустил, и бублики летят очередью прямо в пасть.
local function plug(k: any, b: any, plan: any): any
	local t = 0.7 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local spot = V3(0, TOP, c.Z)
	local go
	if k.air then
		k:wait(t)
		go = t + 0.6
		k:glide(go, 0, plan.y + 0.1 * k.h, plan.z + 0.08 * k.h)
		k:glide(go + 0.45, 0, plan.y, plan.z)
	else
		go = Craft.walk(k, t, plan.z)
	end
	local h = go + 0.45
	local free = h + 1.15
	local many = 4
	local pops = {}
	for i = 1, many do
		table.insert(pops, free + 0.06 + (i - 1) * 0.24)
	end
	local top = alive(k, { hits = { { h, 0.25 } }, pops = pops, swell = function(now: number): number
		return hill(now, h + 0.15, free - 0.1, free, free + 0.12)
	end })
	if k.air then
		k:glide(free, 0, plan.y, plan.z)
		k:glide(free + 0.4, 0, plan.y + 0.05 * k.h, plan.z + 0.14 * k.h)
	end
	k:cue(h, "peck", 0.7)
	Craft.lay(k, plan.point, plan, h - 0.4, h, free, free + 0.25, function(now: number): Vector3
		return top(now) + V3(0, 0.12, 0)
	end, 0.9)
	k:look(h, "", 0)
	k:pose(h + 0.2, h + 0.5, free - 0.05, free + 0.05, { shut = 0.8, ears = 0.6, tail = 0.4, beat = 0.25 })
	k:curve(h + 0.4, free, "roll", function(now: number): number -- трясёт вместе с печкой
		return 0.012 * sin(now * 38) * hill(now, h + 0.4, free - 0.1, free - 0.05, free)
	end)
	b:spray(h + 0.4, free - 0.1, 0.18, function(now: number)
		return top(now)
	end, 3, "steam", { speed = 9, spread = 90 })
	Ways.start(k, free, 1.1)
	pop(k, b, free + 0.02, top, 1.4)
	local last = 0
	for _, p in pops do
		last = p + 0.62
		k:cue(p, "toss", 0.5)
		Ways.gulp(k, b, bagel(k, p, top), last, top, p, clamp(0.13 * k.h, 1.5, 2.6), 0.1 * k.h + 1)
	end
	k:pose(free + 0.25, free + 0.55, last, last + 0.25, { neck = 0.2, head = 0.16, ears = 0.4 })
	return hot(k, b, last + 0.1, 3)
end

-- Кому до трубы не дотянуться: топнул, печка подпрыгнула от испуга и высыпала бублики.
local function stomp(k: any, b: any): any
	local t = 0.7 * Craft.notice(k)
	local go = Craft.near(k, t)
	local z0 = k:last()[3]
	local h
	if k.kind == "hop" then
		h = k:leap(go, 0, z0, 0, 1.6 + 0.1 * k.h)
		k:pose(h, h + 0.08, h + 0.12, h + 0.4, { lift = -0.05, ears = -0.5 })
	elseif k.air then
		h = Craft.flop(k, t)
	elseif #k.legs > 2 then
		h = go + 0.75
		k:rear(go + 0.05, h - 0.25, h, if #k.legs > 4 then 0.14 else 0.4)
	else
		h = go + 0.6
		k:pose(go, h - 0.12, h - 0.08, h, { neck = 0.2, tail = 0.4 })
		k:pose(h - 0.05, h + 0.06, h + 0.12, h + 0.4, { neck = -0.18, lift = -0.05, tail = -0.4 })
	end
	k:cue(h, "thud", 1.5)
	k:snow(h, V3(0, 0, z0 - 0.3 * k.h), 0.25 * k.h, 1)
	local pops = { h + 0.52, h + 0.76, h + 1 }
	local top = alive(k, { hits = { { h + 0.05, 0.6 } }, pops = pops })
	k:look(h, "", 0)
	local last = 0
	for i, p in pops do
		pop(k, b, p, top, 0.8)
		last = p + 0.7 + 0.05 * i
		Ways.gulp(k, b, bagel(k, p, top), last, top, p, clamp(0.15 * k.h, 1.5, 2.6), 2 + 0.2 * k.h)
	end
	k:pose(h + 0.4, h + 0.8, last, last + 0.25, { neck = 0.22, head = 0.18, ears = 0.5 })
	return hot(k, b, last + 0.1, 3)
end

-- Выросший тараск бьёт лапой по земле: печка подскакивает и роняет бублик, он ловит пастью. Удар, ещё удар, каждый раз другой лапой.
local function beater(k: any, b: any): any
	local t = 0.4 * Craft.notice(k)
	k.aslant = true
	local go = Craft.near(k, t)
	local z0 = k:last()[3]
	local first, beat = go + 0.6, 1.12
	local many = clamp(math.floor((k.long - 0.9 - first) / beat), 2, 3)
	local hits, pops, last = {}, {}, 0
	for i = 0, many - 1 do
		table.insert(hits, { first + i * beat + 0.04, 0.8 })
		table.insert(pops, first + i * beat + 0.46)
	end
	local top = alive(k, { hits = hits, pops = pops })
	k:look(first, "", 0)
	for i = 0, many - 1 do
		local h = first + i * beat
		local s = if i % 2 == 0 then k.dir else -k.dir
		local l = k:front(s)
		k:paw(l, h - 0.5, h + 0.2, { { h - 0.16, function(now: number): Vector3
			return k:home(l, now) + V3(0, 1.15 * k.len, -0.35 * k.len)
		end, -0.8 }, { h, function(now: number): Vector3
			return k:home(l, now) + V3(0, 0, -0.12 * k.len)
		end, 0, hit = true }, { h + 0.1, function(now: number): Vector3
			return k:home(l, now) + V3(0, 0, -0.12 * k.len)
		end, 0 } })
		k:pose(h - 0.5, h - 0.17, h - 0.12, h, { roll = -0.1 * s, shift = -0.03 * s, neck = 0.16, tilt = 0.2 * s, tail = 0.5 })
		k:pose(h - 0.03, h + 0.05, h + 0.12, h + 0.34, { neck = -0.3, lift = -0.03, roll = 0.03 * s, ears = -0.5 })
		k:cue(h, "thud", 1.6)
		k:snow(h, V3(l.a.X, 0, z0 + l.a.Z), 0.16 * k.h, 1)
		local p = pops[i + 1]
		pop(k, b, p, top, 0.8)
		last = p + 0.56
		Ways.gulp(k, b, bagel(k, p, top), last, top, p, clamp(0.17 * k.h, 2, 3.6), 2 + 0.12 * k.h)
		k:pose(p - 0.08, p + 0.2, last - 0.02, last + 0.14, { neck = 0.4, head = 0.22, pitch = 0.05, tilt = 0.14 * s })
		k:pose(last, last + 0.08, last + 0.12, last + 0.3, { neck = -0.1, jaw = 0 })
	end
	return hot(k, b, last + 0.1, 3)
end

-- Мотылёк летит на тепло: круги вокруг трубы всё теснее, ткнулся усиком и обжёгся. Печка фыркнула и утешила бубликом.
local function moth(k: any, b: any): any
	local t = 0.35 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local plan = Craft.plan(k, "nose", V3(0, TOP - 0.3, c.Z + 0.75), 0.4)
	local laps = 1 + (if (k.hurry or 0) > 0.6 then 0 else 1)
	local z = t + 1.15 * laps + 0.35 -- на месте у трубы
	local h = z + 0.42
	local far, close = plan.z - c.Z + 0.16 * k.h, 2.4 + 0.42 * k.h
	k:wait(t)
	k:glide(z, 0, plan.y + 0.05 * k.h, plan.z + 0.16 * k.h)
	k:glide(h, 0, plan.y, plan.z)
	k:glide(h + 0.06, 0, plan.y, plan.z)
	k:glide(h + 0.4, 0, plan.y + 0.12 * k.h, plan.z + 0.5 * k.h) -- отпрянул
	k.over = function(now: number, p: any)
		if now <= t or now >= z then
			return
		end
		local v = (now - t) / (z - t)
		local u = v + 0.12 * sin(2 * pi * v) / (2 * pi) * -1
		u = ease(v) * 0.5 + u * 0.5
		local a = 2 * pi * laps * u * k.dir
		local start = -c.Z
		local wide = close + (start - close) * (1 - ease(v / 0.35)) + (far - close) * ease((v - 0.78) / 0.22)
		local high = (plan.y + 0.05 * k.h) * ease(v / 0.4) + 0.05 * k.h * sin(v * 14) * hill(v, 0, 0.2, 0.8, 1)
		local turn = hill(v, 0, 0.16, 0.8, 1) -- летит по кругу мордой вперёд, в начале и в конце мордой к трубе
		p.at = CF(c.X + sin(a) * wide, high, c.Z + cos(a) * wide) * A(0, a + turn * pi * 0.42 * k.dir, 0) * A(0, 0, 0.3 * turn * k.dir)
	end
	local at = h + 0.62
	local top = alive(k, { hits = { { h, 0.35 } }, pops = { at } })
	b:spray(t, z, 0.3, V3(0, TOP, c.Z), 2, "spark", { speed = 5, spread = 20 })
	k:pose(t, t + 0.3, z - 0.2, z + 0.1, { beat = 0.3, ears = 0.6, neck = 0.08 })
	Craft.lay(k, "nose", plan, h - 0.35, h, h + 0.06, h + 0.2, V3(0, TOP - 0.3, c.Z + 0.75))
	k:look(z, "", 0)
	k:cue(h, "sneeze", 0.7)
	b:burst(h, function()
		return b:tip("brow")
	end, 14, "spark", { speed = 12, spread = 90 })
	Ways.start(k, h + 0.02, 1.4)
	Ways.no(k, h + 0.2, h + 0.62, 0.3)
	b:spray(h + 0.05, h + 1.3, 0.12, function() -- усик дымится
		return b:tip("brow")
	end, 2, "steam", { size = 0.6, speed = 4 })
	pop(k, b, at, top)
	return hot(k, b, Ways.catch(k, b, bagel(k, at, top)), 3)
end

-- Гидра: бублик упал на среднюю голову короной, боковые тянутся отнять, она уворачивается; печка сжалилась, и хватило всем.
local function hydra(k: any, b: any): any
	local t = 0.7 * Craft.notice(k)
	local m = Craft.bump(k, t, { y = 2, top = 5.6, hold = 0.1 })
	local at = m.free + 0.45
	local sit = at + 0.8
	local more = sit + 1.75
	local top = alive(k, { hits = { { m.hit, 1.1 } }, pops = { at, more, more + 0.2 } })
	k:cue(m.hit, "thud", 0.8)
	pop(k, b, at, top)
	pop(k, b, more, top)
	k:cue(more + 0.2, "toss", 0.6)
	Craft.aside(k, m.free + 0.05, 0.7, 0.2)
	local r = clamp(0.2 * k.h, 1.6, 3.2)
	local function crown(): Vector3
		return b:tip("brow") + V3(0, 0.12 * r, 0.05 * k.h)
	end
	local drop = more + 0.15
	b:put("bagel", r, CRUST, function(now: number): (any, any)
		if now < at or now > drop + 0.6 then
			return nil, nil
		elseif now < sit then
			return CF(b:fly(top, crown, at, sit, 3 + 0.3 * k.h, now)) * A((now - at) * 7 * (1 - ease((now - sit + 0.2) / 0.2)), 0, 0), nil
		elseif now < drop then
			return CF(crown()) * A(0.1 * sin(now * 11), now * 0.8, 0), nil
		end
		return CF(b:fly(crown, function()
			return b:tip("nose")
		end, drop, drop + 0.58, 0.14 * k.h, now)) * A((now - drop) * 9, 0, 0), nil
	end)
	k:look(at, "", 0)
	k:pose(sit, sit + 0.07, sit + 0.1, sit + 0.3, { neck = -0.08, shut = 1 })
	local s = k.dir
	for i = 0, 2 do -- тянутся по очереди, средняя отдёргивается
		local a = sit + 0.2 + i * 0.5
		local name = if s > 0 then "noseBR" else "noseBL"
		k:touch(name, a - 0.05, a + 0.24, a + 0.28, a + 0.5, function(): Vector3
			return crown() + V3(0.05 * k.h * s, 0, 0)
		end, 0.9)
		k:cue(a + 0.24, "chomp", 0.6)
		k:pose(a + 0.06, a + 0.22, a + 0.32, a + 0.5, { look = 0.4 * s, tilt = -0.3 * s, neck = 0.1, roll = 0.03 * s })
		s = -s
	end
	for i, name in { "noseBL", "noseBR" } do
		local p = more + (i - 1) * 0.2
		local z = p + 0.7
		local x = if i == 1 then -1 else 1
		b:put("bagel", 0.8 * r, CRUST, function(now: number): (any, any)
			if now < p or now > z then
				return nil, nil
			end
			return CF(b:fly(top, function()
				return b:tip(name)
			end, p, z, 2 + 0.25 * k.h, now)) * A((now - p) * 8, 0, 0), nil
		end)
		k:touch(name, p + 0.15, z - 0.08, z + 0.05, z + 0.4, Craft.here(k) * (k:tip(name) + V3(0.05 * k.h * x, 0.16 * k.h, 0.02 * k.h)), 0.9)
		k:cue(z, "chomp", 0.9)
	end
	k:pose(drop - 0.2, drop - 0.06, drop - 0.04, drop + 0.08, { neck = -0.18 })
	k:pose(drop - 0.02, drop + 0.12, drop + 0.55, drop + 0.8, { neck = 0.2, head = 0.14, jaw = -0.5 })
	k:cue(drop + 0.58, "chomp", 0.9)
	return hot(k, b, more + 1, 3)
end

-- Любимец: лесной олень. Бублики один за другим садятся на рога, дзынь; он держит их ровно, показывает хозяину и один съедает.
local function stag(k: any, b: any): any
	local t = Craft.notice(k)
	k:pose(t - 0.4, t - 0.2, t, t + 0.3, { ears = 0.9, neck = 0.1 })
	local m = Craft.bump(k, t, { y = 2, top = 5.6, hold = 0.12, ways = { "nose", "brow" } })
	local at = m.free + 0.5
	local pops = { at, at + 0.7, at + 1.4 }
	local top = alive(k, { hits = { { m.hit, 0.8 } }, pops = pops })
	k:cue(m.hit, "thud", 0.5)
	Craft.aside(k, m.free + 0.05, 1.2, 0.3)
	local r = clamp(0.19 * k.h, 1.6, 3)
	local horns = { if k.dir > 0 then "hornR" else "hornL", if k.dir > 0 then "hornL" else "hornR", "brow" }
	local show = pops[3] + 1.1
	local toss = show + 1.7
	local z = toss + 0.65
	k:look(at, "", 0)
	for i, p in pops do
		pop(k, b, p, top, 0.9)
		local sit = p + 0.72
		local side = if horns[i] == "hornR" then 1 elseif horns[i] == "hornL" then -1 else 0
		local function hang(): Vector3 -- висит на отростке
			return b:tip(horns[i]):Lerp(b:tip("brow"), if side == 0 then 0 else 0.3) + V3(0, if side == 0 then 0.25 * r else 0, 0)
		end
		b:put("bagel", r, CRUST, function(now: number): (any, any)
			if now < p or now > (if i == 3 then z + 0.03 else z + 1.6) then
				return nil, nil
			elseif now < sit then
				return CF(b:fly(top, hang, p, sit, 2 + 0.3 * k.h, now)) * A((now - p) * 8 * (1 - ease((now - sit + 0.2) / 0.2)), 0, 0), nil
			elseif i == 3 and now > toss then
				return CF(b:fly(hang, function()
					return b:bite()
				end, toss, z, 0.2 * k.h, now)) * A((now - toss) * 9, 0, 0), nil
			end
			local u = now - sit
			return CF(hang()) * A(0, 0, side * 0.5 + 0.5 * exp(-3 * u) * sin(14 * u)), if now > z + 1.2 then max(0.05, 1 - (now - z - 1.2) / 0.4) else nil
		end)
		k:cue(sit, "peck", 0.7) -- дзынь
		b:burst(sit, hang, 5, "spark", { speed = 7 })
		k:pose(p + 0.1, p + 0.4, sit, sit + 0.25, { neck = 0.1, tilt = 0.22 * side, look = 0.1 * side })
		k:pose(sit, sit + 0.07, sit + 0.1, sit + 0.35, { neck = -0.08, tilt = 0.12 * side, lift = -0.015, shut = 1, ears = 0.5 })
		Craft.step(k, sit + 0.05, if side == 0 then k.dir else side, 0.2)
	end
	k:look(show - 0.1, "owner", 0.9) -- бери
	k:pose(show, show + 0.4, show + 1, toss - 0.15, { neck = -0.22, lift = -0.03, ears = 0.6, tail = 0.4 })
	k:move("yard_wag", show + 0.3, 0.9, 0.5)
	k:look(toss - 0.2, "", 0)
	k:pose(toss - 0.24, toss - 0.08, toss - 0.06, toss + 0.05, { neck = -0.16, lift = -0.03 })
	k:pose(toss - 0.04, toss + 0.12, z, z + 0.25, { neck = 0.26, head = 0.2 })
	k:pose(z - 0.3, z - 0.1, z - 0.03, z + 0.05, { jaw = -0.65 })
	k:cue(z, "chomp", 1)
	return hot(k, b, z + 0.08, 3)
end

return {
	stove = Craft.scene(function(k: any): any
		local b = Bits.new(k)
		if k.fan and k.s == "spirit_stag" then
			return stag(k, b)
		elseif k.s == "yeti_king" then
			return yeti(k, b)
		elseif k.s == "moon_moth" then
			return moth(k, b)
		elseif k.s == "void_tarasque" and k.big then
			return beater(k, b)
		elseif k.s == "toxic_hydra" then
			return hydra(k, b)
		elseif k.big then
			local plan = Craft.plan(k, "nose", V3(0, TOP, k:at(0, 0, 0).Z), 0.3)
			return if plan.cost < 4 then plug(k, b, plan) else stomp(k, b)
		end
		return normal(k, b)
	end),
}
