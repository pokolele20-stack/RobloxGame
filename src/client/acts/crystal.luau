--!strict
-- Появления: Кристаллы и пустыня. Приёмы и правила в docs/hatch.md.
local Kit = require(script.Parent.Parent.ActKit)
local V3, A, CF, rnd, sin, cos, pi, TAU, WHITE, BLACK = Vector3.new, CFrame.Angles, CFrame.new, math.random, math.sin, math.cos, math.pi, math.pi * 2, Color3.new(1, 1, 1), Color3.new()
local c, ramp, soft, pop, arc, polar = Kit.c, Kit.ramp, Kit.soft, Kit.pop, Kit.arc, Kit.polar
type Move = Kit.Move

local E: { [string]: Kit.Act } = {}

-- Волчком по спирали вниз, осколки кружат следом.
E.crystal_nautilus = { time = 1.9, cam = { { 0, 0.3, 0.9, 1.3, 0.8 }, { 1.3, 0.35, 0.5, 1.1, 0.5 } }, play = function(e: any): Move
	local bits = {}
	for i = 1, 9 do
		bits[i] = e:shard(V3(0.9, 2, 0.9), CF(), ({ c("8FF0FF"), c("C79BFF"), c("FF9AE6") })[i % 3 + 1], i % 3 == 0)
	end
	e:cue(1.5, function()
		e:boom(0.6, "egg", 1.3)
	end)
	return function(t: number): ...any
		local u = 1 - soft(t, 0, 1.5)
		for i, b in bits do
			local a = i / 9 * TAU + t * 5 + u * 6
			e:put(b, CF(polar(a, e.wide * (0.75 + u * 1.6), 1.2 + u * e.tall * 1.6 * (i / 9) + (1 - u) * 0.4)) * A(0.3, a, t * 3))
		end
		return CF(polar(u * 11 + pi, u * e.R * 0.8, u * e.tall * 1.7)) * A(0, u * 26, 0.35 * u), if u > 0.02 then "run" else "joy", 40
	end
end }

