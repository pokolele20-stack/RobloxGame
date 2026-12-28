--!strict
-- Короткие встречи с гидрой: трое лбами и хор на три голоса.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local full: any = require(script.Parent.Hydra)
local kit = full.kit

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local hill = Cuddle.hill
local OF: Cuddle.Species, neck = full.of, kit.neck
kit.SIDE.bonk = { V3(-0.26, -0.88, 0.16), V3(-0.24, 0.01, -0.06), V3(0.23, 0.16, -0.15) }
kit.SIDE.slump = { V3(-0.82, -1.0, 0.47), V3(-0.6, 0.16, 0.45), V3(1.0, -0.1, -0.9) }
kit.SIDE.sing = { V3(0.09, -0.08, -0.35), V3(0.19, 0.12, 0.06), V3(0.33, 0.2, -0.14) }
kit.MID.bonk = { V3(-0.76, 0, 0), V3(-0.22, 0, 0), V3(0.85, 0, 0) }
kit.MID.slump = { V3(-1.15, 0, 0), V3(-0.35, 0, 0), V3(1.05, 0, 0) }
kit.MID.sing = { V3(0.12, 0, 0), V3(0.15, 0, 0), V3(0.35, 0, 0) }
local THREE = { "BL", "A", "BR" }

-- Лбами. Все три кинулись лизнуть первыми, гость присел, и головы стукнулись. Кружатся звёзды, кружатся головы, кружится и гость, глядя на них.
local BONK, UP, FLOP = 1.6, 2.35, 3.75
local Z = -7.6
local WHO: Cuddle.Way = {
	id = "toxic_hydra", long = 5.4, come = 0.7, of = OF, spot = V3(-0.5, -16, 0), quick = { { BONK - 0.25, BONK + 0.2 } }, leave = { { 0.7, 5.4, nil :: any, 5.4 } },
	feet = Kit.legs(),
	body = { { 0, 0, 0, 0 }, { 1.2, 0, 0.1, 0.5 }, { BONK, 0, -0.3, -0.5 }, { BONK + 0.2, 0, 0.1, 0.5 }, { 2.4, 0, 0, 0.3 }, { FLOP - 0.1, 0, 0.1, 0.1 }, { FLOP + 0.2, 0, -0.6, -0.3 }, { 7, 0, -0.55, -0.3 } },
	turn = { { 0, 0 }, { 1.2, 0.06 }, { BONK, -0.06 }, { BONK + 0.2, 0.05 }, { 2.4, 0 }, { FLOP + 0.2, -0.04 }, { 7, -0.04 } },
	bones = { Chest = { { 0, 0 }, { 1.2, 0.08 }, { BONK, -0.12 }, { BONK + 0.2, 0.05 }, { FLOP - 0.1, 0 }, { FLOP + 0.2, -0.18 }, { 7, -0.18 } } },
	man = {
		at = { { 0, -0.5, -0.03, -16 }, { 0.75, 0, -0.06, Z }, { BONK - 0.25, 0, -0.1, Z }, { BONK - 0.03, 0, -1.6, Z - 0.2 }, { UP, 0, -1.6, Z - 0.2 }, { UP + 0.4, 0, -0.06, Z - 0.4 }, { 3.6, 0, -0.06, Z - 2.9 }, { 4.1, 0, -1.6, Z - 3 }, { 7, 0, -1.6, Z - 3 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.75, 0.05, pi - 0.3, 0 }, { 1.3, 0.05, pi - 0.45, 0 }, { BONK, -0.15, pi - 0.6, 0 }, { UP, 0, pi - 0.7, 0 }, { UP + 0.4, 0.05, pi - 1.1, 0 }, { 3.4, 0, pi - 1.1, 0 }, { 3.7, 0, pi - 0.7, 0 }, { 4.1, -0.05, pi - 0.6, 0 }, { 7, -0.05, pi - 0.75, 0 } },
		chest = { { 0, -0.05 }, { 1.2, 0.12 }, { BONK - 0.03, -0.5 }, { 2.0, -0.45 }, { UP, -0.1 }, { UP + 0.4, 0.05 }, { 4.1, -0.1 }, { 7, -0.05 } },
		nod = { { 0, 0.25 }, { 1.2, 0.35 }, { BONK - 0.03, -0.5 }, { 2.0, -0.4 }, { UP, 0.3 }, { 3.5, 0.3 }, { 4.1, 0 }, { 7, 0.1, 0, 0.1 } },
		gaze = { { 0, "HeadA", 0, 12, -5, hold = 1.25 }, { UP + 0.1, "HeadA", 0, 12, -5, hold = 1.1 }, { 4.0, "HeadA", 0, 12, -5, hold = 0.3 }, { 4.7, "w", -10, 4, -15, hold = 2 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 1.2, "r", 0.7, 0.3, -0.8 }, { BONK - 0.05, "h", 0.4, 0.75, 0, hold = 0.6 }, { UP + 0.3, "r", 0.8, -0.2, -0.7 }, { 3.4, "r", 0.8, -0.2, -0.7 }, { 4.2, "HeadA", -0.4, 12.75, -5.5, n = V3(-0.2, 0.9, -0.3), up = 0.05 }, { 4.5, "HeadA", -0.4, 12.95, -4.95, n = V3(-0.2, 0.9, -0.3), up = 0.05 }, { 4.8, "HeadA", -0.4, 12.75, -5.5, n = V3(-0.2, 0.9, -0.3), up = 0.05 }, { 5.1, "HeadA", -0.4, 12.95, -4.95, n = V3(-0.2, 0.9, -0.3), up = 0.05 }, { 7, "HeadA", -0.4, 12.75, -5.5, n = V3(-0.2, 0.9, -0.3), up = 0.05 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 1.2, "l", 0.7, 0.2, -0.8 }, { BONK - 0.05, "h", -0.4, 0.75, 0, hold = 0.6 }, { UP + 0.3, "l", 0.8, -0.3, -0.7 }, { 3.4, "l", 0.8, -0.3, -0.7 }, { 4.25, "HeadA", 0.4, 12.75, -5.5, n = V3(0.2, 0.9, -0.3), up = 0.05, hold = 3 } },
		seat = { { BONK - 0.25, 0 }, { BONK - 0.03, 1 }, { UP, 1 }, { UP + 0.35, 0 }, { 3.7, 0 }, { 4.05, 1 }, { 9, 1 } },
	},
	cam = {
		{ 0, -14.24, 5.47, -17, -0.1, 5.27, -4.24, 60.21 }, { 1.0, -13.59, 6.45, -10.26, 1.1, 6.89, -5.94, 59.36 }, { BONK, -15.43, 4.06, -6.55, 0.5, 6.06, -6.14, 56.2 }, { 2.8, -13.89, 6.34, -4.51, 0.06, 5.82, -5.79, 56.63 }, { 3.6, -14.05, 5.68, -7.99, 0.24, 6.43, -5.39, 62 }, { 4.3, -9.77, 3.26, -12.46, -0.01, 3.56, -5.07, 53.51 }, { 5.4, -8.22, 4, -15.82, 0.04, 4.26, -9.07, 58.1 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		-- Головы кружатся каждая по-своему, гостя качает вслед.
		local daze = hill(t, BONK + 0.15, 2.0, 3.3, FLOP)
		for i, side in THREE do
			local a = t * 6.2 + 2.1 * i
			v.add(`Neck{side}2`, 0.2 * daze * sin(a), 0.24 * daze * cos(a), 0)
			v.add(`Head{side}`, 0.12 * daze * sin(a - 0.7), 0, 0.3 * daze * cos(a - 0.7))
			v.add(`Jaw{side}`, -0.45 * hill(t, 1.25, 1.4, BONK - 0.02, BONK + 0.05) - 0.3 * daze - 0.18 * hill(t, FLOP, FLOP + 0.2, 7, 8), 0, 0)
			v.add(`Tail{side}2`, 0.05 * sin(t * 1.6 + i), 0.14 * sin(t * 1.4 + 2 * i), 0)
			if daze > 0.5 and (c.mark[side] or 0) < t then
				c.mark[side] = t + 0.2
				local s = if side == "BL" then -5 elseif side == "BR" then 5 else 0
				local top = Cuddle.on(c, `Head{side}`, V3(s, if s == 0 then 15.5 else 12.5, -2.5))
				Fx.burst(CF(top + V3(1.1 * cos(t * 9), 0.2, 1.1 * sin(t * 9))), 1, { color = Color3.fromHex("FFE27A"), color2 = Color3.new(1, 1, 1), size = 0.9, life = 0.45, speed = 0.5, gravity = 0, spread = 180, glow = 1 })
			end
		end
		local dizzy = hill(t, 2.7, 2.95, 3.4, 3.6)
		v.man.turn += V3(0.08 * dizzy * sin(t * 6.2), 0, 0.1 * dizzy * cos(t * 6.2))
		v.man.nod += V3(0.15 * dizzy * sin(t * 6.2), 0.3 * dizzy * cos(t * 6.2), 0)
	end,
	cues = {
		{ 1.1, function() Sound.voice("toxic_hydra", "puff", nil, 0.3) end },
		{ BONK, function(c: Cuddle.Scene)
			Fx.shake(0.3)
			Fx.burst(c.base * CF(0, 5.4, -6.8), 14, { color = Color3.fromHex("FFE27A"), color2 = kit.BILE, size = 1.3, life = 0.5, speed = 13, spread = 180, glow = 1 })
			Sound.play("bong", 1.1, 0.55)
		end }, { BONK + 0.08, function() Sound.play("smash", 1.5, 0.25) end }, { 2.2, function() Sound.voice("toxic_hydra", "soft", nil, 0.3) end }, { 3.0, function() Sound.voice("toxic_hydra", "soft", nil, 0.3) end },
		{ FLOP + 0.15, function(c: Cuddle.Scene) for _, x in { -3, 0, 3 } do Kit.snow(c, x, -6.4, 7, 1.2, 9) end Sound.play("snow_hit", 0.9, 0.5) end }, { 4.7, function() Sound.voice("toxic_hydra", "call", nil, 0.2) end },
	},
}
neck(WHO.bones, "BL", { { 0, "rest" }, { 0.6, "look" }, { 1.2, "back" }, { 1.36, "back" }, { BONK, "bonk" }, { BONK + 0.16, "back", V3(0.3, 0, -0.3) }, { 2.0, "look" }, { FLOP - 0.2, "back" }, { FLOP + 0.15, "slump" }, { 7, "slump" } })
neck(WHO.bones, "BR", { { 0, "rest" }, { 0.6, "look" }, { 1.22, "back" }, { 1.38, "back" }, { BONK, "bonk" }, { BONK + 0.16, "back", V3(0.3, 0, -0.3) }, { 2.0, "look" }, { FLOP - 0.12, "back" }, { FLOP + 0.23, "slump" }, { 7, "slump" } })
neck(WHO.bones, "A", { { 0, "look" }, { 1.2, "rear" }, { 1.36, "rear" }, { BONK, "bonk" }, { BONK + 0.16, "rear", V3(0.3, 0, 0) }, { 2.0, "look" }, { FLOP - 0.25, "rear" }, { FLOP + 0.1, "slump" }, { 4.9, "slump", V3(0, 0, 0.12) }, { 7, "slump", V3(0, 0, -0.1) } })

-- Хор. Гость дирижирует: левая вступает, правая отвечает, потом все трое тянут последнюю ноту, пока со среза ладони не умолкнут.
local ONE, TWO, ALL, CUT = 1.45, 2.15, 3.0, 4.35
local STAND = -9.4
local CHOIR: Cuddle.Way = {
	id = "toxic_hydra", long = 5.6, come = 0.7, of = OF, spot = V3(-0.5, -17, 0), quick = { { CUT - 0.05, CUT + 0.2 } }, leave = { { 0.7, 5.6, nil :: any, 5.6 } },
	feet = Kit.legs(),
	body = { { 0, 0, 0, 0 }, { ONE, 0, 0.05, 0 }, { ALL - 0.15, 0, -0.35, 0.2 }, { ALL + 0.1, 0, 0.25, 0 }, { CUT, 0, 0.35, -0.1 }, { CUT + 0.15, 0, -0.1, 0 }, { 5, 0, 0, 0 }, { 7, 0, 0, 0 } },
	turn = { { 0, 0 }, { ALL - 0.15, -0.05 }, { ALL + 0.1, 0.07 }, { CUT, 0.09 }, { CUT + 0.15, 0 }, { 4.75, -0.05 }, { 5.2, 0 }, { 7, 0 } },
	bones = { Chest = { { 0, 0 }, { ALL - 0.15, -0.1 }, { ALL + 0.1, 0.1 }, { CUT, 0.12 }, { CUT + 0.15, 0 }, { 4.8, -0.14 }, { 5.25, 0 }, { 7, 0 } } },
	man = {
		at = { { 0, -0.5, -0.03, -17 }, { 0.75, 0, -0.06, STAND }, { ALL - 0.15, 0, -0.35, STAND }, { ALL + 0.1, 0, 0, STAND }, { CUT, 0, 0, STAND }, { CUT + 0.1, 0, -0.2, STAND }, { 4.8, 0, -0.06, STAND }, { 7, 0, -0.06, STAND } },
		turn = { { 0, -0.13, pi, 0 }, { 0.75, 0, pi - 0.5, 0 }, { ONE, 0, pi - 0.75, 0 }, { TWO, 0, pi - 0.55, 0 }, { ALL - 0.15, -0.08, pi - 0.7, 0 }, { ALL + 0.1, 0.12, pi - 0.7, 0 }, { CUT, 0.16, pi - 0.75, 0 }, { CUT + 0.1, -0.1, pi - 0.7, 0 }, { 4.75, -0.45, pi - 0.9, 0 }, { 5.2, 0, pi - 0.85, 0 }, { 7, 0, pi - 0.85, 0 } },
		chest = { { 0, -0.05 }, { ONE, 0.05, 0.15 }, { TWO, 0.05, -0.15 }, { ALL - 0.15, -0.25 }, { ALL + 0.1, 0.18 }, { CUT, 0.2 }, { CUT + 0.1, -0.15 }, { 4.75, -0.3 }, { 5.2, 0.05 }, { 7, 0.05 } },
		nod = { { 0, 0.2 }, { ONE, 0.2 }, { ALL - 0.15, -0.1 }, { ALL + 0.1, 0.3 }, { CUT, 0.35 }, { CUT + 0.1, 0 }, { 4.75, -0.3 }, { 5.2, 0.15 }, { 7, 0.15, 0, 0.1 } },
		gaze = { { 0, "HeadA", 0, 12, -5, hold = 0.9 }, { ONE, "HeadBL", -6, 10, -4, hold = 0.3 }, { TWO, "HeadBR", 6, 10, -4, hold = 0.3 }, { ALL, "HeadA", 0, 12, -5, hold = 1.3 }, { 5.2, "w", -10, 5, -16, hold = 2 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 0.95, "r", 0.6, 0.1, -1.2 }, { ONE - 0.15, "r", 0.6, -0.5, -1.1 }, { ONE, "r", 0.9, 1.1, -0.7 }, { 1.8, "r", 0.7, 0.2, -1.1 }, { ALL - 0.15, "r", 0.4, -1.1, -0.8 }, { ALL + 0.1, "r", 1.0, 1.2, -0.4 }, { CUT - 0.05, "r", 1.1, 1.25, -0.3 }, { CUT + 0.08, "r", 0.2, -0.1, -1.2, hold = 0.2 }, { 4.75, "r", -0.4, -0.7, -0.8 }, { 5.2, "r", 1.1, -0.7, -0.4 }, { 7, "r", 1.1, -0.7, -0.4 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 0.95, "l", 0.6, 0.1, -1.2 }, { TWO - 0.15, "l", 0.6, -0.5, -1.1 }, { TWO, "l", 0.9, 1.1, -0.7 }, { 2.5, "l", 0.7, 0.2, -1.1 }, { ALL - 0.15, "l", 0.4, -1.1, -0.8 }, { ALL + 0.1, "l", 1.0, 1.2, -0.4 }, { CUT - 0.05, "l", 1.1, 1.25, -0.3 }, { CUT + 0.08, "l", 0.2, -0.1, -1.2, hold = 0.2 }, { 4.75, "l", 0.8, -1.2, 0.5 }, { 5.2, "l", 1.1, -0.7, -0.4 }, { 7, "l", 1.1, -0.7, -0.4 },
		},
	},
	cam = {
		{ 0, -17.09, 7.08, -15.03, -0.15, 6.26, -5.5, 62 }, { 0.95, -12.95, 8.81, -10.24, 0.57, 6, -5.94, 54.49 }, { 1.67, -13.69, 6.7, -12.52, 0.45, 5.85, -4.68, 54.76 }, { 2.4, -11.25, 8.35, -10.24, -0.44, 6.08, -6.2, 62 }, { ALL + 0.2, -13.85, 7.36, -6.67, 1.03, 6.53, -3.37, 62 }, { CUT, -13.08, 3.6, -13.29, 0.24, 6.95, -4.23, 61.09 }, { 4.8, -11.34, 4.32, -11.7, -0.29, 5.4, -5.71, 60.15 }, { 5.6, -10.37, 3.73, -17.48, -1.05, 5.62, -6.4, 59.09 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		-- Голос каждой: пасть открыта, горло дрожит, из пасти ноты.
		local all = hill(t, ALL - 0.05, ALL + 0.1, CUT - 0.02, CUT + 0.05)
		local voice = { BL = hill(t, ONE - 0.05, ONE + 0.08, 2.0, 2.2) + all, BR = hill(t, TWO - 0.05, TWO + 0.08, 2.7, 2.85) + all, A = all }
		for i, side in THREE do
			local k = (voice :: any)[side]
			v.add(`Jaw{side}`, -0.6 * k - 0.1 * k * sin(t * 24 + i), 0, 0)
			v.add(`Head{side}`, 0.04 * k * sin(t * 24 + i), 0, 0.1 * all * sin(t * 4.2))
			v.add(`Neck{side}`, 0, 0, 0.1 * all * sin(t * 4.2 - 0.3))
			v.add(`Tail{side}2`, 0.2 * all, 0.14 * sin(t * 1.4 + 2 * i) * (1 - all) + 0.2 * all * sin(t * 4.2 + i), 0)
			if k > 0.5 and (c.mark[side] or 0) < t then
				c.mark[side] = t + 0.16
				local at = Cuddle.on(c, `Head{side}`, if side == "A" then V3(0, 11.6, -6.4) elseif side == "BL" then V3(-5.95, 8.8, -6.6) else V3(5.95, 8.8, -6.6))
				Fx.burst(CF(at), 1, { color = if side == "A" then Color3.fromHex("FFE27A") elseif side == "BL" then kit.BILE else kit.HEART, color2 = Color3.new(1, 1, 1), size = 1.1, life = 0.9, speed = 5, gravity = -4, spread = 45, glow = 1 })
			end
		end
		-- Держит ноту: ладони дрожат над головой.
		v.hands.R, v.hands.L = V3(0.04 * all * sin(t * 30), 0.1 * all * sin(t * 4.2), 0), V3(0.04 * all * sin(t * 30), 0.1 * all * sin(t * 4.2 + 1), 0)
	end,
	cues = {
		{ 1.0, function() Sound.play("click", 1.3, 0.35) end }, { 1.15, function() Sound.play("click", 1.3, 0.35) end }, { ONE, function() Sound.voice("toxic_hydra", "soft", nil, 0.45) end }, { TWO, function() Sound.voice("toxic_hydra", "soft", nil, 0.45) end },
		{ ALL, function(c: Cuddle.Scene) Fx.shake(0.12) Kit.snow(c, 0, -5, 10, 1.3, 11) Sound.voice("toxic_hydra", "soft", nil, 0.6) end }, { ALL + 0.04, function() Sound.voice("toxic_hydra", "soft", nil, 0.45) end }, { ALL + 0.08, function() Sound.voice("toxic_hydra", "soft", nil, 0.4) end },
		{ CUT + 0.05, function() Sound.voice("toxic_hydra", "soft", nil, 0.35) end }, { 4.75, function() Sound.voice("toxic_hydra", "puff", nil, 0.2) end },
	},
}
neck(CHOIR.bones, "BL", { { 0, "rest" }, { 0.7, "look" }, { ONE - 0.15, "look", V3(-0.1, 0, 0) }, { ONE + 0.08, "sing" }, { 2.0, "sing" }, { 2.4, "look" }, { ALL - 0.15, "look", V3(-0.3, 0, 0) }, { ALL + 0.12, "sing" }, { CUT, "sing", V3(0.1, 0, 0) }, { CUT + 0.15, "rest" }, { 4.78, "near", V3(-0.5, 0, 0) }, { 5.25, "look" }, { 7, "look", V3(0, 0, 0.15) } })
neck(CHOIR.bones, "BR", { { 0, "rest" }, { 0.7, "look" }, { TWO - 0.15, "look", V3(-0.1, 0, 0) }, { TWO + 0.08, "sing" }, { 2.65, "sing" }, { ALL - 0.15, "look", V3(-0.3, 0, 0) }, { ALL + 0.12, "sing" }, { CUT, "sing", V3(0.1, 0, 0) }, { CUT + 0.15, "rest" }, { 4.82, "near", V3(-0.5, 0, 0) }, { 5.3, "look" }, { 7, "look", V3(0, 0, 0.15) } })
neck(CHOIR.bones, "A", { { 0, "rest" }, { 0.8, "look" }, { ONE, "look", V3(0, 0.5, 0) }, { TWO, "look", V3(0, -0.5, 0) }, { ALL - 0.15, "look", V3(-0.3, 0, 0) }, { ALL + 0.1, "sing" }, { CUT, "sing", V3(0.12, 0, 0) }, { CUT + 0.15, "rest" }, { 4.75, "roar", V3(-0.4, 0, 0) }, { 5.25, "look" }, { 7, "look", V3(0, 0, -0.1) } })
return { WHO, CHOIR }
