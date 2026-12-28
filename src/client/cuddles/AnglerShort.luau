--!strict
-- Короткие встречи с удильщиком: шнурок от лампы и чистка зубов.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local full: any = require(script.Parent.Angler)
local kit = full.kit

local V3, CF = Vector3.new, CFrame.new
local sin, pi, abs = math.sin, math.pi, math.abs
local hill = Cuddle.hill
local OF: Cuddle.Species = full.of
local Z = -8.9
local CORD = { n = V3(1, 0, -0.3), up = 0.03 }
local function cord(t: number, y: number, hold: number?): any
	return { t, "Rod2", 0.04, y, -3.93, n = CORD.n, up = CORD.up, hold = hold }
end

-- Шнурок. Дёрнул за щупальце, щёлк: свет погас, и рыба выключилась вместе с ним. Дёрнул ещё раз: включилась.
local OFF, FLOP, ON = 1.4, 1.95, 3.65
local LAMP: Cuddle.Way = {
	id = "toxic_angler", long = 5.5, come = 0.7, of = OF, spot = V3(-0.5, -16.5, 0), quick = { { OFF - 0.05, FLOP + 0.2 }, { ON - 0.05, ON + 0.5 } }, leave = { { 0.7, 5.5, nil :: any, 5.5 } },
	body = { { 0, 0, 0, 0 }, { 1, 0, 0.1, 0 }, { OFF, 0, 0, 0 }, { FLOP, 0, -1.75, 0.2, snap = true } :: any, { FLOP + 0.14, 0, -1.55, 0.2 }, { FLOP + 0.28, 0, -1.72, 0.2 }, { ON, 0, -1.72, 0.2 }, { ON + 0.2, 0, 1.5, 0.9 }, { ON + 0.5, 0, 0.5, 0.7 }, { 4.6, 0, 0.1, 0.1 }, { 7, 0, 0.1, 0 } },
	turn = { { 0, 0 }, { OFF, 0 }, { FLOP, -0.06, 0, 0.42, snap = true } :: any, { FLOP + 0.14, 0, 0, 0.36 }, { FLOP + 0.28, -0.05, 0, 0.42 }, { ON, -0.05, 0, 0.42 }, { ON + 0.2, 0.35, 0, -0.2 }, { ON + 0.5, 0.1, 0.12, 0.08 }, { 4.6, -0.05, 0, 0 }, { 7, -0.05, 0, 0 } },
	bones = {
		Head = { { 0, 0 }, { OFF, 0.05 }, { FLOP, -0.12 }, { ON, -0.12 }, { ON + 0.18, 0.3 }, { ON + 0.6, 0.05 }, { 4.6, -0.08, 0, 0.12 }, { 7, -0.05, 0, -0.1 } },
		Jaw = { { 0, 0.26 }, { OFF, 0.26 }, { OFF + 0.15, 0.1 }, { FLOP, -0.1 }, { FLOP + 0.14, 0.12 }, { ON, 0.05 }, { ON + 0.18, -0.3 }, { ON + 0.7, -0.05 }, { 4.5, 0.26 }, { 7, 0.24 } },
		FinB = { { 0, 0 }, { OFF, 0 }, { FLOP, -0.5 }, { ON, -0.5 }, { ON + 0.15, 0.3 }, { 4.4, 0 }, { 7, 0 } },
	},
	eyes = { { 0, 0 }, { OFF + 0.06, 0 }, { OFF + 0.08, 1 }, { ON, 1 }, { ON + 0.02, 0 }, { 4.7, 0 }, { 4.72, 1 }, { 5.2, 1 }, { 5.22, 0 } }, feet = {},
	man = {
		at = { { 0, -0.5, -0.03, -16.5 }, { 0.8, 0, -0.06, Z + 0.35 }, { OFF, 0, -0.35, Z + 0.35 }, { OFF + 0.2, 0, -0.1, Z + 0.3 }, { FLOP, 0, -0.1, Z - 0.1 }, { FLOP + 0.18, 0, -0.3, Z - 0.8 }, { 2.6, 0, -0.06, Z - 0.8 }, { 3.2, -0.5, -0.3, Z + 0.9 }, { ON, -0.5, -0.45, Z + 0.8 }, { ON + 0.3, -0.5, -0.4, Z - 0.4 }, { 4.3, -0.3, -0.06, Z + 0.3 }, { 7, -0.3, -0.06, Z + 0.5 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.8, 0.05, pi - 0.45, 0 }, { FLOP, -0.05, pi - 0.45, 0 }, { FLOP + 0.18, 0.2, pi - 0.5, 0 }, { 2.4, 0.05, pi - 1.1, 0 }, { 2.75, 0.05, pi - 1.1, 0 }, { 3.2, -0.2, pi - 0.5, 0 }, { ON, -0.2, pi - 0.45, 0 }, { ON + 0.3, 0.28, pi - 0.6, 0 }, { 4.3, 0, pi - 0.7, 0 }, { 7, 0, pi - 0.8, 0 } },
		chest = { { 0, -0.05 }, { OFF - 0.1, 0.05 }, { OFF, -0.15 }, { FLOP + 0.18, 0.15 }, { 2.5, 0.05, 0.1 }, { 3.2, -0.12 }, { ON, -0.18 }, { ON + 0.3, 0.2 }, { 4.4, 0 }, { 7, 0.05 } },
		nod = { { 0, 0.2 }, { 1, 0.15 }, { OFF, 0 }, { FLOP, -0.35 }, { 2.35, 0, 0, 0.2 }, { 2.75, 0, 0, -0.15 }, { 3.2, -0.25 }, { ON, -0.2 }, { ON + 0.3, 0.3 }, { 4.35, -0.1 }, { 4.7, -0.15, 0, 0.15 }, { 5.1, -0.1, 0, -0.15 }, { 7, 0, 0, 0 } },
		gaze = { { 0, "Rod2", 0, 6, -4.6, hold = 1.2 }, { FLOP - 0.1, "Head", 0, 4, -2, hold = 0.2 }, { 2.35, "w", -11, 5, -15, hold = 0.4 }, { 3.0, "Head", 0, 4, -2, hold = 1.2 }, { 4.8, "w", -9, 5, -14, hold = 2 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, cord(1.1, 4.75), cord(OFF, 4.75, 0.02), { OFF + 0.25, "r", 0.7, 0.2, -0.9 }, { FLOP + 0.15, "r", 1.0, 0.1, -0.4 }, { 2.4, "r", 0.95, -0.35, -0.75 }, { 2.75, "r", 0.95, -0.35, -0.75 }, cord(3.3, 4.8), cord(ON, 4.8, 0.02), { ON + 0.25, "r", 1.1, 0.8, -0.2 }, { 4.3, "r", 0.6, -1.0, -0.5 }, { 4.8, "r", 0.75, -1.3, 0.05 }, { 7, "r", 0.75, -1.3, 0.05 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 1.1, "l", 0.7, -0.9, -0.5 }, { OFF, "l", 0.8, -0.7, -0.4 }, { FLOP + 0.15, "l", 1.0, 0.1, -0.4 }, { 2.4, "l", 0.95, -0.35, -0.75 }, { 2.75, "l", 0.95, -0.35, -0.75 }, { 3.3, "l", 0.9, -0.6, 0.3 }, { ON, "l", 0.9, -0.6, 0.3 }, { ON + 0.25, "l", 1.1, 0.8, -0.2 }, { 4.35, "l", 0.7, 0.2, -0.8 }, { 4.8, "l", 0.7, 0.8, -0.7 }, { 7, "l", 0.7, 0.8, -0.7 } },
	},
	cam = {
		{ 0, -15.29, 9.73, -17.2, 0.58, 5.19, -5.85, 62 }, { 1.0, -11.69, 7.34, -9.08, -0.13, 4.96, -6.59, 53 }, { FLOP, -9.95, 3.43, -11.58, -0.06, 4.39, -6.48, 57.64 }, { 2.58, -9.2, 3.94, -14.78, -0.15, 4.44, -6.71, 55.45 }, { 3.2, -9.47, 1.67, -11.69, 0.07, 3.83, -6.68, 49.41 }, { ON + 0.25, -10.65, 2.32, -13.38, 0, 5.6, -6.2, 58 }, { 4.6, -8.59, 4.46, -15.67, -0.43, 5.07, -6.63, 57.23 }, { 5.5, -8.07, 3.9, -15.06, -0.07, 4.5, -6.86, 56.68 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local dead = t > OFF and t < ON
		kit.swim(v, t, if dead then 0.08 else 1 + 1.6 * hill(t, ON, ON + 0.1, 4.2, 4.6))
		-- Погас: огонёк тёмный, со щелчком и без ни одного намёка.
		if dead ~= c.mark.dead then
			c.mark.dead = dead
			for _, p in c.rig.model:GetDescendants() do
				if p:IsA("BasePart") and p.Name == "Glow" then
					c.mark.lime = c.mark.lime or p.Color
					p.Color = if dead then Color3.fromRGB(70, 74, 84) else c.mark.lime
				end
			end
		end
		-- Включилась: дрожит и искрит, как провод.
		local buzz = hill(t, ON, ON + 0.05, ON + 0.5, 4.4)
		v.turn += V3(0, 0, 0.05 * buzz * sin(t * 40))
		if buzz > 0.3 and (c.mark.z or 0) < t then
			c.mark.z = t + 0.1
			kit.sparks(c, 2, 9)
		end
		v.add("FinAL1", 0, 0, -0.5 * hill(t, OFF, FLOP, ON - 0.02, ON + 0.1))
		v.add("FinAR1", 0, 0, 0.5 * hill(t, OFF, FLOP, ON - 0.02, ON + 0.1))
		-- Огонёк гладит гостя по макушке.
		v.add("Rod2", 0.07 * hill(t, 4.75, 4.85, 5.4, 6) * sin(t * 14), 0, 0)
	end,
	cues = {
		{ OFF, function() Sound.play("click", 0.9, 0.7) end }, { OFF + 0.15, function() Sound.voice("toxic_angler", "soft", nil, 0.3) end },
		{ FLOP, function(c: Cuddle.Scene) Fx.shake(0.2) Kit.snow(c, 0, -2, 18, 1.7, 13) Sound.play("snow_hit", 0.7, 0.6) end },
		{ ON, function(c: Cuddle.Scene) kit.sparks(c, 16, 16) Sound.play("click", 1.1, 0.7) end }, { ON + 0.08, function(c: Cuddle.Scene) Fx.shake(0.2) Kit.snow(c, 0, -2, 12, 1.4, 12) Sound.play("laser", 1.3, 0.3) Sound.play("jump", 0.8, 0.45) end },
		{ 4.75, function() Sound.play("step", 1.9, 0.25) end }, { 5.15, function() Sound.play("step", 2, 0.25) end },
	},
}
kit.rod(LAMP.bones, { { 0, 0, 0 }, { 0.4, 0, 0 }, { 0.95, -0.76, 0.6 }, { 1.1, -0.8, 0.62 }, { OFF, -1.0, 0.68 }, { OFF + 0.14, -0.5, 0.4 }, { FLOP, -0.1, 0.1 }, { FLOP + 0.15, -0.35, -0.02 }, { FLOP + 0.35, -0.1, 0.05 }, { 2.9, -0.13, 0 }, { 3.2, -0.1, 0 }, { ON, -0.27, 0.1 }, { ON + 0.18, 0.25, -0.35 }, { ON + 0.5, -0.1, 0.1 }, { 4.4, -0.55, 0.3 }, { 4.75, -0.75, 0.35 }, { 7, -0.75, 0.35 } })

-- Зубной. Горсть снега, скрип по нижнему клыку, шаг назад: улыбка блеснула так, что гость прикрылся ладонью.
local OPEN, RUB, SHINE = 1.0, 1.9, 3.75
local TEETH = -6.25
local right: { Cuddle.Key } = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 0.95, "r", 0.5, -1.2, -0.9 }, { 1.4, "r", 0.35, -1.75, -0.9 }, { 1.6, "r", 0.3, -1.3, -1.1 } }
for i = 0, 5 do
	table.insert(right, { RUB + 0.2 * i, "Jaw", if i < 3 then -0.6 else -0.15, if i % 2 == 0 then 3.1 else 2.6, if i < 3 then -2.95 else -3.25, n = V3(0, 0, -1), up = 0.05 } :: any)
end
for _, k in { { 3.2, "r", 0.9, 0.2, -0.6 }, { SHINE - 0.1, "r", 0.6, -1, -0.6 }, { SHINE + 0.12, "r", -0.25, 1.05, -0.85 }, { 4.5, "r", -0.25, 1.05, -0.85 }, { 4.9, "r", 0.75, -1.3, 0.05 }, { 7, "r", 0.75, -1.3, 0.05 } } do
	table.insert(right, k :: any)
end
local DENT: Cuddle.Way = {
	id = "toxic_angler", long = 5.7, come = 0.7, of = OF, spot = V3(-0.5, -16.5, 0), quick = { { SHINE - 0.05, SHINE + 0.3 } }, leave = { { 0.7, 5.7, nil :: any, 5.7 } },
	body = { { 0, 0, 0, 0 }, { OPEN, 0, 0, 0 }, { RUB, 0, 0.1, 0 }, { 3.1, 0, 0.1, 0 }, { SHINE - 0.15, 0, 0, 0.3 }, { SHINE, 0, 0.7, 0.1 }, { 4.6, 0, 0.55, 0.1 }, { 7, 0, 0.45, 0 } },
	turn = { { 0, 0 }, { OPEN, 0.06 }, { RUB, 0.1, 0, 0.1 }, { 2.5, 0.1, 0, -0.08 }, { 3.1, 0.1, 0, 0 }, { SHINE - 0.15, -0.12 }, { SHINE, 0.18 }, { 4.2, 0.16, 0.4, 0.06 }, { 4.75, 0.16, -0.1, -0.06 }, { 5.2, 0.12, 0.3, 0 }, { 7, 0.12, 0.3, 0 } },
	bones = {
		Head = { { 0, 0 }, { OPEN, 0.2 }, { RUB, 0.28 }, { 3.0, 0.28 }, { 3.3, -0.05 }, { SHINE - 0.1, -0.1 }, { SHINE, 0.1 }, { 7, 0.08 } },
		Jaw = { { 0, 0.26 }, { 0.8, 0.26 }, { OPEN + 0.2, -0.15 }, { 3.0, -0.15 }, { 3.2, 0.28 }, { 3.35, 0.1 }, { 3.5, 0.28 }, { SHINE, 0.2 }, { 7, 0.2 } },
	},
	eyes = { { 0, 0 }, { RUB, 0 }, { RUB + 0.02, 1 }, { 2.9, 1 }, { 2.92, 0 }, { 3.3, 0 }, { 3.32, 1 }, { SHINE, 1 }, { SHINE + 0.02, 0 } }, feet = {},
	man = {
		at = { { 0, -0.5, -0.03, -16.5 }, { 0.8, 0, -0.06, TEETH - 1 }, { 1.0, 0, -0.1, TEETH - 0.9 }, { 1.38, 0, -1.6, TEETH - 0.9 }, { 1.72, 0, -0.1, TEETH - 0.4 }, { RUB, 0, -0.1, TEETH - 0.4 }, { 3.0, 0, -0.1, TEETH - 0.4 }, { 3.35, 0, -0.06, TEETH - 1.9 }, { SHINE, 0, -0.1, TEETH - 1.9 }, { SHINE + 0.14, 0, -0.35, TEETH - 2.1 }, { 4.6, 0, -0.2, TEETH - 2.1 }, { 5, 0, -0.06, TEETH - 2 }, { 7, 0, -0.06, TEETH - 2 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.8, 0, pi - 0.5, 0 }, { 1.4, -0.1, pi - 0.6, 0 }, { RUB, -0.06, pi - 0.6, 0 }, { 3.0, -0.06, pi - 0.6, 0 }, { 3.35, 0, pi - 0.7, 0 }, { SHINE, 0, pi - 0.7, 0 }, { SHINE + 0.14, 0.18, pi - 0.6, 0 }, { 4.7, 0.05, pi - 0.8, 0 }, { 7, 0.05, pi - 0.95, 0 } },
		chest = { { 0, -0.05 }, { 1.4, -0.4 }, { RUB, -0.05, 0.1 }, { 2.4, -0.05, -0.1 }, { 3.0, -0.05, 0 }, { SHINE + 0.14, 0.12 }, { 4.8, 0.05 }, { 7, 0.05 } },
		nod = { { 0, 0.2 }, { 1.4, -0.4 }, { RUB, 0.1, 0, 0.15 }, { 2.5, 0.1, 0, -0.15 }, { 3.35, 0.15 }, { SHINE + 0.14, -0.1, 0.3 }, { 4.6, 0, 0.2 }, { 5, 0.12, 0, 0.12 }, { 7, 0.1, 0, -0.1 } },
		gaze = { { 0, "Head", 0, 4, -2, hold = 0.8 }, { RUB, "Jaw", 0, 3.4, -3.5, hold = 0.35 }, { 2.4, "w", -9, 4.6, -11, hold = 0.4 }, { 2.95, "Jaw", 0, 3.4, -3.5, hold = 0.2 }, { 5.0, "w", -10, 5, -15, hold = 2 } },
		R = right,
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 0.95, "l", 0.5, -1.2, -0.9 }, { 1.42, "l", 0.35, -1.75, -0.9 }, { 1.65, "l", 0.8, -0.8, -0.6 }, { RUB, "Jaw", 0.75, 2.4, -2.8, n = V3(0.7, -0.4, -0.6), up = 0.05, hold = 1.05 }, { 3.3, "l", 0.9, -0.6, -0.4 }, { SHINE + 0.14, "l", 1.1, -0.3, 0.1 }, { 4.9, "l", 0.7, 0.9, -0.7 }, { 7, "l", 0.7, 0.9, -0.7 } },
		seat = { { 1.02, 0 }, { 1.32, 1 }, { 1.42, 1 }, { 1.7, 0 } },
	},
	cam = {
		{ 0, -13.58, 5.26, -8.32, 1.55, 5.39, -5.93, 61.35 }, { 1.0, -14.08, 4.21, -1.92, -1.12, 5.11, -4.82, 56.18 }, { RUB, -15.6, 4.88, -6.63, -0.63, 4.68, -5.23, 52.45 }, { 3.0, -11.18, 5.1, -11.53, 0.68, 5.35, -5.52, 53.46 }, { SHINE, -10.2, 4.62, -14.91, -0.29, 5.4, -5.89, 57.47 }, { 4.8, -8.94, 4.19, -15.6, 0, 5.2, -6.4, 55.15 }, { 5.7, -9.44, 4.63, -15.28, 0, 5.2, -6.6, 53.76 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		kit.swim(v, t, 1 + 0.8 * hill(t, SHINE, 4, 5.5, 6))
		v.add("Rod2", 0.05 * sin(t * 4.1), 0.09 * sin(t * 3.1), 0)
		local rub = hill(t, RUB, RUB + 0.05, 2.9, 3)
		v.add("Jaw", 0.03 * rub * sin(t * 15.7), 0, 0)
		if rub > 0.5 and (c.mark.r or 0) < t then
			c.mark.r = t + 0.2
			Fx.burst(CF(Cuddle.on(c, "Jaw", V3(-0.4, 3.0, -3.3))), 3, { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDEBFF"), size = 0.5, life = 0.4, speed = 5, smoke = true, gravity = 14, spread = 120 })
		end
		if t > SHINE and t < 5.3 and (c.mark.s or 0) < t then
			c.mark.s = t + 0.5
			Fx.burst(CF(Cuddle.on(c, "Jaw", V3(-0.6, 2.3, -3.3))), 1, { color = Color3.new(1, 1, 1), color2 = kit.LAMP, size = 3.4, life = 0.35, speed = 0.1, gravity = 0, spread = 0, glow = 1 })
		end
	end,
	cues = {
		{ OPEN + 0.1, function() Sound.voice("toxic_angler", "soft", nil, 0.35) end }, { 1.4, function(c: Cuddle.Scene) Kit.snow(c, 0, TEETH, 5, 0.9, 6) Sound.play("snow_kick", 1.3, 0.35) end },
		{ RUB + 0.1, function() Sound.play("creak", 2.1, 0.35) end }, { RUB + 0.5, function() Sound.play("creak", 2.3, 0.35) end }, { RUB + 0.9, function() Sound.play("creak", 2.5, 0.35) end },
		{ 3.2, function() Sound.play("click", 0.8, 0.4) end }, { 3.5, function() Sound.play("click", 0.75, 0.4) end },
		{ SHINE + 0.02, function(c: Cuddle.Scene) Fx.burst(CF(Cuddle.on(c, "Jaw", V3(0, 2.3, -3.6))), 10, { color = Color3.new(1, 1, 1), color2 = kit.LAMP, size = 1, life = 0.5, speed = 12, spread = 180, glow = 1 }) Sound.play("near", 2.8, 0.5) end },
	},
}
kit.rod(DENT.bones, { { 0, 0, 0 }, { 1.0, 0.1, 0 }, { 3.0, 0.15, -0.1 }, { SHINE - 0.1, -0.2, 0.1 }, { SHINE + 0.1, 0.1, -0.1 }, { 7, 0, 0 } })
return { LAMP, DENT }
