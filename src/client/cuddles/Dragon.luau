--!strict
-- Кристальный дракон. Сокровище у него одно, и он над ним чахнет. Гость протёр кристалл рукавом до сияния, и дракон понял, какое сокровище настоящее.
-- Главный миг: бочка в небе, гость висит в лапах и раскинул руки.
local Debris = game:GetService("Debris")
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi = math.sin, math.cos, math.pi
local hill, ease = Cuddle.hill, Cuddle.ease

local OF: Cuddle.Species = {
	soft = {}, legs = { "LegBL", "LegBR" }, toe = 1.2, paw = 0.4, hull = {}, poles = { LegBL = V3(0.9, 0, -0.3), LegBR = V3(0.9, 0, -0.3) }, spine = { "Chest", "Neck", "Neck2", "Head", "Spine1", "Spine2", "Spine3", "Spine4", "Spine5", "Spine6", "Spine7" },
}
local ICE, DULL, WHITE = Color3.fromHex("8CF3FF"), Color3.fromHex("7C8A9C"), Color3.new(1, 1, 1)
local GLOW = { Color3.fromHex("8CF3FF"), Color3.fromHex("FF9BE8"), Color3.fromHex("FFE27A") }
type Bones = { [string]: { Cuddle.Key } }
type Pose = { { number } }
local NAMES, PAW = { "Neck", "Neck2", "Head" }, { "LegF1", "LegF2", "LegF3" }
-- Шея: рык у самого снега, взгляд в лапы, нос к груди гостя. Лапы: левая, правая зеркально.
local REST: Pose, HISS: Pose, PEEK: Pose, NUDGE: Pose = { { 0 }, { 0 }, { 0 } }, { { -1.15 }, { -0.15 }, { 1.12 } }, { { -0.25 }, { 0.09 }, { -0.46 } }, { { -0.61 }, { -0.66 }, { 0.97 } }
local PROUD: Pose = { { 0.12 }, { 0.15 }, { 0.2 } }
local GEM: Pose = { { 0.41, -0.47, -0.18 }, { -0.11, 0.17, -0.27 }, { -0.43, -0.10, -0.24 } }
local CARRY: Pose = { { 0.25, -0.14, 0.13 }, { -0.21, 0.25, -0.20 }, { -0.13, 0.23, -0.16 } }
local OPEN: Pose = { { 0.14, 0, -0.56 }, { 0.27, -0.03, -0.34 }, { -0.66, 0.09, -0.58 } }
local UP: Pose = { { 0.58, -0.39, -0.23 }, { 0.01, 0.38, -0.23 }, { -0.26, 0.20, -0.25 } }
local PALM = V3(-0.6, 4.6, -5.2)
local function neck(bones: Bones, list: { any })
	for i, name in NAMES do
		local keys = {}
		for _, k in list do
			local p, a = k[2][i], k[3] or V3(0, 0, 0)
			table.insert(keys, { if k[1] > 0 then k[1] + 0.05 * (3 - i) else 0, p[1] + a.X, (p[2] or 0) + a.Y, (p[3] or 0) + a.Z, snap = k.snap } :: any)
		end
		bones[name] = keys
	end
end
local function paws(bones: Bones, side: string, list: { any })
	local s = if side == "L" then 1 else -1
	for i, name in PAW do
		local keys = {}
		for _, k in list do
			local p = k[2][i]
			table.insert(keys, { if k[1] > 0 then k[1] + 0.03 * (i - 1) else 0, p[1], s * p[2], s * p[3] })
		end
		bones[string.sub(name, 1, 4) .. side .. string.sub(name, 5)] = keys
	end
end
-- Кольца тела переливаются, усы и уши запаздывают. k: размах, w: частота.
local function coil(v: any, t: number, k: number, w: number)
	for i = 2, 9 do
		local p = t * w - 0.62 * i
		v.add(`Spine{i}`, 0.02 * k * sin(p), (0.02 + 0.006 * i) * k * sin(p), 0.02 * k * cos(p))
	end
