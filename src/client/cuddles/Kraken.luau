--!strict
-- Сладкий кракен. Восемь рук и никакого цирка вокруг, значит, цирк будет сам: гость и два снежных кома летят из щупальца в щупальце.
-- Главный миг: гость кувырком над короной между двумя комами. Потом колыбель из двух щупалец, щекотка и честное рукопожатие.
local Debris = game:GetService("Debris")
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF = Vector3.new, CFrame.new
local sin, pi, abs, clamp = math.sin, math.pi, math.abs, math.clamp
local hill, ease = Cuddle.hill, Cuddle.ease

local OF: Cuddle.Species = { soft = {}, legs = {}, toe = 0, paw = 0, hull = {}, poles = {}, spine = { "Head" } }
local WHITE, CANDY = Color3.new(1, 1, 1), Color3.fromHex("FFB3DE")
type Pose = { { number } }
type Bones = { [string]: { Cuddle.Key } }
-- Позы левых щупалец, по три звена. Найдены решателем: куда приходит кольцо на конце, написано рядом.
local REST: Pose = { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }
local PALM: Pose = { { -0.97, 0.03, 0.33 }, { 0.20, 0.74, -1.06 }, { -0.09, 0.61, 0.56 } } -- B: полка на высоте шести
local SWEEP: Pose = { { 0.13, -0.69, -0.40 }, { -0.94, -0.32, 0.14 }, { -1.01, 0.06, 0.10 } } -- A: у ног гостя
local CRADLE: Pose = { { -0.09, -0.42, -0.20 }, { -0.06, 0.08, -0.78 }, { -1.09, 0.05, 0.03 } } -- A: половина колыбели
local GROUND: Pose = { { -0.16, -0.44, -0.21 }, { -0.45, -0.10, -0.35 }, { -1.00, 0.06, 0.08 } } -- A: колыбель на снегу
local TICKLE: Pose = { { -0.74, -0.10, 0.46 }, { -0.93, -0.40, -0.71 }, { 0.03, -0.20, -0.58 } } -- B: у рёбер
local FIVE: Pose = { { -0.96, -0.02, 0.10 }, { 0.32, 0.71, -1.21 }, { 0.37, 0.62, 0.23 } } -- B: ладонь к ладони
local WIND: Pose = { { -0.69, 0.06, 0.48 }, { 0.17, 0.42, -1.06 }, { 0.11, 0.38, 0.28 } } -- B: замах
local TOP = V3(-10.43, 14.36, -3.48) -- верх кольца B в мерках модели, левый
local function tent(bones: Bones, name: string, side: string, list: { any })
	local s = if side == "L" then 1 else -1
	for i, tail in { "", "2", "3" } do
		local keys = {}
		for _, k in list do
			local p = k[2][i]
			table.insert(keys, { if k[1] > 0 then k[1] + 0.05 * (i - 1) else 0, p[1], s * p[2], s * p[3], snap = k.snap } :: any)
		end
		bones[`Tent{name}{side}{tail}`] = keys
	end
end
-- Свободные щупальца перебирают воздух, волна бежит к кончику.
local function idle(v: any, t: number, name: string, k: number)
	for side, s in { L = 1, R = -1 } :: { [string]: number } do
		local p = t * 2.1 + (if s < 0 then 1.7 else 0) + #name * 0.9 + (if name == "C" then 0 else 1.2)
		v.add(`Tent{name}{side}`, 0.07 * k * sin(p), 0.1 * k * s * sin(p * 0.8), 0.06 * k * s * sin(p + 0.6))
		v.add(`Tent{name}{side}2`, 0.1 * k * sin(p - 0.9), 0.1 * k * s * sin(p * 0.8 - 0.8), 0.09 * k * s * sin(p - 0.4))
		v.add(`Tent{name}{side}3`, 0.16 * k * sin(p - 1.8), 0, 0.12 * k * s * sin(p - 1.4))
	end
