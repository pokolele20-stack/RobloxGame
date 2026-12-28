--!strict
-- Король йети. Гремит кулаками в грудь, а сам хочет обниматься, только не умеет вполсилы.
-- Главный миг: сгребает удирающего игрока, сажает на два кулака, как на диван, прижимает к бороде и укачивает. Потом гладит одним пальцем и вбивает в снег по пояс.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3 = Vector3.new
local sin, pi, abs = math.sin, math.pi, math.abs
local hill = Cuddle.hill

local OF: Cuddle.Species = {
	soft = { Beard = { V3(0, -3, 0), 2.2, 0.4, 26, 0.5 }, CapeL = { V3(-0.8, -3, 1), 2, 0.4, 24, 0.45 }, CapeR = { V3(0.8, -3, 1), 1.9, 0.4, 24, 0.45 } },
	legs = { "LegL", "LegR", "ArmL", "ArmR" }, toe = 1.6, paw = 0.35, hull = {},
	poles = { LegL = V3(-0.5, 0, -1), LegR = V3(0.5, 0, -1), ArmL = V3(-1, 0, 0.5), ArmR = V3(1, 0, 0.5) },
	spine = { "Chest", "Neck", "Head" },
}
local NAMES = { "Chest", "Neck", "Head" }
local REST, REAR, DOWN, HOLD, SORRY = { 0, 0, 0 }, { 0.12, -0.4, 0 }, { -0.05, -0.3, 0.2 }, { 0.1, -0.45, 0 }, { -0.05, -0.35, 0 }
local function limbs(hold: number?): Kit.Legs
	local out: Kit.Legs = {}
	for _, name in OF.legs do
		out[name] = { { 0, "s", 0, 0, 0, hold = hold } }
	end
	return out
end
-- Кулаки: одна запись на оба, x и крен зеркальны. late: на сколько отстаёт правый.
local function both(feet: Kit.Legs, t: number, frame: string, x: number, y: number, z: number, roll: number, more: { [string]: any }?, late: number?)
	for name, s in { ArmL = -1, ArmR = 1 } :: { [string]: number } do
		local k: any = { if s > 0 then t + (late or 0) else t, frame, x * s, y, z, roll = -roll * s }
		for key, v in more or {} do
			k[key] = v
		end
		table.insert(feet[name], k)
	end
end
local function down(feet: Kit.Legs, t: number, z: number, more: { [string]: any }?, late: number?)
	for name, s in { ArmL = -1, ArmR = 1 } :: { [string]: number } do
		local k: any = { if s > 0 then t + (late or 0) else t, "s", 0, z, 0 }
		for key, v in more or {} do
			k[key] = v
		end
		table.insert(feet[name], k)
	end
end

local GRAB, HUG, FREE, PAT, POP = 3.4, 4.1, 6.55, 7.5, 9.0
local feet = limbs()
down(feet, 0.85, 0)
both(feet, 1.05, "Chest", 5.2, 8.5, -6.5, 1.0)
for i = 0, 5 do -- барабанит в грудь по очереди
	local t, s = 1.2 + 0.13 * i, if i % 2 == 0 then -1 else 1
	local name = if s < 0 then "ArmL" else "ArmR"
	table.insert(feet[name], { t - 0.07, "Chest", 5 * s, 8.6, -6.8, roll = -1.0 * s } :: any)
	table.insert(feet[name], { t, "Chest", 3.1 * s, 8.2, -5.0, roll = -1.3 * s, snap = true } :: any)
	table.insert(feet[name], { t + 0.11, "Chest", 5 * s, 8.6, -6.8, roll = -1.0 * s } :: any)
