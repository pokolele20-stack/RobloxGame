--!strict
-- Короткие встречи с морским коньком: нос-пылесос и нос-труба.
local Debris = game:GetService("Debris")
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)
local FULL: any = require(script.Parent.Seahorse)
local kit = FULL.kit

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local hill, ease = Cuddle.hill, Cuddle.ease
local OF: Cuddle.Species = FULL.of
local leg, wings, tail, ears, dust = kit.leg, kit.wings, kit.tail, kit.ears, kit.dust
local REST, TUCK = kit.REST, kit.TUCK
local WHITE, FROST = Color3.new(1, 1, 1), Color3.fromHex("DDEBFF")
local TIP = V3(0, 6.7, -3.8)
local NOSE, BROW = V3(-0.25, 6.9, -3.7), V3(-0.25, 7.5, -3.24)

-- Пылесос. Втянул носом сугроб, надулся и пошёл плеваться: влево, вправо, в прыжок. Последний заряд гость поймал лицом и стал снеговиком.
local DOWN, FULLY, AIM = 1.05, 1.95, 2.15
local SHOTS = { { 2.35, -1 }, { 2.8, 1 }, { 3.25, 0 } }
local LAST, SHAKE = 3.95, 4.7
local Z = -9.4
local neck: any = {
	Chest = { { 0, 0 }, { 0.7, 0.05 }, { DOWN, -0.4 }, { FULLY - 0.1, -0.4 }, { AIM, 0.12 }, { 3.7, 0.2 }, { LAST, -0.15 }, { 4.6, -0.05 }, { 5.1, -0.15 }, { 7, -0.15 } },
	Neck = { { 0, 0 }, { 0.7, 0.15 }, { DOWN, -0.84 }, { FULLY - 0.1, -0.84 }, { AIM, 0 }, { 3.7, 0.25 }, { LAST, -0.4 }, { 4.6, -0.1 }, { 5.1, -0.3 }, { 7, -0.3 } },
	Neck2 = { { 0, 0 }, { 0.7, 0 }, { DOWN, -0.46 }, { FULLY - 0.1, -0.46 }, { AIM, -0.9 }, { 3.7, -0.7 }, { LAST, -1.1 }, { 4.6, -0.6 }, { 5.1, -1.07 }, { 7, -1.07 } },
	Head = { { 0, 0 }, { 0.7, -0.1 }, { DOWN, 1.25 }, { FULLY - 0.1, 1.25 }, { AIM, 0.95 }, { 3.7, 0.7 }, { LAST, 1.25 }, { 4.6, 0.6 }, { 5.1, 1.15, 0, 0.12 }, { 5.5, 1.15, 0, -0.12 }, { 7, 1.15 } },
}
leg(neck, "L", { { 0, REST }, { DOWN, REST }, { AIM, TUCK }, { LAST, TUCK }, { 4.6, REST }, { 7, REST } })
leg(neck, "R", { { 0, REST }, { DOWN, REST }, { AIM + 0.05, TUCK }, { LAST + 0.05, TUCK }, { 4.6, REST }, { 7, REST } })
for _, s in SHOTS do -- отдача на каждый плевок
	local t, side = s[1], s[2]
	table.insert(neck.Head, 6, { t, 1.1, -0.3 * side })
