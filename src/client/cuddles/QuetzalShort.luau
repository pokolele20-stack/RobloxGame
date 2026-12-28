--!strict
-- Короткие встречи с кетцалем: причесал клювом и битва поз.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local full: any = require(script.Parent.Quetzal)
local kit = full.kit

local V3 = Vector3.new
local sin, pi, abs, max = math.sin, math.pi, math.abs, math.max
local hill, ease = Cuddle.hill, Cuddle.ease
local OF: Cuddle.Species, NAMES, TALL, STAR, FOLD, LIFT, HALF, WIDE = full.of, kit.NAMES, kit.TALL, kit.STAR, kit.FOLD, kit.LIFT, kit.HALF, kit.WIDE

local function crown(c: Cuddle.Scene, up: number): CFrame
	return if c.man then CFrame.new((c.man.head * CFrame.new(0, up, 0)).Position) else c.base * CFrame.new(0, 5.5, -7)
end

-- Причесал: оглядел, цокнул, быстро-быстро уложил волосок к волоску. Готово, можно снимать.
local TAPS, SHOW = { 1.45, 1.7, 1.95, 2.2, 2.42, 2.6 }, 3.3
local PECK, UP = { -0.1, -0.38, -0.04, 0.28 }, { -0.05, -0.2, 0.08, 0.2 }
local Z = -7.2
local comb: { any } = { { 0, TALL }, { 0.7, TALL, V3(-0.2, 0, 0.25) }, { 1.0, TALL, V3(-0.2, 0, -0.25) }, { 1.25, UP } }
for i, t in TAPS do
	local side = if i % 2 == 0 then 0.1 else -0.1
	table.insert(comb, { t, PECK, V3(0, side, 0) })
	table.insert(comb, { t + 0.11, UP, V3(0, side, 0) })
end
for _, k in { { 2.95, { 0.1, 0.25, 0.05, -0.3 }, V3(0, 0, 0.25) }, { SHOW, STAR, V3(0, 0.3, 0) }, { 4.4, STAR, V3(0.05, 0.3, 0.1) }, { 4.75, { -0.1, -0.3, -0.2, 0.3 }, V3(0, 0, 0.2) }, { 7, { -0.1, -0.3, -0.2, 0.3 }, V3(0, 0, -0.1) } } do
	table.insert(comb, k)
