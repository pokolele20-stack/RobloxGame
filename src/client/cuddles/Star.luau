--!strict
-- Звёздный аномалокарис. Глаза на стебельках осмотрели гостя каждый со своей стороны, и он повернулся боком: восемнадцать плавников звенят, как клавиши.
-- Главный миг: гость пробегает рукой по всем плавникам, и из каждого вылетает нота-звезда. Радуга звёзд висит над зверем, а он от щекотки щекочет в ответ.
local Debris = game:GetService("Debris")
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, abs, exp = math.sin, math.cos, math.pi, math.abs, math.exp
local hill, ease = Cuddle.hill, Cuddle.ease

local OF: Cuddle.Species = { soft = {}, legs = {}, toe = 0, paw = 0, hull = {}, poles = {}, spine = { "Head" } }
local WHITE = Color3.new(1, 1, 1)
local FINS = { "A", "B", "C", "D", "E", "F", "G", "H", "I" }
-- Концы правых плавников в мерках модели, их цвета и ноты.
local TIP = { V3(3.1, 5.82, -1.4), V3(3.9, 5.04, -0.15), V3(4.4, 3.95, 0.35), V3(4.45, 2.4, 0.4), V3(3.75, 1.3, 1.15), V3(3.15, 1.5, 2.55), V3(2.75, 2.7, 3.65), V3(2.2, 3.9, 4.15), V3(1.65, 4.62, 4.5) }
local HUE: { Color3 } = {}
for i, hex in { "FF6B6B", "FF9F45", "FFD93D", "B6F05A", "5CE68A", "4FD6E8", "5C9DFF", "A17BFF", "FF7AD9" } do
	HUE[i] = Color3.fromHex(hex)
end
local NOTE = { 0.8, 0.9, 1.0, 1.2, 1.35, 1.6, 1.8, 2.0, 2.4 }
type Bones = { [string]: { Cuddle.Key } }
type Pose = { { number } }
-- Хватательные лапы, левая, правая зеркально. Решены под кончик.
local REST: Pose, TICKLE: Pose = { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }, { { 0.04, 0.31, -0.02 }, { -0.07, 0.41, 0.03 }, { 0.33, 0.46, 0.02 } }
local WIDE: Pose, LEAD: Pose = { { 0.3, 0.38, -0.23 }, { 0.88, 0.07, -0.31 }, { -0.19, -0.33, 0.23 } }, { { 0.35, 0.47, 0.3 }, { 0, 0.5, 0.6 }, { -0.49, 0.4, 0.3 } }
local CALL: Pose = { { -0.09, -0.09, 0.19 }, { 1.16, 0.19, -0.15 }, { 0.34, -0.15, 0.66 } }
local function claw(bones: Bones, side: string, list: { any })
	local s = if side == "L" then 1 else -1
	for i = 1, 3 do
		local keys = {}
		for _, k in list do
			local p = k[2][i]
			table.insert(keys, { if k[1] > 0 then k[1] + 0.05 * (i - 1) else 0, p[1], s * p[2], s * p[3] })
		end
		bones[`Arm{side}{i}`] = keys
	end
end
-- Волна по плавникам от головы к хвосту. up поднимает их веером.
local function swim(v: any, t: number, k: number, up: number)
	v.body += V3(0, 0.22 * sin(t * 2.2), 0)
	for i, name in FINS do
		local w = 0.2 * k * sin(t * 5.2 - i * 0.62)
		local lift = up * (0.75 - 0.05 * abs(i - 5))
		v.add(`Fin{name}L`, 0, 0, -w - lift)
		v.add(`Fin{name}R`, 0, 0, w + lift)
	end
	v.add("Spine1", 0.05 * k * sin(t * 2.2 - 0.6), 0, 0)
	v.add("Spine2", 0.07 * k * sin(t * 2.2 - 1.2), 0, 0)
	v.add("Tail", 0.09 * k * sin(t * 2.2 - 1.8), 0.05 * sin(t * 1.7), 0)
	for side, s in { L = 1, R = -1 } :: { [string]: number } do
		v.add(`Tail{side}1`, 0, 0, 0.1 * s * sin(t * 2.2 - 2.3))
		v.add(`Eye{side}`, 0.06 * sin(t * 2.7 + s), 0, 0.06 * sin(t * 2.1 + s))
	end
