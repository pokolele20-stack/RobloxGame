--!strict
-- Мяч: грозовой волк. Унёсся за мячом галопом, поймал с отскока на лету и летит обратно прямо на гостя. Затормозить не успел.
-- Главный миг: волк встал как вкопанный, а снежная волна накрыла гостя с шапкой. Потом нос к носу, голова набок, мяч в ладони, и снова в игровой поклон.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local OF = require(script.Parent.Wolf).of

local V3, CF = Vector3.new, CFrame.new
local sin, pi, abs, max, min = math.sin, math.pi, math.abs, math.max, math.min
local hill, ease = Cuddle.hill, Cuddle.ease
local BACK, G = 3.14, Props.G
local THROW, BOUNCE, CATCH, HIT, GIVE = 1.32, 2.02, 2.46, 4.3, 5.7
local R, K = 0.8, 0.8 / 1.5 -- мяч: радиус и во сколько он меньше дворового
local MOUTH = V3(0, 6.55, -4.75)

local PATH = {
	{ 0, 0, 0, 0 }, { 1.42, 0, 0, 0 }, { 1.55, -1.3, 0.5, -1.2 }, { 1.7, -2.4, 2.2, -2.5 }, { 1.85, -2.6, 4.6, -pi }, { 2.1, -1.6, 9.6, -pi - 0.08 }, { 2.3, -0.7, 14, -pi - 0.1 }, { 2.5, 0, 18.4, -pi }, { 2.68, 0, 21.8, -pi },
	{ 2.86, 0.4, 23.6, -pi - 0.5 }, { 3.0, 0.8, 23.8, -pi - 1.6 }, { 3.15, 0.6, 22.8, -2 * pi + 0.5 }, { 3.3, 0.2, 20.6, -2 * pi }, { 3.55, 0, 15.2, -2 * pi }, { 3.8, 0, 9.2, -2 * pi }, { 4.0, 0, 4.4, -2 * pi }, { 4.12, 0, 1.6, -2 * pi }, { 4.32, 0, -1.7, -2 * pi }, { 4.55, 0, -3.2, -2 * pi }, { 4.75, 0, -3.3, -2 * pi },
}
local OUT, HOME = 1.86, 3.2 -- галоп туда и обратно
local BEAT, BEAT2 = 0.36, 0.34
local UP, DOWN, TALL = 2.24, 2.68, 2.2 -- прыжок за мячом

local function low(t: number): number
	local u = math.clamp((t - UP) / (DOWN - UP), 0, 1)
	return TALL * 4 * u * (1 - u) - 1.0 * hill(t, 2.7, 2.82, 2.92, 3.14) - 1.9 * hill(t, 4.04, 4.2, 4.55, 4.9) - 0.4 * hill(t, 1.3, 1.48, 1.55, 1.75) - 0.35 * hill(t, 1.75, 1.9, 2.1, 2.25) - 0.35 * hill(t, 3.1, 3.25, 3.95, 4.1)
end
local bow = { { 0, 0, -0.2, 0 }, { 0.22, -0.15, -0.95, 0.5 }, { 0.48, 0.5, -0.7, 0.4 }, { 0.62, 0.6, -1.1, 0.5 }, { 0.82, -0.4, -0.65, 0.4 }, { 0.96, -0.55, -1.1, 0.5 }, { 1.25, -0.2, -0.95, 0.6 }, { 1.4, 0, -1.35, 0.9 } }
local body, turn = {}, { { 0, -0.12, 0, 0 }, { 0.22, -0.3, 0, 0 }, { 0.48, -0.26, 0.1, 0.05 }, { 0.62, -0.33, 0.12, 0.03 }, { 0.82, -0.26, -0.1, -0.05 }, { 0.96, -0.33, -0.12, -0.03 }, { 1.25, -0.3, 0, 0 }, { 1.4, -0.1, -0.1, 0 } }
for _, k in bow do table.insert(body, k) end
Kit.trail(body, turn, PATH, 1.5, 4.75, BACK, low)
-- Наклон поверх дорожки: прыжок с разворотом, юз, торможение.
for _, k in turn do
	local t = k[1]
	if t > 1.45 then k[2] += 0.12 * hill(t, 1.45, 1.55, 1.6, 1.8) - 0.14 * hill(t, 2.7, 2.8, 2.86, 3.04) + 0.3 * hill(t, 4.06, 4.2, 4.5, 4.8) + 0.3 * sin(2 * pi * math.clamp((t - UP) / (DOWN - UP), 0, 1)) end
