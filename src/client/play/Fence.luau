--!nonstrict
-- Заборчик с лапой: живой и ростом с лапу. Прыгуны, кошки и копытные берут его с места, парящие скользят над ним спиной вниз, птицы садятся на жердь и важничают,
-- низким он поднимается шлагбаумом. Тяжёлые и выросшие здороваются с красной лапой: третье «дай пять» валит забор на спину, и он даёт сдачи.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local Touch = require(script.Parent.Touch)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, sin, cos, abs, clamp, exp, sqrt, floor = math.pi, math.min, math.max, math.sin, math.cos, math.abs, math.clamp, math.exp, math.sqrt, math.floor
local ease, hill = Kit.ease, Kit.hill
local TOP, RAIL, HALF = 3.15, 2.5, 4.6 -- верх лапы и столбов, верх жерди, до крайнего столба

local function fence(k: any): any
	local own = k.thing
	local p = own:PointToObjectSpace(Vector3.zero)
	local flank = abs(p.X) - 5 > abs(p.Z) - 1.3
	local e = if flank then (if p.X > 0 then 1 else -1) else (if p.Z > 0 then 1 else -1)
	local out = own:VectorToWorldSpace(if flank then V3(e, 0, 0) else V3(0, 0, e))
	local o: any = { c = k:at(0, 0, 0), e = e, flank = flank, out = out, yaw = Kit.face(-out), tall = {}, tips = {} }
	k.floor = k.flat
	o.body = Acts.thing(k, "Body")
	-- Заскрипел и качнулся в сторону dir.
	function o.rock(at: number, dir: Vector3, amp: number)
		o.body.lean(at, dir, amp, 13, 3.4)
		Touch.sound(k, at, "voice", 1.1 - amp, 0.4 + amp)
	end
	-- Встал на цыпочки: с a по b выше в size раз.
	function o.stretch(a: number, b: number, size: number)
		table.insert(o.tall, { a, b, size })
	end
	-- Опрокинулся от зверя на angle (спереди на спину, сбоку на дальний столб), подрожал, с back пошёл обратно, перемахнул и встал. Возвращает, когда встал.
	function o.tip(at: number, back: number, angle: number): number
		table.insert(o.tips, { at, back, angle })
		k:cue(at + 0.24, "thud", 0.7)
		k:snow(at + 0.24, o.c - out * (if flank then 4.6 else 2.4) + V3(0, 0.1, 0), 2, 0.8)
		Touch.sound(k, back + 0.3, "voice", 0.8, 0.9)
		k:cue(back + 0.62, "thud", 0.6)
		o.body.press(back + 0.62, back + 0.67, 0.14, 0.05)
		return back + 0.3
	end
	local jerks = {}
	function o.twitch(at: number)
		table.insert(jerks, at)
	end
	table.insert(o.body.layers, function(t: number): (CFrame, Vector3?)
		local cf, y = CFrame.identity, 1
		local jerk = 0
		for _, q in jerks do
			jerk += Kit.ring(t, q, 0.16, 24, 6)
		end
		for _, q in o.tips do
			local u, v = t - q[1], t - q[2]
			local a = 0
			if u > 0 and v < 0 then
				a = q[3] * (1 - exp(-13 * u) * cos(15 * u)) + 0.02 * sin(34 * u) * ease(u / 0.4) - abs(jerk)
			elseif v >= 0 and v < 0.3 then
				a = q[3] * (1 - (v / 0.3) ^ 2)
			elseif v >= 0.3 then
				a = -0.3 * sin(9.6 * (v - 0.3)) * exp(-2.4 * (v - 0.3))
			end
			if abs(a) > 1e-4 then
				-- переваливается через тот край, на который завалился
				local low = if flank then V3(-e * (if a > 0 then HALF else -HALF), 0, 0) else V3(0, 0, -e * (if a > 0 then 1.2 else -1.2))
				local turn = if flank then A(0, 0, e * a) else A(-e * a, 0, 0)
				cf = CF(low) * turn * CF(-low)
			end
		end
		for _, q in o.tall do
			local u = t - q[2]
			y *= 1 + (q[3] - 1) * (if u < 0 then ease((t - q[1]) / 0.3) else cos(18 * u) * exp(-6 * u))
		end
		return cf, if abs(y - 1) > 1e-4 then V3(1, y, 1) else nil
	end)
	return o
end

