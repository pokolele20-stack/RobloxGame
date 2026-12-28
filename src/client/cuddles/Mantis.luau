--!strict
-- Рак-богомол. Боксёр: повторяет за гостем каждое движение, а глаза у него смотрят каждый в свою сторону.
-- Главный миг: гость показал удар, и этот удар ему вернули. Кулаки бьют быстрее глаза, вокруг кольцо снега, гость улетает в сугроб.
-- Потом боксёр сам пугается, что натворил, скачет к гостю, сбивает с его головы снег и подставляет кулак.
local Debris = game:GetService("Debris")
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local hill, ease = Cuddle.hill, Cuddle.ease

local OF: Cuddle.Species = {
	soft = {
		WhiskL1 = { V3(-1.5, 0.8, -0.9), 3.2, 0.3, 26, 0.4 }, WhiskR1 = { V3(1.5, 0.8, -0.9), 3.1, 0.3, 26, 0.4 }, WhiskL2 = { V3(-1, 2.5, 0), 2.6, 0.3, 34, 0.55 }, WhiskR2 = { V3(1, 2.5, 0), 2.5, 0.3, 34, 0.55 },
		TailL = { V3(-1, 1.5, 0.8), 3, 0.35, 16, 0.35 }, TailR = { V3(1, 1.5, 0.8), 2.9, 0.35, 16, 0.35 }, EyeL = { V3(-0.2, 0.7, 0), 4.5, 0.3, 14, 0.3 }, EyeR = { V3(0.2, 0.7, 0), 4.3, 0.3, 14, 0.3 },
	},
	legs = {}, toe = 0, paw = 0, hull = {}, poles = {}, spine = { "Chest", "Head" },
	drag = { -- в кувырке сквозь снег не проходят
		{ "Spine4", V3(0, 3.67, 1.41), 0.1 }, { "TailL", V3(-1.66, 2.65, 0.98), 0.1 }, { "TailR", V3(1.66, 2.65, 0.98), 0.1 },
		{ "WhiskL1", V3(-1.49, 0.52, -0.95), 0.1 }, { "WhiskR1", V3(1.49, 0.52, -0.95), 0.1 }, { "WhiskL2", V3(-1.26, 2.61, 0.52), 0.1 }, { "WhiskR2", V3(1.26, 2.61, 0.52), 0.1 },
		{ "ClawL2", V3(0.65, 1.11, -2.78), 0.1 }, { "ClawR2", V3(-0.65, 1.11, -2.78), 0.1 },
	},
}
local HUES = { Color3.fromHex("38F0C8"), Color3.fromHex("5CA8FF"), Color3.fromHex("FF6AC8"), Color3.fromHex("FFE066") }

-- Шесть ног по две кости. Конец ноги держит место на снегу: сдвиг тела делится между суставами. inv: столбцы обратной матрицы, посчитаны по модели.
local SEAT = V3(0, 2.19, 0.07)
local LEGS: { [string]: { foot: Vector3, one: Vector3, two: Vector3, inv: { Vector3 } } } = {
	A = { foot = V3(-2.66, 0, -1.96), one = V3(-2.05, -2.35, -1.18), two = V3(-0.74, -2.74, -0.68), inv = { V3(0.272, 0.3846, 0.1447), V3(0.3846, 0.7301, 0.2532), V3(0.1447, 0.2532, 0.1459) } },
	B = { foot = V3(-2.66, 0, 0.13), one = V3(-2.05, -2.22, 0.31), two = V3(-0.74, -2.74, 0.18), inv = { V3(0.2972, 0.4119, -0.0409), V3(0.4119, 0.7802, -0.0709), V3(-0.0409, -0.0709, 0.0648) } },
	C = { foot = V3(-2.66, 0, 2.39), one = V3(-2.05, -2.13, 1.96), two = V3(-0.74, -2.74, 1.14), inv = { V3(0.1994, 0.2531, -0.1674), V3(0.2531, 0.4707, -0.2773), V3(-0.1674, -0.2773, 0.2282) } },
}
local FLIP = V3(-1, 1, 1)
-- step(имя, сторона): куда ушла стопа от своего места и стоит ли она.
local function legs(c: Cuddle.Scene, v: any, step: (string, number) -> (Vector3, boolean))
	local back = CFrame.fromEulerAnglesYXZ(v.turn.X, v.turn.Y, v.turn.Z):Inverse()
	for name, l in LEGS do
		for side, s in { L = -1, R = 1 } :: { [string]: number } do
			local arm = (if s < 0 then l.foot else l.foot * FLIP) - SEAT
			local to, down = step(name, s)
			local d = back * (arm + (to - v.body) / c.S) - arm
			if s > 0 then -- правая зеркалит левую
				d *= FLIP
			end
			local pull = l.inv[1] * d.X + l.inv[2] * d.Y + l.inv[3] * d.Z
			local a, b = l.one:Cross(pull), l.two:Cross(pull)
			local m = if s < 0 then V3(1, 1, 1) else V3(1, -1, -1)
			a, b = a * m, b * m
			v.add(`Leg{name}{side}1`, a.X, a.Y, a.Z)
			v.add(`Leg{name}{side}2`, b.X, b.Y, b.Z)
			c.touch[`Leg{name}{side}`] = down
		end
	end
