--!strict
-- Сладкий морской конёк. Кавалер старой школы: поклонился, подал копытце и повёл гостя в вальсе.
-- Главный миг: закрутил гостя под копытцем и уронил на руку, нос к носу у самого снега.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local hill, ease = Cuddle.hill, Cuddle.ease

local OF: Cuddle.Species = {
	soft = { Mane = { V3(0, 8.6, 0.8), 2, 0.25, 16, 0.4 }, Tail5 = { V3(0, 5.4, 5.6), 2.6, 0.3, 12, 0.45 } },
	legs = {}, toe = 0, paw = 0, hull = {}, poles = {}, spine = { "Chest", "Neck", "Neck2", "Head" },
}
local PINK, MINT, WHITE = Color3.fromHex("FF9AD5"), Color3.fromHex("8CF5E0"), Color3.new(1, 1, 1)
type Bones = { [string]: { Cuddle.Key } }
-- Позы ножек: три звена от плеча, найдены решателем под гостя обычного роста.
local OFFER, SIDE, HIGH, HOLD = { { 0.08, -0.02, 0.29 }, { 1.08, -0.01, 0.06 }, { 0.62, 0, 0 } }, { { -0.16, 0.81, 0.68 }, { 0.96, -0.11, 0.34 }, { 1.09, -0.07, 0.1 } }, { { 0.58, 0.2, 0.64 }, { 0.74, -0.13, 0.51 }, { 1.12, -0.12, 0.18 } }, { { 0.54, 0.98, 0.5 }, { 0.9, -0.1, 0.34 }, { 0.96, -0.07, 0.11 } }
local BACK, AWAY, UNDER = { { -0.13, -0.66, -0.56 }, { 0.32, 0.11, -0.49 }, { 0.38, 0.13, -0.22 } }, { { 0.09, -1.0, -0.47 }, { 0.44, 0.18, -0.42 }, { 1.3, 0.13, -0.1 } }, { { 0.62, -0.7, -0.44 }, { 0.2, 0.19, -0.56 }, { 0.51, 0.18, -0.3 } }
local PALM = { { 0.56, 0.78, 0.17 }, { -0.15, -0.08, 0.27 }, { 0.32, -0.06, 0.19 } } -- вальс: копытце в ладонь
local OVER = {} -- то же для правой ножки
for i, p in PALM do
	OVER[i] = { p[1], -p[2], -p[3] }
end
local REST = { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }
local TUCK = { { 0.25, 0, 0 }, { -0.5, 0, 0 }, { 0.5, 0, 0 } }
local function leg(bones: Bones, side: string, list: { any })
	for i = 1, 3 do
		local keys: { any } = bones[`LegF{side}{i}`] or {}
		for _, k in list do
			local p = k[2][i]
			table.insert(keys, { if k[1] > 0 then k[1] + 0.04 * (i - 1) else 0, p[1], p[2], p[3] })
		end
		bones[`LegF{side}{i}`] = keys
	end
end
-- Крылья: open в стороны и вверх, beat взмах. Хвост: curl подобрал, wag машет.
local function wings(v: any, open: number, fold: number)
	for side, s in { L = -1, R = 1 } :: { [string]: number } do
		v.add(`Wing{side}1`, 0, s * fold, s * open)
		v.add(`Wing{side}2`, 0, 0.6 * s * fold, 0.6 * s * open)
	end
end
local function tail(v: any, t: number, wag: number, beat: number, curl: number)
	for i, name in { "Tail", "Tail2", "Tail3", "Tail4", "Tail5" } do
		v.add(name, curl * 0.12 + 0.05 * sin(t * 2.2 - 0.5 * i), wag * (0.4 + 0.2 * i) * sin(t * beat - 0.55 * i), 0)
	end
end
local function ears(v: any, x: number, out: number)
	v.add("EarL", x, 0, out)
	v.add("EarR", x, 0, -out)
end
local function dust(c: Cuddle.Scene, at: Vector3, count: number, speed: number)
	Fx.burst(CF(at), count, { color = PINK, color2 = MINT, size = 0.6, life = 0.9, speed = speed, spread = 180, gravity = 4, glow = 1 })
end

