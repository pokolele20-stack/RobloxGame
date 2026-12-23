--!strict
-- Появления: Особые и секретные. Приёмы и правила в docs/hatch.md.
local Kit = require(script.Parent.Parent.ActKit)
local V3, A, CF, rnd, sin, pi, TAU, WHITE, BLACK = Vector3.new, CFrame.Angles, CFrame.new, math.random, math.sin, math.pi, math.pi * 2, Color3.new(1, 1, 1), Color3.new()
local hump, Sound = Kit.hump, require(script.Parent.Parent.Sound)
local c, ramp, soft, pop, arc, polar = Kit.c, Kit.ramp, Kit.soft, Kit.pop, Kit.arc, Kit.polar
type Move = Kit.Move

local E: { [string]: Kit.Act } = {}

-- Молния раскалывает яйцо. Волк вылетает боком, тормозит в снегу, рычит в лицо, подходит и воет: гроза отвечает.
E.storm_wolf = { time = 4.9, hero = { turn = 0.5, high = 0.1, look = 0.355, see = 1.37 }, shots = {
	-- Бросок в профиль: камера низко и сбоку, волк летит через кадр.
	{ t = 0, turn = 0.15, high = 0.1, look = 0.26, see = 1.0, on = 0.55 },
	{ t = 0.62, turn = 0.05, high = 0.09, look = 0.3, see = 1.15, on = 0.95 },
	{ t = 1.25, turn = -0.1, high = 0.1, look = 0.3, see = 1.02 },
	-- Морда крупно: оскал и глаза.
	{ t = 1.45, turn = 0.3, high = 0.2, look = -0.02, see = 0.6, node = "Head", fov = 34, cut = true },
	{ t = 2.35, turn = 0.12, high = 0.24, look = 0.0, see = 0.44, node = "Head", fov = 34 },
	-- Идёт на зрителя, камера у самых лап.
	{ t = 2.4, turn = 0.1, high = 0.05, look = 0.36, see = 0.95, on = 0.3, cut = true },
	{ t = 3.2, turn = 0.3, high = 0.05, look = 0.4, see = 0.95, on = 0.8 },
	-- Перед воем камера под самой грудью, на вое отъезжает и открывает всё небо.
	{ t = 3.75, turn = 0.42, high = 0.08, look = 0.45, see = 0.88 },
	{ t = 4.1, turn = 0.45, high = 0.09, look = 0.45, see = 0.96 },
}, play = function(e: any): Move
	local h = e.tall
	local side, back = h * 0.34, h * 0.36
	local blue, pale = c("5CE8FF"), c("DDF9FF")
	e.world.want, e.world.light = 0.3, 0.3
	-- Из скорлупы боком через кадр, юз с разворотом, припал, шаги к середине, вой.
	local stops = {
		{ 0, 0, 0, yaw = 1.5, y = 1.2 },
		{ 0.62, side, back * 0.75, how = "leap", high = h * 0.2, yaw = -1.35, sink = 0.01, set = 0.42 },
		{ 1.12, side + h * 0.14, back, how = "slide", yaw = 0.05 },
		{ 2.35, side + h * 0.14, back, yaw = 0.1 },
		{ 3.35, 0, 0, yaw = 0.45 },
		{ 4.2, 0, 0, yaw = 0.4 },
	}
	stops[1].yaw = -1.5
	local play = e:path(stops, 0, 0.5)
	local land = V3(side, 0, back * 0.75)
	e:cue(0.02, function()
		e:puff_(V3(0, 0, 0), 10, 4, 18)
	end)
	e:cue(0.6, function()
		e:slam(land, 1.15, "crash")
	end)
	for i = 0, 4 do
		e:cue(0.66 + i * 0.07, function()
			local p = e.here
			e:spray(V3(p.X + h * 0.12, 0, p.Z - 1), V3(14 - i * 2, 0, -5), 4, 1.1 - i * 0.12)
			e:puff_(V3(p.X + h * 0.1, 0, p.Z), 3, 3 - i * 0.3, 12)
		end)
	end
	e:act_("crouch", 0.98, 1.5, 1)
	e:act_("roar", 1.42, 1.05, 0.85, -1)
	e:cue(1.72, function()
		e:boom(0.8, "roar", 1.25)
	end)
	e:act_("shake", 2.25, 0.6, 0.35)
	-- После воя голова поворачивается к зрителю, тело остаётся вполоборота.
	e:pose({ { 0, {} }, { 4.6, {} }, { 5.3, { look = -0.75, chestY = -0.12 } } })
	local cry = e:act_("howl", 3.2, 2.1, 1.15)
	local bolts = Kit.bolts(e, { V3(-h * 0.95, 0, h * 1.7), V3(h * 1.05, 0, h * 1.5), V3(h * 0.1, 0, h * 2.1), V3(0, 0, 0.4) }, h * 2.6, blue)
	-- Молния бьёт в яйцо в миг раскрытия, потом далеко за спиной, на вое сразу две.
	bolts(4, 0)
	bolts(3, 1.62)
	bolts(1, cry - 0.02)
	bolts(2, cry + 0.16)
	e:cue(0, function()
		e:flash(pale)
		e:boom(1.8, "crash", 0.9)
	end)
	e:cue(cry - 0.02, function()
		e:boom(1.6, "roar", 0.62)
		Sound.play("crash", 0.7)
		e:gust(V3(0, 0, -4), 0.6)
		e:slam(V3(0, 0, 0), 0.8, "zone")
		e:flash(pale)
		e.world.want = 1
	end)
	local eyes = e:glow(V3(0, h * 0.5, 0), blue, h * 0.8, 0)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		if t < cry - 0.05 then
			e.world.want = if t > 1.6 and t < 1.75 then 0.7 else 0.42
		end
		eyes.Parent.CFrame = e.rig:node("Head")
		eyes.Brightness = 2.2 * hump(t, 1.5, 1.75, 2.3, 2.9) + 3 * hump(t, cry - 0.1, cry + 0.1, cry + 0.8, cry + 1.6)
		return at, mood, speed
	end
end }