end
-- Скачки: { миг, до, откуда z, куда z }. Ноги идут чуть вразнобой.
local function hops(list: { { number } }): (number) -> ((string, number) -> (Vector3, boolean))
	return function(t: number)
		return function(name: string, s: number): (Vector3, boolean)
			local late = (if name == "A" then 0 elseif name == "B" then 0.03 else 0.06) + (if s > 0 then 0.015 else 0)
			local z = 0
			for _, h in list do
				local u = math.clamp((t - h[1] - late) / (h[2] - h[1] - 0.05), 0, 1)
				if u > 0 then
					z = h[3] + (h[4] - h[3]) * ease(u)
				end
				if u > 0 and u < 1 then
					return V3(0, (h[5] or 1.1) * sin(pi * u), z), false
				end
			end
			return V3(0, 0, z), true
		end
	end
end
-- Клешни: { миг, плечо левой, предплечье левой, плечо правой, предплечье правой }, наружу зеркально.
type Bones = { [string]: { Cuddle.Key } }
local GUARD, FOLD, HIT, RAISE, SHY = { 0.5, 0.15, 0.75, 0 }, { -0.5, 0.2, 1.9, 0 }, { 1.4, 0.1, -1.25, 0 }, { 1.15, 0.45, 0.35, 0 }, { 0.9, -0.35, 1.0, -0.3 }
local BUMP, REST = { -0.35, 0.05, 0.5, -0.1 }, { 0, 0, 0, 0 }
local function claws(bones: Bones, list: { any })
	for i, side in { "L", "R" } do
		local s, one, two = if side == "L" then 1 else -1, {}, {}
		for _, k in list do
			local p, t = k[1 + i], if k[1] > 0 then k[1] + (if s < 0 then 0.03 else 0) else 0
			table.insert(one, { t, p[1], p[2] * s, 0, snap = k.snap } :: any)
			table.insert(two, { if t > 0 and not k.snap then t + 0.04 else t, p[3], p[4] * s, 0, snap = k.snap } :: any)
		end
		bones[`Claw{side}1`], bones[`Claw{side}2`] = one, two
	end
end
-- Глаза на стебельках: calm крутятся каждый сам по себе, lock 1: оба уставились на гостя.
local function eyes(v: any, t: number, lock: number)
	local k = 1 - lock
	v.add("EyeL", 0.35 * k * sin(t * 2.7) - 0.25 * lock, 0.5 * k * sin(t * 1.9 + 1), 0.4 * k * sin(t * 2.3))
	v.add("EyeR", 0.35 * k * sin(t * 2.2 + 2), 0.5 * k * sin(t * 2.9), 0.4 * k * sin(t * 1.7 + 3))
	v.add("EyeR", -0.25 * lock, 0, 0)
	v.add("EarL", 0, 0.12 * sin(t * 4.1), 0)
	v.add("EarR", 0, -0.12 * sin(t * 4.1 + 0.6), 0)
	for i = 2, 4 do
		v.add(`Spine{i}`, 0.03 * sin(t * 2.1 - 0.6 * i), 0.05 * sin(t * 1.5 - 0.6 * i), 0)
	end
