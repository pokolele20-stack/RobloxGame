--!strict
-- Появления: Снег и лес. Приёмы и правила в docs/hatch.md.
local Kit = require(script.Parent.Parent.ActKit)
local Acting = require(script.Parent.Parent.Acting)
local Sound = require(script.Parent.Parent.Sound)
local Fx = require(script.Parent.Parent.Fx)
local Art = require(script.Parent.Parent.Art)
local V3, A, CF, rnd, sin, exp, pi, TAU, WHITE = Vector3.new, CFrame.Angles, CFrame.new, math.random, math.sin, math.exp, math.pi, math.pi * 2, Color3.new(1, 1, 1)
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

-- Макушка скорлупы улетает в сторону side (1 влево по экрану), чтобы не закрыть зверя.
local function lid(e: any, side: number)
	local cap = e.n and e.n.cap
	if cap then
		cap.v = V3(math.abs(cap.v.X) * side, cap.v.Y, cap.v.Z)
	end
end
-- Дикий приходит без яйца, стоять в чаше ему не на чем. Возвращает 1 с яйцом и 0 без него, а съёмку до секунды till опускает на drop.
local function bare(e: any, till: number, drop: number): number
	if e.r.egg then
		return 1
	end
	local act = table.clone(e.act)
	act.shots = table.clone(act.shots)
	for i, one in act.shots do
		if one.t < till then
			local low = table.clone(one)
			low.look -= drop / e.tall
			act.shots[i] = low
		end
	end
	e.act, e.reel = act, nil
	return 0
end
-- Борода и клюв, задевшие землю, приподнимают всё тело, и вниз оно сходит медленно: после поклона зверь висел бы над опорой. Здесь сходит за три кадра.
local function sit(e: any)
	local a = e.rig.anim
	a.raise = (a.raise or 0) * 0.7
end
-- Лапу держала поза, и она только что ударила о землю: ставлю её здесь же, иначе она переступит ещё раз.
local function plant(e: any, name: string, at: CFrame)
	local s = e.body.legs[name]
	for _, l in e.rig.anim.b.legs do
		if l.name == name and s and not s.on then
			local _, yaw = at:ToOrientation()
			s.on, s.u, s.wait, s.yaw, s.p = true, nil, 0, yaw, at * V3(l.a.X, 0, l.a.Z)
		end
	end
end
-- Листья или искры мира из точки.
local function flurry(e: any, at: Vector3, art: string, n: number, size: number, speed: number, color: Color3, color2: Color3)
	Fx.burst(e.stage * CF(at), n, { color = color, color2 = color2, size = size, life = 1.5, speed = speed, drag = 1.6, gravity = 6, tex = (Art :: any)[art], glow = if art == "leaf" then 0 else 1 })
end

local E: { [string]: Kit.Act } = {}

