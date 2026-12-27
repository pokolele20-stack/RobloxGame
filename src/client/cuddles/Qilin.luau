--!strict
-- Небесный цилинь. Древний и важный, а кланяется первым. Игрок оглядывается, кому это, и начинается: кто ниже.
-- Главный миг: перекланявшийся игрок валится прямо на рога, цилинь подкидывает его, и тот после сальто садится верхом на лоб, как на родео.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local hill, ease = Cuddle.hill, Cuddle.ease

local OF: Cuddle.Species = {
	soft = {
		WhiskL = { V3(-2, 0.8, 0.4), 2.2, 0.4, 26, 0.5 }, WhiskR = { V3(2, 0.8, 0.4), 2.1, 0.4, 26, 0.5 }, WhiskL2 = { V3(-2.6, 0, 3), 1.9, 0.45, 24, 0.6 }, WhiskR2 = { V3(2.6, 0, 3), 1.8, 0.45, 24, 0.6 },
		ManeA = { V3(0, 4, 2), 2.6, 0.35, 26, 0.35 }, ManeB = { V3(0, 3, 2), 2.4, 0.35, 26, 0.35 }, ManeC = { V3(0, 3, 2), 2.3, 0.35, 26, 0.35 }, EarL = { V3(-1, 0.4, 0.5), 3.4, 0.3, 36, 0.4 }, EarR = { V3(1, 0.4, 0.5), 3.3, 0.3, 36, 0.4 },
		Tail2 = { V3(0, 0.6, 2), 2.2, 0.35, 26, 0.45 }, Tail3 = { V3(0, 3, 0.5), 2, 0.4, 24, 0.5 }, Tail4 = { V3(0, 4, 0), 1.8, 0.45, 24, 0.55 },
	},
	legs = { "LegFL", "LegFR", "LegBL", "LegBR" }, toe = 1.2, paw = 0.35, hull = {},
	poles = { LegFL = V3(-0.1, 0, 1), LegFR = V3(0.1, 0, 1), LegBL = V3(-0.1, 0, -1), LegBR = V3(0.1, 0, -1) },
	spine = { "Chest", "Neck", "Neck2", "Head" },
}
local NAMES = { "Chest", "Neck", "Neck2", "Head" }
local HIGH, LOOK, BOW, DEEP, UP, NEAR = { 0, 0.08, 0.05, -0.05 }, { 0, -0.22, -0.2, 0.1 }, { -0.05, -0.6, -0.35, 0.6 }, { -0.1, -0.8, -0.45, 0.75 }, { 0.05, 0.3, 0.2, -0.15 }, { 0, -0.6, -0.35, 0.75 }
local CRADLE, SEAT = V3(0, 18.7, -4.9), V3(0, 15.6, -6.6) -- между рогами: куда упал и куда сел
local GOLD, JADE = Color3.fromHex("FFD95E"), Color3.fromHex("9FF3D2")
local function glow(c: Cuddle.Scene, bone: string, at: Vector3, count: number, speed: number)
	Fx.burst(CF(Cuddle.on(c, bone, at)), count, { color = GOLD, color2 = JADE, size = 0.7, life = 1, speed = speed, gravity = -3, spread = 180, glow = 1 })
end

local FALL, LIFT, TOSS, TOP, DOWN, LAND = 4.02, 4.5, 4.72, 5.45, 7.0, 7.75
local feet = Kit.legs()
-- Поклон: одна нога вперёд, вторая гнётся.
local function bow(from: number, to: number, out: number)
	table.insert(feet.LegFL, { from, "s", 0, 0, 0 })
	table.insert(feet.LegFL, { from + 0.32, "s", 0, -out, 0, lift = 0.5 })
	table.insert(feet.LegFL, { to, "s", 0, -out, 0 })
	table.insert(feet.LegFL, { to + 0.35, "s", 0, 0, 0, lift = 0.5 })