end
down(feet, 2.12, 0, { snap = true }, 0.03)
down(feet, 3.05, 0)
both(feet, GRAB - 0.14, "w", 5.6, 3.6, -11.6, 0.9)
both(feet, GRAB, "w", 4.4, 2.0, -13.0, 1.0)
-- Кулаки рядом и ниже его пояса: игрок сидит сверху, лица обоих открыты.
both(feet, HUG - 0.36, "Chest", 4.3, -1.3, -9.0, 0.6, { pitch = -0.2 })
both(feet, HUG - 0.1, "Chest", 3.4, -1.25, -7.8, 0.1, { pitch = -0.3 })
both(feet, HUG, "Chest", 2.85, -1.02, -7.42, -0.2, { pitch = -0.38, hold = 5.8 - HUG })
both(feet, FREE - 0.3, "w", 4.5, 2.0, -12.6, 0.8)
both(feet, FREE - 0.1, "w", 4.8, 2.2, -13.0, 0.9)
both(feet, FREE + 0.12, "w", 5.8, 3.0, -12.4, 0.8)
table.insert(feet.ArmL, { 6.95, "s", 0, 0, 0 } :: any)
table.insert(feet.ArmL, { 7.8, "s", 0, 0, 0 } :: any)
for _, k in { { 7.1, "w", 3.6, 8.5, -11.4, pitch = -0.4 }, { PAT - 0.12, "w", 1.0, 9.2, -12.2, pitch = -0.3 }, { PAT, "w", 0.4, 5.3, -12.6, pitch = -0.2, snap = true }, { PAT + 0.12, "w", 0.4, 5.3, -12.6, pitch = -0.2 }, { PAT + 0.4, "w", 2.4, 8.6, -11.6, pitch = -0.4 } } :: { any } do
	table.insert(feet.ArmR, k)
end
both(feet, 8.2, "Head", 3.9, 10.6, -12.4, 2.3, { hold = 0.42 }, 0.05)
table.insert(feet.ArmR, { 8.85, "Head", 6.4, 9.8, -11.4, roll = -2.0 } :: any) -- выглянул одним глазом
table.insert(feet.ArmL, { 8.85, "Head", -3.9, 10.6, -12.4, roll = 2.3 } :: any)
down(feet, 9.35, 0, nil, 0.08)

local bones = Kit.chain(NAMES, 0.04, {
	{ 0, REST }, { 0.6, REST, V3(-0.05, 0, 0.08) }, { 0.9, REST, V3(-0.1, 0, 0) }, { 1.15, REAR, V3(0.15, 0, 0) }, { 1.9, REAR, V3(0.2, 0, 0) }, { 2.12, DOWN, V3(-0.15, 0, 0) }, { 2.4, DOWN, V3(0, 0.12, 0.1) }, { 2.65, DOWN, V3(0.06, -0.1, -0.08) }, { 2.95, DOWN, V3(0.05, 0, 0.18) }, { 3.2, DOWN, V3(0.1, 0, 0) }, { GRAB, DOWN, V3(0, 0, 0) },
	{ HUG, HOLD, V3(-0.12, 0, 0) }, { 5.8, HOLD, V3(-0.12, 0, 0) }, { FREE - 0.1, DOWN }, { FREE + 0.2, DOWN, V3(0.1, 0, 0) }, { 7.1, DOWN, V3(0, 0, 0.16) }, { PAT, DOWN, V3(-0.1, 0, 0) }, { PAT + 0.25, DOWN, V3(0.15, 0, 0) }, { 7.95, DOWN, V3(0.2, 0, -0.08) }, { 8.2, SORRY, V3(-0.15, 0, 0) }, { 8.7, SORRY, V3(-0.15, 0, 0) }, { 8.9, SORRY, V3(-0.05, 0.15, -0.12) }, { 9.4, REST }, { 10, REST },
})
bones.Jaw = { { 0, 0 }, { 0.95, 0 }, { 1.15, -0.5 }, { 1.95, -0.5 }, { 2.12, 0 }, { 3.0, 0 }, { 3.2, -0.3 }, { HUG, -0.12 }, { 5.95, -0.12 }, { 6.3, 0 }, { PAT + 0.05, 0 }, { PAT + 0.2, -0.3 }, { 8, -0.3 }, { 8.25, 0 }, { 10, 0 } }

