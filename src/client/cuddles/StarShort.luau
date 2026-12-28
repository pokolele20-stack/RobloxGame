--!strict
-- Короткие встречи с аномалокарисом: гляделки против глаз на стебельках и гребля на восемнадцати вёслах.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local FULL: any = require(script.Parent.Star)
local kit = FULL.kit

local V3 = Vector3.new
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local hill, ease = Cuddle.hill, Cuddle.ease
local OF: Cuddle.Species = FULL.of
local claw, swim, FINS, HUE, WHITE = kit.claw, kit.swim, kit.FINS, kit.HUE, kit.WHITE
local REST, WIDE, LEAD = kit.REST, kit.WIDE, kit.LEAD

-- Гляделки. Кто моргнёт, проиграл. Глаза зверя разъехались в стороны, гость не знает, в какой смотреть, и тут ему жмут на нос. Тогда гость сам отращивает «стебельки».
local LEAN, DRIFT, POKE, HORNS = 1.0, 1.9, 3.0, 4.1
local NOSE: any, NEAR: any = { { 0.77, 0.19, 0.02 }, { 0.11, 0.34, 0.22 }, { 0.10, 0.39, 0.07 } }, { { 0.61, 0.25, -0.09 }, { 0.05, 0.21, 0.07 }, { 0.01, 0.21, 0.05 } }
local stare: any = {
	Head = { { 0, 0 }, { LEAN, -0.1 }, { DRIFT, -0.12 }, { POKE - 0.1, -0.12, 0, 0.1 }, { POKE + 0.1, -0.05, 0, -0.08 }, { 3.5, 0.08, 0, 0 }, { HORNS, -0.1, 0, 0.1 }, { 4.5, -0.05, 0, -0.12 }, { 4.9, -0.05, 0, 0.12 }, { 5.3, -0.05, 0, -0.12 }, { 7, -0.05, 0, 0.1 } },
	Jaw = { { 0, 0 }, { POKE + 0.05, 0 }, { POKE + 0.2, -0.3 }, { 3.6, 0 }, { HORNS + 0.2, -0.25 }, { 7, -0.12 } },
	EyeL = { { 0, 0 }, { LEAN, -0.9, -0.1, 0.15 }, { DRIFT, -0.9, -0.1, 0.15 }, { DRIFT + 0.35, -0.6, 0.5, 0.75 }, { 2.6, -0.9, 0.6, 0.35 }, { POKE - 0.1, -0.95, -0.35, -0.1 }, { 3.5, 0.2, 0, 0.2 }, { HORNS, 0 }, { 7, 0 } },
	EyeR = { { 0, 0 }, { LEAN, -0.9, 0.1, -0.15 }, { DRIFT + 0.1, -0.9, 0.1, -0.15 }, { DRIFT + 0.45, -0.6, -0.5, -0.75 }, { 2.65, -0.4, -0.2, -0.7 }, { POKE - 0.1, -0.95, 0.35, 0.1 }, { 3.5, 0.2, 0, -0.2 }, { HORNS, 0 }, { 7, 0 } },
}
claw(stare, "L", { { 0, REST }, { LEAN, WIDE }, { 2.5, WIDE }, { POKE - 0.15, NEAR }, { POKE, NOSE }, { POKE + 0.12, NOSE }, { POKE + 0.4, WIDE }, { HORNS, REST }, { 4.5, LEAD }, { 4.9, WIDE }, { 5.3, LEAD }, { 7, WIDE } })
claw(stare, "R", { { 0, REST }, { LEAN, WIDE }, { POKE + 0.4, WIDE }, { HORNS, REST }, { 4.55, LEAD }, { 4.95, WIDE }, { 5.35, LEAD }, { 7, WIDE } })
local Z = -10.55
local STARE: Cuddle.Way = {
	id = "star_anomalocaris", long = 6.5, come = 0.8, of = OF, spot = V3(-0.5, -18, 0), quick = { { POKE - 0.12, POKE + 0.2 } }, leave = { { 0.8, 6.5, nil :: any, 6.5 } }, show = { 5.4, 7 },
	body = { { 0, 0, 0, 0.6 }, { LEAN, 0, -0.7, -1.5 }, { POKE, 0, -0.7, -1.5 }, { 3.5, 0, 0.2, -0.6 }, { HORNS, 0, -0.1, -0.6 }, { 7, 0, 0, -0.6 } },
	turn = { { 0, 0 }, { LEAN, -0.18 }, { POKE, -0.18 }, { 3.5, 0.08 }, { HORNS, -0.05 }, { 4.5, -0.05, 0, 0.08 }, { 4.9, -0.05, 0, -0.08 }, { 5.3, -0.05, 0, 0.08 }, { 7, -0.05, 0, 0 } },
	bones = stare, feet = {},
	man = {
		at = { { 0, -0.5, -0.03, -18 }, { LEAN - 0.1, 0, -0.06, Z - 0.3 }, { 1.4, 0, -0.14, Z }, { POKE, 0, -0.14, Z }, { POKE + 0.14, 0, -0.35, Z - 0.55 }, { 3.4, 0, -0.1, Z - 0.7 }, { HORNS, -0.3, -0.06, Z - 0.6 }, { 7, -0.3, -0.06, Z - 0.6 } },
		turn = { { 0, -0.13, pi, 0 }, { LEAN, -0.1, pi - 0.3, 0 }, { 1.4, -0.16, pi - 0.3, 0 }, { POKE, -0.12, pi - 0.3, 0 }, { POKE + 0.14, 0.2, pi - 0.3, 0 }, { 3.4, 0.05, pi - 0.5, 0 }, { HORNS, 0, pi - 0.95, 0 }, { 7, 0, pi - 1.0, 0 } },
		chest = { { 0, -0.05 }, { 1.4, -0.12 }, { POKE, -0.1 }, { POKE + 0.12, 0.2 }, { 3.4, -0.15 }, { 3.75, 0.05 }, { HORNS, 0.1 }, { 7, 0.08 } },
		nod = { { 0, 0.15 }, { 1.4, 0.12 }, { DRIFT + 0.1, 0.12 }, { DRIFT + 0.3, 0.1, 0.45 }, { DRIFT + 0.45, 0.1, -0.45 }, { DRIFT + 0.6, 0.1, 0.4 }, { DRIFT + 0.75, 0.1, -0.35 }, { 2.75, 0.1, 0 }, { POKE, 0.05 }, { POKE + 0.1, 0.4 }, { 3.4, -0.2, 0, 0.1 }, { 3.55, -0.1, 0.35, 0 }, { 3.7, -0.1, -0.35, 0 }, { 3.85, 0 }, { HORNS, 0.1 }, { 7, 0.12 } },
		gaze = { { 0, "Head", 0, 6.4, -4, hold = 2.9 }, { 3.3, "Head", 0, 6.4, -4, hold = 0.6 }, { HORNS + 0.1, "w", -12, 5.4, -17, hold = 0.35 }, { 4.75, "Head", 0, 6.4, -4, hold = 0.15 }, { 5.2, "w", -12, 5.4, -17, hold = 2 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 1.2, "r", 0.35, -1.1, -0.35 }, { DRIFT, "r", 0.35, -1.1, -0.35 }, { 2.7, "r", 0.45, -0.9, -0.5 }, { POKE, "r", 0.45, -0.9, -0.5 }, { POKE + 0.14, "r", 1.1, 0.4, -0.3 }, { 3.35, "h", 0.12, -0.05, -0.75 }, { 3.75, "h", 0.12, -0.05, -0.75 }, { HORNS, "h", 0.5, 1.0, -0.1, hold = 3 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 1.2, "l", 0.35, -1.1, -0.35 }, { DRIFT, "l", 0.35, -1.1, -0.35 }, { 2.7, "l", 0.45, -0.9, -0.5 }, { POKE, "l", 0.45, -0.9, -0.5 }, { POKE + 0.14, "l", 1.1, 0.5, -0.2 }, { 3.4, "l", 0.5, -1.0, -0.4 }, { 3.75, "l", 0.5, -1.0, -0.4 }, { HORNS + 0.06, "h", -0.5, 1.0, -0.1, hold = 3 } },
	},
	cam = {
		{ 0, -16.42, 7.69, -13.89, 0.54, 5.09, -4.81, 62 }, { 0.9, -11.6, 8.4, -8, -0.2, 4.8, -8.4, 55 }, { 1.6, -10.5, 8.3, -7.3, -0.2, 4.6, -8.2, 55 }, { DRIFT, -10.46, 1.6, -5.48, -0.08, 3.12, -8.2, 50.57 }, { POKE - 0.05, -11.45, 1.88, 1.42, -1.6, 3.89, -8.82, 47.86 }, { 3.5, -12.65, 2.56, -2.53, 0.11, 3.83, -6.71, 62 }, { 4.65, -9.98, 4.97, -7.97, -0.59, 4.02, -5.85, 58.93 }, { 5.8, -11.21, 5.08, -7.6, 0.11, 4.98, -6.84, 57.31 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		local still = hill(t, LEAN + 0.2, LEAN + 0.5, POKE - 0.1, POKE + 0.1)
		swim(v, t, 1 - 0.6 * still, 0.35 * hill(t, HORNS, HORNS + 0.2, 7, 8))
		-- Напряжение: дрожат оба.
		v.add("EyeL", 0, 0, 0.03 * still * sin(t * 34))
		v.add("EyeR", 0, 0, 0.03 * still * sin(t * 34 + 1))
		v.man.nod += V3(0, 0, 0.025 * still * sin(t * 37))
		v.man.at += V3(0.015 * still * sin(t * 33), 0, 0)
		-- «Стебельки» качаются у обоих в такт.
		local both = hill(t, HORNS + 0.05, HORNS + 0.2, 7, 8)
		local w = sin((t - HORNS) * 2 * pi / 0.8)
		v.add("EyeL", 0, 0, 0.35 * both * w)
		v.add("EyeR", 0, 0, 0.35 * both * w)
		v.man.turn += V3(0, 0, 0.1 * both * w)
		v.man.chest += V3(0, 0, 0.08 * both * w)
		v.man.at += V3(0, 0.08 * both * abs(w) - 0.05 * both, 0)
		v.hands.L = V3(0.3 * both * w, 0, 0)
		v.hands.R = V3(0.3 * both * w, 0, 0)
	end,
	cues = {
		{ LEAN + 0.05, function() Sound.voice("star_anomalocaris", "soft", nil, 0.35) end }, { 1.5, function() Sound.play("creak", 1.8, 0.2) end }, { DRIFT + 0.2, function() Sound.play("boing", 2.1, 0.2) end }, { DRIFT + 0.5, function() Sound.play("boing", 1.8, 0.2) end },
		{ POKE, function(c: Cuddle.Scene) if c.man then Fx.burst(c.man.head * CFrame.new(0, 0, -0.8), 10, { color = HUE[3], color2 = WHITE, size = 0.55, life = 0.45, speed = 8, spread = 120, glow = 1 }) end Sound.play("near", 2.4, 0.5) Sound.play("boing", 1.5, 0.35) end },
		{ POKE + 0.25, function() Sound.voice("star_anomalocaris", "soft", nil, 0.4) end }, { 3.55, function() Sound.play("oops", 1.3, 0.25) end }, { HORNS + 0.05, function() Sound.play("near", 1.8, 0.35) end }, { HORNS + 0.45, function() Sound.play("near", 2.2, 0.35) end }, { 4.95, function() Sound.play("near", 1.8, 0.35) end }, { 5.35, function() Sound.play("near", 2.4, 0.35) end },
	},
}

-- Гребля. Гость верхом, восемнадцать плавников гребут по его команде. Три гребка кругом по поляне и занос.
local UP, R1, R2, R3, SPIN, OFF, DOWN = 1.35, 1.9, 2.6, 3.2, 3.8, 4.55, 5.0
local SEAT = V3(0, 3.1, 1.85)
local WAY: { Cuddle.Key } = { { 0, 0, 0.2, 0.6 }, { 0.8, 0, -0.6, 0.3 }, { UP, 0, -0.75, 0.3 }, { 1.6, 0, -0.4, 0.3 }, { R1, 0, 0.5, -1.0 }, { R2 - 0.1, 0.9, 0.5, -4.2 }, { R3 - 0.1, 4.6, 0.7, -7.2 }, { SPIN, 8.0, 0.8, -3.6 }, { 4.2, 5.6, 0.7, 0.4 }, { OFF, 2.6, 0.2, 0.8 }, { DOWN, 1.4, 0, 0.7 }, { 7, 1.0, 0, 0.5 } }
local ROW: Cuddle.Way = {
	id = "star_anomalocaris", long = 6.1, come = 0.8, of = OF, spot = V3(-4.5, -17, 0), quick = { { UP - 0.3, UP + 0.2 }, { R1, DOWN + 0.2 } }, leave = { { 0.8, UP - 0.25, nil :: any, UP - 0.25 }, { UP - 0.25, DOWN, nil :: any, DOWN }, { DOWN, 6.1, nil :: any, 6.1 } }, show = { 5.5, 7 },
	body = WAY,
	-- Поворот: нос по ходу, крен в вираж, в конце занос на полный оборот.
	turn = { { 0, 0 }, { 0.8, 0.12 }, { UP, 0.12 }, { UP + 0.12, 0.05, 0, 0.1 }, { R1, 0.12, 0, 0 }, { R1 + 0.2, -0.12, -0.05, 0 }, { R2, 0, -0.7, -0.2 }, { R2 + 0.2, -0.12, -0.95, -0.28 }, { R3, 0, -1.9, -0.32 }, { R3 + 0.2, -0.1, -2.4, -0.35 }, { SPIN, 0.05, -3.8, -0.35 }, { 4.2, 0.05, -5.4, -0.25 }, { OFF, 0, -2 * pi + 0.1, 0.05 }, { DOWN, -0.05, -2 * pi, 0 }, { 7, -0.05, -2 * pi, 0 } },
	bones = {
		Head = { { 0, 0 }, { UP, -0.1 }, { R1, 0.1 }, { SPIN, 0.15 }, { DOWN, 0, 0.45, 0 }, { 7, -0.05, 0.45, 0.1 } },
		Jaw = { { 0, 0 }, { R1, 0 }, { R1 + 0.2, -0.2 }, { DOWN, -0.05 }, { 5.3, -0.25 }, { 7, -0.1 } },
		EyeL = { { 0, 0 }, { UP, 0.5, 0, 0.1 }, { 1.7, 0.3 }, { R1 + 0.1, 0.55, 0, 0 }, { SPIN, 0.4, 0, 0.3 }, { DOWN, 0 }, { 7, -0.2, 0.2, 0.2 } },
		EyeR = { { 0, 0 }, { UP, 0.5, 0, -0.1 }, { 1.7, 0.3 }, { R1 + 0.1, 0.55, 0, 0 }, { SPIN, 0.4, 0, -0.3 }, { DOWN, 0 }, { 7, -0.2, 0.2, -0.2 } },
	},
	feet = {},
	man = {
		at = { { 0, -4.5, -0.03, -17 }, { 0.75, -4.6, -0.06, -2.4 }, { UP - 0.3, -3.6, -0.4, 1.4 }, { UP - 0.22, -3.4, -0.1, 1.5 }, { DOWN, -5.4, -0.35, -4.6 }, { DOWN + 0.15, -5.4, -0.5, -4.6 }, { 5.4, -5.4, -0.06, -4.6 }, { 7, -5.4, -0.06, -4.6 } },
		turn = { { 0, -0.13, pi - 0.1, 0 }, { 0.6, -0.12, pi, 0 }, { UP - 0.3, 0, pi * 1.4, 0 }, { UP, 0, 2 * pi, 0 }, { DOWN, -0.15, 2 * pi + 0.5, 0 }, { 5.4, 0, 2 * pi + 0.6, 0 }, { 7, 0, 2 * pi + 0.6, 0 } },
		chest = { { 0, -0.05 }, { UP - 0.3, -0.25 }, { UP, 0 }, { R1 - 0.05, -0.3 }, { R1 + 0.25, 0.22 }, { R2 - 0.05, -0.3 }, { R2 + 0.25, 0.22 }, { R3 - 0.05, -0.3 }, { R3 + 0.25, 0.22 }, { SPIN, 0.1, 0, 0.15 }, { OFF, 0 }, { DOWN + 0.1, -0.25 }, { 5.4, 0.15 }, { 7, 0.08 } },
		nod = { { 0, 0.1 }, { UP, 0 }, { R1 - 0.05, 0.15 }, { R1 + 0.2, -0.05 }, { R2 - 0.05, 0.15 }, { R2 + 0.2, 0 }, { R3 - 0.05, 0.15 }, { R3 + 0.2, 0 }, { SPIN, 0.25 }, { DOWN, 0 }, { 5.4, 0.25 }, { 7, 0.15, 0, 0.12 } },
		gaze = { { 0, "Spine1", 0, 3.5, 1, hold = 1.1 }, { DOWN + 0.2, "w", -13, 5, -16, hold = 0.4 }, { 5.8, "Head", 0, 6, -4, hold = 1 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.4 }, { UP - 0.3, "r", 0.6, 0.4, -0.7 }, { UP, "r", 1.1, 0.2, -0.2 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.4 }, { UP - 0.3, "l", 0.6, 0.4, -0.7 }, { UP, "l", 1.1, 0.3, -0.2 } },
		air = { { UP - 0.25, DOWN, 0 } },
	},
	cam = {
		{ 0, -17.8, 6.2, -22, -1, 5, -4, 62 }, { 0.68, -14.77, 5.75, -15.01, -1.14, 4.5, -1.27, 48.23 }, { UP, -12.9, 6.96, -10.15, -1.21, 4.53, 0.6, 49.8 }, { R1 + 0.2, -10.7, 9.95, -8.23, 0.11, 3.42, -2.26, 53.87 }, { R3, -12.9, 9.4, -14.33, 2.3, 4.16, -1.27, 50.92 }, { SPIN + 0.2, -8.51, 11.44, -10.76, 4.04, 4.58, -3.22, 58.05 }, { DOWN, -14.04, 14, -8.94, -0.53, 4.49, -4.1, 53.29 }, { 6.1, -12.42, 8.68, -15.14, -2.28, 5.03, -5.28, 58.05 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local ride = hill(t, UP + 0.1, UP + 0.4, OFF, DOWN)
		swim(v, t, 1 - ride, 0)
		-- Вёсла: занос вперёд по воздуху, гребок назад с силой.
		for _, b in { R1, R2, R3 } do
			local x = (t - b + 0.3) / 0.62
			if x > 0 and x < 1 then
				local swing = if x < 0.45 then ease(x / 0.45) else 1 - 1.9 * ease((x - 0.45) / 0.35) + 0.9 * ease((x - 0.8) / 0.2)
				local up = sin(pi * math.clamp(x / 0.45, 0, 1)) * 0.5 - 0.3 * sin(pi * math.clamp((x - 0.45) / 0.45, 0, 1))
				for _, name in FINS do
					v.add(`Fin{name}L`, 0, -0.7 * swing, -up)
					v.add(`Fin{name}R`, 0, 0.7 * swing, up)
				end
			end
		end
		-- Садись: левые плавники поджаты к брюху, как трап.
		local gate = hill(t, 0.35, 0.65, 1.15, 1.45)
		for _, name in FINS do
			v.add(`Fin{name}L`, 0, 0, 1.0 * gate)
		end
		-- В заносе вёсла растопырены.
		local drift = hill(t, SPIN - 0.2, SPIN, 4.3, 4.6)
		for _, name in FINS do
			v.add(`Fin{name}L`, 0, 0, -0.6 * drift + 0.1 * drift * sin(t * 31))
			v.add(`Fin{name}R`, 0, 0, 0.6 * drift - 0.1 * drift * sin(t * 31))
		end
		if ride > 0.3 and (c.mark.w or 0) < t then -- след за кормой
			c.mark.w = t + 0.05
			local i = math.floor(t * 8) % 9 + 1
			Fx.burst(CFrame.new(Cuddle.on(c, "Tail", V3(0, 5, 6.5))), 2, { color = HUE[i], color2 = WHITE, size = 0.7, life = 0.8, speed = 3, spread = 180, gravity = 3, glow = 1 })
			Kit.snow(c, v.body.X, v.body.Z + 2, 2, 1.1, 7)
		end
	end,
	after = function(c: Cuddle.Scene, v: any, t: number)
		local man: any = c.man
		if not man or t < UP - 0.25 or t > DOWN then
			return
		end
		local on = c.base:PointToObjectSpace(Cuddle.on(c, "Spine1", SEAT))
		local seat = on + V3(0, 1.75 - (man.stand - 0.09), 0)
		local yaw = v.turn.Y
		if t < OFF then
			local u = math.clamp((t - UP + 0.25) / 0.25, 0, 1)
			v.man.at = (v.man.at :: Vector3):Lerp(seat, u) + V3(0, 1.6 * 4 * u * (1 - u), 0)
			v.man.turn = V3(v.turn.X * 0.6, (v.man.turn.Y :: number) + (2 * pi + yaw - v.man.turn.Y) * u, v.turn.Z * 0.6)
			c.mark.off, c.mark.yaw = v.man.at, v.man.turn.Y
			v.hang = { k = ease(u), L = V3(-1.75, -1.25, -0.7), R = V3(1.85, -1.1, -0.7) }
		else -- слетел с заноса сальто
			local u = (t - OFF) / (DOWN - OFF)
			local from: Vector3 = c.mark.off or seat
			v.man.at = from:Lerp(V3(-5.4, -0.35, -4.6), u) + V3(0, 4.2 * 4 * u * (1 - u), 0)
			local y = c.mark.yaw or 0
			v.man.turn = V3(-2 * pi * ease(u), y + (0.5 - y) * u, 0)
			local tuck = hill(u, 0.05, 0.25, 0.7, 0.92)
			v.hang = { k = 1 - ease((u - 0.9) / 0.1), L = V3(-0.45, -1.95 + 0.9 * tuck, -0.9 * tuck), R = V3(0.45, -1.95 + 0.9 * tuck, -0.9 * tuck) }
		end
	end,
	cues = {
		{ UP - 0.25, function(c: Cuddle.Scene) Kit.snow(c, -3.4, 1.5, 9, 1.1, 9) Sound.play("jump", 1.2, 0.4) end }, { UP + 0.02, function() Sound.voice("star_anomalocaris", "soft", nil, 0.35) end },
		{ OFF, function() Sound.play("boing", 1.2, 0.4) end }, { SPIN - 0.1, function(c: Cuddle.Scene) Fx.shake(0.3) Kit.snow(c, 7, -3.6, 26, 1.7, 17) Sound.play("snow_kick", 0.7, 0.55) end }, { 4.1, function(c: Cuddle.Scene) Kit.snow(c, 5.6, 0, 18, 1.5, 14) end },
		{ DOWN, function(c: Cuddle.Scene) Kit.snow(c, -5.4, -4.6, 16, 1.4, 12) Sound.play("snow_hit", 1.1, 0.45) end }, { 5.35, function() Sound.play("near", 2.2, 0.4) Sound.voice("star_anomalocaris", "soft", nil, 0.35) end },
	},
}
for i, b in { R1, R2, R3 } do
	-- Гость гребёт воображаемыми вёслами вместе с плавниками.
	for _, h in { { ROW.man.R, "r" }, { ROW.man.L, "l" } } :: { any } do
		table.insert(h[1], { b - 0.05, h[2], 0.55, -0.35, -1.4 })
		table.insert(h[1], { b + 0.25, h[2], 0.85, -0.45, 0.25 })
	end
	table.insert(ROW.cues, { b + 0.02, function(c: Cuddle.Scene)
		Fx.shake(0.15)
		for _, s in { "L", "R" } do
			for j = 2, 8, 2 do
				kit.note(c, j, s, 0)
			end
		end
		Sound.play("bo_fly", 1.0 + 0.15 * i, 0.45)
		Sound.play("timber", 1.5 + 0.1 * i, 0.3)
	end })
end
for _, h in { { ROW.man.R, "r" }, { ROW.man.L, "l" } } :: { any } do
	for _, k in { { SPIN, 1.35, 0.7, 0 }, { OFF, 1.2, 0.9, 0 }, { OFF + 0.2, 0.3, -1.0, -0.9 }, { DOWN - 0.05, 1.4, 0.3, 0 }, { DOWN + 0.15, 1.2, -0.3, -0.4 }, { 5.4, 0.8, 1.3, 0 }, { 7, 0.8, 1.3, 0 } } do
		table.insert(h[1], { k[1], h[2], k[2], k[3], k[4] })
	end
end
table.sort(ROW.cues, function(a: any, b: any): boolean return a[1] < b[1] end)
return { STARE, ROW }
