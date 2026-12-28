--!strict
-- Птица-секретарь, короткие встречи. «Смирно»: выправляет осанку клювом и сама же срывает смотр, щекоча хохолком нос.
-- «На одной ноге»: соревнование, которое новобранец не выиграет: старшина подглядывает и сбивает крылом.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local FULL = require(script.Parent.Secretary) :: Cuddle.Way
local kit: any = (FULL :: any).kit
local OF = FULL.of

local V3 = Vector3.new
local sin, pi, abs = math.sin, math.pi, math.abs
local hill = Cuddle.hill
local NAMES, PROUD, FOLD = kit.NAMES, kit.PROUD, kit.FOLD

-- Смирно.
local Z = -5.35
local BELLY, CHIN, TICK, BOOM = 1.3, 1.85, 2.45, 3.3
local still = kit.stay()
for _, k in { { BOOM + 0.05, "s", 0, 0, 0 }, { BOOM + 0.27, "s", 0, 1.7, 0, lift = 0.7 } } do
	table.insert(still.LegR, k)
end
for _, k in { { BOOM + 0.24, "s", 0, 0, 0 }, { BOOM + 0.46, "s", 0, 1.7, 0, lift = 0.6 } } do
	table.insert(still.LegL, k)
end
local ATTENTION: Cuddle.Way = {
	id = "dune_secretary", long = 5.2, come = 0.5, of = OF, spot = V3(0.5, -13, 0), quick = { { BELLY - 0.12, BELLY + 0.15 }, { CHIN - 0.12, CHIN + 0.2 }, { BOOM - 0.1, BOOM + 0.5 } }, leave = { { 0.5, 5.2, nil :: any, 5.2 } },
	body = { { 0, 0, 0, 0 }, { 0.9, 0, 0, 0 }, { BELLY - 0.12, 0, 0.05, 0.25 }, { BELLY, 0, -0.45, -1.2 }, { BELLY + 0.2, 0, -0.1, -0.2 }, { CHIN - 0.12, 0, -0.3, -0.1 }, { CHIN, 0, -0.25, -0.75 }, { CHIN + 0.25, 0, 0, -0.1 }, { TICK - 0.05, 0, -0.3, -0.7 }, { BOOM - 0.1, 0, -0.35, -0.7 }, { BOOM + 0.12, 0, 0.35, 0.6 }, { BOOM + 0.42, 0, -0.2, 1.8 }, { 4.1, 0, 0, 1.6 }, { 6, 0, 0, 1.6 } },
	turn = { { 0, 0.05 }, { 0.9, 0.05 }, { BELLY, -0.15 }, { BELLY + 0.2, 0.05 }, { CHIN, 0.02 }, { TICK, -0.1 }, { BOOM - 0.1, -0.12 }, { BOOM + 0.1, 0.35 }, { BOOM + 0.45, -0.06 }, { 4.1, 0.05 }, { 6, 0.05 } },
	bones = Kit.chain(NAMES, 0.02, {
		{ 0, PROUD }, { 0.85, PROUD, V3(0, 0, 0.2) }, { BELLY - 0.12, { 0.1, 0.15, -0.2 } }, { BELLY, { -0.3, -0.75, 0.35 } }, { BELLY + 0.2, { 0, 0, -0.1 } }, { CHIN - 0.12, { -0.2, -0.75, -0.1 } }, { CHIN, { -0.25, -0.6, 0.6 } }, { CHIN + 0.25, PROUD }, { TICK - 0.05, { -0.2, -0.4, -0.75 } }, { BOOM - 0.12, { -0.2, -0.42, -0.8 } },
		{ BOOM + 0.08, { 0.25, 0.55, 0.45 } }, { BOOM + 0.4, { 0.05, 0.1, 0 } }, { 3.95, { 0.05, 0.1, 0 } }, { 4.1, { 0.05, 0.1, 0.05 }, V3(0, 0, 0.35) }, { 4.45, { 0.05, 0.1, 0.05 }, V3(0, 0, 0.35) }, { 4.6, { 0.1, 0.15, 0 } }, { 6, { 0.1, 0.15, 0 } },
	}),
	feet = still,
	eyes = { { 0, 0 }, { 0.9, 0.4 }, { TICK - 0.1, 0 }, { TICK, 1 }, { BOOM - 0.05, 1 }, { BOOM, 0 }, { 6, 0 } },
	man = {
		at = { { 0, 0.5, -0.03, -13 }, { 0.75, 0, -0.07, Z }, { BELLY, 0, 0, Z }, { BELLY + 0.08, 0, 0.02, Z - 0.12 }, { CHIN, 0, 0.02, Z }, { TICK, 0, 0, Z }, { 3.1, 0, 0, Z - 0.1 }, { BOOM - 0.08, 0, -0.05, Z - 0.25 }, { BOOM + 0.04, 0, -0.35, Z }, { BOOM + 0.35, 0, -0.06, Z }, { 6, 0, -0.02, Z } },
		turn = { { 0, -0.13, pi, 0 }, { 0.75, 0.03, 0.8 * pi, 0 }, { BELLY, 0, 0.74 * pi, 0 }, { 3.1, 0.06, 0.74 * pi, 0 }, { BOOM + 0.05, -0.25, 0.76 * pi, 0 }, { BOOM + 0.4, 0, 0.74 * pi, 0 }, { 6, 0.02, 0.72 * pi, 0 } },
		chest = { { 0, -0.05 }, { 0.85, -0.22 }, { BELLY - 0.02, -0.24 }, { BELLY + 0.1, 0.24 }, { TICK, 0.18 }, { 3.0, 0.22 }, { BOOM - 0.08, 0.38 }, { BOOM + 0.05, -0.5 }, { BOOM + 0.4, 0.02 }, { 4.2, 0.18 }, { 6, 0.18 } },
		nod = { { 0, 0.1 }, { 0.85, -0.15 }, { CHIN - 0.02, -0.15 }, { CHIN + 0.08, 0.35 }, { CHIN + 0.3, 0.1 }, { TICK, 0.1 }, { 3.0, 0.2 }, { BOOM - 0.08, 0.45 }, { BOOM + 0.05, -0.55 }, { BOOM + 0.4, 0 }, { 4.1, 0.12 }, { 6, 0.1, 0, -0.1 } },
		gaze = { { 0, "Head", 0, 6, -2, hold = 1.1 }, { BELLY + 0.2, "w", -7, 5, -10, hold = 1.0 }, { BOOM + 0.45, "Head", 0, 6, -2, hold = 0.5 }, { 4.4, "w", -8, 5, -9, hold = 2 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.5 }, { 0.9, "r", 0.12, -1.75, 0 }, { 3.0, "r", 0.12, -1.75, 0 }, { BOOM - 0.08, "r", 0.7, -1.1, 0.4 }, { BOOM + 0.06, "r", 0.4, -0.6, -1.0 }, { BOOM + 0.4, "r", 0.2, -1.5, -0.3 }, { 4.0, "r", 0.3, -1.4, -0.3 }, { 4.2, "h", 0.72, 0.28, -0.42, n = V3(0.5, 0, -0.8), hold = 2 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.5 }, { 0.92, "l", 0.12, -1.75, 0 }, { 3.0, "l", 0.12, -1.75, 0 }, { BOOM - 0.08, "l", 0.7, -1.1, 0.4 }, { BOOM + 0.08, "l", 0.4, -0.7, -1.0 }, { BOOM + 0.4, "l", 0.12, -1.75, 0 }, { 6, "l", 0.12, -1.75, 0 } },
	},
	cam = {
		{ 0, -12.91, 4.3, -8.3, 0.59, 5.5, -3.39, 59.58 }, { 0.95, -10.52, 5.59, -1.8, 0, 4.8, -3.3, 53.68 }, { 1.7, -10.64, 3.39, -6.69, -0.4, 3.95, -3.12, 48.95 }, { TICK, -10.73, 4.98, -8.7, -0.08, 4.46, -4.19, 49.26 }, { BOOM - 0.1, -10.55, 5.03, -7.55, 0.49, 4.14, -4.04, 48.51 }, { BOOM + 0.2, -12.11, 4.65, -7.99, 0, 5.2, -2.8, 52.55 }, { 4.35, -10.59, 5.14, -8.23, -1.09, 3.66, -3.22, 52.05 }, { 5.2, -10.44, 4.48, -8.53, -0.04, 4.68, -2.93, 54.01 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		-- Хохолок сам по себе ходит под носом. Нос терпит, плечи дрожат.
		local tick = hill(t, TICK, TICK + 0.1, BOOM - 0.12, BOOM - 0.05)
		v.add("Head", 0.06 * tick * sin(t * 13), 0, 0.12 * tick * sin(t * 13 + 1))
		v.add("Crest", 0.25 * tick * sin(t * 26), 0, 0.2 * tick * sin(t * 13))
		local hold = hill(t, TICK + 0.15, BOOM - 0.15, BOOM - 0.08, BOOM - 0.04)
		v.man.at += V3(0.05 * hold * sin(t * 45), 0, 0)
		v.man.nod += V3(0, 0.12 * hill(t, TICK, TICK + 0.1, 2.95, 3.05) * sin(t * 21), 0)
		-- От чиха хохолок торчком, и долго не укладывается.
		kit.fan(v, 0.3 * hill(t, 0.9, 1.0, 1.2, 1.5) + 1.25 * hill(t, BOOM, BOOM + 0.12, 4.6, 5.6) * (1 + 0.12 * sin(t * 24) * hill(t, BOOM, BOOM + 0.05, BOOM + 0.1, BOOM + 0.7)))
		v.add("Tail", -0.4 * hill(t, BOOM, BOOM + 0.08, BOOM + 0.3, BOOM + 0.6) + 0.05 * sin(t * 1.9), 0.15 * sin(t * 1.4), 0)
		v.body += V3(0.04 * hill(t, BOOM + 0.45, BOOM + 0.5, 3.9, 4.05) * sin(t * 50), 0, 0)
	end,
	cues = {
		{ BELLY, function() Sound.play("click", 0.9, 0.4) end }, { BELLY + 0.05, function() Sound.voice("dune_secretary", "call", nil, 0.2) end }, { CHIN, function() Sound.play("click", 1.2, 0.4) end },
		{ BOOM - 0.15, function() Sound.voice("dune_secretary", "puff", nil, 0.3) end }, { BOOM + 0.02, function(c: Cuddle.Scene) Fx.shake(0.25) Kit.puff(c, "Head", V3(0, 6.2, -2), V3(0, 6, 9), 14, 1.4, 17, 40) Sound.voice("dune_secretary", "puff", nil, 0.55) end },
		{ BOOM + 0.27, function(c: Cuddle.Scene) Kit.snow(c, 0.5, 1.2, 6, 1, 9) end }, { BOOM + 0.46, function(c: Cuddle.Scene) Kit.snow(c, -0.5, 1.2, 6, 1, 9) Sound.play("oops", 1.1, 0.3) end }, { 4.62, function() Sound.play("click", 0.8, 0.4) end },
	},
}
kit.wing(ATTENTION.bones, "R", { { 0, FOLD }, { BOOM, FOLD }, { BOOM + 0.12, kit.WIDE, snap = true }, { BOOM + 0.35, kit.WIDE }, { 4.0, FOLD }, { 7, FOLD } })
kit.wing(ATTENTION.bones, "L", { { 0, FOLD }, { BOOM, FOLD }, { BOOM + 0.12, kit.WIDE, snap = true }, { BOOM + 0.35, kit.WIDE }, { 4.0, FOLD }, { 4.45, FOLD }, { 4.62, kit.HONOR, snap = true }, { 7, kit.HONOR } })

-- На одной ноге.
local X, UP, PEEK, POKE = -3.7, 1.15, 2.75, 3.35
local FLOP = POKE + 0.42
local BAR = { V3(-0.2, -0.95, -0.2), V3(-0.1, -0.75, -0.1), V3(-0.05, -0.3, -0.05) }
local legs = kit.stay()
for _, k in { { UP - 0.2, "s", 0, 0, 0 }, { UP, "Body", 0.55, 2.3, -0.5, pitch = -0.9 }, { FLOP + 0.1, "Body", 0.55, 2.3, -0.5, pitch = -0.9 }, { FLOP + 0.28, "s", 0, 0, 0 } } do
	table.insert(legs.LegR, k)
end
local BALANCE: Cuddle.Way = {
	id = "dune_secretary", long = 5.3, come = 0.5, of = OF, spot = V3(0.5, -13, 0), quick = { { POKE - 0.1, FLOP + 0.1 } }, leave = { { 0.5, 5.3, nil :: any, 5.3 } },
	body = { { 0, 0, 0, 0 }, { UP - 0.15, 0.1, -0.1, 0 }, { UP + 0.05, -0.4, 0.1, 0 }, { FLOP + 0.12, -0.4, 0.1, 0 }, { FLOP + 0.3, 0, -0.25, 0 }, { FLOP + 0.55, 0, 0.05, 0 }, { 6, 0, 0, 0 } },
	turn = { { 0, 0.05 }, { UP, 0.04, 0, 0.04 }, { POKE - 0.15, 0.04, 0, -0.03 }, { POKE, 0.02, 0.05, 0.12 }, { FLOP, 0.04, 0, 0.04 }, { FLOP + 0.4, 0.12, 0.25, 0 }, { 6, 0.08, 0.25, 0 } },
	bones = Kit.chain(NAMES, 0.04, {
		{ 0, PROUD }, { UP, PROUD }, { PEEK, PROUD }, { PEEK + 0.12, PROUD, V3(0, 0.75, 0) }, { POKE - 0.25, PROUD, V3(0, 0.75, 0) }, { POKE - 0.12, PROUD }, { FLOP + 0.05, PROUD }, { FLOP + 0.3, { 0.1, 0.25, 0.1 } }, { FLOP + 0.55, { 0, 0, -0.1 }, V3(0, 0.6, 0.15) }, { 4.8, { 0, 0, -0.1 }, V3(0, 0.6, 0.3) }, { 6, { 0, 0, -0.1 }, V3(0, 0.6, 0.2) },
	}),
	feet = legs,
	eyes = { { 0, 0 }, { UP, 0 }, { UP + 0.1, 1 }, { PEEK, 1 }, { PEEK + 0.06, 0 }, { POKE - 0.2, 0 }, { POKE - 0.14, 1 }, { FLOP + 0.05, 1 }, { FLOP + 0.15, 0 }, { 6, 0 } },
	man = {
		at = { { 0, 0.5, -0.03, -13 }, { 0.65, X + 0.4, -0.07, -3.2 }, { 0.95, X, -0.03, -1.6 }, { UP, X, -0.05, -1.6 }, { POKE + 0.05, X, -0.05, -1.6 }, { POKE + 0.2, X - 0.7, 0.05, -1.7 }, { FLOP, X - 1.7, -1.6, -1.9, snap = true } :: any, { 6, X - 1.7, -1.6, -1.9 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.6, -0.1, pi - 0.5, 0 }, { 0.95, 0, 0.1, 0 }, { UP, 0, 0, 0 }, { POKE + 0.02, 0, 0, 0 }, { POKE + 0.22, 0, 0, 0.55 }, { FLOP, 0.1, -0.2, 0.2 }, { FLOP + 0.35, 0.08, -0.3, 0 }, { 6, 0.08, -0.3, 0 } },
		chest = { { 0, -0.05 }, { UP, 0.05 }, { POKE, 0 }, { FLOP, -0.15 }, { FLOP + 0.4, 0.05 }, { 6, 0 } },
		nod = { { 0, 0.1 }, { UP, 0 }, { POKE + 0.15, 0.1, 0, -0.3 }, { FLOP, -0.2 }, { FLOP + 0.4, 0.15 }, { 6, 0.1, 0, 0.1 } },
		gaze = { { 0.95, "Head", 0, 6, -2, hold = 0.35 }, { 1.5, "w", X, 4.6, -20, hold = 0.9 }, { 2.55, "w", X, 2, -8, hold = 0.4 }, { FLOP + 0.2, "Head", 0, 6, -2, hold = 0.6 }, { 4.75, "w", X, 4, -20, hold = 2 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { UP, "r", 1.45, -0.1, -0.2 }, { POKE + 0.05, "r", 1.45, -0.1, -0.2 }, { POKE + 0.22, "r", 0.9, 1.2, -0.3 }, { FLOP, "r", 0.7, -1.1, 0.5 }, { 4.2, "r", 0.7, -1.1, 0.5 }, { 4.5, "r", 0.0, -0.9, -0.95 }, { 6, "r", 0.0, -0.9, -0.95 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { UP, "l", 1.45, -0.1, -0.2 }, { POKE + 0.05, "l", 1.45, -0.1, -0.2 }, { POKE + 0.22, "l", 1.3, -0.6, -0.2 }, { FLOP, "l", 0.8, -1.05, 0.45 }, { 6, "l", 0.8, -1.05, 0.45 } },
		seat = { { POKE + 0.15, 0 }, { FLOP, -1 }, { 7, -1 } }, air = { { POKE + 0.1, FLOP + 0.03, 0.1 } },
	},
	cam = {
		{ 0, -11.77, 5.32, -17.95, -1, 4.6, -3, 62 }, { 0.95, -5.6, 4.6, -14, -1.9, 4.5, -1.6, 50 }, { UP + 0.4, -4.6, 4.5, -13.2, -1.9, 4.5, -1.6, 48 }, { 2.35, -4.16, 4.5, -12.77, -1.92, 4.5, -1.6, 49.05 }, { POKE - 0.2, -4, 4.5, -12.6, -2, 4.5, -1.6, 49.37 }, { FLOP, -4.6, 4.2, -13.8, -2.5, 4, -1.6, 51 }, { 4.54, -4.72, 4.08, -13.65, -2.56, 3.88, -1.6, 50.24 }, { 5.3, -4.8, 4, -13.4, -2.6, 3.8, -1.6, 49 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		-- Старшина стоит как влитая. Новобранца мотает всё сильнее, руки мельницей.
		local stand = hill(t, UP - 0.2, UP, POKE + 0.1, POKE + 0.25)
		local shaky = stand * math.clamp((t - 1.5) / 1.6, 0.12, 1)
		v.feet.RF = V3(0.15, 1.45, -0.55) * stand
		v.man.turn += V3(0.05 * shaky * sin(t * 7 + 1), 0, 0.26 * shaky * sin(t * 9.5))
		v.man.at += V3(-0.24 * shaky * sin(t * 9.5), 0, 0)
		v.man.chest += V3(0, 0, -0.16 * shaky * sin(t * 9.5 - 0.6))
		v.hands.R = V3(0, 1.05 * shaky * sin(t * 9.5), 0.2 * shaky * sin(t * 9.5 + 1.5))
		v.hands.L = V3(0, -1.05 * shaky * sin(t * 9.5), 0.2 * shaky * sin(t * 9.5 - 1.5))
		v.body += V3(0, 0.03 * sin(t * 2.6), 0)
		-- Смеётся всем веером.
		local laugh = hill(t, FLOP + 0.35, FLOP + 0.5, 5.2, 6)
		kit.fan(v, 0.2 * hill(t, PEEK, PEEK + 0.1, POKE - 0.2, POKE - 0.1) + laugh * (1 + 0.2 * sin(t * 11)))
		v.add("Head", 0.12 * laugh * abs(sin(t * 11)), 0, 0)
		v.body += V3(0, 0.08 * laugh * abs(sin(t * 11)), 0)
		v.man.chest += V3(0.08 * laugh * sin(t * 13), 0, 0)
		v.add("Tail", 0.05 * sin(t * 1.9), 0.3 * laugh * sin(t * 11), 0)
	end,
	cues = {
		{ UP, function() Sound.play("click", 1.3, 0.3) end }, { 1.9, function() Sound.play("creak", 1.6, 0.2) end }, { 2.4, function() Sound.play("creak", 1.8, 0.25) end }, { PEEK + 0.06, function() Sound.play("near", 1.5, 0.3) end },
		{ POKE, function() Sound.play("boing", 1.6, 0.4) end }, { POKE + 0.1, function() Sound.play("oops", 1.3, 0.35) end }, { FLOP, function(c: Cuddle.Scene) Kit.snow(c, X - 1.7, -1.9, 16, 1.6, 14) Fx.shake(0.1) Sound.play("snow_hit", 1.1, 0.5) end },
		{ FLOP + 0.28, function(c: Cuddle.Scene) Kit.snow(c, 0.5, -0.4, 6, 1, 9) Sound.play("land", 1.3, 0.35) end }, { FLOP + 0.6, function() Sound.voice("dune_secretary", "call", nil, 0.3) end },
	},
}
kit.wing(BALANCE.bones, "R", { { 0, FOLD }, { 7, FOLD } })
kit.wing(BALANCE.bones, "L", { { 0, FOLD }, { POKE - 0.22, FOLD }, { POKE, BAR, snap = true }, { POKE + 0.2, BAR }, { FLOP + 0.1, FOLD }, { 7, FOLD } })
return { ATTENTION, BALANCE }
