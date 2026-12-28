--!strict
-- Удильщик. Рыбак: дразнит гостя огоньком, как котёнка ниткой, и ждёт, пока тот вцепится.
-- Главный миг: гость болтается на удочке высоко над снегом, а рыба хвастает уловом во все зубы. Отпустил, подставил подбородок и надел гостю огонёк, как шапку.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local hill, ease = Cuddle.hill, Cuddle.ease

local OF: Cuddle.Species = {
	soft = { TailFan = { V3(0, 1, 2), 2.4, 0.35, 24, 0.5 } },
	legs = {}, toe = 0, paw = 0, hull = {}, poles = {}, spine = { "Head" },
}
local LAMP, PINK = Color3.fromHex("D8FF3A"), Color3.fromHex("FF9AD5")
local LURE = V3(0, 5.6, -4.6)
-- Удочка: { миг, комель, кончик, вбок }.
local function rod(bones: any, list: { any })
	local one, two = {}, {}
	for _, k in list do
		table.insert(one, { k[1], k[2], k[4] or 0, 0 })
		table.insert(two, { if k[1] > 0 then k[1] + 0.05 else 0, k[3], 0.6 * (k[4] or 0), 0 })
	end
	bones.Rod1, bones.Rod2 = one, two
end
-- Плывёт на месте: плавники гребут, хвост водит из стороны в сторону.
local function swim(v: any, t: number, pull: number)
	local w = t * 5.2
	v.add("Tail1", 0, 0.1 * pull * sin(w), 0)
	v.add("Tail2", 0, 0.16 * pull * sin(w - 0.7), 0)
	v.add("TailFan", 0, 0.24 * pull * sin(w - 1.4), 0)
	for _, s in { -1, 1 } do
		v.add(if s < 0 then "FinAL1" else "FinAR1", 0.1 * sin(w), 0.3 * s * pull * sin(w + 0.6), 0.25 * s * pull * sin(w))
	end
	v.add("FinB", 0, 0.1 * sin(w - 0.4), 0)
	v.add("FinC", 0, 0.1 * sin(w - 0.8), 0)
	v.body += V3(0, 0.12 * sin(t * 2.3), 0)
end
local function sparks(c: Cuddle.Scene, count: number, speed: number)
	Fx.burst(CF(Cuddle.on(c, "Rod2", LURE)), count, { color = LAMP, color2 = Color3.new(1, 1, 1), size = 0.6, life = 0.5, speed = speed, spread = 180, glow = 1 })
end