end
table.sort(neck.Head, function(a: any, b: any) return a[1] < b[1] end)
local NOZZLE: Cuddle.Way = {
	id = "candy_hippocampus", long = 6.3, come = 0.7, of = OF, spot = V3(-0.5, -17.5, 0), quick = { { 2.3, 3.6 }, { LAST - 0.02, LAST + 0.35 } }, leave = { { 0.7, 6.3, nil :: any, 6.3 } }, show = { 5, 7 },
	body = { { 0, 0, 0.3, 0 }, { 0.7, 0, 0.6, 0.2 }, { DOWN, 0, 0.4, -0.3 }, { FULLY - 0.1, 0, 0.4, -0.3 }, { AIM, 0, 0.75, 0.2 }, { 3.7, 0, 0.9, 0.5 }, { LAST, 0, 0.3, -0.7 }, { 4.5, 0, 0.3, 0 }, { 5.1, 0, -0.1, -1.45 }, { 7, 0, -0.1, -1.45 } },
	turn = { { 0, 0 }, { 0.7, 0.08 }, { DOWN, -0.45 }, { FULLY - 0.1, -0.45 }, { AIM, 0.05 }, { 3.7, 0.15 }, { LAST, -0.15 }, { 4.5, 0 }, { 5.1, -0.1 }, { 7, -0.1 } },
	bones = neck, feet = {},
	man = {
		at = { { 0, -0.5, -0.03, -17.5 }, { 0.85, 0, -0.06, Z }, { 1.3, 0, -0.12, Z + 0.2 }, { 1.9, 0, -0.06, Z }, { 2.25, 0, -0.4, Z }, { 2.4, 0.9, 0.7, Z }, { 2.55, 1.7, -0.35, Z }, { 2.7, 1.7, -0.4, Z }, { 2.88, 0, 0.8, Z }, { 3.03, -1.5, -0.35, Z }, { 3.12, -1.5, -0.55, Z }, { 3.3, -1.0, 1.5, Z }, { 3.5, -0.4, -0.4, Z }, { 3.75, -0.4, -0.06, Z }, { LAST + 0.05, -0.4, -0.06, Z }, { LAST + 0.18, -0.4, -0.15, Z - 0.5 }, { SHAKE, -0.4, -0.06, Z - 0.4 }, { 5.15, -0.9, -0.06, Z + 0.4 }, { 7, -1.1, -0.06, Z + 0.4 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.85, 0, pi - 0.35, 0 }, { 1.3, -0.12, pi - 0.35, 0 }, { 1.9, 0.05, pi - 0.35, 0 }, { 2.4, 0, pi - 0.3, -0.25 }, { 2.6, 0, pi - 0.3, 0.05 }, { 2.88, 0, pi - 0.3, 0.25 }, { 3.05, 0, pi - 0.4, -0.05 }, { 3.3, 0, pi - 0.4, 0 }, { 3.7, 0.08, pi - 0.7, 0 }, { LAST, 0.02, pi - 0.5, 0 }, { LAST + 0.18, 0.2, pi - 0.45, 0 }, { SHAKE, 0, pi - 0.55, 0 }, { 5.2, 0, pi - 0.8, 0 }, { 5.45, 0, 2.05, 0 }, { 7, 0, 2, 0.05 } },
		chest = { { 0, -0.05 }, { 1.3, -0.25 }, { 1.95, 0.12 }, { 2.25, -0.2 }, { 2.4, 0.15, 0.2 }, { 2.65, -0.25 }, { 2.88, 0.15, -0.2 }, { 3.1, -0.35 }, { 3.3, 0.2 }, { 3.5, -0.25 }, { 3.75, 0.1 }, { LAST, 0.1 }, { LAST + 0.18, 0.2 }, { SHAKE, -0.1 }, { 5.1, 0.05 }, { 7, 0.05 } },
		nod = { { 0, 0.1 }, { 1.3, -0.2 }, { 1.95, 0.3 }, { 2.6, 0.1 }, { 3.1, 0 }, { 3.5, 0.1 }, { 3.75, 0.2, 0, 0.12 }, { LAST + 0.12, 0.45 }, { SHAKE, 0 }, { 5.2, 0.15, 0, 0.12 }, { 7, 0.15, 0, -0.05 } },
		gaze = { { 0, "Head", 0, 7.4, -3, hold = 3.4 }, { 3.65, "w", -9, 4.6, -14, hold = 0.2 }, { LAST, "Head", 0, 7.2, -3, hold = 0.8 }, { 5.2, "Head", 0, 7.4, -3, hold = 0.2 }, { 5.6, "w", -9, 4.6, -13, hold = 2 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 1.3, "r", 0.4, -1.4, -0.7 }, { 2.2, "r", 0.7, -0.7, -0.5 }, { 2.4, "r", 1.3, 0.8, -0.1 }, { 2.62, "r", 0.8, -0.6, -0.4 }, { 2.88, "r", 1.3, 0.8, -0.1 }, { 3.1, "r", 0.7, -1.0, -0.2 }, { 3.3, "r", 0.7, 1.4, -0.2 }, { 3.55, "r", 0.6, -0.9, -0.4 }, { 3.75, "r", 0.75, 1.3, -0.2 }, { LAST - 0.05, "r", 0.75, 1.3, -0.2 }, { LAST + 0.14, "r", 1.4, 0.3, 0.1, hold = 0.5 },
			{ 5.0, "r", 0.7, -0.9, -0.4 }, { 5.3, "r", 0.7, -0.8, -0.3 }, { 5.55, "r", 0.85, 1.1, -0.2 }, { 7, "r", 0.95, 1.15, -0.1 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 1.3, "l", 0.4, -1.4, -0.7 }, { 2.2, "l", 0.7, -0.7, -0.5 }, { 2.4, "l", 1.3, 0.8, -0.1 }, { 2.62, "l", 0.8, -0.6, -0.4 }, { 2.88, "l", 1.3, 0.8, -0.1 }, { 3.1, "l", 0.7, -1.0, -0.2 }, { 3.3, "l", 0.7, 1.4, -0.2 }, { 3.55, "l", 0.6, -0.9, -0.4 }, { 3.78, "l", 0.75, 1.3, -0.2 }, { LAST - 0.05, "l", 0.75, 1.3, -0.2 }, { LAST + 0.14, "l", 1.4, 0.3, 0.1, hold = 0.5 }, { 5.0, "l", 0.5, 0.2, -1.1 }, { 5.2, "Head", NOSE.X, NOSE.Y, NOSE.Z, n = V3(-0.3, 0.3, -1), up = 0.05 }, { 5.4, "Head", BROW.X, BROW.Y, BROW.Z, n = V3(-0.3, 0.5, -1), up = 0.05 }, { 5.6, "Head", NOSE.X, NOSE.Y, NOSE.Z, n = V3(-0.3, 0.3, -1), up = 0.05 }, { 7, "Head", BROW.X, BROW.Y, BROW.Z, n = V3(-0.3, 0.5, -1), up = 0.05 },
		},
		air = { { 2.28, 2.54, 0 }, { 2.73, 3.02, 0 }, { 3.14, 3.48, 0 } },
	},
	cam = {
		{ 0, -15.6, 6.27, -10.94, 1.26, 5.78, -5.29, 62 }, { DOWN, -12.34, 3.03, -4.46, 0.21, 4.28, -5.48, 60.25 }, { AIM, -12.81, 5.46, -6.58, -0.66, 4.47, -4.77, 54.68 }, { 3.3, -13.18, 7.57, -4.83, -2.34, 5.41, -4.21, 52.74 }, { LAST + 0.2, -11.33, 5.11, -6.24, -1.45, 4.56, -4.98, 55.47 }, { 4.97, -10.63, 5.9, -6.68, -0.58, 4.67, -5.84, 55.65 }, { 5.8, -10, 5, -13, 0, 4.7, -7.4, 50.65 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local suck = hill(t, DOWN, DOWN + 0.15, FULLY - 0.2, FULLY - 0.1)
		local swell = hill(t, FULLY - 0.1, AIM, LAST - 0.02, LAST + 0.05)
		v.body += V3(0.04 * suck * sin(t * 40), 0.1 * sin(t * 2.3) * (1 - suck) + 0.05 * swell * sin(t * 18), 0)
		v.add("Neck2", 0.06 * suck * sin(t * 24), 0.1 * suck * sin(t * 5), 0)
		v.add("Neck", 0.05 * suck * sin(t * 24 - 1), 0.12 * suck * sin(t * 5 + 0.5), 0)
		wings(v, 0.12 * sin(t * 6.5) + 0.35 * swell + 0.1 * suck * sin(t * 30), 0)
		tail(v, t, 0.1 + 0.12 * swell, 3.2 + 3 * swell, 0.7 * swell)
		ears(v, 0.12 * sin(t * 3.1) - 0.45 * suck, 0)
		if suck > 0.3 and (c.mark.s or 0) < t then -- снег летит в нос со всех сторон
			c.mark.s = t + 0.03
			local a, at = t * 23, Cuddle.on(c, "Head", TIP)
			local from = (c.base * CF(1.9 * cos(a), 0.3, -5.6 + 1.9 * sin(a))).Position
			Fx.burst(CFrame.lookAt(from, at) * CFrame.Angles(-pi / 2, 0, 0), 1, { color = WHITE, color2 = FROST, size = 0.8, life = 0.3, speed = (at - from).Magnitude / 0.3, spread = 3, smoke = true, gravity = 0 })
		end
		-- Снеговик трясётся и сбрасывает снег.
		local shake = hill(t, 4.4, 4.5, SHAKE, SHAKE + 0.15)
		v.man.turn += V3(0, 0.3 * shake * sin(t * 34), 0)
		v.man.nod += V3(0, 0, 0.25 * shake * sin(t * 34 + 1))
	end,
	after = function(c: Cuddle.Scene, _: any, t: number)
		if not c.man or t < LAST + 0.06 then
			return
		end
		local snow = c.mark.snow
		if not snow then
			snow = {}
			for i, r in { { "chest", 0, -0.1, -0.15, 2.5, 2.2 }, { "head", 0, 0.1, -0.1, 1.75, 1.6 }, { "head", 0, 1.0, 0, 1.05, 0.9 }, { "chest", 0, -1.5, -0.1, 2.9, 1.7 } } :: { any } do
				local p = Make.part(V3(r[5], r[6], r[5]), c.base, if i % 2 == 0 then WHITE else FROST, Rig.root, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
				Debris:AddItem(p, 3)
				snow[i] = { p, r }
			end
			c.mark.snow = snow
		end
		for i, s in snow do
			local r = s[2]
			-- Лицо открывается первым: ком с головы съезжает вниз.
			local off = if i == 2 then ease((t - 4.3) / 0.12) else ease((t - SHAKE) / 0.1)
			local k = ease((t - LAST - 0.06) / 0.08)
			s[1].CFrame = (c.man :: any)[r[1]] * CF(r[2], r[3], r[4])
			s[1].Size = V3(r[5], r[6], r[5]) * (0.5 + 0.5 * k)
			s[1].Transparency = if off > 0.5 then 1 else 0
		end
	end,
	cues = {
		{ DOWN, function() Sound.voice("candy_hippocampus", "puff", nil, 0.45) end }, { DOWN + 0.45, function() Sound.voice("candy_hippocampus", "puff", nil, 0.45) end }, { AIM, function() Sound.play("boing", 0.7, 0.35) end },
		{ LAST, function(c: Cuddle.Scene) Kit.puff(c, "Head", TIP, V3(-0.4, 4.2, Z), 22, 1.6, 34, 8) Sound.play("snow_throw", 0.7, 0.55) end }, { LAST + 0.09, function(c: Cuddle.Scene) Fx.shake(0.3) Kit.snow(c, -0.4, Z, 16, 1.5, 12) Sound.play("snow_hit", 0.8, 0.6) end },
		{ 4.32, function(c: Cuddle.Scene) if c.man then Fx.burst(c.man.head, 10, { color = WHITE, color2 = FROST, size = 0.9, life = 0.6, speed = 7, smoke = true, gravity = 20, spread = 120 }) end end },
		{ SHAKE, function(c: Cuddle.Scene) if c.man then Fx.burst(c.man.chest, 26, { color = WHITE, color2 = FROST, size = 1.3, life = 0.8, speed = 14, smoke = true, gravity = 20, spread = 180 }) end Sound.play("snow_shake", 1.1, 0.5) end }, { 5.2, function() Sound.voice("candy_hippocampus", "soft", nil, 0.35) end },
	},
}
for i, s in SHOTS do
	table.insert(NOZZLE.cues, 3 + i, { s[1], function(c: Cuddle.Scene)
		Kit.puff(c, "Head", TIP, V3(-1.5 * s[2], if s[2] == 0 then 0.6 else 2.4, Z - 1), 14, 1.2, 30, 7)
		Kit.snow(c, -1.5 * s[2], Z - 1, 5, 1, 8)
		Sound.play("snow_throw", 1.1 + 0.15 * i, 0.45)
	end })
end

-- Труба. Гость машет руками, как дирижёр, конёк играет носом: ноты летят кольцами, на последней оба тянутся вверх и раскланиваются.
local NOTES = { { 1.45, 1.0 }, { 1.8, 1.25 }, { 2.15, 1.5 }, { 2.5, 1.25 }, { 2.85, 1.7 }, { 3.2, 2.0 } }
local LONG, CUT, BOW = 3.65, 4.6, 5.0
local S = -9.2
local horn: any = {
	Chest = { { 0, 0 }, { 1.1, 0.05 }, { LONG - 0.15, -0.1 }, { LONG + 0.15, 0.12 }, { CUT, 0.15 }, { BOW, -0.35 }, { BOW + 0.45, -0.35 }, { 7, -0.2 } },
	Neck = { { 0, 0 }, { 1.1, 0 }, { LONG - 0.15, -0.35 }, { LONG + 0.2, 0.05 }, { CUT, 0.1 }, { BOW, -0.85 }, { BOW + 0.45, -0.85 }, { 7, -0.5 } },
	Neck2 = { { 0, 0 }, { 1.1, -0.6 }, { LONG - 0.15, -0.8 }, { LONG + 0.2, -0.3 }, { CUT, -0.3 }, { BOW, 0 }, { 7, 0 } },
	Head = { { 0, 0 }, { 1.1, 0.9 }, { LONG - 0.15, 0.7 }, { LONG + 0.2, 0.85 }, { CUT, 0.9 }, { BOW, 0.4 }, { 7, 0.4 } },
}
leg(horn, "L", { { 0, REST }, { 1.1, TUCK }, { LONG, TUCK }, { LONG + 0.25, kit.SIDE }, { CUT, kit.SIDE }, { BOW, REST }, { 7, REST } })
leg(horn, "R", { { 0, REST }, { 1.15, TUCK }, { LONG, TUCK }, { LONG + 0.25, kit.AWAY }, { CUT, kit.AWAY }, { BOW, TUCK }, { 7, TUCK } })
local right: { any } = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 1.0, "r", 0.35, 0.2, -1.2 }, { 1.2, "r", 0.35, 0.2, -1.2 } }
local left: { any } = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 1.0, "l", 0.35, 0.2, -1.2 }, { 1.2, "l", 0.35, 0.2, -1.2 } }
for i, n in NOTES do
	for _, h in { { right, "r" }, { left, "l" } } :: { any } do
		table.insert(h[1], { n[1] - 0.16, h[2], if i % 2 == 0 then 0.3 else 0.9, 1.15, -0.75 })
		table.insert(h[1], { n[1], h[2], if i % 2 == 0 then 1.15 else 0.25, -0.45, -1.1 })
	end
