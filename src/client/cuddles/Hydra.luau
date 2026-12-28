--!strict
-- Токсичная гидра. Три головы, один гость. Боковые ревнуют: погладил одну, лезет другая, и вот уже тянут его за руки в разные стороны.
-- Главный миг: гость висит растянутый между двумя пастями, а сверху на спорщиц рявкает средняя. Мирятся все трое, обняв его с боков и сверху.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF = Vector3.new, CFrame.new
local sin, pi, abs = math.sin, math.pi, math.abs
local hill, ease = Cuddle.hill, Cuddle.ease

local OF: Cuddle.Species = {
	soft = { TailA3 = { V3(0, 2, 3), 2.4, 0.35, 26, 0.5 }, TailBL3 = { V3(-1, 2, 2), 2.4, 0.35, 28, 0.5 }, TailBR3 = { V3(1, 2, 2), 2.4, 0.35, 28, 0.5 } },
	legs = { "LegFL", "LegFR", "LegBL", "LegBR" }, toe = 1.0, paw = 0.4, hull = {},
	poles = { LegFL = V3(-1, 0.3, 0.6), LegFR = V3(1, 0.3, 0.6), LegBL = V3(-1, 0.3, -0.6), LegBR = V3(1, 0.3, -0.6) },
	spine = { "Chest", "NeckA", "NeckA2", "HeadA" },
}
local BILE, HEART = Color3.fromHex("9CFF5A"), Color3.fromHex("FF8FD8")
-- Позы шей: две шейных и голова. Боковые записаны для левой, правая зеркалит.
local SIDE: { [string]: { Vector3 } } = {
	rest = { V3(0, 0, 0), V3(0, 0, 0), V3(0, 0, 0) },
	look = { V3(-0.2, -0.45, 0), V3(-0.2, 0, 0), V3(-0.1, 0, 0) }, -- тянется к гостю
	near = { V3(-0.34, -1.02, 0.3), V3(-0.24, 0.13, 0.58), V3(0.62, 0.44, -0.1) }, -- морда под ладонью
	bite = { V3(-0.04, -1.02, 0.36), V3(-0.12, 0.46, 0.53), V3(0.45, 0.3, 0) }, -- цап за рукав
	hold = { V3(-0.26, -0.65, -0.08), V3(-0.25, 0.8, 0.47), V3(0.1, -0.95, 0) }, -- держит за руку
	hiss = { V3(-0.1, -0.15, -0.1), V3(0, -0.2, 0.1), V3(0.15, -1.0, 0.1) }, -- к сопернице
	back = { V3(0.15, 0.25, 0), V3(0.2, 0.2, 0.1), V3(0.35, 0.1, 0) }, -- шарахнулась
	sulk = { V3(-0.44, -0.28, 0.19), V3(-0.43, 0.38, 0.64), V3(0.5, 0.9, -0.5) },
	hug = { V3(-0.36, -0.88, 0.28), V3(-0.24, 0.13, 0.5), V3(0.5, 0.35, -0.2) },
}
local MID: { [string]: { Vector3 } } = {
	rest = { V3(0, 0, 0), V3(0, 0, 0), V3(0, 0, 0) },
	look = { V3(-0.3, 0, 0), V3(-0.2, 0, 0), V3(0.1, 0, 0) },
	rear = { V3(0.12, 0, 0), V3(0.25, 0, 0), V3(0.1, 0, 0) },
	roar = { V3(-0.22, 0, 0), V3(-0.12, 0, 0), V3(-0.12, 0, 0) },
	chin = { V3(-0.73, 0, 0), V3(-0.16, 0, 0), V3(0.95, 0, 0) }, -- подбородок на макушке
}
-- list: { миг, поза, добавка голове }
local function neck(bones: any, side: string, list: { any })
	local s, set = if side == "BR" then -1 else 1, if side == "A" then MID else SIDE
	for i, name in { `Neck{side}`, `Neck{side}2`, `Head{side}` } do
		local keys = {}
		for _, k in list do
			local p = set[k[2]][i] + (if i == 3 and k[3] then k[3] else V3())
			table.insert(keys, { if k[1] > 0 then k[1] + 0.05 * (i - 1) else 0, p.X, p.Y * s, p.Z * s })
		end
		bones[name] = keys
	end
