--!strict
-- Баку, короткие встречи. Поздоровался с хоботом за руку, и его трясёт целиком; прыгнул в облако на спине, как на батут, а баку даже не проснулся.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local FULL = require(script.Parent.Baku) :: Cuddle.Way
local OF, kit = FULL.of, (FULL :: any).kit

local V3 = Vector3.new
local sin, pi, abs, max = math.sin, math.pi, math.abs, math.max
local hill, ease = Cuddle.hill, Cuddle.ease
local NAMES, TRUNK, REST, NOD, YAWN, LOW, UP, HORN = kit.NAMES, kit.TRUNK, kit.REST, kit.NOD, kit.YAWN, kit.LOW, kit.UP, kit.HORN

-- Рукопожатие. Такт всё чаще: 0,3 с, потом 0,2.
local GRAB, FREE = 1.15, 2.95
local function shake(t: number): number -- фаза в полуоборотах
	local u = max(0, t - 1.35)
	return u / 0.3 + 0.5 * u * u
end
local HELLO: { number } = { 0.1, 0.12, 0.25, 0.1, 0 }
local HAND: Cuddle.Way = {
	id = "candy_baku", long = 5, come = 0.8, of = OF, spot = V3(0, -15, 0), quick = { { 1.1, 3.2 } }, leave = { { 1.1, 3.0, nil :: any, 3.3 } },
	body = { { 0, 0, 0, 0 }, { 1.1, 0, -0.08, 0.1 }, { 3, 0, -0.05, 0.1 }, { 5, 0, -0.03, 0 } },
	turn = { { 0, 0 }, { 5, 0 } },
	bones = Kit.chain(NAMES, 0.05, { { 0, NOD }, { 0.45, NOD, V3(-0.05, 0, 0) }, { 0.7, REST, V3(0.12, 0, 0) }, { 1.15, REST, V3(0, 0, 0.1) }, { 2.9, REST }, { 3.2, REST, V3(0.1, 0, 0.15) }, { 3.6, REST, V3(0, 0, -0.2) }, { 3.9, REST }, { 4.25, YAWN }, { 5, YAWN } }),
	feet = Kit.legs(6),
	eyes = { { 0, 1 }, { 0.6, 1 }, { 0.7, 0.2 }, { 1.2, 0 }, { 3.3, 0 }, { 3.5, 0.5 }, { 4.1, 1 }, { 5, 1 } },
	man = {
		at = { { 0, 0, -0.03, -15 }, { 0.8, 0, -0.06, -10.6 }, { 1.1, 0, -0.08, -10.45 }, { 2.95, 0, -0.1, -10.45 }, { 3.15, 0, 0.6, -10.9 }, { 3.36, 0.2, -0.3, -11.8, snap = true } :: any, { 3.7, -0.5, -0.15, -12 }, { 4.05, 0.4, -0.15, -12 }, { 4.35, -0.1, -0.1, -12 }, { 5, 0, -0.05, -12 } },
		turn = { { 0, -0.14, pi, 0 }, { 0.8, 0, pi, 0 }, { 2.95, 0, pi, 0 }, { 3.15, 0.2, pi, 0 }, { 3.4, 0, pi + 0.3, 0.12 }, { 3.7, 0, pi + 1.8, -0.18 }, { 3.95, 0, pi + 4.2, 0.16 }, { 4.15, 0, 3 * pi - 0.9, -0.08 }, { 5, 0, 3 * pi - 0.9, 0 } },
		chest = { { 0, -0.05 }, { 1.1, -0.1 }, { 3.2, 0.15 }, { 3.6, 0, 0, 0.12 }, { 4, 0, 0, -0.12 }, { 4.4, 0 }, { 5, 0 } },
		nod = { { 0, 0 }, { 1.1, 0.1 }, { 3.2, -0.1 }, { 3.6, 0, 0, 0.25 }, { 3.95, 0, 0, -0.25 }, { 4.4, 0.1, 0, 0.1 }, { 5, 0.1 } },
		gaze = { { 0, "Head", 0, 4.6, -3.4, hold = 3 }, { 3.4, "Head", 0, 4.6, -3.4, hold = 0.3 }, { 3.95, "w", -13.6, 4.6, -5, hold = 2 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.25 }, { 0.75, "r", 0.1, 0.0, -1.4 }, { GRAB, "Trunk4", 0.05, 2.95, -6.05, n = V3(0, -0.1, -1), up = 0.05, hold = FREE - GRAB }, { 3.15, "r", 0.9, 1.2, -0.2 }, { 3.5, "r", 1.1, 0.1, -0.4 }, { 4.0, "r", 1.0, -0.2, -0.3 }, { 4.35, "h", 0.5, 0.1, -0.5, n = V3(0, 0, -1) }, { 5, "h", 0.5, 0.1, -0.5, n = V3(0, 0, -1) } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.5 }, { 1.2, "l", 0.5, -1.4, -0.3 }, { 1.6, "l", 0.9, -0.5, -0.3 }, { 3.0, "l", 1.1, 0.3, -0.2 }, { 3.5, "l", 1.1, 0.2, -0.4 }, { 4.0, "l", 1.0, -0.1, -0.3 }, { 4.4, "l", 0.5, -1.4, -0.3 }, { 5, "l", 0.4, -1.7, -0.2 } },
		air = { { 1.44, 3.36, 0.3 } },
	},
	cam = { { 0, -14, 5, -13.5, 0, 3.8, -5.6, 54 }, { 1.1, -11.5, 4.4, -11, 0, 3.8, -7, 48 }, { 2.6, -12.5, 4.4, -8.5, 0, 3.9, -7.2, 49 }, { 3.3, -13.8, 4.5, -4.6, 0, 4, -7.6, 54 }, { 4.1, -13.4, 4.6, -6.6, 0, 4.2, -7.6, 52 }, { 5, -13, 4.6, -7.6, 0, 4.2, -7.6, 50 } },
	live = function(_: Cuddle.Scene, v: any, t: number)
		-- Трясёт: волна идёт по хоботу, рука, плечо, а потом и весь игрок с опозданием.
		local on = hill(t, 1.35, 1.55, FREE - 0.05, FREE + 0.02)
		local size = on * (0.5 + 0.5 * ease((t - 1.4) / 1.2))
		local w = shake(t) * pi
		for i, name in TRUNK do
			v.add(name, 0.27 * size * sin(w - 0.3 * i), 0, 0)
		end
		v.add("Head", 0.08 * size * sin(w + 0.4), 0, 0)
		local late = sin(w - 1.7)
		v.man.at += V3(0, (0.6 * late + 0.45) * size, 0)
		v.man.turn += V3(0.26 * size * sin(w - 2.4), 0, 0)
		v.man.nod += V3(0.35 * size * sin(w - 2.9), 0, 0)
		v.hands.L = V3(0, 0.45 * size * sin(w - 2.6), 0)
		v.add("Tail", 0, 0.14 * sin(t * 2) + 0.4 * on * sin(w / 2), 0)
	end,
	cues = {
		{ 0.65, function() Sound.play("bo_breath", 1.3, 0.3) end }, { GRAB, function() Sound.play("step", 1.5, 0.35) end },
		{ FREE + 0.03, function(c: Cuddle.Scene) kit.cloud(c, 6, 8) Sound.play("boing", 1.2, 0.45) end }, { 3.36, function(c: Cuddle.Scene) Kit.snow(c, 0, -11.8, 7, 1.1, 10) Sound.play("land", 1.3, 0.35) end },
		{ 3.7, function() Sound.play("hic", 1.0, 0.3) end }, { 4.15, function() Sound.play("bo_breath", 0.8, 0.4) end },
	},
}
for name, keys in Kit.chain(TRUNK, 0.04, { { 0, LOW }, { 0.45, { -0.1, -0.1, 0, 0, 0 } }, { 0.75, { 0.3, 0.3, 0.2, -0.1, 0 } }, { GRAB, HELLO }, { FREE, HELLO }, { 3.1, HORN }, { 3.5, LOW }, { 3.95, LOW }, { 4.3, UP }, { 5, UP } }) do
	HAND.bones[name] = keys
