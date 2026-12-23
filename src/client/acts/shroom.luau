--!strict
-- Появления: Грибной лес и космос. Приёмы и правила в docs/hatch.md.
local Kit = require(script.Parent.Parent.ActKit)
local V3, A, CF, rnd, sin, pi, TAU, WHITE = Vector3.new, CFrame.Angles, CFrame.new, math.random, math.sin, math.pi, math.pi * 2, Color3.new(1, 1, 1)
local c, ramp, soft, pop, arc, about, polar = Kit.c, Kit.ramp, Kit.soft, Kit.pop, Kit.arc, Kit.about, Kit.polar
type Move = Kit.Move

local E: { [string]: Kit.Act } = {}

-- Кто-то роет под полом зигзагом, над ходом лезут грибы, в конце вылезает сам.
E.shroom_armadillo = { time = 2.1, cam = { { 0, 0.3, 1, 1.3, 0.1 }, { 1.3, 0.3, 0.6, 1.1, 0.4 } }, play = function(e: any): Move
	local s, r = e.size, e.R
	local pts = { V3(r * 0.95, 0, r * 0.4), V3(-r * 0.6, 0, r * 0.25), V3(r * 0.45, 0, -r * 0.35), V3(0, 0, 0) }
	local mound = e:ball(V3(s * 1.5, s * 0.9, s * 1.5), CF(), c("5A4638"))
	local last, n = V3(0, 0, 99), 0
	e:cue(1.35, function()
		e:burst(V3(0, 0.5, 0), 24, c("6A5242"), 24, 1.1)
		e:boom(1.4, "smash", 1.3)
	end)
	return function(t: number): ...any
		local u = ramp(t, 0, 1.25) * 3
		local i = math.min(3, math.floor(u) + 1)
		local p = pts[i]:Lerp(pts[i + 1], u - i + 1)
		mound.Size = V3(s * 1.5, s * 0.9 * (1 + 0.15 * sin(t * 40)), s * 1.5) * (1 - soft(t, 1.35, 1.5)) + Vector3.one * 0.05
		e:put(mound, CF(p))
		if t < 1.2 and (p - last).Magnitude > 2.6 then
			last = p
			n += 1
			e:ball(V3(s * 0.8, s * 0.35, s * 0.8), CF(p), c("4A3A30"))
			e:burst(p, 2, c("6A5242"), 12, 0.7)
			if n % 2 == 0 then
				local cap = e:prop(if n % 4 == 0 then "shroom_bit1" else "shroom_bit2", s * 0.6, CF(p + V3(0, -5, 0)))
				e:live(function(now: number)
					e:put(cap, CF(p + V3(0, -s * 0.7 * (1 - pop(now, t + 0.1, t + 0.4)), 0)))
				end)
			end
		end
		if t < 1.3 then
			return nil
		end
		return CF(0, -s * (1 - ramp(t, 1.3, 1.42)) + arc(t, 1.35, 1.75) * s * 0.9, 0), if t < 1.75 then "air" else "joy"
	end
end }

