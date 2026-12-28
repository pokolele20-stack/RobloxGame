--!strict
-- Кетцаль. Модель: каждая поза готова к снимку. Гость складывает рамку из пальцев, пятится, чтобы влезло, и садится в сугроб.
-- Главный миг: обиделся, что лучшее не сняли, взлетел волчком и раскрылся во всю ширину, звёзды вокруг. А потом застеснялся и лёг клювом на плечо.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local hill = Cuddle.hill

local TAIL = { V3(0, -0.3, 2), 2.6, 0.35, 26, 0.55 }
local OF: Cuddle.Species = {
	soft = { Crest = { V3(0, 1.4, 2.4), 3, 0.3, 24, 0.5 }, TailL2 = TAIL, TailR2 = TAIL, TailL3 = TAIL, TailR3 = TAIL },
	legs = { "LegBL", "LegBR" }, toe = 0.8, paw = 0.4, hull = {},
	poles = { LegBL = V3(-0.1, 0, -1), LegBR = V3(0.1, 0, -1) },
	spine = { "Chest", "Neck", "Neck2", "Head" },
}
local NAMES = { "Chest", "Neck", "Neck2", "Head" }
local TALL, STAR, NEAR, SIDE, BACK = { 0, 0.1, 0.05, -0.1 }, { 0.2, 0.35, 0.1, -0.3 }, { -0.2, -0.55, -0.45, 1.15 }, { -0.1, 0.3, 0.2, -0.5 }, { 0.15, 0.2, 0, -0.1 }
local NIGHT, ROSE = Color3.fromHex("8FE9FF"), Color3.fromHex("FF9BF0")
-- Крылья: плечо, локоть, кисть. Числа левого, правое зеркально.
local FOLD = { V3(0, 0, 0.4), V3(0, 0.5, 0.8), V3(0, 0.6, 1.2) }
local LIFT = { V3(0, 0, -0.6), V3(0, 0, -0.4), V3(0, 0, 0) }
local HALF = { V3(0, -0.1, 0.15), V3(0, 0.1, 0.35), V3(0, 0.1, 0.5) }
local WIDE = { V3(0, -0.25, 0.1), V3(0, -0.3, 0.1), V3(0, -0.3, 0.1) }
local VEIL = { V3(-0.33, -0.15, -0.16), V3(-0.61, -0.32, -0.63), V3(-0.03, -0.03, -0.17) } -- прикрыл лицо
local function wing(bones: any, side: string, list: any)
	local s = if side == "L" then 1 else -1
	for i = 1, 3 do
		local keys = {}
		for _, k in list do
			local p = k[2][i]
			table.insert(keys, { if k[1] > 0 then k[1] + 0.05 * (i - 1) else 0, p.X, p.Y * s, p.Z * s, snap = k.snap } :: any)
		end
		bones[`Wing{side}{i}`] = keys
	end
end
local function stay(): { [string]: { any } }
	return { LegBL = { { 0, "s", 0, 0, 0 } }, LegBR = { { 0, "s", 0, 0, 0 } } }
