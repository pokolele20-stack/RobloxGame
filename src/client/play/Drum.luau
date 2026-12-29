--!strict
-- Прыг-барабан: кто помещается, прыгает на нём, остальные в него бьют. Шкура прогибается под тем, кто её давит, и бросает его обратно.
local Kit = require(script.Parent.Kit)
local CF, V3 = CFrame.new, Vector3.new
local pi, min, max, exp, sin = math.pi, math.min, math.max, math.exp, math.sin
local ease, hill = Kit.ease, Kit.hill
local TOP, ROOM = 2.45, 3.25 -- высота шкуры и сколько места лапам от середины

-- Шкура: узел Top едет вниз ровно на столько, на сколько прогнулась опора.
local function skin(k: any, sag: (number) -> number)
	k:toy("Top", function(t: number): (CFrame, Vector3?)
		return CF(0, -sag(t), 0), nil
	end)
	k:toy("Body", function(t: number): (CFrame, Vector3?)
		local s = sag(t) * 0.02
		return CFrame.identity, V3(1 + s, 1 - s, 1 + s)
	end)
end

-- Прыгает сам. Высоты по телу: заяц всё выше, слон один раз и тяжело.
local HIGH: { [string]: { number } } = { hop = { 1.8, 2.7, 3.6 }, paw = { 1.4, 2.4 }, hoof = { 0.9, 1.3, 2 }, heavy = { 0.7, 1 }, low = { 1.5, 2.4 }, hand = { 1.3, 2 }, bird = { 1.6, 2.8 } }
local function jumper(k: any, fit: number): any
	local c = k:at(0, 0, 0)
	local t = k:notice(true)
	local mid = k.foot.mid
	k:pose(t - 0.1, t + 0.2, t + 0.2, t + 0.5, { tail = 0.4, ears = 0.4 })
	k:tuck(t + 0.1, t + k.body.sink, 999, 1000, fit)
	local high = 1.7 + 0.11 * k.h
	local on = k:leap(t, c.X, c.Z - mid, TOP, high, 0)
	local highs = HIGH[k.kind] or HIGH.paw
	if k.joke then -- шутка: шкура поддала так, что он сам не ждал
		highs = { highs[1], 7.5 }
	end
	local list, room = {}, k.long - on - 2.6
	for _, h in highs do
		local time = 2 * math.sqrt(2 * h / Kit.G) + 0.25
		if room > time then
			table.insert(list, h)
			room -= time
		end
	end
	local round = 2 * pi * k.dir
	local share = round * #list / (#list + 1)
	local last = k:bounce(list, 0.85 + 0.01 * k.h, share)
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
	local off = last + max(0.75, min(1.1, k.long - last - 2))
	k:pose(last + 0.3, last + 0.55, off - 0.25, off, { neck = 0.14, tail = 0.3, look = 0.4 * k.dir })
	k:look(on + 0.2, "", 0)
	k:look(last + 0.25, "owner", 0.8)
	k:look(off - 0.2, "", 0)
	local s = k:last()
	local down = k:leap(off - k.body.sink, 0, 0, 0, 1.2 + 0.09 * k.h, s.yaw + round - share)
	k.closes[1][3], k.closes[1][4] = down - 0.3, down
	skin(k, function(t: number): number
		return k:sag(t)
	end)
	k:cue(down, "thud", 0.5)
	k:finish(down + k.body.set)
	return k:done()
end

