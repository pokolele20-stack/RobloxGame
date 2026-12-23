--!strict
-- Появления: Сладости и лава. Приёмы и правила в docs/hatch.md.
local Kit = require(script.Parent.Parent.ActKit)
local V3, A, CF, rnd, sin, cos, pi, TAU, WHITE, BLACK = Vector3.new, CFrame.Angles, CFrame.new, math.random, math.sin, math.cos, math.pi, math.pi * 2, Color3.new(1, 1, 1), Color3.new()
local c, ramp, soft, pop, arc, about, polar = Kit.c, Kit.ramp, Kit.soft, Kit.pop, Kit.arc, Kit.about, Kit.polar
type Move = Kit.Move

local E: { [string]: Kit.Act } = {}

-- Качается вниз, как лист, вокруг сыплется драже.
E.candy_glaucus = { time = 1.9, cam = { { 0, 0.1, 0.9, 1.4, 1 }, { 1.4, 0.3, 0.5, 1.1, 0.5 } }, play = function(e: any): Move
	local drops = {}
	local col = { c("FF7FBF"), c("7FE3FF"), c("FFF27A"), c("B79BFF"), c("8FE86A") }
	for i = 1, 26 do
		drops[i] = { e:ball(Vector3.one * (0.9 + rnd() * 0.7), CF(0, -20, 0), col[i % 5 + 1]), polar(rnd() * TAU, e.R * (0.25 + rnd() * 0.7)), rnd() * 1.1 }
	end
	return function(t: number): ...any
		for _, d in drops do
			local u = (t - d[3]) / 0.5
			local y = if u < 1 then e.tall * 2.6 * (1 - math.max(0, u) ^ 2) else math.abs(sin((u - 1) * 3)) * 2 * math.exp(-(u - 1) * 1.6)
			e:put(d[1], CF(d[2] + V3(0, 0.5 + y, 0)))
		end
		local u = 1 - soft(t, 0, 1.6)
		local swing = sin(t * 5.6) * math.min(1, u * 1.6)
		return CF(swing * e.R * 0.55, u * e.tall * 1.9 + math.abs(swing) * 1.5, 0) * A(0, u * -1.2, -cos(t * 5.6) * 0.5 * math.min(1, u * 1.6)), if t > 1.6 then "joy" else "run", 25
	end
end }

-- Спит на облаке сахарной ваты. Облако садится, лопается, зверь просыпается на лету.
E.candy_baku = { time = 3, cam = { { 0, 0.3, 1, 1.3, 1 }, { 1.2, 0.2, 0.7, 0.85, 0.75 }, { 2, 0.3, 0.4, 1.1, 0.5 } }, play = function(e: any): Move
	local s, top = e.size, e.size * 0.75
	local puffs = {}
	for i = 1, 24 do
		-- Нижний ряд широкий, верхний поуже, в середине подушка под зверем.
		local low = i <= 14
		local k = if i == 24 then 1.5 else 0.5 + i * 7 % 5 * 0.07
		local at = if i == 24 then V3(0, top * 0.42, 0) else polar(i / (if low then 14 else 9) * TAU, s * (if low then 0.95 else 0.62), if low then top * 0.36 else top * 0.74)
		puffs[i] = { e:ball(V3(s * k, s * k * 0.86, s * k), CF(), ({ c("FFB3DC"), WHITE, c("FFD1EC") })[i % 3 + 1]), at, i }
		e:gone(puffs[i][1], 1.95)
	end
	e:cue(1.95, function()
		e:boom(0.9, "hatch", 1.2)
		for _, p in puffs do
			e:burst(p[2], 2, p[1].Color, 18, 1.4)
		end
	end)
	e:cue(2.2, function()
		e:boom(0.9, "land", 1)
	end)
	return function(t: number): ...any
		local y = e.tall * 1.7 * (1 - soft(t, 0, 1.2))
		for _, p in puffs do
			if p[1].Parent then
				local k = 1 + 0.1 * arc(t, 1.15, 1.45) + 0.03 * sin(t * 3 + p[3])
				e:put(p[1], CF(p[2] * k + V3(0, y - 0.8 * arc(t, 1.15, 1.45), 0)))
			end
		end
		e.rig.anim.awake = soft(t, 1.4, 1.7)
		local fall = ramp(t, 1.95, 2.2)
		return CF(0, y + top * 1.05 * (1 - fall * fall), 0) * A(0, 0.7 * (1 - soft(t, 1.95, 2.3)), 0), if t < 1.95 then "sleep" elseif t < 2.2 then "air" else "joy"
	end
end }

