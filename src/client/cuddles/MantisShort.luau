--!strict
-- Короткие встречи с раком-богомолом: снежки в пыль и глаза врозь.
local Debris = game:GetService("Debris")
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)
local FULL: any = require(script.Parent.Mantis)
local kit = FULL.kit

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local hill, ease = Cuddle.hill, Cuddle.ease
local OF: Cuddle.Species = FULL.of
local claws, eyes, legs, pop, ring, club = kit.claws, kit.eyes, kit.legs, kit.pop, kit.ring, kit.club
local GUARD, FOLD, HIT, RAISE, SHY, REST = kit.GUARD, kit.FOLD, kit.HIT, kit.RAISE, kit.SHY, kit.REST
local WHITE = Color3.new(1, 1, 1)
local function stand(): (Vector3, boolean)
	return Vector3.zero, true
end

-- Снежки. Два обычных разлетаются в цветную пыль, третий, огромный, прилетает обратно.
local Z, SAT = -13.2, -15.6
local T1, T2, T3 = 1.15, 2.0, 3.45
local H1, H2, H3, BACK = T1 + 0.24, T2 + 0.24, T3 + 0.3, T3 + 0.52
local PUNCH = V3(0, 4.4, -7.6)
local bones: any = {
	Chest = { { 0, 0 }, { 0.9, 0.08 }, { H1 - 0.06, 0.12 }, { H1, -0.12, -0.2, snap = true } :: any, { H1 + 0.3, 0.05 }, { H2 - 0.06, 0.12 }, { H2, -0.12, 0.2, snap = true } :: any, { H2 + 0.3, 0.05 }, { 3.1, 0.25 }, { H3 - 0.05, 0.3 }, { H3, -0.25, snap = true } :: any, { H3 + 0.4, 0 }, { 7, 0 } },
	Head = { { 0, 0 }, { H1, 0 }, { H1 + 0.35, 0.1, 0, 0.25 }, { T2 - 0.1, 0 }, { H2 + 0.35, 0.1, 0, -0.25 }, { 2.75, -0.1 }, { 3.2, -0.3 }, { H3, 0.2, snap = true } :: any, { 4.3, 0.1, 0, 0.3 }, { 4.7, 0.1, 0, -0.3 }, { 5.1, 0 }, { 7, 0 } },
	Spine4 = { { 0, 0 }, { 2.6, 0 }, { 3.2, 0.45 }, { H3, -0.25, snap = true } :: any, { 4.3, 0.1 }, { 7, 0.1 } },
}
claws(bones, {
	{ 0, REST, REST }, { 0.8, GUARD, GUARD }, { T1, GUARD, FOLD }, { H1 - 0.05, GUARD, FOLD }, { H1, GUARD, HIT, snap = true }, { H1 + 0.1, GUARD, HIT }, { H1 + 0.4, GUARD, GUARD }, { T2, FOLD, GUARD }, { H2 - 0.05, FOLD, GUARD }, { H2, HIT, GUARD, snap = true }, { H2 + 0.1, HIT, GUARD }, { H2 + 0.4, GUARD, GUARD },
	{ 2.7, SHY, SHY }, { 3.05, SHY, SHY }, { 3.3, FOLD, FOLD }, { H3 - 0.05, FOLD, FOLD }, { H3, HIT, HIT, snap = true }, { H3 + 0.1, HIT, HIT }, { 4.2, GUARD, GUARD }, { 4.8, GUARD, GUARD }, { 5.0, RAISE, RAISE }, { 7, RAISE, RAISE },
})
local BALLS: Cuddle.Way = {
	id = "prism_mantis", long = 5.7, come = 0.7, of = OF, spot = V3(-0.5, -20, 0), quick = { { T1 - 0.1, H1 }, { H3, BACK + 0.4 } }, leave = { { 0.8, 5.7, nil :: any, 5.7 } }, show = { 4.7, 7 },
	feet = {},
	body = { { 0, 0, 0, 0 }, { 0.8, 0, 0.1, 0 }, { H1, 0.1, 0, -0.4, snap = true } :: any, { H1 + 0.35, 0, 0, 0 }, { H2, -0.1, 0, -0.4, snap = true } :: any, { H2 + 0.35, 0, 0, 0 }, { 3.0, 0, -0.55, 0.3 }, { H3 - 0.05, 0, -0.6, 0.35 }, { H3, 0, 0, -0.3, snap = true } :: any, { 4.2, 0, 0, 0 }, { 7, 0, 0, 0 } },
	turn = { { 0, 0 }, { 3.0, 0.08 }, { H3 - 0.05, 0.1 }, { H3, -0.08, snap = true } :: any, { 4.1, 0 }, { 7, 0 } },
	bones = bones,
	man = {
		at = { { 0, -0.5, -0.03, -20 }, { 0.8, 0, -0.06, Z }, { T1 + 0.08, 0, -0.25, Z + 0.3 }, { 1.6, 0, -0.06, Z }, { T2 + 0.08, 0, -0.25, Z + 0.3 }, { 2.45, 0, -0.06, Z }, { 2.65, 0, -0.9, Z }, { 2.8, 0, -0.9, Z }, { 3.15, 0, -0.03, Z }, { T3 - 0.12, 0, -0.1, Z - 0.1 }, { T3 + 0.05, 0, -0.35, Z + 0.3 }, { BACK, 0, -0.1, Z }, { BACK + 0.12, 0, 0.5, Z - 1.1 }, { BACK + 0.3, 0, -1.6, SAT, snap = true } :: any, { 7, 0, -1.6, SAT } },
		turn = { { 0, -0.13, pi, 0 }, { 0.8, 0.02, pi - 0.45, 0 }, { T1 - 0.12, 0.12, pi - 0.7, 0 }, { T1 + 0.05, -0.2, pi - 0.1, 0 }, { 1.65, 0.02, pi - 0.45, 0 }, { T2 - 0.12, 0.12, pi - 0.7, 0 }, { T2 + 0.05, -0.2, pi - 0.1, 0 }, { 2.45, 0, pi - 0.4, 0 }, { 2.65, -0.35, pi - 0.4, 0 }, { 2.85, -0.35, pi - 0.4, 0 }, { 3.15, 0.15, pi - 0.4, 0 }, { T3 - 0.12, 0.25, pi - 0.35, 0 }, { T3 + 0.05, -0.3, pi - 0.2, 0 }, { BACK, -0.05, pi - 0.3, 0 }, { BACK + 0.12, 0.6, pi - 0.3, 0 }, { BACK + 0.3, 0.3, pi - 0.4, 0 }, { 4.5, 0.08, pi - 0.5, 0 }, { 7, 0.05, pi - 0.55, 0 } },
		chest = { { 0, -0.05 }, { 0.9, 0.05 }, { T1 - 0.12, 0.1, -0.35 }, { T1 + 0.05, -0.2, 0.35 }, { 1.6, 0 }, { T2 - 0.12, 0.1, -0.35 }, { T2 + 0.05, -0.2, 0.35 }, { 2.4, 0 }, { 2.65, -0.3 }, { 3.15, 0.15 }, { T3 - 0.12, 0.3 }, { T3 + 0.05, -0.3 }, { BACK + 0.12, 0.3 }, { BACK + 0.35, -0.1 }, { 4.6, 0.05 }, { 7, 0.05 } },
		nod = { { 0, 0.05 }, { 0.9, 0 }, { 1.65, -0.05, 0, 0.2 }, { 2.4, -0.05, 0, -0.2 }, { 2.7, -0.2 }, { 3.15, 0.2 }, { T3 + 0.1, 0 }, { BACK + 0.1, 0.3 }, { BACK + 0.35, -0.1 }, { 4.75, 0.15 }, { 7, 0.1 } },
		gaze = { { 0, "Head", 0, 4.4, -2.8, hold = 7 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.5 }, { T1 - 0.14, "r", 0.65, 0.9, 0.5 }, { T1 + 0.03, "r", -0.1, 0.4, -1.5, snap = true }, { T1 + 0.15, "r", -0.5, -0.9, -1.1 }, { 1.6, "r", 0.3, -1.3, -0.3 }, { T2 - 0.14, "r", 0.65, 0.9, 0.5 }, { T2 + 0.03, "r", -0.1, 0.4, -1.5, snap = true }, { T2 + 0.15, "r", -0.5, -0.9, -1.1 },
			{ 2.65, "r", 0.35, -1.3, -0.9 }, { 2.85, "r", 0.35, -1.3, -0.9 }, { 3.15, "h", 0.95, 1.3, -0.1 }, { T3 - 0.1, "h", 0.95, 1.2, 0.2 }, { T3 + 0.04, "r", 0, 0.6, -1.4, snap = true }, { BACK - 0.05, "h", 0.35, 0.1, -0.95 }, { BACK + 0.12, "r", 1.4, 0.6, -0.4 }, { BACK + 0.32, "r", 0.8, -1.05, 0.4, hold = 0.5 }, { 4.95, "r", 0.7, 1.35, -0.3 }, { 7, "r", 0.7, 1.35, -0.3 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.5 }, { T1 - 0.12, "l", 0.4, -0.1, -1.2 }, { T1 + 0.05, "l", 0.5, -1.0, 0.2 }, { 1.6, "l", 0.3, -1.3, -0.3 }, { T2 - 0.12, "l", 0.4, -0.1, -1.2 }, { T2 + 0.05, "l", 0.5, -1.0, 0.2 }, { 2.65, "l", 0.35, -1.3, -0.9 }, { 2.85, "l", 0.35, -1.3, -0.9 }, { 3.15, "h", -0.95, 1.3, -0.1 }, { T3 - 0.1, "h", -0.95, 1.2, 0.2 }, { T3 + 0.04, "l", 0, 0.6, -1.4, snap = true },
			{ BACK - 0.05, "h", -0.35, 0.2, -0.95 }, { BACK + 0.12, "l", 1.4, 0.7, -0.4 }, { BACK + 0.32, "l", 0.8, -1.05, 0.4, hold = 0.5 }, { 4.98, "l", 0.7, 1.35, -0.3 }, { 7, "l", 0.7, 1.35, -0.3 },
		},
		seat = { { BACK + 0.12, 0 }, { BACK + 0.3, -1 }, { 9, -1 } }, air = { { BACK + 0.02, BACK + 0.3, 0.2 } },
	},
	cam = {
		{ 0, -14.59, 5.16, -16.46, 0.37, 4.3, -8.98, 62 }, { 1, -12.25, 8.02, -9.98, -0.35, 4.83, -8.11, 62 }, { 2.1, -13.89, 4.46, -9.06, 0.61, 3.37, -8.56, 57.28 }, { 3.2, -12.72, 9.33, -9.2, 0.14, 4.15, -6.1, 57.12 }, { BACK + 0.3, -13.03, 4.36, -11.71, 0.73, 2.96, -7.49, 55.1 }, { 4.99, -12.61, 4.12, -12.89, -0.02, 3.57, -8.61, 58.95 }, { 5.7, -11.92, 4.29, -12.95, -0.39, 3.82, -10.21, 62 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		eyes(v, t, hill(t, 0.7, 0.9, T3 + 0.8, T3 + 1.1))
		local box = hill(t, 0.7, 1, 2.6, 2.8) + hill(t, 4.8, 5, 7, 8)
		v.body += V3(0.16 * box * sin(t * 6.3), 0.15 * box * abs(sin(t * 6.3)), 0)
		v.turn += V3(0, 0, 0.03 * box * sin(t * 6.3))
		-- Большой ком: у обоих подгибаются коленки.
		local big = hill(t, 3.1, 3.2, T3 - 0.1, T3)
		v.man.at += V3(0.06 * big * sin(t * 22), 0, 0)
		v.man.turn += V3(0, 0, 0.05 * big * sin(t * 22))
		v.body += V3(0.04 * big * sin(t * 50), 0, 0)
		ring(c, "a", V3(0.6, 4.4, -7.8), t, H1, 0.35, 3, true)
		ring(c, "b", V3(-0.6, 4.4, -7.8), t, H2, 0.35, 3, true)
		ring(c, "c", V3(0, 4.4, -7.8), t, H3, 0.5, 5.5, true)
		ring(c, "d", V3(0, 0.35, -7.8), t, H3, 0.6, 7)
		local joy = hill(t, 4.95, 5.1, 7, 8)
		v.hands.R, v.hands.L = V3(0, 0.25 * joy * sin(t * 17), 0), V3(0, 0.25 * joy * sin(t * 17 + 1), 0)
		v.add("ClawL2", 0.25 * joy * sin(t * 17), 0, 0)
		v.add("ClawR2", 0.25 * joy * sin(t * 17 + 1), 0, 0)
		legs(c, v, stand)
	end,
	after = function(c: Cuddle.Scene, _: any, t: number)
		local man = c.man
		if not man then
			return
		end
		local ball = c.mark.ball
		if not ball then
			ball = Make.part(V3(1, 1, 1), man.head, WHITE, Rig.root, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			Debris:AddItem(ball, 8)
			c.mark.ball = ball
		end
		local from: Vector3?, go, hit, size, side = nil, 0, 0, 0, 0
		if t < T1 + 0.4 then
			go, hit, size, side = T1, H1, 1.0 * ease((t - 0.25) / 0.4), 0.6
		elseif t < T2 + 0.4 then
			go, hit, size, side = T2, H2, 1.0 * ease((t - 1.55) / 0.25), -0.6
		elseif t < BACK then
			go, hit, size = T3, H3, 0.4 + 2.5 * ease((t - 2.55) / 0.5)
		end
		if t < go then -- в руке: замах повторяет ладонь
			if go == T3 then
				local low = (c.base * CF(0, 0.9 + size * 0.2, Z + 1.7)).Position
				from = low:Lerp((man.head * CF(0, 1.3 + size * 0.42, -0.1)).Position, ease((t - 2.8) / 0.33))
			else
				local w = ease((t - go + 0.45) / 0.3)
				from = (man.chest * CF(1.35, -1.2 + 2.9 * w, -0.4 + 0.6 * w)).Position
			end
			c.mark.from = from
		elseif t < hit then
			local u = (t - go) / (hit - go)
			from = (c.mark.from :: Vector3):Lerp((c.base * CF(PUNCH + V3(side, 0, 0))).Position, u) + V3(0, 0.6 * 4 * u * (1 - u), 0)
		elseif go == T3 and t < BACK then
			from = (c.base * CF(PUNCH)).Position:Lerp((man.head * CF(0, -0.2, -0.6)).Position, (t - H3) / (BACK - H3))
		end
		ball.Transparency = if from and size > 0.02 then 0 else 1
		if from and size > 0.02 then
			local squash = if go == T3 and t >= H3 then 0.75 else 1
			ball.Size = V3(size, size * squash, size)
			ball.CFrame = CF(from) * CFrame.Angles(t * 9 * (if t >= go then 1 else 0), 0, 0)
		end
		local cap = c.mark.cap
		if t >= BACK and not cap then
			cap = Make.part(V3(1.7, 1.1, 1.7), man.head, WHITE, Rig.root, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			Debris:AddItem(cap, 4)
			c.mark.cap = cap
		end
		if cap then
			cap.CFrame = man.head * CF(0, 0.65, 0)
			cap.Transparency = if t < 4.72 then 0 else 1
		end
	end,
	cues = {
		{ 0.85, function() Sound.voice("prism_mantis", "call", nil, 0.2) end }, { T1, function() Sound.play("snow_throw", 1.2, 0.4) end }, { T2, function() Sound.play("snow_throw", 1.3, 0.4) end }, { 2.9, function() Sound.play("creak", 1.2, 0.3) end }, { T3, function() Sound.play("snow_throw", 0.7, 0.5) end },
		{ H1, function(c: Cuddle.Scene) pop(c, (c.base * CF(PUNCH + V3(0.6, 0, 0))).Position, 7, 15) Sound.play("snow_hit", 1.5, 0.5) Sound.play("crack", 1.6, 0.3) end },
		{ H2, function(c: Cuddle.Scene) pop(c, (c.base * CF(PUNCH - V3(0.6, 0, 0))).Position, 7, 15) Sound.play("snow_hit", 1.7, 0.5) Sound.play("crack", 1.8, 0.3) end },
		{ H3, function(c: Cuddle.Scene) Fx.shake(0.45) pop(c, (c.base * CF(PUNCH)).Position, 10, 20) Kit.snow(c, 0, -7.6, 18, 1.6, 15) Sound.play("smash", 1.1, 0.55) end },
		{ BACK, function(c: Cuddle.Scene) if c.man then Fx.burst(c.man.head, 26, { color = WHITE, color2 = Color3.fromHex("DDEBFF"), size = 1.4, life = 0.8, speed = 13, smoke = true, gravity = 20, spread = 180 }) end Sound.play("splat", 1, 0.5) end }, { BACK + 0.3, function(c: Cuddle.Scene) Kit.snow(c, 0, SAT, 14, 1.4, 11) Sound.play("snow_hit", 0.9, 0.5) end },
		{ 4.72, function(c: Cuddle.Scene) if c.man then Fx.burst(c.man.head * CF(0, 1, 0), 18, { color = WHITE, color2 = Color3.fromHex("DDEBFF"), size = 1, life = 0.7, speed = 9, smoke = true, gravity = 18, spread = 120 }) end Sound.play("snow_shake", 1.2, 0.45) end },
	},
}

-- Глаза врозь. Каждый следит за своей рукой: разошлись, сошлись, закружились, и боксёр валится на спину, болтая ногами.
local WIDE, CROSS, SPIN, FLOP, UPP = 1.35, 2.15, 2.6, 3.7, 5.0
local NEAR = -10.4
local gaze: any = {
	Chest = { { 0, 0 }, { 1.2, 0.1 }, { FLOP - 0.2, 0.1 }, { FLOP + 0.1, -0.7 }, { FLOP + 0.35, -0.95 }, { UPP - 0.15, -0.9 }, { UPP + 0.2, -0.05 }, { 7, 0 } },
	Head = { { 0, 0 }, { 1.0, 0.05 }, { WIDE, 0.1 }, { CROSS, 0.05 }, { FLOP - 0.1, 0.35 }, { FLOP + 0.15, -0.7 }, { FLOP + 0.35, -0.35, 0, 0.2 }, { FLOP + 0.7, -0.5, 0, -0.2 }, { UPP - 0.1, -0.5 }, { UPP + 0.25, -0.15 }, { 7, 0 } },
	Spine2 = { { 0, 0 }, { FLOP, 0 }, { FLOP + 0.2, 0.2 }, { UPP, 0.2 }, { UPP + 0.3, 0 }, { 7, 0 } },
	Spine4 = { { 0, 0 }, { FLOP - 0.3, 0.1 }, { FLOP - 0.08, 1.25 }, { UPP, 1.25 }, { UPP + 0.3, 0 }, { 7, 0 } },
}
claws(gaze, { { 0, REST, REST }, { 0.9, SHY, SHY }, { SPIN, SHY, SHY }, { FLOP - 0.2, REST, REST }, { FLOP + 0.15, FOLD, FOLD }, { UPP - 0.2, FOLD, FOLD }, { UPP + 0.25, GUARD, GUARD }, { 7, GUARD, GUARD } })
local ALOFT = 2.65 -- середина тела над снегом, когда лежит на спине
local LOOK: Cuddle.Way = {
	id = "prism_mantis", long = 6, come = 0.7, of = OF, spot = V3(-0.5, -18, 0), quick = { { FLOP - 0.35, FLOP + 0.15 }, { UPP - 0.05, UPP + 0.4 } }, leave = { { 0.8, 6, nil :: any, 6 } }, show = { UPP + 0.4, 8 },
	feet = {},
	body = { { 0, 0, 0, 0 }, { 1, 0, -0.1, -0.2 }, { SPIN, 0, -0.1, -0.2 }, { FLOP - 0.4, 0, -0.45, -0.1 }, { FLOP - 0.27, 0.3, 1.5, 0 }, { FLOP - 0.14, 0.8, 3.1, 0.4 }, { FLOP + 0.1, 1.2, -ALOFT + 2.25, 0.6, snap = true } :: any, { FLOP + 0.25, 1.2, -ALOFT + 2.5, 0.6 }, { FLOP + 0.4, 1.2, -ALOFT + 2.3, 0.6 }, { UPP - 0.05, 1.2, -ALOFT + 2.3, 0.6 }, { UPP + 0.1, 0.6, 2.8, 0.3 }, { UPP + 0.22, 0.3, 2.7, 0.15 }, { UPP + 0.38, 0, -0.3, 0, snap = true } :: any, { UPP + 0.55, 0, 0.05, 0 }, { 7, 0, 0, 0 } },
	turn = { { 0, 0 }, { SPIN, 0 }, { FLOP - 0.3, 0, 0, -0.05 }, { FLOP - 0.2, 0, 0, -0.9 }, { FLOP - 0.08, 0, 0, -2.1 }, { FLOP + 0.1, 0, 0, -pi }, { UPP - 0.4, 0, 0, -pi }, { UPP - 0.12, 0, 0, -pi + 0.3 }, { UPP + 0.12, 0, 0, -4.7 }, { UPP + 0.32, 0, 0, -2 * pi }, { 7, 0, 0, -2 * pi } },
	bones = gaze,
	man = {
		at = { { 0, -0.5, -0.03, -18 }, { 0.85, 0, -0.08, NEAR }, { FLOP - 0.25, 0, -0.08, NEAR }, { FLOP, -0.2, -0.05, NEAR - 0.7 }, { FLOP + 0.5, -0.2, -0.05, NEAR - 0.7 }, { UPP, -0.2, -0.05, NEAR - 0.7 }, { 7, -0.2, -0.05, NEAR - 0.7 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.85, 0.02, pi - 0.3, 0 }, { SPIN, 0, pi - 0.35, 0 }, { FLOP - 0.2, 0, pi - 0.3, 0 }, { FLOP, 0.15, pi - 0.3, 0 }, { FLOP + 0.5, -0.2, pi - 0.45, 0 }, { UPP - 0.1, -0.2, pi - 0.5, 0 }, { UPP + 0.2, 0.08, pi - 0.5, 0 }, { 7, 0.04, pi - 0.55, 0 } },
		chest = { { 0, -0.05 }, { 1, 0 }, { FLOP - 0.1, 0 }, { FLOP + 0.05, 0.2 }, { FLOP + 0.5, -0.2 }, { UPP - 0.1, -0.2 }, { UPP + 0.2, 0.15 }, { 7, 0.05 } },
		nod = { { 0, 0.05 }, { 1, 0 }, { WIDE, 0, 0, 0.2 }, { CROSS, -0.05, 0, -0.2 }, { SPIN, 0 }, { FLOP + 0.05, 0.2 }, { FLOP + 0.5, 0 }, { UPP + 0.2, 0.2 }, { 7, 0.12 } },
		gaze = { { 0, "Head", 0, 4.4, -2.8, hold = 7 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.5 }, { 0.95, "r", -0.35, 0.3, -1.2 }, { WIDE, "r", 1.45, 0.4, -0.6, hold = 0.3 }, { CROSS, "r", -0.6, 0.3, -1.3, hold = 0.2 }, { SPIN, "r", 0.3, 0.3, -1.2 }, { FLOP - 0.25, "r", 0.3, 0.3, -1.2 }, { FLOP, "r", 1.1, 0.6, -0.3 }, { FLOP + 0.4, "r", 0, -1.0, -0.6, hold = 0.8 }, { UPP + 0.25, "r", 0.7, 1.35, -0.3 }, { 7, "r", 0.7, 1.35, -0.3 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.5 }, { 0.98, "l", -0.35, 0.3, -1.2 }, { WIDE, "l", 1.45, 0.4, -0.6, hold = 0.3 }, { CROSS, "l", -0.6, 0.3, -1.3, hold = 0.2 }, { SPIN, "l", 0.3, 0.3, -1.2 }, { FLOP - 0.25, "l", 0.3, 0.3, -1.2 }, { FLOP, "l", 1.1, 0.6, -0.3 }, { FLOP + 0.4, "l", 0, -0.8, -0.65, hold = 0.8 }, { UPP + 0.28, "l", 0.7, 1.35, -0.3 }, { 7, "l", 0.7, 1.35, -0.3 },
		},
	},
	cam = {
		{ 0, -14.27, 6.54, -14, 0.29, 4.04, -7.17, 62 }, { 1, -9.55, 9.03, -7.88, -0.43, 5.27, -4.92, 62 }, { 1.8, -10.28, 6.56, -8.43, -4.17, 4.73, -5.94, 56.79 }, { SPIN, -14.72, 6.74, -7.65, -1.69, 5.22, -6.47, 50.83 }, { 3.25, -11.9, 5.11, -5.53, 0.29, 4.11, -4.67, 54.95 }, { FLOP + 0.2, -11.85, 2.08, -6.31, -0.36, 1.87, -4.08, 62 }, { UPP, -12.62, 4.67, -3.98, -2.89, 3.44, -3.84, 57.74 }, { 6, -10.97, 4.35, -9.98, -0.09, 3.99, -5.71, 60.15 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		-- a: руки врозь 1, вместе −1. Каждый глаз повторяет свою руку.
		local a = hill(t, 1.0, WIDE, WIDE + 0.35, CROSS - 0.1) - hill(t, WIDE + 0.45, CROSS, CROSS + 0.2, SPIN)
		local wave = hill(t, WIDE + 0.05, WIDE + 0.12, WIDE + 0.25, WIDE + 0.32) * sin((t - WIDE) * 30)
		local w = math.max(t - SPIN, 0)
		local spin = hill(t, SPIN, SPIN + 0.15, FLOP + 0.7, FLOP + 1.1)
		local phase = 5 * w + 4.5 * math.min(w, 1.2) ^ 2
		v.add("EyeL", -0.3 * hill(t, 0.6, 0.9, SPIN, SPIN + 0.2) + 0.6 * spin * sin(phase), -0.2 * a, 0.75 * a + 0.7 * spin * cos(phase))
		v.add("EyeR", -0.3 * hill(t, 0.6, 0.9, SPIN, SPIN + 0.2) + 0.6 * spin * sin(phase), 0.2 * a, -0.75 * a - 0.7 * spin * cos(phase))
		-- Гость водит ладонями кругами, голова у зверя уплывает следом.
		local hand = hill(t, SPIN, SPIN + 0.15, FLOP - 0.35, FLOP - 0.2)
		v.hands.R = V3(0.45 * hand * cos(phase) + 0.12 * wave, 0.45 * hand * sin(phase), 0)
		v.hands.L = V3(-0.45 * hand * cos(phase) - 0.12 * wave, 0.45 * hand * sin(phase), 0)
		v.add("Head", 0.2 * hand * sin(phase - 0.6), 0, 0.28 * hand * cos(phase - 0.6))
		v.turn += V3(0.03 * hand * sin(phase - 1), 0, 0.08 * hand * cos(phase - 1))
		v.man.nod += V3(0.08 * hand * sin(phase), 0, 0.1 * hand * cos(phase))
		-- На спине: ноги бегут по воздуху, гость хохочет, держась за живот.
		local back = hill(t, FLOP - 0.25, FLOP - 0.05, UPP - 0.1, UPP + 0.16)
		-- В кувырке усы прижаты к спине, веер хвоста сложен.
		local tuck = math.max(hill(t, FLOP - 0.42, FLOP - 0.25, FLOP + 0.05, FLOP + 0.25), hill(t, UPP - 0.4, UPP - 0.15, UPP + 0.2, UPP + 0.42))
		for side, s in { L = -1, R = 1 } :: { [string]: number } do
			v.add(`Whisk{side}1`, 0.5 * tuck, 0, 0)
			v.add(`Whisk{side}2`, 1.1 * tuck, 0, 0.35 * s * tuck)
			v.add(`Tail{side}`, 0, 0, 0.6 * s * tuck)
		end
		local laugh = hill(t, FLOP + 0.35, FLOP + 0.5, UPP - 0.15, UPP)
		v.man.chest += V3(0.1 * laugh * sin(t * 26), 0, 0)
		v.man.nod += V3(0.12 * laugh * sin(t * 26 + 0.8), 0, 0)
		v.man.at += V3(0, 0.05 * laugh * sin(t * 26), 0)
		v.turn += V3(0.05 * laugh * sin(t * 7), 0.35 * laugh * sin(t * 3.2), 0.14 * laugh * sin(t * 6))
		if back > 0.01 then
			for i, name in { "A", "B", "C" } do
				for side, s in { L = -1, R = 1 } :: { [string]: number } do
					local p = t * 15 + i * 1.3 + (if s > 0 then pi else 0)
					v.add(`Leg{name}{side}1`, 0.45 * back * sin(p), 0, 0.3 * s * back * cos(p))
					v.add(`Leg{name}{side}2`, 0.35 * back * sin(p - 0.8), 0, (0.5 + 0.3 * sin(p - 0.8)) * -s * back)
				end
			end
			v.add("ClawL2", 0.3 * laugh * sin(t * 13), 0, 0)
			v.add("ClawR2", 0.3 * laugh * sin(t * 13 + 2), 0, 0)
		end
		if t < FLOP - 0.24 or t > UPP + 0.3 then
			legs(c, v, stand)
		end
		-- Звёздочки над головой.
		if t > FLOP + 0.15 and t < UPP - 0.2 and (c.mark.star or 0) < t then
			c.mark.star = t + 0.12
			Fx.burst(CF(Cuddle.on(c, "Head", V3(0.9 * cos(t * 7), 3.4, -2.6 + 0.9 * sin(t * 7)))), 1, { color = Color3.fromHex("FFE066"), color2 = WHITE, size = 0.8, life = 0.5, speed = 1, spread = 60, glow = 1 })
		end
		ring(c, "flop", V3(1.2, 0.35, 0.6), t, FLOP + 0.08, 0.6, 6)
	end,
	cues = {
		{ 0.9, function() Sound.play("near", 1.3, 0.2) end }, { WIDE, function() Sound.play("boing", 1.2, 0.3) end }, { CROSS, function() Sound.play("boing", 1.6, 0.3) end }, { SPIN + 0.1, function() Sound.voice("prism_mantis", "soft", nil, 0.3) end },
		{ FLOP - 0.25, function() Sound.play("creak", 1.2, 0.35) end }, { FLOP + 0.09, function(c: Cuddle.Scene) Fx.shake(0.3) Kit.snow(c, 1.2, 0.6, 28, 1.7, 14) Sound.play("snow_hit", 0.8, 0.55) end }, { FLOP + 0.3, function() Sound.play("oops", 1.4, 0.35) end },
		{ UPP, function() Sound.play("jump", 1.4, 0.35) end }, { UPP + 0.3, function(c: Cuddle.Scene) Kit.snow(c, 0, 0, 16, 1.4, 11) pop(c, club(c, 1), 2, 7) Sound.play("land", 1.2, 0.4) end },
	},
}
return { BALLS, LOOK }
