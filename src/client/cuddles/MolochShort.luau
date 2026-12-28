--!strict
-- Молох, короткие встречи. Игра в «тише едешь», где водит игрок. И соревнование по отжиманиям, где побеждают одной лапой.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local FULL = require(script.Parent.Moloch) :: Cuddle.Way
local OF = FULL.of

local V3 = Vector3.new
local sin, pi, max = math.sin, math.pi, math.max
local hill = Cuddle.hill
local NAMES = { "Chest", "Neck", "Head", "Hump" }

-- Тише едешь: крадётся рывками, пока игрок считает. Обернулся, и молох уже камень на трёх лапах. А в последний раз нос оказался у самого лица.
local P, SIT = -12.6, -15.7
local SPIN1, SPIN2, SPIN3, OUT = 1.8, 2.75, 3.62, 3.9
local LAND = OUT + 0.36
local SNEAK: { any } = { { 0, 0, 0, 0 }, { 0.7, 0, 0, 0 }, { 0.92, 0, -1.3, 0 }, { 1.06, 0, -1.0, 0 }, { 1.28, 0, -2.4, 0 }, { 1.42, 0, -2.1, 0 }, { 1.66, 0, -3.4, 0 }, { SPIN2, 0, -3.4, 0 }, { 2.95, 0, -4.9, 0 }, { 3.05, 0, -4.7, 0 }, { 3.3, 0, -6.5, 0 }, { 9, 0, -6.5, 0 } }
local paws = Kit.legs()
Kit.walk(paws, SNEAK, 0.7, 1.62, 0.27, 0.6)
for name, keys in paws do
	if name == "LegFL" then -- застыл с поднятой лапой
		table.insert(keys, { 1.72, "s", 0, -3.4, 0 })
		table.insert(keys, { SPIN1 + 0.06, "Body", -2.2, 2.0, -2.7, pitch = -0.5 })
		table.insert(keys, { SPIN2 - 0.1, "Body", -2.2, 2.0, -2.7, pitch = -0.5 })
		table.insert(keys, { SPIN2, "s", 0, -3.4, 0 })
	end
end
Kit.walk(paws, SNEAK, SPIN2, 3.3, 0.24, 0.6)
local crawl: { any } = {}
for _, k in SNEAK do
	table.insert(crawl, { k[1], 0, if k[1] < 0.7 then 0 elseif k[1] < 3.3 then -0.55 else -0.15, k[3] })
