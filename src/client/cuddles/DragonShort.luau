--!strict
-- Короткие встречи с кристальным драконом: снежная жемчужина и усы бантиком.
local Debris = game:GetService("Debris")
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)
local FULL: any = require(script.Parent.Dragon)
local kit = FULL.kit

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local hill, ease = Cuddle.hill, Cuddle.ease
local OF: Cuddle.Species = FULL.of
local neck, paws, coil, whisk, shine = kit.neck, kit.paws, kit.coil, kit.whisk, kit.shine
local REST, PEEK, NUDGE, PROUD, OPEN, UP = kit.REST, kit.PEEK, kit.NUDGE, kit.PROUD, kit.OPEN, kit.UP
local WHITE, FROST, PINK = Color3.new(1, 1, 1), Color3.fromHex("DDEBFF"), Color3.fromHex("FF7DC8")
local LOW = -1.3
local function stand(): any
	return { LegBL = { { 0, "Spine7", 1.04, 2.9, 2.83 } }, LegBR = { { 0, "Spine7", 1.04, 2.9, 7.32 } } } -- поджаты в кольце, дракон висит над снегом
end

-- Жемчужина. Восточный дракон без жемчужины не дракон: носом ловит, носом отдаёт, а третий раз не удержался и съел. Мозг замёрз.
local T1, NOSE1, T2, HEAD, SMASH, BITE, COLD, POOF = 1.35, 1.95, 2.35, 2.9, 3.35, 4.2, 4.45, 5.15
local Z = -13.6
local SNOUT = V3(0, 11.3, -9.0) -- верх носа
local pearl: any = { Jaw = { { 0, 0 }, { 1, -0.1 }, { BITE - 0.35, -0.1 }, { BITE - 0.1, -0.85 }, { BITE + 0.02, 0, snap = true }, { COLD, 0 }, { COLD + 0.15, -0.35 }, { POOF - 0.15, -0.5 }, { POOF, -0.2 }, { POOF + 0.2, -0.3 }, { 7, -0.2 } } }
neck(pearl, {
	{ 0, PEEK }, { 0.7, REST }, { 1.1, NUDGE, V3(0.15, 0, 0.15) }, { T1, NUDGE, V3(0.25, 0, -0.1) }, { NOSE1 - 0.1, REST, V3(-0.05, 0, 0) }, { NOSE1 + 0.05, REST, V3(-0.14, 0, 0) }, { T2 - 0.1, REST, V3(-0.16, 0, 0) }, { T2 + 0.05, REST, V3(0.12, 0, 0) },
	{ HEAD, REST, V3(0, 0, 0) }, { SMASH + 0.1, PROUD }, { BITE - 0.25, PROUD, V3(0.1, 0, 0) }, { BITE, REST, V3(0.05, 0, 0) }, { COLD, REST }, { COLD + 0.15, PROUD, V3(0.05, 0, 0) }, { POOF - 0.12, PROUD, V3(0.12, 0, 0) }, { POOF + 0.02, NUDGE, V3(0.2, 0, 0), snap = true }, { POOF + 0.4, NUDGE, V3(0.15, 0, 0) }, { 7, NUDGE, V3(0.15, 0, 0) },
})
for _, s in { "L", "R" } do
	paws(pearl, s, { { 0, kit.GEM }, { 1, OPEN }, { T2, OPEN }, { SMASH, UP }, { BITE, OPEN }, { COLD + 0.1, UP }, { POOF - 0.1, UP }, { POOF + 0.1, OPEN }, { 7, OPEN } })
end
local function arc(a: Vector3, b: Vector3, u: number, h: number): Vector3
	return a:Lerp(b, u) + V3(0, h * 4 * u * (1 - u), 0)
