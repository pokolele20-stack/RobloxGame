--!strict
-- Появления: Снег и лес. Приёмы и правила в docs/hatch.md.
local Kit = require(script.Parent.Parent.ActKit)
local V3, A, CF, rnd, sin, cos, pi, TAU, WHITE, BLACK = Vector3.new, CFrame.Angles, CFrame.new, math.random, math.sin, math.cos, math.pi, math.pi * 2, Color3.new(1, 1, 1), Color3.new()
local c, ramp, soft, pop, arc, about, polar = Kit.c, Kit.ramp, Kit.soft, Kit.pop, Kit.arc, Kit.about, Kit.polar
type Move = Kit.Move

local E: { [string]: Kit.Act } = {}

-- Из чаши торчат уши, потом любопытная мордочка. Огляделся, прыгнул, два подскока, чихнул и удивился сам.
E.frost_jerboa = { time = 3.1, bowl = true, hero = { turn = 0.34, high = 0.34, look = 0.35, see = 1.52 }, shots = {
	{ t = 0, turn = 0.2, high = 0.52, look = 0.36, see = 0.74, on = 0 },
	{ t = 0.95, turn = 0.02, high = 0.5, look = 0.44, see = 0.7, on = 0 },
	{ t = 1.5, turn = 0.16, high = 0.35, look = 0.45, see = 1.6, on = 0.7 },
	{ t = 2.1, turn = 0.26, high = 0.32, look = 0.36, see = 1.35 },
}, play = function(e: any): Move
	local h = e.tall
	local bowl = 2.5 -- на чём стоит внутри чаши
	local far = h * 0.62
	local play = e:path({
		{ 0, 0, 0.2, y = bowl - 2.4, yaw = -0.35 },
		{ 0.34, 0, 0.2, y = bowl - 1.05, yaw = -0.35 },
		{ 0.6, 0, 0.2, y = bowl + 0.45, yaw = -0.1 },
		{ 1.1, 0, 0.2, y = bowl + 0.3, yaw = 0.2 },
		{ 1.48, far, -1.2, how = "leap", high = h * 0.42, yaw = -0.9, sink = 0.24, set = 0.16 },
		{ 1.62, far, -1.2, yaw = 0.7 },
		{ 1.88, far * 0.42, -1.5, how = "leap", high = h * 0.2, yaw = 1, sink = 0.1, set = 0.12 },
		{ 1.98, far * 0.42, -1.5, yaw = 0.6 },
		{ 2.24, 0, 0, how = "leap", high = h * 0.16, yaw = 0.12, sink = 0.1, set = 0.3 },
		{ 4, 0, 0, yaw = 0.12 },
	}, 1.12, 1.42, { 0.1, 0.7, e.cub * 1.35 })
	-- Уши: сначала дёргаются одни они, потом голова.
	e:pose({ { 0, { ears = -0.5 } }, { 0.2, { ears = 0.5 } }, { 0.28, { ears = -0.2 } }, { 0.36, { ears = 0.5 } }, { 0.5, { ears = 0.2 } }, { 1.6, {} } })
	e:act_("look", 0.6, 0.32, 0.9, 1)
	e:act_("look", 0.84, 0.3, 0.9, -1)
	local sneeze = e:act_("sneeze", 2.36, 0.95, 1.25)
	e:act_("tilt", 3.2, 1, 0.9, 1)
	e:cue(0.2, function()
		e:boom(0, "tame", 1.5)
	end)
	e:cue(1.12, function()
		e:shatter()
		e:boom(0.7, "jump", 1.3)
		e:gust(V3(0, 0, 0), 0.25)
	end)
	for i, at in { 1.48, 1.88, 2.24 } do
		e:cue(at, function()
			local p = e.here
			e:puff_(V3(p.X, 0, p.Z), 8, 2.4 - i * 0.3, 12)
			e:spray(V3(p.X, 0, p.Z), V3(if i == 1 then 9 else -7, 0, -4), 6 - i, 0.55)
			e:boom(0.35, "land", 1.5 + i * 0.12)
		end)
	end
	e:cue(sneeze, function()
		e:boom(0.4, "treat", 1.6)
		local nose = (e.stage:Inverse() * e.rig:node("Head")).Position
		e:puff_(nose + V3(0.6, -0.4, -1.4), 7, 1.6, 9, WHITE)
		e:gust(nose, 0.3)
	end)
	return function(t: number, dt: number): ...any
		return play(t, dt)
	end
end }