-- Карусель: конёк делает круг и сходит с неё.
E.candy_hippocampus = { time = 3.6, cam = { { 0, 0.3, 0.45, 1.35, 0.55 }, { 2.3, 0.2, 0.4, 1.2, 0.55 } }, play = function(e: any): Move
	local h, r = e.tall * 1.25, e.R * 0.62
	local parts = {}
	local function add(p: any, at: CFrame)
		table.insert(parts, { p, at })
	end
	for i = 0, 9 do
		add(e:disc(1.1, h / 10, CF(), if i % 2 == 0 then c("FF5FA8") else WHITE), CF(0, h * (i + 0.5) / 10, 0))
	end
	add(e:disc(r + 4, 0.7, CF(), c("FFE07A")), CF(0, 0.35, 0))
	add(e:disc(r + 5, 1, CF(), c("FF6FB5")), CF(0, h, 0))
	add(e:disc(r * 0.72, 1.4, CF(), WHITE), CF(0, h + 1.1, 0))
	add(e:disc(r * 0.36, 1.8, CF(), c("FF6FB5")), CF(0, h + 2.6, 0))
	for i = 1, 12 do
		add(e:ball(Vector3.one * 1.5, CF(), if i % 2 == 0 then c("FFF27A") else c("7FE3FF"), true), CF(polar(i / 12 * TAU, r + 5, h - 0.4)))
	end
	for i = 1, 3 do
		local a = i / 3 * TAU
		add(e:disc(0.35, h, CF(), WHITE), CF(polar(a, r, h / 2)))
		if i < 3 then
			add(e:prop("candy_r", e.size * 0.42, CF()), CF(polar(a, r, h * 0.3)) * A(0, a, 0))
		end
	end
	for i = 0, 5 do
		e:cue(i * 0.36, function()
			e:boom(0, "coin", 0.7 + (i % 3) * 0.16)
		end)
	end
	e:cue(2.35, function()
		e:boom(1, "land", 0.8)
	end)
	return function(t: number): ...any
		local spin = t * 3 - 0.5 * soft(t, 1.6, 2.4)
		local sink = soft(t, 2.3, 2.9)
		for _, p in parts do
			e:put(p[1], CF(0, -(h + 8) * sink, 0) * A(0, spin, 0) * p[2])
		end
		local u = soft(t, 2.2, 2.9)
		local at = A(0, spin, 0) * CF(0, 0.7 + 1.4 * (1 + sin(t * 5)) * (1 - u), r * (1 - u)) * A(0, -pi / 2 * (1 - u), 0)
		if u > 0 then
			at = at:Lerp(CF(0, arc(t, 2.2, 2.9) * 2, 0), u)
		end
		return at, if u >= 1 then "roar" else "run", 24
	end
end }

