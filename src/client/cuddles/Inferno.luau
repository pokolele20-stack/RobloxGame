--!strict
-- Дракон инферно. Пугает изо всех сил, а выходит пшик: огонь отсырел. Гость слушает живот, стучит, чиркает кулаком, как спичкой, и хлопает.
-- Главный миг: живот урчит, по шее вверх катится ком, и в небо бьёт столб пламени. А потом у маленького огонька на носу греют руки.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi = math.sin, math.cos, math.pi
local hill, ease = Cuddle.hill, Cuddle.ease

local OF: Cuddle.Species = {
	soft = { Tail3 = { V3(0, -0.3, 2.6), 2.4, 0.3, 24, 0.5 }, Tail4 = { V3(0, 0.6, 2.6), 2.6, 0.4, 26, 0.55 } },
	legs = { "LegBL", "LegBR" }, toe = 1.4, paw = 0.5, hull = {},
	poles = { LegBL = V3(-0.1, 0, -1), LegBR = V3(0.1, 0, -1) },
	spine = { "Chest", "Neck", "Neck2", "Head" },
	drag = { { "Tail", V3(0, -3.66, 4.6), 0.9 }, { "Tail2", V3(0, -1.1, 4.49), 0.8 } }, -- хвост лежит на снегу, когда садится
}
local NAMES = { "Chest", "Neck", "Neck2", "Head" }
local TALL, LOOM, HUFF, FIRE, BELLY, NEAR = { 0, 0.05, 0.05, -0.05 }, { -0.35, -0.35, 0, 0.35 }, { 0.2, 0.1, 0.15, -0.1 }, { 0.18, -0.26, 0.41, 1.1 }, { -0.05, -0.45, -0.5, -0.45 }, { -0.8, -0.15, 0.2, 0.84 }
local HOT, COAL, SMOKE = Color3.fromHex("FFD23C"), Color3.fromHex("FF5A1E"), Color3.fromHex("8B8690")
local FOLD = { V3(0, 0.7, 0.1), V3(0, 0.5, 0.3), V3(0, 0.6, 0.3) }
local OPEN = { V3(0, 0.05, 0.05), V3(0, 0, 0.1), V3(0, 0, 0.15) }
local WIDE = { V3(0, -0.1, -0.2), V3(0, -0.1, 0.25), V3(0, -0.1, 0.35) }
local SAG = { V3(0, 0.55, 0.45), V3(0, 0.4, 0.7), V3(0, 0.6, 0.7) }
local function wings(bones: any, list: any)
	for side, s in { L = 1, R = -1 } :: { [string]: number } do
		for i = 1, 3 do
			local keys = {}
			for _, k in list do
				local p = k[2][i]
				table.insert(keys, { if k[1] > 0 then k[1] + 0.06 * (i - 1) else 0, p.X, p.Y * s, p.Z * s, snap = k.snap } :: any)
			end
			bones[`Wing{side}{i}`] = keys
		end
	end
end
local NOSE = V3(0, 15.9, -8.1)
local function puff(c: Cuddle.Scene, at: Vector3, count: number, size: number)
	Fx.burst(CF(Cuddle.on(c, "Head", at)), count, { color = SMOKE, color2 = Color3.fromHex("C9C4CC"), size = size, life = 0.9, speed = 2, gravity = -3, spread = 60 })
end
local function sparks(c: Cuddle.Scene, bone: string, at: Vector3, count: number, speed: number)
	Fx.burst(CF(Cuddle.on(c, bone, at)), count, { color = HOT, color2 = COAL, size = 0.5, life = 0.5, speed = speed, gravity = 14, spread = 180, glow = 1 })