end
local function whisk(v: any, t: number, k: number, back: number)
	for side, s in { L = 1, R = -1 } :: { [string]: number } do
		v.add(`Whisk{side}1`, 0.1 * k * sin(t * 2.6 + s), s * (0.12 * k * sin(t * 2.1) - 0.5 * back), 0.08 * s * sin(t * 2.6))
		v.add(`Whisk{side}2`, 0.16 * k * sin(t * 2.6 + s - 0.9), s * (0.18 * k * sin(t * 2.1 - 0.9) - 0.5 * back), 0)
		v.add(`Ear{side}`, -0.35 * back, 0, s * (0.08 * sin(t * 3.3 + s) - 0.25 * back))
	end
	v.add("Mane", 0.05 * k * sin(t * 2.6 - 0.6) - 0.12 * back, 0.06 * k * sin(t * 2.1 - 0.6), 0)
end
local function shine(c: Cuddle.Scene, at: Vector3, count: number, speed: number)
	Fx.burst(CF(at), count, { color = GLOW[math.random(1, 3)], color2 = WHITE, size = 0.6, life = 0.7, speed = speed, spread = 180, gravity = 5, glow = 1 })
end
-- Кристалл: гранёный столбик с двумя отростками. lit: насколько сияет.
local function gem(c: Cuddle.Scene, key: string, at: CFrame, size: number, lit: number)
	local g = c.mark[key]
	if not g then
		g = {}
		for i, r in { { 0, 0, 0, 0.62, 1.5, 0, 0 }, { -0.36, -0.28, 0.05, 0.4, 0.95, 0.45, 0 }, { 0.34, -0.32, -0.04, 0.38, 0.85, -0.5, 0.2 } } :: { any } do
			local p = Make.part(V3(r[4], r[5], r[4]), c.base, DULL, Rig.root, Enum.Material.SmoothPlastic)
			Debris:AddItem(p, 14)
			g[i] = { p, r }
		end
		c.mark[key] = g
	end
	for i, s in g do
		local p, r = s[1], s[2]
		p.Size = V3(r[4], r[5], r[4]) * size
		p.CFrame = at * CF(r[1] * size, r[2] * size, r[3] * size) * CFrame.Angles(0, 0, r[6]) * CFrame.Angles(0, pi / 4 + r[7], 0)
		p.Color = DULL:Lerp(GLOW[(i - 1) % 3 + 1], lit)
		p.Material = if lit > 0.6 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Transparency = if size < 0.05 then 1 else 0
	end
end

local HEY, WIPE, WOW, GRAB, FLY, ROLL, DOWN, DROP, GIFT = 1.05, 2.3, 3.45, 3.85, 4.1, 5.15, 7.3, 8.0, 8.5
local Z, LOW = -8.15, -1.3
local bones: Bones = { Jaw = { { 0, 0 }, { HEY - 0.1, 0 }, { HEY, -0.6 }, { HEY + 0.5, -0.45 }, { 1.8, -0.05 }, { WOW - 0.1, -0.1 }, { WOW + 0.1, -0.5 }, { FLY, -0.25 }, { ROLL, -0.15 }, { ROLL + 0.3, -0.5 }, { 6.4, -0.3 }, { DOWN, -0.05 }, { 12, -0.05 } } }
neck(bones, {
	{ 0, PEEK }, { 0.6, PEEK, V3(0, 0, 0.06) }, { HEY - 0.2, PROUD }, { HEY, HISS, snap = true }, { HEY + 0.5, HISS }, { 1.75, PEEK, V3(0.1, 0.12, 0.05) }, { WIPE, PEEK, V3(0.05, 0.1, 0.08) }, { 2.9, PEEK, V3(-0.02, 0, 0) }, { WOW - 0.05, PEEK, V3(-0.04, 0, 0) }, { WOW + 0.18, PROUD },
	{ GRAB, PEEK, V3(0.1, 0, 0) }, { FLY + 0.15, REST, V3(-0.12, 0, 0) }, { DOWN - 0.4, REST, V3(-0.08, 0, 0) }, { DOWN + 0.1, PEEK, V3(0.05, 0, 0) }, { DROP, PEEK, V3(0.06, 0, 0.08) }, { GIFT, NUDGE }, { GIFT + 0.2, NUDGE, V3(-0.05, 0, 0) }, { 9.3, NUDGE, V3(0, 0, 0.05) }, { 9.9, NUDGE, V3(0, 0, -0.05) }, { 12, NUDGE },
})
for _, s in { "L", "R" } do
	paws(bones, s, { { 0, GEM }, { WOW - 0.08, GEM }, { WOW + 0.12, UP }, { GRAB - 0.15, OPEN }, { GRAB + 0.05, CARRY }, { DOWN - 0.32, CARRY }, { DOWN - 0.08, OPEN }, { DROP, OPEN }, { GIFT, OPEN }, { 12, OPEN } })
