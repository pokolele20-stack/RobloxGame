--!strict
-- Появления: Снег и лес. Приёмы и правила в docs/hatch.md.
local Kit = require(script.Parent.Parent.ActKit)
local Acting = require(script.Parent.Parent.Acting)
local Sound = require(script.Parent.Parent.Sound)
local V3, A, CF, rnd, sin, cos, exp, pi, TAU, WHITE = Vector3.new, CFrame.Angles, CFrame.new, math.random, math.sin, math.cos, math.exp, math.pi, math.pi * 2, Color3.new(1, 1, 1)
local c, soft, pop, hump, about, polar = Kit.c, Kit.soft, Kit.pop, Kit.hump, Kit.about, Kit.polar
type Move = Kit.Move
local AWAY = CF(0, -500, 0)

-- Числа по ключам { секунда, a, b, … }: гладко и без перелёта. Для полёта и качения, где пути по помосту мало.
local function line(keys: { { number } }): (number) -> ...number
	local n = #keys[1] - 1
	return function(t: number): ...number
		local i = 1
		while i < #keys and keys[i + 1][1] <= t do
			i += 1
		end
		local a, b = keys[i], keys[i + 1]
		local out = table.create(n, 0)
		for k = 1, n do
			out[k] = if b and t > a[1] then Acting.glide(keys :: any, i, (t - a[1]) / (b[1] - a[1]), b[1] - a[1], function(key: any): number
				return key[k + 1]
			end) else a[k + 1]
		end
		return table.unpack(out)
	end
end
-- Стукнули: качнулось и затихло. 0 до удара.
local function wobble(t: number, at: number, w: number, damp: number): number
	return if t < at then 0 else exp(-(t - at) * damp) * sin((t - at) * w)
end

local E: { [string]: Kit.Act } = {}