end
for _, k in { { 5.1, 0, -0.05, -3.3 }, { 5.4, 0, -0.5, -4.1 }, { GIVE, 0, -0.38, -4.35 }, { GIVE + 0.12, 0, -0.38, -4.35 }, { 6.1, 0, 0, -3.4 }, { 6.3, 0.2, -1.0, -2.7 }, { 6.55, 0.6, -0.65, -2.9 }, { 6.7, 0.7, -1.1, -2.8 }, { 6.9, -0.4, -0.65, -2.9 }, { 7.05, -0.5, -1.1, -2.8 }, { 8.3, -0.2, -0.95, -2.8 } } do table.insert(body, k) end
for _, k in { { 5.1, 0, -2 * pi, 0 }, { GIVE, -0.16, -2 * pi, 0 }, { GIVE + 0.12, -0.16, -2 * pi, 0 }, { 6.1, 0.02, -2 * pi, 0 }, { 6.3, -0.3, -2 * pi, 0 }, { 6.55, -0.26, -2 * pi + 0.1, 0.05 }, { 6.7, -0.33, -2 * pi + 0.1, 0.03 }, { 6.9, -0.26, -2 * pi - 0.1, -0.05 }, { 7.05, -0.33, -2 * pi - 0.1, -0.03 }, { 8.3, -0.3, -2 * pi, 0 } } do table.insert(turn, k) end

local feet = Kit.legs()
for name, keys in feet do
	local fore, s = string.sub(name, 4, 4) == "F", if string.sub(name, -1) == "L" then -1 else 1
	local late = if s > 0 then 0.03 else 0
	local function add(k: any)
		table.insert(keys, k)
	end
	local function dance(t0: number, z: number) -- игровой поклон: передние шлёпают вправо и влево
		if not fore then add { t0 + 0.02, "s", 0, z, 0 } add { t0 + 1.0, "s", 0, z, 0 } return end
		add { t0 + 0.02 + late, "s", 0, z, 0 } add { t0 + 0.2 + late, "s", 0.3 * s, z - 0.9, 0, lift = 0.5 }
		add { t0 + 0.32 + late, "s", 0.3 * s, z - 0.9, 0 } add { t0 + 0.5 + late, "s", 0.7 + 0.25 * s, z - 0.9, 0, lift = 0.8 }
		add { t0 + 0.68 + late, "s", 0.7 + 0.25 * s, z - 0.9, 0 } add { t0 + 0.86 + late, "s", -0.6 + 0.25 * s, z - 0.9, 0, lift = 0.8 }
	end
	dance(0.02, 0)
	add { 1.4 + late, "s", if fore then -0.6 + 0.25 * s else 0, if fore then -0.9 else 0, 0 }
	add { 1.56 + late, "Body", 1.2 * s, if fore then 2.4 else 1.0, if fore then -4.4 else 3.0, pitch = -0.6 }
	add { 1.74 + late, "Body", 1.2 * s, if fore then 1.9 else 1.5, if fore then -4.2 else 2.4, pitch = -0.3 }
end
Kit.gallop(feet, PATH, OUT - 0.04, UP - 0.06, BEAT, 1.3)
for name, keys in feet do
	local fore, s = string.sub(name, 4, 4) == "F", if string.sub(name, -1) == "L" then -1 else 1
	local late = if s > 0 then 0.03 else 0
	local function add(k: any)
		table.insert(keys, k)
	end
	add { CATCH - 0.02 + late, "Body", 1.2 * s, if fore then 2.4 else 1.6, if fore then -4.0 else 4.4, pitch = if fore then -0.9 else -1.2 }
	add { DOWN - 0.12 + late, "Body", 1.2 * s, if fore then 1.7 else 1.8, if fore then -4.2 else 2.6, pitch = -0.2 }
	add { DOWN - 0.03 + late + (if fore then 0 else 0.07), "s", 0.2, 23.0, -pi - 0.25 }
	add { 2.8, "s", 0.2, 23.0, -pi - 0.25 }