end
-- Клавиша: просела и дрожит, затухая.
local function press(v: any, t: number, at: number, i: number, side: string, deep: number)
	local x = t - at
	if x > -0.05 and x < 1.1 then
		local s = if side == "R" then -1 else 1
		v.add(`Fin{FINS[i]}{side}`, 0, 0, s * deep * (if x < 0 then (x + 0.05) / 0.05 else exp(-5 * x) * cos(x * 26)))
	end
end
local function note(c: Cuddle.Scene, i: number, side: string, loud: number)
	local p = TIP[i]
	Fx.burst(CF(Cuddle.on(c, `Fin{FINS[i]}{side}`, if side == "R" then p else V3(-p.X, p.Y, p.Z))), 7, { color = HUE[i], color2 = WHITE, size = 0.6, life = 0.5, speed = 9, spread = 120, gravity = 4, glow = 1 })
	Sound.play("near", NOTE[i], loud)
end
-- Нота-звезда: три скрещённых бруска.
local function star(c: Cuddle.Scene, i: number, at: Vector3, size: number, spin: number)
	local pool = c.mark.stars
	if not pool then
		pool = {}
		c.mark.stars = pool
	end
	local g = pool[i]
	if not g then
		g = {}
		for j = 1, 3 do
			g[j] = Make.part(V3(1, 1, 1), c.base, HUE[i], Rig.root, Enum.Material.Neon)
			Debris:AddItem(g[j], 9)
		end
		pool[i] = g
	end
	local face = c.base.Rotation * CFrame.Angles(0, 0.7, 0) * CFrame.Angles(0, 0, spin)
	for j, p in g do
		p.Size = V3(0.26, 1.15, 0.2) * math.max(0.02, size)
		p.CFrame = CF(at) * face * CFrame.Angles(0, 0, j * pi / 3)
	end
end

