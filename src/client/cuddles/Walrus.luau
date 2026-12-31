--!strict
-- Детёныш моржа. Отцовская фуражка съехала на глаза, и он никого не видит: ищет носом, кто пришёл.
-- Игрок приподнял козырёк, секунда тишины, узнал! Дальше радости больше, чем он умеет: плюхнулся, замурлыкал и захлопал ластами так, что гость подлетает на каждом шлепке.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Fx = require(script.Parent.Parent.Fx)
local Beast = require(script.Parent.Parent.Beast)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, max, exp = math.sin, math.cos, math.pi, math.max, math.exp
local hill = Cuddle.hill

local OF: Cuddle.Species = {
	soft = {}, legs = { "LegFL", "LegFR" }, toe = 1.6, paw = 0.62,
	hull = {
		Body = { V3(0, 0.27, 1.6), V3(-2.02, 1.25, 5.3), V3(2.02, 1.25, 5.3), V3(0.81, 1.03, -1), V3(-0.81, 1.03, -1) },
		Chest = { V3(0.27, 0.95, -1.06), V3(0, 1.74, -3.32), V3(-2.1, 2, -2.1), V3(2.1, 2, -2.1) },
	},
	head = { V3(-0.8, 4.05, -7), V3(0.8, 4.05, -7), V3(0, 4.6, -6.5), V3(-0.7, 4.98, -8.3), V3(0.7, 4.98, -8.3) },
	poles = { LegFL = V3(-0.7, 0.2, 0.65), LegFR = V3(0.7, 0.2, 0.65) },
	spine = { "Chest", "Neck", "Head" },
}
local function snow(c: Cuddle.Scene, x: number, z: number, count: number, size: number, speed: number)
	Fx.burst(c.base * CF(x, 0.4, z), count, { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("E3F0FF"), size = size, life = 0.8, speed = speed, smoke = true, gravity = 16, spread = 75 })
end
-- Шлёпнул ластами: снег из-под обеих.
local function slap(c: Cuddle.Scene, power: number)
	for s = -1, 1, 2 do
		snow(c, 4 * s, -3.4, math.floor(9 * power), 1.5 * power, 13)
	end
	Fx.shake(0.22 * power)
	Sound.play("splat", 1.15 - 0.15 * power, 0.5 * power)
	Sound.play("land", 0.9, 0.3 * power)
end
-- Щёки дрожат: k сила, w как часто.
local function cheeks(v: any, t: number, k: number, w: number)
	v.add("PadL", 0.1 * k * sin(t * w), 0, -0.05 * k * sin(t * w + 1))
	v.add("PadR", 0.1 * k * sin(t * w + 0.7), 0, 0.05 * k * sin(t * w + 1.7))
end

-- Грудь, шея, голова.
local REST, MEET, JOY, FLAT, DRUM, HUG = { 0, 0, 0 }, { -0.08, -0.42, 0.02 }, { 0.12, 0.2, 0.1 }, { -0.2, -0.62, 0.4 }, { -0.06, -0.1, 0.2 }, { -0.16, -0.5, 0.26 }
local function neck(list: { any }): { [string]: { Cuddle.Key } }
	local out: { [string]: { Cuddle.Key } } = {}
	for i, name in { "Chest", "Neck", "Head" } do
		local keys: { Cuddle.Key } = {}
		for _, k in list do
			local more: Vector3 = if k[3] and i == 3 then k[3] elseif k[4] and i == 2 then k[4] else Vector3.zero
			table.insert(keys, { if k[1] > 0 then k[1] + 0.045 * (i - 1) else 0, k[2][i] + more.X, more.Y, more.Z, snap = k.snap } :: any)
		end
		out[name] = keys
	end
	return out