-- Озеро сиропа: сначала карамельные щупальца по краю, удар, и поднимается сам.
E.candy_kraken = { time = 4.6, cam = { { 0, 0.4, 0.55, 1.15, 0.35 }, { 2, 0.15, 0.4, 1, 0.4 }, { 2.7, 0.35, 0.25, 1.15, 0.55 } }, play = function(e: any): Move
	local h, r = e.tall, e.R * 0.88
	local pool = e:disc(r, 0.2, CF(0, 0.12, 0), c("E8559F"), true)
	local shine = e:disc(r * 0.6, 0.22, CF(0, 0.14, 0), c("FF8AC4"), true)
	local arms: { any } = {}
	for i = 1, 7 do
		local segs = {}
		for k = 1, 11 do
			local w = 3.4 - k * 0.24
			segs[k] = e:disc(w / 2, h * 0.1, CF(0, -40, 0), if k % 2 == 0 then WHITE else c("E23B5E"))
		end
		arms[i] = { segs, (i - 0.5) / 7 * TAU, 0.15 + i * 0.2 }
		e:cue(arms[i][3], function()
			e:burst(polar(arms[i][2], r * 0.8), 7, c("FF7FBF"), 18)
			e:boom(0.6, "land", 0.8 + i * 0.06)
		end)
	end
	e:cue(2.25, function()
		e:boom(3, "smash", 0.7)
		for _, a in arms do
			e:burst(polar(a[2], r * 1.1), 6, c("FF9AD5"), 24, 1.2)
		end
	end)
	e:cue(2.6, function()
		e:burst(V3(0, 0, 0), 26, c("FF7FBF"), 34, 1.3)
		e:boom(2, "zone", 0.8)
	end)
	return function(t: number): ...any
		local close = 1 - soft(t, 3.4, 4)
		pool.Size, shine.Size = V3(0.2, r * 2 * close, r * 2 * close), V3(0.22, r * (1.2 + 0.1 * sin(t * 6)) * close, r * (1.2 + 0.1 * sin(t * 6)) * close)
		for i, a in arms do
			-- Дуга щупальца: изгиб внутрь, на ударе хлещет наружу.
			local up = pop(t, a[3], a[3] + 0.45) * (1 - soft(t, 2.7, 3.3))
			local slap = soft(t, 1.85, 2.02) * -1 + soft(t, 2.02, 2.25) * 2
			local bend = 0.1 + 0.05 * sin(t * 3 + i) - slap * 0.11
			local at = A(0, a[2], 0) * CF(0, -h * 1.15 * (1 - up), r * 0.8)
			for _, p in a[1] do
				at *= A(-bend, 0, 0) * CF(0, h * 0.088, 0)
				e:put(p, at)
			end
		end
		return CF(0, -h * 1.15 * (1 - soft(t, 2.5, 3.5)) + arc(t, 2.9, 3.8) * h * 0.12, 0) * A(0, 1.4 * (1 - soft(t, 2.5, 3.6)), 0), if t > 3.5 then "roar" else "run", 20
	end
end }

-- Висит вниз головой на лиане, моргает, кувыркается на пол.
E.ember_tarsier = { time = 2.1, cam = { { 0, 0.1, 0.9, 1.25, 0.95 }, { 1, 0.15, 0.9, 1.1, 0.92 }, { 1.5, 0.35, 0.5, 1.1, 0.5 } }, play = function(e: any): Move
	local s, top = e.size, e.tall * 1.45
	local vine = e:box(V3(0.4, 40, 0.4), CF(), c("5A3A2A"))
	local leaf = {}
	for i = 1, 5 do
		leaf[i] = e:shard(V3(1.5, 0.25, 0.8), CF(), c("FF7A2E"), true)
	end
	e:cue(1.5, function()
		e:boom(0.9, "land", 1.3)
		e:burst(V3(0, 0, 0), 12, c("FF8A3D"), 18, 0.8)
	end)
	return function(t: number): ...any
		local sway = sin(t * 4.2) * 0.22 * (1 - soft(t, 0.9, 1.2))
		local drop = soft(t, 0, 0.35)
		local up = 24 * soft(t, 1.2, 1.7)
		local hook = CF(0, top + 40, 0) * A(0, 0, sway)
		e:put(vine, hook * CF(0, -20 + up + 26 * (1 - drop), 0))
		for i, p in leaf do
			e:put(p, hook * CF(0.7 * (if i % 2 == 0 then 1 else -1), -39 + i * 4 + up + 26 * (1 - drop), 0) * A(0, 0, 0.5))
		end
		local u = ramp(t, 1.15, 1.5)
		if u <= 0 then
			return hook * CF(0, -40 + 26 * (1 - drop), 0) * A(0, 0, pi), "idle"
		end
		return about(V3(0, (top - s) * (1 - u * u), 0), A(-pi * (1 - soft(t, 1.15, 1.45)), 0, 0) * A(0, pi * (1 - soft(t, 1.15, 1.45)), 0), s * 0.5), if u < 1 then "air" else "joy"
	end
end }