local Z = -13.4
local WAY: Cuddle.Way = {
	id = "yeti_king", long = 9.7, of = OF, spot = V3(-1.5, -21, 0), quick = { { 0.95, 2.3 }, { GRAB - 0.25, HUG }, { PAT - 0.2, PAT + 0.3 } }, leave = { { 0.9, 2.2, 2.2 }, { 3.1, FREE + 0.3, FREE + 0.3 }, { 7, 9.4, 9.35 } }, warp = { { 0, 0 }, { HUG, HUG }, { 4.7, 4.95 }, { 9.45, 9.7 } },
	body = { { 0, 0, 0, 0 }, { 0.85, 0, -0.5, 0.2 }, { 1.12, 0, 0.1, 0.6 }, { 1.92, 0, 0.1, 0.6 }, { 2.12, 0, -1.1, -0.6 }, { 2.4, 0, -0.8, -1.0 }, { 3.0, 0, -0.8, -1.1 }, { 3.2, 0, -0.5, -0.5 }, { GRAB, 0, -1.0, -1.5 }, { GRAB + 0.12, 0, -1.2, -1.4 }, { HUG, 0, 0.1, 0.6 }, { 5.95, 0, 0.1, 0.6 }, { FREE - 0.1, 0, -1.1, -1.5 }, { FREE + 0.25, 0, -0.7, -0.9 }, { PAT, 0, -0.9, -1.1 }, { 7.9, 0, -0.5, -0.4 }, { 8.2, 0, -1.4, 0.4 }, { 8.9, 0, -1.4, 0.4 }, { 9.4, 0, -0.1, 0 }, { 10, 0, 0, 0 } },
	turn = { { 0, 0 }, { 0.85, -0.06 }, { 1.12, 0.42 }, { 1.92, 0.42 }, { 2.12, -0.16 }, { 2.4, -0.12 }, { 3.0, -0.12 }, { GRAB, -0.18 }, { HUG, 0.34 }, { 5.95, 0.34 }, { FREE - 0.1, -0.18 }, { 7.1, -0.08 }, { PAT, -0.14 }, { 8.2, 0.24 }, { 8.9, 0.24 }, { 9.4, 0 }, { 10, 0 } },
	bones = bones, feet = feet,
	eyes = { { 0, 0 }, { 1.0, 0 }, { 1.15, 1 }, { 1.95, 1 }, { 2.05, 0 }, { 2.95, 0 }, { HUG - 0.1, 0 }, { HUG + 0.1, 1 }, { 5.95, 1 }, { 6.1, 0 }, { PAT + 0.3, 0 }, { 8.1, 1 }, { 8.8, 1 }, { 8.86, 0 }, { 10, 0 } },
	man = {
		at = {
			{ 0, -1.5, -0.03, -21 }, { 0.8, 0, -0.06, Z }, { 1.05, 0, -0.1, Z }, { 1.25, 0, -0.45, Z - 0.3 }, { 2.05, 0, -0.45, Z - 0.3 }, { 2.13, 0, -0.45, Z - 0.3 }, { 2.3, 0, 0.9, Z - 0.3 }, { 2.48, 0, -0.35, Z - 0.3 }, { 2.7, 0, -0.06, Z }, { 3.0, 0, -0.06, Z }, { 3.2, 0, -0.3, Z }, { GRAB, 0, -0.15, Z + 0.1 }, { GRAB + 0.25, 0, 1.5, Z + 0.6 }, { HUG, 0, 3, Z + 2 }, { 5.95, 0, 3, Z + 2 }, { 6.2, 0, 2.3, Z + 0.6 }, { FREE - 0.08, 0, -0.1, Z }, { 7.3, 0, -0.1, Z }, { PAT - 0.03, 0, -0.12, Z }, { PAT + 0.05, 0, -2.35, Z, snap = true } :: any, { POP - 0.2, 0, -2.35, Z }, { POP - 0.05, 0, -2.6, Z }, { POP + 0.2, 0, 1.4, Z - 0.8 }, { POP + 0.42, 0, -0.45, Z - 1.4 }, { POP + 0.6, 0, -0.05, Z - 1.4 }, { 10, 0, -0.05, Z - 1.4 },
		},
		turn = {
			{ 0, -0.13, pi - 0.2, 0 }, { 0.8, 0.04, pi, 0 }, { 1.1, 0.12, pi, 0 }, { 1.3, -0.15, pi, 0 }, { 2.1, -0.12, pi, 0 }, { 2.3, 0.1, pi, 0 }, { 2.7, 0.04, pi, 0 }, { 3.0, 0.02, pi, 0 }, { GRAB - 0.05, -0.25, 0.1, 0 }, { HUG, 0, 0, 0 }, { FREE - 0.08, 0, 0, 0 }, { 6.8, 0, -0.4, 0.15 }, { 7.05, 0, -0.9, -0.15 }, { 7.3, 0, -1.5, 0.08 }, { PAT, 0, -1.7, 0 }, { 7.9, 0, -0.75 * pi, 0 }, { 8.3, 0, -0.85 * pi, 0 }, { POP - 0.1, -0.08, -0.85 * pi, 0 }, { POP + 0.2, 0.05, -0.9 * pi, 0 }, { 10, 0, -0.9 * pi, 0 },
		},
		chest = { { 0, -0.05 }, { 0.8, 0.08 }, { 1.25, -0.25 }, { 2.1, -0.25 }, { 2.3, 0.15 }, { 2.7, 0.05 }, { 3.2, -0.2 }, { HUG, 0.05 }, { FREE, 0 }, { 6.8, 0.1, 0, 0.1 }, { 7.05, 0.1, 0, -0.1 }, { 7.4, 0 }, { PAT + 0.1, 0.05 }, { 8.2, -0.05 }, { POP - 0.05, -0.2 }, { POP + 0.2, 0.15 }, { 10, 0.05 } },
		nod = { { 0, 0 }, { 0.8, 0.45 }, { 1.1, 0.4 }, { 1.3, -0.3 }, { 2.1, -0.3 }, { 2.35, 0.2 }, { 2.7, 0.3 }, { 3.0, 0.3 }, { 3.3, 0.1 }, { HUG, -0.25 }, { 4.6, -0.3, 0.3 }, { 5.6, -0.3, 0.25 }, { 5.95, 0.1 }, { 6.6, 0 }, { 6.8, 0.2, 0, 0.35 }, { 7.05, 0, 0, -0.35 }, { 7.3, 0.2, 0, 0.2 }, { PAT, 0.3 }, { PAT + 0.08, -0.3 }, { 8.2, 0.35 }, { POP, 0.35 }, { 10, 0.4 } },
		gaze = { { 2.2, "Head", 0, 11, -11, hold = 0.7 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.5 }, { 1.05, "r", 0.7, -0.5, -0.8 }, { 1.28, "h", 0.72, -0.05, 0, n = V3(1, 0, 0), hold = 0.78 }, { 2.3, "r", 1.3, 0.9, -0.2 }, { 2.6, "r", 0.7, -0.9, -0.6 }, { 2.8, "r", 0.5, 0.9, -0.9, hold = 0.2 }, { 3.2, "r", 1.1, 0.3, -0.7 }, { GRAB, "r", 0.7, 0.8, -1.1 }, { HUG, "r", 0.95, -1.35, -0.2 }, { 4.5, "r", 0.95, -1.35, -0.2 }, { 4.8, "r", 0.6, 1.52, -0.1 }, { 5.6, "r", 0.6, 1.52, -0.1 }, { 6.0, "r", 0.75, 1.4, -0.3, hold = 0.3 }, { FREE, "r", 1.2, 0.2, -0.4 }, { 7.3, "r", 1.1, -0.6, -0.4 }, { PAT, "r", 0.8, -1.2, 0 }, { PAT + 0.08, "r", 1.3, 0.9, 0.1 }, { 7.9, "r", 1.35, -0.55, -0.6 }, { 8.3, "r", 0.9, 1.0, -0.5 }, { 8.7, "r", 0.9, 1.0, -0.5 }, { POP - 0.05, "r", 1.1, -1.0, -0.3 }, { POP + 0.2, "r", 0.8, 1.4, -0.2 }, { 10, "r", 0.7, 1.3, -0.4 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.5 }, { 1.05, "l", 0.7, -0.6, -0.7 }, { 1.28, "h", -0.72, -0.05, 0, n = V3(-1, 0, 0), hold = 0.78 }, { 2.3, "l", 1.3, 0.8, -0.2 }, { 2.6, "l", 0.7, -1.1, -0.4 }, { 3.0, "l", 0.7, -1.1, -0.4 }, { 3.2, "l", 1.1, 0.2, -0.7 }, { GRAB, "l", 0.7, 0.7, -1.1 }, { HUG, "l", 0.95, -1.35, -0.2 }, { 5.6, "l", 0.95, -1.35, -0.2 }, { 5.95, "l", 0.75, 1.4, -0.3, hold = 0.35 }, { FREE, "l", 1.2, 0.1, -0.4 }, { 7.3, "l", 1.1, -0.5, -0.4 }, { PAT, "l", 0.8, -1.2, 0 }, { PAT + 0.08, "l", 1.3, 1.0, 0.1 }, { 7.9, "l", 1.35, -0.55, -0.6 }, { 8.7, "l", 1.35, -0.55, -0.6 }, { POP - 0.05, "l", 1.1, -1.0, -0.3 }, { POP + 0.2, "l", 0.8, 1.4, -0.2 }, { 10, "l", 0.7, 1.3, -0.4 },
		},
		air = { { 2.14, 2.5, 0.3 }, { GRAB + 0.05, FREE - 0.06, 0.1 }, { PAT - 0.06, POP + 0.44, 0 } },
	},
	cam = {
		{ 0, -20.37, 8, -15.88, -0.4, 7.74, -6.31, 61.33 }, { 1.0, -17.39, 9.77, -11.54, 1.54, 7.96, -7.46, 62 }, { 2.05, -19.96, 5.29, -8.53, 1.52, 7.46, -7.27, 62 }, { 2.7, -15.77, 6.25, -12.51, -1.16, 6.09, -7.48, 51.13 }, { GRAB, -12.03, 6.54, -17.64, -1.78, 5.42, -8.74, 61.64 }, { HUG - 0.1, -9.06, 7.12, -20.92, -0.59, 7.57, -7.86, 57.01 }, { 4.6, -8.73, 9.57, -21.46, -0.36, 9.3, -7.63, 54.13 }, { 5.6, -5.73, 12.33, -21.33, -0.04, 9.64, -6.95, 53.25 }, { FREE + 0.1, -10.22, 10.54, -22.71, -0.78, 6.81, -10.54, 62 }, { PAT, -12.83, 6.21, -20.66, 0.17, 5.81, -12.16, 55.23 }, { 8.4, -10.91, 8.14, -21.5, 0.39, 6.38, -11.01, 58.18 }, { 9.05, -10.9, 8.7, -20.81, 0.64, 6.43, -12.57, 62 }, { 9.7, -13, 5, -21, 0, 5.2, -11.6, 57 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		local beat = hill(t, 1.15, 1.2, 1.9, 2.0)
		v.add("Head", 0.05 * beat * sin(t * 48), 0.1 * beat * sin(t * 24), 0)
		v.body += V3(0.15 * beat * sin(t * 24), 0, 0)
		v.man.at += V3(0.05 * beat * sin(t * 50), 0, 0)
		-- Принюхивается.
		v.add("Head", 0.05 * hill(t, 2.3, 2.4, 2.9, 3) * sin(t * 18), 0, 0)
		v.hands.R = V3(0.3 * hill(t, 2.78, 2.82, 3.0, 3.06) * sin(t * 26) + 0.35 * hill(t, 4.7, 4.9, 5.5, 5.7) * sin(t * 15), 0, 0)
		-- Качает: весь ходит из стороны в сторону, трётся щекой, на каждом качке жмёт.
		local rock = hill(t, HUG - 0.1, HUG + 0.3, 5.7, 6)
		local w = (t - HUG) * 5.6
		v.turn += V3(0, 0.1 * rock * sin(w), 0.13 * rock * sin(w))
		v.body += V3(0.7 * rock * sin(w), 0.15 * rock * abs(sin(w)), 0)
		v.add("Head", -0.05 * rock, 0.1 * rock * sin(w - 0.6), 0.2 * rock * sin(w - 0.6))
		v.man.turn += V3(0.1 * rock * sin(w * 2), 0.15 * rock * sin(w - 0.8), 0.13 * rock * sin(w - 0.8))
		v.man.nod += V3(0.12 * rock * sin(w * 2 + 1), 0, 0.3 * rock * sin(w - 1.4))
		local kick = hill(t, GRAB + 0.1, GRAB + 0.3, FREE - 0.3, FREE - 0.1)
		if kick > 0 then
			local a, side = sin(t * 13), sin(w - 1.2)
			local sit = hill(t, HUG - 0.25, HUG, 5.75, 5.95) -- сидит на кулаках, ноги вперёд, пятки стучат
			v.hang = { k = kick, L = V3(-0.55 - 0.3 * rock * side, -2.1, -0.3 + 0.55 * a):Lerp(V3(-0.5, -0.35 + 0.35 * a, -2.05), sit), R = V3(0.55 - 0.3 * rock * side, -2.1, -0.3 - 0.55 * a):Lerp(V3(0.5, -0.35 - 0.35 * a, -2.05), sit) }
		end
		-- Застрял в снегу: барахтается, хохочет и машет.
		local stuck = hill(t, PAT + 0.15, PAT + 0.3, POP - 0.2, POP - 0.05)
		v.man.turn += V3(0, 0, 0.09 * stuck * sin(t * 11))
		v.man.at += V3(0, 0.06 * stuck * abs(sin(t * 11)), 0)
		v.hands.R += V3(0.35 * hill(t, 8.25, 8.35, 8.65, 8.8) * sin(t * 17), 0, 0)
		v.body += V3(0, 0.05 * hill(t, 8.2, 8.3, 8.7, 8.85) * sin(t * 30), 0) -- закрыл лицо и трясётся от стыда
	end,
	after = function(c: Cuddle.Scene, v: any, t: number)
		local w = hill(t, GRAB + 0.1, HUG, 5.8, FREE - 0.1)
		if w > 0 then
			v.man.at = v.man.at:Lerp(c.base:PointToObjectSpace(Cuddle.on(c, "Chest", V3(0, -1.5, -7.9))), w)
		end
	end,
	cues = {
		{ 0.95, function() Sound.voice("yeti_king", "puff", nil, 0.5) end }, { 1.15, function() Sound.voice("yeti_king", "big", nil, 0.6) end }, { 2.12, function(c: Cuddle.Scene) Fx.shake(0.8) Kit.snow(c, -6.7, -5.5, 14, 2, 16) Kit.snow(c, 6.7, -5.5, 14, 2, 16) Sound.play("smash", 0.7, 0.5) end }, { 2.4, function() Sound.voice("yeti_king", "puff", nil, 0.35) end },
		{ 3.05, function() Sound.play("near", 1.4, 0.3) end }, { GRAB, function(c: Cuddle.Scene) Kit.snow(c, 0, Z, 12, 1.4, 12) Sound.play("caught", 1, 0.45) end }, { HUG + 0.1, function() Sound.voice("yeti_king", "soft", nil, 0.5) end }, { HUG + 0.4, function() Sound.play("boing", 1.5, 0.3) end }, { HUG + 1.0, function() Sound.play("boing", 1.7, 0.3) end },
		{ FREE - 0.05, function(c: Cuddle.Scene) Kit.snow(c, 0, Z, 6, 1, 8) Sound.play("land", 1.4, 0.3) end }, { PAT, function(c: Cuddle.Scene) Fx.shake(0.5) Kit.snow(c, 0, Z, 26, 2, 16) Sound.play("snow_hit", 0.8, 0.6) end }, { PAT + 0.2, function() Sound.play("oops", 0.8, 0.5) end },
		{ POP, function(c: Cuddle.Scene) Kit.snow(c, 0, Z, 18, 1.6, 16) Sound.play("snow_out", 1.1, 0.5) end }, { POP + 0.42, function() Sound.play("land", 1.3, 0.3) end },
	},
}
for i = 0, 5 do
	table.insert(WAY.cues, { 1.2 + 0.13 * i, function() Fx.shake(0.3) Sound.play("bo_hit", 0.8 + 0.06 * (i % 2), 0.4) end })
end
table.sort(WAY.cues, function(a: any, b: any) return a[1] < b[1] end)
local kit: any = WAY
kit.kit = { NAMES = NAMES, REST = REST, REAR = REAR, DOWN = DOWN, limbs = limbs, both = both, down = down }
return WAY
