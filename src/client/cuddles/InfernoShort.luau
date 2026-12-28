--!strict
-- Короткие встречи с драконом инферно: дымный обруч и щекотка под коленом.
local Debris = game:GetService("Debris")

local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)
local full: any = require(script.Parent.Inferno)
local kit = full.kit

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, abs, max = math.sin, math.cos, math.pi, math.abs, math.max
local hill, ease = Cuddle.hill, Cuddle.ease
local OF: Cuddle.Species, NAMES, TALL, LOOM, HUFF, NOSE = full.of, kit.NAMES, kit.TALL, kit.LOOM, kit.HUFF, kit.NOSE
local function legs(): any
	return { LegBL = { { 0, "s", 0, 0, 0 } }, LegBR = { { 0, "s", 0, 0, 0 } } }
end

-- Обруч. Выдул кольцо дыма, оно село на гостя, и гость закрутил его на поясе. Дракон крутит бёдрами вместе с ним.
local BLOW, ON, POP = 1.35, 2.15, 4.75
local Z, N = -8.8, 16
local HOOP: Cuddle.Way = {
	id = "inferno_dragon", long = 6, come = 0.7, of = OF, spot = V3(-0.5, -16, 0), quick = { { ON - 0.15, ON + 0.2 }, { POP - 0.05, POP + 0.2 } }, leave = { { 0.7, 6, nil :: any, 6 } },
	feet = legs(),
	body = { { 0, 0, 0, 0 }, { 0.8, 0, 0.3, 0.4 }, { BLOW - 0.1, 0, 0.35, 0.5 }, { BLOW + 0.1, 0, -0.25, -0.5 }, { 2.1, 0, -0.2, -0.3 }, { 2.6, 0, 0.1, 0 }, { POP, 0, 0.1, 0 }, { POP + 0.2, 0, 0.3, 0.2 }, { 5.3, 0, -0.2, 0 }, { 7, 0, -0.2, 0 } },
	turn = { { 0, 0 }, { 0.8, 0.1 }, { BLOW - 0.1, 0.12 }, { BLOW + 0.1, -0.1 }, { 2.1, -0.06 }, { 2.6, 0.02 }, { 5, 0.05 }, { 5.4, 0 }, { 7, 0 } },
	bones = Kit.chain(NAMES, 0.05, {
		{ 0, LOOM }, { 0.85, HUFF }, { BLOW - 0.12, HUFF, V3(0.1, 0, 0) }, { BLOW + 0.08, { -0.45, -0.35, -0.1, 0.5 } }, { 2.0, { -0.45, -0.35, -0.1, 0.45 } }, { 2.5, LOOM, V3(-0.1, 0, 0.25) }, { 2.9, LOOM, V3(-0.1, 0, 0) }, { POP, LOOM, V3(-0.05, 0, 0) }, { POP + 0.18, HUFF, V3(0.15, 0, 0) }, { 5.3, { -0.6, -0.25, 0.05, 0.55 }, V3(0, 0, 0.15) }, { 5.7, { -0.6, -0.25, 0.05, 0.55 }, V3(0, 0, -0.12) }, { 7, { -0.6, -0.25, 0.05, 0.55 } },
	}),
	man = {
		at = { { 0, -0.5, -0.03, -16 }, { 0.8, 0, -0.06, Z }, { BLOW, 0, -0.06, Z }, { ON - 0.15, 0, -0.1, Z - 0.1 }, { ON + 0.05, 0, -0.35, Z - 0.1 }, { 2.4, 0, -0.1, Z }, { POP, 0, -0.1, Z }, { POP + 0.1, 0, -0.45, Z }, { 5.1, 0, -0.02, Z }, { 7, 0, -0.02, Z } },
		turn = { { 0, -0.13, pi, 0 }, { 0.8, 0.05, pi - 0.3, 0 }, { BLOW + 0.2, 0.12, pi - 0.45, 0 }, { ON + 0.05, 0, pi - 0.6, 0 }, { 2.5, 0, pi - 0.75, 0 }, { 6, 0, pi - 0.8, 0 }, { 7, 0, pi - 0.8, 0 } },
		chest = { { 0, -0.05 }, { 0.9, 0.1 }, { ON - 0.1, 0.12 }, { ON + 0.05, -0.2 }, { 2.5, 0.05 }, { 7, 0.05 } },
		nod = { { 0, 0.25 }, { 0.9, 0.35 }, { ON - 0.1, 0.35 }, { ON + 0.08, -0.35 }, { 2.35, -0.3 }, { 2.7, 0.15 }, { 4.6, 0.2 }, { POP + 0.1, -0.3 }, { 5.1, 0.35 }, { 7, 0.3 } },
		gaze = { { 0, "Head", 0, 17, -6, hold = 1.9 }, { 2.7, "w", -11, 5, -16, hold = 0.7 }, { 3.7, "Head", 0, 17, -6, hold = 0.5 }, { 4.35, "w", -11, 5, -16, hold = 0.3 }, { 5.1, "Head", 0, 17, -6, hold = 2 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { BLOW + 0.2, "r", 0.7, 0.3, -0.8 }, { ON - 0.1, "r", 0.8, 0.9, -0.5 }, { ON + 0.1, "r", 1.2, 0.8, 0 }, { 2.6, "r", 1.5, -0.1, 0.35, hold = 2.1 }, { POP + 0.15, "r", 0.5, -0.9, -0.7 }, { 5.15, "r", 0.7, 0.7, -0.8 }, { 7, "r", 0.7, 0.7, -0.8 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { BLOW + 0.25, "l", 0.7, 0.2, -0.8 }, { ON - 0.1, "l", 0.8, 0.8, -0.5 }, { ON + 0.1, "l", 1.2, 0.9, 0 }, { 2.6, "l", 1.35, 0.7, -0.1, hold = 2.1 }, { POP + 0.15, "l", 0.5, -1, -0.7 }, { 5.18, "l", 0.7, 0.6, -0.8 }, { 7, "l", 0.7, 0.6, -0.8 } },
	},
	cam = {
		{ 0, -15.88, 5.93, -13.48, -0.24, 6.04, -4.36, 62 }, { 0.9, -13.01, 8.26, -7.94, -0.04, 6.53, -4.71, 61.09 }, { BLOW + 0.2, -11.56, 7.66, -7.49, -0.94, 6.24, -5.77, 61.7 }, { 2.4, -10.42, 8.91, -13.1, -1.7, 5.28, -5.51, 54.65 }, { 3.5, -10.69, 5.11, -13.57, 0.03, 5.1, -5.86, 61.04 }, { 4.6, -10.6, 3.8, -16.8, 0, 5.3, -5.8, 56 }, { 5.3, -10.75, 3.88, -16.73, 0, 5.38, -5.72, 56 }, { 6, -11, 4, -16.6, 0, 5.5, -5.6, 56 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		v.add("Jaw", -0.35 * hill(t, 0.6, 0.85, BLOW + 0.35, BLOW + 0.5) - 0.3 * hill(t, 5.0, 5.1, 5.7, 6) * abs(sin(t * 10)), 0, 0)
		v.add("Tail", 0.03 * sin(t * 1.7), 0.1 * sin(t * 1.4), 0)
		-- Крутят вдвоём: гость тазом, дракон всей тушей и хвостом.
		local spin = hill(t, 2.35, 2.6, POP - 0.15, POP)
		local a = t * 7.5
		v.man.at += V3(0.24 * spin * cos(a), 0, 0.2 * spin * sin(a))
		v.man.turn += V3(0.07 * spin * sin(a), 0, -0.09 * spin * cos(a))
		local late = hill(t, 2.9, 3.2, POP - 0.1, POP + 0.1)
		v.body += V3(0.45 * late * cos(a - 0.5), 0.12 * late * abs(sin(a)), 0.25 * late * sin(a - 0.5))
		v.turn += V3(0, 0, -0.07 * late * cos(a - 0.5))
		for i, name in { "Chest", "Neck", "Neck2" } do
			v.add(name, 0, 0, 0.08 * late * cos(a - 0.5 - 0.5 * i))
		end
		v.add("Tail2", 0, 0.35 * late * sin(a - 1), 0)
		v.add("Tail3", 0, 0.35 * late * sin(a - 1.6), 0)
	end,
	after = function(c: Cuddle.Scene, _: any, t: number)
		-- Кольцо: летит из пасти, растёт, садится на пояс, ходит обручем и лопается искрами.
		local ring = c.mark.ring
		if not ring and t > BLOW and t < POP then
			ring = {}
			for i = 1, N do
				-- Клуб дыма: невидимая точка, из неё мягкие облачка, они и сливаются в кольцо.
				local dot = Make.part(Vector3.one * 0.05, c.base * CF(0, -4, 0), Color3.new(1, 1, 1), Rig.root)
				dot.Transparency = 1
				local smoke = Make.emitter(dot, { color = Color3.fromHex(if i % 4 == 0 then "FFB27A" else "D9D3DE"), color2 = Color3.fromHex("8F8896"), size = 0.75, life = 0.5, speed = 0.35, rate = 16, smoke = true, spread = 180 })
				smoke.LockedToPart = true
				ring[i] = dot
				Debris:AddItem(dot, 10)
			end
			c.mark.ring, c.mark.from = ring, c.base:PointToObjectSpace(Cuddle.on(c, "Head", NOSE))
		end
		if not ring then
			return
		end
		local man: any = c.man
		local waist = if man then c.base:PointToObjectSpace(man.pelvis.Position) + V3(0, 0.55, 0) else V3(0, 2.6, Z)
		local fly = ease((t - BLOW) / (ON - 0.25 - BLOW))
		local drop = ease((t - ON + 0.25) / 0.28)
		local over = waist + V3(0, 3.5, -0.5)
		local at = (c.mark.from :: Vector3):Lerp(over, fly):Lerp(waist, drop)
		local a = t * 7.5 - 0.6
		local spin = hill(t, 2.35, 2.6, POP, POP + 0.1)
		local size, r = 0.35 + 0.65 * fly, 0.5 + 1.35 * fly
		local tilt = CFrame.Angles(0.5 * pi * (1 - fly) + 0.16 * spin * sin(a), 0, -0.16 * spin * cos(a))
		local gone = ease((t - POP) / 0.1)
		at += V3(0.5 * spin * cos(a), 0.12 * spin * sin(a * 0.5), 0.5 * spin * sin(a))
		for i, ball in ring do
			local w = i / N * 2 * pi + t * 4
			local wide = r + 0.12 * sin(w * 3 + t * 5) * size + 1.6 * gone
			ball.CFrame = c.base * CF(at) * tilt * CF(wide * cos(w), 0, wide * sin(w))
			if gone > 0.2 then
				(ball:FindFirstChildOfClass("ParticleEmitter") :: ParticleEmitter).Enabled = false -- тает
			end
		end
	end,
	cues = {
		{ 0.6, function() Sound.voice("inferno_dragon", "puff", nil, 0.4) end }, { BLOW, function(c: Cuddle.Scene) kit.puff(c, NOSE, 4, 0.8) Sound.play("steam", 1.2, 0.35) end }, { ON, function(c: Cuddle.Scene) Kit.snow(c, 0, Z, 5, 0.9, 7) Sound.play("boing", 1.1, 0.35) end },
		{ 2.7, function() Sound.play("near", 1.2, 0.25) end }, { 3.55, function() Sound.play("near", 1.3, 0.25) end }, { 4.3, function() Sound.play("near", 1.4, 0.25) end },
		{ POP, function(c: Cuddle.Scene)
			local at = if c.man then (c.man :: any).pelvis.Position else c.base * V3(0, 3, Z)
			Fx.burst(CF(at), 16, { color = kit.HOT, color2 = kit.COAL, size = 0.6, life = 0.6, speed = 10, gravity = 10, spread = 180, glow = 1 })
			Fx.burst(CF(at), 8, { color = Color3.fromHex("A9A2AE"), size = 1.3, life = 0.8, speed = 5, gravity = -3, spread = 180 })
			Sound.voice("inferno_dragon", "soft", nil, 0.3)
		end }, { 5.0, function(c: Cuddle.Scene) kit.puff(c, NOSE, 3, 0.8) Sound.voice("inferno_dragon", "call", nil, 0.3) end },
	},
}
kit.wings(HOOP.bones, { { 0, kit.OPEN }, { 0.85, kit.WIDE }, { BLOW, kit.WIDE }, { 2.0, kit.OPEN }, { 2.7, kit.FOLD }, { POP, kit.FOLD }, { POP + 0.2, kit.WIDE }, { 5.4, kit.OPEN }, { 7, kit.OPEN } })

-- Щекотка. Нашёл место на животе, дракон хохочет дымом, топает и садится. Земля подбрасывает гостя.
local FIND, SIT = 1.0, 3.3
local B = -4.5
local stomp = legs()
for i = 0, 3 do
	local name, s = if i % 2 == 0 then "LegBL" else "LegBR", if i % 2 == 0 then -1 else 1
	local t = 1.75 + 0.33 * i
	table.insert(stomp[name], { t, "s", 0, 0, 0 })
	table.insert(stomp[name], { t + 0.14, "Body", 2.1 * s, 1.5, -0.8 })
	table.insert(stomp[name], { t + 0.27, "s", 0, 0, 0 })
end
for name, s in { LegBL = -1, LegBR = 1 } :: { [string]: number } do -- сел: лапы вперёд
	table.insert(stomp[name], { SIT - 0.2, "s", 0, 0, 0 })
	table.insert(stomp[name], { SIT + 0.02, "s", 0.55 * s, -1.6, -0.25 * s, pitch = 0.5, lift = 0.7 })
end
local TICKLE: Cuddle.Way = {
	id = "inferno_dragon", long = 5.6, come = 0.7, of = OF, spot = V3(-0.5, -14, 0), quick = { { FIND, 5 } }, leave = { { 0.7, 5.6, nil :: any, 5.6 } },
	feet = stomp,
	body = { { 0, 0, 0, 0 }, { FIND, 0, 0, 0 }, { FIND + 0.15, 0, 0.12, 0.1 }, { 1.6, 0, 0, 0.05 }, { 2.4, 0, 0.02, 0.1 }, { SIT - 0.25, 0, 0.25, 0.5 }, { SIT + 0.05, 0, -2.1, 1.7, snap = true } :: any, { SIT + 0.2, 0, -1.75, 1.6 }, { SIT + 0.38, 0, -1.95, 1.6 }, { 7, 0, -1.95, 1.6 } },
	turn = { { 0, 0 }, { FIND + 0.15, 0.08 }, { 1.6, 0 }, { SIT - 0.25, 0.25 }, { SIT + 0.05, 0.3 }, { SIT + 0.3, 0.22 }, { 7, 0.22 } },
	bones = Kit.chain(NAMES, 0.05, {
		{ 0, LOOM }, { 0.8, kit.BELLY, V3(0.15, 0, 0) }, { FIND + 0.15, HUFF, V3(0.2, 0, 0) }, { 1.5, { 0, -0.2, -0.2, -0.1 }, V3(0, 0, 0.3) }, { 1.9, HUFF, V3(0.1, 0.35, 0) }, { 2.3, { -0.05, -0.2, -0.1, 0.1 }, V3(0, -0.35, 0) }, { 2.7, HUFF, V3(0.2, -0.3, 0) }, { SIT - 0.2, HUFF, V3(0.3, 0.3, 0) }, { SIT + 0.08, { -0.25, -0.35, -0.2, 0.1 } }, { SIT + 0.35, TALL, V3(0, 0, 0.2) }, { 4.2, { -0.2, -0.4, -0.2, 0.15 }, V3(0, 0, 0.2) }, { 4.7, { -0.3, -0.45, -0.25, 0.2 }, V3(0, 0, -0.2) }, { 7, { -0.3, -0.45, -0.25, 0.2 }, V3(0, 0, 0.1) },
	}),
	man = {
		at = { { 0, -0.5, -0.03, -14 }, { 0.85, 0, -0.1, B }, { 1.6, 0, -0.15, B }, { 2.38, 0, -0.12, B }, { SIT - 0.35, 0, -0.06, B - 2 }, { SIT, 0, -0.15, B - 3.9 }, { SIT + 0.08, 0, 0, B - 4 }, { SIT + 0.32, 0, 1.7, B - 4.4 }, { SIT + 0.62, 0, -1.6, B - 4.8, snap = true } :: any, { 7, 0, -1.6, B - 4.8 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.85, 0, pi - 0.3, 0 }, { 1.6, 0.02, pi - 0.25, 0 }, { 2.4, 0.02, pi - 0.25, 0 }, { SIT, 0.15, pi - 0.4, 0 }, { SIT + 0.32, 0.3, pi - 0.5, 0.15 }, { SIT + 0.62, 0.2, pi - 0.8, 0 }, { 7, 0.15, pi - 0.8, 0 } },
		chest = { { 0, -0.05 }, { 0.9, -0.05 }, { 2.6, 0 }, { SIT, 0.1 }, { SIT + 0.32, -0.25 }, { SIT + 0.7, 0.05 }, { 7, 0.05 } },
		nod = { { 0, 0.25 }, { 0.9, 0 }, { 1.6, 0.3 }, { 2.6, 0.3 }, { SIT, 0.35 }, { SIT + 0.35, -0.2 }, { SIT + 0.75, 0.3 }, { 7, 0.25 } },
		gaze = { { 0, "Chest", 0, 8, -3.5, hold = 1.2 }, { 1.55, "Head", 0, 17, -6, hold = 1.6 }, { 4.1, "Head", 0, 17, -6, hold = 0.5 }, { 4.9, "w", -11, 4, -15, hold = 2 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 0.95, "Chest", 0.66, 8.13, -3.38, n = V3(0.1, -0.5, -0.85), up = 0.05, hold = 1.42 }, { SIT - 0.35, "r", 0.8, 0.3, -0.8 }, { SIT + 0.3, "r", 1.3, 0.8, 0 }, { SIT + 0.65, "r", 0.75, -1.05, 0.5, hold = 0.4 }, { 4.7, "r", 0.4, -1.1, -0.5 }, { 7, "r", 0.4, -1.1, -0.5 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 0.98, "Chest", -0.66, 8.13, -3.38, n = V3(-0.1, -0.5, -0.85), up = 0.05, hold = 1.38 }, { SIT - 0.35, "l", 0.8, 0.4, -0.8 }, { SIT + 0.3, "l", 1.3, 0.9, 0 }, { SIT + 0.65, "l", 0.75, -1.05, 0.5, hold = 0.4 }, { 4.7, "l", 0.75, -1.05, 0.5 }, { 7, "l", 0.75, -1.05, 0.5 } },
		seat = { { SIT + 0.35, 0 }, { SIT + 0.6, -1 }, { 9, -1 } }, air = { { SIT + 0.08, SIT + 0.62, 0.3 } },
	},
	cam = {
		{ 0, -13.5, 4, -16, 0, 6, -4, 59.69 }, { 0.95, -11.09, 4.89, -8.98, 0, 5.8, -3.4, 58.18 }, { 1.67, -10.96, 9.02, -10.11, 0, 6.89, -3.56, 62 }, { 2.4, -11.78, 11.89, -6.07, -0.02, 6.92, -3.5, 60.47 }, { SIT - 0.1, -12.96, 7.01, -7.8, -0.49, 6.44, -3.48, 62 }, { SIT + 0.6, -13.79, 4.33, -11.37, 0.13, 5.14, -4.3, 55.87 }, { 4.75, -11.77, 3.74, -17.36, 0.61, 5.56, -4.86, 56.78 }, { 5.6, -12.2, 3.8, -17, 0, 5, -5, 57 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		-- Хохот: вся туша трясётся, пасть хлопает, дым идёт толчками.
		local laugh = hill(t, FIND + 0.1, 1.3, SIT - 0.1, SIT + 0.1) + 0.5 * hill(t, 4.0, 4.2, 5.2, 6)
		v.body += V3(0, 0.06 * laugh * abs(sin(t * 13)), 0)
		v.add("Chest", 0.05 * laugh * sin(t * 26), 0, 0)
		v.add("Jaw", -0.4 * laugh * abs(sin(t * 13)), 0, 0)
		for side, s in { L = 1, R = -1 } :: { [string]: number } do
			for i = 1, 3 do
				v.add(`Wing{side}{i}`, 0, 0, s * 0.12 * laugh * sin(t * 13 - 0.6 * i))
			end
		end
		v.add("Tail2", 0, 0.25 * laugh * sin(t * 9), 0)
		if laugh > 0.4 and (c.mark.ha or 0) < t then
			c.mark.ha = t + 0.24
			kit.puff(c, NOSE, 2, 0.7)
			kit.sparks(c, "Head", NOSE, 1, 5)
		end
		-- Пальцы бегают; потом смеётся и гость.
		local dig = hill(t, 0.95, 1.05, 2.25, 2.4)
		v.hands.R, v.hands.L = V3(0.1 * dig * sin(t * 27), 0.12 * dig * sin(t * 21), 0), V3(0.1 * dig * sin(t * 25 + 1), 0.12 * dig * sin(t * 23 + 1), 0)
		v.man.chest += V3(0.06 * hill(t, 4.1, 4.3, 5.4, 6) * sin(t * 15), 0, 0)
	end,
	cues = {
		{ FIND + 0.1, function() Sound.voice("inferno_dragon", "call", nil, 0.35) end }, { 1.9, function(c: Cuddle.Scene) Kit.snow(c, -1.4, -1, 8, 1.2, 9) Fx.shake(0.1) Sound.voice("inferno_dragon", "call", nil, 0.35) Sound.play("snow_hit", 0.8, 0.4) end }, { 2.25, function(c: Cuddle.Scene) Kit.snow(c, 1.4, -1, 8, 1.2, 9) Fx.shake(0.1) Sound.play("snow_hit", 0.8, 0.4) end },
		{ 2.55, function(c: Cuddle.Scene) Kit.snow(c, -1.4, -1, 8, 1.2, 9) Fx.shake(0.12) Sound.voice("inferno_dragon", "call", nil, 0.35) Sound.play("snow_hit", 0.7, 0.4) end }, { 2.9, function(c: Cuddle.Scene) Kit.snow(c, 1.4, -1, 8, 1.2, 9) Fx.shake(0.12) Sound.play("snow_hit", 0.7, 0.4) end },
		{ SIT + 0.05, function(c: Cuddle.Scene) Kit.snow(c, 0, 2, 30, 2.4, 20) Fx.shake(0.5) Sound.play("bo_fall", 0.9, 0.7) end }, { SIT + 0.1, function() Sound.play("boing", 1, 0.4) end }, { SIT + 0.62, function(c: Cuddle.Scene) Kit.snow(c, 0, B - 4.8, 12, 1.3, 10) Sound.play("snow_hit", 1.1, 0.45) end }, { 4.2, function() Sound.voice("inferno_dragon", "call", nil, 0.25) end },
	},
}
kit.wings(TICKLE.bones, { { 0, kit.OPEN }, { FIND, kit.OPEN }, { FIND + 0.2, kit.WIDE }, { 1.6, kit.OPEN }, { SIT - 0.2, kit.WIDE }, { SIT + 0.3, kit.SAG }, { 4.2, kit.FOLD }, { 7, kit.FOLD } })
return { HOOP, TICKLE }
