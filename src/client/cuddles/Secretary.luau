--!strict
-- Птица-секретарь. Старшина: оглядела новобранца с головы до пят, поправила честь не той рукой и повела маршировать.
-- Главный миг: «Стой!» Оба топнули разом, хохолок раскрылся веером. А потом, пока никто не видит, прижала его крылом и потёрлась головой.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3 = Vector3.new
local sin, pi, abs, max = math.sin, math.pi, math.abs, math.max
local hill, ease = Cuddle.hill, Cuddle.ease

local OF: Cuddle.Species = {
	soft = {
		Tail = { V3(0, -0.3, 1.2), 2.8, 0.3, 24, 0.45 }, TailAL2 = { V3(0, -0.2, 1.4), 1.8, 0.45, 26, 0.6 }, TailAR2 = { V3(0, -0.2, 1.4), 1.8, 0.45, 26, 0.6 },
		Crest = { V3(0, 1.5, 0.3), 3, 0.3, 40, 0.5 }, CrestL = { V3(-0.8, 1.2, 0.3), 2.8, 0.3, 40, 0.5 }, CrestR = { V3(0.8, 1.2, 0.3), 2.8, 0.3, 40, 0.5 },
	},
	legs = { "LegL", "LegR" }, toe = 1.0, paw = 0.4, hull = {},
	poles = { LegL = V3(-0.1, 0, -1), LegR = V3(0.1, 0, -1) },
	spine = { "Chest", "Neck", "Head" },
}
local NAMES = { "Chest", "Neck", "Head" }
local PROUD, DOWN = { 0.05, 0.1, 0 }, { -0.12, -0.35, -0.15 }
-- Крылья: плечо, локоть, кисть. Числа левого, правое зеркально.
local FOLD = { V3(0, 0, 0), V3(0, 0, 0), V3(0, 0, 0) }
local HONOR = { V3(-0.64, 0.17, 0.28), V3(-1.07, 0.38, 0.29), V3(-1.06, 0.44, 0.41) }
local WIDE = { V3(-0.41, -0.63, -0.3), V3(-0.3, -0.5, -0.19), V3(-0.12, -0.25, -0.12) }
local OPEN = { V3(-0.34, -0.38, -0.2), V3(-0.22, -0.31, -0.11), V3(-0.09, -0.09, -0.04) } -- над его головой, сзади
local WRAP = { V3(0.02, -0.18, -0.01), V3(-0.07, -0.52, -0.16), V3(-0.38, -0.97, -0.48) } -- за спиной игрока, кисть на его дальнем плече
local function wing(bones: any, side: string, list: any)
	local s = if side == "L" then 1 else -1
	for i = 1, 3 do
		local keys = {}
		for _, k in list do
			local p = k[2][i]
			table.insert(keys, { if k[1] > 0 then k[1] + 0.03 * (i - 1) else 0, p.X, p.Y * s, p.Z * s, snap = k.snap } :: any)
		end
		bones[`Wing{side}{i}`] = keys
	end
end
-- Хохолок веером: 1 раскрыт.
local function fan(v: any, k: number)
	v.add("Crest", 0.35 * k, 0, 0)
	v.add("CrestL", 0.2 * k, 0, 0.5 * k)
	v.add("CrestR", 0.2 * k, 0, -0.5 * k)
end
local function stay(): { [string]: { any } }
	return { LegL = { { 0, "s", 0, 0, 0 } }, LegR = { { 0, "s", 0, 0, 0 } } }
end

local GO, HALT, FAR = 3.95, 6.75, -9
local X = -3.3
local PATH = { { 0, 0, 0, 0 }, { GO, 0, 0, 0 }, { GO + 0.45, 0, FAR * 0.13, 0 }, { GO + 0.9, 0, FAR * 0.3, 0 }, { GO + 1.4, 0, FAR * 0.5, 0 }, { GO + 1.9, 0, FAR * 0.7, 0 }, { GO + 2.3, 0, FAR * 0.87, 0 }, { HALT - 0.15, 0, FAR, 0 }, { 12, 0, FAR, 0 } }
local feet = stay()
for _, k in { { 0.22, "s", 0, 0, 0 }, { 0.42, "s", 0, 0, 0, lift = 1.6 } } do
	table.insert(feet.LegR, k)