end
local DOWN, HITS = 3.98, { 6.95, 7.4, 7.85 }
local bones = neck({
	{ 0, REST, V3(-0.16, 0.1, 0), V3(-0.14, 0, 0) }, { 0.4, REST, V3(-0.18, 0.3, 0.12), V3(-0.16, 0.16, 0) }, { 0.6, REST, V3(-0.16, 0.28, 0.12), V3(-0.16, 0.14, 0) }, { 0.95, REST, V3(-0.18, -0.26, -0.14), V3(-0.16, -0.14, 0) }, { 1.1, REST, V3(-0.18, -0.22, -0.12), V3(-0.14, -0.12, 0) }, { 1.4, REST, V3(0.24, 0, -0.05), V3(0.16, 0, 0) }, { 1.65, REST, V3(0.22, 0, 0.06), V3(0.15, 0, 0) },
	{ 2.05, MEET, V3(-0.12, 0, 0), V3(0.12, 0, 0) }, { 2.25, MEET, V3(-0.12, 0, 0), V3(0.12, 0, 0) }, { 2.5, MEET, V3(-0.1, 0, 0), V3(0.12, 0, 0) }, { 2.78, MEET, V3(0.02, 0, 0.03), V3(0.1, 0, 0) }, { 2.94, MEET, V3(0, 0, 0.16), V3(0.08, 0, 0) },
	{ 3.06, JOY, V3(0.1, 0, 0), snap = true }, { 3.4, JOY, V3(0.08, 0, -0.06) }, { 3.72, JOY, V3(-0.04, 0, 0) }, { DOWN, FLAT, V3(-0.12, 0, 0), snap = true }, { 4.14, FLAT, V3(0.1, 0, 0) }, { 4.34, FLAT }, { 5.0, FLAT, V3(0, 0, 0.14) }, { 5.7, FLAT, V3(0.02, 0, -0.08) }, { 6.25, FLAT },
	{ 6.6, DRUM, V3(0.1, 0, 0) }, { 6.95, DRUM, V3(-0.12, 0, 0) }, { 7.16, DRUM, V3(0.12, 0, 0.08) }, { 7.4, DRUM, V3(-0.12, 0, 0) }, { 7.6, DRUM, V3(0.16, 0, -0.08) }, { 7.85, DRUM, V3(-0.16, 0, 0) }, { 8.1, DRUM, V3(0.2, 0, 0), V3(0.06, 0, 0) },
	{ 8.7, HUG, V3(0.06, 0, 0) }, { 8.9, HUG, V3(-0.05, 0, 0) }, { 9.3, HUG, V3(0, 0, 0.08) }, { 9.5, HUG, V3(-0.04, 0, 0.02) }, { 9.8, HUG, V3(0.05, 0, 0.12) }, { 11, HUG, V3(0.04, 0, 0.1) },
})
bones.Jaw = { { 0, 0 }, { 1.2, 0 }, { 1.4, -0.12 }, { 1.65, 0 }, { 2.7, 0 }, { 2.82, -0.16 }, { 2.96, -0.1 }, { 3.06, -0.62, snap = true } :: any, { 3.36, -0.5 }, { 3.55, -0.1 }, { 3.9, -0.15 }, { 4.02, 0 }, { 6.4, 0 }, { 6.6, -0.35 }, { 6.95, -0.15 }, { 7.15, -0.4 }, { 7.4, -0.15 }, { 7.6, -0.45 }, { 7.85, -0.15 }, { 8.05, -0.5 }, { 8.5, -0.1 }, { 8.8, 0 }, { 9.52, 0 }, { 9.62, -0.2 }, { 9.8, 0 }, { 11, 0 } }
-- Козырёк: на глазах, приподняли, на радостях подпрыгивает, под конец опять съехал.
bones.Cap = { { 0, -0.55 }, { 0.45, -0.53, 0, 0.06 }, { 1.05, -0.55, 0, -0.06 }, { 1.45, -0.48 }, { 1.65, -0.5 }, { 2.05, -0.56 }, { 2.24, -0.53 }, { 2.46, -0.1 }, { 2.64, 0.16 }, { 2.76, 0.06 }, { 2.9, 0.08 }, { 3.06, -0.06 }, { 3.18, 0.16 }, { 3.36, 0 }, { 3.72, 0 }, { 3.98, 0.12 }, { 4.12, -0.16 }, { 4.28, 0.04 }, { 4.5, 0.02 }, { 4.8, 0.16 }, { 6.3, 0.16 }, { 6.6, 0 }, { 6.95, 0 }, { 7.05, 0.12 }, { 7.16, -0.02 }, { 7.4, 0 }, { 7.5, 0.13 }, { 7.62, -0.02 }, { 7.85, 0 }, { 7.97, 0.18 }, { 8.1, -0.06 }, { 8.3, -0.02 }, { 8.9, -0.1 }, { 9.24, -0.14 }, { 9.4, -0.58, snap = true } :: any, { 9.5, -0.5 }, { 9.62, -0.54 }, { 11, -0.54 } }
for _, name in { "Tail", "LegBL1", "LegBR1", "LegBL2", "LegBR2" } do
	bones[name] = { { 0, 0 }, { 11, 0 } }
