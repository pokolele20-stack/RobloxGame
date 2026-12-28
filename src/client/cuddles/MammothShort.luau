--!strict
-- Мамонт, короткие встречи. Обнял хоботом и потряс так, что ноги болтаются; набрал снега и устроил снегопад на двоих.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local OF = (require(script.Parent.Mammoth) :: Cuddle.Way).of

local V3, CF = Vector3.new, CFrame.new
local sin, pi, abs, max = math.sin, math.pi, math.abs, math.max
local hill, ease = Cuddle.hill, Cuddle.ease
local WHITE, ICE = Color3.fromHex("FFFFFF"), Color3.fromHex("E3F0FF")

local FREE = { V3(), V3(), V3(), V3() }
local LIFT = { V3(0.9, 0, 0), V3(-0.3, 0, 0), V3(-0.2, 0, 0), V3(0.5, 0, 0) }
local OPEN = { V3(0.52, 0.73, 0.35), V3(-0.12, -0.31, 1.4), V3(0.41, 0.2, -0.4), V3(-0.47, 0.09, 0.06) }
local HUG = { V3(0.21, 0.18, 0.52), V3(0.29, 0.23, 0.1), V3(0.44, 0.23, 0.26), V3(-0.72, 0.32, 0.21) }
local DRINK, SKY, SHAKE = { V3(0.56, 0, 0), V3(-0.53, 0, 0), V3(-0.65, 0, 0), V3(-0.32, 0, 0) }, { V3(0.1, 0, 0), V3(1.35, 0, 0), V3(0.68, 0, 0), V3(-0.6, 0, 0) }, { V3(0.68, 0, 0), V3(-0.67, 0, 0), V3(-0.33, 0, 0), V3(0.14, 0, 0) }
local function trunk(bones: { [string]: { Cuddle.Key } }, list: { any })
	for seg = 1, 4 do
		local keys: { Cuddle.Key } = {}
		for _, k in list do
			local r: Vector3 = k[2][seg]
			table.insert(keys, { if k[1] > 0 then k[1] + 0.035 * (seg - 2) else 0, r.X, r.Y, r.Z })
		end
		bones[`Trunk{seg}`] = keys
	end
end
local function ears(bones: { [string]: { Cuddle.Key } }, list: { { number } })
	for side, s in { L = -1, R = 1 } :: { [string]: number } do
		local keys: { Cuddle.Key } = {}
		for _, k in list do
			table.insert(keys, { if k[1] > 0 then k[1] + (if s > 0 then 0.04 else 0) else 0, 0, -s * k[2], -s * 0.25 * k[2] })
		end
		bones[`Ear{side}`] = keys
	end
end
local STAND = { { 0, "s", 0, 0, 0, hold = 9 } }