-- Тёмная завеса, в ней плывёт один огонёк. Потом из темноты вылетает пасть.
E.toxic_angler = { far = 1.08, time = 2.9, cam = { { 0, 0, 0.5, 1, 0.5 }, { 1.4, 0, 0.45, 0.8, 0.5 }, { 1.75, 0.05, 0.4, 1, 0.5 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	local z = -r - 7
	e:mood(0.07, 0.97, 1.5)
	local lamp, ring = e:orb("glow", c("F4FFC0"), 1), e:orb("glow", c("7BE84A"), 1)
	local spark = e:orb("star", c("F4FFC0"), 1)
	e:gone(spark, 1.5)
	e:gone(lamp, 1.5)
	e:gone(ring, 1.5)
	for i = 0, 2 do
		e:cue(0.15 + i * 0.42, function()
			e:boom(0, "near", 0.5 + i * 0.1)
		end)
	end
	e:cue(1.5, function()
		e:boom(3, "roar", 1.5)
		e:flash(c("B8FF3D"))
	end)
	return function(t: number): ...any
		local k = 0.5 + 0.5 * soft(t, 0, 1.3)
		local at = CF(sin(t * 2.6) * r * 0.55 * (1 - soft(t, 1, 1.4)), h * (0.62 + 0.1 * sin(t * 3.4)), z - 1.5)
		if lamp.Parent then
			e:puff(lamp, h * 0.3 * k * (1 + 0.12 * sin(t * 11)))
			e:puff(ring, h * 1.1 * k * (1 + 0.1 * sin(t * 7)))
			e:puff(spark, h * 0.5 * k * (1 + 0.2 * sin(t * 9)))
			e:put(spark, at)
			e:put(lamp, at)
			e:put(ring, at)
		end
		if t < 1.5 then
			return nil
		end
		return CF(0, 0, 6 - (6 + r * 0.55) * soft(t, 1.5, 1.72) + r * 0.55 * soft(t, 2, 2.5)), if t > 2.6 then "roar" elseif t < 2.1 then "grab" else "idle"
	end
end }

-- В полной темноте глаза: здесь, там, рядом. Потом прыжок.
E.night_panther = { time = 3.5, cam = { { 0, 0, 0.5, 1, 0.5 }, { 2.05, 0, 0.5, 1, 0.5 }, { 2.5, 0.35, 0.3, 1.1, 0.5 } }, play = function(e: any): Move
	local h = e.tall
	local z = -e.R - 7
	e:mood(0.07, 0.97, 2.1)
	local eyes = {}
	for side = -1, 1, 2 do
		eyes[side] = { e:ball(Vector3.one, CF(), c("7CFFD2"), true), e:ball(Vector3.one, CF(), e.dark, true), e:orb("glow", c("38E0B0"), 1) }
		e:gone(eyes[side][1], 2.1)
		e:gone(eyes[side][2], 2.1)
		e:gone(eyes[side][3], 2.1)
	end
	local spots = { { 0.1, 0.65, -0.55, 0.3, 0.8 }, { 0.75, 1.25, 0.55, 0.75, 1.1 }, { 1.35, 2.05, 0, 0.5, 2 } }
	for i, s in spots do
		e:cue(s[1], function()
			e:boom(0, "wild", 0.5 + i * 0.1)
		end)
	end
	e:cue(2.1, function()
		e:boom(2.2, "roar", 1.2)
		e:flash(c("7CFFD2"))
	end)
	e:cue(2.6, function()
		e:boom(1.6, "land", 0.9)
	end)
	e:wave(2.6, c("7CFFD2"), e.R * 1.1)
	return function(t: number): ...any
		for _, s in spots do
			if t >= s[1] and t < s[2] or s == spots[3] and t >= s[1] then
				local open = soft(t, s[1], s[1] + 0.12) * (1 - (if s == spots[3] then 0 else soft(t, s[2] - 0.12, s[2])))
				open *= 1 - arc(t, s[1] + 0.28, s[1] + 0.42)
				local k = s[5] * (if s == spots[3] then 0.6 + 0.4 * soft(t, 1.7, 2.05) else 1)
				for side = -1, 1, 2 do
					if eyes[side][1].Parent then
						local at = CF(s[3] * e.wide * 1.3 + side * h * 0.12 * k, h * s[4], z - 1) * A(0, 0, side * 0.3)
						eyes[side][1].Size = V3(h * 0.12 * k, h * 0.066 * k * open + 0.02, 0.5)
						eyes[side][2].Size = V3(h * 0.024 * k, h * 0.058 * k * open + 0.02, 0.5)
						e:put(eyes[side][1], at)
						e:put(eyes[side][2], at * CF(0, 0, -0.2))
						e:puff(eyes[side][3], h * 0.3 * k * open)
						e:put(eyes[side][3], at * CF(0, 0, 0.4))
					end
				end
			end
		end
		if t < 2.1 then
			return nil
		end
		local u = ramp(t, 2.1, 2.6)
		return CF(-e.R * 0.6 * (1 - u), h * 0.3 * (1 - u) + arc(t, 2.1, 2.6) * h * 0.3, e.R * 0.8 * (1 - u)) * A(0, -0.6 * (1 - u), 0), if u < 1 then "air" else "roar"
	end
end }

-- Три пузыря яда надуваются по очереди. Каждый хлопок выталкивает гидру выше.
E.toxic_hydra = { time = 4.5, cam = { { 0, 0.4, 0.6, 1.1, 0.3 }, { 2, 0.15, 0.4, 1, 0.4 }, { 2.7, 0.4, 0.25, 1.12, 0.52 } }, play = function(e: any): Move
	local h, r = e.tall, e.R * 0.9
	local pool = e:disc(r, 0.2, CF(0, 0.12, 0), c("4FA82E"), true)
	local shine = e:disc(r * 0.6, 0.22, CF(0, 0.14, 0), c("9BE84A"), true)
	local pops = { 0.9, 1.5, 2.1 }
	local spots = { V3(-r * 0.45, 0, -r * 0.15), V3(r * 0.48, 0, 0), V3(0, 0, -r * 0.35) }
	local balls = {}
	for i, at in pops do
		balls[i] = e:ball(Vector3.one, CF(spots[i]), ({ c("B8FF5A"), c("7CFFB0"), c("E4FF7A") })[i], true)
		balls[i].Transparency = 0.3
		e:gone(balls[i], at)
		e:cue(at, function()
			e:boom(1.4 + i * 0.6, "land", 1.3 - i * 0.2)
			e:burst(spots[i] + V3(0, h * 0.25, 0), 18, balls[i].Color, 30, 1.2)
		end)
	end
	for i = 1, 8 do
		e:prop(if i % 2 == 0 then "shroom_bit1" else "shroom_bit2", 2.6, CF(polar(i / 8 * TAU, r + 1)) * A(0, i, 0))
	end
	return function(t: number): ...any
		local close = 1 - soft(t, 3.4, 4)
		pool.Size, shine.Size = V3(0.2, r * 2 * close, r * 2 * close), V3(0.22, r * (1.2 + 0.1 * sin(t * 7)) * close, r * (1.2 + 0.1 * sin(t * 7)) * close)
		for i, b in balls do
			local k = h * (0.36 + i * 0.05) * soft(t, pops[i] - 0.8, pops[i]) * (1 + 0.05 * sin(t * 30))
			b.Size = Vector3.one * (k + 0.05)
			if b.Parent then
				e:put(b, CF(spots[i] + V3(0, k * 0.32, 0)))
			end
		end
		local up = 0.3 * pop(t, 0.9, 1.2) + 0.3 * pop(t, 1.5, 1.8) + 0.4 * pop(t, 2.1, 2.6)
		if t < 0.88 then
			return nil
		end
		return CF(0, -h * 1.05 * (1 - up), 0), if t > 2.5 then "roar" else "idle"
	end
end }

-- Кокон качается на нити, раскрывается пополам, бабочка слетает вниз.
E.moon_moth = { time = 2.1, cam = { { 0, 0.15, 1.05, 1.15, 1.05 }, { 0.9, 0.1, 1, 1.05, 1.05 }, { 1.6, 0.3, 0.5, 1.1, 0.5 } }, play = function(e: any): Move
	local s, top = e.size * 0.85, e.tall * 0.9
	local thread = e:box(V3(0.18, 40, 0.18), CF(), WHITE, true)
	local halves = {}
	for side = -1, 1, 2 do
		local list = {}
		for i = 1, 6 do
			local y = (i - 3.5) / 3.5
			local w = s * 0.72 * math.sqrt(1 - y * y * 0.8)
			list[i] = { e:ball(V3(w * 0.62, s * 0.36, w), CF(), if i % 2 == 0 then c("CFC3F2") else c("F2ECFF")), CF(side * w * 0.2, y * s * 0.78, 0) }
		end
		halves[side] = list
	end
	local gleam = e:ball(V3(s * 0.4, s * 1.1, s * 0.4), CF(), c("BFFFF0"), true)
	e:gone(gleam, 1)
	e:cue(0.95, function()
		e:boom(0.6, "egg", 1.2)
		e:burst(V3(0, top + s * 0.5, 0), 10, c("E6DCFF"), 14, 0.7)
	end)
	return function(t: number): ...any
		local sway = sin(t * 7) * 0.13 * (1 - soft(t, 0.75, 0.95))
		local hook = CF(0, top + 40, 0) * A(0, 0, sway)
		local open = soft(t, 0.95, 1.7)
		e:put(thread, hook * CF(0, -18 + s * 0.8 + 30 * open, 0))
		for side, list in halves do
			for _, p in list do
				e:put(p[1], hook * CF(side * open * s * 1.6, -40 + s * 0.5 - open * open * 30, 0) * A(0, 0, -side * open * 1.8) * p[2])
			end
		end
		if gleam.Parent then
			gleam.Transparency = 0.5 - 0.5 * soft(t, 0.4, 0.95)
			e:put(gleam, hook * CF(0, -40 + s * 0.5, -s * 0.24))
		end
		if t < 0.95 then
			return nil
		end
		return CF(sin(t * 6) * 1.5 * (1 - soft(t, 1.5, 1.9)), top * (1 - soft(t, 1.1, 1.85)), 0), if t > 1.85 then "joy" else "run", 20
	end
end }

-- Созвездие: точки, линии между ними, вспышка, и по линиям плывёт сам зверь.
E.star_anomalocaris = { far = 1.1, time = 2.8, cam = { { 0, 0, 0.5, 1.1, 0.5 }, { 1.7, 0.05, 0.45, 1, 0.5 } }, play = function(e: any): Move
	local h, w = e.tall, e.wide * 0.62
	local pts = {}
	for i, p in { { -1, 0.35 }, { -0.62, 0.72 }, { -0.2, 0.55 }, { 0, 0.92 }, { 0.2, 0.55 }, { 0.62, 0.72 }, { 1, 0.35 }, { 0.45, 0.22 }, { 0, 0.4 }, { -0.45, 0.22 }, { -1, 0.35 } } do
		pts[i] = V3(p[1] * w, p[2] * h * 1.1, 0)
	end
	local stars, lines = {}, {}
	for i, p in pts do
		stars[i] = { e:orb("star", c("FFF6C8"), 1), e:orb("glow", c("8FC8FF"), 1) }
		if i > 1 then
			lines[i - 1] = e:box(V3(0.22, 0.22, 0.1), CF(p), c("8FC8FF"), true)
		end
		e:cue(i * 0.09, function()
			e:boom(0, "coin", 0.8 + i * 0.07)
		end)
	end
	e:cue(1.6, function()
		e:flash(c("C8E4FF"))
		e:boom(1.6, "egg", 0.8)
		for _, p in pts do
			e:burst(p, 3, c("FFF6C8"), 20, 0.7)
		end
	end)
	return function(t: number): ...any
		local out = soft(t, 1.55, 1.85)
		for i, p in stars do
			local k = pop(t, i * 0.09, i * 0.09 + 0.2) * (1 - out) * (1.5 + 0.3 * sin(t * 12 + i))
			local at = CF(pts[i] * (1 + out * 0.6)) * A(0, 0, t * 1.5 + i)
			e:puff(p[1], k * h * 0.12)
			e:puff(p[2], k * h * 0.1)
			e:put(p[1], at)
			e:put(p[2], at)
		end
		for i, p in lines do
			local u = ramp(t, i * 0.1 + 0.08, i * 0.1 + 0.2)
			local a, b = pts[i] * (1 + out * 0.6), pts[i + 1] * (1 + out * 0.6)
			p.Size = V3(0.3, 0.3, (b - a).Magnitude * u + 0.02)
			p.Transparency = out
			e:put(p, CFrame.lookAt(a:Lerp(b, u / 2), b))
		end
		if t < 1.58 then
			return nil
		end
		return CF(0, h * 0.12 * (1 - soft(t, 1.6, 2.3)), 5 * (1 - soft(t, 1.6, 2.3))) * A(0, 0, (1 - soft(t, 1.6, 2.3)) * 0.4), if t > 2.3 then "roar" else "run", 30
	end
end }

-- Кольцо врат раскручивается, из него вылетает ящер.
E.nebula_quetzal = { time = 3.6, cam = { { 0, 0.25, 0.5, 1.15, 0.55 }, { 1.4, 0.05, 0.4, 1, 0.55 }, { 2.4, 0.35, 0.28, 1.1, 0.5 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	local big = math.max(h * 0.62, e.wide * 0.6)
	local z = r * 0.75
	-- Врата: тёмная середина, светящиеся кольца в плоскости и искры, которые несёт по кругу.
	local halo, hole = e:orb("glow", c("A24DFF"), 1), e:orb("glow", c("0B0630"), 1)
	local rings = {}
	for i, hue in { "FF6BF2", "6FD8FF", "FFFFFF" } do
		rings[i] = e:film("ring", c(hue))
	end
	local ring = {}
	for i = 1, 22 do
		ring[i] = { e:orb(if i % 3 == 0 then "star" else "glow", if i % 4 == 0 then WHITE elseif i % 2 == 0 then c("FF6BF2") else c("6FD8FF"), big * 0.2), 0.86 + rnd() * 0.4, 1.6 + rnd() * 1.6 }
	end
	e:cue(0.1, function()
		e:boom(0.8, "zone", 1.1)
	end)
	e:cue(1.5, function()
		e:boom(2, "nitro", 0.9)
		e:flash(c("FF9AF6"))
	end)
	e:cue(2.3, function()
		e:boom(1.6, "land", 0.9)
	end)
	e:wave(2.3, c("FF9AF6"), r * 1.1)
	return function(t: number): ...any
		local open = pop(t, 0.05, 0.9) * (1 - soft(t, 2.3, 2.8))
		local at = CF(0, big * 0.95, z)
		for i, p in rings do
			local d = big * (2.15 + i * 0.28 + 0.1 * sin(t * 5 + i * 2)) * open + 0.05
			p.Size = V3(d, d, 0.05)
			e:put(p, at * CF(0, 0, -0.1 * i) * A(0.06 * sin(t * 3 + i), 0.06 * math.cos(t * 3 + i), 0))
		end
		e:put(halo, at * CF(0, 0, 2))
		e:put(hole, at)
		e:puff(halo, big * 4.4 * open)
		e:puff(hole, big * 3 * open)
		for i, p in ring do
			local a = i / 22 * TAU + t * p[3]
			e:puff(p[1], big * 0.2 * open)
			e:put(p[1], if open < 0.03 then CF(0, -90, 0) else at * A(0, 0, a) * CF(0, big * open * p[2], -0.5))
		end
		if t < 1.45 then
			return nil
		end
		-- Пока зверь за плоскостью врат, его не видно: выходит сразу перед ней.
		local u = soft(t, 1.45, 2.3)
		return CF(0, h * 0.25 * (1 - u) + arc(t, 1.45, 2.3) * h * 0.2, (z - 1) * (1 - u)) * A(0.25 * arc(t, 1.45, 2.3), 0, 0), if t < 2.3 then "air" else "roar"
	end
end }

-- Планеты кружат над помостом, из-под края выныривает левиафан и проплывает над камерой.
E.astral_leviathan = { time = 4.8, cam = { { 0, 0.3, 0.7, 1.15, 0.5 }, { 1.2, 0.1, 0.12, 1.25, 0.7 }, { 3.2, 0.1, 0.2, 1.25, 0.6 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	local planets = {}
	for i, p in { { 3.4, "FF8A5C" }, { 5.2, "7FC8FF" }, { 2.6, "FFE07A" }, { 4.2, "C79BFF" } } :: { any } do
		local ball = e:ball(Vector3.one * p[1], CF(), c(p[2]))
		local belt = if i % 2 == 0 then e:disc(p[1] * 0.86, 0.2, CF(), c(p[2]):Lerp(WHITE, 0.5), true) else nil
		planets[i] = { ball, belt, i / 4 * TAU, p[1] }
	end
	e:cue(1.1, function()
		e:boom(1.6, "zone", 0.7)
	end)
	e:cue(1.7, function()
		e:boom(2.4, "smash", 0.6)
		e:burst(V3(-r * 0.6, -1, r * 0.7), 24, c("8FA8FF"), 34, 1.3)
	end)
	return function(t: number): ...any
		local out = soft(t, 1, 2.2)
		for i, p in planets do
			local a = p[3] + t * (1.5 - out * 0.7)
			local at = CF(polar(a, r * (0.45 + 0.75 * out), h * (0.4 + 0.18 * i * out) + sin(t * 2 + i) * 0.8))
			-- Кит развернулся мордой: планеты висят за ним дугой и вперёд не заходят.
			local side = (i - 2.5) / 1.5
			at = at:Lerp(CF(side * r * 1.25 + r * 0.35, h * (1.02 - 0.3 * side * side) + sin(t * 1.3 + i) * 0.6, r * 0.9), soft(t, 2.2, 3.4))
			e:put(p[1], at)
			if p[2] then
				e:put(p[2], at * A(0.12, 0, 0.32))
			end
		end
		if t < 1.4 then
			return nil
		end
		-- Дуга кита: снизу сзади вверх, боком к камере, и разворот мордой к ней.
		local u = ramp(t, 1.4, 3.4)
		local e1 = u * u * (3 - 2 * u)
		local pos = V3(-r * 1.5 * (1 - e1) + sin(u * pi) * r * 0.5, -h * 1.5 * (1 - soft(u, 0, 0.45)) + sin(u * pi) * h * 0.75, r * 1.1 * (1 - e1))
		return about(pos, A(0, -1.9 * (1 - soft(u, 0.35, 1)), 0) * A(0.95 * (1 - soft(u, 0.1, 0.6)) - 0.3 * arc(u, 0.5, 1), 0, 0) * A(0, 0, 0.4 * sin(u * TAU)), e.size * 0.5), if u >= 1 then "roar" else "run", 40
	end
end }

return E
