--!strict
-- Астральный левиафан. Кит величиной с дом, и нежный, как сон. Поздоровались лбами, гость забежал по носу на макушку, а там дыхало.
-- Главный миг: столб звёзд из дыхала держит гостя в небе над китом. Потом звёзды кончаются, и он съезжает по лбу обратно.
local Debris = game:GetService("Debris")
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local hill, ease = Cuddle.hill, Cuddle.ease

local OF: Cuddle.Species = { soft = {}, legs = {}, toe = 0, paw = 0, hull = {}, poles = {}, spine = { "Chest", "Head" } }
local STARS = { Color3.fromHex("FFE58A"), Color3.fromHex("9FD8FF"), Color3.fromHex("E3B0FF") }
local WHITE, GOLD = Color3.new(1, 1, 1), Color3.fromHex("FFE066")
type Bones = { [string]: { Cuddle.Key } }
type Pose = { { number } }
-- Позы левого плавника, правый зеркально. Решены под кончик.
local REST: Pose = { { 0, 0, 0 }, { 0, 0, 0 } }
local WAVE: Pose, HIGH: Pose = { { -0.24, -0.59, 0.90 }, { -0.77, -0.55, -0.14 } }, { { -0.34, -0.39, -0.36 }, { -0.19, -0.42, 0.14 } }
local TOUCH: Pose, CLAP: Pose = { { -0.97, -0.44, -0.20 }, { -0.87, -0.47, -0.43 } }, { { -1.25, -0.77, -0.48 }, { -0.15, -0.50, 0.22 } }
local SEAT: Pose, SKY: Pose = { { 0.21, -0.42, 0.95 }, { -0.18, -0.69, -0.08 } }, { { -0.44, -0.05, 0 }, { -0.37, -0.59, 0.52 } }
local function fin(bones: Bones, side: string, list: { any })
	local s = if side == "L" then 1 else -1
	for i = 1, 2 do
		local keys = {}
		for _, k in list do
			local p = k[2][i]
			table.insert(keys, { if k[1] > 0 then k[1] + 0.07 * (i - 1) else 0, p[1], s * p[2], s * p[3], snap = k.snap } :: any)
		end
		bones[`FinA{side}{i}`] = keys
	end
end
-- Плывёт на месте: волна от груди к хвосту, плавники запаздывают, планета крутится.
local function swim(v: any, t: number, k: number, free: number)
	local p = t * 1.7
	v.body += V3(0, 0.3 * sin(p), 0)
	v.add("Chest", 0.03 * k * sin(p + 0.4), 0, 0)
	for i, name in { "Tail", "Tail2", "Tail3" } do
		v.add(name, (0.05 + 0.05 * i) * k * sin(p - 0.7 * i), 0, 0)
	end
	for side, s in { L = 1, R = -1 } :: { [string]: number } do
		v.add(`Fluke{side}`, 0.22 * k * sin(p - 2.9), 0, 0.08 * s * k * sin(p - 2.9))
		v.add(`FinA{side}1`, 0, 0, 0.12 * s * k * free * sin(p - 0.6))
		v.add(`FinA{side}2`, 0, 0, 0.17 * s * k * free * sin(p - 1.4))
		v.add(`FinB{side}1`, 0, 0, 0.14 * s * k * sin(p - 1.2))
		v.add(`FinB{side}2`, 0, 0, 0.16 * s * k * sin(p - 2))
		v.add(`FinC{side}1`, 0, 0, 0.12 * s * k * sin(p - 1.8))
	end
	v.add("Planet", 0, t * 0.5 % (2 * pi), 0)
	v.add("Ring", 0.08 * sin(t * 1.1), 0, 0.08 * cos(t * 1.1))
end
local function stars(at: Vector3, count: number, speed: number)
	Fx.burst(CF(at), count, { color = STARS[math.random(1, 3)], color2 = WHITE, size = 0.7, life = 0.8, speed = speed, spread = 180, gravity = 4, glow = 1 })
end
-- Пятиконечная звезда из двух скрещённых брусков и шарика внутри.
local function star(c: Cuddle.Scene, key: string, at: CFrame, size: number, clear: number)
	local g = c.mark[key]
	if not g then
		g = {}
		for i = 1, 5 do
			g[i] = Make.part(V3(1, 1, 1), c.base, GOLD, Rig.root, Enum.Material.Neon)
			Debris:AddItem(g[i], 14)
		end
		c.mark[key] = g
	end
	for i, p in g do
		p.Size = V3(0.3, 0.72, 0.2) * size
		p.CFrame = at * CFrame.Angles(0, 0, i * 2 * pi / 5) * CF(0, 0.3 * size, 0)
		p.Transparency = clear
	end
