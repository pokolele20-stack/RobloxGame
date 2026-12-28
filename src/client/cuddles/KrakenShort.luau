--!strict
-- Короткие встречи с кракеном: борьба на руках и восемь рукопожатий.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local FULL: any = require(script.Parent.Kraken)
local kit = FULL.kit

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi = math.sin, math.cos, math.pi
local hill, ease = Cuddle.hill, Cuddle.ease
local OF: Cuddle.Species = FULL.of
local tent, idle, beard = kit.tent, kit.idle, kit.beard
local REST, PALM, TICKLE = kit.REST, kit.PALM, kit.TICKLE
local GOLD, WHITE = Color3.fromHex("FFD23D"), Color3.new(1, 1, 1)

-- Борьба на руках. Гость давит изо всех сил, кракен зевает, потом поддаётся с таким падением, что сам себе верит.
local HOLD: any = { { -1.07, -0.18, -0.05 }, { 0.23, 0.69, -1.17 }, { 0.05, 0.55, 0.42 } }
local PRESS: any = { { -1.14, -0.27, -0.15 }, { -0.05, 0.58, -0.93 }, { 0.09, 0.53, 0.38 } }
local FLAT: any = { { -1.37, -0.16, -0.09 }, { -0.62, 0.25, -0.74 }, { -0.24, 0.44, 0.69 } }
local CROWN: any = { { -0.2, 0.1, -0.35 }, { 0.3, 0.3, -0.9 }, { 0.2, 0.2, -1.1 } } -- чешет корону, пока другая рука борется
local GRAB, YAWN, SHOVE, SLAM, WIN, CLAP = 1.1, 1.6, 2.4, 3.45, 3.95, 4.5
local arm: any = {
	Head = { { 0, 0 }, { 0.9, -0.1 }, { GRAB, -0.08 }, { YAWN, 0, -0.15, 0 }, { YAWN + 0.35, 0.3, -0.25, 0.1 }, { SHOVE - 0.05, 0.05, -0.1, 0.05 }, { SHOVE + 0.35, -0.2, 0, 0.12 }, { SLAM - 0.2, -0.15, 0, -0.12 }, { SLAM, 0.1, 0, 0 }, { SLAM + 0.18, -0.3, 0.25, 0.3 }, { WIN, -0.3, 0.25, 0.3 }, { CLAP, 0, 0, 0 }, { 5.2, -0.1, 0, 0.12 }, { 7, -0.1, 0, -0.1 } },
	Mantle = { { 0, 0 }, { SLAM, 0 }, { SLAM + 0.22, -0.15, 0, 0.2 }, { WIN, -0.15, 0, 0.2 }, { CLAP, 0 }, { 7, 0 } },
	Crown = { { 0, 0 }, { SLAM, 0 }, { SLAM + 0.26, -0.3, 0, 0.3 }, { WIN, -0.25, 0, 0.25 }, { CLAP + 0.05, 0.1 }, { 4.8, 0 }, { 7, 0 } },
}
tent(arm, "B", "L", { { 0, REST }, { 0.4, REST }, { GRAB - 0.05, HOLD }, { SHOVE, HOLD }, { SHOVE + 0.5, PRESS }, { SLAM - 0.12, PRESS }, { SLAM + 0.06, FLAT, snap = true }, { WIN + 0.1, FLAT }, { CLAP + 0.1, REST }, { 7, REST } })
tent(arm, "B", "R", { { 0, REST }, { YAWN - 0.1, REST }, { YAWN + 0.3, CROWN }, { SHOVE - 0.1, CROWN }, { SHOVE + 0.3, REST }, { SLAM, REST }, { SLAM + 0.2, PALM }, { WIN, PALM }, { CLAP + 0.1, REST }, { 7, REST } })
local GREET: any = { { 0.16, -0.44, 0.01 }, { 0.01, -0.08, -0.40 }, { -1.15, 0.13, 0.28 } } -- кольцо A на высоте груди гостя
for _, s in { "L", "R" } do
	tent(arm, "A", s, { { 0, REST }, { SLAM, REST }, { SLAM + 0.2, { { -0.3, 0.3, 0 }, { -0.2, 0, 0 }, { 0.2, 0, 0 } } }, { WIN, { { -0.3, 0.3, 0 }, { -0.2, 0, 0 }, { 0.2, 0, 0 } } }, { CLAP, GREET }, { 7, GREET } })
