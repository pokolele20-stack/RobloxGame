--!strict
-- Короткие встречи с левиафаном: привет величиной с бурю и качели на плавнике.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local FULL: any = require(script.Parent.Leviathan)
local kit = FULL.kit

local V3 = Vector3.new
local sin, pi = math.sin, math.pi
local hill, ease = Cuddle.hill, Cuddle.ease
local OF: Cuddle.Species = FULL.of
local fin, swim, stars = kit.fin, kit.swim, kit.stars
local REST, WAVE, HIGH, TOUCH = kit.REST, kit.WAVE, kit.HIGH, kit.TOUCH
local WHITE, FROST = Color3.new(1, 1, 1), Color3.fromHex("DDEBFF")
local TIP = V3(-11.6, 14.6, -0.2) -- кончик левого плавника

-- Привет. Гость помахал, кит помахал в ответ, и гостя сдуло. Второй раз кит здоровается самым кончиком плавника, не дыша.
local HI, BACK, GUST, UP2, CARE, TAP = 0.95, 1.75, 2.3, 3.4, 3.7, 4.65
local Z = -13.4
local wave: any = {
	Head = { { 0, 0 }, { HI, -0.05, 0, 0.08 }, { BACK, 0.05, 0, -0.08 }, { GUST + 0.1, 0, 0.12, 0 }, { 3.0, -0.12, 0.05, 0.1 }, { CARE, -0.12, 0.1, 0.1 }, { TAP, -0.1, 0.12, 0.08 }, { 7, -0.1, 0.08, 0.05 } },
	Jaw = { { 0, 0 }, { GUST + 0.5, 0 }, { GUST + 0.7, -0.25 }, { UP2, -0.1 }, { CARE, 0 }, { TAP, 0 }, { TAP + 0.2, -0.15 }, { 7, -0.1 } },
}
fin(wave, "L", { { 0, REST }, { HI + 0.2, REST }, { BACK, HIGH }, { GUST - 0.05, HIGH }, { GUST + 0.18, WAVE }, { 2.85, WAVE }, { UP2, REST }, { CARE, REST }, { TAP - 0.1, TOUCH }, { 7, TOUCH } })
fin(wave, "R", { { 0, REST }, { 7, REST } })
local HELLO: Cuddle.Way = {
	id = "astral_leviathan", long = 5.9, come = 0.8, of = OF, spot = V3(-0.5, -20, 0), quick = { { GUST, GUST + 0.8 } }, leave = { { 0.8, 5.9, nil :: any, 5.9 } }, show = { 5.6, 7 },
	body = { { 0, 0, 0, 0.5 }, { HI, 0, -0.4, 0.3 }, { BACK, 0, -0.2, 0.6 }, { GUST + 0.15, 0, -0.9, 0 }, { UP2, 0, -0.8, 0 }, { CARE, 0, -0.9, -0.2 }, { TAP, 0, -1, 0 }, { 7, 0, -1, 0 } },
	turn = { { 0, -0.1 }, { HI, -0.22 }, { BACK, -0.12, 0, -0.18 }, { GUST + 0.15, -0.25, 0, 0.14 }, { UP2, -0.32, 0, 0 }, { TAP, -0.3 }, { 7, -0.3 } },
	bones = wave, feet = {},
	man = {
		at = { { 0, -0.5, -0.03, -20 }, { HI - 0.1, -0.8, -0.06, Z }, { GUST + 0.1, -0.8, -0.06, Z }, { GUST + 0.3, -0.6, 1.3, Z - 1.6 }, { GUST + 0.62, -0.3, -1.55, Z - 3.6 }, { 3.25, -0.3, -1.55, Z - 3.6 }, { 3.55, -0.3, -0.1, Z - 3.4 }, { CARE + 0.1, -0.3, -0.06, Z - 3.2 }, { TAP - 0.15, -0.95, -0.06, -12.25 }, { 7, -0.95, -0.06, -12.25 } },
		turn = { { 0, -0.13, pi, 0 }, { HI, 0.05, pi - 0.25, 0 }, { BACK, 0.05, pi - 0.25, 0 }, { GUST + 0.12, 0.3, pi - 0.2, 0 }, { GUST + 0.34, 0.9, pi - 0.2, 0.3 }, { GUST + 0.62, 0.25, pi - 0.3, 0 }, { 3.2, 0.1, pi - 0.3, 0 }, { 3.55, -0.1, pi - 0.4, 0 }, { CARE + 0.2, 0, pi - 0.4, 0 }, { TAP, 0, pi - 0.45, 0 }, { 7, 0, pi - 0.5, 0 } },
		chest = { { 0, -0.05 }, { HI, 0.1 }, { GUST + 0.12, 0.25 }, { GUST + 0.62, -0.2 }, { 3.2, 0 }, { 4, -0.08 }, { TAP, 0.05, -0.2 }, { 7, 0.05, -0.1 } },
		nod = { { 0, 0.3 }, { HI, 0.35, 0, 0.12 }, { BACK, 0.45, 0, -0.1 }, { GUST + 0.1, 0.5 }, { GUST + 0.62, -0.3 }, { 2.98, 0, 0.5, 0.1 }, { 3.12, 0, -0.5, -0.1 }, { 3.3, 0.2 }, { TAP, 0.1 }, { 5.1, 0.25, 0, 0.12 }, { 7, 0.2, 0, -0.1 } },
		gaze = { { 0, "Head", 0, 12, -10, hold = 2.2 }, { CARE, "Head", 0, 12, -10, hold = 0.2 }, { 4.2, "FinAL2", TIP.X, TIP.Y, TIP.Z, hold = 0.6 }, { 5.2, "w", -10, 5, -21, hold = 2 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { HI, "r", 0.75, 1.3, -0.3 }, { HI + 0.18, "r", 1.2, 1.05, -0.2 }, { HI + 0.36, "r", 0.6, 1.4, -0.3 }, { HI + 0.54, "r", 1.2, 1.05, -0.2 }, { BACK, "r", 0.7, 1.35, -0.3 }, { GUST + 0.05, "r", 0.9, 1.2, -0.3 }, { GUST + 0.25, "r", 1.3, 1.0, 0.3 }, { GUST + 0.62, "r", 1.0, -0.9, 0.6 }, { 3.25, "r", 0.9, -1.0, 0.4 }, { 3.7, "r", 0.6, -1.2, -0.4 },
			{ 4.3, "r", 0.3, 0.2, -1.1 }, { TAP, "FinAL2", TIP.X, TIP.Y, TIP.Z, n = V3(-0.6, 0.6, -0.4), up = 0.05, hold = 0.3 }, { 5.2, "r", 0.9, 1.1, -0.4 }, { 7, "r", 0.9, 1.1, -0.4 },
		},
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { BACK, "l", 0.5, -1.7, -0.2 }, { GUST + 0.05, "l", 0.8, 0.6, -0.6 }, { GUST + 0.25, "l", 1.3, 0.9, 0.3 }, { GUST + 0.62, "l", 1.0, -0.9, 0.6 }, { 3.25, "l", 0.9, -1.0, 0.4 }, { 3.7, "l", 0.6, -1.2, -0.3 }, { TAP, "l", 0.6, -1.4, 0.1 }, { 5.25, "l", 0.8, 0.2, -0.5 }, { 7, "l", 0.8, 0.2, -0.5 } },
		air = { { GUST + 0.13, GUST + 0.6, 0 } },
	},
	cam = {
		{ 0, -16.72, 8.79, -18.69, -0.59, 3.71, -6.38, 60.19 }, { HI, -12.99, 10.82, -13.65, 0.8, 5.84, -8.33, 60.19 }, { 1.62, -15.96, 8.93, -10.83, 1.3, 6.33, -5.95, 55.21 }, { GUST, -15.52, 7.66, -11.23, 0.71, 5.36, -8.25, 55.12 }, { 2.95, -13.11, 6.59, -14.63, -0.24, 5.7, -11.35, 62 }, { 3.8, -12.36, 5.81, -14.01, -1.48, 5.69, -11.14, 61.96 }, { TAP, -11.5, 6.44, -19.45, -1.47, 4.7, -10.02, 55.52 }, { 5.28, -11.1, 8.57, -18.28, -0.67, 5.07, -8.25, 53.92 }, { 5.9, -10.94, 7.51, -19.99, 0.75, 4.88, -11.19, 59.48 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local care = hill(t, CARE + 0.2, CARE + 0.6, TAP + 0.1, TAP + 0.4) -- не дышит
		swim(v, t, 1 - 0.7 * care, if t > BACK - 0.3 then 0 else 1)
		v.add("FinAL2", 0, 0, 0.02 * care * sin(t * 24))
		local storm = hill(t, GUST + 0.08, GUST + 0.16, 2.6, 2.8)
		if storm > 0.3 and (c.mark.w or 0) < t then
			c.mark.w = t + 0.03
			local at = c.base * V3(-5 + 6 * (c.mark.i or 0), 2.5, -8)
			c.mark.i = ((c.mark.i or 0) + 0.37) % 1
			Fx.burst(CFrame.lookAt(at, at + c.base:VectorToWorldSpace(V3(0.15, 0.02, -1))) * CFrame.Angles(-pi / 2, 0, 0), 2, { color = WHITE, color2 = FROST, size = 1.2, life = 0.5, speed = 34, spread = 9, smoke = true, gravity = 4 })
		end
	end,
	cues = {
		{ HI + 0.1, function() Sound.play("bo_fly", 2.4, 0.2) end }, { BACK - 0.2, function() Sound.voice("astral_leviathan", "soft", nil, 0.45) end }, { GUST + 0.06, function(c: Cuddle.Scene) Fx.shake(0.55) Kit.snow(c, -1, Z, 20, 1.6, 18) Sound.play("bo_fly", 0.6, 0.65) end },
		{ GUST + 0.62, function(c: Cuddle.Scene) Kit.snow(c, -0.3, Z - 3.6, 18, 1.6, 13) Sound.play("snow_hit", 0.9, 0.5) end }, { 2.98, function() Sound.play("snow_shake", 1.4, 0.35) end }, { 3.0, function() Sound.play("oops", 0.6, 0.35) end },
		{ TAP, function(c: Cuddle.Scene) stars(Cuddle.on(c, "FinAL2", TIP), 18, 9) Sound.play("near", 2.3, 0.45) end }, { TAP + 0.25, function() Sound.voice("astral_leviathan", "soft", nil, 0.4) end },
	},
}

-- Качели. Плавник лежит у самого снега: садись. Раз, два, на третий раз выше кита и сальто.
local LOWER, SIT, S1, S2, S3, JUMP, LAND = 0.9, 1.25, 1.9, 2.75, 3.6, 3.95, 4.75
local PAD = V3(-8.6, 11.3, -1.6)
local SEAT, SKY = kit.SEAT, kit.SKY
local swing: any = {
	Head = { { 0, 0 }, { LOWER, -0.05, 0.25, 0 }, { SIT, -0.05, 0.3, 0 }, { S1, 0.05, 0.3, 0 }, { 2.3, -0.05, 0.3, 0 }, { S2, 0.08, 0.3, 0 }, { 3.2, -0.05, 0.3, 0 }, { S3, 0.12, 0.3, 0 }, { JUMP + 0.3, 0.15, 0.3, 0 }, { LAND, -0.15, 0.25, 0 }, { 5.2, -0.12, 0.25, 0.1 }, { 7, -0.12, 0.25, -0.05 } },
	Jaw = { { 0, 0 }, { JUMP, 0 }, { JUMP + 0.2, -0.25 }, { LAND + 0.2, -0.05 }, { 7, -0.1 } },
}
local function part(k: number): any -- между снегом и небом
	local out = {}
	for i = 1, 2 do
		out[i] = { SEAT[i][1] + (SKY[i][1] - SEAT[i][1]) * k, SEAT[i][2] + (SKY[i][2] - SEAT[i][2]) * k, SEAT[i][3] + (SKY[i][3] - SEAT[i][3]) * k }
	end
	return out
end
fin(swing, "L", { { 0, REST }, { LOWER - 0.1, SEAT }, { SIT + 0.15, SEAT }, { S1, part(0.42) }, { 2.3, part(0.04) }, { S2, part(0.68) }, { 3.2, part(0.0) }, { S3 + 0.2, SKY }, { JUMP + 0.1, SKY }, { LAND, REST }, { 5.1, HIGH }, { 5.4, REST }, { 5.7, HIGH }, { 7, REST } })
fin(swing, "R", { { 0, REST }, { 7, REST } })
local LX, LZ = -5.6, -13.8
local SWING: Cuddle.Way = {
	id = "astral_leviathan", long = 6, come = 0.8, of = OF, spot = V3(-4, -20, 0), quick = { { SIT, LAND + 0.2 } }, leave = { { 0.8, SIT, nil :: any, SIT }, { SIT, LAND, nil :: any, LAND }, { LAND, 6, nil :: any, 6 } }, show = { 5.6, 7 },
	body = { { 0, 0, 0, 0.5 }, { LOWER, 0, -1, 0 }, { SIT + 0.15, 0, -1.1, 0 }, { S1, 0, -0.6, 0 }, { 2.3, 0, -1.1, 0 }, { S2, 0, -0.4, 0 }, { 3.2, 0, -1.2, 0 }, { S3 + 0.2, 0, 0, 0 }, { LAND, 0, -0.8, 0 }, { 7, 0, -0.8, 0 } },
	turn = { { 0, -0.1 }, { LOWER, -0.08, 0, 0.25 }, { SIT + 0.15, -0.08, 0, 0.28 }, { S1, -0.05, 0, 0.08 }, { 2.3, -0.08, 0, 0.26 }, { S2, -0.05, 0, -0.04 }, { 3.2, -0.08, 0, 0.28 }, { S3 + 0.2, -0.05, 0, -0.18 }, { JUMP + 0.2, -0.05, 0, -0.15 }, { LAND, -0.2, 0, 0.05 }, { 7, -0.2, 0, 0.05 } },
	bones = swing, feet = {},
	man = {
		at = { { 0, -4, -0.03, -20 }, { LOWER - 0.05, -6.2, -0.06, -9.6 }, { SIT - 0.1, -6.2, -0.3, -9.4 }, { SIT + 0.1, -6.2, 0.6, -8 }, { LAND, LX, -0.35, LZ }, { LAND + 0.15, LX, -0.5, LZ }, { 5.2, LX, -0.06, LZ }, { 7, LX, -0.06, LZ } },
		turn = { { 0, -0.13, pi, 0 }, { 0.6, -0.08, pi - 0.1, 0 }, { SIT - 0.25, 0, pi - 0.5, 0 }, { SIT, 0.1, 0.35, 0 }, { S1, 0.1, 0.3, 0 }, { JUMP, 0.05, 0.3, 0 }, { LAND, -0.2, 0.3, 0 }, { LAND + 0.15, -0.3, 0.3, 0 }, { 5.2, 0.05, 0.5, 0 }, { 7, 0, 0.5, 0 } },
		chest = { { 0, -0.05 }, { SIT, -0.1 }, { S1, 0.15 }, { 2.3, -0.2 }, { S2, 0.2 }, { 3.2, -0.25 }, { S3 + 0.1, 0.25 }, { LAND, -0.2 }, { 5.2, 0.12 }, { 7, 0.05 } },
		nod = { { 0, 0.1 }, { SIT, 0 }, { S1, 0.2 }, { 2.3, -0.05 }, { S2, 0.25 }, { 3.2, -0.05 }, { S3, 0.3 }, { LAND, -0.1 }, { 5.2, 0.2 }, { 7, 0.15, 0, 0.12 } },
		gaze = { { 0, "FinAL2", PAD.X, PAD.Y, PAD.Z, hold = 0.9 }, { S1 - 0.1, "w", -12, 6, -22, hold = 1.9 }, { LAND + 0.1, "w", -11, 5, -22, hold = 0.4 }, { 5.45, "Head", -2, 11, -9, hold = 2 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { SIT - 0.1, "r", 0.7, -0.4, -0.7 }, { SIT + 0.15, "r", 0.95, -0.85, -0.5, hold = 1.9 }, { S3 + 0.1, "r", 0.8, 1.2, 0 }, { JUMP, "r", 0.8, 1.3, 0 }, { JUMP + 0.2, "r", 0.2, -1.1, -0.9, hold = 0.3 }, { LAND - 0.08, "r", 1.4, 0.3, 0 }, { LAND + 0.15, "r", 1.2, -0.3, -0.4 }, { 5.1, "r", 0.75, 1.35, 0 }, { 5.3, "r", 0.75, 1.35, 0 }, { 7, "r", 1.2, 0.8, -0.2 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { SIT - 0.1, "l", 0.7, -0.4, -0.7 }, { SIT + 0.15, "l", 0.75, -1.35, 0.1, hold = 1.9 }, { S3 + 0.1, "l", 0.8, 1.2, 0 }, { JUMP, "l", 0.8, 1.3, 0 }, { JUMP + 0.2, "l", 0.2, -1.1, -0.9, hold = 0.3 }, { LAND - 0.08, "l", 1.4, 0.3, 0 }, { LAND + 0.15, "l", 1.2, -0.3, -0.4 }, { 5.1, "l", 0.75, 1.35, 0 }, { 5.3, "l", 0.75, 1.35, 0 }, { 7, "l", 0.8, -0.8, -0.2 },
		},
		air = { { SIT - 0.05, LAND, 0 } },
	},
	cam = {
		{ 0, -22.45, 8.54, -22.32, -3, 7, -6, 62 }, { 0.62, -18.87, 5.98, -20.16, -3.91, 5.55, -6.64, 57.62 }, { SIT, -17.81, 4.83, -19.87, -4.79, 4.67, -5.39, 45.24 }, { 2, -18.35, 5.56, -17.85, -4.35, 4.96, -6.94, 45.99 }, { S2, -17.36, 7, -15.34, -5.03, 5.32, -7.08, 54.19 }, { JUMP, -11.81, 9.04, -19.16, -6.32, 8.85, -7.58, 56.11 }, { LAND, -13.74, 7.64, -24.58, -6.9, 5.31, -8.9, 55.13 }, { 5.38, -16.81, 5.01, -23.92, -4.52, 5.59, -8.78, 50.12 }, { 6, -16.17, 5.03, -22.47, -4.95, 5, -11.78, 58.39 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		swim(v, t, 0.6, 0)
	end,
	after = function(c: Cuddle.Scene, v: any, t: number)
		if not c.man or t < SIT - 0.06 or t > LAND then
			return
		end
		local pad = c.base:PointToObjectSpace(Cuddle.on(c, "FinAL2", PAD)) + V3(-0.15, -0.62, 0)
		local k = ease((t - SIT + 0.06) / 0.2)
		local pump = 0.45 * sin((t - SIT) * 2 * pi / 0.85)
		if t < JUMP then
			v.man.at = (v.man.at :: Vector3):Lerp(pad, k)
			c.mark.from = pad
			v.hang = { k = k, L = V3(-0.45, -1.0 + 0.25 * pump, -1.6 - 0.2 * pump), R = V3(0.45, -0.95 + 0.25 * pump, -1.45 - 0.2 * pump) }
			v.man.turn += V3(0.25 * pump * k, 0, 0.55 * k) -- плавник к боку поднимается
		else
			local u = (t - JUMP) / (LAND - JUMP)
			local from: Vector3 = c.mark.from or pad
			v.man.at = from:Lerp(V3(LX, -0.35, LZ), u) + V3(0, 3.4 * 4 * u * (1 - u), 0)
			local tuck = hill(u, 0.08, 0.25, 0.7, 0.9)
			v.man.turn += V3(-2 * pi * ease((u - 0.08) / 0.8), 0, 0)
			v.hang = { k = 1 - ease((u - 0.92) / 0.08), L = V3(-0.45, -1.95 + 0.95 * tuck, -0.95 * tuck), R = V3(0.45, -1.95 + 0.95 * tuck, -0.95 * tuck) }
		end
	end,
	cues = {
		{ LOWER - 0.1, function(c: Cuddle.Scene) Kit.snow(c, -7, -7, 12, 1.4, 9) Sound.voice("astral_leviathan", "soft", nil, 0.4) end }, { SIT + 0.1, function() Sound.play("splat", 1.3, 0.35) end }, { 1.55, function() Sound.play("bo_fly", 1.0, 0.35) end }, { 2.45, function() Sound.play("bo_fly", 1.15, 0.4) end }, { 3.3, function() Sound.play("bo_fly", 1.3, 0.5) end },
		{ JUMP, function(c: Cuddle.Scene) stars(Cuddle.on(c, "FinAL2", PAD), 18, 13) Sound.play("boing", 1.2, 0.45) end }, { LAND, function(c: Cuddle.Scene) Fx.shake(0.25) Kit.snow(c, LX, LZ, 20, 1.5, 14) Sound.play("snow_hit", 1.1, 0.5) end }, { 5.1, function() Sound.play("win", 1.3, 0.35) end }, { 5.15, function() Sound.voice("astral_leviathan", "soft", nil, 0.35) end },
	},
}
return { HELLO, SWING }