-- Скала поднимает хозяина, он спрыгивает с неё.
E.snow_markhor = { time = 2.7, cam = { { 0, 0.5, 0.3, 1.1, 0.5 }, { 1, 0.2, 0.3, 1.3, 0.95 }, { 1.5, 0.3, 0.3, 1.15, 0.6 } }, play = function(e: any): Move
	local h, z = e.tall * 0.95, e.R * 0.55
	local rock = e:prop("snow_s", h * 1.75, CF(0, -60, z))
	local near = { e:prop("snow_s", h * 1.1, CF(0, -60, z)), e:prop("snow_s", h * 0.8, CF(0, -60, z)) }
	for i = 0, 3 do
		e:cue(0.1 + i * 0.22, function()
			e:boom(1, "step", 0.7)
			e:burst(V3(rnd() * 8 - 4, 0, z - 5), 5, c("BFD6EE"), 16)
		end)
	end
	e:cue(1.75, function()
		e:boom(1.8, "land", 0.8)
		e:burst(V3(0, 0, 0), 12, WHITE, 20)
	end)
	e:wave(1.75, WHITE, e.R)
	return function(t: number, dt: number): ...any
		local down = soft(t, 1.9, 2.6) * h * 1.6
		local up = h * pop(t, 0.05, 0.9)
		e:put(rock, CF(0, up - h * 1.75 - down, z))
		for i, p in near do
			local k = h * (0.75 - i * 0.22)
			e:put(p, CF((if i == 1 then -1 else 1) * h * 0.62, k * pop(t, 0.1 + i * 0.15, 0.8 + i * 0.15) - h * (1.4 - i * 0.3) - down, z - 1) * A(0, i * 2, 0))
		end
		local u = ramp(t, 1.3, 1.75)
		return CF(0, (up - 0.7) * (1 - u) + arc(t, 1.3, 1.75) * h * 0.4, z * (1 - u)), if u > 0 and u < 1 then "air" elseif t > 1.8 then "joy" else "idle"
	end
end }

-- Полынья: рог режет воду по кругу, потом зверь вылетает целиком.
E.frost_narwhal = { far = 1.12, time = 3.3, cam = { { 0, 0.2, 0.55, 0.85, 0.1 }, { 1.4, 0.3, 0.4, 0.95, 0.2 }, { 2, 0.4, 0.2, 1.15, 0.8 } }, play = function(e: any): Move
	local r, len, mid = e.R * 0.62, e.long, e.size * 0.5
	local pool = e:disc(r, 0.2, CF(0, 0.1, 0), c("1F8FE0"), true)
	local rim = e:disc(r * 0.8, 0.22, CF(0, 0.13, 0), c("57C8FF"), true)
	local floes = {}
	for i = 1, 10 do
		floes[i] = e:prop("snow_bit1", 2.2 + rnd() * 1.4, CF())
	end
	local function splash(at: Vector3, n: number)
		e:burst(at, n, c("8FDCFF"), 26, 1.1)
	end
	e:cue(1.75, function()
		splash(V3(0, 0, 0), 30)
		e:boom(2.4, "smash", 1.2)
	end)
	e:wave(1.75, WHITE, e.R * 1.2)
	return function(t: number): ...any
		local close = 1 - soft(t, 2.4, 2.9)
		pool.Size, rim.Size = V3(0.2, r * 2 * close, r * 2 * close), V3(0.22, r * (1.5 + 0.16 * sin(t * 9)) * close, r * (1.5 + 0.16 * sin(t * 9)) * close)
		for i, p in floes do
			local a = i / 10 * TAU
			e:put(p, CF(polar(a, r + 0.6, -4 * (1 - close) - 3 * (1 - pop(t, i * 0.02, 0.2 + i * 0.02)))) * A(0, a, 0))
		end
		if t < 1.35 then
			-- Над водой только рог.
			local a = t * 4.6
			local y = -len * 0.5 + len * 0.3 * soft(t, 0, 0.3) * (1 - soft(t, 1.1, 1.35))
			return about(polar(a, r * 0.55, y - mid), A(0, a + pi / 2, 0) * A(1.25, 0, 0), mid), "run", 40
		end
		local up = ramp(t, 1.6, 2.7)
		local y = if up <= 0 then -len else -len * 0.6 + (len * 0.6 + e.tall * 0.9) * sin(up * pi * 0.62) - e.tall * 0.83 * soft(t, 2.2, 2.7)
		return about(V3(0, math.max(y, if up > 0.6 then 0 else -99), 0), A(0, TAU * soft(t, 1.7, 2.7), 0) * A(1.45 * (1 - soft(t, 1.9, 2.7)), 0, 0), mid), if t > 2.7 then "roar" else "run", if t > 2.7 then 0 else 40
	end
end }

