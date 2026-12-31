--!strict
-- Появления: Особые и секретные. Приёмы и правила в docs/hatch.md.
local Kit = require(script.Parent.Parent.ActKit)
local Make = require(script.Parent.Parent.Make)
local Acting = require(script.Parent.Parent.Acting)
local V3, A, CF, rnd, sin, pi, TAU, WHITE, BLACK = Vector3.new, CFrame.Angles, CFrame.new, math.random, math.sin, math.pi, math.pi * 2, Color3.new(1, 1, 1), Color3.new()
local Rig, Dome = require(script.Parent.Parent.Rig), require(script.Parent.Parent.Dome)
local hump, Sound = Kit.hump, require(script.Parent.Parent.Sound)
local c, ramp, soft, pop, polar = Kit.c, Kit.ramp, Kit.soft, Kit.pop, Kit.polar
local HIDE = CF(0, -500, 0)
type Move = Kit.Move

-- Поза дорожками: у каждого канала свои ключи { секунда, число }, у лап { секунда, вверх, назад, наклон }. Крылья машут, пока шея держит своё.
-- Дорожки сводятся в общие ключи один раз, до начала сцены. До первого и после последнего ключа канал держит крайнее значение.
type Lane = { { number } }
local PAWS = { F = true, B = true, FL = true, FR = true, BL = true, BR = true }
local function lanes(all: { [string]: Lane }, till: number): { Acting.Key }
	local keys = {}
	local n = math.ceil(till * 24)
	for i = 0, n do
		local t = i / 24
		local pose: { [string]: any } = {}
		for name, lane in all do
			local k = 1
			while k < #lane and lane[k + 1][1] <= t do
				k += 1
			end
			local a, b = lane[k], lane[k + 1]
			local function read(j: number): number
				if t <= a[1] or not b then
					return a[j]
				end
				return Acting.glide(lane :: any, k, (t - a[1]) / (b[1] - a[1]), b[1] - a[1], function(key: any): number
					return key[j]
				end)
			end
			pose[name] = if PAWS[name] then { read(2), read(3), read(4) } else read(2)
		end
		keys[i + 1] = { t, pose }
	end
	return keys
end

-- Источник частиц, который едет за костью. Возвращает деталь и сам источник: сцена включает и гасит его через Enabled.
local function stream(e: any, size: number, d: Make.Soft): (BasePart, ParticleEmitter)
	local p = Make.part(Vector3.one * size, CF(), WHITE, e.props)
	p.Transparency, p.CastShadow = 1, false
	e:put(p, HIDE)
	local s = Make.soft(p, d)
	s.Enabled = false
	return p, s
end

-- На крупном плане зверь не моргает: случайное моргание гасит глаза ровно на рыке. После till моргает как всегда.
local function stare(e: any, t: number, till: number)
	local a = e.rig.anim
	if t < till then
		a.blink = math.huge
	elseif a.blink == math.huge then
		a.blink = 0
	end
end

local E: { [string]: Kit.Act } = {}

