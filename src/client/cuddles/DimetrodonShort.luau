--!strict
-- Хрустальный диметродон, короткие встречи. Парус-печка: игрок греет ладони, потом спину, пока не задымится. И ветер: парус ловит порыв, зверя несёт, игрок упирается.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local FULL = require(script.Parent.Dimetrodon) :: Cuddle.Way
local OF = FULL.of

local V3, CF = Vector3.new, CFrame.new
local sin, pi, max = math.sin, math.pi, math.max
local hill = Cuddle.hill
local NAMES = { "Chest", "Neck", "Head" }
local EAST, WEST = 1.5 * pi, 0.5 * pi -- лицом к зверю, лицом от него

-- Печка.
local LIE = { -0.02, -0.35, 0.3 }
local NEAR = -4.6
local BURN = 2.95
local STOVE: Cuddle.Way = {
	id = "crystal_dimetrodon", long = 4.9, come = 0.6, of = OF, spot = V3(-9, 1, -pi / 2), quick = { { BURN - 0.05, 3.7 } }, leave = { { 0.6, 5, nil :: any, 4.9 } },
	body = { { 0, 0, -2.1, 0 }, { 3.3, 0, -2.1, 0 }, { 5, 0, -2.1, 0 } }, turn = { { 0, 0, 0, 0.12 }, { 5, 0, 0, 0.12 } },
	bones = Kit.chain(NAMES, 0.06, { { 0, LIE }, { 1.0, LIE, V3(0, 0.15, 0.08) }, { 2.8, LIE, V3(0, 0.15, 0.08) }, { 3.35, { 0, -0.1, 0.1 }, V3(0, 0.3, 0) }, { 3.7, { 0, -0.05, 0.12 }, V3(0, 0.85, -0.15) }, { 4.2, { 0, -0.05, 0.12 }, V3(0, 0.85, 0.15) }, { 5, { 0, -0.1, 0.12 }, V3(0, 0.85, 0) } }),
	feet = Kit.legs(6),
	eyes = { { 0, 1 }, { 3.2, 1 }, { 3.35, 0 }, { 4.0, 0 }, { 4.15, 0.8 }, { 5, 0.8 } },
	man = {
		at = { { 0, -9, -0.06, 1 }, { 0.65, NEAR - 0.3, -0.1, 0.2 }, { 1.55, NEAR - 0.15, -0.1, 0 }, { 1.95, NEAR + 0.05, -0.28, 0 }, { 2.75, NEAR + 0.2, -0.3, 0 }, { BURN, NEAR + 0.1, -0.5, 0 }, { 3.18, NEAR - 1.4, 1.5, -0.2 }, { 3.42, NEAR - 3.2, -1.55, -0.4, snap = true } :: any, { 3.6, NEAR - 3.3, -1.5, -0.4 }, { 5, NEAR - 3.3, -1.54, -0.4 } },
		turn = { { 0, -0.1, EAST, 0 }, { 0.65, 0.05, EAST, 0 }, { 1.5, 0.05, EAST, 0 }, { 1.68, 0, EAST - 0.5 * pi, 0 }, { 1.86, -0.15, WEST, 0 }, { 2.75, -0.3, WEST, 0 }, { BURN, -0.2, WEST, 0 }, { 3.18, 0.15, WEST, 0 }, { 3.42, 0.3, WEST, 0 }, { 5, 0.12, WEST, 0 } },
		chest = { { 0, -0.2 }, { 0.65, -0.1 }, { 1.0, 0.05 }, { 1.5, 0.05 }, { 1.95, -0.1 }, { 2.75, -0.1 }, { 3.0, 0.3 }, { 3.42, -0.2 }, { 5, 0 } },
		nod = { { 0, -0.3 }, { 0.7, -0.1 }, { 1.1, 0.25 }, { 1.5, 0.25 }, { 2.0, 0.35 }, { 2.4, 0.4, 0, 0.12 }, { 2.7, 0.2, 0, -0.1 }, { BURN, 0.1 }, { 3.2, 0.35 }, { 3.6, 0.2 }, { 4.2, 0.4 }, { 5, 0.4, 0, 0.1 } },
		gaze = { { 0, "Body", 0, 6, 0, hold = 1.5 }, { 1.95, "w", -14, 5, -2, hold = 0.65 }, { 2.78, "w", -7, 1.5, 3, hold = 0.12 }, { 3.2, "w", -14, 6, -2, hold = 2 } },
		R = {
			{ 0, "r", -0.9, -0.7, -0.75, hold = 0.6 }, { 0.9, "r", 0.0, 0.1, -1.4 }, { 1.45, "r", 0.0, 0.15, -1.4 }, { 1.9, "r", 0.35, -1.6, -0.35, hold = 0.85 }, { BURN + 0.06, "r", 0.3, -1.6, 0.75 }, { 3.2, "r", 1.1, 0.9, -0.2 }, { 3.45, "r", 0.8, -1.3, 0.5 }, { 5, "r", 0.75, -1.35, 0.55 },
		},
		L = {
			{ 0, "l", 0.9, -0.9, -0.75, hold = 0.62 }, { 0.95, "l", 0.0, 0.0, -1.4 }, { 1.45, "l", 0.0, 0.05, -1.4 }, { 1.92, "l", -0.35, -1.6, -0.35, hold = 0.85 }, { BURN + 0.08, "l", -0.3, -1.6, 0.75 }, { 3.2, "l", 1.1, 0.7, -0.2 }, { 3.47, "l", 0.8, -1.3, 0.5 }, { 4.05, "l", 0.8, -1.3, 0.5 }, { 4.35, "h", 0.6, 0.55, -0.3 }, { 4.6, "h", 0.6, 0.75, -0.2 }, { 5, "l", 0.5, -0.9, -0.9 },
		},
		seat = { { 3.2, 0 }, { 3.42, -1 }, { 6, -1 } }, air = { { BURN + 0.03, 3.44, 0.2 } },
	},
	cam = {
		{ 0, -11.52, 4.79, -11.03, -3.59, 4.13, 0.51, 59.38 }, { 0.9, -6.43, 4.05, -11.42, -1.22, 4.16, -0.26, 56.02 }, { 1.9, -13.37, 5.36, -9.46, -2.17, 3.55, -0.18, 50.73 }, { 2.8, -15.57, 4.07, -4.62, -3.2, 3.6, 0, 48 }, { 3.4, -16.26, 4.25, -8.53, -4.6, 3.6, -0.8, 56 }, { 4.15, -16.73, 4.24, -8.7, -4.73, 3.45, -1.04, 55.25 }, { 4.9, -16, 4, -7.6, -4.8, 3.2, -1.2, 54 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		v.body += V3(0, 0.1 * sin(t * 2.2), 0) -- дремлет, глубоко дышит
		v.add("Chest", 0.04 * sin(t * 2.2), 0, 0)
		-- Дрожит от холода, у печки отпускает.
		local cold = 1 - Cuddle.ease((t - 0.7) / 0.7)
		v.man.at += V3(0.05 * cold * sin(t * 48), 0, 0)
		v.man.chest += V3(0, 0.05 * cold * sin(t * 48), 0)
		-- Греет зад: блаженно покачивает.
		local warm = hill(t, 1.95, 2.1, 2.65, 2.8)
		v.man.at += V3(0, 0, 0.14 * warm * sin(t * 9))
		v.man.turn += V3(0, 0.14 * warm * sin(t * 9 - 0.6), 0)
		if c.man and (c.mark.glow or 0) < t then -- тепло от паруса
			c.mark.glow = t + 0.11
			Fx.burst(CF(Cuddle.on(c, "SailB", V3(-0.4, 7 + 2 * (t * 7.3 % 1), 3 * (t * 3.7 % 1) - 1.5))), 1, { color = Color3.fromHex("FFB45E"), color2 = Color3.fromHex("FFE9A8"), size = 0.9, life = 0.9, speed = 1.5, gravity = -5, spread = 40, glow = 1 })
		end
		if c.man and t > 2.2 and t < 4.6 and (c.mark.smoke or 0) < t then
			c.mark.smoke = t + (if t < 3.4 then 0.07 else 0.2)
			local low = c.man.pelvis
			if low then
				Fx.burst(low * CF(0, -0.4, 0.6), 1, { color = Color3.fromHex("6E6A72"), color2 = Color3.fromHex("D8D4DC"), size = 0.5 + 0.5 * hill(t, 2.2, 2.9, 3.4, 4.6), life = 0.8, speed = 2, gravity = -7, spread = 25, smoke = true })
			end
		end
		local sit = max(0, t - 3.42)
		v.man.at += V3(0, 0.12 * math.exp(-sit * 5) * sin(sit * 20) * (if sit > 0 then 1 else 0), 0)
		v.add("Head", 0.05 * hill(t, 4.05, 4.15, 5, 5.2) * sin(t * 24), 0, 0) -- хихикает
	end,
	cues = {
		{ 0.75, function() Sound.voice("crystal_dimetrodon", "soft", nil, 0.3) end }, { 1.05, function() Sound.voice("crystal_dimetrodon", "puff", nil, 0.2) end }, { 2.3, function() Sound.play("fire", 1.6, 0.3) end }, { BURN, function() Sound.play("near", 1.4, 0.5) Sound.play("jump", 1.3, 0.35) end },
		{ 3.42, function(c: Cuddle.Scene) Kit.snow(c, NEAR - 3.3, -0.4, 16, 1.6, 13) Sound.play("steam", 1.1, 0.5) Sound.play("land", 1, 0.35) end }, { 4.1, function() Sound.voice("crystal_dimetrodon", "puff", nil, 0.3) end },
	},
}

-- Ветер.
local X: { any } = { { 0.95, 0 }, { 1.35, -0.8 }, { 1.7, -1.7 }, { 2.05, -2.5 }, { 2.6, -2.5 }, { 2.95, -1.9 }, { 3.2, -1.9 }, { 3.4, 0.4 }, { 5, 0.4 } } -- куда несёт зверя
local feet = Kit.legs()
Kit.stand(feet, 1.0)
for _, s in { { 1.1, -0.8 }, { 1.45, -1.7 }, { 1.8, -2.5 } } do
	Kit.step(feet, s[1], s[2], 0, 0, 0.25)
end
Kit.stand(feet, 2.4)
Kit.step(feet, 2.6, -1.9, 0, 0, 0.3)
Kit.stand(feet, 3.05)
Kit.step(feet, 3.2, 0.4, 0, 0, 0.8)
local ARM = 5.6 -- от зверя до таза игрока
local WIND: Cuddle.Way = {
	id = "crystal_dimetrodon", long = 4.9, come = 0.6, of = OF, spot = V3(-10, 1, -pi / 2), quick = { { 3.05, 3.9 } }, leave = { { 0.6, 5, nil :: any, 4.9 } },
	body = {}, turn = { { 0, 0 }, { 0.7, 0 }, { 0.95, 0, 0, 0.1 }, { 2.0, 0, 0, 0.17 }, { 2.4, 0, 0, 0.17 }, { 2.95, 0, 0, 0.06 }, { 3.15, 0, 0, 0.1 }, { 3.4, 0, 0, -0.2 }, { 3.7, 0, 0, 0.03 }, { 5, 0, 0, 0 } },
	bones = Kit.chain(NAMES, 0.05, { { 0, { 0.04, 0.12, -0.12 } }, { 0.6, { 0.04, 0.12, -0.1 }, V3(0, 0, 0.1) }, { 0.95, { 0, 0.2, 0 }, V3(0, -0.5, 0) }, { 1.3, { -0.05, 0, 0 }, V3(0, 0.4, 0.15) }, { 2.4, { -0.05, 0, 0 }, V3(0, 0.45, 0.15) }, { 3.0, { 0, 0.05, 0 }, V3(0, 0.3, 0) }, { 3.4, { 0.05, 0.25, 0 }, V3(0, -0.2, -0.2) }, { 3.8, { 0, -0.1, 0.1 }, V3(0, 0.75, 0) }, { 4.2, { 0, -0.5, 0.1 }, V3(0, 0.85, 0.1) }, { 5, { 0, -0.5, 0.1 }, V3(0, 0.85, -0.05) } }),
	feet = feet,
	eyes = { { 0, 0 }, { 4.35, 0 }, { 4.5, 1 }, { 4.65, 0 }, { 5, 0 } },
	man = {
		at = { { 0, -10, -0.06, 1 }, { 0.72, -6.5, -0.08, 0 }, { 0.95, -ARM - 0.4, -0.1, 0 } },
		turn = { { 0, -0.12, EAST, 0 }, { 0.72, -0.05, EAST, 0 }, { 1.05, -0.32, EAST, 0 }, { 2.0, -0.5, EAST, 0 }, { 2.5, -0.55, EAST, 0 }, { 2.95, -0.35, EAST, 0 }, { 3.2, -0.45, EAST, 0 }, { 3.35, -0.95, EAST, 0 }, { 3.55, -1.5, EAST, 0 }, { 4.1, -1.5, EAST, 0 }, { 4.4, -1.42, EAST, 0 }, { 5, -1.42, EAST, 0 } },
		chest = { { 0, -0.05 }, { 0.95, -0.05 }, { 2.0, -0.12 }, { 3.2, 0 }, { 3.55, 0.1 }, { 4.1, 0.1 }, { 4.4, 0.3 }, { 5, 0.3 } },
		nod = { { 0, 0 }, { 0.95, 0.1 }, { 1.7, -0.25, 0, 0.12 }, { 2.4, -0.3, 0, -0.1 }, { 2.95, 0.2 }, { 3.35, 0.4 }, { 3.6, -0.45 }, { 4.1, -0.45 }, { 4.4, 0.4 }, { 5, 0.4, 0, 0.12 } },
		gaze = { { 0, "Head", 0, 6, -5.5, hold = 0.9 }, { 1.2, "Body", 0, 3.5, -2, hold = 1.4 }, { 2.7, "w", -11, 6.4, -14.6, hold = 0.6 }, { 3.6, "w", 0, 0, 0, hold = 0.5 }, { 4.35, "Head", 0, 5.4, -6, hold = 1 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.35 }, { 0.8, "r", 0.1, 0.3, -1.3 }, { 1.0, "LegBL1", -2.2, 2.4, 0.72, n = V3(-1, 0, 0), up = 0.04, hold = 2.1 }, { 3.25, "r", 0.4, 0.9, -0.8 }, { 3.42, "r", 1.0, 1.0, -0.4 }, { 3.6, "r", 1.45, 0.5, -0.3, hold = 0.5 }, { 4.4, "r", 1.0, -0.3, -1.0 }, { 5, "r", 1.0, -0.3, -1.0 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.4 }, { 0.85, "l", 0.1, 0.2, -1.3 }, { 1.05, "LegFL1", -2.21, 2.83, -0.4, n = V3(-1, 0, 0), up = 0.04, hold = 2.05 }, { 3.27, "l", 0.4, 0.8, -0.8 }, { 3.44, "l", 1.0, 0.9, -0.4 }, { 3.62, "l", 1.45, 0.4, -0.3, hold = 0.5 }, { 4.42, "l", 1.0, -0.3, -1.0 }, { 5, "l", 1.0, -0.3, -1.0 },
		},
		air = { { 3.26, 3.64, 0.3 } },
	},
	cam = {
		{ 0, -15.5, 5, -13, -2.6, 5, -1, 58 }, { 0.95, -9.44, 5.94, -14.38, -2.64, 4.74, -0.48, 50.16 }, { 1.62, -9.55, 6.21, -15.04, -2.89, 4.85, -1.2, 50.23 }, { 2.3, -9.96, 5.92, -14.68, -3.12, 4.71, -1.14, 55.24 }, { 3.35, -11.66, 5.33, -13.4, -2.8, 4.81, -1.85, 44.47 }, { 3.8, -12.72, 3.6, -11.04, -3.6, 3, -1.4, 53 }, { 4.9, -11.8, 3, -9, -4, 2.6, -2.2, 48 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		-- Порыв гнёт парус, потом стихает и бьёт с другой стороны.
		local gust = hill(t, 0.65, 0.95, 2.3, 2.95) - 1.3 * hill(t, 3.1, 3.25, 3.4, 3.8)
		local flap = gust * (1 + 0.25 * sin(t * 31))
		v.add("SailA", 0, 0, 0.2 * flap)
		v.add("SailB", 0, 0, 0.26 * flap)
		v.add("SailC", 0, 0, 0.3 * flap)
		v.add("Tail", 0, -0.35 * gust, 0)
		local strain = hill(t, 1.2, 1.9, 2.4, 2.7)
		v.man.at += V3(0.03 * strain * sin(t * 46), 0, 0)
		v.body += V3(0.02 * strain * sin(t * 46 + 1), 0, 0)
		if c.man and math.abs(gust) > 0.25 and (c.mark.wind or 0) < t then -- снег летит по ветру
			c.mark.wind = t + 0.04
			local s = if gust > 0 then 1 else -1
			local at = c.base * CF(s * 13, 1 + 8 * (t * 13.7 % 1), 14 * (t * 7.9 % 1) - 8)
			Fx.burst(CFrame.lookAt(at.Position, at.Position + c.base:VectorToWorldSpace(V3(-s, 0, 0))) * CFrame.Angles(-pi / 2, 0, 0), 2, { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("DDEBFF"), size = 0.55, life = 0.7, speed = 34, gravity = 1, spread = 6 })
		end
		v.add("Head", 0.05 * hill(t, 4.2, 4.3, 5, 5.2) * sin(t * 26), 0, 0) -- принюхивается к упавшему
	end,
	cues = {
		{ 0.62, function() Sound.voice("crystal_dimetrodon", "puff", nil, 0.6) end }, { 1.1, function(c: Cuddle.Scene) Kit.snow(c, -2, -2, 6, 1, 8) Sound.play("snow_kick", 1, 0.3) end }, { 1.5, function(c: Cuddle.Scene) Kit.snow(c, -5, 0, 7, 1, 8) Sound.play("snow_kick", 1.1, 0.3) end }, { 1.9, function(c: Cuddle.Scene) Kit.snow(c, -6, 0, 9, 1.2, 9) Sound.play("bo_push", 1.2, 0.4) end },
		{ 3.12, function() Sound.voice("crystal_dimetrodon", "puff", nil, 0.5) end }, { 3.56, function(c: Cuddle.Scene) Kit.snow(c, -3.2, 0, 18, 1.7, 14) Sound.play("snow_hit", 1, 0.5) end }, { 4.25, function() Sound.voice("crystal_dimetrodon", "puff", nil, 0.25) end },
	},
}
for _, k in { { 0, 0 }, { 0.6, 0 } } do
	table.insert(WIND.body, { k[1], k[2], 0, 0 })
end
for _, k in X do
	table.insert(WIND.body, { k[1], k[2], if k[1] > 3 and k[1] < 3.3 then -0.4 else -0.12, 0 })
	if k[1] > 0.95 and k[1] < 3.2 then
		table.insert(WIND.man.at, { k[1] + 0.02, k[2] - ARM - 0.1, if k[1] > 2 then -0.35 else -0.2, 0 })
	end
end
for _, k in { { 3.24, -1.9 - ARM + 0.2, -0.35 }, { 3.42, -1.9 - ARM + 1.1, -0.1 }, { 3.58, -1.9 - ARM + 1.7, -1.68, true }, { 5, -1.9 - ARM + 1.7, -1.66 } } :: { any } do
	table.insert(WIND.man.at, { k[1], k[2], k[3], 0, snap = k[4] } :: any)
end
return { STOVE, WIND }