end
Kit.walk(feet, PATH, 2.8, 3.12, 0.24, 0.6)
Kit.gallop(feet, PATH, HOME, 3.98, BEAT2, 1.3)
for name, keys in feet do
	local fore, s = string.sub(name, 4, 4) == "F", if string.sub(name, -1) == "L" then -1 else 1
	local late = if s > 0 then 0.03 else 0
	local function add(k: any)
		table.insert(keys, k)
	end
	-- Тормозит всеми четырьмя: передние упёрлись впереди, задние подъехали под брюхо. Это юз.
	add { 4.12 + late, "s", 0.35 * s, if fore then 0.2 else 0, -2 * pi, lift = 0.7 }
	add { 4.32, "s", 0.35 * s, if fore then -3.3 else -3.0, -2 * pi }
	add { 4.55, "s", 0.35 * s, if fore then -4.4 else -3.9, -2 * pi }
	add { 4.8 + (if fore then 0 else 0.12) + late, "s", 0.35 * s, if fore then -4.4 else -3.9, -2 * pi }
	add { 5.0 + (if fore then 0 else 0.12) + late, "s", 0, -3.4, -2 * pi, lift = 0.5 }
	if fore then
		for _, k in { { 6.06, 0, -3.4 }, { 6.28, 0.3 * s, -3.9, 0.6 }, { 6.38, 0.3 * s, -3.9 }, { 6.56, 0.7 + 0.25 * s, -3.8, 0.8 }, { 6.72, 0.7 + 0.25 * s, -3.8 }, { 6.9, -0.6 + 0.25 * s, -3.8, 0.8 } } :: { any } do
			add { k[1] + late, "s", k[2], k[3], -2 * pi, lift = k[4] }
		end
	else
		add { 6.02 + late, "s", 0, -3.4, -2 * pi }
		add { 6.22 + late, "s", 0, -2.9, -2 * pi, lift = 0.5 }
	end
end

local STAND, BOWED, OFFER = { 0, 0.05, 0 }, { 0.06, 0.25, 0.15 }, { -0.1, -0.58, 0.32 }
local bones = Kit.chain({ "Chest", "Neck", "Head" }, 0.04, {
	{ 0, BOWED }, { 0.48, BOWED, V3(0.05, 0.1, 0.15) }, { 0.85, BOWED, V3(0.05, -0.1, -0.15) }, { 1.3, { 0.05, 0.1, 0.15 } }, { 1.5, { 0.1, 0.2, 0.2 }, V3(0, -0.3, 0) }, { 1.8, STAND }, { 2.62, { 0, 0.1, 0.1 } }, { 2.8, { -0.1, -0.3, -0.05 } }, { 3.02, { 0, 0, 0.1 }, V3(0, -0.4, 0) }, { 3.28, STAND }, { 4.1, STAND }, { 4.22, { 0.12, 0.3, -0.1 } }, { 4.55, { 0.05, 0.1, -0.15 } },
	{ 4.75, { 0, -0.1, 0.0 }, V3(0, 0, 0) }, { 4.88, { 0, -0.12, 0.0 }, V3(0, 0.1, 0.6), snap = true }, { 5.06, { 0, -0.12, 0.0 }, V3(0, 0.1, 0.6) }, { 5.2, { 0, -0.15, 0.0 }, V3(0, -0.1, -0.58), snap = true }, { 5.38, { 0, -0.2, 0.05 }, V3(0, -0.1, -0.55) }, { GIVE, OFFER }, { GIVE + 0.12, OFFER }, { 6.1, STAND, V3(0.1, 0, 0) }, { 6.35, BOWED }, { 6.6, BOWED, V3(0.05, 0.1, 0.15) }, { 6.95, BOWED, V3(0.05, -0.1, -0.15) }, { 8.3, BOWED },
})
bones.Jaw = { { 0, -0.3 }, { 1.3, -0.35 }, { 1.45, -0.6 }, { 1.8, -0.2 }, { CATCH - 0.12, -0.3 }, { CATCH, -0.5 }, { 4.7, -0.5 }, { GIVE + 0.06, -0.5 }, { GIVE + 0.2, -0.65 }, { 6.2, -0.35 }, { 8.6, -0.4 } }
Kit.ears(bones, "EarL", "EarR", { { 0, 0, 0, 0.2 }, { 1.2, 0, 0, 0.3 }, { 1.5, -0.3, 0.2, 0 }, { 4.1, -0.3, 0.2, 0 }, { 4.25, -0.5, 0.3, 0 }, { 4.7, 0, 0, 0.3 }, { 4.9, 0, 0, 0.35 }, { GIVE, -0.2, 0.2, 0 }, { 6.3, 0, 0, 0.3 }, { 8.6, 0, 0, 0.3 } })