end
local function beard(v: any, t: number, k: number)
	v.add("Jaw", 0.08 * sin(t * 2.4) + k, 0, 0)
	for side, s in { L = 1, R = -1 } :: { [string]: number } do
		v.add(`BeardB{side}`, 0.1 * sin(t * 2.4 - 0.5) + 0.8 * k, 0, 0.1 * s * sin(t * 2))
		v.add(`BeardC{side}`, 0.12 * sin(t * 2.4 - 0.9) + 0.6 * k, 0, 0.12 * s * sin(t * 2 - 0.4))
	end
end
local function top(c: Cuddle.Scene, side: string): Vector3
	local at = Cuddle.on(c, `TentB{side}3`, if side == "L" then TOP else V3(-TOP.X, TOP.Y, TOP.Z))
	return (c.base:PointToObjectSpace(at))
end

local LAUNCH, BEAT, FIRST = 1.62, 0.317, 2.35
local LANDED, TICK, LOWER, LAND, SLAP, SHAKE = 6.05, 6.5, 7.7, 8.35, 8.95, 9.25
local STAND = -8.1
-- Каскад из трёх: удар щупалец каждые BEAT, левое и правое по очереди, предметы по кругу.
local function side(i: number): string
	return if i % 2 == 0 then "L" else "R"
end
-- Полёт предмета k (0 гость, 1 и 2 комы): где он между двумя ударами. last: номер последнего удара.
local function flight(c: Cuddle.Scene, k: number, t: number, last: number): (Vector3, number, number, number)
	local n = clamp(math.floor(((t - FIRST) / BEAT - k) / 3), 0, 9)
	local i = math.min(k + 3 * n, last)
	local at = FIRST + BEAT * i
	local a, b = top(c, side(i)), top(c, side(i + 3))
	local u = clamp((t - at - 0.07) / (3 * BEAT - 0.14), 0, 1)
	return a:Lerp(b, u) + V3(0, 4.6 * 4 * u * (1 - u), 0), u, i, at