-- Глыба льда с тенью внутри: три толчка, и лёд разлетается.
E.frost_mammoth = { time = 4, cam = { { 0, 0.5, 0.35, 1.05, 0.5 }, { 2.1, 0.15, 0.3, 0.8, 0.55 }, { 2.4, 0.3, 0.25, 1.1, 0.5 } }, play = function(e: any): Move
	local size = V3(e.wide * 1.15, e.tall * 1.06, e.long * 0.95)
	local ice = {}
	for i, k in { 1, 0.94 } do
		ice[i] = e:box(size * V3(0.9, 0.86, 0.9) * k, CF(0, size.Y * 0.43 * k, 0) * A(0, (i - 1) * 0.3, 0), if i == 1 then c("9ADCFF") else c("D6F3FF"))
		ice[i].Transparency = if i == 1 then 0.35 else 0.55
		e:gone(ice[i], 2.3)
	end
	-- Грани вокруг глыбы: высокие спереди ниже, чтобы зверя внутри было видно.
	for i = 1, 14 do
		local a = i / 14 * TAU
		local high = size.Y * (0.62 + i * 5 % 7 * 0.09) * (if cos(a) < -0.2 then 0.5 else 1)
		local p = e:shard(V3(size.X * 0.34, high, size.X * 0.3), CF(sin(a) * size.X * 0.5, high * 0.46, cos(a) * size.Z * 0.5) * A(0, a + pi * 0.75, 0) * A(0.1, 0, 0.1), c(if i % 2 == 0 then "BDE9FF" else "8FD4FA"))
		p.Transparency = if i % 3 == 0 then 0.1 else 0.3
		e:gone(p, 2.3)
	end
	local hits = { 0.7, 1.3, 1.9 }
	for i, at in hits do
		e:cue(at, function()
			e:boom(1.2 + i * 0.5, "crack", 0.55 + i * 0.1)
			local x, y = (i - 2) * size.X * 0.22, size.Y * 0.2
			for k = 1, 6 do
				local nx, ny = x + (rnd() - 0.5) * size.X * 0.24, y + size.Y * 0.12
				local from, to = V3(x, y, -size.Z * 0.505), V3(nx, ny, -size.Z * 0.505)
				e:gone(e:box(V3(0.4, 0.4, (to - from).Magnitude + 0.3), CFrame.lookAt((from + to) / 2, to), WHITE, true), 2.3)
				x, y = nx, ny
			end
		end)
	end
	e:cue(2.3, function()
		e:boom(4, "smash", 0.7)
		e:flash(c("BFEFFF"))
		for _ = 1, 34 do
			local at = V3((rnd() - 0.5) * size.X, rnd() * size.Y, (rnd() - 0.5) * size.Z)
			local k = 1.4 + rnd() * 2.6
			e:toss(e:shard(V3(k, k * 1.3, k * 0.7), CF(at) * A(rnd() * 6, rnd() * 6, 0), c("A8E2FF"):Lerp(WHITE, rnd() * 0.6)), V3(at.X * 3, 12 + rnd() * 26, at.Z * 3))
		end
	end)
	e:wave(2.3, WHITE, e.R * 1.3)
	return function(t: number): ...any
		local shake = 0
		for _, at in hits do
			shake += math.exp(-math.max(0, t - at) * 7) * (if t > at then 1 else 0)
		end
		return CF(sin(t * 60) * 0.25 * shake, 0, 0), if t > 2.3 then "roar" else "idle", 0, t < 2.3
	end
end }

