--!strict
-- Короткие встречи с броненосцем: перечихались и слепил из игрока снеговика.
local Debris = game:GetService("Debris")
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)
local full: any = require(script.Parent.Armadillo)
local kit = full.kit

local V3, CF = Vector3.new, CFrame.new
local sin, pi, abs, max = math.sin, math.pi, math.abs, math.max
local hill, ease = Cuddle.hill, Cuddle.ease
local OF: Cuddle.Species, NAMES, REST = full.of, kit.NAMES, kit.REST

-- Перечихались: от спор чихнул игрок, броненосец подпрыгнул и ответил так, что гостя сдуло. А потом чихнули хором.
local DUST, HIS, MINE, FLOP, BOTH = 0.95, 1.85, 3.15, 3.62, 4.5
local Z, SEAT = -8.7, -12.3
local feet = Kit.legs()
Kit.stand(feet, HIS + 0.05)
Kit.leap(feet, HIS + 0.05, HIS + 0.36, 0, 0.7, 0, V3(0.95, 0.9, -1.1), V3(0.95, 0.9, 1.4))
local SNEEZE: Cuddle.Way = {
	id = "shroom_armadillo", long = 5.1, come = 0.7, of = OF, spot = V3(-1, -14, 0), quick = { { HIS - 0.05, HIS + 0.4 }, { MINE - 0.05, FLOP + 0.1 }, { BOTH - 0.05, BOTH + 0.2 } }, leave = { { 0.7, 5.1, nil :: any, 5.1 } },
	feet = feet,
	body = { { 0, 0, 0, 0 }, { 0.8, 0, 0, 0 }, { DUST, 0, -0.15, 0 }, { 1.35, 0, 0, 0 }, { HIS + 0.02, 0, -0.1, 0 }, { HIS + 0.2, 0, 0.9, 0.4 }, { HIS + 0.38, 0, -0.35, 0.7 }, { 2.4, 0, 0, 0.7 }, { 2.7, 0, 0.1, 0.9 }, { MINE - 0.08, 0, 0.1, 1.15 }, { MINE + 0.08, 0, -0.45, 0.3 }, { MINE + 0.3, 0, -0.1, 0.6 }, { 4.1, 0, 0, 0.7 }, { BOTH - 0.05, 0, 0.12, 0.9 }, { BOTH + 0.06, 0, -0.25, 0.6 }, { 5, 0, 0, 0.7 }, { 6, 0, 0, 0.7 } },
	turn = { { 0, 0 }, { HIS, 0 }, { HIS + 0.2, 0.14 }, { HIS + 0.4, -0.04 }, { 2.5, 0 }, { MINE - 0.08, 0.1 }, { MINE + 0.08, -0.08 }, { MINE + 0.35, 0 }, { BOTH - 0.05, 0.06 }, { BOTH + 0.06, -0.06 }, { 5, 0 }, { 6, 0 } },
	bones = Kit.chain(NAMES, 0.03, {
		{ 0, REST }, { 0.85, REST, V3(0.1, 0, 0) }, { 1.4, { 0, 0.1 } }, { HIS, { 0, 0.15 }, V3(0, 0, 0.2) }, { HIS + 0.2, { 0.15, 0.5 } }, { HIS + 0.4, { -0.05, 0 } }, { 2.2, { 0, 0.1 }, V3(0, 0, 0.35) }, { 2.45, { 0, 0.1 }, V3(0, 0, 0.35) }, { 2.65, { 0.05, 0.25 } }, { 2.8, { 0.08, 0.3 } }, { 2.88, { 0.05, 0.2 } }, { MINE - 0.05, { 0.24, 0.65 } }, { MINE + 0.06, { -0.22, -0.35 }, snap = true },
		{ MINE + 0.3, { -0.02, 0.05 } }, { 3.95, { 0, 0.05 }, V3(0, 0, -0.35) }, { 4.2, { 0, 0.1 }, V3(0, 0, -0.35) }, { BOTH - 0.06, { 0.1, 0.4 } }, { BOTH + 0.05, { -0.08, -0.15 } }, { 4.85, { 0, 0.15 }, V3(0, 0, 0.2) }, { 6, { 0, 0.15 }, V3(0, 0, -0.15) },
	}),
	man = {
		at = { { 0, -1, -0.03, -14 }, { 0.75, 0, -0.06, Z }, { 1.3, 0, -0.04, Z }, { 1.75, 0, 0, Z - 0.2 }, { HIS, 0, -0.25, Z + 0.35 }, { 2.2, 0, -0.04, Z }, { 2.7, 0, -0.1, Z - 0.3 }, { MINE + 0.02, 0, -0.4, Z - 0.3 }, { MINE + 0.2, 0, 0.6, Z - 1.6 }, { FLOP, 0, -1.6, SEAT + 0.7, snap = true } :: any, { FLOP + 0.3, 0, -1.6, SEAT }, { 6, 0, -1.6, SEAT } },
		turn = { { 0, -0.12, pi, 0 }, { 0.8, 0, pi, 0 }, { 1.25, 0.05, pi - 1.1, 0 }, { 1.75, 0.3, pi - 1.1, 0 }, { HIS, -0.45, pi - 0.5, 0 }, { 2.2, 0, pi - 0.9, 0 }, { 2.7, 0.1, pi - 0.6, 0 }, { MINE + 0.02, 0.05, pi, 0 }, { MINE + 0.2, 0.6, pi, 0 }, { FLOP, 0.35, pi, 0 }, { FLOP + 0.25, 0.05, pi - 0.8, 0 }, { 4.2, 0.08, pi - 0.8, 0 }, { BOTH - 0.03, 0.2, pi - 0.8, 0 }, { BOTH + 0.05, -0.2, pi - 0.75, 0 }, { 4.85, 0.05, pi - 0.8, 0 }, { 6, 0.05, pi - 0.8, 0 } },
		chest = { { 0, -0.05 }, { 1.3, 0.1 }, { 1.75, 0.35 }, { HIS, -0.5 }, { 2.2, 0.05 }, { 2.7, -0.1 }, { MINE, -0.25 }, { FLOP, -0.2 }, { FLOP + 0.35, 0.05 }, { BOTH - 0.05, 0.25 }, { BOTH + 0.05, -0.3 }, { 4.9, 0.05 }, { 6, 0.05 } },
		nod = { { 0, 0.05 }, { 1.3, 0.2 }, { 1.75, 0.45 }, { HIS, -0.45 }, { 2.2, 0.1 }, { 2.7, 0 }, { MINE, -0.3 }, { FLOP, 0 }, { BOTH - 0.05, 0.4 }, { BOTH + 0.05, -0.4 }, { 4.9, 0.05, 0, 0.15 }, { 6, 0.05, 0, -0.1 } },
		gaze = { { 0, "Head", 0, 3.4, -2, hold = 1.1 }, { 1.25, "w", -10, 5, -14, hold = 0.45 }, { 2.1, "Head", 0, 3.4, -2, hold = 0.9 }, { FLOP + 0.3, "Head", 0, 3.4, -2, hold = 0.4 }, { 4.75, "w", -10, 4, -17, hold = 2 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 1.1, "r", 0.2, 0.1, -1.0 }, { 1.4, "r", 0.7, -0.6, -0.6 }, { 1.75, "r", 1.0, 0, -0.4 }, { HIS, "h", 0.3, -0.15, -0.75, n = V3(0, 0, -1) }, { 2.25, "r", 0.4, -0.9, -0.8 }, { 2.6, "r", 0.5, 0, -1.1 }, { 2.95, "h", 0.35, 0.15, -0.95, n = V3(0, 0, -1), hold = 0.22 }, { MINE + 0.2, "r", 1.1, 0.4, -0.7 }, { FLOP, "r", 0.7, -1.05, 0.5, hold = 0.6 }, { BOTH - 0.03, "r", 0.6, -0.2, -0.9 }, { BOTH + 0.05, "h", 0.3, -0.15, -0.75, n = V3(0, 0, -1), hold = 0.15 }, { 4.95, "r", 0.7, -1.05, 0.5 }, { 6, "r", 0.7, -1.05, 0.5 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 1.4, "l", 0.7, -0.7, -0.5 }, { 1.75, "l", 1.0, -0.1, -0.4 }, { HIS, "h", -0.3, -0.2, -0.75, n = V3(0, 0, -1) }, { 2.25, "l", 0.4, -1.2, -0.5 }, { 2.97, "h", -0.35, 0.05, -0.95, n = V3(0, 0, -1), hold = 0.2 }, { MINE + 0.2, "l", 1.1, 0.5, -0.7 }, { FLOP, "l", 0.7, -1.05, 0.5 }, { 6, "l", 0.7, -1.05, 0.5 } },
		seat = { { MINE + 0.2, 0 }, { FLOP, -1 }, { 7, -1 } }, air = { { MINE + 0.04, FLOP + 0.04, 0.2 } },
	},
	cam = {
		{ 0, -14.36, 5.23, -9.83, 0.24, 3.4, -3.98, 57.11 }, { 0.9, -13.09, 6.21, -5.3, 0, 3.6, -5, 51 }, { 1.65, -9.91, 4.15, -8.66, 0, 3.6, -5.09, 50.28 }, { 2.4, -9.97, 6.34, -5.9, 1.13, 3.47, -4.24, 51.27 }, { MINE + 0.1, -12.46, 3.98, -7.2, 0.39, 3.51, -6.39, 53.06 }, { FLOP + 0.3, -13.56, 3.62, -11.81, 0.1, 3.2, -7.79, 53.01 }, { 5.1, -14.4, 4.4, -10, 0, 3.2, -7.7, 48 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		-- Отряхнулся, споры облаком.
		local shake = hill(t, 0.82, DUST, 1.15, 1.4)
		v.body += V3(0.12 * shake * sin(t * 38), 0, 0)
		v.turn += V3(0, 0, 0.14 * shake * sin(t * 38))
		v.add("Head", 0, 0, 0.3 * shake * sin(t * 38 - 0.8))
		-- Щекочет в носу: сперва у гостя, потом у хозяина.
		v.man.at += V3(0, 0.04 * hill(t, 1.4, 1.6, 1.74, 1.8) * sin(t * 42), 0)
		local twitch = hill(t, 2.5, 2.65, MINE - 0.12, MINE - 0.05) + hill(t, 4.2, 4.3, BOTH - 0.1, BOTH - 0.05)
		v.add("Head", 0.04 * twitch * sin(t * 40), 0, 0)
		v.add("Jaw", -0.35 * hill(t, 2.7, MINE - 0.1, MINE + 0.1, MINE + 0.3) - 0.4 * hill(t, HIS + 0.05, HIS + 0.12, 2.1, 2.3) - 0.3 * hill(t, BOTH - 0.15, BOTH, BOTH + 0.1, BOTH + 0.25) - 0.18 * hill(t, 4.75, 4.85, 6, 7) * (0.6 + 0.4 * sin(t * 15)), 0, 0)
		local ear = -0.4 * hill(t, HIS, HIS + 0.1, 2.3, 2.5) + 0.6 * hill(t, MINE - 0.05, MINE + 0.04, MINE + 0.25, MINE + 0.5) + 0.1 * sin(t * 2.3)
		v.add("EarL", ear, 0, 0)
		v.add("EarR", ear, 0, 0)
		v.add("Tail1", 0.4 * hill(t, HIS, HIS + 0.1, 2.2, 2.5) + 0.05 * sin(t * 2), 0.15 * sin(t * 1.7) + 0.3 * hill(t, 4.7, 4.85, 6, 7) * sin(t * 14), 0)
		local laugh = hill(t, 4.72, 4.85, 6, 7)
		v.body += V3(0, 0.04 * sin(t * 2.4) + 0.08 * laugh * abs(sin(t * 12)), 0)
		v.man.chest += V3(0.08 * laugh * sin(t * 13), 0, 0)
	end,
	cues = {
		{ DUST, function(c: Cuddle.Scene) kit.spores(c, 11, 9) Sound.play("snow_shake", 1.3, 0.35) end }, { 1.3, function(c: Cuddle.Scene) Fx.burst(c.base * CF(0, 5.4, Z + 0.8), 9, { color = kit.SPORE, color2 = kit.MIST, size = 0.6, life = 0.7, speed = 3, gravity = 3, spread = 80, glow = 0.8 }) end },
		{ HIS - 0.02, function() Sound.voice("shroom_armadillo", "puff", nil, 0.5) end }, { HIS + 0.38, function(c: Cuddle.Scene) Kit.snow(c, 0, 0, 10, 1.3, 11) Sound.play("land", 1.2, 0.35) end },
		{ MINE - 0.02, function() Sound.voice("shroom_armadillo", "puff", nil, 0.7) end }, { MINE + 0.02, function(c: Cuddle.Scene) Kit.puff(c, "Head", V3(0, 2, -4.7), V3(0, 2.4, -14), 30, 1.9, 34, 22) kit.spores(c, 10, 12) Fx.shake(0.3) end }, { FLOP, function(c: Cuddle.Scene) Kit.snow(c, 0, SEAT + 0.6, 18, 1.7, 14) Sound.play("snow_hit", 1.1, 0.5) end },
		{ BOTH - 0.02, function() Sound.voice("shroom_armadillo", "puff", nil, 0.4) end }, { BOTH + 0.04, function(c: Cuddle.Scene) kit.spores(c, 6, 7) end },
	},
}

-- Снеговик: три взмаха лопатами, и гость по шею в снегу. Отошёл, полюбовался, приставил нос. Снеговик не выдержал.
local HEAVES, DONE, NOSE, BURST = { 1.05, 1.5, 1.95 }, 2.05, 3.05, 4.35
local AT = -9.2
local claws = Kit.legs()
for i, t in HEAVES do
	local name = if i % 2 == 1 then "LegFL" else "LegFR"
	local s = if name == "LegFL" then -1 else 1
	for _, k in { { t - 0.3, "s", 0, 0, 0 }, { t - 0.12, "Body", 1.1 * s, 0.5, -1.7 }, { t, "Body", 1.0 * s, 1.5, -3.4, pitch = 0.5 }, { t + 0.24, "s", 0, 0, 0, lift = 0.4 } } do
		table.insert(claws[name], k)
	end
end
local SNOWMAN: Cuddle.Way = {
	id = "shroom_armadillo", long = 5.6, come = 0.7, of = OF, spot = V3(-1, -14, 0), quick = { { 0.8, DONE }, { BURST - 0.05, BURST + 0.35 } }, leave = { { 0.7, 5.6, nil :: any, 5.6 } },
	feet = claws,
	body = { { 0, 0, 0, 0 }, { 0.7, 0, -0.1, 0.2 }, { HEAVES[1], 0.15, -0.1, -0.3 }, { 1.25, 0, -0.35, 0.1 }, { HEAVES[2], -0.15, -0.1, -0.3 }, { 1.7, 0, -0.35, 0.1 }, { HEAVES[3], 0.15, 0, -0.35 }, { 2.35, 0, 0, 0.6 }, { 2.75, 0, 0, 0.6 }, { NOSE, 0, -0.1, -0.35 }, { NOSE + 0.2, 0, 0, 0.3 }, { BURST, 0, 0, 0.4 }, { BURST + 0.15, 0, 0.35, 0.9 }, { BURST + 0.4, 0, -0.2, 0.9 }, { 5, 0, 0, 0.8 }, { 7, 0, 0, 0.8 } },
	turn = { { 0, 0 }, { 0.75, -0.08 }, { HEAVES[1], 0.06, 0.1, -0.08 }, { 1.25, -0.08 }, { HEAVES[2], 0.06, -0.1, 0.08 }, { 1.7, -0.08 }, { HEAVES[3], 0.08, 0.1, -0.08 }, { 2.35, 0.03 }, { NOSE, -0.05 }, { 3.4, 0 }, { BURST, 0 }, { BURST + 0.15, 0.15 }, { BURST + 0.4, 0 }, { 7, 0 } },
	bones = Kit.chain(NAMES, 0.03, {
		{ 0, REST }, { 0.7, { -0.12, -0.3 } }, { HEAVES[1], { 0.08, 0.3 }, V3(0, 0.15, 0) }, { 1.25, { -0.12, -0.25 } }, { HEAVES[2], { 0.08, 0.3 }, V3(0, -0.15, 0) }, { 1.7, { -0.12, -0.25 } }, { HEAVES[3], { 0.12, 0.4 } }, { 2.35, { 0.04, 0.2 }, V3(0, 0, 0.4) }, { 2.6, { 0.04, 0.2 }, V3(0, 0, 0.4) }, { 2.8, { 0.04, 0.2 }, V3(0, 0, -0.35) }, { NOSE, { 0.12, 0.42 } }, { NOSE + 0.2, { 0.06, 0.2 } },
		{ 3.6, { 0.05, 0.2 }, V3(0, 0, 0.3) }, { BURST, { 0.05, 0.2 }, V3(0, 0, 0.3) }, { BURST + 0.12, { 0.18, 0.55 } }, { BURST + 0.45, { 0, 0.05 } }, { 5, { 0.03, 0.2 }, V3(0, 0, -0.2) }, { 7, { 0.03, 0.2 }, V3(0, 0, 0.15) },
	}),
	man = {
		at = { { 0, -1, -0.03, -14 }, { 0.75, 0, -0.06, AT }, { 1.05, 0, -0.1, AT }, { 1.2, 0, -0.06, AT - 0.12 }, { 1.65, 0, -0.06, AT - 0.12 }, { 2.2, 0, 0, AT - 0.1 }, { NOSE, 0, 0, AT - 0.1 }, { NOSE + 0.08, 0, 0, AT - 0.25 }, { NOSE + 0.3, 0, 0, AT - 0.1 }, { BURST - 0.12, 0, -0.3, AT - 0.1 }, { BURST + 0.14, 0, 0.9, AT - 0.1 }, { BURST + 0.38, 0, -0.25, AT - 0.1 }, { 5, 0, -0.03, AT - 0.1 }, { 7, 0, -0.03, AT - 0.1 } },
		turn = { { 0, -0.12, pi, 0 }, { 0.8, 0, pi - 0.2, 0 }, { 1.05, 0.05, pi - 0.5, 0 }, { 2.0, 0.02, 0.62 * pi, 0 }, { 7, 0, 0.62 * pi, 0 } },
		chest = { { 0, -0.05 }, { 1.05, -0.1 }, { 1.2, 0.15 }, { 1.65, 0.15 }, { 2.2, 0 }, { BURST - 0.12, -0.25 }, { BURST + 0.14, 0.2 }, { 5, 0 }, { 7, 0 } },
		nod = { { 0, 0.05 }, { 1.05, -0.2 }, { 1.65, 0.1 }, { 2.2, 0 }, { NOSE - 0.05, 0 }, { NOSE + 0.06, 0.25 }, { NOSE + 0.4, 0 }, { BURST - 0.12, -0.3 }, { BURST + 0.14, 0.3 }, { 5, 0.05, 0, 0.12 }, { 7, 0.05, 0, -0.1 } },
		gaze = { { 0, "Head", 0, 3.4, -2, hold = 0.9 }, { 2.3, "w", -12, 4.6, -13.5, hold = 0.35 }, { 2.85, "Head", 0, 3, -3, hold = 0.3 }, { 3.4, "w", -12, 4.6, -13.5, hold = 0.35 }, { 3.95, "Head", 0, 3, -3, hold = 0.2 }, { BURST + 0.1, "w", -12, 4.6, -13.5, hold = 3 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 1.0, "h", 0.4, 0.1, -0.95, n = V3(0, 0, -1), hold = 0.3 }, { 1.6, "r", 1.1, 0.4, -0.6 }, { 2.1, "r", 1.5, 0.15, 0, hold = 2.05 }, { BURST + 0.14, "r", 0.75, 1.4, -0.1 }, { BURST + 0.42, "r", 1.2, 0.6, -0.2 }, { 5, "r", 0.7, 0.9, -0.5 }, { 7, "r", 0.7, 0.9, -0.5 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 1.0, "h", -0.4, 0.05, -0.95, n = V3(0, 0, -1), hold = 0.3 }, { 1.6, "l", 1.1, 0.3, -0.6 }, { 2.1, "l", 1.5, 0.15, 0, hold = 2.05 }, { BURST + 0.14, "l", 0.75, 1.4, -0.1 }, { BURST + 0.42, "l", 1.2, 0.5, -0.2 }, { 5, "l", 0.7, -0.9, -0.4 }, { 7, "l", 0.7, -0.9, -0.4 } },
		air = { { BURST, BURST + 0.36, 0.1 } },
	},
	cam = {
		{ 0, -13.23, 4.61, -9.61, 1.65, 3.66, -4.52, 57.89 }, { 0.9, -11.91, 4.67, -5.63, -0.05, 3.14, -5.44, 52 }, { 2.1, -12.36, 5.02, -12.59, 0.05, 3.67, -6.69, 50.62 }, { NOSE, -10.78, 4.94, -6.45, -0.15, 3.83, -4.87, 50.1 }, { BURST - 0.1, -10.4, 4.6, -13.5, 0, 3.6, -6.6, 45.38 }, { BURST + 0.2, -12.4, 4.8, -14.5, 0, 3.8, -6.2, 51 }, { 5.6, -11.6, 4.6, -14.2, 0, 3.5, -6.4, 48 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local balls = c.mark.balls
		if not balls and t > 0.9 and t < 1.2 then
			balls = {}
			for i = 1, 2 do
				balls[i] = Make.part(Vector3.one * 0.05, c.base * CF(0, 0.3, AT), Color3.fromHex("F4F9FF"), Rig.root, nil, Enum.PartType.Ball)
				Debris:AddItem(balls[i], 14)
			end
			c.mark.balls = balls
		end
		-- Ком растёт с каждым взмахом. Снеговик дрожит, дрожит и лопается.
		local shiver = 0.07 * ease((t - 3.5) / 0.8) * hill(t, 3.5, 3.6, BURST, BURST + 0.02)
		if balls then
			local gone = if t >= BURST then 0 else 1
			local a = 1.5 * ease((t - 1.12) / 0.16) + ease((t - 1.57) / 0.16) + ease((t - 2.02) / 0.16)
			local b = 1.2 * ease((t - 1.57) / 0.16) + 1.4 * ease((t - 2.02) / 0.16)
			for i, d in { a, b } do
				balls[i].Size = Vector3.one * max(0.05, d * gone)
				balls[i].CFrame = c.base * CF((if i == 1 then 1 else -1) * shiver * sin(t * 46), if gone == 0 then -3 elseif i == 1 then 0.42 * a else 0.93 * a, AT - 0.1)
			end
		end
		v.man.at += V3(shiver * sin(t * 46), 0, 0)
		v.man.nod += V3(0, 0, 1.2 * shiver * sin(t * 46))
		v.add("EarL", 0.12 * sin(t * 2.2) - 0.3 * hill(t, 2.3, 2.45, 3, 3.2), 0, 0)
		v.add("EarR", 0.12 * sin(t * 2.2 - 0.5) - 0.3 * hill(t, 2.3, 2.45, 3, 3.2), 0, 0)
		local glad = hill(t, 2.3, 2.45, 2.9, 3) + hill(t, BURST + 0.45, BURST + 0.6, 6, 7)
		v.add("Tail1", -0.25 * glad + 0.05 * sin(t * 2), 0.45 * glad * sin(t * 15) + 0.1 * sin(t * 1.6), 0)
		v.add("Jaw", -0.3 * hill(t, BURST, BURST + 0.08, BURST + 0.3, BURST + 0.5) - 0.2 * hill(t, BURST + 0.5, BURST + 0.6, 6, 7) * (0.6 + 0.4 * sin(t * 14)), 0, 0)
		v.body += V3(0, 0.04 * sin(t * 2.4) + 0.07 * hill(t, BURST + 0.45, BURST + 0.6, 6, 7) * abs(sin(t * 12)), 0)
		v.hands.R = V3(0.25 * hill(t, BURST + 0.45, BURST + 0.6, 6, 7) * sin(t * 13), 0, 0)
	end,
	cues = {
		{ NOSE, function() Sound.play("boing", 1.7, 0.3) end }, { 3.6, function() Sound.play("creak", 1.7, 0.25) end },
		{ BURST, function(c: Cuddle.Scene) Kit.snow(c, 0, AT, 34, 2.2, 22) Fx.burst(c.base * CF(0, 3.6, AT), 18, { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("E3F0FF"), size = 1.6, life = 0.8, speed = 18, smoke = true, gravity = 18, spread = 85 }) Fx.shake(0.2) Sound.play("snow_out", 1.1, 0.55) end },
		{ BURST + 0.4, function(c: Cuddle.Scene) Kit.snow(c, 0, AT, 8, 1.2, 10) Sound.play("land", 1.2, 0.35) end },
	},
}
for i, t in HEAVES do
	table.insert(SNOWMAN.cues, i, { t, function(c: Cuddle.Scene)
		Kit.puff(c, "Head", V3(if i % 2 == 1 then -1 else 1, 0.6, -3.6), V3(0, 3.2, AT), 20, 1.8, 22, 20)
		Sound.play("snow_throw", 0.9 + 0.12 * i, 0.5)
	end })
	table.insert(SNOWMAN.cues, i + 1, { t + 0.14, function(c: Cuddle.Scene)
		Kit.snow(c, 0, AT, 12, 1.6, 11)
		Sound.play("snow_hit", 1.1 + 0.1 * i, 0.4)
	end })
end
table.sort(SNOWMAN.cues, function(a: any, b: any)
	return a[1] < b[1]
end)
return { SNEEZE, SNOWMAN }
