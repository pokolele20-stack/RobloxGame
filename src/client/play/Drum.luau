--!nonstrict
-- Прыг-барабан: кто помещается, прыгает на нём, остальные в него бьют. Шкура прогибается под тем, кто её давит, и бросает его обратно.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local CF, V3 = CFrame.new, Vector3.new
local pi, min, max, exp, sin = math.pi, math.min, math.max, math.exp, math.sin
local ease, hill = Kit.ease, Kit.hill
local TOP, ROOM = 2.45, 3.25 -- высота шкуры и сколько места лапам от середины

-- Шкура: узел Top едет вниз ровно на столько, на сколько прогнулась опора. Бочка сама сминается на треть этого и раздаётся вширь.
local SQUASH = 0.14
local function skin(k: any, sag: (number) -> number)
	k:toy("Top", function(t: number): (CFrame, Vector3?)
		return CF(0, -sag(t) * (1 - SQUASH * TOP), 0), nil
	end)
	k:toy("Body", function(t: number): (CFrame, Vector3?)
		local s = sag(t) * SQUASH
		return CFrame.identity, V3(1 + 0.6 * s, 1 - s, 1 + 0.6 * s)
	end)
end

-- Прыгает сам. Высоты по телу: заяц всё выше, слон один раз и тяжело.
local HIGH: { [string]: { number } } = { hop = { 1.8, 2.7, 3.6 }, paw = { 1.4, 2.4 }, hoof = { 1.1, 1.6, 2.2 }, heavy = { 1, 1.3 }, low = { 1.5, 2.4 }, hand = { 1.3, 2 }, bird = { 1.6, 2.8 } }
local function jumper(k: any, fit: number): any
	local c = k:at(0, 0, 0)
	local highs = HIGH[k.kind] or HIGH.paw
	local high, down0 = 1.7 + 0.11 * k.h, 1.2 + 0.09 * k.h
	local function fly(h: number): number
		return 2 * math.sqrt(2 * h / Kit.G)
	end
	local tail = fly(down0) + 2 * k.body.sink + fly(high) + 0.12 + 0.6 * k.body.set + 0.4 + pi * max(0.34, 0.8 / k.body.whirl) -- всё, кроме отскоков
	local t = max(0.3, min(k:notice(true), k.full - tail - fly(highs[1]) - fly(highs[2]) - 0.55))
	local mid = k.foot.mid
	k:pose(t - 0.1, t + 0.2, t + 0.2, t + 0.5, { tail = 0.4, ears = 0.4 })
	k:tuck(t + 0.1, t + k.body.sink, 999, 1000, fit)
	local on = k:leap(t, c.X, c.Z - mid, TOP, high, 0)
	if k.joke then -- шутка: шкура поддала так, что он сам не ждал
		highs = { highs[1], 7.5 }
	end
	local list, room = {}, k.full - on - (tail - fly(high) - k.body.sink)
	local n = 1
	while #list < 6 do -- высоты кончились, а время есть: ещё пара таких же
		local h = highs[n] or highs[#highs] * (if n % 2 == 0 then 0.72 else 1)
		local time = fly(h) + 0.25
		if n > 2 and room < time or k.joke and n > 2 then
			break
		end
		table.insert(list, h)
		room -= time
		n += 1
	end
	local away = k:away()
	local last = k:bounce(list, 0.85 + 0.01 * k.h, away)
	for i, q in k.hops do
		k:cue(q.at, "thud", 0.5 + 0.25 * i)
		if i < #k.hops then
			local a = q.at + q.press
			local time = 2 * q.up / Kit.G
			k:pose(a, a + time * 0.4, a + time * 0.6, a + time, { ears = 0.6, spread = 0.7, jaw = -0.25 })
			if k.joke and i == #k.hops - 1 then
				k:raw(function(now: number, out: { [string]: Vector3 })
					local on2 = hill(now, a + 0.1, a + 0.25, a + time - 0.3, a + time - 0.12)
					for _, l in k.rig.anim.b.legs do
						out[l.bones[1]] = V3(0.5 * sin(now * 17 + l.side * 1.3 + (if l.front then 0 else 2)) * on2, 0, 0)
					end
				end)
			end
		end
	end
	k.weight = 0.02 * k.h
	local off = last + 0.12 + k.body.sink
	k:look(on + 0.2, "", 0)
	local down = k:descend(off - k.body.sink, down0)
	k.closes[1][3], k.closes[1][4] = down - 0.3, down
	skin(k, function(t: number): number
		return k:sag(t)
	end)
	k:cue(down, "thud", 0.5)
	if k.s == "phoenix" then -- разворачивается у самой бочки: крылья прижаты, пока не повернулся
		local s = k:last()
		if s[3] > 1 and Kit.free(k.info, 0, s[3] + 4.5, s.yaw) then -- и садится дальше: длинный хвост на развороте мёл сквозь бочку
			s[3] += 4.5
		end
		k:pose(down - 0.3, down, down + 1.1, down + 1.4, { fold = 1, beat = -0.5, spread = -0.5 })
	end
	k:finish(down + k.body.set * 0.6)
	return Bow.done(k)
end

-- Барабанит: чем бьёт, когда и как сильно. Шкура отзывается на каждый удар.
type Hit = { at: number, tool: string, amp: number, x: number }
local function drummer(k: any): any
	local c = k:at(0, 0, 0)
	local edge = V3(0, TOP, c.Z + 2.6)
	local t = k:notice(true)
	local tools: { string }
	if k.kind == "tent" then
		tools = { "tentAL", "tentAR" }
	elseif k.kind == "hand" and k:has("armL") and k.s ~= "yeti_king" then
		tools = { "armL", "armR" }
	elseif k:has("trunk") then
		tools = { "trunk" }
	elseif k.kind == "bird" or k.air or k.two then
		tools = { "nose" }
	elseif k.s == "toxic_hydra" then
		tools = { "nose" }
	else
		tools = { "paw" }
	end
	if k.air and k.kind ~= "tent" and k:has("armL") then
		tools = { "armL", "armR" }
	elseif k.air and k.kind ~= "tent" and k:tip("chin").Y < k:tip("nose").Y then
		tools = { "chin" } -- пасть ниже носа: носом бил бы сквозь шкуру
	end
	local hits: { Hit } = {}
	local function sag(now: number): number
		local s = 0
		for _, q in hits do
			local u = now - q.at
			if u > 0 then
				s += q.amp * hill(u, 0, 0.09, 0.1, 0.26) - q.amp * 0.5 * exp(-6 * max(0, u - 0.18)) * sin(26 * max(0, u - 0.18))
			end
		end
		return s
	end
	local x, z = 0, 0
	if tools[1] == "paw" then
		z = c.Z + 4.95 - k.foot.toe
	else
		x, z = k:stand(tools[1], edge, 0)
		x = 0
		z = max(z, c.Z + 5 - k.foot.toe)
	end
	local ready
	if k.air then
		local tip = k:now(tools[1])
		k:wait(t - 0.2)
		-- Опускается сколько можно, не задев снег плавниками, остальное добирает поклоном и шеей.
		local need = tip.Y - TOP - 0.1 * k.h
		local down = math.clamp(need / max(1, -tip.Z), -0.1, 0.32)
		local drop = math.clamp(need + tip.Z * sin(down), -0.6 * k.h, k:room())
		ready = t + max(0.6, math.abs(drop) / 9)
		z = edge.Z - tip.Z * math.cos(down) - 0.3
		k:pose(t, ready, k.long - 1.3, k.long - 0.7, { pitch = -down })
		k:glide(ready, x, -drop, z)
	else
		ready = max(t, k:go(t - 0.2, x, z, 0, 0.9))
	end
	-- Ритм: раз, раз, раз-два-три. Каждый зверь держит свой темп: крупный медленнее.
	local beat = 0.3 + 0.012 * k.h
	local at = ready + 0.45
	local last = k.full - 1.45
	local plan = { 0, 2, 3, 4, 6, 7, 8, 9, 10 }
	for i, n in plan do
		local when = at + n * beat
		if when < last then
			table.insert(hits, { at = when, tool = tools[(i - 1) % #tools + 1], amp = (0.35 + 0.02 * k.h) * (if i % 4 == 0 then 1.5 else 1), x = 0 })
		end
	end
	if tools[1] == "paw" then
		local n = 0
		for i, q in hits do
			local side = if (i + (if k.dir > 0 then 0 else 1)) % 2 == 0 then 1 else -1
			local l = k:front(side)
			q.x = l.a.X * 0.6
			n += 1
		end
		hits = if #hits > 4 then { hits[1], hits[2], hits[4], table.unpack(hits, 6) } else hits
		local list = {}
		local was = -9
		for _, q in hits do -- лапе нужно время опуститься и подняться
			if q.at - was > 0.85 then
				table.insert(list, q)
				was = q.at
			end
		end
		hits = list
		for i, q in hits do
			local side = if (i + (if k.dir > 0 then 0 else 1)) % 2 == 0 then 1 else -1
			local l = k:front(side)
			q.x = l.a.X * 0.6
			k:press(side, q.at, q.at + 0.12, function(now: number): Vector3
				return V3(q.x, TOP - sag(now), edge.Z - 0.3)
			end)
			k:pose(q.at - 0.4, q.at - 0.1, q.at - 0.08, q.at + 0.04, { pitch = 0.07, neck = 0.12, slide = 0.02 })
			k:pose(q.at - 0.04, q.at + 0.05, q.at + 0.1, q.at + 0.45, { pitch = -0.04, neck = -0.18, lift = -0.015, ears = -0.4, tail = 0.2 })
		end
	else
		local deep = if k.s == "astral_leviathan" then 0.1 * k.h else 0 -- конец пасти ниже подбородка: бьёт им, а не топит его в бочке
		local width = if #tools > 1 then 1.2 else 0
		local by: { [string]: { Hit } } = {}
		for _, q in hits do
			local side = if string.sub(q.tool, -1) == "R" then 1 elseif string.sub(q.tool, -1) == "L" then -1 else 0
			q.x = side * width * (if string.find(q.tool, "B") then 1.6 else 1)
			by[q.tool] = by[q.tool] or {}
			table.insert(by[q.tool], q)
			if #tools == 1 then
				k:pose(q.at - beat * 0.9, q.at - 0.1, q.at - 0.08, q.at + 0.02, { neck = 0.2, slide = 0.02, pitch = 0.03 })
				k:pose(q.at - 0.05, q.at + 0.03, q.at + 0.06, q.at + 0.2, { neck = -0.12, pitch = -0.03, tail = 0.2 })
			else
				k:pose(q.at - 0.12, q.at, q.at + 0.05, q.at + 0.24, { roll = 0.05 * side, neck = -0.1, lift = -0.01 })
			end
		end
		local soft = k.kind == "tent" -- щупальца отходят поднятыми: отпустил бы сразу, прошли бы сквозь бочку
		for tool, list in by do
			local first, final = list[1].at, list[#list].at
			k:touch(tool, if k.air and #tools == 1 then min(first - 0.45, max(t, ready - 0.45)) else first - 0.45, first, final + (if soft then 0.3 else 0), final + (if soft then 1.35 else 0.45), function(now: number): Vector3
				local up, q = 0.24 * k.h, list[1]
				for _, one in list do
					local u = now - one.at
					if math.abs(u) < math.abs(now - q.at) then
						q = one
					end
				end
				local u = now - q.at
				local rise = if u < 0 then 1 - ease((u + 0.13) / 0.13) else ease((u - 0.1) / 0.2)
				return V3(q.x, TOP - sag(now) + up * min(1, rise) + deep, edge.Z)
			end, 0.9)
		end
	end
	skin(k, sag)
	local final = 0
	for i, q in hits do
		k:cue(q.at, "thud", 0.35 + q.amp * 0.5)
		final = q.at
	end
	if k.kind == "tent" then -- сперва всплывает, потом отходит: свисающие щупальца идут над бочкой
		local s = k:last()
		k:wait(final + 0.1)
		k:glide(final + 0.5, s[2], s.y + 0.12 * k.h, s[3] + 0.1 * k.h)
		k:finish(final + 0.5)
	else
		k:finish(final + 0.45)
	end
	return Bow.done(k)
end

-- Не влез. Проба: осторожно нажал, шкура просела и подбросила то, чем нажал. Удивился, замахнулся и ударил всем весом: шкура до дна, снег из-под краёв.
-- Проба и удар у каждого тела свои: лапы, лоб, хобот и нога, хвост, клюв и нога.
type Push = { at: number, press: number, amp: number, slow: boolean }
local WAY: { [string]: { string } } = { paw = { "paw", "slam" }, hand = { "paw", "slam" }, hoof = { "paw", "brow" }, heavy = { "nose", "stomp" }, low = { "nose", "slam" }, bird = { "nose", "stomp" }, hop = { "paw", "stomp" } }
local OWN: { [string]: { string } } = { candy_baku = { "nose", "slam" }, toxic_hydra = { "paw", "slam" }, void_tarasque = { "paw", "slam" }, grove_tortoise = { "nose", "stomp" }, lava_babirusa = { "nose", "slam" } }
local function giant(k: any): any
	local c = k:at(0, 0, 0)
	local way = OWN[k.s] or WAY[k.kind] or WAY.paw
	local list: { Push } = {}
	local function sag(now: number): number
		local s = 0
		for _, q in list do
			local u = now - q.at - 0.03 -- удар доходит на два кадра позже замысла
			if u > 0 then
				if u < q.press then
					s += q.amp * (if q.slow then ease(u / q.press) else sin(pi / 2 * min(1, u / (q.press * 0.6))))
				else
					local v = u - q.press
					s += q.amp * math.cos(27 * v) * exp(-6.5 * v)
				end
			end
		end
		return s
	end
	-- Где лежит то, чем нажал: едет вместе со шкурой, потом она его подбрасывает. pop: на сколько.
	local function under(x: number, z: number, q: Push, pop: number): (number) -> Vector3
		return function(now: number): Vector3
			local v = now - q.at - q.press - 0.05
			return V3(x, TOP - sag(min(now, q.at + q.press + 0.05)) + (if v > 0 then pop * sin(pi / 2 * min(1, v / 0.2)) else 0), z)
		end
	end
	local near = c.Z + 2.4
	local stand = c.Z + 4.95 - k.foot.toe
	local t = k:notice(true)
	local first, last = way[1], way[2]
	local x, z = 0, stand
	if first ~= "paw" then
		x, z = k:stand(first, V3(0, TOP, near), 0)
		x, z = 0, max(z, stand)
	end
	t = max(t, k:go(t - 0.15, x, z, 0, 1.1))
	local big = 0.35 + 0.004 * k.h -- крупный медленнее

	-- Сколько всё займёт. Времени мало: короче удивление и отдача, совсем мало: бьёт без пробы.
	local wind = 0.72 + 0.006 * k.h
	local back = max(0.8, V3(x, 0, z).Magnitude / (k.body.speed * 0.6) * 1.25) + (if last == "tail" then 2.4 else 0)
	local spare = k.long - t - (big + 0.57 + 0.62 + wind + 0.21 + 0.5 + back)
	local pause = 0.62 + max(-0.27, min(0, spare))
	local rest = 0.5 + max(-0.35, min(0, spare + 0.27))
	local quick = spare < -0.62 - 0.1

	-- Проба.
	local probe: Push = { at = t + big + 0.1, press = 0.42, amp = 0.75, slow = true }
	if quick then
		k:pose(t - 0.1, t + 0.2, t + 0.25, t + 0.5, { neck = -0.12, tilt = 0.2 * k.dir, ears = 0.3 })
		t += if k.kind == "heavy" then 0.45 else 0.25 -- тяжёлый сперва доставит задние ноги
	else
	table.insert(list, probe)
	local free = probe.at + probe.press + 0.05
	k:pose(t - 0.1, t + 0.25, probe.at, probe.at + 0.2, { neck = -0.1, tilt = 0.2 * k.dir, ears = 0.3 })
	if first == "paw" then
		local l = k:front(k.dir)
		local px = l.a.X * 0.55
		local at = under(px, near, probe, 0.5 * k.len)
		k:paw(l, probe.at - big, free + 0.62, { { probe.at - 0.1, function(): Vector3
			return V3(px, TOP + 0.3 * k.len, near + 0.05 * k.len)
		end, -0.3 }, { probe.at, at, 0 }, { free, at, 0 }, { free + 0.2, at, -0.7 } })
	else
		k:touch(first, probe.at - big, probe.at, free + 0.2, free + 0.5, under(0, near, probe, 0.3 * k.h), 0.9)
	end
	k:cue(probe.at + probe.press, "thud", 0.35)
	-- Удивился: отпрянул, голова вверх, уши торчком.
	k:look(free, "", 0)
	k:look(free + 0.3, "thing", 0.95)
	k:pose(free - 0.03, free + 0.16, free + 0.34, free + 0.75, { neck = 0.34, head = 0.1, pitch = 0.07, slide = 0.05, ears = 0.9, jaw = -0.4, tail = 0.4, lift = 0.02 })
	t = free + pause
	end

	-- Удар всем весом.
	if last == "tail" then -- бьёт хвостом: поворачивается к барабану задом
		local tail, reach = k:tip("tail"), 0
		for _, name in k:chain("tail") do
			reach = max(reach, (k.rig.nodes[k.rig.index[name]].home - tail).Magnitude)
		end
		z = max(c.Z + 4.9 + k.foot.back, near + tail.Z - 0.12 * reach)
		t = k:spin(t, 0, z, pi * 0.97 * k.dir)
		k:look(t - 0.8, "", 0)
	end
	local blow: Push = { at = t + wind, press = 0.16, amp = 1.45, slow = false }
	table.insert(list, blow)
	local up = blow.at + blow.press + 0.05
	local own: { [any]: boolean } = {}
	local function legs(both: boolean, high: number)
		for _, side in if both then { -1, 1 } else { -k.dir } do
			local l = k:front(side)
			local px = l.a.X * 0.55
			local at = under(px, near, blow, 0.4 * k.len)
			own[l] = true
			k:paw(l, t, up + 0.6, { { blow.at - 0.15, function(): Vector3
				return V3(px, TOP + high, near + 0.8 * k.len)
			end, -0.9 }, { blow.at, at, 0, hit = true }, { up, at, 0 }, { up + 0.18, at, -0.6 } })
		end
	end
	if last == "slam" then
		legs(true, 1.7 * k.len)
		k:rear(t, blow.at - 0.3, blow.at, 0.66, own)
		k:pose(t + 0.1, blow.at - 0.22, blow.at - 0.15, blow.at, { neck = -0.05, head = -0.12, ears = -0.5, jaw = -0.5 })
	elseif last == "stomp" then
		legs(false, 1.5 * k.len)
		k:rear(t, blow.at - 0.3, blow.at, if #k.legs > 2 then 0.5 else 0.12, own)
		k:pose(t, blow.at - 0.22, blow.at - 0.15, blow.at, { neck = 0.2, ears = 0.6, roll = -0.06 * k.dir, jaw = -0.3 })
	elseif last == "brow" then
		k:rear(t, blow.at - 0.3, blow.at - 0.03, 0.45)
		k:pose(t, blow.at - 0.24, blow.at - 0.16, blow.at - 0.01, { slide = 0.05, neck = 0.3, ears = -0.7 })
		k:touch("brow", blow.at - 0.16, blow.at, up + 0.18, up + 0.45, under(0, near, blow, 0.2 * k.h), 0.9)
	else
		k:touch("tail", t - 0.1, t + 0.25, up + 0.2, up + 0.6, function(now: number): Vector3
			local u = (blow.at - now) / 0.26 -- хвост висит в замахе и падает
			return if u > 0 then V3(0, TOP + 0.42 * k.h * min(1, u) ^ 0.6, near + 0.5 * min(1, u)) else under(0, near, blow, 0.3 * k.h)(now)
		end, 0.9)
		k:pose(t, blow.at - 0.2, blow.at - 0.12, blow.at, { pitch = -0.08, neck = -0.1, tail = 0.8, shut = 1 })
	end
	k:pose(blow.at - 0.04, blow.at + 0.05, up, up + 0.16, { pitch = if last == "tail" then 0.08 else -0.11, neck = -0.2, lift = -0.035, ears = 0.3, shut = 1, beat = -0.6 })
	k:pose(up, up + 0.16, up + 0.25, up + 0.7, { pitch = if last == "tail" then -0.05 else 0.1, neck = 0.24, lift = 0.02, ears = 0.8, jaw = -0.45, tail = 0.5 }) -- шкура бросила обратно
	k:cue(blow.at, "thud", 1.7)
	k:snow(blow.at, V3(c.X, 0, c.Z), 4.6, 1.5)
	skin(k, sag)
	if k:has("trunk") then -- хобот отстаёт от удара, качается и взлетает: протрубил, это и есть конец
		local call = up + 0.42
		Acts.trumpet(k, call, up)
		rest = max(rest, 0.42 + 0.72)
	end
	k:finish(up + rest)
	return Bow.done(k)
end

-- Барабан подскочил от удара: летит по одной дуге, шкура с ним. high: насколько.
local function jolt(k: any, sag: (number) -> number, at: number, high: number)
	local time = 2 * math.sqrt(2 * high / Kit.G)
	local function up(t: number): number
		local u = (t - at) / time
		return if u > 0 and u < 1 then 4 * high * u * (1 - u) elseif u >= 1 and u < 1.8 then 0.18 * high * sin(pi * (u - 1) / 0.8) else 0
	end
	k:toy("Top", function(t: number): (CFrame, Vector3?)
		return CF(0, -sag(t) * (1 - SQUASH * TOP), 0), nil -- шкура сидит на бочке: подскок она берёт от неё
	end)
	k:toy("Body", function(t: number): (CFrame, Vector3?)
		local s = sag(t) * SQUASH
		return CF(0, up(t), 0), V3(1 + 0.6 * s, 1 - s, 1 + 0.6 * s)
	end)
end

-- Выросший мамонт. Обнюхал и бьёт хоботом три раза, каждый раз сильнее. Барабан плющит на треть и подбрасывает, с третьего он взлетает выше бивней: мамонт отдёрнул хобот и трубит.
local function trunks(k: any): any
	local c = k:at(0, 0, 0)
	local near = c.Z + 1.2
	local t = k:notice(true) * 0.6
	local _, z = k:stand("trunk", V3(0, TOP, c.Z + 2.2), 0)
	z = max(z, c.Z + 4.95 - k.foot.toe)
	t = max(t, k:go(t - 0.1, 0, z, 0, 1.35))
	local thick = 0.02 * k.h
	k:touch("trunk", t - 0.4, t, t + 0.1, t + 0.46, function(now: number): Vector3
		local e = ease((now - t - 0.1) / 0.26)
		return V3(0, TOP + thick + 5 * e + 6 * ease((t - now) / 0.3), near) -- опускает сверху: подходя, не задевает обечайку
	end, 0.9)
	k:pose(t - 0.35, t - 0.05, t + 0.1, t + 0.35, { neck = -0.06, tilt = 0.18 * k.dir, ears = 0.4 })
	k:look(t - 0.4, "thing", 0.5) -- вполглаза: опустит голову ниже, и бивни уйдут в снег
	t += 0.2
	local PRESS = 0.1
	local hits = { { t + 0.55, 0.28, 0.5, 0.8 }, { t + 1.17, 0.33, 1.4, 1 }, { t + 2.05, 0.38, 4.6, 1.2 } } -- когда, насколько сплющило, как высоко подлетел, замах
	local last = hits[3][1]
	local function fly(high: number): number
		return 2 * math.sqrt(2 * high / Kit.G)
	end
	local call = last + PRESS + fly(hits[3][3]) + 0.12
	local function flat(now: number): number -- насколько сплющен
		local s = 0
		for _, q in hits do
			local u = now - q[1]
			if u > 0 then
				s += q[2] * hill(u, 0, PRESS, PRESS + 0.01, PRESS + 0.1)
				local v = u - PRESS - fly(q[3]) -- сел обратно
				if v > 0 then
					s += (0.05 + 0.04 * q[3]) * exp(-7 * v) * sin(24 * v)
				end
			end
		end
		return s
	end
	local function up(now: number): number
		for _, q in hits do
			local u = (now - q[1] - PRESS) / fly(q[3])
			if u > 0 and u < 1 then
				return 4 * q[3] * u * (1 - u)
			end
		end
		return 0
	end
	local function turn(now: number): CFrame -- в полёте накренился
		local u = (now - last - PRESS) / fly(hits[3][3])
		return if u > 0 and u < 1 then CFrame.Angles(0.3 * sin(pi * u) * k.dir, 0, 0.22 * sin(pi * u)) else CFrame.identity
	end
	k:toy("Top", function(now: number): (CFrame, Vector3?)
		return CF(0, -0.9 * flat(now), 0), nil -- шкура сидит на бочке и летит вместе с ней сама
	end)
	k:toy("Body", function(now: number): (CFrame, Vector3?)
		local s = flat(now)
		return CF(0, up(now), 0) * turn(now), V3(1 + 0.5 * s, 1 - s, 1 + 0.5 * s)
	end)
	k:raw(function(now: number, out: { [string]: Vector3 }) -- хобот взлетает перед каждым ударом, кончик отстаёт
		for i = 1, 5 do
			local late, a = 0.02 * i, 0
			for n, q in hits do
				local from = if n == 1 then t - 0.05 else hits[n - 1][1] + PRESS
				a += 1.35 * q[4] * hill(now, from + 0.5 * late, min(from + 0.2, q[1] - 0.3) + late, q[1] - 0.2 + 0.5 * late, q[1] - 0.06 + 0.5 * late) -- мягкий хобот догоняет замах на четверть секунды позже
			end
			a += 1.5 * hill(now, last + 0.12, last + 0.2, call + 0.5, call + 0.85) -- отдёрнул и так, задрав, трубит
			a = max(a, 1.1 * hill(now, t - 1, t - 0.6, last + 0.3, last + 0.6)) -- между ударами не роняет: снизу он прошёл бы сквозь бочку
			out[`Trunk{i}`] = (out[`Trunk{i}`] or V3()) + V3(a * (if i == 1 then 0.95 else 0.42), 0, 0)
		end
	end)
	for n, q in hits do
		local at, w = q[1], q[4]
		k:touch("trunk", at - 0.14, at, at + PRESS, at + PRESS + (if n == 3 then 0.7 else 0.34), function(now: number): Vector3 -- отнимает вверх, а не сквозь бочку. С третьего она сама его подкидывает
			local e = ease((now - at - PRESS) / 0.24)
			return V3(0, TOP + thick - flat(min(now, at + PRESS)) * (TOP + 0.9) + 5 * e + (if n == 3 then up(now) else 0), near + (if n == 3 then 2 * e else 0))
		end, 0.9)
		k:pose(at - 0.5, at - 0.2, at - 0.15, at, { neck = 0.16 * w, ears = 0.6 * w, tail = 0.4, roll = -0.03 * w * k.dir })
		k:pose(at - 0.06, at + 0.05, at + 0.12, at + 0.36, { neck = 0.42, ears = -0.5 * w, shut = if n == 3 then 1 else 0 })
		k:cue(at, "thud", 0.7 + 0.45 * n)
		k:cue(at + PRESS + fly(q[3]), "thud", 0.25 * n)
		k:snow(at, V3(c.X, 0, c.Z), 4.6, 0.5 * n)
	end
	k:rear(last - 0.72, last - 0.28, last - 0.03, 0.26)
	k:pose(last - 0.95, last - 0.68, last - 0.2, last, { slide = 0.08 }) -- вес уходит на задние раньше, чем оторвались передние
	k:look(last + 0.1, "thing", 0.6)
	k:pose(last + 0.12, last + 0.3, last + 0.42, last + 0.7, { neck = 0.3, head = 0.1, ears = 1, jaw = -0.5, tail = 0.6 })
	k:look(call - 0.05, "owner", 0.6)
	k:pose(call + 0.45, call + 0.75, call + 1.3, call + 1.9, { neck = 0.22 })
	Acts.trumpet(k, call, last - 9)
	k:finish(call + 0.72)
	return Bow.done(k)
end

-- Мелкий мамонт. Запрыгнул и марширует по кругу: качается всем телом, шкура проседает под той ногой, на которую ступил, хобот и бивни в такт.
local function march(k: any, fit: number): any
	local c = k:at(0, 0, 0)
	local mid = k.foot.mid
	local down0 = 1.2 + 0.09 * k.h
	local t = max(0.3, k:notice(true) * 0.6)
	k:tuck(t + 0.1, t + k.body.sink, 999, 1000, fit)
	local on = k:leap(t, c.X, c.Z - mid, TOP, 1.7 + 0.11 * k.h, 0)
	k:cue(on, "thud", 1)
	k:look(on, "", 0)
	local yaw = k:away()
	local BEAT = 0.4
	local rest = k.body.sink + 2 * math.sqrt(2 * down0 / Kit.G) + 0.6 * k.body.set + 0.5 + pi * max(0.34, 0.8 / k.body.whirl)
	local from = on + 0.28
	local n = math.clamp(math.floor((k.full - rest - from) / BEAT), 4, 7)
	local to = from + n * BEAT
	k:wait(from)
	k:spin(from, c.X + mid * sin(yaw + pi), c.Z + mid * math.cos(yaw + pi), yaw)
	local s = k:last()
	s[1] = max(s[1], to - 0.15)
	to = s[1] + 0.1
	local function step(now: number): (number, number) -- насколько просела, и на какой бок (справа +)
		local a, b = 0, 0
		for i = 0, n - 1 do
			local u = now - from - i * BEAT
			local w = (0.5 + 0.05 * i) * hill(u, 0.02, 0.15, 0.2, 0.46)
			a += w
			b += if i % 2 == 0 then w * k.dir else -w * k.dir
		end
		return a, b
	end
	local WIDE = 3.4
	k.dip = function(x: number, z: number, now: number): number
		local a, b = step(now)
		local q = k.info.spot:Inverse() * V3(x, 0, z) - V3(c.X, 0, c.Z)
		local right = k.base(now).at.RightVector
		return k:sag(now) + a + b * math.clamp((q.X * right.X + q.Z * right.Z) / WIDE, -1, 1)
	end
	k:toy("Top", function(now: number): (CFrame, Vector3?)
		local a, b = step(now)
		local ahead = k.thing.Rotation:Inverse() * k.base(now).at.LookVector
		return CF(0, -k:sag(now) * (1 - SQUASH * TOP) - a * (1 - SQUASH * TOP), 0) * CFrame.fromAxisAngle(ahead, 0.55 * b / WIDE), nil
	end)
	k:toy("Body", function(now: number): (CFrame, Vector3?)
		local q = (k:sag(now) + (step(now))) * SQUASH
		local _, b = step(now)
		local ahead = k.thing.Rotation:Inverse() * k.base(now).at.LookVector
		return CFrame.fromAxisAngle(ahead, 0.45 * b / WIDE), V3(1 + 0.6 * q, 1 - q, 1 + 0.6 * q)
	end)
	local function sway(now: number, late: number): number
		local u = (now - late - from) / BEAT
		return if u > 0 and u < n then sin(pi * u) * k.dir * min(1, u * 2, (n - u) * 2) else 0
	end
	k:curve(from, to, "roll", function(now: number): number
		return -0.2 * sway(now, 0)
	end)
	k:curve(from, to, "shift", function(now: number): number
		return 0.05 * sway(now, 0)
	end)
	k:curve(from, to, "tilt", function(now: number): number
		return 0.2 * sway(now, 0.08)
	end)
	k:curve(from, to, "look", function(now: number): number
		return -0.22 * sway(now, 0.06)
	end)
	k:raw(function(now: number, out: { [string]: Vector3 })
		for i = 1, 5 do
			out[`Trunk{i}`] = (out[`Trunk{i}`] or V3()) + V3(0.12 * hill(now, from, from + 0.3, to - 0.3, to), 0, 0.2 * sway(now, 0.08 + 0.05 * i))
		end
	end)
	for i = 0, n - 1 do
		k:cue(from + i * BEAT + 0.1, "thud", 0.6 + 0.08 * i)
		k:pose(from + i * BEAT, from + i * BEAT + 0.14, from + i * BEAT + 0.2, from + i * BEAT + 0.4, { lift = -0.02, ears = if i % 2 == 0 then 0.6 else -0.3, tail = 0.3 })
	end
	k.weight = 0.02 * k.h
	local down = k:descend(to, down0)
	k.closes[1][3], k.closes[1][4] = down - 0.3, down
	k:cue(down, "thud", 0.7)
	k:finish(down + k.body.set * 0.6)
	return Bow.done(k)
end

-- Йети. Постучал костяшкой, наклонил голову и слушает. Понравилось: поднялся, кулак ушёл далеко вбок, широкий замах через верх и удар.
-- Барабан подпрыгнул, йети отдёрнул руку к груди, трясёт пальцами и опять слушает.
local function fist(k: any): any
	local c = k:at(0, 0, 0)
	local side = k.dir
	local l = k:front(side)
	local arm = math.abs(l.a.X)
	local hits: { { number } } = {}
	local function sag(now: number): number
		local s = 0
		for _, q in hits do
			local u = now - q[1] - 0.04
			if u > 0 then
				s += if u < 0.12 then q[2] * sin(pi / 2 * u / 0.12) else q[2] * math.cos(27 * (u - 0.12)) * exp(-6.5 * (u - 0.12))
			end
		end
		return s
	end
	local t = k:notice(true)
	-- Встаёт так, чтобы барабан был перед плечом: удар видно сбоку и спереди, туловище его не закрывает.
	local x, z = -side * arm * 0.4, c.Z + 0.6 + 0.6 * k.h -- столько достаёт рука от плеча
	t = max(t, k:go(t - 0.15, x, z, 0, 1.4))
	local spot = V3(0, 0, c.Z + 0.6)
	local function skinAt(now: number): Vector3
		return V3(0, TOP - sag(now), spot.Z)
	end
	-- Проба костяшкой.
	local back = max(0.6, V3(x, 0, z).Magnitude / (k.body.speed * 0.6) * 1.25)
	local spare = k.long - t - (0.98 + 0.12 + 1.15 + back) - 0.85
	if spare > 0 then
		local tap = t + 0.62
		table.insert(hits, { tap, 0.35 })
		k:press(side, tap, tap + 0.1, skinAt, 0.3 * k.len, 0.45)
		k:cue(tap, "thud", 0.4)
		k:look(tap - 0.3, "thing", 0.95)
		k:pose(tap + 0.05, tap + 0.3, tap + 0.62, tap + 0.95, { tilt = 0.42 * side, neck = -0.16, look = 0.2 * side }) -- ухом к барабану
		t = tap + 0.85
	end
	local wind = 0.98
	local blow = t + wind
	table.insert(hits, { blow, 1.5 })
	local up = blow + 0.12
	local reach = k.h * 0.62
	-- Рука идёт сама от плеча: кулак далеко вбок, оттуда широкой дугой через верх, после удара к груди.
	local keys: { { any } } = {
		{ t + 0.1, V3(side * (arm + 0.15 * k.h), 0.25 * k.h, z - 0.3 * k.h) },
		{ t + 0.45, V3(side * (arm + reach), 0.66 * k.h, z - 0.02 * k.h) },
		{ t + 0.68, V3(side * (arm + reach * 0.95), 1.02 * k.h, z + 0.05 * k.h) },
		{ blow - 0.12, V3(side * (arm * 0.6 + reach * 0.3), 1.22 * k.h, z - 0.4 * k.h) },
		{ blow, skinAt }, { up + 0.02, skinAt },
		{ up + 0.24, V3(side * (arm + 0.3 * k.h), 0.85 * k.h, z - 0.38 * k.h) },
		{ up + 0.5, V3(side * (arm + 0.12 * k.h), 0.74 * k.h, z - 0.42 * k.h) },
		{ up + 0.85, V3(side * (arm + 0.1 * k.h), 0.66 * k.h, z - 0.42 * k.h) },
	}
	k:swing(if side > 0 then "armR" else "armL", l, t, up + 1.2, keys)
	k:curve(up + 0.4, up + 1, "roll", function(now: number): number -- трясёт рукой
		return 0.03 * sin((now - up) * 34) * hill(now, up + 0.4, up + 0.5, up + 0.75, up + 1)
	end)
	k:rear(t, t + 0.55, blow, 0.5, { [l] = true })
	k:pose(t, t + 0.45, blow - 0.2, blow, { roll = 0.1 * side, chestY = -0.35 * side, look = 0.25 * side, jaw = -0.4, ears = 0.4 })
	k:pose(blow - 0.16, blow + 0.02, up, up + 0.22, { pitch = -0.05, chestY = 0.28 * side, neck = -0.16, lift = 0, shut = 1 })
	k:pose(up, up + 0.16, up + 0.3, up + 0.6, { pitch = 0.1, neck = 0.3, slide = 0.05, jaw = -0.7, ears = 0.8 })
	k:pose(up + 0.45, up + 0.7, up + 1.05, up + 1.35, { tilt = -0.4 * side, neck = -0.05 })
	k:look(up + 0.1, "thing", 0.95)
	k:cue(blow, "thud", 1.9)
	k:snow(blow, V3(c.X, 0, c.Z), 4.6, 1.7)
	jolt(k, sag, up, 1.6)
	k:finish(up + (if spare < -0.85 then 0.75 else 1.15))
	return Bow.done(k)
end

-- Гидра. Головы бьют по очереди, как палочки: левая, правая, средняя. Между ударами корпус опускается. В конце поднялась и ударила всеми тремя.
local function heads(k: any): any
	local c = k:at(0, 0, 0)
	local names = if k.dir > 0 then { "noseBL", "noseBR", "nose" } else { "noseBR", "noseBL", "nose" }
	local wide = { noseBL = -1.9, noseBR = 1.9, nose = 0 }
	local hits: { { any } } = {}
	local function sag(now: number): number
		local s = 0
		for _, q in hits do
			local u = now - q[1]
			if u > 0 then
				s += if u < 0.1 then q[3] * sin(pi / 2 * u / 0.1) else q[3] * math.cos(27 * (u - 0.1)) * exp(-7 * (u - 0.1))
			end
		end
		return s
	end
	local t = k:notice(true)
	local _, z = k:stand("nose", V3(0, TOP, c.Z + 2), 0)
	z = max(z, c.Z + 4.95 - k.foot.toe)
	t = max(t, k:go(t - 0.15, 0, z, 0, 1.1))
	local beat = 0.4 + 0.004 * k.h
	local at = t + 0.6
	local final = k.long - 1.55
	local n = 0
	while at + n * beat < final - 1 and n < 9 do
		table.insert(hits, { at + n * beat, names[n % 3 + 1], 0.4 })
		n += 1
	end
	final = min(final, at + n * beat + 0.55)
	for _, name in names do
		table.insert(hits, { final, name, 0.55 })
	end
	for _, name in names do
		local list = {}
		for _, q in hits do
			if q[2] == name then
				table.insert(list, q[1])
			end
		end
		k:touch(name, list[1] - 0.5, list[1], final + 0.1, final + 0.5, function(now: number): Vector3
			local near = list[1]
			for _, one in list do
				if math.abs(now - one) < math.abs(now - near) then
					near = one
				end
			end
			local u = now - near
			local big = if near == final then 1.2 else 1
			local rise = if u < 0 then 1 - ease((u + 0.14) / 0.14) else ease((u - 0.08) / 0.26)
			return V3(wide[name] * (1 + 0.5 * rise), TOP - sag(now) + 0.42 * k.h * big * rise, c.Z + 2 + 0.05 * k.h * rise)
		end, 0.95)
	end
	for i = 1, n do
		local q = hits[i]
		local side = wide[q[2] :: string] / 1.9
		k:pose(q[1] - 0.26, q[1] - 0.1, q[1] - 0.08, q[1] + 0.02, { pitch = 0.07, lift = 0.012 })
		k:pose(q[1] - 0.08, q[1] + 0.03, q[1] + 0.08, q[1] + 0.3, { pitch = -0.09, lift = -0.03, roll = 0.06 * side, tail = 0.35 })
		k:cue(q[1], "thud", 0.55)
	end
	k:rear(final - 0.62, final - 0.22, final, 0.36)
	k:pose(final - 0.04, final + 0.05, final + 0.12, final + 0.32, { pitch = -0.13, lift = -0.05 })
	k:pose(final + 0.12, final + 0.3, final + 0.42, final + 0.85, { pitch = 0.1, slide = 0.04, tail = 0.5 })
	k:raw(function(now: number, out: { [string]: Vector3 }) -- переглянулись
		local u = hill(now, final + 0.35, final + 0.6, final + 1, final + 1.35)
		out.NeckBL = V3(0, -0.4 * u, 0)
		out.NeckBR = V3(0, 0.4 * u, 0)
		out.HeadBL = V3(0, -0.45 * u, 0.2 * u)
		out.HeadBR = V3(0, 0.45 * u, -0.2 * u)
	end)
	k:cue(final, "thud", 1.7)
	k:snow(final, V3(c.X, 0, c.Z), 4.6, 1.4)
	jolt(k, sag, final + 0.1, 0.7)
	k:finish(final + 0.65)
	return Bow.done(k)
end

-- Любимец: черепаха. Влезла по одной ноге, постояла, подумала, присела, подпрыгнула на полстада, а шкура ещё долго её качает.
local function tortoise(k: any, fit: number): any
	local c = k:at(0, 0, 0)
	local t = 0.35
	k:look(0, "thing", 0.95)
	k:pose(0.02, 0.2, 0.35, 0.6, { neck = 0.14, ears = 0.4 })
	k:tuck(t, t + 1.4, 900, 901, fit)
	k.weight = 0.75
	local on = k:climb(t, c.X, c.Z - k.foot.mid, TOP, 0, 2.1)
	local s = k:last()
	table.insert(k.hops, { at = on, press = 9, down = 0, up = 0, x = s[2], z = s[3], y = TOP, yaw = 0, stand = true })
	k:look(on, "", 0)
	k:pose(on, on + 0.25, on + 0.4, on + 0.6, { look = 0.5, tilt = 0.15 }) -- оглядел всех
	k:pose(on + 0.4, on + 0.65, on + 0.8, on + 1.05, { look = -0.5, tilt = -0.15 })
	local up = on + 0.95
	k:pose(up - 0.1, up + 0.3, up + 0.36, up + 0.46, { neck = -0.2, shut = 1, lift = -0.05 })
	k.hops[1].press = up + 0.5 - k.hops[1].at
	k.hops[1].up = math.sqrt(2 * Kit.G * 0.5)
	k:wait(up + 0.5)
	local air = 2 * k.hops[1].up / Kit.G
	table.insert(k.stops, { up + 0.5 + air, s[2], s[3], how = "leap", high = 0.5, y = TOP, yaw = 0, sink = 0.45, set = 0.4, flat = { 1, 1 } })
	local down = up + 0.5 + air
	table.insert(k.hops, { at = down, press = 9, down = k.hops[1].up * 1.6, up = 0, x = s[2], z = s[3], y = TOP, yaw = 0 })
	k:cue(down, "thud", 1.2)
	k:look(down + 0.2, "owner", 0.9)
	k:pose(down + 0.1, down + 0.35, down + 0.9, down + 1.3, { neck = 0.22, head = 0.08, jaw = -0.35, ears = 0.6, tail = 0.5 })
	local off = max(down + 1.2, k.long - 2.6)
	local sway = down + 0.75
	if off - sway > 0.5 then -- понравилось: пританцовывает панцирем, пока смотрят
		k:curve(sway, off, "roll", function(now: number): number
			return 0.07 * sin(2 * pi * (now - sway) / 0.8) * min(1, (now - sway) * 4, (off - now) * 4)
		end)
		k:curve(sway, off, "neck", function(now: number): number
			return 0.16 * sin(4 * pi * (now - sway) / 0.8) * min(1, (now - sway) * 4, (off - now) * 4)
		end)
		for i = 1, math.floor((off - sway) / 0.4) do
			k:cue(sway + i * 0.4 - 0.2, "thud", 0.35)
		end
	end
	k.settle = off
	k:look(off, "", 0)
	local low = k:climb(off, 0, 0, 0, 0, 1.6)
	k.closes[1][3], k.closes[1][4] = off + 0.2, low
	skin(k, function(now: number): number
		return k:sag(now)
	end)
	k:finish(low)
	return Bow.done(k)
end

-- Парящий ныряет на шкуру брюхом, она бросает его вверх.
local function diver(k: any): any
	local c = k:at(0, 0, 0)
	local belly = k:now("belly") -- парящий висит под своим наклоном, стойка модели тут не указ
	local low = TOP - belly.Y + 0.1
	if low < -0.1 then -- брюхо и так выше шкуры, нырнуть некуда: стучит носом
		return drummer(k)
	end
	local t = k:notice(true)
	local z = c.Z - belly.Z
	k:wait(t)
	local peak = low + 2 + 0.12 * k.h
	k:glide(t + 0.75, 0, peak, z * 0.8)
	local at = t + 1.3
	local hits = {}
	local y = low
	local nose = k:now(if k:has("chin") then "chin" else "nose")
	local bend = max(-0.12, min(0.16, (belly.Y - 0.3 - nose.Y) / max(1, belly.Z - nose.Z))) -- пасть ниже брюха: садится, задрав нос, а не пастью в бочку
	local n = 1
	while (n == 1 or at < k.full - 1.75) and n <= 5 do
		table.insert(hits, at)
		k:glide(at, 0, y, z)
		k:glide(at + 0.11, 0, y - 0.5, z)
		k:glide(at + 0.22, 0, y, z)
		k:pose(at - 0.35, at - 0.06, at, at + 0.2, { pitch = bend, tail = 0.4, fold = 0.5 })
		k:pose(at + 0.1, at + 0.26, at + 0.4, at + 0.75, { pitch = 0.22, spread = 1, beat = 0.6, tail = -0.3 })
		k:cue(at, "thud", 0.6)
		local rise = 1.8 + 0.7 * min(n, 3)
		k:glide(at + 0.62, 0, y + rise, z)
		at += 1.05
		n += 1
	end
	local function sag(now: number): number
		local s = 0
		for _, h in hits do
			local u = now - h
			if u > 0 then
				s += 0.5 * (if u < 0.22 then sin(pi * u / 0.22) ^ 1 else 0) - Kit.ring(now, h + 0.22, 0.2, 34, 6)
			end
		end
		return s
	end
	skin(k, sag)
	k:glide(at + 0.25, 0, 0, 0)
	k:finish(at + 0.05)
	return Bow.done(k)
end

return {
	drum = Bow.hurry(function(k: any): any
		k.hint = { cue = "voice", power = 0.4, at = k:at(0.6, TOP, 0.4), kind = "snow", count = 6, clump = true, move = function(u: number): (CFrame, Vector3?) -- ком снега на шкуру: бум
			return CFrame.identity, V3(1, 1 - 0.14 * sin(17 * u) * (1 - u) ^ 2, 1)
		end }
		k.more = function(a: number, z: number) -- ритм ещё в ушах: притопывает
			Acts.dance(k, a, z, if k.h > 14 then 0.66 else 0.48)
		end
		-- Опора: круг шкуры. Она прогибается вся сразу, лапы едут вместе с ней.
		local at = k:yard(k:at(0, 0, 0))
		k.floor = function(x: number, z: number): number
			return if (x - at.X) ^ 2 + (z - at.Z) ^ 2 < 4.35 ^ 2 then TOP else 0
		end
		k.dip = function(_: number, _: number, t: number): number
			return k:sag(t)
		end
		local fit = min(1, ROOM / k.foot.r)
		if k.air then
			return if k.kind == "tent" then drummer(k) else diver(k)
		elseif #k.legs == 0 then
			return drummer(k)
		elseif k.fan and k.s == "grove_tortoise" and not k.big then
			return tortoise(k, fit)
		elseif fit >= 0.6 and k.h < 15 and k.kind ~= "tent" then
			return if k.s == "frost_mammoth" then march(k, fit) else jumper(k, fit)
		end
		if k.s == "frost_mammoth" then
			return trunks(k)
		elseif k.s == "yeti_king" then
			return fist(k)
		elseif k.s == "toxic_hydra" then
			return heads(k)
		end
		return giant(k)
	end),
}
