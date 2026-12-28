--!strict
-- Угостить: ночная пантера и рыбина. Гость дразнит, пантера припала, виляет задом и берёт рыбу в прыжке через его голову.
-- Главный миг: пантера распласталась в небе над гостем, пасть сомкнулась на рыбе у поднятой руки. Потом гость пересчитывает пальцы, а из пасти торчит хвост.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local MAIN: any = require(script.Parent.Panther)
local K, OF = MAIN.kit, MAIN.of

local V3, CF = Vector3.new, CFrame.new
local sin, pi, max = math.sin, math.pi, math.max
local hill, ease = Cuddle.hill, Cuddle.ease
local BACK = K.BACK
local GO, GRAB, LAND = 2.74, 3.05, 3.6 -- оторвалась, взяла, приземлилась
local FAR, HIGH = -25.5, 3.05
local BIG = 1.3
local MOUTH = V3(0, 6.0, -5.1)

-- Полёт: настоящая парабола, верх чуть позже хвата.
local function fly(t: number): (number, number)
	local u = math.clamp((t - GO) / (LAND - GO), 0, 1)
	return u, HIGH * 4 * u * (1 - u)
end
local body, turn = {
	{ 0, 0, 0, 0 }, { 0.5, 0, 0.05, -0.1 }, { 1.0, 0, 0, -0.1 }, { 1.45, 0, -0.2, 0.1 }, { 1.85, 0, -1.0, 0.75 }, { 2.45, 0, -1.1, 0.95 }, { 2.64, 0, -1.5, 1.35 },
}, {
	{ 0, 0, 0, 0 }, { 0.6, 0.04, 0, 0 }, { 1.0, 0.05, 0, 0 }, { 1.45, -0.05, 0, 0 }, { 1.85, -0.3, 0, 0 }, { 2.45, -0.33, 0, 0 }, { 2.64, -0.2, 0, 0 }, { GO, 0.34, 0, 0 },
}
for i = 0, 10 do
	local t = GO + (LAND - GO) * i / 10
	local u, y = fly(t)
	table.insert(body, { t, 0.25 * sin(pi * u), y - 0.5 * (1 - u) ^ 6 - 0.2 * u ^ 8, 0.2 + (FAR - 0.2) * u, snap = i == 10 or nil })
	if i > 0 then table.insert(turn, { t, 0.36 - 0.72 * ease(u) - 0.1 * u ^ 6, 0.1 * sin(pi * u), 0.1 * sin(pi * u), snap = i == 10 or nil }) end
end
-- Юз с разворотом: зад заносит, снег веером, встаёт мордой к гостю.
local PATH = { { LAND, 0, FAR, 0 }, { 3.82, 0.4, FAR - 2.6, -0.35 }, { 4.05, 0.9, FAR - 3.6, -1.2 }, { 4.3, 0.9, FAR - 3.6, -2.2 }, { 4.6, 0.2, FAR - 2.6, -2.95 }, { 4.95, 0, FAR - 0.9, -pi }, { 5.35, 0, FAR + 0.6, -pi } }
local function low(t: number): number return -1.2 * hill(t, LAND - 0.02, LAND + 0.17, 3.85, 4.25) - 0.18 * hill(t, 4.8, 5.1, 9, 10) - 0.5 * ease((t - 6.2) / 0.5) end
Kit.trail(body, turn, PATH, LAND + 0.06, 5.35, BACK, low)
for _, t in { 5.7, 6.2, 6.7, 7.2, 8.6 } do
	local z = FAR + 0.6 + 0.9 * ease((t - 6.1) / 0.6)
	table.insert(body, { t, 0, low(t), z - 2 * BACK }) table.insert(turn, { t, -0.1 * ease((t - 6.1) / 0.6), -pi, 0 })