end
for i = 0, 5 do
	table.insert(HAND.cues, { 1.5 + 0.24 * i, function() Sound.play("step", 1.3 + 0.08 * i, 0.22) end })
end
table.sort(HAND.cues, function(a: any, b: any) return a[1] < b[1] end)
HAND.bones.Jaw = { { 0, 0 }, { 0.65, -0.15 }, { 1, 0 }, { 3.95, 0 }, { 4.3, -0.65 }, { 5, -0.6 } }
Kit.ears(HAND.bones, "EarL", "EarR", { { 0, 0, 0, -0.2 }, { 0.7, 0, -0.2, 0.4 }, { 3.0, 0, 0, 0.2 }, { 3.5, 0, 0.3, 0.2, 0.1 }, { 4.3, 0, 0.5, -0.2 }, { 5, 0, 0.4, -0.2 } })

-- Батут: шлёпнулся, подлетел, подлетел выше, сел.
local ONE, TWO, THREE = 1.35, 2.05, 2.9
local lie = Kit.legs()
for name, at in { LegFL = V3(-0.25, 0, -1.1), LegFR = V3(0.25, 0, -1.3), LegBL = V3(-0.7, 0, -0.5), LegBR = V3(0.5, 0, -0.5) } :: { [string]: Vector3 } do
	table.insert(lie[name], { 0.4, "s", at.X, at.Z, 0, lift = 0.25 })