local LOOK, TURN, PLAY, SLIDE, SLID, TICK, LOOSE, LEADS, CHORD = 1.0, 2.4, 3.4, 5.3, 6.2, 6.95, 8.1, 8.6, 9.5
-- { удар, плавник, рука }
local TUNE: { { any } } = { { PLAY, 4, "L" }, { PLAY + 0.32, 5, "L" }, { PLAY + 0.62, 4, "L" }, { PLAY + 0.88, 6, "L" }, { PLAY + 1.08, 4, "R" }, { PLAY + 1.24, 5, "L" }, { PLAY + 1.4, 3, "R" } }
local SIDE, BACK = pi / 2, 0.75
-- Рука бежит от хвоста к голове.
local RUN: { { number } } = { { SLIDE, 4.0, -5.1 }, { SLIDE + 0.2, 2.6, -5.5 }, { SLIDE + 0.4, 1.2, -6.1 }, { SLIDE + 0.55, 0.2, -6.4 }, { SLIDE + 0.7, -0.9, -6.2 }, { SLID, -2.4, -5.9 } }
local WHEN = { 6.15, 6.05, 5.93, 5.84, 5.72, 5.55, 5.36, 5.42, 5.48 } -- когда звенит каждый плавник
local bones: Bones = {
	Head = { { 0, 0 }, { 0.9, -0.1 }, { 1.4, -0.1, 0, 0.12 }, { 1.95, -0.1, 0, -0.12 }, { TURN, 0 }, { 3.0, 0, 0.25, 0 }, { SLIDE, 0, 0.3, 0.08 }, { SLID, 0.12, 0.1, -0.1 }, { TICK, -0.12, 0, 0 }, { LOOSE, -0.12, 0, 0 }, { LEADS, 0, 0, 0 }, { CHORD, -0.05, 0, 0.08 }, { 12, -0.08, 0, -0.06 } },
	Jaw = { { 0, 0 }, { 1.2, 0 }, { 1.35, -0.2 }, { 1.6, 0 }, { SLIDE + 0.3, 0 }, { SLID, -0.3 }, { TICK, -0.1 }, { CHORD - 0.05, 0 }, { CHORD + 0.1, -0.25 }, { 12, -0.12 } },
	-- Глаза: один слева, другой справа, потом сходятся на переносице.
	EyeL = { { 0, 0 }, { 1.0, -0.2, 0, 0.3 }, { 1.3, -0.75, 0.35, 0.5 }, { 1.6, -0.75, -0.2, 0.2 }, { 1.95, -0.6, -0.5, -0.2 }, { 2.25, -0.6, -0.5, -0.2 }, { TURN + 0.1, 0 }, { SLIDE, 0, 0, 0 }, { SLID, 0.35, 0, 0.4 }, { TICK, -0.6, 0.2, 0.3 }, { LOOSE, -0.6, 0.2, 0.3 }, { CHORD, -0.5, 0.2, 0.35 }, { 12, -0.5, 0.2, 0.35 } },
	EyeR = { { 0, 0 }, { 1.15, -0.2, 0, -0.3 }, { 1.45, -0.75, -0.35, -0.5 }, { 1.75, -0.75, 0.2, -0.2 }, { 1.98, -0.6, 0.5, 0.2 }, { 2.25, -0.6, 0.5, 0.2 }, { TURN + 0.1, 0 }, { SLIDE, 0, 0, 0 }, { SLID, 0.35, 0, -0.4 }, { TICK, -0.6, -0.2, -0.3 }, { LOOSE, -0.6, -0.2, -0.3 }, { CHORD, -0.5, -0.2, -0.35 }, { 12, -0.5, -0.2, -0.35 } },
}
claw(bones, "L", { { 0, REST }, { 1.0, WIDE }, { TURN, WIDE }, { 3.0, REST }, { SLIDE + 0.4, REST }, { SLID, WIDE }, { TICK - 0.2, WIDE }, { TICK, TICKLE }, { LOOSE, TICKLE }, { LOOSE + 0.2, WIDE }, { LEADS, LEAD }, { 8.85, WIDE }, { 9.1, LEAD }, { 9.32, WIDE }, { CHORD, LEAD }, { 12, LEAD } })
claw(bones, "R", { { 0, REST }, { 1.05, WIDE }, { TURN, WIDE }, { 3.0, REST }, { SLIDE + 0.4, REST }, { SLID, WIDE }, { TICK - 0.2, WIDE }, { TICK + 0.05, TICKLE }, { LOOSE, TICKLE }, { LOOSE + 0.24, WIDE }, { LEADS + 0.05, LEAD }, { 8.9, WIDE }, { 9.15, LEAD }, { 9.36, WIDE }, { CHORD + 0.02, LEAD }, { 12, LEAD } })
local at: { { number } } = { { 0, -0.5, -0.03, -18 }, { 0.95, 0, -0.06, -11.6 }, { 1.35, 0.15, -0.1, -11.8 }, { 2.3, 0, -0.1, -11.7 }, { 3.15, 0.95, -0.06, -6.15 }, { PLAY + 1.5, 0.95, -0.08, -6.15 }, { SLIDE - 0.05, 4.2, -0.06, -5.2 } }
for _, k in RUN do
	table.insert(at, { k[1], k[2], -0.08, k[3] })
end
for _, k in { { 6.6, -5.0, -0.06, -5.4 }, { TICK, -5.0, -0.1, -5.35 }, { LOOSE, -5.0, -0.1, -5.35 }, { 8.2, -5.05, -0.35, -5.4 }, { 8.36, -5.7, 0.7, -6.2 }, { 8.5, -6.3, -0.3, -6.9 }, { LEADS + 0.1, -6.4, -0.06, -7.0 }, { 12, -6.4, -0.06, -7.0 } } do
	table.insert(at, k)