end
bow(1.1, 2.15, 1.6)
bow(2.75, 4.55, 2.1)
-- Кружит на месте с игроком на рогах: перебирает копытами.
for name, late in { LegFL = 0, LegBR = 0.06, LegFR = 0.24, LegBL = 0.3 } :: { [string]: number } do
	local last = feet[name][#feet[name]]
	table.insert(feet[name], { 5.55 + late, "s", last[3], last[4], last[5] })
	for i = 0, 2 do
		local side = if i % 2 == 0 then 0.5 else -0.5
		table.insert(feet[name], { 5.85 + 0.42 * i + late, "s", if i == 2 then 0 else side, 0, 0, lift = 1.1 })
	end
end
table.insert(feet.LegFR, { 7.9, "s", 0, 0, 0 }) -- встаёт с колена: переставляет ногу
table.insert(feet.LegFR, { 8.24, "s", 0, 0.15, 0, lift = 0.6 })
bow(8.3, 9.4, 1.6)

local bones = Kit.chain(NAMES, 0.05, {
	{ 0, HIGH }, { 0.5, HIGH, V3(0, 0.1, 0) }, { 0.95, LOOK }, { 1.15, LOOK, V3(0.12, 0, 0) }, { 1.65, BOW }, { 2.05, BOW, V3(0.1, 0, 0) }, { 2.45, LOOK, V3(0, 0, 0.14) }, { 2.75, LOOK, V3(0.1, 0, 0) }, { 3.25, DEEP }, { 3.6, DEEP, V3(0.1, 0, 0) }, { FALL, DEEP, V3(0, 0, 0) }, { FALL + 0.12, DEEP, V3(-0.12, 0, 0) }, { LIFT, DEEP, V3(-0.08, 0, 0) },
	{ 4.85, UP, V3(0.2, 0, 0) }, { 5.15, UP }, { TOP, UP, V3(0.05, 0, 0) }, { TOP + 0.12, UP, V3(-0.12, 0, 0) }, { TOP + 0.35, UP }, { DOWN, UP }, { LAND - 0.1, DEEP }, { 7.95, DEEP }, { 8.25, LOOK }, { 8.75, BOW }, { 9.3, BOW, V3(0.05, 0.12, 0) }, { 9.8, LOOK },
})
bones.Jaw = { { 0, 0 }, { TOP, 0 }, { TOP + 0.3, -0.3 }, { DOWN, -0.3 }, { 7.4, 0 }, { 10, 0 } }
bones.Halo = { { 0, 0 }, { 4.6, 0, 0, 0.2 }, { 5.2, 0, 0, 0.8 }, { 7, 0, 0, 0.2 + 4 * pi - 0.6 }, { 7.8, 0, 0, 4 * pi }, { 10, 0, 0, 4 * pi } }
bones.Tail = { { 0, 0 }, { 1.65, 0.25 }, { 2.4, 0 }, { 3.3, 0.3 }, { 4.4, 0.3 }, { TOP, -0.1 }, { DOWN, -0.1 }, { 7.6, 0.2 }, { 10, 0.1 } }
Kit.ears(bones, "EarL", "EarR", { { 0, 0, 0, 0 }, { 0.95, 0, -0.3, 0.2 }, { 1.7, 0, 0.3, -0.2 }, { 2.4, 0, -0.3, 0.3 }, { 3.3, 0, 0.3, -0.2 }, { FALL + 0.1, 0, -0.4, 0.4 }, { TOP, 0, 0.2, 0 }, { 8, 0, 0, 0.2 }, { 10, 0, 0, 0 } })

local Z = -12.2
local FLIP = -2 * pi -- сальто: дальше наклон считается от полного оборота
local WAY: Cuddle.Way = {
	id = "celestial_qilin", long = 9.7, of = OF, spot = V3(-1.5, -20, 0), quick = { { FALL, LIFT }, { LAND - 0.3, LAND + 0.3 } }, leave = { { 1.1, 2.3, 2.3 }, { 2.75, 5.0, 5.0 }, { 8.3, 9.8, 9.7 } }, 
	body = {
		{ 0, 0, 0, 0 }, { 1.15, 0, 0.05, 0.2 }, { 1.65, 0, -2.6, -0.4 }, { 2.05, 0, -2.6, -0.4 }, { 2.5, 0, 0, 0 }, { 2.75, 0, 0.05, 0.2 }, { 3.25, 0, -3.0, -0.6 }, { FALL, 0, -3.0, -0.6 }, { FALL + 0.14, 0, -3.25, -0.5 }, { LIFT, 0, -3.1, -0.5 }, { 4.85, 0, 0.35, 0.4 }, { 5.15, 0, 0.05, 0.3 }, { TOP, 0, 0.1, 0.3 }, { TOP + 0.12, 0, -0.5, 0.2 }, { TOP + 0.35, 0, 0.05, 0.3 }, { DOWN, 0, -0.1, 0.3 },
		{ LAND - 0.1, 0, -2.6, -0.6 }, { 7.95, 0, -2.6, -0.5 }, { 8.4, 0, -0.2, 0 }, { 8.75, 0, -2.2, -0.4 }, { 9.35, 0, -2.4, -0.4 }, { 9.8, 0, 0, 0 },
	},
	turn = { { 0, 0 }, { 1.15, 0.03 }, { 1.65, -0.28 }, { 2.05, -0.28 }, { 2.5, 0 }, { 2.75, 0.03 }, { 3.25, -0.32 }, { LIFT, -0.32 }, { TOP, 0.05 }, { DOWN, 0.05 }, { LAND - 0.1, -0.32 }, { 7.95, -0.32 }, { 8.3, 0 }, { 8.75, -0.26 }, { 9.35, -0.26 }, { 9.8, 0 } },
	bones = bones, feet = feet,
	eyes = { { 0, 0 }, { 1.4, 0 }, { 1.6, 1 }, { 2.05, 1 }, { 2.2, 0 }, { 3.0, 0 }, { 3.2, 1 }, { FALL, 1 }, { FALL + 0.08, 0 }, { TOP, 0 }, { TOP + 0.2, 1 }, { DOWN, 1 }, { 7.1, 0 }, { 8.6, 0 }, { 8.75, 1 }, { 9.3, 1 }, { 9.4, 0 }, { 10, 0 } },
	man = {
		at = {
			{ 0, -1.5, -0.03, -20 }, { 0.95, 0, -0.06, Z }, { 2.5, 0, -0.06, Z }, { 2.95, 0, -0.4, Z + 0.15 }, { 3.3, 0, -0.4, Z + 0.15 }, { 3.6, 0, -0.45, Z + 0.2 }, { 3.85, 0, -0.1, Z + 0.3 }, { FALL, 0, 0.3, Z + 1.0 }, { LIFT, 0, 1.4, Z + 1.2 }, { DOWN, 0, 1.4, Z - 0.4 }, { LAND - 0.12, 0, 1.0, Z - 0.4 }, { LAND + 0.05, 0, -0.45, Z - 0.9, snap = true } :: any, { 8.0, 0, -0.05, Z - 0.9 }, { 10, 0, -0.05, Z - 0.9 },
		},
		turn = {
			{ 0, -0.13, pi - 0.2, 0 }, { 0.95, 0.04, pi, 0 }, { 1.75, 0.02, pi, 0 }, { 2.4, 0, pi, 0 }, { 2.6, 0.05, pi, 0 }, { 2.95, -0.75, pi, 0 }, { 3.2, -0.75, pi, 0 }, { 3.42, -0.35, pi, 0 }, { 3.75, -1.0, pi, 0 }, { FALL, -1.45, pi, 0 }, { FALL + 0.15, -1.3, pi, 0 }, { TOSS, -1.4, pi, 0 }, { TOP - 0.05, FLIP, 2 * pi, 0 },
			{ DOWN, FLIP + 0.05, 2 * pi, 0 }, { LAND - 0.15, FLIP + 0.5, 2 * pi, 0 }, { LAND + 0.1, FLIP - 0.12, 2 * pi, 0 }, { 8.05, FLIP, 2 * pi, 0 }, { 8.4, FLIP, 3 * pi, 0 }, { 8.6, FLIP, 3 * pi, 0 }, { 8.95, FLIP - 0.7, 3 * pi, 0 }, { 9.4, FLIP - 0.65, 3 * pi, 0 }, { 10, FLIP, 3 * pi, 0 },
		},
		chest = { { 0, -0.05 }, { 0.95, 0.1 }, { 1.7, 0.05 }, { 1.95, 0, 0.7 }, { 2.2, 0, 0.7 }, { 2.45, 0 }, { 2.95, -0.25 }, { 3.2, -0.25 }, { 3.42, 0 }, { 3.75, -0.35 }, { FALL, 0.1 }, { TOSS, 0.2 }, { 5.05, -0.35 }, { TOP - 0.05, 0 }, { TOP + 0.1, -0.3 }, { TOP + 0.35, 0.12 }, { DOWN, 0.1 }, { LAND - 0.2, 0.15 }, { LAND + 0.1, -0.3 }, { 8.4, 0 }, { 8.95, -0.25 }, { 9.4, -0.2 }, { 10, 0 } },
		nod = { { 0, 0 }, { 0.95, 0.45 }, { 1.2, 0.4 }, { 1.7, 0 }, { 1.95, 0, 0.75 }, { 2.2, 0, 0.75 }, { 2.45, 0, 0, 0.2 }, { 2.95, -0.2 }, { 3.42, 0.6 }, { 3.7, -0.2 }, { FALL, 0.5 }, { TOSS, 0.5 }, { 5.05, -0.4 }, { TOP, 0 }, { TOP + 0.12, -0.3 }, { TOP + 0.4, 0.15, 0.4, 0 }, { DOWN - 0.2, 0.15, 0.4, 0 }, { DOWN + 0.2, 0 }, { LAND + 0.1, -0.2 }, { 8.4, 0.3 }, { 8.95, -0.1 }, { 9.4, 0.4 }, { 10, 0.4 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.6 }, { 1.0, "r", 0.7, -0.9, -0.5 }, { 1.7, "r", 0.7, -0.9, -0.5 }, { 2.25, "r", 0.6, -0.4, -1.0 }, { 2.45, "r", -0.75, -0.85, -0.65 }, { 2.62, "r", -0.75, -0.85, -0.65 }, { 2.95, "r", -0.6, -1.2, -0.7 }, { 3.2, "r", -0.6, -1.2, -0.7 }, { 3.6, "r", 0.6, -1.2, 0.7 }, { FALL - 0.06, "r", 1.3, 0.7, -0.5 }, { LIFT, "r", 1.1, 0.9, -0.6 }, { TOSS, "r", 1.2, 0.8, -0.4 }, { 5.0, "r", 0.7, 0.2, -0.9 }, { TOP - 0.1, "r", 1.4, 0.7, -0.2 }, { TOP + 0.08, "HornR", 1.2, 16.65, -5.29, n = V3(0.45, 0.24, -0.86), up = 0.05, hold = DOWN + 0.2 - TOP - 0.08 }, { LAND - 0.1, "r", 0.9, 1.2, -0.5 }, { LAND + 0.08, "r", 1.1, -0.3, -0.4 }, { 8.4, "r", 0.5, -1.0, -0.5 }, { 8.95, "r", -0.6, -1.2, -0.7 }, { 9.4, "r", -0.6, -1.2, -0.7 }, { 10, "r", 0.4, -1.4, -0.3 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.7 }, { 1.0, "l", 0.7, -1.0, -0.4 }, { 2.4, "l", 0.7, -1.0, -0.4 }, { 2.95, "l", 0.5, -1.4, 0.6 }, { 3.2, "l", 0.5, -1.4, 0.6 }, { 3.6, "l", 0.6, -1.2, 0.7 }, { FALL - 0.06, "l", 1.3, 0.8, -0.5 }, { LIFT, "l", 1.1, 1.0, -0.6 }, { TOSS, "l", 1.2, 0.9, -0.4 }, { 5.0, "l", 0.7, 0.1, -0.9 }, { TOP - 0.1, "l", 1.4, 0.8, -0.2 }, { TOP + 0.12, "l", 1.2, 0.1, -0.7 }, { TOP + 0.4, "l", 0.6, 1.5, -0.3 }, { DOWN, "l", 0.6, 1.5, -0.3 }, { LAND - 0.1, "l", 1.1, 1.1, -0.4 }, { LAND + 0.08, "l", 1.1, -0.3, -0.4 }, { 8.4, "l", 0.5, -1.0, -0.5 }, { 8.95, "l", 0.5, -1.4, 0.6 }, { 9.4, "l", 0.5, -1.4, 0.6 }, { 10, "l", 0.4, -1.4, -0.3 },
		},
		gaze = {},
		air = { { 3.88, LAND + 0.07, 0.1 } },
	},
	cam = {
		{ 0, -18.9, 6.32, -16.16, -0.4, 6.91, -5.8, 61.41 }, { 1.0, -18.03, 5.14, -8.66, 0.9, 7.39, -6.42, 62 }, { 1.7, -18.09, 6.88, -6.71, 0.03, 5.11, -7.73, 62 }, { 2.7, -21.79, 2.02, -4.66, -1.71, 4.28, -7.83, 62 }, { 3.5, -16.78, 2.45, -7.51, 0.32, 4.46, -8.71, 50.43 }, { LIFT - 0.05, -14.98, 7.74, -12.85, -0.85, 6.95, -7.18, 53.07 }, { 4.95, -15.62, 10.33, -15.33, -0.15, 10.87, -6.58, 62 }, { TOP, -11, 13.4, -15.02, -0.79, 13.44, -5.44, 59.7 }, { 6.1, -9.18, 18.04, -14.26, -1.89, 14.17, -5.19, 57.48 }, { DOWN - 0.25, -7.78, 14.59, -15.72, 0.17, 12.77, -3.67, 55.63 }, { DOWN + 0.3, -9.55, 10.16, -17.5, -0.21, 9.95, -4.38, 60.14 }, { LAND, -12.84, 6.96, -19.52, -0.91, 6.66, -6.45, 62 }, { 8.5, -14.6, 5.14, -13.5, -2.88, 6.33, -8.13, 58.2 }, { 9.7, -13.68, 2.78, -9.51, -0.15, 4.97, -7.69, 62 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		v.add("Halo", 0, 0, 0.12 * sin(t * 0.9))
		v.add("Tail", 0.04 * sin(t * 1.6), 0.12 * sin(t * 1.3), 0)
		v.add("Tail2", 0, 0.1 * sin(t * 1.3 - 0.7), 0)
		v.add("WhiskL", 0, 0.1 * sin(t * 1.9), 0.08 * sin(t * 1.5))
		v.add("WhiskR", 0, -0.1 * sin(t * 1.8), -0.08 * sin(t * 1.4))
		-- Гордо несёт: шея ходит, корпус пританцовывает.
		local dance = hill(t, TOP - 0.1, TOP + 0.1, DOWN - 0.2, DOWN)
		v.body += V3(0.35 * dance * sin((t - TOP) * 6.8), 0.18 * dance * abs(sin((t - TOP) * 6.8)), 0)
		v.add("Neck", 0, 0.1 * dance * sin((t - TOP) * 6.8), 0)
		-- Летит: ноги болтаются.
		local fly = hill(t, FALL - 0.05, FALL + 0.1, LAND - 0.2, LAND)
		if fly > 0 then
			local k = sin(t * 9)
			local sit = hill(t, TOP - 0.12, TOP + 0.04, DOWN + 0.3, LAND - 0.1) -- верхом: ноги по бокам морды
			v.hang = { k = fly, L = V3(-0.5, -2.1, 0.2 + 0.45 * k):Lerp(V3(-1.85, -1.0, -0.95 + 0.25 * k), sit), R = V3(0.5, -2.1, 0.2 - 0.45 * k):Lerp(V3(1.85, -1.0, -0.95 - 0.25 * k), sit) }
		end
		-- Родео: подскакивает на каждом шаге, свободной рукой крутит над головой.
		local ride = hill(t, TOP + 0.2, TOP + 0.5, DOWN - 0.1, DOWN + 0.1)
		v.man.at += V3(0, 0.16 * ride * abs(sin((t - TOP) * 6.8)), 0)
		v.man.chest += V3(0.1 * ride * sin((t - TOP) * 13.6), 0, 0.12 * ride * sin((t - TOP) * 6.8))
		-- Машет руками, пока падает.
		local flap = hill(t, 3.7, 3.8, FALL + 0.1, FALL + 0.3)
		v.hands.R, v.hands.L = V3(0, 0.5 * flap * sin(t * 24), 0), V3(0.4 * ride * sin(t * 12), 0.5 * flap * sin(t * 24 + 2), 0.4 * ride * cos(t * 12))
		v.man.at += V3(0, 0.05 * hill(t, 8, 8.1, 8.5, 8.7) * abs(sin(t * 13)), 0)
	end,
	-- Место на рогах и на лбу считается от головы, а не по секундам. Между ними полёт по дуге.
	after = function(c: Cuddle.Scene, v: any, t: number)
		local w = hill(t, FALL - 0.04, FALL + 0.12, LAND - 0.24, LAND - 0.02)
		if w > 0 then
			local belly: any = c.base:PointToObjectSpace(Cuddle.on(c, "Head", CRADLE)) + V3(0, -2.0, -0.7)
			local seat = c.base:PointToObjectSpace(Cuddle.on(c, "Head", SEAT - V3(0, 0, 3.4 * ease((t - DOWN - 0.1) / 0.35)))) + V3(0, -0.28, 0.2) -- съезжает к носу раньше рогов
			local u = math.clamp((t - TOSS) / (TOP - TOSS), 0, 1)
			if u == 0 then
				c.mark.toss = belly
			elseif c.mark.toss then
				belly = c.mark.toss
			end
			v.man.at = v.man.at:Lerp(belly:Lerp(seat, u) + V3(0, 14 * u * (1 - u), 0), w)
		end
	end,
	cues = {
		{ 1.65, function(c: Cuddle.Scene) Kit.snow(c, 0, -8.6, 9, 1.2, 9) Sound.play("coin", 0.7, 0.3) end }, { 2.45, function() Sound.play("near", 1.4, 0.25) end }, { 3.27, function(c: Cuddle.Scene) Kit.snow(c, 0, -8.2, 14, 1.5, 11) Sound.play("coin", 0.6, 0.35) end }, { 3.8, function() Sound.play("oops", 1.1, 0.4) end },
		{ FALL + 0.02, function(c: Cuddle.Scene) glow(c, "Head", CRADLE, 10, 8) Sound.play("boing", 0.9, 0.4) end }, { LIFT + 0.1, function() Sound.play("bo_fly", 0.9, 0.4) end }, { TOP, function(c: Cuddle.Scene) Fx.shake(0.25) glow(c, "Halo", V3(0, 15.8, 1.4), 40, 26) Sound.play("win", 0.8, 0.45) end },
		{ LAND + 0.04, function(c: Cuddle.Scene) Kit.snow(c, 0, Z - 0.9, 9, 1.2, 11) Sound.play("land", 1.2, 0.35) end }, { 8.78, function(c: Cuddle.Scene) Kit.snow(c, 0, -8.6, 9, 1.2, 9) Sound.play("coin", 0.8, 0.3) end },
	},
}
for i = 0, 13 do -- из-под копыт и от нимба поднимается золото
	table.insert(WAY.cues, { TOP + 0.1 * i, function(c: Cuddle.Scene)
		local w = 0.75 * i
		glow(c, "Halo", V3(5.5 * cos(w), 15.8 + 5.5 * sin(w), 1.4), 3, 5)
		glow(c, "Halo", V3(-5.5 * cos(w), 15.8 - 5.5 * sin(w), 1.4), 3, 5)
		Fx.burst(c.base * CF(6 * cos(w), 0.4, 6 * sin(w)), 4, { color = Color3.new(1, 1, 1), color2 = GOLD, size = 0.8, life = 1.2, speed = 12, gravity = -2, spread = 14 })
	end })
end
table.sort(WAY.cues, function(a: any, b: any) return a[1] < b[1] end)
local kit: any = WAY
kit.kit = { NAMES = NAMES, HIGH = HIGH, LOOK = LOOK, BOW = BOW, NEAR = NEAR, UP = UP, glow = glow }
return WAY