-- Барабанит: чем бьёт, когда и как сильно. Шкура отзывается на каждый удар.
type Hit = { at: number, tool: string, amp: number, x: number }
local function drummer(k: any): any
	local c = k:at(0, 0, 0)
	local edge = V3(0, TOP, c.Z + 2.6)
	local t = k:notice(true)
	local tools: { string }
	if k.kind == "tent" then
		tools = { "tentAL", "tentAR", "tentBL", "tentBR" }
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
		local rise = max(0, TOP + 0.12 * k.h - tip.Y)
		k:wait(t - 0.2)
		ready = t + 0.6
		if tools[1] == "nose" then -- шея короткая: кланяется всем телом
			local down = math.asin(math.clamp((tip.Y + rise - TOP - 0.05 * k.h) / max(1, -tip.Z), 0, 0.6))
			z = edge.Z - tip.Z * math.cos(down) - 0.2
			k:pose(t, ready, k.long - 1.2, k.long - 0.6, { pitch = -down })
		end
		k:glide(ready, x, rise, z)
	else
		ready = max(t, k:go(t - 0.2, x, z, 0, 0.9))
	end
	-- Ритм: раз, раз, раз-два-три. Каждый зверь держит свой темп: крупный медленнее.
	local beat = 0.3 + 0.012 * k.h
	local at = ready + 0.45
	local last = k.long - 1.5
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
		for tool, list in by do
			local first, final = list[1].at, list[#list].at
			k:touch(tool, first - 0.45, first, final, final + 0.45, function(now: number): Vector3
				local up, q = 0.24 * k.h, list[1]
				for _, one in list do
					local u = now - one.at
					if math.abs(u) < math.abs(now - q.at) then
						q = one
					end
				end
				local u = now - q.at
				local rise = if u < 0 then 1 - ease((u + 0.13) / 0.13) else ease((u - 0.1) / 0.2)
				return V3(q.x, TOP - sag(now) + up * min(1, rise), edge.Z)
			end, 0.9)
		end
	end
	skin(k, sag)
	local final = 0
	for i, q in hits do
		k:cue(q.at, "thud", 0.35 + q.amp * 0.5)
		final = q.at
	end
	k:finish(final + 0.6)
	return k:done()
end

-- Любимец: черепаха. Влезла по одной ноге, постояла, подумала, присела, подпрыгнула на полстада, а шкура ещё долго её качает.
local function tortoise(k: any, fit: number): any
	local c = k:at(0, 0, 0)
	local t = 0.7
	k:look(0, "thing", 0.95)
	k:pose(0.05, 0.3, 0.5, 0.75, { neck = 0.14, ears = 0.4 })
	k:tuck(t, t + 1.4, 900, 901, fit)
	k.weight = 0.35
	local on = k:climb(t, c.X, c.Z - k.foot.mid, TOP, 0, 1.5)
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
	table.insert(k.stops, { up + 0.5 + air, s[2], s[3], how = "leap", high = 0.5, y = TOP, yaw = 0, sink = 0.45, set = 0.4 })
	local down = up + 0.5 + air
	table.insert(k.hops, { at = down, press = 9, down = k.hops[1].up * 1.6, up = 0, x = s[2], z = s[3], y = TOP, yaw = 0 })
	k:cue(down, "thud", 1.2)
	k:look(down + 0.2, "owner", 0.9)
	k:pose(down + 0.1, down + 0.35, down + 0.9, down + 1.3, { neck = 0.22, head = 0.08, jaw = -0.35, ears = 0.6, tail = 0.5 })
	local off = max(down + 1.2, k.long - 2.6)
	k.settle = off
	k:look(off, "", 0)
	local low = k:climb(off, 0, 0, 0, 0, 1.6)
	k.closes[1][3], k.closes[1][4] = off + 0.2, low
	skin(k, function(now: number): number
		return k:sag(now)
	end)
	k:finish(low)
	return k:done()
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
	local n = 1
	while at < k.long - 2.1 and n <= 3 do
		table.insert(hits, at)
		k:glide(at, 0, y, z)
		k:glide(at + 0.11, 0, y - 0.5, z)
		k:glide(at + 0.22, 0, y, z)
		k:pose(at - 0.35, at - 0.06, at, at + 0.2, { pitch = -0.12, tail = 0.4, fold = 0.5 })
		k:pose(at + 0.1, at + 0.26, at + 0.4, at + 0.75, { pitch = 0.22, spread = 1, beat = 0.6, tail = -0.3 })
		k:cue(at, "thud", 0.6)
		local rise = 1.8 + 0.7 * n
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
	k:glide(at + 0.35, 0, 0, 0)
	k:finish(at + 0.2)
	return k:done()
end

return {
	drum = function(k: any): any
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
			return jumper(k, fit)
		end
		return drummer(k)
	end,
}
