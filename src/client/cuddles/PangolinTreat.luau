--!strict
-- Угостить: лесной панголин и горшок мёда. Язык длиннее его самого: выстрелил в горшок, выхлебал и дёрнул так, что горшок сел ему на нос.
-- Главный миг: панголин с горшком на морде шатается и машет лапами, гость снимает его, упершись. Спасибо говорит тем же языком, через всё лицо.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local MAIN: any = require(script.Parent.Pangolin)

local V3, CF = Vector3.new, CFrame.new
local sin, pi, abs = math.sin, math.pi, math.abs
local hill, ease = Cuddle.hill, Cuddle.ease
local SHOOT, YANK, THUNK, GRIP, POP, LICK = 1.66, 2.92, 3.1, 4.3, 4.86, 5.52 -- выстрелил, дёрнул, горшок сел, гость взялся, снял, лизнул
local Z = -8.9
local BIG = 1.32 -- горшок

local feet: { [string]: { Cuddle.Key } } = {}
for side, s in { L = -1, R = 1 } :: { [string]: number } do
	local late = if s > 0 then 0.18 else 0
	local keys: { Cuddle.Key } = { { 0, "s", 0, 0, 0 } }
	-- Шатается: переступает вбок то туда, то сюда.
	for _, k in { { 1.28, 0, 0.2 }, { 3.12, 0, 0.7 }, { 3.44, 0.55, 0.6 }, { 3.8, -0.5, 0.5 }, { 4.12, 0, 0.2 }, { POP - 0.04, 0, 1.1 }, { 5.2, 0, 0.1 }, { 6.25, 0, 0 } } do
		local last = keys[#keys]
		table.insert(keys, { k[1] + 0.6 * late, "s", last[3], last[4], 0 })
		table.insert(keys, { k[1] + 0.6 * late + 0.17, "s", k[2], k[3], 0, lift = 0.55 })
	end
	feet[`LegB{side}`] = keys
end

local STAND, SNIFF, AIM, OUT = { 0, 0, 0 }, { -0.1, -0.1, 0.05 }, { 0.12, 0.2, -0.05 }, { 0.02, 0.1, 0.05 }
local STUCK, TUG, HAPPY = { 0.05, 0.12, 0.1 }, { -0.1, -0.15, 0.1 }, { 0, 0.1, 0.05 }
local bones = Kit.chain({ "Chest", "Neck", "Head" }, 0.03, {
	{ 0, STAND }, { 0.4, { 0.02, 0.1, 0.1 }, V3(0, 0, 0.22) }, { 0.75, SNIFF }, { 1.05, SNIFF, V3(0, 0.12, 0) }, { 1.4, AIM }, { SHOOT - 0.04, AIM }, { SHOOT + 0.08, OUT, snap = true }, { 2.2, OUT, V3(0, 0, 0.1) }, { YANK - 0.1, { -0.02, 0.02, 0.05 }, V3(0, 0, -0.1) }, { THUNK, { 0.1, 0.25, 0.1 }, snap = true }, { THUNK + 0.12, { 0.2, 0.4, 0.2 } },
	{ 3.36, STUCK }, { 3.62, STUCK, V3(0, 0.3, 0.3) }, { 3.98, STUCK, V3(0, -0.3, -0.3) }, { GRIP, TUG }, { POP - 0.05, { -0.05, -0.28, 0.12 } }, { POP + 0.08, { 0.2, 0.3, 0.15 }, snap = true }, { 5.1, STAND }, { 5.32, HAPPY, V3(0, 0, -0.2) }, { LICK - 0.06, AIM }, { LICK + 0.06, { 0.05, 0.2, -0.05 }, snap = true }, { LICK + 0.45, { 0, 0.15, 0.2 } }, { 6.15, STAND, V3(0, 0, 0) }, { 6.5, { -0.02, -0.05, -0.12 }, V3(0, 0, 0.26) }, { 9, { -0.02, -0.05, -0.12 }, V3(0, 0, 0.28) },
})
bones.Jaw = { { 0, 0 }, { 0.92, 0 }, { 0.98, -0.12 }, { 1.24, -0.12 }, { 1.3, 0 }, { SHOOT - 0.04, 0 }, { SHOOT, -0.2 }, { THUNK, -0.2 }, { THUNK + 0.1, 0 }, { LICK - 0.04, 0 }, { LICK, -0.2 }, { 6.0, -0.2 }, { 6.08, 0 }, { 9, -0.03 } }
Kit.ears(bones, "EarL", "EarR", { { 0, -0.2, 0, -0.3 }, { 0.5, 0.2, 0, 0.35 }, { 1.4, 0.1, 0, 0.2 }, { SHOOT, 0.3, 0, 0.45 }, { YANK, 0.2, 0, 0.3 }, { THUNK + 0.05, -0.4, 0, -0.7 }, { 4.2, -0.4, 0, -0.7 }, { POP + 0.06, 0.3, 0, 0.5 }, { 6.2, 0.1, 0, 0.35 }, { 9, 0.1, 0, 0.3 } })
for side, s in { L = -1, R = 1 } :: { [string]: number } do
	local d = if s > 0 then 0.04 else 0
	bones[`Arm{side}1`] = { { 0, 0.3 }, { 0.7, 0.7 + 0.2 * d, -0.2 * s, 0 }, { 1.4, 0.4, -0.3 * s, 0 }, { SHOOT + 0.08, 0.9, 0, 0.3 * s }, { YANK, 1.0, 0, 0.2 * s }, { THUNK + 0.04 + d, 1.9, 0, 0.9 * s }, { 4.2, 1.7, 0, 0.6 * s }, { GRIP + 0.1, 1.2, 0, 0.5 * s }, { POP, 1.2, 0, 0.5 * s }, { POP + 0.1 + d, 0.4, 0, 1.1 * s }, { 5.25, 0.6, 0, 0.1 * s }, { 6.15, 0.5 }, { 6.45 + d, 1.55, -0.3 * s, 0 }, { 9, 1.55, -0.3 * s, 0 } }
	bones[`Arm{side}2`] = { { 0, 0 }, { 0.7, 0.4 }, { 1.5, 0.2 }, { THUNK, 0.1 }, { 6.1, 0 }, { 6.5, 0.6 }, { 9, 0.6 } }
end
bones.Tail = { { 0, 0 }, { 1.4, 0.12 }, { SHOOT + 0.08, -0.1 }, { THUNK + 0.1, -0.25 }, { 3.4, 0 }, { POP + 0.1, -0.3 }, { 5.2, 0 }, { 9, 0 } }
bones.Tail2 = { { 0, 0 }, { 1.4, 0.15 }, { SHOOT + 0.12, -0.1 }, { THUNK + 0.14, -0.2 }, { 3.45, 0.05 }, { POP + 0.14, -0.2 }, { 5.3, 0 }, { 9, 0 } }
bones.Tail3 = { { 0, 0 }, { 1.4, 0.3 }, { SHOOT + 0.14, -0.35 }, { 2.3, 0 }, { THUNK + 0.16, 0.6 }, { 3.5, 0.1 }, { POP + 0.16, 0.6 }, { 5.35, 0 }, { 9, 0 } }

local GRIPS = V3(0.72, 2.9, -2.85) -- где ладони берут горшок на морде, в мерках головы
local WAY: Cuddle.Way = {
	id = "leaf_pangolin", long = 7.1, of = MAIN.of, spot = V3(0, -12, pi), firm = true, quick = { { SHOOT - 0.04, 1.9 }, { YANK, 3.4 }, { POP - 0.05, 5.1 } },
	warp = { { 0, 0 }, { YANK, YANK }, { YANK + 0.26, THUNK }, { YANK + 0.42, THUNK + 0.09 }, { 7.34, 7.1 } },
	leave = { { YANK, 5.2, nil :: any, 5.4 } },
	room = { V3(0, 2.5, 2.5) },
	body = {
		{ 0, 0, 0, 0 }, { 0.4, 0, 0.05, 0 }, { 0.75, 0, -0.08, -0.25 }, { 1.05, 0, -0.08, -0.25 }, { 1.42, 0, -0.35, 0.55 }, { SHOOT - 0.04, 0, -0.38, 0.6 }, { SHOOT + 0.08, 0, -0.1, -0.05, snap = true } :: any, { 2.2, 0, -0.12, 0 }, { YANK - 0.1, 0, -0.2, -0.15 }, { THUNK, 0, 0, 0.5, snap = true } :: any, { THUNK + 0.14, 0, 0.0, 0.95 },
		{ 3.36, 0, -0.15, 0.75 }, { 3.62, 0.5, -0.1, 0.6 }, { 3.98, -0.45, -0.12, 0.5 }, { 4.22, 0, -0.1, 0.2 }, { GRIP + 0.06, 0, -0.15, 0.15 }, { 4.5, 0, -0.35, 0.65 }, { 4.62, 0, -0.3, 0.5 }, { POP - 0.05, 0, -0.45, 0.8 }, { POP + 0.1, 0, -0.05, 1.45, snap = true } :: any, { 5.05, 0, -0.25, 1.2 }, { 5.3, 0, 0, 0.35 }, { LICK - 0.06, 0, -0.1, 0.45 }, { LICK + 0.08, 0, 0.02, -0.3 }, { LICK + 0.45, 0, 0.12, -0.3 }, { 6.2, 0, 0, 0.1 }, { 9, 0, 0, 0 },
	},
	turn = {
		{ 0, 0 }, { 0.75, -0.12 }, { 1.05, -0.12 }, { 1.42, 0.12 }, { SHOOT - 0.04, 0.14 }, { SHOOT + 0.08, -0.14 }, { YANK - 0.1, -0.18 }, { THUNK, 0.12 }, { THUNK + 0.14, 0.28 }, { 3.36, 0.05 }, { 3.62, 0.05, 0.15, 0.14 }, { 3.98, 0.05, -0.15, -0.14 }, { 4.22, 0 }, { 4.5, 0.12 }, { POP - 0.05, 0.16 }, { POP + 0.1, 0.32 }, { 5.05, 0.05 }, { LICK - 0.06, 0.08 }, { LICK + 0.08, -0.04 }, { LICK + 0.45, 0.04 }, { 6.2, 0 }, { 9, 0 },
	},
	bones = bones, feet = feet,
	eyes = { { 0, 0 }, { 2.0, 0 }, { 2.02, 1 }, { 2.75, 1 }, { 2.77, 0 }, { 5.62, 0 }, { 5.64, 1 }, { 6.0, 1 }, { 6.02, 0 }, { 6.6, 0 }, { 6.62, 1 }, { 9, 1 } },
	man = {
		at = { { 0, 0, -0.04, -12 }, { 0.9, 0, -0.05, Z }, { SHOOT, 0, -0.04, Z }, { SHOOT + 0.2, 0, -0.14, Z - 0.35 }, { 2.4, 0, -0.1, Z - 0.1 }, { YANK, 0, -0.12, Z }, { THUNK, 0, -0.1, Z + 0.7 }, { 3.35, 0, -0.03, Z + 0.35 }, { 3.7, 0, -0.03, Z + 0.4 }, { GRIP, 0, -0.1, Z + 1.75 }, { 4.5, 0, -0.35, Z + 1.35 }, { 4.62, 0, -0.3, Z + 1.45 }, { POP - 0.04, 0, -0.4, Z + 1.3 }, { POP + 0.14, 0, -0.25, Z + 0.4 }, { 5.15, 0, -0.05, Z + 0.7 }, { LICK, 0, -0.05, Z + 0.9 }, { LICK + 0.3, 0, 0.06, Z + 0.7 }, { 6.1, 0, -0.04, Z + 0.55 }, { 9, 0, -0.04, Z + 0.55 } },
		turn = { { 0, -0.1, pi, 0 }, { 0.9, 0, pi, 0 }, { SHOOT, 0, pi, 0 }, { SHOOT + 0.16, 0.24, pi, 0 }, { 2.4, 0.12, pi, 0 }, { YANK, 0.1, pi, 0 }, { THUNK, -0.28, pi, 0 }, { 3.35, 0.1, pi, 0 }, { GRIP, -0.1, pi, 0 }, { 4.5, 0.34, pi, 0 }, { POP - 0.04, 0.4, pi, 0 }, { POP + 0.14, 0.3, pi, 0 }, { 5.15, 0, pi, 0 }, { LICK, -0.04, pi, 0 }, { LICK + 0.3, 0.2, pi, 0 }, { 6.1, 0.03, pi + 0.15, 0 }, { 9, 0.03, pi + 0.25, 0 } },
		chest = { { 0, 0 }, { 0.9, -0.05 }, { SHOOT + 0.16, 0.12 }, { 2.4, 0.05 }, { THUNK, -0.2 }, { 3.35, 0.1 }, { GRIP, -0.05 }, { 4.5, 0.12 }, { POP + 0.14, 0.18 }, { 5.15, -0.12 }, { LICK, -0.1 }, { LICK + 0.3, 0.15 }, { 6.1, 0 }, { 9, 0, 0.12 } },
		nod = { { 0, 0 }, { 1.4, 0, 0, 0.08 }, { SHOOT + 0.14, 0.2 }, { 2.4, -0.15, 0, 0.1 }, { THUNK, 0 }, { 3.4, 0.2 }, { 4.5, -0.1, 0, 0.12 }, { POP + 0.14, 0.15 }, { 5.12, -0.45 }, { LICK - 0.02, -0.4 }, { LICK + 0.1, -0.05 }, { LICK + 0.42, 0.5 }, { 6.1, 0.1 }, { 6.5, 0, 0, 0.14 }, { 9, 0, 0, 0.14 } },
		gaze = { { 0, "Head", 0, 3.6, -2, hold = 4.9 }, { 5.12, "r", -1, -0.8, -1.4, hold = 0.4 }, { 5.75, "Head", 0, 3.6, -2, hold = 0.5 }, { 6.6, "w", 6, 5, -4, hold = 2 } },
		-- Горшок держит с боков обеими.
		R = {
			{ 0, "r", 0.05, -1.1, -1.0 }, { 0.9, "r", 0.0, -0.75, -1.45 }, { SHOOT, "r", 0.0, -0.75, -1.45 }, { SHOOT + 0.14, "r", 0.0, -0.7, -1.1 }, { 2.4, "r", 0.0, -0.75, -1.4 }, { YANK, "r", 0.0, -0.7, -1.5 }, { THUNK - 0.08, "r", 0.0, -0.1, -1.85 }, { THUNK + 0.1, "r", 0.5, 0.35, -1.4 },
			{ 3.4, "h", 0.72, 0.1, -0.35, hold = 0.35 }, { 4.05, "r", 0.35, 0.1, -1.5 }, { GRIP, "Head", -GRIPS.X, GRIPS.Y, GRIPS.Z, n = V3(-1, 0, 0), up = 0.12, hold = POP - GRIP - 0.02 },
			{ POP + 0.14, "r", 0.0, 0.15, -1.3 }, { 5.12, "r", 0.0, -1.2, -1.1, hold = 0.18 }, { LICK + 0.04, "r", 0.0, -1.4, -0.9 }, { 6.1, "r", 0.0, -1.4, -0.9 }, { 9, "r", 0.0, -1.4, -0.9 },
		},
		L = {
			{ 0, "l", 0.05, -1.1, -1.0 }, { 0.9, "l", 0.0, -0.75, -1.45 }, { SHOOT, "l", 0.0, -0.75, -1.45 }, { SHOOT + 0.14, "l", 0.0, -0.7, -1.1 }, { 2.4, "l", 0.0, -0.75, -1.4 }, { YANK, "l", 0.0, -0.7, -1.5 }, { THUNK - 0.08, "l", 0.0, -0.1, -1.85 }, { THUNK + 0.12, "l", 0.5, 0.3, -1.4 },
			{ 3.42, "h", -0.72, 0.1, -0.35, hold = 0.35 }, { 4.07, "l", 0.35, 0.05, -1.5 }, { GRIP + 0.02, "Head", GRIPS.X, GRIPS.Y, GRIPS.Z, n = V3(1, 0, 0), up = 0.12, hold = POP - GRIP - 0.04 },
			{ POP + 0.14, "l", 0.0, 0.15, -1.3 }, { 5.12, "l", 0.0, -1.2, -1.1, hold = 0.18 }, { LICK + 0.04, "l", 0.0, -1.4, -0.9 }, { 6.1, "l", 0.0, -1.4, -0.9 }, { 9, "l", 0.0, -1.4, -0.9 },
		},
	},
	show = { 20, 21 },
	cam = {
		{ 0, 14, 4.8, -2.6, 0, 3.6, -5.6, 53 }, { 0.9, 12.4, 4.4, -4.4, 0, 3.6, -5.4, 51 }, { SHOOT, 11.6, 4.0, -5.8, 0, 3.6, -5.2, 50 }, { 2.4, 10.6, 3.8, -6.8, 0, 3.6, -5.2, 49 }, { THUNK, 10.4, 3.8, -8.0, 0, 3.9, -4.2, 52 }, { 3.8, 9.8, 3.9, -9.0, 0, 3.9, -4.0, 53 }, { 4.5, 11, 3.8, -8.2, 0, 3.7, -4.8, 52 },
		{ POP + 0.1, 11.6, 3.9, -7.6, 0, 3.8, -5.0, 54 }, { 5.5, 10.4, 4.2, -7.0, 0, 3.9, -5.6, 50 }, { 6.2, 9.8, 4.3, -7.2, 0, 3.9, -5.6, 49 }, { 7.4, 9.8, 4.3, -7.6, 0, 3.8, -5.6, 48 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		-- Чует мёд: нос мелко ходит. Хлебает: волна от груди к носу.
		v.add("Head", 0.05 * hill(t, 0.3, 0.45, 0.85, 0.95) * sin(t * 32), 0, 0)
		local gulp = hill(t, 1.85, 2.0, YANK - 0.15, YANK - 0.05)
		v.add("Chest", 0.04 * gulp * sin(t * 24), 0, 0) v.add("Neck", 0.06 * gulp * sin(t * 24 - 0.8), 0, 0) v.add("Head", 0.05 * gulp * sin(t * 24 - 1.6), 0, 0)
		v.add("Tail3", 0, 0.25 * (gulp + hill(t, 6.0, 6.3, 9, 10)) * sin(t * 12), 0)
		-- Горшок дрожит у гостя в руках, щекотно.
		local shake = V3(0.06 * sin(t * 37), 0.07 * sin(t * 24), 0.05 * sin(t * 31)) * gulp
		v.hands.R, v.hands.L = shake, shake
		v.man.chest += V3(0.05 * gulp * sin(t * 12), 0, 0.04 * gulp * sin(t * 9))
		-- С горшком на морде: лапы молотят воздух, голова мотается.
		local lost = hill(t, THUNK + 0.1, 3.3, 4.1, 4.3)
		v.add("ArmL1", 0.6 * lost * sin(t * 19), 0, 0) v.add("ArmR1", -0.6 * lost * sin(t * 19), 0, 0)
		v.add("Head", 0, 0.12 * lost * sin(t * 25), 0.1 * lost * sin(t * 21))
		-- Тянут: оба дрожат.
		local tug = hill(t, 4.4, 4.5, POP - 0.06, POP)
		v.add("Neck", 0.03 * tug * sin(t * 34), 0, 0.05 * tug * sin(t * 27)) v.man.chest += V3(0.03 * tug * sin(t * 33), 0, 0)
		-- Смеётся оба раза.
		v.man.chest += V3(0.08 * (hill(t, 3.4, 3.5, 3.8, 4.0) + hill(t, 6.2, 6.4, 9, 10)) * sin(t * 13), 0, 0)
		v.man.at += V3(0, 0.05 * hill(t, 3.4, 3.5, 3.8, 4.0) * abs(sin(t * 6.5)), 0)
		-- Доволен: качается.
		v.turn += V3(0, 0, 0.06 * hill(t, 6.2, 6.5, 9, 10) * sin(t * 6))
	end,
	cues = {
		{ 1.0, function() Sound.voice("leaf_pangolin", "puff", nil, 0.25) end }, { SHOOT + 0.02, function() Sound.voice("leaf_pangolin", "puff", nil, 0.45) end }, { 2.0, function() Sound.voice("leaf_pangolin", "soft", nil, 0.25) end }, { YANK, function() Sound.voice("leaf_pangolin", "puff", nil, 0.45) end },
		{ THUNK, function(c: Cuddle.Scene)
			Fx.burst(CF(Cuddle.on(c, "Head", V3(0, 3.0, -3.2))), 14, { color = Color3.fromHex("FFC53A"), color2 = Color3.fromHex("FFF0D2"), size = 0.7, life = 0.6, speed = 13, gravity = 26, spread = 180 })
			Fx.shake(0.25) Sound.play("land", 1.6, 0.6) end },
		{ 3.5, function(c) Kit.snow(c, 0.8, 0, 5, 0.8, 7) end }, { 3.86, function(c) Kit.snow(c, -0.8, 0, 5, 0.8, 7) end },
		{ POP, function(c) Sound.play("click", 0.7, 0.7) Kit.snow(c, 0, Z + 0.8, 7, 0.9, 8) end }, { POP + 0.14, function(c) Kit.snow(c, 0, 1.4, 10, 1.1, 9) end }, { LICK + 0.02, function() Sound.voice("leaf_pangolin", "puff", nil, 0.4) end }, { 6.4, function() Sound.voice("leaf_pangolin", "soft", nil, 0.25) end },
	},
}

local LINKS, LONG = 8, 1.12
function WAY.idle(c: Cuddle.Scene, v: any, u: number)
	Kit.wait(c, v, u, { R = V3(0.3, -1.6, 0.0), L = V3(0.3, -1.6, 0.0), bob = 0.12, hz = 1.4, sway = 0.12 })
end
function WAY.begin(c: Cuddle.Scene)
	local own = c.own
	own.pot, own.links = Props.new(c, "treat_honey"), {}
	for i = 1, LINKS do
		own.links[i] = Props.new(c, "treat_tongue")
	end
end
-- Язык: от зубов до кончика по дуге, sag провисает, wave бежит по нему.
local function tongue(c: Cuddle.Scene, a: Vector3, b: Vector3, sag: number, wave: number, side: Vector3)
	local mid = (a + b) / 2 - V3(0, 2 * sag, 0)
	local function spot(u: number): Vector3
		return a:Lerp(mid, u):Lerp(mid:Lerp(b, u), u) + V3(0, wave * sin(u * 9 - c.t * 30) * u * (1 - u) * 4, 0)
	end
	for i, o in c.own.links do
		local p, q = spot((i - 1) / LINKS), spot(i / LINKS)
		local y = q - p
		if y.Magnitude < 0.02 then
			Props.hide(o)
			continue
		end
		local wide = 1.15 - 0.3 * i / LINKS
		Props.put(o, CFrame.fromMatrix(p, (side - y.Unit * side:Dot(y.Unit)).Unit, y.Unit), V3(wide, y.Magnitude * 1.12 / LONG, wide))
	end
end
local NOSED = CFrame.Angles(pi / 2 - 0.38, 0, 0) -- горловиной на морду, вдоль неё
function WAY.also(c: Cuddle.Scene, t: number)
	local own: any, base: CFrame = c.own, c.base
	local left, right, head = Props.palm(c, "Left"), Props.palm(c, "Right"), c.doll.at.Head
	local mouth = CF(Cuddle.on(c, "Head", V3(0, 2.72, -2.95))) * head.Rotation
	local snout = CF(Cuddle.on(c, "Head", V3(0, 2.9, -2.8))) * head.Rotation * NOSED
	local held = if left and right then CF((left.Position + right.Position) / 2 + V3(0, 0.1 - 0.75 * ease((t - 5.0) / 0.35), 0)) * base.Rotation * CFrame.Angles(0.35 + 0.85 * hill(t, SHOOT - 0.2, SHOOT, 5.1, 5.3), 0, 0) else nil -- наклонён к зверю
	local pot: CFrame? = held
	if t < YANK then
		own.last = held or own.last
		if not held then
			pot = nil
		end
	elseif t < POP and own.last then
		-- Язык прилип ко дну: горшок уезжает за ним и садится на морду.
		own.from = own.from or base:ToObjectSpace(own.last)
		local u = math.clamp((t - YANK) / (THUNK - YANK), 0, 1)
		local from: CFrame = base * own.from
		pot = from:Lerp(snout, u * u)
	elseif held then
		own.back = own.back or held:ToObjectSpace(snout)
		pot = held * (own.back :: CFrame):Lerp(CFrame.identity, ease((t - POP) / 0.2))
	else
		pot = nil
	end
	if pot then
		Props.put(own.pot, pot, BIG)
	else
		Props.drop(own.pot)
	end
	-- Где кончик языка.
	local tip: Vector3?, sag, wave = nil, 0, 0
	local skull = c.man and (c.double :: any).model.Head.CFrame
	if t > 0.95 and t < 1.3 then -- пробует воздух
		tip = mouth * V3(0.25 * sin((t - 0.95) * 18), -0.3, -1.3 * hill(t, 0.95, 1.08, 1.18, 1.3))
	elseif t > SHOOT and t < THUNK and pot then
		local out = ease((t - SHOOT) / 0.12)
		tip = mouth.Position:Lerp((pot * CF(0, 0.35, 0)).Position, out)
		sag, wave = 0.12 * hill(t, SHOOT + 0.1, SHOOT + 0.3, YANK - 0.1, YANK), 0.16 * hill(t, SHOOT + 0.1, SHOOT + 0.2, YANK - 0.1, YANK)
	elseif t > LICK and t < 6.08 and skull then
		-- Через всё лицо, от подбородка до макушки.
		local k = ease((t - LICK) / 0.1) * (1 - ease((t - 5.94) / 0.14))
		local on = skull * V3(0.1, -0.55 + 1.15 * ease((t - LICK - 0.1) / 0.3), -0.68)
		tip = mouth.Position:Lerp(on, k)
		sag = 0.3 * k
	end
	if tip then
		tongue(c, mouth.Position, tip, sag, wave, base.RightVector)
	else
		for _, o in own.links do
			Props.hide(o)
		end
	end
end
return WAY
