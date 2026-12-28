--!strict
-- Броненосец. Чуть что, голову в сугроб: кто не видит, того нет. Игрок стучит по лбу, с грибов сыплются споры, он чихает.
-- Главный миг: перепуганная морда вылетает из снега вместе с игроком. Сальто, три прыжка по грибной шляпке, как по батуту, и с носа, как с горки.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF = Vector3.new, CFrame.new
local sin, pi, abs = math.sin, math.pi, math.abs
local hill = Cuddle.hill

local OF: Cuddle.Species = {
	soft = { Tail2 = { V3(0, 0.2, 1.2), 2.6, 0.4, 30, 0.5 } },
	legs = { "LegFL", "LegFR", "LegBL", "LegBR" }, toe = 0.8, paw = 0.3, hull = {},
	poles = { LegFL = V3(-0.6, 0.2, 1), LegFR = V3(0.6, 0.2, 1), LegBL = V3(-0.6, 0.2, -1), LegBR = V3(0.6, 0.2, -1) },
	spine = { "Chest", "Head" },
}
local NAMES = { "Chest", "Head" }
local REST, HIDE, POP, SLIDE = { 0, 0 }, { -0.2, -1.0 }, { 0.2, 0.62 }, { -0.25, -0.05 }
local SPORE, MIST = Color3.fromHex("B9FF7A"), Color3.fromHex("FF9BE0")
-- Споры со шляпок: { x, y, z } в мерках модели, в покое.
local CAPS = { V3(0.4, 5.9, 1.4), V3(-1.2, 5.2, 0.4), V3(1.2, 4.9, 2.6) }
local function spores(c: Cuddle.Scene, count: number, speed: number)
	for i, p in CAPS do
		Fx.burst(CF(Cuddle.on(c, "Body", p)), count, { color = if i == 2 then MIST else SPORE, color2 = SPORE, size = 0.75, life = 1.3, speed = speed, gravity = 3, spread = 70, glow = 0.8 })
	end
end