end
-- Переступил на месте, развернувшись.
local function face(feet: any, t: number, yaw: number)
	for name, late in { LegBL = 0, LegBR = 0.12 } :: { [string]: number } do
		local k = feet[name][#feet[name]]
		table.insert(feet[name], { t + late - 0.14, "s", k[3], k[4], k[5] })
		table.insert(feet[name], { t + late + 0.12, "s", 0, 0, yaw, lift = 0.9 })
	end
end
local function flash(c: Cuddle.Scene, frame: string, at: Vector3)
	local spot = if frame == "w" or not c.man then c.base * CF(at) else c.man.head * CF(at)
	Fx.burst(CF(spot.Position), 4, { color = Color3.fromHex("FFFFFF"), color2 = NIGHT, size = 2.4, life = 0.3, speed = 5, spread = 180, glow = 1 })
	Sound.play("click", 1.5, 0.5)
end
local function stars(c: Cuddle.Scene, y: number, count: number, speed: number)
	Fx.burst(c.base * CF(0, y, 0), count, { color = NIGHT, color2 = ROSE, size = 0.9, life = 1.3, speed = speed, gravity = -1, spread = 180, glow = 1 })
end

local TRIP, SPIN, DOWN, SHY = 3.72, 6.05, 7.0, 8.15
local Z, SEAT, X = -8.2, -12.4, -1.55
local feet = stay()
face(feet, 1.2, 0.85)
face(feet, 2.1, -1.0)
face(feet, 3.0, 0)
for name, keys in feet do
	local s = if name == "LegBL" then -1 else 1
	for _, k in { { SPIN, "s", 0, 0, 0 }, { SPIN + 0.18, "Body", 0.5 * s, 0.9, 0.7, pitch = -0.7 }, { DOWN - 0.2, "Body", 0.5 * s, 0.7, 0.3, pitch = -0.3 }, { DOWN, "s", 0, 0, 0 } } do
		table.insert(keys, k)
	end
end
local WAY: Cuddle.Way = {
	id = "nebula_quetzal", long = 10.2, of = OF, spot = V3(-0.5, -15, 0), quick = { { TRIP - 0.2, TRIP + 0.2 }, { SPIN - 0.1, DOWN + 0.15 } }, leave = { { 0.7, 3.2, nil :: any, 3.6 }, { 3.2, 5.8, nil :: any, 5.8 }, { 7.9, 10.2, nil :: any, 10.2 } }, show = { 8.9, 11 },
	feet = feet :: any,
	body = { { 0, 0, 0, 0 }, { 1.05, 0, -0.15, 0 }, { 1.4, 0, 0.1, 0 }, { 2.0, 0, -0.15, 0 }, { 2.35, 0, 0.05, 0 }, { 2.9, 0, -0.15, 0 }, { 3.3, 0, 0.15, 0 }, { 4.4, 0, 0, 0 }, { 4.9, 0, -0.25, -0.7 }, { 5.45, 0, -0.2, -0.7 }, { 5.75, 0, -0.9, 0.2 }, { SPIN, 0, -0.75, 0 }, { SPIN + 0.4, 0, 2.9, 0 }, { DOWN - 0.3, 0, 2.7, 0 }, { DOWN, 0, -0.35, 0 }, { DOWN + 0.25, 0, 0.1, 0 }, { SHY, 0, 0, 0 }, { 8.5, 0, -0.3, 0.2 }, { 9.2, 0, -0.15, -0.6 }, { 12, 0, -0.15, -0.6 } },
	turn = { { 0, 0 }, { 1.05, 0 }, { 1.4, 0.05, 0.85, 0 }, { 2.0, 0.05, 0.85, 0 }, { 2.35, 0, -1.0, 0.04 }, { 2.9, 0, -1.0, 0.04 }, { 3.3, 0.12, 0, 0 }, { 4.4, 0.05, 0, 0 }, { 4.9, -0.08, 0, 0 }, { 5.45, -0.08, 0, 0 }, { 5.75, -0.15, 0, 0 }, { SPIN, 0, 0, 0 }, { SPIN + 0.15, 0.12, 0.7, 0 }, { DOWN - 0.12, 0.1, 2 * pi - 0.5, 0 }, { DOWN + 0.08, 0.1, 2 * pi, 0 }, { SHY, 0.08, 2 * pi, 0 }, { 8.5, -0.05, 2 * pi, 0.05 }, { 9.2, -0.05, 2 * pi, 0 }, { 12, -0.05, 2 * pi, 0 } },
	bones = Kit.chain(NAMES, 0.05, {
		{ 0, TALL }, { 0.6, TALL, V3(-0.15, 0, 0) }, { 1.0, TALL, V3(0.1, 0, 0) }, { 1.4, SIDE, V3(0.1, 0.35, 0) }, { 1.75, SIDE, V3(0.15, 0.35, 0.1) }, { 2.0, SIDE, V3(0.1, 0.35, 0) }, { 2.4, BACK, V3(0, 0.75, 0.15) }, { 2.75, BACK, V3(0.05, 0.75, 0.2) }, { 2.9, BACK, V3(0, 0.6, 0) }, { 3.35, STAR }, { TRIP, STAR, V3(0.05, 0, 0) }, { 4.0, TALL, V3(-0.25, 0, 0.2) }, { 4.4, TALL, V3(-0.25, 0, -0.25) }, { 4.95, NEAR, V3(-0.35, 0, 0) }, { 5.45, NEAR, V3(-0.35, 0, 0.35) },
		{ 5.75, { -0.2, -0.4, -0.2, 0.3 } }, { SPIN + 0.25, STAR }, { DOWN + 0.05, { 0.1, 0.2, 0, -0.1 } }, { DOWN + 0.35, STAR, V3(0.05, 0, 0) }, { 7.8, STAR, V3(0.05, 0.2, 0.1) }, { SHY, TALL, V3(-0.2, 0, 0) }, { 8.5, { -0.05, -0.1, -0.3, -0.2 }, V3(0, 0.1, 0.15) }, { 8.75, { -0.05, -0.1, -0.3, -0.2 }, V3(0, 0.45, 0.2) }, { 8.9, { -0.05, -0.1, -0.3, -0.2 }, V3(0, 0.1, 0.1) }, { 9.4, NEAR }, { 9.8, NEAR, V3(0.03, 0, 0.12) }, { 10.2, NEAR, V3(0, 0, -0.05) }, { 12, NEAR, V3(0.03, 0, 0.1) },
	}),
	man = {
		at = {
			{ 0, -0.5, -0.03, -15 }, { 0.95, 0, -0.06, Z }, { 1.45, 0, -0.03, Z }, { 2.0, 0, -0.06, Z }, { 2.4, 0, -1.05, Z - 0.1 }, { 2.8, 0, -1.05, Z - 0.1 }, { 3.05, 0, -0.1, Z - 0.3 }, { 3.35, 0, -0.06, Z - 1.6 }, { TRIP - 0.12, 0, 0, Z - 3.1 }, { TRIP + 0.1, 0, 0.35, SEAT + 0.5 }, { TRIP + 0.28, 0, -1.6, SEAT, snap = true } :: any,
			{ 8.0, 0, -1.6, SEAT }, { 8.35, -0.5, -0.3, SEAT + 0.6 }, { 8.95, -2.9, -0.06, -7.9 }, { 9.2, X - 0.5, -0.06, -7.5 }, { 9.5, X, -0.06, -6.6 }, { 12, X, -0.06, -6.6 },
		},
		turn = { { 0, -0.13, pi, 0 }, { 0.95, 0, pi - 0.2, 0 }, { 1.75, 0, pi - 0.55, 0 }, { 2.1, 0, pi - 0.5, 0 }, { 2.4, -0.1, pi - 0.55, 0 }, { 2.8, -0.1, pi - 0.55, 0 }, { 3.1, 0.12, pi - 0.45, 0 }, { TRIP - 0.12, 0.15, pi - 0.4, 0 }, { TRIP + 0.1, 0.6, pi - 0.45, 0 }, { TRIP + 0.28, 0.3, pi - 0.6, 0 }, { 4.4, 0.1, pi - 0.85, 0 }, { 5.0, 0.2, pi - 0.8, 0 }, { SPIN, 0.1, pi - 0.8, 0 }, { SPIN + 0.4, 0.25, pi - 0.85, 0 }, { 8.0, 0.1, pi - 0.85, 0 }, { 8.4, -0.3, pi - 0.2, 0 }, { 8.95, -0.05, pi - 0.3, 0 }, { 9.3, 0, pi - 0.75, -0.06 }, { 12, 0, pi - 0.75, -0.06 } },
		chest = { { 0, -0.05 }, { 1.0, 0.05 }, { 1.6, 0.02 }, { 2.4, -0.15 }, { 2.8, -0.15 }, { 3.2, 0.1 }, { TRIP + 0.1, -0.2 }, { TRIP + 0.4, 0.05 }, { 5.0, 0.15 }, { SPIN + 0.4, 0.15 }, { 8.0, 0.05 }, { 8.35, -0.25 }, { 9.3, 0, 0, 0 }, { 12, 0, 0, 0 } },
		nod = { { 0, 0.25 }, { 1.0, 0.2 }, { 1.6, 0.1, 0, 0.2 }, { 2.4, 0.35, 0, 0.15 }, { 2.8, 0.35, 0, 0.2 }, { 3.3, 0.25 }, { TRIP + 0.1, 0 }, { 4.3, 0.2 }, { 5.0, 0.15 }, { 5.4, 0.2, 0, 0.15 }, { SPIN + 0.4, 0.45 }, { 7.0, 0.35 }, { 8.3, 0 }, { 9.0, 0.1 }, { 9.4, 0.05, 0, -0.15 }, { 12, 0.05, 0, -0.15 } },
		gaze = { { 0, "Head", 0, 8, -2, hold = 4.2 }, { 4.5, "Head", 0, 8, -2.4, hold = 1.2 }, { SPIN + 0.1, "w", -1, 8, 0, hold = 1.9 }, { 8.3, "Head", 0, 8, -2, hold = 0.5 }, { 9.3, "w", -11, 5, -15, hold = 3 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.6 }, { 1.15, "r", 0.6, -0.6, -0.8 }, { 1.45, "h", 0.51, -0.80, -1.1, hold = 0.5 }, { 2.35, "h", 0.51, -0.70, -1.1, hold = 0.5 }, { 3.1, "h", 0.64, -0.60, -1.1, hold = 0.4 }, { TRIP + 0.05, "r", 1.2, 0.7, -0.3 }, { TRIP + 0.32, "r", 0.75, -1.05, 0.5, hold = 0.9 }, { 5.2, "h", 0.51, -0.80, -1.1, hold = 0.5 }, { SPIN + 0.2, "r", 0.75, -1.05, 0.5, hold = 0.6 }, { DOWN + 0.05, "h", 0.51, -0.65, -1.1, hold = 0.5 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.6 }, { 1.2, "l", 0.6, -0.7, -0.7 }, { 1.47, "h", -0.51, 0.45, -1.1, hold = 0.48 }, { 2.37, "h", -0.51, 0.55, -1.1, hold = 0.48 }, { 3.12, "h", -0.64, 0.65, -1.1, hold = 0.4 }, { TRIP + 0.07, "l", 1.2, 0.8, -0.3 }, { TRIP + 0.32, "l", 0.75, -1.05, 0.5, hold = 0.9 }, { 5.22, "h", -0.51, 0.45, -1.1, hold = 0.48 }, { SPIN + 0.2, "l", 0.75, -1.05, 0.5, hold = 0.6 }, { DOWN + 0.07, "h", -0.51, 0.60, -1.1, hold = 0.48 } },
		seat = { { TRIP + 0.1, 0 }, { TRIP + 0.28, -1 }, { 8.0, -1 }, { 8.35, 0 } }, air = { { TRIP - 0.02, TRIP + 0.28, 0.2 } },
	},
	cam = {
		{ 0, -13.83, 5.77, -15.76, 0.26, 4.85, -3.56, 62 }, { 1.0, -11.22, 9.89, -9.51, 0.7, 6.38, -6.85, 61.5 }, { 1.7, -8.78, 10.5, -8.46, -0.1, 5.06, -6.25, 59.16 }, { 2.4, -12.28, 10.02, -10.15, -2.05, 4.72, -5.38, 59.34 }, { 3.2, -11.28, 5.32, -7.48, -0.19, 4.9, -5.37, 59.96 }, { 4.0, -11.87, 5.17, -10.27, 0.19, 5.03, -5.67, 62 }, { 4.7, -12.53, 5.47, -11.39, 0.25, 3.72, -6.37, 53.56 }, { 5.4, -10.75, 5, -10.94, 1.11, 3.75, -6.86, 53.38 }, { 5.9, -12.05, 5.33, -10.89, 0.56, 4.68, -5.12, 59.2 }, { SPIN + 0.45, -13.64, 5.57, -11.18, 1.16, 5.91, -5.47, 62 }, { 7.15, -13.85, 6.06, -13.63, -0.25, 5.78, -4.44, 62 }, { 7.8, -12.91, 4.61, -10.51, 0.01, 4.85, -7, 52.31 }, { 8.6, -11.59, 4.51, -10.13, 0.46, 4.4, -4.67, 62 }, { 9.4, -9.6, 4.78, -13.76, 0, 4.7, -4.6, 53.11 }, { 10.2, -8.03, 5.32, -18.19, 0.23, 5.08, -4.66, 48.93 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		v.body += V3(0, 0.05 * sin(t * 2.3), 0)
		-- Хохолок торчит на каждый снимок, ленты хвоста плывут.
		local proud = hill(t, 1.3, 1.45, 1.95, 2.1) + hill(t, 2.3, 2.45, 2.85, 3) + hill(t, 3.2, 3.4, 3.8, 4.0) + 1.3 * hill(t, SPIN, SPIN + 0.2, 8.0, 8.3) - 0.7 * hill(t, 8.35, 8.6, 8.9, 9.2)
		v.add("Crest", 0.45 * proud + 0.05 * sin(t * 2), 0, 0)
		for side, s in { L = 1, R = -1 } :: { [string]: number } do
			v.add(`Tail{side}1`, 0.08 * sin(t * 1.9) - 0.25 * proud, s * (0.1 + 0.25 * proud) + 0.1 * sin(t * 1.3), 0)
			local gust = 0.12 * hill(t, DOWN + 0.2, DOWN + 0.4, 7.8, 8.1)
			for i = 2, 3 do
				v.add(`Wing{side}{i}`, 0, 0, s * gust * sin(t * 6 - 0.6 * i))
			end
		end
		-- Щёлкает клювом: ну, где снимок?
		local clap = hill(t, 4.95, 5.0, 5.4, 5.45)
		v.add("Jaw", -0.28 * clap * abs(sin(t * 13)) - 0.25 * hill(t, SPIN + 0.1, SPIN + 0.3, 7.7, 8), 0, 0)
		-- Хлопает сидя.
		local bravo = hill(t, 7.72, 7.8, 8.0, 8.15)
		if bravo > 0.01 then
			local w = 0.12 + 0.35 * abs(sin(t * 15))
			v.hands.R, v.hands.L = V3(w * bravo, 0, 0), V3(-w * bravo, 0, 0)
		end
		v.man.at += V3(0.03 * hill(t, 9.4, 9.6, 12, 13) * sin(t * 2.4), 0, 0)
	end,
	cues = {
		{ 1.75, function(c: Cuddle.Scene) flash(c, "h", V3(0, 0.05, -1.3)) end }, { 2.68, function(c: Cuddle.Scene) flash(c, "h", V3(0, 0.1, -1.3)) end }, { TRIP - 0.05, function() Sound.play("oops", 1.2, 0.35) end }, { TRIP + 0.28, function(c: Cuddle.Scene) Kit.snow(c, 0, SEAT + 0.4, 20, 1.8, 14) Sound.play("snow_hit", 1, 0.55) end },
		{ 5.0, function() Sound.play("chomp", 1.6, 0.3) end }, { 5.24, function() Sound.play("chomp", 1.7, 0.3) end }, { 5.7, function() Sound.play("creak", 1.5, 0.25) end },
		{ SPIN, function(c: Cuddle.Scene) Kit.snow(c, 0, 0, 22, 1.8, 17) stars(c, 5, 22, 12) Sound.play("bo_fly", 1.3, 0.5) end }, { SPIN + 0.35, function(c: Cuddle.Scene) for i = 1, 6 do local a = i / 6 * 2 * pi Fx.burst(c.base * CF(6 * cos(a), 7, 6 * sin(a)), 4, { color = NIGHT, color2 = ROSE, size = 0.8, life = 1.2, speed = 3, gravity = 0, spread = 180, glow = 1 }) end end },
		{ DOWN, function(c: Cuddle.Scene) Kit.snow(c, 0, -0.4, 16, 1.6, 14) stars(c, 7, 34, 18) Fx.shake(0.25) Sound.play("win", 1.2, 0.4) end }, { 7.2, function(c: Cuddle.Scene) flash(c, "h", V3(0, 0.15, -1.3)) end }, { 7.38, function(c: Cuddle.Scene) flash(c, "h", V3(0, 0.15, -1.3)) end }, { 7.55, function(c: Cuddle.Scene) flash(c, "h", V3(0, 0.15, -1.3)) end },
		{ 8.45, function() Sound.voice("nebula_quetzal", "soft", nil, 0.3) end }, { 9.45, function(c: Cuddle.Scene) stars(c, 7, 8, 5) Sound.play("snow_man", 1.3, 0.3) end },
	},
}
local bones: any = WAY.bones
wing(bones, "L", { { 0, FOLD }, { 1.05, FOLD }, { 1.35, LIFT }, { 2.0, LIFT }, { 2.35, HALF }, { 2.9, HALF }, { 3.3, WIDE }, { 3.95, WIDE }, { 4.3, FOLD }, { 5.9, FOLD }, { SPIN + 0.12, HALF }, { DOWN - 0.15, HALF }, { DOWN + 0.1, WIDE, snap = true }, { 8.05, WIDE }, { 8.4, VEIL }, { 8.85, VEIL }, { 9.2, FOLD }, { 12, FOLD } })
wing(bones, "R", { { 0, FOLD }, { 2.05, FOLD }, { 2.35, LIFT }, { 2.9, LIFT }, { 3.3, WIDE }, { 3.95, WIDE }, { 4.3, FOLD }, { 5.9, FOLD }, { SPIN + 0.12, HALF }, { DOWN - 0.15, HALF }, { DOWN + 0.1, WIDE, snap = true }, { 8.05, WIDE }, { 8.45, FOLD }, { 12, FOLD } })
local man: any = WAY.man
for _, k in { { 7.72, "r", -0.55, -0.5, -1.0, hold = 0.35 }, { 8.4, "r", 0.6, -0.9, -0.5 }, { 9.0, "r", 0.5, -1.2, -0.4 }, { 9.4, "r", 0.75, -1.3, 0.05 }, { 12, "r", 0.75, -1.3, 0.05 } } do
	table.insert(man.R, k)
end
for _, k in { { 7.72, "l", -0.55, -0.5, -1.0, hold = 0.35 }, { 8.4, "l", 0.6, -0.9, -0.5 }, { 9.35, "Neck2", -0.45, 7.4, -1.6, n = V3(-0.8, 0, -0.6), up = 0.05 }, { 12, "Neck2", -0.45, 7.4, -1.6, n = V3(-0.8, 0, -0.6), up = 0.05 } } do
	table.insert(man.L, k)
end
local kit: any = WAY
kit.kit = { NAMES = NAMES, TALL = TALL, STAR = STAR, NEAR = NEAR, FOLD = FOLD, LIFT = LIFT, HALF = HALF, WIDE = WIDE, wing = wing, stay = stay, face = face, flash = flash, stars = stars, NIGHT = NIGHT, ROSE = ROSE }
return WAY