local Z, SIT = -11, -13.2
local HANDS = V3(0, 2.7, -10.9) -- где мяч окажется в ладонях у сидящего
local WAY: Cuddle.Way = {
	id = "storm_wolf", long = 7.4, of = OF, spot = V3(0, -11, pi), quick = { { 1.4, 2.95 }, { 3.9, 4.7 } },
	warp = { { 0, 0 }, { 4.2, 4.2 }, { 4.32, 4.285 }, { 4.65, 4.42 }, { 4.78, 4.52 }, { 7.66, 7.4 } },
	leave = { { 1.35, 4.75, nil :: any, 4.75 } }, firm = true, -- гость ушёл посреди бега: волк всё равно вернётся к месту
	far = true, room = { V3(0, 2.5, -13.5), V3(0, 3.5, 5), V3(0, 3.5, 11), V3(0, 3.5, 17), V3(0, 4, 23), V3(0, 3, 28) },
	body = body, turn = turn, bones = bones, feet = feet,
	look = { { 0, "r", 0, 0, 0 }, { 0.3, "r", 0.6, 1.6, -0.9 }, { 0.6, "r", 1.0, 1.5, -0.5 }, { 0.95, "r", -0.4, 1.6, -0.8 }, { 1.2, "r", 0.6, 1.6, 0.4 }, { 8, "h", 0, 0, 0 } },
	lookK = { { 0, 0.6 }, { 1.2, 0.8 }, { 1.38, 0 }, { 6.2, 0 }, { 6.6, 0.7 }, { 9, 0.7 } },
	eyes = { { 0, 0 }, { 9, 0 } },
	man = {
		at = { { 0, 0, -0.03, Z }, { 0.9, 0.1, -0.05, Z }, { 1.1, 0.15, -0.12, Z - 0.5 }, { THROW, -0.1, 0.02, Z + 0.4 }, { 1.7, -0.05, -0.05, Z + 0.3 }, { 2.4, 0, 0.02, Z + 0.1 }, { 3.3, 0, -0.03, Z }, { 3.7, 0, -0.08, Z - 0.1 }, { 4.0, 0, -0.1, Z - 0.9 }, { 4.22, 0, -0.35, Z - 1.3 }, { 4.5, 0, -1.6, SIT, snap = true } :: any, { 5.2, 0, -1.6, SIT }, { 9, 0, -1.6, SIT } },
		turn = { { 0, 0, pi, 0 }, { 0.9, 0.05, pi, 0 }, { 1.1, 0.12, pi - 0.55, 0 }, { THROW, -0.2, pi + 0.35, 0 }, { 1.6, -0.05, pi, 0 }, { 3.3, 0, pi, 0 }, { 3.7, 0.08, pi, 0 }, { 4.1, 0.14, pi, 0 }, { 4.25, 0.1, pi + 0.3, 0 }, { 4.5, 0.22, pi + 0.1, 0 }, { 5.0, 0.05, pi + 0.12, 0 }, { 9, 0.05, pi + 0.2, 0 } },
		chest = { { 0, 0 }, { 0.9, 0.05 }, { 1.1, 0.2, -0.5, -0.1 }, { THROW, -0.3, 0.45, 0 }, { 1.6, -0.1, 0.1, 0 }, { 2.4, -0.05 }, { 2.8, 0.1 }, { 3.7, 0.1 }, { 4.2, -0.25, 0.2, 0 }, { 4.5, -0.35, 0, 0 }, { 4.9, -0.3 }, { 5.15, -0.1 }, { GIVE, -0.2 }, { 6.2, 0.08, 0.15 }, { 9, 0.05, 0.15 } },
		nod = { { 0, 0.1 }, { 1.1, 0.15 }, { THROW, 0 }, { 2.4, 0.05 }, { 3.7, 0.1 }, { 4.2, -0.3 }, { 4.5, -0.35 }, { 4.85, -0.2 }, { 5.15, 0.15 }, { GIVE, 0 }, { 6.2, 0.15, 0, 0.1 }, { 9, 0.15, 0, 0.12 } },
		gaze = { { 0, "Head", 0, 7, -4, hold = 1.0 }, { THROW + 0.1, "w", 0, 8, 10, hold = 0.2 }, { 1.95, "w", 0, 5, 20, hold = 1.2 }, { 3.6, "w", 0, 6, 2, hold = 1.3 }, { 5.3, "Head", 0, 7, -4, hold = 0.9 }, { 6.6, "w", 5, 6, -6, hold = 2 } },
		R = {
			{ 0, "r", 0.35, -0.6, -1.2 }, { 0.28, "r", 0.6, 0.5, -1.1 }, { 0.6, "r", 1.0, 0.35, -0.9 }, { 0.9, "r", -0.1, 0.5, -1.2 }, { 1.12, "r", 0.85, 0.95, 0.85 }, { 1.22, "r", 0.7, 1.35, 0.4 }, { THROW, "r", 0.25, 1.35, -0.95 }, { 1.48, "r", -0.35, -0.5, -1.25 }, { 1.8, "r", 0.3, -1.2, -0.7 }, { 2.1, "h", 0.42, 0.42, -0.62, hold = 0.6 },
			{ 2.95, "r", 0.8, 0.7, -0.9 }, { 3.4, "r", 1.15, 0.2, -0.9 }, { 3.65, "r", 1.1, 0.1, -0.9 }, { 3.85, "r", 0.35, 0.3, -1.6 }, { 4.12, "r", 0.3, 0.4, -1.6 }, { 4.26, "r", -0.4, 0.75, -0.95 }, { 4.5, "r", 0.6, -0.5, -0.6 }, { 4.9, "r", 0.6, -0.7, -0.5 }, { 5.1, "r", 0.9, 0.1, -0.8 },
			{ 5.45, "w", -0.55, HANDS.Y - 0.75, HANDS.Z - 0.2, hold = 0.42 }, { 6.15, "r", 0.6, 0.6, -1.3 }, { 6.4, "r", 0.6, 1.85, 0.1 }, { 9, "r", 0.6, 1.85, 0.1 },
		},
		L = {
			{ 0, "l", 0.3, -1.5, -0.6 }, { 0.3, "l", 0.4, -1.1, -0.9 }, { 0.9, "l", 0.5, -1.2, -0.8 }, { 1.12, "l", 0.7, 0.5, -1.3 }, { THROW, "l", 0.6, -0.8, 0.5 }, { 1.6, "l", 0.5, -1.4, 0.2 }, { 2.2, "l", 0.55, -1.25, 0.1, hold = 0.5 }, { 2.95, "l", 0.8, 0.6, -0.9 }, { 3.4, "l", 1.15, 0.15, -0.9 }, { 3.65, "l", 1.1, 0.05, -0.9 }, { 3.88, "l", 0.35, 0.3, -1.6 }, { 4.12, "l", 0.3, 0.35, -1.6 }, { 4.28, "l", -0.3, 0.6, -1.05 },
			{ 4.5, "l", 0.6, -0.5, -0.6 }, { 4.9, "l", 0.6, -0.7, -0.5 }, { 5.1, "l", 0.9, 0.15, -0.8 }, { 5.45, "w", 0.55, HANDS.Y - 0.75, HANDS.Z - 0.2, hold = 0.42 }, { 6.2, "l", 0.6, -0.7, -0.9 }, { 6.5, "l", 0.6, -1.25, 0.1 }, { 9, "l", 0.6, -1.25, 0.1 },
		},
		seat = { { 4.3, 0 }, { 4.5, -1 }, { 10, -1 } }, air = { { 4.26, 4.5, 0.3 } },
	},
	show = { 20, 21 },
	cam = {
		{ 0, 17, 4.8, -1.6, -0.2, 4.9, -6.6, 57 }, { 0.9, 16, 4.2, -4, -0.2, 4.9, -6.2, 56 }, { 1.42, 13.5, 3.8, -9, 0, 5.2, -2, 56 }, { 1.85, 15, 3.2, -3, 0, 5, 7, 56 }, { 2.2, 17, 2.6, 7, 0, 5.4, 15.5, 50 }, { 2.5, 17.5, 2.2, 11, 0, 6.6, 20.5, 48 }, { 2.9, 16.5, 2.4, 7, 0.3, 4.8, 22, 46 },
		{ 3.35, 13, 2.5, -6, 0, 4.6, 14, 47 }, { 3.75, 10.5, 2.4, -15, 0, 4.4, 4, 54 }, { 4.1, 10.2, 2.6, -17.6, 0, 4.4, -4, 57 }, { 4.45, 11, 3.2, -17, 0, 4.4, -7, 57 }, { 4.9, 12.8, 4.2, -14, 0, 4.7, -8.4, 57 }, { 5.5, 13.4, 4.5, -11.6, 0, 4.2, -8.8, 54 }, { 6.0, 13.6, 4.6, -10.6, 0, 4.5, -8.6, 55 }, { 6.5, 13.8, 4.6, -10, 0, 4.7, -8.6, 55 }, { 7.6, 13.0, 4.5, -10, 0, 4.4, -8.8, 53 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		Kit.bound(v, t, OUT - 0.04, BEAT, hill(t, 1.8, 1.92, 2.12, 2.26), 1)
		Kit.bound(v, t, HOME, BEAT2, hill(t, 3.2, 3.32, 3.95, 4.08), 1)
		-- Хвосты метут: в поклоне и когда принёс.
		local wag = 0.34 * (hill(t, -1, 0, 1.2, 1.4) + hill(t, 4.7, 4.9, 9, 10))
		for i, n in { "TailA", "TailBL", "TailBR", "TailCL", "TailCR" } do
			v.add(n, 0, wag * sin(t * 15 - 0.25 * i), 0)
		end
		v.turn += V3(0, 0, 0.14 * wag * sin(t * 15 - 1))
		local fan = hill(t, 2.6, 2.75, 2.95, 3.2) + 1.2 * hill(t, 4.1, 4.22, 4.6, 4.9) -- веер на торможении
		v.add("TailA", 0.3 * fan, 0, 0)
		v.add("TailBL", 0.25 * fan, 0.25 * fan, 0)
		v.add("TailBR", 0.25 * fan, -0.25 * fan, 0)
		v.add("TailCL", 0.15 * fan, 0.5 * fan, 0)
		v.add("TailCR", 0.15 * fan, -0.5 * fan, 0)
		-- Дышит после бега.
		v.add("Chest", 0.035 * hill(t, 4.6, 4.8, 9, 10) * sin(t * 13), 0, 0)
		-- Гость отряхивается.
		local shake = hill(t, 4.98, 5.06, 5.25, 5.4)
		v.man.nod += V3(0, 0.4 * shake * sin(t * 34), 0)
		v.man.chest += V3(0, 0.12 * shake * sin(t * 34 - 0.6), 0)
		-- Ждёт зверя на носках, потом понял.
		v.man.at += V3(0, 0.06 * hill(t, 2.75, 2.95, 3.5, 3.65) * abs(sin(t * 9)), 0)
		-- Мяч тяжёл: руки просели. В конце снова дразнит мячом.
		v.man.at += V3(0, -0.05 * hill(t, GIVE, GIVE + 0.1, GIVE + 0.15, GIVE + 0.4), 0)
		v.hands.R = V3(0.12, 0, 0.22) * hill(t, 6.4, 6.6, 9, 10) * sin(t * 9)
	end,
	cues = {
		{ 0.5, function(c) Kit.snow(c, 0.7, -4, 5, 0.7, 6) end }, { 0.86, function(c) Kit.snow(c, -0.6, -4, 5, 0.7, 6) end }, { THROW, function() Sound.voice("storm_wolf", "puff", nil, 0.3) end },
		{ 1.45, function(c) Kit.snow(c, 0, 2, 12, 1.2, 13) Sound.voice("storm_wolf", "call", nil, 0.3) end }, { BOUNCE, function(c) Kit.snow(c, 2.8, 13, 8, 1, 9) Sound.play("land", 1.5, 0.3) end }, { CATCH, function() Sound.play("click", 0.9, 0.5) end },
		{ DOWN, function(c) Kit.snow(c, 0, 25, 14, 1.5, 14) end }, { 4.12, function(c) Kit.snow(c, 0, -3, 20, 1.8, 17) Sound.play("steam", 0.8, 0.5) end }, { 4.25, function(c) Kit.snow(c, 0, -7, 26, 2.2, 18) Fx.shake(0.6) Sound.play("snow_hit", 0.8, 0.7) end }, { 5.04, function(c) Kit.snow(c, 0, SIT, 14, 1.2, 12) end }, { 6.5, function() Sound.voice("storm_wolf", "big", nil, 0.3) end },
	},
}

local FIRST = V3(2.8, R, 13) -- первый отскок
local GRAB = V3(-0.36, 11.8, 23.2) -- где пасть ловит: снято по кадрам
local HEAP = { { 0.1, -13.1, 1.5, 0.4 }, { -0.5, -11.9, 1.15, 2.2 }, { 1.5, -12.0, 0.9, 4.0 }, { -1.9, -13.6, 0.95, 5.2 } } -- снег на госте: x, z, размер, поворот
local BITS: { any } = {}
Props.spray(BITS, 1.44, 0.4, 3.2, 0, -1, 10, 12, 0.6)
for i = 0, 1 do
	Props.spray(BITS, 1.92 + 0.2 * i, 0, 5 + 5 * i, 0, -1, 4, 9, 0.55)
end
for i = 0, 2 do
	Props.spray(BITS, 3.25 + 0.3 * i, 0, 21 - 7 * i, 0, 1, 4, 9, 0.6)
end
for _, k in { { DOWN - 0.02, 0, 26, 0, 1, 12, 14, 0.8, 2 }, { 2.8, 0.6, 27, -0.5, 1, 10, 14, 0.8, 2.2 }, { 4.12, 0, -5, 0, -1, 16, 19, 0.8, 1.9 }, { 4.22, 0, -7, 0, -1, 22, 20, 1.0, 1.7 }, { 4.32, 0, -8.5, 0, -1, 16, 15, 0.9, 2.4 } } do
	Props.spray(BITS, k[1], k[2], k[3], k[4], k[5], k[6], k[7], k[8], k[9])
end
-- Волк ещё поворачивается: гость достал мяч из-за спины, подкидывает и ловит, волк следит.
local DIP = 0.12
function WAY.idle(c: Cuddle.Scene, v: any, u: number)
	local own = c.own
	Kit.wait(c, v, u, { R = V3(0.1, -1.35, 0.7), bob = 0.03, hz = 2, sway = 0.1 })
	if not own.toss and u > 0.08 and c.left > 0.5 then
		own.toss, own.up, own.long = u, nil, math.clamp(c.left - DIP - 0.1, 0.28, 0.54)
	end
	-- Ладонь выше: мяч лежит на ней.
	local move = V3(-0.05, 0.75, 0.25) * ease(u / 0.2) * ease(c.left / 0.2)
	own.fly = nil
	if own.toss then
		local s, land = u - own.toss, DIP + own.long
		move += V3(0, -0.38 * hill(s, 0, DIP * 0.7, DIP * 0.7, DIP + 0.06) + 0.35 * hill(s, DIP - 0.04, DIP + 0.05, DIP + 0.1, land - 0.05) - 0.36 * hill(s, land - 0.03, land + 0.06, land + 0.06, land + 0.2), 0)
		v.man.at += V3(0, -0.1 * hill(s, 0, DIP * 0.7, DIP * 0.7, DIP + 0.08) - 0.1 * hill(s, land - 0.02, land + 0.07, land + 0.07, land + 0.22), 0)
		own.fly = if s > DIP and s < land then (s - DIP) / own.long else nil
		if s > land + 0.14 then
			own.toss = nil
		end
	end
	v.hands.R += (c.base.Rotation * CFrame.Angles(0, v.man.turn.Y, 0)):VectorToWorldSpace(move)
	local head = c.doll.at.Head
	if c.see and head then -- провожает мяч глазами
		v.gaze = head.Position:Lerp(c.see, 0.85 * ease(u / 0.2) * ease(c.left / 0.3))
	end
end
function WAY.begin(c: Cuddle.Scene)
	local own = c.own
	own.ball, own.cap, own.heap = Props.new(c, "yard_ball"), Props.new(c, "hp1_cap"), {}
	for i = 1, #HEAP do
		own.heap[i] = Props.new(c, "hp1_heap")
	end
	Props.bits(c, BITS)
end
function WAY.also(c: Cuddle.Scene, t: number)
	local own, base = c.own, c.base
	local left, right = Props.palm(c, "Left"), Props.palm(c, "Right")
	local mouth = CF(Cuddle.on(c, "Head", MOUTH)) * c.doll.at.Head.Rotation
	-- Мяч: ладонь, полёт, отскок, пасть, ладони.
	local at: CFrame? = nil
	if t < THROW then
		if right then
			at = right * CF(0, -R - 0.1, 0)
			if own.fly then -- подкинул: из ладони вверх и в неё же
				local k: number, lay = own.fly, at :: CFrame
				at = CF(((own.up or lay.Position) :: Vector3):Lerp(lay.Position, k) + V3(0, G / 2 * own.long * own.long * k * (1 - k), 0)) * CFrame.Angles(k * 5, 0, 0) * lay.Rotation
			else
				own.up = (at :: CFrame).Position
			end
			c.see = (at :: CFrame).Position
			own.from, own.turn = base:PointToObjectSpace((at :: CFrame).Position), base.Rotation:Inverse() * (at :: CFrame).Rotation
		end
	elseif t < CATCH and own.from then
		local a: Vector3, b, u, time = own.from :: any, FIRST, t - THROW, BOUNCE - THROW
		if t >= BOUNCE then
			a, b, u, time = FIRST, GRAB, t - BOUNCE, CATCH - BOUNCE
		end
		at = base * CF(a + Props.throw(a, b, time) * u - V3(0, G / 2 * u * u, 0)) * CFrame.Angles((t - THROW) * 14, 0, 0) * own.turn
		own.free = at
	elseif own.free then
		own.held = own.held or mouth:ToObjectSpace(own.free)
		local held: CFrame = own.held
		local bitten = mouth * held:Lerp(CF(0, -0.15, -0.3) * held.Rotation, ease((t - CATCH) / 0.1))
		at = bitten
		if t > GIVE + 0.06 then
			if left and right then
				local palms = CF((left.Position + right.Position) / 2 + V3(0, R + 0.1, 0))
				own.gave = own.gave or palms:ToObjectSpace(bitten)
				at = palms * (own.gave :: CFrame):Lerp((own.gave :: CFrame).Rotation, ease((t - GIVE - 0.06) / 0.14))
				at = (at :: CFrame):Lerp(CF(right.Position + V3(0, R + 0.12, 0)) * (at :: CFrame).Rotation, ease((t - 5.98) / 0.22)) -- и снова в одной руке
			else
				at = nil
			end
		end
	end
	if at then
		Props.put(own.ball, at, K)
	else
		Props.drop(own.ball)
	end
	-- Снежная куча: прилетела с волной, осыпалась, когда гость отряхнулся.
	local skull = c.man and (c.double :: any).model.Head.CFrame :: CFrame?
	for i, k in HEAP do
		local from = HIT - 0.05 + 0.03 * i
		local u, fall = ease((t - from) / 0.12), ease((t - 5.02 - 0.04 * i) / 0.3)
		if t < from or not skull then
			Props.hide(own.heap[i])
		else
			Props.put(own.heap[i], base * CF(k[1] * (1 + 0.3 * fall), -0.1 - 0.35 * fall, -8 + (k[2] + 8) * u) * CFrame.Angles(0, k[4], 0), k[3] * (0.3 + 0.7 * u) * (1 - 0.5 * fall) * (1 + 0.12 * hill(t, from + 0.1, from + 0.14, from + 0.15, from + 0.35)))
		end
	end
	-- Шапка снега: села на макушку, слетела, когда отряхнулся.
	local off = max(0, t - 5.12)
	if t < HIT + 0.05 or not skull then
		Props.hide(own.cap)
	elseif off == 0 then
		Props.put(own.cap, skull * CF(0, 0.5 + 0.12 * sin(pi * min(1, (t - HIT - 0.05) / 0.2)), 0), 0.95 * max(0.1, ease((t - HIT - 0.05) / 0.08)))
		own.crown = base:PointToObjectSpace(own.cap.at.Position)
	elseif own.crown then
		local q = own.crown + V3(3.4, 6, 1) * off - V3(0, G / 2 * off * off, 0)
		Props.put(own.cap, base * CF(q.X, max(q.Y, 0.1), q.Z) * CFrame.Angles(min(off, 0.45) * 9, 0, -min(off, 0.45) * 7), 0.95)
	end
end
return WAY