end

-- Ласты: стоит, лёг, потом вскинул обе и трижды хлопнул по снегу.
local function flipper(s: number): { Cuddle.Key }
	local keys: { any } = { { 0, "s", 0, 0, 0, hold = 2.9 }, { 3.3, "s", 0.25 * s, 0.1, 0, lift = 0.4, hold = 0.4 }, { DOWN, "s", 0.9 * s, -0.7, -0.5 * s, lift = 0.5, snap = true, hold = 2.4 } }
	for i, at in HITS do
		local up = if i == 3 then 0.5 else 0
		table.insert(keys, { at - 0.14, "Chest", 5.0 * s, 4.1 + up, -3.4, pitch = 0.55, roll = 0.5 * s })
		table.insert(keys, { at, "s", 0.9 * s, -0.7, -0.5 * s, snap = true, hold = if i == 3 then 0.65 else 0.05 })
	end
	table.insert(keys, { 8.85, "s", 0.7 * s, -1.4, -0.35 * s, lift = 0.3, hold = 4 })
	return keys
end

local function hand(s: number): { Cuddle.Key } -- s: 1 правая рука игрока, она слева от зверя (-x)
	local k = if s > 0 then "r" else "l"
	local late = if s > 0 then 0 else 0.03
	local keys: { any } = {
		{ 0, k, 0.22, -1.95, -0.12, hold = 0.5 }, { 0.95 + late, k, 0.6, 1.3, -0.5 }, { 1.65, k, 0.6, 1.3, -0.5 }, { 2.0 + late, k, 0.1, 0.9, -1.5 },
		{ 2.26 + late, "Cap", -0.9 * s, 8.95, -7.3, n = V3(0, -0.75, -0.65), up = 0.04, pole = V3(s, -0.7, 0), hold = 0.22 - late },
		{ 2.68, k, 0.35, 1.5, -1.0 }, { 2.92, k, 0.45, 0.7, -0.9 }, { 3.12 + late, k, 1.1, 1.0, 0 }, { 3.4 + late, k, 1.1, 0.4, -0.5 }, { 3.7 + late, k, 0.6, -0.6, -0.8 }, { 4.1 + late, k, 1.1, 0.7, -0.3 }, { 4.35 + late, k, 0.6, -0.8, -0.6 },
	}
	if s > 0 then -- одна ладонь на щеке, другая гладит нос
		table.insert(keys, { 4.8, "Head", -1.45, 6.75, -7.95, n = V3(-0.3, 0.6, -0.74), up = 0.05, pole = V3(1, -0.5, 0.2), hold = 1.45 })
	else
		table.insert(keys, { 4.9, "Head", 0.3, 7.1, -7.45, n = V3(0.1, 0.72, -0.68), up = 0.05, pole = V3(-1, -0.5, 0.2), hold = 1.35 })
	end
	table.insert(keys, { 6.55, k, 0.5, -0.25, -1.2 })
	table.insert(keys, { 6.9, k, 0.6, -0.9, -0.6 })
	for _, r in { { 7.12, 1.1, 0.8, -0.2 }, { 7.36, 0.7, -0.7, -0.6 }, { 7.6, 1.1, 1.0, -0.2 }, { 7.82, 0.7, -0.7, -0.6 }, { 8.1, 0.9, 1.5, -0.2 }, { 8.45, 1.0, 0.2, -0.7 } } do
		table.insert(keys, { r[1] + late * 0.6, k, r[2], r[3], r[4] })
	end
	table.insert(keys, { 8.95 + late, "Head", -1.95 * s, 6.1, -8.1, n = V3(-0.55 * s, 0.1, -0.83), up = 0.05, pole = V3(s, -0.5, 0.2), hold = 3 })
	return keys
end

-- Глаза у него большие, без века закрытый глаз это чёрная дыра. Ключи те же, что гасят блик.
local function lids(v: any, t: number, eyes: { Cuddle.Key })
	local was, k = 0, 0
	for _, key in eyes do
		if key[1] > t then
			break
		end
		if key[2] ~= was then
			k = math.min(1, (t - key[1]) / 0.07)
			was = key[2]
			k = if was > 0.5 then k else 1 - k
		end
	end
	for _, side in { "L", "R" } do
		local r = Beast.lid("walrus_pup", side, k)
		v.add("Lid" .. side, r.X, r.Y, r.Z)
	end
end