end
local bones: Bones = {
	Head = { { 0, 0 }, { 0.9, -0.12 }, { 1.4, -0.1, 0, 0.12 }, { LAUNCH, 0.1 }, { 2.2, 0.12 }, { 5.6, 0.12 }, { LANDED, -0.1 }, { TICK, -0.12, 0, 0.12 }, { 7.0, -0.12, 0, -0.12 }, { 7.5, -0.1, 0, 0.1 }, { LOWER, -0.08 }, { LAND, -0.15 }, { SLAP - 0.2, -0.05, 0.1 }, { SLAP, -0.15 }, { SHAKE + 0.2, -0.15, 0, 0.12 }, { 12, -0.15, 0, 0.08 } },
}
tent(bones, "A", "L", { { 0, REST }, { 0.9, REST }, { 1.35, REST }, { LAUNCH, SWEEP, snap = true }, { 2.1, CRADLE }, { 2.7, REST }, { 5.3, REST }, { 5.85, CRADLE }, { LOWER, CRADLE }, { LAND - 0.3, GROUND }, { LAND + 0.2, GROUND }, { SLAP, REST }, { 12, REST } })
tent(bones, "A", "R", { { 0, REST }, { 0.95, REST }, { 1.38, REST }, { LAUNCH + 0.02, SWEEP, snap = true }, { 2.12, CRADLE }, { 2.72, REST }, { 5.32, REST }, { 5.87, CRADLE }, { LOWER, CRADLE }, { LAND - 0.3, GROUND }, { LAND + 0.2, GROUND }, { SLAP, REST }, { 12, REST } })
tent(bones, "B", "L", { { 0, REST }, { 1.0, REST }, { 1.9, PALM }, { 5.75, PALM }, { TICK, TICKLE }, { LOWER - 0.05, TICKLE }, { LAND, WIND }, { SLAP - 0.12, WIND }, { SLAP, FIVE, snap = true }, { 12, FIVE } })
tent(bones, "B", "R", { { 0, REST }, { 1.0, REST }, { 1.95, PALM }, { 6.0, PALM }, { TICK + 0.05, TICKLE }, { LOWER, TICKLE }, { LAND, PALM }, { SLAP + 0.2, REST }, { 12, REST } })
local TIP = V3(-9.92, 14.21, -3.85)
local WAY: Cuddle.Way = {
	id = "candy_kraken", long = 10.4, of = OF, spot = V3(-0.5, -17, 0), quick = { { LAUNCH - 0.05, LANDED + 0.2 }, { LAND - 0.35, LAND + 0.1 }, { SLAP - 0.12, SLAP + 0.25 } }, show = { 9.4, 12 },
	leave = { { 0.7, LAUNCH, nil :: any, LAUNCH }, { LAUNCH, LAND, nil :: any, LAND }, { LAND, 10.4, nil :: any, 10.4 } },
	body = { { 0, 0, 0, 0 }, { 0.9, 0, -0.25, -0.2 }, { 1.4, 0, -0.35, 0 }, { LAUNCH + 0.05, 0, 0.35, 0 }, { 2.2, 0, 0, 0 }, { 5.6, 0, 0, 0 }, { LANDED, 0, -0.2, -0.3 }, { LOWER, 0, -0.2, -0.4 }, { LAND, 0, -0.45, -0.2 }, { SLAP - 0.15, 0, -0.1, 0.2 }, { SLAP, 0, -0.3, -0.3 }, { 12, 0, -0.35, -0.2 } },
	turn = { { 0, 0 }, { 0.9, -0.06 }, { 1.4, -0.08 }, { LAUNCH + 0.05, 0.07 }, { 2.2, 0.02 }, { LANDED, -0.05 }, { LOWER, -0.06 }, { LAND, -0.1 }, { SLAP - 0.15, 0.05 }, { SLAP, -0.08 }, { 12, -0.08 } },
	bones = bones, feet = {},
	man = {
		at = { { 0, -0.5, -0.03, -17 }, { 0.9, 0, -0.06, STAND }, { 1.35, 0, -0.06, STAND }, { LAUNCH - 0.05, 0, -0.35, STAND }, { LAUNCH, 0, -0.2, STAND }, { LAND - 0.1, 0, 0, -8.75 }, { LAND, 0, -0.05, -8.75 }, { LAND + 0.13, 0, -0.45, -8.75 }, { LAND + 0.4, 0, -0.06, -8.75 }, { SLAP, 0, 0.05, -8.6 }, { SLAP + 0.15, 0, -0.2, -8.8 }, { SHAKE, 0, -0.06, -8.7 }, { 12, 0, -0.06, -8.7 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.9, 0.1, pi - 0.3, 0 }, { 1.35, 0.1, pi - 0.4, 0 }, { LAUNCH - 0.05, -0.1, pi - 0.4, 0 }, { LAUNCH + 0.01, 0, pi - 0.4, 0 }, { 5.6, 0, pi - 0.4, 0 }, { LANDED + 0.15, 0, 1.45, 0 }, { LOWER, 0, 1.45, 0 }, { LAND, 0, 1.6, 0 }, { LAND + 0.13, -0.15, 1.65, 0 }, { LAND + 0.4, 0, pi - 0.9, 0 }, { SLAP - 0.12, 0.1, pi - 0.7, 0 }, { SLAP, -0.08, pi - 0.15, 0 }, { SLAP + 0.16, 0.15, pi - 0.45, 0 }, { SHAKE, 0, pi - 0.5, 0 }, { 12, 0, pi - 0.6, 0 } },
		chest = { { 0, -0.05 }, { 1, 0.1 }, { LAUNCH, -0.1 }, { 2, 0.1 }, { LANDED, 0 }, { LAND + 0.13, -0.3 }, { LAND + 0.4, 0.05 }, { SLAP - 0.12, 0.12, -0.35 }, { SLAP, 0, 0.35 }, { SHAKE, 0 }, { 12, 0.03 } },
		nod = { { 0, 0.25 }, { 1, 0.45 }, { LAUNCH, 0 }, { 2, 0.2 }, { LANDED, 0.1 }, { 6.8, 0.25, 0, 0.2 }, { 7.4, 0.25, 0, -0.2 }, { LAND, 0 }, { SLAP, 0.3 }, { SHAKE + 0.2, 0.25, 0, 0.12 }, { 12, 0.25, 0, -0.1 } },
		gaze = { { 0, "Head", 0, 6, -3, hold = 1.4 }, { LANDED + 0.1, "w", -9, 5.5, -11, hold = 0.9 }, { 7.35, "Head", 0, 6, -3, hold = 0.2 }, { 7.85, "w", -9, 5, -12, hold = 0.4 }, { 8.6, "Head", 0, 6, -3, hold = 0.3 }, { SHAKE + 0.2, "Head", 0, 6, -3, hold = 0.2 }, { 9.8, "w", -9, 5, -15, hold = 2 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 1.2, "r", 0.7, 0.1, -0.7 }, { LAUNCH, "r", 0.9, -0.9, 0 }, { LAUNCH + 0.2, "r", 1.1, 1.2, 0 }, { FIRST, "r", 1.5, 0.3, 0.1 }, { FIRST + 0.5, "r", 0.7, 1.45, -0.1 }, { FIRST + 3 * BEAT, "r", 1.5, 0.3, 0.1 }, { FIRST + 4.5 * BEAT, "r", 0.4, -0.4, -1.0 }, { FIRST + 6 * BEAT, "r", 1.5, 0.3, 0.1 }, { FIRST + 7.5 * BEAT, "r", 0.7, 1.45, -0.1 }, { FIRST + 9 * BEAT, "r", 1.5, 0.3, 0.1 }, { LANDED - 0.2, "r", 1.2, 1.0, -0.2 },
			{ LANDED + 0.1, "r", 0.9, 0.3, -0.7 }, { TICK + 0.1, "r", -0.1, -1.0, -0.85 }, { LOWER, "r", -0.1, -1.0, -0.85 }, { LAND, "r", 1.4, -0.3, 0 }, { SLAP - 0.12, "r", 0.7, 1.2, 0.5 }, { SLAP, "TentBL3", TIP.X, TIP.Y, TIP.Z, n = V3(0.2, 0.2, -1), up = 0.05 }, { SLAP + 0.14, "r", 0.7, 1.1, -0.4 }, { SHAKE, "TentBL3", TIP.X, TIP.Y, TIP.Z, n = V3(0.2, 0.2, -1), up = 0.05, hold = 3 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 1.2, "l", 0.7, 0.1, -0.7 }, { LAUNCH, "l", 0.9, -0.9, 0 }, { LAUNCH + 0.2, "l", 1.1, 1.2, 0 }, { FIRST, "l", 1.5, 0.3, 0.1 }, { FIRST + 0.5, "l", 0.7, 1.45, -0.1 }, { FIRST + 3 * BEAT, "l", 1.5, 0.3, 0.1 }, { FIRST + 4.5 * BEAT, "l", 0.4, -0.4, -1.0 }, { FIRST + 6 * BEAT, "l", 1.5, 0.3, 0.1 }, { FIRST + 7.5 * BEAT, "l", 0.7, 1.45, -0.1 }, { FIRST + 9 * BEAT, "l", 1.5, 0.3, 0.1 }, { LANDED - 0.2, "l", 1.2, 1.0, -0.2 },
			{ LANDED + 0.1, "l", 0.9, 0.3, -0.7 }, { TICK + 0.14, "l", 0.05, -1.35, -0.8 }, { LOWER, "l", 0.05, -1.35, -0.8 }, { LAND, "l", 1.4, -0.3, 0 }, { SLAP, "l", 0.8, -0.9, 0.3 }, { SHAKE + 0.2, "l", 0.7, -0.9, -0.3 }, { 12, "l", 0.7, -0.9, -0.3 },
		},
		air = { { LAUNCH, LAND + 0.08, 0 } },
	},
	cam = {
		{ 0, -15.15, 6.06, -17.91, -0.72, 5.31, -5.06, 58.41 }, { 1.2, -12.29, 5.21, -13.58, 0.96, 5.53, -5.05, 56.89 }, { FIRST, -8.93, 4.85, -20.83, -0.3, 7.27, -4.04, 54.88 }, { 3.3, -6.87, 6.76, -20.37, -0.88, 8.39, -4.84, 45.65 }, { 4.25, -4.76, 5.52, -21.9, -0.26, 7.86, -4.3, 62 }, { 5.2, -7.05, 6.24, -15.78, 0.29, 7.67, -5.29, 58.59 }, { LANDED + 0.1, -11.44, 5.6, -10.4, -1.3, 5.23, -3.9, 54.34 }, { 6.9, -10.8, 7.6, -11.6, -0.6, 5, -4.4, 54 }, { 7.7, -10.3, 7.2, -12.2, -0.5, 4.8, -4.5, 54 }, { 8.6, -11.4, 6.6, -13, -0.3, 4.6, -5.4, 54 }, { 9.68, -13.53, 6.95, -14.47, 0, 4.64, -6.72, 52.45 }, { 10.4, -10, 5, -15.4, 0, 4.7, -6.8, 51 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local show = hill(t, FIRST - 0.4, FIRST, 5.6, LANDED)
		v.body += V3(0, 0.12 * sin(t * 1.9), 0)
		for _, name in { "C", "D" } do
			idle(v, t, name, 1)
		end
		idle(v, t, "A", 1 - hill(t, 1.2, 1.5, 2.6, 2.9) - hill(t, 5.3, 5.6, LAND + 0.2, SLAP))
		beard(v, t, 0.25 * hill(t, LAUNCH, LAUNCH + 0.1, 2, 2.4) + 0.9 * hill(t, TICK - 0.1, TICK + 0.15, LOWER - 0.2, LOWER))
		-- Каждый удар: полка проседает под весом, корона подпрыгивает.
		for i = 0, 11 do
			local at = FIRST + BEAT * i
			local heavy = if i % 3 == 0 then 1 else 0.55
			local s = side(i)
			local dip = heavy * hill(t, at - 0.07, at, at + 0.02, at + 0.24)
			v.add(`TentB{s}`, 0, 0, (if s == "L" then 0.13 else -0.13) * dip)
			v.add(`TentB{s}2`, 0, 0, (if s == "L" then 0.1 else -0.1) * dip)
			v.body -= V3(0, 0.12 * dip, 0)
			v.add("Crown", 0.05 * hill(t, at, at + 0.06, at + 0.08, at + 0.3), 0, 0)
		end
		local sway = sin((t - FIRST) / BEAT * pi / 3)
		v.turn += V3(0, 0, 0.05 * show * sway)
		v.add("Head", 0.06 * show * abs(sway), 0.12 * show * sway, 0)
		v.add("Mantle", 0, 0, -0.07 * show * sway)
		-- Щекочет кончиками, гость извивается от смеха.
		local tick = hill(t, TICK - 0.05, TICK + 0.1, LOWER - 0.15, LOWER)
		for sd, s in { L = 1, R = -1 } :: { [string]: number } do
			v.add(`TentB{sd}3`, 0.2 * tick * sin(t * 23 + s), 0, 0.22 * s * tick * sin(t * 23 + s + 1.2))
			v.add(`TentB{sd}2`, 0, 0.05 * s * tick * sin(t * 23), 0)
		end
		v.man.chest += V3(0.12 * tick * sin(t * 25), 0.25 * tick * sin(t * 11), 0)
		v.man.nod += V3(0.1 * tick * sin(t * 25 + 0.6), 0, 0)
		-- Рукопожатие.
		local deal = hill(t, SHAKE + 0.05, SHAKE + 0.15, 9.95, 10.1) * sin((t - SHAKE) * 15)
		v.add("TentBL", 0, 0, 0.05 * deal)
		v.add("TentBL2", 0, 0, 0.05 * deal)
	end,
	after = function(c: Cuddle.Scene, v: any, t: number)
		-- Комы: из снега, в каскад, последним ударом коме прямо на корону.
		local balls = c.mark.balls
		if not balls then
			balls = {}
			for i = 1, 2 do
				balls[i] = Make.part(V3(1, 1, 1), c.base, WHITE, Rig.root, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
				Debris:AddItem(balls[i], 12)
			end
			c.mark.balls = balls
		end
		for k, ball in balls do
			local first, last = FIRST + BEAT * k, k + 9
			local over = FIRST + BEAT * last
			local start = first - 0.75
			local at: Vector3, size: number = Vector3.zero, 0
			if t > start and t < first then
				local u = (t - start) / 0.75
				at, size = V3(if k == 1 then 3 else -3, 0.4, -7.5):Lerp(top(c, side(k)), u) + V3(0, 3 * 4 * u * (1 - u), 0), (ease(u * 4))
			elseif t >= first and t < over then
				at, size = (flight(c, k, t, last)), 1
			elseif t >= over and t < over + 0.75 then
				local u = (t - over) / 0.75
				local crown = c.base:PointToObjectSpace(Cuddle.on(c, "Crown", V3(0, 14.6, 1.6)))
				at, size = top(c, side(last)):Lerp(crown, u) + V3(0, 4 * 4 * u * (1 - u), 0), 1
			end
			ball.Transparency = if size > 0 then 0 else 1
			if size > 0 then
				ball.Size = V3(1.5, 1.5, 1.5) * size
				ball.CFrame = c.base * CF(at + V3(0, 0.72, 0)) * CFrame.Angles(t * 7, t * 3, 0)
			end
		end
		if not c.man or t < LAUNCH - 0.04 or t > LAND + 0.05 then
			return
		end
		local man = v.man
		local cradle = c.base:PointToObjectSpace((Cuddle.on(c, "TentAL3", V3(-5.24, 3.01, -5.72)) + Cuddle.on(c, "TentAR3", V3(5.24, 3.01, -5.72))) / 2) + V3(0, -1.95, 0)
		local last = FIRST + 9 * BEAT
		local ankle, spread, front = -1.7, 0.45, 0
		if t < FIRST then -- подсекли, взлетел и разворачивается лицом к зрителю
			local u = clamp((t - LAUNCH) / (FIRST - LAUNCH - 0.07), 0, 1)
			man.at = V3(0, -0.2, STAND):Lerp(top(c, "L"), u) + V3(0, 3.6 * 4 * u * (1 - u), 0)
			man.turn = V3(-0.35 * sin(u * pi), (pi - 0.4) * (1 - ease(u * 1.1)), 0.5 * sin(u * pi))
			ankle = -1.95 + 0.6 * sin(u * pi)
		elseif t < last + 0.07 then
			local at, u, i = flight(c, 0, t, 9)
			local kick = ease(u / 0.12) * ease((1 - u) / 0.12)
			local way = if side(i) == "L" then 1 else -1
			man.at = at - V3(0, 0.45 * (1 - kick), 0)
			ankle = -1.6 - 0.4 * kick + 0.75 * sin(u * pi) ^ 2
			if i == 0 then -- колесо
				man.turn = V3(0, 0, -way * 2 * pi * ease(u))
				spread = 0.45 + 0.4 * sin(u * pi)
				ankle = -1.6 - 0.35 * kick
			elseif i == 3 then -- сальто комком
				man.turn = V3(2 * pi * ease(u), 0, 0)
				ankle, front = -1.6 - 0.4 * kick + 1.0 * sin(u * pi), -0.7 * sin(u * pi)
			else -- винт
				man.turn = V3(0, 4 * pi * ease(u), -0.25 * way * sin(u * pi))
			end
		elseif t < LAND - 0.35 then -- сел в колыбель, лицом к хозяину
			local u = clamp((t - last - 0.07) / (LANDED - last - 0.07), 0, 1)
			man.at = top(c, "R"):Lerp(cradle, u) + V3(0, 2.6 * 4 * u * (1 - u), 0)
			man.turn = V3(0.12 * u, (pi - 0.45) * ease(u), 0)
			ankle, front = -1.95 + 0.65 * ease(u), -1.1 * ease(u)
			local tick = hill(t, TICK - 0.05, TICK + 0.1, LOWER - 0.15, LOWER)
			front += 0.35 * tick * sin(t * 25)
		else -- спрыгнул
			local u = clamp((t - LAND + 0.35) / 0.35, 0, 1)
			man.at = cradle:Lerp(V3(0, -0.05, -8.75), u) + V3(0, 0.7 * 4 * u * (1 - u), 0)
			man.turn = V3(0.12 * (1 - u), pi - 0.45 + 0.15 * u, 0)
			ankle, front = -1.3 - 0.75 * ease(u), -1.1 * (1 - ease(u))
		end
		v.hang = { k = hill(t, LAUNCH - 0.04, LAUNCH + 0.06, LAND - 0.04, LAND + 0.05), L = V3(-spread, ankle, front + 0.12), R = V3(spread, ankle, front - 0.12) }
	end,
	cues = {
		{ 0.9, function() Sound.play("bo_growl", 1.3, 0.3) end },
		{ LAUNCH, function(c: Cuddle.Scene) Kit.snow(c, 0, STAND, 18, 1.5, 14) Fx.shake(0.25) Sound.play("boing", 0.8, 0.55) end }, { LAUNCH + 0.1, function() Sound.play("bo_fall", 1.5, 0.35) end },
		{ LANDED, function() Sound.play("splat", 1.1, 0.4) end }, { TICK + 0.1, function() Sound.play("bo_hum", 2.1, 0.35) end },
		{ 7.1, function() Sound.play("bo_hum", 2.4, 0.3) end }, { LAND, function(c: Cuddle.Scene) Kit.snow(c, 0, -8.75, 10, 1.2, 10) Sound.play("land", 1.3, 0.4) end },
		{ SLAP, function(c: Cuddle.Scene) Fx.shake(0.25) Fx.burst(CF(Cuddle.on(c, "TentBL3", TIP)), 16, { color = CANDY, color2 = WHITE, size = 0.8, life = 0.5, speed = 15, spread = 180, glow = 1 }) Sound.play("smash", 1.7, 0.45) end }, { SHAKE + 0.2, function() Sound.play("bo_hum", 1.7, 0.35) end },
	},
}
for i = 0, 11 do
	table.insert(WAY.cues, { FIRST + BEAT * i, function(c: Cuddle.Scene)
		Fx.burst(c.base * CF(top(c, side(i))), if i % 3 == 0 then 6 else 3, { color = CANDY, color2 = WHITE, size = 0.6, life = 0.4, speed = 9, spread = 120, gravity = 12, glow = 1 })
		Sound.play("boing", (if i % 3 == 0 then 1.1 else 1.5) + 0.04 * i, if i % 3 == 0 then 0.45 else 0.3)
	end })
end
for k = 1, 2 do -- комы разбиваются о корону
	table.insert(WAY.cues, { FIRST + BEAT * (k + 9) + 0.75, function(c: Cuddle.Scene)
		Fx.burst(CF(Cuddle.on(c, "Crown", V3(0, 14.6, 1.6))), 18, { color = WHITE, color2 = Color3.fromHex("DDEBFF"), size = 1.1, life = 0.7, speed = 11, spread = 120, smoke = true, gravity = 18 })
		Sound.play("snow_hit", 1.1 + 0.2 * k, 0.45)
	end })
end
table.sort(WAY.cues, function(a: any, b: any) return a[1] < b[1] end)
local kit: any = WAY
kit.kit = { tent = tent, idle = idle, beard = beard, top = top, REST = REST, PALM = PALM, SWEEP = SWEEP, CRADLE = CRADLE, GROUND = GROUND, TICKLE = TICKLE, FIVE = FIVE, WIND = WIND, WHITE = WHITE, CANDY = CANDY }
return WAY
