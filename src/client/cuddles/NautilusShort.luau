--!strict
-- Короткие встречи с наутилусом: ладушки в четыре пары рук и гребень вместо ксилофона.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local FULL: any = require(script.Parent.Nautilus)
local kit = FULL.kit

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local hill, ease = Cuddle.hill, Cuddle.ease
local OF: Cuddle.Species = FULL.of
local arms, at, ripple, glitter = kit.arms, kit.at, kit.ripple, kit.glitter
local HUES = kit.HUES

-- Ладушки. Щупальца хлопают по ладоням всё быстрее, последний хлопок общий: обоих разбрасывает.
local UP = { 0.5, -0.15, -0.5, -1.2, 0.85, -0.6 }
local ALL, Z = 4.0, -6.95
-- Хлопок: секунда, ладонь, какое щупальце.
local BEATS = { { 1.3, "R", "C" }, { 1.62, "L", "C" }, { 1.94, "R", "A" }, { 2.26, "L", "A" }, { 2.52, "R", "C" }, { 2.74, "L", "C" }, { 2.94, "R", "A" }, { 3.12, "L", "A" }, { 3.29, "R", "C" }, { 3.45, "L", "C" } }
local function tip(t: number, hand: string, arm: string, hold: number?): any -- гость стоит напротив: его правая у левого щупальца
	local s = if hand == "R" then -1 else 1
	local p = if arm == "C" then V3(0.35 * s, 1.6, -3.78) else V3(1.85 * s, 1.6, -3.03)
	return { t, `Tent{arm}{if s < 0 then "L" else "R"}2`, p.X, p.Y, p.Z, n = V3(0, 0, -1), up = 0.04, hold = hold }
end
local bones: any = {
	Head = { { 0, 0.05 }, { 0.8, 0.12 }, { 3.5, 0.12 }, { ALL - 0.12, 0.3 }, { ALL + 0.08, -0.2 }, { ALL + 0.4, 0.25 }, { 7, 0.1 } },
	Crest = { { 0, 0 }, { 7, 0 } },
}
arms(bones, { at(0, kit.OPEN), at(0.7, kit.OPEN), at(1.0, UP), at(3.45, UP), at(ALL - 0.15, kit.HIDE), at(ALL - 0.04, UP), at(ALL + 0.2, kit.FLY), at(5.0, kit.OPEN), at(7, kit.OPEN) })
local R, L = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.5 }, { 1.02, "r", 0.5, -0.3, -0.6 } } :: { any }, { { 0, "l", 0.22, -1.95, -0.1, hold = 0.5 }, { 1.05, "l", 0.5, -0.3, -0.6 } } :: { any }
for i, b in BEATS do
	local list, side, s = if b[2] == "R" then R else L, if b[2] == "R" then "r" else "l", if b[3] == "C" then 0.15 else 0.7
	table.insert(list, tip(b[1] :: number, b[2] :: string, b[3] :: string, 0.03))
	table.insert(list, { (b[1] :: number) + 0.16, side, s, -0.35, -0.55 })
end
for hand, list in { R = R, L = L } :: { [string]: { any } } do
	local side = if hand == "R" then "r" else "l"
	for _, k in { { ALL - 0.15, side, 0.75, 0.7, 0.35 }, tip(ALL, hand, "C", 0.05), { ALL + 0.28, side, 1.2, 0.9, 0.1 }, { ALL + 0.5, side, 0.8, -1.05, 0.4, hold = 0.25 }, { 5.0, side, 0.65, 1.35, -0.3 }, { 7, side, 0.65, 1.35, -0.3 } } :: { any } do
		table.insert(list, k)
	end
