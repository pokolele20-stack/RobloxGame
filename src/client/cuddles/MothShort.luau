--!strict
-- Короткие встречи с мотыльком: пыльца в нос и «кто там».
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local full: any = require(script.Parent.Moth)
local kit = full.kit

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local hill, ease = Cuddle.hill, Cuddle.ease
local OF: Cuddle.Species = full.of

-- Апчхи. Натряс пыльцы гостю под нос, и чих сдул мотылька кувырком. Вернулся с повисшими усами и вытер гостю нос.
local CHOO, BACK, WIPE = 2.75, 4.1, 4.45
local Z = -5.6
local DUST: Cuddle.Way = {
	id = "moon_moth", long = 5.8, come = 0.7, of = OF, spot = V3(-0.5, -13.5, 0), quick = { { CHOO - 0.05, CHOO + 0.35 } }, leave = { { 0.7, 5.8, nil :: any, 5.8 } },
	body = {
		{ 0, 0, 0, 0 }, { 0.8, 0, 0.7, -1.2 }, { 1.9, 0, 0.85, -1.4 }, { CHOO - 0.35, 0, 1.0, -1.0 }, { CHOO, 0, 0.9, -1.1 }, { CHOO + 0.3, 0.3, 2.4, 2.4 }, { CHOO + 0.65, 0.6, 1.2, 4.0 }, { 3.7, 0.5, 0.4, 3.6 }, { BACK, 0.1, 0.9, -0.9 }, { WIPE, 0, 0.85, -1.55 }, { 7, 0, 0.85, -1.55 },
	},
	turn = { { 0, 0.05 }, { 1.2, 0.15 }, { CHOO - 0.35, 0.05, 0, 0.12 }, { CHOO, 0.3 }, { CHOO + 0.65, 0.3 + 4 * pi, 0, 0.3 }, { 3.55, 4 * pi + 0.1, 0, -0.35 }, { 3.75, 4 * pi, 0, 0.2 }, { BACK, 4 * pi - 0.1 }, { WIPE, 4 * pi + 0.1 }, { 7, 4 * pi + 0.1 } },
	bones = { LegFL = { { 0, 0 }, { BACK, 0 }, { WIPE, 0, 0, -0.9 }, { 7, 0, 0, -0.9 } }, Head = { { 0, 0 }, { 1.0, -0.15, 0, 0.12 }, { 1.7, -0.15, 0, -0.12 }, { 2.4, 0, 0, 0.3 }, { CHOO, 0.2 }, { 3.4, -0.2, 0, 0 }, { 3.55, -0.2, 0.5 }, { 3.7, -0.2, -0.5 }, { BACK, -0.3, 0 }, { WIPE, -0.1, 0, 0.15 }, { 5, -0.1, 0, -0.15 }, { 7, -0.1, 0, 0.1 } } }, feet = {},
	man = {
		at = { { 0, -0.5, -0.03, -13.5 }, { 0.8, 0, -0.06, Z }, { 1.9, 0, -0.06, Z }, { CHOO - 0.1, 0, 0.0, Z - 0.35 }, { CHOO + 0.08, 0, -0.45, Z + 0.1 }, { 3.2, 0, -0.1, Z - 0.1 }, { WIPE, 0, -0.06, Z - 0.3 }, { 7, 0, -0.06, Z - 0.3 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.8, 0.03, pi - 0.75, 0 }, { 1.9, 0.05, pi - 0.85, 0 }, { CHOO - 0.1, 0.25, pi - 0.5, 0 }, { CHOO + 0.08, -0.3, pi - 0.3, 0 }, { 3.2, 0, pi - 0.6, 0 }, { 7, 0.02, pi - 0.75, 0 } },
		chest = { { 0, -0.05 }, { 1.4, 0.05 }, { 1.95, 0.12 }, { 2.1, 0.02 }, { 2.3, 0.2 }, { 2.42, 0.1 }, { CHOO - 0.1, 0.38 }, { CHOO + 0.08, -0.5 }, { 3.2, -0.05 }, { WIPE, 0.05 }, { 7, 0.05 } },
		nod = { { 0, 0.1 }, { 1.4, 0.05, 0, 0.15 }, { 1.95, 0.25 }, { 2.1, 0.1 }, { 2.3, 0.4 }, { 2.42, 0.25 }, { CHOO - 0.1, 0.55 }, { CHOO + 0.08, -0.5 }, { 3.2, 0 }, { WIPE, 0.12 }, { 7, 0.1, 0, 0.12 } },
		gaze = { { 0, "Head", 0, 3.4, -1.4, hold = 1.7 }, { 3.2, "Head", 0, 3.4, -1.4, hold = 4 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 1.2, "r", 0.6, -0.9, -0.6 }, { 1.95, "r", 0.8, -0.6, -0.6 }, { CHOO - 0.1, "r", 1.0, 0, -0.5 }, { CHOO + 0.1, "r", 1.0, -0.9, 0.5 }, { 3.05, "h", 0.25, -0.35, -0.75, hold = 0.75 }, { BACK + 0.1, "r", 0.7, -0.8, -0.5 }, { 4.9, "r", 0.75, -1.3, 0.05 }, { 7, "r", 0.75, -1.3, 0.05 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 1.2, "l", 0.6, -0.9, -0.6 }, { 1.95, "l", 0.8, -0.6, -0.6 }, { CHOO - 0.1, "l", 1.0, 0, -0.5 }, { CHOO + 0.1, "l", 1.0, -0.9, 0.5 }, { 3.08, "h", -0.25, -0.35, -0.75, hold = 0.72 }, { BACK + 0.1, "l", 0.7, -0.6, -0.7 }, { WIPE + 0.1, "Head", 0.62, 3.25, -1.05, n = V3(0.9, -0.2, -0.3), up = 0.05, hold = 3 } },
	},
	cam = {
		{ 0, -13.17, 5.04, -8.58, -0.23, 4.18, -4.19, 62 }, { 1.0, -10.08, 4.37, -2.57, -1.33, 4.51, -3.75, 54.53 }, { 1.7, -9.69, 4.83, -4.45, -2.21, 4.2, -3.83, 53.42 }, { 2.4, -9.72, 3.83, -3.84, -0.15, 3.99, -3.67, 58.38 }, { CHOO + 0.2, -11.1, 2.57, -0.68, -0.16, 5.37, -1.74, 61.18 }, { 3.6, -10.9, 4.12, -3.03, -0.59, 4.73, -2.34, 61.48 }, { WIPE, -9.13, 4.98, -4.71, -2.16, 4.68, -4.03, 62 }, { 5.5, -8.45, 4.89, -3.97, -0.62, 4.36, -3.93, 60.89 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local tumble = hill(t, CHOO, CHOO + 0.08, CHOO + 0.65, 3.6)
		local shed = hill(t, 0.9, 1.1, 1.8, 2.1)
		v.body += V3(0, kit.flap(v, t * (14 + 10 * shed), (0.7 - 0.25 * shed) * (1 - tumble)), 0)
		-- Сдуло: крылья вывернуло вперёд.
		kit.wings(v, -0.9 * tumble, -0.7 * tumble, 0.4 * tumble)
		-- Усы щекочут, потом виновато висят, потом вытирают нос.
		local sorry = hill(t, CHOO + 0.4, 3.7, 5.2, 6)
		kit.feel(v, -0.5 * hill(t, 1.0, 1.2, 1.9, 2.2) - 0.9 * sorry + 0.25 * hill(t, WIPE, WIPE + 0.1, 6, 7) * sin(t * 16), 0.25 * shed * sin(t * 15))
		if shed > 0.2 and (c.mark.d or 0) < t then
			c.mark.d = t + 0.035
			local s = if (t * 30) % 2 < 1 then -1 else 1
			Fx.burst(CF(Cuddle.on(c, if s < 0 then "WingFL1" else "WingFR1", V3(1.4 * s, 4, -0.4))) * CFrame.Angles(-1.3, 0, 0), 1, { color = kit.MOON, color2 = kit.LILAC, size = 0.6, life = 0.8, speed = 5, spread = 40, gravity = 2, glow = 1 })
		end
		v.man.nod += V3(0, 0, 0.12 * hill(t, 1.5, 1.6, 1.85, 1.95) * sin(t * 24))
	end,
	cues = {
		{ 1.0, function() Sound.play("bo_fly", 2, 0.3) end }, { 1.9, function() Sound.voice("moon_moth", "puff", nil, 0.3) end }, { 2.28, function() Sound.voice("moon_moth", "puff", nil, 0.35) end },
		{ CHOO, function(c: Cuddle.Scene)
			Fx.shake(0.25)
			Fx.burst(c.base * CF(0, 4.7, Z + 0.9) * CFrame.Angles(pi / 2, 0, 0), 16, { color = Color3.new(1, 1, 1), color2 = kit.LILAC, size = 1.5, life = 0.5, speed = 26, spread = 22, smoke = true, gravity = 3 })
			kit.dust(c, (c.base * CF(0, 5, Z + 2)).Position, 18, 16)
			Sound.voice("moon_moth", "puff", nil, 0.6)
		end }, { CHOO + 0.15, function() Sound.play("bo_fly", 1.1, 0.45) end }, { 3.6, function() Sound.play("step", 1.8, 0.25) end },
		{ WIPE + 0.05, function() Sound.play("step", 2, 0.25) end }, { 4.9, function() Sound.play("near", 2.3, 0.25) end },
	},
}

-- Кто там. Мотылёк заперся в крыльях, как в шкафу. Тук-тук, ухо к дверце, и створки распахнулись. Сидя на снегу, гость прячется за ладони в ответ.
local KNOCK, BOO, SIT, REPLY = 1.25, 2.85, 3.2, 4.75
local G = -4.9
local DOOR = V3(-0.2, 0.5, 0.82)
local doors: { Cuddle.Key } = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { KNOCK - 0.2, "r", 0.5, 0.2, -1.0 } }
for i = 0, 2 do
	table.insert(doors, { KNOCK + 0.24 * i, "WingFR2", 2.92, 4.4, 0.52, n = DOOR, up = 0.03 } :: any)
	table.insert(doors, { KNOCK + 0.12 + 0.24 * i, "r", 0.35, 0.35, -1.0 } :: any)
end
for _, k in { { 2.1, "h", 0.65, 0.1, 0, hold = 0.55 }, { BOO + 0.12, "r", 1.3, 0.8, -0.1 }, { SIT + 0.05, "r", 0.75, -1.05, 0.5, hold = 0.35 }, { 3.95, "h", 0.25, 0.1, -0.7, hold = 0.7 }, { REPLY, "h", 0.95, 0.15, -0.55 }, { 7, "h", 0.95, 0.15, -0.55 } } do
	table.insert(doors, k :: any)
end
local WHO: Cuddle.Way = {
	id = "moon_moth", long = 5.9, come = 0.7, of = OF, spot = V3(-0.5, -14.5, 0), quick = { { BOO - 0.03, SIT + 0.15 }, { REPLY - 0.03, REPLY + 0.3 } }, leave = { { 0.7, 5.9, nil :: any, 5.9 } },
	body = { { 0, 0, 0.2, 0 }, { 0.8, 0, -0.95, 0 }, { BOO - 0.2, 0, -0.95, 0 }, { BOO, 0, -1.1, 0.2 }, { BOO + 0.16, 0, 0.9, -0.7 }, { SIT + 0.2, 0, 0.7, -0.6 }, { 4.0, 0, -0.3, -1.2 }, { REPLY, 0, -0.35, -1.3 }, { REPLY + 0.16, 0, 1.7, -0.2 }, { 5.4, 0, 0.5, -0.7 }, { 7, 0, 0.4, -0.7 } },
	turn = { { 0, 0 }, { BOO, -0.1 }, { BOO + 0.16, 0.3 }, { SIT + 0.2, 0.05 }, { 4.0, -0.15, 0, 0.2 }, { REPLY, -0.15, 0, 0.2 }, { REPLY + 0.16, 0.4 }, { 5.4, 0, 0, -0.15 }, { 7, 0, 0, 0.1 } },
	bones = { Head = { { 0, 0 }, { 0.8, -0.35 }, { BOO, -0.3 }, { BOO + 0.12, 0.3 }, { SIT + 0.3, 0, 0, 0.2 }, { 4.0, -0.15, 0, -0.3 }, { 4.5, -0.15, 0, 0.3 }, { REPLY + 0.12, 0.3 }, { 5.3, -0.1, 0, 0.2 }, { 7, -0.1, 0, -0.15 } } }, feet = {},
	man = {
		at = { { 0, -0.5, -0.03, -14.5 }, { 0.85, 0, -0.06, G }, { 1.9, 0, -0.06, G }, { 2.15, 0, -0.2, G - 0.55 }, { BOO, 0, -0.2, G - 0.55 }, { BOO + 0.14, 0, 0.6, G - 1.3 }, { SIT, 0, -1.6, G - 2.9, snap = true } :: any, { 7, 0, -1.6, G - 2.9 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.85, 0, pi - 0.45, 0 }, { 1.9, 0, pi - 0.45, 0 }, { 2.15, -0.12, pi - 1.15, 0.1 }, { BOO, -0.12, pi - 1.15, 0.1 }, { BOO + 0.14, 0.35, pi - 0.7, 0 }, { SIT, 0.15, pi - 0.65, 0 }, { 7, 0.08, pi - 0.75, 0 } },
		chest = { { 0, -0.05 }, { 1.9, -0.05 }, { 2.15, -0.15, 0.1 }, { BOO, -0.15, 0.1 }, { BOO + 0.14, 0.3 }, { SIT, -0.15 }, { 3.6, 0.05 }, { 4.0, -0.1 }, { REPLY - 0.05, -0.15 }, { REPLY + 0.1, 0.1 }, { 7, 0.05 } },
		nod = { { 0, 0 }, { 2.15, 0.05, 0, 0.25 }, { 2.5, 0.05, 0, 0.3 }, { BOO, 0, 0 }, { BOO + 0.14, 0.4 }, { SIT, -0.2 }, { 3.5, 0.15 }, { 4.0, -0.25 }, { 4.6, -0.25 }, { REPLY + 0.08, 0.2 }, { 5.3, 0.1, 0, 0.15 }, { 7, 0.1, 0, -0.1 } },
		gaze = { { 0, "Head", 0, 3.4, -1.4, hold = 1.8 }, { 2.2, "w", -10, 4.8, -12, hold = 0.5 }, { SIT, "Head", 0, 3.4, -1.4, hold = 4 } },
		R = doors,
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { KNOCK, "l", 0.7, -1.2, 0.1 }, { 2.15, "l", 0.45, -1.55, 0.15, hold = 0.55 }, { BOO + 0.12, "l", 1.3, 0.8, -0.1 }, { SIT + 0.05, "l", 0.75, -1.05, 0.5, hold = 0.35 }, { 3.98, "h", -0.25, 0.1, -0.7, hold = 0.67 }, { REPLY, "h", -0.95, 0.15, -0.55 }, { 7, "h", -0.95, 0.15, -0.55 } },
		seat = { { SIT - 0.08, 0 }, { SIT + 0.1, -1 }, { 9, -1 } }, air = { { BOO + 0.05, SIT, 0.3 } },
	},
	cam = {
		{ 0, -12.88, 5.49, -7.19, 0.05, 4.7, -4.92, 60.43 }, { 0.9, -10.03, 2.18, -1.75, -0.1, 4.7, -5.09, 56.25 }, { 1.65, -9.61, 3.58, -2.84, -1.21, 3.28, -2.94, 49.94 }, { 2.4, -8.6, 4.3, -8.11, -0.05, 3.69, -4.8, 49.78 }, { BOO + 0.2, -11.29, 4.25, -5.47, -0.26, 4.24, -3.01, 56.2 }, { 4.0, -9.61, 3.74, -6.11, 0.03, 3.75, -2.14, 61.53 }, { REPLY + 0.2, -11.08, 3.73, -8.66, 0.21, 3.92, -4.61, 59.69 }, { 5.9, -9, 4, -9, 0, 4, -4.4, 59.76 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		-- Створки: сложены перед мордой. Стук отдаётся дрожью, перед «бу» хихикает.
		local shut = ease((t - 0.35) / 0.4) * (1 - ease((t - BOO) / 0.12))
		local giggle = hill(t, 2.15, 2.3, BOO - 0.1, BOO)
		local knock = 0
		for i = 0, 2 do
			knock += hill(t, KNOCK + 0.24 * i, KNOCK + 0.02 + 0.24 * i, KNOCK + 0.03 + 0.24 * i, KNOCK + 0.13 + 0.24 * i)
		end
		kit.wings(v, -1.45 * shut + 0.08 * knock + 0.03 * giggle * sin(t * 36), 0, 0)
		v.add("WingFL2", 0, -1.25 * shut, 0) -- внахлёст, без спора плоскостей
		v.add("WingFR2", 0, 1.45 * shut, 0)
		v.body += V3(0, 0.04 * giggle * sin(t * 36), 0)
		local wide = hill(t, BOO, BOO + 0.12, 3.5, 3.9) + 0.8 * hill(t, REPLY, REPLY + 0.12, 5.1, 5.4)
		local free = 1 - shut
		v.body += V3(0, kit.flap(v, t * 13, free * (0.6 - 0.35 * wide)), 0)
		kit.wings(v, -0.3 * wide, 0, 0.25 * wide)
		kit.feel(v, 0.6 * shut - 0.5 * hill(t, 3.8, 4.1, REPLY, REPLY + 0.1) + 0.3 * wide, 0.2 * sin(t * 6))
	end,
	cues = {
		{ BOO, function(c: Cuddle.Scene) Fx.shake(0.2) kit.dust(c, Cuddle.on(c, "Head", V3(0, 3.4, -1.5)), 22, 18) Sound.play("bo_fly", 1, 0.55) end }, { BOO + 0.05, function() Sound.play("boing", 1.3, 0.35) end },
		{ SIT, function(c: Cuddle.Scene) Kit.snow(c, 0, G - 2.9, 12, 1.3, 11) Sound.play("snow_hit", 1, 0.5) end }, { 2.3, function() Sound.voice("moon_moth", "soft", nil, 0.25) end }, { 3.5, function() Sound.voice("moon_moth", "soft", nil, 0.3) end },
		{ REPLY, function(c: Cuddle.Scene) kit.dust(c, Cuddle.on(c, "Head", V3(0, 3.4, -1.5)), 12, 14) Sound.play("near", 2, 0.4) end }, { REPLY + 0.06, function() Sound.play("bo_fly", 1.6, 0.4) end }, { 5.3, function() Sound.voice("moon_moth", "soft", nil, 0.3) end },
	},
}
for i = 0, 2 do
	table.insert(WHO.cues, 1 + i, { KNOCK + 0.24 * i, function() Sound.play("step", 0.9, 0.5) end })
end
table.sort(WHO.cues, function(a: any, b: any) return a[1] < b[1] end)
return { DUST, WHO }
