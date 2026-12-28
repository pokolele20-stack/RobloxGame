-- Мяч: грозовой волк. Унёсся за мячом галопом, поймал с отскока на лету и летит обратно прямо на гостя. Затормозить не успел.
-- Главный миг: волк встал как вкопанный, а снежная волна накрыла гостя с шапкой. Потом нос к носу, голова набок, мяч в ладони, и снова в игровой поклон.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local Puppet = require(script.Parent.Parent.Puppet)
local Animator = require(script.Parent.Parent.Animator)
local OF = require(script.Parent.Wolf).of

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, abs, max, min = math.sin, math.cos, math.pi, math.abs, math.max, math.min
local hill, ease = Cuddle.hill, Cuddle.ease
local BACK, G = 3.14, 42
local THROW, BOUNCE, CATCH, HIT, GIVE = 1.32, 2.28, 2.64, 4.6, 6.0
local R = 1.05 -- мяч
local MOUTH = V3(0, 6.55, -4.75)

local PATH = {
	{ 0, 0, 0, 0 }, { 1.42, 0, 0, 0 }, { 1.55, -1.3, 0.5, -1.2 }, { 1.7, -2.4, 2.2, -2.5 }, { 1.85, -2.6, 5, -pi }, { 2.1, -1.8, 11, -pi - 0.08 }, { 2.35, -0.5, 17.5, -pi - 0.1 }, { 2.6, 0, 24, -pi }, { 2.82, 0, 29, -pi },
	{ 3.0, 0.5, 31.4, -pi - 0.5 }, { 3.15, 0.9, 31.6, -pi - 1.6 }, { 3.3, 0.7, 30.4, -2 * pi + 0.5 }, { 3.45, 0.3, 28, -2 * pi }, { 3.7, 0, 22, -2 * pi }, { 4.0, 0, 13.8, -2 * pi }, { 4.3, 0, 5.2, -2 * pi }, { 4.42, 0, 1.8, -2 * pi }, { 4.62, 0, -1.7, -2 * pi }, { 4.85, 0, -3.2, -2 * pi }, { 5.05, 0, -3.3, -2 * pi },
}
local RUN = { { 1.76, 2.94 }, { 3.38, 4.42 } }
local AIR = { { 2.42, 2.9, 2.6, 0.3 } }

local function low(t)
	return -1.2 * hill(t, 2.86, 2.98, 3.08, 3.3) - 2.0 * hill(t, 4.34, 4.5, 4.85, 5.2) - 0.4 * hill(t, 1.3, 1.48, 1.55, 1.75)
end
local bow = { { 0, 0, -0.2, 0 }, { 0.22, -0.15, -0.95, 0.5 }, { 0.48, 0.5, -0.7, 0.4 }, { 0.62, 0.6, -1.1, 0.5 }, { 0.82, -0.4, -0.65, 0.4 }, { 0.96, -0.55, -1.1, 0.5 }, { 1.25, -0.2, -0.95, 0.6 }, { 1.4, 0, -1.35, 0.9 } }
local body, turn = {}, { { 0, -0.12, 0, 0 }, { 0.22, -0.3, 0, 0 }, { 0.48, -0.26, 0.1, 0.05 }, { 0.62, -0.33, 0.12, 0.03 }, { 0.82, -0.26, -0.1, -0.05 }, { 0.96, -0.33, -0.12, -0.03 }, { 1.25, -0.3, 0, 0 }, { 1.4, -0.1, -0.1, 0 } }
for _, k in bow do table.insert(body, k) end
Kit.trail(body, turn, PATH, 1.5, 5.05, BACK, low)
-- Наклон поверх дорожки: прыжок с разворотом, юз, торможение.
for _, k in turn do
	local t = k[1]
	if t > 1.45 then k[2] += 0.12 * hill(t, 1.45, 1.55, 1.6, 1.8) - 0.16 * hill(t, 2.84, 2.96, 3.02, 3.2) + 0.3 * hill(t, 4.36, 4.5, 4.8, 5.1) end