end
local feet: any = {}
for i, name in { "LegBL", "LegBR" } do
	local z = if i == 1 then 3.4 else 6.9
	feet[name] = { { 0, "s", 0, 0, 0 }, { FLY - 0.1, "s", 0, 0, 0 }, { FLY + 0.12, "Spine7", 1.0, 3.3, z, pitch = -0.7 }, { DOWN - 0.22, "Spine7", 1.0, 3.3, z, pitch = -0.7 }, { DOWN - 0.02, "s", 0, 0, 0 } }
end
local function high(t: number): number -- насколько в небе
	return hill(t, FLY - 0.02, FLY + 0.75, DOWN - 0.8, DOWN)
end
local WAY: Cuddle.Way = {
	id = "crystal_dragon", long = 10.4, of = OF, spot = V3(-0.5, -19, 0), quick = { { HEY - 0.06, HEY + 0.3 }, { GRAB - 0.05, DOWN + 0.15 } }, show = { 9.0, 12 },
	leave = { { 0.7, GRAB - 0.1, nil :: any, GRAB }, { GRAB - 0.1, DOWN, nil :: any, DOWN }, { DOWN, 10.4, nil :: any, 10.4 } },
	body = { { 0, 0, LOW, 0 }, { HEY - 0.2, 0, LOW + 0.5, 0.5 }, { HEY, 0, LOW, -0.5 }, { HEY + 0.5, 0, LOW, -0.5 }, { 1.8, 0, LOW, 0 }, { WOW - 0.05, 0, LOW, 0 }, { WOW + 0.15, 0, -0.2, 0.2 }, { GRAB, 0, LOW, -0.3 }, { FLY - 0.03, 0, LOW - 0.2, -0.1 }, { DOWN, 0, LOW - 0.1, 0 }, { DOWN + 0.2, 0, LOW, 0 }, { GIFT, 0, LOW, 0.5 }, { 12, 0, LOW, 0.5 } },
	turn = { { 0, 0 }, { HEY - 0.2, 0.08 }, { HEY, -0.1 }, { HEY + 0.5, -0.1 }, { 1.8, 0 }, { WOW + 0.15, 0.1 }, { GRAB, -0.08 }, { FLY, 0 }, { FLY + 0.4, 0.3 }, { ROLL, 0.05 }, { 6.4, 0 }, { DOWN - 0.4, 0.18 }, { DOWN + 0.1, 0 }, { 12, 0 } },
	bones = bones, feet = feet,
	man = {
		at = { { 0, -0.5, -0.03, -19 }, { 0.95, 0, -0.06, -11.9 }, { HEY + 0.05, 0, -0.1, -11.9 }, { HEY + 0.3, 0, -0.5, -12.9 }, { 1.7, 0, -0.1, -12.7 }, { WIPE - 0.1, 0, -0.06, Z }, { WOW, 0, -0.06, Z }, { WOW + 0.2, 0, -0.06, Z - 0.3 }, { GRAB, 0, -0.15, Z - 0.2 }, { FLY, 0, -0.1, Z }, { DOWN, 0, -0.1, -9.6 }, { DOWN + 0.3, 0, -0.06, -9.7 }, { DROP, 0, -0.03, -9.9 }, { DROP + 0.12, 0, -0.25, -9.9 }, { DROP + 0.4, 0, -0.06, -10.1 }, { 12, 0, -0.06, -10.4 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.95, 0, pi, 0 }, { HEY + 0.25, 0.35, pi - 0.15, 0 }, { 1.7, 0, pi - 0.2, 0 }, { WIPE, -0.05, pi - 0.3, 0 }, { WOW - 0.1, -0.05, pi - 0.3, 0 }, { WOW + 0.15, 0.1, pi - 0.45, 0 }, { WOW + 0.35, 0, 0.7, 0 }, { GRAB, 0, 0, 0 }, { DOWN, 0, 0, 0 }, { DOWN + 0.3, 0, -0.2, 0 }, { DROP - 0.1, 0, -0.4, 0 }, { GIFT, 0, -0.75, 0 }, { 12, 0, -0.75, 0 } },
		chest = { { 0, -0.05 }, { 0.95, 0.05 }, { HEY + 0.25, 0.25 }, { 1.8, -0.05 }, { WIPE, -0.15 }, { WOW - 0.1, -0.15 }, { WOW + 0.15, 0.2 }, { FLY, 0 }, { DOWN, 0 }, { DROP, 0.2 }, { DROP + 0.12, -0.25 }, { DROP + 0.4, 0 }, { 12, 0 } },
		nod = { { 0, 0.15 }, { 0.95, 0.1 }, { HEY + 0.2, 0.35 }, { 1.8, 0.1 }, { WIPE, -0.25 }, { WOW - 0.1, -0.2 }, { WOW + 0.1, 0.4 }, { FLY, 0.2 }, { ROLL, 0.3 }, { DOWN, 0.1 }, { DROP - 0.2, 0.7 }, { DROP + 0.1, 0 }, { GIFT, 0.1 }, { 9.3, 0.05, 0, 0.15 }, { 12, 0.05, 0, 0.1 } },
		gaze = { { 0, "Head", 0, 10, -9, hold = 1.6 }, { 1.9, "LegFL3", 0, 4.6, -6, hold = 1.4 }, { WOW + 0.1, "w", -8, 7, -16, hold = 0.2 }, { FLY + 0.1, "w", -10, 9, -26, hold = DOWN - FLY - 0.2 }, { DROP - 0.35, "w", -1, 12, -11, hold = 0.2 }, { DROP + 0.1, "w", -2, 3.4, -12, hold = 0.25 }, { GIFT, "Head", 0, 10, -9, hold = 0.35 }, { 9.2, "w", -9, 5, -18, hold = 3 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { HEY + 0.18, "r", 0.7, 0.5, -0.9 }, { 1.5, "r", 0.6, 0.3, -0.9 }, { 2.0, "r", 0.3, -0.2, -1.2 }, { WIPE, "LegFR3", 0.25, 4.8, -5.72, n = V3(-0.1, 0.1, -1), up = 0.06, hold = WOW - WIPE - 0.05 }, { WOW + 0.18, "r", 1.3, 0.7, -0.3 }, { GRAB, "r", 1.3, 0.5, -0.3 },
			{ FLY + 0.3, "r", 1.15, 1.35, -0.4, hold = 0.5 }, { ROLL + 0.1, "r", 1.3, 1.4, -0.2, hold = 1.6 }, { DOWN, "r", 1.2, 0, -0.4 }, { DROP - 0.15, "r", 0.0, 0.75, -1.15 }, { DROP + 0.05, "r", -0.7, -0.35, -1.3, hold = 0.25 }, { GIFT + 0.1, "r", -0.65, -0.45, -1.2, hold = 4 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { HEY + 0.2, "l", 0.7, 0.4, -0.9 }, { 1.5, "l", 0.6, 0.2, -0.9 }, { 2.0, "l", 0.6, -0.5, -0.8 }, { WIPE + 0.05, "LegFL3", -0.34, 4.38, -5.53, n = V3(0.2, 0, -0.9), up = 0.04, hold = WOW - WIPE - 0.1 }, { WOW + 0.2, "l", 1.3, 0.7, -0.3 }, { GRAB, "l", 1.3, 0.5, -0.3 },
			{ FLY + 0.35, "l", 1.15, 1.35, -0.4, hold = 0.45 }, { ROLL + 0.15, "l", 1.3, 1.4, -0.2, hold = 1.5 }, { DOWN, "l", 1.2, 0, -0.4 }, { DROP - 0.15, "l", 0.0, 0.75, -1.15 }, { DROP + 0.05, "l", -0.7, -0.35, -1.3, hold = 0.25 }, { GIFT + 0.1, "Head", 0.4, 9.78, -9.24, n = V3(0.4, 0.3, -0.85), up = 0.05, hold = 0.2 }, { 9.0, "Head", 0.6, 10.1, -9.1, n = V3(0.4, 0.7, -0.6), up = 0.05 }, { 9.4, "Head", 0.4, 9.78, -9.24, n = V3(0.4, 0.3, -0.85), up = 0.05 }, { 9.8, "Head", 0.6, 10.1, -9.1, n = V3(0.4, 0.7, -0.6), up = 0.05 }, { 12, "Head", 0.4, 9.78, -9.24, n = V3(0.4, 0.3, -0.85), up = 0.05 },
		},
		air = { { GRAB + 0.03, DOWN, 0 } },
	},
	cam = {
		{ 0, -17.98, 14.91, -14.64, -0.18, 6.64, -5.24, 62 }, { 1.2, -23.04, 12.07, -6.27, 0.1, 4.85, -8.71, 62 }, { WIPE, -20.5, 5.16, -11.13, -1.23, 5.29, -6.32, 62 }, { WOW - 0.1, -14.68, 2.47, -18.78, 0.28, 6, -4.72, 62 }, { GRAB, -14.51, 6.47, -20.05, -0.24, 7.08, -5.27, 62 }, { 4.9, -9.72, 8.17, -24.76, -0.13, 13.05, -4.43, 56.89 }, { 5.75, -7.19, 9.75, -31.05, -0.01, 16.48, -5.72, 62 }, { 6.6, -9.94, 7.39, -29.53, -0.73, 12.9, -4.49, 62 }, { DOWN, -11.82, 9.57, -21.13, -0.77, 8.38, -5.66, 59.92 }, { GIFT, -11.83, 6.23, -18.6, 0.34, 5.82, -6.79, 62 }, { 9.45, -11.79, 4.79, -18.76, 0, 5.57, -8.7, 62 }, { 10.4, -11.86, 5.07, -20.11, -0.41, 5, -8.81, 59.23 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local up = high(t)
		-- Небо: восьмёрка с креном и бочка.
		local u = math.clamp((t - FLY) / (DOWN - FLY), 0, 1)
		local a = 2 * pi * ease(u)
		v.body += V3(5.5 * sin(a) * up, 10 * up + 1.2 * up * sin(t * 2.2), (2.5 * cos(a) - 2.5) * up)
		v.turn += V3(0, -0.35 * up * cos(a), -0.35 * up * cos(a))
		if t > ROLL and t < ROLL + 0.95 then
			v.turn += V3(0, 0, 2 * pi * ease((t - ROLL) / 0.95))
		end
		v.add("LegFL1", 0, 0.3 * up, 0) -- лапы держат за бока, а не за плечи
		v.add("LegFR1", 0, -0.3 * up, 0)
		local calm = 1 - up
		v.body += V3(0, 0.12 * calm * sin(t * 1.7), 0)
		coil(v, t, 1 + 3.2 * up, 1.7 + 3.4 * up)
		whisk(v, t, 1 + up, 0.7 * up + 0.8 * hill(t, HEY - 0.1, HEY, HEY + 0.4, 1.8) - 0.4 * hill(t, WOW - 0.05, WOW + 0.1, GRAB, FLY))
		-- Рычит, дрожит от злости.
		local growl = hill(t, HEY, HEY + 0.05, HEY + 0.35, HEY + 0.6)
		v.add("Head", 0.03 * growl * sin(t * 47), 0.04 * growl * sin(t * 39), 0)
		-- Трёт ладонью: быстро, всем телом. Дракон следит за рукой.
		local rub = hill(t, WIPE + 0.05, WIPE + 0.15, WOW - 0.15, WOW - 0.05)
		local w = t * 21
		v.hands.R = V3(0.32 * rub * sin(w), 0.22 * rub * cos(w), 0)
		v.man.chest += V3(0, 0.1 * rub * sin(w - 0.4), 0)
		v.man.nod += V3(0, 0, 0.06 * rub * sin(w - 0.8))
		v.add("Head", 0, 0.05 * rub * sin(w - 1), 0)
		if up > 0.2 and (c.mark.s or 0) < t then
			c.mark.s = t + 0.04
			shine(c, Cuddle.on(c, "Spine9", V3(-6.5, 9.5, 8.5)), 1, 4)
			shine(c, Cuddle.on(c, "Spine5", V3(1, 14, 4)), 1, 4)
		end
	end,
	after = function(c: Cuddle.Scene, v: any, t: number)
		local man: any = c.man
		if not man then
			return
		end
		local L, R = Cuddle.on(c, "LegFL3", PALM), Cuddle.on(c, "LegFR3", V3(-PALM.X, PALM.Y, PALM.Z))
		local mid = c.base:PointToObjectSpace((L + R) / 2)
		-- Гость в лапах: грудь между ладонями, ноги болтаются с запаздыванием.
		local k = ease((t - GRAB) / 0.2) * (1 - ease((t - DOWN + 0.28) / 0.32))
		if k > 0 then
			local spin: Vector3 = (v.turn :: Vector3) - V3(0.12, 0, 0)
			local at = mid - CFrame.fromEulerAnglesYXZ(spin.X, spin.Y, spin.Z) * V3(0, -0.4, 0.15) - V3(0, man.stand - 0.09, 0)
			v.man.at = (v.man.at :: Vector3):Lerp(at, k)
			v.man.turn = (v.man.turn :: Vector3):Lerp(spin, k)
			local kick, fan = 0.35 * sin(t * 9), 0.45 * hill(t, ROLL, ROLL + 0.3, ROLL + 0.7, ROLL + 1)
			v.hang = { k = ease((t - FLY) / 0.15) * (1 - ease((t - DOWN + 0.2) / 0.2)), L = V3(-0.45 - fan, -1.9, 0.35 + kick), R = V3(0.45 + fan, -1.9, 0.35 - kick) }
		end
		-- Кристалл: в лапах, в небе рядом с парой, в руках у гостя.
		local lit = ease((t - WIPE) / (WOW - WIPE - 0.1))
		local at: Vector3, spin = mid + V3(0, 0.15, -0.35), 0
		if t > WOW then
			spin = (t - WOW) * 6
			if t < DROP then
				local u = (t - WOW) / (DROP - WOW)
				local from, to = c.mark.fall or mid, V3(-0.7, 3.5, -11)
				at = (from :: Vector3):Lerp(to, ease(u)) + V3(-5.5 * sin(u * pi), (if t < GRAB then 3 else 3 + 12 * high(t)) * sin(u * pi) ^ 0.7, -1.5 * sin(u * pi))
			else
				at, spin = c.base:PointToObjectSpace((man.chest * CF(0, 0, -1.5)).Position), (DROP - WOW) * 6
			end
		else
			c.mark.fall = at
		end
		gem(c, "gem", c.base * CF(at) * CFrame.Angles(0, spin, 0), 1.15, lit)
		if lit > 0.3 and (c.mark.g or 0) < t then
			c.mark.g = t + 0.09
			shine(c, c.base * at, 1, 3 + 5 * lit)
		end
	end,
	cues = {
		{ HEY - 0.04, function(c: Cuddle.Scene) Fx.shake(0.4) Kit.snow(c, 0, -9.6, 20, 1.6, 15) Sound.voice("crystal_dragon", "big", nil, 0.5) end }, { 1.75, function() Sound.voice("crystal_dragon", "call", nil, 0.3) end },
		{ WIPE + 0.1, function() Sound.play("snow_shake", 2, 0.35) end }, { WIPE + 0.6, function() Sound.play("snow_shake", 2.3, 0.35) end },
		{ WOW, function(c: Cuddle.Scene) shine(c, c.base * V3(0, 4, -6.6), 34, 20) Sound.play("glass", 1.5, 0.5) Sound.play("near", 2.2, 0.45) end }, { WOW + 0.15, function() Sound.voice("crystal_dragon", "soft", nil, 0.4) end },
		{ FLY, function(c: Cuddle.Scene) Fx.shake(0.4) Kit.snow(c, 0, -2, 30, 2, 20) Sound.play("bo_fly", 0.9, 0.55) end }, { ROLL, function() Sound.play("bo_fly", 1.4, 0.5) end }, { ROLL + 0.45, function(c: Cuddle.Scene) shine(c, Cuddle.on(c, "Chest", V3(0, 7, -5)), 20, 18) Sound.play("near", 1.7, 0.4) end },
		{ DOWN, function(c: Cuddle.Scene) Fx.shake(0.3) Kit.snow(c, 0, -3, 24, 1.8, 16) Sound.play("land", 0.8, 0.5) end }, { DROP, function(c: Cuddle.Scene) shine(c, c.base * V3(0, 3.4, -11.2), 12, 9) Sound.play("glass", 2, 0.4) end }, { GIFT + 0.1, function() Sound.voice("crystal_dragon", "soft", nil, 0.35) end },
	},
}
local kit: any = WAY
kit.kit = { neck = neck, paws = paws, coil = coil, whisk = whisk, shine = shine, gem = gem, REST = REST, PEEK = PEEK, NUDGE = NUDGE, PROUD = PROUD, HISS = HISS, OPEN = OPEN, GEM = GEM, UP = UP, ICE = ICE, WHITE = WHITE }
return WAY