end
local GR, GL = V3(-9.73, 14.03, -3.71), V3(-9.35, 14.2, -3.23)
local WREST: Cuddle.Way = {
	id = "candy_kraken", long = 6.3, come = 0.8, of = OF, spot = V3(-0.5, -17, 0), quick = { { SLAM - 0.1, SLAM + 0.3 } }, leave = { { 0.8, 6.3, nil :: any, 6.3 } }, show = { 5.5, 7 },
	body = { { 0, 0, 0, 0 }, { GRAB, 0, -0.25, -0.1 }, { YAWN + 0.3, 0, -0.1, 0.1 }, { SHOVE, 0, -0.2, 0 }, { SHOVE + 0.5, 0, -0.1, -0.35 }, { SLAM - 0.1, 0, -0.1, -0.35 }, { SLAM + 0.12, 0, -0.6, 0 }, { WIN, 0, -0.6, 0 }, { CLAP, 0, -0.2, 0 }, { 7, 0, -0.2, 0 } },
	turn = { { 0, 0 }, { GRAB, -0.05 }, { YAWN + 0.3, 0.06 }, { SHOVE + 0.5, -0.1 }, { SLAM - 0.1, -0.1 }, { SLAM + 0.15, 0.02, 0, 0.24 }, { WIN, 0.02, 0, 0.24 }, { CLAP, -0.05, 0, 0 }, { 7, -0.05 } },
	bones = arm, feet = {},
	man = {
		at = { { 0, -0.5, -0.03, -17 }, { GRAB - 0.1, -0.5, -0.1, -8.95 }, { 1.4, -0.5, -0.3, -9.2 }, { SHOVE, -0.5, -0.3, -9.2 }, { SHOVE + 0.55, -0.4, -0.35, -10.2 }, { SLAM - 0.12, -0.4, -0.4, -10.2 }, { SLAM + 0.08, -2.0, -0.85, -9.2 }, { SLAM + 0.3, -2.1, -0.8, -9.3 }, { WIN - 0.05, -2.0, -0.35, -9.5 }, { WIN + 0.12, -1.4, -0.45, -10 }, { WIN + 0.32, -1.2, 0.9, -10 }, { WIN + 0.52, -1.0, -0.3, -10 }, { CLAP + 0.2, -1.0, -0.06, -10 }, { 7, -1.0, -0.06, -10 } },
		turn = { { 0, -0.13, pi, 0 }, { GRAB - 0.1, -0.1, pi - 0.25, 0 }, { 1.4, -0.32, pi - 0.25, 0 }, { SHOVE, -0.34, pi - 0.25, 0 }, { SHOVE + 0.55, 0.2, pi - 0.25, 0 }, { SLAM - 0.12, 0.22, pi - 0.25, 0 }, { SLAM + 0.08, -0.55, pi + 0.1, 0 }, { SLAM + 0.3, -0.5, pi + 0.1, 0 }, { WIN - 0.05, 0, pi - 0.5, 0 }, { WIN + 0.32, 0.08, pi - 0.9, 0 }, { CLAP + 0.2, 0.05, pi - 1.0, 0 }, { 7, 0, pi - 0.9, 0 } },
		chest = { { 0, -0.05 }, { GRAB, 0 }, { 1.4, -0.15 }, { SHOVE, -0.15 }, { SHOVE + 0.5, 0.2 }, { SLAM - 0.1, 0.2 }, { SLAM + 0.1, -0.2 }, { WIN, 0 }, { WIN + 0.3, 0.2 }, { 5, 0.1, 0.2 }, { 5.4, 0.1, -0.2 }, { 7, 0.1 } },
		nod = { { 0, 0.15 }, { GRAB, 0 }, { 1.4, -0.1 }, { YAWN + 0.4, 0.3 }, { SHOVE, 0 }, { SHOVE + 0.5, 0.15 }, { SLAM, 0 }, { SLAM + 0.3, 0.1 }, { WIN + 0.3, 0.3 }, { 5, 0.2, 0, 0.12 }, { 7, 0.2, 0, -0.1 } },
		gaze = { { 0, "Head", 0, 6, -3, hold = 0.8 }, { 1.2, "TentBL3", -9.7, 14, -3.7, hold = 0.35 }, { YAWN + 0.25, "Head", 0, 6, -3, hold = 0.6 }, { SHOVE + 0.2, "w", -9, 5, -13, hold = 0.7 }, { SLAM + 0.2, "Head", 0, 6, -3, hold = 0.35 }, { WIN + 0.1, "w", -10, 6, -15, hold = 0.7 }, { 5.0, "Head", 0, 6, -3, hold = 0.2 }, { 5.45, "w", -10, 5, -15, hold = 2 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { GRAB, "TentBL3", GR.X, GR.Y, GR.Z, n = V3(-0.3, 0.2, -0.9), up = 0.05, hold = SLAM + 0.25 - GRAB }, { WIN - 0.05, "r", 0.8, -1.0, -0.4 }, { WIN + 0.3, "r", 0.7, 1.45, 0 }, { WIN + 0.55, "r", 1.35, 0.35, -0.1 }, { 4.85, "r", 0.95, 0.75, -0.1 }, { 5.05, "r", 1.35, 0.4, -0.1 }, { 5.3, "r", 0.95, 0.75, -0.1 }, { 7, "r", 0.95, 0.75, -0.1 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { GRAB + 0.08, "TentBL3", GL.X, GL.Y, GL.Z, n = V3(0.8, 0.2, -0.5), up = 0.05, hold = SLAM + 0.15 - GRAB }, { WIN - 0.05, "l", 0.8, -1.0, -0.4 }, { WIN + 0.32, "l", 0.7, 1.45, 0 }, { WIN + 0.57, "l", 1.35, 0.35, -0.1 }, { 4.85, "l", 0.95, 0.75, -0.1 }, { 5.05, "l", 1.35, 0.4, -0.1 }, { 5.3, "l", 0.95, 0.75, -0.1 }, { 7, "l", 0.95, 0.75, -0.1 } },
		air = { { SLAM - 0.06, SLAM + 0.55, 0 }, { WIN + 0.05, WIN + 0.5, 0 } },
	},
	cam = {
		{ 0, -17.32, 8.36, -10.1, 0.22, 7.2, -4.14, 62 }, { GRAB, -13.3, 5.22, -3.51, -0.34, 4.59, -6.15, 57.6 }, { 1.75, -13.17, 7.47, -7.97, -0.05, 4.82, -5.48, 57.25 }, { SHOVE, -12.71, 5.45, -12.87, 0.04, 5.11, -6.09, 54.47 }, { SLAM - 0.1, -13.5, 5, -15.4, -0.4, 4.8, -7, 57 }, { WIN, -14.23, 5.33, -11.8, -0.31, 4.5, -6.38, 61.48 }, { 4.88, -12.8, 4.95, -5.44, -0.16, 5, -6.23, 62 }, { 5.8, -12.9, 5.06, -12.14, -1.09, 5.05, -7.21, 58.52 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		local yawn = hill(t, YAWN, YAWN + 0.3, SHOVE - 0.35, SHOVE - 0.1)
		local dead = hill(t, SLAM + 0.05, SLAM + 0.2, WIN, CLAP)
		local clap = hill(t, CLAP - 0.05, CLAP + 0.1, 5.6, 5.9)
		v.body += V3(0, 0.12 * sin(t * 1.9) * (1 - dead), 0)
		for _, name in { "C", "D" } do
			idle(v, t, name, 1 - 0.7 * dead)
			for s, k in { L = 1, R = -1 } :: { [string]: number } do -- щупальца легли
				v.add(`Tent{name}{s}`, 0, 0, -0.08 * k * dead)
			end
		end
		-- Тело завалилось набок, а щупальца лежат на снегу: их крен обратный.
		local list = 0.24 * hill(t, SLAM - 0.1, SLAM + 0.15, WIN, CLAP)
		for _, name in { "AL", "AR", "CL", "CR", "DL", "DR" } do
			v.add("Tent" .. name, 0, 0, -list)
		end
		for _, s in { "L", "R" } do
			v.add(`TentA{s}`, 0, 0, (if s == "L" then -0.13 else 0.13) * dead)
		end
		idle(v, t, "A", 1 - dead - clap)
		beard(v, t, 0.9 * yawn + 0.6 * dead)
		-- Гость трясётся от натуги, щупальце едва качается.
		local strain = hill(t, GRAB + 0.2, 1.4, SLAM - 0.15, SLAM - 0.05)
		v.add("TentBL", 0, 0.03 * strain * sin(t * 6), 0.02 * strain * sin(t * 33))
		v.add("TentBR3", 0, 0, 0.2 * yawn * sin(t * 16))
		v.man.chest += V3(0.03 * strain * sin(t * 37), 0.1 * strain * sin(t * 6), 0)
		v.man.at += V3(0.03 * strain * sin(t * 35), 0, 0)
		v.man.nod += V3(0, 0, 0.12 * strain * sin(t * 5))
		-- Хлопает передними щупальцами.
		local beat = clap * (0.5 + 0.5 * cos((t - CLAP - 0.12) * 2 * pi / 0.3))
		for s, k in { L = 1, R = -1 } :: { [string]: number } do
			v.add(`TentA{s}`, 0, -0.16 * k * beat, 0.03 * k * beat)
			v.add(`TentA{s}3`, 0, -0.18 * k * beat, 0)
		end
	end,
	cues = {
		{ GRAB, function() Sound.play("splat", 1.6, 0.35) end }, { 1.35, function() Sound.play("creak", 1.1, 0.35) end }, { YAWN + 0.15, function() Sound.voice("candy_kraken", "puff", nil, 0.5) end }, { SHOVE + 0.15, function(c: Cuddle.Scene) Kit.snow(c, -0.4, -10.4, 8, 1, 8) Sound.play("snow_kick", 0.9, 0.4) end },
		{ SLAM + 0.06, function(c: Cuddle.Scene) Fx.shake(0.45) Kit.snow(c, -3.6, -7.4, 26, 1.7, 17) Kit.snow(c, 0, -3, 14, 1.8, 13) Sound.play("smash", 0.9, 0.6) Sound.voice("candy_kraken", "call", nil, 0.3) end },
		{ WIN + 0.3, function(c: Cuddle.Scene) Fx.burst(c.base * CF(-1.2, 7, -10), 20, { color = GOLD, color2 = WHITE, size = 0.7, life = 0.8, speed = 14, spread = 180, gravity = 14, glow = 1 }) Sound.play("win", 1.2, 0.35) end },
		{ CLAP + 0.12, function() Sound.play("splat", 1.7, 0.4) end }, { CLAP + 0.42, function() Sound.play("splat", 1.8, 0.4) end }, { CLAP + 0.72, function() Sound.play("splat", 1.7, 0.4) end }, { CLAP + 1.02, function() Sound.play("splat", 1.8, 0.35) end },
	},
}

-- Восемь рукопожатий. Поздоровался с одним щупальцем, а их восемь: всё быстрее, пока руки не завязались узлом.
local FIVE: any = kit.FIVE
local KNOT: any = { { 0.30, -0.70, 0.08 }, { -0.06, -0.43, -0.12 }, { -1.27, 0.21, 0.37 } }
local TA, TB = V3(-5.27, 3.05, -6.93), V3(-9.92, 14.21, -3.85)
local TIE, YANK, STOP = 3.5, 4.05, 4.95
-- { удар, щупальце, рука гостя }
local MEET: { { any } } = { { 1.15, "AL" }, { 1.8, "AR" }, { 2.3, "BL" }, { 2.68, "BR" }, { 2.98, "AL" }, { 3.12, "BR" }, { 3.26, "BL" }, { 3.38, "AR" } }
local many: any = {
	Head = { { 0, 0 }, { 1.15, -0.12, 0.1 }, { 1.8, -0.12, -0.1 }, { 2.3, -0.08, 0.15 }, { 2.68, -0.08, -0.15 }, { TIE, -0.15, 0, 0.1 }, { 3.8, -0.15, 0, -0.15 }, { YANK, -0.1 }, { YANK + 0.12, 0.2 }, { STOP, -0.1, 0, 0.12 }, { 5.4, -0.12, 0, -0.1 }, { 7, -0.12, 0, 0.05 } },
}
for _, name in { "A", "B" } do
	for _, s in { "L", "R" } do
		local id, near = name .. s, if name == "A" then GREET else FIVE
		local list: { any } = { { 0, REST } }
		for _, m in MEET do
			if m[2] == id then
				table.insert(list, { m[1] - (if m[1] < 2.9 then 0.45 else 0.16), if m[1] < 2.9 then REST else near })
				table.insert(list, { m[1] - 0.04, near })
				table.insert(list, { m[1] + (if m[1] < 2 then 0.35 elseif m[1] < 2.9 then 0.22 else 0.08), near })
			end
		end
		if name == "A" then
			for _, k in { { TIE + 0.12, KNOT }, { YANK - 0.05, KNOT }, { YANK + 0.14, kit.SWEEP }, { YANK + 0.5, REST }, { 7, REST } } do
				table.insert(list, k)
			end
		else
			for _, k in { { TIE + 0.1, REST }, { YANK, REST }, { STOP - 0.3, PALM }, { STOP + 0.05, TICKLE }, { 7, TICKLE } } do
				table.insert(list, k)
			end
		end
		tent(many, name, s, list)
	end
end
local handR: { any } = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 } }
local handL: { any } = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 } }
for i, m in MEET do
	local left = string.sub(m[2], 2) == "L"
	local tip = if string.sub(m[2], 1, 1) == "A" then TA else TB
	local on: any = { m[1], `Tent{string.sub(m[2], 1, 1)}{string.sub(m[2], 2)}3`, if left then tip.X else -tip.X, tip.Y, tip.Z, n = V3(if left then -0.2 else 0.2, 0.3, -0.9), up = 0.05, hold = if i <= 2 then 0.32 elseif i <= 4 then 0.18 else 0.05 }
	-- Перед касанием рука ждёт у плеча, после него отпускает: иначе гостя тянет за убегающим щупальцем.
	local list, key = if left then handR else handL, if left then "r" else "l"
	if i <= 4 then
		table.insert(list, { m[1] - 0.22, key, 0.3, 0.1, -1.1 })
	end
	table.insert(list, on)
	if i <= 4 or i == 7 then
		table.insert(list, { m[1] + on.hold + 0.1, key, 0.4, 0, -1.05 })
	end