end
local handR: { any } = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 1.0, "r", 0.6, -0.9, -0.5 }, { 1.4, "r", 0.7, 0.3, -0.8 }, { 1.95, "r", 0.6, 0.4, -0.8 }, { 2.4, "r", 0.6, -1.2, -0.3 }, { 3.1, "r", 0.6, -0.7, -0.6 }, { PLAY, "r", 0.6, -1.15, -0.5 }, { PLAY + 0.16, "r", 0.7, -0.6, -0.6 }, { PLAY + 0.32, "r", 0.6, -1.15, -0.5 }, { PLAY + 0.47, "r", 0.7, -0.6, -0.6 }, { PLAY + 0.62, "r", 0.6, -1.15, -0.5 }, { PLAY + 0.78, "r", 0.7, -0.6, -0.6 }, { PLAY + 0.88, "r", 0.6, -1.0, -0.5 } }
-- Ближняя к камере рука в мелодии отбивает такт у бедра и лица не закрывает.
local handL: { any } = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 1.0, "l", 0.6, -0.9, -0.5 }, { 1.4, "l", 0.7, 0.2, -0.8 }, { 1.95, "l", 0.6, 0.4, -0.8 }, { 2.4, "l", 0.6, -1.2, -0.3 }, { 3.2, "l", 0.4, 0.5, -0.9 } }
for _, m in TUNE do
	local p, right = TIP[m[2]], m[3] == "R"
	local list = if right then handR else handL
	table.insert(list, { m[1], `Fin{FINS[m[2]]}R`, p.X, p.Y, p.Z, n = V3(0.6, 0.8, 0), up = 0.05, hold = 0.06 })
	if m[1] < PLAY + 1.05 then
		table.insert(list, { m[1] + 0.2, if right then "r" else "l", if right then 0.8 else 0.5, if right then -0.8 else 0.6, if right then -0.5 else -0.9 }) -- замах к следующей ноте
	end
end
for _, k in { { SLIDE - 0.1, "r", 0.7, -0.7, 0.4 }, { SLIDE + 0.45, "r", 0.7, -0.5, -0.7 }, { SLID, "r", 0.9, 0.5, -0.4 }, { 6.6, "r", 1.1, 0.7, -0.2 }, { TICK + 0.05, "r", 0.75, 0.15, -0.75 }, { 7.3, "r", 1.1, 0.7, -0.4 }, { 7.55, "r", 0.7, 0, -0.8 }, { 7.8, "r", 1.1, 0.8, -0.3 }, { LOOSE, "r", 0.7, 0, -0.8 }, { 8.36, "r", 0.9, 1.0, 0 }, { LEADS, "r", 0.7, 1.3, -0.4 }, { 8.85, "r", 1.0, 0.1, -0.9 }, { 9.1, "r", 0.7, 1.3, -0.4 }, { 9.32, "r", 0.9, 0.1, -0.9 }, { CHORD, "r", 1.05, 1.15, 0 }, { 12, "r", 1.05, 1.15, 0 } } do
	table.insert(handR, k)
end
for _, k in { { SLIDE - 0.05, "l", 1.35, 0.3, -0.3, hold = 0.85 }, { 6.3, "l", 0.9, 0.5, -0.4 }, { 6.6, "l", 1.1, 0.7, -0.2 }, { TICK, "l", 0.75, 0.1, -0.75 }, { 7.18, "l", 0.7, 0, -0.8 }, { 7.42, "l", 1.1, 0.8, -0.3 }, { 7.67, "l", 0.7, 0, -0.8 }, { 7.92, "l", 1.1, 0.7, -0.4 }, { 8.36, "l", 0.9, 1.0, 0 }, { LEADS, "l", 0.7, 1.3, -0.4 }, { 8.85, "l", 1.0, 0.1, -0.9 }, { 9.1, "l", 0.7, 1.3, -0.4 }, { 9.32, "l", 0.9, 0.1, -0.9 }, { CHORD, "l", 1.05, 1.15, 0 }, { 12, "l", 1.05, 1.15, 0 } } do
	table.insert(handL, k)
end
local SKY = V3(-1.5, 4.6, -1.5) -- середина радуги
local function slot(i: number): Vector3
	local a = (i - 5) * 0.3
	return SKY + V3(0.7, 0, -0.72) * (8.2 * sin(a)) + V3(0, 7.4 * cos(a), 0)