-- Витраж между зверем и камерой. Два удара, и стекло летит на зрителя.
E.prism_mantis = { time = 2.7, cam = { { 0, 0.18, 0.5, 1, 0.5 }, { 1.2, 0.05, 0.45, 0.95, 0.5 }, { 1.5, 0.3, 0.4, 1.1, 0.5 } }, play = function(e: any): Move
	local w, h, z = e.wide * 0.42, e.tall * 0.4, -e.size * 0.95
	-- Витраж: неровные треугольники в светящихся перемычках.
	local glass, dots = {}, {}
	for x = 0, 4 do
		dots[x] = {}
		for y = 0, 3 do
			local free = V3(if x % 4 == 0 then 0 else (rnd() - 0.5) * w * 0.55, if y % 3 == 0 then 0 else (rnd() - 0.5) * h * 0.55, 0)
			dots[x][y] = V3((x - 2) * w, y * h, z) + free
		end
	end
	local HUE = { c("7FE6FF"), c("A58BFF"), c("FF8FE0"), c("6F8CFF"), c("FFE38A"), c("8BFFD0") }
	local rims = {}
	local function rim(a: Vector3, b: Vector3)
		local p = e:box(V3(0.28, 0.28, (b - a).Magnitude + 0.2), CFrame.lookAt((a + b) / 2, b), c("F4F0FF"), true)
		table.insert(rims, { p, CFrame.lookAt((a + b) / 2, b) })
		e:gone(p, 1.3)
	end
	for x = 0, 3 do
		for y = 0, 2 do
			local a, b, d, f = dots[x][y], dots[x + 1][y], dots[x][y + 1], dots[x + 1][y + 1]
			local list = if (x + y) % 2 == 0 then { { a, b, d }, { b, f, d } } else { { a, b, f }, { a, f, d } }
			for k, q in list do
				local mid = (q[1] + q[2] + q[3]) / 3
				for _, half in e:tri(q[1], q[2], q[3], 0.2, HUE[(x * 3 + y * 5 + k * 2) % 6 + 1]) do
					half[1].Transparency = 0.38
					table.insert(glass, { half[1], mid, half[2] })
					e:gone(half[1], 1.3)
				end
			end
			rim(a, b)
			rim(a, d)
			rim(if (x + y) % 2 == 0 then b else a, if (x + y) % 2 == 0 then d else f)
		end
		rim(dots[x][3], dots[x + 1][3])
	end
	for y = 0, 2 do
		rim(dots[4][y], dots[4][y + 1])
	end
	local shine = e:orb("glow", c("FFC8F4"), h * 5)
	e:put(shine, CF(0, h * 1.5, z + 3))
	e:gone(shine, 1.3)
	for _, at in { 0.65, 1.3 } do
		e:cue(at, function()
			e:boom(if at > 1 then 3 else 1.6, if at > 1 then "smash" else "crash", 1.3)
			if at > 1 then
				e:flash(WHITE)
				for _, g in glass do
					for _ = 1, 2 do
						local p = e:shard(V3(w * (0.2 + rnd() * 0.3), h * (0.2 + rnd() * 0.35), 0.25), CF(g[2] + V3(rnd() - 0.5, rnd() - 0.5, 0) * w) * A(0, 0, rnd() * 6), g[1].Color, true)
						e:toss(p, V3(g[2].X * 3 + rnd() * 10 - 5, 6 + rnd() * 26, -14 - rnd() * 26))
					end
				end
			end
		end)
	end
	return function(t: number, dt: number): ...any
		for _, g in glass do
			local k = if t > 0.65 then math.exp(-(t - 0.65) * 4) else 0
			if g[1].Parent then
				e:put(g[1], CF(0, 0, -k * 1.2 * (1 + sin(t * 50 + g[2].X))) * g[3])
			end
		end
		for _, g in rims do
			if g[1].Parent then
				e:put(g[1], CF(0, 0, if t > 0.65 then -math.exp(-(t - 0.65) * 4) * 1.2 * (1 + sin(t * 50)) else 0) * g[2])
			end
		end
		local z0 = e.R
		local at, _, speed = e:walk(t, dt, { { 0, V3(0, 0, z0) }, { 0.6, V3(0, 0, 0) }, { 0.95, V3(0, 0, 4) }, { 1.25, V3(0, 0, -1) }, { 1.5, V3(0, 0, 0) } })
		-- Отступает лицом к стеклу.
		return CF(at.Position), if t > 1.3 then "roar" else "run", if t > 1.3 then 0 else math.max(speed, 20)
	end
end }

-- Парус режет помост, как плавник, потом зверь выпрыгивает.
E.crystal_dimetrodon = { time = 3.4, cam = { { 0, 0.2, 0.7, 1.05, 0.2 }, { 1.9, 0.1, 0.5, 0.95, 0.25 }, { 2.3, 0.4, 0.25, 1.1, 0.5 } }, play = function(e: any): Move
	local r, s = e.R, e.size
	local dive = V3(0, -s * 0.98, 0)
	local path: { any } = { { 0, V3(r * 0.45, 0, r * 0.35) + dive * 1.7 }, { 0.2, V3(r * 0.25, 0, r * 0.35) + dive }, { 0.75, V3(-r * 0.42, 0, r * 0.2) + dive }, { 1.3, V3(r * 0.36, 0, r * 0.05) + dive }, { 1.9, V3(-r * 0.2, 0, r * 0.25) + dive }, { 2.1, V3(0, 0, r * 0.2) + dive }, { 2.5, V3(0, 0, 0), s * 0.9 } }
	local last = 0
	e:cue(2.12, function()
		e:burst(V3(0, 0, 2), 24, c("B79BFF"), 28, 1.3)
		e:boom(2, "smash", 1.1)
	end)
	e:cue(2.5, function()
		e:boom(2, "land", 0.7)
	end)
	e:wave(2.5, c("C9A8FF"), r * 1.2)
	return function(t: number, dt: number): ...any
		local at, mood, speed = e:walk(t, dt, path)
		if t < 2.1 and t - last > 0.05 then
			-- Борозда светится и гаснет.
			last = t
			local p = at.Position
			local cut = e:box(V3(0.8, 0.14, 2.6), CF(p.X, 0.09, p.Z) * at.Rotation, c("8FF0FF"), true)
			e:live(function(now: number)
				cut.Transparency = ramp(now, t + 0.5, t + 1.1)
			end)
			e:burst(V3(p.X, 0, p.Z), 1, c("D8C6FF"), 14, 0.8)
		end
		return at, if t > 2.55 then "roar" else mood, speed
	end
end }

