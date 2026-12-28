--!strict
-- Олень-дух. Недоверчивый: на шаг отскакивает, на взгляд замирает. Игрок застыл на одной ноге, шлёпнулся и закрыл глаза ладонями, и тогда олень подошёл сам.
-- Главный миг: лоб ко лбу, и на рогах разом распускаются цветы. Потом оба скачут от радости.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Fx = require(script.Parent.Parent.Fx)
local Puppet = require(script.Parent.Parent.Puppet)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF = Vector3.new, CFrame.new
local sin, pi, abs, max = math.sin, math.pi, math.abs, math.max
local hill, ease = Cuddle.hill, Cuddle.ease

local OF: Cuddle.Species = {
	soft = {
		EarL = { V3(-1.3, 0.1, 0), 3.4, 0.4, 40, 0.4 }, EarR = { V3(1.3, 0.1, 0), 3.2, 0.4, 40, 0.4 },
		Tail2 = { V3(0, -1.6, 1.4), 2.0, 0.4, 24, 0.5 }, Tail3 = { V3(0, -2.6, 1.6), 1.7, 0.5, 20, 0.6 }, TailBL2 = { V3(-0.3, -1.9, 0.6), 2.1, 0.4, 24, 0.5 }, TailBR2 = { V3(0.3, -1.9, 0.6), 2.0, 0.4, 24, 0.5 },
		TailBL3 = { V3(-0.3, -3, 1.2), 1.8, 0.5, 20, 0.6 }, TailBR3 = { V3(0.3, -3, 1.2), 1.7, 0.5, 20, 0.6 },
	},
	legs = { "LegFL", "LegFR", "LegBL", "LegBR" }, toe = 0.8, paw = 0.35, hull = {},
	poles = { LegFL = V3(-0.1, 0, 1), LegFR = V3(0.1, 0, 1), LegBL = V3(-0.1, 0, -1), LegBR = V3(0.1, 0, -1) },
	spine = { "Chest", "Neck", "Neck2", "Head" },
}
local function snow(c: Cuddle.Scene, x: number, z: number, count: number, size: number, speed: number)
	Fx.burst(c.base * CF(x, 0.4, z), count, { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("DDF6F0"), size = size, life = 0.7, speed = speed, smoke = true, gravity = 18, spread = 75 })
end
-- Лепестки с обоих рогов.
local function bloom(c: Cuddle.Scene, count: number, speed: number)
	for _, s in { -1, 1 } do
		Fx.burst(CF(Cuddle.on(c, if s < 0 then "HornL" else "HornR", V3(3.6 * s, 14, -2.4))), count, { color = Color3.fromHex("FFB3DC"), color2 = Color3.fromHex("FFF3B0"), size = 0.95, life = 2.1, speed = speed, gravity = 6, spread = 180, glow = 0.7 })
	end
end

-- Шея: { Chest, Neck, Neck2, Head }.
local REST, ALERT, FACE, SNIFF = { 0, 0, 0, 0 }, { 0.02, 0.34, 0.14, -0.18 }, { -0.15, -1.15, -0.75, 1.35 }, { -0.1, -0.95, -0.6, 1.3 }
local WARY = { -0.02, -0.55, -0.4, 0.85 }
local function neck(list: { any }): { [string]: { Cuddle.Key } }
	local out: { [string]: { Cuddle.Key } } = {}
	for i, name in { "Chest", "Neck", "Neck2", "Head" } do
		local keys: { Cuddle.Key } = {}
		for _, k in list do
			local more: Vector3 = if k[3] and i == 4 then k[3] else Vector3.zero
			table.insert(keys, { if k[1] > 0 then k[1] + 0.03 * (i - 1) else 0, k[2][i] + more.X, more.Y, more.Z, snap = k.snap } :: any)
		end
		out[name] = keys
	end
	return out
end
-- Стойка из четырёх ног: ставит шаг каждой, по диагонали.
local TUCK = V3(1.0, 3.6, 0)
type Legs = { [string]: { Cuddle.Key } }
local function step(legs: Legs, t: number, x: number, z: number, yaw: number, high: number?)
	for name, late in { LegFL = 0, LegBR = 0.05, LegFR = 0.22, LegBL = 0.27 } :: { [string]: number } do
		table.insert(legs[name], { t + late, "s", x, z, yaw, lift = high or 0.7 })
	end