local BOW, TAKE, GO, TWIRL, DIP, NOSE, UPP, HUG = 1.0, 1.75, 2.2, 4.75, 6.05, 6.75, 7.35, 8.2
local MID = V3(0, 0, -2.3) -- вокруг чего кружит пара
local ROOT = V3(0, 0, 0.38)
local FAR = 3.2
local function spin(t: number): number
	local u = math.clamp((t - GO) / (TWIRL - GO), 0, 1)
	return 2 * pi * (0.55 * u + 0.45 * u * u * (3 - 2 * u))
end
local bones: Bones = {
	Chest = { { 0, 0 }, { BOW - 0.2, 0.08 }, { BOW + 0.3, -0.32 }, { TAKE, -0.2 }, { GO, 0 }, { TWIRL, 0.05 }, { DIP, 0 }, { DIP + 0.3, -0.25 }, { UPP, -0.25 }, { UPP + 0.35, 0 }, { 12, 0 } },
	Neck = { { 0, 0 }, { BOW - 0.2, 0.15 }, { BOW + 0.3, -0.8 }, { TAKE - 0.1, -0.45 }, { GO, 0.12 }, { TWIRL, 0.1 }, { TWIRL + 0.3, -0.1 }, { DIP, 0 }, { DIP + 0.35, -0.06 }, { NOSE, -0.14 }, { NOSE + 0.15, -0.2 }, { NOSE + 0.3, -0.1 }, { UPP, -0.1 }, { UPP + 0.3, 0.1 }, { HUG, -0.88, -0.41 }, { 12, -0.88, -0.41 } },
	Neck2 = { { 0, 0 }, { BOW + 0.3, 0.1 }, { TAKE - 0.1, 0 }, { GO, -0.15 }, { TWIRL, -0.12 }, { TWIRL + 0.3, -0.2 }, { DIP + 0.35, 0 }, { NOSE, 0.04 }, { UPP, 0.04 }, { UPP + 0.3, -0.1 }, { HUG, 0.55, -0.49, -0.9 }, { 12, 0.55, -0.49, -0.9 } },
	Head = { { 0, 0 }, { BOW - 0.2, 0.1 }, { BOW + 0.3, 0.45 }, { TAKE, 0.2 }, { GO, -0.12 }, { TWIRL + 0.2, -0.3 }, { DIP, -0.1 }, { DIP + 0.35, 0.05 }, { NOSE, 0.11 }, { UPP, 0.11 }, { UPP + 0.3, 0 }, { HUG, -0.4, 0.08 }, { 8.9, -0.4, 0.08, 0.1 }, { 9.5, -0.4, 0.08, -0.1 }, { 12, -0.4, 0.08 } },
}
leg(bones, "L", { { 0, REST }, { BOW, TUCK }, { BOW + 0.35, OFFER }, { TAKE + 0.1, OFFER }, { GO, PALM }, { TWIRL - 0.05, PALM }, { TWIRL + 0.2, HIGH }, { DIP - 0.12, HIGH }, { DIP + 0.28, HOLD }, { UPP, HOLD }, { UPP + 0.35, OFFER }, { HUG, SIDE }, { 12, SIDE } })
leg(bones, "R", { { 0, REST }, { BOW, TUCK }, { TAKE + 0.1, TUCK }, { GO, OVER }, { TWIRL - 0.05, OVER }, { TWIRL + 0.22, AWAY }, { DIP - 0.15, AWAY }, { DIP + 0.2, UNDER }, { UPP, UNDER }, { UPP + 0.35, AWAY }, { HUG, AWAY }, { 12, AWAY } })
-- Дорожка гостя: шаги вальса идут по кругу, поэтому стопы знают, куда ступить.
local path: { any } = { { 0, -0.5, -0.03, -16 }, { 0.95, 0, -0.06, -8 }, { TAKE - 0.3, 0, -0.06, -7.9 }, { TAKE + 0.05, 0, -0.06, -6.5 } }
local look: { any } = { { 0, -0.13, pi, 0 }, { 0.95, 0, pi - 0.35, 0 }, { BOW + 0.2, -0.1, pi - 0.35, 0 }, { BOW + 0.45, -0.35, pi - 0.35, 0 }, { TAKE - 0.1, -0.1, pi - 0.3, 0 } }
for i = 0, 16 do
	local t = GO + (TWIRL - GO) * i / 16
	local w = spin(t)
	local p = MID + A(0, w, 0) * V3(0, 0, -FAR)
	table.insert(path, { t, p.X, -0.06, p.Z })
	table.insert(look, { t, 0, pi + w, 0 })
