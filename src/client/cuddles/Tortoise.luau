--!strict
-- Черепаха-роща. Всё втрое медленнее, чем хочется игроку: пока она опустит голову, он успеет напрыгаться; зевнёт, и его сдует.
-- Главный миг: подняла его на голове к самой кроне, и с дерева пошёл листопад. Тут же уснула, уронила голову, а он съехал по морде, как с горки.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Puppet = require(script.Parent.Parent.Puppet)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, max = math.sin, math.cos, math.pi, math.abs, math.max
local hill, ease = Cuddle.hill, Cuddle.ease

local OF: Cuddle.Species = {
	soft = { Crown = { V3(0, 4.2, 0), 1.7, 0.3, 26, 0.35 }, Tail = { V3(0, -0.6, 2.4), 1.9, 0.3, 40, 0.6 } },
	legs = { "LegFL", "LegFR", "LegBL", "LegBR" }, toe = 0.8, paw = 0.3, hull = {},
	poles = { LegFL = V3(0, 0, -1), LegFR = V3(0, 0, -1), LegBL = V3(0, 0, -1), LegBR = V3(0, 0, -1) },
	spine = { "Chest", "Neck", "Neck2", "Head" },
}
local function snow(c: Cuddle.Scene, x: number, z: number, count: number, size: number, speed: number)
	Fx.burst(c.base * CF(x, 0.4, z), count, { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("E3F0FF"), size = size, life = 0.8, speed = speed, smoke = true, gravity = 16, spread = 75 })
end
local function leaves(c: Cuddle.Scene, count: number, x: number, z: number) -- с кроны, падают медленно
	Fx.burst(c.base * CF(x, 11, z) * A(pi, 0, 0), count, { color = Color3.fromHex("7FD957"), color2 = Color3.fromHex("FFB7D9"), size = 0.6, life = 2.2, speed = 4, gravity = 5, spread = 75 })
end
local function wind(c: Cuddle.Scene, back: boolean, count: number) -- дыхание: к морде или от неё
	local mouth = Cuddle.on(c, "Head", V3(0, 5.6, -8.2))
	local far = (c.base * CF(0, 2.4, -16)).Position
	local from, to = mouth, far
	if back then
		from, to = far:Lerp(mouth, 0.35), mouth
	end
	Fx.burst(CFrame.lookAt(from, to) * A(-pi / 2, 0, 0), count, { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("DDF3E0"), size = if back then 0.5 else 1.3, life = if back then 0.35 else 0.6, speed = if back then 15 else 24, smoke = true, gravity = 1, spread = if back then 26 else 20 })
end

-- Шея целиком: { Neck, Neck2, Head }.
local REST, MEET, YAWN, DOWN, UP, NAP = { 0, 0, 0 }, { -0.45, -0.4, 0.72 }, { -0.2, -0.2, 0.62 }, { -0.44, -0.52, 0.96 }, { 0.22, 0.25, -0.22 }, { 0.02, 0.02, -0.38 }
local function neck(list: { any }): { [string]: { Cuddle.Key } }
	local out: { [string]: { Cuddle.Key } } = {}
	for i, name in { "Neck", "Neck2", "Head" } do
		local keys: { Cuddle.Key } = {}
		for _, k in list do
			local more: Vector3 = if k[3] and i == 3 then k[3] else Vector3.zero
			table.insert(keys, { if k[1] > 0 then k[1] + 0.05 * (i - 1) else 0, k[2][i] + more.X, more.Y, more.Z, snap = k.snap } :: any)
		end
		out[name] = keys
	end
	return out