-- Кристальный бутон вырос, трижды мигнул и лопнул, дракон раскрутился вверх.
E.crystal_dragon = { time = 4.3, cam = { { 0, 0.6, 0.5, 1.15, 0.45 }, { 1.9, 0.2, 0.35, 1, 0.5 }, { 2.4, 0.4, 0.25, 1.15, 0.55 } }, play = function(e: any): Move
	local h, r = e.tall * 1.05, e.wide * 0.34
	local tint = { c("8FE8FF"), c("B79BFF"), c("FF9AE6") }
	local spikes = {}
	for i = 1, 7 do
		local high = if i == 7 then h * 1.15 else h * (0.72 + i % 3 * 0.12)
		spikes[i] = { e:prop("crystal_a", high, CF()), i / 6 * TAU, if i == 7 then 0 else r, high }
		e:gone(spikes[i][1], 2.2)
	end
	local core = e:ball(Vector3.one, CF(0, h * 0.4, 0), WHITE, true)
	e:gone(core, 2.2)
	local light = e:glow(V3(0, h * 0.4, 0), c("C9A8FF"), 40, 0)
	for i = 1, 3 do
		e:cue(0.7 + i * 0.4, function()
			e:boom(0.6 + i * 0.4, "crack", 0.6 + i * 0.15)
		end)
	end
	e:cue(2.2, function()
		e:boom(3.6, "smash", 1.2)
		e:flash(c("D8C6FF"))
		for i = 1, 40 do
			local at = polar(i * 2.4, r * (0.6 + rnd()), rnd() * h)
			e:toss(e:shard(V3(1.4, 2 + rnd() * 3, 1.4), CF(at) * A(rnd() * 6, 0, rnd() * 6), tint[i % 3 + 1]:Lerp(WHITE, rnd() * 0.4), i % 5 == 0), V3(at.X * 4, 10 + rnd() * 26, at.Z * 4))
		end
	end)
	e:wave(2.2, c("E6D8FF"), e.R * 1.3)
	return function(t: number): ...any
		local beat = 0
		for i = 1, 3 do
			local d = t - 0.7 - i * 0.4
			beat += if d > 0 then math.exp(-d * 6) else 0
		end
		if core.Parent then
			core.Size = Vector3.one * r * (0.9 + beat * 2)
		end
		light.Brightness = if t < 2.2 then 0.6 + beat * 2 else 0
		for i, s in spikes do
			if s[1].Parent then
				local up = pop(t, i * 0.07, i * 0.07 + 0.5)
				e:put(s[1], A(0, s[2], 0) * CF(0, -s[4] * (1 - up), s[3] * (1 + beat * 0.12)) * A(if i == 7 then 0 else -0.2 - beat * 0.05, i * 1.3, 0))
			end
		end
		if t < 2.2 then
			return nil
		end
		local u = 1 - soft(t, 2.2, 3.3)
		return CF(0, -e.tall * 0.5 * u + arc(t, 2.2, 3.3) * e.tall * 0.25, 0) * A(0, u * TAU * 1.75, 0), if t > 3.3 then "roar" else "run", 50
	end
end }