end

local BOOP, LIFT, HOP, TOP, BLOW, OUT, LANDED, SLIDE, OFF, GIFT = 1.1, 2.0, 2.15, 3.55, 4.05, 6.8, 7.2, 7.4, 8.15, 8.75
local HOLE = V3(0, 13.7, -6.4) -- дыхало, мерки модели
local LIP = V3(0, 12.35, -12.6)
local NOSE = V3(0, 11.6, -13.3)
local Z = -12.55
local bones: Bones = {
	Chest = { { 0, 0 }, { 0.9, -0.05 }, { LIFT, 0 }, { TOP, 0.05 }, { BLOW, 0.1 }, { OUT, 0.02 }, { SLIDE, -0.05 }, { GIFT, -0.05 }, { 12, -0.05 } },
	Head = { { 0, 0 }, { 0.9, -0.04 }, { LIFT, 0.05 }, { TOP, 0 }, { BLOW - 0.15, -0.12 }, { BLOW + 0.05, 0.12 }, { 4.5, 0.02 }, { OUT, -0.02 }, { SLIDE, -0.08 }, { OFF, -0.05 }, { GIFT, 0, 0, 0.05 }, { 12, 0, 0, -0.05 } },
	Jaw = { { 0, 0 }, { BLOW - 0.1, 0 }, { BLOW + 0.1, -0.22 }, { 4.6, -0.1 }, { OUT, 0 }, { GIFT + 0.4, 0 }, { GIFT + 0.6, -0.12 }, { 12, -0.08 } },
}
for _, s in { "L", "R" } do
	fin(bones, s, { { 0, REST }, { LIFT, REST }, { BLOW - 0.1, REST }, { BLOW + 0.35, HIGH }, { 5.4, REST }, { 6.1, HIGH }, { OUT, REST }, { GIFT, REST }, { GIFT + 0.6, HIGH }, { 12, HIGH } })
end
-- Всё, что гость делает на ките: где стоит (мерки модели) и как.
local function path(c: Cuddle.Scene, t: number): Vector3?
	local function on(p: Vector3): Vector3
		return (c.base:PointToObjectSpace(Cuddle.on(c, "Head", p)))
	end
	if t < HOP then
		return nil
	elseif t < HOP + 0.4 then -- запрыгнул на нос
		local u = (t - HOP) / 0.4
		return V3(0, -0.1, Z):Lerp(on(LIP), ease(u)) + V3(0, 1.2 * 4 * u * (1 - u), 0)
	elseif t < TOP then -- бегом по лбу
		return on(LIP:Lerp(HOLE, ease((t - HOP - 0.4) / (TOP - HOP - 0.45)))) + V3(0, 0.12, 0)
	elseif t < BLOW then
		return on(HOLE) + V3(0, 0.05, 0)
	elseif t < LANDED then -- на столбе
		local up = 6.2 * ease((t - BLOW) / 0.55) * (1 - ease((t - OUT) / (LANDED - OUT)) ^ 1.6)
		local loose = hill(t, BLOW + 0.3, BLOW + 0.8, OUT - 0.3, OUT)
		return on(HOLE) + V3(0.7 * loose * sin(t * 2.6), up + 0.35 * loose * sin(t * 6.4) - 1.4 * ease((t - OUT) / (LANDED - OUT)), 0.4 * loose * cos(t * 2.6))
	elseif t < SLIDE then
		return on(HOLE) + V3(0, -1.4, 0)
	elseif t < OFF then -- по лбу вниз
		local u = (t - SLIDE) / (OFF - SLIDE)
		local go = u * u
		local down = on(LIP) + V3(0, -1.4, -0.6)
		if go < 0.62 then
			return (on(HOLE) + V3(0, -1.4, 0)):Lerp(down, go / 0.62)
		end
		local w = (go - 0.62) / 0.38
		return down:Lerp(V3(0, -0.4, -15.3), w) + V3(0, 0.5 * 4 * w * (1 - w), 0)
	end
	return nil