-- Горка золы, угли разгораются, огонь закручивается вверх, и феникс встаёт из пепла.
E.phoenix = { time = 4.6, cam = { { 0, 0.4, 0.4, 0.75, 0.1 }, { 1.5, 0.3, 0.4, 0.85, 0.2 }, { 2.4, 0.1, 0.25, 1.15, 0.55 } }, play = function(e: any): Move
	local h, s = e.tall, e.size * 0.42
	local ash = {}
	for i = 1, 9 do
		local k = if i == 9 then 1.5 else 0.8 + i % 3 * 0.22
		ash[i] = { e:ball(V3(s * k * 1.4, s * k * 0.8, s * k * 1.4), CF(if i == 9 then Vector3.zero else polar(i / 8 * TAU, s * 0.75)), c("6E6468"):Lerp(c("A89CA0"), i % 4 * 0.22)), s * k }
	end
	local coals = {}
	for i = 1, 16 do
		local a = i * 2.4
		local d = s * 0.95 * math.sqrt(i / 16)
		coals[i] = e:shard(Vector3.one * 0.9, CF(polar(a, d, s * 0.62 * math.sqrt(math.max(0.05, 1.05 - (d / s) ^ 2)))) * A(a, a, 0), c("3A2A2A"), true)
	end
	local flames = {}
	for i = 1, 36 do
		flames[i] = e:shard(V3(1.8, 4.6, 1.8), CF(0, -30, 0), ({ c("FF5A1F"), c("FF9A2E"), c("FFE07A") })[i % 3 + 1], true)
	end
	local light = e:glow(V3(0, 5, -3), c("FF8A2E"), 40, 0)
	for i = 0, 3 do
		e:cue(0.3 + i * 0.3, function()
			e:boom(0.2 + i * 0.1, "feed", 0.7 + i * 0.12)
		end)
	end
	e:cue(1.9, function()
		e:boom(2.6, "nitro", 0.9)
		e:flash(c("FFB02E"))
		e:burst(V3(0, 1, 0), 26, c("8A7E82"), 26, 1.2)
	end)
	return function(t: number): ...any
		local heat = soft(t, 0.2, 1.7)
		local sink = soft(t, 1.9, 2.6)
		for i, a in ash do
			a[1].Size = V3(a[2] * (1.4 + sink * 0.8), a[2] * 0.8 * (1 - sink * 0.85), a[2] * (1.4 + sink * 0.8)) * (1 + 0.03 * heat * sin(t * 26 + i))
		end
		for i, p in coals do
			local on = math.clamp(heat * 1.6 - i % 5 * 0.12 + 0.2 * sin(t * 9 + i), 0, 1)
			p.Color = c("3A2A2A"):Lerp(if i % 3 == 0 then c("FFD86A") else c("FF6A1F"), on)
			p.Transparency = sink
		end
		light.Brightness = 1.6 * heat + 1.4 * arc(t, 1.9, 4)
		for i, p in flames do
			-- Два витка огня поднимаются вокруг и гаснут наверху.
			local u = (t - 1.45 - i * 0.035) / 1.5
			if u > 0 and u < 1 then
				local k = sin(u * pi)
				p.Size = V3(2.2 * k + 0.05, 6.2 * k + 0.05, 2.2 * k + 0.05)
				e:put(p, CF(polar(u * 10 + (i % 2) * pi, e.wide * (0.16 + 0.24 * u), u * h * 1.15)) * A(0.3, u * 10, 0.4))
			else
				p.Transparency = if u >= 1 then 1 else 0
			end
		end
		if t < 1.9 then
			return nil
		end
		local u = soft(t, 1.9, 3)
		return CF(0, -h * 0.75 * (1 - u) + arc(t, 2.4, 3.6) * h * 0.22, 0) * A(0, TAU * (1 - soft(t, 1.9, 3)), 0), if t > 3.55 then "roar" else "air"
	end
end }