end
for _, k in { { 5.4, 0, -0.05, -3.3 }, { 5.7, 0, -0.5, -4.1 }, { GIVE, 0, -0.38, -4.35 }, { GIVE + 0.12, 0, -0.38, -4.35 }, { 6.4, 0, 0, -3.4 }, { 6.6, 0.2, -1.0, -2.7 }, { 6.85, 0.6, -0.65, -2.9 }, { 7.0, 0.7, -1.1, -2.8 }, { 7.2, -0.4, -0.65, -2.9 }, { 7.35, -0.5, -1.1, -2.8 }, { 8.6, -0.2, -0.95, -2.8 } } do table.insert(body, k) end
for _, k in { { 5.4, 0, -2 * pi, 0 }, { GIVE, -0.16, -2 * pi, 0 }, { GIVE + 0.12, -0.16, -2 * pi, 0 }, { 6.4, 0.02, -2 * pi, 0 }, { 6.6, -0.3, -2 * pi, 0 }, { 6.85, -0.26, -2 * pi + 0.1, 0.05 }, { 7.0, -0.33, -2 * pi + 0.1, 0.03 }, { 7.2, -0.26, -2 * pi - 0.1, -0.05 }, { 7.35, -0.33, -2 * pi - 0.1, -0.03 }, { 8.6, -0.3, -2 * pi, 0 } } do table.insert(turn, k) end

local feet = Kit.legs()
for name, keys in feet do
	local fore, s = string.sub(name, 4, 4) == "F", if string.sub(name, -1) == "L" then -1 else 1
	local late = if s > 0 then 0.03 else 0
	local function add(k) table.insert(keys, k) end
	local function dance(t0, z) -- игровой поклон: передние шлёпают вправо и влево
		if not fore then add { t0 + 0.02, "s", 0, z, 0 } add { t0 + 1.0, "s", 0, z, 0 } return end
		add { t0 + 0.02 + late, "s", 0, z, 0 } add { t0 + 0.2 + late, "s", 0.3 * s, z - 0.9, 0, lift = 0.5 }
		add { t0 + 0.32 + late, "s", 0.3 * s, z - 0.9, 0 } add { t0 + 0.5 + late, "s", 0.7 + 0.25 * s, z - 0.9, 0, lift = 0.8 }
		add { t0 + 0.68 + late, "s", 0.7 + 0.25 * s, z - 0.9, 0 } add { t0 + 0.86 + late, "s", -0.6 + 0.25 * s, z - 0.9, 0, lift = 0.8 }
	end
	dance(0.02, 0)
	add { 1.4 + late, "s", if fore then -0.6 + 0.25 * s else 0, if fore then -0.9 else 0, 0 }
	add { 1.56 + late, "Body", 1.2 * s, if fore then 2.4 else 1.0, if fore then -4.4 else 3.0, pitch = -0.6 }
	add { 1.76 + late, "Body", 1.2 * s, if fore then 1.9 else 1.7, if fore then -3.6 else 3.2, pitch = -0.3 }
	add { 2.76 + late, "Body", 1.2 * s, if fore then 1.2 else 1.8, if fore then -3.4 else 3.6, pitch = -0.4 }
	add { 2.91 + late + (if fore then 0 else 0.04), "s", 0.15, 30.2, -pi - 0.15 }
	add { 3.02, "s", 0.5, 31.4, -pi - 0.45 }
end
Kit.walk(feet, PATH, 3.02, 3.42, 0.26, 0.6)
for name, keys in feet do
	local fore, s = string.sub(name, 4, 4) == "F", if string.sub(name, -1) == "L" then -1 else 1
	local late = if s > 0 then 0.03 else 0
	local function add(k) table.insert(keys, k) end
	add { 3.6 + late, "Body", 1.2 * s, 1.2, if fore then -3.4 else 3.2, pitch = -0.3 }
	add { 4.26 + late, "Body", 1.2 * s, 1.6, if fore then -4.6 else 1.6, pitch = -0.1 }
	-- Тормозит всеми четырьмя: передние упёрлись впереди, задние подъехали под брюхо.
	add { 4.4 + late, "s", 0.35 * s, if fore then 0.2 else 0, -2 * pi }
	add { 4.62, "s", 0.35 * s, if fore then -3.3 else -3.0, -2 * pi } add { 4.85, "s", 0.35 * s, if fore then -4.4 else -3.9, -2 * pi }
	add { 5.1 + (if fore then 0 else 0.12) + late, "s", 0.35 * s, if fore then -4.4 else -3.9, -2 * pi } add { 5.3 + (if fore then 0 else 0.12) + late, "s", 0, -3.4, -2 * pi, lift = 0.5 }
	if not fore then add { 6.32 + late, "s", 0, -3.4, -2 * pi } add { 6.52 + late, "s", 0, -2.9, -2 * pi, lift = 0.5 }
	else
		add { 6.36 + late, "s", 0, -3.4, -2 * pi } add { 6.58 + late, "s", 0.3 * s, -3.9, -2 * pi, lift = 0.6 } add { 6.68 + late, "s", 0.3 * s, -3.9, -2 * pi } add { 6.86 + late, "s", 0.7 + 0.25 * s, -3.8, -2 * pi, lift = 0.8 }
		add { 7.02 + late, "s", 0.7 + 0.25 * s, -3.8, -2 * pi } add { 7.2 + late, "s", -0.6 + 0.25 * s, -3.8, -2 * pi, lift = 0.8 }
	end