-- Несётся издалека прямо на камеру и тормозит в шаге от неё, за ним горит дорога.
E.lava_babirusa = { time = 2.7, cam = { { 0, 0.05, 0.35, 1.05, 0.45 }, { 1.6, 0.05, 0.3, 1.05, 0.5 } }, play = function(e: any): Move
	local r = e.R
	local path: { any } = { { 0, V3(-6, -3, 120) }, { 0.95, V3(0, -3, r + 8) }, { 1.2, V3(0, 0, r * 0.5), 3 }, { 1.55, V3(0, 0, -r * 0.55) }, { 1.8, V3(0, 0, -r * 0.55) }, { 2.2, V3(0, 0, 0), 2.5 } }
	local last, n = V3(0, 0, 999), 0
	e:cue(1.2, function()
		e:boom(1.4, "land", 0.8)
	end)
	e:cue(1.5, function()
		e:boom(2.4, "crash", 0.9)
		e:burst(V3(0, 0.5, -r * 0.6), 22, c("FF7A2E"), 26, 0.9)
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = e:walk(t, dt, path)
		local p = at.Position
		if t < 1.55 and (p - last).Magnitude > 4 then
			last = p
			local fire = e:box(V3(3.2, 0.3, 4.4), CF(p.X, if p.Z > r then -2.7 else 0.12, p.Z) * A(0, rnd() - 0.5, 0), if rnd() < 0.5 then c("FF6A1F") else c("FFB02E"), true)
			local tongue = e:shard(V3(1.2, 4, 1.2), CF(), if n % 3 == 0 then c("FFD05A") else c("FF8A2E"), true)
			n += 1
			local side = (if n % 2 == 0 then -1 else 1) * (2.2 + rnd() * 1.6)
			e:live(function(now: number)
				local u = 1 - ramp(now, t + 0.4, t + 1.3)
				fire.Size = V3(6.4 * u + 0.05, 0.3, 4.4 * u + 0.05)
				local high = (e.tall * 0.42 + sin(now * 20 + p.Z) * 1.4) * u * ramp(now, t, t + 0.15)
				tongue.Size = V3(1.2 * u + 0.05, high + 0.05, 1.2 * u + 0.05)
				e:put(tongue, CF(p.X + side, (if p.Z > r then -2.7 else 0) + high / 2, p.Z) * A(0, now * 3, 0))
			end)
		end
		if t > 1.55 and t < 2.2 then
			-- Пятится, не отворачиваясь.
			return CF(p) * A(if t < 1.8 then -0.12 * arc(t, 1.55, 1.8) else 0, 0, 0), if t < 1.8 then "idle" else "air", 0
		end
		return at, if t > 2.2 then "roar" else mood, speed
	end
end }

-- Три росчерка когтей по базальтовой стене, стена разваливается.
E.magma_therizino = { time = 3.6, cam = { { 0, 0.2, 0.45, 1.05, 0.5 }, { 1.5, 0.05, 0.4, 0.95, 0.5 }, { 2.1, 0.35, 0.28, 1.1, 0.5 } }, play = function(e: any): Move
	local h, w, z = e.tall * 1.12, e.wide * 1.25, -e.size * 0.62
	local cols = {}
	for i = 1, 8 do
		local k = w / 8
		local high = h * (0.86 + (i * 5 % 4) * 0.06)
		cols[i] = { e:box(V3(k * 1.05, high, k * 1.3), CF(), c("4E434F"):Lerp(BLACK, i % 3 * 0.12)), e:box(V3(k * 0.95, 0.5, k * 1.1), CF(), c("7A6672")), (i - 4.5) * k, high }
	end
	for i, at in { 0.5, 0.95, 1.4 } do
		local lean = if i == 2 then -0.75 else 0.75
		e:cue(at, function()
			e:boom(1.2 + i * 0.4, "crash", 1.5 - i * 0.15)
			for k = -1, 1 do
				local at = CF(k * w * 0.13 + (i - 2) * w * 0.1, h * 0.5, z - w * 0.09) * A(0, 0, lean)
				for j = -2, 2 do
					local mark = e:box(V3(0.95 - math.abs(j) * 0.32, h * 0.22, 0.5), at * CF(-j * j * h * 0.018, j * h * 0.19, 0) * A(0, 0, j * 0.19), if i == 3 then c("FFF0B0") else c("FF7A2E"), true)
					e:gone(mark, 1.85)
				end
			end
			e:burst(V3((i - 2) * 3, h * 0.6, z - 2), 10, c("FF8A3D"), 22, 0.6)
		end)
	end
	e:cue(1.85, function()
		e:boom(3, "smash", 0.65)
		e:burst(V3(0, h * 0.5, z), 26, c("5A4A56"), 26, 1.6)
	end)
	return function(t: number): ...any
		for i, p in cols do
			local side = if i <= 4 then -1 else 1
			local u = ramp(t, 1.8 + math.abs(i - 4.5) * 0.05, 2.5) ^ 1.7
			local lift = soft(t, 2.5, 3.1)
			local at = CF(p[3] + side * u * w * 0.2, -lift * 6, z) * A(0, 0, -side * u * 1.5) * A(0, i * 0.4 * u, 0)
			e:put(p[1], at * CF(0, p[4] / 2, 0))
			e:put(p[2], at * CF(0, p[4] + 0.2, 0))
		end
		return CF(0, 0, 3 * (1 - soft(t, 1.9, 2.4))), if t > 1.95 then "roar" else "idle"
	end
end }

-- Тень растёт на полу, дракон падает сверху, помост трескается, вокруг встаёт огонь.
E.inferno_dragon = { time = 4.6, cam = { { 0, 0.3, 0.8, 0.8, 0.05 }, { 1.2, 0.2, 0.7, 0.9, 0.2 }, { 1.45, 0.1, 0.12, 1.05, 0.75 }, { 2.6, 0.4, 0.2, 1.1, 0.5 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	local shade = e:disc(1, 0.12, CF(0, 0.1, 0), c("2A1414"))
	local HIT = 1.6
	local fires = {}
	for i = 1, 14 do
		fires[i] = e:prop("lava_bit2", h * (0.24 + i * 5 % 4 * 0.05), CF())
	end
	local cracks = {}
	for i = 1, 9 do
		local a = i / 9 * TAU + rnd() * 0.3
		for k = 1, 3 do
			cracks[#cracks + 1] = { e:box(V3(0.7 - k * 0.14, 0.14, r * 0.3), CF(0, -20, 0), c("FFB02E"), true), CF(polar(a + (k % 2) * 0.12, r * (k * 0.29 - 0.08), 0.1)) * A(0, a + (k % 2 - 0.5) * 0.6, 0) }
		end
	end
	local light = e:glow(V3(0, h * 0.3, -r * 0.6), c("FF7A2E"), 50, 0)
	e:cue(0.9, function()
		e:boom(0.5, "wild", 0.6)
	end)
	e:cue(HIT, function()
		e:boom(5, "crash", 0.6)
		e:flash(c("FFB02E"))
		e:burst(V3(0, 0, 0), 30, c("8A4A3A"), 36, 1.5)
	end)
	e:wave(HIT, c("FFD27A"), r * 1.5)
	return function(t: number): ...any
		local s = r * 0.8 * soft(t, 0, HIT) * (1 - soft(t, HIT, HIT + 0.3))
		shade.Size = V3(0.12, s * 2 + 0.05, s * 1.5 + 0.05)
		light.Brightness = 3 * arc(t, HIT, 4.2)
		for _, k in cracks do
			if t >= HIT then
				e:put(k[1], k[2])
			end
		end
		for i, f in fires do
			local a = i / 14 * TAU
			local begin = HIT + 0.12 + (i % 7) * 0.05
			local u = pop(t, begin, begin + 0.3) * (1 - soft(t, 3.1 + i % 3 * 0.15, 3.8))
			e:put(f, CF(polar(a, r * 0.98, -h * 0.6 * (1 - u) + 0.5 * sin(t * 19 + i * 2))) * A(0.12 * sin(t * 13 + i), a + t * 1.5, 0.12 * sin(t * 17 + i * 3)))
		end
		if t < HIT - 0.55 then
			return nil
		end
		local u = ramp(t, HIT - 0.55, HIT)
		return about(V3(0, h * 2.6 * (1 - u ^ 1.5), r * 1.5 * (1 - u)), A(-1.1 * (1 - soft(u, 0.6, 1)), 0, 0), h * 0.3), if t < HIT then "air" elseif t < HIT + 0.35 then "idle" else "roar"
	end
end }

return E