-- Клубок из чешуи вкатился, подпрыгнул и раскрылся.
E.leaf_pangolin = { far = 1.06, time = 1.9, cam = { { 0, -0.1, 0.45, 1.2, 0.4 } }, play = function(e: any): Move
	local s, r = e.size * 0.8, e.R
	local ball = { { e:ball(V3(s, s, s), CF(), c("3F8F3A")), CF() } }
	for i = 1, 22 do
		local a, b = i * 2.4, math.asin((i - 11.5) / 11.5)
		local at = A(0, a, 0) * A(b, 0, 0) * CF(0, 0, -s * 0.47) * A(0.5, 0, 0)
		table.insert(ball, { e:box(V3(s * 0.3, s * 0.36, s * 0.08), CF(), (if i % 3 == 0 then c("E8C84A") else c("5FB84A")):Lerp(BLACK, i % 4 * 0.05)), at })
	end
	for _, b in ball do
		e:gone(b[1], 1.12)
	end
	for i = 1, 4 do
		e:cue(i * 0.17, function()
			e:burst(V3(r * (1.1 - i * 0.28), 0.5, 0), 3, c("6FC24E"), 12, 0.6)
			e:boom(0.2, "step", 1.3)
		end)
	end
	e:cue(1.12, function()
		e:burst(V3(0, s * 1.3, 0), 22, c("5FB84A"), 24, 0.9)
		e:boom(1, "hatch", 1.3)
	end)
	return function(t: number): ...any
		local x = (r + 7) * (1 - soft(t, 0, 0.8))
		local y = arc(t, 0.8, 1.4) * s * 0.75
		if t < 1.12 then
			local at = CF(x, s / 2 + y, 0) * A(0, pi / 2, 0) * A(-x / s * 2, 0, 0)
			for _, b in ball do
				e:put(b[1], at * b[2])
			end
			return nil
		end
		return CF(0, y, 0), if t < 1.4 then "air" else "joy"
	end
end }

-- Папоротник вырос стеной, расступился, а он там стоял всё это время.
E.moss_shoebill = { time = 2.7, cam = { { 0, 0.1, 0.4, 1.1, 0.4 }, { 1.2, 0, 0.42, 0.95, 0.55 }, { 2, 0.05, 0.42, 0.85, 0.6 } }, play = function(e: any): Move
	local h = e.tall
	local ferns = {}
	for i = 1, 7 do
		local x = (i - 4) * h * 0.22
		ferns[i] = { e:prop("pine_b", h * (0.95 + i % 3 * 0.12), CF(0, -60, 0)), x, -h * (0.42 + i % 2 * 0.14), i }
	end
	for i = 1, 7 do
		e:cue(i * 0.09, function()
			e:boom(0.25, "step", 1.2)
		end)
	end
	e:cue(1.25, function()
		e:boom(0.4, "near", 0.6)
	end)
	e:cue(1.95, function()
		e.rig.anim.want, e.rig.anim.next = "flare", e.rig.anim.t
	end)
	return function(t: number): ...any
		for _, f in ferns do
			local up = pop(t, f[4] * 0.09 - 0.05, f[4] * 0.09 + 0.3)
			local side = if f[2] < 0 or f[4] == 4 then -1 else 1
			local out = soft(t, 1.15, 1.6)
			e:put(f[1], CF(f[2] + side * out * h * 1.05, -h * 1.3 * (1 - up) - h * 1.6 * soft(t, 1.4, 2.1), f[3]) * A(0, f[4], 0) * A(0, 0, -side * out * 0.7))
		end
		return CF(), "idle"
	end
end }