end
local bones = neck({
	{ 0, REST }, { 0.9, REST, V3(0.04, 0, 0.06) }, { 1.35, REST, V3(-0.12, 0, 0.1) }, { 2.2, MEET }, { 2.45, MEET, V3(0.05, 0, 0) }, { 2.8, YAWN, V3(0.12, 0, 0) }, { 3.0, MEET, V3(0.12, 0, 0) }, { 3.3, MEET, V3(0.05, 0, 0.06) }, { 3.62, DOWN, snap = true }, { 3.74, DOWN, V3(0.06, 0, 0) }, { 4.3, DOWN }, { 4.44, DOWN, V3(-0.05, 0, 0) },
	{ 5.5, UP }, { 5.95, UP, V3(0.05, 0.12, 0.1) }, { 6.35, UP, V3(0, -0.1, -0.08) }, { 6.75, NAP }, { 6.9, UP, V3(0.1, 0, 0) }, { 7.05, UP }, { 7.46, DOWN, snap = true }, { 7.6, DOWN, V3(0.09, 0, 0) }, { 7.76, DOWN }, { 11, DOWN },
})
bones.Chest = { { 0, 0 }, { 2.2, -0.03 }, { 2.8, 0.05 }, { 3.0, -0.03 }, { 3.62, -0.03 }, { 5.5, 0.06 }, { 6.6, 0.04 }, { 7.46, -0.03 }, { 11, -0.03 } }
bones.Jaw = { { 0, 0 }, { 0.3, -0.12, 0.08 }, { 0.6, 0, -0.08 }, { 0.9, -0.12, 0.08 }, { 1.2, 0 }, { 2.35, 0 }, { 2.75, -0.6 }, { 3.15, -0.78 }, { 3.4, -0.3 }, { 3.6, 0 }, { 5.6, 0 }, { 5.9, -0.2 }, { 6.4, -0.2 }, { 6.7, 0 }, { 11, 0 } }
bones.Crown = { { 0, 0 }, { 5.4, 0 }, { 5.6, 0.12 }, { 5.8, -0.1, 0, 0.1 }, { 6.0, 0.06, 0, -0.1 }, { 6.3, 0 }, { 7.46, -0.06 }, { 7.6, 0.14 }, { 7.9, -0.04 }, { 8.2, 0 }, { 11, 0 } }

local FEET: { [string]: { Cuddle.Key } } = {
	LegFL = { { 0, "s", 0, 0, 0, hold = 1.4 }, { 1.95, "s", 0, -0.5, 0, lift = 0.7, hold = 9 } }, LegFR = { { 0, "s", 0, 0, 0, hold = 4.6 }, { 5.1, "s", 0, -0.4, 0, lift = 0.7, hold = 6 } },
	LegBL = { { 0, "s", 0, 0, 0, hold = 11 } }, LegBR = { { 0, "s", 0, 0, 0, hold = 11 } },
}