end
Kit.walk(feet :: any, PATH, GO, HALT - 0.5, 0.92, 2.1, { LegL = 0, LegR = 0.5 })
local stand = feet.LegR[#feet.LegR]
for _, k in { { HALT - 0.42, "s", stand[3], stand[4], stand[5] }, { HALT - 0.03, "s", 0, FAR, 0, lift = 2.8 } } do
	table.insert(feet.LegR, k)
end
local last = feet.LegL[#feet.LegL]
last[4] = FAR
local body: { any }, turn: { any } = { { 0, 0, 0, 0 }, { 0.42, 0, 0.05, 0 }, { 0.5, 0, -0.12, 0 }, { 1.0, 0, 0, 0 }, { 1.5, 0, -0.2, -0.2 }, { 1.95, 0, 0.05, 0.05 }, { 2.6, 0, -0.25, -0.3 }, { 3.0, 0, 0, 0 } }, { { 0, 0.05 }, { 1.0, 0.05 }, { 1.5, -0.12 }, { 1.95, 0.08 }, { 2.62, -0.15 }, { 3.0, 0.05 } }
Kit.trail(body, turn, PATH, GO, HALT - 0.15, 0, function()
	return 0
end)
for _, k in { { HALT - 0.04, 0, 0, FAR }, { HALT + 0.08, 0, -0.3, FAR }, { HALT + 0.35, 0, 0.1, FAR }, { 7.5, 0, 0, FAR }, { 8.0, -0.3, -0.1, FAR }, { 12, -0.3, -0.1, FAR } } do
	table.insert(body, k)
end
for _, k in { { HALT, 0.15 }, { HALT + 0.1, -0.05 }, { HALT + 0.35, 0.12 }, { 7.5, 0.05 }, { 8.0, 0, 0, 0.08 }, { 12, 0, 0, 0.08 } } do
	table.insert(turn, k)
end

local WAY: Cuddle.Way = {
	id = "dune_secretary", long = 9.9, of = OF, spot = V3(0.5, -13, 0), quick = { { 2.5, 3.0 }, { HALT - 0.1, HALT + 0.6 } }, leave = { { 0.5, GO - 0.1, nil :: any, 9.4 } }, show = { 7.9, 11 },
	body = body, turn = turn, feet = feet :: any,
	bones = Kit.chain(NAMES, 0.04, {
		{ 0, PROUD }, { 0.95, PROUD }, { 1.15, DOWN, V3(0.25, 0, 0) }, { 1.35, DOWN, V3(0.25, 0, 0.1) }, { 1.55, DOWN, V3(-0.5, 0, 0.1) }, { 1.75, DOWN, V3(-0.5, 0, -0.1) }, { 1.95, PROUD, V3(0.1, 0, 0) }, { 2.4, PROUD, V3(0, 0, 0) }, { 2.5, PROUD, V3(0, 0, 0.3) },
		{ 2.62, { -0.2, -0.55, -0.35 }, V3(0, -0.12, 0) }, { 2.72, { -0.15, -0.4, -0.2 }, V3(0, -0.1, 0) }, { 3.0, PROUD, V3(0, 0, 0) }, { 3.2, PROUD, V3(-0.25, 0, 0) }, { 3.35, PROUD, V3(0.05, 0, 0) }, { 3.7, PROUD, V3(0, 0.6, 0) }, { GO - 0.05, PROUD }, { HALT - 0.4, PROUD, V3(0.1, 0, 0) }, { HALT + 0.05, { -0.1, -0.2, 0 } }, { HALT + 0.3, { 0.12, 0.2, 0.1 } },
		{ 7.2, PROUD }, { 7.32, PROUD, V3(0, -0.8, 0) }, { 7.5, PROUD, V3(0, -0.8, 0) }, { 7.62, PROUD, V3(0, 0.6, 0) }, { 7.78, PROUD, V3(0, 0.5, 0) }, { 8.15, { 0.04, 0.05, 0.1 }, V3(0, 0.3, 0.3) }, { 8.5, { 0.04, 0.08, 0.16 }, V3(0, 0.3, 0.5) }, { 8.85, { 0.04, 0.03, 0.08 }, V3(0, 0.35, 0.25) }, { 9.2, { 0.04, 0.08, 0.16 }, V3(0, 0.3, 0.5) }, { 9.6, { 0.04, 0.05, 0.1 }, V3(0, 0.3, 0.35) }, { 12, { 0.04, 0.05, 0.12 }, V3(0, 0.3, 0.4) },
	}),
	eyes = { { 0, 0 }, { 1.1, 0.4 }, { 1.9, 0.4 }, { 2.0, 0 }, { 2.45, 0.45 }, { 2.95, 0 }, { 8.1, 0 }, { 8.3, 1 }, { 12, 1 } },
	man = {
		at = {
			{ 0, 0.5, -0.03, -13 }, { 0.9, 0, -0.07, -5.3 }, { 1.2, 0, -0.03, -5.3 }, { 1.95, 0, 0, -5.35 }, { 2.62, 0, 0, -5.35 }, { 2.7, 0, -0.12, -5.6 }, { 3.0, 0, 0, -5.4 }, { 3.2, -0.6, -0.08, -5.0 }, { 3.55, X, -0.12, -2.4 }, { 3.85, X, -0.05, 0.1 }, { GO, X, -0.02, 0 }, { GO + 0.45, X, -0.02, FAR * 0.13 }, { GO + 0.9, X, -0.02, FAR * 0.3 }, { GO + 1.4, X, -0.02, FAR * 0.5 },
			{ GO + 1.9, X, -0.02, FAR * 0.7 }, { GO + 2.3, X, -0.02, FAR * 0.87 }, { HALT - 0.15, X, -0.02, FAR }, { HALT + 0.05, X, -0.1, FAR }, { HALT + 0.25, X, 0.7, FAR }, { HALT + 0.48, X, -0.25, FAR }, { 7.4, X, -0.03, FAR }, { 7.9, X, -0.04, FAR }, { 8.15, X - 0.2, -0.05, FAR - 0.7 }, { 12, X - 0.15, -0.05, FAR - 0.7 },
		},
		turn = { { 0, -0.13, pi, 0 }, { 0.9, 0.05, pi, 0 }, { 3.0, 0.03, pi, 0 }, { 3.2, -0.1, pi - 0.5, 0 }, { 3.5, -0.1, pi - 0.6, 0 }, { 3.85, 0, 0, 0 }, { GO, 0.03, 0, 0 }, { HALT, 0.04, 0, 0 }, { 7.5, 0, 0, 0 }, { 8.15, 0, -0.1, -0.12 }, { 12, 0, -0.1, -0.12 } },
		chest = { { 0, -0.05 }, { 0.95, 0 }, { 1.2, 0.14 }, { 2.6, 0.14 }, { 2.7, -0.2 }, { 3.0, 0.14 }, { 3.2, -0.1 }, { GO, 0.14 }, { HALT, 0.14 }, { HALT + 0.25, 0.1 }, { HALT + 0.5, -0.12 }, { 7.4, 0.1 }, { 8.2, 0.02, -0.1 }, { 12, 0.02, -0.1 } },
		nod = { { 0, 0.1 }, { 1.0, 0.05 }, { 1.2, 0.15 }, { 2.6, 0.12 }, { 2.72, -0.2 }, { 3.0, 0.12 }, { GO, 0.12 }, { HALT + 0.25, 0 }, { 7.3, 0.1 }, { 8.2, 0.05, 0, -0.2 }, { 8.9, 0.05, 0, -0.1 }, { 12, 0.05, 0, -0.2 } },
		gaze = { { 0, "Head", 0, 6, -2, hold = 2.6 }, { 2.7, "l", 0.2, 0.6, -0.8, hold = 0.1 }, { 3.0, "Head", 0, 6, -2, hold = 0.3 }, { 3.9, "w", X, 5, -30, hold = 1.0 }, { 5.2, "Head", 0, 6, -2, hold = 0.35 }, { 5.8, "w", X, 5, -34, hold = 1.0 }, { 7.0, "Head", 0, 6, -2, hold = 0.5 }, { 8.1, "w", -4.5, 4.8, -24, hold = 4 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.6 }, { 1.2, "r", 0.12, -1.75, 0 }, { 2.7, "r", 0.12, -1.75, 0 }, { 2.98, "h", 0.72, 0.28, -0.42, n = V3(0.5, 0, -0.8), hold = 0.12 }, { 3.35, "r", 0.6, -0.9, -0.7 }, { GO, "r", 0.2, -1.6, -0.3 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.6 }, { 1.2, "l", 0.12, -1.75, 0 }, { 2.05, "l", 0.12, -1.75, 0 }, { 2.28, "h", -0.72, 0.28, -0.42, n = V3(-0.5, 0, -0.8), hold = 0.3 }, { 2.72, "l", 0.7, -0.6, -0.8 }, { 2.95, "l", 0.12, -1.75, 0 }, { 3.35, "l", 0.6, -0.9, -0.7 }, { GO, "l", 0.2, -1.6, 0.3 },
		},
		air = { { HALT + 0.06, HALT + 0.44, 0 } },
	},
	cam = {
		{ 0, -12.61, 7.53, -10.47, 0.08, 4.65, -3.37, 58.88 }, { 1.0, -13.81, 6.81, -3.29, 0.15, 5.23, -3.35, 51.39 }, { 1.9, -10.06, 4.47, -2.21, -1.28, 4.5, -1.79, 57.01 }, { 3.0, -10.47, 5.6, -4.93, -1.5, 4.99, -3.07, 62 }, { 3.7, -10.97, 5.83, -9.12, -1.31, 3.82, -1.78, 53.6 }, { GO + 0.9, -6.4, 3.4, -13, -1.7, 4.3, -2.7, 54 }, { GO + 1.9, -6, 3.1, -16.8, -1.7, 4.3, -6.3, 54 }, { HALT - 0.1, -5.6, 2.8, -19.4, -1.7, 4.6, -9, 54 }, { HALT + 0.35, -4.44, 3.38, -21.12, -2.09, 4.68, -8.54, 56.37 }, { 7.9, -5.34, 5.08, -19.87, -1.57, 4.62, -8.96, 52.52 }, { 8.9, -3.46, 3.94, -20.86, -1.72, 5.03, -8.95, 55.09 }, { 9.9, -4.61, 4.73, -18.11, -1.88, 3.84, -8.79, 55.96 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		-- Марш: раз-два, колени выше, голова птицы клюёт в такт.
		local go = hill(t, GO + 0.05, GO + 0.2, HALT - 0.6, HALT - 0.42)
		local w = (t - GO) / 0.46 * pi
		v.body += V3(0, 0.12 * go * abs(sin(w)), 0)
		v.add("Neck", 0.09 * go * sin(w * 2), 0, 0)
		v.add("Head", -0.09 * go * sin(w * 2), 0, 0)
		v.add("Tail", 0.05 * sin(t * 1.9), 0.2 * go * sin(w), 0)
		v.feet.LF, v.feet.RF = V3(0, 0.95 * go * max(0, sin(w)), -0.35 * go * max(0, sin(w))), V3(0, 0.95 * go * max(0, -sin(w)), -0.35 * go * max(0, -sin(w)))
		v.man.at += V3(0, 0.08 * go * abs(sin(w)), 0)
		-- Топнула напоследок: колено до груди.
		local up = hill(t, HALT - 0.42, HALT - 0.2, HALT - 0.12, HALT)
		v.feet.RF += V3(0, 1.3 * up, -0.4 * up)
		fan(v, 0.25 * hill(t, 1.9, 2.0, 2.4, 2.6) - 0.3 * hill(t, 1.1, 1.3, 1.7, 1.9) + 1.1 * hill(t, HALT, HALT + 0.1, 7.2, 7.8) + 0.5 * hill(t, 8.3, 8.6, 12, 13) * (1 + 0.3 * sin(t * 9)))
	end,
	cues = {
		{ 0.42, function(c: Cuddle.Scene) Kit.snow(c, 0.6, -0.8, 7, 1.1, 10) Sound.play("land", 1.2, 0.4) end }, { 2.0, function() Sound.play("click", 0.8, 0.45) end }, { 2.62, function() Sound.play("click", 1.4, 0.45) end }, { 2.7, function() Sound.play("oops", 1.2, 0.25) end },
		{ HALT, function(c: Cuddle.Scene) Kit.snow(c, 0.5, FAR - 0.6, 18, 2, 17) Kit.snow(c, X, FAR - 0.3, 12, 1.5, 13) Fx.shake(0.5) Sound.play("snow_hit", 0.8, 0.7) end }, { HALT + 0.06, function() Sound.play("win", 1, 0.3) end },
		{ 8.05, function() Sound.play("snow_man", 1.2, 0.3) end }, { 8.5, function() Sound.voice("dune_secretary", "call", nil, 0.25) end },
	},
}
-- Руки игрока на марше: отмашка в такт, чётко.
local man: any = WAY.man
for i = 0, 5 do
	local t, s = GO + 0.23 + 0.46 * i, if i % 2 == 0 then 1 else -1
	table.insert(man.R, { t, "r", 0.12, -0.75 - 0.85 * (0.5 - 0.5 * s), -0.75 - 0.75 * s })
	table.insert(man.L, { t, "l", 0.12, -0.75 - 0.85 * (0.5 + 0.5 * s), -0.75 + 0.75 * s })
	table.insert(WAY.cues, { GO + 0.42 + 0.46 * i, function(c: Cuddle.Scene) Kit.snow(c, 0, FAR * (i + 1) / 6 - 0.5, 4, 0.8, 8) Sound.play("snow_kick", 1.3 + 0.15 * (i % 2), 0.3) end })
end
table.sort(WAY.cues, function(a: any, b: any)
	return a[1] < b[1]
end)
for _, k in { { HALT - 0.02, "r", 0.12, -1.75, 0 }, { HALT + 0.25, "r", 1.1, 0.7, -0.3 }, { HALT + 0.5, "r", 0.7, -0.9, -0.6 }, { 7.6, "r", 0.5, -1.4, -0.3 }, { 8.2, "Chest", -0.95, 4.3, -0.75, n = V3(-0.8, 0.2, -0.55), up = 0.06, hold = 4 } } do
	table.insert(man.R, k)
end
for _, k in { { HALT, "l", 0.12, -1.75, 0 }, { HALT + 0.27, "l", 1.1, 0.6, -0.3 }, { HALT + 0.5, "l", 0.7, -1.0, -0.6 }, { 7.6, "l", 0.4, -1.5, -0.2 }, { 8.5, "l", 0.7, 0.9, -0.7 }, { 9.0, "l", 0.7, 1.1, -0.6 }, { 12, "l", 0.7, 1.0, -0.6 } } do
	table.insert(man.L, k)
end
local wings: any = WAY.bones
wing(wings, "R", { { 0, FOLD }, { HALT - 0.05, FOLD }, { HALT + 0.12, WIDE, snap = true }, { 7.1, WIDE }, { 7.45, FOLD }, { 12, FOLD } })
-- Честь тем крылом, что к камере: игрок сперва отвечает не той рукой.
wing(wings, "L", { { 0, FOLD }, { 1.86, FOLD }, { 2.02, HONOR, snap = true }, { 2.45, HONOR }, { 2.62, FOLD }, { 2.88, FOLD }, { 3.05, HONOR }, { 3.2, HONOR }, { 3.42, FOLD }, { HALT - 0.05, FOLD }, { HALT + 0.12, WIDE, snap = true }, { 7.1, WIDE }, { 7.4, FOLD }, { 7.75, FOLD }, { 8.0, OPEN }, { 8.35, WRAP }, { 12, WRAP } })
local kit: any = WAY
kit.kit = { NAMES = NAMES, PROUD = PROUD, DOWN = DOWN, FOLD = FOLD, HONOR = HONOR, WIDE = WIDE, WRAP = WRAP, wing = wing, fan = fan, stay = stay }
return WAY