-- Молния раскалывает яйцо. Волк вылетает боком, тормозит в снегу, рычит в лицо, подходит и воет: гроза отвечает.
E.storm_wolf = { time = 4.9, hero = { turn = 0.5, high = 0.1, look = 0.355, see = 1.37 }, shots = {
	-- Бросок в профиль: камера низко и сбоку, волк летит через кадр.
	{ t = 0, turn = 0.15, high = 0.1, look = 0.26, see = 1.0, on = 0.55 },
	{ t = 0.62, turn = 0.05, high = 0.09, look = 0.3, see = 1.15, on = 0.95 },
	{ t = 1.25, turn = -0.1, high = 0.1, look = 0.3, see = 1.02 },
	-- Морда крупно: оскал и глаза.
	{ t = 1.45, turn = 0.44, high = 0.12, look = -0.03, see = 0.62, node = "Head", fov = 34, cut = true },
	{ t = 2.35, turn = 0.34, high = 0.1, look = -0.02, see = 0.5, node = "Head", fov = 34 },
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
	-- Разворот на юзе ведёт сама сцена (turn ниже): корпус доворачивается за головой, поэтому дальше все повороты пути считаются от -1.4.
	local TURN = 1.4
	local play = e:path({
		{ 0, 0, 0, yaw = -1.5, y = 1.2 },
		{ 0.62, side, back * 0.75, how = "leap", high = h * 0.2, yaw = -1.35, sink = 0.01, set = 0.42 },
		{ 1.24, side + h * 0.15, back, how = "slide", yaw = -1.35 },
		{ 2.35, side + h * 0.15, back, yaw = 0.1 - TURN },
		{ 3.35, 0, 0, yaw = 0.45 - TURN },
		{ 4.2, 0, 0, yaw = 0.4 - TURN },
	}, 0, 0.5)
	if e.n and e.n.cap then
		-- Крышка яйца летит вправо, навстречу ему: за спиной она сливалась бы с ним.
		e.n.cap.v, e.n.cap.spin = V3(-19, 34, 5), V3(3, 1, 6)
	end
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
	-- На юзе голова уже смотрит на зрителя, корпус догоняет, зад заносит. На рыке шея вытянута вверх: борода не закрывает пасть.
	e:pose(lanes({
		look = { { 0.5, 0 }, { 0.76, 0.75 }, { 0.92, 0.3 }, { 1.1, 0 }, { 4.6, 0 }, { 5.3, -0.75 } },
		chestY = { { 0.54, 0 }, { 0.8, 0.25 }, { 1.1, 0 }, { 4.6, 0 }, { 5.3, -0.12 } },
		roll = { { 0.6, 0 }, { 0.86, 0.12 }, { 1.24, -0.04 }, { 1.45, 0 } },
		neck = { { 1.45, 0 }, { 1.76, 0.25 }, { 2.2, 0.25 }, { 2.5, 0 } },
		head = { { 1.5, 0 }, { 1.76, -0.42 }, { 2.2, -0.42 }, { 2.45, 0 } },
		jaw = { { 1.6, 0 }, { 1.76, -0.42 }, { 2.2, -0.42 }, { 2.4, 0 } },
	}, 5.4))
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
		at *= A(0, TURN * soft(t, 0.6, 1.2), 0)
		stare(e, t, 2.5)
		if t < cry - 0.05 then
			e.world.want = if t > 1.6 and t < 1.75 then 0.7 else 0.42
		end
		eyes.Parent.CFrame = e.rig:node("Head")
		eyes.Brightness = 2.2 * hump(t, 1.5, 1.75, 2.3, 2.9) + 3 * hump(t, cry - 0.1, cry + 0.1, cry + 0.8, cry + 1.6)
		return at, mood, speed
	end
end }

-- Феникс. Уголёк в золе: птенец спит под крылом. Два взмаха, на каждом он вырастает, огонь уносит его в круг над землёй, и он садится, распахнув крылья, уже рассветом.
E.phoenix = { time = 5, hero = { turn = 0.36, high = 0.16, look = 0.37, see = 1.42 }, shots = {
	-- Клубок в золе крупно, из-под крыла поднимается голова.
	{ t = 0, turn = 0.3, high = 0.2, look = 0.1, see = 0.44, on = 0 },
	{ t = 0.95, turn = 0.12, high = 0.12, look = 0.13, see = 0.4, on = 0 },
	-- Первый взмах: отъезд ровно настолько, насколько он вырос.
	{ t = 1.5, turn = 0.05, high = 0.08, look = 0.2, see = 0.6, on = 0 },
	{ t = 1.9, turn = 0.02, high = 0.05, look = 0.24, see = 0.68, on = 0 },
	{ t = 2.12, turn = 0, high = 0.05, look = 0.34, see = 1.1, on = 0.3 },
	-- Летит: камера стоит у земли и только провожает взглядом.
	{ t = 2.5, turn = -0.05, high = 0.05, look = 0.41, see = 1.4, on = 0.55 },
	{ t = 3.3, turn = 0.1, high = 0.05, look = 0.43, see = 1.5, on = 0.5 },
	{ t = 3.9, turn = 0.24, high = 0.05, look = 0.42, see = 1.36, on = 0.8 },
	{ t = 4.35, turn = 0.32, high = 0.09, look = 0.4, see = 1.34 },
}, play = function(e: any): Move
	local h = e.tall
	local fire, gold = c("FF7A2E"), c("FFD36A")
	e.world.want, e.world.light = 0.12, 0.14
	-- Гнездо из золы: тёмные комья и угли между ними. Взмахи разносят его.
	local nest = {}
	for i = 1, 16 do
		-- Перед зрителем зола лежит низко: птенца видно целиком.
		local a, front = i / 16 * TAU, -math.cos(i / 16 * TAU)
		local at = polar(a, h * (0.085 + 0.012 * (i % 3)), 0.25 - 0.1 * front)
		local k = 1 - 0.3 * front + (i % 3) * 0.14
		nest[i] = { e:shard(V3(1.7, 0.9, 1.5) * k, CF(at) * A(a * 3, a * 2, 0.4), c("3B3034"):Lerp(c("7C6C70"), i % 4 * 0.25)), at }
	end
	local coals = {}
	for i = 1, 14 do
		local a = i * 2.4 + 1
		coals[i] = e:shard(Vector3.one * (0.5 + i % 3 * 0.16), CF(polar(a, h * (0.03 + 0.007 * i), 0.25)) * A(a, 0, a), c("5A1E12"), true)
	end
	local play = e:path({
		{ 0, 0, 0, yaw = -0.7 },
		{ 0.9, 0, 0, yaw = -0.5 },
		{ 1.95, 0, 0, yaw = -0.9 },
		-- Круг идёт через камеру: влево в профиль, грудью на зрителя, вправо в профиль. Спины и хвоста веером в кадре нет.
		{ 2.42, h * 0.44, h * 0.42, y = h * 0.23, how = "fly", yaw = -1.35 },
		{ 2.84, h * 0.5, h * 0.1, y = h * 0.3, how = "fly", yaw = -0.2 },
		{ 3.3, -h * 0.12, h * 0.02, y = h * 0.29, how = "fly", yaw = 1.05 },
		{ 3.68, -h * 0.42, h * 0.22, y = h * 0.25, how = "fly", yaw = 0.95 },
		{ 4.0, -h * 0.2, h * 0.14, y = h * 0.14, how = "fly", yaw = 0.35 },
		{ 4.25, 0, 0, how = "fly", yaw = 0 },
		{ 6, 0, 0, yaw = -0.06 },
	}, 1.92, 2.45, { 1.22, 1.5, 0.46 })
	-- Спит клубком: шея под крылом. Проснулся, вытянулся, собрал крылья.
	e:pose(lanes({
		neck = { { 0, -0.75 }, { 0.28, -0.75 }, { 0.8, 0.12 }, { 1.1, -0.25 }, { 1.3, 0.2 }, { 1.7, -0.3 }, { 1.98, 0.1 }, { 2.4, -0.25 }, { 3.6, -0.2 }, { 4.05, 0.25 }, { 4.4, -0.2 }, { 4.8, 0.14 }, { 5.6, 0 } },
		look = { { 0, -0.9 }, { 0.3, -0.9 }, { 0.75, 0.35 }, { 1.05, 0.1 }, { 4.2, 0 }, { 4.7, -0.1 }, { 5.6, 0 } },
		head = { { 0, -0.5 }, { 0.3, -0.5 }, { 0.75, 0.1 }, { 1.1, 0 }, { 4.1, -0.1 }, { 4.45, 0.12 }, { 4.8, 0 } },
		shut = { { 0, 1 }, { 0.36, 1 }, { 0.42, 0 } },
		lift = { { 0, -0.16 }, { 0.35, -0.16 }, { 0.8, -0.03 }, { 1.08, -0.1 }, { 1.3, 0.02 }, { 1.72, -0.12 }, { 1.98, 0.02 }, { 2.4, 0 }, { 4.2, 0 }, { 4.4, -0.1 }, { 4.75, 0.01 }, { 5, 0 } },
		fold = { { 0, 1 }, { 0.7, 0.9 }, { 1.05, 0.2 }, { 1.2, -0.3 }, { 1.45, -0.2 }, { 1.7, -0.2 }, { 4.2, -0.35 }, { 4.8, -0.3 }, { 5.8, 0 } },
		-- Взмахи: замах вверх дольше, удар вниз короткий.
		beat = { { 0, -0.5 }, { 0.75, -0.4 }, { 1.14, 1.05 }, { 1.32, -0.95 }, { 1.46, -0.8 }, { 1.8, 1.25 }, { 2.02, -1.15 }, { 2.3, 0.95 }, { 2.46, -0.9 }, { 2.74, 0.75 }, { 2.9, -0.55 }, { 3.15, 0.1 }, { 3.6, 0 }, { 3.85, 1.1 }, { 4.02, -0.7 }, { 4.2, 0.95 }, { 4.36, -0.6 }, { 4.76, 0.12 }, { 5.2, -0.06 }, { 5.9, 0 }, { 6.4, 0 } },
		spread = { { 0, 0 }, { 0.9, 0 }, { 1.15, 1 }, { 5.2, 1 }, { 6, 0 } },
		pitch = { { 0, -0.05 }, { 1.7, -0.12 }, { 2.05, 0.5 }, { 2.5, 0.1 }, { 3.4, -0.12 }, { 3.8, 0.2 }, { 4.05, 0.42 }, { 4.3, 0.05 }, { 4.6, 0.06 }, { 5.4, 0 } },
		roll = { { 2.1, 0 }, { 2.45, 0.2 }, { 2.8, -0.42 }, { 3.2, -0.4 }, { 3.65, 0.05 }, { 4, 0 } },
		tail = { { 0, -0.5 }, { 0.8, -0.2 }, { 1.15, 0.2 }, { 1.4, -0.1 }, { 1.95, 0.3 }, { 2.4, -0.35 }, { 3.6, -0.3 }, { 4.1, 0.1 }, { 4.5, 0.35 }, { 5.2, 0.1 } },
		jaw = { { 0.8, 0 }, { 0.92, -0.45 }, { 1.05, 0 }, { 4.3, 0 }, { 4.5, -0.7 }, { 4.9, -0.6 }, { 5.15, 0 } },
		flash = { { 1.1, 0 }, { 1.3, 1 }, { 1.6, 0 }, { 1.98, 1 }, { 4.2, 0.4 }, { 4.5, 1 }, { 5.4, 0 } },
		-- В полёте лапы поджаты, перед посадкой выброшены вперёд.
		B = { { 1.98, 0, 0, 0 }, { 2.2, 0.45, 0.6, -1 }, { 3.6, 0.45, 0.7, -1.1 }, { 4.0, 0.3, -0.4, 0.2 }, { 4.24, 0, 0, 0 } },
	}, 6.2))
	-- Хвост и концы крыльев оставляют огонь в воздухе.
	local flames = {}
	for i, name in { "WingL3", "WingR3", "Tail2" } do
		local p, s = stream(e, h * 0.07, { tex = "glow", colors = { "FFF0A8", "FF9A2E", "E8351A" }, size = h * 0.085, rate = 60, life = 0.8, speed = h * 0.05, up = h * 0.3, glow = 1, grow = 0.2 })
		flames[i] = { p = p, s = s, name = name }
	end
	local ash, sparks = stream(e, h * 0.2, { tex = "ember", colors = { "FFE08A", "FF6A1F" }, size = 0.6, rate = 14, life = 1.4, speed = 3, up = 9, glow = 1, spin = 200 })
	e:put(ash, CF(0, 1, 0))
	sparks.Enabled = true
	local light = e:glow(V3(0, h * 0.2, -h * 0.1), fire, h * 1.5, 0)
	e:cue(0.85, function()
		e:boom(0, "tame", 1.55)
	end)
	local function gale(at: number, power: number)
		e:cue(at, function()
			e:boom(0.7 * power, "nitro", 1.35 - 0.25 * power)
			e:gust(V3(0, 0, 0), 0.4 * power)
			e:puff_(V3(0, 0, 0), 9, h * 0.09 * power, h * 1.1 * power, c("B9A7A4"))
			for i = 1, 9 do
				local a = i * 0.7
				e:toss(e:shard(Vector3.one * (0.5 + rnd() * 0.5), CF(polar(a, 2, 1)), if i % 2 == 0 then fire else gold, true), polar(a, h * (0.6 + rnd() * 0.5), h * (0.4 + rnd() * 0.5)) * power)
			end
		end)
	end
	gale(1.27, 0.75)
	gale(1.95, 1.2)
	e:cue(1.95, function()
		e:flash(gold)
		for _, one in nest do
			e:toss(one[1], one[2] * (h * 0.06) + V3(0, 14 + rnd() * 16, 0))
		end
		for i, p in coals do
			e:toss(p, polar(i * 2.4 + 1, h * 0.7, 12 + rnd() * 18))
		end
		table.clear(nest)
		table.clear(coals)
	end)
	for i, at in { 2.4, 2.86, 3.98 } do
		e:cue(at, function()
			e:boom(0.2, "jump", 0.55 + i * 0.05)
		end)
	end
	e:cue(4.24, function()
		e:slam(V3(0, 0, 0), 0.85, "land")
		e:gust(V3(0, 0, 0), 0.6)
	end)
	e:cue(4.42, function()
		e:boom(0.5, "roar", 1.7)
		e.world.want = 1
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		if t < 4.4 then
			e.world.want = 0.12 + 0.16 * hump(t, 1.2, 1.3, 1.4, 1.8) + 0.42 * soft(t, 1.92, 2.3)
		end
		local heat = 0.25 + 0.2 * sin(t * 7) + 0.6 * soft(t, 0.4, 1.2)
		for i, p in coals do
			p.Color = c("5A1E12"):Lerp(if i % 3 == 0 then gold else fire, math.clamp(heat + 0.2 * sin(t * 9 + i), 0, 1))
		end
		light.Parent.CFrame = e.rig:node("Chest")
		light.Brightness = 0.5 + 0.5 * soft(t, 0.4, 1.1) + 1.4 * hump(t, 1.2, 1.32, 1.4, 1.9) + 1.6 * hump(t, 1.92, 2.05, 4.4, 5.4)
		for i, f in flames do
			-- Кость крыла это сустав: огонь срывается с самого кончика.
			f.p.CFrame = e.rig:node(f.name) * CF(if i == 3 then Vector3.zero else V3((i * 2 - 3) * h * 0.14, h * 0.16, h * 0.05)) * CF(0, 0, if i == 3 then h * 0.14 else 0)
			f.s.Enabled = t > 1.96 and t < 4.2
		end
		if t > 1.95 then
			sparks.Enabled = false
		end
		return at, mood, speed
	end
end }

-- Король йети. Кулаки раньше морды: выбивает яйцо изнутри, обрушивается на лёд, снег накрывает его горой. Гора поднимает глаза, бьёт в землю ещё дважды и встаёт во весь рост.
E.yeti_king = { time = 5, hero = { turn = 0.4, high = 0.18, look = 0.355, see = 1.56 }, shots = {
	-- Кулаки летят в объектив.
	{ t = 0, turn = 0.12, high = 0.06, look = 0.66, see = 1.75, on = 0 },
	{ t = 0.22, turn = 0.07, high = 0.05, look = 0.76, see = 1.95, on = 0 },
	{ t = 0.5, turn = 0.02, high = 0.05, look = 0.46, see = 1.5, on = 0 },
	{ t = 0.75, turn = 0.02, high = 0.05, look = 0.38, see = 1.24, on = 0 },
	{ t = 1.35, turn = -0.1, high = 0.09, look = 0.36, see = 1.16, on = 0.5 },
	-- Глаза под короной.
	{ t = 1.5, turn = 0.24, high = 0.2, look = -0.02, see = 0.52, node = "Head", fov = 34, cut = true },
	{ t = 2.5, turn = 0.08, high = 0.22, look = 0, see = 0.4, node = "Head", fov = 34 },
	-- Встаёт: камера у самых кулаков.
	{ t = 2.55, turn = -0.42, high = 0.05, look = 0.45, see = 1.36, on = 0.6, cut = true },
	{ t = 3.3, turn = -0.24, high = 0.05, look = 0.49, see = 1.46 },
	{ t = 4.2, turn = 0.02, high = 0.05, look = 0.62, see = 1.6 },
	{ t = 4.62, turn = 0.15, high = 0.06, look = 0.4, see = 1.36 },
}, play = function(e: any): Move
	local h = e.tall
	local ice = c("BFEFFF")
	e.world.want, e.world.light = 0.5, 0.45
	local front = -h * 0.1
	local play = e:path({
		{ 0, 0, h * 0.2, y = 0.6, yaw = 0.05 },
		{ 0.56, 0, front, how = "leap", high = h * 0.11, yaw = 0.05, sink = 0.01, set = 0.5 },
		{ 2.5, 0, front, yaw = 0.05 },
		{ 5, 0, front * 0.6, yaw = 0.12 },
		{ 7, 0, front * 0.6, yaw = 0.12 },
	}, 0, 0.45)
	e:pose(lanes({
		lift = { { 0.5, 0 }, { 0.75, -0.14 }, { 1.4, -0.15 }, { 2.3, -0.08 }, { 2.75, -0.03 }, { 5, 0 } },
		pitch = { { 0.5, 0 }, { 0.8, -0.16 }, { 1.5, -0.12 }, { 2.4, -0.02 }, { 3.7, 0 } },
		roll = { { 3.72, 0 }, { 3.88, 0.07 }, { 4.02, -0.07 }, { 4.16, 0.06 }, { 4.28, -0.04 }, { 4.42, 0 } },
		neck = { { 0.5, 0 }, { 0.8, -0.55 }, { 1.6, -0.5 }, { 2.05, 0.05 }, { 2.5, 0.1 }, { 3.5, 0 }, { 3.95, -0.42 }, { 4.35, -0.38 }, { 4.6, -0.2 }, { 5.2, 0.12 }, { 6, 0 } },
		head = { { 0.5, 0 }, { 0.8, -0.3 }, { 1.6, -0.3 }, { 2.05, 0.02 }, { 3.5, 0 }, { 3.95, -0.4 }, { 4.35, -0.36 }, { 4.6, -0.1 }, { 5.2, 0.06 }, { 6, 0 } },
		shut = { { 0, 0 }, { 0.7, 0 }, { 0.8, 1 }, { 1.86, 1 }, { 1.92, 0 } },
		jaw = { { 1.9, 0 }, { 2.05, -0.28 }, { 2.4, -0.1 }, { 2.6, 0 } },
		flash = { { 1.86, 0 }, { 1.95, 1 }, { 2.5, 0.4 }, { 3.4, 0 }, { 3.8, 1 }, { 4.7, 0.8 }, { 5.6, 0 } },
		look = { { 1.9, -0.25 }, { 2.3, 0 }, { 2.6, 0 }, { 5, 0 }, { 5.6, -0.2 } },
		F = { { 0, 1.1, -0.9, -0.6 }, { 0.3, 1.0, -1.0, -0.6 }, { 0.5, 0, 0, 0 } },
		-- Подтянул кулаки под себя по одному, иначе они едут по льду.
		FL = { { 0.76, 0, 0, 0 }, { 0.82, 0.14, -0.12, -0.1 }, { 0.94, 0.24, -0.25, -0.2 }, { 1.06, 0.03, 0, 0 }, { 1.1, 0, 0, 0 } },
		FR = { { 1.0, 0, 0, 0 }, { 1.1, 0.16, -0.2, -0.2 }, { 1.22, 0.03, 0, 0 }, { 1.26, 0, 0, 0 } },
	}, 6.2))
	-- Кулак над головой и вниз: сперва один, потом другой, потом встаёт и рушится на оба.
	local one, two = 2.98, 3.44
	local rise, fall = 3.42, 4.52
	e:act_("stomp", one - 0.52, 0.9, 1.3, -1)
	e:act_("stomp", two - 0.44, 0.76, 1.3, 1)
	local function crash(at: number, spot: Vector3, power: number)
		e:cue(at, function()
			e:slam(spot, power, "crash")
			e:boom(1.2 * power, "step", 0.45)
			for i = 1, math.ceil(4 * power) do
				local a = i * 2.1 + at
				-- Боковой удар кидает лёд от морды, а не на неё.
				local v = polar(a, 14 + rnd() * 12, 24 + rnd() * 18)
				if spot.X ~= 0 then
					v = V3(math.sign(spot.X) * (6 + math.abs(v.X)), v.Y, v.Z)
				end
				e:toss(e:shard(V3(1.6, 2.6, 1.3) * (0.6 + rnd() * 0.7), CF(spot + polar(a, 2.5, 0.5)) * A(a, a, 0), ice:Lerp(WHITE, rnd() * 0.7)), v)
			end
		end)
	end
	-- Два кулака, два удара: снег летит по бокам, лицо между ними чистое.
	crash(0.56, V3(h * 0.4, 0, front - h * 0.12), 0.95)
	crash(0.56, V3(-h * 0.4, 0, front - h * 0.12), 0.95)
	crash(one, V3(h * 0.26, 0, front - h * 0.2), 0.9)
	crash(two, V3(-h * 0.26, 0, front - h * 0.2), 1.15)
	crash(fall, V3(0, 0, front - h * 0.22), 1.8)
	-- Ступни не звучат сами: на каждый удар есть своё.
	e.body.onFoot = nil
	-- С неба осыпается снег, который он стряхнул: белые комья валятся вокруг и на спину.
	for i = 1, 12 do
		e:cue(0.66 + i * 0.06, function()
			-- Падает на спину и по бокам, перед лицом пусто.
			local a, d = -1.9 + 3.8 * ((i * 0.618) % 1), h * (0.24 + 0.3 * math.sqrt(i / 12))
			local k = h * (0.03 + 0.035 * rnd())
			e:toss(e:shard(V3(k, k * 0.8, k), CF(polar(a, d, h * 1.05)) * A(a, a, 0), WHITE:Lerp(ice, rnd() * 0.5)), V3(0, -14, 0))
		end)
	end
	local breath, puff = stream(e, h * 0.05, { tex = "smoke", colors = { "FFFFFF", "D6F2FF" }, size = h * 0.08, rate = 40, life = 0.8, speed = h * 0.12, up = 2, alpha = 0.62, grow = 1.6 })
	e:cue(1.95, function()
		e:boom(0.4, "roar", 0.5)
	end)
	e:cue(rise + 0.3, function()
		e:boom(1.4, "roar", 0.72)
		e:gust(V3(0, 0, -3), 0.7)
	end)
	e:cue(fall, function()
		e:puff_(V3(-h * 0.3, 0, front), 9, h * 0.13, h * 0.8, WHITE)
		e:puff_(V3(h * 0.3, 0, front), 9, h * 0.13, h * 0.8, WHITE)
		e:flash(WHITE)
		e.world.want = 1
	end)
	local eyes = e:glow(V3(0, h * 0.5, 0), c("8FF4FF"), h * 0.6, 0)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		stare(e, t, fall)
		if t < fall then
			e.world.want = if t < 0.6 then 0.5 elseif t < 2.5 then 0.26 else 0.26 + 0.24 * soft(t, 2.5, 3.4)
		end
		eyes.Parent.CFrame = e.rig:node("Head")
		eyes.Brightness = 1.8 * hump(t, 1.86, 1.98, 2.6, 3.2)
		breath.CFrame = e.rig:node("Jaw") * CF(0, -h * 0.05, -h * 0.24)
		puff.Enabled = (t > 1.95 and t < 2.3) or (t > 4.66 and t < 4.9)
		-- Рука над головой. Beast сам гасит её к нулю, поэтому на каждом кадре она ставится с поправкой.
		local hold = math.exp(dt * 20)
		local left, right = hump(t, one - 0.46, one - 0.16, one - 0.12, one), hump(t, two - 0.36, two - 0.13, two - 0.1, two)
		if t < two + 0.02 then
			e.rig.anim.L, e.rig.anim.R = 0.8 * left * hold, 0.8 * right * hold
		end
		-- На дыбы: круг рёва Beast (кулаки над головой и удар) ставится по часам сцены.
		if t > two + 0.02 and t < rise + 1.7 then
			local heavy = math.clamp(e.rig.height / 8, 0.7, 2)
			local full = 2.5 * heavy ^ 0.3
			-- u 0.12 замах, 0.32 наверху, 0.74 пошёл вниз, 0.83 удар
			local u = if t < fall then 0.1 + 0.73 * (t - rise) / (fall - rise) else 0.83 + 0.17 * (t - fall) / (rise + 1.7 - fall)
			e.rig.anim.since = u * full - dt
			mood = "roar"
		end
		return at, mood, speed
	end
end }

-- Небесный цилинь. Ничего не давит и никого не пугает: выпархивает из света, спускается по облакам, под копытами расцветает земля, и он кланяется.
E.celestial_qilin = { time = 4.95, hero = { turn = 0.44, high = 0.14, look = 0.37, see = 1.4 }, shots = {
	{ t = 0, turn = 0.1, high = 0.07, look = 0.42, see = 1.3, on = 0.35 },
	{ t = 0.2, turn = 0.06, high = 0.06, look = 0.45, see = 1.4, on = 0.4 },
	{ t = 0.55, turn = 0, high = 0.06, look = 0.36, see = 1.32, on = 0.6 },
	{ t = 1.3, turn = 0.02, high = 0.06, look = 0.35, see = 1.36, on = 0.55 },
	{ t = 1.95, turn = 0.12, high = 0.05, look = 0.36, see = 1.3, on = 0.8 },
	-- Копыто касается земли.
	{ t = 2.42, turn = 0.8, high = 0.06, look = 0.12, see = 0.5, on = 1, cut = true },
	{ t = 3.0, turn = 0.62, high = 0.05, look = 0.18, see = 0.62, on = 1 },
	-- Поклон: морда крупно.
	{ t = 3.35, turn = 0.4, high = 0.11, look = 0.38, see = 1.1 },
	{ t = 3.95, turn = 0.38, high = 0.13, look = 0.33, see = 0.92 },
	{ t = 4.6, turn = 0.42, high = 0.09, look = 0.4, see = 1.2 },
}, play = function(e: any): Move
	local h = e.tall
	local gold = c("FFE7A0")
	e.world.want, e.world.light = 0.62, 0.5
	-- Облака: круг по небу, выше, ещё выше и вниз. Распускаются за миг до копыт, проседают и тают.
	local tops = { V3(-h * 0.5, h * 0.22, h * 0.42), V3(h * 0.04, h * 0.33, h * 0.62), V3(h * 0.52, h * 0.17, h * 0.3) }
	local lands = { 0.56, 1.22, 1.86 }
	local clouds = {}
	for i, at in tops do
		local parts = {}
		for k, p in { { 0, 0, 0, 0.34 }, { -0.17, -0.02, 0.03, 0.24 }, { 0.17, -0.02, 0.02, 0.25 }, { -0.07, -0.04, -0.1, 0.24 }, { 0.09, -0.04, -0.1, 0.22 }, { -0.28, -0.05, 0, 0.14 }, { 0.29, -0.05, 0.02, 0.15 } } do
			parts[k] = { e:ball(Vector3.one, HIDE, if k % 3 == 0 then c("FFF0D6") elseif k % 3 == 1 then WHITE else c("EFE6FF")), V3(p[1], p[2] - 0.05, p[3]) * h, p[4] * h }
		end
		clouds[i] = { at = at, parts = parts, on = lands[i] - 0.34, land = lands[i], off = lands[i] + 0.55 }
	end
	local play = e:path({
		-- Оба поворота через камеру: вправо, грудью к зрителю, влево и снова на зрителя. Хвостом он не поворачивается ни разу.
		{ 0, 0, 0, y = 1, yaw = 1.2 },
		{ lands[1], tops[1].X, tops[1].Z, y = tops[1].Y, how = "leap", high = h * 0.14, yaw = 1.1, sink = 0.01, set = 0.18 },
		{ 0.78, tops[1].X, tops[1].Z, y = tops[1].Y, yaw = 0.35 },
		{ lands[2], tops[2].X, tops[2].Z, y = tops[2].Y, how = "leap", high = h * 0.13, yaw = -0.8, sink = 0.16, set = 0.18 },
		{ 1.4, tops[2].X, tops[2].Z, y = tops[2].Y, yaw = -0.95 },
		{ lands[3], tops[3].X, tops[3].Z, y = tops[3].Y, how = "leap", high = h * 0.13, yaw = -0.8, sink = 0.16, set = 0.18 },
		{ 2.02, tops[3].X, tops[3].Z, y = tops[3].Y, yaw = -0.4 },
		-- Встаёт сразу на место поклона: дальше копыта не двигаются.
		{ 2.44, 0, 0, how = "leap", high = h * 0.09, yaw = 0.34, sink = 0.14, set = 0.28 },
		{ 7, 0, 0, yaw = 0.34 },
	}, 0, 0.5)
	e:pose(lanes({
		tail = { { 0, 0 }, { 2.4, 0.1 }, { 3.3, 0.1 }, { 3.9, -0.1 }, { 4.6, 0.3 }, { 5.6, 0.05 } },
		neck = { { 0.6, 0 }, { 0.72, -0.35 }, { 0.88, -0.25 }, { 1.1, 0 }, { 1.22, -0.15 }, { 1.34, -0.4 }, { 1.52, -0.2 }, { 1.74, 0 }, { 1.86, -0.15 }, { 1.97, -0.35 }, { 2.1, -0.3 }, { 2.32, 0 }, { 2.6, 0 }, { 2.95, 0.12 }, { 3.3, 0.12 }, { 3.6, 0 }, { 4.35, 0 }, { 4.75, 0.2 }, { 5.6, 0.05 } },
		flash = { { 4.3, 0 }, { 4.7, 1 }, { 5.6, 0 } },
		-- На взлёте передние ноги поджаты под грудь, морда смотрит вперёд: копыта её не закрывают.
		F = { { 0.66, 0, 0, 0 }, { 0.75, 0.3, -0.12, -0.9 }, { 1.0, 0.3, -0.15, -0.8 }, { 1.12, 0, 0, 0 }, { 1.28, 0, 0, 0 }, { 1.36, 0.3, -0.12, -0.9 }, { 1.64, 0.3, -0.15, -0.8 }, { 1.76, 0, 0, 0 }, { 1.92, 0, 0, 0 }, { 1.99, 0.3, -0.12, -0.9 }, { 2.22, 0.28, -0.15, -0.8 }, { 2.34, 0, 0, 0 } },
		pitch = { { 0.6, 0 }, { 0.72, -0.3 }, { 0.88, -0.3 }, { 1.1, 0 }, { 1.24, 0 }, { 1.35, -0.32 }, { 1.52, -0.3 }, { 1.74, 0 }, { 1.86, 0 }, { 1.97, -0.32 }, { 2.1, -0.35 }, { 2.32, 0 } },
		head = { { 0.6, 0 }, { 0.72, -0.35 }, { 0.88, -0.3 }, { 1.1, 0 }, { 1.22, -0.1 }, { 1.34, -0.4 }, { 1.52, -0.25 }, { 1.74, 0 }, { 1.86, -0.1 }, { 1.97, -0.35 }, { 2.1, -0.35 }, { 2.32, 0 } },
		look = { { 2.7, 0 }, { 3.1, -0.2 }, { 3.6, 0 }, { 4.5, 0 }, { 5, -0.1 } },
	}, 6.2))
	-- Облачка вылеплены на копытах. В воздухе их нет: копыто голое, облачко распускается под ним в миг касания.
	local steps = { lands[1], lands[2], lands[3], 2.44 }
	local leaves = { 0.62, 1.26, 1.9 }
	local function puffs(t: number): number
		local out = 1
		for i, land in steps do
			local from = if i == 1 then -1 else leaves[i - 1]
			if t >= from and t < land + 0.12 then
				out = math.max(1 - soft(t, from, from + 0.08), soft(t, land - 0.02, land + 0.12))
			end
		end
		return out
	end
	e:act_("bow", 3.2, 1.42, 1.25)
	-- Цветы ждут под помостом и поднимаются кругом от копыта.
	local blooms = {}
	for i = 1, 16 do
		local a = i * 2.4
		local d = h * (0.12 + 0.52 * math.sqrt(i / 16))
		local spot = V3(h * 0.05, 0, -h * 0.1) + polar(a, d)
		blooms[i] = { e:prop("pine_bit1", h * (0.05 + 0.018 * (i % 3)), HIDE), spot, 2.44 + (d / h - 0.12) * 1.3, i }
	end
	local ground, dust = stream(e, h * 0.5, { tex = "petal", colors = { "FFFFFF", "FFE7A0", "FFC4E6" }, size = h * 0.035, rate = 8, life = 1.8, speed = 3, up = 6, glow = 0.5, spin = 120 })
	e:put(ground, CF(0, h * 0.15, 0))
	local light = e:glow(V3(0, h * 0.4, 0), gold, h * 1.3, 0.3)
	for i, one in clouds do
		e:cue(one.land, function()
			e:boom(0.15, "coin", 0.62 + i * 0.12)
			e:puff_(one.at - V3(0, h * 0.06, 0), 7, h * 0.08, h * 0.5, WHITE)
			e:gust(V3(one.at.X, 0, one.at.Z), 0.12)
		end)
	end
	e:cue(0.02, function()
		e:flash(gold)
		e:boom(0.3, "tame", 1.1)
	end)
	e:cue(2.45, function()
		e:boom(0.2, "level", 1.1)
		e:gust(V3(0, 0, 0), 0.2)
		dust:Emit(18)
	end)
	e:cue(4.45, function()
		e:boom(0.2, "win", 1.2)
		e.world.want = 1
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		for _, one in clouds do
			-- Вырос, просел под весом и покачался, растаял вверх.
			local grow = pop(t, one.on, one.on + 0.34) * (1 - soft(t, one.off, one.off + 0.5))
			local since = t - one.land
			local dip = if since > 0 then -h * 0.05 * math.exp(-since * 5) * sin(math.min(since * 14, 9)) else 0
			for k, p in one.parts do
				if grow <= 0.02 then
					e:put(p[1], HIDE)
				else
					local s = p[3] * grow
					p[1].Size = V3(s, s * 0.52, s * 0.85)
					e:put(p[1], CF(one.at + p[2] * (0.6 + 0.4 * grow) + V3(0, dip * (1 + 0.15 * k) + soft(t, one.off, one.off + 0.5) * h * 0.05, 0)))
				end
			end
		end
		for _, f in blooms do
			local up = pop(t, f[3], f[3] + 0.42)
			e:put(f[1], if up <= 0 then HIDE else CF(f[2] - V3(0, h * 0.11 * (1 - up), 0)) * A(0.12 * sin(t * 2 + f[4]), f[4], 0))
		end
		-- Кость не умеет сжиматься: облачко уходит вниз и прячется под помост.
		local hide = 1 - puffs(t)
		for _, foot in { "FL", "FR", "BL", "BR" } do
			local down = V3(0, -h * (if hide > 0.98 then 3 else 0.12 * hide), 0)
			e.rig:shift("HornCloud" .. foot, CF(e.rig:node("Leg" .. foot .. "3").Rotation:Inverse() * down))
		end
		light.Parent.CFrame = e.rig:node("Chest")
		dust.Enabled = t > 2.5 and t < 4.8
		return at, mood, speed
	end
end }

-- Тараск. Вес пустоты: гора шипов поднимается на шести лапах, и всё вокруг теряет вес. Идёт в темноте, бьёт лапами, и камни падают разом.
E.void_tarasque = { time = 5.1, hero = { turn = 0.46, high = 0.13, look = 0.33, see = 1.46 }, shots = {
	{ t = 0, turn = 0.45, high = 0.08, look = 0.34, see = 1.32, on = 0.3 },
	{ t = 0.4, turn = 0.4, high = 0.07, look = 0.33, see = 1.25, on = 0.6 },
	-- Глаз открывается в темноте, и первой поднимается голова.
	{ t = 0.42, turn = 0.42, high = 0.12, look = 0, see = 0.42, node = "Head", fov = 34, cut = true },
	{ t = 1.36, turn = 0.2, high = 0.12, look = 0, see = 0.5, node = "Head", fov = 34 },
	-- Камера лежит на земле и не двигается: он встаёт на лапы, идёт на неё и растёт.
	{ t = 1.4, turn = -0.34, high = 0.03, look = 0.27, see = 0.98, on = 0, cut = true },
	{ t = 2.1, turn = -0.2, high = 0.035, look = 0.35, see = 1.1, on = 0 },
	{ t = 3.2, turn = -0.06, high = 0.035, look = 0.4, see = 1.12, on = 0 },
	{ t = 3.8, turn = 0.1, high = 0.04, look = 0.47, see = 1.36 },
	{ t = 4.4, turn = 0.3, high = 0.08, look = 0.39, see = 1.34 },
}, play = function(e: any): Move
	local h, r = e.tall, e.R
	e.world.want, e.world.light = 0.1, 0.2
	local back, near = h * 0.34, -h * 0.14
	local play = e:path({
		{ 0, 0, h * 0.06, yaw = 0.2 },
		{ 0.45, 0, back, yaw = 0.2, how = "slide" },
		{ 2.1, 0, back, yaw = 0.14 },
		{ 3.35, 0, near, yaw = -0.08 },
		{ 7, 0, near, yaw = -0.08 },
	}, 0, 0.45)
	-- Лежит панцирем: лапы и морда спрятаны. Поднимается в два рывка.
	e:pose(lanes({
		lift = { { 0, -0.17 }, { 1.46, -0.17 }, { 1.68, -0.07 }, { 1.76, -0.085 }, { 2.0, 0.03 }, { 2.16, 0 } },
		pitch = { { 0, 0 }, { 1.36, 0 }, { 1.62, 0.09 }, { 1.74, 0.08 }, { 2.0, -0.03 }, { 2.24, 0 } },
		roll = { { 1.36, 0 }, { 1.62, 0.05 }, { 1.8, -0.04 }, { 2.08, 0 } },
		neck = { { 0, -0.6 }, { 0.5, -0.6 }, { 0.92, 0.12 }, { 1.36, 0.16 }, { 2.05, 0.05 }, { 2.4, 0 }, { 3.4, 0 }, { 3.8, -0.34 }, { 4.12, -0.3 }, { 4.34, -0.05 }, { 4.65, 0 }, { 5, 0.1 }, { 6, 0 } },
		head = { { 0, -0.45 }, { 0.5, -0.45 }, { 0.96, 0.05 }, { 2.05, 0 }, { 3.4, 0 }, { 3.8, -0.26 }, { 4.12, -0.2 }, { 4.34, 0 } },
		shut = { { 0, 1 }, { 0.44, 1 }, { 0.48, 0 } },
		jaw = { { 0.8, 0 }, { 1.06, -0.4 }, { 1.36, -0.25 }, { 1.7, 0 } },
		tail = { { 0, -0.6 }, { 1.4, -0.5 }, { 2.0, 0.1 }, { 3.35, 0 }, { 4.4, 0.4 }, { 5, 0.05 } },
		flash = { { 0.42, 0 }, { 0.52, 1 }, { 1.4, 0.5 }, { 4.2, 0.4 }, { 4.4, 1 }, { 5.5, 0 } },
		look = { { 4.5, 0 }, { 5.1, -0.12 } },
	}, 6.4))
	e:act_("shake", 1.98, 0.62, 0.6)
	local hit = e:act_("rear", 3.24, 1.42, 1.25)
	-- Камни и осколки мира теряют вес: всплывают, покачиваются от каждого шага, на ударе падают.
	local rocks = {}
	for i = 1, 20 do
		-- Перед мордой пусто: камни по бокам и за спиной.
		local a = -2.2 + 4.4 * ((i * 0.618) % 1)
		local d = h * (0.5 + 0.4 * (i % 5) / 4)
		local p
		if i % 4 == 0 then
			p = e:prop("space_bit1", h * 0.09, HIDE)
		else
			local k = h * (0.034 + 0.036 * (i % 3))
			p = e:shard(V3(k, k * 0.8, k * 1.1), HIDE, e.zone.ground:Lerp(c("B05CFF"), i % 3 * 0.12))
		end
		rocks[i] = { p = p, at = polar(a, d, 0.6), high = h * (0.16 + 0.62 * ((i * 0.755) % 1)), on = 0.25 + (i % 7) * 0.09, seed = i * 1.7, y = 0.4, v = 0 }
	end
	local kick = 0
	e.body.onFoot = function(_, at: Vector3, power: number)
		if e.t < hit - 0.3 and e.t > 0.6 then
			kick = 1
			e:puff_(at, 4, h * 0.05, h * 0.35)
			e:boom(0.5 * power + 0.15, "step", 0.42)
		end
	end
	e:cue(0.02, function()
		e:boom(0.8, "wild", 0.45)
	end)
	for _, at in { 1.56, 1.94 } do
		e:cue(at, function()
			e:boom(1.1, "land", 0.5)
			-- Пыль из-под боков: лапы и морда чистые.
			for _, x in { -h * 0.36, h * 0.36 } do
				e:puff_(V3(x, 0, back), 5, h * 0.07, h * 0.5)
			end
			kick = 1.4
		end)
	end
	e:cue(0.9, function()
		e:boom(0.3, "roar", 0.45)
	end)
	e:cue(hit, function()
		e:slam(V3(0, 0, -h * 0.3), 1.9, "crash")
		e:boom(3, "roar", 0.62)
		e:gust(V3(0, 0, 0), 0.9)
		e:flash(c("D8A8FF"))
		e.world.want = 1
	end)
	local core = e:glow(V3(0, h * 0.5, 0), c("B43DFF"), h * 1.4, 0.5)
	-- Контровой свет за гребнем: шипы и плечи очерчены раньше, чем открылся глаз.
	local rim = e:glow(V3(h * 0.25, h * 0.85, back + h * 0.55), c("CFA0FF"), h * 1.6, 5)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		stare(e, t, hit)
		if t < hit then
			e.world.want = 0.2 + 0.1 * soft(t, 0.4, 0.9) + 0.1 * soft(t, 2.1, 3.4)
		end
		kick *= math.exp(-dt * 4)
		for _, s in rocks do
			if t < hit then
				local up = soft(t, s.on, s.on + 1.3)
				s.v += ((0.4 + s.high * up + 0.6 * sin(t * 1.3 + s.seed)) - s.y) * 26 * dt - s.v * 5 * dt + kick * 26 * dt
			else
				s.v = math.min(s.v, -40) - 170 * dt
			end
			s.y += s.v * dt
			if s.y < 0.4 then
				s.y, s.v = 0.4, if t > hit then 0 else math.max(0, s.v)
			end
			local spin = math.max(0, s.y - 0.5) / h * 5
			if t < hit then
				s.turn = s.seed + spin
			end
			e:put(s.p, CF(s.at + V3(0, s.y, 0)) * A((s.turn or 0) * 0.6, s.turn or 0, 0))
		end
		core.Parent.CFrame = e.rig:node("Sun")
		rim.Brightness = 5 * (1 - soft(t, hit - 0.1, hit + 0.3))
		core.Brightness = 0.9 + 1.1 * hump(t, 0.42, 0.55, 1.4, 2.4) + 1.6 * hump(t, hit - 0.8, hit, hit + 0.2, hit + 1)
		return at, mood, speed
	end
end }

-- Бык-осколок. Вырвался, разбежался и разбил глыбу вместе с собой; черепки слетаются на место, он подходит, встаёт на дыбы и ударом растит кристаллы.
E.shatter_bull = { time = 5, hero = { turn = 0.46, high = 0.1, look = 0.37, see = 1.4 }, shots = {
	-- Профиль: слева бык, справа глыба.
	{ t = 0, turn = 0.05, high = 0.12, look = 0.36, see = 1.55, on = 0.3 },
	{ t = 0.7, turn = 0, high = 0.09, look = 0.3, see = 1.4, on = 0.25 },
	{ t = 1.35, turn = -0.05, high = 0.08, look = 0.31, see = 1.25, on = 0.4 },
	{ t = 1.62, turn = -0.08, high = 0.08, look = 0.32, see = 1.3, on = 0.6 },
	-- Морда крупно, черепки садятся на место.
	{ t = 1.95, turn = 0.75, high = 0.12, look = 0.02, see = 0.66, node = "Head", fov = 34, cut = true },
	{ t = 2.75, turn = 0.6, high = 0.1, look = 0.02, see = 0.58, node = "Head", fov = 34 },
	-- Дыбы снизу.
	{ t = 2.78, turn = 0.3, high = 0.05, look = 0.33, see = 1.12, on = 0.7, cut = true },
	{ t = 3.4, turn = 0.34, high = 0.05, look = 0.52, see = 1.42, on = 0.7 },
	{ t = 3.98, turn = 0.4, high = 0.06, look = 0.46, see = 1.36 },
}, play = function(e: any): Move
	local h = e.tall
	local relic = e.relic
	local ice, deep = c("5CF0FF"), c("2A5BFF")
	e.world.want, e.world.light = 0.34, 0.34
	local HIT = 1.4
	local play = e:path({
		{ 0, 0, 0, yaw = 1.2, y = 1 },
		{ 0.5, h * 0.55, h * 0.12, how = "leap", high = h * 0.12, yaw = 1.45, sink = 0.01, set = 0.3 },
		{ 0.92, h * 0.6, h * 0.12, yaw = 1.5 },
		{ HIT, -h * 0.02, h * 0.12, how = "run", yaw = 1.5 },
		{ 1.8, -h * 0.2, h * 0.12, how = "slide", yaw = 1.5 },
		{ 2.3, -h * 0.2, h * 0.12, yaw = 1.45 },
		{ 3.1, 0, 0, yaw = 0.3 },
		{ 4.3, 0, 0, yaw = 0.25 },
		{ 5.6, 0, 0, yaw = 0.05 },
	}, 0, 0.42)
	-- Глыба этого мира выросла из земли, пока он целился.
	local rock = e:prop(`{e.zone.id}_o1`, h * 0.44, HIDE)
	local spot = V3(-h * 0.55, 0, h * 0.12)
	e:cue(0.1, function()
		e:slam(V3(h * 0.3, 0, 0), 0.7, "crash")
		e:puff_(V3(0, 0, 0), 10, 4, 18)
	end)
	e:cue(0.5, function()
		e:slam(V3(h * 0.55, 0, h * 0.12), 0.9, "land")
	end)
	e:cue(HIT - relic.HIT, function()
		relic:act()
	end)
	e:cue(0.95, function()
		e:boom(0.3, "roar", 1.45)
		e:spray(V3(h * 0.7, 0, h * 0.12), V3(12, 0, 0), 6, 1)
	end)
	e:cue(HIT, function()
		e.freeze = 0.11
		e:flash(ice)
		e:slam(spot, 1.3, "smash")
		e:burst(spot + V3(0, h * 0.2, 0), 16, e.zone.ground, h * 1.1, 1.8, true)
		e:burst(spot + V3(h * 0.1, h * 0.25, 0), 12, ice, h * 1.4, 1.2, true)
		Sound.play("glass", 0.7)
	end)
	for i = 0, 3 do -- черепки щёлкают на место
		e:cue(HIT + 0.46 + i * 0.1, function()
			Sound.play("tok", 0.9 + i * 0.16)
		end)
	end
	local fall = e:act_("rear", 2.8, 1.5, 1.1)
	e:act_("roar", fall + 0.12, 1.1, 0.8)
	e:pose(lanes({
		look = { { 1.7, 0 }, { 2.1, -0.35 }, { 2.7, -0.2 }, { 3.1, 0 }, { 4.2, 0 }, { 4.7, -0.45 }, { 5.6, -0.4 } },
		jaw = { { 1.95, 0 }, { 2.3, -0.4 }, { 2.55, 0 } },
	}, 5.6))
	-- Кристаллы растут друзами за спиной и по бокам, спереди чисто. Стоят до конца сцены.
	local grown = {}
	for i = 1, 27 do
		local bush, k = (i - 1) // 3, (i - 1) % 3 -- девять друз по три: высокий и два пониже
		local a = (bush - 4) / 4 * 2.05
		local rear = math.cos(a * 0.75) -- 1 за спиной
		local r = h * (0.62 + 0.13 * (bush % 2))
		local high = h * (0.17 + 0.34 * rear) * (if k == 0 then 1 else 0.62 - 0.12 * k) * (0.85 + 0.3 * (bush * 7 % 5) / 5)
		local p = e:shard(Vector3.one, HIDE, if k == 1 then deep else ice:Lerp(WHITE, 0.3 * (k // 2)), true)
		local side = if k == 0 then 0 elseif k == 1 then -1 else 1
		grown[i] = { p = p, at = CF(polar(a, r)) * A(0, a, 0) * CF(side * h * 0.05, 0, 0) * A(0.2, 0, -0.32 * side), high = high, wide = h * (if k == 0 then 0.085 else 0.06), from = fall + 0.02 + 0.045 * math.abs(bush - 4) + 0.04 * k, k = 0 }
	end
	e:cue(fall, function()
		e:flash(ice)
		e:slam(V3(0, 0, -h * 0.2), 1.7, "crash")
		Sound.play("glass", 0.55)
		e:gust(V3(0, 0, 0), 0.7)
		e.world.want = 1
	end)
	e:cue(fall + 0.4, function()
		e:boom(1.1, "roar", 0.7)
	end)
	local light = e:glow(V3(0, h * 0.2, 0), ice, h * 1.3, 0)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		local up = pop(t, 0.42, 0.78)
		e:put(rock, if t < HIT and up > 0 then CF(spot + V3(0, -h * 0.46 * (1 - up), 0)) * A(0, 1.5, 0) else HIDE)
		relic.scatter = 0.3 * hump(t, fall, fall + 0.1, fall + 0.25, fall + 0.8)
		for _, one in grown do
			local k = pop(t, one.from, one.from + 0.28)
			if k > 0.02 and k ~= one.k then
				one.k = k
				one.p.Size = V3(one.wide, one.high * k, one.wide)
				e:put(one.p, one.at * CF(0, one.high * k * 0.42, 0))
			end
		end
		light.Brightness = 3 * hump(t, HIT - 0.05, HIT + 0.05, HIT + 0.2, HIT + 0.9) + 3.4 * hump(t, fall, fall + 0.08, fall + 0.6, fall + 1.8)
		return at, mood, speed
	end
end }

-- Трицератопс-купол. Вышел с прижатым воротником, сверху на него падает глыба; воротник вскинулся, купол закрыл его, и глыба разбилась. Купол сложился, он ударил ногами, и за спиной встала радуга.
E.prism_ceratops = { time = 5, hero = { turn = 0.4, high = 0.08, look = 0.56, see = 1.62 }, shots = {
	{ t = 0, turn = 0.2, high = 0.12, look = 0.42, see = 1.35, on = 0.4 },
	{ t = 0.8, turn = 0.26, high = 0.08, look = 0.5, see = 1.4 },
	-- Отъехали вверх: видно глыбу и как он прикрылся.
	{ t = 1.25, turn = 0.3, high = 0.05, look = 0.72, see = 1.9 },
	{ t = 1.8, turn = 0.32, high = 0.06, look = 0.66, see = 1.9 },
	-- Под куполом крупно: лучи ещё дрожат от удара.
	{ t = 1.98, turn = 0.62, high = 0.08, look = 0.06, see = 0.84, node = "Head", fov = 36, cut = true },
	{ t = 2.6, turn = 0.5, high = 0.07, look = 0.06, see = 0.76, node = "Head", fov = 36 },
	{ t = 2.62, turn = 0.3, high = 0.05, look = 0.4, see = 1.45, cut = true },
	{ t = 3.3, turn = 0.34, high = 0.05, look = 0.5, see = 1.5 },
	{ t = 3.9, turn = 0.4, high = 0.07, look = 0.6, see = 1.7 },
}, play = function(e: any): Move
	local h = e.tall
	local relic = e.relic
	local hues = { "8A4BFF", "2F86FF", "18C8C0", "3FD04A", "FFD21F", "FF8A1F", "FF4058" }
	e.world.want, e.world.light = 0.36, 0.36
	local UP, HIT, FOLD = 1.16, 1.74, 2.66 -- вскинул воротник, глыба ударила, купол сложился
	local size = h * 1.1 / Dome.SIZE.Y
	local dome = Dome.new(e.folder, true, size)
	local play = e:path({
		{ 0, 0, h * 0.1, yaw = 0.95, y = 1 },
		{ 0.52, 0, 0, how = "leap", high = h * 0.1, yaw = 0.75, sink = 0.012, set = 0.3 },
		{ 1.1, 0, 0, yaw = 0.6 },
		{ 2.7, 0, 0, yaw = 0.5 },
		{ 5.6, 0, 0, yaw = 0.12 },
	}, 0, 0.42)
	local rock = e:prop(`{e.zone.id}_o1`, h * 0.72, HIDE)
	local top = V3(0, h * 1.06, 0)
	local side = e.stage * A(0, pi / 2 + 0.3, 0) -- боком к камере: лучи расходятся веером, как его воротник, и не закрывают морду
	relic.shut = 1
	e:cue(0.1, function()
		e:slam(V3(0, 0, 0), 0.7, "crash")
		e:puff_(V3(0, 0, 0), 10, 4, 18)
	end)
	e:cue(0.52, function()
		e:slam(V3(0, 0, 0), 0.9, "land")
	end)
	e:cue(UP, function()
		relic:act()
		e:boom(0.35, "roar", 1.3)
		Sound.play("whip", 0.8)
	end)
	e:cue(HIT, function()
		e.freeze = 0.1
		dome:blast()
		e:flash(c("FFF3C4"))
		e:slam(top, 1.25, "smash")
		e:burst(top, 18, e.zone.ground, h * 1.1, 1.8, true)
		e:burst(top + V3(0, h * 0.08, 0), 14, c("FFD21F"), h * 1.3, 1.1, true)
		Sound.play("glass", 0.8)
	end)
	e:cue(FOLD, function()
		dome:close("fold")
		Sound.play("whip", 1.05, 0.7)
	end)
	local fall = e:act_("rear", 2.95, 1.35, 1)
	e:act_("roar", fall + 0.12, 1.1, 0.8)
	e:pose(lanes({
		-- Глянул вверх на глыбу, пригнулся под ударом, отряхнулся.
		look = { { 0.6, 0 }, { 0.95, 0.5 }, { 1.14, 0.35 }, { 1.4, 0 }, { HIT, 0 }, { HIT + 0.07, -0.35 }, { 2.3, -0.12 }, { 2.7, 0 }, { 4.2, 0 }, { 4.7, -0.2 }, { 5.6, -0.15 } },
		jaw = { { 1.98, 0 }, { 2.2, -0.3 }, { 2.5, 0 } },
	}, 5.6))
	-- Радуга: семь дуг за спиной, растут от земли, от маленькой к большой. Стоят до конца сцены.
	local arcs = {}
	for i, hue in hues do
		local model = Rig.static("dome_rib", nil, HIDE, nil, e.folder)
		local p: any = model:FindFirstChildWhichIsA("BasePart")
		if p:IsA("MeshPart") then
			p.TextureID = ""
		end
		p.Color, p.Material, p.CastShadow = c(hue), Enum.Material.SmoothPlastic, false
		arcs[i] = { p = p, r = h * (0.92 + 0.076 * i), from = fall + 0.03 + 0.018 * i, k = 0 }
	end
	e:cue(fall, function()
		e:flash(c("FFD21F"))
		e:slam(V3(0, 0, -h * 0.2), 1.6, "crash")
		Sound.play("glass", 0.6)
		e:gust(V3(0, 0, 0), 0.7)
		e.world.want = 1
	end)
	e:cue(fall + 0.36, function()
		e:boom(1.1, "roar", 0.8)
	end)
	local light = e:glow(V3(0, h * 0.5, h * 0.4), c("FFE9A8"), h * 1.4, 0)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		stare(e, t, HIT)
		local left = if t < UP + 0.1 or t >= FOLD then 0 else Dome.LONG - (t - UP - 0.1)
		relic.held = left
		relic.shut = 1 - ramp(t, UP + 0.1, UP + 0.12) + hump(t, 2.9, 3.3, fall - 0.06, fall + 0.02)
		relic.rattle = 1.1 * hump(t, HIT, HIT + 0.03, HIT + 0.2, 2.5)
		relic.flare = hump(t, fall + 0.1, fall + 0.3, 4.8, 5.4)
		local close = t > 1.98 and t < 2.62
		if t < fall then
			e.world.want = if close then 0.75 else 0.36
		end
		dome.veil = if close then 1 else 0 -- крупный план снят изнутри: цветные доли между камерой и мордой мутили бы воротник
		dome:update(dt, left, side, relic:crown())
		-- Глыба падает всё быстрее и крутится, на стенке её больше нет.
		local u = (t - 0.7) / (HIT - 0.7)
		e:put(rock, if u > 0 and u < 1 then CF(top + V3(h * 0.25 * (1 - u), h * 2.1 * (1 - u * u), 0)) * A(2.2 * (u - 1), 1 + u, 0) else HIDE)
		for _, one in arcs do
			local k = pop(t, one.from, one.from + 0.34)
			if k > 0.02 and k ~= one.k then
				one.k = k
				one.p.Size = V3(one.r * 2 * k, one.r * k, h * 0.13)
				e:put(one.p, CF(0, one.r * k * 0.5 - h * 0.02, h * 0.72))
			end
		end
		light.Brightness = 2.6 * hump(t, UP + 0.1, UP + 0.3, HIT + 0.1, FOLD) + 3 * hump(t, fall, fall + 0.1, fall + 0.7, fall + 1.8)
		return at, mood, speed
	end
end }

-- Кобра-колесо. Выкатилась колесом, обошла помост, размоталась и затаилась у земли; поднялась и распахнула капюшон, и стало светло.
E.hoop_cobra = { time = 4.8, hero = { turn = 0.34, high = 0.08, look = 0.4, see = 1.42 }, shots = {
	{ t = 0, turn = 0.1, high = 0.12, look = 0.4, see = 1.6, on = 0.4 },
	{ t = 0.75, turn = 0.05, high = 0.14, look = 0.34, see = 1.75, on = 0.4 },
	{ t = 1.45, turn = 0, high = 0.09, look = 0.36, see = 1.6, on = 0.55 },
	{ t = 2.1, turn = 0.15, high = 0.05, look = 0.36, see = 1.25, on = 0.8 },
	{ t = 2.5, turn = 0.25, high = 0.05, look = 0.3, see = 1.15 },
	-- У самой земли: морда, язык, за ней трещит погремушка.
	{ t = 2.56, turn = 0.62, high = 0.1, look = 0.02, see = 0.62, node = "Head", fov = 34, cut = true },
	{ t = 3.3, turn = 0.5, high = 0.08, look = 0.02, see = 0.5, node = "Head", fov = 34 },
	{ t = 3.32, turn = 0.2, high = 0.04, look = 0.4, see = 1.2, cut = true },
	{ t = 3.6, turn = 0.24, high = 0.04, look = 0.5, see = 1.34 },
	{ t = 3.86, turn = 0.28, high = 0.05, look = 0.5, see = 1.3 },
	{ t = 4.1, turn = 0.32, high = 0.06, look = 0.42, see = 1.34 },
}, play = function(e: any): Move
	local h = e.tall
	local relic = e.relic
	local gold, sea = c("FFD45A"), c("4DFFF0")
	e.world.want, e.world.light = 0.36, 0.36
	local STOP, RISE, OPEN = 2.15, 3.36, 3.86
	local play = e:path({
		{ 0, 0, 0, yaw = -0.4, y = 0.6 },
		{ 0.42, h * 0.08, 0, how = "run", yaw = -1.4 },
		{ 0.85, h * 0.72, h * 0.42, how = "run", yaw = -2.75 },
		{ 1.2, h * 0.3, h * 1.02, how = "run", yaw = -4.2 },
		{ 1.55, -h * 0.5, h * 0.9, how = "run", yaw = -5.3 },
		{ 1.85, -h * 0.5, h * 0.36, how = "run", yaw = -6.5 },
		{ STOP, 0, 0, how = "run", yaw = -7.1 },
		{ 2.8, 0, 0, yaw = -6.6 },
		{ 6, 0, 0, yaw = -TAU },
	}, 0, 0.4)
	relic:act(STOP - 0.2)
	-- У земли голова ходит из стороны в сторону, примеряется.
	e:pose(lanes({ look = { { 2.4, 0 }, { 2.75, -0.3 }, { 3.08, 0.28 }, { 3.32, 0 }, { 6, 0 } }, tilt = { { 2.6, 0 }, { 2.9, 0.12 }, { 3.2, -0.1 }, { 3.35, 0 } } }, 6))
	relic.shut = 0
	e:cue(0.02, function()
		e:puff_(V3(0, 0, 0), 10, 4, 18)
		e:boom(0.6, "nitro", 1.1)
	end)
	for i = 0, 11 do -- из-под колеса летит песок
		e:cue(0.55 + i * 0.13, function()
			local p = e.here
			e:puff_(V3(p.X, 0, p.Z), 3, h * 0.05, h * 0.5)
			e:spray(V3(p.X, 0, p.Z), V3(sin(i) * 4, 5, 0), 2, 0.7)
		end)
	end
	e:cue(STOP + 0.28, function()
		e:slam(V3(0, 0, -h * 0.15), 0.9, "land")
	end)
	for i = 0, 5 do -- погремушка
		e:cue(2.62 + i * 0.11, function()
			Sound.play("tok", 1.9 + i % 2 * 0.2, 0.5)
		end)
	end
	e:cue(RISE, function()
		e:boom(0.4, "whip", 0.8)
	end)
	e:cue(OPEN, function()
		e:flash(gold)
		e:boom(1.4, "roar", 1.35)
		Sound.play("glass", 1.2)
		e:gust(V3(0, 0, 0), 0.7)
		e:slam(V3(0, 0, 0), 0.8, "zone")
		e:burst(V3(0, h * 0.55, h * 0.1), 14, gold, h * 0.9, 1.1)
		e:burst(V3(0, h * 0.55, h * 0.1), 10, sea, h * 1.2, 0.9, true)
		e.world.want = 1
	end)
	local light = e:glow(V3(0, h * 0.6, -h * 0.2), gold, h * 1.4, 0)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		relic.dive = soft(t, STOP + 0.05, STOP + 0.4) * (1 - pop(t, RISE, RISE + 0.5))
		relic.shut = soft(t, STOP + 0.05, STOP + 0.4) * (1 - pop(t, OPEN - 0.06, OPEN + 0.2))
		relic.rattle = hump(t, 2.5, 2.62, 3.3, 3.5) + 0.7 * hump(t, OPEN, OPEN + 0.1, OPEN + 0.7, OPEN + 1.1)
		relic.flare = hump(t, OPEN - 0.05, OPEN + 0.08, OPEN + 0.45, OPEN + 1)
		light.Brightness = 1.4 * hump(t, 2.6, 2.8, 3.2, 3.4) + 1.7 * hump(t, OPEN - 0.05, OPEN + 0.05, OPEN + 0.5, OPEN + 1.6)
		return at, mood, speed
	end
end }

-- Детёныш моржа. Выкатился, от радости шлёпает на пузе полный круг, разогнался и проехал животом к зрителю.
-- На торможении клюнул носом, и отцовская фуражка съехала на глаза. Тут же вскинул голову: фуражка подскочила и села как надо.
-- Глаза закрыты не дольше 0,4 с, и голова с фуражкой всегда в кадре целиком.
E.walrus_pup = { time = 4.4, hero = { turn = 0.4, high = 0.34, look = 0.48, see = 1.7 }, shots = {
	{ t = 0, turn = 0.1, high = 0.16, look = 0.3, see = 1.5, on = 0.4 },
	{ t = 0.6, turn = 0.05, high = 0.18, look = 0.36, see = 1.85, on = 0.6 },
	{ t = 1.6, turn = -0.1, high = 0.18, look = 0.42, see = 1.9, on = 0.7 },
	-- Едет в объектив, камера у самого снега.
	{ t = 2.1, turn = -0.06, high = 0.22, look = 0.48, see = 1.9, on = 0.8 },
	-- Козырёк на глазах, рывок, взгляд из-под фуражки.
	{ t = 2.68, turn = 0.14, high = 0.62, look = 0.2, see = 1.3, node = "Head", on = 1, cut = true },
	{ t = 3.5, turn = 0.22, high = 0.6, look = 0.2, see = 1.24, node = "Head", on = 1 },
	{ t = 3.8, turn = 0.28, high = 0.4, look = 0.5, see = 1.7 },
}, play = function(e: any): Move
	local h = e.tall
	e.world.want = 0.8
	-- Круг четырьмя шлепками, пятый в разгон. Каждый: выжался на ластах, пролетел низко, шлёпнулся.
	local hops = { { 0.5, 0.62, 0.12, -1.75 }, { 0.92, 0.72, 0.62, -3.0 }, { 1.32, 0.16, 0.98, -4.5 }, { 1.7, -0.42, 0.78, -5.8 } }
	local stops: { any } = { { 0, 0, 0, yaw = -1.3, y = h * 0.08 } }
	for i, s in hops do
		table.insert(stops, { s[1], s[2] * h, s[3] * h, how = "leap", yaw = s[4], high = h * (if i == 1 then 0.17 else 0.07), sink = if i == 1 then 0.01 else 0.08, set = 0.1 })
	end
	local last = 2 * pi
	table.insert(stops, { 2.02, -0.2 * h, 0.5 * h, how = "leap", yaw = -5.95, high = h * 0.05, sink = 0.08, set = 0.16 })
	table.insert(stops, { 2.86, 0, 0, how = "slide", yaw = -last - 0.08 })
	table.insert(stops, { 9, 0, 0, yaw = -last - 0.08 })
	local play = e:path(stops, 0, 0.45)
	e:cue(0.02, function()
		e:puff_(V3(0, 0, 0), 8, h * 0.16, h * 0.8, WHITE)
	end)
	local function flop(at: number, x: number, z: number, power: number)
		e:cue(at, function()
			e:slam(V3(x, 0, z), 0.5 * power, "land")
			Sound.play("splat", 1.15 + 0.1 * rnd(), 0.5 * power)
			e:puff_(V3(x, 0, z), 7, h * 0.12, h * 0.7 * power, WHITE)
		end)
	end
	for i, s in hops do
		flop(s[1], s[2] * h, s[3] * h, if i == 1 then 1.5 else 1)
	end
	flop(2.02, -0.2 * h, 0.5 * h, 1.4)
	-- Снег усами в обе стороны от груди, пока едет.
	for i = 0, 8 do
		e:cue(2.06 + i * 0.07, function()
			local p, k = e.here, 1 - i / 11
			for _, side in { -1, 1 } do
				e:spray(p + V3(side * h * 0.22, 0, -h * 0.16), V3(side * h * 0.8, h * 0.3, h * 0.2) * k, 2, h * 0.05 * k)
				e:puff_(p + V3(side * h * 0.24, 0, 0), 2, h * 0.11 * k, h * 0.5 * k, WHITE)
			end
		end)
	end
	local DROP, TOSS, SIT = 2.62, 3.0, 3.36 -- фуражка съехала, голова пошла вверх, фуражка села
	e:cue(DROP + 0.12, function()
		Sound.play("land", 1.7, 0.35)
	end)
	e:cue(TOSS + 0.02, function()
		Sound.play("snow_throw", 1.3, 0.5)
	end)
	e:cue(SIT, function()
		Sound.play("land", 1.6, 0.45)
	end)
	e:cue(3.6, function()
		e:boom(0.35, "wild")
	end)
	e.body.onFoot = nil
	local spread = { { 0.5, 0 }, { 1.98, 0 }, { 2.12, 1 }, { 2.7, 1 }, { 2.98, 0 } }
	local pose: { [string]: Lane } = {
		-- Хребет волной: перед прыжком грудь вверх, на шлепке вниз.
		pitch = { { 0, 0.1 } }, chest = { { 0, 0.1 } }, neck = { { 0, 0.1 } }, head = { { 0, 0 } }, lift = { { 0, 0 } }, tail = { { 0, 0.3 } },
		look = { { 2.7, 0 }, { 2.84, 0.16 }, { 3.0, 0 }, { 3.84, 0 }, { 4.44, -0.24 } },
		tilt = { { 2.7, 0 }, { 2.86, 0.1 }, { 3.0, 0 }, { 3.89, 0 }, { 4.34, 0.12 } },
		jaw = { { 1.9, 0 }, { 2.1, -0.4 }, { 2.6, -0.35 }, { 2.76, 0 }, { 3.5, 0 }, { 3.64, -0.5 }, { 3.86, -0.45 }, { 4.04, -0.1 }, { 4.54, -0.12 } },
	}
	local function put(name: string, t: number, v: number)
		table.insert(pose[name], { t, v })
	end
	for i, t in { 0.5, 0.92, 1.32, 1.7, 2.02 } do
		put("pitch", t - 0.13, -0.02) put("pitch", t, -0.12) put("pitch", t + 0.13, 0.02)
		put("chest", t - 0.12, 0.12) put("chest", t + 0.03, -0.14) put("chest", t + 0.18, 0.1)
		put("neck", t - 0.1, 0.16) put("neck", t + 0.07, -0.2) put("neck", t + 0.21, 0.12)
		put("head", t - 0.08, 0.05) put("head", t + 0.1, -0.16) put("head", t + 0.23, 0.05)
		put("lift", t - 0.1, 0) put("lift", t + 0.05, -0.05) put("lift", t + 0.2, 0)
		put("tail", t - 0.1, 0.35) put("tail", t + 0.12, -0.1)
	end
	-- Едет на груди, потом встал на ласты, клюнув носом.
	for _, k in { { "chest", 2.3, -0.1 }, { "chest", 2.62, -0.12 }, { "chest", 2.8, -0.14 }, { "chest", 2.98, -0.1 }, { "chest", 3.12, 0.16 }, { "chest", 3.38, -0.04 }, { "chest", 3.64, 0.06 }, { "chest", 4.54, 0 }, { "neck", 2.3, 0.24 }, { "neck", 2.6, 0.2 }, { "neck", 2.8, -0.22 }, { "neck", 3, -0.24 }, { "neck", 3.13, 0.2 }, { "neck", 3.36, -0.16 }, { "neck", 3.64, 0 }, { "neck", 4.54, -0.08 }, { "head", 2.3, 0.08 }, { "head", 2.6, 0.04 }, { "head", 2.8, -0.14 }, { "head", 3.01, -0.2 }, { "head", 3.14, 0.2 }, { "head", 3.36, -0.16 }, { "head", 3.64, 0.02 }, { "head", 4.54, -0.1 }, { "lift", 2.12, -0.17 }, { "lift", 2.62, -0.19 }, { "lift", 2.76, -0.1 }, { "lift", 3, -0.04 }, { "lift", 3.14, 0.01 }, { "lift", 3.38, -0.03 }, { "lift", 3.64, 0 }, { "pitch", 2.18, -0.2 }, { "pitch", 2.66, -0.2 }, { "pitch", 2.86, -0.14 }, { "pitch", 3.1, 0 }, { "tail", 2.3, 0.3 }, { "tail", 2.9, 0 }, { "tail", 3.64, 0.25 }, { "tail", 4.34, 0 } } :: { { any } } do
		put(k[1], k[2], k[3])
	end
	-- В полёте и на пузе ласты в стороны и назад.
	pose.F = { { 0, 0.5, 0.2, 0 }, { 0.4, 0.35, -0.2, 0 }, { 0.52, 0, 0, 0 }, { 2.0, 0, 0, 0 } }
	-- Правым ластом шлёп по снегу дважды: готов ехать.
	pose.FR = { { 3.6, 0, 0, 0 }, { 3.74, 0.34, -0.3, -0.3 }, { 3.86, 0, 0, 0 }, { 3.98, 0.26, -0.24, -0.2 }, { 4.09, 0, 0, 0 } }
	for _, at in { 3.86, 4.09 } do
		e:cue(at, function()
			local spot = e.here + V3(-h * 0.24, 0, -h * 0.28)
			Sound.play("splat", 1.4, 0.4)
			e:puff_(spot, 5, h * 0.08, h * 0.5, WHITE)
			e:spray(spot, V3(-h * 0.4, h * 0.5, -h * 0.1), 3, h * 0.035)
		end)
	end
	e:pose(lanes(pose, 4.8))
	local wide = lanes({ on = spread }, 4.8)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		stare(e, t, 2.7)
		local out = wide[math.clamp(math.floor(t * 24) + 1, 1, #wide)][2].on
		e.body.extra.LegFL1, e.body.extra.LegFR1 = { 0, 0, -0.5 * out }, { 0, 0, 0.5 * out }
		-- Фуражка: сползла вперёд на глаза, от рывка головы подскочила по дуге и села чуть набок.
		local down = soft(t, DROP, DROP + 0.13) * (1 - soft(t, TOSS + 0.04, TOSS + 0.12))
		local bob = 0.12 * hump(t, DROP + 0.11, DROP + 0.18, DROP + 0.18, DROP + 0.3)
		local up = 0
		if t > TOSS + 0.08 and t < SIT then
			local u = (t - TOSS - 0.08) / (SIT - TOSS - 0.08)
			up = 4 * u * (1 - u) * 1.7
		end
		local squash = 0.14 * hump(t, SIT, SIT + 0.05, SIT + 0.06, SIT + 0.2)
		local tip = 0.16 * soft(t, TOSS + 0.1, SIT)
		-- На пузе ласты вытянуты, как в полёте, и встают на снег, когда почти остановился.
		if t > 2.02 and t < 2.96 then
			e.rig.anim.tau, e.rig.anim.up, e.body.drag = if t < 2.56 then 0.5 elseif t < 2.7 then 0.5 + 0.5 * (t - 2.56) / 0.14 else 1 + (t - 2.7) / 0.26, 0, false
		end
		e.body.move.Cap = CF(V3(0.45 * down, -2.1 * down + bob + up - squash, -2.3 * down) * e.rig.scale) * A(-0.12 * down + 0.5 * up / 1.7, 0, -tip - 0.17 * down)
		return at, mood, speed
	end
end }

return E