end
local feet = Kit.legs()
for name, keys in feet do
	local fore, s = string.sub(name, 4, 4) == "F", if string.sub(name, -1) == "L" then -1 else 1
	local late = if s > 0 then 0.03 else 0
	if fore then
		-- Припала: передние лапы шагнули вперёд, перебирают снег.
		table.insert(keys, { 1.45 + 2 * late, "s", 0, 0, 0 })
		table.insert(keys, { 1.72 + 2 * late, "s", 0.25 * s, -1.0, 0, lift = 0.5 })
		table.insert(keys, { (if s > 0 then 2.05 else 2.25), "s", 0.25 * s, -1.0, 0 })
		table.insert(keys, { (if s > 0 then 2.22 else 2.42), "s", 0.25 * s, -1.15, 0, lift = 0.45 })
		table.insert(keys, { GO - 0.12 + late, "s", 0.25 * s, -1.15, 0 })
		table.insert(keys, { GO + 0.12 + late, "Body", 1.15 * s, 3.0, -4.6, pitch = -1.1 })
		table.insert(keys, { GRAB + 0.02 + late, "Body", 1.75 * s, 2.7, -3.3, pitch = -1.3 })
		table.insert(keys, { GRAB + 0.11 + late, "Body", 2.0 * s, 3.1, -4.2, pitch = -1.1 })
		table.insert(keys, { GRAB + 0.26 + late, "Body", 1.4 * s, 2.6, -5.0, pitch = -0.7 })
		table.insert(keys, { LAND - 0.15 + late, "Body", 1.1 * s, 2.2, -5.0, pitch = 0.1 })
		table.insert(keys, { LAND - 0.02 + late, "s", 0.2 * s, FAR - 1.4, 0 })
	else
		table.insert(keys, { GO + 0.03 + late, "s", 0, 0, 0 })
		table.insert(keys, { GO + 0.2 + late, "Body", 1.0 * s, 2.2, 6.9, pitch = -1.5 })
		table.insert(keys, { GRAB + 0.12 + late, "Body", 1.0 * s, 3.0, 6.6, pitch = -1.6 })
		table.insert(keys, { GRAB + 0.32 + late, "Body", 1.0 * s, 3.2, 4.0, pitch = -0.7 })
		table.insert(keys, { LAND - 0.02 + late, "Body", 1.0 * s, 3.1, 1.2, pitch = 0.45 })
		table.insert(keys, { LAND + 0.12 + late, "s", 0.25 * s, FAR - 0.6, 0 })
	end
	-- Юз: лапы пашут снег вместе с телом, это торможение.
	table.insert(keys, { 3.82, "s", 0.4, FAR - 2.6, -0.3 })
end
Kit.walk(feet, PATH, 3.86, 5.35, 0.36, 0.55)
Kit.stand(feet, 6.1)
Kit.step(feet, 6.35, 0, FAR + 1.5, -pi, 0.5)

local FLY, SOAR, HUG = { 0, -0.1, -0.05 }, { 0.05, -0.35, -0.5 }, { 0, -0.1, 0.05 }
local bones = Kit.chain(K.NAMES, 0.04, {
	{ 0, K.REST }, { 0.35, K.REST, V3(0.08, 0, 0.12) }, { 0.9, { 0.05, 0.15, 0.1 } }, { 1.5, { 0, 0.05, 0.1 } }, { 1.9, { 0.05, 0.1, 0.22 } }, { 2.5, { 0.05, 0.1, 0.22 } }, { 2.66, { 0.0, -0.2, 0.3 } },
	{ GO + 0.08, FLY }, { GRAB - 0.05, SOAR }, { GRAB, { -0.05, -0.8, -0.3 }, snap = true }, { GRAB + 0.18, { 0.1, 0.1, 0.1 } }, { LAND - 0.05, HUG }, { LAND + 0.12, { -0.1, -0.35, -0.2 } }, { 3.95, { 0.05, 0.1, 0.1 }, V3(0, 0.3, 0) },
	{ 4.4, { 0.05, 0.2, 0.05 }, V3(0, 0.35, 0) }, { 4.95, { 0.05, 0.25, 0.05 } }, { 6.1, { 0, 0.15, 0.05 } }, { 6.65, { -0.05, -0.5, 0.35 } }, { 7.1, { -0.05, -0.55, 0.35 } }, { 8.6, { -0.05, -0.55, 0.35 } },
})
Kit.ears(bones, "EarL", "EarR", { { 0, 0, 0, 0 }, { 0.45, 0, -0.1, 0.35 }, { 1.6, 0, -0.1, 0.35 }, { 1.9, 0, 0.25, -0.2 }, { 2.6, 0, 0.35, -0.4 }, { GRAB, 0, 0.4, -0.6 }, { 3.9, 0, 0.1, 0 }, { 4.5, 0, -0.1, 0.3 }, { 6.1, 0, 0.2, 0 }, { 8, 0, 0.3, -0.2 } })
bones.Jaw = { { 0, 0 }, { 1.0, 0 }, { 1.3, -0.14 }, { 1.8, -0.1 }, { GO, -0.12 }, { GRAB - 0.16, -0.75 }, { GRAB - 0.03, -0.85 }, { GRAB + 0.03, -0.28, snap = true }, { 5.2, -0.26 }, { 8, 0 } }