end
local BARBER: Cuddle.Way = {
	id = "nebula_quetzal", long = 5.3, come = 0.7, of = OF, spot = V3(-0.5, -14, 0), quick = { { SHOW - 0.2, SHOW + 0.2 } }, leave = { { 0.7, 5.3, nil :: any, 5.3 } },
	feet = kit.stay(),
	body = { { 0, 0, 0, 0 }, { 1.2, 0, 0, 0 }, { 1.45, 0, -0.1, -0.15 }, { 2.7, 0, -0.1, -0.15 }, { 2.95, 0, 0, 0.3 }, { SHOW - 0.1, 0, -0.2, 0.2 }, { SHOW + 0.1, 0, 0.12, 0 }, { 5, 0, 0, 0 }, { 7, 0, 0, 0 } },
	turn = { { 0, 0 }, { 0.7, 0, 0, 0.05 }, { 1.0, 0, 0, -0.05 }, { 1.3, 0 }, { 2.95, 0.1 }, { SHOW + 0.1, 0.08 }, { 4.75, -0.03 }, { 7, -0.03 } },
	bones = Kit.chain(NAMES, 0.02, comb),
	man = {
		at = { { 0, -0.5, -0.03, -14 }, { 0.75, 0, -0.06, Z }, { 2.8, 0, -0.06, Z }, { SHOW - 0.1, 0, -0.25, Z }, { SHOW + 0.12, 0, -0.02, Z - 0.2 }, { 7, 0, -0.03, Z - 0.2 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.75, 0, pi - 0.2, 0 }, { 1.15, 0, pi - 0.95, 0 }, { 2.8, 0, pi - 0.95, 0 }, { SHOW, 0, pi - 1.1, 0 }, { SHOW + 0.2, 0.05, pi - 1.1, -0.1 }, { 4.5, 0.05, pi - 1.1, -0.1 }, { 4.8, 0, pi - 0.8, 0.04 }, { 7, 0, pi - 0.8, 0.04 } },
		chest = { { 0, -0.05 }, { 1.3, 0 }, { 1.5, -0.1 }, { 2.7, -0.1 }, { SHOW, 0.1 }, { SHOW + 0.2, 0.08, 0.2 }, { 4.6, 0.08, 0.2 }, { 4.9, 0.05 }, { 7, 0.05 } },
		nod = { { 0, 0.25 }, { 0.9, 0.2 }, { 1.4, -0.05 }, { 2.7, -0.05 }, { 2.95, 0.15 }, { SHOW + 0.15, 0.12, 0.15, -0.12 }, { 4.5, 0.12, 0.15, -0.12 }, { 4.9, 0.2 }, { 7, 0.2, 0, 0.1 } },
		gaze = { { 0, "Head", 0, 8, -2, hold = 1 }, { 1.3, "w", -11, 5, -14, hold = 1.3 }, { 3.35, "w", -11, 5, -14, hold = 1.1 }, { 4.85, "Head", 0, 8, -2.4, hold = 0.2 }, { 5.3, "w", -11, 5, -14, hold = 2 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.5 }, { 1.4, "r", 0.35, -1.3, -0.6 }, { 1.55, "r", 0.3, -1.1, -0.75, hold = 1.1 }, { 2.95, "r", 0.5, -1.3, -0.5 }, { SHOW + 0.1, "r", 0.75, -1.3, 0.05, hold = 1.1 }, { 4.8, "r", 0.75, -1.3, 0.05 }, { 7, "r", 0.75, -1.3, 0.05 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.5 }, { 1.4, "l", 0.35, -1.4, -0.5 }, { 1.55, "l", 0.3, -1.1, -0.75, hold = 1.1 }, { 2.95, "l", 0.6, -0.3, -0.6 }, { SHOW + 0.1, "h", -0.7, 0.35, 0.25, n = V3(-0.8, 0.4, 0.3), hold = 1.1 }, { 4.8, "l", 0.4, -1.6, 0 }, { 7, "l", 0.4, -1.6, 0 } },
	},
	cam = {
		{ 0, -12.78, 5.27, -3.95, -0.13, 4.76, -4.15, 57.76 }, { 0.9, -12.33, 9.81, -7.84, -0.07, 5.74, -4.7, 52 }, { 1.6, -11.14, 6.23, -10.61, 0.03, 4.65, -4.63, 50.33 }, { 2.7, -8.07, 5.32, -12.96, 0.11, 4.27, -4.05, 57.83 }, { SHOW + 0.2, -9.18, 4.35, -12.47, 0.01, 4.49, -5.35, 56.27 }, { 4.4, -9.99, 4.31, -12.98, -0.26, 4.73, -4.57, 55.15 }, { 5.3, -9.01, 4.38, -12.58, 0, 5.3, -4.6, 62 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		v.body += V3(0, 0.04 * sin(t * 2.3), 0)
		local proud = 1.1 * hill(t, SHOW - 0.05, SHOW + 0.1, 4.4, 4.7)
		v.add("Crest", 0.45 * proud + 0.05 * sin(t * 2) + 0.25 * hill(t, 0.8, 0.9, 1.1, 1.3), 0, 0)
		for side, s in { L = 1, R = -1 } :: { [string]: number } do
			v.add(`Tail{side}1`, 0.08 * sin(t * 1.9) - 0.25 * proud, s * (0.1 + 0.25 * proud) + 0.1 * sin(t * 1.3), 0)
		end
		-- Каждый тычок вжимает голову в плечи, а щекотно до коленей.
		local busy = hill(t, 1.35, 1.5, 2.6, 2.8)
		for _, k in TAPS do
			local hit = hill(t, k - 0.03, k + 0.02, k + 0.03, k + 0.12)
			v.man.at += V3(0, -0.13 * hit, 0)
			v.man.nod += V3(-0.12 * hit, 0, 0)
		end
		v.man.turn += V3(0, 0, 0.06 * busy * sin(t * 13))
		v.man.chest += V3(0.05 * busy * sin(t * 17), 0, 0)
		v.add("Jaw", -0.12 * busy * abs(sin(t * 14)), 0, 0)
	end,
	cues = { { 0.85, function() Sound.play("chomp", 1.8, 0.25) end }, { 2.95, function() Sound.voice("nebula_quetzal", "soft", nil, 0.25) end },
		{ SHOW + 0.08, function(c: Cuddle.Scene) kit.flash(c, "w", V3(-6, 6, -13)) Fx.burst(crown(c, 1), 16, { color = kit.NIGHT, color2 = kit.ROSE, size = 0.6, life = 0.9, speed = 6, gravity = 2, spread = 180, glow = 1 }) Sound.play("win", 1.4, 0.3) end },
		{ 3.75, function(c: Cuddle.Scene) kit.flash(c, "w", V3(-6, 6, -13)) end }, { 4.15, function(c: Cuddle.Scene) kit.flash(c, "w", V3(-6, 6, -13)) end } },
}
for i, t in TAPS do
	table.insert(BARBER.cues, { t, function(c: Cuddle.Scene)
		Fx.burst(crown(c, 0.75), 3, { color = kit.NIGHT, color2 = kit.ROSE, size = 0.4, life = 0.6, speed = 5, gravity = 5, spread = 80, glow = 1 })
		Sound.play("click", 1.5 + 0.08 * i, 0.3)
	end })
end
table.sort(BARBER.cues, function(a: any, b: any)
	return a[1] < b[1]
end)
kit.wing(BARBER.bones, "L", { { 0, FOLD }, { SHOW - 0.12, FOLD }, { SHOW + 0.12, HALF }, { 4.5, HALF }, { 4.8, FOLD }, { 7, FOLD } })
kit.wing(BARBER.bones, "R", { { 0, FOLD }, { SHOW - 0.12, FOLD }, { SHOW + 0.12, LIFT }, { 4.5, LIFT }, { 4.8, FOLD }, { 7, FOLD } })

-- Битва поз: бицепс, звезда, ласточка. На ласточке гость сдался и отбил поклоны.
local A1, B1, A2, B2, A3, FELL = 0.95, 1.4, 1.85, 2.35, 2.85, 3.7
local FAR = -9.6
local steps = kit.stay()
kit.face(steps, B1, 0.6)
kit.face(steps, B2 - 0.1, 0)
local BATTLE: Cuddle.Way = {
	id = "nebula_quetzal", long = 5.4, come = 0.7, of = OF, spot = V3(-0.5, -15, 0), quick = { { A1 - 0.15, A1 + 0.1 }, { A2 - 0.2, A2 + 0.15 }, { B2 - 0.1, B2 + 0.2 }, { FELL - 0.25, FELL + 0.2 } }, leave = { { 0.7, 5.4, nil :: any, 5.4 } },
	feet = steps,
	body = { { 0, 0, 0, 0 }, { 1.25, 0, -0.15, 0 }, { B1 + 0.1, 0, 0.1, 0 }, { B2 - 0.15, 0, -0.35, 0 }, { B2 + 0.1, 0, 0.18, 0 }, { 3.5, 0, 0.1, 0 }, { 4.2, 0, 0, 0 }, { 7, 0, 0, 0 } },
	turn = { { 0, 0 }, { 1.25, 0 }, { B1 + 0.1, 0.05, 0.6, 0 }, { B2 - 0.2, 0.05, 0.6, 0 }, { B2 + 0.1, 0.12, 0, 0 }, { 3.5, 0.1, 0, 0 }, { 4.2, 0.02, 0, 0 }, { 7, 0.02, 0, 0 } },
	bones = Kit.chain(NAMES, 0.04, {
		{ 0, TALL }, { A1, TALL, V3(-0.2, 0, 0.25) }, { 1.2, TALL, V3(-0.2, 0, 0.25) }, { B1 + 0.05, { -0.1, 0.3, 0.2, -0.5 }, V3(0.1, 0.25, 0) }, { A2 + 0.1, { -0.1, 0.3, 0.2, -0.5 }, V3(0, 0.1, 0.1) }, { B2 - 0.12, { -0.15, -0.3, -0.1, 0.2 } }, { B2 + 0.1, STAR }, { A3 + 0.2, STAR, V3(0.05, 0, 0.1) }, { 3.4, TALL, V3(-0.2, 0, 0.3) }, { FELL + 0.1, TALL, V3(-0.35, 0, -0.1) }, { 4.3, { 0.1, 0.25, 0.1, -0.05 } }, { 4.6, { 0.05, 0.05, 0, -0.2 } }, { 4.9, { 0.1, 0.25, 0.1, -0.05 } }, { 5.2, { 0.05, 0.05, 0, -0.2 } }, { 7, { 0.1, 0.25, 0.1, -0.05 } },
	}),
	man = {
		at = { { 0, -0.5, -0.03, -15 }, { 0.75, 0, -0.06, FAR }, { A1, 0, -0.2, FAR }, { A2 - 0.12, 0, -0.35, FAR }, { A2 + 0.05, 0, -0.3, FAR }, { A3 - 0.15, 0, -0.1, FAR }, { A3 + 0.1, 0, 0, FAR }, { FELL - 0.2, 0.15, -0.02, FAR }, { FELL + 0.08, 0, -1.6, FAR - 0.2 }, { 7, 0, -1.6, FAR - 0.2 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.75, 0, pi - 0.4, 0 }, { A1, 0, pi - 0.95, 0 }, { A2, 0.03, pi - 0.9, 0 }, { A3 - 0.1, 0, pi - 0.8, 0 }, { A3 + 0.12, -0.35, pi - 0.8, 0 }, { 3.35, -0.35, pi - 0.8, 0 }, { FELL - 0.12, -0.2, pi - 0.7, 0.3 }, { FELL + 0.1, 0, pi - 0.45, 0 }, { 4.05, -0.05, pi - 0.45, 0 }, { 4.35, -0.75, pi - 0.4, 0 }, { 4.65, -0.1, pi - 0.45, 0 }, { 4.95, -0.75, pi - 0.4, 0 }, { 5.25, -0.05, pi - 0.45, 0 }, { 7, -0.05, pi - 0.5, 0 } },
		chest = { { 0, -0.05 }, { A1, 0.15, 0.15 }, { A2, 0.15 }, { A3 + 0.1, 0.2 }, { FELL, -0.1 }, { 4.05, 0.1 }, { 4.35, -0.3 }, { 4.65, 0.1 }, { 4.95, -0.3 }, { 5.25, 0.05 }, { 7, 0.05 } },
		nod = { { 0, 0.2 }, { A1, 0.1, 0.1 }, { B1 + 0.1, 0.1, -0.25 }, { A2, 0.2 }, { B2 + 0.15, 0.2, -0.25 }, { A3 + 0.1, 0.35 }, { FELL, 0 }, { 4.05, 0.4 }, { 4.35, 0 }, { 4.65, 0.4 }, { 4.95, 0 }, { 5.25, 0.35 }, { 7, 0.3 } },
		gaze = { { 0, "Head", 0, 8, -2, hold = 0.7 }, { 1.0, "w", -12, 5, -15, hold = 0.35 }, { B1 + 0.1, "Head", 0, 8, -2, hold = 0.2 }, { A2, "w", -12, 5, -15, hold = 0.35 }, { B2 + 0.12, "Head", 0, 8, -2, hold = 0.2 }, { A3 + 0.05, "w", -12, 5, -15, hold = 0.5 }, { 4.0, "Head", 0, 8, -2, hold = 0.05 }, { 5.2, "Head", 0, 8, -2, hold = 2 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { A1, "r", 0.85, 0.75, -0.05, pole = V3(1, -0.6, 0), hold = 0.6 }, { A2, "r", 0.95, 1.3, 0, hold = 0.65 }, { A3 + 0.1, "r", 1.6, 0.2, 0.2, hold = 0.4 }, { FELL - 0.2, "r", 1.2, 1.0, 0 }, { FELL + 0.1, "r", 0.5, -0.9, -0.9 }, { 4.05, "r", 0.3, 1.4, -0.5 }, { 4.35, "r", 0.25, 0.2, -1.6 }, { 4.65, "r", 0.3, 1.4, -0.5 }, { 4.95, "r", 0.25, 0.2, -1.6 }, { 5.25, "r", 0.4, 0.9, -0.9 }, { 7, "r", 0.4, 0.9, -0.9 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { A1, "l", 0.85, 0.75, -0.05, pole = V3(-1, -0.6, 0), hold = 0.6 }, { A2, "l", 0.95, 1.3, 0, hold = 0.65 }, { A3 + 0.1, "l", 1.6, 0.2, 0.2, hold = 0.4 }, { FELL - 0.2, "l", 1.3, 0.8, 0 }, { FELL + 0.1, "l", 0.5, -0.9, -0.9 }, { 4.05, "l", 0.3, 1.4, -0.5 }, { 4.35, "l", 0.25, 0.2, -1.6 }, { 4.65, "l", 0.3, 1.4, -0.5 }, { 4.95, "l", 0.25, 0.2, -1.6 }, { 5.25, "l", 0.4, 0.9, -0.9 }, { 7, "l", 0.4, 0.9, -0.9 } },
		seat = { { FELL - 0.12, 0 }, { FELL + 0.1, 1 }, { 9, 1 } },
	},
	cam = {
		{ 0, -13, 5, -17, 0, 5, -5, 58.39 }, { 0.9, -11.6, 4.6, -15.4, 0, 5.1, -5.2, 54 }, { 1.55, -11.64, 4.51, -15.45, 0, 5.14, -5.2, 54.23 }, { 2.2, -11.8, 4.4, -15.6, 0, 5.2, -5.2, 55 }, { B2 + 0.2, -12.8, 4, -16, 0, 5.8, -5, 58 }, { 3.5, -11.58, 3.59, -15.67, 0, 5.5, -5, 57 }, { 4.45, -11.54, 9.05, -15.04, -0.2, 4.92, -5.38, 55.14 }, { 5.4, -11.58, 5.61, -15.77, -0.74, 4.57, -5.17, 46.33 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		v.body += V3(0, 0.04 * sin(t * 2.3), 0)
		local proud = hill(t, B1, B1 + 0.12, 1.95, 2.15) + 1.3 * hill(t, B2, B2 + 0.12, 3.2, 3.5) + 0.6 * hill(t, 4.1, 4.3, 7, 8)
		v.add("Crest", 0.45 * proud + 0.05 * sin(t * 2), 0, 0)
		for side, s in { L = 1, R = -1 } :: { [string]: number } do
			v.add(`Tail{side}1`, 0.08 * sin(t * 1.9) - 0.2 * proud, s * (0.1 + 0.2 * proud) + 0.1 * sin(t * 1.3), 0)
		end
		-- Бицепсы играют; звезда вприсядку; ласточка качается всё сильнее.
		local flex = hill(t, A1, A1 + 0.1, 1.55, 1.7)
		v.hands.R, v.hands.L = V3(0, 0.12 * flex * sin(t * 14), 0), V3(0, 0.12 * flex * sin(t * 14), 0)
		local wide = hill(t, A2 - 0.08, A2 + 0.06, A3 - 0.25, A3 - 0.1)
		v.feet.LF, v.feet.RF = V3(0.55 * wide, 0, 0), V3(-0.55 * wide, 0, 0)
		local bird = hill(t, A3 - 0.1, A3 + 0.12, FELL - 0.2, FELL)
		v.feet.LF += V3(0, 1.5 * bird, -1.5 * bird)
		local shake = bird * ease((t - A3) / 0.7)
		v.man.turn += V3(0, 0, 0.2 * shake * sin(t * 15))
		v.hands.R += V3(0, 0.45 * shake * sin(t * 15), 0)
		v.hands.L += V3(0, -0.45 * shake * sin(t * 15), 0)
		v.add("Jaw", -0.22 * hill(t, 4.1, 4.2, 7, 8) * max(0, sin(t * 11)), 0, 0)
	end,
	cues = {
		{ A1, function(c: Cuddle.Scene) kit.flash(c, "h", V3(-1, 1.4, 0)) end }, { B1 + 0.08, function(c: Cuddle.Scene) kit.stars(c, 7, 8, 7) Sound.play("click", 1.1, 0.45) end }, { A2 + 0.02, function(c: Cuddle.Scene) kit.flash(c, "h", V3(-1, 1.6, 0)) Kit.snow(c, 0, FAR, 7, 1, 9) end },
		{ B2 + 0.05, function(c: Cuddle.Scene) kit.stars(c, 7, 30, 16) Kit.snow(c, 0, 0, 12, 1.5, 13) Fx.shake(0.15) Sound.play("win", 1.2, 0.35) end }, { A3 + 0.1, function() Sound.play("jump", 1.5, 0.3) end }, { 3.3, function() Sound.play("oops", 1.3, 0.35) end },
		{ FELL + 0.06, function(c: Cuddle.Scene) Kit.snow(c, 0, FAR, 14, 1.4, 11) Sound.play("snow_hit", 1.2, 0.45) end }, { 4.35, function(c: Cuddle.Scene) Kit.snow(c, 0, FAR + 1.8, 4, 0.8, 6) end }, { 4.95, function(c: Cuddle.Scene) Kit.snow(c, 0, FAR + 1.8, 4, 0.8, 6) end }, { 4.4, function() Sound.voice("nebula_quetzal", "soft", nil, 0.35) end },
	},
}
table.sort(BATTLE.cues, function(a: any, b: any)
	return a[1] < b[1]
end)
kit.wing(BATTLE.bones, "L", { { 0, FOLD }, { B1 - 0.15, FOLD }, { B1 + 0.08, LIFT }, { B2 - 0.2, LIFT }, { B2 + 0.1, WIDE, snap = true }, { 3.3, WIDE }, { 3.7, FOLD }, { 7, FOLD } })
kit.wing(BATTLE.bones, "R", { { 0, FOLD }, { B2 - 0.2, FOLD }, { B2 + 0.1, WIDE, snap = true }, { 3.3, WIDE }, { 3.7, FOLD }, { 7, FOLD } })
return { BARBER, BATTLE }