end

local STAND, BOWED, OFFER = { 0, 0.05, 0 }, { 0.06, 0.25, 0.15 }, { -0.1, -0.58, 0.32 }
local bones = Kit.chain({ "Chest", "Neck", "Head" }, 0.04, {
	{ 0, BOWED }, { 0.48, BOWED, V3(0.05, 0.1, 0.15) }, { 0.85, BOWED, V3(0.05, -0.1, -0.15) }, { 1.3, { 0.05, 0.1, 0.15 } }, { 1.5, { 0.1, 0.2, 0.2 }, V3(0, -0.3, 0) }, { 1.8, STAND }, { 2.8, { 0, 0.1, 0.1 } }, { 2.95, { -0.1, -0.3, -0.05 } }, { 3.2, { 0, 0, 0.1 }, V3(0, -0.4, 0) }, { 3.45, STAND }, { 4.4, STAND }, { 4.52, { 0.12, 0.3, -0.1 } }, { 4.85, { 0.05, 0.1, -0.15 } },
	{ 5.05, { 0, -0.1, 0.0 }, V3(0, 0, 0) }, { 5.18, { 0, -0.12, 0.0 }, V3(0, 0.1, 0.6), snap = true }, { 5.36, { 0, -0.12, 0.0 }, V3(0, 0.1, 0.6) }, { 5.5, { 0, -0.15, 0.0 }, V3(0, -0.1, -0.58), snap = true }, { 5.68, { 0, -0.2, 0.05 }, V3(0, -0.1, -0.55) }, { GIVE, OFFER }, { GIVE + 0.12, OFFER }, { 6.4, STAND, V3(0.1, 0, 0) }, { 6.65, BOWED }, { 6.9, BOWED, V3(0.05, 0.1, 0.15) }, { 7.25, BOWED, V3(0.05, -0.1, -0.15) }, { 8.6, BOWED },
})
bones.Jaw = { { 0, -0.3 }, { 1.3, -0.35 }, { 1.45, -0.6 }, { 1.8, -0.2 }, { CATCH - 0.12, -0.3 }, { CATCH, -0.5 }, { 5.0, -0.5 }, { GIVE + 0.06, -0.5 }, { GIVE + 0.2, -0.65 }, { 6.5, -0.35 }, { 8.6, -0.4 } }
Kit.ears(bones, "EarL", "EarR", { { 0, 0, 0, 0.2 }, { 1.2, 0, 0, 0.3 }, { 1.5, -0.3, 0.2, 0 }, { 4.4, -0.3, 0.2, 0 }, { 4.55, -0.5, 0.3, 0 }, { 5.0, 0, 0, 0.3 }, { 5.2, 0, 0, 0.35 }, { GIVE, -0.2, 0.2, 0 }, { 6.6, 0, 0, 0.3 }, { 8.6, 0, 0, 0.3 } })