-- Перемахнуть и вернуться. times: сколько раз, чётное; rise: на сколько заборчик каждый раз выше.
local function over(k: any, o: any, t: number, times: number, rise: number): number?
	local b, d, f = k.body, k.dir, k.foot
	local fly = k.air
	local ahead = if fly then b.nose else -Touch.front(k, TOP + 0.4, 1.8)
	local side = if o.flank then HALF - 0.8 else 0 -- с торца летит над всей длиной
	local near = (o.c + o.out * (max(ahead, -f.front) + 1.5 + side)) * V3(1, 0, 1)
	local far = (o.c - o.out * (max(if fly then b.back else f.back, 0.55 * b.tail) + 1.6 + side)) * V3(1, 0, 1)
	if near.Magnitude / b.speed > 0.8 or not Acts.open(k, near, far, o.yaw) or not Acts.open(k, far, far, o.yaw + pi) then
		return nil
	end
	local shy = k.temper == "shy"
	local long = (far - near).Magnitude
	local ready = Acts.walk(k, t, near.X, near.Z, 1.2, 0.8, o.yaw)
	local size = 1
	local function pass(from: number, a: Vector3, z: Vector3, yaw: number, dir: Vector3, last: boolean): number
		k:look(from - 0.1, "", 0)
		local tall = TOP * size
		local go, down
		if fly then -- на спине: брюхом к небу, хвост проводит по жерди, как палкой по забору
			local thick = if k:has("back") and k:has("belly") then k:now("back").Y - k:now("belly").Y else 0.4 * k.h
			local mid = if k:has("belly") then k:now("belly").Y + thick / 2 else 0.5 * k.h
			local high = max(tall + 0.9 + 0.5 * thick - mid, 0.3 * k.h + 0.5 * b.w) + 0.14 * b.nose
			go, down = from, from + long / max(b.run, 15) + 0.15
			k:wait(from)
			local m = a:Lerp(z, 0.4)
			k:glide(from + 0.42 * (down - from), m.X, high, m.Z, yaw)
			k:glide(down, z.X, high * 0.95, z.Z, yaw)
			k:raw(function(now: number, own: { [string]: Vector3 })
				if now > go and now < down then
					own.Body = V3(0, 0, Acts.lap(d * ease(((now - go) / (down - go) - 0.08) / 0.84)))
				end
			end)
			k:pose(go - 0.1, go + 0.12, down - 0.2, down, { fold = 0.7, spread = -0.3, arms = -0.3, ears = -0.8, tail = -0.2 })
			for i = 0, 5 do
				Touch.sound(k, go + (down - go) * (0.55 + 0.06 * i), "peck", 0.8 + 0.09 * i, 0.5)
			end
		else
			local part = clamp(1 - (2 * f.half + 1.6 + 2 * side) / long, 0.3, 0.8) -- пока ноги над забором, дуга выше него
			local high = max((tall + 0.35 - 0.3 * k.len) / (1 - (1 - part) ^ 2), 2 + 0.05 * k.h)
			down = k:leap(from, z.X, z.Z, 0, high, yaw)
			go = down - sqrt(8 * high / Kit.G)
			k:pose(go, go + 0.14, down - 0.2, down - 0.05, { neck = 0.08, ears = -1.1, tail = 0.45, arms = -0.5, fold = 0.9, spread = -0.4, F = if #k.legs >= 4 then { 0.25, -0.55, -0.6 } else nil, B = { 0.3, 0.55, 0.7 } })
			k:cue(down, "thud", clamp(0.02 * b.mass + 0.35, 0.35, 0.9))
			k:snow(down, z + V3(0, 0.1, 0), 1.6, 0.5)
		end
		k:cue(go + 0.1, "gust", 0.4)
		if shy then -- скромному помогает: присел
			o.body.press(go - 0.05, go + 0.75 * (down - go), 0.4, 0.15)
		end
		o.rock(go + 0.8 * (down - go), dir, if o.flank then 0.06 else 0.16)
		if last then -- и сам подпрыгнул вслед: я тоже так могу
			local land = o.body.hop(down + 0.16, if k.joke then 3 else 1.5)
			Touch.sound(k, down + 0.16, "voice", 1.4, 0.6)
			k:cue(land, "thud", 0.45)
			if k.joke then
				o.tip(land, land + 0.4, 0.5)
			end
		end
		return down
	end
	k:pose(ready - 0.05, ready + 0.12, ready + 0.28, ready + 0.42, { lift = -0.08, neck = -0.1, ears = -0.4, tail = 0.6, slide = 0.04 })
	k:curve(ready, ready + 0.36, "shift", function(now: number): number
		return 0.03 * sin(26 * (now - ready)) * hill(now, ready, ready + 0.08, ready + 0.26, ready + 0.36)
	end)
	if shy then -- подбежал и передумал
		k:pose(ready + 0.3, ready + 0.38, ready + 0.5, ready + 0.7, { slide = 0.08, neck = 0.2, ears = -0.9, lift = -0.05 })
		ready += 0.4
	end
	local now = ready + 0.36
	for i = 1, times do
		local there = i % 2 == 1
		now = pass(now, if there then near else far, if there then far else near, if there then o.yaw else o.yaw + pi * d, if there then -o.out else o.out, i == times)
		if i < times then
			local yaw = if there then o.yaw + pi * d else o.yaw
			local at = if there then far else near
			k:pose(now - 0.02, now + 0.1, now + 0.2, now + 0.42, { lift = -0.06, neck = 0.16, ears = 0.8, jaw = -0.35 })
			if rise > 0 then -- заборчик тянется выше: а так?
				size += rise
				o.stretch(now + 0.15, 999, 1 + rise / (size - rise))
				Touch.sound(k, now + 0.2, "voice", 0.9 + 0.3 * i, 0.6)
			end
			if fly then
				k:glide(now + 0.45, at.X, 0.3 * k.h, at.Z, yaw)
				k:glide(now + 0.62, at.X, 0.25 * k.h, at.Z, yaw)
				now += 0.66
			else
				local back = k:leap(now + 0.12, at.X, at.Z, 0, 1 + 0.03 * k.h, yaw)
				k:cue(back, "thud", 0.35)
				now = back + 0.06
			end
		end
	end
	return now
end

-- Птица взлетела на жердь, прошлась через лапу на другую сторону, покрасовалась и спорхнула домой.
local function strut(k: any, o: any): any?
	local d, h = k.dir, k.h
	local side = k.thing:VectorToWorldSpace(V3(1, 0, 0)) * d
	local mid = o.c - o.out * 0.1
	local up = k.foot.mid
	local function rail(x: number, yaw: number): Vector3
		return mid + side * x - A(0, yaw, 0) * V3(0, 0, up)
	end
	local a, b = rail(-2, o.yaw), rail(2, o.yaw + pi * d)
	if not Acts.open(k, a, a, o.yaw) or not Acts.open(k, b, b, o.yaw + pi) then
		return nil
	end
	k.floor = function(x: number, z: number): number
		local q = k.thing:PointToObjectSpace(k.info.spot:PointToObjectSpace(V3(x, 0, z)))
		return if abs(q.X) < 4.9 and abs(q.Z) < 1.3 then RAIL else 0
	end
	k.dip = function(_: number, _: number, now: number): number
		local _, size = o.body.state(now)
		return max(0, RAIL * (1 - size.Y))
	end
	local t = k:notice(true)
	local function perch(at: number, dir: Vector3)
		k:cue(at, "peck", 0.7)
		o.rock(at, dir, 0.09)
		o.body.press(at, at + 0.05, 0.1, 0.04)
		-- ловит равновесие
		k:pose(at - 0.1, at + 0.06, at + 0.3, at + 0.6, { spread = 1.2, arms = 1, beat = 0.5, tail = 0.6 })
		k:curve(at, at + 0.8, "roll", function(now: number): number
			return 0.09 * sin(13 * (now - at)) * exp(-3.4 * (now - at))
		end)
	end
	local on = k:leap(t, a.X, a.Z, RAIL, 1.6 + 0.05 * h, o.yaw)
	perch(on, -o.out)
	k:look(on, "", 0)
	local walk = on + 0.65
	-- Через красную лапу с поворотом, лапа привстаёт под брюшко: дай пять.
	local cross = k:leap(walk, b.X, b.Z, RAIL, 1.7, o.yaw + pi * d)
	perch(cross, side)
	k:look(cross, "owner", 0.9)
	local due = cross + 0.55
	local stop = max(due + 0.7, k.full - 1.85)
	local n = max(1, floor((stop - due) / 0.6))
	local beat = (stop - due) / n
	for i = 0, n - 1 do -- топ лапой, крылья настежь, забор качается в такт
		local q = due + beat * i
		k:pose(q, q + 0.12, q + 0.3, q + beat, { spread = 1.5, arms = 0.9, neck = 0.22, chest = 0.12, tail = 0.8, ears = 0.8, jaw = -0.5, tilt = 0.24 * (if i % 2 == 0 then d else -d) })
		o.rock(q + 0.12, side * (if i % 2 == 0 then 1 else -1), 0.05)
		o.body.press(q + 0.12, q + 0.17, 0.06, 0.05)
		k:cue(q + 0.12, "peck", 0.4)
	end
	local down = k:leap(stop, 0, 0, 0, 1.2, o.yaw + pi * d)
	o.body.press(stop + k.body.sink, stop + k.body.sink + 0.05, 0.12, 0.1)
	o.rock(stop + k.body.sink, -o.out, 0.14)
	k:cue(down, "thud", 0.4)
	k:finish(down + 0.05)
	return Bow.done(k)
end

-- «Дай пять» красной лапе: тихо, громче, со всей силы. Забор летит на спину, лежит, дрожит, вскакивает и шлёпает в ответ.
local function five(k: any): any?
	local o = fence(k)
	local h, d = k.h, k.dir
	local by = o.c + o.out * (0.9 * k.body.nose + (if o.flank then 5 else 1))
	local loud = k.big and (k.s == "yeti_king" or k.s == "void_tarasque") -- одному не попасть, другому не поспеть
	if not Acts.near(k, by.X, by.Z, if k.big then 3.6 else 3) then
		if not k.big then
			return nil
		end
		loud = true
	end
	local tiptoe = if k.air and k.big then 1.55 else 1 -- парящий великан низко не нагнётся: забор тянется к нему на цыпочках
	if tiptoe > 1 then
		o.stretch(0.15, k.full - 1.3, tiptoe)
	end
	local goal = o.c + o.out * (if o.flank then 5 else 0.95) + V3(0, 2.3 * tiptoe, 0)
	local foot = #k.legs > 0 and not k.air and not k:has("trunk") and (k.big or k.kind == "hoof")
	local on = Acts.trio(k, goal, o.yaw, 3.3 * tiptoe, if foot then "paw" else nil, loud, function(i: number, at: number, power: number)
		k:cue(at, "peck", 0.4 + 0.4 * power)
		if loud then
			o.body.press(o.body.hop(at, 0.4 + 0.7 * power), at + 0.9, 0.1, 0.05)
		else
			Touch.burst(k, at, goal, "spark", math.round(3 + 7 * power), 1)
		end
		if i < 3 then
			o.rock(at, -o.out, if o.flank then 0.05 * i else 0.12 * i)
		end
	end, foot or k.air and k.big, k.air and k.big and k.full < 6.4)
	local up = o.tip(on, max(on + 0.95, k.full - 1.75), if o.flank then 0.5 else 1.25)
	-- Ой. Замер, вытянул шею, смотрит, живой ли.
	k:pose(on + 0.12, on + 0.2, on + 0.4, on + 0.65, { ears = 0.9, neck = 0.2, jaw = -0.45, flash = 0.6, arms = 0.6, spread = 0.8 })
	k:pose(on + 0.55, on + 0.8, up - 0.35, up - 0.2, { neck = -0.2, head = 0.1, tilt = 0.22 * d, ears = 0.3 })
	k:look(on + 0.1, "", 0)
	k:curve(on + 0.6, up - 0.2, "look", function(now: number): number
		return 0.2 * sin(6 * (now - on)) * hill(now, on + 0.6, on + 0.75, up - 0.35, up - 0.2)
	end)
	-- Тычет: эй. Лежачий дёргается.
	local n = floor((up - 0.5 - (on + 0.7)) / 0.7)
	for i = 1, n do
		local q = on + 0.7 * i + 0.25
		k:pose(q - 0.3, q - 0.05, q + 0.05, q + 0.3, { slide = -0.05, neck = -0.22, head = -0.12, pitch = -0.08, tail = 0.5, jaw = -0.3, arms = 0.5 })
		k:cue(q, "peck", 0.3)
		o.twitch(q)
	end
	-- Вскочил и шлёпнул: зверь отпрыгнул и замотал головой.
	Touch.sound(k, up + 0.08, "peck", 0.9, 1)
	Touch.burst(k, up + 0.1, o.c + o.out * 1.6 + V3(0, 2.6, 0), "spark", 12, 1.3)
	local down = Acts.startle(k, up - 0.12, 0.9)
	k:look(down, "thing", 0.95)
	k:finish(down + 0.1)
	return Bow.done(k)
end

-- Низкому заборчик поднимается шлагбаумом: прополз, развернулся, а обратно хлоп по хвосту.
local function gate(k: any): any?
	local o = fence(k)
	local b, d = k.body, k.dir
	local side = k.thing:VectorToWorldSpace(V3(1, 0, 0))
	local s = if (k.thing:PointToObjectSpace(Vector3.zero)).X > 0 then 1 else -1
	local lane = o.c + side * (2.6 * s)
	local near = (lane + o.out * (b.nose + 1.4)) * V3(1, 0, 1)
	local far = (lane - o.out * (max(b.back, 0.8 * b.tail) + 1.6)) * V3(1, 0, 1)
	local long = (far - near).Magnitude
	if near.Magnitude / b.speed > 0.7 or not Acts.open(k, near, far, o.yaw) or not Acts.open(k, far, far, o.yaw + pi) then
		return nil
	end
	local t = k:notice(true)
	local ready = Acts.walk(k, t, near.X, near.Z, 1.4, 0.7, o.yaw)
	local high = clamp(math.atan2(b.tall + 0.8, 2.6 + HALF - b.w - 0.4), 0.5, 1.45)
	local lifts = {}
	table.insert(o.body.layers, 1, function(now: number): CFrame
		local a = 0
		for _, q in lifts do
			local u = now - q[2]
			a += high * (if u < 0 then Kit.ease((now - q[1]) / 0.32) * (1 + 0.06 * sin(16 * (now - q[1])) * exp(-5 * max(0, now - q[1]))) elseif u < 0.24 then 1 - (u / 0.24) ^ 2 else 0.12 * abs(sin(13 * (u - 0.24))) * exp(-6 * (u - 0.24)))
		end
		return if a > 1e-4 then CF(-s * HALF, 0, 0) * A(0, 0, s * a) * CF(s * HALF, 0, 0) else CFrame.identity
	end)
	local function lift(a: number, z: number)
		table.insert(lifts, { a, z })
		Touch.sound(k, a, "voice", 1.3, 0.6)
		k:cue(z + 0.24, "thud", 0.6)
		k:snow(z + 0.24, o.c + side * s * HALF + V3(0, 0.1, 0), 1.2, 0.5)
	end
	-- Поклонился: пропусти.
	k:pose(ready - 0.1, ready + 0.1, ready + 0.25, ready + 0.45, { neck = -0.2, tilt = 0.3 * d, tail = 0.5, ears = 0.4 })
	local time = max(0.55, long / max(12, 0.85 * b.run))
	local go = ready + 0.35
	lift(ready + 0.12, go + time * 0.97)
	k:look(go, "", 0)
	k:wait(go)
	table.insert(k.stops, { go + time, far.X, far.Z, y = 0, yaw = o.yaw, how = "run" })
	k:pose(go, go + 0.15, go + time - 0.15, go + time, { lift = -0.05, neck = -0.12, ears = -0.7, tail = -0.2 })
	local turn = k:leap(go + time + 0.08, far.X, far.Z, 0, 1 + 0.03 * k.h, o.yaw + pi * d) -- хлоп за спиной: подскочил и обернулся
	k:pose(go + time + 0.05, go + time + 0.2, turn, turn + 0.3, { ears = 0.9, jaw = -0.4, flash = 0.5 })
	local back = turn + 0.3
	lift(turn + 0.05, back + time * 0.9)
	k:wait(back)
	table.insert(k.stops, { back + time, near.X, near.Z, y = 0, yaw = o.yaw + pi * d, how = "run" })
	k:pose(back, back + 0.15, back + time - 0.15, back + time, { lift = -0.05, neck = -0.12, ears = -0.7, tail = -0.2 })
	k:finish(back + time + 0.02)
	return Bow.done(k)
end

return {
	fence = Bow.hurry(function(k: any): any
		Acts.call(k, V3(0, 3.3, 0), "snow", 6, function(s: number, node: string): (CFrame?, Vector3?) -- ком снега на перекладину
			return A(0.03 * s, 0, 0), nil
		end, true)
		Acts.aloft(k)
		local o = fence(k)
		local kind = k.kind
		if (not o.flank or k.fan) and not k.big then
			if kind == "low" then
				local scene = gate(k)
				if scene then
					return scene
				end
			elseif kind == "bird" and #k.legs == 2 then
				local scene = strut(k, o)
				if scene then
					return scene
				end
			elseif kind ~= "heavy" and kind ~= "tent" and k.s ~= "yeti_king" then
				k.again = k.fan
				local times = if k.fan and not k.tight then 4 else 2
				local stop = over(k, o, k:notice(true), times, if not k.fan then 0 elseif k.tight then 0.3 else 0.18)
				if stop then
					if k.fan then -- круг почёта: свечой, рога к небу
						k:rear(stop + 0.15, stop + 0.55, stop + 1.15, 0.6)
						k:cue(stop + 1.15, "thud", 0.6)
						o.rock(stop + 1.15, -o.out, if o.flank then 0.05 else 0.12)
						stop += 1.2
					end
					k:finish(stop)
					return Bow.done(k)
				end
			end
		end
		return five(k)
	end),
}