end
local WAY: Cuddle.Way = {
	id = "astral_leviathan", long = 10.5, of = OF, spot = V3(-0.5, -20, 0), quick = { { HOP - 0.05, HOP + 0.5 }, { BLOW - 0.03, BLOW + 0.5 }, { SLIDE, OFF + 0.2 } }, show = { 9.3, 12 },
	leave = { { 0.7, HOP, nil :: any, HOP }, { HOP, OFF, nil :: any, OFF }, { OFF, 10.5, nil :: any, 10.5 } },
	body = { { 0, 0, 0, 1.0 }, { 0.95, 0, 0.1, 0 }, { BOOP, 0, 0.1, -0.25 }, { LIFT - 0.1, 0, 0.1, -0.2 }, { LIFT + 0.8, 0, -1.2, 0.5 }, { TOP, 0, -1.4, 0.6 }, { BLOW - 0.1, 0, -2.0, 0.6 }, { BLOW + 0.15, 0, -1.1, 0.6 }, { 5, 0, -1.4, 0.6 }, { OUT, 0, -1.4, 0.6 }, { LANDED + 0.05, 0, -1.8, 0.6 }, { SLIDE + 0.1, 0, -0.6, 0 }, { OFF, 0, 0, 0 }, { GIFT, 0, 0.1, -2.35 }, { 12, 0, 0.1, -2.35 } },
	turn = { { 0, -0.1 }, { 0.95, -0.45 }, { LIFT - 0.1, -0.45 }, { LIFT + 0.8, -0.02 }, { TOP, 0 }, { BLOW - 0.1, -0.05 }, { BLOW + 0.15, 0.08 }, { 5, 0.02 }, { OUT, 0 }, { LANDED + 0.05, -0.06 }, { SLIDE + 0.15, -0.36 }, { OFF, -0.45 }, { GIFT, -0.45 }, { 12, -0.45 } },
	bones = bones, feet = {},
	man = {
		at = { { 0, -0.5, -0.03, -20 }, { 0.95, 0, -0.06, Z }, { 1.9, 0, -0.06, Z }, { HOP - 0.06, 0, -0.4, Z }, { HOP, 0, -0.2, Z }, { OFF, 0, -0.4, -15.3 }, { OFF + 0.25, 0, -0.5, -15.5 }, { 8.55, 0, -0.06, -15.3 }, { 9.0, -0.2, -0.06, -15 }, { 9.45, -1.8, -0.06, -14.8 }, { 9.9, -3.25, -0.06, -15.1 }, { 12, -3.25, -0.06, -15.1 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.95, 0, pi - 0.1, 0 }, { BOOP + 0.1, -0.12, pi - 0.2, 0 }, { 1.85, -0.12, pi - 0.2, 0 }, { HOP, -0.15, pi, 0 }, { HOP + 0.35, -0.25, pi, 0 }, { TOP - 0.1, -0.1, pi, 0 }, { TOP + 0.2, 0, 0.3, 0 }, { BLOW, 0, 0, 0 }, { SLIDE, 0.2, 0, 0 }, { OFF - 0.25, 0.25, 0, 0 }, { OFF, -0.1, 0, 0 }, { OFF + 0.25, -0.15, -0.2, 0 }, { 8.6, 0, -pi + 0.9, 0 }, { GIFT, 0, -pi + 0.5, 0 }, { 9.1, 0, -pi + 0.4, 0 }, { 9.6, 0, -pi - 0.75, 0 }, { 12, 0, -pi - 0.8, 0.06 } },
		chest = { { 0, -0.05 }, { BOOP, -0.1 }, { 1.85, -0.1 }, { HOP, -0.2 }, { 3, -0.1 }, { TOP + 0.2, -0.15 }, { BLOW - 0.05, -0.1 }, { BLOW + 0.15, 0.25 }, { 5, 0.05 }, { OUT, -0.1 }, { LANDED, -0.2 }, { SLIDE + 0.2, 0.15 }, { OFF, 0.1 }, { OFF + 0.25, -0.25 }, { 8.6, 0 }, { 12, 0.05 } },
		nod = { { 0, 0.3 }, { BOOP + 0.05, -0.3 }, { 1.8, -0.3 }, { HOP, 0.3 }, { TOP, 0 }, { TOP + 0.25, -0.5 }, { BLOW - 0.02, -0.5 }, { BLOW + 0.12, 0.5 }, { 5, 0.2 }, { OUT + 0.05, -0.5 }, { LANDED, 0 }, { SLIDE + 0.1, 0.3 }, { OFF, 0.2 }, { 8.6, 0.2 }, { 12, 0.2, 0, 0.12 } },
		gaze = { { 0, "Head", 0, 12, -10, hold = 0.6 }, { 4.35, "w", -9, 14, -27, hold = 1.9 }, { SLIDE + 0.1, "w", -7, 6, -26, hold = 1.1 }, { GIFT - 0.1, "Jaw", 0, 12, -13.3, hold = 0.4 }, { 9.5, "w", -10, 5.5, -22, hold = 2 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { BOOP, "Jaw", -0.47, 11.37, -12.72, n = V3(-0.3, -0.3, -0.9), up = 0.05, hold = 0.72 }, { HOP, "r", 0.8, -0.8, 0.3 }, { HOP + 0.2, "r", 0.8, 0.9, -0.5 }, { 2.75, "r", 0.7, -0.7, -0.6 }, { 3.0, "r", 0.7, -0.9, 0.5 }, { 3.25, "r", 0.7, -0.6, -0.7 }, { TOP, "r", 0.8, -0.8, 0.2 }, { TOP + 0.25, "r", 0.6, -0.8, -0.5 },
			{ BLOW + 0.2, "r", 0.9, 1.25, 0 }, { 4.8, "r", 1.5, 0.35, 0 }, { 5.5, "r", 1.35, 0.7, -0.3 }, { 5.9, "r", 0.45, 1.5, -0.35 }, { OUT, "r", 0.6, 1.4, -0.3 }, { LANDED, "r", 1.3, 0.4, -0.3 }, { SLIDE + 0.15, "r", 0.7, 1.4, 0 }, { OFF, "r", 0.7, 1.35, 0 }, { OFF + 0.3, "r", 0.7, 0.3, -0.8 }, { GIFT, "r", 0.1, -0.05, -1.35 }, { GIFT + 0.4, "r", 0.1, -0.05, -1.35 }, { 9.4, "r", 1.25, 0.8, -0.2 }, { 12, "r", 1.25, 0.8, -0.2 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { BOOP + 0.04, "Jaw", 0.47, 11.37, -12.72, n = V3(0.3, -0.3, -0.9), up = 0.05, hold = 0.68 }, { HOP, "l", 0.8, -0.8, 0.3 }, { HOP + 0.22, "l", 0.8, 0.9, -0.5 }, { 2.75, "l", 0.7, -0.9, 0.5 }, { 3.0, "l", 0.7, -0.6, -0.7 }, { 3.25, "l", 0.7, -0.9, 0.5 }, { TOP, "l", 0.8, -0.6, -0.4 }, { TOP + 0.25, "l", 0.6, -0.8, -0.5 },
			{ BLOW + 0.2, "l", 0.9, 1.25, 0 }, { 4.8, "l", 1.5, 0.35, 0 }, { 5.5, "l", 1.4, 0.5, -0.2 }, { OUT, "l", 1.45, 0.4, -0.1 }, { LANDED, "l", 1.3, 0.4, -0.3 }, { SLIDE + 0.17, "l", 0.7, 1.4, 0 }, { OFF, "l", 0.7, 1.35, 0 }, { OFF + 0.3, "l", 0.8, -0.6, -0.5 }, { 8.6, "l", 0.7, -0.8, -0.4 }, { GIFT + 0.95, "Jaw", -0.1, 12.17, -13.27, n = V3(-0.35, -0.12, -0.93), up = 0.05, hold = 3 },
		},
		air = { { HOP - 0.02, OFF + 0.05, 0 } },
	},
	cam = {
		{ 0, -17.92, 6.99, -21.37, -0.04, 7.33, -5.9, 62 }, { BOOP, -10.5, 3.95, -17.62, 0.58, 4.93, -9.99, 56.92 }, { LIFT, -11, 5, -18, 0, 5, -10.4, 55 }, { 2.68, -13.17, 7.49, -20.78, 0, 7.35, -9, 52.01 }, { TOP - 0.2, -15, 10, -23, 0, 10, -7, 60 }, { BLOW - 0.05, -13.63, 10.96, -22.17, 0.2, 11.75, -6.29, 51.79 }, { 4.7, -12.53, 14.08, -25.05, -0.13, 14.81, -5.95, 51.44 }, { 5.75, -11.66, 17.52, -21.12, 0, 13.29, -5.07, 47.59 }, { OUT, -11.2, 13.98, -23.4, -0.9, 12.92, -5.96, 57.9 }, { LANDED, -11.14, 11.88, -23.56, -0.42, 11.28, -7.06, 54.39 }, { OFF + 0.1, -11.93, 6.11, -21.08, 0.37, 6, -9.07, 59.73 }, { GIFT + 0.3, -12.57, 4.91, -21.3, -0.07, 4.92, -12.66, 50.5 }, { 9.78, -11.29, 5, -21.6, 0, 4.7, -13.33, 51.27 }, { 10.5, -11, 5, -21.6, 0, 4.7, -13.4, 50 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local blow = hill(t, BLOW - 0.02, BLOW + 0.12, OUT - 0.15, OUT + 0.2)
		swim(v, t, 1 + 0.5 * blow, 1)
		-- Гудят лбами: дрожь бежит от носа к хвосту.
		local hum = hill(t, BOOP + 0.1, BOOP + 0.2, 1.75, 1.9)
		v.add("Head", 0, 0.012 * hum * sin(t * 50), 0)
		v.man.at += V3(0.02 * hum * sin(t * 50), 0, 0)
		if hum > 0.5 and (c.mark.h or 0) < t then
			c.mark.h = t + 0.16
			stars(Cuddle.on(c, "Jaw", V3(0, 12.3, -13.2)), 3, 7)
		end
		-- Набирает воздух, потом бьёт фонтан.
		v.add("Head", 0.025 * blow * sin(t * 31), 0, 0)
		v.man.turn += V3(0, 0, 0.22 * blow * sin(t * 2.6 + 1))
		-- На «спасибо» трётся носом.
		local cosy = hill(t, 9.3, 9.6, 12, 13)
		v.add("Chest", 0, 0.05 * cosy * sin(t * 4), 0)
	end,
	after = function(c: Cuddle.Scene, v: any, t: number)
		local man: any = c.man
		if not man then
			return
		end
		local at = path(c, t)
		if at then
			local k = ease((t - HOP) / 0.08) * (1 - ease((t - OFF + 0.06) / 0.06))
			v.man.at = (v.man.at :: Vector3):Lerp(at, k)
			local tilt = v.turn.X
			-- Бег, парение, скольжение сидя.
			local run = hill(t, HOP + 0.35, HOP + 0.45, TOP - 0.1, TOP)
			local fly = hill(t, BLOW, BLOW + 0.2, OUT + 0.05, LANDED - 0.05)
			local sit = ease((t - LANDED + 0.12) / 0.12) * (1 - ease((t - OFF + 0.22) / 0.2))
			local w = t * 17
			local kick = 0.35 * fly * sin(t * 8)
			local ankle = -1.95 + 0.2 * fly + 1.0 * sit
			local front = -1.55 * sit
			v.hang = { k = k, L = V3(-0.45 - 0.35 * fly, ankle + 0.45 * run * math.max(0, sin(w)), front - 0.75 * run * cos(w) + kick), R = V3(0.45 + 0.35 * fly, ankle + 0.45 * run * math.max(0, -sin(w)), front + 0.75 * run * cos(w) - kick) }
			v.man.turn += V3(0.5 * tilt * sit, 0, 0)
			-- Один оборот на верхушке столба, показывая себя со всех сторон.
			v.man.turn += V3(0, 2 * pi * (ease((t - BLOW - 0.1) / 0.9) - 1) * (if t > BLOW then 1 else 0), 0)
		end
		-- Столб: полупрозрачное ядро и звёзды по спирали.
		local blow = hill(t, BLOW - 0.02, BLOW + 0.1, OUT - 0.2, OUT + 0.25)
		local hole = Cuddle.on(c, "Head", HOLE)
		local tall = if at then math.max(0.1, (at :: Vector3).Y + 0.1 - c.base:PointToObjectSpace(hole).Y) else 0.1
		if t > BLOW - 0.05 and t < OUT + 0.5 then
			local col = c.mark.col
			if not col then
				col = {}
				for i = 1, 14 do
					col[i] = Make.part(V3(1, 1, 1), c.base, if i <= 2 then STARS[2] else STARS[i % 3 + 1], Rig.root, Enum.Material.Neon, if i <= 2 then Enum.PartType.Cylinder else nil)
					Debris:AddItem(col[i], 5)
				end
				c.mark.col = col
			end
			local up = c.base.UpVector
			for i, p in col do
				if i <= 2 then
					local wide = (if i == 1 then 1.5 else 0.8) * (1 + 0.12 * sin(t * 23 + i)) * blow
					p.Size = V3(tall, math.max(0.05, wide), math.max(0.05, wide))
					p.CFrame = CF(hole + up * (tall / 2)) * c.base.Rotation * CFrame.Angles(0, 0, pi / 2)
					p.Transparency = 1 - (if i == 1 then 0.25 else 0.4) * blow
				else
					local u = (t * 1.7 + i / 12) % 1
					local a = i * 2.4 + t * 5
					local r = 0.7 + 0.5 * u
					p.Size = V3(0.34, 0.34, 0.34) * blow * (1.1 - 0.5 * u)
					p.CFrame = CF(hole + c.base:VectorToWorldSpace(V3(r * cos(a), tall * u, r * sin(a)))) * CFrame.Angles(t * 5 + i, t * 4, 0)
					p.Transparency = 1 - blow
				end
			end
			if (c.mark.f or 0) < t and blow > 0.4 then
				c.mark.f = t + 0.05
				Fx.burst(CF(hole + up * tall), 2, { color = STARS[math.random(1, 3)], color2 = WHITE, size = 0.7, life = 0.8, speed = 9, spread = 70, gravity = 22, glow = 1 })
			end
		end
		-- Пойманная звезда: в руке, потом подарок киту.
		if t > 5.35 then
			local hand = Cuddle.where(c, { 0, "r", 0.45, 1.5, -0.35 } :: any)
			local grab, give = ease((t - 5.35) / 0.55), ease((t - GIFT - 0.15) / 0.3)
			local from = c.base * V3(3.5, 20, -9)
			local held = if t < 5.9 then from:Lerp(hand + Vector3.yAxis * 0.5, grab) else (if t > 8.4 then Cuddle.where(c, { 0, "r", 0.1, 0.35, -1.6 } :: any) else Cuddle.where(c, { 0, "r", 0.6, 1.9, -0.2 } :: any))
			local nose = Cuddle.on(c, "Jaw", NOSE + V3(0, 1.0, 0))
			local spot = held:Lerp(nose, give)
			star(c, "gift", CFrame.lookAt(spot, spot + c.base:VectorToWorldSpace(V3(-0.6, 0, -1))) * CFrame.Angles(0, 0, 0.3 * sin(t * 3)), 1.15 * ease((t - 5.35) / 0.2), 0)
		end
	end,
	cues = {
		{ BOOP + 0.05, function() Sound.voice("astral_leviathan", "soft", nil, 0.5) end }, { BOOP + 0.4, function() Sound.voice("astral_leviathan", "soft", nil, 0.3) end }, { HOP, function(c: Cuddle.Scene) Kit.snow(c, 0, Z, 10, 1.2, 10) Sound.play("jump", 1.2, 0.4) end },
		{ 2.75, function() Sound.play("step", 1.2, 0.35) end }, { 3.0, function() Sound.play("step", 1.3, 0.35) end }, { 3.25, function() Sound.play("step", 1.4, 0.35) end }, { TOP + 0.2, function() Sound.voice("astral_leviathan", "puff", nil, 0.45) end },
		{ BLOW, function(c: Cuddle.Scene) Fx.shake(0.4) stars(Cuddle.on(c, "Head", HOLE), 34, 24) Sound.play("steam", 1.2, 0.55) Sound.play("win", 1.3, 0.35) end }, { 4.6, function() Sound.play("near", 1.5, 0.35) end },
		{ 5.9, function(c: Cuddle.Scene) stars(Cuddle.where(c, { 0, "r", 0.5, 1.8, -0.3 } :: any), 10, 8) Sound.play("coin", 1.6, 0.4) end }, { OUT, function() Sound.play("steam", 0.7, 0.35) end },
		{ LANDED, function(c: Cuddle.Scene) stars(Cuddle.on(c, "Head", HOLE), 8, 8) Sound.play("splat", 1.1, 0.4) end }, { SLIDE, function() Sound.play("bo_fall", 1.6, 0.4) end }, { OFF, function(c: Cuddle.Scene) Kit.snow(c, 0, -15.4, 18, 1.5, 13) Sound.play("snow_hit", 1.1, 0.45) end },
		{ GIFT + 0.45, function(c: Cuddle.Scene) stars(Cuddle.on(c, "Jaw", NOSE), 22, 13) Sound.play("near", 2.2, 0.45) end }, { 9.4, function() Sound.voice("astral_leviathan", "soft", nil, 0.45) end },
	},
}
local kit: any = WAY
kit.kit = { fin = fin, swim = swim, stars = stars, REST = REST, WAVE = WAVE, HIGH = HIGH, TOUCH = TOUCH, CLAP = CLAP, SEAT = SEAT, SKY = SKY, WHITE = WHITE, GOLD = GOLD, STARS = STARS }
return WAY