local Z, SIT = -11, -13.2
local HANDS = V3(0, 3.55, -10.95) -- где мяч окажется в ладонях у сидящего
local WAY = {
	id = "storm_wolf", long = 7.7, of = OF, spot = V3(0, -11, pi), quick = { { 1.4, 3.1 }, { 4.2, 5.0 } },
	warp = { { 0, 0 }, { 4.5, 4.5 }, { 4.62, 4.585 }, { 4.95, 4.72 }, { 5.08, 4.82 }, { 7.96, 7.7 } },
	body = body, turn = turn, bones = bones, feet = feet,
	look = { { 0, "r", 0, 0, 0 }, { 0.3, "r", 0.6, 1.6, -0.9 }, { 0.6, "r", 1.0, 1.5, -0.5 }, { 0.95, "r", -0.4, 1.6, -0.8 }, { 1.2, "r", 0.6, 1.6, 0.4 }, { 8, "h", 0, 0, 0 } },
	lookK = { { 0, 0.6 }, { 1.2, 0.8 }, { 1.38, 0 }, { 6.5, 0 }, { 6.9, 0.7 }, { 9, 0.7 } },
	eyes = { { 0, 0 }, { 9, 0 } },
	man = {
		at = { { 0, 0, -0.03, Z }, { 0.9, 0.1, -0.05, Z }, { 1.1, 0.15, -0.12, Z - 0.5 }, { THROW, -0.1, 0.02, Z + 0.4 }, { 1.7, -0.05, -0.05, Z + 0.3 }, { 2.4, 0, 0.02, Z + 0.1 }, { 3.6, 0, -0.03, Z }, { 4.0, 0, -0.08, Z - 0.1 }, { 4.3, 0, -0.1, Z - 0.9 }, { 4.52, 0, -0.35, Z - 1.3 }, { 4.8, 0, -1.6, SIT, snap = true }, { 5.5, 0, -1.6, SIT }, { 9, 0, -1.6, SIT } },
		turn = { { 0, 0, pi, 0 }, { 0.9, 0.05, pi, 0 }, { 1.1, 0.12, pi - 0.55, 0 }, { THROW, -0.2, pi + 0.35, 0 }, { 1.6, -0.05, pi, 0 }, { 3.6, 0, pi, 0 }, { 4.0, 0.08, pi, 0 }, { 4.4, 0.14, pi, 0 }, { 4.55, 0.1, pi + 0.3, 0 }, { 4.8, 0.22, pi + 0.1, 0 }, { 5.3, 0.05, pi + 0.12, 0 }, { 9, 0.05, pi + 0.2, 0 } },
		chest = { { 0, 0 }, { 0.9, 0.05 }, { 1.1, 0.2, -0.5, -0.1 }, { THROW, -0.3, 0.45, 0 }, { 1.6, -0.1, 0.1, 0 }, { 2.4, -0.05 }, { 3.0, 0.1 }, { 4.0, 0.1 }, { 4.5, -0.25, 0.2, 0 }, { 4.8, -0.35, 0, 0 }, { 5.2, -0.3 }, { 5.45, 0.05 }, { GIVE, -0.05 }, { 6.5, 0.08 }, { 9, 0.05 } },
		nod = { { 0, 0.1 }, { 1.1, 0.15 }, { THROW, 0 }, { 2.4, 0.05 }, { 4.0, 0.1 }, { 4.5, -0.3 }, { 4.8, -0.35 }, { 5.15, -0.2 }, { 5.45, 0.15 }, { GIVE, 0 }, { 6.5, 0.1, 0, 0.1 }, { 9, 0.1, 0, 0.12 } },
		gaze = { { 0, "Head", 0, 7, -4, hold = 1.0 }, { THROW + 0.1, "w", 0, 8, 10, hold = 0.2 }, { 2.0, "w", 0, 5, 26, hold = 1.4 }, { 3.9, "w", 0, 6, 2, hold = 1.3 }, { 5.6, "Head", 0, 7, -4, hold = 0.9 }, { 6.9, "w", 5, 6, -6, hold = 2 } },
		R = {
			{ 0, "r", 0.35, -0.6, -1.2 }, { 0.28, "r", 0.6, 0.5, -1.1 }, { 0.6, "r", 1.0, 0.35, -0.9 }, { 0.9, "r", -0.1, 0.5, -1.2 }, { 1.12, "r", 0.85, 0.95, 0.85 }, { 1.22, "r", 0.7, 1.35, 0.4 }, { THROW, "r", 0.25, 1.35, -0.95 }, { 1.48, "r", -0.35, -0.5, -1.25 }, { 1.8, "r", 0.3, -1.2, -0.7 }, { 2.15, "h", 0.42, 0.42, -0.62, hold = 0.75 },
			{ 3.2, "r", 0.8, 0.7, -0.9 }, { 3.7, "r", 1.15, 0.2, -0.9 }, { 3.95, "r", 1.1, 0.1, -0.9 }, { 4.15, "r", 0.35, 0.3, -1.6 }, { 4.42, "r", 0.3, 0.4, -1.6 }, { 4.56, "r", -0.4, 0.75, -0.95 }, { 4.8, "r", 0.6, -0.5, -0.6 }, { 5.2, "r", 0.6, -0.7, -0.5 }, { 5.4, "r", 0.9, 0.1, -0.8 }, { 5.75, "w", -0.62, HANDS.Y - 0.95, HANDS.Z - 0.2, hold = 0.4 }, { 6.35, "w", -0.75, HANDS.Y - 1.35, HANDS.Z - 0.4 }, { 9, "w", -0.75, HANDS.Y - 1.3, HANDS.Z - 0.4 },
		},
		L = {
			{ 0, "l", 0.3, -1.5, -0.6 }, { 0.3, "l", 0.4, -1.1, -0.9 }, { 0.9, "l", 0.5, -1.2, -0.8 }, { 1.12, "l", 0.7, 0.5, -1.3 }, { THROW, "l", 0.6, -0.8, 0.5 }, { 1.6, "l", 0.5, -1.4, 0.2 }, { 2.2, "l", 0.55, -1.25, 0.1, hold = 0.7 }, { 3.2, "l", 0.8, 0.6, -0.9 }, { 3.7, "l", 1.15, 0.15, -0.9 }, { 3.95, "l", 1.1, 0.05, -0.9 }, { 4.18, "l", 0.35, 0.3, -1.6 }, { 4.42, "l", 0.3, 0.35, -1.6 }, { 4.58, "l", -0.3, 0.6, -1.05 },
			{ 4.8, "l", 0.6, -0.5, -0.6 }, { 5.2, "l", 0.6, -0.7, -0.5 }, { 5.4, "l", 0.9, 0.15, -0.8 }, { 5.75, "w", 0.62, HANDS.Y - 0.95, HANDS.Z - 0.2, hold = 0.4 }, { 6.35, "w", 0.75, HANDS.Y - 1.35, HANDS.Z - 0.4 }, { 9, "w", 0.75, HANDS.Y - 1.3, HANDS.Z - 0.4 },
		},
		seat = { { 4.6, 0 }, { 4.8, -1 }, { 10, -1 } }, air = { { 4.56, 4.8, 0.3 } },
	},
	show = { 20, 21 },
	cam = {
		{ 0, 8, 4.6, -18.5, -0.4, 4.6, -5, 54 }, { 1.0, 8.4, 4.2, -18.2, -0.2, 5, -4.2, 55 }, { 1.45, 10, 3.8, -16, 0, 5.2, 0, 56 }, { 1.9, 14, 3.2, -6, 0, 5, 9.5, 56 }, { 2.35, 17, 2.6, 9, 0, 5.4, 21.5, 50 }, { 2.7, 17.5, 2.2, 17, 0, 6.6, 28.5, 48 }, { 3.1, 16.5, 2.4, 13, 0.3, 4.8, 29.5, 46 },
		{ 3.6, 13, 2.5, -4, 0, 4.6, 20, 46 }, { 4.05, 10.5, 2.4, -15, 0, 4.4, 5, 54 }, { 4.4, 10.2, 2.6, -17.6, 0, 4.4, -4, 57 }, { 4.75, 11, 3.2, -17, 0, 4.4, -7, 57 }, { 5.2, 12.4, 4.2, -14.6, 0, 4.7, -8.4, 57 }, { 5.8, 13, 4.7, -13.2, 0, 4.4, -8.8, 54 }, { 6.3, 13.2, 4.8, -13, 0, 4.9, -8.6, 56 }, { 6.6, 13.6, 4.9, -13, 0, 5.4, -8.4, 58 }, { 6.8, 13.4, 4.9, -13, 0, 5.1, -8.5, 57 }, { 7.15, 12.8, 4.8, -13.3, 0, 4.4, -8.8, 53 }, { 7.8, 12.6, 4.8, -13.8, 0, 4.3, -8.6, 52 },
	},
	live = function(c, v, t)
		-- Хвосты метут: в поклоне и когда принёс.
		local wag = 0.34 * (hill(t, -1, 0, 1.2, 1.4) + hill(t, 5.0, 5.2, 9, 10))
		for i, n in { "TailA", "TailBL", "TailBR", "TailCL", "TailCR" } do v.add(n, 0, wag * sin(t * 15 - 0.25 * i), 0) end
		v.turn += V3(0, 0, 0.14 * wag * sin(t * 15 - 1))
		local fan = hill(t, 2.8, 2.92, 3.1, 3.4) + 1.2 * hill(t, 4.4, 4.52, 4.9, 5.2) -- веер на торможении
		v.add("TailA", 0.3 * fan, 0, 0) v.add("TailBL", 0.25 * fan, 0.25 * fan, 0) v.add("TailBR", 0.25 * fan, -0.25 * fan, 0) v.add("TailCL", 0.15 * fan, 0.5 * fan, 0) v.add("TailCR", 0.15 * fan, -0.5 * fan, 0)
		-- Дышит после бега.
		v.add("Chest", 0.035 * hill(t, 4.9, 5.1, 9, 10) * sin(t * 13), 0, 0)
		-- Гость отряхивается.
		local shake = hill(t, 5.28, 5.36, 5.55, 5.7)
		v.man.nod += V3(0, 0.4 * shake * sin(t * 34), 0) v.man.chest += V3(0, 0.12 * shake * sin(t * 34 - 0.6), 0)
		-- Ждёт зверя на носках, потом понял.
		v.man.at += V3(0, 0.06 * hill(t, 3.0, 3.2, 3.8, 3.95) * abs(sin(t * 9)), 0)
		-- Мяч тяжёл: руки просели.
		v.man.at += V3(0, -0.05 * hill(t, GIVE, GIVE + 0.1, GIVE + 0.15, GIVE + 0.4), 0)
	end,
	cues = {
		{ 0.5, function(c) Kit.snow(c, 0.7, -4, 5, 0.7, 6) end }, { 0.86, function(c) Kit.snow(c, -0.6, -4, 5, 0.7, 6) end }, { THROW, function() Sound.play("bo_breath", 1.6, 0.3) end },
		{ 1.45, function(c) Kit.snow(c, 0, 2, 12, 1.2, 13) Sound.play("bo_growl", 1.5, 0.3) end }, { BOUNCE, function(c) Kit.snow(c, 3.4, 19, 8, 1, 9) Sound.play("land", 1.5, 0.3) end }, { CATCH, function() Sound.play("click", 0.9, 0.5) end },
		{ 2.86, function(c) Kit.snow(c, 0, 33, 14, 1.5, 14) end }, { 4.42, function(c) Kit.snow(c, 0, -3, 20, 1.8, 17) Sound.play("steam", 0.8, 0.5) end }, { 4.55, function(c) Kit.snow(c, 0, -7, 26, 2.2, 18) Fx.shake(0.6) Sound.play("snow_hit", 0.8, 0.7) end }, { 5.34, function(c) Kit.snow(c, 0, SIT, 14, 1.2, 12) end }, { 6.8, function() Sound.play("howl", 1.6, 0.3) end },
	},
}
WAY.spotYard, WAY.ownBall = { 5.5, 53, pi }, true
local function throw(p0, p1, T) return (p1 - p0) / T + V3(0, G / 2 * T, 0) end