-- Холмик песка дрожит, из него выскакивает колючка.
E.sand_moloch = { far = 1.12, time = 1.8, cam = { { 0, 0.35, 0.8, 1.1, 0.3 }, { 1.2, 0.4, 0.5, 1.05, 0.5 } }, play = function(e: any): Move
	local s = e.size
	local hill = e:ball(V3(s * 2.4, s * 1.5, s * 2.4), CF(), c("F2C46A"))
	local low = e:ball(V3(s * 3.4, s * 0.7, s * 3.2), CF(), c("E0A84E"))
	e:cue(0.95, function()
		e:burst(V3(0, s * 0.5, 0), 26, c("F2C46A"), 22, 1)
		e:boom(1.3, "smash", 1.4)
	end)
	for i = 1, 3 do
		e:cue(i * 0.24, function()
			e:burst(V3(0, s * 0.7, 0), 3, c("F2C46A"), 9, 0.6)
			e:boom(0.4, "step", 1)
		end)
	end
	return function(t: number): ...any
		local q = 1 - soft(t, 0.95, 1.15)
		local w = 1 + 0.09 * sin(t * 42) * ramp(t, 0.1, 0.9)
		hill.Size = V3(s * 2.4 / w, s * 1.5 * w * q + 0.05, s * 2.4 / w)
		local rest = 1 - soft(t, 1.2, 1.7)
		low.Size = V3(s * 3.4 * rest, s * 0.7 * (0.25 + 0.75 * q) * rest, s * 3.2 * rest) + Vector3.one * 0.05
		return CF(0, -s * 1.4 * (1 - ramp(t, 0.95, 1.08)) + arc(t, 1, 1.45) * s * 0.6, 0) * A(0, (1 - soft(t, 1, 1.4)) * TAU, 0), if t < 1.45 then "air" else "joy"
	end
end }

-- По помосту ползёт змея. Птица падает на неё ногами вперёд.
E.dune_secretary = { time = 2.6, cam = { { 0, 0.5, 0.35, 0.62, 0.08 }, { 0.95, 0.45, 0.3, 0.66, 0.1 }, { 1.4, 0.25, 0.3, 1.1, 0.5 } }, play = function(e: any): Move
	local green, sand = c("3E8F4A"), c("E6D24A")
	local snake = {}
	for i = 1, 20 do
		local k = if i == 1 then 1.7 else 1.3 - i * 0.045
		snake[i] = e:ball(V3(k, k * 0.8, 1.7), CF(), if i % 4 < 2 then green else sand)
	end
	local tongue = e:box(V3(0.14, 0.1, 1.2), CF(), c("F0415E"), true)
	local eyes = { e:ball(Vector3.one * 0.42, CF(), BLACK), e:ball(Vector3.one * 0.42, CF(), BLACK) }
	e:cue(1.2, function()
		e:boom(2, "land", 1.1)
		e:burst(V3(0, 0.4, 0), 18, c("F2C46A"), 24, 0.9)
	end)
	e:wave(1.2, c("FFE6A8"), e.R)
	for i = 1, 2 do
		e:cue(1.35 + i * 0.25, function()
			e:boom(0.8, "step", 1)
		end)
	end
	return function(t: number, dt: number): ...any
		-- После удара змея удирает с помоста во весь ход.
		local run = t * 8 - 4 + 46 * math.max(0, t - 1.2)
		for i, p in snake do
			local s = run - i * 0.72
			local at = CF(s, (if s > e.R then -2.4 else 0) + 0.5, sin(s * 0.75) * 1.5 - 1.5) * A(0, -pi / 2 - 0.85 * cos(s * 0.75), 0)
			e:put(p, at)
			if i == 1 then
				e:put(tongue, at * CF(0, -0.1, -1.2 - 0.4 * sin(t * 22)))
				e:put(eyes[1], at * CF(0.5, 0.45, -0.35))
				e:put(eyes[2], at * CF(-0.5, 0.45, -0.35))
			end
		end
		if t < 0.85 then
			return nil
		end
		return CF(0, e.tall * 2.6 * (1 - ramp(t, 0.85, 1.2) ^ 1.6), 0), if t < 1.2 then "air" elseif t > 1.7 then "joy" else "idle"
	end
end }