-- Из земли показалась роща, под ней оказалась черепаха.
E.grove_tortoise = { time = 3.4, cam = { { 0, 0.6, 0.6, 0.85, 0.2 }, { 2.2, 0.2, 0.3, 1.05, 0.5 } }, play = function(e: any): Move
	local h, w = e.tall, math.max(e.wide, e.long) * 0.5
	local soil = {}
	for i = 1, 16 do
		local a = i / 16 * TAU
		local k = 1.6 + rnd() * 1.6
		soil[i] = { e:shard(V3(k * 1.4, k, k), CF(0, -20, 0), c("7A5636"):Lerp(c("4FA84A"), if i % 3 == 0 then 0.8 else rnd() * 0.2)), a, k }
	end
	local pit = e:disc(w, 0.16, CF(0, 0.08, 0), c("4A3222"))
	for i = 0, 6 do
		e:cue(0.4 + i * 0.3, function()
			e:boom(0.9, "step", 0.55)
			e:burst(polar(rnd() * TAU, w * 0.8), 5, c("8A623E"), 16)
		end)
	end
	return function(t: number): ...any
		local up = soft(t, 0.2, 2.4)
		local pw = w * 2 * soft(t, 0, 0.5) * (1 - soft(t, 2.7, 3.2)) + 0.05
		pit.Size = V3(0.16, pw, pw)
		for _, s in soil do
			e:put(s[1], CF(polar(s[2], w * (0.75 + 0.35 * up), -s[3] + s[3] * 1.4 * soft(t, 0.05, 0.6) - s[3] * 1.6 * soft(t, 2.5, 3.1))) * A(0.4, s[2], up * 0.6))
		end
		return CF(sin(t * 40) * 0.12 * (1 - up), -h * 1.02 * (1 - up), 0) * A(0.1 * (1 - up), 0, 0), if t > 2.5 then "roar" else "idle"
	end
end }

-- Огни зажигаются парами, олень проходит между ними, огни садятся ему на рога.
E.spirit_stag = { time = 4.4, cam = { { 0, 0, 0.3, 1.05, 0.45 }, { 3, 0.12, 0.28, 0.95, 0.55 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	e.rig.gait = "walk"
	local lamps = {}
	for i = 0, 9 do
		local side, row = if i % 2 == 0 then -1 else 1, math.floor(i / 2)
		local at = V3(side * e.wide * (0.62 + row * 0.03), h * (0.4 + (row % 2) * 0.18), r + 6 - row * (r + 14) / 4)
		local ball = e:ball(V3(2.2, 2.6, 2.2), CF(at), c("4A5A4A"))
		local light = e:glow(at, c("FFE7A0"), 18, 0)
		lamps[i + 1] = { ball, at, light, 0.25 + row * 0.35, e:box(V3(1.3, 0.4, 1.3), CF(at + V3(0, 1.5, 0)), c("5A3A28")) }
		e:cue(0.25 + row * 0.35, function()
			ball.Material, ball.Color, light.Brightness = Enum.Material.Neon, c("FFE08A"), 1.4
			e:boom(0.1, "coin", 0.6 + row * 0.12)
		end)
		e:gone(ball, 3.6)
		e:gone(lamps[i + 1][5], 3.6)
	end
	e:cue(3.6, function()
		e:flash(c("FFE7A0"))
		e:burst(V3(0, h * 0.85, -1), 24, c("FFE08A"), 26, 0.8)
		e:boom(1.4, "egg")
	end)
	return function(t: number, dt: number): ...any
		for i, l in lamps do
			local u = soft(t, 2.9, 3.6)
			local at = l[2]:Lerp(V3((i - 5.5) * 0.5, h * 0.85, -h * 0.1), u) + V3(0, sin(t * 2 + i) * 0.4 + 4 * u * (1 - u) * 5, 0)
			e:put(l[1], CF(at))
			e:put(l[5], CF(at + V3(0, 1.5, 0)))
			l[3].Parent.CFrame = l[1].CFrame
			if u >= 1 then
				l[3].Enabled = false
			end
		end
		if t > 3 then
			return CF(), if t > 3.6 then "roar" else "idle"
		end
		return e:walk(t, dt, { { 0.3, V3(0, -3.2, r + 14) }, { 1.35, V3(0, -3.2, r + 4) }, { 1.65, V3(0, 0, r - 1), 2 }, { 2.95, V3(0, 0, 0) }, { 3, V3(0, 0, 0) } })
	end
end }

return E