local B1 = V3(3.4, R, 19)
local HEAP = { { 0.1, -13.1, 1.5, 0.4 }, { -0.5, -11.9, 1.15, 2.2 }, { 1.5, -12.0, 0.9, 4.0 }, { -1.9, -13.6, 0.95, 5.2 } } -- x, z, размер, поворот
function WAY.begin(c, Thing)
	c.ball = Thing.new("prop:yard_ball")
	local list = {}
	BITS.spray(list, 1.44, 0.4, 3.2, 0, -1, 10, 12, 0.6)
	for i = 0, 3 do BITS.spray(list, 1.9 + 0.22 * i, 0, 3 + 5.6 * i, 0, -1, 4, 9, 0.55) BITS.spray(list, 3.5 + 0.22 * i, 0, 28 - 6 * i, 0, 1, 4, 9, 0.6) end
	BITS.spray(list, 2.86, 0, 34, 0, 1, 12, 14, 0.8, 2) BITS.spray(list, 3.0, 0.6, 35, -0.5, 1, 12, 14, 0.8, 2.2)
	BITS.spray(list, 4.42, 0, -5, 0, -1, 16, 19, 0.8, 1.9) BITS.spray(list, 4.52, 0, -7, 0, -1, 22, 20, 1.0, 1.7) BITS.spray(list, 4.62, 0, -8.5, 0, -1, 18, 15, 0.9, 2.4)
	c.bits = BITS.new(c, Thing, list)
	c.heap = {}
	for i = 1, #HEAP do c.heap[i] = Thing.new("prop:hp1_heap") end
	c.cap = Thing.new("prop:hp1_cap")