local HUGS: Cuddle.Way = {
	id = "frost_mammoth", long = 4.5, come = 0.8, of = OF, spot = V3(0, -14.5, 0),
	quick = { { 1.35, 1.7 }, { 2.9, 3.3 } },
	body = { { 0, 0, -0.12, 0 }, { 1.4, 0, -0.14, -0.1 }, { 1.75, 0, -0.12, 0.1 }, { 2.9, 0, -0.12, 0.1 }, { 3.2, 0, -0.14, 0 }, { 4.3, 0, -0.12, 0 } },
	turn = { { 0, 0 }, { 1.4, -0.03 }, { 1.75, 0 }, { 2.9, 0 }, { 3.2, -0.03 }, { 4.3, 0 } },
	bones = {
		Chest = { { 0, 0 }, { 1.4, -0.02 }, { 1.8, 0 }, { 4.3, 0 } },
		Head = { { 0, 0.05 }, { 0.6, 0.08, 0.08 }, { 1.1, 0, 0.05 }, { 1.42, -0.1 }, { 1.8, 0.06 }, { 2.9, 0.06 }, { 3.15, -0.1 }, { 3.6, 0.04, 0, 0.08 }, { 4.3, 0.04, 0, 0.05 } },
	},
	eyes = { { 0, 0 }, { 1.5, 0 }, { 1.52, 1 }, { 2.95, 1 }, { 2.97, 0 } },
	feet = { LegFL = STAND, LegFR = STAND, LegBL = STAND, LegBR = STAND },
	man = {
		at = { { 0, 0, -0.03, -14.5 }, { 0.8, 0, -0.06, -11.4 }, { 1.2, 0, -0.05, -10.2 }, { 1.45, 0, -0.05, -9.9 }, { 3.1, 0, -0.1, -10.0 }, { 3.25, 0, -0.4, -10.05 }, { 3.42, 0, -0.25, -10.3 }, { 4.0, 0, -0.05, -11.9 }, { 4.15, 0, -0.03, -12.0 }, { 4.3, 0, -0.03, -12.0 } },
		turn = { { 0, -0.12, pi, 0 }, { 1.0, -0.05, pi, 0 }, { 1.45, 0, pi, 0 }, { 3.1, 0, pi, 0 }, { 3.2, -0.12, pi - 0.3, 0 }, { 3.5, 0, pi - 1.1, 0 }, { 4.6, 0, pi - 1.1, 0 } },
		chest = { { 0, -0.05 }, { 1.1, 0.05 }, { 1.45, 0 }, { 1.75, 0.12 }, { 3.0, 0.1 }, { 3.25, -0.2 }, { 3.6, 0.05 }, { 4.3, 0 } },
		nod = { { 0, 0.05 }, { 1.4, 0.1 }, { 1.75, 0.35 }, { 3.0, 0.3 }, { 3.25, -0.2 }, { 3.6, 0.05 }, { 4.3, 0.1 } },
		gaze = { { 0, "Head", 0, 7.6, -6, hold = 1.4 }, { 1.62, "w", -8, 6, -16, hold = 1.4 }, { 3.25, "w", -10.4, 5, -17, hold = 2 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.4 }, { 0.95, "r", 0.9, 0.0, -1.1 }, { 1.45, "r", 0.6, 0.7, -1.1 }, { 1.75, "r", 0.8, 1.35, -0.3 }, { 2.95, "r", 0.8, 1.35, -0.3 }, { 3.25, "r", 0.9, -0.2, -0.8 }, { 3.6, "r", 0.3, -1.1, -0.9 }, { 4.3, "r", 0.22, -1.8, -0.2 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.4 }, { 0.97, "l", 0.8, 0.6, -1.0 }, { 1.45, "l", 0.7, 1.0, -0.8 }, { 1.77, "l", 0.8, 1.35, -0.3 }, { 2.95, "l", 0.8, 1.35, -0.3 }, { 3.25, "l", 0.9, 0.6, -0.8 }, { 3.6, "l", 0.7, -0.9, -0.9 }, { 4.3, "l", 0.25, -1.8, -0.2 } },
		air = { { 1.55, 3.2, 0 } },
	},
	cam = {
		{ 0, -15.38, 5.83, -8.26, 1.33, 5.6, -8.36, 52.37 }, { 1.2, -12.41, 7.2, -14.21, 0.48, 4.7, -9.12, 58.34 }, { 2.2, -8.39, 9.64, -20.12, 0.44, 5.32, -8, 55.06 }, { 3.2, -8.28, 6.51, -19.37, -0.35, 6.07, -7.59, 58.81 }, { 3.85, -10.53, 5.78, -20.71, 0.03, 5.68, -8.37, 51.26 }, { 4.5, -9.25, 6.41, -19.94, -0.22, 5.46, -7.69, 56.35 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		-- Прижал и качает из стороны в сторону.
		local k = hill(t, 1.65, 1.85, 2.75, 3.0)
		v.add("Head", 0, 0.13 * k * sin(t * 9), 0.07 * k * sin(t * 9 + 0.4))
		v.add("Trunk1", 0.13 * hill(t, 1.5, 1.8, 2.85, 3.12), 0, 0)
		v.add("Tail", 0, 0.4 * hill(t, 1.5, 1.8, 3.6, 4.2) * sin(t * 9), 0)
	end,
	after = function(c: Cuddle.Scene, v: any, t: number)
		local man: any = c.man
		local k = ease((t - 1.5) / 0.22) * (1 - ease((t - 3.0) / 0.19))
		if k > 0 then
			-- Держит под мышками: таз висит под петлёй хобота и отстаёт от качания.
			local ring = c.base:PointToObjectSpace(Cuddle.on(c, "Trunk4", V3(0, 1.9, -7)))
			local at: Vector3 = v.man.at
			local lag = 0.35 * sin(t * 9 - 1.1) * hill(t, 1.65, 1.85, 2.75, 3.0)
			v.man.at = at:Lerp(V3(ring.X - 1.85, ring.Y - 3.3 + 0.75, ring.Z - 0.35), k)
			v.man.turn += V3(0, 0, -lag) * k
			local kick = 0.6 * sin(t * 15)
			v.hang = { k = k, L = V3(-0.45, -2.0, 0.1 + kick), R = V3(0.45, -2.0, 0.1 - kick) }
		end
	end,
	cues = {
		{ 1.55, function() Sound.play("jump", 1.2, 0.4) end }, { 2.0, function() Sound.voice("frost_mammoth", "call", nil, 0.25) end },
		{ 3.18, function(c: Cuddle.Scene) Fx.burst(c.base * CF(0, 0.3, -9.8), 7, { color = WHITE, size = 1.1, life = 0.5, speed = 10, smoke = true, gravity = 18, spread = 75 }) Sound.play("land", 1.4, 0.35) end },
	},
}
trunk(HUGS.bones, { { 0, FREE }, { 0.3, FREE }, { 0.65, LIFT }, { 1.05, OPEN }, { 1.2, OPEN }, { 1.58, HUG }, { 2.82, HUG }, { 3.1, OPEN }, { 3.42, OPEN }, { 3.85, LIFT }, { 4.3, LIFT } })
ears(HUGS.bones, { { 0, 0 }, { 0.6, 0.45 }, { 1.0, 0.1 }, { 1.7, 0.4 }, { 2.9, 0.3 }, { 3.5, 0.5 }, { 3.9, 0 }, { 4.3, 0.1 } })

-- Снегопад.
local SHOWER: Cuddle.Way = {
	id = "frost_mammoth", long = 4.4, come = 0.8, of = OF, spot = V3(0, -14.5, 0),
	quick = { { 1.3, 1.8 }, { 2.9, 3.4 } },
	body = { { 0, 0, -0.12, 0 }, { 0.8, 0, -0.12, -0.05 }, { 1.35, 0, -0.14, 0 }, { 1.7, 0, -0.1, 0.15 }, { 2.7, 0, -0.12, 0.1 }, { 3.3, 0, -0.14, 0 }, { 4.5, 0, -0.12, 0 } },
	turn = { { 0, 0 }, { 0.8, -0.015 }, { 1.35, -0.02 }, { 1.7, 0.01 }, { 2.7, 0 }, { 4.5, 0 } },
	bones = {
		Chest = { { 0, 0 }, { 0.8, -0.01 }, { 1.35, -0.02 }, { 1.7, 0.02 }, { 2.8, 0 }, { 4.5, 0 } },
		Head = { { 0, 0.05 }, { 0.75, -0.08 }, { 1.3, -0.08 }, { 1.65, 0.22 }, { 2.6, 0.2 }, { 3.0, 0 }, { 3.5, -0.05, 0, 0.06 }, { 4.5, -0.02, 0, 0.05 } },
	},
	eyes = { { 0, 0 }, { 2.75, 0 }, { 2.77, 1 }, { 3.3, 1 }, { 3.32, 0 } },
	feet = { LegFL = STAND, LegFR = STAND, LegBL = STAND, LegBR = STAND },
	man = {
		at = { { 0, 0, -0.03, -14.5 }, { 0.8, 0, -0.08, -12.7 }, { 1.4, 0, -0.1, -12.7 }, { 1.7, 0, -0.03, -13.0 }, { 2.2, 0, 0, -12.9 }, { 2.7, 0, -0.35, -12.9 }, { 3.05, 0, -0.3, -12.8 }, { 3.45, 0, -0.05, -11.7 }, { 4.5, 0, -0.04, -11.7 } },
		turn = { { 0, -0.12, pi, 0 }, { 0.9, -0.12, pi, 0 }, { 1.35, -0.14, pi, 0 }, { 1.7, 0.1, pi, 0 }, { 2.3, 0.14, pi - 0.5, 0 }, { 2.75, -0.1, pi - 0.5, 0 }, { 3.1, -0.1, pi - 0.3, 0 }, { 3.5, 0, pi, 0 }, { 4.5, 0, pi, 0 } },
		chest = { { 0, -0.05 }, { 0.9, -0.15 }, { 1.4, -0.15 }, { 1.7, 0.15 }, { 2.3, 0.2 }, { 2.75, -0.2 }, { 3.4, -0.05 }, { 4.5, -0.03 } },
		nod = { { 0, 0 }, { 0.9, -0.2 }, { 1.4, -0.15 }, { 1.7, 0.4 }, { 2.3, 0.4 }, { 2.75, -0.3 }, { 3.0, -0.2 }, { 3.5, 0.1 }, { 4.5, 0.1 } },
		gaze = { { 0, "Head", 0, 7, -6, hold = 0.5 }, { 0.95, "Trunk4", 0, 3.2, -9.5, hold = 0.35 }, { 1.7, "w", 0, 11, -7, hold = 0.4 }, { 2.4, "w", -4, 9, -10, hold = 0.2 }, { 2.9, "w", -6, 3.5, -13, hold = 0.3 }, { 3.5, "Head", 0, 7, -6, hold = 1 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.5 }, { 0.95, "r", -0.1, -1.3, -0.9 }, { 1.4, "r", 0.1, -1.2, -0.9 }, { 1.75, "r", 0.8, 0.9, -0.9 }, { 2.3, "r", 1.0, 1.2, -0.4 }, { 2.68, "h", 0.42, 0.66, -0.1, n = V3(0, 1, 0) }, { 3.1, "h", 0.42, 0.66, -0.1, n = V3(0, 1, 0) }, { 3.35, "r", 0.7, -0.4, -1.0 }, { 3.62, "Trunk4", -0.36, 3.0, -9.2, n = V3(-0.9, 0.2, -0.3), up = 0.04, pole = V3(1, -0.6, 0), hold = 0.6 }, { 4.5, "r", 0.3, -1.5, -0.6 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.5 }, { 0.97, "l", -0.1, -1.4, -0.8 }, { 1.4, "l", 0.1, -1.3, -0.8 }, { 1.77, "l", 0.8, 0.8, -0.9 }, { 2.3, "l", 1.0, 1.25, -0.3 }, { 2.7, "h", -0.42, 0.66, -0.1, n = V3(0, 1, 0) }, { 3.1, "h", -0.42, 0.66, -0.1, n = V3(0, 1, 0) }, { 3.35, "l", 0.7, -0.4, -1.0 }, { 3.66, "Trunk4", 0.36, 3.0, -9.2, n = V3(0.9, 0.2, -0.3), up = 0.04, pole = V3(-1, -0.6, 0), hold = 0.56 }, { 4.5, "l", 0.3, -1.5, -0.6 } },
	},
	cam = {
		{ 0, -14.06, 5.28, -11.41, 2.3, 5.27, -8.67, 53.88 }, { 0.95, -13.12, 2.85, -8.66, -0.1, 5.02, -7.25, 55.32 }, { 1.7, -13.35, 7.78, -9.22, 0.45, 6.78, -8.51, 59.49 }, { 2.6, -12.99, 6.93, -15.44, 1.82, 6.01, -9.19, 57.85 }, { 3.6, -12.86, 4.58, -14.13, 0.1, 5.71, -8.7, 56.33 }, { 4.4, -10.94, 4.74, -14.81, -0.02, 5.22, -9.09, 57.22 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		-- Всасывает рывками, потом трубит; уши смеются.
		local gulp = hill(t, 0.75, 0.85, 1.25, 1.35)
		v.add("Trunk4", 0.12 * gulp * sin(t * 26), 0, 0)
		v.add("Trunk3", 0.08 * gulp * sin(t * 26 - 1), 0, 0)
		v.add("Trunk4", 0, 0.25 * hill(t, 1.75, 1.9, 2.4, 2.7) * sin(t * 9), 0)
		local ha = hill(t, 2.7, 2.85, 3.2, 3.5)
		v.add("Head", 0.05 * ha * sin(t * 19), 0, 0)
		local k = hill(t, 3.64, 3.74, 4.1, 4.25)
		v.add("Trunk3", 0.13 * k * sin((t - 3.64) * 19), 0, 0)
		-- Стряхивает снег с головы.
		v.man.nod += V3(0, 0, 0.16 * hill(t, 2.72, 2.8, 3.0, 3.15) * sin(t * 31))
		v.man.at += V3(0.03 * sin(t * 43), 0, 0) * hill(t, 2.5, 2.7, 3.0, 3.2)
	end,
	cues = {
		{ 0.9, function(c: Cuddle.Scene) Fx.burst(c.base * CF(0, 0.4, -9.3), 6, { color = WHITE, size = 0.8, life = 0.4, speed = 5, smoke = true, spread = 60 }) Sound.play("steam", 1.6, 0.3) end },
		{ 2.72, function(c: Cuddle.Scene) Fx.burst(CF(Cuddle.where(c, { 0, "h", 0, 0.6, 0 })), 12, { color = WHITE, color2 = ICE, size = 1.1, life = 0.6, speed = 9, smoke = true, gravity = 20, spread = 70 }) Sound.play("snow_hit", 1.2, 0.5) end }, -- шапка снега на голову
		{ 3.55, function() Sound.voice("frost_mammoth", "puff", nil, 0.25) end },
	},
}
for i = 0, 5 do -- фонтан из хобота толчками, снег падает на обоих
	table.insert(SHOWER.cues, { 1.72 + 0.17 * i, function(c: Cuddle.Scene)
		local tip = Cuddle.on(c, "Trunk4", V3(0, 3.3, -9.6))
		Fx.burst(CFrame.lookAt(tip, tip + Vector3.yAxis + c.base.LookVector * 0.12, c.base.RightVector) * CFrame.Angles(-pi / 2, 0, 0), 20, { color = WHITE, color2 = ICE, size = 2.1, life = 1.5, speed = 24, smoke = true, gravity = 34, spread = 16 })
		Fx.burst(CFrame.lookAt(tip, tip + Vector3.yAxis + c.base.LookVector * 0.12, c.base.RightVector) * CFrame.Angles(-pi / 2, 0, 0), 12, { color = Color3.fromHex("F4FAFF"), size = 0.45, life = 1.6, speed = 28, gravity = 40, spread = 28 })
		-- Что взлетело, то и упало: на обоих.
		local fall = c.base * CF((i % 3 - 1) * 1.6, 10.5, -11.5 + (i % 2) * 2.4) * CFrame.Angles(pi, 0, 0)
		Fx.burst(fall, 14, { color = WHITE, color2 = ICE, size = 0.7, life = 1.1, speed = 8, gravity = 16, spread = 40 })
		Fx.burst(fall, 5, { color = WHITE, color2 = ICE, size = 1.8, life = 0.9, speed = 7, smoke = true, gravity = 14, spread = 40 })
		if i == 0 then
			Sound.voice("frost_mammoth", "big", nil, 0.5)
		elseif i % 2 == 0 then
			Sound.play("snow_hit", 1.3, 0.3)
		end
	end })
end
trunk(SHOWER.bones, { { 0, FREE }, { 0.35, FREE }, { 0.8, DRINK }, { 1.32, DRINK }, { 1.66, SKY }, { 2.65, SKY }, { 3.1, FREE }, { 3.55, SHAKE }, { 4.2, SHAKE }, { 4.5, FREE } })
ears(SHOWER.bones, { { 0, 0 }, { 0.8, -0.05 }, { 1.4, 0 }, { 1.7, 0.9 }, { 2.6, 0.7 }, { 2.75, 0.1 }, { 2.9, 0.6 }, { 3.05, 0.1 }, { 3.2, 0.6 }, { 3.4, 0.2 }, { 4.5, 0.1 } })
return { HUGS, SHOWER }