end
local HUSH, STONE = { -0.05, -0.12, 0, 0 }, { 0.04, 0.06, 0.12, 0.05 }
local SNEAKER: Cuddle.Way = {
	id = "sand_moloch", long = 5.3, come = 0.5, of = OF, spot = V3(-1.5, -17, 0), quick = { { SPIN1 - 0.1, SPIN1 + 0.15 }, { SPIN3, LAND } }, leave = { { 0.6, 5.3, nil :: any, 5.3 } },
	body = crawl,
	turn = { { 0, 0 }, { 0.7, 0 }, { 0.92, -0.06, 0, 0.07 }, { 1.06, 0.04, 0, 0 }, { 1.28, -0.06, 0, -0.07 }, { 1.42, 0.04, 0, 0 }, { 1.64, -0.05, 0, 0.05 }, { SPIN1 + 0.04, 0.02, 0, -0.1 }, { SPIN2 - 0.05, 0.02, 0, -0.1 }, { 2.95, -0.06, 0, 0.07 }, { 3.05, 0.03 }, { 3.3, -0.05 }, { 3.5, 0 }, { 6, 0 } },
	bones = Kit.chain(NAMES, 0.03, {
		{ 0, { 0, 0.05, 0.05, 0 } }, { 0.5, { 0.05, 0.1, 0.05, 0 }, V3(0.05, 0, 0) }, { 0.7, HUSH }, { 0.92, { -0.05, -0.2, -0.1, 0 } }, { 1.06, HUSH }, { 1.28, { -0.05, -0.2, -0.1, 0 } }, { 1.42, HUSH }, { 1.66, { -0.05, -0.2, 0, 0 } },
		{ SPIN1 + 0.05, STONE }, { SPIN2 - 0.1, STONE }, { 2.95, { -0.05, -0.2, -0.1, 0 } }, { 3.05, HUSH }, { 3.3, { -0.02, -0.02, 0.05, 0 } }, { 3.55, { 0, 0.08, -0.1, 0 } }, { OUT, { 0, 0.05, -0.12, 0 } }, { OUT + 0.18, { 0.05, 0.25, 0.1, -0.2 } }, { LAND + 0.1, { 0, 0.05, -0.2, 0.1 } }, { 4.75, { 0, 0, -0.1, 0 } }, { 5.3, { 0, 0.02, -0.12, 0 } }, { 6, { 0, 0.02, -0.12, 0 } },
	}),
	feet = paws,
	eyes = { { 0, 0 }, { 6, 0 } },
	man = {
		at = { { 0, -1.5, -0.03, -17 }, { 0.42, 0, -0.08, P }, { SPIN1, 0, -0.05, P }, { SPIN1 + 0.22, 0, -0.3, P }, { 2.5, 0, -0.12, P }, { SPIN2, 0, -0.05, P }, { SPIN3, 0, -0.05, P }, { SPIN3 + 0.16, 0, -0.1, P }, { OUT - 0.04, 0, -0.45, P }, { OUT + 0.16, 0, 0.95, P - 1.6 }, { LAND, 0, -1.6, SIT, snap = true } :: any, { 6, 0, -1.6, SIT } },
		turn = { { 0, -0.12, pi - 0.1, 0 }, { 0.42, 0, pi, 0 }, { 0.68, 0, 2 * pi, 0 }, { SPIN1 - 0.08, 0.02, 2 * pi, 0 }, { SPIN1 + 0.12, 0, 2.72 * pi, 0 }, { 2.5, -0.08, 2.68 * pi, 0 }, { SPIN2, 0, 4 * pi, 0 }, { SPIN3, 0, 4 * pi, 0 }, { SPIN3 + 0.17, 0, 4.9 * pi, 0 }, { OUT, -0.05, 4.9 * pi, 0 }, { OUT + 0.16, 0.25, 4.85 * pi, 0 }, { LAND, 0.2, 4.78 * pi, 0 }, { 4.7, 0.08, 4.72 * pi, 0 }, { 6, 0.08, 4.72 * pi, 0 } },
		chest = { { 0, -0.05 }, { 0.7, 0 }, { SPIN1 - 0.1, 0, -0.35 }, { SPIN1 + 0.2, -0.12, 0.2 }, { 2.2, -0.2, 0.2 }, { 2.5, -0.15, 0 }, { SPIN3 - 0.05, 0, -0.35 }, { SPIN3 + 0.2, 0 }, { OUT + 0.14, 0.2 }, { LAND, -0.25 }, { 4.7, 0.05 }, { 6, 0 } },
		nod = { { 0, 0.05 }, { 0.75, -0.05 }, { SPIN1 - 0.1, 0.05 }, { SPIN1 + 0.2, 0, 0, 0 }, { 2.05, 0.05, 0, 0.28 }, { 2.4, 0.05, 0, -0.2 }, { 2.8, 0 }, { SPIN3 + 0.2, 0 }, { OUT + 0.14, 0.3 }, { LAND + 0.05, -0.2 }, { 4.7, 0.1, 0, 0.1 }, { 6, 0.05, 0, -0.1 } },
		gaze = { { SPIN1 + 0.1, "Head", 0, 3.4, -3, hold = 0.55 }, { SPIN3 + 0.15, "Head", 0, 3.2, -3.4, hold = 1 }, { 4.95, "w", -8, 4, -20, hold = 2 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.35 }, { 0.72, "h", 0.3, 0.12, -0.72, n = V3(0, 0, -1), up = 0.05, hold = 0.55 }, { 1.5, "r", 0.6, -0.5, -0.9 }, { SPIN1 - 0.05, "r", 0.6, -0.4, -0.9 }, { SPIN1 + 0.17, "r", 0.05, 0.15, -1.55, hold = 0.45 }, { 2.62, "r", 0.6, -1.2, -0.5 }, { 2.88, "h", 0.3, 0.12, -0.72, n = V3(0, 0, -1), up = 0.05, hold = 0.3 }, { 3.45, "r", 0.6, -0.5, -0.9 }, { SPIN3 + 0.2, "r", 0.7, -0.9, -0.5 }, { OUT + 0.12, "r", 1.3, 1.0, -0.1 }, { LAND + 0.04, "r", 0.7, -1.1, 0.55 }, { 6, "r", 0.7, -1.1, 0.55 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.35 }, { 0.72, "h", -0.3, 0.12, -0.72, n = V3(0, 0, -1), up = 0.05, hold = 0.85 }, { SPIN1 - 0.05, "l", 0.7, -0.6, -0.7 }, { SPIN1 + 0.2, "l", 0.75, -1.25, 0.05, hold = 0.45 }, { 2.62, "l", 0.6, -1.2, -0.5 }, { 2.88, "h", -0.3, 0.12, -0.72, n = V3(0, 0, -1), up = 0.05, hold = 0.5 }, { SPIN3 + 0.2, "l", 0.7, -0.9, -0.5 }, { OUT + 0.14, "l", 1.3, 0.9, -0.1 }, { LAND + 0.06, "l", 0.7, -1.1, 0.55 }, { 4.6, "l", 0.7, -1.1, 0.55 }, { 4.85, "h", -0.55, 0.62, -0.25, n = V3(-0.3, 0.9, 0), up = 0.05, hold = 2 },
		},
		seat = { { OUT + 0.1, 0 }, { LAND - 0.02, -1 }, { 9, -1 } }, air = { { OUT, LAND + 0.03, 0.15 } },
	},
	cam = {
		{ 0, -13, 4.8, -17.5, 0, 3.7, -8, 57 }, { 0.8, -11.5, 4.6, -15.5, 0, 3.6, -8.6, 53 }, { 1.7, -11, 4.5, -14.8, 0, 3.6, -9, 52 }, { SPIN2, -11, 4.5, -15.4, 0, 3.6, -9.6, 50 }, { 3.5, -10.6, 4.4, -16.8, 0, 3.5, -10.6, 50 }, { LAND, -10, 4.4, -20, 0, 3.1, -11, 50 }, { 5.3, -9.6, 4.2, -20.4, 0, 3, -11.2, 48 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		-- Считает, кивая на каждый счёт.
		local count = hill(t, 0.75, 0.85, 1.6, 1.7) + hill(t, 2.9, 2.95, 3.4, 3.5)
		v.man.nod += V3(0.13 * count * sin(t * 15), 0, 0)
		v.man.at += V3(0, -0.05 * count * (1 + sin(t * 15)), 0)
		-- Держит равновесие на трёх лапах: чем дольше, тем сильнее шатает.
		local hold = hill(t, SPIN1 + 0.1, SPIN2 - 0.25, SPIN2 - 0.15, SPIN2 - 0.05)
		v.turn += V3(0, 0, 0.09 * hold * sin(t * 17))
		v.add("Tail", 0, 0.35 * hold * sin(t * 17 + 1), 0)
		v.add("Tail3", 0, 0.3 * hold * sin(t * 17), 0)
		-- Поймал: виляет всем хвостом и приплясывает.
		local joy = hill(t, OUT + 0.1, OUT + 0.3, 5.4, 6)
		v.add("Tail", 0, 0.5 * joy * sin(t * 15), 0)
		v.add("Tail2", 0, 0.3 * joy * sin(t * 15 - 0.7), 0)
		v.body += V3(0, 0.16 * joy * math.abs(sin(t * 7.5)), 0)
		v.add("Head", 0, 0, 0.16 * joy * sin(t * 7.5))
		v.add("Jaw", -0.35 * hill(t, OUT - 0.05, OUT + 0.02, OUT + 0.2, OUT + 0.35) - 0.12 * joy, 0, 0)
	end,
	cues = {
		{ 0.8, function() Sound.play("click", 1.1, 0.2) end }, { 0.92, function() Sound.play("step", 1.4, 0.2) end }, { 1.2, function() Sound.play("click", 1.2, 0.2) end }, { 1.28, function() Sound.play("step", 1.5, 0.2) end }, { SPIN1, function(c: Cuddle.Scene) Kit.snow(c, 0, P, 5, 0.9, 7) Sound.play("near", 1.3, 0.35) end },
		{ 2.3, function() Sound.play("creak", 1.5, 0.2) end }, { 2.95, function() Sound.play("step", 1.5, 0.25) end }, { 3.3, function() Sound.play("step", 1.3, 0.25) end }, { SPIN3 + 0.12, function(c: Cuddle.Scene) Kit.snow(c, 0, P, 5, 0.9, 7) end },
		{ OUT - 0.02, function() Sound.play("oops", 1.2, 0.4) end }, { OUT + 0.03, function() Sound.voice("sand_moloch", "call", nil, 0.4) end }, { LAND, function(c: Cuddle.Scene) Kit.snow(c, 0, SIT, 12, 1.4, 12) Fx.shake(0.08) Sound.play("land", 1.1, 0.45) end }, { 4.7, function() Sound.voice("sand_moloch", "soft", nil, 0.3) end },
	},
}


-- Отжимания.
local DOWN = { { 0.75, 1 }, { 1.2, 1 }, { 2.05, 1 }, { 2.5, 1 }, { 2.98, 0.9 }, { 3.4, 0.9 } } -- секунды нижних точек
local function press(t: number, from: number, to: number): number -- 0 наверху, 1 внизу
	local k = 0
	for _, d in DOWN do
		if d[1] >= from and d[1] <= to then
			k = max(k, d[2] * hill(t, d[1] - 0.22, d[1], d[1], d[1] + 0.22))
		end
	end
	return k
end
local pump = Kit.legs()
Kit.stand(pump, 2.72)
table.insert(pump.LegFL, { 2.86, "Chest", -2.3, 2.3, 0.2, pitch = -0.6 } :: any) -- вторая лапа за спину
table.insert(pump.LegFL, { 3.72, "Chest", -2.3, 2.3, 0.2, pitch = -0.6 } :: any)
table.insert(pump.LegFL, { 3.95, "s", 0, 0, 0 } :: any)
local HZ, BACK = -9.7, 2.0
local SHOULDER = HZ + 1.8
local FLOP = 3.62
local PUMP: Cuddle.Way = {
	id = "sand_moloch", long = 6, come = 0.6, of = OF, spot = V3(-1.5, -16, 0), quick = { { 1.4, 2.0 }, { 3.4, 3.9 }, { 4.1, 4.6 } }, leave = { { 0.6, 6, nil :: any, 6 } },
	body = { { 0, 0, 0, 0 }, { 0.5, 0, 0.1, 0 }, { 5, 0, 0.1, 0 } }, turn = { { 0, 0 }, { 0.5, 0.04 }, { 2.7, 0.04 }, { 2.9, 0.04, 0, -0.12 }, { 3.7, 0.04, 0, -0.12 }, { 3.95, 0, 0, 0 }, { 4.35, -0.12, 0, 0 }, { 5, -0.12, 0, 0 } },
	bones = Kit.chain({ "Chest", "Neck", "Head" }, 0.03, { { 0, { 0, 0.05, 0.05 } }, { 0.5, { 0, 0.2, 0 } }, { 3.4, { 0, 0.2, 0 } }, { 3.75, { 0, 0, -0.1 }, V3(0, 0, 0.25) }, { 4.05, { 0.05, 0.3, 0.1 } }, { 4.35, { -0.15, -0.35, 0 }, V3(0, 0, 0.15) }, { 4.55, { -0.17, -0.42, 0.05 }, V3(0, 0, -0.1) }, { 5, { -0.15, -0.35, 0 }, V3(0, 0, 0.12) }, { 5.4, { -0.17, -0.42, 0.05 }, V3(0, 0, -0.12) }, { 5.9, { -0.15, -0.35, 0 }, V3(0, 0, 0.12) }, { 7, { -0.15, -0.35, 0 }, V3(0, 0, -0.1) } }),
	feet = pump,
	eyes = { { 0, 0 }, { 4.05, 0 }, { 4.2, 1 }, { 5, 1 } },
	man = {
		at = { { 0, -1.5, -0.03, -16 }, { 0.6, 0, -0.06, HZ }, { 1.4, 0, -0.05, HZ }, { 1.56, 0, -1.1, HZ }, { 1.82, 0, -1.02, HZ }, { FLOP - 0.12, 0, -1.02, HZ }, { FLOP, 0, -1.65, HZ + 0.15, snap = true } :: any, { 4.12, 0, -1.62, HZ + 0.15 }, { 4.35, 0, -0.95, HZ - 0.1 }, { 4.6, 0, -1.6, HZ - 0.2 }, { 7, 0, -1.6, HZ - 0.2 } },
		turn = { { 0, -0.15, pi, 0 }, { 0.6, 0, pi, 0 }, { 1.4, 0, pi, 0 }, { 1.56, -0.75, pi, 0 }, { 1.82, -1.3, pi, 0 }, { 3.2, -1.3, pi, 0 }, { FLOP - 0.12, -1.3, pi, -0.22 }, { FLOP, -1.5, pi, -0.08 }, { 4.12, -1.44, pi, 0 }, { 4.35, -0.5, pi - 0.4, 0 }, { 4.6, 0.12, pi - 0.95, 0 }, { 7, 0.08, pi - 0.95, 0 } },
		chest = { { 0, -0.05 }, { 0.75, 0.1 }, { 1.3, 0.05 }, { 1.56, -0.2 }, { 1.82, 0 }, { FLOP, 0 }, { 4.1, 0.25 }, { 4.6, 0.05 }, { 7, 0.05 } },
		nod = { { 0, 0 }, { 0.75, -0.15 }, { 0.98, 0.1 }, { 1.2, -0.15 }, { 1.4, 0.1 }, { 1.82, 0.1 }, { FLOP, -0.4 }, { 3.95, -0.4 }, { 4.2, 0.35 }, { 4.6, 0.1 }, { 5.2, 0.1, 0, 0.15 }, { 7, 0.1, 0, -0.1 } },
		gaze = { { 0, "Head", 0, 3.4, -3, hold = 3.5 }, { 3.7, "w", 0, 0, -6.5, hold = 0.2 }, { 4.02, "w", -10, 3, -11, hold = 4 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.4 }, { 0.7, "r", 0.15, -0.6, -1.0 }, { 0.98, "r", 0.6, 0.6, -0.9 }, { 1.2, "r", 0.15, -0.6, -1.0 }, { 1.4, "r", 0.5, -0.3, -1.1 }, { 1.62, "w", -1.15, 0.12, SHOULDER, n = V3(0, 1, 0), pole = V3(1, 0.3, 0.2), hold = 1.5 },
			{ 3.36, "r", 0.5, -0.8, 1.0, hold = 0.12 }, { FLOP, "r", 1.4, 0.4, -0.2, hold = 0.4 }, { 4.35, "r", 0.7, -0.9, -0.3 }, { 4.6, "r", 0.75, -1.05, 0.5 }, { 7, "r", 0.75, -1.05, 0.5 },
		},
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.4 }, { 0.75, "l", 0.6, -1.4, 0.3 }, { 1.4, "l", 0.5, -0.3, -1.1 }, { 1.62, "w", 1.15, 0.12, SHOULDER, n = V3(0, 1, 0), pole = V3(-1, 0.3, 0.2), hold = 1.86 }, { FLOP, "w", 1.7, 0.12, SHOULDER + 0.7, n = V3(0, 1, 0), hold = 0.5 }, { 4.4, "l", 0.7, -0.8, -0.7 }, { 4.75, "l", 0.6, 1.0, -0.7 }, { 7, "l", 0.6, 1.05, -0.65 } },
		seat = { { 4.2, 0 }, { 4.6, -1 }, { 9, -1 } },
	},
	cam = {
		{ 0, -15.96, 5.84, -10.11, 0.18, 2.93, -4.43, 59.32 }, { 0.8, -13.61, 4.39, -5.4, 0.68, 4.1, -7.15, 53.42 }, { 1.6, -13.77, 3.4, -4.35, 0.47, 1.96, -4.91, 51.55 }, { 2.35, -10.57, 2.6, -2.75, 0.21, 1.95, -4.73, 61.27 }, { 3.1, -13.37, 1.6, -6.78, -0.24, 1.43, -6.92, 57.66 }, { 3.7, -11.42, 2.9, -9.14, -0.03, 2.29, -6.27, 52.5 }, { 4.7, -10.51, 3.07, -11.52, 0.06, 2.61, -6.84, 52.75 }, { 5.35, -10.03, 3.2, -11.6, 0, 2.6, -6.06, 49.97 }, { 6, -9.6, 3.2, -11.6, 0, 2.6, -6.1, 49 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local he, me = press(t, 0, 9), press(t - 0.05, 2, 3.2) * hill(t, 1.8, 1.85, 3.3, 3.35)
		v.body += V3(0, -1.25 * he, 0)
		v.add("Neck", 0.25 * he, 0, 0)
		v.add("Tail", 0.2 * he, 0.1 * sin(t * 3), 0)
		local win = hill(t, 4.05, 4.2, 7, 8)
		v.body += V3(0, 0.12 * win * sin(t * 11), 0)
		v.add("Tail", 0, 0.4 * win * sin(t * 15), 0)
		-- Игрок: стопы отскочили назад, тело ходит вниз и вверх, к концу руки дрожат.
		local back = Cuddle.ease((t - 1.5) / 0.3)
		for _, side in { "LF", "RF" } do
			v.feet[side] = V3(0, 0.5 * hill(t, 1.48, 1.62, 1.66, 1.82) + 0.55 * hill(t, 4.13, 4.26, 4.36, 4.52), -BACK * back * (1 - Cuddle.ease((t - 4.15) / 0.35)))
		end
		local tired = hill(t, 2.6, 3.3, FLOP - 0.14, FLOP)
		v.man.at += V3(0.03 * tired * sin(t * 50), -0.5 * me, 0)
		v.man.turn += V3(-0.12 * me, 0, 0)
		if t > FLOP and t < 4.1 and (c.mark.cold or 0) < t then
			c.mark.cold = t + 0.12
			Kit.snow(c, 0, HZ + 3, 2, 0.6, 5)
		end
	end,
	cues = {
		{ 0.77, function() Sound.voice("sand_moloch", "puff", nil, 0.25) end }, { 1.22, function() Sound.voice("sand_moloch", "puff", nil, 0.25) end }, { 1.62, function(c: Cuddle.Scene) Kit.snow(c, 0, SHOULDER, 6, 0.9, 8) Sound.play("land", 1.4, 0.3) end },
		{ 2.07, function() Sound.voice("sand_moloch", "puff", nil, 0.25) end }, { 2.52, function() Sound.voice("sand_moloch", "puff", nil, 0.25) end }, { 2.86, function() Sound.play("near", 1.5, 0.3) end },
		{ FLOP, function(c: Cuddle.Scene) Kit.snow(c, 0, HZ + 1.8, 16, 1.6, 14) Fx.shake(0.08) Sound.play("snow_hit", 1, 0.5) end }, { 4.1, function() Sound.voice("sand_moloch", "soft", nil, 0.4) end }, { 4.3, function() Sound.play("coin", 1.2, 0.2) end },
	},
}
return { SNEAKER, PUMP }