end
local function leap(legs: Legs, t0: number, t1: number, z0: number, x: number, z: number, yaw: number) -- прыжок со всех четырёх
	for name, keys in legs do
		local s, fore = if string.sub(name, -1) == "L" then -1 else 1, string.sub(name, 4, 4) == "F"
		local late = (if s > 0 then 0.02 else 0) + (if fore then 0 else 0.04)
		local d = t1 - t0
		table.insert(keys, { t0 + late, "s", keys[#keys][3] or 0, keys[#keys][4] or z0, keys[#keys][5] or 0 } :: any)
		table.insert(keys, { t0 + 0.38 * d + late, "Body", 1.0 * s, if fore then 3.3 else 3.0, if fore then -2.0 else 2.6, pitch = -0.7 })
		table.insert(keys, { t0 + 0.62 * d + late, "Body", 1.0 * s, if fore then 2.1 else 2.2, if fore then -1.8 else 2.4, pitch = -0.3 })
		table.insert(keys, { t1 + late, "s", x, z, yaw })
	end
end
local function legs(): Legs
	return { LegFL = { { 0, "s", 0, 0, 0 } }, LegFR = { { 0, "s", 0, 0, 0 } }, LegBL = { { 0, "s", 0, 0, 0 } }, LegBR = { { 0, "s", 0, 0, 0 } } }
end

local AWAY, NEAR, SIT = 3, -3.2, -10.4 -- куда отпрыгнул, куда подошёл, где сидит игрок
local FEET = legs()
for _, keys in FEET do
	keys[1].hold = 0.96
end
leap(FEET, 0.98, 1.46, 0, 0, AWAY, 0)
for name, keys in FEET do
	table.insert(keys, if name == "LegFR" then { 1.86, "Chest", 1.1, 2.0, -1.9, pitch = -0.7 } else { 1.9, "s", 0, AWAY, 0 }) -- бьёт копытом: «не подходи»
	table.insert(keys, { 2.04, "s", 0, AWAY, 0 })
	table.insert(keys, { 2.98, "s", 0, AWAY, 0 })
end
local WALK = { { 3.2, 1.6 }, { 3.72, 0.4 }, { 4.12, -1.0 }, { 4.52, -2.2 }, { 4.9, NEAR } } -- подходит: шаг, замер, ещё шаг
for i, w in WALK do
	step(FEET, w[1], 0, w[2], 0, if i == 1 then 0.9 else 0.6)
end
for _, keys in FEET do
	table.insert(keys, { 7.24, "s", 0, NEAR, 0 })
end
leap(FEET, 7.3, 7.68, NEAR, 2.0, NEAR + 1.2, 0.35)
leap(FEET, 7.82, 8.2, NEAR, -2.0, NEAR + 1.2, -0.35)
leap(FEET, 8.34, 8.92, NEAR, 0, NEAR + 1.4, 2 * pi)

local bones = neck({
	{ 0, REST }, { 0.5, REST, V3(0.1, 0.1, 0) }, { 0.8, ALERT }, { 0.98, ALERT, V3(0.05, 0, 0) }, { 1.2, WARY }, { 1.5, ALERT, V3(-0.1, 0, 0) }, { 1.86, ALERT, V3(-0.2, 0, 0.12) }, { 2.06, ALERT, V3(-0.3, 0, 0) }, { 2.4, ALERT, V3(-0.05, 0, -0.15) }, { 2.6, ALERT, V3(0.05, 0, 0.1) }, { 2.95, WARY, V3(0, 0, 0.25) },
	{ 3.3, WARY, V3(0, 0, 0.1) }, { 3.5, ALERT, V3(-0.1, 0, 0) }, { 3.66, ALERT, V3(-0.1, 0, 0.1) }, { 4.1, WARY }, { 4.6, SNIFF, V3(0, 0, 0.1) }, { 5.0, SNIFF, V3(0.1, 0, 0) }, { 5.3, SNIFF, V3(0.15, 0, 0.08) }, { 5.62, FACE }, { 6.5, FACE, V3(0, 0, 0.05) }, { 6.8, FACE, V3(0.08, 0, -0.1) }, { 7.1, WARY }, { 7.28, SNIFF },
	{ 7.45, ALERT }, { 7.7, WARY, V3(0, 0, 0.2) }, { 7.95, ALERT }, { 8.22, WARY, V3(0, 0, -0.2) }, { 8.34, SNIFF }, { 8.6, ALERT, V3(0.1, 0, 0) }, { 8.94, WARY }, { 9.2, WARY, V3(0, 0.1, 0.25) }, { 10, WARY, V3(0, 0.1, 0.15) },
})
for side, s in { L = -1, R = 1 } :: { [string]: number } do -- уши выдают всё: вверх, назад, по очереди к игроку
	local o = if s > 0 then 0.05 else 0
	bones[`Ear{side}`] = { { 0, 0 }, { 0.7, 0, 0.3 * s, 0.4 * s }, { 0.95, 0.3, 0.7 * s, -0.5 * s }, { 1.5 + o, 0, 0.3 * s, 0.5 * s }, { 2.1 + 6 * o, 0, -0.5 * s, 0.1 * s }, { 2.5, 0, 0.4 * s, 0.5 * s }, { 3.0 + 4 * o, 0, -0.4 * s, 0 }, { 3.5, 0, 0.4 * s, 0.5 * s }, { 4.4 + 4 * o, 0, -0.3 * s, 0 }, { 5.5, 0.1, 0.1 * s, -0.4 * s }, { 6.8, 0.1, 0.1 * s, -0.4 * s }, { 7.3, 0, 0.3 * s, 0.4 * s }, { 8.4, 0.2, 0.6 * s, -0.4 * s }, { 8.95, 0, 0.2 * s, 0.4 * s }, { 10, 0, 0, 0.2 * s } }
end
bones.Tail = { { 0, 0 }, { 0.95, -0.5 }, { 1.2, 0.3 }, { 1.5, -0.3 }, { 2.4, 0 }, { 5.6, 0 }, { 7.2, -0.3 }, { 7.45, 0.3 }, { 7.72, -0.35 }, { 7.95, 0.3 }, { 8.24, -0.35 }, { 8.6, 0.4 }, { 8.95, -0.4 }, { 9.4, -0.1 }, { 10, -0.1 } }

local FLY = { { 2.5, 3.4, 12, -6 }, { 3.05, 1.6, 7.4, -9.2 }, { 3.35, 0.4, 5.3, SIT }, { 3.55, 0.3, 5.1, SIT + 0.6 }, { 3.95, -1.8, 4.6, SIT + 1.6 }, { 4.4, -0.4, 5.4, -8.6 }, { 4.8, 0, 5.2, -8.4 }, { 5.2, 1.4, 9, -6 } }
local WAY: Cuddle.Way = {
	id = "spirit_stag", long = 9.95, of = OF, spot = V3(0, -17, 0), quick = { { 0.95, 1.6 }, { 7.2, 9.1 } },
	warp = { { 0, 0 }, { 1.4, 1.4 }, { 2.65, 2.7 }, { 4.0, 4.7 }, { 4.9, 5.6 }, { 5.65, 6.1 }, { 5.9, 6.35 }, { 9.5, 9.95 } },
	body = {
		{ 0, 0, -0.1, 0 }, { 0.7, 0, -0.16, 0 }, { 0.96, 0, -0.7, 0.3 }, { 1.2, 0, 2.2, 1.7 }, { 1.48, 0, -0.1, AWAY, snap = true } :: any, { 1.6, 0, -0.75, AWAY + 0.1 }, { 1.85, 0, -0.1, AWAY + 0.1 }, { 2.4, 0, -0.1, AWAY }, { 2.55, 0, -0.25, AWAY + 0.3 }, { 2.95, 0, -0.15, AWAY - 0.1 },
		{ 3.4, 0, -0.2, 1.6 }, { 3.66, 0, -0.12, 1.4 }, { 4.1, 0, -0.2, 0.1 }, { 4.6, 0, -0.25, -1.8 }, { 5.1, 0, -0.3, NEAR }, { 5.6, 0, -0.35, NEAR - 0.1 }, { 6.6, 0, -0.35, NEAR - 0.1 }, { 7.0, 0, -0.1, NEAR + 0.1 }, { 7.28, 0, -0.75, NEAR + 0.2 },
		{ 7.5, 1.0, 1.9, NEAR + 0.8 }, { 7.7, 2.0, -0.2, NEAR + 1.2, snap = true } :: any, { 7.8, 2.0, -0.75, NEAR + 1.2 }, { 8.02, 0, 1.9, NEAR + 1.2 }, { 8.22, -2.0, -0.2, NEAR + 1.2, snap = true } :: any, { 8.33, -2.0, -0.85, NEAR + 1.2 }, { 8.64, -1.0, 2.9, NEAR + 1.4 }, { 8.94, 0, -0.2, NEAR + 1.4, snap = true } :: any, { 9.08, 0, -0.5, NEAR + 1.4 }, { 9.3, 0, -0.1, NEAR + 1.4 }, { 10, 0, -0.1, NEAR + 1.4 },
	},
	turn = {
		{ 0, 0 }, { 0.96, 0.05 }, { 1.12, 0.22 }, { 1.4, -0.08 }, { 1.6, -0.04 }, { 1.9, 0.02 }, { 2.55, 0.04 }, { 5.6, -0.03 }, { 6.6, -0.03 }, { 7.28, -0.05 }, { 7.42, 0.2, 0.2, 0.1 }, { 7.62, -0.12, 0.35, -0.05 }, { 7.82, -0.04, 0.3, 0 }, { 7.95, 0.2, 0, -0.1 }, { 8.16, -0.12, -0.35, 0.05 }, { 8.34, -0.05, -0.3, 0 },
		{ 8.48, 0.22, 0.9, 0.1 }, { 8.76, -0.05, 5.75, 0.05 }, { 8.88, -0.06, 2 * pi, 0 }, { 10, 0, 2 * pi, 0 },
	},
	bones = bones, feet = FEET,
	eyes = { { 0, 0 }, { 2.2, 0 }, { 2.22, 1 }, { 2.3, 1 }, { 2.32, 0 }, { 5.55, 0 }, { 5.7, 1 }, { 6.55, 1 }, { 6.7, 0 }, { 9.3, 0 }, { 9.33, 1 }, { 9.7, 1 }, { 9.73, 0 } },
	man = {
		at = {
			{ 0, 0, -0.03, -17 }, { 0.92, 0, -0.06, -11.6 }, { 1.1, 0, -0.05, -11.2 }, { 1.9, 0, -0.04, -11.2 }, { 2.2, 0.1, -0.06, -11.0 }, { 2.34, 0.25, -0.3, -10.7 }, { 2.54, 0.1, -1.6, -10.3, snap = true } :: any, { 2.66, 0, -1.66, SIT }, { 6.55, 0, -1.66, SIT }, { 6.8, 0, -1.0, SIT - 0.4 }, { 7.05, 0, -0.2, SIT - 0.9 }, { 7.36, 0, -0.45, SIT - 1.2 },
			{ 7.56, 0.8, 1.3, SIT - 1.2 }, { 7.76, 1.6, -0.35, SIT - 1.2, snap = true } :: any, { 7.88, 1.6, -0.45, SIT - 1.2 }, { 8.08, 0, 1.3, SIT - 1.2 }, { 8.28, -1.6, -0.35, SIT - 1.2, snap = true } :: any, { 8.42, -1.6, -0.55, SIT - 1.2 }, { 8.7, -0.8, 1.9, SIT - 1.2 }, { 9.0, 0, -0.4, SIT - 1.2, snap = true } :: any, { 9.2, 0, -0.05, SIT - 1.2 }, { 10, 0, -0.03, SIT - 1.2 },
		},
		turn = { { 0, -0.18, pi, 0 }, { 0.92, -0.08, pi, 0 }, { 1.12, 0.12, pi, 0 }, { 1.5, 0, pi, 0.1 }, { 1.8, 0, pi, -0.12 }, { 2.1, 0.05, pi, 0.16 }, { 2.34, 0.15, pi, -0.1 }, { 2.56, 0.1, pi, 0 }, { 5.4, 0.02, pi, 0 }, { 5.7, -0.08, pi, 0 }, { 6.5, -0.08, pi, 0 }, { 6.85, -0.15, pi, 0 }, { 7.1, 0, pi, 0 }, { 7.56, 0.05, pi, -0.1 }, { 7.8, -0.05, pi, 0 }, { 8.08, 0.05, pi, 0.1 }, { 8.42, -0.05, pi, 0 }, { 8.52, 0, pi + 0.8, 0 }, { 8.86, 0, 3 * pi - 0.9, 0 }, { 9.0, 0, 3 * pi, 0 }, { 10, 0, 3 * pi, 0 } },
		chest = { { 0, -0.05 }, { 0.92, -0.1 }, { 1.12, 0.12 }, { 1.5, 0, 0.15 }, { 1.8, 0, -0.15 }, { 2.1, 0.1, 0.2 }, { 2.56, -0.2 }, { 2.8, 0 }, { 5.4, 0 }, { 5.7, -0.08 }, { 6.5, -0.08 }, { 7.0, 0 }, { 7.36, -0.1 }, { 7.56, 0.15 }, { 7.8, -0.1 }, { 8.08, 0.15 }, { 8.42, -0.12 }, { 8.7, 0.15 }, { 9.02, -0.15 }, { 9.3, 0.05 }, { 10, 0.05 } },
		nod = { { 0, 0 }, { 1.12, 0.1 }, { 2.56, -0.2 }, { 2.8, -0.05 }, { 3.2, 0.15 }, { 3.35, 0.4 }, { 3.55, 0.3, 0, 0.2 }, { 3.95, 0, 0, -0.2 }, { 4.4, 0 }, { 5.2, 0 }, { 5.7, -0.12 }, { 6.5, -0.12 }, { 7.0, 0.2 }, { 8.3, 0.2 }, { 9.02, -0.1 }, { 9.3, 0.2 }, { 10, 0.2, 0, 0.12 } },
		gaze = { { 0, "Head", 0, 9.4, -4, hold = 10 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.35 }, { 0.8, "r", 0.1, 0.1, -1.5 }, { 1.0, "r", 0.1, 0.15, -1.55 }, { 1.16, "r", 1.3, 0.5, -0.3 }, { 1.5, "r", 1.3, 0.9, 0 }, { 1.85, "r", 1.3, 0.1, 0 }, { 2.1, "r", 1.2, 0.9, 0.1 }, { 2.36, "r", 1.1, 1.1, -0.4 }, { 2.56, "r", 1.0, -0.8, 0.3 },
			{ 2.92, "h", -0.36, 0.02, -0.72, n = V3(0, 0, -1), hold = 0.5 }, { 3.6, "h", -0.66, -0.3, -0.74, n = V3(0, 0, -1) }, { 3.85, "r", -0.45, -0.55, -1.0, hold = 1.3 }, { 5.55, "r", 0.25, -0.5, -1.2 },
			{ 5.85, "Head", -0.75, 9.83, -4.0, n = V3(-0.8, -0.4, -0.4), up = 0.05, pole = V3(1, -0.5, 0), hold = 0.75 }, { 6.9, "r", 0.5, -0.2, -1.0 }, { 7.3, "r", 0.5, -1.2, 0.4 }, { 7.56, "r", 0.9, 1.3, -0.3 }, { 7.82, "r", 0.6, -0.9, 0.2 }, { 8.08, "r", 0.9, 1.3, -0.3 }, { 8.4, "r", 0.6, -1.1, 0.3 }, { 8.7, "r", 1.2, 1.1, -0.1 }, { 9.02, "r", 1.1, 0.2, -0.4 }, { 9.3, "r", 0.7, 1.35, -0.3 }, { 10, "r", 0.7, 1.35, -0.3 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.4 }, { 1.0, "l", 0.3, -1.6, 0.4 }, { 1.18, "l", 1.3, 0.5, -0.3 }, { 1.5, "l", 1.3, 0.1, 0 }, { 1.85, "l", 1.3, 0.9, 0 }, { 2.1, "l", 1.2, 0.0, 0.1 }, { 2.38, "l", 1.1, 1.1, -0.4 }, { 2.58, "l", 1.0, -0.8, 0.3 },
			{ 2.95, "h", 0.36, 0.02, -0.72, n = V3(0, 0, -1), hold = 0.8 }, { 3.98, "l", -0.42, -0.7, -1.05, hold = 1.2 }, { 5.58, "l", 0.25, -0.5, -1.2 },
			{ 5.88, "Head", 0.75, 9.83, -4.0, n = V3(0.8, -0.4, -0.4), up = 0.05, pole = V3(-1, -0.5, 0), hold = 0.72 }, { 6.92, "l", 0.5, -0.2, -1.0 }, { 7.3, "l", 0.5, -1.2, 0.4 }, { 7.58, "l", 0.9, 1.3, -0.3 }, { 7.84, "l", 0.6, -0.9, 0.2 }, { 8.1, "l", 0.9, 1.3, -0.3 }, { 8.42, "l", 0.6, -1.1, 0.3 }, { 8.72, "l", 1.2, 1.1, -0.1 }, { 9.04, "l", 1.1, 0.2, -0.4 }, { 9.32, "l", 0.7, 1.35, -0.3 }, { 10, "l", 0.7, 1.35, -0.3 },
		},
		seat = { { 2.36, 0 }, { 2.56, 1 }, { 6.55, 1 }, { 6.95, 0 } }, air = { { 7.42, 7.78, 0 }, { 7.9, 8.3, 0 }, { 8.45, 9.02, 0 } },
	},
	cam = {
		{ 0, -17.78, 6.38, -14.47, -0.35, 7.75, -7.34, 58.38 }, { 0.95, -21.16, 6.77, -8.49, 0.53, 8.32, -3.91, 58.02 }, { 1.5, -19.22, 8.36, -8.41, -0.87, 8.02, -3.55, 57.97 }, { 2.6, -22.5, 5.26, -6.5, 0.11, 8.09, -8.52, 61.61 }, { 3.55, -24.33, 4.29, -6.47, 0.07, 7.08, -7.57, 62 }, { 4.6, -18.51, 3.92, -4.74, 0.37, 7.16, -8.02, 51.91 }, { 5.3, -14.56, 4.52, -3.01, -1.08, 7.28, -6.61, 62 }, { 5.75, -14.44, 4.05, -6.32, -0.23, 6.92, -6.76, 62 }, { 6.6, -19.7, 6.2, -6.42, 1.29, 8.72, -10.06, 56.01 }, { 7.3, -23.4, 7.46, -10.09, 1.03, 9.1, -6.66, 55.68 }, { 8.3, -22.54, 8.26, -15.03, -1.36, 9.23, -6.64, 56.6 }, { 9, -19.63, 6.56, -12.07, -2.23, 8.36, -8.93, 56.86 }, { 9.7, -19.13, 10.83, -10.94, 0.21, 7.29, -7.11, 62 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		-- Светлячок с рога: сел игроку на макушку, облетел ладони и увёл оленя за собой.
		if t > 2.5 and t < 5.2 and (c.mark.fly or 0) < t then
			c.mark.fly = t + 0.05
			local x, y, z = Puppet.at(FLY, t)
			local wob = V3(0.35 * sin(t * 7), 0.25 * sin(t * 9 + 1), 0.3 * sin(t * 5.3))
			Fx.burst(c.base * CF(V3(x, y, z) + wob), 1, { color = Color3.fromHex("F6FF7A"), color2 = Color3.fromHex("9BFFB0"), size = 1.5, life = 0.4, speed = 0.4, gravity = 0, spread = 180, glow = 1 })
		end
		-- Замер на одной ноге и качается.
		local freeze = hill(t, 1.0, 1.15, 2.2, 2.4)
		v.feet.RF = V3(0.1, 1.5 + 0.15 * sin(t * 11), 0.7) * freeze
		v.man.at += V3(0.1 * freeze * sin(t * 9), 0, 0)
		-- Дрожит от любопытства, водит носом.
		local sniff = hill(t, 4.7, 4.9, 5.3, 5.45)
		v.add("Head", 0.05 * sniff * sin(t * 27), 0.06 * sniff * sin(t * 11), 0)
		-- Под ладонями сидит не камнем: дышит, раскачивается, ждёт.
		local wait = hill(t, 2.75, 2.95, 4.8, 5)
		v.man.turn += V3(0.05 * sin(t * 3.4), 0, 0.05 * sin(t * 2.3)) * wait
		v.man.chest += V3(0.05 * sin(t * 6.8), 0, 0) * wait
		-- Щекотно: игрок под ладонями хихикает.
		local giggle = hill(t, 4.9, 5.05, 5.4, 5.6)
		v.man.at += V3(0, 0.04 * giggle * sin(t * 38), 0)
		-- Лоб ко лбу: дышат вместе, трутся.
		local calm = hill(t, 5.7, 5.9, 6.4, 6.6)
		local rub = 0.09 * calm * sin((t - 5.7) * 8)
		v.add("Head", 0, rub, 0.8 * rub)
		v.man.nod += V3(0, -rub, -rub)
		v.add("Tail", 0, 0.12 * sin(t * 2.1) + 0.3 * hill(t, 6, 6.3, 9.6, 10) * sin(t * 9), 0)
	end,
	cues = {
		{ 0.98, function(c: Cuddle.Scene) snow(c, 0, 0.5, 10, 1.5, 14) Sound.play("jump", 1.3, 0.5) end }, { 1.48, function(c: Cuddle.Scene) snow(c, 0, AWAY, 12, 1.7, 14) Sound.play("land", 1.0, 0.5) end },
		{ 1.62, function() Sound.voice("spirit_stag", "puff", nil, 0.25) end }, { 2.05, function(c: Cuddle.Scene) snow(c, 1.1, AWAY - 1.6, 6, 1.1, 9) Sound.play("land", 1.3, 0.35) end },
		{ 2.55, function(c: Cuddle.Scene) snow(c, 0, SIT, 14, 1.7, 15) Sound.play("land", 1.0, 0.5) end },
		{ 3.26, function() Sound.play("step", 0.8, 0.3) end }, { 3.8, function() Sound.play("step", 0.8, 0.25) end }, { 4.2, function() Sound.play("step", 0.8, 0.25) end }, { 4.6, function() Sound.play("step", 0.8, 0.25) end },
		{ 5.0, function() Sound.voice("spirit_stag", "puff", nil, 0.25) end },
		{ 5.7, function(c: Cuddle.Scene) bloom(c, 30, 13) Sound.play("bong", 1.9, 0.4) end }, { 5.95, function(c: Cuddle.Scene) bloom(c, 22, 9) Sound.play("bong", 2.2, 0.35) end }, { 6.25, function(c: Cuddle.Scene) bloom(c, 14, 6) Sound.play("bong", 2.6, 0.3) end },
		{ 7.32, function(c: Cuddle.Scene) snow(c, 0, NEAR, 9, 1.5, 13) Sound.play("jump", 1.2, 0.45) end }, { 7.7, function(c: Cuddle.Scene) snow(c, 2, NEAR + 1, 10, 1.6, 14) Sound.play("land", 1.0, 0.4) end },
		{ 8.22, function(c: Cuddle.Scene) snow(c, -2, NEAR + 1, 10, 1.6, 14) Sound.play("land", 1.05, 0.4) end }, { 8.6, function(c: Cuddle.Scene) bloom(c, 12, 14) Sound.play("bong", 2.0, 0.35) end },
		{ 8.95, function(c: Cuddle.Scene) snow(c, 0, NEAR + 1.4, 16, 1.9, 17) Fx.shake(0.3) Sound.play("land", 0.9, 0.55) end },
	},
}
local kit: any = WAY
kit.kit = { neck = neck, step = step, leap = leap, legs = legs, snow = snow, bloom = bloom, REST = REST, ALERT = ALERT, FACE = FACE, SNIFF = SNIFF, WARY = WARY }
return WAY