-- Песчаный смерч раскручивается шире и отпускает зверя.
E.dune_ammit = { time = 3.4, cam = { { 0, 0.5, 0.5, 1.15, 0.5 }, { 1.9, 0.1, 0.4, 1, 0.55 }, { 2.4, 0.35, 0.3, 1.1, 0.5 } }, play = function(e: any): Move
	local h, w = e.tall, math.max(e.wide, e.long) * 0.34
	local pit = e:prop("desert_s", 0.9, CF(0, 0, 0))
	local whirl = {}
	for i = 1, 90 do
		local y = (i / 90) ^ 0.8
		local k = 1.6 + y * 2.2
		whirl[i] = { e:shard(V3(k * 1.7, k * 0.7, k * 0.6), CF(), c("F0C06A"):Lerp(c("B97A34"), rnd() * 0.7)), y, i * 2.4, 0.8 + rnd() * 0.4 }
		e:gone(whirl[i][1], 2.4)
	end
	for i = 0, 5 do
		e:cue(i * 0.35, function()
			e:boom(0.5 + i * 0.15, "near", 0.5 + i * 0.06)
		end)
	end
	e:cue(2.05, function()
		e:boom(2.6, "smash", 0.8)
	end)
	return function(t: number): ...any
		local open, up = soft(t, 1.95, 2.4), soft(t, 0, 0.6)
		e:put(pit, CF(0, 0.1 - open * 2, 0) * A(0, -t * 7, 0))
		for _, p in whirl do
			if p[1].Parent then
				local a = p[3] + t * (9 - p[2] * 3)
				e:put(p[1], CF(polar(a, w * (0.55 + p[2] * 1.1) * p[4] * (1 + open * 3), p[2] * h * 1.3 * up + open * 4)) * A(0, a, 0.25))
				p[1].Transparency = open
			end
		end
		return CF(0, -h * 1.5 * (1 - soft(t, 0.9, 1.9)), 0) * A(0, (1 - soft(t, 1, 2.4)) * -14, 0), if t > 2.4 then "roar" else "idle"
	end
end }

-- Солнце всходит из-за бархана, на гребне лев.
E.sun_lion = { time = 4.4, hero = 0.08, cam = { { 0, 0, 0.22, 1.2, 0.55 }, { 2.4, 0, 0.2, 1.05, 0.7 }, { 3.2, 0.04, 0.25, 1.1, 0.5 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	local back = r + 12
	-- Солнце из мягкого света: жар, ореол и блик, который вспыхивает на рыке.
	local halo = e:orb("glow", c("FF9A3C"), h * 3.4)
	local sun = e:orb("glow", c("FFE9A0"), h * 1.7)
	local flare = e:orb("star", c("FFF6D0"), 1)
	local dune = e:ball(V3(r * 3.4, h * 1.1, r * 1.5), CF(0, -1, r * 0.95), c("E0A650"))
	e:ball(V3(r * 2, h * 0.6, r), CF(r * 1.3, -1, r * 0.8), c("CF9040"))
	e:ball(V3(r * 1.8, h * 0.5, r), CF(-r * 1.4, -1, r * 0.75), c("CF9040"))
	e:cue(3, function()
		e:boom(2.4, "land", 0.7)
		e:burst(V3(0, 0, 0), 14, c("F2C46A"), 22)
	end)
	e:wave(3, c("FFE6A8"), r * 1.2)
	return function(t: number, dt: number): ...any
		local y = -h * 0.45 + h * soft(t, 0, 1.7)
		local at = CF(0, y, back)
		e:put(sun, at)
		e:put(halo, at * CF(0, 0, 2))
		e:put(flare, at * CF(0, 0, -2))
		local out = h * (1.2 + 3.4 * pop(t, 3, 3.5) + 0.25 * sin(t * 2))
		flare.Art.Size = UDim2.fromScale(out, out)
		-- Прыгнул: бархан оседает и уходит назад, задние лапы на виду.
		local sink = soft(t, 2.9, 3.7)
		e:put(dune, CF(0, -1 - h * 0.8 * sink, r * (0.95 + 0.75 * sink)))
		local top = h * 0.55 - 1.4
		local p, mood, speed = e:walk(t, dt, { { 0.8, V3(0, -h * 0.5, r * 1.5) }, { 2, V3(0, top, r * 0.95) }, { 2.45, V3(0, top, r * 0.95) }, { 3, V3(0, 0, 0), h * 0.35 } })
		if t < 0.8 then
			return nil
		end
		return p * A(0, 0.36 * soft(t, 3.1, 3.9), 0), if t > 3 then "roar" else mood, speed
	end
end }

return E