end
for _, h in { { handR, "r", "TentAL3", -1 }, { handL, "l", "TentAR3", 1 } } :: { any } do
	table.insert(h[1], { TIE + 0.14, h[3], -TA.X * h[4], TA.Y, TA.Z, n = V3(0.2 * h[4], 0.3, -0.9), up = 0.05, hold = YANK - TIE - 0.14 })
	table.insert(h[1], { YANK + 0.2, h[2], 1.5, 0.3, -0.2, hold = 0.5 })
	table.insert(h[1], { STOP + 0.15, if h[2] == "r" then "TentBL3" else "TentBR3", 9.73 * h[4], 14.03, -3.71, n = V3(0.3 * h[4], 0.3, -0.9), up = 0.05, hold = 3 })
end
local SHAKES: Cuddle.Way = {
	id = "candy_kraken", long = 6, come = 0.8, of = OF, spot = V3(-0.5, -17, 0), quick = { { YANK - 0.03, YANK + 0.3 } }, leave = { { 0.8, 6, nil :: any, 6 } }, show = { 5.6, 7 },
	body = { { 0, 0, 0, 0 }, { 1.1, 0, -0.2, -0.15 }, { TIE, 0, -0.2, -0.1 }, { 3.9, 0, -0.1, -0.2 }, { YANK + 0.12, 0, 0.35, 0.3 }, { STOP, 0, -0.2, -0.5 }, { 7, 0, -0.25, -0.5 } },
	turn = { { 0, 0 }, { 1.1, -0.06 }, { TIE, -0.05 }, { YANK + 0.12, 0.1 }, { STOP, -0.08 }, { 7, -0.08 } },
	bones = many, feet = {},
	man = {
		at = { { 0, -0.5, -0.03, -17 }, { 1.0, 0, -0.06, -9.5 }, { TIE, 0, -0.06, -9.6 }, { YANK - 0.05, 0, -0.2, -9.55 }, { YANK + 0.12, 0, 0.3, -9.4 }, { YANK + 0.4, 0, 0.75, -9.2 }, { STOP - 0.12, 0.15, -0.3, -9.0 }, { STOP + 0.2, 0, -0.15, -8.85 }, { 7, 0, -0.12, -8.85 } },
		turn = { { 0, -0.13, pi, 0 }, { 1.0, 0.02, pi - 0.2, 0 }, { 1.8, 0.02, pi - 0.1, 0 }, { 2.3, 0, pi - 0.3, 0 }, { 2.68, 0, pi, 0 }, { TIE, 0, pi - 0.15, 0 }, { YANK, -0.08, pi - 0.15, 0 }, { STOP, 0, 7 * pi - 0.35, 0 }, { STOP + 0.3, 0.05, 7 * pi - 0.45, 0.12 }, { 5.6, 0.05, 7 * pi - 0.45, -0.1 }, { 7, 0.02, 7 * pi - 0.45, 0 } },
		chest = { { 0, -0.05 }, { 1.0, 0 }, { 1.15, 0, 0.25 }, { 1.8, 0, -0.25 }, { 2.3, 0, 0.25 }, { 2.68, 0, -0.25 }, { TIE, 0 }, { YANK, -0.15 }, { YANK + 0.2, 0.1 }, { STOP, 0 }, { 7, 0.03 } },
		nod = { { 0, 0.15 }, { 1.15, 0.05 }, { 1.4, -0.1 }, { 1.8, 0.05 }, { 2.05, -0.1 }, { 2.68, 0.1 }, { TIE + 0.1, -0.35 }, { 3.85, -0.35, 0, 0.2 }, { YANK, 0.1 }, { STOP, 0.1 }, { 7, 0.15 } },
		gaze = { { 0, "Head", 0, 6, -3, hold = 0.9 }, { 1.3, "TentAL3", -5.2, 3.4, -6.2, hold = 0.2 }, { 1.85, "TentAR3", 5.2, 3.4, -6.2, hold = 0.15 }, { 2.3, "TentBL3", -9.9, 14.2, -3.8, hold = 0.1 }, { 2.68, "TentBR3", 9.9, 14.2, -3.8, hold = 0.1 }, { 3.0, "Head", 0, 6, -3, hold = 0.4 }, { 3.7, "w", -9, 4.6, -14, hold = 0.25 }, { YANK + 0.1, "h", 0, 0, -5, hold = 0.8 }, { 5.35, "w", -9, 5, -15, hold = 2 } },
		R = handR, L = handL,
		air = { { YANK, STOP - 0.12, 0 } },
	},
	cam = {
		{ 0, -15.33, 5.94, -13.44, 0.22, 5.82, -5.28, 61.27 }, { 1.15, -14.88, 5.75, -5.46, -2.02, 4.92, -4.61, 53.86 }, { 2.33, -14.43, 7.85, -7.35, -0.34, 5.73, -6.2, 56.11 }, { TIE, -13.2, 5.05, -12.11, 0.2, 4.55, -6, 57.98 }, { YANK, -11, 5, -15, 0, 4.6, -7, 54 }, { STOP, -12, 5, -15, 0, 4.8, -6.8, 55 }, { 6, -10.6, 5, -15.4, 0, 4.8, -7, 52 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		v.body += V3(0, 0.12 * sin(t * 1.9), 0)
		for _, name in { "C", "D" } do
			idle(v, t, name, 1.2)
		end
		beard(v, t, 0.45 * hill(t, YANK, YANK + 0.12, 4.6, 5))
		-- Трясёт каждую поданную руку, кракен трясёт в ответ.
		for i, m in MEET do
			local hold = if i <= 2 then 0.32 elseif i <= 4 then 0.18 else 0.05
			local k = hill(t, m[1], m[1] + 0.05, m[1] + hold, m[1] + hold + 0.08) * sin((t - m[1]) * (if i <= 2 then 26 else 38))
			local id = `Tent{string.sub(m[2], 1, 1)}{string.sub(m[2], 2)}`
			v.add(id, 0.06 * k, 0, 0)
			v.add(id .. "3", 0.12 * k, 0, 0)
			v.man.chest += V3(0.05 * k, 0, 0)
			v.man.nod += V3(0.06 * k, 0, 0)
		end
		-- Узел: дёргают в разные стороны.
		local knot = hill(t, TIE + 0.1, TIE + 0.2, YANK - 0.08, YANK)
		v.man.turn += V3(0, 0.16 * knot * sin(t * 19), 0)
		v.add("TentAL", 0, 0.05 * knot * sin(t * 19), 0)
		v.add("TentAR", 0, 0.05 * knot * sin(t * 19), 0)
		-- Кружится голова.
		local dizzy = hill(t, STOP, STOP + 0.2, 7, 8)
		v.man.nod += V3(0.16 * dizzy * sin(t * 6), 0, 0.22 * dizzy * cos(t * 6))
		v.man.chest += V3(0.05 * dizzy * sin(t * 6 - 0.7), 0, 0.08 * dizzy * cos(t * 6 - 0.7))
		if dizzy > 0.5 and c.man and (c.mark.star or 0) < t then
			c.mark.star = t + 0.07
			local a = t * 7
			Fx.burst(c.man.head * CF(0.95 * cos(a), 0.95, 0.95 * sin(a)), 1, { color = GOLD, color2 = WHITE, size = 0.45, life = 0.4, speed = 0.5, gravity = 0, glow = 1 })
		end
	end,
	cues = {
		{ TIE + 0.12, function() Sound.play("boing", 0.7, 0.4) end }, { 3.7, function() Sound.play("creak", 1.3, 0.4) end },
		{ YANK, function(c: Cuddle.Scene) Fx.shake(0.25) Kit.snow(c, 0, -9.2, 14, 1.3, 12) Sound.play("boing", 1.2, 0.55) Sound.play("bo_fall", 1.8, 0.3) end }, { YANK + 0.35, function(c: Cuddle.Scene) Kit.snow(c, 0, -9.2, 8, 1, 9) end }, { STOP + 0.1, function() Sound.play("splat", 1.3, 0.4) end }, { 5.4, function() Sound.voice("candy_kraken", "soft", nil, 0.35) end },
	},
}
for i, m in MEET do
	table.insert(SHAKES.cues, i, { m[1], function(c: Cuddle.Scene)
		local left = string.sub(m[2], 2) == "L"
		local tip = if string.sub(m[2], 1, 1) == "A" then TA else TB
		Fx.burst(CF(Cuddle.on(c, `Tent{string.sub(m[2], 1, 1)}{string.sub(m[2], 2)}3`, V3(if left then tip.X else -tip.X, tip.Y, tip.Z))), 5, { color = kit.CANDY, color2 = WHITE, size = 0.5, life = 0.35, speed = 8, spread = 120, glow = 1 })
		Sound.play("splat", 1.2 + 0.08 * i, 0.4)
	end })
end
return { WREST, SHAKES }