local DIVE, KNOCK, HARD, ACHOO, UP1, UP2, UP3, SIT, GO, SNOW, CHIN = 0.78, 1.5, 2.3, 3.15, 3.98, 4.78, 5.62, 6.5, 7.05, 7.85, 8.75
local Z, CAP, OUT = -6.1, V3(0.55, 7.7, 2.0), -7.3
local FLIP = -2 * pi
local at: { any } = { { 0, -1.5, -0.03, -15 }, { 0.85, 0, -0.06, Z - 0.6 }, { 1.15, 0, -0.04, Z - 0.2 }, { KNOCK, 0, -0.08, Z }, { HARD + 0.15, 0, -0.08, Z }, { 2.6, 0, -0.03, Z - 0.35 }, { 2.98, 0, 0, Z - 0.5 }, { ACHOO - 0.02, 0, -0.2, Z - 0.1 } }
-- Полёт дугой: от прошлого ключа до точки, h вверх.
local function arc(t0: number, t1: number, to: Vector3, h: number)
	local k = at[#at]
	for i = 1, 6 do
		local u = i / 6
		table.insert(at, { t0 + (t1 - t0) * u, k[2] + (to.X - k[2]) * u, k[3] + (to.Y - k[3]) * u + 4 * h * u * (1 - u), k[4] + (to.Z - k[4]) * u })
	end
end
local LOW = CAP - V3(0, 1.45, 0) -- шляпка просела вместе со спиной, колени согнуты
arc(ACHOO + 0.02, UP1, CAP - V3(0, 0.1, 0), 3.4)
for i, w in { { UP1, UP2, 2.6 }, { UP2, UP3, 3.1 }, { UP3, SIT, 3.3 } } do
	table.insert(at, { w[1] + 0.1, CAP.X, LOW.Y, CAP.Z })
	arc(w[1] + 0.12, w[2], CAP - V3(0, if i == 3 then 1.7 else 0.1, if i == 3 then 0.6 else 0), w[3])
end
for _, k in { { SIT + 0.1, 0.4, 5.55, 1.4 }, { SIT + 0.3, 0.3, 6.0, 1.3 }, { GO, 0.2, 5.4, 0.9 }, { GO + 0.18, 0, 4.0, -0.4 }, { GO + 0.32, 0, 3.0, -1.9 }, { GO + 0.42, 0, 2.45, -2.95 }, { GO + 0.52, 0, 1.45, -4.0 }, { GO + 0.64, 0, -0.35, -5.3 }, { SNOW - 0.05, 0, -1.5, -6.2 }, { SNOW + 0.35, 0, -1.6, OUT }, { 12, 0, -1.6, OUT } } do
	table.insert(at, k)
end

local STEP = -1.35 -- подошёл положить подбородок
local PATH: { any } = { { 0, 0, 0, 0 }, { 8.1, 0, 0, 0 }, { 8.6, 0, STEP, 0 }, { 12, 0, STEP, 0 } }
local feet = Kit.legs()
Kit.stand(feet, 8.1)
Kit.walk(feet, PATH, 8.1, 8.6, 0.26, 0.4)
local body: { any } = { { 0, 0, 0, 0 }, { 0.4, 0, -0.1, 0 }, { 0.52, 0, 0.35, 0.25 }, { DIVE, 0, -0.75, -0.1 }, { ACHOO, 0, -0.75, -0.1 }, { ACHOO + 0.12, 0, 0.35, 0.2 }, { 3.6, 0, 0, 0.1 } }
for i, t in { UP1, UP2, UP3 } do
	for _, k in { { t - 0.04, 0, 0, 0 }, { t + 0.1, 0, -0.62 - 0.08 * i, 0 }, { t + 0.3, 0, 0.18, 0 } } do
		table.insert(body, k)
	end
end
for _, k in { { SIT - 0.04, 0, 0, 0 }, { SIT + 0.1, 0, -0.55, 0 }, { SIT + 0.32, 0, 0, 0 }, { GO - 0.02, 0, -0.75, -0.15 }, { SNOW - 0.1, 0, -0.75, -0.15 }, { 8.1, 0, -0.1, 0 }, { 8.6, 0, -0.05, STEP }, { CHIN, 0, 0.05, STEP }, { 12, 0, 0, STEP } } do
	table.insert(body, k)
end

local WAY: Cuddle.Way = {
	id = "shroom_armadillo", long = 9.9, of = OF, spot = V3(-1.5, -15, 0), quick = { { 0.4, 0.95 }, { ACHOO - 0.1, UP1 + 0.2 }, { UP1, SIT + 0.2 } }, leave = { { 0.95, 3.0, nil :: any, 3.0 }, { 8.4, 9.9, nil :: any, 9.8 } }, show = { 8.3, 11 },
	body = body, feet = feet,
	turn = { { 0, 0 }, { 0.4, -0.03 }, { 0.52, 0.12 }, { DIVE, -0.12 }, { ACHOO, -0.12 }, { ACHOO + 0.12, 0.2 }, { 3.6, 0.04 }, { UP1, 0 }, { UP1 + 0.1, 0.05 }, { UP1 + 0.3, -0.03 }, { UP2 + 0.1, 0.05 }, { UP2 + 0.3, -0.03 }, { UP3 + 0.1, 0.06 }, { UP3 + 0.3, -0.03 }, { SIT + 0.1, 0.04 }, { SIT + 0.35, 0 }, { GO, -0.1 }, { SNOW - 0.1, -0.1 }, { 8.1, 0 }, { 12, 0 } },
	bones = Kit.chain(NAMES, 0.03, {
		{ 0, REST }, { 0.25, REST, V3(0.15, 0, 0) }, { 0.4, REST, V3(0.1, 0, 0) }, { 0.52, { 0.1, 0.4 } }, { DIVE, HIDE, snap = true }, { ACHOO, HIDE }, { ACHOO + 0.1, POP, snap = true }, { 3.5, { 0.08, 0.35 }, V3(0, 0.3, 0) }, { 3.8, { 0.06, 0.3 }, V3(0, -0.25, 0) }, { UP1 + 0.1, { -0.12, -0.1 } }, { UP1 + 0.3, { 0.06, 0.3 }, V3(0, 0.35, 0.1) },
		{ UP2 + 0.1, { -0.12, -0.1 } }, { UP2 + 0.3, { 0.06, 0.32 }, V3(0, -0.35, -0.1) }, { UP3 + 0.1, { -0.14, -0.12 } }, { UP3 + 0.3, { 0.08, 0.35 }, V3(0, 0.3, 0.1) }, { SIT + 0.1, { -0.12, -0.1 } }, { SIT + 0.35, { 0.04, 0.2 }, V3(0, 0.45, 0) }, { GO - 0.02, SLIDE }, { SNOW - 0.12, SLIDE }, { SNOW + 0.08, { 0, 0.15 } }, { 8.2, { 0.08, 0.5 } }, { 8.6, { 0.1, 0.5 } }, { CHIN + 0.05, { 0.06, 0.3 }, V3(0, 0, 0.08) }, { 9.3, { 0.06, 0.3 }, V3(0, 0, -0.08) }, { 12, { 0.06, 0.3 }, V3(0, 0, 0.08) },
	}),
	man = {
		at = at,
		turn = {
			{ 0, -0.13, pi - 0.2, 0 }, { 0.85, 0.06, pi, 0 }, { 1.15, -0.1, pi, 0 }, { KNOCK, -0.22, pi, 0 }, { HARD + 0.1, -0.28, pi, 0 }, { 2.6, 0.05, pi - 0.3, 0 }, { 2.98, 0.28, pi - 0.4, 0 }, { ACHOO - 0.02, -0.4, pi - 0.2, 0 }, { ACHOO + 0.12, -0.2, pi, 0 }, { UP1 - 0.12, FLIP, pi, 0 }, { UP1, FLIP, pi, 0 },
			{ UP1 + 0.15, FLIP, pi, 0 }, { UP2 - 0.1, FLIP, 0.4 * pi, 0 }, { UP2 + 0.15, FLIP, 0.4 * pi, 0 }, { UP3 - 0.1, FLIP, -1.6 * pi, 0 }, { UP3 + 0.15, FLIP, -1.6 * pi, 0 }, { SIT - 0.1, FLIP, -2 * pi, 0 }, { SIT + 0.3, FLIP, -2 * pi, 0 }, { GO + 0.15, FLIP + 0.3, -2 * pi, 0 }, { SNOW - 0.15, FLIP + 0.12, -2 * pi, 0 }, { SNOW + 0.35, FLIP + 0.2, -2 * pi, 0 }, { 8.5, FLIP + 0.05, -1.86 * pi, 0 }, { 12, FLIP + 0.05, -1.82 * pi, 0 },
		},
		chest = { { 0, -0.05 }, { 0.9, 0.1 }, { 1.3, -0.1 }, { HARD, -0.2 }, { 2.6, 0.1 }, { 2.98, 0.32 }, { ACHOO - 0.02, -0.45 }, { ACHOO + 0.2, 0.3 }, { UP1 + 0.1, -0.2 }, { UP1 + 0.4, 0.2 }, { UP2 + 0.1, -0.2 }, { UP2 + 0.4, 0.2 }, { UP3 + 0.1, -0.2 }, { UP3 + 0.4, -0.35 }, { SIT + 0.1, -0.15 }, { GO, 0.1 }, { GO + 0.3, 0.2 }, { SNOW + 0.1, -0.1 }, { 8.5, 0.05 }, { 12, 0.05 } },
		nod = { { 0, 0 }, { 0.9, 0.1 }, { 1.2, -0.2 }, { HARD, -0.15 }, { 2.6, 0.2 }, { 2.98, 0.45 }, { ACHOO - 0.02, -0.4 }, { ACHOO + 0.2, 0.2 }, { SIT, 0 }, { GO + 0.2, 0.25 }, { SNOW + 0.1, 0 }, { CHIN, -0.12 }, { 12, -0.1 } },
		gaze = { { 0, "Head", 0, 3.4, -2, hold = 0.7 }, { 1.15, "Head", 0, 3.7, -2, hold = 1.2 }, { 2.6, "w", -5, 9, -9, hold = 0.35 }, { SNOW + 0.3, "w", -8.8, 4, -16, hold = 0.35 }, { CHIN + 0.1, "Head", 0, 2.4, -4, hold = 0.3 }, { 9.3, "w", -8.8, 4, -16, hold = 3 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 0.95, "r", 0.9, -0.4, -0.7 }, { 1.2, "r", 0.35, 0.35, -0.9 }, { KNOCK - 0.12, "r", 0.3, 0.45, -1.0 }, { KNOCK, "Head", 0.3, 3.69, -2.01, n = V3(0.31, 0.82, -0.48), up = 0.04 }, { KNOCK + 0.12, "r", 0.3, 0.35, -1.0 }, { KNOCK + 0.24, "Head", 0.3, 3.69, -2.01, n = V3(0.31, 0.82, -0.48), up = 0.04 }, { KNOCK + 0.38, "r", 0.3, 0.3, -0.95 },
			{ HARD - 0.18, "r", 0.5, 1.15, -0.5 }, { HARD, "Head", 0.3, 3.69, -2.01, n = V3(0.31, 0.82, -0.48), up = 0.04 }, { HARD + 0.15, "r", 0.5, 0, -0.9 }, { 2.7, "r", 0.7, -0.9, -0.5 }, { 2.98, "r", 0.9, -0.2, -0.5 }, { ACHOO - 0.02, "h", 0.35, -0.1, -0.75, n = V3(0, 0, -1) }, { ACHOO + 0.2, "r", 1.3, 0.8, -0.2 }, { 3.65, "r", 0.4, 0, -1.1 }, { UP1 - 0.05, "r", 1.4, 0.4, -0.1 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 0.95, "l", 0.9, -0.5, -0.6 }, { 1.25, "l", 0.4, -1.4, -0.4 }, { HARD, "l", 0.5, -1.2, 0.2 }, { 2.7, "l", 0.7, -1.0, -0.5 }, { 2.98, "l", 0.9, -0.3, -0.5 }, { ACHOO - 0.02, "h", -0.35, -0.15, -0.75, n = V3(0, 0, -1) }, { ACHOO + 0.2, "l", 1.3, 0.9, -0.2 }, { 3.65, "l", 0.4, 0, -1.1 }, { UP1 - 0.05, "l", 1.4, 0.4, -0.1 },
		},
		seat = { { GO + 0.5, 0 }, { SNOW - 0.1, -1 }, { 12, -1 } }, air = { { ACHOO + 0.02, SNOW - 0.05, 0.1 } },
	},
	cam = {
		{ 0, -17.47, 3.35, -6.75, 0.45, 3.98, -4, 53.46 }, { 0.9, -11.99, 3.34, -3.11, 0.95, 3.24, -3.98, 48 }, { 1.6, -10.46, 3.94, -8.1, 0, 3.3, -4.3, 47.26 }, { 2.3, -8.98, 4.25, -10.54, 0.02, 3.35, -4.44, 45.5 }, { 2.95, -9.6, 4.6, -11, 0, 3.8, -4.2, 49 }, { ACHOO + 0.1, -11.38, 4.81, -11.21, 0.2, 5.55, -3.69, 50.79 }, { UP1, -15.8, 7.9, -10.2, -0.13, 6.5, -1.26, 54 }, { UP2, -16.4, 8.6, -8.3, 0.11, 7.35, 0.05, 60 }, { 5.64, -14.6, 8.1, -8.5, 0, 7, -0.24, 62 }, { SIT, -14.9, 8, -7, 0.14, 6.7, -0.33, 59 }, { GO + 0.1, -13.4, 7, -10.5, 0.14, 5.3, -1.93, 55 }, { SNOW, -12.5, 4.8, -13.5, 0, 3.4, -5.2, 53 }, { CHIN, -9, 4.2, -15.2, 0, 3.2, -6.2, 48 }, { 9.9, -8.2, 4.2, -15, 0, 3.2, -6.3, 46 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		-- Спрятался: дрожит, хвост выдаёт.
		local hide = hill(t, DIVE, DIVE + 0.1, ACHOO - 0.05, ACHOO)
		v.body += V3(0.05 * hide * sin(t * 34), 0, 0)
		v.add("Tail1", 0.5 * hide + 0.05 * sin(t * 1.8), 0.35 * hide * sin(t * 15) + 0.1 * sin(t * 1.4), 0)
		local ear = 0.6 * hide - 0.35 * hill(t, ACHOO, ACHOO + 0.1, 3.8, 4.1) + 0.12 * sin(t * 2.1)
		v.add("EarL", ear, 0, 0.25 * hide)
		v.add("EarR", ear, 0, -0.25 * hide)
		v.add("Jaw", -0.45 * hill(t, ACHOO, ACHOO + 0.08, 3.6, 3.8) - 0.22 * hill(t, UP1, UP1 + 0.2, SIT, SIT + 0.5) * (0.6 + 0.4 * sin(t * 8)) - 0.2 * hill(t, SNOW, 8.0, 8.4, 8.6), 0, 0)
		-- От стука шляпки гудят по всей спине.
		for _, k in { KNOCK, KNOCK + 0.24, HARD } do
			v.body += V3(0, -0.12 * hill(t, k, k + 0.04, k + 0.06, k + 0.2), 0)
		end
		-- Игрок держит чих.
		local hold = hill(t, 2.62, 2.8, 2.98, 3.05)
		v.man.at += V3(0, 0.04 * hold * sin(t * 40), 0)
		-- Полёт и батут: ноги поджаты, на шляпке пружинят, на третьем шпагат.
		local fly = hill(t, ACHOO, ACHOO + 0.1, SNOW - 0.2, SNOW - 0.08)
		if fly > 0 then
			local tuck = hill(t, 3.4, 3.55, 3.75, 3.9)
			local function leg(x: number): Vector3
				local p = V3(0.42 * x, -2.05, 0):Lerp(V3(0.45 * x, -0.95, -0.95), tuck)
				for i, k in { UP1, UP2, UP3 } do
					p += V3(0.1 * x, 0.75, 0) * hill(t, k, k + 0.09, k + 0.13, k + 0.24)
					p = p:Lerp(if i == 1 then V3(0.5 * x, -1.0, 0.75) elseif i == 2 then V3(0.42 * x, -0.9, -0.9) else V3(1.75 * x, -0.95, -0.7), hill(t, k + 0.25, k + 0.4, k + 0.52, k + 0.68))
				end
				return p
			end
			local sit = hill(t, SIT - 0.12, SIT, 9, 10)
			local kick = 0.25 * hill(t, SIT + 0.1, SIT + 0.2, GO - 0.1, GO) * sin(t * 16)
			v.hang = { k = fly, L = leg(-1):Lerp(V3(-0.6, -0.65 + kick, -1.7), sit), R = leg(1):Lerp(V3(0.6, -0.65 - kick, -1.7), sit) }
		end
		-- Уселись: грибы покачиваются, оба дышат, игрок болтает головой.
		local calm = hill(t, 8.4, 8.8, 11, 12)
		v.body += V3(0, 0.05 * sin(t * 2.4), 0)
		v.man.chest += V3(0.04 * calm * sin(t * 2.4), 0, 0.05 * calm * sin(t * 3.4))
	end,
	cues = {
		{ 0.45, function() Sound.voice("shroom_armadillo", "call", nil, 0.35) end }, { DIVE, function(c: Cuddle.Scene) Kit.snow(c, 0, -4, 22, 1.7, 16) Sound.play("snow_hit", 1, 0.5) end }, { KNOCK, function() Sound.play("bong", 1.5, 0.35) end }, { KNOCK + 0.24, function() Sound.play("bong", 1.7, 0.35) end },
		{ HARD, function(c: Cuddle.Scene) spores(c, 9, 7) Sound.play("bong", 1.1, 0.55) end }, { 2.45, function(c: Cuddle.Scene) spores(c, 6, 4) Sound.play("steam", 1.5, 0.2) end }, { 2.75, function(c: Cuddle.Scene) Fx.burst(c.base * CF(0, 5.6, Z), 8, { color = SPORE, color2 = MIST, size = 0.6, life = 0.7, speed = 3, gravity = 4, spread = 80, glow = 0.8 }) end },
		{ ACHOO - 0.02, function() Sound.voice("shroom_armadillo", "puff", nil, 0.6) end }, { ACHOO + 0.04, function(c: Cuddle.Scene) Kit.snow(c, 0, -5, 26, 2, 20) spores(c, 6, 9) Fx.shake(0.3) Sound.voice("shroom_armadillo", "big", nil, 0.25) Sound.play("boing", 0.9, 0.5) end },
	},
}
local man: any = WAY.man
for i, t in { UP1, UP2, UP3, SIT } do
	table.insert(WAY.cues, { t, function(c: Cuddle.Scene)
		spores(c, if i == 3 then 10 else 6, 7 + i)
		Fx.shake(0.12)
		Sound.play("boing", 1 + 0.16 * i, 0.5)
	end })
	if i < 4 then
		for s, side in { R = "r", L = "l" } :: { [string]: string } do
			table.insert(man[s], { t + 0.12, side, 1.0, -0.8, -0.2 })
			table.insert(man[s], { t + 0.42, side, if i == 3 then 0.6 else 0.9, if i == 3 then 0.4 else 1.3, if i == 3 then -1.1 else -0.1 })
			table.insert(man[s], { t + 0.72, side, 1.4, 0.4, -0.1 })
		end
	end
end
for _, k in { { GO, function() Sound.play("ride", 1.6, 0.3) end }, { SNOW - 0.02, function(c: Cuddle.Scene) Kit.snow(c, 0, -6.4, 20, 1.8, 15) Sound.play("snow_hit", 1.1, 0.5) end }, { SNOW + 0.15, function(c: Cuddle.Scene) Kit.snow(c, 0, -7.2, 10, 1.3, 10) end }, { CHIN, function(c: Cuddle.Scene) spores(c, 5, 5) Sound.play("snow_man", 1.3, 0.35) end } } :: { any } do
	table.insert(WAY.cues, k)
end
for _, k in { { SIT + 0.12, "r", 1.1, -0.7, 0 }, { SIT + 0.35, "r", 0.6, 1.4, -0.2 }, { GO + 0.1, "r", 0.6, 1.45, -0.2 }, { SNOW - 0.1, "r", 0.7, 1.4, -0.1 }, { SNOW + 0.2, "r", 0.7, -1.05, 0.5 }, { 8.45, "r", 0.7, -1.05, 0.5 }, { CHIN + 0.1, "r", 0.35, 1.25, -0.35 }, { 9.3, "r", 0.35, 1.35, -0.2 }, { 12, "r", 0.35, 1.25, -0.35 } } do
	table.insert(man.R, k)
end
for _, k in { { SIT + 0.12, "l", 1.1, -0.7, 0 }, { SIT + 0.35, "l", 0.6, 1.4, -0.2 }, { GO + 0.1, "l", 0.6, 1.45, -0.2 }, { SNOW - 0.1, "l", 0.7, 1.4, -0.1 }, { SNOW + 0.22, "l", 0.7, -1.05, 0.5 }, { 12, "l", 0.7, -1.05, 0.5 } } do
	table.insert(man.L, k)
end
table.sort(WAY.cues, function(a: any, b: any)
	return a[1] < b[1]
end)
local kit: any = WAY
kit.kit = { NAMES = NAMES, REST = REST, HIDE = HIDE, spores = spores, SPORE = SPORE, MIST = MIST }
return WAY