local BOOP, GRAB, UP, FREE, CHIN, HAT = 2.35, 3.0, 3.6, 6.05, 6.95, 8.4
local Z = -8.9
local bones: { [string]: { Cuddle.Key } } = {
	Head = { { 0, 0 }, { 0.8, 0.08 }, { BOOP, 0.1 }, { GRAB, -0.05 }, { GRAB + 0.2, -0.12 }, { UP, 0.2 }, { FREE - 0.4, 0.15 }, { FREE, 0 }, { CHIN, 0.12 }, { 8, 0.15 }, { HAT, -0.05 }, { 12, -0.05 } },
	Jaw = {
		{ 0, 0.26 }, { 1.1, 0.26 }, { 1.45, 0.1 }, { 1.7, 0.26 }, { 1.9, 0.08 }, { 2.15, 0.26 }, { BOOP, 0.05 }, { 2.6, 0.24 }, { GRAB, 0.28 }, { GRAB + 0.25, 0.3 }, { UP, -0.12 }, { 4.2, 0.05 }, { 4.7, -0.1 }, { 5.3, 0.05 }, { FREE - 0.3, 0.2 },
		{ CHIN, 0.28 }, { 7.6, 0.16 }, { 8.1, 0.27 }, { HAT + 0.3, 0.22 }, { HAT + 0.55, -0.02 }, { 12, 0 },
	},
}
rod(bones, {
	{ 0, 0, 0 }, { 0.5, 0, 0 }, { 1.05, -0.56, 0.42 }, { 1.28, -0.58, 0.44 }, { 1.45, -0.42, 0.34, -0.34 }, { 1.72, -0.58, 0.44 }, { 1.9, -0.42, 0.34, 0.34 }, { 2.15, -0.45, 0.3 }, { BOOP, -0.9, 0.8 }, { BOOP + 0.14, -0.4, 0.35 }, { 2.75, -0.62, 0.5 },
	{ GRAB, -0.85, 0.85 }, { GRAB + 0.28, -0.88, 0.78 }, { UP, -0.75, 0.95 }, { UP + 0.25, -0.95, 1.05 }, { UP + 0.5, -0.8, 0.98 }, { 5.5, -0.85, 1.0 }, { FREE - 0.05, -0.95, 0.75 }, { FREE + 0.2, -0.3, 0.2 }, { CHIN, 0.05, -0.1 }, { 7.9, 0, 0 }, { HAT, -0.5, 0.3 }, { HAT + 0.2, -0.65, 0.21 }, { 12, -0.65, 0.21 },
})
local WAY: Cuddle.Way = {
	id = "toxic_angler", long = 10.1, of = OF, spot = V3(-0.5, -16.5, 0), quick = { { GRAB - 0.15, UP + 0.3 }, { FREE - 0.1, FREE + 0.2 } }, leave = { { 0.7, 3, nil :: any, 3 }, { 3, 6.4, nil :: any, 6.6 }, { 6.6, 10.1, nil :: any, 10.1 } }, show = { 8.7, 11 },
	body = {
		{ 0, 0, 0, 0 }, { 1.1, 0, 0.1, -0.1 }, { BOOP, 0, 0.1, -0.1 }, { GRAB, 0, 0, 0 }, { GRAB + 0.28, 0, 0, -0.15 }, { UP, 0, 2.3, 0.7 }, { UP + 0.3, 0, 1.9, 0.5 }, { 5.4, 0, 2.1, 0.5 }, { FREE - 0.05, 0, -0.1, 0 }, { FREE + 0.3, 0, 0.4, 0.4 }, { CHIN, 0, -0.1, -1.0 }, { 8, 0, -0.05, -1.0 }, { HAT, 0, 0.1, 0.1 }, { 12, 0, 0.1, 0.1 },
	},
	turn = {
		{ 0, 0 }, { 1.45, 0, -0.12, 0.05 }, { 1.9, 0, 0.12, -0.05 }, { 2.2, 0, 0 }, { GRAB, -0.05 }, { GRAB + 0.28, -0.1 }, { UP, 0.3 }, { UP + 0.3, 0.16 }, { 4.35, 0.2, 0.42, 0.06 }, { 4.95, 0.2, -0.32, -0.06 }, { 5.45, 0.18, 0 }, { FREE - 0.05, 0 }, { FREE + 0.3, 0.08 }, { CHIN, 0.14 }, { 8, 0.18, 0, 0.08 }, { HAT, 0.1 }, { 12, 0.1, 0, 0 },
	},
	bones = bones, eyes = { { 0, 0 }, { 7.2, 0 }, { 7.22, 1 }, { 8.1, 1 }, { 8.12, 0 } }, feet = {},
	man = {
		at = {
			{ 0, -0.5, -0.03, -16.5 }, { 0.95, 0, -0.08, Z }, { 1.3, 0, -0.1, Z }, { 1.45, 0.15, -0.2, Z + 0.1 }, { 1.75, 0, -0.1, Z }, { 1.92, -0.15, -0.2, Z + 0.1 }, { 2.15, 0, -0.1, Z }, { BOOP, 0, -0.12, Z }, { BOOP + 0.12, 0, -0.3, Z - 0.3 }, { 2.78, 0, -0.7, Z - 0.1 }, { GRAB - 0.02, 0, 0.35, Z + 0.35 }, { GRAB + 0.2, 0, 0, Z + 0.6 },
			{ FREE - 0.05, 0, 0, Z + 1.3 }, { FREE + 0.12, 0, -0.55, Z + 1.25 }, { FREE + 0.45, 0, -0.06, Z + 1.3 }, { CHIN - 0.1, 0, -0.2, -6.75 }, { 8.05, 0, -0.2, -6.75 }, { HAT + 0.2, 0, -0.14, -7 }, { 12, 0, -0.08, -7 },
		},
		turn = {
			{ 0, -0.13, pi, 0 }, { 0.95, 0.05, pi - 0.45, 0 }, { 1.45, -0.12, pi - 0.65, -0.1 }, { 1.75, 0, pi - 0.45, 0 }, { 1.92, -0.12, pi - 0.25, 0.1 }, { 2.2, 0, pi - 0.45, 0 }, { BOOP + 0.12, 0.22, pi - 0.45, 0 }, { 2.78, -0.15, pi - 0.3, 0 }, { GRAB, 0.05, pi - 0.3, 0 }, { UP, 0, pi - 0.6, 0 }, { UP + 0.5, 0, pi - 1.35, 0 }, { 5.4, 0, pi - 1.35, 0 }, { 5.9, 0, pi - 0.6, 0 },
			{ FREE + 0.12, -0.15, pi - 0.4, 0 }, { FREE + 0.45, 0.05, pi - 0.3, 0 }, { CHIN - 0.1, 0.22, pi - 0.45, 0 }, { 8, 0.22, pi - 0.5, 0 }, { HAT + 0.3, 0.05, pi - 0.85, 0 }, { 12, 0.05, pi - 0.95, 0 },
		},
		chest = { { 0, -0.05 }, { 1.45, -0.1, -0.2 }, { 1.92, -0.1, 0.2 }, { 2.2, 0.05 }, { BOOP + 0.12, 0.15 }, { 2.78, -0.3 }, { GRAB, 0.1 }, { UP, 0.1 }, { 5.7, 0.05 }, { FREE + 0.12, -0.35 }, { FREE + 0.45, 0.05 }, { CHIN, -0.05 }, { HAT + 0.3, 0.08 }, { 12, 0.05 } },
		nod = { { 0, 0.2 }, { 1.0, 0.1 }, { BOOP - 0.1, 0.15 }, { BOOP + 0.12, 0.35 }, { 2.78, 0.3 }, { GRAB, 0.4 }, { UP + 0.3, 0.2 }, { 5.6, -0.2 }, { FREE + 0.45, 0.2 }, { CHIN, 0.1 }, { HAT - 0.1, 0.25 }, { HAT + 0.25, -0.12 }, { HAT + 0.6, 0.12, 0, 0.14 }, { 9.4, 0.12, 0, -0.14 }, { 12, 0.12, 0, 0.1 } },
		gaze = { { 0, "Rod2", 0, 6, -4.6, hold = 2.7 }, { 3.7, "w", -11, 6, -15, hold = 0.7 }, { 4.8, "Head", 0, 4.4, -2, hold = 0.6 }, { 6.4, "Head", 0, 4.4, -1.6, hold = 0.7 }, { 7.5, "w", -11, 5, -13, hold = 0.5 }, { HAT + 0.4, "w", -8, 4.6, -13, hold = 3 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 1.05, "r", 0.8, -0.3, -0.6 }, { 1.44, "r", -0.45, 0.75, -1.3 }, { 1.7, "r", 0.6, -0.5, -0.8 }, { 2.2, "r", 0.6, -0.9, -0.7 }, { BOOP + 0.12, "r", 1.0, 0.3, -0.5 }, { 2.78, "r", 0.5, -1.5, 0.3 }, { GRAB, "Rod2", -0.05, 4.77, -3.93, n = V3(-1, 0, -0.3), up = 0.03, hold = FREE - GRAB - 0.05 },
			{ FREE + 0.12, "r", 1.1, -0.4, -0.3 }, { CHIN - 0.3, "r", 0.6, -0.7, -1.0 }, { CHIN, "Jaw", -0.4, 2.4, -3.15, n = V3(-0.67, -0.35, -0.66), up = 0.05 }, { CHIN + 0.25, "Jaw", -0.4, 2.08, -2.97, n = V3(-0.69, -0.39, -0.61), up = 0.05 }, { CHIN + 0.5, "Jaw", -0.4, 2.4, -3.15, n = V3(-0.67, -0.35, -0.66), up = 0.05 }, { CHIN + 0.75, "Jaw", -0.4, 2.08, -2.97, n = V3(-0.69, -0.39, -0.61), up = 0.05 }, { CHIN + 1.0, "Jaw", -0.4, 2.4, -3.15, n = V3(-0.67, -0.35, -0.66), up = 0.05 },
			{ HAT, "r", 0.75, -0.8, -0.5 }, { HAT + 0.6, "r", 0.75, -1.3, 0.05 }, { 12, "r", 0.75, -1.3, 0.05 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 1.05, "l", 0.8, -0.3, -0.6 }, { 1.7, "l", 0.6, -0.5, -0.8 }, { 1.91, "l", -0.45, 0.75, -1.3 }, { 2.2, "l", 0.6, -0.9, -0.7 }, { BOOP + 0.12, "l", 1.0, 0.3, -0.5 }, { 2.78, "l", 0.5, -1.5, 0.3 }, { GRAB + 0.02, "Rod2", 0.05, 5.0, -3.93, n = V3(1, 0, -0.3), up = 0.03, hold = FREE - GRAB - 0.07 },
			{ FREE + 0.12, "l", 1.1, -0.4, -0.3 }, { CHIN - 0.25, "l", 0.6, -0.7, -1.0 }, { CHIN + 0.04, "Jaw", 0.4, 2.08, -2.97, n = V3(0.69, -0.39, -0.61), up = 0.05 }, { CHIN + 0.29, "Jaw", 0.4, 2.4, -3.15, n = V3(0.67, -0.35, -0.66), up = 0.05 }, { CHIN + 0.54, "Jaw", 0.4, 2.08, -2.97, n = V3(0.69, -0.39, -0.61), up = 0.05 }, { CHIN + 0.79, "Jaw", 0.4, 2.4, -3.15, n = V3(0.67, -0.35, -0.66), up = 0.05 }, { CHIN + 1.04, "Jaw", 0.4, 2.08, -2.97, n = V3(0.69, -0.39, -0.61), up = 0.05 },
			{ HAT, "l", 0.8, -0.3, -0.6 }, { HAT + 0.35, "l", 1.15, 0.5, -0.45 }, { 9.5, "l", 1.2, 0.6, -0.4 }, { 12, "l", 1.15, 0.5, -0.45 },
		},
		air = { { GRAB - 0.06, FREE, 0 } },
	},
	cam = {
		{ 0, -15.18, 9.52, -12.6, 2.33, 5.46, -5.65, 59.43 }, { 1.1, -11.55, 8.78, -8.03, 2.23, 5.58, -7.1, 56.8 }, { 1.85, -8.79, 9.71, -12.04, -0.82, 5.92, -6.55, 61.02 }, { 2.6, -8.86, 7.77, -14.49, 0.39, 5.36, -6.71, 60.01 }, { 3.1, -10.12, 5.85, -15.68, -0.32, 5.05, -7.04, 51.4 }, { UP + 0.1, -6.55, 4.89, -14.72, -0.18, 8.1, -6.19, 62 }, { 4.5, -10.46, 6.73, -11.47, -0.32, 8.5, -5.23, 62.5 }, { 5.3, -10.99, 5.39, -4.99, -0.09, 8.2, -5.92, 60 }, { 6.3, -12.05, 3.92, -2.03, -0.57, 5.62, -3.6, 59.34 }, { 7.3, -12.3, 4.49, -4.78, 0.16, 6.19, -5.19, 59 }, { HAT + 0.1, -12.12, 7.53, -12.88, -0.4, 5.31, -5.94, 55.09 }, { 9.3, -9.32, 4.62, -14.16, 0.39, 5.37, -6.59, 62 }, { 10.1, -7.12, 4.59, -14.41, -0.03, 4.59, -5.51, 58.78 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		swim(v, t, 1 + 1.6 * hill(t, GRAB, GRAB + 0.3, UP, 4) + 0.6 * hill(t, 6.9, 7.2, 8, 8.3) + 0.8 * hill(t, HAT + 0.2, HAT + 0.5, 11, 12))
		-- Огонёк качается, как поплавок.
		local free = 1 - hill(t, GRAB - 0.1, GRAB, FREE, FREE + 0.2) - hill(t, HAT, HAT + 0.2, 13, 14)
		v.add("Rod2", 0.05 * free * sin(t * 4.1), 0.09 * free * sin(t * 3.1), 0)
		-- Хвастает: удочка пружинит под уловом.
		local show = hill(t, UP, UP + 0.3, 5.4, 5.8)
		v.add("Rod2", 0.06 * show * sin((t - UP) * 9), 0, 0)
		v.add("Jaw", -0.05 * show * abs(sin(t * 12)), 0, 0)
		-- Мурчит всем телом.
		local purr = hill(t, CHIN, CHIN + 0.2, 8, 8.2)
		v.turn += V3(0, 0, 0.035 * purr * sin(t * 9))
		v.add("Head", 0.02 * purr * sin(t * 40), 0, 0)
		-- Щёлкает зубами от удовольствия.
		v.add("Jaw", 0.1 * hill(t, HAT + 0.7, HAT + 0.8, 9.6, 9.9) * abs(sin(t * 7)), 0, 0)
		if (purr > 0.5 or t > HAT + 0.3) and (c.mark.lit or 0) < t then
			c.mark.lit = t + 0.22
			sparks(c, 1, 4)
		end
	end,
	after = function(c: Cuddle.Scene, v: any, t: number)
		-- Улов висит под удочкой и отстаёт от её замаха.
		local man: any = c.man
		-- Шапка: гость встаёт ровно под огонёк.
		local under = ease((t - HAT + 0.15) / 0.3)
		if under > 0 then
			local bell, at = c.base:PointToObjectSpace(Cuddle.on(c, "Rod2", V3(0, 6, -4.42))), v.man.at :: Vector3
			v.man.at = at:Lerp(V3(bell.X, at.Y, bell.Z), under)
		end
		local k = ease((t - GRAB + 0.04) / 0.14) * (1 - ease((t - FREE + 0.06) / 0.12))
		if k <= 0 then
			return
		end
		local f = (t - UP) * 5.4
		local on = hill(t, UP - 0.1, UP + 0.3, 5.5, FREE)
		local side, back = -0.3 * on * sin(f), 0.35 * hill(t, GRAB + 0.2, UP - 0.1, UP, UP + 0.4) + 0.1 * on * cos(f)
		local grip = c.base:PointToObjectSpace(Cuddle.on(c, "Rod2", V3(0, 4.85, -4.62)))
		local hip = grip + (A(back, 0, side) * V3(0, -3.25, 0))
		local at = hip - V3(0, man.stand - 0.09, 0)
		v.man.at = (v.man.at :: Vector3):Lerp(V3(at.X, math.max(at.Y, -0.5), at.Z), k)
		v.man.turn += V3(-back, 0, -side) * k
		local kick = 0.7 * on * sin(f - 0.6)
		v.hang = { k = k, L = V3(-0.45, -2.0 + 0.12 * abs(kick), 0.3 - kick), R = V3(0.45, -2.0 + 0.12 * abs(kick), 0.3 + 0.8 * kick) }
	end,
	cues = {
		{ 1.0, function(c: Cuddle.Scene) sparks(c, 5, 7) Sound.play("near", 2.1, 0.35) end }, { 1.42, function() Sound.play("step", 1.6, 0.35) end }, { 1.88, function() Sound.play("step", 1.8, 0.35) end },
		{ BOOP, function(c: Cuddle.Scene) sparks(c, 8, 9) Sound.play("boing", 1.7, 0.45) end },
		{ GRAB, function(c: Cuddle.Scene) sparks(c, 6, 8) Sound.play("chomp", 1.5, 0.4) end }, { GRAB + 0.15, function() Sound.play("creak", 1.2, 0.45) end },
		{ UP - 0.1, function(c: Cuddle.Scene) Kit.snow(c, 0, Z + 0.6, 12, 1.4, 12) Fx.shake(0.15) Sound.play("boing", 0.7, 0.5) end }, { UP + 0.35, function() Sound.voice("toxic_angler", "soft", nil, 0.4) end }, { 4.4, function() Sound.play("creak", 1.6, 0.3) end }, { 5.0, function() Sound.play("creak", 1.7, 0.3) end },
		{ FREE + 0.06, function(c: Cuddle.Scene) Kit.snow(c, 0, Z + 1.3, 9, 1.2, 10) Sound.play("snow_hit", 1.2, 0.45) end },
		{ CHIN + 0.15, function() Sound.voice("toxic_angler", "soft", nil, 0.35) end }, { 7.7, function() Sound.voice("toxic_angler", "soft", nil, 0.35) end },
		{ HAT + 0.12, function(c: Cuddle.Scene) sparks(c, 14, 11) Sound.play("near", 2.4, 0.4) end }, { HAT + 0.8, function() Sound.play("click", 0.9, 0.35) end }, { HAT + 1.25, function() Sound.play("click", 0.85, 0.35) end },
	},
}
local kit: any = WAY
kit.kit = { rod = rod, swim = swim, sparks = sparks, LAMP = LAMP, PINK = PINK }
return WAY