end
local CLAP: Cuddle.Way = {
	id = "crystal_nautilus", long = 5.7, come = 0.7, of = OF, spot = V3(-0.4, -16, 0), quick = { { ALL - 0.2, ALL + 0.6 } }, leave = { { 0.8, 5.7, nil :: any, 5.7 } },
	feet = {},
	body = { { 0, 0, 0.1, 0 }, { 0.95, 0, 0.35, 0 }, { 3.5, 0, 0.35, 0 }, { ALL - 0.15, 0, 0.2, 0.9 }, { ALL, 0, 0.35, -0.1, snap = true } :: any, { ALL + 0.35, 0, 1.5, 1.6 }, { ALL + 0.75, 0, 0.1, 1.2 }, { 5.1, 0, 0.3, 0.8 }, { 7, 0, 0.2, 0.8 } },
	turn = { { 0, 0 }, { 0.95, 0.05 }, { 3.5, 0.05 }, { ALL - 0.15, 0.3 }, { ALL, -0.15 }, { ALL + 0.15, 0.35 }, { ALL + 0.8, 0, 2 * pi, 0 }, { 7, 0, 2 * pi, 0 } },
	bones = bones,
	man = {
		at = { { 0, -0.4, -0.03, -16 }, { 0.8, 0, -0.1, Z }, { 3.5, 0, -0.1, Z }, { ALL - 0.15, 0, -0.2, Z - 0.5 }, { ALL, 0, -0.05, Z - 0.1 }, { ALL + 0.25, 0, 0.6, Z - 1.5 }, { ALL + 0.45, 0, -1.6, Z - 2.6, snap = true } :: any, { 7, 0, -1.6, Z - 2.6 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.8, 0.02, pi - 0.25, 0 }, { 3.5, 0, pi - 0.3, 0 }, { ALL - 0.15, 0.15, pi - 0.3, 0 }, { ALL, -0.12, pi - 0.2, 0 }, { ALL + 0.25, 0.55, pi - 0.3, 0 }, { ALL + 0.45, 0.25, pi - 0.45, 0 }, { 5, 0.05, pi - 0.5, 0 }, { 7, 0.05, pi - 0.5, 0 } },
		chest = { { 0, -0.05 }, { 0.9, 0.03 }, { 3.5, 0.03 }, { ALL - 0.15, 0.25 }, { ALL, -0.2 }, { ALL + 0.25, 0.3 }, { ALL + 0.5, -0.1 }, { 5, 0.12 }, { 7, 0.1 } },
		nod = { { 0, 0.05 }, { 1, 0 }, { 3.5, 0 }, { ALL - 0.15, 0.2 }, { ALL + 0.25, -0.2 }, { 5, 0.25 }, { 7, 0.2 } },
		gaze = { { 0, "Head", 0, 2.2, -1.5, hold = 7 } },
		R = R, L = L,
		seat = { { ALL + 0.25, 0 }, { ALL + 0.45, -1 }, { 9, -1 } }, air = { { ALL + 0.04, ALL + 0.45, 0.2 } },
	},
	cam = {
		{ 0, -15.29, 4.28, -8.89, 1, 2.75, -4.47, 60.51 }, { 1.0, -9.57, 3.61, -3.35, -0.5, 3.52, -2.75, 51.64 }, { 2.2, -9.83, 6, 2.84, 1.28, 2.43, -5.05, 51.38 }, { 3.4, -8.03, 6.05, -2.2, 0.54, 3.56, -3.73, 54.45 }, { ALL + 0.4, -11.38, 4.12, -7.64, -0.38, 3.32, -3.84, 62 }, { 5.05, -10.78, 4.12, -8.52, 0, 3.25, -4.6, 55.88 }, { 5.7, -10.4, 4, -8.6, 0, 3, -4.6, 54 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		ripple(v, t, 0.5)
		-- На каждый хлопок щупальце бьёт навстречу, оба пружинят в такт.
		for _, b in BEATS do
			local u = t - (b[1] :: number)
			if abs(u) < 0.3 then
				local hit = hill(u, -0.13, 0, 0.02, 0.16)
				local s = if b[2] == "R" then "L" else "R"
				v.add(`Tent{b[3]}{s}`, 0.35 * hill(u, -0.26, -0.12, -0.1, 0) - 0.4 * hit, 0, 0)
				v.body += V3(0, -0.15 * hit, (if b[3] == "A" then -0.65 else -0.1) * hit)
				v.turn += V3(0, (if s == "L" then -1 else 1) * (if b[3] == "A" then 0.38 else 0.1) * hit, (if s == "L" then 0.07 else -0.07) * hit)
				v.man.at += V3(0, -0.12 * hit, 0)
				v.man.chest += V3(0, (if s == "L" then 0.2 else -0.2) * hit, 0)
				v.man.nod += V3(0.1 * hit, 0, (if s == "L" then 0.12 else -0.12) * hit)
			end
		end
		-- Радуются: гость трясёт кулаками, наутилус подпрыгивает.
		local joy = hill(t, 4.9, 5.05, 5.6, 6)
		v.hands.R, v.hands.L = V3(0, 0.3 * joy * sin(t * 18), 0), V3(0, 0.3 * joy * sin(t * 18 + 1), 0)
		v.body += V3(0, 0.55 * joy * abs(sin(t * 8)), 0)
		v.add("Head", 0.12 * joy * sin(t * 16), 0, 0)
	end,
	cues = {
		{ ALL, function(c: Cuddle.Scene) Fx.shake(0.25) for _, s in { "L", "R" } do glitter(c, `TentC{s}2`, V3(if s == "L" then -0.35 else 0.35, 1.6, -3.8), 9, 16) end Sound.play("smash", 1.5, 0.3) Sound.play("win", 1.5, 0.3) end },
		{ ALL + 0.46, function(c: Cuddle.Scene) Kit.snow(c, 0, Z - 2.6, 14, 1.4, 11) Sound.play("snow_hit", 1.1, 0.45) end }, { ALL + 0.76, function(c: Cuddle.Scene) Kit.snow(c, 0, 1.4, 10, 1.2, 9) end },
	},
}
for i, b in BEATS do
	table.insert(CLAP.cues, { b[1], function(c: Cuddle.Scene)
		local s = if b[2] == "R" then "L" else "R"
		Fx.burst(CF(Cuddle.on(c, `Tent{b[3]}{s}2`, V3((if b[3] == "C" then 0.35 else 1.85) * (if s == "L" then -1 else 1), 1.6, -3.4))), 7, { color = HUES[1 + (i - 1) % 6], color2 = Color3.new(1, 1, 1), size = 0.5, life = 0.45, speed = 9, spread = 180, glow = 1 })
		Sound.play("snow_hit", 1.7 + 0.05 * i, 0.3)
	end } :: any)
end
table.sort(CLAP.cues, function(a: any, b: any) return a[1] < b[1] end)

-- Ксилофон. Провёл пальцем по гребню, запело. Наутилус сам проворачивает раковину под рукой, пока вместо кристалла не приедет голова вверх ногами.
local NOTES = { 1.1, 1.72, 2.3, 2.62, 2.9, 3.14, 3.36 } -- когда какой кристалл проходит под ладонью
local TONE = { 1, 1.12, 1.26, 1.33, 1.5, 1.68, 1.89 }
local SPIKES = { V3(0, 3.28, 3), V3(0, 4.4, 2.7), V3(0, 5.2, 1.9), V3(0, 5.5, 0.6), V3(0, 5.1, -0.35), V3(0, 4.4, -0.95), V3(0, 3.7, -1.1) }
local FACE, HOME = 3.85, 5.5
local TOUCH, S = V3(0.15, 4.35, 4.85), 6.25
local wheel: { any } = { { 0, 0 }, { 0.95, 0 }, { 1.1, 0.1 }, { 1.55, 0.05 }, { 1.72, 0.63 }, { 1.98, 0.6 }, { 2.3, 1.12 }, { 2.62, 1.66 }, { 2.9, 2.06 }, { 3.14, 2.41 }, { 3.36, 2.72 }, { FACE, 3.3 }, { FACE + 0.3, 3.1 }, { HOME, 3.16 }, { HOME + 0.6, -0.12 }, { HOME + 0.85, 0.04 }, { 7, 0 } }
local tune: any = {
	Head = { { 0, 0 }, { 0.9, 0 }, { 1.2, 0.2 }, { 1.6, 0 }, { 3.2, 0 }, { FACE, -0.15 }, { 4.1, -0.05, 0, 0.12 }, { 4.5, -0.05, 0, -0.12 }, { HOME, 0 }, { 7, 0.1 } },
	Crest = { { 0, 0 }, { 7, 0 } },
}
arms(tune, { at(0, kit.OPEN), at(1.05, kit.OPEN), at(1.2, kit.HIDE), at(1.7, kit.OPEN), at(2.3, kit.FLY), at(3.3, kit.FLY), at(FACE, { -0.5, -0.35, -0.7, -0.5, -0.75, -0.6 }), at(4.2, { -0.3, 0.1, -0.7, -0.4, -0.25, -0.6 }), at(4.35, { -0.45, 0, -0.7, -0.5, -0.55, -0.6 }), at(HOME, { -0.5, -0.35, -0.7, -0.5, -0.75, -0.6 }), at(HOME + 0.3, kit.FLY), at(HOME + 0.8, kit.OPEN), at(7, kit.OPEN) })
local CHIME: Cuddle.Way = {
	id = "crystal_nautilus", long = 6.5, come = 0.7, of = OF, spot = V3(0.6, 16, pi), quick = { { 1.6, 1.9 }, { HOME, HOME + 0.8 } }, leave = { { 0.7, FACE, nil :: any, FACE }, { FACE, 6.5, nil :: any, 6.5 } },
	feet = {},
	body = { { 0, 0, 0.1, 0 }, { 1.0, 0, 0.05, 0 }, { 1.2, 0, 0.35, -0.2 }, { 1.6, 0, 0.15, 0 }, { 2.3, 0, 0.35, 0 }, { FACE, 0, 0.1, 0 }, { HOME - 0.05, 0, 0.1, 0 }, { HOME + 0.35, 0, 0.9, 0 }, { HOME + 0.7, 0, 0.05, 0 }, { 7, 0, 0.1, 0 } },
	turn = wheel, bones = tune,
	man = {
		at = { { 0, 0.6, -0.03, 16 }, { 0.85, 0.3, -0.07, S }, { 3.3, 0.3, -0.07, S }, { FACE - 0.2, 0.2, -0.1, S + 1.4 }, { FACE + 0.1, 0, -0.1, S + 2.1 }, { HOME, 0, -0.1, S + 2.05 }, { HOME + 0.3, 0, -0.05, S + 1.9 }, { 7, 0, -0.05, S + 1.9 } },
		turn = { { 0, -0.13, 0, 0 }, { 0.85, 0.02, 0.35, 0 }, { 3.3, 0.02, 0.4, 0 }, { FACE, 0.18, 0.2, 0 }, { 4.2, 0, 0.3, 0 }, { 4.55, -0.05, 0.3, -0.18 }, { HOME, -0.05, 0.35, -0.15 }, { HOME + 0.4, 0.1, 0.5, 0 }, { 7, 0.05, 0.6, 0 } },
		chest = { { 0, -0.05 }, { 1, 0 }, { 3.3, 0.02 }, { FACE, 0.2 }, { 4.2, -0.05 }, { HOME, -0.05 }, { HOME + 0.4, 0.15 }, { 7, 0.08 } },
		nod = { { 0, 0.05 }, { 1, 0 }, { 1.25, 0.2, 0, 0.2 }, { 1.7, 0 }, { 3.3, 0 }, { FACE, 0.25 }, { 4.15, 0 }, { 4.55, 0, 0, -0.65 }, { HOME, 0, 0, -0.6 }, { HOME + 0.35, 0.3 }, { 7, 0.15 } },
		gaze = { { 0, "w", 0, 4.5, 3.5, hold = 3.2 }, { FACE, "Head", 0, 2.2, -1.6, hold = 0.6 }, { 4.7, "w", -10, 6, 10, hold = 0.8 }, { HOME + 0.3, "w", 0, 6, 1.4, hold = 3 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.5 }, { 0.95, "w", TOUCH.X, TOUCH.Y + 0.3, TOUCH.Z + 0.3 }, { 3.36, "w", TOUCH.X, TOUCH.Y + 0.1, TOUCH.Z + 0.1 }, { FACE - 0.15, "r", 0.9, 0.5, -0.7 }, { 4.15, "r", 0.6, -0.7, -0.8 }, { HOME, "r", 0.5, -0.6, -0.8 }, { HOME + 0.35, "r", 0.7, 1.3, -0.3 }, { 7, "r", 0.7, 1.3, -0.3 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.5 }, { 1.0, "l", 0.45, -1.3, -0.4 }, { 1.3, "l", 0.7, 0.1, -0.8 }, { 1.7, "l", 0.45, -1.3, -0.3 }, { 3.3, "l", 0.5, -1.2, -0.4 }, { FACE - 0.1, "l", 0.9, 0.6, -0.7 }, { 4.2, "l", 0.6, -0.8, -0.7 }, { HOME, "l", 0.5, -0.7, -0.8 }, { HOME + 0.38, "l", 0.7, 1.3, -0.3 }, { 7, "l", 0.7, 1.3, -0.3 } },
	},
	cam = {
		{ 0, -15.57, 5, 10.93, 0.52, 3.66, 4.2, 57.69 }, { 1.0, -12.03, 5.32, 4.48, -0.34, 3.8, 4.03, 56.92 }, { 2.1, -12.38, 4.71, 4.87, -0.01, 3.85, 3.97, 53.56 }, { 3.2, -9.93, 4.72, 5.26, 0.02, 4.38, 4.6, 62 }, { FACE + 0.1, -7.9, 6.5, 7, -0.5, 4.3, 5.6, 60 }, { 4.4, -10.9, 8.2, 9.6, 0.2, 5, 6.5, 55 }, { HOME, -11, 8.4, 8.9, 0.1, 5.1, 5.9, 55 }, { 6.2, -11.81, 4.78, 5.62, -1.49, 4.14, 3.4, 58.86 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		ripple(v, t, 0.4 * (1 - hill(t, 3.3, FACE, HOME, 5.7)))
		-- Палец щёлкает по каждому кристаллу, раковина на миг задерживается и звенит.
		local tick = 0
		for _, at in NOTES do
			tick += hill(t - at, -0.12, 0, 0.02, 0.14)
		end
		v.hands.R = V3(0, -0.35 * tick, -0.3 * tick)
		v.man.at += V3(0, -0.08 * tick, 0)
		v.man.nod += V3(-0.12 * tick, 0, 0)
		v.add("Crest", 0.02 * tick * sin(t * 60), 0, 0)
		-- Вверх ногами: покачивается, гость наклоняет голову, чтобы было как надо.
		local hang = hill(t, FACE, FACE + 0.3, HOME - 0.1, HOME)
		v.turn += V3(0, 0, 0.1 * hang * sin((t - FACE) * 4.5))
		v.man.at += V3(0, 0.05 * hill(t, HOME + 0.4, HOME + 0.5, 6, 7) * abs(sin(t * 14)), 0)
	end,
	cues = {
		{ FACE, function() Sound.voice("crystal_nautilus", "call", nil, 0.3) end },
		{ 4.24, function(c: Cuddle.Scene) glitter(c, "TentCL2", V3(-0.35, 1.7, -3.9), 5, 7) Sound.play("boing", 1.7, 0.3) end },
		{ HOME + 0.7, function(c: Cuddle.Scene) Kit.snow(c, 0, 1, 10, 1.2, 9) end },
	},
}
for i, p in SPIKES do
	local function ring(c: Cuddle.Scene, loud: number)
		Fx.burst(CF(Cuddle.on(c, "Crest", p)), 9, { color = HUES[1 + (i - 1) % 6], color2 = Color3.new(1, 1, 1), size = 0.6, life = 0.6, speed = 10, spread = 180, glow = 1 })
		Sound.play("glass", TONE[i], loud)
	end
	table.insert(CHIME.cues, { NOTES[i], function(c: Cuddle.Scene) ring(c, 0.4) end } :: any)
	table.insert(CHIME.cues, { HOME + 0.08 + 0.06 * (8 - i), function(c: Cuddle.Scene) ring(c, 0.25) end } :: any) -- обратно гаммой
end
table.sort(CHIME.cues, function(a: any, b: any) return a[1] < b[1] end)
return { CLAP, CHIME }