end
-- Струя из пасти: направление от шеи к носу, мир снежный и отвечает паром.
local function jet(c: Cuddle.Scene, k: number, step: number)
	if (c.mark.jet or 0) > c.t then
		return
	end
	c.mark.jet = c.t + step
	local tip, root = Cuddle.on(c, "Head", NOSE), Cuddle.on(c, "Head", V3(0, 16.9, -4.6))
	local way = CFrame.lookAt(tip, tip + (tip - root).Unit) * CFrame.Angles(-pi / 2, 0, 0)
	Fx.burst(way * CF(0, 0.4, 0), 3, { color = HOT, color2 = COAL, size = 2.1 * k, life = 0.55, speed = 26 * k, gravity = -4, spread = 9, glow = 1 })
	Fx.burst(way * CF(0, 0.8, 0), 3, { color = HOT, color2 = COAL, size = 2.6 * k, life = 0.5, speed = 25 * k, gravity = -5, spread = 7, glow = 1, smoke = true })
	Fx.burst(way * CF(0, 4 * k, 0), 2, { color = COAL, color2 = Color3.fromHex("C22A12"), size = 4.2 * k, life = 0.65, speed = 19 * k, gravity = -6, spread = 15, glow = 0.7, smoke = true })
end

local PFFT, HIC, SLAP, BOOM, OUT = 1.8, 2.75, 4.75, 5.5, 7.0
local Z, B, S = -7.6, -4.35, -8.9
local WAY: Cuddle.Way = {
	id = "inferno_dragon", long = 10.4, of = OF, spot = V3(-0.5, -15, 0), quick = { { PFFT - 0.15, PFFT + 0.15 }, { BOOM - 0.05, BOOM + 0.35 } }, leave = { { 0.7, 3.4, nil :: any, 3.4 }, { 3.4, 5.4, nil :: any, 7.4 }, { 5.4, 10.4, nil :: any, 10.4 } }, show = { 8.6, 11 },
	feet = { LegBL = { { 0, "s", 0, 0, 0 } }, LegBR = { { 0, "s", 0, 0, 0 } } } :: any,
	body = { { 0, 0, 0, 0 }, { 0.9, 0, -0.2, -0.3 }, { 1.5, 0, 0.35, 0.5 }, { PFFT - 0.08, 0, 0.4, 0.6 }, { PFFT + 0.1, 0, -0.3, -0.6 }, { 2.2, 0, -0.1, -0.2 }, { 2.6, 0, 0.2, 0.2 }, { HIC, 0, 0.25, 0.1 }, { HIC + 0.08, 0, 0.45, 0 }, { 3.1, 0, -0.35, 0.1 }, { SLAP, 0, -0.2, 0.1 }, { SLAP + 0.1, 0, -0.35, 0.35 }, { BOOM - 0.1, 0, -0.45, 0.2 }, { BOOM + 0.12, 0, 0.35, 0.1 }, { OUT, 0, 0.2, 0.1 }, { OUT + 0.4, 0, -0.15, 0 }, { 8.2, 0, -0.35, -0.2 }, { 12, 0, -0.35, -0.2 } },
	turn = { { 0, 0 }, { 0.9, -0.06 }, { 1.5, 0.12 }, { PFFT - 0.08, 0.14 }, { PFFT + 0.1, -0.12 }, { 2.2, 0 }, { HIC, 0.05 }, { 3.1, 0 }, { SLAP + 0.1, 0.05 }, { BOOM - 0.1, -0.05 }, { BOOM + 0.12, 0.12 }, { OUT, 0.1 }, { 8.2, 0 }, { 12, 0 } },
	bones = Kit.chain(NAMES, 0.05, {
		{ 0, LOOM }, { 0.45, LOOM, V3(0, 0, 0.15) }, { 0.9, LOOM, V3(-0.05, 0, -0.15) }, { 1.5, HUFF }, { PFFT - 0.1, HUFF, V3(0.1, 0, 0) }, { PFFT + 0.06, { -0.35, -0.45, -0.1, 0.5 } }, { 2.05, LOOM, V3(-0.15, 0, 0) }, { 2.3, LOOM, V3(-0.3, 0, 0.3) }, { 2.62, HUFF }, { HIC + 0.05, { 0.1, 0.1, 0.2, 0.3 } }, { 3.15, { -0.1, -0.4, -0.3, -0.1 }, V3(0, 0, 0.3) }, { 3.45, BELLY, V3(0, 0, 0.25) }, { 4.0, BELLY, V3(0, 0, -0.15) }, { SLAP - 0.05, BELLY, V3(0.1, 0, 0) },
		{ SLAP + 0.18, BELLY, V3(-0.25, 0, 0.1) }, { 5.15, { 0.05, -0.2, -0.3, -0.3 } }, { BOOM - 0.12, { 0.1, -0.15, 0.05, 0.3 } }, { BOOM + 0.06, FIRE, V3(0, 0, 0) }, { 6.2, FIRE, V3(0.08, 0.12, 0) }, { OUT - 0.1, FIRE, V3(0.02, -0.12, 0) }, { OUT + 0.15, TALL, V3(0.3, 0, 0) }, { 7.5, TALL, V3(-0.2, 0, 0.3) }, { 7.8, TALL, V3(-0.2, 0, -0.2) }, { 8.35, NEAR }, { 9.2, NEAR, V3(0, 0, 0.08) }, { 9.9, NEAR, V3(0.02, 0, -0.06) }, { 12, NEAR, V3(0, 0, 0.06) },
	}),
	man = {
		at = {
			{ 0, -0.5, -0.03, -15 }, { 0.95, 0, -0.08, Z }, { 1.35, 0, -0.3, Z }, { PFFT - 0.05, 0, -0.7, Z }, { 2.2, 0, -0.7, Z }, { 2.5, 0, -0.1, Z }, { 3.0, 0, -0.06, Z }, { 3.4, 0, -0.1, B }, { 3.7, 0.1, -0.35, B - 0.1 }, { 4.05, 0.1, -0.3, B - 0.1 }, { 4.3, 0, -0.08, B - 0.1 }, { SLAP - 0.12, 0, -0.1, B - 0.55 }, { SLAP + 0.02, 0, -0.12, B + 0.45 }, { 5.05, 0, -0.1, B - 0.4 }, { BOOM - 0.05, 0, -0.15, B - 3 }, { BOOM + 0.3, 0, -0.2, S }, { OUT - 0.1, 0, -0.06, S }, { OUT + 0.4, 0, -0.06, S }, { 8.1, 0, -0.1, S - 0.3 }, { 12, 0, -0.1, S - 0.3 },
		},
		turn = { { 0, -0.13, pi, 0 }, { 0.95, 0.05, pi - 0.3, 0 }, { 1.35, 0.1, pi - 0.45, 0 }, { PFFT, -0.05, pi - 0.5, 0 }, { 2.2, -0.05, pi - 0.5, 0 }, { 2.5, 0.05, pi - 0.55, 0 }, { 3.0, 0, pi - 0.3, 0 }, { 3.4, -0.05, pi - 0.5, 0 }, { 3.7, -0.22, pi - 0.55, 0 }, { 4.05, -0.22, pi - 0.55, 0 }, { 4.3, 0, pi - 0.5, 0 }, { SLAP - 0.12, 0.12, pi - 0.85, 0 }, { SLAP + 0.04, -0.12, pi - 0.2, 0 }, { 5.05, 0.02, pi - 0.35, 0 }, { BOOM - 0.05, 0.2, pi - 0.3, 0 }, { BOOM + 0.3, 0.1, pi - 0.5, 0 }, { OUT, 0.05, pi - 0.6, 0 }, { 8.1, 0, pi - 0.75, 0 }, { 12, 0, pi - 0.75, 0 } },
		chest = { { 0, -0.05 }, { 0.95, 0.12 }, { PFFT - 0.05, -0.35 }, { 2.2, -0.35 }, { 2.5, 0.05 }, { 3.4, -0.05 }, { 3.7, -0.15 }, { 4.05, -0.15 }, { SLAP - 0.12, 0.1, -0.5 }, { SLAP + 0.04, -0.1, 0.4 }, { 5.05, 0.05 }, { BOOM + 0.3, 0.2 }, { OUT, 0.15 }, { 8.1, 0 }, { 12, 0 } },
		nod = { { 0, 0.25 }, { 0.95, 0.35 }, { 1.4, 0.1 }, { PFFT, -0.3 }, { 2.05, -0.3 }, { 2.3, 0.15 }, { 2.6, 0.3, 0, 0.2 }, { 3.0, 0.25 }, { 3.7, 0.05, 0.3, 0.25 }, { 4.05, 0.05, 0.3, 0.25 }, { 4.35, 0.15 }, { SLAP, 0.05 }, { 5.05, 0.3 }, { BOOM - 0.05, 0.4 }, { OUT, 0.4 }, { 7.6, 0.3, 0, 0.15 }, { 8.4, 0.05 }, { 12, 0.05, 0, 0.1 } },
		gaze = { { 0, "Head", 0, 17, -6, hold = 1.2 }, { 2.35, "Head", 0, 17, -6, hold = 0.7 }, { 5.15, "Head", 0, 17, -6, hold = 2.9 }, { 8.7, "Head", 0, 17, -6, hold = 0.5 }, { 9.6, "w", -11, 5, -13, hold = 3 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.6 }, { 1.0, "r", 0.6, -0.4, -0.7 }, { 1.4, "h", 0.25, 0.75, -0.35, hold = 0.85 }, { 2.55, "r", 0.5, -1.3, -0.4 }, { 3.0, "r", 0.5, -1.2, -0.5 }, { 3.42, "Chest", 0.7, 8.12, -3.38, n = V3(0.1, -0.5, -0.85), up = 0.05, hold = 0.2 }, { 3.78, "Chest", 0.7, 8.12, -3.38, n = V3(0.1, -0.5, -0.85), up = 0.6 }, { 3.85, "Chest", 0.7, 8.12, -3.38, n = V3(0.1, -0.5, -0.85), up = 0.05 }, { 3.95, "Chest", 0.7, 8.12, -3.38, n = V3(0.1, -0.5, -0.85), up = 0.6 }, { 4.02, "Chest", 0.7, 8.12, -3.38, n = V3(0.1, -0.5, -0.85), up = 0.05 },
			{ SLAP - 0.15, "r", 0.9, 0.7, 0.7 }, { SLAP, "Chest", 0.2, 8.2, -3.6, n = V3(0, -0.5, -0.85), up = 0.05, hold = 0.12 }, { 5.1, "r", 0.7, -0.6, -0.8 }, { BOOM + 0.05, "r", 0.7, 0.4, -0.9 }, { BOOM + 0.4, "r", 0.7, 1.4, -0.2 }, { OUT - 0.1, "r", 0.7, 1.45, -0.2 }, { 7.6, "r", 0.6, -0.9, -0.5 }, { 8.45, "r", 0.1, -0.5, -1.4 }, { 12, "r", 0.1, -0.5, -1.4 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.6 }, { 1.0, "l", 0.6, -0.5, -0.7 }, { 1.42, "h", -0.25, 0.8, -0.35, hold = 0.83 }, { 2.55, "l", 0.5, -1.3, -0.4 }, { 3.0, "l", 0.5, -1.2, -0.5 }, { 3.45, "Chest", -0.7, 8.12, -3.38, n = V3(-0.1, -0.5, -0.85), up = 0.05, hold = 1.0 },
			{ SLAP - 0.1, "l", 0.6, -0.3, -0.8 }, { 5.0, "l", 0.7, -0.7, -0.7 }, { BOOM + 0.05, "l", 0.7, 0.4, -0.9 }, { BOOM + 0.42, "l", 0.7, 1.4, -0.2 }, { OUT - 0.1, "l", 0.7, 1.45, -0.2 }, { 7.6, "l", 0.6, -0.9, -0.5 }, { 8.47, "l", 0.1, -0.25, -1.45 }, { 12, "l", 0.1, -0.25, -1.45 },
		},
	},
	cam = {
		{ 0, -15.46, 3.18, -8.81, 1.62, 5.66, -3.72, 58.93 }, { 0.95, -12.58, 5.79, -4.92, -1.2, 6.12, -3.66, 60.74 }, { 1.6, -15.26, 8.39, -5.1, -0.2, 7.64, -4.17, 59.18 }, { 2.1, -13.97, 8.14, -3.71, -0.39, 6.17, -3.46, 57.72 }, { 2.9, -12.43, 7.85, -5.47, 0.91, 6.29, -4.35, 60.24 }, { 3.5, -10.8, 6.26, -7.32, 0.29, 5.24, -3.52, 56.81 }, { 4.6, -12.62, 4.64, -7.48, 1.04, 6.06, -3.53, 56.24 }, { 5.1, -12.16, 4.18, -9.21, -0.2, 6.2, -4.07, 60.12 }, { BOOM, -12.9, 6.3, -7.94, 1.46, 6.38, -3.63, 62 }, { 6.25, -15.68, 9.87, -11.08, 1.87, 8.3, -6.52, 62 }, { OUT, -12.91, 12.27, -10.38, -1.37, 8.52, -6.18, 62 }, { 7.6, -13.58, 10.11, -9.57, -0.46, 6.95, -4.32, 59.18 }, { 8.4, -12.1, 6.75, -13.58, -0.12, 5.07, -7.41, 48.32 }, { 9.4, -10.24, 5.75, -15.49, 0.02, 4.46, -6.9, 54.54 }, { 10.4, -8.75, 3.71, -14.32, -2.27, 4.56, -6.28, 59.1 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		v.body += V3(0, 0.06 * sin(t * 2.1), 0)
		v.add("Tail", 0.03 * sin(t * 1.7), 0.08 * sin(t * 1.4), 0)
		v.add("Tail2", 0.04 * sin(t * 1.7 - 0.6), 0.1 * sin(t * 1.4 - 0.6), 0)
		-- Пасть: рык, вдох, пшик, икота, пламя, зевок дымом.
		v.add("Jaw", -0.35 * hill(t, 0.2, 0.4, 0.8, 1) - 0.45 * hill(t, 1.1, 1.4, 1.95, 2.1) - 0.4 * hill(t, HIC - 0.02, HIC + 0.06, 2.95, 3.1) - 0.75 * hill(t, BOOM - 0.05, BOOM + 0.05, OUT - 0.05, OUT + 0.15) - 0.3 * hill(t, 7.2, 7.35, 7.7, 7.9) - 0.12 * ease((t - 8.4) / 0.3), 0, 0)
		-- Дрожь: от рыка, от урчания в животе и от самого пламени.
		local growl = 0.03 * hill(t, 0.2, 0.3, 0.8, 0.95) * sin(t * 50)
		local fire = hill(t, BOOM, BOOM + 0.08, OUT - 0.1, OUT)
		v.body += V3(0.05 * hill(t, SLAP + 0.1, 5.1, BOOM - 0.05, BOOM) * sin(t * 60), 0, 0.05 * fire * sin(t * 48))
		v.add("Head", growl + 0.03 * fire * sin(t * 55), 0, 0)
		-- Ком огня катится вверх: каждое звено толкается на своём миге.
		for i, name in { "Chest", "Neck", "Neck2", "Head" } do
			local at = SLAP + 0.25 + 0.13 * i
			v.add(name, 0.22 * hill(t, at - 0.1, at, at, at + 0.14), 0, 0)
		end
		-- Гость: дрожит под руками, пляшет у костра.
		v.man.at += V3(0.03 * hill(t, 1.4, 1.5, 2.1, 2.2) * sin(t * 45), 0, 0)
		local joy = hill(t, BOOM + 0.45, BOOM + 0.6, OUT - 0.2, OUT)
		v.man.turn += V3(0, 0, 0.1 * joy * sin(t * 9))
		v.hands.R, v.hands.L = V3(0.3 * joy * sin(t * 9), 0, 0), V3(-0.3 * joy * sin(t * 9), 0, 0)
		-- Греет ладони: потирает и снова тянет к огоньку.
		local rub = hill(t, 8.6, 8.7, 9.2, 9.35)
		v.hands.R += V3(0, 0, 0.16 * rub * sin(t * 18))
		v.hands.L += V3(0, 0, -0.16 * rub * sin(t * 18))
		if fire > 0.05 then
			jet(c, 0.75 + 0.25 * fire, 0.045)
			if (c.mark.steam or 0) < t then
				c.mark.steam = t + 0.16
				local a = t * 7
				Fx.burst(c.base * CF(5 * cos(a), 0.4, 5 * sin(a) - 2), 2, { color = Color3.new(1, 1, 1), size = 1.8, life = 0.9, speed = 3, gravity = -6, spread = 30 })
			end
		elseif t > 8.35 and (c.mark.jet or 0) < t then -- огонёк на носу
			c.mark.jet = t + 0.07
			Fx.burst(CF(Cuddle.on(c, "Head", NOSE + V3(0, 0.8, -0.2))), 1, { color = HOT, color2 = COAL, size = 1.3, life = 0.4, speed = 2.6, gravity = -5, spread = 12, glow = 1, smoke = true })
		end
	end,
	cues = {
		{ 0.25, function() Sound.voice("inferno_dragon", "call", nil, 0.45) end }, { 1.15, function() Sound.voice("inferno_dragon", "puff", nil, 0.45) end }, { PFFT, function(c: Cuddle.Scene) puff(c, NOSE, 5, 1.1) sparks(c, "Head", NOSE, 3, 5) Sound.play("steam", 1.7, 0.35) end },
		{ 2.25, function(c: Cuddle.Scene) puff(c, NOSE, 2, 0.7) end }, { HIC, function(c: Cuddle.Scene) puff(c, NOSE, 3, 0.8) sparks(c, "Head", NOSE, 2, 6) Sound.voice("inferno_dragon", "call", nil, 0.45) end }, { 3.2, function() Sound.voice("inferno_dragon", "soft", nil, 0.3) end },
		{ 3.85, function(c: Cuddle.Scene) sparks(c, "Chest", V3(0.75, 8.1, -3.7), 2, 5) Sound.play("boing", 0.7, 0.25) end }, { 4.02, function(c: Cuddle.Scene) sparks(c, "Chest", V3(0.75, 8.1, -3.7), 3, 6) Sound.play("boing", 0.8, 0.25) end },
		{ SLAP, function(c: Cuddle.Scene) sparks(c, "Chest", V3(0.2, 8.2, -3.8), 16, 11) Fx.shake(0.1) Sound.play("smash", 1.3, 0.35) end }, { SLAP + 0.15, function() Sound.play("near", 0.6, 0.4) end },
		{ BOOM, function(c: Cuddle.Scene) Fx.shake(0.45) Kit.snow(c, 0, -2, 22, 2, 18) Sound.play("fire", 0.8, 0.8) Sound.voice("inferno_dragon", "big", nil, 0.55) end }, { BOOM + 0.8, function() Fx.shake(0.2) Sound.play("fire", 0.7, 0.6) end },
		{ OUT + 0.1, function(c: Cuddle.Scene) puff(c, NOSE, 6, 1.4) Sound.play("steam", 0.9, 0.4) end }, { 7.5, function(c: Cuddle.Scene) puff(c, NOSE, 3, 0.9) end }, { 8.4, function(c: Cuddle.Scene) sparks(c, "Head", NOSE, 4, 4) Sound.play("fire", 1.7, 0.25) end }, { 9.3, function() Sound.voice("inferno_dragon", "soft", nil, 0.3) end },
	},
}
wings(WAY.bones, { { 0, OPEN }, { 0.9, OPEN }, { 1.5, WIDE }, { PFFT, WIDE }, { 2.2, OPEN }, { 2.7, WIDE }, { 3.2, SAG }, { 5.1, SAG }, { BOOM - 0.1, FOLD }, { BOOM + 0.12, WIDE, snap = true }, { OUT, WIDE }, { 7.6, OPEN }, { 8.3, FOLD }, { 12, FOLD } })
local kit: any = WAY
kit.kit = { NAMES = NAMES, TALL = TALL, LOOM = LOOM, HUFF = HUFF, FIRE = FIRE, BELLY = BELLY, NEAR = NEAR, NOSE = NOSE, FOLD = FOLD, OPEN = OPEN, WIDE = WIDE, SAG = SAG, wings = wings, puff = puff, sparks = sparks, jet = jet, HOT = HOT, COAL = COAL }
return WAY