local RIGHT: { Cuddle.Key } = {
	{ 0, "r", 0.22, -1.95, -0.15, hold = 0.6 }, { 0.95, "r", 0.6, 1.3, -0.5 }, { 2.0, "r", 0.6, 1.3, -0.5 }, { 2.3, "r", 0.2, -0.1, -1.4 }, { 2.7, "r", 0.3, 0.1, -1.55 }, { 2.95, "r", 1.1, 0.9, -0.7 }, { 3.2, "r", 1.0, 1.1, 0.1 }, { 3.5, "r", 0.7, -0.6, -0.6 }, { 3.9, "r", 0.4, -1.4, 0.3 }, { 4.12, "r", 0.6, 0.9, -1.0 },
	{ 4.4, "Head", -1.51, 8.6, -4.5, n = V3(0.53, 0.72, -0.45), up = 0.04, pole = V3(1, 0.3, 0), hold = 0.85 }, { 5.5, "r", 0.9, 0.9, -0.5 }, { 5.75, "r", 0.75, 1.45, -0.2 }, { 6.5, "r", 0.75, 1.4, -0.2 }, { 6.8, "r", 1.3, 0.1, -0.5 }, { 7.1, "r", 1.3, 0.6, -0.3 }, { 7.4, "r", 0.8, 1.4, -0.1 }, { 7.66, "r", 0.9, 1.1, -0.4 }, { 7.95, "r", 0.9, -0.9, 0.1 },
	{ 8.25, "r", 0.6, -0.8, -0.8 }, { 8.7, "h", 0.08, -0.32, -0.74, n = V3(0, 0, -1), hold = 0.55 }, { 9.4, "r", 0.7, 0.9, -0.3 }, { 9.62, "h", 0.5, 0.0, 0.5, n = V3(0, 0, 1) }, { 11, "h", 0.5, 0.0, 0.5, n = V3(0, 0, 1) },
}
local LEFT: { Cuddle.Key } = {
	{ 0, "l", 0.22, -1.95, -0.1, hold = 0.65 }, { 1.0, "l", 0.6, 1.3, -0.5 }, { 2.0, "l", 0.6, 1.3, -0.5 }, { 2.34, "l", 0.2, -0.2, -1.4 }, { 2.7, "l", 0.3, 0.1, -1.55 }, { 2.98, "l", 1.1, 0.9, -0.7 }, { 3.2, "l", 1.0, 1.0, 0.1 }, { 3.5, "l", 0.7, -0.7, -0.6 }, { 3.9, "l", 0.4, -1.4, 0.3 }, { 4.14, "l", 0.6, 0.9, -1.0 },
	{ 4.43, "Head", 1.51, 8.6, -4.5, n = V3(-0.53, 0.72, -0.45), up = 0.04, pole = V3(-1, 0.3, 0), hold = 0.85 }, { 5.55, "l", 0.9, 0.9, -0.5 }, { 5.8, "l", 0.75, 1.45, -0.2 }, { 6.5, "l", 0.75, 1.4, -0.2 }, { 6.8, "l", 1.3, 0.1, -0.5 }, { 7.1, "l", 1.3, 0.6, -0.3 }, { 7.4, "l", 0.8, 1.4, -0.1 }, { 7.68, "l", 0.9, 1.1, -0.4 }, { 7.95, "l", 0.9, -0.9, 0.1 },
	{ 8.3, "l", 0.8, -1.2, -0.3 }, { 9.3, "l", 0.8, -1.2, -0.3 }, { 9.5, "l", 0.8, 0.9, -0.2 }, { 9.72, "h", -0.5, 0.0, 0.5, n = V3(0, 0, 1) }, { 11, "h", -0.5, 0.0, 0.5, n = V3(0, 0, 1) },
}