local LOOK: { Cuddle.Key } = {}
local WAY: Cuddle.Way = {
	id = "night_panther", long = 7.5, of = OF, spot = V3(0, -17.5, pi), quick = { { 1.6, 3.95 } },
	-- Замедление только на хвате.
	warp = { { 0, 0 }, { 2.86, 2.86 }, { 2.98, 2.955 }, { 3.32, 3.08 }, { 3.45, 3.185 }, { 7.765, 7.5 } },
	body = body, turn = turn, bones = bones, feet = feet,
	look = LOOK, lookK = { { 0, 0 }, { 0.45, 0 }, { 0.8, 0.85 }, { 2.5, 0.9 }, { 2.68, 0.5 }, { GO, 0 }, { 5.0, 0 }, { 5.4, 0.5 }, { 6.1, 0.4 }, { 6.5, 0 }, { 8, 0 } },
	eyes = { { 0, 0 }, { 5.55, 0 }, { 5.62, 1 }, { 5.95, 1 }, { 6.02, 0 }, { 8, 0 } },
	man = {
		at = { { 0, 0.3, -0.04, -17.2 }, { 1.0, 0.1, -0.04, -13.1 }, { 1.5, 0.1, -0.02, -12.9 }, { 2.3, 0.1, 0.02, -12.9 }, { 2.62, 0.1, 0.1, -12.95 }, { GRAB, 0.1, 0.1, -13 }, { GRAB + 0.08, 0.1, -0.65, -13.1 }, { 3.24, 0.1, -1.05, -13.2 }, { 3.85, 0.1, -1.05, -13.2 }, { 4.2, 0.1, -0.2, -13.2 }, { 4.6, 0.1, -0.05, -13.3 }, { 5.9, 0.1, -0.05, -13.5 }, { 6.3, 0.1, -0.1, -14.6 }, { 6.7, 0.1, -0.12, -15.0 }, { 8, 0.1, -0.12, -15.0 } },
		turn = { { 0, -0.1, pi - 0.1, 0 }, { 1.0, 0.03, pi, 0 }, { 1.5, 0.06, pi - 0.12, 0.06 }, { 1.95, 0.05, pi + 0.12, -0.08 }, { 2.35, 0.06, pi - 0.08, 0.06 }, { GRAB, 0.12, pi, 0 }, { GRAB + 0.12, 0.3, pi + 0.1, 0 }, { 3.35, -0.35, pi + 0.3, 0 }, { 3.7, -0.35, pi + 0.8, 0 }, { 4.2, -0.05, 2 * pi - 0.2, 0 }, { 4.6, 0, 2 * pi, 0 }, { 5.2, 0, 2 * pi - 0.45, 0 }, { 6.0, 0, 2 * pi - 0.5, 0 }, { 6.6, -0.14, 2 * pi - 0.5, 0 }, { 8, -0.14, 2 * pi - 0.5, 0 } },
		chest = { { 0, -0.1, 0, 0 }, { 0.8, 0.05, 0.3, 0 }, { 1.5, 0.1, -0.2, 0.05 }, { 1.95, 0.1, 0.2, -0.05 }, { 2.4, 0.12, -0.15, 0.05 }, { GRAB, 0.2, 0, 0 }, { GRAB + 0.12, 0.35, -0.35, 0 }, { 3.35, -0.4, 0, 0 }, { 3.8, -0.4, 0, 0 }, { 4.4, -0.12, 0, 0 }, { 5.6, -0.12, 0.05, 0 }, { 5.85, 0.1, 0, 0 }, { 6.6, -0.1, 0, 0 }, { 8, -0.08, 0, 0 } },
		nod = { { 0, 0, 0, 0 }, { 1.5, 0, 0, 0.12 }, { 2.0, 0, 0, -0.12 }, { 2.6, 0.1, 0, 0 }, { GRAB, 0.35, 0, 0 }, { 3.3, -0.5, 0, 0 }, { 3.85, -0.35, 0, 0 }, { 4.3, -0.2, 0, 0 }, { 5.0, -0.25, 0, 0.15 }, { 5.45, -0.25, 0, -0.15 }, { 5.8, 0.1, 0, 0 }, { 8, 0, 0, 0.12 } },
		gaze = { { 0.3, "Head", 0, 7, -5, hold = 2.6 }, { 4.05, "r", 0.0, 0.1, -1.2, hold = 1.3 }, { 5.75, "Head", 0, 7, -5, hold = 2.5 } },
		R = {
			{ 0, "r", 0.05, -1.35, 0.72, hold = 0.3 }, { 0.55, "r", 0.85, -1.0, -0.2 }, { 0.8, "r", 0.6, 0.1, -1.25 }, { 1.1, "r", 0.35, 1.5, -0.6 }, { 1.5, "r", 0.95, 1.35, -0.4 }, { 1.95, "r", -0.35, 1.5, -0.6 }, { 2.35, "r", 0.7, 1.55, -0.35 }, { 2.66, "r", 0.3, 1.75, -0.3 }, { GRAB, "r", 0.3, 1.8, -0.15 },
			{ GRAB + 0.1, "r", 0.55, 1.35, 1.0 }, { 3.3, "h", 0.5, 0.5, 0.05, hold = 0.55 }, { 4.25, "r", -0.1, 0.05, -1.3, hold = 0.45 }, { 4.95, "r", 0.0, 0.15, -1.2, hold = 0.35 }, { 5.6, "r", 0.9, 0.2, -0.9 }, { 5.85, "r", 0.95, 0.25, -0.85 }, { 6.45, "r", -0.1, -0.45, -1.55, hold = 1 }, { 8, "r", -0.1, -0.45, -1.5 },
		},
		L = {
			{ 0, "l", 0.3, -1.85, 0.1 }, { 0.9, "l", 0.55, -1.35, -0.2 }, { 1.4, "l", 0.62, -1.3, 0.05, hold = 1 }, { GRAB, "l", 0.9, -0.9, -0.3 }, { GRAB + 0.1, "l", 1.35, 0.1, -0.4 }, { 3.34, "h", -0.5, 0.5, 0.05, hold = 0.5 }, { 4.3, "l", 0.5, -1.2, -0.6 }, { 4.75, "l", 0.0, 0.0, -1.3, hold = 0.45 }, { 5.6, "l", 0.9, 0.15, -0.9 }, { 5.85, "l", 0.95, 0.2, -0.85 }, { 6.5, "l", 0.35, -1.7, -0.2 }, { 8, "l", 0.35, -1.7, -0.2 },
		},
	},
	show = { 20, 21 }, firm = true, leave = { { GO - 0.1, 5.35, nil :: any, 5.35 } },
	room = { V3(0, 3.5, -4), V3(0, 3, -18), V3(0, 4, -24), V3(0, 4.5, -29) },
	cam = {
		{ 0, 16.5, 4.6, -10, -0.4, 4.7, -10.8, 54 }, { 0.9, 15, 4.4, -9.6, -0.4, 5.0, -9, 53 }, { 1.9, 12.6, 3.0, -12.5, -0.6, 4.9, -7.4, 54 }, { 2.6, 12, 2.0, -18.5, -1, 5.4, -7.2, 56 }, { GRAB, 11.6, 1.7, -18.8, 0, 7.0, -11.2, 58 }, { 3.3, 12.6, 1.9, -22.5, 0, 6.2, -16, 60 }, { 3.65, 15.5, 3.2, -24.5, 0, 4.4, -22.5, 57 },
		{ 4.05, 17, 4.4, -23, 0, 4.4, -24.8, 58 }, { 4.5, 15.5, 5.0, -19.5, 0, 4.3, -21.8, 55 }, { 5.0, 12.6, 5.0, -17.4, -0.3, 4.5, -19.8, 53 }, { 5.8, 11.4, 5.0, -17.4, -0.2, 4.4, -19, 52 }, { 6.6, 10.6, 5.0, -18.4, 0, 4.2, -18.4, 50 }, { 7.6, 10.2, 5.0, -18.6, 0, 4.2, -18.3, 49 },
	},
	live = function(c, v, t)
		-- Виляет задом перед прыжком: всё чаще.
		local wig = hill(t, 1.75, 1.95, 2.5, 2.62)
		local a = sin((t - 1.75) * (15 + 5 * (t - 1.75)))
		v.turn += V3(0, 0.1 * wig * a, 0.07 * wig * a)
		v.body += V3(0.32 * wig * a, 0, 0)
		v.add("Chest", 0, -0.1 * wig * a, 0) v.add("Neck", 0, -0.05 * wig * a, 0)
		local fl = hill(t, GO - 0.05, GO + 0.15, LAND - 0.1, LAND + 0.15)
		for i, s in { "L", "R" } do
			local k = if s == "L" then 1 else -1
			local slow = sin(t * 2 + i) * (1 - fl)
			v.add(`Tail{s}1`, 0.06 * slow - 0.5 * fl + 0.35 * wig, 0.16 * slow * k + 0.25 * k * hill(t, 3.7, 3.95, 4.5, 4.9), 0)
			v.add(`Tail{s}2`, -0.25 * fl + 0.1 * wig, 0.35 * wig * sin(t * 9 + i * 1.6), 0)
			v.add(`Tail{s}3`, -0.15 * fl - 0.3 * wig * max(0, sin(t * 13 + i)), 0.5 * wig * sin(t * 9 + i * 1.6 - 0.8), 0)
		end
		-- Жуёт, втягивает хвост рыбы, облизывается.
		local chew = hill(t, 5.0, 5.15, 5.5, 5.6)
		v.add("Jaw", 0.12 * chew * sin(t * 24), 0, 0) v.add("Head", 0.05 * chew * sin(t * 24), 0, 0.06 * chew * sin(t * 12))
		local gulp = hill(t, 5.58, 5.66, 5.72, 5.9)
		v.add("Head", 0.35 * gulp, 0, 0) v.add("Neck", 0.15 * gulp, 0, 0)
		v.add("Head", 0, 0.05 * hill(t, 6.6, 6.8, 7.3, 7.6) * sin(t * 22), 0)
		-- Приземление отдаётся в спине.
		v.body += V3(0, -0.25 * hill(t, LAND, LAND + 0.06, LAND + 0.08, LAND + 0.3), 0)
		-- Гость сжался: дрожь.
		local fear = hill(t, 3.3, 3.4, 3.8, 4.0)
		v.man.at += V3(0.04 * fear * sin(t * 70), 0, 0)
		-- Пальцы на месте: рука вертится.
		v.man.at += V3(0, 0.12 * max(0, sin((t - 5.6) * 11)) * hill(t, 5.6, 5.66, 5.8, 5.92), 0)
	end,
	cues = {
		{ 0.5, function() Sound.play("bo_growl", 1.3, 0.2) end },
		{ 1.75, function(c) Kit.snow(c, -1.2, -4, 4, 0.7, 6) Kit.snow(c, 1.2, -4, 4, 0.7, 6) end },
		{ GO, function(c) Kit.snow(c, -1.2, 3.4, 12, 1.3, 14) Kit.snow(c, 1.2, 3.4, 12, 1.3, 14) Sound.play("bo_breath", 0.9, 0.5) end },
		{ GRAB, function(c) K.spark(c, "Head", V3(0, 6, -5.4), 12) Fx.burst(CF(Cuddle.on(c, "Head", MOUTH)), 10, { color = Color3.fromHex("DFF4FF"), color2 = Color3.fromHex("9FDCFF"), size = 0.4, life = 0.6, speed = 9, gravity = 20, spread = 180 }) Sound.play("land", 1.6, 0.5) end },
		{ LAND, function(c) Kit.snow(c, 0, FAR - 3.5, 18, 1.6, 15) Sound.play("land", 0.9, 0.6) Fx.shake(0.4) end },
		{ LAND + 0.1, function(c) Kit.snow(c, 0, FAR - 1, 14, 1.4, 15) end }, { LAND + 0.2, function(c) Kit.snow(c, -0.6, FAR - 6, 16, 1.5, 15) end }, { LAND + 0.32, function(c) Kit.snow(c, -0.8, FAR - 6.5, 14, 1.4, 13) end },
		{ 5.62, function() Sound.play("click", 0.8, 0.4) end }, { 6.75, function(c) Kit.puff(c, "Head", V3(0, 6.2, -6), V3(0, 3.6, -15), 6, 0.45, 5) Sound.play("sneeze", 1.4, 0.3) end },
	},
}
-- Голова идёт за рыбой: та же дорожка, что у руки, чуть позже.
for _, k in WAY.man.R do
	if k[1] > 0.4 and k[1] < GRAB then table.insert(LOOK, { k[1] + 0.07, "r", k[3], k[4] + 1.3, k[5] }) end
