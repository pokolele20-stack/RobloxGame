--!strict
-- Короткие встречи с фениксом: согрел под крылом до пара и показал, как надо махать.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local full: any = require(script.Parent.Phoenix)
local kit = full.kit

local V3, CF = Vector3.new, CFrame.new
local sin, pi, abs, max = math.sin, math.pi, math.abs, math.max
local hill, ease = Cuddle.hill, Cuddle.ease
local OF: Cuddle.Species, NAMES, PROUD, REST, FOLD, GLORY, BOOM = full.of, kit.NAMES, kit.PROUD, kit.REST, kit.FOLD, kit.GLORY, kit.BOOM

local function steam(c: Cuddle.Scene, x: number, y: number, z: number, count: number)
	Fx.burst(c.base * CF(x, y, z), count, { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("E6EEF8"), size = 1, life = 0.9, speed = 4, smoke = true, gravity = -5, spread = 25 })
end

-- Гость замёрз: сгрёб его под крыло, как наседка. Согрел, подбавил жару, и тот выскочил остужаться в сугроб.
local SCOOP, HOT, OUT, PLOP = 1.45, 3.0, 3.75, 4.2
local SHIELD = { V3(-0.27, -0.17, -0.98), V3(-0.9, -0.84, 0.8), V3(0.32, -1.6, 1.22) }
local X, IN = -2.95, -2.2
local WARM: Cuddle.Way = {
	id = "phoenix", long = 5.7, come = 0.7, of = OF, spot = V3(-3, -15, 0), quick = { { SCOOP - 0.35, SCOOP + 0.3 }, { OUT - 0.1, PLOP + 0.15 } }, leave = { { 0.7, 5.7, nil :: any, 5.7 } },
	feet = kit.stay(),
	body = { { 0, 0, 0, 0 }, { 0.9, 0.1, 0, 0 }, { SCOOP - 0.25, 0.4, 0.05, 0 }, { SCOOP, -0.1, -0.15, 0 }, { 1.9, 0, -0.1, 0 }, { 2.8, 0, 0, 0 }, { HOT, 0, 0.15, 0 }, { 3.6, 0, 0.1, 0 }, { OUT + 0.1, 0.25, 0.1, 0.3 }, { 4.3, 0, 0, 0 }, { 7, 0, 0, 0 } },
	turn = { { 0, 0 }, { 0.8, 0 }, { SCOOP - 0.25, 0, 0, -0.1 }, { SCOOP, 0, 0, 0.08 }, { 1.9, 0, 0, 0.04 }, { HOT, 0.05, 0, 0.03 }, { OUT + 0.1, 0.05, 0, -0.08 }, { 4.3, 0, 0, 0 }, { 7, 0 } },
	bones = Kit.chain(NAMES, 0.04, {
		{ 0, PROUD }, { 0.7, { -0.05, -0.2, -0.2, 0.2 }, V3(0, 0.4, 0) }, { 1.0, { -0.05, -0.2, -0.2, 0.2 }, V3(0, 0.4, 0.35) }, { SCOOP, { 0, 0, 0, 0 }, V3(0, 0.3, 0) }, { 2.0, { -0.05, -0.25, -0.2, 0.1 }, V3(0, 0.75, 0) }, { 2.5, { -0.05, -0.25, -0.2, 0.1 }, V3(0, 0.75, 0.3) }, { HOT, { 0.1, 0.15, 0.1, 0.1 }, V3(0, 0.1, 0) }, { 3.55, { 0.12, 0.2, 0.15, 0.2 } }, { OUT + 0.12, { 0, 0, -0.1, -0.1 }, V3(0, 0.5, 0) },
		{ PLOP + 0.05, { 0, -0.2, -0.2, 0.1 }, V3(0, 0.3, 0.1) }, { 4.55, { 0, -0.25, -0.2, 0.1 }, V3(0, 0.3, 0.45) }, { 5.0, { 0, -0.25, -0.2, 0.1 }, V3(0, 0.3, -0.35) }, { 7, { 0, -0.25, -0.2, 0.1 }, V3(0, 0.3, 0.3) },
	}),
	eyes = { { 0, 0 }, { 1.7, 0 }, { 2.0, 0.6 }, { 2.9, 0.6 }, { HOT, 1 }, { 3.55, 1 }, { OUT, 0 }, { 7, 0 } },
	man = {
		at = { { 0, -3, -0.03, -15 }, { 0.8, -3.7, -0.12, -7.6 }, { 1.15, -3.8, -0.12, -7.4 }, { SCOOP - 0.05, -3.8, -0.05, -6.6 }, { SCOOP + 0.25, X, -0.2, IN - 0.2 }, { 1.95, X, -0.15, IN }, { 2.8, X, -0.1, IN }, { 3.5, X, -0.05, IN }, { OUT - 0.05, X - 0.1, -0.35, IN - 0.2 }, { OUT + 0.22, -3.8, 1.3, -5.6 }, { PLOP, -4.0, -1.6, -8.3, snap = true } :: any, { PLOP + 0.3, -4.0, -1.6, -8.8 }, { 7, -4.0, -1.6, -8.8 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.8, 0.05, pi - 0.4, 0 }, { 1.2, 0.05, pi - 0.4, 0 }, { SCOOP + 0.05, 0.2, 0.7, 0 }, { SCOOP + 0.3, 0.05, 0.25, 0 }, { 1.95, 0, 0.35, -0.06 }, { 2.8, 0, 0.35, -0.06 }, { 3.3, 0.05, 0.35, 0 }, { OUT - 0.05, -0.2, 0.35, 0 }, { OUT + 0.2, 0.3, 0.7, 0 }, { PLOP, 0.35, 1.1, 0 }, { PLOP + 0.35, 0.15, 1.2, 0 }, { 7, 0.15, 1.2, 0 } },
		chest = { { 0, -0.05 }, { 0.8, -0.2 }, { 1.2, -0.2 }, { SCOOP + 0.25, 0.1 }, { 2.0, -0.05 }, { 2.7, 0.08 }, { 3.3, 0.12 }, { OUT - 0.05, -0.25 }, { OUT + 0.2, 0.2 }, { PLOP, -0.2 }, { PLOP + 0.35, 0.1 }, { 7, 0.1 } },
		nod = { { 0, 0 }, { 0.8, -0.1 }, { 1.2, 0.1 }, { SCOOP + 0.25, 0.1 }, { 2.0, 0.05, 0, 0.2 }, { 2.7, 0.15, 0, 0.25 }, { 3.2, 0.1, 0, 0 }, { OUT, -0.2 }, { PLOP, 0 }, { PLOP + 0.4, 0.35 }, { 5.0, 0.3 }, { 7, 0.1, 0, 0.1 } },
		gaze = { { 0, "Head", 0, 9.5, -3, hold = 1.2 }, { 1.95, "w", -10, 4.5, -16, hold = 0.9 }, { 3.2, "Head", 0, 9.3, -3, hold = 0.2 }, { PLOP + 0.7, "w", -12, 5, -16, hold = 3 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.4 }, { 0.75, "l", -0.25, -0.75, -0.75, hold = 0.5 }, { SCOOP + 0.1, "r", 0.7, -0.4, -0.9 }, { 1.9, "r", -0.1, -1.15, -0.75, hold = 0.7 }, { 2.95, "r", 0.3, -0.2, -0.95 }, { 3.1, "r", 0.1, 0.35, -0.95 }, { 3.2, "r", 0.35, 0.05, -1.05 }, { 3.3, "r", 0.1, 0.35, -0.95 }, { 3.4, "r", 0.35, 0.05, -1.05 }, { 3.5, "r", 0.1, 0.35, -0.95 }, { OUT - 0.05, "r", 0.4, -1.2, -0.5 }, { OUT + 0.18, "r", 1.1, 0.8, -0.4 }, { PLOP + 0.05, "r", 0.75, -1.05, 0.5, hold = 0.5 }, { 4.95, "r", 0.7, 0.6, -0.8 }, { 7, "r", 0.7, 0.6, -0.8 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.4 }, { 0.78, "r", -0.25, -0.95, -0.65, hold = 0.48 }, { SCOOP + 0.1, "l", 0.7, -0.4, -0.9 }, { 1.9, "l", -0.1, -1.3, -0.6, hold = 0.9 }, { 3.2, "l", 0.35, -1.4, -0.5 }, { OUT - 0.05, "l", 0.4, -1.2, -0.5 }, { OUT + 0.2, "l", 1.1, 0.9, -0.4 }, { PLOP + 0.05, "l", 0.75, -1.05, 0.5 }, { 7, "l", 0.75, -1.05, 0.5 } },
		seat = { { OUT + 0.22, 0 }, { PLOP, -1 }, { 9, -1 } }, air = { { OUT, PLOP, 0.2 } },
	},
	cam = {
		{ 0, -16.53, 5.56, -20.05, -1.2, 5.8, -4.6, 62 }, { 0.9, -11.99, 5.18, -16.05, -1.6, 5.6, -4.4, 62 }, { SCOOP + 0.3, -6.6, 4.8, -15.6, -1.3, 5.6, -2.2, 59.02 }, { 3.4, -5.6, 4.6, -15, -1.4, 5.5, -2.1, 53 }, { PLOP, -11.4, 4.6, -18, -2.2, 4.8, -4.6, 55 }, { 5.7, -10.8, 4.2, -18, -2.3, 4.6, -4.8, 53 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		kit.fan(v, 0.8 + 0.9 * hill(t, HOT, HOT + 0.25, 3.6, 3.9), t)
		v.body += V3(0, 0.05 * sin(t * 2.2), 0)
		-- Зуб на зуб не попадает, под крылом отпускает.
		local cold = 1 - ease((t - 1.6) / 0.7)
		v.man.at += V3(0.035 * cold * sin(t * 48), 0, 0)
		v.man.chest += V3(0.03 * cold * sin(t * 44), 0, 0)
		-- Жарко: пляшет на месте.
		local hot = hill(t, HOT + 0.15, 3.3, OUT - 0.1, OUT)
		v.feet.LF, v.feet.RF = V3(0, 0.45 * hot * max(0, sin(t * 20)), 0), V3(0, 0.45 * hot * max(0, -sin(t * 20)), 0)
		v.add("Jaw", -0.25 * hill(t, HOT, HOT + 0.1, 3.5, 3.7) - 0.3 * hill(t, OUT + 0.05, OUT + 0.15, 4.6, 4.9), 0, 0)
		-- Раздулся от усердия.
		local puff = hill(t, HOT, HOT + 0.2, 3.55, 3.75)
		v.turn += V3(0, 0, 0.02 * puff * sin(t * 40))
		for i = 1, 3 do
			v.add(`WingL{i}`, 0, 0, 0.03 * sin(t * 2.2 - 0.5 * i) + 0.03 * puff * sin(t * 40))
		end
	end,
	cues = {
		{ SCOOP - 0.2, function() Sound.play("snow_throw", 0.8, 0.3) end }, { SCOOP + 0.2, function(c: Cuddle.Scene) kit.fire(c, X, 1, IN - 1, 8, 5, 0.6) Sound.play("snow_man", 1.1, 0.4) end }, { 2.2, function(c: Cuddle.Scene) steam(c, X, 5.6, IN - 0.4, 5) Sound.play("steam", 1.4, 0.2) end }, { 2.65, function(c: Cuddle.Scene) steam(c, X, 5.6, IN - 0.4, 6) end },
		{ HOT, function(c: Cuddle.Scene) kit.embers(c, "Chest", V3(0, 6, -2), 26) kit.fire(c, X, 0.5, IN - 0.6, 16, 9, 0.8) Sound.play("fire", 1.2, 0.45) end }, { 3.3, function(c: Cuddle.Scene) steam(c, X, 5.6, IN - 0.4, 10) kit.embers(c, "Chest", V3(0, 6, -2), 14) end }, { 3.55, function(c: Cuddle.Scene) steam(c, X, 5.6, IN - 0.4, 12) end }, { OUT, function() Sound.play("jump", 1.2, 0.4) end },
		{ PLOP, function(c: Cuddle.Scene) Kit.snow(c, -4, -8.3, 18, 1.8, 14) steam(c, -4, 0.6, -8.6, 22) Sound.play("snow_hit", 1, 0.5) Sound.play("steam", 0.9, 0.55) end }, { PLOP + 0.35, function(c: Cuddle.Scene) steam(c, -4, 0.6, -8.6, 14) end }, { 4.95, function(c: Cuddle.Scene) steam(c, -4, 3.4, -8.8, 5) end },
	},
}
kit.wing(WARM.bones, "L", { { 0, REST }, { 0.9, REST }, { SCOOP - 0.15, BOOM }, { SCOOP + 0.18, SHIELD, snap = true }, { OUT - 0.2, SHIELD }, { OUT + 0.05, BOOM, snap = true }, { 4.4, REST }, { 7, REST } })
kit.wing(WARM.bones, "R", { { 0, REST }, { 1.2, REST }, { 1.6, FOLD }, { HOT, FOLD }, { HOT + 0.2, GLORY }, { 3.6, GLORY }, { 4.3, REST }, { 7, REST } })

-- Урок полёта: гость машет руками, феникс показал, как надо. Гость и правда завис. Крылья сложились, а он ещё не заметил.
local FLAPS, LOST, SIT = { 1.75, 2.25, 2.75 }, 3.35, 4.15
local Z = -9.4
local UP, DOWN = BOOM, { V3(-0.2, -0.3, 0.75), V3(-0.15, -0.25, 0.45), V3(-0.1, -0.1, 0.3) }
local FLIGHT: Cuddle.Way = {
	id = "phoenix", long = 5.6, come = 0.7, of = OF, spot = V3(-0.5, -15, 0), quick = { { FLAPS[1] - 0.3, LOST }, { SIT - 0.35, SIT + 0.2 } }, leave = { { 0.7, 5.6, nil :: any, 5.6 } },
	feet = kit.stay(),
	body = { { 0, 0, 0, 0 }, { 1.3, 0, 0, 0 }, { 1.6, 0, -0.3, 0 }, { LOST, 0, 0, 0.2 }, { 5, 0, 0, 0 }, { 7, 0, 0, 0 } },
	turn = { { 0, 0 }, { 1.3, 0 }, { LOST, 0.04 }, { 5, 0.03 }, { 7, 0.03 } },
	bones = Kit.chain(NAMES, 0.04, {
		{ 0, PROUD }, { 0.8, { 0, 0, -0.1, -0.1 }, V3(0, 0, 0.35) }, { 1.15, { 0, 0, -0.1, -0.1 }, V3(0, 0, -0.35) }, { 1.45, { 0.1, 0.2, 0.1, 0.1 } }, { FLAPS[1], { -0.05, 0, 0, 0.1 } }, { 2.0, { 0.05, 0.1, 0.1, 0.15 } }, { FLAPS[2], { -0.05, 0, 0, 0.2 } }, { 2.5, { 0.05, 0.1, 0.1, 0.2 } }, { FLAPS[3], { -0.05, 0, 0, 0.25 } }, { LOST, { 0.05, 0.1, 0.05, 0.1 }, V3(0, 0, 0.3) }, { 3.75, { 0.05, 0.1, 0.05, 0.1 }, V3(0, 0, 0.35) }, { SIT + 0.05, { -0.05, -0.15, -0.15, 0.05 } },
		{ 4.5, { 0.12, 0.25, 0.15, 0.35 } }, { 7, { 0.12, 0.25, 0.15, 0.35 } },
	}),
	eyes = { { 0, 0 }, { 4.35, 0 }, { 4.5, 1 }, { 7, 1 } },
	man = {
		at = { { 0, -0.5, -0.03, -15 }, { 0.8, 0, -0.06, Z }, { 1.45, 0, -0.06, Z }, { FLAPS[1] - 0.02, 0, -0.35, Z }, { 2.05, 0, 1.6, Z - 0.6 }, { FLAPS[2], 0, 1.4, Z - 0.5 }, { 2.55, 0, 2.7, Z - 0.8 }, { FLAPS[3], 0, 2.5, Z - 0.7 }, { 3.05, 0, 3.6, Z - 0.9 }, { LOST, 0, 3.75, Z - 0.9 }, { SIT - 0.32, 0, 3.7, Z - 0.9 }, { SIT, 0, -1.6, Z - 1, snap = true } :: any, { 7, 0, -1.6, Z - 1 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.8, 0, pi - 0.35, 0 }, { 1.5, 0, pi - 0.45, 0 }, { 2.05, -0.15, pi - 0.5, 0.1 }, { FLAPS[2], -0.05, pi - 0.6, -0.12 }, { FLAPS[3], -0.1, pi - 0.7, 0.12 }, { LOST, 0, pi - 0.9, 0 }, { SIT - 0.32, 0, pi - 0.9, 0 }, { SIT, 0.35, pi - 0.8, 0 }, { SIT + 0.35, 0.1, pi - 0.7, 0 }, { 7, 0.1, pi - 0.7, 0 } },
		chest = { { 0, -0.05 }, { 0.9, 0.05 }, { 1.5, 0.05 }, { FLAPS[1], -0.15 }, { 2.05, 0.15 }, { LOST, 0.1 }, { SIT - 0.32, -0.1 }, { SIT, -0.3 }, { SIT + 0.35, 0.05 }, { 7, 0.05 } },
		nod = { { 0, 0.1 }, { 1.5, 0.3 }, { 2.05, 0.1 }, { 3.0, 0.25 }, { LOST + 0.05, 0.1 }, { 3.6, -0.45 }, { 3.72, -0.45 }, { 3.85, 0.1 }, { SIT, -0.1 }, { 4.6, 0.35 }, { 7, 0.3, 0, 0.1 } },
		gaze = { { 0, "Head", 0, 9.5, -3, hold = 1.8 }, { 2.3, "w", -12, 7, -16, hold = 1.0 }, { 3.62, "w", 0, 0, Z - 1.2, hold = 0.1 }, { 3.85, "w", -12, 7, -17, hold = 0.2 }, { 4.6, "Head", 0, 9.5, -3, hold = 0.25 }, { 5.1, "w", -12, 5, -16, hold = 3 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.5 } }, L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.5 } },
		seat = { { SIT - 0.2, 0 }, { SIT, -1 }, { 9, -1 } }, air = { { FLAPS[1] + 0.04, SIT, 0.2 } },
	},
	cam = {
		{ 0, -16.06, 5.77, -11.02, 0.65, 6.06, -4.51, 55.92 }, { 0.9, -16.4, 11.21, -9.93, 1.23, 6.49, -5.65, 51.96 }, { 2, -17.13, 6.8, -10.26, -2.17, 6.91, -4.52, 49.31 }, { 2.68, -16.6, 4.56, -14.48, 0.26, 6.59, -4.65, 45.74 }, { LOST, -14.37, 4.29, -18.39, 0.1, 7.32, -4.8, 44.42 }, { SIT + 0.1, -13.87, 3.82, -17.97, -0.18, 5.99, -4.93, 54.32 }, { 4.92, -14.77, 4.09, -18.46, 0, 5.88, -5.07, 55.64 }, { 5.6, -13.93, 3.94, -18.35, 0.07, 5.74, -5.15, 49.33 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		kit.fan(v, 0.8 + 0.6 * sin(t * 12.5) * hill(t, 1.6, 1.8, 3, 3.3), t)
		-- Каждый мах крыльев качает тело.
		for _, f in FLAPS do
			v.body += V3(0, 0.55 * hill(t, f - 0.12, f + 0.06, f + 0.08, f + 0.3), 0)
		end
		-- Перебирает ногами в воздухе, повис: замер, даже руки.
		local fly = hill(t, FLAPS[1] + 0.05, FLAPS[1] + 0.25, LOST, LOST + 0.15)
		v.feet.LF, v.feet.RF = V3(0, 0.3 * fly * sin(t * 11), -0.45 * fly * sin(t * 11)), V3(0, -0.3 * fly * sin(t * 11), 0.45 * fly * sin(t * 11))
		v.man.at += V3(0, 0.06 * hill(t, LOST, LOST + 0.1, SIT - 0.35, SIT - 0.3) * sin(t * 9), 0)
		local laugh = hill(t, 4.4, 4.55, 7, 8)
		v.add("Jaw", -0.3 * laugh * (0.6 + 0.4 * sin(t * 14)), 0, 0)
		v.body += V3(0, 0.05 * sin(t * 2.2) + 0.08 * laugh * abs(sin(t * 12)), 0)
	end,
	cues = { { 0.95, function() Sound.play("snow_shake", 1.5, 0.25) end }, { SIT, function(c: Cuddle.Scene) Kit.snow(c, 0, Z - 1, 24, 2, 16) Fx.shake(0.25) Sound.play("snow_hit", 0.9, 0.6) end }, { 3.62, function() Sound.play("oops", 1.1, 0.4) end }, { 4.45, function() Sound.voice("phoenix", "soft", nil, 0.35) end } },
}
do
	local man: any = FLIGHT.man
	-- Руками машет: сам по себе часто, вместе с крыльями в такт.
	local function flap(t0: number, t1: number)
		man.R[#man.R + 1], man.L[#man.L + 1] = { t0, "r", 1.25, 0.75, 0 }, { t0, "l", 1.25, 0.75, 0 }
		man.R[#man.R + 1], man.L[#man.L + 1] = { t1, "r", 1.1, -1.0, 0 }, { t1, "l", 1.1, -1.0, 0 }
	end
	for t = 0.85, 1.35, 0.24 do
		flap(t, t + 0.12)
	end
	local keys: { any } = { { 0, REST }, { 1.3, REST } }
	for _, t in FLAPS do
		flap(t - 0.14, t + 0.12)
		table.insert(keys, { t - 0.14, UP })
		table.insert(keys, { t + 0.1, DOWN })
		table.insert(FLIGHT.cues, { t, function(c: Cuddle.Scene) Kit.snow(c, 4, -4, 12, 2, 20) Kit.snow(c, -4, -4, 12, 2, 20) Kit.snow(c, 0, Z, 10, 1.6, 15) kit.fire(c, 0, 8, 1, 10, 9, 0.7) Sound.play("snow_throw", 0.6, 0.45) end })
	end
	for _, k in { { 3.15, UP }, { LOST + 0.2, FOLD }, { 7, FOLD } } do
		table.insert(keys, k)
	end
	kit.wing(FLIGHT.bones, "L", keys)
	kit.wing(FLIGHT.bones, "R", keys)
	for _, h in { { man.R, "r" }, { man.L, "l" } } :: { any } do
		for _, k in { { LOST - 0.05, 1.3, 0.6, 0 }, { LOST + 0.1, 1.45, 0.05, 0 }, { SIT - 0.34, 1.45, 0.05, 0 }, { SIT - 0.12, 1.0, 1.1, -0.2 }, { SIT + 0.08, 0.75, -1.05, 0.5 }, { 7, 0.75, -1.05, 0.5 } } do
			table.insert(h[1], { k[1], h[2], k[2], k[3], k[4] })
		end
	end
	table.sort(FLIGHT.cues, function(a: any, b: any)
		return a[1] < b[1]
	end)
end
return { WARM, FLIGHT }