end
local function club(c: Cuddle.Scene, side: number): Vector3
	return Cuddle.on(c, if side < 0 then "ClawL2" else "ClawR2", V3(1.5 * side, 2.75, -4.4))
end
local function pop(c: Cuddle.Scene, at: Vector3, count: number, speed: number)
	for i, hue in HUES do
		Fx.burst(CF(at), count, { color = hue, color2 = Color3.new(1, 1, 1), size = 0.5 + 0.08 * i, life = 0.5, speed = speed, spread = 180, gravity = 4, glow = 1 })
	end
end
-- Кольцо по снегу: плоский круг расширяется и тает.
local function ring(c: Cuddle.Scene, name: string, at: Vector3, t: number, from: number, long: number, size: number, up: boolean?)
	local u = (t - from) / long
	local p = c.mark[name]
	if u >= 0 and u < 1 and not p then
		p = {}
		for i = 1, 14 do
			p[i] = Make.part(V3(0.3, 0.3, 0.3), CF(at), HUES[1 + i % 4], Rig.root, Enum.Material.Neon)
			p[i].CastShadow = false
			Debris:AddItem(p[i], long + 0.5)
		end
		c.mark[name] = p
	end
	if p and u >= 0 then
		local r = 0.6 + size * (1 - (1 - math.min(u, 1)) ^ 2.4)
		for i, part in p do
			local a = i / 14 * 2 * pi
			local dir = if up then V3(cos(a), sin(a), 0) else V3(cos(a), 0, sin(a))
			part.Size = V3(0.12 + 0.3 * (1 - u), if up then 0.16 else 0.4 * (1 - u) + 0.06, 2 * pi * r / 14 * 0.86)
			part.Transparency = math.clamp(0.15 + 0.85 * u, 0, 1)
			part.CFrame = c.base * CFrame.lookAt(at + dir * r, at + dir * r + (if up then V3(-sin(a), cos(a), 0) else V3(-sin(a), 0, cos(a))))
		end
	end
end