end
local function drool(c: Cuddle.Scene, side: string, count: number)
	local s = if side == "BL" then -1 else 1
	Fx.burst(CF(Cuddle.on(c, `Head{side}`, V3(5.95 * s, 8.9, -5.9))), count, { color = BILE, color2 = Color3.new(1, 1, 1), size = 0.45, life = 0.6, speed = 6, gravity = 16, spread = 70, glow = 0.8 })
end
-- Ладонь на носу боковой головы (правая рука гостя у правой головы, он стоит лицом от зверя).
local function snout(t: number, side: number, x: number, z: number, hold: number?): any
	return { t, if side < 0 then "HeadBL" else "HeadBR", side * (5.9 + x), 10.05, -5.65 + z, n = V3(0, 0.75, -0.65), up = 0.05, hold = hold }
end
local function grip(t: number, side: number, hold: number?): any
	return { t, if side < 0 then "HeadBL" else "HeadBR", side * 5.88, 8.22, -5.95, n = V3(0, 0, -1), up = 0, hold = hold }
end

local SNIFF, SPAT, GRAB, BARK, SEAT, HUG = 1.15, 2.75, 3.3, 5.05, 5.4, 7.75
local LEFT, RIGHT, TOP = HUG + 0.15, HUG + 0.75, HUG + 1.35 -- трутся по очереди: левая, правая, средняя сверху
local Z = -7.9
local WAY: Cuddle.Way = {
	id = "toxic_hydra", long = 10.2, of = OF, spot = V3(-0.5, -17, 0), quick = { { SPAT - 0.1, GRAB + 0.2 }, { BARK - 0.1, SEAT + 0.2 } }, leave = { { 0.7, 3.2, nil :: any, 3.2 }, { 3.2, 6.6, nil :: any, 7.0 }, { 6.6, 10.2, nil :: any, 10.2 } }, show = { 8.6, 11 },
	feet = Kit.legs(),
	body = { { 0, 0, 0, 0 }, { 1, 0, -0.15, -0.2 }, { SPAT, 0, -0.1, 0 }, { GRAB, 0, -0.2, -0.3 }, { GRAB + 0.4, 0, 0.2, 0.4 }, { 4.6, 0, 0.15, 0.5 }, { BARK - 0.1, 0, 0.35, 0.6 }, { BARK + 0.1, 0, -0.35, -0.6 }, { 5.7, 0, -0.1, 0 }, { 7, 0, 0, 0 }, { HUG, 0, -0.25, -0.2 }, { 12, 0, -0.25, -0.2 } },
	turn = { { 0, 0 }, { 1, -0.02 }, { GRAB, -0.05 }, { GRAB + 0.4, 0.05 }, { BARK - 0.1, 0.08 }, { BARK + 0.1, -0.08 }, { 5.7, 0 }, { 12, 0 } },
	bones = { Chest = { { 0, 0 }, { 1, -0.12 }, { SPAT, -0.08 }, { GRAB, -0.1 }, { GRAB + 0.4, -0.05 }, { BARK - 0.1, 0.05 }, { BARK + 0.1, -0.12 }, { 6, 0 }, { 7.2, -0.05 }, { HUG, -0.14 }, { 12, -0.14 } } },
	man = {
		at = {
			{ 0, -0.5, -0.03, -17 }, { 0.9, 0, -0.06, Z - 0.45 }, { SPAT, 0, -0.06, Z - 0.45 }, { SPAT + 0.2, 0, -0.75, Z - 0.45 }, { GRAB - 0.05, 0, -0.7, Z - 0.45 }, { GRAB + 0.08, 0, -0.2, Z - 0.4 }, { GRAB + 0.45, 0, 1.75, Z + 1.1 }, { BARK, 0, 1.8, Z + 1.1 }, { BARK + 0.1, 0, 1.6, Z + 0.6 }, { SEAT, 0, -1.6, Z - 0.4, snap = true } :: any,
			{ 6.7, 0, -1.6, Z - 0.4 }, { 7.1, 0, -0.06, Z - 0.5 }, { LEFT, 0, -0.06, Z - 0.5 }, { LEFT + 0.25, 0.5, -0.12, Z - 0.6 }, { RIGHT, 0.45, -0.06, Z - 0.6 }, { RIGHT + 0.25, -0.5, -0.12, Z - 0.6 }, { TOP - 0.05, -0.45, -0.06, Z - 0.6 }, { TOP + 0.2, 0, -0.3, Z - 0.5 }, { TOP + 0.5, 0, -0.08, Z - 0.5 }, { 12, 0, -0.08, Z - 0.5 },
		},
		turn = { { 0, -0.13, pi, 0 }, { 0.8, 0.05, pi, 0 }, { SNIFF, 0.05, pi, 0 }, { SNIFF + 0.35, 0, 2 * pi, 0 }, { SPAT, 0, 2 * pi, 0 }, { SPAT + 0.12, -0.2, 2 * pi, 0 }, { GRAB, 0, 2 * pi, 0 }, { SEAT, 0.15, 2 * pi, 0 }, { 6.6, 0.05, 2 * pi, 0 }, { 6.9, -0.25, 2 * pi, 0 }, { 7.2, 0, 2 * pi, 0 }, { LEFT, 0, 2 * pi, 0 }, { LEFT + 0.25, 0, 2 * pi + 0.2, -0.2 }, { RIGHT, 0, 2 * pi + 0.1, -0.05 }, { RIGHT + 0.25, 0, 2 * pi - 0.2, 0.2 }, { TOP - 0.05, 0, 2 * pi - 0.1, 0.05 }, { TOP + 0.2, -0.12, 2 * pi, 0 }, { TOP + 0.55, 0.03, 2 * pi, 0 }, { 12, 0, 2 * pi, 0 } },
		chest = { { 0, -0.05 }, { 1, 0.08 }, { 1.6, 0 }, { SPAT + 0.12, -0.35 }, { GRAB + 0.3, 0.1 }, { BARK, 0.1 }, { SEAT, -0.15 }, { 5.8, 0.05 }, { 6.9, -0.15 }, { 7.3, 0.02 }, { 12, 0.02 } },
		nod = { { 0, 0.3 }, { 1, 0.35 }, { 1.5, 0.1, 0.5 }, { 1.9, 0.1, -0.5, 0.1 }, { 2.3, 0.1, 0.5, -0.1 }, { 2.6, 0.1, 0 }, { SPAT + 0.12, -0.3 }, { GRAB - 0.05, -0.2 }, { GRAB + 0.3, 0.1, 0.5 }, { 3.9, 0.1, -0.5 }, { 4.3, 0.1, 0.5 }, { 4.7, 0.25, 0 }, { BARK + 0.1, 0.4 }, { SEAT, -0.2 }, { 5.8, 0.1, 0.5 }, { 6.2, 0.1, -0.5 }, { 6.6, 0.3, 0 }, { 7.4, 0.05 }, { LEFT + 0.2, 0.05, 0.55, -0.1 }, { RIGHT, 0.05, 0.3 }, { RIGHT + 0.2, 0.05, -0.55, 0.1 }, { TOP - 0.1, 0.35, -0.1 }, { TOP + 0.2, -0.3, 0 }, { TOP + 0.6, 0.15, 0.1 }, { 12, 0.15, 0, 0.1 } },
		gaze = { { 0, "HeadA", 0, 12, -5, hold = 0.9 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.7 }, { SNIFF + 0.2, "r", 0.8, 0.2, -0.6 }, snout(1.65, 1, 0, 0), snout(1.85, 1, 0, 0.7), snout(2.05, 1, 0, 0), snout(2.25, 1, 0, 0.7), snout(2.42, 1, 0, 0), { SPAT - 0.1, "r", 0.8, 0.5, -0.8 }, { SPAT + 0.12, "r", 0.95, 1.0, -0.15, hold = 0.2 }, { GRAB - 0.1, "r", 1.3, 0.1, 0 }, grip(GRAB + 0.36, 1, BARK - GRAB - 0.36),
			{ BARK + 0.2, "r", 1.3, 0.8, 0 }, { SEAT + 0.05, "r", 0.75, -1.05, 0.5, hold = 0.9 }, { 6.8, "r", 0.6, -1.3, -0.3 }, { 7.3, "r", 1.0, 0.2, -0.3 }, snout(HUG + 0.25, 1, 0, 0.5, 4),
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.7 }, { SNIFF + 0.2, "l", 0.8, 0.1, -0.6 }, snout(1.55, -1, 0, 0), snout(1.75, -1, 0, 0.7), snout(1.95, -1, 0, 0), snout(2.15, -1, 0, 0.7), snout(2.4, -1, 0, 0), { SPAT - 0.12, "l", 0.8, 0.5, -0.8 }, { SPAT + 0.12, "l", 0.95, 1.05, -0.15, hold = 0.2 }, { GRAB - 0.12, "l", 1.3, 0.1, 0 }, grip(GRAB + 0.33, -1, BARK - GRAB - 0.33),
			{ BARK + 0.2, "l", 1.3, 0.8, 0 }, { SEAT + 0.05, "l", 0.75, -1.05, 0.5, hold = 0.9 }, { 6.8, "l", 0.6, -1.3, -0.3 }, { 7.35, "l", 1.0, 0.2, -0.3 }, snout(HUG + 0.3, -1, 0, 0.5, 4),
		},
		seat = { { SEAT - 0.05, 0 }, { SEAT + 0.1, -1 }, { 6.6, -1 }, { 7, 0 } }, air = { { GRAB - 0.08, SEAT + 0.05, 0.3 } },
	},
	cam = {
		{ 0, -13, 5, -21, 0, 5.4, -7, 57.12 }, { 1.0, -6.84, 7.29, -20.91, 0, 5.5, -7.2, 56 }, { 1.7, -1.13, 9.29, -20.6, 0.27, 6.41, -7.22, 56.85 }, { 2.55, 0.89, 8.75, -20.77, -0.09, 5.73, -8.3, 51.9 }, { GRAB + 0.4, -3.54, 8.37, -19.32, 0.23, 6.64, -8.64, 59.54 }, { 4.38, -4.61, 9.33, -17.35, 0.62, 6.87, -5.47, 54.66 }, { BARK, -5.37, 9.23, -19.03, 1.36, 6.72, -5.69, 60.42 }, { 5.8, -6.43, 7.99, -18.98, 0.15, 5.38, -6.84, 58.39 }, { 6.5, -7.29, 5.2, -21.31, 0.43, 5.3, -6.72, 49.07 }, { 7.2, -4.49, 6.23, -21.48, -0.09, 5.43, -7.98, 51.07 }, { HUG + 0.4, 2.4, 6.9, -22, 0, 5.7, -8.2, 58 }, { 9.18, 1.06, 6.1, -21.24, 0.19, 6.21, -9.07, 58.27 }, { 10.2, 2.37, 3.06, -18.5, -0.34, 4.3, -6.81, 53.8 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		v.body += V3(0, 0.05 * sin(t * 2.2), 0)
		for i, name in { "A", "BL", "BR" } do
			-- Три хвоста и три дыхания, каждое в своём такте.
			v.add(`Tail{name}`, 0.05 * sin(t * 1.6 + i), 0.12 * sin(t * 1.3 + 2 * i), 0)
			v.add(`Tail{name}2`, 0.05 * sin(t * 1.6 + i - 0.6), 0.14 * sin(t * 1.3 + 2 * i - 0.6), 0)
			v.add(`Neck{name}2`, 0.03 * sin(t * 1.9 + 2 * i), 0.03 * sin(t * 1.4 + i), 0)
		end
		-- Перетягивание: раз влево, раз вправо, всё сильнее. Обе шеи и гость ходят вместе.
		local tug = hill(t, GRAB + 0.3, GRAB + 0.6, BARK - 0.15, BARK - 0.02)
		local pull = tug * (0.5 + 0.5 * ease((t - GRAB) / 1.6)) * sin((t - GRAB) * 8.2)
		for side, s in { BL = 1, BR = -1 } :: { [string]: number } do
			v.add(`Neck{side}`, 0, 0.13 * pull, 0)
			v.add(`Neck{side}2`, 0.06 * tug * sin(t * 8.2 * 2), 0.1 * pull, 0)
			v.add(`Head{side}`, 0.05 * tug * sin(t * 30 + s), 0, 0)
		end
		v.man.at += V3(-0.95 * pull, 0, 0)
		v.man.turn += V3(0, 0, 0.3 * pull)
		if tug > 0.05 then
			local lag = tug * sin((t - GRAB - 0.13) * 8.2)
			v.hang = { k = tug, L = V3(-0.45 + 0.8 * lag, -1.95, 0.1), R = V3(0.45 + 0.8 * lag, -1.95, -0.1) }
		end
		-- Пасти: шипят друг на друга, держат за руки, средняя рявкает, в конце тихо пыхтят.
		local spat = hill(t, SPAT - 0.05, SPAT + 0.08, GRAB - 0.1, GRAB)
		local held = hill(t, GRAB - 0.05, GRAB + 0.05, BARK, BARK + 0.05)
		local purr = 0.06 * hill(t, HUG, HUG + 0.4, 12, 13)
		v.add("JawBL", -0.55 * spat - 0.12 * held - purr * abs(sin(t * 5)), 0, 0)
		v.add("JawBR", -0.6 * spat * abs(sin(t * 11)) - 0.12 * held - purr * abs(sin(t * 5 + 1)), 0, 0)
		local bark = hill(t, BARK - 0.05, BARK + 0.04, 5.45, 5.65)
		v.add("JawA", -0.65 * bark - 0.25 * hill(t, 4.3, 4.6, BARK - 0.1, BARK) - purr * abs(sin(t * 5 + 2)), 0, 0)
		v.add("HeadA", 0.05 * bark * sin(t * 50), 0, 0)
		-- Трутся по очереди: шея толкает, морда едет вверх по плечу и обратно.
		for side, at in { BL = LEFT, BR = RIGHT } :: { [string]: number } do
			local s = if side == "BL" then 1 else -1
			local rub = hill(t, at, at + 0.25, at + 0.45, at + 0.75) + 0.5 * hill(t, TOP + 0.35, TOP + 0.65, 12, 13)
			local slide = sin((t - at) * 9) * rub
			v.add(`Neck{side}`, 0.05 * slide, -0.2 * rub * s, 0)
			v.add(`Head{side}`, 0.16 * slide, 0, 0.22 * rub * s)
		end
		local press = hill(t, TOP, TOP + 0.2, 12, 13)
		v.add("HeadA", 0.05 * press * sin((t - TOP) * 7), 0.16 * press * sin((t - TOP) * 3.5), 0.12 * press * sin((t - TOP) * 3.5 + 0.8))
		v.add("NeckA2", 0, 0.08 * press * sin((t - TOP) * 3.5 + 0.4), 0)
		-- Держат втроём и покачивают.
		local sway = hill(t, TOP + 0.2, TOP + 0.6, 12, 13) * sin(t * 2.6)
		v.man.at += V3(0.1 * sway, 0, 0)
		v.turn += V3(0, 0, 0.012 * sway)
	end,
	cues = {
		{ 0.9, function() Sound.voice("toxic_hydra", "call", nil, 0.25) end }, { SNIFF, function() Sound.play("near", 1.2, 0.25) end }, { 1.75, function() Sound.voice("toxic_hydra", "soft", nil, 0.3) end },
		{ SPAT, function(c: Cuddle.Scene) drool(c, "BL", 6) drool(c, "BR", 6) Sound.voice("toxic_hydra", "call", nil, 0.45) end }, { SPAT + 0.25, function() Sound.voice("toxic_hydra", "call", nil, 0.4) end },
		{ GRAB, function(c: Cuddle.Scene) drool(c, "BL", 3) drool(c, "BR", 3) Sound.play("chomp", 1.2, 0.45) end }, { GRAB + 0.3, function() Sound.play("vine", 1.2, 0.35) end }, { 4.05, function() Sound.play("creak", 1.3, 0.35) end }, { 4.45, function() Sound.play("creak", 1.5, 0.35) end },
		{ BARK, function(c: Cuddle.Scene) Fx.shake(0.4) Kit.snow(c, 0, -6, 18, 1.6, 15) Fx.burst(CF(Cuddle.on(c, "HeadA", V3(0, 11.4, -6))), 14, { color = BILE, color2 = Color3.new(1, 1, 1), size = 0.7, life = 0.6, speed = 16, spread = 35, glow = 0.8 }) Sound.voice("toxic_hydra", "big", nil, 0.6) end },
		{ SEAT + 0.03, function(c: Cuddle.Scene) Kit.snow(c, 0, Z - 0.4, 14, 1.4, 11) Sound.play("snow_hit", 1.1, 0.5) end }, { 6.0, function() Sound.voice("toxic_hydra", "puff", nil, 0.25) end },
		{ HUG + 0.2, function(c: Cuddle.Scene) for _, side in { "BL", "BR" } do drool(c, side, 2) end Fx.burst(c.base * CF(0, 8, -7), 8, { color = HEART, color2 = BILE, size = 0.6, life = 1.2, speed = 3, gravity = -2, spread = 120, glow = 1 }) Sound.voice("toxic_hydra", "soft", nil, 0.35) end }, { LEFT + 0.1, function() Sound.play("near", 1.1, 0.3) end }, { RIGHT + 0.1, function() Sound.play("near", 1.3, 0.3) end }, { TOP + 0.15, function(c: Cuddle.Scene) Kit.snow(c, 0, Z - 0.4, 6, 0.8, 5) Sound.play("snow_hit", 1.4, 0.25) end }, { TOP + 0.4, function() Sound.voice("toxic_hydra", "soft", nil, 0.3) end },
	},
}
neck(WAY.bones, "BL", { { 0, "rest" }, { 0.5, "rest", V3(0, -0.3, 0.2) }, { 1.0, "look" }, { SNIFF + 0.35, "near" }, { 2.0, "near", V3(0.12, 0, 0.12) }, { 2.45, "near", V3(0, 0, -0.08) }, { SPAT - 0.02, "hiss" }, { GRAB - 0.18, "hiss", V3(0.2, 0, 0) }, { GRAB, "bite" }, { GRAB + 0.4, "hold" }, { BARK, "hold" }, { BARK + 0.14, "back" }, { 5.6, "back", V3(-0.3, 0, 0) }, { 6.1, "sulk" }, { 6.7, "sulk", V3(0, -0.7, 0.2) }, { 7.1, "sulk", V3(0.1, 0, 0) }, { HUG + 0.05, "hug" }, { 9, "hug", V3(0, 0, 0.08) }, { 12, "hug" } })
neck(WAY.bones, "BR", { { 0, "rest" }, { 0.6, "rest", V3(0, -0.3, -0.2) }, { 1.1, "look" }, { SNIFF + 0.45, "near" }, { 1.9, "near", V3(0.1, 0, -0.1) }, { 2.4, "near", V3(0.12, 0, 0.12) }, { SPAT, "hiss" }, { GRAB - 0.14, "hiss", V3(0.25, 0, 0) }, { GRAB + 0.03, "bite" }, { GRAB + 0.4, "hold" }, { BARK, "hold" }, { BARK + 0.14, "back" }, { 5.6, "back", V3(-0.3, 0, 0) }, { 6.1, "sulk" }, { 6.85, "sulk", V3(0, -0.7, 0.2) }, { 7.2, "sulk", V3(0.1, 0, 0) }, { HUG + 0.12, "hug" }, { 9.2, "hug", V3(0, 0, 0.08) }, { 12, "hug" } })
neck(WAY.bones, "A", { { 0, "rest" }, { 0.8, "look" }, { 1.6, "look", V3(0, 0, 0.3) }, { 2.2, "look", V3(0, 0.3, -0.25) }, { 2.7, "look", V3(0, -0.3, 0.2) }, { 3.2, "rest", V3(0, 0, 0.2) }, { 3.9, "look", V3(-0.1, 0.4, 0) }, { 4.3, "look", V3(-0.1, -0.4, 0) }, { 4.75, "rear" }, { BARK - 0.08, "rear", V3(0.15, 0, 0) }, { BARK + 0.06, "roar" }, { 5.45, "roar", V3(0, 0, 0) }, { 5.8, "look", V3(-0.1, 0.5, 0) }, { 6.2, "look", V3(-0.1, -0.5, 0) }, { 6.7, "look", V3(-0.15, 0, 0) }, { LEFT + 0.1, "look", V3(-0.1, 0.45, 0.1) }, { RIGHT + 0.15, "look", V3(-0.1, -0.45, -0.1) }, { TOP - 0.2, "look", V3(0.1, 0, 0) }, { TOP + 0.2, "chin", V3(-0.05, 0, 0) }, { TOP + 0.5, "chin" }, { 12, "chin" } })
local kit: any = WAY
kit.kit = { neck = neck, drool = drool, snout = snout, grip = grip, SIDE = SIDE, MID = MID, BILE = BILE, HEART = HEART }
return WAY