-- Из чаши торчат уши, потом любопытная мордочка. Огляделся, прыгнул, два подскока, чихнул и удивился сам.
E.frost_jerboa = { time = 3.1, bowl = true, hero = { turn = 0.34, high = 0.34, look = 0.36, see = 1.4 }, shots = {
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

-- Боднул скорлупу прямо в зрителя, встал на дыбы, ударил копытами, и из снега вырвалась скала. Одним прыжком взлетел на пятачок наверху: теперь это его гора.
E.snow_markhor = { time = 3.35, hero = { turn = 0.4, high = 0.2, look = 0.3, see = 1.7 }, shots = {
	{ t = 0, turn = 0.1, high = 0.24, look = 0.32, see = 1.05, on = 0 },
	{ t = 0.34, turn = 0.02, high = 0.2, look = 0.34, see = 0.95, on = 0.2 },
	{ t = 0.75, turn = 0.12, high = 0.1, look = 0.42, see = 1.35, on = 0.7 },
	{ t = 1.45, turn = 0.16, high = 0.07, look = 0.4, see = 1.45, on = 0.5 },
	{ t = 2.2, turn = 0.3, high = 0.08, look = 0.4, see = 1.75, on = 0.7 },
}, play = function(e: any): Move
	local h = e.tall
	local fx, fz = -h * 0.12, -h * 0.4 -- где остановился
	local rx, rz, top = h * 0.42, h * 0.3, h * 0.36 -- вершина скалы
	local play = e:path({
		{ 0, 0, 0.6, yaw = 0.05, y = 0.8 },
		{ 0.34, fx, fz, how = "leap", high = h * 0.05, yaw = 0.12, sink = 0.01, set = 0.3 },
		{ 0.62, fx, fz, yaw = 0 },
		{ 1.5, fx, fz, yaw = -0.45 },
		{ 1.78, fx, fz, yaw = -0.75 },
		{ 2.24, rx, rz, y = top, how = "leap", high = h * 0.34, yaw = -0.1, sink = 0.24, set = 0.36 },
		{ 2.7, rx, rz, y = top, yaw = 0.05 },
		{ 9, rx, rz, y = top, yaw = 0.05 },
	}, 0, 0.3)
	e:pose({
		{ 0, { neck = -0.75, head = -0.6, chest = -0.1 } },
		{ 0.3, { neck = -0.8, head = -0.75, chest = -0.12, slide = -0.05 } },
		{ 0.42, { neck = -0.35, head = -0.5, slide = 0.08 } },
		{ 0.75, {} },
		{ 2.2, {} },
		{ 2.75, { neck = 0.2, head = 0.08, chest = 0.06, look = 0.15 } },
		{ 3.3, { neck = 0.16, head = 0.12, chest = 0.05, look = -0.12 } },
		{ 4.6, {} },
	})
	-- Удар лбом: осколки в камеру, мир вздрогнул.
	e:cue(0.02, function()
		e:puff_(V3(0, 1, -2), 10, 3.5, 22)
	end)
	e:cue(0.32, function()
		e:boom(2, "smash", 1.05)
		e:slam(V3(fx, 0, fz), 0.7, "land")
		for i = -2, 2 do
			e:spray(V3(fx + i, 0, fz - 3), V3(i * 5, 2, -13), 2, 0.8)
		end
	end)
	e:act_("shake", 0.45, 0.5, 0.45)
	local hit = e:act_("rear", 0.66, 0.98, 1.05, -1)
	e:cue(0.86, function()
		Sound.play("roar", 1.9, 0.5)
	end)
	-- Скала и два зубца рядом: выстреливают из-под снега, а не выезжают.
	local tallRock = h * 1.02
	local rock = e:prop("snow_s", tallRock, AWAY)
	local teeth = {}
	for i, at in { { -0.62, 0.1, 0.34 }, { 0.66, -0.12, 0.42 }, { 0.2, -0.62, 0.26 } } do
		teeth[i] = { e:prop("snow_bit1", h * at[3], AWAY), rx + h * at[1], rz + h * at[2], h * at[3], i * 0.05, i * 2.1 }
	end
	e:cue(hit, function()
		e:slam(V3(fx, 0, fz - h * 0.2), 1.05, "crash")
	end)
	e:cue(hit + 0.06, function()
		e:boom(1.6, "smash", 0.7)
		for i = 1, 9 do
			local a = i / 9 * TAU
			e:spray(V3(rx, 0.5, rz) + polar(a, h * 0.3), polar(a, 9, 13), 1, 1.5)
		end
		e:puff_(V3(rx, 0, rz), 12, 4.5, 20)
	end)
	e:cue(2.24, function()
		e:boom(0.9, "land", 0.9)
		e:puff_(V3(rx, top, rz), 7, 2.6, 14, WHITE)
		e:spray(V3(rx, top, rz - 2), V3(3, 1, -9), 5, 0.7)
	end)
	e:act_("roar", 2.5, 0.85, 0.5, -1)
	e:cue(2.76, function()
		Sound.play("roar", 1.7, 0.6)
		e:gust(V3(rx, 0, rz), 0.35)
	end)
	return function(t: number, dt: number): ...any
		local up = pop(t, hit + 0.04, hit + 0.3)
		e:put(rock, if t < hit then AWAY else CF(rx, top - tallRock - (1 - up) * top * 1.3, rz) * A(0, 0.5, wobble(t, 2.24, 30, 9) * 0.02))
		for _, p in teeth do
			local k = pop(t, hit + 0.1 + p[5], hit + 0.32 + p[5])
			e:put(p[1], if t < hit then AWAY else CF(p[2], -0.3 - (1 - k) * p[4] * 1.2, p[3]) * A(0, p[6], 0))
		end
		return play(t, dt)
	end
end }

-- Снег для него вода. Нырнул с макушкой, рог режет снег плавником, замер, и вся рыбина вылетает из сугроба и встаёт над помостом.
E.frost_narwhal = { time = 3.85, hero = { turn = 0.42, high = 0.2, look = 0.5, see = 1.55 }, shots = {
	{ t = 0, turn = 0.2, high = 0.3, look = 0.42, see = 1.05, on = 0 },
	{ t = 0.4, turn = 0.15, high = 0.3, look = 0.5, see = 1.7, on = 0 },
	{ t = 0.95, turn = 0.1, high = 0.14, look = 0.18, see = 1.15, on = 0 },
	{ t = 1.75, turn = -0.05, high = 0.1, look = 0.2, see = 0.85, on = 0 },
	{ t = 2.05, turn = -0.05, high = 0.08, look = 0.26, see = 0.95, on = 0 },
	{ t = 2.5, turn = 0.1, high = 0.08, look = 0.62, see = 1.9, on = 0 },
	{ t = 3.1, turn = 0.3, high = 0.12, look = 0.5, see = 1.75, on = 0.3 },
}, play = function(e: any): Move
	local h, mid = e.tall, e.size * 0.5
	local deep = -h * 0.42 -- середина тела, когда над снегом один рог
	-- секунда, x, y середины, z, нос вверх, поворот, крен
	local swim = line({
		{ 0, 0, h * 0.2, 0, 1.1, 1.2, 0 },
		{ 0.34, h * 0.02, h * 0.62, h * 0.1, 0.35, 1.35, 0.3 },
		{ 0.62, -h * 0.4, h * 0.3, h * 0.3, -1.0, 1.5, 0.2 },
		{ 0.84, -h * 0.72, -h * 0.75, h * 0.55, -1.25, 1.9, 0 },
		{ 1.0, -h * 0.78, -h * 0.7, h * 0.5, 0.9, -1.0, 0 },
		{ 1.14, -h * 0.66, deep, h * 0.26, 1.12, -1.15, 0 },
		{ 1.45, -h * 0.02, deep, -h * 0.12, 1.12, -1.45, 0.15 },
		{ 1.78, h * 0.42, deep * 1.05, h * 0.12, 1.2, -2.0, 0.1 },
		{ 1.98, h * 0.5, -h * 0.95, h * 0.3, 1.35, -1.6, 0 },
		{ 2.1, h * 0.46, -h * 0.85, h * 0.3, 1.3, 1.2, 0 },
		{ 2.5, h * 0.1, h * 0.72, h * 0.15, 0.75, 1.3, -0.35 },
		{ 2.82, -h * 0.26, h * 0.62, h * 0.05, -0.35, 1.35, -0.3 },
		{ 3.2, -h * 0.14, h * 0.4, 0, -0.1, 0.9, 0.1 },
		{ 3.7, 0, h * 0.44, 0, 0.12, 0.5, 0 },
		{ 4.6, 0, h * 0.42, 0, 0.06, 0.45, 0 },
	})
	local play = e:path({ { 0, 0, 0 }, { 9, 0, 0 } }, 0, 0.42)
	-- Борозда за рогом: гребни снега по обе стороны, потом оседают.
	local ridge, bow = {}, {}
	for i = 1, 22 do
		local at = 1.06 + math.floor((i - 1) / 2) * 0.072
		local x, _, z = swim(at)
		local x2, _, z2 = swim(at + 0.03)
		local way = V3(x2 - x, 0, z2 - z).Unit
		local side = if i % 2 == 0 then 1 else -1
		local k = h * (0.055 + 0.03 * rnd())
		ridge[i] = { e:shard(V3(k * 1.5, k, k * 2.2), AWAY, WHITE:Lerp(e.zone.ground, rnd() * 0.5)), CFrame.lookAt(V3(x, 0, z) + V3(-way.Z, 0, way.X) * side * h * 0.055, V3(x, 0, z) + V3(-way.Z, 0, way.X) * side * h * 0.055 + way) * A(0.2, rnd() - 0.5, side * 0.5), at, k }
	end
	for i = 1, 6 do
		bow[i] = e:shard(V3(1.3, 1.6, 1) * h * 0.05, AWAY, WHITE)
	end
	local function splash(at: Vector3, n: number, v: number)
		for i = 1, n do
			local a = i / n * TAU
			e:spray(at + polar(a, h * 0.12, 0.4), polar(a, v * 0.6, v), 1, h * 0.085)
		end
		e:puff_(at, 12, h * 0.26, v * 1.1, WHITE)
		e:gust(at, 0.4)
	end
	e:cue(0.6, function()
		splash(V3(-h * 0.55, 0, h * 0.42), 12, 15)
		e:boom(1.2, "land", 0.75)
	end)
	for i = 0, 8 do
		e:cue(1.08 + i * 0.09, function()
			local x, _, z = swim(1.08 + i * 0.09)
			e:spray(V3(x, 0.3, z), V3(5, 7, -5), 2, h * 0.035)
			e:puff_(V3(x, 0, z), 2, h * 0.08, 6, WHITE)
			Sound.play("step", 1.5, 0.25)
		end)
	end
	e:cue(2.14, function()
		splash(V3(h * 0.44, 0, h * 0.3), 20, 24)
		e:boom(2.2, "smash", 0.8)
		e:flash(c("DDF4FF"))
	end)
	e:cue(2.3, function()
		Sound.play("roar", 1.5, 0.7)
	end)
	e:pose({ { 0, { jaw = -0.4 } }, { 0.6, {} }, { 2.0, {} }, { 2.3, { jaw = -0.8, tail = -0.5, spread = 1 } }, { 2.8, { tail = 0.6, jaw = -0.3 } }, { 3.3, { tail = -0.2, whip = 0.3 } }, { 3.7, { neck = 0.1 } }, { 4.6, {} } })
	e:act_("whip", 0.3, 0.6, 0.8, 1)
	return function(t: number, dt: number): ...any
		local x, y, z, pitch, yaw, roll = swim(t)
		for _, r in ridge do
			local up = pop(t, r[3], r[3] + 0.16) * (1 - soft(t, 2.7, 3.4))
			e:put(r[1], if up <= 0 then AWAY else r[2] + V3(0, r[4] * (up - 0.75), 0))
		end
		-- Бурун у самого рога.
		local cut = hump(t, 1.04, 1.16, 1.76, 1.86)
		for i, p in bow do
			local a = i / 6 * TAU + t * 3
			e:put(p, if cut <= 0 then AWAY else CF(V3(x, 0, z) + polar(a, h * 0.07, h * 0.03 * (cut - 1) + 0.2 * sin(t * 31 + i * 2))) * A(-0.5, a, 0.3))
		end
		play(t, dt)
		return about(V3(x, y - mid, z), A(0, yaw, 0) * A(pitch, 0, 0) * A(0, 0, roll), mid), if t < 3 then "run" else "idle", 40
	end
end }

-- Рост. Сначала только столбы-ноги, от шага прыгают ёлки. Камера ползёт вверх, хобот обнюхивает зрителя, и труба будит рассвет.
E.frost_mammoth = { time = 5, hero = { turn = 0.46, high = 0.09, look = 0.36, see = 1.4 }, shots = {
	{ t = 0, turn = 0.35, high = 0.12, look = 0.3, see = 0.8, on = 0 },
	{ t = 0.6, turn = 0.3, high = 0.05, look = 0.18, see = 0.62, on = 0.4 },
	{ t = 1.6, turn = 0.22, high = 0.05, look = 0.2, see = 0.6, on = 0.7 },
	{ t = 2.4, turn = 0.1, high = 0.06, look = 0.45, see = 0.92, on = 1 },
	{ t = 2.75, turn = 0.35, high = 0.02, look = -0.1, see = 0.62, node = "Head", fov = 36, cut = true },
	{ t = 3.45, turn = 0.2, high = 0.05, look = -0.12, see = 0.5, node = "Head", fov = 36 },
	{ t = 3.5, turn = -0.25, high = 0.06, look = 0.42, see = 1.05, cut = true },
	{ t = 4.2, turn = 0.1, high = 0.07, look = 0.42, see = 1.25 },
}, play = function(e: any): Move
	local h = e.tall
	local pale = c("DDF4FF")
	e.world.want, e.world.light = 0.32, 0.32
	local play = e:path({
		{ 0, 0, 0, yaw = 0.1 },
		{ 1.62, 0, 0, yaw = 0.1 },
		{ 2.6, 0, -h * 0.3, yaw = 0.05 },
		{ 3.5, 0, -h * 0.3, yaw = 0.05 },
		{ 4.6, 0, -h * 0.12 - h * 0.18, yaw = 0.1 },
	}, 0, 0.5)
	-- Встаёт из скорлупы плечами вверх.
	e:pose({
		{ 0, { lift = -0.2, neck = -0.4, head = -0.3, jaw = 0.4 } },
		{ 0.5, { lift = -0.04, neck = -0.2, head = -0.1 } },
		{ 0.75, {} },
		{ 2.5, {} },
		-- Хобот тянется к зрителю и нюхает.
		{ 2.8, { neck = -0.12, head = 0.05, jaw = -0.7, look = 0.15 } },
		{ 3.0, { neck = -0.16, head = 0.1, jaw = -1.1, look = -0.05, tilt = 0.08 } },
		{ 3.2, { neck = -0.12, head = 0.06, jaw = -0.8, look = 0.05, tilt = 0.1 } },
		{ 3.36, { neck = -0.18, head = 0.1, jaw = -1.15, tilt = 0.1 } },
		-- Вдох и труба.
		{ 3.72, { neck = -0.35, head = -0.25, jaw = 0.5, slide = 0.05, lift = -0.03, ears = 0.4 } },
		{ 3.98, { neck = 0.42, head = 0.32, jaw = -2.4, chest = 0.1, slide = -0.03, lift = 0.02, ears = -1, flash = 1, tail = 0.5 } },
		{ 4.7, { neck = 0.4, head = 0.34, jaw = -2.5, chest = 0.1, ears = -0.9, flash = 1, tail = 0.4 } },
		{ 5.3, { neck = 0.05, head = 0.04, jaw = -0.3 } },
		{ 6, {} },
	})
	local a = e:act_("stomp", 0.72, 0.95, 1.1, -1)
	local b = e:act_("stomp", 3.95, 0.85, 0.9, 1)
	e:cue(0.02, function()
		e:puff_(V3(0, 0, 0), 14, 6, 26, WHITE)
	end)
	e:cue(0.42, function()
		e:slam(V3(0, 0, 0), 0.9, "crash")
	end)
	local function step(at: Vector3, k: number)
		e:slam(at, k, "crash")
		e:gust(at, 0.5 * k)
	end
	e:cue(a, function()
		step(V3(-h * 0.12, 0, -h * 0.2), 1.2)
	end)
	e:cue(2.12, function()
		e:slam(V3(0, 0, -h * 0.3), 0.6, "land")
	end)
	e:cue(2.6, function()
		e:slam(V3(0, 0, -h * 0.4), 0.6, "land")
	end)
	for i, at in { 3.0, 3.36 } do
		e:cue(at, function()
			local p = (e.stage:Inverse() * e.rig:node("Trunk4")).Position
			e:puff_(p + V3(0, -0.5, -1.5), 4, 1.7, 7, WHITE)
			Sound.play("near", 0.6 + i * 0.1, 0.5)
		end)
	end
	e:cue(3.96, function()
		e:boom(1.8, "roar", 0.72)
		Sound.play("wild", 0.8, 0.8)
		e.world.want = 1
		e:flash(pale)
		e:gust(V3(0, 0, 0), 0.7)
		-- С загривка срывает снег.
		for i = 1, 16 do
			local p = V3((rnd() - 0.5) * e.wide * 0.7, h * (0.62 + rnd() * 0.25), (rnd() - 0.5) * e.long * 0.4)
			e:spray(p, V3(p.X * 2, 6, 6), 1, 1.5)
		end
	end)
	e:cue(b, function()
		step(V3(h * 0.12, 0, -h * 0.5), 1)
	end)
	return function(t: number, dt: number): ...any
		return play(t, dt)
	end
end }

-- Шишка. Выкатился клубком из скорлупы, влетел в гриб, отскочил, раскрылся в воздухе, сел, а перед глазами звёзды.
E.leaf_pangolin = { time = 2.8, hero = { turn = 0.36, high = 0.3, look = 0.38, see = 1.42 }, shots = {
	{ t = 0, turn = 0.25, high = 0.32, look = 0.34, see = 1.1, on = 0 },
	{ t = 0.55, turn = 0.1, high = 0.26, look = 0.34, see = 1.3, on = 0.75 },
	{ t = 1.1, turn = 0.12, high = 0.26, look = 0.42, see = 1.45, on = 0.8 },
	{ t = 1.6, turn = 0.24, high = 0.3, look = 0.42, see = 1.15 },
}, play = function(e: any): Move
	local h = e.tall
	local far = h * 1.0
	local hit = 0.56
	local play = e:path({
		{ 0, 0, 0, yaw = 1.45 },
		{ hit, -far, -h * 0.1, how = "leap", high = 0.01, yaw = 1.5, sink = 0.01, set = 0.01 },
		{ 1.12, -h * 0.05, -h * 0.1, how = "leap", high = h * 0.5, yaw = 0.2, sink = 0.01, set = 0.4 },
		{ 5, 0, -h * 0.1, yaw = 0.12 },
	}, 0, 0.26)
	local spin = -pi * 1.8
	local function ball(k: number, turn: number): { [string]: any }
		return { chest = -0.75 * k, neck = -1.2 * k, head = -1.0 * k + 0.55 * turn, tail = -2.7 * k, arms = 0.4 * k, pitch = turn }
	end
	e:pose({
		{ 0, ball(1, 0) },
		{ hit * 0.5, ball(1, spin * 0.5) },
		{ hit, ball(1, spin) },
		{ 0.8, ball(0.9, spin * 0.5) },
		{ 1.05, ball(0, 0) },
		-- Сидит, качается: голова ходит кругом.
		{ 1.3, { tilt = 0.4, look = 0.3, roll = 0.06 } },
		{ 1.48, { tilt = -0.1, neck = -0.15, look = -0.1, roll = -0.04 } },
		{ 1.66, { tilt = -0.4, look = -0.3, roll = -0.07 } },
		{ 1.84, { tilt = 0.1, neck = 0.1, look = 0.1 } },
		{ 2.0, { tilt = 0.25, look = 0.2 } },
		{ 2.12, {} },
	})
	e:act_("shake", 2.02, 0.5, 0.8)
	e:act_("tilt", 2.5, 1.1, 1, -1)
	-- Гриб-подушка: стоит на краю, от удара складывается и выпрямляется.
	local size = h * 0.58
	local cap = e:prop("pine_bit2", size, AWAY)
	local capAt = V3(-far - h * 0.42, -0.4, -h * 0.02)
	for i = 1, 4 do
		e:cue(i * 0.12, function()
			local p = e.here
			e:puff_(V3(p.X, 0, p.Z), 3, 1.6, 9)
			e:spray(V3(p.X, 0, p.Z), V3(6, 4, 0), 2, 0.5)
			e:boom(0.2, "step", 1.4)
		end)
	end
	e:cue(hit, function()
		e:boom(1.1, "jump", 0.75)
		Sound.play("land", 1.3, 0.8)
		e:gust(V3(-far, 0, 0), 0.4)
		e:burst(V3(-far - h * 0.1, h * 0.4, 0), 6, c("7FD04A"), 18, 0.6)
	end)
	e:cue(1.12, function()
		e:boom(0.7, "land", 1.2)
		e:puff_(V3(0, 0, -h * 0.1), 8, 2.6, 13)
	end)
	local stars = {}
	for i = 1, 3 do
		stars[i] = e:orb("star", c("FFE66B"), h * 0.2)
	end
	e:cue(2.3, function()
		e:boom(0, "tame", 1.4)
	end)
	return function(t: number, dt: number): ...any
		local bend = 0.6 * wobble(t, hit, 17, 4.5)
		e:put(cap, CF(capAt - V3(0, (1 - pop(t, 0.02, 0.24)) * size * 1.2, 0)) * A(0, 0.5, 0) * A(0, 0, bend))
		local at, mood, speed = play(t, dt)
		local anim = e.rig.anim
		if t < hit then
			anim.tau = 0.5 -- катится: лапы поджаты к животу, земли не ищут
		elseif t < 0.82 then
			anim.tau = math.max(anim.tau or 0, 0.45)
		end
		local on = hump(t, 1.16, 1.3, 2.02, 2.2)
		local skull = (e.stage:Inverse() * e.rig:node("Head")).Position
		for i, p in stars do
			local a = t * 7 + i / 3 * TAU
			e:put(p, if on <= 0 then AWAY else CF(skull + polar(a, h * 0.24 * (2 - on), h * 0.3 + 0.2 * sin(a * 2))))
		end
		return at, mood, speed
	end
end }

-- Скорлупа слетела, а внутри второе яйцо: завернулся в крылья. Открыл глаз, вырос на ходулях и молча смотрит. Потом щёлкнул клювом прямо в камеру.
E.moss_shoebill = { time = 3.45, hero = { turn = 0.3, high = 0.16, look = 0.36, see = 1.42 }, shots = {
	{ t = 0, turn = 0.2, high = 0.26, look = 0.26, see = 0.95, on = 0 },
	{ t = 0.7, turn = 0.08, high = 0.2, look = 0.26, see = 0.72, on = 0 },
	{ t = 1.15, turn = 0.04, high = 0.2, look = 0.3, see = 0.7, on = 0 },
	{ t = 1.75, turn = 0, high = 0.45, look = 0.66, see = 0.9 },
	{ t = 2.4, turn = 0, high = 0.6, look = 0.7, see = 0.62 },
	{ t = 2.8, turn = 0.1, high = 0.3, look = 0.5, see = 1.1 },
}, play = function(e: any): Move
	local h = e.tall
	local play = e:path({ { 0, 0, 0, yaw = 0 }, { 9, 0, 0, yaw = 0 } }, 0, 0.3)
	local hide = { lift = -0.26, neck = -0.9, head = -0.7, chest = -0.25, fold = -1.5, beat = -0.7, shut = 1 }
	e:pose({
		{ 0, hide },
		{ 0.78, hide },
		{ 1.0, { lift = -0.25, neck = -0.3, head = 0.1, chest = -0.2, fold = -1.4, beat = -0.6 } },
		{ 1.2, { lift = -0.26, neck = -0.3, head = 0.12, chest = -0.2, fold = -1.4, beat = -0.65 } },
		{ 1.6, { neck = 0.2, head = 0.02, lift = 0.01 } },
		{ 1.8, { neck = 0.1 } },
		{ 2.36, { neck = 0.08 } },
	})
	e:act_("tilt", 1.95, 0.75, 1.1, 1)
	return function(t: number, dt: number): ...any
		return play(t, dt)
	end
end }

-- Просто пригорок с деревом. Дрогнула крона, пригорок качнулся на один бок, на другой, и из-под него вышла добрая старая морда. Где ступила, выросли грибы и цветы.
E.grove_tortoise = { time = 4, hero = { turn = 0.42, high = 0.16, look = 0.34, see = 1.4 }, shots = {
	{ t = 0, turn = 0.5, high = 0.4, look = 0.4, see = 0.95, on = 0 },
	{ t = 0.9, turn = 0.6, high = 0.3, look = 0.42, see = 0.85, on = 0 },
	{ t = 1.8, turn = 0.45, high = 0.1, look = 0.32, see = 1.1, on = 0.5 },
	{ t = 2.5, turn = 0.2, high = 0.1, look = 0.3, see = 0.85, on = 0.8 },
	{ t = 3.2, turn = 0.35, high = 0.08, look = 0.34, see = 1.3 },
}, play = function(e: any): Move
	local h = e.tall
	e.world.want, e.world.light = 0.6, 0.6
	local play = e:path({
		{ 0, 0, 0, yaw = 0.15 },
		{ 2.5, 0, 0, yaw = 0.15 },
		{ 3.3, 0, -h * 0.16, yaw = 0.2 },
		{ 9, 0, -h * 0.16, yaw = 0.2 },
	}, 0, 0.42)
	local lie = { lift = -0.2, neck = -0.5, head = -0.3, shut = 1, tail = -0.4 }
	e:pose({
		{ 0, lie },
		{ 0.95, lie },
		{ 1.25, { lift = -0.14, roll = 0.13, pitch = -0.05, neck = -0.5, head = -0.3, shut = 1, tail = -0.3 } },
		{ 1.55, { lift = -0.1, roll = -0.1, pitch = 0.08, neck = -0.4, head = -0.2, shut = 1 } },
		{ 1.9, { lift = 0.01, neck = 0.05 } },
		{ 2.2, { neck = 0.25, head = 0.3, jaw = -1, shut = 1 } },
		{ 2.55, { neck = 0.2, head = 0.24, jaw = -0.9, shut = 1 } },
		{ 2.8, { neck = -0.05 } },
	})
	return function(t: number, dt: number): ...any
		return play(t, dt)
	end
end }

-- Из яйца проросло дерево: ветви тянутся вверх, на них листья. Под деревом открылись глаза. Это рога. Лес кланяется вместе с ним, и от взмаха рогов приходит утро.
E.spirit_stag = { time = 5.1, bowl = true, hero = { turn = 0.44, high = 0.12, look = 0.38, see = 1.36 }, shots = {
	{ t = 0, turn = 0.25, high = 0.2, look = 0.2, see = 0.44, on = 0 },
	{ t = 1.6, turn = 0.05, high = 0.16, look = 0.24, see = 0.42, on = 0 },
	{ t = 2.2, turn = 0.1, high = 0.08, look = 0.4, see = 1.0, on = 0.4 },
	{ t = 3.1, turn = 0.3, high = 0.07, look = 0.42, see = 1.2 },
	{ t = 4.2, turn = 0.3, high = 0.1, look = 0.36, see = 1.1 },
}, play = function(e: any): Move
	local h = e.tall
	e.world.want, e.world.light = 0.28, 0.28
	local small = h * e.cub * 1.15
	local play = e:path({
		{ 0, 0, 0, y = 1.6 - small * 0.8, yaw = 0 },
		{ 1.1, 0, 0, y = 1.6 - small * 0.35, yaw = 0 },
		{ 1.75, 0, 0, y = 1.6 - small * 0.2, yaw = 0 },
		{ 2.3, 0, -h * 0.1, how = "leap", high = h * 0.12, yaw = 0.1, sink = 0.3, set = 0.5 },
		{ 2.6, 0, -h * 0.1, yaw = 0.15 },
		{ 3.3, 0, -h * 0.3, yaw = 0.25 },
		{ 9, 0, -h * 0.3, yaw = 0.25 },
	}, 1.85, 2.3, { 0.1, 1.4, e.cub * 1.15 })
	e:pose({ { 0, { neck = -0.4, head = -0.2, shut = 1 } }, { 1.2, { neck = -0.3, head = -0.2, shut = 1 } }, { 1.45, {} } })
	e:act_("bow", 3.3, 1.2, 1.1)
	e:cue(1.9, function()
		e:shatter()
	end)
	return function(t: number, dt: number): ...any
		return play(t, dt)
	end
end }

return E