end
function WAY.also(c)
	local t = c.t
	local dt = t - (c.was or 0) c.was = t
	RUN_.step(c, Animator, Puppet, RUN, PATH, AIR, dt)
	BITS.step(c, c.bits, t)
	local base, hand = c.base, c.double.model.RightHand.CFrame
	local head = c.rig:node("Head")
	local mouth = CF((head * CF((MOUTH * c.S) - c.home.Head)).Position) * head.Rotation
	-- Мяч: ладонь, полёт, отскок, пасть, ладони.
	local at
	if t < THROW then at = hand * CF(0, -R - 0.1, 0) c.p0 = base:PointToObjectSpace(at.Position) c.r0 = at.Rotation
	elseif t < CATCH then
		local a, b, u, T
		if t < BOUNCE then a, b, u, T = c.p0, B1, t - THROW, BOUNCE - THROW else a, b, u, T = B1, WAY.GRAB, t - BOUNCE, CATCH - BOUNCE end
		local v = throw(a, b, T)
		at = base * CF(a + v * u - V3(0, G / 2 * u * u, 0)) * CFrame.Angles((t - THROW) * 14, 0, 0) * (base.Rotation:Inverse() * c.r0)
		if t > CATCH - 0.1 then local p = base:PointToObjectSpace(mouth.Position) c.note = string.format("%.2f пасть %.2f %.2f %.2f", t, p.X, p.Y, p.Z) end
		c.free = at
	else
		c.held = c.held or mouth:ToObjectSpace(c.free)
		local want = CF(0, -0.2, -0.4) * c.held.Rotation
		local inMouth = mouth * c.held:Lerp(want, ease((t - CATCH) / 0.1))
		local L, Rr = c.double.model.LeftHand.CFrame, c.double.model.RightHand.CFrame
		local palms = (L.Position + Rr.Position) / 2 + V3(0, R + 0.12, 0)
		local onPalms = CF(palms) * inMouth.Rotation
		if t > GIVE - 0.1 and t < GIVE + 0.04 then local p, q = base:PointToObjectSpace(inMouth.Position), base:PointToObjectSpace(palms) c.note = string.format("%.2f отдаёт: мяч %.2f %.2f %.2f ладони %.2f %.2f %.2f", t, p.X, p.Y, p.Z, q.X, q.Y, q.Z) end
		if t < GIVE + 0.06 then at = inMouth c.gave = nil
		else c.gave = c.gave or CF(palms):ToObjectSpace(inMouth) at = CF(palms) * c.gave:Lerp(CFrame.identity * c.gave.Rotation, ease((t - GIVE - 0.06) / 0.14)) end
	end
	c.ball.put(at, 0.7)
	-- Снежная куча: прилетела с волной, осыпалась, когда гость отряхнулся.
	for i, k in HEAP do
		local T = HIT - 0.05 + 0.03 * i
		local u, fall = ease((t - T) / 0.12), ease((t - 5.32 - 0.04 * i) / 0.3)
		local size = k[3] * (0.3 + 0.7 * u) * (1 - 0.5 * fall) * (1 + 0.12 * hill(t, T + 0.1, T + 0.14, T + 0.15, T + 0.35))
		if t < T then c.heap[i].put(CF(0, -60, 0)) else c.heap[i].put(c.base * CF(k[1] * (1 + 0.3 * fall), -0.1 - 0.35 * fall, -8 + (k[2] + 8) * u) * CFrame.Angles(0, k[4], 0), size) end
	end
	-- Шапка снега: села на макушку, слетела, когда отряхнулся.
	local crown, off = c.double.model.Head.CFrame, max(0, t - 5.42)
	if t < HIT + 0.05 then c.cap.put(CF(0, -60, 0))
	elseif off == 0 then local k = ease((t - HIT - 0.05) / 0.08) c.cap.put(crown * CF(0, 0.5 + 0.12 * sin(pi * min(1, (t - HIT - 0.05) / 0.2)), 0), 0.95 * max(0.1, k)) c.capAt = c.base:ToObjectSpace(c.cap.at)
	else local q = c.capAt.Position + V3(3.4, 6, 1) * off - V3(0, G / 2 * off * off, 0) c.cap.put(c.base * CF(q.X, max(q.Y, 0.1), q.Z) * CFrame.Angles(min(off, 0.45) * 9, 0, -min(off, 0.45) * 7), 0.95) end
end
WAY.GRAB = V3(0, 10.2, 31.2)
return WAY