local SEAT = V3(0, 8.3, -5.7) -- лоб между рогами
-- По морде вниз: где таз игрока от удара до снега.
local SLIDE = { { 7.5, 0, 3.2, -7.4 }, { 7.72, 0, 2.6, -8.4 }, { 7.9, 0, 0.3, -10.2, snap = true } :: any, { 8.02, 0, -1.6, -11.2 }, { 8.3, 0, -1.66, -11.9 } }
local WAY: Cuddle.Way = {
	id = "grove_tortoise", long = 10.3, of = OF, spot = V3(0, -16, 0),
	leave = { { 4.1, 7.95, nil :: any, 8.2 } }, quick = { { 2.7, 3.4 }, { 4.0, 4.5 }, { 7.0, 8.2 } },
	warp = { { 0, 0 }, { 5.6, 5.6 }, { 6.5, 6.2 }, { 6.8, 6.5 }, { 10.6, 10.3 } },
	body = {
		{ 0, 0, 0, 0 }, { 1.4, 0, -0.08, 0 }, { 2.2, 0, -0.2, -0.3 }, { 2.8, 0, -0.22, 0.15 }, { 3.05, 0, -0.15, -0.35 }, { 3.62, 0, -0.76, -0.2, snap = true } :: any, { 3.76, 0, -0.66, -0.2 }, { 4.3, 0, -0.76, -0.2 }, { 4.46, 0, -0.84, -0.2 }, { 5.5, 0, -0.06, -0.2 }, { 6.3, 0, -0.06, -0.2 }, { 6.75, 0, -0.1, -0.2 }, { 6.92, 0, -0.06, -0.2 }, { 7.5, 0, -0.8, -0.2, snap = true } :: any, { 7.64, 0, -0.66, -0.2 }, { 7.85, 0, -0.76, -0.2 }, { 11, 0, -0.76, -0.2 },
	},
	turn = { { 0, 0 }, { 1.35, 0, 0.03, 0.02 }, { 2.2, -0.04 }, { 2.8, 0.02 }, { 3.05, -0.05 }, { 3.62, -0.08 }, { 4.46, -0.09 }, { 5.5, 0.02 }, { 6.75, 0.02 }, { 7.5, -0.08 }, { 11, -0.08 } },
	bones = bones, feet = FEET,
	eyes = { { 0, 0 }, { 1.0, 0 }, { 1.1, 1 }, { 1.4, 1 }, { 1.6, 0 }, { 2.75, 0 }, { 2.8, 1 }, { 3.3, 1 }, { 3.5, 0 }, { 6.5, 0 }, { 6.62, 1 }, { 6.84, 1 }, { 6.88, 0 }, { 7.02, 0 }, { 7.14, 1 } },
	man = {
		at = {
			{ 0, 0, -0.03, -16 }, { 0.95, 0, -0.06, -12.2 }, { 1.2, 0, -0.05, -11.9 }, { 2.2, 0, -0.05, -12.0 }, { 2.45, 0, -0.1, -11.9 }, { 2.85, 0, -0.15, -11.1 }, { 2.98, 0, 0.4, -11.9 }, { 3.2, 0, 0.7, -14.4 }, { 3.4, 0, -0.35, -15.6, snap = true } :: any, { 3.56, 0, -0.2, -15.8 }, { 4.08, 0, -0.2, -11.4 }, { 4.22, 0, 2.2, -9.9 }, { 4.4, 0, 2.2, -8 },
			{ 8.02, 0, -1.6, -11.2 }, { 8.3, 0, -1.66, -11.9 }, { 9.3, 0, -1.66, -11.9 }, { 9.75, 0, -1.64, -11.3 }, { 11, 0, -1.64, -11.3 },
		},
		turn = { { 0, -0.14, pi, 0 }, { 1.0, 0, pi, 0 }, { 2.3, 0, pi, 0 }, { 2.75, -0.35, pi, 0 }, { 2.95, 0.1, pi, 0 }, { 3.2, 0.4, pi, 0 }, { 3.42, 0.15, pi, 0 }, { 3.7, -0.15, pi, 0 }, { 4.15, 0, pi, 0 }, { 5.35, 0, pi, 0 }, { 5.62, 0, pi / 2, 0 }, { 5.85, 0.05, 0, 0 }, { 6.7, 0.05, 0, 0 }, { 7.2, 0.1, 0, 0 }, { 7.75, 0.3, 0, 0 }, { 8.02, 0.3, 0, 0 }, { 8.35, 0.1, 0.15, 0 }, { 9.3, 0.1, 0.3, 0 }, { 9.75, 0.35, 0.1, 0 }, { 11, 0.35, 0.1, 0 } },
		chest = { { 0, -0.05 }, { 1.0, 0.1 }, { 2.3, 0 }, { 2.75, -0.2 }, { 3.2, 0.2 }, { 3.42, -0.2 }, { 3.7, 0 }, { 4.45, -0.1 }, { 5.3, 0.05 }, { 5.8, 0.18 }, { 6.6, 0.15 }, { 7.0, -0.1 }, { 7.3, 0.1 }, { 7.52, -0.2 }, { 7.8, 0.1 }, { 8.05, -0.15 }, { 8.4, 0, -0.2 }, { 9.3, 0, 0.1 }, { 9.8, 0.1 }, { 11, 0.1 } },
		nod = { { 0, 0 }, { 0.95, 0.3 }, { 2.2, 0.05 }, { 2.75, 0.1 }, { 3.2, -0.2 }, { 3.6, 0 }, { 4.5, 0.1 }, { 5.4, 0.25 }, { 5.8, 0.25 }, { 6.6, 0.1 }, { 6.85, -0.2 }, { 7.3, 0.2 }, { 7.6, -0.2 }, { 8.2, 0.05 }, { 9.3, 0, 0, 0.1 }, { 9.8, 0.25, 0, 0.1 }, { 11, 0.2, 0, 0.12 } },
		gaze = { { 0, "Head", 0, 6, -7, hold = 3.9 }, { 4.4, "w", 0, 11, -2, hold = 0.9 }, { 5.8, "w", -7, 11, -20, hold = 0.9 }, { 6.95, "w", -2, 2, -16, hold = 1.0 }, { 8.25, "w", -8, 3, -14, hold = 0.2 }, { 8.7, "w", -9, 4, -19, hold = 0.6 }, { 9.7, "w", -5, 9, -20, hold = 2 } },
		L = LEFT, R = RIGHT, air = { { 1.0, 1.224, 0 }, { 1.449, 1.673, 0 }, { 1.898, 2.12, 0 }, { 2.9, 3.4, 0 }, { 4.1, 8.0, 0 } }, seat = { { 7.8, 0 }, { 8.02, -1 }, { 12, -1 } },
	},
	cam = {
		{ 0, -14.98, 6.79, -13.95, 0.09, 4.61, -7, 56.34 }, { 1.2, -12.78, 7.13, -6.93, 2.17, 4.97, -5.85, 56.77 }, { 2.3, -13.82, 7.74, -6.93, -0.74, 4.6, -7.5, 55.6 }, { 3.2, -14.73, 4.57, -10.45, 0.17, 3.27, -9.4, 58.98 }, { 4.1, -13.4, 3.23, -8.86, -0.15, 4.33, -8.36, 57.31 }, { 4.8, -11.81, 5.36, -10.28, -1.33, 5.52, -5.38, 55.4 }, { 5.6, -9.01, 7.86, -15.52, -1.31, 8.03, -2.01, 53.75 }, { 6.5, -8.9, 7.2, -15.71, -0.44, 8.7, -5.23, 53.07 }, { 7.4, -13.35, 4.56, -18.3, -0.04, 5.14, -8.71, 50.21 }, { 8.1, -10.98, 3.99, -19.38, -0.65, 3.35, -10.15, 47.14 }, { 8.8, -9.5, 3.6, -19.5, 0, 2.7, -10, 44 }, { 9.55, -9.61, 3.75, -19.69, 0, 2.81, -9.85, 44.75 }, { 10.3, -9.8, 4, -20, 0, 3, -9.6, 46 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		-- Игрок прыгает и машет: «эй, я тут».
		local hey = hill(t, 0.9, 1.05, 1.95, 2.15)
		v.man.at += V3(0, 0.55 * hey * max(0, sin((t - 1.0) * 14)), 0)
		v.hands.R, v.hands.L = V3(0.45 * hey * sin(t * 15), 0, 0), V3(0.45 * hey * sin(t * 15), 0, 0)
		-- Тянет в себя воздух, потом зевает: всё дрожит.
		v.add("Jaw", 0.03 * hill(t, 2.8, 2.9, 3.2, 3.35) * sin(t * 44), 0, 0)
		v.add("Crown", 0.03 * hill(t, 2.85, 2.95, 3.3, 3.5) * sin(t * 26), 0, 0)
		-- Спит: панцирь ходит, голова чуть всплывает на вдохе.
		local nap = ease((t - 7.8) / 0.5)
		local breath = sin((t - 7.8) * 2 * pi / 1.5)
		v.body += V3(0, 0.13 * nap * breath, 0)
		v.add("Chest", 0.03 * nap * breath, 0, 0)
		v.add("Neck", -0.02 * nap * breath, 0, 0)
		v.add("Crown", 0.03 * nap * sin((t - 8.1) * 2 * pi / 1.5), 0, 0.02 * nap * sin(t * 1.7))
		v.add("Jaw", -0.1 * nap * max(0, -breath), 0, 0)
		-- Привалился к морде и дышит с ней в такт.
		v.man.at += V3(0, 0, 0.05 * ease((t - 9.5) / 0.4) * breath)
	end,
	after = function(c: Cuddle.Scene, v: any, t: number)
		local man: any = c.man
		local k = ease((t - 4.14) / 0.24) * (1 - ease((t - 7.84) / 0.16))
		if k <= 0 then
			return
		end
		local seat = c.base:PointToObjectSpace(Cuddle.on(c, "Head", SEAT))
		local x, y, z = Puppet.at(SLIDE, t)
		-- Голова рухнула быстрее, чем он: на миг повис, потом плюхнулся и поехал.
		local hop = 1.2 * hill(t, 4.16, 4.28, 4.28, 4.46) + 0.5 * hill(t, 6.86, 6.95, 6.95, 7.1) + 2.0 * hill(t, 7.16, 7.4, 7.42, 7.62)
		local ride = seat + V3(0, 1.0 + hop - (man.stand - 0.09), 0)
		v.man.at = (v.man.at :: Vector3):Lerp(ride:Lerp(V3(x, y, z), ease((t - 7.54) / 0.14)), k)
		local swing = 0.35 * sin(t * 6) * hill(t, 5.6, 5.9, 6.6, 7.0)
		v.hang = { k = k, L = V3(-1.0, -1.35 + 0.3 * hop, -1.05 + swing), R = V3(1.0, -1.35 + 0.3 * hop, -1.05 - swing) }
	end,
	cues = {
		{ 1.95, function(c: Cuddle.Scene) snow(c, -2.2, -3.4, 7, 1.4, 9) Sound.play("land", 0.7, 0.35) end },
		{ 2.4, function() Sound.voice("grove_tortoise", "puff", nil, 0.4) end }, { 2.5, function(c: Cuddle.Scene) wind(c, true, 9) end }, { 2.68, function(c: Cuddle.Scene) wind(c, true, 9) end },
		{ 2.88, function(c: Cuddle.Scene) wind(c, false, 14) Sound.voice("grove_tortoise", "big", nil, 0.35) end }, { 3.02, function(c: Cuddle.Scene) wind(c, false, 12) end }, { 3.16, function(c: Cuddle.Scene) wind(c, false, 8) end },
		{ 3.42, function(c: Cuddle.Scene) snow(c, 0, -15.7, 9, 1.3, 11) Sound.play("land", 1.2, 0.45) end },
		{ 3.66, function(c: Cuddle.Scene) snow(c, 0, -9, 18, 2.2, 15) Fx.shake(0.35) Sound.play("snow_hit", 0.6, 0.6) end },
		{ 4.14, function() Sound.play("jump", 1.1, 0.5) end },
		{ 5.1, function(c: Cuddle.Scene) snow(c, 2.2, -3.2, 7, 1.4, 9) Sound.play("land", 0.7, 0.35) end },
		{ 5.66, function(c: Cuddle.Scene) leaves(c, 16, 0, -3.5) Sound.play("snow_man", 1.2, 0.4) end }, { 5.85, function(c: Cuddle.Scene) leaves(c, 14, -2, -4) end }, { 6.05, function(c: Cuddle.Scene) leaves(c, 14, 1.5, -4.5) end }, { 6.3, function(c: Cuddle.Scene) leaves(c, 10, -1, -5) end },
		{ 7.52, function(c: Cuddle.Scene) snow(c, 0, -9, 26, 2.6, 20) leaves(c, 10, 0, -2) Fx.shake(0.7) Sound.play("crash", 0.7, 0.6) end },
		{ 7.6, function() Sound.play("boing", 0.8, 0.35) end },
		{ 8.0, function(c: Cuddle.Scene) snow(c, 0, -11.4, 12, 1.6, 14) Sound.play("land", 1.1, 0.45) end },
		{ 8.3, function() Sound.voice("grove_tortoise", "call", nil, 0.25) end }, { 9.8, function() Sound.voice("grove_tortoise", "call", nil, 0.25) end },
	},
}
local kit: any = WAY
kit.kit = { neck = neck, snow = snow, leaves = leaves, REST = REST, MEET = MEET, DOWN = DOWN, UP = UP }
return WAY