local JAB, LOAD, BLOW, DROP, LEAP, TAP, FIST = 3.15, 3.7, 4.6, 5.2, 5.95, 7.4, 8.75
local Z, FAR, NEAR = -10.2, -14.8, -6.9
local HOPS = { { LEAP, LEAP + 0.36, 0, NEAR / 3 }, { LEAP + 0.42, LEAP + 0.78, NEAR / 3, 2 * NEAR / 3 }, { LEAP + 0.84, LEAP + 1.2, 2 * NEAR / 3, NEAR } }
local gait = hops(HOPS)
local bones: Bones = {
	Chest = { { 0, 0 }, { 1.4, 0.1 }, { 3.0, 0.08 }, { LOAD, 0.05 }, { BLOW - 0.1, 0.3 }, { BLOW, -0.25, snap = true } :: any, { BLOW + 0.3, -0.1 }, { 5.2, 0.12 }, { LEAP, 0 }, { TAP - 0.1, 0.15 }, { 8.1, 0 }, { FIST, -0.08 }, { FIST + 0.2, 0.08 }, { 12, 0 } },
	Head = { { 0, 0 }, { 1.4, 0 }, { 3.0, 0, 0, 0 }, { 3.35, -0.1, 0, 0.35 }, { LOAD, -0.05, 0, 0 }, { BLOW - 0.1, -0.25 }, { BLOW, 0.2, snap = true } :: any, { BLOW + 0.35, 0 }, { 5.2, 0.1, 0, 0.2 }, { 5.6, 0.1, 0, -0.2 }, { LEAP, -0.05 }, { TAP, -0.15, 0, 0.15 }, { 8.1, 0, 0, -0.1 }, { FIST, 0 }, { FIST + 0.25, 0.1, 0, 0.2 }, { 12, 0.05, 0, 0.1 } },
	Spine4 = { { 0, 0 }, { LOAD, 0 }, { BLOW - 0.1, 0.45 }, { BLOW, -0.25, snap = true } :: any, { 5.3, 0.1 }, { LEAP, 0 }, { FIST, 0 }, { FIST + 0.2, 0.3 }, { 12, 0.2 } },
}
claws(bones, {
	{ 0, REST, REST }, { 0.9, GUARD, GUARD }, { 1.3, GUARD, GUARD }, { 1.5, RAISE, GUARD }, { 1.8, RAISE, GUARD }, { 2.0, GUARD, RAISE }, { 2.2, GUARD, RAISE }, { 2.36, RAISE, RAISE }, { 2.75, RAISE, RAISE }, { 3.0, GUARD, GUARD }, { LOAD - 0.1, GUARD, GUARD }, { LOAD + 0.3, FOLD, FOLD }, { BLOW - 0.06, FOLD, FOLD },
	{ BLOW, HIT, HIT, snap = true }, { BLOW + 0.12, HIT, HIT }, { BLOW + 0.45, GUARD, GUARD }, { 5.25, SHY, SHY }, { 5.8, SHY, SHY }, { LEAP + 0.1, GUARD, GUARD }, { TAP - 0.3, GUARD, FOLD }, { TAP, GUARD, { 1.1, -0.35, -0.75, -0.1 }, snap = true }, { TAP + 0.12, GUARD, { 1.25, -0.3, -0.45, -0.1 } }, { TAP + 0.26, GUARD, { 1.1, -0.35, -0.75, -0.1 }, snap = true }, { TAP + 0.5, GUARD, GUARD },
	{ 8.3, GUARD, GUARD }, { FIST - 0.2, BUMP, GUARD }, { FIST, { -0.35, 0.05, 0.3, -0.1 }, GUARD, snap = true }, { FIST + 0.1, { -0.35, 0.05, 0.3, -0.1 }, GUARD }, { FIST + 0.4, { -0.1, 0.1, 0.7, 0 }, GUARD }, { 9.2, RAISE, RAISE }, { 12, RAISE, RAISE },
} :: { any })
local WAY: Cuddle.Way = {
	id = "prism_mantis", long = 10.1, of = OF, spot = V3(-0.5, -19, 0), quick = { { BLOW - 0.1, DROP + 0.2 } }, leave = { { 0.8, BLOW - 0.05, nil :: any, 4.5 }, { BLOW, 7.2, nil :: any, 7.2 } }, show = { 9.1, 11 },
	feet = {},
	body = {
		{ 0, 0, 0, 0 }, { 0.9, 0, 0.1, 0 }, { LOAD - 0.1, 0, 0.05, 0 }, { LOAD + 0.35, 0, -0.55, 0.45 }, { BLOW - 0.06, 0, -0.65, 0.5 }, { BLOW, 0, 0, -0.3, snap = true } :: any, { BLOW + 0.4, 0, 0, 0 }, { 5.25, 0, -0.4, 0.3 }, { LEAP - 0.02, 0, -0.45, 0.1 },
		{ LEAP + 0.18, 0, 1.0, NEAR / 6 }, { LEAP + 0.38, 0, -0.35, NEAR / 3 }, { LEAP + 0.6, 0, 1.0, NEAR / 2 }, { LEAP + 0.8, 0, -0.35, NEAR * 2 / 3 }, { LEAP + 1.02, 0, 1.0, NEAR * 5 / 6 }, { LEAP + 1.22, 0, -0.4, NEAR }, { TAP - 0.05, 0, 0.1, NEAR }, { 8.2, 0, 0, NEAR }, { FIST, 0, -0.5, NEAR - 0.6 }, { FIST + 0.12, 0, -0.45, NEAR - 0.5 }, { FIST + 0.35, 0, 0.1, NEAR + 0.2 }, { 12, 0, 0, NEAR + 0.2 },
	},
	turn = { { 0, 0 }, { LOAD, 0 }, { LOAD + 0.4, 0.1 }, { BLOW - 0.06, 0.12 }, { BLOW, -0.08, snap = true } :: any, { BLOW + 0.4, 0 }, { LEAP + 0.18, 0.12 }, { LEAP + 0.38, -0.06 }, { LEAP + 0.6, 0.12 }, { LEAP + 0.8, -0.06 }, { LEAP + 1.02, 0.12 }, { LEAP + 1.25, -0.04 }, { TAP, 0 }, { 12, 0 } },
	bones = bones,
	man = {
		at = {
			{ 0, -0.5, -0.03, -19 }, { 0.95, 0, -0.06, Z }, { 3.0, 0, -0.12, Z }, { JAB, 0, -0.25, Z + 0.35 }, { 3.5, 0, -0.1, Z }, { BLOW - 0.05, 0, -0.35, Z - 0.1 }, { BLOW + 0.02, 0, -0.1, Z - 0.3 }, { BLOW + 0.3, 0, 2.6, Z - 2.6 }, { DROP, 0, -1.55, FAR + 0.5, snap = true } :: any, { DROP + 0.3, 0, -1.6, FAR }, { 12, 0, -1.6, FAR },
		},
		turn = { { 0, -0.13, pi, 0 }, { 0.95, 0.03, pi - 0.3, 0 }, { 2.9, 0.03, pi - 0.35, 0 }, { JAB, -0.18, pi - 0.1, 0 }, { 3.5, 0, pi - 0.35, 0 }, { BLOW - 0.05, 0.12, pi - 0.35, 0 }, { BLOW + 0.05, 0.4, pi - 0.3, 0 }, { BLOW + 0.3, pi, pi - 0.2, 0 }, { DROP, 2 * pi + 0.3, pi - 0.3, 0 }, { DROP + 0.3, 2 * pi + 0.1, pi - 0.4, 0 }, { 12, 2 * pi + 0.08, pi - 0.5, 0 } },
		chest = { { 0, -0.05 }, { 1.2, 0 }, { 2.9, 0 }, { JAB - 0.12, 0, -0.35 }, { JAB, -0.1, 0.4 }, { 3.5, 0 }, { BLOW - 0.05, -0.2 }, { BLOW + 0.1, 0.35 }, { DROP, -0.2 }, { DROP + 0.4, 0.05 }, { TAP, -0.05 }, { FIST - 0.1, 0.05 }, { FIST, -0.1, 0.2 }, { FIST + 0.3, 0.1 }, { 12, 0.05 } },
		nod = { { 0, 0.05 }, { 1.2, 0 }, { 2.9, 0 }, { 3.6, 0.05 }, { 3.9, 0.1, 0, 0.25 }, { BLOW - 0.05, 0.1 }, { BLOW + 0.1, -0.35 }, { DROP + 0.35, -0.1 }, { 5.8, 0.05, 0.4 }, { 6.2, 0.05, -0.4 }, { TAP - 0.1, 0.1 }, { TAP, -0.25, 0, 0.1 }, { TAP + 0.12, 0.05 }, { TAP + 0.27, -0.25, 0, -0.1 }, { 8.2, 0.1 }, { FIST + 0.3, 0.15 }, { 12, 0.1 } },
		gaze = { { 0, "Head", 0, 4.4, -2.8, hold = 4.4 }, { DROP + 0.4, "Head", 0, 4.4, -2.8, hold = 7 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.7 }, { 1.05, "r", 0.35, -1.6, -0.3 }, { 1.36, "r", 0.6, 1.4, -0.3, hold = 0.3 }, { 1.86, "r", 0.35, -1.5, -0.3 }, { 2.0, "r", 0.35, -1.5, -0.3 }, { 2.24, "r", 0.7, 1.4, -0.3, hold = 0.4 }, { 2.88, "r", 0.05, -0.1, -0.8 }, { JAB - 0.12, "r", 0.3, -0.2, -0.35 }, { JAB, "r", -0.3, 0, -1.6, snap = true }, { JAB + 0.12, "r", -0.3, 0, -1.6 }, { 3.55, "r", 0.05, -0.1, -0.8 },
			{ 4.05, "r", 0.3, -0.4, -0.7 }, { BLOW - 0.06, "h", 0.35, -0.15, -0.95 }, { BLOW + 0.12, "r", 1.3, 0.7, -0.6 }, { BLOW + 0.4, "r", 1.4, 0.4, 0.2 }, { DROP + 0.05, "r", 0.8, -1.05, 0.4, hold = 2.2 }, { 7.9, "h", 0.5, 0.7, -0.1, hold = 0.2 }, { FIST - 0.25, "r", 0, -0.45, -0.9 }, { FIST, "ClawL2", -1.35, 2.7, -4.62, n = V3(0, 0, -1), up = 0.05, hold = 0.03 }, { FIST + 0.3, "r", 0.6, -0.2, -0.9 }, { 9.3, "r", 0.7, 1.35, -0.3 }, { 12, "r", 0.7, 1.35, -0.3 },
		} :: { any },
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.7 }, { 1.05, "l", 0.35, -1.6, -0.3 }, { 1.62, "l", 0.35, -1.5, -0.3 }, { 1.86, "l", 0.6, 1.4, -0.3 }, { 2.7, "l", 0.7, 1.4, -0.3 }, { 2.9, "l", 0.05, 0, -0.85 }, { 3.6, "l", 0.05, 0, -0.85 }, { 4.1, "l", 0.3, -0.3, -0.7 }, { BLOW - 0.05, "h", -0.35, 0.1, -0.95 },
			{ BLOW + 0.12, "l", 1.3, 0.8, -0.6 }, { BLOW + 0.4, "l", 1.4, 0.5, 0.2 }, { DROP + 0.05, "l", 0.8, -1.05, 0.4, hold = 2.2 }, { 7.9, "h", -0.5, 0.7, -0.1, hold = 0.2 }, { FIST - 0.2, "l", 0.5, -1.1, -0.4 }, { FIST + 0.3, "l", 0.5, -1.1, -0.4 }, { 9.33, "l", 0.7, 1.35, -0.3 }, { 12, "l", 0.7, 1.35, -0.3 },
		} :: { any },
		seat = { { BLOW + 0.4, 0 }, { DROP, -1 }, { 12, -1 } }, air = { { BLOW + 0.03, DROP, 0.2 } },
	},
	cam = {
		{ 0, -16.8, 9.66, -10.12, 0.89, 5.01, -5.21, 61.18 }, { 1.1, -11.39, 5.03, -8.09, -0.11, 4.67, -4.7, 58.66 }, { 2.05, -10.67, 9.33, -8.37, -0.86, 4.25, -4.52, 55.76 }, { 3, -11.22, 10.04, -8.78, -1.14, 4.44, -5.61, 60.38 }, { 3.75, -12.51, 5.16, -7.78, 0.06, 4.26, -5.89, 54.25 }, { BLOW - 0.1, -14.36, 3.25, -6.24, 0, 4.2, -6, 55 }, { DROP, -13.58, 4.13, -10.05, 0.13, 4.16, -7.22, 58.19 }, { 6.0, -13.56, 4.07, -11.83, -0.06, 3.07, -8.43, 56.64 }, { 6.7, -11.89, 4.71, -13.06, -0.37, 4.86, -10.37, 61.06 }, { TAP, -12.04, 4.68, -13.34, -0.1, 3.71, -11.21, 53.33 }, { 8.07, -10.26, 5.09, -13.47, -2.3, 3.61, -11.27, 56.66 }, { FIST, -9.51, 6.38, -12.65, -1.6, 4.56, -9.77, 62 }, { 9.43, -10.24, 5.43, -13.45, -0.16, 4.46, -11.33, 60.33 }, { 10.1, -10.37, 3.97, -14.77, -0.54, 3.65, -12.19, 59.39 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		eyes(v, t, hill(t, 3.25, 3.35, BLOW + 0.5, 5.1) + hill(t, TAP - 0.4, TAP - 0.2, 8, 8.3))
		-- Стойка боксёра: пружинит на месте, гость напротив в том же такте.
		local box = hill(t, 0.7, 1.0, LOAD - 0.2, LOAD) + 0.7 * hill(t, 8, 8.3, FIST - 0.2, FIST - 0.05) + hill(t, FIST + 0.3, FIST + 0.6, 12, 13)
		v.body += V3(0.18 * box * sin(t * 6.3), 0.16 * box * abs(sin(t * 6.3)), 0)
		v.turn += V3(0, 0, 0.03 * box * sin(t * 6.3))
		v.add("Head", 0, 0, -0.06 * box * sin(t * 6.3 + 0.5))
		-- Зеркало: повторяют друг за другом наклон и вилянье, он на миг позже.
		local wig = hill(t, 2.2, 2.35, 2.7, 2.85)
		v.man.turn += V3(0, 0, 0.16 * wig * sin((t - 2.2) * 15))
		v.turn += V3(0, 0, -0.1 * wig * sin((t - 2.28) * 15))
		v.add("Head", 0, 0, -0.2 * wig * sin((t - 2.28) * 15))
		local tilt = hill(t, 1.3, 1.45, 1.7, 1.85) - hill(t, 1.82, 1.95, 2.1, 2.2)
		v.man.nod += V3(0, 0, 0.3 * tilt)
		local echo = hill(t, 1.42, 1.57, 1.82, 1.97) - hill(t, 1.94, 2.07, 2.22, 2.32)
		v.add("Head", 0, 0, -0.35 * echo)
		-- Взводится: дрожит, хвост веером, кулаки искрят.
		local load = hill(t, LOAD, BLOW - 0.2, BLOW - 0.04, BLOW)
		v.body += V3(0.05 * load * sin(t * 70), 0.03 * load * sin(t * 83), 0)
		v.add("TailL", -0.15 * load, 0, 0.35 * load + 0.05 * load * sin(t * 50))
		v.add("TailR", -0.15 * load, 0, -0.35 * load - 0.05 * load * sin(t * 50 + 1))
		if t > LOAD + 0.2 and t < BLOW - 0.05 and (c.mark.spark or 0) < t then
			c.mark.spark = t + 0.08
			for s = -1, 1, 2 do
				Fx.burst(CF(club(c, s)), 2, { color = HUES[1 + math.floor(t * 12) % 4], color2 = Color3.new(1, 1, 1), size = 0.7, life = 0.3, speed = 4, spread = 180, glow = 1 })
			end
		end
		v.man.at += V3(0.04 * load * sin(t * 60), 0, 0) -- у гостя трясутся коленки
		-- Спрятался за кулаками, выглядывает.
		local shy = hill(t, 5.1, 5.3, 5.75, 5.9)
		v.turn += V3(0, 0.1 * shy * sin(t * 9), 0)
		ring(c, "wave", V3(0, 0.35, -7.6), t, BLOW, 0.7, 9)
		ring(c, "disc", V3(0, 4.2, -7.8), t, BLOW, 0.45, 5.5, true)
		ring(c, "fist", V3(-1.4, 2.6, FAR + 2), t, FIST, 0.5, 2.6, true)
		-- Отряхивает голову, радуются оба.
		v.man.nod += V3(0, 0.3 * hill(t, 7.75, 7.85, 8.05, 8.2) * sin(t * 40), 0)
		local joy = hill(t, 9.2, 9.4, 12, 13)
		v.hands.R, v.hands.L = V3(0, 0.25 * joy * sin(t * 16), 0), V3(0, 0.25 * joy * sin(t * 16 + 1), 0)
		v.add("ClawL2", 0.25 * joy * sin(t * 16), 0, 0)
		v.add("ClawR2", 0.25 * joy * sin(t * 16 + 1), 0, 0)
		legs(c, v, gait(t))
	end,
	-- Сугроб на голове.
	after = function(c: Cuddle.Scene, _: any, t: number)
		local man = c.man
		if not man then
			return
		end
		local cap = c.mark.cap
		if t > DROP and t < TAP + 0.3 and not cap then
			cap = {}
			for i, p in { { 1.5, 0 }, { 1.05, 0.55 }, { 0.6, 0.95 } } do
				cap[i] = Make.part(V3(p[1], p[1] * 0.7, p[1]), man.head, Color3.new(1, 1, 1), Rig.root, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
				Debris:AddItem(cap[i], 4)
			end
			c.mark.cap = cap
		end
		for i, p in cap or {} do
			local gone = t >= TAP + 0.28
			local squash = 1 - 0.35 * hill(t, TAP - 0.02, TAP + 0.03, TAP + 0.05, TAP + 0.2)
			p.Transparency = if gone then 1 else 0
			p.CFrame = man.head * CF(0.05 * i * sin(t * 7), (0.62 + 0.42 * (i - 1)) * squash + 0.1, 0)
		end
	end,
	cues = {
		{ 0.9, function() Sound.play("near", 1.3, 0.25) end }, { 1.5, function() Sound.voice("prism_mantis", "call", nil, 0.25) end }, { 2.0, function() Sound.voice("prism_mantis", "call", nil, 0.25) end }, { 2.36, function() Sound.voice("prism_mantis", "call", nil, 0.25) end },
		{ JAB, function() Sound.play("snow_throw", 1.5, 0.35) end }, { 3.36, function() Sound.play("near", 0.9, 0.3) end }, { LOAD + 0.1, function() Sound.play("creak", 1.5, 0.4) end }, { BLOW - 0.35, function() Sound.play("laser", 0.7, 0.2) end },
		{ BLOW, function(c: Cuddle.Scene) Fx.shake(0.6) pop(c, (c.base * CF(0, 4.2, -7.8)).Position, 10, 26) Kit.snow(c, 0, -7.8, 34, 2, 24) Sound.play("smash", 1, 0.6) Sound.play("crack", 1.2, 0.5) end },
		{ DROP, function(c: Cuddle.Scene) Kit.snow(c, 0, FAR + 0.6, 26, 1.9, 15) Sound.play("snow_hit", 0.9, 0.6) end }, { 5.3, function() Sound.play("oops", 1.3, 0.35) end },
		{ TAP, function(c: Cuddle.Scene) Kit.snow(c, 0, FAR, 4, 0.8, 5) Sound.play("click", 1.1, 0.4) end }, { TAP + 0.27, function(c: Cuddle.Scene) if c.man then Fx.burst(c.man.head * CF(0, 1, 0), 22, { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDEBFF"), size = 1.1, life = 0.7, speed = 9, smoke = true, gravity = 18, spread = 100 }) end Sound.play("snow_out", 1.2, 0.5) end },
		{ FIST, function(c: Cuddle.Scene) Fx.shake(0.15) pop(c, club(c, -1), 4, 12) Sound.play("coin", 0.9, 0.4) Sound.voice("prism_mantis", "soft", nil, 0.3) end },
	},
}
for _, h in HOPS do
	table.insert(WAY.cues, { h[1] + 0.05, function() Sound.play("jump", 1.6, 0.3) end } :: any)
	table.insert(WAY.cues, { h[2], function(c: Cuddle.Scene) Kit.snow(c, 0, h[4], 9, 1.1, 9) Sound.play("land", 1.4, 0.3) end } :: any)
end
table.sort(WAY.cues, function(a: any, b: any) return a[1] < b[1] end)
local kit: any = WAY
kit.kit = { legs = legs, hops = hops, claws = claws, eyes = eyes, club = club, pop = pop, ring = ring, HUES = HUES, GUARD = GUARD, FOLD = FOLD, HIT = HIT, RAISE = RAISE, SHY = SHY, REST = REST }
return WAY