end
local WAY: Cuddle.Way = {
	id = "star_anomalocaris", long = 10.3, of = OF, spot = V3(-0.5, -18, 0), quick = { { SLIDE - 0.1, SLID + 0.2 } }, leave = { { 0.7, 10.3, nil :: any, 10.3 } }, show = { 8.8, 12 },
	body = { { 0, 0, 0.2, 0.6 }, { 0.95, 0, -0.1, 0 }, { 1.6, 0, -0.2, -0.3 }, { 2.25, 0, -0.2, -0.3 }, { 3.0, 0, 1.3, 0 }, { SLIDE, 0, 1.3, 0 }, { SLID, 0, 1.5, 0.2 }, { TICK, 0, -0.3, 0 }, { LOOSE, 0, -0.3, 0 }, { LEADS, 0, 0.7, 0.3 }, { CHORD, 0, 0.8, 0.2 }, { 12, 0, 0.8, 0.2 } },
	turn = { { 0, 0 }, { 0.95, -0.12 }, { 2.25, -0.14 }, { 2.4, -0.1, -0.12 }, { 3.0, 0, SIDE, 0 }, { SLID, 0, SIDE, 0 }, { 6.35, 0.05, SIDE + 0.08, 0.1 }, { TICK, -0.04, BACK, 0 }, { LOOSE, -0.04, BACK, 0 }, { LEADS, 0.02, BACK, 0 }, { CHORD, -0.05, BACK, 0 }, { 12, -0.05, BACK, 0 } },
	bones = bones, feet = {},
	man = {
		at = at,
		turn = { { 0, -0.13, pi, 0 }, { 0.95, 0.12, pi - 0.2, 0 }, { 1.4, 0.15, pi - 0.2, 0 }, { 2.3, 0, pi - 0.2, 0 }, { 2.7, -0.13, pi + 0.1, 0 }, { 3.2, 0, pi - 0.55, 0 }, { PLAY + 1.45, 0, pi - 0.55, 0 }, { SLIDE - 0.2, -0.1, pi + 0.9, 0 }, { SLIDE + 0.02, -0.12, pi / 2 + 0.05, 0 }, { SLID - 0.05, -0.15, pi / 2, 0 }, { 6.6, 0, BACK + 0.1, 0 }, { TICK, 0.05, BACK, 0 }, { LOOSE, 0, BACK, 0 }, { 8.36, -0.1, BACK + 0.1, 0 }, { LEADS, 0, BACK + 0.15, 0 }, { 12, 0.02, BACK + 0.15, 0 } },
		chest = { { 0, -0.05 }, { 1.0, 0.12 }, { 2.3, 0.05 }, { PLAY - 0.1, 0.05 }, { PLAY, -0.12, 0.15 }, { PLAY + 0.32, -0.12, -0.15 }, { PLAY + 0.62, -0.05, 0.15 }, { PLAY + 0.88, -0.12, -0.15 }, { PLAY + 1.4, -0.05, 0.15 }, { SLIDE, 0, 0.1 }, { SLID, 0.1, 0.2 }, { TICK, 0.15 }, { LOOSE, 0 }, { 8.36, 0.2 }, { 8.5, -0.25 }, { LEADS, 0.15 }, { 8.85, -0.12 }, { 9.1, 0.15 }, { 9.32, -0.15 }, { CHORD, 0.25 }, { 12, 0.12 } },
		nod = { { 0, 0.3 }, { 1.0, 0.1 }, { 2.3, 0.1 }, { PLAY, -0.1 }, { PLAY + 0.15, 0.1 }, { PLAY + 0.32, -0.1 }, { PLAY + 0.47, 0.1 }, { PLAY + 0.62, -0.1 }, { PLAY + 0.88, -0.1 }, { SLIDE, 0.1 }, { SLID, 0.35 }, { TICK, 0.3 }, { LOOSE, 0.2 }, { LEADS, 0.35 }, { 8.85, 0 }, { 9.1, 0.35 }, { 9.32, 0 }, { CHORD, 0.4 }, { 12, 0.25, 0, 0.12 } },
		gaze = { { 0, "Head", 0, 6.5, -4, hold = 0.9 }, { 1.35, "EyeL", -1.9, 7.8, -4, hold = 0.2 }, { 1.72, "EyeR", 1.9, 7.8, -4, hold = 0.25 }, { 2.2, "Head", 0, 6.5, -4, hold = 0.2 }, { 3.0, "FinDR", 4.4, 2.4, 0.4, hold = 0.15 }, { 3.4, "w", -13, 5, -9, hold = 1.0 }, { 4.7, "FinCR", 4.4, 3.9, 0.35, hold = 0.2 }, { SLIDE + 0.2, "w", -14, 5, -10, hold = 1.6 }, { 7.4, "w", -13, 6, -14, hold = 5 } },
		R = handR, L = handL, air = { { 8.24, 8.48, 0 } },
	},
	cam = {
		{ 0, -16.93, 3.71, -12.04, 0.7, 5.84, -5.12, 62 }, { LOOK + 0.2, -14.64, 5.26, -8.09, 1.02, 5.69, -7.11, 55.74 }, { 2.3, -11.93, 6.04, -7.23, -0.97, 5.27, -7.62, 62 }, { 3.3, -13.6, 6.4, -1.6, -0.6, 5, -3.4, 55 }, { 4.25, -13.1, 5.9, -3.4, -0.3, 4.9, -3.6, 52 }, { 4.9, -12.7, 6.2, -6.2, -0.3, 5, -3.6, 54 }, { SLID, -11.4, 7.18, -13.68, -0.65, 6.09, -3.18, 62 }, { TICK + 0.2, -14.5, 6, -15.8, -3, 5.4, -3.4, 58 }, { LOOSE, -14.49, 5.98, -15.7, -2.99, 5.58, -3.3, 55.12 }, { 8.8, -15.04, 5.78, -16.3, -2.79, 6.24, -3.1, 58.12 }, { CHORD, -13.94, 5.36, -16.52, -2.6, 6.8, -3, 62 }, { 10.3, -15.03, 5.65, -16.24, -2.68, 6.72, -3.34, 60.19 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local open = hill(t, CHORD - 0.08, CHORD + 0.08, 12, 13)
		swim(v, t, 1 - 0.7 * hill(t, PLAY - 0.3, PLAY, SLID, SLID + 0.2), 0.75 * open + 0.2 * hill(t, 2.8, 3.1, SLIDE, SLID))
		for i, m in TUNE do
			press(v, t, m[1], m[2], "R", 0.4)
			-- На каждую ноту один глаз тянется к ней, другой жмурится, клешня щёлкает в такт.
			local s = if i % 2 == 1 then 1 else -1
			local hit = hill(t, m[1] - 0.09, m[1] + 0.03, m[1] + 0.05, m[1] + 0.3)
			v.add(if s > 0 then "EyeR" else "EyeL", 0.35 * hit, 0, -0.45 * s * hit)
			v.add(if s > 0 then "EyeL" else "EyeR", -0.55 * hit, 0, 0)
			v.add(if s > 0 then "ArmR2" else "ArmL2", 0.3 * hit, 0, 0)
			v.add(if s > 0 then "ArmR3" else "ArmL3", 0.4 * hit, 0, 0)
			v.add("Head", 0, 0, 0.09 * s * hit)
			v.body -= V3(0, 0.14 * hit, 0)
		end
		for i, w in WHEN do
			press(v, t, w, i, "R", 0.55)
		end
		-- Щекотно: дрожь бежит по телу.
		local itch = hill(t, SLIDE + 0.5, SLID, 6.5, 6.75)
		v.turn += V3(0, 0.05 * itch * sin(t * 30), 0.07 * itch * sin(t * 26))
		v.add("Spine1", 0, 0.16 * itch * sin(t * 26 - 0.8), 0)
		v.add("Spine2", 0, 0.2 * itch * sin(t * 26 - 1.6), 0)
		v.add("Tail", 0, 0.24 * itch * sin(t * 26 - 2.4), 0)
		-- Лапы щекочут, гость извивается.
		local tick = hill(t, TICK, TICK + 0.08, LOOSE - 0.1, LOOSE)
		for side, s in { L = 1, R = -1 } :: { [string]: number } do
			v.add(`Arm{side}3`, 0.09 * tick * sin(t * 27 + s), 0, 0)
			v.add(`Arm{side}2`, 0.05 * tick * sin(t * 27 + s + 1), 0, 0)
		end
		v.man.at += V3(0.07 * tick * sin(t * 13), 0.06 * tick * abs(sin(t * 13)), -0.07 * tick * sin(t * 13))
		v.man.turn += V3(0, 0, 0.16 * tick * sin(t * 13))
		v.man.chest += V3(0.1 * tick * sin(t * 21), 0.16 * tick * sin(t * 13 + 0.8), 0)
		v.man.nod += V3(0.12 * tick * sin(t * 21 + 1), 0, 0.2 * tick * sin(t * 13 - 0.6))
		-- Дирижёр ведёт: волна по обоим рядам на каждый взмах.
		for _, b in { 8.85, 9.32 } do
			for i = 1, 9 do
				press(v, t, b + 0.03 * i, i, "L", 0.3)
				press(v, t, b + 0.03 * i, i, "R", 0.3)
			end
		end
		if c.man then
			v.man.at += V3(0, 0.05 * hill(t, PLAY, PLAY + 0.1, PLAY + 1.4, SLIDE - 0.3) * abs(sin((t - PLAY) * 9.8)), 0)
		end
	end,
	after = function(c: Cuddle.Scene, _: any, t: number)
		if t < 5.3 or t > CHORD + 0.75 then
			return
		end
		for i, w in WHEN do
			if t > w then
				local x = t - w
				local tip = Cuddle.on(c, `Fin{FINS[i]}R`, TIP[i])
				local go = ease(x / 0.7)
				local beat = 0
				for _, b in { 8.85, 9.32 } do
					local y = t - b - 0.03 * i
					beat += if y > 0 then exp(-7 * y) else 0
				end
				local boom = ease((t - CHORD - 0.02 * i) / 0.3)
				local rest = slot(i) + V3(0, 0.25 * sin(t * 2.4 + i), 0)
				local goal = c.base * (rest + (rest - SKY).Unit * (3 * boom))
				star(c, i, tip:Lerp(goal, go) + Vector3.yAxis * (1.6 * 4 * go * (1 - go)), (0.4 + 0.75 * ease(x / 0.3) + 0.7 * beat + 0.5 * boom) * (1 - ease((t - CHORD - 0.35) / 0.35)), 0.8 * sin(t * 1.6 + i) + 4 * (1 - go))
			end
		end
	end,
	cues = {
		{ LOOK, function() Sound.voice("star_anomalocaris", "soft", nil, 0.35) end }, { 1.3, function() Sound.play("boing", 1.7, 0.25) end }, { 1.45, function() Sound.play("boing", 2.0, 0.25) end }, { 2.0, function() Sound.play("near", 2.6, 0.3) end }, { 2.55, function() Sound.play("bo_fly", 1.5, 0.35) end },
		{ SLID + 0.05, function() Sound.voice("star_anomalocaris", "soft", nil, 0.45) end }, { TICK, function() Sound.play("snow_shake", 1.7, 0.4) end }, { 7.4, function() Sound.play("snow_shake", 1.9, 0.35) end }, { LOOSE + 0.12, function(c: Cuddle.Scene) Kit.snow(c, -5, -5.4, 8, 1, 9) Sound.play("jump", 1.3, 0.35) end },
		{ 8.5, function(c: Cuddle.Scene) Kit.snow(c, -6.3, -6.9, 10, 1.1, 10) Sound.play("step", 1.0, 0.4) end }, { 8.87, function() Sound.play("near", 1.2, 0.3) Sound.play("near", 1.5, 0.3) end }, { 9.34, function() Sound.play("near", 1.35, 0.3) Sound.play("near", 1.8, 0.3) end },
		{ CHORD, function(c: Cuddle.Scene)
			for i = 1, 9 do
				Fx.burst(c.base * CF(slot(i)), 8, { color = HUE[i], color2 = WHITE, size = 0.8, life = 0.9, speed = 13, spread = 180, gravity = 8, glow = 1 })
			end
			Fx.shake(0.2)
			for _, p in { 1, 1.26, 1.5, 2 } do
				Sound.play("near", p, 0.35)
			end
			Sound.play("win", 1.2, 0.3)
		end },
	},
}
for _, m in TUNE do
	table.insert(WAY.cues, { m[1], function(c: Cuddle.Scene) note(c, m[2], "R", 0.45) end })
end
for i, w in WHEN do
	table.insert(WAY.cues, { w, function(c: Cuddle.Scene) note(c, i, "R", 0.4) end })
end
table.sort(WAY.cues, function(a: any, b: any): boolean return a[1] < b[1] end)
local kit: any = WAY
kit.kit = { claw = claw, swim = swim, press = press, note = note, REST = REST, TICKLE = TICKLE, WIDE = WIDE, LEAD = LEAD, CALL = CALL, FINS = FINS, TIP = TIP, HUE = HUE, WHITE = WHITE }
return WAY