-- Из чаши торчат уши, потом любопытная мордочка. Огляделся, прыгнул, два подскока, чихнул и удивился сам.
E.frost_jerboa = { time = 2.8, bowl = true, hero = { turn = 0.34, high = 0.34, look = 0.39, see = 1.5 }, shots = {
	{ t = 0, turn = 0.2, high = 0.52, look = 0.36, see = 0.74, on = 0 },
	{ t = 0.84, turn = 0.02, high = 0.5, look = 0.46, see = 0.76, on = 0 },
	{ t = 1.16, turn = 0.14, high = 0.32, look = 0.5, see = 1.75, on = 0.75 },
	{ t = 1.75, turn = 0.24, high = 0.32, look = 0.36, see = 1.4 },
}, play = function(e: any): Move
	local h = e.tall
	local bowl = 2.5 -- на чём стоит внутри чаши
	local egg = bare(e, 1, 2.6)
	local far = h * 0.62
	local play = e:path({
		{ 0, 0, 0.2, y = (bowl - 2.4) * egg, yaw = -0.35 },
		{ 0.34, 0, 0.2, y = (bowl - 1.05) * egg, yaw = -0.35 },
		{ 0.6, 0, 0.2, y = (bowl + 0.45) * egg, yaw = -0.1 },
		{ 0.96, 0, 0.2, y = (bowl + 0.3) * egg, yaw = 0.2 },
		{ 1.32, far, -1.2, how = "leap", high = h * 0.42, yaw = -0.9, sink = 0.24, set = 0.16 },
		{ 1.45, far, -1.2, yaw = 0.7 },
		{ 1.7, far * 0.42, -1.5, how = "leap", high = h * 0.2, yaw = 1, sink = 0.1, set = 0.12 },
		{ 1.79, far * 0.42, -1.5, yaw = 0.6 },
		{ 2.03, 0, 0, how = "leap", high = h * 0.16, yaw = 0.12, sink = 0.1, set = 0.3 },
		{ 4, 0, 0, yaw = 0.12 },
	}, 0.98, 1.28, { 0.1, 0.7, e.cub * 1.35 })
	-- Уши: сначала дёргаются одни они, потом голова.
	e:pose({ { 0, { ears = -0.5 } }, { 0.2, { ears = 0.5 } }, { 0.28, { ears = -0.2 } }, { 0.36, { ears = 0.5 } }, { 0.5, { ears = 0.2 } }, { 1.6, {} } })
	e:act_("look", 0.54, 0.28, 0.9, 1)
	e:act_("look", 0.74, 0.26, 0.9, -1)
	local sneeze = e:act_("sneeze", 2.1, 0.9, 1.25)
	e:act_("tilt", 2.9, 1, 0.9, 1)
	e:cue(0.2, function()
		e:boom(0, "tame", 1.5)
	end)
	e:cue(0.98, function()
		e:shatter()
		e:boom(0.7, "jump", 1.3)
		e:gust(V3(0, 0, 0), 0.25)
	end)
	for i, at in { 1.32, 1.7, 2.03 } do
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
E.snow_markhor = { time = 3.35, hero = { turn = 0.22, high = 0.2, look = 0.38, see = 1.56 }, shots = {
	{ t = 0, turn = 0.1, high = 0.26, look = 0.62, see = 1.75, on = 0 },
	{ t = 0.32, turn = 0.02, high = 0.2, look = 0.5, see = 1.42, on = 0.2 },
	{ t = 0.9, turn = -0.42, high = 0.1, look = 0.47, see = 1.5, on = 0.8 },
	{ t = 1.35, turn = -0.5, high = 0.07, look = 0.53, see = 1.62, on = 0.6 },
	{ t = 2.2, turn = -0.15, high = 0.09, look = 0.46, see = 1.66, on = 0.75 },
}, play = function(e: any): Move
	local h = e.tall
	local fx, fz = -h * 0.12, -h * 0.26 -- где остановился
	local rx, rz, top = h * 0.42, h * 0.3, h * 0.36 -- вершина скалы
	local play = e:path({
		{ 0, 0, 0.6, yaw = 0.05, y = 0.8 },
		{ 0.34, fx, fz, how = "leap", high = h * 0.05, yaw = 0.12, sink = 0.01, set = 0.3 },
		{ 0.62, fx, fz, yaw = 0 },
		{ 1.5, fx, fz, yaw = -0.45 },
		{ 1.78, fx, fz, yaw = -0.75 },
		{ 2.24, rx, rz, y = top, how = "leap", high = h * 0.34, yaw = -0.15, sink = 0.24, set = 0.36 },
		{ 2.8, rx, rz, y = top, yaw = 0.22 },
		{ 9, rx, rz, y = top, yaw = 0.22 },
	}, 0, 0.42)
	e:pose({
		{ 0, { neck = -0.4, head = -0.5, chest = -0.1 } },
		{ 0.28, { neck = -0.42, head = -0.62, chest = -0.12, slide = -0.05 } },
		{ 0.42, { neck = -0.1, head = -0.4, slide = 0.08 } },
		{ 0.75, {} },
		{ 2.1, {} },
		{ 2.32, { neck = 0.3 } },
		{ 2.75, { neck = 0.2, head = 0.08, chest = 0.06, look = 0.15 } },
		{ 3.3, { neck = 0.16, head = 0.12, chest = 0.05, look = -0.12 } },
		{ 4.6, {} },
	})
	lid(e, 1)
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
	local rise = hit + 0.2 -- земля отвечает не сразу
	e:cue(0.86, function()
		Sound.voice(e.rig.id, "call", nil, 0.5)
	end)
	-- Скала и два зубца рядом: выстреливают из-под снега, а не выезжают.
	local tallRock = h * 1.02
	local rock = e:prop("snow_s", tallRock, AWAY)
	local teeth = {}
	for i, at in { { -0.62, 0.1, 0.34 }, { 0.66, -0.12, 0.42 }, { 0.2, -0.62, 0.26 } } do
		teeth[i] = { e:prop("snow_bit1", h * at[3], AWAY), rx + h * at[1], rz + h * at[2], h * at[3], i * 0.05, i * 2.1 }
	end
	e:cue(hit, function()
		-- Снег от копыт низкий: присед перед прыжком должен быть виден.
		e:boom(1, "crash", 0.9)
		e:gust(V3(fx, 0, fz), 0.35)
		for i = -2, 2 do
			e:spray(V3(fx + i * 0.8, 0, fz - h * 0.22), V3(i * 6, 0, -8), 1, 0.7)
		end
		e:puff_(V3(fx, 0, fz - h * 0.22), 5, 1.5, 16, WHITE)
	end)
	e:cue(rise, function()
		e:boom(1.6, "smash", 0.7)
		for i = 1, 9 do
			local a = i / 9 * TAU
			e:spray(V3(rx, 0, rz) + polar(a, h * 0.3), polar(a, 11, 3), 1, 1.2)
		end
		e:puff_(V3(rx, 0, rz), 9, 2.4, 20)
	end)
	e:cue(2.24, function()
		e:boom(0.9, "land", 0.9)
		e:puff_(V3(rx, top, rz), 7, 2.6, 14, WHITE)
		e:spray(V3(rx, top, rz - 2), V3(3, 1, -9), 5, 0.7)
	end)
	e:act_("roar", 2.5, 0.85, 0.5, -1)
	e:cue(2.76, function()
		Sound.voice(e.rig.id, "puff", nil, 0.6)
		e:gust(V3(rx, 0, rz), 0.35)
	end)
	return function(t: number, dt: number): ...any
		local up = pop(t, rise - 0.02, rise + 0.2)
		e:put(rock, if t < rise - 0.02 then AWAY else CF(rx, top + h * 0.025 - tallRock - (1 - up) * top * 1.3, rz) * A(0, 0.5, wobble(t, 2.24, 30, 9) * 0.02))
		for _, p in teeth do
			local k = pop(t, rise + 0.04 + p[5], rise + 0.26 + p[5])
			e:put(p[1], if t < rise then AWAY else CF(p[2], -0.3 - (1 - k) * p[4] * 1.2, p[3]) * A(0, p[6], 0))
		end
		sit(e)
		local at, mood, speed = play(t, dt)
		-- На скале борода и рога мешают ему опуститься: снимаем этот подъём, копыта стоят в снегу.
		return at * CF(0, -(e.rig.anim.raise or 0) * soft(t, 2.2, 2.4), 0), mood, speed
	end
end }

-- Снег для него вода. Нырнул с макушкой, рог режет снег плавником, замер, и вся рыбина вылетает из сугроба и встаёт над помостом.
E.frost_narwhal = { time = 3.72, hero = { turn = 0.42, high = 0.2, look = 0.54, see = 1.78, side = 0.16 }, shots = {
	{ t = 0, turn = 0.2, high = 0.3, look = 0.42, see = 1.3, on = 0 },
	{ t = 0.25, turn = 0.15, high = 0.28, look = 0.5, see = 1.95, on = 0 },
	{ t = 0.62, turn = 0.12, high = 0.22, look = 0.36, see = 1.8, on = 0 },
	{ t = 0.95, turn = 0.1, high = 0.14, look = 0.18, see = 1.15, on = 0 },
	{ t = 1.45, turn = 0, high = 0.09, look = 0.2, see = 0.8, on = 0 },
	{ t = 1.78, turn = -0.05, high = 0.13, look = 0.24, see = 1.0, on = 0 }, -- выше: тряска от вылета не должна уронить камеру под снег
	{ t = 2.26, turn = 0.08, high = 0.11, look = 0.6, see = 1.9, on = 0 },
	{ t = 2.95, turn = 0.3, high = 0.12, look = 0.52, see = 1.9, on = 0.3, side = 0.1 },
}, play = function(e: any): Move
	local h, mid = e.tall, e.size * 0.5
	local deep = -h * 0.42 -- середина тела, когда над снегом один рог
	-- секунда, x, y середины, z, нос вверх, поворот, крен
	local swim = line({
		{ 0, 0, h * 0.2, 0, 1.1, 1.2, 0 },
		{ 0.34, h * 0.02, h * 0.62, h * 0.1, 0.35, 1.35, 0.3 },
		{ 0.62, -h * 0.4, h * 0.3, h * 0.3, -1.0, 1.5, 0.2 },
		{ 0.86, -h * 0.7, -h * 0.75, h * 0.5, -1.25, 1.9, 0 },
		{ 0.94, -h * 0.74, -h * 0.75, h * 0.42, 0.95, -1.0, 0 },
		{ 1.08, -h * 0.64, deep * 1.22, h * 0.24, 1.12, -1.15, 0 },
		{ 1.36, -h * 0.14, deep * 1.12, -h * 0.08, 1.12, -1.3, 0.15 },
		{ 1.56, h * 0.12, deep * 0.94, -h * 0.12, 1.12, -0.7, 0 },
		{ 1.72, h * 0.17, deep * 0.92, -h * 0.08, 1.14, -0.9, 0 },
		-- Присел под снег за один вдох и сразу вылетел: рог из кадра не уходит.
		{ 1.88, h * 0.3, -h * 0.8, h * 0.14, 1.3, -0.4, 0 },
		{ 1.94, h * 0.32, -h * 0.78, h * 0.16, 1.3, 0.5, 0 },
		{ 2.32, h * 0.1, h * 0.72, h * 0.15, 0.75, 1.3, -0.35 },
		{ 2.66, -h * 0.26, h * 0.62, h * 0.05, -0.35, 1.35, -0.3 },
		{ 3.06, -h * 0.14, h * 0.4, 0, -0.1, 0.9, 0.1 },
		{ 3.56, 0, h * 0.44, 0, 0.12, 0.5, 0 },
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
	-- Бугор: спина идёт под самым снегом от места нырка до рога, впереди неё ломается наст.
	local back = {}
	for i = 1, 14 do
		local k = h * (0.1 + 0.05 * rnd())
		back[i] = { e:shard(V3(k * 1.4, k, k * 1.5), AWAY, WHITE:Lerp(e.zone.ground, rnd() * 0.6)), polar(i * 2.4, h * 0.028 * i ^ 0.72), k, A(rnd() - 0.5, rnd() * 6, rnd() - 0.5) }
	end
	local function splash(at: Vector3, n: number, v: number)
		for i = 1, n do
			local a = i / n * TAU
			e:spray(at + polar(a, h * 0.12, 0.4), polar(a, v * (0.35 + 0.35 * (i % 3)), v * (1.2 - 0.25 * (i % 3))), 1, h * 0.12)
		end
		e:puff_(at, 12, h * 0.26, v * 1.1, WHITE)
		e:gust(at, 0.4)
	end
	e:cue(0.6, function()
		splash(V3(-h * 0.55, 0, h * 0.42), 12, 15)
		e:boom(1.2, "land", 0.75)
	end)
	for i = 0, 8 do
		e:cue(1.04 + i * 0.09, function()
			local x, _, z = swim(1.04 + i * 0.09)
			e:spray(V3(x, 0.3, z), V3(5, 7, -5), 2, h * 0.035)
			e:puff_(V3(x, 0, z), 2, h * 0.08, 6, WHITE)
			Sound.play("step", 1.5, 0.25)
		end)
	end
	e:cue(1.99, function()
		splash(V3(h * 0.32, 0, h * 0.16), 20, 24)
		e:boom(1.4, "smash", 0.8)
		e:flash(c("DDF4FF"))
	end)
	e:cue(2.14, function()
		Sound.voice(e.rig.id, "call", nil, 0.7)
	end)
	e:pose({ { 0, { jaw = -0.4 } }, { 0.6, {} }, { 1.86, {} }, { 2.14, { jaw = -0.8, tail = -0.5, spread = 1 } }, { 2.64, { tail = 0.6, jaw = -0.3 } }, { 3.14, { tail = -0.2, whip = 0.3 } }, { 3.56, { neck = 0.1 } }, { 4.6, {} } })
	e:act_("whip", 0.3, 0.6, 0.8, 1)
	return function(t: number, dt: number): ...any
		local x, y, z, pitch, yaw, roll = swim(t)
		for _, r in ridge do
			local up = pop(t, r[3], r[3] + 0.16) * (1 - soft(t, 2.55, 3.25))
			e:put(r[1], if up <= 0 then AWAY else r[2] + V3(0, r[4] * (up - 0.75), 0))
		end
		-- Бурун у самого рога.
		local cut = hump(t, 0.98, 1.1, 1.74, 1.86)
		for i, p in bow do
			local a = i / 6 * TAU + t * 3
			e:put(p, if cut <= 0 then AWAY else CF(V3(x, 0, z) + polar(a, h * 0.07, h * 0.03 * (cut - 1) + 0.2 * sin(t * 31 + i * 2))) * A(-0.5, a, 0.3))
		end
		-- Первый бугор бежит от хвоста к рогу, второй вспухает там, откуда он вылетит.
		local one, two = hump(t, 0.66, 0.8, 1.02, 1.16), hump(t, 1.72, 1.9, 1.98, 2.04)
		local u = soft(t, 0.72, 1.06)
		local spot = if t < 1.4 then V3(-h * 0.6, 0, h * 0.44):Lerp(V3(-h * 0.62, 0, h * 0.2), u) else V3(h * 0.31, 0, h * 0.15)
		local high = math.max(one, two)
		for i, p in back do
			local far = p[2].Magnitude / (h * 0.2)
			e:put(p[1], if high <= 0 then AWAY else CF(spot + p[2] * (0.7 + 0.5 * high) + V3(0, h * 0.11 * high * (1 - far * far) - p[3] * 0.75 * (1 - high) + 0.25 * sin(t * 40 + i * 2) * high, 0)) * p[4])
		end
		play(t, dt)
		return about(V3(x, y - mid, z), A(0, yaw, 0) * A(pitch, 0, 0) * A(0, 0, roll), mid), if t < 3 then "run" else "idle", 40
	end
end }

-- Рост. Сначала одна стопа во весь кадр, от шага прыгают ёлки. Камера уходит по хоботу вверх до глаза, хобот тянется обнюхать зрителя, и труба будит рассвет.
E.frost_mammoth = { time = 4.75, hero = { turn = -0.5, high = 0.09, look = 0.36, see = 1.4 }, shots = {
	{ t = 0, turn = 0.42, high = 0.14, look = 0.36, see = 1.3, on = 0 },
	-- Верх кадра ниже колена: выше голень выходит из-под шерсти, и видно, что она пустая.
	{ t = 0.46, turn = 0.4, high = 0.06, look = 0.1, see = 0.36, on = 0, side = 0.02 },
	{ t = 1.02, turn = 0.34, high = 0.06, look = 0.105, see = 0.37, on = 0, side = 0.02 },
	-- Длинный объектив: камера стоит дальше бивней, иначе они проходят сквозь неё.
	{ t = 1.42, turn = 0.34, high = 0.34, look = 0.66, see = 0.56, fov = 24, on = 0.6 },
	{ t = 1.62, turn = 0.31, high = 0.32, look = 0.65, see = 0.62, fov = 24, on = 0.9 },
	{ t = 1.95, turn = 0.14, high = 0.16, look = 0.5, see = 1.0, on = 0.9 },
	{ t = 2.85, turn = 0.02, high = 0.13, look = 0.5, see = 0.86, on = 0.9 },
	-- Труба сбоку: хобот дугой читается на небе, а не на своей же груди. Дальше камера с той же стороны и без склеек.
	{ t = 2.95, turn = -1.05, high = 0.05, look = 0.48, see = 1.34, side = -0.1, cut = true },
	{ t = 3.8, turn = -0.94, high = 0.05, look = 0.5, see = 1.48, side = -0.12 },
	{ t = 4.35, turn = -0.66, high = 0.07, look = 0.42, see = 1.46, side = -0.04 },
}, play = function(e: any): Move
	local h = e.tall
	local pale = c("DDF4FF")
	e.world.want, e.world.light = 0.45, 0.6
	local far = -h * 0.22
	local play = e:path({
		{ 0, 0, 0, yaw = 0.1 },
		{ 1.2, 0, 0, yaw = 0.1 },
		{ 1.95, 0, far, yaw = 0.05 },
		{ 9, 0, far, yaw = 0.05 },
	}, 0, 0.46)
	local step1, step2 = 1, 4.12
	-- Большой минус у jaw поднимает хобот дугой, голову при этом надо держать вниз: в крике она запрокидывается сама.
	e:pose({
		{ 0, { lift = -0.16, neck = -0.3, head = -0.2, jaw = 0.5 } },
		{ 0.34, { neck = -0.1 } },
		{ 0.44, {} },
		-- Шаг: вес ушёл на другие ноги, стопа повисла и упала. Тело не приседает, иначе из-под шерсти выходят колени.
		{ 0.7, { FR = { 0.34, -0.1, -0.3 }, shift = -0.03, roll = 0.03, pitch = 0.03, neck = 0.08 } },
		{ 0.88, { FR = { 0.36, -0.12, -0.25 }, shift = -0.032, roll = 0.035, pitch = 0.035, neck = 0.1 } },
		{ step1, { FR = { 0.016, 0, 0 }, neck = -0.1, roll = -0.02, pitch = -0.015 } },
		{ step1 + 0.2, { neck = 0.02 } },
		{ 1.95, {} },
		{ 2.2, { neck = -0.04, head = -0.12, jaw = -0.7, look = 0.12 } },
		{ 2.4, { neck = -0.1, head = -0.3, jaw = -1.25, look = 0.05, tilt = 0.1 } },
		{ 2.52, { neck = -0.07, head = -0.2, jaw = -1.0, look = -0.05, tilt = 0.12 } },
		{ 2.68, { neck = -0.12, head = -0.32, jaw = -1.35, look = -0.05, tilt = 0.12 } },
		{ 2.8, { neck = -0.08, head = -0.2, jaw = -0.9 } },
		-- Вдох и труба.
		{ 3.12, { neck = -0.3, head = -0.12, jaw = 0.6, slide = 0.05, lift = -0.04, ears = 0.5 } },
		{ 3.34, { neck = 0.32, head = -0.55, jaw = -2.6, chest = 0.12, slide = -0.03, lift = 0.02, ears = -1, flash = 1, tail = 0.5 } },
		{ 3.8, { neck = 0.3, head = -0.58, jaw = -2.7, chest = 0.12, look = 0.1, ears = -0.9, flash = 1, tail = 0.4 } },
		{ 3.98, { neck = 0.14, head = -0.2, jaw = -1, FL = { 0.34, -0.12, -0.25 }, shift = 0.03, roll = -0.03, pitch = 0.03 } },
		{ step2, { neck = -0.08, head = 0.02, jaw = -0.3, FL = { 0.016, 0, 0 }, roll = 0.02, pitch = -0.015 } },
		{ 5.2, {} },
	})
	lid(e, 1)
	e:cue(0.02, function()
		e:puff_(V3(0, 0, 0), 14, 6, 26, WHITE)
	end)
	e:cue(0.4, function()
		e:slam(V3(0, 0, 0), 0.8, "crash")
	end)
	local function step(at: Vector3, k: number)
		e:slam(at, k, "crash")
		e:gust(at, 0.5 * k)
		-- С ёлок ссыпается снег.
		for i, one in e.plants do
			if i <= 4 then
				local p = (e.stage:Inverse() * one.p:GetPivot()).Position
				Fx.burst(e.stage * CF(p + V3(0, 11, 0)), 5, { color = WHITE, size = 3, life = 1.1, speed = 7, gravity = 16, smoke = true, tex = Art.smoke })
			end
		end
	end
	e:cue(step1, function()
		step(V3(-h * 0.11, 0, -h * 0.16), 1.25)
	end)
	for i, at in { 1.6, 1.98 } do
		e:cue(at, function()
			e:slam(V3((i * 2 - 3) * h * 0.1, 0, far - h * 0.1), 0.55, "land")
		end)
	end
	for i, at in { 2.4, 2.68 } do
		e:cue(at, function()
			local p = (e.stage:Inverse() * e.rig:node("Trunk4")).Position
			e:puff_(p + V3(0, -0.5, -1.5), 3, 1.4, 6, WHITE)
			Sound.play("near", 0.55 + i * 0.1, 0.5)
		end)
	end
	e:cue(3.32, function()
		e:boom(1.8, "roar", 0.72)
		Sound.voice(e.rig.id, "call", nil, 0.8)
		e.world.want = 1
		e:flash(pale)
		e:gust(V3(0, 0, 0), 0.7)
		-- С загривка срывает снег.
		for _ = 1, 14 do
			local p = V3((rnd() - 0.5) * e.wide * 0.7, h * (0.62 + rnd() * 0.25), (rnd() - 0.5) * e.long * 0.4)
			e:spray(p, V3(p.X * 2, 6, 6), 1, 1.5)
		end
	end)
	e:cue(step2, function()
		step(V3(h * 0.12, 0, far - h * 0.2), 1)
	end)
	-- Лунный свет спереди сбоку: тёмная шерсть не сливается с ночью.
	local moon = e:glow(V3(-h * 0.9, h * 0.7, -h * 1.1), pale, h * 2.4, 1.1)
	return function(t: number, dt: number): ...any
		moon.Brightness = 1.1 * (1 - soft(t, 3.3, 4.2))
		local at, mood, speed = play(t, dt)
		for name, hit in { LegFR = step1, LegFL = step2 } :: { [string]: number } do
			if t > hit and t < hit + 0.2 then
				plant(e, name, at)
			end
		end
		return at, mood, speed
	end
end }

-- Свёрнутый панголин: морда к животу, хвост через голову, лапы поджаты. Середина клубка в долях роста.
local TUCK: { [string]: CFrame } = {
	Chest = CFrame.Angles(-1, 0, 0), Neck = CFrame.Angles(-1.2, 0, 0), Head = CFrame.Angles(-1.2, 0, 0), Tail = CFrame.Angles(-1.3, 0, 0), Tail2 = CFrame.Angles(-1.3, 0, 0), Tail3 = CFrame.Angles(-1, 0, 0),
	LegBL1 = CFrame.Angles(1.2, 0, 0), LegBR1 = CFrame.Angles(1.2, 0, 0), LegBL2 = CFrame.Angles(-1.6, 0, 0), LegBR2 = CFrame.Angles(-1.6, 0, 0), LegBL3 = CFrame.Angles(0.6, 0, 0), LegBR3 = CFrame.Angles(0.6, 0, 0),
}
local TUCK_MID = V3(0, 0.26, 0.11)
local SCALES = { c("1D6A45"), c("2F9A4C"), c("4FB148"), c("7CCB45"), c("C4E84A"), c("FFC938"), c("F5852B") }

-- Шишка. Клубок из чешуи катится по траве, влетает в гриб, отскакивает, докатывается обратно и разом раскрывается: это панголин, и перед глазами у него звёзды.
E.leaf_pangolin = { time = 2.9, hero = { turn = 0.36, high = 0.3, look = 0.38, see = 1.42 }, shots = {
	{ t = 0, turn = 0.25, high = 0.32, look = 0.34, see = 1.1, on = 0 },
	{ t = 0.5, turn = 0.1, high = 0.24, look = 0.42, see = 1.45, on = 0.75 },
	{ t = 1.0, turn = 0.12, high = 0.24, look = 0.42, see = 1.38, on = 0.8 },
	{ t = 1.5, turn = 0.24, high = 0.3, look = 0.44, see = 1.15 },
}, play = function(e: any): Move
	local h = e.tall
	local R = h * 0.34 -- радиус клубка
	local far = h * 0.85
	local hit, fall, stop, open, done = 0.5, 0.88, 1.06, 1.14, 1.42
	local z = -h * 0.1
	-- Прыжок тут ради лап: в клубке они висят, а в миг раскрытия встают на землю.
	local play = e:path({ { 0, 0, z, yaw = 1.5 }, { open - 0.06, 0, z, yaw = 1.5 }, { done, 0, z, how = "leap", high = 0.01, yaw = 0.2, sink = 0.01, set = 0.4 }, { 5, 0, z, yaw = 0.12 } }, open, done)
	-- Где клубок: x, высота середины, поворот. Катится без проскальзывания, отскочил с обратным вращением.
	local function ball(t: number): (number, number, number)
		if t < hit then
			local x = -far * (t / hit) ^ 1.3
			return x, 0, x / R
		elseif t < fall then
			local u = (t - hit) / (fall - hit)
			local x = -far + (far - h * 0.24) * u
			return x, h * 0.95 * u * (1 - u), -far / R + ((far - h * 0.24) / R + TAU) * u
		end
		local u = math.min(1, (t - fall) / (stop - fall))
		local x = -h * 0.24 * (1 - u) ^ 1.7
		return x, h * 0.2 * u * math.max(0, 0.5 - u), x / R + TAU + 0.22 * wobble(t, stop, 40, 9)
	end
	-- Чешуя: ряды от макушки к хвосту, от тёмной зелени к золоту. По золотому краю видно, как клубок крутится.
	local gold, ice = e.r.m == "gold", e.r.m == "ice"
	local function paint(k: Color3): Color3
		return if gold then k:Lerp(c("FFC938"), 0.75) elseif ice then k:Lerp(c("9FF4FF"), 0.6) else k
	end
	local shell, core = {}, {}
	for i = 1, 7 do
		local lat = 0.28 + (i - 1) * 0.43
		local n = math.max(3, math.floor(9.4 * sin(lat) + 0.5))
		for k = 1, n do
			local a = (k + (i % 2) * 0.5) / n * TAU
			local out = V3(sin(lat) * sin(a), math.cos(lat), sin(lat) * math.cos(a))
			local tip = V3(math.cos(lat) * sin(a), -sin(lat), math.cos(lat) * math.cos(a)) -- вдоль меридиана к хвосту
			out, tip = (out - tip * 0.3).Unit, (tip + out * 0.3).Unit -- кончик оттопырен
			local side = tip:Cross(out)
			local size = V3(R * 0.72, R * 0.26, R * 0.72)
			local place = CFrame.fromMatrix(V3(sin(lat) * sin(a), math.cos(lat), sin(lat) * math.cos(a)) * R * 0.86 + tip * R * 0.05, (tip + side).Unit, out, (side - tip).Unit)
			table.insert(shell, { e:shard(size, AWAY, paint(SCALES[i]:Lerp(SCALES[math.min(7, i + 1)], rnd() * 0.5))), place, size, if i > 4 then "Tail3" else "Chest" })
		end
	end
	for i = 1, 3 do
		core[i] = { e:box(Vector3.one * R * 1.05, AWAY, paint(SCALES[1])), A(i * 0.9, i * 1.3, i * 0.5), Vector3.one * R * 1.05 }
	end
	-- Сам зверь сложен внутри. Раскрытие: чешуя уходит ему на спину и в хвост, тело разворачивается.
	local rig, wrap, middle = e.rig, 1, CFrame.identity
	local place = rig.place
	rig.place = function(self: any, root: CFrame)
		if wrap > 0 then
			for name, turn in TUCK do
				local node = self.nodes[self.index[name]]
				node.rot = (node.rot :: CFrame):Lerp(turn, wrap)
			end
			root = root:Lerp(e.stage * middle * CF(-TUCK_MID * h * e.scaled), wrap)
		end
		place(self, root)
	end
	e:pose({
		{ 0, { shut = 1 } },
		{ done - 0.05, { shut = 1, neck = 0.1 } },
		-- Сидит, качается: голова ходит кругом.
		{ 1.5, { tilt = 0.4, look = 0.3, roll = 0.06 } },
		{ 1.66, { tilt = -0.1, neck = -0.15, look = -0.1, roll = -0.04 } },
		{ 1.82, { tilt = -0.4, look = -0.3, roll = -0.07 } },
		{ 1.98, { tilt = 0.1, neck = 0.1, look = 0.1 } },
		{ 2.12, { tilt = 0.25, look = 0.2 } },
		{ 2.24, {} },
	})
	e:act_("shake", 2.14, 0.5, 0.8)
	e:act_("tilt", 2.6, 1.1, 1, -1)
	lid(e, 1)
	-- Гриб-подушка: стоит на краю, от удара складывается и выпрямляется.
	local size = h * 0.58
	local cap = e:prop("pine_bit2", size, AWAY)
	local capAt = V3(-far - R - h * 0.26, -0.4, z)
	-- Пыль и трава из-под клубка, пока он на земле.
	for _, at in { 0.12, 0.26, 0.4, 0.9 } do
		e:cue(at, function()
			local x = ball(at)
			local way = if at < hit then 1 else -1
			e:puff_(V3(x + way * R * 0.5, 0, z), 3, h * 0.11, 9)
			e:spray(V3(x + way * R * 0.4, 0, z), V3(way * 8, 3, -1), 2, h * 0.05)
			e:boom(0.15, "step", 1.4)
		end)
	end
	e:cue(hit, function()
		e:boom(1.1, "jump", 0.75)
		Sound.play("land", 1.3, 0.8)
		e:gust(V3(-far, 0, 0), 0.4)
		e:spray(V3(-far - R, h * 0.4, z), V3(14, 8, -3), 6, h * 0.09) -- комья без искр: источники частиц уже на пределе
	end)
	e:cue(fall, function()
		e:boom(0.5, "land", 1.35)
	end)
	e:cue(open, function()
		e:boom(0.6, "jump", 1.3)
		flurry(e, V3(0, h * 0.35, z), "leaf", 14, h * 0.13, 20, c("7FD04A"), c("FFC938"))
	end)
	e:cue(done, function()
		e:boom(0.4, "land", 1.2)
		e:puff_(V3(0, 0, z), 7, h * 0.2, 13)
	end)
	local stars = {}
	for i = 1, 3 do
		stars[i] = e:orb("star", c("FFE66B"), h * 0.2)
	end
	e:cue(2.42, function()
		e:boom(0, "tame", 1.4)
	end)
	local bare_ = false -- чешуя уже убрана
	return function(t: number, dt: number): ...any
		local bend = 0.6 * wobble(t, hit, 17, 4.5)
		e:put(cap, CF(capAt - V3(0, (1 - pop(t, 0.02, 0.24)) * size * 1.2, 0)) * A(0, 0.5, 0) * A(0, 0, bend))
		local at, mood, speed = play(t, dt)
		local k = soft(t, open, done)
		local x, up, turn = ball(t)
		local grow = 0.62 + 0.38 * soft(t, 0, 0.2)
		wrap = 1 - k
		local _, yaw = at:ToOrientation()
		middle = CF(x, R * grow + up, z) * A(0, yaw, 0) * A(turn, 0, 0)
		if k < 1 then
			local gone = 1 - k * k
			for _, one in shell do
				local spot = middle * (one[2].Rotation + one[2].Position * grow * (1 + 0.5 * k))
				if k > 0 then
					local home = (e.stage:Inverse() * rig:node(one[4])).Position
					spot = spot.Rotation + spot.Position:Lerp(home, k * k)
				end
				one[1].Size = one[3] * grow * gone
				e:put(one[1], spot)
			end
			for _, one in core do
				one[1].Size = one[3] * grow * (1 - soft(t, open, open + 0.12))
				e:put(one[1], if t > open + 0.12 then AWAY else middle * one[2])
			end
		elseif not bare_ then
			bare_ = true
			for _, one in shell do
				e:put(one[1], AWAY)
			end
			for _, one in core do
				e:put(one[1], AWAY)
			end
		end
		local on = hump(t, 1.42, 1.54, 2.14, 2.32)
		local skull = (e.stage:Inverse() * rig:node("Head")).Position
		for i, p in stars do
			local a = t * 7 + i / 3 * TAU
			e:put(p, if on <= 0 then AWAY else CF(skull + polar(a, h * 0.24 * (2 - on), h * 0.3 + 0.2 * sin(a * 2))))
		end
		return at + V3(x, 0, 0), mood, speed
	end
end }

-- Скорлупа разлетелась, а он спит стоя на одной ноге, только крыльями качнул. Открыл глаз, поставил вторую ногу, вытянулся и молча уставился. Наклонил голову. Клацнул клювом в лицо и распахнул крылья.
E.moss_shoebill = { time = 3.3, hero = { turn = 0.28, high = 0.14, look = 0.36, see = 1.3 }, shots = {
	{ t = 0, turn = 0.36, high = 0.2, look = 0.4, see = 1.4, on = 0 },
	{ t = 0.42, turn = 0.44, high = 0.2, look = 0.46, see = 1.24, on = 0 },
	{ t = 0.72, turn = 0.5, high = 0.44, look = 0.62, see = 0.86, on = 0 },
	{ t = 1.0, turn = 0.42, high = 0.42, look = 0.6, see = 0.9, on = 0 },
	{ t = 1.45, turn = 0, high = 0.4, look = 0.62, see = 1.0 },
	{ t = 2.05, turn = 0, high = 0.56, look = 0.68, see = 0.62 },
	{ t = 2.45, turn = 0.02, high = 0.52, look = 0.66, see = 0.66 },
	{ t = 2.86, turn = 0.16, high = 0.16, look = 0.42, see = 1.34 },
}, play = function(e: any): Move
	local h = e.tall
	local play = e:path({ { 0, 0, 0, yaw = 0 }, { 9, 0, 0, yaw = 0 } }, 0, 0.3)
	local up = { 0.62, 0.1, -0.9 } -- поджатая нога
	-- Клюв чуть опущен, но бровь глаз не закрывает: взгляд должен читаться.
	local function nap(more: { [string]: any }): { [string]: any }
		local p = { neck = -0.16, head = 0.06, beat = -0.1, BL = up } :: { [string]: any }
		for k, v in more do
			p[k] = v
		end
		return p
	end
	local keys: { any } = {
		{ 0, nap({ neck = -0.3, beat = 0.5, spread = 1, shut = 1 }) },
		{ 0.16, nap({ beat = 0.8, spread = 1, roll = 0.1, shift = -0.03, shut = 1 }) },
		{ 0.34, nap({ beat = 0.1, spread = 0.6, roll = -0.07, shift = 0.03, shut = 1 }) },
		{ 0.48, nap({ shut = 1 }) },
		{ 0.52, nap({ shut = 1 }) },
		{ 0.521, nap({}) }, -- открыл глаз
		{ 0.72, nap({}) },
		{ 0.77, nap({ look = -0.3, tilt = 0.06 }) }, -- и щёлк головой на зрителя, как птица
		{ 0.86, nap({ look = -0.3, tilt = 0.06, shut = 0.3 }) },
		{ 0.88, nap({ look = -0.3, tilt = 0.06, shut = 1 }) },
		{ 0.94, nap({ look = -0.3, tilt = 0.06, shut = 1 }) },
		{ 0.95, nap({ look = -0.3, tilt = 0.06 }) },
		{ 1.02, nap({ look = -0.28, tilt = 0.05 }) },
		{ 1.16, { neck = -0.02, look = -0.1, lift = -0.02 } },
		{ 1.36, { neck = 0.32, head = -0.05, lift = 0.012 } },
		{ 1.55, { neck = 0.06 } },
		{ 2.04, { neck = 0.05 } },
		{ 2.14, { neck = 0.18, slide = 0.03 } },
	}
	-- Клацает: четыре раза, морда идёт на зрителя.
	for i = 0, 3 do
		table.insert(keys, { 2.2 + i * 0.1, { neck = -0.1, slide = -0.06, head = 0.05, jaw = -1.4, look = 0.05 } })
		table.insert(keys, { 2.25 + i * 0.1, { neck = -0.12, slide = -0.06, head = -0.03, jaw = 0.25, look = -0.05 } })
		e:cue(2.26 + i * 0.1, function()
			e:boom(0.35, "crack", 1.25 + (i % 2) * 0.12)
			Sound.play("step", 1.7, 0.7)
		end)
	end
	-- Один взмах: собрался, распахнулся во всю ширину и так остался.
	for _, k in {
		{ 2.62, { neck = -0.12, slide = -0.03 } },
		{ 2.84, { neck = -0.24, head = 0.08, lift = -0.06, fold = 0.6, beat = -0.3 } },
		{ 3.14, { neck = 0.22, chest = 0.1, lift = 0.015, beat = 0.62, spread = 1, jaw = -0.45 } },
		{ 3.4, { neck = 0.16, chest = 0.08, beat = 0.52, spread = 1, jaw = -0.2 } },
		{ 4.4, { neck = 0.1, chest = 0.06, beat = 0.42, spread = 1 } },
		{ 5.2, {} },
	} :: { any } do
		table.insert(keys, k)
	end
	e:pose(keys)
	lid(e, 1)
	e:act_("tilt", 1.58, 0.56, 1.15, 1)
	local open = 3.02
	e:cue(0.03, function()
		flurry(e, V3(0, h * 0.35, 0), "leaf", 16, 1.6, 20, c("7FD04A"), c("2F7A3A"))
	end)
	e:cue(0.52, function()
		Sound.play("click", 0.6, 0.6)
	end)
	e:cue(0.73, function()
		Sound.play("click", 0.9, 0.8)
	end)
	e:cue(1.2, function()
		e:boom(0.4, "land", 1.2)
		e:puff_(V3(h * 0.08, 0, 0), 5, 1.8, 9)
	end)
	e:cue(open, function()
		e:boom(0.8, "land", 0.8)
		Sound.voice(e.rig.id, "call", nil, 0.5)
		e:gust(V3(0, 0, 2), 0.6)
		e:slam(V3(0, 0, 0), 0.4, "zone")
		flurry(e, V3(0, h * 0.5, 1), "leaf", 22, 1.5, 26, c("8FE05A"), c("E9D24C"))
	end)
	return function(t: number, dt: number): ...any
		return play(t, dt)
	end
end }

-- Просто пригорок с деревом. Дрогнула крона, пригорок качнулся на один бок, на другой, и из-под него вышла добрая старая морда. Где ступила, выросли грибы и цветы.
E.grove_tortoise = { time = 3.95, hero = { turn = 0.42, high = 0.16, look = 0.34, see = 1.4 }, shots = {
	{ t = 0, turn = 0.6, high = 0.3, look = 0.4, see = 1.35, on = 0 },
	{ t = 0.4, turn = 0.72, high = 0.28, look = 0.42, see = 1.42, on = 0, side = 0.06 },
	{ t = 1.05, turn = 0.74, high = 0.24, look = 0.4, see = 1.34, on = 0, side = 0.08 },
	{ t = 1.75, turn = 0.42, high = 0.12, look = 0.42, see = 1.2, on = 0.5 },
	{ t = 2.25, turn = 0.2, high = 0.16, look = 0.56, see = 0.98, on = 0.8 },
	{ t = 2.75, turn = 0.24, high = 0.08, look = 0.4, see = 1.18, on = 0.6 },
	{ t = 3.3, turn = 0.34, high = 0.09, look = 0.35, see = 1.34 },
}, play = function(e: any): Move
	local h = e.tall
	e.world.want, e.world.light = 0.6, 0.6
	local fz = -h * 0.14
	local play = e:path({
		{ 0, 0, 0, yaw = 0.15 },
		{ 2.35, 0, 0, yaw = 0.15 },
		{ 3.0, 0, fz, yaw = 0.2 },
		{ 9, 0, fz, yaw = 0.2 },
	}, 0, 0.42)
	local lie = { lift = -0.2, neck = -0.4, head = -0.25, shut = 1, tail = -0.4 }
	e:pose({
		{ 0, lie },
		{ 0.92, lie },
		{ 1.2, { lift = -0.13, roll = 0.15, pitch = -0.05, neck = -0.42, head = -0.25, shut = 1, tail = -0.3 } },
		{ 1.5, { lift = -0.08, roll = -0.12, pitch = 0.09, neck = -0.3, head = -0.2, shut = 1 } },
		{ 1.78, { lift = 0.01, neck = 0.02, shut = 1 } },
		-- Зевнула: jaw сам запрокидывает голову, поэтому head вниз.
		{ 2.02, { neck = -0.06, head = -0.42, jaw = -1.05, shut = 1, tilt = 0.06 } },
		{ 2.26, { neck = -0.04, head = -0.42, jaw = -0.95, shut = 1, tilt = -0.05 } },
		{ 2.46, { neck = -0.06 } },
		{ 3.2, {} },
	})
	lid(e, 1)
	local hit = e:act_("stomp", 2.5, 0.95, 1, -1)
	local crown = V3(0, h * 0.86, h * 0.08)
	e:cue(0.62, function()
		flurry(e, crown, "leaf", 14, 1.5, 11, c("6FC24E"), c("E9D24C"))
		Sound.play("near", 0.7, 0.6)
	end)
	for i, one in { { 0.98, 1 }, { 1.3, -1 }, { 1.62, 1 } } do
		e:cue(one[1], function()
			e:boom(0.9 - i * 0.15, "crash", 0.55 + i * 0.08)
			for k = -1, 2 do
				e:spray(V3(one[2] * e.wide * 0.4, 0.5, k * h * 0.2), V3(one[2] * 9, 7, 0), 2, 1.5)
			end
			e:puff_(V3(one[2] * e.wide * 0.4, 0, 0), 6, 3.2, 14)
			if i ~= 2 then
				flurry(e, crown, "leaf", 8, 1.4, 10, c("6FC24E"), c("E9D24C"))
			end
		end)
	end
	-- Волна цветов от шага: ближние раньше.
	local buds = {}
	for i = 1, 11 do
		local a = -2.5 + i / 11 * 4.9
		local r = h * (0.56 + 0.2 * (i * 7 % 5) / 4) * (if math.abs(a) > 1.9 then 0.8 else 1)
		local id = if i % 2 == 0 then "pine_bit1" else "pine_bit2"
		local size = h * (0.09 + 0.06 * (i * 3 % 4) / 3) * (if math.abs(a) < 0.9 then 0.75 else 1) -- перед лапами мелкие, чтобы их не закрыть
		buds[i] = { e:prop(id, size, AWAY), polar(a + pi, r, 0) + V3(0, 0, fz), size, 0.05 + (i * 5 % 11) * 0.03, i * 1.9 }
	end
	e:cue(hit, function()
		e.world.want = 1
		e:slam(V3(-h * 0.12, 0, fz - h * 0.2), 1.05, "crash")
		Sound.play("tame", 0.9, 0.8)
		flurry(e, V3(0, 1, fz - h * 0.2), "glow", 24, 1.2, 26, c("FFF7B0"), c("8FFFD8"))
	end)
	return function(t: number, dt: number): ...any
		for _, b in buds do
			local up = pop(t, hit + b[4], hit + b[4] + 0.3)
			e:put(b[1], if up <= 0 then AWAY else CF(b[2] - V3(0, (1 - up) * b[3] * 1.1, 0)) * A(0, b[5], 0) * A(wobble(t, hit + b[4] + 0.2, 16, 4) * 0.25, 0, 0))
		end
		return play(t, dt)
	end
end }

-- Из яйца проросло дерево: ветви тянутся вверх, на них листья. Под деревом открылись глаза. Это рога. Он кланяется, и от взмаха рогов приходит утро.
E.spirit_stag = { time = 4.95, bowl = true, hero = { turn = 0.44, high = 0.12, look = 0.41, see = 1.4 }, shots = {
	{ t = 0, turn = 0.25, high = 0.2, look = 0.19, see = 0.42, on = 0 },
	{ t = 1.0, turn = 0.1, high = 0.19, look = 0.22, see = 0.38, on = 0 },
	{ t = 1.4, turn = 0.02, high = 0.2, look = 0.21, see = 0.25, on = 0 },
	{ t = 1.62, turn = 0, high = 0.2, look = 0.21, see = 0.24, on = 0 },
	{ t = 1.86, turn = 0.02, high = 0.16, look = 0.34, see = 0.9, on = 0.3 },
	{ t = 2.15, turn = 0.04, high = 0.08, look = 0.5, see = 1.5, on = 0.6 },
	{ t = 2.9, turn = 0.3, high = 0.07, look = 0.42, see = 1.24 },
	{ t = 3.6, turn = 0.2, high = 0.09, look = 0.34, see = 1.02 },
	{ t = 4.3, turn = 0.34, high = 0.08, look = 0.45, see = 1.36 },
}, play = function(e: any): Move
	local h = e.tall
	e.world.want, e.world.light = 0.42, 0.42
	local cub = e.cub
	e:scale(cub * 0.4) -- рога шире чаши: внутри он совсем маленький и растёт уже над краем
	local fx, fz = -h * 0.22, -h * 0.36
	local egg = bare(e, 1.8, 1.9) -- дикий растёт прямо из травы
	local play = e:path({
		{ 0, 0, 0, y = 1.2 * egg, yaw = -0.1 },
		{ 0.5, 0, 0, y = 2.0 * egg, yaw = -0.05 },
		{ 1.2, 0, 0, y = 1.5 * egg, yaw = 0.35 }, -- глаза у него по бокам: смотрит вполоборота
		{ 1.75, 0, 0, y = 1.7 * egg, yaw = 0.78 },
		-- Прыжок наискось к зрителю: сбоку видна дуга спины.
		{ 2.27, -h * 0.22, -h * 0.22, how = "leap", high = h * 0.17, yaw = 0.8, sink = 0.28, set = 0.5 },
		{ 2.5, -h * 0.22, -h * 0.22, yaw = 0.7 },
		{ 3.15, fx, fz, yaw = 0.25 },
		{ 9, fx, fz, yaw = 0.25 },
	}, 1.78, 2.2, { 0.05, 1.25, cub * 1.15 })
	e:pose({
		{ 0, { neck = -0.3, head = -0.3, shut = 1 } },
		{ 1.1, { neck = -0.25, head = -0.3, shut = 1 } },
		{ 1.3, { neck = -0.05, head = 0, shut = 1 } },
		{ 1.34, { neck = -0.05, flash = 1 } },
		{ 1.6, { neck = -0.02, look = 0.15 } },
		{ 1.7, {} },
		-- Вытянулся: передние ушли к месту посадки, задние ещё толкают.
		{ 1.92, { F = { 0.5, -0.4, -0.7 }, B = { 0.06, 0.6, -0.5 }, neck = 0.1, pitch = 0.12 } },
		{ 2.1, { F = { 0.3, -0.75, -0.1 }, B = { 0.3, 0.65, -0.8 }, neck = 0.16, head = -0.06 } },
		{ 2.25, { F = { 0.02, -0.4, 0.1 }, B = { 0.2, 0.2, -0.3 }, neck = 0.1 } },
		{ 2.36, {} },
		{ 3.95, {} },
		{ 4.2, { neck = 0.22, head = 0.22, chest = 0.06, spread = 1, flash = 1 } }, -- взмах рогами
		{ 4.6, { neck = 0.14, head = 0.06, chest = 0.05 } },
		{ 5.4, {} },
	})
	e:act_("bow", 3.0, 1.15, 1.15)
	-- Ступает неслышно: под копытом вместо пыли загорается трава.
	e.body.onFoot = function(_: string, at: Vector3, power: number)
		if e.t > 2 and e.t < e.time then
			flurry(e, at + V3(0, 0.4, 0), "glow", 5, 1.1, 7 + 5 * power, c("F4FFA8"), c("8FFFB0"))
			Sound.play("coin", 0.5 + rnd() * 0.12, 0.25)
		end
	end
	for i = 0, 5 do
		e:cue(0.12 + i * 0.2, function()
			Sound.play("near", 0.8 + i * 0.09, 0.3)
			flurry(e, V3(0, 4.4 + i * 0.2, 0), "leaf", 3, 0.6, 6, c("8FE05A"), c("3F9A4A"))
		end)
	end
	e:cue(1.34, function()
		Sound.play("zone", 1.3, 0.5)
	end)
	e:cue(1.8, function()
		e:shatter()
		e:boom(0.7, "jump", 0.7)
		flurry(e, V3(0, 3, 0), "leaf", 24, 1.7, 26, c("8FE05A"), c("E9D24C"))
	end)
	local wake = 4.12
	e:cue(wake, function()
		e.world.want = 1
		e:boom(0.8, "win", 0.8)
		e:flash(c("FFF3C0"))
		e:gust(V3(fx, 0, fz), 0.7)
		local top = (e.stage:Inverse() * e.rig:node("Head")).Position + V3(0, h * 0.2, 0)
		flurry(e, top, "leaf", 26, 1.8, 30, c("8FE05A"), c("FFE07A"))
		flurry(e, top, "glow", 26, 1.4, 26, c("FFF7B0"), c("B8FF9A"))
	end)
	-- Светлячки: вылетели из яйца, кружат вокруг, на взмахе садятся в рога и там остаются.
	-- Лунный свет спереди: тёмная шерсть не сливается с ночным лесом.
	local moon = e:glow(V3(-h * 0.7, h * 0.75, -h * 1.1), c("D6FFE4"), h * 2.2, 0)
	local flies = {}
	for i = 1, 9 do
		flies[i] = e:orb("glow", if i % 3 == 0 then c("B8FF9A") else c("FFF0A0"), h * 0.065)
	end
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		moon.Brightness = 1.3 * soft(t, 1.9, 2.4) * (1 - soft(t, wake, wake + 0.8))
		local wide, sit = soft(t, 1.7, 2.5), soft(t, wake - 0.35, wake + 0.25)
		for i, p in flies do
			local a = t * (0.9 + i % 3 * 0.25) + i * 0.7 * TAU / 2.3
			local near = polar(a, 1.2 + 0.7 * (i % 3), 3.4 + 2.6 * ((t * 0.35 + i * 0.37) % 1))
			local round = polar(a, h * (0.36 + 0.05 * (i % 3)), h * (0.3 + 0.07 * (i % 5) + 0.03 * sin(t * 2 + i))) + V3(e.here and e.here.X or 0, 0, e.here and e.here.Z or 0)
			local horn = (e.stage:Inverse() * e.rig:node(if i % 2 == 0 then "HornL" else "HornR")) * V3((if i % 2 == 0 then -1 else 1) * h * (0.06 + 0.035 * i), h * (0.1 + 0.05 * (i * 3 % 5)), 0)
			local place = near:Lerp(round, wide):Lerp(horn, sit)
			e:put(p, if t < 0.05 then AWAY else CF(place))
		end
		return at, mood, speed
	end
end }

return E
