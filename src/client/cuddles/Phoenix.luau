--!strict
-- Феникс. Великий артист: погладили, он закатил глаза, крыло ко лбу и рассыпался пеплом.
-- Главный миг: гость потыкал пепел пальцем, а оттуда взлетел огонь с крыльями на весь двор. Доволен, подставил щёки: «Ещё раз?»
local Debris = game:GetService("Debris")
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, abs, max = math.sin, math.cos, math.pi, math.abs, math.max
local hill, ease = Cuddle.hill, Cuddle.ease

local TAIL = { V3(0, 2.4, 3), 3.5, 0.3, 20, 0.45 }
local OF: Cuddle.Species = {
	soft = {
		Tail2 = TAIL, TailAL2 = TAIL, TailAR2 = TAIL, TailBL2 = TAIL, TailBR2 = TAIL, TailCL2 = TAIL, TailCR2 = TAIL,
	},
	legs = { "LegBL", "LegBR" }, toe = 1.0, paw = 0.5, hull = {},
	poles = { LegBL = V3(-0.1, 0, -1), LegBR = V3(0.1, 0, -1) },
	spine = { "Chest", "Neck", "Neck2", "Head" },
}
local NAMES = { "Chest", "Neck", "Neck2", "Head" }
local PROUD, FACE, SWOON, LIMP, TUCK = { 0.05, 0.1, 0.05, 0 }, { -0.3, -0.75, -0.5, 0.95 }, { 0.25, 0.35, 0.2, 0.35 }, { -0.1, -0.3, -0.2, -0.5 }, { -0.2, -0.3, -0.2, -0.3 }
local FIRE, GOLD, ASH = Color3.fromHex("FF7A2E"), Color3.fromHex("FFD95E"), Color3.fromHex("6E6A78")
-- Крылья: плечо, локоть, кисть. Числа левого, правое зеркально.
local REST = { V3(0, 0, 0.1), V3(0, 0.1, 0.15), V3(0, 0.1, 0.2) }
local FOLD = { V3(0, 0, 0.5), V3(0, 0.6, 0.7), V3(0, 0.5, 1.0) }
local BROW = { V3(0.07, 0.28, 0.59), V3(-1.0, -0.06, -0.14), V3(-1.5, -0.71, -1.46) } -- ко лбу
local DROOP = { V3(0, 0.1, 0.9), V3(0, 0.2, 0.7), V3(0, 0.1, 0.5) }
local GLORY = { V3(0, -0.35, 0.15), V3(0, -0.3, 0.1), V3(0, -0.2, 0) }
local BOOM = { V3(0, 0.1, -0.3), V3(0, 0, -0.2), V3(0, 0, -0.15) }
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
-- Хвост веером: 1 раскрыт, минус опущен.
local function fan(v: any, k: number, t: number)
	for i, name in { "A", "B", "C" } do
		local w = 0.05 * sin(t * 1.7 - 0.4 * i)
		v.add(`Tail{name}L1`, -0.12 * k + w, 0.12 * k, 0)
		v.add(`Tail{name}R1`, -0.12 * k + w, -0.12 * k, 0)
	end
	v.add("Tail", -0.15 * k + 0.04 * sin(t * 1.7), 0, 0)
end
local function stay(): { [string]: { any } }
	return { LegBL = { { 0, "s", 0, 0, 0 } }, LegBR = { { 0, "s", 0, 0, 0 } } }
end
local function fire(c: Cuddle.Scene, x: number, y: number, z: number, count: number, speed: number, size: number?)
	Fx.burst(c.base * CF(x, y, z), count, { color = GOLD, color2 = FIRE, size = size or 0.9, life = 0.8, speed = speed, gravity = -4, spread = 70, glow = 1 })
end
local function embers(c: Cuddle.Scene, bone: string, at: Vector3, count: number)
	Fx.burst(CF(Cuddle.on(c, bone, at)), count, { color = GOLD, color2 = FIRE, size = 0.5, life = 1, speed = 4, gravity = -2, spread = 180, glow = 1 })