-- Заснеженный холм с ёлками дышит. Это не холм.
E.yeti_king = { time = 6, cam = { { 0, 0.5, 0.55, 1.2, 0.3 }, { 1.7, 0.25, 0.35, 0.95, 0.35 }, { 2.1, 0.02, 0.3, 0.52, 0.42, true }, { 3, 0.02, 0.3, 0.5, 0.42 }, { 3.1, 0.15, 0.12, 1.13, 0.55, true }, { 5, 0.35, 0.18, 1.17, 0.5 } }, play = function(e: any): Move
	local h, w, len = e.tall, e.wide, e.long
	local snow = {}
	for i, p in { { 0, 0.3, 0.12, 1.15, 0.62, 1 }, { -0.36, 0.14, 0.05, 0.7, 0.42, 0.85 }, { 0.36, 0.14, 0.08, 0.72, 0.44, 0.85 }, { 0, 0.1, -0.3, 0.75, 0.22, 0.4 }, { 0.12, 0.5, 0.18, 0.6, 0.3, 0.55 } } do
		snow[i] = { e:ball(V3(p[4] * w, p[5] * h, p[6] * len), CF(), c("EAF4FF"):Lerp(c("BFD8EE"), i % 3 * 0.2)), V3(p[1] * w, p[2] * h, p[3] * len) }
	end
	local trees = {}
	for i, p in { { -0.28, 0.42, 0.1, 0.34 }, { 0.2, 0.62, 0.2, 0.42 }, { 0.42, 0.3, -0.02, 0.28 }, { -0.05, 0.6, 0.3, 0.3 } } do
		trees[i] = { e:prop("snow_a", h * p[4], CF()), V3(p[1] * w, p[2] * h, p[3] * len) }
	end
	local UP = 3.1
	for i = 0, 2 do
		e:cue(1.1 + i * 0.35, function()
			e:boom(0.8 + i * 0.3, "step", 0.5)
			e:burst(V3((i - 1) * w * 0.25, h * 0.5, -len * 0.2), 5, WHITE, 12, 1.3)
		end)
	end
	e:cue(2.35, function()
		e:boom(0.8, "caught", 1.1)
	end)
	e:cue(UP, function()
		e:boom(5, "roar", 0.8)
		e:flash(WHITE)
		for _, s in snow do
			for _ = 1, 9 do
				local at = s[2] + V3(rnd() - 0.5, rnd() * 0.5, rnd() - 0.5) * w * 0.5
				local k = 1.6 + rnd() * 3
				e:toss(e:shard(V3(k, k * 0.8, k), CF(at) * A(rnd() * 6, rnd() * 6, 0), WHITE:Lerp(c("BFD8EE"), rnd())), V3(at.X * 2.2, 20 + rnd() * 34, at.Z * 2.2 - 14))
			end
		end
	end)
	e:wave(UP, WHITE, e.R * 1.6)
	e.rig.anim.onStep = function(at: Vector3)
		e:wave(e.t, c("BFEFFF"), e.R, V3(0, 0.1, -len * 0.3))
		e:boom(3, "land", 0.6)
		local _ = at
	end
	return function(t: number): ...any
		local breath = 1 + 0.035 * sin(t * 3.4) * (1 - soft(t, 1, 1.4))
		local slip = soft(t, 1.1, 2.3)
		local off = ramp(t, UP, UP + 0.9)
		for i, s in snow do
			-- Сугробы сползают с морды, потом их разбрасывает.
			local fall = if i == 4 or i == 1 then slip * h * 0.3 else 0
			s[1].Transparency = if off > 0 then 1 else 0
			e:put(s[1], CF(s[2] * breath - V3(0, fall, 0)))
		end
		for i, s in trees do
			local dir = V3(s[2].X, 0, s[2].Z + 0.1).Unit
			e:put(s[1], CF(s[2] * breath + V3(sin(t * 34 + i) * 0.2 * slip, 0, 0) + dir * off * 70 + V3(0, off * 50 - off * off * 120, 0)) * A(off * 5, i, off * 4))
		end
		local a = e.rig.anim
		a.awake = soft(t, 2.35, 2.6)
		a.ease = if t < UP + 0.6 then 4 else nil
		return CF(), if t < UP then "sleep" else "roar"
	end
end }