local EYES: { Cuddle.Key } = { { 0, 0 }, { 2.78, 1 }, { 2.86, 0 }, { 5.0, 1 }, { 6.36, 0 }, { 9.0, 1 }, { 9.34, 0 } }
for i = #EYES, 2, -1 do -- между ключами не плавно: закрыл, открыл
	table.insert(EYES, i, { EYES[i][1] - 0.02, 1 - EYES[i][2] })
end

local WAY: Cuddle.Way = {
	id = "walrus_pup", long = 10.2, of = OF, spot = V3(0, -16, 0),
	leave = { { DOWN - 0.3, 9.9, nil :: any, 9.9 } }, quick = { { 2.95, 4.2 }, { 6.6, 8.2 } },
	body = {
		{ 0, 0, 0, 0 }, { 1.5, 0, 0.05, 0.05 }, { 2.05, 0, -0.05, -0.15 }, { 2.92, 0, -0.05, -0.15 }, { 3.08, 0, 0.28, 0.1 }, { 3.4, 0, 0.05, 0.05 }, { 3.74, 0, 0.3, 0.25 }, { DOWN, 0, 0, -0.45, snap = true } :: any, { 4.3, 0, 0, -0.4 }, { 6.5, 0, 0, -0.4 }, { 8.2, 0, 0, -0.4 }, { 8.75, 0, 0, -0.8 }, { 11, 0, 0, -0.8 },
	},
	turn = { { 0, 0 }, { 0.45, 0, 0.03, 0.02 }, { 1.05, 0, -0.03, -0.02 }, { 1.55, 0.03 }, { 2.05, -0.03 }, { 2.92, -0.03 }, { 3.08, 0.07 }, { 3.4, 0.02 }, { 3.74, 0.12 }, { DOWN, 0, snap = true } :: any, { 11, 0 } },
	low = { { 0, 0 }, { 3.76, 0 }, { DOWN, 1, snap = true } :: any, { 11, 1 } },
	bones = bones, feet = { LegFL = flipper(-1), LegFR = flipper(1) },
	eyes = EYES,
	man = {
		at = {
			{ 0, 0, -0.03, -16 }, { 0.9, 0, -0.06, -12.6 }, { 1.2, 0, -0.05, -12.4 }, { 1.7, 0, -0.05, -12.4 }, { 2.1, 0, -0.04, -10.8 }, { 2.35, 0, 0, -10.9 }, { 2.52, 0, 0, -11.2 }, { 2.75, 0, 0, -12 }, { 2.95, 0, -0.18, -12.7 }, { 3.15, 0, 0.8, -12.6 }, { 3.38, 0, -0.32, -12.5, snap = true } :: any, { 3.6, 0, -0.06, -12.5 }, { 3.92, 0, -0.1, -12.5 },
			{ 4.12, 0, 0.65, -12.5 }, { 4.3, 0, -0.25, -12.4, snap = true } :: any, { 4.45, 0, -0.08, -12.5 }, { 4.85, 0, -0.08, -11.5 }, { 6.35, 0, -0.08, -11.5 }, { 6.7, 0, -0.08, -12.7 }, { 6.93, 0, -0.16, -12.7 },
			{ 7.14, 0, 0.85, -12.6 }, { 7.34, 0, -0.2, -12.6, snap = true } :: any, { 7.39, 0, -0.24, -12.6 }, { 7.6, 0, 1.15, -12.6 }, { 7.79, 0, -0.2, -12.6, snap = true } :: any, { 7.84, 0, -0.26, -12.6 }, { 8.12, 0, 2.3, -12.6 }, { 8.42, 0, -1.7, -12.4, snap = true } :: any, { 8.6, 0, -1.45, -12.5 }, { 8.9, 0, -1.55, -12.4 }, { 11, 0, -1.55, -12.4 },
		},
		turn = { { 0, -0.14, pi, 0 }, { 0.95, 0, pi, 0 }, { 2.0, -0.05, pi, 0 }, { 2.7, -0.1, pi, 0 }, { 2.95, -0.05, pi, 0 }, { 3.15, 0.35, pi, 0 }, { 3.4, 0.1, pi, 0 }, { 3.7, 0, pi, 0 }, { 4.12, 0.15, pi, 0 }, { 4.35, 0, pi, 0 }, { 4.9, -0.1, pi, 0 }, { 6.35, -0.1, pi, 0 }, { 6.7, 0, pi, 0 }, { 7.85, 0, pi, 0 }, { 8.12, 0.2, pi, 0 }, { 8.45, 0.25, pi, 0 }, { 8.8, 0, pi, 0 }, { 9.2, -0.12, pi, 0 }, { 11, -0.1, pi, 0 } },
		chest = { { 0, -0.05 }, { 0.95, 0.08 }, { 1.7, 0.05 }, { 2.2, 0 }, { 2.6, 0.1 }, { 2.95, 0 }, { 3.15, 0.25 }, { 3.4, -0.2 }, { 3.7, 0.05 }, { 4.12, 0.2 }, { 4.35, -0.2 }, { 4.9, -0.14 }, { 6.35, -0.14 }, { 6.7, 0 }, { 6.94, -0.12 }, { 7.14, 0.15 }, { 7.36, -0.18 }, { 7.6, 0.18 }, { 7.82, -0.18 }, { 8.12, 0.25 }, { 8.44, -0.25 }, { 8.8, 0 }, { 9.15, -0.22 }, { 9.45, -0.15 }, { 11, -0.12 } },
		nod = { { 0, 0 }, { 0.95, 0.2 }, { 1.7, 0.1 }, { 2.2, 0.2 }, { 2.7, 0.05 }, { 2.95, 0.05 }, { 3.15, 0.2 }, { 3.4, 0 }, { 4.12, -0.1 }, { 4.9, 0, 0, 0.12 }, { 5.6, 0, 0, -0.1 }, { 6.35, 0.1 }, { 7.14, 0.1 }, { 8.12, 0.25 }, { 8.45, -0.1 }, { 9.1, 0, 0, 0.16 }, { 9.45, 0.05, 0, 0.05 }, { 9.8, 0.25, 0, 0.1 }, { 11, 0.2, 0, 0.12 } },
		gaze = { { 0, "Head", 0, 7.5, -7, hold = 8 }, { 8.12, "w", 0, 5, -8, hold = 0.25 }, { 8.7, "Head", 0, 7.5, -7, hold = 0.9 }, { 9.8, "w", -7, 5, -17, hold = 2 } },
		L = hand(-1), R = hand(1), air = { { 2.96, 3.38, 0 }, { 3.94, 4.3, 0 }, { 6.95, 7.34, 0 }, { 7.4, 7.79, 0 }, { 7.86, 8.42, 0 } }, seat = { { 8.05, 0 }, { 8.38, 1 }, { 12, 1 } },
	},
	cam = {
		{ 0, -15, 6.2, -15, 0, 4.8, -7.5, 55 }, { 1.2, -12.6, 5.6, -12.6, 0, 5.2, -9, 54 }, { 2.2, -10, 5.6, -14.4, 0, 5.4, -8.6, 48 }, { 2.9, -9.2, 5.4, -14.6, 0, 5.4, -8.6, 45 }, { 3.5, -12.4, 5.2, -14.6, 0, 4.8, -8.4, 54 }, { 4.2, -13, 4.4, -13.6, 0, 3.6, -7.8, 55 }, { 5.1, -10.4, 3.9, -14.8, 0, 3.2, -8.8, 48 }, { 6.2, -9.8, 3.8, -15, 0, 3.2, -8.8, 47 },
		{ 7.0, -13, 4.4, -15.4, 0, 3.8, -7.6, 55 }, { 8.1, -13.4, 4.6, -15.8, 0, 4.4, -8.4, 56 }, { 9.0, -10.4, 3.9, -16.8, 0, 3.0, -9.8, 48 }, { 10.2, -10, 4, -17.2, 0, 3.1, -9.7, 47 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		lids(v, t, EYES)
		-- Игрок машет обеими руками: «я тут».
		local hey = hill(t, 0.9, 1.05, 1.6, 1.8)
		v.hands.R, v.hands.L = V3(0.45 * hey * sin(t * 15), 0, 0), V3(0.45 * hey * sin(t * 15), 0, 0)
		-- Принюхивается: щёки ходят часто и мелко.
		cheeks(v, t, 0.7 * hill(t, 0.3, 0.5, 1.6, 1.8) + 0.5 * hill(t, 2, 2.1, 2.3, 2.45), 27)
		-- Под рукой мурлычет: щёки и фуражка дрожат.
		local purr = hill(t, 4.9, 5.2, 6.2, 6.4) + 0.7 * hill(t, 9, 9.15, 9.3, 9.4)
		cheeks(v, t, 0.8 * purr, 38)
		v.add("Head", 0.012 * purr * sin(t * 38), 0, 0)
		v.add("Cap", 0.02 * purr * sin(t * 38 + 1), 0, 0)
		-- Гладит щёку и нос.
		local pet = hill(t, 4.9, 5.05, 6.05, 6.2)
		v.hands.R += V3(-0.12 * pet * cos(t * 6), 0.2 * pet * sin(t * 6), 0)
		v.hands.L += V3(0, 0.07 * pet * sin(t * 7), 0.2 * pet * sin(t * 7))
		-- Хвост и задние ласты: виляет от радости, на шлепках вскидывает.
		local wag = 0.35 * purr + hill(t, 2.95, 3.05, 3.7, 3.95) + hill(t, 6.4, 6.6, 8.3, 8.8) + 0.5 * hill(t, 8.9, 9.1, 9.3, 9.4)
		local kick = 0
		for _, at in { DOWN, HITS[1], HITS[2], HITS[3] } do
			kick += if t > at then 0.5 * sin((t - at) * 12) * exp(-6 * (t - at)) else 0
		end
		for s, side in { [-1] = "L", [1] = "R" } :: { [number]: string } do
			v.add(`LegB{side}1`, 0.6 * max(0, kick) + 0.03 * sin(t * 2.1 + s), 0.28 * wag * sin(t * 13), 0)
			v.add(`LegB{side}2`, 0.7 * max(0, kick) + 0.05 * sin(t * 2.1 + s - 0.7), 0.35 * wag * sin(t * 13 - 0.7), 0)
		end
		v.add("Tail", 0.3 * kick, 0.4 * wag * sin(t * 13 - 0.5), 0)
		-- Козырёк опять на глазах: замер, фыркнул, игрок смеётся.
		cheeks(v, t, 1.2 * hill(t, 9.54, 9.6, 9.76, 9.9), 46)
		local laugh = hill(t, 9.55, 9.7, 11, 12)
		v.man.chest += V3(0.05 * laugh * sin(t * 19), 0, 0)
		v.man.at += V3(0, 0.03 * laugh * sin(t * 19 + 0.6), 0)
	end,
	cues = {
		{ 0.35, function() Sound.voice("walrus_pup", "puff", nil, 0.25) end }, { 1.25, function() Sound.voice("walrus_pup", "puff", nil, 0.3) end },
		{ 2.34, function() Sound.play("snow_man", 1.5, 0.3) end },
		{ 2.78, function() Sound.play("snap", 1.3, 0.35) end },
		{ 3.04, function(c: Cuddle.Scene)
			Sound.voice("walrus_pup", "big", nil, 0.45)
			snow(c, 0, -11, 6, 1.2, 9)
		end },
		{ 3.4, function(c: Cuddle.Scene) snow(c, 0, -12.5, 8, 1.2, 11) Sound.play("land", 1.2, 0.4) end },
		{ DOWN, function(c: Cuddle.Scene) slap(c, 1.5) snow(c, 0, -5, 18, 2.2, 16) Sound.play("crash", 0.9, 0.4) end },
		{ 4.3, function(c: Cuddle.Scene) snow(c, 0, -12.4, 6, 1.1, 9) Sound.play("land", 1.3, 0.3) end },
		{ 5.05, function() Sound.voice("walrus_pup", "soft", nil, 0.35) end },
		{ 6.45, function() Sound.voice("walrus_pup", "call", nil, 0.35) end },
		{ HITS[1], function(c: Cuddle.Scene) slap(c, 1) end }, { HITS[2], function(c: Cuddle.Scene) slap(c, 1.15) end }, { HITS[3], function(c: Cuddle.Scene) slap(c, 1.6) Sound.voice("walrus_pup", "call", nil, 0.4) end },
		{ 7.9, function() Sound.play("jump", 1.1, 0.4) end },
		{ 8.42, function(c: Cuddle.Scene) snow(c, 0, -11.7, 12, 1.6, 14) Sound.play("land", 1.0, 0.5) end },
		{ 9.0, function() Sound.voice("walrus_pup", "soft", nil, 0.3) end },
		{ 9.4, function() Sound.play("land", 1.7, 0.35) end }, { 9.56, function() Sound.voice("walrus_pup", "puff", nil, 0.4) end },
	},
}
local kit: any = WAY
kit.kit = { neck = neck, snow = snow, slap = slap, cheeks = cheeks, lids = lids, REST = REST, MEET = MEET, JOY = JOY, FLAT = FLAT, DRUM = DRUM }
return WAY
