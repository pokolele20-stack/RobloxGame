--!strict
-- Молох. Пьёт кожей: высох и еле дышит, а от горсти снега на спину по чешуе к пасти бегут светящиеся ручейки.
-- Главный миг: налился, встал на цыпочки, замер и отряхнулся от носа до хвоста прямо на того, кто его напоил. Игрок отряхивается так же.
local Debris = game:GetService("Debris")
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, abs, max, min = math.sin, math.cos, math.pi, math.abs, math.max, math.min
local hill, ease = Cuddle.hill, Cuddle.ease

local OF: Cuddle.Species = {
	soft = { Tail2 = { V3(0, 0.6, 1), 3, 0.35, 34, 0.4 }, Tail3 = { V3(0, 0.6, -0.6), 2.8, 0.35, 32, 0.45 } },
	legs = { "LegFL", "LegFR", "LegBL", "LegBR" }, toe = 0.8, paw = 0.3, hull = {},
	poles = { LegFL = V3(-1, 0.5, 0.4), LegFR = V3(1, 0.5, 0.4), LegBL = V3(-1, 0.5, -0.4), LegBR = V3(1, 0.5, -0.4) },
	spine = { "Chest", "Neck", "Head" },
}
local NAMES, REST = { "Chest", "Neck", "Head" }, { 0, 0, 0 }
local DRY, UP, BLISS = { -0.02, -0.12, -0.12 }, { 0.08, 0.2, 0.05 }, { 0.04, 0.12, 0.3 }
local DROPS, CHIN = 7, V3(0, 2.05, -3.65)
local WATER, FOAM = Color3.fromHex("37D8FF"), Color3.fromHex("E8FBFF")

-- Ручейки: точки по чешуе от хвоста к пасти, по гребню и по бокам.
local function side(s: number): { { any } }
	return { { "Tail", V3(0.5 * s, 2.7, 2.6) }, { "LegB" .. (if s < 0 then "L1" else "R1"), V3(2.05 * s, 2.45, 1.5) }, { "Body", V3(1.95 * s, 2.55, 0.4) }, { "Body", V3(1.85 * s, 2.5, -0.4) }, { "LegF" .. (if s < 0 then "L1" else "R1"), V3(1.8 * s, 2.65, -1.05) }, { "Head", V3(1.3 * s, 2.75, -1.9) }, { "Head", V3(1.1 * s, 2.6, -2.6) }, { "Head", V3(0.75 * s, 2.6, -3.4) }, { "Jaw", V3(0.3 * s, 2.6, -3.85) } }