-- Облака складываются в лестницу, цилинь спускается по ней, ступени загораются под копытами.
E.celestial_qilin = { time = 6, cam = { { 0, 0.1, 0.5, 1.5, 0.95 }, { 1.4, 0.2, 0.7, 1.35, 1 }, { 3.6, 0.45, 0.3, 1.1, 0.5 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	local steps = {}
	for i = 1, 7 do
		local u = (7 - i) / 6
		local a = 0.9 + u * 2.4
		steps[i] = { at = polar(a, r * (0.35 + u * 1.15), h * 1.05 * u + 0.4), parts = {}, on = 0.9 + i * 0.36, col = Color3.fromHSV((0.1 + i * 0.13) % 1, 0.45, 1) }
		for k = 1, 5 do
			local b = k / 5 * TAU
			steps[i].parts[k] = { e:ball(V3(h * 0.26, h * 0.1, h * 0.22), CF(), if k % 2 == 0 then WHITE else c("FFF0D0")), polar(b, h * 0.13, -h * 0.04) }
		end
		steps[i].plate = e:disc(h * 0.2, 0.35, CF(), steps[i].col, true)
		e:cue(steps[i].on, function()
			e:boom(0.4, "coin", 0.7 + i * 0.1)
			e:burst(steps[i].at, 6, steps[i].col, 14, 0.7)
		end)
	end
	local path: { any } = { { 0.9, steps[1].at + V3(0, 0, 14) } }
	for i, s in steps do
		path[i + 1] = { s.on, s.at + V3(0, 0.3, 0), h * 0.12 }
	end
	path[9] = { 3.95, V3(0, 0, 0), h * 0.3 }
	e:cue(3.95, function()
		e:boom(2.4, "land", 0.8)
		e:flash(c("FFE7A0"))
		e:burst(V3(0, 0, 0), 24, c("FFE08A"), 30, 1)
	end)
	e:wave(3.95, c("FFE7A0"), r * 1.4)
	return function(t: number, dt: number): ...any
		for i, s in steps do
			local come = pop(t, i * 0.09, i * 0.09 + 0.5)
			local leave = soft(t, s.on + 0.5, s.on + 1.1)
			local at = s.at + V3((1 - come) * (if i % 2 == 0 then 50 else -50), -math.exp(-math.max(0, t - s.on) * 8) * (if t > s.on then 0.9 else 0) + leave * 3, 0)
			for _, p in s.parts do
				p[1].Size = V3(h * 0.26, h * 0.1, h * 0.22) * (1 - leave) + Vector3.one * 0.02
				e:put(p[1], CF(at + p[2] * (1 - leave)))
			end
			s.plate.Size = V3(0.35, h * 0.4 * (1 - leave) + 0.02, h * 0.4 * (1 - leave) + 0.02)
			s.plate.Transparency = if t < s.on then 1 else 0
			e:put(s.plate, CF(at + V3(0, 0.05, 0)))
		end
		if t < 0.95 then
			return nil
		end
		local at, mood, speed = e:walk(t, dt, path)
		return at, if t > 4 then "roar" else mood, speed
	end
end }

-- Чёрная дыра затягивает обломки. Из неё, лапа за лапой, выходит тараск.
E.void_tarasque = { time = 6.2, cam = { { 0, 0.35, 0.5, 1.25, 0.45 }, { 2.4, 0.1, 0.35, 1.05, 0.45 }, { 2.6, 0.02, 0.1, 0.8, 0.4, true }, { 4.4, 0.2, 0.18, 1, 0.5 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	local big = math.max(h * 0.72, e.long * 0.56)
	local mid = V3(0, h * 0.42, r * 0.75)
	-- Дыра: чёрная середина с мягким краем, горящий ободок, наклонные кольца света и пыль, которую затягивает.
	local far, halo, hole = e:orb("glow", c("7A2BFF"), 1), e:orb("glow", c("FFB4EE"), 1), e:orb("glow", BLACK, 1)
	local core = e:orb("glow", BLACK, 1)
	local rims = {}
	for i, hue in { "FFE0A8", "FF6BF2", "8F6BFF" } do
		rims[i] = e:film("ring", c(hue))
	end
	local ring = {}
	for i = 1, 34 do
		ring[i] = { e:orb(if i % 4 == 0 then "star" else "glow", ({ c("FF6BF2"), c("8F6BFF"), c("FFE0A8") })[i % 3 + 1], 1), i * 2.4, 1.05 + rnd() * 0.6, big * (0.07 + rnd() * 0.12) }
	end
	local junk = {}
	for i = 1, 14 do
		junk[i] = { if i % 3 == 0 then e:prop("space_bit1", 3, CF()) else e:shard(V3(2, 1.4, 1.8) * (0.7 + rnd()), CF(), e.zone.ground:Lerp(e.zone.edge, rnd() * 0.5)), i * 2.4, 0.5 + rnd() * 1.6 }
	end
	for i = 0, 4 do
		e:cue(0.2 + i * 0.45, function()
			e:boom(0.6 + i * 0.3, "wild", 0.45 + i * 0.04)
		end)
	end
	for i = 0, 3 do
		e:cue(2.9 + i * 0.42, function()
			e:boom(1.6, "step", 0.45)
		end)
	end
	e:cue(4.55, function()
		e:boom(4.5, "roar", 0.7)
		e:flash(c("C88AFF"))
		e:burst(mid, 30, c("B05CFF"), 40, 1.3)
	end)
	e:wave(4.55, c("D8A8FF"), r * 1.6, V3(0, 0, 0))
	return function(t: number, dt: number): ...any
		local k = big * 2 * pop(t, 0.1, 2.2) * (1 - soft(t, 4.2, 4.6)) * (1 + 0.015 * sin(t * 20))
		e:put(far, CF(mid + V3(0, 0, 3)))
		e:put(halo, CF(mid + V3(0, 0, 1.5)))
		e:put(hole, CF(mid))
		e:put(core, CF(mid + V3(0, 0, -0.1)))
		e:puff(far, k * 3)
		e:puff(halo, k * (2.5 + 0.08 * sin(t * 9)))
		e:puff(hole, k * 1.5)
		e:puff(core, k * 1.25)
		for i, p in rims do
			local d = k * (1.5 + i * 0.3) + 0.05
			p.Size = V3(d, d, 0.05)
			e:put(p, CF(mid) * A(-0.42, 0, 0.18) * A(pi / 2 + 0.05 * sin(t * 2 + i), 0, 0))
		end
		for _, p in ring do
			local a = p[2] + t * 3.2 / p[3]
			local d = k * 0.5 * p[3]
			e:puff(p[1], if k < 1 then 0 else p[4])
			e:put(p[1], CF(mid) * A(-0.42, 0, 0.18) * CF(polar(a, d)))
		end
		for i, p in junk do
			-- Обломки по спирали уходят в дыру.
			local u = ramp(t, p[3], p[3] + 1.1)
			local at = polar(p[2] + u * 4, r * 0.85 * (1 - u), 0.6):Lerp(mid, u * u) + V3(0, sin(u * pi) * h * 0.25, 0)
			if u >= 1 then
				at = V3(0, -60, 0)
			end
			e:put(p[1], CF(at) * A(u * 7, i, u * 5))
		end
		if t < 2.5 then
			return nil
		end
		local u = ramp(t, 2.6, 4.5)
		local at = CF(0, 0, (mid.Z + 1) * (1 - u))
		return at, if t > 4.55 then "roar" else "run", if t > 4.55 then 0 else 11
	end
end }

return E