end
table.insert(LOOK, 1, { 0, "r", 0, 0, 0 })
table.insert(LOOK, { 4, "h", 0, 0, 0 }) table.insert(LOOK, { 8, "h", 0, 0, 0 })


function WAY.begin(c: Cuddle.Scene)
	c.own.fish = Props.new(c, "treat_fish")
	local list = {}
	Props.spray(list, GO, 0, 3.6, 0, 1, 10, 13, 0.6)
	Props.spray(list, LAND - 0.02, 0, FAR - 4.5, 0.25, -1, 16, 17, 0.75, 2)
	Props.spray(list, LAND + 0.18, 0.6, FAR - 6, 0.9, -0.6, 16, 17, 0.8, 2)
	Props.spray(list, LAND + 0.4, 1, FAR - 6, 1, 0, 12, 13, 0.65, 2.2)
	Props.bits(c, list)
end
function WAY.also(c: Cuddle.Scene, t: number)
	local own = c.own
	local head = c.doll.at.Head
	local mouth = CF(Cuddle.on(c, "Head", MOUTH)) * head.Rotation
	if t < GRAB then
		local hand = Props.palm(c, "Right")
		if not hand then
			Props.drop(own.fish)
			return
		end
		-- В руке: держит за хвост, рыба продолжает предплечье.
		own.last = CFrame.fromMatrix((hand * CF(0, -0.12, 0)).Position, -hand.RightVector, -hand.UpVector) * CF(0, -0.12, 0)
		Props.put(own.fish, own.last, BIG)
		if t > GRAB - 0.2 then
			local m, f = c.base:PointToObjectSpace(mouth.Position), c.base:PointToObjectSpace(own.last * V3(0, 2.2 * BIG, 0))
			own.note = string.format("%.2f пасть %.2f %.2f %.2f рыба %.2f %.2f %.2f", t, m.X, m.Y, m.Z, f.X, f.Y, f.Z)
		end
		return
	end
	own.rel = own.rel or mouth:ToObjectSpace(own.last or mouth)
	-- В пасти: голова рыбы внутри, хвост торчит вперёд. Потом втягивается.
	local eat = ease((t - 5.56) / 0.16)
	local swing = 0.22 * math.exp(-3 * (t - GRAB)) * sin((t - GRAB) * 22) + 0.12 * hill(t, 5.0, 5.15, 5.5, 5.6) * sin(t * 24)
	local goal = CFrame.Angles(pi / 2 + 0.2 + swing, 0, 0) * CF(0, -2.2 + 2.5 * eat, 0)
	Props.put(own.fish, mouth * (own.rel :: CFrame):Lerp(goal, ease((t - GRAB) / 0.12)), if eat >= 1 then 0.02 else V3(1 - 0.3 * eat, 1 - 0.45 * eat, 1 - 0.3 * eat) * BIG)
end
return WAY