end
for _, k in { { TWIRL + 0.3, 0.02, -4.9 }, { DIP - 0.05, 0, -4.95 }, { DIP + 0.3, -1.05, -4.7 }, { UPP - 0.05, -1.05, -4.7 }, { UPP + 0.2, -0.3, -5.2 }, { UPP + 0.4, -0.06, -5.3 }, { HUG, -0.06, -5.05 }, { 12, -0.06, -5.05 } } do
	table.insert(path, { k[1], if k[1] > DIP and k[1] < UPP then -0.35 else 0, k[2], k[3] })
end
for _, k in { { DIP - 0.08, 0, 0 }, { DIP + 0.3, 0.95, 0 }, { UPP - 0.05, 0.95, 0 }, { UPP + 0.35, 0, 0 }, { HUG, 0, -0.1 }, { 12, 0, -0.15 } } do
	table.insert(look, { k[1], k[2], 3 * pi + k[3], 0 })
end
local HOOF = V3(-1.18, 2.35, -2.95)
local WAY: Cuddle.Way = {
	id = "candy_hippocampus", long = 10.1, of = OF, spot = V3(-0.5, -16, 0), quick = { { TWIRL, DIP + 0.35 } }, show = { 8.8, 11 },
	leave = { { 0.7, GO, nil :: any, GO }, { GO, UPP, nil :: any, UPP }, { UPP, 10.1, nil :: any, 10.1 } },
	body = { { 0, 0, 0.3, 0 }, { BOW, 0, 0.45, 0.2 }, { BOW + 0.3, 0, 0.2, 0 }, { GO, 0, 0.3, 0 }, { TWIRL, 0, 0.3, 0 }, { TWIRL + 0.3, 0, 0.6, 0.1 }, { DIP, 0, 0.5, 0 }, { DIP + 0.32, 0, -0.5, -0.6 }, { UPP, 0, -0.5, -0.6 }, { UPP + 0.35, 0, 0.3, 0 }, { HUG, 0, -0.35, 0 }, { 12, 0, -0.35, 0 } },
	turn = { { 0, 0 }, { BOW, 0.1 }, { BOW + 0.3, -0.1 }, { GO, 0 }, { TWIRL, 0 }, { DIP, 0.05 }, { DIP + 0.32, -0.3 }, { UPP, -0.3 }, { UPP + 0.35, 0 }, { 12, 0 } },
	bones = bones, feet = {},
	man = {
		at = path, turn = look,
		chest = { { 0, -0.05 }, { BOW + 0.2, -0.1 }, { BOW + 0.45, -0.4 }, { TAKE, 0 }, { GO, 0.08 }, { DIP, 0.1 }, { DIP + 0.32, 0.28 }, { UPP, 0.28 }, { UPP + 0.35, 0 }, { HUG, 0 }, { 12, 0 } },
		nod = { { 0, 0.2 }, { BOW + 0.2, 0 }, { BOW + 0.45, -0.3 }, { TAKE, 0.2 }, { GO, 0.15 }, { TWIRL, 0.15 }, { DIP, 0.1 }, { DIP + 0.32, 0.1 }, { NOSE, 0.05 }, { UPP + 0.3, 0.2 }, { HUG, 0.05, 0, -0.12 }, { 12, 0.05, 0, -0.18 } },
		gaze = { { 0, "Head", 0, 7.4, -2.6, hold = 1.0 }, { BOW + 0.4, "w", 0, 1.4, -4, hold = 0.2 }, { TAKE, "Head", 0, 7.4, -2.6, hold = 2.7 }, { DIP + 0.25, "Head", 0, 7.4, -3, hold = 1.2 }, { HUG, "w", -9, 4.8, -9, hold = 3 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { BOW + 0.2, "r", 0.3, -1.2, -0.9 }, { BOW + 0.45, "r", -0.5, -0.4, -0.85 }, { TAKE - 0.15, "r", 0.2, -0.1, -1.3 }, { TAKE + 0.05, "LegFL3", HOOF.X, HOOF.Y, HOOF.Z, n = V3(-0.95, 0, 0.3), up = 0.05, hold = GO - TAKE - 0.2 }, { GO + 0.05, "LegFL3", -0.95, 1.66, -3.1, n = V3(0, -1, 0), up = 0.05, hold = TWIRL - GO - 0.1 }, { TWIRL + 0.15, "LegFL3", HOOF.X, HOOF.Y, HOOF.Z, n = V3(-0.95, 0, 0.3), up = 0.05, hold = UPP + 0.05 - TWIRL }, { UPP + 0.5, "r", 0.9, 0.1, -0.7 }, { HUG, "Neck", -0.74, 6.0, -1.3, n = V3(-0.97, 0.2, 0), up = 0.05, hold = 0.4 }, { 8.95, "Neck", -0.68, 5.75, -1.5, n = V3(-0.97, 0.2, 0), up = 0.05 }, { 9.3, "Neck", -0.74, 6.05, -1.25, n = V3(-0.97, 0.2, 0), up = 0.05 }, { 9.65, "Neck", -0.68, 5.75, -1.5, n = V3(-0.97, 0.2, 0), up = 0.05 }, { 12, "Neck", -0.74, 6.0, -1.3, n = V3(-0.97, 0.2, 0), up = 0.05 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { BOW + 0.2, "l", 0.5, -1.1, -0.2 }, { BOW + 0.45, "l", 0.7, -0.9, 0.7 }, { TAKE, "l", 0.7, -1.0, 0 }, { GO + 0.05, "LegFR3", 0.95, 1.66, -3.1, n = V3(0, -1, 0), up = 0.05, hold = TWIRL - GO - 0.1 }, { TWIRL + 0.2, "l", 0.1, -1.0, -0.6 }, { DIP - 0.25, "l", 0.1, -1.0, -0.6 }, { DIP - 0.02, "l", 0.7, -1.2, 0.7 }, { DIP + 0.3, "l", 1.35, 0.7, 0.7, hold = 0.9 }, { UPP + 0.4, "l", 0.8, 0, -0.9 }, { HUG + 0.05, "Neck", 0.74, 6.0, -1.3, n = V3(0.97, 0.2, 0), up = 0.05, hold = 4 },
		},
		air = { { TWIRL + 0.16, DIP - 0.1, 0 } },
	},
	cam = {
		{ 0, -15.98, 5.61, -9.07, 0.65, 5, -4.79, 56.22 }, { 1.2, -10.38, 5.93, -4.85, -0.13, 4.73, -3.97, 56.53 }, { TAKE, -10.63, 6.34, -3.62, -0.71, 4.68, -3.65, 62 }, { GO + 0.4, -13.04, 8.51, 0.7, -0.08, 4.88, -2.56, 57.64 }, { 3.7, -11.5, 13, -2.2, 0.7, 6.3, -1.1, 55 }, { TWIRL, -11.6, 11.22, -7.47, 1.44, 3.77, -2.96, 55.52 }, { 5.55, -11.45, 9.84, -7.1, 0.72, 4.72, -2.72, 53.06 }, { DIP + 0.3, -11.35, 9.54, -7.02, -0.2, 6.15, -3.6, 57.63 }, { UPP, -10.24, 10.18, -7.24, -0.26, 5.57, -3.67, 52.74 }, { HUG, -6.94, 7.98, -9.14, 0.67, 4.27, -3.38, 60.21 }, { 9.15, -4.52, 7.45, -13.13, 0.26, 5.06, -3.6, 52.87 }, { 10.1, -8.83, 6.25, -8.79, 0.18, 4.85, -3.46, 58.66 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local waltz = hill(t, GO - 0.1, GO + 0.3, TWIRL - 0.3, TWIRL)
		-- Раз, два, три: на «раз» пара проседает, на «два, три» тянется вверх.
		local beat = (t - GO) * 2 * pi / 0.85
		local rise = waltz * (0.16 - 0.24 * cos(beat))
		local w = spin(t)
		local turn = A(0, w, 0)
		if t > GO and t < TWIRL then
			v.body += MID + turn * (ROOT - MID) - ROOT + V3(0, rise, 0)
			v.man.at += V3(0, 0.35 * rise - 0.05, 0)
		end
		v.turn += V3(0, w, 0.07 * waltz * sin(beat * 0.5))
		v.man.turn += V3(0, 0, -0.07 * waltz * sin(beat * 0.5))
		if t >= TWIRL then
			v.turn -= V3(0, 2 * pi, 0)
			-- Два оборота под копытцем.
			v.man.turn += V3(0, 4 * pi * ease((t - TWIRL - 0.12) / (DIP - 0.12 - TWIRL)) - (if t > DIP then 4 * pi else 0), 0)
		end
		local fly = hill(t, TWIRL, TWIRL + 0.2, DIP, DIP + 0.2)
		local swoon = hill(t, NOSE - 0.1, NOSE, UPP - 0.1, UPP + 0.1)
		local cosy = hill(t, HUG - 0.3, HUG, 11, 12)
		v.body += V3(0, 0.1 * sin(t * 2.3) * (1 - waltz), 0)
		wings(v, 0.12 * sin(t * 6.5) + 0.35 * waltz * (0.5 + 0.5 * sin(beat)) + 0.5 * fly + 0.12 * swoon * sin(t * 26), 0.35 * cosy)
		tail(v, t, 0.1 + 0.12 * waltz + 0.1 * cosy, 3.2 + 2 * waltz, 0.8 * fly - 1.5 * cosy)
		ears(v, 0.12 * sin(t * 3.1) - 0.5 * hill(t, BOW + 0.1, BOW + 0.3, TAKE - 0.2, TAKE), 0.25 * swoon)
		v.add("Neck", 0, 0, 0.1 * waltz * sin(beat * 0.5 - 0.6))
		v.add("Head", 0, 0, 0.12 * waltz * sin(beat * 0.5 - 1))
		v.man.nod += V3(0, 0, 0.12 * waltz * sin(beat * 0.5 - 0.8))
		if waltz + fly > 0.5 and (c.mark.d or 0) < t then
			c.mark.d = t + 0.07
			dust(c, Cuddle.on(c, "Tail5", V3(0, 4.6, 6)), 1, 3)
		end
	end,
	after = function(c: Cuddle.Scene, v: any, t: number)
		local k = hill(t, TWIRL + 0.12, TWIRL + 0.26, DIP - 0.2, DIP - 0.02)
		if k > 0 then -- пируэт на одной ноге
			v.hang = { k = k, L = V3(-0.18, -2.1, 0.05), R = V3(0.55, -1.35, -0.35) }
		end
	end,
	cues = {
		{ BOW + 0.25, function() Sound.voice("candy_hippocampus", "soft", nil, 0.35) end }, { TAKE + 0.05, function() Sound.play("step", 1.9, 0.35) end }, { GO, function() Sound.play("near", 1.6, 0.4) end }, { GO + 0.85, function() Sound.play("near", 2, 0.35) end }, { GO + 1.7, function() Sound.play("near", 2.4, 0.35) end },
		{ TWIRL + 0.12, function(c: Cuddle.Scene) dust(c, (c.base * CF(0, 6, -4)).Position, 10, 9) Sound.play("bo_fly", 1.7, 0.45) end }, { TWIRL + 0.7, function() Sound.play("bo_fly", 2, 0.4) end },
		{ DIP + 0.22, function(c: Cuddle.Scene) Kit.snow(c, 0, -5, 10, 1.2, 9) Sound.play("bo_fall", 1.5, 0.4) end }, { NOSE + 0.15, function(c: Cuddle.Scene) dust(c, Cuddle.on(c, "Head", V3(0, 6.8, -4)), 12, 7) Sound.play("near", 2.7, 0.45) end },
		{ UPP + 0.1, function() Sound.play("bo_fly", 1.4, 0.35) end }, { HUG + 0.1, function() Sound.voice("candy_hippocampus", "soft", nil, 0.35) end },
	},
}
local kit: any = WAY
kit.kit = { leg = leg, wings = wings, tail = tail, ears = ears, dust = dust, PINK = PINK, MINT = MINT, REST = REST, TUCK = TUCK, OFFER = OFFER, SIDE = SIDE, AWAY = AWAY, HIGH = HIGH, WHITE = WHITE }
return WAY