end
for _, h in { { right, "r" }, { left, "l" } } :: { any } do
	for _, k in { { LONG - 0.12, 0.5, -1.1, -0.7 }, { LONG + 0.2, 1.0, 1.25, -0.4 }, { CUT - 0.25, 1.05, 1.3, -0.3 }, { CUT, 0.2, 0.9, -0.9 }, { CUT + 0.12, 1.4, 0.1, -0.5 }, { BOW, 1.3, -0.6, 0.3 }, { BOW + 0.45, 1.3, -0.6, 0.3 }, { 7, 0.8, -1.1, 0.1 } } do
		table.insert(h[1], { k[1], h[2], k[2], k[3], k[4] })
	end
end
local BRASS: Cuddle.Way = {
	id = "candy_hippocampus", long = 5.9, come = 0.7, of = OF, spot = V3(-0.5, -17.5, 0), quick = { { LONG - 0.05, LONG + 0.25 }, { CUT - 0.03, CUT + 0.15 } }, leave = { { 0.7, 5.9, nil :: any, 5.9 } }, show = { 5.5, 7 },
	body = { { 0, 0, 0.3, 0 }, { 1, 0, 0.4, 0 }, { LONG - 0.15, 0, -0.1, 0.1 }, { LONG + 0.25, 0, 1.1, 0 }, { CUT, 0, 1.2, 0 }, { BOW, 0, 0.1, 0 }, { 7, 0, 0.2, 0 } },
	turn = { { 0, 0 }, { 1, 0.05 }, { LONG - 0.15, -0.1 }, { LONG + 0.25, 0.15 }, { CUT, 0.15 }, { BOW, -0.12 }, { 7, -0.1 } },
	bones = horn, feet = {},
	man = {
		at = { { 0, -0.5, -0.03, -17.5 }, { 0.85, 0, -0.06, S }, { LONG - 0.12, 0, -0.35, S }, { LONG + 0.2, 0, 0.02, S }, { CUT, 0, 0.02, S }, { BOW, 0, -0.1, S }, { 7, 0, -0.06, S } },
		turn = { { 0, -0.13, pi, 0 }, { 0.85, 0, pi - 0.5, 0 }, { LONG - 0.12, -0.12, pi - 0.5, 0 }, { LONG + 0.2, 0.12, pi - 0.55, 0 }, { CUT, 0.15, pi - 0.6, 0 }, { BOW, -0.4, pi - 0.95, 0 }, { BOW + 0.4, -0.4, pi - 0.95, 0 }, { 5.75, 0, pi - 0.95, 0 }, { 7, 0, pi - 0.95, 0 } },
		chest = { { 0, -0.05 }, { 1.1, 0.05 }, { LONG - 0.12, -0.3 }, { LONG + 0.2, 0.2 }, { CUT, 0.2 }, { BOW, -0.45 }, { BOW + 0.4, -0.45 }, { 5.75, 0 }, { 7, 0 } },
		nod = { { 0, 0.1 }, { 1.1, 0.1 }, { LONG - 0.12, -0.1 }, { LONG + 0.2, 0.4 }, { CUT, 0.4 }, { BOW, -0.3 }, { BOW + 0.4, -0.3 }, { 5.75, 0.15 }, { 7, 0.15 } },
		gaze = { { 0, "Head", 0, 7.4, -3, hold = 2.0 }, { 2.3, "w", -10, 5, -13, hold = 0.35 }, { 2.95, "Head", 0, 7.4, -3, hold = 1.7 } },
		R = right, L = left,
	},
	cam = {
		{ 0, -14.12, 8.09, -13.82, 3.94, 4.8, -5.93, 62 }, { 1.2, -13.36, 7.65, -6.29, -0.52, 5.05, -5.7, 57.92 }, { 2.42, -12.44, 6.49, -7.29, -2.64, 4.36, -5.63, 53.89 }, { LONG, -12.41, 5.35, -1.75, 0.18, 4.78, -3.7, 56.09 }, { LONG + 0.4, -13.25, 6.04, -4.46, -0.73, 5.87, -4.83, 57.61 }, { BOW, -11.26, 5.14, -5.95, -0.34, 4.67, -5.36, 54.33 }, { 5.9, -11.3, 3.3, -9.91, 0.43, 4.63, -6.43, 56.83 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local play = hill(t, 1.15, 1.4, LONG - 0.2, LONG)
		local long = hill(t, LONG, LONG + 0.2, CUT - 0.05, CUT + 0.05)
		local beat = (t - NOTES[1][1]) * 2 * pi / 0.35
		-- Качаются в такт, конёк на полдоли позже палочки.
		local sway = play * sin(beat * 0.5)
		v.turn += V3(0, 0, 0.12 * sway)
		v.add("Neck", 0.08 * play * cos(beat), 0, 0.12 * play * sin(beat * 0.5 - 0.5))
		v.add("Head", 0.1 * play * cos(beat) + 0.03 * long * sin(t * 40), 0, 0.12 * play * sin(beat * 0.5 - 0.9))
		v.body += V3(0.25 * sway, 0.1 * sin(t * 2.3) + 0.12 * play * abs(cos(beat * 0.5)), 0)
		v.man.at += V3(0, 0.06 * play * cos(beat), 0)
		v.man.nod += V3(0.1 * play * cos(beat), 0, 0.12 * play * sin(beat * 0.5))
		v.man.chest += V3(0, 0.12 * sway, 0)
		v.hands.R, v.hands.L = V3(0, 0.05 * long * sin(t * 26), 0), V3(0, 0.05 * long * sin(t * 26 + 1), 0)
		wings(v, 0.12 * sin(t * 6.5) + 0.7 * long + 0.1 * long * sin(t * 26) + 0.15 * play * sin(beat * 0.5), 0)
		tail(v, t, 0.1 + 0.14 * play, 3.2 + 5.8 * play, 0.8 * long)
		ears(v, 0.12 * sin(t * 3.1), 0.3 * long)
		if long > 0.4 and (c.mark.s or 0) < t then
			c.mark.s = t + 0.05
			dust(c, Cuddle.on(c, "Head", TIP), 1, 9)
		end
	end,
	after = function(c: Cuddle.Scene, _: any, t: number)
		-- Кольца из носа: по одному на ноту, растут и тают.
		local rings: any = c.mark.rings or {}
		c.mark.rings = rings
		for i = 1, #NOTES + 3 do
			local born = if i <= #NOTES then NOTES[i][1] else LONG + 0.25 * (i - #NOTES - 1)
			local u = (t - born) / 0.8
			local r: any = rings[i]
			if u >= 0 and u < 1 then
				if not r then
					r = { from = CFrame.lookAt(Cuddle.on(c, "Head", TIP), Cuddle.on(c, "Head", TIP + V3(0, -0.5, -1.3))), parts = {} }
					for j = 1, 10 do
						local p = Make.part(V3(0.2, 0.2, 0.2), c.base, if i % 2 == 0 then kit.PINK else kit.MINT, Rig.root, Enum.Material.Neon)
						Debris:AddItem(p, 1.4)
						r.parts[j] = p
					end
					rings[i] = r
				end
				local size = (0.35 + 1.5 * ease(u)) * (if i > #NOTES then 1.5 else 1)
				for j, p in r.parts do
					local a = j * 2 * pi / 10
					p.Size = V3(2 * size * math.tan(pi / 10) + 0.03, 0.2 * (1 - 0.5 * u), 0.2 * (1 - 0.5 * u))
					p.CFrame = r.from * CF(0, 0, -0.3 - 4.5 * u) * CFrame.Angles(0, 0, a) * CF(0, size, 0)
					p.Transparency = 0.1 + 0.9 * u * u
				end
			elseif r then
				for _, p in r.parts do
					p:Destroy()
				end
				r.parts = {}
			end
		end
	end,
	cues = {
		{ 1.0, function() Sound.play("click", 1.8, 0.35) end }, { 1.15, function() Sound.play("click", 1.8, 0.35) end },
		{ LONG, function(c: Cuddle.Scene) dust(c, Cuddle.on(c, "Head", TIP), 14, 12) Sound.voice("candy_hippocampus", "soft", nil, 0.6) Sound.play("near", 1.5, 0.4) end }, { CUT, function() Sound.play("near", 2.4, 0.4) end }, { BOW + 0.1, function() Sound.voice("candy_hippocampus", "soft", nil, 0.3) end },
	},
}
for i, n in NOTES do
	table.insert(BRASS.cues, 2 + i, { n[1], function() Sound.voice("candy_hippocampus", "soft", nil, 0.45) end })
end
return { NOZZLE, BRASS }