end

local GONE, BIRTH, SUNK = 4.0, 6.7, -15.5
local Z, SEAT = -8.5, -12.6
local feet = stay()
for name, keys in feet do
	local s = if name == "LegBL" then -1 else 1
	for _, k in { { 3.2, "s", 0, 0, 0 }, { 3.32, "s", 0, 0.5 * s, 0, lift = 0.7 }, { GONE - 0.22, "s", 0, 0.5 * s, 0 }, { GONE - 0.05, "Body", 0.8 * s, 1.2, 0.2 }, { BIRTH + 0.2, "Body", 0.8 * s, 0.6, 0.6, pitch = -0.6 }, { BIRTH + 0.45, "Body", 0.8 * s, 0.4, 0, pitch = -0.3 }, { BIRTH + 0.72, "s", 0, 0, 0 } } do
		table.insert(keys, k)
	end
end

local WAY: Cuddle.Way = {
	id = "phoenix", long = 10.3, of = OF, spot = V3(0.5, -15, 0), quick = { { GONE - 0.5, GONE + 0.1 }, { BIRTH - 0.25, BIRTH + 0.8 } }, leave = { { 0.9, 2.45, 7.9, 8.6 }, { 2.45, GONE - 0.1, nil :: any, 8.6 }, { GONE - 0.1, BIRTH, BIRTH - 0.05, 8.6 }, { 7.7, 10.3, nil :: any, 10.3 } }, show = { 8.6, 11 },
	feet = feet :: any,
	body = {
		{ 0, 0, 0, 0 }, { 1.2, 0, -0.1, -0.2 }, { 2.4, 0, -0.15, -0.2 }, { 2.75, 0, 0.1, 0.4 }, { 3.1, 0.3, 0, 0.5 }, { 3.4, -0.4, 0, 0.7 }, { GONE - 0.3, 0.2, 0, 0.9 }, { GONE - 0.15, 0, -1.9, 0.6 }, { GONE + 0.05, 0, -5.4, 0.4 }, { GONE + 0.2, 0, SUNK, 0.2 }, { BIRTH, 0, SUNK, 0 }, { BIRTH + 0.28, 0, 2.6, 0 }, { BIRTH + 0.48, 0, 2.9, 0 }, { BIRTH + 0.74, 0, -0.7, 0 }, { BIRTH + 1, 0, 0.1, 0 },
		{ 8.4, 0, 0, 0 }, { 8.9, 0, -0.15, -1.4 }, { 12, 0, -0.15, -1.4 },
	},
	turn = { { 0, 0 }, { 1.2, -0.06 }, { 2.4, -0.06 }, { 2.75, 0.12 }, { 3.1, 0.1, 0, 0.08 }, { 3.4, 0.14, 0, -0.1 }, { GONE - 0.3, 0.16, 0, 0.05 }, { GONE, 0 }, { BIRTH, 0 }, { BIRTH + 0.3, 0.2 }, { BIRTH + 0.5, 0.1 }, { BIRTH + 0.75, -0.08 }, { 7.8, 0.06 }, { 8.4, 0.03 }, { 8.9, -0.08 }, { 12, -0.08 } },
	bones = Kit.chain(NAMES, 0.04, {
		{ 0, PROUD }, { 0.5, PROUD, V3(0.15, 0, 0) }, { 0.95, PROUD, V3(-0.3, 0, 0.2) }, { 1.3, FACE }, { 1.65, FACE, V3(0, 0, 0.3) }, { 1.95, FACE, V3(0, 0, -0.3) }, { 2.25, FACE, V3(0.05, 0, 0.3) }, { 2.42, FACE, V3(0.1, 0, 0) }, { 2.8, SWOON }, { 3.1, SWOON, V3(0.1, 0, 0.35) }, { 3.4, SWOON, V3(0.1, 0, -0.35) }, { GONE - 0.32, SWOON, V3(0.15, 0, 0.2) }, { GONE - 0.1, LIMP },
		{ GONE + 0.2, TUCK }, { BIRTH, TUCK }, { BIRTH + 0.25, { 0.2, 0.3, 0.25, 0.35 } }, { BIRTH + 0.75, { 0, 0.1, 0.1, 0.1 } }, { 7.75, { 0.12, 0.2, 0.15, 0.15 }, V3(0, 0, 0.1) }, { 8.35, { 0.1, 0.15, 0.1, 0 }, V3(0, 0.35, 0) }, { 8.9, FACE, V3(0, 0, 0.1) }, { 9.3, FACE, V3(0.04, 0, -0.3) }, { 9.7, FACE, V3(0, 0, 0.3) }, { 10.1, FACE, V3(0.04, 0, -0.25) }, { 12, FACE },
	}),
	eyes = { { 0, 0 }, { 1.35, 0 }, { 1.6, 0.9 }, { 2.3, 0.9 }, { 2.45, 0 }, { 2.75, 0 }, { 2.95, 0.7 }, { GONE - 0.35, 0.7 }, { GONE - 0.2, 1 }, { BIRTH, 1 }, { BIRTH + 0.15, 0 }, { 8.9, 0 }, { 9.15, 1 }, { 12, 1 } },
	man = {
		at = {
			{ 0, 0.5, -0.03, -15 }, { 0.95, 0, -0.06, Z }, { 2.4, 0, -0.06, Z }, { 2.9, 0, -0.03, Z - 0.5 }, { 3.4, 0.3, -0.06, Z }, { GONE - 0.15, 0, -0.1, Z + 0.3 }, { GONE + 0.1, 0, 0, Z - 0.7 }, { 4.6, 0, 0, Z - 0.6 }, { 5.0, 0, -0.03, -6.4 }, { 5.3, 0, -0.4, -5.0 }, { 5.8, 0, -0.45, -4.9 }, { 6.1, 0, -0.55, -4.75 }, { 6.35, 0, -0.55, -4.75 }, { BIRTH - 0.12, 0, -0.1, -6.6 }, { BIRTH + 0.12, 0, 0.9, -9.4 },
			{ BIRTH + 0.36, 0, -1.6, SEAT + 0.6, snap = true } :: any, { BIRTH + 0.7, 0, -1.6, SEAT }, { 8.2, 0, -1.6, SEAT }, { 8.7, 0, -1.6, -9.7 }, { 12, 0, -1.6, -9.7 },
		},
		turn = {
			{ 0, -0.13, pi, 0 }, { 0.95, 0, pi - 0.2, 0 }, { 1.3, 0, pi - 0.6, 0 }, { 2.4, 0, pi - 0.6, 0 }, { 2.9, 0.1, pi - 0.5, 0 }, { 3.5, 0, pi - 0.4, 0 }, { GONE - 0.15, -0.15, pi, 0 }, { GONE + 0.1, 0.18, pi, 0 }, { 4.3, 0.05, pi - 0.2, 0 }, { 4.6, 0, pi - 1.1, 0 }, { 4.95, -0.05, pi, 0 }, { 5.3, -0.3, pi - 0.25, 0 }, { 5.8, -0.35, pi - 0.25, 0 }, { 6.1, -0.6, pi - 0.3, 0 }, { 6.35, -0.6, pi - 0.3, 0 }, { BIRTH - 0.1, 0.1, pi, 0 }, { BIRTH + 0.12, 0.6, pi, 0 }, { BIRTH + 0.38, 0.35, pi, 0 }, { BIRTH + 0.75, 0.12, pi - 1.0, 0 }, { 8.2, 0.1, pi - 1.0, 0 }, { 8.8, 0.05, pi - 0.75, 0 }, { 12, 0.05, pi - 0.75, 0 },
		},
		chest = { { 0, -0.05 }, { 0.95, 0.05 }, { 2.4, 0.05 }, { 2.9, 0.15 }, { 3.5, 0.1 }, { GONE, -0.15 }, { 4.2, 0.15 }, { 4.6, 0.05 }, { 5.3, -0.25 }, { 5.8, -0.25 }, { 6.1, -0.35 }, { 6.35, -0.35 }, { BIRTH, 0 }, { BIRTH + 0.15, -0.3 }, { BIRTH + 0.75, 0.05 }, { 12, 0.02 } },
		nod = { { 0, 0.2 }, { 1.0, 0.1 }, { 2.4, 0.1 }, { 2.9, 0.4 }, { 3.5, 0.35 }, { GONE, -0.1 }, { 4.2, -0.45 }, { 4.45, -0.35 }, { 4.7, 0, 0.3 }, { 4.95, 0, -0.3 }, { 5.3, -0.25 }, { 6.1, -0.2 }, { 6.35, -0.2, 0, 0.25 }, { BIRTH, 0.2 }, { BIRTH + 0.75, 0.45 }, { 8.2, 0.4 }, { 8.9, 0.05, 0, 0.12 }, { 9.5, 0.05, 0, -0.12 }, { 12, 0.05, 0, 0.1 } },
		gaze = { { 0, "Head", 0, 9.5, -3, hold = 1.1 }, { 1.45, "w", -9, 6, -11, hold = 0.9 }, { 2.7, "Head", 0, 9.5, -3, hold = 0.9 }, { 4.05, "w", 0, 1, -1, hold = 0.35 }, { 4.6, "w", -12, 5, -14, hold = 0.35 }, { 5.2, "w", 0, 1.5, -1.5, hold = 1.3 }, { BIRTH + 0.5, "w", -5, 9, -4, hold = 1.2 }, { 8.9, "w", -10, 5, -15, hold = 3 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.7 }, { 1.3, "r", 0.75, -1.3, 0.05, hold = 1.1 }, { 2.75, "r", 0.6, -0.4, -0.9 }, { 3.1, "r", 0.9, -0.1, -0.9 }, { 3.5, "r", 0.6, 0, -1.3 }, { GONE - 0.12, "r", 0.3, 0, -1.55 }, { 4.2, "r", 0.35, 0.1, -1.4 },
			{ 4.5, "h", 0.55, 0.35, -0.45, n = V3(0.5, 0.6, -0.4), hold = 0.35 }, { 5.15, "r", 0.3, -0.8, -1.2 }, { 5.35, "r", 0.1, -0.75, -1.5 }, { 5.45, "r", 0.1, -0.45, -1.25 }, { 5.55, "r", 0.1, -0.75, -1.5 }, { 5.68, "r", 0.2, -0.5, -1.2 }, { 6.0, "r", 0.5, -1.1, -0.9, hold = 0.35 }, { BIRTH, "r", 1.1, 0.3, -0.8 }, { BIRTH + 0.2, "r", 1.2, 0.8, -0.4 }, { BIRTH + 0.42, "r", 0.75, -1.05, 0.5, hold = 0.9 }, { 12, "r", 0.75, -1.05, 0.5 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.7 }, { 1.28, "Head", 0.6, 9.7, -3.35, n = V3(0.8, -0.2, -0.5), up = 0.05 }, { 1.55, "Head", 0.6, 10.0, -3.25, n = V3(0.8, -0.2, -0.5), up = 0.05 }, { 1.85, "Head", 0.6, 9.65, -3.35, n = V3(0.8, -0.2, -0.5), up = 0.05 }, { 2.1, "Head", 0.6, 10.0, -3.25, n = V3(0.8, -0.2, -0.5), up = 0.05 }, { 2.35, "Head", 0.6, 9.7, -3.35, n = V3(0.8, -0.2, -0.5), up = 0.05 }, { 2.75, "l", 0.6, -0.5, -0.8 }, { 3.1, "l", 0.9, 0, -0.9 }, { 3.5, "l", 0.6, 0, -1.3 }, { GONE - 0.12, "l", 0.3, 0, -1.55 }, { 4.2, "l", 0.35, 0, -1.4 },
			{ 4.55, "h", -0.55, 0.3, -0.45, n = V3(-0.5, 0.6, -0.4), hold = 0.3 }, { 5.2, "l", 0.4, -1.5, -0.5 }, { 6.0, "l", 0.5, -1.1, -0.9, hold = 0.35 }, { BIRTH, "l", 1.1, 0.4, -0.8 }, { BIRTH + 0.2, "l", 1.2, 0.9, -0.4 }, { BIRTH + 0.42, "l", 0.75, -1.05, 0.5, hold = 0.9 }, { 8.35, "l", 0.75, -1.05, 0.5 }, { 8.95, "Head", 0.6, 9.65, -3.35, n = V3(0.8, -0.2, -0.5), up = 0.05 }, { 9.3, "Head", 0.6, 10.0, -3.25, n = V3(0.8, -0.2, -0.5), up = 0.05 }, { 9.65, "Head", 0.6, 9.65, -3.35, n = V3(0.8, -0.2, -0.5), up = 0.05 }, { 10.0, "Head", 0.6, 10.0, -3.25, n = V3(0.8, -0.2, -0.5), up = 0.05 }, { 12, "Head", 0.6, 9.7, -3.35, n = V3(0.8, -0.2, -0.5), up = 0.05 },
		},
		seat = { { BIRTH + 0.12, 0 }, { BIRTH + 0.36, -1 }, { 14, -1 } }, air = { { BIRTH - 0.06, BIRTH + 0.36, 0.2 } },
	},
	cam = {
		{ 0, -15, 6, -19, 0, 6.5, -4, 56 }, { 1.0, -12.4, 5.6, -15.4, 0, 6, -5.2, 54 }, { 1.65, -12.01, 4.85, -14.76, -0.04, 5.38, -4.86, 53.62 }, { 2.3, -13.96, 4.53, -10.54, -1.24, 6.22, -5.63, 55.66 }, { 2.7, -14.49, 7.74, -8.97, -0.01, 7.17, -5.14, 60.52 }, { GONE - 0.3, -12.78, 8.64, -7.07, -2.02, 6.01, -3.05, 58.61 }, { GONE + 0.25, -13.3, 8.82, -9.93, -1.38, 3.19, -3.45, 58.61 }, { 4.9, -11.09, 8.52, -6.3, -2.2, 1.33, -3.77, 54.32 }, { 5.62, -8.91, 7.85, -8.14, -1.48, 2, -3.13, 49.78 }, { 6.35, -8.91, 3.85, -10.75, -0.29, 3.11, -4.35, 45.46 }, { BIRTH + 0.12, -11.99, 3.27, -12.32, 1.4, 5.77, -4, 58.35 }, { 7.6, -13.54, 6.06, -16.87, 2.05, 6.69, -4.51, 62 }, { 8.3, -14.86, 5.89, -16.43, -0.2, 5.6, -6.71, 53.79 }, { 9, -10.4, 4.6, -16.4, 0, 5, -7.4, 53 }, { 9.65, -10.02, 4.48, -16.27, 0, 4.94, -7.46, 51.86 }, { 10.3, -9.8, 4.4, -16.2, 0, 4.9, -7.5, 52 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local up = hill(t, -1, 0, GONE - 0.4, GONE - 0.1) + hill(t, BIRTH, BIRTH + 0.3, 20, 21)
		fan(v, 1.1 * up + 1.6 * hill(t, BIRTH + 0.1, BIRTH + 0.4, 8, 8.6) - 1.4 * (1 - up), t)
		v.body += V3(0, 0.05 * sin(t * 2.2) * up, 0)
		-- Щекотно: переступает с ноги на ногу всем телом.
		local joy = hill(t, 1.35, 1.6, 2.3, 2.5) + hill(t, 8.95, 9.2, 12, 13)
		v.body += V3(0.16 * joy * sin(t * 9), 0.05 * joy * abs(sin(t * 9)), 0)
		v.turn += V3(0, 0, 0.035 * joy * sin(t * 9))
		v.add("Jaw", -0.3 * hill(t, 2.6, 2.8, 3.0, 3.2) - 0.35 * hill(t, 3.25, 3.4, GONE - 0.2, GONE) - 0.5 * hill(t, BIRTH + 0.05, BIRTH + 0.2, 7.7, 8.0) - 0.15 * joy * (0.5 + 0.5 * sin(t * 12)), 0, 0)
		-- Горит: крылья дышат огнём и мелко дрожат.
		local show = hill(t, BIRTH + 0.3, BIRTH + 0.5, 7.9, 8.3)
		for i = 1, 3 do
			local w = show * 0.1 * sin(t * 7 - 0.6 * i)
			v.add(`WingL{i}`, 0, 0, w)
			v.add(`WingR{i}`, 0, 0, -w)
		end
		-- Жар перед сгоранием: перья дрожат всё мельче и чаще, искры сыплются всё гуще, с кончиков тянет дымом.
		local fever = ease((t - 2.55) / (GONE - 2.7)) * (1 - ease((t - GONE) / 0.2))
		if t > 2.55 and fever > 0 then
			local buzz = sin(t * (26 + 14 * fever))
			v.body += V3(0.06 * fever * buzz, 0.12 * fever * abs(sin(t * 9)), 0)
			v.add("Neck", 0.05 * fever * sin(t * 31), 0.05 * fever * buzz, 0)
			for i = 1, 3 do
				v.add(`WingL{i}`, 0.05 * fever * sin(t * 33 - i), 0, 0.1 * fever * sin(t * 29 - 0.9 * i))
				v.add(`WingR{i}`, 0.05 * fever * sin(t * 35 - i), 0, -0.1 * fever * sin(t * 30 - 0.9 * i))
			end
			if (c.mark.heat or 0) < t then
				c.mark.heat = t + 0.16 - 0.11 * fever
				local s = if (t * 13) % 2 < 1 then -1 else 1
				local tip = Cuddle.on(c, if s < 0 then "WingL3" else "WingR3", V3(5.2 * s, 9.6, -0.4))
				Fx.burst(CF(tip), 2, { color = FIRE, color2 = GOLD, size = 0.7 + 0.9 * fever, life = 0.6, speed = 4 + 6 * fever, gravity = -8, spread = 60, glow = 1 })
				Fx.burst(c.base * CF(1.2 * s, 5.5 + 3 * fever, -0.8), 1 + math.floor(2.5 * fever), { color = GOLD, color2 = FIRE, size = 0.9 + 1.1 * fever, life = 0.7, speed = 5 + 7 * fever, gravity = -9, spread = 80, glow = 1 })
				if fever > 0.35 then
					Fx.burst(c.base * CF(-1 * s, 8, 0), 1, { color = Color3.fromHex("8A8494"), size = 1.1, life = 0.9, speed = 3, smoke = true, gravity = -5, spread = 40 })
				end
			end
		end
		-- Языки пламени встают кольцом вокруг птицы и накрывают её.
		local blaze = ease((t - 2.95) / (GONE - 3.05)) * (1 - ease((t - GONE - 0.02) / 0.25))
		local ring = c.mark.ring
		if not ring and blaze > 0.02 and t < GONE then
			ring = {}
			for i = 1, 20 do -- язык пламени: два клина спина к спине
				local part = Make.wedge(Vector3.one * 0.05, c.base, if i % 4 < 2 then GOLD else FIRE, Rig.root)
				part.Material, part.CastShadow = Enum.Material.Neon, false
				ring[i] = part
				Debris:AddItem(part, 3)
			end
			c.mark.ring = ring
		end
		if ring and ring[1].Parent then
			for i, part in ring do
				local n, low = (i + 1) // 2, i % 4 < 2
				local a = n * 2 * pi / 10 + t * 1.2
				local lick = 0.7 + 0.3 * sin(t * (17 + n % 3) + n * 2.1)
				local high, wide = max(0.05, (if low then 4.6 else 7.4) * blaze * lick), max(0.05, (if low then 1.2 else 1.75) * blaze ^ 0.5 * (1.25 - 0.4 * lick))
				local out = if low then 3.3 else 2.8
				part.Size = V3(0.5, high, wide)
				local foot = c.base * CF(out * sin(a), if blaze > 0.02 then -0.3 else -6, out * 0.85 * cos(a) - 0.3) * CFrame.fromEulerAnglesYXZ(0.2 * sin(t * 13 + n), a - pi / 2, 0.14 + 0.1 * cos(t * 11 + n))
				part.CFrame = foot * CF(0, high / 2, 0) * (if i % 2 == 0 then CF(0, 0, wide / 2) * CFrame.Angles(0, pi, 0) else CF(0, 0, -wide / 2))
			end
		end
		-- Пепел: горка, от пальца вздрагивает и разгорается изнутри.
		local ash = ease((t - GONE + 0.12) / 0.34) * (1 - ease((t - BIRTH - 0.05) / 0.08))
		local kick = hill(t, 5.34, 5.38, 5.42, 5.52) + 1.4 * hill(t, 5.55, 5.6, 5.66, 5.8) + (0.5 + 0.5 * sin(t * 40)) * hill(t, 6.0, 6.4, BIRTH, BIRTH + 0.1)
		local pile = c.mark.ash
		if not pile and ash > 0.01 then
			pile = {}
			for i = 1, 4 do
				pile[i] = Make.part(Vector3.one * 0.05, c.base * CF(0, 0, -1), if i == 4 then GOLD else ASH, Rig.root, if i == 4 then Enum.Material.Neon else nil, Enum.PartType.Ball)
				Debris:AddItem(pile[i], 14)
			end
			c.mark.ash = pile
		end
		if pile then
			local hot = 0.25 + 0.75 * hill(t, 5.3, 6.4, BIRTH, BIRTH + 0.1)
			for i, k in { { 0, 0.3, -0.6, 4.4 }, { -1.5, 0.1, -1.1, 2.7 }, { 1.6, 0.15, -0.1, 2.9 }, { 0.1, 0.9 + 0.75 * hot, -0.9, 3.2 } } do
				pile[i].Size = Vector3.one * max(0.05, k[4] * ash * (1 + 0.09 * kick * (if i % 3 == 0 then -1 else 1)))
				pile[i].CFrame = c.base * CF(k[1], if ash > 0.01 then k[2] + 0.18 * kick else -4, k[3])
			end
		end
		-- Озноб удивления: руки ходят ходуном над пеплом.
		local shiver = hill(t, 4.05, 4.15, 4.35, 4.5)
		v.man.at += V3(0.03 * shiver * sin(t * 45), 0, 0)
		v.man.chest += V3(0.06 * hill(t, 8.95, 9.2, 12, 13) * sin(t * 11), 0, 0)
	end,
	cues = {
		{ 0.5, function(c: Cuddle.Scene) embers(c, "Head", V3(0, 12, -1), 8) end }, { 1.3, function() Sound.voice("phoenix", "soft", nil, 0.3) end }, { 1.9, function(c: Cuddle.Scene) embers(c, "Head", V3(0, 11, -2), 8) end }, { 2.75, function() Sound.voice("phoenix", "big", nil, 0.35) end },
		{ GONE - 0.08, function(c: Cuddle.Scene) fire(c, 0, 3, -0.6, 36, 13, 1.3) Fx.burst(c.base * CF(0, 1.5, -0.6), 26, { color = ASH, color2 = Color3.fromHex("A7A3B2"), size = 2, life = 1.1, speed = 9, smoke = true, gravity = 3, spread = 80 }) Sound.play("steam", 0.8, 0.5) end },
		{ 4.12, function() Sound.play("oops", 0.9, 0.4) end }, { 5.36, function(c: Cuddle.Scene) fire(c, 0, 2, -1.6, 5, 5, 0.5) Sound.play("coin", 0.8, 0.25) end }, { 5.57, function(c: Cuddle.Scene) fire(c, 0, 2, -1.6, 9, 7, 0.6) Sound.play("coin", 1, 0.3) end }, { 6.05, function() Sound.voice("phoenix", "call", nil, 0.4) end }, { 6.3, function(c: Cuddle.Scene) fire(c, 0, 1.6, -0.6, 12, 8, 0.7) Fx.shake(0.15) end },
		{ BIRTH, function(c: Cuddle.Scene) fire(c, 0, 1, -0.4, 60, 26, 1.7) Kit.snow(c, 0, -0.5, 26, 2.2, 20) Fx.burst(c.base * CF(0, 1, -0.6), 20, { color = ASH, color2 = FIRE, size = 1.8, life = 1, speed = 18, smoke = true, gravity = 8, spread = 80 }) Fx.shake(0.7) Sound.play("fire", 0.8, 0.7) end }, { BIRTH + 0.2, function() Sound.voice("phoenix", "big", nil, 0.5) end },
		{ BIRTH + 0.36, function(c: Cuddle.Scene) Kit.snow(c, 0, SEAT + 0.4, 16, 1.7, 13) Sound.play("snow_hit", 1.1, 0.45) for x = -9, 9, 6 do fire(c, x, 11, 0, 7, 6, 0.8) end end }, { BIRTH + 0.74, function(c: Cuddle.Scene) Kit.snow(c, 0, -0.4, 14, 1.8, 14) Fx.shake(0.3) Sound.play("land", 0.8, 0.5) end },
		{ 8.95, function() Sound.voice("phoenix", "soft", nil, 0.35) end }, { 9.3, function(c: Cuddle.Scene) embers(c, "Head", V3(0, 11, -2), 10) end },
	},
}
local bones: any = WAY.bones
wing(bones, "L", { { 0, REST }, { 1.0, REST }, { 1.3, FOLD }, { 2.4, FOLD }, { 2.8, BROW }, { 3.02, BROW }, { 3.25, FOLD }, { 3.4, FOLD }, { GONE - 0.36, GLORY }, { GONE - 0.2, GLORY }, { GONE - 0.05, DROOP }, { GONE + 0.2, FOLD }, { BIRTH, FOLD }, { BIRTH + 0.22, BOOM, snap = true }, { BIRTH + 0.45, GLORY }, { 7.9, GLORY }, { 8.5, FOLD }, { 12, FOLD } })
wing(bones, "R", { { 0, REST }, { 1.0, REST }, { 1.3, FOLD }, { 2.4, FOLD }, { 2.8, DROOP }, { 3.02, DROOP }, { 3.2, FOLD }, { 3.4, FOLD }, { GONE - 0.36, GLORY }, { GONE - 0.2, GLORY }, { GONE - 0.05, DROOP }, { GONE + 0.2, FOLD }, { BIRTH, FOLD }, { BIRTH + 0.22, BOOM, snap = true }, { BIRTH + 0.45, GLORY }, { 7.9, GLORY }, { 8.5, FOLD }, { 12, FOLD } })
local kit: any = WAY
kit.kit = { NAMES = NAMES, PROUD = PROUD, FACE = FACE, REST = REST, FOLD = FOLD, GLORY = GLORY, BOOM = BOOM, DROOP = DROOP, wing = wing, fan = fan, stay = stay, fire = fire, embers = embers }
return WAY