end
local CLOUD: Cuddle.Way = {
	id = "candy_baku", long = 4.8, come = 0.9, of = OF, spot = V3(-9, -9, 0), quick = { { 0.9, 3.1 } }, leave = { { 1.0, 5.0, nil :: any, 4.9 } },
	body = { { 0, 0, -0.2, 0 }, { 0.5, 0, -2.35, 0 }, { ONE, 0, -2.3, 0 }, { ONE + 0.1, 0, -2.6, 0 }, { 1.7, 0, -2.3, 0 }, { TWO, 0, -2.32, 0 }, { TWO + 0.1, 0, -2.65, 0 }, { 2.45, 0, -2.3, 0 }, { THREE, 0, -2.32, 0 }, { THREE + 0.1, 0, -2.6, 0 }, { 3.3, 0, -2.35, 0 }, { 5, 0, -2.35, 0 } },
	turn = { { 0, 0 }, { 5, 0 } },
	bones = Kit.chain(NAMES, 0.05, { { 0, NOD }, { 0.55, { 0, -0.42, 0.16 } }, { ONE + 0.12, { 0, -0.5, 0.1 } }, { 1.7, { 0, -0.42, 0.16 } }, { TWO + 0.12, { 0, -0.52, 0.08 } }, { 2.5, { 0, -0.42, 0.16 } }, { THREE + 0.15, { 0, -0.5, 0.1 } }, { 3.4, { 0.02, -0.25, 0.2 }, V3(0, 0.5, 0) }, { 3.95, { 0.02, -0.25, 0.2 }, V3(0, 0.5, 0.1) }, { 4.4, { 0, -0.42, 0.16 } }, { 5, { 0, -0.42, 0.16 } } }),
	feet = lie,
	eyes = { { 0, 1 }, { 3.2, 1 }, { 3.35, 0.2 }, { 3.9, 0.2 }, { 4.1, 1 }, { 5, 1 } },
	man = {
		at = {
			{ 0, -9, -0.03, -9 }, { 0.72, -5.4, -0.08, -4.6 }, { 0.9, -4.7, -0.7, -3.8 }, { 1.12, -2.4, 5.9, -2 }, { ONE, -0.2, 4.1, -0.9, snap = true } :: any, { ONE + 0.12, 0, 3.4, -0.8 }, { 1.72, 0, 8.0, -0.8 }, { TWO, 0, 4.2, -0.8, snap = true } :: any, { TWO + 0.12, 0, 3.4, -0.8 }, { 2.5, 0, 9.4, -0.8 }, { THREE, 0, 4.6, -0.8, snap = true } :: any, { THREE + 0.12, 0, 3.7, -0.8 }, { 3.25, 0, 4.75, -0.8 }, { 3.45, 0, 4.35, -0.8 }, { 5, 0, 4.35, -0.8 },
		},
		turn = {
			{ 0, -0.14, 1.75 * pi - 2 * pi, 0 }, { 0.72, -0.15, 1.75 * pi - 2 * pi, 0 }, { 0.9, -0.3, 1.75 * pi - 2 * pi, 0 }, { 1.12, -0.6, -0.25 * pi, 0 }, { ONE, -1.5, -0.25 * pi, 0 }, { ONE + 0.12, -1.5, -0.25 * pi, 0 }, { 1.72, -1.3, 0.4, 0 }, { TWO, -1.5, 0.9, 0 }, { TWO + 0.12, -1.5, 0.9, 0 },
			{ 2.3, -0.6, 0.9, 0 }, { 2.7, 0.2, 0.6, 0 }, { THREE, 0.15, 0.6, 0 }, { 5, 0.12, 0.6, 0 },
		},
		chest = { { 0, -0.05 }, { 0.9, -0.3 }, { 1.12, 0.3 }, { ONE, 0.15 }, { 1.72, 0.25 }, { TWO, 0.1 }, { 2.5, 0.1 }, { THREE + 0.1, -0.2 }, { 3.4, 0.05 }, { 5, 0.05 } },
		nod = { { 0, 0 }, { 0.9, 0.2 }, { ONE, 0.5 }, { 1.72, 0.6 }, { TWO, 0.5 }, { 2.5, 0.1 }, { THREE + 0.1, -0.25 }, { 3.4, 0.1 }, { 4, 0.15, 0, 0.12 }, { 5, 0.1, 0, -0.1 } },
		gaze = { { 0, "Mane", 0, 6, -0.6, hold = 0.95 }, { 1.2, "w", -10, 5, -12, hold = 2.2 }, { 3.6, "Head", 0, 5, -3, hold = 0.3 }, { 4.2, "w", -9, 5, -13, hold = 2 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.3 }, { 0.72, "r", 0.5, -0.9, -0.5 }, { 0.92, "r", 0.6, -1.2, 0.5 }, { 1.14, "r", 0.9, 1.4, -0.2 }, { ONE, "r", 1.2, 0.8, -0.1 }, { 1.72, "r", 1.0, 1.3, 0.2 }, { TWO, "r", 1.2, 0.8, -0.1 }, { 2.5, "r", 1.2, 0.9, 0.1 }, { THREE + 0.1, "r", 1.0, -0.4, -0.3 }, { 3.4, "r", 0.7, -0.9, -0.3 }, { 4.1, "r", 0.7, -0.8, -0.4 }, { 4.3, "r", 0.75, 1.3, -0.2 }, { 5, "r", 0.75, 1.3, -0.2 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.3 }, { 0.72, "l", 0.5, -0.9, -0.5 }, { 0.92, "l", 0.6, -1.2, 0.5 }, { 1.14, "l", 0.9, 1.4, -0.2 }, { ONE, "l", 1.2, 0.8, -0.1 }, { 1.72, "l", 1.0, 1.3, 0.2 }, { TWO, "l", 1.2, 0.8, -0.1 }, { 2.5, "l", 1.2, 1.0, 0.1 }, { THREE + 0.1, "l", 1.0, -0.4, -0.3 }, { 3.4, "l", 0.7, -0.9, -0.3 }, { 5, "l", 0.7, -0.9, -0.3 } },
		air = { { 0.94, 6, 0 } },
	},
	cam = { { 0, -14, 5, -14.5, -2, 3.4, -3, 56 }, { 0.9, -12.5, 5, -14.5, -1.2, 4.4, -2, 56 }, { 1.7, -12, 5.2, -14.8, -0.4, 5.8, -1.6, 58 }, { 2.5, -12, 5.4, -14.8, -0.3, 6.4, -1.6, 59 }, { 3.2, -11, 5.6, -13, -0.4, 5, -1.8, 52 }, { 4.8, -10, 5.4, -12.2, -0.4, 4.8, -2, 48 } },
	live = function(_: Cuddle.Scene, v: any, t: number)
		-- Облако проминается под ним и выталкивает.
		local function dent(from: number): number
			return hill(t, from - 0.03, from + 0.1, from + 0.14, from + 0.3)
		end
		local d = dent(ONE) + dent(TWO) + dent(THREE)
		v.add("Mane", 0.18 * d + 0.12 * hill(t, ONE + 0.3, ONE + 0.35, THREE, 3.9) * sin(t * 17), 0, 0)
		v.add("Chest", -0.06 * d, 0, 0)
		v.add("Tail", 0.2 * d, 0.14 * sin(t * 2), 0)
		-- Сидит, пружинит и болтает ногами.
		local sit = hill(t, THREE - 0.1, 3.05, 5, 6)
		local breath = sin(t * 2 * pi / 1.4)
		v.body += V3(0, 0.1 * breath * hill(t, 3.2, 3.5, 5, 6), 0)
		v.man.at += V3(0, 0.12 * breath * hill(t, 3.2, 3.5, 5, 6), 0)
		local free = 0.55 * sin(t * 7)
		v.hang = { k = 1, L = if sit > 0.5 then V3(-0.8, -1.0, -1.35 + 0.3 * free) else V3(-0.5, -2.0, 0.25 + 0.5 * free), R = if sit > 0.5 then V3(0.8, -1.0, -1.35 - 0.3 * free) else V3(0.5, -2.0, 0.25 - 0.5 * free) }
		if t < 1 then
			v.hang = nil
		end
		v.hands.R = V3(0.35 * hill(t, 4.25, 4.4, 5, 6) * sin(t * 15), 0, 0)
	end,
	cues = {
		{ 0.5, function(c: Cuddle.Scene) Kit.snow(c, 0, -0.6, 14, 1.7, 12) Sound.play("land", 0.8, 0.4) end }, { 0.94, function() Sound.play("jump", 1.1, 0.5) end },
		{ ONE, function(c: Cuddle.Scene) kit.cloud(c, 14, 11) Sound.play("boing", 0.9, 0.5) end }, { TWO, function(c: Cuddle.Scene) kit.cloud(c, 18, 14) Sound.play("boing", 1.05, 0.55) end }, { THREE, function(c: Cuddle.Scene) kit.cloud(c, 14, 10) Sound.play("boing", 0.8, 0.45) end },
		{ 3.35, function() Sound.play("bo_breath", 1.2, 0.3) end }, { 4.35, function(c: Cuddle.Scene) kit.snore(c, 0.9) end },
	},
}
for name, keys in Kit.chain(TRUNK, 0.04, { { 0, LOW }, { 0.5, { 0.3, 0.2, 0.25, 0.1, 0 } }, { ONE - 0.05, { 0.25, 0.15, 0.2, 0.1, 0 } }, { ONE + 0.12, HORN }, { 1.85, { 0.25, 0.15, 0.2, 0.1, 0 } }, { TWO + 0.12, HORN }, { 2.65, { 0.25, 0.15, 0.2, 0.1, 0 } }, { THREE + 0.12, HORN }, { 3.5, { 0.2, 0.15, 0.2, 0.1, 0 } }, { 4.35, HORN }, { 5, { 0.2, 0.15, 0.2, 0.1, 0 } } }) do
	CLOUD.bones[name] = keys
end
Kit.ears(CLOUD.bones, "EarL", "EarR", { { 0, 0, 0, -0.3 }, { ONE, 0, 0, -0.3 }, { ONE + 0.15, 0, 0.3, 0.3 }, { 1.75, 0, 0, -0.3 }, { TWO + 0.15, 0, 0.3, 0.4 }, { 2.5, 0, 0, -0.3 }, { THREE + 0.15, 0, 0.3, 0.3 }, { 3.4, 0, -0.3, 0.3 }, { 4.2, 0, 0, -0.3 }, { 5, 0, 0, -0.3 } })
return { HAND, CLOUD }