end
local LANES: { { { any } } } = {
	side(-1), side(1),
	{ { "Tail3", V3(0, 4.9, 3.1) }, { "Tail", V3(0, 3, 2.6) }, { "Body", V3(-0.5, 3.35, 1.2) }, { "Body", V3(-0.6, 3.3, 0.4) }, { "Hump", V3(-0.75, 4.1, -0.7) }, { "Head", V3(-0.6, 3.6, -2) }, { "Head", V3(-0.4, 3.5, -3) }, { "Jaw", V3(0, 2.8, -3.85) } },
}
local function lane(c: Cuddle.Scene, n: number, u: number): Vector3
	local list = LANES[n]
	local x = min(u, 0.999) * (#list - 1) + 1
	local i = math.floor(x)
	return Cuddle.on(c, list[i][1], list[i][2]):Lerp(Cuddle.on(c, list[i + 1][1], list[i + 1][2]), x - i)
end

local THROW1, HIT1, THROW2, HIT2, FULL, SHAKE, DRIED, NEAR, BOOP = 1.75, 2.05, 2.6, 2.9, 5.0, 6.05, 7.15, 8.05, 8.3
local GO = -6.2
local PATH: { any } = { { 0, 0, 0, 0 }, { 7.35, 0, 0, 0 }, { NEAR, 0, GO, 0 }, { 8.72, 0, GO, 0 }, { 9.3, 0, GO + 2.8, 0 }, { 11, 0, GO + 2.8, 0 } }
local feet = Kit.legs()
Kit.stand(feet, 7.35)
Kit.walk(feet, PATH, 7.35, NEAR, 0.3, 0.45)
Kit.walk(feet, PATH, 8.72, 9.3, 0.29, 0.4) -- отступил полюбоваться
local function gulp(t: number): number
	return hill(t, HIT2 + 0.35, HIT2 + 0.6, FULL - 0.15, FULL) * max(0, sin((t - HIT2 - 0.35) * 2 * pi / 0.42))
end
-- Волна отряхивания: голова начинает, хвост догоняет.
local function shake(t: number, late: number): number
	return hill(t, SHAKE + late, SHAKE + late + 0.12, DRIED - 0.25 + late, DRIED + late) * sin((t - late) * 38)
end

local Z, SIT = -8.0, -12.4
local WAY: Cuddle.Way = {
	id = "sand_moloch", long = 9.7, of = OF, spot = V3(-1.5, -16, 0), quick = { { HIT2 - 0.05, HIT2 + 0.4 }, { SHAKE, DRIED } }, leave = { { 0.2, 7.3, 7.3 } }, show = { 8.6, 11 },
	body = {
		{ 0, 0, -1.4, 0 }, { 1.0, 0, -1.4, 0 }, { 1.2, 0, -1.3, 0 }, { HIT1, 0, -1.4, 0 }, { HIT1 + 0.1, 0, -1.5, 0.1 }, { HIT1 + 0.35, 0, -1.25, 0 }, { HIT2, 0, -1.3, 0 }, { HIT2 + 0.12, 0, -1.5, 0.12 }, { HIT2 + 0.5, 0, -1.1, 0 }, { 4.1, 0, -0.5, 0 }, { FULL - 0.1, 0, 0, 0 }, { FULL + 0.15, 0, 0.75, 0.1 }, { 5.7, 0, 0.6, 0.1 },
		{ SHAKE - 0.08, 0, -0.45, 0.35 }, { SHAKE + 0.1, 0, 0, -0.1 }, { DRIED, 0, 0, 0 }, { 7.35, 0, 0, 0 }, { NEAR, 0, 0, GO }, { NEAR + 0.12, 0, -0.25, GO - 0.1 }, { BOOP, 0, -0.25, GO - 0.35 }, { BOOP + 0.25, 0, 0, GO + 0.3 }, { 8.7, 0, 0, GO + 0.3 }, { 9.3, 0, 0, GO + 3 }, { 9.5, 0, -0.25, GO + 2.6 }, { 11, 0, -0.25, GO + 2.6 },
	},
	turn = { { 0, 0 }, { FULL - 0.1, 0.02 }, { FULL + 0.15, 0.12 }, { 5.7, 0.1 }, { SHAKE - 0.08, -0.05 }, { SHAKE + 0.15, 0 }, { 7.35, 0 }, { NEAR - 0.2, -0.03 }, { NEAR + 0.1, -0.06 }, { 9, 0 }, { 11, 0 } },
	bones = Kit.chain(NAMES, 0.04, {
		{ 0, DRY }, { 0.9, DRY }, { 1.15, DRY, V3(0.2, 0.1, 0.1) }, { 1.5, DRY, V3(0.05, 0, 0.1) }, { HIT1, DRY }, { HIT1 + 0.15, UP, V3(0.05, 0, 0) }, { 2.4, REST, V3(0, 0.1, 0.15) }, { HIT2, REST }, { HIT2 + 0.15, UP }, { HIT2 + 0.5, BLISS }, { 4.2, BLISS, V3(0, 0, 0.08) }, { FULL - 0.1, BLISS }, { FULL + 0.15, UP, V3(0.1, 0, 0) },
		{ 5.4, UP, V3(-0.05, 0.12, 0.2) }, { 5.75, UP, V3(-0.05, -0.05, -0.15) }, { SHAKE - 0.05, { -0.05, -0.3, -0.15 } }, { SHAKE + 0.15, REST }, { DRIED, REST }, { 7.4, UP, V3(0, 0, 0.15) }, { NEAR - 0.1, { 0, -0.12, 0 } }, { BOOP, { -0.05, -0.3, 0.15 } }, { BOOP + 0.2, { 0, -0.05, 0.05 } }, { 8.9, REST, V3(0, 0.05, 0.35) }, { 9.25, { -0.03, -0.18, 0.05 }, V3(0, 0, 0.12) }, { 9.7, { -0.03, -0.18, 0.05 }, V3(0, 0, -0.14) }, { 11, { -0.03, -0.18, 0.05 }, V3(0, 0, 0.1) },
	}),
	feet = feet,
	eyes = { { 0, 0.75 }, { 1.0, 0.75 }, { 1.15, 0.45 }, { HIT1, 0.6 }, { HIT1 + 0.08, 0 }, { 2.3, 0 }, { HIT2 + 0.35, 0 }, { HIT2 + 0.6, 1 }, { FULL - 0.15, 1 }, { FULL, 0 }, { 5.35, 0 }, { 5.42, 1 }, { 5.5, 0 }, { SHAKE - 0.05, 0.2 }, { SHAKE + 0.1, 1 }, { DRIED - 0.1, 1 }, { DRIED + 0.05, 0 }, { 8.6, 0 }, { 8.7, 1 }, { 8.8, 0 }, { 11, 0 } },
	man = {
		at = {
			{ 0, -1.5, -0.03, -16 }, { 0.8, 0, -0.06, Z }, { 1.05, 0, -0.35, Z + 0.2 }, { 1.3, 0, -0.2, Z }, { 1.5, 0, -0.75, Z }, { THROW1, 0, 0, Z }, { 2.05, 0, -0.1, Z + 0.1 }, { 2.32, 0, -0.85, Z }, { THROW2, 0, 0.05, Z }, { 2.9, 0, -0.1, Z + 0.2 }, { 3.3, 0, -0.4, Z }, { 3.7, 0, -0.15, Z }, { 4.1, 0, -0.4, Z + 0.1 }, { 4.6, 0, -0.15, Z + 0.1 }, { FULL, 0, -0.45, Z + 0.2 }, { FULL + 0.18, 0, 0.75, Z - 0.1 }, { FULL + 0.38, 0, -0.35, Z - 0.2 },
			{ 5.6, 0, -0.06, Z - 0.2 }, { 5.95, 0, -0.1, Z - 1.0 }, { SHAKE + 0.1, 0, -0.35, Z - 1.4 }, { 6.75, 0, -0.35, Z - 3.0 }, { 6.95, 0, -0.1, SIT + 0.7 }, { 7.15, 0, -1.6, SIT, snap = true } :: any, { 11, 0, -1.6, SIT },
		},
		turn = {
			{ 0, -0.13, pi - 0.2, 0 }, { 0.8, 0.04, pi, 0 }, { 1.05, -0.12, pi, 0 }, { 1.5, -0.35, pi, 0 }, { THROW1, 0.1, pi, 0 }, { 2.0, -0.05, pi, 0 }, { 2.32, -0.4, pi, 0 }, { THROW2, 0.14, pi, 0 }, { 2.9, -0.08, pi, 0 }, { 3.3, -0.1, 0.6 * pi, 0 }, { 4.6, -0.08, 0.5 * pi, 0 }, { FULL + 0.2, 0.05, 0.55 * pi, 0 }, { 5.6, 0.05, 0.9 * pi, 0 }, { SHAKE + 0.1, 0.15, pi, 0 }, { 6.75, 0.25, pi, 0 }, { 7.15, 0.25, 0.8 * pi, 0 }, { 7.5, 0.1, 0.7 * pi, 0 }, { 8.3, 0.1, 0.62 * pi, 0 }, { 11, 0.08, 0.5 * pi, 0 },
		},
		chest = { { 0, -0.05 }, { 0.8, 0.05 }, { 1.05, -0.2 }, { 1.3, 0 }, { 1.5, -0.55 }, { THROW1 - 0.05, 0.3 }, { THROW1 + 0.1, -0.15 }, { 2.32, -0.6 }, { THROW2 - 0.05, 0.35 }, { THROW2 + 0.1, -0.2 }, { 3.3, -0.2, 0.1 }, { 4.6, -0.15, 0.1 }, { FULL + 0.2, 0.25 }, { 5.6, 0.1 }, { SHAKE + 0.1, -0.35 }, { 6.8, -0.4 }, { 7.15, -0.2 }, { 7.5, 0.1 }, { BOOP, 0.1 }, { 8.6, 0 }, { 9.1, 0 }, { 9.35, 0.12 }, { 11, 0.12 } },
		nod = { { 0, 0.05 }, { 1.05, -0.05, 0, 0.2 }, { 1.5, -0.2 }, { THROW1, 0.25 }, { 2.32, -0.2 }, { THROW2, 0.3 }, { 3.3, 0, 0, 0.15 }, { 4.2, 0.05, 0, -0.15 }, { FULL + 0.2, 0.35 }, { 5.6, 0.1, 0, 0.1 }, { SHAKE + 0.1, -0.4 }, { 6.8, -0.4 }, { 7.3, 0, 0, 0.1 }, { BOOP, 0.05 }, { 9.3, 0.1, 0, 0.12 }, { 11, 0.1, 0, -0.1 } },
		gaze = { { 0, "Head", 0, 3.2, -3, hold = 1.2 }, { 1.45, "w", 0, 0, Z + 2.2, hold = 0.12 }, { 1.7, "Hump", 0, 4, -1, hold = 0.35 }, { 2.28, "w", 0, 0, Z + 2.2, hold = 0.12 }, { 2.55, "Hump", 0, 4, -1, hold = 0.6 }, { 3.5, "w", -12, 5, -7, hold = 1.9 }, { 7.4, "Head", 0, 3.2, -3, hold = 1.1 }, { 9.0, "w", -10, 4.5, -17, hold = 3 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 1.05, "r", 0.1, -0.5, -1.35 }, { 1.2, "r", 0.6, -0.9, -0.6 }, { 1.47, "w", 0.35, 0.35, Z + 1.7 }, { THROW1, "r", -0.25, 1.35, -0.6 }, { THROW1 + 0.1, "r", 0.1, 0.5, -1.4 }, { 2.05, "r", 0.5, -0.8, -0.7 }, { 2.29, "w", 0.5, 0.35, Z + 1.75 }, { THROW2, "r", -0.2, 1.45, -0.45 }, { THROW2 + 0.1, "r", 0.1, 0.5, -1.4 }, { 3.0, "r", 0.7, 0.2, -0.8 }, { 3.4, "r", 0.9, 0.35, -1.0 }, { 3.9, "r", 0.5, 0.6, -1.25 }, { 4.5, "r", 0.1, 0.35, -1.4 }, { FULL - 0.1, "r", 0.3, -0.6, -0.9 },
			{ FULL + 0.15, "r", 0.8, 1.45, -0.2 }, { 5.35, "r", 0.8, 1.35, -0.3 }, { 5.65, "r", 0.5, -0.8, -0.8 }, { 5.9, "r", 0.1, 0.2, -1.45 }, { SHAKE + 0.12, "h", 0.35, 0.15, -0.8, n = V3(0, 0, -1), hold = 0.65 }, { 7.0, "r", 1.2, 0.8, -0.2 }, { 7.18, "r", 0.7, -1.1, 0.55 }, { 9.05, "r", 0.7, -1.1, 0.55 }, { 9.33, "r", 0.55, 1.45, -0.3 }, { 11, "r", 0.55, 1.45, -0.3 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 1.05, "l", 0.5, -1.5, 0 }, { 1.2, "l", 0.6, -1.0, -0.6 }, { 1.47, "w", -0.35, 0.35, Z + 1.7 }, { THROW1, "l", -0.25, 1.35, -0.6 }, { THROW1 + 0.1, "l", 0.1, 0.5, -1.4 }, { 2.05, "l", 0.5, -0.9, -0.7 }, { 2.29, "w", -0.5, 0.35, Z + 1.75 }, { THROW2, "l", -0.2, 1.45, -0.45 }, { THROW2 + 0.1, "l", 0.1, 0.5, -1.4 }, { 3.0, "l", 0.7, 0.1, -0.8 }, { 3.4, "l", 0.5, -1.2, -0.4 }, { FULL - 0.1, "l", 0.4, -0.7, -0.8 },
			{ FULL + 0.17, "l", 0.8, 1.4, -0.2 }, { 5.35, "l", 0.8, 1.35, -0.3 }, { 5.65, "l", 0.5, -0.9, -0.8 }, { 5.92, "l", 0.1, 0.1, -1.45 }, { SHAKE + 0.14, "h", -0.35, -0.1, -0.8, n = V3(0, 0, -1), hold = 0.6 }, { 7.0, "l", 1.2, 0.7, -0.2 }, { 7.2, "l", 0.7, -1.1, 0.55 }, { 9.05, "l", 0.6, -0.6, -0.9 }, { 9.3, "l", 0.55, 1.45, -0.3 }, { 11, "l", 0.55, 1.45, -0.3 },
		},
		seat = { { 6.95, 0 }, { 7.13, -1 }, { 12, -1 } }, air = { { FULL + 0.02, FULL + 0.34, 0.1 }, { 6.86, 7.2, 0.2 } },
	},
	cam = {
		{ 0, -13, 5.4, -18, 0, 3.4, -5, 54 }, { 0.9, -11, 4.8, -12.5, 0, 3.3, -4.4, 50 }, { HIT2, -11, 5.4, -11, 0, 3.4, -3.6, 49 }, { 3.4, -12.6, 6, -4.4, 0, 3.2, -3.6, 47 }, { 4.7, -12.2, 5.6, -4.0, 0, 3.4, -3.8, 47 }, { FULL + 0.2, -13, 5, -6.4, 0, 3.8, -4.1, 51 }, { SHAKE, -12.5, 4.6, -12.6, 0, 3.4, -5.4, 54 }, { DRIED, -12.5, 4.4, -13.6, 0, 3.2, -7, 55 },
		{ NEAR, -11, 3.9, -13.4, 0, 2.9, -9.6, 50 }, { 8.6, -9.4, 3.9, -15.6, 0, 2.9, -10, 47 }, { 9.7, -10.2, 4, -16.6, 0, 3.1, -9.2, 50 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		-- Высох: дышит часто и мелко, язык наружу.
		local dry = 1 - ease((t - HIT1) / 0.3)
		v.body += V3(0, 0.05 * dry * sin(t * 11), 0)
		v.add("Jaw", -0.28 * dry - 0.09 * dry * sin(t * 11), 0, 0)
		-- Пьёт: на каждый глоток раздувается и причмокивает.
		local g = gulp(t)
		v.body += V3(0, 0.2 * g, 0)
		v.add("Jaw", -0.35 * g, 0, 0)
		v.add("Head", 0.1 * g, 0, 0)
		v.man.nod += V3(0.16 * gulp(t - 0.08), 0, 0) -- и игрок глотает вместе с ним
		-- Встал на цыпочки, щекотно.
		local tickle = hill(t, 5.45, 5.7, SHAKE - 0.15, SHAKE - 0.05)
		v.body += V3(0.05 * tickle * sin(t * 40), 0, 0)
		v.add("Tail", 0.25 * hill(t, FULL, FULL + 0.2, SHAKE - 0.2, SHAKE), 0.3 * hill(t, 8.2, 8.5, 11, 12) * sin(t * 13) + 0.08 * sin(t * 2.2), 0)
		-- Отряхивается волной от носа до хвоста.
		v.add("Head", 0, 0.25 * shake(t, 0), 0.5 * shake(t, 0))
		v.add("Neck", 0, 0.15 * shake(t, 0.04), 0.25 * shake(t, 0.04))
		v.add("Hump", 0, 0, 0.35 * shake(t, 0.08))
		v.turn += V3(0, 0, 0.2 * shake(t, 0.12))
		v.add("Tail", 0, 0.45 * shake(t, 0.2), 0)
		v.add("Tail2", 0, 0.5 * shake(t, 0.26), 0)
		v.add("Tail3", 0, 0.5 * shake(t, 0.32), 0)
		-- Напоследок радуются оба.
		local glad = hill(t, 9.05, 9.3, 11, 12)
		v.hands.R, v.hands.L = V3(0.2 * glad * sin(t * 14), 0, 0), V3(-0.2 * glad * sin(t * 14), 0, 0)
		v.add("Jaw", -0.18 * glad, 0, 0)
		-- Игрока сдувает брызгами, а потом он отряхивается точно так же.
		local wet = hill(t, SHAKE + 0.15, SHAKE + 0.3, 6.7, 6.9)
		v.man.turn += V3(0.05 * wet * sin(t * 31), 0, 0.06 * wet * sin(t * 27))
		local same = hill(t, 8.55, 8.65, 9.0, 9.2) * sin(t * 36)
		v.man.nod += V3(0, 0.45 * same, 0.25 * same)
		v.man.chest += V3(0, -0.2 * hill(t, 8.6, 8.7, 9.05, 9.25) * sin(t * 36 - 1), 0)
		if not c.man then
			return
		end
		-- Ручейки: светящиеся капли едут по чешуе одна за другой, крупная впереди.
		local flow = if t > HIT1 + 0.15 and t < FULL + 0.1 then hill(t, HIT1 + 0.15, HIT1 + 0.4, FULL - 0.1, FULL + 0.08) else 0
		local drops = c.mark.drops
		if flow > 0 and not drops then
			drops = {}
			for i = 1, #LANES * DROPS do
				drops[i] = Make.part(Vector3.one * 0.05, CF(lane(c, 1, 0)), if i % DROPS == 1 then FOAM else WATER, Rig.root, Enum.Material.Neon, Enum.PartType.Ball)
				Debris:AddItem(drops[i], 6)
			end
			c.mark.drops = drops
		end
		if drops then
			for i, d in drops do
				local n, k = (i - 1) // DROPS + 1, (i - 1) % DROPS
				local late = HIT1 + 0.15 + (if n < 3 then HIT2 - HIT1 else 0) + 0.15 * (n % 3)
				local way = (t - late) / 1.15 - 0.075 * k
				local u = way % 1
				local size = if way < 0 then 0 else flow * hill(u, 0, 0.12, 0.88, 1) * (0.92 - 0.09 * k)
				d.Size = Vector3.one * max(0.05, size)
				d.Transparency = if size < 0.06 then 1 else 0
				d.CFrame = CF(lane(c, n, u))
			end
		end
		-- Последняя капля висит на подбородке и остаётся на носу у игрока.
		if t > NEAR - 0.35 and t < 8.62 then
			local last = c.mark.last
			if not last then
				last = Make.part(Vector3.one * 0.5, CF(Cuddle.on(c, "Jaw", CHIN)), WATER, Rig.root, Enum.Material.Neon, Enum.PartType.Ball)
				Debris:AddItem(last, 3)
				c.mark.last = last
			end
			local own = ease((t - BOOP) / 0.1)
			last.CFrame = CF(Cuddle.on(c, "Jaw", CHIN):Lerp((c.man.head * CF(0, 0.05, -0.72)).Position, own))
			last.Size = Vector3.new(0.5 - 0.1 * own, 0.5 + 0.12 * sin(t * 21) * (1 - own), 0.5 - 0.1 * own)
			last.Transparency = if t > 8.58 then 1 else 0
		end
		-- Брызги.
		if t > SHAKE + 0.05 and t < DRIED - 0.1 and (c.mark.wet or 0) < t then
			c.mark.wet = t + 0.07
			local back = (t - SHAKE) / (DRIED - SHAKE)
			local bone = if back < 0.35 then "Head" elseif back < 0.7 then "Body" else "Tail2"
			Fx.burst(CF(Cuddle.on(c, bone, if bone == "Head" then V3(0, 3.2, -2.8) elseif bone == "Body" then V3(0, 3, 0.6) else V3(0, 3, 3.6))), 16, { color = WATER, color2 = FOAM, size = 1.7, life = 0.75, speed = 26, gravity = 40, spread = 180, glow = 0.8 })
		end
	end,
	cues = {
		{ 0.5, function() Sound.play("bo_breath", 1.7, 0.25) end }, { 1.0, function() Sound.play("bo_breath", 1.9, 0.25) end }, { 1.48, function(c: Cuddle.Scene) Kit.snow(c, 0, Z + 1.7, 6, 1, 6) Sound.play("snow_kick", 1.2, 0.35) end },
		{ THROW1 + 0.04, function() Sound.play("snow_throw", 1.2, 0.4) end }, { HIT1, function(c: Cuddle.Scene) Kit.puff(c, "Hump", V3(0, 4.2, -0.6), V3(0, 12, 0), 12, 1.4, 9, 80) Sound.play("snow_hit", 1.2, 0.4) end }, { 2.2, function() Sound.play("hic", 1.5, 0.3) end }, { 2.3, function(c: Cuddle.Scene) Kit.snow(c, 0, Z + 1.75, 10, 1.3, 8) Sound.play("snow_kick", 1, 0.45) end },
		{ THROW2 + 0.04, function() Sound.play("snow_throw", 1, 0.45) end }, { HIT2, function(c: Cuddle.Scene) Kit.puff(c, "Hump", V3(0, 4.2, -0.6), V3(0, 12, 0), 16, 1.9, 10, 85) Kit.puff(c, "Body", V3(0, 3, 0.8), V3(0, 12, 2), 10, 1.6, 9, 85) Sound.play("snow_hit", 0.9, 0.5) end },
		{ FULL, function(c: Cuddle.Scene) Fx.burst(CF(Cuddle.on(c, "Body", V3(0, 3, 0))), 26, { color = WATER, color2 = FOAM, size = 0.9, life = 0.8, speed = 16, spread = 180, glow = 1, gravity = 6 }) Sound.play("boing", 1.2, 0.4) Sound.play("win", 1.2, 0.25) end },
		{ 5.7, function() Sound.play("bo_hum", 1.9, 0.3) end }, { SHAKE + 0.05, function() Fx.shake(0.35) Sound.play("snow_shake", 1, 0.6) end }, { SHAKE + 0.4, function() Sound.play("splat", 1.3, 0.4) end }, { SHAKE + 0.75, function() Sound.play("splat", 1.5, 0.3) end },
		{ 7.14, function(c: Cuddle.Scene) Kit.snow(c, 0, SIT, 12, 1.4, 12) Sound.play("land", 1.1, 0.45) end }, { BOOP, function(c: Cuddle.Scene) Fx.burst(CF(Cuddle.on(c, "Jaw", V3(0, 2.8, -3.8))), 5, { color = WATER, color2 = FOAM, size = 0.6, life = 0.5, speed = 6, gravity = 20, glow = 1 }) Sound.play("coin", 1.6, 0.3) end },
		{ 8.6, function(c: Cuddle.Scene)
			local man = c.man
			if man then
				Fx.burst(man.head * CF(0, 0.3, 0), 18, { color = WATER, color2 = FOAM, size = 1.2, life = 0.6, speed = 16, gravity = 34, glow = 0.8 })
			end
			Sound.play("snow_shake", 1.6, 0.4)
		end }, { 9.3, function() Sound.play("hic", 1.3, 0.25) end },
	},
}
for i = 0, 3 do -- глотки
	table.insert(WAY.cues, { HIT2 + 0.45 + 0.42 * i, function() Sound.play("chomp", 1.5 + 0.08 * i, 0.25) end })
end
-- Ком снега летит дугой: след из хлопьев.
for _, s in { { THROW1 + 0.05, HIT1, 0.9 }, { THROW2 + 0.05, HIT2, 1.5 } } do
	for i = 0, 5 do
		local u = i / 6
		table.insert(WAY.cues, { s[1] + (s[2] - s[1]) * u, function(c: Cuddle.Scene)
			local from, to = (c.base * CF(0, 5.6, Z + 1.3)).Position, Cuddle.on(c, "Hump", V3(0, 4.3, -0.6))
			Fx.burst(CF(from:Lerp(to, u) + V3(0, 7 * u * (1 - u), 0)), 5, { color = FOAM, size = s[3], life = 0.3, speed = 1.5, smoke = true })
		end })
	end
end
table.sort(WAY.cues, function(a: any, b: any)
	return a[1] < b[1]
end)
local kit: any = WAY
kit.kit = { NAMES = NAMES, REST = REST }
return WAY