end
local PEARL: Cuddle.Way = {
	id = "crystal_dragon", long = 5.9, come = 0.8, of = OF, spot = V3(-0.5, -20, 0), quick = { { BITE - 0.05, BITE + 0.2 }, { POOF - 0.03, POOF + 0.35 } }, leave = { { 0.8, 5.9, nil :: any, 5.9 } }, show = { 5.6, 7 },
	body = { { 0, 0, LOW, 0 }, { 1, 0, LOW - 0.1, 0.4 }, { T1, 0, LOW, 0.2 }, { NOSE1, 0, -0.6, 0 }, { T2, 0, -0.9, 0 }, { SMASH + 0.1, 0, 0, 0.2 }, { BITE - 0.1, 0, 0.3, -0.3 }, { COLD, 0, LOW + 0.3, 0 }, { POOF - 0.1, 0, -0.5, 0.5 }, { POOF + 0.05, 0, LOW, -0.5 }, { 7, 0, LOW, -0.3 } },
	turn = { { 0, 0 }, { 1, 0.06 }, { NOSE1, 0.04 }, { SMASH, 0.1 }, { BITE, -0.05 }, { POOF - 0.1, 0.12 }, { POOF + 0.05, -0.12 }, { 7, -0.05 } },
	bones = pearl, feet = stand(),
	man = {
		at = { { 0, -0.5, -0.03, -20 }, { 0.9, 0, -0.06, Z }, { 1.15, 0, -0.45, Z }, { T1, 0, 0.05, Z + 0.1 }, { 1.6, 0, -0.06, Z }, { T2 + 0.2, 0, -0.35, Z }, { HEAD - 0.05, 0, 0.6, Z }, { HEAD + 0.2, 0, -0.3, Z }, { 3.6, 0, -0.06, Z }, { COLD, 0, -0.06, Z }, { POOF, 0, -0.06, Z }, { POOF + 0.2, 0, -0.25, Z - 0.9 }, { 5.6, 0, -0.06, Z - 0.9 }, { 7, 0, -0.06, Z - 0.9 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.9, 0, pi - 0.45, 0 }, { 1.15, -0.2, pi - 0.45, 0 }, { T1, 0.1, pi - 0.45, 0 }, { T2, 0, pi - 0.4, 0 }, { HEAD, 0, pi - 0.3, 0 }, { 3.6, 0, pi - 0.6, 0 }, { COLD + 0.2, 0.05, pi - 0.6, 0 }, { POOF, 0, pi - 0.3, 0 }, { POOF + 0.2, 0.3, pi - 0.4, 0 }, { 5.6, 0, pi - 0.7, 0 }, { 7, 0, pi - 0.75, 0 } },
		chest = { { 0, -0.05 }, { 1.15, -0.25 }, { T1, 0.25 }, { 1.7, 0.05 }, { T2 + 0.2, -0.1 }, { HEAD - 0.08, 0.3 }, { HEAD + 0.04, -0.2 }, { 3.4, 0.15 }, { BITE + 0.1, 0 }, { COLD + 0.3, -0.1 }, { POOF + 0.2, 0.25 }, { 5.6, 0 }, { 7, 0 } },
		nod = { { 0, 0.15 }, { 1.15, -0.1 }, { T1 + 0.1, 0.6 }, { NOSE1, 0.45 }, { HEAD - 0.1, 0.8 }, { HEAD + 0.03, 0.1 }, { 3.5, 0.8 }, { BITE, 0.5 }, { COLD + 0.2, 0.3, 0, 0.15 }, { POOF, 0.3 }, { POOF + 0.2, 0.5 }, { 5.6, 0.1, 0, 0.12 }, { 7, 0.1, 0, -0.1 } },
		gaze = { { T1, "Head", 0, 12, -9, hold = 1.2 }, { 3.2, "w", 0, 16, -11, hold = 0.6 }, { BITE + 0.1, "Head", 0, 10, -9, hold = 0.9 }, { 5.5, "w", -10, 5, -19, hold = 2 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 0.95, "r", 0.0, -0.9, -1.0 }, { 1.18, "r", 0.0, -1.0, -0.8 }, { T1, "r", 0.25, 1.35, -0.7 }, { 1.7, "r", 0.9, 0.5, -0.5 }, { T2 + 0.15, "r", 0.8, -0.6, -0.4 }, { HEAD, "r", 1.2, -0.3, 0.4 }, { 3.5, "r", 0.7, 0.8, -0.8 }, { BITE + 0.1, "r", 0.7, 0.4, -0.9 }, { COLD + 0.2, "h", 0.62, 0.05, -0.55 }, { POOF - 0.05, "h", 0.62, 0.05, -0.55 }, { POOF + 0.15, "h", 0.3, 0.15, -0.95 }, { 5.5, "h", 0.2, 0.05, -0.75 }, { 5.7, "r", 0.8, 0, -0.6 }, { 7, "r", 0.8, -0.6, -0.4 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 0.95, "l", 0.0, -0.9, -1.0 }, { 1.18, "l", 0.0, -1.0, -0.8 }, { T1, "l", 0.25, 1.35, -0.7 }, { 1.7, "l", 0.9, 0.5, -0.5 }, { T2 + 0.15, "l", 0.8, -0.6, -0.4 }, { HEAD, "l", 1.2, -0.3, 0.4 }, { 3.5, "l", 0.7, 0.8, -0.8 }, { BITE + 0.1, "l", 0.7, 0.4, -0.9 }, { COLD + 0.2, "h", -0.62, 0.05, -0.55 }, { POOF - 0.05, "h", -0.62, 0.05, -0.55 }, { POOF + 0.13, "l", 0.4, 0.7, -1.0 }, { 5.6, "l", 0.7, -0.9, -0.3 }, { 7, "l", 0.7, -0.9, -0.3 } },
		air = { { HEAD - 0.18, HEAD + 0.12, 0 }, { T1 - 0.05, T1 + 0.1, 0 } },
	},
	cam = {
		{ 0, -21.39, 7.76, -20.23, 1.23, 6.41, -7.34, 62 }, { 1.1, -15.06, 10.38, -18.3, -1.14, 7.1, -9.47, 53.76 }, { 2.22, -13.68, 10.06, -20.02, -0.08, 7.65, -10.04, 62 }, { SMASH, -12.39, 9.06, -22.18, -0.36, 7.02, -10.53, 62 }, { BITE, -14.24, 11.36, -20.44, 0.3, 8.13, -10.1, 61.43 }, { POOF, -12.14, 10.02, -19.72, 0.37, 6.99, -10.45, 60.84 }, { 5.9, -12.53, 5.74, -19.68, 0.34, 5.37, -10.97, 62 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		local cold = hill(t, COLD, COLD + 0.1, POOF - 0.1, POOF)
		v.body += V3(0.05 * cold * sin(t * 53), 0.12 * sin(t * 1.7), 0)
		coil(v, t, 1 + 0.8 * hill(t, 0.9, 1.1, BITE, COLD), 1.7 + 2 * hill(t, 0.9, 1.1, BITE, COLD))
		whisk(v, t, 1, 0.8 * cold - 0.4 * hill(t, 0.9, 1.1, T1, NOSE1))
		v.add("Head", 0.03 * cold * sin(t * 47), 0.05 * cold * sin(t * 41), 0)
		-- Держит жемчужину на носу: качает головой, чтобы не уронить.
		local poise = hill(t, NOSE1, NOSE1 + 0.08, T2 - 0.1, T2)
		v.add("Head", 0, 0.05 * poise * sin(t * 13), 0.1 * poise * sin(t * 13))
		v.add("Neck", 0, 0, 0.05 * poise * sin(t * 13 - 0.8))
	end,
	after = function(c: Cuddle.Scene, _: any, t: number)
		local man: any = c.man
		if not man then
			return
		end
		local ball = c.mark.ball
		if not ball then
			ball = Make.part(V3(1.5, 1.5, 1.5), c.base, WHITE, Rig.root, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			Debris:AddItem(ball, 8)
			c.mark.ball = ball
		end
		local hands = c.base:PointToObjectSpace((Cuddle.where(c, { 0, "r", 0.0, -0.9, -1.0 } :: any) + Cuddle.where(c, { 0, "l", 0.0, -0.9, -1.0 } :: any)) / 2)
		local held = c.base:PointToObjectSpace(man.chest * V3(0, if t < T1 then -0.35 + 1.9 * ease((t - 1.18) / 0.17) else 1.5, -1.25))
		local nose = c.base:PointToObjectSpace(Cuddle.on(c, "Head", SNOUT))
		local brow = c.base:PointToObjectSpace(man.head * V3(0, 1.15, 0))
		local at = if t < T1 then held elseif t < NOSE1 then arc(c.mark.a or held, nose, (t - T1) / (NOSE1 - T1), 2.6) elseif t < T2 then nose elseif t < HEAD then arc(c.mark.a or nose, brow, (t - T2) / (HEAD - T2), 2.2)
			else arc(c.mark.a or brow, c.base:PointToObjectSpace(Cuddle.on(c, "Jaw", V3(0, 9.0, -7.6))), clamp((t - HEAD) / (BITE - HEAD), 0, 1), 6)
		if t < T1 or (t >= NOSE1 and t < T2) or (t >= HEAD and t < HEAD + 0.02) then
			c.mark.a = at
		end
		if t < 0.7 then
			at = hands
		end
		local size = 1.5 * ease((t - 0.55) / 0.35)
		ball.Size = V3(size, size, size)
		ball.Transparency = if t < 0.56 or t > BITE then 1 else 0
		ball.CFrame = c.base * CF(at) * CFrame.Angles(-t * 9, 0, 0)
	end,
	cues = {
		{ 0.7, function() Sound.play("snow_man", 1.5, 0.35) end }, { 1.05, function() Sound.voice("crystal_dragon", "soft", nil, 0.3) end }, { T1, function() Sound.play("snow_throw", 1.1, 0.4) end }, { NOSE1, function(c: Cuddle.Scene) shine(c, Cuddle.on(c, "Head", SNOUT), 8, 8) Sound.play("coin", 1.1, 0.35) end }, { T2, function() Sound.play("boing", 1.5, 0.35) end },
		{ HEAD, function(c: Cuddle.Scene) shine(c, c.base * V3(0, 6, Z), 8, 8) Sound.play("coin", 1.4, 0.4) end }, { BITE, function(c: Cuddle.Scene) Fx.burst(CF(Cuddle.on(c, "Jaw", V3(0, 9, -7.6))), 18, { color = WHITE, color2 = FROST, size = 1, life = 0.6, speed = 11, spread = 140, smoke = true, gravity = 18 }) Sound.play("chomp", 0.8, 0.55) end },
		{ COLD + 0.05, function(c: Cuddle.Scene) shine(c, Cuddle.on(c, "Head", V3(0, 13, -5)), 14, 10) Sound.play("glass", 1.7, 0.4) end }, { COLD + 0.35, function() Sound.play("creak", 1.8, 0.3) end },
		{ POOF, function(c: Cuddle.Scene) Fx.shake(0.35) Kit.puff(c, "Head", V3(0, 9.4, -9.4), V3(0, 3.4, Z), 24, 1.6, 30, 9) Kit.snow(c, 0, Z, 14, 1.4, 11) Sound.voice("crystal_dragon", "puff", nil, 0.55) end },
	},
}

-- Усы бантиком. Гость стягивает усы и вяжет бант, дракон косит глазами, задирает нос, и бант щекочет ноздри.
local TAKE, TIE, KNOT, VAIN, TICK, ACHOO = 1.15, 1.75, 2.75, 3.1, 4.2, 4.85
local IN = { { 1.50, -1.50, 1.50 }, { -0.26, 0.75, -1.44 } } -- концы вместе у груди гостя
local TIP = V3(-7.17, 10.21, -4.92)
local W = -13.5
local bow: any = {
	Jaw = { { 0, 0 }, { KNOT, 0 }, { VAIN, -0.1 }, { TICK, -0.05 }, { TICK + 0.3, -0.4 }, { ACHOO - 0.08, -0.7 }, { ACHOO, -0.3, snap = true }, { ACHOO + 0.25, 0 }, { 7, -0.1 } } :: any,
}
neck(bow, { { 0, PEEK }, { 0.8, REST }, { TAKE, NUDGE }, { TIE, NUDGE }, { KNOT, NUDGE, V3(0, 0, 0.05) }, { VAIN, REST, V3(-0.05, 0, 0) }, { VAIN + 0.3, PROUD, V3(-0.05, 0.12, 0) }, { 3.75, PROUD, V3(-0.05, -0.12, 0) }, { TICK, REST }, { TICK + 0.3, PROUD, V3(0.05, 0, 0) }, { ACHOO - 0.1, PROUD, V3(0.15, 0, 0) }, { ACHOO + 0.02, NUDGE, V3(0.2, 0, 0), snap = true }, { 5.3, NUDGE, V3(0.12, 0, 0) }, { 7, NUDGE, V3(0.12, 0, 0) } })
for _, s in { "L", "R" } do
	paws(bow, s, { { 0, kit.GEM }, { 1, OPEN }, { KNOT, OPEN }, { VAIN + 0.2, UP }, { TICK, UP }, { ACHOO, OPEN }, { 7, OPEN } })
	local k = if s == "L" then 1 else -1
	for i = 1, 2 do
		local p = IN[i]
		local d = 0.05 * (i - 1)
		bow[`Whisk{s}{i}`] = { { 0, 0 }, { TAKE - 0.2 + d, 0 }, { TIE + d, p[1], k * p[2], k * p[3] }, { ACHOO - 0.03 + d, p[1], k * p[2], k * p[3] }, { ACHOO + 0.14 + d, -0.2, -0.5 * k, 0 }, { ACHOO + 0.5 + d, 0.1, 0.15 * k, 0 }, { 5.7 + d, 0 }, { 7, 0 } }
	end
end
local BOW: Cuddle.Way = {
	id = "crystal_dragon", long = 6.5, come = 0.8, of = OF, spot = V3(-0.5, -20, 0), quick = { { ACHOO - 0.04, ACHOO + 0.35 } }, leave = { { 0.8, 6.5, nil :: any, 6.5 } }, show = { 5.7, 7 },
	body = { { 0, 0, LOW, 0 }, { TAKE, 0, LOW, 0 }, { KNOT, 0, LOW, 0 }, { VAIN + 0.3, 0, 0, 0.3 }, { TICK, 0, -0.2, 0.2 }, { ACHOO - 0.1, 0, 0.1, 0.8 }, { ACHOO + 0.04, 0, LOW, -0.6 }, { 7, 0, LOW, 0 } },
	turn = { { 0, 0 }, { VAIN + 0.3, 0.1 }, { ACHOO - 0.1, 0.18 }, { ACHOO + 0.04, -0.14 }, { 5.4, 0 }, { 7, 0 } },
	bones = bow, feet = stand(),
	man = {
		at = { { 0, -0.5, -0.03, -20 }, { 0.95, 0, -0.06, W }, { KNOT, 0, -0.06, W }, { VAIN, 0, -0.06, W - 0.2 }, { ACHOO, 0, -0.06, W - 0.2 }, { ACHOO + 0.35, 0, -0.45, W - 1.9 }, { 5.45, 0, -0.06, W - 1.9 }, { 7, 0, -0.06, W - 1.9 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.95, 0, pi - 0.2, 0 }, { TIE, 0, pi - 0.25, 0 }, { KNOT, 0, pi - 0.3, 0 }, { VAIN, 0.05, pi - 0.5, 0 }, { 3.7, 0.05, pi - 0.6, 0 }, { ACHOO, 0, pi - 0.4, 0 }, { ACHOO + 0.1, -0.35, pi - 0.3, 0 }, { ACHOO + 0.35, -0.2, pi - 0.3, 0 }, { 5.45, 0.08, pi - 0.75, 0 }, { 7, 0, pi - 0.8, 0 } },
		chest = { { 0, -0.05 }, { TAKE, 0.1 }, { TIE, -0.05 }, { KNOT, 0.05 }, { VAIN, 0.1 }, { ACHOO + 0.1, -0.25 }, { 5.45, 0.12 }, { 7, 0.05 } },
		nod = { { 0, 0.15 }, { TAKE, 0.1 }, { TIE + 0.1, -0.25, 0, 0.12 }, { 2.3, -0.25, 0, -0.12 }, { KNOT, -0.1 }, { VAIN, 0.4, 0, 0.12 }, { 3.7, 0.4, 0, -0.12 }, { ACHOO, 0.3 }, { ACHOO + 0.1, -0.3 }, { 5.45, 0.2 }, { 5.7, 0.1, 0, 0.12 }, { 7, 0.1 } },
		gaze = { { 0, "Head", 0, 10, -9, hold = 1.0 }, { TIE, "WhiskL2", TIP.X, TIP.Y, TIP.Z, hold = 0.8 }, { VAIN, "Head", 0, 10, -9, hold = 1.6 }, { 5.5, "w", -10, 5, -20, hold = 2 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { TAKE - 0.15, "r", 0.7, 0.1, -1.0 }, { TIE, "WhiskL2", TIP.X, TIP.Y, TIP.Z, n = V3(-0.3, 0.3, 0.8), up = 0.05, hold = KNOT - TIE }, { KNOT + 0.2, "r", 0.9, 0.3, -0.6 }, { 3.3, "r", 0.35, -0.2, -0.75 }, { 3.55, "r", 0.35, 0.05, -0.8 }, { 3.8, "r", 0.35, -0.2, -0.75 }, { ACHOO - 0.1, "r", 0.6, 0.3, -0.9 }, { ACHOO + 0.08, "h", 0.35, 0.05, -0.95, hold = 0.3 }, { 5.45, "h", 0.6, 0.75, -0.2 }, { 5.6, "h", 0.3, 0.8, -0.3 }, { 5.75, "h", 0.6, 0.75, -0.2 }, { 7, "r", 0.8, -0.7, -0.3 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { TAKE - 0.1, "l", 0.7, 0.1, -1.0 }, { TIE + 0.04, "WhiskR2", -TIP.X, TIP.Y, TIP.Z, n = V3(0.3, 0.3, 0.8), up = 0.05, hold = KNOT - TIE - 0.04 }, { KNOT + 0.22, "l", 0.9, 0.3, -0.6 }, { 3.3, "l", 0.35, 0.05, -0.75 }, { 3.55, "l", 0.35, -0.2, -0.8 }, { 3.8, "l", 0.35, 0.05, -0.75 }, { ACHOO - 0.1, "l", 0.6, 0.3, -0.9 }, { ACHOO + 0.08, "h", -0.35, 0.05, -0.95, hold = 0.3 }, { 5.45, "l", 0.7, -0.8, -0.3 }, { 7, "l", 0.7, -0.8, -0.3 },
		},
	},
	cam = {
		{ 0, -19.86, 11.1, -18.78, -2.77, 6.53, -6.08, 62 }, { TAKE, -19.08, 10.46, -14.22, -1.59, 6.24, -9.48, 62 }, { 1.95, -14.43, 7.25, -18.21, -1.92, 5.49, -9.19, 53.89 }, { KNOT, -12.1, 5.86, -18.04, -1.99, 5.74, -11.02, 58.76 }, { VAIN + 0.3, -17.25, 11.12, -21.11, -0.62, 6.77, -9.37, 62 }, { 4.12, -13.91, 12.66, -22.12, -0.31, 6.73, -8.72, 62 }, { ACHOO, -12.1, 6.41, -20.14, -0.03, 6.64, -10.28, 62 }, { 5.4, -15.27, 5.17, -18.2, 0.26, 5.07, -11.75, 62 }, { 6, -11.6, 5.61, -21.11, -0.84, 5.18, -12.17, 62 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		v.body += V3(0, 0.12 * sin(t * 1.7), 0)
		local vain = hill(t, VAIN, VAIN + 0.3, TICK - 0.1, TICK)
		coil(v, t, 1 + 1.2 * vain, 1.7 + 1.5 * vain)
		-- Вяжет: руки кружат друг вокруг друга, усы ходят следом.
		local tie = hill(t, TIE + 0.05, TIE + 0.2, KNOT - 0.2, KNOT)
		local w = t * 13
		v.add("WhiskL2", 0.16 * tie * sin(w), 0.2 * tie * cos(w), 0)
		v.add("WhiskR2", -0.16 * tie * sin(w), -0.2 * tie * cos(w), 0)
		v.man.chest += V3(0, 0.08 * tie * sin(w), 0)
		-- Щекотно: нос дёргается всё чаще.
		local itch = hill(t, TICK, TICK + 0.2, ACHOO - 0.15, ACHOO - 0.05)
		v.add("Head", 0.05 * itch * sin(t * 24), 0, 0.09 * itch * sin(t * 17))
		v.add("Jaw", 0.1 * itch * sin(t * 24), 0, 0)
		for side, s in { L = 1, R = -1 } :: { [string]: number } do
			v.add(`Ear{side}`, -0.3 * itch, 0, s * (0.1 * sin(t * 3.3 + s) + 0.25 * vain))
		end
		if vain > 0.6 and (c.mark.s or 0) < t then
			c.mark.s = t + 0.12
			shine(c, Cuddle.on(c, "Head", V3(if sin(t * 31) > 0 then 3 else -3, 13.4, -5)), 1, 4)
		end
	end,
	after = function(c: Cuddle.Scene, _: any, t: number)
		-- Бант: две петли, узел и два хвостика.
		if t < KNOT - 0.25 or t > ACHOO + 1 then
			return
		end
		local parts = c.mark.bow
		if not parts then
			parts = {}
			for i = 1, 5 do
				parts[i] = Make.part(V3(1, 1, 1), c.base, if i == 5 then WHITE else PINK, Rig.root, Enum.Material.SmoothPlastic, if i == 5 then Enum.PartType.Ball else nil)
				Debris:AddItem(parts[i], 4)
			end
			c.mark.bow = parts
		end
		local L, R = Cuddle.on(c, "WhiskL2", TIP), Cuddle.on(c, "WhiskR2", V3(-TIP.X, TIP.Y, TIP.Z))
		local grow = ease((t - KNOT + 0.25) / 0.3)
		if t < ACHOO then
			c.mark.knot = CFrame.lookAt((L + R) / 2, (L + R) / 2 + c.base:VectorToWorldSpace(V3(-0.4, 0, -1)))
		end
		local gone = math.max(0, t - ACHOO)
		local at: CFrame = c.mark.knot * CF(3 * gone, 9 * gone - 14 * gone * gone, -10 * gone) * CFrame.Angles(gone * 9, 0, gone * 7)
		local flap = 0.12 * sin(t * 9)
		for i, r in { { 0.62, 0.12, 0.5 + flap, 1.0, 0.62 }, { -0.62, 0.12, -0.5 - flap, 1.0, 0.62 }, { 0.3, -0.62, -1.1 + flap, 0.95, 0.3 }, { -0.3, -0.62, 1.1 - flap, 0.95, 0.3 }, { 0, 0, 0, 0.5, 0.5 } } do
			local p = parts[i]
			p.Size = V3(r[4], r[5], if i == 5 then 0.5 else 0.24) * grow
			p.CFrame = at * CF(r[1] * grow, r[2] * grow, 0) * CFrame.Angles(0, 0, r[3])
			p.Transparency = clamp((gone - 0.6) / 0.35, 0, 1)
		end
	end,
	cues = {
		{ TAKE + 0.1, function() Sound.voice("crystal_dragon", "soft", nil, 0.3) end }, { TIE, function() Sound.play("creak", 1.9, 0.3) end }, { KNOT - 0.05, function(c: Cuddle.Scene) shine(c, c.mark.knot and c.mark.knot.Position or c.base * V3(0, 3, -12), 14, 9) Sound.play("coin", 1.6, 0.4) end },
		{ VAIN + 0.15, function() Sound.voice("crystal_dragon", "soft", nil, 0.4) end }, { 3.7, function() Sound.play("near", 1.9, 0.3) end }, { TICK + 0.15, function() Sound.voice("crystal_dragon", "puff", nil, 0.45) end }, { TICK + 0.42, function() Sound.voice("crystal_dragon", "puff", nil, 0.45) end },
		{ ACHOO, function(c: Cuddle.Scene) Fx.shake(0.45) Kit.puff(c, "Head", V3(0, 9.4, -9.4), V3(0, 3.4, W), 24, 1.5, 34, 9) shine(c, Cuddle.on(c, "Head", V3(0, 9.4, -9.6)), 26, 22) Kit.snow(c, 0, W, 16, 1.4, 13) Sound.voice("crystal_dragon", "puff", nil, 0.6) end },
	},
}
return { PEARL, BOW }
